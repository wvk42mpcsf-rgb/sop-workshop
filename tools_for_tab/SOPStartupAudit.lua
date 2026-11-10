-- SOPStartupAudit (ServerScriptService, Script) - drop-in startup self-check. FOR TAB.
-- Read-only: it prints and warns, and changes nothing. Safe to leave in while testing; delete or
-- Disabled = true for release if the warnings get noisy.
--
-- What it catches, using the game's own live tables (all three happened in v1004):
--   1. A lab def whose mech has NO registered handler in _G.SOPLabItems.HANDLERS
--      (v1004: GullCall / "cgull" - the handler function existed but was never assigned).
--   2. A def whose Tool is missing from ServerStorage.Items, and a Tool in Items with no def
--      (v1004: 82 Tools sat in ShelvedItems_Nov9 while every giver reads only ServerStorage.Items).
--   3. Registered handlers no def uses (dead code, e.g. v1004's "cyclone").
-- It does NOT catch a handler that exists but misbehaves - only missing wiring.
--
-- Install: paste as a Script in ServerScriptService. Check the Output window after Play Solo / server start.

local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local WAIT_FOR_LAB = 30 -- seconds to wait for LabItemsServer to publish _G.SOPLabItems
local SETTLE = 3 -- extra seconds for Combat/Movement/R4/Extras/Nov9 servers to plug their handlers in

local function report()
	local ItemSystem = RS:FindFirstChild("ItemSystem")
	if not ItemSystem then warn("[SOPAudit] ReplicatedStorage.ItemSystem missing - audit skipped") return end
	local okD, Defs = pcall(require, ItemSystem:FindFirstChild("ItemDefs"))
	if not okD or type(Defs) ~= "table" or type(Defs.Items) ~= "table" then
		warn("[SOPAudit] ItemDefs did not load - audit skipped")
		return
	end
	-- the ExtraDefs hook inside ItemDefs merges every ExtraDefs_* module into Defs.Items on require

	local Lab
	local t0 = os.clock()
	while os.clock() - t0 < WAIT_FOR_LAB do
		Lab = _G.SOPLabItems
		if Lab and Lab.HANDLERS then break end
		task.wait(0.2)
	end
	if not (Lab and Lab.HANDLERS) then
		warn("[SOPAudit] _G.SOPLabItems.HANDLERS never appeared - LabItemsServer not running? lab items would be inert")
		return
	end
	task.wait(SETTLE)

	-- 1. defs -> handlers
	local missing, mechSeen = {}, {}
	local total, mechTotal = 0, 0
	for id, def in pairs(Defs.Items) do
		total += 1
		if def.lab and type(def.lab) == "table" and type(def.lab.mech) == "string" then
			mechTotal += 1
			mechSeen[def.lab.mech] = id
			if Lab.HANDLERS[def.lab.mech] == nil then
				table.insert(missing, id .. " (mech \"" .. def.lab.mech .. "\")")
			end
		end
	end
	if #missing > 0 then
		warn("[SOPAudit] " .. #missing .. " def(s) have NO registered handler - clicking them does nothing: " .. table.concat(missing, ", "))
	else
		print(("[SOPAudit] handlers OK: all %d mech keys across %d defs are registered"):format(mechTotal, total))
	end

	-- orphan handlers (registered, no def points at them): dead code, informational only
	local orphans = {}
	for key in pairs(Lab.HANDLERS) do
		if mechSeen[key] == nil then table.insert(orphans, key) end
	end
	if #orphans > 0 then
		table.sort(orphans)
		print("[SOPAudit] " .. #orphans .. " registered handler(s) with no def (dead code, harmless): " .. table.concat(orphans, ", "))
	end

	-- 2. defs <-> the live round pool (ServerStorage.Items: the only folder RoundSystem,
	--    ItemPace5s, CenterLootSpawner, BotManager, ItemsV2Server and Necromancer hand out from)
	local pool, poolN = {}, 0
	local folder = SS:FindFirstChild("Items")
	if folder then
		for _, inst in folder:GetChildren() do
			if inst:IsA("Tool") then pool[inst.Name] = true poolN += 1 end
		end
	end
	local byTool = {}
	for id, def in pairs(Defs.Items) do
		if type(def.tool) == "string" then byTool[def.tool] = id end
	end
	local noPoolTool, noDefTool = {}, {}
	for id, def in pairs(Defs.Items) do
		if type(def.tool) == "string" and not pool[def.tool] then
			table.insert(noPoolTool, id)
		end
	end
	for toolName in pairs(pool) do
		if byTool[toolName] == nil then table.insert(noDefTool, toolName) end
	end
	table.sort(noPoolTool) table.sort(noDefTool)
	print(("[SOPAudit] live round pool: %d Tools in ServerStorage.Items; %d of %d defs have their Tool in the pool"):format(poolN, total - #noPoolTool, total))
	if #noDefTool > 0 then
		warn("[SOPAudit] Tools in Items with NO def (handed out but inert?): " .. table.concat(noDefTool, ", "))
	end
	if #noPoolTool > 0 then
		-- not necessarily a bug: shelving is the supported way to shrink the rotation. Print, don't warn.
		print(("[SOPAudit] %d def(s) are NOT in the round pool (shelved or missing Tool)"):format(#noPoolTool))
		print("[SOPAudit]   not in pool: " .. table.concat(noPoolTool, ", "))
	end
	print("[SOPAudit] done")
end

task.spawn(report)
return nil
