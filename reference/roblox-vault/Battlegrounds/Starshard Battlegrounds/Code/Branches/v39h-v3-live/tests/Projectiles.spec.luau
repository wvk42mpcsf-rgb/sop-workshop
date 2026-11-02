-- R033: projectile, shield, counter and mobility moves are registered in our data and limited by
-- Validate.move; clients draw projectiles only from the spawn/redirect/end events (no per-frame sync).
local fs = require("@lune/fs")

local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local MoveLookup = require("../src/shared/Logic/MoveLookup")
local ProjectilePath = require("../src/shared/Logic/ProjectilePath")
local Validate = require("../src/shared/Logic/Validate")
local expect = require("./lib/expect")

local cases = {}

local function find(id: string): any
	for _, hero in HeroRegistry.order do
		for _, move in MoveLookup.all(hero) do
			if move.id == id then
				return move
			end
		end
	end
	error(`move {id} is not registered`)
end

cases["R033 behavior moves are registered with the right primitive"] = function()
	local buckler = find("Shield.RicochetBuckler")
	expect.equal(buckler.kind, "Projectile")
	expect.truthy(buckler.projectiles[1].bounces == 2 and buckler.projectiles[1].returns, "buckler bounces home")
	expect.equal(find("Ember.EmberShot").projectiles[1].count, 3)
	expect.equal(find("Stone.BoulderLob").kind, "Projectile")
	local bubble = find("Prism.Bubble")
	expect.equal(bubble.selfStatus.kind, "Shield")
	expect.equal(bubble.selfStatus.value, 25)
	expect.equal(find("Shield.RallyStance").selfStatus.kind, "Counter")
	expect.equal(find("Ember.BlazeDash").kind, "Rush")
	expect.equal(find("Ember.FlareHover").selfStatus.kind, "Hover")
	expect.equal(find("Prism.Fade").selfStatus.kind, "Fade")
end

cases["projectile flight is extrapolated from the server launch time, clamped"] = function()
	expect.equal(ProjectilePath.age(100, 100.25, 3), 0.25)
	expect.equal(ProjectilePath.age(100, 99, 3), 0) -- clock skew never draws a shot behind its origin
	expect.equal(ProjectilePath.age(100, 160, 3), 3) -- a lost end event can't fly forever
	expect.equal(ProjectilePath.age(0 / 0, 1, 3), 0)
end

cases["projectiles stop after their target cap"] = function()
	expect.equal(ProjectilePath.targetsLeft(nil, nil, nil, 1), 0) -- plain shot: one target
	expect.equal(ProjectilePath.targetsLeft(nil, 2, nil, 1), 2) -- bounces add targets
	expect.equal(ProjectilePath.targetsLeft(nil, nil, true, 7), 1) -- piercing caps at 8
	expect.equal(ProjectilePath.targetsLeft(3, nil, true, 3), 0)
	expect.equal(ProjectilePath.targetsLeft(50, nil, true, 0), 8) -- data can't raise the hard cap
end

local function shot(overrides: { [string]: any }): any
	local projectile: { [string]: any } = { at = 0.1, speed = 100, range = 60, radius = 2, damage = 5, stun = 0.4 }
	for key, value in overrides do
		projectile[key] = value
	end
	return { duration = 0.5, cooldown = 5, projectiles = { projectile } }
end

cases["server limits for projectile, shield and counter data (R033 clamps)"] = function()
	expect.truthy(Validate.move(shot({})), "a normal shot passes")
	expect.equal(select(2, Validate.move(shot({ speed = 400 }))), "projectile motion")
	expect.equal(select(2, Validate.move(shot({ speed = 10, range = 20 }))), "projectile lifetime")
	expect.equal(select(2, Validate.move(shot({ speed = 30, range = 200 }))), "projectile lifetime")
	expect.equal(select(2, Validate.move(shot({ radius = 20 }))), "projectile radius")
	expect.equal(select(2, Validate.move(shot({ maxTargets = 40 }))), "projectile targets")
	local bigShield: any = { duration = 0.3, cooldown = 5, selfStatus = { kind = "Shield", duration = 4, value = 500 } }
	expect.equal(select(2, Validate.move(bigShield)), "shield value")
	local longShield: any =
		{ duration = 0.3, cooldown = 5, selfStatus = { kind = "Shield", duration = 60, value = 20 } }
	expect.equal(select(2, Validate.move(longShield)), "status duration")
	local longCounter: any =
		{ duration = 0.3, cooldown = 5, selfStatus = { kind = "Counter", duration = 5, value = 9 } }
	expect.equal(select(2, Validate.move(longCounter)), "counter duration")
end

-- Static checks: the schema has no per-frame projectile stream, and the client renders projectiles only
-- from the three projectile events.
cases["no per-frame projectile replication in the network schema"] = function()
	local schema = fs.readFile("net/game.blink")
	local projectileEvents = {}
	for name in string.gmatch(schema, "event%s+(Projectile%w*)") do
		table.insert(projectileEvents, name)
	end
	table.sort(projectileEvents)
	expect.equal(table.concat(projectileEvents, ","), "ProjectileEnd,ProjectileRedirect,ProjectileSpawn")
	for _, name in { "ProjectileSpawn", "ProjectileRedirect" } do
		local body = string.match(schema, `event%s+{name}%s*(%b\{\})`)
		expect.truthy(body and string.find(body, "Type: Reliable", 1, true), `{name} is reliable`)
		expect.truthy(body and string.find(body, "ServerTime", 1, true), `{name} carries ServerTime`)
	end
end

cases["client draws projectiles only from spawn/redirect/end events"] = function()
	local source = fs.readFile("src/client/Controllers/CombatFx.luau")
	local used = {}
	for name in string.gmatch(source, "Net%.(Projectile%w*)") do
		used[name] = true
	end
	expect.truthy(used.ProjectileSpawn and used.ProjectileRedirect and used.ProjectileEnd, "all three handled")
	for name in used do
		expect.truthy(
			name == "ProjectileSpawn" or name == "ProjectileRedirect" or name == "ProjectileEnd",
			`unexpected projectile event {name}`
		)
	end
	expect.truthy(string.find(source, "ProjectilePath.age", 1, true), "client extrapolates from the server time")
end

return cases
