-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ReplicatedStorage.ItemSystem.AimCamera (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- AimCamera (Tab, SOP Test v359; Nov 2 2026 rework): runs right after Roblox's own camera every frame while you draw an aimed item.
-- Nov 2 2026 (the owner: "doesn't lock in on players on mobile and other devices make it a real aiming system"): it does exactly ONE
-- thing now: on touch, the thumb that holds the ITEM button turns the camera (drag it to aim) at one steady rate. There is no aim
-- assist (no slowdown near anyone, no snap, no auto-turn), no "aim-down-sights" slowdown and no low-pass smoothing: with no drag the
-- camera is left exactly as Roblox's camera put it (output turn == input turn, tested), so nothing ever moves by itself.
-- env: { camera(), active() -> bool, platform() -> "pad"|"touch"|"pc", candidates(), los() } (the last two are no longer called)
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

-- every frame (after the camera): returns weight (always 0: no assist), factor (always 1)
function AimCamera:step(dt)
	local env = self.env
	local cam = env.camera()
	if not cam or not env.active() or (cam.CameraType ~= nil and cam.CameraType ~= Enum.CameraType.Custom) then
		if self.on or self.lastLook then self:reset(cam) end
		return 0, 1
	end
	self.on = true
	local look = cam.CFrame.LookVector
	self.weight, self.factor = 0, 1
	if self.dragPx then -- the ITEM-button thumb's drag since last frame: one constant rate (no acceleration, no smoothing)
		local px = self.dragPx
		self.dragPx = nil
		local dy, dp = AimCore.buttonDragToTurn(px.X, px.Y, AimCore.CONFIG, 1)
		if math.abs(dy) + math.abs(dp) > 0 then
			look = AimCore.applyRotation(look, dy, dp)
			self:write(cam, look)
		end
	end
	self.lastLook = look
	return 0, 1
end

return AimCamera
