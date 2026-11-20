-- ExtraDefs_Nov11C (assistant, Nov 11 2026, ITEM REHAUL helper C: traps, defence, utility + moments). the owner, 12:03 AM Nov 11: "a full item
-- rehaul ... 40+ ADDITIONAL items ... each item needs a clear purpose a kid can understand in about 5 seconds, readable counterplay,
-- proper mobile/controller input, and good SFX, VFX, animations, hit feedback". These 13 sit on top of the 25 live items.
-- Every knock goes through _G.SOPItemsNov9.hit (ItemHandler.pushItem -> the damage % helper). Nothing pushes harder than 44 here
-- (Boxing Glove 58 is the ceiling); emulator 0% travel from the middle of a start pillar <= ~12 studs (rule: <= 17).
-- Placed things (Marbles, Sprinkler, Safety Fence, Honey, Bumper, Rolling Log, star spots) ride the pillar they sit on (moving /
-- sinking pillars). Moments (Star Shower, Big Gust, Snow Globe, Shuffle) show a big warning first, one moment at a time.
-- Loaded by ItemDefs' ExtraDefs hook. Server: SSS.PillarItems11CServer. Client: SPS.PillarItems11CClient. Shared rules: RS.R11CShared.
-- Tools in ServerStorage.Items (build_C.luau), built from parts + built-in shapes (zero uploads).
return function(Defs)
	local C = Color3.fromRGB
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function an(sw) return { idle = H.idle, equip = H.equip, swing = { sw } } end
	local function d(t) t.rehaul11 = true t.group = "C" return t end
	local ITEMS = {
		R11C_Marbles = d({
			tool = "Marbles", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "spill marbles, people slip on them" },
			color = C(61, 139, 255), model = "Mario Kart banana (a patch)",
			desc = "Spill a patch of shiny marbles in front of you for 12 s. Rivals who run onto it slip and skid. Never you. 1 bag.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_marbles", ahead = 7, half = 5, life = 12, power = 26, lift = 0.15, again = 2.5, trip = 0.7, cooldown = 0.8 },
			bot = { use = "pulse", range = 12 },
		}),
		R11C_RollingLog = d({
			tool = "Rolling Log", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "a log rolls across a pillar, jump it" },
			color = C(245, 183, 59), model = "Fall Guys rolling log",
			desc = "Aim at a pillar and click: a shadow shows the way, then a big log rolls across the top once. Jump it or get swept! 1 log.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_log", range = 220, warn = 0.8, time = 4, dia = 3, power = 44, lift = 0.7, cooldown = 1.0 },
			bot = { use = "zap", range = 160 },
		}),
		R11C_Sprinkler = d({
			tool = "Sprinkler", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "place a spinning water sprinkler" },
			color = C(54, 214, 231), model = "Fall Guys sweeper",
			desc = "Set a sprinkler down: for 8 s its water jet sweeps around it and bumps anyone it touches. Jump the jet! Never you. 1 sprinkler.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_sprinkler", ahead = 4, life = 8, radius = 10, period = 2.2, power = 24, lift = 0.35, again = 0.9, cooldown = 0.8 },
			bot = { use = "pulse", range = 12 },
		}),
		R11C_SafetyFence = d({
			tool = "Safety Fence", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "a fence that stops you falling off" },
			color = C(255, 255, 255), model = "Mario Party / a playground fence (defence)",
			desc = "Puts a low fence on the edge of your pillar you face for 8 s. Nobody slides off that edge. Big high hits can still fly over it.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_fence", life = 8, len = 14, height = 3.2, cooldown = 0.8 },
			bot = { use = "defend", range = 12 },
		}),
		R11C_BubbleWrap = d({
			tool = "Bubble Wrap", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_shield", ui = { action = "act_shield", rarity = "Common", verb = "blocks the next 2 hits" },
			color = C(150, 220, 255), model = "Mario Kart held banana / Smash shield",
			desc = "Wrap yourself up: the next 2 hits on you just pop a bubble (no push, no %). Lasts up to 12 s. 1 wrap.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_wrap", hits = 2, time = 12, cooldown = 0.8 },
			bot = { use = "defend", range = 12 },
		}),
		R11C_GrabBag = d({
			tool = "Grab Bag", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "steal a random item from someone" },
			color = C(162, 89, 255), model = "Mario Kart Boo",
			desc = "Aim at a rival with items in their bag and click: you steal one at random (not the one in their hand). A miss keeps it.",
			anims = an("RvGunFire"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_grab", range = 110, cooldown = 0.8 },
			bot = { use = "zap", range = 90 },
		}),
		R11C_MysteryBox = d({
			tool = "Mystery Box", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_use", ui = { action = "act_use", rarity = "Common", verb = "open it for 2 random items" },
			color = C(245, 183, 59), model = "Mario Kart item box",
			desc = "Click to open it: POP! You get 2 random items (only as many as fit in your 6 slots).",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_box", give = 2, cooldown = 0.8 },
			bot = { use = "self" },
		}),
		R11C_StarShower = d({
			tool = "Star Shower", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Legendary", verb = "stars rain down on every pillar" },
			color = C(245, 183, 59), model = "Smash Bros / Mario Party star rain",
			desc = "A big warning, then for 5 s stars fall on every pillar. Each one shows a shadow first: step out of it! Never hits you.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_stars", warn = 1.6, time = 5, shadow = 1.0, radius = 5, power = 34, lift = 0.6, every = 0.7, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		R11C_BigGust = d({
			tool = "Big Gust", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Legendary", verb = "a big wind blows everyone one way" },
			color = C(150, 220, 255), model = "Fall Guys wind",
			desc = "A big arrow shows the way, then for 3 s a wind blows everyone else that way (more at high %). Walk against it to hold on!",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_gust", warn = 1.4, time = 3, speed = 4.5, maxSpeed = 11, edge = 3, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		R11C_HoneyPot = d({
			tool = "Honey Pot", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "sticky honey slows people down" },
			color = C(245, 183, 59), model = "Mario Kart oil slick / Mario Party",
			desc = "Throw the pot: it leaves a big honey puddle for 10 s. Rivals in it are slow and can't jump. Never you. 1 pot.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_honey", speed = 80, grav = 40, range = 95, radius = 7, life = 10, slow = 0.4, cooldown = 0.8 },
			bot = { use = "zap", range = 80 },
		}),
		R11C_Bumper = d({
			tool = "Bumper", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Epic", verb = "a bouncy bumper that boings people" },
			color = C(255, 77, 109), model = "Smash Bros Bumper item",
			desc = "Set a pinball bumper down for 10 s: anyone else who touches it gets BOINGED away. 1 bumper.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_bumper", ahead = 5, life = 10, reach = 3.4, power = 44, lift = 0.5, again = 0.8, cooldown = 0.8 },
			bot = { use = "pulse", range = 12 },
		}),
		R11C_SnowGlobe = d({
			tool = "Snow Globe", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Legendary", verb = "every pillar turns icy for 5 s" },
			color = C(150, 220, 255), model = "Mario Party ice",
			desc = "A big warning, then for 5 s every pillar is slippery ice for everyone but you, and hits there push a bit more (x1.2).",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_ice", warn = 1.4, time = 5, mult = 1.2, grip = 0.06, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		R11C_Shuffle = d({
			tool = "Shuffle", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Legendary", verb = "everyone swaps places at random" },
			color = C(162, 89, 255), model = "Mario Party shuffle",
			desc = "3-2-1 over everyone's head, then every fighter on a pillar (you too) swaps to another fighter's spot.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_shuffle", count = 3, cooldown = 1.0 },
			bot = { use = "self" },
		}),
	}
	local ORDER = { "R11C_BubbleWrap", "R11C_MysteryBox", "R11C_GrabBag", "R11C_Marbles", "R11C_HoneyPot", "R11C_Bumper", "R11C_Sprinkler",
		"R11C_SafetyFence", "R11C_RollingLog", "R11C_StarShower", "R11C_BigGust", "R11C_SnowGlobe", "R11C_Shuffle" }
	Defs.Rehaul11COrder = ORDER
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
