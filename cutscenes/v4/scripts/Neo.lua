-- Neo (Tab, Nov 3 2026, cutscenes v2): the shared 2D cutscene ENGINE + the Anime-Adventures-style REVEAL for the Legendary+ blessing
-- cutscenes (Sol's RNG style: flat neon emblem, one hue, rings + rays + motif swarm, typed spaced text, build -> silence -> HIT).
-- A scene module returns { key, T, build(N), frame(N, t) }: build() makes its elements once, frame() sets every element as a pure function
-- of t (seconds). This module draws them as ImageLabels / TextLabels / Frames on the cutscene's own root (a few hundred props per frame,
-- no particles, no 3D), then shows the reveal: the blessing's real rig in its idle pose in a ViewportFrame inside a glowing radial burst,
-- the name (FredokaOne, white), the rarity (gradient), "(Click anywhere to continue)". A click/tap anywhere closes it. No skip.
-- Played by StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> scene.play2D -> Neo.play).
local Neo = {}

local IMG = { be_axe = 0, be_helm = 0, be_main = 0, bubble = 0, ch_main = 0, cracks = 0, g_burst = 0, g_dot = 0, g_glint = 0, g_glow = 0, g_rays = 0, g_ring = 0, g_smoke = 0, g_streak = 0, g_vign = 0, in_lock = 0, in_main = 0, in_visor = 0, ju_coin = 0, ju_dagger = 0, ju_main = 0, kw_enter = 0, kw_key = 0, kw_main = 0, kw_mouse = 0, magic = 0, ne_hand = 0, ne_main = 0, ne_rib = 0, ne_skull = 0, ph_feather = 0, ph_main = 0, rune_ring = 0, scan = 0, se_eye = 0, se_feather = 0, se_main = 0, se_wing = 0, shard1 = 0, shard2 = 0, shard3 = 0,
	bers_axe = 0, bers_helm = 0, inf_symbol = 0, judas_coin = 0, judas_dagger = 0, kw_keyboard = 0, kw_keycap = 0, necro_hand = 0, necro_ribcage = 0, necro_skull = 0, necro_staff = 0, phoenix_bird = 0, phoenix_feather = 0, seraph_eye = 0, seraph_wings = 0, kw_enter1 = 0, kw_mouse1 = 0 }
Neo.IMG = IMG
local IDLE = { ["Keyboard Warrior"] = 0, Phoenix = 0, Judas = 0, Berserker = 0,
	Infinity = 0, Necromancer = 0, Seraph = 0, Chronos = 0 }
local FONTS = { mono = "RobotoMono", serif = "Garamond", bodoni = "Bodoni", tech = "Michroma", goth = "GrenzeGotisch", fond = "Fondamento", fred = "FredokaOne",
	creep = "Creepster", bang = "Bangers", marker = "PermanentMarker", code = "Code", antique = "Antique", scifi = "SciFi", sarp = "Sarpanch" }

-- ===== maths shared with the scenes =====
local M = {}
Neo.M = M
function M.clamp01(x) if x < 0 then return 0 elseif x > 1 then return 1 end return x end
function M.lin(t, a, b) return M.clamp01((t - a) / (b - a)) end
function M.smooth(x) x = M.clamp01(x) return x * x * (3 - 2 * x) end
function M.out3(x) x = M.clamp01(x) return 1 - (1 - x) ^ 3 end
function M.in3(x) x = M.clamp01(x) return x ^ 3 end
function M.outBack(x) x = M.clamp01(x) local c = 1.9 return 1 + (c + 1) * (x - 1) ^ 3 + c * (x - 1) ^ 2 end
function M.lerp(a, b, x) return a + (b - a) * x end
function M.hash(n) local s = math.sin(n * 127.1 + 311.7) * 43758.5453 return s - math.floor(s) end
function M.noise(t, seed) -- smooth 1D value noise in -1..1
	local i = math.floor(t) local f = t - i local u = f * f * (3 - 2 * f)
	return (M.lerp(M.hash(i + seed * 17.13), M.hash(i + 1 + seed * 17.13), u)) * 2 - 1
end
function M.pulse(t, at, len) if t < at or t > at + len then return 0 end return 1 - (t - at) / len end
function M.win(t, a, b, fi, fo) -- 0..1 window with fade-in fi and fade-out fo
	if t < a or t > b then return 0 end
	local v = 1
	if fi and fi > 0 then v = math.min(v, (t - a) / fi) end
	if fo and fo > 0 then v = math.min(v, (b - t) / fo) end
	return M.clamp01(v)
end
function M.rgb(r, g, b) return { r / 255, g / 255, b / 255 } end
function M.mix(c1, c2, x) return { M.lerp(c1[1], c2[1], x), M.lerp(c1[2], c2[2], x), M.lerp(c1[3], c2[3], x) } end
M.WHITE = { 1, 1, 1 }
M.BLACK = { 0, 0, 0 }

-- ===== element store (backend-agnostic) =====
-- an element: { k = "img"|"rect"|"text", img, x, y, s, ar, rot, col, a, z, screen, text, font, ts, scol, sa }
local function newState()
	return { els = {}, cam = { x = 0, y = 0, z = 1, rot = 0 } }
end
local function mk(N, k, o)
	local e = { k = k, x = 0, y = 0, s = 0.1, ar = 1, rot = 0, col = M.WHITE, a = 0, z = 1, screen = false }
	for kk, v in pairs(o or {}) do e[kk] = v end
	table.insert(N.els, e)
	e.i = #N.els
	return e
end
local function api(N)
	N.M = M
	function N.typeLine(...) return Neo.typeLine(...) end
	function N.img(img, o) o = o or {} o.img = img return mk(N, "img", o) end
	function N.rect(o) return mk(N, "rect", o) end
	function N.text(str, o) o = o or {} o.text = str return mk(N, "text", o) end
	-- v4: a circle outline (Frame + UICorner + UIStroke). s = diameter, ar = width/height, th = stroke thickness (height units)
	function N.ring(o) return mk(N, "ring", o) end
	-- v4: a filled dot (rect with round corners)
	function N.dot(o) o = o or {} o.round = true return mk(N, "rect", o) end
	-- spaced line of letters (one element per letter, centred at x,y; adv = advance per letter in height units)
	function N.letters(str, o)
		local out = {}
		local n = utf8.len(str) or #str
		local i = 0
		-- per-letter advance (narrow I / 1 / l, wide M / W) so spaced titles keep even gaps
		local WID = { I = 0.55, ["1"] = 0.6, l = 0.55, i = 0.55, M = 1.12, W = 1.15, [" "] = 0.8 }
		local xs, tot = {}, 0
		for _, cp in utf8.codes(str) do local ch = utf8.char(cp) local w = (WID[ch] or 1) * o.adv table.insert(xs, tot + w / 2) tot += w end
		for _, cp in utf8.codes(str) do
			i += 1
			local ch = utf8.char(cp)
			local e = mk(N, "text", { text = ch, font = o.font, ts = o.ts, col = o.col, z = o.z or 20, screen = o.screen, scol = o.scol, sa = o.sa })
			e.bx = xs[i] - tot / 2
			e.by = 0
			e.ch = ch
			table.insert(out, e)
		end
		out.n = n
		return out
	end
	return N
end
Neo.newState = newState
Neo.api = api

-- type-on + crumble helper for a letters() line: typed from t0 at cps letters/s, centred at (x,y); crumbles from tc (letters fall + spin)
function Neo.typeLine(L, t, x, y, t0, cps, tc, alpha, jitter)
	local n = L.n
	for i, e in ipairs(L) do
		local ti = t0 + (i - 1) / cps
		local on = (t >= ti) and 1 or 0
		local pop = M.pulse(t, ti, 0.12)
		local a = on * (alpha or 1)
		local dx, dy, r = 0, 0, 0
		if tc and t > tc then
			local u = t - tc - M.hash(i * 3.1) * 0.25
			if u > 0 then
				dx = (M.hash(i * 7.7) - 0.5) * 0.5 * u
				dy = 0.9 * u * u + 0.05 * u
				r = (M.hash(i * 5.3) - 0.5) * 400 * u
				a = a * M.clamp01(1 - u / 0.9)
			end
		end
		local jx = jitter and (M.noise(t * 14, i) * jitter) or 0
		e.x = x + e.bx + dx + jx
		e.y = y + e.by + dy - pop * 0.006
		e.rot = r
		e.a = a
		e.ts = e.ts0 or e.ts
	end
end

-- ===================================================================================================================
-- ROBLOX BACKEND (skipped when this module runs outside Roblox, e.g. the offline preview)
-- ===================================================================================================================
local IS_RBX = (typeof ~= nil) and (game ~= nil) and pcall(function() return game:GetService("RunService") end)
if not IS_RBX then return Neo end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local function A(id) return "rbxassetid://" .. tostring(id) end
local function C3(c) return Color3.new(c[1], c[2], c[3]) end

local function makeInst(N, e, stage, lockFont, faceOf)
	local o
	if e.k == "img" then
		o = Instance.new("ImageLabel")
		o.BackgroundTransparency = 1
		o.Image = A(IMG[e.img] or 0)
		o.ScaleType = Enum.ScaleType.Stretch
	elseif e.k == "rect" then
		o = Instance.new("Frame")
		o.BorderSizePixel = 0
		if e.round then local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = o end
		if e.grad then
			-- v4: transparency gradients for streaks / rays / beams / fog bands. "x": fade both ends along x, "x1": solid at x=0 fading to x=1,
			-- "y": fade both ends along y, "y1": solid at top fading down
			local g = Instance.new("UIGradient")
			local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
			if e.grad == "x" or e.grad == "y" then g.Transparency = NS({ NK(0, 1), NK(0.5, 0), NK(1, 1) })
			else g.Transparency = NS({ NK(0, 0), NK(1, 1) }) end
			if e.grad == "y" or e.grad == "y1" then g.Rotation = 90 end
			g.Parent = o
		end
	elseif e.k == "ring" then
		o = Instance.new("Frame")
		o.BorderSizePixel = 0
		o.BackgroundTransparency = 1
		local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = o
		local sk = Instance.new("UIStroke") sk.ApplyStrokeMode = Enum.ApplyStrokeMode.Border sk.LineJoinMode = Enum.LineJoinMode.Round sk.Parent = o
		e._stroke = sk
	else
		o = Instance.new("TextLabel")
		o.BackgroundTransparency = 1
		o.TextScaled = false
		o.TextSize = 64
		o.Text = e.text
		o.TextXAlignment = Enum.TextXAlignment.Center
		o.TextYAlignment = Enum.TextYAlignment.Center
		o.TextStrokeTransparency = 1
		local sc = Instance.new("UIScale")
		sc.Parent = o
		e._scale = sc
	end
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	o.BorderSizePixel = 0
	o.Visible = false
	o.ZIndex = e.z or 1
	o.Parent = stage
	if e.k == "text" then
		local face = faceOf(Enum.Font[FONTS[e.font or "serif"] or "Garamond"], Enum.FontWeight.Bold)
		lockFont(o, face)
	end
	e._o = o
	e._last = {}
end

local function apply(N, W, H)
	local cam = N.cam
	local cr, sr = math.cos(math.rad(cam.rot or 0)), math.sin(math.rad(cam.rot or 0))
	for _, e in ipairs(N.els) do
		local o = e._o
		if o then
			local a = e.a or 0
			if a <= 0.004 then
				if o.Visible then o.Visible = false end
			else
				local x, y, s, rot = e.x, e.y, e.s, e.rot or 0
				if not e.screen then
					local dx, dy = (x - cam.x) * cam.z, (y - cam.y) * cam.z
					x, y = dx * cr - dy * sr, dx * sr + dy * cr
					s = s * cam.z
					rot = rot + (cam.rot or 0)
				end
				local L = e._last
				if e.k == "text" then
					local ts = (e.ts or 0.05) * (e.screen and 1 or cam.z) * H
					o.Position = UDim2.new(0.5, x * H, 0.5, y * H)
					o.Size = UDim2.fromOffset(64 * 1.6, 64 * 1.3)
					e._scale.Scale = ts / 64
					if L.t ~= e.text then o.Text = e.text L.t = e.text end
					o.TextColor3 = C3(e.col or M.WHITE)
					o.TextTransparency = 1 - a
					if e.scol then o.TextStrokeColor3 = C3(e.scol) o.TextStrokeTransparency = 1 - a * (e.sa or 0.6) end
					o.Rotation = rot
				else
					local zf = e.screen and 1 or (cam.z or 1) -- v4: explicit w/h scale with the camera too
					local w = (e.w and e.w * zf or (s * (e.ar or 1))) * H
					local h = (e.h and e.h * zf or s) * H
					if e.k == "rect" and e.full then w, h, x, y = W / H * 1.2 * H, H * 1.2, 0, 0 end
					o.Position = UDim2.new(0.5, x * H, 0.5, y * H)
					o.Size = UDim2.fromOffset(w, h)
					o.Rotation = rot
					if e.k == "ring" then
						local sk = e._stroke
						sk.Thickness = math.max(1, (e.th or 0.004) * (e.screen and 1 or cam.z) * H)
						sk.Color = C3(e.col or M.WHITE)
						sk.Transparency = 1 - a
					elseif e.k == "img" then
						o.ImageColor3 = C3(e.col or M.WHITE)
						o.ImageTransparency = 1 - a
						if L.img ~= e.img then o.Image = A(IMG[e.img] or 0) L.img = e.img end
					else
						o.BackgroundColor3 = C3(e.col or M.WHITE)
						o.BackgroundTransparency = 1 - a
					end
				end
				if (e.z or 1) ~= L.z then o.ZIndex = e.z or 1 L.z = e.z end
				if not o.Visible then o.Visible = true end
			end
		end
	end
end

-- rarity gradient colours (the roll screen's own): LEGENDARY gold, MYTHICAL pink, CELESTIAL pale gold
local function rarityColors(r)
	if r == "MYTHICAL" then return { Color3.fromRGB(255, 163, 210), Color3.fromRGB(255, 111, 181), Color3.fromRGB(176, 120, 255) } end
	if r == "CELESTIAL" then return { Color3.fromRGB(255, 250, 220), Color3.fromRGB(255, 226, 120), Color3.fromRGB(140, 210, 255) } end
	return { Color3.fromRGB(255, 226, 90), Color3.fromRGB(255, 174, 31), Color3.fromRGB(255, 120, 10) }
end
local function title(s) return (string.gsub(string.lower(s), "^%l", string.upper)) end

-- ===== REVEAL (Anime Adventures style) =====
function Neo.reveal(ctx, blessing, rarity, hue, onClose)
	local root = ctx.root
	local st = ctx.st
	local lockFont, faceOf = ctx.lockFont, ctx.faceOf
	local layer = Instance.new("Frame")
	layer.Name = "Reveal"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundColor3 = Color3.new(0, 0, 0)
	layer.BackgroundTransparency = 1
	layer.BorderSizePixel = 0
	layer.ZIndex = 6000
	pcall(function() RunService:UnbindFromRenderStep("SOPBlessingCutscene") end)
	for _, ch in ipairs(root:GetChildren()) do if ch:IsA("GuiObject") then ch.Visible = false end end
	layer.Parent = root
	-- v4 (owner, Nov 3): the lobby must NOT show through. Fully opaque backdrop: a deep hue-tinted black under the burst.
	root.BackgroundTransparency = 0
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1) dim.BorderSizePixel = 0 dim.BackgroundColor3 = Color3.new(0.02 + hue[1] * 0.04, 0.025 + hue[2] * 0.04, 0.07 + hue[3] * 0.04) -- deep night-blue (a warm hue*0.1 read brown) dim.BackgroundTransparency = 0
	dim.ZIndex = 200 dim.Parent = layer
	local wflash = Instance.new("Frame") -- carries the cutscene's white-out into the reveal (no hard cut to the world)
	wflash.Size = UDim2.fromScale(1, 1) wflash.BorderSizePixel = 0 wflash.BackgroundColor3 = Color3.new(1, 1, 1) wflash.BackgroundTransparency = 0
	wflash.ZIndex = 240 wflash.Parent = layer
	local hueC = Color3.new(hue[1], hue[2], hue[3])
	local function im(key, z, size, col, tr)
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1 i.Image = A(IMG[key] or 0) i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.fromScale(0.5, 0.44) i.SizeConstraint = Enum.SizeConstraint.RelativeYY i.Size = UDim2.fromScale(size, size)
		i.ImageColor3 = col i.ImageTransparency = tr i.ZIndex = z i.Parent = layer
		return i
	end
	local rays = im("g_rays", 201, 1.9, hueC, 0.15)
	local rays2 = im("g_rays", 201, 1.6, Color3.new(1, 1, 1), 0.55)
	local glow = im("g_glow", 202, 1.35, hueC, 0.05)
	local fill = im("g_glow", 202, 0.95, hueC:Lerp(Color3.new(1, 1, 1), 0.35), 0.25)
	local bubble = im("bubble", 203, 0.8, hueC:Lerp(Color3.new(1, 1, 1), 0.6), 0.0)
	local core = im("g_glow", 203, 0.75, Color3.new(1, 1, 1), 0.55)
	local sparks = {}
	for i = 1, 14 do
		local s = im("g_glint", 207, 0.05, Color3.new(1, 1, 1), 1)
		sparks[i] = s
	end
	-- the real rig, idle, in a ViewportFrame
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1 vp.AnchorPoint = Vector2.new(0.5, 0.5) vp.Position = UDim2.fromScale(0.5, 0.45)
	vp.SizeConstraint = Enum.SizeConstraint.RelativeYY vp.Size = UDim2.fromScale(0.56, 0.56) vp.ZIndex = 205
	vp.Ambient = Color3.fromRGB(190, 190, 200) vp.LightColor = Color3.fromRGB(255, 255, 255) vp.LightDirection = Vector3.new(-0.4, -0.6, -1)
	vp.Parent = layer
	local wm = Instance.new("WorldModel") wm.Parent = vp
	local vcam = Instance.new("Camera") vcam.FieldOfView = 30 vcam.Parent = vp vp.CurrentCamera = vcam
	local rig
	pcall(function()
		local folder = RS:FindFirstChild("SOPBlessingCutsceneRigs") or RS:WaitForChild("SOPBlessingCutsceneRigs", 3)
		local src = folder and folder:FindFirstChild(blessing)
		if not src then local f2 = RS:FindFirstChild("SOPCutsceneRigs") src = f2 and f2:FindFirstChild(blessing) end
		if src then
			rig = src:Clone()
			for _, d in ipairs(rig:GetDescendants()) do
				if d:IsA("LuaSourceContainer") then d:Destroy() elseif d:IsA("BasePart") then d.Anchored = false d.CanCollide = false end
			end
			local hrp = rig:FindFirstChild("HumanoidRootPart")
			if hrp then hrp.Anchored = true end
			rig:PivotTo(CFrame.new(0, 0, 0))
			rig.Parent = wm
			local cf, size = rig:GetBoundingBox()
			local h = math.max(size.Y, 4)
			local dist = (h * 0.5) / math.tan(math.rad(15)) * 1.32
			-- v643: face the camera along the rig's own front (its root part / head look vector), not the model pivot: one rig's
			-- pivot is turned 180 degrees and the reveal showed its back
			local face = Vector3.new(0, 0, -1)
			local fp = rig:FindFirstChild("HumanoidRootPart") or rig:FindFirstChild("Torso") or rig:FindFirstChild("Head")
			if fp and fp:IsA("BasePart") then
				local lv = fp.CFrame.LookVector
				local flat = Vector3.new(lv.X, 0, lv.Z)
				if flat.Magnitude > 0.1 then face = flat.Unit end
			end
			local c = cf.Position + Vector3.new(0, h * 0.02, 0)
			vcam.CFrame = CFrame.lookAt(c + face * dist, c)
			local hum = rig:FindFirstChildOfClass("Humanoid")
			if hum and IDLE[blessing] then
				local an = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
				local anim = Instance.new("Animation") anim.AnimationId = A(IDLE[blessing])
				local tr = an:LoadAnimation(anim) tr.Looped = true tr:Play(0)
			end
		end
	end)
	-- texts
	local function tl(txt, y, hgt, z)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1 t.AnchorPoint = Vector2.new(0.5, 0.5) t.Position = UDim2.fromScale(0.5, y)
		t.Size = UDim2.fromScale(0.9, hgt) t.TextScaled = true t.Text = txt t.TextColor3 = Color3.new(1, 1, 1) t.ZIndex = z or 210
		t.Parent = layer
		lockFont(t, faceOf(Enum.Font.FredokaOne, Enum.FontWeight.Bold))
		local s = Instance.new("UIStroke") s.Color = Color3.fromRGB(20, 12, 30) s.Thickness = 3 s.Transparency = 0 s.Parent = t
		return t, s
	end
	local name = tl(blessing, 0.70, 0.072)
	local rar, rs = tl(title(rarity or "LEGENDARY"), 0.765, 0.05)
	local cols = rarityColors(rarity)
	local gr = Instance.new("UIGradient") gr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, cols[1]), ColorSequenceKeypoint.new(0.5, cols[2]), ColorSequenceKeypoint.new(1, cols[3]) }) gr.Parent = rar
	local hint, hs = tl("(Click anywhere to continue)", 0.808, 0.026)
	hs.Thickness = 2
	-- open: pop in
	local t0 = os.clock()
	local closed = false
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1) btn.BackgroundTransparency = 1 btn.Text = "" btn.ZIndex = 250 btn.AutoButtonColor = false btn.Parent = layer
	local function close()
		if closed then return end
		if os.clock() - t0 < 0.8 then return end
		closed = true
		pcall(function() RunService:UnbindFromRenderStep("SOPNeoReveal") end)
		onClose()
	end
	btn.Activated:Connect(close)
	table.insert(st.conns, UIS.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then close() end
	end))
	RunService:BindToRenderStep("SOPNeoReveal", Enum.RenderPriority.Last.Value, function()
		if closed or st.done then pcall(function() RunService:UnbindFromRenderStep("SOPNeoReveal") end) return end
		local t = os.clock() - t0
		local pop = M.outBack(M.lin(t, 0, 0.45))
		rays.Rotation = t * 8 rays2.Rotation = -t * 5
		rays.Size = UDim2.fromScale(1.9 * pop, 1.9 * pop) rays2.Size = UDim2.fromScale(1.6 * pop, 1.6 * pop)
		local br = 0.5 + 0.5 * math.sin(t * 2.2)
		glow.ImageTransparency = 0.05 + 0.12 * br
		bubble.Size = UDim2.fromScale(0.8 * pop * (1 + 0.012 * math.sin(t * 2.2)), 0.8 * pop * (1 + 0.012 * math.sin(t * 2.2)))
		fill.Size = UDim2.fromScale(0.95 * pop, 0.95 * pop) fill.ImageTransparency = 0.25 + 0.1 * br
		vp.Size = UDim2.fromScale(0.56 * pop, 0.56 * pop)
		local flash = 1 - M.lin(t, 0, 0.35)
		dim.BackgroundTransparency = 0
		core.ImageTransparency = 0.55 - 0.5 * flash
		for i, s in ipairs(sparks) do
			local ph = (t * 0.6 + M.hash(i) * 3) % 1.6
			local ang = M.hash(i * 2.3) * math.pi * 2
			local r = 0.18 + 0.22 * M.hash(i * 4.1)
			s.Position = UDim2.new(0.5, 0, 0.44, 0) + UDim2.fromScale(0, 0)
			s.Position = UDim2.new(0.5 + math.cos(ang) * r * 0.5625, 0, 0.44 + math.sin(ang) * r, 0)
			local tw = math.sin(ph / 1.6 * math.pi)
			s.ImageTransparency = 1 - tw * 0.9
			s.Size = UDim2.fromScale(0.03 + 0.03 * tw, 0.03 + 0.03 * tw)
			s.ImageColor3 = (i % 3 == 0) and hueC or Color3.new(1, 1, 1)
		end
		wflash.BackgroundTransparency = M.smooth(M.lin(t, 0.05, 0.5))
		wflash.Visible = t < 0.55
		local tp = M.out3(M.lin(t, 0.15, 0.5))
		name.TextTransparency = 1 - tp name.Position = UDim2.fromScale(0.5, 0.70 + 0.02 * (1 - tp))
		rar.TextTransparency = 1 - M.out3(M.lin(t, 0.3, 0.65)) rs.Transparency = rar.TextTransparency
		gr.Offset = Vector2.new(math.sin(t * 1.5) * 0.25, 0)
		hint.TextTransparency = 1 - M.out3(M.lin(t, 0.6, 1.0)) * (0.75 + 0.25 * math.sin(t * 3))
		hs.Transparency = hint.TextTransparency
	end)
end

-- ===== PLAY: the cutscene, then the reveal =====
function Neo.play(ctx, scene)
	local st, root = ctx.st, ctx.root
	local info = st.info or {}
	local blessing = info.blessing or scene.blessing
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = 0
	local stage = Instance.new("Frame")
	stage.Name = "NeoStage" stage.Size = UDim2.fromScale(1, 1) stage.BackgroundTransparency = 1 stage.ClipsDescendants = true stage.Parent = root
	local N = api(newState())
	scene.build(N)
	for _, e in ipairs(N.els) do makeInst(N, e, stage, ctx.lockFont, ctx.faceOf) end
	-- preload the scene's images (short wait; the cutscene opens on black so a late texture only shows a beat later)
	pcall(function()
		local list = {}
		local seen = {}
		for _, e in ipairs(N.els) do if e._o and e.k == "img" and not seen[e.img] then seen[e.img] = true table.insert(list, e._o) end end
		for _, k in ipairs({ "g_rays", "g_glow", "bubble", "g_glint" }) do local i = Instance.new("ImageLabel") i.Image = A(IMG[k] or 0) table.insert(list, i) end
		local done = false
		task.spawn(function() pcall(function() ContentProvider:PreloadAsync(list) end) done = true end)
		local t0 = os.clock()
		while not done and os.clock() - t0 < 0.7 do task.wait(0.05) end
	end)
	if st.done then return end
	local t0 = os.clock()
	local ended = false
	local trk = st.bank and st.bank.s and st.bank.s.track
	if trk then pcall(function() trk.TimePosition = 0 trk:Play() end) end
	local fired = {}
	RunService:BindToRenderStep("SOPBlessingCutscene", Enum.RenderPriority.Last.Value, function()
		if st.done or ended then return end
		local t = os.clock() - t0
		-- v4: audio cues re-cut the scene's (already approved) track to the new beats: at scene time c.at, jump the track to c.pos
		if trk and scene.cues then
			for ci, c in ipairs(scene.cues) do
				if not fired[ci] and t >= c.at then fired[ci] = true pcall(function() trk.TimePosition = c.pos end) end
			end
		end
		if t >= scene.T then
			ended = true
			pcall(function() RunService:UnbindFromRenderStep("SOPBlessingCutscene") end)
			stage:Destroy()
			Neo.reveal(ctx, blessing, info.rarity or scene.rarity, scene.hue or { 1, 1, 1 }, function() ctx.close() end)
			return
		end
		local sz = root.AbsoluteSize
		local ok, err = pcall(scene.frame, N, t)
		if not ok then warn("[Neo] " .. tostring(err)) end
		apply(N, sz.X, sz.Y)
	end)
end

return Neo
