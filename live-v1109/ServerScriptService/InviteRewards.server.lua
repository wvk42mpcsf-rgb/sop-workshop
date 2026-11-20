-- InviteRewards v827 (assistant, Nov 8 2026, SOP Test): the Free Rolls panel's server.
-- Owner, Nov 8 11:23 AM: "if they js join the group and favorite and like the game they get 10 free rolls everyday ... make it so
-- it's like, favorite AND join the group not js 2 of them".
-- RULE NOW: 10 Rolls once per UTC day when the player is IN THE GROUP and HAS FAVORITED the game, both checked at the moment of the claim.
--   * group: checked here on the server, live (GroupService:GetGroupsAsync, Player:IsInGroup as the fallback), on the group id from
--     ReplicatedStorage.FreeRollsConfig.GroupId (falls back to ShopConfig.GroupId). No group id set = the step can't be done yet.
--   * favorite: Roblox has NO server-side favorite check. The client reads AvatarEditorService:GetFavorite(PlaceId) right before
--     the claim and sends what it read; the server takes that answer (same trust as before, but now re-read at every claim instead of
--     a flag saved forever, so un-favoriting stops the reward).
--   * like: no Roblox API can see a like, so it is only asked for in the panel, never required.
--   * invite: still a button in the panel (Roblox's invite prompt); it no longer gates the rolls.
-- CLOCK: once per UTC date. The claim moment is stored in the SAME saved key as before (InviteRollsLastClaim = os.time(), DataManager
--   saves it); a claim is allowed when that moment's UTC date is not today's. The +10 goes through the same path as before (Rolls attribute).
-- Before v827: invite + favorite (client flags saved once) per rolling 24 h; the group step was "coming soon" and didn't count.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local GroupService = game:GetService("GroupService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))

local okCfg, CFG = pcall(function() return require(RS:WaitForChild("FreeRollsConfig", 10)) end)
if not okCfg or type(CFG) ~= "table" then CFG = {} end
local REWARD = tonumber(CFG.Reward) or 10

local remote = RS:FindFirstChild("InviteRewards")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "InviteRewards"
	remote.Parent = RS
end

local function groupId()
	local id = tonumber(CFG.GroupId) or 0
	if id <= 0 then
		local ok, shop = pcall(function() return require(RS:WaitForChild("ShopConfig", 5)) end)
		id = ok and type(shop) == "table" and tonumber(shop.GroupId) or 0
	end
	return (id and id > 0) and math.floor(id) or 0
end
RS:SetAttribute("FreeRollsGroupId", groupId())

local function utcDate(t) return os.date("!%Y-%m-%d", t) end
local function untilMidnight() local now = os.time() return 86400 - (now % 86400) end
local function claimedToday(player)
	local last = tonumber(player:GetAttribute("InviteRollsLastClaim")) or 0
	return last > 0 and utcDate(last) == utcDate(os.time())
end

-- live membership read (a server-side IsInGroup is cached for the session; GetGroupsAsync sees a join made mid-game)
local function isMember(player, gid)
	local ok, groups = pcall(function() return GroupService:GetGroupsAsync(player.UserId) end)
	if ok and type(groups) == "table" then
		for _, g in ipairs(groups) do
			if type(g) == "table" and tonumber(g.Id) == gid then return true end
		end
		return false
	end
	local ok2, inGroup = pcall(function() return player:IsInGroup(gid) end)
	if ok2 then return inGroup == true end
	return nil
end
local lastGroupCheck = {}
local function refreshGroup(player, force)
	local gid = groupId()
	if gid == 0 then player:SetAttribute("InviteStep_Group", false) return false end
	local t = os.clock()
	if not force and lastGroupCheck[player] and t - lastGroupCheck[player] < 2 then return player:GetAttribute("InviteStep_Group") == true end
	lastGroupCheck[player] = t
	local m = isMember(player, gid)
	if m ~= nil then player:SetAttribute("InviteStep_Group", m) end
	return player:GetAttribute("InviteStep_Group") == true
end

local claiming = {}
remote.OnServerEvent:Connect(function(player, action, arg)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "InviteRewards", 8, 10) then return end
	if not player:GetAttribute("DataLoaded") then return end
	if action == "step" then
		if arg == "invite" and player:GetAttribute("InviteStep_Invite") ~= true then player:SetAttribute("InviteStep_Invite", true) end
	elseif action == "fav" then
		-- the client's live GetFavorite read (true / false)
		if type(arg) == "boolean" then player:SetAttribute("InviteStep_Favorite", arg) end
	elseif action == "group" then
		refreshGroup(player, false)
	elseif action == "claim" then
		if claiming[player] then return end
		claiming[player] = true
		local ok, err = pcall(function()
			if type(arg) == "boolean" then player:SetAttribute("InviteStep_Favorite", arg) end
			local inGroup = refreshGroup(player, true)
			local fav = player:GetAttribute("InviteStep_Favorite") == true
			if claimedToday(player) then
				remote:FireClient(player, "wait", untilMidnight())
			elseif groupId() == 0 then
				remote:FireClient(player, "nogroup")
			elseif not (inGroup and fav) then
				remote:FireClient(player, "steps", inGroup, fav)
			else
				-- mark FIRST, then grant (same order as every reward here)
				player:SetAttribute("InviteRollsLastClaim", os.time())
				player:SetAttribute("Rolls", (player:GetAttribute("Rolls") or 0) + REWARD)
				remote:FireClient(player, "claimed", REWARD, untilMidnight())
			end
		end)
		claiming[player] = nil
		if not ok then warn("[InviteRewards] claim failed: " .. tostring(err)) remote:FireClient(player, "error") end
	end
end)

local function onJoin(player)
	task.spawn(function()
		local t0 = os.clock()
		while player.Parent and not player:GetAttribute("DataLoaded") and os.clock() - t0 < 60 do task.wait(0.5) end
		if player.Parent then refreshGroup(player, true) end
	end)
end
Players.PlayerAdded:Connect(onJoin)
for _, p in ipairs(Players:GetPlayers()) do onJoin(p) end
Players.PlayerRemoving:Connect(function(player) claiming[player] = nil lastGroupCheck[player] = nil end)
