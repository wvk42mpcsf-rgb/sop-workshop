-- test_ko_window.luau (FOR TAB) - regression cases for the Nov 10 KO cash window.
-- Loads the REAL CoinHandler.lua + EconomyNov10.lua from an extracted place tree and
-- fires PlayerEliminated events against mocked services, asserting who gets KO cash.
--
-- Run:  lune run tools_for_tab/regression/test_ko_window.luau [path/to/extracted/ServerScriptService]
-- No Roblox, no game install, no place changes.
--
-- Coverage (all with the EconomyNov10 switch ON unless the case says otherwise):
--   hit inside the 15 s window pays 50; hit older than 15 s pays nothing;
--   unknown hit age pays (documented "as before"); bot victims count the same;
--   switch off = the old unconditional 50; pass math (DoubleCoins x2, VIP x1.5, both);
--   KnockTag module absent = paid; self-knock and no-knocker never pay.
-- NOT covered: leaderstats creation on PlayerAdded (v1000 behavior, unchanged),
-- kill credit (kill feed / Eliminations / quest / BP XP - explicitly not this script).

local luau = require("@lune/luau")
local fs = require("@lune/fs")
local process = require("@lune/process")

local DIR = process.args[1] or "extracted/ServerScriptService"
local econSrc = fs.readFile(DIR .. "/EconomyNov10.lua")
local coinSrc = fs.readFile(DIR .. "/CoinHandler.lua")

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

local function mkPlayer(name)
	local p = { Name = name, UserId = 0, _isInstance = true, _attrs = {} }
	function p:IsA(c) return c == "Player" end
	function p:GetAttribute(k) return self._attrs[k] end
	function p:SetAttribute(k, v) self._attrs[k] = v end
	return p
end

local function mkBot(name)
	return {
		Name = name,
		_isInstance = true,
		IsA = function(_, c) return c == "Model" end,
		GetAttribute = function() return nil end,
	}
end

local function newWorld(opts)
	local payments = {} -- {playerName, amount}
	local playerElim = bindable("PlayerEliminated")
	local switch = { _isInstance = true, Value = opts.switchOn ~= false,
		IsA = function(_, c) return c == "BoolValue" end }
	local serverUtil = {
		addCoins = function(_, plr, n) table.insert(payments, { plr.Name, n }) return true end,
	}
	-- KnockTag mock: ages[victim] = seconds since last hit (nil = unknown)
	local ages = opts.ages or {}
	local knockTag = {}
	function knockTag:lastKnockAge(victim) return ages[victim] end

	local sss = {
		_kids = {
			PlayerEliminated = playerElim,
			ServerUtil = { _mod = "ServerUtil" },
			KnockTag = { _mod = "KnockTag" },
			EconomyNov10 = { _mod = "EconomyNov10" },
		},
	}
	function sss:FindFirstChild(n) return self._kids[n] end
	function sss:WaitForChild(n) return self._kids[n] end
	local rsSvc = { FindFirstChild = function(_, n) if n == "EconomyNov10" then return switch end end }
	local playersSvc = {
		PlayerAdded = { Connect = function() end }, -- leaderstats path intentionally not exercised
		PlayerRemoving = { Connect = function() end },
	}

	local econMod -- assigned before the server chunk runs; require reads it lazily
	local env = {
		pairs = pairs, ipairs = ipairs, type = type, tostring = tostring,
		table = table, math = math, pcall = pcall, print = print, warn = warn,
		typeof = function(v) if isInst(v) then return "Instance" end return type(v) end,
		os = { clock = function() return 1000 end },
		task = { spawn = function(f) f() end, wait = function() end },
		game = { GetService = function(_, n)
			if n == "Players" then return playersSvc end
			if n == "ServerScriptService" then return sss end
			if n == "ReplicatedStorage" then return rsSvc end
		end },
		_G = {},
		require = function(m)
			if m._mod == "EconomyNov10" then return econMod end
			if m._mod == "ServerUtil" then return serverUtil end
			if m._mod == "KnockTag" then
				if opts.noKnockTag then error("no KnockTag") end
				return knockTag
			end
			error("unexpected require")
		end,
	}
	-- lune quirk: luau.load honors `environment` only at host level - load module first
	econMod = assert(luau.load(econSrc, { environment = env, injectGlobals = false, debugName = "EconomyNov10" }))()
	assert(luau.load(coinSrc, { environment = env, injectGlobals = false, debugName = "CoinHandler" }))()

	return { payments = payments, elim = function(t, k, b) playerElim:Fire(t, k, b) end }
end

local failures = 0
local function check(cond, msg)
	if cond then print("  ok - " .. msg) else failures += 1 print("  FAIL - " .. msg) end
end
local function totalFor(w, name)
	local t = 0
	for _, r in w.payments do if r[1] == name then t += r[2] end end
	return t
end

print("K1 fresh hit inside the window pays 50")
do
	local knocker, victim = mkPlayer("K"), mkPlayer("V")
	local w = newWorld({ ages = { [victim] = 5 } })
	w.elim(victim, knocker)
	check(totalFor(w, "K") == 50, "knocker paid 50")
	check(knocker:GetAttribute("RoundCashParts") == "KO 50", "breakdown attribute shows KO 50")
end

print("K2 old hit outside the 15 s window pays nothing")
do
	local knocker, victim = mkPlayer("K"), mkPlayer("V")
	local w = newWorld({ ages = { [victim] = 20 } })
	w.elim(victim, knocker)
	check(totalFor(w, "K") == 0, "no KO cash for a 20 s old hit")
end

print("K3 unknown hit age pays, as before")
do
	local knocker, victim = mkPlayer("K"), mkPlayer("V")
	local w = newWorld({ ages = {} }) -- lastKnockAge returns nil
	w.elim(victim, knocker)
	check(totalFor(w, "K") == 50, "unknown age = paid")
end

print("K4 bot victim counts the same")
do
	local knocker, victim, bot = mkPlayer("K"), mkPlayer("V"), mkBot("B1")
	local w = newWorld({ ages = { [bot] = 3 } })
	w.elim(nil, knocker, bot) -- RoundSystem's bot path: targetPlayer nil, botModel set
	check(totalFor(w, "K") == 50, "bot KO paid 50")
end

print("K5 switch off = the old unconditional 50 (age ignored)")
do
	local knocker, victim = mkPlayer("K"), mkPlayer("V")
	local w = newWorld({ switchOn = false, ages = { [victim] = 999 } })
	w.elim(victim, knocker)
	check(totalFor(w, "K") == 50, "old path paid 50 despite the ancient hit")
end

print("K6 pass math")
do
	local knocker, victim = mkPlayer("K"), mkPlayer("V")
	knocker:SetAttribute("Pass_DoubleCoins", true)
	local w = newWorld({ ages = { [victim] = 1 } })
	w.elim(victim, knocker)
	check(totalFor(w, "K") == 100, "DoubleCoins pays 100")
end
do
	local knocker, victim = mkPlayer("K"), mkPlayer("V")
	knocker:SetAttribute("Pass_VIPPass", true)
	local w = newWorld({ ages = { [victim] = 1 } })
	w.elim(victim, knocker)
	check(totalFor(w, "K") == 75, "VIP pays 75")
end
do
	local knocker, victim = mkPlayer("K"), mkPlayer("V")
	knocker:SetAttribute("Pass_DoubleCoins", true)
	knocker:SetAttribute("Pass_VIPPass", true)
	local w = newWorld({ ages = { [victim] = 1 } })
	w.elim(victim, knocker)
	check(totalFor(w, "K") == 150, "both passes pay 150")
end

print("K7 KnockTag module absent = paid, as before")
do
	local knocker, victim = mkPlayer("K"), mkPlayer("V")
	local w = newWorld({ noKnockTag = true })
	w.elim(victim, knocker)
	check(totalFor(w, "K") == 50, "no KnockTag = paid 50")
end

print("K8 self-knock and no-knocker never pay")
do
	local p = mkPlayer("P")
	local w = newWorld({ ages = { [p] = 1 } })
	w.elim(p, p)
	check(totalFor(w, "P") == 0, "self-knock pays nothing")
	local k2, v2 = mkPlayer("K2"), mkPlayer("V2")
	local w2 = newWorld({ ages = { [v2] = 1 } })
	w2.elim(v2, nil)
	check(totalFor(w2, "K2") == 0 and #w2.payments == 0, "no knocker pays nothing")
end

if failures == 0 then
	print("ALL KO-WINDOW REGRESSION CASES PASSED")
else
	print(failures .. " FAILURE(S)")
	process.exit(1)
end
