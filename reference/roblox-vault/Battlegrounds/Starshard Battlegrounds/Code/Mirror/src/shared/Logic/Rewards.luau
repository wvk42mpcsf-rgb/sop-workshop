--!strict
-- KO rewards: Shards split by damage share among recent attackers (so teaming never pays extra), with
-- no payout for KOing the same player again too soon (anti-farm).
local Config = require("../Config")

local Rewards = {}

-- contributions: attacker -> damage dealt to the victim in the assist window.
-- Returns attacker -> whole Shards (rounded down, at least 1 for anyone who did 10%+ of the damage).
function Rewards.split(contributions: { [any]: number }, pool: number): { [any]: number }
	local total = 0
	for _, damage in contributions do
		if damage == damage and damage > 0 then
			total += damage
		end
	end
	local result = {}
	if total <= 0 then
		return result
	end
	for attacker, damage in contributions do
		if damage == damage and damage > 0 then
			local share = damage / total
			local shards = math.floor(pool * share)
			if shards < 1 and share >= 0.1 then
				shards = 1
			end
			if shards > 0 then
				result[attacker] = shards
			end
		end
	end
	return result
end

function Rewards.pairAllowed(lastPaidAt: number?, now: number): boolean
	return lastPaidAt == nil or now - lastPaidAt >= Config.Rewards.SamePairCooldown
end

return table.freeze(Rewards)
