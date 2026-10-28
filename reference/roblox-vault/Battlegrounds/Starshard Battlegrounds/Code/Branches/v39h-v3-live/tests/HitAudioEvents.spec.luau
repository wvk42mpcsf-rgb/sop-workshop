-- R345 (codex/perf-pass): the five empty event-audio slots (Uppercut, GuardBreak, Ragdoll, BreakFree, Surge).
-- They ship at id 0 (no uploads): every one must be a safe no-op until a human fills it, the picker of which
-- event a HitFx adds follows the server's outcome only, and Parry / BlockThud stay pending (0).
local Config = require("../src/shared/Config")
local HitAudioLogic = require("../src/shared/Logic/HitAudioLogic")
local expect = require("./lib/expect")

local audio = Config.Feel.Audio :: HitAudioLogic.AudioConfig
local EVENTS = { "Uppercut", "GuardBreak", "Ragdoll", "BreakFree", "Surge" }
local cases = {}

local function roll(): number
	return 0.5
end

local function withId(name: string, id: number): HitAudioLogic.AudioConfig
	local copy = table.clone(audio) :: any
	copy.Cues = table.clone(audio.Cues)
	copy.Cues.Events = table.clone(audio.Cues.Events :: any)
	copy.Cues.Events[name] = table.clone(copy.Cues.Events[name])
	copy.Cues.Events[name].id = id
	return copy
end

cases["all five event slots exist, ship at 0 and are listed as Event.<name> in PendingIds"] = function()
	local events = audio.Cues.Events :: { [string]: HitAudioLogic.SimpleCue }
	local pending = {}
	for _, name in audio.PendingIds do
		pending[name] = true
	end
	for _, name in EVENTS do
		expect.truthy(events[name] ~= nil, `Events.{name} exists`)
		expect.equal(events[name].id, 0, `Events.{name} ships empty (no upload)`)
		expect.truthy(pending[`Event.{name}`], `Event.{name} is pending`)
	end
end

cases["Parry and BlockThud stay 0"] = function()
	expect.equal((audio.Cues.Parry :: HitAudioLogic.SimpleCue).id, 0, "Parry")
	expect.equal((audio.Cues.BlockThud :: HitAudioLogic.SimpleCue).id, 0, "BlockThud")
end

cases["a 0 slot is a no-op on every tier and voice count (nothing to create)"] = function()
	for _, name in EVENTS do
		for _, tier in { "Low", "Medium", "High" } do
			expect.equal(HitAudioLogic.eventCue(name, 0, tier, roll, audio), nil, `{name} on {tier}`)
		end
	end
	expect.equal(HitAudioLogic.eventCue("NotAnEvent", 0, "High", roll, audio), nil, "unknown name")
end

cases["a filled slot plays one voice, and still respects the voice cap"] = function()
	local filled = withId("GuardBreak", 123456)
	local voice = HitAudioLogic.eventCue("GuardBreak", 0, "High", roll, filled)
	expect.truthy(voice ~= nil, "filled slot plays")
	expect.equal((voice :: any).id, 123456, "its id")
	expect.equal((voice :: any).delay, 0, "no delay")
	local cap = HitAudioLogic.voiceCap("Low", filled)
	expect.equal(HitAudioLogic.eventCue("GuardBreak", cap, "Low", roll, filled), nil, "no voice left: nothing")
end

cases["hitEvents follows the server outcome: guard break, launcher, ragdolling contact; soft kinds add nothing"] = function()
	expect.equal(table.concat(HitAudioLogic.hitEvents(3, nil, false), ","), "GuardBreak", "Kind 3")
	expect.equal(table.concat(HitAudioLogic.hitEvents(0, nil, true), ","), "Uppercut", "landed launcher")
	local ragdollHit = { at = 0, ragdoll = 1.2 } :: any
	expect.equal(table.concat(HitAudioLogic.hitEvents(0, ragdollHit, false), ","), "Ragdoll", "ragdolling contact")
	expect.equal(table.concat(HitAudioLogic.hitEvents(0, ragdollHit, true), ","), "Uppercut,Ragdoll", "both")
	expect.equal(#HitAudioLogic.hitEvents(0, { at = 0 } :: any, false), 0, "plain landed hit")
	for _, kind in { 1, 2, 4, 5 } do
		expect.equal(#HitAudioLogic.hitEvents(kind, ragdollHit, true), 0, `soft kind {kind}`)
	end
end

return cases
