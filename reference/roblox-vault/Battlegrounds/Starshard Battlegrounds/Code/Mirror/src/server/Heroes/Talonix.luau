--!strict
-- Talonix behavior (R050). Everything here is decided on the server:
--   Wallrun: Traverse.wallRun raycasts for a real near-vertical wall within reach to the left or right, and the
--     run is capped by the data's `rush` and by where the wall ends. No wall: the move fizzles with its cooldown
--     refunded. R065: the run and the vault are clipped against the map (Traverse.safePush / safeLaunch).
--   M1 (R054): every landed M1 drone-tags the target (a Mark status, value 0), like Tag Drone.
--   Tag Drone / Hunter Drones: the data puts a Mark on the hit fighter; we hang a drone over them meanwhile.
--   Chain Dash / Circuit Chain: Traverse.chainRoute picks up to 3 Mark-tagged fighters, nearest first, each
--     within hop range with a clear line. The attacker hops to each in turn and the hop's hit lands on that
--     target only. No tagged fighters in range: the normal straight dash runs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Api = require(script.Parent.Api)
local FighterState = require(ReplicatedStorage.Shared.Logic.FighterState)
local ServerFx = require(script.Parent.Parent.Combat.ServerFx)
local Traverse = require(ReplicatedStorage.Shared.Logic.Traverse)
local Types = require(ReplicatedStorage.Shared.Data.Types)

type Fighter = Api.Fighter

local HOP_TIME = 0.16
local RUN_RISE = 6 -- studs/s of climb during the wall-run
local VAULT_TIME = 0.2
local VAULT_FORWARD = 20 -- R065: was 30 (with 8 away and 28 up: ~42 studs/s)
local VAULT_AWAY = 6
local VAULT_UP = 16

local M1_TAG: Types.Status = { kind = "Mark", duration = 4, value = 0 }

local function wallRun(ctx: Api.Ctx, fighter: Fighter, move: Types.Move): boolean
	local limits = table.clone(Traverse.LIMITS)
	limits.wallRunMax = math.min(limits.wallRunMax, move.rush or limits.wallRunMax)
	local run = Traverse.wallRun(ctx.cast, ctx.toV3(ctx.at(fighter)), ctx.toV3(fighter.aim), limits)
	if not run then
		ctx.refund(fighter, move)
		ctx.notice(fighter, "Get next to a wall to wall-run!")
		return true
	end
	local direction = ctx.fromV3(run.direction)
	local runTime = math.max(0.2, move.duration - 0.05)
	-- Run along the wall (slightly up so it reads as a wall-run), then vault forward off it. R065: both pushes
	-- are clipped on the server against the map (walls, ceilings) along the body's whole path.
	local runVelocity = ctx.fromV3(
		Traverse.safePush(
			ctx.cast,
			ctx.toV3(ctx.at(fighter)),
			ctx.toV3(direction * (run.distance / runTime) + Vector3.new(0, RUN_RISE, 0)),
			runTime
		)
	)
	ctx.lunge(fighter, runVelocity, runTime)
	local token = fighter.moveToken
	task.delay(runTime, function()
		if fighter.moveToken == token and not fighter.state.ko and fighter.model.Parent then
			-- R065: the vault was ~42 studs/s with no map check. Now ~26 studs/s, and the whole arc (push, rise,
			-- fall) must be clear of walls and ceilings and land on ground, else it shrinks to a hop or nothing.
			-- It is always sent, so even a cancelled vault stops the run's momentum (no launch off a ledge).
			local away = ctx.fromV3(run.wallNormal)
			local wanted = direction * VAULT_FORWARD + away * VAULT_AWAY + Vector3.new(0, VAULT_UP, 0)
			local vault = Traverse.safeLaunch(
				ctx.cast,
				ctx.toV3(ctx.at(fighter)),
				ctx.toV3(wanted),
				VAULT_TIME,
				workspace.Gravity
			)
			ctx.lunge(fighter, ctx.fromV3(vault), VAULT_TIME)
		end
	end)
	-- A striking variant hits along the validated run path at its hit time.
	if move.hits then
		ctx.rushTo(fighter, move, ctx.at(fighter) + direction * run.distance)
	end
	return true
end

local function chainDash(ctx: Api.Ctx, fighter: Fighter, move: Types.Move): boolean
	local now = ctx.now()
	local byId: { [string]: Fighter } = {}
	local candidates: { Traverse.Candidate } = {}
	for index, other in ctx.fighters() do
		if other ~= fighter then
			local id = tostring(index)
			byId[id] = other
			table.insert(candidates, {
				id = id,
				position = ctx.toV3(ctx.at(other)),
				tagged = FighterState.statusValue(other.state, "Mark", now) ~= nil,
			})
		end
	end
	local route = Traverse.chainRoute(ctx.cast, ctx.toV3(ctx.at(fighter)), candidates)
	if #route == 0 then
		return false -- nobody tagged in range: the generic straight dash
	end
	local hit = (move.hits or {})[1]
	local token = fighter.moveToken
	local at = ctx.at(fighter)
	for index, stop in route do
		task.delay((index - 1) * HOP_TIME, function()
			if fighter.moveToken ~= token or fighter.state.ko or fighter.model.Parent == nil then
				return
			end
			local target = byId[stop.id]
			if not target or target.state.ko or target.model.Parent == nil then
				return
			end
			-- Re-check the hop against where everyone really is now (no hopping through new walls).
			local from = ctx.at(fighter)
			local to = ctx.at(target)
			local delta = to - from
			if delta.Magnitude > Traverse.LIMITS.hopRange + 6 then
				return
			end
			if ctx.cast(ctx.toV3(from), ctx.toV3(delta)) then
				return
			end
			local side = Vector3.new(-delta.Z, 0, delta.X)
			local zig = if side.Magnitude > 0.01 then side.Unit * (if index % 2 == 0 then 2 else -2) else Vector3.zero
			ctx.lunge(fighter, (delta + zig) / HOP_TIME, HOP_TIME)
			if hit then
				task.delay(HOP_TIME, function()
					if fighter.moveToken == token and not fighter.state.ko and not target.state.ko then
						if (ctx.at(target) - ctx.at(fighter)).Magnitude <= 9 then
							ctx.hit(fighter, target, hit, move, ctx.at(fighter))
						end
					end
				end)
			end
		end)
		at = ctx.fromV3(stop.position)
	end
	local _ = at
	return true
end

local function tagOnHit(ctx: Api.Ctx, attacker: Fighter, victim: Fighter)
	ctx.addStatus(victim, M1_TAG)
	ServerFx.drone(victim.root, ctx.glow(attacker), M1_TAG.duration)
end

local behavior: Api.Behavior = {
	moves = {
		["Talonix.M1.1"] = { onHit = tagOnHit },
		["Talonix.M1.2"] = { onHit = tagOnHit },
		["Talonix.M1.3"] = { onHit = tagOnHit },
		["Talonix.M1.4"] = { onHit = tagOnHit },
		["Talonix.Wallrun"] = {
			onStart = wallRun,
		},
		["Talonix.TagDrone"] = {
			onHit = function(ctx, attacker, victim)
				ServerFx.drone(victim.root, ctx.glow(attacker), 4)
			end,
		},
		["Talonix.SurgeTag"] = {
			onHit = function(ctx, attacker, victim)
				ServerFx.drone(victim.root, ctx.glow(attacker), 4)
			end,
		},
		["Talonix.ChainDash"] = {
			onStart = chainDash,
		},
		["Talonix.SurgeChain"] = {
			onStart = chainDash,
		},
	},
}

return behavior
