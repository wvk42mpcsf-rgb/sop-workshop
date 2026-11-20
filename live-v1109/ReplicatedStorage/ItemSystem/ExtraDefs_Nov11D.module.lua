-- ExtraDefs_Nov11D (assistant, Nov 11 2026, ITEM REHAUL helper D: 3 extra items with mechanics no other item has). the owner, 12:03 AM Nov 11:
-- "add 40+ ADDITIONAL items, not 40 total and not the same mechanic renamed 10 times ... Each item needs a clear purpose a kid can
-- understand in about 5 seconds, readable counterplay". Server: SSS.PillarItems11DServer. Client: SPS.PillarItems11DClient.
--   Fishing Net   lob a slow net; whoever it lands on can't walk or jump 1.2 s (no push, no %)   (Smash Villager net / Fall Guys slime)
--   Copycat Mask  8 s: copy the next item a rival near you uses (one use of it)                     (Smash Kirby copy / MK item steal)
--   Decoy Duck    a big rubber duck of you: bots and bees go after it; bump it = it bonks you      (Mario Kart fake item box / Fortnite decoy)
-- (Hot Potato was CUT: the Hot Potato blessing's Bomb Pass already is that exact mechanic, with the same name.)
-- Tools in ServerStorage.Items (build_D.luau, parts only: zero uploads), tagged Rehaul11 = true, R11Group = "D", R11Id = <id>.
return function(Defs)
	local C = Color3.fromRGB
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function an(sw) return { idle = H.idle, equip = H.equip, swing = { sw } } end
	local function D(t) t.rehaul11 = true t.group = "D" t.kind = "lab" t.v2 = true t.sounds = t.sounds or { equip = "Equip" } return t end
	local ITEMS = {
		R11D_FishingNet = D({
			tool = "Fishing Net", uses = 2, cooldown = 1.0, action = "act_throw",
			ui = { action = "act_throw", rarity = "Rare", verb = "throw a net, they get stuck" },
			color = C(61, 139, 255), model = "Smash Bros Villager net / Fall Guys slime",
			desc = "Lob a slow net (you see where it lands). Whoever it lands on can't walk or jump for a moment. It doesn't push. Sidestep it! 2 nets.",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11d_net", speed = 40, grav = 36, range = 85, radius = 5.5, hold = 1.2, immune = 1.5, catchR = 2.6, cooldown = 1.0 },
			bot = { use = "zap", range = 75 },
		}),
		R11D_CopycatMask = D({
			tool = "Copycat Mask", uses = 1, cooldown = 1.0, action = "act_boost",
			ui = { action = "act_boost", rarity = "Epic", verb = "copy the next item someone uses" },
			color = C(245, 183, 59), model = "Smash Bros Kirby copy ability",
			desc = "Put it on: for 8 s, the next item a rival near you uses, you get one of it too! Big rare items can't be copied. Nothing copied = you keep the mask.",
			anims = an("RvPlace"),
			lab = { mech = "r11d_mask", time = 8, range = 40, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		R11D_DecoyDuck = D({
			tool = "Decoy Duck", uses = 1, cooldown = 1.0, action = "act_place",
			ui = { action = "act_place", rarity = "Common", verb = "drop a duck that tricks bots" },
			color = C(245, 183, 59), model = "Mario Kart fake item box / Fortnite decoy",
			desc = "Drop a giant rubber duck in your colours for 5 s. Bots and Homing Bees go after the duck instead of you. Anyone who bumps into it gets bonked back!",
			anims = an("RvPlace"),
			lab = { mech = "r11d_duck", time = 5, ahead = 4, size = 5, bumpR = 4.2, power = 24, lift = 0.35, cooldown = 1.0 },
			bot = { use = "decoy" },
		}),
	}
	local ORDER = { "R11D_FishingNet", "R11D_CopycatMask", "R11D_DecoyDuck" }
	Defs.Rehaul11DOrder = ORDER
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
