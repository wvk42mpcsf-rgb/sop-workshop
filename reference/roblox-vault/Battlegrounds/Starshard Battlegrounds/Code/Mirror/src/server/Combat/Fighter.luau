--!strict
-- One combatant on the server: a player's character or a training dummy. Wraps the pure FighterState
-- (rules) with the Roblox instances, lag-compensation history and bookkeeping for rewards and sync.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local CrowdGuard = require(ReplicatedStorage.Shared.Logic.CrowdGuard)
local FighterState = require(ReplicatedStorage.Shared.Logic.FighterState)
local History = require(ReplicatedStorage.Shared.Logic.History)
local MoveGuard = require(ReplicatedStorage.Shared.Logic.MoveGuard)
local RateLimiter = require(ReplicatedStorage.Shared.Logic.RateLimiter)
local Types = require(ReplicatedStorage.Shared.Data.Types)

export type DummyMode = "Standing" | "Blocking" | "Parry" | "Moving"

export type Fighter = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	player: Player?,
	dummy: DummyMode?,
	name: string,
	hero: Types.Hero,
	state: FighterState.State,
	history: History.History<Vector3>,
	crowd: CrowdGuard.Log,
	contributions: { [Player]: { damage: number, at: number } },
	moveToken: number, -- bumps when a move starts or is interrupted; scheduled hits check it
	aim: Vector3,
	actionBucket: RateLimiter.Bucket,
	-- movement guard
	lastLegal: Vector3,
	lastSampleAt: number,
	strikes: number,
	allowances: { MoveGuard.Grant }, -- R096: directional displacements the server granted (dash, rush, knockback)
	walkLog: { MoveGuard.SpeedMark }, -- R097: walk speeds the server set (stun, attacking and slows lower it)
	airborneFromY: number, -- R100: root height when the guard last saw ground under the fighter
	airborneAt: number, -- R100: when that was (one jump arc is measured from here, not from each sample)
	launched: boolean, -- R101: a knock replaced its velocity in the air, so no jump arc until it lands again
	-- codex/movement-optin gap 2: a refused predicted dash may stand out of bounds until forgiveUntil (no strike;
	-- the guard holds lastLegal). trustedPosition is not special-cased for that window: it still follows any
	-- grant the server gave earlier. forgiveArmedAt rate-limits it (Feel.Movement.Dash.ForgiveEvery).
	forgiveUntil: number,
	forgiveArmedAt: number,
	lastStepAt: number, -- gap 6: when this fighter last stepped in on an M1
	-- sync
	dirty: boolean,
	lastSyncAt: number,
	ragdolled: boolean,
	koHandled: boolean,
}

local Fighter = {}

local HISTORY_SAMPLES = 64

function Fighter.new(model: Model, humanoid: Humanoid, root: BasePart, hero: Types.Hero, now: number): Fighter
	return {
		model = model,
		humanoid = humanoid,
		root = root,
		player = nil,
		dummy = nil,
		name = model.Name,
		hero = hero,
		state = FighterState.new(hero.id, now),
		history = History.new(HISTORY_SAMPLES),
		crowd = CrowdGuard.new(),
		contributions = {},
		moveToken = 0,
		aim = Vector3.new(0, 0, -1),
		actionBucket = RateLimiter.new(Config.Rate.ActionBurst, Config.Rate.ActionPerSecond, now),
		lastLegal = root.Position,
		lastSampleAt = now,
		strikes = 0,
		allowances = {},
		walkLog = {},
		airborneFromY = root.Position.Y,
		airborneAt = now,
		launched = false,
		forgiveUntil = -math.huge,
		forgiveArmedAt = -math.huge,
		lastStepAt = -math.huge,
		dirty = true,
		lastSyncAt = 0,
		ragdolled = false,
		koHandled = false,
	}
end

-- Where this fighter's root was at `time` (interpolated), for lag-compensated hit checks.
function Fighter.positionAt(fighter: Fighter, time: number): Vector3
	local sample = History.at(fighter.history, time)
	if not sample then
		return fighter.root.Position
	end
	return sample.older:Lerp(sample.newer, sample.alpha)
end

function Fighter.ping(fighter: Fighter): number
	local player = fighter.player
	if not player then
		return 0
	end
	local ok, ping = pcall(function()
		return player:GetNetworkPing()
	end)
	return if ok and type(ping) == "number" then ping else 0
end

local mapCast: ((from: Vector3, direction: Vector3) -> RaycastResult?)? = nil

-- Hitboxes hands over its map raycast (Fighter can't require Hitboxes: Hitboxes requires Fighter).
function Fighter.useMapCast(cast: (from: Vector3, direction: Vector3) -> RaycastResult?)
	mapCast = cast
end

local function gravity(): number
	local value = workspace.Gravity
	return if value == value and value > 0 then value else 196.2
end

-- R097: remember the walk speed the server set (CombatService sets it every frame; only changes are logged).
function Fighter.noteWalkSpeed(fighter: Fighter, speed: number, now: number)
	local log = fighter.walkLog
	local last = log[#log]
	if last and last.speed == speed then
		return
	end
	table.insert(log, { at = now, speed = speed })
	-- Keep ~3 s of history, plus the mark in force at the start of it.
	while #log > 2 and log[2].at < now - 3 do
		table.remove(log, 1)
	end
end

export type Check = {
	offset: Vector3, -- the fitted offset from lastLegal
	excess: number, -- horizontal studs outside the region (0 = legal)
	walkRadius: number,
	riseExcess: number, -- upward studs over the limit (0 = legal)
	rise: number, -- upward studs allowed without grants (jump + slack)
	distanceUses: { number },
	riseUses: { number },
}

-- R096/R097: fits `position` into the legal region since `from` (see MoveGuard). `slack` is the guard's Slack
-- for samples, or Movement.TrustSlack for hit origins.
function Fighter.check(fighter: Fighter, position: Vector3, from: number, now: number, slack: number): Check
	local rules = Config.Movement
	local offset = position - fighter.lastLegal
	local lag = rules.SpeedLag + math.min(Fighter.ping(fighter), 0.3)
	local fallback = fighter.hero.walkSpeed
	local walk = MoveGuard.walkDistance(fighter.walkLog, from, now, lag, fallback, rules.MinDriftSpeed)
	local walkRadius = walk * rules.Tolerance + slack
	-- R115: grant clocks read one round trip late. The server starts a grant when it SENDS the knock or lunge;
	-- an honest client starts moving when it arrives and its position comes back a trip later, so what the
	-- server sees is the motion ~RTT (GetNetworkPing, a round trip) behind. Reading the clocks at now - RTT
	-- removes only a laggy spoofer's head start; a client can't show the motion sooner than that. Capped at
	-- 0.3 s, minus a small jitter margin so a dip below the averaged ping isn't punished.
	local clock = now - math.max(0, math.min(Fighter.ping(fighter), rules.MaxGrantLag) - rules.GrantLagMargin)
	-- R100: one jump arc measured from where the fighter last stood on ground (not a fresh arc per sample, which
	-- let a steady climb pass forever), as an allowance above lastLegal. No jump while it can't move at all.
	local canJump = not fighter.launched
		and MoveGuard.walkDistance(fighter.walkLog, fighter.airborneAt, now, lag, fallback, 0) > 0
	local arc = if canJump then MoveGuard.ballisticRise(rules.RiseSpeed, gravity(), now - fighter.airborneAt) else 0
	local rise = fighter.airborneFromY
		+ arc * rules.JumpTolerance
		+ math.min(slack, rules.JumpSlack)
		- fighter.lastLegal.Y
	local fx, fz, excess, distanceUses = MoveGuard.fitHorizontal(
		fighter.allowances,
		from,
		now,
		rules.GrantTolerance,
		walkRadius,
		offset.X,
		offset.Z,
		clock
	)
	local fy, riseExcess, riseUses =
		MoveGuard.fitRise(fighter.allowances, from, now, rules.GrantTolerance, rise, offset.Y, clock)
	local fall = rules.VerticalSlack + rules.FallSpeed * math.max(0, now - from) * rules.Tolerance
	fy = math.max(fy, -fall)
	return {
		offset = Vector3.new(fx, fy, fz),
		excess = excess,
		walkRadius = walkRadius,
		riseExcess = riseExcess,
		rise = rise,
		distanceUses = distanceUses,
		riseUses = riseUses,
	}
end

-- The movement guard's sample: legal only if the root is inside the region (with the guard's Slack). A legal
-- sample consumes what it used of each grant, so no grant can be spent twice.
function Fighter.sampleLegal(fighter: Fighter, now: number): boolean
	local check = Fighter.check(fighter, fighter.root.Position, fighter.lastSampleAt, now, Config.Movement.Slack)
	if check.excess > 0 or check.riseExcess > 0 then
		return false
	end
	MoveGuard.consume(fighter.allowances, check.distanceUses, check.riseUses)
	-- R100: height a grant lifted it to is now part of the arc's ceiling (holding it is legal, e.g. a hover).
	local lifted = 0
	for _, use in check.riseUses do
		lifted += use
	end
	fighter.airborneFromY += lifted * Config.Movement.GrantTolerance
	Fighter.noteGround(fighter, now)
	return true
end

-- How far the root stands above the floor (HipHeight + half the root's height; 3 for the default rig).
function Fighter.standHeight(fighter: Fighter): number
	local height = fighter.humanoid.HipHeight + fighter.root.Size.Y / 2
	return if height == height and height > 0 then height else 3
end

-- R100: on a legal sample, ground under the root (a short server ray down) resets the airborne arc there.
-- R110: re-based from the FLOOR (hit height + stand height), never from a root already partway up a jump,
-- so a sample in a jump's first studs can't restart the arc in mid-air.
function Fighter.noteGround(fighter: Fighter, now: number)
	local position = fighter.root.Position
	local hit = mapCast and mapCast(position, Vector3.new(0, -Config.Movement.GroundProbe, 0))
	if hit then
		fighter.airborneFromY = math.min(position.Y, hit.Position.Y + Fighter.standHeight(fighter))
		fighter.airborneAt = now
		fighter.launched = false
	end
end

-- R076/R080/R096: the server's trusted position for a fighter right now, the anchor for EVERY hit origin and
-- (R097) for player victims too (rewind history, projectile spheres, behavior range checks). A player owns
-- their character physics, so the replicated root is fitted into the legal region since the last legal sample
-- (at most Movement.TrustWindow of walking, with the small TrustSlack). A root far outside it (more than the
-- walk radius past the region, or above the rise limit by more than the rise allowance) is a teleport, not
-- jitter, and counts as the last legal spot. Never past a wall on the way. Dummies are server-owned.
function Fighter.trustedPosition(fighter: Fighter, now: number): Vector3
	local position = fighter.root.Position
	if not fighter.player then
		return position
	end
	local base = fighter.lastLegal
	local offset = position - base
	if offset.X ~= offset.X or offset.Y ~= offset.Y or offset.Z ~= offset.Z then
		return base
	end
	local from = math.max(fighter.lastSampleAt, now - Config.Movement.TrustWindow)
	local check = Fighter.check(fighter, position, from, now, Config.Movement.TrustSlack)
	if check.excess > check.walkRadius or check.riseExcess > math.max(check.rise, Config.Movement.TrustSlack) then
		return base
	end
	local candidate = base + check.offset
	local travel = candidate - base
	if mapCast and travel.Magnitude > 0.05 then
		local wall = mapCast(base, travel)
		if wall then
			local back = (wall.Position - base).Magnitude - 0.5
			candidate = if back > 0 then base + travel.Unit * back else base
		end
	end
	return candidate
end

-- Grant a burst of server-commanded movement as a directional displacement (R096). `velocity` is what the
-- server sent; `duration` how long it drives (a lunge) or the knockback's hold time. A lunge travels
-- velocity x duration; an impulse (knockback) drives Movement.KnockDrive like Controllers/Motion. Both add the
-- airtime of any upward part and a little momentum. Grace (Movement.AllowanceGrace) only widens the window.
-- `lead` (codex/movement-optin gap 2): a client-predicted dash started before this request reached the server,
-- so its grant opens that much earlier (the caller passes the capped grant lag; never more than MaxGrantLag).
function Fighter.allowSpeed(
	fighter: Fighter,
	velocity: Vector3,
	duration: number,
	now: number,
	impulse: boolean?,
	ragdoll: number?,
	lead: number?
)
	local rules = Config.Movement
	local g = gravity()
	local flatSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local up = math.max(0, velocity.Y)
	local ragdolled = impulse == true and (ragdoll or 0) > 0
	local drive = if impulse then rules.KnockDrive else duration
	-- R115: a ragdoll knock sets the velocity once (Controllers/Motion), so its rise has no driven part. The
	-- path keeps the drive term: a ragdolled body slides a little on landing.
	local riseDrive = if ragdolled then 0 else drive
	local momentum = if impulse then rules.ImpulseMomentum else rules.PushMomentum
	local airtime = 2 * up / g
	local distance = flatSpeed * (drive + airtime + momentum)
	local rise = up * riseDrive + up * up / (2 * g)
	local untilTime = now + duration + rules.AllowanceGrace -- R101: grace lengthens the window, never the path
	-- R115: only when the client really overrides its velocity (Motion: a non-zero velocity, or a ragdoll,
	-- which sets it outright). A stun-only hit leaves the jump in progress alone.
	if impulse and fighter.player and (velocity.Magnitude > 0.01 or ragdolled) then
		-- R101: a knock sets the velocity outright (Motion.Knockback), so any jump in progress is replaced by
		-- the launch: rise from here is the launch's own ballistic arc (the grant), with no extra jump arc.
		fighter.airborneFromY = Fighter.trustedPosition(fighter, now).Y
		fighter.airborneAt = now
		fighter.launched = true
	end
	-- R105: the rise is reached along the real arc (driven, then ballistic), not all on the first frame.
	MoveGuard.grant(
		fighter.allowances,
		velocity.X,
		velocity.Z,
		distance,
		rise,
		now - math.max(0, lead or 0), -- gap 2: a predicted dash's grant starts when the client really started
		untilTime,
		now - 2,
		up,
		riseDrive,
		g,
		if impulse then flatSpeed else 0 -- R115: knocks are gated; dashes and lunges are not
	)
end

function Fighter.flatLook(fighter: Fighter): Vector3
	local look = fighter.root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
end

return Fighter
