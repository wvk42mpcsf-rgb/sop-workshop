--!strict
-- Shared projectile math so the server and every client agree on where a shot is, without per-frame
-- replication: the server sends one ProjectileSpawn (or Redirect, after a bounce/return/reflect) with the
-- server time of launch, and clients extrapolate from it until ProjectileEnd. Time-stamped spawns are merged
-- from Lead Dev's Codex ProjectileService (R033).
local ProjectilePath = {}

-- Seconds of flight to draw at `now` for a shot launched at `launchedAt` (both server-clock seconds), so
-- position = origin + velocity * age. Clamped to [0, maxLifetime]: a late packet never draws a shot behind
-- its origin, and a lost ProjectileEnd never leaves one flying forever.
function ProjectilePath.age(launchedAt: number, now: number, maxLifetime: number): number
	if launchedAt ~= launchedAt or now ~= now then
		return 0
	end
	return math.clamp(now - launchedAt, 0, maxLifetime)
end

-- How many more fighters a shot may hit (pierce/bounce shots stop at maxTargets, default 1 or 1 + bounces).
function ProjectilePath.targetsLeft(maxTargets: number?, bounces: number?, pierce: boolean?, hits: number): number
	local cap = maxTargets or (if pierce then 8 else 1 + (bounces or 0))
	return math.max(0, math.min(cap, 8) - hits)
end

return table.freeze(ProjectilePath)
