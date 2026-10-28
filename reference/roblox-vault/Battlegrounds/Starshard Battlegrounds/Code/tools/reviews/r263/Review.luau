-- Author: Lead Dev's Codex, 2026-10-23. Review evidence only; never register in the game.
-- Copy to tests/runtime/review-r263.luau in disposable master 89b4089 + 77b254b + f26e1bf source,
-- regenerate sourcemap with Rojo and network output with Blink, then:
-- lune run tests/runtime/review-r263.luau
-- These probes assert the retained trusted-origin caveat and corrected knockback handover.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local World = require("./harness/World")
local Boot = require("./harness/Boot")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local forward = Vector3.new(0, 0, -1)

do
	local world = World.new()
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "ReviewA", 1001, nil, Vector3.new(0, 3, 0), forward, 0.15)
	world.client("Dash", player, { Direction = 2, Aim = forward })
	world.advance(0.02)
	local base = fighter.lastLegal
	world.client("Dash", player, { Direction = 2, Aim = forward }) -- cooldown refusal
	assert(fighter.forgiveUntil > world.now, "refusal window must be active")
	fighter.model:PivotTo(CFrame.new(base + Vector3.new(-12, 0, 0)))
	local trusted = s.Fighter.trustedPosition(fighter, world.now)
	print("REFUSED_WITH_OLD_GRANT", "lastLegal", base, "trusted", trusted, "shift", (trusted - base).Magnitude)
	assert((trusted - base).Magnitude > 10, "expected stale grant to move trusted origin")
	world.assertClean("refused stale grant probe")
end

do
	local world = World.new()
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "ReviewB", 1002, nil, Vector3.new(0, 3, 0), forward, 0.15)
	s.CombatService.unregister(fighter) -- isolate the real client controller from server guard corrections
	rawget(world.game:GetService("Players"), "__").props.LocalPlayer = player
	local callbacks = {}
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
	local state = {
		fighter = {
			get = function()
				return { Phase = 0, Hp = 100, Cooldowns = {}, ReceivedAt = world.now, Statuses = {} }
			end,
		},
		dashIntent = { fire = function() end },
	}
	local parent = { Parent = { Net = "ReviewNet", State = "ReviewState" } }
	local env = table.clone(world.globals)
	env.script = { Parent = parent }
	env.require = function(ref)
		if ref == "ReviewNet" then
			return net
		end
		if ref == "ReviewState" then
			return state
		end
		return world.require(ref:GetFullName())
	end
	local motion = luau.load(fs.readFile("src/client/Controllers/Motion.luau"), {
		environment = env,
		debugName = "actual movement-optin Motion",
	})()
	motion.start()
	local origin = fighter.root.Position
	assert(motion.predictDash(2, forward), "prediction started")
	world.advance(0.05)
	callbacks.knock({ Velocity = Vector3.new(0, 30, -50), Ragdoll = 0.8, Stun = 0.8 })
	assert(
		fighter.root:FindFirstChild("MotionVelocity") == nil,
		"fixed: predicted dash constraint released on authoritative ragdoll"
	)
	print("PREDICTED_MOVER_RELEASED_ON_RAGDOLL", true)
	-- Physics is not simulated by World: place the body where the authoritative hit sent it.
	fighter.model:PivotTo(CFrame.new(origin + Vector3.new(0, 4, -10)))
	world.advance(0.1)
	assert((fighter.root.Position - origin).Magnitude > 10, "no premature server-side snap in this probe")
	world.advance(0.35)
	print("KNOCKBACK_THEN_PENDING_EXPIRY", "origin", origin, "actual", fighter.root.Position)
	assert(
		(fighter.root.Position - (origin + Vector3.new(0, 4, -10))).Magnitude < 0.001,
		"fixed prediction must preserve later authoritative knockback"
	)
	world.assertClean("actual Motion knockback probe")
	-- Positive control: the same incoming hit without a pending dash never rewinds.
	callbacks.knock({ Velocity = Vector3.new(0, 30, -50), Ragdoll = 0.8, Stun = 0.8 })
	local destination = origin + Vector3.new(0, 4, -10)
	fighter.model:PivotTo(CFrame.new(destination))
	world.advance(0.5)
	assert(
		(fighter.root.Position - destination).Magnitude < 0.001,
		"control: authoritative knockback must stay when there is no pending prediction"
	)
	print("NO_PENDING_CONTROL", fighter.root.Position)
	world.assertClean("actual Motion control")
end
