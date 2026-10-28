-- roblox-dev/onboarding: the first-time tutorial's rules (Shared/Logic/OnboardingLogic).
local Config = require("../src/shared/Config")
local HudLayout = require("../src/shared/Logic/HudLayout")
local Logic = require("../src/shared/Logic/OnboardingLogic")
local SettingsModel = require("../src/shared/Logic/SettingsModel")
local expect = require("./lib/expect")

local cases = {}

local PHONES = {
	{ 800, 360 },
	{ 844, 390 },
	{ 750, 369 },
	{ 667, 375 },
	{ 1024, 600 },
	{ 390, 844 },
	{ 360, 800 },
	{ 320, 568 },
	{ 844, 320 },
}
local DESKTOPS = { { 1280, 720 }, { 1920, 1080 }, { 1024, 600 }, { 800, 600 } }

local function play(s: Logic.State, events: { Logic.Event }, now: number): number
	for _, e in events do
		now += 1
		Logic.event(s, e, now)
	end
	return now
end

cases["the full run: 4 hits, dash, block, skill finishes in order"] = function()
	local s = Logic.new(0)
	expect.equal(Logic.current(s), "Hit")
	play(s, { "Hit", "Hit", "Hit" }, 0)
	expect.equal(Logic.current(s), "Hit", "3 hits is not the string yet")
	expect.equal(s.hits, 3)
	Logic.event(s, "Hit", 4)
	expect.equal(Logic.current(s), "Dash")
	Logic.event(s, "Dash", 5)
	expect.equal(Logic.current(s), "Block")
	Logic.event(s, "Block", 6)
	expect.equal(Logic.current(s), "Ability")
	Logic.event(s, "Ability", 7)
	expect.truthy(s.finished and not s.skipped, "finished, not skipped")
	expect.equal(s.doneAt, 7)
	expect.equal(Logic.current(s), nil)
end

cases["only the current step's action counts (no ticking ahead)"] = function()
	local s = Logic.new(0)
	expect.truthy(not Logic.event(s, "Dash", 1), "dash during Hit ignored")
	expect.truthy(not Logic.event(s, "Ability", 1), "skill during Hit ignored")
	expect.equal(Logic.current(s), "Hit")
	play(s, { "Hit", "Hit", "Hit", "Hit" }, 1)
	expect.truthy(not Logic.event(s, "Block", 9), "block during Dash ignored")
	expect.truthy(not Logic.event(s, "Hit", 9), "extra hits during Dash ignored")
	expect.equal(Logic.current(s), "Dash")
	expect.truthy(not Logic.event(s, "Hit", 10) and s.hits == 4, "hit count frozen after step 1")
end

cases["skip ends it at once and is final"] = function()
	local s = Logic.new(0)
	Logic.skip(s, 2)
	expect.truthy(s.finished and s.skipped, "skipped")
	expect.truthy(not Logic.event(s, "Hit", 3), "no events after skip")
	expect.equal(Logic.tick(s, 100), nil, "no ticks after skip")
	Logic.skip(s, 9)
	expect.equal(s.doneAt, 2, "a second skip changes nothing")
end

cases["a stuck step moves on by itself after STEP_HELP s; the timer restarts per step"] = function()
	local s = Logic.new(0)
	expect.equal(Logic.tick(s, Logic.STEP_HELP - 0.1), nil, "not early")
	expect.equal(Logic.tick(s, Logic.STEP_HELP), "advanced", "moves on")
	expect.equal(Logic.current(s), "Dash")
	expect.equal(Logic.tick(s, Logic.STEP_HELP + 1), nil, "the timer restarts on the new step")
	Logic.event(s, "Dash", 20)
	expect.equal(Logic.tick(s, 20 + Logic.STEP_HELP - 1), nil, "an action restarts it too")
	expect.truthy(not s.skipped, "moving on is not a skip")
	-- Four stuck steps in a row still finish (not skipped) well inside the cap.
	local t = Logic.new(0)
	local now = 0
	for _ = 1, #Logic.STEPS do
		now += Logic.STEP_HELP
		expect.equal(Logic.tick(t, now), "advanced")
	end
	expect.truthy(t.finished and not t.skipped and now < Logic.TOTAL_CAP, "all four moved on")
end

cases["it can never trap a player: TOTAL_CAP ends it"] = function()
	local s = Logic.new(10)
	-- Keep the step timer fresh (actions keep landing) so only the cap can end it.
	s.stepStartedAt = 10 + Logic.TOTAL_CAP - 1
	expect.equal(Logic.tick(s, 10 + Logic.TOTAL_CAP - 1), nil, "running before the cap")
	expect.equal(Logic.tick(s, 10 + Logic.TOTAL_CAP), "capped", "ends at the cap")
	expect.truthy(s.finished and s.skipped, "counts as skipped")
	expect.equal(Logic.tick(s, 10 + Logic.TOTAL_CAP + 5), nil, "only once")
	expect.truthy(Logic.TOTAL_CAP >= 60 and Logic.TOTAL_CAP <= 180, "cap is generous but bounded")
end

cases["progress line: step, hit count, gamepad skip key"] = function()
	local s = Logic.new(0)
	Logic.event(s, "Hit", 1)
	expect.equal(Logic.progressText(s, "Touch"), "Step 1 of 4 - 1/4 hits")
	expect.equal(Logic.progressText(s, "Gamepad"), "Step 1 of 4 - 1/4 hits - View: skip")
	play(s, { "Hit", "Hit", "Hit" }, 1)
	expect.equal(Logic.progressText(s, "Keyboard"), "Step 2 of 4")
	Logic.skip(s, 9)
	expect.equal(Logic.progressText(s, "Keyboard"), "")
end

cases["the designed length is 30-60 s for a new player"] = function()
	-- Intro 2.5 s + about 6-12 s per step + the 3 s done card; a stuck step moves on after 15 s.
	local intro, perStep, done = 2.5, 9, Logic.DONE_HOLD
	local typical = intro + perStep * #Logic.STEPS + done
	expect.truthy(typical >= 30 and typical <= 60, `typical run {typical}s`)
	expect.truthy(intro + Logic.STEP_HELP * #Logic.STEPS + done <= 70, "worst case (every step stuck) stays short")
end

cases["show once: saved or session flag skips; a slow save never blocks past SAVE_WAIT"] = function()
	expect.equal(Logic.decide(nil, nil, nil, 0), "show", "no save system: show")
	expect.equal(Logic.decide(nil, nil, "off", 0), "show", "save off: show")
	expect.equal(Logic.decide(true, nil, "ready", 0), "skip", "saved done")
	expect.equal(Logic.decide(nil, true, nil, 0), "skip", "done this session (or skipped)")
	expect.equal(Logic.decide(false, false, "ready", 0), "show", "saved not done")
	expect.equal(Logic.decide(nil, nil, "loading", 1), "wait", "save still loading")
	expect.equal(Logic.decide(nil, nil, "loading", Logic.SAVE_WAIT), "show", "gives up waiting")
	expect.equal(Logic.decide(true, nil, "loading", 0), "skip", "a known done flag wins")
	expect.truthy(Logic.SAVE_WAIT <= 10, "bounded wait")
end

cases["fighter snapshot -> events: block phase, fresh dash and skill cooldowns"] = function()
	local function has(list: { Logic.Event }, e: Logic.Event): boolean
		return table.find(list, e) ~= nil
	end
	expect.truthy(has(Logic.fighterEvents(nil, 1, {}), "Block"), "phase 1 = blocking")
	expect.equal(#Logic.fighterEvents(nil, 0, {}), 0, "idle: nothing")
	expect.equal(#Logic.fighterEvents(nil, 3, {}), 0, "stunned is not blocking")
	expect.truthy(has(Logic.fighterEvents({}, 0, { DashSide = 1.4 }), "Dash"), "side dash")
	expect.truthy(has(Logic.fighterEvents({}, 0, { DashFrontBack = 2 }), "Dash"), "front/back dash")
	expect.truthy(has(Logic.fighterEvents({}, 2, { S1 = 6 }), "Ability"), "skill 1")
	expect.truthy(has(Logic.fighterEvents({}, 2, { U3 = 6 }), "Ability"), "surge skill 3")
	expect.truthy(not has(Logic.fighterEvents({}, 2, { M1 = 0.5 }), "Ability"), "M1 is not a skill")
	expect.truthy(not has(Logic.fighterEvents({}, 0, { SurgeShared = 3 }), "Ability"), "surge lockout is not a skill")
	-- A cooldown ticking down is not a new use; one that restarts (goes up) is.
	expect.equal(#Logic.fighterEvents({ S1 = 5 }, 0, { S1 = 4.5 }), 0, "ticking down")
	expect.truthy(has(Logic.fighterEvents({ S1 = 0.2 }, 0, { S1 = 6 }), "Ability"), "restarted")
	expect.truthy(has(Logic.fighterEvents({ S2 = 0 }, 0, { S2 = 6 }), "Ability"), "from ready")
	expect.equal(#Logic.fighterEvents({}, 0, { S1 = 0 }), 0, "a ready (0) cooldown is no use")
	expect.truthy(Logic.isSkillKey("S4") and not Logic.isSkillKey("S5") and not Logic.isSkillKey("DashSide"))
end

cases["prompts: every device has every step; keys match Controllers/Input"] = function()
	for _, device in { "Keyboard", "Gamepad", "Touch" } do
		for _, step in Logic.STEPS do
			local p = Logic.prompt(device, step)
			expect.truthy(#p.title > 0 and #p.title <= 28, `{device} {step} title short`)
			local max = Logic.DETAIL_MAX[device]
			expect.truthy(#p.detail > 0 and #p.detail <= max, `{device} {step} detail fits: {#p.detail}/{max}`)
			if device == "Touch" then
				expect.truthy(p.target ~= nil and p.key == nil, `{device} {step} points at a button`)
			end
		end
	end
	-- The intro and done cards share the same detail row, so they fit the narrowest (touch) budget too.
	for _, card in { Logic.INTRO, Logic.DONE } do
		expect.truthy(#card.title <= 28 and #card.detail <= Logic.DETAIL_MAX.Touch, `"{card.detail}" fits a phone`)
	end
	local kb, pad = "Keyboard", "Gamepad"
	expect.equal(Logic.prompt(kb, "Dash").key, "Q")
	expect.equal(Logic.prompt(kb, "Block").key, "F")
	expect.equal(Logic.prompt(kb, "Ability").key, "1")
	expect.equal(Logic.prompt(pad, "Hit").key, "R2")
	expect.equal(Logic.prompt(pad, "Dash").key, "L1")
	expect.equal(Logic.prompt(pad, "Block").key, "L2")
	expect.equal(Logic.prompt(pad, "Ability").key, "X")
	expect.equal(Logic.prompt(nil, "Hit").title, Logic.prompt(kb, "Hit").title, "unknown device = keyboard")
	expect.equal(Logic.device("Touch"), "Touch")
	expect.equal(Logic.device("VR"), "Keyboard")
end

cases["touch prompts point at real HUD buttons on every phone"] = function()
	local names = {}
	for _, b in HudLayout.TOUCH_BUTTONS do
		names[`Touch_{b.action}`] = true
	end
	for _, size in PHONES do
		local w, h = size[1], size[2]
		local hud = HudLayout.hud(w, h, true, Config.Ui.MinTouch)
		for _, step in Logic.STEPS do
			local target = Logic.prompt("Touch", step).target :: string
			expect.truthy(names[target] or target == "Hotbar_Skill1", `{target} is a HUD element name`)
			local r = Logic.layoutTarget(hud, target)
			expect.truthy(r ~= nil, `{w}x{h}: {target} exists in the layout`)
			local ring = Logic.ring(r :: HudLayout.Rect)
			expect.truthy(ring.w >= 44 and ring.h >= 44, "ring at least a touch target")
		end
	end
	expect.equal(Logic.layoutTarget(HudLayout.hud(800, 360, true), "Touch_Nope"), nil)
end

cases["kid-safe copy: no scary or mean words, no shouting"] = function()
	local banned = { "kill", "die", "dead", "blood", "stupid", "noob", "hate", "loser", "murder" }
	local texts = { Logic.INTRO.title, Logic.INTRO.detail, Logic.DONE.title, Logic.DONE.detail }
	for _, device in { "Keyboard", "Gamepad", "Touch" } do
		for _, step in Logic.STEPS do
			local p = Logic.prompt(device, step)
			table.insert(texts, p.title)
			table.insert(texts, p.detail)
		end
	end
	for _, text in texts do
		local lower = string.lower(text)
		for _, word in banned do
			expect.truthy(not string.find(lower, `%f[%a]{word}%f[%A]`), `"{text}" has "{word}"`)
		end
		expect.truthy(text ~= string.upper(text), `"{text}" is not all caps`)
	end
end

cases["card: inside the safe area, clear of every HUD block, phone-readable"] = function()
	for _, set in { { PHONES, true }, { DESKTOPS, false } } do
		for _, size in set[1] :: { { number } } do
			local w, h = size[1], size[2]
			local touch = set[2] :: boolean
			local label = `{w}x{h} {if touch then "touch" else "desktop"}`
			local hud = HudLayout.hud(w, h, touch, Config.Ui.MinTouch)
			local r = Logic.card(w, h, hud)
			expect.truthy(HudLayout.inside(r, w, h), `{label}: inside`)
			expect.truthy(r.w >= Logic.CARD_MIN_W, `{label}: wide enough ({r.w})`)
			for i, b in Logic.blockers(hud) do
				if b.w > 0 and b.h > 0 then
					expect.truthy(not HudLayout.overlaps(r, b), `{label}: card overlaps blocker {i}`)
				end
			end
			for _, b in hud.buttons do
				expect.truthy(not HudLayout.overlaps(r, HudLayout.buttonRect(b)), `{label}: clear of {b.action}`)
			end
			-- The feed and combo counter are cleared everywhere but the narrowest portrait phone.
			if not (w == 320 and h == 568) then
				for i, b in Logic.softBlockers(hud) do
					expect.truthy(not HudLayout.overlaps(r, b), `{label}: card overlaps soft blocker {i}`)
				end
			end
			-- SKIP is a full touch target inside the card, and the detail row starts under it.
			local m = Logic.metrics(r.tight)
			local rows, skip = m.rows, m.skip
			expect.equal(r.h, m.h)
			expect.truthy(skip.h >= Config.Ui.MinTouch and skip.inset + skip.h <= rows.detail, `{label}: skip`)
			expect.truthy(rows.detail + rows.detailH <= r.h - 2, `{label}: detail row inside the card`)
			-- A full-width detail line holds DETAIL_MAX characters at the minimum text size (~0.6 em per char).
			local device = if touch then "Touch" else "Keyboard"
			local room = (r.w - 24) / (m.text.min * 0.6)
			expect.truthy(room >= Logic.DETAIL_MAX[device], `{label}: {math.floor(room)} chars of room`)
			if not touch then
				expect.truthy(r.w >= 340, `{label}: desktop card wide`)
			end
		end
	end
	expect.truthy(Logic.TEXT.title >= 18 and Logic.TEXT.detail >= 14, "phone-readable text sizes")
	expect.truthy(Logic.TEXT.min >= 12 and Logic.TEXT.progress >= 12, "nothing shrinks under 12 px")
end

cases["Reduced Motion, Camera Motion 0 and Low graphics: a still ring"] = function()
	expect.truthy(Logic.animated(false, "High"), "default pulses")
	expect.truthy(Logic.animated(false, "Medium"), "medium pulses")
	expect.truthy(not Logic.animated(true, "High"), "still prefs: no pulse")
	expect.truthy(not Logic.animated(false, "Low"), "Low graphics: no pulse")
	-- The pulse is a slow alpha wave (period >= 1 s), so it never reads as a flash.
	expect.truthy(Logic.PULSE_PERIOD >= 1, "slow")
	for t = 0, 2.4, 0.1 do
		local v = Logic.pulse(t)
		expect.truthy(v >= 0 and v <= 1, "pulse in 0..1")
	end
	expect.truthy(math.abs(Logic.pulse(0)) < 1e-9, "starts solid")
end

cases["the tutorial flag is not a Settings row (Settings stays session prefs)"] = function()
	for _, row in SettingsModel.ROWS do
		expect.truthy(row.attribute ~= Logic.SESSION_ATTRIBUTE, "not a settings row")
	end
	expect.truthy(Logic.SAVED_ATTRIBUTE ~= Logic.SESSION_ATTRIBUTE, "server and client flags differ")
end

return cases
