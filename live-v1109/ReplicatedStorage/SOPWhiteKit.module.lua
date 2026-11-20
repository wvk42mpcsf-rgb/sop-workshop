-- SOPWhiteKit (assistant, Nov 9 2026 overnight, SOP Test): ONE shared look for the Daily Rewards, Free Rolls (invite) and Settings panels.
-- Owner, Nov 8 11:00 PM: "make the Roll GUI, Daily Rewards GUI, Invite friends GUI and Settings GUI ... 1000000000x better".
-- His taste rules: WHITE panels (#FFFFFF, inner #F3F6FB), navy #1E2A4A text, slate #5A6785, gold #F5B73B, FredokaOne, one colour
-- scheme, roomy. Everything here is drawn from UI shapes (Frame / UICorner / UIStroke / UIGradient / UIScale); no new images.
-- LOOK ONLY: this module builds visuals and motion. It never reads or writes data, remotes or attributes.
-- Pieces: shell (pearl header band, gold hairline, medallion icon, title + sub, vector X, soft layered shadow, intro motion),
--   button (3D pill: drop, gradient face, gloss, shine sweep on hover, lift on hover, squish on press, optional icon),
--   rays (slow sunburst), glow (soft rings), sparkles (twinkling diamonds), bubbles (drifting pearl dots), loops (start/stop).
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local K = require(RS:WaitForChild("SopUI"))
local WK = {}
local hex, WHITE = K.hex, K.WHITE
local frame, corner, img, hit, new, tween = K.frame, K.corner, K.img, K.hit, K.new, K.tween
local FONT = K.FONT
WK.FONT = FONT
local touchOnly = UIS.TouchEnabled and not UIS.MouseEnabled
WK.touchOnly = touchOnly

local C = {
	navy = hex("1E2A4A"), slate = hex("5A6785"), faint = hex("9AA6BF"), line = hex("DCE2EC"), line2 = hex("E8EDF5"), area = hex("F3F6FB"), white = WHITE,
	pearl = hex("F7F9FD"), pearl2 = hex("EEF3FB"),
	sky = hex("4DA3FF"), skyL = hex("8CC4FF"), skyD = hex("2F86E6"), skyT = hex("E6F2FF"),
	gold = hex("F5B73B"), goldL = hex("FFD67A"), goldD = hex("D9901A"), goldT = hex("FFF4DC"), goldInk = hex("A8650C"), orange = hex("F08A24"),
	teal = hex("20C997"), tealD = hex("12A47A"), tealT = hex("DDF7EE"), roll = hex("3D8BFF"), rollT = hex("E3EEFF"),
	off = hex("D5DCE8"), red = hex("FF4D6D"), redT = hex("FFE5EA"),
}
WK.C = C
WK.RAR = { COMMON = hex("9AA8BF"), RARE = hex("3D8BFF"), EPIC = hex("A259FF"), LEGENDARY = hex("FFB300"), MYTHICAL = hex("FF4D6D"), CELESTIAL = hex("36D6E7") }
function WK.tint(c, a) return c:Lerp(WHITE, a or 0.85) end
function WK.shade(c, a) return c:Lerp(hex("1E2A4A"), a or 0.25) end
local tint, shade = WK.tint, WK.shade

function WK.stroke(p, t, col, tr)
	local s = new("UIStroke", { Thickness = t, Color = col or C.line, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
	if tr then s.Transparency = tr end
	return s
end
local stroke = WK.stroke
function WK.grad(o, cols, rot, stops)
	local kp = {}
	for i, c in ipairs(cols) do table.insert(kp, ColorSequenceKeypoint.new(stops and stops[i] or ((i - 1) / math.max(1, #cols - 1)), c)) end
	return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new(kp) }, o)
end
local grad = WK.grad
function WK.fade(o, pts, rot)
	local kp = {}
	for _, p in ipairs(pts) do table.insert(kp, NumberSequenceKeypoint.new(p[1], p[2])) end
	return new("UIGradient", { Rotation = rot or 0, Transparency = NumberSequence.new(kp) }, o)
end
local fade = WK.fade
function WK.text(parent, p)
	return new("TextLabel", { Name = p.name or "Text", BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size or 22,
		TextColor3 = p.color or C.navy, Size = UDim2.fromOffset(p.w or 100, p.h or 30), Position = UDim2.fromOffset(p.x or 0, p.y or 0), AnchorPoint = p.anchor or Vector2.zero,
		TextXAlignment = p.alignX or Enum.TextXAlignment.Center, TextYAlignment = p.alignY or Enum.TextYAlignment.Center,
		TextWrapped = p.wrap or false, ZIndex = p.z or 10, TextTransparency = p.tt or 0 }, parent)
end
local text = WK.text
function WK.fit(l, maxSize, minSize, maxW)
	local s = maxSize
	while s > minSize and K.textW(l.Text, s) > maxW do s -= 1 end
	l.TextSize = s
end
-- text with a soft light "emboss" copy 2 px below (reads printed-on, not flat)
function WK.etext(parent, p)
	local shadowP = table.clone(p)
	shadowP.name = (p.name or "Text") .. "Emboss"
	shadowP.color = p.emboss or C.line
	shadowP.y = (p.y or 0) + (p.drop or 2)
	shadowP.z = (p.z or 10) - 1
	local d = text(parent, shadowP)
	local l = text(parent, p)
	l:GetPropertyChangedSignal("Text"):Connect(function() d.Text = l.Text end)
	l:GetPropertyChangedSignal("TextSize"):Connect(function() d.TextSize = l.TextSize end)
	l:GetPropertyChangedSignal("Visible"):Connect(function() d.Visible = l.Visible end)
	return l, d
end

-- ===== loops: looping tweens that run only while a panel is open (and never with ReducedMotion) =====
function WK.loops()
	local L = { list = {}, fns = {}, on = false }
	function L.add(obj, prop, from, to, t, style, rev, delay)
		table.insert(L.list, { obj = obj, prop = prop, from = from, to = to, t = t, style = style or Enum.EasingStyle.Linear, rev = rev ~= false, delay = delay or 0 })
	end
	-- fn(start:boolean) for custom loops (task loops check L.gen)
	function L.fn(f) table.insert(L.fns, f) end
	L.gen = 0
	function L.stop()
		L.on = false
		L.gen += 1
		for _, l in ipairs(L.list) do if l.tw then l.tw:Cancel() l.tw = nil end pcall(function() l.obj[l.prop] = l.from end) end
		for _, f in ipairs(L.fns) do pcall(f, false) end
	end
	function L.start()
		L.stop()
		if K.reduced() then return end
		L.on = true
		for _, l in ipairs(L.list) do
			l.obj[l.prop] = l.from
			l.tw = tween(l.obj, l.t, { [l.prop] = l.to }, l.style, Enum.EasingDirection.InOut, -1, l.rev, l.delay)
		end
		for _, f in ipairs(L.fns) do pcall(f, true) end
	end
	return L
end

-- ===== decorative shapes =====
-- soft glow: concentric discs fading out
function WK.glow(parent, cx, cy, r, col, z, strength)
	local g = frame(parent, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(r * 2, r * 2), ZIndex = z })
	local s = strength or 1
	for i, k in ipairs({ { 1, 0.93 }, { 0.78, 0.88 }, { 0.56, 0.82 } }) do
		local d = frame(g, { Name = "Ring" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(k[1], k[1]),
			BackgroundColor3 = col, BackgroundTransparency = 1 - (1 - k[2]) * s, ZIndex = z })
		corner(d, 999)
	end
	return g
end
-- sunburst: n soft beams through the centre, rotate with loops.add(rays, "Rotation", 0, 360, 24, Linear, false)
function WK.rays(parent, cx, cy, r, col, z, n, alpha)
	local holder = frame(parent, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(r * 2, r * 2), ZIndex = z })
	n = n or 8
	for i = 0, n - 1 do
		local b = frame(holder, { Name = "Beam" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, math.max(8, r * 0.28)),
			BackgroundColor3 = col, BackgroundTransparency = 0, Rotation = i * (180 / n), ZIndex = z })
		corner(b, math.floor(r * 0.14))
		fade(b, { { 0, 1 }, { 0.22, 1 - (alpha or 0.22) * 0.4 }, { 0.5, 1 - (alpha or 0.22) }, { 0.78, 1 - (alpha or 0.22) * 0.4 }, { 1, 1 } }, 0)
	end
	return holder
end
-- one twinkling diamond (a rotated rounded square with a bright core)
function WK.sparkle(parent, x, y, s, col, z)
	local w = frame(parent, { Name = "Sparkle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s), Rotation = 45, ZIndex = z })
	local sc = new("UIScale", { Scale = 1 }, w)
	local d = frame(w, { Name = "D", Size = UDim2.fromScale(1, 1), BackgroundColor3 = col or C.gold, ZIndex = z })
	corner(d, math.max(1, math.floor(s * 0.22)))
	local core = frame(w, { Name = "Core", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.42), BackgroundColor3 = WHITE, ZIndex = z })
	corner(core, 999)
	return w, sc, d
end
-- a field of sparkles in a rect, twinkling out of phase
function WK.sparkleField(parent, L, rect, n, cols, z, seed)
	local rng = Random.new(seed or 7)
	for i = 1, n do
		local s = rng:NextInteger(7, 15)
		local x = rect.x + rng:NextNumber() * rect.w
		local y = rect.y + rng:NextNumber() * rect.h
		local w, sc, d = WK.sparkle(parent, x, y, s, cols[(i - 1) % #cols + 1], z)
		local t = 0.9 + rng:NextNumber() * 1.1
		local dl = rng:NextNumber() * 1.6
		L.add(sc, "Scale", 0.35, 1.05, t, Enum.EasingStyle.Sine, true, dl)
		L.add(w, "Rotation", 45, 135, t * 2, Enum.EasingStyle.Sine, true, dl)
		L.add(d, "BackgroundTransparency", 0.65, 0.05, t, Enum.EasingStyle.Sine, true, dl)
	end
end
-- drifting pearl bubbles (soft discs that float up and down)
function WK.bubbles(parent, L, rect, n, col, z, seed)
	local rng = Random.new(seed or 3)
	for i = 1, n do
		local r = rng:NextInteger(14, 46)
		local x = rect.x + rng:NextNumber() * rect.w
		local y = rect.y + rng:NextNumber() * rect.h
		local b = frame(parent, { Name = "Bubble", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(r, r),
			BackgroundColor3 = col, BackgroundTransparency = 0.82 + rng:NextNumber() * 0.1, ZIndex = z })
		corner(b, 999)
		local rim = stroke(b, 1.5, WHITE, 0.4)
		L.add(b, "Position", UDim2.fromOffset(x, y), UDim2.fromOffset(x + rng:NextInteger(-10, 10), y - rng:NextInteger(8, 18)), 2.2 + rng:NextNumber() * 2, Enum.EasingStyle.Sine, true, rng:NextNumber())
	end
end

-- ===== the vector X (two rounded bars; no image) =====
function WK.closeX(parent, x, y, z, onClick, size)
	size = size or 54
	local wrap = frame(parent, { Name = "CloseXW", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), ZIndex = z })
	local sc = new("UIScale", { Scale = 1 }, wrap)
	local dsk = frame(wrap, { Name = "Disc", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.area, ZIndex = z })
	corner(dsk, 999)
	local st = stroke(dsk, 2, C.line)
	local cross = frame(wrap, { Name = "Cross", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
	local bars = {}
	for i, rot in ipairs({ 45, -45 }) do
		local b = frame(cross, { Name = "Bar" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.floor(size * 0.44), math.max(4, math.floor(size * 0.09))),
			BackgroundColor3 = C.navy, Rotation = rot, ZIndex = z + 1 })
		corner(b, 3)
		bars[i] = b
	end
	local b = hit(wrap, "Close", z + 3)
	-- v(Nov 9 layout pass): on touch screens a scaled-down panel left this X about 23-26 px wide on phones (too small to tap).
	-- The X itself is unchanged; only its invisible tap area grows to at least 48 px on screen, centred on the X.
	do
		local okDP, DP = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile", 5)) end)
		local function pad()
			local touch = okDP and type(DP) == "table" and (DP.IsPhone or DP.IsTablet or DP.IsTouch)
			local a = wrap.AbsoluteSize.X
			if touch and a > 2 and a < 48 then
				local k = math.min(2.2, 48 / a)
				b.AnchorPoint = Vector2.new(0.5, 0.5)
				b.Position = UDim2.fromScale(0.5, 0.5)
				b.Size = UDim2.fromScale(k, k)
			elseif b.Size ~= UDim2.fromScale(1, 1) then
				b.AnchorPoint = Vector2.new(0, 0)
				b.Position = UDim2.fromScale(0, 0)
				b.Size = UDim2.fromScale(1, 1)
			end
		end
		wrap:GetPropertyChangedSignal("AbsoluteSize"):Connect(pad)
		task.defer(pad)
	end
	local function hov(on)
		tween(cross, 0.18, { Rotation = on and 90 or 0 }, Enum.EasingStyle.Back)
		tween(sc, 0.14, { Scale = on and 1.08 or 1 }, Enum.EasingStyle.Back)
		tween(dsk, 0.14, { BackgroundColor3 = on and C.redT or C.area })
		tween(st, 0.14, { Color = on and tint(C.red, 0.5) or C.line })
		for _, bb in ipairs(bars) do tween(bb, 0.14, { BackgroundColor3 = on and C.red or C.navy }) end
	end
	if not touchOnly then
		b.MouseEnter:Connect(function() hov(true) end)
		b.MouseLeave:Connect(function() hov(false) end)
	end
	b.SelectionGained:Connect(function() hov(true) end)
	b.SelectionLost:Connect(function() hov(false) end)
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.86 }) end)
	b.Activated:Connect(function() hov(false) if onClick then onClick() end end)
	return wrap, b
end

-- ===== 3D pill button =====
local LOOKS = {
	gold = { hex("FFDB7E"), C.gold, C.orange, hex("C77812"), hex("A35F08") },
	teal = { hex("6BE6C1"), C.teal, C.tealD, hex("0C7F5E"), hex("0B7656") },
	sky = { C.skyL, C.sky, C.skyD, hex("2263B5"), hex("1F5BA8") },
	pink = { hex("FF9BB0"), hex("FF6B88"), hex("E2435F"), hex("B12A44"), hex("A3263E") },
	grey = { hex("EEF1F6"), hex("DEE3EC"), hex("C6CEDC"), hex("A9B3C6"), hex("8D99B3") },
	white = { WHITE, hex("F7F9FC"), hex("EAEFF7"), hex("C9D2E1"), hex("5A6785") },
}
WK.LOOKS = LOOKS
function WK.button(parent, o)
	local w, h, z = o.w, o.h, o.z or 10
	local wrap = frame(parent, { Name = o.name or "Button", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(o.x + w / 2, o.y + h / 2), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local sc = new("UIScale", { Scale = 1 }, wrap)
	local r = math.floor(h / 2)
	local d = frame(wrap, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.skyD, ZIndex = z })
	corner(d, r)
	local soft = frame(wrap, { Name = "Soft", Position = UDim2.fromOffset(4, 12), Size = UDim2.new(1, -8, 1, 0), BackgroundColor3 = C.navy, BackgroundTransparency = 0.9, ZIndex = z - 1 })
	corner(soft, r)
	local face = frame(wrap, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = z + 1 })
	corner(face, r)
	local g = grad(face, { C.skyL, C.sky, C.skyD }, 90, { 0, 0.5, 1 })
	local fst = stroke(face, 2, WHITE, 0.55)
	local gl = frame(face, { Name = "Gloss", Position = UDim2.fromOffset(math.floor(h * 0.3), 4), Size = UDim2.new(1, -math.floor(h * 0.6), 0.4, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, ZIndex = z + 2 })
	corner(gl, math.floor(h / 4))
	local shine = frame(face, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 3 })
	local shineG = fade(shine, { { 0, 1 }, { 0.4, 1 }, { 0.5, 0.45 }, { 0.6, 1 }, { 1, 1 } }, 20)
	shineG.Offset = Vector2.new(-1.3, 0)
	local iconW = 0
	local icon
	if o.icon then
		iconW = math.floor(h * 0.62)
		icon = img(face, o.icon, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(iconW, iconW), ZIndex = z + 4 })
	end
	local size = o.size or math.floor(h * 0.48)
	local t = text(face, { name = "Text", text = o.label or "", x = 0, y = -1, w = w, h = h, size = size, color = WHITE, z = z + 5 })
	local tStroke = stroke(t, 2.5, C.skyD)
	tStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	local b = hit(wrap, "Hit", z + 8)
	local api = { wrap = wrap, face = face, text = t, btn = b, scale = sc, icon = icon, enabled = true }
	local function layout()
		local tw = K.textW(t.Text, t.TextSize)
		local total = tw + (icon and (iconW + 8) or 0)
		local x0 = math.floor((w - total) / 2)
		if icon then icon.Position = UDim2.new(0, x0, 0.5, 0) end
		t.Size = UDim2.fromOffset(tw + 6, h)
		t.Position = UDim2.fromOffset(x0 + (icon and (iconW + 8) or 0) - 3, -1)
	end
	function api.set(s)
		t.Text = s
		WK.fit(t, size, 12, w - 30 - (icon and iconW + 8 or 0))
		layout()
	end
	function api.setLook(k)
		local L = LOOKS[k] or LOOKS.sky
		g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, L[1]), ColorSequenceKeypoint.new(0.5, L[2]), ColorSequenceKeypoint.new(1, L[3]) })
		d.BackgroundColor3 = L[4]
		tStroke.Color = L[5]
		if k == "white" then t.TextColor3 = C.navy tStroke.Transparency = 1 else t.TextColor3 = WHITE tStroke.Transparency = 0 end
		if k == "grey" then tStroke.Transparency = 0.25 end
		api.look = k
	end
	api.setLook(o.kind or "sky")
	api.set(o.label or "")
	local hov = false
	local function lift(on)
		hov = on
		tween(face, 0.14, { Position = UDim2.fromOffset(0, on and -3 or 0) }, Enum.EasingStyle.Quad)
	end
	local function sweep()
		if K.reduced() then return end
		shineG.Offset = Vector2.new(-1.3, 0)
		tween(shineG, 0.5, { Offset = Vector2.new(1.3, 0) }, Enum.EasingStyle.Quad)
	end
	api.sweep = sweep
	if not touchOnly then
		b.MouseEnter:Connect(function() lift(true) sweep() tween(sc, 0.14, { Scale = 1.04 }, Enum.EasingStyle.Back) end)
	end
	b.SelectionGained:Connect(function() lift(true) sweep() tween(sc, 0.14, { Scale = 1.04 }, Enum.EasingStyle.Back) end)
	b.SelectionLost:Connect(function() lift(false) tween(sc, 0.1, { Scale = 1 }) end)
	b.MouseLeave:Connect(function() lift(false) tween(sc, 0.1, { Scale = 1 }) tween(wrap, 0.12, { Size = UDim2.fromOffset(w, h) }) end)
	b.MouseButton1Down:Connect(function()
		tween(face, 0.05, { Position = UDim2.fromOffset(0, 4) })
		tween(wrap, 0.06, { Size = UDim2.fromOffset(w * 1.04, h * 0.88) }, Enum.EasingStyle.Quad)
	end)
	b.MouseButton1Up:Connect(function()
		tween(face, 0.14, { Position = UDim2.fromOffset(0, (hov and not touchOnly) and -3 or 0) }, Enum.EasingStyle.Back)
		tween(wrap, 0.24, { Size = UDim2.fromOffset(w, h) }, Enum.EasingStyle.Back)
	end)
	return api
end

-- hover / press feedback for any card-like slot (slot has a UIScale sc; b is its hit button)
function WK.press(b, sc, onHover)
	if not touchOnly then
		b.MouseEnter:Connect(function() tween(sc, 0.14, { Scale = 1.035 }, Enum.EasingStyle.Back) if onHover then onHover(true) end end)
		b.MouseLeave:Connect(function() tween(sc, 0.12, { Scale = 1 }) if onHover then onHover(false) end end)
	end
	b.SelectionGained:Connect(function() tween(sc, 0.14, { Scale = 1.035 }, Enum.EasingStyle.Back) if onHover then onHover(true) end end)
	b.SelectionLost:Connect(function() tween(sc, 0.12, { Scale = 1 }) if onHover then onHover(false) end end)
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.95 }) end)
	b.MouseButton1Up:Connect(function() tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back) end)
end

-- a soft rounded chip: icon + text
function WK.chip(parent, o)
	local f = frame(parent, { Name = o.name or "Chip", Position = UDim2.fromOffset(o.x, o.y), Size = UDim2.fromOffset(o.w, o.h), BackgroundColor3 = o.bg or C.goldT, ZIndex = o.z or 10 })
	corner(f, math.floor(o.h / 2))
	stroke(f, 1.5, o.line or tint(C.gold, 0.45))
	local ic
	if o.icon then ic = img(f, o.icon, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(o.h - 12, o.h - 12), ZIndex = (o.z or 10) + 1 }) end
	local t = text(f, { name = "Text", text = o.text or "", x = o.icon and (o.h - 2) or 0, y = 0, w = o.w - (o.icon and (o.h + 6) or 0), h = o.h, size = o.size or 20,
		color = o.color or C.goldInk, z = (o.z or 10) + 1 })
	return f, t, ic
end

-- ===== the shell: restyles a SopUI K.panel ctx into the white pearl look =====
-- o: title, sub, icon, accent (Color3), headerH (104), W, H (the K.panel design size), loops (WK.loops())
function WK.shell(ctx, o)
	local panel, pop = ctx.panel, ctx.pop
	local W, H = ctx.W, ctx.H
	local IW = W - 10
	local HH = o.headerH or 104
	local acc = o.accent or C.gold
	local L = o.loops
	panel.BackgroundColor3 = WHITE
	for _, c in ipairs(panel:GetChildren()) do
		if c:IsA("UIStroke") then c.Thickness = 2 c.Color = C.line end
		if c:IsA("UICorner") then c.CornerRadius = UDim.new(0, 30) end
	end
	local dpp = pop:FindFirstChild("PanelDrop")
	if dpp then dpp.BackgroundColor3 = C.navy dpp.BackgroundTransparency = 0.88 dpp.Position = UDim2.fromOffset(0, 12) local cc = dpp:FindFirstChildOfClass("UICorner") if cc then cc.CornerRadius = UDim.new(0, 36) end end
	for i, k in ipairs({ { 10, 0.95 }, { 22, 0.965 }, { 38, 0.978 } }) do
		local s = frame(pop, { Name = "SoftShadow" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 10 + i * 3), Size = UDim2.new(1, k[1] * 2, 1, k[1] * 2),
			BackgroundColor3 = C.navy, BackgroundTransparency = k[2], ZIndex = 1 })
		corner(s, 36 + k[1])
	end
	if ctx.title then ctx.title.Visible = false local td = ctx.title.Parent:FindFirstChild("TitleDrop") if td then td.Visible = false end end
	local oldX = pop:FindFirstChild("CloseX")
	if oldX then oldX.Visible = false end
	local oldIcon = pop:FindFirstChild("TitleIcon")
	if oldIcon then oldIcon.Visible = false end
	local tst = pop:FindFirstChild("Toast")
	if tst then tst.AnchorPoint = Vector2.new(0.5, 1) tst.Position = UDim2.new(0.5, 0, 0, -10) end
	local Z = 6
	-- header band: pearl gradient tinted by the accent, drifting bubbles, gold hairline
	-- (UICorner does not clip children: the band has its own rounded top + a square filler under it, same horizontal gradient)
	local header = frame(panel, { Name = "PearlHeader", Size = UDim2.new(1, 0, 0, HH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z - 2 })
	corner(header, 30)
	local hcols = { WHITE, tint(acc, 0.9), tint(acc, 0.78) }
	grad(header, hcols, 0, { 0, 0.55, 1 })
	local hfill = frame(panel, { Name = "PearlHeaderFill", Position = UDim2.fromOffset(0, HH - 34), Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = WHITE, ZIndex = Z - 2 })
	grad(hfill, hcols, 0, { 0, 0.55, 1 })
	if L then WK.bubbles(header, L, { x = IW * 0.42, y = 24, w = IW * 0.4, h = HH - 52 }, 7, WHITE, Z - 1, o.seed or 5) end
	-- a slow sheen that crosses the header once on open
	local sheen = frame(header, { Name = "Sheen", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z })
	local sheenG = fade(sheen, { { 0, 1 }, { 0.42, 1 }, { 0.5, 0.35 }, { 0.58, 1 }, { 1, 1 } }, 25)
	sheenG.Offset = Vector2.new(-1.4, 0)
	local hair = frame(panel, { Name = "GoldHairline", Position = UDim2.fromOffset(0, HH - 2), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = C.gold, ZIndex = Z })
	grad(hair, { C.goldL, C.gold, C.orange, C.gold, C.goldL }, 0)
	fade(hair, { { 0, 1 }, { 0.12, 0.1 }, { 0.88, 0.1 }, { 1, 1 } }, 0)
	-- medallion
	local MS = 78
	local med = frame(panel, { Name = "Medallion", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28 + MS / 2, HH / 2), Size = UDim2.fromOffset(MS, MS), ZIndex = Z + 1 })
	local medSc = new("UIScale", { Scale = 1 }, med)
	local ring = frame(med, { Name = "Ring", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
	corner(ring, 999)
	local rs = stroke(ring, 4, WHITE)
	grad(rs, { C.goldL, C.gold, C.orange }, 45)
	local inner = frame(med, { Name = "Inner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.82), BackgroundColor3 = WHITE, ZIndex = Z + 2 })
	corner(inner, 999)
	grad(inner, { tint(acc, 0.7), tint(acc, 0.88) }, 90)
	local icon
	if o.icon then
		icon = img(med, o.icon, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), Rotation = -6, ZIndex = Z + 3 })
		if L then
			if o.iconSpin then icon.Rotation = 0 L.add(icon, "Rotation", 0, 360, o.iconSpin, Enum.EasingStyle.Linear, false)
			else L.add(icon, "Rotation", -6, 6, 1.9, Enum.EasingStyle.Sine, true) end
		end
	end
	if L then
		local gsp = WK.sparkle(med, MS - 6, 8, 12, WHITE, Z + 4)
		L.add(gsp, "Rotation", 45, 225, 3.2, Enum.EasingStyle.Sine, true)
	end
	local tx = 28 + MS + 18
	local title = WK.etext(panel, { name = "Title", text = o.title or "", x = tx, y = math.floor(HH / 2) - 36, w = 520, h = 46, size = 40, color = C.navy, z = Z + 2,
		alignX = Enum.TextXAlignment.Left, emboss = WHITE, drop = 2 })
	local sub = text(panel, { name = "Sub", text = o.sub or "", x = tx + 2, y = math.floor(HH / 2) + 10, w = o.subW or 560, h = 24, size = 18, color = C.slate, z = Z + 2,
		alignX = Enum.TextXAlignment.Left })
	WK.fit(sub, 18, 13, o.subW or 560)
	-- X
	local xw = WK.closeX(panel, IW - 46, HH / 2, Z + 6, function() ctx.close() end, 54)
	local api = { header = header, HH = HH, IW = IW, IH = H - 10, title = title, sub = sub, medal = med, icon = icon, Z = Z, closeW = xw, accent = acc }
	-- intro motion, called from the view's onOpen: medallion pops, header sheen crosses, the body content rises
	function api.intro(bodyItems)
		if K.reduced() then return end
		medSc.Scale = 0.4
		tween(medSc, 0.42, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.05)
		sheenG.Offset = Vector2.new(-1.4, 0)
		tween(sheenG, 1.1, { Offset = Vector2.new(1.4, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, false, 0.12)
		api.home = api.home or {}
		for i, it in ipairs(bodyItems or {}) do
			api.home[it] = api.home[it] or it.Position
			local target = api.home[it]
			it.Position = target + UDim2.fromOffset(0, 26)
			tween(it, 0.36, { Position = target }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, 0.03 + (i - 1) * 0.045)
		end
	end
	return api
end

return WK
