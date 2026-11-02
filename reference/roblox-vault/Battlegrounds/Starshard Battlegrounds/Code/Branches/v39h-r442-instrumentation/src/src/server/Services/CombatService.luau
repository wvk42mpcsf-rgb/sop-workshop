--!strict
-- The server-authoritative combat loop. Clients send intents (Net: UseMove, SetBlock, Dash, BreakFree,
-- ActivateSurge); this service checks them against the FighterState machine, runs moves from hero data
-- (melee boxes, rushes, grabs, projectiles, self statuses) plus behavior hooks, resolves hits with
-- CombatRules, and handles knockback, ragdolls, KOs, rewards, the movement guard and HUD state sync.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Api = require(script.Parent.Parent.Heroes.Api)
local Behaviors = require(script.Parent.Parent.Heroes.Behaviors)
local Cooldowns = require(ReplicatedStorage.Shared.Logic.Cooldowns)
local CombatRules = require(ReplicatedStorage.Shared.Logic.CombatRules)
local Config = require(ReplicatedStorage.Shared.Config)
local ConfirmLogic = require(ReplicatedStorage.Shared.Logic.ConfirmLogic)
local CrowdGuard = require(ReplicatedStorage.Shared.Logic.CrowdGuard)
local DataService = require(script.Parent.DataService)
local FeelLogic = require(ReplicatedStorage.Shared.Logic.FeelLogic)
local Fighter = require(script.Parent.Parent.Combat.Fighter)
local FighterState = require(ReplicatedStorage.Shared.Logic.FighterState)
local FxRelevance = require(ReplicatedStorage.Shared.Logic.FxRelevance)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local HitAudioLogic = require(ReplicatedStorage.Shared.Logic.HitAudioLogic)
local Hitboxes = require(script.Parent.Parent.Combat.Hitboxes)
local History = require(ReplicatedStorage.Shared.Logic.History)
local Map = require(ReplicatedStorage.Shared.Data.Map)
local MoveLookup = require(ReplicatedStorage.Shared.Logic.MoveLookup)
local Airborne = require(script.Parent.Parent.Combat.Airborne)
local MovementFeel = require(ReplicatedStorage.Shared.Logic.MovementFeel)
local Net = require(ServerScriptService.Server.Net)
local Projectiles = require(script.Parent.Parent.Combat.Projectiles)
local Ragdoll = require(script.Parent.Parent.Combat.Ragdoll)
local RateLimiter = require(ReplicatedStorage.Shared.Logic.RateLimiter)
local Registry = require(script.Parent.Parent.Combat.Registry)
local Rewards = require(ReplicatedStorage.Shared.Logic.Rewards)
local Signal = require(ReplicatedStorage.Packages.Signal)
local StanceLogic = require(ReplicatedStorage.Shared.Logic.StanceLogic)
local Traverse = require(ReplicatedStorage.Shared.Logic.Traverse)
local Types = require(ReplicatedStorage.Shared.Data.Types)
local Validate = require(ReplicatedStorage.Shared.Logic.Validate)

type Fighter = Fighter.Fighter

local NO_HITS: { Types.Hit } = {}
local NO_PROJECTILES: { Types.Projectile } = {}

local DecoderProbe = require(script.Parent.Parent.Test.DecoderProbe)

local CombatService = {}

-- (fighter, killer?) after the KO ragdoll + poof; HeroService/DummyService respawn from here.
CombatService.knockedOut = Signal.new()

local PHASE_CODE: { [string]: number } = {
	Free = 0,
	Blocking = 1,
	Attacking = 2,
	Stunned = 3,
	Ragdolled = 4,
	SurgeCinematic = 5,
	KO = 6,
}
local HIT_KIND: { [string]: number } = {
	Hit = 0,
	Blocked = 1,
	Parried = 2,
	GuardBroken = 3,
	Countered = 4,
	Immune = 5,
}

-- The dash's front strike is not hero data; it is a quick tap, so it reads as a Light hit (R136).
local DASH_STRIKE_ID = "Dash.Forward"

local moveArmor: { [Fighter]: { value: number, untilTime: number } } = {}
local lastPaid: { [Player]: { [number]: number } } = {}
local lastPacketKey: { [Fighter]: string } = {}

local function now(): number
	return os.clock()
end

local function flat(direction: Vector3): Vector3
	local f = Vector3.new(direction.X, 0, direction.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end

-- R178: ProjectileSpawn/Redirect.Owner, from the server's own projectile record (never client input). Cosmetic:
-- clients only use it to keep their own shot's flight Trail last when VFX caps bite. 0 = dummy / unknown.
local function ownerUserId(fighter: Fighter.Fighter): number
	local owner = fighter.player
	return if owner then owner.UserId else 0
end

local function rgbVector(rgb: { number }): Vector3
	return Vector3.new(rgb[1] or 255, rgb[2] or 255, rgb[3] or 255)
end

-- ───────── movement helpers ─────────

-- Owner-side motion (players own their character physics), server-side for dummies.
-- R080: where the server trusts a fighter to be (never the raw client-owned root). Every hit and effect origin.
-- codex/fx-cull (R355 read #2): HitFx / MoveFx / WallPin go only to players near the effect (Config.Vfx.Relevance,
-- FxRelevance.recipients). The fighters' own players always get them; anyone without a live fighter root too.
-- Cosmetic packets only: every hit, status and FighterState update still goes out exactly as before.
local fxRelevance = Config.Vfx.Relevance
local function fxRecipients(origin: Vector3, involved: { Fighter? }): { Player }
	local listeners: { FxRelevance.Listener } = {}
	for _, player in Players:GetPlayers() do
		local fighter = Registry.fromPlayer(player)
		local root = if fighter then fighter.root else nil
		table.insert(listeners, {
			player = player,
			position = if root and root.Parent then root.Position else nil,
		})
	end
	local mine: { [any]: boolean } = {}
	for _, fighter in involved do
		if fighter and fighter.player then
			mine[fighter.player] = true
		end
	end
	return FxRelevance.recipients(origin, listeners, fxRelevance.ServerRadius, mine)
end

-- R430: lifetime bounded by register/unregister; client ids cannot select sequence or moves.
local ownerSequence: { [Fighter]: number } = {}
local ownerRequest: { [Fighter]: number } = {}
local function ownerResult(fighter: Fighter, requestId: number, ok: boolean, move: string, aim: Vector3)
	local owner = fighter.player
	if not Config.OwnerAck.Enabled or not owner then
		return
	end
	local t, shared = now(), workspace:GetServerTimeNow()
	Net.MoveResult.Fire(owner, {
		Rig = fighter.model,
		RequestId = requestId,
		Sequence = ownerSequence[fighter] or 0,
		Ok = ok,
		Move = move,
		Aim = aim,
		Chain = fighter.state.chainIndex,
		BusyAt = shared + math.max(0, fighter.state.busyUntil - t),
		M1EndAt = if fighter.state.lastM1End == -math.huge then 0 else shared + fighter.state.lastM1End - t,
	})
end

local function moveFx(fighter: Fighter, move: string, aim: Vector3, requestId: number?)
	DecoderProbe.started()
	if Config.OwnerAck.Enabled and fighter.player then
		ownerSequence[fighter] = (ownerSequence[fighter] or 0) + 1
		ownerResult(fighter, requestId or 0, true, move, aim)
	end
	Net.MoveFx.FireList(
		fxRecipients(fighter.root.Position, { fighter }),
		{ Fighter = fighter.model, Move = move, Aim = aim }
	)
end

local function anchor(fighter: Fighter): Vector3
	return Fighter.trustedPosition(fighter, now())
end

local function push(fighter: Fighter, velocity: Vector3, duration: number, lead: number?)
	local t = now()
	Fighter.allowSpeed(fighter, velocity, duration, t, nil, nil, lead)
	local player = fighter.player
	if player then
		Net.Lunge.Fire(player, { Velocity = velocity, Duration = duration })
	else
		fighter.root.AssemblyLinearVelocity = velocity
	end
end

local function knock(fighter: Fighter, velocity: Vector3, ragdoll: number, stun: number)
	local t = now()
	Fighter.allowSpeed(fighter, velocity, math.max(0.4, ragdoll), t, true, ragdoll)
	local player = fighter.player
	if player then
		Net.Knockback.Fire(player, { Velocity = velocity, Ragdoll = ragdoll, Stun = stun })
	elseif velocity.Magnitude > 0 then
		fighter.root.AssemblyLinearVelocity = velocity
	end
end

local function setRagdoll(fighter: Fighter, on: boolean)
	if fighter.ragdolled == on then
		return
	end
	fighter.ragdolled = on
	Ragdoll.set(fighter.model, on, fighter.player == nil)
end

local function interrupt(fighter: Fighter)
	fighter.moveToken += 1
	moveArmor[fighter] = nil
end

-- ───────── behavior context ─────────

-- Filled in after the move functions below (it needs applyHit and the rush helpers).
local ctx: Api.Ctx

-- ───────── KO ─────────

local function displayName(fighter: Fighter): string
	local player = fighter.player
	return if player then player.DisplayName else fighter.name
end

local function payRewards(victim: Fighter, killer: Fighter?)
	local victimPlayer = victim.player
	if not victimPlayer then
		return -- dummies give nothing (Config.Rewards.DummyShards = 0)
	end
	local position = victim.root.Position
	if Map.isTrainingZone(position.X, position.Z) then
		return
	end
	local t = now()
	local shares: { [Player]: number } = {}
	for attacker, entry in victim.contributions do
		if t - entry.at <= Config.Rewards.AssistWindow and attacker ~= victimPlayer and attacker.Parent == Players then
			shares[attacker] = entry.damage
		end
	end
	for player, shards in Rewards.split(shares, Config.Rewards.ShardsPerKo) do
		local paid = lastPaid[player]
		if not paid then
			paid = {}
			lastPaid[player] = paid
		end
		if Rewards.pairAllowed(paid[victimPlayer.UserId], t) then
			paid[victimPlayer.UserId] = t
			DataService.addShards(player, shards)
			Net.Notice.Fire(player, { Text = `+{shards} Shards`, Kind = 2 })
		end
	end
	local killerPlayer = if killer then killer.player else nil
	if killerPlayer and killerPlayer ~= victimPlayer then
		DataService.bumpStat(killerPlayer, "Kos", 1)
	end
	DataService.bumpStat(victimPlayer, "Bonked", 1)
end

local function lastAttacker(victim: Fighter): Fighter?
	local best: Player? = nil
	local bestAt = -math.huge
	for player, entry in victim.contributions do
		if entry.at > bestAt and now() - entry.at <= Config.Rewards.AssistWindow then
			best, bestAt = player, entry.at
		end
	end
	return if best then Registry.fromPlayer(best) else nil
end

-- Gap 3 (codex/guard-feedback): mirrors "is blocking" onto the model so every client can show it (Guarding) and
-- the low-guard crack (GuardLow). Written only on change; presentation only, no rule reads these attributes back.
-- Gap 5 fix: also mirrors the existing stun phase as Stunned, so every client keeps the stance off for the whole stun.
local function syncGuard(fighter: Fighter)
	local s = fighter.state
	local phase = FighterState.phase(s, now())
	local stunned = StanceLogic.stunnedAttribute(phase)
	if fighter.model:GetAttribute("Stunned") ~= stunned then
		fighter.model:SetAttribute("Stunned", stunned)
	end
	local guarding, low =
		StanceLogic.guardAttributes(phase, s.guard, Config.Block.GuardMax, Config.Feel.Guard :: StanceLogic.GuardConfig)
	local model = fighter.model
	if model:GetAttribute("Guarding") ~= guarding then
		model:SetAttribute("Guarding", guarding)
	end
	if model:GetAttribute("GuardLow") ~= low then
		model:SetAttribute("GuardLow", low)
	end
end

local function handleKo(victim: Fighter, killer: Fighter?)
	if victim.koHandled then
		return
	end
	victim.koHandled = true
	FighterState.knockOut(victim.state)
	syncGuard(victim)
	interrupt(victim)
	victim.dirty = true
	Projectiles.clearOwner(victim)
	victim.humanoid.Health = 0
	setRagdoll(victim, true)
	knock(victim, Vector3.zero, Config.Fighter.KoRagdollTime + 1, 0)
	Net.KoFeed.FireAll({
		Attacker = if killer and killer ~= victim then displayName(killer) else "",
		Victim = displayName(victim),
	})
	payRewards(victim, killer)
	task.delay(Config.Fighter.KoRagdollTime, function()
		if victim.model.Parent then
			-- The KO-ing player's cosmetic KO effect (a character attribute; visual only, never read for combat).
			local effect = if killer then killer.model:GetAttribute("KoEffect") else nil
			Net.Poof.FireAll({
				Position = victim.root.Position,
				Color = rgbVector(victim.hero.palette.glow),
				Effect = if type(effect) == "string" then string.sub(effect, 1, 16) else "Poof",
			})
		end
		CombatService.unregister(victim)
		CombatService.knockedOut:Fire(victim, killer)
	end)
end

-- ───────── hits ─────────

local function isM1(move: Types.Move): boolean
	return string.find(move.id, ".M1.", 1, true) ~= nil
end

-- ───────── codex/movement-optin (gaps 2, 6, 9a): Config.Feel.Movement ─────────

local movementFeel = Config.Feel.Movement :: MovementFeel.MovementConfig

local function toFeel(position: Vector3): MovementFeel.V3
	return MovementFeel.v(position.X, position.Y, position.Z)
end

local function fromFeel(position: MovementFeel.V3): Vector3
	return Vector3.new(position.x, position.y, position.z)
end

-- The map ray for MovementFeel: the first map hit point from `from` along `direction`, or nil.
local function feelCast(from: MovementFeel.V3, direction: MovementFeel.V3): MovementFeel.V3?
	local hit = Hitboxes.castMap(fromFeel(from), fromFeel(direction))
	return if hit then toFeel(hit.Position) else nil
end

-- Everyone `fighter` could hit, at their trusted positions (FFA: nobody is an ally yet).
local function enemiesOf(fighter: Fighter, t: number): ({ MovementFeel.Target }, { Fighter })
	local targets: { MovementFeel.Target } = {}
	local list: { Fighter } = {}
	for _, other in Registry.all() do
		if other ~= fighter and not other.state.ko and other.model.Parent ~= nil then
			table.insert(targets, { position = toFeel(Fighter.trustedPosition(other, t)) })
			table.insert(list, other)
		end
	end
	return targets, list
end

-- Gap 6: M1 1-3 step the attacker along its (server-approved) aim toward a target in the cone, through the same
-- Lunge + directional grant as every lunge. No target, a close target or a wall: a shorter step or none.
local function stepIn(fighter: Fighter, move: Types.Move, aim: Vector3, t: number)
	local config = movementFeel.StepIn
	if not config.Enabled or not MovementFeel.isChainHit(move.id, config) then
		return
	end
	if t - fighter.lastStepAt < config.MinInterval then
		return
	end
	local origin = anchor(fighter)
	local targets = enemiesOf(fighter, t)
	local step =
		MovementFeel.stepIn(toFeel(origin), toFeel(aim), targets, MovementFeel.boxReach(move.box), config, feelCast)
	if step <= 0.05 then
		return
	end
	fighter.lastStepAt = t
	push(fighter, aim * (step / config.Duration), config.Duration)
end

-- Gap 9a: a wall within WallPin.Distance behind the victim (away from the source) for an M1 finisher.
local function pinWall(
	attacker: Fighter,
	move: Types.Move,
	hit: Types.Hit,
	victimAt: Vector3,
	away: Vector3
): RaycastResult?
	local config = movementFeel.WallPin
	if not config.Enabled or not isM1(move) or hit.ender or (hit.ragdoll or 0) <= 0 then
		return nil
	end
	if not MovementFeel.isFinisher(move.id, #attacker.hero.m1.chain) then
		return nil
	end
	return Hitboxes.castMap(victimAt, away * config.Distance)
end

function CombatService.applyHit(
	attacker: Fighter,
	victim: Fighter,
	hit: Types.Hit,
	move: Types.Move,
	source: Vector3,
	projectile: boolean
)
	if victim.state.ko or attacker == victim then
		return
	end
	local t = now()
	local crowd = CrowdGuard.record(victim.crowd, attacker, t)
	local victimAt = Fighter.trustedPosition(victim, t)
	local toSource = flat(source - victimAt)
	local wall = pinWall(attacker, move, hit, victimAt, flat(victimAt - source))
	local armor = moveArmor[victim]
	local report = CombatRules.applyHit(attacker.state, victim.state, hit, {
		now = t,
		crowd = crowd,
		projectile = projectile,
		unblockable = move.unblockable == true,
		guardBreak = move.guardBreak == true,
		facingDot = Fighter.flatLook(victim):Dot(toSource),
		victimPing = Fighter.ping(victim),
		victimMoveArmor = if armor and t < armor.untilTime then armor.value else 0,
		damageScale = if attacker.state.surgeActive and isM1(move) then attacker.hero.surge.m1Multiplier else 1,
		m1 = isM1(move),
		wallPin = if wall then movementFeel.WallPin.Stun else nil,
	})
	attacker.dirty = true
	victim.dirty = true
	syncGuard(victim) -- gap 3: a guard break / stun drops Guarding in the same step as this hit's HitFx
	syncGuard(attacker)

	local position = victimAt + Vector3.new(0, 1.5, 0)
	local reported = report.damage
	if report.result == "Countered" then
		position = anchor(attacker) + Vector3.new(0, 1.5, 0)
		reported = report.counterDamage
	end
	-- R136: Attacker and Weight are always set here, from the server's own fighters and move data; clients never
	-- send them. A counter is the defender striking back, so the roles swap and it reads as a Heavy hit.
	local countered = report.result == "Countered"
	local hitWeight: FeelLogic.Weight = if countered
		then "Heavy"
		elseif move.id == DASH_STRIKE_ID or report.slamBlocked then "Light" -- R353 Y2: a blocked slam reads light
		else FeelLogic.serverWeight(attacker.hero, move, hit)
	Net.HitFx.FireList(fxRecipients(position, { attacker, victim }), {
		Victim = if countered then attacker.model else victim.model,
		Attacker = if countered then victim.model else attacker.model,
		Weight = hitWeight,
		Position = position,
		Kind = HIT_KIND[report.result] or 0,
		Damage = reported,
		Combo = math.clamp(victim.state.stun.hits, 0, 255),
		-- R232: which contact landed (presentation only; a counter is not the attacker's move).
		Move = if countered then nil else move.id,
		Hit = if countered then 0 else HitAudioLogic.contactIndex(move, hit),
		-- Gap 8: the Surge confirm beat's flag, from the server's own hero / move data (presentation only).
		Finisher = if ConfirmLogic.serverFinisher(attacker.hero, move, hit, report.result) then true else nil,
		-- R353 Y2: a blocked Downslam must not look or sound like a second knockdown (presentation only).
		NoKnock = if report.slamBlocked then true else nil,
	})

	if report.result == "Countered" or report.result == "Parried" then
		interrupt(attacker)
		knock(attacker, flat(anchor(attacker) - victimAt) * 12, 0, attacker.state.stunUntil - t)
		if report.attackerKo then
			handleKo(attacker, victim)
		end
		return
	elseif report.result == "GuardBroken" then
		interrupt(victim)
		knock(victim, Vector3.zero, 0, report.stun)
		return
	elseif report.result ~= "Hit" then
		return
	end

	local attackerPlayer = attacker.player
	if attackerPlayer and report.damage > 0 then
		local entry = victim.contributions[attackerPlayer]
		if entry then
			entry.damage += report.damage
			entry.at = t
		else
			victim.contributions[attackerPlayer] = { damage = report.damage, at = t }
		end
		DataService.bumpStat(attackerPlayer, "DamageDealt", report.damage)
	end

	if report.ko then
		handleKo(victim, attacker)
		return
	end

	if report.stun > 0 then
		interrupt(victim)
	end
	local away = flat(victimAt - source)
	local weight = HeroRegistry.knockbackTaken[victim.hero.weight] or 1
	local velocity = Vector3.zero
	if not report.armored and not report.slamBlocked then
		-- R327: a blocked Downslam (target already down) adds no launch either.
		velocity = away * (hit.knockback or 0) * weight + Vector3.new(0, hit.lift or 0, 0) * weight
		if hit.pull then
			-- Pull toward the attacker, but never past them: stop ~3 studs in front (0.3 s of travel).
			local distance = (victimAt - source).Magnitude
			velocity = -away * math.min(hit.pull, math.max(0, distance - 3) / 0.3)
		end
	end
	if report.wallPinned then
		-- Gap 9a: pinned against the wall instead of launched (the stun is already the pin's).
		velocity = Vector3.zero
		FighterState.addStatus(victim.state, { kind = "WallPinned", duration = report.stun }, t)
		local pinned = wall :: RaycastResult
		Net.WallPin.FireList(
			fxRecipients(pinned.Position, { attacker, victim }),
			{ Victim = victim.model, Point = pinned.Position, Normal = pinned.Normal }
		)
	elseif
		movementFeel.StepIn.Enabled
		and MovementFeel.isChainHit(move.id, movementFeel.StepIn)
		and velocity.Magnitude < 1e-3
		and not report.armored
	then
		-- Gap 6: the M1 1-3 victim drifts a little away so the chain keeps its spacing (Lunge for players,
		-- velocity for dummies; granted like every push).
		push(victim, away * movementFeel.StepIn.VictimPush, movementFeel.StepIn.VictimPushTime)
	end
	if report.ragdoll > 0 then
		setRagdoll(victim, true)
	end
	if velocity.Magnitude > 0 or report.stun > 0 then
		knock(victim, velocity, report.ragdoll, report.stun)
	end

	if hit.onHit then
		FighterState.addStatus(victim.state, hit.onHit, t)
	end
	local hooks = Behaviors.hooks(attacker.hero.id, move.id)
	if hooks and hooks.onHit then
		hooks.onHit(ctx, attacker, victim, move, report)
	end
end

-- ───────── moves ─────────

local function originFor(fighter: Fighter, aim: Vector3): CFrame
	local position = anchor(fighter)
	return CFrame.lookAt(position, position + aim)
end

local function scheduleHit(fighter: Fighter, move: Types.Move, hit: Types.Hit, token: number, rushFrom: Vector3?)
	task.delay(hit.at, function()
		if fighter.moveToken ~= token or fighter.state.ko or fighter.model.Parent == nil then
			return
		end
		local t = now()
		local victims
		if rushFrom then
			local to = anchor(fighter)
			-- Path is computed by the server from the start point along the approved aim, never from the client.
			local planned = rushFrom + fighter.aim * (move.rush or 0)
			local wall = Hitboxes.castMap(rushFrom, planned - rushFrom)
			local endPoint = if wall then wall.Position else planned
			if (to - rushFrom).Magnitude < (endPoint - rushFrom).Magnitude then
				endPoint = rushFrom + (endPoint - rushFrom).Unit * math.max((to - rushFrom).Magnitude, 4)
			end
			local box = hit.box or move.box
			local width = if box then math.max(box.x, box.z) / 2 else 3
			victims = Hitboxes.sweep(fighter, rushFrom, endPoint, move.rush or 0, width, if box then box.y else 6, t)
		else
			local box = hit.box or move.box
			if not box then
				return
			end
			victims = Hitboxes.box(fighter, box, originFor(fighter, fighter.aim), t)
		end
		for _, victim in victims do
			CombatService.applyHit(fighter, victim, hit, move, anchor(fighter), false)
		end
	end)
end

local function spreadDirection(aim: Vector3, spreadDegrees: number, index: number, count: number): Vector3
	if count <= 1 or spreadDegrees <= 0 then
		return aim
	end
	local fraction = (index - 1) / (count - 1)
	local angle = math.rad(-spreadDegrees / 2 + spreadDegrees * fraction)
	return CFrame.Angles(0, angle, 0):VectorToWorldSpace(aim)
end

local function startMove(fighter: Fighter, move: Types.Move, aim: Vector3, requestId: number?)
	local valid, reason = Validate.move(move)
	if not valid then
		warn(`[Combat] refusing move {move.id}: {reason}`)
		return
	end
	local t = now()
	fighter.moveToken += 1
	local token = fighter.moveToken
	local flatAim = flat(aim)
	fighter.aim = flatAim
	fighter.dirty = true

	if move.armor and move.armor > 0 then
		moveArmor[fighter] = { value = move.armor, untilTime = t + move.duration }
	else
		moveArmor[fighter] = nil
	end
	if move.selfStatus then
		FighterState.addStatus(fighter.state, move.selfStatus, t)
	end
	moveFx(fighter, move.id, flatAim, requestId)
	stepIn(fighter, move, flatAim, t)

	local hooks = Behaviors.hooks(fighter.hero.id, move.id)
	if hooks and hooks.onStart then
		if hooks.onStart(ctx, fighter, move) == true then
			return -- the behavior module ran this move itself (traversal heroes, R050)
		end
	end

	local rushFrom: Vector3? = nil
	if move.rush and move.rush > 0 then
		-- R076: the sweep starts where the server trusts the fighter to be, not where the client claims.
		rushFrom = Fighter.trustedPosition(fighter, t)
		local firstHit = math.huge
		for _, hit in move.hits or NO_HITS do
			firstHit = math.min(firstHit, hit.at)
		end
		local travel = math.clamp(if firstHit < math.huge then firstHit else 0.25, 0.12, 0.6)
		push(fighter, flatAim * (move.rush / travel), travel)
	end
	for _, hit in move.hits or NO_HITS do
		scheduleHit(fighter, move, hit, token, rushFrom)
	end
	for _, spec in move.projectiles or NO_PROJECTILES do
		task.delay(spec.at, function()
			if fighter.moveToken ~= token or fighter.state.ko or fighter.model.Parent == nil then
				return
			end
			local count = spec.count or 1
			-- R080: from the trusted position, and never spawned on the far side of a wall.
			local base = anchor(fighter) + Vector3.new(0, 0.6, 0)
			local origin = base + flatAim * 2.5
			if Hitboxes.castMap(base, flatAim * 3) then
				origin = base
			end
			for index = 1, count do
				Projectiles.spawn(
					fighter,
					move,
					spec,
					origin,
					spreadDirection(flatAim, spec.spread or 0, index, count),
					now()
				)
			end
		end)
	end
end

-- ───────── behavior context ─────────

local function toV3(position: Vector3): Traverse.V3
	return Traverse.v(position.X, position.Y, position.Z)
end
local function fromV3(position: Traverse.V3): Vector3
	return Vector3.new(position.x, position.y, position.z)
end

ctx = {
	now = now,
	addStatus = function(fighter: Fighter, status: Types.Status)
		FighterState.addStatus(fighter.state, status, now())
		fighter.dirty = true
	end,
	lunge = push,
	glow = function(fighter: Fighter): Color3
		return HeroLook.paletteColor(fighter.hero, "glow")
	end,
	cast = function(origin: Traverse.V3, direction: Traverse.V3): (Traverse.V3?, Traverse.V3?)
		local result = Hitboxes.castMap(fromV3(origin), fromV3(direction))
		if not result then
			return nil, nil
		end
		return toV3(result.Position), toV3(result.Normal)
	end,
	toV3 = toV3,
	fromV3 = fromV3,
	fighters = function(): { Fighter }
		local list = {}
		for _, other in Registry.all() do
			if not other.state.ko and other.model.Parent ~= nil then
				table.insert(list, other)
			end
		end
		return list
	end,
	refund = function(fighter: Fighter, move: Types.Move)
		local slot, surge = MoveLookup.slotOf(fighter.hero, move.id)
		if slot then
			-- Clear, not start(..., 0): start only ever extends a cooldown, so that refund was a no-op.
			Cooldowns.clear(fighter.state.cooldowns, MoveLookup.cooldownKey(slot, surge))
		end
		fighter.state.busyUntil = now()
		fighter.state.currentMove = nil
		fighter.dirty = true
	end,
	notice = function(fighter: Fighter, text: string)
		local player = fighter.player
		if player then
			Net.Notice.Fire(player, { Text = text, Kind = 1 })
		end
	end,
	rushTo = function(fighter: Fighter, move: Types.Move, target: Vector3)
		-- R076: from the trusted position, and never farther than the move's rush (+ tolerance).
		local from = Fighter.trustedPosition(fighter, now())
		local delta = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
		local limit = (move.rush or 0) + Config.Hitbox.RushTolerance
		if delta.Magnitude > limit then
			delta = delta.Unit * limit
		end
		local firstHit = math.huge
		for _, hit in move.hits or NO_HITS do
			firstHit = math.min(firstHit, hit.at)
		end
		local travel = math.clamp(if firstHit < math.huge then firstHit else 0.3, 0.12, 0.6)
		if delta.Magnitude > 0.5 then
			push(fighter, delta / travel, travel)
		end
		local token = fighter.moveToken
		for _, hit in move.hits or NO_HITS do
			task.delay(hit.at, function()
				if fighter.moveToken ~= token or fighter.state.ko or fighter.model.Parent == nil then
					return
				end
				local box = hit.box or move.box
				local width = if box then math.max(box.x, box.z) / 2 else 3
				-- Sweep only the validated path (start → validated end), never where the client says it is.
				local height = if box then box.y else 6
				for _, victim in Hitboxes.sweep(fighter, from, from + delta, move.rush or 0, width, height, now()) do
					CombatService.applyHit(fighter, victim, hit, move, anchor(fighter), false)
				end
			end)
		end
	end,
	teleport = function(fighter: Fighter, position: Vector3, facing: Vector3)
		local look = flat(facing)
		-- R085: no speed allowance here. The guard is reset to the placed spot, so a blink needs none, and a
		-- 200 studs/s allowance was spendable on a client teleport right after it.
		fighter.root.AssemblyLinearVelocity = Vector3.zero
		fighter.model:PivotTo(CFrame.lookAt(position, position + look))
		CombatService.resetMovementGuard(fighter)
	end,
	at = anchor,
	hit = function(attacker: Fighter, victim: Fighter, hit: Types.Hit, move: Types.Move, source: Vector3)
		CombatService.applyHit(attacker, victim, hit, move, source, false)
	end,
	armFollowUp = function(fighter: Fighter, move: Types.Move, presses: number, window: number)
		local slot, surge = MoveLookup.slotOf(fighter.hero, move.id)
		if slot then
			FighterState.armFollowUp(
				fighter.state,
				MoveLookup.cooldownKey(slot, surge),
				move.id,
				math.clamp(presses, 1, 3),
				now() + math.clamp(window, 0, 10)
			)
		end
	end,
	moveFx = function(fighter: Fighter, move: Types.Move)
		moveFx(fighter, move.id, fighter.aim)
	end,
}

-- ───────── intents ─────────

local function intentFighter(player: Player): Fighter?
	local fighter = Registry.fromPlayer(player)
	if not fighter or fighter.state.ko then
		return nil
	end
	if not RateLimiter.take(fighter.actionBucket, now()) then
		return nil
	end
	return fighter
end

local function validAim(aim: Vector3): boolean
	return Validate.aim(aim.X, aim.Y, aim.Z)
end

function CombatService.requestMove(
	fighter: Fighter,
	slot: number,
	aim: Vector3,
	jumpHeld: boolean,
	requestId: number?
): boolean
	local t = now()
	local airborne = fighter.humanoid.FloorMaterial == Enum.Material.Air
		or FighterState.statusValue(fighter.state, "Hover", t) ~= nil
	-- R439: only the final-M1 branch consumes this ground classification.
	-- Hover is authoritative and keeps precedence; no client air/move hint is read.
	if Config.Feel.AirborneReconcile.Enabled and slot == 0 and fighter.state.chainIndex == #fighter.hero.m1.chain then
		local hover = FighterState.statusValue(fighter.state, "Hover", t) ~= nil
		if hover then
			airborne = true
		else
			local excluded: { Instance } = { fighter.model }
			for _, other in Registry.all() do
				table.insert(excluded, other.model)
			end
			local observed = Airborne.sample(
				workspace,
				fighter.model,
				fighter.humanoid,
				fighter.root,
				Fighter.trustedPosition(fighter, t),
				excluded,
				Config.Feel.AirborneReconcile
			)
			if observed ~= nil then
				airborne = observed
			end
		end
	end
	local move, _, step = FighterState.tryMove(fighter.state, fighter.hero, slot, t, jumpHeld, airborne)
	if not move then
		return false
	end
	if Config.OwnerAck.Enabled and not Validate.move(move) then
		return false
	end
	if step > 0 then
		-- An extra press of a follow-up move (chained blink, chip detonation). Aim is re-validated by the caller.
		fighter.aim = flat(aim)
		fighter.moveToken += 1
		fighter.dirty = true
		moveFx(fighter, move.id, fighter.aim, requestId)
		local hooks = Behaviors.hooks(fighter.hero.id, move.id)
		if hooks and hooks.onFollowUp then
			hooks.onFollowUp(ctx, fighter, move, step)
		end
		return true
	end
	if move.selfStatus == nil or move.selfStatus.kind ~= "Fade" then
		FighterState.clearStatus(fighter.state, "Fade") -- attacking ends Fade
	end
	startMove(fighter, move, aim, requestId)
	return true
end

function CombatService.setBlock(fighter: Fighter, down: boolean)
	if down then
		FighterState.startBlock(fighter.state, now())
	else
		FighterState.endBlock(fighter.state, now())
	end
	fighter.dirty = true
	syncGuard(fighter)
end

local DASH_STRIKE: Types.Move = {
	id = DASH_STRIKE_ID,
	name = "Dash Strike",
	kind = "Melee",
	hint = "",
	duration = Config.Dash.Duration,
	cooldown = 0,
	box = { x = 5, y = 6, z = 5, forward = 2.5 },
	hits = { { at = 0, damage = Config.Dash.FrontStrikeDamage, stun = Config.Dash.FrontStrikeStun } },
	glyph = "",
}

function CombatService.dash(fighter: Fighter, direction: number, aim: Vector3)
	local t = now()
	local predicted = fighter.player ~= nil and MovementFeel.predictsDash(direction, movementFeel.Dash)
	local distance, reason = FighterState.tryDash(fighter.state, direction, t)
	if not distance then
		-- Gap 2: the owner may already be moving (a predicted side / back dash the server refused). Its client puts
		-- it back; until then (ping + ServerForgive) out-of-bounds samples are not strikes, at most once per
		-- ForgiveEvery. Hit origins keep using Fighter.trustedPosition, which is not special-cased for this window.
		if predicted and reason ~= "bad_direction" and t - fighter.forgiveArmedAt >= movementFeel.Dash.ForgiveEvery then
			fighter.forgiveArmedAt = t
			fighter.forgiveUntil = t + MovementFeel.forgiveWindow(Fighter.ping(fighter), movementFeel.Dash)
		end
		return
	end
	interrupt(fighter)
	local forward = flat(aim)
	local world = flat(fromFeel(MovementFeel.dashVector(direction, toFeel(forward))))
	-- Gap 2: a predicted dash started on the client one trip before this request arrived, so its grant opens
	-- that much earlier (the guard's own grant lag, never more than MaxGrantLag).
	local lead = if predicted
		then math.max(0, math.min(Fighter.ping(fighter), Config.Movement.MaxGrantLag) - Config.Movement.GrantLagMargin)
		else nil
	push(fighter, world * (distance / Config.Dash.Duration), Config.Dash.Duration, lead)
	fighter.dirty = true
	moveFx(fighter, `Dash.{direction}`, world)
	if direction == 0 then
		fighter.aim = forward
		local token = fighter.moveToken
		task.delay(Config.Dash.Duration, function()
			if fighter.moveToken ~= token or fighter.state.ko or fighter.model.Parent == nil then
				return
			end
			local hit = (DASH_STRIKE.hits :: { Types.Hit })[1]
			for _, victim in Hitboxes.box(fighter, DASH_STRIKE.box :: Types.Box, originFor(fighter, forward), now()) do
				CombatService.applyHit(fighter, victim, hit, DASH_STRIKE, anchor(fighter), false)
			end
		end)
	end
end

function CombatService.breakFree(fighter: Fighter)
	local t = now()
	if not FighterState.tryBreakFree(fighter.state, t) then
		return
	end
	setRagdoll(fighter, false)
	knock(fighter, Vector3.zero, 0, 0)
	fighter.dirty = true
	moveFx(fighter, "BreakFree", Fighter.flatLook(fighter))
	for _, other in Registry.all() do
		if other ~= fighter and not other.state.ko then
			local offset = anchor(other) - anchor(fighter)
			if offset.Magnitude <= Config.Evasive.PushRadius then
				knock(other, flat(offset) * Config.Evasive.PushSpeed + Vector3.new(0, 12, 0), 0, 0)
			end
		end
	end
end

function CombatService.activateSurge(fighter: Fighter)
	if not FighterState.tryActivateSurge(fighter.state, now()) then
		return
	end
	interrupt(fighter)
	fighter.dirty = true
	Net.SurgeCinematic.FireAll({ Fighter = fighter.model, Hero = fighter.hero.id })
	local player = fighter.player
	if player then
		DataService.bumpStat(player, "SurgesUsed", 1)
	end
end

-- ───────── registry ─────────

function CombatService.register(fighter: Fighter)
	Ragdoll.prepare(fighter.model)
	fighter.humanoid.MaxHealth = Config.Fighter.MaxHealth
	fighter.humanoid.Health = Config.Fighter.MaxHealth
	-- R111: JumpPower mode explicitly (new places default to JumpHeight, where the stunned JumpPower = 0 in
	-- `step` would do nothing and the guard's RiseSpeed would not match). Every player and dummy goes through here.
	fighter.humanoid.UseJumpPower = true
	fighter.humanoid.JumpPower = Config.Movement.RiseSpeed
	Registry.add(fighter)
end

function CombatService.unregister(fighter: Fighter)
	ownerSequence[fighter] = nil
	ownerRequest[fighter] = nil
	Registry.remove(fighter)
	Projectiles.clearOwner(fighter)
	Behaviors.forget(fighter)
	moveArmor[fighter] = nil
	lastPacketKey[fighter] = nil
end

function CombatService.resetMovementGuard(fighter: Fighter)
	fighter.lastLegal = fighter.root.Position
	fighter.lastSampleAt = now()
	fighter.strikes = 0
	fighter.airborneFromY = fighter.root.Position.Y
	fighter.airborneAt = now()
	fighter.launched = false
end

-- R133: the sanctioned way to move a fighter from outside combat code (spawns, tests, Studio tools). A raw
-- PivotTo on a player's character looks exactly like a client teleport to the movement guard: hit origins stay
-- at the last legal spot and the character is put back there after a few samples.
function CombatService.placeFighter(fighter: Fighter, cframe: CFrame)
	fighter.root.AssemblyLinearVelocity = Vector3.zero
	fighter.model:PivotTo(cframe)
	CombatService.resetMovementGuard(fighter)
end

-- ───────── per-frame ─────────

local function walkSpeed(fighter: Fighter, t: number): number
	local phase = FighterState.phase(fighter.state, t)
	if phase == "KO" or phase == "Ragdolled" or phase == "SurgeCinematic" or phase == "Stunned" then
		return 0
	end
	local speed = fighter.hero.walkSpeed
	if phase == "Blocking" then
		speed *= Config.Block.WalkSpeedFactor
	elseif phase == "Attacking" then
		speed *= 0.55
	end
	if FighterState.statusValue(fighter.state, "Slow", t) then
		speed *= 0.6
	end
	return speed
end

local function guardMovement(fighter: Fighter, t: number)
	if not fighter.player or t - fighter.lastSampleAt < Config.Movement.SampleInterval then
		return
	end
	local position = fighter.root.Position
	if t < fighter.forgiveUntil then
		-- Gap 2: a refused predicted dash is on its way back. No strike, and lastLegal stays the spot before the
		-- press (an older grant must not adopt the refused dash's end and then yank the snapped-back body there).
		return
	end
	-- R096/R097: walking (at the server-set speed) in any direction, server grants only along their own paths,
	-- rising only by a jump or an upward grant (falling is never punished).
	if Fighter.sampleLegal(fighter, t) then
		fighter.lastLegal = position
		fighter.lastSampleAt = t
		fighter.strikes = 0
		fighter.forgiveUntil = -math.huge
	else
		fighter.strikes += 1
		if fighter.forgiveUntil > -math.huge then
			-- ...and it did not come back in time: put it back now.
			fighter.forgiveUntil = -math.huge
			fighter.strikes = Config.Movement.MaxStrikes
		end
		if fighter.strikes >= Config.Movement.MaxStrikes then
			-- Kid-friendly: no kick, just put them back where they legally were.
			fighter.root.CFrame = CFrame.new(fighter.lastLegal) * fighter.root.CFrame.Rotation
			fighter.root.AssemblyLinearVelocity = Vector3.zero
			fighter.lastSampleAt = t
			fighter.strikes = 0
		end
	end
end

local function syncState(fighter: Fighter, t: number)
	local player = fighter.player
	if not player or t - fighter.lastSyncAt < 1 / Config.Net.StateRate then
		return
	end
	local s = fighter.state
	local cooldowns: { [string]: number } = {}
	local cooldownKey = ""
	for key, readyAt in s.cooldowns do
		local left = readyAt - t
		if left > 0 then
			cooldowns[key] = left
			cooldownKey ..= key
		end
	end
	local statuses = {}
	for kind, status in s.statuses do
		if t < status.untilTime then
			table.insert(statuses, kind)
		end
	end
	table.sort(statuses)
	local phase = FighterState.phase(s, t)
	local key = string.format(
		"%s|%d|%d|%d|%d|%s|%s|%s|%s|%d",
		fighter.hero.id,
		math.ceil(s.hp),
		math.floor(s.guard),
		math.floor(s.evasive),
		math.floor(s.surge),
		tostring(s.surgeActive),
		phase,
		cooldownKey,
		table.concat(statuses, ","),
		s.stun.hits
	)
	if key == lastPacketKey[fighter] and not fighter.dirty and t - fighter.lastSyncAt < 1 then
		return
	end
	lastPacketKey[fighter] = key
	fighter.dirty = false
	fighter.lastSyncAt = t
	Net.FighterState.Fire(player, {
		Hero = fighter.hero.id,
		Hp = s.hp,
		Guard = s.guard,
		Evasive = s.evasive,
		Surge = s.surge,
		SurgeActive = s.surgeActive,
		SurgeLeft = if s.surgeActive then math.max(0, s.surgeEndsAt - t) else 0,
		Phase = PHASE_CODE[phase] or 0,
		Combo = math.clamp(s.stun.hits, 0, 255),
		Cooldowns = cooldowns,
		Statuses = statuses,
	})
end

local function step(dt: number)
	local t = now()
	for _, fighter in Registry.all() do
		if fighter.model.Parent == nil or fighter.humanoid.Parent == nil then
			CombatService.unregister(fighter)
			continue
		end
		-- R097: player victims rewind through their TRUSTED positions (a client teleporting away can't dodge).
		History.push(
			fighter.history,
			t,
			if fighter.player then Fighter.trustedPosition(fighter, t) else fighter.root.Position
		)
		if fighter.state.ko then
			syncGuard(fighter)
			continue
		end
		local wasHeld = math.max(fighter.state.stunUntil, fighter.state.ragdollUntil) > t
		FighterState.tick(fighter.state, t, dt)
		if fighter.ragdolled and t >= fighter.state.ragdollUntil then
			setRagdoll(fighter, false)
			if wasHeld then
				knock(fighter, Vector3.zero, 0, 0) -- forced Break Free / early recovery: stand up now
			end
		end
		local speed = walkSpeed(fighter, t)
		fighter.humanoid.WalkSpeed = speed
		Fighter.noteWalkSpeed(fighter, speed, t)
		fighter.humanoid.UseJumpPower = true
		fighter.humanoid.JumpPower = if fighter.humanoid.WalkSpeed > 0 then Config.Movement.RiseSpeed else 0
		fighter.humanoid.Health = math.max(fighter.state.hp, 0.5)
		if fighter.root.Position.Y < Config.Map.KillHeight then
			handleKo(fighter, lastAttacker(fighter))
			continue
		end
		guardMovement(fighter, t)
		syncGuard(fighter)
		syncState(fighter, t)
	end
	Projectiles.step(dt, t)
end

-- ───────── wiring ─────────

function CombatService.start()
	Projectiles.setHooks({
		onHit = function(projectile, victim)
			local spec = projectile.spec
			local hit: Types.Hit = {
				at = 0,
				damage = spec.damage,
				stun = spec.stun,
				knockback = spec.knockback,
				lift = spec.lift,
				ragdoll = spec.ragdoll,
				guardDamage = spec.guardDamage,
				onHit = spec.onHit,
			}
			CombatService.applyHit(projectile.owner, victim, hit, projectile.move, projectile.position, true)
		end,
		spawned = function(projectile)
			Net.ProjectileSpawn.FireAll({
				Id = projectile.id,
				Move = projectile.move.id,
				Origin = projectile.position,
				Velocity = projectile.velocity,
				Radius = projectile.spec.radius,
				Color = rgbVector(projectile.owner.hero.palette.glow),
				ServerTime = workspace:GetServerTimeNow(),
				Owner = ownerUserId(projectile.owner),
			})
		end,
		redirected = function(projectile)
			Net.ProjectileRedirect.FireAll({
				Id = projectile.id,
				Origin = projectile.position,
				Velocity = projectile.velocity,
				ServerTime = workspace:GetServerTimeNow(),
				Owner = ownerUserId(projectile.owner),
			})
		end,
		ended = function(projectile)
			Net.ProjectileEnd.FireAll({ Id = projectile.id, Position = projectile.position })
			local owner = projectile.owner
			local hooks = Behaviors.hooks(owner.hero.id, projectile.move.id)
			if hooks and hooks.onProjectileEnd and not owner.state.ko then
				hooks.onProjectileEnd(ctx, owner, projectile.move, projectile.position, projectile.hits > 0)
			end
		end,
	})

	Net.UseMove.On(function(player, data)
		DecoderProbe.handler()
		local fighter = intentFighter(player)
		if Config.OwnerAck.Enabled then
			-- intentFighter already consumed the action limiter. Floods get no reply.
			if
				not fighter
				or data.Rig ~= fighter.model
				or data.RequestId == 0
				or data.RequestId <= (ownerRequest[fighter] or 0)
			then
				return
			end
			ownerRequest[fighter] = data.RequestId
			local ok = validAim(data.Aim)
				and CombatService.requestMove(fighter, data.Slot, data.Aim.Unit, data.Jump == true, data.RequestId)
			if not ok then
				ownerResult(fighter, data.RequestId, false, "", fighter.aim)
			end
		elseif fighter and validAim(data.Aim) then
			CombatService.requestMove(fighter, data.Slot, data.Aim.Unit, data.Jump == true)
		end
	end)
	Net.SetBlock.On(function(player, data)
		local fighter = intentFighter(player)
		if fighter then
			CombatService.setBlock(fighter, data.Down == true)
		elseif not data.Down then
			-- Releasing block must never be rate limited away.
			local owned = Registry.fromPlayer(player)
			if owned then
				FighterState.endBlock(owned.state, now())
				syncGuard(owned)
			end
		end
	end)
	Net.Dash.On(function(player, data)
		local fighter = intentFighter(player)
		if fighter and validAim(data.Aim) then
			CombatService.dash(fighter, data.Direction, data.Aim.Unit)
		end
	end)
	Net.BreakFree.On(function(player)
		local fighter = intentFighter(player)
		if fighter then
			CombatService.breakFree(fighter)
		end
	end)
	Net.ActivateSurge.On(function(player)
		local fighter = intentFighter(player)
		if fighter then
			CombatService.activateSurge(fighter)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastPaid[player] = nil
		local fighter = Registry.fromPlayer(player)
		if fighter then
			CombatService.unregister(fighter)
		end
		for _, other in Registry.all() do
			other.contributions[player] = nil
		end
	end)
	RunService.Heartbeat:Connect(step)
end

return CombatService
