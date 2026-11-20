# v1275 source pack 02

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0021-part-1

Path: `ReplicatedStorage/ItemSystem/AimIndicators.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `06074ce20707b7bca504606fd0fa12b5c713de5c2eb3d62384bd7f552431fe45`.

````lua
local Line=require(script.Parent:WaitForChild("ItemAimLine"))
local AimFeel=require(script.Parent:WaitForChild("AimFeelCore"))
-- AimIndicators (Tab, SOP Test v359; CLEAN rework, overnight Nov 2 2026): draws an item's aim helper from its data
-- (AimCore.indicatorFor). the owner (Nov 1, 10:56 PM): "the ones with purple lines or sum as crosshairs of aiming is horrible every
-- crosshair and aiming system should be like the bow system with some exceptions for like example the firework launcher or other
-- shi where u throw it". So there are no coloured / fat bands any more; everything is white (gold at full charge, grey on cooldown):
--   crosshair : straight shots: only a small white dot where the shot will hit (the screen crosshair itself is AimCrosshair)
--   arc       : thrown things: a thin dotted arc along the REAL Ballistics path (the same one the server flies) + a small landing
--               ring at the real effect size (blast / pull / trap / pad / burst radius)
--   wall      : the arc + a thin bar where the Jelly Wall stands (its real width, across the throw)
--   path      : the Boomerang-style loop as dots
--   ring / shortfat / dash / cone : ground helpers for melee / lab items, thin white outlines with an almost clear fill
-- API (unchanged + one helper): Ind.draw(spec, d) ; Ind.hide() ; Ind.drawArc(spec, origin, v0, gravity, life, full, params?)
-- d: { origin, points = {Vector3...} (the path, sampled), hitPos, hitNormal, full, ground (Vector3 at your feet), look (flat unit),
--      dashLen } (old fields c0/c1/cf0/cf1 are accepted and ignored)
local Workspace = game:GetService("Workspace")
local IS = script.Parent
local AimCore = require(IS:WaitForChild("AimCore"))
local Ballistics = require(IS:WaitForChild("Ballistics"))

local Ind = {}
local WHITE = Color3.new(1, 1, 1)
local CFG = AimCore.CONFIG
local MAX_DOTS = 64

local vis = nil
local function part(name, parent, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end
-- a flat outline lying on a surface (round = a circle, else a rounded bar): an almost clear fill + a thin bright rim
local function flat(name, parent, round)
	local p = part(name, parent)
	p.Size = Vector3.new(2, 0.05, 2)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Face"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 20
	sg.LightInfluence = 0
	sg.AlwaysOnTop = false
	sg.Adornee = p
	sg.Enabled = false
	sg.Parent = p
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0.5, 0.5)
	fill.Position = UDim2.fromScale(0.5, 0.5)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = WHITE
	fill.BackgroundTransparency = 0.9
	fill.BorderSizePixel = 0
	fill.Parent = sg
	local c = Instance.new("UICorner") c.CornerRadius = round and UDim.new(0.5, 0) or UDim.new(0, 10) c.Parent = fill
	local rim = Instance.new("UIStroke")
	rim.Name = "Rim"
	rim.Color = WHITE
	rim.Thickness = 3
	rim.Transparency = 0.1
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = fill
	return { part = p, sg = sg, fill = fill, rim = rim }
end

-- A normally hidden pool is detached, not destroyed. Validate every retained node before reusing it.
-- Only detached pools need the full check; the active-frame fast path stays unchanged.
local function detachedPoolIntact(v)
	if not v.poolNodes or #v.folder:GetDescendants() ~= #v.poolNodes then return false end
	for _, node in ipairs(v.poolNodes) do
		if node[1].Parent ~= node[2] then return false end
	end
	return true
end
local function build()
	if vis and vis.dots[1] and vis.dots[1].Parent == vis.folder
		and (vis.folder.Parent ~= nil or detachedPoolIntact(vis)) then return vis end
	if vis and vis.folder then pcall(function() vis.folder:Destroy() end) end
	local folder = Instance.new("Folder")
	folder.Name = "SOPAimIndicator"
	local dots = {}
	for i = 1, MAX_DOTS do
		local p = part("Dot" .. i, folder, Enum.PartType.Ball)
		p.Material = Enum.Material.Neon
		p.Color = WHITE
		p.Size = Vector3.new(CFG.dotSize, CFG.dotSize, CFG.dotSize)
		p.CFrame = CFrame.new(0, -1e4, 0)
		dots[i] = p
	end
	local hit = part("HitDot", folder, Enum.PartType.Ball)
	hit.Material = Enum.Material.Neon
	hit.Color = WHITE
	hit.Size = Vector3.new(CFG.hitDot, CFG.hitDot, CFG.hitDot)
	hit.CFrame = CFrame.new(0, -1e4, 0)
	local edges = {}
	for i = 1, 2 do edges[i] = flat("ConeEdge" .. i, folder, false) end
	vis = { folder = folder, dots = dots, hit = hit, disc = flat("Disc", folder, true), bar = flat("Bar", folder, false), edges = edges, nDots = 0 }
	vis.poolNodes = {}
	for _, node in ipairs(folder:GetDescendants()) do table.insert(vis.poolNodes, { node, node.Parent }) end
	return vis
end

local function hideFlat(f) f.sg.Enabled = false f.part.CFrame = CFrame.new(0, -1e4, 0) end
local function hideAll(v)
	for i = 1, v.nDots do v.dots[i].Transparency = 1 v.dots[i].CFrame = CFrame.new(0, -1e4, 0) end
	v.nDots = 0
	v.hit.Transparency = 1
	hideFlat(v.disc) hideFlat(v.bar)
	for _, e in ipairs(v.edges) do hideFlat(e) end
end

function Ind.hide()
 Line.hide("shared")
	if vis and vis.folder.Parent then
		hideAll(vis)
		vis.folder.Parent = nil
	end
end

local function show()
	local v = build()
	local cam = Workspace.CurrentCamera
	if cam and v.folder.Parent ~= cam then v.folder.Parent = cam end
	return v
end

local function colorOf(spec, full) return full and (spec.fullColor or AimCore.GOLD or WHITE) or (spec.color or WHITE) end

-- a flat outline lying on a surface: centre, normal, size (studs: X across, Z along), forward (along)
local function lay(f, pos, normal, sx, sz, fwd, color, fillT)
	local n = (normal and normal.Magnitude > 0.1) and normal.Unit or Vector3.new(0, 1, 0)
	local along = fwd and (fwd - n * fwd:Dot(n)) or Vector3.new(0, 0, -1)
	if along.Magnitude < 1e-3 then along = n:Cross(Vector3.new(1, 0, 0)) end
	if along.Magnitude < 1e-3 then along = Vector3.new(0, 0, -1) end
	along = along.Unit
	local right = along:Cross(n).Unit
	f.part.Size = Vector3.new(math.max(sx, 0.1), 0.05, math.max(sz, 0.1))
	f.part.CFrame = CFrame.fromMatrix(pos + n * 0.08, right, n, -along)
	f.fill.BackgroundColor3 = color
	f.fill.BackgroundTransparency = fillT or 0.9
	f.rim.Color = color
	f.rim.Thickness = 3
	f.sg.Enabled = true
end

-- dots every CFG.dotSpacing studs along a polyline (fading a little toward the end)
local function dotsAlong(v, pts, col, full)
 if Line.on() then
  for i=1,v.nDots do v.dots[i].Transparency=1 end
  v.nDots=0;Line.draw("shared",pts,col);return
 end
 Line.hide("shared")
	local n = 0
	if pts and #pts >= 2 then
		local spacing = CFG.dotSpacing or 1.6
		local acc = spacing * 0.6 -- the first dot sits a little ahead of the hand
		local total = 0
		for i = 2, #pts do total += (pts[i] - pts[i - 1]).Magnitude end
		local walked = 0
		for i = 2, #pts do
			local a, b = pts[i - 1], pts[i]
			local seg = (b - a).Magnitude
			while seg > 1e-4 and acc <= seg and n < MAX_DOTS do
				local p = a + (b - a) * (acc / seg)
				n += 1
				local dot = v.dots[n]
				local k = total > 0 and (walked + acc) / total or 0
				dot.Color = col
				dot.Size = Vector3.new(CFG.dotSize, CFG.dotSize, CFG.dotSize) * (full and 1.15 or 1)
				dot.Transparency = 0.1 + 0.45 * k
				dot.CFrame = CFrame.new(p)
				acc += spacing
			end
			acc -= seg
			walked += seg
		end
	end
	for i = n + 1, v.nDots do v.dots[i].Transparency = 1 v.dots[i].CFrame = CFrame.new(0, -1e4, 0) end
	v.nDots = n
end

-- samples a Ballistics path to its first hit (or its life): returns points, hitPos, hitNormal, hitInst
function Ind.samplePath(origin, v0, gravity, life, params, proj)
	local pts = { origin }
 local hitWater=false
	local cast = function(a, b)
		local r = Workspace:Raycast(a, b - a, params)
		if r then hitWater=AimFeel.water(r.Material,r.Instance); return r.Position, r.Instance, r.Normal end
		return nil
	end
	local t1, hitPos, hitInst, normal
	if proj and proj.path then
		local T = Ballistics.pathLife(proj, v0)
		local prev = origin
		for i = 1, 30 do
			local p = Ballistics.pathPos(proj, origin, v0, T * i / 30)
			local hp, hi, hn = cast(prev, p)
			if hp then table.insert(pts, hp) return pts, hp, hn, hi, hitWater end
			table.insert(pts, p)
			prev = p
		end
		return pts, nil, nil, nil
	end
	t1, hitPos, hitInst, normal = Ballistics.trace(origin, v0, gravity, life or 3, 1 / 30, cast)
	local steps = math.clamp(math.ceil(t1 * 30), 2, 120)
	for i = 1, steps do
		table.insert(pts, Ballistics.position(origin, v0, gravity, t1 * i / steps))
	end
	if hitInst then pts[#pts] = hitPos end
	return pts, hitInst and hitPos or nil, normal, hitInst, hitWater
end

-- one call for another script's thrown item: traces + draws the dotted arc and the landing ring
function Ind.drawArc(spec, origin, v0, gravity, life, full, params)
	if not params then
		params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ex = {}
		local lp = game:GetService("Players").LocalPlayer
		if lp and lp.Character then table.insert(ex, lp.Character) end
		if Workspace.CurrentCamera then table.insert(ex, Workspace.CurrentCamera) end
		params.FilterDescendantsInstances = ex
		params.IgnoreWater = false
	end
	local pts, hitPos, n, hitInst, water = Ind.samplePath(origin, v0, gravity, life, params)
	local flatDir = Vector3.new(v0.X, 0, v0.Z)
	Ind.draw(spec, { origin = origin, points = pts, hitPos = hitPos, hitNormal = n or Vector3.new(0, 1, 0), full = full, water=water, hitInst=hitInst,
		look = flatDir.Magnitude > 0.05 and flatDir.Unit or nil })
	return hitPos
end

function Ind.draw(spec, d)
	local v = show()
	local col = WHITE -- thin reference line and footprints, no full-charge recolor
	local t = spec.type
	if AimCore.LEGACY and AimCore.LEGACY[t] then t = AimCore.LEGACY[t] end
	hideFlat(v.disc) hideFlat(v.bar)
	for _, e in ipairs(v.edges) do hideFlat(e) end
	v.hit.Transparency = 1
	if t == "crosshair" then
		dotsAlong(v, Line.on() and d.points or nil, col, d.full)
		if d.hitPos then
			v.hit.Color = col
			v.hit.Transparency = 0.15
			v.hit.CFrame = CFrame.new(d.hitPos + ((d.hitNormal and d.hitNormal.Magnitude > 0.1) and d.hitNormal.Unit * 0.1 or Vector3.zero))
		end
		return
	end
	if t == "arc" or t == "wall" or t == "path" then
		dotsAlong(v, d.points, col, d.full)
		local endPos = d.hitPos or (d.points and d.points[#d.points])
		if endPos then
			local fwd = d.look or Vector3.new(0, 0, -1)
			if d.origin then
				local f = Vector3.new(endPos.X - d.origin.X, 0, endPos.Z - d.origin.Z)
				if f.Magnitude > 0.1 then fwd = f.Unit end
			end
			local r = spec.radius or 1.6
			-- the landing ring is a footprint: it lies on the floor it lands on (a wall hit = a level ring at the hit point)
			local normal = (d.hitPos and d.hitNormal and d.hitNormal.Y > 0.5) and d.hitNormal or Vector3.new(0, 1, 0)
			local ringCol=AimFeel.on() and d.water and Color3.fromRGB(255,70,70) or col
            lay(v.disc, endPos, normal, r * 2, r * 2, fwd, ringCol, d.hitPos and 0.9 or 0.96)
			if t == "wall" then
				local len = spec.length or 8
				lay(v.bar, endPos, Vector3.new(0, 1, 0), len, 0.6, fwd, col, 0.88)
			end
		end
		return
	end
	dotsAlong(v, nil)
	local g = d.ground
	local look = d.look or Vector3.new(0, 0, -1)
	if not g then return end
	if t == "shortfat" or t == "dash" then
		local len = (t == "dash" and d.dashLen) or spec.length or 12
		lay(v.bar, g + look * (len / 2 + 0.5), Vector3.new(0, 1, 0), spec.width or 2, len, look, col, 0.92)
		if t == "dash" then
			local r = spec.radius or 4
			lay(v.disc, g + look * (len + 0.5), Vector3.new(0, 1, 0), r * 2, r * 2, look, col, 0.9)
		end
	elseif t == "ring" then
		local r = spec.radius or 8
		lay(v.disc, g, Vector3.new(0, 1, 0), r * 2, r * 2, look, col, 0.94)
	elseif t == "cone" then
		local half = math.rad((spec.angle or 30) / 2)
		local len = spec.length or 20
		local yaw = math.atan2(-look.X, -look.Z)
		local apex = g + look * 0.6
		for i, a in ipairs({ -half, half }) do
			local dir = Vector3.new(-math.sin(yaw + a), 0, -math.cos(yaw + a))
			lay(v.edges[i], apex + dir * (len / 2), Vector3.new(0, 1, 0), 0.2, len, dir, col, 0.2)
		end
	end
end

return Ind
````

## s0022-part-1

Path: `ReplicatedStorage/ItemSystem/AimInput.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `7951eb5df78db6d0a9c0fc8c4e8ffdba4bdde928dfd81eb9daa500e51e2473ec`.

````lua
-- AimInput (Tab, v196; v359 rework): how TOUCH and GAMEPAD players draw and fire the charge / throw items.
-- v359 (the owner, Oct 19: "too fidgety rn on mobile", "look at how Fortnite, Rivals and Roblox BedWars do it"): touch now aims like those
-- games - with the CROSSHAIR in the middle of the screen, never under your finger.
--   Before (v196): a finger held still on the world made the arc + ring follow that finger's exact pixel, with no smoothing and the
--   camera frozen; 1-2 px of finger wobble swung the landing ring by studs (tens of studs near a pillar edge, where the ray flips from
--   the pillar top to the sea), the aim point sat under your thumb, the v194 snap popped it onto anyone nearby, and any camera drag that
--   paused 0.16 s turned into a shot.
--   Now (touch):
--   * HOLD the ITEM button -> draw; DRAG that same thumb to aim (it turns the camera, smoothly); LET GO -> fire at the crosshair.
--   * HOLD a finger on the world (0.12 s, right side) -> draw; that finger keeps turning the camera at its normal speed;
--     LET GO -> fire at the crosshair.
--   * a quick TAP on the world -> a quick shot straight at the crosshair (Roblox's normal "tap to use").
--   * a finger that moves straight away is a normal camera drag and never fires; the joystick corner / buttons never aim.
--   Nov 2 2026: NO aim assist of any kind (no slowdown, no snap); the look speed while aiming is the same as normal (no low-pass).
-- Gamepad: R2 held = draw from the screen centre, release = fire; the right stick aims at its normal speed (no assist).
-- env: { uis, camera(), clock(), AimController, def(), active(), charging(), down(), up(), freeze(on), menuOpen(), drag(dx, dy) }
local AimInput = {}
AimInput.__index = AimInput
local AimCore = require(script.Parent:WaitForChild("AimCore"))
AimInput.HOLD_T = AimCore.CONFIG.touchHoldT -- 0.12 s (v196: 0.16)
AimInput.TAP_MOVE = AimCore.CONFIG.touchTapMove -- 10 px (v196: 18)
AimInput.ADOPT_T = 0.25 -- s: the ITEM button's own touch is the one that began this recently

function AimInput.new(env)
	local self = setmetatable({ env = env, conns = {}, phase = nil }, AimInput)
	local uis = env.uis
	table.insert(self.conns, uis.InputBegan:Connect(function(i, gp) self:began(i, gp) end))
	table.insert(self.conns, uis.InputChanged:Connect(function(i, gp) self:changed(i, gp) end))
	table.insert(self.conns, uis.InputEnded:Connect(function(i, gp) self:ended(i, gp) end))
	local function interrupt()
		if env.cancel then env.cancel() end
		self:reset()
	end
	table.insert(self.conns, uis.WindowFocusReleased:Connect(interrupt))
	table.insert(self.conns, uis.GamepadDisconnected:Connect(function(pad)
		if self.pad and self.padInput == pad then interrupt() end
	end))
	return self
end

local function isTouch(i) return i.UserInputType == Enum.UserInputType.Touch end
local function isFire(i) return i.KeyCode == Enum.KeyCode.ButtonR2 end
local function pos2(i) return Vector2.new(i.Position.X, i.Position.Y) end

-- the movement thumbstick lives bottom-left (dynamic or classic); a touch that starts there is never an aim
function AimInput:inStickZone(p)
	local cam = self.env.camera()
	local vp = cam and cam.ViewportSize
	if not vp then return false end
	return p.X < vp.X * 0.38 and p.Y > vp.Y * 0.4
end

-- the last world touch anyone made (target items use it so a tap on someone picks them)
function AimInput:recentTouch(maxAge)
	if self.lastTouch and self.env.clock() - self.lastTouchAt <= (maxAge or 0.6) then return self.lastTouch end
	return nil
end

function AimInput:began(i, gp)
	local env = self.env
	if isTouch(i) then
		local p = pos2(i)
		if gp then -- a touch on a button (the ITEM button among them): remember it, the ITEM press may adopt it for drag-aim
			self.gpTouch, self.gpTouchAt, self.gpTouchPos = i, env.clock(), p
			if self.wantAdopt and env.clock() - self.wantAdopt <= AimInput.ADOPT_T then self:adopt(i, p) end
			return
		end
		if self:inStickZone(p) then return end
		self.lastTouch, self.lastTouchAt = p, env.clock()
		if self.touch or self.btn or not env.active() then return end
		self.touch, self.p0, self.p, self.t0, self.phase = i, p, p, env.clock(), "pending"
	elseif isFire(i) then
		if self.pad or (env.menuOpen and env.menuOpen()) or not env.active() then return end
		self.pad = true
		self.padInput = i.UserInputType
		env.down()
	end
end

-- the ITEM button was pressed (ItemClient's _G.SOPItemInput on touch): its touch becomes the drag-to-aim thumb
function AimInput:buttonPressed()
	local env = self.env
	if self.gpTouch and env.clock() - (self.gpTouchAt or -1e9) <= AimInput.ADOPT_T then
		self:adopt(self.gpTouch, self.gpTouchPos)
	else
		self.wantAdopt = env.clock() -- the button can hear the touch before we do
	end
end
function AimInput:adopt(i, p)
	self.btn, self.btnLast, self.wantAdopt = i, p, nil
end

function AimInput:changed(i, _gp)
	if self.btn and i == self.btn then
		local p = pos2(i)
		local d = p - self.btnLast
		self.btnLast = p
		if self.env.drag and (math.abs(d.X) + math.abs(d.Y)) > 0 then self.env.drag(d.X, d.Y) end
		return
	end
	if i ~= self.touch or not self.touch then return end
	local p = pos2(i)
	self.p = p
	if self.phase == "pending" and (p - self.p0).Magnitude > AimInput.TAP_MOVE then
		self.phase = "drag" -- a camera drag: never fires
	end
end

-- every frame (ItemClient's RenderStepped): a finger held still long enough starts a draw (it keeps turning the camera)
function AimInput:step()
	local env = self.env
	if self.phase == "pending" and env.clock() - self.t0 >= AimInput.HOLD_T then
		if not env.active() then self:clearTouch() return end
		self.phase = "aim"
		env.down()
		if not env.charging() then
			self.phase = "dead" -- cooldown / not in a round: ItemClient already said why
		end
	end
end

function AimInput:clearTouch()
	self.touch, self.phase = nil, nil
end

function AimInput:ended(i, _gp)
	local env = self.env
	if self.btn and i == self.btn then
		self.btn, self.btnLast = nil, nil -- the button's own release fires (ItemClient onUp)
		return
	end
	if self.touch and i == self.touch then
		if self.phase == "pending" then -- a quick TAP: a quick shot straight at the crosshair
			if env.active() and (self.p - self.p0).Magnitude <= AimInput.TAP_MOVE then
				env.down()
				if env.charging() then env.up() end
			end
		elseif self.phase == "aim" then
			if env.charging() then env.up() end
		end
		self:clearTouch()
	elseif isFire(i) and self.pad then
		self.pad = false
		self.padInput = nil
		env.up()
	end
end

function AimInput:aiming() return self.phase == "aim" or self.btn ~= nil end

-- unequip / death / round end: let go of everything
function AimInput:reset()
	self:clearTouch()
	self.btn, self.btnLast, self.wantAdopt = nil, nil, nil
	self.pad = false
	self.padInput = nil
	self.gpTouch, self.gpTouchAt, self.gpTouchPos = nil, nil, nil
end

return AimInput
````

## s0023-part-1

Path: `ReplicatedStorage/ItemSystem/AssetIds.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `713c476d82967a31fe9ae93537d45d5a8c373d9b4d679e38ba37705bf21a1af7`.

````lua
-- Open Cloud Model asset ids. Paste this file into ReplicatedStorage.ItemSystem.AssetIds.
-- Each id is a Model. The loader calls InsertService:LoadAsset and takes the MeshPart inside it.
-- 0 means the tool stays on the procedural parts.
-- v1162: the 15 ids below are the brightened re-uploads (texture lift only, geometry unchanged). Left at 0: speed_soda, angel_wings, ice_wall, meteor_strike (no model), bubble_shield (weak model).
return {
	bonk_hammer = 140291049704183, -- v1162 brightened model; previous 126422002120031
	boom_blaster = 79131214107321, -- v1162 brightened model; previous 110118816648900
	punch_glove_gun = 88142936417191, -- v1162 brightened model; previous 94947882463166
	thunder_staff = 84726933230906, -- v1162 brightened model; previous 111131356780540
	stomp_boots = 95897612598471, -- v1162 brightened model; previous 72474491813129
	rocket_dash = 110893146071371, -- v1162 brightened model; previous 95674252333596
	grapple_hook = 80144532706367, -- v1162 brightened model; previous 84221015122453
	bounce_pad = 84738274537877, -- v1162 brightened model; previous 78988805859377
	blink_crystal = 115291296256975, -- v1162 brightened model; previous 97863725251465
	banana_peel = 102726058570974, -- v1162 brightened model; previous 90902320845898
	snap_trap = 75725016367681, -- v1162 brightened model; previous 91188450737821
	spring_mine = 94996838114755, -- v1162 brightened model; previous 89491372379008
	fake_item_box = 111018792295609, -- v1162 brightened model; previous 124305375730339
	giant_potion = 73822886254729, -- v1162 brightened model; previous 75362957903059
	bubble_shield = 0,
	speed_soda = 0,
	angel_wings = 0,
	ice_wall = 0,
	meteor_strike = 0,
	tornado_fan = 111910043152001, -- v1162 brightened model; previous 128716490919985
}
````

## s0024-part-1

Path: `ReplicatedStorage/ItemSystem/B1SwapRule.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `57f29ee24fa4685c13f661a9a4cc94abeb3aa2f8667b08a806724bfe488f50de`.

````lua
local function aimFeelOn()
 local v=game:GetService("ReplicatedStorage"):FindFirstChild("AimFeelNov12")
 return v and v:IsA("BoolValue") and v.Value==true
end
-- B1SwapRule (Tab, Nov 11 2026, item rehaul). ONE rule for "who will Swap trade places with", used by BOTH the server
-- (PillarItemsB1Server, the real decision) and the holder's aim preview (PillarItemsB1Client), so the ring you see is exactly
-- who the server lets you swap with. Code-review finding (Nov 10): the preview picked by its own looser rule (range + 20, no line
-- of sight, no shield or water check), so it could show a ring on someone the server then refused. Reproduced in the emulator
-- (files/game/overnight-nov11/items/review_repro_before_fix.txt) before this fix.
-- pick(origin, dir, range, o) -> target model or nil, reason ("ok" | "none" | "blocked" | "shielded" | "water"), the candidate
--   o.exclude   = the swapper's character (never picked)
--   o.raycast   = function(from, vector) -> hit or nil (the caller's own Exclude params: characters, bots, item folders)
--   o.assist    = cone widening per stud (0.06 players, 0.12 bots: bots aim with their whole body)
--   o.waterY    = the current flood line (Y); o.myY = the swapper's own root Y
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local R = {}
R.SHIELD_NAME = "SOPShield"
-- the same test as CombatUtil.isProtected (every input here replicates: the ForceField and the attributes)
-- Nov 12: the OG Shield's forward barrier stops a Swap aimed at its FRONT (same test as CombatUtil.barrierBlocks; inputs replicate)
function R.barrierBlocks(model, fromPos)
	if typeof(model) ~= "Instance" or typeof(fromPos) ~= "Vector3" or model:GetAttribute("SOPBarrierUp") ~= true then return false end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local v = fromPos - root.Position
	local flat = Vector3.new(v.X, 0, v.Z)
	local d = flat.Magnitude
	if d < 3.0 or math.abs(v.Y) > d * 1.6 + 3 then return false end
	local lv = root.CFrame.LookVector
	local f = Vector3.new(lv.X, 0, lv.Z)
	if f.Magnitude < 0.05 then return false end
	return f.Unit:Dot(flat / d) >= math.cos(math.rad(62))
end
function R.isProtected(model, fromPos)
	if not model then return false end
	if fromPos ~= nil and R.barrierBlocks(model, fromPos) then return true end
	if model:FindFirstChild(R.SHIELD_NAME) then return true end
	if model:GetAttribute("SlothImmune") or model:GetAttribute("BellyFlopAir") or model:GetAttribute("PhantomPhase") then return true end
	-- Nov 11 rehaul: a Ghost Cape user can't be swapped either (attribute is a server-time number)
	local gh = model:GetAttribute("R11GhostUntil")
	if type(gh) == "number" and gh > workspace:GetServerTimeNow() then return true end
	local p = Players:GetPlayerFromCharacter(model)
	if p and p:GetAttribute("SlothImmune") then return true end
	return false
end
-- the fighters that can be swapped with: the same list as CombatUtil.getTargets (players in the round + bots, alive)
function R.candidates(exclude)
	local out = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local ch = pl.Character
		if ch and ch ~= exclude and pl:GetAttribute("InRound") then table.insert(out, ch) end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do if m:IsA("Model") and m ~= exclude then table.insert(out, m) end end end
	local res = {}
	for _, m in ipairs(out) do
		local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
		local h = m:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 then table.insert(res, { model = m, root = r }) end
	end
	return res
end
-- the flood line, the same maths as PillarExtrasServer.waterY (KillPlane - 1, never under the sea level 0)
function R.waterY()
	if Workspace:GetAttribute("SOPWaterPct") == nil then return 0 end
	local wc = Workspace:FindFirstChild("WaterController", true)
	local kp = wc and wc:FindFirstChild("KillPlane", true) or Workspace:FindFirstChild("KillPlane", true)
	if kp and kp:IsA("BasePart") then return math.max(0, kp.Position.Y - 1) end
	return 0
end
function R.pick(origin, dir, range, o)
	o = o or {}
	local assist = o.assist or 0.06
 local strict=aimFeelOn() and assist<.1
	local list = o.list or R.candidates(o.exclude)
	local best, bs = nil, math.huge
	for _, e in ipairs(list) do
		local v = e.root.Position - origin
		local along = v:Dot(dir)
		if along > 2 and along < range then
			local perp = (v - dir * along).Magnitude
			if perp <= (strict and 2.5 or 3.5 + along * assist) then
				local s = strict and along or (perp / math.max(along, 1) + along * 0.0015)
				if s < bs then
					local hit = o.raycast and o.raycast(origin, v) or nil
					if not hit then best, bs = e, s end
				end
			end
		end
	end
	if not best then return nil, "none", nil end
	if R.isProtected(best.model, origin) then return nil, "shielded", best end
	local wy = o.waterY or 0
	if best.root.Position.Y < wy + 2 or (o.myY and o.myY < wy + 2) then return nil, "water", best end
	return best, "ok", best
end
return R
````

## s0025-part-1

Path: `ReplicatedStorage/ItemSystem/Ballistics.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `64cdb8c8ac8abee9f13ae25629d0dd15bb327cd1e26548d4f75dc918455fea9a`.

````lua
-- Ballistics (Tab, v96 item overhaul): the ONE projectile path every ranged item uses, shared by the server
-- (authoritative hits), the client aim arc and the client projectile visuals, so what you see is what flies.
-- Path: p(t) = origin + v0*t + 0.5*g*t^2 with g = (0, -gravity, 0) (each item picks its own lighter gravity).
local Ballistics = {}

function Ballistics.position(origin: Vector3, v0: Vector3, gravity: number, t: number): Vector3
	return origin + v0 * t + Vector3.new(0, -0.5 * gravity * t * t, 0)
end

function Ballistics.velocity(v0: Vector3, gravity: number, t: number): Vector3
	return v0 + Vector3.new(0, -gravity * t, 0)
end

-- speed for a charge 0..1 (eased so a half draw is clearly weaker than a full one)
function Ballistics.speedFor(proj, charge: number): number
	local c = math.clamp(charge, 0, 1)
	return proj.speedMin + (proj.speedMax - proj.speedMin) * (c ^ 0.85)
end

-- Exact Beam control points for the parabola from t=0 to t=t1 (a parabola is a quadratic Bezier; a Beam is a cubic one).
-- Returns curveSize0, curveSize1, cframe0, cframe1 (world CFrames for Attachment0/Attachment1 on an origin-aligned part).
function Ballistics.beamCurve(origin: Vector3, v0: Vector3, gravity: number, t1: number)
	local g = Vector3.new(0, -gravity, 0)
	local p3 = origin + v0 * t1 + g * (0.5 * t1 * t1)
	local v1 = v0 + g * t1
	local p1 = origin + v0 * (t1 / 3)
	local p2 = p3 - v1 * (t1 / 3)
	local curve0 = (p1 - origin).Magnitude
	local curve1 = (p2 - p3).Magnitude
	local b = p3 - origin
	if b.Magnitude < 1e-3 then b = Vector3.new(0, 0, -1) end
	b = b.Unit
	local r1 = (p1 - origin)
	r1 = r1.Magnitude > 1e-4 and r1.Unit or b
	local r2 = (p2 - p3)
	r2 = r2.Magnitude > 1e-4 and r2.Unit or -b
	local u1 = r1:Cross(b)
	if u1.Magnitude < 1e-4 then u1 = Vector3.new(0, 1, 0):Cross(r1) end
	if u1.Magnitude < 1e-4 then u1 = Vector3.new(1, 0, 0) end
	u1 = u1.Unit
	local u2 = r2:Cross(b)
	if u2.Magnitude < 1e-4 then u2 = u1 end
	u2 = u2.Unit
	local b1 = u1:Cross(r1).Unit
	local b2 = u2:Cross(r2).Unit
	local cf0 = CFrame.fromMatrix(origin, r1, u1, b1)
	local cf1 = CFrame.fromMatrix(p3, r2, u2, b2)
	return curve0, -curve1, cf0, cf1
end

-- Walk the path in small steps with a cast function cast(from, to) -> (hitPos, hitInstance, normal) | nil.
-- Returns hitTime, hitPos, hitInstance, normal (hitTime = maxTime and nil instance when nothing was hit).
function Ballistics.trace(origin: Vector3, v0: Vector3, gravity: number, maxTime: number, step: number, cast)
	local t, prev = 0, origin
	while t < maxTime do
		local nt = math.min(t + step, maxTime)
		local p = Ballistics.position(origin, v0, gravity, nt)
		local hitPos, inst, normal = cast(prev, p)
		if hitPos then
			local seg = (p - prev).Magnitude
			local frac = seg > 1e-4 and math.clamp((hitPos - prev).Magnitude / seg, 0, 1) or 0
			return t + (nt - t) * frac, hitPos, inst, normal
		end
		prev, t = p, nt
	end
	return maxTime, prev, nil, nil
end

-- Launch direction (unit) from origin to hit target with speed under gravity. Picks the low arc.
-- Returns nil when the target is out of reach at that speed.
function Ballistics.solve(origin: Vector3, target: Vector3, speed: number, gravity: number, high: boolean?)
	local d = target - origin
	local flat = Vector3.new(d.X, 0, d.Z)
	local x = flat.Magnitude
	local y = d.Y
	if x < 1e-3 then return (y >= 0 and Vector3.new(0, 1, 0) or Vector3.new(0, -1, 0)) end
	if gravity <= 1e-3 then return d.Unit end -- v194: no gravity = a straight line (the old formula divided 0 by 0)
	local v2 = speed * speed
	local disc = v2 * v2 - gravity * (gravity * x * x + 2 * y * v2)
	if disc < 0 then return nil end
	local root = math.sqrt(disc)
	local tanA = high and (v2 + root) / (gravity * x) or (v2 - root) / (gravity * x)
	local ang = math.atan(tanA)
	local f = flat.Unit
	return (f * math.cos(ang) + Vector3.new(0, math.sin(ang), 0)).Unit
end

-- ===== v194 aim (the owner: guns + bows hit where you aim, thrown things drop) =====
-- The launch direction for a shot from origin toward the aimed point. Before v194 every item flew straight AT the
-- aimed point and gravity pulled it down, so everything landed low. Now each item's proj.assist (Defs.Ballistics)
-- says how much of that drop the launch corrects: the elevation is blended from the straight line (assist 0) to the
-- exact solve that passes through the point (assist 1). Out of reach: the max-distance throw toward it, blended the
-- same way. Gravity 0 (guns, rockets, magic bolts): the straight line itself, exact.
local function elevDir(flat: Vector3, e: number): Vector3
	return (flat * math.cos(e) + Vector3.new(0, math.sin(e), 0)).Unit
end
function Ballistics.aimDir(proj, origin: Vector3, target: Vector3, speed: number, assistOverride: number?): Vector3?
	local d = target - origin
	if d.Magnitude < 1e-3 then return nil end
	local straight = d.Unit
	local g = proj.gravity or 0
	local a = assistOverride or proj.assist
	if a == nil then a = 1 end
	if proj.path or g <= 1e-3 or a <= 0 then return straight end
	local flat = Vector3.new(d.X, 0, d.Z)
	local x = flat.Magnitude
	if x < 0.5 then return straight end
	flat = flat / x
	local e0 = math.atan2(d.Y, x)
	local sol = Ballistics.solve(origin, target, speed, g, proj.arc == "high")
	local e1 = sol and math.asin(math.clamp(sol.Y, -1, 1)) or (math.pi / 4 + e0 / 2)
	local e = e0 + a * (e1 - e0)
	return elevDir(flat, math.clamp(e, -1.45, 1.45))
end

-- Bots use the same table but aim like a beginner: they aim at the body (where the shot should land) and guess the
-- lead themselves. lead = how much of the drop they correct (1 = perfect); jitter is added by the caller.
function Ballistics.botDir(proj, origin: Vector3, target: Vector3, speed: number, lead: number): Vector3?
	local g = proj.gravity or 0
	if proj.path or g <= 1e-3 then return Ballistics.aimDir(proj, origin, target, speed) end
	return Ballistics.aimDir(proj, origin, target, speed, math.clamp(lead, 0, 1.15))
end

-- rotate a direction by yaw/pitch errors in degrees (bot aim error). Explicit yaw/pitch (no CFrame.lookAt: its
-- straight-along-Z case is degenerate in some runtimes).
function Ballistics.jitter(dir: Vector3, yawDeg: number, pitchDeg: number): Vector3
	if dir.Magnitude < 1e-6 then return dir end
	local u = dir.Unit
	local yaw = math.atan2(-u.X, -u.Z)
	local pitch = math.asin(math.clamp(u.Y, -1, 1))
	return CFrame.fromEulerAnglesYXZ(math.clamp(pitch + math.rad(pitchDeg), -1.55, 1.55), yaw + math.rad(yawDeg), 0).LookVector
end

-- ===== v107 Boomerang path (shared by the server hits, the aim preview and every client's visual) =====
-- v0's direction is where it's thrown and its LENGTH is how far out it goes (R studs). It curves out to the thrower's
-- right and swings back on a wider line (a teardrop), landing back on the throw spot at t = boomerangTime(R).
local G_PEAK = 0.5785 -- max of f*sin(pi f) on 0..1 (at f ~ 0.645)
function Ballistics.boomerangTime(R: number): number
	return 0.75 + R * 0.018
end
function Ballistics.boomerangPos(origin: Vector3, v0: Vector3, bulge: number, t: number): Vector3
	local R = v0.Magnitude
	local T = Ballistics.boomerangTime(R)
	local f = math.clamp(t / T, 0, 1)
	local d = R > 1e-3 and v0 / R or Vector3.new(0, 0, -1)
	local flat = Vector3.new(d.X, 0, d.Z)
	if flat.Magnitude < 1e-3 then flat = Vector3.new(0, 0, -1) end
	flat = flat.Unit
	local dy = math.clamp(d.Y, -0.35, 0.35)
	local right = Vector3.new(-flat.Z, 0, flat.X)
	local s = math.sin(math.pi * f)
	return origin + (flat + Vector3.new(0, dy, 0)) * (R * s) + right * (bulge * f * s / G_PEAK)
end

-- one entry point for any item's path: the parabola for most things, the boomerang loop for path = "boomerang"
function Ballistics.pathPos(proj, origin: Vector3, v0: Vector3, t: number): Vector3
	if proj.path == "boomerang" then return Ballistics.boomerangPos(origin, v0, proj.bulge or 6, t) end
	return Ballistics.position(origin, v0, proj.gravity, t)
end
function Ballistics.pathVel(proj, origin: Vector3, v0: Vector3, t: number): Vector3
	if proj.path == "boomerang" then
		local h = 1 / 120
		local a = Ballistics.boomerangPos(origin, v0, proj.bulge or 6, math.max(0, t - h))
		local b = Ballistics.boomerangPos(origin, v0, proj.bulge or 6, t + h)
		return (b - a) / (2 * h)
	end
	return Ballistics.velocity(v0, proj.gravity, t)
end
function Ballistics.pathLife(proj, v0: Vector3): number
	if proj.path == "boomerang" then return Ballistics.boomerangTime(v0.Magnitude) end
	return proj.life or 3
end

return Ballistics
````

## s0026-part-1

Path: `ReplicatedStorage/ItemSystem/CollapseCue.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `3784a9a94e08b1440979c6c885768da552db200439bb7a87317406ac81e821d1`.

````lua
-- Presentation only. Collapse protection is not water/combat safety or a travel route.
local M={COLOR=Color3.fromRGB(237,184,104)}
function M.active(inRound,pct,startsAt,untilPct,protected,collapsing,collapsed)
 return inRound==true and type(pct)=="number" and type(startsAt)=="number" and type(untilPct)=="number"
  and pct>=startsAt and pct<untilPct and protected==true and collapsing~=true and collapsed~=true
end
function M.label(untilPct)
 return "COLLAPSE DELAYED",("UNTIL %g%% WATER  |  WATER STILL RISES"):format(untilPct)
end
function M.segments(size)
 local out={}
 local x,z=math.max(1,size.X*.5-.8),math.max(1,size.Z*.5-.8)
 local span=math.min(6,x*.35,z*.35)
 for _,sx in ipairs({-1,1})do for _,sz in ipairs({-1,1})do
  table.insert(out,{position=Vector3.new(sx*(x-span*.5),size.Y*.5+.10,sz*z),size=Vector3.new(span,.12,.22)})
  table.insert(out,{position=Vector3.new(sx*x,size.Y*.5+.10,sz*(z-span*.5)),size=Vector3.new(.22,.12,span)})
 end end
 return out
end
return M
````

## s0027-part-1

Path: `ReplicatedStorage/ItemSystem/CombatPressBuffer.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `83acefee7635e59557aa9739ec449be849d584f5743f4f5d5bb454936d1bdda9`.

````lua
-- One late click, not held auto-fire. Does not change server cooldowns or choose aim.
local M={WINDOW=0.12,GRACE=0.08}
local allowed={R20_BonkHammer=true,R20_StompBoots=true}
function M.request(state,context,at,deadline)
 if not(context and allowed[context.id])then return false end
 local left=deadline-at
 if left<=0 or left>M.WINDOW+1e-6 then return false end
 -- Repeated clicks cannot extend the first click's lifetime or queue several attacks.
 if not state.pending then state.pending={context=context,deadline=deadline,expires=deadline+M.GRACE}end
 return true
end
function M.clear(state)state.pending=nil end
function M.take(state,context,at,deadline,valid)
 local pending=state.pending
 if not pending then return false end
 if pending.context~=context or not valid or at>pending.expires or deadline>pending.deadline+0.001 then
  state.pending=nil;return false
 end
 if at<deadline then return false end
 state.pending=nil
 return true
end
return M
````

## s0028-part-1

Path: `ReplicatedStorage/ItemSystem/DeployablePlacement.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `9ce7e1b49f36978443aaf26bda84ac09f320054b8477bc4f3992c889f887e3a5`.

````lua
-- Existing server placement numbers, shared with the advisory client preview.
-- The ring describes activation range, not the separate Fake Item Box blast.
local M={}
local specs={
 r20_bounce={ahead=3,fallback=3,up=4,depth=14},
 r20_banana={ahead=3,fallback=3,up=4,depth=14},
 r20_spring={ahead=3.2,fallback=3,up=4,depth=14},
 r20_fake={ahead=3.5,fallback=3.5,up=4,depth=14},
}
function M.radius(mech,card)
 card=card or {}
 if mech=="r20_bounce"then return math.max(card.radius or 4.5,5)
 elseif mech=="r20_banana"then return math.max(card.radius or 2.4,4.2)
 elseif mech=="r20_spring"then return math.max(card.trig or 2.6,4.5)
 elseif mech=="r20_fake"then return 4.6 end
end
function M.plan(mech,rootPosition,look,raycast)
 local spec=specs[mech]
 if not spec then return nil end
 local origin=rootPosition+look*spec.ahead+Vector3.new(0,spec.up,0)
 local ground=raycast(origin,Vector3.new(0,-spec.depth,0))
 return ground and ground.Position or(rootPosition+look*spec.fallback),ground
end
return M
````

## s0029-part-1

Path: `ReplicatedStorage/ItemSystem/DeployableSupport.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `c9b389191b1c306dcd1d31074176563c10db67286c25d9cd4d864095c7f3e442`.

````lua
-- Shared support identity for placed roster props and their trigger positions.
-- Terrain/no-hit placements retain their existing fixed-world fallback.
local M = {}
function M.capture(support, position, cframe)
 if not support or not support.Parent or not support:IsA("BasePart") then return nil end
 return {part=support, position=support.CFrame:PointToObjectSpace(position), cframe=support.CFrame:ToObjectSpace(cframe)}
end
function M.resolve(binding)
 local support=binding and binding.part
 if not support or not support.Parent or not support.CanCollide then return nil end
 local ancestor=support.Parent
 while ancestor do
  -- Warning motion is still playable. Retire only after collapse/collision loss.
  if ancestor:IsA("Model") and ancestor:GetAttribute("SOPCollapsed")==true then return nil end
  ancestor=ancestor.Parent
 end
 return support.CFrame:PointToWorldSpace(binding.position),support.CFrame*binding.cframe
end
function M.step(record)
 if not record.support then return true end
 local pos,cf=M.resolve(record.support)
 local part=record.part
 if not pos or not part or not part.Parent then return false end
 local delta=cf*part.CFrame:Inverse()
 -- Decal carriers/attached anchored art must move with the same prop, not trail behind it.
 for _,child in ipairs(part:GetDescendants())do
  if child:IsA("BasePart")then child.CFrame=delta*child.CFrame end
 end
 part.CFrame=cf
 record.pos=pos
 return true
end
return M
````

## s0030-part-1

Path: `ReplicatedStorage/ItemSystem/EnabledItems.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `b125b3700469ba5d27b6ac9cba936e31d5346a28a5a269180bd74f41910ec0a5`.

````lua
-- EnabledItems. The single switch for which round items exist in the game.
-- the owner (Nov 15 2026): only the 15 AI-model items may exist; every other source stays off until it gets a real model.
-- ALL = false  -> only ENABLED slugs (plus the starter Sword) can be rolled, looted, dropped, granted or held.
-- ALL = true   -> the gate does nothing and every old pool comes back exactly as before.
-- To re-enable one item later add its slug to ENABLED. Nothing is deleted: gated Tools are parked in
-- ServerStorage.ItemGate_Disabled and their code is untouched.
local M = {}

M.ALL = false

M.ENABLED = {
	stomp_boots = true,
	bonk_hammer = true,
	boom_blaster = true,
	punch_glove_gun = true,
	thunder_staff = true,
	rocket_dash = true,
	grapple_hook = true,
	bounce_pad = true,
	blink_crystal = true,
	banana_peel = true,
	snap_trap = true,
	spring_mine = true,
	fake_item_box = true,
	giant_potion = true,
	tornado_fan = true,
	-- Off until each has a real model: speed_soda, angel_wings, ice_wall, meteor_strike, bubble_shield.
}

function M.isEnabled(slug)
	if M.ALL then
		return true
	end
	return type(slug) == "string" and M.ENABLED[slug] == true
end

return M
````

## s0031-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Combat.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5b8c97bdcd17d55296eaefeaea1f3c08800cab2c5879b75440814b23851775ad`.

````lua
-- ExtraDefs_Combat (overnight job B, lane itemsC, Nov 2 2026): NEW combat + unique items, registered through ItemDefs' ExtraDefs
-- hook exactly like the in-file blocks (Items, ByTool, Order, ShortDesc). They run in the lab framework: kind = "lab", v2 = true,
-- so ItemHandler.perform gates them (round, GO!, frozen, silenced ...) and LabItemsServer.perform hands them to the handlers
-- that ServerScriptService.CombatItemsServer adds (lab.mech). Input/aim/FX: StarterPlayerScripts.CombatItemsClient.
-- Every push goes through ItemHandler.push (protection, parry, kill credit, the game's knockback formula). Never the owner.
-- Numbers sit against the v360-v363 roster: nothing over the Longbow's 50; Epic = 1 use or a 3-use slam; Rare = 2-3 uses.
return function(Defs)
	local C = Color3.fromRGB
	local NEW = {
		-- SHOCKWAVE DRUM (Rare): bang it and a ground shockwave rolls out from your feet to 18 studs (reaches the next pillar).
		-- Anyone standing on the ground when it passes is knocked away from you; JUMP over it to dodge. Weaker than the
		-- Slam Hammer (8 studs, every side, 38) but much bigger and readable.
		ShockwaveDrum = {
			tool = "Shockwave Drum", icon = "rbxassetid://128452959619124", kind = "lab", v2 = true, uses = 3, cooldown = 1.8,
			action = "act_slam", ui = { action = "act_slam", rarity = "Rare", verb = "bang it: a shockwave rolls out, jump to dodge" },
			color = C(255, 70, 90),
			desc = "Bang the drum: a shockwave rolls out along the ground up to 18 studs, even onto the next pillar. Everyone standing on the ground when it passes is knocked away. Jump over it to dodge! 3 bangs.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cdrum", delay = 0.12, radius = 18, speed = 34, dy = 5, groundGap = 4.2,
				knockNear = 30, knockFar = 18, lift = 0.4, cooldown = 1.8 },
			bot = { use = "melee", range = 13 },
		},
		-- ANVIL DROP (Rare): point at a spot (up to 45 studs, the crosshair's ground point); a shadow marks it for 0.85 s, then an
		-- anvil SLAMS down. Inside 5.5 studs: knocked away hard (38); out to 8 studs: a shove (20). Everyone sees the shadow.
		AnvilDrop = {
			tool = "Anvil Drop", icon = "rbxassetid://77031944418643", kind = "lab", v2 = true, uses = 2, cooldown = 1.4,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "aim at a spot: an anvil drops there" },
			color = C(120, 130, 150),
			desc = "Aim at a spot and click: a shadow marks it, then an anvil SLAMS down there and knocks everyone under it away. Everyone can see the shadow, so time it! 2 anvils.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "canvil", range = 45, delay = 0.85, radius = 5.5, outer = 8, height = 9,
				knock = 38, lift = 0.55, shove = 20, shoveLift = 0.3, cooldown = 1.4 },
			bot = { use = "melee", range = 38 },
		},
		-- TORNADO JAR (Epic): uncork it and a tornado spins out the way you aim, 12 studs/s for 3.6 s (~43 studs), over gaps too.
		-- Whoever it touches is CAUGHT: sucked up and spun round the funnel for 0.9 s, then flung out the way it travels (34).
		-- Everyone it touches gets caught once. Slower than walking, so you can run from it; a Shield bounces it.
		TornadoJar = {
			tool = "Tornado Jar", icon = "rbxassetid://83854340558260", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_wind", ui = { action = "act_wind", rarity = "Epic", verb = "uncork a tornado that grabs and flings" },
			color = C(150, 205, 230),
			desc = "Uncork it: a tornado spins out the way you aim and drifts across the pillars for 3.6 s. It scoops up to 3 at a time - anyone it grabs gets spun around and FLUNG out the way it's going, and a just-flung rival can't be scooped again for a moment. You can outrun it. 1 jar.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "ctornado", ahead = 4, speed = 12, life = 3.6, radius = 4.5, height = 10, spinTime = 0.9, rise = 8,
				orbit = 2.6, spinRate = 10, knock = 34, lift = 0.5, cooldown = 1.0, grace = 1.6, maxCaught = 3 },
			bot = { use = "melee", range = 24 },
		},
		-- BOWLING BALL (Common, r2): roll it from your feet along the floor (30 studs/s, 1.5 s, hops a narrow gap); it knocks
		-- everyone it rolls into along its path (26). Jump over it. A Common counterpart to the Rubber Ball's bounces.
		BowlingBall = {
			tool = "Bowling Ball", icon = "rbxassetid://77804167140865", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "bowl it: it rolls and knocks everyone in its lane" },
			color = C(70, 60, 200),
			desc = "Bowl it along the ground: the ball rolls straight ahead, hops narrow gaps, and knocks over everyone in its lane. STRIKE! Jump over it to dodge. 2 balls.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cbowl", delay = 0.15, speed = 30, life = 1.5, ballR = 1.1, gapHop = 0.25, radius = 2.8, jumpClear = 4.5,
				knock = 26, lift = 0.3, cooldown = 1.2 },
			bot = { use = "melee", range = 22 },
		},
		-- KICK ME SIGN (Rare, r2): slap a sign on the fighter right in front of you (9 studs). For 7 s every hit on them
		-- knocks them 1.5x as far (ItemHandler's SOPMarked hook). The slap itself is just a tap. A whiff keeps the sign.
		KickMeSign = {
			tool = "Kick Me Sign", icon = "rbxassetid://97536619099157", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_sword", ui = { action = "act_sword", rarity = "Rare", verb = "slap it on someone: they fly 1.5x as far" },
			color = C(230, 190, 120),
			desc = "Slap the sign on whoever is right in front of you. For 7 seconds their first BIG hit sends them 1.5x as far and knocks the sign off. Everyone can see it. Miss and you keep the sign.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabSwordSlash" } },
			sounds = { equip = "Equip" },
			lab = { mech = "ckickme", reach = 9, width = 3, cone = 0.45, tap = 8, duration = 7, mult = 1.5, strongMin = 30, missCd = 0.5, cooldown = 1.0 },
			bot = { use = "melee", range = 8 },
		},
		-- IRON ANCHOR (Rare, r2): drop anchor: for 6 s you are HEAVY. Knockback on you x0.4 (ItemHandler's SOPKnockResist
		-- hook, like the old Golden Apple), but you walk 25 % slower. A save for a tight spot, not a weapon.
		IronAnchor = {
			tool = "Iron Anchor", icon = "rbxassetid://95988324333929", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_slam", ui = { action = "act_slam", rarity = "Rare", verb = "drop anchor: 6 s heavy, hard to knock off" },
			color = C(95, 105, 125),
			desc = "Drop anchor: for 6 seconds you're HEAVY. Every hit on you only moves you 40% as far, but you walk a bit slower. 1 anchor.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "canchor", duration = 6, resist = 0.4, slow = 0.75, cooldown = 1.0 },
			bot = { use = "self" },
		},
		-- LIFE BUOY (Epic, r2): put it on; for 25 s the first real fall off a pillar (well below where you last stood, falling
		-- fast, nothing under you) is caught: the buoy lifts you up the pillar's side and onto the nearest top. One save.
		LifeBuoy = {
			tool = "Life Buoy", icon = "rbxassetid://81597652604465", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Epic", verb = "wear it: your next fall gets saved" },
			color = C(255, 90, 70),
			desc = "Put it on: for 25 seconds, the first time you get knocked off, the buoy catches you and floats you back up onto the nearest pillar. One save.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cbuoy", duration = 25, fallSpeed = 25, drop = 10, clear = 14, search = 42, riseSpeed = 48, flySpeed = 42,
				over = 4, saveMax = 3.2, cooldown = 1.0 },
			bot = { use = "self" },
		},
		-- LASSO (Rare, r3): throw a loop straight down your aim (32 studs); the first fighter on the line is yanked ~10 studs
		-- toward you (over the gap from the next pillar = they drop). A miss keeps the rope. A wall stops it; Shields block it.
		Lasso = {
			tool = "Lasso", icon = "rbxassetid://77158878090925", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_grapple", ui = { action = "act_grapple", rarity = "Rare", verb = "rope someone and yank them toward you" },
			color = C(200, 150, 90),
			desc = "Aim and throw: the loop flies straight out up to 26 studs and the first person it catches gets YANKED about 8 studs toward you. Yank them off their pillar into the gap! A miss keeps the rope. 2 throws.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			-- day 2 balance (Nov 2): it hits instantly down the line, so 32 studs + a 10-stud yank + a 1 s miss let it pick people
			-- off the next pillar almost at will; now 26 studs, an 8-stud yank and 1.5 s after a miss (still a strong Rare)
			lab = { mech = "classo", range = 26, width = 2.6, pull = 8, stopShort = 4, speed = 34, up = 9, missCd = 1.5, cooldown = 1.5 },
			bot = { use = "melee", range = 22 },
		},
		-- WRECKING BALL (Epic, r3): a shadow lane marks 28 studs in front of you for 0.9 s, then a giant ball on a chain swings
		-- down and sweeps it away from you: everyone in the lane (4.5 studs either side) is knocked along it (40). Step out!
		WreckingBall = {
			tool = "Wrecking Ball", icon = "rbxassetid://102552660396690", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_slam", ui = { action = "act_slam", rarity = "Epic", verb = "call a wrecking ball down your lane" },
			color = C(60, 60, 70),
			desc = "Point it down a lane: a shadow marks the path, then a giant wrecking ball swings down and smashes through everyone in it, sending them flying away from you. They can see it coming. 1 ball.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cwreck", startAhead = 2, length = 28, width = 4.5, warn = 0.9, sweep = 0.55, ballR = 3.2, reachUp = 9,
				knock = 40, lift = 0.45, cooldown = 1.0 },
			bot = { use = "melee", range = 24 },
		},
		-- GLUE BOTTLE (Common, r3): lob it at a spot (crosshair, 30 studs): a sticky puddle (6 studs) for 8 s. Anyone standing
		-- in it walks at 45 % and can only make tiny hops (gone 0.4 s after they step out). Zoning: block a bridge spot, slow someone near an edge.
		GlueBottle = {
			tool = "Glue Bottle", icon = "rbxassetid://76137088057735", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "lob a sticky glue puddle: slow, tiny hops" },
			color = C(240, 220, 90),
			desc = "Lob it at a spot: it splats into a sticky glue puddle for 8 seconds. Anyone standing in it walks super slowly and can only make tiny hops. Glue the edge, then knock them off! 2 bottles.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cglue", range = 30, flight = 0.4, radius = 6, height = 6, life = 8, slow = 0.45, jumpMult = 0.4, hold = 0.4, cooldown = 1.2 },
			bot = { use = "melee", range = 26 },
		},
		-- STICKY BOMB (Rare, itemsC2): lob it at the crosshair spot (34 studs). It STICKS to whoever it lands next to (3.5
		-- studs) or to the floor, beeps, and blows up 1.8 s later: the one wearing it is blasted the way it flew (36), everyone
		-- else within 7 studs away from it (34 -> 20). Readable: a blinking bomb on someone's back, the victim can run at others.
		StickyBomb = {
			tool = "Sticky Bomb", icon = "rbxassetid://129313948647266", kind = "lab", v2 = true, uses = 2, cooldown = 1.4,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "stick a bomb on someone: BOOM in 2 s" },
			color = C(255, 90, 60),
			desc = "Lob it at someone: it STICKS to them (or the floor), beeps, and blows up 2 seconds later, blasting them and everyone near them away. Run if it's on you! 2 bombs.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "csticky", range = 34, flight = 0.45, fuse = 1.8, stickR = 3.5, radius = 7, knockOn = 36, knockNear = 34,
				knockFar = 20, lift = 0.5, cooldown = 1.4 },
			bot = { use = "melee", range = 28 },
		},
		-- BUMPER POST (Rare, itemsC2): plant a pinball bumper on the ground at the crosshair (16 studs) for 12 s. Any enemy who
		-- touches it (3.4 studs) is BOINGED away (30, lift 0.35, once per 0.7 s per person). Zoning: guard an edge or a bridge.
		-- Never you. 2 posts; at most 2 standing per owner. No ground there = nothing spent.
		BumperPost = {
			tool = "Bumper Post", icon = "rbxassetid://110634719949600", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "plant a pinball bumper: enemies bounce off" },
			color = C(255, 70, 160),
			desc = "Plant a pinball bumper where you aim. For 12 seconds anyone who runs into it gets BOINGED away hard. Guard your edge with it! You bounce right past it. 2 bumpers.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cbumper", range = 16, rise = 0.25, life = 12, radius = 3.4, height = 6, knock = 30, lift = 0.35, perCd = 0.7,
				maxAlive = 2, missCd = 0.4, cooldown = 1.0 },
			bot = { use = "melee", range = 12 },
		},
		-- BEAR TRAP (Rare, itemsC2): set a trap on the ground at the crosshair (12 studs). It arms after 0.6 s and waits up to
		-- 25 s. The first enemy who steps on it (2.3 studs) is SNAPPED: can't move or jump for 1.4 s; knockback still works on
		-- them, so follow up. Shields walk over it. Never you. 2 traps; at most 2 set per owner.
		BearTrap = {
			tool = "Bear Trap", icon = "rbxassetid://137988004135864", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "set a trap: whoever steps in is stuck" },
			color = C(170, 175, 185),
			desc = "Set a trap where you aim. The first enemy who steps on it gets SNAPPED and can't move or jump for 1.4 seconds - but a solid hit knocks them free early! 2 traps.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cbeartrap", range = 12, arm = 0.6, life = 25, radius = 2.3, height = 3, hold = 1.4, maxAlive = 2, missCd = 0.4,
				cooldown = 1.0 },
			bot = { use = "melee", range = 10 },
		},
		-- WHOOPEE CUSHION (Common, day pass Nov 2): hide a cushion on the ground where you aim (12 studs). Arms in 0.5 s, waits
		-- 25 s. The first enemy who steps on it is launched high into the air with a PFFFT (power 16, lift 2.4: mostly up,
		-- they land close by). Shields walk over it. Never you. 2 out at once.
		WhoopeeCushion = {
			tool = "Whoopee Cushion", icon = "rbxassetid://120146222380796", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "hide a cushion: whoever steps on it goes flying" },
			color = C(255, 95, 170),
			desc = "Hide a whoopee cushion on the ground where you aim. The first enemy who steps on it gets launched high into the air with a very rude noise. 2 cushions.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cwhoopee", range = 12, arm = 0.5, life = 25, radius = 2.4, height = 3, knock = 16, lift = 2.4, maxAlive = 2,
				missCd = 0.4, cooldown = 1.0 },
			bot = { use = "melee", range = 10 },
		},
		-- THUNDER CLOUD (Epic, itemsC2 r2): a storm cloud forms over the crosshair spot (40 studs), then for 2.4 s it creeps
		-- toward the nearest enemy under it (16 studs) at 11 studs/s (walking speed is 16: you CAN outrun it, its shadow shows
		-- where it is), then lightning strikes the ground under it: 34 away from the strike within 5.5 studs, lift 0.6.
		ThunderCloud = {
			tool = "Thunder Cloud", icon = "rbxassetid://98380365596214", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "a storm cloud rolls onto your spot: ZAP" },
			color = C(120, 150, 255),
			desc = "Aim at a spot: a storm cloud forms just short of it and rolls straight onto it, then lightning STRIKES exactly there and blasts everyone nearby away. Get out of its shadow! 1 cloud.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "ccloud", range = 40, height = 11, form = 0.5, hunt = 2.4, drift = 3, hunt_r = 16, speed = 11, radius = 5.5, knock = 34,
				lift = 0.6, cooldown = 1.0 },
			bot = { use = "melee", range = 34 },
		},
		-- SMOKE BOMB (Common, itemsC2 r2): slam it at your feet: a thick grey smoke cloud (9 studs) hangs there for 6 s (from
		-- outside nobody can see in or aim at you; from inside you see out) and you get a 2.5 s speed burst (x1.3) to slip away.
		SmokeBomb = {
			tool = "Smoke Bomb", icon = "rbxassetid://133945905824186", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_use", ui = { action = "act_use", rarity = "Common", verb = "vanish in a smoke cloud and run" },
			color = C(150, 150, 165),
			desc = "Slam it down: a thick smoke cloud hides you for 6 seconds (nobody outside can see in) and you get a quick burst of speed to slip away. 2 bombs.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "csmokebomb", radius = 9, life = 6, speedMult = 1.3, speedTime = 2.5, cooldown = 1.5 },
			bot = { use = "self" },
		},
		-- BOLA (Common, itemsC2 r2): whirl and throw it down your aim line (30 studs): the first fighter it reaches is TANGLED
		-- for 2.5 s (half speed, no jumping: no hopping away to the next pillar) and nudged along the throw (8). A wall stops it,
		-- Shields block it, a miss keeps the bola.
		Bola = {
			tool = "Bola", icon = "rbxassetid://91512868087599", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_aim", ui = { action = "act_aim", rarity = "Common", verb = "tangle someone's legs: slow, no jumping" },
			color = C(210, 160, 90),
			desc = "Aim and throw: the bola wraps around the first person it reaches. For 2.5 seconds they're tangled: half speed and NO jumping. A miss keeps it. 2 throws.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cbola", range = 30, width = 2.4, speed = 70, slow = 0.5, hold = 2.5, knock = 8, lift = 0.1, missCd = 0.8,
				cooldown = 1.2 },
			bot = { use = "melee", range = 24 },
		},
		-- FRYING PAN (Rare, itemsC2 r3): raise it for a 0.6 s PARRY window. Any hit on you in that window (a punch, a slam, an
		-- arrow) is cancelled and the attacker is blown away (38). The game's own parry path (dormant since the Wind Sword lost
		-- its guard): PARRY! effect, cooldown cut to 0.4 s when a parry lands. 3 raises. Skill counter: time it.
		FryingPan = {
			tool = "Frying Pan", icon = "rbxassetid://114596990087364", kind = "lab", v2 = true, uses = 3, cooldown = 1.6,
			action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "time it: PARRY a hit back at them" },
			color = C(80, 80, 92),
			desc = "Raise the pan at the right moment: if anyone hits you in that split second, CLANG! Their hit is cancelled and THEY get blasted away. Time it! 3 raises.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cpan", window = 0.6, reflectKnock = 38, reflectLift = 0.45, parryCooldown = 0.4, cooldown = 1.6 },
			bot = { use = "self" },
		},
		-- FLASH BOMB (Common, itemsC2 r3): lob it at the crosshair spot (30 studs); 0.5 s later it pops in a blinding flash.
		-- Everyone within 16 studs who can see it (no wall) is whited out on their own screen: 1.8 s facing it, 0.8 s if they were
		-- looking away. Within 4 studs also a small pop (12). Never you. Set-up tool: blind them, then knock them.
		FlashBomb = {
			tool = "Flash Bomb", icon = "rbxassetid://130350357504585", kind = "lab", v2 = true, uses = 2, cooldown = 1.4,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "blind everyone who looks at it" },
			color = C(255, 245, 170),
			desc = "Lob it: it pops in a blinding FLASH. Everyone nearby who's looking at it can't see for almost 2 seconds. Look away to dodge it! 2 bombs.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cflash", range = 30, flight = 0.5, radius = 16, blindFull = 1.8, blindSide = 0.8, popR = 4, pop = 12,
				popLift = 0.3, cooldown = 1.4 },
			bot = { use = "melee", range = 24 },
		},
		-- GRABBY HAND (Epic, itemsC2 r3): a big foam hand snaps out 9 studs in front (60 degree cone), GRABS the nearest fighter,
		-- hoists them over your head for 0.6 s and THROWS them the way you aim (38, lift 0.5). A wall = no grab; Shield blocks;
		-- a hit on you or them mid-hold drops them. A whiff keeps the hand. 1 grab.
		GrabbyHand = {
			tool = "Grabby Hand", icon = "rbxassetid://114051322538423", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_grapple", ui = { action = "act_grapple", rarity = "Epic", verb = "grab someone and THROW them" },
			color = C(255, 200, 40),
			desc = "Aim at someone right in front of you to grab them, lift them over your head and THROW them wherever you aim. Aim at the water! A miss keeps the hand. 1 grab.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cgrab", reach = 9, width = 3, cone = 0.5, hold = 0.6, up = 5, knock = 38, lift = 0.5, missCd = 0.8, cooldown = 1.0 },
			bot = { use = "melee", range = 7 },
		},
		-- SPUD BOMB (Rare, itemsC2 r4; named "Hot Potato" until r10 - a blessing is called that): throw it down your aim line (30): the first fighter it reaches HOLDS the potato. 4 s
		-- later it explodes and blasts whoever holds it then (40). The holder passes it by touching someone else (3.5 studs;
		-- not straight back for 1 s, never to the thrower). Shield at the bang blocks. A miss keeps it.
		SpudBomb = {
			tool = "Spud Bomb", icon = "rbxassetid://134981971447066", kind = "lab", v2 = true, uses = 1, cooldown = 1.2,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "give someone a ticking spud bomb" },
			color = C(200, 140, 70),
			desc = "Throw a ticking SPUD BOMB at someone: in 4 seconds it explodes and blasts whoever is holding it! They can pass it on by touching someone else (never back to you). A miss keeps it.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cpotato", range = 30, width = 2.4, speed = 70, fuse = 4.0, passR = 3.5, botPassBonus = 2.5, passCd = 0.4, backCd = 1.0,
				knock = 40, lift = 0.55, missCd = 0.8, cooldown = 1.2 },
			bot = { use = "melee", range = 26 },
		},
		-- WIND-UP CHOMPER (Rare, itemsC2 r4): set down a wind-up teeth toy: it waddles forward at 13, turns toward the nearest
		-- enemy within 14 studs (3 rad/s) and CHOMPS the first it reaches (30). Walls turn it; it walks off edges. 6 s. 2 toys.
		WindUpChomper = {
			tool = "Wind-Up Chomper", icon = "rbxassetid://115224602210470", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "a toy that marches and CHOMPS" },
			color = C(240, 240, 235),
			desc = "Wind it up and set it down: the clattering teeth march straight the way you aim and CHOMP the first person in their path off their feet. Walls turn them round. 2 toys.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cchomp", life = 6, speed = 13, seek = 14, turn = 3, bite = 2.6, knock = 30, lift = 0.45, cooldown = 1.5 },
			bot = { use = "melee", range = 14 },
		},
		-- CACTUS SUIT (Rare, itemsC2 r4): 6 s of spikes: anyone within 3.6 studs of you is pricked and bounced away (24, each
		-- person at most every 0.9 s). Counters rushers, grabbers and punchers. 2 suits.
		CactusSuit = {
			tool = "Cactus Suit", icon = "rbxassetid://89923187684285", kind = "lab", v2 = true, uses = 2, cooldown = 2.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "spikes: anyone close gets bounced" },
			color = C(80, 170, 70),
			desc = "Put on a spiky cactus suit for 6 seconds: anyone who gets close to you gets PRICKED and bounced away. Nobody can rush you! 2 suits.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "ccactus", life = 6, radius = 3.6, everyEach = 0.9, knock = 24, lift = 0.35, cooldown = 2.0 },
			bot = { use = "self" },
		},
		-- TRIP WIRE (Common, itemsC2 r7): a wire along the floor from your feet to where you aim (3-14 studs, same floor height).
		-- Armed after 0.5 s for 15 s: anyone RUNNING across it (8+ studs/s) trips: thrown forward the way they were going (20,
		-- low) and no jumping for 0.8 s. 3 trips and it snaps. Never you. 2 wires.
		TripWire = {
			tool = "Trip Wire", icon = "rbxassetid://116141490898717", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "anyone who runs over it TRIPS" },
			color = C(230, 60, 60),
			desc = "String a wire along the floor to where you aim. Anyone who RUNS across it trips and goes flying forward the way they were running. Put it by the edge! 2 wires.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cwire", range = 14, minLen = 3, arm = 0.5, life = 15, width = 1.3, minSpeed = 8, again = 1.5, maxTrips = 3,
				knock = 20, lift = 0.15, noJump = 0.8, cooldown = 1.2 },
			bot = { use = "melee", range = 12 },
		},
		-- SNOW PLOW (Rare, itemsC2 r7): 3 s charge at x1.3 speed behind a plow blade: everyone the blade meets (3.4 studs ahead,
		-- 2.8 to each side) is shoved ahead again and again (16 every 0.2 s); at the end everyone still on it gets a heave (30).
		SnowPlow = {
			tool = "Snow Plow", icon = "rbxassetid://83493619909403", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "charge and SHOVE everyone ahead" },
			color = C(255, 170, 40),
			desc = "Charge forward behind a big plow for 3 seconds: everyone in front of you gets shoved along ahead of you, then HEAVED at the end - or press again to heave early! Plow them right off the edge! 2 charges.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cplow", time = 3, speed = 1.3, reach = 3.4, halfWidth = 2.8, every = 0.2, tick = 16, tickLift = 0.05,
				final = 30, finalLift = 0.4, cooldown = 1.5 },
			bot = { use = "melee", range = 8 },
		},
		-- TIDE WAVE (Rare, Nov 5): SLAM a ring of sea water out around you: everyone it catches gets washed straight
		-- back away from you (14 studs, every side). The whole sea answers! 2 slams.
		TideWave = {
			tool = "Tide Wave", icon = "rbxassetid://85898136834208", kind = "melee", uses = 2, consumeOnSwing = true, -- Nov 8 (job B, real client): no "v2 = true": v2 sent every use to the lab/meter path, which has no Tide Wave handler, so the slam never fired for anyone (uses stayed 2/2); the melee slam path in ItemHandler is the one it was built for. Nov 8 (job E): consumeOnSwing is back in front of this comment (v814 had put it inside the comment, so a slam never spent a use)
			cooldown = 2.5, windup = 0.5, range = 14, arcDot = -1, knock = 30, lift = 0.5, maxTargets = 8, slam = true, heavy = true, travel = true, travelDur = 0.45, groundOnly = true, airClear = 2.5,
			action = "act_slam", ui = { action = "act_slam", rarity = "Rare", verb = "SLAM a wave: everyone around you gets washed back" },
			color = C(60, 200, 230),
			desc = "Raise it and SLAM: a ring of sea water rolls out around you (14 studs) and washes back whoever it reaches, nearest first. Be well off the ground as the crest passes and it rolls under you. 2 slams.",
			anims = { idle = "HoldShared", swing = { "HammerSlam" }, equip = "HoldSharedEquip" },
			sounds = { swing = "Whoosh", hit = "Bubbles", equip = "Equip" },
			bot = { range = 10 },
		},
		-- GULL CALL (Epic, Nov 5): cry out and a seagull swoops in, circles, then DIVE-BOMBS the nearest enemy,
		-- knocking them the way it's diving. Nobody close? It just circles home (no call spent).
		GullCall = {
			tool = "Gull Call", icon = "rbxassetid://81016430120716", kind = "lab", v2 = true, uses = 2, cooldown = 2.5,
			action = "act_throw", ui = { action = "act_throw", rarity = "Epic", verb = "call a gull: it dive-bombs the nearest enemy" },
			color = C(240, 244, 250),
			desc = "Cry out: a seagull locks onto the nearest enemy within 30 studs, circles, then DIVE-BOMBS the spot it locked. See the ring? Sidestep before it dives! Nobody close enough? It just circles home and you keep the call. 2 calls.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "cgull", range = 30, warn = 0.9, diveTime = 0.5, radius = 4, knock = 32, lift = 0.4, cooldown = 2.5 },
			bot = { use = "throw", range = 30 },
		},
	}
	local ORDER = { "ShockwaveDrum", "AnvilDrop", "TornadoJar", "BowlingBall", "KickMeSign", "IronAnchor", "LifeBuoy", "Lasso", "WreckingBall", "GlueBottle", "StickyBomb", "BumperPost", "BearTrap", "ThunderCloud", "SmokeBomb", "Bola", "FryingPan", "FlashBomb", "GrabbyHand", "SpudBomb", "WindUpChomper", "CactusSuit", "TripWire", "SnowPlow", "WhoopeeCushion", "TideWave", "GullCall" }
	Defs.CombatOrder = Defs.CombatOrder or {}
	for _, id in ipairs(ORDER) do
		local d = NEW[id]
		if d and not Defs.Items[id] then
			d.id = id
			Defs.Items[id] = d
			Defs.ByTool[d.tool] = id
			local seen = false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			table.insert(Defs.CombatOrder, id)
			if Defs.ShortDesc then
				local v = d.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
````

## s0032-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Movement.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `17eb089d3f383426e738ab276ab5f54f82704cdae6f1fefcd685572f04c3721d`.

````lua
-- ExtraDefs_Movement (overnight Nov 2 2026, job B lanes itemsM + itemsM2): MOVEMENT ITEMS for hopping between the pillars.
-- Owner, 10:56 PM Nov 1: "i want tons and tons more movement items so players can move around the pillars better ...
-- it acc has to fit the game and make sense". Loaded by ItemDefs' ExtraDefs hook (returns function(Defs)).
-- Every item here is a lab item (kind = "lab", v2 = true): LabItemsClient owns the input (click / tap / ITEM button / X /
-- R2), MovementItemsClient adds each item's aim marker + its move, MovementItemsServer (on LabItemsServer's HANDLERS table)
-- validates every use (round, cooldown, uses, ground checks) and either moves you itself (teleports) or orders YOUR client
-- to fly the exact path it computed (a client owns its own body: server velocity on it does nothing reliable).
-- Pure movement: none of these knock anyone (except Stomp Boots' landing shockwave, which never hits its owner). Bots never use them (bot.use = "leap").
-- The map (v597): pillars are ~48 studs across, neighbours ~88 apart centre to centre = a ~40 stud gap; jump = 7.2 studs.
return function(Defs)
	local C = Color3.fromRGB
	local ITEMS = {
		-- BLINK CRYSTAL (Rare): teleport onto the ground you aim at, up to 48 studs (crosses one gap). Only ever onto solid
		-- ground: aim at the water and it stops on the last ground short of it (nothing to land on = refused, nothing spent).
		BlinkCrystal = {
			tool = "Blink Crystal", icon = "rbxassetid://136968555676934", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_dash", ui = { action = "act_dash", rarity = "Rare", verb = "teleport to the ground you aim at" },
			color = C(178, 102, 255),
			desc = "Aim at the ground and click: you BLINK there in a flash of violet, up to 48 studs away, even across the gap to the next pillar. Only lands on solid ground, never in the water. 2 blinks.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_blink", range = 48, minDist = 4, upTol = 10, downTol = 18, step = 2, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- CLOUD IN A BOTTLE (Rare): uncork a fluffy cloud you can stand on, where you aim (up to 28 studs, around your feet's
		-- height) or right under you if you aim down while falling. Lasts 7 s; anyone can stand on it. 2 clouds.
		CloudBottle = {
			tool = "Cloud in a Bottle", icon = "rbxassetid://132624137792878", kind = "lab", v2 = true, uses = 2, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "pop out a cloud you can stand on" },
			color = C(150, 220, 255),
			desc = "Uncork it: a fluffy cloud puffs out where you aim, a stepping stone over the water. Falling? Look down and pop one right under your feet - a rescue cloud fades quicker! Aimed clouds last 7 s and anyone can stand on them. 2 clouds.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_cloud", range = 28, size = 10, thick = 1.6, life = 7, warn = 1.5, above = 3, below = 12, underMe = 6, lifeRescue = 3.5,
				maxPerOwner = 2, cooldown = 0.8 },
			bot = { use = "leap" },
		},
		-- PLANK BRIDGE (Common): a wooden bridge slams down from the edge in front of you across the gap (up to 48 studs).
		-- It holds for 7 s, creaks, then breaks. Anyone can walk on it, so watch your back.
		PlankBridge = {
			tool = "Plank Bridge", icon = "rbxassetid://80116703029335", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "lay a bridge across the gap" },
			color = C(196, 140, 84),
			desc = "Face the next pillar and click: a wooden bridge joins the next pillar (up to 56 studs) and follows both ends as pillars close. Anyone can cross for 7 s. No pillar in reach? It lays a short plank you can stand on. 1 bridge.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_bridge", maxDist = 56, edgeMax = 40, freeLen = 24, width = 4.6, thick = 0.8, life = 7, warn = 1.8,
				upTol = 6, downTol = 8, step = 2, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- SPRING BOOTS (Common): BOING, a huge springy jump: ~21 studs up and ~20 forward where you look.
		SpringBoots = {
			tool = "Spring Boots", icon = "rbxassetid://128912251992572", kind = "lab", v2 = true, uses = 3, cooldown = 0.9,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "BOING: a giant springy jump" },
			color = C(255, 92, 92),
			desc = "Click: BOING! A giant springy jump, way up high and forward where you're looking. Great for dodging slams and getting above everyone. 3 jumps.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_spring", up = 92, fwd = 21, grav = 196.2, maxTime = 1.6, cooldown = 0.9 },
			bot = { use = "leap" },
		},
		-- DASH BOOTS (Rare): a quick 18 stud dash where you look, on the ground OR in mid-air (stretch a jump, save a fall).
		DashBoots = {
			tool = "Dash Boots", icon = "rbxassetid://93809095669478", kind = "lab", v2 = true, uses = 4, cooldown = 0.7,
			action = "act_dash", ui = { action = "act_dash", rarity = "Rare", verb = "dash where you look, even in mid-air" },
			color = C(60, 200, 255),
			desc = "Click: ZIP! A quick 18 stud dash where you're looking, on the ground or in mid-air. Stretch a jump across a gap or dash back after a hit. 4 dashes.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_dash", speed = 90, time = 0.2, maxY = 0.3, hang = 0.12, keep = 14, cooldown = 0.7 },
			bot = { use = "leap" },
		},
		-- JETPACK (Epic): 1 s of rocket thrust where you aim (always a bit upward). Cross a gap or fly back after a hit.
		Jetpack = {
			tool = "Jetpack", icon = "rbxassetid://110627481289730", kind = "lab", v2 = true, uses = 3, cooldown = 1.1,
			action = "act_boost", ui = { action = "act_boost", rarity = "Epic", verb = "rocket-fly where you aim" },
			color = C(255, 170, 40),
			desc = "Aim and click: the jetpack fires for 1 s and rockets you where you're aiming (always a little upward). One burst crosses a gap; a hit knocks you out of it. 3 bursts.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_jet", time = 1.0, speed = 42, minY = 0.22, maxY = 0.75, lift = 10, ramp = 0.12, keep = 0.55, cooldown = 1.1 },
			bot = { use = "leap" },
		},
		-- BALLOON BUNDLE (Rare): float UP for ~1.3 s, then drift down slowly for the rest of 6 s while you steer.
		-- Any hit pops the balloons.
		BalloonBundle = {
			tool = "Balloon Bundle", icon = "rbxassetid://79068854312091", kind = "lab", v2 = true, uses = 1, cooldown = 0.5,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "float up and drift on balloons" },
			color = C(255, 120, 200),
			desc = "Click: the balloons lift you UP, then you drift down slowly for 6 s and can steer anywhere, even back to a pillar after a hit. Any hit pops them! 1 float.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "FeatherUse" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_float", rise = 13, riseTime = 1.3, fall = 3.5, time = 6, cooldown = 0.5 },
			bot = { use = "leap" },
		},
		-- FROG CHARM (Common): for 14 s you can jump again in mid-air, up to 4 times.
		FrogCharm = {
			tool = "Frog Charm", icon = "rbxassetid://76375633020201", kind = "lab", v2 = true, uses = 1, cooldown = 0.5,
			action = "act_use", ui = { action = "act_use", rarity = "Common", verb = "double jump for 14 s" },
			color = C(110, 220, 90),
			desc = "Click: ribbit! For 14 s you can jump again in mid-air (up to 4 extra jumps). Hop further, dodge, or jump back after a hit. 1 use.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_airjump", window = 14, jumps = 4, power = 62, gap = 0.18, cooldown = 0.5 },
			bot = { use = "leap" },
		},
		-- PILLAR CANNON (Epic): aim at a pillar and BOOM: you're fired in an arc and land on it (up to 70 studs). Refuses
		-- (nothing spent) if there's no ground where you aim, so it never fires you into the water.
		PillarCannon = {
			tool = "Pillar Cannon", icon = "rbxassetid://103185947770132", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "fire yourself onto the pillar you aim at" },
			color = C(90, 100, 130),
			desc = "Aim at a pillar and click: BOOM! You're fired in a big arc and land right where you aimed, up to 70 studs away. No ground there? It won't fire, so it never shoots you into the water. 2 shots.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_cannon", maxDist = 70, minDist = 8, upTol = 14, downTol = 22, step = 2,
				flight = 0.7, flightPerStud = 0.011, apex = 6, apexPerStud = 0.16, maxFlight = 1.9, cooldown = 1.5 },
			bot = { use = "leap" },
		},
		-- RECALL BELL (Rare): ring it on a pillar to mark your spot (15 s); ring again, even mid-fall, to warp back there.
		RecallBell = {
			tool = "Recall Bell", icon = "rbxassetid://100442655968592", kind = "lab", v2 = true, uses = 2, cooldown = 0.6,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "mark your spot, ring again to warp back" },
			color = C(255, 205, 60),
			desc = "Ring it while standing on a pillar to mark your pillar (lasts 15 s, follows it as it moves). Ring it again, even while falling, and you warp back to the mark. A hit while it chimes cancels the warp. 2 warps.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_recall", window = 15, windup = 0.35, markTol = 4.5, cooldown = 0.6 },
			bot = { use = "leap" },
		},

		-- ===== round 2 (lane itemsM2, Nov 2 2026 ~05:20Z) =====
		-- POGO STICK (Common): 8 s of automatic bounces, each landing bounces higher (5 steps), you steer. A hit knocks you off.
		PogoStick = {
			tool = "Pogo Stick", icon = "rbxassetid://120428611247707", kind = "lab", v2 = true, uses = 1, cooldown = 0.5,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "bounce around on a pogo stick for 8 s" },
			color = C(255, 140, 40),
			desc = "Click: hop on! For 8 s you bounce on your own, higher with every bounce, and you steer where you go. Bounce over everyone's heads or across the gap. A hit knocks you off. 1 use.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_pogo", time = 8, base = 52, step = 10, max = 92, fwd = 30, cooldown = 0.5 },
			bot = { use = "leap" },
		},
		-- SKY STAIRS (Rare): a floating staircase builds up into the sky in front of you (12 steps, ~17 studs up, ~33 out).
		-- Climb to a higher pillar, or run up and jump across the gap. 8 s, anyone can use it.
		SkyStairs = {
			tool = "Sky Stairs", icon = "rbxassetid://72512842617061", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "build a staircase into the sky" },
			color = C(110, 200, 255),
			desc = "Face where you want to go and click: a glowing staircase builds up into the sky in front of you. It stands on your pillar and follows it if it moves, Run up it to a higher pillar, or to the top and jump across the gap. Lasts 8 s and anyone can use it. 1 staircase.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_stairs", steps = 12, rise = 1.45, run = 2.75, width = 5, thick = 0.7, top = 6, life = 8, warn = 1.8,
				start = 1.5, minSteps = 4, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- CLIMBING CLAWS (Rare): for 20 s, touch a pillar's side in the air and you grab it, climb up on your own and vault
		-- onto the top. Knocked off? Steer back to the wall and climb back up. Jump kicks you off. A hit makes you let go.
		ClimbingClaws = {
			tool = "Climbing Claws", icon = "rbxassetid://75167533937930", kind = "lab", v2 = true, uses = 1, cooldown = 0.5,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "grab and climb pillar walls for 20 s" },
			color = C(255, 120, 60),
			desc = "Put them on: for 20 s, hit a pillar's side in the air and you GRAB it, climb up and vault onto the top. Knocked off? Steer back to the wall and climb back up! Jump to let go. A hit knocks you off the wall. 1 use.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_claws", window = 20, climb = 19, stamina = 3.4, clings = 4, reach = 2.4, slide = 2, vaultUp = 26,
				vaultIn = 16, vaultTime = 0.3, kick = 30, kickUp = 40, cooldown = 0.5 },
			bot = { use = "leap" },
		},
		-- MOON MILK (Rare): low gravity for 9 s: jump way higher and float down slowly. (Off while a hit is pushing you.)
		MoonMilk = {
			tool = "Moon Milk", icon = "rbxassetid://117269617337528", kind = "lab", v2 = true, uses = 1, cooldown = 0.5,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "low gravity for 9 s" },
			color = C(190, 180, 255),
			desc = "Drink it: LOW GRAVITY for 9 s! You jump way higher and float down slowly: hop up onto higher pillars, dodge everything, and drift back to a pillar after a hit. 1 bottle.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_moon", time = 9, lift = 0.7, maxFall = 30, cooldown = 0.5 },
			bot = { use = "leap" },
		},
		-- ZIPLINE GUN (Epic): fire a zipline from your pillar to the ground you aim at (up to 80 studs, level or downhill)
		-- and zip along it. For 10 s ANYONE can grab the line (jump into it, or catch it while falling) and ride it across.
		ZiplineGun = {
			tool = "Zipline Gun", icon = "rbxassetid://110791529617185", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "fire a zipline to another pillar and ride it" },
			color = C(255, 215, 70),
			desc = "Aim at another pillar and fire: a zipline shoots across (up to 80 studs, level or downhill) and you ZIP along it. The line holds on even if a pillar moves, For 10 s anyone can grab the line, by jumping into it or catching it while falling, and ride it across. A hit knocks you off. 1 line.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_zip", maxDist = 80, minDist = 14, upTol = 4, downTol = 40, step = 2, postH = 8, hang = 3.4, speed = 48,
				life = 10, warn = 1.8, grabR = 3.2, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- WARP PADS (Epic): drop a pad at your feet and fire its twin onto the ground you aim at (up to 60 studs). For 12 s
		-- ANYONE who steps on one pops out of the other. Never onto the water.
		WarpPads = {
			tool = "Warp Pads", icon = "rbxassetid://120935202143269", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Epic", verb = "place two linked warp pads" },
			color = C(80, 230, 200),
			desc = "Click: a warp pad drops at your feet and its twin lands where you aim (up to 60 studs, only on solid ground). Both ride their pillars as they move. For 12 s anyone who steps on one pops out of the other, you included: escape, come back, or set up a trap. 1 pair.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_warp", range = 60, minDist = 12, upTol = 14, downTol = 30, step = 2, life = 12, warn = 2, radius = 2.8,
				cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- UPDRAFT VENT (Rare): a wind vent where you aim (on the ground, or floating over the gap); for 9 s a column of wind
		-- lifts ANYONE in it up to hover 16 studs over the vent, and catches people falling past below it.
		UpdraftVent = {
			tool = "Updraft Vent", icon = "rbxassetid://98108979078244", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "place a wind vent that lifts everyone" },
			color = C(150, 220, 255),
			desc = "Place a wind vent where you aim (on a pillar, or floating over the gap, up to 22 studs). For 9 s a column of wind lifts ANYONE who steps in up to hover high above it, and catches anyone falling past below it. Drift out to land on a higher pillar. 1 vent.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_vent", range = 22, size = 10, thick = 1, above = 2, below = 10, underMe = 0, radius = 5, hover = 16,
				top = 22, catch = 34, rise = 34, sink = 8, gain = 2.6, life = 9, warn = 1.8, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- HOVER BOARD (Epic): ride a hover board for 6 s: it holds you up at your height (sinking slowly over the gap),
		-- goes where you steer, rides up small ledges, and Jump = an ollie. A hit knocks you off.
		HoverBoard = {
			tool = "Hover Board", icon = "rbxassetid://81281742400896", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Epic", verb = "ride a hover board" },
			color = C(255, 90, 170),
			desc = "Hop on: for 6 s you surf a hover board. It holds you up at your height (sinking slowly over the gap), goes where you steer, fast, and rides up small ledges. Jump to ollie. Surf across gaps and around the arena. A hit knocks you off. 1 ride.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_board", time = 6, speed = 38, accel = 70, decel = 22, turn = 4, hover = 3.3, sink = 2.5, hop = 36,
				grav = 110, stepUp = 4, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- TRAMPOLINE (Common): set up a trampoline where you aim (on a pillar, up to 20 studs). For 12 s anyone who lands on it
		-- bounces, higher every bounce in a row (~13 -> ~29 studs). Steer in the air to reach a higher pillar.
		Trampoline = {
			tool = "Trampoline", icon = "rbxassetid://118565708104596", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "set up a trampoline" },
			color = C(80, 200, 120),
			desc = "Set up a trampoline where you aim (on a pillar, up to 20 studs). For 12 s anyone who lands on it BOUNCES, higher every bounce in a row (up to about 29 studs). Steer in the air to reach a higher pillar or dodge. 1 trampoline.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_tramp", range = 20, minDist = 0, upTol = 6, downTol = 12, step = 2, radius = 3.6, height = 1.4,
				base = 70, add = 12, max = 106, chain = 1.6, life = 12, warn = 2, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- ROPE LADDER (Common): hang a ladder down your pillar's side at the edge in front of you. For 15 s anyone knocked off
		-- (or climbing up from a lower pillar) can grab it and climb back up. Plain Roblox climbing: works the same on every device.
		RopeLadder = {
			tool = "Rope Ladder", icon = "rbxassetid://83621013276097", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "hang a ladder down the pillar" },
			color = C(190, 140, 80),
			desc = "Face the edge and click: a rope ladder unrolls down your pillar's side (36 studs) and holds on even if the pillar moves. For 15 s anyone who falls off can steer into it and climb back up. Also a way up from a lower pillar. 1 ladder.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_ladder", edgeMax = 30, length = 36, life = 15, warn = 2, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- SWING HOOK (Rare): a hook bites the sky over the gap in front of you and you SWING across on its rope, Tarzan
		-- style, and let go onto the next pillar.
		SwingHook = {
			tool = "Swing Hook", icon = "rbxassetid://128464202179444", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "swing across the gap on a rope" },
			color = C(240, 170, 60),
			desc = "Face the next pillar and click: a hook bites the sky over the gap and you SWING across on its rope, then let go onto the far pillar (gaps up to 50 studs). Everyone sees the rope. A hit knocks you off it. 2 swings.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_swing", edgeMax = 26, maxGap = 50, upTol = 6, downTol = 20, liftPer = 0.55, liftMin = 14, liftMax = 26,
				g = 140, toEdge = 40, boostF = 18, boostUp = 16, cooldown = 1.2 },
			bot = { use = "leap" },
		},
		-- ===== day pass (Nov 2 2026, lane day): Stomp Boots + Rewind Hourglass =====
		-- STOMP BOOTS (Common): a little hop, then you SLAM straight down; where you land a shockwave knocks nearby enemies away
		-- (7 studs, never you). Mid-air (after a jump) it drops you straight down at once. Over the water it refuses (nothing spent).
		StompBoots = {
			tool = "Stomp Boots", icon = "rbxassetid://84597739450150", kind = "lab", v2 = true, uses = 3, cooldown = 1.2,
			action = "act_slam", ui = { action = "act_slam", rarity = "Common", verb = "hop and SLAM down: a shockwave where you land" },
			color = C(240, 120, 40),
			desc = "Click: a little hop, then you SLAM straight down. Where you land, a shockwave knocks everyone within 7 studs away. Jump first and stomp mid-air to drop straight down from higher up. Only works over a pillar, never over the water. 3 stomps.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "HammerSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_stomp", reach = 60, hop = 40, airUp = 4, grav = 170, maxTime = 1.6, radius = 7, knock = 26, lift = 0.5,
				dy = 5, cooldown = 1.2 },
			bot = { use = "leap" },
		},
		-- REWIND HOURGLASS (Rare): turn it and you are pulled back to where you stood about 3 s ago (a pillar top you were
		-- standing on). Knocked off? Rewind before you hit the water. A hit during the 0.3 s turn cancels it.
		RewindHourglass = {
			tool = "Rewind Hourglass", icon = "rbxassetid://95192308271472", kind = "lab", v2 = true, uses = 2, cooldown = 0.8,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "rewind to where you stood 3 s ago" },
			color = C(120, 200, 255),
			desc = "Turn it: after a short whirr you are pulled back to where you were standing about 3 seconds ago. Knocked off your pillar? Rewind before you hit the water! A hit during the whirr cancels it. 2 rewinds.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_rewind", back = 3, minBack = 1.2, keep = 5, every = 0.2, windup = 0.3, cooldown = 0.8 },
			bot = { use = "leap" },
		},
		-- ===== day 2 (Nov 2 2026, afternoon) =====
		-- CLOUD WALKERS (Rare): puffy cloud sneakers: for 3.5 s you walk on AIR at the height you started (a cloud puffs under
		-- every step), so you can stroll straight across a gap. Start on a pillar (not mid-fall). A hit knocks you off them.
		CloudWalkers = {
			tool = "Cloud Walkers", icon = "rbxassetid://133980708348052", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "walk on air for 3.5 s" },
			color = C(170, 220, 255),
			desc = "Lace them up and WALK ON AIR for 3.5 seconds at the height you're standing: clouds puff under every step, so you can stroll right across a gap. Use it on a pillar, not while falling. A hit knocks you off the clouds. 1 use.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_airwalk", time = 3.5, warn = 0.8, reach = 6, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- bug sweep Nov 2: lift 42->50 (max 72->80), rise window 0.22->0.3 s, fwdPer 2.2->2.0: ~4 studs more height 12 studs out
		-- (it hit the overhanging cap of a taller pillar right next to you), full-run reach about the same (~60 studs).
		-- POLE VAULT (Rare): run and plant the pole: you vault UP and FORWARD where you aim. The faster you were running, the
		-- farther you fly (a standing vault is a little hop); at full run it clears a wide gap with a low, fast arc.
		PoleVault = {
			tool = "Pole Vault", icon = "rbxassetid://83208139291249", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "run and vault over a gap" },
			color = C(255, 205, 60),
			desc = "RUN, then plant the pole: you vault up and forward the way you aim. The faster you're running, the farther you fly (standing still it's just a hop). At a full sprint it clears a wide gap. 2 vaults.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "ThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_vault", up = 50, upPer = 1.5, maxUp = 80, fwd = 8, fwdPer = 2.0, maxFwd = 54, maxRun = 26, grav = 120, rise = 0.3,
				maxTime = 2.0, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- BOUNCE HELMET (Rare): a springy helmet for 10 s: land on someone's head and you BOING sky-high while they get
		-- squashed and shoved aside (18). Chain it from head to head. Never hurts you.
		BounceHelmet = {
			tool = "Bounce Helmet", icon = "rbxassetid://134469972110610", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "bounce off people's heads for 10 s" },
			color = C(255, 90, 120),
			desc = "Put it on for 10 seconds: land on someone's head and you BOING sky-high, while they get squashed and shoved aside. Chain it from head to head - the same head needs a moment before it feeds you another bounce! Never hurts you. 1 helmet.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_helmet", time = 10, bounce = 84, catchR = 2.8, slack = 2.5, again = 0.35, againEach = 1.2, knock = 18, lift = 0.15,
				cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- PILLAR POP (Rare, Nov 5): a stubby stone pillar pops up out of the water where you aim. Stand on it, hop
		-- from it, or pop it right under your feet while falling. Lasts 8 s; anyone can stand on it. 2 pillars.
		PillarPop = {
			tool = "Pillar Pop", icon = "rbxassetid://99848446699305", kind = "lab", v2 = true, uses = 2, cooldown = 1.5,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "pop up a mini pillar you can stand on" },
			color = C(222, 196, 140),
			desc = "Pop a stubby stone pillar up out of the water where you aim (or right under you while falling). Stand on it, hop from it, save yourself. Lasts 8 s and anyone can stand on it. 2 pillars.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "mv_pillar", range = 24, size = 7, thick = 9, life = 8, warn = 2, above = 3, below = 12, underMe = 6,
				maxPerOwner = 2, cooldown = 1.5 },
			bot = { use = "leap" },
		},
	}
	Defs.MovementOrder = { "BlinkCrystal", "CloudBottle", "PlankBridge", "SpringBoots", "DashBoots", "Jetpack", "BalloonBundle",
		"FrogCharm", "PillarCannon", "RecallBell",
		"PogoStick", "SkyStairs", "ClimbingClaws", "MoonMilk", "ZiplineGun", "WarpPads", "UpdraftVent", "HoverBoard", "Trampoline", "RopeLadder", "SwingHook",
		"StompBoots", "RewindHourglass", "CloudWalkers", "PoleVault", "BounceHelmet", "PillarPop" }
	-- (the integrator / a later rN can trim this list: an id left out here is not registered at all)
	Defs.MovementEnabled = Defs.MovementEnabled or Defs.MovementOrder
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(Defs.MovementEnabled) do
		local d = ITEMS[id]
		if d and not Defs.Items[id] then
			d.id = id
			d.movement = true
			Defs.Items[id] = d
			Defs.ByTool[d.tool] = id
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = d.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
	Defs.MovementItems = ITEMS
	return Defs
end

````

## s0033-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Nov10B.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `58600edd73db5e9f4026e3c25c689e42f532e1ea0d9ffa9ba13e1feafb7a9f3c`.

````lua
-- ExtraDefs_Nov10B (Tab, Nov 10 2026, ITEMS BATCH 1). the owner, Nov 10: items are the biggest issue, "there aren't enough, they aren't
-- good and they don't fit". He wants 40-50 eventually and a simple core loop that clicks for everyone (a 9-year-old gets each item in
-- ~5 seconds). This is the first batch of 12, each modelled on a proven party-game item, each doing ONE obvious thing that fits
-- "knock people off pillars into the water" and the damage % core. Every push goes through the game's own push (ItemHandler.pushItem
-- via _G.SOPItemsNov9.hit), so it adds % and scales with % like every other hit. Balance rule: no batch item knocks a 0% player off a
-- start pillar from the middle (all pushes <= 60; emulator 0% travel <= ~17 studs, pillar middle-to-edge ~25).
-- Loaded by ItemDefs' ExtraDefs hook. Server: SSS.PillarItemsB1Server. Client: SPS.PillarItemsB1Client. Tools in ServerStorage.Items,
-- built from parts + meshes already in the place (zero uploads).
-- SWITCH: ReplicatedStorage.ItemsBatch1Nov10 (BoolValue). false = the v1012 item pool exactly (SSS.SOPItemsBatch1Switch takes these 12 out).
local __rh = (function() local v = game:GetService("ReplicatedStorage"):FindFirstChild("ItemRehaulNov11") return v ~= nil and v.Value == true end)()
return function(Defs)
	local C = Color3.fromRGB
	local function d(t) return t end
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function an(sw) return { idle = H.idle, equip = H.equip, swing = { sw } } end
	local ITEMS = {
		B1Pillow = d({
			tool = "Pillow", kind = "lab", v2 = true, uses = 4, cooldown = 0.4,
			action = "act_use", ui = { action = "act_use", rarity = "Common", verb = "whack people with 4 soft pillow hits" },
			color = C(243, 246, 251), model = "Slap Battles' slap",
			desc = "Click to whack whoever is right in front of you. Each hit adds %. 4 whacks.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "b1_pillow", reach = 10.5, dot = 0.3, power = 40, lift = 0.45, cooldown = 0.4 },
			bot = { use = "melee", range = 9 },
		}),
		B1Snowballs = d({
			tool = "Snowballs", kind = "lab", v2 = true, uses = 3, cooldown = 0.55,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw 3 snowballs across the gap" },
			color = C(225, 240, 255), model = "Fortnite / Tower of Luck snowballs",
			desc = "Click to throw a snowball where you aim. It reaches the next pillar. 3 snowballs.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "b1_snow", speed = 110, grav = 38, range = 95, radius = 3.2, power = 38, lift = 0.4, cooldown = 0.55 },
			bot = { use = "zap", range = 60 },
		}),
		B1Boomerang = d({
			tool = "Boomerang", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "throw it out, it bonks them coming back" },
			color = C(245, 183, 59), model = "Smash Bros / Mario Kart 8 boomerang",
			desc = "Throw it: it flies out, curves and comes back. It bonks anyone it passes, going AND coming. 2 throws.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "b1_boom", out = 48, time = 1.5, radius = 3.6, power = 46, lift = 0.45, cooldown = 1.0 },
			bot = { use = "zap", range = 40 },
		}),
		B1SqueakyHammer = d({
			tool = "Squeaky Hammer", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_use", ui = { action = "act_use", rarity = "Epic", verb = "one giant squeaky bonk sends them flying" },
			color = C(255, 77, 109), model = "Smash Bros Hammer / Home-Run Bat",
			desc = "Click: one huge BONK on whoever is in front of you. The biggest single hit in the batch. A miss keeps it. 1 bonk.",
			anims = an("RvHammerSlamB"), sounds = { equip = "Equip" },
			lab = { mech = "b1_hammer", reach = 12, dot = 0.25, windup = 0.28, power = 56, lift = 0.7, cooldown = 0.8 },
			bot = { use = "melee", range = 10 },
		}),
		B1ConfettiPopper = d({
			tool = "Confetti Popper", kind = "lab", v2 = true, uses = 2, cooldown = 0.9,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "pop! blasts everyone in front of you" },
			color = C(162, 89, 255), model = "Smash Bros Fan / party popper blast",
			desc = "Click: POP! A confetti blast shoves everyone in front of you away. 2 pops.",
			anims = an("RvGunFire"), sounds = { equip = "Equip" },
			lab = { mech = "b1_popper", range = 17, dot = 0.55, power = 56, lift = 0.5, cooldown = 0.9 },
			bot = { use = "zap", range = 15 },
		}),
		B1Spinner = d({
			tool = "Spinner", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "a spinning bar sweeps a whole pillar" },
			color = C(54, 214, 231), model = "Fall Guys Jump Club sweeper",
			desc = "Aim at a pillar and click: a big bar spins across its top for 7 s. Jump over it or get swept! Never hits you. 1 spinner.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "b1_spin", range = 220, life = 7, period = 1.7, power = 44, lift = 0.7, cooldown = 1.0 },
			bot = { use = "zap", range = 200 },
		}),
		B1JackBox = d({
			tool = "Jack-in-the-Box", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "hide a box that springs on people" },
			color = C(255, 196, 64), model = "Smash Bros Motion-Sensor Bomb / Mario Kart fake item box",
			desc = "Set the box down in front of you. The first rival who walks near it gets BOINGED up. Never you. Lasts 25 s. 1 box.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "b1_jack", ahead = 5, arm = 0.8, life = 25, trigger = 5.5, power = 50, lift = 1.1, cooldown = 1.0 },
			bot = { use = "pulse", range = 14 },
		}),
		B1Lightning = d({
			tool = "Lightning", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Legendary", verb = __rh and "zap everyone at once, jump to dodge" or "zap every other player at once" },
			color = C(255, 214, 64), model = "Mario Kart / Smash Bros Lightning",
			desc = __rh and "Click: a warning ring flashes under EVERY other player, then lightning strikes them all. Jump to dodge it! Each zap is a small hit that adds %. 1 bolt." or "Click: lightning strikes EVERY other player in the round at once. Each zap is a small hit that adds %. 1 bolt.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "b1_bolt", delay = 0.55, rhDelay = 0.95, range = 600, power = 30, lift = 0.6, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		B1Mirror = d({
			tool = "Mirror", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "hits on you bounce back for 2 s" },
			color = C(150, 220, 255), model = "Smash Bros Franklin Badge / reflector",
			desc = "Click to hold up the mirror for 2 s: any hit on you bounces straight back and blasts the hitter instead. 1 mirror.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "b1_mirror", time = 2.0, knock = 56, lift = 0.5, cooldown = 1.0 },
			bot = { use = "defend", range = 10 },
		}),
		B1MetalBox = d({
			tool = "Metal Box", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Epic", verb = "turn to metal: super hard to knock" },
			color = C(190, 200, 215), model = "Smash Bros Metal Box",
			desc = "Click: you turn shiny metal for 8 s. Hits only move you 40% as far (they still add %). 1 box.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "b1_metal", time = 8, resist = 0.4, cooldown = 1.0 },
			bot = { use = "defend", range = 12 },
		}),
		B1SuperStar = d({
			tool = "Super Star", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Legendary", verb = "glow gold: unhittable, bump everyone you touch" },
			color = C(245, 183, 59), model = "Mario Kart Super Star",
			desc = "Click: you glow gold for 5 s. Nothing can knock you, you run faster, and anyone you touch gets bumped away. 1 star.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "b1_star", time = 5, radius = 5.5, power = 44, lift = 0.5, again = 0.7, speed = 1.3, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		B1Swap = d({
			tool = "Swap", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "swap places with the player you aim at" },
			color = C(61, 139, 255), model = "Mario Party Warp Block",
			desc = "Aim at a rival and click: you swap places in a flash. Escape a sinking pillar or drop them onto your edge. A miss keeps it.",
			anims = an("RvGunFire"), sounds = { equip = "Equip" },
			lab = { mech = "b1_swap", range = 120, cooldown = 1.0 },
			bot = { use = "swap", range = 90 },
		}),
	}
	local ORDER = { "B1Pillow", "B1Snowballs", "B1Boomerang", "B1SqueakyHammer", "B1ConfettiPopper", "B1Spinner", "B1JackBox",
		"B1Lightning", "B1Mirror", "B1MetalBox", "B1SuperStar", "B1Swap" }
	Defs.Batch1Order = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			e.batch1 = true
			if id == "B1Swap" then e.movement = true end
			Defs.Items[id] = e
			if Defs.ByTool then Defs.ByTool[e.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = e.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
````

## s0034-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Nov11A.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `169d29ffdcd31724d334e474dbc1ef8c7f327338255a3cda423ca191db72f88b`.

````lua
-- ExtraDefs_Nov11A (Tab, Nov 11 2026, ITEM REHAUL helper A: HITS). the owner, 12:03 AM Nov 11: "Rework the current items so they're actually
-- fun, useful and fit knocking people off pillars. Then add 40+ ADDITIONAL items ... Each item needs a clear purpose a kid can understand
-- in about 5 seconds, readable counterplay, proper mobile/controller input, and good SFX, VFX, animations, hit feedback and a model that
-- fits the game." These are the 16 HIT items (design: files/game/overnight-nov11/ITEM_DESIGN_NOV11.md section A), each modelled on a
-- proven party-game item, each ONE obvious thing. Every knock goes through _G.SOPItemsNov9.hit -> ItemHandler.pushItem (the damage %
-- helper multiplies it and adds %). Balance: nothing over the Boxing Glove's 58; at 0% from the middle of a start pillar nothing travels
-- more than 17 emulator studs. Loaded by ItemDefs' ExtraDefs hook. Server: SSS.PillarItems11AServer. Client: SPS.PillarItems11AClient.
-- Tools in ServerStorage.Items (built by build_A.luau from parts and built-in shapes already in the place: zero uploads), each tagged
-- Rehaul11 = true, R11Group = "A", R11Id = <id>. The lead's switch (ReplicatedStorage.ItemRehaulNov11) owns the pool.
return function(Defs)
	local C = Color3.fromRGB
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function an(sw) return { idle = H.idle, equip = H.equip, swing = { sw } } end
	local function D(t) t.rehaul11 = true t.group = "A" t.kind = "lab" t.v2 = true t.sounds = t.sounds or { equip = "Equip" } return t end
	local ITEMS = {
		R11A_FoamBat = D({
			tool = "Foam Bat", uses = 2, cooldown = 0.5, action = "act_use",
			ui = { action = "act_use", rarity = "Rare", verb = "hold to charge, release a big swing" },
			color = C(61, 139, 255), model = "Smash Bros Home-Run Bat / Slap Battles",
			desc = "Hold to charge (the bat glows), let go to swing. A tap is a quick swing, a full charge is a big one. A miss keeps it. 2 swings.",
			anims = an("RvSwordSlash1"),
			lab = { mech = "r11a_bat", reach = 11, dot = 0.25, windup = 0.12, chargeTime = 1.0, powerMin = 40, powerMax = 52, liftMin = 0.5, liftMax = 0.65, cooldown = 0.5 },
			bot = { use = "melee", range = 10 },
		}),
		R11A_LeafBlower = D({
			tool = "Leaf Blower", uses = 1, cooldown = 1.0, action = "act_use",
			ui = { action = "act_use", rarity = "Epic", verb = "blow a steady wind that pushes people" },
			color = C(54, 214, 231), model = "Smash Bros F.L.U.D.D. / Fall Guys fans",
			desc = "Click: 2.5 s of wind blows straight ahead and keeps pushing anyone in the lane. Step sideways out of it! 1 blow.",
			anims = an("RvGunFire"),
			lab = { mech = "r11a_blow", time = 2.5, length = 22, half = 2.6, every = 0.8, power = 13, lift = 0.15, slow = 0.55, cooldown = 1.0 },
			bot = { use = "zap", range = 18 },
		}),
		R11A_HomingBee = D({
			tool = "Homing Bee", uses = 1, cooldown = 1.0, action = "act_throw",
			ui = { action = "act_throw", rarity = "Rare", verb = "a bee chases the nearest rival" },
			color = C(245, 183, 59), model = "Mario Kart homing shell (slow, dodgeable)",
			desc = "Let it go: a bee buzzes after the nearest rival for 4 s and bonks them. It's slow: run, jump or hide behind something!",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11a_bee", speed = 18, turn = 2.2, climb = 7, range = 60, life = 4, radius = 2.8, power = 44, lift = 0.5, cooldown = 1.0 },
			bot = { use = "zap", range = 55 },
		}),
		R11A_Magnet = D({
			tool = "Magnet", uses = 1, cooldown = 1.0, action = "act_use",
			ui = { action = "act_use", rarity = "Rare", verb = "pull everyone near you closer" },
			color = C(255, 77, 109), model = "Ability Wars magnet / Mario Party",
			desc = "Click: a ring shows, then everyone on your pillar near you gets pulled in close for 1 s. Walk away to fight it. No %.",
			anims = an("RvPlace"),
			lab = { mech = "r11a_magnet", warn = 0.5, radius = 16, time = 1.0, pull = 13, stop = 4, cooldown = 1.0 },
			bot = { use = "pulse", range = 14 },
		}),
		R11A_CreamPie = D({
			tool = "Cream Pie", uses = 2, cooldown = 0.6, action = "act_throw",
			ui = { action = "act_throw", rarity = "Common", verb = "splat a pie in their face" },
			color = C(255, 230, 240), model = "Mario Kart Blooper / slapstick pie",
			desc = "Throw it: SPLAT! A small push, and cream covers the corners of their screen for 2 s. 2 pies.",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11a_pie", speed = 95, grav = 40, range = 80, radius = 3.0, power = 36, lift = 0.35, splat = 2.0, cooldown = 0.6 },
			bot = { use = "zap", range = 50 },
		}),
		R11A_Dodgeball = D({
			tool = "Dodgeball", uses = 2, cooldown = 0.6, action = "act_throw",
			ui = { action = "act_throw", rarity = "Common", verb = "bounces off one rival into another" },
			color = C(255, 77, 109), model = "Dodgeball / Smash ricochet",
			desc = "Throw it fast and straight. It bonks a rival, then bounces on to the next rival close by. 2 balls.",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11a_dodge", speed = 125, grav = 10, range = 90, radius = 2.8, power = 38, lift = 0.4, bounce = 25, power2 = 30, cooldown = 0.6 },
			bot = { use = "zap", range = 60 },
		}),
		R11A_PartyBomb = D({
			tool = "Party Bomb", uses = 1, cooldown = 1.0, action = "act_throw",
			ui = { action = "act_throw", rarity = "Epic", verb = "throw it, it blinks, then BOOM" },
			color = C(162, 89, 255), model = "Smash Bros Bob-omb (cartoon gift ball)",
			desc = "Throw the party ball. It lands, blinks and ticks with a red ring for 1.5 s, then POPS everyone in the ring away. Get out of the ring!",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11a_bomb", speed = 70, grav = 60, range = 60, fuse = 1.5, radius = 10, power = 50, edge = 0.7, lift = 0.6, cooldown = 1.0 },
			bot = { use = "zap", range = 40 },
		}),
		R11A_ToyCar = D({
			tool = "Toy Car", uses = 2, cooldown = 0.8, action = "act_place",
			ui = { action = "act_place", rarity = "Common", verb = "a toy car zooms and bumps someone" },
			color = C(61, 139, 255), model = "Mario Kart green shell (on the ground)",
			desc = "Set it down: a wind-up car zooms straight ahead and bumps the first rival it reaches. Jump over it! 2 cars.",
			anims = an("RvPlace"),
			lab = { mech = "r11a_car", speed = 30, dist = 45, height = 1.6, power = 40, lift = 0.45, cooldown = 0.8 },
			bot = { use = "zap", range = 40 },
		}),
		R11A_UppercutMitt = D({
			tool = "Uppercut Mitt", uses = 1, cooldown = 0.8, action = "act_use",
			ui = { action = "act_use", rarity = "Epic", verb = "punch them straight up in the air" },
			color = C(245, 183, 59), model = "Smash Bros up-smash",
			desc = "Click: a big uppercut sends whoever is in front of you straight UP. They land near where they were... unless their % is high. A miss keeps it.",
			anims = an("RvHammerSlamB"),
			lab = { mech = "r11a_upper", reach = 9, dot = 0.3, windup = 0.15, power = 30, lift = 1.3, cooldown = 0.8 },
			bot = { use = "melee", range = 8 },
		}),
		R11A_PartyHorn = D({
			tool = "Party Horn", uses = 3, cooldown = 0.5, action = "act_use",
			ui = { action = "act_use", rarity = "Common", verb = "boop someone far away" },
			color = C(255, 77, 109), model = "party blower toy",
			desc = "Click: the party horn unrolls 16 studs straight ahead and boops the first rival it touches. 3 boops.",
			anims = an("RvGunFire"),
			lab = { mech = "r11a_horn", length = 16, unroll = 0.15, half = 1.6, power = 34, lift = 0.3, cooldown = 0.5 },
			bot = { use = "zap", range = 15 },
		}),
		R11A_PepperShaker = D({
			tool = "Pepper Shaker", uses = 1, cooldown = 1.0, action = "act_use",
			ui = { action = "act_use", rarity = "Rare", verb = "make them sneeze themselves backwards" },
			color = C(150, 220, 255), model = "cartoon slapstick sneeze",
			desc = "Click: a pepper puff in front of you. Anyone in it sneezes 3 times, and each ACHOO pushes them away. 1 shake.",
			anims = an("RvGunFire"),
			lab = { mech = "r11a_pepper", ahead = 7, radius = 5.5, sneezes = 3, first = 0.5, gap = 0.5, power = 18, lift = 0.3, cooldown = 1.0 },
			bot = { use = "zap", range = 11 },
		}),
		R11A_TossMitts = D({
			tool = "Toss Mitts", uses = 1, cooldown = 0.8, action = "act_use",
			ui = { action = "act_use", rarity = "Epic", verb = "grab someone, then toss them" },
			color = C(162, 89, 255), model = "Smash Bros grab + throw",
			desc = "Click: grab the rival right in front of you. You hold them for a moment, then toss them the way you face. A miss keeps it.",
			anims = an("RvHammerSlamB"),
			lab = { mech = "r11a_toss", reach = 7, dot = 0.35, windup = 0.2, hold = 0.6, ahead = 3.2, power = 50, lift = 0.55, cooldown = 0.8 },
			bot = { use = "melee", range = 6 },
		}),
		R11A_Pin = D({
			tool = "Pin", uses = 2, cooldown = 0.6, action = "act_use",
			ui = { action = "act_use", rarity = "Rare", verb = "pops any shield, then pokes" },
			color = C(255, 77, 109), model = "Smash shield break",
			desc = "Click: POP! Breaks the item shield of whoever is in front of you (Mirror, Metal Box, Bubble Wrap, Pop-Up Fort), then a little poke. A miss keeps it.",
			anims = an("RvGunFire"),
			lab = { mech = "r11a_pin", reach = 10, dot = 0.3, windup = 0.08, power = 30, lift = 0.35, cooldown = 0.6 },
			bot = { use = "melee", range = 9 },
		}),
		R11A_TickleFeather = D({
			tool = "Tickle Feather", uses = 2, cooldown = 0.6, action = "act_use",
			ui = { action = "act_use", rarity = "Common", verb = "tickle them: no items or jumps 2 s" },
			color = C(162, 89, 255), model = "Slap Battles stun",
			desc = "Click: tickle whoever is in front of you. They giggle for 2 s: no items, no jumping, and a tiny push. A miss keeps it.",
			anims = an("RvSwordSlash2"),
			lab = { mech = "r11a_tickle", reach = 9, dot = 0.3, windup = 0.06, time = 2.0, power = 20, lift = 0.3, cooldown = 0.6 },
			bot = { use = "melee", range = 8 },
		}),
		R11A_BounceCap = D({
			tool = "Bounce Cap", uses = 1, cooldown = 1.0, action = "act_boost",
			ui = { action = "act_boost", rarity = "Rare", verb = "land on heads to bonk them down" },
			color = C(255, 77, 109), model = "Mario stomp",
			desc = "Click: for 8 s, jump on a rival's head to bounce up high and bonk them away. Watch out for anyone jumping at you!",
			anims = an("RvPlace"),
			lab = { mech = "r11a_cap", time = 8, power = 40, lift = 0.2, bounce = 62, again = 0.6, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		R11A_MegaBeachBall = D({
			tool = "Mega Beach Ball", uses = 1, cooldown = 1.0, action = "act_throw",
			ui = { action = "act_throw", rarity = "Legendary", verb = "a giant beach ball rolls over everyone" },
			color = C(245, 183, 59), model = "Fall Guys big balls",
			desc = "Click: a HUGE beach ball puffs up, then rolls slowly straight ahead for 3 s and bumps everyone it rolls over. Huge and slow: step aside!",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11a_ball", inflate = 0.6, size = 14, speed = 24, time = 3, power = 46, lift = 0.6, cooldown = 1.0 },
			bot = { use = "zap", range = 60 },
		}),
	}
	local ORDER = { "R11A_FoamBat", "R11A_CreamPie", "R11A_Dodgeball", "R11A_PartyHorn", "R11A_ToyCar", "R11A_PartyBomb", "R11A_UppercutMitt",
		"R11A_HomingBee", "R11A_LeafBlower", "R11A_Magnet", "R11A_PepperShaker", "R11A_TossMitts", "R11A_Pin", "R11A_TickleFeather",
		"R11A_BounceCap", "R11A_MegaBeachBall" }
	Defs.Rehaul11AOrder = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			Defs.Items[id] = e
			if Defs.ByTool then Defs.ByTool[e.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = e.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
````

## s0035-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Nov11B.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e599ebfbe51651444af109ba74dfdaee6d7196786aee998464e4b3b7688a1396`.

````lua
-- ExtraDefs_Nov11B (Tab, Nov 11 2026, ITEM REHAUL NOV 11, GROUP B: MOVEMENT + RECOVERY). the owner, Nov 11 12:03 AM: "Rework the current items so
-- they're actually fun, useful and fit knocking people off pillars. Then add 40+ ADDITIONAL items ... Each item needs a clear purpose a kid can
-- understand in about 5 seconds, readable counterplay, proper mobile/controller input". Group B fills batch-1's gap: getting around and SAVING
-- YOURSELF when you are knocked off (never a water save, never an extra life). Server: SSS.PillarItems11BServer. Client: SPS.PillarItems11BClient.
-- Tools in ServerStorage.Items, built from parts / built-in shapes already in the place (zero uploads). Loaded by ItemDefs' ExtraDefs hook.
-- Self-movement is never a hit and adds no % to you. The three bumps (Belly Slide 38, Twirl Top 30, Giant Mode 34) go through the damage % helper.
return function(Defs)
	local C = Color3.fromRGB
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function an(sw) return { idle = H.idle, equip = H.equip, swing = { sw } } end
	local ITEMS = {
		R11B_RocketSneakers = {
			tool = "Rocket Sneakers", kind = "lab", v2 = true, uses = 3, cooldown = 0.7,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "zoom forward, even in the air" },
			color = C(255, 77, 109), model = "Mario Kart mushroom / Smash side-B",
			desc = "Click: zoom forward a short way, where you aim. Works once in the air per jump, so it can save you. 3 zooms.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_dash", dist = 20, time = 0.32, hop = 16, cooldown = 0.7 },
			bot = { use = "jet" },
		},
		R11B_FlappyWings = {
			tool = "Flappy Wings", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Rare", verb = "press jump in the air to flap" },
			color = C(255, 255, 255), model = "Kirby / Pit multi-jump",
			desc = "Click to put the wings on for 10 s. Then press JUMP in the air to flap up. 3 flaps.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_wings", time = 10, flaps = 3, flapVy = 40, cooldown = 1.0 },
			bot = { use = "jet" },
		},
		R11B_BungeeBelt = {
			tool = "Bungee Belt", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Epic", verb = "fall off and it yanks you back" },
			color = C(245, 183, 59), model = "Smash Bros tether recovery",
			desc = "Click to clip it on for 15 s. If you get knocked off your pillar, a bungee cord yanks you back on. Once.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_bungee", arm = 15, drop = 10, flyT = 0.85, flyH = 7, cooldown = 1.0 },
			bot = { use = "self" },
		},
		R11B_Umbrella = {
			tool = "Umbrella", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "float down slowly and steer back" },
			color = C(255, 77, 109), model = "Peach's parasol (Smash Bros)",
			desc = "Click to open it for 5 s: you fall slowly and can steer back to a pillar. A hit closes it.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_umbrella", time = 5, fall = 6, cooldown = 1.0 },
			bot = { use = "jet" },
		},
		R11B_PopPlatform = {
			tool = "Pop Platform", kind = "lab", v2 = true, uses = 2, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "pop a cloud under your feet" },
			color = C(150, 220, 255), model = "Smash Bros / Mario Maker cloud",
			desc = "Falling? Click: a cloud pops under your feet for 3 s. Jump back to a pillar! Not over the water. 2 clouds.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_cloud", life = 3, size = 7, minAbove = 3, cooldown = 0.8 },
			bot = { use = "jet" },
		},
		R11B_BellySlide = {
			tool = "Belly Slide", kind = "lab", v2 = true, uses = 2, cooldown = 0.8,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "belly-dive forward and bump a rival" },
			color = C(54, 214, 231), model = "Fall Guys dive",
			desc = "Click: dive on your belly and slide forward. The first rival you hit gets bumped. Stops before the edge. 2 slides.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_slide", dist = 18, time = 0.55, radius = 3.6, power = 38, lift = 0.45, cooldown = 0.8 },
			bot = { use = "rocket", range = 16 },
		},
		R11B_TwirlTop = {
			tool = "Twirl Top", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Rare", verb = "spin up like a top, bump around" },
			color = C(162, 89, 255), model = "Smash Bros Mario down-B / Luigi Cyclone",
			desc = "Click: spin like a top for 1 s. You rise a little (a save!) and bump anyone close. 1 twirl.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_twirl", time = 1.2, rise = 11, radius = 6.5, power = 30, lift = 0.55, cooldown = 1.0 },
			bot = { use = "jet" },
		},
		R11B_TetherRope = {
			tool = "Tether Rope", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "tie yourself to your pillar" },
			color = C(245, 183, 59), model = "Fall Guys / grapple tether",
			desc = "Click: a rope ties you to where you stand for 6 s. Knocks can't take you past the rope, and it pulls you back up.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_tether", time = 6, len = 12, winch = 26, cooldown = 1.0 },
			bot = { use = "defend", range = 10 },
		},
		R11B_GiantMode = {
			tool = "Giant Mode", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Legendary", verb = "grow giant and bump tiny people" },
			color = C(245, 183, 59), model = "Mario Kart Mega Mushroom",
			desc = "Click: grow giant for 6 s. Hits move you half as far, and anyone you walk into gets bumped. 1 use.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_giant", time = 6, scale = 1.6, resist = 0.5, radius = 5.5, power = 34, lift = 0.5, again = 0.8, cooldown = 1.0 },
			bot = { use = "self" },
		},
		R11B_GhostCape = {
			tool = "Ghost Cape", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Epic", verb = "turn see-through, hits pass through" },
			color = C(243, 246, 251), model = "Smash Bros air dodge",
			desc = "Click: you turn see-through for 1.5 s. Hits go right through you, but you can't use items either. Time it!",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11b_ghost", time = 1.5, cooldown = 1.0 },
			bot = { use = "defend", range = 9 },
		},
	}
	local ORDER = { "R11B_RocketSneakers", "R11B_FlappyWings", "R11B_BungeeBelt", "R11B_Umbrella", "R11B_PopPlatform", "R11B_BellySlide",
		"R11B_TwirlTop", "R11B_TetherRope", "R11B_GiantMode", "R11B_GhostCape" }
	Defs.Rehaul11BOrder = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			e.rehaul11 = true
			e.group = "B"
			if id ~= "R11B_BellySlide" and id ~= "R11B_GiantMode" and id ~= "R11B_TwirlTop" then e.movement = true end
			Defs.Items[id] = e
			if Defs.ByTool then Defs.ByTool[e.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = e.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
````

## s0036-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Nov11C.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `262a9c7359ae8138bfd3b6e61c52961f8014735bbe658729598ec3fec11d6fe3`.

````lua
-- ExtraDefs_Nov11C (Tab, Nov 11 2026, ITEM REHAUL helper C: traps, defence, utility + moments). the owner, 12:03 AM Nov 11: "a full item
-- rehaul ... 40+ ADDITIONAL items ... each item needs a clear purpose a kid can understand in about 5 seconds, readable counterplay,
-- proper mobile/controller input, and good SFX, VFX, animations, hit feedback". These 13 sit on top of the 25 live items.
-- Every knock goes through _G.SOPItemsNov9.hit (ItemHandler.pushItem -> the damage % helper). Nothing pushes harder than 44 here
-- (Boxing Glove 58 is the ceiling); emulator 0% travel from the middle of a start pillar <= ~12 studs (rule: <= 17).
-- Placed things (Marbles, Sprinkler, Safety Fence, Honey, Bumper, Rolling Log, star spots) ride the pillar they sit on (moving /
-- sinking pillars). Moments (Star Shower, Big Gust, Snow Globe, Shuffle) show a big warning first, one moment at a time.
-- Loaded by ItemDefs' ExtraDefs hook. Server: SSS.PillarItems11CServer. Client: SPS.PillarItems11CClient. Shared rules: RS.R11CShared.
-- Tools in ServerStorage.Items (build_C.luau), built from parts + built-in shapes (zero uploads).
return function(Defs)
	local C = Color3.fromRGB
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function an(sw) return { idle = H.idle, equip = H.equip, swing = { sw } } end
	local function d(t) t.rehaul11 = true t.group = "C" return t end
	local ITEMS = {
		R11C_Marbles = d({
			tool = "Marbles", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "spill marbles, people slip on them" },
			color = C(61, 139, 255), model = "Mario Kart banana (a patch)",
			desc = "Spill a patch of shiny marbles in front of you for 12 s. Rivals who run onto it slip and skid. Never you. 1 bag.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_marbles", ahead = 7, half = 5, life = 12, power = 26, lift = 0.15, again = 2.5, trip = 0.7, cooldown = 0.8 },
			bot = { use = "pulse", range = 12 },
		}),
		R11C_RollingLog = d({
			tool = "Rolling Log", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "a log rolls across a pillar, jump it" },
			color = C(245, 183, 59), model = "Fall Guys rolling log",
			desc = "Aim at a pillar and click: a shadow shows the way, then a big log rolls across the top once. Jump it or get swept! 1 log.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_log", range = 220, warn = 0.8, time = 4, dia = 3, power = 44, lift = 0.7, cooldown = 1.0 },
			bot = { use = "zap", range = 160 },
		}),
		R11C_Sprinkler = d({
			tool = "Sprinkler", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "place a spinning water sprinkler" },
			color = C(54, 214, 231), model = "Fall Guys sweeper",
			desc = "Set a sprinkler down: for 8 s its water jet sweeps around it and bumps anyone it touches. Jump the jet! Never you. 1 sprinkler.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_sprinkler", ahead = 4, life = 8, radius = 10, period = 2.2, power = 24, lift = 0.35, again = 0.9, cooldown = 0.8 },
			bot = { use = "pulse", range = 12 },
		}),
		R11C_SafetyFence = d({
			tool = "Safety Fence", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "a fence that stops you falling off" },
			color = C(255, 255, 255), model = "Mario Party / a playground fence (defence)",
			desc = "Puts a low fence on the edge of your pillar you face for 8 s. Nobody slides off that edge. Big high hits can still fly over it.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_fence", life = 8, len = 14, height = 3.2, cooldown = 0.8 },
			bot = { use = "defend", range = 12 },
		}),
		R11C_BubbleWrap = d({
			tool = "Bubble Wrap", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_shield", ui = { action = "act_shield", rarity = "Common", verb = "blocks the next 2 hits" },
			color = C(150, 220, 255), model = "Mario Kart held banana / Smash shield",
			desc = "Wrap yourself up: the next 2 hits on you just pop a bubble (no push, no %). Lasts up to 12 s. 1 wrap.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_wrap", hits = 2, time = 12, cooldown = 0.8 },
			bot = { use = "defend", range = 12 },
		}),
		R11C_GrabBag = d({
			tool = "Grab Bag", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "steal a random item from someone" },
			color = C(162, 89, 255), model = "Mario Kart Boo",
			desc = "Aim at a rival with items in their bag and click: you steal one at random (not the one in their hand). A miss keeps it.",
			anims = an("RvGunFire"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_grab", range = 110, cooldown = 0.8 },
			bot = { use = "zap", range = 90 },
		}),
		R11C_MysteryBox = d({
			tool = "Mystery Box", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_use", ui = { action = "act_use", rarity = "Common", verb = "open it for 2 random items" },
			color = C(245, 183, 59), model = "Mario Kart item box",
			desc = "Click to open it: POP! You get 2 random items (only as many as fit in your 6 slots).",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_box", give = 2, cooldown = 0.8 },
			bot = { use = "self" },
		}),
		R11C_StarShower = d({
			tool = "Star Shower", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Legendary", verb = "stars rain down on every pillar" },
			color = C(245, 183, 59), model = "Smash Bros / Mario Party star rain",
			desc = "A big warning, then for 5 s stars fall on every pillar. Each one shows a shadow first: step out of it! Never hits you.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_stars", warn = 1.6, time = 5, shadow = 1.0, radius = 5, power = 34, lift = 0.6, every = 0.7, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		R11C_BigGust = d({
			tool = "Big Gust", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Legendary", verb = "a big wind blows everyone one way" },
			color = C(150, 220, 255), model = "Fall Guys wind",
			desc = "A big arrow shows the way, then for 3 s a wind blows everyone else that way (more at high %). Walk against it to hold on!",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_gust", warn = 1.4, time = 3, speed = 4.5, maxSpeed = 11, edge = 3, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		R11C_HoneyPot = d({
			tool = "Honey Pot", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "sticky honey slows people down" },
			color = C(245, 183, 59), model = "Mario Kart oil slick / Mario Party",
			desc = "Throw the pot: it leaves a big honey puddle for 10 s. Rivals in it are slow and can't jump. Never you. 1 pot.",
			anims = an("RvThrowRelease"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_honey", speed = 80, grav = 40, range = 95, radius = 7, life = 10, slow = 0.4, cooldown = 0.8 },
			bot = { use = "zap", range = 80 },
		}),
		R11C_Bumper = d({
			tool = "Bumper", kind = "lab", v2 = true, uses = 1, cooldown = 0.8,
			action = "act_place", ui = { action = "act_place", rarity = "Epic", verb = "a bouncy bumper that boings people" },
			color = C(255, 77, 109), model = "Smash Bros Bumper item",
			desc = "Set a pinball bumper down for 10 s: anyone else who touches it gets BOINGED away. 1 bumper.",
			anims = an("RvPlace"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_bumper", ahead = 5, life = 10, reach = 3.4, power = 44, lift = 0.5, again = 0.8, cooldown = 0.8 },
			bot = { use = "pulse", range = 12 },
		}),
		R11C_SnowGlobe = d({
			tool = "Snow Globe", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Legendary", verb = "every pillar turns icy for 5 s" },
			color = C(150, 220, 255), model = "Mario Party ice",
			desc = "A big warning, then for 5 s every pillar is slippery ice for everyone but you, and hits there push a bit more (x1.2).",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_ice", warn = 1.4, time = 5, mult = 1.2, grip = 0.06, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		R11C_Shuffle = d({
			tool = "Shuffle", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Legendary", verb = "everyone swaps places at random" },
			color = C(162, 89, 255), model = "Mario Party shuffle",
			desc = "3-2-1 over everyone's head, then every fighter on a pillar (you too) swaps to another fighter's spot.",
			anims = an("RvDrink"), sounds = { equip = "Equip" },
			lab = { mech = "r11c_shuffle", count = 3, cooldown = 1.0 },
			bot = { use = "self" },
		}),
	}
	local ORDER = { "R11C_BubbleWrap", "R11C_MysteryBox", "R11C_GrabBag", "R11C_Marbles", "R11C_HoneyPot", "R11C_Bumper", "R11C_Sprinkler",
		"R11C_SafetyFence", "R11C_RollingLog", "R11C_StarShower", "R11C_BigGust", "R11C_SnowGlobe", "R11C_Shuffle" }
	Defs.Rehaul11COrder = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			Defs.Items[id] = e
			if Defs.ByTool then Defs.ByTool[e.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = e.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
````

## s0037-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Nov11D.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `92ca98668f134bb7e002859675077634b7f937c4533a6cd4856eb8648f6d8b9a`.

````lua
-- ExtraDefs_Nov11D (Tab, Nov 11 2026, ITEM REHAUL helper D: 3 extra items with mechanics no other item has). the owner, 12:03 AM Nov 11:
-- "add 40+ ADDITIONAL items, not 40 total and not the same mechanic renamed 10 times ... Each item needs a clear purpose a kid can
-- understand in about 5 seconds, readable counterplay". Server: SSS.PillarItems11DServer. Client: SPS.PillarItems11DClient.
--   Fishing Net   lob a slow net; whoever it lands on can't walk or jump 1.2 s (no push, no %)   (Smash Villager net / Fall Guys slime)
--   Copycat Mask  8 s: copy the next item a rival near you uses (one use of it)                     (Smash Kirby copy / MK item steal)
--   Decoy Duck    a big rubber duck of you: bots and bees go after it; bump it = it bonks you      (Mario Kart fake item box / Fortnite decoy)
-- (Hot Potato was CUT: the Hot Potato blessing's Bomb Pass already is that exact mechanic, with the same name.)
-- Tools in ServerStorage.Items (build_D.luau, parts only: zero uploads), tagged Rehaul11 = true, R11Group = "D", R11Id = <id>.
return function(Defs)
	local C = Color3.fromRGB
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function an(sw) return { idle = H.idle, equip = H.equip, swing = { sw } } end
	local function D(t) t.rehaul11 = true t.group = "D" t.kind = "lab" t.v2 = true t.sounds = t.sounds or { equip = "Equip" } return t end
	local ITEMS = {
		R11D_FishingNet = D({
			tool = "Fishing Net", uses = 2, cooldown = 1.0, action = "act_throw",
			ui = { action = "act_throw", rarity = "Rare", verb = "throw a net, they get stuck" },
			color = C(61, 139, 255), model = "Smash Bros Villager net / Fall Guys slime",
			desc = "Lob a slow net (you see where it lands). Whoever it lands on can't walk or jump for a moment. It doesn't push. Sidestep it! 2 nets.",
			anims = an("RvThrowRelease"),
			lab = { mech = "r11d_net", speed = 40, grav = 36, range = 85, radius = 5.5, hold = 1.2, immune = 1.5, catchR = 2.6, cooldown = 1.0 },
			bot = { use = "zap", range = 75 },
		}),
		R11D_CopycatMask = D({
			tool = "Copycat Mask", uses = 1, cooldown = 1.0, action = "act_boost",
			ui = { action = "act_boost", rarity = "Epic", verb = "copy the next item someone uses" },
			color = C(245, 183, 59), model = "Smash Bros Kirby copy ability",
			desc = "Put it on: for 8 s, the next item a rival near you uses, you get one of it too! Big rare items can't be copied. Nothing copied = you keep the mask.",
			anims = an("RvPlace"),
			lab = { mech = "r11d_mask", time = 8, range = 40, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		R11D_DecoyDuck = D({
			tool = "Decoy Duck", uses = 1, cooldown = 1.0, action = "act_place",
			ui = { action = "act_place", rarity = "Common", verb = "drop a duck that tricks bots" },
			color = C(245, 183, 59), model = "Mario Kart fake item box / Fortnite decoy",
			desc = "Drop a giant rubber duck in your colours for 5 s. Bots and Homing Bees go after the duck instead of you. Anyone who bumps into it gets bonked back!",
			anims = an("RvPlace"),
			lab = { mech = "r11d_duck", time = 5, ahead = 4, size = 5, bumpR = 4.2, power = 24, lift = 0.35, cooldown = 1.0 },
			bot = { use = "decoy" },
		}),
	}
	local ORDER = { "R11D_FishingNet", "R11D_CopycatMask", "R11D_DecoyDuck" }
	Defs.Rehaul11DOrder = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			Defs.Items[id] = e
			if Defs.ByTool then Defs.ByTool[e.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = e.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
````

## s0038-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Nov12.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a4363324f80ad0b0d9e214259ffedfb4acef153ab6bc94fdd1e14c36044579a1`.

````lua
-- ExtraDefs_Nov12 (Tab, Nov 12 2026 overnight, SOP Test, helper NEW-D). Two NEW player choices (the owner's brief: "Fortnite battle rockets
-- ... Minecraft Ender Pearl ... prefer a useful new player choice over five items that do the same thing in different colors"):
--   Warp Pearl  = the throw-and-blink recovery item (the only item that saves you AFTER you get knocked off)
--   Rocket Ride = ride a steerable firework and ram a rival off (the only item you ride AT someone)
--   Fishing Rod = cast into the flood water and reel up a random round item (the only item that MAKES an item; no roll odds touched)
-- Loaded by ItemDefs' ExtraDefs hook (every ItemSystem ModuleScript named ExtraDefs_*). Server: SSS.PillarItemsNov12Server.
-- Client: SPS.PillarItemsNov12Client. Tools in ServerStorage.Items (attribute NewItemsNov12). SWITCH: ReplicatedStorage.NewItemsNov12.
-- Every knock goes through _G.SOPItemsNov9.hit (ItemHandler.pushItem): ram 46 (Boxing Glove 58 is the ceiling), arrival pop 22.
return function(Defs)
	local C = Color3.fromRGB
	local H = { idle = "HoldShared", equip = "HoldSharedEquip" }
	local function d(t) t.nov12 = true t.group = "N12" return t end
	local ITEMS = {
		N12_WarpPearl = d({
			tool = "Warp Pearl", kind = "lab", v2 = true, uses = 2, cooldown = 0.9,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "throw it, blink to where it lands" },
			color = C(140, 110, 255), model = "Minecraft Ender Pearl (original toy pearl)",
			desc = "Throw it in an arc: you blink to the pillar top it lands on and bump anyone right there. Works while you fall, so it can save you! Misses into the water do nothing. 2 pearls.",
			anims = { idle = H.idle, equip = H.equip, swing = { "RvThrowRelease" } }, sounds = { equip = "Equip" },
			lab = { mech = "n12_pearl", speed = 110, grav = 55, range = 110, pop = 5.5, power = 22, lift = 0.35, snap = 4, cooldown = 0.9 },
			bot = { use = "zap", range = 80 },
		}),
		N12_RocketRide = d({
			tool = "Rocket Ride", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Epic", verb = "ride a firework and ram someone off" },
			color = C(255, 77, 109), model = "Fortnite battle rocket ride (original cartoon firework)",
			desc = "Hop on a firework and steer it with move for 2.6 s. Ram a rival for a BIG knock! Jump to hop off. Don't run out of fuel over the water. 1 rocket.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N11BoardHop" } }, sounds = { equip = "Equip" },
			lab = { mech = "n12_ride", time = 2.6, speed = 30, turn = 120, rise = 2.5, sink = 5, reach = 4.2, power = 46, lift = 0.6, glide = 0.8, cooldown = 1.0 },
			bot = { use = "zap", range = 55 },
		}),
		N12_FishingRod = d({
			tool = "Fishing Rod", kind = "lab", v2 = true, uses = 1, cooldown = 0.6,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "cast into the water and reel up an item" },
			color = C(63, 169, 245), model = "toy fishing rod (cork grip, gold reel, red and white bobber)",
			desc = "Stand at the edge and cast into the water. Wait for the bite and you reel up a random item! Get bumped or walk away and the line snaps. 1 cast.",
			anims = { idle = H.idle, equip = H.equip, swing = { "RvThrowRelease" } }, sounds = { equip = "Equip" },
			lab = { mech = "n12_fish", out = 19, up = 22, grav = 60, biteMin = 1.1, biteMax = 1.9, leash = 6, cooldown = 0.6 },
		}),
	}
	local ORDER = { "N12_WarpPearl", "N12_RocketRide", "N12_FishingRod" }
	Defs.Nov12Order = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			Defs.Items[id] = e
			if Defs.ByTool then Defs.ByTool[e.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = e.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
````

## s0039-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Nov7.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `9038d0e4c07b12a19f7b1699bd20468753f33057be10f0e0e6c09bcd9e9f78f8`.

````lua
-- ExtraDefs_Nov7 (Tab, Nov 7 2026 afternoon; owner 12:01 PM: "add and improve items"). Two NEW movement items for
-- surviving on the pillars while the water rises. Loaded by ItemDefs' ExtraDefs hook (every ExtraDefs_* module child of
-- ItemSystem returns function(Defs)). Server: ServerScriptService.PillarExtrasServer (on LabItemsServer's HANDLERS).
-- Client: StarterPlayer.StarterPlayerScripts.PillarExtrasClient (on LabItemsClient's ext hooks). Tools: ServerStorage.Items
-- "Lily Pad" and "Paper Glider" (built from plain parts, no uploads), so the round's item giver hands them out like the rest.
-- Pure movement: neither pushes anyone. Bots never use them (bot.use = "leap").
-- v772 (Nov 7 evening): + BUBBLE SHIELD and SHORT DASH (Tools "Bubble Shield", "Short Dash").
-- ROLLBACK: delete the Tools from ServerStorage.Items (the giver then never hands them out).
return function(Defs)
	local C = Color3.fromRGB
	local ITEMS = {
		-- LILY PAD (Rare): toss a big lily pad onto the water where you aim. It FLOATS ON THE WATER and rises with the
		-- flood for 10 s, so it never goes under. Knocked off and falling? Use it and it lands on the water right under you.
		LilyPad = {
			tool = "Lily Pad", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "drop a lily pad that floats on the rising water" },
			color = C(76, 160, 104),
			desc = "Toss it onto the water: a big lily pad floats there and RISES WITH THE WATER for 10 s. Knocked off? Use it while falling and it lands right under you. When the flood swallows the pillars, it keeps you up. Anyone can stand on it. 2 pads.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "nw_lily", range = 64, size = 13, thick = 1, life = 10, warn = 2, maxPerOwner = 2, cooldown = 1.0, fallUnder = 12 },
			bot = { use = "leap" },
		},
		-- PAPER GLIDER (Rare): hop up and GLIDE where the camera looks for 4 s, sinking slowly. Crosses two or three gaps
		-- from a high pillar. Landing, a hit or the time running out ends it.
		PaperGlider = {
			tool = "Paper Glider", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "hop up and glide where you look" },
			color = C(236, 228, 210),
			desc = "Click: you hop up and GLIDE where you look for 4 seconds, sinking slowly. Steer with the camera to sail across the gaps from pillar to pillar. Landing or getting hit ends the glide. 1 glide.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "nw_glide", time = 4, speed = 32, sink = 7, hop = 26, hopTime = 0.28, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- v772 BUBBLE SHIELD (Epic): 5 s inside a pearl + gold bubble. Uses the game's own shield (CombatUtil.addShield),
		-- so every push, pull, swap, freeze and slow from other players' blessings and items that checks the shield skips you.
		-- It does not stop the water, a falling pillar or Chronos' time stop.
		BubbleShield = {
			tool = "Bubble Shield", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Epic", verb = "pop up a bubble that blocks pushes for 5 s" },
			color = C(250, 236, 196),
			desc = "Click: a shiny pearl bubble wraps around you for 5 seconds. Pushes, pulls, freezes and slows from other players' blessings and items bounce right off. It won't stop the water or a falling pillar. 1 bubble.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "nw_bubble", time = 5, cooldown = 1.0 },
			bot = { use = "leap" },
		},
		-- v772 SHORT DASH (Common): a quick flat ~28 stud burst where you're moving (or where you look when standing still),
		-- with a gold trail. Real physics, so walls and pillars stop you. No height gained.
		ShortDash = {
			tool = "Short Dash", kind = "lab", v2 = true, uses = 3, cooldown = 0.8,
			action = "act_dash", ui = { action = "act_dash", rarity = "Common", verb = "zip a short way where you're running" },
			color = C(255, 214, 90),
			desc = "Click: ZOOM! A quick burst about 28 studs where you're running (or where you look if you're standing still), with a gold trail. Dodge a hit or hop a small gap. Walls still stop you. 3 dashes.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "nw_dash", speed = 100, time = 0.28, hang = 0.08, keep = 12, cooldown = 0.8 },
			bot = { use = "leap" },
		},
	}
	local ORDER = { "LilyPad", "PaperGlider", "BubbleShield", "ShortDash" }
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local d = ITEMS[id]
		if d and not Defs.Items[id] then
			d.id = id
			d.movement = true
			Defs.Items[id] = d
			if Defs.ByTool then Defs.ByTool[d.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = d.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
	Defs.Nov7Items = ITEMS
	return Defs
end
````

## s0040-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Nov9.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `ffa4e027f8c979d62298209d4dacdcbb19c84ef07b456f83849977d2297cce4d`.

````lua
-- ExtraDefs_Nov9 (Tab, Nov 9 2026 overnight; owner Nov 8 11:00 PM: "make actually good visually items ... the vfx needs to
-- all be insanely good ... the 3d model of the item has to be good"). THE NOV 9 ITEM SET, made for pillars (Hive PILLARS is
-- the reference: half crossing items, half knock items, each one does ONE obvious huge thing). Loaded by ItemDefs' ExtraDefs
-- hook. Server: SSS.PillarItemsNov9Server (LabItemsServer HANDLERS). Client: SPS.PillarItemsNov9Client. Tools in
-- ServerStorage.Items are built from parts (no uploads). Every knock goes through the game's own push (no HP damage).
-- ROLLBACK: move these Tools out of ServerStorage.Items (and the shelved items back from ServerStorage.ShelvedItems_Nov9).
local __rh = (function() local v = game:GetService("ReplicatedStorage"):FindFirstChild("ItemRehaulNov11") return v ~= nil and v.Value == true end)()
return function(Defs)
	local C = Color3.fromRGB
	local function d(t) return t end
	local ITEMS = {
		ShockwaveOrb = d({
			tool = "Shockwave Orb", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_slam", ui = { action = "act_slam", rarity = "Epic", verb = "blast everyone near you flying, you too" },
			color = C(54, 214, 231),
			desc = __rh and "Smash it down: a shockwave blasts everyone near you up and away (adds lots of %), and launches YOU to the pillar you face. Attack and escape in one. 1 orb." or "Smash it down: a shockwave blasts everyone near you up and off, and launches YOU to the pillar you face. Attack and escape in one. 1 orb.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvHammerSlamB" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_shock", radius = 20, power = 98, lift = 0.62, selfRange = 190, cooldown = 1.0 },
			bot = { use = "pulse", range = 15 },
		}),
		BridgeRoll = d({
			tool = "Bridge Roll", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "roll a bridge to the pillar you face" },
			color = C(176, 120, 72),
			desc = "Face another pillar and click: a plank bridge rolls out from your pillar to it. It lasts 9 seconds, then crumbles. Anyone can use it, so be quick. 1 bridge.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_bridge", range = 210, life = 9, width = 7, cooldown = 1.0 },
			bot = { use = "zap", range = 200 },
		}),
		BouncePad = d({
			tool = "Bounce Pad", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "step on it to fly to the next pillar" },
			color = C(255, 77, 109),
			desc = "Drop a spring pad in front of you, pointing where you look. Anyone who steps on it is flung to the pillar it points at. Lasts 10 s. 1 pad.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_pad", life = 10, range = 210, cooldown = 1.0 },
			bot = { use = "zap", range = 200 },
		}),
		BoxingGlove = d({
			tool = "Boxing Glove", kind = "lab", v2 = true, uses = 2, cooldown = 0.9,
			action = "act_use", ui = { action = "act_use", rarity = "Epic", verb = __rh and "a big punch that adds lots of %" or "punch whoever's in front clean off" },
			color = C(230, 40, 60),
			desc = __rh and "Click: a spring glove punches whoever is in front of you. A big hit that adds lots of %, so they fly further next time. A miss costs nothing. 2 punches." or "Click: a spring glove shoots out and punches whoever's in front of you clean off the pillar. A miss costs nothing. 2 punches.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_glove", reach = 14, dot = 0.5, power = 118, lift = 0.5, cooldown = 0.9 },
			bot = { use = "melee", range = 11 },
		}),
		BubbleTrap = d({
			tool = "Bubble Trap", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "trap a rival in a bubble that floats off" },
			color = C(150, 220, 255),
			desc = "Throw it: the bubble traps the first rival it touches and floats them out over the water for 3.5 s. Then it pops. A hit pops it early. 1 bubble.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_bubble", speed = 78, range = 95, radius = 4.6, grav = 12, hold = 3.6, rise = 7, drift = 36, cooldown = 1.0 },
			bot = { use = "zap", range = 55 },
		}),
		SoapBar = d({
			tool = "Soap Bar", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "turn a whole pillar slippery for 6 s" },
			color = C(255, 170, 210),
			desc = "Throw it at a pillar: the whole top turns soapy for 6 seconds. Everyone on it slides around, and every knock there hits 1.6x harder. 1 bar.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_soap", range = 130, life = 6, cooldown = 1.0 },
			bot = { use = "zap", range = 110 },
		}),
		ReelRod = d({
			tool = "Reel Rod", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = __rh and "hook a rival and yank them toward you" or "hook a rival and yank them off" },
			color = C(61, 139, 255),
			desc = __rh and "Aim at a rival and click: the hook grabs them and YANKS them toward you, out over the gap. At high % they fall in. A miss costs nothing. 1 cast." or "Aim at a rival and click: the hook grabs them and YANKS them off their pillar toward you, out into the gap. A miss costs nothing. 1 cast.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_reel", range = 85, hookTime = 0.22, near = 30, nearPower = 105, cooldown = 1.0 },
			bot = { use = "zap", range = 65 },
		}),
		PopUpFort = d({
			tool = "Pop-Up Fort", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "pop up walls that block every hit 5 s" },
			color = C(245, 183, 59),
			desc = __rh and "Click: walls burst up around you and shove everyone out. For 5 seconds you can't be knocked while you stay inside. Throws and swaps can't get through the walls. 1 fort." or "Click: walls burst up around you, shoving everyone out. For 5 seconds you can't be knocked while you stay inside. 1 fort.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_fort", radius = 7.5, height = 7, life = 5, shove = 72, cooldown = 1.0 },
			bot = { use = "defend", range = 10 },
		}),
		GrapplePlunger = d({
			tool = "Grapple Plunger", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_grapple", ui = { action = "act_grapple", rarity = "Rare", verb = "fire at a pillar and zip over to it" },
			color = C(230, 40, 60),
			desc = "Aim at another pillar and click: the plunger sticks and you ZIP over to its top. 2 zips.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvGunFire" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_grapple", range = 190, cooldown = 1.0 },
			bot = { use = "zap", range = 190 },
		}),
		Pufferfish = d({
			tool = "Pufferfish", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Epic", verb = "throw it: it puffs up and blasts everyone away" },
			color = C(255, 196, 64),
			desc = "Throw it: where it lands the pufferfish PUFFS up and blasts everyone near it flying. 1 fish.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvThrowRelease" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_puffer", speed = 85, grav = 70, maxT = 2.2, radius = 13, power = 100, lift = 0.6, cooldown = 1.0 },
			bot = { use = "zap", range = 70 },
		}),
		PartyBalloon = d({
			tool = "Party Balloon", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Rare", verb = "float safely onto the nearest pillar" },
			color = C(162, 89, 255),
			desc = "Click: a bunch of balloons lifts you and floats you onto the pillar you face (or the nearest one). Use it while falling to get back. A hit pops it. 1 float.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvPlace" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_balloon", range = 200, time = 2.6, cooldown = 1.0 },
			bot = { use = "jet" },
		}),
		WhaleCall = d({
			tool = "Whale Call", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Legendary", verb = "a whale launches everyone off a pillar" },
			color = C(61, 139, 255),
			desc = "Aim at another pillar and blow the shell: a GIANT whale bursts out of the water beside it and launches everyone on it sky-high. 1 call.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "RvDrink" } },
			sounds = { equip = "Equip" },
			lab = { mech = "n9_whale", range = 230, warn = 1.1, power = 85, lift = 1.35, cooldown = 1.0 },
			bot = { use = "zap", range = 200 },
		}),
	}
	local ORDER = { "ShockwaveOrb", "BridgeRoll", "BouncePad", "BoxingGlove", "BubbleTrap", "SoapBar", "ReelRod", "PopUpFort",
		"GrapplePlunger", "Pufferfish", "PartyBalloon", "WhaleCall" }
	Defs.Nov9Order = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			e.nov9 = true
			if id == "BridgeRoll" or id == "BouncePad" or id == "GrapplePlunger" or id == "PartyBalloon" then e.movement = true end
			Defs.Items[id] = e
			if Defs.ByTool then Defs.ByTool[e.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = e.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
````

## s0041-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_OvernightNov15.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `3997e9bac49a87df9284b68d4d925d59f8f3d1d95057c50e287687e42689d776`.

````lua
-- ExtraDefs_OvernightNov15 (Nov 15 2026 overnight, content lane): 30 NEW round items for the current keep-list pool.
-- Loaded by ItemDefs' ExtraDefs hook (every ItemSystem ModuleScript named ExtraDefs_*). Every item is kind="lab" + v2,
-- so ItemHandler.perform's gating runs first and LabItemsServer's wrapper routes them to the handlers registered by
-- ServerScriptService.LabItemsNov15Server (_G.SOPLabItems.HANDLERS[mech]). Tools: built from
-- ReplicatedStorage.ItemSystem.Nov15ItemModels by ServerScriptService.NewItemsNov15Tools (part primitives, no uploads).
-- Animations/sounds: EXISTING uploaded clips and verified sound ids only (aliases below resolve the keyframed Nov 11
-- versions when that switch is on, the base clips otherwise). Nothing shelved is restored; every mech is new.
-- SWITCH: ReplicatedStorage.NewItemsNov15 (BoolValue, tools on/off). Every knock number <= 44 (game ceiling 58).
return function(Defs)
	local C = Color3.fromRGB

	-- anim aliases: resolve to the keyframed Nov 11 clips when present (AnimsNov11 switch), the base clips otherwise.
	-- Aliases are assigned once here and refreshed once 1.5 s later (the ZZAnimsNov11 module sorts AFTER this one).
	local ALIAS = {
		N15Hold = { "HoldShared" }, N15Equip = { "HoldSharedEquip" },
		N15Throw = { "RvThrowRelease", "ThrowRelease" }, N15Draw = { "ThrowCharge" },
		N15Swing = { "RvSwordSlash1", "SwordSlash1" }, N15Swing2 = { "RvSwordSlash2", "SwordSlash2" },
		N15Bat = { "BatSwing" }, N15Thrust = { "SpearThrust" },
		N15Slam = { "N11HammerSlam", "HammerSlam" }, N15OrbSlam = { "N11OrbSlam", "HammerSlam" },
		N15Uppercut = { "N11Uppercut", "Punch" }, N15Point = { "RvGunFire", "GunFire" },
		N15Place = { "RvPlace", "ThrowRelease" }, N15Use = { "RvDrink", "Drink" },
		N15Toss = { "N11TossMitts", "ThrowRelease" }, N15Shield = { "ShieldBlock" }, N15Feather = { "FeatherUse" },
	}
	local function resolveAnims()
		for alias, prefs in pairs(ALIAS) do
			for _, rig in ipairs({ "R6", "R15" }) do
				Defs.Anims[rig] = Defs.Anims[rig] or {}
				for _, p in ipairs(prefs) do
					if Defs.Anims[rig][p] then Defs.Anims[rig][alias] = Defs.Anims[rig][p] break end
				end
			end
		end
	end
	resolveAnims()
	pcall(function()
		task.defer(function() task.wait(1.5) pcall(resolveAnims) end)
	end)

	local H = { idle = "N15Hold", equip = "N15Equip" }
	local function d(t) t.nov15 = true t.group = "N15" return t end
	local ITEMS = {
		-- ===== melee niche (the current pool has none) =====
		N15_FoamBat = d({
			tool = "Foam Bat", kind = "lab", v2 = true, uses = 6, cooldown = 0.9,
			action = "act_sword", ui = { action = "act_sword", rarity = "Common", verb = "bop someone straight UP" },
			color = C(96, 175, 255), model = "oversized foam baseball bat, sky blue + white, chunky",
			desc = "Whack a rival and they pop straight UP into the air. Silly, soft and satisfying. 6 bops.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Bat" } },
			sounds = { swing = "Whoosh", hit = "BatHit", equip = "Equip" },
			lab = { mech = "n15_foambat", range = 6.5, dot = 0.3, power = 24, lift = 0.95, cooldown = 0.9 },
			bot = { use = "melee", range = 6 },
		}),
		N15_MeteorMitt = d({
			tool = "Meteor Mitt", kind = "lab", v2 = true, uses = 3, cooldown = 1.3,
			action = "act_slam", ui = { action = "act_slam", rarity = "Rare", verb = "lunge in with a meteor punch" },
			color = C(220, 70, 40), model = "big boxing mitt with meteor cracks, dark red + orange glow",
			desc = "Lunge 7 studs where you look and land a meteor punch on the first rival in the way. Leaves a crater ring. 3 lunges.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Uppercut" } },
			sounds = { swing = "Whoosh", hit = "Pow", equip = "Equip" },
			lab = { mech = "n15_meteormitt", dash = 7, reach = 5.5, power = 38, lift = 0.55, cooldown = 1.3 },
			bot = { use = "plow", range = 8 },
		}),
		N15_TideTrident = d({
			tool = "Tide Trident", kind = "lab", v2 = true, uses = 5, cooldown = 1.1,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "long thrust that shoves them away" },
			color = C(46, 168, 160), model = "toy trident, teal + sand gold, three stubby prongs",
			desc = "A long thrust (11 studs, narrow): the first rival it reaches is shoved straight away from you, even across a small gap. 5 thrusts.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Thrust" } },
			sounds = { swing = "Whoosh", hit = "Pow", equip = "Unsheath" },
			lab = { mech = "n15_tidetrident", range = 11, dot = 0.86, power = 30, lift = 0.35, cooldown = 1.1 },
			bot = { use = "melee", range = 9 },
		}),
		-- ===== zaps and shots =====
		N15_StormRod = d({
			tool = "Storm Rod", kind = "lab", v2 = true, uses = 3, cooldown = 1.5,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "lightning that jumps to a second rival" },
			color = C(120, 130, 150), model = "short rod with a gold fork tip, storm gray + electric yellow glow",
			desc = "Zap the nearest rival you are looking at (42 studs): the bolt knocks them and arcs to one more rival nearby for a lighter hit. 3 zaps.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Point" } },
			sounds = { swing = "Zap", hit = "Thunder", equip = "Equip" },
			lab = { mech = "n15_stormrod", range = 42, dot = 0.75, power = 20, lift = 0.4, chain = 12, chainPower = 14, cooldown = 1.5 },
			bot = { use = "zap", range = 40 },
		}),
		N15_CocoCannon = d({
			tool = "Coco Cannon", kind = "lab", v2 = true, uses = 3, cooldown = 1.5,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "fire a coconut in a flat fast line" },
			color = C(146, 102, 62), model = "bamboo tube cannon with a coconut loaded, brown + leaf green",
			desc = "Fire a coconut in a flat fast line. A direct hit lands HARD; a near miss still splashes. 3 shots.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Point" } },
			sounds = { swing = "Rocket", hit = "Boom", equip = "Equip" },
			lab = { mech = "n15_cococannon", speed = 140, grav = 6, radius = 0.8, life = 0.9, power = 38, lift = 0.5,
				splashR = 3.5, splashPower = 18, cooldown = 1.5 },
			bot = { use = "cannon", range = 55 },
		}),
		N15_CherryBomb = d({
			tool = "Cherry Bomb", kind = "lab", v2 = true, uses = 2, cooldown = 0.9,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw it: it bursts where it lands" },
			color = C(222, 45, 65), model = "round red cherry bomb with a stem fuse, red + dark stem",
			desc = "Throw it in an arc: it bursts where it lands and blasts everyone nearby outward. 2 bombs.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Boom", equip = "Equip" },
			lab = { mech = "n15_cherrybomb", speed = 52, grav = 60, radius = 0.7, life = 3.5, blastR = 7, power = 30, lift = 0.5, cooldown = 0.9 },
			bot = { use = "zap", range = 55, min = 12 },
		}),
		N15_ZippyBee = d({
			tool = "Zippy Bee", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "release a bee that chases someone" },
			color = C(255, 205, 60), model = "fat cartoon bee on a handheld flower pot, yellow + black",
			desc = "Let the bee out: it buzzes after the nearest rival for 4 seconds. The sting is a small knock and a surprised hop. 2 bees.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Flap", hit = "Squeak", equip = "Equip" },
			lab = { mech = "n15_zippybee", speed = 9, turn = 7, life = 4, seek = 60, stingR = 2.2, power = 12, lift = 1.15, cooldown = 1.2 },
			bot = { use = "zap", range = 45 },
		}),
		-- ===== traps and zones =====
		N15_JackBox = d({
			tool = "Jack Box", kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "plant a spring-loaded surprise" },
			color = C(150, 95, 220), model = "wind-up toy box with a star crank, purple + yellow",
			desc = "Set it down: it winds up, and the next rival who steps close gets sprung straight into the air. Lasts 20 s. 1 box.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Place" } },
			sounds = { swing = "Squeak", hit = "Boing", equip = "Equip" },
			lab = { mech = "n15_jackbox", arm = 0.8, life = 20, trig = 3, upPower = 45, cooldown = 1.0 },
			bot = { use = "decoy" },
		}),
		N15_SlimePuddle = d({
			tool = "Slime Puddle", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw sticky goo where they land" },
			color = C(120, 220, 90), model = "jar of green slime; puddle is a flat goo disc",
			desc = "Throw it: it lands as a sticky puddle for 10 s. Rivals in the goo are slowed and cannot jump. 2 throws.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Splat", equip = "Equip" },
			lab = { mech = "n15_slime", speed = 40, grav = 55, radius = 0.7, life = 3.0, zoneR = 4, zoneLife = 10, mult = 0.55, cooldown = 1.0 },
			bot = { use = "zap", range = 40, min = 6 },
		}),
		N15_SnapTrap = d({
			tool = "Snap Trap", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "plant a trap that roots them" },
			color = C(150, 155, 165), model = "cartoon bear trap, steel gray + red base",
			desc = "Set it down: the first rival to step on it is held in place for 1.5 s. Perfect at a pillar edge. 2 traps.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Place" } },
			sounds = { swing = "Squeak", hit = "TrapSnap", equip = "Equip" },
			lab = { mech = "n15_snaptrap", arm = 0.6, life = 25, trig = 2.2, root = 1.5, cooldown = 1.0 },
			bot = { use = "decoy" },
		}),
		N15_TornadoTotem = d({
			tool = "Tornado Totem", kind = "lab", v2 = true, uses = 1, cooldown = 2.0,
			action = "act_place", ui = { action = "act_place", rarity = "Epic", verb = "plant a vortex that drags them in" },
			color = C(216, 180, 120), model = "stacked totem with spiral top, sandstone + cyan glow",
			desc = "Plant it: for 6 s its vortex drags every rival within 10 studs toward it, then pops them outward. 1 totem.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Place" } },
			sounds = { swing = "Wind", hit = "Wind", equip = "Equip" },
			lab = { mech = "n15_totem", life = 6, zoneR = 10, pull = 9, popPower = 10, popLift = 0.35, cooldown = 2.0 },
			bot = { use = "pulse", range = 10 },
		}),
		N15_SmokePuff = d({
			tool = "Smoke Puff", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw a smoke cloud that blinds" },
			color = C(170, 155, 205), model = "powder pouch with a tied knot, dusty lilac",
			desc = "Throw it: a dense smoke cloud sits there for 6 s. Fighters inside cannot see or be aimed at - bots refuse to shoot into it. 2 throws.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Wind", equip = "Equip" },
			lab = { mech = "n15_smoke", speed = 42, grav = 55, radius = 0.7, life = 3.0, zoneR = 8, zoneLife = 6, cooldown = 1.2 },
			bot = { use = "decoy", range = 30 },
		}),
		-- ===== recovery and movement =====
		N15_SpringBoots = d({
			tool = "Spring Boots", kind = "lab", v2 = true, uses = 1, cooldown = 2.5,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "your next 3 jumps launch 2x" },
			color = C(255, 150, 50), model = "big boots with visible coils under the soles, orange + silver",
			desc = "Wind the coils: your next 3 jumps within 8 s launch at 2x height. 1 wind-up.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Boing", equip = "Equip" },
			lab = { mech = "n15_spring", jumps = 3, time = 8, jumpMult = 2.0, cooldown = 2.5 },
			bot = { use = "self" },
		}),
		N15_AnchorLine = d({
			tool = "Anchor Line", kind = "lab", v2 = true, uses = 1, cooldown = 1.5,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "stick an anchor: one fall save" },
			color = C(70, 95, 150), model = "small ship anchor on a rope coil, navy + rope tan",
			desc = "Throw the anchor into a pillar: for 6 s its line watches you. If you fall, it yanks you back to the anchor once.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Chain", equip = "Equip" },
			lab = { mech = "n15_anchor", speed = 60, grav = 45, radius = 0.7, life = 3.0, tether = 6, drop = 8, maxFlat = 60, cooldown = 1.5 },
			bot = { use = "self", range = 50 },
		}),
		N15_BalloonBuddy = d({
			tool = "Balloon Buddy", kind = "lab", v2 = true, uses = 1, cooldown = 2.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "float up on a balloon" },
			color = C(230, 70, 70), model = "helium tank with one big balloon, red + white",
			desc = "Inflate a balloon and float gently up for 2.5 s, steering a little. Then it pops. A soft way out of trouble.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Wind", equip = "Equip" },
			lab = { mech = "n15_balloon", rise = 3.5, time = 2.5, cooldown = 2.0 },
			bot = { use = "self", range = 14 }, -- generic pick: rises when pressured (jet/rewind are recovery-only in BotAI)
		}),
		N15_EchoBell = d({
			tool = "Echo Bell", kind = "lab", v2 = true, uses = 2, cooldown = 0.6,
			action = "act_use", ui = { action = "act_use", rarity = "Epic", verb = "ring to mark, ring again to snap back" },
			color = C(200, 170, 90), model = "hand bell with a clock face on it, brass + soft blue glow",
			desc = "Ring once to mark where you stand. Ring again within 7 s to snap back to the mark. Two rings.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Warp", equip = "Equip" },
			lab = { mech = "n15_echo", window = 7, maxDist = 400, cooldown = 0.6 },
			bot = { use = "self", range = 14 },
		}),
		N15_DashSneakers = d({
			tool = "Dash Sneakers", kind = "lab", v2 = true, uses = 2, cooldown = 1.2,
			action = "act_dash", ui = { action = "act_dash", rarity = "Rare", verb = "dash through them" },
			color = C(240, 240, 245), model = "chunky sneakers with wing fins, white + red",
			desc = "Dash 11 studs where you look. Every rival in your path gets bumped aside. 2 dashes.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Swing" } },
			sounds = { swing = "Whoosh", hit = "Pow", equip = "Equip" },
			lab = { mech = "n15_dash", dist = 11, width = 3, power = 18, lift = 0.5, cooldown = 1.2 },
			bot = { use = "plow", range = 10 },
		}),
		N15_PogoStick = d({
			tool = "Pogo Stick", kind = "lab", v2 = true, uses = 3, cooldown = 1.0,
			action = "act_boost", ui = { action = "act_boost", rarity = "Common", verb = "boing up and shove the crowd" },
			color = C(150, 220, 90), model = "pogo stick with a fat spring, lime + chrome",
			desc = "Boing high into the air and shove everyone right around you. 3 bounces.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Boing", hit = "Pow", equip = "Equip" },
			lab = { mech = "n15_pogo", up = 55, shockR = 4, shockPower = 8, shockLift = 0.4, cooldown = 1.0 },
			bot = { use = "self" },
		}),
		-- ===== aimed strikes =====
		N15_CometCaller = d({
			tool = "Comet Caller", kind = "lab", v2 = true, uses = 1, cooldown = 2.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "call a comet onto a spot" },
			color = C(40, 50, 110), model = "bronze hand telescope with a star dial, navy + gold glow",
			desc = "Mark ground within 55 studs: a warning ring appears, and 1.1 s later a comet slams it, blasting everyone there outward. 1 comet.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Point" } },
			sounds = { swing = "GravHum", hit = "Thunder", equip = "Equip" },
			lab = { mech = "n15_comet", range = 55, delay = 1.1, blastR = 8, power = 34, lift = 0.55, cooldown = 2.0 },
			bot = { use = "cannon", range = 50 },
		}),
		N15_GeyserWhistle = d({
			tool = "Geyser Whistle", kind = "lab", v2 = true, uses = 2, cooldown = 1.3,
			action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "erupt a spout under their feet" },
			color = C(255, 150, 130), model = "conch-shell whistle, coral + seafoam",
			desc = "Blow the whistle at a spot within 45 studs: 0.9 s later a water spout erupts and launches anyone there straight up. 2 blows.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Wind", hit = "Bubbles", equip = "Equip" },
			lab = { mech = "n15_geyser", range = 45, delay = 0.9, r = 4, power = 40, lift = 1.2, cooldown = 2.0 },
			bot = { use = "zap", range = 40 },
		}),
		N15_SnowballRoll = d({
			tool = "Snowball Roll", kind = "lab", v2 = true, uses = 1, cooldown = 1.5,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "roll a snowball that grows" },
			color = C(235, 242, 250), model = "mitten scoop + starter snowball, white + ice blue",
			desc = "Roll a snowball across the pillar top: it grows as it goes, and the first rival it hits is bowled over - the bigger, the harder. 1 roll.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "SnowHit", equip = "Equip" },
			lab = { mech = "n15_snowball", speed = 34, r0 = 1.2, r1 = 3.0, growDist = 45, life = 2.5,
				powerMin = 20, powerMax = 40, lift = 0.5, cooldown = 1.5 },
			bot = { use = "zap", range = 40, min = 10 },
		}),
		N15_Boombox = d({
			tool = "Boombox", kind = "lab", v2 = true, uses = 1, cooldown = 1.5,
			action = "act_place", ui = { action = "act_place", rarity = "Rare", verb = "drop the bass on everyone" },
			color = C(40, 40, 50), model = "retro boombox with big speakers, black + magenta glow",
			desc = "Set it down: 1.2 s later the bass drops and everyone around it (you too, if you stand close) is blasted outward. 1 drop.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Place" } },
			sounds = { swing = "Drum", hit = "Boom", equip = "Equip" },
			lab = { mech = "n15_boombox", delay = 1.2, blastR = 9, power = 30, lift = 0.5, selfPower = 18, cooldown = 1.5 },
			bot = { use = "pulse", range = 9 },
		}),
		-- ===== control =====
		N15_FrostShard = d({
			tool = "Frost Shard", kind = "lab", v2 = true, uses = 2, cooldown = 1.4,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "freeze them solid for a beat" },
			color = C(170, 220, 255), model = "jagged ice crystal on a strap, pale blue + white glow",
			desc = "Throw it: the first rival it hits is frozen in an ice block for 1.3 s - they cannot move or act. 2 shards.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "SnowHit", equip = "Equip" },
			lab = { mech = "n15_frost", speed = 70, grav = 40, radius = 0.7, life = 2.5, freeze = 1.3, cooldown = 1.4 },
			bot = { use = "zap", range = 60, min = 8 },
		}),
		N15_WebShot = d({
			tool = "Web Shot", kind = "lab", v2 = true, uses = 3, cooldown = 1.0,
			action = "act_aim", ui = { action = "act_aim", rarity = "Common", verb = "web them: slowed, no jumps" },
			color = C(220, 220, 225), model = "wrist web shooter toy with a web cartridge, gray + white",
			desc = "Shoot a web in a straight line (30 studs): the rival it hits is slowed and cannot jump for 3 s. 3 webs.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Point" } },
			sounds = { swing = "Whip", hit = "Splat", equip = "Equip" },
			lab = { mech = "n15_web", range = 30, dot = 0.92, dy = 4, mult = 0.55, time = 3, cooldown = 1.0 },
			bot = { use = "zap", range = 28 },
		}),
		N15_GumWad = d({
			tool = "Gum Wad", kind = "lab", v2 = true, uses = 3, cooldown = 1.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "gum up their jumps" },
			color = C(255, 130, 180), model = "pink gumball in a wrapper slingshot, bubblegum pink",
			desc = "Fling a gum wad: it sticks to the first rival it hits. For 4 s their jumps are weak and they run a little slower. 3 wads.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Splat", equip = "Equip" },
			lab = { mech = "n15_gum", speed = 55, grav = 50, radius = 0.6, life = 2.5, jumpMult = 0.35, mult = 0.85, time = 4, cooldown = 1.0 },
			bot = { use = "zap", range = 35 },
		}),
		N15_TetherBall = d({
			tool = "Tether Ball", kind = "lab", v2 = true, uses = 1, cooldown = 2.0,
			action = "act_throw", ui = { action = "act_throw", rarity = "Epic", verb = "tie yourself to a rival" },
			color = C(255, 140, 40), model = "striped playground ball on a rope spool, orange + white",
			desc = "Throw it at a rival within 35 studs: for 4 s neither of you can get more than 14 studs apart. If one of you is launched, both of you go. 1 ball.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Whip", hit = "Pow", equip = "Equip" },
			lab = { mech = "n15_tether", speed = 65, grav = 45, radius = 0.8, life = 2.5, time = 4, max = 14, pull = 24, cooldown = 2.0 },
			bot = { use = "zap", range = 32 },
		}),
		-- ===== utility and fun =====
		N15_MagnetMitt = d({
			tool = "Magnet Mitt", kind = "lab", v2 = true, uses = 2, cooldown = 1.0,
			bot = { use = "self", range = 25 },
			action = "act_use", ui = { action = "act_use", rarity = "Rare", verb = "yank a loose item into your hand" },
			color = C(210, 50, 50), model = "horseshoe magnet glove, red/silver poles + spark",
			desc = "Point and click: the nearest loose item on the ground within 40 studs flies into your hand. 2 yanks.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Point" } },
			sounds = { swing = "Reel", hit = "Pickup", equip = "Equip" },
			lab = { mech = "n15_magnet", range = 40, cooldown = 1.0 },
		}),
		N15_IceWall = d({
			tool = "Ice Wall", kind = "lab", v2 = true, uses = 1, cooldown = 1.5,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "grow a wall where it lands" },
			color = C(190, 225, 245), model = "snow-globe brick, frosted blue + white",
			desc = "Throw it: a low ice wall grows where it lands and stands for 6 s, blocking movement and shots. 1 wall.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "SnowHit", equip = "Equip" },
			lab = { mech = "n15_icewall", speed = 45, grav = 55, radius = 0.7, life = 3.0, wallW = 8, wallH = 4, wallT = 1.5, wallLife = 6, cooldown = 1.5 },
			bot = { use = "decoy", range = 25 },
		}),
		N15_PartyPopper = d({
			tool = "Party Popper", kind = "lab", v2 = true, uses = 3, cooldown = 0.8,
			action = "act_use", ui = { action = "act_use", rarity = "Common", verb = "confetti burst around you" },
			color = C(255, 220, 90), model = "stripey cone popper, rainbow confetti",
			desc = "POP! Confetti everywhere and a tiny shove for everyone right next to you. Pure celebration. 3 pops.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Use" } },
			sounds = { swing = "Pow", equip = "Equip" },
			lab = { mech = "n15_party", blastR = 5, power = 6, lift = 0.35, cooldown = 0.8 },
			bot = { use = "pulse", range = 6 },
		}),
		N15_FireworkJar = d({
			tool = "Firework Jar", kind = "lab", v2 = true, uses = 2, cooldown = 1.1,
			action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "a jar of bursting rockets" },
			color = C(190, 150, 90), model = "mason jar of bottle rockets, kraft brown + multicolor sticks",
			desc = "Throw the jar: where it lands it bursts into 5 mini-rockets that pop outward in every direction, each a small knock. 2 jars.",
			anims = { idle = H.idle, equip = H.equip, swing = { "N15Throw" } },
			sounds = { swing = "Throw", hit = "Boom", equip = "Equip" },
			lab = { mech = "n15_firework", speed = 48, grav = 55, radius = 0.7, life = 3.0, minis = 5,
				miniSpeedMin = 25, miniSpeedMax = 35, miniGrav = 40, miniR = 3, miniPower = 10, miniLift = 0.4, cooldown = 1.1 },
			bot = { use = "zap", range = 50, min = 12 },
		}),
	}
	local ORDER = {
		"N15_FoamBat", "N15_MeteorMitt", "N15_TideTrident",
		"N15_StormRod", "N15_CocoCannon", "N15_CherryBomb", "N15_ZippyBee",
		"N15_JackBox", "N15_SlimePuddle", "N15_SnapTrap", "N15_TornadoTotem", "N15_SmokePuff",
		"N15_SpringBoots", "N15_AnchorLine", "N15_BalloonBuddy", "N15_EchoBell", "N15_DashSneakers", "N15_PogoStick",
		"N15_CometCaller", "N15_GeyserWhistle", "N15_SnowballRoll", "N15_Boombox",
		"N15_FrostShard", "N15_WebShot", "N15_GumWad", "N15_TetherBall",
		"N15_MagnetMitt", "N15_IceWall", "N15_PartyPopper", "N15_FireworkJar",
	}
	Defs.Nov15Order = ORDER
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(ORDER) do
		local e = ITEMS[id]
		if e and not Defs.Items[id] then
			e.id = id
			Defs.Items[id] = e
			if Defs.ByTool then Defs.ByTool[e.tool] = id end
			local seen, seenL = false, false
			for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
			if not seen then table.insert(Defs.Order, id) end
			for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
			if not seenL then table.insert(Defs.LabOrder, id) end
			if Defs.ShortDesc then
				local v = e.ui.verb
				Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
			end
		end
	end
end
````

## s0042-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Phase1.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `689521c718742ecbe1b136c67cbf771bbfcc7acbaf394dbe2ecc45a752d7ffda`.

````lua
-- ExtraDefs_Phase1. ItemDefs loads every ExtraDefs_* module after the item tables exist
-- (this name sorts after ExtraDefs_OvernightNov15 and before the ZZ anim/FX modules).
-- Attaches role/tier/counter/telegraph, applies ItemPhase1 tuning when ItemPhase1Tune is not explicitly false,
-- and forces Geyser Whistle cooldown parity. Does not remove defs and does not touch anims or sounds.
local Phase1 = require(script.Parent:WaitForChild("ItemPhase1"))

local function tuneOn()
	local ok, RS = pcall(function()
		return game:GetService("ReplicatedStorage")
	end)
	if not ok or not RS then return true end
	local sw = RS:FindFirstChild("ItemPhase1Tune")
	if sw and sw:IsA("BoolValue") then return sw.Value == true end
	return true
end

return function(Defs)
	Phase1.overlay(Defs, { tune = tuneOn() })
end
````

## s0043-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_Roster20.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `ff2c65e960ada14998f1f8e108bf8a859cd214ce7b8b16560dd8710586c74a3a`.

````lua
-- ExtraDefs_Roster20. Registers the 20 live items onto ItemDefs.
-- Numbers, roles and verbs come from ItemRoster20 so the tests and the game share one table.
-- Anim aliases (N15Slam and the rest) are resolved by ExtraDefs_OvernightNov15, which sorts first.
-- Registers existing SFX plus the user-approved private Speed Soda sip trial. No uploads occur here.
local Roster = require(script.Parent:WaitForChild("ItemRoster20"))
local Phase1 = require(script.Parent:WaitForChild("ItemPhase1"))

return function(Defs)
	-- Private audio trial: Soda Can Sip by JumboSizedFish (CC0). Native mix acceptance remains open.
	Defs.Sounds = Defs.Sounds or {}
	Defs.Sounds.SpeedSodaSip = { id = "rbxassetid://102507369615289", vol = 0.5 }
	Defs.LabOrder = Defs.LabOrder or {}
	Defs.Items = Defs.Items or {}
	for _, item in ipairs(Roster.ITEMS) do
		local id = item.id
		local lab = {}
		for k, v in pairs(item.lab) do
			lab[k] = v
		end
		local e = {
			id = id,
			tool = item.tool,
			kind = "lab",
			v2 = true,
			roster20 = true,
			uses = item.uses,
			cooldown = item.cooldown,
			action = item.action,
			ui = { action = item.action, rarity = item.tier, verb = item.verb },
			color = Color3.fromRGB(item.color[1], item.color[2], item.color[3]),
			model = item.tool,
			desc = item.desc,
			anims = { idle = "N15Hold", equip = "N15Equip", swing = { item.anim } },
			sounds = item.sounds,
			lab = lab,
			bot = item.bot,
			role = item.role,
			tier = item.tier,
			counter = item.counter,
			telegraph = item.telegraph,
			timed = item.timed,
			category = item.category,
			source = item.source,
		}
		Defs.Items[id] = e
		if Defs.ByTool then
			Defs.ByTool[e.tool] = id
		end
		local seen = false
		for _, o in ipairs(Defs.Order or {}) do
			if o == id then seen = true end
		end
		if Defs.Order and not seen then
			table.insert(Defs.Order, id)
		end
		local seenL = false
		for _, o in ipairs(Defs.LabOrder) do
			if o == id then seenL = true end
		end
		if not seenL then
			table.insert(Defs.LabOrder, id)
		end
		if Defs.ShortDesc and e.ui and e.ui.verb then
			local v = e.ui.verb
			Defs.ShortDesc[id] = v:sub(1, 1):upper() .. v:sub(2)
		end
	end
	-- Overnight overlay ran before these defs existed. Run it again so the 20 get their cards
	-- and the shelved knock fixes (Shockwave, Whale, Boomerang, Leaf Blower) still apply.
	local tune = true
	local sw = game:GetService("ReplicatedStorage"):FindFirstChild("ItemPhase1Tune")
	if sw and sw:IsA("BoolValue") then tune = sw.Value == true end
	Phase1.overlay(Defs, { tune = tune })
end
````

## s0044-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_ZZAnimsNov11.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `7f44e28774bff17cb6a8e81e9025e92c3e19ca7cf4917de66ead6a7f983066a1`.

````lua
-- ExtraDefs_ZZAnimsNov11 (Tab, Nov 11 2026, SOP Test): the owner 11:25 AM Nov 11, "Check out this video to improve the animations in the
-- game ... All the animations I mean everything". The item animations are now hand-keyed in Blender (anticipation, overshoot,
-- follow-through, eased arcs) and uploaded as Roblox Animations. This module only swaps animation ids / names:
--   * the shared item hold + equip (every item) get the new keyframed versions (the hold still keys ONLY the right shoulder,
--     same base pose, so every item's grip sits exactly where it did);
--   * the shared use clips every other item plays (throw, place, self-use, point-and-fire, bat swing, feather flick) are
--     redone, each reaching its release / hit frame when the item's action actually happens;
--   * the five Nov 11 remodeled items get their own use animation (soap side-arm throw, board hop-on, duck set-down,
--     bridge bowl-out, two-handed log shove). The ridden board's stance loop is played by StarterPlayerScripts.AnimsNov11Client.
-- Sorted last of the ExtraDefs_ modules (ItemDefs requires them by name order), so it sees every item.
-- VISUAL ONLY: the action still fires at the same instant (each new clip reaches its release frame by ~0.07 s); no stat,
-- cooldown, hitbox or timing is read or written. Bots are R15 and read Defs.Anims.R15: they get R15 copies of the same clips.
-- SWITCH: ReplicatedStorage.AnimsNov11 (BoolValue). false (or missing) = this module changes nothing (the previous anims).
return function(Defs)
	local RS = game:GetService("ReplicatedStorage")
	local flag = RS:FindFirstChild("AnimsNov11")
	if not flag and game:GetService("RunService"):IsClient() then
		pcall(function() flag = RS:WaitForChild("AnimsNov11", 3) end)
	end
	if not (flag and flag:IsA("BoolValue") and flag.Value) then return end
	local A = "rbxassetid://"
	local NEW = {
		HoldShared = A .. "80563186066122",
		HoldSharedEquip = A .. "90376935517192",
		N11BoardHop = A .. "97475921576977",
		N11BoardRide = A .. "83648326123763",
		N11BridgeRoll = A .. "95666199011213",
		N11DuckPlace = A .. "101949966469409",
		N11HammerSlam = A .. "70829818410008",
		N11LogShove = A .. "90959656752124",
		N11OrbSlam = A .. "96445609116628",
		N11SoapThrow = A .. "104385907717272",
		N11TossMitts = A .. "100992739421904",
		N11Uppercut = A .. "118185866181589",
		N11HitFront = A .. "87957147753638", -- hit reactions (played by AnimsNov11Client)
		N11HitBack = A .. "118123483482186",
		N11KeyCatch = A .. "112015316866163", -- Keyboard Warrior lands on her key caps (AnimsNov11Client)
		RvDrink = A .. "100221713054253",
		RvGunFire = A .. "107312028947329",
		RvPlace = A .. "78318981959446",
		RvSwordSlash1 = A .. "99071429110768",
		RvSwordSlash2 = A .. "114907188335459",
		RvThrowRelease = A .. "121006268121739",
	}
	local NEW15 = { -- R15 copies (retargeted from the same keys; elbows/knees left to the base anim) for the R15 bots
		HoldShared = A .. "87250400695556",
		HoldSharedEquip = A .. "129658125712662",
		N11BoardHop = A .. "94517744186599",
		N11BoardRide = A .. "118129831116797",
		N11BridgeRoll = A .. "102194391813552",
		N11DuckPlace = A .. "70562274710508",
		N11HammerSlam = A .. "88562752618867",
		N11LogShove = A .. "81316058021755",
		N11OrbSlam = A .. "89514852205738",
		N11SoapThrow = A .. "90043377798780",
		N11TossMitts = A .. "107799960418670",
		N11Uppercut = A .. "77299809049841",
		N11HitFront = A .. "86271912440466",
		N11HitBack = A .. "128202757162326",
		N11KeyCatch = A .. "127539433209333",
		RvDrink = A .. "130869266013501",
		RvGunFire = A .. "133833405512564",
		RvPlace = A .. "107426403658611",
		RvSwordSlash1 = A .. "76548215172591",
		RvSwordSlash2 = A .. "96085082388796",
		RvThrowRelease = A .. "140485159852856",
	}
	Defs.AnimsNov11 = { new = NEW, new15 = NEW15, old = {}, old15 = {} }
	Defs.Anims.R15 = Defs.Anims.R15 or {}
	for name, idv in pairs(NEW15) do
		Defs.AnimsNov11.old15[name] = Defs.Anims.R15[name]
		Defs.Anims.R15[name] = idv
	end
	Defs.Anims.R6 = Defs.Anims.R6 or {}
	for name, idv in pairs(NEW) do
		Defs.AnimsNov11.old[name] = Defs.Anims.R6[name]
		Defs.Anims.R6[name] = idv
	end
	-- the five remodeled items: their own use clip (by tool name, so the item ids can stay whatever they are)
	local USE = { ["Soap Bar"] = "N11SoapThrow", ["Hover Board"] = "N11BoardHop", ["Decoy Duck"] = "N11DuckPlace",
		["Bridge Roll"] = "N11BridgeRoll", ["Rolling Log"] = "N11LogShove",
		-- the four "slam" items each hit at their own moment, so each gets a clip with its impact on that frame
		["Squeaky Hammer"] = "N11HammerSlam", -- hit at 0.28 s (its windup)
		["Toss Mitts"] = "N11TossMitts", -- grab at 0.20 s
		["Uppercut Mitt"] = "N11Uppercut", -- hit at 0.15 s
		["Shockwave Orb"] = "N11OrbSlam" } -- blasts at once
	for _, d in pairs(Defs.Items or {}) do
		local nm = d.tool and USE[d.tool]
		if nm and type(d.anims) == "table" then
			local a = table.clone(d.anims)
			-- bots are R15 and read Defs.Anims.R15[name]: until an R15 copy of the new clip exists there, the bot keeps the
			-- old swing clip under the new name (so it still swings exactly as before)
			local was = type(a.swing) == "table" and a.swing[1] or a.swing
			Defs.Anims.R15 = Defs.Anims.R15 or {}
			if not Defs.Anims.R15[nm] and type(was) == "string" and Defs.Anims.R15[was] then Defs.Anims.R15[nm] = Defs.Anims.R15[was] end
			a.swing = { nm }
			d.anims = a
		end
	end
end
````

## s0045-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_ZZZFXNov12.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `32037750262163a9acae13fa616e49af7154d9771bec5126d436cbc3990b79ef`.

````lua
-- ExtraDefs_ZZZFXNov12 (Tab, Nov 12 2026 overnight, SOP Test): the owner Nov 11, "Give each item one clear sequence ... the sound,
-- pose, trail and hit feedback need to line up with the real server action". Sorted after ExtraDefs_ZZAnimsNov11, so it sees every
-- item. ONLY swaps which use clip a few kept items play (hand-keyed in Blender on the R6 rig, R15 copies for the R15 bots):
--   Star Shower / Big Gust / Snow Globe / Shuffle: N12Summon (punch the item up at the sky; they all used the "drink" clip)
--   Whale Call: N12HornCall (horn to the lips, blow, point at the target pillar; was "drink")
--   Leaf Blower: N12Blower (a braced 2.6 s two-hand hold for the 2.5 s stream; was a 0.5 s point-and-fire, the arm dropped mid-stream)
--   Boomerang: N12BoomThrow (flat side-arm frisbee whip), Grapple Plunger: N12PlungerShot (aimed shot + recoil),
--   Swap: N12SwapZap (jab + flick)
-- Every clip reaches its release pose by ~0.07 s: the action still fires the instant the clip starts, as before. No stat,
-- cooldown, hitbox or timing is read or written.
-- SWITCH: ReplicatedStorage.ItemFXNov12 (BoolValue). false (or missing) = nothing here changes anything.
return function(Defs)
	local RS = game:GetService("ReplicatedStorage")
	local flag = RS:FindFirstChild("ItemFXNov12")
	if not flag and game:GetService("RunService"):IsClient() then
		pcall(function() flag = RS:WaitForChild("ItemFXNov12", 3) end)
	end
	if not (flag and flag:IsA("BoolValue") and flag.Value) then return end
	local A = "rbxassetid://"
	local NEW = {
		N12Summon = A .. "139038657877621", N12HornCall = A .. "104431210999579", N12Blower = A .. "98025952823539",
		N12BoomThrow = A .. "86595684746444", N12PlungerShot = A .. "135087474153592", N12SwapZap = A .. "102394671366918",
	}
	local NEW15 = {
		N12Summon = A .. "85707533152967", N12HornCall = A .. "116311364197742", N12Blower = A .. "134187235612489",
		N12BoomThrow = A .. "128636687198766", N12PlungerShot = A .. "73424858880470", N12SwapZap = A .. "89848414455150",
	}
	Defs.Anims.R6 = Defs.Anims.R6 or {}
	Defs.Anims.R15 = Defs.Anims.R15 or {}
	for n, v in pairs(NEW) do Defs.Anims.R6[n] = v end
	for n, v in pairs(NEW15) do Defs.Anims.R15[n] = v end
	Defs.ItemFXNov12 = { new = NEW, new15 = NEW15, swapped = {} }
	local USE = { ["Star Shower"] = "N12Summon", ["Big Gust"] = "N12Summon", ["Snow Globe"] = "N12Summon", ["Shuffle"] = "N12Summon",
		["Whale Call"] = "N12HornCall", ["Leaf Blower"] = "N12Blower", ["Boomerang"] = "N12BoomThrow",
		["Grapple Plunger"] = "N12PlungerShot", ["Swap"] = "N12SwapZap" }
	for id, d in pairs(Defs.Items or {}) do
		local nm = d.tool and USE[d.tool]
		if nm and type(d.anims) == "table" then
			local a = table.clone(d.anims)
			Defs.ItemFXNov12.swapped[id] = type(a.swing) == "table" and a.swing[1] or a.swing
			a.swing = { nm }
			d.anims = a
		end
	end
end
````

## s0046-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_ZZZOpt123Nov12.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `948176fc82f2eb732eac885b15763a955ef898c65e6334ee06bef28e8c0fc066`.

````lua
-- Last-of-ExtraDefs, scoped to the three-item switch. Banana first; other two still use existing paths.
return function(Defs)
 local RS = game:GetService("ReplicatedStorage")
 local f = RS:FindFirstChild("Options123Nov12")
 if not (f and f:IsA("BoolValue") and f.Value) then return end
 local d = Defs.Items.BananaPeel
 if not d then return end
 Defs.Anims.R6.N12BananaUse = "rbxassetid://108651319827974"
 -- Keep existing R15 bot animation; this upload is specifically the requested R6 use clip.
 Defs.Anims.R15.N12BananaUse = Defs.Anims.R15[d.anims.use]
 d.anims = table.clone(d.anims)
 d.anims.use = "N12BananaUse"
 d.anims.fire = "N12BananaUse"
 d.desc = "Throw or place two peels. Anyone who steps on one slips, spins, and slides in their movement direction."
 local b = Defs.Items.BubbleWand
 if b then
  Defs.Anims.R6.N12BubbleUse = "rbxassetid://133827717890286"
  Defs.Anims.R15.N12BubbleUse = Defs.Anims.R15[b.anims.swing[1]]
  b.anims = table.clone(b.anims) b.anims.swing = {"N12BubbleUse"}
  b.lab = table.clone(b.lab)
  b.lab.trapTime = 2 b.lab.rise = 10 b.lab.riseTime = .7 b.lab.drift = 11 b.lab.escape = 1.5
  b.desc = "Cast a bubble. The first enemy it touches floats up and away for 2 seconds, then pops."
 end
 local t = Defs.Items.Trampoline
 if t then
  Defs.Anims.R6.N12TrampolineUse = "rbxassetid://81934947179528"
  Defs.Anims.R15.N12TrampolineUse = Defs.Anims.R15[t.anims.swing[1]]
  t.anims = table.clone(t.anims) t.anims.swing = {"N12TrampolineUse"}
  t.lab = table.clone(t.lab) t.lab.life = 8
  t.bot = table.clone(t.bot) t.bot.use = "melee" t.bot.range = 12
  t.desc = "Place a trampoline. Anyone bounces high, enemies fly outward. Pops after 3 bounces or 8 seconds."
 end
end
````

