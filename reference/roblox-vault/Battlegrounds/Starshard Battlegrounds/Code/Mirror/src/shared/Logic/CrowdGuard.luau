--!strict
-- Anti-teaming: when two or more different attackers hit the same victim within the window, everyone
-- except the attacker who started the fight deals less damage and stun (Design Doc §3).
local Config = require("../Config")

export type Entry = { first: number, last: number }
export type Log = { [any]: Entry }

local CrowdGuard = {}

function CrowdGuard.new(): Log
	return {}
end

local function prune(log: Log, now: number)
	for attacker, entry in log do
		if now - entry.last > Config.CrowdGuard.Window then
			log[attacker] = nil
		end
	end
end

-- Records a hit from `attacker` and returns true if Crowd Guard reduces it.
function CrowdGuard.record(log: Log, attacker: any, now: number): boolean
	prune(log, now)
	local entry = log[attacker]
	if entry then
		entry.last = now
	else
		log[attacker] = { first = now, last = now }
	end
	local count = 0
	local primary, primaryFirst = nil, math.huge
	for other, otherEntry in log do
		count += 1
		if otherEntry.first < primaryFirst then
			primary, primaryFirst = other, otherEntry.first
		end
	end
	return count >= 2 and primary ~= attacker
end

-- Attackers seen in the window (used for reward splits and the HUD "ganged up" hint).
function CrowdGuard.attackers(log: Log, now: number): number
	prune(log, now)
	local count = 0
	for _ in log do
		count += 1
	end
	return count
end

return table.freeze(CrowdGuard)
