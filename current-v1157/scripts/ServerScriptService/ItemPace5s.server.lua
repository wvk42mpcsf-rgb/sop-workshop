-- ItemPace5s (Tab, Nov 8 2026, overnight job B). the owner, 12:32 AM Nov 8: "I think items every 5 seconds is a good addition
-- we gotta make". RoundSystem (locked, untouched) gives every fighter an item every 10 s and tells each player when the next
-- one lands (player attribute SOPNextItemAt). This script adds ONE extra give halfway, 5 s before each of RoundSystem's
-- gives, so there is an item every 5 s, for players and bots. It is the same give as RoundSystem's own: the same uniform
-- pick from ServerStorage.Items (no new odds), the same 6-item cap (ItemCap: a full fighter is skipped, "Backpack full"
-- toast), the same "You got an item!" event. While it waits it points SOPNextItemAt at its own give, so the hotbar's
-- "NEXT ITEM" pill counts 5 s, then hands RoundSystem's deadline back.
-- This used to live inside ClosingPillars (CONFIG.EXTRA_ITEMS, off since Nov 4) and only ran while the pillars were closing
-- in; here it runs every round, whatever the closing toggle says. ClosingPillars' copy stays off so nobody gets two.
-- Nothing during Chronos' time stop; nothing for a fighter in the water or dead; nothing outside a round.
-- ROLLBACK: delete this script (items go back to every 10 s).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local EARLY = 5 -- seconds before RoundSystem's 10 s give (= an item every 5 s)
-- ItemEconomy on: RoundSystem itself grants every 5 s (cap 4, pause, role bag). This halfway give must not also fire.
local Phase1 = nil
pcall(function() Phase1 = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemPhase1", 5)) end)
local function economyOn()
	local sw = RS:FindFirstChild("ItemEconomy")
	return sw ~= nil and sw:IsA("BoolValue") and sw.Value == true
end
local function rosterOn()
	local sw = RS:FindFirstChild("ItemRoster24")
	return Phase1 ~= nil and sw ~= nil and sw:IsA("BoolValue") and sw.Value == true
end

local roundEvent = RS:FindFirstChild("RoundUIEvent") or RS:WaitForChild("RoundUIEvent", 10)
local ItemCap = nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
local BB = nil
pcall(function() BB = require(SSS:WaitForChild("BotBackpack", 5)) end)
local arena = Workspace:FindFirstChild("Arena") or Workspace:WaitForChild("Arena", 30)

local itemPool = {}
local ItemsFolder = SS:FindFirstChild("Items")
if ItemsFolder then
	for _, item in ipairs(ItemsFolder:GetChildren()) do
		if item:IsA("Tool") then itemPool[item.Name] = item end
	end
end
local function giveRandomItemToModel(model)
	if not model then return end
	if economyOn() then return end -- RoundSystem's Phase 1 loop owns the 5 s drip
	local itemNames = {}
	for name, inst in pairs(itemPool) do
		local starter = inst:GetAttribute("SOPStarter") == true
		if not Phase1 or Phase1.allowedInPool(name, rosterOn(), starter) then
			table.insert(itemNames, name)
		end
	end
	if #itemNames == 0 then return end
	local itemTemplate = itemPool[itemNames[math.random(1, #itemNames)]]
	if not itemTemplate then return end
	local clone = itemTemplate:Clone()
	if model:GetAttribute("IsBot") then
		local bp = BB and BB.get(model, true)
		if bp then clone.Parent = bp else clone:Destroy() end
		return
	end
	clone.Parent = model
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then pcall(function() hum:EquipTool(clone) end) end
end
local function giveRandomItem(player)
	if ItemCap and ItemCap.isFull(player) then ItemCap.toast(player) return end
	giveRandomItemToModel(player.Character)
	if roundEvent then roundEvent:FireClient(player, "ItemReceived", "You got an item!") end
end
local function frozen()
	return (tonumber(Workspace:GetAttribute("SOPTimeStoppedUntil")) or 0) > Workspace:GetServerTimeNow()
end
local function aliveBody(model)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return false end
	local wc = arena and arena:FindFirstChild("WaterController")
	local kp = wc and wc:FindFirstChild("KillPlane")
	if kp and kp:IsA("BasePart") and root.Position.Y < kp.Position.Y then return false end
	return true
end

-- the round is live from RoundStart until intermission (or until RoundSystem clears the water meter)
local live = false
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "RoundStart" then live = true elseif state == "Intermission" then live = false end
	end)
end
Workspace:GetAttributeChangedSignal("SOPWaterPct"):Connect(function()
	if Workspace:GetAttribute("SOPWaterPct") == nil and live then live = false end
end)

local NEXT = "SOPNextItemAt"
local mine = setmetatable({}, { __mode = "k" })    -- [player] = the value we wrote ourselves
local pending = setmetatable({}, { __mode = "k" }) -- [player] = RoundSystem's deadline we scheduled an extra give for
local botCycles = {}
local function onNext(p)
	if economyOn() then return end
	local v = p:GetAttribute(NEXT)
	if v ~= nil and mine[p] == v then return end
	mine[p] = nil
	pending[p] = nil
	if type(v) ~= "number" or not live then return end
	local now = Workspace:GetServerTimeNow()
	local at = v - EARLY
	if at - now < 1 then return end
	pending[p] = v
	mine[p] = at
	p:SetAttribute(NEXT, at)
	task.delay(at - now, function()
		if economyOn() then return end
		if pending[p] ~= v or not live or not p.Parent then return end
		if p:GetAttribute("InRound") and not frozen() and aliveBody(p.Character) then pcall(giveRandomItem, p) end
		if pending[p] == v and p:GetAttribute(NEXT) == at then mine[p] = v p:SetAttribute(NEXT, v) end
	end)
	-- bots: once per RoundSystem cycle, the same extra give
	local key = math.floor(v * 2 + 0.5)
	if not botCycles[key] then
		botCycles[key] = true
		task.delay(at - now, function()
			botCycles[key] = nil
			if economyOn() or not live or frozen() then return end
			local bots = Workspace:FindFirstChild("Bots")
			if not bots then return end
			for _, b in ipairs(bots:GetChildren()) do
				if b:IsA("Model") and b:GetAttribute("IsBot") and aliveBody(b) and not (ItemCap and ItemCap.isModelFull and ItemCap.isModelFull(b)) then
					pcall(giveRandomItemToModel, b)
				end
			end
		end)
	end
end
local function hookPlayer(p)
	p:GetAttributeChangedSignal(NEXT):Connect(function() onNext(p) end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
