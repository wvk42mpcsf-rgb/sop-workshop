--!strict
-- Which move a button press means right now, and which cooldown it uses. Slot 0 is M1; 1..4 are skills
-- (the Surge set replaces them while Surge is active, with separate cooldowns).
-- Move variants (Lead Dev's playtest 2026-10-25, "you can't change it up"; TSB has aerial and close / ranged variants):
-- a skill may carry `air` (used while airborne or hovering) and / or `close` (used when another fighter is within
-- Config.Variants.CloseRange at the press). Air wins over close. A variant shares its slot's cooldown key.
local Types = require("../Data/Types")

export type Context = {
	surge: boolean,
	chainIndex: number, -- next M1 in the chain (1-based)
	jumpHeld: boolean,
	airborne: boolean,
	close: boolean?, -- someone within Config.Variants.CloseRange (server-decided; nil = no)
}

local NO_HITS: { Types.Hit } = {}
local NO_PROJECTILES: { Types.Projectile } = {}

local MoveLookup = {}

MoveLookup.M1_FINISHER_KEY = "M1"

function MoveLookup.cooldownKey(slot: number, surge: boolean): string
	if slot == 0 then
		return MoveLookup.M1_FINISHER_KEY
	end
	return if surge then `U{slot}` else `S{slot}`
end

-- The variant of `move` for this context (the move itself when it has none that applies).
function MoveLookup.variant(move: Types.Move, context: Context): Types.Move
	if context.airborne and move.air then
		return move.air
	end
	if context.close and move.close then
		return move.close
	end
	return move
end

-- Returns the move and whether it ends the M1 chain (finisher, launcher or slam).
function MoveLookup.resolve(hero: Types.Hero, slot: number, context: Context): (Types.Move?, boolean)
	if slot == 0 then
		local chain = hero.m1.chain
		local index = math.clamp(context.chainIndex, 1, #chain)
		if index == #chain then
			if context.airborne then
				return hero.m1.slam, true
			elseif context.jumpHeld then
				return hero.m1.launcher, true
			end
			return chain[index], true
		end
		return chain[index], false
	end
	if slot < 1 or slot > 4 then
		return nil, false
	end
	local list: { Types.Move } = if context.surge then hero.surge.skills else hero.skills
	local move = list[slot]
	return if move then MoveLookup.variant(move, context) else nil, false
end

-- `move` or one of its variants has this id.
local function owns(move: Types.Move, moveId: string): boolean
	return move.id == moveId
		or (move.air ~= nil and move.air.id == moveId)
		or (move.close ~= nil and move.close.id == moveId)
end

-- The skill slot (1-4) and Surge flag of a skill move (or one of its variants), for its cooldown key; nil for M1s.
function MoveLookup.slotOf(hero: Types.Hero, moveId: string): (number?, boolean)
	for slot, move in hero.skills do
		if owns(move, moveId) then
			return slot, false
		end
	end
	for slot, move in hero.surge.skills do
		if owns(move, moveId) then
			return slot, true
		end
	end
	return nil, false
end

-- Every move a hero can use, variants included (for validation and tests).
function MoveLookup.all(hero: Types.Hero): { Types.Move }
	local moves: { Types.Move } = {}
	for _, move in hero.m1.chain do
		table.insert(moves, move)
	end
	table.insert(moves, hero.m1.launcher)
	table.insert(moves, hero.m1.slam)
	for _, list in { hero.skills, hero.surge.skills } do
		for _, move in list do
			table.insert(moves, move)
			if move.air then
				table.insert(moves, move.air)
			end
			if move.close then
				table.insert(moves, move.close)
			end
		end
	end
	return moves
end

-- First moment a move can deal damage (hit or projectile launch).
function MoveLookup.firstImpact(move: Types.Move): number?
	local first: number? = nil
	for _, hit in move.hits or NO_HITS do
		first = if first then math.min(first, hit.at) else hit.at
	end
	for _, projectile in move.projectiles or NO_PROJECTILES do
		first = if first then math.min(first, projectile.at) else projectile.at
	end
	return first
end

return table.freeze(MoveLookup)
