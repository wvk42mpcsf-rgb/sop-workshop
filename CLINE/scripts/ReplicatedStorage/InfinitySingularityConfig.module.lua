-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.InfinitySingularityConfig (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- InfinitySingularityConfig (Tab, SOP Test v389b candidate, Oct 21 2026; v389b = the owner's 9:15 + 9:19 AM changes: full charge at 4 s, pop merge, recoil, faster shot, impact flash): the numbers + pure logic of INFINITY's Q blessing,
-- "HOLLOW SINGULARITY" (the owner's spec, Oct 21 8:04 AM). Shared by the server (InfinitySingularityServer), the client
-- (InfinitySingularity) and the offline tests. Pure Luau: no services, no instances, so it is tested outside Roblox.
--   Hold Q / the BLESSING button / controller Y: he glides HOVER_HEIGHT studs up and hovers (no walking, no jumping).
--   0 - 2.5 s : crimson orb (right hand) + azure orb (left hand) spawn and grow, crackling with lightning.
--   2.5 - 4.0 s: lightning arcs pull them in toward his chest; the last 0.1 s they implode into the centre, and at 4.0 s they
--                POP into the full-size purple singularity (max size, unstable crackle, his arms jitter).
--   Past 4.0 s : stays at full charge; at AUTO_FIRE (5.5 s) it fires by itself (design choice: nobody hovers forever).
--   Let go     : fires toward the crosshair. Hitbox, impact radius, speed and knockback scale with the charge
--                (tap 6 studs of knockback -> full 30 studs). Cooldown 18 s after a shot.
--   Hit / shoved while hovering or charging: cancelled at once, orbs vanish, he drops, 4 s interrupt cooldown.
local C = {}

C.KIT = "Infinity"
C.VERSION = "v389b"
C.HOVER_HEIGHT = 4.5        -- studs up (spec: 4-5)
C.HOVER_RISE_SPEED = 14     -- studs/s: the glide up takes ~0.32 s
C.TAP_GRACE = 0.25          -- s: a press shorter than this is a TAP (exactly the tap numbers)
C.SPLIT_TIME = 2.5          -- s: two orbs until here (v389: 1.5; the owner 9:19 AM: spawn + expand 0-2.5 s)
C.IMPLODE_TIME = 0.1        -- s: the red + blue snap into the centre right before the pop at MAX_CHARGE (looks only)
C.MAX_CHARGE = 4.0          -- s: merged purple orb at full charge (v389: 2.5; the owner Oct 21 9:15 AM: "charge should be like 4 seconds")
C.AUTO_FIRE = 5.5           -- s held: fires by itself (v389: 4.0)
C.COOLDOWN = 18             -- s after a shot
C.INTERRUPT_COOLDOWN = 4    -- s after being hit / shoved mid-charge
C.SHOVE_DRIFT = 3           -- studs pushed sideways off his hover spot = shoved (backup for pushes that leave no hit record)
C.RANGE = 170               -- studs a shot flies before it fizzles
C.KNOCK_DELAY = 0.06        -- s: the impact burst + hit-flash show first, then the knockback launches (the owner 9:19 AM)
C.HIT_FLASH = 0.18          -- s: white/purple Highlight on whoever it hits
C.DRIFT_SPEED = 7           -- studs/s: after a shot he drifts back down instead of dropping

-- tap (charge 0) -> full (charge 1); linear in between
C.TAP  = { hitbox = 1.5, impact = 4,  speed = 88,  knock = 6  } -- speeds +17% vs v389 (the owner 9:19 AM: +15-20%)
C.FULL = { hitbox = 3.5, impact = 12, speed = 175, knock = 30 }
C.MAX_KNOCK = 30            -- studs: hard clamp, nobody is flung farther than this

local function clamp(x, a, b)
	if x ~= x then return a end -- NaN
	if x < a then return a elseif x > b then return b end
	return x
end
C.clamp = clamp
local function lerp(a, b, f) return a + (b - a) * f end

-- charge 0..1 from seconds held: 0 for a tap (< TAP_GRACE), then linear to 1 at MAX_CHARGE
function C.charge(held)
	return clamp(((tonumber(held) or 0) - C.TAP_GRACE) / (C.MAX_CHARGE - C.TAP_GRACE), 0, 1)
end

-- "split" (two orbs) / "merge" (pulling together) / "full" (purple orb at full power)
function C.stage(held)
	held = clamp(tonumber(held) or 0, 0, math.huge)
	if held < C.SPLIT_TIME then return "split" end
	if held < C.MAX_CHARGE then return "merge" end
	return "full"
end

-- 0..1 progress of the merge (0 until 2.5 s, 1 from 4.0 s)
function C.mergeProgress(held)
	return clamp(((tonumber(held) or 0) - C.SPLIT_TIME) / (C.MAX_CHARGE - C.SPLIT_TIME), 0, 1)
end

-- everything a shot needs, from seconds held
function C.params(held)
	local c = C.charge(held)
	local speed = lerp(C.TAP.speed, C.FULL.speed, c)
	return {
		charge = c,
		stage = C.stage(held),
		hitbox = lerp(C.TAP.hitbox, C.FULL.hitbox, c),
		impact = lerp(C.TAP.impact, C.FULL.impact, c),
		speed = speed,
		knock = math.min(lerp(C.TAP.knock, C.FULL.knock, c), C.MAX_KNOCK),
		life = C.RANGE / speed,
	}
end

-- how a knockback of `dist` studs is flown: a sideways speed for a short time, then braked (the v93 Void Pull / Magnet
-- clamp), plus a little lift. The sideways travel is speed * time = dist exactly; after the brake no sideways speed is left.
function C.knockMotion(dist)
	dist = clamp(tonumber(dist) or 0, 0, C.MAX_KNOCK)
	local speed = 40 + 1.5 * dist          -- 6 studs -> 49 studs/s, 30 studs -> 85 studs/s
	local time = dist / speed              -- 6 -> 0.12 s, 30 -> 0.35 s
	local lift = 10 + 0.9 * dist           -- 6 -> 15.4, 30 -> 37 studs/s up
	return speed, time, lift
end

-- ===== per-player state machine (the server runs exactly this; the tests drive it with fake clocks) =====
local State = {}
State.__index = State
function C.newState()
	return setmetatable({ phase = "idle", t0 = 0, readyAt = 0 }, State)
end
function State:remaining(now) return math.max(0, self.readyAt - now) end
function State:canBegin(now)
	if self.phase ~= "idle" then return false, "busy" end
	if now < self.readyAt then return false, "cooldown" end
	return true
end
function State:begin(now)
	local ok, why = self:canBegin(now)
	if not ok then return false, why end
	self.phase = "charging"
	self.t0 = now
	return true
end
function State:held(now)
	if self.phase ~= "charging" then return 0 end
	return math.max(0, now - self.t0)
end
-- let go (or auto-fire): the shot's params; starts the 18 s cooldown
function State:release(now)
	if self.phase ~= "charging" then return nil end
	local p = C.params(math.min(self:held(now), C.AUTO_FIRE))
	self.phase = "idle"
	self.readyAt = now + C.COOLDOWN
	return p
end
-- hit / shoved mid-charge: cancelled, 4 s cooldown
function State:interrupt(now)
	if self.phase ~= "charging" then return false end
	self.phase = "idle"
	self.readyAt = now + C.INTERRUPT_COOLDOWN
	return true
end
-- death / round end / morph out / left: dropped with no cooldown change
function State:cancel()
	local was = self.phase == "charging"
	self.phase = "idle"
	return was
end
-- new round: everything clear
function State:reset()
	self.phase = "idle"
	self.readyAt = 0
end
-- "autofire" once held reaches AUTO_FIRE
function State:tick(now)
	if self.phase == "charging" and self:held(now) >= C.AUTO_FIRE then return "autofire" end
	return nil
end

return C
