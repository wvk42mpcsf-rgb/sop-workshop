-- SOPStartupAudit (ServerScriptService, Script) - drop-in startup wiring check. FOR TAB.
--
-- SOURCE REVIEW REQUIRED BEFORE INSTALL. This script require()s ItemDefs to read the def
-- roster, and require runs that module's top-level code (the ExtraDefs merge loops). By
-- inspection those loops only build tables, but "require a module" is not a zero-effects
-- action, so read the source here and in ItemDefs before pasting this in. The audit itself
-- writes no game state, fires no events, and changes nothing - it prints and warns only.
--
-- What it checks, using the game's own live tables (all three happened in v1004):
--   1. A lab def whose mech has NO registered handler in _G.SOPLabItems.HANDLERS
--      (v1004: GullCall / "cgull" - the handler function existed but was never assigned).
--   2. Defs whose Tool is missing from ServerStorage.Items, and Tools in Items with no def
--      (v1004: 82 Tools sat in ShelvedItems_Nov9 while every giver reads only ServerStorage.Items).
--   3. Registered handlers no def uses (dead code, e.g. v1004's "cyclone").
--   4. The v1005 signal bus (RoundStateEvent / PlayerEliminated / RoundWon /
--      Necromancer.BotEliminated) - with a bounded wait, and "not present after N s"
--      is a finding to confirm, never a verdict (some events self-create).
--   5. The v1005 feature switches (EconomyNov10 / DamagePercent / NecroV2) - observed
--      values only; OFF can be a deliberate rollback and is never flagged.
--
-- What it does NOT catch:
--   - A handler that exists but misbehaves (only missing wiring is checked).
--   - A handler registered AFTER the readiness window closes (see below).
--
-- Readiness: handlers are registered from several server scripts at startup, and a single
-- fixed wait can false-positive a slow registration. The audit waits up to WAIT_FOR_LAB
-- seconds for _G.SOPLabItems to appear, then takes SAMPLES handler-table snapshots
-- SAMPLE_GAP seconds apart and reports the LAST one. If a mech is missing early but
-- registered by the last sample, it says "late registration" instead of crying wolf.
-- A handler registered after the final sample is simply out of scope.
--
-- Install (after source review): paste as a Script in ServerScriptService. Check the
-- Output window after Play Solo / server start. Disable or delete for release if noisy.

local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local WAIT_FOR_LAB = 30 -- seconds to wait for LabItemsServer to publish _G.SOPLabItems
local SAMPLES = 3 -- handler-table snapshots
local SAMPLE_GAP = 5 -- seconds between snapshots (final read ~10-15 s after lab appears)

local function loadDefs()
	local itemSystem = RS:FindFirstChild("ItemSystem")
	if not itemSystem then
		warn("[SOPAudit] ReplicatedStorage.ItemSystem missing - audit skipped")
		return nil
	end
	local okD, defs = pcall(require, itemSystem:FindFirstChild("ItemDefs"))
	if not okD or type(defs) ~= "table" or type(defs.Items) ~= "table" then
		warn("[SOPAudit] ItemDefs did not load - audit skipped")
		return nil
	end
	-- the ExtraDefs hook inside ItemDefs merges every ExtraDefs_* module into defs.Items on require
	return defs.Items
end

local function waitForLab()
	local t0 = os.clock()
	while not (_G.SOPLabItems and type(_G.SOPLabItems.HANDLERS) == "table") do
		if os.clock() - t0 > WAIT_FOR_LAB then
			return false
		end
		task.wait(0.5)
	end
	return true
end

-- analyze: pure check of one snapshot. Returns missing (defs with no handler) and orphans.
local function analyze(items, handlers)
	local mechTotal, missing, used = 0, {}, {}
	for id, d in pairs(items) do
		if type(d) == "table" and d.lab and d.lab.mech then
			mechTotal += 1
			used[d.lab.mech] = true
			if handlers[d.lab.mech] == nil then
				table.insert(missing, tostring(id) .. "/" .. tostring(d.lab.mech))
			end
		end
	end
	local orphans = {}
	for k in pairs(handlers) do
		if not used[k] then
			table.insert(orphans, tostring(k))
		end
	end
	table.sort(missing)
	table.sort(orphans)
	return mechTotal, missing, orphans
end

local function poolCheck(items)
	local pool = SS:FindFirstChild("Items")
	if not pool then
		warn("[SOPAudit] ServerStorage.Items missing - pool check skipped")
		return
	end
	-- only real Tools count (folders/models stored in Items are ignored)
	local poolNames = {}
	local poolN = 0
	for _, t in pool:GetChildren() do
		if t:IsA("Tool") then
			poolNames[t.Name] = true
			poolN += 1
		end
	end
	-- direction 1: defs whose Tool is missing from the pool
	local byTool = {}
	local noPoolTool = {}
	local total = 0
	for id, d in pairs(items) do
		if type(d) == "table" and d.tool then
			total += 1
			byTool[d.tool] = true
			if not poolNames[d.tool] then
				table.insert(noPoolTool, tostring(id))
			end
		end
	end
	-- direction 2: Tools in the pool that no def claims (given out but undefined)
	local noDef = {}
	for name in pairs(poolNames) do
		if not byTool[name] then
			table.insert(noDef, name)
		end
	end
	table.sort(noPoolTool)
	table.sort(noDef)
	print(("[SOPAudit] live round pool: %d Tools in ServerStorage.Items; %d of %d defs have their Tool in the pool"):format(
		poolN, total - #noPoolTool, total))
	if #noPoolTool > 0 then
		print("[SOPAudit] " .. #noPoolTool .. " def(s) NOT in the round pool (shelved or missing Tool):")
		print("[SOPAudit]   not in pool: " .. table.concat(noPoolTool, ", "))
	end
	if #noDef > 0 then
		warn("[SOPAudit] " .. #noDef .. " Tool(s) in the pool have NO def (the giver can hand them out but nothing defines them): " .. table.concat(noDef, ", "))
	end
end

-- 4. v1005 signal bus: the BindableEvents the economy / damage-% / NecroV2 wiring
--    listens to. In v1005 all four exist as instances; RoundStateEvent also self-creates
--    in RoundSystem if absent. So a missing event is NOT proven breakage at t=0: the
--    audit waits up to BUS_WAIT seconds, then reports only what is still absent, as a
--    finding to confirm - not a verdict.
local BUS_WAIT = 10
local function signalCheck()
	local sss = game:GetService("ServerScriptService")
	local function busPresent()
		local missing = {}
		for _, n in ipairs({ "RoundStateEvent", "PlayerEliminated", "RoundWon" }) do
			local ev = sss:FindFirstChild(n)
			if not (ev and ev:IsA("BindableEvent")) then
				table.insert(missing, n)
			end
		end
		local necro = sss:FindFirstChild("Necromancer")
		local be = necro and necro:FindFirstChild("BotEliminated")
		if not (be and be:IsA("BindableEvent")) then
			table.insert(missing, "Necromancer.BotEliminated")
		end
		return missing
	end
	local t0 = os.clock()
	local missing = busPresent()
	while #missing > 0 and os.clock() - t0 < BUS_WAIT do
		task.wait(0.5)
		missing = busPresent()
	end
	if #missing == 0 then
		print("[SOPAudit] signal bus present: RoundStateEvent, PlayerEliminated, RoundWon, Necromancer.BotEliminated")
	else
		warn("[SOPAudit] signal bus not present after " .. BUS_WAIT .. " s: " .. table.concat(missing, ", ")
			.. " - some events self-create later or live only in the full place; confirm in Studio before treating as breakage")
	end
end

-- 5. v1005 feature switches in ReplicatedStorage. Observed values only: OFF can be a
--    deliberate rollback, so nothing here is judged. MISSING is informational too
--    (feature reads as off, except DamagePercent which self-creates on).
local function switchCheck()
	local states = {}
	for _, n in ipairs({ "EconomyNov10", "DamagePercent", "NecroV2" }) do
		local b = RS:FindFirstChild(n)
		if b and b:IsA("BoolValue") then
			table.insert(states, n .. "=" .. tostring(b.Value))
		else
			table.insert(states, n .. "=MISSING")
		end
	end
	print("[SOPAudit] switches (observed, off can be deliberate): " .. table.concat(states, " "))
end

local function main()
	local items = loadDefs()
	if not items then
		return
	end
	if not waitForLab() then
		warn("[SOPAudit] _G.SOPLabItems.HANDLERS never appeared within " .. WAIT_FOR_LAB .. " s - LabItemsServer not running? Audit skipped.")
		return
	end

	local handlers = _G.SOPLabItems.HANDLERS
	local mechTotal, missing, orphans
	local everMissing = {}
	for i = 1, SAMPLES do
		if i > 1 then
			task.wait(SAMPLE_GAP)
		end
		mechTotal, missing, orphans = analyze(items, handlers)
		for _, m in missing do
			everMissing[m] = true
		end
	end

	local late = {}
	for m in pairs(everMissing) do
		local still = false
		for _, cur in missing do
			if cur == m then
				still = true
				break
			end
		end
		if not still then
			table.insert(late, m)
		end
	end
	table.sort(late)

	if #missing == 0 then
		print(("[SOPAudit] handlers OK: all %d mech keys across the defs are registered (final of %d samples)"):format(mechTotal, SAMPLES))
	else
		warn("[SOPAudit] " .. #missing .. " def(s) have NO registered handler (still missing in final sample): " .. table.concat(missing, ", "))
	end
	if #late > 0 then
		print("[SOPAudit] late registration detected (missing early, registered by final sample - fine, but note the startup delay): " .. table.concat(late, ", "))
	end
	if #orphans > 0 then
		print("[SOPAudit] " .. #orphans .. " registered handler(s) with no def (dead code, harmless): " .. table.concat(orphans, ", "))
	end

	poolCheck(items)
	signalCheck()
	switchCheck()
	print("[SOPAudit] done")
end

main()
