-- ExtraDefs_Nov11B (assistant, Nov 11 2026, ITEM REHAUL NOV 11, GROUP B: MOVEMENT + RECOVERY). the owner, Nov 11 12:03 AM: "Rework the current items so
-- they're actually fun, useful and fit knocking people off pillars. Then add 40+ ADDITIONAL items ... Each item needs a clear purpose a kid can
-- understand in about 5 seconds, readable counterplay, proper mobile/controller input". Group B fills batch-1's gap: getting around and SAVING
-- YOURSELF when you are knocked off (never a water save, never an extra life). Server: SSS.PillarItems11BServer. Client: SPS.PillarItems11BClient.
-- Tools in ServerStorage.Items, built from parts / built-in shapes already in the place (zero uploads). Loaded by ItemDefs' ExtraDefs hook.
-- Self-movement is never a hit and adds no % to you. The three bumps (Belly Slide 38, Twirl Top 30, Giant Mode 34) go through the damage % helper.
return function(Defs)
	local C = Color3.fromRGB
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function an(sw) return { idle = H.idle, equip = H.equip, swing = { sw } } end
	local ITEMS = {
		R11B_RocketSneakers = {
			tool = "Rocket Sneakers", kind = "lab", v2 = true, uses = 3, cooldown = 0.7,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "zoom forward, even in the air" },
			color = C(255, 77, 109), model = "Mario Kart mushroom / Smash side-B",
			desc = "Click: zoom forward a short way, where you aim. Works once in the air per jump, so it can save you. 3 zooms.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_dash", dist = 20, time = 0.32, hop = 16, cooldown = 0.7 },
			bot = { use = "jet" },
		},
		R11B_FlappyWings = {
			tool = "Flappy Wings", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Rare", verb = "press jump in the air to flap" },
			color = C(255, 255, 255), model = "Kirby / Pit multi-jump",
			desc = "Click to put the wings on for 10 s. Then press JUMP in the air to flap up. 3 flaps.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_wings", time = 10, flaps = 3, flapVy = 40, cooldown = 1.0 },
			bot = { use = "jet" },
		},
		R11B_BungeeBelt = {
			tool = "Bungee Belt", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Epic", verb = "fall off and it yanks you back" },
			color = C(245, 183, 59), model = "Smash Bros tether recovery",
			desc = "Click to clip it on for 15 s. If you get knocked off your pillar, a bungee cord yanks you back on. Once.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_bungee", arm = 15, drop = 10, flyT = 0.85, flyH = 7, cooldown = 1.0 },
			bot = { use = "self" },
		},
		R11B_Umbrella = {
			tool = "Umbrella", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "float down slowly and steer back" },
			color = C(255, 77, 109), model = "Peach's parasol (Smash Bros)",
			desc = "Click to open it for 5 s: you fall slowly and can steer back to a pillar. A hit closes it.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_umbrella", time = 5, fall = 6, cooldown = 1.0 },
			bot = { use = "jet" },
		},
		R11B_PopPlatform = {
			tool = "Pop Platform", kind = "lab", v2 = true, uses = 2, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "pop a cloud under your feet" },
			color = C(150, 220, 255), model = "Smash Bros / Mario Maker cloud",
			desc = "Falling? Click: a cloud pops under your feet for 3 s. Jump back to a pillar! Not over the water. 2 clouds.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_cloud", life = 3, size = 7, minAbove = 3, cooldown = 0.8 },
			bot = { use = "jet" },
		},
		R11B_BellySlide = {
			tool = "Belly Slide", kind = "lab", v2 = true, uses = 2, cooldown = 0.8,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "belly-dive forward and bump a rival" },
			color = C(54, 214, 231), model = "Fall Guys dive",
			desc = "Click: dive on your belly and slide forward. The first rival you hit gets bumped. Stops before the edge. 2 slides.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_slide", dist = 18, time = 0.55, radius = 3.6, power = 38, lift = 0.45, cooldown = 0.8 },
			bot = { use = "rocket", range = 16 },
		},
		R11B_TwirlTop = {
			tool = "Twirl Top", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Rare", verb = "spin up like a top, bump around" },
			color = C(162, 89, 255), model = "Smash Bros Mario down-B / Luigi Cyclone",
			desc = "Click: spin like a top for 1 s. You rise a little (a save!) and bump anyone close. 1 twirl.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_twirl", time = 1.2, rise = 11, radius = 6.5, power = 30, lift = 0.55, cooldown = 1.0 },
			bot = { use = "jet" },
		},
		R11B_TetherRope = {
			tool = "Tether Rope", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "tie yourself to your pillar" },
			color = C(245, 183, 59), model = "Fall Guys / grapple tether",
			desc = "Click: a rope ties you to where you stand for 6 s. Knocks can't take you past the rope, and it pulls you back up.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_tether", time = 6, len = 12, winch = 26, cooldown = 1.0 },
			bot = { use = "defend", range = 10 },
		},
		R11B_GiantMode = {
			tool = "Giant Mode", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Legendary", verb = "grow giant and bump tiny people" },
			color = C(245, 183, 59), model = "Mario Kart Mega Mushroom",
			desc = "Click: grow giant for 6 s. Hits move you half as far, and anyone you walk into gets bumped. 1 use.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_giant", time = 6, scale = 1.6, resist = 0.5, radius = 5.5, power = 34, lift = 0.5, again = 0.8, cooldown = 1.0 },
			bot = { use = "self" },
		},
		R11B_GhostCape = {
			tool = "Ghost Cape", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Epic", verb = "turn see-through, hits pass through" },
			color = C(243, 246, 251), model = "Smash Bros air dodge",
			desc = "Click: you turn see-through for 1.5 s. Hits go right through you, but you can't use items either. Time it!",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_ghost", time = 1.5, cooldown = 1.0 },
			bot = { use = "defend", range = 9 },
		},
	}
	local ORDER = { "R11B_RocketSneakers", "R11B_FlappyWings", "R11B_BungeeBelt", "R11B_Umbrella", "R11B_PopPlatform", "R11B_BellySlide",
		"R11B_TwirlTop", "R11B_TetherRope", "R11B_GiantMode", "R11B_GhostCape" }
	Defs.Rehaul11BOrder = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			e.rehaul11 = true
			e.group = "B"
			if id ~= "R11B_BellySlide" and id ~= "R11B_GiantMode" and id ~= "R11B_TwirlTop" then e.movement = true end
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
