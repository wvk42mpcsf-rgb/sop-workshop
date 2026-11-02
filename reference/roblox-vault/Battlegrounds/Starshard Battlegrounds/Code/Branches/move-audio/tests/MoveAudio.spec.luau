-- Gap 10 (Claude's Starshard Movement Audio Spec 2026-10-23, codex/move-audio): movement audio, ambience and the
-- Surge music cue. Pure logic (Shared/Logic/MoveAudioLogic) plus wiring greps for Vfx/MoveAudio, Vfx/AudioBus and
-- the HitAudio bus parent. Fake values only; no real clock.
local fs = require("@lune/fs")
local Config = require("../src/shared/Config")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local MoveAudioLogic = require("../src/shared/Logic/MoveAudioLogic")
local expect = require("./lib/expect")

local audio = Config.Feel.Audio :: MoveAudioLogic.AudioConfig
local move = audio.Move
local music = audio.Music
local cases = {}

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

-- A config copy with every pending id filled (so voice shapes can be checked as they will play).
local function filled(): MoveAudioLogic.MoveConfig
	local copy = table.clone(move) :: any
	copy.Dash = table.clone(move.Dash)
	for _, kind in { "Side", "Back", "Forward" } do
		copy.Dash[kind] = table.clone((move.Dash :: any)[kind])
		copy.Dash[kind].id = 111
	end
	return copy
end

cases["dash: the server's Dash.0 / 1 / 2 / 3 map to forward / back / side; anything else is ignored"] = function()
	expect.equal(MoveAudioLogic.dashKind("Dash.0"), "Forward")
	expect.equal(MoveAudioLogic.dashKind("Dash.1"), "Back")
	expect.equal(MoveAudioLogic.dashKind("Dash.2"), "Side")
	expect.equal(MoveAudioLogic.dashKind("Dash.3"), "Side")
	expect.equal(MoveAudioLogic.dashKind("Dash.4"), nil)
	expect.equal(MoveAudioLogic.dashKind("Stone.Boulder"), nil)
	expect.equal(MoveAudioLogic.dashKind(nil), nil)
	expect.equal(MoveAudioLogic.dashVoice("Side", 0.5, move), nil, "pending dash ids are silent")
	local v = MoveAudioLogic.dashVoice("Forward", 0.5, filled()) :: MoveAudioLogic.Voice
	expect.truthy(v.sound == "rbxassetid://111" and v.headroom == 1 and near(v.pitch, 0.85) and v.volume == 0.4)
	local b = MoveAudioLogic.dashVoice("Back", 0.5, filled()) :: MoveAudioLogic.Voice
	expect.truthy(near(b.pitch, 0.9) and b.headroom == 2)
end

cases["weight class: audio-only, the Stance Spec's class (= hero data weight, read only), override wins"] = function()
	local expected = {
		Stone = "Heavy",
		Ferrovane = "Heavy",
		Ember = "Light",
		Talonix = "Light",
		Hopscotch = "Light",
		Shield = "Medium",
		Prism = "Medium",
		Tenfold = "Medium",
		Hexcharge = "Medium",
	}
	for _, hero in HeroRegistry.order do
		expect.equal(MoveAudioLogic.weightClass(hero.id, move), expected[hero.id], hero.id)
	end
	expect.equal(MoveAudioLogic.weightClass(nil, move), "Medium")
	local custom = table.clone(move) :: any
	custom.WeightOverride = { Shield = "Heavy", Prism = "Nope" }
	expect.equal(MoveAudioLogic.weightClass("Shield", custom), "Heavy")
	expect.equal(MoveAudioLogic.weightClass("Prism", custom), "Medium", "a bad override is ignored")
	local source = fs.readFile("src/shared/Logic/MoveAudioLogic.luau")
	expect.truthy(string.find(source, "knockbackTaken") == nil, "never reads the combat knockback table")
	expect.truthy(string.find(source, "%.weight%s*=") == nil, "never writes hero weight")
end

cases["steps: surface by material, Rubble / Metal fall back to Hard while pending, weight shapes volume / pitch"] = function()
	expect.equal(MoveAudioLogic.surface("Concrete", move), "Hard")
	expect.equal(MoveAudioLogic.surface("Cobblestone", move), "Rubble")
	expect.equal(MoveAudioLogic.surface("DiamondPlate", move), "Metal")
	expect.equal(MoveAudioLogic.surface("Air", move), nil)
	expect.equal(MoveAudioLogic.surface("Water", move), nil)
	local _, used = MoveAudioLogic.stepCue("Metal", move)
	expect.equal(used, "Hard")
	local heavy = MoveAudioLogic.stepVoice("Rubble", "Heavy", false, 0.5, move) :: MoveAudioLogic.Voice
	local light = MoveAudioLogic.stepVoice("Rubble", "Light", true, 0.5, move) :: MoveAudioLogic.Voice
	expect.equal(heavy.name, "Steps.Hard")
	expect.equal(heavy.sound, move.Steps.Hard.builtin)
	expect.truthy(near(heavy.volume, 0.25) and near(light.volume, 0.12))
	expect.truthy(near(heavy.pitch, 0.85 + 0.04) and near(light.pitch, 1.12 - 0.04), "weight pitch, L / R alternate")
	expect.equal(heavy.headroom, 5, "footsteps are always the first to drop")
	expect.equal(MoveAudioLogic.stepVoice(nil, "Heavy", false, 0.5, move), nil, "no step in the air")
end

cases["steps: one per Stride of ground covered, alternating feet; none below MinSpeed or on NaN"] = function()
	expect.truthy(near(MoveAudioLogic.stepInterval(16, move) :: number, 5.4 / 16))
	expect.equal(MoveAudioLogic.stepInterval(1, move), nil)
	expect.equal(MoveAudioLogic.stepInterval(0 / 0, move), nil)
	local stepper = MoveAudioLogic.newStepper()
	local steps, feet = 0, {}
	for _ = 1, 60 do -- 1 s at 16 studs/s: 16 / 5.4 -> 2 steps
		local due, left = MoveAudioLogic.stepDue(stepper, 16, 1 / 60, move)
		if due then
			steps += 1
			table.insert(feet, left)
		end
	end
	expect.equal(steps, 2)
	expect.truthy(feet[1] ~= feet[2], "alternating")
	MoveAudioLogic.stepDue(stepper, 0, 1 / 60, move)
	expect.equal(stepper.distance, 0, "standing resets the stride")
end

cases["land: heavy on a fast fall or long airtime; none within 0.3 s of a GroundThud on that body"] = function()
	expect.equal(MoveAudioLogic.landKind(20, 0.3, move), "Light")
	expect.equal(MoveAudioLogic.landKind(50, 0.1, move), "Heavy")
	expect.equal(MoveAudioLogic.landKind(10, 0.6, move), "Heavy")
	expect.equal(MoveAudioLogic.landKind(0 / 0, 1, move), "Light")
	expect.truthy(MoveAudioLogic.skipLand(100, 100.25, move), "within the thud window: thud only (smoke h)")
	expect.truthy(not MoveAudioLogic.skipLand(100, 100.31, move))
	expect.truthy(not MoveAudioLogic.skipLand(nil, 100, move))
	local heavy = MoveAudioLogic.landVoice("Heavy", "Heavy", 0.5, move) :: MoveAudioLogic.Voice
	expect.truthy(heavy.volume < 0.5, "under the GroundThud's 0.5")
	expect.truthy(near(heavy.pitch, 0.9), "Heavy class lands lower")
	expect.equal(heavy.headroom, 1)
	local jump = MoveAudioLogic.jumpVoice("Light", 0.5, move) :: MoveAudioLogic.Voice
	expect.truthy(near(jump.volume, 0.18) and jump.headroom == 4)
end

cases["voices: one MaxVoices pool with the hit mix; footsteps and jump drop first, forward dash and hits still play"] = function()
	local cap = audio.MaxVoices.High
	-- Smoke (b): the pool at MaxVoices - 2.
	local active = cap - 2
	expect.truthy(not MoveAudioLogic.admit(move.Steps.Hard.headroom, active, "High", audio), "footstep skipped")
	expect.truthy(not MoveAudioLogic.admit(move.Jump.headroom, active, "High", audio), "jump skipped")
	expect.truthy(MoveAudioLogic.admit(move.Dash.Forward.headroom, active, "High", audio), "forward dash plays")
	expect.truthy(MoveAudioLogic.admit(0, cap - 1, "High", audio), "a hit layer (headroom 0) plays")
	-- Ranks: steps 5 > jump / light land 4 > side / back dash 2 > heavy land / forward dash 1 > hits 0.
	expect.truthy(move.Steps.Hard.headroom > move.Jump.headroom)
	expect.equal(move.Land.Light.headroom, move.Jump.headroom)
	expect.truthy(move.Jump.headroom > move.Dash.Side.headroom and move.Dash.Side.headroom == move.Dash.Back.headroom)
	expect.truthy(move.Dash.Side.headroom > move.Dash.Forward.headroom)
	expect.equal(move.Land.Heavy.headroom, move.Dash.Forward.headroom)
	-- Movement sounds alone never take the voices a full hit stack needs: steps stop with 5 left.
	local filledPool = 0
	while MoveAudioLogic.admit(move.Steps.Hard.headroom, filledPool, "Low", audio) do
		filledPool += 1
	end
	expect.equal(audio.MaxVoices.Low - filledPool, 5)
end

cases["others' footsteps: the closest 2 within 30 studs; none on Low"] = function()
	local sources = {
		{ id = "a", distance = 25 },
		{ id = "b", distance = 5 },
		{ id = "c", distance = 31 },
		{ id = "d", distance = 12 },
		{ id = "e", distance = 0 / 0 },
	}
	local picked = MoveAudioLogic.pickStepSources(sources, "High", move)
	expect.equal(table.concat(picked :: { string }, ","), "b,d")
	expect.equal(#MoveAudioLogic.pickStepSources(sources, "Low", move), 0)
end

cases["Surge music: one shared cue, PerHero override; owner 0.3, others 0.1 within 40, none if you're in Surge"] = function()
	expect.equal(MoveAudioLogic.musicTrack("Ember", music), nil, "pending: silent")
	local m = table.clone(music) :: any
	m.Surge = table.clone(music.Surge)
	m.Surge.id = 9043368681
	m.PerHero = { Stone = 9038163879, Ember = 0 }
	expect.equal(MoveAudioLogic.musicTrack("Ember", m), "rbxassetid://9043368681", "shared cue")
	expect.equal(MoveAudioLogic.musicTrack("Stone", m), "rbxassetid://9038163879", "optional override")
	expect.equal(MoveAudioLogic.musicVolume(true, 0, true, music), 0.3)
	expect.equal(MoveAudioLogic.musicVolume(false, 39, false, music), 0.1)
	expect.equal(MoveAudioLogic.musicVolume(false, 41, false, music), nil)
	expect.equal(MoveAudioLogic.musicVolume(false, 10, true, music), nil, "only your own while in Surge")
	-- Envelope: 0.4 s in, 0.8 s out on Surge end, 0.1 s hard stop.
	expect.equal(MoveAudioLogic.musicGain(100, 100, nil, false, music), 0)
	expect.truthy(near(MoveAudioLogic.musicGain(100.2, 100, nil, false, music), 0.5))
	expect.equal(MoveAudioLogic.musicGain(110, 100, nil, false, music), 1)
	expect.truthy(near(MoveAudioLogic.musicGain(110.4, 100, 110, false, music), 0.5))
	expect.truthy(near(MoveAudioLogic.musicGain(110.8, 100, 110, false, music), 0), "gone within 1 s of Surge end")
	expect.truthy(near(MoveAudioLogic.musicGain(110.1, 100, 110, true, music), 0), "hard stop within 0.2 s")
	expect.equal(music.Surge.looped, true)
end

cases["ambience: thunder 25-45 s, debris 12-25 s (half as often on Low) at 40-90 studs; buses NaN-safe"] = function()
	local thunder, debris = audio.Ambience.Thunder, audio.Ambience.Debris
	expect.equal(MoveAudioLogic.nextAt(100, thunder, "High", 0), 125)
	expect.equal(MoveAudioLogic.nextAt(100, thunder, "High", 1), 145)
	expect.equal(MoveAudioLogic.nextAt(100, debris, "High", 0), 112)
	expect.equal(MoveAudioLogic.nextAt(100, debris, "Low", 0), 124)
	local dx, dz = MoveAudioLogic.debrisOffset(debris, 0.3, 0)
	expect.truthy(near(math.sqrt(dx * dx + dz * dz), 40))
	dx, dz = MoveAudioLogic.debrisOffset(debris, 0.7, 1)
	expect.truthy(near(math.sqrt(dx * dx + dz * dz), 90))
	expect.equal(MoveAudioLogic.busVolume(nil, 0.7), 0.7)
	expect.equal(MoveAudioLogic.busVolume(0 / 0, 1), 1)
	expect.equal(MoveAudioLogic.busVolume(2, 1), 1)
	expect.equal(MoveAudioLogic.busVolume(0, 1), 0)
	expect.equal(audio.Buses.SfxDefault, 1)
	expect.equal(audio.Buses.MusicDefault, 0.7)
	expect.equal(audio.Music.Duck.Ratio, 4)
	expect.equal(audio.Ambience.Duck.Ratio, 2)
end

cases["wiring: buses, side-chain ducks, shared voice pool, hooks from CombatFx, Reduced Effects mutes nothing"] = function()
	local strip = function(path: string): string
		return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
	end
	local bus = strip("src/client/Vfx/AudioBus.luau")
	for _, name in { "StarshardSfx", "StarshardMoveSfx", "StarshardAmbience", "StarshardMusic" } do
		expect.truthy(string.find(bus, `"{name}"`) ~= nil, `AudioBus makes {name}`)
	end
	expect.truthy(string.find(bus, 'group%("StarshardMoveSfx", AudioBus%.sfx%(%)%)') ~= nil, "move under SFX")
	expect.truthy(string.find(bus, 'group%("StarshardAmbience", AudioBus%.sfx%(%)%)') ~= nil, "ambience under SFX")
	expect.truthy(string.find(bus, 'group%("StarshardMusic", SoundService%)') ~= nil, "music its own bus")
	expect.truthy(string.find(bus, "c%.SideChain = hit") ~= nil, "ducked by the hit bus")
	expect.truthy(string.find(bus, '"Set_SfxVolume"') and string.find(bus, '"Set_MusicVolume"'), "the two sliders")
	local hit = strip("src/client/Vfx/HitAudio.luau")
	expect.truthy(string.find(hit, "made%.Volume = 1") ~= nil, "StarshardHitSfx stays 1 (R142)")
	expect.truthy(string.find(hit, "made%.Parent = AudioBus%.sfx%(%)") ~= nil, "under the SFX slider")
	local client = strip("src/client/Vfx/MoveAudio.luau")
	expect.truthy(string.find(client, "MoveAudioLogic%.admit%(voice%.headroom, HitAudio%.activeVoices%(%)") ~= nil)
	expect.truthy(string.find(client, "HitAudio%.holdVoice%(voice%.life%)") ~= nil, "short sounds hold a voice")
	expect.truthy(string.find(client, "SurgeMusic") and string.find(client, "AudioBus%.music%(%)"), "music bus")
	expect.truthy(string.find(client, "reducedEffects") == nil, "Reduced Effects never mutes audio")
	for _, banned in { "WalkSpeed", "JumpPower", "FireServer", "FieldOfView", "AssemblyLinearVelocity =" } do
		expect.truthy(string.find(client, banned) == nil, `MoveAudio never touches {banned}`)
	end
	local fx = strip("src/client/Controllers/CombatFx.luau")
	expect.truthy(string.find(fx, "MoveAudio%.dash%(model, data%.Move%)") ~= nil, "dash from MoveFx")
	expect.truthy(string.find(fx, "MoveAudio%.noteThud%(victim%)") ~= nil, "thud from HitFx")
	expect.truthy(string.find(fx, "MoveAudio%.surge%(model, hero%.id%)") ~= nil, "music from SurgeCinematic")
	local main = strip("src/client/Main.client.luau")
	expect.truthy(string.find(main, 'start%("MoveAudio", MoveAudio%)') ~= nil)
end

return cases
