--!strict
-- Impact frames (R177, Lead Dev's Codex impact-frames drop + Claude's R171 rules), the pure half. Vfx/ImpactFrames
-- applies it to the one ColorCorrectionEffect that Vfx/VfxBudget owns; tests/ImpactFrames.spec.luau runs it in Lune.
--   * Trigger: only a server-confirmed Ender (HitFx.Weight, set by FeelLogic.serverWeight from server move data) or a
--     guard break (HitFx.Kind 3). Blocked, parried and immune hits, plain Light/Heavy hits, a missing Weight and
--     anything the client computes itself (damage, `big`) never trigger it.
--   * At most `PerSecond` cues in any rolling `Window` (2 per 1 s: under WCAG 2.3.1's 3 flashes a second), and at
--     least `MinGap` (0.5 s) between accepted cues (R178 projectile-vfx-cap drop). Only an accepted cue moves
--     either; projectile flight extras use a separate VfxBudget ledger and can neither take nor free these.
--   * Every cue takes a VfxBudget slot; a denied slot means no cue (no fallback). The slot is handed back when the
--     cue ends, is replaced by a newer cue, or is cancelled (settings change, death, teardown).
--   * Off entirely while Flashing Lights is off or Reduced Effects is on. Hit audio is not affected (R142).
local FeelLogic = require("./FeelLogic")
local Types = require("../Data/Types")

local ImpactFrameLogic = {}

export type ImpactConfig = {
	PerSecond: number,
	Window: number,
	Duration: number,
	DedupeWindow: number,
	MinGap: number,
	NeutralBlend: number,
	Saturation: number,
	Contrast: number,
	Brightness: number,
	FlashingLightsDefault: boolean,
	ParryBrightness: number?, -- gap 4: the perfect-block cue's white lift (still capped by ImpactFrameBrightnessMax)
	Style: string?, -- graphics-r1: "stack" (three-phase ImpactFrames stack) or "grade" (R177 single grade)
	StackMinGap: number?,
	Stack: { StackPhase }?,
}

export type StackPhase = { Saturation: number, Contrast: number, Brightness: number, Duration: number }

-- What the budget owner offers: a slot token (nil = denied) and its release.
export type Budget = {
	claim: () -> number?,
	release: (token: number) -> (),
}

export type Request = {
	weight: string?, -- HitFx.Weight exactly as the server sent it
	kind: number, -- HitFx.Kind
	attacker: any?, -- HitFx.Attacker (dedupe key: one cue per attacker impact moment)
	now: number,
	flashingLights: boolean,
	reducedEffects: boolean,
	tier: string,
	reducedMotion: boolean?, -- R232: Roblox Reduced Motion (gates the white parry path only)
}

export type Controller = {
	times: { number }, -- start times of accepted cues inside the rolling window
	active: number?, -- slot token of the cue on screen
	lastAttacker: any?,
	lastAt: number,
	white: boolean?, -- R232: the cue on screen is the white parry path
}

export type Reason = "play" | "ineligible" | "off" | "motion" | "tier" | "duplicate" | "rate" | "budget"

export type Peak = { tint: { number }, saturation: number, contrast: number, brightness: number }

-- HitFx.Kind: 0 hit, 1 blocked, 2 parried, 3 guard broken, 4 countered, 5 immune.
function ImpactFrameLogic.eligible(weight: string?, kind: number): boolean
	if kind == 3 or kind == 2 then
		return true -- gap 4 (codex/block-vfx-fix): a perfect block earns one cue too (same caps and switch)
	end
	return (kind == 0 or kind == 4) and weight == "Ender"
end

-- R232 (Codex R-review, block-vfx-fix MUST FIX 3): the perfect-block cue (Kind 2, parryPeak) is a neutral WHITE
-- brightness lift, so it takes the agreed white-flash Reduced Motion gate: FL on, RE off AND RM off. The graded
-- (hero-tint, Brightness 0) ender / guard-break cues keep their existing FL + RE switch.
function ImpactFrameLogic.isWhite(kind: number): boolean
	return kind == 2
end

function ImpactFrameLogic.whiteAllowed(kind: number, reducedMotion: boolean): boolean
	return not (ImpactFrameLogic.isWhite(kind) and reducedMotion)
end

-- A live settings change: true when the cue on screen must be cut now (FL off, RE on, or RM on for a white cue).
function ImpactFrameLogic.reconcile(
	c: Controller,
	flashingLights: boolean,
	reducedEffects: boolean,
	reducedMotion: boolean
): boolean
	if c.active == nil then
		return false
	end
	if not ImpactFrameLogic.enabled(flashingLights, reducedEffects) then
		return true
	end
	return c.white == true and reducedMotion
end

-- Flashing Lights on AND Reduced Effects off.
function ImpactFrameLogic.enabled(flashingLights: boolean, reducedEffects: boolean): boolean
	return flashingLights and not reducedEffects
end

function ImpactFrameLogic.newController(): Controller
	return { times = {}, active = nil, lastAttacker = nil, lastAt = -math.huge }
end

local function prune(c: Controller, now: number, window: number)
	local kept = {}
	for _, t in c.times do
		if now - t < window then
			table.insert(kept, t)
		end
	end
	c.times = kept
end

-- Room for one more cue in the rolling window (does not record it).
function ImpactFrameLogic.underCap(c: Controller, now: number, config: ImpactConfig): boolean
	prune(c, now, config.Window)
	return #c.times < config.PerSecond
end

-- codex/hit-vfx: one white hit flash shares this rolling counter (so impact frames + white flashes together stay
-- at PerSecond per Window). True = room, and the flash is recorded; never touches the dedupe / MinGap state.
function ImpactFrameLogic.recordFlash(c: Controller, now: number, config: ImpactConfig): boolean
	if not ImpactFrameLogic.underCap(c, now, config) then
		return false
	end
	table.insert(c.times, now)
	return true
end

-- Decides one HitFx. On "play" the returned token is the cue's budget slot; a cue already on screen was replaced
-- and its slot handed back.
function ImpactFrameLogic.request(c: Controller, r: Request, budget: Budget, config: ImpactConfig): (number?, Reason)
	if not ImpactFrameLogic.eligible(r.weight, r.kind) then
		return nil, "ineligible"
	end
	if not ImpactFrameLogic.enabled(r.flashingLights, r.reducedEffects) then
		return nil, "off"
	end
	if not ImpactFrameLogic.whiteAllowed(r.kind, r.reducedMotion == true) then
		return nil, "motion" -- R232: no white pulse under Reduced Motion (S11)
	end
	if r.tier == "Low" then
		return nil, "tier" -- the drop's phone rule: skip the grade on Low
	end
	if r.attacker ~= nil and r.attacker == c.lastAttacker and r.now - c.lastAt < config.DedupeWindow then
		return nil, "duplicate" -- one cue per impact moment (an AoE ender sends one HitFx per victim)
	end
	local gap = config.MinGap
	if ImpactFrameLogic.usesStack(r.kind, config) then
		if r.reducedMotion == true then
			return nil, "motion" -- graphics-r1: the stack has a white phase, so it takes the white-flash RM gate
		end
		gap = math.max(gap, config.StackMinGap or 1)
	end
	if not ImpactFrameLogic.underCap(c, r.now, config) or r.now - c.lastAt < gap then
		return nil, "rate"
	end
	local token = budget.claim()
	if not token then
		return nil, "budget"
	end
	local old = c.active
	if old then
		budget.release(old)
	end
	c.active = token
	-- graphics-r1: a stack cue has a white phase too, so a live Reduced Motion switch cuts it like the parry flash.
	c.white = ImpactFrameLogic.isWhite(r.kind) or ImpactFrameLogic.usesStack(r.kind, config)
	table.insert(c.times, r.now)
	c.lastAttacker = r.attacker
	c.lastAt = r.now
	return token, "play"
end

-- graphics-r1 item 9: an Ender / guard break plays the three-phase stack when Config.ImpactFrame.Style is "stack".
-- The perfect-block cue (Kind 2) keeps its own small white lift.
function ImpactFrameLogic.usesStack(kind: number, config: ImpactConfig): boolean
	return config.Style == "stack" and kind ~= 2 and config.Stack ~= nil and #(config.Stack :: { StackPhase }) > 0
end

-- The stack's phases with their start times: { phase, startAt } in order, plus the total length.
function ImpactFrameLogic.stackTimeline(config: ImpactConfig): ({ { phase: StackPhase, at: number } }, number)
	local out = {}
	local t = 0
	local phases: { StackPhase } = config.Stack or {}
	for _, phase in phases do
		table.insert(out, { phase = phase, at = t })
		t += math.max(0, phase.Duration)
	end
	return out, t
end

-- The cue's timer ran out. True (slot handed back, restore neutral) only for the cue still on screen.
function ImpactFrameLogic.finish(c: Controller, token: number, budget: Budget): boolean
	if c.active ~= token then
		return false
	end
	c.active = nil
	c.white = nil
	budget.release(token)
	return true
end

-- Settings change, death, character removal or teardown. True when a cue was on screen (restore neutral now).
function ImpactFrameLogic.cancel(c: Controller, budget: Budget): boolean
	local token = c.active
	if not token then
		return false
	end
	c.active = nil
	c.white = nil
	budget.release(token)
	return true
end

-- The attacker hero's accent: its HeroFeel entry's palette key (one colour table, R142). nil = neutral grade.
function ImpactFrameLogic.accent(hero: Types.Hero?): { number }?
	if not hero then
		return nil
	end
	local entry = FeelLogic.HeroFeel[hero.id]
	if not entry then
		return nil
	end
	return FeelLogic.feelRgb(hero, entry.windup)
end

-- Gap 4: a perfect block's cue is a neutral WHITE flash (no hero tint) with a small brightness lift, inside the
-- same Flashing Lights switch, MinGap 0.5 s and PerSecond caps as every other cue.
function ImpactFrameLogic.parryPeak(config: ImpactConfig, contrastMax: number, brightnessMax: number): Peak
	local peak = ImpactFrameLogic.peak(nil, config, contrastMax, brightnessMax)
	peak.brightness = math.clamp(config.ParryBrightness or 0, 0, brightnessMax)
	return peak
end

-- Peak ColorCorrection values: the accent blended `NeutralBlend` toward neutral (white tint = no tint), capped
-- contrast and saturation, Brightness never above the cap (0 by default: no white flash, never inverted).
function ImpactFrameLogic.peak(
	accent: { number }?,
	config: ImpactConfig,
	contrastMax: number,
	brightnessMax: number
): Peak
	local rgb = accent or { 255, 255, 255 }
	local tint = {}
	for i = 1, 3 do
		local channel = math.clamp(rgb[i] or 255, 0, 255)
		tint[i] = math.floor(channel + (255 - channel) * math.clamp(config.NeutralBlend, 0, 1) + 0.5)
	end
	return {
		tint = tint,
		saturation = math.clamp(config.Saturation, 0, 0.2),
		contrast = math.clamp(config.Contrast, 0, contrastMax),
		brightness = math.clamp(config.Brightness, 0, brightnessMax),
	}
end

return ImpactFrameLogic
