-- HazardManager: one owner for the endgame hazard pacing (R16 of the overnight overhaul).
-- Resolves the "3 hazard scripts" queue item by ownership:
--   1. SuddenDeathPacing.lua (ModuleScript, owner directives Oct 22 2026 v404/v407) -> ported here VERBATIM
--      as the pacing core (constants + pure functions).
--   2. The Pillar Collapse cadence (was split between RoundSystem's inline driver and PillarCollapse.server,
--      which read the SOPWaterPct attribute) -> one driver here; the flash/sink mechanics delegate to
--      PillarManager (which already preserves the v407 telegraph visuals), so only one copy runs.
--   3. SOPSeaRing.server.lua (looks-only sea widening) -> folded into WaterSystem.extendSea() (it is water
--      terrain; verbatim constants preserved there).
-- GAP FOUND AND FIXED: the R4/R5 ports (PillarManager, RoundDirector) carried none of the v404/v407 wiring
-- (no 35% rise speedup at 50%, no collapse from 52%, no protected pair, no last-one-standing keeper). A rebuild
-- imported without this module would silently drop the owner's endgame pacing. RoundDirector + PillarManager
-- wire in through the same API names the old SuddenDeathPacing module had, so the swap is drop-in.

local HazardManager = {}

-- ===== SuddenDeathPacing core, verbatim (v404 + v407 owner directives; pure functions, tuned in one place) =====

HazardManager.SPEEDUP_AT = 0.50      -- water level (0-1, the same % the HUD shows) from which the rise is faster
HazardManager.SPEEDUP = 1.35         -- +35% rise speed from then on
HazardManager.COLLAPSE_AT = 52       -- water % that starts Pillar Collapse (v407: was 70)
HazardManager.COLLAPSE_EVERY = 2.5   -- seconds between one outer pillar and the next (v407: was 4)
HazardManager.WARN_TIME = 1.0        -- telegraph: aggressive X/Z shake + neon orange flash before it goes
HazardManager.SINK_TIME = 1.5        -- crumble: collision off, it sinks this fast (v407: was 1.6)
HazardManager.SINK_DEPTH = 240       -- studs down (well under the sea floor)
HazardManager.PROTECT_UNTIL = 85     -- v407: the 2 protected pillars can't go before this water %
HazardManager.PROTECTED_COUNT = 2    -- v407: how many outer pillars are protected each round (neighbours, picked at random)
HazardManager.WARN_COLOR = Color3 and Color3.fromRGB(255, 102, 0) or nil -- v407: #FF6600 (guarded like the original, testable in Lune)
HazardManager.LAST_STANDING = true   -- if the water would take every fighter left (2+) in the same instant, one stays
HazardManager.KEEP_FOR = 1.0         -- the kept fighter is safe from the water this long

local kept, keptUntil = nil, 0
local function rootOf(p)
	local model = (p.kind == "player" and p.player and p.player.Character) or p.model
	if not model then return nil, nil end
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then return root, hum end
	return nil, nil
end
HazardManager._rootOf = rootOf

-- alive = every fighter still in the round. Returns the one participant the water must NOT take on this check, or nil.
function HazardManager.pickKeeper(alive, currentY, now, rng)
	now = now or os.clock()
	if kept and now < keptUntil and table.find(alive, kept) then return kept end
	kept = nil
	if not HazardManager.LAST_STANDING or #alive < 2 then return nil end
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
	kept, keptUntil = best, now + HazardManager.KEEP_FOR
	return best
end
function HazardManager.resetKeeper() kept, keptUntil = nil, 0 end

-- the outer pillars that are still up (Arena.Outer1..12; the MiddlePillar is never on this list)
function HazardManager.isOuter(name) return type(name) == "string" and string.match(name, "^Outer%d+$") ~= nil end

function HazardManager.pickPillar(list, rng, pct)
	local up = {}
	for _, e in ipairs(list) do
		if not e.down and HazardManager.isOuter(e.name) and (not e.protected or (tonumber(pct) or 0) >= HazardManager.PROTECT_UNTIL) then table.insert(up, e) end
	end
	if #up == 0 then return nil end
	return up[(rng and rng:NextInteger(1, #up)) or math.random(1, #up)]
end

function HazardManager.waitingProtected(list, pct)
	if (tonumber(pct) or 0) >= HazardManager.PROTECT_UNTIL then return false end
	for _, e in ipairs(list) do if not e.down and e.protected and HazardManager.isOuter(e.name) then return true end end
	return false
end

-- v407: the round's protected pair = one random outer pillar + its nearest outer neighbour (by home position).
function HazardManager.pickProtected(list, rng)
	local outer = {}
	for _, e in ipairs(list) do e.protected = nil if HazardManager.isOuter(e.name) then table.insert(outer, e) end end
	if #outer == 0 or HazardManager.PROTECTED_COUNT <= 0 then return {} end
	local function rnd(n) return (rng and rng:NextInteger(1, n)) or math.random(1, n) end
	local first = outer[rnd(#outer)]
	first.protected = true
	local chosen = { first }
	while #chosen < math.min(HazardManager.PROTECTED_COUNT, #outer) do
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
function HazardManager.riseBonus(prevProgress, dt)
	if (prevProgress or 0) >= HazardManager.SPEEDUP_AT and dt > 0 then return dt * (HazardManager.SPEEDUP - 1) end
	return 0
end

-- ===== Collapse cadence driver (one copy; mechanics delegate to PillarManager) =====
-- start({ getPct, getPillars, telegraph, sink, rng, interval? }) -> stop()
--   getPct()      -> the water % now (0-100), the same number the HUD shows (SOPWaterPct carried it before)
--   getPillars()  -> the pillar entry list ({ name, pos, down, protected } for Arena.Outer1..12)
--   telegraph(e)  -> 1.0 s warn: X/Z shake + #FF6600 neon flash (PillarManager.warn)
--   sink(e)       -> crumble: CanCollide false, 1.5 s sink, splash/rock burst (PillarManager.collapse)
-- Honours the v407 rules: starts at 52%, one pillar every 2.5 s, the protected pair skipped until 85%,
-- the loop WAITS while protected pillars are still up (it does not stop), and stops when nothing is left.
function HazardManager.start(o)
	local running = true
	local rng = o.rng
	local interval = o.interval or HazardManager.COLLAPSE_EVERY
	local thread = task.spawn(function()
		while running do
			local pct = o.getPct and o.getPct() or 0
			if pct < HazardManager.COLLAPSE_AT then
				-- not triggered yet: idle at 0.25 s so the start reads within a step of the threshold
				task.wait(0.25)
			else
				local list = o.getPillars()
				local e = HazardManager.pickPillar(list, rng, pct)
				if e then
					if o.telegraph then pcall(o.telegraph, e) end
					task.wait(HazardManager.WARN_TIME)
					if o.sink then pcall(o.sink, e) end
					if e then e.down = true end
					task.wait(interval - HazardManager.WARN_TIME)
				elseif HazardManager.waitingProtected(list, pct) then
					task.wait(0.5) -- only the protected pair is left: wait for 85% like the old loop did
				else
					break -- nothing left to collapse
				end
			end
		end
	end)
	return function() running = false; pcall(task.cancel, thread) end
end

return HazardManager
