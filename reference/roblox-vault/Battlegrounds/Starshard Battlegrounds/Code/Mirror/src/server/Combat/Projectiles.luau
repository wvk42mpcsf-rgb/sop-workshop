--!strict
-- Server-simulated projectiles: straight lines stepped every Heartbeat, stopped by map geometry, with
-- bounce-to-next-target, return-to-owner, pierce and reflection (Reflect status sends them back with the
-- reflector as the new owner). Clients draw them from ProjectileSpawn/Redirect/End events only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighter = require(script.Parent.Fighter)
local FighterState = require(ReplicatedStorage.Shared.Logic.FighterState)
local Hitboxes = require(script.Parent.Hitboxes)
local ProjectilePath = require(ReplicatedStorage.Shared.Logic.ProjectilePath)
local Types = require(ReplicatedStorage.Shared.Data.Types)

type Fighter = Fighter.Fighter

export type Projectile = {
	id: number,
	owner: Fighter,
	move: Types.Move,
	spec: Types.Projectile,
	position: Vector3,
	velocity: Vector3,
	traveled: number,
	range: number,
	bouncesLeft: number,
	wallBouncesLeft: number,
	returning: boolean,
	hitSet: { [Fighter]: boolean },
	hits: number,
	bornAt: number,
}

export type Hooks = {
	onHit: (projectile: Projectile, victim: Fighter) -> (),
	spawned: (projectile: Projectile) -> (),
	redirected: (projectile: Projectile) -> (),
	ended: (projectile: Projectile) -> (),
}

local Projectiles = {}

local active: { [number]: Projectile } = {}
local count = 0
local nextId = 0
local hooks: Hooks? = nil

function Projectiles.setHooks(newHooks: Hooks)
	hooks = newHooks
end

function Projectiles.spawn(
	owner: Fighter,
	move: Types.Move,
	spec: Types.Projectile,
	origin: Vector3,
	direction: Vector3,
	now: number
)
	if count >= Config.Projectile.MaxActive then
		return
	end
	nextId = nextId % 65000 + 1
	count += 1
	local projectile: Projectile = {
		id = nextId,
		owner = owner,
		move = move,
		spec = spec,
		position = origin,
		velocity = direction.Unit * spec.speed,
		traveled = 0,
		range = spec.range,
		bouncesLeft = spec.bounces or 0,
		wallBouncesLeft = math.clamp(spec.wallBounces or 0, 0, 3),
		returning = false,
		hitSet = {},
		hits = 0,
		bornAt = now,
	}
	active[projectile.id] = projectile
	if hooks then
		hooks.spawned(projectile)
	end
end

local function finish(projectile: Projectile)
	if active[projectile.id] then
		active[projectile.id] = nil
		count -= 1
		if hooks then
			hooks.ended(projectile)
		end
	end
end

local function redirect(projectile: Projectile, toward: Vector3)
	local direction = toward - projectile.position
	if direction.Magnitude < 1e-3 then
		finish(projectile)
		return
	end
	projectile.velocity = direction.Unit * projectile.spec.speed
	projectile.traveled = 0
	if hooks then
		hooks.redirected(projectile)
	end
end

local function step(projectile: Projectile, dt: number, now: number)
	if now - projectile.bornAt > Config.Projectile.MaxLifetime * 2 or projectile.owner.model.Parent == nil then
		finish(projectile)
		return
	end
	local delta = projectile.velocity * dt
	local wall = Hitboxes.castMap(projectile.position, delta)
	if wall and projectile.wallBouncesLeft > 0 and not projectile.returning then
		-- Bounce off the surface (mirror the velocity about its normal), at most `wallBounces` times.
		projectile.wallBouncesLeft -= 1
		local normal = wall.Normal
		local velocity = projectile.velocity
		projectile.position = wall.Position + normal * 0.6
		projectile.velocity = velocity - normal * (2 * velocity:Dot(normal))
		if hooks then
			hooks.redirected(projectile)
		end
		return
	end
	local nextPosition = if wall then wall.Position else projectile.position + delta
	projectile.traveled += (nextPosition - projectile.position).Magnitude
	projectile.position = nextPosition

	if projectile.returning then
		local home = Fighter.trustedPosition(projectile.owner, now)
		if (home - projectile.position).Magnitude <= 4 or wall then
			finish(projectile)
		else
			projectile.velocity = (home - projectile.position).Unit * projectile.spec.speed
		end
		return
	end

	for _, victim in Hitboxes.sphere(projectile.owner, projectile.position, projectile.spec.radius, now) do
		if not projectile.hitSet[victim] then
			projectile.hitSet[victim] = true
			if FighterState.statusValue(victim.state, "Reflect", now) ~= nil then
				-- Sent back: the reflector now owns it and it flies at the thrower.
				local thrower = projectile.owner
				projectile.owner = victim
				projectile.hitSet = { [victim] = true }
				projectile.bouncesLeft = 0
				redirect(projectile, Fighter.trustedPosition(thrower, now))
				return
			end
			if FighterState.statusValue(victim.state, "Fade", now) == nil then
				if hooks then
					hooks.onHit(projectile, victim)
				end
				projectile.hits += 1
				local spec = projectile.spec
				local spent = ProjectilePath.targetsLeft(spec.maxTargets, spec.bounces, spec.pierce, projectile.hits)
					<= 0
				if spent and not spec.returns then
					finish(projectile)
					return
				end
				if projectile.bouncesLeft > 0 then
					projectile.bouncesLeft -= 1
					local exclude = table.clone(projectile.hitSet)
					exclude[projectile.owner] = true
					local nextTarget = Hitboxes.nearest(projectile.position, 40, exclude, now)
					if nextTarget then
						redirect(projectile, Fighter.trustedPosition(nextTarget, now))
						return
					end
				end
				if projectile.spec.returns then
					projectile.returning = true
					projectile.velocity = (Fighter.trustedPosition(projectile.owner, now) - projectile.position).Unit
						* projectile.spec.speed
					if hooks then
						hooks.redirected(projectile)
					end
					return
				end
				if not projectile.spec.pierce then
					finish(projectile)
					return
				end
			end
		end
	end

	if wall or projectile.traveled >= projectile.range then
		if projectile.spec.returns and not wall then
			projectile.returning = true
			projectile.velocity = (Fighter.trustedPosition(projectile.owner, now) - projectile.position).Unit
				* projectile.spec.speed
			if hooks then
				hooks.redirected(projectile)
			end
		else
			finish(projectile)
		end
	end
end

function Projectiles.step(dt: number, now: number)
	for _, projectile in active do
		step(projectile, dt, now)
	end
end

function Projectiles.clearOwner(owner: Fighter)
	for _, projectile in active do
		if projectile.owner == owner then
			finish(projectile)
		end
	end
end

return Projectiles
