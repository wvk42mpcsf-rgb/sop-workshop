-- test_economy.luau (FOR TAB) - regression cases for the Nov 10 round economy.
-- Loads the REAL EconomyNov10.lua + SOPEconomyNov10Server.lua from an extracted place
-- tree and drives whole round scenarios (start, eliminations, leavers, bots, draws)
-- against mocked Roblox services. Asserts exactly who gets paid what.
--
-- Run:  lune run tools_for_tab/regression/test_economy.luau [path/to/extracted/ServerScriptService]
-- (default path: extracted/ServerScriptService under the current directory - the layout
-- sync/extract_scripts.luau writes). No Roblox, no game install, no place changes.
--
-- Coverage: placement pay (2nd/3rd), play pay (moved 10+ studs), draw pay (90 s+),
-- leaver counted-out-but-not-paid, last-two-out-together both get 2nd, bots counted
-- for placement but never paid, switch off = nothing pays, <2 fighters = nothing pays.
-- NOT covered here: CoinHandler's 15 s KO cash window (different script), RoundSystem's
-- own winner 100 (different script), DataManager saving.

local luau = require("@lune/luau")
local fs = require("@lune/fs")
local process = require("@lune/process")

local DIR = process.args[1] or "extracted/ServerScriptService"
local econSrc = fs.readFile(DIR .. "/EconomyNov10.lua")
local serverSrc = fs.readFile(DIR .. "/SOPEconomyNov10Server.lua")

-- ===== virtual clock + cooperative task scheduler (mirrors task.spawn/task.wait) =====
local sched
local function newSched()
	sched = { now = 0, queue = {} }
end
local function advance(seconds)
	local target = sched.now + seconds
	while true do
		-- pick the due coroutine with the earliest wake at or below target
		local bestI, best
		for i, job in sched.queue do
			if job.wake <= target and (not best or job.wake < best.wake) then
				bestI, best = i, job
			end
		end
		if not best then
			sched.now = target
			return
		end
		table.remove(sched.queue, bestI)
		sched.now = math.max(sched.now, best.wake)
		local ok, wake = coroutine.resume(best.co)
		if not ok then
			error("script coroutine failed: " .. tostring(wake))
		end
		if coroutine.status(best.co) ~= "dead" then
			best.wake = wake or sched.now
			table.insert(sched.queue, best)
		end
	end
end

-- ===== tiny vector mock (subtraction + Magnitude, all the economy reads) =====
local Vec
Vec = function(x)
	return setmetatable({ x = x }, {
		__sub = function(a, b)
			local d = math.abs(a.x - b.x)
			return { Magnitude = d }
		end,
	})
end

-- ===== instance mocks =====
local function isInst(v)
	return type(v) == "table" and v._isInstance == true
end

local function bindable(name)
	local listeners = {}
	return {
		Name = name,
		_isInstance = true,
		IsA = function(_, c) return c == "BindableEvent" end,
		Event = { Connect = function(_, f) table.insert(listeners, f) end },
		Fire = function(_, ...) for _, f in ipairs(listeners) do f(...) end end,
	}
end

local function boolValue(name, v)
	return {
		Name = name,
		Value = v,
		_isInstance = true,
		IsA = function(_, c) return c == "BoolValue" end,
	}
end

local function mkPlayer(name)
	local p = {
		Name = name,
		_isInstance = true,
		_attrs = {},
		_sigs = {},
		IsA = function(_, c) return c == "Player" end,
	}
	function p:GetAttribute(k) return self._attrs[k] end
	function p:SetAttribute(k, v)
		self._attrs[k] = v
		if self._sigs[k] then
			for _, f in ipairs(self._sigs[k]) do f() end
		end
	end
	function p:GetAttributeChangedSignal(k)
		return { Connect = function(_, f)
			self._sigs[k] = self._sigs[k] or {}
			table.insert(self._sigs[k], f)
		end }
	end
	function p:setPos(x)
		self.Character = { FindFirstChild = function(_, n)
			if n == "HumanoidRootPart" then return { Position = Vec(x) } end
		end }
	end
	return p
end

local function mkBot(name)
	return {
		Name = name,
		_isInstance = true,
		IsA = function(_, c) return c == "Model" end,
		GetAttribute = function(_, k) if k == "IsBot" then return true end end,
		FindFirstChildOfClass = function(_, c) if c == "Humanoid" then return { Health = 100 } end end,
	}
end

-- ===== one fresh world per scenario: services + real scripts loaded into them =====
local function newWorld(opts)
	newSched()
	local G = {}
	local payments = {} -- {playerName, amount} exactly as ServerUtil:addCoins received them

	local addedCbs, removedCbs = {}, {}
	local playersSvc = {
		_isInstance = true,
		_list = {},
		PlayerAdded = { Connect = function(_, f) table.insert(addedCbs, f) end },
		PlayerRemoving = { Connect = function(_, f) table.insert(removedCbs, f) end },
		GetPlayers = function(self) return self._list end,
	}

	local function addPlayer(p)
		p.Parent = playersSvc
		table.insert(playersSvc._list, p)
		for _, f in ipairs(addedCbs) do f(p) end
	end
	local function removePlayer(p)
		for _, f in ipairs(removedCbs) do f(p) end -- fired while still parented, like Roblox
		p.Parent = nil
		for i, q in ipairs(playersSvc._list) do
			if q == p then table.remove(playersSvc._list, i) break end
		end
	end

	local roundState, playerElim, roundWon, botOut =
		bindable("RoundStateEvent"), bindable("PlayerEliminated"), bindable("RoundWon"), bindable("BotEliminated")

	local serverUtil = {
		addCoins = function(_, plr, n)
			table.insert(payments, { plr.Name, n })
			return true
		end,
	}
	local knockTag = { age = nil } -- set .age to simulate a recent hit on every query
	function knockTag:lastKnockAge() return self.age end

	local sss = {
		_isInstance = true,
		_kids = {
			RoundStateEvent = roundState,
			PlayerEliminated = playerElim,
			RoundWon = roundWon,
			Necromancer = {
				FindFirstChild = function(_, n) if n == "BotEliminated" then return botOut end end,
				WaitForChild = function(_, n) if n == "BotEliminated" then return botOut end end,
			},
			EconomyNov10 = { _mod = "EconomyNov10" },
			ServerUtil = { _mod = "ServerUtil" },
			KnockTag = { _mod = "KnockTag" },
		},
	}
	function sss:FindFirstChild(n) return self._kids[n] end
	function sss:WaitForChild(n) return self._kids[n] end

	local botsFolder = { _isInstance = true, _list = {} }
	function botsFolder:GetChildren() return self._list end
	local workspaceSvc = {
		_isInstance = true,
		FindFirstChild = function(_, n) if n == "Bots" then return botsFolder end end,
	}

	local switch = boolValue("EconomyNov10", opts.switchOn ~= false)
	local rsSvc = {
		_isInstance = true,
		FindFirstChild = function(_, n) if n == "EconomyNov10" then return switch end end,
	}

	local econMod -- assigned after env is built; the require closure reads it lazily
	local env = {
		pairs = pairs, ipairs = ipairs, type = type, tostring = tostring,
		table = table, math = math, pcall = pcall, print = print, warn = warn,
		typeof = function(v) if isInst(v) then return "Instance" end return type(v) end,
		os = { clock = function() return sched.now end },
		task = {
			spawn = function(f) table.insert(sched.queue, { co = coroutine.create(f), wake = sched.now }) end,
			wait = function(n) return coroutine.yield(sched.now + (n or 0)) end,
		},
		game = { GetService = function(_, n)
			if n == "Players" then return playersSvc end
			if n == "ServerScriptService" then return sss end
			if n == "Workspace" then return workspaceSvc end
			if n == "ReplicatedStorage" then return rsSvc end
		end },
		_G = G,
		require = function(m)
			if m._mod == "EconomyNov10" then
				return econMod
			elseif m._mod == "ServerUtil" then
				return serverUtil
			elseif m._mod == "KnockTag" then
				if opts.noKnockTag then error("no KnockTag") end
				return knockTag
			end
			error("unexpected require")
		end,
	}

	-- lune quirk: luau.load only honors `environment` at host level, not when called from
	-- inside a running chunk - so the module loads here, BEFORE the server chunk runs.
	econMod = assert(luau.load(econSrc, { environment = env, injectGlobals = false, debugName = "EconomyNov10" }))()
	assert(luau.load(serverSrc, { environment = env, injectGlobals = false, debugName = "SOPEconomyNov10Server" }))()
	advance(0.1) -- let the task.spawn listener hooks connect

	return {
		G = G, payments = payments, switch = switch,
		addPlayer = addPlayer, removePlayer = removePlayer,
		addBot = function(b) table.insert(botsFolder._list, b) end,
		roundStart = function() roundState:Fire("RoundStart") end,
		intermission = function() roundState:Fire("Intermission") end,
		playerOut = function(p) -- the RoundSystem order: InRound=false, then Losses+1
			p:SetAttribute("InRound", false)
			p:SetAttribute("Losses", (p:GetAttribute("Losses") or 0) + 1)
		end,
		botOut = function(b) botOut:Fire(b) end,
		elim = function(victim, knocker) playerElim:Fire(victim, knocker) end,
		won = function(p) roundWon:Fire(p) end,
		advance = advance,
		knockTag = knockTag,
	}
end

-- ===== assertion helpers =====
local failures = 0
local function paidFor(w, name)
	local total = 0
	for _, r in w.G.SOPEconomyNov10.paid do
		if r[1] == name then total += r[3] end
	end
	return total
end
local function paidKey(w, name, key)
	for _, r in w.G.SOPEconomyNov10.paid do
		if r[1] == name and r[2] == key then return r[3] end
	end
	return 0
end
local function check(cond, msg)
	if cond then
		print("  ok - " .. msg)
	else
		failures += 1
		print("  FAIL - " .. msg)
	end
end
local function joinPaid(w)
	local out = {}
	for _, r in w.G.SOPEconomyNov10.paid do
		table.insert(out, r[1] .. " " .. r[2] .. " " .. tostring(r[3]))
	end
	return table.concat(out, " | ")
end

-- joiners: players enter (InRound) before GO!, everyone "moves" 20 studs in the first seconds
local function joinRound(w, names)
	local ps = {}
	for _, n in ipairs(names) do
		local p = mkPlayer(n)
		p:setPos(0)
		p:SetAttribute("InRound", true)
		w.addPlayer(p)
		ps[n] = p
	end
	w.roundStart()
	for _, p in pairs(ps) do p:setPos(20) end
	w.advance(2)
	return ps
end

-- S1: normal 4-player round -> 3rd 25, 2nd 50, everyone (incl. winner) play 10, winner no economy placement
print("S1 normal 4-player round")
do
	local w = newWorld({})
	local ps = joinRound(w, { "P1", "P2", "P3", "P4" })
	w.playerOut(ps.P4) -- place 4
	w.playerOut(ps.P3) -- place 3
	w.playerOut(ps.P2) -- place 2
	w.won(ps.P1)
	w.intermission()
	check(paidKey(w, "P3", "3RD") == 25, "P3 got 3RD 25 (" .. joinPaid(w) .. ")")
	check(paidKey(w, "P2", "2ND") == 50, "P2 got 2ND 50")
	check(paidKey(w, "P4", "2ND") == 0 and paidKey(w, "P4", "3RD") == 0, "P4 (place 4) got no placement cash")
	check(paidKey(w, "P1", "PLAY") == 10, "winner still got PLAY 10 from the economy (the 100 is RoundSystem's, outside this script)")
	check(paidKey(w, "P1", "2ND") == 0 and paidKey(w, "P1", "WIN") == 0, "economy paid the winner no placement/win cash")
	check(paidKey(w, "P4", "PLAY") == 10, "place 4 still got PLAY 10")
end

-- S2: leaver mid-round counts as out for placement but is paid nothing
print("S2 leaver mid-round")
do
	local w = newWorld({})
	local ps = joinRound(w, { "P1", "P2", "P3", "P4" })
	w.removePlayer(ps.P2) -- place 4, unpaid
	w.playerOut(ps.P3) -- place 3
	w.playerOut(ps.P4) -- place 2
	w.won(ps.P1)
	w.intermission()
	check(paidFor(w, "P2") == 0, "leaver paid nothing (" .. joinPaid(w) .. ")")
	check(paidKey(w, "P3", "3RD") == 25, "the out after the leaver still lands on 3RD")
	check(paidKey(w, "P4", "2ND") == 50, "and the next on 2ND")
end

-- S3: last two go out together -> both get 2nd, nobody gets 1st from the economy
print("S3 last two out together")
do
	local w = newWorld({})
	local ps = joinRound(w, { "P1", "P2" })
	w.playerOut(ps.P2) -- place 2
	w.playerOut(ps.P1) -- place 1, paid as 2ND by design
	w.intermission()
	check(paidKey(w, "P2", "2ND") == 50, "first of the pair got 2ND 50")
	check(paidKey(w, "P1", "2ND") == 50, "second of the pair also got 2ND 50")
	check(paidKey(w, "P1", "WIN") == 0 and paidKey(w, "P2", "WIN") == 0, "no win segment")
end

-- S4: draw after 90+ s with 2 survivors -> both DRAW 50 + PLAY 10
print("S4 draw")
do
	local w = newWorld({})
	local ps = joinRound(w, { "P1", "P2" })
	w.advance(95)
	w.intermission()
	check(paidKey(w, "P1", "DRAW") == 50 and paidKey(w, "P2", "DRAW") == 50, "both survivors got DRAW 50 (" .. joinPaid(w) .. ")")
	check(paidKey(w, "P1", "PLAY") == 10, "plus PLAY 10")
end

-- S4b: a short round (under 90 s) with 2 survivors is NOT a draw -> play cash only
print("S4b short round, no draw")
do
	local w = newWorld({})
	joinRound(w, { "P1", "P2" })
	w.advance(30)
	w.intermission()
	check(paidKey(w, "P1", "DRAW") == 0 and paidKey(w, "P2", "DRAW") == 0, "no draw cash before 90 s")
	check(paidKey(w, "P1", "PLAY") == 10, "play cash still paid")
end

-- S5: switch off -> nothing new pays at all
print("S5 switch off")
do
	local w = newWorld({ switchOn = false })
	local ps = joinRound(w, { "P1", "P2" })
	w.playerOut(ps.P2)
	w.won(ps.P1)
	w.intermission()
	check(#w.payments == 0 and #w.G.SOPEconomyNov10.paid == 0, "zero payments with EconomyNov10 off (" .. joinPaid(w) .. ")")
end

-- S6: bots count for placement, never get paid, and never block a player's 2nd
print("S6 bots in the order")
do
	local w = newWorld({})
	-- real flow: bots exist in Workspace.Bots BEFORE RoundStart fires (RoundSystem:500-501 -> :565)
	local b1, b2 = mkBot("B1"), mkBot("B2")
	w.addBot(b1)
	w.addBot(b2)
	local ps = joinRound(w, { "P1", "P2" })
	w.botOut(b2) -- place 4
	w.botOut(b1) -- place 3
	w.playerOut(ps.P2) -- place 2
	w.won(ps.P1)
	w.intermission()
	check(paidFor(w, "B1") == 0 and paidFor(w, "B2") == 0, "bots paid nothing")
	check(paidKey(w, "P2", "2ND") == 50, "P2 lands on 2ND with two bots out before (" .. joinPaid(w) .. ")")
	check(paidKey(w, "P2", "3RD") == 0, "P2 did NOT fall to 3RD (bots counted in the order)")
end

-- S7: fewer than 2 fighters -> nothing new pays
print("S7 solo round")
do
	local w = newWorld({})
	local ps = joinRound(w, { "P1" })
	w.playerOut(ps.P1)
	w.intermission()
	check(#w.G.SOPEconomyNov10.paid == 0, "solo round pays nothing")
end

-- S8: play-cash rules - AFK gets nothing; a knock counts as playing even without moving
print("S8 play-cash rules")
do
	local w = newWorld({})
	local function join(n, afk)
		local p = mkPlayer(n)
		p:setPos(0)
		p:SetAttribute("InRound", true)
		if afk then p:SetAttribute("AFKMode", true) end
		w.addPlayer(p)
		return p
	end
	local p1 = join("P1") -- moves
	local p2 = join("P2", true) -- AFK, never moves
	local p3 = join("P3") -- never moves, but knocks someone
	local p4 = join("P4") -- the knock victim
	w.roundStart()
	p1:setPos(20)
	w.advance(2)
	w.elim(p4, p3) -- P3 knocked P4
	w.intermission() -- everyone still alive; short round, so no draw cash, just play cash
	check(paidKey(w, "P1", "PLAY") == 10, "mover got PLAY 10")
	check(paidFor(w, "P2") == 0, "AFK player got nothing (" .. joinPaid(w) .. ")")
	check(paidKey(w, "P3", "PLAY") == 10, "knocker who never moved still got PLAY 10")
	check(paidKey(w, "P1", "DRAW") == 0, "short round: no draw cash")
end

if failures == 0 then
	print("ALL ECONOMY REGRESSION CASES PASSED")
else
	print(failures .. " FAILURE(S)")
	process.exit(1)
end
