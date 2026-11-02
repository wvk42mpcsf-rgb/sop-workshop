-- SOPLoadingScreen (v293, Tab, Oct 16 2026): the game's own loading screen. Replaces the old placeholder (V25 sun-rays
-- screen, kept Disabled in ServerStorage.SOPv293_Removed). Client only, ReplicatedFirst. Procedural UI only: no images,
-- no uploaded assets, no tips text.
--  * removes Roblox's default loading screen straight away
--  * sky gradient, sun, clouds, pillar silhouettes rising out of the water, big outlined SURVIVE ON PILLARS title
--  * progress = real (ContentProvider.RequestQueueSize + game:IsLoaded()) with a smooth fake floor so it never sits still;
--    shown as water rising up the hero pillar + a % and an animated "Loading" line with a spinner
--  * leaves after at least MIN_TIME once the game is loaded, never later than MAX_TIME; a Skip button after SKIP_AFTER
--  * every step is pcall'd: if anything goes wrong it fades out / is destroyed, it can never block the game
--  * sets the LocalPlayer attribute SOPLoading (true while shown, false after) and SOPLoadingDone = true when gone,
--    so later screens (the starter pick) can wait for it
local ReplicatedFirst = game:GetService("ReplicatedFirst")
pcall(function() ReplicatedFirst:RemoveDefaultLoadingScreen() end)

local MIN_TIME = 2      -- seconds on screen at least
local MAX_TIME = 15     -- hard cap: always gone by then
local SKIP_AFTER = 6    -- Skip button appears after this
local FADE_TIME = 0.5

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local okCP, ContentProvider = pcall(function() return game:GetService("ContentProvider") end)
if not okCP then ContentProvider = nil end

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end
for _, v in ipairs(pg:GetChildren()) do if v.Name == "SOPLoadingScreen" then v:Destroy() end end

local FONT = Enum.Font.FredokaOne
local WHITE, BLACK = Color3.fromRGB(255, 255, 255), Color3.fromRGB(20, 20, 28)
local gui, conn
local finished, destroyed = false, false
local fadeList = {} -- { obj, prop, base }

local function setFlag(k, v) pcall(function() player:SetAttribute(k, v) end) end

local function destroyNow()
	if destroyed then return end
	destroyed = true
	finished = true
	if conn then pcall(function() conn:Disconnect() end) conn = nil end
	if gui then pcall(function() gui:Destroy() end) end
	gui = nil
	setFlag("SOPLoading", false)
	setFlag("SOPLoadingDone", true)
end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function track(o, prop) table.insert(fadeList, { o, prop, o[prop] }) return o end
local function box(name, color, parent, z, corner)
	local f = new("Frame", { Name = name, BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 1 }, parent)
	track(f, "BackgroundTransparency")
	if corner then new("UICorner", { CornerRadius = corner }, f) end
	return f
end
local function label(name, text, color, parent, z)
	local t = new("TextLabel", { Name = name, Text = text, Font = FONT, TextColor3 = color, TextScaled = true,
		BackgroundTransparency = 1, ZIndex = z or 10 }, parent)
	track(t, "TextTransparency")
	return t
end
local function stroke(parent, color, thick)
	local s = new("UIStroke", { Color = color, Thickness = thick or 2, LineJoinMode = Enum.LineJoinMode.Round }, parent)
	track(s, "Transparency")
	return s
end
local function grad(parent, keys, rot)
	local kp = {}
	for _, k in ipairs(keys) do table.insert(kp, ColorSequenceKeypoint.new(k[1], k[2])) end
	return new("UIGradient", { Color = ColorSequence.new(kp), Rotation = rot or 90 }, parent)
end

-- ===================== build =====================
local P = {} -- named parts for layout/animation
local BG_PILLARS = { -- x (fraction of screen width), height (u), layer (1 far, 2 near)
	{ 0.06, 3.6, 2 }, { 0.15, 2.4, 1 }, { 0.24, 4.4, 1 }, { 0.33, 2.9, 2 }, { 0.41, 3.9, 1 },
	{ 0.60, 3.3, 1 }, { 0.68, 2.6, 2 }, { 0.77, 4.7, 1 }, { 0.86, 3.0, 1 }, { 0.95, 3.8, 2 },
}
local CLOUDS = { { 0.14, 0.17, 1.0 }, { 0.47, 0.09, 0.7 }, { 0.66, 0.30, 0.85 } }

local function build()
	gui = new("ScreenGui", { Name = "SOPLoadingScreen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	-- full-screen sky: covers the HUD and the lobby panels while it shows (everything else waits underneath)
	local root = box("Root", WHITE, gui, 1)
	root.Size = UDim2.fromScale(1, 1)
	root.Active = true
	grad(root, { { 0, Color3.fromRGB(38, 104, 206) }, { 0.55, Color3.fromRGB(104, 184, 244) }, { 1, Color3.fromRGB(196, 234, 255) } }, 90)
	P.root = root
	P.sunGlow = box("SunGlow", Color3.fromRGB(255, 244, 190), root, 2, UDim.new(0.5, 0))
	P.sunGlow.BackgroundTransparency = 0.7 fadeList[#fadeList][3] = 0.7
	P.sun = box("Sun", Color3.fromRGB(255, 222, 92), root, 3, UDim.new(0.5, 0))
	P.clouds = {}
	for i, c in ipairs(CLOUDS) do
		local holder = new("Frame", { Name = "Cloud" .. i, BackgroundTransparency = 1, ZIndex = 3 }, root)
		local parts = {}
		for j, spec in ipairs({ { 0, 0.35, 1, 0.65 }, { 0.16, 0, 0.42, 1 }, { 0.46, 0.12, 0.38, 0.88 } }) do
			local b = box("Puff" .. j, WHITE, holder, 4, UDim.new(0.5, 0))
			b.BackgroundTransparency = 0.12 fadeList[#fadeList][3] = 0.12
			b.Position = UDim2.fromScale(spec[1], spec[2]) b.Size = UDim2.fromScale(spec[3], spec[4])
			table.insert(parts, b)
		end
		table.insert(P.clouds, { holder = holder, spec = c })
	end
	-- pillar silhouettes (far layer lighter, near layer darker); bottoms sink into the water
	P.bg = {}
	for i, b in ipairs(BG_PILLARS) do
		local far = b[3] == 1
		local col = far and Color3.fromRGB(122, 168, 214) or Color3.fromRGB(58, 98, 158)
		local p = box("BgPillar" .. i, col, root, far and 5 or 6, UDim.new(0.12, 0))
		local cap = box("Cap", far and Color3.fromRGB(148, 190, 230) or Color3.fromRGB(80, 124, 184), p, far and 5 or 6, UDim.new(0.3, 0))
		cap.AnchorPoint = Vector2.new(0.5, 0)
		table.insert(P.bg, { frame = p, cap = cap, spec = b })
	end
	-- water
	local water = box("Water", WHITE, root, 20)
	grad(water, { { 0, Color3.fromRGB(64, 176, 232) }, { 1, Color3.fromRGB(20, 78, 162) } }, 90)
	P.water = water
	P.waterLine = box("WaterLine", WHITE, root, 21)
	P.waterLine.BackgroundTransparency = 0.25 fadeList[#fadeList][3] = 0.25
	P.foam = box("Foam", WHITE, root, 21, UDim.new(0.5, 0))
	P.foam.BackgroundTransparency = 0.55 fadeList[#fadeList][3] = 0.55
	-- hero pillar = the progress meter (white box, black outline like the rest of the game's UI)
	local hero = box("HeroPillar", WHITE, root, 12, UDim.new(0.14, 0))
	hero.ClipsDescendants = true
	P.heroStroke = stroke(hero, BLACK, 3)
	local fill = box("Fill", WHITE, hero, 13, UDim.new(0.14, 0))
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 0)
	grad(fill, { { 0, Color3.fromRGB(88, 204, 255) }, { 1, Color3.fromRGB(28, 112, 214) } }, 90)
	local wave = box("Wave", WHITE, fill, 14)
	wave.BackgroundTransparency = 0.3 fadeList[#fadeList][3] = 0.3
	wave.Size = UDim2.fromScale(1, 0.06)
	P.hero, P.fill, P.wave = hero, fill, wave
	local cap = box("HeroCap", WHITE, root, 15, UDim.new(0.3, 0))
	P.capStroke = stroke(cap, BLACK, 3)
	P.heroCap = cap
	-- title: chunky, thick black outline, a soft drop shadow
	P.titles = {}
	for i, t in ipairs({ { "SURVIVE ON", WHITE }, { "PILLARS", Color3.fromRGB(255, 214, 64) } }) do
		local sh = label("TitleShadow" .. i, t[1], BLACK, root, 30)
		sh.TextTransparency = 0.55 fadeList[#fadeList][3] = 0.55
		local l = label("Title" .. i, t[1], t[2], root, 31)
		local s = stroke(l, BLACK, 4)
		table.insert(P.titles, { label = l, shadow = sh, stroke = s })
	end
	P.pct = label("Percent", "0%", WHITE, root, 32)
	P.pct.TextXAlignment = Enum.TextXAlignment.Left
	P.pctStroke = stroke(P.pct, BLACK, 3)
	P.loading = label("LoadingText", "Loading", WHITE, root, 32)
	P.loading.TextXAlignment = Enum.TextXAlignment.Left
	P.loadingStroke = stroke(P.loading, BLACK, 2)
	-- spinner: 8 dots on a ring, the ring turns and the dots fade around it
	local spin = new("Frame", { Name = "Spinner", BackgroundTransparency = 1, ZIndex = 32 }, root)
	P.spin, P.dots = spin, {}
	for i = 1, 8 do
		local a = (i - 1) / 8 * math.pi * 2
		local d = box("Dot" .. i, WHITE, spin, 33, UDim.new(0.5, 0))
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Position = UDim2.fromScale(0.5 + 0.38 * math.cos(a), 0.5 + 0.38 * math.sin(a))
		d.Size = UDim2.fromScale(0.24, 0.24)
		d.BackgroundTransparency = (i - 1) / 9 fadeList[#fadeList][3] = (i - 1) / 9
		stroke(d, BLACK, 1.5)
		table.insert(P.dots, d)
	end
	-- Skip (appears after SKIP_AFTER)
	local skip = new("TextButton", { Name = "Skip", Text = "SKIP", Font = FONT, TextScaled = true, TextColor3 = BLACK,
		BackgroundColor3 = WHITE, BorderSizePixel = 0, AutoButtonColor = true, Visible = false, ZIndex = 40 }, root)
	track(skip, "BackgroundTransparency") track(skip, "TextTransparency")
	new("UICorner", { CornerRadius = UDim.new(0.3, 0) }, skip)
	P.skipStroke = stroke(skip, BLACK, 2.5)
	new("UIPadding", { PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0) }, skip)
	P.skip = skip
	new("UIAspectRatioConstraint", { AspectRatio = 2.6 }, skip)
	gui.Parent = pg
end

-- ===================== layout (all Scale, recomputed from the screen size) =====================
-- u = one "unit" of a 16:9 box fitted inside the screen, so the title / meter keep their shape from the smallest phone
-- to an ultrawide PC; sky, water and the pillar row always span the whole screen.
local VP = Vector2.new(1280, 720)
local function vpNow()
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize
	if v and v.X > 50 and v.Y > 50 then return v end
	return VP
end
local WATER_Y = 0.8
local function S(x, y, w, h) return UDim2.fromScale(x / VP.X, y / VP.Y), UDim2.fromScale(w / VP.X, h / VP.Y) end
local function place(o, x, y, w, h, ax, ay)
	o.AnchorPoint = Vector2.new(ax or 0, ay or 0)
	o.Position, o.Size = S(x, y, w, h)
end
-- Roblox caps scaled text at 100 px, so big text (the title on a PC) is laid out at <= 100 px and grown with a UIScale;
-- the outline is divided by the same scale so it stays the thickness asked for.
local function placeText(o, st, x, y, w, h, ax, ay, strokePx)
	local k = math.max(1, h * 0.92 / 100)
	local sc = o:FindFirstChildOfClass("UIScale") or new("UIScale", { Name = "UIScale" }, o)
	sc.Scale = k
	o.AnchorPoint = Vector2.new(ax or 0, ay or 0)
	o.Position, o.Size = S(x, y, w / k, h / k)
	if st then st.Thickness = math.max(1.5, strokePx) / k end
	return k
end
local function layout()
	VP = vpNow()
	local W, H = VP.X, VP.Y
	local u = math.min(W / 16, H / 9)
	local wy = H * WATER_Y
	P.u, P.wy = u, wy
	place(P.sunGlow, W * 0.82, H * 0.2, u * 2.7, u * 2.7, 0.5, 0.5)
	place(P.sun, W * 0.82, H * 0.2, u * 1.6, u * 1.6, 0.5, 0.5)
	for _, c in ipairs(P.clouds) do place(c.holder, W * c.spec[1], H * c.spec[2], u * 2.6 * c.spec[3], u * 1.0 * c.spec[3], 0.5, 0.5) end
	for _, b in ipairs(P.bg) do
		local s = b.spec
		local far = s[3] == 1
		local h = u * s[2] * (far and 0.85 or 1.1)
		local w = u * (far and 0.75 or 1.0)
		place(b.frame, W * s[1], wy + u * 0.3, w, h, 0.5, 1)
		b.cap.Position = UDim2.fromScale(0.5, 0)
		b.cap.Size = UDim2.fromScale(1.3, math.clamp(u * 0.28 / h, 0.03, 0.2))
	end
	place(P.water, 0, wy, W, H - wy)
	place(P.waterLine, 0, wy - math.max(2, u * 0.05), W, math.max(3, u * 0.08))
	place(P.foam, W * 0.5, wy, u * 3.2, math.max(3, u * 0.12), 0.5, 0.5)
	-- title
	local t1y, t2y = H * 0.13 + u * 0.1, H * 0.13 + u * 1.55
	local TT = { { t1y, u * 9.5, u * 1.0, 0.06 }, { t2y, u * 12.5, u * 1.85, 0.085 } }
	for i, t in ipairs(P.titles) do
		local d = TT[i]
		local sh = u * 0.09
		placeText(t.label, t.stroke, W / 2, d[1], d[2], d[3], 0.5, 0.5, math.max(2, u * d[4]))
		placeText(t.shadow, nil, W / 2 + sh, d[1] + sh * 1.2, d[2], d[3], 0.5, 0.5)
	end
	-- hero pillar (meter) rises out of the water below the title
	local top = t2y + u * 1.55
	local bottom = wy + u * 0.02
	local hw = u * 1.25
	place(P.hero, W / 2, bottom, hw, math.max(u, bottom - top), 0.5, 1)
	place(P.heroCap, W / 2, top - u * 0.12, hw * 1.36, u * 0.36, 0.5, 0)
	local th = math.max(2, u * 0.06)
	P.heroStroke.Thickness, P.capStroke.Thickness = th, th
	-- % to the right of the pillar, "Loading" + spinner on the water
	local midY = (top + wy) / 2
	placeText(P.pct, P.pctStroke, W / 2 + hw * 0.5 + u * 0.45, midY, u * 3.2, u * 1.05, 0, 0.5, math.max(2, u * 0.06))
	local ly = wy + (H - wy) * 0.52
	place(P.spin, W / 2 - u * 1.55, ly, u * 0.62, u * 0.62, 0.5, 0.5)
	placeText(P.loading, P.loadingStroke, W / 2 - u * 1.1, ly, u * 3.4, u * 0.55, 0, 0.5, math.max(1.5, u * 0.035))
	place(P.skip, W - u * 0.45, H - u * 0.4, u * 1.9, u * 0.73, 1, 1)
	P.skipStroke.Thickness = math.max(2, u * 0.04)
end

-- ===================== run =====================
local elapsed, shown, peak = 0, 0, 0
local fading, fadeT = false, 0
local function finish()
	if finished then return end
	finished = true
	fading = true
	fadeT = 0
	setFlag("SOPLoading", false)
	pcall(function() P.skip.Active = false end)
end

local function readProgress()
	local q = 0
	if ContentProvider then
		local ok, v = pcall(function() return ContentProvider.RequestQueueSize end)
		if ok and type(v) == "number" then q = v end
	end
	if q > peak then peak = q end
	local okL, loaded = pcall(function() return game:IsLoaded() end)
	loaded = okL and loaded == true
	local queuePart = peak > 0 and (1 - q / peak) or 1
	local real = (loaded and 0.5 or 0) + 0.5 * queuePart
	if not loaded then real = math.min(real, 0.85) end
	-- loaded and the request queue is empty (or still trickling after 8 s: streaming keeps it busy) = ready
	local ready = loaded and (q <= 0 or elapsed >= 8)
	return real, ready
end

local function step(dt)
	dt = math.clamp(tonumber(dt) or 1 / 60, 0, 0.25)
	elapsed += dt
	if fading then
		fadeT += dt
		local a = math.clamp(fadeT / FADE_TIME, 0, 1)
		for _, f in ipairs(fadeList) do
			pcall(function() f[1][f[2]] = f[3] + (1 - f[3]) * a end)
		end
		if a >= 1 then destroyNow() end
		return
	end
	local real, ready = readProgress()
	local floor = 0.9 * (1 - math.exp(-elapsed / 4)) -- fake floor: always creeping, never frozen
	local target = math.min(math.max(real, floor), 0.97)
	local rate = 3
	if ready and elapsed >= MIN_TIME then target, rate = 1, 7 end
	local nxt = shown + (target - shown) * math.min(1, dt * rate)
	if nxt > shown then shown = nxt end
	if ready and elapsed >= MIN_TIME and shown >= 0.995 then shown = 1 end
	P.fill.Size = UDim2.fromScale(1, shown)
	P.pct.Text = tostring(math.floor(shown * 100 + 0.0001)) .. "%"
	P.loading.Text = "Loading" .. string.rep(".", math.floor(elapsed / 0.4) % 4)
	P.spin.Rotation = (elapsed * 240) % 360
	for i, d in ipairs(P.dots) do d.BackgroundTransparency = ((i - 1) / 9 + elapsed * 1.5) % 1 * 0.85 end
	P.wave.Position = UDim2.fromScale(0, 0.012 * math.sin(elapsed * 4))
	local bob = math.sin(elapsed * 1.6) * (P.u or 40) * 0.03 / VP.Y
	P.waterLine.Position = UDim2.fromScale(0, (P.wy - math.max(2, (P.u or 40) * 0.05)) / VP.Y + bob)
	for _, c in ipairs(P.clouds) do
		local x = (c.spec[1] + elapsed * 0.006 * c.spec[3]) % 1.2 - 0.05
		c.holder.Position = UDim2.new(x, 0, c.holder.Position.Y.Scale, 0)
	end
	if elapsed >= SKIP_AFTER and not P.skip.Visible then P.skip.Visible = true end
	if (ready and elapsed >= MIN_TIME and shown >= 1) or elapsed >= MAX_TIME then finish() end
end

local okBuild, err = pcall(function()
	setFlag("SOPLoading", true)
	build()
	layout()
	P.skip.Activated:Connect(function() if elapsed >= SKIP_AFTER then finish() end end)
	local cam = workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() if not destroyed then pcall(layout) end end) end
	conn = RunService.Heartbeat:Connect(function(dt)
		if destroyed then return end
		local ok = pcall(step, dt)
		if not ok then
			if fading then destroyNow() else finish() end
		end
	end)
end)
if not okBuild then
	warn("[SOPLoadingScreen] " .. tostring(err))
	destroyNow()
	return
end
-- failsafe outside the frame loop: whatever happens, it is gone shortly after the cap
task.delay(MAX_TIME + FADE_TIME + 1.5, destroyNow)
