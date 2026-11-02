-- graphics-r1 (10:36 steer, UI Study P2): KOs + Best Streak on the default player list through leaderstats.
local Boot = require("./harness/Boot")

local v = Boot.v
local cases = {}

local function stat(player, name: string): number
	local folder = player:FindFirstChild("leaderstats")
	assert(folder, "leaderstats folder")
	local value = folder:FindFirstChild(name)
	assert(value, `leaderstats.{name}`)
	return value.Value
end

cases["leaderstats: KOs count up, Best Streak keeps the best run, a KO on you resets the streak"] = function(world)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), v(0, 0, -1))
	assert(stat(ava, "KOs") == 0 and stat(ava, "Best Streak") == 0, "starts at zero")
	s.DataService.bumpStat(ava, "Kos", 1)
	s.DataService.bumpStat(ava, "Kos", 1)
	assert(stat(ava, "KOs") == 2 and stat(ava, "Best Streak") == 2, "two in a row")
	s.DataService.bumpStat(ava, "Bonked", 1)
	s.DataService.bumpStat(ava, "Kos", 1)
	assert(stat(ava, "KOs") == 3, "KOs keep counting")
	assert(stat(ava, "Best Streak") == 2, "best streak is kept after a reset")
	s.DataService.bumpStat(ava, "DamageDealt", 40)
	s.DataService.bumpStat(ava, "Kos", 0 / 0)
	assert(stat(ava, "KOs") == 3, "NaN and other stats don't touch the board")
	world.assertClean("leaderstats")
end

return cases
