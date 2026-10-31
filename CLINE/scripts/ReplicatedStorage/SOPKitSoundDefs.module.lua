-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.SOPKitSoundDefs (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPKitSoundDefs (Tab kit sound lab, Oct 15 2026, SOP Test v288): per-kit SOUND + FEEL data for all 17 blessings.
-- Data only. Read by StarterPlayerScripts.SOPKitSoundFeel (client). Every id is a sound that already ships in this game
-- (ItemDefs / SoundManager / Flight SoundIDs / AbilityFX) and was checked to load on the live server (kitsoundlab sndcheck).
-- Fields per cue: id, vol (0..1 before the player's GameVolume x SFXVolume), pitch (centre PlaybackSpeed), delay (s, optional).
-- Pitch is randomised +/- PITCH_VAR around each cue's centre so repeats never sound identical.
-- tier = how hard the activate feel hits (1 light, 2 medium, 3 heavy). col = flash colour (matches AbilityFX KIT_COL).
local D = {}
D.PITCH_VAR = 0.065 -- +/- 6.5 %
D.ID = {
	Boing = 2772396665, Flap = 9120776015, Wind = 9114374049, Warp = 9125648137, Zap = 9114237487, Thunder = 9126082854,
	PowerUp = 9116422213, ShieldUp = 9116418035, ShieldBlock = 9119072674, Boom = 9117982785, Fire = 9114446852,
	GravHum = 9125550012, Shrink = 9117869243, Whip = 9113611449, Bubbles = 9112872239, BubblePop = 9113263647,
	Drum = 9125514370, Pow = 9117969892, Punch = 9117969687, Swap = 9116421550, Sling = 9119215650, Unsheath = 9119742750,
	Whoosh2 = 9126229490, Reel = 9114452629, Beep = 7743999789, Click = 87437544236708, PanelOpen = 15675012262,
	PanelClose = 15675081158, FlightWind = 596046130, FlightLaunch = 14950556619,
}
local I = D.ID
-- long library sounds are cut short with a quick fade (LEN, seconds of the original) so a cue stays a punch, not a tail
D.LEN = { [I.Zap] = 0.7, [I.Drum] = 1.0, [I.Sling] = 0.8, [I.ShieldUp] = 1.4, [I.Thunder] = 1.6, [I.Reel] = 0.6 }
local function c(id, vol, pitch, delay) return { id = id, vol = vol, pitch = pitch or 1, delay = delay, len = D.LEN[id] } end
D.KITS = {
	Kangaroo = { tier = 3, col = Color3.fromRGB(255, 255, 255), fov = 7, shake = 0.35, dir = "up",
		activate = { c(I.Boing, 0.7, 0.92), c(I.FlightLaunch, 0.45, 1.0) }, land = { c(I.Punch, 0.5, 0.7) } },
	Flash = { tier = 2, col = Color3.fromRGB(255, 220, 60), fov = 9, shake = 0.15,
		activate = { c(I.Zap, 0.55, 1.15), c(I.Whoosh2, 0.6, 1.25) }, loop = c(I.Wind, 0.18, 1.3), loopFor = "duration",
		finish = { c(I.Whoosh2, 0.35, 0.8) } },
	Berserker = { tier = 3, col = Color3.fromRGB(235, 45, 45), fov = 6, shake = 0.4,
		activate = { c(I.Drum, 0.75, 0.8), c(I.Pow, 0.55, 0.85, 0.05) }, loop = c(I.GravHum, 0.14, 0.6), loopFor = "duration",
		finish = { c(I.Shrink, 0.35, 0.9) } },
	Phantom = { tier = 1, col = Color3.fromRGB(150, 110, 255), fov = 0, shake = 0,
		activate = { c(I.Warp, 0.6, 0.85) }, loop = c(I.GravHum, 0.08, 1.45), loopFor = "Phased",
		finish = { c(I.Swap, 0.45, 1.15) } },
	Seraph = { tier = 1, col = Color3.fromRGB(255, 250, 220), fov = 3, shake = 0.05, dir = "up",
		activate = { c(I.Flap, 0.65, 1.0), c(I.Flap, 0.45, 1.1, 0.18) }, loop = c(I.FlightWind, 0.22, 1.0), loopFor = "duration",
		finish = { c(I.Flap, 0.4, 0.85) } },
	Builderman = { tier = 2, col = Color3.fromRGB(80, 170, 255), fov = 0, shake = 0.12,
		activate = { c(I.ShieldUp, 0.7, 1.0) }, loop = c(I.GravHum, 0.08, 1.0), loopFor = "duration",
		finish = { c(I.ShieldBlock, 0.4, 0.8) } },
	-- SOP v347: Belly Flop - the hop whoosh here; the LOUD boom/thud/rumble is played by AbilityFX at the real impact (heard by everyone
	-- within 80 studs) and the hit shake comes from BellyFlopFeel at the impact
	Tank = { tier = 3, col = Color3.fromRGB(170, 120, 70), fov = 4, shake = 0,
		activate = { c(I.Whoosh2, 0.4, 0.8, 0.16) }, victim = { c(I.Pow, 0.6, 0.8, 0.52) } },
	["Hot Potato"] = { tier = 3, col = Color3.fromRGB(255, 120, 30), fov = 4, shake = 0.2,
		activate = { c(I.Whoosh2, 0.6, 1.15), c(I.Fire, 0.35, 1.4) }, victim = { c(I.Fire, 0.45, 1.2) } }, -- SOP Hot Potato: the throw (the boom is the explosion)
	Infinity = { tier = 3, col = Color3.fromRGB(160, 80, 255), fov = -6, shake = 0.3,
		activate = { c(I.GravHum, 0.7, 0.55), c(I.Warp, 0.55, 0.7) }, victim = { c(I.Warp, 0.5, 1.2) } },
	Sloth = { tier = 1, col = Color3.fromRGB(120, 190, 255), fov = 0, shake = 0,
		activate = { c(I.Bubbles, 0.5, 0.65), c(I.ShieldUp, 0.4, 0.7) }, loop = c(I.Bubbles, 0.12, 0.55), loopFor = "SlothImmune",
		finish = { c(I.PowerUp, 0.5, 1.0) } },
	Judas = { tier = 2, col = Color3.fromRGB(150, 20, 30), fov = 5, shake = 0.2,
		activate = { c(I.Warp, 0.55, 1.2), c(I.Unsheath, 0.65, 1.0, 0.08) } },
	Necromancer = { tier = 2, col = Color3.fromRGB(90, 220, 110), fov = 3, shake = 0.25,
		activate = { c(I.Thunder, 0.5, 0.7), c(I.Drum, 0.55, 0.6, 0.1) } },
	["Web Shooter"] = { tier = 1, col = Color3.fromRGB(235, 235, 245), fov = 3, shake = 0.08,
		activate = { c(I.Whip, 0.6, 1.3), c(I.Sling, 0.45, 1.15) }, attach = { c(I.Reel, 0.35, 1.2) } },
	Chronos = { tier = 2, col = Color3.fromRGB(255, 225, 140), fov = -4, shake = 0.1,
		activate = { c(I.Warp, 0.6, 0.6), c(I.Shrink, 0.4, 0.7, 0.1) }, tick = c(I.Beep, 0.12, 0.55), loopFor = "duration",
		finish = { c(I.Warp, 0.45, 1.3) }, victim = { c(I.Warp, 0.35, 0.5) } },
	-- passives (no Q ability)
	Swimmer = { tier = 1, col = Color3.fromRGB(60, 170, 255), fov = 0, shake = 0,
		start = { c(I.Bubbles, 0.45, 1.0) }, low = { c(I.Beep, 0.35, 1.25) }, empty = { c(I.BubblePop, 0.55, 0.8) } },
	["Keyboard Warrior"] = { tier = 1, col = Color3.fromRGB(240, 240, 240), fov = 0, shake = 0.06,
		start = { c(I.Click, 0.5, 1.25), c(I.Click, 0.4, 1.4, 0.06), c(I.Click, 0.4, 1.15, 0.12), c(I.PanelOpen, 0.35, 1.0) },
		type = c(I.Click, 0.12, 1.3), finish = { c(I.PanelClose, 0.4, 1.0) } },
	Phoenix = { tier = 3, col = Color3.fromRGB(255, 140, 40), fov = 8, shake = 0.4, dir = "up",
		activate = { c(I.Fire, 0.75, 0.9), c(I.PowerUp, 0.6, 1.0, 0.08), c(I.Whoosh2, 0.5, 0.7, 0.2) } },
}
D.MORPH_IN = { c(I.Swap, 0.5, 0.95), c(I.PowerUp, 0.35, 1.15, 0.06) }
D.MORPH_OUT = { c(I.Swap, 0.4, 0.75) }
D.VICTIM_RADIUS_PAD = 4
-- generic AbilityFX ids this client hides (locally) when it plays the kit's own set instead; filled by apply_kitsound288
D.SUPPRESS = { 9126229255, 96359585058783, 134464238316794, 83905358972606, 126105529228330 }
return D
