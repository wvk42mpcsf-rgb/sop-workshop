-- StarterPickCore (v293, assistant, Oct 15 2026): the pure rules behind the first-join starter blessing pick. No services here,
-- so the test can run it as-is. Used by ServerScriptService.StarterPickServer.
-- the owner's call (Oct 15): a new player picks 1 of 3 blessings (Flash, Kangaroo or Tank) and owns it forever.
local Core = {}

Core.STORE = "SOP_Starter_v1" -- NEW, separate DataStore. The main save (SurviveOnPillars_PlayerData_v1) is never touched here.
Core.ORDER = { "Flash", "Kangaroo", "Tank" }
Core.CHOICES = { Flash = true, Kangaroo = true, Tank = true }

function Core.key(userId)
	return "Player_" .. tostring(userId)
end

-- flashReady = ReplicatedStorage.StarterPickLayout.STARTER_FLASH_READY. While false, Flash can't be picked.
function Core.validPick(name, flashReady)
	if name == "Flash" and flashReady ~= true then return false end
	return type(name) == "string" and Core.CHOICES[name] == true
end

-- An existing player owns a blessing besides Default. They skip the pick (see DESIGN.md).
-- v820 (the owner, Nov 8: "remove Default blessing ... whenever a new player joins they should have the choice between the 3 commons"):
-- rounds played / rolls no longer count. Default is gone from the game's views, so anyone who owns ONLY Default (a brand-new save,
-- or an old player who never rolled) gets the 3-commons pick. Nothing in the save is read differently; only this decision changed.
function Core.isExisting(s)
	for name, v in pairs(s.ownedKits or {}) do
		if v and name ~= "Default" then return true end
	end
	return false
end

-- v820: the blessing to equip for a player whose equipped blessing is Default (or missing) but who owns others:
-- the highest rarity they own (ties: the catalogue order). rarityOf(name) -> rank number. Returns nil if they own none.
function Core.bestOwned(ownedKits, rankOf, order)
	local best, bestRank, bestIdx = nil, -1, math.huge
	for name, v in pairs(ownedKits or {}) do
		if v and name ~= "Default" then
			local r = tonumber(rankOf(name)) or 0
			local idx = (order and order[name]) or 999
			if r > bestRank or (r == bestRank and idx < bestIdx) then best, bestRank, bestIdx = name, r, idx end
		end
	end
	return best
end

-- s = { readOk = bool, record = table|nil, ownedKits = {Name = true}, totalRolls = n, roundsPlayed = n }
-- returns "restore", pick  |  "pick"  |  "skip_existing"  |  "skip_readfail"
function Core.decide(s)
	if not s.readOk then return "skip_readfail" end -- never show the picker on a failed read; try again next join
	local rec = s.record
	if type(rec) == "table" and Core.validPick(rec.pick, true) then return "restore", rec.pick end -- a saved pick is always honoured
	if Core.isExisting(s) then return "skip_existing" end
	return "pick"
end

-- UpdateAsync transform: the FIRST pick wins forever; a second pick (another server, a retry) keeps the first one.
function Core.mergeRecord(old, pick, now)
	if type(old) == "table" and Core.validPick(old.pick, true) then return old, old.pick end
	local rec = type(old) == "table" and old or {}
	rec.pick = pick
	rec.t = now
	rec.v = 1
	return rec, pick
end

return Core
