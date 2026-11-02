--!strict
-- Ferrovane behavior (R050), all positions checked on the server:
--   Surf Plate / Railbreaker: Traverse.platePath walks the aim in small steps. Each step must be clear of walls
--     and have ground within hover height, so the plate stops at walls and never carries anyone off a ledge.
--     The rush and its hit sweep follow only that validated path.
--   Magnetic Yank: the data's `pull` (CombatService stops the target in front of you).
--   Plate Guard: the data's Shield (orbiting plates) plus a wall: Traverse.wallSpot places one solid wall ahead (ground-snapped, never inside a wall). There is
--     one per Ferrovane, for 3 s, plus the data's Shield.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Api = require(script.Parent.Api)
local ServerFx = require(script.Parent.Parent.Combat.ServerFx)
local Traverse = require(ReplicatedStorage.Shared.Logic.Traverse)
local Types = require(ReplicatedStorage.Shared.Data.Types)

type Fighter = Api.Fighter

local WALL_SIZE = Traverse.v(10, 7, 0.8) -- ServerFx.plateWall
local WALL_DISTANCES = { 6, 4, 8.5 } -- preferred first; then nearer, then farther
local BODY_RADIUS = 1.5

-- R066: the plate wall never spawns on a fighter. Try the usual spot, then nearer, then farther; a spot that
-- would overlap anyone (Ferrovane included) is skipped, and with no free spot there is no wall (the plate
-- shield still applies). Fighters are never moved by the wall.
local function wallSpot(ctx: Api.Ctx, fighter: Fighter): Traverse.V3?
	local bodies = {}
	for _, other in ctx.fighters() do
		table.insert(bodies, ctx.toV3(other.root.Position))
	end
	table.insert(bodies, ctx.toV3(ctx.at(fighter)))
	local origin, aim = ctx.toV3(ctx.at(fighter)), ctx.toV3(fighter.aim)
	for _, distance in WALL_DISTANCES do
		local spot = Traverse.wallSpot(ctx.cast, origin, aim, distance)
		if spot and not Traverse.wallOverlaps(spot, aim, WALL_SIZE, bodies, BODY_RADIUS) then
			return spot
		end
	end
	return nil
end

local function surf(ctx: Api.Ctx, fighter: Fighter, move: Types.Move): boolean
	local origin = ctx.at(fighter)
	local finish, distance = Traverse.platePath(ctx.cast, ctx.toV3(origin), ctx.toV3(fighter.aim), move.rush or 0)
	if distance < 1 then
		ctx.refund(fighter, move)
		ctx.notice(fighter, "No room to surf that way!")
		return true
	end
	ctx.rushTo(fighter, move, ctx.fromV3(finish))
	return true
end

local behavior: Api.Behavior = {
	moves = {
		["Ferrovane.SurfPlate"] = { onStart = surf },
		["Ferrovane.SurgeSurf"] = { onStart = surf },
		["Ferrovane.PlateGuard"] = {
			onStart = function(ctx, fighter, move)
				local spot = wallSpot(ctx, fighter)
				if spot then
					ServerFx.plateWall(tostring(fighter.model), ctx.fromV3(spot), fighter.aim, ctx.glow(fighter), 3)
				else
					ctx.notice(fighter, "No room for a wall there. Shield only!")
				end
				local _ = move
				return false -- the data's Shield status still applies
			end,
		},
	},
}

return behavior
