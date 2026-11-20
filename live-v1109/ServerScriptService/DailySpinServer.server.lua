-- DailySpinServer (assistant, Nov 6 2026, SOP Test): the DAILY FREE SPIN wheel's server. The server decides everything.
-- * one free spin per rolling 24 h per player (Config.CooldownSeconds), saved in its OWN DataStore "SOP_DailySpin_v1"
--   (key "u_<UserId>", value { last = os.time(), streak = 0..7, bonus = n }). DataSaveCore / DataManager are untouched.
-- * v2 streak: a free spin within Config.StreakGraceSeconds (48 h) of the last one is the next day of the streak; day 7 adds
--   Config.StreakBonusSpins bonus spins (used straight away, no cooldown) and the next free spin starts again at day 1.
-- * the claim is an UpdateAsync check-and-set, so two servers (or a double tap) can never both pay out one spin.
-- * prizes go through the existing grant paths: coins -> ServerUtil:addCoins (DailyRewardManager's path),
--   rolls -> the Rolls attribute (InviteRewards' path; DataManager saves it), potion -> PotionManager.AddPotion (its own
--   hook; DataManager saves Potion_<id>), mythic -> InventoryManager:addKit of an unowned Mythical (+ KitManager:setKit
--   when it beats the equipped blessing; DataManager saves the kit list).
-- * the client only gets the slice index back to animate; it reads the attributes DailySpinNext, DailySpinStreak,
--   DailySpinStreakUntil and DailySpinBonus.
-- Testing in Studio (command bar, server side):
--   game.ServerScriptService.DailySpinServer.ResetCooldown:Invoke(game.Players:GetPlayers()[1])          -- spin ready again
--   game.ServerScriptService.DailySpinServer.ResetCooldown:Invoke(game.Players:GetPlayers()[1], 6)       -- ...and on day 6
-- Studio without API access keeps the record in memory only (resets when the test stops).
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")

local Config = require(RS:WaitForChild("DailySpinConfig"))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 10))
local COOLDOWN = tonumber(Config.CooldownSeconds) or 86400
local GRACE = tonumber(Config.StreakGraceSeconds) or (2 * COOLDOWN)
local DAYS = tonumber(Config.StreakDays) or 7
local BONUS = tonumber(Config.StreakBonusSpins) or 1
local IS_STUDIO = RunService:IsStudio()

local InventoryManager, KitManager
task.spawn(function()
	local inv = SSS:WaitForChild("InventoryManager", 30)
	local km = SSS:WaitForChild("KitManager", 30)
	if inv then local ok, m = pcall(require, inv) if ok then InventoryManager = m else warn("[DailySpin] InventoryManager: " .. tostring(m)) end end
	if km then local ok, m = pcall(require, km) if ok then KitManager = m else warn("[DailySpin] KitManager: " .. tostring(m)) end end
end)

local store
do
	local ok, s = pcall(function() return DataStoreService:GetDataStore(Config.DataStoreName or "SOP_DailySpin_v1") end)
	if ok then store = s else warn("[DailySpin] DataStore unavailable: " .. tostring(s)) end
end
local memStore = {} -- Studio fallback only: [userId] = record

local remote = Instance.new("RemoteFunction")
remote.Name = "DailySpinRemote"

-- v742 (owner-approved paid spins, Nov 6): LeaderboardManager's ProcessReceipt grants purchased bonus spins
-- through here so this record stays the single source of truth. Fail-closed: unknown/failed record or a failed
-- save means no grant (the receipt then stays unprocessed, so the buyer is never charged for nothing).
local grantFn = Instance.new("BindableFunction")
grantFn.Name = "GrantBonusSpins"
grantFn.Parent = script
remote.Parent = RS

local resetFn = Instance.new("BindableFunction") -- server-only test hook (Studio command bar / admin)
resetFn.Name = "ResetCooldown"
resetFn.Parent = script

local recs = {} -- [player] = { last, streak, bonus }; nil = not loaded yet
local loadFailed = {}
local inFlight = {}
local lastReq = {}

local function key(player) return "u_" .. player.UserId end
local function norm(d)
	d = type(d) == "table" and d or {}
	return {
		last = tonumber(d.last) or 0,
		streak = math.clamp(math.floor(tonumber(d.streak) or 0), 0, DAYS),
		bonus = math.clamp(math.floor(tonumber(d.bonus) or 0), 0, 99),
		receipts = (function() -- EVERY granted PurchaseId (v743): the durable idempotency key for paid spins.
			-- A map { [purchaseId] = true }, never evicted: a receipt replayed at any later time
			-- (restart, another server, Roblox's at-least-once redelivery) is still recognized.
			local t = type(d.receipts) == "table" and d.receipts or {}
			local out = {}
			for k, v in pairs(t) do
				if type(k) == "number" then out[tostring(v)] = true -- migrate the short-lived array form
				elseif v then out[tostring(k)] = true end
			end
			return out
		end)(),
	}
end
-- full copy INCLUDING the receipts map (the DataStore write must persist it; dropping it here
-- would silently erase idempotency on every write)
local function copy(r)
	local rc = {}
	for k, v in pairs(r.receipts or {}) do rc[k] = v end
	return { last = r.last, streak = r.streak, bonus = r.bonus, receipts = rc }
end

local refreshMythOwned
local function publish(player)
	local r = recs[player]
	if r == nil then return end
	player:SetAttribute("DailySpinNext", r.last + COOLDOWN) -- unix seconds; client compares with GetServerTimeNow()
	player:SetAttribute("DailySpinStreak", r.streak)
	player:SetAttribute("DailySpinStreakUntil", r.last > 0 and (r.last + GRACE) or 0)
	player:SetAttribute("DailySpinBonus", r.bonus)
	refreshMythOwned(player)
end

-- owned Mythical blessings, for the client's per-player numeric odds rows (odds disclosure).
-- Called on publish (join/spin/grant) AND on every client "status" request - the client asks
-- for status when the ODDS popup opens and before any buy prompt, so paid odds are never
-- knowingly shown stale even if another game system granted a blessing mid-session.
function refreshMythOwned(player)
	local ok, owned = pcall(function()
		local t = {}
		for _, name in ipairs(Config.MythicalBlessings or {}) do
			if InventoryManager and InventoryManager:hasKit(player, name) then t[#t + 1] = name end
		end
		return t
	end)
	if ok then player:SetAttribute("DailySpinMythOwned", table.concat(owned, ",")) end
end

local function useMemory() return IS_STUDIO and (store == nil or loadFailed.studioNoApi) end

local function load(player)
	if useMemory() then
		recs[player] = norm(memStore[player.UserId])
		publish(player)
		return
	end
	for attempt = 1, 3 do
		local ok, data = pcall(function() return store:GetAsync(key(player)) end)
		if ok then
			recs[player] = norm(data)
			loadFailed[player] = nil
			publish(player)
			return
		end
		warn("[DailySpin] load failed (" .. attempt .. "): " .. tostring(data))
		if IS_STUDIO and tostring(data):find("API") then loadFailed.studioNoApi = true return load(player) end
		task.wait(2 * attempt)
	end
	loadFailed[player] = true -- no spin until the record can be read (never pay out on an unknown clock)
end

local function pick()
	local total = 0
	for _, r in ipairs(Config.Rewards) do total += math.max(0, tonumber(r.weight) or 0) end
	if total <= 0 then return 1 end
	local roll = Random.new():NextNumber(0, total)
	local acc = 0
	for i, r in ipairs(Config.Rewards) do
		acc += math.max(0, tonumber(r.weight) or 0)
		if roll < acc then return i end
	end
	return #Config.Rewards
end

local function potionHook()
	local pm = SSS:FindFirstChild("PotionManager")
	local fn = pm and pm:FindFirstChild("AddPotion")
	return (fn and fn:IsA("BindableFunction")) and fn or nil
end

local function canGrant(player, r)
	if r.kind == "coins" then
		local stat = ServerUtil:getStat(player, "Coins")
		return stat ~= nil and stat:IsA("IntValue")
	elseif r.kind == "rolls" then
		return true
	elseif r.kind == "potion" then
		return type(r.potion) == "string" and potionHook() ~= nil
	elseif r.kind == "mythic" then
		return InventoryManager ~= nil
	elseif r.kind == "blessing" then -- one named blessing (the wheel's Judas slice); same addKit path as mythic
		return InventoryManager ~= nil and type(r.blessing) == "string"
	end
	return false
end

local function addRolls(player, n)
	player:SetAttribute("Rolls", (tonumber(player:GetAttribute("Rolls")) or 0) + n)
	return true
end

-- returns ok, label shown on the result card, extra fields for the client
local function grant(player, r)
	local amount = math.max(1, math.floor(tonumber(r.amount) or 1))
	if r.kind == "coins" then
		return ServerUtil:addCoins(player, amount), r.label
	elseif r.kind == "rolls" then
		return addRolls(player, amount), r.label
	elseif r.kind == "potion" then
		local ok, res = pcall(function() return potionHook():Invoke(player, r.potion, amount) end)
		return ok and res == true, r.label
	elseif r.kind == "mythic" then
		local unowned = {}
		for _, name in ipairs(Config.MythicalBlessings or {}) do
			if not InventoryManager:hasKit(player, name) then table.insert(unowned, name) end
		end
		if #unowned == 0 then
			local n = math.max(1, math.floor(tonumber(Config.FallbackRolls) or 10))
			return addRolls(player, n), "+" .. n .. " Rolls (you own every Mythical!)", { fallback = true }
		end
		local name = unowned[Random.new():NextInteger(1, #unowned)]
		local ok = pcall(function() InventoryManager:addKit(player, name) end)
		if not ok or not InventoryManager:hasKit(player, name) then return false end
		local equipped = false
		if KitManager then
			pcall(function()
				local current = (KitManager.getKitName and KitManager:getKitName(player)) or player:GetAttribute("CurrentKit")
				local rank = (current == nil or current == "Default") and 0 or (Config.BlessingRank or {})[current]
				if rank ~= nil and rank < 5 then KitManager:setKit(player, name) equipped = true end
			end)
		end
		print("[DailySpin] " .. player.Name .. " won the Mythical blessing " .. name)
		return true, name, { blessing = name, equipped = equipped }
	elseif r.kind == "blessing" then
		-- one named blessing (Judas). Duplicate rule mirrors KitHandler's roll system exactly (its owner-built
		-- rule for a roll landing on an owned blessing): hasKit guard, no duplicate grant, spin consumed.
		-- No compensation payout is invented here; if the owner wants a dup payout that is a separate decision.
		local name = r.blessing
		if InventoryManager:hasKit(player, name) then
			return true, r.label or name, { blessing = name, owned = true }
		end
		local ok = pcall(function() InventoryManager:addKit(player, name) end)
		if not ok or not InventoryManager:hasKit(player, name) then return false end
		local equipped = false
		if KitManager then
			pcall(function()
				local current = (KitManager.getKitName and KitManager:getKitName(player)) or player:GetAttribute("CurrentKit")
				local rank = (current == nil or current == "Default") and 0 or (Config.BlessingRank or {})[current]
				local newRank = (Config.BlessingRank or {})[name]
				if rank ~= nil and newRank ~= nil and rank < newRank then KitManager:setKit(player, name) equipped = true end
			end)
		end
		print("[DailySpin] " .. player.Name .. " won the blessing " .. name)
		return true, r.label or name, { blessing = name, equipped = equipped }
	end
	return false
end

local function left(player)
	local r = recs[player]
	if r == nil then return nil end
	return math.max(0, r.last + COOLDOWN - os.time())
end

-- the claim rule, one place: returns the new record and how the spin was paid ("free" / "bonus"), or nil
local function nextRecord(old, now)
	-- receipts always carried through: any write that dropped them would silently erase
	-- paid-spin idempotency (a redelivered receipt would then double-grant)
	if now - old.last >= COOLDOWN then
		local streak = (old.last > 0 and now - old.last <= GRACE and old.streak < DAYS) and (old.streak + 1) or 1
		local bonus = old.bonus
		local gotBonus = false
		if streak >= DAYS then bonus += BONUS gotBonus = true end
		return { last = now, streak = streak, bonus = bonus, receipts = old.receipts }, "free", gotBonus
	elseif old.bonus > 0 then
		return { last = old.last, streak = old.streak, bonus = old.bonus - 1, receipts = old.receipts }, "bonus", false
	end
	return nil
end

-- atomically claim a spin; returns new record, how, gotBonus, prev record   (nil on a DataStore error, false = none)
local function claim(player, now)
	if useMemory() then
		local old = norm(memStore[player.UserId])
		local new, how, gotBonus = nextRecord(old, now)
		if not new then return false, nil, nil, old end
		memStore[player.UserId] = new
		return new, how, gotBonus, old
	end
	local new, how, gotBonus, prev
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function(raw)
			prev = norm(raw)
			new, how, gotBonus = nextRecord(prev, now)
			if not new then return nil end -- nil = no write
			return copy(new)
		end)
	end)
	if not ok then warn("[DailySpin] claim failed: " .. tostring(err)) return nil end
	if not new then return false, nil, nil, prev end
	return new, how, gotBonus, prev
end

local function unclaim(player, prev, claimed)
	-- the prize could not be paid: put the clock / streak back the way it was.
	-- v8 fix (Nov 7 review): the old version wrote `prev` back blindly, so a paid Spin1/Spin10 grant that landed between
	-- the claim and this rollback (GrantBonusSpins, another server) lost its bonus spins AND its receipt id (a
	-- redelivered receipt would then grant again). Now the rollback reads the CURRENT record: every receipt in it is
	-- kept, and only the bonus spin this claim used (or added on day 7) is undone.
	local function merged(raw)
		local cur = norm(raw)
		local out = copy(prev)
		for k, v in pairs(cur.receipts) do out.receipts[k] = v end
		local delta = claimed and (cur.bonus - claimed.bonus) or 0 -- bonus spins granted since the claim
		out.bonus = math.clamp(prev.bonus + math.max(0, delta), 0, 99)
		return out
	end
	if useMemory() then memStore[player.UserId] = merged(memStore[player.UserId]) return memStore[player.UserId] end
	local final
	pcall(function() store:UpdateAsync(key(player), function(raw) final = merged(raw) return final end) end)
	return final
end

local function status(player)
	refreshMythOwned(player) -- live ownership check: the popup/buy flow asks status first
	local r = recs[player]
	return { ok = true, left = left(player), streak = r and r.streak, bonus = r and r.bonus,
		mythOwned = tostring(player:GetAttribute("DailySpinMythOwned") or "") }
end

remote.OnServerInvoke = function(player, action)
	if action == "status" then return status(player) end
	if action ~= "spin" then return { ok = false, message = "bad request" } end
	-- rate limit + one at a time
	local t = os.clock()
	if lastReq[player] and t - lastReq[player] < 1 then return { ok = false, message = "slow down" } end
	lastReq[player] = t
	if inFlight[player] then return { ok = false, message = "already spinning" } end
	if not player:GetAttribute("DataLoaded") then return { ok = false, message = "loading your data, try again in a moment" } end
	if player:GetAttribute("InRound") == true then return { ok = false, message = "spin in the lobby" } end
	if player:GetAttribute("StarterPickNeeded") == true then return { ok = false, message = "pick your first blessing first" } end
	if loadFailed[player] then task.spawn(load, player) return { ok = false, message = "couldn't reach the server, try again soon" } end
	local l = left(player)
	if l == nil then return { ok = false, message = "loading, try again in a moment" } end
	if l > 0 and (recs[player].bonus or 0) <= 0 then return { ok = false, left = l, message = "next free spin soon" } end

	inFlight[player] = true
	local result
	local ok, err = pcall(function()
		local idx = pick()
		local r = Config.Rewards[idx]
		if not canGrant(player, r) then result = { ok = false, message = "rewards not ready yet, try again in a moment" } return end
		local now = os.time()
		local new, how, gotBonus, prev = claim(player, now)
		if new == nil then result = { ok = false, message = "couldn't reach the server, try again soon" } return end
		if new == false then
			if prev then recs[player] = prev end
			publish(player)
			result = { ok = false, left = left(player), message = "already used today's spin" }
			return
		end
		local paid, label, extra = grant(player, r)
		if not paid then
			local back = unclaim(player, prev, new)
			recs[player] = back and norm(back) or prev
			publish(player)
			result = { ok = false, message = "spin failed, try again" }
			return
		end
		recs[player] = new
		publish(player)
		result = { ok = true, index = idx, label = label or r.label, how = how, streak = new.streak,
			bonusGranted = gotBonus, bonus = new.bonus, left = left(player) }
		if type(extra) == "table" then for k, v in pairs(extra) do result[k] = v end end
	end)
	inFlight[player] = nil
	if not ok then warn("[DailySpin] spin error: " .. tostring(err)) return { ok = false, message = "spin failed, try again" } end
	return result
end

grantFn.OnInvoke = function(player, n, receiptId)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then return false end
	n = math.floor(tonumber(n) or 0)
	if n < 1 or n > 99 then return false end
	receiptId = tostring(receiptId or "")
	if receiptId == "" then return false end
	if loadFailed[player] then return false end
	if recs[player] == nil then return false end
	local new, already
	if useMemory() then
		new = norm(memStore[player.UserId])
		if new.receipts[receiptId] then already = true end
		if not already then
			new.bonus = math.clamp(new.bonus + n, 0, 99)
			new.receipts[receiptId] = true
			memStore[player.UserId] = copy(new)
		end
	else
		local ok, err = pcall(function()
			store:UpdateAsync(key(player), function(raw)
				-- pure transform (no side effects): UpdateAsync may re-run it internally on
				-- conflict, and re-running only recomputes the same record. Dedup + grant land
				-- in ONE atomic write, so a redelivered receipt can never double-grant.
				new = norm(raw)
				if new.receipts[receiptId] then already = true return nil end -- granted before: no second write, no double grant
				new.bonus = math.clamp(new.bonus + n, 0, 99)
				new.receipts[receiptId] = true
				local out = copy(new)
				-- fail closed before the record could outgrow the 4MB DataStore value limit
				-- (each receipt ~45 bytes; ~80k purchases fit - unreachable in practice, but
				-- better a retried purchase than a silent lost-grant write failure)
				local encOk, enc = pcall(function() return HttpService:JSONEncode(out) end)
				if not encOk or #enc > 3800000 then new = nil return nil end
				return out
			end)
		end)
		if not ok then warn("[DailySpin] grant failed: " .. tostring(err)) return false end
		if not already and not new then warn("[DailySpin] grant failed: no write") return false end
	end
	if not already then recs[player] = new publish(player) end
	return true
end

resetFn.OnInvoke = function(player, streak)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then return false end
	local r = norm(recs[player])
	-- spin ready now; an optional streak puts the player on that day (last spin 24 h ago so the streak stays alive)
	if tonumber(streak) then
		r.streak = math.clamp(math.floor(tonumber(streak)), 0, DAYS)
		r.last = r.streak > 0 and (os.time() - COOLDOWN) or 0
	else
		r.last = r.streak > 0 and (os.time() - COOLDOWN) or 0
	end
	if useMemory() then memStore[player.UserId] = copy(r) else
		local ok = pcall(function() store:SetAsync(key(player), copy(r)) end)
		if not ok then return false end
	end
	recs[player] = r
	publish(player)
	return true
end

Players.PlayerAdded:Connect(function(p) task.spawn(load, p) end)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(load, p) end
Players.PlayerRemoving:Connect(function(p)
	recs[p] = nil loadFailed[p] = nil inFlight[p] = nil lastReq[p] = nil
end)
