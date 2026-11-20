-- ExtraDefs_Nov12 (assistant, Nov 12 2026 overnight, SOP Test, helper NEW-D). Two NEW player choices (the owner's brief: "Fortnite battle rockets
-- ... Minecraft Ender Pearl ... prefer a useful new player choice over five items that do the same thing in different colors"):
--   Warp Pearl  = the throw-and-blink recovery item (the only item that saves you AFTER you get knocked off)
--   Rocket Ride = ride a steerable firework and ram a rival off (the only item you ride AT someone)
--   Fishing Rod = cast into the flood water and reel up a random round item (the only item that MAKES an item; no roll odds touched)
-- Loaded by ItemDefs' ExtraDefs hook (every ItemSystem ModuleScript named ExtraDefs_*). Server: SSS.PillarItemsNov12Server.
-- Client: SPS.PillarItemsNov12Client. Tools in ServerStorage.Items (attribute NewItemsNov12). SWITCH: ReplicatedStorage.NewItemsNov12.
-- Every knock goes through _G.SOPItemsNov9.hit (ItemHandler.pushItem): ram 46 (Boxing Glove 58 is the ceiling), arrival pop 22.
return function(Defs)
	local C = Color3.fromRGB
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function d(t) t.nov12 = true t.group = "N12" return t end
	local ITEMS = {
		N12_WarpPearl = d({
			tool = "Warp Pearl", kind = "lab", v2 = true, uses = 2, cooldown = 0.9,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "throw it, blink to where it lands" },
			color = C(140, 110, 255), model = "Minecraft Ender Pearl (original toy pearl)",
			desc = "Throw it in an arc: you blink to the pillar top it lands on and bump anyone right there. Works while you fall, so it can save you! Misses into the water do nothing. 2 pearls.",
			anims = { idle = H.idle, equip = H.equip, swing = { "RvThrowRelease" } }, sounds = { equip = "Equip" },
			lab = { mech = "n12_pearl", speed = 110, grav = 55, range = 110, pop = 5.5, power = 22, lift = 0.35, snap = 4, cooldown = 0.9 },
			bot = { use = "zap", range = 80 },
		}),
		N12_RocketRide = d({
			tool = "Rocket Ride", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Epic", verb = "ride a firework and ram someone off" },
			color = C(255, 77, 109), model = "Fortnite battle rocket ride (original cartoon firework)",
			desc = "Hop on a firework and steer it with move for 2.6 s. Ram a rival for a BIG knock! Jump to hop off. Don't run out of fuel over the water. 1 rocket.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N11BoardHop" } }, sounds = { equip = "Equip" },
			lab = { mech = "n12_ride", time = 2.6, speed = 30, turn = 120, rise = 2.5, sink = 5, reach = 4.2, power = 46, lift = 0.6, glide = 0.8, cooldown = 1.0 },
			bot = { use = "zap", range = 55 },
		}),
		N12_FishingRod = d({
			tool = "Fishing Rod", kind = "lab", v2 = true, uses = 1, cooldown = 0.6,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "cast into the water and reel up an item" },
			color = C(63, 169, 245), model = "toy fishing rod (cork grip, gold reel, red and white bobber)",
			desc = "Stand at the edge and cast into the water. Wait for the bite and you reel up a random item! Get bumped or walk away and the line snaps. 1 cast.",
			anims = { idle = H.idle, equip = H.equip, swing = { "RvThrowRelease" } }, sounds = { equip = "Equip" },
			lab = { mech = "n12_fish", out = 19, up = 22, grav = 60, biteMin = 1.1, biteMax = 1.9, leash = 6, cooldown = 0.6 },
		}),
	}
	local ORDER = { "N12_WarpPearl", "N12_RocketRide", "N12_FishingRod" }
	Defs.Nov12Order = ORDER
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
