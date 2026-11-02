--!strict
-- Skipstep behavior (id Hopscotch; R050/R054). Blinks are teleports the server places:
--   Each blink aims behind the nearest fighter in front (within reach, facing cone), otherwise straight ahead.
--   Traverse.blink then caps the range, stops short of the first wall on the straight line (no passing through
--   walls), snaps to the floor and refuses spots with no floor. The fighter is moved with ctx.teleport, which
--   also resets the movement guard.
--   Blink Chain: the first press and up to 2 follow-up presses (FighterState follow-ups) each blink once. The
--   step's hit lands only on the fighter it blinked behind, and only if they're still within reach.
--   R054: when a chain hit lands, a short movement pulse (the server sends a brief lunge, only as far as the
--     map is clear) carries Skipstep through, ready for the next blink.
--   Sky Skip: the same blinks, forward only, with no hits (an escape).
--   A refused first blink (wall right ahead, no floor) refunds the cooldown; a chain hit needs line of sight.
-- Blue star confetti is drawn on clients from MoveFx (Controllers/CombatFx → Auras.confetti).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Api = require(script.Parent.Api)
local Traverse = require(ReplicatedStorage.Shared.Logic.Traverse)
local Types = require(ReplicatedStorage.Shared.Data.Types)

type Fighter = Api.Fighter

local SEEK_RANGE = 22
local FORWARD_BLINK = 14
local BEHIND_GAP = 2.5

local function targetAhead(ctx: Api.Ctx, fighter: Fighter): Fighter?
	local best: Fighter? = nil
	local bestDistance = SEEK_RANGE
	for _, other in ctx.fighters() do
		if other ~= fighter then
			local delta = ctx.at(other) - ctx.at(fighter)
			local flatDelta = Vector3.new(delta.X, 0, delta.Z)
			local distance = flatDelta.Magnitude
			if distance > 0.5 and distance <= bestDistance and flatDelta.Unit:Dot(fighter.aim) > 0.35 then
				best, bestDistance = other, distance
			end
		end
	end
	return best
end

-- Returns false when the server refused the blink (wall in the way, no floor): nothing happened.
local function blink(ctx: Api.Ctx, fighter: Fighter, move: Types.Move, hit: Types.Hit?, seek: boolean): boolean
	local origin = ctx.at(fighter)
	local target = if seek then targetAhead(ctx, fighter) else nil
	local desired: Traverse.V3
	if target then
		desired = Traverse.behind(ctx.toV3(ctx.at(target)), ctx.toV3(target.root.CFrame.LookVector), BEHIND_GAP)
	else
		desired = ctx.toV3(origin + fighter.aim * FORWARD_BLINK)
	end
	local spot = Traverse.blink(ctx.cast, ctx.toV3(origin), desired)
	if not spot then
		ctx.notice(fighter, "Can't blink there!")
		return false
	end
	local destination = ctx.fromV3(spot)
	local facing = if target then ctx.at(target) - destination else fighter.aim
	ctx.teleport(fighter, destination, facing)
	if hit and target then
		local token = fighter.moveToken
		task.delay(hit.at, function()
			if fighter.moveToken ~= token or fighter.state.ko or target.state.ko then
				return
			end
			local from = ctx.at(fighter)
			local toTarget = ctx.at(target) - from
			-- In reach AND in sight: a blink stopped short by a wall must not hit through it (runtime harness).
			if toTarget.Magnitude <= 7 and not ctx.cast(ctx.toV3(from), ctx.toV3(toTarget)) then
				ctx.hit(fighter, target, hit, move, ctx.at(fighter))
				-- Movement pulse on a landed chain hit (R054), clipped so it never pushes into a wall.
				local forward = fighter.aim
				local clear = 3
				local wall = ctx.cast(ctx.toV3(ctx.at(fighter)), ctx.toV3(forward * 4.5))
				if wall then
					clear = math.max(0, (ctx.fromV3(wall) - ctx.at(fighter)).Magnitude - 1.5)
				end
				if clear > 0.5 then
					ctx.lunge(fighter, forward * (clear / 0.1), 0.1)
				end
			end
		end)
	end
	return true
end

-- A first press the server refused did nothing, so it costs nothing (like Talonix's wall-run with no wall).
local function firstBlink(ctx: Api.Ctx, fighter: Fighter, move: Types.Move, hit: Types.Hit?, seek: boolean)
	if not blink(ctx, fighter, move, hit, seek) then
		ctx.refund(fighter, move)
	end
end

local behavior: Api.Behavior = {
	moves = {
		["Hopscotch.BlinkChain"] = {
			onStart = function(ctx, fighter, move)
				firstBlink(ctx, fighter, move, (move.hits or {})[1], true)
				return true
			end,
			onFollowUp = function(ctx, fighter, move, step)
				local followUp = move.followUp
				local hit = if followUp and followUp.hits then followUp.hits[step] else nil
				blink(ctx, fighter, move, hit, true)
			end,
		},
		["Hopscotch.SkySkip"] = {
			onStart = function(ctx, fighter, move)
				firstBlink(ctx, fighter, move, nil, false)
				return true
			end,
			onFollowUp = function(ctx, fighter, move)
				blink(ctx, fighter, move, nil, false)
			end,
		},
	},
}

return behavior
