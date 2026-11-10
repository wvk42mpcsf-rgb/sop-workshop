-- test_damage_reset.luau (FOR TAB) - regression cases for the Nov 10 damage-% resets.
-- Loads the REAL SOPDamagePercentServer.lua from an extracted place tree against mocked
-- services and asserts the SOPDamagePct attribute is reset exactly when it should be.
--
-- Run:  lune run tools_for_tab/regression/test_damage_reset.luau [path/to/extracted/ServerScriptService]
-- No Roblox, no game install, no place changes.
--
-- Coverage: reset on round start / intermission (RoundStateEvent), on InRound change,
-- on death (Humanoid.Died), on character spawn; bots covered via the Workspace.Bots
-- folder; switch OFF clears the attribute (nil) instead of zeroing; CombatUtil.dmgHit
-- raises the number between resets (the % itself is CombatUtil's, this script only resets).
-- NOT covered: the client display script (looks-only), real knockback scaling.

local luau = require("@lune/luau")
local fs = require("@lune/fs")
local process = require("@lune/process")

local DIR = process.args[1] or "extracted/ServerScriptService"
local dpSrc = fs.readFile(DIR .. "/SOPDamagePercentServer.lua")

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

-- a fighter model (player character or bot) with an attribute bag + a Humanoid that can die
local function mkModel(name)
	local diedCbs = {}
	local m = {
		Name = name,
		_isInstance = true,
		Parent = true, -- any non-nil parent
		_attrs = {},
		_hum = { IsA = function(_, c) return c == "Humanoid" end,
			Died = { Connect = function(_, f) table.insert(diedCbs, f) end } },
	}
	function m:IsA(c) return c == "Model" end
	function m:GetAttribute(k) return self._attrs[k] end
	function m:SetAttribute(k, v) self._attrs[k] = v end
	function m:FindFirstChildOfClass(c) if c == "Humanoid" then return self._hum end end
	function m:WaitForChild(c) if c == "Humanoid" then return self._hum end end
	function m:die() for _, f in ipairs(diedCbs) do f() end end
	return m
end

local function mkPlayer(name)
	local charAddedCbs = {}
	local p = {
		Name = name,
		_isInstance = true,
		_attrs = {},
		Character = nil,
		CharacterAdded = { Connect = function(_, f) table.insert(charAddedCbs, f) end },
	}
	function p:IsA(c) return c == "Player" end
	function p:GetAttribute(k) return self._attrs[k] end
	function p:SetAttribute(k, v)
		self._attrs[k] = v
		if self._sigs and self._sigs[k] then for _, f in ipairs(self._sigs[k]) do f() end end
	end
	function p:GetAttributeChangedSignal(k)
		self._sigs = self._sigs or {}
		return { Connect = function(_, f)
			self._sigs[k] = self._sigs[k] or {}
			table.insert(self._sigs[k], f)
		end }
	end
	function p:spawnCharacter()
		self.Character = mkModel(self.Name .. "Char")
		for _, f in ipairs(charAddedCbs) do f(self.Character) end
		return self.Character
	end
	return p
end

-- the real CombatUtil.dmgHit would raise the %; here we just set the attribute like it would
local function raisePct(model, v)
	model:SetAttribute("SOPDamagePct", v)
end

local function newWorld(opts)
	local roundState = bindable("RoundStateEvent")
	local switch = { _isInstance = true, Value = opts.switchOn ~= false,
		IsA = function(_, c) return c == "BoolValue" end,
		Changed = { Connect = function() end } }
	local playersSvc = {
		_list = opts.players or {}, -- join before load, so the script's PlayerAdded loop hooks them
		PlayerAdded = { Connect = function() end }, -- late joiners intentionally not exercised
		GetPlayers = function(self) return self._list end,
	}
	local botsFolder = { _isInstance = true, _list = {} }
	function botsFolder:GetChildren() return self._list end
	function botsFolder:ChildAdded() end
	local childAddedCbs = {}
	botsFolder.ChildAdded = { Connect = function(_, f) table.insert(childAddedCbs, f) end }
	local workspaceSvc = {
		_isInstance = true,
		FindFirstChild = function(_, n) if n == "Bots" then return botsFolder end end,
		ChildAdded = { Connect = function() end },
	}
	local sss = {
		_kids = { RoundStateEvent = roundState, CombatUtil = { _mod = "CombatUtil" } },
	}
	function sss:FindFirstChild(n) return self._kids[n] end
	function sss:WaitForChild(n) return self._kids[n] end
	local rsSvc = { FindFirstChild = function(_, n) if n == "DamagePercent" then return switch end end }

	local env = {
		pairs = pairs, ipairs = ipairs, type = type, tostring = tostring,
		table = table, math = math, pcall = pcall, print = print, warn = warn,
		setmetatable = setmetatable,
		typeof = function(v) if isInst(v) then return "Instance" end return type(v) end,
		os = { clock = function() return 1000 end },
		task = { spawn = function(f) f() end, defer = function(f, ...) f(...) end, wait = function() end },
		game = { GetService = function(_, n)
			if n == "Players" then return playersSvc end
			if n == "ServerScriptService" then return sss end
			if n == "Workspace" then return workspaceSvc end
			if n == "ReplicatedStorage" then return rsSvc end
		end },
		_G = {},
		require = function(m)
			if m._mod == "CombatUtil" then
				return { DMG_ATTR = "SOPDamagePct" } -- the only field this script reads
			end
			error("unexpected require")
		end,
	}
	assert(luau.load(dpSrc, { environment = env, injectGlobals = false, debugName = "SOPDamagePercentServer" }))()

	return {
		playersSvc = playersSvc, botsFolder = botsFolder, switch = switch,
		roundStart = function() roundState:Fire("RoundStart") end,
		intermission = function() roundState:Fire("Intermission") end,
	}
end

local failures = 0
local function check(cond, msg)
	if cond then print("  ok - " .. msg) else failures += 1 print("  FAIL - " .. msg) end
end

print("D1 round start and intermission reset every fighter")
do
	local p = mkPlayer("P1")
	local w = newWorld({ players = { p } })
	local c = p:spawnCharacter()
	raisePct(c, 87)
	w.roundStart()
	check(c:GetAttribute("SOPDamagePct") == 0, "RoundStart reset the player to 0")
	raisePct(c, 140)
	w.intermission()
	check(c:GetAttribute("SOPDamagePct") == 0, "Intermission reset the player to 0")
end

print("D2 death and InRound change reset")
do
	local p = mkPlayer("P1")
	local w = newWorld({ players = { p } })
	local c = p:spawnCharacter()
	raisePct(c, 55)
	c:die()
	check(c:GetAttribute("SOPDamagePct") == 0, "death reset to 0")
	raisePct(c, 66)
	p:SetAttribute("InRound", true)
	check(c:GetAttribute("SOPDamagePct") == 0, "InRound change reset to 0")
end

print("D3 spawn resets; bots reset too")
do
	local p = mkPlayer("P1")
	local w = newWorld({ players = { p } })
	local c1 = p:spawnCharacter()
	raisePct(c1, 99)
	local c2 = p:spawnCharacter() -- new body
	check(c2:GetAttribute("SOPDamagePct") == 0, "fresh character reset to 0")
	local b = mkModel("B1")
	table.insert(w.botsFolder._list, b)
	raisePct(b, 120)
	w.roundStart()
	check(b:GetAttribute("SOPDamagePct") == 0, "bot reset on RoundStart")
end

print("D4 switch OFF clears the attribute instead of zeroing")
do
	local p = mkPlayer("P1")
	local w = newWorld({ switchOn = false, players = { p } })
	local c = p:spawnCharacter()
	raisePct(c, 87)
	w.roundStart()
	check(c:GetAttribute("SOPDamagePct") == nil, "switch off: attribute cleared to nil on RoundStart")
end

if failures == 0 then
	print("ALL DAMAGE-RESET REGRESSION CASES PASSED")
else
	print(failures .. " FAILURE(S)")
	process.exit(1)
end
