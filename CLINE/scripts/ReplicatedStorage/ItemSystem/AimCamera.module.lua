-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.ItemSystem.AimCamera (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- AimCamera (Tab, SOP Test v359, Oct 20 2026): the look filter that runs right after Roblox's own camera every frame while you aim.
-- It reads how far the camera turned this frame (finger drag, right stick, shift-lock mouse), adds the thumb drag of the ITEM
-- button on touch, then (AimCore numbers): slows it to the aiming speed, smooths it on touch, and applies the aim-assist SLOWDOWN
-- when the crosshair is on / next to an enemy. It only ever SCALES the player's own turn: with no input it does nothing at all, it
-- never turns toward anyone by itself. It writes the camera back around the same focus point, so Roblox's camera carries on from
-- there next frame. Off unless an aimed item is being drawn (and off for a free PC mouse cursor, off when the camera isn't Custom).
-- env: { camera(), active() -> bool, platform() -> "pad"|"touch"|"pc", candidates() -> list, los(o, pos, model) -> bool }
local AimCore = require(script.Parent:WaitForChild("AimCore"))

local AimCamera = {}
AimCamera.__index = AimCamera

function AimCamera.new(env)
	local self = setmetatable({ env = env }, AimCamera)
	self.lastLook = nil
	self.pendYaw, self.pendPitch = 0, 0
	self.dragYaw, self.dragPitch = 0, 0
	self.weight = 0
	self.factor = 1
	self.on = false
	return self
end

-- the thumb that holds the ITEM button moved (touch): pixels
function AimCamera:addDrag(dxPx, dyPx)
	local bd = AimCore.CONFIG.buttonDrag
	if bd.spikePx and (math.abs(dxPx) > bd.spikePx or math.abs(dyPx) > bd.spikePx) then return end -- a re-touch / palm jump
	self.dragPx = (self.dragPx or Vector2.new(0, 0)) + Vector2.new(dxPx, dyPx)
end

local function basis(pos, look)
	local up0 = Vector3.new(0, 1, 0)
	local right = look:Cross(up0)
	if right.Magnitude < 1e-4 then right = Vector3.new(1, 0, 0) end
	right = right.Unit
	local up = right:Cross(look).Unit
	return CFrame.fromMatrix(pos, right, up, -look)
end
AimCamera.basis = basis

-- point the camera along `look`, orbiting the focus point it already had (keeps the same distance / shoulder offset)
function AimCamera:write(cam, look)
	local cf = cam.CFrame
	local pos = cf.Position
	local focus = cam.Focus and cam.Focus.Position or pos
	local dist = (pos - focus).Magnitude
	local newPos = dist > 0.6 and (focus - look * dist) or pos
	cam.CFrame = basis(newPos, look)
end

function AimCamera:reset(cam)
	-- whatever turn is still being smoothed is applied in one go, so nothing the player asked for is lost
	if cam and self.lastLook and (math.abs(self.pendYaw) > 1e-6 or math.abs(self.pendPitch) > 1e-6) then
		local look = AimCore.applyRotation(cam.CFrame.LookVector, self.pendYaw, self.pendPitch)
		pcall(function() self:write(cam, look) end)
	end
	self.lastLook = nil
	self.pendYaw, self.pendPitch = 0, 0
	self.dragYaw, self.dragPitch = 0, 0
	self.dragPx = nil
	self.weight, self.factor, self.on = 0, 1, false
end

-- every frame (after the camera): returns weight (0..1 assist), factor (the look-speed multiplier used)
function AimCamera:step(dt)
	local env = self.env
	local cam = env.camera()
	if not cam or not env.active() or (cam.CameraType ~= nil and cam.CameraType ~= Enum.CameraType.Custom) then
		if self.on or self.lastLook then self:reset(cam) end
		return 0, 1
	end
	local look = cam.CFrame.LookVector
	if not self.lastLook then
		self.lastLook, self.on = look, true
		return 0, 1
	end
	self.on = true
	local cfg = AimCore.CONFIG
	local plat = env.platform()
	local nYaw, nPitch = AimCore.angleDelta(self.lastLook, look) -- what Roblox's camera turned this frame
	local scale = cfg.aimScale[plat] or 1
	if self.dragPx then -- the ITEM-button thumb's drag this frame (slow = precise, a fast flick still turns)
		local px = self.dragPx
		self.dragPx = nil
		local mul = AimCore.dragAccel(px.Magnitude / math.max(dt, 1 / 240))
		local dy, dp = AimCore.buttonDragToTurn(px.X, px.Y, cfg, mul)
		self.dragYaw += dy
		self.dragPitch += dp
	end
	local wantYaw = nYaw * scale + self.dragYaw
	local wantPitch = nPitch * scale + self.dragPitch
	self.dragYaw, self.dragPitch = 0, 0
	local tau = cfg.smoothTau[plat] or 0
	local yaw, pitch
	yaw, self.pendYaw = AimCore.smooth(self.pendYaw + wantYaw, dt, tau)
	pitch, self.pendPitch = AimCore.smooth(self.pendPitch + wantPitch, dt, tau)
	-- assist: who is the crosshair on (from where it was this frame's start)
	local origin = cam.CFrame.Position
	local w, best = AimCore.bestTarget(origin, self.lastLook, env.candidates(), plat, env.los, cfg)
	self.weight = AimCore.ramp(self.weight, w, dt, cfg)
	local away = false
	if best and (math.abs(yaw) + math.abs(pitch)) > 0 then
		local tdir = best.pos - origin
		local proposed = AimCore.applyRotation(self.lastLook, yaw, pitch)
		away = AimCore.angleBetween(proposed, tdir) > AimCore.angleBetween(self.lastLook, tdir)
	end
	local f = AimCore.frictionFactor(plat, self.weight, away, cfg)
	self.factor = f
	yaw, pitch = yaw * f, pitch * f
	local newLook = AimCore.applyRotation(self.lastLook, yaw, pitch)
	-- nothing to change (no smoothing, no slowdown, full speed): leave Roblox's camera exactly as it is
	if math.abs(newLook.X - look.X) + math.abs(newLook.Y - look.Y) + math.abs(newLook.Z - look.Z) > 1e-5 then
		self:write(cam, newLook)
	end
	self.lastLook = newLook
	return self.weight, f
end

return AimCamera
