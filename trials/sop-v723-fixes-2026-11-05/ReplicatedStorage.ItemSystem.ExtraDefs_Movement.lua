-- ExtraDefs_Movement (overnight Nov 2 2026, job B lanes itemsM + itemsM2): MOVEMENT ITEMS for hopping between the pillars.
-- Owner, 10:56 PM Nov 1: "i want tons and tons more movement items so players can move around the pillars better ...
-- it acc has to fit the game and make sense". Loaded by ItemDefs' ExtraDefs hook (returns function(Defs)).
-- Every item here is a lab item (kind = "lab", v2 = true): LabItemsClient owns the input (click / tap / ITEM button / X /
-- R2), MovementItemsClient adds each item's aim marker + its move, MovementItemsServer (on LabItemsServer's HANDLERS table)
-- validates every use (round, cooldown, uses, ground checks) and either moves you itself (teleports) or orders YOUR client
-- to fly the exact path it computed (a client owns its own body: server velocity on it does nothing reliable).
-- Pure movement: none of these knock anyone (except Stomp Boots' landing shockwave, which never hits its owner). Bots never use them (bot.use = "leap").
-- The map (v597): pillars are ~48 studs across, neighbours ~88 apart centre to centre = a ~40 stud gap; jump = 7.2 studs.
return function(Defs)
	local C = Color3.fromRGB
	local ITEMS = {
		-- BLINK CRYSTAL (Rare): teleport onto the ground you aim at, up to 48 studs (crosses one gap). Only ever onto solid
		-- ground: aim at the water and it stops on the last ground short of it (nothing to land on = refused, nothing spent).
		BlinkCrystal = {
			tool = "Blink Crystal", icon = "rbxassetid://136968555676934", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_dash", ui = { action = "act_dash", rarity = "Rare", verb = "teleport to the ground you aim at" },
			color = C(178, 102, 255),
			desc = "Aim at the ground and click: you BLINK there in a flash of violet, up to 48 studs away, even across the gap to the next pillar. Only lands on solid ground, never in the water. 2 blinks.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_blink", range = 48, minDist = 4, upTol = 10, downTol = 18, step = 2, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- CLOUD IN A BOTTLE (Rare): uncork a fluffy cloud you can stand on, where you aim (up to 28 studs, around your feet's
		-- height) or right under you if you aim down while falling. Lasts 7 s; anyone can stand on it. 2 clouds.
		CloudBottle = {
			tool = "Cloud in a Bottle", icon = "rbxassetid://132624137792878", kind = "lab", v2 = true, uses = 2, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "pop out a cloud you can stand on" },
			color = C(150, 220, 255),
			desc = "Uncork it: a fluffy cloud puffs out where you aim, a stepping stone over the water. Falling? Look down and pop one right under your feet - a rescue cloud fades quicker! Aimed clouds last 7 s and anyone can stand on them. 2 clouds.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_cloud", range = 28, size = 10, thick = 1.6, life = 7, warn = 1.5, above = 3, below = 12, underMe = 6, lifeRescue = 3.5,
				maxPerOwner = 2, cooldown = 0.8 },
			bot = { use = "leap" },
		},
		-- PLANK BRIDGE (Common): a wooden bridge slams down from the edge in front of you across the gap (up to 48 studs).
		-- It holds for 7 s, creaks, then breaks. Anyone can walk on it, so watch your back.
		PlankBridge = {
			tool = "Plank Bridge", icon = "rbxassetid://80116703029335", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "lay a bridge across the gap" },
			color = C(196, 140, 84),
			desc = "Face the next pillar and click: a wooden bridge joins the next pillar (up to 56 studs) and follows both ends as pillars close. Anyone can cross for 7 s. No pillar in reach? It lays a short plank you can stand on. 1 bridge.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_bridge", maxDist = 56, edgeMax = 40, freeLen = 24, width = 4.6, thick = 0.8, life = 7, warn = 1.8,
				upTol = 6, downTol = 8, step = 2, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- SPRING BOOTS (Common): BOING, a huge springy jump: ~21 studs up and ~20 forward where you look.
		SpringBoots = {
			tool = "Spring Boots", icon = "rbxassetid://128912251992572", kind = "lab", v2 = true, uses = 3, cooldown = 0.9,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "BOING: a giant springy jump" },
			color = C(255, 92, 92),
			desc = "Click: BOING! A giant springy jump, way up high and forward where you're looking. Great for dodging slams and getting above everyone. 3 jumps.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_spring", up = 92, fwd = 21, grav = 196.2, maxTime = 1.6, cooldown = 0.9 },
			bot = { use = "leap" },
		},
		-- DASH BOOTS (Rare): a quick 18 stud dash where you look, on the ground OR in mid-air (stretch a jump, save a fall).
		DashBoots = {
			tool = "Dash Boots", icon = "rbxassetid://93809095669478", kind = "lab", v2 = true, uses = 4, cooldown = 0.7,
			action = "act_dash", ui = { action = "act_dash", rarity = "Rare", verb = "dash where you look, even in mid-air" },
			color = C(60, 200, 255),
			desc = "Click: ZIP! A quick 18 stud dash where you're looking, on the ground or in mid-air. Stretch a jump across a gap or dash back after a hit. 4 dashes.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_dash", speed = 90, time = 0.2, maxY = 0.3, hang = 0.12, keep = 14, cooldown = 0.7 },
			bot = { use = "leap" },
		},
		-- JETPACK (Epic): 1 s of rocket thrust where you aim (always a bit upward). Cross a gap or fly back after a hit.
		Jetpack = {
			tool = "Jetpack", icon = "rbxassetid://110627481289730", kind = "lab", v2 = true, uses = 3, cooldown = 1.1,
			action = "act_boost", ui = { action = "act_boost", rarity = "Epic", verb = "rocket-fly where you aim" },
			color = C(255, 170, 40),
			desc = "Aim and click: the jetpack fires for 1 s and rockets you where you're aiming (always a little upward). One burst crosses a gap; a hit knocks you out of it. 3 bursts.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_jet", time = 1.0, speed = 42, minY = 0.22, maxY = 0.75, lift = 10, ramp = 0.12, keep = 0.55, cooldown = 1.1 },
			bot = { use = "leap" },
		},
		-- BALLOON BUNDLE (Rare): float UP for ~1.3 s, then drift down slowly for the rest of 6 s while you steer.
		-- Any hit pops the balloons.
		BalloonBundle = {
			tool = "Balloon Bundle", icon = "rbxassetid://79068854312091", kind = "lab", v2 = true, uses = 1, cooldown = 0.5,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "float up and drift on balloons" },
			color = C(255, 120, 200),
			desc = "Click: the balloons lift you UP, then you drift down slowly for 6 s and can steer anywhere, even back to a pillar after a hit. Any hit pops them! 1 float.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "FeatherUse" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_float", rise = 13, riseTime = 1.3, fall = 3.5, time = 6, cooldown = 0.5 },
			bot = { use = "leap" },
		},
		-- FROG CHARM (Common): for 14 s you can jump again in mid-air, up to 4 times.
		FrogCharm = {
			tool = "Frog Charm", icon = "rbxassetid://76375633020201", kind = "lab", v2 = true, uses = 1, cooldown = 0.5,
			action = "act_use", ui = { action = "act_use", rarity = "Common", verb = "double jump for 14 s" },
			color = C(110, 220, 90),
			desc = "Click: ribbit! For 14 s you can jump again in mid-air (up to 4 extra jumps). Hop further, dodge, or jump back after a hit. 1 use.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_airjump", window = 14, jumps = 4, power = 62, gap = 0.18, cooldown = 0.5 },
			bot = { use = "leap" },
		},
		-- PILLAR CANNON (Epic): aim at a pillar and BOOM: you're fired in an arc and land on it (up to 70 studs). Refuses
		-- (nothing spent) if there's no ground where you aim, so it never fires you into the water.
		PillarCannon = {
			tool = "Pillar Cannon", icon = "rbxassetid://103185947770132", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "fire yourself onto the pillar you aim at" },
			color = C(90, 100, 130),
			desc = "Aim at a pillar and click: BOOM! You're fired in a big arc and land right where you aimed, up to 70 studs away. No ground there? It won't fire, so it never shoots you into the water. 2 shots.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_cannon", maxDist = 70, minDist = 8, upTol = 14, downTol = 22, step = 2,
				flight = 0.7, flightPerStud = 0.011, apex = 6, apexPerStud = 0.16, maxFlight = 1.9, cooldown = 1.5 },
			bot = { use = "leap" },
		},
		-- RECALL BELL (Rare): ring it on a pillar to mark your spot (15 s); ring again, even mid-fall, to warp back there.
		RecallBell = {
			tool = "Recall Bell", icon = "rbxassetid://100442655968592", kind = "lab", v2 = true, uses = 2, cooldown = 0.6,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "mark your spot, ring again to warp back" },
			color = C(255, 205, 60),
			desc = "Ring it while standing on a pillar to mark your pillar (lasts 15 s, follows it as it moves). Ring it again, even while falling, and you warp back to the mark. A hit while it chimes cancels the warp. 2 warps.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_recall", window = 15, windup = 0.35, markTol = 4.5, cooldown = 0.6 },
			bot = { use = "leap" },
		},

		-- ===== round 2 (lane itemsM2, Nov 2 2026 ~05:20Z) =====
		-- POGO STICK (Common): 8 s of automatic bounces, each landing bounces higher (5 steps), you steer. A hit knocks you off.
		PogoStick = {
			tool = "Pogo Stick", icon = "rbxassetid://120428611247707", kind = "lab", v2 = true, uses = 1, cooldown = 0.5,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "bounce around on a pogo stick for 8 s" },
			color = C(255, 140, 40),
			desc = "Click: hop on! For 8 s you bounce on your own, higher with every bounce, and you steer where you go. Bounce over everyone's heads or across the gap. A hit knocks you off. 1 use.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_pogo", time = 8, base = 52, step = 10, max = 92, fwd = 30, cooldown = 0.5 },
			bot = { use = "leap" },
		},
		-- SKY STAIRS (Rare): a floating staircase builds up into the sky in front of you (12 steps, ~17 studs up, ~33 out).
		-- Climb to a higher pillar, or run up and jump across the gap. 8 s, anyone can use it.
		SkyStairs = {
			tool = "Sky Stairs", icon = "rbxassetid://72512842617061", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "build a staircase into the sky" },
			color = C(110, 200, 255),
			desc = "Face where you want to go and click: a glowing staircase builds up into the sky in front of you. It stands on your pillar and follows it if it moves, Run up it to a higher pillar, or to the top and jump across the gap. Lasts 8 s and anyone can use it. 1 staircase.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_stairs", steps = 12, rise = 1.45, run = 2.75, width = 5, thick = 0.7, top = 6, life = 8, warn = 1.8,
				start = 1.5, minSteps = 4, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- CLIMBING CLAWS (Rare): for 20 s, touch a pillar's side in the air and you grab it, climb up on your own and vault
		-- onto the top. Knocked off? Steer back to the wall and climb back up. Jump kicks you off. A hit makes you let go.
		ClimbingClaws = {
			tool = "Climbing Claws", icon = "rbxassetid://75167533937930", kind = "lab", v2 = true, uses = 1, cooldown = 0.5,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "grab and climb pillar walls for 20 s" },
			color = C(255, 120, 60),
			desc = "Put them on: for 20 s, hit a pillar's side in the air and you GRAB it, climb up and vault onto the top. Knocked off? Steer back to the wall and climb back up! Jump to let go. A hit knocks you off the wall. 1 use.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_claws", window = 20, climb = 19, stamina = 3.4, clings = 4, reach = 2.4, slide = 2, vaultUp = 26,
				vaultIn = 16, vaultTime = 0.3, kick = 30, kickUp = 40, cooldown = 0.5 },
			bot = { use = "leap" },
		},
		-- MOON MILK (Rare): low gravity for 9 s: jump way higher and float down slowly. (Off while a hit is pushing you.)
		MoonMilk = {
			tool = "Moon Milk", icon = "rbxassetid://117269617337528", kind = "lab", v2 = true, uses = 1, cooldown = 0.5,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "low gravity for 9 s" },
			color = C(190, 180, 255),
			desc = "Drink it: LOW GRAVITY for 9 s! You jump way higher and float down slowly: hop up onto higher pillars, dodge everything, and drift back to a pillar after a hit. 1 bottle.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_moon", time = 9, lift = 0.7, maxFall = 30, cooldown = 0.5 },
			bot = { use = "leap" },
		},
		-- ZIPLINE GUN (Epic): fire a zipline from your pillar to the ground you aim at (up to 80 studs, level or downhill)
		-- and zip along it. For 10 s ANYONE can grab the line (jump into it, or catch it while falling) and ride it across.
		ZiplineGun = {
			tool = "Zipline Gun", icon = "rbxassetid://110791529617185", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "fire a zipline to another pillar and ride it" },
			color = C(255, 215, 70),
			desc = "Aim at another pillar and fire: a zipline shoots across (up to 80 studs, level or downhill) and you ZIP along it. The line holds on even if a pillar moves, For 10 s anyone can grab the line, by jumping into it or catching it while falling, and ride it across. A hit knocks you off. 1 line.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_zip", maxDist = 80, minDist = 14, upTol = 4, downTol = 40, step = 2, postH = 8, hang = 3.4, speed = 48,
				life = 10, warn = 1.8, grabR = 3.2, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- WARP PADS (Epic): drop a pad at your feet and fire its twin onto the ground you aim at (up to 60 studs). For 12 s
		-- ANYONE who steps on one pops out of the other. Never onto the water.
		WarpPads = {
			tool = "Warp Pads", icon = "rbxassetid://120935202143269", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Epic", verb = "place two linked warp pads" },
			color = C(80, 230, 200),
			desc = "Click: a warp pad drops at your feet and its twin lands where you aim (up to 60 studs, only on solid ground). Both ride their pillars as they move. For 12 s anyone who steps on one pops out of the other, you included: escape, come back, or set up a trap. 1 pair.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_warp", range = 60, minDist = 12, upTol = 14, downTol = 30, step = 2, life = 12, warn = 2, radius = 2.8,
				cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- UPDRAFT VENT (Rare): a wind vent where you aim (on the ground, or floating over the gap); for 9 s a column of wind
		-- lifts ANYONE in it up to hover 16 studs over the vent, and catches people falling past below it.
		UpdraftVent = {
			tool = "Updraft Vent", icon = "rbxassetid://98108979078244", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "place a wind vent that lifts everyone" },
			color = C(150, 220, 255),
			desc = "Place a wind vent where you aim (on a pillar, or floating over the gap, up to 22 studs). For 9 s a column of wind lifts ANYONE who steps in up to hover high above it, and catches anyone falling past below it. Drift out to land on a higher pillar. 1 vent.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_vent", range = 22, size = 10, thick = 1, above = 2, below = 10, underMe = 0, radius = 5, hover = 16,
				top = 22, catch = 34, rise = 34, sink = 8, gain = 2.6, life = 9, warn = 1.8, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- HOVER BOARD (Epic): ride a hover board for 6 s: it holds you up at your height (sinking slowly over the gap),
		-- goes where you steer, rides up small ledges, and Jump = an ollie. A hit knocks you off.
		HoverBoard = {
			tool = "Hover Board", icon = "rbxassetid://81281742400896", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Epic", verb = "ride a hover board" },
			color = C(255, 90, 170),
			desc = "Hop on: for 6 s you surf a hover board. It holds you up at your height (sinking slowly over the gap), goes where you steer, fast, and rides up small ledges. Jump to ollie. Surf across gaps and around the arena. A hit knocks you off. 1 ride.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_board", time = 6, speed = 38, accel = 70, decel = 22, turn = 4, hover = 3.3, sink = 2.5, hop = 36,
				grav = 110, stepUp = 4, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- TRAMPOLINE (Common): set up a trampoline where you aim (on a pillar, up to 20 studs). For 12 s anyone who lands on it
		-- bounces, higher every bounce in a row (~13 -> ~29 studs). Steer in the air to reach a higher pillar.
		Trampoline = {
			tool = "Trampoline", icon = "rbxassetid://118565708104596", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "set up a trampoline" },
			color = C(80, 200, 120),
			desc = "Set up a trampoline where you aim (on a pillar, up to 20 studs). For 12 s anyone who lands on it BOUNCES, higher every bounce in a row (up to about 29 studs). Steer in the air to reach a higher pillar or dodge. 1 trampoline.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_tramp", range = 20, minDist = 0, upTol = 6, downTol = 12, step = 2, radius = 3.6, height = 1.4,
				base = 70, add = 12, max = 106, chain = 1.6, life = 12, warn = 2, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- ROPE LADDER (Common): hang a ladder down your pillar's side at the edge in front of you. For 15 s anyone knocked off
		-- (or climbing up from a lower pillar) can grab it and climb back up. Plain Roblox climbing: works the same on every device.
		RopeLadder = {
			tool = "Rope Ladder", icon = "rbxassetid://83621013276097", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "hang a ladder down the pillar" },
			color = C(190, 140, 80),
			desc = "Face the edge and click: a rope ladder unrolls down your pillar's side (36 studs) and holds on even if the pillar moves. For 15 s anyone who falls off can steer into it and climb back up. Also a way up from a lower pillar. 1 ladder.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_ladder", edgeMax = 30, length = 36, life = 15, warn = 2, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- SWING HOOK (Rare): a hook bites the sky over the gap in front of you and you SWING across on its rope, Tarzan
		-- style, and let go onto the next pillar.
		SwingHook = {
			tool = "Swing Hook", icon = "rbxassetid://128464202179444", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "swing across the gap on a rope" },
			color = C(240, 170, 60),
			desc = "Face the next pillar and click: a hook bites the sky over the gap and you SWING across on its rope, then let go onto the far pillar (gaps up to 50 studs). Everyone sees the rope. A hit knocks you off it. 2 swings.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_swing", edgeMax = 26, maxGap = 50, upTol = 6, downTol = 20, liftPer = 0.55, liftMin = 14, liftMax = 26,
				g = 140, toEdge = 40, boostF = 18, boostUp = 16, cooldown = 1.2 },
			bot = { use = "leap" },
		},
		-- ===== day pass (Nov 2 2026, lane day): Stomp Boots + Rewind Hourglass =====
		-- STOMP BOOTS (Common): a little hop, then you SLAM straight down; where you land a shockwave knocks nearby enemies away
		-- (7 studs, never you). Mid-air (after a jump) it drops you straight down at once. Over the water it refuses (nothing spent).
		StompBoots = {
			tool = "Stomp Boots", icon = "rbxassetid://84597739450150", kind = "lab", v2 = true, uses = 3, cooldown = 1.2,
			action = "act_slam", ui = { action = "act_slam", rarity = "Common", verb = "hop and SLAM down: a shockwave where you land" },
			color = C(240, 120, 40),
			desc = "Click: a little hop, then you SLAM straight down. Where you land, a shockwave knocks everyone within 7 studs away. Jump first and stomp mid-air to drop straight down from higher up. Only works over a pillar, never over the water. 3 stomps.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_stomp", reach = 60, hop = 40, airUp = 4, grav = 170, maxTime = 1.6, radius = 7, knock = 26, lift = 0.5,
				dy = 5, cooldown = 1.2 },
			bot = { use = "leap" },
		},
		-- REWIND HOURGLASS (Rare): turn it and you are pulled back to where you stood about 3 s ago (a pillar top you were
		-- standing on). Knocked off? Rewind before you hit the water. A hit during the 0.3 s turn cancels it.
		RewindHourglass = {
			tool = "Rewind Hourglass", icon = "rbxassetid://95192308271472", kind = "lab", v2 = true, uses = 2, cooldown = 0.8,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "rewind to where you stood 3 s ago" },
			color = C(120, 200, 255),
			desc = "Turn it: after a short whirr you are pulled back to where you were standing about 3 seconds ago. Knocked off your pillar? Rewind before you hit the water! A hit during the whirr cancels it. 2 rewinds.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_rewind", back = 3, minBack = 1.2, keep = 5, every = 0.2, windup = 0.3, cooldown = 0.8 },
			bot = { use = "leap" },
		},
		-- ===== day 2 (Nov 2 2026, afternoon) =====
		-- CLOUD WALKERS (Rare): puffy cloud sneakers: for 3.5 s you walk on AIR at the height you started (a cloud puffs under
		-- every step), so you can stroll straight across a gap. Start on a pillar (not mid-fall). A hit knocks you off them.
		CloudWalkers = {
			tool = "Cloud Walkers", icon = "rbxassetid://133980708348052", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "walk on air for 3.5 s" },
			color = C(170, 220, 255),
			desc = "Lace them up and WALK ON AIR for 3.5 seconds at the height you're standing: clouds puff under every step, so you can stroll right across a gap. Use it on a pillar, not while falling. A hit knocks you off the clouds. 1 use.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_airwalk", time = 3.5, warn = 0.8, reach = 6, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- bug sweep Nov 2: lift 42->50 (max 72->80), rise window 0.22->0.3 s, fwdPer 2.2->2.0: ~4 studs more height 12 studs out
		-- (it hit the overhanging cap of a taller pillar right next to you), full-run reach about the same (~60 studs).
		-- POLE VAULT (Rare): run and plant the pole: you vault UP and FORWARD where you aim. The faster you were running, the
		-- farther you fly (a standing vault is a little hop); at full run it clears a wide gap with a low, fast arc.
		PoleVault = {
			tool = "Pole Vault", icon = "rbxassetid://83208139291249", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "run and vault over a gap" },
			color = C(255, 205, 60),
			desc = "RUN, then plant the pole: you vault up and forward the way you aim. The faster you're running, the farther you fly (standing still it's just a hop). At a full sprint it clears a wide gap. 2 vaults.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_vault", up = 50, upPer = 1.5, maxUp = 80, fwd = 8, fwdPer = 2.0, maxFwd = 54, maxRun = 26, grav = 120, rise = 0.3,
				maxTime = 2.0, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- BOUNCE HELMET (Rare): a springy helmet for 10 s: land on someone's head and you BOING sky-high while they get
		-- squashed and shoved aside (18). Chain it from head to head. Never hurts you.
		BounceHelmet = {
			tool = "Bounce Helmet", icon = "rbxassetid://134469972110610", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "bounce off people's heads for 10 s" },
			color = C(255, 90, 120),
			desc = "Put it on for 10 seconds: land on someone's head and you BOING sky-high, while they get squashed and shoved aside. Chain it from head to head - the same head needs a moment before it feeds you another bounce! Never hurts you. 1 helmet.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_helmet", time = 10, bounce = 84, catchR = 2.8, slack = 2.5, again = 0.35, againEach = 1.2, knock = 18, lift = 0.15,
				cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- PILLAR POP (Rare, Nov 5): a stubby stone pillar pops up out of the water where you aim. Stand on it, hop
		-- from it, or pop it right under your feet while falling. Lasts 8 s; anyone can stand on it. 2 pillars.
		PillarPop = {
			tool = "Pillar Pop", icon = "rbxassetid://99848446699305", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "pop up a mini pillar you can stand on" },
			color = C(222, 196, 140),
			desc = "Pop a stubby stone pillar up out of the water where you aim (or right under you while falling). Stand on it, hop from it, save yourself. Lasts 8 s and anyone can stand on it. 2 pillars.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_pillar", range = 24, size = 7, thick = 9, life = 8, warn = 2, above = 3, below = 12, underMe = 6,
				maxPerOwner = 2, cooldown = 1.5 },
			bot = { use = "leap" },
		},
	}
	Defs.MovementOrder = { "BlinkCrystal", "CloudBottle", "PlankBridge", "SpringBoots", "DashBoots", "Jetpack", "BalloonBundle",
		"FrogCharm", "PillarCannon", "RecallBell",
		"PogoStick", "SkyStairs", "ClimbingClaws", "MoonMilk", "ZiplineGun", "WarpPads", "UpdraftVent", "HoverBoard", "Trampoline", "RopeLadder", "SwingHook",
		"StompBoots", "RewindHourglass", "CloudWalkers", "PoleVault", "BounceHelmet", "PillarPop" }
	-- (the integrator / a later rN can trim this list: an id left out here is not registered at all)
	Defs.MovementEnabled = Defs.MovementEnabled or Defs.MovementOrder
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(Defs.MovementEnabled) do
		local d = ITEMS[id]
		if d and not Defs.Items[id] then
			d.id = id
			d.movement = true
			Defs.Items[id] = d
			Defs.ByTool[d.tool] = id
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = d.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
	Defs.MovementItems = ITEMS
	return Defs
end

