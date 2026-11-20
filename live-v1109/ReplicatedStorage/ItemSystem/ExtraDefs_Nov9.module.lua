-- ExtraDefs_Nov9 (assistant, Nov 9 2026 overnight; owner Nov 8 11:00 PM: "make actually good visually items ... the vfx needs to
-- all be insanely good ... the 3d model of the item has to be good"). THE NOV 9 ITEM SET, made for pillars (Hive PILLARS is
-- the reference: half crossing items, half knock items, each one does ONE obvious huge thing). Loaded by ItemDefs' ExtraDefs
-- hook. Server: SSS.PillarItemsNov9Server (LabItemsServer HANDLERS). Client: SPS.PillarItemsNov9Client. Tools in
-- ServerStorage.Items are built from parts (no uploads). Every knock goes through the game's own push (no HP damage).
-- ROLLBACK: move these Tools out of ServerStorage.Items (and the shelved items back from ServerStorage.ShelvedItems_Nov9).
local __rh = (function() local v = game:GetService("ReplicatedStorage"):FindFirstChild("ItemRehaulNov11") return v ~= nil and v.Value == true end)()
return function(Defs)
	local C = Color3.fromRGB
	local function d(t) return t end
	local ITEMS = {
		ShockwaveOrb = d({
			tool = "Shockwave Orb", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_slam", ui = { action = "act_slam", rarity = "Epic", verb = "blast everyone near you flying, you too" },
			color = C(54, 214, 231),
			desc = __rh and "Smash it down: a shockwave blasts everyone near you up and away (adds lots of %), and launches YOU to the pillar you face. Attack and escape in one. 1 orb." or "Smash it down: a shockwave blasts everyone near you up and off, and launches YOU to the pillar you face. Attack and escape in one. 1 orb.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvHammerSlamB" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_shock", radius = 20, power = 98, lift = 0.62, selfRange = 190, cooldown = 1.0 },
			bot = { use = "pulse", range = 15 },
		}),
		BridgeRoll = d({
			tool = "Bridge Roll", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "roll a bridge to the pillar you face" },
			color = C(176, 120, 72),
			desc = "Face another pillar and click: a plank bridge rolls out from your pillar to it. It lasts 9 seconds, then crumbles. Anyone can use it, so be quick. 1 bridge.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_bridge", range = 210, life = 9, width = 7, cooldown = 1.0 },
			bot = { use = "zap", range = 200 },
		}),
		BouncePad = d({
			tool = "Bounce Pad", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "step on it to fly to the next pillar" },
			color = C(255, 77, 109),
			desc = "Drop a spring pad in front of you, pointing where you look. Anyone who steps on it is flung to the pillar it points at. Lasts 10 s. 1 pad.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_pad", life = 10, range = 210, cooldown = 1.0 },
			bot = { use = "zap", range = 200 },
		}),
		BoxingGlove = d({
			tool = "Boxing Glove", kind = "lab", v2 = true, uses = 2, cooldown = 0.9,
			action = "act_use", ui = { action = "act_use", rarity = "Epic", verb = __rh and "a big punch that adds lots of %" or "punch whoever's in front clean off" },
			color = C(230, 40, 60),
			desc = __rh and "Click: a spring glove punches whoever is in front of you. A big hit that adds lots of %, so they fly further next time. A miss costs nothing. 2 punches." or "Click: a spring glove shoots out and punches whoever's in front of you clean off the pillar. A miss costs nothing. 2 punches.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_glove", reach = 14, dot = 0.5, power = 118, lift = 0.5, cooldown = 0.9 },
			bot = { use = "melee", range = 11 },
		}),
		BubbleTrap = d({
			tool = "Bubble Trap", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "trap a rival in a bubble that floats off" },
			color = C(150, 220, 255),
			desc = "Throw it: the bubble traps the first rival it touches and floats them out over the water for 3.5 s. Then it pops. A hit pops it early. 1 bubble.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_bubble", speed = 78, range = 95, radius = 4.6, grav = 12, hold = 3.6, rise = 7, drift = 36, cooldown = 1.0 },
			bot = { use = "zap", range = 55 },
		}),
		SoapBar = d({
			tool = "Soap Bar", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "turn a whole pillar slippery for 6 s" },
			color = C(255, 170, 210),
			desc = "Throw it at a pillar: the whole top turns soapy for 6 seconds. Everyone on it slides around, and every knock there hits 1.6x harder. 1 bar.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_soap", range = 130, life = 6, cooldown = 1.0 },
			bot = { use = "zap", range = 110 },
		}),
		ReelRod = d({
			tool = "Reel Rod", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = __rh and "hook a rival and yank them toward you" or "hook a rival and yank them off" },
			color = C(61, 139, 255),
			desc = __rh and "Aim at a rival and click: the hook grabs them and YANKS them toward you, out over the gap. At high % they fall in. A miss costs nothing. 1 cast." or "Aim at a rival and click: the hook grabs them and YANKS them off their pillar toward you, out into the gap. A miss costs nothing. 1 cast.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_reel", range = 85, hookTime = 0.22, near = 30, nearPower = 105, cooldown = 1.0 },
			bot = { use = "zap", range = 65 },
		}),
		PopUpFort = d({
			tool = "Pop-Up Fort", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "pop up walls that block every hit 5 s" },
			color = C(245, 183, 59),
			desc = __rh and "Click: walls burst up around you and shove everyone out. For 5 seconds you can't be knocked while you stay inside. Throws and swaps can't get through the walls. 1 fort." or "Click: walls burst up around you, shoving everyone out. For 5 seconds you can't be knocked while you stay inside. 1 fort.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_fort", radius = 7.5, height = 7, life = 5, shove = 72, cooldown = 1.0 },
			bot = { use = "defend", range = 10 },
		}),
		GrapplePlunger = d({
			tool = "Grapple Plunger", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_grapple", ui = { action = "act_grapple", rarity = "Rare", verb = "fire at a pillar and zip over to it" },
			color = C(230, 40, 60),
			desc = "Aim at another pillar and click: the plunger sticks and you ZIP over to its top. 2 zips.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_grapple", range = 190, cooldown = 1.0 },
			bot = { use = "zap", range = 190 },
		}),
		Pufferfish = d({
			tool = "Pufferfish", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Epic", verb = "throw it: it puffs up and blasts everyone away" },
			color = C(255, 196, 64),
			desc = "Throw it: where it lands the pufferfish PUFFS up and blasts everyone near it flying. 1 fish.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_puffer", speed = 85, grav = 70, maxT = 2.2, radius = 13, power = 100, lift = 0.6, cooldown = 1.0 },
			bot = { use = "zap", range = 70 },
		}),
		PartyBalloon = d({
			tool = "Party Balloon", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Rare", verb = "float safely onto the nearest pillar" },
			color = C(162, 89, 255),
			desc = "Click: a bunch of balloons lifts you and floats you onto the pillar you face (or the nearest one). Use it while falling to get back. A hit pops it. 1 float.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_balloon", range = 200, time = 2.6, cooldown = 1.0 },
			bot = { use = "jet" },
		}),
		WhaleCall = d({
			tool = "Whale Call", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Legendary", verb = "a whale launches everyone off a pillar" },
			color = C(61, 139, 255),
			desc = "Aim at another pillar and blow the shell: a GIANT whale bursts out of the water beside it and launches everyone on it sky-high. 1 call.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_whale", range = 230, warn = 1.1, power = 85, lift = 1.35, cooldown = 1.0 },
			bot = { use = "zap", range = 200 },
		}),
	}
	local ORDER = { "ShockwaveOrb", "BridgeRoll", "BouncePad", "BoxingGlove", "BubbleTrap", "SoapBar", "ReelRod", "PopUpFort",
		"GrapplePlunger", "Pufferfish", "PartyBalloon", "WhaleCall" }
	Defs.Nov9Order = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			e.nov9 = true
			if id == "BridgeRoll" or id == "BouncePad" or id == "GrapplePlunger" or id == "PartyBalloon" then e.movement = true end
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
