--!strict
-- Client-only move presentation adapters. Call only from the local VFX event handler.
local Feel = require(script.Parent.Feel)
local Config = require(script.Parent.Parent.Parent.shared.ConfigFeel).Feel
local Logic = require(script.Parent.Parent.Parent.shared.FeelLogic)

local MoveFx = {}
local RUBBLE = Color3.fromRGB(111, 202, 151)

function MoveFx.rubblefistM1Windup(fighter: Model, chainIndex: number)
	local startup = if chainIndex >= 4 then 0.28 else 0.16
	Feel.windup(fighter, startup, RUBBLE)
end

function MoveFx.rubblefistM1Impact(fighter: Model, position: Vector3, chainIndex: number, landed: boolean)
	if not landed then
		return
	end
	local big = chainIndex >= 4
	Feel.hitStop(fighter, Logic.rubblefistM1HitStop(chainIndex, Config))
	Feel.shake(if big then 2.4 else if chainIndex == 3 then 1.2 else 0.55, 0.22, position)
	if big then
		Feel.debris(position, Vector3.yAxis, 8, RUBBLE)
		Feel.shockwave(position, 9, RUBBLE)
	elseif chainIndex == 3 then
		Feel.debris(position, Vector3.yAxis, 4, RUBBLE)
	end
end

function MoveFx.rubblefistSurge(fighter: Model, isLocalUser: boolean)
	if not isLocalUser then
		return
	end
	Feel.surgeCinematic(fighter, RUBBLE)
end

return MoveFx
