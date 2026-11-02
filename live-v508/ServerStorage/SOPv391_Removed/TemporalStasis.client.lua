-- TemporalStasis (Tab, SOP Test v390 candidate, Oct 21 2026): CHRONOS - client looks for the "TEMPORAL STASIS" blessing and his
-- own idle / walk / sprint / jump flourishes. LOOKS ONLY: nothing here decides who is frozen (ServerScriptService.TemporalStasisServer).
--  * Input: KitAbilityUI's tryUse() (Q, controller Y, the Q square, phones' BLESSING button) hands Chronos to _G.SOPTemporalStasis.use.
--  * Cast (1.5 s): the pocket watch appears in his left hand and its cyan lid snaps open, a deep grandfather-clock chime rings across the
--    arena, a ticking loop, and a small dial grows under his feet.
--  * Stasis: the 35-stud clock dial lands on the floor (numeral ring, two counter-turning gears, hands that tick), a cyan shock ring
--    and gears burst out of it; everyone caught turns monochrome grey (Highlight) with a cyan ticking clock over their head; the
--    frozen local player sees the screen go grey. When it ends: glass shards + a rewind ring + the shatter sound, colour snaps back.
--  * Always on any Chronos: his halo's clock hands tick (2 per second), faint cyan clock dials fade under his steps while he walks,
--    three glowing clock hands orbit his torso while he sprints (he glides 1 stud up), a burst of cyan numerals when he vaults/jumps,
--    a faint tick while he idles (only your own Chronos), and his cane hides while he holds an item.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local Config = require(RS:WaitForChild("TemporalStasisConfig", 30))
local remote = RS:WaitForChild("TemporalStasis", 30)
local fxRemote = RS:WaitForChild("TemporalStasisFX", 30)
local pl = Players.LocalPlayer

local IMG = { dial = "rbxassetid://97491814237610", gear = "rbxassetid://127301977075814", hands = "rbxassetid://107756337698879" }
local SND = { chime = "rbxassetid://120090960086465", click = "rbxassetid://77605393914107", tick = "rbxassetid://78601483375028",
	shatter = "rbxassetid://74546635494094", hum = "rbxassetid://96650763939255" }
local CYAN = Color3.fromRGB(0, 240, 255)
local CYAN_HI = Color3.fromRGB(150, 252, 255)
local GOLD = Color3.fromRGB(212, 175, 55)
local GREY = Color3.fromRGB(150, 150, 156)

_G.SOPTemporalStasis = {
	use = function() if remote then remote:FireServer("begin") end end,
}

local fxFolder = Instance.new("Folder")
fxFolder.Name = "TemporalStasisFX_Local"
fxFolder.Parent = workspace

local function serverNow() return workspace:GetServerTimeNow() end
local function sound(id, parent, vol, looped, maxDist, speed)
	if not parent or not parent.Parent then return nil end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol or 0.8
	s.Looped = looped and true or false
	s.PlaybackSpeed = speed or 1
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = maxDist or 120
	s.Parent = parent
	s:Play()
	if not looped then Debris:AddItem(s, 8) end
	return s
end
local function anchorPart(name, size, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.Parent = fxFolder
	return p
end
-- a flat decal "disc" lying on the floor (the decal sits on the part's top face)
local function floorDecal(name, image, diameter, pos, color, transp)
	local p = anchorPart(name, Vector3.new(diameter, 0.05, diameter), CFrame.new(pos))
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = image
	d.Color3 = color or CYAN_HI
	d.Transparency = transp or 0
	d.Parent = p
	return p, d
end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function rootOf(m) return m and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function footY(m)
	local r = rootOf(m)
	local hum = m and m:FindFirstChildOfClass("Humanoid")
	if not r then return 0 end
	return r.Position.Y - (r.Size.Y / 2) - (hum and hum.HipHeight or 0) - 2
end

-- ===== the cast =====
local casts = {} -- [char] = { parts = {}, sounds = {}, conn }
local function endCast(char)
	local c = casts[char]
	if not c then return end
	casts[char] = nil
	if c.conn then c.conn:Disconnect() end
	for _, s in ipairs(c.sounds) do pcall(function() s:Stop() s:Destroy() end) end
	for _, p in ipairs(c.parts) do pcall(function() p:Destroy() end) end
end
local function watchProp(char)
	local arm = char:FindFirstChild("Left Arm")
	if not arm then return nil end
	local body = Instance.new("Part")
	body.Name = "ChronosWatch"
	body.Shape = Enum.PartType.Cylinder
	body.Size = Vector3.new(0.14, 0.5, 0.5)
	body.Material = Enum.Material.Metal
	body.Color = GOLD
	body.CanCollide = false body.CanQuery = false body.CanTouch = false body.Massless = true
	local face = Instance.new("Part")
	face.Name = "Face"
	face.Shape = Enum.PartType.Cylinder
	face.Size = Vector3.new(0.05, 0.42, 0.42)
	face.Material = Enum.Material.Neon
	face.Color = CYAN
	face.CanCollide = false face.CanQuery = false face.CanTouch = false face.Massless = true
	local w = Instance.new("Weld")
	w.Part0 = arm w.Part1 = body
	w.C0 = CFrame.new(0, -1.15, -0.25) * CFrame.Angles(0, math.rad(90), 0)
	w.Parent = body
	local w2 = Instance.new("Weld")
	w2.Part0 = body w2.Part1 = face
	w2.C0 = CFrame.new(-0.06, 0, 0)
	w2.Parent = face
	body.Parent = fxFolder face.Parent = fxFolder
	-- the lid: a thin gold disc hinged at the top that snaps open
	local lid = Instance.new("Part")
	lid.Name = "Lid"
	lid.Shape = Enum.PartType.Cylinder
	lid.Size = Vector3.new(0.04, 0.5, 0.5)
	lid.Material = Enum.Material.Metal
	lid.Color = GOLD
	lid.CanCollide = false lid.CanQuery = false lid.CanTouch = false lid.Massless = true
	local w3 = Instance.new("Weld")
	w3.Part0 = body w3.Part1 = lid
	w3.C0 = CFrame.new(-0.09, 0, 0)
	w3.Parent = lid
	lid.Parent = fxFolder
	task.delay(0.33, function()
		if w3.Parent then tween(w3, 0.12, { C0 = CFrame.new(-0.09, 0.25, 0) * CFrame.Angles(0, 0, math.rad(-100)) * CFrame.new(0, 0.25, 0) }, Enum.EasingStyle.Back) end
	end)
	return { body, face, lid }
end
local function onCast(char, t0, castTime)
	if not char or not char.Parent then return end
	endCast(char)
	local r = rootOf(char)
	if not r then return end
	local c = { parts = {}, sounds = {} }
	casts[char] = c
	for _, p in ipairs(watchProp(char) or {}) do table.insert(c.parts, p) end
	local s1 = sound(SND.click, r, 0.9, false, 90)
	if s1 then table.insert(c.sounds, s1) end
	task.delay(0.35, function()
		if casts[char] ~= c then return end
		-- the chime rings across the arena (it is not cut short if the cast is interrupted; a bell keeps ringing)
		sound(SND.chime, r, 1.6, false, Config.CHIME_RANGE)
	end)
	local tk = sound(SND.tick, r, 0.55, true, 80, 1.15)
	if tk then table.insert(c.sounds, tk) end
	local fy = footY(char)
	local p, d = floorDecal("CastDial", IMG.dial, 1, Vector3.new(r.Position.X, fy + 0.06, r.Position.Z), CYAN_HI, 0.35)
	table.insert(c.parts, p)
	local start = os.clock()
	c.conn = RunService.RenderStepped:Connect(function()
		local f = math.clamp((os.clock() - start) / (castTime or Config.CAST_TIME), 0, 1)
		local size = 2 + 7 * f
		local rr = rootOf(char)
		local pos = rr and Vector3.new(rr.Position.X, fy + 0.06, rr.Position.Z) or p.Position
		p.Size = Vector3.new(size, 0.05, size)
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, -os.clock() * 2.5, 0)
	end)
	-- safety: never outlive the cast by much
	task.delay((castTime or Config.CAST_TIME) + 0.6, function() if casts[char] == c then endCast(char) end end)
end

-- ===== the dial =====
local function onStasis(char, center, radius, caught, blocked, tFire)
	endCast(char)
	if typeof(center) ~= "Vector3" then return end
	local D = (radius or Config.RADIUS) * 2
	local life = Config.STASIS_TIME + 0.2
	local base = center + Vector3.new(0, 0.07, 0)
	local layers = {}
	local function layer(img, scale, spin, transp, color, yoff)
		local p, d = floorDecal("Dial", img, 0.5, base + Vector3.new(0, yoff or 0, 0), color, 1)
		table.insert(layers, { p = p, d = d, scale = scale, spin = spin, transp = transp })
		return p, d
	end
	layer(IMG.dial, 1.0, 0.15, 0.05, CYAN_HI, 0)
	layer(IMG.gear, 0.72, -0.5, 0.25, CYAN, 0.01)
	layer(IMG.gear, 0.34, 0.9, 0.2, CYAN, 0.02)
	local hp, hd = layer(IMG.hands, 0.86, 0, 0.0, CYAN_HI, 0.03)
	local t0 = os.clock()
	local rewinding = false
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local grow = 1 - (1 - math.clamp(t / 0.35, 0, 1)) ^ 3
		local fadeIn = math.clamp(t / 0.25, 0, 1)
		local endF = math.clamp((t - life) / 0.5, 0, 1)
		for i, L in ipairs(layers) do
			local s = math.max(0.5, D * L.scale * grow * (1 - 0.35 * endF))
			local ang
			if L.spin == 0 then
				-- the hands tick: a jump every 0.5 s, then whirl backwards (rewind) at the end
				ang = -math.floor(t * 2) * math.rad(30) + (endF > 0 and endF * 25 or 0)
			else
				ang = L.spin * t * (endF > 0 and -6 or 1)
			end
			L.p.Size = Vector3.new(s, 0.05, s)
			L.p.CFrame = CFrame.new(L.p.Position) * CFrame.Angles(0, ang, 0)
			L.d.Transparency = 1 - (1 - L.transp) * fadeIn * (1 - endF)
		end
		if t > life + 0.55 then
			conn:Disconnect()
			for _, L in ipairs(layers) do L.p:Destroy() end
		end
	end)
	-- the shock ring + gears bursting outward
	local ring = Instance.new("Part")
	ring.Name = "StasisRing"
	ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = CYAN
	ring.Transparency = 0.2
	ring.Size = Vector3.new(0.3, 2, 2)
	ring.CFrame = CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = fxFolder
	tween(ring, 0.4, { Size = Vector3.new(0.15, D, D), Transparency = 0.85 }, Enum.EasingStyle.Quint)
	Debris:AddItem(ring, 0.6)
	for k = 1, 6 do
		local a = k / 6 * math.pi * 2
		local gp, gd = floorDecal("Gear", IMG.gear, 0.5, base + Vector3.new(0, 0.05, 0), CYAN, 0.1)
		local target = base + Vector3.new(math.cos(a), 0, math.sin(a)) * (D * 0.5)
		tween(gp, 0.45, { Size = Vector3.new(4.5, 0.05, 4.5), CFrame = CFrame.new(target + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, a * 3, 0) }, Enum.EasingStyle.Quint)
		task.delay(0.45, function() if gd.Parent then tween(gd, 0.8, { Transparency = 1 }) end end)
		Debris:AddItem(gp, 1.4)
	end
	local hum = anchorPart("DialHum", Vector3.new(1, 1, 1), CFrame.new(base))
	sound(SND.hum, hum, 0.45, true, 140)
	Debris:AddItem(hum, life + 0.6)
	local cr = rootOf(char)
	if cr then sound(SND.click, cr, 0.8, false, 100, 0.8) end
	-- blocked (shield / Hibernate / Belly Flop): a quick cyan spark on them
	for _, m in ipairs(blocked or {}) do
		local r = rootOf(m)
		if r then
			local sp = anchorPart("Blocked", Vector3.new(1, 1, 1), r.CFrame)
			local pe = Instance.new("ParticleEmitter")
			pe.Color = ColorSequence.new(CYAN) pe.LightEmission = 1 pe.Speed = NumberRange.new(8, 14) pe.Lifetime = NumberRange.new(0.25, 0.4)
			pe.SpreadAngle = Vector2.new(180, 180) pe.Size = NumberSequence.new(0.35, 0) pe.Rate = 0 pe.Parent = sp
			pe:Emit(18)
			Debris:AddItem(sp, 1)
		end
	end
end

-- ===== frozen fighters (driven by the ChronosStasis attribute, so it also works for anyone who streams in late) =====
local frozenFx = {} -- [model] = { hl, bb, pe, snd, conn, cc }
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "ChronosStasisCC"
cc.Saturation = 0 cc.TintColor = Color3.new(1, 1, 1) cc.Enabled = false
cc.Parent = Lighting
local function thawFx(model, shatter)
	local f = frozenFx[model]
	if not f then return end
	frozenFx[model] = nil
	if f.conn then f.conn:Disconnect() end
	for _, o in ipairs({ f.hl, f.bb, f.pe, f.snd, f.label }) do if o then pcall(function() o:Destroy() end) end end
	if model == pl.Character then
		cc.Enabled = true
		tween(cc, 0.35, { Saturation = 0, TintColor = Color3.new(1, 1, 1), Brightness = 0 })
		task.delay(0.4, function() if not frozenFx[pl.Character] then cc.Enabled = false end end)
	end
	if not shatter then return end
	local r = rootOf(model)
	if not r or not r.Parent then return end
	sound(SND.shatter, r, 0.9, false, 110)
	-- glass shards
	for k = 1, 14 do
		local s = Instance.new("Part")
		s.Name = "Shard"
		s.Size = Vector3.new(math.random(15, 45) / 100, math.random(25, 70) / 100, 0.06)
		s.Material = Enum.Material.Glass
		s.Color = Color3.fromRGB(190, 250, 255)
		s.Transparency = 0.25
		s.CanCollide = false s.CanQuery = false s.CanTouch = false s.CastShadow = false s.Anchored = true
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5)
		if dir.Magnitude < 0.05 then dir = Vector3.new(0, 1, 0) end
		dir = dir.Unit
		local start = r.CFrame * CFrame.new((math.random() - 0.5) * 1.6, (math.random() - 0.3) * 3, (math.random() - 0.5) * 1.2)
		s.CFrame = start * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		s.Parent = fxFolder
		tween(s, 0.7, { CFrame = (start + dir * math.random(30, 55) / 10) * CFrame.Angles(math.random() * 9, math.random() * 9, 0), Transparency = 1 }, Enum.EasingStyle.Quart)
		Debris:AddItem(s, 0.8)
	end
	-- rewind ring: a dial that spins backwards and shrinks into them
	local p, d = floorDecal("Rewind", IMG.dial, 7, Vector3.new(r.Position.X, footY(model) + 0.08, r.Position.Z), CYAN_HI, 0.2)
	tween(p, 0.45, { Size = Vector3.new(0.5, 0.05, 0.5), CFrame = p.CFrame * CFrame.Angles(0, math.rad(540), 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(d, 0.45, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(p, 0.6)
end
local function freezeFx(model)
	if frozenFx[model] or not model.Parent then return end
	local untilT = model:GetAttribute("ChronosStasis")
	if type(untilT) ~= "number" or untilT <= serverNow() then return end
	local f = {}
	frozenFx[model] = f
	local hl = Instance.new("Highlight")
	hl.Name = "ChronosStasis"
	hl.FillColor = GREY hl.FillTransparency = 0.12
	hl.OutlineColor = CYAN hl.OutlineTransparency = 0.15
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = model
	hl.Parent = model
	f.hl = hl
	local head = model:FindFirstChild("Head") or rootOf(model)
	if head then
		local bb = Instance.new("BillboardGui")
		bb.Name = "ChronosTick"
		bb.Size = UDim2.fromScale(3, 3)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
		bb.LightInfluence = 0
		bb.Adornee = head
		local dial = Instance.new("ImageLabel")
		dial.BackgroundTransparency = 1 dial.Size = UDim2.fromScale(1, 1) dial.Image = IMG.dial dial.ImageColor3 = CYAN_HI
		dial.Parent = bb
		local hands = Instance.new("ImageLabel")
		hands.BackgroundTransparency = 1 hands.Size = UDim2.fromScale(1, 1) hands.Image = IMG.hands hands.ImageColor3 = CYAN_HI
		hands.Parent = bb
		bb.Parent = model
		f.bb = bb
		local t0 = os.clock()
		f.conn = RunService.RenderStepped:Connect(function()
			hands.Rotation = math.floor((os.clock() - t0) * 2) * 30
			local u = model:GetAttribute("ChronosStasis")
			if type(u) ~= "number" or u <= serverNow() - 0.25 or not model.Parent then thawFx(model, model.Parent ~= nil) end
		end)
	end
	local torso = model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or rootOf(model)
	if torso then
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "ChronosTicks"
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(CYAN) pe.LightEmission = 1 pe.Rate = 8
		pe.Lifetime = NumberRange.new(0.5, 0.8) pe.Speed = NumberRange.new(0.5, 1.5) pe.Size = NumberSequence.new(0.35, 0)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = torso
		f.pe = pe
		f.snd = sound(SND.tick, torso, 0.35, true, 60, 0.9)
	end
	if model == pl.Character then
		cc.Enabled = true
		cc.Saturation = 0
		tween(cc, 0.2, { Saturation = -1, TintColor = Color3.fromRGB(205, 240, 255), Brightness = -0.03 })
		local g = pl:FindFirstChildOfClass("PlayerGui")
		if g then
			local sg = Instance.new("ScreenGui")
			sg.Name = "ChronosFrozen" sg.ResetOnSpawn = false sg.IgnoreGuiInset = true
			local lb = Instance.new("TextLabel")
			lb.BackgroundTransparency = 1 lb.Size = UDim2.new(1, 0, 0, 60) lb.Position = UDim2.new(0, 0, 0.22, 0)
			lb.Font = Enum.Font.Antique lb.TextScaled = true lb.TextColor3 = CYAN_HI lb.TextStrokeTransparency = 0.4
			lb.Text = "FROZEN IN TIME"
			lb.Parent = sg
			sg.Parent = g
			f.label = sg
		end
	end
end
local function watchModel(m)
	if not m:IsA("Model") then return end
	m:GetAttributeChangedSignal("ChronosStasis"):Connect(function()
		local u = m:GetAttribute("ChronosStasis")
		if type(u) == "number" and u > serverNow() then freezeFx(m) end
	end)
	if m:GetAttribute("ChronosStasis") then freezeFx(m) end
end
local function hookChar(p)
	if p.Character then watchModel(p.Character) end
	p.CharacterAdded:Connect(watchModel)
end
for _, p in ipairs(Players:GetPlayers()) do hookChar(p) end
Players.PlayerAdded:Connect(hookChar)
task.spawn(function()
	local bots = workspace:WaitForChild("Bots", 60)
	if not bots then return end
	for _, m in ipairs(bots:GetChildren()) do watchModel(m) end
	bots.ChildAdded:Connect(watchModel)
end)

fxRemote.OnClientEvent:Connect(function(kind, a, b, c, d, e, f)
	if kind == "cast" then onCast(a, b, c)
	elseif kind == "stasis" then
		onStasis(a, b, c, d, e, f)
		for _, row in ipairs(d or {}) do local m = row[1] if m then task.defer(freezeFx, m) end end
	elseif kind == "thaw" then thawFx(a, true)
	elseif kind == "interrupt" then
		local char = a
		endCast(char)
		local r = rootOf(char)
		if r then sound(SND.shatter, r, 0.55, false, 80, 1.4) end
	elseif kind == "cancel" then endCast(a)
	end
end)

-- ===== Chronos himself: halo hands, step dials, sprint orbit, jump glyphs, idle tick, cane hidden with an item =====
local chronos = {} -- [char] = state
local NUMERALS = { "XII", "III", "VI", "IX", "I", "IV", "VII", "X" }
local function stepDial(pos)
	local p, d = floorDecal("StepDial", IMG.dial, 2.4, pos, CYAN_HI, 0.35)
	p.CFrame = p.CFrame * CFrame.Angles(0, math.random() * 6.28, 0)
	tween(d, 1.3, { Transparency = 1 })
	tween(p, 1.3, { CFrame = p.CFrame * CFrame.Angles(0, math.rad(-60), 0), Size = Vector3.new(3, 0.05, 3) })
	Debris:AddItem(p, 1.4)
end
local function glyphBurst(char)
	local r = rootOf(char)
	if not r then return end
	local y = footY(char) + 0.4
	for k = 1, 8 do
		local a = k / 8 * math.pi * 2
		local p = anchorPart("Glyph", Vector3.new(0.2, 0.2, 0.2), CFrame.new(r.Position.X, y, r.Position.Z))
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(1.4, 1.4) bb.LightInfluence = 0 bb.AlwaysOnTop = false
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1 t.Size = UDim2.fromScale(1, 1) t.Font = Enum.Font.Antique t.TextScaled = true
		t.TextColor3 = CYAN_HI t.TextStrokeColor3 = CYAN t.TextStrokeTransparency = 0.3 t.Text = NUMERALS[k]
		t.Parent = bb
		bb.Parent = p
		tween(p, 0.6, { CFrame = CFrame.new(r.Position.X + math.cos(a) * 3.2, y + 0.9, r.Position.Z + math.sin(a) * 3.2) }, Enum.EasingStyle.Quint)
		tween(t, 0.6, { TextTransparency = 1, TextStrokeTransparency = 1 })
		Debris:AddItem(p, 0.7)
	end
	local p, d = floorDecal("JumpDial", IMG.dial, 2, Vector3.new(r.Position.X, y - 0.33, r.Position.Z), CYAN_HI, 0.2)
	tween(p, 0.4, { Size = Vector3.new(5, 0.05, 5) }, Enum.EasingStyle.Quint)
	tween(d, 0.45, { Transparency = 1 })
	Debris:AddItem(p, 0.5)
end
local function isChronos(char)
	return char and char:FindFirstChild("HaloHands") ~= nil and char:FindFirstChild("Halo") ~= nil
end
local function setupChronos(char)
	if chronos[char] or not isChronos(char) then return end
	local halo = char:FindFirstChild("Halo")
	local motor = halo and halo:FindFirstChild("HaloHands")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not (motor and motor:IsA("Motor6D") and hum) then return end
	local st = { motor = motor, base = motor.C0, hum = hum, nextStep = 0, foot = 1, orbit = nil, idleTick = nil }
	chronos[char] = st
	st.conns = {
		hum.StateChanged:Connect(function(_, new)
			if new == Enum.HumanoidStateType.Jumping then glyphBurst(char) end
		end),
		char.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				local s = chronos[char]
				chronos[char] = nil
				if s then
					for _, c in ipairs(s.conns) do c:Disconnect() end
					if s.orbit then for _, p in ipairs(s.orbit) do p:Destroy() end end
					if s.idleTick then s.idleTick:Destroy() end
				end
			end
		end),
	}
end
local function scan()
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if c and not chronos[c] and isChronos(c) then setupChronos(c) end
	end
end
task.spawn(function() while true do scan() task.wait(1) end end)

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for char, st in pairs(chronos) do
		if not char.Parent then continue end
		local casting = char:GetAttribute("StasisCast") ~= nil
		-- halo hands: tick twice a second (a 6 degree jump); whirl while he casts
		local ang = casting and (-now * 6) or (-math.floor(now * 2) * math.rad(6))
		pcall(function() st.motor.C0 = st.base * CFrame.Angles(0, 0, ang) end)
		-- the cane hides while an item is held (the item takes that hand)
		local holding = char:FindFirstChildOfClass("Tool") ~= nil
		for _, n in ipairs({ "Cane", "Neon_Cane" }) do
			local cp = char:FindFirstChild(n)
			if cp then cp.LocalTransparencyModifier = holding and 1 or 0 end
		end
		local hum = st.hum
		local moving = hum.MoveDirection.Magnitude > 0.1 and hum.FloorMaterial ~= Enum.Material.Air
		local p = Players:GetPlayerFromCharacter(char)
		local sprinting = moving and p and p:GetAttribute("Sprinting") == true
		-- walk: faint clock dials under each step
		if moving and not sprinting and now >= st.nextStep then
			st.nextStep = now + 0.5
			st.foot = -st.foot
			local leg = char:FindFirstChild(st.foot > 0 and "Left Leg" or "Right Leg")
			if leg then stepDial(Vector3.new(leg.Position.X, footY(char) + 0.06, leg.Position.Z)) end
		end
		-- sprint: three glowing clock hands orbit his torso
		local torso = char:FindFirstChild("Torso")
		if sprinting and torso then
			if not st.orbit then
				st.orbit = {}
				for k = 1, 3 do
					local h = Instance.new("Part")
					h.Name = "OrbitHand" h.Anchored = true h.CanCollide = false h.CanQuery = false h.CanTouch = false h.CastShadow = false
					h.Material = Enum.Material.Neon h.Color = CYAN
					h.Size = Vector3.new(0.14, 0.14, k == 1 and 1.5 or 1.0)
					h.Parent = fxFolder
					st.orbit[k] = h
				end
			end
			for k, h in ipairs(st.orbit) do
				local a = now * 5 + k * (math.pi * 2 / 3)
				local off = Vector3.new(math.cos(a) * 2.1, 0.3 * math.sin(a * 2), math.sin(a) * 2.1)
				local pos = torso.Position + off
				h.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a)))
			end
		elseif st.orbit then
			for _, h in ipairs(st.orbit) do h:Destroy() end
			st.orbit = nil
		end
		-- idle: a faint clock tick under the foot tap (your own Chronos only)
		if char == pl.Character then
			local idle = not moving and hum.FloorMaterial ~= Enum.Material.Air and not casting
			if idle and not st.idleTick and torso then
				st.idleTick = sound(SND.tick, torso, 0.12, true, 30, 0.5)
			elseif not idle and st.idleTick then
				st.idleTick:Destroy()
				st.idleTick = nil
			end
		end
	end
end)
