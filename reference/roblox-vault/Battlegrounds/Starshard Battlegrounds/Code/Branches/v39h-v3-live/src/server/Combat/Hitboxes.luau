--!strict
-- Server hit detection. Targets are rewound by half the attacker's ping (capped at
-- Config.Hitbox.LagCompensationCap) so laggy players aren't punished, but nobody can hit "from the past" by
-- faking lag. Boxes come from move data; a line-of-sight ray stops hits through walls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighter = require(script.Parent.Fighter)
local History = require(ReplicatedStorage.Shared.Logic.History)
local Hitbox = require(ReplicatedStorage.Shared.Logic.Hitbox)
local Registry = require(script.Parent.Registry)
local Types = require(ReplicatedStorage.Shared.Data.Types)

type Fighter = Fighter.Fighter

local Hitboxes = {}

local function effectsFolder(): Instance?
	return workspace:FindFirstChild("Effects")
end

-- codex/fx-cull (R355 read #6): one cached RaycastParams, its exclude list rebuilt only when the fighter set or the
-- Effects folder changes (castMap runs every Heartbeat per live projectile and on every rush / line-of-sight check;
-- before, each call built a new RaycastParams and a new Registry.models() table).
local cachedParams: RaycastParams? = nil
local cachedVersion = -1
local cachedEffects: Instance? = nil
local function rayParams(): RaycastParams
	local effectsNow = effectsFolder()
	local cached = cachedParams
	if cached and cachedVersion == Registry.version() and cachedEffects == effectsNow then
		return cached
	end
	local params = cached or RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = Registry.models()
	local effects = effectsFolder()
	if effects then
		table.insert(exclude, effects)
	end
	params.FilterDescendantsInstances = exclude
	params.IgnoreWater = true
	cachedParams = params
	cachedVersion = Registry.version()
	cachedEffects = effectsNow
	return params
end

function Hitboxes.lineOfSight(from: Vector3, to: Vector3): boolean
	local direction = to - from
	local length = direction.Magnitude
	if length < Config.Hitbox.LineOfSightPadding then
		return true
	end
	local result = workspace:Raycast(from, direction.Unit * (length - Config.Hitbox.LineOfSightPadding), rayParams())
	return result == nil
end

-- First solid map hit along a path (used to stop rushes and projectiles at walls).
function Hitboxes.castMap(from: Vector3, direction: Vector3): RaycastResult?
	if direction.Magnitude < 1e-3 then
		return nil
	end
	return workspace:Raycast(from, direction, rayParams())
end

local function targets(attacker: Fighter): { Fighter }
	local list = {}
	for _, other in Registry.all() do
		if other ~= attacker and not other.state.ko and other.model.Parent ~= nil then
			table.insert(list, other)
		end
	end
	return list
end

-- Box hit: `origin` is the attacker's root CFrame facing the aim direction.
function Hitboxes.box(attacker: Fighter, box: Types.Box, origin: CFrame, now: number): { Fighter }
	local rewind =
		History.rewindTime(now, Fighter.ping(attacker), Config.Hitbox.LagCompensationCap, Config.Hitbox.RewindExtra)
	-- R029: the target's real (un-rewound) distance must also be within reach + slack.
	local maxReal = Hitbox.reach(box) + Config.Hitbox.TargetRadius + Config.Hitbox.RealDistanceSlack
	local found: { { fighter: Fighter, distance: number } } = {}
	for _, target in targets(attacker) do
		local position = Fighter.positionAt(target, rewind)
		local localPoint = origin:PointToObjectSpace(position)
		if
			Hitbox.touches(box, localPoint.X, localPoint.Y, localPoint.Z, Config.Hitbox.TargetRadius)
			and (Fighter.trustedPosition(target, now) - origin.Position).Magnitude <= maxReal
			and Hitboxes.lineOfSight(origin.Position, position)
		then
			table.insert(found, { fighter = target, distance = (position - origin.Position).Magnitude })
		end
	end
	-- Nearest first, optionally capped (Box.maxTargets, from Lead Dev's Codex HitboxService).
	table.sort(found, function(a, b)
		return a.distance < b.distance
	end)
	local limit = if box.maxTargets then math.clamp(box.maxTargets, 1, 16) else #found
	local hits = {}
	for index = 1, math.min(limit, #found) do
		table.insert(hits, found[index].fighter)
	end
	return hits
end

-- Swept hit along a rush path (R076). The caller passes the fighter's TRUSTED start (Fighter.trustedPosition at
-- move start, never a client-claimed spot) and the wanted end. The server then:
--   * clamps the end to `maxTravel` (the move's `rush`) + Config.Hitbox.RushTolerance from the start;
--   * stops the path at the first map hit (no sweeping through walls);
--   * hits a target only if its rewound position is within width + TargetRadius of the clamped path, within
--     height / 2 + TargetHalfHeight of it vertically (R085), AND in line of sight of the nearest point on it.
function Hitboxes.sweep(
	attacker: Fighter,
	from: Vector3,
	to: Vector3,
	maxTravel: number,
	width: number,
	height: number,
	now: number
): { Fighter }
	local delta = to - from
	local length = delta.Magnitude
	if length ~= length or from ~= from then
		return {}
	end
	local limit = math.max(0, maxTravel) + Config.Hitbox.RushTolerance
	if length > limit then
		to = from + delta.Unit * limit
	end
	local wall = Hitboxes.castMap(from, to - from)
	if wall then
		local back = (to - from).Unit * 0.5
		to = if (wall.Position - from).Magnitude > 0.5 then wall.Position - back else from
	end
	local rewind =
		History.rewindTime(now, Fighter.ping(attacker), Config.Hitbox.LagCompensationCap, Config.Hitbox.RewindExtra)
	local hits = {}
	for _, target in targets(attacker) do
		local p = Fighter.positionAt(target, rewind)
		local distance = Hitbox.segmentDistance(from.X, from.Y, from.Z, to.X, to.Y, to.Z, p.X, p.Y, p.Z)
		if distance <= width + Config.Hitbox.TargetRadius then
			local segment = to - from
			local lengthSq = segment:Dot(segment)
			local t = if lengthSq > 0 then math.clamp((p - from):Dot(segment) / lengthSq, 0, 1) else 0
			local nearest = from + segment * t
			-- R085: never a floor above or below (the distance test alone is a round tube around the path).
			local vertical = math.abs(p.Y - nearest.Y) <= height / 2 + Config.Hitbox.TargetHalfHeight
			if vertical and Hitboxes.lineOfSight(nearest, p) then
				table.insert(hits, target)
			end
		end
	end
	return hits
end

-- Sphere test at the current time (projectiles), against trusted positions (R097).
function Hitboxes.sphere(owner: Fighter?, center: Vector3, radius: number, now: number): { Fighter }
	local hits = {}
	for _, target in Registry.all() do
		if target ~= owner and not target.state.ko and target.model.Parent ~= nil then
			if (Fighter.trustedPosition(target, now) - center).Magnitude <= radius + Config.Hitbox.TargetRadius then
				table.insert(hits, target)
			end
		end
	end
	return hits
end

function Hitboxes.nearest(from: Vector3, radius: number, exclude: { [Fighter]: boolean }, now: number): Fighter?
	local best: Fighter? = nil
	local bestDistance = radius
	for _, target in Registry.all() do
		if not exclude[target] and not target.state.ko and target.model.Parent ~= nil then
			local distance = (Fighter.trustedPosition(target, now) - from).Magnitude
			if distance < bestDistance then
				best, bestDistance = target, distance
			end
		end
	end
	return best
end

Fighter.useMapCast(Hitboxes.castMap)

return Hitboxes
