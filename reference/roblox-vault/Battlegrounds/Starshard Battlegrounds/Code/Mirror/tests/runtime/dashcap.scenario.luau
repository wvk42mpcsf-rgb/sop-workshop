-- codex/dash-cap: a dash ends at its own distance, and the server's movement guard still accepts it.
-- Part 1 loads the REAL client Controllers/Motion (mocked Net/State, like motion-handover): when a lunge's push
-- ends the root's horizontal speed is capped at WalkSpeed (Y kept); a knockback's drive is not capped.
-- Part 2 runs the real server dash (CombatService -> Fighter.allowSpeed -> MoveGuard) while a simulated owning
-- client follows the Lunge it was sent: the push exactly, then the capped release braking the way a Humanoid does
-- (DashCap.BRAKE, fitted to Studio v35), from standing and while running the same way at the live WalkSpeed.
-- Front <= 18 + 10%, back <= 16 + 10%, and not one guard strike or snap-back.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Boot = require("./harness/Boot")

local CFrame = roblox.CFrame
local Vector3 = roblox.Vector3
local FORWARD = Vector3.new(0, 0, -1)
local BACK_DIR = 1

local cases = {}

-- ───────── part 1: the real client Motion ─────────

local function client(world: any, name: string, userId: number, timerLate: number?)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, name, userId, nil, Vector3.new(0, 3, 0), FORWARD, 0.15)
	s.CombatService.unregister(fighter)
	rawget(world.game:GetService("Players"), "__").props.LocalPlayer = player
	local callbacks: { [string]: (any) -> () } = {}
	local net = {
		Lunge = {
			On = function(fn)
				callbacks.lunge = fn
			end,
		},
		Knockback = {
			On = function(fn)
				callbacks.knock = fn
			end,
		},
	}
	local snapshot = { Phase = 0, Hp = 100, Cooldowns = {}, ReceivedAt = -math.huge, Statuses = {} }
	local state = {
		fighter = {
			get = function()
				return snapshot
			end,
		},
		dashIntent = { fire = function() end },
	}
	local env = table.clone(world.globals)
	if timerLate then
		-- codex/dash-distance: Studio's timer lands late (v36: the push ran ~0.28 s, not 0.22).
		local late = table.clone(world.globals.task)
		late.delay = function(seconds: number?, fn: any, ...)
			return world.globals.task.delay((seconds or 0) + timerLate, fn, ...)
		end
		env.task = late
	end
	env.script = { Parent = { Parent = { Net = "DashCapNet", State = "DashCapState" } } }
	env.require = function(ref)
		if ref == "DashCapNet" then
			return net
		elseif ref == "DashCapState" then
			return state
		end
		return world.require(ref:GetFullName())
	end
	local motion = luau.load(fs.readFile("src/client/Controllers/Motion.luau"), {
		environment = env,
		debugName = "Controllers/Motion (dash-cap)",
	})()
	motion.start()
	world.advance(0.05)
	local character = player.Character
	return {
		motion = motion,
		callbacks = callbacks,
		root = character:FindFirstChild("HumanoidRootPart"),
		humanoid = character:FindFirstChildOfClass("Humanoid"),
	}
end

local function flat(v: any): number
	return Vector3.new(v.X, 0, v.Z).Magnitude
end

-- codex/dash-distance: a minimal owning-client physics step. While the push mover exists the root moves at its
-- VectorVelocity (unlimited force), as in Roblox; the Heartbeat check then sees the travel. codex/dash-blocked:
-- `wall` (studs along `dir` from the start) stops the body there, like the Grove hedge in Studio v37.
local function physics(world: any, root: any, wall: number?, dir: Vector3?)
	local start = root.Position
	table.insert(world.preStep, function(dt: number)
		local mover = root:FindFirstChild("MotionVelocity")
		if mover then
			local nextPos = root.Position + mover.VectorVelocity * dt
			if wall and dir and (nextPos - start):Dot(dir) > wall then
				nextPos = nextPos - dir * ((nextPos - start):Dot(dir) - wall)
			end
			root.CFrame = CFrame.new(nextPos)
		end
	end)
end

cases["dash-cap client: a front-dash Lunge leaves at most WalkSpeed when its push ends, Y kept"] = function(world)
	local c = client(world, "Capped", 3101)
	c.humanoid.WalkSpeed = 16
	physics(world, c.root) -- codex/dash-blocked: a push that never moves now counts as walled
	local push = Vector3.new(0, 0, -18 / 0.22)
	c.callbacks.lunge({ Velocity = push, Duration = 0.22 })
	assert(c.root:FindFirstChild("MotionVelocity"), "the push mover runs")
	c.root.AssemblyLinearVelocity = push + Vector3.new(0, 6, 0) -- what the mover holds the body at (+ a hop)
	world.advance(0.1)
	assert(flat(c.root.AssemblyLinearVelocity) > 80, "no cap while the push is still running")
	world.advance(0.15)
	assert(c.root:FindFirstChild("MotionVelocity") == nil, "the push ended on its timer")
	local v = c.root.AssemblyLinearVelocity
	assert(math.abs(flat(v) - 16) < 1e-6, `left {flat(v)} studs/s after the push, cap 16`)
	assert(v.Z < 0 and math.abs(v.X) < 1e-6, "same direction")
	assert(math.abs(v.Y - 6) < 1e-6, `vertical kept, got {v.Y}`)
	world.assertClean("dash-cap lunge")
end

cases["dash-cap client: the cap follows the live WalkSpeed (an attack's 0.55x)"] = function(world)
	local c = client(world, "Slowed", 3102)
	c.humanoid.WalkSpeed = 8.8
	local push = Vector3.new(18 / 0.22, 0, 0)
	c.callbacks.lunge({ Velocity = push, Duration = 0.22 })
	c.root.AssemblyLinearVelocity = push
	world.advance(0.3)
	assert(math.abs(flat(c.root.AssemblyLinearVelocity) - 8.8) < 1e-6, "capped at the attack walk speed")
	world.assertClean("dash-cap live walkspeed")
end

cases["dash-cap client: a predicted back dash is capped too"] = function(world)
	local c = client(world, "Hopper", 3103)
	c.humanoid.WalkSpeed = 16
	assert(c.motion.predictDash(BACK_DIR, FORWARD), "back dash predicted")
	c.root.AssemblyLinearVelocity = Vector3.new(0, 0, 16 / 0.22)
	world.advance(0.3)
	assert(
		flat(c.root.AssemblyLinearVelocity) <= 16 + 1e-6,
		`predicted back dash left {flat(c.root.AssemblyLinearVelocity)}`
	)
	world.assertClean("dash-cap predicted")
end

cases["dash-cap client control: a knockback's drive keeps its slide (not capped)"] = function(world)
	local c = client(world, "Knocked", 3104)
	c.humanoid.WalkSpeed = 16
	local shove = Vector3.new(0, 0, 40)
	c.callbacks.knock({ Velocity = shove, Ragdoll = 0, Stun = 0.3 })
	c.root.AssemblyLinearVelocity = shove
	world.advance(0.2)
	assert(math.abs(flat(c.root.AssemblyLinearVelocity) - 40) < 1e-6, "knockback slide untouched")
	world.assertClean("dash-cap knock control")
end

local STUDIO_LATE = 0.063 -- the timer landed at ~0.283 s in Studio v36

for _, spec in
	{
		{ name = "front Lunge", distance = 18, predicted = false },
		{ name = "predicted back dash", distance = 16, predicted = true },
	}
do
	cases[`dash-distance client: a {spec.name} with a late timer stops by distance ({spec.distance} + 10%)`] = function(
		world
	)
		local c = client(world, "Measured", 3105, STUDIO_LATE)
		c.humanoid.WalkSpeed = 16
		physics(world, c.root)
		local p0 = c.root.Position
		local dir = if spec.predicted then -FORWARD else FORWARD
		if spec.predicted then
			assert(c.motion.predictDash(BACK_DIR, FORWARD), "back dash predicted")
		else
			c.callbacks.lunge({ Velocity = FORWARD * (spec.distance / 0.22), Duration = 0.22 })
		end
		c.root.AssemblyLinearVelocity = dir * (spec.distance / 0.22)
		world.advance(0.26)
		assert(c.root:FindFirstChild("MotionVelocity") == nil, "the push stopped before the late timer")
		local covered = (c.root.Position - p0):Dot(dir)
		assert(covered <= spec.distance * 1.1, `{spec.name} covered {covered}, limit {spec.distance * 1.1}`)
		assert(covered >= spec.distance - 0.1, `{spec.name} covered only {covered} of {spec.distance}`)
		assert(flat(c.root.AssemblyLinearVelocity) <= 16 + 1e-6, "left at most WalkSpeed")
		print(`        dash-distance {spec.name}: {string.format("%.2f", covered)} studs (timer late {STUDIO_LATE} s)`)
		world.assertClean(`dash-distance {spec.name}`)
	end
end

cases["dash-blocked client: walled from the start (no travel), the push stops within a few frames, capped"] = function(
	world
)
	local c = client(world, "Walled", 3106)
	c.humanoid.WalkSpeed = 16
	c.callbacks.lunge({ Velocity = FORWARD * (18 / 0.22), Duration = 0.22 })
	c.root.AssemblyLinearVelocity = FORWARD * (18 / 0.22)
	local DashCap = world.require("ReplicatedStorage.Shared.Logic.DashCap")
	world.advance((DashCap.BLOCKED_FRAMES + 1.5) / 60)
	assert(c.root:FindFirstChild("MotionVelocity") == nil, "a push that cannot move stops well before the 0.22 s timer")
	assert(flat(c.root.AssemblyLinearVelocity) <= 16 + 1e-6, "left at most WalkSpeed")
	world.assertClean("dash-blocked walled")
end

for _, spec in
	{
		{ name = "front Lunge", distance = 18, predicted = false },
		{ name = "predicted back dash", distance = 16, predicted = true },
	}
do
	cases[`dash-blocked client: a {spec.name} into a low hedge (under the look-ahead ray) 6 studs ahead stops on contact, not on the late timer`] = function(
		world
	)
		local c = client(world, "Hedged", 3107, STUDIO_LATE)
		c.humanoid.WalkSpeed = 16
		local dir = if spec.predicted then -FORWARD else FORWARD
		physics(world, c.root, 6, dir)
		local DashCap = world.require("ReplicatedStorage.Shared.Logic.DashCap")
		if spec.predicted then
			assert(c.motion.predictDash(BACK_DIR, FORWARD), "back dash predicted")
		else
			c.callbacks.lunge({ Velocity = FORWARD * (spec.distance / 0.22), Duration = 0.22 })
		end
		local contact = 6 / (spec.distance / 0.22)
		local stoppedAt = nil
		for frame = 1, 18 do
			world.advance(1 / 60)
			if not stoppedAt and c.root:FindFirstChild("MotionVelocity") == nil then
				stoppedAt = frame / 60
			end
		end
		assert(stoppedAt, "the push ended")
		assert(
			stoppedAt <= contact + (DashCap.BLOCKED_FRAMES + 1.5) / 60,
			`stopped {stoppedAt} s, contact at {contact} s`
		)
		print(
			`        dash-blocked {spec.name}: contact {string.format("%.3f", contact)} s, push ended {string.format(
				"%.3f",
				stoppedAt
			)} s (timer {0.22 + STUDIO_LATE} s)`
		)
		world.assertClean(`dash-blocked {spec.name}`)
	end
end

for _, spec in
	{
		{ name = "front Lunge", distance = 18, predicted = false },
		{ name = "predicted back dash", distance = 16, predicted = true },
	}
do
	cases[`dash-blocked client: a {spec.name} toward a wall 6 studs ahead stops short of it (look-ahead), never touching`] = function(
		world
	)
		local c = client(world, "Walled2", 3108, STUDIO_LATE)
		c.humanoid.WalkSpeed = 16
		local dir = if spec.predicted then -FORWARD else FORWARD
		physics(world, c.root, 6, dir) -- the body still could not pass the wall's face
		local DashCap = world.require("ReplicatedStorage.Shared.Logic.DashCap")
		local wall = world.globals.Instance.new("Part")
		wall.Name = "Hedge"
		wall.Size = Vector3.new(10, 8, 1)
		wall.CFrame = CFrame.new(c.root.Position + dir * 6.5)
		wall.Anchored = true
		wall.Parent = world.workspace
		local p0 = c.root.Position
		if spec.predicted then
			assert(c.motion.predictDash(BACK_DIR, FORWARD), "back dash predicted")
		else
			c.callbacks.lunge({ Velocity = FORWARD * (spec.distance / 0.22), Duration = 0.22 })
		end
		local closest = math.huge
		for _ = 1, 18 do
			world.advance(1 / 60)
			closest = math.min(closest, 6 - (c.root.Position - p0):Dot(dir))
		end
		assert(c.root:FindFirstChild("MotionVelocity") == nil, "the push ended")
		assert(closest >= DashCap.WALL_GAP - 0.05, `came within {closest} studs of the wall (gap {DashCap.WALL_GAP})`)
		assert(closest <= DashCap.WALL_GAP + 0.6, `stopped {closest} studs short, too early`)
		assert(flat(c.root.AssemblyLinearVelocity) <= 16 + 1e-6, "left at most WalkSpeed")
		print(`        dash-blocked {spec.name}: stopped {string.format("%.2f", closest)} studs short of the wall`)
		wall:Destroy()
		world.assertClean(`dash-blocked wall {spec.name}`)
	end
end

-- ───────── part 2: the real server guard ─────────

local DT = 1 / 60

-- Dash `direction` with the client following the Lunge. `running`: running the dash's way at the live
-- WalkSpeed before, during the wait and after. Returns the dash's own travel, the most strikes, snap-backs.
local function dash(world: any, direction: number, running: boolean)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Dasher", 3201, nil, Vector3.new(0, 3, 0), FORWARD, 0.1)
	world.advance(1)
	local root = fighter.root
	local humanoid = fighter.humanoid
	local lunge: any = nil
	world.onSend = function(name: string, to: any, data: any)
		if name == "Lunge" and to == player and lunge == nil then
			lunge = { velocity = data.Velocity, duration = math.clamp(data.Duration, 0.05, 1), at = world.now }
		end
	end
	local runDir = if direction == BACK_DIR then -FORWARD else FORWARD
	local velocity = Vector3.zero
	local strikes, snaps = 0, 0
	local pushed, excess = 0, 0
	local phase = "before"
	local pushTime = 0
	local DashCap = s.world.require("ReplicatedStorage.Shared.Logic.DashCap")
	local function step()
		local walk = humanoid.WalkSpeed
		local moveSpeed = if running then walk else 0
		local move = Vector3.zero
		if phase == "push" then
			-- The mover holds the push for exactly its duration; the rest of that frame is the capped release.
			local driven = math.min(DT, lunge.duration - pushTime)
			pushTime += driven
			move = lunge.velocity * driven
			pushed += move.Magnitude
			velocity = lunge.velocity
			if pushTime >= lunge.duration - 1e-9 then
				phase = "after"
				local x, y, z = DashCap.release(velocity.X, velocity.Y, velocity.Z, walk)
				velocity = Vector3.new(x, y, z)
				move += velocity * (DT - driven)
				excess += math.max(0, velocity.Magnitude - moveSpeed) * (DT - driven)
			end
		elseif phase == "after" then
			local dir = if velocity.Magnitude > 1e-6 then velocity.Unit else runDir
			local speed = math.max(moveSpeed, velocity.Magnitude - DashCap.BRAKE * DT) -- Humanoid braking
			speed = math.min(speed, velocity.Magnitude)
			velocity = dir * speed
			move = velocity * DT
			excess += math.max(0, velocity.Magnitude - moveSpeed) * DT
		else
			velocity = runDir * moveSpeed
			move = velocity * DT
		end
		local target = root.Position + move
		fighter.model:PivotTo(CFrame.lookAt(target, target + FORWARD))
		world.advance(DT)
		strikes = math.max(strikes, fighter.strikes)
		if (root.Position - target).Magnitude > 0.5 then
			snaps += 1
		end
	end
	for _ = 1, 60 do
		step()
	end
	world.client("Dash", player, { Direction = direction, Aim = FORWARD })
	for _ = 1, 30 do
		if lunge and phase == "before" then
			phase = "push"
		end
		step()
		if phase == "after" then
			break
		end
	end
	assert(lunge, "the server sent the dash")
	for _ = 1, 90 do
		step()
	end
	return pushed + excess, strikes, snaps
end

for _, spec in
	{
		{ name = "front", direction = 0, limit = 18 * 1.1, min = 18 },
		{ name = "back", direction = BACK_DIR, limit = 16 * 1.1, min = 16 },
	}
do
	for _, running in { false, true } do
		local how = if running then "running" else "standing"
		cases[`dash-cap server: {spec.name} dash from {how} <= {spec.limit} studs, no guard strike`] = function(world)
			local travel, strikes, snaps = dash(world, spec.direction, running)
			assert(travel <= spec.limit, `{spec.name} from {how} went {travel} studs, limit {spec.limit}`)
			assert(travel >= spec.min - 0.5, `{spec.name} from {how} went only {travel} studs`)
			assert(strikes == 0, `{spec.name} from {how} took {strikes} guard strike(s)`)
			assert(snaps == 0, `{spec.name} from {how} was snapped back {snaps} time(s)`)
			print(`        dash-cap {spec.name} {how}: {string.format("%.2f", travel)} studs, 0 strikes`)
			world.assertClean(`dash-cap {spec.name} {how}`)
		end
	end
end

return cases
