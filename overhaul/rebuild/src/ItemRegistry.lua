--!strict
-- ItemRegistry (ModuleScript, ReplicatedStorage/ItemSystem/ItemRegistry)
-- Verified-by-construction registry for the 140-item catalog.
--
-- The audit (inventory/itemdefs_audit.json, Sat Dec 12 ~05:10 ET) parsed all 17
-- def files statically: ItemDefs.lua + 16 ExtraDefs_* modules. Finding: NO item-id
-- collisions. Each ExtraDefs_* module is function(Defs) that adds its own ids; the
-- only keys defined in several files (anims, bot, lab, sounds, ui) are nested field
-- names inside item defs, not item ids, so require order cannot silently override
-- an item. ItemDefs' own hook already requires every ExtraDefs_* child of ItemSystem,
-- so the merged table this module re-exports is by construction the live catalog -
-- no data was copied, so no drift.
--
-- The consolidation win: 16 patch files stay readable history but gain ONE access
-- point. Counting, rarity lists and HUD icon lookups go through here instead of
-- walking ItemSystem children ad hoc (today: 7 PillarItems*Server files + PillarExtras
-- each reach into Defs directly).

local ItemDefs = require(script.Parent.ItemDefs)
local ItemRegistry = {}

-- freeze the merged catalog: reads only, no writes past require time
local frozen = table.freeze and table.freeze(ItemDefs) or ItemDefs
ItemRegistry.Defs = frozen
ItemRegistry.Count = (function()
	local n = 0
	for _ in pairs(frozen) do n += 1 end
	return n
end)() -- 140 expected per the static audit

local byRarity = {}
for id, def in pairs(frozen) do
	local r = def.ui and def.ui.rarity or "Unknown"
	byRarity[r] = byRarity[r] or {}
	table.insert(byRarity[r], id)
end
ItemRegistry.ByRarity = byRarity

function ItemRegistry.get(id)
	return frozen[id]
end

function ItemRegistry.idsAt(rarity)
	return byRarity[rarity] or {}
end

function ItemRegistry.enabled(id)
	-- EnabledItems.lua is the on/off gate; registry defers to it
	local ok, enabled = pcall(function()
		return require(script.Parent.EnabledItems)[id] ~= false
	end)
	return ok and enabled ~= false
end

return ItemRegistry
