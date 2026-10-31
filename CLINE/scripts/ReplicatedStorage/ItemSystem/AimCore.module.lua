-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.ItemSystem.AimCore (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- AimCore (Tab, SOP Test v359, Oct 20 2026): the shared brain of the aiming system (pure maths + the tuning table).
-- the owner (Oct 19, 10:46 PM): "it's too fidgety rn on mobile ... I don't want it to lock on players ... I want aim assist where it's
-- like slower on the crosshair part ... not too much but not too little ... look at how Fortnite, Rivals and Roblox BedWars do it".
-- What this gives every aimed item (used by AimCamera, AimController, AimIndicators):
--   * AIM ASSIST = SLOWDOWN ONLY ("friction"): while you aim, your look speed drops when the crosshair is on / right next to an
--     enemy (inside a small cone around their body), easing in and out. It NEVER turns the camera by itself: no input = no movement,
--     the output turn is always the player's own turn times a factor between MIN and 1 (tested). Teammates, yourself, dead players,
--     people not in the round and anyone behind a wall get no slowdown. Strongest on controller, medium on touch, almost none on a
--     mouse (only with shift lock, where the crosshair is in the middle; a free mouse cursor gets none).
--   * SMOOTH LOOK while aiming: touch turns are low-pass filtered (finger wobble no longer shakes the aim) and slowed to an
--     "aim-down-sights" speed; controller turns slow a little; the mouse is untouched.
--   * a data-driven AIM INDICATOR per item (line / thick line / short fat line / arc / lob+circle / cone / ring / dash / path / target);
--     AimIndicators draws them, the per-item art comes in later batches.
-- ALL the numbers live in AimCore.CONFIG below (one table, easy to tune).
local AimCore = {}

AimCore.CONFIG = {
	assist = {
		-- strength: how much the look speed drops at the centre of the target (0.40 = 40% slower, i.e. 60% speed)
		-- innerDeg: full strength while the crosshair is within this many degrees of the target's body edge
		-- outerDeg: fades to nothing by this many degrees from the body edge
		-- awayScale: turning AWAY from the target only gets this share of the slowdown (so you never feel stuck)
		-- range / fadeFrom: studs; no slowdown past range, fading from fadeFrom; minDist: none closer than this (point-blank feels sticky)
		-- (numbers from AIM-RESEARCH.md, Oct 20: Fortnite/Apex-style 0.4 controller, a bit less on touch, none on a mouse; ~15 deg window like Rivals)
		pad   = { strength = 0.40, innerDeg = 2.5, outerDeg = 7.0, awayScale = 0.5, range = 170, fadeFrom = 130, minDist = 6 },
		touch = { strength = 0.35, innerDeg = 2.5, outerDeg = 7.0, awayScale = 0.5, range = 170, fadeFrom = 130, minDist = 6 },
		pc    = { strength = 0.00, innerDeg = 2.5, outerDeg = 7.0, awayScale = 0.5, range = 170, fadeFrom = 130, minDist = 6 },
	},
	minFactor = 0.5,       -- the look speed never drops below 50% of what you asked for
	bodyRadius = 1.5,      -- studs: the body's half-width used for the "on target" core
	aimHeight = 0.6,       -- studs above the root part: the middle of the chest
	rampIn = 0.12,         -- s: how fast the slowdown eases in when the crosshair reaches someone
	rampOut = 0.20,        -- s: and eases out when it leaves (no on/off flicker at the edge)
	aimScale = { pad = 0.70, touch = 0.65, pc = 0.85 },  -- look speed while drawing / aiming ("ADS" speed; pc = shift lock only)
	smoothTau = { pad = 0.0, touch = 0.05, pc = 0.0 },   -- s: low-pass time constant on look turns while aiming
	buttonDrag = { yawDegPerPx = 0.30, pitchDegPerPx = 0.24, deadzonePx = 1.5, spikePx = 120, -- the thumb that holds the ITEM button
		slowPxPerS = 300, fastPxPerS = 1500, slowMul = 0.8, fastMul = 1.15 }, -- slow drags precise, fast flicks still turn
	touchHoldT = 0.12,     -- s: a finger held still this long on the world starts a draw (v196: 0.16)
	touchTapMove = 10,     -- px: a finger that moves more than this before the hold is a camera drag, never a shot (v196: 18)
	pitchLimit = 80,       -- degrees up/down (Roblox's own camera limit)
	bodyTurnTau = 0.045,   -- s: the character turns to face the aim smoothly instead of snapping every frame
	reticleAssistTint = Color3 and Color3.fromRGB(255, 120, 120) or nil, -- the crosshair warms up while it's on someone
}

-- ===== platform =====
-- lastInput: Enum.UserInputType (or its name); centred: is the aim point the middle of the screen (always on touch / pad)
function AimCore.platform(lastInput, touchEnabled, mouseEnabled)
	local s = tostring(lastInput or "")
	if string.find(s, "Gamepad", 1, true) then return "pad" end
	if string.find(s, "Touch", 1, true) then return "touch" end
	if touchEnabled and not mouseEnabled then return "touch" end
	return "pc"
end

-- ===== small maths =====
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
local function smoothstep(e0, e1, x)
	if e1 <= e0 then return x <= e0 and 1 or 0 end
	local t = clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end
AimCore.clamp = clamp

-- yaw (radians, 0 = looking down -Z) and pitch (radians, + = up) of a unit look vector
function AimCore.yawPitch(look)
	local m = look.Magnitude
	if m < 1e-6 then return 0, 0 end
	local l = look / m
	return math.atan2(-l.X, -l.Z), math.asin(clamp(l.Y, -1, 1))
end
function AimCore.lookFrom(yaw, pitch)
	local cp = math.cos(pitch)
	return Vector3.new(-math.sin(yaw) * cp, math.sin(pitch), -math.cos(yaw) * cp)
end
local function wrap(a)
	while a > math.pi do a -= 2 * math.pi end
	while a < -math.pi do a += 2 * math.pi end
	return a
end
-- how far (yaw, pitch) the look turned from `from` to `to`
function AimCore.angleDelta(from, to)
	local y0, p0 = AimCore.yawPitch(from)
	local y1, p1 = AimCore.yawPitch(to)
	return wrap(y1 - y0), p1 - p0
end
function AimCore.applyRotation(from, dyaw, dpitch, pitchLimitDeg)
	local y, p = AimCore.yawPitch(from)
	local lim = math.rad(pitchLimitDeg or AimCore.CONFIG.pitchLimit)
	return AimCore.lookFrom(wrap(y + dyaw), clamp(p + dpitch, -lim, lim))
end
function AimCore.angleBetween(a, b)
	local ma, mb = a.Magnitude, b.Magnitude
	if ma < 1e-6 or mb < 1e-6 then return math.pi end
	return math.acos(clamp(a:Dot(b) / (ma * mb), -1, 1))
end

-- ===== assist =====
-- weight 0..1 for one target: 1 = the crosshair is on their body (plus innerDeg), fading to 0 at outerDeg past the body edge
function AimCore.targetWeight(cfgP, angDeg, dist, bodyRadius)
	if not cfgP or (cfgP.strength or 0) <= 0 then return 0 end
	if dist <= math.max(0.5, cfgP.minDist or 0) or dist > cfgP.range then return 0 end
	local body = math.deg(math.atan2(bodyRadius or AimCore.CONFIG.bodyRadius, dist))
	local w = 1 - smoothstep(body + cfgP.innerDeg, body + cfgP.outerDeg, angDeg)
	if dist > cfgP.fadeFrom then w *= 1 - clamp((dist - cfgP.fadeFrom) / math.max(1, cfgP.range - cfgP.fadeFrom), 0, 1) end
	return clamp(w, 0, 1)
end

-- candidates: { { pos = Vector3, model = any }, ... } (already only enemies: AimCore.collect); los(origin, pos, model) -> bool
-- returns weight, bestCandidate, angleDeg
function AimCore.bestTarget(origin, look, candidates, platform, los, cfg)
	cfg = cfg or AimCore.CONFIG
	local cfgP = cfg.assist[platform]
	if not cfgP or (cfgP.strength or 0) <= 0 then return 0, nil, nil end
	local dir = look.Unit
	local bestW, best, bestAng = 0, nil, nil
	for _, c in ipairs(candidates or {}) do
		local to = c.pos - origin
		local dist = to.Magnitude
		if dist > 0.5 and to:Dot(dir) > 0 then
			local ang = math.deg(AimCore.angleBetween(dir, to))
			local w = AimCore.targetWeight(cfgP, ang, dist, cfg.bodyRadius)
			if w > bestW and (los == nil or los(origin, c.pos, c.model)) then bestW, best, bestAng = w, c, ang end
		end
	end
	return bestW, best, bestAng
end

-- eases the live weight toward the target weight (in fast, out slower)
function AimCore.ramp(cur, target, dt, cfg)
	cfg = cfg or AimCore.CONFIG
	local tau = target > cur and cfg.rampIn or cfg.rampOut
	if tau <= 0 then return target end
	return cur + (target - cur) * (1 - math.exp(-math.max(dt, 0) / tau))
end

-- the look-speed multiplier (minFactor..1). away = this frame's turn moves the crosshair away from the target
function AimCore.frictionFactor(platform, weight, away, cfg)
	cfg = cfg or AimCore.CONFIG
	local cfgP = cfg.assist[platform]
	if not cfgP then return 1 end
	local s = (cfgP.strength or 0) * clamp(weight or 0, 0, 1)
	if away then s *= cfgP.awayScale or 0.5 end
	return clamp(1 - s, cfg.minFactor or 0.5, 1)
end

-- exponential smoothing of a pending turn: returns (applyNow, stillPending)
function AimCore.smooth(pending, dt, tau)
	if not tau or tau <= 0 then return pending, 0 end
	local a = 1 - math.exp(-math.max(dt, 0) / tau)
	local now = pending * a
	return now, pending - now
end

-- thumb drag on the ITEM button -> (dyaw, dpitch) radians (drag right = turn right, drag up = look up)
function AimCore.buttonDragToTurn(dxPx, dyPx, cfg, mul)
	cfg = cfg or AimCore.CONFIG
	local bd = cfg.buttonDrag
	if bd.spikePx and (math.abs(dxPx) > bd.spikePx or math.abs(dyPx) > bd.spikePx) then return 0, 0 end -- a re-touch / palm jump
	mul = mul or 1
	local dz = bd.deadzonePx or 0
	local function dzf(v) if math.abs(v) <= dz then return 0 end return v - dz * (v > 0 and 1 or -1) end
	return -math.rad(dzf(dxPx) * bd.yawDegPerPx * mul), -math.rad(dzf(dyPx) * bd.pitchDegPerPx * mul)
end
-- drag speed (px/s) -> multiplier: slowMul under slowPxPerS, fastMul over fastPxPerS, linear between
function AimCore.dragAccel(pxPerS, cfg)
	cfg = cfg or AimCore.CONFIG
	local bd = cfg.buttonDrag
	if not bd.slowPxPerS then return 1 end
	local t = clamp((pxPerS - bd.slowPxPerS) / math.max(1, bd.fastPxPerS - bd.slowPxPerS), 0, 1)
	return bd.slowMul + (bd.fastMul - bd.slowMul) * t
end

-- ===== who counts as an enemy =====
-- env: { players = {...}, me = LocalPlayer, bots = {models} } ; returns { {pos, model} }
function AimCore.collect(playersList, me, botModels, cfg)
	cfg = cfg or AimCore.CONFIG
	local out = {}
	local function add(model)
		if not model then return end
		local root = model:FindFirstChild("HumanoidRootPart")
		local hum = model:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			table.insert(out, { pos = root.Position + Vector3.new(0, cfg.aimHeight, 0), model = model })
		end
	end
	for _, p in ipairs(playersList or {}) do
		if p ~= me and p.Character and p:GetAttribute("InRound") == true then
			local mate = me and p.Team ~= nil and me.Team ~= nil and p.Team == me.Team and not p.Neutral and not me.Neutral
			if not mate then add(p.Character) end
		end
	end
	local myChar = me and me.Character
	for _, m in ipairs(botModels or {}) do
		if m ~= myChar then add(m) end
	end
	return out
end

-- ===== aim indicators (data-driven) =====
-- type: "line" (long thin), "thickline", "shortfat" (short wide bar), "arc" (curved flight + small hit circle),
--       "lob" (arc + big landing circle), "cone" (fan), "ring" (circle around you), "dash" (where you'll dash to),
--       "path" (out-and-back chain, Boomerang), "target" (highlight the person it picks)
-- params: width (studs, the band), core (inner bright line width), radius (landing / ring circle), length (studs, fixed lines),
--         angle (cone full angle, degrees), color (Color3), fullColor (at full charge)
AimCore.TYPES = { line = true, thickline = true, shortfat = true, arc = true, lob = true, cone = true, ring = true, dash = true, path = true, target = true,
	star = true, bounce = true, wall = true, decoy = true } -- v363: wall (lob + the jelly wall across where it lands), decoy (lob + the copy's run path); v362: star (line + the 5-arm burst at its end), bounce (line + its next 2 bounces)
local WHITE = Color3 and Color3.new(1, 1, 1) or nil
local GOLD = Color3 and Color3.fromRGB(255, 226, 120) or nil
AimCore.INDICATORS = {
	-- shipped now (v359): the aimed items that exist today
	Hookshot      = { type = "line", width = 0.32, core = 0.10, radius = 0.9, color = Color3 and Color3.fromRGB(170, 215, 255) or nil },               -- long skinny cable line to the claw spot
	Longbow       = { type = "line", width = 0.28, core = 0.09, radius = 0.8, color = Color3 and Color3.fromRGB(255, 236, 170) or nil },               -- thin precise arrow line
	Fireball      = { type = "arc",  width = 0.75, core = 0.22, radius = "blastRadius", color = Color3 and Color3.fromRGB(255, 150, 60) or nil },     -- thicker flight line + its blast circle
	BlackHoleBomb = { type = "lob",  width = 0.9,  core = 0.26, radius = "pullRadius", color = Color3 and Color3.fromRGB(175, 120, 255) or nil },      -- lob arc + the pull circle
	BananaPeel    = { type = "lob",  width = 0.7,  core = 0.2,  radius = "place.radius", color = Color3 and Color3.fromRGB(255, 230, 90) or nil },    -- lob arc + the slip trap's size
	LaunchPad     = { type = "lob",  width = 0.8,  core = 0.24, radius = "place.radius", color = Color3 and Color3.fromRGB(120, 235, 140) or nil },    -- lob arc + the pad's size
	-- declared for the later crosshair batches (the items aim by the camera today; these are drawn once they are wired)
	SwapBlaster   = { type = "thickline", width = 0.7, core = 0.22, radius = 1.4, color = Color3 and Color3.fromRGB(255, 140, 255) or nil }, -- v360: an aimed orb (no auto-pick): a fat line + the orb at the end
	FreezeRay     = { type = "line", width = 0.42, core = 0.13, radius = 1.0, color = Color3 and Color3.fromRGB(150, 225, 255) or nil }, -- v360: an aimed ice beam (a straight bolt), not a cone
	SpringGlove   = { type = "shortfat", width = 2.6, length = "lab.reach" }, -- v360: the glove's own reach (13) x 2.6, never a stale number
	CometGauntlet = { type = "dash", width = 3, radius = 2.2, color = Color3 and Color3.fromRGB(255, 170, 70) or nil }, -- v361: the comet DASH strip (22 x 3) + where you stop
	SlamHammer    = { type = "ring", radius = 8, color = Color3 and Color3.fromRGB(210, 215, 225) or nil },
	-- v362: the new items (each its own tint; gold = full charge as before)
	FireworkRocket = { type = "star", width = 0.5, core = 0.15, radius = 2.4, length = "proj.armLen", color = Color3 and Color3.fromRGB(255, 196, 70) or nil }, -- line + the 5-arm star where it bursts
	RubberBall    = { type = "bounce", width = 0.42, core = 0.13, radius = 0.9, color = Color3 and Color3.fromRGB(255, 120, 190) or nil }, -- line + its next 2 bounces
	JellyWall     = { type = "wall", width = 0.8, core = 0.2, radius = 1.2, length = "proj.wallW", color = Color3 and Color3.fromRGB(110, 255, 170) or nil }, -- v363: lob + the 8-wide jelly wall bar across the landing
	MirrorDecoy   = { type = "decoy", width = 0.7, core = 0.18, radius = 1.4, length = 14, color = Color3 and Color3.fromRGB(170, 230, 255) or nil }, -- v363: lob + where the copy runs
}
-- reads "blastRadius" / "place.radius" / numbers from the item's own numbers (so the circle is always the real size)
local function lookup(def, key)
	if type(key) == "number" then return key end
	if type(key) ~= "string" or not def then return nil end
	if key == "coneDeg2" then return def.coneDeg and def.coneDeg * 2 or nil end
	if key == "range" then return def.range end
	local a, b = string.match(key, "^(%w+)%.(%w+)$")
	if a then return def[a] and def[a][b] or nil end
	return (def.proj and def.proj[key]) or def[key]
end
-- the indicator spec for an item: its own entry, or a sensible default from how it flies
function AimCore.indicatorFor(id, def)
	local e = AimCore.INDICATORS[id] or (def and def.aim)
	local spec = {}
	if e then for k, v in pairs(e) do spec[k] = v end end
	if not spec.type then
		local proj = def and def.proj
		if def and def.kind == "target" then spec.type = "target"
		elseif proj and proj.path then spec.type = "path"
		elseif proj and (proj.gravity or 0) <= 1e-3 then spec.type = "line"
		elseif proj and (proj.assist or 1) < 0.7 then spec.type = "lob"
		elseif proj then spec.type = "arc"
		else spec.type = "line" end
	end
	if not AimCore.TYPES[spec.type] then spec.type = "line" end
	local r = lookup(def, spec.radius)
	spec.radius = r or (spec.type == "lob" and 3) or (spec.type == "arc" and 1.6) or (spec.type == "ring" and 8) or 0.8
	spec.length = lookup(def, spec.length) or spec.length
	spec.angle = lookup(def, spec.angle) or spec.angle or 30
	local wide = { line = 0.3, thickline = 0.7, shortfat = 2.2, arc = 0.6, lob = 0.8, dash = 1.0, path = 0.25, star = 0.5, bounce = 0.42, wall = 0.8, decoy = 0.7 }
	spec.width = spec.width or wide[spec.type] or 0.4
	spec.core = spec.core or math.max(0.08, spec.width * 0.3)
	spec.color = spec.color or WHITE
	spec.fullColor = spec.fullColor or GOLD
	return spec
end

return AimCore
