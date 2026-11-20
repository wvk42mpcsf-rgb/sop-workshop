-- ExtraDefs_Nov11A (assistant, Nov 11 2026, ITEM REHAUL helper A: HITS). the owner, 12:03 AM Nov 11: "Rework the current items so they're actually
-- fun, useful and fit knocking people off pillars. Then add 40+ ADDITIONAL items ... Each item needs a clear purpose a kid can understand
-- in about 5 seconds, readable counterplay, proper mobile/controller input, and good SFX, VFX, animations, hit feedback and a model that
-- fits the game." These are the 16 HIT items (design: files/game/overnight-nov11/ITEM_DESIGN_NOV11.md section A), each modelled on a
-- proven party-game item, each ONE obvious thing. Every knock goes through _G.SOPItemsNov9.hit -> ItemHandler.pushItem (the damage %
-- helper multiplies it and adds %). Balance: nothing over the Boxing Glove's 58; at 0% from the middle of a start pillar nothing travels
-- more than 17 emulator studs. Loaded by ItemDefs' ExtraDefs hook. Server: SSS.PillarItems11AServer. Client: SPS.PillarItems11AClient.
-- Tools in ServerStorage.Items (built by build_A.luau from parts and built-in shapes already in the place: zero uploads), each tagged
-- Rehaul11 = true, R11Group = "A", R11Id = <id>. The lead's switch (ReplicatedStorage.ItemRehaulNov11) owns the pool.
return function(Defs)
	local C = Color3.fromRGB
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function an(sw) return { idle = H.idle, equip = H.equip, swing = { sw } } end
	local function D(t) t.rehaul11 = true t.group = "A" t.kind = "lab" t.v2 = true t.sounds = t.sounds or { equip = "Equip" } return t end
	local ITEMS = {
		R11A_FoamBat = D({
			tool = "Foam Bat", uses = 2, cooldown = 0.5, action = "act_use",
			ui = { action = "act_use", rarity = "Rare", verb = "hold to charge, release a big swing" },
			color = C(61, 139, 255), model = "Smash Bros Home-Run Bat / Slap Battles",
			desc = "Hold to charge (the bat glows), let go to swing. A tap is a quick swing, a full charge is a big one. A miss keeps it. 2 swings.",
			anims = an("RvSwordSlash1"),
			lab = { mech = "r11a_bat", reach = 11, dot = 0.25, windup = 0.12, chargeTime = 1.0, powerMin = 40, powerMax = 52, liftMin = 0.5, liftMax = 0.65, cooldown = 0.5 },
			bot = { use = "melee", range = 10 },
		}),
		R11A_LeafBlower = D({
			tool = "Leaf Blower", uses = 1, cooldown = 1.0, action = "act_use",
			ui = { action = "act_use", rarity = "Epic", verb = "blow a steady wind that pushes people" },
			color = C(54, 214, 231), model = "Smash Bros F.L.U.D.D. / Fall Guys fans",
			desc = "Click: 2.5 s of wind blows straight ahead and keeps pushing anyone in the lane. Step sideways out of it! 1 blow.",
			anims = an("RvGunFire"),
			lab = { mech = "r11a_blow", time = 2.5, length = 22, half = 2.6, every = 0.8, power = 13, lift = 0.15, slow = 0.55, cooldown = 1.0 },
			bot = { use = "zap", range = 18 },
		}),
		R11A_HomingBee = D({
			tool = "Homing Bee", uses = 1, cooldown = 1.0, action = "act_throw",
			ui = { action = "act_throw", rarity = "Rare", verb = "a bee chases the nearest rival" },
			color = C(245, 183, 59), model = "Mario Kart homing shell (slow, dodgeable)",
			desc = "Let it go: a bee buzzes after the nearest rival for 4 s and bonks them. It's slow: run, jump or hide behind something!",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11a_bee", speed = 18, turn = 2.2, climb = 7, range = 60, life = 4, radius = 2.8, power = 44, lift = 0.5, cooldown = 1.0 },
			bot = { use = "zap", range = 55 },
		}),
		R11A_Magnet = D({
			tool = "Magnet", uses = 1, cooldown = 1.0, action = "act_use",
			ui = { action = "act_use", rarity = "Rare", verb = "pull everyone near you closer" },
			color = C(255, 77, 109), model = "Ability Wars magnet / Mario Party",
			desc = "Click: a ring shows, then everyone on your pillar near you gets pulled in close for 1 s. Walk away to fight it. No %.",
			anims = an("RvPlace"),
			lab = { mech = "r11a_magnet", warn = 0.5, radius = 16, time = 1.0, pull = 13, stop = 4, cooldown = 1.0 },
			bot = { use = "pulse", range = 14 },
		}),
		R11A_CreamPie = D({
			tool = "Cream Pie", uses = 2, cooldown = 0.6, action = "act_throw",
			ui = { action = "act_throw", rarity = "Common", verb = "splat a pie in their face" },
			color = C(255, 230, 240), model = "Mario Kart Blooper / slapstick pie",
			desc = "Throw it: SPLAT! A small push, and cream covers the corners of their screen for 2 s. 2 pies.",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11a_pie", speed = 95, grav = 40, range = 80, radius = 3.0, power = 36, lift = 0.35, splat = 2.0, cooldown = 0.6 },
			bot = { use = "zap", range = 50 },
		}),
		R11A_Dodgeball = D({
			tool = "Dodgeball", uses = 2, cooldown = 0.6, action = "act_throw",
			ui = { action = "act_throw", rarity = "Common", verb = "bounces off one rival into another" },
			color = C(255, 77, 109), model = "Dodgeball / Smash ricochet",
			desc = "Throw it fast and straight. It bonks a rival, then bounces on to the next rival close by. 2 balls.",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11a_dodge", speed = 125, grav = 10, range = 90, radius = 2.8, power = 38, lift = 0.4, bounce = 25, power2 = 30, cooldown = 0.6 },
			bot = { use = "zap", range = 60 },
		}),
		R11A_PartyBomb = D({
			tool = "Party Bomb", uses = 1, cooldown = 1.0, action = "act_throw",
			ui = { action = "act_throw", rarity = "Epic", verb = "throw it, it blinks, then BOOM" },
			color = C(162, 89, 255), model = "Smash Bros Bob-omb (cartoon gift ball)",
			desc = "Throw the party ball. It lands, blinks and ticks with a red ring for 1.5 s, then POPS everyone in the ring away. Get out of the ring!",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11a_bomb", speed = 70, grav = 60, range = 60, fuse = 1.5, radius = 10, power = 50, edge = 0.7, lift = 0.6, cooldown = 1.0 },
			bot = { use = "zap", range = 40 },
		}),
		R11A_ToyCar = D({
			tool = "Toy Car", uses = 2, cooldown = 0.8, action = "act_place",
			ui = { action = "act_place", rarity = "Common", verb = "a toy car zooms and bumps someone" },
			color = C(61, 139, 255), model = "Mario Kart green shell (on the ground)",
			desc = "Set it down: a wind-up car zooms straight ahead and bumps the first rival it reaches. Jump over it! 2 cars.",
			anims = an("RvPlace"),
			lab = { mech = "r11a_car", speed = 30, dist = 45, height = 1.6, power = 40, lift = 0.45, cooldown = 0.8 },
			bot = { use = "zap", range = 40 },
		}),
		R11A_UppercutMitt = D({
			tool = "Uppercut Mitt", uses = 1, cooldown = 0.8, action = "act_use",
			ui = { action = "act_use", rarity = "Epic", verb = "punch them straight up in the air" },
			color = C(245, 183, 59), model = "Smash Bros up-smash",
			desc = "Click: a big uppercut sends whoever is in front of you straight UP. They land near where they were... unless their % is high. A miss keeps it.",
			anims = an("RvHammerSlamB"),
			lab = { mech = "r11a_upper", reach = 9, dot = 0.3, windup = 0.15, power = 30, lift = 1.3, cooldown = 0.8 },
			bot = { use = "melee", range = 8 },
		}),
		R11A_PartyHorn = D({
			tool = "Party Horn", uses = 3, cooldown = 0.5, action = "act_use",
			ui = { action = "act_use", rarity = "Common", verb = "boop someone far away" },
			color = C(255, 77, 109), model = "party blower toy",
			desc = "Click: the party horn unrolls 16 studs straight ahead and boops the first rival it touches. 3 boops.",
			anims = an("RvGunFire"),
			lab = { mech = "r11a_horn", length = 16, unroll = 0.15, half = 1.6, power = 34, lift = 0.3, cooldown = 0.5 },
			bot = { use = "zap", range = 15 },
		}),
		R11A_PepperShaker = D({
			tool = "Pepper Shaker", uses = 1, cooldown = 1.0, action = "act_use",
			ui = { action = "act_use", rarity = "Rare", verb = "make them sneeze themselves backwards" },
			color = C(150, 220, 255), model = "cartoon slapstick sneeze",
			desc = "Click: a pepper puff in front of you. Anyone in it sneezes 3 times, and each ACHOO pushes them away. 1 shake.",
			anims = an("RvGunFire"),
			lab = { mech = "r11a_pepper", ahead = 7, radius = 5.5, sneezes = 3, first = 0.5, gap = 0.5, power = 18, lift = 0.3, cooldown = 1.0 },
			bot = { use = "zap", range = 11 },
		}),
		R11A_TossMitts = D({
			tool = "Toss Mitts", uses = 1, cooldown = 0.8, action = "act_use",
			ui = { action = "act_use", rarity = "Epic", verb = "grab someone, then toss them" },
			color = C(162, 89, 255), model = "Smash Bros grab + throw",
			desc = "Click: grab the rival right in front of you. You hold them for a moment, then toss them the way you face. A miss keeps it.",
			anims = an("RvHammerSlamB"),
			lab = { mech = "r11a_toss", reach = 7, dot = 0.35, windup = 0.2, hold = 0.6, ahead = 3.2, power = 50, lift = 0.55, cooldown = 0.8 },
			bot = { use = "melee", range = 6 },
		}),
		R11A_Pin = D({
			tool = "Pin", uses = 2, cooldown = 0.6, action = "act_use",
			ui = { action = "act_use", rarity = "Rare", verb = "pops any shield, then pokes" },
			color = C(255, 77, 109), model = "Smash shield break",
			desc = "Click: POP! Breaks the item shield of whoever is in front of you (Mirror, Metal Box, Bubble Wrap, Pop-Up Fort), then a little poke. A miss keeps it.",
			anims = an("RvGunFire"),
			lab = { mech = "r11a_pin", reach = 10, dot = 0.3, windup = 0.08, power = 30, lift = 0.35, cooldown = 0.6 },
			bot = { use = "melee", range = 9 },
		}),
		R11A_TickleFeather = D({
			tool = "Tickle Feather", uses = 2, cooldown = 0.6, action = "act_use",
			ui = { action = "act_use", rarity = "Common", verb = "tickle them: no items or jumps 2 s" },
			color = C(162, 89, 255), model = "Slap Battles stun",
			desc = "Click: tickle whoever is in front of you. They giggle for 2 s: no items, no jumping, and a tiny push. A miss keeps it.",
			anims = an("RvSwordSlash2"),
			lab = { mech = "r11a_tickle", reach = 9, dot = 0.3, windup = 0.06, time = 2.0, power = 20, lift = 0.3, cooldown = 0.6 },
			bot = { use = "melee", range = 8 },
		}),
		R11A_BounceCap = D({
			tool = "Bounce Cap", uses = 1, cooldown = 1.0, action = "act_boost",
			ui = { action = "act_boost", rarity = "Rare", verb = "land on heads to bonk them down" },
			color = C(255, 77, 109), model = "Mario stomp",
			desc = "Click: for 8 s, jump on a rival's head to bounce up high and bonk them away. Watch out for anyone jumping at you!",
			anims = an("RvPlace"),
			lab = { mech = "r11a_cap", time = 8, power = 40, lift = 0.2, bounce = 62, again = 0.6, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		R11A_MegaBeachBall = D({
			tool = "Mega Beach Ball", uses = 1, cooldown = 1.0, action = "act_throw",
			ui = { action = "act_throw", rarity = "Legendary", verb = "a giant beach ball rolls over everyone" },
			color = C(245, 183, 59), model = "Fall Guys big balls",
			desc = "Click: a HUGE beach ball puffs up, then rolls slowly straight ahead for 3 s and bumps everyone it rolls over. Huge and slow: step aside!",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11a_ball", inflate = 0.6, size = 14, speed = 24, time = 3, power = 46, lift = 0.6, cooldown = 1.0 },
			bot = { use = "zap", range = 60 },
		}),
	}
	local ORDER = { "R11A_FoamBat", "R11A_CreamPie", "R11A_Dodgeball", "R11A_PartyHorn", "R11A_ToyCar", "R11A_PartyBomb", "R11A_UppercutMitt",
		"R11A_HomingBee", "R11A_LeafBlower", "R11A_Magnet", "R11A_PepperShaker", "R11A_TossMitts", "R11A_Pin", "R11A_TickleFeather",
		"R11A_BounceCap", "R11A_MegaBeachBall" }
	Defs.Rehaul11AOrder = ORDER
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
