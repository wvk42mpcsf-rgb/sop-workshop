-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ReplicatedStorage.IndexQuests (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- IndexQuests v1 (Instinct, Oct 31 2026): the Index "Rewards!" quest tracks, shared by IndexView (client) and IndexQuestHandler (server).
-- One card per track. Claiming a tier shows the next, bigger goal in the same card.
-- Claimed tier count per track lives in the player attribute IndexMilestone_Q_<id> (a number). DataManager already saves and loads
-- every IndexMilestone_ attribute, so no save code changes. Rewards: "cash" (coins, shown to players as Cash) or "rolls".
local Q = {}

local function c(n) return { kind = "cash", amount = n } end
local function r(n) return { kind = "rolls", amount = n } end

Q.Tracks = {
	{ id = "collect", title = "Collector", stat = "blessings", fmt = "Collect %s blessings", pal = "purple",
		goals = { 3, 6, 10, 14, 17 },
		rewards = { c(500), r(5), c(2500), r(15), c(10000) } },
	{ id = "kos", title = "Knockouts", stat = "kos", fmt = "Knock out %s players", pal = "red",
		goals = { 5, 15, 30, 50, 100, 200, 350, 500, 750, 1000 },
		rewards = { c(250), c(500), r(5), c(1500), r(10), c(4000), r(20), c(8000), r(30), c(15000) } },
	{ id = "wins", title = "Champion", stat = "wins", fmt = "Win %s rounds", pal = "gold",
		goals = { 1, 3, 5, 10, 20, 35, 50, 75, 100, 150 },
		rewards = { c(300), r(5), c(1000), r(10), c(3000), r(20), c(6000), r(30), c(12000), r(50) } },
	{ id = "rounds", title = "Survivor", stat = "rounds", fmt = "Play %s rounds", pal = "teal",
		goals = { 5, 10, 25, 50, 100, 200, 350, 500, 750, 1000 },
		rewards = { c(200), c(400), r(5), c(1200), r(10), c(3000), r(15), c(6000), r(25), c(12000) } },
	{ id = "rolls", title = "High Roller", stat = "rolls", fmt = "Roll %s times", pal = "blue",
		goals = { 10, 25, 50, 100, 250, 500, 1000, 2000 },
		rewards = { c(250), r(3), c(750), r(8), c(2500), r(15), c(7500), r(30) } },
	{ id = "time", title = "Dedicated", stat = "time", fmt = "Play for %s", pal = "sky", time = true,
		goals = { 900, 1800, 3600, 7200, 18000, 36000, 86400, 172800, 360000 },
		rewards = { c(200), r(3), c(800), r(8), c(2500), r(15), c(6000), r(25), c(15000) } },
	{ id = "falls", title = "Wipeout", stat = "deaths", fmt = "Get wiped out %s times", pal = "pink",
		goals = { 5, 10, 25, 50, 100, 250, 500, 1000 },
		rewards = { c(150), c(300), r(3), c(1000), r(8), c(3000), r(15), c(8000) } },
}

Q.ById = {}
for _, t in ipairs(Q.Tracks) do
	assert(#t.goals == #t.rewards, "IndexQuests: goals/rewards mismatch in " .. t.id)
	Q.ById[t.id] = t
end

function Q.attr(id) return "IndexMilestone_Q_" .. id end

function Q.tier(player, id)
	local v = tonumber(player:GetAttribute(Q.attr(id))) or 0
	return math.clamp(math.floor(v), 0, #Q.ById[id].goals)
end

local function comma(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return out
end
Q.comma = comma

function Q.timeText(sec)
	if sec >= 3600 then
		local h = sec / 3600
		return (h == math.floor(h) and tostring(h) or string.format("%.1f", h)) .. (h == 1 and " hour" or " hours")
	end
	return tostring(math.floor(sec / 60)) .. " minutes"
end

-- "Knock out 30 players"
function Q.questText(t, goal)
	return string.format(t.fmt, t.time and Q.timeText(goal) or comma(goal))
end

-- "+2,500 Cash" / "+10 Rolls"
function Q.rewardText(rw)
	return "+" .. comma(rw.amount) .. (rw.kind == "rolls" and (rw.amount == 1 and " Roll" or " Rolls") or " Cash")
end

-- stat reader that works on both sides (player attributes replicate; blessings count is passed in)
function Q.statValue(player, t, blessingsOwned)
	if t.stat == "blessings" then return blessingsOwned or 0 end
	if t.stat == "wins" then
		local ls = player:FindFirstChild("leaderstats")
		local w = ls and ls:FindFirstChild("Wins")
		return (w and tonumber(w.Value)) or 0
	end
	local a = ({ kos = "Eliminations", rounds = "RoundsPlayed", rolls = "TotalRolls", time = "GameTime", deaths = "Deaths" })[t.stat]
	return tonumber(a and player:GetAttribute(a)) or 0
end

return Q
