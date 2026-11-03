-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ReplicatedStorage.ItemSystem.AimInput (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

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
		env.up()
	end
end

function AimInput:aiming() return self.phase == "aim" or self.btn ~= nil end

-- unequip / death / round end: let go of everything
function AimInput:reset()
	self:clearTouch()
	self.btn, self.btnLast, self.wantAdopt = nil, nil, nil
	self.pad = false
end

return AimInput
