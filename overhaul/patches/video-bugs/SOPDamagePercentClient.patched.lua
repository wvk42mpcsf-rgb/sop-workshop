-- SOPDamagePercentClient (StarterPlayerScripts, LocalScript) - PATCHED Dec 12 2026 (video-bug pass).
-- Owner saw a fighter with three stacked % tags ("0%0%0%"). Only this script makes % tags, so the likeliest
-- cause is more than one copy of this script running at once in the place (the place has known duplicate scripts).
-- PATCH: one guard. A copy that starts and finds a marker Folder named SOPDamagePctClientMarker already in
-- PlayerGui does nothing, and the winning copy sweeps any orphan SOPDmgTag billboards left behind by a dead
-- run. Nothing else changed from snapshot v1405.
-- SOPDamagePercentClient (StarterPlayerScripts, LocalScript) - Tab, Nov 10 2026. the owner 12:42 + 12:47 PM: Smash Bros style damage %.
-- LOOKS ONLY. The server owns the number (attribute SOPDamagePct on each fighter model, raised by CombatUtil.dmgHit, reset by
-- SOPDamagePercentServer); this script never fires a remote and never touches knockback.
--   * a big bold "37%" above every OTHER fighter in the round (players + bots): white 0-49, yellow 50-99, orange 100-149,
--     red 150+, with a small pop + shake when it goes up. Hidden on an invisible Phantom.
--   * YOUR % big on your screen: white panel, navy border, gold underline, bottom-centre right above the hotbar and the
--     meters (moves left of the hotbar if that stack is tall), so it never sits on the phone buttons.
--   * the first round you play in a server: a small one-time "DAMAGE %" card above your % ("Every hit raises your %.
--     Higher % = you fly farther!"), gone after 4.5 s.
--   * hit feedback that grows with the %: a hit spark (bigger + hotter colour), a punch sound (lower + louder), and on YOUR
--     hits a small camera shake from 100% and a soft red edge flash from 150%.
-- Settings: Particles Off = no sparks; Low Detail = small spark only; Reduced Motion / Camera Shake off = no shake and no
-- number wobble; Screen Flash off = no red flash. Max 14 spark parts alive.
-- SWITCH: ReplicatedStorage.DamagePercent = false hides all of it (and the server stops adding %).
-- LookFixNov10d (Tab, Nov 10 2026 11:30 PM; the owner 11:29 PM: "what I want is for the % to be on the player's heads not sum
-- unnecessary gui"): with ReplicatedStorage.LookFixNov10d = true the % is ONLY above heads. The white own-% panel and the
-- one-time "DAMAGE %" card are gone; YOUR % shows above YOUR head too (same tag as everyone's). The tags are a bit bigger up
-- close and smaller far away (clamped, never huge), and now reach across the whole arena (450 studs, was 150). The hit spark,
-- punch sound, shake and the red edge flash at 150%+ stay. LookFixNov10d = false -> v1014 exactly.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Debris = game:GetService("Debris")

local lp = Players.LocalPlayer
if not lp then return end
local pg = lp:WaitForChild("PlayerGui")

-- Dec 12 PATCH: single-instance guard (see header note). Also sweeps orphan tags from a dead prior run.
do
	local marker = pg:FindFirstChild("SOPDamagePctClientMarker")
	if marker then return end
	marker = Instance.new("Folder")
	marker.Name = "SOPDamagePctClientMarker"
	marker.Parent = pg
	for _, stray in ipairs(pg:GetDescendants()) do
		if stray.Name == "SOPDmgTag" then stray:Destroy() end
	end
end

local okF, F = pcall(function() return require(RS:WaitForChild("SOPFeelCore", 20)) end)
if not okF or type(F) ~= "table" then F = nil end
local okA, A = pcall(function() return require(RS:WaitForChild("SOPAudio", 20)) end)
if not okA or type(A) ~= "table" then A = nil end

local ATTR = "SOPDamagePct"
local FONT = Enum.Font.FredokaOne
local NAVY = Color3.fromHex("1E2A4A")
local GOLD = Color3.fromHex("F5B73B")
local WHITE = Color3.new(1, 1, 1)
local HIT_SND = "rbxassetid://9117969687" -- the game's own punch (SOPBlessingFXPlus SND.Punch)

-- ===== settings =====
local function st(a) return lp:GetAttribute(a) end
local function visOff() return st("DisableVisualEffects") == true end
local function lowDetail() return st("LowDetailMode") == true end
local function flashOff() return st("ScreenFlash") == false end
local function motionOff() return st("ReducedMotion") == true or st("CameraShake") == false end
local function on()
	local v = RS:FindFirstChild("DamagePercent")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end

-- ===== device =====
local function vpSize() local c = Workspace.CurrentCamera return c and c.ViewportSize or Vector2.new(1280, 720) end
local function device()
	local ten = false pcall(function() ten = GuiService:IsTenFootInterface() end)
	if ten then return "console" end
	if UIS.TouchEnabled and not UIS.MouseEnabled then
		local v = vpSize()
		return math.min(v.X, v.Y) < 500 and "phone" or "tablet"
	end
	return "pc"
end
local SIZES = { -- tag w,h,stroke | hud w,h
	phone = { 58, 28, 1.8, 92, 44 }, tablet = { 66, 32, 2, 108, 52 }, pc = { 76, 36, 2.2, 140, 64 }, console = { 86, 40, 2.4, 156, 72 },
}
local function sz() return SIZES[device()] or SIZES.pc end
local function lookD() local v = RS:FindFirstChild("LookFixNov10d") return v ~= nil and v:IsA("BoolValue") and v.Value == true end
-- LookFixNov10d: tag size by distance from the camera: full size within NEAR studs, shrinking to MINK of it at FAR studs
local D_NEAR, D_FAR, D_MINK, D_MAXK, D_MAXDIST = 28, 260, 0.62, 1.08, 450

-- ===== colours =====
local TIER = { Color3.new(1, 1, 1), Color3.fromHex("FFD83B"), Color3.fromHex("FF9A2E"), Color3.fromHex("FF3B3B") }
local function tier(p) if p >= 150 then return 4 elseif p >= 100 then return 3 elseif p >= 50 then return 2 end return 1 end
local function pctOf(m)
	local v = m and m:GetAttribute(ATTR)
	if type(v) ~= "number" or v ~= v then return 0 end
	return math.clamp(math.floor(v + 0.5), 0, 999)
end
local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

-- ===== number pop (shared by the tags and the HUD) =====
local function pop(lbl, scale, add)
	if not lbl or not lbl.Parent then return end
	local k = math.clamp(add / 22, 0.3, 1)
	scale.Scale = 1 + 0.45 * k
	tw(scale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	if not motionOff() then
		local amp = 6 + 8 * k
		task.spawn(function()
			for i = 1, 4 do
				if not lbl.Parent then return end
				lbl.Rotation = (i % 2 == 0 and -1 or 1) * amp * (1 - (i - 1) / 4)
				task.wait(0.035)
			end
			if lbl.Parent then lbl.Rotation = 0 end
		end)
	end
end

-- ===== the HUD (your own %) =====
local hud = Instance.new("ScreenGui")
hud.Name = "SOPDamagePercentHUD"
hud.ResetOnSpawn = false
hud.IgnoreGuiInset = true
hud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hud.DisplayOrder = 5
hud.Enabled = false
hud.Parent = pg
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.BackgroundColor3 = WHITE
panel.BorderSizePixel = 0
panel.Active = false
panel.Parent = hud
local panelCorner = Instance.new("UICorner") panelCorner.CornerRadius = UDim.new(0, 12) panelCorner.Parent = panel
local pStroke = Instance.new("UIStroke")
pStroke.Color = NAVY
pStroke.Thickness = 3
pStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
pStroke.Parent = panel
local accent = Instance.new("Frame")
accent.Name = "Gold"
accent.AnchorPoint = Vector2.new(0.5, 1)
accent.Position = UDim2.new(0.5, 0, 1, -5)
accent.Size = UDim2.new(1, -22, 0, 4)
accent.BackgroundColor3 = GOLD
accent.BorderSizePixel = 0
accent.Parent = panel
local accentCorner = Instance.new("UICorner") accentCorner.CornerRadius = UDim.new(1, 0) accentCorner.Parent = accent
local num = Instance.new("TextLabel")
num.Name = "Pct"
num.AnchorPoint = Vector2.new(0.5, 0.5)
num.Position = UDim2.new(0.5, 0, 0.5, -2)
num.Size = UDim2.new(1, -14, 1, -14)
num.BackgroundTransparency = 1
num.Font = FONT
num.TextScaled = true
num.Text = "0%"
num.TextColor3 = NAVY
num.Parent = panel
local numStroke = Instance.new("UIStroke")
numStroke.Color = NAVY
numStroke.Thickness = 0
numStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
numStroke.Parent = num
local numScale = Instance.new("UIScale")
numScale.Parent = num
local flash = Instance.new("Frame")
flash.Name = "HitFlash"
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundTransparency = 1
flash.BackgroundColor3 = Color3.fromHex("FF2A2A")
flash.BorderSizePixel = 0
flash.Active = false
flash.ZIndex = 0
flash.Parent = hud
local flashGrad = Instance.new("UIGradient")
flashGrad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 1), NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(1, 0) })
flashGrad.Parent = flash

local function hudColour(p)
	local t = tier(p)
	num.TextColor3 = t == 1 and NAVY or TIER[t]
	numStroke.Thickness = t == 1 and 0 or (device() == "phone" and 1.6 or 2)
end
local function setHud(p)
	num.Text = tostring(p) .. "%"
	hudColour(p)
end
setHud(0)

-- where the panel goes: right above whatever sits bottom-centre (hotbar, its toggle, the blessing meters, a meter item's pill)
local AVOID = { { "BackpackHUD", "Hotbar" }, { "BackpackHUD", "Toggle" }, { "BackpackHUD", "Overflow" }, { "KitAbilityUI", "WaterMeter" },
	{ "KitAbilityUI", "AirMeter" }, { "SeraphFlightV2UI", "SeraphMeter" }, { "SOPMeterBar", "*" },
	{ "BackpackHUD", "NextItemTimer", tune = true } } -- Nov 10 2026 TuneNov10b: the % panel sat ON the NEXT ITEM pill on phones; it now sits above it
local function tunedB() local b = RS:FindFirstChild("TuneNov10b") return b ~= nil and b:IsA("BoolValue") and b.Value == true end
local function shown(o)
	local x = o
	while x and x ~= pg do
		if x:IsA("GuiObject") and not x.Visible then return false end
		if x:IsA("ScreenGui") then return x.Enabled end
		x = x.Parent
	end
	return false
end
local function avoidRects()
	local out = {}
	local tb = tunedB()
	for _, a in ipairs(AVOID) do
		local g = (tb or not a.tune) and pg:FindFirstChild(a[1])
		if g then
			local list = {}
			if a[2] == "*" then for _, c in ipairs(g:GetChildren()) do if c:IsA("GuiObject") then table.insert(list, c) end end
			else local c = g:FindFirstChild(a[2]) if c and c:IsA("GuiObject") then table.insert(list, c) end end
			for _, c in ipairs(list) do
				if shown(c) and c.AbsoluteSize.X > 2 and c.AbsoluteSize.Y > 2 then
					local p, s = c.AbsolutePosition, c.AbsoluteSize
					table.insert(out, { l = p.X, t = p.Y, r = p.X + s.X, b = p.Y + s.Y, n = a[2] })
				end
			end
		end
	end
	return out
end
local lastPos
local function place()
	local s = sz()
	local W, H = s[4], s[5]
	panel.Size = UDim2.fromOffset(W, H)
	local vp = vpSize()
	local cx = vp.X / 2
	local top = vp.Y - 18
	local hot
	for _, r in ipairs(avoidRects()) do
		if r.n == "Hotbar" then hot = r end
		if r.r > cx - W / 2 - 8 and r.l < cx + W / 2 + 8 and r.t > vp.Y * 0.4 then
			top = math.min(top, r.t - (r.n == "Hotbar" and 10 or 16))
		end
	end
	local x, y = cx, top
	if y - H < vp.Y * 0.58 and hot and hot.l - W - 14 > 8 then
		-- a tall stack (e.g. a meter item's pill): sit left of the hotbar instead, so the middle of the screen stays clear
		x, y = hot.l - 12 - W / 2, hot.b
	end
	local pos = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
	if pos ~= lastPos then
		lastPos = pos
		panel.Position = pos
	end
end
_G.SOPDamagePctHUD = { place = place, panel = panel }

-- ===== one-time intro (the first round you play in this server): a small card right above your % =====
local introDone, introQueued = false, false
local function intro()
	if introDone then return end
	introDone = true
	local ph = device() == "phone"
	local card = Instance.new("Frame")
	card.Name = "Intro"
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Size = UDim2.fromOffset(ph and 236 or 320, ph and 58 or 76)
	card.BackgroundColor3 = WHITE
	card.BorderSizePixel = 0
	card.Active = false
	local pp = panel.Position
	card.Position = UDim2.new(pp.X.Scale, pp.X.Offset, pp.Y.Scale, pp.Y.Offset - panel.AbsoluteSize.Y - 10)
	card.Parent = hud
	local cardCorner = Instance.new("UICorner") cardCorner.CornerRadius = UDim.new(0, 14) cardCorner.Parent = card
	local cs = Instance.new("UIStroke") cs.Color = NAVY cs.Thickness = 3 cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border cs.Parent = card
	local t = Instance.new("TextLabel")
	t.Name = "Title" t.BackgroundTransparency = 1 t.Font = FONT t.TextScaled = true t.Text = "DAMAGE %"
	t.TextColor3 = GOLD t.Position = UDim2.new(0, 10, 0, 5) t.Size = UDim2.new(1, -20, 0.44, 0) t.Parent = card
	local ts = Instance.new("UIStroke") ts.Color = NAVY ts.Thickness = ph and 1.6 or 2 ts.Parent = t
	local b = Instance.new("TextLabel")
	b.Name = "Line" b.BackgroundTransparency = 1 b.Font = FONT b.TextScaled = true
	b.Text = "Every hit raises your %. Higher % = you fly farther!"
	b.TextColor3 = Color3.fromHex("5A6785") b.AnchorPoint = Vector2.new(0, 1) b.Position = UDim2.new(0, 10, 1, -6) b.Size = UDim2.new(1, -20, 0.4, 0) b.Parent = card
	local sc = Instance.new("UIScale") sc.Parent = card
	if not motionOff() then sc.Scale = 0.6 tw(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out) end
	task.delay(4.5, function()
		if not card.Parent then return end
		tw(card, 0.4, { BackgroundTransparency = 1 }) tw(t, 0.4, { TextTransparency = 1 }) tw(b, 0.4, { TextTransparency = 1 })
		tw(cs, 0.4, { Transparency = 1 }) tw(ts, 0.4, { Transparency = 1 })
		task.delay(0.45, function() card:Destroy() end)
	end)
end

-- ===== hit sparks =====
local fxFolder
local live, CAP = 0, 14
local function fxPart(shape, size, cf, color, tr)
	if not (fxFolder and fxFolder.Parent) then
		fxFolder = Instance.new("Folder")
		fxFolder.Name = "SOPDamagePct_Local"
		pcall(function() fxFolder.Parent = Workspace end)
	end
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Transparency = tr
	p.Parent = fxFolder
	live += 1
	p.Destroying:Connect(function() live -= 1 end)
	Debris:AddItem(p, 0.5)
	return p
end
local SPARK = { Color3.fromHex("FFF4C8"), TIER[2], TIER[3], TIER[4] }
local function spark(pos, p, add)
	if visOff() or live >= CAP then return end
	local k = math.clamp(p / 150, 0, 2) -- 0 at 0%, 1 at 150%, 2 at 300%+
	local t = tier(p)
	local d = (1.4 + 1.3 * k) * (device() == "phone" and 0.85 or 1)
	local core = fxPart(Enum.PartType.Ball, Vector3.one * d, CFrame.new(pos), SPARK[t], 0.1)
	tw(core, 0.22, { Size = Vector3.one * d * 2.4, Transparency = 1 })
	if lowDetail() or live >= CAP then return end
	if p >= 50 then
		local ring = fxPart(Enum.PartType.Cylinder, Vector3.new(0.2, d * 1.6, d * 1.6), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), SPARK[t], 0.35)
		tw(ring, 0.3, { Size = Vector3.new(0.2, d * 4.2, d * 4.2), Transparency = 1 })
	end
end
local sndAt, sndN, sndT = setmetatable({}, { __mode = "k" }), 0, 0 -- bug sweep Nov 10: weak keys, old bodies are not kept in memory
local function hitSound(m, pos, p)
	if not A or not A.play then return end
	local now = os.clock()
	if sndAt[m] and now - sndAt[m] < 0.08 then return end
	if now - sndT > 0.5 then sndN, sndT = 0, now end
	if sndN >= 6 then return end
	sndN += 1
	sndAt[m] = now
	local k = math.clamp(p / 200, 0, 1.5)
	pcall(A.play, HIT_SND, { kind = "SFX", vol = 0.22 + 0.2 * k, speed = 1.12 - 0.3 * math.min(k, 1), at = pos, var = 0.03 })
end
local function myHit(p, add)
	if F and F.shake and p >= 100 and not motionOff() then
		pcall(F.shake, 0.15 + math.clamp((p - 100) / 400, 0, 0.45), 0.22)
	end
	if p >= 150 and not flashOff() then
		flash.BackgroundTransparency = 0.72
		tw(flash, 0.3, { BackgroundTransparency = 1 })
	end
end

-- ===== tags above heads =====
local tags = {} -- [model] = { bb, lbl, scale, stroke, last, conns }
local function untag(m)
	local t = tags[m]
	if not t then return end
	tags[m] = nil
	for _, c in ipairs(t.conns) do c:Disconnect() end
	if t.bb then t.bb:Destroy() end
end
local function paint(t, p)
	t.lbl.Text = tostring(p) .. "%"
	t.lbl.TextColor3 = TIER[tier(p)]
end
local function onChange(m)
	local t = tags[m]
	if not t then return end
	local p = pctOf(m)
	local before = t.last
	t.last = p
	paint(t, p)
	if m == lp.Character then setHud(p) end
	if not on() or p <= before then return end
	local add = p - before
	if t.bb.Enabled then pop(t.lbl, t.scale, add) end
	local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
	local cam = Workspace.CurrentCamera
	if root and cam and (root.Position - cam.CFrame.Position).Magnitude < 160 and m:GetAttribute("PhantomInvisible") ~= true then
		spark(root.Position + Vector3.new(0, 0.5, 0), p, add)
		hitSound(m, root.Position, p)
	end
	if m == lp.Character then
		pop(num, numScale, add)
		myHit(p, add)
	end
end
local function tag(m)
	if tags[m] then return tags[m] end
	local s = sz()
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPDmgTag"
	bb.ResetOnSpawn = false
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 150
	bb.Size = UDim2.fromOffset(s[1], s[2])
	bb.StudsOffsetWorldSpace = Vector3.new(0, 2.7, 0)
	bb.Enabled = false
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Pct"
	lbl.BackgroundTransparency = 1
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = FONT
	lbl.TextScaled = true
	lbl.TextColor3 = WHITE
	lbl.Text = "0%"
	lbl.Parent = bb
	local stroke = Instance.new("UIStroke")
	stroke.Color = NAVY
	stroke.Thickness = s[3]
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = lbl
	local scale = Instance.new("UIScale")
	scale.Parent = lbl
	bb.Parent = pg
	local t = { bb = bb, lbl = lbl, scale = scale, stroke = stroke, last = pctOf(m), conns = {} }
	tags[m] = t
	paint(t, t.last)
	table.insert(t.conns, m:GetAttributeChangedSignal(ATTR):Connect(function() onChange(m) end))
	table.insert(t.conns, m.AncestryChanged:Connect(function() if not m:IsDescendantOf(Workspace) then untag(m) end end))
	return t
end

-- v(Nov 11 bugfix, the owner 8:16 AM "% meter only when close ... other than that it shouldn't appear, too buggy and too much"):
-- with ReplicatedStorage BoolValue BugfixNov11 on, a fighter's % tag shows only while they are within about one pillar of YOUR
-- character (pillars are 88 studs apart): it fades in under 90 studs and out past 100 (hysteresis, so it never flickers at the
-- edge), over 0.2 s. YOUR own tag shows only while someone else is that close. No character = no tags. The % itself, the hits,
-- sparks, sounds and knockback are unchanged. Off: as before.
local NEAR_IN, NEAR_OUT, FADE_T = 90, 100, 0.2
local function proxOn() local v = RS:FindFirstChild("BugfixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value == true end
local function rootOf(m) local r = m and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) return (r and r:IsA("BasePart")) and r or nil end
local function setShown(t, want)
	if not proxOn() then
		t.fadeOn = nil
		if t.lbl.TextTransparency ~= 0 then t.lbl.TextTransparency = 0 end
		if t.stroke.Transparency ~= 0 then t.stroke.Transparency = 0 end
		t.bb.Enabled = want
		return
	end
	if want then
		if t.fadeOn ~= true then
			t.fadeOn = true
			if not t.bb.Enabled then t.lbl.TextTransparency = 1 t.stroke.Transparency = 1 t.bb.Enabled = true end
			tw(t.lbl, FADE_T, { TextTransparency = 0 })
			tw(t.stroke, FADE_T, { Transparency = 0 })
		end
	elseif t.fadeOn ~= false then
		t.fadeOn = false
		if t.bb.Enabled then
			tw(t.lbl, FADE_T, { TextTransparency = 1 })
			tw(t.stroke, FADE_T, { Transparency = 1 })
			task.delay(FADE_T + 0.03, function() if t.fadeOn == false and t.bb then t.bb.Enabled = false end end)
		end
	end
end
local function alive(m)
	local h = m and m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end
local function fighters()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if c and p:GetAttribute("InRound") == true and alive(c) then out[c] = true end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") and alive(b) then out[b] = true end end end
	-- v1383 (batch 82, practice pad 43a): practice dummies standing in the
	-- world get % tags too, so a dummy on the lobby pad shows its damage %.
	-- Today none stand in Workspace (Dummy_Outer1-4 are templates in
	-- ServerStorage.DummyTemplates); 43b clones one onto the pad and this
	-- tag lights up with no further client change. Same alive() rule as bots.
	for _, m in ipairs(Workspace:GetChildren()) do
		if m:IsA("Model") and m.Name:match("^Dummy_") and alive(m) then out[m] = true end
	end
	return out
end

local function tick()
	local enabled = on()
	local f = fighters()
	for m in pairs(tags) do if not f[m] then untag(m) end end
	local s = sz()
	-- v(Nov 11 bugfix): who is within about one pillar of me (hysteresis per fighter)
	local pOn = proxOn()
	local myRoot = rootOf(lp.Character)
	local anyNear = false
	if pOn then
		for m in pairs(f) do
			if m ~= lp.Character then
				local t = tag(m)
				local r = rootOf(m)
				local d = (myRoot and r) and (r.Position - myRoot.Position).Magnitude or math.huge
				if d < NEAR_IN then t.near = true elseif d > NEAR_OUT then t.near = false end
				if t.near and m:GetAttribute("PhantomInvisible") ~= true then anyNear = true end
			end
		end
	end
	for m in pairs(f) do
		local t = tag(m)
		local adorn = m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")
		if adorn and adorn:IsA("BasePart") then
			if t.bb.Adornee ~= adorn then t.bb.Adornee = adorn end
			t.bb.StudsOffsetWorldSpace = Vector3.new(0, adorn.Name == "Head" and 2.6 or 4.2, 0)
		end
		local dOn = lookD()
		local k = 1
		if dOn then
			local cam = Workspace.CurrentCamera
			local dist = (cam and adorn and adorn:IsA("BasePart")) and (adorn.Position - cam.CFrame.Position).Magnitude or D_NEAR
			local f = math.clamp((dist - D_NEAR) / (D_FAR - D_NEAR), 0, 1)
			k = D_MAXK + (D_MINK - D_MAXK) * f
			t.bb.MaxDistance = D_MAXDIST
		else
			t.bb.MaxDistance = 150
		end
		t.bb.Size = UDim2.fromOffset(math.floor(s[1] * k + 0.5), math.floor(s[2] * k + 0.5))
		t.stroke.Thickness = math.max(1.2, s[3] * math.min(1, k))
		local p = pctOf(m)
		if p ~= t.last then onChange(m) end
		local mine = m == lp.Character
		local want = enabled and adorn ~= nil and ((mine and dOn) or (not mine and m:GetAttribute("PhantomInvisible") ~= true))
		if pOn then want = want and myRoot ~= nil and ((mine and anyNear) or (not mine and t.near == true)) end
		setShown(t, want) -- (flag off: t.bb.Enabled = want, exactly as before)
	end
	local me = lp.Character
	local inRound = enabled and me ~= nil and f[me] == true
	local dOn = lookD()
	panel.Visible = not dOn
	if inRound and not dOn then setHud(pctOf(me)) place() end
	hud.Enabled = inRound
	if inRound and not dOn and not introDone and not introQueued then
		introQueued = true
		task.delay(1, function() introQueued = false if hud.Enabled then intro() end end)
	end
end

task.spawn(function()
	while true do
		local ok, e = pcall(tick)
		if not ok then warn("SOPDamagePercentClient", e) end
		task.wait(0.2)
	end
end)