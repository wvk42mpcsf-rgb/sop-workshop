-- codex/movement-optin: gaps 2, 6 and 9a (Claude's Starshard Feel Gap Review 2026-10-23) against the REAL server.
-- Gap 7 (aim help) is client-only direction bending; its guarantees (cone, range, walls) are in
-- tests/MovementFeel.spec.luau, and here the server still refuses hits a bent aim can't reach.
local roblox = require("@lune/roblox")
local Boot = require("./harness/Boot")
local Motion = require("./harness/Motion")

local CFrame = roblox.CFrame
local Vector3 = roblox.Vector3
local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)
local LEFT = v(-1, 0, 0) -- Direction 2 with aim -Z (right = forward x up = +X)

local cases = {}

local function lungesTo(world: any, player: any, since: number?): { any }
	local list = {}
	for _, packet in world.sent do
		if packet.event == "Lunge" and packet.to == player and packet.at >= (since or -math.huge) then
			table.insert(list, packet)
		end
	end
	return list
end

-- A simulated predicting client (Controllers/Motion.predictDash): the body starts moving at the press, the
-- request reaches the server `delay` later, the server's Lunge echo is adopted (not driven twice), and a dash
-- with no echo by ping + RefuseAfter snaps back to its start with zero velocity. `honest = false` never snaps.
local function client(world: any, s: any, fighter: any, ping: number, delay: number?)
	local c = { active = nil :: any, maxStrikes = 0, refused = 0 }
	table.insert(world.preStep, function(dt: number)
		c.maxStrikes = math.max(c.maxStrikes, fighter.strikes)
		local p = c.active
		if not p then
			return
		end
		local root = fighter.root
		if world.now <= p.pressAt + s.Config.Dash.Duration then
			fighter.model:PivotTo(CFrame.new(root.Position + p.velocity * dt) * root.CFrame.Rotation)
		end
		local echoed = #lungesTo(world, p.player, p.pressAt) > 0
		if echoed then
			if world.now > p.pressAt + s.Config.Dash.Duration then
				c.active = nil
			end
		elseif world.now >= p.pressAt + math.min(ping * 2, 0.3) + s.Config.Feel.Movement.Dash.RefuseAfter then
			if p.honest then
				fighter.model:PivotTo(CFrame.new(p.origin) * root.CFrame.Rotation)
				root.AssemblyLinearVelocity = Vector3.zero
			end
			c.refused += 1
			c.active = nil
		end
	end)
	function c.dash(player: any, direction: number, dir: any, distance: number, honest: boolean?)
		c.active = {
			player = player,
			pressAt = world.now,
			origin = fighter.root.Position,
			velocity = dir * (distance / s.Config.Dash.Duration),
			honest = honest ~= false,
		}
		world.advance(delay or ping) -- the request is in flight while the body already moves
		world.client("Dash", player, { Direction = direction, Aim = FORWARD })
	end
	return c
end

local function setup(world: any, ping: number)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD, ping)
	return s, player, fighter
end

-- ───────── gap 2: predicted dashes ─────────

-- Realistic Roblox order is "position and intent travel together"; this harness shows the moved body to the
-- server a FULL `delay` before the intent arrives, which is the harsh case for the guard.
for _, net in { { ping = 0.15, delay = 0.15 }, { ping = 0.3, delay = 0.15 }, { ping = 0.05, delay = 0.05 } } do
	local ping = net.ping
	cases[`gap 2 (a)+(b): 20 predicted dashes, ping {ping * 1000} ms, intent {net.delay * 1000} ms late: 0 strikes`] = function(
		world
	)
		local s, player, fighter = setup(world, ping)
		local c = client(world, s, fighter, ping, net.delay)
		local before = #lungesTo(world, player)
		for i = 1, 20 do
			local back = i % 5 == 0
			local start = fighter.root.Position
			c.dash(player, if back then 1 else 2, if back then BACK else LEFT, if back then 16 else 12)
			assert((fighter.root.Position - start).Magnitude > 1, "(a) the body moved before the server answered")
			world.advance((if back then s.Config.Dash.FrontBackCooldown else s.Config.Dash.SideCooldown) + 0.1)
		end
		assert(#lungesTo(world, player) - before == 20, `server granted {#lungesTo(world, player) - before} of 20`)
		assert(c.refused == 0, `{c.refused} predicted dashes refused`)
		assert(c.maxStrikes == 0, `(b) predicted dashes drew {c.maxStrikes} guard strike(s)`)
		world.assertClean("predicted dashes")
	end
end

cases["gap 2 (c): a predicted dash on cooldown is refused: snap back, no strike, no stuck velocity"] = function(world)
	local s, player, fighter = setup(world, 0.15)
	local c = client(world, s, fighter, 0.15)
	c.dash(player, 2, LEFT, 12)
	world.advance(0.5)
	local origin = fighter.root.Position
	local trusted = fighter.lastLegal
	local since = world.now
	c.dash(player, 2, LEFT, 12) -- still on its 2 s cooldown
	world.advance(1.0) -- past the client's snap-back and the server's wait
	assert(#lungesTo(world, player, since) == 0, "the server granted a dash on cooldown")
	assert(c.refused == 1, "the client saw the refusal")
	assert((fighter.root.Position - origin).Magnitude <= s.Config.Movement.Slack, "snapped back within Slack")
	assert(fighter.root.AssemblyLinearVelocity.Magnitude < 1e-6, "no stuck velocity")
	assert(c.maxStrikes == 0, `a refused dash drew {c.maxStrikes} strike(s)`)
	assert((fighter.lastLegal - trusted).Magnitude <= s.Config.Movement.Slack, "the trusted spot never followed it")
	world.assertClean("refused dash")
end

cases["gap 2 anti-abuse: a refused dash that does NOT come back gains nothing over walking"] = function(world)
	local s, player, fighter = setup(world, 0.15)
	local c = client(world, s, fighter, 0.15)
	c.dash(player, 2, LEFT, 12)
	world.advance(0.5)
	local origin = fighter.root.Position
	local pressAt = world.now
	c.dash(player, 2, LEFT, 12, false) -- refused, and this "client" keeps the 12 studs
	local farthestTrust = 0
	while world.now < fighter.forgiveUntil do
		local trusted = s.Fighter.trustedPosition(fighter, world.now)
		farthestTrust = math.max(farthestTrust, (trusted - origin).Magnitude)
		world.advance(1 / 60)
	end
	-- During the wait the hit origin never follows the refused dash (it stays within walking of the start).
	local walk = fighter.hero.walkSpeed * s.Config.Movement.Tolerance
	local trustBound = walk * s.Config.Movement.TrustWindow + s.Config.Movement.TrustSlack + s.Config.Movement.Slack
	assert(farthestTrust <= trustBound, `hit origin followed the refused dash {farthestTrust} studs`)
	world.advance(1.0)
	local elapsed = world.now - pressAt
	local moved = (fighter.root.Position - origin).Magnitude
	assert(moved <= walk * elapsed + s.Config.Movement.Slack, `kept {moved} studs in {elapsed} s (more than walking)`)
end

cases["gap 2 anti-abuse: dash spam is held to the server cooldown and the dash range"] = function(world)
	local s, player, fighter = setup(world, 0.15)
	Motion.install(world)
	local since = world.now
	local start = fighter.root.Position
	for _ = 1, 20 do
		world.client("Dash", player, { Direction = 2, Aim = FORWARD })
		world.advance(0.1)
	end
	local granted = lungesTo(world, player, since)
	assert(#granted == 1, `20 presses in 2 s granted {#granted} side dashes (cooldown 2 s)`)
	local studs = granted[1].data.Velocity.Magnitude * granted[1].data.Duration
	assert(studs <= s.Config.Dash.SideDistance + 1e-3, `one side dash drove {studs} studs`)
	assert((fighter.root.Position - start).Magnitude > 1, "it moved")
	-- Spam can't keep the guard asleep either: at most one forgiveness per ForgiveEvery.
	assert(fighter.forgiveArmedAt >= since, "a refusal armed the window")
	local windows = 0
	local last = fighter.forgiveArmedAt
	for _ = 1, 10 do
		world.client("Dash", player, { Direction = 2, Aim = FORWARD })
		if fighter.forgiveArmedAt ~= last then
			windows += 1
			last = fighter.forgiveArmedAt
		end
		world.advance(0.05)
	end
	assert(windows <= 1, `{windows} forgiveness windows in 0.5 s`)
end

cases["gap 2 (d): the forward dash is not predicted: its grant opens at the request, a side dash's earlier"] = function(
	world
)
	local s, player, fighter = setup(world, 0.3)
	local t = world.now
	world.client("Dash", player, { Direction = 0, Aim = FORWARD })
	local forward = fighter.allowances[#fighter.allowances]
	assert(forward and math.abs(forward.from - t) < 1e-6, "the forward dash got an early (predicted) grant")
	world.advance(s.Config.Dash.FrontBackCooldown + 0.5)
	t = world.now
	world.client("Dash", player, { Direction = 2, Aim = FORWARD })
	local side = fighter.allowances[#fighter.allowances]
	local lead = s.Config.Movement.MaxGrantLag - s.Config.Movement.GrantLagMargin
	assert(side and math.abs(side.from - (t - lead)) < 1e-6, "a side dash opens one (capped) trip early")
end

-- ───────── gap 6: M1 step-in ─────────

cases["gap 6 (a)+(d): a dummy 1 stud past reach: M1 1, 2 and 3 connect, 0 strikes"] = function(world)
	local s, player, fighter = setup(world, 0)
	local motion = Motion.install(world)
	local reach = 2.5 + 2.5 -- default M1 box: forward 2.5 + half depth (MovementFeel.boxReach)
	local MovementFeel = world.require("ReplicatedStorage.Shared.Logic.MovementFeel")
	reach = MovementFeel.boxReach(fighter.hero.m1.chain[1].box)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -(reach + 1)), BACK)
	local maxStrikes = 0
	table.insert(world.preStep, function()
		maxStrikes = math.max(maxStrikes, fighter.strikes)
	end)
	for i = 1, 3 do
		Boot.useMove(s, player, 0, FORWARD)
		world.advance(0.36)
		assert(#Boot.hitsOn(s, dummy) == i, `M1 {i} connected ({#Boot.hitsOn(s, dummy)} hits)`)
	end
	assert(#motion.lunges >= 1, "the first M1 stepped in")
	for _, lunge in motion.lunges do
		local studs = lunge.velocity.Magnitude * lunge.duration
		assert(studs <= s.Config.Feel.Movement.StepIn.Distance + 1e-3, `a {studs}-stud step`)
	end
	assert(#motion.clips == 0, "the step clipped into the map")
	assert(maxStrikes == 0, `step-in drew {maxStrikes} strike(s)`)
	assert(s.Config.ComboCap.Normal == 35 and s.Config.ComboCap.Surge == 45, "caps unchanged")
	world.assertClean("step-in")
end

cases["gap 6 (c): an M1 into empty air moves the attacker 0 studs"] = function(world)
	local s, player, fighter = setup(world, 0)
	local motion = Motion.install(world)
	local start = fighter.root.Position
	for _ = 1, 3 do
		Boot.useMove(s, player, 0, FORWARD)
		world.advance(0.36)
	end
	assert(#motion.lunges == 0, `{#motion.lunges} step(s) with nobody there`)
	assert((fighter.root.Position - start).Magnitude < 1e-3, "the attacker moved")
end

cases["gap 6 anti-abuse: a wall between you and the target: no step through it"] = function(world)
	local s, player, fighter = setup(world, 0)
	local motion = Motion.install(world)
	world.part(v(30, 12, 1), v(0, 6, -1.6), "Wall")
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -5), BACK)
	Boot.useMove(s, player, 0, FORWARD)
	world.advance(0.4)
	assert(#motion.clips == 0, "the step went into the wall")
	assert(fighter.root.Position.Z > -1.6, `the attacker ended at z = {fighter.root.Position.Z} (past the wall)`)
	assert(#Boot.hitsOn(s, dummy) == 0, "hit through a wall")
end

cases["gap 6 anti-abuse: M1 spam can't chain steps into speed"] = function(world)
	local s, player, fighter = setup(world, 0)
	local motion = Motion.install(world)
	-- A target that keeps "running away" ahead of the attacker: the best case for chaining steps.
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -7), BACK)
	local start = fighter.root.Position
	local t0 = world.now
	for _ = 1, 40 do
		dummy.model:PivotTo(CFrame.lookAt(fighter.root.Position + v(0, 0, -7), fighter.root.Position))
		Boot.useMove(s, player, 0, FORWARD)
		world.advance(1 / 30)
	end
	world.advance(0.5)
	local elapsed = world.now - t0
	local travelled = (fighter.root.Position - start).Magnitude
	-- Steps only on M1 1-3, never closer than MinInterval: far slower than walking.
	local cfg = s.Config.Feel.Movement.StepIn
	local most = math.ceil(elapsed / cfg.MinInterval) * cfg.Distance
	assert(travelled <= most, `{travelled} studs in {elapsed} s`)
	for i = 2, #motion.lunges do
		assert(motion.lunges[i].at - motion.lunges[i - 1].at >= cfg.MinInterval - 1e-6, "steps too close together")
	end
	assert(fighter.strikes == 0, "spam drew strikes")
end

cases["gap 6 (b): the victim drifts at most 3 studs across M1 1-3"] = function(world)
	local s = Boot.server(world)
	Motion.install(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local _ben, victim = Boot.player(s, "Ben", 1002, nil, v(0, 3, -5), BACK)
	local start = victim.root.Position
	for _ = 1, 3 do
		Boot.useMove(s, ava, 0, FORWARD)
		world.advance(0.36)
	end
	assert(#Boot.hitsOn(s, victim) == 3, "M1 1-3 landed")
	local drift = (victim.root.Position - start).Magnitude
	assert(drift > 0 and drift <= 3, `victim drifted {drift} studs`)
	assert(victim.strikes == 0, "the micro-push drew strikes")
end

-- ───────── gap 9a: wall pin ─────────

local function chain(s: any, world: any, player: any, n: number)
	for _ = 1, n do
		Boot.useMove(s, player, 0, FORWARD)
		world.advance(0.36)
	end
end

cases["gap 9a (a)+(b): finisher into a wall pins (WallPinned, WallPin sent); a second pin is the normal finisher"] = function(
	world
)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	world.part(v(30, 12, 1), v(0, 6, -6.5), "Wall")
	chain(s, world, ava, 4)
	local pins = world.sentOf("WallPin")
	assert(#pins == 1, `{#pins} WallPin packets`)
	assert(dummy.state.statuses.WallPinned ~= nil, "(a) WallPinned status")
	assert(not dummy.ragdolled, "pinned, not ragdolled")
	local pinStun = dummy.state.stun.stunUntil - world.now
	assert(pinStun <= s.Config.Feel.Movement.WallPin.Stun + 1e-3, `pin stun {pinStun}`)
	-- (b) the same combo's next finisher is the normal launch
	world.advance(0.2)
	chain(s, world, ava, 4)
	assert(#world.sentOf("WallPin") <= 1, "a second pin in one combo")
	assert(dummy.state.stun.damage <= s.Config.ComboCap.Normal + 1e-6, "(c) cap 35 holds")
end

cases["gap 9a: no wall behind the victim: the normal finisher (and nothing is chipped)"] = function(world)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	chain(s, world, ava, 4)
	assert(#world.sentOf("WallPin") == 0, "a pin with no wall")
	assert(dummy.state.statuses.WallPinned == nil)
end

return cases
