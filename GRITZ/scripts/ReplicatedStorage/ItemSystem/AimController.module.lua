-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.ItemSystem.AimController (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- AimController (Tab, v96 item overhaul): the ONE BedWars-style aiming system every ranged / throwable item shares.
-- Hold (mouse button, screen touch, gamepad R2 or the mobile FIRE button) to draw: the camera eases over the right
-- shoulder, the character turns with the camera, and a thin clean white arc shows exactly where the shot will fly
-- (same Ballistics path the server simulates), fading at the end with a small landing ring. Release to fire.
-- v194: the shot is launched with Ballistics.aimDir (per-item assist from Defs.Ballistics): guns fly straight to the aim
-- point, bows are drop-corrected, thrown things keep a real arc. No crosshair (the arc + ring are the aim).
-- v196: touch aims from the finger (tap = fire at the tapped spot, hold = arc follows the finger), see AimInput.
-- v359 (the owner, Oct 19: "too fidgety rn on mobile ... I don't want it to lock on players ... aim assist where it's like slower on the
-- crosshair part"): the v194 aim SNAP is gone (the aim point used to jump onto the middle of anyone within 2.5 deg / 1.4 studs of the
-- centre ray - a small lock-on, and the arc popped on and off them as you moved). Aim help is now SLOWDOWN only (AimCamera + AimCore).
-- Touch and controller aim from the middle of the screen (a clean crosshair shows while you draw); the PC mouse aims where it points
-- (shift lock = the middle). The character turns to the aim smoothly (no per-frame snap), and each item draws its own indicator from
-- data (AimIndicators: line / arc / lob + landing circle at the real effect size / cone / ring / dash ...).
-- Usage: local aim = AimController.new(def, getOrigin) ; aim:begin() ; aim:update() every frame ; aim:release() -> origin, dir, charge
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Ballistics = require(script.Parent:WaitForChild("Ballistics"))
local AimCore = require(script.Parent:WaitForChild("AimCore")) -- v359
local AimIndicators = require(script.Parent:WaitForChild("AimIndicators")) -- v359

local AimController = {}
AimController.__index = AimController

local SHOULDER = Vector3.new(1.7, 0.35, 0)
local FOV_DROP = 6
local LINE = Color3.fromRGB(255, 255, 255)
local FULL = Color3.fromRGB(255, 226, 120)

local player = Players.LocalPlayer

-- v359: the arc + landing ring are drawn by AimIndicators (per-item type and size); the Boomerang-style path keeps its segments below
local function ensureVisuals() end
-- v107: items that don't fly a parabola (the Boomerang's out-and-back loop) preview their path as a chain of short
-- straight beam segments instead of the one curved arc beam
local SEGS = 18
local segA, segB
local function ensureSegments()
	if segA and segA[1] and segA[1].Parent then return end
	local terrain = Workspace.Terrain
	segA, segB = {}, {}
	for i = 0, SEGS do
		local a = Instance.new("Attachment") a.Name = "SOPAimSeg" .. i a.Parent = terrain
		segA[i] = a
	end
	for i = 1, SEGS do
		local b = Instance.new("Beam")
		b.Name = "SOPAimSegBeam" .. i
		b.Attachment0 = segA[i - 1] b.Attachment1 = segA[i]
		b.Width0 = 0.11 b.Width1 = 0.11
		b.FaceCamera = true b.Segments = 1
		b.LightEmission = 1 b.LightInfluence = 0 b.Brightness = 2
		b.Color = ColorSequence.new(LINE)
		b.Enabled = false
		b.Parent = terrain
		segB[i] = b
	end
end
local function hideSegments()
	if segB then for i = 1, SEGS do segB[i].Enabled = false end end
end

function AimController.new(def, getOrigin, id)
	local self = setmetatable({}, AimController)
	self.def = def
	self.id = id -- v359: the item id picks its aim indicator (AimCore.INDICATORS)
	self.getOrigin = getOrigin
	self.charging = false
	self.charge = 0
	return self
end

local function castParams()
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { Workspace.CurrentCamera }
	if player.Character then table.insert(ex, player.Character) end
	local pf = Workspace:FindFirstChild("SOPProjectiles")
	if pf then table.insert(ex, pf) end
	local fx = Workspace:FindFirstChild("SOPItemFX")
	if fx then table.insert(ex, fx) end
	p.FilterDescendantsInstances = ex
	p.IgnoreWater = true
	return p
end
AimController.castParams = castParams

-- the screen point you aim with: the mouse cursor on PC (unless shift lock / first person locks it to the centre),
-- the screen centre on touch and gamepad. v194: no crosshair is drawn anywhere (the owner); on PC the normal mouse
-- cursor is the pointer, on touch / gamepad the arc + landing ring that appear while you draw are the aim.
-- v196 (touch aim, AimInput): an override aims from a finger's screen point ({x, y}) or at a fixed world point
-- ({world, assist}: a tap); nil = the normal device aim
local override = nil
function AimController.setOverride(o) override = o end
function AimController.hasOverride() return override ~= nil end
local function padInput()
	local ok, lit = pcall(function() return UserInputService:GetLastInputType() end)
	return ok and string.find(tostring(lit), "Gamepad", 1, true) ~= nil
end
AimController.padInput = padInput
function AimController.screenPoint()
	local cam = Workspace.CurrentCamera
	local vp = cam.ViewportSize
	if override and override.x then return override.x, override.y, true end
	if not padInput() and UserInputService.MouseEnabled and not UserInputService.TouchEnabled and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		local m = UserInputService:GetMouseLocation()
		return m.X, m.Y, false
	end
	return vp.X / 2, vp.Y / 2, true
end

-- v359: no snap / magnet any more (AimController.assistTarget is gone): the aim point is exactly where the crosshair / cursor is.
local function isCharacterPart(inst)
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end
AimController.isCharacterPart = isCharacterPart

-- where you are aiming in the world (v194: def lets an arcing item aim at a sensible distance when the ray hits sky)
local NO_HIT_RANGE = 80
function AimController.aimPoint(params, def)
	local cam = Workspace.CurrentCamera
	if override and override.world then -- v196: a tap's world point (already assisted when it was tapped)
		local o = cam.CFrame.Position
		local d = override.world - o
		return override.world, { Origin = o, Direction = d.Magnitude > 1e-3 and d.Unit or cam.CFrame.LookVector }, true
	end
	local sx, sy = AimController.screenPoint()
	local ray = cam:ViewportPointToRay(sx, sy)
	params = params or castParams()
	local res = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	if res then return res.Position, ray, false end
	local far = (def and def.proj and (def.proj.gravity or 0) > 1e-3) and NO_HIT_RANGE or 1000
	return ray.Origin + ray.Direction.Unit * far, ray, false
end

-- the camera's resting FOV / offset, read only when no aim tween is moving them (so quick re-draws never drift them)
local baseFov, baseOffset, settleAt = nil, nil, 0

function AimController:begin()
	if self.charging then return end
	ensureVisuals()
	self.charging = true
	self.t0 = os.clock()
	self.charge = 0
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	self.hum = hum
	local cam = Workspace.CurrentCamera
	local settled = os.clock() >= settleAt
	if settled or not baseFov then baseFov = cam.FieldOfView end
	if hum then
		if settled or not baseOffset then baseOffset = hum.CameraOffset end
		self.prevAuto = hum.AutoRotate
		hum.AutoRotate = false
		if self.offTween then self.offTween:Cancel() end
		self.offTween = TweenService:Create(hum, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CameraOffset = baseOffset + SHOULDER })
		self.offTween:Play()
	end
	if self.fovTween then self.fovTween:Cancel() end
	self.fovTween = TweenService:Create(cam, TweenInfo.new(self.def.chargeTime or 0.6, Enum.EasingStyle.Quad), { FieldOfView = baseFov - FOV_DROP })
	self.fovTween:Play()
	settleAt = math.huge
	self.lastT = os.clock()
	self.spec = AimCore.indicatorFor(self.id or (self.def and self.def.id), self.def)
end

function AimController:_restore()
	local hum = self.hum
	if hum and hum.Parent then
		if self.offTween then self.offTween:Cancel() end
		self.offTween = TweenService:Create(hum, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CameraOffset = baseOffset or Vector3.zero })
		self.offTween:Play()
		if self.prevAuto ~= nil then hum.AutoRotate = self.prevAuto end
	end
	local cam = Workspace.CurrentCamera
	if self.fovTween then self.fovTween:Cancel() end
	if baseFov then
		self.fovTween = TweenService:Create(cam, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { FieldOfView = baseFov })
		self.fovTween:Play()
	end
	settleAt = os.clock() + 0.3
	AimIndicators.hide()
	hideSegments()
end

-- returns origin, dir, charge for the current frame (also draws the arc)
function AimController:update()
	if not self.charging then return nil end
	local def = self.def
	self.charge = math.clamp((os.clock() - self.t0) / (def.chargeTime or 0.6), 0, 1)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local tnow = os.clock()
	local dt = math.clamp(tnow - (self.lastT or tnow), 0, 0.1)
	self.lastT = tnow
	-- the body faces where you aim (the camera direction, or the mouse ray on PC); v359: a smooth turn, not a per-frame snap
	local params = castParams()
	local target, ray = AimController.aimPoint(params, def)
	local look = ray.Direction.Unit
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > 0.05 then
		local curF = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		local want = flat.Unit
		local face = want
		if curF.Magnitude > 0.05 and dt > 0 then
			local k = 1 - math.exp(-dt / AimCore.CONFIG.bodyTurnTau)
			local mixed = curF.Unit:Lerp(want, k)
			if mixed.Magnitude > 0.05 and curF.Unit:Dot(want) > -0.95 then face = mixed.Unit end
		end
		root.CFrame = CFrame.lookAt(root.Position, root.Position + face)
	end
	local origin = self.getOrigin()
	local charge = math.max(self.charge, def.minCharge or 0)
	local speed = Ballistics.speedFor(def.proj, charge)
	-- v194: the launch corrects the drop by the item's assist (guns / bows: lands exactly on the aim point)
	local dir = (target - origin).Magnitude >= 1 and Ballistics.aimDir(def.proj, origin, target, speed, override and override.assist) or look
	dir = dir.Unit
	local v0 = dir * speed
	local spec = self.spec or AimCore.indicatorFor(self.id or def.id, def)
	self.spec = spec
	if def.proj.path then -- v107 Boomerang: preview the whole out-and-back loop, cut where it would hit a wall
		ensureSegments()
		AimIndicators.hide()
		local T = Ballistics.pathLife(def.proj, v0)
		local full = self.charge >= 1
		local prev = origin
		local stopped = false
		segA[0].WorldPosition = origin
		for i = 1, SEGS do
			local p = Ballistics.pathPos(def.proj, origin, v0, T * i / SEGS)
			if not stopped then
				local r = Workspace:Raycast(prev, p - prev, params)
				if r then p = r.Position stopped = true end
			else
				p = prev
			end
			segA[i].WorldPosition = p
			local b = segB[i]
			b.Enabled = (p - prev).Magnitude > 0.05
			b.Color = ColorSequence.new(full and FULL or LINE)
			local k0, k1 = (i - 1) / SEGS, i / SEGS -- fades out along the way back
			b.Transparency = NumberSequence.new(0.1 + 0.6 * k0, 0.1 + 0.6 * k1)
			prev = p
		end
		return origin, dir, charge
	end
	local g = def.proj.gravity
	local t1, hitPos, hitInst, normal = Ballistics.trace(origin, v0, g, def.proj.life, 1 / 30, function(a, b)
		local r = Workspace:Raycast(a, b - a, params)
		if r then return r.Position, r.Instance, r.Normal end
		return nil
	end)
	t1 = math.max(t1, 0.02)
	local c0, c1, cf0, cf1 = Ballistics.beamCurve(origin, v0, g, t1)
	local feet = root.Position - Vector3.new(0, 2.9, 0)
	self.lastDraw = { spec = spec, hitPos = hitInst and hitPos or nil, t1 = t1 }
	AimIndicators.draw(spec, {
		origin = origin, c0 = c0, c1 = c1, cf0 = cf0, cf1 = cf1,
		hitPos = hitInst and hitPos or nil, hitNormal = normal or Vector3.new(0, 1, 0),
		full = self.charge >= 1, ground = feet, look = flat.Magnitude > 0.05 and flat.Unit or nil,
	})
	return origin, dir, charge
end

function AimController:release()
	if not self.charging then return nil end
	local origin, dir, charge = self:update()
	self.charging = false
	self:_restore()
	return origin, dir, charge
end

function AimController:cancel()
	if not self.charging then return end
	self.charging = false
	self:_restore()
end

return AimController
