-- [!] PARKED VISUAL CANDIDATE - NOT LIVE. Held for the owner's preview verdict. The live game runs the stock version of this file; see CHANGELOG.md (v730) and ROSTER.md.
-- AimCrosshair (revamped Nov 4-5 2026 overnight item revamp): the ONE crosshair every aimed item shares.
--   * where: the screen centre on touch, controller and shift-lock / first person; at the cursor on a free PC mouse (the OS
--     cursor is hidden while it shows, so there is exactly one pointer). It is where the shot goes: AimController ray-casts
--     from the camera through this exact screen point.
--   * look (revamp): chunkier rounded white ticks + centre dot with a strong dark edge, readable at a glance on sky, water
--     and pillars (kid-readable sizes, the game's soft-rounded UI language). A charge item fills a thin ring of dots while
--     you draw, gold when full. It never moves or recolours on its own: no assist tells.
--   * feel (revamp): X.pulse() pops the ticks out and back the moment an item actually fires/swings/uses (wired in
--     ItemClient, LabItemsClient and MovementItemsClient); X.flash(big) throws the hit markers outward as they fade.
-- API (ref-counted by key, so several scripts can hold it):
--   AimCrosshair.acquire(key) / AimCrosshair.release(key)   show while any key holds it
--   AimCrosshair.setCharge(key, k)                          0..1 ring fill (nil = no ring); gold at 1
--   AimCrosshair.pulse()                                    a quick fire pop (ticks out and back)
--   AimCrosshair.flash(big)                                 a hit tick thrown outward (white, gold when big)
--   AimCrosshair.screenPoint() -> x, y, centred             (same as AimController.screenPoint)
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
local RING_N = 32
local RING_R = 20
local TICK_R = 13        -- resting distance of the 4 ticks from centre
local PULSE_D = 5        -- how far the ticks pop on a fire pulse
local HIT_R = 13         -- resting distance of the hit markers
local HIT_THROW = 6      -- how far the hit markers fly out on a flash

local holders = {}   -- [key] = true
local charges = {}   -- [key] = 0..1
local kinds = {}     -- [key] = kind: throw | aim | melee | place | default (revamp: per-item-type reticle)
local lastKind = nil -- kind the ticks are styled for right now
local ItemDefs = nil -- lazy, like AimController below

-- action -> reticle kind. Only the SHAPE changes with the kind; position, colour and the charge ring never do,
-- so the reticle still gives no assist tells.
local ACTION_KIND = {
	act_throw = "throw",
	act_aim = "aim",
	act_sword = "melee",
	act_slam = "melee",
	act_place = "place",
}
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
	s.Thickness = 1.5
	s.Color = EDGE
	s.Transparency = 0.25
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
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
	end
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
	c.Size = UDim2.fromOffset(56, 56)
	c.BackgroundTransparency = 1
	c.Parent = gui
	local dot = box(c, 5, 5, true)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	stroke(dot)
	local ticks = {}
	for i, d in ipairs({ Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }) do
		local t = box(c, d.X == 0 and 3 or 10, d.X == 0 and 10 or 3, true)
		t.Position = UDim2.new(0.5, d.X * TICK_R, 0.5, d.Y * TICK_R)
		stroke(t)
		ticks[i] = { f = t, dx = d.X, dy = d.Y, out = nil, back = nil }
	end
	local ring = {}
	for i = 1, RING_N do
		local a = (i - 1) / RING_N * math.pi * 2
		local r = box(c, 4, 4, true)
		r.Position = UDim2.new(0.5, math.sin(a) * RING_R, 0.5, -math.cos(a) * RING_R)
		r.BackgroundTransparency = 1
		r.Visible = false
		ring[i] = r
	end
	local hits = {}
	for i = 1, 4 do
		local a = math.rad(45 + 90 * (i - 1))
		local h = box(c, 3, 11, true)
		h.Rotation = 45 + 90 * (i - 1)
		h.Position = UDim2.new(0.5, math.sin(a) * HIT_R, 0.5, -math.cos(a) * HIT_R)
		h.BackgroundTransparency = 1
		hits[i] = { f = h, sx = math.sin(a), sy = -math.cos(a) }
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

local DIAG = math.sqrt(2) / 2
local function styleTicks(u, kind)
	-- always restyle from the default 4-tick cross so switching kinds is exact
	local defs = {
		default = { px = { 0, 0, -1, 1 }, py = { -1, 1, 0, 0 }, w = 3, h = 10, rot = 0, round = true, r = TICK_R },
		aim = { px = { 0, 0, -1, 1 }, py = { -1, 1, 0, 0 }, w = 3, h = 10, rot = 0, round = true, r = TICK_R },
		throw = { px = { -DIAG, DIAG, -DIAG, DIAG }, py = { -DIAG, -DIAG, DIAG, DIAG }, w = 6, h = 6, rot = 0, round = true, r = TICK_R }, -- four soft dots on the diagonals: a lob
		melee = { px = { 0, 0, -1, 1 }, py = { -1, 1, 0, 0 }, w = 4, h = 12, rot = 45, round = true, r = TICK_R }, -- an X of slashes
		place = { px = { 0, 0, -1, 1 }, py = { -1, 1, 0, 0 }, w = 6, h = 6, rot = 0, round = false, r = TICK_R }, -- four little squares: set it down
	}
	local d = defs[kind] or defs.default
	for i, t in ipairs(u.ticks) do
		local f = t.f
		f.Size = UDim2.fromOffset(d.w, d.h)
		if d.w > d.h then f.Size = UDim2.fromOffset(d.h, d.w) end -- horizontal ticks swap
		if d.px[i] ~= 0 and d.py[i] ~= 0 then f.Size = UDim2.fromOffset(d.w, d.w) end -- diagonals are symmetric
		if d.px[i] ~= 0 and d.py[i] == 0 then f.Size = UDim2.fromOffset(d.h, d.w) end
		f.Rotation = d.rot
		f.Position = UDim2.new(0.5, d.px[i] * d.r, 0.5, d.py[i] * d.r)
		local corner = f:FindFirstChildOfClass("UICorner")
		if corner then corner.CornerRadius = UDim.new(d.round and 1 or 0, 0) end
		t.dx, t.dy = d.px[i], d.py[i]
	end
end
local function currentKind()
	for _, v in pairs(kinds) do if type(v) == "string" and v ~= "default" then return v end end
	-- nobody named a kind: read the equipped tool ourselves so every caller gets per-item-type reticles for free
	local char = player and player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool and ItemDefs and ItemDefs.ByTool then
		local id = ItemDefs.ByTool[tool.Name]
		local def = id and ItemDefs.Items[id]
		local action = def and (def.action or (def.ui and def.ui.action))
		if action and ACTION_KIND[action] then return ACTION_KIND[action] end
	end
	return "default"
end

local stepConn = nil
local function step()
	local u = ui
	if not u or not anyHolder() then return end
	local x, y = X.screenPoint()
	u.center.Position = UDim2.fromOffset(x, y)
	-- one pointer only: on a free mouse our crosshair IS the cursor
	setIcon(X.freeMouse())
	local kind = currentKind()
	if kind ~= lastKind then lastKind = kind styleTicks(u, kind) end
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
		for _, t in ipairs(u.ticks) do t.f.BackgroundColor3 = col end
	else
		for _, r in ipairs(u.ring) do r.Visible = false end
		u.dot.BackgroundColor3 = WHITE
		for _, t in ipairs(u.ticks) do t.f.BackgroundColor3 = WHITE end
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
	kinds[key] = nil
	refresh()
end
function X.setCharge(key, k)
	key = key or "default"
	charges[key] = (type(k) == "number") and math.clamp(k, 0, 1) or nil
end
function X.setKind(key, kind) -- optional: callers that know the item can name the reticle; otherwise it is read from the tool
	kinds[key or "default"] = (type(kind) == "string") and kind or nil
end
function X.isShown() return anyHolder() end
function X.pulse()
	local u = ui
	if not u or not anyHolder() then return end
	for _, t in ipairs(u.ticks) do
		if t.out then t.out:Cancel() end
		if t.back then t.back:Cancel() end
		local f = t.f
		f.Position = UDim2.new(0.5, t.dx * TICK_R, 0.5, t.dy * TICK_R)
		t.out = TweenService:Create(f, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, t.dx * (TICK_R + PULSE_D), 0.5, t.dy * (TICK_R + PULSE_D)),
		})
		t.back = TweenService:Create(f, TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
			Position = UDim2.new(0.5, t.dx * TICK_R, 0.5, t.dy * TICK_R),
		})
		t.out:Play()
		t.out.Completed:Connect(function()
			if t.back then t.back:Play() end
		end)
	end
end
function X.flash(big)
	local u = build()
	if not u then return end
	for _, h in ipairs(u.hits) do
		local f = h.f
		f.BackgroundColor3 = big and GOLD or WHITE
		f.BackgroundTransparency = 0
		f.Position = UDim2.new(0.5, h.sx * HIT_R, 0.5, h.sy * HIT_R)
		TweenService:Create(f, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, h.sx * (HIT_R + HIT_THROW), 0.5, h.sy * (HIT_R + HIT_THROW)),
		}):Play()
	end
end
-- AimController is required lazily (it requires nothing from here) so the screen point is computed in one place
function X.bind(ac) AimController = ac end
task.defer(function()
	local ok, ac = pcall(function() return require(script.Parent:WaitForChild("AimController", 10)) end)
	if ok and type(ac) == "table" and not AimController then AimController = ac end
	local ok2, idfs = pcall(function() return require(script.Parent:WaitForChild("ItemDefs", 10)) end)
	if ok2 and type(idfs) == "table" then ItemDefs = idfs end
	-- the lab/movement def packs are functions that merge into ItemDefs when called with it; make sure they ran
	for _, name in ipairs({ "ExtraDefs_Combat", "ExtraDefs_Movement" }) do
		pcall(function()
			local f = require(script.Parent:WaitForChild(name, 10))
			if type(f) == "function" and ItemDefs then f(ItemDefs) end
		end)
	end
end)
-- a dead character lets go of everything (nothing stays on screen)
if player then
	player.CharacterRemoving:Connect(function()
		for k in pairs(holders) do holders[k] = nil end
		for k in pairs(charges) do charges[k] = nil end
		for k in pairs(kinds) do kinds[k] = nil end
		refresh()
	end)
end

return X
