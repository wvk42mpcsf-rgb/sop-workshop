-- R258 (Codex's R252 movement review, MUST FIX): the REAL client Controllers/Motion hands a predicted side dash
-- over to any later authoritative motion. Loads src/client/Controllers/Motion.luau with mocked Net/State on the
-- fake world (the server fighter is unregistered so its guard corrections can't explain any result). Physics is
-- not simulated, so "where the hit sent the body" is placed with PivotTo, as in Codex's probe.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Boot = require("./harness/Boot")

local CFrame = roblox.CFrame
local Vector3 = roblox.Vector3
local FORWARD = Vector3.new(0, 0, -1)
local LEFT = 2 -- Dash.LEFT: with aim -Z this predicts a -X velocity

local cases = {}

local function setup(world: any, name: string, userId: number)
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
	env.script = { Parent = { Parent = { Net = "HandoverNet", State = "HandoverState" } } }
	env.require = function(ref)
		if ref == "HandoverNet" then
			return net
		elseif ref == "HandoverState" then
			return state
		end
		return world.require(ref:GetFullName())
	end
	local motion = luau.load(fs.readFile("src/client/Controllers/Motion.luau"), {
		environment = env,
		debugName = "Controllers/Motion (R258 handover)",
	})()
	motion.start()
	world.advance(0.05)
	return {
		s = s,
		player = player,
		fighter = fighter,
		motion = motion,
		callbacks = callbacks,
		snapshot = snapshot,
	}
end

local function root(c: any): any
	return c.player.Character:FindFirstChild("HumanoidRootPart")
end

local function mover(c: any): any
	local r = root(c)
	return r and r:FindFirstChild("MotionVelocity")
end

local function place(c: any, at: any)
	c.player.Character:PivotTo(CFrame.new(at))
end

local function near(a: any, b: any): boolean
	return (a - b).Magnitude < 1e-3
end

-- Long enough for any pending expiry (0.3 s ping cap + RefuseAfter) and the dash mover to be over.
local PAST_DEADLINE = 0.8

cases["R258 probe: a ragdoll Knockback after a predicted dash stays at the ragdoll position"] = function(world)
	local c = setup(world, "Probe", 2001)
	local origin = root(c).Position
	assert(c.motion.predictDash(LEFT, FORWARD), "prediction started")
	assert(mover(c) ~= nil, "predicted mover running")
	world.advance(0.05)
	c.callbacks.knock({ Velocity = Vector3.new(0, 30, -50), Ragdoll = 0.8, Stun = 0.8 })
	assert(mover(c) == nil, "the predicted mover must not survive the authoritative ragdoll")
	local displaced = origin + Vector3.new(0, 4, -10) -- (0,7,-10), Codex's probe
	place(c, displaced)
	world.advance(0.1)
	assert(near(root(c).Position, displaced), "no early snap")
	world.advance(PAST_DEADLINE)
	assert(near(root(c).Position, displaced), `rewound to {root(c).Position}; must stay at {displaced}`)
	assert(mover(c) == nil, "no stale mover")
	world.assertClean("R258 probe")
end

cases["R258 control: the same ragdoll with no pending prediction never rewinds"] = function(world)
	local c = setup(world, "Control", 2002)
	local origin = root(c).Position
	c.callbacks.knock({ Velocity = Vector3.new(0, 30, -50), Ragdoll = 0.8, Stun = 0.8 })
	local destination = origin + Vector3.new(0, 4, -10)
	place(c, destination)
	world.advance(PAST_DEADLINE)
	assert(near(root(c).Position, destination), "control: the knockback position stays")
	world.assertClean("R258 control")
end

cases["R258: a later Lunge that is not the dash's echo takes over (no old-origin write)"] = function(world)
	local c = setup(world, "Lunger", 2003)
	local origin = root(c).Position
	assert(c.motion.predictDash(LEFT, FORWARD))
	world.advance(0.05)
	local lunge = Vector3.new(0, 0, -60)
	c.callbacks.lunge({ Velocity = lunge, Duration = 0.2 })
	local m = mover(c)
	assert(m ~= nil and near(m.VectorVelocity, lunge), "only the server's Lunge drives the body")
	local landed = origin + Vector3.new(0, 0, -12)
	place(c, landed)
	world.advance(PAST_DEADLINE)
	assert(near(root(c).Position, landed), `rewound to {root(c).Position}; the Lunge must stand`)
	assert(mover(c) == nil, "the Lunge mover ended on its own timer; nothing stale left")
	world.assertClean("R258 lunge")
end

cases["R258: a KO before the expiry ends the prediction (no old-origin write, no mover)"] = function(world)
	local c = setup(world, "Knocked", 2004)
	local origin = root(c).Position
	assert(c.motion.predictDash(LEFT, FORWARD))
	world.advance(0.05)
	local humanoid = c.player.Character:FindFirstChildOfClass("Humanoid")
	humanoid.Health = 0
	world.advance(0.01)
	assert(mover(c) == nil, "a KO stops the predicted mover")
	local fallen = origin + Vector3.new(-3, 0, -2)
	place(c, fallen)
	world.advance(PAST_DEADLINE)
	assert(near(root(c).Position, fallen), `KO body rewound to {root(c).Position}`)
	world.assertClean("R258 KO")
end

cases["R258: a server stun snapshot after the press also supersedes the prediction"] = function(world)
	local c = setup(world, "Stunned", 2005)
	local origin = root(c).Position
	assert(c.motion.predictDash(LEFT, FORWARD))
	world.advance(0.05)
	c.snapshot.Phase = 3
	c.snapshot.ReceivedAt = os.clock() + 1 -- received after the press, whatever the clock base
	world.advance(0.01)
	assert(mover(c) == nil, "a stun snapshot stops the predicted mover")
	local held = origin + Vector3.new(-2, 0, 0)
	place(c, held)
	world.advance(PAST_DEADLINE)
	assert(near(root(c).Position, held), "stun: no rewind")
	world.assertClean("R258 stun snapshot")
end

cases["R258: a rig replacement (CharacterAdded) never receives the old rig's origin"] = function(world)
	local c = setup(world, "Respawned", 2006)
	local oldRoot = root(c)
	assert(c.motion.predictDash(LEFT, FORWARD))
	world.advance(0.05)
	c.player:LoadCharacterAsync()
	local newRoot = root(c)
	assert(newRoot ~= nil and newRoot ~= oldRoot, "a new rig")
	assert(oldRoot:FindFirstChild("MotionVelocity") == nil, "old rig's predicted mover released")
	local spawnAt = Vector3.new(20, 3, 20)
	place(c, spawnAt)
	world.advance(PAST_DEADLINE)
	assert(near(root(c).Position, spawnAt), `new rig moved to {root(c).Position}`)
	assert(mover(c) == nil, "no mover on the new rig")
	world.assertClean("R258 rig replacement")
end

cases["R258: a rig swapped before its CharacterAdded is delivered is never moved by the stale prediction"] = function(
	world
)
	local c = setup(world, "Swapped", 2008)
	local oldRig = c.player.Character
	assert(c.motion.predictDash(LEFT, FORWARD))
	world.advance(0.05)
	-- The engine has already pointed player.Character at the new rig; the CharacterAdded signal has not run.
	local rig = world.makeRig()
	rig.Name = "Swapped"
	rig.Parent = workspace
	c.player.Character = rig
	local spawnAt = Vector3.new(-20, 3, 15)
	place(c, spawnAt)
	world.advance(PAST_DEADLINE)
	assert(near(root(c).Position, spawnAt), `replacement rig moved to {root(c).Position}`)
	assert(oldRig.HumanoidRootPart:FindFirstChild("MotionVelocity") == nil, "old rig's mover released")
	world.assertClean("R258 early rig swap")
end

cases["R258 controls: a matched echo is adopted (no double drive); a genuine refusal still snaps back"] = function(
	world
)
	local c = setup(world, "Echo", 2007)
	local origin = root(c).Position
	assert(c.motion.predictDash(LEFT, FORWARD))
	local predicted = mover(c)
	assert(predicted ~= nil)
	c.callbacks.lunge({ Velocity = predicted.VectorVelocity, Duration = c.s.Config.Dash.Duration })
	assert(mover(c) == predicted, "the echo is adopted, not driven a second time")
	local moved = origin + Vector3.new(-8, 0, 0)
	place(c, moved)
	world.advance(PAST_DEADLINE)
	assert(near(root(c).Position, moved), "an adopted dash is never snapped back")
	-- A refused prediction (no echo, nothing superseding) still goes back where it started.
	local start = root(c).Position
	assert(c.motion.predictDash(1, FORWARD), "second prediction (back dash)")
	world.advance(0.05)
	place(c, start + Vector3.new(0, 0, 6))
	world.advance(PAST_DEADLINE)
	assert(near(root(c).Position, start), `refusal snap-back went to {root(c).Position}`)
	assert(mover(c) == nil)
	world.assertClean("R258 controls")
end

return cases
