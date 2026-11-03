-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedFirst.SOPLoadingScreen (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPLoadingScreen (v295, Tab, Oct 16 2026): the game's own loading screen, redesigned after the owner's phone test of v293
-- ("horrible"). Client only, ReplicatedFirst. Procedural UI only: no images, no uploaded assets, no tips text.
--  * removes Roblox's default loading screen straight away
--  * clean look: sky gradient, a few soft clouds, four flat-colour pillars (black outline, a light and a dark strip, a foam
--    ring at the waterline) rising out of the water at the sides, the big outlined SURVIVE ON / PILLARS logo in the middle, one white loading bar with a black outline under it
--    (the % sits inside the bar) and a small "Loading..." line. The middle of the screen is kept empty of clutter.
--  * sized from the REAL screen: the ScreenGui's own AbsoluteSize first, then the camera's ViewportSize, re-checked every
--    0.25 s (v293 laid out once from the camera, which on a phone can still report a placeholder size in ReplicatedFirst,
--    and then everything was stretched); round shapes carry an aspect lock so they can never squish
--  * progress = real (ContentProvider.RequestQueueSize + game:IsLoaded()) with a smooth fake floor so it never sits still
--  * leaves after at least MIN_TIME once the game is loaded, never later than MAX_TIME; a Skip button after SKIP_AFTER
--  * every step is pcall'd: if anything goes wrong it fades out / is destroyed, it can never block the game
--  * sets the LocalPlayer attribute SOPLoading (true while shown, false after) and SOPLoadingDone = true when gone,
--    so later screens (the starter pick) can wait for it
local ReplicatedFirst = game:GetService("ReplicatedFirst")
pcall(function() ReplicatedFirst:RemoveDefaultLoadingScreen() end)

local MIN_TIME = 2      -- seconds on screen at least
local MAX_TIME = 12     -- hard cap: always gone by then
local SKIP_AFTER = 5    -- Skip button appears after this
local FADE_TIME = 0.45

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
local YELLOW = Color3.fromRGB(255, 214, 64)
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
local function setBase(o, prop, v) o[prop] = v fadeList[#fadeList][3] = v end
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
local function stroke(parent, color, thick, border)
	local s = new("UIStroke", { Color = color, Thickness = thick or 2, LineJoinMode = Enum.LineJoinMode.Round }, parent)
	if border then s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border end
	track(s, "Transparency")
	return s
end
local function grad(parent, keys, rot)
	local kp = {}
	for _, k in ipairs(keys) do table.insert(kp, ColorSequenceKeypoint.new(k[1], k[2])) end
	return new("UIGradient", { Color = ColorSequence.new(kp), Rotation = rot or 90 }, parent)
end
local function round(o, ratio) new("UIAspectRatioConstraint", { AspectRatio = ratio or 1 }, o) end

-- ===================== build =====================
local P = {} -- named parts for layout/animation
-- side pillars: x (fraction of width), height (u), body colour, cap colour; the middle stays clear for the logo + bar
local PILLARS = {
	{ 0.07, 3.9, Color3.fromRGB(255, 120, 104), Color3.fromRGB(255, 160, 146) }, -- coral
	{ 0.19, 2.6, Color3.fromRGB(255, 200, 64), Color3.fromRGB(255, 226, 130) },  -- sunny
	{ 0.81, 2.9, Color3.fromRGB(84, 214, 156), Color3.fromRGB(150, 236, 196) },  -- mint
	{ 0.93, 4.2, Color3.fromRGB(168, 120, 255), Color3.fromRGB(204, 174, 255) }, -- grape
}
local CLOUDS = { { 0.16, 0.16, 1.0 }, { 0.52, 0.07, 0.75 }, { 0.80, 0.24, 0.9 } }

local function build()
	gui = new("ScreenGui", { Name = "SOPLoadingScreen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	-- full-screen sky: covers the HUD and the lobby panels while it shows (everything else waits underneath)
	local root = box("Root", WHITE, gui, 1)
	root.Size = UDim2.fromScale(1, 1)
	root.Active = true
	grad(root, { { 0, Color3.fromRGB(46, 120, 226) }, { 0.6, Color3.fromRGB(112, 190, 250) }, { 1, Color3.fromRGB(186, 230, 255) } }, 90)
	P.root = root
	P.clouds = {}
	for i, c in ipairs(CLOUDS) do
		local holder = new("Frame", { Name = "Cloud" .. i, BackgroundTransparency = 1, ZIndex = 3 }, root)
		round(holder, 2.6)
		for j, spec in ipairs({ { 0, 0.35, 1, 0.65 }, { 0.16, 0, 0.42, 1 }, { 0.46, 0.12, 0.38, 0.88 } }) do
			local b = box("Puff" .. j, WHITE, holder, 4, UDim.new(0.5, 0))
			setBase(b, "BackgroundTransparency", 0.18)
			b.Position = UDim2.fromScale(spec[1], spec[2]) b.Size = UDim2.fromScale(spec[3], spec[4])
		end
		table.insert(P.clouds, { holder = holder, spec = c })
	end
	-- pillars: flat colour, black outline, a lighter cap; they rise out of the water when the screen opens
	P.pillars = {}
	for i, s in ipairs(PILLARS) do
		local p = box("Pillar" .. i, s[3], root, 6, UDim.new(0, 6))
		local ps = stroke(p, BLACK, 3, true)
		local shine = box("Shine", WHITE, p, 7, UDim.new(0, 4)) -- light strip on the left = a bit of roundness
		setBase(shine, "BackgroundTransparency", 0.72)
		shine.Position = UDim2.fromScale(0.14, 0.04) shine.Size = UDim2.fromScale(0.14, 0.96)
		local shade = box("Shade", BLACK, p, 7, UDim.new(0, 4)) -- darker strip on the right
		setBase(shade, "BackgroundTransparency", 0.86)
		shade.Position = UDim2.fromScale(0.74, 0) shade.Size = UDim2.fromScale(0.26, 1)
		local cap = box("Cap", s[4], p, 8, UDim.new(0, 6))
		cap.AnchorPoint = Vector2.new(0.5, 0)
		local cs = stroke(cap, BLACK, 3, true)
		local ripple = box("Ripple" .. i, WHITE, root, 22, UDim.new(0.5, 0)) -- foam ring where the pillar meets the water
		setBase(ripple, "BackgroundTransparency", 0.45)
		table.insert(P.pillars, { frame = p, cap = cap, ripple = ripple, strokes = { ps, cs }, spec = s })
	end
	-- water
	local water = box("Water", WHITE, root, 20)
	grad(water, { { 0, Color3.fromRGB(56, 172, 240) }, { 1, Color3.fromRGB(16, 86, 186) } }, 90)
	P.water = water
	P.waterLine = box("WaterLine", WHITE, root, 21)
	setBase(P.waterLine, "BackgroundTransparency", 0.3)
	-- logo: chunky FredokaOne, thick black outline, soft drop shadow
	P.titles = {}
	for i, t in ipairs({ { "SURVIVE ON", WHITE }, { "PILLARS", YELLOW } }) do
		local sh = label("TitleShadow" .. i, t[1], BLACK, root, 30)
		setBase(sh, "TextTransparency", 0.6)
		local l = label("Title" .. i, t[1], t[2], root, 31)
		local s = stroke(l, BLACK, 4)
		table.insert(P.titles, { label = l, shadow = sh, stroke = s })
	end
	-- loading bar: white box, black outline (the game's UI style), blue fill, the % inside
	local bar = box("Bar", WHITE, root, 32, UDim.new(0.5, 0))
	P.barStroke = stroke(bar, BLACK, 3, true)
	local fill = box("Fill", WHITE, bar, 33, UDim.new(0.5, 0))
	fill.Size = UDim2.fromScale(0, 1)
	grad(fill, { { 0, Color3.fromRGB(70, 196, 255) }, { 1, Color3.fromRGB(24, 120, 232) } }, 0)
	local shine = box("Shine", WHITE, fill, 34, UDim.new(0.5, 0))
	setBase(shine, "BackgroundTransparency", 0.7)
	shine.Position = UDim2.fromScale(0.03, 0.14) shine.Size = UDim2.fromScale(0.94, 0.26)
	P.bar, P.fill = bar, fill
	P.pct = label("Percent", "0%", BLACK, bar, 36)
	P.pct.AnchorPoint = Vector2.new(0.5, 0.5)
	P.pct.Position = UDim2.fromScale(0.5, 0.5)
	P.pct.Size = UDim2.fromScale(0.5, 0.8)
	P.pctStroke = stroke(P.pct, WHITE, 2)
	P.loading = label("LoadingText", "Loading", WHITE, root, 32)
	P.loadingStroke = stroke(P.loading, BLACK, 2)
	-- Skip (appears after SKIP_AFTER)
	local skip = new("TextButton", { Name = "Skip", Text = "SKIP", Font = FONT, TextScaled = true, TextColor3 = BLACK,
		BackgroundColor3 = WHITE, BorderSizePixel = 0, AutoButtonColor = true, Visible = false, ZIndex = 40 }, root)
	track(skip, "BackgroundTransparency") track(skip, "TextTransparency")
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, skip)
	P.skipStroke = stroke(skip, BLACK, 3, true)
	new("UIPadding", { PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0) }, skip)
	P.skip = skip
	gui.Parent = pg
end

-- ===================== layout (all Scale, recomputed from the real screen size) =====================
-- u = one "unit" of a 16:9 box fitted inside the screen, so the logo / bar keep their shape from the smallest phone
-- to an ultrawide PC; sky, water and the pillars always span the whole screen.
local VP = Vector2.new(1280, 720)
local function okSize(v) return typeof(v) == "Vector2" and v.X > 50 and v.Y > 50 end
local function vpNow()
	local a
	pcall(function() a = gui and gui.AbsoluteSize end)
	if okSize(a) then return a end
	local v
	pcall(function() local cam = workspace.CurrentCamera v = cam and cam.ViewportSize end)
	if okSize(v) then return v end
	return VP
end
local WATER_Y = 0.8
local function S(x, y, w, h) return UDim2.fromScale(x / VP.X, y / VP.Y), UDim2.fromScale(w / VP.X, h / VP.Y) end
local function place(o, x, y, w, h, ax, ay)
	o.AnchorPoint = Vector2.new(ax or 0, ay or 0)
	o.Position, o.Size = S(x, y, w, h)
end
-- Roblox caps scaled text at 100 px, so big text (the logo on a PC) is laid out at <= 100 px and grown with a UIScale;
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
local L = {} -- laid-out pixel numbers the frame loop animates from
local function layout()
	VP = vpNow()
	local W, H = VP.X, VP.Y
	local u = math.min(W / 16, H / 9)
	local wy = H * WATER_Y
	L.u, L.wy, L.W, L.H = u, wy, W, H
	for _, c in ipairs(P.clouds) do place(c.holder, W * c.spec[1], H * c.spec[2], u * 2.6 * c.spec[3], u * 1.0 * c.spec[3], 0.5, 0.5) end
	local th = math.clamp(u * 0.07, 2, 5)
	L.pillars = {}
	for i, b in ipairs(P.pillars) do
		local s = b.spec
		local h, w = u * s[2], u * 1.3
		place(b.frame, W * s[1], wy + u * 0.4, w, h, 0.5, 1)
		b.cap.Position = UDim2.new(0.5, 0, 0, 0)
		b.cap.Size = UDim2.new(1, 0, 0, math.max(6, math.floor(u * 0.32)))
		for _, st in ipairs(b.strokes) do st.Thickness = th end
		L.pillars[i] = { x = W * s[1], y = wy + u * 0.4, h = h }
	end
	for _, b in ipairs(P.pillars) do place(b.ripple, W * b.spec[1], wy + u * 0.02, u * 1.75, math.max(4, u * 0.16), 0.5, 0.5) end
	place(P.water, 0, wy, W, H - wy)
	place(P.waterLine, 0, wy - math.max(2, u * 0.04), W, math.max(3, u * 0.08))
	-- logo
	local t1y, t2y = H * 0.24, H * 0.24 + u * 1.7
	local TT = { { t1y, u * 9.5, u * 1.05, 0.065 }, { t2y, u * 12.5, u * 2.3, 0.1 } }
	for i, t in ipairs(P.titles) do
		local d = TT[i]
		local sh = u * 0.08
		placeText(t.label, t.stroke, W / 2, d[1], d[2], d[3], 0.5, 0.5, math.max(2, u * d[4]))
		placeText(t.shadow, nil, W / 2 + sh, d[1] + sh * 1.2, d[2], d[3], 0.5, 0.5)
	end
	L.t1y, L.t2y = t1y, t2y
	-- bar between the logo and the water
	local bw = math.min(W * 0.5, u * 9)
	local bh = math.max(22, u * 0.7)
	local by = math.max(t2y + u * 1.6, wy - u * 1.35)
	place(P.bar, W / 2, by, bw, bh, 0.5, 0.5)
	P.barStroke.Thickness = th
	L.by, L.bh = by, bh
	P.pctStroke.Thickness = math.clamp(u * 0.035, 1.5, 3)
	placeText(P.loading, P.loadingStroke, W / 2, by + bh * 0.5 + u * 0.38, u * 5, u * 0.46, 0.5, 0.5, math.max(1.5, u * 0.035))
	-- Skip: bottom-right, clear of a phone's rounded corner
	local sw, sh2 = u * 1.9, math.max(30, u * 0.72)
	place(P.skip, W - math.max(u * 0.45, W * 0.055), H - math.max(u * 0.35, H * 0.05), sw, sh2, 1, 1)
	P.skipStroke.Thickness = th
end

-- ===================== run =====================
local elapsed, shown, peak = 0, 0, 0
local fading, fadeT = false, 0
local sizeCheck = 0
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
	-- loaded and the request queue is empty (or still trickling after 6 s: streaming keeps it busy) = ready
	local ready = loaded and (q <= 0 or elapsed >= 6)
	return real, ready
end

local function ease(a) a = math.clamp(a, 0, 1) return 1 - (1 - a) * (1 - a) * (1 - a) end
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
	-- the screen size can still change after the first frame (phone rotation, the real size arriving late): re-lay out
	sizeCheck += dt
	if sizeCheck >= 0.25 then
		sizeCheck = 0
		local v = vpNow()
		if math.abs(v.X - VP.X) > 1 or math.abs(v.Y - VP.Y) > 1 then layout() end
	end
	local real, ready = readProgress()
	local floor = 0.9 * (1 - math.exp(-elapsed / 3.5)) -- fake floor: always creeping, never frozen
	local target = math.min(math.max(real, floor), 0.97)
	local rate = 3
	if ready and elapsed >= MIN_TIME then target, rate = 1, 7 end
	local nxt = shown + (target - shown) * math.min(1, dt * rate)
	if nxt > shown then shown = nxt end
	if ready and elapsed >= MIN_TIME and shown >= 0.995 then shown = 1 end
	P.fill.Size = UDim2.fromScale(math.max(shown, 0.04), 1)
	P.fill.Visible = shown > 0.005
	P.pct.Text = tostring(math.floor(shown * 100 + 0.0001)) .. "%"
	P.loading.Text = "Loading" .. string.rep(".", math.floor(elapsed / 0.4) % 4)
	local u, H = L.u or 40, VP.Y
	-- pillars rise out of the water in the first 0.7 s, then bob gently
	for i, b in ipairs(P.pillars) do
		local d = L.pillars and L.pillars[i]
		if d then
			local rise = (1 - ease((elapsed - 0.08 * i) / 0.7)) * d.h
			local bob = math.sin(elapsed * 1.4 + i * 1.3) * u * 0.06
			b.frame.Position = UDim2.fromScale(d.x / VP.X, (d.y + rise + bob) / H)
		end
	end
	-- logo: a soft bob
	local lb = math.sin(elapsed * 1.8) * u * 0.05
	for i, t in ipairs(P.titles) do
		local y = (i == 1 and L.t1y or L.t2y)
		if y then
			t.label.Position = UDim2.fromScale(0.5, (y + lb) / H)
			t.shadow.Position = UDim2.new(t.shadow.Position.X.Scale, 0, (y + lb + u * 0.096) / H, 0)
		end
	end
	local wl = math.sin(elapsed * 1.6) * u * 0.03
	P.waterLine.Position = UDim2.fromScale(0, (L.wy - math.max(2, u * 0.04) + wl) / H)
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
