-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ServerScriptService.StarterPickServer.StarterPickCore (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- StarterPickCore (v293, Tab, Oct 15 2026): the pure rules behind the first-join starter blessing pick. No services here,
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

-- An existing player already played, rolled or owns a blessing besides Default. They skip the pick (see DESIGN.md).
function Core.isExisting(s)
	if (tonumber(s.totalRolls) or 0) > 0 then return true end
	if (tonumber(s.roundsPlayed) or 0) > 0 then return true end
	for name, v in pairs(s.ownedKits or {}) do
		if v and name ~= "Default" then return true end
	end
	return false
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
