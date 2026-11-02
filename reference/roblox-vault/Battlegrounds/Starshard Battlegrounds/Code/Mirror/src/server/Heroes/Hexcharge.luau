--!strict
-- Hexcharge behavior (R050). Chip state lives only on the server (Shared/Logic/Charges):
--   Sticky Chip / Cluster Charge: a chip that hits a fighter sticks to them. One that ends without a hit (after
--     bouncing off walls up to twice, see Projectiles.wallBounces) is planted where it stopped. Either way the
--     skill is armed for a follow-up press for the chips' lifetime.
--   Follow-up press: every armed chip detonates at once. Each fighter near any chip takes ONE detonation hit
--     (the data's followUp.hits[1]), which counts toward the combo cap like any other hit.
--   Spark Feint: plants a chip at your feet as you fade.
--   R067: when a fighter record goes away (KO cleanup, respawn, leaving) `forget` drops its chips and keys, so
--     a stuck chip never follows or hits a respawned player and nothing waits on garbage collection.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Api = require(script.Parent.Api)
local Registry = require(script.Parent.Parent.Combat.Registry)
local Charges = require(ReplicatedStorage.Shared.Logic.Charges)
local ServerFx = require(script.Parent.Parent.Combat.ServerFx)
local Types = require(ReplicatedStorage.Shared.Data.Types)

type Fighter = Api.Fighter

local BLAST_RADIUS = 7

local owners: { [Fighter]: Charges.Owner } = setmetatable({}, { __mode = "k" }) :: any
local keys: { [Fighter]: string } = setmetatable({}, { __mode = "k" }) :: any
local byKey: { [string]: Fighter } = setmetatable({}, { __mode = "v" }) :: any
local visuals: { [Fighter]: { BasePart } } = setmetatable({}, { __mode = "k" }) :: any
local nextKey = 0

local function ownerOf(fighter: Fighter): Charges.Owner
	local owner = owners[fighter]
	if not owner then
		owner = Charges.new()
		owners[fighter] = owner
	end
	return owner
end

local function keyOf(fighter: Fighter): string
	local existing = keys[fighter]
	if existing then
		return existing
	end
	nextKey += 1
	local key: string = tostring(nextKey)
	keys[fighter] = key
	byKey[key] = fighter
	return key
end

local function remember(fighter: Fighter, part: BasePart)
	local list = visuals[fighter] or {}
	table.insert(list, part)
	visuals[fighter] = list
end

local function plant(ctx: Api.Ctx, owner: Fighter, move: Types.Move, position: Vector3, victim: Fighter?)
	local now = ctx.now()
	if victim then
		Charges.add(ownerOf(owner), keyOf(victim), position.X, position.Y, position.Z, now)
		remember(owner, ServerFx.stuckChip(victim.root, ctx.glow(owner), Charges.LIFETIME, keyOf(owner)))
	else
		Charges.add(ownerOf(owner), nil, position.X, position.Y, position.Z, now)
		remember(owner, ServerFx.plantedChip(position, ctx.glow(owner), Charges.LIFETIME))
	end
	if move.followUp then
		ctx.armFollowUp(owner, move, 1, Charges.LIFETIME)
	end
end

local function detonate(ctx: Api.Ctx, fighter: Fighter, move: Types.Move)
	local followUp = move.followUp
	local hit = followUp and followUp.hits and followUp.hits[1]
	if not hit then
		return
	end
	local fired = Charges.detonate(ownerOf(fighter), ctx.now())
	local parts = visuals[fighter]
	if parts then
		for _, part in parts do
			part:Destroy()
		end
	end
	visuals[fighter] = nil
	local struck: { [Fighter]: Vector3 } = {}
	local seen: { [Fighter]: boolean } = {}
	for _, charge in fired do
		local center = Vector3.new(charge.x, charge.y, charge.z)
		local stuckTo = if charge.victim then byKey[charge.victim] else nil
		if charge.victim and not stuckTo then
			continue -- R067: stuck to a fighter that is gone. Never fall back to the old spot (it hit respawns).
		end
		if stuckTo then
			if stuckTo.state.ko or stuckTo.model.Parent == nil then
				continue
			end
			center = ctx.at(stuckTo)
		end
		for _, other in ctx.fighters() do
			if other ~= fighter and not seen[other] then
				if (ctx.at(other) - center).Magnitude <= BLAST_RADIUS then
					seen[other] = true
					struck[other] = center
				end
			end
		end
	end
	for victim, center in struck do
		ctx.hit(fighter, victim, hit, move, center) -- once per fighter per press
	end
	-- Chips that landed too recently to arm (Charges.ARM_DELAY) stay live: keep the next press available.
	if Charges.live(ownerOf(fighter), ctx.now()) > 0 then
		ctx.armFollowUp(fighter, move, 1, Charges.LIFETIME)
	end
end

local chipHooks: Api.MoveHooks = {
	onHit = function(ctx, attacker, victim, move)
		plant(ctx, attacker, move, ctx.at(victim), victim)
	end,
	onProjectileEnd = function(ctx, owner, move, position, hitAny)
		if not hitAny then
			plant(ctx, owner, move, position, nil)
		end
	end,
	onFollowUp = function(ctx, fighter, move)
		detonate(ctx, fighter, move)
	end,
}

-- R067: a fighter record is gone for good (CombatService.unregister: KO cleanup, respawn, hero swap, leaving).
-- As an owner, their chips and visuals go with them; as a victim, every chip stuck to them is dropped. Before
-- this, the weak tables kept the old records until Roblox's GC ran, and once it did, a chip stuck to a KO'd
-- fighter fell back to its saved spot and could hit whoever stood there (their own respawn included).
local function forget(fighter: Fighter)
	local parts = visuals[fighter]
	if parts then
		for _, part in parts do
			part:Destroy()
		end
	end
	visuals[fighter] = nil
	owners[fighter] = nil
	local key = keys[fighter]
	if key then
		for _, owner in owners do
			Charges.dropVictim(owner, key)
		end
		byKey[key] = nil
		keys[fighter] = nil
	end
end

-- For the runtime leak checks (tests/runtime/respawn.scenario.luau): every fighter this module still holds
-- state for, and how many live chips are stuck to a fighter that is no longer registered.
local function debugState(): { fighters: { Fighter }, orphanCharges: number }
	local registered: { [Fighter]: boolean } = {}
	for _, fighter in Registry.all() do
		registered[fighter] = true
	end
	local seen: { [Fighter]: boolean } = {}
	local fighters: { Fighter } = {}
	local function note(fighter: Fighter)
		if not seen[fighter] then
			seen[fighter] = true
			table.insert(fighters, fighter)
		end
	end
	for fighter in owners do
		note(fighter)
	end
	for fighter in keys do
		note(fighter)
	end
	for fighter in visuals do
		note(fighter)
	end
	for _, fighter in byKey do
		note(fighter)
	end
	local orphans = 0
	for _, owner in owners do
		for _, charge in owner.list do
			local stuckTo = if charge.victim then byKey[charge.victim] else nil
			if charge.victim and not (stuckTo and registered[stuckTo]) then
				orphans += 1
			end
		end
	end
	return { fighters = fighters, orphanCharges = orphans }
end

local behavior: Api.Behavior = {
	moves = {
		["Hexcharge.StickyChip"] = chipHooks,
		["Hexcharge.SurgeSticky"] = chipHooks,
		["Hexcharge.FuseFeint"] = {
			onStart = function(ctx, fighter)
				-- The dropped chip arms Sticky Chip's detonation too.
				local feet = ctx.at(fighter) - Vector3.new(0, 2.6, 0)
				local hero = fighter.hero
				plant(ctx, fighter, hero.skills[1], feet, nil)
				return false
			end,
		},
	},
	forget = forget,
	debugState = debugState,
}

return behavior
