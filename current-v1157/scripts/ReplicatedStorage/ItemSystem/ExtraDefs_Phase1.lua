-- ExtraDefs_Phase1. ItemDefs loads every ExtraDefs_* module after the item tables exist
-- (this name sorts after ExtraDefs_OvernightNov15 and before the ZZ anim/FX modules).
-- Attaches role/tier/counter/telegraph, applies ItemPhase1 tuning when ItemPhase1Tune is not explicitly false,
-- and forces Geyser Whistle cooldown parity. Does not remove defs and does not touch anims or sounds.
local Phase1 = require(script.Parent:WaitForChild("ItemPhase1"))

local function tuneOn()
	local ok, RS = pcall(function()
		return game:GetService("ReplicatedStorage")
	end)
	if not ok or not RS then return true end
	local sw = RS:FindFirstChild("ItemPhase1Tune")
	if sw and sw:IsA("BoolValue") then return sw.Value == true end
	return true
end

return function(Defs)
	Phase1.overlay(Defs, { tune = tuneOn() })
end
