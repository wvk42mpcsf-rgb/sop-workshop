--!strict
-- Every tunable number in one place. Designers change values here; logic never hard-codes them.
-- Units: seconds, studs, and damage in percent of a 100 HP bar. Sources for the genre conventions are in the
-- vault note "Research - Battlegrounds Genre"; the values themselves are ours (Design Doc §3).

-- Gap 10 sound defaults (codex/movement-optin): ONE swappable table for every movement, ambience, music and block
-- sound id. Each non-zero id is Claude's pick from the Starshard Movement Audio Spec 2026-10-23: a free, public
-- Roblox catalog SFX (nothing bought or uploaded). EVERY id here is a CANDIDATE, UNAUDITIONED: nobody has listened in
-- Studio yet. Swap a number to change a sound everywhere; 0 = pending (listed in Feel.Audio.MovePendingIds /
-- PendingIds). The spec's other options (B-E) stay in each role's `candidates` list below.
local SOUND_IDS = {
	DashSide = 9114373663, -- "Fast Pass By Airy Whooshes Windy 2 (SFX)", ProSoundEffects (candidate, unauditioned; A)
	DashBack = 9114373663, -- "Fast Pass By Airy Whooshes Windy 2 (SFX)", ProSoundEffects (candidate, unauditioned; A)
	DashForward = 9126229255, -- "Whoosh By Fast Airy Swooshing Whipping Thuds (SFX)", ProSoundEffects (candidate, unauditioned; C)
	Jump = 0, -- pending: the spec's pick A is Roblox's built-in jump, which plays while this is 0
	LandLight = 0, -- pending: the spec's pick A is Roblox's built-in land, which plays while this is 0
	LandHeavy = 9113470180, -- "Body Fall Heavy 2 (SFX)", ProSoundEffects (candidate, unauditioned; A)
	StepsHard = 0, -- pending: the spec's pick A is Roblox's built-in plastic step, which plays while this is 0
	StepsRubble = 9118686201, -- "Rocks Dirt Impacts In Ground 23 (SFX)", ProSoundEffects (candidate, unauditioned; A)
	StepsMetal = 9118244792, -- "Robot Footsteps Metal 3 (SFX)", ProSoundEffects (candidate, unauditioned; A)
	Wind = 9113286969, -- "Barstow Wind Light Blustery Low Howl 2 (SFX)", ProSoundEffects (candidate, unauditioned; A)
	Thunder = 9120021237, -- "Thunder Rumbling 1 (SFX)", ProSoundEffects (candidate, unauditioned; A)
	Debris = 9118693444, -- "Rocks Tumble 1 (SFX)", ProSoundEffects (candidate, unauditioned; A)
	SurgeMusic = 9043368681, -- "PERC LOOP 01 135BPM", APMOfficial (candidate, unauditioned; A)
	Parry = 9119747138, -- "Sword Impact 202 (SFX)", ProSoundEffects (candidate, unauditioned; v43 Claude R410 pick)
	BlockThud = 9113516030, -- "Body Hit Some Narrow End Hits 10 (SFX)", ProSoundEffects (candidate, unauditioned; v43 Claude R410 pick)
	-- R345 (codex/perf-pass) event slots; v43 fills them and Parry / BlockThud with Claude's free catalog picks (no uploads).
	Uppercut = 9113530386, -- "Body Kicks 10 (SFX)", ProSoundEffects (candidate, unauditioned; v43 Claude R410 pick)
	GuardBreak = 9119913393, -- "Taillight Break 2 (SFX)", ProSoundEffects (candidate, unauditioned; v43 Claude R410 pick)
	Ragdoll = 9113524242, -- "Body Impact 3 (SFX)", ProSoundEffects (candidate, unauditioned; v43 Claude R410 pick)
	BreakFree = 9114314399, -- "Energy Blasts 4 (SFX)", ProSoundEffects (candidate, unauditioned; v43 Claude R410 pick)
	Surge = 9125973433, -- "Spaceship Blast High Pitch Energy Charge Up (SFX)", ProSoundEffects (candidate, unauditioned; v43 Claude R410 pick)
}

local Config = {
	-- R472: private acceptance candidates; never enable implicitly.
	NetAtomic = { Enabled = false },
	AjuRagdoll = { Enabled = false },
	-- R430: deploy schema and both endpoints together; enable only after private tests.
	OwnerAck = { Enabled = false },
	Fighter = {
		MaxHealth = 100,
		RespawnDelay = 3,
		SpawnProtection = 2, -- broken early by attacking
		KoRagdollTime = 1.0,
		HeroSwapCombatLock = 5, -- can't swap heroes within this many seconds of taking or dealing damage
		SprintMultiplier = 1.5,
	},
	M1 = {
		ChainResetTime = 1.4, -- idle time that restarts the chain at hit 1
		AirborneHeight = 3.6, -- studs between the root and the floor before an M1 counts as airborne
	},
	Block = {
		ArcDot = 0.0, -- 180 degree front arc: dot(look, toAttacker) must exceed this
		WalkSpeedFactor = 0.4,
		GuardMax = 100,
		GuardRegenPerSecond = 15, -- R029
		GuardRegenDelay = 1.2, -- R029: regen starts after this long without blocking or being hit
		GuardBreakStun = 1.0, -- R029
		GuardBreakBlockLockout = 3, -- R029: can't block again this soon after a guard break
		GuardRefillAfterBreak = 70,
		M1GuardDamage = 12, -- R029: guard damage of an M1 when the hit doesn't set guardDamage
		SkillGuardDamage = 25, -- R029: skills do 20-35 (set per move); this is the default
		ChipFraction = 0.1, -- R029: blocked hits deal 10% chip damage that never counts toward the combo cap
	},
	Parry = {
		Window = 0.18,
		MaxPingGrace = 0.06, -- extra window: half the defender's ping, capped here
		AttackerStun = 0.6,
		GuardRefund = 30,
		Lockout = 1.5, -- a parry (or a failed tap) can't be attempted again this soon
		CounterWindow = 0.25, -- R029: after a perfect block the blocker can attack straight out of block
	},
	Dash = {
		SideCooldown = 2.0,
		FrontBackCooldown = 4.5,
		SideDistance = 12,
		FrontDistance = 18,
		BackDistance = 16,
		Duration = 0.22,
		IFrames = 0.15,
		LowHealthDistanceFactor = 0.6, -- side dash distance at 0 HP (linear from 1.0 at full HP)
		FrontStrikeDamage = 4,
		FrontStrikeStun = 0.45,
	},
	Evasive = {
		Max = 100,
		PerDamageTaken = 1.3,
		LowHealthThreshold = 40,
		LowHealthMultiplier = 2,
		IFrames = 0.8,
		PushRadius = 9,
		PushSpeed = 38,
	},
	Surge = {
		Max = 100,
		DamageForFull = 260, -- dealt damage that fills the meter
		TakenFraction = 0.2, -- damage taken counts at this fraction
		Duration = 45,
		CinematicTime = 1.2,
		Heal = 15,
		M1Multiplier = 1.25,
		SharedLockout = 2.5, -- after any Surge skill, the other Surge skills wait this long (keeps true combos fair)
	},
	Stun = {
		DecayPerHit = 0.9, -- each extra stun inside one combo lasts this fraction of the previous scale
		ComboWindow = 0.35, -- R029: a combo resets this long after the target leaves stun
		AutoBreakFree = 2.4, -- continuous hit-stun after which the victim breaks free for free
		WakeImmunity = 0.5, -- R029: after a ragdoll ends, immune to stun for this long
		MaxRagdoll = 1.5, -- R029: ragdoll cap
		M1 = 0.40, -- R029: M1 hits 1-3 hitstun
		M1Finisher = 0.75, -- R029: 4th M1 (ragdoll) time
		M1FinisherKnockback = 55, -- R029: studs/s horizontal
		M1FinisherLift = 18, -- R029: studs/s up
		SkillDefault = 0.55, -- R029: default skill hitstun (Common.skillHit)
		SkillKnockbackDefault = 35, -- R029: default skill knockback (Common.skillHit)
	},
	ComboCap = {
		Normal = 35,
		Surge = 45,
		ImmunityAfterCap = 0.6, -- R029: once the cap is hit, the target can't be hit for this long
	},
	CrowdGuard = {
		Window = 3, -- seconds an attacker counts as "recent"
		DamageMultiplier = 0.75,
		StunMultiplier = 0.6,
		EvasiveMultiplier = 2,
	},
	Hitbox = {
		TargetRadius = 2.6, -- treats the victim as a sphere of this radius around the root
		LagCompensationCap = 0.15, -- R029: rewind = min(ping / 2 + RewindExtra, cap)
		RewindExtra = 0.05, -- R029
		RealDistanceSlack = 4, -- R029: un-rewound distance must be within move reach + this
		HistoryLength = 1.0, -- R029: about 1 s of root history
		LineOfSightPadding = 1.5,
		RushTolerance = 2, -- R076: a rush sweep may reach at most the move's `rush` + this from its trusted start
		TargetHalfHeight = 2.5, -- R085: a rush sweep reaches targets within box.y / 2 + this vertically
	},
	Projectile = {
		MaxLifetime = 3, -- R029
		MaxActive = 64,
	},
	Rate = {
		ActionBurst = 12, -- token bucket for every combat request
		ActionPerSecond = 9,
		SelectBurst = 3,
		SelectPerSecond = 0.5,
		ShopBurst = 3, -- Shop clicks (purchase prompts and cosmetic picks)
		ShopPerSecond = 0.5,
	},
	Movement = {
		Tolerance = 1.35,
		Slack = 6,
		SampleInterval = 0.25,
		MaxStrikes = 3, -- consecutive illegal samples before the player is snapped back
		-- R080-R097: vertical limits, the trust window and directional grants (MoveGuard).
		VerticalSlack = 4,
		RiseSpeed = 50, -- jump launch speed (JumpPower 50); R094: the rise budget is this jump's arc under gravity
		FallSpeed = 250, -- studs/s down (trusted-position clamp only; the guard never punishes falling)
		TrustWindow = 0.35, -- a hit origin may sit at most this many seconds of walking from the last legal sample
		TrustSlack = 2, -- R097: slack for hit origins and victims (the guard keeps Slack)
		MinDriftSpeed = 4, -- R097: studs/s always allowed (pushed around while stunned or ragdolled)
		SpeedLag = 0.1, -- R097: a server slowdown counts this long (+ ping, max 0.3) after it was set
		JumpTolerance = 1.1, -- R110: the jump arc's factor (gravity and JumpPower are server-set, so known exactly)
		JumpSlack = 2, -- R110: studs on top of the jump arc (was VerticalSlack 4 with the 1.35 Tolerance: ~2x a jump)
		MaxGrantLag = 0.3, -- R115: grant clocks run up to this far (the round trip) behind server time
		GrantLagMargin = 0.02, -- R115: jitter margin taken off the measured ping for that
		GroundProbe = 4.5, -- R100: studs below the root a sample looks for ground (the root sits 3 above the floor)
		KnockDrive = 0.12, -- seconds a knockback drives the body (Controllers/Motion)
		PushMomentum = 0.05, -- seconds of carry after a lunge ends (a grounded humanoid stops almost at once)
		GrantTolerance = 1.1, -- the server knows a grant's exact distance; this only covers jitter
		ImpulseMomentum = 0.35, -- seconds of slide after a knockback
		AllowanceGrace = 0.6, -- seconds a grant's WINDOW outlives its move (network delay); never more distance
	},
	Rewards = {
		ShardsPerKo = 10,
		AssistWindow = 15,
		SamePairCooldown = 60, -- no Shards for KOing the same player again this soon
		DummyShards = 0, -- training dummies never pay out
	},
	Net = {
		StateRate = 12, -- HUD state updates per second, only when something changed
	},
	Data = {
		StoreName = "StarshardPlayers_v1",
		Version = 1,
		ReceiptSaveTimeout = 10, -- R125: seconds ProcessReceipt waits for the save holding a receipt
	},
	Map = {
		KillHeight = -60,
	},
	-- v0.14 world look: look-dev v3 "golden storm", variant goldenstorm-a (Lead Dev's pick, "golden but make more
	-- stormy"; Visual Direction/Look-dev v3 Golden Storm - 2026-10-22). Applied by WorldService.applyLighting.
	-- LightingStyle Realistic / PrioritizeLightingQuality are place properties (scripts can't write them);
	-- graphics-r1 sets them in default.project.json with Rojo 7.7.1. RGB triples.
	Lighting = {
		ClockTime = 17.6,
		GeographicLatitude = 35,
		Brightness = 3.6,
		Ambient = { 82, 80, 86 },
		OutdoorAmbient = { 132, 124, 124 },
		ColorShiftTop = { 255, 172, 104 }, -- warm low sun on lit faces
		ColorShiftBottom = { 64, 70, 92 }, -- cool storm-slate shade
		ExposureCompensation = 0.25,
		EnvironmentDiffuseScale = 1,
		EnvironmentSpecularScale = 1,
		ShadowSoftness = 0.15,
		Atmosphere = {
			Density = 0.34,
			Offset = 0.12,
			Color = { 236, 142, 96 },
			Decay = { 100, 84, 92 },
			Glare = 1.4,
			Haze = 2.4,
		},
		Clouds = { Cover = 0.72, Density = 0.95, Color = { 104, 96, 98 } }, -- on Terrain
		Sky = { SunAngularSize = 26, MoonAngularSize = 8, StarCount = 0 }, -- built-in default skybox textures
		Bloom = { Intensity = 0.4, Size = 24, Threshold = 1.4 }, -- Intensity is scaled by the quality tier
		ColorCorrection = { TintColor = { 255, 228, 202 }, Saturation = 0.08, Contrast = 0.18, Brightness = 0.02 },
		SunRays = { Intensity = 0.35, Spread = 0.5 },
	},
	-- graphics-r1: look variants layered over Lighting (v3) by Shared/Visual/LightingLook.resolve. Only the keys listed
	-- change; everything else stays v3. "v3" = the shipped look; "v3_1" = the contrast variant (A/B shots in the
	-- vault, Screenshots/v27-graphics). Flip LightingVariant to ship it; Studio can preview either with
	-- ServerStorage.StarshardDev.SetLightingVariant (Studio-only dev hook).
	-- graphics-r1 (10:25 steer, Owner's TSB fight reference: "the graphics still don't look up to par"): "arena" is the
	-- shipped look now. Clean daylight over the light-grey tiled floor: mid-afternoon sun, neutral ambient, soft
	-- realistic shadows (ShadowSoftness 0.35 with LightingStyle Realistic), muted colour (Saturation -0.12), light
	-- haze, no glare. "v3" (the warm dusk) and "v3_1" stay one flag flip away for the A/B.
	LightingVariant = "arena",
	LightingVariants = {
		arena = {
			ClockTime = 14.2,
			Brightness = 2.8,
			Ambient = { 96, 96, 100 },
			OutdoorAmbient = { 128, 128, 132 },
			ColorShiftTop = { 255, 244, 230 },
			ColorShiftBottom = { 90, 92, 100 },
			ExposureCompensation = 0.1,
			ShadowSoftness = 0.35,
			Atmosphere = {
				Density = 0.28,
				Offset = 0.1,
				Color = { 196, 196, 200 },
				Decay = { 120, 122, 130 },
				Glare = 0,
				Haze = 1.2,
			},
			Clouds = { Cover = 0.55, Density = 0.7, Color = { 150, 150, 156 } },
			Bloom = { Intensity = 0.2, Size = 24, Threshold = 1.6 },
			ColorCorrection = { TintColor = { 255, 252, 248 }, Saturation = -0.12, Contrast = 0.08, Brightness = 0 },
			SunRays = { Intensity = 0.1, Spread = 0.4 },
		},
		v3_1 = {
			Ambient = { 64, 62, 70 },
			OutdoorAmbient = { 112, 104, 106 },
			ExposureCompensation = 0.15,
			ShadowSoftness = 0.12,
			ColorCorrection = { TintColor = { 255, 228, 202 }, Saturation = -0.02, Contrast = 0.22, Brightness = 0 },
		},
	},
	-- graphics-r1 world palette (Graphics Upgrade Research 2026-10-23): the world is concrete, rust, steel and warm dust
	-- only; bright colour lives on heroes and VFX. WorldService and the MapFill "accent" paint read these (RGB). The
	-- Map.districts colours stay for UI (district banners), never for world paint.
	-- graphics-r1 materials pass (Claude R276 rank 2): built-in Roblox materials only (no uploads, no
	-- MaterialVariants yet; the SS_* variant names can override these later). Names are Enum.Material item names.
	Materials = {
		World = {
			block = "Concrete", -- buildings, walls, plinths (was SmoothPlastic)
			trim = "Metal", -- painted trims and rails (WorldService DECOR, was SmoothPlastic)
			street = "Asphalt", -- the paved bands and roads
			accent = "CorrodedMetal", -- MapFill accent parts
			inset = "Slate", -- dummy-pad insets
		},
		-- Hero bodies: cloth on the torso / limbs; skin stays smooth.
		Body = { skin = "SmoothPlastic", primary = "Fabric", secondary = "Fabric" },
		-- Hero gear by its palette slot: plates and trims are metal, secondary straps leather.
		Gear = { primary = "Metal", secondary = "Leather", trim = "Metal", glow = "SmoothPlastic" },
		-- Neon budget (Claude R276 section 3): Neon only on thin light lines (smallest side <= NeonThin studs) and on
		-- at most NeonShare of a hero's parts. R287: HeroLook.apply counts the REAL rig (visible body parts: R15 15,
		-- R6 6, plus the gear actually made); BodyParts is only the planning default. Thicker gear is painted, not lit.
		NeonShare = 0.1,
		NeonThin = 0.35,
		BodyParts = 15,
	},
	-- Arena floor tiling (WorldService.tileFloor): tile pitch and grout size in studs. 640 / 16 = 41 lines a side.
	ArenaFloor = { Tile = 16, GroutWidth = 0.3, GroutHeight = 0.04 },
	WorldPalette = {
		concrete = { 150, 144, 136 },
		concreteDark = { 104, 98, 94 },
		rust = { 150, 98, 72 },
		rustDark = { 112, 76, 60 },
		steel = { 126, 132, 140 },
		dust = { 186, 164, 128 },
		dustDark = { 146, 126, 100 },
		bark = { 104, 88, 74 },
		barkDark = { 80, 68, 60 },
		glass = { 170, 176, 180 }, -- tank glass (was a pale teal)
		murk = { 150, 112, 74 }, -- the tank liquid (was mint)
		crystal = { 232, 176, 104 }, -- the Plaza Starshard landmark: warm amber, lit from inside
		signText = { 244, 236, 222 },
		signStroke = { 48, 40, 36 },
		spawnPad = { 196, 172, 132 }, -- was cyan
		streetAccent = { 184, 152, 98 }, -- streets / edges paint (was hazard yellow)
		-- 10:25 steer (TSB reference): the open ground is a flat light-grey tiled arena floor with crisp grout lines,
		-- and the trees around the edges carry a dark muted canopy (a grey-green that still reads as neutral).
		floorTile = { 170, 168, 168 },
		grout = { 98, 96, 98 },
		street = { 118, 116, 116 }, -- the darker paved bands (was a warm 122, 116, 110)
		canopy = { 64, 72, 60 },
		canopyDark = { 52, 60, 50 },
		-- Each district's painted trim (a WorldPalette key above).
		Trim = { Plaza = "steel", Skyline = "rust", Atomic = "steel", Academy = "dust", Grove = "rust" },
	},
	-- Client-only combat feel (Lead Dev's Codex drop, R134; feel-integration branch). Seconds and degrees.
	Feel = {
		-- R437: interrupt the single owned movement constraint; private acceptance required.
		MotionHandover = { Enabled = false },
		-- R439: server geometry for final-M1 selection; requires private airborne acceptance.
		AirborneReconcile = { Enabled = false, SupportSlack = 0.15, FootprintScale = 0.4 },
		-- ───────── codex/movement-optin: gaps 2, 6, 7 and 9a (Claude's Feel Gap Review 2026-10-23) ─────────
		-- EVERY tuning number for the opt-in movement build lives in this one table (starting values from the
		-- review). The server is the authority: the client only predicts its own dash position and visuals and bends
		-- its own aim; the server re-checks cooldowns, distance, reach, walls and combo rules. Set any `Enabled` to
		-- false to switch that gap off.
		Movement = {
			-- Gap 2: side and back dashes start on YOUR screen at the press (no round-trip wait). Distances and
			-- cooldowns stay Config.Dash (side 12 x low-HP factor, back 16, 0.22 s); the forward dash (an attack)
			-- still waits for the server.
			Dash = {
				Enabled = true, -- predict side / back dashes on the client
				AdoptWindow = 0.6, -- s: the server's dash Lunge this soon after a predicted press is the SAME dash
				AdoptDot = 0.97, -- how closely the server's dash direction must match the predicted one (cosine)
				AdoptSpeed = 0.1, -- and its speed (fraction, 10%)
				RefuseAfter = 0.15, -- s past your ping (max 0.3) with no server dash: refused, snap back to the start
				ServerForgive = 0.35, -- s past ping the server waits for a refused dash's snap-back before it counts
				ForgiveEvery = 1.0, -- s: at most one such wait per this long (spam can't keep the guard asleep)
				SideLean = 20, -- degrees the body leans into a side dash
				TrailingArm = 40, -- degrees the trailing arm swings out on a side dash
				BackTilt = 15, -- degrees the torso tilts back on a back hop
				DustCount = 4, -- dust bits at the dash start (Feel.debris rules: 0 on Low, none under Reduced Effects)
			},
			-- Gap 6: M1 hits 1-3 step you toward a target in front of you (server-run, through Net.Lunge).
			StepIn = {
				Enabled = true, -- step in on M1 1-3
				Distance = 2.5, -- studs: the most one step moves you
				Duration = 0.1, -- s the step takes
				ReachExtra = 3, -- studs past the M1's reach a target may stand and still pull a step
				HalfAngle = 30, -- degrees either side of your aim (a 60 degree cone)
				StopDistance = 3, -- studs from the target's center where the step stops (never walk into them)
				WallMargin = 0.5, -- studs the step stops short of a wall
				MaxChainHit = 3, -- only M1 hits 1..this step (the finisher never does)
				MinInterval = 0.2, -- s: never two steps closer together than this (spam guard)
				VictimPush = 8, -- studs/s the M1 1-3 victim drifts away from you...
				VictimPushTime = 0.08, -- ...for this many s (about 0.6 studs)
			},
			-- Gap 7: aim help. Your aim bends toward the best target before an attack is sent (client only; the
			-- server still checks reach, the hit box and line of sight, so this can't hit anything you couldn't).
			AimHelp = {
				Enabled = true, -- master switch
				Touch = 35, -- degrees either side of the camera aim on phones and tablets
				Gamepad = 25, -- degrees on a controller
				Mouse = 10, -- degrees with keyboard and mouse
				ProjectileScale = 0.5, -- projectiles get this share of the cone (half)
				RangeExtra = 4, -- studs past the move's reach a target may be
				ProjectileRange = 60, -- studs: the farthest a projectile's help looks (before RangeExtra)
				DefaultTouch = true, -- "Aim Assist" setting default on touch
				DefaultGamepad = true, -- default on controller
				DefaultMouse = false, -- default with keyboard and mouse (the review: touch and gamepad only)
				-- The setting is the LocalPlayer attribute Set_AimAssist (true / false; unset = the defaults above).
			},
			-- Gap 9a: an M1 finisher that lands with a wall right behind the victim pins them instead of
			-- launching them. Once per combo; counts toward the combo cap and the 2.4 s automatic Break Free.
			WallPin = {
				Enabled = true, -- pin on finisher-into-wall
				Distance = 4, -- studs behind the victim the server looks for a wall
				Stun = 0.6, -- s pinned (not shrunk by the combo's stun decay; still capped by AutoBreakFree)
			},
			-- Gap 9a/9b reaction: a pin against a part (or model) tagged Destructible throws a few cosmetic chips.
			-- The current map tags NOTHING, so today this is a no-op: tagging needs map-fill c522e01 merged plus the
			-- Destructibles Spec tagging pass (Model attribute Destructible, part attribute DestructSkip).
			Destructible = {
				Chips = 6, -- the most chips per pin (Feel.debris: no collision, 0 on Low, none under Reduced Effects)
			},
		},
		HitStopLight = 0.05, -- Feel v40 (Claude R410; was 0.04)
		HitStopHeavy = 0.09,
		HitStopEnder = 0.15, -- Feel v40 (was 0.14)
		HitStopMax = 0.15, -- Feel v40 (was 0.14)
		-- Gap 4 (codex/block-vfx-fix): client presentation only (the server never waits on these). A perfect block
		-- (HitFx Kind 2) pauses both bodies for the Heavy slot; a plain block (Kind 1) gets a shorter 30 ms tick.
		HitStopParry = 0.09,
		HitStopBlock = 0.03,
		HitStopDamageScale = 0.004,
		HitStopHeavyDamage = 8,
		HitStopEnderDamage = 14,
		ShakeLight = 0.6,
		ShakeHeavy = 1.6,
		ShakeEnder = 3.5, -- Feel v40 (was 3)
		ShakeFalloff = { near = 20, far = 120 },
		ShakeDuration = 0.22,
		-- graphics-r1 feel pass (Roblox Dev "Starshard Graphics + Feel Tips" 2026-10-23, proposals): per-weight shake
		-- (peak degrees, seconds, Hz, directional bias) with quadratic decay; Camera Motion scales it, Reduced Motion
		-- or Camera Motion 0 means none. Peaks stay ShakeLight / ShakeHeavy / ShakeEnder.
		ShakeProfile = {
			Light = { duration = 0.12, freq = 22, bias = 0 },
			Heavy = { duration = 0.2, freq = 18, bias = 0.6 },
			Ender = { duration = 0.28, freq = 14, bias = 0.4 },
		},
		-- Combo-scaled hit-stop: x0.9 per combo hit after the first, floor x0.6 (Light) / x0.7 (Heavy); Enders unscaled.
		-- The attacker freezes for a share of the victim's stop (100% / 85% / 70%) so the hitter recovers first.
		ComboStop = { step = 0.9, LightFloor = 0.6, HeavyFloor = 0.7 },
		AttackerShare = { Light = 1, Heavy = 0.85, Ender = 0.7 },
		-- Finisher dim on the shared grade (VfxBudget.gradeEffect): no white, so Flashing Lights does not gate it;
		-- Reduced Motion / Reduced Effects skip it; an admitted impact frame replaces it.
		FinisherDim = { Ender = 0.08, SurgeEnder = 0.14, hold = 0.1, back = 0.12 },
		-- Landing beat (own character): falling faster than minFall onto a floor within floorReach studs.
		Landing = { minFall = 25, floorReach = 1.5, dust = 6, shake = 0.4, cooldown = 0.35 },
		-- Hit audio pitch climbs +2% per combo hit, capped at +10%.
		ComboPitch = { step = 0.02, cap = 0.1 },
		-- R177: the impact-frame trigger, cap and values moved to Config.ImpactFrame; these two stay as hard caps.
		ImpactFrameContrastMax = 0.2,
		ImpactFrameBrightnessMax = 0.1,
		DebrisLife = 2.5,
		DebrisCount = { Low = 0, Medium = 6, High = 12 },
		-- graphics-r1: pooled floor chunks (Vfx/FloorDebris, Shared/Logic/FloorDebrisLogic). Uses DebrisCount per
		-- tier (half for a Heavy); off under Reduced Motion / Reduced Effects; never more than PoolMax Parts built.
		FloorDebris = { PoolMax = 24, MinGap = 0.4, Life = 1.2, FloorReach = 6 },
		-- R136: no attacker-guess keys any more; HitFx carries Attacker and Weight from the server.
		-- R137 hit audio (Lead Dev's Codex drop): snap, body, tail. Every id is a 0 placeholder and is skipped
		-- silently; real ids must be Lead Dev's own uploads or free Creator Store sounds, chosen after a Studio listen.
		-- R212 hit-audio branch: every id below is a free, public Roblox licensed-catalog SFX uploaded by
		-- ProSoundEffects (Roblox's SFX partner, creator id 7462895450; Roblox: partner audio "will remain public and
		-- usable by anyone in any experience"). Each was checked 2026-10-23 (economy v2 IsPublicDomain = true, no price;
		-- toolbox isFree = true). Picked by title and category only: Lead Dev still listens in Studio before keeping one.
		-- Titles, creators and links: vault Code/Branches/hit-audio/BRANCH.md. A 0 is a slot nobody has verified yet;
		-- it must be listed in PendingIds (tests/HitAudioIds.spec.luau fails on an unlisted 0 or a 0 in a core role).
		Audio = {
			Ids = SOUND_IDS, -- codex/movement-optin: the one swappable sound-id table (top of this file)
			Layers = {
				{
					name = "Snap",
					id = 9117970227, -- "Punch Kit Beefy Hit 8 (SFX)", ProSoundEffects
					volume = 0.48,
					pitch = 1.12,
					volumeJitter = 0.06,
					pitchJitter = 0.08,
					life = 0.45,
				},
				{
					name = "Body",
					id = 9117969717, -- "Punch Kit Beefy Hit 3 (SFX)", ProSoundEffects
					volume = 0.62,
					pitch = 0.92,
					volumeJitter = 0.07,
					pitchJitter = 0.06,
					life = 0.8,
				},
				{
					name = "Tail",
					id = 9117969990, -- "Punch Kit Beefy Hit 6 (SFX)", ProSoundEffects (played pitched down)
					volume = 0.38,
					pitch = 0.78,
					volumeJitter = 0.06,
					pitchJitter = 0.1,
					life = 1.1,
				},
			},
			Scales = {
				Light = { 0.8, 0.72, 0.45 },
				Heavy = { 1, 1, 0.85 },
				Ender = { 1.15, 1.25, 1.2 },
			},
			-- Voices at once, per quality tier: the drop's 12 (four full hit stacks) on High, fewer on phones.
			MaxVoices = { Low = 6, Medium = 9, High = 12 },
			RollOffMin = 5,
			RollOffMax = 70,
			-- Move Feel Spec §2f cues (PROPOSAL volumes/pitches from the spec; Lead Dev tunes in Studio).
			Cues = {
				-- Air swish at SmearOn: `lead` s before the move's first contact (its own hits[1].at, already x pace).
				-- Plays only with `Headroom` voices to spare, so it is the first sound dropped under load.
				Whoosh = {
					id = 9126013477, -- "Swish Med High End Sharp Swords Fast Punches (SFX)", ProSoundEffects
					volume = 0.35,
					pitch = { Light = 1.1, Heavy = 0.9, Ender = 0.8 },
					pitchJitter = 0.05,
					lead = 0.03,
					life = 0.5,
					Headroom = 3,
				},
				-- Per-hero tone on the attacker's landed hits (not blocked/parried/immune), keyed by hero id.
				HeroTone = {
					volume = 0.25,
					pitch = 1,
					pitchJitter = 0.04,
					life = 0.9,
					ids = {
						Stone = 9118598279, -- "Rock Hit Dirt Impact 14 (SFX)", ProSoundEffects
						Ember = 9114444008, -- "Fire Whoosh 3 (SFX)", ProSoundEffects
						Shield = 9119072660, -- "Shield Clang As Hit Metal Sword Hubcap 1 (SFX)", ProSoundEffects
						Ferrovane = 9113133466, -- "Anvil Hits Ringing Metal Clinks Blacksmith 4 (SFX)", ProSoundEffects
						Prism = 9114596533, -- "Glass Clinks 19 (SFX)", ProSoundEffects
						Tenfold = 9120994644, -- "Zip Bys Airy Rips 44 (SFX)", ProSoundEffects
						Talonix = 9118327718, -- "Robot Servo 3 (SFX)", ProSoundEffects
						Hexcharge = 9114277757, -- "Electric Zaps 12 (SFX)", ProSoundEffects
						Hopscotch = 9126089814, -- "Synth Zip Short High Pitch Ascending Bursts (SFX)", ProSoundEffects
						-- Roster homage pass (2026-10-23): reuses tones already in the game (no new uploads or buys).
						Storm = 9114277757, -- Electric Zaps 12 (shared with Hexcharge)
						Steel = 9118327718, -- Robot Servo 3 (shared with Talonix)
						Rift = 9114596533, -- Glass Clinks 19 (shared with Prismshade)
						Rune = 9113133466, -- Anvil Hits Ringing Metal (shared with Ferrovane)
						Claw = 9120994644, -- Zip Bys Airy Rips 44 (shared with Jadewind)
						Swing = 9126089814, -- Synth Zip (shared with Skipstep)
					},
				},
				-- Low thump on slams and ragdolling hits, after the hit-stop tail delay.
				GroundThud = {
					id = 9118616114, -- "Rock Impact Dirt Hard Muted Thuds 1 (SFX)", ProSoundEffects
					volume = 0.5,
					pitch = 0.9,
					pitchJitter = 0.05,
					life = 0.9,
				},
				-- Gap 4 (codex/block-vfx-fix): a perfect block's own bright "ting" and a plain block's dull thud.
				-- PENDING (0): Lead Dev picks both in Studio. While an id is 0 the hit plays the old light stack, so a
				-- block never goes silent; once filled, that cue REPLACES the snap/body/tail layers for its kind.
				Parry = { id = SOUND_IDS.Parry, volume = 0.55, pitch = 1.25, pitchJitter = 0.04, life = 0.8 },
				BlockThud = { id = SOUND_IDS.BlockThud, volume = 0.45, pitch = 0.8, pitchJitter = 0.05, life = 0.6 },
				-- R345 (codex/perf-pass): one-shot event cues, PENDING (0): HitAudioLogic.eventCue returns nil, so
				-- nothing is created (no Part, Sound or voice) until a human fills SOUND_IDS. Volumes are proposals.
				Events = {
					Uppercut = { id = SOUND_IDS.Uppercut, volume = 0.5, pitch = 1, pitchJitter = 0.05, life = 0.8 },
					GuardBreak = { id = SOUND_IDS.GuardBreak, volume = 0.6, pitch = 1, pitchJitter = 0.04, life = 1 },
					Ragdoll = { id = SOUND_IDS.Ragdoll, volume = 0.45, pitch = 1, pitchJitter = 0.06, life = 0.9 },
					BreakFree = { id = SOUND_IDS.BreakFree, volume = 0.55, pitch = 1, pitchJitter = 0.03, life = 1 },
					Surge = { id = SOUND_IDS.Surge, volume = 0.6, pitch = 1, pitchJitter = 0, life = 1.5 },
				},
			},
			-- Slots deliberately left 0 for a human to fill in Studio (free Creator Store / own upload only).
			-- Empty since R213 (all ten hero tones filled); the gate still applies to any future 0.
			PendingIds = {}, -- v43: all seven gap-4 / R345 slots filled from Claude's R410 picks (no uploads)

			-- Gap 10 (codex/move-audio): movement, ambience and Surge music, from Claude's Starshard Movement Audio Spec
			-- 2026-10-23. Every volume / pitch / timing is a PROPOSAL for Lead Dev to tune in Studio. Every active `id` is
			-- PENDING (0, listed in MovePendingIds) until Lead Dev listens: `candidates` are UNAUDITIONED free catalog ids
			-- Claude found by title (none chosen, bought or uploaded). A pending role with a `builtin` plays that Roblox
			-- client sound (what the default RbxCharacterSounds played, which this branch turns off), so steps / jump /
			-- land never go silent; a pending role without one is silent (no Sound, no voice).
			-- codex/movement-optin: the active ids now come from SOUND_IDS (candidate, unauditioned defaults).
			Move = {
				-- Voice ranks share Audio.MaxVoices with the hit mix: a sound plays only if `headroom` voices stay free
				-- after it. Hit layers / thud / tone 0, heavy land + forward dash 1, side/back dash 2, whoosh 3, jump +
				-- light land 4, footsteps 5 (always the first to drop).
				Dash = {
					Side = {
						id = SOUND_IDS.DashSide,
						volume = 0.35,
						pitch = 1,
						pitchJitter = 0.05,
						life = 0.25,
						headroom = 2,
						candidates = {
							9114373663, -- "Fast Pass By Airy Whooshes Windy 2 (SFX)", ProSoundEffects (A, side/back base)
							9120704940, -- "Whooshes Fast Wipes Quick Airy Slices 1 (SFX)", ProSoundEffects (B)
						},
					},
					Back = {
						id = SOUND_IDS.DashBack,
						volume = 0.35,
						pitch = 0.9,
						pitchJitter = 0.05,
						life = 0.25,
						headroom = 2,
						candidates = {
							9114373663, -- "Fast Pass By Airy Whooshes Windy 2 (SFX)", ProSoundEffects (A, same id as side)
						},
					},
					Forward = {
						id = SOUND_IDS.DashForward,
						volume = 0.4,
						pitch = 0.85,
						pitchJitter = 0.05,
						life = 0.4,
						headroom = 1,
						candidates = {
							9126229255, -- "Whoosh By Fast Airy Swooshing Whipping Thuds (SFX)", ProSoundEffects (C)
							9120709477, -- "Whoosh Fast Short Dull Several Versions 2 (SFX)", ProSoundEffects (D)
						},
					},
					FadeOut = 0.05, -- tail fade so a long candidate trims cleanly to `life`
				},
				Jump = {
					id = SOUND_IDS.Jump,
					builtin = "rbxasset://sounds/action_jump.mp3", -- Roblox default jump (ships with the client)
					volume = 0.2,
					pitch = 1,
					pitchJitter = 0.03,
					life = 0.3,
					headroom = 4,
					candidates = {
						9120704978, -- "Whooshes Fast Wipes Quick Airy Slices 3 (SFX)", ProSoundEffects (B)
						9113531981, -- "Body Pat Muted 5 (SFX)", ProSoundEffects (C)
					},
				},
				JumpVolume = { Light = 0.18, Medium = 0.2, Heavy = 0.24 },
				HeavyPitch = 0.9, -- jump / land pitch for Heavy-class heroes
				Land = {
					Light = {
						id = SOUND_IDS.LandLight,
						builtin = "rbxasset://sounds/action_jump_land.mp3", -- Roblox default land
						volume = 0.25,
						pitch = 1,
						pitchJitter = 0.03,
						life = 0.3,
						headroom = 4,
						candidates = {
							9114523629, -- "Foot Stomp 7 (SFX)", ProSoundEffects (B)
							9118688006, -- "Rocks Dirt Impacts In Ground 47 (SFX)", ProSoundEffects (C)
						},
					},
					Heavy = {
						id = SOUND_IDS.LandHeavy,
						builtin = "rbxasset://sounds/action_jump_land.mp3", -- default land, louder, until picked
						volume = 0.45, -- under the GroundThud's 0.5 on purpose
						pitch = 1,
						pitchJitter = 0.03,
						life = 0.6,
						headroom = 1,
						candidates = {
							9113470180, -- "Body Fall Heavy 2 (SFX)", ProSoundEffects (A, trim)
							9114112264, -- "Dirt Impacts 6 (SFX)", ProSoundEffects (B, trim)
							9118688017, -- "Rocks Dirt Impacts In Ground 46 (SFX)", ProSoundEffects (C)
						},
					},
					HeavyFallSpeed = 50, -- studs/s down at touchdown
					HeavyAirtime = 0.6, -- s airborne
					ThudWindow = 0.3, -- a GroundThud on this body within this many s: no land sound (never double)
				},
				Steps = {
					Hard = {
						id = SOUND_IDS.StepsHard,
						builtin = "rbxasset://sounds/action_footsteps_plastic.mp3", -- Roblox default step
						volume = 1, -- x ByWeight volume
						pitch = 1, -- x ByWeight pitch
						pitchJitter = 0.04,
						life = 0.25,
						headroom = 5,
						candidates = {
							9114523161, -- "Foot Stomp 1 (SFX)", ProSoundEffects (B, pitched up ~1.2, quiet)
							9114523345, -- "Foot Stomp 3 (SFX)", ProSoundEffects (C, variant 1)
							9114523358, -- "Foot Stomp 4 (SFX)", ProSoundEffects (C, variant 2)
						},
					},
					Rubble = {
						id = SOUND_IDS.StepsRubble, -- 0 would fall back to the Hard sound
						volume = 1,
						pitch = 1,
						pitchJitter = 0.04,
						life = 0.25,
						headroom = 5,
						candidates = {
							9118686201, -- "Rocks Dirt Impacts In Ground 23 (SFX)", ProSoundEffects (A)
							9118687051, -- "Rocks Dirt Impacts In Ground 34 (SFX)", ProSoundEffects (B)
							9118685799, -- "Rocks Dirt Impacts In Ground 16 (SFX)", ProSoundEffects (C)
						},
					},
					Metal = {
						id = SOUND_IDS.StepsMetal, -- 0 would fall back to Hard
						volume = 1,
						pitch = 1,
						pitchJitter = 0.04,
						life = 0.25,
						headroom = 5,
						candidates = {
							9118244792, -- "Robot Footsteps Metal 3 (SFX)", ProSoundEffects (A, quiet, trim)
							9118240078, -- "Robot Footsteps Large Metal Clunks Heavy 1 (SFX)", ProSoundEffects (B, heavy)
						},
					},
					Stride = 5.4, -- studs per step (a step every ~0.34 s at walk speed 16)
					MinSpeed = 2, -- studs/s on the ground before steps start
					Alternate = 0.04, -- left / right pitch offset
					OthersRange = 30, -- other players' steps only this close
					OthersMax = 2, -- and at most this many other players stepping at once (off on Low)
				},
				-- Footstep volume / pitch by the hero's weight class (Data/Heroes `weight`, read only; audio only).
				ByWeight = {
					Heavy = { volume = 0.25, pitch = 0.85 },
					Medium = { volume = 0.18, pitch = 1 },
					Light = { volume = 0.12, pitch = 1.12 },
				},
				-- Optional audio-only class override per hero id ("Light" | "Medium" | "Heavy"); never read by combat.
				WeightOverride = {},
				Surfaces = {
					Hard = {
						"Concrete",
						"Asphalt",
						"Pavement",
						"Brick",
						"Slate",
						"Plastic",
						"SmoothPlastic",
						"Marble",
						"Granite",
						"Wood",
						"WoodPlanks",
					},
					Rubble = {
						"Ground",
						"Sand",
						"Pebble",
						"Cobblestone",
						"Rock",
						"Basalt",
						"Mud",
						"Grass",
						"LeafyGrass",
					},
					Metal = { "Metal", "DiamondPlate", "CorrodedMetal" },
				},
				OwnRollOffMin = 10, -- your own movement is near 2D (parented to your root)
			},
			-- Map ambience on StarshardAmbience: local to each client, outside MaxVoices, stopped in the picker.
			Ambience = {
				Wind = {
					id = SOUND_IDS.Wind,
					volume = 0.15,
					pitch = 1,
					candidates = {
						9113286969, -- "Barstow Wind Light Blustery Low Howl 2 (SFX)", ProSoundEffects (A, 37 s)
						9114057128, -- "Desert Wind Whistley Light Gusts 2 (SFX)", ProSoundEffects (B, 92 s)
						9113203961, -- "Attic Wind Whistley Cold Hollow 2 (SFX)", ProSoundEffects (C, 172 s)
					},
				},
				Thunder = {
					id = SOUND_IDS.Thunder,
					volume = 0.2,
					pitchMin = 0.9,
					pitchMax = 1.05,
					every = { 25, 45 }, -- s between one-shots (random)
					life = 10,
					candidates = {
						9120021237, -- "Thunder Rumbling 1 (SFX)", ProSoundEffects (A, 24 s)
						9120018421, -- "Thunder Distant Rumble 2 (SFX)", ProSoundEffects (B, 96 s, a slice)
					},
				},
				Debris = {
					id = SOUND_IDS.Debris,
					volume = 0.12,
					pitch = 1,
					every = { 12, 25 },
					distance = { 40, 90 }, -- studs from the listener, 3D
					life = 3,
					LowRate = 0.5, -- Low tier: half as often
					candidates = {
						9118693444, -- "Rocks Tumble 1 (SFX)", ProSoundEffects (A, 3 s)
						9125884777, -- "Rocks Tumble Falling Down Cliff Grit Scatter (SFX)", ProSoundEffects (B)
						9113805612, -- "Cinder Block Impact Falling To Dirt 6 (SFX)", ProSoundEffects (C)
					},
				},
				Duck = { Threshold = -24, Ratio = 2, Attack = 0.01, Release = 0.25 }, -- ~3 dB under hits
			},
			-- Surge music on StarshardMusic (outside MaxVoices): ONE shared cue; PerHero is an optional override map.
			Music = {
				Surge = {
					id = SOUND_IDS.SurgeMusic,
					volume = 0.3, -- the Surge owner
					othersVolume = 0.1, -- other players within othersRange, 3D (not while you are in Surge yourself)
					othersRange = 40,
					fadeIn = 0.4,
					fadeOut = 0.8, -- Surge end
					hardStop = 0.1, -- death, hero swap, leaving the arena, removal
					looped = true,
					candidates = {
						9043368681, -- "PERC LOOP 01 135BPM", APMOfficial (A, designed 19 s loop; safest first pick)
						9043170060, -- "Defy the Impossible 30 B", APMOfficial (B)
						1837922171, -- "Chain Reaction OL", APMOfficial (C)
						9042357727, -- "The Last Sentinel (30 Sec No Vocal)", APMOfficial (D)
						9038163879, -- "The Yard", APMOfficial (E)
					},
				},
				PerHero = {}, -- optional: hero id -> asset id (0 / missing = the shared cue)
				Duck = { Threshold = -24, Ratio = 4, Attack = 0.01, Release = 0.25 }, -- ~6 dB under a full hit stack
			},
			-- SoundGroups under SoundService. StarshardSfx is the Settings "SFX Volume" (Set_SfxVolume) parent of the
			-- hit, movement and ambience buses (StarshardHitSfx stays at Volume 1, R142); StarshardMusic is "Music
			-- Volume" (Set_MusicVolume). Reduced Effects never touches any of them.
			Buses = { SfxDefault = 1, MusicDefault = 0.7 },
			-- codex/movement-optin: only the three roles whose spec pick A is a Roblox built-in stay 0 (the built-in
			-- plays); every other role now has a candidate, unauditioned default from SOUND_IDS at the top.
			MovePendingIds = {
				"Move.Jump",
				"Move.Land.Light",
				"Move.Steps.Hard",
			},
		},
		-- R213 pose-curves branch (Combat Feel Plan step 3, spec A2-A4): attack poses as anticipation -> snap ->
		-- contact hold -> recover, plus hips / root / neck and a victim flinch. Client-side only; every phase comes from
		-- the move's own hits[i].at and duration (already x the hero's pace), so no server timing changes. R211 A/B:
		-- on for two heroes only (Rubblefist = Stone, Shieldwright = Shield); the others keep the old blend until
		-- Lead Dev compares them side by side. All numbers are PROPOSALS for Lead Dev's OK.
		PoseCurves = {
			Heroes = { Stone = true, Shield = true },
			Anticipation = 0.5, -- share of the first contact time spent winding up (spec 40-55%)
			CounterPullDeg = 20, -- largest wind-up angle, opposite the strike (spec 15-25 deg)
			RootDip = 0.2, -- studs the root drops at the end of the wind-up
			SnapTime = 1 / 30, -- the snap is the last ~2 frames at 60 Hz before contact
			Overshoot = 1.1, -- the strike passes the pose by 10% at contact, then settles
			Hold = { Light = 0.06, Heavy = 0.09, Ender = 0.12 }, -- contact hold by weight (hit-stop adds on top)
			HoldShare = 0.5, -- the hold never takes more than half of the time after the last contact
			BetweenHits = 0.7, -- multi-hit moves ease back to 70% between contacts, then snap again
			Flinch = {
				Light = { snap = 0.04, hold = 0.05, recover = 0.18 },
				Heavy = { snap = 0.05, hold = 0.08, recover = 0.28 },
			},
			Entry = 0.06, -- gap 5 fix: the stance hands a curve-driven joint to the curve over this (the legacy blend-in)
		},
		-- v39c (codex/v39-m1-anim): Claude's authored M1 clips, published as Animation assets on the game owner's
		-- account (Assets/Upload Log.md) and played by id on each client's Animator (Client/Vfx/M1Anim). v39h
		-- (codex/v39h-v3-live): set v3 (assets/animations/m1-v3: feet stay on the floor, half the step-in) is now
		-- uploaded and live; the v39d Studio-only review toggle (KeyframeSequenceProvider temp ids, StudioAnims) is gone.
		-- Cosmetic only: hit timing, ranges and validation stay on the server. Any load / play failure falls back to the
		-- PoseCurves / pose path above. ON for the private test build; set Enabled = false to ship the pose path
		-- only, or with Enabled = false put a boolean attribute <Attribute> = true on Workspace to turn clips on per
		-- client. The source KeyframeSequences stay in assets/animations/<set> (tests check Clips against them); a new
		-- set keeps the six clip names and one "Hit" marker each, gets uploaded, and replaces the ids here.
		M1Anim = {
			Enabled = true,
			Attribute = "StarshardM1Anim",
			Set = "M1v3",
			Clips = { -- name -> published Animation id and authored length (s, the last keyframe); set v3
				SSB_M1_1_Straight = { id = "rbxassetid://131249546798128", length = 0.32 },
				SSB_M1_2_Hook = { id = "rbxassetid://72475005980242", length = 0.32 },
				SSB_M1_3_BodyShot = { id = "rbxassetid://110091313831409", length = 0.32 },
				SSB_M1_4_Finisher = { id = "rbxassetid://73103642872982", length = 0.5 },
				SSB_M1_Launcher = { id = "rbxassetid://125482734018420", length = 0.45 },
				SSB_M1_Downslam = { id = "rbxassetid://134787357411618", length = 0.45 },
			},
			FadeIn = 0.05, -- s, Play's fadeTime
			FadeOut = 0.1, -- s, Stop's fadeTime when a non-M1 pose or a limp takes over
		},
		-- v43 (codex/v43-assets): Claude's hit-react v1 clips (Animations/Claude Hit React Set v1, source files in
		-- assets/animations/react-v1), uploaded to Lead Dev's account (Assets/Upload Log.md) and played by id on each
		-- client (Client/Vfx/ReactAnim): FromLeft / FromRight on a landed Light hit, Stagger on a Heavy / Ender hit, in
		-- place of CombatFx's code flinch, and KneelRise when a ragdoll ends. Lengths match Feel.PoseCurve.Flinch and
		-- Stun.WakeImmunity. A missing id, a cold track or a failure falls back to the code flinch. A Workspace bool
		-- attribute <Attribute> = true turns it on per client.
		ReactAnim = {
			Enabled = false,
			Attribute = "StarshardReactAnim",
			Clips = { -- name -> published Animation id and authored length (s, the last keyframe); set react-v1
				SSB_React_Light_FromLeft = { id = "", length = 0.27 },
				SSB_React_Light_FromRight = { id = "", length = 0.27 },
				SSB_React_Heavy_Stagger = { id = "", length = 0.41667 }, -- the file's last key (Flinch.Heavy 0.41 + 1 frame)
				SSB_Getup_KneelRise = { id = "", length = 0.5 },
			},
			FadeIn = 0.03, -- s, Play's fadeTime for a hit react (the flinch snap is 0.04)
			FadeOut = 0.1, -- s, Stop's fadeTime when a ragdoll or death takes over
			GetUpFadeIn = 0.05, -- s, Claude's get-up fade
		},
		-- v39d (Claude's R415 neon-impact drop, Shared/Logic/NeonImpactLogic + Vfx/NeonImpact): neon rings, a white
		-- core pop and the M1 launcher pillar on LANDED contact (HitFx Kind 0), drawn with handle adornments (no
		-- parts, no Neon material, no asset ids), one VfxBudget.claim per burst. OFF by default; a Workspace bool
		-- attribute <Attribute> = true turns it on per client for the side-by-side. Values: NeonImpactLogic.DEFAULTS.
		-- v39h (codex/v39h-v3-live): ON for the private test place only (Lead Dev's go); flip back before any public build.
		NeonImpact = { Enabled = true, Attribute = "StarshardNeonImpact" },
		-- v39d (R423 01, Lead Dev's Codex): Client/Controllers/Input holds ONE newest attack press made in the last Window s
		-- of our locally predicted recovery and sends it at the edge (fresh aim / jump). Client input timing only: the
		-- server still decides busy and cooldowns. OFF by default; a Workspace bool attribute <Attribute> turns it on.
		InputBuffer = { Enabled = false, Window = 0.12, Attribute = "StarshardInputBuffer" },
		-- Combat Feel Plan step 4 (codex/hit-vfx), PROPOSALS for Lead Dev; client-only (Shared/Logic/HitVfxLogic,
		-- Vfx/HitVfx). Every cosmetic here goes through Vfx/VfxBudget.
		-- Flash: the victim's Highlight (a VfxBudget Highlight slot) for FlashLife s on a landed hit / guard break /
		-- counter. White fill only with Flashing Lights on (and Reduced Effects off), and then also inside the
		-- ImpactFrames rate counter (2 per rolling second); otherwise an outline-only tint in the attacker hero's glow.
		-- A model that already holds a highlight (target, Surge cue) is left alone. FlashPriority sits under the
		-- Surge cue (Config.Ui.SurgeCuePriority 5).
		-- Sparks: authored burst per weight in the attacker hero's glow plus a white core (CoreShare of it), sized by
		-- VfxBudget.burst (Low half, Reduced Effects 10%); Reduced Motion x ReducedMotionSparkScale; one claim each.
		-- Smear: one pooled Trail on the striking hand from SmearOn (the whoosh lead before first contact) for
		-- SmearLife s; never under Reduced Effects / Reduced Motion or on Low; on a phone only your own swings.
		HitVfx = {
			FlashLife = { Light = 0.08, Heavy = 0.1, Ender = 0.12 },
			FlashPriority = 1,
			Sparks = { Light = 8, Heavy = 11, Ender = 14 },
			CoreShare = 0.35,
			ReducedMotionSparkScale = 0.5,
			SparkLife = 0.2,
			SparkSpeed = { 18, 30 },
			SmearLife = 0.1,
			SmearWidth = 1.1,
			-- Gap 4: a plain block (Kind 1) throws a few sparks on the guard side only (between the blocker and the
			-- attacker, GuardSideOffset studs out from the blocker's root), same budget rules as hit sparks.
			BlockSparks = 4,
			GuardSideOffset = 1.4,
		},
		-- Gap 4 (codex/block-vfx-fix), client presentation only: on a perfect block (HitFx Kind 2) the attacker's arms
		-- are thrown back RecoilDegrees for Config.Parry.AttackerStun (the server's own stun, read, never changed)
		-- and the blocker shoves out of Guard for PushOut s. The +2 deg FOV punch is Config.Camera.Punch.Parry.
		ParryFeel = {
			RecoilDegrees = 30,
			PushOut = 0.15,
		},
		-- Gap 8 (codex/block-vfx-fix): the Surge confirm beat. A server HitFx with Finisher = true (a Surge skill's
		-- ender that landed, Shared/Logic/ConfirmLogic.serverFinisher) gives the attacker and the victim ONLY a
		-- Duration-s beat: the camera curve is Config.Camera.Punch.Confirm (SurgeCamera's offset channel, back to
		-- exactly BaseFov), a hero-tint vignette at VignetteAlpha (off on Low and under Reduced Effects) and the
		-- existing Ender hit-stop (HitStopEnder). Reduced Motion / Camera Motion 0 drop the camera part only.
		-- Two confirms within Dedupe s = one beat. Death, respawn, hero swap, the picker or Surge ending cut it.
		-- No server pause and no timing change: Finisher is a presentation flag only.
		Confirm = {
			Duration = 0.35,
			Dedupe = 0.5,
			VignetteAlpha = 0.25,
			VignetteFadeIn = 0.05,
			VignetteFadeOut = 0.1,
			VignetteDepth = 0.22, -- share of the screen each edge gradient covers
		},
		-- Gap 1 (Claude's Feel Gap Review 2026-10-23, codex/predicted-pose): your OWN attack pose, whoosh and smear
		-- start on the press (Shared/Logic/PredictLogic); the server's MoveFx adopts it (same age, no restart, no second
		-- whoosh) within AdoptWindow. No MoveFx within min(round trip, RejectPingCap) + RejectBase = refused: the pose
		-- blends out over BlendOut. Client presentation only; the press, the server and every timing are unchanged.
		Predict = {
			Enabled = true,
			AdoptWindow = 0.4,
			RejectBase = 0.15,
			RejectPingCap = 0.3,
			BlendOut = 0.08,
		},
		-- Gap 3 (codex/guard-feedback): the server mirrors "is blocking" onto the model as the replicated attributes
		-- Guarding / GuardLow (guard below LowFraction of Block.GuardMax) so everyone sees a block. Clients snap into
		-- the Guard pose over SnapIn and out over Release; the hero-tint shimmer (Medium / High, VfxBudget slot) gets
		-- its crack overlay while GuardLow. Presentation only: no block, guard or timing rule reads these.
		Guard = {
			LowFraction = 0.30,
			SnapIn = 0.06,
			Release = 0.06,
			ShimmerTransparency = 0.82,
			ShimmerForward = 1.6,
		},
		-- Gap 5 (codex/guard-feedback, Claude's Starshard Hero Stance Spec 2026-10-23): the procedural per-hero idle
		-- stance + upper-body run style (Shared/Logic/StanceLogic, client Vfx/Stance), until Lead Dev publishes real idle /
		-- run clips for the Animate ids. Presentation only: WalkSpeed is READ (v = speed / hero walkSpeed), never set.
		-- Stance weight = 1 - smoothstep(StanceFrom, StanceTo, v), run weight = smoothstep(RunFrom, RunTo, v), each
		-- moving at most 1 per WeightRate s; both 0 airborne / ragdolled / stunned / Surge cinematic / guarding.
		-- Attack poses blend FROM the stance and hand back to it over Return s (smoothstep). Breathing adds
		-- BreathAmp studs on Root and BreathWaist degrees on Waist over each hero's loop. LOD: beyond LodCore studs
		-- only Root / Waist / shoulders, beyond LodOff none (your own fighter always full).
		Stance = {
			Enabled = true,
			BreathAmp = 0.05,
			BreathWaist = 2,
			StanceFrom = 0.25,
			StanceTo = 0.55,
			RunFrom = 0.35,
			RunTo = 0.65,
			WeightRate = 0.2,
			Return = 0.25,
			LodCore = 60,
			LodOff = 120,
		},
	},
	-- Client VFX budget (Lead Dev's Codex vfx-budget drop, R139; feel-integration branch). Tiers are Controllers/Quality's
	-- (GraphicsTier: Low = graphics 1-3 or small touch screens, Medium = 4-6 or touch, High = 7-10); particle scale,
	-- the shadow gate and the concurrent-effect cap stay in GraphicsTier.budget so nothing is capped twice.
	-- R177 camera (Lead Dev's Codex surge-camera drop, Claude's R171 §2d). BaseFov is the one baseline every FOV
	-- writer restores to; the Surge camera (Controllers/SurgeCamera, Shared/Logic/SurgeCameraLogic) only adds
	-- offsets to it and never reads the camera's current (possibly mid-tween) FOV.
	-- Surge beats are { start, end, from, to } in seconds / FOV degrees, smoothstepped; they end at
	-- Config.Surge.CinematicTime. Reveal shake is degrees of rotation at RevealAt (0 on Low or Reduced Shake).
	Camera = {
		BaseFov = 70,
		-- v26 phone framing (Cozmo's camera research, Lead Dev's v23 shot 08: the camera pulled in until it sat inside
		-- the hero's head). Phone landscape only (touch, wider than tall, short side <= MaxShortSide px). Applied by
		-- Controllers/CameraFollow through CameraFollowLogic.framing; never touches FOV (SurgeCamera keeps BaseFov).
		Phone = {
			MaxShortSide = 500, -- px; phones in landscape are ~360-430 tall, tablets 700+
			MinZoom = 11, -- studs: the closest the follow camera may sit (Roblox default zoom 12.5 is unchanged)
			ShoulderOffset = { 1.5, 1.5, 0 }, -- Humanoid.CameraOffset (right, up, back) so the hero isn't under the thumb
			Invisicam = true, -- walls behind the hero fade instead of pulling the camera into the head
			-- codex/release-fixes-r1 (5.2): lower the offset just enough that the feet clear the Surge bar / hotbar
			-- (CameraFollowLogic.phoneOffsetY). Studs from the HumanoidRootPart; Margin is px above the HUD stack.
			FrameFeet = { FeetBelowRoot = 3, FocusAboveRoot = 1.5, Margin = 6, MinOffsetY = -2.5 },
		},
		Surge = {
			Beats = {
				{ 0, 0.3, 0, -8 }, -- Gather
				{ 0.3, 0.5, -8, -10 }, -- Resolve
				{ 0.5, 0.8, -10, 2 }, -- Release
				{ 0.8, 1.2, 2, 0 }, -- Return
			},
			RevealAt = 0.5,
			RevealShake = 0.6,
			LowScale = 0.5,
			ReducedShakeScale = 0.5,
		},
		-- Combat Feel Plan step 4 (codex/hit-vfx), PROPOSALS for Lead Dev: FOV punch on the LOCAL player's own
		-- server-confirmed Heavy / Ender hits and dashes, written only by Controllers/SurgeCamera
		-- (Shared/Logic/SurgeCameraLogic). Degrees and seconds. Dash rise = Config.Dash.Duration (0.22).
		-- Sum and Surge total clamped to Min..Max; Low x LowScale; none while the picker / CameraFollow holds the
		-- camera, under Reduced Motion / Reduced Effects or at Camera Motion 0 (otherwise x Camera Motion).
		Punch = {
			Heavy = { peak = 2, rise = 0.05, fall = 0.15 },
			Ender = { peak = 5, rise = 0.05, fall = 0.24 }, -- Feel v40 (was peak 4, fall 0.2)
			Dash = { peak = 3, rise = 0.22, fall = 0.18 },
			-- Gap 4: the BLOCKER's own perfect block (never the attacker or a spectator).
			Parry = { peak = 2, rise = 0.05, fall = 0.15 },
			-- Gap 8: the Surge confirm beat, as {from, to, startOffset, endOffset} segments (0.35 s total):
			-- -6 deg over 0.1 s, then +4, then exactly 0. peak / rise / fall are unused when `beats` is set.
			Confirm = {
				peak = 0,
				rise = 0,
				fall = 0.35,
				beats = { { 0, 0.1, 0, -6 }, { 0.1, 0.22, -6, 4 }, { 0.22, 0.35, 4, 0 } },
			},
			Max = 6,
			Min = -12,
			LowScale = 0.5,
			MaxActive = 4,
		},
	},
	-- R177 impact frames (Lead Dev's Codex impact-frames drop, Claude's R171 rules; Shared/Logic/ImpactFrameLogic).
	-- Only a server Ender or a guard break, at most PerSecond in any rolling Window (WCAG 2.3.1 allows < 3/s),
	-- one VfxBudget slot each, one reusable ColorCorrectionEffect. Values are the drop's Ender row: about 3 frames,
	-- accent blended 55% toward neutral, no brightness (no white flash, never inverted).
	-- Flashing Lights is a client setting with no menu yet: the LocalPlayer attribute "FlashingLights" (boolean).
	-- Missing attribute = FlashingLightsDefault, which is the safe choice (off) until the settings menu ships.
	ImpactFrame = {
		PerSecond = 2,
		Window = 1,
		Duration = 0.05,
		DedupeWindow = 0.1,
		MinGap = 0.5, -- R178: at least 0.5 s between accepted cues (a refused cue never moves this)
		NeutralBlend = 0.55,
		Saturation = 0.15,
		Contrast = 0.1,
		Brightness = 0,
		FlashingLightsDefault = false,
		ParryBrightness = 0.08, -- gap 4: perfect-block white flash (Flashing Lights on only; <= ImpactFrameBrightnessMax)
		-- graphics-r1 item 9 (Claude's order): the manga-style ImpactFrames stack for a server Ender / guard break.
		-- "stack" = three phases on the same one ColorCorrectionEffect: a hard black-and-white frame (Saturation -1,
		-- Contrast 10) for 0.1 s, an inverted frame (Contrast -10) for 0.05 s, a white lift (Brightness 1) for 0.15 s.
		-- "grade" = the R177 single hero-tint grade above (one flag flip back). The stack is opt-in only: Flashing
		-- Lights on (default OFF), Reduced Effects off, Reduced Motion off (it has a white phase), not on Low, and at
		-- most one stack per StackMinGap (1 s) so the light/dark changes stay under WCAG 2.3.1's 3 per second.
		-- Particle washout: ColorCorrection grades the whole frame, so during the 0.3 s stack every ParticleEmitter,
		-- Beam and Trail is posterised to black / white like the world (hero glow colours vanish for those frames).
		-- That is intended (it reads as the freeze-frame); HitVfx sparks keep their shape, not their colour.
		Style = "stack",
		StackMinGap = 1,
		Stack = {
			{ Saturation = -1, Contrast = 10, Brightness = 0, Duration = 0.1 },
			{ Saturation = -1, Contrast = -10, Brightness = 0, Duration = 0.05 },
			{ Saturation = 0, Contrast = 0, Brightness = 1, Duration = 0.15 },
		},
	},
	Vfx = {
		EmitterRateMax = 100, -- particles per second per emitter
		ReducedRateScale = 0.1, -- Reduced Effects: 10% of emitter rates and bursts
		HighlightCap = { Low = 8, Medium = 10, High = 12 },
		ReducedHighlightCap = 1, -- Reduced Effects keeps only the local player's target highlighted
		PoolMax = 16, -- idle Beams / Trails kept per template
		-- R178 projectile flight extras (Lead Dev's Codex projectile-vfx-cap drop; unmeasured starting values, tune
		-- down after the phone frame-time check). Per viewing client across ALL players and moves: Trails / lights.
		-- Phone = touch-capable device (conservative). Reduced Effects = 0 / 0; lights also need auras + Flashing Lights.
		FlightCaps = {
			Phone = {
				Low = { trails = 4, lights = 0 },
				Medium = { trails = 6, lights = 1 },
				High = { trails = 8, lights = 2 },
			},
			Desktop = {
				Low = { trails = 6, lights = 0 },
				Medium = { trails = 10, lights = 2 },
				High = { trails = 16, lights = 4 },
			},
		},
		FlightCandidateMax = 128,
		FlightRebalanceSeconds = 0.1,
		FlightDistance = { Phone = 160, Desktop = 240 }, -- studs from the camera; cosmetic only, not a gameplay range
		FlightLight = { Range = 8, Brightness = 1.5 }, -- Shadows off, no flicker
		-- codex/fx-cull (R355 read #2, obsidian pro): relevance culling for HitFx / MoveFx / WallPin. Cosmetic only;
		-- nothing here changes a hit, a hitbox or a timing. N = the client radius below (studs from the camera).
		-- ServerRadius: the server sends these packets only to players whose fighter root is within this many studs
		-- of the effect (the attacker's and victim's own players, and anyone without a live root, always get them).
		-- It sits above the client radius to leave room for a zoomed-out camera. Client: beyond Desktop / Phone studs
		-- from the camera nothing plays; off-screen and beyond OffscreenNear, sounds play but no parts are built.
		-- Low tier uses the Phone radius. Reduced Effects / FlashingLights / caps stay VfxBudget's existing rules.
		Relevance = {
			ServerRadius = 250,
			Desktop = 180,
			Phone = 120,
			OffscreenNear = 30,
		},
	},
	-- codex/ui-polish (TikTok triage in Battlegrounds Collab, UI Polish Spec, Claude R192). Client presentation
	-- numbers only: nothing here is read by the server, combat timing, hit-stop or balance.
	-- PopupCap: live billboard popups (damage numbers, hit words, combo counts, BONKED!) per viewing client, one
	-- pool owned by Vfx/VfxBudget (Shared/Logic/PopupPool). The combo count comes only from the server's HitFx.Combo.
	-- MinTouch: every HUD/picker touch target. MenuPop: Polish.menu opens from this scale, so anything inside a
	-- popped panel is authored at least MenuTargetMin (46 x 0.96 = 44.2 px at the smallest frame).
	-- CameraMotionAttribute: the Settings Menu Spec §3 LocalPlayer attribute (0-1, default 1; no menu yet).
	Ui = {
		-- graphics-r1 (UI Study P1): pooled overhead plates (UI/Nameplates, Shared/Logic/NameplateLogic). Size in
		-- studs (scale), Offset studs over the head; Cap = plates per quality tier, nearest first.
		Nameplates = { Size = { 4, 0.7 }, Offset = 3.2, MaxDistance = 60, Cap = { Low = 6, Medium = 10, High = 14 } },
		PopupCap = { Low = 4, Medium = 6, High = 8 },
		PopupLife = 0.9, -- s a popup stays (same as the old Debris time)
		ComboMin = 3, -- smallest server combo count that shows a combo popup
		MinTouch = 44,
		MenuPop = 0.96,
		MenuTargetMin = 46,
		PressSquash = 0.94, -- Theme.hover press scale; MotionPolicy.pressScale raises it so a pressed target stays >= MinTouch
		CameraMotionAttribute = "Set_CameraMotion",
		SurgeCuePriority = 5, -- steady enemy-Surge outline on Low / Reduced Effects (VfxBudget highlight pool)
	},
}

return table.freeze(Config)
