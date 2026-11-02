-- Gap 10 (Claude's Starshard Movement Audio Spec 2026-10-23, codex/move-audio): movement audio, ambience and the
-- Surge music cue. Pure logic (Shared/Logic/MoveAudioLogic) plus wiring greps for Vfx/MoveAudio, Vfx/AudioBus and
-- the HitAudio bus parent. Fake values only; no real clock.
local fs = require("@lune/fs")
local Config = require("../src/shared/Config")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local FeelLogic = require("../src/shared/Logic/FeelLogic")
local HitAudioLogic = require("../src/shared/Logic/HitAudioLogic")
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
	-- codex/movement-optin: the spec's candidate ids are wired (SOUND_IDS); a pending (0) dash id stays silent.
	local pendingDash = table.clone(move) :: any
	pendingDash.Dash = table.clone(move.Dash)
	pendingDash.Dash.Side = table.clone(move.Dash.Side)
	pendingDash.Dash.Side.id = 0
	expect.equal(MoveAudioLogic.dashVoice("Side", 0.5, pendingDash), nil, "pending dash ids are silent")
	local side = MoveAudioLogic.dashVoice("Side", 0.5, move) :: MoveAudioLogic.Voice
	expect.equal(side.sound, `rbxassetid://{Config.Feel.Audio.Ids.DashSide}`, "shipped side dash plays its candidate")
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
		Storm = "Heavy",
		Rune = "Heavy",
		Steel = "Medium",
		Claw = "Medium",
		Rift = "Light",
		Swing = "Light",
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
	-- codex/movement-optin wires Rubble / Metal candidates; the fallback is checked on a pending copy.
	local _, shipped = MoveAudioLogic.stepCue("Metal", move)
	expect.equal(shipped, "Metal", "Metal candidate is wired")
	local pendingSteps = table.clone(move) :: any
	pendingSteps.Steps = table.clone(move.Steps)
	pendingSteps.Steps.Rubble = table.clone(move.Steps.Rubble)
	pendingSteps.Steps.Metal = table.clone(move.Steps.Metal)
	pendingSteps.Steps.Rubble.id, pendingSteps.Steps.Metal.id = 0, 0
	local _, used = MoveAudioLogic.stepCue("Metal", pendingSteps)
	expect.equal(used, "Hard")
	local heavy = MoveAudioLogic.stepVoice("Rubble", "Heavy", false, 0.5, pendingSteps) :: MoveAudioLogic.Voice
	local light = MoveAudioLogic.stepVoice("Rubble", "Light", true, 0.5, pendingSteps) :: MoveAudioLogic.Voice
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
	expect.equal(
		MoveAudioLogic.musicTrack("Ember", music),
		"rbxassetid://9043368681",
		"codex/movement-optin: the candidate is wired"
	)
	local silent = table.clone(music) :: any
	silent.Surge = table.clone(music.Surge)
	silent.Surge.id = 0
	expect.equal(MoveAudioLogic.musicTrack("Ember", silent), nil, "pending: silent")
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

-- ───────── R232 fix round (Codex R-review 2026-10-23, move-audio MUST FIX) ─────────

local function gainAt(now: number, startedAt: number, stoppedAt: number?, hard: boolean): number
	return MoveAudioLogic.musicGain(now, startedAt, stoppedAt, hard, music)
end

cases["R232 MUST FIX 1: a hard stop during the 0.8 s soft fade escalates to silent within 0.1 s, never longer"] = function()
	local cue = music.Surge
	expect.equal(cue.fadeOut, 0.8)
	expect.equal(cue.hardStop, 0.1)
	local startedAt = 0 -- long past the fade-in
	for _, event in { "death", "hero swap", "picker", "removal" } do
		for _, into in { 0, 0.05, 0.2, 0.4, 0.6, 0.69, 0.75 } do
			local softAt = 10
			local now = softAt + into
			local before = gainAt(now, startedAt, softAt, false)
			local stoppedAt, hard = MoveAudioLogic.escalateStop(now, softAt, false, true, music)
			local after = gainAt(now, startedAt, stoppedAt, hard)
			expect.truthy(math.abs(after - before) < 1e-9, `{event} at {into}: no jump ({before} -> {after})`)
			expect.truthy(
				gainAt(now + cue.hardStop, startedAt, stoppedAt, hard) < 1e-9,
				`{event} at {into}: silent by +0.1 s`
			)
			-- never later than the soft fade would have ended
			local softEnd = softAt + cue.fadeOut
			expect.truthy(gainAt(math.min(softEnd, now + cue.hardStop), startedAt, stoppedAt, hard) < 1e-9)
			-- control: the old stopMusic ignored the hard request, so the soft fade was still audible at +0.1 s
			if into < cue.fadeOut - cue.hardStop - 1e-6 then
				expect.truthy(gainAt(now + cue.hardStop, startedAt, softAt, false) > 0, "control: old clock audible")
			end
		end
	end
	-- a fresh stop takes the request as is; a soft request never lengthens a running stop; hard stays hard
	expect.equal(select(2, MoveAudioLogic.escalateStop(5, nil, false, true, music)), true)
	local at, hard = MoveAudioLogic.escalateStop(5.05, 5, true, false, music)
	expect.truthy(at == 5 and hard == true)
	at, hard = MoveAudioLogic.escalateStop(5.3, 5, false, false, music)
	expect.truthy(at == 5 and hard == false)
	-- every hard-stop event routes through stopMusic(model, true), which escalates
	local src = fs.readFile("src/client/Vfx/MoveAudio.luau")
	expect.truthy(
		string.find(src, "MoveAudioLogic.escalateStop(os.clock(), track.stoppedAt, track.hard, hard, music)", 1, true),
		"stopMusic escalates"
	)
	expect.equal(
		select(2, string.gsub(src, "if track and not track%.stoppedAt then", "")),
		0,
		"no stop-once guard left"
	)
	for _, needle in
		{
			"humanoid.Died:Connect(function()\n\t\t\tstopMusic(model, true)",
			"stopMusic(model, true) -- hero swap",
			"stopMusic(model, true) -- leaving the arena",
		}
	do
		expect.truthy(string.find(src, needle, 1, true), needle)
	end
end

cases["R232 MUST FIX 2: ambience parts gate on their own ids, and leaving the arena stops all of them"] = function()
	local function ambienceWith(wind: number, thunder: number, debris: number): MoveAudioLogic.AmbienceConfig
		local a = table.clone(audio.Ambience)
		a.Wind = table.clone(a.Wind)
		a.Thunder = table.clone(a.Thunder)
		a.Debris = table.clone(a.Debris)
		a.Wind.id, a.Thunder.id, a.Debris.id = wind, thunder, debris
		return a
	end
	-- shipped (codex/movement-optin): all three candidates wired, all on; all pending: all silent
	local w, t, d = MoveAudioLogic.ambienceGates(false, audio.Ambience)
	expect.truthy(w and t and d)
	w, t, d = MoveAudioLogic.ambienceGates(false, ambienceWith(0, 0, 0))
	expect.truthy(not w and not t and not d)
	-- a pending wind no longer silences picked one-shots (the old early return did)
	w, t, d = MoveAudioLogic.ambienceGates(false, ambienceWith(0, 111, 222))
	expect.truthy(not w and t and d, "thunder / debris run without a wind id")
	w, t, d = MoveAudioLogic.ambienceGates(false, ambienceWith(333, 0, 222))
	expect.truthy(w and not t and d)
	w, t, d = MoveAudioLogic.ambienceGates(true, ambienceWith(333, 111, 222))
	expect.truthy(not w and not t and not d, "picker: everything off")
	local src = fs.readFile("src/client/Vfx/MoveAudio.luau")
	expect.truthy(string.find(src, "MoveAudioLogic.ambienceGates(inPicker, audio.Ambience)", 1, true))
	expect.equal(
		select(2, string.gsub(src, "if inPicker or not MoveAudioLogic%.isPlayable%(bed%.id%) then", "")),
		0,
		"no wind-gated early return"
	)
	expect.truthy(string.find(src, "shots[item] = true", 1, true), "one-shots tracked")
	expect.truthy(string.find(src, "if inPicker then\n\t\tstopShots()", 1, true), "picker stops live one-shots")
	expect.truthy(string.find(src, "if thunderOn and now >= nextThunder then", 1, true))
	expect.truthy(string.find(src, "if debrisOn and now >= nextDebris then", 1, true))
end

cases["R232 MUST FIX 3: only an admitted, playing GroundThud stamps the land window (from its playback time)"] = function()
	local feel = Config.Feel :: FeelLogic.FeelConfig
	local hit = Config.Feel.Audio :: HitAudioLogic.AudioConfig
	local cap = HitAudioLogic.voiceCap("High", hit)
	local function half(): number
		return 0.5
	end
	local function thudOf(weight, kind, thud, active, config)
		return HitAudioLogic.admittedThud(
			HitAudioLogic.hitCues("Stone", weight, kind, thud, active, "High", half, config or hit, feel)
		)
	end
	expect.truthy(HitAudioLogic.isPlayable(hit.Cues.GroundThud.id), "the shipped thud id is set")
	expect.equal(thudOf("Ender", 0, false, 0), nil, "no thud asked")
	expect.equal(thudOf("Ender", 0, true, cap), nil, "voice denied")
	expect.equal(thudOf("Ender", 1, true, 0), nil, "blocked")
	local pending = table.clone(hit)
	pending.Cues = table.clone(hit.Cues)
	pending.Cues.GroundThud = table.clone(hit.Cues.GroundThud)
	pending.Cues.GroundThud.id = 0
	expect.equal(thudOf("Ender", 0, true, 0, pending), nil, "pending id")
	local real = thudOf("Ender", 0, true, 0)
	assert(real, "a real thud is admitted")
	expect.truthy(real.delay > 0.05, `the thud waits for the tail ({real.delay} s)`)
	-- hit at 0, thud plays at real.delay; a landing 0.25 s after the THUD is the double the window prevents
	local landAt = real.delay + 0.25
	expect.truthy(MoveAudioLogic.skipLand(real.delay, landAt, move), "stamped at playback: skipped")
	expect.truthy(not MoveAudioLogic.skipLand(0, landAt, move), "control: the old receipt stamp let the double through")
	expect.truthy(not MoveAudioLogic.skipLand(nil, 0.03, move), "a landing before the thud plays is not suppressed")
	-- wiring: HitAudio fires the callback only for the admitted GroundThud, at Play(); CombatFx passes it in
	local ha = fs.readFile("src/client/Vfx/HitAudio.luau")
	expect.truthy(
		string.find(ha, "if onThud and voice == HitAudioLogic.admittedThud(voices) then onThud else nil", 1, true)
	)
	expect.truthy(string.find(ha, "sound:Play()\n\t\t\t\t\tif thudCallback then", 1, true), "delayed: at Play")
	local fx = fs.readFile("src/client/Controllers/CombatFx.luau")
	expect.equal(select(2, string.gsub(fx, "if thud and victim then", "")), 0, "no receipt-time noteThud")
	expect.truthy(string.find(fx, "then function()\n\t\t\t\t\tMoveAudio.noteThud(victim)", 1, true))
end

return cases
