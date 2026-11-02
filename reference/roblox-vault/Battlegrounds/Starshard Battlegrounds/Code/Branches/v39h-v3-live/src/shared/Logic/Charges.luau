--!strict
-- Hexcharge's chips, as server-only state (R050). A chip either sticks to a fighter or is planted where it
-- landed. Pressing the chip skill again while any are live detonates them all at once. Pure for Lune.
local Charges = {}

export type Charge = { victim: string?, x: number, y: number, z: number, at: number }
export type Owner = { list: { Charge } }

Charges.MAX = 5 -- live chips per owner; the oldest is dropped
Charges.LIFETIME = 6 -- seconds before a chip fizzles
Charges.ARM_DELAY = 0.25 -- a chip can't be detonated the instant it lands (no 0-frame burst)

function Charges.new(): Owner
	return { list = {} }
end

local function prune(owner: Owner, now: number)
	for index = #owner.list, 1, -1 do
		if now - owner.list[index].at > Charges.LIFETIME then
			table.remove(owner.list, index)
		end
	end
end

-- `victim` is a stable key for a stuck chip (nil = planted at x, y, z).
function Charges.add(owner: Owner, victim: string?, x: number, y: number, z: number, now: number)
	if x ~= x or y ~= y or z ~= z then
		return
	end
	prune(owner, now)
	table.insert(owner.list, { victim = victim, x = x, y = y, z = z, at = now })
	while #owner.list > Charges.MAX do
		table.remove(owner.list, 1)
	end
end

function Charges.live(owner: Owner, now: number): number
	prune(owner, now)
	return #owner.list
end

-- Drops every chip stuck to `victim` (that fighter record is gone: KO cleanup, respawn, leaving). Returns how
-- many were dropped.
function Charges.dropVictim(owner: Owner, victim: string): number
	local kept: { Charge } = {}
	for _, charge in owner.list do
		if charge.victim ~= victim then
			table.insert(kept, charge)
		end
	end
	local dropped = #owner.list - #kept
	owner.list = kept
	return dropped
end

-- Removes and returns every armed chip (chips younger than ARM_DELAY stay for next time).
function Charges.detonate(owner: Owner, now: number): { Charge }
	prune(owner, now)
	local fired: { Charge } = {}
	local kept: { Charge } = {}
	for _, charge in owner.list do
		if now - charge.at >= Charges.ARM_DELAY then
			table.insert(fired, charge)
		else
			table.insert(kept, charge)
		end
	end
	owner.list = kept
	return fired
end

-- Each fighter takes one detonation hit per press, however many chips were on or near them.
function Charges.victimsOnce(hitsPerCharge: { { string } }): { string }
	local seen: { [string]: boolean } = {}
	local out: { string } = {}
	for _, list in hitsPerCharge do
		for _, id in list do
			if not seen[id] then
				seen[id] = true
				table.insert(out, id)
			end
		end
	end
	return out
end

return table.freeze(Charges)
