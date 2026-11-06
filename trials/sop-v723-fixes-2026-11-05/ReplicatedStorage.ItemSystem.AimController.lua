-- [!] STAGED CANDIDATE - NOT LIVE. Unpublished preview/server origin-parity correction (muzzle snap mirror). The live game runs the stock version of this file; see README.md.
-- AimController (Tab, v96 item overhaul; REAL AIM rework, overnight Nov 2 2026): the ONE aiming system every ranged / throwable item
-- shares, built the way the Bow aims. Nguyen (Nov 1, 10:56 PM): "every crosshair and aiming system should be like the bow system with
-- some exceptions for like example the firework launcher or other shi where u throw it ... fix it so its much more smooth and doesn't
-- lock in on players on mobile and other devices make it a real aiming system bro no dumb shi".
--   * AIM = the crosshair (AimCrosshair): the screen centre on touch, controller and shift lock; the cursor on a free PC mouse.
--   * The shot ray-casts from the CAMERA through that screen point (starting at your character's depth, so a wall or pillar behind
--     you never eats the shot) and the projectile flies from your hand toward the point it hits. Ballistics.aimDir solves the launch
--     so a straight shot (Bow, Hookshot, Swap Blaster, Freeze Ray, Rubber Ball) lands ON the crosshair; thrown things keep a real lob.
--   * Straight shots show the crosshair (+ a charge ring that fills, gold when full) and a small white hit dot. Thrown things
--     (Fireball, Black Hole Bomb, Banana Peel, Launch Pad, Jelly Wall, Mirror Decoy, Firework Rocket) also show ONE clean preview:
--     a thin white dotted arc along the exact path the server flies + a small landing ring at the real effect size.
--   * NO aim assist: no snap, no slowdown, no auto-turn, no target pick. The camera never moves by itself; the character's yaw eases
--     to the aim (no per-frame snap, no 180-degree flips).
-- Usage (unchanged): local aim = AimController.new(def, getOrigin, id) ; aim:begin() ; aim:update() every frame ;
--   aim:release() -> origin, dir, charge ; aim:cancel()
-- New helpers for other scripts: AimController.aimRay(), AimController.aimDirFrom(origin, def?), AimController.style(def, id)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Ballistics = require(script.Parent:WaitForChild("Ballistics"))
local AimCore = require(script.Parent:WaitForChild("AimCore")) -- v359
local AimIndicators = require(script.Parent:WaitForChild("AimIndicators")) -- v359
local AimCrosshair = nil
pcall(function() AimCrosshair = require(script.Parent:WaitForChild("AimCrosshair", 5)) end)

local AimController = {}
AimController.__index = AimController

local SHOULDER = Vector3.new(1.7, 0.35, 0)
local FOV_DROP = 5

local player = Players.LocalPlayer

function AimController.new(def, getOrigin, id)
	local self = setmetatable({}, AimController)
	self.def = def
	self.id = id -- the item id picks its aim look (AimCore.INDICATORS)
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

-- the screen point you aim with: the mouse cursor on a free PC mouse, the screen centre on touch, gamepad, shift lock and
-- first person. (v196 override kept for old callers: {x, y} = a screen point, {world} = a fixed world point)
local override = nil
function AimController.setOverride(o) override = o end
function AimController.hasOverride() return override ~= nil end
local function padInput()
	local ok, lit = pcall(function() return UserInputService:GetLastInputType() end)
	return ok and string.find(tostring(lit), "Gamepad", 1, true) ~= nil
end
AimController.padInput = padInput
function AimController.freeMouse()
	return not padInput() and UserInputService.MouseEnabled and not UserInputService.TouchEnabled
		and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter
end
function AimController.screenPoint()
	local cam = Workspace.CurrentCamera
	local vp = cam.ViewportSize
	if override and override.x then return override.x, override.y, true end
	if AimController.freeMouse() then
		local m = UserInputService:GetMouseLocation()
		return m.X, m.Y, false
	end
	return vp.X / 2, vp.Y / 2, true
end

local function isCharacterPart(inst)
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end
AimController.isCharacterPart = isCharacterPart

-- the camera ray through the crosshair. Its cast starts at your character's depth along the ray (minus a little), so nothing
-- between the camera and you (a pillar behind you, a wall you back into) is ever "what you aim at".
function AimController.aimRay()
	local cam = Workspace.CurrentCamera
	local sx, sy = AimController.screenPoint()
	local ray = cam:ViewportPointToRay(sx, sy)
	local dir = ray.Direction.Unit
	local start = ray.Origin
	local char = player.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if head then
		local along = (head.Position - ray.Origin):Dot(dir)
		if along > 1.5 then start = ray.Origin + dir * (along - 1.5) end
	end
	return ray, start, dir
end

-- where you are aiming in the world: the first thing the crosshair ray hits (def lets an arcing item aim at a sensible
-- distance when the ray hits sky). Returns point, ray (the camera's own ray), overridden
local NO_HIT_RANGE = 80
function AimController.aimPoint(params, def)
	local cam = Workspace.CurrentCamera
	if override and override.world then
		local o = cam.CFrame.Position
		local d = override.world - o
		return override.world, { Origin = o, Direction = d.Magnitude > 1e-3 and d.Unit or cam.CFrame.LookVector }, true
	end
	local ray, start, dir = AimController.aimRay()
	params = params or castParams()
	local res = Workspace:Raycast(start, dir * 1000, params)
	if res then return res.Position, ray, false, res end
	local far = (def and def.proj and (def.proj.gravity or 0) > 1e-3) and NO_HIT_RANGE or 1000
	return start + dir * far, ray, false
end

-- the unit direction from `origin` (your hand / head / root) to the point under the crosshair (lab items and new items use it)
function AimController.aimDirFrom(origin, def)
	local target, ray = AimController.aimPoint(nil, def)
	local d = target - origin
	if d.Magnitude < 1 then return ray.Direction.Unit, target end
	return d.Unit, target
end

-- "straight" | "arc" | "none" (AimCore.styleFor)
function AimController.style(def, id) return AimCore.styleFor(id or (def and def.id), def) end

-- the camera's resting FOV / offset, read only when no aim ease is moving them (so quick re-draws never drift them)
local baseFov, baseOffset, settleAt = nil, nil, 0

-- feel2 (Nov 2 2026, "much more smooth"): the over-the-shoulder shift while drawing is eased every frame in CAMERA space.
-- Before, it was a 0.18 s tween of Humanoid.CameraOffset, which Roblox applies in the ROOT's space: while the body was still
-- easing round after a quick turn, the camera slid sideways on its own and the crosshair point drifted. Now the shift is
-- always "to the camera's right", so turning the body never moves the camera, and it eases in/out with a smoothstep
-- (0.3 s in, 0.25 s out), so the draw never snaps. A free PC mouse gets no shift and no zoom (the world must not slide
-- under the cursor).
local SH_IN, SH_OUT = 0.3, 0.25
local sh = { p = 0, want = 0, hum = nil, bound = false }
local RunService = game:GetService("RunService")
local function shoulderVec(hum, k)
	local char = hum and hum.Parent
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = Workspace.CurrentCamera
	if not root or not cam then return Vector3.zero end
	local r = cam.CFrame.RightVector
	r = Vector3.new(r.X, 0, r.Z)
	r = r.Magnitude > 1e-3 and r.Unit or Vector3.new(1, 0, 0)
	local world = r * (SHOULDER.X * k) + Vector3.new(0, SHOULDER.Y * k, 0)
	return root.CFrame:VectorToObjectSpace(world)
end
function AimController._shoulderStep(dt)
	local hum = sh.hum
	if not hum or not hum.Parent or (hum.Health or 0) <= 0 then
		sh.p, sh.want, sh.hum = 0, 0, nil
		return false
	end
	dt = math.clamp(dt or 0, 0, 0.1)
	-- first person (zoomed all the way in): no shoulder shift (it would put the view beside your own head); eases out/in
	local cam = Workspace.CurrentCamera
	local want = sh.want
	if cam and cam.Focus and (cam.CFrame.Position - cam.Focus.Position).Magnitude < 1.5 then want = 0 end
	if want > sh.p then sh.p = math.min(want, sh.p + dt / SH_IN) elseif want < sh.p then sh.p = math.max(want, sh.p - dt / SH_OUT) end
	local k = sh.p * sh.p * (3 - 2 * sh.p) -- smoothstep: starts and ends at rest, no jolt
	if sh.p <= 0 and sh.want <= 0 then
		hum.CameraOffset = baseOffset or Vector3.zero
		sh.hum = nil
		return false
	end
	hum.CameraOffset = (baseOffset or Vector3.zero) + shoulderVec(hum, k)
	return true
end
AimController._sh = sh
local function shoulderBind()
	if sh.bound then return end
	sh.bound = true
	local function step(dt) pcall(AimController._shoulderStep, dt) end
	-- just BEFORE Roblox's camera, so the camera uses this frame's shift
	if not pcall(function() RunService:BindToRenderStep("SOPAimShoulder", Enum.RenderPriority.Camera.Value - 1, step) end) then
		RunService.RenderStepped:Connect(step)
	end
end

function AimController:begin()
	if self.charging then return end
	self.charging = true
	self.t0 = os.clock()
	self.charge = 0
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	self.hum = hum
	local cam = Workspace.CurrentCamera
	local settled = os.clock() >= settleAt
	if settled or not baseFov then baseFov = cam.FieldOfView end
	local free = AimController.freeMouse()
	if hum then
		if sh.hum ~= hum or sh.p <= 0 then baseOffset = hum.CameraOffset; sh.p = (sh.hum == hum) and sh.p or 0 end
		self.prevAuto = hum.AutoRotate
		hum.AutoRotate = false
		sh.hum = hum
		sh.want = free and 0 or 1
		shoulderBind()
	end
	if self.fovTween then self.fovTween:Cancel() end
	-- a small zoom while drawing, only when the aim is the screen centre (a zoom would slide the world under a free mouse cursor);
	-- a gentle sine ease that finishes a little before full draw (no snap at the start, no lurch at the end)
	if not free then
		local t = math.clamp((self.def.chargeTime or 0.6) * 0.85, 0.3, 0.8)
		self.fovTween = TweenService:Create(cam, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { FieldOfView = baseFov - FOV_DROP })
		self.fovTween:Play()
	end
	settleAt = math.huge
	self.lastT = os.clock()
	self.spec = AimCore.indicatorFor(self.id or (self.def and self.def.id), self.def)
	-- the crosshair ring shows the draw for items that really charge (a 0.1 s "tap" item has nothing to fill)
	self.showRing = (self.def.chargeTime or 0) >= 0.25 and (self.def.minCharge or 0) < 1
end

function AimController:_restore()
	local hum = self.hum
	if hum and hum.Parent then
		if sh.hum == hum then sh.want = 0 end -- eases back out (camera space), then the resting offset is put back exactly
		if self.prevAuto ~= nil then hum.AutoRotate = self.prevAuto end
	end
	local cam = Workspace.CurrentCamera
	if self.fovTween then self.fovTween:Cancel() end
	if baseFov then
		self.fovTween = TweenService:Create(cam, TweenInfo.new(SH_OUT, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { FieldOfView = baseFov })
		self.fovTween:Play()
	end
	settleAt = os.clock() + 0.3
	AimIndicators.hide()
	if AimCrosshair then AimCrosshair.setCharge("AimController", nil) end
end

-- the body's yaw eases toward the aim: exponential, wrapped (no 180-degree snap, no jitter), only ever a yaw (never tilts you)
local function wrap(a)
	while a > math.pi do a -= 2 * math.pi end
	while a < -math.pi do a += 2 * math.pi end
	return a
end
function AimController.turnStep(curLook, wantLook, dt, tau)
	local cy = math.atan2(-curLook.X, -curLook.Z)
	local wy = math.atan2(-wantLook.X, -wantLook.Z)
	local k = (tau and tau > 0) and (1 - math.exp(-math.max(dt, 0) / tau)) or 1
	return wrap(cy + wrap(wy - cy) * k)
end

-- returns origin, dir, charge for the current frame (also draws the aim look)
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
	local params = castParams()
	local target, ray = AimController.aimPoint(params, def)
	local look = ray.Direction.Unit
	local flat = Vector3.new(look.X, 0, look.Z)
	-- the body faces where you aim, smoothly (never while knocked flat / seated: that would fight the physics)
	local hum = self.hum
	local limp = hum ~= nil and (hum.PlatformStand == true or hum.Sit == true)
	if flat.Magnitude > 0.05 and not limp then
		local lv = root.CFrame.LookVector
		local curF = Vector3.new(lv.X, 0, lv.Z)
		local yaw
		if curF.Magnitude > 0.05 then yaw = AimController.turnStep(curF.Unit, flat.Unit, dt, AimCore.CONFIG.bodyTurnTau)
		else yaw = math.atan2(-flat.X, -flat.Z) end
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	end
	local muzzle = self.getOrigin()
	local origin = muzzle
	do -- staged (unpublished): preview the path the SERVER will fly. ItemHandler's fire handler snaps a muzzle that is
		-- >8 studs from the head or wall-occluded to the head, but keeps the client-sent direction. Mirror exactly that:
		-- origin snaps the same way (same constants, same order, same raycast rule: Exclude {char, SOPProjectiles},
		-- IgnoreWater) while the direction below still comes from the real muzzle, so the launch state is byte-for-byte
		-- what the server would compute today. release() sends the snapped origin; the server would snap it anyway.
		local head = char:FindFirstChild("Head") or root
		if (origin - head.Position).Magnitude > 8 then origin = head.Position end
		if (origin - head.Position).Magnitude > 0.05 then
			local sp = RaycastParams.new()
			sp.FilterType = Enum.RaycastFilterType.Exclude
			local sfx = { char }
			local pj = Workspace:FindFirstChild("SOPProjectiles")
			if pj then table.insert(sfx, pj) end
			sp.FilterDescendantsInstances = sfx
			sp.IgnoreWater = true
			if Workspace:Raycast(head.Position, origin - head.Position, sp) then origin = head.Position end
		end
	end
	local charge = math.max(self.charge, def.minCharge or 0)
	local speed = Ballistics.speedFor(def.proj, charge)
	-- the launch solves for the crosshair point (straight items land ON it; throws keep their lob, proj.assist).
	-- The direction still solves from the real muzzle, exactly as the live game computes and sends it.
	local dir = (target - muzzle).Magnitude >= 1 and Ballistics.aimDir(def.proj, muzzle, target, speed, override and override.assist) or look
	dir = (dir or look).Unit
	local v0 = dir * speed
	local spec = self.spec or AimCore.indicatorFor(self.id or def.id, def)
	self.spec = spec
	local full = self.charge >= 1
	if AimCrosshair then AimCrosshair.setCharge("AimController", self.showRing and self.charge or nil) end
	local pts, hitPos, normal = AimIndicators.samplePath(origin, v0, def.proj.gravity or 0, Ballistics.pathLife(def.proj, v0), params, def.proj.path and def.proj or nil)
	self.lastDraw = { spec = spec, hitPos = hitPos }
	AimIndicators.draw(spec, {
		origin = origin, points = pts, hitPos = hitPos, hitNormal = normal or Vector3.new(0, 1, 0),
		full = full, ground = root.Position - Vector3.new(0, 2.9, 0), look = flat.Magnitude > 0.05 and flat.Unit or nil,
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
