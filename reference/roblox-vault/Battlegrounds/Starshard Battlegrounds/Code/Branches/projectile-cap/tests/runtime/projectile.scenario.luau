-- Server projectiles through the real path: Net.UseMove -> CombatService.startMove -> Projectiles (stepped on
-- Heartbeat, stopped by workspace:Raycast geometry) -> applyHit, with the spawn/redirect/end Net events.
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

local function events(world, name: string): { any }
	return world.sentOf(name)
end

cases["projectile: spawn, hit a dummy, fly home, end (Ricochet Buckler)"] = function(world)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, "Shield", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -20), BACK)
	local hp = dummy.state.hp
	Boot.useMove(s, ava, 1, FORWARD) -- Ricochet Buckler
	world.advance(0.2)
	local spawned = events(world, "ProjectileSpawn")
	assert(#spawned == 1, `one ProjectileSpawn, got {#spawned}`)
	assert(spawned[1].Move == "Shield.RicochetBuckler", spawned[1].Move)
	assert(spawned[1].Velocity.Unit:Dot(FORWARD) > 0.99, "flies along the aim")
	world.advance(2)
	local fx = Boot.hitsOn(s, dummy)
	assert(#fx == 1 and fx[1].Kind == 0, `one clean hit, got {#fx}`)
	assert(Boot.near(hp - dummy.state.hp, 7), `buckler damage {hp - dummy.state.hp}`)
	assert(#events(world, "ProjectileRedirect") >= 1, "turned for home")
	local ended = events(world, "ProjectileEnd")
	assert(#ended == 1 and ended[1].Id == spawned[1].Id, "ended once")
	assert(ended[1].Position.Magnitude < 8, "ended back at the thrower")
end

cases["projectile: a wall stops it short of the dummy behind it"] = function(world)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, "Shield", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -20), BACK)
	world.part(v(20, 12, 1), v(0, 6, -10), "Wall")
	Boot.useMove(s, ava, 1, FORWARD)
	world.advance(2)
	assert(#Boot.hitsOn(s, dummy) == 0, "hit through a wall")
	local ended = events(world, "ProjectileEnd")
	assert(#ended == 1, `one ProjectileEnd, got {#ended}`)
	assert(math.abs(ended[1].Position.Z - -9.5) < 0.6, `ended at the wall face, z = {ended[1].Position.Z}`)
end

-- R178 (projectile-vfx-cap drop): Spawn/Redirect carry the server-set owner UserId (cosmetic VFX priority only);
-- a reflection hands it to the reflector, and a dummy owner is 0.
cases["projectile: Owner is the thrower's UserId, and a reflection hands it to the reflector"] = function(world)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, "Shield", v(0, 3, 0), FORWARD)
	local _, ben = Boot.player(s, "Ben", 1002, "Stone", v(0, 3, -20), BACK)
	s.FighterState.addStatus(ben.state, { kind = "Reflect", duration = 5, value = 0 }, world.now)
	Boot.useMove(s, ava, 1, FORWARD)
	world.advance(0.2)
	local spawned = events(world, "ProjectileSpawn")
	assert(#spawned == 1 and spawned[1].Owner == 1001, `spawn Owner {spawned[1] and spawned[1].Owner}`)
	world.advance(2)
	local redirects = events(world, "ProjectileRedirect")
	assert(#redirects >= 1, "reflected")
	assert(redirects[1].Owner == 1002, `the reflector owns it now, got {redirects[1].Owner}`)
end

cases["projectile: a dummy's shot has Owner 0 (unknown, never local)"] = function(world)
	local s = Boot.server(world)
	local dummy = Boot.dummy(s, "Shield", v(0, 3, 0), FORWARD)
	Boot.dummy(s, "Stone", v(0, 3, -20), BACK)
	assert(s.CombatService.requestMove(dummy, 1, FORWARD, false), "dummy threw")
	world.advance(0.2)
	local spawned = events(world, "ProjectileSpawn")
	assert(#spawned == 1 and spawned[1].Owner == 0, `dummy spawn Owner {spawned[1] and spawned[1].Owner}`)
end

return cases
