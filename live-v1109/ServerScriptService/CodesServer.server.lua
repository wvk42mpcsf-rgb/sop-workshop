-- CodesServer (assistant, Oct 2026): RemoteFunction ReplicatedStorage.RedeemCode(code) -> { ok = bool, msg = string }
-- Codes + rewards live in ServerStorage.ShopCodes. Each player can use each code once; the used list is saved with
-- the rest of their data (DataManager field redeemedCodes / attribute RedeemedCodes).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))
local Codes = require(ServerStorage:WaitForChild("ShopCodes", 5))

local rf = RS:FindFirstChild("RedeemCode")
if not rf then
	rf = Instance.new("RemoteFunction")
	rf.Name = "RedeemCode"
	rf.Parent = RS
end

local busy = {}
local function has(list, code)
	for c in string.gmatch(list, "[^,]+") do
		if c == code then return true end
	end
	return false
end

local function redeem(player, raw)
	if type(raw) ~= "string" then return { ok = false, msg = "Type a code first!" } end
	if not AntiCheat:rateLimit(player, "RedeemCode", 5, 10) then return { ok = false, msg = "Slow down a little!" } end
	if player:GetAttribute("DataLoaded") ~= true then return { ok = false, msg = "Still loading, try again in a sec!" } end
	local code = string.upper((raw:gsub("%s+", ""))):sub(1, 32)
	if code == "" then return { ok = false, msg = "Type a code first!" } end
	local def = Codes[code]
	if not def or def.active == false then return { ok = false, msg = "That code doesn't exist!" } end
	if busy[player] then return { ok = false, msg = "One sec..." } end
	busy[player] = true
	local list = player:GetAttribute("RedeemedCodes") or ""
	if has(list, code) then busy[player] = nil return { ok = false, msg = "You already used this code!" } end
	local parts = {}
	if def.cash and def.cash > 0 and not ServerUtil:getStat(player, "Coins") then busy[player] = nil return { ok = false, msg = "Try again in a sec!" } end
	-- v250: mark the code used FIRST (like every other reward here), then grant, so nothing can ever grant it twice
	player:SetAttribute("RedeemedCodes", list == "" and code or (list .. "," .. code))
	if def.cash and def.cash > 0 then
		ServerUtil:addCoins(player, def.cash)
		table.insert(parts, "+" .. def.cash .. " Cash")
	end
	if def.rolls and def.rolls > 0 then ServerUtil:addAttribute(player, "Rolls", def.rolls, 0) table.insert(parts, "+" .. def.rolls .. " Rolls") end
	if def.potions then
		local potionScript = SSS:FindFirstChild("PotionManager")
		local addPotion = potionScript and potionScript:FindFirstChild("AddPotion")
		for _, p in ipairs(def.potions) do
			if addPotion and addPotion:IsA("BindableFunction") then addPotion:Invoke(player, p.id, p.amount or 1) end
			table.insert(parts, "+" .. (p.amount or 1) .. " " .. (p.label or p.id))
		end
	end
	local saveNow = SSS:FindFirstChild("DataSaveNow")
	if saveNow then saveNow:Fire(player) end
	busy[player] = nil
	return { ok = true, msg = "Redeemed! " .. table.concat(parts, " ") }
end

-- v250 (review fix): an error inside redeem used to leave busy[player] set, so every later try said "One sec..." until rejoin
rf.OnServerInvoke = function(player, raw)
	local ok, res = pcall(redeem, player, raw)
	if ok then return res end
	busy[player] = nil
	warn("[CodesServer] " .. tostring(res))
	return { ok = false, msg = "Try again in a sec!" }
end

Players.PlayerRemoving:Connect(function(p) busy[p] = nil end)
