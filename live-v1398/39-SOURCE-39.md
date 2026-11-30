# v1398 source pack 39

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0445-part-1

Path: `StarterPlayer/StarterPlayerScripts/GuiCenterNov11Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `cb83a0e72aa6e9fd394641d1125b165950013b40787dc45717af7bb8ca1ca42b`.

````lua
-- GuiCenterNov11Client (Tab, Nov 11 2026, task d36691c9) — the shared GUI centring / safe-area controller.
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
````

## s0446-part-1

Path: `StarterPlayer/StarterPlayerScripts/HotPotatoClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `1b90337046815e1b4472eafb332ce40536aed1aa62a5798b2d1a307ae15aae13`.

````lua
-- HotPotatoClient (Tab, SOP Test, Oct 23 2026): the "you have the bomb" banner for Hot Potato's Bomb Pass blessing.
-- Shows while YOUR character holds a lit bomb (attribute HPBombUntil = server time it blows, set by HotPotatoServer): the seconds
-- left and what to do (a Hot Potato throws it with the blessing button; anyone else passes it by running into someone).
-- Read-only: no remotes, no gameplay. ROLLBACK: Disabled = true.
-- v427: during a Chronos freeze the fuse waits, so the banner shows the paused seconds (HPBombLeft, set by HotPotatoServer).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "HotPotatoHint" gui.ResetOnSpawn = false gui.IgnoreGuiInset = true gui.DisplayOrder = 6
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local box = Instance.new("Frame")
box.Name = "Box" box.AnchorPoint = Vector2.new(0.5, 0.5) box.Position = UDim2.new(0.5, 0, 0.27, 0)
box.Size = UDim2.new(0, 330, 0, 78) box.BackgroundColor3 = Color3.fromRGB(43, 45, 66) box.BackgroundTransparency = 0.08 box.Visible = false
box.Parent = gui
local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(0, 16) corner.Parent = box
local stroke = Instance.new("UIStroke") stroke.Color = Color3.fromRGB(217, 4, 41) stroke.Thickness = 3 stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border stroke.Parent = box
local scale = Instance.new("UIScale") scale.Parent = box
local num = Instance.new("TextLabel")
num.Name = "Num" num.BackgroundTransparency = 1 num.Size = UDim2.new(0, 70, 1, -12) num.Position = UDim2.new(0, 8, 0, 6)
num.Font = Enum.Font.FredokaOne num.TextScaled = true num.TextColor3 = Color3.fromRGB(255, 209, 102) num.Text = "8" num.Parent = box
local title = Instance.new("TextLabel")
title.Name = "Title" title.BackgroundTransparency = 1 title.Size = UDim2.new(1, -92, 0, 34) title.Position = UDim2.new(0, 84, 0, 8)
title.Font = Enum.Font.FredokaOne title.TextScaled = true title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 255, 255) title.Text = "YOU HAVE THE BOMB!" title.Parent = box
local sub = Instance.new("TextLabel")
sub.Name = "Sub" sub.BackgroundTransparency = 1 sub.Size = UDim2.new(1, -92, 0, 24) sub.Position = UDim2.new(0, 84, 0, 44)
sub.Font = Enum.Font.FredokaOne sub.TextScaled = true sub.TextXAlignment = Enum.TextXAlignment.Left
sub.TextColor3 = Color3.fromRGB(255, 209, 102) sub.Text = "" sub.Parent = box
gui.Parent = pg

local function reduced() return player:GetAttribute("ReducedMotion") == true end
local function flashing() return not reduced() and player:GetAttribute("ScreenFlash") ~= false end
local function motionTween(object, info, props)
	if reduced() then return { Play = function() for k, v in pairs(props) do object[k] = v end end } end
	return TweenService:Create(object, info, props)
end
local function hintText(own)
	if player:GetAttribute("CurrentKit") == "Hot Potato" then
		if UIS.TouchEnabled and not UIS.KeyboardEnabled then return "Tap BLESSING to throw it!" end
		if UIS.GamepadEnabled and not UIS.KeyboardEnabled then return "Use your blessing to throw it!" end
		return "Press Q to throw it!"
	end
	return "Run into someone to pass it!"
end
local shownN = -1
RunService.RenderStepped:Connect(function()
	local char = player.Character
	local untilT = char and char:GetAttribute("HPBombUntil")
	if type(untilT) ~= "number" or player:GetAttribute("InRound") ~= true then
		if box.Visible then box.Visible = false end
		shownN = -1
		return
	end
	local paused = char:GetAttribute("HPBombLeft") -- v427
	local left = type(paused) == "number" and paused or (untilT - workspace:GetServerTimeNow())
	local n = math.max(0, math.ceil(left))
	if not box.Visible then
		box.Visible = true
		scale.Scale = 0.6
		motionTween(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	if n ~= shownN then
		shownN = n
		num.Text = tostring(n)
		num.TextColor3 = n > 5 and Color3.fromRGB(255, 209, 102) or (n > 2 and Color3.fromRGB(255, 140, 40) or Color3.fromRGB(255, 80, 80))
		sub.Text = hintText(char:GetAttribute("HPBombOwn"))
		if n <= 3 then
			scale.Scale = 1.12
			motionTween(scale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	stroke.Color = (flashing() and n <= 3 and (os.clock() * 4) % 1 < 0.5) and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(217, 4, 41)
end)
````

## s0447-part-1

Path: `StarterPlayer/StarterPlayerScripts/HotPotatoFX.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `b0d72843ba99952a0fc2fc663657df38e3ee64ed6fc7eea1762bbdbfce6d432a`.

````lua
-- HotPotatoFX (task 1bcaddee, Oct 23 2026, VFX pass): the Hot Potato blast's screen shake + orange flash for players close by.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("HotPotatoFX", 30)
if not ev then return end
local function __sopMotionOff() -- v97x (Tab bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function shake(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "HPBoomShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 2, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m * 0.5)) end
	end)
end
ev.OnClientEvent:Connect(function(what, pos)
	if what ~= "boom" or typeof(pos) ~= "Vector3" then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	local d = root and (root.Position - pos).Magnitude or (cam and (cam.CFrame.Position - pos).Magnitude) or 999
	if d > 70 then return end
	local k = math.clamp(1 - d / 70, 0.15, 1)
	shake(3.2 * k, 0.45)
	if d < 30 and player:GetAttribute("ScreenFlash") ~= false then -- v97x: Settings > Screen Flash off = no orange screen flash
		local cc = Instance.new("ColorCorrectionEffect") cc.Name = "HPBoomFlash" cc.TintColor = Color3.fromRGB(255, 200, 150) cc.Brightness = 0.25 * k cc.Parent = Lighting
		TweenService:Create(cc, TweenInfo.new(0.35), { Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
		task.delay(0.4, function() cc:Destroy() end)
	end
end)
````

## s0448-part-1

Path: `StarterPlayer/StarterPlayerScripts/HotPotatoHUD.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `451cbc640172051e5eb3eab04b15b5ce93f3a8bf73c43bc9f1e29c2f48dad012`.

````lua
-- HotPotatoHUD (task d4ad5080, Oct 23 2026; the owner 3:46 PM: "improve Hot Potato's blessing UI"). Looks only, read-only (no remotes).
-- 1) Over every bomb holder's head (players and bots), seen by everyone: a big ticking fuse tag - bomb, seconds left, a fuse bar
--    that burns down, yellow -> orange -> red, pulsing and flashing red in the last 3 s.
-- 2) A side card on everyone's screen while a bomb is live: who has it ("YOU have the bomb!" / "<name> has the bomb") and the
--    seconds, red pulse near the boom.
-- 3) The holder's own screen edges pulse red in the last 3 s.
-- 4) For a Hot Potato: a target reticle on the nearest player/bot within throw range (KitAbilities range, 65 studs since Nov 9) so you know who the bomb will go
--    to (and "OUT OF RANGE" when nobody is close and you hold a bomb).
-- Reads the attributes HotPotatoServer already sets (HPBombUntil, HPBombLeft on the holder's model). The locked blessing button
-- (KitAbilityUI / SOPActionHUD) and HotPotatoClient's banner are untouched.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local function reduced() return player:GetAttribute("ReducedMotion") == true end
local function flashing() return not reduced() and player:GetAttribute("ScreenFlash") ~= false end
local function motionTween(object, info, props)
	if reduced() then return { Play = function() for k, v in pairs(props) do object[k] = v end end } end
	return TweenService:Create(object, info, props)
end
local RANGE, FUSE = 15, 8
pcall(function() local KA = require(RS:WaitForChild("KitAbilities", 10)) local d = KA["Hot Potato"] if d then RANGE = d.range or RANGE FUSE = d.fuse or FUSE end end)
local PLATE, PLATE2 = Color3.fromRGB(27, 34, 50), Color3.fromRGB(18, 22, 30)
local YEL, ORA, RED = Color3.fromRGB(255, 209, 102), Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 70, 70)
local function heat(left) return left > 5 and YEL or (left > 2.5 and ORA or RED) end
local function secondsLeft(m)
	local paused = m:GetAttribute("HPBombLeft")
	if type(paused) == "number" then return paused end
	local u = m:GetAttribute("HPBombUntil")
	if type(u) ~= "number" then return nil end
	return math.max(0, u - workspace:GetServerTimeNow())
end

-- ===== 1) over-head fuse tags =====
local tags = {} -- [Model] = { bb, num, bar, fill }
local function makeTag(m)
	local head = m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")
	if not head then return nil end
	local bb = Instance.new("BillboardGui") bb.Name = "HPFuseTag" bb.Adornee = head bb.AlwaysOnTop = true bb.LightInfluence = 0
	bb.Size = UDim2.fromOffset(120, 64) bb.StudsOffset = Vector3.new(0, 4.2, 0) bb.MaxDistance = 260 bb.ResetOnSpawn = false bb.Parent = pg
	local plate = Instance.new("Frame") plate.Size = UDim2.fromScale(1, 0.72) plate.BackgroundColor3 = PLATE plate.BackgroundTransparency = 0.05 plate.Parent = bb
	local plateCorner = Instance.new("UICorner") plateCorner.CornerRadius = UDim.new(0, 12) plateCorner.Parent = plate
	local st = Instance.new("UIStroke") st.Color = YEL st.Thickness = 3 st.Parent = plate
	local grad = Instance.new("UIGradient") grad.Color = ColorSequence.new(PLATE, PLATE2) grad.Rotation = 90 grad.Parent = plate
	local icon = Instance.new("TextLabel") icon.BackgroundTransparency = 1 icon.Size = UDim2.fromScale(0.42, 1) icon.Text = "💣" icon.TextScaled = true icon.Font = Enum.Font.FredokaOne icon.Parent = plate
	local num = Instance.new("TextLabel") num.BackgroundTransparency = 1 num.Position = UDim2.fromScale(0.42, 0) num.Size = UDim2.fromScale(0.56, 1)
	num.Font = Enum.Font.FredokaOne num.TextScaled = true num.TextColor3 = YEL num.Text = "8" num.Parent = plate
	local ns = Instance.new("UIStroke") ns.Color = Color3.fromRGB(10, 10, 14) ns.Thickness = 2 ns.Parent = num
	local bar = Instance.new("Frame") bar.Position = UDim2.fromScale(0.06, 0.8) bar.Size = UDim2.fromScale(0.88, 0.16) bar.BackgroundColor3 = PLATE2 bar.Parent = bb
	local barCorner = Instance.new("UICorner") barCorner.CornerRadius = UDim.new(1, 0) barCorner.Parent = bar
	local fill = Instance.new("Frame") fill.Size = UDim2.fromScale(1, 1) fill.BackgroundColor3 = YEL fill.Parent = bar
	local fillCorner = Instance.new("UICorner") fillCorner.CornerRadius = UDim.new(1, 0) fillCorner.Parent = fill
	local spark = Instance.new("TextLabel") spark.BackgroundTransparency = 1 spark.AnchorPoint = Vector2.new(0.5, 0.5) spark.Size = UDim2.fromOffset(18, 18)
	spark.Position = UDim2.fromScale(1, 0.5) spark.Text = "✦" spark.TextScaled = true spark.TextColor3 = Color3.fromRGB(255, 240, 180) spark.Font = Enum.Font.FredokaOne spark.Parent = fill
	local sc = Instance.new("UIScale") sc.Parent = bb
	return { bb = bb, num = num, fill = fill, stroke = st, scale = sc, spark = spark, shown = -1 }
end
local function holders()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do local c = p.Character if c and type(c:GetAttribute("HPBombUntil")) == "number" then table.insert(out, { m = c, p = p }) end end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") and type(b:GetAttribute("HPBombUntil")) == "number" then table.insert(out, { m = b }) end end end
	return out
end

-- ===== 2) side card + 3) red edges =====
local gui = Instance.new("ScreenGui") gui.Name = "HotPotatoHUD" gui.ResetOnSpawn = false gui.IgnoreGuiInset = true gui.DisplayOrder = 5 gui.Parent = pg
local card = Instance.new("Frame") card.Name = "BombCard" card.AnchorPoint = Vector2.new(0, 0.5) card.Position = UDim2.new(0, 14, 0.52, 0)
-- Nov 2 2026 (overnight job B, lane gui2b; the owner Nov 1: every GUI in the Shop GUI's colour scheme): the side card is the Shop's
-- white face + ink outline now, navy words; the seconds keep their yellow -> orange -> red heat with an ink outline. Look only.
card.Size = UDim2.fromOffset(250, 62) card.BackgroundColor3 = Color3.new(1, 1, 1) card.Visible = false card.Parent = gui
local cardCorner = Instance.new("UICorner") cardCorner.CornerRadius = UDim.new(0, 14) cardCorner.Parent = card
local cst = Instance.new("UIStroke") cst.Color = Color3.fromRGB(21, 19, 31) cst.Thickness = 3.5 cst.Parent = card
local cg = Instance.new("UIGradient") cg.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 233, 222)) cg.Rotation = 90 cg.Parent = card
local accent = Instance.new("Frame") accent.Size = UDim2.new(0, 6, 1, -16) accent.Position = UDim2.fromOffset(8, 8) accent.BackgroundColor3 = YEL accent.BorderSizePixel = 0 accent.Parent = card
local accentCorner = Instance.new("UICorner") accentCorner.CornerRadius = UDim.new(1, 0) accentCorner.Parent = accent
local cIcon = Instance.new("TextLabel") cIcon.BackgroundTransparency = 1 cIcon.Position = UDim2.fromOffset(20, 6) cIcon.Size = UDim2.fromOffset(50, 50) cIcon.Text = "💣" cIcon.TextScaled = true cIcon.Font = Enum.Font.FredokaOne cIcon.Parent = card
local cWho = Instance.new("TextLabel") cWho.BackgroundTransparency = 1 cWho.Position = UDim2.fromOffset(74, 8) cWho.Size = UDim2.new(1, -140, 0, 26)
cWho.Font = Enum.Font.FredokaOne cWho.TextScaled = true cWho.TextXAlignment = Enum.TextXAlignment.Left cWho.TextColor3 = Color3.fromRGB(27, 31, 59) cWho.Text = "" cWho.Parent = card
local cSub = Instance.new("TextLabel") cSub.BackgroundTransparency = 1 cSub.Position = UDim2.fromOffset(74, 34) cSub.Size = UDim2.new(1, -140, 0, 20)
cSub.Font = Enum.Font.FredokaOne cSub.TextScaled = true cSub.TextXAlignment = Enum.TextXAlignment.Left cSub.TextColor3 = Color3.fromRGB(107, 112, 144) cSub.Text = "" cSub.Parent = card
local cNum = Instance.new("TextLabel") cNum.BackgroundTransparency = 1 cNum.AnchorPoint = Vector2.new(1, 0) cNum.Position = UDim2.new(1, -10, 0, 6) cNum.Size = UDim2.fromOffset(54, 50)
cNum.Font = Enum.Font.FredokaOne cNum.TextScaled = true cNum.TextColor3 = YEL cNum.Text = "" cNum.Parent = card
do local ns = Instance.new("UIStroke") ns.Color = Color3.fromRGB(21, 19, 31) ns.Thickness = 2.5 ns.Parent = cNum end
local cScale = Instance.new("UIScale") cScale.Parent = card
local edges = {}
for i, spec in ipairs({ { UDim2.new(1, 0, 0, 90), UDim2.new(0, 0, 0, 0), 90 }, { UDim2.new(1, 0, 0, 90), UDim2.new(0, 0, 1, -90), -90 }, { UDim2.new(0, 90, 1, 0), UDim2.new(0, 0, 0, 0), 0 }, { UDim2.new(0, 90, 1, 0), UDim2.new(1, -90, 0, 0), 180 } }) do
	local f = Instance.new("Frame") f.Size = spec[1] f.Position = spec[2] f.BackgroundColor3 = RED f.BorderSizePixel = 0 f.BackgroundTransparency = 1 f.Parent = gui
	local g = Instance.new("UIGradient") g.Rotation = spec[3] g.Transparency = NumberSequence.new(0, 1) g.Parent = f
	edges[i] = f
end
local function compact() local cam = workspace.CurrentCamera return cam and cam.ViewportSize.X < 700 end

-- ===== 4) target reticle =====
local ring = Instance.new("Part") ring.Name = "HPReticle" ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
ring.Shape = Enum.PartType.Cylinder ring.Material = Enum.Material.Neon ring.Color = ORA ring.Size = Vector3.new(0.15, 7, 7) ring.Transparency = 1
local hole = Instance.new("Part") hole.Name = "HPReticleIn" hole.Anchored = true hole.CanCollide = false hole.CanQuery = false hole.CanTouch = false hole.CastShadow = false
hole.Shape = Enum.PartType.Cylinder hole.Material = Enum.Material.SmoothPlastic hole.Color = PLATE2 hole.Size = Vector3.new(0.17, 5.6, 5.6) hole.Transparency = 1
local rbb = Instance.new("BillboardGui") rbb.Name = "HPTargetTag" rbb.AlwaysOnTop = true rbb.Size = UDim2.fromOffset(110, 30) rbb.StudsOffset = Vector3.new(0, 3.2, 0) rbb.Enabled = false
local rt = Instance.new("TextLabel") rt.Size = UDim2.fromScale(1, 1) rt.BackgroundColor3 = PLATE rt.BackgroundTransparency = 0.1 rt.Font = Enum.Font.FredokaOne rt.TextScaled = true rt.TextColor3 = ORA rt.Text = "🎯 TARGET" rt.Parent = rbb
local rtCorner = Instance.new("UICorner") rtCorner.CornerRadius = UDim.new(0, 8) rtCorner.Parent = rt
local function placeReticle() if not ring.Parent then local f = workspace:FindFirstChild("HPLocal") or Instance.new("Folder") f.Name = "HPLocal" f.Parent = workspace ring.Parent = f hole.Parent = f end if not rbb.Parent then rbb.Parent = pg end end
local function nearestTarget(myRoot, myChar)
	local best, bd = nil, RANGE
	local function consider(m)
		if m == myChar then return end
		-- Visual hint only: skip replicated states the server already rejects.
		-- HPBombUntil is absent during the brief wind-up, so this is not a server acknowledgement.
		if m:GetAttribute("PhantomInvisible") or m:GetAttribute("PhantomPhase") then return end
		if type(m:GetAttribute("HPBombUntil")) == "number" then return end
		local r = m:FindFirstChild("HumanoidRootPart") local h = m:FindFirstChildOfClass("Humanoid")
		if not r or not h or h.Health <= 0 then return end
		local d = (r.Position - myRoot.Position).Magnitude
		if d <= bd then best, bd = m, d end
	end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p ~= player and p:GetAttribute("InRound") == true then consider(p.Character) end end
	local bots = workspace:FindFirstChild("Bots") if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then consider(b) end end end
	return best
end

local out = Instance.new("TextLabel") out.Name = "OutOfRange" out.AnchorPoint = Vector2.new(0.5, 0) out.Position = UDim2.new(0.5, 0, 0.34, 0) out.Size = UDim2.fromOffset(240, 30)
out.BackgroundColor3 = PLATE out.BackgroundTransparency = 0.1 out.Font = Enum.Font.FredokaOne out.TextScaled = true out.TextColor3 = Color3.fromRGB(200, 205, 220)
out.Text = ("Nobody within %d studs - get closer!"):format(RANGE) out.Visible = false out.Parent = gui
local outCorner = Instance.new("UICorner") outCorner.CornerRadius = UDim.new(0, 10) outCorner.Parent = out

local t0 = os.clock()
-- LagFixNov11 (Tab, Nov 11 2026): with no bomb anywhere and no Hot Potato aiming, this ran a full scan every frame for nothing;
-- now it checks 10 times a second while idle (a new bomb shows within 0.1 s) and every frame while anything is live.
local lfIdleUntil = 0
local function lagFixOn() local v = game:GetService("ReplicatedStorage"):FindFirstChild("LagFixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value end
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if now < lfIdleUntil then return end
	local inRound = player:GetAttribute("InRound") == true
	-- 1) tags
	local hs = holders()
	local live = {}
	for _, h in ipairs(hs) do
		local m = h.m
		live[m] = true
		local tg = tags[m]
		if not tg then tg = makeTag(m) tags[m] = tg if tg then tg.scale.Scale = 0.4 motionTween(tg.scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end end
		if tg then
			local left = secondsLeft(m) or 0
			local n = math.ceil(left)
			local col = heat(left)
			tg.num.Text = tostring(n) tg.num.TextColor3 = col
			tg.fill.Size = UDim2.fromScale(math.clamp(left / FUSE, 0, 1), 1) tg.fill.BackgroundColor3 = col
			local flash = flashing() and left <= 3 and (now * 5) % 1 < 0.5
			tg.stroke.Color = flash and Color3.new(1, 1, 1) or col
			tg.spark.Rotation = reduced() and 0 or (now * 720) % 360
			if n ~= tg.shown then tg.shown = n if left <= 3 then tg.scale.Scale = 1.25 motionTween(tg.scale, TweenInfo.new(0.2), { Scale = 1 }):Play() end end
		end
	end
	for m, tg in pairs(tags) do if not live[m] or not m.Parent then tg.bb:Destroy() tags[m] = nil end end
	-- 2) side card: the bomb closest to boom
	local pick, pl = nil, math.huge
	for _, h in ipairs(hs) do local l = secondsLeft(h.m) if l and l < pl then pick, pl = h, l end end
	if pick and inRound then
		if not card.Visible then card.Visible = true cScale.Scale = 0.7 motionTween(cScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end
		local mine = pick.m == player.Character
		local name = pick.p and (pick.p.DisplayName or pick.p.Name) or pick.m.Name
		cWho.Text = mine and "YOU have the bomb!" or (name .. " has the bomb")
		cSub.Text = mine and (player:GetAttribute("CurrentKit") == "Hot Potato" and "Throw it before it blows!" or "Run into someone to pass it!") or (#hs > 1 and (#hs .. " bombs live") or "Stay away from them!")
		cNum.Text = tostring(math.ceil(pl)) cNum.TextColor3 = heat(pl) accent.BackgroundColor3 = heat(pl)
		cst.Color = (flashing() and pl <= 3 and (now * 5) % 1 < 0.5) and RED or Color3.fromRGB(70, 80, 100)
		card.Size = compact() and UDim2.fromOffset(200, 52) or UDim2.fromOffset(250, 62)
	else
		card.Visible = false
	end
	-- Personal danger follows your own fuse, even when the side card shows another bomb.
	local myLeft = inRound and player.Character and secondsLeft(player.Character) or nil
	local a = (flashing() and myLeft and myLeft <= 3) and (0.55 + 0.35 * math.sin(now * 14)) or 1
	for _, f in ipairs(edges) do f.BackgroundTransparency = a end
	-- 4) reticle for a Hot Potato
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local isHP = player:GetAttribute("CurrentKit") == "Hot Potato" and inRound
	local target = (isHP and root) and nearestTarget(root, char) or nil
	if target then
		placeReticle()
		local tr = target:FindFirstChild("HumanoidRootPart")
		local p = tr.Position - Vector3.new(0, 2.8, 0)
		local spin = CFrame.Angles(0, reduced() and 0 or (now * 2) % (2 * math.pi), 0)
		local pulse = reduced() and 1 or (1 + 0.08 * math.sin(now * 8))
		ring.CFrame = CFrame.new(p) * spin * CFrame.Angles(0, 0, math.rad(90)) ring.Size = Vector3.new(0.15, 7 * pulse, 7 * pulse) ring.Transparency = 0.15
		hole.CFrame = CFrame.new(p + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90)) hole.Size = Vector3.new(0.17, 5.6 * pulse, 5.6 * pulse) hole.Transparency = 0.25
		rbb.Adornee = target:FindFirstChild("Head") or tr rbb.Enabled = true
		out.Visible = false
	else
		ring.Transparency = 1 hole.Transparency = 1 rbb.Enabled = false
		out.Visible = isHP and char ~= nil and type(char:GetAttribute("HPBombUntil")) == "number"
	end
	if #hs == 0 and next(tags) == nil and not isHP and lagFixOn() then lfIdleUntil = now + 0.1 end
end)
````

## s0449-part-1

Path: `StarterPlayer/StarterPlayerScripts/HudFeel.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `f2dab9a6afd760a55ae92ab41223a98a520cd191e112da603367987e7d7beb34`.

````lua
-- HudFeel v252 (Tab, lane A, Oct 14 2026; v55 original in ServerStorage.SOPv252_Removed.HudFeel_v251). LOOK-ONLY.
-- When your cash or battle-pass XP goes UP, a small reward pop floats out beside the cash box: the Shop's green cash bill +
-- "+120" in lime, or the XP star + "+250 XP" in purple (FredokaOne, ink outline). The cash number still gives its little
-- bump. The pop sits on the open side of the cash box (right of it on PC / tablet, left of it on phones where the box is
-- top-right), so it never covers the ROLLS box under cash (v55's float hung below the box, on top of ROLLS since v247).
-- When: in the lobby while the cash box is on screen, and on the win screen. Never during a round's action: what you earn
-- in a round (or while a panel is open) is added up and pops once when you're back in the lobby with the cash box showing
-- (dropped if that takes longer than 40 s). Skips the save load after joining. Reduced Motion: the pop just fades in and
-- out in place (no rise, no bounce). Reads leaderstats.Coins and the BattlePassXP attribute only; nothing about cash, XP,
-- saving or the CurrencyUpdater binding changes. ROLLBACK: put HudFeel_v251 back (or StarterPlayerScripts.HudFeel.Disabled = true).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TS = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local ls = player:WaitForChild("leaderstats", 60)
local coins = ls and ls:WaitForChild("Coins", 60)
if not coins then return end

local INK = Color3.fromRGB(21, 19, 31)
local CASH_ICON = "rbxassetid://89949741033281" -- night/ICON-IDS.json canonical cur_cash (the Shop's green bill)
local XP_ICON = "rbxassetid://89540706322663" -- canonical cur_xp (same as the win screen's PASS XP card)
local KIND = {
	cash = { icon = CASH_ICON, color = Color3.fromRGB(140, 235, 60), suffix = "" },
	xp = { icon = XP_ICON, color = Color3.fromRGB(196, 132, 255), suffix = " XP" },
}
local STALE = 40

local okPH, PanelHud = pcall(function() return require(RS:WaitForChild("PanelHud", 5)) end)
local function panelOpen()
	if not okPH or not PanelHud or not PanelHud.state then return false end
	local ok, st = pcall(PanelHud.state)
	return ok and st and st.hidden ~= nil
end
local function reduced() return player:GetAttribute("ReducedMotion") == true end
local function fmt(n)
	if n >= 1e6 then return string.format("%.1fM", math.floor(n / 1e5) / 10) end
	if n >= 1e4 then return string.format("%.1fK", math.floor(n / 100) / 10) end
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end
local function tw(o, t, p, st, dir) local x = TS:Create(o, TweenInfo.new(t, st or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), p) x:Play() return x end

local function cashBar()
	local hud = pg:FindFirstChild("HUD")
	local cc = hud and hud:FindFirstChild("CurrencyContainer")
	return cc and cc:FindFirstChild("CashBar"), hud, cc
end
local function onScreen(o, stop)
	local x = o
	while x and x ~= stop do
		if x:IsA("GuiObject") and not x.Visible then return false end
		x = x.Parent
	end
	return true
end
-- the cash box is really showing (HUD on, not slid away by a panel, not hidden for a round)
local lastRect = nil
local function cashShowing()
	local b, hud = cashBar()
	if not b or not hud or not hud.Enabled or not onScreen(b, hud) then return false end
	if b.AbsoluteSize.X < 10 then return false end
	lastRect = { b.AbsolutePosition, b.AbsoluteSize }
	return true
end
local function winScreenOpen()
	local w = pg:FindFirstChild("WinScreenGUI")
	return w ~= nil and w:IsA("ScreenGui") and w.Enabled
end

local matchInsets
-- the pop layer: its own ScreenGui above the win screen (55), kept through panels, survives respawns
local layer = Instance.new("ScreenGui")
layer.Name = "RewardPopGUI"
layer.ResetOnSpawn = false
layer.DisplayOrder = 56
layer:SetAttribute("PanelHudKeep", true)
layer.Parent = pg
-- the layer uses the HUD's own inset settings, so positions read off the cash box land in the same place on our layer
local insetsDone = false
matchInsets = function(hud)
	if insetsDone then return end
	insetsDone = true
	pcall(function() layer.IgnoreGuiInset = hud.IgnoreGuiInset end)
	pcall(function() layer.ScreenInsets = hud.ScreenInsets end)
end

local live = {} -- kind -> { root, label, amount, born }
local function anchor(kind)
	-- the cash box's rect (screen space, inset ignored like the layer) and which side is open
	local b, hud = cashBar()
	local pos, size
	if b and b.AbsoluteSize.X >= 10 and hud and hud.Enabled and onScreen(b, hud) then pos, size = b.AbsolutePosition, b.AbsoluteSize
	elseif lastRect then pos, size = lastRect[1], lastRect[2]
	else return nil end
	if hud then matchInsets(hud) end -- same screen space as the HUD, so the cash box's AbsolutePosition maps 1:1
	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize.X > 0) and cam.ViewportSize or (layer.AbsoluteSize.X > 0 and layer.AbsoluteSize) or Vector2.new(1920, 1080)
	local right = (pos.X + size.X / 2) < vp.X / 2
	local h = math.clamp(math.floor(size.Y * 0.78), 26, 50)
	local y = pos.Y + size.Y / 2
	if kind == "xp" then y = y + size.Y + 8 end -- beside the ROLLS box (stacked under cash, same height + 8 gap)
	local x = right and (pos.X + size.X + 12) or (pos.X - 12)
	return x, y, h, right
end

local function bump()
	local b = cashBar()
	local view = b and (b:FindFirstChild("AmountView") or b:FindFirstChild("Amount"))
	if not view or reduced() then return end
	local sc = view:FindFirstChild("FeelScale") or Instance.new("UIScale")
	sc.Name = "FeelScale"
	sc.Parent = view
	sc.Scale = 1.25
	tw(sc, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
end

local function pop(kind, amount)
	local k = KIND[kind]
	local x, y, h, right = anchor(kind)
	if not x then return false end
	local cur = live[kind]
	if cur and cur.root.Parent and os.clock() - cur.born < 0.5 then
		-- a second payout right behind the first adds up in the same pop
		cur.amount += amount
		cur.label.Text = "+" .. fmt(cur.amount) .. k.suffix
		return true
	end
	if cur and cur.root.Parent then cur.root:Destroy() end
	local text = "+" .. fmt(amount) .. k.suffix
	local w = math.floor(h + 6 + h * 0.56 * #text)
	local root = Instance.new("Frame")
	root.Name = kind == "cash" and "CashPop" or "XPPop"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(right and 0 or 1, 0.5)
	root.Position = UDim2.fromOffset(x, y)
	root.Size = UDim2.fromOffset(w, h)
	root.ZIndex = 20
	local sc = Instance.new("UIScale")
	sc.Scale = reduced() and 1 or 0.55
	sc.Parent = root
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Image = k.icon
	icon.ScaleType = Enum.ScaleType.Fit
	icon.AnchorPoint = Vector2.new(right and 0 or 1, 0.5)
	icon.Position = UDim2.new(right and 0 or 1, 0, 0.5, 0)
	icon.Size = UDim2.fromOffset(h, h)
	icon.Rotation = right and -8 or 8
	icon.ZIndex = 21
	icon.Parent = root
	local lab = Instance.new("TextLabel")
	lab.Name = "Amount"
	lab.BackgroundTransparency = 1
	lab.AnchorPoint = Vector2.new(right and 0 or 1, 0.5)
	lab.Position = UDim2.new(right and 0 or 1, right and (h + 6) or -(h + 6), 0.5, 0)
	lab.Size = UDim2.new(1, -(h + 6), 0.9, 0)
	lab.Font = Enum.Font.FredokaOne
	lab.TextScaled = true
	lab.TextXAlignment = right and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
	lab.Text = text
	lab.TextColor3 = k.color
	lab.ZIndex = 22
	local st = Instance.new("UIStroke")
	st.Thickness = h >= 40 and 3.5 or 2.5
	st.Color = INK
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Parent = lab
	local sz = Instance.new("UITextSizeConstraint") sz.MinTextSize = 14 sz.MaxTextSize = 44 sz.Parent = lab
	lab.Parent = root
	root.Parent = layer
	local me = { root = root, label = lab, amount = amount, born = os.clock() }
	live[kind] = me
	local hold = 0.75
	if reduced() then
		lab.TextTransparency = 1 icon.ImageTransparency = 1 st.Transparency = 1
		tw(lab, 0.15, { TextTransparency = 0 }) tw(icon, 0.15, { ImageTransparency = 0 }) tw(st, 0.15, { Transparency = 0 })
		hold = 1.0
	else
		tw(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
		tw(icon, 0.35, { Rotation = 0 }, Enum.EasingStyle.Back)
		tw(root, 1.15, { Position = UDim2.fromOffset(x, y - math.floor(h * 0.7)) }, Enum.EasingStyle.Quad)
	end
	task.delay(hold, function()
		if not root.Parent then return end
		tw(lab, 0.35, { TextTransparency = 1 }) tw(icon, 0.35, { ImageTransparency = 1 }) tw(st, 0.35, { Transparency = 1 })
	end)
	task.delay(hold + 0.4, function()
		if live[kind] == me then live[kind] = nil end
		root:Destroy()
	end)
	return true
end

-- payouts: shown now if we can, else added up until the cash box (or the win screen) shows again
local pending = { cash = 0, xp = 0 }
local pendingAt = { cash = 0, xp = 0 }
local function canShowNow()
	if winScreenOpen() then return true end
	if player:GetAttribute("InRound") == true then return false end
	if panelOpen() then return false end
	return cashShowing()
end
local function flush()
	for _, kind in ipairs({ "cash", "xp" }) do
		local n = pending[kind]
		if n > 0 then
			if os.clock() - pendingAt[kind] > STALE then
				pending[kind] = 0
			elseif canShowNow() then
				pending[kind] = 0
				if pop(kind, n) and kind == "cash" and not winScreenOpen() then bump() end
			end
		end
	end
end
local function add(kind, d)
	if d <= 0 then return end
	if pending[kind] <= 0 then pendingAt[kind] = os.clock() end
	pending[kind] += d
	flush()
end

-- skip the save load: the baseline is taken once DataLoaded is set (or after 6 s), and changes before that don't pop
local started = os.clock()
local ready = false
local lastCash = coins.Value
local lastXp = tonumber(player:GetAttribute("BattlePassXP")) or 0
task.spawn(function()
	while not player:GetAttribute("DataLoaded") and os.clock() - started < 30 do task.wait(0.5) end
	task.wait(3)
	lastCash = coins.Value
	lastXp = tonumber(player:GetAttribute("BattlePassXP")) or 0
	ready = true
end)
-- Cash is owned by the cash-return presenter; the XP path below stays unchanged.
player:GetAttributeChangedSignal("BattlePassXP"):Connect(function()
	local v = tonumber(player:GetAttribute("BattlePassXP")) or 0
	local d = v - lastXp
	lastXp = v
	if ready then add("xp", d) end
end)
-- re-check a few times a second while something is waiting (round over, panel closed, win screen up)
task.spawn(function()
	local n = 0
	while true do
		task.wait(0.25)
		n += 1
		if pending.cash > 0 or pending.xp > 0 then pcall(flush)
		elseif n % 4 == 0 then pcall(cashShowing) end -- keeps the cash box's last spot for the win screen (HUD is hidden then)
	end
end)
````

## s0450-part-1

Path: `StarterPlayer/StarterPlayerScripts/ImpactFX.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `6f06baf46218b4ee82eb0cdb60dd01d1e411472b8205b5bedaef090c14882fe3`.

````lua
-- ImpactFX (Tab, SOP Test polish, Oct 14 2026). CLIENT ONLY, VISUALS ONLY: nothing here touches knockback, hits, damage,
-- cooldowns, physics, remotes or who wins. Everything it makes is local to this screen (workspace.SOPImpactFX).
--   * HIT SPARKS: every time the server's KnockTag stamps a new hit on a body (LastHitTime changes on a player's character
--     or a bot), a short burst of white-gold sparks flies out of that body in the direction of the hit, with a quick
--     star flash. Makes every hit readable from across the gap. Same trigger KnockoffFX and KillCam already read.
--   * LANDING PUFFS: a body that lands on a pillar top after a big drop or launch (falling faster than 70 studs/s, i.e. a ~12-stud drop; plain jumps don't puff) kicks
--     up a soft dust puff tinted with that pillar's own colour.
-- Settings: off with Low Detail or Disable Visual Effects; Reduced Motion keeps the sparks but drops the star flash.
-- Cheap: at most one burst per body per 0.12 s, nothing further than 260 studs from the camera, parts auto-removed.
-- ROLLBACK: StarterPlayerScripts.ImpactFX.Disabled = true (or delete it).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer

local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local PUFF_TEX = "rbxasset://textures/particles/smoke_main.dds"
local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 205, 70)
local LAND_VY = -70      -- studs/s downward for a landing puff: a ~12-stud drop or a launch (a plain jump lands at ~-50)
local MAX_DIST = 260

local fxFolder = workspace:FindFirstChild("SOPImpactFX")
if not fxFolder then
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "SOPImpactFX"
	fxFolder.Parent = workspace
end

local function fxOff()
	return player:GetAttribute("DisableVisualEffects") == true or player:GetAttribute("LowDetailMode") == true
end
local function reduced() return player:GetAttribute("ReducedMotion") == true end

local function near(pos)
	local cam = workspace.CurrentCamera
	if not cam then return true end
	return (cam.CFrame.Position - pos).Magnitude <= MAX_DIST
end

local function holder(cf, life)
	local p = Instance.new("Part")
	p.Name = "ImpactFX"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = cf
	p.Parent = fxFolder
	Debris:AddItem(p, life)
	return p
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end

-- the attacker's body by name (KnockTag stores LastHitBy = the hitter's character / bot name)
local function bodyNamed(name)
	if not name then return nil end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and p.Character.Name == name then return p.Character end
	end
	local bots = workspace:FindFirstChild("Bots")
	return bots and bots:FindFirstChild(name) or nil
end

local function hitBurst(model)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local pos = root.Position + Vector3.new(0, 0.6, 0)
	if not near(pos) then return false end
	local dir = Vector3.new(0, 1, 0)
	local by = bodyNamed(model:GetAttribute("LastHitBy"))
	local byRoot = by and by:FindFirstChild("HumanoidRootPart")
	if byRoot then
		local d = pos - byRoot.Position
		d = Vector3.new(d.X, math.max(d.Y, 0) + 0.35 * d.Magnitude, d.Z)
		if d.Magnitude > 0.1 then dir = d.Unit end
	end
	-- the holder's top face points along the hit, so EmissionDirection Top sprays the sparks that way
	local look = math.abs(dir.Y) > 0.98 and Vector3.new(1, 0, 0) or Vector3.new(0, 1, 0)
	local cf = CFrame.lookAt(pos, pos + dir, look) * CFrame.Angles(-math.pi / 2, 0, 0)
	local h = holder(cf, 1)
	local sparks = emitter(h, {
		Name = "Sparks", Texture = SPARK_TEX, EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(18, 32), SpreadAngle = Vector2.new(38, 38), Drag = 7,
		Lifetime = NumberRange.new(0.16, 0.32), LightEmission = 0.8, LightInfluence = 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) }),
		Color = ColorSequence.new(WHITE, GOLD), Rotation = NumberRange.new(0, 360),
	})
	sparks:Emit(11)
	if not reduced() then
		local flash = emitter(h, {
			Name = "Flash", Texture = SPARK_TEX, Speed = NumberRange.new(0, 0), LockedToPart = true,
			Lifetime = NumberRange.new(0.12, 0.12), LightEmission = 1, LightInfluence = 0,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3.4), NumberSequenceKeypoint.new(1, 0) }),
			Color = ColorSequence.new(WHITE), Rotation = NumberRange.new(0, 360),
		})
		flash:Emit(1)
	end
	return true
end

local function landPuff(pos, color)
	if not near(pos) then return false end
	local h = holder(CFrame.new(pos + Vector3.new(0, 0.3, 0)), 1.2)
	local tint = color:Lerp(WHITE, 0.55)
	local puff = emitter(h, {
		Name = "Puff", Texture = PUFF_TEX, EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(9, 14), SpreadAngle = Vector2.new(85, 85), Drag = 6,
		Acceleration = Vector3.new(0, -4, 0), Lifetime = NumberRange.new(0.35, 0.55), LightInfluence = 0.6,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 3.2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(tint), Rotation = NumberRange.new(0, 360),
	})
	puff:Emit(14)
	return true
end

local rayParams = nil
local function pillarBelow(pos)
	local arena = workspace:FindFirstChild("Arena")
	if not arena then return nil end
	if not rayParams then
		rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Include
		rayParams.FilterDescendantsInstances = { arena }
	end
	local ok, hit = pcall(function() return workspace:Raycast(pos, Vector3.new(0, -6, 0), rayParams) end)
	if ok and hit and hit.Instance and hit.Instance:IsA("BasePart") then return hit end
	return nil
end

local tracked = {}
local function track(model)
	if tracked[model] then return end
	local st = { lastBurst = 0, vy = 0 }
	tracked[model] = st
	st.conn = model:GetAttributeChangedSignal("LastHitTime"):Connect(function()
		if fxOff() or model:GetAttribute("LastHitTime") == nil then return end
		local now = os.clock()
		if now - st.lastBurst < 0.12 then return end
		st.lastBurst = now
		pcall(hitBurst, model)
	end)
end
local function untrack(model)
	local st = tracked[model]
	if st and st.conn then st.conn:Disconnect() end
	tracked[model] = nil
end

local function scan()
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then track(p.Character) end end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then track(b) end end end
	for m in pairs(tracked) do if not m.Parent then untrack(m) end end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc >= 0.5 then acc = 0 scan() end
	-- v279: forget fall speeds while effects are off, so turning them back on can't fire a stale landing puff
	if fxOff() then for _, st in pairs(tracked) do st.vy = 0 end return end
	for model, st in pairs(tracked) do
		local r = model:FindFirstChild("HumanoidRootPart")
		if r then
			local vy = r.AssemblyLinearVelocity.Y
			-- landed: last frame we were dropping fast, now we've stopped, and there's a pillar right under our feet
			if st.vy < LAND_VY and vy > -6 then
				local hit = pillarBelow(r.Position)
				if hit then pcall(landPuff, hit.Position, hit.Instance.Color) end
			end
			st.vy = vy
		end
	end
end)

-- for the Lune harness
_G.SOPImpactFX = { hitBurst = hitBurst, landPuff = landPuff, scan = scan, tracked = tracked }
````

## s0451-part-1

Path: `StarterPlayer/StarterPlayerScripts/InfinitySingularity.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `a8b698160872dfb810b1f340143b0dae8ec23bf40f2cee37040a1f22ba8d3ce6`.

````lua
-- v389c (Tab, Oct 21 2026, on top of live v388): Infinity's own sounds (hum, pop, whoosh, boom) replace the borrowed placeholders. No gameplay numbers changed.
-- InfinitySingularity (Tab, SOP Test v388fix candidate on top of live v387, Oct 21 2026: in-game look fixes after the first real-client test -
--   textured glowing ribbon trail instead of the flat white triangle, a quick see-through POP flash/ring instead of a solid white ball,
--   bigger/brighter orbs that read without bloom (corona shells, Highlight rims, stronger lights, glow billboards no longer blown to white),
--   a visible impact dome. No gameplay numbers changed.)
-- (was: Tab, SOP Test v389b candidate, Oct 21 2026; v389b: 4 s charge + the owner's "way crazier" orb look + his 9:19 AM spec: pop merge, recoil kick, ribbon trail, impact before knockback): INFINITY's Q blessing "HOLLOW SINGULARITY", client side.
-- Two jobs, no gameplay authority (the server - ServerScriptService.InfinitySingularityServer - decides everything):
-- 1) INPUT for the local player when his blessing is Infinity: HOLD to charge, LET GO to fire at the crosshair.
--      PC: hold Q (or hold the on-screen Q square).  Phones: hold the BLESSING button.  Controller: hold Y.
--      Aim = the shared item aim helper (ItemSystem.AimController.aimPoint): where the mouse points on PC (the centre with shift
--      lock), the middle of the screen on touch / controller (= the camera's look direction). Sent while holding and on release.
-- 2) LOOKS for every Infinity on this screen (drawn locally from the server's attributes/events, so they are smooth for everyone):
--      SingularityCharge (server clock) -> crimson orb at the right hand + azure orb at the left hand, each with a white-hot core,
--      glow and crackling lightning, grow (0-2.5 s); lightning drags them in (2.5-3.9 s), they implode (0.1 s) and POP at 4.0 s into
--      one big pulsing purple singularity at the chest with a neon ring outline, spinning orbit rings, lightning inside, stray arcs
--      to his hands and violet shards flying out; a soft
--      ring under his feet while he hovers; the caster's own screen dims/tints violet a touch. "fire" -> palm flash, the orb flies
--      (twin crimson/azure orbs for a tap, the purple orb once merged) with bright trails; "impact" -> flash, shock sphere, ground
--      shockwave ring + standing ring, shard/lightning burst; "interrupt" -> the orbs shatter into shards. Sounds (v389c: Infinity's own,
--      made for it): charging hum + crackle (rises with the charge), merge chord at 2.5 s, POP at 4.0 s, whoosh on release, boom on impact.
--      Everything is parented under the local camera and cleaned up on death / round end / morph / leaving.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local Config = require(RS:WaitForChild("InfinitySingularityConfig", 10))
local remote = RS:WaitForChild("InfinitySingularity", 15)
local fxRemote = RS:WaitForChild("InfinitySingularityFX", 15)
local abilityRemote = RS:WaitForChild("UseKitAbility", 15)
local AimController = nil
pcall(function() AimController = require(RS:WaitForChild("ItemSystem", 10):WaitForChild("AimController", 10)) end)
local SOPAudio = nil
pcall(function() SOPAudio = require(RS:WaitForChild("SOPAudio", 5)) end)

local KIT = Config.KIT
local CRIMSON = Color3.fromRGB(255, 30, 55)
local AZURE = Color3.fromRGB(40, 130, 255)
local PURPLE = Color3.fromRGB(165, 60, 255)
local LIGHT = Color3.fromRGB(225, 200, 255)
-- v389c: Infinity's own sounds (Tab-made for this blessing, uploaded as Audio, Approved): charge hum + crackle (seamless loop),
-- the merge POP, the fire whoosh, the impact boom. The chord at 2.5 s and the interrupt shatter keep the game's existing ids.
local SND = { hum = 118305543508361, pop = 117128159017374, whoosh = 139513537951840, boom = 78001878819830,
	chord = 9116422213, chord2 = 9116418035, warp = 9125648137, shatter = 9119072674 }

local function serverNow() return workspace:GetServerTimeNow() end
local function fxRoot()
	local cam = workspace.CurrentCamera
	local f = cam and cam:FindFirstChild("SOPSingularityFX")
	if not f and cam then f = Instance.new("Folder") f.Name = "SOPSingularityFX" f.Parent = cam end
	return f
end
local function ball(color, size, trans)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = Vector3.new(size, size, size)
	p.Transparency = trans or 0
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = fxRoot()
	return p
end
local function glowLight(part, color, range)
	local l = Instance.new("PointLight")
	l.Color = color l.Range = range or 8 l.Brightness = 4 l.Parent = part -- v388fix: 2 -> 4 so the orbs light his arms/pillar
	return l
end
local function sparks(part, color, rate)
	local a = Instance.new("Attachment") a.Parent = part
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(LIGHT, color)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.15, 0.35)
	pe.Speed = NumberRange.new(4, 9)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rate = rate or 30
	pe.Parent = a
	return pe
end
local function sound(id, parent, vol, pitch, looped)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = vol or 0.5
	s.PlaybackSpeed = pitch or 1
	s.Looped = looped == true
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = 90
	if SOPAudio and SOPAudio.dress then pcall(SOPAudio.dress, s, "Singularity") end
	s.Parent = parent
	s:Play()
	if not s.Looped then Debris:AddItem(s, 4) end
	return s
end
local function anchorAt(pos)
	local p = Instance.new("Part")
	p.Transparency = 1 p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CFrame = CFrame.new(pos) p.Parent = fxRoot()
	return p
end

-- ===================== LOOKS (v389b, Oct 21 2026: the owner's "way crazier" pass, matched to his reference picture) =====================
-- Textures are Tab-made PNGs uploaded to SOP Test as Images (all Approved): a lightning strip for the arc beams, a small bolt and a
-- 4-point spark for the crackles, a crystal shard, a neon ring and a soft glow. Particle rates stay modest; everything lives under
-- the camera folder and is destroyed when the charge / shot / burst ends.
local TEX = {
	lightning = "rbxassetid://128671335973557",
	spark = "rbxassetid://94157226543055",
	bolt = "rbxassetid://123875108762930",
	shard = "rbxassetid://119346421967119",
	ring = "rbxassetid://120494176607782",
	glow = "rbxassetid://89763284660770",
	ribbon = "rbxassetid://133839072790016", -- v388fix: soft-edged cosmic ribbon for the shot trails (Tab-made PNG, uploaded as an Image)
}
local WHITE = Color3.new(1, 1, 1)
local CRIMSON_L = Color3.fromRGB(255, 70, 95)
local AZURE_L = Color3.fromRGB(90, 170, 255)
local function NS(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
local function billboard(part, image, studs, color, trans, brightness)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.new(studs, 0, studs, 0)
	g.LightInfluence = 0
	g.Brightness = brightness or 2
	g.AlwaysOnTop = false
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency = 1
	im.Size = UDim2.fromScale(1, 1)
	im.Image = image
	im.ImageColor3 = color
	im.ImageTransparency = trans or 0
	im.Parent = g
	g.Parent = part
	return g, im
end
-- kinds: "bolt" (flickering lightning crackles), "spark", "shard" (crystal shards flying outward)
local function emitter(part, kind, color, rate, size)
	local a = Instance.new("Attachment") a.Parent = part
	local pe = Instance.new("ParticleEmitter")
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Brightness = 3
	pe.Rate = rate or 0
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rotation = NumberRange.new(0, 360)
	size = size or 1
	if kind == "bolt" then
		pe.Texture = TEX.bolt
		pe.Color = ColorSequence.new(WHITE, color)
		pe.Size = NS(1.3 * size, 0.9 * size)
		pe.Transparency = NS(0, 0.4)
		pe.Lifetime = NumberRange.new(0.05, 0.12)
		pe.Speed = NumberRange.new(0, 0)
		pe.LockedToPart = true
		pe.ZOffset = 0.5
	elseif kind == "spark" then
		pe.Texture = TEX.spark
		pe.Color = ColorSequence.new(WHITE, color)
		pe.Size = NS(0.35 * size, 0)
		pe.Transparency = NS(0, 1)
		pe.Lifetime = NumberRange.new(0.15, 0.35)
		pe.Speed = NumberRange.new(5, 11)
	else -- shard
		pe.Texture = TEX.shard
		pe.Color = ColorSequence.new(color, LIGHT)
		pe.Size = NS(0.3 * size, 0)
		pe.Transparency = NS(0, 0.6)
		pe.Lifetime = NumberRange.new(0.35, 0.6)
		pe.Speed = NumberRange.new(9, 16)
		pe.Orientation = Enum.ParticleOrientation.VelocityParallel
	end
	pe.Parent = a
	return pe, a
end
local function lightningBeam(a0, a1, color, width)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Texture = TEX.lightning
	b.TextureMode = Enum.TextureMode.Stretch
	b.TextureLength = 1
	b.TextureSpeed = 0
	b.Color = ColorSequence.new(color)
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Brightness = 4
	b.FaceCamera = true
	b.Segments = 12
	b.Width0, b.Width1 = width, width * 0.6
	b.Transparency = NumberSequence.new(0)
	b.Enabled = false
	b.Parent = a0.Parent
	return b
end
local function flatRing(color, studs, trans)
	local p = Instance.new("Part")
	p.Size = Vector3.new(studs, 0.05, studs)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.LightInfluence = 0
		sg.Brightness = 3
		sg.CanvasSize = Vector2.new(256, 256)
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.Size = UDim2.fromScale(1, 1)
		im.Image = TEX.ring
		im.ImageColor3 = color
		im.ImageTransparency = trans or 0
		im.Parent = sg
		sg.Parent = p
	end
	p.Parent = fxRoot()
	return p
end
local function setRingTrans(p, t)
	for _, sg in ipairs(p:GetChildren()) do
		local im = sg:FindFirstChildOfClass("ImageLabel")
		if im then im.ImageTransparency = t end
	end
end
-- an orb = neon shell + white-hot core + glow halo + crackling lightning + sparks
-- v388fix (real-client test): the orbs read small and flat without bloom, and the glow halo at Brightness 3 clipped to near-white.
-- Now: a see-through corona shell around the neon shell (depth + size), a Highlight rim in the light colour (a crisp bright edge that
-- reads on any graphics level), the halo at Brightness 1.4 so it stays saturated crimson / azure / purple, and stronger lights.
local GLOW_K, CORONA_K = 3.2, 1.45
local function makeOrb(color, light, size)
	local o = {}
	o.shell = ball(color, size, 0.15)
	o.core = ball(WHITE, size * 0.45, 0)
	o.corona = ball(color, size * CORONA_K, 0.62)
	o.corona.Material = Enum.Material.Neon
	o.hl = Instance.new("Highlight")
	o.hl.Adornee = o.shell
	o.hl.DepthMode = Enum.HighlightDepthMode.Occluded
	o.hl.FillColor = color
	o.hl.FillTransparency = 0.35
	o.hl.OutlineColor = light
	o.hl.OutlineTransparency = 0
	o.hl.Parent = o.shell
	o.glow, o.glowIm = billboard(o.shell, TEX.glow, size * GLOW_K, color, 0.1, 1.4)
	o.light = glowLight(o.shell, color, 12)
	o.bolts = emitter(o.shell, "bolt", light, 14, size)
	o.sparks = emitter(o.shell, "spark", light, 12, 1)
	o.att = Instance.new("Attachment") o.att.Parent = o.shell
	return o
end
local function placeOrb(o, pos, size, vis)
	o.shell.Position = pos
	o.core.Position = pos
	o.corona.Position = pos
	o.shell.Size = Vector3.new(size, size, size)
	o.core.Size = Vector3.new(size * 0.45, size * 0.45, size * 0.45)
	o.corona.Size = Vector3.new(size * CORONA_K, size * CORONA_K, size * CORONA_K)
	o.glow.Size = UDim2.new(size * GLOW_K, 0, size * GLOW_K, 0)
	local t = vis and 0.15 or 1
	o.shell.Transparency = t
	o.core.Transparency = vis and 0 or 1
	o.corona.Transparency = vis and 0.62 or 1
	o.hl.Enabled = vis
	o.glow.Enabled = vis
	o.bolts.Enabled = vis
	o.sparks.Enabled = vis
end
local function burst(pos, color, nShards, nBolts, size)
	local p = anchorAt(pos)
	local sh = emitter(p, "shard", color, 0, size or 1.4)
	sh.Speed = NumberRange.new(14, 26)
	local bo = emitter(p, "bolt", color, 0, (size or 1.4) * 1.6)
	bo.LockedToPart = false
	bo.Lifetime = NumberRange.new(0.08, 0.18)
	local sp = emitter(p, "spark", color, 0, 1.5)
	sh:Emit(nShards) bo:Emit(nBolts) sp:Emit(nBolts * 2)
	Debris:AddItem(p, 1)
end

-- ===================== LOOKS: charging orbs on any Infinity =====================
local charging = {} -- [character] = { t0, red, blue, purple, arcs, rings, hum, ... }
local function stopCharge(char, shatter)
	local c = charging[char]
	if not c then return end
	charging[char] = nil
	if shatter then
		if c.red and c.red.shell.Transparency < 0.95 then burst(c.red.shell.Position, CRIMSON_L, 14, 5, 1.1) end
		if c.blue and c.blue.shell.Transparency < 0.95 then burst(c.blue.shell.Position, AZURE_L, 14, 5, 1.1) end
		if c.purple and c.purple.shell.Transparency < 0.95 then burst(c.purple.shell.Position, LIGHT, 24, 8, 1.5) end
		if c.anchor then sound(SND.shatter, c.anchor, 0.55, 1.25) end
	end
	for _, o in ipairs({ c.red, c.blue, c.purple }) do
		if o then o.shell:Destroy() o.core:Destroy() o.corona:Destroy() end
	end
	for _, k in ipairs({ "ring", "orbit1", "orbit2", "hub", "cc" }) do
		local o = c[k]
		if o then o:Destroy() end
	end
	if c.anchor then Debris:AddItem(c.anchor, 1.5) end
	if c.hum then c.hum:Stop() c.hum:Destroy() end
end
local function startCharge(char, t0)
	stopCharge(char, false)
	local c = { t0 = t0, nextFlick = 0 }
	c.red = makeOrb(CRIMSON, CRIMSON_L, 0.5)
	c.blue = makeOrb(AZURE, AZURE_L, 0.5)
	c.purple = makeOrb(PURPLE, LIGHT, 0.2)
	c.purple.bolts.Rate = 0
	placeOrb(c.purple, Vector3.new(), 0.2, false)
	c.ringBB, c.ringIm = billboard(c.purple.shell, TEX.ring, 1, LIGHT, 0, 4) -- the bright neon ring outline
	c.inner = emitter(c.purple.shell, "bolt", WHITE, 0, 0.8) -- lightning inside the purple orb
	c.inner.ZOffset = 1
	c.shards = emitter(c.purple.shell, "shard", PURPLE, 0, 1)
	c.redShards = emitter(c.red.shell, "shard", CRIMSON_L, 0, 0.7)
	c.blueShards = emitter(c.blue.shell, "shard", AZURE_L, 0, 0.7)
	c.orbit1 = flatRing(LIGHT, 1, 0.1)
	c.orbit2 = flatRing(LIGHT, 1, 0.1)
	-- lightning arcs: each hand orb -> the centre (two strands per hand)
	c.hub = anchorAt(Vector3.new())
	local hubAtt = Instance.new("Attachment") hubAtt.Parent = c.hub
	c.arcs = {
		lightningBeam(c.red.att, hubAtt, CRIMSON_L, 0.55), lightningBeam(c.red.att, hubAtt, LIGHT, 0.35),
		lightningBeam(c.blue.att, hubAtt, AZURE_L, 0.55), lightningBeam(c.blue.att, hubAtt, LIGHT, 0.35),
	}
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = PURPLE
	ring.Size = Vector3.new(0.08, 3, 3)
	ring.Transparency = 0.55
	ring.Anchored, ring.CanCollide, ring.CanTouch, ring.CanQuery, ring.CastShadow = true, false, false, false, false
	ring.Parent = fxRoot()
	c.ring = ring
	c.anchor = anchorAt(Vector3.new())
	c.hum = sound(SND.hum, c.anchor, 0.4, 0.85, true) -- v389c: own hum loop, starts low and rises with the charge
	-- the caster's own screen dims a touch and tints violet as the charge builds (local only; removed when it ends)
	if char == player.Character then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "SOPSingularityTint"
		cc.Parent = game:GetService("Lighting")
		c.cc = cc
	end
	charging[char] = c
end
local function limbEnd(char, name)
	local arm = char:FindFirstChild(name)
	if not arm then return nil end
	return (arm.CFrame * CFrame.new(0, -1.35, 0)).Position
end
RunService.RenderStepped:Connect(function()
	local t = serverNow()
	local cam = workspace.CurrentCamera
	for char, c in pairs(charging) do
		local root = char.Parent and char:FindFirstChild("HumanoidRootPart")
		if not root then stopCharge(char, false) continue end
		local held = math.max(0, t - c.t0)
		local u = Config.mergeProgress(held)
		local eu = u * u * (3 - 2 * u)
		local grow = math.clamp(held / Config.SPLIT_TIME, 0, 1)
		local split = held < Config.SPLIT_TIME
		local full = held >= Config.MAX_CHARGE
		local chest = (root.CFrame * CFrame.new(0, -0.25, -1.9)).Position -- between his spread hands, just in front of the chest
		-- hand orbs: spawn + grow 0-2.5 s; 2.5-3.9 s lightning drags them in toward his chest; 3.9-4.0 s they implode into the
		-- centre; at 4.0 s they POP into the full-size purple singularity (v389b, the owner 9:19 AM)
		local pin = math.clamp((held - Config.SPLIT_TIME) / (Config.MAX_CHARGE - Config.IMPLODE_TIME - Config.SPLIT_TIME), 0, 1)
		pin = pin * pin * (3 - 2 * pin)
		local imp = math.clamp((held - (Config.MAX_CHARGE - Config.IMPLODE_TIME)) / Config.IMPLODE_TIME, 0, 1)
		local dPop = held - Config.MAX_CHARGE
		if full then chest += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.08 end -- unstable
		local d = (0.8 + 1.1 * grow) * (1 - 0.2 * pin) * (1 - imp) -- v388fix: max 1.9 studs (was 1.3) so they read big in-game
		local flick = 1 + 0.07 * math.sin(held * 41) + 0.05 * math.sin(held * 67)
		for i, o in ipairs({ c.red, c.blue }) do
			local hand = limbEnd(char, i == 1 and "Right Arm" or "Left Arm") or chest
			local ph = held * 7 + (i == 1 and 0 or math.pi)
			local orbit = (root.CFrame - root.Position) * Vector3.new(math.cos(ph), math.sin(ph), math.sin(ph) * 0.5) * 0.12 * (1 - pin)
			local pos = (hand + orbit):Lerp(chest, 0.5 * pin)
			pos = pos:Lerp(chest, imp * imp)
			if full then pos = hand end -- the orbs are gone; their attachments stay at his hands for the stray arcs
			placeOrb(o, pos, math.max(d, 0.05) * flick, not full and d > 0.05)
			o.bolts.Rate = 10 + 14 * grow
		end
		c.redShards.Rate = split and 4 + 8 * grow or 0
		c.blueShards.Rate = split and 4 + 8 * grow or 0
		-- arcs: flickering hand -> centre from 1.2 s, steady while pulling in, and at max charge stray arcs lash back out to his hands
		c.hub.CFrame = CFrame.new(chest)
		if t >= c.nextFlick then
			c.nextFlick = t + 0.05
			for k, b in ipairs(c.arcs) do
				local on
				if full then on = math.random() < 0.55
				elseif split then on = held > 1.2 and k % 2 == 1 and math.random() < 0.35
				else on = imp < 0.5 end
				b.Enabled = on
				b.CurveSize0 = (math.random() - 0.5) * 2.5
				b.CurveSize1 = (math.random() - 0.5) * 2.5
				b.Width0 = (k % 2 == 1 and 0.55 or 0.35) * (0.7 + math.random() * 0.6)
			end
		end
		if held >= Config.SPLIT_TIME - 0.1 then
			if not c.chorded and held >= Config.SPLIT_TIME then
				c.chorded = true
				sound(SND.chord, c.anchor, 0.3, 0.78)
				sound(SND.chord2, c.anchor, 0.2, 0.9) -- v389c: quieter, under the new hum
			end
			local D
			if not full then
				D = (0.34 + 1.06 * pin) * (1 - 0.45 * imp) * (1 + 0.06 * math.sin(held * 2 * math.pi / 0.3)) -- a small unstable seed
			else
				D = 2.8 * (1 + 0.15 * math.exp(-dPop / 0.05)) * (1 + 0.09 * math.sin(held * 2 * math.pi / 0.25)) -- POP: small overshoot, settles (v388fix: 2 -> 2.8 studs, overshoot 0.35 -> 0.15)
				if not c.popped then
					c.popped = true
					-- the POP: flash, a shockwave ring, a burst of shards + lightning
					-- v388fix: the real-client test showed the old flash (a solid 2.6 -> 6 stud white ball) hiding him for ~0.2 s.
					-- Now a small see-through flash (1.2 -> 3.2 studs, starts 60 % transparent, gone in 0.08 s) and the expanding
					-- neon ring carries the beat: one camera-facing ring + one flat ring, both hollow, so he stays visible.
					local fl = ball(LIGHT, 1.2, 0.6)
					fl.Position = chest
					TweenService:Create(fl, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(3.2, 3.2, 3.2), Transparency = 1 }):Play()
					Debris:AddItem(fl, 0.1)
					local holder = anchorAt(chest)
					local rb, rim = billboard(holder, TEX.ring, 2, LIGHT, 0, 2)
					TweenService:Create(rb, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(10, 0, 10, 0) }):Play()
					TweenService:Create(rim, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
					Debris:AddItem(holder, 0.25)
					local pr = flatRing(PURPLE, 1.5, 0)
					pr.CFrame = CFrame.new(chest)
					TweenService:Create(pr, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(9, 0.05, 9) }):Play()
					for _, sg in ipairs(pr:GetChildren()) do
						local im = sg:FindFirstChildOfClass("ImageLabel")
						if im then TweenService:Create(im, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play() end
					end
					Debris:AddItem(pr, 0.3)
					burst(chest, LIGHT, 30, 8, 1.3)
					sound(SND.pop, c.anchor, 0.75, 1) -- v389c: own merge POP
				end
			end
			placeOrb(c.purple, chest, D, true)
			c.purple.light.Range = 8 + 10 * (full and 1 or pin)
			c.purple.bolts.Rate = full and 45 or 8 + 12 * pin
			c.inner.Rate = full and 32 or 6 + 10 * pin
			c.inner.Size = NS(0.9 * D, 0.6 * D)
			c.ringBB.Size = UDim2.new(D * 1.15, 0, D * 1.15, 0)
			c.ringIm.ImageTransparency = full and 0 or 0.35
			for k, rp in ipairs({ c.orbit1, c.orbit2 }) do
				local s = D * (1.45 + 0.1 * k)
				rp.Size = Vector3.new(s, 0.05, s)
				local tilt = CFrame.Angles(0, held * (k == 1 and 2.6 or -3.4), 0) * CFrame.Angles(math.rad(k == 1 and 64 or -58), 0, 0) -- precesses around the view axis
				local face = cam and CFrame.lookAt(chest, cam.CFrame.Position) or CFrame.new(chest)
				rp.CFrame = face * CFrame.Angles(math.rad(90), 0, 0) * tilt
				setRingTrans(rp, full and 0.1 or 0.5)
			end
		else
			placeOrb(c.purple, chest, 0.2, false)
			c.inner.Rate = 0
			c.ringBB.Enabled = false
			setRingTrans(c.orbit1, 1) setRingTrans(c.orbit2, 1)
		end
		if held >= Config.SPLIT_TIME - 0.1 then c.ringBB.Enabled = true end
		-- violet shards fly outward, more as the charge builds
		c.shards.Rate = split and 0 or (full and 45 or 10 + 14 * pin)
		c.ring.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.95, 0)) * CFrame.Angles(0, 0, math.rad(90))
		local s = 3 + 0.25 * math.sin(held * 9)
		c.ring.Size = Vector3.new(0.08, s, s)
		c.anchor.CFrame = CFrame.new(chest)
		if c.hum then c.hum.PlaybackSpeed = 0.85 + 0.35 * math.clamp(held / Config.MAX_CHARGE, 0, 1) end
		if c.cc then
			local k = math.clamp(held / Config.MAX_CHARGE, 0, 1)
			c.cc.Brightness = -0.08 * k
			c.cc.Contrast = 0.12 * k
			c.cc.Saturation = 0.15 * k
			c.cc.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(235, 220, 255), k)
		end
	end
end)
local function watchChar(char)
	if not char then return end
	local function sync()
		local t0 = char:GetAttribute("SingularityCharge")
		if type(t0) == "number" then startCharge(char, t0) else stopCharge(char, false) end
	end
	char:GetAttributeChangedSignal("SingularityCharge"):Connect(sync)
	char.AncestryChanged:Connect(function(_, parent) if parent == nil then stopCharge(char, false) end end)
	local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
	if hum then hum.Died:Connect(function() stopCharge(char, false) end) end
	sync()
end
local function watchPlayer(p)
	p.CharacterAdded:Connect(watchChar)
	if p.Character then task.spawn(watchChar, p.Character) end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end

-- ===================== LOOKS: shot / impact / interrupt =====================
local shots = {} -- [caster][id] = { parts }
local function endShot(caster, id)
	local s = shots[caster] and shots[caster][id]
	if not s then return end
	shots[caster][id] = nil
	for _, p in ipairs(s.parts) do if p.Parent then p:Destroy() end end
end
if fxRemote then
	fxRemote.OnClientEvent:Connect(function(kind, a, b, c, d, e, f, g, h, i)
		if kind == "fire" then
			local caster, id, origin, dir, speed, charge, life, hitbox, t0 = a, b, c, d, e, f, g, h, i
			if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then return end
			if caster and caster.Character then stopCharge(caster.Character, false) end
			local parts = {}
			local merged = (charge or 0) > 0.5
			local core, twin
			local D = merged and 1.5 * (hitbox or 3.5) or 0.85 -- the purple shot: diameter 1.5x hitbox (the Blender preview's size)
			if merged then
				local o = makeOrb(PURPLE, LIGHT, D)
				o.bolts.Rate = 30
				local bb = billboard(o.shell, TEX.ring, D * 1.15, LIGHT, 0, 4)
				local sh = emitter(o.shell, "shard", PURPLE, 30, 1.2)
				sh.Speed = NumberRange.new(3, 7)
				sh.Lifetime = NumberRange.new(0.6, 0.9)
				-- lingering sparkles along the path: the ribbon stays readable from the other pillars
				local lg = emitter(o.shell, "spark", LIGHT, 60, 2.2)
				lg.Speed = NumberRange.new(0, 1.5)
				lg.Lifetime = NumberRange.new(0.6, 1.0)
				lg.Size = NS(0.8, 0)
				o.light.Range = 16
				core = o.shell
				table.insert(parts, o.shell) table.insert(parts, o.core) table.insert(parts, o.corona)
				twin = { o }
			else
				core = ball(LIGHT, 0.3, 1)
				local o1, o2 = makeOrb(CRIMSON, CRIMSON_L, 0.85), makeOrb(AZURE, AZURE_L, 0.85)
				table.insert(parts, core)
				for _, o in ipairs({ o1, o2 }) do table.insert(parts, o.shell) table.insert(parts, o.core) table.insert(parts, o.corona) end
				twin = { o1, o2 }
			end
			-- release flash at his palms (v388fix: smaller and see-through so it reads as a flash, not a white ball; a ring carries it)
			local fl = ball(merged and LIGHT or WHITE, merged and 1.4 or 0.9, 0.55)
			fl.Position = origin
			TweenService:Create(fl, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = fl.Size * 2.5, Transparency = 1 }):Play()
			Debris:AddItem(fl, 0.12)
			if merged then
				local rh = anchorAt(origin)
				local rb2, rim2 = billboard(rh, TEX.ring, 2, LIGHT, 0, 2)
				TweenService:Create(rb2, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(8, 0, 8, 0) }):Play()
				TweenService:Create(rim2, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
				Debris:AddItem(rh, 0.2)
			end
			-- v388fix: the trails rendered in the real client as one flat white triangle (no texture, near-white colour at the wide head,
			-- Brightness 3 clipping to white, width tapering straight to 0). Now three TEXTURED ribbons (Tab's soft-edged cosmic ribbon
			-- image), saturated colours, Brightness <= 2, a slower width taper, plus a glowing particle wake so the path stays readable
			-- from the other pillars.
			local w = merged and D * 0.6 or 0.45 -- half-width in studs (the old 3.15-stud geometry, now textured and coloured)
			local RIB = merged and {
				{ k = 1.0, c0 = Color3.fromRGB(140, 55, 255), c1 = Color3.fromRGB(80, 25, 190), t = { 0, 0.35, 1 }, br = 1.2, life = 0.6, le = 0.15 }, -- violet body
				{ k = 0.55, c0 = Color3.fromRGB(215, 150, 255), c1 = Color3.fromRGB(165, 75, 255), t = { 0, 0.3, 1 }, br = 1.4, life = 0.45, le = 0.5 }, -- glowing ribbon
				{ k = 0.18, c0 = Color3.fromRGB(250, 235, 255), c1 = Color3.fromRGB(220, 170, 255), t = { 0, 0.5, 1 }, br = 1.2, life = 0.25, le = 1 }, -- hot core
			} or {
				{ k = 1.0, c0 = CRIMSON_L, c1 = AZURE_L, t = { 0.15, 0.5, 1 }, br = 1.6, life = 0.32, le = 0.5 },
				{ k = 0.3, c0 = Color3.fromRGB(255, 225, 235), c1 = Color3.fromRGB(190, 210, 255), t = { 0.1, 0.5, 1 }, br = 1.4, life = 0.18, le = 1 },
			}
			-- (LightEmission below 1 on the wide layers: SOP's arenas are bright daylight, and a fully additive purple washes out to
			-- pink-white over the sky / neon pillars; a partly alpha-blended layer keeps its own violet colour there.)
			for _, rd in ipairs(RIB) do
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				local ww = w * rd.k
				a0.Position = Vector3.new(0, ww, 0) a1.Position = Vector3.new(0, -ww, 0)
				a0.Parent = core a1.Parent = core
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = a0, a1
				tr.Texture = TEX.ribbon
				tr.TextureMode = Enum.TextureMode.Stretch
				tr.TextureLength = 1
				tr.Color = ColorSequence.new(rd.c0, rd.c1)
				tr.LightEmission = rd.le
				tr.LightInfluence = 0
				tr.Brightness = rd.br
				tr.FaceCamera = true
				tr.Lifetime = rd.life
				tr.MinLength = 0.05
				tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.7), NumberSequenceKeypoint.new(1, 0.3) })
				tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, rd.t[1]), NumberSequenceKeypoint.new(0.55, rd.t[2]), NumberSequenceKeypoint.new(1, rd.t[3]) })
				tr.Parent = core
			end
			-- glowing wake: soft purple (or crimson/azure) puffs left hanging along the path
			local wa = Instance.new("Attachment") wa.Parent = core
			local wake = Instance.new("ParticleEmitter")
			wake.Texture = TEX.glow
			wake.LightEmission = 0.5
			wake.LightInfluence = 0
			wake.Brightness = 1.5
			wake.Color = merged and ColorSequence.new(Color3.fromRGB(140, 55, 255), Color3.fromRGB(80, 25, 190)) or ColorSequence.new(CRIMSON_L, AZURE_L)
			wake.Size = NS(merged and D * 0.55 or 0.6, 0)
			wake.Transparency = NS(0.35, 1)
			wake.Lifetime = NumberRange.new(0.45, 0.75)
			wake.Speed = NumberRange.new(0, 1)
			wake.SpreadAngle = Vector2.new(180, 180)
			wake.Rate = merged and 45 or 25
			wake.Parent = wa
			local anchor = anchorAt(origin)
			table.insert(parts, anchor)
			sound(SND.whoosh, anchor, merged and 0.85 or 0.6, merged and 0.9 or 1.25) -- v389c: own fire whoosh (deeper for the full shot)
			if merged and caster == player then
				-- recoil: a brief, sharp camera kick for the caster only
				local cam = workspace.CurrentCamera
				if cam and not (player:GetAttribute("ReducedMotion") == true or player:GetAttribute("CameraShake") == false) then -- v97x: Camera Shake / Reduced Motion
					task.spawn(function()
						for n = 1, 5 do
							local a2 = 0.55 * (1 - (n - 1) / 5)
							cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * a2, (math.random() - 0.5) * a2, a2 * 0.4)
							RunService.RenderStepped:Wait()
						end
					end)
				end
			end
			sound(SND.warp, anchor, 0.25, merged and 0.6 or 0.9)
			shots[caster] = shots[caster] or {}
			shots[caster][id] = { parts = parts }
			local side = dir:Cross(Vector3.new(0, 1, 0))
			if side.Magnitude < 0.05 then side = Vector3.new(1, 0, 0) end
			side = side.Unit
			local up = side:Cross(dir).Unit
			local conn
			local v395held, v395last = 0, nil -- v395: time Chronos held this orb still (Workspace.SOPTimeStoppedUntil)
			conn = RunService.RenderStepped:Connect(function()
				local s = shots[caster] and shots[caster][id]
				local nowS = serverNow()
				local stopU = workspace:GetAttribute("SOPTimeStoppedUntil")
				if v395last and type(stopU) == "number" and stopU > nowS then v395held += nowS - v395last end
				v395last = nowS
				local el = nowS - (t0 or nowS) - v395held
				if not s or el > (life or 2) + 0.1 then conn:Disconnect() endShot(caster, id) return end
				local pos = origin + dir * speed * math.max(0, el)
				core.Position = pos
				if merged then
					placeOrb(twin[1], pos, D, true)
				else
					local ang = el * 60
					placeOrb(twin[1], pos + (side * math.cos(ang) + up * math.sin(ang)) * 0.45, 0.85, true)
					placeOrb(twin[2], pos + (side * math.cos(ang + math.pi) + up * math.sin(ang + math.pi)) * 0.45, 0.85, true)
				end
			end)
		elseif kind == "impact" then
			local caster, pos, radius, charge = a, b, c, d
			if typeof(pos) ~= "Vector3" then return end
			if shots[caster] then for id in pairs(shots[caster]) do endShot(caster, id) end end
			charge = charge or 0
			-- v388fix: the ForceField-material dome was a faint shimmer in the real client. Now a neon violet shell that starts half
			-- see-through and fades as it expands (0.28 s), with a ForceField skin just inside it for the energy ripple.
			local sp = ball(PURPLE, 1, 0.45)
			sp.Position = pos
			TweenService:Create(sp, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), -- the dome: fast-expanding
				{ Size = Vector3.new(radius * 2, radius * 2, radius * 2), Transparency = 1 }):Play()
			Debris:AddItem(sp, 0.32)
			local sk = ball(LIGHT, 0.9, 0.1)
			sk.Material = Enum.Material.ForceField
			sk.Position = pos
			TweenService:Create(sk, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = Vector3.new(radius * 1.9, radius * 1.9, radius * 1.9), Transparency = 1 }):Play()
			Debris:AddItem(sk, 0.32)
			local core = ball(LIGHT, 1.2, 0.35)
			core.Position = pos
			glowLight(core, PURPLE, radius * 1.5)
			TweenService:Create(core, TweenInfo.new(0.2), { Size = Vector3.new(radius * 0.7, radius * 0.7, radius * 0.7), Transparency = 1 }):Play()
			Debris:AddItem(core, 0.3)
			-- shockwave rings: one flat along the ground, one standing (faces the camera)
			local gr = flatRing(LIGHT, 1, 0)
			local ground = pos
			local hit = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0))
			if hit then ground = hit.Position + Vector3.new(0, 0.15, 0) end
			gr.CFrame = CFrame.new(ground)
			local R = radius * 2.5
			TweenService:Create(gr, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(R, 0.05, R) }):Play()
			for _, sg in ipairs(gr:GetChildren()) do
				local im = sg:FindFirstChildOfClass("ImageLabel")
				if im then TweenService:Create(im, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play() end
			end
			Debris:AddItem(gr, 0.5)
			local holder = anchorAt(pos)
			local vb, vim = billboard(holder, TEX.ring, 1, LIGHT, 0, 2)
			TweenService:Create(vb, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(radius * 2, 0, radius * 2, 0) }):Play()
			TweenService:Create(vim, TweenInfo.new(0.35), { ImageTransparency = 1 }):Play()
			Debris:AddItem(holder, 0.4)
			burst(pos, LIGHT, math.floor(14 + 26 * charge), math.floor(4 + 8 * charge), 1 + 0.8 * charge)
			local anchor = anchorAt(pos)
			sound(SND.boom, anchor, 0.6 + 0.4 * charge, 0.85 + 0.35 * (1 - charge)) -- v389c: own impact boom (bigger + deeper at full charge)
			Debris:AddItem(anchor, 3)
			-- a small shake for this player if they were close
			local cam = workspace.CurrentCamera
			local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if cam and myRoot and (myRoot.Position - pos).Magnitude < radius + 6 and not (player:GetAttribute("ReducedMotion") == true or player:GetAttribute("CameraShake") == false) then -- v97x: Camera Shake / Reduced Motion
				local amp = 0.25 + 0.35 * charge
				task.spawn(function()
					for _ = 1, 6 do
						cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * amp, (math.random() - 0.5) * amp, 0)
						RunService.RenderStepped:Wait()
					end
				end)
			end
		elseif kind == "fizzle" then
			local caster, id = a, b
			endShot(caster, id)
		elseif kind == "interrupt" then
			local char = a
			if char then stopCharge(char, true) end
		end
	end)
end

-- ===================== INPUT (local player as Infinity) =====================
local cooldownUntil = 0
if abilityRemote then
	abilityRemote.OnClientEvent:Connect(function(kitName, duration)
		if kitName == KIT and type(duration) == "number" then cooldownUntil = os.clock() + duration end
	end)
end
local function isInfinity()
	local kit = player:GetAttribute("CurrentKit")
	return kit == KIT
end
local function alive()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return char ~= nil and hum ~= nil and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") ~= nil
end
local function inputBlocked()
	return UIS:GetFocusedTextBox() ~= nil or GuiService.MenuIsOpen
end
local function canBegin()
	return not inputBlocked() and isInfinity() and alive() and player:GetAttribute("InRound") == true and not player:GetAttribute("RoundFrozen")
		and os.clock() >= cooldownUntil
end
local function aimPoint()
	if AimController and AimController.aimPoint then
		local ok, pt = pcall(AimController.aimPoint, nil, nil)
		if ok and typeof(pt) == "Vector3" then return pt end
	end
	local cam = workspace.CurrentCamera
	return cam.CFrame.Position + cam.CFrame.LookVector * 300
end
local hold = nil -- { mode, input, t0 }
-- A straight charged-shot guide. It is not an aim lock or a confirmed hit/radius prediction.
local PreviewLine = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemAimLine"))
RunService.RenderStepped:Connect(function()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hold or not root or not alive() or not isInfinity() or player:GetAttribute("InRound") ~= true then PreviewLine.hide("Infinity") return end
	local look = root.CFrame.LookVector
	local flatLook = Vector3.new(look.X,0,look.Z)
	if flatLook.Magnitude < 0.01 then PreviewLine.hide("Infinity") return end
	local origin = root.Position + flatLook.Unit*2.4 + Vector3.new(0,0.4,0)
	local target = aimPoint()
	local to = target-origin
	local dir = to.Magnitude > 0.5 and to.Magnitude < 2000 and to.Unit or look
	local prm = RaycastParams.new() prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {char,workspace.CurrentCamera}
	for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex,p.Character) end end
	local bots=workspace:FindFirstChild("Bots") if bots then table.insert(ex,bots) end
	local fx=workspace:FindFirstChild("AbilityFX") if fx then table.insert(ex,fx) end
	prm.FilterDescendantsInstances=ex
	prm.RespectCanCollide=true
	local shot=Config.params(math.max(0,os.clock()-hold.t0))
	local hit=workspace:Spherecast(origin,math.min(shot.hitbox,2.5),dir*Config.RANGE,prm)
	PreviewLine.draw("Infinity",{origin,hit and hit.Position or origin+dir*Config.RANGE})
end)
local lastEnd = 0
local cancelledActivation = false
local function cancelHold()
 if not hold then return end
 hold = nil
 cancelledActivation = true
 lastEnd = os.clock()
 PreviewLine.hide("Infinity")
 remote:FireServer("cancel")
end
UIS.TextBoxFocused:Connect(cancelHold)
GuiService.MenuOpened:Connect(cancelHold)
UIS.WindowFocusReleased:Connect(cancelHold)
UIS.GamepadDisconnected:Connect(function(pad)
 if hold and hold.mode == "pad" and hold.input and hold.input.UserInputType == pad then cancelHold() end
end)
player.CharacterRemoving:Connect(cancelHold)
local function begin(mode, input)
	if hold or not canBegin() then return false end
	cancelledActivation = false
	hold = { mode = mode, input = input, t0 = os.clock() }
	remote:FireServer("begin")
	local my = hold
	task.spawn(function()
		while hold == my do
			task.wait(0.1)
			if hold ~= my then break end
			remote:FireServer("aim", aimPoint())
		end
	end)
	return true
end
local function finish(expected)
	if not hold or (expected and hold ~= expected) then return end
	if inputBlocked() then cancelHold() return end
	hold = nil
	lastEnd = os.clock()
	remote:FireServer("release", aimPoint())
end
-- the server ended it (interrupt / auto-fire / round over): stop sending
task.spawn(function()
	local function hookChar(char)
		char:GetAttributeChangedSignal("SingularityCharge"):Connect(function()
			if char:GetAttribute("SingularityCharge") == nil and hold and os.clock() - hold.t0 > 0.3 then hold = nil lastEnd = os.clock() end
		end)
	end
	player.CharacterAdded:Connect(hookChar)
	if player.Character then hookChar(player.Character) end
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or not isInfinity() then return end
	if input.KeyCode == Enum.KeyCode.Q then begin("key", input) return end
	if input.KeyCode == Enum.KeyCode.ButtonY and GuiService.SelectedObject == nil then begin("pad", input) return end
end)
UIS.InputEnded:Connect(function(input)
	if not hold then return end
	if hold.mode == "key" and input.KeyCode == Enum.KeyCode.Q then finish()
	elseif hold.mode == "pad" and input.KeyCode == Enum.KeyCode.ButtonY then finish()
	elseif (hold.mode == "touch" or hold.mode == "button") and input == hold.input then finish()
	elseif hold.mode == "button" and hold.input and hold.input.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseButton1 then finish() end
end)
-- phones: hold the action HUD's BLESSING button; PC: hold the Q square (KitAbilityUI.AbilityBtn)
local hooked = setmetatable({}, { __mode = "k" })
local function hook(b, mode)
	if not b or hooked[b] then return end
	hooked[b] = true
	b.InputBegan:Connect(function(input)
		if not isInfinity() then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			begin(mode, input)
		end
	end)
end
task.spawn(function()
	while true do
		local pg = player:FindFirstChildOfClass("PlayerGui")
		local hud = pg and pg:FindFirstChild("SOPActionHUD")
		local b = hud and hud:FindFirstChild("BlessingButton", true)
		if b and b:IsA("GuiObject") then hook(b, "touch") end
		local ku = pg and pg:FindFirstChild("KitAbilityUI")
		local sq = ku and ku:FindFirstChild("AbilityBtn", true)
		if sq and sq:IsA("GuiObject") then hook(sq, "button") end
		task.wait(1)
	end
end)
player:GetAttributeChangedSignal("CurrentKit"):Connect(function() if hold then hold = nil end end)
player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then hold = nil cooldownUntil = 0 end end)

-- KitAbilityUI (Q square click / BLESSING button tap) calls this for Infinity: a hold that just ran already handled the press;
-- anything else (a plain click with no hold seen) is a tap = a quick shot.
_G.SOPInfinitySingularity = {
	fromButton = function()
		if hold then return end
		if os.clock() - lastEnd < 0.5 then return end
		if cancelledActivation then return end
		if begin("tap", nil) then local my = hold task.delay(0.05, function() finish(my) end) end
	end,
	holding = function() return hold ~= nil end,
}
````
