-- SOPRoundStartV2 (assistant, Nov 10 2026, overnight "round start remake"). the owner, Nov 9 10:32 PM: "the core gameplay is def bad rn",
-- the round start is the worst part; "I need a good appealing core loop that just clicks for everyone"; "too complicated esp for kids".
-- TODAY (v949, read from RoundSystem): after GO! most players stand on a pillar 38 studs from anyone (a jump clears ~9) holding one
-- random item, and only the ones whose item crosses or reaches can do anything until the next item 5 s later.
-- THIS (server half): the moment GO! hits, every fighter in the round (players AND bots) gets ONE guaranteed START ITEM, handed and
-- equipped the same way RoundSystem / ItemPace5s hand items (clone of the Tool in ServerStorage.Items, the same 6-item cap, the same
-- "You got an item!" event, bots through BotBackpack). Default: the Hover Board, so everyone can surf straight at someone at GO!.
-- Nothing else: no odds, no item stats, no blessings, no economy, no RoundSystem change (it is locked and untouched). GO! is read from
-- what RoundSystem already does: it clears each player's RoundFrozen attribute at GO! (player half) and fires RoundStateEvent
-- "RoundStart" 1 s later (fallback). The client half (SOPRoundStartV2Client) does the pillar intro and the callouts.
-- SWITCHES (ReplicatedStorage.RoundStartV2, BoolValue, default true = on):
--   Value false            -> the whole round start V2 is off (no start item here, no intro / callouts on the client).
--   attribute StartItem    -> the Tool name in ServerStorage.Items to hand at GO! ("Hover Board"); "" = no start item.
--   attribute CameraIntro  -> false = no camera swoop (client).   attribute GoHint -> false = no "CLICK TO RIDE" line (client).
--   attribute Callouts     -> true = "N LEFT" / FIRST KNOCKOFF chips (client). OFF by default (the owner: less text on screen).
-- ROLLBACK: set RoundStartV2.Value = false, or delete this script + StarterPlayerScripts.SOPRoundStartV2Client.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local DEFAULT_ITEM = "Hover Board"
local flag = RS:FindFirstChild("RoundStartV2")
if not (flag and flag:IsA("BoolValue")) then
	flag = Instance.new("BoolValue")
	flag.Name = "RoundStartV2"
	flag.Value = true
	flag.Parent = RS
end
if flag:GetAttribute("StartItem") == nil then flag:SetAttribute("StartItem", DEFAULT_ITEM) end
if flag:GetAttribute("CameraIntro") == nil then flag:SetAttribute("CameraIntro", true) end
if flag:GetAttribute("Callouts") == nil then flag:SetAttribute("Callouts", false) end
if flag:GetAttribute("GoHint") == nil then flag:SetAttribute("GoHint", true) end

local roundEvent = RS:FindFirstChild("RoundUIEvent") or RS:WaitForChild("RoundUIEvent", 10)
local ItemCap = nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
local BB = nil
pcall(function() BB = require(SSS:WaitForChild("BotBackpack", 5)) end)
local ItemsFolder = SS:FindFirstChild("Items") or SS:WaitForChild("Items", 10)
local arena = Workspace:FindFirstChild("Arena") or Workspace:WaitForChild("Arena", 30)

local function on() return flag.Value == true end
local function template()
	local nm = flag:GetAttribute("StartItem")
	if type(nm) ~= "string" or nm == "" or not ItemsFolder then return nil end
	local t = ItemsFolder:FindFirstChild(nm)
	return (t and t:IsA("Tool")) and t or nil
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
local function timeStopped()
	return (tonumber(Workspace:GetAttribute("SOPTimeStoppedUntil")) or 0) > Workspace:GetServerTimeNow()
end

-- one give per fighter per round: [model] = round number it got its start item in
local gotIn = setmetatable({}, { __mode = "k" })
local roundNo = 0
local botsDoneFor = 0
local stats = { players = 0, bots = 0, skippedFull = 0 }
_G.SOPRoundStartV2 = { stats = stats }

local function givePlayer(p)
	if not on() then return end
	local tpl = template()
	local char = p.Character
	if not tpl or not char or gotIn[char] == roundNo then return end
	if p:GetAttribute("InRound") ~= true or not aliveBody(char) then return end
	gotIn[char] = roundNo
	if ItemCap and ItemCap.isFull and ItemCap.isFull(p) then stats.skippedFull += 1 return end
	local clone = tpl:Clone()
	clone:SetAttribute("SOPStartItem", true)
	clone.Parent = char
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then pcall(function() hum:EquipTool(clone) end) end
	stats.players += 1
	if roundEvent then pcall(function() roundEvent:FireClient(p, "ItemReceived", "You got an item!") end) end
end
local function giveBots()
	if not on() or botsDoneFor == roundNo then return end
	botsDoneFor = roundNo
	local tpl = template()
	local bots = Workspace:FindFirstChild("Bots")
	if not tpl or not bots or not BB then return end
	for _, b in ipairs(bots:GetChildren()) do
		if b:IsA("Model") and b:GetAttribute("IsBot") and gotIn[b] ~= roundNo and aliveBody(b) then
			gotIn[b] = roundNo
			if not (ItemCap and ItemCap.isModelFull and ItemCap.isModelFull(b)) then
				local bp = BB.get(b, true)
				if bp then
					local clone = tpl:Clone()
					clone:SetAttribute("SOPStartItem", true)
					clone.Parent = bp
					stats.bots += 1
				end
			end
		end
	end
end

-- a round "arms" when RoundSystem freezes a player for the 3-2-1 (RoundFrozen = true while InRound); GO! = RoundFrozen cleared
local armed = false
local function onFrozenChanged(p)
	local fr = p:GetAttribute("RoundFrozen")
	if fr == true then
		if not armed then armed = true roundNo += 1 end
		return
	end
	if fr == nil and armed and p:GetAttribute("InRound") == true then
		-- GO!: RoundSystem clears every player's RoundFrozen in one loop, then restores walk speeds; give right after that frame
		task.defer(function()
			if timeStopped() then return end
			pcall(givePlayer, p)
			pcall(giveBots)
		end)
	end
end
local function hook(p)
	p:GetAttributeChangedSignal("RoundFrozen"):Connect(function() onFrozenChanged(p) end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end

-- fallback + reset: RoundStart (1 s after GO!) catches anyone the GO! signal missed; Intermission closes the round
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse and rse:IsA("BindableEvent") then
	rse.Event:Connect(function(state)
		if state == "RoundStart" then
			if not armed then armed = true roundNo += 1 end
			task.defer(function()
				for _, p in ipairs(Players:GetPlayers()) do
					if p:GetAttribute("InRound") == true and p:GetAttribute("RoundFrozen") == nil then pcall(givePlayer, p) end
				end
				pcall(giveBots)
			end)
		elseif state == "Intermission" then
			armed = false
		end
	end)
end
print("[SOPRoundStartV2] ready, start item:", flag:GetAttribute("StartItem"), "on:", flag.Value)
