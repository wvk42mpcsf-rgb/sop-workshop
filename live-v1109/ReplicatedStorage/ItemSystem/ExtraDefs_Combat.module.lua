-- ExtraDefs_Combat (overnight job B, lane itemsC, Nov 2 2026): NEW combat + unique items, registered through ItemDefs' ExtraDefs
-- hook exactly like the in-file blocks (Items, ByTool, Order, ShortDesc). They run in the lab framework: kind = "lab", v2 = true,
-- so ItemHandler.perform gates them (round, GO!, frozen, silenced ...) and LabItemsServer.perform hands them to the handlers
-- that ServerScriptService.CombatItemsServer adds (lab.mech). Input/aim/FX: StarterPlayerScripts.CombatItemsClient.
-- Every push goes through ItemHandler.push (protection, parry, kill credit, the game's knockback formula). Never the owner.
-- Numbers sit against the v360-v363 roster: nothing over the Longbow's 50; Epic = 1 use or a 3-use slam; Rare = 2-3 uses.
return function(Defs)
	local C = Color3.fromRGB
	local NEW = {
		-- SHOCKWAVE DRUM (Rare): bang it and a ground shockwave rolls out from your feet to 18 studs (reaches the next pillar).
		-- Anyone standing on the ground when it passes is knocked away from you; JUMP over it to dodge. Weaker than the
		-- Slam Hammer (8 studs, every side, 38) but much bigger and readable.
		ShockwaveDrum = {
			tool = "Shockwave Drum", icon = "rbxassetid://128452959619124", kind = "lab", v2 = true, uses = 3, cooldown = 1.8,
			action = "act_slam", ui = { action = "act_slam", rarity = "Rare", verb = "bang it: a shockwave rolls out, jump to dodge" },
			color = C(255, 70, 90),
			desc = "Bang the drum: a shockwave rolls out along the ground up to 18 studs, even onto the next pillar. Everyone standing on the ground when it passes is knocked away. Jump over it to dodge! 3 bangs.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cdrum", delay = 0.12, radius = 18, speed = 34, dy = 5, groundGap = 4.2,
				knockNear = 30, knockFar = 18, lift = 0.4, cooldown = 1.8 },
			bot = { use = "melee", range = 13 },
		},
		-- ANVIL DROP (Rare): point at a spot (up to 45 studs, the crosshair's ground point); a shadow marks it for 0.85 s, then an
		-- anvil SLAMS down. Inside 5.5 studs: knocked away hard (38); out to 8 studs: a shove (20). Everyone sees the shadow.
		AnvilDrop = {
			tool = "Anvil Drop", icon = "rbxassetid://77031944418643", kind = "lab", v2 = true, uses = 2, cooldown = 1.4,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "aim at a spot: an anvil drops there" },
			color = C(120, 130, 150),
			desc = "Aim at a spot and click: a shadow marks it, then an anvil SLAMS down there and knocks everyone under it away. Everyone can see the shadow, so time it! 2 anvils.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "canvil", range = 45, delay = 0.85, radius = 5.5, outer = 8, height = 9,
				knock = 38, lift = 0.55, shove = 20, shoveLift = 0.3, cooldown = 1.4 },
			bot = { use = "melee", range = 38 },
		},
		-- TORNADO JAR (Epic): uncork it and a tornado spins out the way you aim, 12 studs/s for 3.6 s (~43 studs), over gaps too.
		-- Whoever it touches is CAUGHT: sucked up and spun round the funnel for 0.9 s, then flung out the way it travels (34).
		-- Everyone it touches gets caught once. Slower than walking, so you can run from it; a Shield bounces it.
		TornadoJar = {
			tool = "Tornado Jar", icon = "rbxassetid://83854340558260", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_wind", ui = { action = "act_wind", rarity = "Epic", verb = "uncork a tornado that grabs and flings" },
			color = C(150, 205, 230),
			desc = "Uncork it: a tornado spins out the way you aim and drifts across the pillars for 3.6 s. It scoops up to 3 at a time - anyone it grabs gets spun around and FLUNG out the way it's going, and a just-flung rival can't be scooped again for a moment. You can outrun it. 1 jar.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "ctornado", ahead = 4, speed = 12, life = 3.6, radius = 4.5, height = 10, spinTime = 0.9, rise = 8,
				orbit = 2.6, spinRate = 10, knock = 34, lift = 0.5, cooldown = 1.0, grace = 1.6, maxCaught = 3 },
			bot = { use = "melee", range = 24 },
		},
		-- BOWLING BALL (Common, r2): roll it from your feet along the floor (30 studs/s, 1.5 s, hops a narrow gap); it knocks
		-- everyone it rolls into along its path (26). Jump over it. A Common counterpart to the Rubber Ball's bounces.
		BowlingBall = {
			tool = "Bowling Ball", icon = "rbxassetid://77804167140865", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "bowl it: it rolls and knocks everyone in its lane" },
			color = C(70, 60, 200),
			desc = "Bowl it along the ground: the ball rolls straight ahead, hops narrow gaps, and knocks over everyone in its lane. STRIKE! Jump over it to dodge. 2 balls.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cbowl", delay = 0.15, speed = 30, life = 1.5, ballR = 1.1, gapHop = 0.25, radius = 2.8, jumpClear = 4.5,
				knock = 26, lift = 0.3, cooldown = 1.2 },
			bot = { use = "melee", range = 22 },
		},
		-- KICK ME SIGN (Rare, r2): slap a sign on the fighter right in front of you (9 studs). For 7 s every hit on them
		-- knocks them 1.5x as far (ItemHandler's SOPMarked hook). The slap itself is just a tap. A whiff keeps the sign.
		KickMeSign = {
			tool = "Kick Me Sign", icon = "rbxassetid://97536619099157", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_sword", ui = { action = "act_sword", rarity = "Rare", verb = "slap it on someone: they fly 1.5x as far" },
			color = C(230, 190, 120),
			desc = "Slap the sign on whoever is right in front of you. For 7 seconds their first BIG hit sends them 1.5x as far and knocks the sign off. Everyone can see it. Miss and you keep the sign.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabSwordSlash" } },
			sounds = { equip = "Equip" },
			lab = { mech = "ckickme", reach = 9, width = 3, cone = 0.45, tap = 8, duration = 7, mult = 1.5, strongMin = 30, missCd = 0.5, cooldown = 1.0 },
			bot = { use = "melee", range = 8 },
		},
		-- IRON ANCHOR (Rare, r2): drop anchor: for 6 s you are HEAVY. Knockback on you x0.4 (ItemHandler's SOPKnockResist
		-- hook, like the old Golden Apple), but you walk 25 % slower. A save for a tight spot, not a weapon.
		IronAnchor = {
			tool = "Iron Anchor", icon = "rbxassetid://95988324333929", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_slam", ui = { action = "act_slam", rarity = "Rare", verb = "drop anchor: 6 s heavy, hard to knock off" },
			color = C(95, 105, 125),
			desc = "Drop anchor: for 6 seconds you're HEAVY. Every hit on you only moves you 40% as far, but you walk a bit slower. 1 anchor.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "canchor", duration = 6, resist = 0.4, slow = 0.75, cooldown = 1.0 },
			bot = { use = "self" },
		},
		-- LIFE BUOY (Epic, r2): put it on; for 25 s the first real fall off a pillar (well below where you last stood, falling
		-- fast, nothing under you) is caught: the buoy lifts you up the pillar's side and onto the nearest top. One save.
		LifeBuoy = {
			tool = "Life Buoy", icon = "rbxassetid://81597652604465", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Epic", verb = "wear it: your next fall gets saved" },
			color = C(255, 90, 70),
			desc = "Put it on: for 25 seconds, the first time you get knocked off, the buoy catches you and floats you back up onto the nearest pillar. One save.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cbuoy", duration = 25, fallSpeed = 25, drop = 10, clear = 14, search = 42, riseSpeed = 48, flySpeed = 42,
				over = 4, saveMax = 3.2, cooldown = 1.0 },
			bot = { use = "self" },
		},
		-- LASSO (Rare, r3): throw a loop straight down your aim (32 studs); the first fighter on the line is yanked ~10 studs
		-- toward you (over the gap from the next pillar = they drop). A miss keeps the rope. A wall stops it; Shields block it.
		Lasso = {
			tool = "Lasso", icon = "rbxassetid://77158878090925", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_grapple", ui = { action = "act_grapple", rarity = "Rare", verb = "rope someone and yank them toward you" },
			color = C(200, 150, 90),
			desc = "Aim and throw: the loop flies straight out up to 26 studs and the first person it catches gets YANKED about 8 studs toward you. Yank them off their pillar into the gap! A miss keeps the rope. 2 throws.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			-- day 2 balance (Nov 2): it hits instantly down the line, so 32 studs + a 10-stud yank + a 1 s miss let it pick people
			-- off the next pillar almost at will; now 26 studs, an 8-stud yank and 1.5 s after a miss (still a strong Rare)
			lab = { mech = "classo", range = 26, width = 2.6, pull = 8, stopShort = 4, speed = 34, up = 9, missCd = 1.5, cooldown = 1.5 },
			bot = { use = "melee", range = 22 },
		},
		-- WRECKING BALL (Epic, r3): a shadow lane marks 28 studs in front of you for 0.9 s, then a giant ball on a chain swings
		-- down and sweeps it away from you: everyone in the lane (4.5 studs either side) is knocked along it (40). Step out!
		WreckingBall = {
			tool = "Wrecking Ball", icon = "rbxassetid://102552660396690", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_slam", ui = { action = "act_slam", rarity = "Epic", verb = "call a wrecking ball down your lane" },
			color = C(60, 60, 70),
			desc = "Point it down a lane: a shadow marks the path, then a giant wrecking ball swings down and smashes through everyone in it, sending them flying away from you. They can see it coming. 1 ball.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cwreck", startAhead = 2, length = 28, width = 4.5, warn = 0.9, sweep = 0.55, ballR = 3.2, reachUp = 9,
				knock = 40, lift = 0.45, cooldown = 1.0 },
			bot = { use = "melee", range = 24 },
		},
		-- GLUE BOTTLE (Common, r3): lob it at a spot (crosshair, 30 studs): a sticky puddle (6 studs) for 8 s. Anyone standing
		-- in it walks at 45 % and can only make tiny hops (gone 0.4 s after they step out). Zoning: block a bridge spot, slow someone near an edge.
		GlueBottle = {
			tool = "Glue Bottle", icon = "rbxassetid://76137088057735", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "lob a sticky glue puddle: slow, tiny hops" },
			color = C(240, 220, 90),
			desc = "Lob it at a spot: it splats into a sticky glue puddle for 8 seconds. Anyone standing in it walks super slowly and can only make tiny hops. Glue the edge, then knock them off! 2 bottles.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cglue", range = 30, flight = 0.4, radius = 6, height = 6, life = 8, slow = 0.45, jumpMult = 0.4, hold = 0.4, cooldown = 1.2 },
			bot = { use = "melee", range = 26 },
		},
		-- STICKY BOMB (Rare, itemsC2): lob it at the crosshair spot (34 studs). It STICKS to whoever it lands next to (3.5
		-- studs) or to the floor, beeps, and blows up 1.8 s later: the one wearing it is blasted the way it flew (36), everyone
		-- else within 7 studs away from it (34 -> 20). Readable: a blinking bomb on someone's back, the victim can run at others.
		StickyBomb = {
			tool = "Sticky Bomb", icon = "rbxassetid://129313948647266", kind = "lab", v2 = true, uses = 2, cooldown = 1.4,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "stick a bomb on someone: BOOM in 2 s" },
			color = C(255, 90, 60),
			desc = "Lob it at someone: it STICKS to them (or the floor), beeps, and blows up 2 seconds later, blasting them and everyone near them away. Run if it's on you! 2 bombs.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "csticky", range = 34, flight = 0.45, fuse = 1.8, stickR = 3.5, radius = 7, knockOn = 36, knockNear = 34,
				knockFar = 20, lift = 0.5, cooldown = 1.4 },
			bot = { use = "melee", range = 28 },
		},
		-- BUMPER POST (Rare, itemsC2): plant a pinball bumper on the ground at the crosshair (16 studs) for 12 s. Any enemy who
		-- touches it (3.4 studs) is BOINGED away (30, lift 0.35, once per 0.7 s per person). Zoning: guard an edge or a bridge.
		-- Never you. 2 posts; at most 2 standing per owner. No ground there = nothing spent.
		BumperPost = {
			tool = "Bumper Post", icon = "rbxassetid://110634719949600", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "plant a pinball bumper: enemies bounce off" },
			color = C(255, 70, 160),
			desc = "Plant a pinball bumper where you aim. For 12 seconds anyone who runs into it gets BOINGED away hard. Guard your edge with it! You bounce right past it. 2 bumpers.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cbumper", range = 16, rise = 0.25, life = 12, radius = 3.4, height = 6, knock = 30, lift = 0.35, perCd = 0.7,
				maxAlive = 2, missCd = 0.4, cooldown = 1.0 },
			bot = { use = "melee", range = 12 },
		},
		-- BEAR TRAP (Rare, itemsC2): set a trap on the ground at the crosshair (12 studs). It arms after 0.6 s and waits up to
		-- 25 s. The first enemy who steps on it (2.3 studs) is SNAPPED: can't move or jump for 1.4 s; knockback still works on
		-- them, so follow up. Shields walk over it. Never you. 2 traps; at most 2 set per owner.
		BearTrap = {
			tool = "Bear Trap", icon = "rbxassetid://137988004135864", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "set a trap: whoever steps in is stuck" },
			color = C(170, 175, 185),
			desc = "Set a trap where you aim. The first enemy who steps on it gets SNAPPED and can't move or jump for 1.4 seconds - but a solid hit knocks them free early! 2 traps.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cbeartrap", range = 12, arm = 0.6, life = 25, radius = 2.3, height = 3, hold = 1.4, maxAlive = 2, missCd = 0.4,
				cooldown = 1.0 },
			bot = { use = "melee", range = 10 },
		},
		-- WHOOPEE CUSHION (Common, day pass Nov 2): hide a cushion on the ground where you aim (12 studs). Arms in 0.5 s, waits
		-- 25 s. The first enemy who steps on it is launched high into the air with a PFFFT (power 16, lift 2.4: mostly up,
		-- they land close by). Shields walk over it. Never you. 2 out at once.
		WhoopeeCushion = {
			tool = "Whoopee Cushion", icon = "rbxassetid://120146222380796", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "hide a cushion: whoever steps on it goes flying" },
			color = C(255, 95, 170),
			desc = "Hide a whoopee cushion on the ground where you aim. The first enemy who steps on it gets launched high into the air with a very rude noise. 2 cushions.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cwhoopee", range = 12, arm = 0.5, life = 25, radius = 2.4, height = 3, knock = 16, lift = 2.4, maxAlive = 2,
				missCd = 0.4, cooldown = 1.0 },
			bot = { use = "melee", range = 10 },
		},
		-- THUNDER CLOUD (Epic, itemsC2 r2): a storm cloud forms over the crosshair spot (40 studs), then for 2.4 s it creeps
		-- toward the nearest enemy under it (16 studs) at 11 studs/s (walking speed is 16: you CAN outrun it, its shadow shows
		-- where it is), then lightning strikes the ground under it: 34 away from the strike within 5.5 studs, lift 0.6.
		ThunderCloud = {
			tool = "Thunder Cloud", icon = "rbxassetid://98380365596214", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "a storm cloud rolls onto your spot: ZAP" },
			color = C(120, 150, 255),
			desc = "Aim at a spot: a storm cloud forms just short of it and rolls straight onto it, then lightning STRIKES exactly there and blasts everyone nearby away. Get out of its shadow! 1 cloud.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "ccloud", range = 40, height = 11, form = 0.5, hunt = 2.4, drift = 3, hunt_r = 16, speed = 11, radius = 5.5, knock = 34,
				lift = 0.6, cooldown = 1.0 },
			bot = { use = "melee", range = 34 },
		},
		-- SMOKE BOMB (Common, itemsC2 r2): slam it at your feet: a thick grey smoke cloud (9 studs) hangs there for 6 s (from
		-- outside nobody can see in or aim at you; from inside you see out) and you get a 2.5 s speed burst (x1.3) to slip away.
		SmokeBomb = {
			tool = "Smoke Bomb", icon = "rbxassetid://133945905824186", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_use", ui = { action = "act_use", rarity = "Common", verb = "vanish in a smoke cloud and run" },
			color = C(150, 150, 165),
			desc = "Slam it down: a thick smoke cloud hides you for 6 seconds (nobody outside can see in) and you get a quick burst of speed to slip away. 2 bombs.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "csmokebomb", radius = 9, life = 6, speedMult = 1.3, speedTime = 2.5, cooldown = 1.5 },
			bot = { use = "self" },
		},
		-- BOLA (Common, itemsC2 r2): whirl and throw it down your aim line (30 studs): the first fighter it reaches is TANGLED
		-- for 2.5 s (half speed, no jumping: no hopping away to the next pillar) and nudged along the throw (8). A wall stops it,
		-- Shields block it, a miss keeps the bola.
		Bola = {
			tool = "Bola", icon = "rbxassetid://91512868087599", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_aim", ui = { action = "act_aim", rarity = "Common", verb = "tangle someone's legs: slow, no jumping" },
			color = C(210, 160, 90),
			desc = "Aim and throw: the bola wraps around the first person it reaches. For 2.5 seconds they're tangled: half speed and NO jumping. A miss keeps it. 2 throws.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cbola", range = 30, width = 2.4, speed = 70, slow = 0.5, hold = 2.5, knock = 8, lift = 0.1, missCd = 0.8,
				cooldown = 1.2 },
			bot = { use = "melee", range = 24 },
		},
		-- FRYING PAN (Rare, itemsC2 r3): raise it for a 0.6 s PARRY window. Any hit on you in that window (a punch, a slam, an
		-- arrow) is cancelled and the attacker is blown away (38). The game's own parry path (dormant since the Wind Sword lost
		-- its guard): PARRY! effect, cooldown cut to 0.4 s when a parry lands. 3 raises. Skill counter: time it.
		FryingPan = {
			tool = "Frying Pan", icon = "rbxassetid://114596990087364", kind = "lab", v2 = true, uses = 3, cooldown = 1.6,
			action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "time it: PARRY a hit back at them" },
			color = C(80, 80, 92),
			desc = "Raise the pan at the right moment: if anyone hits you in that split second, CLANG! Their hit is cancelled and THEY get blasted away. Time it! 3 raises.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cpan", window = 0.6, reflectKnock = 38, reflectLift = 0.45, parryCooldown = 0.4, cooldown = 1.6 },
			bot = { use = "self" },
		},
		-- FLASH BOMB (Common, itemsC2 r3): lob it at the crosshair spot (30 studs); 0.5 s later it pops in a blinding flash.
		-- Everyone within 16 studs who can see it (no wall) is whited out on their own screen: 1.8 s facing it, 0.8 s if they were
		-- looking away. Within 4 studs also a small pop (12). Never you. Set-up tool: blind them, then knock them.
		FlashBomb = {
			tool = "Flash Bomb", icon = "rbxassetid://130350357504585", kind = "lab", v2 = true, uses = 2, cooldown = 1.4,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "blind everyone who looks at it" },
			color = C(255, 245, 170),
			desc = "Lob it: it pops in a blinding FLASH. Everyone nearby who's looking at it can't see for almost 2 seconds. Look away to dodge it! 2 bombs.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cflash", range = 30, flight = 0.5, radius = 16, blindFull = 1.8, blindSide = 0.8, popR = 4, pop = 12,
				popLift = 0.3, cooldown = 1.4 },
			bot = { use = "melee", range = 24 },
		},
		-- GRABBY HAND (Epic, itemsC2 r3): a big foam hand snaps out 9 studs in front (60 degree cone), GRABS the nearest fighter,
		-- hoists them over your head for 0.6 s and THROWS them the way you aim (38, lift 0.5). A wall = no grab; Shield blocks;
		-- a hit on you or them mid-hold drops them. A whiff keeps the hand. 1 grab.
		GrabbyHand = {
			tool = "Grabby Hand", icon = "rbxassetid://114051322538423", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_grapple", ui = { action = "act_grapple", rarity = "Epic", verb = "grab someone and THROW them" },
			color = C(255, 200, 40),
			desc = "Aim at someone right in front of you to grab them, lift them over your head and THROW them wherever you aim. Aim at the water! A miss keeps the hand. 1 grab.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cgrab", reach = 9, width = 3, cone = 0.5, hold = 0.6, up = 5, knock = 38, lift = 0.5, missCd = 0.8, cooldown = 1.0 },
			bot = { use = "melee", range = 7 },
		},
		-- SPUD BOMB (Rare, itemsC2 r4; named "Hot Potato" until r10 - a blessing is called that): throw it down your aim line (30): the first fighter it reaches HOLDS the potato. 4 s
		-- later it explodes and blasts whoever holds it then (40). The holder passes it by touching someone else (3.5 studs;
		-- not straight back for 1 s, never to the thrower). Shield at the bang blocks. A miss keeps it.
		SpudBomb = {
			tool = "Spud Bomb", icon = "rbxassetid://134981971447066", kind = "lab", v2 = true, uses = 1, cooldown = 1.2,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "give someone a ticking spud bomb" },
			color = C(200, 140, 70),
			desc = "Throw a ticking SPUD BOMB at someone: in 4 seconds it explodes and blasts whoever is holding it! They can pass it on by touching someone else (never back to you). A miss keeps it.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cpotato", range = 30, width = 2.4, speed = 70, fuse = 4.0, passR = 3.5, botPassBonus = 2.5, passCd = 0.4, backCd = 1.0,
				knock = 40, lift = 0.55, missCd = 0.8, cooldown = 1.2 },
			bot = { use = "melee", range = 26 },
		},
		-- WIND-UP CHOMPER (Rare, itemsC2 r4): set down a wind-up teeth toy: it waddles forward at 13, turns toward the nearest
		-- enemy within 14 studs (3 rad/s) and CHOMPS the first it reaches (30). Walls turn it; it walks off edges. 6 s. 2 toys.
		WindUpChomper = {
			tool = "Wind-Up Chomper", icon = "rbxassetid://115224602210470", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "a toy that marches and CHOMPS" },
			color = C(240, 240, 235),
			desc = "Wind it up and set it down: the clattering teeth march straight the way you aim and CHOMP the first person in their path off their feet. Walls turn them round. 2 toys.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cchomp", life = 6, speed = 13, seek = 14, turn = 3, bite = 2.6, knock = 30, lift = 0.45, cooldown = 1.5 },
			bot = { use = "melee", range = 14 },
		},
		-- CACTUS SUIT (Rare, itemsC2 r4): 6 s of spikes: anyone within 3.6 studs of you is pricked and bounced away (24, each
		-- person at most every 0.9 s). Counters rushers, grabbers and punchers. 2 suits.
		CactusSuit = {
			tool = "Cactus Suit", icon = "rbxassetid://89923187684285", kind = "lab", v2 = true, uses = 2, cooldown = 2.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "spikes: anyone close gets bounced" },
			color = C(80, 170, 70),
			desc = "Put on a spiky cactus suit for 6 seconds: anyone who gets close to you gets PRICKED and bounced away. Nobody can rush you! 2 suits.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "ccactus", life = 6, radius = 3.6, everyEach = 0.9, knock = 24, lift = 0.35, cooldown = 2.0 },
			bot = { use = "self" },
		},
		-- TRIP WIRE (Common, itemsC2 r7): a wire along the floor from your feet to where you aim (3-14 studs, same floor height).
		-- Armed after 0.5 s for 15 s: anyone RUNNING across it (8+ studs/s) trips: thrown forward the way they were going (20,
		-- low) and no jumping for 0.8 s. 3 trips and it snaps. Never you. 2 wires.
		TripWire = {
			tool = "Trip Wire", icon = "rbxassetid://116141490898717", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "anyone who runs over it TRIPS" },
			color = C(230, 60, 60),
			desc = "String a wire along the floor to where you aim. Anyone who RUNS across it trips and goes flying forward the way they were running. Put it by the edge! 2 wires.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cwire", range = 14, minLen = 3, arm = 0.5, life = 15, width = 1.3, minSpeed = 8, again = 1.5, maxTrips = 3,
				knock = 20, lift = 0.15, noJump = 0.8, cooldown = 1.2 },
			bot = { use = "melee", range = 12 },
		},
		-- SNOW PLOW (Rare, itemsC2 r7): 3 s charge at x1.3 speed behind a plow blade: everyone the blade meets (3.4 studs ahead,
		-- 2.8 to each side) is shoved ahead again and again (16 every 0.2 s); at the end everyone still on it gets a heave (30).
		SnowPlow = {
			tool = "Snow Plow", icon = "rbxassetid://83493619909403", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "charge and SHOVE everyone ahead" },
			color = C(255, 170, 40),
			desc = "Charge forward behind a big plow for 3 seconds: everyone in front of you gets shoved along ahead of you, then HEAVED at the end - or press again to heave early! Plow them right off the edge! 2 charges.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cplow", time = 3, speed = 1.3, reach = 3.4, halfWidth = 2.8, every = 0.2, tick = 16, tickLift = 0.05,
				final = 30, finalLift = 0.4, cooldown = 1.5 },
			bot = { use = "melee", range = 8 },
		},
		-- TIDE WAVE (Rare, Nov 5): SLAM a ring of sea water out around you: everyone it catches gets washed straight
		-- back away from you (14 studs, every side). The whole sea answers! 2 slams.
		TideWave = {
			tool = "Tide Wave", icon = "rbxassetid://85898136834208", kind = "melee", uses = 2, consumeOnSwing = true, -- Nov 8 (job B, real client): no "v2 = true": v2 sent every use to the lab/meter path, which has no Tide Wave handler, so the slam never fired for anyone (uses stayed 2/2); the melee slam path in ItemHandler is the one it was built for. Nov 8 (job E): consumeOnSwing is back in front of this comment (v814 had put it inside the comment, so a slam never spent a use)
			cooldown = 2.5, windup = 0.5, range = 14, arcDot = -1, knock = 30, lift = 0.5, maxTargets = 8, slam = true, heavy = true, travel = true, travelDur = 0.45, groundOnly = true, airClear = 2.5,
			action = "act_slam", ui = { action = "act_slam", rarity = "Rare", verb = "SLAM a wave: everyone around you gets washed back" },
			color = C(60, 200, 230),
			desc = "Raise it and SLAM: a ring of sea water rolls out around you (14 studs) and washes back whoever it reaches, nearest first. Be well off the ground as the crest passes and it rolls under you. 2 slams.",
			anims = { idle = "HoldShared", swing = { "HammerSlam" }, equip = "HoldSharedEquip" },
			sounds = { swing = "Whoosh", hit = "Bubbles", equip = "Equip" },
			bot = { range = 10 },
		},
		-- GULL CALL (Epic, Nov 5): cry out and a seagull swoops in, circles, then DIVE-BOMBS the nearest enemy,
		-- knocking them the way it's diving. Nobody close? It just circles home (no call spent).
		GullCall = {
			tool = "Gull Call", icon = "rbxassetid://81016430120716", kind = "lab", v2 = true, uses = 2, cooldown = 2.5,
			action = "act_throw", ui = { action = "act_throw", rarity = "Epic", verb = "call a gull: it dive-bombs the nearest enemy" },
			color = C(240, 244, 250),
			desc = "Cry out: a seagull locks onto the nearest enemy within 30 studs, circles, then DIVE-BOMBS the spot it locked. See the ring? Sidestep before it dives! Nobody close enough? It just circles home and you keep the call. 2 calls.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cgull", range = 30, warn = 0.9, diveTime = 0.5, radius = 4, knock = 32, lift = 0.4, cooldown = 2.5 },
			bot = { use = "throw", range = 30 },
		},
	}
	local ORDER = { "ShockwaveDrum", "AnvilDrop", "TornadoJar", "BowlingBall", "KickMeSign", "IronAnchor", "LifeBuoy", "Lasso", "WreckingBall", "GlueBottle", "StickyBomb", "BumperPost", "BearTrap", "ThunderCloud", "SmokeBomb", "Bola", "FryingPan", "FlashBomb", "GrabbyHand", "SpudBomb", "WindUpChomper", "CactusSuit", "TripWire", "SnowPlow", "WhoopeeCushion", "TideWave", "GullCall" }
	Defs.CombatOrder = Defs.CombatOrder or {}
	for _, id in ipairs(ORDER) do
		local d = NEW[id]
		if d and not Defs.Items[id] then
			d.id = id
			Defs.Items[id] = d
			Defs.ByTool[d.tool] = id
			local seen = false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			table.insert(Defs.CombatOrder, id)
			if Defs.ShortDesc then
				local v = d.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
