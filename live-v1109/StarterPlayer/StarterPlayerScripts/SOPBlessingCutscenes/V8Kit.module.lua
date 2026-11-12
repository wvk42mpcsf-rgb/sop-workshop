-- V8Kit (assistant, Nov 3 2026, cutscenes v8): pure helpers shared by every v8 scene. Uses only datatypes + W.new, so the same code runs in the
-- live client (via Neo3D) and in the offline harness that renders the mock. No services, no assets: only Roblox's BUILT-IN particle textures.
local K = {}
K.TEX = {
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
	glow = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	ring = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
	core = "rbxasset://textures/particles/explosion01_core_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	spark = "rbxasset://textures/particles/fire_sparks_main.dds",
	ffglow = "rbxasset://textures/particles/forcefield_glow_main.dds",
	vortex = "rbxasset://textures/particles/forcefield_vortex_main.dds",
	puff = "rbxasset://textures/particles/explosion01_smoke_main.dds",
}
function K.clamp01(x) if x < 0 then return 0 elseif x > 1 then return 1 end return x end
function K.lin(t, a, b) return K.clamp01((t - a) / (b - a)) end
function K.smooth(x) x = K.clamp01(x) return x * x * (3 - 2 * x) end
function K.out3(x) x = K.clamp01(x) return 1 - (1 - x) ^ 3 end
function K.in3(x) x = K.clamp01(x) return x ^ 3 end
function K.out5(x) x = K.clamp01(x) return 1 - (1 - x) ^ 5 end
function K.in5(x) x = K.clamp01(x) return x ^ 5 end
function K.outBack(x) x = K.clamp01(x) local c = 1.7 return 1 + (c + 1) * (x - 1) ^ 3 + c * (x - 1) ^ 2 end
function K.inOut(x) x = K.clamp01(x) if x < 0.5 then return 4 * x ^ 3 end return 1 - (-2 * x + 2) ^ 3 / 2 end
function K.lerp(a, b, x) return a + (b - a) * x end
function K.pulse(t, at, len) if t < at or t > at + len then return 0 end return 1 - (t - at) / len end
function K.win(t, a, b, fi, fo) -- 0..1 window [a,b] with fade in/out
	if t < a or t > b then return 0 end
	local x = 1
	if fi and fi > 0 then x = math.min(x, (t - a) / fi) end
	if fo and fo > 0 then x = math.min(x, (b - t) / fo) end
	return K.clamp01(x)
end
function K.hash(n) local s = math.sin(n * 127.1 + 311.7) * 43758.5453 return s - math.floor(s) end
function K.noise(t, seed)
	local i = math.floor(t) local f = t - i
	local a, b = K.hash(i + (seed or 0) * 57.3), K.hash(i + 1 + (seed or 0) * 57.3)
	f = f * f * (3 - 2 * f)
	return (a + (b - a) * f) * 2 - 1
end
function K.rgb(r, g, b) return Color3.fromRGB(r, g, b) end
function K.ns(list) -- { {t, v[, env]}, ... } or a number
	if type(list) == "number" then return NumberSequence.new(list) end
	local k = {}
	for _, v in ipairs(list) do table.insert(k, NumberSequenceKeypoint.new(v[1], v[2], v[3] or 0)) end
	return NumberSequence.new(k)
end
function K.cs(list) -- { {t, Color3}, ... } or a Color3
	if typeof(list) == "Color3" then return ColorSequence.new(list) end
	local k = {}
	for _, v in ipairs(list) do table.insert(k, ColorSequenceKeypoint.new(v[1], v[2])) end
	return ColorSequence.new(k)
end
function K.nr(a, b) return NumberRange.new(a, b or a) end

-- a Neon part (anchored, no collision, no shadow)
function K.part(W, props, parent)
	local base = { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, Size = Vector3.new(1, 1, 1), Color = Color3.new(1, 1, 1), Transparency = 0 }
	for k, v in pairs(props or {}) do base[k] = v end
	return W.new("Part", base, parent or W.world)
end
-- an invisible anchor part (emitters / attachments hang off it)
function K.anchor(W, cf, size, parent)
	return K.part(W, { Transparency = 1, Size = size or Vector3.new(0.2, 0.2, 0.2), CFrame = cf }, parent)
end
function K.emitter(W, parent, props)
	local base = { Texture = K.TEX.sparkle, LightEmission = 1, LightInfluence = 0, Rate = 0, Enabled = true }
	for k, v in pairs(props or {}) do base[k] = v end
	return W.new("ParticleEmitter", base, parent)
end
function K.attach(W, parent, cf) return W.new("Attachment", { CFrame = cf or CFrame.new() }, parent) end
function K.beam(W, a0, a1, props)
	local base = { Attachment0 = a0, Attachment1 = a1, LightEmission = 1, LightInfluence = 0, FaceCamera = true, Segments = 24,
		Width0 = 1, Width1 = 1, Color = ColorSequence.new(Color3.new(1, 1, 1)), Transparency = NumberSequence.new(0) }
	for k, v in pairs(props or {}) do base[k] = v end
	return W.new("Beam", base, a0.Parent)
end
-- a ring of n neon segments (a torus made of parts): r.set(cf, radius, thickness, transparency, color)
function K.ring(W, n, color, parent, material)
	local r = { parts = {}, n = n }
	for i = 1, n do
		r.parts[i] = K.part(W, { Color = color, Material = material or Enum.Material.Neon, Transparency = 1 }, parent)
	end
	function r.set(cf, radius, thick, transp, col, depth)
		local seg = 2 * math.pi * radius / n * 1.08
		for i, p in ipairs(r.parts) do
			local a = (i - 0.5) / n * 2 * math.pi
			p.CFrame = cf * CFrame.Angles(0, 0, a) * CFrame.new(0, radius, 0)
			p.Size = Vector3.new(math.max(seg, 0.05), math.max(thick, 0.05), math.max(depth or thick, 0.05))
			p.Transparency = transp
			if col then p.Color = col end
		end
	end
	function r.hide() for _, p in ipairs(r.parts) do p.Transparency = 1 end end
	return r
end
-- a gradient sky box (6 dark Neon walls, gradient top->bottom on the inner faces), radius r around cf
function K.sky(W, cf, r, top, bottom)
	local folder = W.new("Model", { Name = "SkyBox" }, W.world)
	local walls = {}
	local faces = { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1), Vector3.new(0, 1, 0), Vector3.new(0, -1, 0) }
	for i, d in ipairs(faces) do
		local c = cf.Position
		local up = (math.abs(d.Y) > 0.5) and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)
		local cap = (d.Y > 0.5 and top) or (d.Y < -0.5 and bottom) or nil
		local p = K.part(W, { Name = "SkyWall", Size = Vector3.new(r * 2 + 4, r * 2 + 4, 1), Color = cap or top:Lerp(bottom, 0.5),
			CFrame = CFrame.lookAt(c + d * r, c, up) }, folder)
		local sg = W.new("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(256, 256) }, p)
		local fr = W.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, sg)
		local g = nil
		if cap then fr.BackgroundColor3 = cap else g = W.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bottom) }, fr) end
		walls[i] = { p = p, fr = fr, g = g, cap = d.Y }
	end
	local sky = { folder = folder, walls = walls }
	function sky.set(t2, b2)
		for _, w in ipairs(walls) do
			if w.cap > 0.5 then w.fr.BackgroundColor3 = t2 w.p.Color = t2
			elseif w.cap < -0.5 then w.fr.BackgroundColor3 = b2 w.p.Color = b2
			else w.g.Color = ColorSequence.new(t2, b2) w.p.Color = t2:Lerp(b2, 0.5) end
		end
	end
	return sky
end
-- screen UI helpers (scale-based so every screen size gets the same layout)
function K.ui(W, class, props, parent)
	local base = { BackgroundTransparency = 1, BorderSizePixel = 0 }
	if class == "TextLabel" then base.TextScaled = false base.RichText = false end
	for k, v in pairs(props or {}) do base[k] = v end
	return W.new(class, base, parent or W.gui)
end
-- a crisp Sol's-style 4-point star on the screen layer: 2 long tapered bars (+2 short diagonal ones) and a soft sparkle glow
function K.star(W, z, parent)
	local s = { bars = {}, z = z or 20 }
	local holder = K.ui(W, "Frame", { Size = UDim2.fromScale(1, 1), ZIndex = s.z }, parent)
	s.holder = holder
	s.glow = K.ui(W, "ImageLabel", { Image = K.TEX.sparkle, AnchorPoint = Vector2.new(0.5, 0.5), ImageTransparency = 1, ZIndex = s.z }, holder)
	for i = 1, 8 do
		local b = K.ui(W, "Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = s.z + 1 }, holder)
		W.new("UIGradient", { Transparency = K.ns({ { 0, 1 }, { 0.42, 0.35 }, { 0.5, 0 }, { 0.58, 0.35 }, { 1, 1 } }) }, b)
		s.bars[i] = b
	end
	function s.set(cx, cy, size, rot, tr, col, glowCol)
		-- size in pixels (length of the long spikes)
		holder.Visible = tr < 0.999 and size > 0.5
		if not holder.Visible then return end
		for i, b in ipairs(s.bars) do
			local long = (i <= 2) and 1 or 0.45
			b.Position = UDim2.fromOffset(cx, cy)
			b.Size = UDim2.fromOffset(size * long, math.max(2, size * 0.035 * (i <= 2 and 1 or 0.8)))
			b.Rotation = rot + (i - 1) * 90 + (i > 2 and 45 or 0)
			b.BackgroundColor3 = col
			b.BackgroundTransparency = tr
		end
		s.glow.Position = UDim2.fromOffset(cx, cy)
		s.glow.Size = UDim2.fromOffset(size * 0.5, size * 0.5)
		s.glow.Rotation = rot
		s.glow.ImageColor3 = glowCol or col
		s.glow.ImageTransparency = math.min(1, tr + 0.15)
	end
	return s
end
-- Roblox caps TextSize at 100: big titles use TextSize <= 100 and a UIScale for the rest (same look on every screen size)
function K.textPx(W, label, px)
	px = math.max(1, math.floor(px + 0.5))
	local sc = label:FindFirstChildOfClass("UIScale")
	if px > 100 then
		if not sc then sc = W.new("UIScale", { Scale = 1 }, label) end
		label.TextSize = 100
		sc.Scale = px / 100
	else
		label.TextSize = px
		if sc then sc.Scale = 1 end
	end
end
-- ===== vector symbols + centred glow text (see the V8Sym notes) =====
K.V = (function()
-- V8Sym (assistant, Nov 3 2026): glowing vector line-art for the blessing symbols (the owner: open on the blessing's OWN symbol like the Chronos clock).
-- Pure GUI: each stroke segment = a thin core Frame + a wider soft glow Frame (UIGradient across its thickness). No images, no uploads.
-- A symbol = a list of strokes in unit coordinates (radius ~1, y up): { pts = {{x,y},...}, closed = bool, w = width scale }.
-- v.draw(sym, cx, cy, R, o) draws it at pixel centre (cx, cy) with radius R. o: prog (0..1 draw-on), col, core, tr, th (px), rot (deg),
-- explode (0..1, strokes fly outward), wob (px jitter), first/last (stroke range).
local V = {}

local function seg(v)
	v.n += 1
	local s = v.pool[v.n]
	if not s then
		s = {}
		s.glow = v.W.K.ui(v.W, "Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = v.z }, v.holder)
		v.W.new("UIGradient", { Rotation = 90, Transparency = v.W.K.ns({ { 0, 1 }, { 0.5, 0.25 }, { 1, 1 } }) }, s.glow)
		s.core = v.W.K.ui(v.W, "Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = v.z + 1 }, v.holder)
		v.pool[v.n] = s
	end
	return s
end

function V.new(W, z)
	local v = { W = W, z = z or 20, pool = {}, n = 0 }
	v.holder = W.K.ui(W, "Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = v.z })
	function v.begin() v.n = 0 end
	function v.line(x0, y0, x1, y1, th, col, core, tr, glowK)
		local dx, dy = x1 - x0, y1 - y0
		local len = math.sqrt(dx * dx + dy * dy)
		if len < 0.5 or tr >= 0.999 then return end
		-- strokes that pass under centred words fade out (readability; the words register their box each frame in v.W._masks)
		local ms = v.W._masks
		if ms then
			local mx0, my0 = (x0 + x1) / 2, (y0 + y1) / 2
			for _, m in pairs(ms) do
				if m.k > 0.01 and math.abs(mx0 - m.cx) < m.hw and math.abs(my0 - m.cy) < m.hh then tr = tr + (1 - tr) * 0.9 * m.k end
			end
			if tr >= 0.999 then return end
		end
		local s = seg(v)
		local ang = math.deg(math.atan2(dy, dx))
		local mx, my = (x0 + x1) / 2, (y0 + y1) / 2
		s.core.Visible = true s.glow.Visible = (glowK or 1) > 0.01
		s.core.Position = UDim2.fromOffset(mx, my)
		s.core.Size = UDim2.fromOffset(len + th * 0.5, math.max(1, th))
		s.core.Rotation = ang
		s.core.BackgroundColor3 = core
		s.core.BackgroundTransparency = tr
		s.glow.Position = UDim2.fromOffset(mx, my)
		s.glow.Size = UDim2.fromOffset(len + th * 3, th * 7)
		s.glow.Rotation = ang
		s.glow.BackgroundColor3 = col
		s.glow.BackgroundTransparency = math.min(1, tr + (1 - (glowK or 1)) * 0.8)
	end
	function v.flush()
		for i = v.n + 1, #v.pool do v.pool[i].core.Visible = false v.pool[i].glow.Visible = false end
	end
	-- draw a symbol
	function v.draw(sym, cx, cy, R, o)
		o = o or {}
		local prog = o.prog or 1
		local col = o.col or Color3.new(1, 0.6, 0.2)
		local core = o.core or Color3.new(1, 0.95, 0.85)
		local tr = o.tr or 0
		local th = o.th or math.max(1.5, R * 0.012)
		local rot = math.rad(o.rot or 0)
		local ex = o.explode or 0
		local wob = o.wob or 0
		local cr, sr = math.cos(rot), math.sin(rot)
		local N = #sym
		local first, last = o.first or 1, o.last or N
		local count = last - first + 1
		for k = first, last do
			local st = sym[k]
			local f = math.clamp(prog * count - (k - first), 0, 1)
			if f > 0 then
				local pts = st.pts
				local np = #pts
				local nseg = st.closed and np or (np - 1)
				local show = f * nseg
				-- explode: each stroke flies out from the centre along its own centroid direction, spinning
				local ox, oy, sa = 0, 0, 0
				if ex > 0 then
					local mx, my = 0, 0
					for _, p in ipairs(pts) do mx += p[1] my += p[2] end
					mx /= np my /= np
					local d = math.sqrt(mx * mx + my * my)
					local h = ((k * 7919) % 97) / 97
					if d < 0.05 then mx, my, d = math.cos(h * 6.28), math.sin(h * 6.28), 1 end
					ox, oy = mx / d * ex * (1.5 + h * 2.5), my / d * ex * (1.5 + h * 2.5)
					sa = ex * (h - 0.5) * 3
				end
				local cs, sn = math.cos(sa), math.sin(sa)
				local function P(i)
					local p = pts[((i - 1) % np) + 1]
					local x, y = p[1] * cs - p[2] * sn + ox, p[1] * sn + p[2] * cs + oy
					local X = (x * cr - y * sr) * R + cx
					local Y = -(x * sr + y * cr) * R + cy
					if wob > 0 then X += math.sin(k * 3.1 + i) * wob Y += math.cos(k * 2.3 + i) * wob end
					return X, Y
				end
				local w = (st.w or 1) * th
				for i = 1, math.ceil(show) do
					local x0, y0 = P(i)
					local x1, y1 = P(i + 1)
					local part = math.min(1, show - (i - 1))
					x1 = x0 + (x1 - x0) * part y1 = y0 + (y1 - y0) * part
					v.line(x0, y0, x1, y1, w, st.col or col, st.core or core, math.min(1, tr + (st.tr or 0)), o.glow)
				end
			end
		end
	end
	return v
end

-- geometry helpers (unit coordinates)
function V.circle(cx, cy, r, n, a0, a1)
	local pts = {}
	n = n or 40 a0 = a0 or 0 a1 = a1 or math.pi * 2
	local full = math.abs(a1 - a0) >= math.pi * 2 - 1e-6
	local m = full and n or n
	for i = 0, (full and n - 1 or n) do
		local a = a0 + (a1 - a0) * i / n
		pts[#pts + 1] = { cx + math.cos(a) * r, cy + math.sin(a) * r }
	end
	return { pts = pts, closed = full }
end
function V.poly(list, closed, w) return { pts = list, closed = closed or false, w = w } end
function V.mirror(st) local p = {} for i, q in ipairs(st.pts) do p[i] = { -q[1], q[2] } end return { pts = p, closed = st.closed, w = st.w, col = st.col, core = st.core } end
function V.ticks(r0, r1, n, w)
	local out = {}
	for i = 0, n - 1 do local a = i / n * math.pi * 2 out[#out + 1] = { pts = { { math.cos(a) * r0, math.sin(a) * r0 }, { math.cos(a) * r1, math.sin(a) * r1 } }, w = w } end
	return out
end
function V.add(dst, src) for _, s in ipairs(src) do dst[#dst + 1] = s end return dst end

-- centered text with a glow (Chronos style): returns t with set(text, px, tr, glowTr, graphemes)
function V.text(W, font, col, glowCol, z)
	local K = W.K
	local t = {}
	-- readability backing (the owner/ROOT-NOTE-7): a soft dark glow behind the words, so emblem strokes never cut through the text.
	-- 8 stacked pill-shaped frames (UICorner), each faint, sizes stepping out -> a soft elliptical falloff.
	t.back = {}
	for i = 1, 8 do
		local b = K.ui(W, "Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BorderSizePixel = 0,
			BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = (z or 30) - 1 })
		W.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b)
		t.back[i] = b
	end
	t.glow = K.ui(W, "TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.3), Text = "",
		TextColor3 = glowCol, TextTransparency = 1, FontFace = Font.new(font), TextWrapped = true, ZIndex = z or 30 })
	t.glowStroke = W.new("UIStroke", { Color = glowCol, Thickness = 8, Transparency = 1 }, t.glow)
	t.main = K.ui(W, "TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.3), Text = "",
		TextColor3 = col, TextTransparency = 1, FontFace = Font.new(font), TextWrapped = true, ZIndex = (z or 30) + 1 })
	t.stroke = W.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 1 }, t.main)
	function t.set(text, px, tr, graphemes, yScale)
		for _, L in ipairs({ t.glow, t.main }) do
			L.Text = text
			L.MaxVisibleGraphemes = graphemes or -1
			L.Position = UDim2.fromScale(0.5, yScale or 0.5)
			K.textPx(W, L, px)
		end
		local shown = text
		if graphemes and graphemes >= 0 then shown = string.sub(text, 1, utf8.offset(text, graphemes + 1) and (utf8.offset(text, graphemes + 1) - 1) or #text) end
		local n = math.max(utf8.len(text) or #text, 1)
		local tw = math.min(n * px * 0.56, W.vw and W.vw * 0.9 or n * px * 0.56)
		local vis = (utf8.len(shown) or 0) > 0 and (1 - tr) or 0
		for i, b in ipairs(t.back) do
			b.Position = UDim2.fromScale(0.5, yScale or 0.5)
			b.Size = UDim2.fromOffset(tw * (0.8 + 0.1 * i) + px * (0.6 + 0.2 * i), px * (1.1 + 0.22 * i))
			b.BackgroundTransparency = 1 - 0.15 * vis
		end
		W._masks = W._masks or {}
		W._masks[t] = { cx = (W.vw or 1280) * 0.5, cy = (W.vh or 720) * (yScale or 0.5), hw = tw * 0.5 + px * 0.5, hh = px * 0.8, k = vis }
		t.main.TextTransparency = tr
		t.stroke.Transparency = math.min(1, tr + 0.4)
		t.glow.TextTransparency = math.min(1, tr + 0.45)
		t.glowStroke.Transparency = math.min(1, tr + 0.55)
	end
	-- backing only (for a scene's own big title TextLabels): text sizes the glow, nothing is written
	function t.setBack(text, px, tr, yScale)
		local n = math.max(utf8.len(text) or #text, 1)
		local tw = math.min(n * px * 0.56, W.vw and W.vw * 0.9 or n * px * 0.56)
		local vis = 1 - math.clamp(tr, 0, 1)
		for i, b in ipairs(t.back) do
			b.Position = UDim2.fromScale(0.5, yScale or 0.5)
			b.Size = UDim2.fromOffset(tw * (0.8 + 0.1 * i) + px * (0.6 + 0.2 * i), px * (1.1 + 0.22 * i))
			b.BackgroundTransparency = 1 - 0.15 * vis
		end
		W._masks = W._masks or {}
		W._masks[t] = { cx = (W.vw or 1280) * 0.5, cy = (W.vh or 720) * (yScale or 0.5), hw = tw * 0.5 + px * 0.5, hh = px * 0.8, k = vis }
		t.main.TextTransparency = 1 t.stroke.Transparency = 1 t.glow.TextTransparency = 1 t.glowStroke.Transparency = 1
	end
	return t
end

return V

end)()
return K
