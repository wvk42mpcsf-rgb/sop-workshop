-- SOPBalanceNov10Server (ServerScriptService, Script) - assistant, Nov 10 2026. the owner 2:28 PM: balance all 17 blessings for the damage %
-- game, "the higher rarity the better but they should all still be good", only stats + cooldowns. The numbers live in ONE table,
-- ReplicatedStorage.BalanceNov10Config (old v999 value + new value for each). This script writes them into the live server tables
-- the blessing scripts already read every time they act (KitAbilities, each blessing server's CFG, Necromancer's V2, Infinity's and
-- Seraph's shared configs, CombatUtil). It changes no behaviour, visuals or controls.
-- SWITCH: ReplicatedStorage.BalanceNov10 (BoolValue, made true if missing). false = every value goes back to what it was before this
-- script touched it (= the v999 numbers), instantly; true again = the new numbers. Harness handle: _G.SOPBalanceNov10 (read only).
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local Cfg = require(RS:WaitForChild("BalanceNov10Config", 30))
local switch = RS:FindFirstChild(Cfg.SWITCH)
if not switch then
	switch = Instance.new("BoolValue")
	switch.Name = Cfg.SWITCH
	switch.Value = true
	switch.Parent = RS
end

local roots = {}
local function root(t)
	if roots[t] ~= nil then return roots[t] end
	local r
	if t == "KA" then local m = RS:FindFirstChild("KitAbilities") if m then local ok, v = pcall(require, m) if ok then r = v end end
	elseif t == "INF" then local m = RS:FindFirstChild("InfinitySingularityConfig") if m then local ok, v = pcall(require, m) if ok then r = v end end
	elseif t == "SER" then local m = RS:FindFirstChild("SeraphFlightCore") if m then local ok, v = pcall(require, m) if ok then r = v end end
	elseif t == "CU" then local m = SSS:FindFirstChild("CombatUtil") if m then local ok, v = pcall(require, m) if ok then r = v end end
	elseif t:sub(1, 2) == "G:" then local v = rawget(_G, t:sub(3)) if type(v) == "table" then r = v end end
	if type(r) == "table" then roots[t] = r return r end
	return nil
end
local function holder(e)
	local r = root(e.t)
	if not r then return nil end
	for i = 1, #e.path - 1 do r = r[e.path[i]] if type(r) ~= "table" then return nil end end
	return r, e.path[#e.path]
end

local state = { applied = 0, missing = {}, on = nil, snap = {} }
local function apply(on)
	local n, missing = 0, {}
	for i, e in ipairs(Cfg.entries) do
		local tag = e.t:sub(1, 2) == "G:" and "G" or e.t
		if Cfg.SERVER[tag] then
			local h, k = holder(e)
			if h then
				if state.snap[i] == nil then
					local cur = h[k]
					state.snap[i] = { v = cur }
					if cur ~= e.old and not (cur == nil and e.old == 0) then
						warn(string.format("[BalanceNov10] %s %s: live value %s, expected %s (kept as the rollback value)", e.b, e.what, tostring(cur), tostring(e.old)))
					end
				end
				if on then h[k] = e.new else h[k] = state.snap[i].v end
				n += 1
			else
				table.insert(missing, e.b .. " / " .. e.what)
			end
		end
	end
	state.applied, state.missing, state.on = n, missing, on
	return n, missing
end

-- the blessing servers publish their handles as they boot; wait for them (max ~60 s), then apply, then keep the switch live
-- (applied at once for what is there, then re-applied every 0.5 s for the first 60 s: a handle that boots late gets its numbers, and a
-- script that writes its own default at load after us is corrected - e.g. BerserkerRageServer sets CombatUtil.BERSERKER_KNOCKBACK)
switch:GetPropertyChangedSignal("Value"):Connect(function() apply(switch.Value) end)
_G.SOPBalanceNov10 = { state = state, apply = apply, Cfg = Cfg }
local n, missing = apply(switch.Value)
local t0 = os.clock()
while os.clock() - t0 < 60 do
	task.wait(0.5)
	n, missing = apply(switch.Value)
	if #missing == 0 and os.clock() - t0 > 10 then break end
end
if #missing > 0 then warn("[BalanceNov10] not found: " .. table.concat(missing, ", ")) end
print(string.format("[BalanceNov10] %s: %d numbers set (%d not found)", switch.Value and "ON" or "OFF", n, #missing))
