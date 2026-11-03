-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ReplicatedStorage.ItemSystem.AimCrosshair (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- AimCrosshair (Tab, overnight Nov 2 2026): the ONE crosshair every aimed item shares (the Bow's way of aiming, for everything).
-- the owner (Nov 1, 10:56 PM): "every crosshair and aiming system should be like the bow system ... make it a real aiming system".
--   * where: the screen centre on touch, controller and shift-lock / first person; at the cursor on a free PC mouse (the OS cursor is
--     hidden while it shows, so there is exactly one pointer). It is where the shot goes: AimController ray-casts from the camera
--     through this exact screen point.
--   * look: a small white dot + 4 short ticks with a soft dark edge (readable on sky, water and pillars); a charge item fills a thin
--     ring of dots around it while you draw, gold when full. It never changes colour or moves on its own (no assist tells).
-- API (ref-counted by key, so several scripts can hold it):
--   AimCrosshair.acquire(key) / AimCrosshair.release(key)   show while any key holds it
--   AimCrosshair.setCharge(key, k)                            0..1 ring fill (nil = no ring); gold at 1
--   AimCrosshair.flash(big)                                   a quick hit tick (white, gold when big)
--   AimCrosshair.screenPoint() -> x, y, centred               (same as AimController.screenPoint)
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local X = {}
local player = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 214, 90)
local EDGE = Color3.new(0, 0, 0)
local RING_N = 28
local RING_R = 17
local GAP = 7

local holders = {}   -- [key] = true
local charges = {}   -- [key] = 0..1
local ui = nil
local iconHiddenByUs = false
local AimController = nil

local function padInput()
	local ok, lit = pcall(function() return UIS:GetLastInputType() end)
	return ok and string.find(tostring(lit), "Gamepad", 1, true) ~= nil
end
function X.freeMouse()
	return not padInput() and UIS.MouseEnabled and not UIS.TouchEnabled and UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter
end
function X.screenPoint()
	if AimController and AimController.screenPoint then return AimController.screenPoint() end
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
	if X.freeMouse() then
		local m = UIS:GetMouseLocation()
		return m.X, m.Y, false
	end
	return vp.X / 2, vp.Y / 2, true
end

local function stroke(f)
	local s = Instance.new("UIStroke")
	s.Thickness = 1
	s.Color = EDGE
	s.Transparency = 0.45
	s.Parent = f
	return s
end
local function box(parent, w, h, round)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = WHITE
	f.BorderSizePixel = 0
	f.Parent = parent
	if round then Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0) end
	return f
end

local function build()
	if ui and ui.gui.Parent then return ui end
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	local old = pg:FindFirstChild("SOPCrosshair")
	if old then old:Destroy() end
	local gui = Instance.new("ScreenGui")
	gui.Name = "SOPCrosshair"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Enabled = false
	gui.Parent = pg
	local c = Instance.new("Frame")
	c.Name = "Center"
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Size = UDim2.fromOffset(48, 48)
	c.BackgroundTransparency = 1
	c.Parent = gui
	local dot = box(c, 4, 4, true)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	stroke(dot)
	local ticks = {}
	for i, d in ipairs({ Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }) do
		local t = box(c, d.X == 0 and 2 or 7, d.X == 0 and 7 or 2, false)
		t.Position = UDim2.new(0.5, d.X * (GAP + 3), 0.5, d.Y * (GAP + 3))
		stroke(t)
		ticks[i] = t
	end
	local ring = {}
	for i = 1, RING_N do
		local a = (i - 1) / RING_N * math.pi * 2
		local r = box(c, 3, 3, true)
		r.Position = UDim2.new(0.5, math.sin(a) * RING_R, 0.5, -math.cos(a) * RING_R)
		r.BackgroundTransparency = 1
		r.Visible = false
		ring[i] = r
	end
	local hits = {}
	for i = 1, 4 do
		local h = box(c, 2, 8, false)
		local a = math.rad(45 + 90 * (i - 1))
		h.Rotation = 45 + 90 * (i - 1)
		h.Position = UDim2.new(0.5, math.sin(a) * 12, 0.5, -math.cos(a) * 12)
		h.BackgroundTransparency = 1
		hits[i] = h
	end
	ui = { gui = gui, center = c, dot = dot, ticks = ticks, ring = ring, hits = hits }
	return ui
end

local function anyHolder() return next(holders) ~= nil end
local function chargeShown()
	local k = nil
	for _, v in pairs(charges) do if type(v) == "number" then k = math.max(k or 0, v) end end
	return k
end

local function setIcon(hide)
	if hide then
		UIS.MouseIconEnabled = false
		iconHiddenByUs = true
	elseif iconHiddenByUs then
		iconHiddenByUs = false
		UIS.MouseIconEnabled = true
	end
end

local stepConn = nil
local function step()
	local u = ui
	if not u or not anyHolder() then return end
	local x, y = X.screenPoint()
	u.center.Position = UDim2.fromOffset(x, y)
	-- one pointer only: on a free mouse our crosshair IS the cursor
	setIcon(X.freeMouse())
	local k = chargeShown()
	if k then
		local full = k >= 0.999
		local n = math.floor(k * RING_N + 0.5)
		local col = full and GOLD or WHITE
		for i, r in ipairs(u.ring) do
			r.Visible = true
			r.BackgroundColor3 = col
			r.BackgroundTransparency = i <= n and 0.05 or 0.72
		end
		u.dot.BackgroundColor3 = col
		for _, t in ipairs(u.ticks) do t.BackgroundColor3 = col end
	else
		for _, r in ipairs(u.ring) do r.Visible = false end
		u.dot.BackgroundColor3 = WHITE
		for _, t in ipairs(u.ticks) do t.BackgroundColor3 = WHITE end
	end
end

local function refresh()
	local u = build()
	if not u then return end
	local on = anyHolder()
	u.gui.Enabled = on
	if on then
		if not stepConn then
			-- after the camera, so the crosshair sits on this frame's aim
			local ok = pcall(function() RunService:BindToRenderStep("SOPCrosshair", Enum.RenderPriority.Camera.Value + 2, step) end)
			stepConn = ok and "bound" or RunService.RenderStepped:Connect(step)
		end
		step()
	else
		if stepConn == "bound" then pcall(function() RunService:UnbindFromRenderStep("SOPCrosshair") end)
		elseif stepConn then stepConn:Disconnect() end
		stepConn = nil
		setIcon(false)
	end
end

function X.acquire(key)
	holders[key or "default"] = true
	refresh()
end
function X.release(key)
	key = key or "default"
	holders[key] = nil
	charges[key] = nil
	refresh()
end
function X.setCharge(key, k)
	key = key or "default"
	charges[key] = (type(k) == "number") and math.clamp(k, 0, 1) or nil
end
function X.isShown() return anyHolder() end
function X.flash(big)
	local u = build()
	if not u then return end
	for _, h in ipairs(u.hits) do
		h.BackgroundColor3 = big and GOLD or WHITE
		h.BackgroundTransparency = 0
		TweenService:Create(h, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	end
end
-- AimController is required lazily (it requires nothing from here) so the screen point is computed in one place
function X.bind(ac) AimController = ac end
task.defer(function()
	local ok, ac = pcall(function() return require(script.Parent:WaitForChild("AimController", 10)) end)
	if ok and type(ac) == "table" and not AimController then AimController = ac end
end)
-- a dead character lets go of everything (nothing stays on screen)
if player then
	player.CharacterRemoving:Connect(function()
		for k in pairs(holders) do holders[k] = nil end
		for k in pairs(charges) do charges[k] = nil end
		refresh()
	end)
end

return X
