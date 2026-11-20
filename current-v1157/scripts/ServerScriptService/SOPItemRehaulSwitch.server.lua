-- SOPItemRehaulSwitch (Tab, Nov 11 2026, ITEM REHAUL). the owner 12:03 AM Nov 11: "FULL ITEM REHAUL FIRST ... add 40+ ADDITIONAL items".
-- SWITCH: ReplicatedStorage.ItemRehaulNov11 (BoolValue).
--   true  = the rehaul pool: the new items (Tools with attribute Rehaul11) are in ServerStorage.Items, items cut by the rehaul
--           (attribute Rehaul11Cut, kept in ServerStorage.ItemRehaulNov11_Cut) are out, and item spawns are weighted by RARITY.
--   false = v1014's pool exactly: new Tools go to ServerStorage.ItemRehaulNov11_Off, cut ones come back, even odds again.
-- RoundSystem / ItemPace5s read the pool once at server start, so a Tool handed out from an older read is swapped on the spot:
-- a new item while the switch is off becomes a random old one; a cut item while it is on becomes a weighted pick.
-- RARITY WEIGHTS (attributes on the switch, live): W_Common 10, W_Rare 7, W_Epic 4.5, W_Legendary 2.5 (per item). Before tonight every
-- item was an even pick and "rarity" was only a colour. Implementation: the first time a round give lands in a fighter's hands it is
-- re-drawn from the weighted pool (one for one, so the hold cap 6 is unchanged). The centre legendary orb, Mystery Box and Grab Bag
-- gifts and the owner's test givers are never re-drawn (they are marked R11Rolled first). Locked scripts (RoundSystem, CenterLootSpawner) are untouched.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local sw = RS:WaitForChild("ItemRehaulNov11", 30)
if not (sw and sw:IsA("BoolValue")) then return end
local Defs = nil
pcall(function() Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs", 20)) end)
local Phase1 = nil
pcall(function() Phase1 = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemPhase1", 10)) end)
local function economyOn()
	local sw = RS:FindFirstChild("ItemEconomy")
	return sw ~= nil and sw:IsA("BoolValue") and sw.Value == true
end
local function rosterOn()
	local sw = RS:FindFirstChild("ItemRoster24")
	return Phase1 ~= nil and sw ~= nil and sw:IsA("BoolValue") and sw.Value == true
end
local RW = { Common = 10, Rare = 7, Epic = 4.5, Legendary = 2.5, Mythical = 1.5 }
local stats = { rerolls = 0, swappedOff = 0, swappedCut = 0, picks = {} }
_G.SOPItemRehaul = { stats = stats }
local function folder(n)
	local f = SS:FindFirstChild(n)
	if not f then f = Instance.new("Folder") f.Name = n f.Parent = SS end
	return f
end
local function isNew(t) return t:IsA("Tool") and t:GetAttribute("Rehaul11") == true end
local function isCut(t) return t:IsA("Tool") and t:GetAttribute("Rehaul11Cut") == true end
local function rarityOf(name, tool)
	local ta = tool and tool:GetAttribute("Rarity")
	if type(ta) == "string" and RW[ta] then return ta end
	if not Defs then return "Rare" end
	local id = Defs.ByTool and Defs.ByTool[name]
	local d = id and Defs.Items and Defs.Items[id]
	if not d and Defs.Items then for _, x in pairs(Defs.Items) do if type(x) == "table" and x.tool == name then d = x break end end end
	local r = d and ((d.ui and d.ui.rarity) or d.rarity)
	return (type(r) == "string" and RW[r]) and r or "Rare"
end
local shelf12 = RS:FindFirstChild("ItemShelfNov12")
local function weightOf(name, tool)
	-- Nov 12 shelf (ReplicatedStorage.ItemShelfNov12): the 5 big-moment items spawn at their own weight (1.0, Tool attribute
	-- SpawnWeightNov12), so with the smaller keep-list pool a big moment doesn't land every few seconds.
	local w12 = tool and tool:GetAttribute("SpawnWeightNov12")
	if shelf12 and shelf12.Value and type(w12) == "number" and w12 >= 0 then return w12 end
	local r = rarityOf(name, tool)
	local w = sw:GetAttribute("W_" .. r)
	return (type(w) == "number" and w >= 0) and w or RW[r]
end
local function apply()
	local items = SS:FindFirstChild("Items")
	if not items then return end
	if sw.Value then
		for _, t in ipairs(folder("ItemRehaulNov11_Off"):GetChildren()) do if t:IsA("Tool") then t.Parent = items end end
		for _, t in ipairs(items:GetChildren()) do if isCut(t) then t.Parent = folder("ItemRehaulNov11_Cut") end end
	else
		for _, t in ipairs(items:GetChildren()) do if isNew(t) then t.Parent = folder("ItemRehaulNov11_Off") end end
		for _, t in ipairs(folder("ItemRehaulNov11_Cut"):GetChildren()) do if t:IsA("Tool") then t.Parent = items end end
	end
end
apply()
sw:GetPropertyChangedSignal("Value"):Connect(apply)
local function pick(weighted)
	local items = SS:FindFirstChild("Items")
	if not items then return nil end
	local pool, tot = {}, 0
	for _, x in ipairs(items:GetChildren()) do
		if x:IsA("Tool") then
			-- Roster switch: a weighted safety-net redraw must not pull a shelved tool back in.
			if rosterOn() and not Phase1.inRoster(x.Name) then
				-- skipped
			else
				local w = weighted and weightOf(x.Name, x) or 1
				if w > 0 then tot += w table.insert(pool, { t = x, w = w }) end
			end
		end
	end
	if tot <= 0 then return nil end
	local r = math.random() * tot
	for _, e in ipairs(pool) do r -= e.w if r <= 0 then return e.t end end
	return pool[#pool].t
end
_G.SOPItemRehaul.pick = pick
-- helper C's Mystery Box asks for this: fn(list of live Tools) -> one Tool, weighted by rarity when weighting is on
_G.SOPItemPick = function(list)
	if type(list) ~= "table" or #list == 0 then return nil end
	local useW = sw.Value and sw:GetAttribute("Weighted") ~= false
	local tot, ws = 0, {}
	for i, t in ipairs(list) do local w = useW and weightOf(t.Name, t) or 1 ws[i] = w tot += w end
	if tot <= 0 then return list[math.random(1, #list)] end
	local r = math.random() * tot
	for i, t in ipairs(list) do r -= ws[i] if r <= 0 then return t end end
	return list[#list]
end
_G.SOPItemRehaul.weightOf = weightOf
_G.SOPItemRehaul.rarityOf = rarityOf
local function swapFor(t, template, why)
	local parent = t.Parent
	if not parent then return end
	local hum = parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid")
	local wasEquipped = hum ~= nil
	t:Destroy()
	if not template then return end
	local c = template:Clone()
	c:SetAttribute("R11Rolled", true)
	c.Parent = parent
	if wasEquipped then pcall(function() hum:EquipTool(c) end) end
	stats.picks[c.Name] = (stats.picks[c.Name] or 0) + 1
	return c
end
local function handle(t)
	if not (t.Parent and t:IsA("Tool")) then return end
	local items = SS:FindFirstChild("Items")
	if items and (t:IsDescendantOf(items) or t:IsDescendantOf(folder("ItemRehaulNov11_Off")) or t:IsDescendantOf(folder("ItemRehaulNov11_Cut"))) then return end
	-- Phase 1 role bag already chose this grant. Do not rarity-reroll it (that would undo the bag).
	-- A stale snapshot can still hand a shelved tool to a fighter; swap those, and leave the centre orb alone.
	if economyOn() then
		if t:GetAttribute("R11Rolled") then return end
		t:SetAttribute("R11Rolled", true)
		local parent = t.Parent
		local inFighter = parent and parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid") ~= nil
		local bb = SS:FindFirstChild("BotBackpacks")
		local inBotPack = bb ~= nil and parent and parent.Parent == bb
		local inPack = parent and parent:IsA("Backpack")
		if rosterOn() and not Phase1.inRoster(t.Name) and t:GetAttribute("SOPStarter") ~= true and (inFighter or inBotPack or inPack) then
			local tpl = pick(true)
			if tpl then stats.swappedCut += 1 swapFor(t, tpl, "roster") end
		end
		return
	end
	if not sw.Value then
		if isNew(t) then
			stats.swappedOff += 1
			local pool = {}
			if items then for _, x in ipairs(items:GetChildren()) do if x:IsA("Tool") and not isNew(x) then table.insert(pool, x) end end end
			swapFor(t, #pool > 0 and pool[math.random(1, #pool)] or nil, "off")
		end
		return
	end
	if isCut(t) then stats.swappedCut += 1 swapFor(t, pick(true), "cut") return end
	if t:GetAttribute("R11Rolled") then return end
	local parent = t.Parent
	-- only a give that lands straight in a fighter (RoundSystem / ItemPace5s: into the character; bots: their BotBackpack folder)
	local inFighter = parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid") ~= nil
	local bb = SS:FindFirstChild("BotBackpacks")
	local inBotPack = bb ~= nil and parent.Parent == bb
	local inPack = parent:IsA("Backpack")
	t:SetAttribute("R11Rolled", true)
	if not (inFighter or inBotPack or inPack) then return end -- e.g. the centre orb's item: never re-drawn
	if sw:GetAttribute("Weighted") == false then return end
	stats.rerolls += 1
	local tpl = pick(true)
	if tpl and tpl.Name ~= t.Name then swapFor(t, tpl, "weight") else stats.picks[t.Name] = (stats.picks[t.Name] or 0) + 1 end
end
local function watch(container)
	container.DescendantAdded:Connect(function(d)
		if d:IsA("Tool") then task.defer(handle, d) end
	end)
end
watch(Workspace)
local Players = game:GetService("Players")
local function watchPlayer(p)
	p.ChildAdded:Connect(function(c) if c:IsA("Backpack") then watch(c) end end)
	local b = p:FindFirstChildOfClass("Backpack")
	if b then watch(b) end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
task.spawn(function()
	local bb = SS:FindFirstChild("BotBackpacks") or SS:WaitForChild("BotBackpacks", 1e6)
	if bb then watch(bb) end
end)
print("[ItemRehaul] switch " .. tostring(sw.Value) .. ", pool " .. tostring(SS:FindFirstChild("Items") and #SS.Items:GetChildren()))
