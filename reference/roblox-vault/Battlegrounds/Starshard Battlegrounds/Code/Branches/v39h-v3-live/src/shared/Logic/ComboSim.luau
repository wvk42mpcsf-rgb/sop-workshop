--!strict
-- Worst-case true-combo search. Starting from one landed hit, it tries every sequence of M1s, skills and
-- the forward dash strike that lands while the victim is still stunned (so they could not block, dash or
-- act), respecting cooldowns, M1 chain timing, stun decay, the 2.4 s automatic Break Free, reach and
-- knockback distance. It assumes the victim never uses Break Free and that vertical launches stay in reach,
-- so the result is an upper bound. Surge skills share a short lockout and "ender" hits stop the combo,
-- exactly as Server/Combat does. tests/ComboCap.spec.luau asserts it stays under Config.ComboCap.
local Config = require("../Config")
local Hitbox = require("./Hitbox")
local Types = require("../Data/Types")

local KNOCKBACK_TRAVEL = 0.3 -- seconds of slide per unit of launch speed before friction stops the victim
local START_GAP = 3
local MAX_DEPTH = 12

export type Result = {
	damage: number,
	sequence: { string },
}

type State = {
	t: number, -- attacker can act from here
	comboStart: number,
	stunUntil: number,
	scale: number,
	damage: number,
	gap: number,
	ready: { [string]: number },
	chainIndex: number,
	lastM1End: number,
	opened: boolean,
	ended: boolean, -- a combo-ender hit landed: the victim is protected until they stand up
}

type Action = {
	label: string,
	move: Types.Move,
	key: string?, -- cooldown key
	cooldown: number,
	damageScale: number,
	chainStep: number?, -- M1 actions: the chain index this uses
	endsChain: boolean,
}

local NO_HITS: { Types.Hit } = {}
local NO_PROJECTILES: { Types.Projectile } = {}

local ComboSim = {}

local function copy(state: State): State
	local ready = table.clone(state.ready)
	local clone = table.clone(state)
	clone.ready = ready
	return clone
end

local function dashMove(): Types.Move
	return {
		id = "Dash.Forward",
		name = "Forward Dash Strike",
		kind = "Rush",
		hint = "",
		duration = Config.Dash.Duration + 0.15,
		cooldown = Config.Dash.FrontBackCooldown,
		rush = Config.Dash.FrontDistance,
		box = { x = 5, y = 6, z = 5, forward = 2.5 },
		hits = {
			{ at = Config.Dash.Duration, damage = Config.Dash.FrontStrikeDamage, stun = Config.Dash.FrontStrikeStun },
		},
		glyph = "",
	}
end

local function actions(hero: Types.Hero, surge: boolean, state: State, start: number): { Action }
	local list: { Action } = {}
	local m1Scale = if surge then hero.surge.m1Multiplier else 1
	-- M1 chain (resets after idle)
	local index = if start - state.lastM1End > Config.M1.ChainResetTime then 1 else state.chainIndex
	local chain = hero.m1.chain
	if index < #chain then
		table.insert(list, {
			label = `M1#{index}`,
			move = chain[index],
			cooldown = 0,
			damageScale = m1Scale,
			chainStep = index,
			endsChain = false,
		})
	else
		for _, finisher in { chain[#chain], hero.m1.launcher, hero.m1.slam } do
			table.insert(list, {
				label = finisher.name,
				move = finisher,
				key = "M1",
				cooldown = finisher.cooldown,
				damageScale = m1Scale,
				chainStep = index,
				endsChain = true,
			})
		end
	end
	local skills: { Types.Move } = if surge then hero.surge.skills else hero.skills
	for slot, move in skills do
		table.insert(list, {
			label = move.name,
			move = move,
			key = (if surge then "U" else "S") .. slot,
			cooldown = move.cooldown,
			damageScale = 1,
			endsChain = false,
		})
		-- Follow-up steps (R050: chained blinks, chip detonation). Upper bound: every step is treated as
		-- available on its own, once per cooldown, and never shares the Surge lockout (as on the server).
		local followUp = move.followUp
		if followUp and followUp.hits then
			for hitIndex, hit in followUp.hits do
				table.insert(list, {
					label = `{move.name} +{hitIndex}`,
					move = {
						id = `{move.id}.Follow{hitIndex}`,
						name = `{move.name} +{hitIndex}`,
						kind = "Melee",
						hint = "",
						duration = followUp.duration,
						cooldown = move.cooldown,
						hits = { hit },
						glyph = "",
					},
					key = `F{if surge then "U" else "S"}{slot}.{hitIndex}`,
					cooldown = move.cooldown,
					damageScale = 1,
					endsChain = false,
				})
			end
		end
	end
	table.insert(list, {
		label = "Dash Strike",
		move = dashMove(),
		key = "DashFrontBack",
		cooldown = Config.Dash.FrontBackCooldown,
		damageScale = 1,
		endsChain = false,
	})
	return list
end

type Impact = {
	at: number,
	damage: number,
	stun: number,
	push: number, -- gap change (positive = farther)
	pull: boolean,
	ender: boolean,
}

-- The hits this action would deal if everything connects, in time order, relative to the move start.
local function impacts(action: Action, gap: number, walk: number): ({ Impact }, number)
	local move = action.move
	local list: { Impact } = {}
	-- Walking to get in range happens before the move starts.
	for _, hit in move.hits or NO_HITS do
		local box = hit.box or move.box
		if box then
			table.insert(list, {
				at = hit.at,
				damage = hit.damage * action.damageScale,
				stun = math.max(hit.stun, hit.ragdoll or 0),
				push = (hit.knockback or 0) * KNOCKBACK_TRAVEL,
				pull = (hit.pull or 0) > 0,
				ender = hit.ender == true,
			})
		end
	end
	for _, projectile in move.projectiles or NO_PROJECTILES do
		local count = projectile.count or 1
		local landing = if (projectile.spread or 0) <= 30 then count else 1
		local travel = math.max(0, gap) / projectile.speed
		for _ = 1, landing do
			table.insert(list, {
				at = projectile.at + travel,
				damage = projectile.damage,
				stun = math.max(projectile.stun, projectile.ragdoll or 0),
				push = (projectile.knockback or 0) * KNOCKBACK_TRAVEL,
				pull = false,
				ender = false,
			})
		end
	end
	table.sort(list, function(a, b)
		return a.at < b.at
	end)
	return list, walk
end

local function reachOf(move: Types.Move): number
	local box = move.box
	local reach = 0
	if box then
		reach = Hitbox.reach(box)
	end
	for _, hit in move.hits or NO_HITS do
		if hit.box then
			reach = math.max(reach, Hitbox.reach(hit.box))
		end
	end
	if move.projectiles then
		local longest = 0
		for _, projectile in move.projectiles do
			longest = math.max(longest, projectile.range)
		end
		reach = math.max(reach, longest)
	end
	return reach + (move.rush or 0) + Config.Hitbox.TargetRadius
end

-- Try one action from `state`. Returns the new state, or nil if no hit landed as a true combo.
local function step(hero: Types.Hero, state: State, action: Action): State?
	if state.ended then
		return nil
	end
	local readyAt = if action.key then state.ready[action.key] or 0 else 0
	local surgeSkill = action.key ~= nil and string.sub(action.key, 1, 1) == "U"
	if surgeSkill then
		readyAt = math.max(readyAt, state.ready.SurgeShared or 0)
	end
	local start = math.max(state.t, readyAt)
	local reach = reachOf(action.move)
	local walk = if state.gap > reach then (state.gap - reach) / hero.walkSpeed else 0
	start += walk
	local list = impacts(action, state.gap, walk)
	if #list == 0 then
		return nil
	end
	local nextState = copy(state)
	local landedAny = false
	for _, impact in list do
		local landAt = start + impact.at
		if nextState.opened then
			if landAt > nextState.stunUntil or landAt - nextState.comboStart > Config.Stun.AutoBreakFree then
				break
			end
		else
			nextState.opened = true
			nextState.comboStart = landAt
			nextState.stunUntil = landAt
		end
		landedAny = true
		nextState.damage += impact.damage
		if impact.stun > 0 then
			local effective = impact.stun * nextState.scale
			nextState.scale *= Config.Stun.DecayPerHit
			nextState.stunUntil = math.min(
				math.max(nextState.stunUntil, landAt + effective),
				nextState.comboStart + Config.Stun.AutoBreakFree
			)
		end
		nextState.gap = if impact.pull then START_GAP else math.max(START_GAP, nextState.gap + impact.push)
		if impact.ender then
			nextState.ended = true
			break
		end
	end
	if not landedAny then
		return nil
	end
	nextState.t = start + action.move.duration
	if action.key then
		nextState.ready[action.key] = start + action.cooldown
	end
	if surgeSkill then
		nextState.ready.SurgeShared = start + Config.Surge.SharedLockout
	end
	if action.chainStep then
		nextState.chainIndex = if action.endsChain then 1 else action.chainStep + 1
		nextState.lastM1End = nextState.t
	end
	return nextState
end

local function search(hero: Types.Hero, surge: boolean, state: State, depth: number, path: { string }, best: Result)
	if state.damage > best.damage then
		best.damage = state.damage
		best.sequence = table.clone(path)
	end
	if depth >= MAX_DEPTH then
		return
	end
	for _, action in actions(hero, surge, state, state.t) do
		local nextState = step(hero, state, action)
		if nextState then
			table.insert(path, action.label)
			search(hero, surge, nextState, depth + 1, path, best)
			table.remove(path)
		end
	end
end

-- Highest guaranteed damage from any opener.
function ComboSim.worst(hero: Types.Hero, surge: boolean): Result
	local best: Result = { damage = 0, sequence = {} }
	local initial: State = {
		t = 0,
		comboStart = 0,
		stunUntil = -math.huge,
		scale = 1,
		damage = 0,
		gap = START_GAP,
		ready = {},
		chainIndex = 1,
		lastM1End = -math.huge,
		opened = false,
		ended = false,
	}
	search(hero, surge, initial, 0, {}, best)
	return best
end

return table.freeze(ComboSim)
