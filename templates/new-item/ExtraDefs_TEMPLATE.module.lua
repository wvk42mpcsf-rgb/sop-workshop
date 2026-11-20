-- ExtraDefs_Nov13 (TEMPLATE): a ModuleScript in ReplicatedStorage.ItemSystem named ExtraDefs_<Something>.
-- ItemDefs auto-loads every ExtraDefs_* module next to it and calls the returned function with the Defs table.
-- Exact same shape as ExtraDefs_Nov12 (live-v1109/ReplicatedStorage/ItemSystem/ExtraDefs_Nov12.module.lua).
return function(Defs)
	local C = Color3.fromRGB
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function d(t) t.nov13 = true t.group = "N13" return t end
	local ITEMS = {
		MyItem_Nov13 = d({
			tool = "My Item",                -- Tool name in ServerStorage.Items (Tool attribute ItemId = "MyItem_Nov13")
			kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "short verb for the button" },
			color = C(255, 196, 60),
			desc = "One kid-readable sentence: what it does. 1 use.",
			anims = { idle = H.idle, equip = H.equip, swing = { "RvThrowRelease" } }, sounds = { equip = "Equip" },
			lab = { mech = "n13_myitem", radius = 14, power = 50, lift = 0.45, cooldown = 1.0 }, -- mech = server handler name
			bot = { use = "pulse", range = 14 },  -- how bots use it (see other defs for "zap" etc.)
		}),
	}
	local ORDER = { "MyItem_Nov13" }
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
			if Defs.ShortDesc then local v = e.ui.verb Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2)) end
		end
	end
end
