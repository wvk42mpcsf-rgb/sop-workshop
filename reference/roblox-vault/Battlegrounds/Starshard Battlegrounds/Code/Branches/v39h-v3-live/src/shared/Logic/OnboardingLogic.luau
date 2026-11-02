--!strict
-- roblox-dev/onboarding (Lead Dev launch push, P0-6): the first-time tutorial's rules. Pure so Lune can test them.
-- Four short steps at the Training Grove's Standing Dummy, about 30-60 s in all:
--   1. Hit   - land 4 basic hits (the M1 string)       3. Block   - hold block
--   2. Dash  - dash once                               4. Ability - use any skill (1-4)
-- Every step is done by something the server confirmed (comboHit, the fighter's cooldowns and phase), not by a
-- key press alone, so mashing buttons in the menu can't tick it off. Skip is always on screen; a step nobody
-- manages in STEP_HELP seconds moves on by itself; after TOTAL_CAP the tutorial ends itself, so it never traps
-- anyone. It shows once: the done flag is the Save_TutorialDone attribute the server sets from the save
-- (roblox-dev/progress-save) or, until that save is live, the client-only Set_TutorialDone attribute (session).
-- Prompts follow the last input type (Touch / Keyboard / Gamepad); on touch the ring sits on the real button
-- (Touch_M1, Touch_Dash, Touch_Block in StarshardHud, hotbar box Hotbar_Skill1).
local HudLayout = require("./HudLayout")

local OnboardingLogic = {}

export type Device = "Touch" | "Keyboard" | "Gamepad"
export type StepId = "Hit" | "Dash" | "Block" | "Ability"
export type Prompt = {
	title: string, -- the big line on the card
	detail: string, -- one short how-to line
	key: string?, -- keyboard / gamepad key chip ("Q", "L1"); nil on touch
	target: string?, -- touch: the HUD element the ring points at
}
export type State = {
	step: number, -- 1..#STEPS; #STEPS + 1 = finished
	hits: number,
	startedAt: number,
	stepStartedAt: number,
	finished: boolean,
	skipped: boolean,
	doneAt: number?,
}
export type Event = "Hit" | "Dash" | "Block" | "Ability"
export type Decision = "wait" | "show" | "skip"
export type Rect = HudLayout.Rect

OnboardingLogic.STEPS = table.freeze({ "Hit", "Dash", "Block", "Ability" } :: { StepId })
OnboardingLogic.HITS = 4 -- basic hits to finish step 1 (the full M1 string is 4 on every hero)
OnboardingLogic.STEP_HELP = 15 -- s on one step before it moves on by itself
OnboardingLogic.TOTAL_CAP = 120 -- s: the tutorial ends itself after this, whatever happened
OnboardingLogic.SAVE_WAIT = 6 -- s to wait for the save's flag before deciding (never blocks for longer)
OnboardingLogic.DONE_HOLD = 3 -- s the "You're ready!" card stays
OnboardingLogic.SAVED_ATTRIBUTE = "Save_TutorialDone" -- server-set from the save (replicates)
OnboardingLogic.SAVE_STATE_ATTRIBUTE = "Save_State" -- server-set: "loading" | "ready" | "off"
OnboardingLogic.SESSION_ATTRIBUTE = "Set_TutorialDone" -- client-only fallback until the save is live
OnboardingLogic.DUMMY = "Standing Dummy"

-- Kid-safe, short, readable at 14-16 px on a phone. Keys match Controllers/Input's bindings.
local PROMPTS: { [Device]: { [StepId]: Prompt } } = {
	Keyboard = {
		Hit = { title = "Hit the dummy 4 times", detail = "Click to punch. Keep clicking for a combo!" },
		Dash = { title = "Dash!", detail = "Hold a direction and press Q to dash.", key = "Q" },
		Block = { title = "Block", detail = "Hold F to block. Blocking cuts damage.", key = "F" },
		Ability = { title = "Use a skill", detail = "Press 1 to use your first skill.", key = "1" },
	},
	Gamepad = {
		Hit = { title = "Hit the dummy 4 times", detail = "Press R2 to punch. Keep going for a combo!", key = "R2" },
		Dash = { title = "Dash!", detail = "Tilt the stick and press L1 to dash.", key = "L1" },
		Block = { title = "Block", detail = "Hold L2 to block. Blocking cuts damage.", key = "L2" },
		Ability = { title = "Use a skill", detail = "Press X to use your first skill.", key = "X" },
	},
	Touch = {
		Hit = { title = "Hit the dummy 4 times", detail = "Tap HIT to punch. Keep going!", target = "Touch_M1" },
		Dash = { title = "Dash!", detail = "Move with the stick, tap DASH.", target = "Touch_Dash" },
		Block = { title = "Block", detail = "Hold BLOCK to cut damage.", target = "Touch_Block" },
		Ability = { title = "Use a skill", detail = "Tap skill box 1.", target = "Hotbar_Skill1" },
	},
}

OnboardingLogic.INTRO = table.freeze({
	-- title-full-name: the game is "Starshard Battlegrounds", never "Starshard" alone (Claude's title screen note).
	title = "Starshard Battlegrounds",
	detail = "Welcome! 4 quick moves.",
})
OnboardingLogic.DONE = table.freeze({
	title = "You're ready!",
	detail = "Replay it anytime in Settings.",
})

function OnboardingLogic.device(raw: string?): Device
	if raw == "Touch" or raw == "Gamepad" then
		return raw
	end
	return "Keyboard"
end

function OnboardingLogic.prompt(device: string?, step: StepId): Prompt
	return PROMPTS[OnboardingLogic.device(device)][step]
end

-- Show once. `saved` is the server's flag (nil until it arrives), `session` the client-only fallback, `saveState`
-- the server's Save_State ("off" when the save is disabled, nil when the server never set it), `waited` seconds
-- since the fighter spawned. Never waits past SAVE_WAIT: a slow or failed save still lets a new player learn.
function OnboardingLogic.decide(saved: boolean?, session: boolean?, saveState: string?, waited: number): Decision
	if saved == true or session == true then
		return "skip"
	end
	if saveState == "loading" and waited < OnboardingLogic.SAVE_WAIT then
		return "wait"
	end
	return "show"
end

function OnboardingLogic.new(now: number): State
	return { step = 1, hits = 0, startedAt = now, stepStartedAt = now, finished = false, skipped = false }
end

function OnboardingLogic.current(s: State): StepId?
	if s.finished then
		return nil
	end
	return OnboardingLogic.STEPS[s.step]
end

local function advance(s: State, now: number)
	s.step += 1
	s.stepStartedAt = now
	if s.step > #OnboardingLogic.STEPS then
		s.finished = true
		s.doneAt = now
	end
end

-- A confirmed action. Only the current step's event counts; returns true when the step moved on.
function OnboardingLogic.event(s: State, event: Event, now: number): boolean
	local step = OnboardingLogic.current(s)
	if step == nil or event ~= step then
		return false
	end
	if step == "Hit" then
		s.hits += 1
		if s.hits < OnboardingLogic.HITS then
			return false
		end
	end
	advance(s, now)
	return true
end

-- "Skip" ends the whole tutorial (final; it still counts as seen).
function OnboardingLogic.skip(s: State, now: number)
	if s.finished then
		return
	end
	s.finished, s.skipped, s.doneAt = true, true, now
end

export type Tick = "advanced" | "capped"

-- Per frame. A step nobody manages within STEP_HELP seconds moves on by itself (no extra button to find), and
-- past TOTAL_CAP the whole tutorial ends itself (counted as skipped), so it can never trap anyone.
function OnboardingLogic.tick(s: State, now: number): Tick?
	if s.finished then
		return nil
	end
	if now - s.startedAt >= OnboardingLogic.TOTAL_CAP then
		OnboardingLogic.skip(s, now)
		return "capped"
	end
	if now - s.stepStartedAt >= OnboardingLogic.STEP_HELP then
		advance(s, now)
		return "advanced"
	end
	return nil
end

-- The small line under the title: which step, the hit count on step 1, and the gamepad's skip button.
function OnboardingLogic.progressText(s: State, device: string?): string
	local step = OnboardingLogic.current(s)
	if step == nil then
		return ""
	end
	local text = `Step {s.step} of {#OnboardingLogic.STEPS}`
	if step == "Hit" then
		text ..= ` - {s.hits}/{OnboardingLogic.HITS} hits`
	end
	if OnboardingLogic.device(device) == "Gamepad" then
		text ..= " - View: skip"
	end
	return text
end

-- Events from the fighter snapshot the server syncs (State.fighter): Phase 1 = Blocking; a fresh dash or skill
-- cooldown key means the server accepted that move. `prev` is the last snapshot's cooldown keys.
local DASH_KEYS = { DashSide = true, DashFrontBack = true }

function OnboardingLogic.isSkillKey(key: string): boolean
	return string.match(key, "^[SU][1-4]$") ~= nil
end

function OnboardingLogic.fighterEvents(
	prevCooldowns: { [string]: number }?,
	phase: number?,
	cooldowns: { [string]: number }?
): { Event }
	local out: { Event } = {}
	if phase == 1 then
		table.insert(out, "Block")
	end
	local before = prevCooldowns or {}
	local dash, skill = false, false
	local now: { [string]: number } = cooldowns or {}
	for key, left in now do
		local fresh = left > 0 and (before[key] == nil or before[key] <= 0 or left > before[key])
		if fresh then
			dash = dash or DASH_KEYS[key] == true
			skill = skill or OnboardingLogic.isSkillKey(key)
		end
	end
	if dash then
		table.insert(out, "Dash")
	end
	if skill then
		table.insert(out, "Ability")
	end
	return out
end

-- The card: top centre under the toast lane, clear of the top row, the HP bar, the KO feed, the combo counter,
-- the bottom stack and the touch cluster. Narrow screens shrink its width (never under 240) before moving it.
OnboardingLogic.CARD_H = 82
OnboardingLogic.CARD_MAX_W = 380
OnboardingLogic.CARD_MIN_W = 240
OnboardingLogic.SKIP = { w = 72, h = 44, inset = 6 } -- Config.Ui.MinTouch tall
OnboardingLogic.TEXT = { title = 20, detail = 15, progress = 13, min = 12 } -- phone-readable (UiTheme.MIN_TEXT 11)
-- Card rows (px from the card top): title and progress sit left of SKIP; the detail line spans the full width
-- under SKIP, so a 320 px phone still fits DETAIL_MAX characters at 15 px.
OnboardingLogic.ROWS = { title = 6, progress = 32, detail = 52, detailH = 24 }
OnboardingLogic.DETAIL_MAX = { Touch = 30, Keyboard = 48, Gamepad = 48 } -- 30 fits the 240 px minimum card at 12 px

-- Hard blockers are never covered. Soft ones (the KO feed and the combo counter) are cleared too wherever there is
-- room; only the narrowest portrait phones (320 x 568) lack the 82 px between them and the bottom stack, and there
-- the card may sit over the feed / combo for the minute the tutorial lasts.
function OnboardingLogic.blockers(hud: HudLayout.Hud): { Rect }
	local list = { hud.topRow, hud.hp, hud.hpText, hud.guard, hud.bars }
	if hud.touch then
		table.insert(list, hud.cluster)
		table.insert(list, hud.thumb)
		table.insert(list, hud.jump)
	end
	return list
end

function OnboardingLogic.softBlockers(hud: HudLayout.Hud): { Rect }
	return { hud.feed, hud.combo }
end

-- codex/release-fixes-r1 (release test 1.7): short landscape phones (the 568 x 320 SE draws its safe area at about
-- 568 x 300) have no 82 px gap between the top row, the thumb pad and the action cluster, and the card used to fall
-- back to a 380 px card over HIT, Block and the skills. The tight card is 66 px tall with 16 / 12 px text and a
-- 44 px SKIP, may sit off centre, and never takes the full-width fallback.
OnboardingLogic.CARD_TIGHT_H = 66
OnboardingLogic.TIGHT_SKIP = { w = 64, h = 44, inset = 4 }
OnboardingLogic.TIGHT_TEXT = { title = 16, detail = 12, progress = 12, min = 12 }
OnboardingLogic.TIGHT_ROWS = { title = 4, progress = 26, detail = 48, detailH = 16 }

export type Card = { x: number, y: number, w: number, h: number, tight: boolean }
export type CardMetrics = {
	h: number,
	rows: { title: number, progress: number, detail: number, detailH: number },
	text: { title: number, detail: number, progress: number, min: number },
	skip: { w: number, h: number, inset: number },
	titleH: number,
	progressH: number,
}

function OnboardingLogic.metrics(tight: boolean): CardMetrics
	if tight then
		return {
			h = OnboardingLogic.CARD_TIGHT_H,
			rows = OnboardingLogic.TIGHT_ROWS,
			text = OnboardingLogic.TIGHT_TEXT,
			skip = OnboardingLogic.TIGHT_SKIP,
			titleH = 20,
			progressH = 16,
		}
	end
	return {
		h = OnboardingLogic.CARD_H,
		rows = OnboardingLogic.ROWS,
		text = OnboardingLogic.TEXT,
		skip = OnboardingLogic.SKIP,
		titleH = 26,
		progressH = 16,
	}
end

function OnboardingLogic.card(width: number, height: number, hud: HudLayout.Hud): Card
	local margin = if hud.touch then 10 else 12
	local hard = OnboardingLogic.blockers(hud)
	local all = table.clone(hard)
	table.move(OnboardingLogic.softBlockers(hud), 1, 2, #all + 1, all)
	local function clear(r: Rect, blockers: { Rect }): boolean
		for _, b in blockers do
			if b.w > 0 and b.h > 0 and HudLayout.overlaps(r, b) then
				return false
			end
		end
		return HudLayout.inside(r, width, height)
	end
	local top = hud.toast.y + hud.toast.h + 6
	-- Short landscape phones: if nothing fits under the toast lane, start right under the top row (toasts draw
	-- over the card: their ScreenGui's DisplayOrder is higher).
	local high = hud.topRow.y + hud.topRow.h + 6
	local widest = math.min(OnboardingLogic.CARD_MAX_W, width - 2 * margin)
	type Pass = { blockers: { Rect }, y: number }
	local passes: { Pass } = {
		{ blockers = all, y = top },
		{ blockers = all, y = high },
		{ blockers = hard, y = top },
		{ blockers = hard, y = high },
	}
	-- 1) The full card, centred: scan down in 4 px steps; at each row try the widest card first.
	local h = OnboardingLogic.CARD_H
	for _, pass in passes do
		local blockers, y = pass.blockers, pass.y
		while y + h <= height - margin do
			local w = widest
			while w >= OnboardingLogic.CARD_MIN_W do
				local r = { x = (width - w) / 2, y = y, w = w, h = h }
				if clear(r, blockers) then
					return { x = r.x, y = r.y, w = r.w, h = r.h, tight = false }
				end
				w -= 20
			end
			y += 4
		end
	end
	-- 2) The tight card: the same scan, also sliding off centre (8 px steps, nearest the centre first).
	h = OnboardingLogic.CARD_TIGHT_H
	local function xs(w: number): { number }
		local centre = (width - w) / 2
		local list = { centre }
		local step = 8
		while centre - step >= margin or centre + step <= width - margin - w do
			if centre - step >= margin then
				table.insert(list, centre - step)
			end
			if centre + step <= width - margin - w then
				table.insert(list, centre + step)
			end
			step += 8
		end
		return list
	end
	for _, pass in passes do
		local blockers, y = pass.blockers, pass.y
		while y + h <= height - margin do
			local w = widest
			while w >= OnboardingLogic.CARD_MIN_W do
				for _, x in xs(w) do
					local r = { x = x, y = y, w = w, h = h }
					if clear(r, blockers) then
						return { x = x, y = y, w = w, h = h, tight = true }
					end
				end
				w -= 20
			end
			y += 4
		end
	end
	-- 3) Nothing is clear (never on the tested sizes): the tight minimum card where it covers the least of the hard
	-- blockers, so it can never grow over the whole action cluster again.
	local w = math.min(OnboardingLogic.CARD_MIN_W, width - 2 * margin)
	local best: Card = { x = (width - w) / 2, y = high, w = w, h = h, tight = true }
	local bestCover = math.huge
	local y = high
	while y + h <= height - margin do
		for _, x in xs(w) do
			local r = { x = x, y = y, w = w, h = h }
			local cover = 0
			for _, b in hard do
				local ox = math.min(r.x + r.w, b.x + b.w) - math.max(r.x, b.x)
				local oy = math.min(r.y + r.h, b.y + b.h) - math.max(r.y, b.y)
				if ox > 0 and oy > 0 then
					cover += ox * oy
				end
			end
			if cover < bestCover then
				bestCover = cover
				best = { x = x, y = y, w = w, h = h, tight = true }
			end
		end
		y += 4
	end
	return best
end

-- The ring around a touch button (HudLayout centre + diameter) or a rect; pad px outside, a 44 px floor.
function OnboardingLogic.ring(target: Rect, pad: number?): Rect
	local p = pad or 6
	local w, h = math.max(44, target.w + 2 * p), math.max(44, target.h + 2 * p)
	return { x = target.x + target.w / 2 - w / 2, y = target.y + target.h / 2 - h / 2, w = w, h = h }
end

-- Where a touch prompt's target sits in the pure layout (the UI reads the live button; this keeps specs honest
-- that every touch target exists on every phone).
function OnboardingLogic.layoutTarget(hud: HudLayout.Hud, target: string): Rect?
	local action = string.match(target, "^Touch_(.+)$")
	if action then
		for _, b in hud.buttons do
			if b.action == action then
				return HudLayout.buttonRect(b)
			end
		end
		return nil
	end
	if target == "Hotbar_Skill1" and hud.skills then
		return hud.bars
	end
	return nil
end

-- Reduced Motion / Camera Motion 0 / Low graphics: a still ring and a card that appears in place (no pulse, no
-- slide). Otherwise a slow 1.2 s pulse (alpha only, never a flash).
function OnboardingLogic.animated(still: boolean, tier: string?): boolean
	return not still and tier ~= "Low"
end

OnboardingLogic.PULSE_PERIOD = 1.2

function OnboardingLogic.pulse(t: number): number
	return 0.5 - 0.5 * math.cos(2 * math.pi * t / OnboardingLogic.PULSE_PERIOD)
end

return table.freeze(OnboardingLogic)
