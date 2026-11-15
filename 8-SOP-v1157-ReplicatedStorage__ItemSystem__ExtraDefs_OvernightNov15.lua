-- ExtraDefs_OvernightNov15 (Nov 15 2026 overnight, content lane): 30 NEW round items for the current keep-list pool.
-- Loaded by ItemDefs' ExtraDefs hook (every ItemSystem ModuleScript named ExtraDefs_*). Every item is kind="lab" + v2,
-- so ItemHandler.perform's gating runs first and LabItemsServer's wrapper routes them to the handlers registered by
-- ServerScriptService.LabItemsNov15Server (_G.SOPLabItems.HANDLERS[mech]). Tools: built from
-- ReplicatedStorage.ItemSystem.Nov15ItemModels by ServerScriptService.NewItemsNov15Tools (part primitives, no uploads).
-- Animations/sounds: EXISTING uploaded clips and verified sound ids only (aliases below resolve the keyframed Nov 11
-- versions when that switch is on, the base clips otherwise). Nothing shelved is restored; every mech is new.
-- SWITCH: ReplicatedStorage.NewItemsNov15 (BoolValue, tools on/off). Every knock number <= 44 (game ceiling 58).
return function(Defs)
	local C = Color3.fromRGB

	-- anim aliases: resolve to the keyframed Nov 11 clips when present (AnimsNov11 switch), the base clips otherwise.
	-- Aliases are assigned once here and refreshed once 1.5 s later (the ZZAnimsNov11 module sorts AFTER this one).
	local ALIAS = {
		N15Hold = { "HoldShared" }, N15Equip = { "HoldSharedEquip" },
		N15Throw = { "RvThrowRelease", "ThrowRelease" }, N15Draw = { "ThrowCharge" },
		N15Swing = { "RvSwordSlash1", "SwordSlash1" }, N15Swing2 = { "RvSwordSlash2", "SwordSlash2" },
		N15Bat = { "BatSwing" }, N15Thrust = { "SpearThrust" },
		N15Slam = { "N11HammerSlam", "HammerSlam" }, N15OrbSlam = { "N11OrbSlam", "HammerSlam" },
		N15Uppercut = { "N11Uppercut", "Punch" }, N15Point = { "RvGunFire", "GunFire" },
		N15Place = { "RvPlace", "ThrowRelease" }, N15Use = { "RvDrink", "Drink" },
		N15Toss = { "N11TossMitts", "ThrowRelease" }, N15Shield = { "ShieldBlock" }, N15Feather = { "FeatherUse" },
	}
	local function resolveAnims()
		for alias, prefs in pairs(ALIAS) do
			for _, rig in ipairs({ "R6", "R15" }) do
				Defs.Anims[rig] = Defs.Anims[rig] or {}
				for _, p in ipairs(prefs) do
					if Defs.Anims[rig][p] then Defs.Anims[rig][alias] = Defs.Anims[rig][p] break end
				end
			end
		end
	end
	resolveAnims()
	pcall(function()
		task.defer(function() task.wait(1.5) pcall(resolveAnims) end)
	end)

	local H = { idle = "N15Hold", equip = "N15Equip" }
	local function d(t) t.nov15 = true t.group = "N15" return t end
	local ITEMS = {
		-- ===== melee niche (the current pool has none) =====
		N15_FoamBat = d({
			tool = "Foam Bat", kind = "lab", v2 = true, uses = 6, cooldown = 0.9,
			action = "act_sword", ui = { action = "act_sword", rarity = "Common", verb = "bop someone straight UP" },
			color = C(96, 175, 255), model = "oversized foam baseball bat, sky blue + white, chunky",
			desc = "Whack a rival and they pop straight UP into the air. Silly, soft and satisfying. 6 bops.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Bat" } },
			sounds = { swing = "Whoosh", hit = "BatHit", equip = "Equip" },
			lab = { mech = "n15_foambat", range = 6.5, dot = 0.3, power = 24, lift = 0.95, cooldown = 0.9 },
			bot = { use = "melee", range = 6 },
		}),
		N15_MeteorMitt = d({
			tool = "Meteor Mitt", kind = "lab", v2 = true, uses = 3, cooldown = 1.3,
			action = "act_slam", ui = { action = "act_slam", rarity = "Rare", verb = "lunge in with a meteor punch" },
			color = C(220, 70, 40), model = "big boxing mitt with meteor cracks, dark red + orange glow",
			desc = "Lunge 7 studs where you look and land a meteor punch on the first rival in the way. Leaves a crater ring. 3 lunges.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Uppercut" } },
			sounds = { swing = "Whoosh", hit = "Pow", equip = "Equip" },
			lab = { mech = "n15_meteormitt", dash = 7, reach = 5.5, power = 38, lift = 0.55, cooldown = 1.3 },
			bot = { use = "plow", range = 8 },
		}),
		N15_TideTrident = d({
			tool = "Tide Trident", kind = "lab", v2 = true, uses = 5, cooldown = 1.1,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "long thrust that shoves them away" },
			color = C(46, 168, 160), model = "toy trident, teal + sand gold, three stubby prongs",
			desc = "A long thrust (11 studs, narrow): the first rival it reaches is shoved straight away from you, even across a small gap. 5 thrusts.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Thrust" } },
			sounds = { swing = "Whoosh", hit = "Pow", equip = "Unsheath" },
			lab = { mech = "n15_tidetrident", range = 11, dot = 0.86, power = 30, lift = 0.35, cooldown = 1.1 },
			bot = { use = "melee", range = 9 },
		}),
		-- ===== zaps and shots =====
		N15_StormRod = d({
			tool = "Storm Rod", kind = "lab", v2 = true, uses = 3, cooldown = 1.5,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "lightning that jumps to a second rival" },
			color = C(120, 130, 150), model = "short rod with a gold fork tip, storm gray + electric yellow glow",
			desc = "Zap the nearest rival you are looking at (42 studs): the bolt knocks them and arcs to one more rival nearby for a lighter hit. 3 zaps.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Point" } },
			sounds = { swing = "Zap", hit = "Thunder", equip = "Equip" },
			lab = { mech = "n15_stormrod", range = 42, dot = 0.75, power = 20, lift = 0.4, chain = 12, chainPower = 14, cooldown = 1.5 },
			bot = { use = "zap", range = 40 },
		}),
		N15_CocoCannon = d({
			tool = "Coco Cannon", kind = "lab", v2 = true, uses = 3, cooldown = 1.5,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "fire a coconut in a flat fast line" },
			color = C(146, 102, 62), model = "bamboo tube cannon with a coconut loaded, brown + leaf green",
			desc = "Fire a coconut in a flat fast line. A direct hit lands HARD; a near miss still splashes. 3 shots.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Point" } },
			sounds = { swing = "Rocket", hit = "Boom", equip = "Equip" },
			lab = { mech = "n15_cococannon", speed = 140, grav = 6, radius = 0.8, life = 0.9, power = 38, lift = 0.5,
				splashR = 3.5, splashPower = 18, cooldown = 1.5 },
			bot = { use = "cannon", range = 55 },
		}),
		N15_CherryBomb = d({
			tool = "Cherry Bomb", kind = "lab", v2 = true, uses = 2, cooldown = 0.9,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw it: it bursts where it lands" },
			color = C(222, 45, 65), model = "round red cherry bomb with a stem fuse, red + dark stem",
			desc = "Throw it in an arc: it bursts where it lands and blasts everyone nearby outward. 2 bombs.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Boom", equip = "Equip" },
			lab = { mech = "n15_cherrybomb", speed = 52, grav = 60, radius = 0.7, life = 3.5, blastR = 7, power = 30, lift = 0.5, cooldown = 0.9 },
			bot = { use = "zap", range = 55, min = 12 },
		}),
		N15_ZippyBee = d({
			tool = "Zippy Bee", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "release a bee that chases someone" },
			color = C(255, 205, 60), model = "fat cartoon bee on a handheld flower pot, yellow + black",
			desc = "Let the bee out: it buzzes after the nearest rival for 4 seconds. The sting is a small knock and a surprised hop. 2 bees.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Flap", hit = "Squeak", equip = "Equip" },
			lab = { mech = "n15_zippybee", speed = 9, turn = 7, life = 4, seek = 60, stingR = 2.2, power = 12, lift = 1.15, cooldown = 1.2 },
			bot = { use = "zap", range = 45 },
		}),
		-- ===== traps and zones =====
		N15_JackBox = d({
			tool = "Jack Box", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "plant a spring-loaded surprise" },
			color = C(150, 95, 220), model = "wind-up toy box with a star crank, purple + yellow",
			desc = "Set it down: it winds up, and the next rival who steps close gets sprung straight into the air. Lasts 20 s. 1 box.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Place" } },
			sounds = { swing = "Squeak", hit = "Boing", equip = "Equip" },
			lab = { mech = "n15_jackbox", arm = 0.8, life = 20, trig = 3, upPower = 45, cooldown = 1.0 },
			bot = { use = "decoy" },
		}),
		N15_SlimePuddle = d({
			tool = "Slime Puddle", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw sticky goo where they land" },
			color = C(120, 220, 90), model = "jar of green slime; puddle is a flat goo disc",
			desc = "Throw it: it lands as a sticky puddle for 10 s. Rivals in the goo are slowed and cannot jump. 2 throws.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Splat", equip = "Equip" },
			lab = { mech = "n15_slime", speed = 40, grav = 55, radius = 0.7, life = 3.0, zoneR = 4, zoneLife = 10, mult = 0.55, cooldown = 1.0 },
			bot = { use = "zap", range = 40, min = 6 },
		}),
		N15_SnapTrap = d({
			tool = "Snap Trap", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "plant a trap that roots them" },
			color = C(150, 155, 165), model = "cartoon bear trap, steel gray + red base",
			desc = "Set it down: the first rival to step on it is held in place for 1.5 s. Perfect at a pillar edge. 2 traps.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Place" } },
			sounds = { swing = "Squeak", hit = "TrapSnap", equip = "Equip" },
			lab = { mech = "n15_snaptrap", arm = 0.6, life = 25, trig = 2.2, root = 1.5, cooldown = 1.0 },
			bot = { use = "decoy" },
		}),
		N15_TornadoTotem = d({
			tool = "Tornado Totem", kind = "lab", v2 = true, uses = 1, cooldown = 2.0,
			action = "act_place", ui = { action = "act_place", rarity = "Epic", verb = "plant a vortex that drags them in" },
			color = C(216, 180, 120), model = "stacked totem with spiral top, sandstone + cyan glow",
			desc = "Plant it: for 6 s its vortex drags every rival within 10 studs toward it, then pops them outward. 1 totem.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Place" } },
			sounds = { swing = "Wind", hit = "Wind", equip = "Equip" },
			lab = { mech = "n15_totem", life = 6, zoneR = 10, pull = 9, popPower = 10, popLift = 0.35, cooldown = 2.0 },
			bot = { use = "pulse", range = 10 },
		}),
		N15_SmokePuff = d({
			tool = "Smoke Puff", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw a smoke cloud that blinds" },
			color = C(170, 155, 205), model = "powder pouch with a tied knot, dusty lilac",
			desc = "Throw it: a dense smoke cloud sits there for 6 s. Fighters inside cannot see or be aimed at - bots refuse to shoot into it. 2 throws.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Wind", equip = "Equip" },
			lab = { mech = "n15_smoke", speed = 42, grav = 55, radius = 0.7, life = 3.0, zoneR = 8, zoneLife = 6, cooldown = 1.2 },
			bot = { use = "decoy", range = 30 },
		}),
		-- ===== recovery and movement =====
		N15_SpringBoots = d({
			tool = "Spring Boots", kind = "lab", v2 = true, uses = 1, cooldown = 2.5,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "your next 3 jumps launch 2x" },
			color = C(255, 150, 50), model = "big boots with visible coils under the soles, orange + silver",
			desc = "Wind the coils: your next 3 jumps within 8 s launch at 2x height. 1 wind-up.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Boing", equip = "Equip" },
			lab = { mech = "n15_spring", jumps = 3, time = 8, jumpMult = 2.0, cooldown = 2.5 },
			bot = { use = "self" },
		}),
		N15_AnchorLine = d({
			tool = "Anchor Line", kind = "lab", v2 = true, uses = 1, cooldown = 1.5,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "stick an anchor: one fall save" },
			color = C(70, 95, 150), model = "small ship anchor on a rope coil, navy + rope tan",
			desc = "Throw the anchor into a pillar: for 6 s its line watches you. If you fall, it yanks you back to the anchor once.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Chain", equip = "Equip" },
			lab = { mech = "n15_anchor", speed = 60, grav = 45, radius = 0.7, life = 3.0, tether = 6, drop = 8, maxFlat = 60, cooldown = 1.5 },
			bot = { use = "self", range = 50 },
		}),
		N15_BalloonBuddy = d({
			tool = "Balloon Buddy", kind = "lab", v2 = true, uses = 1, cooldown = 2.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "float up on a balloon" },
			color = C(230, 70, 70), model = "helium tank with one big balloon, red + white",
			desc = "Inflate a balloon and float gently up for 2.5 s, steering a little. Then it pops. A soft way out of trouble.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Wind", equip = "Equip" },
			lab = { mech = "n15_balloon", rise = 3.5, time = 2.5, cooldown = 2.0 },
			bot = { use = "self", range = 14 }, -- generic pick: rises when pressured (jet/rewind are recovery-only in BotAI)
		}),
		N15_EchoBell = d({
			tool = "Echo Bell", kind = "lab", v2 = true, uses = 2, cooldown = 0.6,
			action = "act_use", ui = { action = "act_use", rarity = "Epic", verb = "ring to mark, ring again to snap back" },
			color = C(200, 170, 90), model = "hand bell with a clock face on it, brass + soft blue glow",
			desc = "Ring once to mark where you stand. Ring again within 7 s to snap back to the mark. Two rings.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Warp", equip = "Equip" },
			lab = { mech = "n15_echo", window = 7, maxDist = 400, cooldown = 0.6 },
			bot = { use = "self", range = 14 },
		}),
		N15_DashSneakers = d({
			tool = "Dash Sneakers", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_dash", ui = { action = "act_dash", rarity = "Rare", verb = "dash through them" },
			color = C(240, 240, 245), model = "chunky sneakers with wing fins, white + red",
			desc = "Dash 11 studs where you look. Every rival in your path gets bumped aside. 2 dashes.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Swing" } },
			sounds = { swing = "Whoosh", hit = "Pow", equip = "Equip" },
			lab = { mech = "n15_dash", dist = 11, width = 3, power = 18, lift = 0.5, cooldown = 1.2 },
			bot = { use = "plow", range = 10 },
		}),
		N15_PogoStick = d({
			tool = "Pogo Stick", kind = "lab", v2 = true, uses = 3, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "boing up and shove the crowd" },
			color = C(150, 220, 90), model = "pogo stick with a fat spring, lime + chrome",
			desc = "Boing high into the air and shove everyone right around you. 3 bounces.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Boing", hit = "Pow", equip = "Equip" },
			lab = { mech = "n15_pogo", up = 55, shockR = 4, shockPower = 8, shockLift = 0.4, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		-- ===== aimed strikes =====
		N15_CometCaller = d({
			tool = "Comet Caller", kind = "lab", v2 = true, uses = 1, cooldown = 2.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "call a comet onto a spot" },
			color = C(40, 50, 110), model = "bronze hand telescope with a star dial, navy + gold glow",
			desc = "Mark ground within 55 studs: a warning ring appears, and 1.1 s later a comet slams it, blasting everyone there outward. 1 comet.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Point" } },
			sounds = { swing = "GravHum", hit = "Thunder", equip = "Equip" },
			lab = { mech = "n15_comet", range = 55, delay = 1.1, blastR = 8, power = 34, lift = 0.55, cooldown = 2.0 },
			bot = { use = "cannon", range = 50 },
		}),
		N15_GeyserWhistle = d({
			tool = "Geyser Whistle", kind = "lab", v2 = true, uses = 2, cooldown = 2.0, -- matches lab.cooldown (was 1.3; BotAI reads this and refused the item)
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "erupt a spout under their feet" },
			color = C(255, 150, 130), model = "conch-shell whistle, coral + seafoam",
			desc = "Blow the whistle at a spot within 45 studs: 0.9 s later a water spout erupts and launches anyone there straight up. 2 blows.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Wind", hit = "Bubbles", equip = "Equip" },
			lab = { mech = "n15_geyser", range = 45, delay = 0.9, r = 4, power = 40, lift = 1.2, cooldown = 2.0 },
			bot = { use = "zap", range = 40 },
		}),
		N15_SnowballRoll = d({
			tool = "Snowball Roll", kind = "lab", v2 = true, uses = 1, cooldown = 1.5,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "roll a snowball that grows" },
			color = C(235, 242, 250), model = "mitten scoop + starter snowball, white + ice blue",
			desc = "Roll a snowball across the pillar top: it grows as it goes, and the first rival it hits is bowled over - the bigger, the harder. 1 roll.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "SnowHit", equip = "Equip" },
			lab = { mech = "n15_snowball", speed = 34, r0 = 1.2, r1 = 3.0, growDist = 45, life = 2.5,
				powerMin = 20, powerMax = 40, lift = 0.5, cooldown = 1.5 },
			bot = { use = "zap", range = 40, min = 10 },
		}),
		N15_Boombox = d({
			tool = "Boombox", kind = "lab", v2 = true, uses = 1, cooldown = 1.5,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "drop the bass on everyone" },
			color = C(40, 40, 50), model = "retro boombox with big speakers, black + magenta glow",
			desc = "Set it down: 1.2 s later the bass drops and everyone around it (you too, if you stand close) is blasted outward. 1 drop.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Place" } },
			sounds = { swing = "Drum", hit = "Boom", equip = "Equip" },
			lab = { mech = "n15_boombox", delay = 1.2, blastR = 9, power = 30, lift = 0.5, selfPower = 18, cooldown = 1.5 },
			bot = { use = "pulse", range = 9 },
		}),
		-- ===== control =====
		N15_FrostShard = d({
			tool = "Frost Shard", kind = "lab", v2 = true, uses = 2, cooldown = 1.4,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "freeze them solid for a beat" },
			color = C(170, 220, 255), model = "jagged ice crystal on a strap, pale blue + white glow",
			desc = "Throw it: the first rival it hits is frozen in an ice block for 1.3 s - they cannot move or act. 2 shards.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "SnowHit", equip = "Equip" },
			lab = { mech = "n15_frost", speed = 70, grav = 40, radius = 0.7, life = 2.5, freeze = 1.3, cooldown = 1.4 },
			bot = { use = "zap", range = 60, min = 8 },
		}),
		N15_WebShot = d({
			tool = "Web Shot", kind = "lab", v2 = true, uses = 3, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Common", verb = "web them: slowed, no jumps" },
			color = C(220, 220, 225), model = "wrist web shooter toy with a web cartridge, gray + white",
			desc = "Shoot a web in a straight line (30 studs): the rival it hits is slowed and cannot jump for 3 s. 3 webs.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Point" } },
			sounds = { swing = "Whip", hit = "Splat", equip = "Equip" },
			lab = { mech = "n15_web", range = 30, dot = 0.92, dy = 4, mult = 0.55, time = 3, cooldown = 1.0 },
			bot = { use = "zap", range = 28 },
		}),
		N15_GumWad = d({
			tool = "Gum Wad", kind = "lab", v2 = true, uses = 3, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "gum up their jumps" },
			color = C(255, 130, 180), model = "pink gumball in a wrapper slingshot, bubblegum pink",
			desc = "Fling a gum wad: it sticks to the first rival it hits. For 4 s their jumps are weak and they run a little slower. 3 wads.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Splat", equip = "Equip" },
			lab = { mech = "n15_gum", speed = 55, grav = 50, radius = 0.6, life = 2.5, jumpMult = 0.35, mult = 0.85, time = 4, cooldown = 1.0 },
			bot = { use = "zap", range = 35 },
		}),
		N15_TetherBall = d({
			tool = "Tether Ball", kind = "lab", v2 = true, uses = 1, cooldown = 2.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Epic", verb = "tie yourself to a rival" },
			color = C(255, 140, 40), model = "striped playground ball on a rope spool, orange + white",
			desc = "Throw it at a rival within 35 studs: for 4 s neither of you can get more than 14 studs apart. If one of you is launched, both of you go. 1 ball.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Whip", hit = "Pow", equip = "Equip" },
			lab = { mech = "n15_tether", speed = 65, grav = 45, radius = 0.8, life = 2.5, time = 4, max = 14, pull = 24, cooldown = 2.0 },
			bot = { use = "zap", range = 32 },
		}),
		-- ===== utility and fun =====
		N15_MagnetMitt = d({
			tool = "Magnet Mitt", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			bot = { use = "self", range = 25 },
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "yank a loose item into your hand" },
			color = C(210, 50, 50), model = "horseshoe magnet glove, red/silver poles + spark",
			desc = "Point and click: the nearest loose item on the ground within 40 studs flies into your hand. 2 yanks.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Point" } },
			sounds = { swing = "Reel", hit = "Pickup", equip = "Equip" },
			lab = { mech = "n15_magnet", range = 40, cooldown = 1.0 },
		}),
		N15_IceWall = d({
			tool = "Ice Wall", kind = "lab", v2 = true, uses = 1, cooldown = 1.5,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "grow a wall where it lands" },
			color = C(190, 225, 245), model = "snow-globe brick, frosted blue + white",
			desc = "Throw it: a low ice wall grows where it lands and stands for 6 s, blocking movement and shots. 1 wall.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "SnowHit", equip = "Equip" },
			lab = { mech = "n15_icewall", speed = 45, grav = 55, radius = 0.7, life = 3.0, wallW = 8, wallH = 4, wallT = 1.5, wallLife = 6, cooldown = 1.5 },
			bot = { use = "decoy", range = 25 },
		}),
		N15_PartyPopper = d({
			tool = "Party Popper", kind = "lab", v2 = true, uses = 3, cooldown = 0.8,
			action = "act_use", ui = { action = "act_use", rarity = "Common", verb = "confetti burst around you" },
			color = C(255, 220, 90), model = "stripey cone popper, rainbow confetti",
			desc = "POP! Confetti everywhere and a tiny shove for everyone right next to you. Pure celebration. 3 pops.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Pow", equip = "Equip" },
			lab = { mech = "n15_party", blastR = 5, power = 6, lift = 0.35, cooldown = 0.8 },
			bot = { use = "pulse", range = 6 },
		}),
		N15_FireworkJar = d({
			tool = "Firework Jar", kind = "lab", v2 = true, uses = 2, cooldown = 1.1,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "a jar of bursting rockets" },
			color = C(190, 150, 90), model = "mason jar of bottle rockets, kraft brown + multicolor sticks",
			desc = "Throw the jar: where it lands it bursts into 5 mini-rockets that pop outward in every direction, each a small knock. 2 jars.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Boom", equip = "Equip" },
			lab = { mech = "n15_firework", speed = 48, grav = 55, radius = 0.7, life = 3.0, minis = 5,
				miniSpeedMin = 25, miniSpeedMax = 35, miniGrav = 40, miniR = 3, miniPower = 10, miniLift = 0.4, cooldown = 1.1 },
			bot = { use = "zap", range = 50, min = 12 },
		}),
	}
	local ORDER = {
		"N15_FoamBat", "N15_MeteorMitt", "N15_TideTrident",
		"N15_StormRod", "N15_CocoCannon", "N15_CherryBomb", "N15_ZippyBee",
		"N15_JackBox", "N15_SlimePuddle", "N15_SnapTrap", "N15_TornadoTotem", "N15_SmokePuff",
		"N15_SpringBoots", "N15_AnchorLine", "N15_BalloonBuddy", "N15_EchoBell", "N15_DashSneakers", "N15_PogoStick",
		"N15_CometCaller", "N15_GeyserWhistle", "N15_SnowballRoll", "N15_Boombox",
		"N15_FrostShard", "N15_WebShot", "N15_GumWad", "N15_TetherBall",
		"N15_MagnetMitt", "N15_IceWall", "N15_PartyPopper", "N15_FireworkJar",
	}
	Defs.Nov15Order = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			Defs.Items[id] = e
			if Defs.ByTool then Defs.ByTool[e.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = e.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
