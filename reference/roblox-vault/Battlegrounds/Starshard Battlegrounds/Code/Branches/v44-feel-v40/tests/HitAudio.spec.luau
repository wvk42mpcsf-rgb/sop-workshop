-- Hit audio (Lead Dev's Codex hit-audio drop, R137): its four specs ported to this runner and pointed at the
-- integrated HitAudioLogic + Config.Feel.Audio, plus review cases (voice cap, zero-id no-op, quality tiers).
local Config = require("../src/shared/Config")
local FeelLogic = require("../src/shared/Logic/FeelLogic")
local HitAudioLogic = require("../src/shared/Logic/HitAudioLogic")
local expect = require("./lib/expect")

local feel = Config.Feel :: FeelLogic.FeelConfig
local audio = Config.Feel.Audio :: HitAudioLogic.AudioConfig
local cases = {}

local function half(): number
	return 0.5
end

-- Config.Feel.Audio with real-looking ids swapped in (test-only numbers; never shipped, never requested).
local function withIds(ids: { number }): HitAudioLogic.AudioConfig
	local layers = {}
	for index, layer in audio.Layers do
		local copy = table.clone(layer)
		copy.id = ids[index]
		layers[index] = copy
	end
	local clone = table.clone(audio)
	clone.Layers = layers
	return clone
end

cases["drop: hit weights map to the 50/90/150 ms feel tiers (Feel v40)"] = function()
	expect.equal(HitAudioLogic.tailDelay("Light", 0, feel), 0.05)
	expect.equal(HitAudioLogic.tailDelay("Heavy", 0, feel), 0.09)
	expect.equal(HitAudioLogic.tailDelay("Ender", 0, feel), 0.15)
end

cases["drop: three layer balance grows with hit weight"] = function()
	local light = HitAudioLogic.layerScales("Light", audio)
	local heavy = HitAudioLogic.layerScales("Heavy", audio)
	local ender = HitAudioLogic.layerScales("Ender", audio)
	expect.equal(#light, 3)
	expect.truthy(heavy[2] > light[2])
	expect.truthy(ender[3] > heavy[3])
end

cases["drop: voice cap admits only available voices"] = function()
	expect.equal(HitAudioLogic.voiceCount(0, 3, 12), 3)
	expect.equal(HitAudioLogic.voiceCount(10, 3, 12), 2)
	expect.equal(HitAudioLogic.voiceCount(12, 3, 12), 0)
	expect.equal(HitAudioLogic.voiceCount(15, 3, 12), 0)
end

cases["drop: pitch and volume variation stay in safe ranges"] = function()
	local quiet, lowPitch = HitAudioLogic.variation(0.5, 1, 0.1, 0.2, 0)
	local loud, highPitch = HitAudioLogic.variation(0.5, 1, 0.1, 0.2, 1)
	expect.truthy(quiet >= 0 and loud <= 1)
	expect.truthy(lowPitch >= 0.5 and highPitch <= 2)
	expect.truthy(quiet < loud and lowPitch < highPitch)
end

cases["R212: an all-zero config still plans nothing (silent no-op), layers and cues alike"] = function()
	local zero = withIds({ 0, 0, 0 })
	local cues = table.clone(zero.Cues)
	cues.Whoosh = table.clone(cues.Whoosh)
	cues.Whoosh.id = 0
	cues.GroundThud = table.clone(cues.GroundThud)
	cues.GroundThud.id = 0
	cues.HeroTone = table.clone(cues.HeroTone)
	cues.HeroTone.ids = { Stone = 0 }
	zero.Cues = cues
	for _, weight in { "Light", "Heavy", "Ender" } do
		for _, tier in { "Low", "Medium", "High" } do
			local w = weight :: FeelLogic.Weight
			expect.equal(#HitAudioLogic.plan(w, 0, 0, tier, half, zero, feel), 0)
			expect.equal(HitAudioLogic.whoosh(w, 0, tier, half, zero), nil)
			expect.equal(#HitAudioLogic.hitCues("Stone", w, 0, true, 0, tier, half, zero, feel), 0)
		end
	end
end

cases["R212: the shipped three layers all play on a fresh High-tier hit"] = function()
	local plan = HitAudioLogic.plan("Heavy", 0, 0, "High", half, audio, feel)
	expect.equal(#plan, 3)
	expect.equal(plan[1].name, "Snap")
	expect.equal(plan[3].name, "Tail")
	expect.equal(plan[3].delay, feel.HitStopHeavy)
end

cases["R212: whoosh pitch follows swing weight and it drops first under load"] = function()
	local cue = audio.Cues.Whoosh
	expect.equal(HitAudioLogic.whoosh("Light", 0, "High", half, audio).pitch, cue.pitch.Light)
	expect.equal(HitAudioLogic.whoosh("Heavy", 0, "High", half, audio).pitch, cue.pitch.Heavy)
	expect.equal(HitAudioLogic.whoosh("Ender", 0, "High", half, audio).pitch, cue.pitch.Ender)
	expect.equal(HitAudioLogic.whoosh("Light", 0, "High", half, audio).volume, 0.35)
	-- Low cap 6, Headroom 3: plays with 0-2 voices busy, never once a full stack could not fit after it.
	expect.truthy(HitAudioLogic.whoosh("Light", 2, "Low", half, audio) ~= nil)
	expect.equal(HitAudioLogic.whoosh("Light", 3, "Low", half, audio), nil)
	expect.truthy(HitAudioLogic.whoosh("Light", 8, "High", half, audio) ~= nil)
	expect.equal(HitAudioLogic.whoosh("Light", 9, "High", half, audio), nil)
	-- jitter stays in range
	local low = HitAudioLogic.whoosh("Light", 0, "High", function()
		return 0
	end, audio)
	expect.truthy(low.pitch >= 0.5 and low.pitch < cue.pitch.Light)
end

cases["R212: whoosh lands `lead` before the move's own first contact at every pace"] = function()
	local Common = require("../src/shared/Data/Heroes/Common")
	for _, pace in { 1, 1.15, 0.94, 0.95, 0.9 } do
		local chain = Common.m1({ prefix = "T", names = { "a", "b", "c", "d" }, speed = pace } :: any)
		for index, move in chain.chain do
			local at = HitAudioLogic.whooshDelay(move :: any, audio) :: number
			local contact = (move.hits :: any)[1].at
			expect.truthy(math.abs(at - (contact - audio.Cues.Whoosh.lead)) < 1e-9, `pace {pace} hit {index}`)
			expect.truthy(at >= 0 and at < contact)
		end
	end
	expect.equal(HitAudioLogic.whooshDelay({ id = "X", kind = "Self", hits = {} } :: any, audio), nil)
	expect.equal(HitAudioLogic.whooshDelay({ id = "X", kind = "Melee", hits = { { at = 0.01 } } } :: any, audio), 0)
end

cases["R212: swing weight and thud come from move data only"] = function()
	expect.equal(HitAudioLogic.swingWeight({ id = "S.M1.1", kind = "Melee" } :: any, 1), "Light")
	expect.equal(HitAudioLogic.swingWeight({ id = "S.M1.4", kind = "Melee" } :: any, 4), "Heavy")
	expect.equal(HitAudioLogic.swingWeight({ id = "S.M1.Launcher", kind = "Melee" } :: any, nil), "Heavy")
	expect.equal(HitAudioLogic.swingWeight({ id = "S.Grab", kind = "Grab" } :: any, nil), "Heavy")
	expect.equal(
		HitAudioLogic.swingWeight({ id = "S.Skill", kind = "Melee", hits = { { at = 0.2, ragdoll = 1 } } } :: any, nil),
		"Heavy"
	)
	expect.equal(HitAudioLogic.thuds({ id = "S.M1.Slam", kind = "Melee" } :: any), true)
	expect.equal(HitAudioLogic.thuds({ id = "S.M1.2", kind = "Melee", hits = { { at = 0.1 } } } :: any), false)
	expect.equal(
		HitAudioLogic.thuds({ id = "S.M1.4", kind = "Melee", hits = { { at = 0.1, ragdoll = 0.8 } } } :: any),
		true
	)
	expect.equal(HitAudioLogic.thuds(nil), false)
end

cases["R213: every shipped hero tone plays; a pending (0) tone is skipped silently, thud still plays"] = function()
	for hero, id in audio.Cues.HeroTone.ids do
		expect.truthy(id > 0, `HeroTone.{hero} is filled`)
		local cues = HitAudioLogic.hitCues(hero, "Heavy", 0, true, 0, "High", half, audio, feel)
		expect.equal(#cues, 2)
		expect.equal(cues[1].id, id)
	end
	-- a future pending slot: same config with Prism zeroed
	local zeroed = table.clone(audio) :: any
	zeroed.Cues = table.clone(audio.Cues)
	zeroed.Cues.HeroTone = table.clone(audio.Cues.HeroTone)
	zeroed.Cues.HeroTone.ids = table.clone(audio.Cues.HeroTone.ids)
	zeroed.Cues.HeroTone.ids.Prism = 0
	local pending = HitAudioLogic.hitCues("Prism", "Heavy", 0, true, 0, "High", half, zeroed, feel)
	expect.equal(#pending, 1)
	expect.equal(pending[1].name, "GroundThud")
end

cases["R212: hero tone and ground thud on landed hits only, voice-capped, thud after the tail"] = function()
	local cues = HitAudioLogic.hitCues("Stone", "Heavy", 0, true, 0, "High", half, audio, feel)
	expect.equal(#cues, 2)
	expect.equal(cues[1].name, "HeroTone")
	expect.equal(cues[1].id, audio.Cues.HeroTone.ids.Stone)
	expect.equal(cues[1].volume, 0.25)
	expect.equal(cues[2].name, "GroundThud")
	expect.equal(cues[2].volume, 0.5)
	expect.equal(cues[2].delay, feel.HitStopHeavy)
	-- no thud flag: tone only
	expect.equal(#HitAudioLogic.hitCues("Stone", "Light", 0, false, 0, "High", half, audio, feel), 1)
	expect.equal(#HitAudioLogic.hitCues(nil, "Heavy", 0, false, 0, "High", half, audio, feel), 0)
	-- blocked, parried, counter, immune: nothing; guard break (3) is a landed hit
	for _, kind in { 1, 2, 4, 5 } do
		expect.equal(#HitAudioLogic.hitCues("Stone", "Heavy", kind, true, 0, "High", half, audio, feel), 0)
	end
	expect.equal(#HitAudioLogic.hitCues("Stone", "Ender", 3, false, 0, "High", half, audio, feel), 1)
	-- the cap: one voice left -> tone only; none left -> nothing
	expect.equal(#HitAudioLogic.hitCues("Stone", "Heavy", 0, true, 11, "High", half, audio, feel), 1)
	expect.equal(#HitAudioLogic.hitCues("Stone", "Heavy", 0, true, 6, "Low", half, audio, feel), 0)
end

cases["review: a 0 layer is skipped without costing a voice; the rest still play"] = function()
	local plan = HitAudioLogic.plan("Heavy", 0, 0, "High", half, withIds({ 0, 222, 333 }), feel)
	expect.equal(#plan, 2)
	expect.equal(plan[1].name, "Body")
	expect.equal(plan[1].delay, 0)
	expect.equal(plan[2].name, "Tail")
	expect.equal(plan[2].delay, 0.09)
	expect.equal(plan[2].life, audio.Layers[3].life + 0.09)
	-- one free voice: the placeholder snap doesn't take it, the body does
	local tight = HitAudioLogic.plan("Light", 0, 11, "High", half, withIds({ 0, 222, 333 }), feel)
	expect.equal(#tight, 1)
	expect.equal(tight[1].name, "Body")
	-- non-integer / negative ids are treated as placeholders too
	expect.equal(#HitAudioLogic.plan("Light", 0, 0, "High", half, withIds({ -1, 0.5, 0 }), feel), 0)
end

cases["review: the voice cap follows the quality tier (Low 6, Medium 9, High 12)"] = function()
	local full = withIds({ 111, 222, 333 })
	expect.equal(HitAudioLogic.voiceCap("Low", audio), 6)
	expect.equal(HitAudioLogic.voiceCap("Medium", audio), 9)
	expect.equal(HitAudioLogic.voiceCap("High", audio), 12)
	expect.equal(HitAudioLogic.voiceCap("Bogus", audio), 6)
	expect.equal(#HitAudioLogic.plan("Ender", 0, 0, "Low", half, full, feel), 3)
	expect.equal(#HitAudioLogic.plan("Ender", 0, 4, "Low", half, full, feel), 2)
	expect.equal(#HitAudioLogic.plan("Ender", 0, 6, "Low", half, full, feel), 0)
	expect.equal(#HitAudioLogic.plan("Ender", 0, 6, "Medium", half, full, feel), 3)
	expect.equal(#HitAudioLogic.plan("Ender", 0, 12, "High", half, full, feel), 0)
	-- four simultaneous full stacks fill High exactly
	local active = 0
	for _ = 1, 5 do
		active += #HitAudioLogic.plan("Heavy", 0, active, "High", half, full, feel)
	end
	expect.equal(active, 12)
end

cases["review: blocked / parried / immune tails use the short tick; volumes scale with weight"] = function()
	local full = withIds({ 111, 222, 333 })
	-- gap 4: with the block cues pending (0) the light stack plays; its tail follows each kind's own pause
	-- (v43 fills both cues in Config, so this case zeroes them to keep the fallback covered)
	full.Cues = table.clone(full.Cues)
	full.Cues.Parry = table.clone(full.Cues.Parry :: any)
	full.Cues.Parry.id = 0
	full.Cues.BlockThud = table.clone(full.Cues.BlockThud :: any)
	full.Cues.BlockThud.id = 0
	local tails = { [1] = feel.HitStopBlock, [2] = feel.HitStopParry, [5] = feel.HitStopLight }
	for _, kind in { 1, 2, 5 } do
		local plan = HitAudioLogic.plan("Ender", kind, 0, "High", half, full, feel)
		expect.equal(plan[3].delay, tails[kind])
	end
	local light = HitAudioLogic.plan("Light", 0, 0, "High", half, full, feel)
	local ender = HitAudioLogic.plan("Ender", 0, 0, "High", half, full, feel)
	for index = 1, 3 do
		expect.truthy(ender[index].volume > light[index].volume)
		expect.truthy(ender[index].volume <= 1 and light[index].volume >= 0)
	end
end

-- R142 (R171 follow-up): Reduced Effects is a visual setting only. The client hit audio never reads it, never
-- listens for it and never mutes its SoundGroup; the per-tier voice cap (VfxBudget.tier -> MaxVoices) stays.
cases["R142: Reduced Effects never mutes hit audio; the tier voice cap stays"] = function()
	local fs = require("@lune/fs")
	local source = fs.readFile("src/client/Vfx/HitAudio.luau")
	local code = string.gsub(source, "%-%-[^\n]*", "") -- comments may mention the setting
	expect.equal(string.find(code, "reducedEffects", 1, true), nil, "HitAudio does not read Reduced Effects")
	expect.equal(string.find(code, "onChanged", 1, true), nil, "HitAudio does not listen for Reduced Effects")
	expect.truthy(string.find(code, "made.Volume = 1", 1, true), "the hit SoundGroup always plays at full volume")
	expect.truthy(string.find(code, "VfxBudget.tier()", 1, true), "the voice cap still follows the quality tier")
	-- The cap itself is per tier and the plan has no Reduced Effects input at all.
	expect.truthy(HitAudioLogic.voiceCap("Low", audio) < HitAudioLogic.voiceCap("High", audio))
	local full = withIds({ 111, 222, 333 })
	expect.equal(#HitAudioLogic.plan("Heavy", 0, 0, "High", half, full, feel), 3)
	expect.equal(#HitAudioLogic.plan("Heavy", 0, HitAudioLogic.voiceCap("Low", audio), "Low", half, full, feel), 0)
end

-- ── R-review 2026-10-23 (Audio and Pose Review) ──

-- A tiny scheduler standing in for task.delay: the whoosh is scheduled at MoveFx and checks the seam when it fires.
local function swingSim(events: { { at: number, what: string, kind: number? } }): number
	local starts: { [string]: any } = {}
	local timers: { { at: number, ref: any } } = {}
	local whooshes = 0
	local move = { id = "S.Skill", kind = "Melee", hits = { { at = 0.6 } } } :: any
	local lead = audio.Cues.Whoosh.lead
	local clock = 0
	local function advance(to: number)
		table.sort(timers, function(a, b)
			return a.at < b.at
		end)
		while timers[1] and timers[1].at <= to do
			local timer = table.remove(timers, 1) :: any
			if HitAudioLogic.swingLive(starts, "rig", timer.ref) then -- the rig is retained throughout
				whooshes += 1
			end
		end
		clock = to
	end
	for _, event in events do
		advance(event.at)
		if event.what == "move" then
			HitAudioLogic.swingCancel(starts, "rig")
			local ref = { at = clock }
			HitAudioLogic.swingStart(starts, "rig", ref)
			table.insert(timers, { at = clock + (HitAudioLogic.whooshDelay(move, audio) :: number), ref = ref })
		elseif event.what == "otherFx" then -- Dash / BreakFree / Blink / unknown id: early returns, still cancel
			HitAudioLogic.swingCancel(starts, "rig")
		elseif event.what == "hitAsVictim" or event.what == "hitAsAttacker" then
			local victimCut, attackerCut = HitAudioLogic.interrupts(event.kind :: number)
			if (event.what == "hitAsVictim" and victimCut) or (event.what == "hitAsAttacker" and attackerCut) then
				HitAudioLogic.swingCancel(starts, "rig")
			end
		end
	end
	advance(clock + 5)
	expect.truthy(0.6 - lead > 0.1, "the test swing is slow enough to interrupt")
	return whooshes
end

cases["R-review: an ordinary swing whooshes exactly once"] = function()
	expect.equal(swingSim({ { at = 0, what = "move" } }), 1)
end

cases["R-review: a slow swing interrupted before its whoosh timer (rig retained) plays zero whooshes"] = function()
	expect.equal(swingSim({ { at = 0, what = "move" }, { at = 0.05, what = "hitAsVictim", kind = 0 } }), 0, "stunned")
	expect.equal(
		swingSim({ { at = 0, what = "move" }, { at = 0.05, what = "hitAsVictim", kind = 3 } }),
		0,
		"guard break"
	)
	expect.equal(swingSim({ { at = 0, what = "move" }, { at = 0.05, what = "hitAsAttacker", kind = 2 } }), 0, "parried")
	expect.equal(
		swingSim({ { at = 0, what = "move" }, { at = 0.05, what = "hitAsAttacker", kind = 4 } }),
		0,
		"countered"
	)
	expect.equal(
		swingSim({ { at = 0, what = "move" }, { at = 0.05, what = "otherFx" } }),
		0,
		"BreakFree / Dash / Blink"
	)
	expect.equal(
		swingSim({ { at = 0, what = "move" }, { at = 0.05, what = "hitAsVictim", kind = 1 } }),
		1,
		"a blocked hit on the swinger does not interrupt"
	)
	expect.equal(
		swingSim({ { at = 0, what = "move" }, { at = 0.05, what = "hitAsAttacker", kind = 0 } }),
		1,
		"landing your own hit does not cancel your own whoosh"
	)
end

cases["R-review: a newer move replaces the old swing; only the newer one whooshes"] = function()
	expect.equal(swingSim({ { at = 0, what = "move" }, { at = 0.05, what = "move" } }), 1)
end

cases["R-review: interrupt sides come from the HitFx Kind (mirrors CombatService.interrupt)"] = function()
	local function both(kind: number): string
		local v, a = HitAudioLogic.interrupts(kind)
		return `{v}/{a}`
	end
	expect.equal(both(0), "true/false", "Hit")
	expect.equal(both(1), "false/false", "Blocked")
	expect.equal(both(2), "false/true", "Parried")
	expect.equal(both(3), "true/false", "Guard Break")
	expect.equal(both(4), "false/true", "Countered")
	expect.equal(both(5), "false/false", "Immune")
end

cases["R-review: the thud is per landed hit (a Surge's plain hits stay quiet, its ragdoll hit thuds)"] = function()
	local surge = {
		id = "Shield.Surge",
		kind = "Melee",
		hits = { { at = 0.15 }, { at = 0.25 }, { at = 0.35 }, { at = 0.45 }, { at = 0.6, ragdoll = 1 } },
	} :: any
	expect.equal(HitAudioLogic.thuds(surge), true, "the old move-level answer thudded on every hit")
	for index = 1, 4 do
		local hit = HitAudioLogic.landedHit(surge, "Shield.Surge", index)
		expect.equal(hit, surge.hits[index], `contact {index}`)
		expect.equal(HitAudioLogic.thudsHit(surge, hit), false, `plain contact {index}`)
	end
	expect.equal(
		HitAudioLogic.thudsHit(surge, HitAudioLogic.landedHit(surge, "Shield.Surge", 5)),
		true,
		"the ragdoll hit"
	)
	local slam = { id = "S.M1.Slam", kind = "Melee", hits = { { at = 0.3 } } } :: any
	expect.equal(
		HitAudioLogic.thudsHit(slam, HitAudioLogic.landedHit(slam, "S.M1.Slam", 1)),
		true,
		"the downslam still thuds"
	)
	expect.equal(HitAudioLogic.thudsHit(nil, nil), false)
	expect.equal(HitAudioLogic.landedHit({ id = "x", kind = "Self" } :: any, "x", 1), nil, "no hits, no match")
end

-- R232 MUST FIX (Codex R-review 2026-10-23, audio/poses): nearest arrival is not the landed contact.
cases["R232: a delayed ordinary hit is never the ragdoll contact (server-named identity, not arrival time)"] = function()
	local surge = {
		id = "Shield.Surge",
		kind = "Melee",
		hits = { { at = 0.15 }, { at = 0.25 }, { at = 0.35 }, { at = 0.45 }, { at = 0.6, ragdoll = 1 } },
	} :: any
	-- The review's counterexample: contact 4 (0.45) delivered late, at elapsed 0.55, is still contact 4.
	expect.equal(HitAudioLogic.hitAt, nil, "the arrival-time matcher is gone")
	local delayed = HitAudioLogic.landedHit(surge, "Shield.Surge", 4)
	expect.equal(delayed, surge.hits[4])
	expect.equal(HitAudioLogic.thudsHit(surge, delayed), false, "a late ordinary hit never thuds")
	-- Batched: all five arrive in one frame, in any order; each keeps its own identity.
	for _, index in { 5, 2, 4, 1, 3 } do
		local hit = HitAudioLogic.landedHit(surge, "Shield.Surge", index)
		expect.equal(HitAudioLogic.thudsHit(surge, hit), index == 5, `batched contact {index}`)
	end
	-- An old projectile/other move's contact after a newer MoveFx: a different move id never borrows this move.
	expect.equal(HitAudioLogic.landedHit(surge, "Shield.Older", 5), nil, "wrong move id")
	-- Missing/blocked/unknown contacts: 0, nil and out of range name nothing.
	expect.equal(HitAudioLogic.landedHit(surge, "Shield.Surge", 0), nil, "Hit 0 (counter / projectile spec)")
	expect.equal(HitAudioLogic.landedHit(surge, nil, 5), nil, "no Move")
	expect.equal(HitAudioLogic.landedHit(surge, "Shield.Surge", 6), nil, "out of range")
	-- Server side: identity by the hit table itself.
	expect.equal(HitAudioLogic.contactIndex(surge, surge.hits[5]), 5)
	expect.equal(HitAudioLogic.contactIndex(surge, { at = 0.6, ragdoll = 1 } :: any), 0, "a copy is not a contact")
	expect.equal(HitAudioLogic.contactIndex(nil, nil), 0)
end

cases["R-review: CombatFx cancels before MoveFx early returns, on interrupting hits, and thuds per hit"] = function()
	local fs = require("@lune/fs")
	local code = string.gsub(fs.readFile("src/client/Controllers/CombatFx.luau"), "%-%-[^\n]*", "")
	local _, e = string.find(code, "local function presentMove(", 1, true)
	assert(e, "MoveFx handler")
	local cancelAt = string.find(code, "HitAudioLogic.swingCancel(moveStarts, model)", e, true)
	local breakAt = string.find(code, 'data.Move == "BreakFree"', e, true)
	local blinkAt = string.find(code, 'move.effect == "Blink"', e, true)
	assert(cancelAt and breakAt and blinkAt)
	expect.truthy(cancelAt < breakAt and cancelAt < blinkAt, "cancel runs before every early return")
	expect.truthy(
		string.find(code, "HitAudioLogic.swingLive(moveStarts, model, ref)", 1, true),
		"whoosh checks the seam"
	)
	expect.truthy(string.find(code, "HitAudioLogic.interrupts(data.Kind)", 1, true), "hits cancel")
	expect.truthy(
		string.find(code, "HitAudioLogic.knocksDown(", 1, true),
		"per-hit thud (R353 Y2: thudsHit minus NoKnock)"
	)
	-- R232: identity from the server's HitFx, no elapsed-time guess anywhere in the hit handler.
	expect.truthy(
		string.find(code, "HitAudioLogic.landedHit(landedMove, data.Move, data.Hit)", 1, true),
		"landed contact from HitFx.Move + HitFx.Hit"
	)
	local hitAt = string.find(code, "Net.HitFx.On(function(data)", 1, true)
	assert(hitAt, "HitFx handler")
	local handler = string.sub(code, hitAt, (string.find(code, "Net.ProjectileSpawn.On(", hitAt, true)))
	expect.equal(string.find(handler, "os.clock()", 1, true), nil, "no arrival-time contact guess in HitFx")
	expect.equal(string.find(code, "HitAudioLogic.thuds(", 1, true), nil, "no move-level thud left")
	expect.equal(string.find(code, "moveStarts[model] = ref", 1, true), nil, "starts go through the seam")
end

-- R244 MUST FIX (Codex R242 fix review 2026-10-23, smoke S07 coverage): the REPLACED ref's own delayed whoosh is
-- silent. Per-ref accounting through the real seam (HitAudioLogic.swingStart / swingCancel / swingLive) with this
-- move's real whoosh delay: a total of 1 could hide "the old ref played, the new one didn't".
local function perRefWhoosh(events: { { at: number, ref: string } }, gate: ((any, any, any) -> boolean)?)
	local live = gate or HitAudioLogic.swingLive
	local starts: { [string]: any } = {}
	local timers: { { at: number, ref: any } } = {}
	local played: { [string]: number } = {}
	local playedAfterCancel: { [string]: number } = {}
	local canceledAt: { [string]: number } = {}
	local move = { id = "S.Skill", kind = "Melee", hits = { { at = 0.6 } } } :: any
	local delay = HitAudioLogic.whooshDelay(move, audio) :: number
	local function advance(to: number)
		table.sort(timers, function(a, b)
			return a.at < b.at
		end)
		while timers[1] and timers[1].at <= to do
			local timer = table.remove(timers, 1) :: any
			if live(starts, "rig", timer.ref) then
				played[timer.ref.name] = (played[timer.ref.name] or 0) + 1
				local cut = canceledAt[timer.ref.name]
				if cut and timer.at >= cut then
					playedAfterCancel[timer.ref.name] = (playedAfterCancel[timer.ref.name] or 0) + 1
				end
			end
		end
	end
	for _, event in events do
		advance(event.at)
		local old = starts["rig"]
		if old then
			canceledAt[old.name] = event.at -- what swingLog.canceledAt records (cancelReason "newer")
		end
		HitAudioLogic.swingCancel(starts, "rig") -- CombatFx: any MoveFx cancels before the early returns
		local ref = { name = event.ref }
		HitAudioLogic.swingStart(starts, "rig", ref)
		table.insert(timers, { at = event.at + delay, ref = ref })
	end
	advance(math.huge)
	return played, playedAfterCancel, delay
end

cases["R244: S07 replace: the replaced ref's delayed whoosh plays 0 (after canceledAt), the newer ref's plays 1"] = function()
	-- positive control (S07 K1): an unreplaced swing's own whoosh plays exactly once
	local control = perRefWhoosh({ { at = 0, ref = "control" } })
	expect.equal(control.control, 1, "control: the probe sees a whoosh")
	local played, afterCancel, delay = perRefWhoosh({ { at = 0, ref = "old" }, { at = 0.05, ref = "newer" } })
	expect.truthy(delay > 0.05, "the newer MoveFx lands before the old ref's whoosh timer")
	expect.equal(played.old, nil, "replaced ref: 0 whooshes")
	expect.equal(afterCancel.old, nil, "replaced ref: 0 whooshes after canceledAt")
	expect.equal(played.newer, 1, "the newer ref keeps its own whoosh")
	-- sensitivity control: a gate that records the cancel but only asks "is anything live?" plays the replaced
	-- ref's timer; this per-ref check catches it (a total count could not tell which ref played)
	local mutant = function(starts: any, key: any, ref: any): boolean
		return ref ~= nil and starts[key] ~= nil
	end
	local leaked, leakedAfter = perRefWhoosh({ { at = 0, ref = "old" }, { at = 0.05, ref = "newer" } }, mutant)
	expect.equal(leaked.old, 1, "the mutant gate leaks the replaced ref's whoosh")
	expect.equal(leakedAfter.old, 1, "...after its canceledAt")
end

cases["R244: CombatFx's whoosh timer gates on the ref it was scheduled for (captured before task.delay)"] = function()
	local fs = require("@lune/fs")
	local code = string.gsub(fs.readFile("src/client/Controllers/CombatFx.luau"), "%-%-[^\n]*", "")
	local refAt = string.find(code, "HitAudioLogic.swingStart(moveStarts, model, ref)", 1, true)
	local delayAt = string.find(code, "task.delay(whooshAt, function()", refAt or 1, true)
	assert(refAt and delayAt, "swingStart(ref) then the whoosh timer")
	local body = string.sub(code, delayAt, (string.find(code, "HitAudio.whoosh(", delayAt, true)))
	expect.truthy(
		string.find(body, "HitAudioLogic.swingLive(moveStarts, model, ref)", 1, true),
		"the timer asks the seam about ITS ref before playing"
	)
	expect.equal(string.find(body, "moveStarts[model]", 1, true), nil, "never 'whatever is live now'")
end

return cases
