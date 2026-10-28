--!strict
-- Which move a button press means right now, and which cooldown it uses. Slot 0 is M1; 1..4 are skills
-- (the Surge set replaces them while Surge is active, with separate cooldowns).
local Types = require("../Data/Types")

export type Context = {
	surge: boolean,
	chainIndex: number, -- next M1 in the chain (1-based)
	jumpHeld: boolean,
	airborne: boolean,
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
	return list[slot], false
end

-- Every move a hero can use (for validation and tests).
-- The skill slot (1-4) and Surge flag of a skill move, for its cooldown key; nil for M1s.
function MoveLookup.slotOf(hero: Types.Hero, moveId: string): (number?, boolean)
	for slot, move in hero.skills do
		if move.id == moveId then
			return slot, false
		end
	end
	for slot, move in hero.surge.skills do
		if move.id == moveId then
			return slot, true
		end
	end
	return nil, false
end

function MoveLookup.all(hero: Types.Hero): { Types.Move }
	local moves: { Types.Move } = {}
	for _, move in hero.m1.chain do
		table.insert(moves, move)
	end
	table.insert(moves, hero.m1.launcher)
	table.insert(moves, hero.m1.slam)
	for _, move in hero.skills do
		table.insert(moves, move)
	end
	for _, move in hero.surge.skills do
		table.insert(moves, move)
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
