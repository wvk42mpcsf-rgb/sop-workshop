# v1405 source pack 32

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0359-part-1

Path: `StarterGui/ShopGui/ShopFX.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `b0207c2960493d150941260b2451bd556084b6d3372123463b3ef328ed5a9ec9`.

````lua
-- ShopFX (Tab, Oct 10 2026): the idle + interaction effects of the v4m shop look (ShopGui.ShopView builds the
-- frames, this module moves them). Spec: work/shopmock/v4/EFFECTS-NOTES.md sections 0-11 and CLOVER-ANIM-NOTES.md.
-- Rules: nothing runs while the shop is closed (Start on open, Stop on close); every looping effect is driven
-- from ONE RenderStepped connection with t = os.clock() - openedAt (cheaper than hundreds of looping tweens);
-- cards outside the scroll window are skipped; "lite" (phones / low graphics) = fewer clovers + sparkles, no ray
-- spin; ReducedMotion (player attribute) = no loops at all, only open/hover/press feedback.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local FX = {}
FX.__index = FX

local TAU = math.pi * 2
local sin, cos, floor, abs, min, max = math.sin, math.cos, math.floor, math.abs, math.min, math.max

-- same hash as the mockup (fr), so sparkle spots follow the preview's pattern
local function fr(n)
	local x = sin(n * 127.1 + 311.7) * 43758.5453
	return x - floor(x)
end
FX.fr = fr

local function easeInOut(u) return (1 - cos(math.pi * u)) / 2 end

local function placeClovers(list, t)
	for _, cl in ipairs(list) do
		local c, e = cl.c, cl.e
		local fall = c[3]
		local tt = (t - c[4]) % fall
		local p = tt / fall
		local y = -70 + 376 * p
		local su = ((t - c[7]) % (2 * c[6])) / c[6]
		if su > 1 then su = 2 - su end
		local sway = -c[5] + 2 * c[5] * easeInOut(su)
		local fu = ((t - c[10]) % (2 * c[9])) / c[9]
		if fu > 1 then fu = 2 - fu end
		local sx = abs(1 + (c[11] - 1) * easeInOut(fu))
		e.Position = UDim2.fromOffset(c[1] + sway, y + c[2] * 0.5445)
		e.Size = UDim2.fromOffset(c[2] * sx, c[2] * 1.089)
		e.Rotation = c[8] * p
	end
end


function FX.tween(o, t, props, style, dir, rep, rev, delay)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out,
		rep or 0, rev or false, delay or 0), props)
	tw:Play()
	return tw
end

-- Hero clovers (v4l_clover_params.json, 38 clovers, stratified in 12 columns, weighted to the occluded left).
-- {centre x, size, fall s, delay s, sway amp, sway half-period, sway delay, spin deg, flip s, flip delay, flipMin,
--  opacity, keepOnLite}. Units are px of the 948 x 228 hero inner box.
FX.CLOVERS = {
	{199.7, 36.5, 8.57, -4.97, 16.5, 1.77, -0.56, 703, 1.20, -0.52, 0.30, 0.94, 1},
	{109.3, 42.0, 8.53, -7.42, 27.8, 2.14, -0.33, 406, 1.02, -0.43, -1.00, 0.81, 1},
	{574.8, 36.2, 6.25, -3.45, 20.7, 2.54, -1.49, -365, 1.27, -0.61, 0.35, 0.89, 1},
	{180.9, 34.8, 6.69, -2.12, 28.4, 2.30, -1.18, -650, 1.31, -0.81, 0.35, 0.83, 0},
	{22.8, 18.7, 6.76, -1.31, 23.8, 2.20, -0.86, -397, 1.19, -0.21, 0.30, 0.89, 1},
	{227.1, 19.6, 6.34, -5.17, 16.8, 1.63, -0.51, 532, 1.25, -0.57, 0.35, 0.96, 1},
	{644.2, 24.4, 5.05, -1.45, 15.1, 1.97, -0.49, 448, 1.38, -0.34, 0.45, 0.83, 1},
	{457.5, 44.5, 8.65, -1.21, 35.0, 2.02, -0.73, -418, 1.12, -0.57, 0.45, 0.87, 1},
	{919.0, 44.9, 5.54, -0.66, 24.8, 2.11, -0.18, -472, 0.94, -0.52, 0.45, 0.88, 1},
	{803.4, 34.5, 7.59, -6.43, 16.6, 1.85, -1.09, -443, 1.22, -0.51, -1.00, 0.81, 1},
	{691.7, 44.0, 4.27, -4.25, 33.5, 2.06, -0.08, 673, 1.24, -0.31, 0.35, 0.92, 0},
	{35.5, 35.8, 4.52, -4.47, 23.9, 2.57, -0.19, -587, 1.19, -0.07, -1.00, 0.81, 0},
	{115.4, 25.0, 6.73, -1.23, 32.2, 2.62, -0.42, 715, 1.24, -0.42, 0.35, 0.83, 0},
	{412.7, 27.4, 4.76, -3.96, 16.5, 1.81, -0.11, 642, 1.35, -0.17, 0.45, 0.82, 0},
	{300.5, 39.9, 8.07, -7.58, 28.7, 2.54, -0.13, -687, 1.29, -0.83, -1.00, 0.95, 1},
	{272.5, 42.8, 7.12, -1.02, 34.9, 2.44, -0.69, -620, 0.99, -0.14, 0.35, 0.90, 0},
	{99.1, 34.7, 5.27, -1.87, 25.2, 2.27, -0.39, -412, 1.17, -0.67, 0.45, 0.96, 1},
	{826.6, 24.4, 4.43, -1.41, 26.2, 1.82, -0.40, 647, 1.27, -0.55, 0.30, 0.91, 0},
	{27.5, 37.9, 6.48, -4.01, 24.4, 2.29, -0.11, 419, 1.07, -1.03, -1.00, 0.81, 1},
	{488.9, 20.3, 4.46, -2.80, 23.9, 1.59, -1.41, -648, 0.94, -0.94, 0.30, 0.84, 1},
	{490.8, 45.0, 4.25, -4.24, 23.8, 2.69, -0.93, -549, 1.02, -0.12, 0.35, 0.84, 0},
	{371.1, 39.2, 8.40, -8.03, 27.9, 2.16, -0.77, 522, 1.17, -0.53, 0.35, 0.92, 1},
	{345.1, 45.2, 6.58, -4.74, 31.5, 1.64, -0.84, -428, 0.92, -0.11, -1.00, 0.90, 0},
	{917.1, 20.9, 4.56, -2.62, 20.3, 2.47, -0.46, -364, 0.93, -0.30, 0.30, 0.92, 0},
	{199.2, 21.4, 4.87, -0.35, 15.6, 2.19, -1.47, -610, 1.03, -0.40, 0.35, 0.86, 0},
	{129.9, 24.5, 6.57, -4.28, 29.2, 1.57, -1.35, 503, 1.10, -0.53, -1.00, 0.81, 0},
	{274.4, 25.9, 7.22, -3.29, 27.5, 2.12, -1.41, -557, 0.97, -0.02, 0.30, 0.89, 1},
	{425.9, 20.6, 4.62, -2.27, 22.1, 2.10, -1.05, 479, 1.21, -0.56, 0.30, 0.82, 1},
	{661.6, 25.1, 4.59, -2.85, 28.8, 1.82, -1.16, -455, 0.94, -0.44, 0.30, 0.87, 1},
	{13.2, 23.4, 4.47, -1.80, 29.3, 2.06, -0.47, 490, 1.02, -0.20, 0.35, 0.81, 0},
	{378.2, 26.3, 4.80, -2.02, 25.7, 2.63, -1.16, -639, 0.97, -0.16, 0.30, 0.89, 1},
	{49.6, 24.5, 7.72, -6.53, 33.4, 1.91, -1.04, 568, 1.13, -0.92, 0.45, 0.88, 1},
	{770.6, 37.6, 8.30, -0.84, 30.4, 2.56, -0.21, -657, 1.19, -0.98, 0.35, 0.81, 1},
	{303.9, 27.9, 6.26, -4.66, 35.7, 2.74, -0.55, -396, 1.14, -0.37, -1.00, 0.91, 0},
	{537.9, 26.8, 5.04, -1.52, 32.2, 2.60, -1.01, 506, 1.17, -0.57, -1.00, 0.92, 1},
	{355.6, 26.7, 7.71, -1.48, 26.4, 2.58, -0.09, 683, 1.23, -0.90, -1.00, 0.94, 0},
	{577.2, 27.3, 6.26, -0.31, 28.7, 2.35, -0.82, 709, 1.05, -0.24, 0.35, 0.86, 0},
	{752.3, 24.3, 7.65, -4.63, 30.0, 2.64, -0.58, 619, 1.15, -0.31, 0.35, 0.81, 0},
}
FX.CLOVER_BOX = Vector2.new(948, 228)

function FX.new(opts)
	local self = setmetatable({}, FX)
	self.lite = opts and opts.lite or false
	self.reduced = opts and opts.reduced or function() return false end
	self.clip = opts and opts.clip -- GuiObject whose on-screen rect decides which groups are visible (the scroll)
	self.groups = {}
	self.items = {}
	self.conn = nil
	self.t0 = 0
	self.ripplePool, self.burstPool = {}, {}
	return self
end

-- A group is one card (or the header strip): its items only update while it is on screen.
function FX:group(frame)
	local g = { frame = frame, on = true }
	table.insert(self.groups, g)
	return g
end

local function add(self, item)
	table.insert(self.items, item)
	return item
end

-- icon bob + tilt (+ optional breathing scale). obj's Position/Rotation are written directly, so pass a wrapper
-- frame that nothing else positions.
function FX:bob(obj, g, p)
	return add(self, { k = "bob", obj = obj, g = g, base = obj.Position, rot0 = p.rot0 or obj.Rotation,
		ay = p.ay or 3, py = p.py or 2.4, ar = p.ar or 4, pr = p.pr or 3.2, ph1 = p.ph1 or 0, ph2 = p.ph2 or 0,
		scale = p.scale, as = p.as or 0, ps = p.ps or 2.5 })
end
function FX:spin(obj, g, speed, offset)
	return add(self, { k = "spin", obj = obj, g = g, speed = speed, off = offset or 0, heavy = true })
end
function FX:breathe(obj, g, phase)
	return add(self, { k = "breathe", obj = obj, g = g, ph = phase or 0 })
end
-- shine band: UIGradient on a white frame, Offset.X -1.4 -> 1.4 over dur, every per seconds, starting at off
function FX:shine(grad, g, per, dur, off)
	return add(self, { k = "shine", obj = grad, g = g, per = per, dur = dur, off = off })
end
function FX:shimmer(grad, g, off)
	return add(self, { k = "shimmer", obj = grad, g = g, off = off })
end
function FX:pillPulse(scale, ring, ringScale, g)
	return add(self, { k = "pill", obj = scale, ring = ring, ringScale = ringScale, g = g })
end
function FX:wiggle(obj, scale, g)
	return add(self, { k = "wiggle", obj = obj, scale = scale, g = g })
end
-- n twinkles inside area {x,y,w,h} (container px); avoid = list of {x,y,w,h} the sparkle may not land in
function FX:sparkles(container, g, area, n, per, size, seed, image, z, avoid)
	if self.lite then n = math.max(1, math.floor(n / 2 + 0.5)) end
	size = math.floor(size * 1.3 + 0.5)
	for k = 0, n - 1 do
		local e = Instance.new("ImageLabel")
		e.Name = "Twinkle"
		e.BackgroundTransparency = 1
		e.Image = image
		e.AnchorPoint = Vector2.new(0.5, 0.5)
		e.Size = UDim2.fromOffset(size, size)
		e.ImageTransparency = 1
		e.Visible = false
		e.ZIndex = z or 9
		e.Parent = container
		add(self, { k = "spark", obj = e, g = g, area = area, per = per * (0.85 + 0.3 * fr(seed + k)),
			ph = fr(seed * 7 + k * 3.3), seed = seed * 100 + k, size = size, avoid = avoid })
	end
end
function FX:clovers(layer, g, image)
	local list = {}
	for _, c in ipairs(FX.CLOVERS) do
		if not self.lite or c[13] == 1 then
			local e = Instance.new("ImageLabel")
			e.Name = "Clover"
			e.BackgroundTransparency = 1
			e.Image = image
			e.ScaleType = Enum.ScaleType.Stretch
			e.AnchorPoint = Vector2.new(0.5, 0.5)
			e.ImageTransparency = 1 - c[12]
			e.Size = UDim2.fromOffset(c[2], c[2] * 1.089)
			e.ZIndex = 1
			e.Parent = layer
			table.insert(list, { e = e, c = c })
		end
	end
	placeClovers(list, 2.0) -- a natural scattered frame (also what reduced-motion players see)
	return add(self, { k = "clovers", g = g, list = list, heavy = true })
end

local function inside(x, y, r) return x >= r[1] and x <= r[1] + r[3] and y >= r[2] and y <= r[2] + r[4] end

local function step(self)
	local t = os.clock() - self.t0
	-- which groups are on screen (scroll window + 100 px margin)
	local clip = self.clip
	if clip then
		local cy0 = clip.AbsolutePosition.Y - 100
		local cy1 = clip.AbsolutePosition.Y + clip.AbsoluteSize.Y + 100
		for _, g in ipairs(self.groups) do
			local f = g.frame
			local y0 = f.AbsolutePosition.Y
			g.on = (y0 + f.AbsoluteSize.Y >= cy0) and (y0 <= cy1)
		end
	end
	local lite = self.lite
	for _, it in ipairs(self.items) do
		if it.g and not it.g.on then continue end
		local k = it.k
		if k == "bob" then
			local y = it.ay * sin(t * TAU / it.py + it.ph1)
			local r = it.ar * sin(t * TAU / it.pr + it.ph2)
			it.obj.Position = it.base + UDim2.fromOffset(0, y)
			it.obj.Rotation = it.rot0 + r
			if it.scale then it.scale.Scale = 1 + it.as * sin(t * TAU / it.ps) end
		elseif k == "spin" then
			if not lite then it.obj.Rotation = (t * it.speed + it.off) % 360 end
		elseif k == "breathe" then
			it.obj.ImageTransparency = 1 - (0.82 + 0.18 * sin(t * TAU / 2.0 + it.ph))
		elseif k == "shine" then
			local ph = (t - it.off) % it.per
			local x = ph < it.dur and (-1.4 + 2.8 * (ph / it.dur)) or -1.4
			it.obj.Offset = Vector2.new(x, 0)
		elseif k == "shimmer" then
			local ph = (t - it.off) % 3.2
			local v = ph < 1.1 and ph / 1.1 or 1
			it.obj.Offset = Vector2.new(-1 + 2 * v, 0)
		elseif k == "pill" then
			local kk = (1 - cos(t * TAU / 1.4)) / 2
			it.obj.Scale = 1 + 0.05 * kk
			local gg = (t % 1.4) / 1.4
			it.ring.ImageTransparency = 1 - 0.9 * (1 - gg) * min(1, gg * 6)
			it.ringScale.Scale = 0.92 + 0.22 * gg
		elseif k == "wiggle" then
			local ph = (t - 1.0) % 3
			local r, s = 8, 1
			if ph < 0.7 then
				local w = ph / 0.7
				r = 8 + 14 * sin(w * 4 * math.pi) * (1 - w)
				s = 1 + 0.12 * sin(w * math.pi)
			end
			it.obj.Rotation = r
			it.scale.Scale = s
		elseif k == "spark" then
			local v = t / it.per + it.ph
			local c = floor(v)
			local ph = v - c
			local e = it.obj
			if ph > 0.5 then
				if e.Visible then e.Visible = false end
			else
				if it.cyc ~= c then
					it.cyc = c
					local a = it.area
					local px, py
					for j = 0, 4 do
						px = a[1] + fr(it.seed + c * 1.7 + j * 0.37) * a[3]
						py = a[2] + fr(it.seed * 3 + c * 2.3 + j * 0.53) * a[4]
						local bad = false
						if it.avoid then for _, r in ipairs(it.avoid) do if inside(px, py, r) then bad = true break end end end
						if not bad then break end
						if j == 4 then px = nil end
					end
					it.skip = px == nil
					if px then e.Position = UDim2.fromOffset(px, py) end
				end
				if it.skip then
					if e.Visible then e.Visible = false end
				else
					local w = ph / 0.5
					local sc = sin(w * math.pi)
					local sz = it.size * (0.2 + 0.9 * sc)
					e.Visible = true
					e.Size = UDim2.fromOffset(sz, sz)
					e.ImageTransparency = 1 - min(1, sc * 1.4)
					e.Rotation = w * 90
				end
			end
		elseif k == "clovers" then
			placeClovers(it.list, t)
		end
	end
end

function FX:Start()
	self:Stop()
	if self.reduced() then return end
	self.t0 = os.clock()
	for _, it in ipairs(self.items) do
		if it.k == "spark" then it.cyc = nil end
	end
	step(self)
	self.conn = RunService.RenderStepped:Connect(function() step(self) end)
end

function FX:Stop()
	if self.conn then self.conn:Disconnect() self.conn = nil end
	-- park everything at rest so a reduced-motion open looks static and clean
	for _, it in ipairs(self.items) do
		if it.k == "spark" then it.obj.Visible = false
		elseif it.k == "bob" then it.obj.Position = it.base it.obj.Rotation = it.rot0 if it.scale then it.scale.Scale = 1 end
		elseif it.k == "shine" then it.obj.Offset = Vector2.new(-1.4, 0)
		elseif it.k == "shimmer" then it.obj.Offset = Vector2.new(-1, 0)
		elseif it.k == "pill" then it.obj.Scale = 1 it.ring.ImageTransparency = 1
		elseif it.k == "wiggle" then it.obj.Rotation = 8 it.scale.Scale = 1
		elseif it.k == "breathe" then it.obj.ImageTransparency = 0.1
		elseif it.k == "clovers" then placeClovers(it.list, 2.0)
		end
	end
end

function FX:running() return self.conn ~= nil end

-- ===== one-shots (screen space; overlay is a full-screen Frame in an IgnoreGuiInset ScreenGui) =====
local function pooled(pool, overlay, image, z)
	for _, e in ipairs(pool) do if not e.Visible then return e end end
	if #pool >= 16 then return nil end
	local e = Instance.new("ImageLabel")
	e.BackgroundTransparency = 1
	e.Image = image
	e.AnchorPoint = Vector2.new(0.5, 0.5)
	e.Visible = false
	e.ZIndex = z
	e.Parent = overlay
	table.insert(pool, e)
	return e
end

-- white tap ring: 40 -> 144 px (x scale), transparency 0.1 -> 1, 0.5 s Quad Out
function FX:ripple(overlay, image, pos, scale)
	local e = pooled(self.ripplePool, overlay, image, 50)
	if not e then return end
	local s = scale or 1
	e.Position = UDim2.fromOffset(pos.X, pos.Y)
	e.Size = UDim2.fromOffset(20 * s, 20 * s)
	e.ImageTransparency = 0.1
	e.Visible = true
	local tw = FX.tween(e, 0.5, { Size = UDim2.fromOffset(124 * s, 124 * s), ImageTransparency = 1 })
	tw.Completed:Connect(function() e.Visible = false end)
end

-- 10 sparkles flying 20 -> 90 px outward on evenly spread angles, shrinking, rotating 120 deg, fading over 0.55 s
function FX:burst(overlay, image, pos, scale, n)
	local s = scale or 1
	n = n or (self.lite and 6 or 10)
	task.delay(0.1, function()
		for k = 0, n - 1 do
			local e = pooled(self.burstPool, overlay, image, 51)
			if not e then return end
			local ang = k / n * TAU + 0.3
			local sz = 34 * s
			e.Position = UDim2.fromOffset(pos.X + cos(ang) * 20 * s, pos.Y + sin(ang) * 20 * s)
			e.Size = UDim2.fromOffset(sz, sz)
			e.Rotation = 0
			e.ImageTransparency = 0
			e.Visible = true
			local tw = FX.tween(e, 0.55, { Position = UDim2.fromOffset(pos.X + cos(ang) * 90 * s, pos.Y + sin(ang) * 90 * s),
				Size = UDim2.fromOffset(sz * 0.5, sz * 0.5), Rotation = 120, ImageTransparency = 1 })
			tw.Completed:Connect(function() e.Visible = false end)
		end
	end)
end

return FX
````

## s0360-part-1

Path: `StarterGui/ShopGui/ShopHud.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e262424ee7040f5a9c90e920353fdba4ab13f3411ad927278e932a85602939b5`.

````lua
-- ShopHud (Tab, Oct 10 2026, shop v13): hides the lobby HUD while the shop is open so the shop can sit dead centre,
-- and restores it exactly on close. The lists live in ShopConfig.HideHudWhenOpen / KeepHudWhenOpen.
--   "Gui/Child"  = a top-level GuiObject inside PlayerGui.Gui  -> slid + faded out, then Visible = false
--   "Gui"        = a whole ScreenGui                          -> Enabled = false
--   "@PlayerList" (any "@<CoreGuiType>")                       -> StarterGui:SetCoreGuiEnabled(type, false) if it was on
-- Exact restore: everything is put back to the value it had when the shop opened. The HUD's own scripts keep
-- authority while the shop is open: if LobbyHUDVisibility (or anything else) shows / hides one of these items while
-- the shop is open, that is the value restored on close, and a round start (RoundUIEvent "RoundStart", the same
-- signal LobbyHUDVisibility hides the lobby HUD on) keeps HUD items hidden instead of bringing them back mid-round.
-- Positions and transparencies are only touched during the 0.2 s slide / fade; while hidden the item sits at its
-- real position with its real transparencies, so DeviceLayout can still move it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local H = {}
H.__index = H

local FADE_PROPS = {
	GuiObject = { "BackgroundTransparency" },
	ImageLabel = { "ImageTransparency" }, ImageButton = { "ImageTransparency" },
	TextLabel = { "TextTransparency", "TextStrokeTransparency" }, TextButton = { "TextTransparency", "TextStrokeTransparency" },
	TextBox = { "TextTransparency", "TextStrokeTransparency" },
	UIStroke = { "Transparency" },
}

local function listSet(list)
	local s = {}
	for _, v in ipairs(list or {}) do s[v] = true end
	return s
end

function H.new(opts)
	local self = setmetatable({}, H)
	self.player = Players.LocalPlayer
	self.pg = self.player:WaitForChild("PlayerGui")
	self.hideList = opts.hide or {}
	self.keep = listSet(opts.keep)
	self.reduced = opts.reduced or function() return false end
	self.dur = opts.duration or 0.14
	self.hidden = nil -- array of records while the shop is open
	self.roundHidden = false -- LobbyHUDVisibility's state, mirrored from the same RoundUIEvent signals
	self.token = 0
	local ev = ReplicatedStorage:FindFirstChild("RoundUIEvent")
	local function onRound(action)
		if action == "RoundStart" then
			if not self.player:GetAttribute("AFKMode") then
				self.roundHidden = true
				task.defer(function() self:_applyRoundHide() end)
			end
		elseif action == "ResetToLobby" or action == "Intermission" then
			self.roundHidden = false
		end
	end
	if ev then ev.OnClientEvent:Connect(onRound)
	else task.spawn(function()
		ev = ReplicatedStorage:WaitForChild("RoundUIEvent", 30)
		if ev then ev.OnClientEvent:Connect(onRound) end
	end) end
	self.player.CharacterAdded:Connect(function() self.roundHidden = false end)
	self.player:GetAttributeChangedSignal("AFKMode"):Connect(function()
		if self.player:GetAttribute("AFKMode") then self.roundHidden = false end
	end)
	return self
end

-- resolve one list entry to { kind = "child"|"gui"|"core", obj = Instance?, core = Enum? }
function H:resolve(entry)
	if self.keep[entry] then return nil end
	if entry:sub(1, 1) == "@" then
		local ok, ct = pcall(function() return Enum.CoreGuiType[entry:sub(2)] end)
		return ok and ct and { kind = "core", core = ct, name = entry } or nil
	end
	local guiName, child = entry:match("^([^/]+)/(.+)$")
	guiName = guiName or entry
	if self.keep[guiName] then return nil end
	local sg = self.pg:FindFirstChild(guiName)
	if not (sg and sg:IsA("ScreenGui")) then return nil end
	if not child then return { kind = "gui", obj = sg, name = entry } end
	local o = sg
	for part in child:gmatch("[^/]+") do
		o = o and o:FindFirstChild(part)
	end
	if o and o:IsA("GuiObject") then return { kind = "child", obj = o, gui = sg, name = entry } end
	return nil
end

local function snapshotFade(root)
	local snap = {}
	local function add(o)
		for cls, props in pairs(FADE_PROPS) do
			if o:IsA(cls) then
				for _, p in ipairs(props) do
					local ok, v = pcall(function() return o[p] end)
					if ok and type(v) == "number" and v < 1 then table.insert(snap, { o, p, v }) end
				end
			end
		end
	end
	add(root)
	for _, d in ipairs(root:GetDescendants()) do add(d) end
	return snap
end

-- which way an item slides: off the nearest screen edge
local function slideOffset(o, dist)
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local c = o.AbsolutePosition + o.AbsoluteSize / 2
	local dl, dr, dt = c.X, vp.X - c.X, c.Y
	if dt < dl and dt < dr and dt < vp.Y * 0.2 then return UDim2.fromOffset(0, -dist) end
	if dr < dl then return UDim2.fromOffset(dist, 0) end
	return UDim2.fromOffset(-dist, 0)
end

function H:_tween(o, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(self.dur, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	table.insert(self.tweens, tw)
	return tw
end
function H:_cancel()
	for _, tw in ipairs(self.tweens or {}) do pcall(function() tw:Cancel() end) end
	self.tweens = {}
end

-- shop opened
function H:hide()
	if self.hidden then return end
	self:_cancel()
	self.token += 1
	local my = self.token
	local recs = {}
	local instant = self.reduced()
	for _, entry in ipairs(self.hideList) do
		local r = self:resolve(entry)
		if r then
			if r.kind == "core" then
				local ok, on = pcall(function() return StarterGui:GetCoreGuiEnabled(r.core) end)
				if ok and on then
					r.was = true
					pcall(function() StarterGui:SetCoreGuiEnabled(r.core, false) end)
					table.insert(recs, r)
				end
			elseif r.kind == "gui" then
				if r.obj.Enabled then
					r.was = true
					r.obj.Enabled = false
					table.insert(recs, r)
				end
			elseif r.obj.Visible then
				local o = r.obj
				r.was = true          -- what to restore (follows the HUD scripts while the shop is open)
				r.pos = o.Position
				r.fade = snapshotFade(o)
				r.off = slideOffset(o, math.max(60, o.AbsoluteSize.X * 0.6))
				table.insert(recs, r)
				r.parked = false
				r.conn = o:GetPropertyChangedSignal("Visible"):Connect(function()
					-- only "shown by someone else" matters (our own sets are always false; deferred-signal safe):
					-- LobbyHUDVisibility re-shows the lobby HUD on every Intermission tick. Remember that they want it
					-- visible (that is what close restores) and keep it hidden while the shop is open.
					if self.hidden ~= recs or not o.Visible or not r.parked then return end
					r.was = true
					o.Visible = false
				end)
				if instant then
					o.Visible = false
					r.parked = true
				else
					self:_tween(o, { Position = r.pos + r.off }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					for _, f in ipairs(r.fade) do self:_tween(f[1], { [f[2]] = 1 }) end
					task.delay(self.dur + 0.02, function()
						if my ~= self.token or self.hidden ~= recs then return end
						o.Visible = false
						-- park it, invisible, back at its real place with its real transparencies (DeviceLayout may move it)
						o.Position = r.pos
						for _, f in ipairs(r.fade) do pcall(function() f[1][f[2]] = f[3] end) end
						r.parked = true
					end)
				end
			end
		end
	end
	self.hidden = recs
end

function H:_applyRoundHide()
	-- LobbyHUDVisibility hides every top-level HUD item at round start; never bring them back in a round
	for _, r in ipairs(self.lastRestored or {}) do
		if r.kind == "child" and r.gui and r.gui.Name == "HUD" and r.obj.Parent == r.gui then r.obj.Visible = false end
	end
	for _, r in ipairs(self.hidden or {}) do
		if r.kind == "child" and r.gui and r.gui.Name == "HUD" then r.was = false end
	end
end

-- shop closed (any way: X, backdrop, console B, round start, death / reset)
function H:show()
	local recs = self.hidden
	if not recs then return end
	self.hidden = nil
	self:_cancel()
	self.token += 1
	local instant = self.reduced()
	for _, r in ipairs(recs) do
		if r.conn then r.conn:Disconnect() r.conn = nil end
		if r.kind == "core" then
			pcall(function() StarterGui:SetCoreGuiEnabled(r.core, true) end)
		elseif r.kind == "gui" then
			if r.obj.Parent then r.obj.Enabled = true end
		else
			local o = r.obj
			-- home = where it really lives: its parked spot (DeviceLayout may have moved it while hidden), or the
			-- spot it had when the shop opened if the slide-out was still running
			local home = r.parked and o.Position or r.pos
			for _, f in ipairs(r.fade) do pcall(function() f[1][f[2]] = f[3] end) end
			local want = r.was
			if self.roundHidden and r.gui and r.gui.Name == "HUD" then want = false end
			if want and o.Parent then
				if instant then
					o.Position = home
					o.Visible = true
				else
					o.Position = home + r.off
					o.Visible = true
					self:_tween(o, { Position = home }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
					for _, f in ipairs(r.fade) do
						pcall(function() f[1][f[2]] = 1 end)
						self:_tween(f[1], { [f[2]] = f[3] })
					end
				end
			else
				o.Position = home
				if not want then o.Visible = false end
			end
		end
	end
	self.lastRestored = recs
	task.delay(1, function() if self.lastRestored == recs then self.lastRestored = nil end end)
end

function H:isHidden() return self.hidden ~= nil end

return H
````

## s0361-part-1

Path: `StarterGui/ShopGui/ShopRewardFX.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `8d50f0d4606a5d166c54497bf512ce01efe6ace2a9a166691de22374e77b8946`.

````lua
-- ShopRewardFX (Tab, Oct 10 2026): the purchase reward "fly-to-counter" (EFFECTS-NOTES.md section 14, preview
-- shop-v4m-purchase.mp4). After a cash / rolls pack is GRANTED (ShopService.RewardGranted, fired by the server's
-- ProcessReceipt) a cloud of currency icons bursts out of the pressed card, huddles, streams along curved arcs
-- into the balance box (punching it on every hit) while the number counts up, then a "+2,000" pops.
-- Lives in its own ScreenGui "RewardFX" (IgnoreGuiInset, above the shop). Everything is pooled; one RenderStepped
-- connection runs only while an effect is playing.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local R = {}
local TAU = math.pi * 2
local sin, cos, min, max, floor = math.sin, math.cos, math.min, math.max, math.floor
local rnd = Random.new()

local gui, pool, sparkPool, plusPool, cloverPool
local active = {}
local conn
local cfg = { lite = false, art = {}, font = Enum.Font.FredokaOne }

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function backOut(x, s)
	s = s or 1.70158
	x -= 1
	return 1 + (s + 1) * x * x * x + s * x * x
end
local function quadIn(x) return x * x end
local function quadOut(x) return 1 - (1 - x) * (1 - x) end
local function quadInOut(x) return x < 0.5 and 2 * x * x or 1 - (-2 * x + 2) ^ 2 / 2 end
local function clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end

-- on-screen centre of any GuiObject in true screen pixels (the RewardFX gui ignores the top-bar inset)
function R.screenCenter(obj)
	local p = obj.AbsolutePosition + obj.AbsoluteSize / 2
	local sg = obj:FindFirstAncestorWhichIsA("ScreenGui")
	if sg and not sg.IgnoreGuiInset then
		local inset = GuiService:GetGuiInset()
		p += inset
	end
	return p
end

local function img(name, z)
	local e = Instance.new("ImageLabel")
	e.Name = name
	e.BackgroundTransparency = 1
	e.AnchorPoint = Vector2.new(0.5, 0.5)
	e.ScaleType = Enum.ScaleType.Fit
	e.Visible = false
	e.ZIndex = z
	e.Parent = gui
	return e
end

function R.init(opts)
	cfg.lite = opts.lite or false
	cfg.art = opts.art or {}
	cfg.font = opts.font or cfg.font
	if gui then return end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = Instance.new("ScreenGui")
	gui.Name = "RewardFX"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 300 -- above the shop (191) and the HUD, below the gamepad hints (400)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = pg
	pool, sparkPool, plusPool = {}, {}, {}
	for i = 1, 40 do -- 2 purchases of 20 can overlap
		local halo = img("Halo", 20)
		halo.Image = cfg.art.fx_softglow or ""
		halo.ImageTransparency = 0.2
		local ico = img("Ico", 22)
		local g1 = img("Ghost", 21)
		local g2 = img("Ghost", 21)
		table.insert(pool, { ico = ico, halo = halo, ghosts = { g1, g2 }, busy = false })
	end
	for i = 1, 40 do
		local s = img("Spark", 30)
		s.Image = cfg.art.fx_sparkle or ""
		table.insert(sparkPool, s)
	end
	for i = 1, 3 do
		local l = Instance.new("TextLabel")
		l.Name = "PlusText" -- (no "cash"/"roll"/"count" in the name: UIPolishVide would hijack it)
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0)
		l.Font = cfg.font
		l.TextSize = 50
		l.TextColor3 = Color3.new(1, 1, 1)
		l.Size = UDim2.fromOffset(300, 60)
		l.Rotation = -4
		l.Visible = false
		l.ZIndex = 40
		local st = Instance.new("UIStroke")
		st.Thickness = 4.5
		st.Color = Color3.fromRGB(21, 19, 31)
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Parent = l
		local sc = Instance.new("UIScale")
		sc.Parent = l
		l.Parent = gui
		table.insert(plusPool, { l = l, st = st, sc = sc, busy = false })
	end
	-- v13: clovers for the Global 2x Luck celebration
	cloverPool = {}
	for i = 1, (cfg.lite and 16 or 28) do
		local c = img("Clover", 32)
		c.Image = cfg.art.clover_fx or ""
		local sc = Instance.new("UIScale")
		sc.Parent = c
		table.insert(cloverPool, { e = c, sc = sc, busy = false })
	end
	local glow = img("BoxGlow", 10)
	glow.Image = cfg.art.fx_softglow or ""
	local gs = Instance.new("UIScale")
	gs.Parent = glow
	R._glow, R._glowScale = glow, gs
end

local function freeSpark()
	for _, s in ipairs(sparkPool) do if not s.Visible then return s end end
end
local function spark(pos, size, dur, flyTo)
	local s = freeSpark()
	if not s then return end
	s.Position = UDim2.fromOffset(pos.X, pos.Y)
	s.Size = UDim2.fromOffset(size * 0.4, size * 0.4)
	s.Rotation = 0
	s.ImageTransparency = 0
	s.Visible = true
	if flyTo then
		local tw = tween(s, dur, { Position = UDim2.fromOffset(flyTo.X, flyTo.Y), Size = UDim2.fromOffset(size * 0.5, size * 0.5),
			Rotation = 120, ImageTransparency = 1 })
		tw.Completed:Connect(function() s.Visible = false end)
	else
		tween(s, dur * 0.4, { Size = UDim2.fromOffset(size * 1.3, size * 1.3) })
		local tw = tween(s, dur, { Rotation = 90, ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw.Completed:Connect(function() s.Visible = false end)
	end
end

local function punch(sc, to)
	if not sc then return end
	sc.Scale = 1
	local a = tween(sc, 0.1, { Scale = to or 1.15 })
	a.Completed:Connect(function(st)
		if st == Enum.PlaybackState.Completed then tween(sc, 0.1, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
	end)
end

local function finish(fx)
	local tp = fx.target
	local tc = tp.icon and R.screenCenter(tp.icon) or fx.p2
	local s = fx.ui
	-- "+2,000" under the balance box, pops, holds, floats up + fades
	for _, p in ipairs(plusPool) do
		if not p.busy then
			p.busy = true
			local below = tp.box and (R.screenCenter(tp.box).Y + tp.box.AbsoluteSize.Y / 2 + 14 * s) or (tc.Y + 30 * s)
			local cx = tp.box and R.screenCenter(tp.box).X or tc.X
			p.l.Text = "+" .. fx.amountText
			p.l.TextSize = math.clamp(floor(50 * s + 0.5), 22, 64)
			p.l.Size = UDim2.fromOffset(400 * s, 64 * s)
			p.l.Position = UDim2.fromOffset(cx, below)
			p.l.TextTransparency = 0
			p.st.Transparency = 0
			p.st.Thickness = math.max(2.5, 4.5 * s)
			p.sc.Scale = 0.4
			p.l.Visible = true
			tween(p.sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
			task.delay(0.73, function()
				tween(p.l, 1.0, { Position = UDim2.fromOffset(cx, below - 34 * s), TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				local tw = tween(p.st, 1.0, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				tw.Completed:Connect(function() p.l.Visible = false p.busy = false end)
			end)
			break
		end
	end
	-- box glow pulse + box punch + 8 sparkles flying out
	if tp.box then
		local g, gs = R._glow, R._glowScale
		local bc = R.screenCenter(tp.box)
		g.Position = UDim2.fromOffset(bc.X, bc.Y)
		g.Size = UDim2.fromOffset(tp.box.AbsoluteSize.X + 90 * s, tp.box.AbsoluteSize.Y + 90 * s)
		g.ImageTransparency = 1
		g.Visible = true
		gs.Scale = 0.85
		tween(gs, 0.7, { Scale = 1.15 })
		local a = tween(g, 0.2, { ImageTransparency = 0.05 })
		a.Completed:Connect(function()
			local b = tween(g, 0.5, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			b.Completed:Connect(function(st) if st == Enum.PlaybackState.Completed then g.Visible = false end end)
		end)
		if tp.boxScale then
			tp.boxScale.Scale = 1
			local p1 = tween(tp.boxScale, 0.15, { Scale = 1.07 })
			p1.Completed:Connect(function() tween(tp.boxScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end)
		end
		local n = cfg.lite and 5 or 8
		for k = 0, n - 1 do
			local ang = k / n * TAU + 0.2
			local from = bc + Vector2.new(cos(ang) * 30 * 1.6, sin(ang) * 30) * s
			local to = bc + Vector2.new(cos(ang) * 100 * 1.6, sin(ang) * 100) * s
			spark(from, 34 * s, 0.7, to)
		end
	end
end

local function stepAll()
	local now = os.clock()
	for i = #active, 1, -1 do
		local fx = active[i]
		local t = now - fx.t0
		local tp = fx.target
		local p2 = tp.icon and R.screenCenter(tp.icon) or fx.p2
		fx.p2 = p2
		local alive = false
		for _, it in ipairs(fx.icons) do
			local e = it.slot
			if it.done then continue end
			alive = true
			local pos, scale, rot
			if t < 0.25 then
				local u = backOut(clamp01(t / 0.25), 2)
				pos = fx.origin + it.burst * u
				scale = it.s * u
				rot = it.rot0 + it.spin * t
			elseif t < it.sweepAt then
				local u = quadInOut(clamp01((t - 0.25) / 0.22))
				local k = 1 - 0.28 * u
				pos = fx.origin + it.burst * k + Vector2.new(sin(t * 22 + it.ph) * 3.5, cos(t * 19 + it.ph) * 3.5 - 6 * u) * fx.ui
				scale = it.s
				rot = it.rot0 + it.spin * t
			else
				if not it.p0 then
					local u = quadInOut(clamp01((it.sweepAt - 0.25) / 0.22))
					it.p0 = fx.origin + it.burst * (1 - 0.28 * u) + Vector2.new(0, -6 * u) * fx.ui
					it.rotStart = it.rot0 + it.spin * it.sweepAt
				end
				local u = clamp01((t - it.sweepAt) / it.dur)
				local a = quadIn(u)
				local mid = (it.p0 + p2) / 2
				local d = p2 - it.p0
				local dist = d.Magnitude
				local perp = dist > 0 and Vector2.new(-d.Y, d.X) / dist or Vector2.zero
				local p1 = it.p1 or (mid + perp * dist * it.bend * it.side + Vector2.new(0, -dist * 0.12))
				it.p1 = p1
				local function bez(aa)
					aa = clamp01(aa)
					return (1 - aa) ^ 2 * it.p0 + 2 * (1 - aa) * aa * p1 + aa * aa * p2
				end
				pos = bez(a)
				scale = it.s * (1 - 0.35 * a)
				rot = it.rotStart * (1 - a)
				for gi, gh in ipairs(e.ghosts) do
					if gi <= fx.ghosts and a > 0.02 then
						local ga = a - 0.07 * gi
						local gp = bez(ga)
						gh.Visible = ga > 0
						gh.Position = UDim2.fromOffset(gp.X, gp.Y)
						local gsz = fx.base * it.s * (gi == 1 and 0.8 or 0.65)
						gh.Size = UDim2.fromOffset(gsz, gsz)
						gh.Rotation = rot
					else
						gh.Visible = false
					end
				end
				if u >= 1 then
					it.done = true
					e.ico.Visible = false
					e.halo.Visible = false
					for _, gh in ipairs(e.ghosts) do gh.Visible = false end
					e.busy = false
					punch(tp.iconScale)
					spark(p2 + Vector2.new(rnd:NextNumber(-25, 25), rnd:NextNumber(-20, 20)) * fx.ui, 34 * fx.ui, 0.32)
					continue
				end
			end
			local sz = fx.base * scale
			e.ico.Position = UDim2.fromOffset(pos.X, pos.Y)
			e.ico.Size = UDim2.fromOffset(sz, sz)
			e.ico.Rotation = rot
			e.halo.Position = e.ico.Position
			e.halo.Size = UDim2.fromOffset(sz * 1.55, sz * 1.55)
		end
		-- count-up from the first arrival to the last
		if tp.setValue and t >= fx.first then
			local u = fx.last > fx.first and clamp01((t - fx.first) / (fx.last - fx.first)) or 1
			local v = fx.from + (fx.to - fx.from) * quadOut(u)
			tp.setValue(floor(v + 0.0001))
		end
		if fx.sfx and not fx.whooshed and t >= 0.47 then fx.whooshed = true pcall(fx.sfx, "Whoosh") end
		if not fx.finished and t >= fx.last then
			fx.finished = true
			if fx.sfx then pcall(fx.sfx, "Success") end
			if tp.setValue then tp.setValue(fx.to) end
			finish(fx)
		end
		if not alive and fx.finished and t >= fx.last + 0.1 then
			table.remove(active, i)
			if tp.onDone then task.delay(1.6, tp.onDone) end
		end
	end
	if #active == 0 and conn then conn:Disconnect() conn = nil end
end

-- spec = { kind = "cash"|"rolls", amount = n, amountText = "2,000", origin = Vector2 (screen px), originSize = Vector2,
--   target = { icon = GuiObject, iconScale = UIScale?, box = GuiObject?, boxScale = UIScale?, setValue = fn(v)?,
--              onDone = fn()? }, from = n, to = n, ui = scale factor (the shop's fit scale; 1 if closed),
--   fallbackTarget = Vector2 (where to fly when target.icon is nil), sfx = fn(name)? }
function R.play(spec)
	if not gui then return end
	local ui = spec.ui or 1
	local n = cfg.lite and 10 or 20
	local fx = { t0 = os.clock(), origin = spec.origin, target = spec.target or {}, icons = {}, from = spec.from or 0,
		to = spec.to or 0, amountText = spec.amountText or tostring(spec.amount or 0), ui = ui,
		base = (cfg.lite and 56 or 72) * max(0.55, ui), ghosts = cfg.lite and 1 or 2, p2 = spec.fallbackTarget or spec.origin,
		sfx = spec.sfx }
	local image = spec.kind == "rolls" and (cfg.art.bal_roll or "") or (cfg.art.bal_cash or "")
	local ow = (spec.originSize and spec.originSize.X or 200) / 2
	local oh = (spec.originSize and spec.originSize.Y or 200) / 2
	local first, last = math.huge, 0
	for k = 0, n - 1 do
		local slot
		for _, e in ipairs(pool) do if not e.busy then slot = e break end end
		if not slot then break end -- pool empty: fewer icons, the count-up still runs
		slot.busy = true
		slot.ico.Image = image
		slot.ico.ImageTransparency = 0
		slot.ico.Visible = true
		slot.halo.Visible = true
		for _, gh in ipairs(slot.ghosts) do gh.Image = image gh.ImageTransparency = 0.62 gh.Visible = false end
		slot.ghosts[2].ImageTransparency = 0.78
		local ang = k / n * TAU + rnd:NextNumber(-0.3, 0.3)
		local rx = ow * rnd:NextNumber(0.55, 1.8)
		local ry = oh * rnd:NextNumber(0.45, 1.35)
		local it = { slot = slot, burst = Vector2.new(cos(ang) * rx, sin(ang) * ry), s = rnd:NextNumber(0.6, 1.0),
			rot0 = rnd:NextNumber(-30, 30), spin = rnd:NextNumber(220, 480) * (rnd:NextNumber() < 0.5 and -1 or 1),
			ph = rnd:NextNumber(0, TAU), sweepAt = 0.47 + k * 0.035, dur = rnd:NextNumber(0.52, 0.64),
			bend = rnd:NextNumber(0.25, 0.55), side = (k % 2 == 0) and 1 or -1 }
		local arr = it.sweepAt + it.dur
		first = min(first, arr)
		last = max(last, arr)
		table.insert(fx.icons, it)
	end
	if #fx.icons == 0 then first, last = 0.5, 0.9 end
	fx.first, fx.last = first, last
	table.insert(active, fx)
	if not conn then conn = RunService.RenderStepped:Connect(stepAll) end
end

-- v13: Global 2x Luck bought. There is no counter to fly to, so clovers burst out of the hero card (spinning,
-- flipping, falling with gravity, fading) with a glow pulse, sparkles and a big "+1 HOUR!" that pops and floats up.
-- spec = { origin = Vector2 (screen px), originSize = Vector2, ui = scale, text = "+1 HOUR!", sfx = fn(name)? }
local cel = {}
local celConn
local function stepCel(dt)
	local now = os.clock()
	for i = #cel, 1, -1 do
		local b = cel[i]
		local t = now - b.t0
		local alive = false
		for _, p in ipairs(b.parts) do
			if not p.done then
				local lt = t - p.delay
				if lt >= 0 then
					local e = p.slot.e
					if lt >= p.life then
						p.done = true
						e.Visible = false
						p.slot.busy = false
					else
						alive = true
						e.Visible = true
						local pos = p.p0 + p.v * lt + Vector2.new(0, 0.5 * b.g * lt * lt)
						e.Position = UDim2.fromOffset(pos.X, pos.Y)
						e.Rotation = p.rot0 + p.spin * lt
						local pop = lt < 0.18 and backOut(lt / 0.18, 2.2) or 1
						p.slot.sc.Scale = pop
						local flip = 0.35 + 0.65 * math.abs(cos(lt * p.flip + p.ph))
						e.Size = UDim2.fromOffset(p.size * flip, p.size)
						local fadeAt = p.life * 0.62
						e.ImageTransparency = lt > fadeAt and clamp01((lt - fadeAt) / (p.life - fadeAt)) or 0
					end
				else
					alive = true
				end
			end
		end
		if not alive then table.remove(cel, i) end
	end
	if #cel == 0 and celConn then celConn:Disconnect() celConn = nil end
end

function R.celebrate(spec)
	if not gui then return end
	local ui = spec.ui or 1
	local o = spec.origin or Vector2.new(400, 300)
	local osz = spec.originSize or Vector2.new(420, 160)
	local b = { t0 = os.clock(), parts = {}, g = 1500 * ui }
	local n = #cloverPool
	for k = 1, n do
		local slot = cloverPool[k]
		if not slot.busy then
			slot.busy = true
			local ang = k / n * TAU + rnd:NextNumber(-0.25, 0.25)
			local sp = rnd:NextNumber(380, 820) * ui
			local p0 = o + Vector2.new(cos(ang) * osz.X * 0.18, sin(ang) * osz.Y * 0.18)
			local p = { slot = slot, p0 = p0,
				v = Vector2.new(cos(ang) * sp * 1.35, sin(ang) * sp - rnd:NextNumber(220, 480) * ui),
				rot0 = rnd:NextNumber(0, 360), spin = rnd:NextNumber(360, 760) * (rnd:NextNumber() < 0.5 and -1 or 1),
				flip = rnd:NextNumber(5, 10), ph = rnd:NextNumber(0, TAU), size = rnd:NextNumber(34, 66) * max(0.55, ui),
				life = rnd:NextNumber(1.25, 1.75), delay = (k % 4) * 0.035 }
			slot.e.Position = UDim2.fromOffset(p0.X, p0.Y)
			slot.e.ImageTransparency = 0
			slot.e.Visible = false
			slot.sc.Scale = 0
			table.insert(b.parts, p)
		end
	end
	table.insert(cel, b)
	if not celConn then celConn = RunService.RenderStepped:Connect(stepCel) end
	-- card glow pulse
	local g, gs = R._glow, R._glowScale
	if g then
		g.Position = UDim2.fromOffset(o.X, o.Y)
		g.Size = UDim2.fromOffset(osz.X + 120 * ui, osz.Y + 120 * ui)
		g.ImageTransparency = 1
		g.Visible = true
		gs.Scale = 0.9
		tween(gs, 0.8, { Scale = 1.12 })
		local a = tween(g, 0.2, { ImageTransparency = 0.1 })
		a.Completed:Connect(function()
			local c = tween(g, 0.7, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			c.Completed:Connect(function(st) if st == Enum.PlaybackState.Completed then g.Visible = false end end)
		end)
	end
	-- sparkles flying out
	local ns = cfg.lite and 6 or 10
	for k = 0, ns - 1 do
		local ang = k / ns * TAU + 0.3
		spark(o + Vector2.new(cos(ang) * 40, sin(ang) * 26) * ui, 40 * ui, 0.8, o + Vector2.new(cos(ang) * osz.X * 0.55, sin(ang) * osz.Y * 0.75))
	end
	-- "+1 HOUR!" pops at the card, holds, floats up + fades
	for _, p in ipairs(plusPool) do
		if not p.busy then
			p.busy = true
			local y0 = o.Y - 40 * ui
			p.l.Text = spec.text or "+1 HOUR!"
			p.l.TextSize = math.clamp(floor(64 * ui + 0.5), 26, 80)
			p.l.Size = UDim2.fromOffset(520 * ui, 84 * ui)
			p.l.Position = UDim2.fromOffset(o.X, y0)
			p.l.TextColor3 = Color3.fromRGB(182, 255, 106)
			p.l.TextTransparency = 0
			p.st.Transparency = 0
			p.st.Thickness = math.max(3, 6 * ui)
			p.sc.Scale = 0.3
			p.l.Visible = true
			tween(p.sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
			task.delay(0.95, function()
				tween(p.l, 1.0, { Position = UDim2.fromOffset(o.X, y0 - 60 * ui), TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				local tw = tween(p.st, 1.0, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				tw.Completed:Connect(function()
					p.l.Visible = false
					p.l.TextColor3 = Color3.new(1, 1, 1)
					p.busy = false
				end)
			end)
			break
		end
	end
	if spec.sfx then pcall(spec.sfx, "Success") end
end

function R.busy() return #active > 0 or #cel > 0 end

return R
````

## s0362-part-1

Path: `StarterGui/ShopGui/ShopView.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e5696ff800473c25cea8ccceb7def1a507ce0b937c517fa9d35a764603f1b8fe`.

````lua
-- ShopView v15 (Tab, Oct 10 2026): one stable layout centred below Roblox's top bar (no per-frame re-fit = no vibration),
-- every other game GUI off while open (ReplicatedStorage.PanelHud), a bottom "more below" fade.
-- ShopView v13 (Tab, Oct 10 2026): v12 + dead-centre layout with the lobby HUD hidden while open (ShopHud), lobby-only,
-- Global 2x Luck as a repeatable 1-hour product (live "ACTIVE! mm:ss" tag, clover burst + "+1 HOUR!"),
-- ShopConfig.PreviewIgnoreOwnership for testing.
-- ShopView v12 (Tab, Oct 10 2026): the APPROVED v4m look (design v4j + the v4l/v4m animations) as a swappable
-- view module. Design source: work/shopmock/v4/v4m_anim.html; effect spec: EFFECTS-NOTES.md + CLOVER-ANIM-NOTES.md.
-- Contract (see ShopGui.ShopController): mount(gui, Shop) builds under gui, shows on gui.Enabled, ends its close with
-- gui.Enabled = false, honours DP_CloseHook / DP_Close (console B), fits with ReplicatedStorage.DeviceProfile, and
-- buys / redeems / reads balances ONLY through Shop (ReplicatedStorage.ShopService).
-- All coordinates are the mockup's CSS px ("design units"); one UIScale (Fit) sizes the whole panel per device.
-- Art comes from ShopConfig.Art (swap an icon there; nothing here needs to change).
-- Effects: ShopGui.ShopFX (idle + hover/press) and ShopGui.ShopRewardFX (purchase fly-to-counter).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local M = {}

function M.mount(gui, Shop)
local FX = require(script.Parent:WaitForChild("ShopFX"))
local RewardFX = require(script.Parent:WaitForChild("ShopRewardFX"))
local ShopHud = require(script.Parent:WaitForChild("ShopHud"))
local okSM, SoundManager = pcall(require, ReplicatedStorage:WaitForChild("SoundManager", 5))
local DP = require(ReplicatedStorage:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local ART = Shop.Art
local CFG = Shop.Config
local rgb = Color3.fromRGB
local function hex(s) return Color3.fromHex(s) end
local INK = rgb(21, 19, 31)       -- #15131f outlines
local NAVY = rgb(27, 31, 59)      -- #1B1F3B balance numbers
local WHITE = Color3.new(1, 1, 1)
local FONT = Enum.Font.FredokaOne
local tween = FX.tween
local function sfx(n, v) if okSM then pcall(function() SoundManager:playSFX(n, v) end) end end
local function reduced() return player:GetAttribute("ReducedMotion") == true end
local function lowGfx()
	local ok, q = pcall(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)
	return ok and q ~= nil and q > 0 and q <= 3
end
local LITE = DP.IsPhone or lowGfx()
local fx = FX.new({ lite = LITE, reduced = reduced })
RewardFX.init({ lite = LITE, art = ART, font = FONT })

-- ===== tiny UI kit =====
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function frame(parent, props)
	props.BackgroundTransparency = props.BackgroundTransparency or (props.BackgroundColor3 and 0 or 1)
	props.BorderSizePixel = 0
	return new("Frame", props, parent)
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function stroke(p, t, col, mode)
	return new("UIStroke", { Thickness = t, Color = col or INK, LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border }, p)
end
local function seq(cols, stops)
	local kp = {}
	for i, c in ipairs(cols) do table.insert(kp, ColorSequenceKeypoint.new(stops[i], c)) end
	return ColorSequence.new(kp)
end
local function img(parent, asset, props)
	props.BackgroundTransparency = 1
	props.Image = asset or ""
	props.ScaleType = props.ScaleType or Enum.ScaleType.Fit
	return new("ImageLabel", props, parent)
end
local function textW(s, size) return TextService:GetTextSize(s, size, FONT, Vector2.new(4000, 400)).X end
-- white text, thick black outline + a hard drop shadow copy (the mockup's .o class). sw = CSS stroke width (the
-- visible outline is half of it), sh = CSS shadow drop. Returns a setter so both copies change together.
-- NB: no "coin/roll/cash/count/currency" in names (UIPolishVide would turn the label into an animated counter).
local function otext(parent, p)
	local z = p.z or 6
	local base = { BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size,
		Size = UDim2.fromOffset(p.w, p.h), Position = UDim2.fromOffset(p.x, p.y), AnchorPoint = p.anchor or Vector2.zero,
		TextXAlignment = p.alignX or Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
		LineHeight = p.lineH or 1, Name = p.name or "Label", TextWrapped = false }
	local sh
	if (p.sh or 3) > 0 then
		sh = new("TextLabel", base, parent)
		sh.Name = base.Name .. "Drop"
		sh.TextColor3 = INK
		sh.Position = base.Position + UDim2.fromOffset(0, p.sh or 3)
		sh.ZIndex = z
		stroke(sh, (p.sw or 8) / 2, INK, Enum.ApplyStrokeMode.Contextual)
	end
	local l = new("TextLabel", base, parent)
	l.TextColor3 = p.color or WHITE
	l.ZIndex = z + 1
	stroke(l, (p.sw or 8) / 2, INK, Enum.ApplyStrokeMode.Contextual)
	local function set(txt, col)
		l.Text = txt
		if sh then sh.Text = txt end
		if col then l.TextColor3 = col end
	end
	return l, set, sh
end
-- white overlay that draws the card's top lip (3 px, .45) + top-45% gloss (.22 -> 0), clipped by its own corner
local function gloss(parent, h, r, z, lip)
	local f = frame(parent, { Name = "Gloss", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z })
	corner(f, r)
	local a = math.clamp((lip or 3) / h, 0.005, 0.2)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(a, 0.55), NumberSequenceKeypoint.new(a + 0.004, 0.78),
		NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(1, 1) }) }, f)
	return f
end
-- dark inner band along the bottom (inset 0 -5px 0 rgba(0,0,0,.12))
local function shade(parent, h, r, z, px, alpha)
	local f = frame(parent, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = z })
	corner(f, r)
	local a = 1 - math.clamp((px or 5) / h, 0.005, 0.3)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(a - 0.004, 1), NumberSequenceKeypoint.new(a, 1 - (alpha or 0.12)),
		NumberSequenceKeypoint.new(1, 1 - (alpha or 0.12)) }) }, f)
	return f
end
local function hit(parent, name, z)
	return new("TextButton", { Name = name or "Hit", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1), ZIndex = z or 30, Selectable = true }, parent)
end
-- image with the mockup's hard drop shadow (drop-shadow(0 Npx 0 rgba(10,10,25,a)))
local function shadowedImg(parent, asset, x, y, w, h, z, drop, alpha, name)
	local wrap = frame(parent, { Name = name or "IconWrap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + h / 2),
		Size = UDim2.fromOffset(w, h), ZIndex = z })
	local s = img(wrap, asset, { Name = "Drop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, drop or 5),
		ImageColor3 = rgb(10, 10, 25), ImageTransparency = alpha or 0.72, ZIndex = z })
	local i = img(wrap, asset, { Name = "Art", Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
	return wrap, i, s
end
-- ImageRect flip for the mirrored section-header icon (needs the art's pixel size; nil = draw unmirrored)
local ART_PX = { luck2x = Vector2.new(438, 477), cash1 = Vector2.new(477, 355), roll1 = Vector2.new(441, 450), codes = Vector2.new(966, 704) }
local ART_DEFAULT = { luck2x = "rbxassetid://121521400614244", cash1 = "rbxassetid://137231125533467",
	roll1 = "rbxassetid://80161755444471", codes = "rbxassetid://115613909963626" }
local function mirror(imgLabel, artKey)
	local px = ART_PX[artKey]
	if px and ART[artKey] == ART_DEFAULT[artKey] then
		imgLabel.ImageRectOffset = Vector2.new(px.X, 0)
		imgLabel.ImageRectSize = Vector2.new(-px.X, px.Y)
	end
end

-- ===== layout constants (design units = the mockup's CSS px) =====
local W, H = 1004, 660            -- panel incl. its 5 px border (iPad / PC / console)
local PH = 370                    -- phone: same width, shorter panel (the list scrolls; text stays as big as the height allows)
local OV = { L = 36, R = 24, T = 76, B = 10 } -- basket / title / X / balance boxes hang outside the panel
local CONTENT_X, TOP_PAD = 22, 14
local GOLD = hex("FFE23A")

-- ===== root =====
local backdrop = new("TextButton", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(15, 20, 40),
	BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Selectable = false, ZIndex = 1 }, gui)
local main = frame(gui, { Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), ZIndex = 2 })
local fitScale = new("UIScale", { Name = "Fit", Scale = 1 }, main)
local pop = frame(main, { Name = "Pop", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
local popScale = new("UIScale", { Name = "PopScale", Scale = 1 }, pop)

local drop = frame(pop, { Name = "PanelDrop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 7), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.45, ZIndex = 2 })
corner(drop, 34)
local panel = frame(pop, { Name = "Panel", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 3 })
corner(panel, 29) stroke(panel, 5)
img(panel, ART.pattern, { Name = "Pattern", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(150, 150), ZIndex = 3 })
local scroll = new("ScrollingFrame", { Name = "List", Size = UDim2.new(1, -9, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 9, ScrollBarImageColor3 = hex("C9CCD6"), ScrollBarImageTransparency = 0, CanvasSize = UDim2.new(),
	ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
	VerticalScrollBarInset = Enum.ScrollBarInset.None, ZIndex = 4, Selectable = false }, panel)
fx.clip = scroll

-- screen-space overlay for tap ripples / bursts (no UIScale; IgnoreGuiInset gui = true screen px)
local overlay = frame(gui, { Name = "TapFX", Size = UDim2.fromScale(1, 1), ZIndex = 50 })

-- ===== header cluster: basket + "Shop!" + balance boxes + X (positions = mockup px from the panel's inner edge, +5) =====
local basketWrap, _, _ = shadowedImg(pop, ART.basket, -30 + 5, -70 + 5, 150, 150, 20, 4, 0.5, "Basket")
basketWrap.Rotation = -10
local basketScale = new("UIScale", { Scale = 1 }, basketWrap)
otext(pop, { name = "Title", text = "Shop!", x = 128 + 5, y = -58 + 5, w = 300, h = 90, size = 90, sw = 15, sh = 6, z = 21,
	alignX = Enum.TextXAlignment.Left })

-- balance boxes (white, navy numbers), right-aligned so their right edge sits at 916 + 5
local balRight = 916 + 5
local function balBox(minW, artKey, name)
	local holder = frame(pop, { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(minW, 58), ZIndex = 22 })
	local boxScale = new("UIScale", { Scale = 1 }, holder)
	local d = frame(holder, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.55, ZIndex = 22 })
	corner(d, 14)
	local box = frame(holder, { Name = "Box", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE, ZIndex = 23 })
	corner(box, 10) stroke(box, 4)
	new("UIGradient", { Rotation = 90, Color = seq({ WHITE, hex("F3F5FA") }, { 0, 1 }) }, box)
	shade(box, 50, 10, 24, 4, 0.08)
	local lbl = new("TextLabel", { Name = "BalNum", BackgroundTransparency = 1, Font = FONT, TextSize = 32, TextColor3 = NAVY, Text = "0",
		TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -54 - 14, 1, 0), ZIndex = 26 }, box)
	local iw, art, _ = shadowedImg(box, ART[artKey], -14 - 64 / 2 + 32, -9 - 0 + 0, 64, 64, 27, 3, 0.45, "BalIcon")
	iw.Position = UDim2.fromOffset(-18 + 32, -13 + 32) -- icon box (-14,-9) from the padding edge, box inner origin is 4 px in
	local iconScale = new("UIScale", { Scale = 1 }, iw)
	return { holder = holder, box = box, label = lbl, icon = iw, art = art, iconScale = iconScale, boxScale = boxScale, minW = minW, w = minW }
end
local balA = balBox(176, "bal_cash", "BalanceA") -- cash
local balB = balBox(130, "bal_roll", "BalanceB") -- rolls
local function layoutBalances()
	balB.holder.Position = UDim2.fromOffset(balRight - balB.w / 2, -30 + 5 + 29)
	balA.holder.Position = UDim2.fromOffset(balRight - balB.w - 14 - balA.w / 2, -30 + 5 + 29)
end
local function setBal(b, value)
	local s = Shop.format(value)
	b.label.Text = s
	local w = math.max(b.minW, 58 + textW(s, 32) + 18 + 8)
	if w ~= b.w then
		b.w = w
		b.holder.Size = UDim2.fromOffset(w, 58)
		layoutBalances()
	end
end
layoutBalances()
-- glints on the two balance icons
fx:sparkles(balA.box, nil, { -16, -8, 44, 36 }, 1, 2.5, 22, 50, ART.fx_sparkle, 30)
fx:sparkles(balB.box, nil, { -16, -8, 44, 36 }, 1, 2.5, 22, 51, ART.fx_sparkle, 30)
fx:bob(balA.icon, nil, { ay = 0, ar = 4, pr = 2.8, ph2 = 0 })
fx:bob(balB.icon, nil, { ay = 0, ar = 4, pr = 2.8, ph2 = 2 })
fx:bob(basketWrap, nil, { ay = 2.5, py = 2.6, ar = 3, pr = 3.4, rot0 = -10 })

-- close X (image + drop) ; hover rotates 14 deg + grows, press shrinks then closes
local closeWrap, _, _ = shadowedImg(pop, ART.close_x, 934 + 5, -30 + 5, 86, 86, 28, 5, 0.5, "CloseX")
local closeScale = new("UIScale", { Scale = 1 }, closeWrap)
local closeBtn = hit(closeWrap, "Close", 31)

-- toast (codes + pass messages)
local toast = frame(pop, { Name = "Toast", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(460, 60),
	BackgroundColor3 = WHITE, Visible = false, ZIndex = 60 })
corner(toast, 18) stroke(toast, 4)
local toastT = new("TextLabel", { Name = "Msg", BackgroundTransparency = 1, Font = FONT, TextSize = 26, TextColor3 = NAVY, Text = "",
	Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), TextScaled = false, TextWrapped = true, ZIndex = 61 }, toast)
local toastScale = new("UIScale", { Scale = 1 }, toast)
local toastToken = 0
local function showToast(msg, col)
	toastToken += 1
	local my = toastToken
	toastT.Text = msg
	toastT.TextColor3 = col or NAVY
	toast.Visible = true
	toastScale.Scale = 0.6
	tween(toastScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(2.6, function() if my == toastToken then toast.Visible = false end end)
end

-- ===== cards =====
local cascade = {}   -- {pop=Frame, popScale=UIScale, slot=Frame} in screen order
local productCards = {} -- productKey -> slot (origin of the reward burst)
local ownedHooks = {}
local isTouchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local cardIndex = 0

-- one card slot: holder (cascade) > hov (hover scale) > drop + gold ring + the card frame (clips, gradient, outline)
local function makeCard(x, y, w, h, colors, stops, rot, opts)
	opts = opts or {}
	cardIndex += 1
	local idx = cardIndex
	local slot = frame(scroll, { Name = opts.name or "Card", Position = UDim2.fromOffset(x, y + TOP_PAD), Size = UDim2.fromOffset(w, h), ZIndex = 5 })
	local popF = frame(slot, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 5 })
	local inScale = new("UIScale", { Scale = 1 }, popF)
	local hov = frame(popF, { Name = "Hov", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 5 })
	local hovScale = new("UIScale", { Scale = 1 }, hov)
	local d = frame(hov, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.65, ZIndex = 5 })
	corner(d, 22)
	local ring = frame(hov, { Name = "Ring", Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	corner(ring, 22)
	local ringStroke = stroke(ring, 0, GOLD)
	ringStroke.Transparency = 1
	local card = frame(hov, { Name = "Face", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE,
		ClipsDescendants = true, ZIndex = 7 })
	corner(card, 18)
	local cardStroke = stroke(card, 4)
	new("UIGradient", { Rotation = rot, Color = seq(colors, stops) }, card)
	local ih = h - 8
	gloss(card, ih, 18, 1)
	shade(card, ih, 18, 20, 5, 0.12)
	local hovOverlay = frame(card, { Name = "Brighten", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 21 })
	corner(hovOverlay, 18)
	local shineF = frame(card, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 22 })
	corner(shineF, 18)
	local shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.40, 0.9), NumberSequenceKeypoint.new(0.50, 0.45),
		NumberSequenceKeypoint.new(0.60, 0.9), NumberSequenceKeypoint.new(1, 1) }) }, shineF)
	local g = fx:group(slot)
	local hero = opts.hero
	fx:shine(shineG, g, hero and 2.4 or 3.6, hero and 0.85 or 0.75, hero and 0.3 or ((0.6 + (idx - 1) * 0.29) % 3.6))
	local c = { slot = slot, pop = popF, inScale = inScale, hovScale = hovScale, ring = ringStroke, stroke = cardStroke,
		bright = hovOverlay, face = card, g = g, idx = idx }
	table.insert(cascade, c)
	return c
end

-- sunburst rays + soft glow + bobbing icon in a "slot" (cx, cy = rays centre)
local function art(c, cx, cy, raySize, rayAsset, rayAlpha, glowRect, icRect, artAsset, opts)
	opts = opts or {}
	local rays = img(c.face, rayAsset, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(raySize, raySize), ImageTransparency = 1 - rayAlpha, ScaleType = Enum.ScaleType.Stretch,
		Rotation = (c.idx - 1) * 13, ZIndex = 2 })
	fx:spin(rays, c.g, opts.raySpeed or 9, (c.idx - 1) * 13)
	local gl = img(c.face, ART.fx_softglow, { Name = "Glow", Position = UDim2.fromOffset(glowRect[1], glowRect[2]),
		Size = UDim2.fromOffset(glowRect[3], glowRect[3]), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.1, ZIndex = 4 })
	fx:breathe(gl, c.g, c.idx)
	local wrap, artImg = shadowedImg(c.face, artAsset, icRect[1], icRect[2], icRect[3], icRect[4], 5, 5, 0.72)
	return wrap, artImg, rays
end

-- price row: robux glyph + number, centred on cx
local function priceRow(parent, cx, cy, iconSize, textSize, sw, value, z, glyph)
	local holder = frame(parent, { Name = "Price", Size = UDim2.fromOffset(1, 1), Position = UDim2.fromOffset(0, 0), ZIndex = z })
	local ico = img(holder, glyph or ART.robux_dark, { Name = "Robux", Size = UDim2.fromOffset(iconSize, iconSize), ZIndex = z })
	local lbl, set, drop2 = otext(holder, { name = "PriceNum", text = "", x = 0, y = 0, w = 10, h = textSize + 12, size = textSize, sw = sw, sh = 3, z = z,
		alignX = Enum.TextXAlignment.Left })
	local function setText(s, iconOn)
		set(s)
		local tw = textW(s, textSize)
		local gap = 6
		local total = (iconOn and (iconSize + gap) or 0) + tw
		local x0 = cx - total / 2
		ico.Visible = iconOn
		ico.Position = UDim2.fromOffset(x0, cy - iconSize / 2)
		local tx = x0 + (iconOn and (iconSize + gap) or 0)
		lbl.Size = UDim2.fromOffset(tw + 4, textSize + 12)
		lbl.Position = UDim2.fromOffset(tx, cy - (textSize + 12) / 2)
		if drop2 then drop2.Size = lbl.Size drop2.Position = lbl.Position + UDim2.fromOffset(0, 3) end
	end
	setText(value, true)
	return setText, holder
end

-- hover / press wiring for a card (UIScales live on frames, never on the button: UIPolishVide owns button scales)
local function wireCard(c, btn, onClick)
	local over, down = false, false
	local function setHover(on)
		over = on
		local s = on and 1.04 or 1
		tween(c.hovScale, 0.16, { Scale = down and s * 0.95 or s })
		tween(c.ring, 0.16, { Thickness = on and 5 or 0, Transparency = on and 0 or 1 })
		tween(c.stroke, 0.16, { Color = on and hex("33304A") or INK })
		tween(c.bright, 0.16, { BackgroundTransparency = on and 0.9 or 1 })
		c.slot.ZIndex = on and 6 or 5
	end
	if not isTouchOnly then
		btn.MouseEnter:Connect(function() setHover(true) end)
		btn.MouseLeave:Connect(function() down = false setHover(false) end)
	end
	btn.SelectionGained:Connect(function() setHover(true) end)
	btn.SelectionLost:Connect(function() setHover(false) end)
	btn.MouseButton1Down:Connect(function()
		down = true
		tween(c.hovScale, 0.08, { Scale = (over and 1.04 or 1) * 0.95 })
	end)
	btn.MouseButton1Up:Connect(function()
		if down then down = false tween(c.hovScale, 0.14, { Scale = over and 1.04 or 1 }, Enum.EasingStyle.Back) end
	end)
	btn.Activated:Connect(function(input)
		down = false
		tween(c.hovScale, 0.14, { Scale = over and 1.04 or 1 }, Enum.EasingStyle.Back)
		sfx("Click", 0.5)
		-- tap ripple + sparkle burst at the touch point (falls back to the card centre)
		local ap, as = c.slot.AbsolutePosition, c.slot.AbsoluteSize
		local p = ap + as / 2
		if input and input.Position and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			local q = Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset()
			if q.X >= ap.X - 20 and q.X <= ap.X + as.X + 20 and q.Y >= ap.Y - 20 and q.Y <= ap.Y + as.Y + 20 then p = q end
		end
		if not reduced() then
			local s = fitScale.Scale
			fx:ripple(overlay, ART.fx_ripple, p, s)
			fx:burst(overlay, ART.fx_sparkle, p, s)
		end
		if onClick then onClick() end
	end)
end

local function buyItem(item)
	local ok, why = Shop.buy(item)
	if not ok then
		if why == "owned" then showToast("You already own this!", rgb(31, 170, 80))
		elseif why == "restricted" then showToast("Not available in your region", rgb(255, 59, 92))
		elseif why == "check_failed" then showToast("Can't verify availability - try again", rgb(255, 59, 92))
		elseif why == "unavailable" then showToast("Not available yet!", rgb(255, 59, 92))
		else showToast("Try again in a sec!", rgb(255, 59, 92)) end
	end
end

-- ===== sections (built from ShopConfig.Catalog, drawn the v4j way) =====
local HEADER = { boost = "Passes!", passes = "Passes!", cash = "Cash!", rolls = "Rolls!", codes = "Codes!" }
local HEADER_ART = { boost = "luck2x", passes = "luck2x", cash = "cash1", rolls = "roll1", codes = "codes" }
local PASS_TEXT = {
	Global2xLuck = { "Global 2x Luck!", "2x luck for EVERYONE\nin the World!" },
	Global2xLuck1h = { "Global 2x Luck!", "2x luck for EVERYONE in\nthe World for 1 hour!" },
	VIPPass = { "VIP!", "Exclusive perks\n+50% more cash!" },
	Luck2x = { "2x Luck!", "Double your\nblessing luck!" },
	AutoRoll = { "Auto Roll!", "Rolls for you\nautomatically!" },
	FastRollPass = { "Fast Roll!", "Roll way\nfaster!" },
}
-- per pass card: gradient (top, 55%, bottom), icon rect, glow rect {x, y, size} (mockup px inside the card)
local PASS_LOOK = {
	VIPPass = { { "FFD43B", "FFAE1F", "FF8A0A" }, { 24, 25, 169, 143 }, { 5, -7, 206 } },
	Luck2x = { { "A8F04A", "5FD23A", "2FB53A" }, { 32, 13, 152, 166 }, { 7, -5, 203 } },
	AutoRoll = { { "FF8A78", "F2423C", "C8172E" }, { 24, 13, 168, 166 }, { 6, -6, 204 } },
	FastRollPass = { { "D98CFF", "A95CF5", "8240E8" }, { 32, 13, 153, 166 }, { 7, -5, 203 } },
}
local PASS_FALLBACK = { { "8FD3FF", "4FAAF8", "3386D3" }, { 28, 13, 160, 160 }, { 6, -6, 204 } }
-- tiles: dark -> light in 4 steps (cash green, rolls blue), icon + glow rects per tier
local TILE_LOOK = {
	cash = {
		{ { "65D07B", "3FC45A", "37AC4F" }, { 24, 54, 185, 138 }, { 3, 10, 226 } },
		{ { "75DE88", "52D66A", "48BC5D" }, { 33, 54, 166, 138 }, { 15, 22, 203 } },
		{ { "86EA95", "68E57B", "5CCA6C" }, { 41, 54, 150, 138 }, { 24, 31, 183 } },
		{ { "99F5A6", "80F290", "71D57F" }, { 43, 54, 147, 138 }, { 26, 33, 179 } },
	},
	rolls = {
		{ { "61ADF3", "3A98F0", "3386D3" }, { 49, 54, 135, 138 }, { 32, 39, 168 } },
		{ { "72BBF9", "4FAAF8", "4696DA" }, { 39, 54, 155, 138 }, { 21, 28, 189 } },
		{ { "85C9FF", "67BBFF", "5BA5E0" }, { 45, 54, 142, 138 }, { 29, 36, 173 } },
		{ { "9BD5FF", "82CAFF", "72B2E0" }, { 41, 54, 150, 138 }, { 24, 31, 183 } },
	},
}
local function cols3(t) return { hex(t[1]), hex(t[2]), hex(t[3]) } end
local function grow(r, p) return { r[1] - p, r[2] - p, r[3] + 2 * p, r[4] + 2 * p } end

local y = 0
local headerIdx = 0
local lastHeader = nil
local heroTag, heroTagSet, heroPillSet
local heroTick = nil
local function header(key, title)
	if HEADER[key] and HEADER[key] == lastHeader then return end
	lastHeader = HEADER[key] or title
	headerIdx += 1
	local text = HEADER[key] or ((title or key) .. "!")
	local slot = frame(scroll, { Name = "Header", Position = UDim2.fromOffset(CONTENT_X, y + TOP_PAD), Size = UDim2.fromOffset(942, 62), ZIndex = 5 })
	local inF = frame(slot, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 5 })
	local inScale = new("UIScale", { Scale = 1 }, inF)
	local tw = textW(text, 32)
	local lbl = new("TextLabel", { Name = "HeaderText", BackgroundTransparency = 1, Font = FONT, TextSize = 32, TextColor3 = WHITE, Text = text,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(471, 31), Size = UDim2.fromOffset(tw + 8, 40), ZIndex = 6 }, inF)
	local gr = new("UIGradient", { Offset = Vector2.new(-1, 0), Color = seq({ hex("F6F4EF"), hex("F6F4EF"), hex("FFFFFF"), hex("F6F4EF"), hex("F6F4EF") },
		{ 0, 0.42, 0.5, 0.58, 1 }) }, lbl)
	local g = fx:group(slot)
	fx:shimmer(gr, g, (headerIdx - 1) * 0.5)
	local artKey = HEADER_ART[key] or "luck2x"
	for side = -1, 1, 2 do
		local ix = 471 + side * (tw / 2 + 12 + 20)
		local w = frame(inF, { Name = "HeaderIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ix, 31), Size = UDim2.fromOffset(40, 40), ZIndex = 6 })
		local im = img(w, ART[artKey], { Size = UDim2.fromScale(1, 1), ZIndex = 6 })
		if side == 1 then mirror(im, artKey) end
		local i = headerIdx * 2 + (side == 1 and 1 or 0)
		fx:bob(w, g, { ay = 2.5, py = 2.2, ar = 5, pr = 2.9, ph1 = i * 1.3, ph2 = i })
	end
	table.insert(cascade, { slot = slot, pop = inF, inScale = inScale })
	y += 62
end

local function heroCard(item)
	local c = makeCard(CONTENT_X, y, 956, 236, { hex("1B6FF0"), hex("2196F3"), hex("1FB8E0"), hex("1CCAA6"), hex("34D46A") },
		{ 0, 0.28, 0.52, 0.74, 1 }, 10, { hero = true, name = "Hero_" .. item.key })
	local face = c.face
	-- full-card sunburst (1900 px, centred on the earth) + falling clovers above it, behind the earth and text
	local wrap, _, rays = art(c, 135, 114, 1900, ART.rays_hero, 0.27, { 10, -11, 250 }, { 28, 12, 214, 204 }, ART[item.art] or ART.hero_earth, { raySpeed = 6 })
	local layer = frame(face, { Name = "CloverLayer", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 3 })
	fx:clovers(layer, c.g, ART.clover_fx)
	local earthScale = new("UIScale", { Scale = 1 }, wrap)
	fx:bob(wrap, c.g, { ay = 3, py = 3.0, ar = 7, pr = 5.0, scale = earthScale, as = 0.02, ps = 2.5 })
	local t = PASS_TEXT[item.key] or { item.title or "", item.desc or "" }
	otext(face, { name = "Title", text = t[1], x = 252, y = 46, w = 441, h = 63, size = 60, sw = 12, sh = 4, z = 10 })
	otext(face, { name = "Desc", text = t[2], x = 252, y = 119, w = 441, h = 63, size = 27, sw = 6, sh = 2, z = 10, lineH = 1.0 })
	-- lime price pill (pulses) + glow ring behind it
	local ringF = img(face, ART.fx_pillglow, { Name = "PillGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(816, 163),
		Size = UDim2.fromOffset(360, 162), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 1, ZIndex = 11 })
	local ringScale = new("UIScale", { Scale = 1 }, ringF)
	local pillW = frame(face, { Name = "Pill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(816, 163), Size = UDim2.fromOffset(232, 74), ZIndex = 12 })
	local pillScale = new("UIScale", { Scale = 1 }, pillW)
	local pd = frame(pillW, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.6, ZIndex = 12 })
	corner(pd, 20)
	local pill = frame(pillW, { Name = "Face", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE, ZIndex = 13 })
	corner(pill, 16) stroke(pill, 4)
	new("UIGradient", { Rotation = 90, Color = seq({ hex("9CF04A"), hex("62D424"), hex("3FB514") }, { 0, 0.55, 1 }) }, pill)
	gloss(pill, 66, 16, 14, 4)
	shade(pill, 66, 16, 14, 5, 0.18)
	heroPillSet = priceRow(pill, 112, 33, 46, 46, 9, Shop.format(Shop.price(item)), 15, ART.robux_hero)
	fx:pillPulse(pillScale, ringF, ringScale, c.g)
	-- NEW! tag (wiggles)
	local tagW = frame(face, { Name = "Tag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(847 + 40, 14 + 18), Size = UDim2.fromOffset(100, 40), Rotation = 8, ZIndex = 16 })
	local tagScale = new("UIScale", { Scale = 1 }, tagW)
	local heroTagDrop
	heroTag, heroTagSet, heroTagDrop = otext(tagW, { name = "TagText", text = "NEW!", x = 0, y = 0, w = 100, h = 40, size = 30, sw = 8, sh = 3, z = 16, color = GOLD })
	fx:wiggle(tagW, tagScale, c.g)
	-- sparkles: across the card, around the pill, around the earth (kept off the title / subtitle letters)
	local avoid = { grow({ 252 + 20, 46, 401, 63 }, 6), grow({ 327, 119, 291, 63 }, 6), grow({ 776, 133, 128, 60 }, 2) }
	fx:sparkles(face, c.g, { 40, 20, 880, 190 }, 7, 2.2, 30, 1, ART.fx_sparkle, 23, avoid)
	fx:sparkles(face, c.g, { 690, 110, 250, 105 }, 3, 1.8, 24, 2, ART.fx_sparkle, 23, { avoid[3] })
	fx:sparkles(face, c.g, { 60, 20, 240, 200 }, 3, 2.0, 28, 3, ART.fx_sparkle, 23)
	local b = hit(c.slot, "Buy", 30)
	wireCard(c, b, function() buyItem(item) end)
	if item.kind == "product" then productCards[item.key] = c.slot end
	-- tag: "NEW!" while off; "ACTIVE! 42:10" (or 1:05:09) while the world-wide timer runs, ticking every second.
	-- It grows leftwards from its right edge (x 937 of the 956 card) so the countdown never clips.
	local TAG_RIGHT = 937
	local tagText = nil
	local function setTag(s, col)
		if s == tagText then return end
		tagText = s
		heroTagSet(s, col)
		local w = math.max(100, math.ceil(textW(s, 30)) + 18)
		tagW.Size = UDim2.fromOffset(w, 40)
		tagW.Position = UDim2.fromOffset(TAG_RIGHT - w / 2, 14 + 18)
		heroTag.Size = UDim2.fromOffset(w, 40)
		if heroTagDrop then heroTagDrop.Size = UDim2.fromOffset(w, 40) end
	end
	local function refresh()
		-- Global 2x Luck is a repeatable product: never "Owned!", always the lime price pill
		local owned = item.kind == "pass" and Shop.showOwned(item.key)
		if owned then heroPillSet("Owned!", false) else heroPillSet(Shop.format(Shop.price(item)), true) end
		local on, _, left = Shop.globalLuck()
		if on and left and left > 0 then setTag("ACTIVE! " .. Shop.formatTime(left), hex("B6FF6A"))
		elseif on then setTag("ACTIVE!", hex("B6FF6A"))
		else setTag("NEW!", GOLD) end
	end
	heroTick = refresh
	table.insert(ownedHooks, refresh)
	refresh()
	y += 236 + 16
end

local function passCard(item, x, i)
	local look = PASS_LOOK[item.key] or PASS_FALLBACK
	local c = makeCard(x, y, 463, 200, cols3(look[1]), { 0, 0.55, 1 }, 90, { name = "Pass_" .. item.key })
	local face = c.face
	local wrap = art(c, 108, 96, 820, ART.rays_card, 0.26, look[3], look[2], ART[item.art] or "")
	fx:bob(wrap, c.g, { ay = 3, py = 2.4, ar = 4, pr = 3.2, ph1 = FX.fr(c.idx + 1) * 6.28, ph2 = FX.fr(c.idx + 9) * 6.28 })
	local t = PASS_TEXT[item.key] or { (item.title or item.key) .. "!", item.desc or "" }
	otext(face, { name = "Title", text = t[1], x = 194, y = 10, w = 247, h = 44, size = 42, sw = 10, sh = 3, z = 10 })
	otext(face, { name = "Desc", text = t[2], x = 194, y = 63, w = 247, h = 51, size = 22, sw = 5, sh = 2, z = 10, lineH = 1.0 })
	local setPrice = priceRow(face, 317.5, 154, 44, 46, 10, Shop.format(Shop.price(item)), 10)
	local avoid = { { 194, 8, 247, 112 }, { 250, 128, 136, 52 } }
	if item.key == "VIPPass" then
		fx:sparkles(face, c.g, { 40, 20, 150, 130 }, 3, 1.9, 26, 4, ART.fx_sparkle, 23, avoid)
		fx:sparkles(face, c.g, { 230, 140, 200, 50 }, 2, 2.3, 22, 5, ART.fx_sparkle, 23, avoid)
	else
		fx:sparkles(face, c.g, { 250, 145, 160, 40 }, 1, 2.8, 20, 10 + i, ART.fx_sparkle, 23, avoid)
	end
	local b = hit(c.slot, "Buy", 30)
	wireCard(c, b, function() buyItem(item) end)
	local function refresh()
		if Shop.showOwned(item.key) then setPrice("Owned!", false) else setPrice(Shop.format(Shop.price(item)), true) end
	end
	table.insert(ownedHooks, refresh)
	refresh()
end

local openCustomRolls -- assigned after the sections build (custom rolls popup below)

local function tileCard(item, x, tier, kind)
	local looks = TILE_LOOK[kind] or TILE_LOOK.cash
	local look = looks[math.clamp(tier, 1, #looks)]
	local c = makeCard(x, y, 224, 256, cols3(look[1]), { 0, 0.55, 1 }, 90, { name = "Tile_" .. item.key })
	local face = c.face
	local wrap = art(c, 116, 123, 820, ART.rays_card, 0.26, look[3], look[2], ART[item.art] or "")
	fx:bob(wrap, c.g, { ay = 3, py = 2.4, ar = 4, pr = 3.2, ph1 = FX.fr(c.idx + 1) * 6.28, ph2 = FX.fr(c.idx + 9) * 6.28 })
	local amount, typ = Shop.amount(item)
	if item.kind == "customrolls" then
		otext(face, { name = "Title", text = "Custom!", x = 8, y = 14, w = 200, h = 29, size = 28, sw = 7, sh = 3, z = 10 })
		local setP = priceRow(face, 108, 217, 30, 30, 6, "You pick!", 10)
		setP("You pick!", false)
	else
		local word = typ == "rolls" and "Rolls!" or "Cash!"
		otext(face, { name = "Title", text = "+" .. Shop.format(amount) .. " " .. word, x = 8, y = 14, w = 200, h = 29, size = 28, sw = 7, sh = 3, z = 10 })
		priceRow(face, 108, 219, 38, 40, 8, Shop.format(Shop.price(item)), 10, item.kind == "cashrolls" and ART.bal_cash or nil)
	end
	fx:sparkles(face, c.g, { 55, 60, 120, 70 }, 1, 2.6, 24, 20 + c.idx, ART.fx_sparkle, 23)
	local b = hit(c.slot, "Buy", 30)
	productCards[item.key] = c.slot
	wireCard(c, b, function() if item.kind == "customrolls" then openCustomRolls() else buyItem(item) end end)
end

-- reward animation (defined below; the codes card calls it after a successful redeem)
local playReward

local function codesCard()
	local c = makeCard(CONTENT_X, y, 956, 150, cols3({ "A8A0FF", "7F6BFF", "6248F0" }), { 0, 0.55, 1 }, 90, { name = "Codes" })
	local face = c.face
	local wrap = art(c, 106, 71, 820, ART.rays_card, 0.26, { 10, -25, 193 }, { 26, 13, 160, 117 }, ART.codes)
	fx:bob(wrap, c.g, { ay = 3, py = 2.4, ar = 4, pr = 3.2, ph1 = FX.fr(c.idx + 1) * 6.28, ph2 = FX.fr(c.idx + 9) * 6.28 })
	otext(face, { name = "Title", text = "Got a code?", x = 200, y = 22, w = 230, h = 40, size = 38, sw = 9, sh = 3, z = 10, alignX = Enum.TextXAlignment.Left })
	otext(face, { name = "Desc", text = "Enter it for\nfree rewards!", x = 200, y = 68, w = 200, h = 51, size = 22, sw = 5, sh = 2, z = 10,
		alignX = Enum.TextXAlignment.Left, lineH = 1.0 })
	fx:sparkles(face, c.g, { 40, 15, 140, 100 }, 2, 2.4, 22, 40, ART.fx_sparkle, 23)
	-- input box
	local boxF = frame(face, { Name = "CodeBox", Position = UDim2.fromOffset(434, 46), Size = UDim2.fromOffset(292, 58), BackgroundColor3 = WHITE, ZIndex = 12 })
	corner(boxF, 14) stroke(boxF, 4)
	frame(boxF, { Name = "Inset", Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.92, ZIndex = 13 })
	local input = new("TextBox", { Name = "CodeInput", BackgroundTransparency = 1, Font = FONT, TextSize = 26, TextColor3 = NAVY,
		PlaceholderText = "Enter code...", PlaceholderColor3 = hex("A7A9B8"), Text = "", ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -24, 1, 0), ZIndex = 14, Selectable = true }, boxF)
	-- Redeem! pill
	local pw = frame(face, { Name = "Redeem", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(748 + 88, 42 + 33), Size = UDim2.fromOffset(176, 66), ZIndex = 12 })
	local pwScale = new("UIScale", { Scale = 1 }, pw)
	local pd = frame(pw, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.6, ZIndex = 12 })
	corner(pd, 20)
	local pf = frame(pw, { Name = "Face", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE, ZIndex = 13 })
	corner(pf, 16) stroke(pf, 4)
	new("UIGradient", { Rotation = 90, Color = seq({ hex("9CF04A"), hex("62D424"), hex("3FB514") }, { 0, 0.55, 1 }) }, pf)
	gloss(pf, 58, 16, 14, 4)
	shade(pf, 58, 16, 14, 5, 0.18)
	otext(pf, { name = "Label", text = "Redeem!", x = 0, y = 0, w = 168, h = 58, size = 34, sw = 8, sh = 3, z = 15 })
	local rb = hit(pw, "RedeemBtn", 31)
	local busy = false
	local over = false
	if not isTouchOnly then
		rb.MouseEnter:Connect(function() over = true tween(pwScale, 0.16, { Scale = 1.04 }) end)
		rb.MouseLeave:Connect(function() over = false tween(pwScale, 0.16, { Scale = 1 }) end)
	end
	rb.SelectionGained:Connect(function() over = true tween(pwScale, 0.16, { Scale = 1.04 }) end)
	rb.SelectionLost:Connect(function() over = false tween(pwScale, 0.16, { Scale = 1 }) end)
	rb.MouseButton1Down:Connect(function() tween(pwScale, 0.08, { Scale = (over and 1.04 or 1) * 0.92 }) end)
	local function redeem()
		if busy then return end
		busy = true
		local ok, msg = Shop.redeem(input.Text)
		busy = false
		showToast(msg ~= "" and msg or (ok and "Redeemed!" or "Try again!"), ok and rgb(31, 170, 80) or rgb(255, 59, 92))
		if ok then
			input.Text = ""
			local origin = pw
			local cashN = tonumber((msg:match("%+(%d+) Cash") or ""))
			local rollN = tonumber((msg:match("%+(%d+) Rolls") or ""))
			if cashN and cashN > 0 and playReward then playReward("cash", cashN, nil, origin) end
			if rollN and rollN > 0 and playReward then task.delay(cashN and 0.35 or 0, function() playReward("rolls", rollN, nil, origin) end) end
		end
	end
	rb.Activated:Connect(function()
		tween(pwScale, 0.14, { Scale = over and 1.04 or 1 }, Enum.EasingStyle.Back)
		sfx("Click", 0.5)
		if not reduced() then
			local p = pw.AbsolutePosition + pw.AbsoluteSize / 2
			fx:ripple(overlay, ART.fx_ripple, p, fitScale.Scale)
			fx:burst(overlay, ART.fx_sparkle, p, fitScale.Scale)
		end
		task.spawn(redeem)
	end)
	input.FocusLost:Connect(function(enter) if enter then task.spawn(redeem) end end)
	y += 150 + 30
end

local sectionTop, sectionEnd = {}, {} -- v39: canvas y of each section (header top / last row bottom), for OpenSection
for _, sec in ipairs(Shop.Catalog or {}) do
	sectionTop[sec.key] = y
	if sec.layout == "hero" then
		header(sec.key, sec.title)
		for _, item in ipairs(sec.items) do heroCard(item) end
	elseif sec.layout == "pair" then
		header(sec.key, sec.title)
		local col = 0
		for i, item in ipairs(sec.items) do
			passCard(item, CONTENT_X + col * 479, i)
			col += 1
			if col == 2 then col = 0 y += 200 + 16 end
		end
		if col ~= 0 then y += 200 + 16 end
	elseif sec.layout == "tiles" then
		header(sec.key, sec.title)
		local kind = sec.key == "rolls" and "rolls" or "cash"
		local col = 0
		for i, item in ipairs(sec.items) do
			tileCard(item, CONTENT_X + math.floor(col * 239.67 + 0.5), i, kind)
			col += 1
			if col == 4 then col = 0 y += 256 + 16 end
		end
		if col ~= 0 then y += 256 + 16 end
	elseif sec.layout == "codes" then
		header(sec.key, sec.title)
		codesCard()
	end
	sectionEnd[sec.key] = y
end
scroll.CanvasSize = UDim2.fromOffset(0, y + TOP_PAD)

-- ===== device fit (v15: ONE layout on open + on a viewport change, centred below Roblox's top bar) =====
-- the owner, Oct 10 12:29 AM (v14 on his iPad): "it's way too downwards rn ... remove all the gui except the shop one when
-- the shop is open ... it's vibrating which I don't like because of the round starting thing". v14 re-measured the
-- ROUND STARTING banner every frame and glided towards it, so the banner's own animation shook the shop. v15: every
-- other game GUI (RoundUI included) is switched off while the shop is open (ReplicatedStorage.PanelHud), and the panel
-- (with the basket / Shop! / balance boxes / X overhang) is centred ONCE in the screen below Roblox's top bar, with
-- equal 16 pt margins top and bottom. It is laid out again only when the viewport / device profile changes; nothing
-- moves or rescales it per frame.
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end) -- = IgnoreGuiInset (ShopController); explicit for new engines
local pg = player:WaitForChild("PlayerGui")
local GAP = 16     -- pt clear of the top bar and the screen edges (tablet + PC); phones use DP.Margin / 6
local function topbarBottom()
	local y = DP.TopInset or 0
	pcall(function() local tl = GuiService:GetGuiInset() if tl then y = math.max(y, tl.Y) end end)
	pcall(function() local r = GuiService.TopbarInset if r and r.Height > 0 then y = math.max(y, r.Max.Y) end end)
	return y
end
local lastArea = { top = 0, bottom = 0, left = 0, right = 0, topbar = 0 }
local function computeFit()
	local phone = DP.IsPhone
	local h = phone and PH or H
	local vp = DP.Viewport
	local s = DP.Safe
	local m = phone and math.max(6, DP.Margin or 6) or (DP.IsConsole and (DP.Margin or 54) or GAP)
	local EH = h + OV.T + OV.B
	local WX = W + 2 * math.max(OV.L, OV.R) -- the panel is centred on its own middle; the wider overhang sets the room
	local left = s.Left + m
	local right = vp.X - s.Right - m
	local tb = math.max(s.Top, topbarBottom())
	local top = tb + m
	local bottom = vp.Y - s.Bottom - m
	local cap = DP.IsConsole and 1.15 or (DP.IsTablet and (DP.PanelBoost or 1) or 1)
	local f = math.max(0.3, math.min(cap, (right - left) / WX, (bottom - top) / EH))
	local cx = (left + right) / 2
	local cy = (top + bottom) / 2
	lastArea = { top = top, bottom = bottom, left = left, right = right, topbar = tb }
	-- centre of the extended box (panel + overhangs) vertically; the panel's own centre horizontally
	return f, cx, cy - EH * f / 2 + (OV.T + h / 2) * f, h
end
local DIM_MAIN = 0.58
local dimMain = frame(backdrop, { Name = "DimMain", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(15, 20, 40), BackgroundTransparency = 1, ZIndex = 1 })
dimMain.Active = false
local function dim(on, t)
	local a = on and DIM_MAIN or 1
	if t and t > 0 then tween(dimMain, t, { BackgroundTransparency = a }) else dimMain.BackgroundTransparency = a end
end
local fitNow = { f = 1, x = 0, y = 0, h = H }
local function fit()
	local f, x, y, h = computeFit()
	fitNow.f, fitNow.x, fitNow.y, fitNow.h = f, x, y, h
	if main.Size.Y.Offset ~= h then main.Size = UDim2.fromOffset(W, h) end
	if fitScale.Scale ~= f then fitScale.Scale = f end
	local p = UDim2.fromOffset(x, y)
	if main.Position ~= p then main.Position = p end
end
M._area = function() return lastArea end -- (harness)
M._computeFit = computeFit -- (harness)
DP.onChange(function() fit() end)
pcall(function()
	local cam = workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() if gui.Enabled then task.defer(fit) end end) end
end)
fit()

-- polish (v15): a soft white fade at the bottom of the list says "more below"; it hides at the end of the list
local moreFade = frame(panel, { Name = "MoreFade", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
	Size = UDim2.new(1, -9, 0, 46), BackgroundColor3 = WHITE, ZIndex = 40 })
moreFade.Active = false
new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.55, 0.45), NumberSequenceKeypoint.new(1, 0.1) }) }, moreFade)
local function updateMoreFade()
	local okA, maxY = pcall(function() return scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y end)
	if not okA then return end
	local want = maxY > 4 and scroll.CanvasPosition.Y < maxY - 4
	if moreFade.Visible ~= want then moreFade.Visible = want end
end
scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(updateMoreFade)
scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(updateMoreFade)

-- ===== balances (+ hold while a reward animation counts them up) =====
local hold = { cash = 0, rolls = 0 }
local bal = { cash = { cur = Shop.cash(), prev = Shop.cash(), at = 0 }, rolls = { cur = Shop.rolls(), prev = Shop.rolls(), at = 0 } }
local function updateBalance()
	if hold.cash == 0 then setBal(balA, Shop.cash()) end
	if hold.rolls == 0 then setBal(balB, Shop.rolls()) end
end
Shop.BalanceChanged:Connect(function(cash, rolls)
	for k, v in pairs({ cash = cash, rolls = rolls }) do
		local b = bal[k]
		if v ~= b.cur then b.prev = b.cur b.cur = v b.at = os.clock() end
	end
	updateBalance()
end)
updateBalance()

-- ===== purchase reward: icons burst from the card, stream into the balance box, number counts up =====
local hud = nil
local function hudCashIcon()
	hud = hud or DP.gui(pg, "HUD")
	local cc = hud and hud.Enabled and hud:FindFirstChild("CurrencyContainer")
	local bar = cc and cc.Visible and cc:FindFirstChild("CashBar")
	return bar and bar:FindFirstChild("CashIcon")
end
playReward = function(kind, amount, productKey, originObj)
	if not amount or amount <= 0 then return end
	if kind == "globalluck" then
		-- Global 2x Luck bought: no counter to fly to -> clovers burst out of the hero card + "+1 HOUR!"
		for _, r in ipairs(ownedHooks) do r() end
		local src = originObj or (productKey and productCards[productKey])
		local vp = DP.Viewport
		local origin, osize = vp / 2, Vector2.new(420, 160)
		if src and gui.Enabled and src.AbsoluteSize.X > 0 then
			origin = src.AbsolutePosition + src.AbsoluteSize / 2
			osize = src.AbsoluteSize
		end
		local hours = math.max(1, math.floor(amount / 3600 + 0.5))
		RewardFX.celebrate({ origin = origin, originSize = osize, ui = gui.Enabled and fitScale.Scale or (DP.HudScale or 1),
			text = hours == 1 and "+1 HOUR!" or ("+" .. hours .. " HOURS!"), sfx = function(n) sfx(n, 0.5) end })
		return
	end
	kind = kind == "rolls" and "rolls" or "cash"
	local vp = DP.Viewport
	local origin, osize
	local src = originObj or (productKey and productCards[productKey])
	if src and gui.Enabled then
		origin = src.AbsolutePosition + src.AbsoluteSize / 2
		osize = src.AbsoluteSize
	else
		origin = vp / 2
		osize = Vector2.new(200, 200)
	end
	local spec = { kind = kind, amount = amount, amountText = Shop.format(amount), origin = origin, originSize = osize,
		sfx = function(n) sfx(n, 0.5) end }
	if gui.Enabled then
		local b = kind == "cash" and balA or balB
		local st = bal[kind]
		local from, to
		if st.cur - st.prev == amount and os.clock() - st.at < 3 then from, to = st.prev, st.cur
		else from, to = st.cur, st.cur + amount end
		hold[kind] += 1
		setBal(b, from)
		spec.from, spec.to = from, to
		spec.ui = fitScale.Scale
		spec.target = { icon = b.icon, iconScale = b.iconScale, box = b.holder, boxScale = b.boxScale,
			setValue = function(v) setBal(b, v) end,
			onDone = function() hold[kind] = math.max(0, hold[kind] - 1) updateBalance() end }
	else
		spec.ui = DP.HudScale or 1
		local ic = kind == "cash" and hudCashIcon() or nil
		spec.target = { icon = ic }
		spec.fallbackTarget = Vector2.new(vp.X - 120, 90)
	end
	RewardFX.play(spec)
end
if Shop.RewardGranted then
	Shop.RewardGranted:Connect(function(kind, amount, key) playReward(kind, amount, key, nil) end)
end

-- ===== open / close =====
local closing = false
local cascadeToken = 0
-- v13: the lobby HUD steps aside while the shop is open (ShopGui.ShopHud, lists in ShopConfig)
-- v15: ReplicatedStorage.PanelHud (every other game GUI off while the shop is open; RoundUI included). Rollback to the
-- v13/v14 hider (lobby HUD only, RoundUI kept): ShopConfig.UsePanelHud = false.
local hudHider
if CFG.UsePanelHud ~= false and ReplicatedStorage:FindFirstChild("PanelHud") then
	hudHider = require(ReplicatedStorage.PanelHud).new(gui, { reduced = reduced })
else
	hudHider = ShopHud.new({ hide = CFG.HideHudWhenOpen or {}, keep = CFG.KeepHudWhenOpen or {}, reduced = reduced })
end
M._hud = hudHider -- (harness)
local function hide()
	if closing or not gui.Enabled then return end
	closing = true
	sfx("Click", 0.4)
	cascadeToken += 1
	hudHider:show() -- the HUD slides back in while the panel pops out
	if reduced() then gui.Enabled = false closing = false return end
	tween(popScale, 0.12, { Scale = 0.85 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	dim(false, 0.12)
	task.delay(0.13, function() gui.Enabled = false closing = false end)
end
-- v39: scroll the list to a canvas y given in design units. Works whichever units CanvasPosition uses under the Fit/Pop UIScales:
-- the clamped maximum (read back after asking for a huge value) over the design maximum is the unit ratio.
local function scrollToDesign(yDesign, winH)
	local maxD = math.max(0, scroll.CanvasSize.Y.Offset - winH)
	if maxD <= 0 then scroll.CanvasPosition = Vector2.zero return scroll.CanvasPosition end
	yDesign = math.clamp(yDesign, 0, maxD)
	scroll.CanvasPosition = Vector2.new(0, 1e7)
	local M = scroll.CanvasPosition.Y
	local r
	if M > 0 and M < 1e6 then
		r = M / maxD
	else
		local ok, a = pcall(function() return scroll.AbsoluteCanvasSize.Y end)
		r = (ok and a and a > 0) and (a / math.max(1, scroll.CanvasSize.Y.Offset)) or 1
	end
	scroll.CanvasPosition = Vector2.new(0, math.floor(yDesign * r + 0.5))
	return scroll.CanvasPosition
end
-- batch 161: a failed cash purchase jumps the shop to the Cash section (the
-- Robux cash packs), so the player sees how to get cash instead of only a toast.
-- Reuses the v39 scroll machinery; no new UI, no price/economy change.
local function jumpToCash()
	if not gui.Enabled then return end
	local top = sectionTop.cash
	if not top then return end
	local winH = math.max(1, main.Size.Y.Offset - 10)
	scrollToDesign(top, winH)
end
local function onOpen()
	updateBalance()
	for _, r in ipairs(ownedHooks) do r() end
	fit()
	scroll.CanvasPosition = Vector2.zero
	-- v39: OpenSection ("rolls" from Roll's Buy Rolls, "cash" from the HUD's cash +; "passes" from the winner modal's ×1.5 chip,
	-- batch 162; "boost" from the roll screen's luck orb, batch 166) opens on that section instead of the Global 2x Luck hero
	-- at the top. Read once, then cleared, so the normal Shop button still opens at the top.
	-- Shop button still opens at the top.
	local want = gui:GetAttribute("OpenSection")
	if want ~= nil then gui:SetAttribute("OpenSection", nil) end
	if want == "rolls" or want == "cash" or want == "passes" or want == "boost" then
		local top = want == "passes" and sectionTop.passes or (want == "boost" and sectionTop.boost or (sectionTop.cash or sectionTop.rolls))
		if top then
			local winH = math.max(1, main.Size.Y.Offset - 10) -- the list's window in canvas (design) units
			local target = top
			-- Buy Rolls: if Cash + Rolls don't both fit, slide down just enough to show the whole Rolls row (Cash stays partly in view)
			local rollsBottom = sectionEnd.rolls and (sectionEnd.rolls + TOP_PAD - 16 + 2) -- the Rolls row's bottom edge (+2 px)
			if want == "rolls" and rollsBottom and rollsBottom - target > winH then
				target = math.min(sectionTop.rolls or target, rollsBottom - winH)
			end
			local placed = scrollToDesign(target, winH)
			-- the panel pops in from 0.6 scale: re-apply once it has settled (no-op if nothing drifted; skipped if they already scrolled)
			task.delay(0.5, function()
				if gui.Enabled and placed and scroll.CanvasPosition == placed then scrollToDesign(target, winH) end
			end)
		end
	end
	task.defer(updateMoreFade)
	cascadeToken += 1
	local my = cascadeToken
	if reduced() then
		popScale.Scale = 1
		dim(true)
		for _, c in ipairs(cascade) do c.pop.Visible = true c.inScale.Scale = 1 c.pop.Position = UDim2.fromScale(0.5, 0.5) end
		fx:Stop()
		return
	end
	popScale.Scale = 0.8
	dim(false)
	tween(popScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
	dim(true, 0.12)
	basketScale.Scale = 0.5
	tween(basketScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.08)
	-- cascade: on-screen headers + cards pop in 40 ms apart (the rest are simply there)
	task.defer(function()
		local top = scroll.AbsolutePosition.Y + scroll.AbsoluteSize.Y / math.max(popScale.Scale, 0.1) + 40
		local above = scroll.AbsolutePosition.Y - 40 -- v39: the list can open scrolled (OpenSection); cards above the window don't cascade
		local n = 0
		for _, c in ipairs(cascade) do
			local onScreen = c.slot.AbsolutePosition.Y < top and c.slot.AbsolutePosition.Y + c.slot.AbsoluteSize.Y > above
			if onScreen and n < 14 then
				local d = 0.06 + n * 0.025
				n += 1
				c.pop.Visible = false
				c.inScale.Scale = 0.85
				c.pop.Position = UDim2.new(0.5, 0, 0.5, 26)
				task.delay(d, function()
					if my ~= cascadeToken then c.pop.Visible = true return end
					c.pop.Visible = true
					tween(c.inScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
					tween(c.pop, 0.15, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
				end)
			else
				c.pop.Visible = true
				c.inScale.Scale = 1
				c.pop.Position = UDim2.fromScale(0.5, 0.5)
			end
		end
	end)
	fx:Start()
end
backdrop.MouseButton1Click:Connect(hide)
-- close X: hover rotate + grow, press shrink, then close
local function xHover(on)
	tween(closeWrap, on and 0.12 or 0.1, { Rotation = on and 14 or 0 }, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad)
	tween(closeScale, on and 0.12 or 0.1, { Scale = on and 1.08 or 1 }, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad)
end
if not isTouchOnly then
	closeBtn.MouseEnter:Connect(function() xHover(true) end)
	closeBtn.MouseLeave:Connect(function() xHover(false) end)
end
closeBtn.SelectionGained:Connect(function() xHover(true) end)
closeBtn.SelectionLost:Connect(function() xHover(false) end)
closeBtn.MouseButton1Down:Connect(function() tween(closeScale, 0.08, { Scale = 0.9 }) end)
closeBtn.Activated:Connect(function() xHover(false) hide() end)
gui:SetAttribute("DP_CloseHook", true) -- console B (DeviceLayout) fires DP_Close -> same animated close as the X
gui:GetAttributeChangedSignal("DP_Close"):Connect(hide)
-- lobby only (ShopConfig.LobbyOnly): RoundSystem sets the player attribute InRound while they are in a round
local function blockedByRound() return CFG.LobbyOnly == true and Shop.inRound() end
local tickToken = 0
local function startTicker()
	tickToken += 1
	local my = tickToken
	task.spawn(function()
		while my == tickToken and gui.Enabled do
			if heroTick then heroTick() end
			task.wait(1 - (Shop.serverNow() % 1) + 0.02) -- tick on the second
		end
	end)
end
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled then
		if blockedByRound() then
			gui.Enabled = false
			pcall(function()
				game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Shop", Text = "The shop opens in the lobby!", Duration = 3 })
			end)
			return
		end
		hudHider:hide()
		onOpen()
		startTicker()
	else
		tickToken += 1
		hudHider:show()
		closing = false
		fx:Stop() cascadeToken += 1
	end
end)
-- a round pulls the player in -> close (and the HUD comes back the way LobbyHUDVisibility wants it)
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if gui.Enabled and blockedByRound() then hide() end
end)
-- death / reset -> close, so the HUD is restored with the respawn
local function bindChar(char)
	local hum = char and char:WaitForChild("Humanoid", 10)
	if hum then hum.Died:Connect(function() if gui.Enabled then hide() end end) end
end
if player.Character then task.spawn(bindChar, player.Character) end
player.CharacterAdded:Connect(function(char)
	if gui.Enabled then gui.Enabled = false end
	task.spawn(bindChar, char)
end)
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function()
	if gui.Enabled then if reduced() then fx:Stop() else fx:Start() end end
end)
Shop.OwnershipChanged:Connect(function() for _, r in ipairs(ownedHooks) do r() end end)
Shop.GlobalLuckChanged:Connect(function() for _, r in ipairs(ownedHooks) do r() end end)
-- ===== custom rolls popup (Nov 4 2026): the 4th rolls tile ("Custom!") opens this. The player picks any
-- quantity (1..CUSTOM_ROLLS_MAX), sees the exact Cash cost live on the pack-curve price, and buys with Cash.
-- Display + input only: the server recomputes the cost and validates funds/quantity (ShopPurchaseHandler).
local customUI = {}
openCustomRolls = function()
	if not customUI.built then
		customUI.built = true
		customUI.qty = 25
		local CW, CH = 480, 356
		local catch = new("TextButton", { Name = "CustomCatch", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Selectable = false,
			ZIndex = 55, Visible = false }, pop)
		local card = frame(pop, { Name = "CustomRolls", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(CW, CH), BackgroundColor3 = WHITE, Visible = false, ZIndex = 56 })
		corner(card, 22) stroke(card, 5)
		local cardScale = new("UIScale", { Scale = 1 }, card)
		otext(card, { name = "Title", text = "Custom Rolls!", x = 0, y = 10, w = CW, h = 44, size = 38, sw = 9, sh = 3, z = 58 })
		otext(card, { name = "Desc", text = "Choose your rolls. Check the Cash cost below.", x = 0, y = 58, w = CW, h = 24,
			size = 18, sw = 0, sh = 0, z = 58, color = hex("5A6488") })
		-- stepper [ - ] [ qty ] [ + ]
		local function stepBtn(x, label, delta)
			local pw = frame(card, { Name = "Step" .. delta, Position = UDim2.fromOffset(x, 96), Size = UDim2.fromOffset(56, 56), ZIndex = 57 })
			local ps = new("UIScale", { Scale = 1 }, pw)
			local pf = frame(pw, { Name = "Face", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = WHITE, ZIndex = 58 })
			corner(pf, 16) stroke(pf, 4)
			new("UIGradient", { Rotation = 90, Color = seq({ hex("8FD3FF"), hex("4FAAF8"), hex("3386D3") }, { 0, 0.55, 1 }) }, pf)
			gloss(pf, 50, 16, 59, 4)
			otext(pf, { name = "L", text = label, x = 0, y = -2, w = 50, h = 50, size = 34, sw = 8, sh = 2, z = 60 })
			local b = hit(pw, "Hit", 61)
			b.Activated:Connect(function()
				tween(ps, 0.1, { Scale = 0.88 })
				tween(ps, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
				sfx("Click", 0.5)
				customUI.set(customUI.qty + delta)
			end)
		end
		stepBtn(58, "-", -1)
		stepBtn(366, "+", 1)
		local qtyBox = frame(card, { Name = "QtyBox", Position = UDim2.fromOffset(130, 96), Size = UDim2.fromOffset(220, 56), BackgroundColor3 = WHITE, ZIndex = 57 })
		corner(qtyBox, 14) stroke(qtyBox, 4)
		local qtyIn = new("TextBox", { Name = "Qty", BackgroundTransparency = 1, Font = FONT, TextSize = 30, TextColor3 = NAVY,
			Text = "25", ClearTextOnFocus = false, Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), ZIndex = 58 }, qtyBox)
		-- quick picks
		for i, q in ipairs({ 25, 100, 250, 500 }) do
			local pw = frame(card, { Name = "Quick" .. q, Position = UDim2.fromOffset(30 + (i - 1) * 108, 168), Size = UDim2.fromOffset(96, 40), ZIndex = 57 })
			local pf = frame(pw, { Name = "Face", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundColor3 = hex("EEF1F8"), ZIndex = 58 })
			corner(pf, 12) stroke(pf, 3, hex("C9CCD6"))
			otext(pf, { name = "L", text = tostring(q), x = 0, y = 0, w = 92, h = 36, size = 22, sw = 0, sh = 0, z = 59, color = NAVY })
			local b = hit(pw, "Hit", 60)
			b.Activated:Connect(function() sfx("Click", 0.5) customUI.set(q) end)
		end
		-- live cost + balance
		local setCost = priceRow(card, CW / 2, 240, 34, 30, 4, "= 500 Cash", 58, ART.bal_cash)
		local _, setBal = otext(card, { name = "Bal", text = "", x = 0, y = 262, w = CW, h = 20, size = 16, sw = 0, sh = 0, z = 58, color = hex("5A6488") })
		-- Buy! pill (redeem style)
		local bw = frame(card, { Name = "BuyWrap", Position = UDim2.fromOffset((CW - 220) / 2, 288), Size = UDim2.fromOffset(220, 60), ZIndex = 57 })
		local bs = new("UIScale", { Scale = 1 }, bw)
		local bd = frame(bw, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.6, ZIndex = 57 })
		corner(bd, 20)
		local bf = frame(bw, { Name = "Face", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE, ZIndex = 58 })
		corner(bf, 16) stroke(bf, 4)
		new("UIGradient", { Rotation = 90, Color = seq({ hex("9CF04A"), hex("62D424"), hex("3FB514") }, { 0, 0.55, 1 }) }, bf)
		gloss(bf, 52, 16, 59, 4)
		local buyLbl, setBuy, buyDrop = otext(bf, { name = "Label", text = "Buy 25 Rolls!", x = 0, y = 0, w = 212, h = 52, size = 34, sw = 8, sh = 3, z = 60 })
		local bb = hit(bw, "BuyHit", 61)
		-- close X
		local xw = frame(card, { Name = "XWrap", Position = UDim2.fromOffset(CW - 52, 10), Size = UDim2.fromOffset(42, 42), ZIndex = 59 })
		img(xw, ART.close_x, { Name = "X", Size = UDim2.fromScale(1, 1), ZIndex = 59 })
		local xb = hit(xw, "XHit", 60)
		-- logic
		local MAXQ = Shop.Config.CUSTOM_ROLLS_MAX or 10000
		local function refreshLabels()
			local q = math.max(1, math.min(customUI.qty, MAXQ))
			setCost("= " .. Shop.format(Shop.customRollsCost(q)) .. " Cash", true)
			setBal("You have " .. Shop.format(Shop.cash()) .. " Cash")
			local bt = "Buy " .. Shop.format(q) .. (q == 1 and " Roll!" or " Rolls!")
			local bs2 = math.max(20, math.min(34, math.floor(34 * 200 / math.max(1, textW(bt, 34)))))
			buyLbl.TextSize = bs2
			if buyDrop then buyDrop.TextSize = bs2 end
			setBuy(bt)
		end
		customUI.refresh = refreshLabels
		customUI.set = function(q)
			q = math.floor(tonumber(q) or 1)
			customUI.qty = math.max(1, math.min(q, MAXQ))
			if qtyIn.Text ~= tostring(customUI.qty) then qtyIn.Text = tostring(customUI.qty) end
			refreshLabels()
		end
		customUI.close = function()
			customUI.open = false
			catch.Visible = false
			card.Visible = false
		end
		customUI.show = function()
			customUI.open = true
			refreshLabels()
			catch.Visible = true
			card.Visible = true
			cardScale.Scale = 0.8
			tween(cardScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
			sfx("Click", 0.4)
		end
		qtyIn:GetPropertyChangedSignal("Text"):Connect(function()
			local d = string.sub((string.gsub(qtyIn.Text, "%D", "")), 1, 7)
			if d ~= qtyIn.Text then qtyIn.Text = d return end
			local q = tonumber(d)
			if q then customUI.qty = math.max(1, math.min(q, MAXQ)) refreshLabels() end
		end)
		qtyIn.FocusLost:Connect(function() qtyIn.Text = tostring(customUI.qty) end)
		catch.Activated:Connect(function() customUI.close() end)
		xb.Activated:Connect(function() sfx("Click", 0.5) customUI.close() end)
		bb.Activated:Connect(function()
			tween(bs, 0.1, { Scale = 0.9 })
			tween(bs, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
			sfx("Click", 0.5)
			local q = math.max(1, math.min(customUI.qty, MAXQ))
			if Shop.cash() < Shop.customRollsCost(q) then
				showToast("Not enough cash!", rgb(255, 59, 92))
				customUI.close()
				jumpToCash()
				return
			end
			Shop.buyWithCash("RollsCustom", q)
		end)
		Shop.CashPurchaseResult:Connect(function(status, id)
			if status == "PurchaseSuccess" and id == "RollsCustom" and customUI.open then
				customUI.close()
				if playReward then playReward("rolls", customUI.qty, nil, card) end
			end
		end)
		Shop.BalanceChanged:Connect(function() if customUI.open then refreshLabels() end end)
	end
	customUI.show()
end

Shop.CashPurchaseResult:Connect(function(status, id, nm)
	if status == "PurchaseSuccess" then showToast("Purchased " .. tostring(nm or id) .. "!", rgb(31, 170, 80))
	elseif status == "InsufficientFunds" then showToast("Not enough cash!", rgb(255, 59, 92)) jumpToCash()
	elseif status == "Restricted" then showToast("Not available in your region", rgb(255, 59, 92))
	elseif status == "CheckFailed" then showToast("Can't verify availability - try again", rgb(255, 59, 92)) end
end)
Shop.PurchaseFinished:Connect(function(kind, _, bought)
	if bought and kind == "pass" then showToast("Thanks! Pass unlocked!", rgb(31, 170, 80)) end
	-- products: the reward fly-to-counter (RewardGranted) is the thank-you
end)
if gui.Enabled then
	if blockedByRound() then gui.Enabled = false else hudHider:hide() onOpen() startTicker() end
end
end

return M
````

## s0363-part-1

Path: `StarterGui/ShopGui/ShopViewLegacy.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `570062c423c41560cb78bdd05855e8962924d369788157cd6308c5114b0da313`.

````lua
-- ShopView (legacy look, v22) - the pre-Oct-2026 shop drawn as a swappable view module.
-- Wiring comes from ReplicatedStorage.ShopService (see the contract in ShopGui.ShopController). This is the
-- placeholder look until the new design replaces this module; purchases already use the real ShopConfig ids.
local M = {}
function M.mount(gui, Shop)
local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local RunService = game:GetService('RunService')
local TweenService = game:GetService('TweenService')
local MarketplaceService = game:GetService('MarketplaceService')
local SoundManager = require(ReplicatedStorage:WaitForChild('SoundManager', 5))
local UI = require(ReplicatedStorage:WaitForChild('GameUI', 10))
local ShopProducts = Shop.Config
local Vide = require(ReplicatedStorage:WaitForChild('Vide'))
local ROBUX = ShopProducts.GamePasses
local DEV = ShopProducts.Products
local ROBUX_ICON='rbxassetid://104482518836699'
local SHOP_ICON='rbxassetid://114395480108146'
local CASH_ICON='rbxassetid://106254793390209'
local ROLL_ICON='rbxassetid://85069773014362'
local rgb=Color3.fromRGB
local P={Ink=rgb(38,32,74),Deep=rgb(24,18,48),Sub=rgb(150,158,196),BgTop=rgb(96,132,240),BgBot=rgb(150,110,228),White=rgb(255,255,255),CardBg=rgb(255,255,255),Line=rgb(214,224,244),Gold=rgb(250,190,60),GoldHi=rgb(255,226,150),Green=rgb(74,205,138),GreenHi=rgb(140,240,180),Blue=rgb(90,168,245),Purple=rgb(162,128,245),Orange=rgb(248,168,96),Pink=rgb(244,132,180),Red=rgb(238,96,110),RedHi=rgb(255,150,160)}
local player=Players.LocalPlayer
gui.Enabled=false gui.ResetOnSpawn=false gui.IgnoreGuiInset=true
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling gui.DisplayOrder=191
for _,c in ipairs(gui:GetChildren()) do if not c:IsA('LuaSourceContainer') then c:Destroy() end end
local function label(parent,props)
	local l=UI.new('TextLabel',{BackgroundTransparency=1,Font=Enum.Font.FredokaOne,Text=props.Text or '',TextColor3=props.Color or P.Ink,TextSize=props.Size or 14,Size=props.Dim or UDim2.fromScale(1,1),Position=props.Pos or UDim2.new(),AnchorPoint=props.Anchor or Vector2.zero,TextXAlignment=props.X or Enum.TextXAlignment.Center,TextYAlignment=props.Y or Enum.TextYAlignment.Center,TextWrapped=props.Wrap or false,TextScaled=props.Scaled or false,ZIndex=props.Z or 10,Parent=parent})
	if props.Max then UI.new('UITextSizeConstraint',{MaxTextSize=props.Max,MinTextSize=props.Min or 8,Parent=l}) end
	if props.Stroke then UI.textStroke(l,props.Stroke,props.StrokeColor or P.Ink) end
	return l
end
local function image(parent,asset,props)
	return UI.new('ImageLabel',{BackgroundTransparency=1,Image=asset,ImageColor3=props.Color or P.White,Size=props.Dim or UDim2.fromOffset(28,28),Position=props.Pos or UDim2.new(),AnchorPoint=props.Anchor or Vector2.zero,ScaleType=Enum.ScaleType.Fit,ZIndex=props.Z or 10,Parent=parent})
end
local function corner(p,r) return UI.new('UICorner',{CornerRadius=UDim.new(0,r or 12),Parent=p}) end
local function stroke(p,t,col) return UI.new('UIStroke',{Thickness=t or 2,Color=col or P.Line,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,LineJoinMode=Enum.LineJoinMode.Round,Parent=p}) end
local backdrop=UI.new('TextButton',{Name='Backdrop',Size=UDim2.fromScale(1,1),BackgroundColor3=P.Deep,BackgroundTransparency=0.5,BorderSizePixel=0,Text='',AutoButtonColor=false,ZIndex=1,Parent=gui})
local DP = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile")) -- device fit (Tab)
local main=UI.new('Frame',{Name='Main',AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(980,660),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=3,Parent=gui})
UI.corner(main,30) UI.stroke(main,6,P.Ink)
local bg=UI.new('Frame',{Size=UDim2.fromScale(1,1),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=3,Parent=main})
UI.corner(bg,24) UI.grad(bg,P.BgTop,P.BgBot,90)
local mainScale=UI.new('UIScale',{Scale=0.85,Parent=main})
UI.new('UISizeConstraint',{MinSize=Vector2.new(0,0),MaxSize=Vector2.new(1180,820),Parent=main})
local scaleTarget=Vide.source(0.85)
local scaleSp
Vide.root(function() scaleSp=Vide.spring(function() return scaleTarget() end,0.45,0.75) scaleTarget(0.85) end)
RunService.Heartbeat:Connect(function() local fit,PH,PW=DP.panelFit(980,660,340) main.Size=UDim2.fromOffset(PW,PH) mainScale.Scale=scaleSp()*fit main.Position=UDim2.new(0.5,0,0.5,DP.panelOffsetY(PH, fit, gui)) end) -- phone: shorter panel, bigger text (Tab)
local function hide() SoundManager:playSFX('Click',0.4) scaleTarget(0.85) task.delay(0.2,function() gui.Enabled=false end) end
backdrop.MouseButton1Click:Connect(hide)
local header=UI.new('Frame',{Name='Header',Size=UDim2.new(1,-28,0,96),Position=UDim2.fromOffset(14,14),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=5,Parent=main})
corner(header,20) UI.grad(header,P.Ink,rgb(60,40,110),90) stroke(header,3,rgb(90,70,150))
image(header,SHOP_ICON,{Dim=UDim2.fromOffset(64,64),Pos=UDim2.fromOffset(16,16),Z=9})
label(header,{Text='SHOP',Size=36,Color=P.White,Pos=UDim2.fromOffset(92,16),Dim=UDim2.fromOffset(400,40),X=Enum.TextXAlignment.Left,Z=8,Stroke=4})
label(header,{Text='passes - cash - rolls',Size=14,Color=P.GoldHi,Pos=UDim2.fromOffset(94,58),Dim=UDim2.fromOffset(400,20),X=Enum.TextXAlignment.Left,Z=8,Stroke=2})
local closeBtn=UI.new('TextButton',{Name='Close',Size=UDim2.fromOffset(46,46),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-16,0.5,0),BackgroundColor3=P.Red,BorderSizePixel=0,Text='',AutoButtonColor=false,ZIndex=12,Parent=header})
corner(closeBtn,12) stroke(closeBtn,3,P.Ink) UI.grad(closeBtn,P.RedHi,P.Red,90)
label(closeBtn,{Text='X',Size=22,Color=P.White,Dim=UDim2.fromScale(1,1),Z=15,Stroke=2})
UI.hover(closeBtn,1,1.08)
closeBtn.MouseButton1Click:Connect(hide)
-- console (Tab, v11): DeviceLayout fires DP_Close when B is pressed, so B gets the same animated close as the X
gui:SetAttribute("DP_CloseHook", true)
gui:GetAttributeChangedSignal("DP_Close"):Connect(hide)

local pills=UI.new('Frame',{Name='Pills',AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-72,0.5,0),Size=UDim2.fromOffset(280,50),BackgroundTransparency=1,ZIndex=9,Parent=header})
UI.new('UIListLayout',{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Right,VerticalAlignment=Enum.VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,10),Parent=pills})
local function currencyPill(order,icon,txt)
	local pill=UI.new('Frame',{Size=UDim2.fromOffset(132,48),BackgroundColor3=P.White,BorderSizePixel=0,LayoutOrder=order,ZIndex=10,Parent=pills})
	corner(pill,12) stroke(pill,2.5,P.Ink)
	image(pill,icon,{Dim=UDim2.fromOffset(28,28),Pos=UDim2.fromOffset(9,10),Z=12})
	return label(pill,{Text=txt,Size=20,Color=P.Ink,Pos=UDim2.fromOffset(42,0),Dim=UDim2.new(1,-50,1,0),X=Enum.TextXAlignment.Left,Z=12})
end
local cashText=currencyPill(1,CASH_ICON,'0')
local rollsText=currencyPill(2,ROLL_ICON,'0')
local scroll=UI.new('ScrollingFrame',{Name='Products',Position=UDim2.fromOffset(20,122),Size=UDim2.new(1,-40,1,-136),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=6,ScrollBarImageColor3=P.Line,ScrollBarImageTransparency=0.2,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ZIndex=6,Parent=main})
UI.new('UIListLayout',{FillDirection=Enum.FillDirection.Vertical,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,14),Parent=scroll})
UI.new('UIPadding',{PaddingTop=UDim.new(0,4),PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8),PaddingBottom=UDim.new(0,18),Parent=scroll})
local function headerRow(title,order)
	local row=UI.new('Frame',{Size=UDim2.new(1,0,0,40),BackgroundTransparency=1,LayoutOrder=order,ZIndex=9,Parent=scroll})
	label(row,{Text=title,Size=26,Color=P.White,Dim=UDim2.fromScale(1,1),Stroke=5})
	local line=UI.new('Frame',{Size=UDim2.new(0.18,0,0,3),AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,2),BackgroundColor3=P.Gold,BorderSizePixel=0,ZIndex=9,Parent=row})
	corner(line,2)
end
local ownedAttr=function(id) return player:GetAttribute('Pass_'..id)==true end
local function priceBtn(parent,props)
	local b=UI.new('TextButton',{Size=props.dim,Position=props.pos,BackgroundColor3=props.color,BorderSizePixel=0,Text='',AutoButtonColor=false,ZIndex=12,Parent=parent})
	corner(b,12) stroke(b,3,P.Ink)
	if props.grad then UI.grad(b,props.grad[1],props.grad[2],90) end
	if props.icon then image(b,props.icon,{Dim=UDim2.fromOffset(22,22),Pos=UDim2.fromOffset(12,(props.dim.Y.Offset-22)/2),Z=14}) end
	label(b,{Text=props.text,Size=18,Color=P.White,Pos=UDim2.fromOffset(props.icon and 40 or 0,0),Dim=UDim2.new(1,props.icon and -46 or 0,1,0),X=props.icon and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,Z=14,Stroke=3})
	UI.hover(b,1,1.04)
	return b
end
local PASSES={
	{id='VIPPass',name='VIP PASS',desc='+50% Coins, Golden Tag & Crown!',emoji='👑',cashPrice=1000,color=P.Gold,robux=ROBUX.VIPPass},
	{id='DoubleCoins',name='2X COINS',desc='Permanently double all coin earnings!',emoji='💰',cashPrice=800,color=P.Pink,robux=ROBUX.DoubleCoins},
	{id='SuperLuck',name='SUPER LUCK',desc='Permanent +50% Mythic & Celestial rolls!',emoji='🍀',cashPrice=1200,color=P.Purple,robux=ROBUX.SuperLuck},
	{id='FastRoll',name='FAST ROLL',desc='Unlock FAST ROLL & AUTO ROLL!',emoji='⚡',cashPrice=900,color=P.Blue,robux=ROBUX.FastRoll},
}
headerRow('Permanent Passes',1)
local passGrid=UI.new('Frame',{Name='PassGrid',Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,LayoutOrder=2,ZIndex=8,Parent=scroll})
UI.new('UIGridLayout',{CellSize=UDim2.new(0.235,-12,0,300),CellPadding=UDim2.new(0.02,0,0,16),SortOrder=Enum.SortOrder.LayoutOrder,Parent=passGrid})
local passCards={}
for i,d in ipairs(PASSES) do
	local card=UI.new('Frame',{Name='Pass'..i,Size=UDim2.new(),BackgroundColor3=P.CardBg,BorderSizePixel=0,ZIndex=8,Parent=passGrid})
	card.LayoutOrder=i
	corner(card,18) stroke(card,2.5,P.Ink)
	local band=UI.new('Frame',{Size=UDim2.new(1,0,0,74),BackgroundColor3=d.color,BorderSizePixel=0,ZIndex=9,Parent=card})
	corner(band,18) UI.grad(band,d.color:Lerp(P.White,0.15),d.color:Lerp(P.Ink,0.15),90)
	local bandFix=UI.new('Frame',{Size=UDim2.new(1,0,0.5,0),Position=UDim2.new(0,0,1,0),BackgroundColor3=d.color,BorderSizePixel=0,ZIndex=9,Parent=band})
	label(band,{Text=d.emoji,Size=32,Dim=UDim2.fromScale(1,1),Z=11,Stroke=3})
	label(card,{Text=d.name,Size=20,Color=P.Ink,Pos=UDim2.fromOffset(0,84),Dim=UDim2.new(1,0,0,26),Z=11})
	label(card,{Text=d.desc,Size=11,Color=P.Sub,Pos=UDim2.fromOffset(14,112),Dim=UDim2.new(1,-28,0,46),Y=Enum.TextYAlignment.Top,Wrap=true,Z=11})
	local row=UI.new('Frame',{Position=UDim2.new(0,0,1,-62),Size=UDim2.new(1,0,0,54),BackgroundTransparency=1,ZIndex=11,Parent=card})
	local cashBtn=priceBtn(row,{dim=UDim2.new(0.5,-16,0,54),pos=UDim2.new(0,10,0,0),color=P.Green,grad={P.GreenHi,P.Green},icon=CASH_ICON,text=tostring(d.cashPrice)})
	cashBtn.MouseButton1Click:Connect(function() SoundManager:playSFX('Click',0.5) Shop.buyWithCash(d.id) end)
	local robuxBtn=priceBtn(row,{dim=UDim2.new(0.5,-16,0,54),pos=UDim2.new(0.5,4,0,0),color=P.Ink,icon=ROBUX_ICON,text=tostring(d.robux.price)})
	robuxBtn.MouseButton1Click:Connect(function() SoundManager:playSFX('Click',0.5) Shop.buyPass(d.id) end)
	local ownedOverlay=UI.new('Frame',{Name='Owned',Size=UDim2.fromScale(1,1),BackgroundColor3=P.Green,BorderSizePixel=0,ZIndex=20,Visible=false,Parent=card})
	corner(ownedOverlay,18)
	label(ownedOverlay,{Text='OWNED',Size=22,Color=P.White,Dim=UDim2.fromScale(1,1),Z=21,Stroke=4})
	passCards[i]={def=d,card=card,overlay=ownedOverlay}
end
local function packSection(title,order,defs,iconAsset,tint)
	headerRow(title,order)
	local grid=UI.new('Frame',{Name=title..'Grid',Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,LayoutOrder=order+1,ZIndex=8,Parent=scroll})
	UI.new('UIGridLayout',{CellSize=UDim2.new(0.235,-10,0,182),CellPadding=UDim2.new(0.02,0,0,14),SortOrder=Enum.SortOrder.LayoutOrder,Parent=grid})
	for i,p in ipairs(defs) do
		local tile=UI.new('TextButton',{Name='Tile'..i,Size=UDim2.new(),BackgroundColor3=P.CardBg,BorderSizePixel=0,Text='',AutoButtonColor=false,ZIndex=8,Parent=grid})
		tile.LayoutOrder=i
		corner(tile,16) stroke(tile,2.5,P.Ink)
		tile.BackgroundColor3=tint:Lerp(P.White,0.88) local top=UI.new('Frame',{Size=UDim2.new(1,0,0.42,0),BackgroundColor3=tint,BorderSizePixel=0,ZIndex=9,Parent=tile})
		corner(top,16) UI.grad(top,tint:Lerp(P.White,0.15),tint:Lerp(P.Ink,0.15),90)
		local fix=UI.new('Frame',{Size=UDim2.new(1,0,0.5,0),Position=UDim2.new(0,0,1,0),BackgroundColor3=tint,BorderSizePixel=0,ZIndex=9,Parent=top})
		image(tile,iconAsset,{Dim=UDim2.fromOffset(40,40),Pos=UDim2.fromOffset(0,10),Anchor=Vector2.new(0.5,0),Z=13})
		label(tile,{Text='+'..p.amount,Size=24,Color=P.White,Pos=UDim2.fromOffset(0,10),Dim=UDim2.new(1,0,0,40),Z=14,Stroke=3})
		local row=UI.new('Frame',{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,1,-48),Size=UDim2.fromOffset(140,36),BackgroundColor3=P.Ink,BorderSizePixel=0,ZIndex=14,Parent=tile})
		corner(row,10) UI.grad(row,rgb(60,46,100),P.Ink,90)
		image(row,ROBUX_ICON,{Dim=UDim2.fromOffset(20,20),Pos=UDim2.fromOffset(10,8),Z=15})
		label(row,{Text=tostring(p.price),Size=17,Color=P.White,Pos=UDim2.fromOffset(38,0),Dim=UDim2.new(1,-44,1,0),X=Enum.TextXAlignment.Left,Z=15})
		UI.hover(tile,1,1.04)
		tile.MouseButton1Click:Connect(function() SoundManager:playSFX('Click',0.5) Shop.buyProduct(p.key) end)
	end
end
local CASH_PACKS={
	{amount='500',key='Cash500',price=DEV.Cash500.price,productId=DEV.Cash500.productId},
	{amount='2,000',key='Cash2000',price=DEV.Cash2000.price,productId=DEV.Cash2000.productId},
	{amount='5,000',key='Cash5000',price=DEV.Cash5000.price,productId=DEV.Cash5000.productId},
	{amount='15,000',key='Cash15000',price=DEV.Cash15000.price,productId=DEV.Cash15000.productId},
}
local ROLL_PACKS={
	{amount='25',key='Rolls25',price=DEV.Rolls25.price,productId=DEV.Rolls25.productId},
	{amount='100',key='Rolls100',price=DEV.Rolls100.price,productId=DEV.Rolls100.productId},
	{amount='250',key='Rolls250',price=DEV.Rolls250.price,productId=DEV.Rolls250.productId},
	{amount='600',key='Rolls600',price=DEV.Rolls600.price,productId=DEV.Rolls600.productId},
}
packSection('Cash Packs',3,CASH_PACKS,CASH_ICON,P.Green)
packSection('Roll Packs',5,ROLL_PACKS,ROLL_ICON,P.Orange)
local function refreshOwned()
	for _,entry in ipairs(passCards) do entry.overlay.Visible=ownedAttr(entry.def.id) end
end
for _,entry in ipairs(passCards) do
	player:GetAttributeChangedSignal('Pass_'..entry.def.id):Connect(refreshOwned)
end
refreshOwned()
local toast=UI.new('Frame',{Name='Toast',Size=UDim2.fromOffset(360,56),AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-24),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=60,Parent=main})
corner(toast,14) stroke(toast,2.5,P.Ink)
toast.Visible=false
local toastLabel=label(toast,{Text='',Size=18,Color=P.Ink,Dim=UDim2.fromScale(1,1),Z=61})
local token=0
local function showToast(text,col)
	token=token+1 local my=token
	toastLabel.Text=text toastLabel.TextColor3=col or P.Ink
	toast.Visible=true
	task.delay(2.2,function() if my==token then toast.Visible=false end end)
end
do
	Shop.CashPurchaseResult:Connect(function(status,id,nm)
		if status=='PurchaseSuccess' then showToast('Purchased '..tostring(nm or id)..'!',P.Green) refreshOwned()
		elseif status=='InsufficientFunds' then showToast('Not enough cash!',P.Red) end
	end)
end
local function updateCurrency()
	local ls=player:FindFirstChild('leaderstats')
	local v=ls and (ls:FindFirstChild('Coins') or ls:FindFirstChild('Cash'))
	if v then cashText.Text=string.format('%d',v.Value) end
	rollsText.Text=string.format('%d',player:GetAttribute('Rolls') or 0)
end
task.spawn(function()
	local ls=player:WaitForChild('leaderstats',10)
	local v=ls and (ls:FindFirstChild('Coins') or ls:FindFirstChild('Cash'))
	if v then v.Changed:Connect(updateCurrency) end
	player:GetAttributeChangedSignal('Rolls'):Connect(updateCurrency)
	updateCurrency()
end)
gui:GetPropertyChangedSignal('Enabled'):Connect(function() if gui.Enabled then updateCurrency() refreshOwned() scaleTarget(1) end end)
end
return M
````

## s0364-part-1

Path: `StarterGui/SpectateGUI/ButtonAnimator.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e31ff1be864c0b55585f6e05665e6eb1119deace2a62e363c8e89c9074d57128`.

````lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Vide = require(ReplicatedStorage:WaitForChild("Vide"))
local root = script.Parent
local animated = {}
local ownerConnections = {}
local stopped = false

local function cleanupButton(button)
	local entry = animated[button]
	animated[button] = nil
	if type(entry) ~= "table" then return end
	for _, connection in ipairs(entry.connections) do connection:Disconnect() end
	entry.destroy()
end

local function animate(obj)
	if stopped or animated[obj] then return end
	animated[obj] = true
	if not (obj:IsA("GuiButton") and obj.Visible) then return end
	if obj.Name == "Backdrop" or obj.Name:sub(1,2) == "__" then return end
	local us = obj:FindFirstChildOfClass("UIScale")
	if not us then
		us = Instance.new("UIScale")
		us.Scale = 1
		us.Parent = obj
	end
	local target = Vide.source(1)
	local sp
	local destroyRoot = Vide.root(function()
		sp = Vide.spring(function() return target() end, 0.35, 0.7)
		target(1)
		-- v74: write the scale only when the spring moves (was a Heartbeat per button, every frame, forever)
		Vide.effect(function()
			local v = sp()
			if us.Parent == obj then us.Scale = v end
		end)
	end)
	local entry = { destroy = destroyRoot, connections = {} }
	animated[obj] = entry
	table.insert(entry.connections, obj.MouseEnter:Connect(function() target(1.06) end))
	table.insert(entry.connections, obj.MouseLeave:Connect(function() target(1) end))
	table.insert(entry.connections, obj.MouseButton1Down:Connect(function() target(0.96) end))
	table.insert(entry.connections, obj.MouseButton1Up:Connect(function() target(1.06) end))
	table.insert(entry.connections, obj.Destroying:Connect(function() cleanupButton(obj) end))
end

local function scan()
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiButton") then animate(d) end
	end
end
scan()
ownerConnections[1] = root.DescendantAdded:Connect(function(d)
	if d:IsA("GuiButton") then animate(d) end
end)

local function cleanupAll()
	if stopped then return end
	stopped = true
	for button in pairs(animated) do cleanupButton(button) end
	for _, connection in ipairs(ownerConnections) do connection:Disconnect() end
	table.clear(ownerConnections)
end
ownerConnections[2] = root.DescendantRemoving:Connect(cleanupButton)
ownerConnections[3] = root.Destroying:Connect(cleanupAll)
ownerConnections[4] = script.Destroying:Connect(cleanupAll)
````

## s0365-part-1

Path: `StarterGui/SpectateGUI/SpectateController.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `fe7d56bfdcf4c795b34eb4136ee464612b42a39e987b535d0d2a259ede10118f`.

````lua
--!strict
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local screen = script.Parent
local main = screen:WaitForChild("Main", 5)
if not main then return end

local status = main:WaitForChild("Status", 5)
local targetLabel = main:WaitForChild("TargetName", 5)
local prevBtn = main:WaitForChild("PrevBtn", 5)
local nextBtn = main:WaitForChild("NextBtn", 5)
local exitBtn = main:WaitForChild("ExitBtn", 5)

local DUMMY_NAME_PATTERN = "^Dummy_"
local ARENA_MAX_Y = 300 -- Lobby is at Y=400, arena is at Y=143

local targets = {}
local spectatingIndex = 1
local currentTarget = nil
local spectating = false
local deathConnection = nil
local ancestryConnection = nil

-- Free camera control (right-click drag to look, WASD to move, Q/E up/down, scroll to zoom)
local camera = Workspace.CurrentCamera
local camYaw = 0
local camPitch = -0.35
local camDist = 20
local camFocus = Vector3.new(200, 140, 0) -- v300: the arena's centre until a fighter is found (was 0,0,0 = open sea)
local freeCamConnection = nil
local inputBeganConnection = nil
local inputChangedConnection = nil
local inputEndedConnection = nil
local focusReleasedConnection = nil
local textBoxFocusConnection = nil
local menuOpenedConnection = nil
local isDragging = false
local pressedKeys = {}
local camTouches = {} -- v295 (bug lab): fingers dragging the spectate view on a phone / tablet (it only read the mouse)
local pinchDist = nil -- v295 (bug lab): two-finger pinch zoom
local camMoveSpeed = 30

local function getTargetRoot(target)
	if not target or not target.character then return nil end
	return target.character:FindFirstChild("HumanoidRootPart")
		or target.character:FindFirstChild("Torso")
		or target.character:FindFirstChild("UpperTorso")
		or (target.character:IsA("Model") and target.character.PrimaryPart)
end

-- v(Nov 9 overnight): SMOOTH FOLLOW. The camera eases after the fighter you watch (tight, so a knockback still reads), glides over
-- to the next fighter when you switch (about half a second) instead of cutting, and the zoom eases too. Huge jumps still cut.
-- Reduced Motion: the old hard follow.
local smoothFocus: Vector3? = nil
local smoothDist = camDist
local glideKey: any = nil
local gliding = false
local function updateFreeCamera(dt)
	if not spectating then return end
	local cam = Workspace.CurrentCamera
	if not cam then return end
	dt = math.clamp(tonumber(dt) or 1 / 60, 0, 0.1)

	-- Stay locked onto the current spectate target.
	local root = currentTarget and getTargetRoot(currentTarget)
	if root then
		camFocus = root.Position + Vector3.new(0, 1.5, 0)
	elseif currentTarget and typeof(currentTarget.pos) == "Vector3" then
		-- v300: their body hasn't reached this device yet: look where the server says they are (the pillars are always loaded)
		camFocus = currentTarget.pos + Vector3.new(0, 1.5, 0)
	end

	local key = currentTarget and currentTarget.key
	if key ~= glideKey then glideKey = key gliding = smoothFocus ~= nil end
	local reduced = player:GetAttribute("ReducedMotion") == true
	if not smoothFocus or reduced or (camFocus - smoothFocus).Magnitude > 320 then
		smoothFocus = camFocus
		gliding = false
	else
		local rate = gliding and 5.5 or 16
		smoothFocus = smoothFocus:Lerp(camFocus, 1 - math.exp(-rate * dt))
		if gliding and (camFocus - smoothFocus).Magnitude < 1 then gliding = false end
	end
	if reduced then smoothDist = camDist else smoothDist = smoothDist + (camDist - smoothDist) * (1 - math.exp(-10 * dt)) end

	local yawCF = CFrame.Angles(0, camYaw, 0)
	local pitchCF = CFrame.Angles(camPitch, 0, 0)
	local offset = yawCF * pitchCF * Vector3.new(0, 0, smoothDist)
	cam.CameraType = Enum.CameraType.Custom
	cam.CFrame = CFrame.lookAt(smoothFocus + offset, smoothFocus)
end

local function cancelCameraInput()
 isDragging = false
 pressedKeys = {}
 camTouches = {}
 pinchDist = nil
end

local function stopFreeCamera()
	if freeCamConnection then
		freeCamConnection:Disconnect()
		freeCamConnection = nil
	end
	if inputBeganConnection then
		inputBeganConnection:Disconnect()
		inputBeganConnection = nil
	end
	if inputChangedConnection then
		inputChangedConnection:Disconnect()
		inputChangedConnection = nil
	end
	if inputEndedConnection then
		inputEndedConnection:Disconnect()
		inputEndedConnection = nil
	end
 if focusReleasedConnection then focusReleasedConnection:Disconnect() focusReleasedConnection = nil end
 if textBoxFocusConnection then textBoxFocusConnection:Disconnect() textBoxFocusConnection = nil end
 if menuOpenedConnection then menuOpenedConnection:Disconnect() menuOpenedConnection = nil end
 cancelCameraInput()
	smoothFocus = nil -- v(Nov 9): the next open starts on the fighter, no glide from the old spot
end

local function startFreeCamera()
	if freeCamConnection then return end

	local root = currentTarget and getTargetRoot(currentTarget)
	if root then
		camFocus = root.Position + Vector3.new(0, 1.5, 0)
	elseif currentTarget and typeof(currentTarget.pos) == "Vector3" then
		camFocus = currentTarget.pos + Vector3.new(0, 1.5, 0) -- v300
	end

	camera = Workspace.CurrentCamera
	if not camera then return end

	camera.CameraType = Enum.CameraType.Custom
	freeCamConnection = RunService.RenderStepped:Connect(updateFreeCamera)

	inputBeganConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then return end
		if input.UserInputType == Enum.UserInputType.Touch then
			-- v295 (bug lab): a finger on the world (not on a button / the thumbstick) turns the spectate camera
			if not gameProcessed then camTouches[input] = true pinchDist = nil end
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			isDragging = true
		elseif input.KeyCode == Enum.KeyCode.Left then
			camYaw = camYaw + math.rad(10)
		elseif input.KeyCode == Enum.KeyCode.Right then
			camYaw = camYaw - math.rad(10)
		elseif input.KeyCode == Enum.KeyCode.Up then
			camPitch = math.clamp(camPitch + math.rad(10), -1.35, 1.35)
		elseif input.KeyCode == Enum.KeyCode.Down then
			camPitch = math.clamp(camPitch - math.rad(10), -1.35, 1.35)
		end
	end)

	inputChangedConnection = UserInputService.InputChanged:Connect(function(input, gameProcessed)
        if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then cancelCameraInput() return end
		if input.UserInputType == Enum.UserInputType.Touch and camTouches[input] then
			-- v295 (bug lab): one finger drags the view round the player you watch, two fingers pinch to zoom (phones had no way to
			-- move it: this camera is re-placed every frame from camYaw/camPitch/camDist, which only the mouse and arrow keys changed)
			local fingers = {}
			for t in pairs(camTouches) do table.insert(fingers, t) end
			if #fingers == 1 then
				camYaw = camYaw - math.rad(input.Delta.X) * 0.4
				camPitch = math.clamp(camPitch - math.rad(input.Delta.Y) * 0.4, -1.35, 1.35)
			elseif #fingers == 2 then
				local d = (fingers[1].Position - fingers[2].Position).Magnitude
				if pinchDist and d > 1 then camDist = math.clamp(camDist * pinchDist / d, 4, 120) end
				pinchDist = d
			end
		elseif input.UserInputType == Enum.UserInputType.MouseMovement and isDragging then
			camYaw = camYaw - math.rad(input.Delta.X) * 0.4
			camPitch = math.clamp(camPitch - math.rad(input.Delta.Y) * 0.4, -1.35, 1.35)
		elseif input.UserInputType == Enum.UserInputType.MouseWheel and not gameProcessed then
			-- v407 (bug: the wheel did nothing): Roblox sends the mouse wheel as InputChanged, never InputBegan (it was read there)
			camDist = math.clamp(camDist - input.Position.Z * 4, 4, 120)
		end
	end)

 -- A release outside the app may never arrive. A later mouse move must not continue that hold.
 focusReleasedConnection = UserInputService.WindowFocusReleased:Connect(cancelCameraInput)
 textBoxFocusConnection = UserInputService.TextBoxFocused:Connect(cancelCameraInput)
 menuOpenedConnection = GuiService.MenuOpened:Connect(cancelCameraInput)
	inputEndedConnection = UserInputService.InputEnded:Connect(function(input, gameProcessed)
		if input.UserInputType == Enum.UserInputType.Touch then camTouches[input] = nil pinchDist = nil end -- v295 (bug lab)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			isDragging = false
		end
	end)
end

local function getRootPart(model: Instance?)
	if not model then return nil end
	return model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or (model:IsA("Model") and model.PrimaryPart)
end

local function isAliveModel(model)
	if not model or not model.Parent then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	local root = getRootPart(model)
	if not root or not root:IsA("BasePart") then return false end
	-- Must be in the arena area (below lobby)
	if root.Position.Y > ARENA_MAX_Y or root.Position.Y < -10 then return false end
	return true
end

local function getDummyCandidates()
	local candidates = Workspace:GetChildren()
	local dummyFolder = Workspace:FindFirstChild("Dummies")
	if dummyFolder then
		local children = dummyFolder:GetChildren()
		if #children > 0 then candidates = children end
	end
	local botsFolder = Workspace:FindFirstChild("Bots")
	if botsFolder then
		local children = botsFolder:GetChildren()
		for _, child in ipairs(children) do
			table.insert(candidates, child)
		end
	end
	return candidates
end

-- v296 (Tab): phones stream the map (Workspace.StreamingEnabled, MinRadius 64, Opportunistic stream-out). Spectating from the
-- lobby (~340 studs above the arena) the arena, its pillars and the fighters could be streamed out on a phone, so the panel said
-- "NO PLAYERS IN ARENA" while a round was on, or the camera showed an empty sea. Ask the server to stream the arena to us when the
-- panel opens / finds nobody, and keep the watched fighter's surroundings streamed in. Throttled, never blocks, all pcall'd.
local ARENA_CENTER = Vector3.new(200, 130, 0) -- Workspace.Arena.MiddlePillar (the arena's centre; pillars sit ~170 studs around it)
local STREAM_GAP = 2 -- s between stream requests
local streamBusy, lastStreamAt = false, -1e9
local function streamAround(pos: Vector3, after: (() -> ())?)
	if not Workspace.StreamingEnabled or typeof(pos) ~= "Vector3" then return false end
	if streamBusy or os.clock() - lastStreamAt < STREAM_GAP then return false end
	streamBusy, lastStreamAt = true, os.clock()
	task.spawn(function()
		pcall(function() player:RequestStreamAroundAsync(pos, 3) end)
		streamBusy = false
		if after then pcall(after) end
	end)
	return true
end

-- v299 (real client: Spectate from the lobby showed one frame of the fighter, then only empty sea). Streaming keeps the map
-- around YOUR body (in the lobby), and Opportunistic stream-out dropped the arena again right after each short
-- RequestStreamAroundAsync. Now the server streams around the fighter you watch (ServerScriptService.SpectateFocus sets
-- player.ReplicationFocus to their HumanoidRootPart) until you stop watching; nil = back to your own body.
local RS299 = game:GetService("ReplicatedStorage")
local focusEv: RemoteEvent? = nil
local focusSent: any = nil
local focusSentOnce = false
local focusGeneration = 0
local function sendFocus(model: any) -- a body, fighter key, or nil to stop
	if focusSentOnce and focusSent == model then return end
	if not focusEv then
		local e = RS299:FindFirstChild("SpectateFocusEvent")
		if e and e:IsA("RemoteEvent") then focusEv = e end
	end
	if not focusEv then return end
	focusSent, focusSentOnce = model, true
	focusGeneration += 1
	local generation = focusGeneration
	pcall(function() (focusEv :: RemoteEvent):FireServer(model) end)
	-- A rapid switch can reach the server inside its unchanged rate limit. The cache records
	-- our desired target, not an acknowledgement. Retry only this selection, twice at most.
	-- Stop, a newer selection, a closed panel or removal cancels these pending retries.
	if model ~= nil then
		for _, delaySeconds in ipairs({ 0.2, 0.6 }) do
			task.delay(delaySeconds, function()
				if generation ~= focusGeneration or not spectating or not screen.Enabled or not script.Parent then return end
				pcall(function() (focusEv :: RemoteEvent):FireServer(model) end)
			end)
		end
	end
end

local function localAliveTargets()
	local list = {}

	-- Real players currently fighting in the arena
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			local char = plr.Character
			if isAliveModel(char) then
				table.insert(list, {
					name = plr.DisplayName or plr.Name,
					character = char,
					isPlayer = true,
					player = plr,
					key = "P" .. plr.UserId, -- v300
				})
			end
		end
	end

	-- Dummy NPCs and smart bots in Arena
	local myChar = player.Character
	for _, model in ipairs(getDummyCandidates()) do
		if model:IsA("Model")
			and model ~= myChar
			and (model:GetAttribute("IsBot") or model.Name:match(DUMMY_NAME_PATTERN) or model.Name:lower():find("dummy"))
			and isAliveModel(model)
			and not Players:GetPlayerFromCharacter(model) then
			local cleanName
			if model:GetAttribute("IsBot") then
				cleanName = model:GetAttribute("BotDisplayName") or model:GetAttribute("BotName") or model.Name -- v63: shown like a player's display name
			else
				cleanName = model.Name:gsub("^Dummy_", "Dummy ")
			end
			table.insert(list, {
				name = cleanName,
				character = model,
				isPlayer = false,
				player = nil,
				key = "B" .. model.Name, -- v300
			})
		end
	end

	table.sort(list, function(a, b) return tostring(a.name) < tostring(b.name) end)
	return list
end

-- v300 (real-client retest of v299: still empty sea, the arrows stuck on "1/11"). The list the arrows walk now comes from the
-- SERVER (ServerScriptService.SpectateFocus publishes ReplicatedStorage.SpectateFocusEvent's "Alive" attribute: key, name,
-- position per living fighter), so it is the same on every device, whether or not a body has reached this one yet. A target
-- whose body isn't here yet still counts: the camera looks at where the server says they are, the server streams around them
-- (we send the KEY, not the body: a body this device doesn't have can't be sent), and every second we look for the body again.
-- No list from the server (older server) -> the old local scan.
local function resolveKey(key: string?)
	if type(key) ~= "string" or #key < 2 then return nil end
	local kind, rest = string.sub(key, 1, 1), string.sub(key, 2)
	if kind == "P" then
		local uid = tonumber(rest)
		local plr = uid and Players:GetPlayerByUserId(uid)
		return plr and plr.Character or nil, plr
	elseif kind == "B" then
		local bots = Workspace:FindFirstChild("Bots")
		local m = bots and bots:FindFirstChild(rest)
		if not m then
			local dummies = Workspace:FindFirstChild("Dummies")
			m = dummies and dummies:FindFirstChild(rest)
		end
		return m, nil
	end
	return nil
end

local function serverAliveTargets()
	local ev = RS299:FindFirstChild("SpectateFocusEvent")
	local raw = ev and ev:GetAttribute("Alive")
	if type(raw) ~= "string" then return nil end
	local list = {}
	local me = "P" .. tostring(player.UserId)
	for _, line in ipairs(string.split(raw, "\n")) do
		local f = string.split(line, "\t")
		local key, name, pos = f[1], f[2], f[3]
		if key and key ~= "" and key ~= me then
			local v: Vector3? = nil
			if pos then
				local xyz = string.split(pos, ",")
				local x, y, z = tonumber(xyz[1]), tonumber(xyz[2]), tonumber(xyz[3])
				if x and y and z then v = Vector3.new(x, y, z) end
			end
			local model, plr = resolveKey(key)
			if model and model == player.Character then model = nil end
			local dead = false
			if model then
				local hum = model:FindFirstChildOfClass("Humanoid")
				dead = hum ~= nil and hum.Health <= 0 -- already dead here, the server's list is up to 0.5 s behind
			end
			if not dead then table.insert(list, {
				name = (name and name ~= "") and name or key,
				character = model,
				isPlayer = string.sub(key, 1, 1) == "P",
				player = plr,
				key = key,
				pos = v,
				server = true,
			}) end
		end
	end
	return list
end

local function getAliveTargets()
	local ok, list = pcall(serverAliveTargets)
	if ok and list then return list end
	return localAliveTargets()
end

-- a target is ready to watch when its body is here and alive (else: still loading)
local function targetReady(t)
	return t ~= nil and t.character ~= nil and isAliveModel(t.character)
end
local function refreshTargetBody(t)
	if not t or not t.key then return end
	if t.character and t.character.Parent then return end
	local m = resolveKey(t.key)
	if m and m ~= player.Character then t.character = m end
end

-- v302 (real client, v301 retest: once the panel read "SPECTATING (1/4)" with no name under it): a target whose name is
-- missing or blank shows the player's display name, else the body's own name, else "Fighter <n>".
local function v302Name(t): string
	local nm = t and t.name
	if type(nm) == "string" and string.match(nm, "%S") then return nm end
	local plr = t and t.player
	if plr and type(plr.DisplayName) == "string" and string.match(plr.DisplayName, "%S") then return plr.DisplayName end
	local ch = t and t.character
	if ch then
		local bn = ch:GetAttribute("BotDisplayName") or ch:GetAttribute("BotName") or ch.Name
		if type(bn) == "string" and string.match(bn, "%S") then return bn end
	end
	return "Fighter " .. tostring(spectatingIndex)
end

local function updateTargetLabel()
	main:SetAttribute("TargetKey", currentTarget and currentTarget.key or nil) -- v(Nov 9): SpectateSkinV2 shows their blessing
	if currentTarget and currentTarget.character and isAliveModel(currentTarget.character) then
		targetLabel.Text = v302Name(currentTarget)
		status.Text = "SPECTATING (" .. spectatingIndex .. "/" .. #targets .. ")"
	elseif currentTarget and currentTarget.server then
		-- v300: on the server's list, body still on its way to this device
		targetLabel.Text = v302Name(currentTarget)
		status.Text = "LOADING (" .. spectatingIndex .. "/" .. #targets .. ")"
	else
		targetLabel.Text = "No Active Fighters"
		status.Text = "LOOKING FOR MATCH..."
	end
end

local function resetCamera()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local subject: Instance? = nil
	if player.Character then
		subject = player.Character:FindFirstChildOfClass("Humanoid") or player.Character
	else
		subject = player
	end
	camera.CameraSubject = subject
	camera.CameraType = Enum.CameraType.Custom
end

-- v300: the camera's subject is the watched fighter while their body is here (Roblox's camera follows them too, so the view
-- can never be left on an empty spot); resetCamera puts your own body back.
local function subjectTarget(t)
	local cam = Workspace.CurrentCamera
	if not cam or not t or not t.character then return end
	local hum = t.character:FindFirstChildOfClass("Humanoid")
	if hum and cam.CameraSubject ~= hum then pcall(function() cam.CameraSubject = hum end) end
end

local targetGeneration = 0
local function unwatchTarget()
	targetGeneration += 1
	if deathConnection then
		deathConnection:Disconnect()
		deathConnection = nil
	end
	if ancestryConnection then
		ancestryConnection:Disconnect()
		ancestryConnection = nil
	end
end

local setTargetByIndex

local function stopSpectating()
	main:SetAttribute("FollowAction", false)
	spectating = false
	sendFocus(nil) -- v299
	stopFreeCamera()
	unwatchTarget()
	currentTarget = nil
	targets = {}
	spectatingIndex = 1
	status.Text = "SPECTATE"
	main:SetAttribute("TargetKey", nil)
	targetLabel.Text = "—"
	resetCamera()
end

local function focusTarget()
	if not spectating then return end
	refreshTargetBody(currentTarget) -- v300
	if currentTarget and currentTarget.server and not targetReady(currentTarget) then
		-- v300: listed by the server, body not here yet: aim at their spot, ask for it, look again every second
		startFreeCamera()
		updateTargetLabel()
		if currentTarget.pos then streamAround(currentTarget.pos) end
		return
	end
	if not (currentTarget and currentTarget.character and isAliveModel(currentTarget.character)) then
		targets = getAliveTargets()
		if #targets == 0 then
			stopSpectating()
			status.Text = "NO PLAYERS IN ARENA"
			targetLabel.Text = "Waiting for round..."
			return
		end
		setTargetByIndex(spectatingIndex)
		return
	end

	startFreeCamera()
	subjectTarget(currentTarget) -- v300
	updateTargetLabel()
end

local function watchTarget(target)
	unwatchTarget()
	if not target or not target.character then return end
	local hum = target.character:FindFirstChildOfClass("Humanoid")
	if hum then
		deathConnection = hum.Died:Connect(function()
			unwatchTarget()
			local myGeneration = targetGeneration
			status.Text = "TARGET ELIMINATED — SWITCHING..."
			task.wait(0.7)
			-- v271: the panel may have been closed during the wait; don't re-target (re-hook a target, reset the camera) then.
			if not spectating or not screen.Enabled or myGeneration ~= targetGeneration then return end
			targets = getAliveTargets()
			if #targets == 0 then
				stopSpectating()
				status.Text = "NO PLAYERS IN ARENA"
				targetLabel.Text = "Waiting for round..."
			else
				spectatingIndex = math.clamp(spectatingIndex, 1, #targets)
				setTargetByIndex(spectatingIndex)
			end
		end)
	end
	ancestryConnection = target.character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			unwatchTarget()
			local myGeneration = targetGeneration
			task.wait(0.2)
			-- v271: the panel may have been closed during the wait; don't re-target (re-hook a target, reset the camera) then.
			if not spectating or not screen.Enabled or myGeneration ~= targetGeneration then return end
			targets = getAliveTargets()
			if #targets == 0 then
				stopSpectating()
				status.Text = "NO PLAYERS IN ARENA"
				targetLabel.Text = "Waiting for round..."
			else
				setTargetByIndex(spectatingIndex)
			end
		end
	end)
end

setTargetByIndex = function(idx)
	if #targets == 0 then
		stopSpectating()
		return
	end
	if idx < 1 then idx = #targets end
	if idx > #targets then idx = 1 end
	spectatingIndex = idx
	currentTarget = targets[spectatingIndex]
	focusTarget()
	watchTarget(currentTarget)
	-- v299: stream around the watched fighter (focusTarget may have stopped spectating: then it already sent nil)
	-- v300: the body when it's here, else its key (a body this device doesn't have can't be sent)
	if spectating and currentTarget then
		if targetReady(currentTarget) then sendFocus(currentTarget.character)
		elseif currentTarget.key then sendFocus(currentTarget.key) end
	end
end

local function refreshAndStart()
	targets = getAliveTargets()
	if #targets == 0 then
		spectating = true
		status.Text = "NO PLAYERS IN ARENA"
		targetLabel.Text = "Waiting for round..."
		resetCamera()
		-- v296: on a streaming phone the arena may just not be loaded here yet: load it, then look again
		local asked = streamAround(ARENA_CENTER, function()
			if not spectating or not screen.Enabled then return end
			if currentTarget and currentTarget.character and isAliveModel(currentTarget.character) then return end
			local list = getAliveTargets()
			if #list > 0 then
				targets = list
				setTargetByIndex(1)
			else
				status.Text = "NO PLAYERS IN ARENA"
			end
		end)
		if asked and streamBusy then status.Text = "LOADING ARENA..." end
		return
	end

	spectating = true
	setTargetByIndex(1)
end

-- Nov12: optional nearby-encounter selector. No camera owner or new server data.
local lastDirectorSwitch = -math.huge
local function chooseAction(entries, currentKey)
 local best, bestScore, currentScore = nil, math.huge, math.huge
 for i, a in ipairs(entries) do
  if a.ready and a.pos then
   local nearest = math.huge
   for j, b in ipairs(entries) do
    if i ~= j and b.ready and b.pos then nearest = math.min(nearest, (a.pos - b.pos).Magnitude) end
   end
   if a.key == currentKey then currentScore = nearest end
   if nearest < bestScore then best, bestScore = i, nearest end
  end
 end
 -- No isolated targets or repeated switches between the same two fighters.
 if not best or bestScore > 100 or currentScore <= bestScore + 16 then return nil end
 return best
end
local function directAction()
 if main:GetAttribute("FollowAction") ~= true or not screen.Enabled or not main.Visible or not spectating or player:GetAttribute("InRound") == true then return end
 local gap = player:GetAttribute("ReducedMotion") == true and 12 or 8
 if os.clock() - lastDirectorSwitch < gap then return end
 local list, entries = getAliveTargets(), {}
 for i, t in ipairs(list) do
  local root = getTargetRoot(t)
  entries[i] = {key=t.key, ready=targetReady(t), pos=root and root.Position or nil}
 end
 local index = chooseAction(entries, currentTarget and currentTarget.key)
 if index then targets = list lastDirectorSwitch = os.clock() setTargetByIndex(index) end
end

-- v412 (Tab, Oct 22 2026 — the owner 5:16 PM "ok fix it", sweep bug 1): the spectate camera keeps Roblox's own camera running
-- underneath (CameraType Custom, lines 69/109), and that camera ALSO read the mouse wheel. So scrolling to zoom the spectate view
-- zoomed your own camera too, and the next round you started in first person. While the panel is open your own zoom is now held
-- where it was (CameraMin/MaxZoomDistance pinned to it), and the exact old limits come back when it closes. The spectate zoom
-- itself (camDist above) is untouched.
local DEFAULT_ZOOM = 12.5 -- Roblox's starting zoom; used only if your zoom can't be read when the panel opens (e.g. a kill cam owns the camera)
local zoomLock = nil -- { min, max, at } while the panel is open
local function near(a, b) return math.abs(a - b) < 1e-3 end -- these properties are 32-bit floats in Roblox (see v410)
local function readZoom(): number?
	local cam = Workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Custom then return nil end
	local d = (cam.CFrame.Position - cam.Focus.Position).Magnitude
	if d ~= d or d > 1000 then return nil end
	return d
end
local function lockZoom()
	if zoomLock then return end
	local mn, mx = player.CameraMinZoomDistance, player.CameraMaxZoomDistance
	local at = math.clamp(readZoom() or DEFAULT_ZOOM, mn, mx)
	zoomLock = { min = mn, max = mx, at = at }
	pcall(function()
		player.CameraMaxZoomDistance = at -- max first (at >= min), then min (at <= the new max)
		player.CameraMinZoomDistance = at
	end)
end
local function unlockZoom()
	local z = zoomLock
	if not z then return end
	zoomLock = nil
	pcall(function()
		-- put back the exact old limits, unless something else changed them while the panel was open
		if near(player.CameraMaxZoomDistance, z.at) then player.CameraMaxZoomDistance = z.max end
		if near(player.CameraMinZoomDistance, z.at) then player.CameraMinZoomDistance = z.min end
	end)
end

screen:GetPropertyChangedSignal("Enabled"):Connect(function()
	-- v277: you are a fighter in this round (placed on a pillar): spectating someone else is never right, it shuts.
	if screen.Enabled and player:GetAttribute("InRound") == true then screen.Enabled = false return end
	if screen.Enabled then
		lockZoom() -- v412: before the camera leaves your body
		refreshAndStart()
	else
		stopSpectating()
		unlockZoom() -- v412: after the camera is back on your body
	end
end)

-- v300: the arrows walk the (server's) alive list from the fighter you are watching now, loaded or not
local function stepTarget(d)
	main:SetAttribute("FollowAction", false)
	if not screen.Enabled then return end
	if player:GetAttribute("InRound") == true then return end
	local curKey = currentTarget and currentTarget.key
	targets = getAliveTargets()
	if #targets == 0 then
		stopSpectating()
		status.Text = "NO PLAYERS IN ARENA"
		targetLabel.Text = "Waiting for round..."
		return
	end
	local idx = spectatingIndex
	if curKey then
		for i, t in ipairs(targets) do if t.key == curKey then idx = i break end end
	end
	spectating = true
	setTargetByIndex(idx + d)
end

prevBtn.MouseButton1Click:Connect(function() stepTarget(-1) end)

nextBtn.MouseButton1Click:Connect(function() stepTarget(1) end)

exitBtn.MouseButton1Click:Connect(function()
	screen.Enabled = false
end)

-- Reset spectate if local player is teleported/respawned for a new round
player.CharacterAdded:Connect(function()
	if not player:GetAttribute("AFKMode") and screen.Enabled then
		screen.Enabled = false
	end
end)

-- v277 (Tab): a player watching Spectate in the lobby who gets picked for the next round is put on a pillar WITHOUT a new
-- character (only kit morphs respawn), so the CharacterAdded close above never ran. The camera stayed locked on the
-- other fighter through the 3-2-1 countdown and the first second after GO! (until RoundStart closed the lobby panels),
-- and the open panel's 1 s look-again loop even locked onto the new round's fighters. Close it the moment you're InRound.
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") == true and screen.Enabled then
		screen.Enabled = false
	end
end)

-- AFK no longer auto-opens spectate. The player can open it manually.

-- Removed auto-open on RoundStart for AFK players.

-- v80 (Tab): when the last fighter went out, spectate said "Waiting for round..." and stayed on it: nothing picked the next
-- round's fighters up until you pressed a side arrow. While the panel is open with nobody to watch, look again every second.
-- v300: every second, keep the target honest: follow the server's list (their spot, the body arriving, them dying), never jump
-- back to fighter 1 just because a body is still loading (v299 did: the old "nobody to watch" check below reset the arrows).
local function tick1()
	if not screen.Enabled then return end
	if spectating and currentTarget and currentTarget.server then
		local list = getAliveTargets()
		local found = nil
		for i, t in ipairs(list) do
			if t.key == currentTarget.key then found = i break end
		end
		if found then
			local fresh = list[found]
			targets = list
			spectatingIndex = found
			currentTarget.pos = fresh.pos or currentTarget.pos
			currentTarget.name = fresh.name or currentTarget.name
			local wasReady = targetReady(currentTarget)
			if not wasReady then
				refreshTargetBody(currentTarget)
				if fresh.character then currentTarget.character = fresh.character end
			end
			if targetReady(currentTarget) then
				if not wasReady or not deathConnection then
					watchTarget(currentTarget)
					sendFocus(currentTarget.character)
				end
				startFreeCamera()
				subjectTarget(currentTarget)
				local root = getTargetRoot(currentTarget)
				if root then streamAround(root.Position) end
			elseif currentTarget.pos then
				streamAround(currentTarget.pos)
			end
			updateTargetLabel()
		elseif #list > 0 then
			targets = list
			setTargetByIndex(math.clamp(spectatingIndex, 1, #list))
		else
			stopSpectating()
			spectating = true -- keep looking (same as the panel opening with nobody in the arena)
			status.Text = "NO PLAYERS IN ARENA"
			targetLabel.Text = "Waiting for round..."
			streamAround(ARENA_CENTER)
		end
		return
	end
	if not (currentTarget and currentTarget.character and isAliveModel(currentTarget.character)) then
		local list = getAliveTargets()
		if #list > 0 then
			targets = list
			spectating = true
			setTargetByIndex(1)
		else
			streamAround(ARENA_CENTER) -- v296: nobody found: keep asking for the arena (a round may start any moment)
		end
	elseif spectating then
		-- v296: keep the watched fighter and the pillars around them streamed in (the camera is far from your own body)
		local root = currentTarget and getTargetRoot(currentTarget)
		if root then streamAround(root.Position) end
	end
end

task.spawn(function()
	while true do
		task.wait(1)
		local ok, err = pcall(function() tick1() directAction() end)
		if not ok then warn("[Spectate] " .. tostring(err)) end
	end
end)

-- v(Nov 9 overnight): Q / E (gamepad L1 / R1) flip targets too; SpectateSkinV2 asks through Main's "V2Step" attribute.
main:GetAttributeChangedSignal("V2Step"):Connect(function()
	local d = main:GetAttribute("V2Step")
	if d == 1 or d == -1 then
		main:SetAttribute("V2Step", 0)
		stepTarget(d)
	end
end)

-- Above the spectate card. Match its visual hierarchy without changing the follow mode or controls.
main:SetAttribute("FollowAction", false)
local actionButton = Instance.new("TextButton")
actionButton.Name = "FollowActionButton"
actionButton.AnchorPoint = Vector2.new(0.5, 1)
actionButton.Position = UDim2.new(0.5, 0, 0, -28)
actionButton.Size = UDim2.fromOffset(250, 44)
actionButton.Visible = false
actionButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
actionButton.TextColor3 = Color3.fromRGB(30, 42, 74)
actionButton.Font = Enum.Font.FredokaOne
actionButton.TextSize = 17
actionButton.ZIndex = 12
actionButton.Parent = screen
local actionCorner = Instance.new("UICorner") actionCorner.CornerRadius = UDim.new(0, 16) actionCorner.Parent = actionButton
local actionStroke = Instance.new("UIStroke") actionStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border actionStroke.Color = Color3.fromRGB(21, 19, 31) actionStroke.Thickness = 4 actionStroke.Parent = actionButton
-- Batch 163 (v1391): navy drop shadow, same as the batch-51 bar (V2Shadow #0E1722, 0.82, +6px); positioned with the button every Heartbeat.
local actionShadow = Instance.new("Frame")
actionShadow.Name = "FollowActionShadow"
actionShadow.AnchorPoint = Vector2.new(0.5, 1)
actionShadow.Position = UDim2.new(0.5, 0, 0, -28)
actionShadow.Size = UDim2.fromOffset(250, 44)
actionShadow.Visible = false
actionShadow.BackgroundColor3 = Color3.fromRGB(14, 23, 34)
actionShadow.BackgroundTransparency = 0.82
actionShadow.BorderSizePixel = 0
actionShadow.ZIndex = 11
actionShadow.Parent = screen
local actionShadowCorner = Instance.new("UICorner") actionShadowCorner.CornerRadius = UDim.new(0, 16) actionShadowCorner.Parent = actionShadow
local function showActionMode()
 local on = main:GetAttribute("FollowAction") == true
 actionButton.Text = on and "Follow action: ON" or "Follow action: OFF"
 actionButton.BackgroundColor3 = on and Color3.fromRGB(245, 183, 59) or Color3.fromRGB(255, 255, 255)
 actionButton.TextColor3 = Color3.fromRGB(30, 42, 74)
end
local function toggleAction()
 if not screen.Enabled or not main.Visible or player:GetAttribute("InRound") == true then return end
 main:SetAttribute("FollowAction", main:GetAttribute("FollowAction") ~= true)
 lastDirectorSwitch = -math.huge
 directAction()
end
actionButton.Activated:Connect(toggleAction)
UserInputService.InputBegan:Connect(function(input, processed)
 if processed or UserInputService:GetFocusedTextBox() then return end
 if input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonY then toggleAction() end
end)
main:GetAttributeChangedSignal("FollowAction"):Connect(showActionMode)
showActionMode()
RunService.Heartbeat:Connect(function()
 actionButton.Visible = screen.Enabled and main.Visible and player:GetAttribute("InRound") ~= true
 local hint = UserInputService.TouchEnabled and "" or (UserInputService.GamepadEnabled and " [Y]" or " [F]")
 actionButton.Text = (main:GetAttribute("FollowAction") == true and "Follow action: ON" or "Follow action: OFF") .. hint
 local ratio = main.AbsoluteSize.X / 470
 actionButton.Position = UDim2.fromOffset(main.AbsolutePosition.X - screen.AbsolutePosition.X + main.AbsoluteSize.X / 2, main.AbsolutePosition.Y - screen.AbsolutePosition.Y - 17 * ratio - 10)
 actionShadow.Visible = actionButton.Visible
 actionShadow.Position = actionButton.Position + UDim2.fromOffset(0, 6)
end)

-- Batch 29 (3e, Anime Vanguards spectate): "Watch the leader" — jump the camera to the fighter
-- with the most KOs this round. The server publishes the leader as the "Leader" attribute on
-- SpectateFocusEvent ("<key>\t<KOs>"); the button hides when nobody has a KO yet or you already
-- watch the leader, and tapping it turns Follow Action off (same as the arrows) so the director
-- does not yank the camera away again. Plain ASCII text only: FredokaOne may not carry the star glyph.
local function leaderInfo()
	local ev2 = RS299:FindFirstChild("SpectateFocusEvent")
	local raw = ev2 and ev2:GetAttribute("Leader")
	if type(raw) ~= "string" then return nil end
	local f = string.split(raw, "\t")
	local k = f[1]
	if type(k) ~= "string" or #k < 2 then return nil end
	return k, tonumber(f[2]) or 0
end
local function leaderName(key)
	for _, t in ipairs(targets) do
		if t.key == key then return t.name end
	end
	return nil
end
local leaderButton = Instance.new("TextButton")
leaderButton.Name = "WatchLeaderButton"
leaderButton.AnchorPoint = Vector2.new(0.5, 1)
leaderButton.Position = UDim2.new(0.5, 0, 0, -28)
leaderButton.Size = UDim2.fromOffset(250, 44)
leaderButton.Visible = false
leaderButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
leaderButton.TextColor3 = Color3.fromRGB(30, 42, 74)
leaderButton.Font = Enum.Font.FredokaOne
leaderButton.TextSize = 17
leaderButton.ZIndex = 12
leaderButton.Parent = screen
local leaderCorner = Instance.new("UICorner") leaderCorner.CornerRadius = UDim.new(0, 16) leaderCorner.Parent = leaderButton
local leaderStroke = Instance.new("UIStroke") leaderStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border leaderStroke.Color = Color3.fromRGB(21, 19, 31) leaderStroke.Thickness = 4 leaderStroke.Parent = leaderButton
-- Batch 163 (v1391): navy drop shadow, same as the batch-51 bar; positioned with the button every Heartbeat.
local leaderShadow = Instance.new("Frame")
leaderShadow.Name = "WatchLeaderShadow"
leaderShadow.AnchorPoint = Vector2.new(0.5, 1)
leaderShadow.Position = UDim2.new(0.5, 0, 0, -28)
leaderShadow.Size = UDim2.fromOffset(250, 44)
leaderShadow.Visible = false
leaderShadow.BackgroundColor3 = Color3.fromRGB(14, 23, 34)
leaderShadow.BackgroundTransparency = 0.82
leaderShadow.BorderSizePixel = 0
leaderShadow.ZIndex = 11
leaderShadow.Parent = screen
local leaderShadowCorner = Instance.new("UICorner") leaderShadowCorner.CornerRadius = UDim.new(0, 16) leaderShadowCorner.Parent = leaderShadow
local function watchLeader()
	if not screen.Enabled or not main.Visible or player:GetAttribute("InRound") == true then return end
	local key = leaderInfo()
	if not key then return end
	main:SetAttribute("FollowAction", false)
	targets = getAliveTargets()
	for i, t in ipairs(targets) do
		if t.key == key then setTargetByIndex(i) return end
	end
	-- Stale: the leader left the alive list between the publish and the tap; nothing to watch.
end
leaderButton.Activated:Connect(watchLeader)
RunService.Heartbeat:Connect(function()
	local key, kos = leaderInfo()
	local watchingLeader = currentTarget ~= nil and key ~= nil and currentTarget.key == key
	leaderButton.Visible = screen.Enabled and main.Visible and player:GetAttribute("InRound") ~= true and key ~= nil and not watchingLeader
	if key then
		local nm = leaderName(key)
		if nm and kos and kos > 0 then
			leaderButton.Text = "LEADER: " .. tostring(nm) .. " (" .. tostring(kos) .. (kos == 1 and " KO)" or " KOs)")
		else
			leaderButton.Text = "Watch the leader"
		end
	end
	local ratio = main.AbsoluteSize.X / 470
	leaderButton.Position = UDim2.fromOffset(main.AbsolutePosition.X - screen.AbsolutePosition.X + main.AbsoluteSize.X / 2, main.AbsolutePosition.Y - screen.AbsolutePosition.Y - 17 * ratio - 10 - 54)
	leaderShadow.Visible = leaderButton.Visible
	leaderShadow.Position = leaderButton.Position + UDim2.fromOffset(0, 6)
end)
````

## s0366-part-1

Path: `StarterGui/SpectateGUI/SpectateSkin.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `cd9943db1dea125c58f2ce25a2fce590cbf9a4cfa8b60d30ea6ccc9ecabeb117`.

````lua
-- SpectateSkin (Tab, Oct 10 2026, SOP Test v27): the spectate bar in the shop's look. LOOK-ONLY.
-- SpectateController is untouched and still owns every behaviour: it finds Main / Status / TargetName / PrevBtn / NextBtn /
-- ExitBtn by name and sets their text; this script only restyles those same objects once (no per-frame work, no new inputs).
-- New look: a white pattern bar with a thick ink outline and a drop, a purple "SPECTATING" title pill on its top edge,
-- the target's name in big navy Fredoka, glossy blue round arrows, and the red-pink X of every other panel.
-- ROLLBACK: SpectateGUI.SpectateSkin.Disabled = true (the next respawn/rejoin shows the old bar; Main is static in StarterGui).
local RS = game:GetService("ReplicatedStorage")
local screen = script.Parent
local main = screen:WaitForChild("Main", 5)
if not main then return end
local okK, K = pcall(function() return require(RS:WaitForChild("SopUI", 5)) end)
if not okK or not K then return end
local status = main:WaitForChild("Status", 5)
local targetLabel = main:WaitForChild("TargetName", 5)
local prevBtn = main:WaitForChild("PrevBtn", 5)
local nextBtn = main:WaitForChild("NextBtn", 5)
local exitBtn = main:WaitForChild("ExitBtn", 5)
if not (status and targetLabel and prevBtn and nextBtn and exitBtn) then return end
if main:FindFirstChild("SkinFace") then return end

local ART, INK, NAVY, WHITE, FONT, hex = K.Art, K.INK, K.NAVY, K.WHITE, K.FONT, K.hex
local frame, corner, stroke, new, img = K.frame, K.corner, K.stroke, K.new, K.img
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local W, H = 500, 100 -- v237: 92 -> 100 to make room for the film-strip perforations
main.Size = UDim2.fromOffset(W, H)
main.Position = UDim2.new(0.5, 0, 1, -24)
main.BackgroundTransparency = 1
for _, c in ipairs(main:GetChildren()) do if c:IsA("UIStroke") then c.Enabled = false end end

-- drop + white face (inside Main so they follow DeviceLayout's scale and position)
local drop = frame(main, { Name = "SkinDrop", Position = UDim2.fromOffset(0, 7), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"),
	BackgroundTransparency = 0.45, ZIndex = 1 })
corner(drop, 28)
local face = frame(main, { Name = "SkinFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 2 })
corner(face, 26) stroke(face, 5)
img(face, ART.pattern, { Name = "Pattern", Visible = false, --[[v292: plain outside the Shop]] Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(150, 150), ZIndex = 2 })

local function strokeOf(o)
	for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") then return c end end
	return nil
end

-- title pill on the top edge; the controller's Status label sits on it
local pill = frame(main, { Name = "StatusPill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(330, 42),
	BackgroundColor3 = WHITE, ZIndex = 4 })
corner(pill, 21) stroke(pill, 4)
K.grad(pill, "purple", 90)
K.gloss(pill, 42, 21, 5)
status.AnchorPoint = Vector2.new(0.5, 0.5)
status.Position = UDim2.new(0.5, 0, 0, -3)
status.Size = UDim2.fromOffset(300, 30)
status.BackgroundTransparency = 1
status.Font = FONT
status.TextColor3 = WHITE
status.TextScaled = true
status.ZIndex = 6
local ss = strokeOf(status) or new("UIStroke", {}, status)
ss.Enabled = true ss.Color = INK ss.Thickness = 3 ss.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual ss.LineJoinMode = Enum.LineJoinMode.Round
local sc = status:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, status)
sc.MaxTextSize = 22 sc.MinTextSize = 12

-- target name: big navy text on the white bar
targetLabel.AnchorPoint = Vector2.new(0.5, 0.5)
targetLabel.Position = UDim2.new(0.5, 0, 0.5, 8)
targetLabel.Size = UDim2.new(1, -170, 0, 44)
targetLabel.BackgroundTransparency = 1
targetLabel.Font = FONT
targetLabel.TextColor3 = NAVY
targetLabel.TextScaled = true
targetLabel.ZIndex = 6
local ts = strokeOf(targetLabel)
if ts then ts.Enabled = false end
local tc = targetLabel:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, targetLabel)
tc.MaxTextSize = 34 tc.MinTextSize = 14

-- arrows: glossy blue round buttons. The face + glyph are children (a UIGradient on the button itself would tint its text too).
-- v237: the glyph is our own arrow icon (SOPIcons ui_arrow_l / ui_arrow_r), no more text triangles.
local okI, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 5)) end)
local function ic(n) return (okI and Icons) and Icons.get(n) or "" end
for i, b in ipairs({ prevBtn, nextBtn }) do
	b.AnchorPoint = Vector2.new(i == 1 and 0 or 1, 0.5)
	b.Position = UDim2.new(i == 1 and 0 or 1, i == 1 and 18 or -18, 0.5, 6)
	b.Size = UDim2.fromOffset(56, 56)
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.Text = ""
	b.ZIndex = 7
	local bs = strokeOf(b)
	if bs then bs.Enabled = false end
	local f = frame(b, { Name = "ArrowFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 7 })
	corner(f, 28) stroke(f, 4)
	K.grad(f, "blue", 90)
	K.gloss(f, 56, 28, 8)
	f.Active = false
	local g = img(b, ic(i == 1 and "ui_arrow_l" or "ui_arrow_r"), { Name = "ArrowGlyph", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, i == 1 and -1 or 1, 0.5, 0), Size = UDim2.fromScale(0.7, 0.7), ZIndex = 9 })
	g.ScaleType = Enum.ScaleType.Fit
	g.Active = false
end

-- v237 signature (GUI-SYSTEM 6.24): FILM STRIP. Ink perforation squares run along the top and bottom edge of the bar, and
-- they roll sideways (one frame) each time the camera switches to another target. Static otherwise (no per-frame work).
local PERF, GAP = 10, 12
local STEP = PERF + GAP
local strips = {}
for row = 1, 2 do
	local strip = frame(face, { Name = row == 1 and "FilmTop" or "FilmBottom", AnchorPoint = Vector2.new(0, row == 1 and 0 or 1),
		Position = UDim2.new(0, -STEP, row == 1 and 0 or 1, row == 1 and 5 or -5), Size = UDim2.new(1, STEP * 2, 0, PERF),
		BackgroundTransparency = 1, ZIndex = 3 })
	strip.Active = false
	for x = 0, math.ceil((W + STEP * 2) / STEP) do
		local p = frame(strip, { Name = "Perf", Position = UDim2.fromOffset(x * STEP + GAP / 2, 0), Size = UDim2.fromOffset(PERF, PERF),
			BackgroundColor3 = INK, ZIndex = 3 })
		p.BackgroundTransparency = 0.15
		p.Active = false
		corner(p, 3)
	end
	strips[row] = strip
end
local TweenService = game:GetService("TweenService")
local rolling = false
local function roll(dir)
	if rolling then return end
	local reduced = game:GetService("Players").LocalPlayer:GetAttribute("ReducedMotion") == true
	if reduced then return end
	rolling = true
	for row, strip in ipairs(strips) do
		local d = (row == 1 and dir or -dir) * STEP
		strip.Position = UDim2.new(0, -STEP, strip.Position.Y.Scale, strip.Position.Y.Offset)
		TweenService:Create(strip, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0, -STEP + d, strip.Position.Y.Scale, strip.Position.Y.Offset) }):Play()
	end
	task.delay(0.36, function()
		for _, strip in ipairs(strips) do strip.Position = UDim2.new(0, -STEP, strip.Position.Y.Scale, strip.Position.Y.Offset) end
		rolling = false
	end)
end
local lastDir = 1
prevBtn.Activated:Connect(function() lastDir = 1 end)
nextBtn.Activated:Connect(function() lastDir = -1 end)
local lastName = targetLabel.Text
targetLabel:GetPropertyChangedSignal("Text"):Connect(function()
	local t = targetLabel.Text
	if t ~= lastName and main.Visible ~= false then roll(lastDir) end
	lastName = t
end)

-- the shop's red-pink X on the top-right corner
exitBtn.AnchorPoint = Vector2.new(0.5, 0.5)
exitBtn.Position = UDim2.new(1, 0, 0, -6)
exitBtn.Size = UDim2.fromOffset(54, 54)
exitBtn.BackgroundTransparency = 1
exitBtn.Text = ""
exitBtn.ZIndex = 9
local es = strokeOf(exitBtn)
if es then es.Enabled = false end
local xDrop = img(exitBtn, ART.close_x, { Name = "XDrop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 4), ImageColor3 = hex("0A0A19"),
	ImageTransparency = 0.5, ZIndex = 9 })
xDrop.Active = false
local xImg = img(exitBtn, ART.close_x, { Name = "XArt", Size = UDim2.fromScale(1, 1), ZIndex = 10 })
xImg.Active = false
````

## s0367-part-1

Path: `StarterGui/SpectateGUI/SpectateSkinV2.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `4f0aea341ba8f0ec0ac96d1f08b5000304518e1bbc21f67be50ae1d13c0b22c3`.

````lua
-- SpectateSkinV2 (Tab, Nov 9 2026, SOP Test overnight bug lane): the spectate bar in the white / navy / gold panel look.
-- Batch 51 (v1370): Shop-style reskin — the L24 palette lied (WHITE was #151D29 dark navy, GOLD was #577E9C steel blue)
-- even though this header promised white / navy / gold; now true white face, navy text, gold #F5B73B. LOOK ONLY:
-- no geometry, wiring, attributes, remotes, or text changed.
-- LOOK-ONLY, like the old SpectateSkin (now Disabled): SpectateController still owns every behaviour (targets, camera, arrows,
-- auto-switch when the watched fighter is knocked out). This script restyles Main / Status / TargetName / PrevBtn / NextBtn /
-- ExitBtn once, and adds a blessing line under the name (rarity colour) read from the controller's Main attribute "TargetKey".
-- Arrows: white round buttons with a navy chevron, a soft hover and a press squish. Q / E (and gamepad L1 / R1) also flip targets.
-- ROLLBACK: SpectateGUI.SpectateSkinV2.Disabled = true and SpectateGUI.SpectateSkin.Disabled = false.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local screen = script.Parent
local main = screen:WaitForChild("Main", 5)
if not main then return end
local status = main:WaitForChild("Status", 5)
local targetLabel = main:WaitForChild("TargetName", 5)
local prevBtn = main:WaitForChild("PrevBtn", 5)
local nextBtn = main:WaitForChild("NextBtn", 5)
local exitBtn = main:WaitForChild("ExitBtn", 5)
if not (status and targetLabel and prevBtn and nextBtn and exitBtn) then return end
if main:FindFirstChild("V2Face") or main:FindFirstChild("SkinFace") then return end

local function hex(s) return Color3.fromHex(s) end
local WHITE, INNER, NAVY, SLATE, GOLD, GOLDL, LINE = hex("FFFFFF"), hex("E8EDF5"), hex("1E2A4A"), hex("5A6785"), hex("F5B73B"), hex("FFE9A8"), hex("15131F")
local FONT = Enum.Font.FredokaOne
local RAR = { COMMON = hex("9AA8BF"), RARE = hex("3D8BFF"), EPIC = hex("A259FF"), LEGENDARY = hex("FFB300"), MYTHICAL = hex("FF4D6D"), CELESTIAL = hex("36D6E7") }
local RTEXT = { COMMON = hex("5A6785"), RARE = hex("3D8BFF"), EPIC = hex("A259FF"), LEGENDARY = hex("B87A00"), MYTHICAL = hex("E83A5C"), CELESTIAL = hex("0E9DB5") }
local RNAME = { COMMON = "Common", RARE = "Rare", EPIC = "Epic", LEGENDARY = "Legendary", MYTHICAL = "Mythical", CELESTIAL = "Celestial" }

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function strokeOf(o) for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") then return c end end return nil end
local function tw(o, t, props, style) local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props) x:Play() return x end
local function reduced() return player:GetAttribute("ReducedMotion") == true end

local rarityOf = {}
pcall(function()
	local Catalog = require(RS:WaitForChild("BlessingCatalog", 5))
	for _, b in ipairs(Catalog.List) do rarityOf[b.name] = b.rarity end
end)
local okI, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 5)) end)
local function ic(n) local ok, v = pcall(function() return (okI and Icons) and Icons.get(n) or "" end) return ok and v or "" end

screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local W, H = 470, 124
main.Size = UDim2.fromOffset(W, H)
main.Position = UDim2.new(0.5, 0, 1, -26)
main.BackgroundTransparency = 1
for _, c in ipairs(main:GetChildren()) do if c:IsA("UIStroke") then c.Enabled = false end end

-- soft navy shadow + white card with a pearl inner band
local shadow = new("Frame", { Name = "V2Shadow", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0E1722"),
	BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 1, Active = false }, main)
corner(shadow, 26)
local face = new("Frame", { Name = "V2Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2, Active = false }, main)
corner(face, 24)
new("UIStroke", { Color = hex("15131F"), Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, face)
local band = new("Frame", { Name = "Inner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 74), Size = UDim2.new(1, -150, 0, 70),
	BackgroundColor3 = INNER, BorderSizePixel = 0, ZIndex = 3, Active = false }, face)
corner(band, 16)

-- gold status pill on the top edge (Status text from the controller: "SPECTATING (2/5)", "LOADING", "TARGET ELIMINATED")
local pill = new("Frame", { Name = "V2Pill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.fromOffset(250, 30),
	BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 5, Active = false }, main)
corner(pill, 17)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(GOLDL, GOLD) }, pill)
new("UIStroke", { Color = hex("15131F"), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
status.AnchorPoint = Vector2.new(0.5, 0.5)
status.Position = UDim2.new(0.5, 0, 0, 22)
status.Size = UDim2.fromOffset(226, 24)
status.BackgroundTransparency = 1
status.Font = FONT
status.TextColor3 = NAVY
status.TextScaled = true
status.ZIndex = 6
do
	local s = strokeOf(status) if s then s.Enabled = false end
	local c = status:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, status)
	c.MaxTextSize = 19 c.MinTextSize = 11
end

-- the name (navy, big) and the blessing line under it
targetLabel.AnchorPoint = Vector2.new(0.5, 0.5)
targetLabel.Position = UDim2.new(0.5, 0, 0, 62)
targetLabel.Size = UDim2.new(1, -170, 0, 36)
targetLabel.BackgroundTransparency = 1
targetLabel.Font = FONT
targetLabel.TextColor3 = NAVY
targetLabel.TextScaled = true
targetLabel.ZIndex = 6
do
	local s = strokeOf(targetLabel) if s then s.Enabled = false end
	local c = targetLabel:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, targetLabel)
	c.MaxTextSize = 30 c.MinTextSize = 14
end
local bRow = new("Frame", { Name = "V2Blessing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(240, 22),
	BackgroundTransparency = 1, ZIndex = 6, Active = false, Visible = false }, main)
local dot = new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(10, 10),
	BackgroundColor3 = RAR.COMMON, BorderSizePixel = 0, ZIndex = 7, Active = false }, bRow)
corner(dot, 5)
local bText = new("TextLabel", { Name = "Text", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.new(1, -16, 1, 0),
	BackgroundTransparency = 1, Font = FONT, TextSize = 17, TextColor3 = SLATE, TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 7 }, bRow)

-- arrows: white round buttons, navy chevron, hover lift + press squish
local function arrow(b, left)
	b.AnchorPoint = Vector2.new(left and 0 or 1, 0.5)
	b.Position = UDim2.new(left and 0 or 1, left and 16 or -16, 0.5, 6)
	b.Size = UDim2.fromOffset(54, 54)
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.Text = ""
	b.ZIndex = 7
	local s = strokeOf(b) if s then s.Enabled = false end
	local sc = b:FindFirstChildOfClass("UIScale") or new("UIScale", { Scale = 1 }, b)
	local f = new("Frame", { Name = "V2Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 7, Active = false }, b)
	corner(f, 27)
	local st = new("UIStroke", { Color = NAVY, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	local g = new("ImageLabel", { Name = "V2Glyph", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, left and -1 or 1, 0.5, 0),
		Size = UDim2.fromScale(0.56, 0.56), BackgroundTransparency = 1, Image = ic(left and "ui_arrow_l" or "ui_arrow_r"), ImageColor3 = NAVY,
		ScaleType = Enum.ScaleType.Fit, ZIndex = 9, Active = false }, b)
	if g.Image == "" then
		g:Destroy()
		new("TextLabel", { Name = "V2Glyph", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, TextSize = 30, TextColor3 = NAVY,
			Text = left and "<" or ">", ZIndex = 9, Active = false }, b)
	end
	b.MouseEnter:Connect(function() tw(f, 0.12, { BackgroundColor3 = INNER }) st.Color = GOLD if not reduced() then tw(sc, 0.12, { Scale = 1.06 }) end end)
	b.MouseLeave:Connect(function() tw(f, 0.12, { BackgroundColor3 = WHITE }) st.Color = LINE tw(sc, 0.12, { Scale = 1 }) end)
	b.MouseButton1Down:Connect(function() if not reduced() then tw(sc, 0.07, { Scale = 0.9 }) end end)
	b.Activated:Connect(function()
		if reduced() then return end
		sc.Scale = 0.9
		tw(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end
arrow(prevBtn, true)
arrow(nextBtn, false)

-- close: small round navy X on the top-right corner
exitBtn.AnchorPoint = Vector2.new(0.5, 0.5)
exitBtn.Position = UDim2.new(1, -24, 0, 22)
exitBtn.Size = UDim2.fromOffset(40, 40)
exitBtn.BackgroundTransparency = 1
exitBtn.AutoButtonColor = false
exitBtn.Text = ""
exitBtn.ZIndex = 9
do
	local s = strokeOf(exitBtn) if s then s.Enabled = false end
	local f = new("Frame", { Name = "V2Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INNER, BorderSizePixel = 0, ZIndex = 9, Active = false }, exitBtn)
	corner(f, 20)
	new("UIStroke", { Color = hex("15131F"), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	new("TextLabel", { Name = "V2X", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, TextSize = 22, TextColor3 = NAVY, Text = "X",
		ZIndex = 10, Active = false }, exitBtn)
	exitBtn.MouseEnter:Connect(function() tw(f, 0.12, { BackgroundColor3 = hex("DCE1EC") }) end)
	exitBtn.MouseLeave:Connect(function() tw(f, 0.12, { BackgroundColor3 = INNER }) end)
end

-- blessing line: players carry CurrentKit; bots have no blessing (line hidden)
local function blessingFor(key)
	if type(key) ~= "string" or string.sub(key, 1, 1) ~= "P" then return nil end
	local uid = tonumber(string.sub(key, 2))
	local plr = uid and Players:GetPlayerByUserId(uid)
	if not plr then return nil end
	local k = plr:GetAttribute("CurrentKit") or plr:GetAttribute("ActiveKit")
	if type(k) ~= "string" or k == "" or k == "Default" then return nil end
	return k
end
local lastKey = nil
local function refreshBlessing()
	local key = main:GetAttribute("TargetKey")
	local k = blessingFor(key)
	if k then
		local r = rarityOf[k] or "COMMON"
		dot.BackgroundColor3 = RAR[r] or RAR.COMMON
		bText.Text = k .. "  " .. utf8.char(183) .. "  " .. (RNAME[r] or "") .. " Blessing"
		bText.TextColor3 = RTEXT[r] or SLATE
		bRow.Visible = true
		targetLabel.Position = UDim2.new(0.5, 0, 0, 62)
	else
		bRow.Visible = false
		targetLabel.Position = UDim2.new(0.5, 0, 0, 74)
	end
	if key ~= lastKey then
		lastKey = key
		-- a little pop on the name when the target changes
		if key and not reduced() then
			local sc = targetLabel:FindFirstChildOfClass("UIScale") or new("UIScale", { Scale = 1 }, targetLabel)
			sc.Scale = 0.86
			tw(sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
end
main:GetAttributeChangedSignal("TargetKey"):Connect(refreshBlessing)
targetLabel:GetPropertyChangedSignal("Text"):Connect(refreshBlessing)
refreshBlessing()

-- pill colour follows the state: gold watching, slate looking / loading, pink when the target was knocked out
local function refreshPill()
	local t = string.upper(status.Text or "")
	if string.find(t, "ELIMINATED", 1, true) then
		pill.BackgroundColor3 = hex("643940") status.TextColor3 = hex("F4F7FA")
		local g = pill:FindFirstChildOfClass("UIGradient") if g then g.Color = ColorSequence.new(hex("FFF6F4"), hex("D4ACAC")) end
	elseif string.find(t, "SPECTATING", 1, true) then
		pill.BackgroundColor3 = GOLD status.TextColor3 = NAVY
		local g = pill:FindFirstChildOfClass("UIGradient") if g then g.Color = ColorSequence.new(GOLDL, GOLD) end
	else
		pill.BackgroundColor3 = INNER status.TextColor3 = SLATE
		local g = pill:FindFirstChildOfClass("UIGradient") if g then g.Color = ColorSequence.new(hex("FFFFFF"), hex("BACBDB")) end
	end
end
status:GetPropertyChangedSignal("Text"):Connect(refreshPill)
refreshPill()

-- keyboard / gamepad: Q previous, E next (only while the bar is open and you are not typing)
UIS.InputBegan:Connect(function(input, gp)
	if gp or not screen.Enabled or main.Visible == false then return end
	if player:GetAttribute("InRound") and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		and player.Character:FindFirstChildOfClass("Humanoid").Health > 0 and (player.Character:GetPivot().Position.Y < 300) then return end -- you are fighting: Q/E belong to your blessing
	local b = nil
	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonL1 then b = prevBtn
	elseif input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonR1 then b = nextBtn end
	if b then main:SetAttribute("V2Step", b == prevBtn and -1 or 1) end
end)
````

## s0368-part-1

Path: `StarterGui/UITextScaler/TextScaler.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `f804aa21bafef979f2ea310b7c35437bd186a0183de342bc30c47cdc24e6fbd8`.

````lua
-- ANIMATED GUI BY TERRAINXD

-- Safe to delete only if your UI never changes resolution (text will stop scaling).
local TextService = game:GetService("TextService")
local gui = script.Parent
-- v311: the Framewisp debug prints and the play-vs-edit drift measuring pass (a dev diagnostic run on every join) are gone; the scaling is unchanged
local function fwRoots()
	local list = { gui }
	for _, v in ipairs(gui:GetChildren()) do
		if v:IsA("ObjectValue") and v.Name == "FW_ExtraRoot" and v.Value then
			list[#list + 1] = v.Value
		end
	end
	return list
end
local function fwAll()
	local out = {}
	for _, r in ipairs(fwRoots()) do
		for _, d in ipairs(r:GetDescendants()) do out[#out + 1] = d end
	end
	return out
end
local function fwScaleHost(el) -- Roblox honours ONE UIScale per object
	local sc = el:FindFirstChild("FW_Scale")
	if not sc then
		sc = el:FindFirstChildWhichIsA("UIScale")
		if sc then
			sc.Name = "FW_Scale"
		else
			sc = Instance.new("UIScale")
			sc.Name = "FW_Scale"
			sc:SetAttribute("FW_Owned", true)
			sc.Parent = el
		end
	end
	return sc
end
local function fwScaleApply(host)
	local total = 1
	for _, ch in ipairs(host:GetChildren()) do
		if ch:IsA("NumberValue") then total = total * ch.Value end
	end
	host.Scale = total
end
local function fwChannel(el, key) -- every runtime writes its OWN channel; the product applies once
	local host = fwScaleHost(el)
	local ch = host:FindFirstChild(key)
	if not ch then
		ch = Instance.new("NumberValue")
		ch.Name = key
		ch.Value = 1
		ch:SetAttribute("FW_Owned", true)
		ch.Parent = host
		ch.Changed:Connect(function() fwScaleApply(host) end)
	end
	return ch
end
local function fwRotSet(el, key, deg) -- Rotation is shared by three runtimes too
	local base = el:GetAttribute("FW_RotBase")
	if base == nil then
		base = el.Rotation
		el:SetAttribute("FW_RotBase", base)
	end
	el:SetAttribute(key, deg)
	local total = 0
	for _, k in ipairs({ "r_juice", "r_spin", "r_tl", "r_hover" }) do
		local v = el:GetAttribute(k)
		if type(v) == "number" then total = total + v end
	end
	el.Rotation = base + total
end
local function findRoot()
	local fallback = nil
	for _, child in ipairs(gui:GetChildren()) do
		if child:IsA("BillboardGui") then -- _billboard: the design lives one level deeper
			local inner = child:FindFirstChildWhichIsA("GuiObject")
			if inner then return inner end
		end
		if child:IsA("ObjectValue") and child.Name == "FW_ExtraRoot" and child.Value then
			local inner = child.Value:FindFirstChildWhichIsA("GuiObject")
			if inner then return inner end
		end
		if child:IsA("GuiObject") then
			fallback = fallback or child
			if child:GetAttribute("FW_Owned") == true then return child end
		end
	end
	return fallback
end
local root = findRoot()
if not root then return end
local designH = gui:GetAttribute("BB_DesignH") or 1080
local designW = gui:GetAttribute("BB_DesignW")
local factor = gui:GetAttribute("BB_TextFactor") or 1.16
local w100 = setmetatable({}, { __mode = "k" })
local gridInfo = setmetatable({}, { __mode = "k" })
local function fwRenders()
	local cam = workspace.CurrentCamera
	return cam ~= nil and cam.ViewportSize.X >= 2 and cam.ViewportSize.Y >= 2
end

local function fwHoverRoom(cells, cellW, cellH)
	local hs = 1
	if cells then
		for _, c in ipairs(cells:GetChildren()) do
			if c:IsA("GuiObject") and c:GetAttribute("FigmaSmooth") then
				local v = c:GetAttribute("SmoothHover") or c:GetAttribute("FigmaSmoothHover") or 1.08
				if type(v) == "number" and v > hs then hs = v end
			end
		end
	end
	if hs <= 1 then return 0, 0 end
	return cellW * (hs - 1) / 2, cellH * (hs - 1) / 2
end

local gridGeometry, gridScroll -- mutually recursive: a re-fit updates the canvas

local function gridRatio(cells, fallback, smScale)
	local grid = cells and cells:FindFirstChildWhichIsA("UIGridLayout")
	if not grid then return fallback end
	local winW = grid:GetAttribute("FigmaWinW") or 0
	if winW <= 0 then return fallback end
	local host = cells.Parent
	local live = ((host and host:IsA("ScrollingFrame")) and host.AbsoluteSize.X or cells.AbsoluteSize.X) / smScale
	if live <= 1 then return fallback end
	return live / winW
end

function gridGeometry(d, k, kx, smScale)
	if d:IsA("UIPadding") and d:GetAttribute("FigmaPadL") ~= nil then
		local gs = gridRatio(d.Parent, kx, smScale)
		d.PaddingLeft = UDim.new(0, (d:GetAttribute("FigmaPadL") or 0) * gs)
		d.PaddingTop = UDim.new(0, (d:GetAttribute("FigmaPadT") or 0) * gs)
		d.PaddingBottom = UDim.new(0, (d:GetAttribute("FigmaPadB") or 0) * gs)
		return
	end
	if not (d:IsA("UIGridLayout") and d:GetAttribute("FigmaCellW") ~= nil) then return end
	local cells = d.Parent
	local cols = math.max(1, d.FillDirectionMaxCells)
	local gs = gridRatio(cells, kx, smScale)
	local cellWD = d:GetAttribute("FigmaCellW") or 0
	local cellHD = d:GetAttribute("FigmaCellH") or 0
	local gapXD = d:GetAttribute("FigmaGapX") or 0
	local gapYD = d:GetAttribute("FigmaGapY") or 0
	local pad = cells and cells:FindFirstChildWhichIsA("UIPadding")
	local padLD = (pad and pad:GetAttribute("FigmaPadL")) or 0

	local sf = cells and cells.Parent
	local barD = 0
	if sf and sf:IsA("ScrollingFrame") then
		barD = sf:GetAttribute("FigmaBar") or sf.ScrollBarThickness
		local mineBar = sf:GetAttribute("FW_BarPx")
		if type(mineBar) == "number" and math.abs(sf.ScrollBarThickness - mineBar) > 0.5 then
			barD = sf.ScrollBarThickness / (gs > 0.001 and gs or 1)
			sf:SetAttribute("FigmaBar", barD)
		end
		local wantBar = math.max(2, barD * gs)
		sf.ScrollBarThickness = wantBar
		sf:SetAttribute("FW_BarPx", wantBar)
	end

	local roomD = d:GetAttribute("FigmaHoverRoom")
	if roomD == nil then roomD = select(1, fwHoverRoom(cells, cellWD, cellHD)) end
	local hostW = ((sf and sf:IsA("ScrollingFrame")) and sf.AbsoluteSize.X) or (cells and cells.AbsoluteSize.X) or 0
	local availD = (hostW / smScale) / math.max(gs, 1e-6)
	local cellW = cellWD
	if availD > 1 then
		local maxD = (availD - padLD - (cols - 1) * gapXD - barD - roomD) / cols
		if maxD > 0 and maxD < cellW then cellW = maxD end
	end
	local cellH = cellHD * (cellW / math.max(cellWD, 1e-6)) -- keep the card's shape

	d.CellSize = UDim2.fromOffset(math.max(1, cellW * gs), math.max(1, cellH * gs))
	d.CellPadding = UDim2.fromOffset(gapXD * gs, gapYD * gs)

	local info = gridInfo[d]
	if not info then
		info = {}
		gridInfo[d] = info
	end
	if cells and not info.sizeWired then
		info.sizeWired = true
		cells:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			if info.refit and not info.busy and fwRenders() then
				info.busy = true
				info.refit()
				info.busy = false
			end
		end)
	end
	info.refit = function()
		gridGeometry(d, k, kx, smScale)
		if pad then gridGeometry(pad, k, kx, smScale) end -- the origin rides along
		if sf then gridScroll(sf) end
	end
end

function gridScroll(sf)
	if not (sf:IsA("ScrollingFrame") and sf:GetAttribute("FWGridScroll")) then return end
	local cells, grid
	for _, c in ipairs(sf:GetChildren()) do
		if c.Name == "Cells" and c:GetAttribute("FW_Owned") then
			local g = c:FindFirstChildWhichIsA("UIGridLayout")
			if g then cells, grid = c, g break end
		end
	end
	if not grid then return end
	local pad = cells:FindFirstChildWhichIsA("UIPadding")
	local info = gridInfo[grid]
	if not info then
		info = {}
		gridInfo[grid] = info
	end
	if not info.canvasWired then
		info.canvasWired = true
		grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			if info.set and fwRenders() then info.set() end
		end)
		cells.ChildAdded:Connect(function() if info.set and fwRenders() then info.set() end end)
		cells.ChildRemoved:Connect(function() if info.set and fwRenders() then info.set() end end)
	end
	info.set = function()
		local cellH = grid.CellSize.Y.Offset
		local gapY = grid.CellPadding.Y.Offset
		local pt = pad and pad.PaddingTop.Offset or 0
		local pb = pad and pad.PaddingBottom.Offset or 0
		local step = cellH + gapY
		local rows = 0
		if step > 0 then
			rows = math.max(0, math.floor((grid.AbsoluteContentSize.Y + gapY) / step + 0.5))
		end
		if rows == 0 then
			local n = 0
			for _, c in ipairs(cells:GetChildren()) do
				if c:IsA("GuiObject") and c.Visible then n = n + 1 end
			end
			rows = math.ceil(n / math.max(1, grid.FillDirectionMaxCells))
		end
		local h = rows > 0 and (pt + rows * cellH + (rows - 1) * gapY + pb) or 0
		if h <= sf.AbsoluteWindowSize.Y + 1 then h = 0 end
		sf.CanvasSize = UDim2.fromOffset(0, h)
	end
	info.set()
end

local function measure(d)
	local cached = w100[d]
	if cached ~= nil then return cached end
	local ok, b = pcall(function()
		local prm = Instance.new("GetTextBoundsParams")
		prm.Text = (d.ContentText:gsub("^%s+", ""):gsub("%s+$", ""))
		prm.Font = d.FontFace
		prm.Size = 100
		prm.Width = 1e6
		return TextService:GetTextBoundsAsync(prm)
	end)
	if ok and b and b.X > 0 then
		w100[d] = b.X
		return b.X
	end
	if ok then
		w100[d] = false
	end
	return nil
end
local function setTextPx(d, t, exact)
	if d:FindFirstAncestorWhichIsA("BillboardGui") then return end -- billboards size their own text
	local mine = d:GetAttribute("FW_TextMine")
	if type(mine) == "number" and (math.abs(d.TextSize - mine) > 0.5
		or d.TextScaled ~= (d:GetAttribute("FW_TextScaledMine") == true)) then
		d:SetAttribute("FW_TextOwn", true)
	end
	if d:GetAttribute("FW_TextOwn") then return end
	local sc = fwChannel(d, "k_text")
	local con = d:FindFirstChild("FWTextBig")
	if t > 100 and t <= 500 and exact then
		sc.Value = 1
		if not con then
			con = Instance.new("UITextSizeConstraint")
			con.Name = "FWTextBig"
			con:SetAttribute("FW_Owned", true)
			con.Parent = d
		end
		local px = math.floor(t)
		con.MinTextSize = px
		con.MaxTextSize = px
		d.TextScaled = true
		d.TextSize = 100
	elseif t > 100 then
		if con then con:Destroy() end
		d.TextScaled = false
		sc.Value = t / 100
		d.TextSize = 100
	else
		if con then con:Destroy() end
		d.TextScaled = false
		sc.Value = 1
		local px = exact and math.floor(t) or math.floor(t + 0.5)
		d.TextSize = math.max(1, px)
	end
	d:SetAttribute("FW_TextMine", d.TextSize)
	d:SetAttribute("FW_TextScaledMine", d.TextScaled)
end
local gen = 0
local coldTries = 0
local printedPass = false
local smHooked, smPend = nil, false
local apply
local function smRerun()
	if smPend then return end
	smPend = true
	task.delay(0.2, function()
		smPend = false
		apply()
	end)
end
function apply()
	gen = gen + 1
	local myGen = gen
	local sm = root:FindFirstChild("FW_Scale") or root:FindFirstChild("FramewispSmooth") or root:FindFirstChild("FWActScale")
	local smScale = (sm and sm:IsA("UIScale") and sm.Scale > 0) and sm.Scale or 1
	if sm and sm ~= smHooked and sm:IsA("UIScale") then
		smHooked = sm
		sm:GetPropertyChangedSignal("Scale"):Connect(smRerun) -- solved mid-tween = a size compensating a scale that finished at 1
	end
	local k = root.AbsoluteSize.Y / designH / smScale
	if k <= 0 then return end
	if not fwRenders() then return end
	if root.AbsoluteSize.X < 2 or root.AbsoluteSize.Y < 2 then return end
	local kx = (type(designW) == "number" and designW > 0) and root.AbsoluteSize.X / designW / smScale or k
	local transient = false
	local nExact, nFallback = 0, 0
	for _, d in ipairs(root:GetDescendants()) do
		if myGen ~= gen then return end
		local fs = d:GetAttribute("FigmaFontSize")
		if fs then
			local m = nil
			local tw = d:GetAttribute("FigmaTextW")
			if type(tw) == "number" and tw > 0 then
				local t0 = d:GetAttribute("FW_Text0")
				if t0 == nil then
					t0 = d.ContentText
					d:SetAttribute("FW_Text0", t0)
				end
				if d.ContentText == t0 then
					m = d:GetAttribute("FW_M100") or measure(d) -- stamped at import: no font race, same numbers as the editor
					if m == nil and w100[d] == nil then transient = true end
				end
				if myGen ~= gen then return end
			end
			if m then
				setTextPx(d, 100 * (tw * kx) / m, true)
				nExact = nExact + 1
			else
				setTextPx(d, fs * k * factor)
				nFallback = nFallback + 1
			end
		end
		local swMine = d:GetAttribute("FW_StrokeMine")
		if type(swMine) == "number" and math.abs(d.Thickness - swMine) > 0.01 then
			d:SetAttribute("FW_StrokeOwn", true)
		end
		if not d:GetAttribute("FW_StrokeOwn") and not d:GetAttribute("FW_StrokeScaled") then -- a fraction, not pixels
			local sw = d:GetAttribute("FigmaStrokeW")
			if sw then d.Thickness = math.max(0.35, sw * k) end
			local tsw = d:GetAttribute("FigmaTextStrokeW")
			if tsw then
				local ps = d.Parent and d.Parent:FindFirstChild("FW_Scale")
				d.Thickness = math.max(0.35, tsw * k * factor / ((ps and ps.Scale) or 1))
			end
			if sw or tsw then d:SetAttribute("FW_StrokeMine", d.Thickness) end
		end
		gridGeometry(d, k, kx, smScale)
		gridScroll(d)
	end
	gridScroll(root) -- the root can BE the scrolling grid
	if not printedPass and (nExact + nFallback) > 0 then
		printedPass = true
	end
	if transient and coldTries < 6 then
		coldTries = coldTries + 1
		task.delay(0.5, function()
			if myGen == gen then apply() end
		end)
	end
end
local pending = false
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if pending then return end
	pending = true
	task.spawn(function()
		task.wait()
		pending = false
		apply()
	end)
end)
apply()
````
