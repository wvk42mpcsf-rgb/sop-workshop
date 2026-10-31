-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ServerScriptService.SuddenDeathPacing (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SuddenDeathPacing (Tab, Oct 22 2026, v404 ENDGAME PACING & DRAW FIX; the owner 11:06 AM directive, written with a helper):
--   "When water level reaches 50%, increase the water rise speed by 35%. When water level reaches 70%, trigger Pillar
--    Collapse: randomly sink or crumble remaining outer pillars one by one every 4 seconds, forcing surviving players onto
--    the central 1-2 pillars to fight. Draws must be near 0%. The last player standing wins."
-- The numbers live here so they can be tuned in one place. Used by RoundSystem (speed-up + last-one-standing) and by
-- ServerScriptService.PillarCollapse. Pure functions only (tested in Lune).
-- v407 COLLAPSE RETUNE (Tab, Oct 22 2026; the owner 3:32 PM directive, written with a helper): "Pillar Collapse Phase (Trigger at 52%
--   water, NOT 70%): every 2.5 seconds (down from 4.0s), pick 1 random outer pillar. Telegraph (1.0s): shakes aggressively on the
--   X/Z plane and flashes warning neon orange (#FF6600). Crumble (1.5s): CanCollide = false, sinks rapidly into the water with a
--   splash/rock particle burst. Protected Zone: center pillar and the 2 immediate inner pillars remain intact until 85% water.
--   Keep 'highest player survives' as the final tiebreaker." Water: unchanged (baseline to 50%, +35% from 50%).
--   The arena has no inner ring: all 12 outer pillars stand on one ring 170 studs from the MiddlePillar (to 0.1 stud), so the
--   "2 immediate inner pillars" are 2 NEIGHBOURING outer pillars picked at random each round (pickProtected). From 85% they join
--   the 2.5 s cadence like the rest. The MiddlePillar never goes.
local Pacing = {}

Pacing.SPEEDUP_AT = 0.50      -- water level (0-1, the same % the HUD shows) from which the rise is faster
Pacing.SPEEDUP = 1.35         -- +35% rise speed from then on
Pacing.COLLAPSE_AT = 52       -- water % that starts Pillar Collapse (v407: was 70)
Pacing.COLLAPSE_EVERY = 2.5   -- seconds between one outer pillar and the next (v407: was 4)
Pacing.WARN_TIME = 1.0        -- telegraph: aggressive X/Z shake + neon orange flash before it goes
Pacing.SINK_TIME = 1.5        -- crumble: collision off, it sinks this fast (v407: was 1.6)
Pacing.SINK_DEPTH = 240       -- studs down (well under the sea floor)
Pacing.PROTECT_UNTIL = 85     -- v407: the 2 protected pillars can't go before this water %
Pacing.PROTECTED_COUNT = 2    -- v407: how many outer pillars are protected each round (neighbours, picked at random)
Pacing.WARN_COLOR = Color3 and Color3.fromRGB(255, 102, 0) or nil -- v407: #FF6600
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
-- v407: pct = the water % now. A pillar marked `protected` is skipped below PROTECT_UNTIL.
function Pacing.pickPillar(list, rng, pct)
	local up = {}
	for _, e in ipairs(list) do
		if not e.down and Pacing.isOuter(e.name) and (not e.protected or (tonumber(pct) or 0) >= Pacing.PROTECT_UNTIL) then table.insert(up, e) end
	end
	if #up == 0 then return nil end
	return up[(rng and rng:NextInteger(1, #up)) or math.random(1, #up)]
end

-- v407: are any pillars still up that are only waiting for PROTECT_UNTIL? (the collapse loop waits for them instead of stopping)
function Pacing.waitingProtected(list, pct)
	if (tonumber(pct) or 0) >= Pacing.PROTECT_UNTIL then return false end
	for _, e in ipairs(list) do if not e.down and e.protected and Pacing.isOuter(e.name) then return true end end
	return false
end
-- v407: the round's protected pair = one random outer pillar + its nearest outer neighbour (by home position, e.pos with X/Z;
-- dead level -> random). Sets e.protected on exactly PROTECTED_COUNT entries (clears it on the rest) and returns them.
function Pacing.pickProtected(list, rng)
	local outer = {}
	for _, e in ipairs(list) do e.protected = nil if Pacing.isOuter(e.name) then table.insert(outer, e) end end
	if #outer == 0 or Pacing.PROTECTED_COUNT <= 0 then return {} end
	local function rnd(n) return (rng and rng:NextInteger(1, n)) or math.random(1, n) end
	local first = outer[rnd(#outer)]
	first.protected = true
	local chosen = { first }
	while #chosen < math.min(Pacing.PROTECTED_COUNT, #outer) do
		local best, bestD = {}, math.huge
		for _, e in ipairs(outer) do
			if not e.protected then
				local d = math.huge
				for _, c in ipairs(chosen) do
					if e.pos and c.pos then
						local dx, dz = e.pos.X - c.pos.X, e.pos.Z - c.pos.Z
						d = math.min(d, math.sqrt(dx * dx + dz * dz))
					end
				end
				if d < bestD - 0.5 then best, bestD = { e }, d elseif math.abs(d - bestD) <= 0.5 then table.insert(best, e) end
			end
		end
		if #best == 0 then break end
		local pick = best[rnd(#best)]
		pick.protected = true
		table.insert(chosen, pick)
	end
	return chosen
end

-- the extra seconds the rise clock skips this step (RoundSystem: riseStart -= this)
function Pacing.riseBonus(prevProgress, dt)
	if (prevProgress or 0) >= Pacing.SPEEDUP_AT and dt > 0 then return dt * (Pacing.SPEEDUP - 1) end
	return 0
end

return Pacing
