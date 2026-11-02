-- SuddenDeathPacing (Tab, Oct 22 2026, v404 ENDGAME PACING & DRAW FIX; the owner 11:06 AM directive, written with Poke):
--   "When water level reaches 50%, increase the water rise speed by 35%. When water level reaches 70%, trigger Pillar
--    Collapse: randomly sink or crumble remaining outer pillars one by one every 4 seconds, forcing surviving players onto
--    the central 1-2 pillars to fight. Draws must be near 0%. The last player standing wins."
-- The numbers live here so they can be tuned in one place. Used by RoundSystem (speed-up + last-one-standing) and by
-- ServerScriptService.PillarCollapse. Pure functions only (tested in Lune).
local Pacing = {}

Pacing.SPEEDUP_AT = 0.50      -- water level (0-1, the same % the HUD shows) from which the rise is faster
Pacing.SPEEDUP = 1.35         -- +35% rise speed from then on
Pacing.COLLAPSE_AT = 70       -- water % that starts Pillar Collapse
Pacing.COLLAPSE_EVERY = 4     -- seconds between one outer pillar and the next
Pacing.WARN_TIME = 1.0        -- shake + flash before it goes
Pacing.SINK_TIME = 1.6        -- then it sinks this fast
Pacing.SINK_DEPTH = 240       -- studs down (well under the sea floor)
Pacing.LAST_STANDING = true   -- if the water would take every fighter left (2+) in the same instant, one stays: the last one standing
Pacing.KEEP_FOR = 1.0         -- the kept fighter is safe from the water this long (the round ends the moment the others are out)

local function rootOf(p)
	local model = (p.kind == "player" and p.player and p.player.Character) or p.model
	if not model then return nil, nil end
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then return root, hum end
	return nil, nil
end
Pacing._rootOf = rootOf

local kept, keptUntil = nil, 0
-- alive = every fighter still in the round. Returns the one participant the water must NOT take on this check, or nil.
-- Only when ALL of them (2+) are under the water line at once: the one highest above the water (a jump counts) is the
-- last one standing; dead level -> a random one of the highest. Ties broken by `rng` (Random) when given.
function Pacing.pickKeeper(alive, currentY, now, rng)
	now = now or os.clock()
	if kept and now < keptUntil and table.find(alive, kept) then return kept end
	kept = nil
	if not Pacing.LAST_STANDING or #alive < 2 then return nil end
	local best, bestY, tied = nil, -math.huge, {}
	for _, p in ipairs(alive) do
		local root = rootOf(p)
		if not root then return nil end -- a body we can't read: let the normal rules run
		local y = root.Position.Y
		if y >= currentY + 1 then return nil end -- someone is still above the water: no tie
		if y > bestY + 0.25 then best, bestY, tied = p, y, { p }
		elseif math.abs(y - bestY) <= 0.25 then table.insert(tied, p) end
	end
	if #tied > 1 then best = tied[(rng and rng:NextInteger(1, #tied)) or math.random(1, #tied)] end
	kept, keptUntil = best, now + Pacing.KEEP_FOR
	return best
end
function Pacing.resetKeeper() kept, keptUntil = nil, 0 end

-- the outer pillars that are still up (Arena.Outer1..12; the MiddlePillar is never on this list)
function Pacing.isOuter(name) return type(name) == "string" and string.match(name, "^Outer%d+$") ~= nil end
function Pacing.pickPillar(list, rng)
	local up = {}
	for _, e in ipairs(list) do if not e.down and Pacing.isOuter(e.name) then table.insert(up, e) end end
	if #up == 0 then return nil end
	return up[(rng and rng:NextInteger(1, #up)) or math.random(1, #up)]
end

-- the extra seconds the rise clock skips this step (RoundSystem: riseStart -= this)
function Pacing.riseBonus(prevProgress, dt)
	if (prevProgress or 0) >= Pacing.SPEEDUP_AT and dt > 0 then return dt * (Pacing.SPEEDUP - 1) end
	return 0
end

return Pacing
