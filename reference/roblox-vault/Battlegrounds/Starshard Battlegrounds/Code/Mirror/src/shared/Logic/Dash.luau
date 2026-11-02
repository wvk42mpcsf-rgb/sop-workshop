--!strict
-- Dash rules: which cooldown a direction uses and how far it goes. Side dashes shrink with low health so
-- a nearly-KO'd player can't run forever (a genre convention, see Research - Battlegrounds Genre).
local Config = require("../Config")

local Dash = {}

Dash.FORWARD, Dash.BACK, Dash.LEFT, Dash.RIGHT = 0, 1, 2, 3

function Dash.cooldownKey(direction: number): string
	return if direction == Dash.LEFT or direction == Dash.RIGHT then "DashSide" else "DashFrontBack"
end

function Dash.cooldown(direction: number): number
	return if Dash.cooldownKey(direction) == "DashSide" then Config.Dash.SideCooldown else Config.Dash.FrontBackCooldown
end

function Dash.distance(direction: number, health: number, maxHealth: number): number
	if direction == Dash.FORWARD then
		return Config.Dash.FrontDistance
	elseif direction == Dash.BACK then
		return Config.Dash.BackDistance
	end
	local fraction = if maxHealth > 0 then math.clamp(health / maxHealth, 0, 1) else 0
	local factor = Config.Dash.LowHealthDistanceFactor + (1 - Config.Dash.LowHealthDistanceFactor) * fraction
	return Config.Dash.SideDistance * factor
end

return table.freeze(Dash)
