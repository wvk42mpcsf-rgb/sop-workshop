-- codex/movement-optin: gaps 2 (predicted directional dashes), 6 (M1 step-in), 7 (aim help) and 9a (wall pin) from
-- Claude's Starshard Feel Gap Review 2026-10-23. Pure logic (Shared/Logic/MovementFeel, CombatRules, StunTracker)
-- with fake values; the server wiring is in tests/runtime/movement.scenario.luau.
local fs = require("@lune/fs")
local CombatRules = require("../src/shared/Logic/CombatRules")
local Config = require("../src/shared/Config")
local FighterState = require("../src/shared/Logic/FighterState")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local MovementFeel = require("../src/shared/Logic/MovementFeel")
local StunTracker = require("../src/shared/Logic/StunTracker")
local expect = require("./lib/expect")

local cfg = Config.Feel.Movement :: MovementFeel.MovementConfig
local v = MovementFeel.v
local ORIGIN = v(0, 3, 0)
local FORWARD = v(0, 0, -1)
local cases = {}

local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-6)
end

local function noWalls(_from: MovementFeel.V3, _dir: MovementFeel.V3): MovementFeel.V3?
	return nil
end

-- A wall: the plane z = `z` (facing +z), crossing any ray that goes from z > wallZ to z < wallZ.
local function wallAt(z: number): MovementFeel.Cast
	return function(from, dir)
		local toZ = from.z + dir.z
		if (from.z - z) * (toZ - z) >= 0 then
			return nil
		end
		local t = (from.z - z) / (from.z - toZ)
		return v(from.x + dir.x * t, from.y + dir.y * t, z)
	end
end

local function at(degrees: number, distance: number): MovementFeel.V3
	local r = math.rad(degrees)
	return v(math.sin(r) * distance, 3, -math.cos(r) * distance)
end

-- ───────── one config table ─────────

cases["config: every tuning number of Feel.Movement carries a comment, at the review's starting values"] = function()
	local source = fs.readFile("src/shared/Config.luau")
	local block = string.match(source, "\n\t\tMovement = (%b{})")
	assert(block, "Config.Feel.Movement block")
	local numbers = 0
	for line in string.gmatch(block :: string, "[^\n]+") do
		if string.match(line, "^%s*%w+ = [%d%.%-]+,") or string.match(line, "^%s*%w+ = true,") then
			numbers += 1
			expect.truthy(string.find(line, "%-%- ") ~= nil, `comment on: {line}`)
		end
	end
	expect.truthy(numbers >= 30, `found {numbers} settings`)
	expect.truthy(cfg.Dash.Enabled and cfg.Dash.SideLean == 20 and cfg.Dash.BackTilt == 15 and cfg.Dash.DustCount == 4)
	expect.truthy(cfg.StepIn.Distance == 2.5 and cfg.StepIn.Duration == 0.1 and cfg.StepIn.ReachExtra == 3)
	expect.truthy(cfg.StepIn.HalfAngle == 30 and cfg.StepIn.VictimPush == 8 and cfg.StepIn.VictimPushTime == 0.08)
	expect.truthy(cfg.AimHelp.Touch == 35 and cfg.AimHelp.Gamepad == 25 and cfg.AimHelp.Mouse == 10)
	expect.truthy(cfg.AimHelp.ProjectileScale == 0.5 and cfg.AimHelp.RangeExtra == 4)
	expect.truthy(cfg.WallPin.Distance == 4 and cfg.WallPin.Stun == 0.6 and cfg.Destructible.Chips == 6)
	-- Balance numbers this build must NOT move.
	expect.truthy(Config.ComboCap.Normal == 35 and Config.ComboCap.Surge == 45 and Config.Stun.AutoBreakFree == 2.4)
	expect.truthy(Config.Dash.SideDistance == 12 and Config.Dash.BackDistance == 16 and Config.Dash.Duration == 0.22)
end

-- ───────── gap 2: predicted dashes ─────────

cases["gap 2: dash vectors match the server's old forward x up math; only side / back are predicted"] = function()
	for _, aim in { v(0, 0, -1), v(1, 0, 0), v(0.6, 0, 0.8), v(-0.28, 0, -0.96) } do
		-- old server: right = forward:Cross(yAxis) = (-fz, 0, fx)
		local right = v(-aim.z, 0, aim.x)
		local want = {
			[0] = aim,
			[1] = v(-aim.x, 0, -aim.z),
			[2] = v(-right.x, 0, -right.z),
			[3] = right,
		}
		for direction = 0, 3 do
			local got = MovementFeel.dashVector(direction, aim)
			expect.truthy(near(got.x, want[direction].x) and near(got.z, want[direction].z) and got.y == 0)
		end
	end
	expect.equal(MovementFeel.predictsDash(0, cfg.Dash), false, "(d) the forward dash waits for the server")
	for direction = 1, 3 do
		expect.equal(MovementFeel.predictsDash(direction, cfg.Dash), true)
	end
	local off = table.clone(cfg.Dash)
	off.Enabled = false
	expect.equal(MovementFeel.predictsDash(2, off), false, "Enabled = false turns it off")
end

cases["gap 2 (b): 20 predicted dashes in a row are each adopted by the server's echo (no double drive)"] = function()
	local state = MovementFeel.new()
	local t = 10
	for i = 1, 20 do
		local dir = MovementFeel.dashVector(if i % 2 == 0 then 2 else 3, FORWARD)
		local speed = 12 / 0.22
		local velocity = v(dir.x * speed, 0, dir.z * speed)
		MovementFeel.predict(state, "Dash", velocity, ORIGIN, t, 0.15, cfg.Dash)
		expect.equal(MovementFeel.expire(state, t + 0.1), nil, "not refused before the deadline")
		expect.truthy(MovementFeel.adopt(state, velocity, t + 0.16, cfg.Dash), `dash {i} adopted`)
		expect.equal(state.pending, nil)
		t += 0.6
	end
end

cases["gap 2 (c): no echo by ping + RefuseAfter means refused; a different Lunge is never adopted"] = function()
	local state = MovementFeel.new()
	local velocity = v(54.5, 0, 0)
	MovementFeel.predict(state, "Dash", velocity, ORIGIN, 5, 0.15, cfg.Dash)
	expect.equal(MovementFeel.adopt(state, v(0, 0, -54.5), 5.1, cfg.Dash), false, "other direction")
	expect.equal(MovementFeel.adopt(state, v(25, 0, 0), 5.1, cfg.Dash), false, "other speed (a step-in)")
	expect.equal(MovementFeel.expire(state, 5 + 0.15 + cfg.Dash.RefuseAfter - 0.01), nil)
	local refused = MovementFeel.expire(state, 5 + 0.15 + cfg.Dash.RefuseAfter) :: MovementFeel.Pending
	expect.truthy(refused ~= nil and refused.origin == ORIGIN, "refused: go back to the start")
	expect.equal(state.pending, nil)
	-- A huge ping can't hold a prediction open: the wait is capped at 0.3 s + RefuseAfter.
	MovementFeel.predict(state, "Dash", velocity, ORIGIN, 0, 5, cfg.Dash)
	expect.truthy(MovementFeel.expire(state, 0.3 + cfg.Dash.RefuseAfter) ~= nil)
	-- The server's forgiveness window is capped the same way.
	expect.truthy(near(MovementFeel.forgiveWindow(5, cfg.Dash), 0.3 + cfg.Dash.ServerForgive))
	expect.truthy(near(MovementFeel.forgiveWindow(0.15, cfg.Dash), 0.15 + cfg.Dash.ServerForgive))
end

-- ───────── gap 6: step-in ─────────

local REACH = MovementFeel.boxReach(HeroRegistry.byId.Shield.m1.chain[1].box)

cases["gap 6 (a): a target 1 stud past reach pulls a step that ends inside reach"] = function()
	expect.truthy(REACH > 3, `M1 reach {REACH}`)
	local target = { position = v(0, 3, -(REACH + 1)) }
	local step, index = MovementFeel.stepIn(ORIGIN, FORWARD, { target }, REACH, cfg.StepIn, noWalls)
	expect.equal(index, 1)
	expect.truthy(step > 0 and step <= cfg.StepIn.Distance, `step {step}`)
	expect.truthy(REACH + 1 - step <= REACH, "the target is inside reach after the step")
	expect.truthy(REACH + 1 - step >= cfg.StepIn.StopDistance - 1e-6, "never walks into the target")
	-- Only chain hits 1..3 step; the finisher, launcher and slam never do.
	for i = 1, 3 do
		expect.truthy(MovementFeel.isChainHit(`Shield.M1.{i}`, cfg.StepIn))
	end
	for _, id in { "Shield.M1.4", "Shield.M1.Launcher", "Shield.M1.Slam", "Shield.Bash" } do
		expect.equal(MovementFeel.isChainHit(id, cfg.StepIn), false, id)
	end
end

cases["gap 6 (c): empty air, a target outside the cone or range, or behind a wall: no step"] = function()
	local function step(targets, cast)
		return (MovementFeel.stepIn(ORIGIN, FORWARD, targets, REACH, cfg.StepIn, cast or noWalls))
	end
	expect.equal(step({}), 0, "empty air moves 0")
	expect.equal(step({ { position = at(31, REACH) } }), 0, "outside the 30 degree half-cone")
	expect.equal(step({ { position = at(0, REACH + cfg.StepIn.ReachExtra + 0.5) } }), 0, "beyond reach + 3")
	expect.equal(step({ { position = at(0, REACH + 1) } }, wallAt(-2)), 0, "a target behind a wall pulls nothing")
	expect.equal(step({ { position = at(0, 2.5) } }), 0, "already close: no step")
	expect.equal(step({ { position = at(0, REACH + 1), ally = true } }), 0, "allies never count")
end

cases["gap 6 anti-abuse: a step never crosses a wall and never exceeds Distance"] = function()
	-- Wall 1.5 studs ahead but the target is visible past its end (the ray to the target misses it).
	local function wallAhead(from, dir)
		if math.abs(dir.x) > 1e-6 then
			return nil -- the angled ray to the target goes around
		end
		return wallAt(-1.5)(from, dir)
	end
	local step =
		MovementFeel.stepIn(ORIGIN, FORWARD, { { position = at(25, REACH + 1) } }, REACH, cfg.StepIn, wallAhead)
	expect.truthy(step <= 1.5 - cfg.StepIn.WallMargin + 1e-6, `stopped {step} short of a 1.5-stud wall`)
	for distance = 3, REACH + cfg.StepIn.ReachExtra, 0.5 do
		local s = MovementFeel.stepIn(ORIGIN, FORWARD, { { position = at(0, distance) } }, REACH, cfg.StepIn, noWalls)
		expect.truthy(s >= 0 and s <= cfg.StepIn.Distance, `distance {distance}: step {s}`)
	end
	local off = table.clone(cfg.StepIn)
	off.Enabled = false
	expect.equal((MovementFeel.stepIn(ORIGIN, FORWARD, { { position = at(0, REACH + 1) } }, REACH, off, noWalls)), 0)
end

-- ───────── gap 7: aim help ─────────

cases["gap 7 (a): touch, target 30 degrees off: the aim snaps onto it"] = function()
	local target = { position = at(30, 5) }
	local cone = MovementFeel.aimCone("Touch", "Melee", cfg.AimHelp)
	local aim, index = MovementFeel.aimHelp(ORIGIN, FORWARD, { target }, cone, 5 + 4, noWalls)
	expect.equal(index, 1)
	expect.truthy(near(MovementFeel.angle(aim, v(target.position.x, 0, target.position.z - ORIGIN.z)), 0, 1e-4))
end

cases["gap 7 (b): a target behind a wall: no snap"] = function()
	local aim, index = MovementFeel.aimHelp(ORIGIN, FORWARD, { { position = at(20, 6) } }, 35, 9, wallAt(-3))
	expect.equal(index, nil)
	expect.equal(aim, FORWARD)
end

cases["gap 7 (c): two targets: the smaller angle x distance score wins"] = function()
	local a = { position = at(25, 4) } -- 25 x 4 = 100
	local b = { position = at(10, 8) } -- 10 x 8 = 80
	local _, index = MovementFeel.aimHelp(ORIGIN, FORWARD, { a, b }, 35, 20, noWalls)
	expect.equal(index, 2)
	local c = { position = at(5, 30) } -- 150
	_, index = MovementFeel.aimHelp(ORIGIN, FORWARD, { a, c }, 35, 40, noWalls)
	expect.equal(index, 1)
end

cases["gap 7 (d): mouse at 20 degrees: no change; never bends past the cone or range"] = function()
	expect.equal(MovementFeel.aimEnabled(nil, "Keyboard", cfg.AimHelp), false, "mouse default off")
	expect.equal(MovementFeel.aimEnabled(nil, "Touch", cfg.AimHelp), true)
	expect.equal(MovementFeel.aimEnabled(nil, "Gamepad", cfg.AimHelp), true)
	expect.equal(MovementFeel.aimEnabled(true, "Keyboard", cfg.AimHelp), true, "Set_AimAssist on")
	expect.equal(MovementFeel.aimEnabled(false, "Touch", cfg.AimHelp), false, "Set_AimAssist off")
	local mouse = MovementFeel.aimCone("Keyboard", "Melee", cfg.AimHelp)
	expect.equal(mouse, 10)
	local aim, index = MovementFeel.aimHelp(ORIGIN, FORWARD, { { position = at(20, 5) } }, mouse, 9, noWalls)
	expect.truthy(index == nil and aim == FORWARD, "even with the setting on, 20 degrees is outside 10")
	expect.equal(MovementFeel.aimCone("Touch", "Projectile", cfg.AimHelp), 17.5, "projectiles: half the cone")
	expect.equal(MovementFeel.aimCone("Gamepad", "Melee", cfg.AimHelp), 25)
	-- Sweep: whatever the target, the bend is never more than the cone and never reaches past range.
	for degrees = 0, 90, 5 do
		for _, distance in { 2, 6, 9, 12 } do
			local bent, picked =
				MovementFeel.aimHelp(ORIGIN, FORWARD, { { position = at(degrees, distance) } }, 35, 9, noWalls)
			expect.truthy(MovementFeel.angle(bent, FORWARD) <= 35 + 1e-6, `{degrees} deg`)
			if picked then
				expect.truthy(distance <= 9 and degrees <= 35, `{degrees} deg {distance} studs`)
			end
		end
	end
	local shieldM1 = HeroRegistry.byId.Shield.m1.chain[1]
	expect.truthy(near(MovementFeel.aimRange(shieldM1, cfg.AimHelp), REACH + 4), "M1: reach + 4")
	expect.equal(MovementFeel.aimRange({ kind = "Self" }, cfg.AimHelp), 0, "self moves: no help")
end

-- ───────── gap 9a: wall pin ─────────

local FINISHER: any = {
	at = 0,
	damage = 5,
	stun = 0,
	knockback = Config.Stun.M1FinisherKnockback,
	lift = Config.Stun.M1FinisherLift,
	ragdoll = Config.Stun.M1Finisher,
}
local JAB: any = { at = 0, damage = 3, stun = Config.Stun.M1 }

local function hit(a, victim, h, now: number, wallPin: number?)
	return CombatRules.applyHit(a, victim, h, {
		now = now,
		crowd = false,
		projectile = false,
		unblockable = false,
		guardBreak = false,
		facingDot = 1,
		victimPing = 0,
		victimMoveArmor = 0,
		damageScale = 1,
		m1 = true,
		wallPin = wallPin,
	})
end

cases["gap 9a (a)+(b): a finisher into a wall pins (stun, no ragdoll) once per combo"] = function()
	local a = FighterState.new("Shield", 0)
	local victim = FighterState.new("Prism", 0)
	local report = hit(a, victim, FINISHER, 100, cfg.WallPin.Stun)
	expect.truthy(report.wallPinned, "(a) WallPinned")
	expect.equal(report.ragdoll, 0, "no ragdoll")
	expect.truthy(near(report.stun, cfg.WallPin.Stun), `pin stun {report.stun}`)
	-- (b) a second pin in the same combo falls back to the normal finisher
	local again = hit(a, victim, FINISHER, 100.3, cfg.WallPin.Stun)
	expect.equal(again.wallPinned, false)
	expect.truthy(again.ragdoll > 0, "normal finisher ragdoll")
	-- a new combo may pin again
	local fresh = FighterState.new("Prism", 0)
	expect.truthy(hit(a, fresh, FINISHER, 200, cfg.WallPin.Stun).wallPinned)
	-- no wall: the normal finisher
	local plain = hit(a, FighterState.new("Prism", 0), FINISHER, 300, nil)
	expect.truthy(not plain.wallPinned and plain.ragdoll > 0)
	-- not a ragdolling hit (M1 1-3): never a pin
	expect.equal(hit(a, FighterState.new("Prism", 0), JAB, 400, cfg.WallPin.Stun).wallPinned, false)
	expect.truthy(MovementFeel.isFinisher("Shield.M1.4", 4) and not MovementFeel.isFinisher("Shield.M1.3", 4))
end

cases["gap 9a (c): a pinned combo still stops at 35 / 45 and still breaks free at 2.4 s"] = function()
	for _, surge in { false, true } do
		local a = FighterState.new("Shield", 0)
		local victim = FighterState.new("Prism", 0)
		a.surgeActive = surge
		local total, t, afterPin = 0, 100, 0
		local pinnedOnce = false
		for i = 1, 60 do
			local h = if i % 4 == 0 then FINISHER else JAB
			local report = hit(a, victim, h, t, cfg.WallPin.Stun)
			if report.result ~= "Hit" then
				break
			end
			total += report.damage
			if pinnedOnce then
				afterPin += 1
			end
			pinnedOnce = pinnedOnce or report.wallPinned
			if report.forcedBreak or report.ko or (report.ragdoll > 0 and not report.wallPinned) then
				break -- the combo ends here (cap, break-free, KO or the normal launch)
			end
			t += 0.1
		end
		expect.truthy(pinnedOnce and afterPin > 0, "the pin kept the combo going")
		expect.truthy(total <= (if surge then Config.ComboCap.Surge else Config.ComboCap.Normal) + 1e-6, `{total}`)
	end
	-- Break-free: a pin's stun is applied without decay but never runs the combo past AutoBreakFree.
	local tracker = StunTracker.new()
	local t = 100
	for k = 0, 7 do
		StunTracker.apply(tracker, t + k * 0.3, 0.4, 1, 35, true) -- a held-together chain up to t + 2.1
	end
	local applied = StunTracker.apply(tracker, t + 2.1, cfg.WallPin.Stun, 3, 35, true)
	expect.truthy(t + 2.1 + applied.stun <= t + Config.Stun.AutoBreakFree + 1e-6, "capped by the 2.4 s break")
	expect.truthy(applied.forcedBreak, "break-free fires at 2.4 s")
	local first = StunTracker.new()
	StunTracker.apply(first, 50, 0.4, 3, 35)
	StunTracker.apply(first, 50.3, 0.4, 3, 35)
	local pinned = StunTracker.apply(first, 50.6, cfg.WallPin.Stun, 3, 35, true)
	expect.truthy(near(pinned.stun, cfg.WallPin.Stun), "no decay on the pin itself")
	StunTracker.reset(first, 51)
	expect.equal(first.pinned, false, "a reset clears the once-per-combo flag")
end

cases["gap 9a (d): Destructible chips: none untagged / skipped / Reduced Effects, never more than 6"] = function()
	local d = cfg.Destructible
	expect.equal(MovementFeel.chips(false, false, 6, false, d), 0, "today's map: nothing tagged, no-op")
	expect.equal(MovementFeel.chips(true, true, 6, false, d), 0, "DestructSkip")
	expect.equal(MovementFeel.chips(true, false, 6, true, d), 0, "Reduced Effects")
	expect.equal(MovementFeel.chips(true, false, 0, false, d), 0, "Low tier budget 0")
	expect.equal(MovementFeel.chips(true, false, 3, false, d), 3, "tier budget")
	expect.equal(MovementFeel.chips(true, false, 99, false, { Chips = 40 }), 6, "never more than 6")
	local feel = fs.readFile("src/client/Vfx/Feel.luau")
	local debris = string.match(feel, "function Feel%.debris.-\nend")
	expect.truthy(debris and string.find(debris, "p.CanCollide = false", 1, true), "chips never collide")
end

cases["R258: cancel drops a pending prediction without an origin; superseding phases are 3-6 only"] = function()
	local state = MovementFeel.new()
	expect.equal(MovementFeel.cancel(state), false, "nothing to cancel")
	MovementFeel.predict(state, "Dash", v(54.5, 0, 0), ORIGIN, 5, 0.15, cfg.Dash)
	expect.equal(MovementFeel.cancel(state), true)
	expect.equal(state.pending, nil)
	expect.equal(MovementFeel.expire(state, 99), nil, "a cancelled prediction never expires into a snap-back")
	for phase = 0, 6 do
		expect.equal(MovementFeel.supersedingPhase(phase), phase >= 3, `phase {phase}`)
	end
end

-- ───────── wiring greps (client) ─────────

cases["wiring: client predicts visuals / position only; aim help, dash and pin hooks in place"] = function()
	local motion = fs.readFile("src/client/Controllers/Motion.luau")
	expect.truthy(string.find(motion, "MovementFeel.adopt(predictions", 1, true), "Lunge echo adopted")
	expect.truthy(string.find(motion, "MovementFeel.expire(predictions", 1, true), "refused dash snaps back")
	local input = fs.readFile("src/client/Controllers/Input.luau")
	expect.truthy(string.find(input, "Motion.predictDash(direction, look)", 1, true))
	expect.truthy(string.find(input, 'player:GetAttribute("Set_AimAssist")', 1, true))
	expect.truthy(string.find(input, "local direction = helpedAim(slot, aim())", 1, true))
	local fx = fs.readFile("src/client/Controllers/CombatFx.luau")
	expect.truthy(string.find(fx, "State.dashIntent:connect(predictDash)", 1, true))
	expect.truthy(string.find(fx, "Net.WallPin.On(", 1, true))
	expect.truthy(string.find(fx, "FieldOfView", 1, true) == nil, "SurgeCamera stays the only FOV owner")
	local blink = fs.readFile("net/game.blink")
	expect.truthy(string.find(blink, "event WallPin", 1, true))
end

return cases
