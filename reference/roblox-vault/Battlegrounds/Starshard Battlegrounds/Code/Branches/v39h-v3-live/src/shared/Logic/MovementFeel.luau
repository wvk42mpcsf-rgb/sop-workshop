--!strict
-- codex/movement-optin: the shared rules behind gaps 2, 6, 7 and 9a (Claude's Feel Gap Review 2026-10-23). Pure, so
-- the client, the server and the lune tests all use the same math. Every number comes from Config.Feel.Movement.
--   * dashAxes / predictsDash: which way a dash goes and which ones the client may predict (gap 2)
--   * new / predict / adopt / expire: the client's own predicted motion, matched to the server's echo (gap 2)
--   * pickTarget / stepIn: the M1 step-in target and distance, never through a wall (gap 6)
--   * aimCone / aimRange / aimEnabled / aimHelp: the aim help cone, never past range or through a wall (gap 7)
--   * isChainHit / isFinisher / chips: which M1s step or pin, and the Destructible chip count (gap 9a)
-- Vectors are plain { x, y, z } tables (Traverse.V3); `Cast` returns the first map hit point or nil.

export type V3 = { x: number, y: number, z: number }
export type Cast = (from: V3, direction: V3) -> V3?
export type Target = { position: V3, ally: boolean? }

export type DashConfig = {
	Enabled: boolean,
	AdoptWindow: number,
	AdoptDot: number,
	AdoptSpeed: number,
	RefuseAfter: number,
	ServerForgive: number,
	ForgiveEvery: number,
	SideLean: number,
	TrailingArm: number,
	BackTilt: number,
	DustCount: number,
}
export type StepConfig = {
	Enabled: boolean,
	Distance: number,
	Duration: number,
	ReachExtra: number,
	HalfAngle: number,
	StopDistance: number,
	WallMargin: number,
	MaxChainHit: number,
	MinInterval: number,
	VictimPush: number,
	VictimPushTime: number,
}
export type AimConfig = {
	Enabled: boolean,
	Touch: number,
	Gamepad: number,
	Mouse: number,
	ProjectileScale: number,
	RangeExtra: number,
	ProjectileRange: number,
	DefaultTouch: boolean,
	DefaultGamepad: boolean,
	DefaultMouse: boolean,
}
export type PinConfig = { Enabled: boolean, Distance: number, Stun: number }
export type MovementConfig = {
	Dash: DashConfig,
	StepIn: StepConfig,
	AimHelp: AimConfig,
	WallPin: PinConfig,
	Destructible: { Chips: number },
}

-- A motion the client started itself before the server answered.
export type Pending = {
	kind: string, -- "Dash"
	velocity: V3,
	at: number,
	origin: V3,
	deadline: number, -- no matching server echo by then: refused
}
export type Predictions = { pending: Pending? }

local MovementFeel = {}

local function v(x: number, y: number, z: number): V3
	return { x = x, y = y, z = z }
end
MovementFeel.v = v

local function sub(a: V3, b: V3): V3
	return v(a.x - b.x, a.y - b.y, a.z - b.z)
end

local function flatLength(a: V3): number
	return math.sqrt(a.x * a.x + a.z * a.z)
end

local function flatUnit(a: V3): V3?
	local length = flatLength(a)
	if length < 1e-6 then
		return nil
	end
	return v(a.x / length, 0, a.z / length)
end

local function length(a: V3): number
	return math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
end

-- Unsigned flat angle between two directions, degrees.
function MovementFeel.angle(a: V3, b: V3): number
	local ua, ub = flatUnit(a), flatUnit(b)
	if not ua or not ub then
		return 180
	end
	local dot = math.clamp(ua.x * ub.x + ua.z * ub.z, -1, 1)
	return math.deg(math.acos(dot))
end

-- ───────── gap 2: dashes ─────────

-- (forward sign, right sign) of a dash direction (Dash.FORWARD 0, BACK 1, LEFT 2, RIGHT 3), where right =
-- forward x up. The server's CombatService.dash and the client's prediction both build the world vector from it.
function MovementFeel.dashAxes(direction: number): (number, number)
	if direction == 0 then
		return 1, 0
	elseif direction == 1 then
		return -1, 0
	elseif direction == 2 then
		return 0, -1
	end
	return 0, 1
end

-- The world direction of a dash for a flat aim (unit, y = 0).
function MovementFeel.dashVector(direction: number, aim: V3): V3
	local forward = flatUnit(aim) or v(0, 0, -1)
	-- forward x (0, 1, 0) = (-fz, 0, fx)
	local right = v(-forward.z, 0, forward.x)
	local f, r = MovementFeel.dashAxes(direction)
	return v(forward.x * f + right.x * r, 0, forward.z * f + right.z * r)
end

-- Side and back dashes are predicted; the forward dash is an attack and stays server-run.
function MovementFeel.predictsDash(direction: number, config: DashConfig): boolean
	return config.Enabled and (direction == 1 or direction == 2 or direction == 3)
end

function MovementFeel.new(): Predictions
	return { pending = nil }
end

-- Record a motion the client just started. `ping` is the round trip (seconds).
function MovementFeel.predict(
	state: Predictions,
	kind: string,
	velocity: V3,
	origin: V3,
	now: number,
	ping: number,
	config: DashConfig
)
	state.pending = {
		kind = kind,
		velocity = velocity,
		at = now,
		origin = origin,
		deadline = now + math.clamp(ping, 0, 0.3) + config.RefuseAfter,
	}
end

-- The server's Lunge arrived: is it the echo of the pending prediction (so the client must NOT drive it again)?
-- Same direction (AdoptDot) and speed (AdoptSpeed) within AdoptWindow. Consumes the prediction on a match.
function MovementFeel.adopt(state: Predictions, velocity: V3, now: number, config: DashConfig): boolean
	local pending = state.pending
	if not pending then
		return false
	end
	if now - pending.at > config.AdoptWindow then
		state.pending = nil
		return false
	end
	local a, b = length(pending.velocity), length(velocity)
	if a < 1e-6 or b < 1e-6 then
		return false
	end
	local dot = (pending.velocity.x * velocity.x + pending.velocity.y * velocity.y + pending.velocity.z * velocity.z)
		/ (a * b)
	if dot < config.AdoptDot or math.abs(a - b) > config.AdoptSpeed * a then
		return false
	end
	state.pending = nil
	return true
end

-- A prediction whose echo never came by its deadline was refused: returned (and cleared) so the client can put
-- the body back at `origin`. nil otherwise.
function MovementFeel.expire(state: Predictions, now: number): Pending?
	local pending = state.pending
	if pending and now >= pending.deadline then
		state.pending = nil
		return pending
	end
	return nil
end

-- An authoritative motion (hit, Knockback, ragdoll, stun, a Lunge that is not this prediction's echo, KO or a
-- new rig) superseded the prediction: drop it WITHOUT returning its origin, so nothing ever puts the body back
-- there. True when there was one to drop.
function MovementFeel.cancel(state: Predictions): boolean
	local had = state.pending ~= nil
	state.pending = nil
	return had
end

-- FighterState phases the server only sets for motion it owns (3 Stunned, 4 Ragdolled, 5 SurgeCinematic, 6 KO):
-- a snapshot in one of these, received after the press, supersedes a predicted dash.
function MovementFeel.supersedingPhase(phase: number): boolean
	return phase == 3 or phase == 4 or phase == 5 or phase == 6
end

-- Server: how long a refused predicted dash may stand out of bounds before the guard counts it.
function MovementFeel.forgiveWindow(ping: number, config: DashConfig): number
	return math.clamp(ping, 0, 0.3) + config.ServerForgive
end

-- ───────── targets (gaps 6 and 7) ─────────

-- The best target inside `halfAngle` of `aim` and within `range` with a clear line (no map hit from origin to the
-- target). Score = angle (degrees) x distance, smaller wins. Allies never count.
function MovementFeel.pickTarget(
	origin: V3,
	aim: V3,
	targets: { Target },
	halfAngle: number,
	range: number,
	cast: Cast
): (number?, number)
	local best: number? = nil
	local bestScore = math.huge
	local bestDistance = 0
	for index, target in targets do
		if target.ally then
			continue
		end
		local offset = sub(target.position, origin)
		local distance = flatLength(offset)
		if distance < 1e-3 or distance > range then
			continue
		end
		local angle = MovementFeel.angle(aim, offset)
		if angle > halfAngle then
			continue
		end
		if cast(origin, offset) ~= nil then
			continue -- behind a wall
		end
		local score = math.max(angle, 0.5) * distance
		if score < bestScore then
			best, bestScore, bestDistance = index, score, distance
		end
	end
	return best, bestDistance
end

-- ───────── gap 6: M1 step-in ─────────

-- Chain index of an M1 id ("Stone.M1.2" -> 2); nil for launcher / slam / anything else.
function MovementFeel.chainIndex(moveId: string): number?
	local index = string.match(moveId, "%.M1%.(%d+)$")
	return if index then tonumber(index) else nil
end

function MovementFeel.isChainHit(moveId: string, config: StepConfig): boolean
	local index = MovementFeel.chainIndex(moveId)
	return index ~= nil and index >= 1 and index <= config.MaxChainHit
end

-- The last hit of the M1 chain (the finisher), given the hero's chain length.
function MovementFeel.isFinisher(moveId: string, chainLength: number): boolean
	return MovementFeel.chainIndex(moveId) == chainLength
end

-- How far an M1 steps along `aim` (studs, 0..Distance), and the target it stepped for. `reach` is the M1's own
-- reach. No target, a target already close, or a wall ahead all shrink it; it never passes a wall.
function MovementFeel.stepIn(
	origin: V3,
	aim: V3,
	targets: { Target },
	reach: number,
	config: StepConfig,
	cast: Cast
): (number, number?)
	if not config.Enabled then
		return 0, nil
	end
	local forward = flatUnit(aim)
	if not forward then
		return 0, nil
	end
	local index, distance =
		MovementFeel.pickTarget(origin, forward, targets, config.HalfAngle, reach + config.ReachExtra, cast)
	if not index then
		return 0, nil
	end
	local step = math.clamp(distance - config.StopDistance, 0, config.Distance)
	if step <= 0 then
		return 0, index
	end
	local probe = step + config.WallMargin
	local wall = cast(origin, v(forward.x * probe, 0, forward.z * probe))
	if wall then
		step = math.clamp(flatLength(sub(wall, origin)) - config.WallMargin, 0, step)
	end
	return step, index
end

-- The M1's reach in studs: the far edge of its hit box.
function MovementFeel.boxReach(box: { forward: number?, z: number }?): number
	if not box then
		return 0
	end
	return (box.forward or 0) + box.z / 2
end

-- ───────── gap 7: aim help ─────────

-- Is aim help on? `setting` is the LocalPlayer's Set_AimAssist (nil = the device default).
function MovementFeel.aimEnabled(setting: any, device: string, config: AimConfig): boolean
	if not config.Enabled then
		return false
	end
	if type(setting) == "boolean" then
		return setting
	end
	if device == "Touch" then
		return config.DefaultTouch
	elseif device == "Gamepad" then
		return config.DefaultGamepad
	end
	return config.DefaultMouse
end

-- Half-angle of the cone for a device and move kind (projectiles get ProjectileScale of it).
function MovementFeel.aimCone(device: string, kind: string?, config: AimConfig): number
	local cone = if device == "Touch" then config.Touch elseif device == "Gamepad" then config.Gamepad else config.Mouse
	if kind == "Projectile" then
		cone *= config.ProjectileScale
	end
	return cone
end

-- How far aim help looks for a move: its reach (box, rush; projectiles: their range capped at
-- ProjectileRange) + RangeExtra. 0 for moves with nothing to aim (Self).
function MovementFeel.aimRange(move: any, config: AimConfig): number
	if move == nil or move.kind == "Self" then
		return 0
	end
	local reach = MovementFeel.boxReach(move.box) + (move.rush or 0)
	for _, spec in move.projectiles or {} do
		reach = math.max(reach, math.min(spec.range or 0, config.ProjectileRange))
	end
	if reach <= 0 then
		return 0
	end
	return reach + config.RangeExtra
end

-- The (flat, unit) aim to send: bent onto the best target inside the cone and range with a clear line, else the
-- aim unchanged. Never bends more than `halfAngle`.
function MovementFeel.aimHelp(
	origin: V3,
	aim: V3,
	targets: { Target },
	halfAngle: number,
	range: number,
	cast: Cast
): (V3, number?)
	local forward = flatUnit(aim)
	if not forward or halfAngle <= 0 or range <= 0 then
		return aim, nil
	end
	local index = MovementFeel.pickTarget(origin, forward, targets, halfAngle, range, cast)
	if not index then
		return aim, nil
	end
	local toward = flatUnit(sub(targets[index].position, origin))
	return toward or aim, index
end

-- ───────── gap 9a: Destructible reaction ─────────

-- Chips for a wall pin: 0 unless the wall is tagged Destructible (and not DestructSkip), then the configured
-- count capped by the tier budget (Feel.DebrisCount; Low 0) and nothing under Reduced Effects.
function MovementFeel.chips(
	tagged: boolean,
	skip: boolean,
	budget: number,
	reducedEffects: boolean,
	config: { Chips: number }
): number
	if not tagged or skip or reducedEffects then
		return 0
	end
	return math.max(0, math.min(config.Chips, budget, 6))
end

return table.freeze(MovementFeel)
