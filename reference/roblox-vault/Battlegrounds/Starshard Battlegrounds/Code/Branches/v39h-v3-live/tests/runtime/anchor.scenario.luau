-- R080-R085: every hit and effect origin is anchored on the server's trusted position (Fighter.trustedPosition),
-- never on the raw replicated root, which the owning client controls. Box hits (M1, skills, grabs, AoE), the
-- dash strike, projectile spawns, rushes and the batch-2 hero behaviors all start from it. The trusted position
-- is the root clamped into what the movement guard could allow since its last legal sample (horizontal speed
-- budget from walk speed plus server-granted allowances, a rise/fall limit) and never past a wall.
-- Each exploit case teleports (or lifts) the attacker's root in the same frame as the attack, before the
-- movement guard's next sample, the way an exploiting client would.
local World = require("./harness/World")
local Boot = require("./harness/Boot")
local Motion = require("./harness/Motion")
local CFrame = require("@lune/roblox").CFrame

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

local function teleport(fighter, position)
	fighter.model:PivotTo(CFrame.lookAt(position, position + FORWARD))
end

-- The exploiting client keeps re-asserting a spoofed root every frame (after the guard snaps it back too).
local spoofed: { [any]: any } = {}
local function hold(world, seconds: number)
	local frames = math.max(1, math.floor(seconds * 60 + 0.5))
	for _ = 1, frames do
		for fighter, position in spoofed do
			teleport(fighter, position)
		end
		world.advance(1 / 60)
	end
end

local function spoof(fighter, position)
	spoofed[fighter] = position
	teleport(fighter, position)
end

-- Player at the origin, a second of standing still (the guard has sampled it), then the exploit.
local function setup(world, heroId: string?, options: { floor: boolean? }?)
	table.clear(spoofed)
	local s = Boot.server(world, options)
	local player, fighter = Boot.player(s, "Ava", 1001, heroId, v(0, 3, 0), FORWARD)
	world.advance(1)
	return s, player, fighter
end

local function use(s, player, fighter, moveId: string, wait: number)
	Boot.useMove(s, player, Boot.slotOf(s, fighter, moveId), FORWARD)
	hold(s.world, wait)
end

-- ───────── controls (pass before and after) ─────────

cases["anchor (control): a legit M1 next to a dummy hits"] = function(world)
	local s, ava = setup(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.4)
	assert(#Boot.hitsOn(s, dummy) == 1, "a legit M1 missed")
end

cases["anchor (control): an M1 right after walking at full speed still hits"] = function(world)
	local s, ava, shield = setup(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -15), BACK)
	-- Walk 11 studs in 0.75 s (about the hero's walk speed), sampled by the guard on the way.
	for step = 1, 45 do
		teleport(shield, v(0, 3, -step * 11 / 45))
		world.advance(1 / 60)
	end
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.4)
	assert(#Boot.hitsOn(s, dummy) == 1, "an M1 after a legit walk missed")
end

cases["anchor (control): a lagging (150 ms) legit Shield Charge hits"] = function(world)
	local s = Boot.server(world)
	local ava, shield = Boot.player(s, "Ava", 1001, "Shield", v(0, 3, 0), FORWARD, 0.15)
	Motion.install(world)
	world.advance(1)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -12), BACK)
	use(s, ava, shield, "Shield.ShieldCharge", 0.6)
	assert(#Boot.hitsOn(s, dummy) == 1, "a lagging legit charge missed")
end

-- ───────── teleport then attack ─────────

cases["anchor: teleport then M1 does not hit"] = function(world)
	local s, ava, shield = setup(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -33), BACK)
	spoof(shield, v(0, 3, -30))
	Boot.useMove(s, ava, 0, FORWARD)
	hold(world, 0.4)
	assert(#Boot.hitsOn(s, dummy) == 0, "an M1 hit from a teleported spot 30 studs away")
end

cases["anchor: teleport then dash strike does not hit"] = function(world)
	local s, ava, shield = setup(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -48), BACK)
	spoof(shield, v(0, 3, -45))
	world.client("Dash", ava, { Direction = 0, Aim = FORWARD })
	hold(world, 0.4)
	assert(#Boot.hitsOn(s, dummy) == 0, "a dash strike hit from a teleported spot 45 studs away")
end

cases["anchor: teleport then a skill box (Ground Pound AoE) does not hit"] = function(world)
	local s, ava, stone = setup(world, "Stone")
	local dummy = Boot.dummy(s, "Shield", v(0, 3, -32), BACK)
	spoof(stone, v(0, 3, -30))
	use(s, ava, stone, "Stone.GroundPound", 0.8)
	assert(#Boot.hitsOn(s, dummy) == 0, "Ground Pound hit around a teleported spot")
end

cases["anchor: teleport then a grab (Big Hug) does not hit"] = function(world)
	local s, ava, stone = setup(world, "Stone")
	local dummy = Boot.dummy(s, "Shield", v(0, 3, -33), BACK)
	spoof(stone, v(0, 3, -30))
	use(s, ava, stone, "Stone.BigHug", 0.8)
	assert(#Boot.hitsOn(s, dummy) == 0, "a grab caught a dummy from a teleported spot")
end

cases["anchor: teleport past a wall then a projectile spawns on the trusted side"] = function(world)
	local s, ava, ember = setup(world, "Ember")
	world.part(v(30, 12, 1), v(0, 6, -6), "Wall")
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -30), BACK)
	spoof(ember, v(0, 3, -20)) -- through the wall
	use(s, ava, ember, "Ember.EmberShot", 1.0)
	assert(#Boot.hitsOn(s, dummy) == 0, "a shot spawned at the teleported spot behind the wall")
end

cases["anchor: an instant vertical spoof (root lifted 37 studs) does not hit"] = function(world)
	local s, ava, shield = setup(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 40, -4), BACK)
	spoof(shield, v(0, 40, 0))
	Boot.useMove(s, ava, 0, FORWARD)
	hold(world, 0.4)
	assert(#Boot.hitsOn(s, dummy) == 0, "an M1 hit from a root lifted 37 studs")
end

cases["anchor: a held vertical spoof is never accepted by the movement guard"] = function(world)
	local s, ava, shield = setup(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 40, -4), BACK)
	-- The exploiting client keeps its root up there (re-asserting it every frame) for a whole second.
	spoof(shield, v(0, 40, 0))
	hold(world, 1)
	Boot.useMove(s, ava, 0, FORWARD)
	hold(world, 0.4)
	assert(shield.lastLegal.Y < 10, `the guard accepted a 37-stud rise (lastLegal y = {shield.lastLegal.Y})`)
	assert(#Boot.hitsOn(s, dummy) == 0, "an M1 hit from a held vertical spoof")
end

-- ───────── batch-2 heroes (behavior modules) ─────────

cases["anchor: Talonix Chain Dash after a teleport does not route from the teleported spot"] = function(world)
	local s, ava, talonix = setup(world, "Talonix")
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -46), BACK)
	s.FighterState.addStatus(dummy.state, { kind = "Mark", duration = 4, value = 0 }, world.now)
	spoof(talonix, v(0, 3, -40))
	use(s, ava, talonix, "Talonix.ChainDash", 1.0)
	assert(#Boot.hitsOn(s, dummy) == 0, "Chain Dash hopped to a tagged dummy from a teleported spot")
end

cases["anchor: Skipstep Blink Chain after a teleport does not seek from the teleported spot"] = function(world)
	local s, ava, skip = setup(world, "Hopscotch")
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -45), BACK)
	teleport(skip, v(0, 3, -30))
	Boot.useMove(s, ava, Boot.slotOf(s, skip, "Hopscotch.BlinkChain"), FORWARD)
	world.advance(0.6)
	assert(#Boot.hitsOn(s, dummy) == 0, "Blink Chain blinked behind a dummy found from a teleported spot")
end

cases["anchor: Ferrovane Magnetic Yank after a teleport does not hit"] = function(world)
	local s, ava, ferro = setup(world, "Ferrovane")
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -38), BACK)
	spoof(ferro, v(0, 3, -30))
	use(s, ava, ferro, "Ferrovane.MagneticYank", 0.8)
	assert(#Boot.hitsOn(s, dummy) == 0, "Magnetic Yank hit from a teleported spot")
end

cases["anchor: Hexcharge Detonate burst after a teleport does not hit"] = function(world)
	local s, ava, hex = setup(world, "Hexcharge")
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -33), BACK)
	spoof(hex, v(0, 3, -30))
	use(s, ava, hex, "Hexcharge.Detonate", 0.8)
	assert(#Boot.hitsOn(s, dummy) == 0, "the burst went off around a teleported spot")
end

-- ───────── allowance farming ─────────

cases["anchor: a server blink's speed allowance can't be spent on a teleport"] = function(world)
	local s, ava, skip = setup(world, "Hopscotch")
	use(s, ava, skip, "Hopscotch.BlinkChain", 0.1) -- nobody ahead: a forward blink the server places
	local at = skip.root.Position
	local dummy = Boot.dummy(s, "Stone", at + v(0, 0, -53), BACK)
	spoof(skip, at + v(0, 0, -50))
	hold(world, 0.3) -- inside the blink's allowance window
	Boot.useMove(s, ava, 0, FORWARD)
	hold(world, 0.4)
	assert(#Boot.hitsOn(s, dummy) == 0, "the blink's allowance let an M1 land 50 studs from the blink spot")
end

cases["anchor: stacked allowances (charge, then dash) don't widen the trusted radius"] = function(world)
	local s, ava, shield = setup(world, "Shield")
	Motion.install(world)
	use(s, ava, shield, "Shield.ShieldCharge", 0.7)
	world.client("Dash", ava, { Direction = 2, Aim = FORWARD }) -- a slower allowance on top of the charge's
	world.advance(0.35)
	local at = shield.lastLegal
	local dummy = Boot.dummy(s, "Stone", at + v(0, 0, -59), BACK)
	-- Hold a 55-stud teleport while the stacked allowance is alive, then swing.
	spoof(shield, at + v(0, 0, -55))
	hold(world, 0.6)
	Boot.useMove(s, ava, 0, FORWARD)
	hold(world, 0.4)
	assert(#Boot.hitsOn(s, dummy) == 0, "stacked allowances let a held 55-stud teleport land an M1")
end

return cases
