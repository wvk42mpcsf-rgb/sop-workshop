-- R093/R094: horizontal speed allowances (dash, push, knockback) must never widen the allowed RISE. A grant
-- carries a horizontal speed and a separate vertical (upward) speed from its velocity's Y; only vertical grants,
-- the jump rise (ballistic, with gravity) and the vertical slack raise the rise budget. Each exploit case fakes
-- an upward root during a horizontal grant (held across a movement-guard sample), then attacks a dummy floating
-- at the faked height. The controls rise for real: a launch knockback and a jump during a dash.
local World = require("./harness/World")
local Boot = require("./harness/Boot")
local CFrame = require("@lune/roblox").CFrame

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)
local GRAVITY = 196.2

local cases = {}
local _ = World

local function place(fighter, position)
	fighter.model:PivotTo(CFrame.lookAt(position, position + FORWARD))
end

local function setup(world)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, "Shield", v(0, 3, 0), FORWARD)
	world.advance(1)
	return s, player, fighter
end

-- The client re-asserts a root position every frame for `seconds` (position may be a function of time).
local function hold(world, fighter, position: any, seconds: number)
	local frames = math.max(1, math.floor(seconds * 60 + 0.5))
	for _ = 1, frames do
		local at = if type(position) == "function" then position(world.now) else position
		place(fighter, at)
		world.advance(1 / 60)
	end
end

local LAUNCH: any = { id = "Test.Launch", name = "Launch", kind = "Melee", hint = "", duration = 0.1, cooldown = 0 }

local function knockAva(s, ava, hit)
	local source = Boot.dummy(s, "Stone", v(0, 3, 6), FORWARD)
	s.CombatService.applyHit(source, ava, hit, LAUNCH, v(0, 3, 6), false)
	return source
end

local function m1Hits(s, player, fighter, dummy, position)
	Boot.useMove(s, player, 0, FORWARD)
	hold(s.world, fighter, position, 0.4)
	return #Boot.hitsOn(s, dummy)
end

-- ───────── exploits (each failed before the fix) ─────────

cases["rise: an upward spoof during a dash is not trusted for an M1"] = function(world)
	local s, player, ava = setup(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 23, -4), BACK)
	world.client("Dash", player, { Direction = 2, Aim = FORWARD }) -- side dash: a horizontal grant only
	local up = v(0, 23, 0)
	hold(world, ava, up, 0.3)
	assert(m1Hits(s, player, ava, dummy, up) == 0, "a 20-stud fake rise during a dash landed an M1")
end

cases["rise: an upward spoof during a horizontal knockback is not trusted for an M1"] = function(world)
	local s, player, ava = setup(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 23, -4), BACK)
	knockAva(s, ava, { at = 0, damage = 1, stun = 0, knockback = 60 })
	local up = v(0, 23, 0)
	hold(world, ava, up, 0.3)
	assert(m1Hits(s, player, ava, dummy, up) == 0, "a 20-stud fake rise during a knockback landed an M1")
end

cases["rise: an upward spoof during a horizontal push (Shield Charge) is not trusted for an M1"] = function(world)
	local s, player, ava = setup(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 23, -4), BACK)
	Boot.useMove(s, player, Boot.slotOf(s, ava, "Shield.ShieldCharge"), FORWARD)
	local up = v(0, 23, 0)
	hold(world, ava, up, 0.7) -- the charge lasts 0.65 s; its grant runs to 0.9 s
	assert(m1Hits(s, player, ava, dummy, up) == 0, "a 20-stud fake rise during a charge landed an M1")
end

-- ───────── controls (pass before and after) ─────────

cases["rise (control): a legit launch knockback, then an M1 at the top of the arc, hits"] = function(world)
	local s, player, ava = setup(world)
	knockAva(s, ava, { at = 0, damage = 1, stun = 0, lift = 80 })
	local packet = world.sentOf("Knockback", player)[1]
	assert(packet, "no knockback packet")
	local vy = packet.Velocity.Y
	local start = world.now
	-- The owning client flies the launch arc (no horizontal knockback here).
	local function arc(t: number)
		local dt = t - start
		return v(0, 3 + vy * dt - GRAVITY / 2 * dt * dt, 0)
	end
	hold(world, ava, arc, 0.35)
	local top = arc(start + vy / GRAVITY).Y
	local dummy = Boot.dummy(s, "Stone", v(0, top, -4), BACK)
	assert(top > 15, `the launch only rose to {top}`)
	assert(m1Hits(s, player, ava, dummy, arc) == 1, "an M1 at the top of a real launch missed")
end

cases["rise (control): a legit jump during a dash, then an M1 in the air, hits"] = function(world)
	local s, player, ava = setup(world)
	world.client("Dash", player, { Direction = 2, Aim = FORWARD })
	local start = world.now
	local function jump(t: number)
		local dt = t - start
		return v(0, math.max(3, 3 + 50 * dt - GRAVITY / 2 * dt * dt), 0)
	end
	hold(world, ava, jump, 0.25) -- the dash keeps Ava busy for 0.22 s
	local dummy = Boot.dummy(s, "Stone", v(0, jump(start + 0.33).Y, -4), BACK)
	assert(m1Hits(s, player, ava, dummy, jump) == 1, "an M1 during a real jump missed")
end

return cases
