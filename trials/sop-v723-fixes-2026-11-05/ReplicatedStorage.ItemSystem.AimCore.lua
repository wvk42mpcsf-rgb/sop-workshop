-- [!] PARKED VISUAL CANDIDATE - NOT LIVE. Held for the owner's preview verdict. The live game runs the stock version of this file; see CHANGELOG.md (v730) and ROSTER.md.
-- AimCore (Tab, SOP Test v359, Oct 20 2026; REAL AIM rework, overnight Nov 2 2026): the shared brain of the aiming system.
-- Nguyen (Nov 1, 10:56 PM): "every crosshair and aiming system should be like the bow system with some exceptions for like example the
-- firework launcher or other shi where u throw it ... fix it so its much more smooth and doesn't lock in on players on mobile and
-- other devices make it a real aiming system bro no dumb shi".
-- What this gives every aimed item (AimController, AimCamera, AimIndicators, AimCrosshair):
--   * NO AIM ASSIST OF ANY KIND on any device: the v359 slowdown ("friction") near enemies is gone, there is no snap, no auto-turn
--     and no cone target pick. bestTarget() always answers "nobody" and frictionFactor() is always 1 (kept only so old callers
--     still load). The camera only ever turns by the player's own input.
--   * STEADY LOOK while aiming: no "aim-down-sights" slowdown (that was a sudden speed change when you started drawing), no touch
--     low-pass (it felt floaty / laggy), no drag acceleration: the ITEM-button thumb turns the camera at one constant rate.
--   * ONE look per item family (AimCore.indicatorFor -> spec.type):
--       "crosshair" = straight shots (the Bow and everything aimed like it): crosshair + a small white hit dot, nothing else;
--       "arc"       = thrown things (Fireball, Black Hole Bomb, Banana Peel, Launch Pad, Mirror Decoy, Firework Rocket ...): a thin
--                     white dotted arc + a small landing ring at the real effect size (gold at full charge);
--       "wall"      = the arc + a thin bar where the Jelly Wall stands;
--       ground helpers for melee / lab items (ring / shortfat / dash / cone) are thin white outlines, never coloured bands.
-- ALL the numbers live in AimCore.CONFIG below.
local AimCore = {}

AimCore.CONFIG = {
	-- Nov 2 2026: aim assist is OFF on every device (strength 0 everywhere, and the code paths below return "no target" anyway).
	assist = {
		pad   = { strength = 0, innerDeg = 0, outerDeg = 0, awayScale = 0, range = 0, fadeFrom = 0, minDist = 0 },
		touch = { strength = 0, innerDeg = 0, outerDeg = 0, awayScale = 0, range = 0, fadeFrom = 0, minDist = 0 },
		pc    = { strength = 0, innerDeg = 0, outerDeg = 0, awayScale = 0, range = 0, fadeFrom = 0, minDist = 0 },
	},
	minFactor = 1,         -- the look speed is never changed by the aim system
	bodyRadius = 1.5,      -- studs: the body's half-width
	aimHeight = 0.6,       -- studs above the root part: the middle of the chest
	rampIn = 0.12,
	rampOut = 0.20,
	aimScale = { pad = 1, touch = 1, pc = 1 },   -- Nov 2: no slowdown while drawing (steady sensitivity, no sudden speed change)
	smoothTau = { pad = 0, touch = 0, pc = 0 },  -- Nov 2: no low-pass (it made touch aim feel floaty / laggy)
	buttonDrag = { yawDegPerPx = 0.30, pitchDegPerPx = 0.24, deadzonePx = 0, spikePx = 120, -- the thumb that holds the ITEM button
		slowPxPerS = 300, fastPxPerS = 1500, slowMul = 1, fastMul = 1 }, -- Nov 2: constant rate (no acceleration)
	touchHoldT = 0.12,     -- s: a finger held still this long on the world starts a draw
	touchTapMove = 10,     -- px: a finger that moves more than this before the hold is a camera drag, never a shot
	pitchLimit = 80,       -- degrees up/down (Roblox's own camera limit)
	bodyTurnTau = 0.08,    -- s: the character's yaw eases to the aim (no snap, no per-frame jitter)
	reticleAssistTint = nil, -- Nov 2: the crosshair never changes colour on people (that was an assist tell)
	dotSpacing = 1.6,      -- studs between the dots of a thrown item's arc preview
	dotSize = 0.2,         -- studs: one arc dot
	hitDot = 0.32,         -- studs: the hit dot of a straight shot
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
function AimCore.targetWeight(_cfgP, _angDeg, _dist, _bodyRadius)
	return 0 -- Nov 2 2026: no aim assist
end

-- candidates: { { pos = Vector3, model = any }, ... } (already only enemies: AimCore.collect); los(origin, pos, model) -> bool
-- returns weight, bestCandidate, angleDeg
function AimCore.bestTarget(_origin, _look, _candidates, _platform, _los, _cfg)
	return 0, nil, nil -- Nov 2 2026: no aim assist: nobody is ever "the target"
end

-- eases the live weight toward the target weight (in fast, out slower)
function AimCore.ramp(cur, target, dt, cfg)
	cfg = cfg or AimCore.CONFIG
	local tau = target > cur and cfg.rampIn or cfg.rampOut
	if tau <= 0 then return target end
	return cur + (target - cur) * (1 - math.exp(-math.max(dt, 0) / tau))
end

-- the look-speed multiplier (minFactor..1). away = this frame's turn moves the crosshair away from the target
function AimCore.frictionFactor(_platform, _weight, _away, _cfg)
	return 1 -- Nov 2 2026: the look speed is never scaled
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
function AimCore.dragAccel(_pxPerS, _cfg)
	return 1 -- Nov 2 2026: one constant drag rate (no acceleration curve)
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
-- Nov 2 2026 (Nguyen: "the ones with purple lines ... is horrible ... should be like the bow"): every aimed item now uses one of
-- a few CLEAN looks, all white (gold at full charge, grey on cooldown); per-item colours / fat bands are gone.
--   "crosshair" : straight shots: the screen crosshair (AimCrosshair) + a small white dot where the shot will hit
--   "arc"       : thrown things: thin white dotted arc along the real Ballistics path + a small landing ring (radius = effect size)
--   "wall"      : the arc + a thin bar across the landing spot (Jelly Wall: the wall's real width)
--   "path"      : the Boomerang's out-and-back loop as dots
--   "ring" / "shortfat" / "dash" / "cone" : ground helpers for melee / lab items, drawn as thin white outlines
-- Legacy names still accepted (an old def.aim or an old caller): line / thickline / star / bounce -> crosshair, lob / decoy -> arc,
-- target -> crosshair (no target highlight any more).
AimCore.TYPES = { crosshair = true, arc = true, wall = true, path = true, ring = true, shortfat = true, dash = true, cone = true }
AimCore.LEGACY = { line = "crosshair", thickline = "crosshair", star = "crosshair", bounce = "crosshair", target = "crosshair",
	lob = "arc", decoy = "arc" }
local WHITE = Color3 and Color3.new(1, 1, 1) or nil
local GOLD = Color3 and Color3.fromRGB(255, 214, 90) or nil
AimCore.WHITE, AimCore.GOLD = WHITE, GOLD
AimCore.INDICATORS = {
	-- STRAIGHT (like the Bow): crosshair + hit dot
	Longbow       = { type = "arc", radius = 0.8 }, -- v729: dotted 3D flight path while drawing (was crosshair dot only)
	Hookshot      = { type = "crosshair" },
	SwapBlaster   = { type = "crosshair" },
	FreezeRay     = { type = "crosshair" },
	RubberBall    = { type = "crosshair" },
	ShadowKnife   = { type = "crosshair" }, -- the kunai flies straight where you aim
	BubbleWand    = { type = "crosshair" },
	-- THROWN (the exceptions the owner named): dotted arc + landing ring at the real effect size
	Fireball      = { type = "arc", radius = "blastRadius" },
	BlackHoleBomb = { type = "arc", radius = "pullRadius" },
	BananaPeel    = { type = "arc", radius = "place.radius" },
	LaunchPad     = { type = "arc", radius = "place.radius" },
	FireworkRocket = { type = "arc", radius = "proj.armLen" }, -- the "firework launcher": its flight + where the star bursts
	MirrorDecoy   = { type = "arc", radius = 1.4 },
	JellyWall     = { type = "wall", radius = 1.2, length = "proj.wallW" },
	-- ground helpers (melee / lab), thin white outlines
	SpringGlove   = { type = "shortfat", width = 2.6, length = "lab.reach" },
	CometGauntlet = { type = "dash", width = 3, radius = 2.2 },
	SlamHammer    = { type = "ring", radius = 8 },
	TideWave      = { type = "ring", radius = "range" }, -- Nov 5: the wave slams 14 studs, every side (its real range)
}
AimCore.MELEE_ROOT_SLACK = 2.5 -- mirrors ItemHandler melee: inRadius(root, def.range + 2.5)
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
AimCore.lookup = lookup

-- the aim STYLE of an item: "straight" (crosshair), "arc" (thrown), or "none" (no aim: self / meter / melee items)
function AimCore.styleFor(id, def)
	if def and def.aimStyle then return def.aimStyle end
	local e = AimCore.INDICATORS[id]
	local t = e and e.type
	if t == "arc" or t == "wall" or t == "path" then return "arc" end
	if t == "crosshair" then return "straight" end
	if not def then return "none" end
	if def.kind == "throw" then return "arc" end
	if def.kind == "charge" or def.kind == "target" then
		if def.proj and def.proj.path then return "arc" end
		return "straight"
	end
	if def.kind == "lab" then return "straight" end -- lab items aim where the crosshair is (their own scripts read AimController)
	return "none"
end

-- the indicator spec for an item: its own entry, or a sensible default from how it flies
function AimCore.indicatorFor(id, def)
	local e = AimCore.INDICATORS[id] or (def and def.aim)
	local spec = {}
	if e then for k, v in pairs(e) do spec[k] = v end end
	if spec.type and AimCore.LEGACY[spec.type] then spec.type = AimCore.LEGACY[spec.type] end
	if def and def.aimStyle == "arc" and spec.type == nil then spec.type = "arc" end
	if def and def.aimStyle == "straight" and spec.type == nil then spec.type = "crosshair" end
	if not spec.type then
		local proj = def and def.proj
		if proj and proj.path then spec.type = "path"
		elseif def and def.kind == "throw" then spec.type = "arc"
		else spec.type = "crosshair" end
	end
	if not AimCore.TYPES[spec.type] then spec.type = "crosshair" end
	local r = lookup(def, spec.radius)
	spec.radius = r or (spec.type == "arc" and 1.6) or (spec.type == "wall" and 1.2) or (spec.type == "ring" and 8) or 0.8
	spec.length = lookup(def, spec.length) or spec.length
	spec.angle = lookup(def, spec.angle) or spec.angle or 30
	spec.width = spec.width or ((spec.type == "shortfat" and 2.2) or (spec.type == "dash" and 1.0) or 0.2)
	-- one look for everything: white, gold at full charge (callers may set spec.color to grey while the item cools down)
	spec.color = WHITE
	spec.fullColor = GOLD
	return spec
end

-- CANDIDATE (pure, unit-testable): is anyone the melee swing would reach? entries = { { pos = Vector3, protected = bool } }.
-- Mirrors the shared melee test: 3D root distance <= range + 2.5 and |dy| <= 7 (ring items have arcDot = -1, every side).
-- Returns "aligned" (someone in reach), "blocked" (everyone in reach is shielded / immune), or nil.
function AimCore.meleeReachState(origin, range, entries)
	local reach = range + AimCore.MELEE_ROOT_SLACK
	local any, plain = false, false
	for _, e in ipairs(entries) do
		local to = e.pos - origin
		if to.Magnitude <= reach and math.abs(to.Y) <= 7 then
			any = true
			if not e.protected then plain = true end
		end
	end
	if plain then return "aligned" end
	if any then return "blocked" end
	return nil
end

return AimCore
