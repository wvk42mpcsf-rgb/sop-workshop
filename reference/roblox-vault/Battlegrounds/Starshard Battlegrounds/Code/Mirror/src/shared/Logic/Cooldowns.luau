--!strict
-- Ready-times keyed by cooldown name ("M1", "S1".."S4", "U1".."U4", "DashSide", "DashFrontBack", ...).
export type Cooldowns = { [string]: number }

local Cooldowns = {}

function Cooldowns.new(): Cooldowns
	return {}
end

function Cooldowns.ready(cooldowns: Cooldowns, key: string, now: number): boolean
	return now >= (cooldowns[key] or -math.huge)
end

function Cooldowns.start(cooldowns: Cooldowns, key: string, now: number, duration: number)
	cooldowns[key] = math.max(cooldowns[key] or -math.huge, now + math.max(0, duration))
end

-- Makes `key` ready now (a refund). `start` can only extend a cooldown, so a refund must use this.
function Cooldowns.clear(cooldowns: Cooldowns, key: string)
	cooldowns[key] = nil
end

function Cooldowns.remaining(cooldowns: Cooldowns, key: string, now: number): number
	return math.max(0, (cooldowns[key] or -math.huge) - now)
end

return table.freeze(Cooldowns)
