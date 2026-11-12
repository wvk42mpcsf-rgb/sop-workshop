-- SOPBalanceNov10Client (StarterPlayerScripts, LocalScript) - assistant, Nov 10 2026. The client half of the Nov 10 blessing balance:
-- writes the new numbers from ReplicatedStorage.BalanceNov10Config into THIS client's copy of the shared tables (KitAbilities for
-- the Blessings panel cooldown chip, InfinitySingularityConfig and SeraphFlightCore for their own client maths). Server truth is
-- SOPBalanceNov10Server. Switch ReplicatedStorage.BalanceNov10: false = the v999 numbers again, instantly. No visuals, no input.
local RS = game:GetService("ReplicatedStorage")
local cfgM = RS:WaitForChild("BalanceNov10Config", 30)
if not cfgM then return end
local Cfg = require(cfgM)
local NAMES = { KA = "KitAbilities", INF = "InfinitySingularityConfig", SER = "SeraphFlightCore" }
local roots = {}
local function root(t)
	if roots[t] then return roots[t] end
	local m = NAMES[t] and RS:WaitForChild(NAMES[t], 10)
	if not m then return nil end
	local ok, v = pcall(require, m)
	if ok and type(v) == "table" then roots[t] = v return v end
	return nil
end
local snap = {}
local function apply(on)
	for i, e in ipairs(Cfg.entries) do
		if Cfg.CLIENT[e.t] then
			local h = root(e.t)
			for j = 1, #e.path - 1 do h = h and h[e.path[j]] if type(h) ~= "table" then h = nil end end
			local k = e.path[#e.path]
			if h then
				if snap[i] == nil then snap[i] = { v = h[k] } end
				if on then h[k] = e.new else h[k] = snap[i].v end
			end
		end
	end
end
local switch = RS:WaitForChild(Cfg.SWITCH, 30)
if not (switch and switch:IsA("BoolValue")) then return end
apply(switch.Value)
switch:GetPropertyChangedSignal("Value"):Connect(function() apply(switch.Value) end)
