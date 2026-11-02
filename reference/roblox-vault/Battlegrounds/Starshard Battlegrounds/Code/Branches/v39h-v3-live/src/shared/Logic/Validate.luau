--!strict
-- Shape checks for everything a client sends. Blink already enforces types and sizes on arrival; these
-- catch the values that are well-typed but impossible (NaN, infinite, wrong length, unknown ids).

local Config = require("../Config")
local Types = require("../Data/Types")

local Validate = {}

function Validate.finite(n: number): boolean
	return n == n and n ~= math.huge and n ~= -math.huge
end

-- An aim direction must be a finite, roughly unit vector.
function Validate.aim(x: number, y: number, z: number): boolean
	if not (Validate.finite(x) and Validate.finite(y) and Validate.finite(z)) then
		return false
	end
	local length = math.sqrt(x * x + y * y + z * z)
	return length >= 0.5 and length <= 1.5
end

function Validate.slot(slot: number): boolean
	return Validate.finite(slot) and slot % 1 == 0 and slot >= 0 and slot <= 4
end

-- 0 forward, 1 back, 2 left, 3 right
function Validate.dashDirection(direction: number): boolean
	return Validate.finite(direction) and direction % 1 == 0 and direction >= 0 and direction <= 3
end

function Validate.heroId(id: string, known: { [string]: any }, owned: { [string]: boolean }): (boolean, string?)
	if type(id) ~= "string" or #id == 0 or #id > 24 then
		return false, "bad_id"
	end
	if known[id] == nil then
		return false, "unknown_hero"
	end
	if owned[id] ~= true then
		return false, "not_owned"
	end
	return true, nil
end

-- Server limits for move data (merged from Lead Dev's Codex `RegisterMove` checks, R027). Hero data is checked by
-- tests/HeroData.spec.luau, and CombatService refuses to start a move that fails here, so a bad code drop
-- can't ship a 200-stud hitbox or a 10-second stun.
local LIMITS = table.freeze({
	duration = 2.5,
	cooldown = 60,
	hitAt = 2.5,
	damage = 25,
	stun = 2.4,
	ragdoll = 1.5,
	boxSide = 40,
	knockback = 120,
	projectileSpeed = 180, -- R033 ProjectileService clamps (speed 20..180, radius 0.5..6, lifetime 3, targets 8)
	projectileMinSpeed = 20,
	projectileRadius = 6,
	projectileCount = 8,
	projectileTargets = 8,
	statusDuration = 10, -- R033 ShieldService: shields last at most 10 s and hold at most 100
	shieldValue = 100,
	counterDuration = 3, -- R033 CounterService: a counter window is at most 3 s
})
Validate.MOVE_LIMITS = LIMITS

local function boxOk(box: Types.Box?): boolean
	if box == nil then
		return true
	end
	for _, side in { box.x, box.y, box.z } do
		if not Validate.finite(side) or side <= 0 or side > LIMITS.boxSide then
			return false
		end
	end
	return Validate.finite(box.forward) and math.abs(box.forward) <= LIMITS.boxSide
end

function Validate.move(move: Types.Move): (boolean, string?)
	if not (Validate.finite(move.duration) and move.duration > 0 and move.duration <= LIMITS.duration) then
		return false, "duration"
	end
	if not (Validate.finite(move.cooldown) and move.cooldown >= 0 and move.cooldown <= LIMITS.cooldown) then
		return false, "cooldown"
	end
	if not boxOk(move.box) then
		return false, "box"
	end
	for _, hit in move.hits or {} :: { Types.Hit } do
		if not (Validate.finite(hit.at) and hit.at >= 0 and hit.at <= math.min(move.duration, LIMITS.hitAt)) then
			return false, "hit timing"
		end
		if not (Validate.finite(hit.damage) and hit.damage >= 0 and hit.damage <= LIMITS.damage) then
			return false, "hit damage"
		end
		if not (hit.stun >= 0 and hit.stun <= LIMITS.stun and (hit.ragdoll or 0) <= LIMITS.ragdoll) then
			return false, "hit stun"
		end
		if
			math.abs(hit.knockback or 0) > LIMITS.knockback
			or math.abs(hit.lift or 0) > LIMITS.knockback
			or math.abs(hit.pull or 0) > LIMITS.knockback
		then
			return false, "hit knockback"
		end
		if not boxOk(hit.box) or (hit.box == nil and move.box == nil) then
			return false, "hit box"
		end
	end
	local followUp = move.followUp
	if followUp then
		if not (followUp.presses >= 1 and followUp.presses <= 3) then
			return false, "follow-up presses"
		end
		if not (followUp.window > 0 and followUp.window <= LIMITS.statusDuration) then
			return false, "follow-up window"
		end
		if not (followUp.duration > 0 and followUp.duration <= LIMITS.duration) then
			return false, "follow-up duration"
		end
		for _, hit in followUp.hits or {} :: { Types.Hit } do
			if not (hit.damage >= 0 and hit.damage <= LIMITS.damage and hit.stun >= 0 and hit.stun <= LIMITS.stun) then
				return false, "follow-up hit"
			end
			if hit.box == nil or not boxOk(hit.box) then
				return false, "follow-up box"
			end
		end
	end
	for _, projectile in move.projectiles or {} :: { Types.Projectile } do
		if not (projectile.speed > 0 and projectile.speed <= LIMITS.projectileSpeed and projectile.range > 0) then
			return false, "projectile motion"
		end
		if (projectile.count or 1) > LIMITS.projectileCount or projectile.damage > LIMITS.damage then
			return false, "projectile size"
		end
		if
			projectile.speed < LIMITS.projectileMinSpeed
			or projectile.range / projectile.speed > Config.Projectile.MaxLifetime
		then
			return false, "projectile lifetime"
		end
		if projectile.radius <= 0 or projectile.radius > LIMITS.projectileRadius then
			return false, "projectile radius"
		end
		if (projectile.wallBounces or 0) < 0 or (projectile.wallBounces or 0) > 3 then
			return false, "projectile wall bounces"
		end
		if (projectile.maxTargets or 1) < 1 or (projectile.maxTargets or 1) > LIMITS.projectileTargets then
			return false, "projectile targets"
		end
	end
	local status = move.selfStatus
	if status then
		if
			not (Validate.finite(status.duration) and status.duration > 0 and status.duration <= LIMITS.statusDuration)
		then
			return false, "status duration"
		end
		if status.kind == "Shield" and not ((status.value or 0) > 0 and (status.value or 0) <= LIMITS.shieldValue) then
			return false, "shield value"
		end
		if status.kind == "Counter" and status.duration > LIMITS.counterDuration then
			return false, "counter duration"
		end
	end
	return true, nil
end

return table.freeze(Validate)
