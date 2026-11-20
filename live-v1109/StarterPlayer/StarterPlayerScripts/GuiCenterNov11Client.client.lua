-- GuiCenterNov11Client (assistant, Nov 11 2026, task d36691c9) — the shared GUI centring / safe-area controller.
-- Switch: ReplicatedStorage.GuiCenterNov11 (BoolValue). false (or missing) = this script does nothing at all, and turning
-- it off live puts every object it touched back exactly where its own script placed it.
-- It watches the whole PlayerGui (every ScreenGui now and later, every top-level object, and the children of full-screen
-- holders) and applies the rules in files/game/GUI_CENTER_RULES.md with the engine's OWN measurements:
--   * a centred thing (AnchorPoint X 0.5 and drawn near the middle) is moved so what is DRAWN is centred on the screen
--     within 1 px (both axes when it is centred both ways);
--   * if it is bigger than the symmetric area (clear of the top bar, notch and home bar on both sides) it is scaled down
--     through its own UIScale (multiplied, never replaced) or one of ours;
--   * an edge thing that pokes into the notch / home bar / off the screen by a little is nudged back inside the safe area.
-- It never changes how a script positions its things: it keeps the owner's value and adds the correction on top, every
-- time the owner sets it (tweens included), so locked scripts' GUIs are fixed from outside without touching their code.
-- It measures only when something settles (just opened / screen size changed), at most a few times per screen size,
-- so it costs nothing per frame. Things that move every frame (world markers, crosshairs, drags) are left alone.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local GC = require(RS:WaitForChild("GuiCenter"))
local pg = player:WaitForChild("PlayerGui")

local function on() return GC.on() end
local SKIP = { "crosshair", "aim", "cutscene", "cinematic", "touchgui", "freecam", "chat", "bubble", "probe", "fade", "flash",
	"vignette", "blur", "damage", "marker", "indicator", "battlepass", "underwater", "killfeed", "transition", "loading", "dp_" }
local function skipGui(g)
	if g:GetAttribute("GuiCenterSkip") == true or g:GetAttribute("GuiCenterManaged") == true then return true end
	local n = string.lower(g.Name)
	for _, w in ipairs(SKIP) do if string.find(n, w, 1, true) then return true end end
	return false
end

local ST = setmetatable({}, { __mode = "k" }) -- [GuiObject] = state
local guis = setmetatable({}, { __mode = "k" })
local vpKey = ""
local function vkey() local v = GC.viewport() return string.format("%dx%d", v.X, v.Y) end

local function uiscaleOf(o)
	for _, c in ipairs(o:GetChildren()) do if c:IsA("UIScale") then return c end end
	return nil
end

local function applyPos(st)
	local o = st.o
	local want = st.base + UDim2.fromOffset(st.corr.X, st.corr.Y)
	st.applied = want
	if o.Position ~= want then o.Position = want end
end
local function applyScale(st)
	if not st.sc then return end
	local want = st.scBase * st.mult
	st.scApplied = want
	if math.abs(st.sc.Scale - want) > 1e-4 then st.sc.Scale = want end
end
local function restore(st)
	st.corr, st.mult = Vector2.new(0, 0), 1
	applyPos(st)
	if st.sc then
		if st.ownSc then st.sc:Destroy() st.sc = nil else applyScale(st) end
	end
end

local function settledFor(st, sec) return time() - (st.lastSet or 0) >= sec end

local measure
local function schedule(st, delay)
	if st.pending then return end
	st.pending = true
	task.delay(delay or 0.4, function() st.pending = false measure(st, 0) end)
end

local function visibleNow(o)
	local x = o
	while x and x ~= pg do
		if x:IsA("GuiObject") and not x.Visible then return false end
		if x:IsA("LayerCollector") then return x.Enabled end
		x = x.Parent
	end
	return false
end

local function parentScale(o)
	local p = o.Parent
	local k = 1
	while p and p:IsA("GuiObject") do local s = uiscaleOf(p) if s then k *= s.Scale end p = p.Parent end
	return k
end

function measure(st, tries)
	local o = st.o
	if not on() or st.dead or not o.Parent or not visibleNow(o) then return end
	local key = vkey()
	if st.key ~= key then st.key = key st.count = 0 end
	if st.count >= 4 then return end
	if not settledFor(st, 0.3) then
		if tries < 10 then task.delay(0.35, function() measure(st, tries + 1) end) end
		return
	end
	local b1 = GC.drawn(o, true, true)
	if not b1 then return end
	task.wait(0.12)
	if not o.Parent or not visibleNow(o) then return end
	local b = GC.drawn(o, true, true)
	if not b or math.abs(b.x0 - b1.x0) > 0.5 or math.abs(b.y0 - b1.y0) > 0.5 or math.abs(b.x1 - b1.x1) > 0.5 or math.abs(b.y1 - b1.y1) > 0.5 then
		if tries < 10 then task.delay(0.3, function() measure(st, tries + 1) end) end -- still animating
		return
	end
	local vp = GC.viewport()
	local w, h = b.x1 - b.x0, b.y1 - b.y0
	if w >= vp.X * 0.97 and h >= vp.Y * 0.97 then return end -- full-screen backdrop
	st.count += 1
	local a = GC.area()
	local cx, cy = (b.x0 + b.x1) / 2, (b.y0 + b.y1) / 2
	local ap = o.AnchorPoint
	local ps = o.Position
	-- centred by design: anchored at its middle, placed at the middle (scale 0.5) or by offset (scale 0), and drawn within
	-- a few px of the middle (things placed off-centre on purpose are further out than this and are left alone);
	-- vertically: within half a top bar of the middle (the usual bug: centred in the area under the top bar = 29 px low)
	local centX = ap.X == 0.5 and (ps.X.Scale == 0.5 or ps.X.Scale == 0) and w >= 40
		and math.abs(cx - vp.X / 2) <= math.max(10, math.min(24, vp.X * 0.025))
	local centY = centX and ap.Y == 0.5 and (ps.Y.Scale == 0.5 or ps.Y.Scale == 0)
		and math.abs(cy - vp.Y / 2) <= GC.topbar() / 2 + 6
	local k = 1 / math.max(0.05, parentScale(o))
	if centX then
		-- 1) too big for the symmetric area: scale down (centred things scale about their own centre)
		local f = 1
		if w > a.w + 1 then f = a.w / w end
		if centY and h > a.h + 1 then f = math.min(f, a.h / h) end
		if f < 0.995 and st.mult * f >= 0.5 then
			if not st.sc then
				st.sc = uiscaleOf(o)
				if not st.sc then
					local s = Instance.new("UIScale") s.Name = "GuiCenterFit" s.Scale = 1 s.Parent = o
					st.sc, st.ownSc = s, true
				end
				st.scBase = st.sc.Scale
				st.sc:GetPropertyChangedSignal("Scale"):Connect(function()
					if st.sc and math.abs(st.sc.Scale - (st.scApplied or -1)) > 1e-4 then
						st.scBase = st.sc.Scale
						if on() then applyScale(st) end
					end
				end)
			end
			st.mult *= f
			applyScale(st)
			st.count -= 1
			schedule(st, 0.15)
			return
		end
		-- 2) centre what is drawn
		local ex = cx - vp.X / 2
		local ey = centY and (cy - vp.Y / 2) or 0
		if math.abs(ex) >= 0.5 or math.abs(ey) >= 0.5 then
			st.corr = st.corr - Vector2.new(math.floor(ex * k + 0.5), math.floor(ey * k + 0.5))
			applyPos(st)
			schedule(st, 0.2)
		end
		return
	end
	-- 3) edge things: back inside the safe area when they poke out a little (drawers / slide-outs that are mostly
	-- off the screen on purpose are left alone)
	local s = GC.safe()
	local L, T, R, B = s.Left, 0, vp.X - s.Right, vp.Y - s.Bottom
	if w > R - L or h > B - T then return end
	local inX = math.min(b.x1, vp.X) - math.max(b.x0, 0)
	local inY = math.min(b.y1, vp.Y) - math.max(b.y0, 0)
	if inX < w * 0.75 or inY < h * 0.75 then return end
	local dx, dy = 0, 0
	if b.x0 < L - 0.5 then dx = L - b.x0 elseif b.x1 > R + 0.5 then dx = R - b.x1 end
	if b.y0 < T - 0.5 then dy = T - b.y0 elseif b.y1 > B + 0.5 then dy = B - b.y1 end
	if (dx ~= 0 or dy ~= 0) and math.abs(dx) <= 80 and math.abs(dy) <= 80 then
		st.corr = st.corr + Vector2.new(math.floor(dx * k + 0.5), math.floor(dy * k + 0.5))
		applyPos(st)
		schedule(st, 0.2)
	end
end

local function manage(o)
	if ST[o] or not o:IsA("GuiObject") then return end
	if o:GetAttribute("GuiCenterManaged") == true or o:GetAttribute("GuiCenterSkip") == true then return end
	local st = { o = o, base = o.Position, corr = Vector2.new(0, 0), mult = 1, count = 0, lastSet = time() }
	ST[o] = st
	o:GetPropertyChangedSignal("Position"):Connect(function()
		if o.Position == st.applied then return end
		st.base = o.Position -- the owner moved it: keep its value, re-add ours
		st.lastSet = time()
		if on() and (st.corr.X ~= 0 or st.corr.Y ~= 0) then applyPos(st) else st.applied = o.Position end
	end)
	o:GetPropertyChangedSignal("Visible"):Connect(function() if o.Visible then st.count = 0 schedule(st, 0.45) end end)
	o:GetPropertyChangedSignal("Size"):Connect(function() st.lastSet = time() end)
	o:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if st.count < 4 and not st.dead then schedule(st, 0.5) end end)
	o:GetAttributeChangedSignal("GuiCenterManaged"):Connect(function() if o:GetAttribute("GuiCenterManaged") == true then st.dead = true restore(st) end end)
	st.applied = o.Position
	schedule(st, 0.5)
end

local function hasLayout(p)
	return p:FindFirstChildOfClass("UIListLayout") ~= nil or p:FindFirstChildOfClass("UIGridLayout") ~= nil
		or p:FindFirstChildOfClass("UITableLayout") ~= nil or p:FindFirstChildOfClass("UIPageLayout") ~= nil
end
local function isHolder(o)
	-- a full-screen frame (a transparent holder, or a dim backdrop / click-catcher) that holds the real panels: look one
	-- level in (the backdrop itself is full-screen and is never moved)
	if not (o:IsA("Frame") or o:IsA("ImageLabel") or o:IsA("ImageButton") or o:IsA("TextButton") or o:IsA("CanvasGroup")) then return false end
	local s = o.Size
	return s.X.Scale >= 0.97 and s.Y.Scale >= 0.97 and math.abs(s.X.Offset) < 40 and math.abs(s.Y.Offset) < 40
end

local function watchChild(o)
	if not o:IsA("GuiObject") then return end
	if isHolder(o) then
		if hasLayout(o) then return end -- a layout places these itself
		for _, c in ipairs(o:GetChildren()) do manage(c) end
		o.ChildAdded:Connect(function(c) task.defer(manage, c) end)
		o:GetPropertyChangedSignal("Visible"):Connect(function() -- a backdrop opening = its panels opening
			if not o.Visible then return end
			for _, c in ipairs(o:GetChildren()) do local st = ST[c] if st then st.count = 0 schedule(st, 0.45) end end
		end)
	else
		manage(o)
	end
end

local function watchGui(g)
	if guis[g] or not g:IsA("ScreenGui") then return end
	guis[g] = true
	if skipGui(g) or hasLayout(g) then return end
	for _, c in ipairs(g:GetChildren()) do watchChild(c) end
	g.ChildAdded:Connect(function(c) task.defer(watchChild, c) end)
	g:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not g.Enabled then return end
		for _, c in ipairs(g:GetChildren()) do
			local st = ST[c]
			if st then st.count = 0 schedule(st, 0.45) end
			if isHolder(c) then for _, cc in ipairs(c:GetChildren()) do local s2 = ST[cc] if s2 then s2.count = 0 schedule(s2, 0.45) end end end
		end
	end)
end

local function remeasureAll()
	for _, st in pairs(ST) do st.count = 0 if not st.dead then schedule(st, 0.5) end end
end

local function start()
	for _, g in ipairs(pg:GetChildren()) do watchGui(g) end
	pg.ChildAdded:Connect(function(g) task.defer(watchGui, g) end)
	local cam = workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(remeasureAll) end
end

local started = false
local function startOnce() if not started then started = true start() end end
local flag = RS:FindFirstChild("GuiCenterNov11")
if flag and flag:IsA("BoolValue") then
	flag:GetPropertyChangedSignal("Value"):Connect(function()
		if flag.Value then startOnce() remeasureAll() else for _, st in pairs(ST) do restore(st) end end
	end)
end
if on() then startOnce() end -- switch off at join: nothing is hooked, nothing is touched
