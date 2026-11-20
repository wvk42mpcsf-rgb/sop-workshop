local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local KitManager = require(script.Parent:WaitForChild("KitManager"))
local InventoryManager = require(script.Parent:WaitForChild("InventoryManager"))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))

local RARITY_ORDER = {
	Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythical = 5, Celestial = 6,
}

local KIT_RARITIES = {
	Kangaroo = "Common", Flash = "Common", Tank = "Common",
	Swimmer = "Rare", ["Hot Potato"] = "Rare", Sloth = "Rare",
	Phantom = "Epic", ["Web Shooter"] = "Epic", Builderman = "Epic",
	["Keyboard Warrior"] = "Legendary", Phoenix = "Legendary", Judas = "Legendary",
	Berserker = "Mythical", Infinity = "Mythical", Necromancer = "Mythical",
	Seraph = "Celestial", Chronos = "Celestial",
}

-- v39 (assistant, Oct 10 2026, the owner's call): Epic 50 (was 15), Legendary 100 (new), Mythic 250 (was 80).
-- v255 (the owner, Oct 14 6:32 PM): "celestial shouldnt have a pity ... a mythic pity will always give you a mythic, a legendary pity
-- will always give u a legendary, none more none less ... remove epic pity". So: NO Epic pity (EpicPityCounter is no longer read or
-- written; the saved epicPityCounter field stays in saves, ignored). Legendary pity 100 -> EXACTLY a Legendary, Mythic pity 250 ->
-- EXACTLY a Mythical (evenly among that tier's blessings), Celestial has no pity. Each counter counts rolls since that rarity or better.
local LEGENDARY_PITY_THRESHOLD = 100
local MYTHIC_PITY_THRESHOLD = 250

local function rarityRank(rarity)
	return RARITY_ORDER[rarity] or 0
end

-- v40 (the owner, Oct 10): equipping a blessing no longer touches pity. Only PerformRoll changes the pity counters.

local selectEvent = RS:FindFirstChild("SelectKit")
if not selectEvent then
	selectEvent = Instance.new("RemoteEvent")
	selectEvent.Name = "SelectKit"
	selectEvent.Parent = RS
end
selectEvent.OnServerEvent:Connect(function(player, kitName)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "SelectKit", 6, 5) then return end
	-- v43: no equips mid-round (a mid-round morph replaced the body and the round lost track of the player)
	if player:GetAttribute("InRound") then return end
	if type(kitName) == "string" and #kitName <= 60 and InventoryManager:hasKit(player, kitName) then
		KitManager:setKit(player, kitName)
		-- v250 (review fix): attribute names can't hold spaces, so "Hot Potato" / "Web Shooter" / "Keyboard Warrior" threw here on
		-- every equip and their use count never went up. Same key shape as before for one-word names (Phoenix -> KitUseCount_Phoenix).
		local useKey = "KitUseCount_" .. (string.gsub(tostring(kitName), "[^%w_]", "_"))
		player:SetAttribute(useKey, (tonumber(player:GetAttribute(useKey)) or 0) + 1)
		print("[KitHandler] " .. player.Name .. " selected " .. kitName)
	end
end)

-- Server-authoritative roll pool. Rarer kits MUST have LOWER weight.
-- Weights are relative; drop chance = weight / total. Must match RollUI.Builder.
-- v255 (the owner approved, Oct 14 6:29 PM): weights sum to 100, so weight = % per roll with no luck: tiers COMMON 60 / RARE 24 /
-- EPIC 12 / LEGENDARY 3 / MYTHICAL 0.9 / CELESTIAL 0.1 (was 20/10/5/2/0.5/0.3). The live odds UI is RollUI.RollView (same table).
local KIT_POOL = {
	-- COMMON
	{name = "Kangaroo", rarity = "COMMON", weight = 20},
	{name = "Flash", rarity = "COMMON", weight = 20},
	{name = "Tank", rarity = "COMMON", weight = 20},
	-- RARE
	{name = "Swimmer", rarity = "RARE", weight = 8},
	{name = "Hot Potato", rarity = "RARE", weight = 8},
	{name = "Sloth", rarity = "RARE", weight = 8},
	-- EPIC
	{name = "Phantom", rarity = "EPIC", weight = 4},
	{name = "Web Shooter", rarity = "EPIC", weight = 4},
	{name = "Builderman", rarity = "EPIC", weight = 4},
	-- LEGENDARY
	{name = "Keyboard Warrior", rarity = "LEGENDARY", weight = 1},
	{name = "Phoenix", rarity = "LEGENDARY", weight = 1},
	{name = "Judas", rarity = "LEGENDARY", weight = 1},
	-- MYTHICAL
	{name = "Berserker", rarity = "MYTHICAL", weight = 0.3},
	{name = "Infinity", rarity = "MYTHICAL", weight = 0.3},
	{name = "Necromancer", rarity = "MYTHICAL", weight = 0.3},
	-- CELESTIAL
	{name = "Seraph", rarity = "CELESTIAL", weight = 0.05},
	{name = "Chronos", rarity = "CELESTIAL", weight = 0.05},
}

local RARITY_RANK = {
	COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6,
}

-- Luck (assistant, Oct 2026): SuperLuck keeps its +50% on MYTHICAL/CELESTIAL. The 2x Luck pass (Pass_Luck2x) and the
-- server-wide Global 2x Luck (workspace attribute GlobalLuck2x, set by ServerScriptService.GlobalLuck while an owner
-- is in the server) each double the weight of LEGENDARY, MYTHICAL and CELESTIAL. They stack (both = 4x).
local LUCKY = { LEGENDARY = true, MYTHICAL = true, CELESTIAL = true }
local function luckWeight(player, k)
	local weight = k.weight
	if player and player:GetAttribute("Pass_SuperLuck") and (k.rarity == "MYTHICAL" or k.rarity == "CELESTIAL") then
		weight = weight * 1.5
	end
	if LUCKY[k.rarity] then
		if player and player:GetAttribute("Pass_Luck2x") == true then weight = weight * 2 end
		if workspace:GetAttribute("GlobalLuck2x") == true then weight = weight * 2 end
	end
	return weight
end

-- v934 Luck Orb (assistant, Nov 9 2026; the owner 4:14 PM: "2x luck on their next spin"): the lobby Luck Orb (ServerScriptService.SOPLuckObby)
-- gives ONE charge (player attribute LuckOrbCharge = true, set by the server only). On the next RANDOM roll every rarity above COMMON
-- has its chance doubled and COMMON takes what is left (if doubling would pass 100 %, COMMON goes to 0 and the rest fill 100 %).
-- The roll uses the charge up (LuckOrbCharge -> false; SOPLuckObby saves that). Pity and luck-potion rolls pick an exact tier and leave
-- the charge for the next roll. Pity counters, passes, Global 2x Luck and the weights above are unchanged.
local function rollRandomKit(player)
	local cMul, nMul = 1, 1
	if player and player:GetAttribute("LuckOrbCharge") == true then
		local C, N = 0, 0
		for _, k in ipairs(KIT_POOL) do
			local w = luckWeight(player, k)
			if k.rarity == "COMMON" then C = C + w else N = N + w end
		end
		local T = C + N
		if N > 0 and C > 0 then
			if 2 * N >= T then nMul, cMul = T / N, 0 else nMul, cMul = 2, (T - 2 * N) / C end
		end
		player:SetAttribute("LuckOrbCharge", false)
	end
	local function orbWeight(k) return luckWeight(player, k) * (k.rarity == "COMMON" and cMul or nMul) end
	local total = 0
	for _, k in ipairs(KIT_POOL) do
		local weight = orbWeight(k)
		total = total + weight
	end
	local r = math.random() * total
	local acc = 0
	for _, k in ipairs(KIT_POOL) do
		local weight = orbWeight(k)
		acc = acc + weight
		if r <= acc then return k end
	end
	return KIT_POOL[1]
end

local function rollWithPityServer(player, mythicPity, legendaryPity)
	mythicPity = mythicPity or 0
	legendaryPity = legendaryPity or 0
	-- v255: the highest pity that is due wins (Mythic 250 > Legendary 100). It names ONE exact tier, never "or better".
	local pityRank = nil
	if mythicPity >= MYTHIC_PITY_THRESHOLD then
		pityRank = RARITY_RANK.MYTHICAL
	elseif legendaryPity >= LEGENDARY_PITY_THRESHOLD then
		pityRank = RARITY_RANK.LEGENDARY
	end
	local function candidatesOfRank(rank)
		local c = {}
		for _, k in ipairs(KIT_POOL) do
			if RARITY_RANK[k.rarity] == rank then table.insert(c, k) end
		end
		return c
	end
	local function pickEven(c)
		return c[math.random(1, #c)]
	end
	-- Luck potions (assistant, Oct 10 2026 fix): PotionManager sets RollLuck = "EPIC"/"LEGENDARY"/"MYTHICAL" when a luck potion is used.
	-- v255: a potion now gives EXACTLY its tier (it was "X or better", so a Mythic Potion could hand out a Celestial ~10% of the time).
	-- If a pity of a higher tier is due on the same roll, the pity's tier wins (still exact). Cleared after the roll.
	local luck = player and player:GetAttribute("RollLuck")
	local luckRank = type(luck) == "string" and RARITY_RANK[luck] or nil
	if luckRank then
		player:SetAttribute("RollLuck", nil)
		local c = candidatesOfRank(math.max(luckRank, pityRank or 0))
		if #c > 0 then return pickEven(c) end
	end
	if pityRank then
		local c = candidatesOfRank(pityRank)
		if #c > 0 then return pickEven(c) end
	end
	return rollRandomKit(player)
end

-- Main roll remote: server picks the kit, deducts the roll, and unlocks it.
local performRollFunction = Instance.new("RemoteFunction")
performRollFunction.Name = "PerformRoll"
performRollFunction.Parent = RS
performRollFunction.OnServerInvoke = function(player)
	if not AntiCheat:isSane(player) then return nil end
	if not AntiCheat:rateLimit(player, "PerformRoll", 3, 1) then return nil end
	-- v43: no rolls mid-round (a roll equips, and equipping mid-round broke elimination tracking)
	if player:GetAttribute("InRound") then return nil end
	-- v655 starter picker: pick your first blessing before any roll (StarterPickServer sets StarterPickNeeded)
	if player:GetAttribute("StarterPickNeeded") == true then return nil end

	local rolls = player:GetAttribute("Rolls") or 0
	if rolls <= 0 then return nil end

	player:SetAttribute("Rolls", rolls - 1)
	-- v255: no Epic pity; EpicPityCounter is left exactly as loaded (saved, ignored)
	local mythicPity = (player:GetAttribute("MythicPityCounter") or 0) + 1
	local legendaryPity = (player:GetAttribute("LegendaryPityCounter") or 0) + 1
	player:SetAttribute("MythicPityCounter", mythicPity)
	player:SetAttribute("LegendaryPityCounter", legendaryPity)

	local kit = rollWithPityServer(player, mythicPity, legendaryPity)
	if not kit then return nil end

	-- a hit resets its own counter and every lower one (Mythical/Celestial -> Mythic + Legendary, Legendary -> Legendary).
	-- v255: no Epic counter any more.
	local rank = RARITY_RANK[kit.rarity] or 0
	if rank >= RARITY_RANK.MYTHICAL then
		player:SetAttribute("MythicPityCounter", 0)
		player:SetAttribute("LegendaryPityCounter", 0)
	elseif rank >= RARITY_RANK.LEGENDARY then
		player:SetAttribute("LegendaryPityCounter", 0)
	end

	if not InventoryManager:hasKit(player, kit.name) then
		InventoryManager:addKit(player, kit.name)
	end
	-- v45 (the owner, Oct 10): only auto-equip the rolled kit if it's RARER than the equipped one (or nothing is equipped),
	-- so a Common roll no longer replaces an equipped Celestial.
	local current = KitManager.getKitName and KitManager:getKitName(player) or player:GetAttribute("CurrentKit")
	local currentRank = (current and current ~= "Default" and KIT_RARITIES[current]) and rarityRank(KIT_RARITIES[current]) or 0
	local equipped = false
	if currentRank == 0 or rank > currentRank then
		KitManager:setKit(player, kit.name)
		equipped = true
	end

	local rollSpentHook = script.Parent:FindFirstChild("RollSpent")
	if rollSpentHook then rollSpentHook:Fire(player) end

	return {name = kit.name, rarity = kit.rarity, equipped = equipped}
end

-- Legacy SpendRoll remote kept only for backwards compatibility.
-- New rolls should use PerformRoll so results are server-authoritative.
local spendRollEvent = RS:FindFirstChild("SpendRoll")
if not spendRollEvent then
	spendRollEvent = Instance.new("RemoteEvent")
	spendRollEvent.Name = "SpendRoll"
	spendRollEvent.Parent = RS
end

-- Daily free roll remote
local dailyRollEvent = RS:FindFirstChild("ClaimDailyRoll")
if not dailyRollEvent then
	dailyRollEvent = Instance.new("RemoteEvent")
	dailyRollEvent.Name = "ClaimDailyRoll"
	dailyRollEvent.Parent = RS
end
-- In-flight lock so a rapid double-fire can't pass the date check twice.
local dailyRollClaiming = {}

-- v48 (assistant, Oct 10 2026): the daily +1 is replaced by the Free Rolls panel (InviteRewards: 10 Rolls every 24 h).
-- The remote and the code stay for rollback; set DAILY_ROLL_ENABLED = true to turn the old +1 back on.
local DAILY_ROLL_ENABLED = false
dailyRollEvent.OnServerEvent:Connect(function(player)
	if not DAILY_ROLL_ENABLED then return end
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ClaimDailyRoll", 5, 60) then return end

	local uid = player.UserId
	if dailyRollClaiming[uid] then return end

	local today = os.date("%Y-%m-%d")
	local claimed = player:GetAttribute("DailyRollClaimedDate")
	if claimed == today then return end

	dailyRollClaiming[uid] = true
	-- mark FIRST, then grant
	player:SetAttribute("DailyRollClaimedDate", today)
	player:SetAttribute("Rolls", (player:GetAttribute("Rolls") or 0) + 1)
	dailyRollClaiming[uid] = nil
end)

Players.PlayerRemoving:Connect(function(player)
	dailyRollClaiming[player.UserId] = nil
end)

-- Starter values and saved/default data are owned by DataManager.
-- Do NOT assign coins/rolls/kits here, or saved data can be clobbered.
