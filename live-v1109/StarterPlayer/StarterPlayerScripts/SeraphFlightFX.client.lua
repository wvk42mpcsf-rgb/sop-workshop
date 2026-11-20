-- SeraphFlightFX (Nov 10 2026, assistant task deafae32): looks + sounds for Seraph's flight v2, drawn on every client for every Seraph
-- it can see (reads the replicated character attributes Flying / SeraphGlide; never fires a remote, never moves anyone).
--   take-off: light column from her feet, a ground ring, a sparkle burst, a whoosh (+ a small FOV punch for her own camera)
--   flying:   soft white-gold wing trails off both arms + a light sparkle stream; a wind loop for her own ears
--   gliding:  a slow drift of feather-like sparkles (the passive float)
--   landing:  a soft gold ring + disc + puff and a bell tick
-- Settings: Disable Visual Effects / Low Detail = no parts, no particles, no trails (sounds stay); Particle Quality Low halves the
-- rates; Reduced Motion / Camera Shake off = no FOV punch; Hide Others' FX skips other Seraphs. One-shot parts capped at 24.
-- Assets: built-in rbxasset particle textures + sounds already in the game (no uploads).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local lp = Players.LocalPlayer
local okF, F = pcall(function() return require(RS:WaitForChild("SOPFeelCore", 20)) end)
if not okF or type(F) ~= "table" then F = nil end
local okA, A = pcall(function() return require(RS:WaitForChild("SOPAudio", 20)) end)
if not okA or type(A) ~= "table" then A = nil end

local function switchOn() local b = RS:FindFirstChild("SeraphV2") return b ~= nil and b.Value == true end
local function st(a) return lp:GetAttribute(a) end
local function visOff() return st("DisableVisualEffects") == true or st("LowDetailMode") == true end
local function motionOff() return st("ReducedMotion") == true or st("CameraShake") == false end
local function devMul() return (F and F.devMul and F.devMul()) or 1 end
local function pMul()
	if visOff() then return 0 end
	return (st("ParticleQuality") == "Low" and 0.5 or 1) * math.clamp(devMul() + 0.15, 0.5, 1)
end
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local GOLD, HOLY, WHITE = C(255, 230, 150), C(190, 248, 255), C(255, 252, 240)
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds" }
local function id(n) return "rbxassetid://" .. tostring(n) end
local WIND_ID, WHOOSH_ID = id(596046130), id(14950556619) -- the old flight's own wind loop + launch whoosh (in the game already)

local CAP, live = 24, 0
local folder = Instance.new("Folder")
folder.Name = "SeraphFlightFX_Local"
folder.Parent = Workspace
local function room() return not visOff() and live < CAP end
local function track(inst, life)
	live += 1
	inst.Destroying:Connect(function() live -= 1 end)
	Debris:AddItem(inst, life)
	return inst
end
local function tw(o, t, props, style)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function part(props, life)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Massless = true, false, false, false, false, true
	p.Material = Enum.Material.Neon
	for k, v in pairs(props) do p[k] = v end
	p.Parent = folder
	return track(p, life)
end
local FLAT = CFrame.Angles(0, 0, math.pi / 2)
local function ring(pos, color, r0, r1, t, transp)
	if not room() then return end
	local p = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, r0 * 2, r0 * 2), Color = color, Transparency = transp or 0,
		Material = Enum.Material.ForceField, CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.12, r1 * 2, r1 * 2), Transparency = 1 })
end
local function disc(pos, color, r0, r1, t, transp)
	if not room() then return end
	local p = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, r0 * 2, r0 * 2), Color = color, Transparency = transp or 0.4,
		CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.05, r1 * 2, r1 * 2), Transparency = 1 })
end
local function column(pos, color, w, h, t)
	if not room() then return end
	local p = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, w, w), Color = color, Transparency = 0.3,
		CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(h * 1.15, w * 0.12, w * 0.12), Transparency = 1 })
end
local function burst(pos, color, n, opt)
	opt = opt or {}
	n = math.floor(n * pMul() + 0.5)
	if n <= 0 or not room() then return end
	local life = opt.life or 0.7
	local p = part({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, life + 0.4)
	local a = Instance.new("Attachment") a.Parent = p
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.spark
	e.Color = ColorSequence.new(color, GOLD)
	e.LightEmission, e.LightInfluence = 0.8, 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, opt.size or 0.8), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.Speed = NumberRange.new((opt.speed or 12) * 0.5, opt.speed or 12)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -(opt.gravity or 2), 0)
	e.Drag = 3
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-90, 90)
	e.Rate = 0
	e.Enabled = false
	e.Parent = a
	e:Emit(n)
end
local function light(pos, color, range, t)
	if visOff() or not room() then return end
	local p = part({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, t + 0.1)
	local l = Instance.new("PointLight") l.Color = color l.Range = range l.Brightness = 3 l.Shadows = false l.Parent = p
	tw(l, t, { Brightness = 0 })
end

-- sounds: SOPAudio's own keys when present (the Settings Effects volume applies), else a plain Sound at her root
local function sfx(key, fallbackId, pos, vol, speed, rootPart)
	if A and A.play then
		local ok = pcall(A.play, key, { kind = "SFX", vol = vol, speed = speed or 1, at = pos, var = 0.04 })
		if ok then return end
	end
	if fallbackId and rootPart then
		local s = Instance.new("Sound")
		s.SoundId = fallbackId s.Volume = vol s.PlaybackSpeed = speed or 1 s.RollOffMaxDistance = 120
		pcall(function() s.SoundGroup = A and A.group and A.group("SFX") or nil end)
		s.Parent = rootPart s:Play() Debris:AddItem(s, 4)
	end
end
local function whoosh(rootPart, vol, speed)
	local s = Instance.new("Sound")
	s.SoundId = WHOOSH_ID s.Volume = vol s.PlaybackSpeed = speed or 1 s.RollOffMaxDistance = 140
	pcall(function() s.SoundGroup = A and A.group and A.group("SFX") or nil end)
	s.Parent = rootPart s:Play() Debris:AddItem(s, 4)
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
local function groundBelow(char, root, depth)
	rp.FilterDescendantsInstances = { folder, char }
	local ok, hit = pcall(function() return Workspace:Raycast(root.Position, Vector3.new(0, -depth, 0), rp) end)
	if ok and hit then return hit.Position + Vector3.new(0, 0.12, 0) end
	return nil
end

-- ===== per-Seraph sustained FX =====
local watch = {} -- [char] = { conns, trails, stream, feathers, wind }
local function mine(char) return char == lp.Character end
local function hiddenFor(char) return (not mine(char) and st("HideOthersFX") == true) or char:GetAttribute("PhantomInvisible") == true end

local function attachOn(partObj, name, pos)
	local a = Instance.new("Attachment") a.Name = name a.Position = pos a.Parent = partObj return a
end
local function makeTrail(char, limbName)
	local limb = char:FindFirstChild(limbName)
	if not limb then return nil end
	local a0 = attachOn(limb, "SeraphFX_T0", Vector3.new(0, -0.8, 0.35))
	local a1 = attachOn(limb, "SeraphFX_T1", Vector3.new(0, 0.6, 0.35))
	local t = Instance.new("Trail")
	t.Name = "SeraphFX_Trail"
	t.Attachment0, t.Attachment1 = a0, a1
	t.Color = ColorSequence.new(WHITE, HOLY)
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	t.Lifetime = 0.32
	t.MinLength = 0.1
	t.LightEmission = 0.7
	t.LightInfluence = 0
	t.FaceCamera = true
	t.WidthScale = NumberSequence.new(1, 0.2)
	t.Enabled = false
	t.Parent = limb
	return { t = t, a0 = a0, a1 = a1 }
end
local function makeEmitter(root, name, rate, opt)
	local a = attachOn(root, name .. "_Att", opt.pos or Vector3.new(0, 0.4, 0.7))
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = TEX.spark
	e.Color = ColorSequence.new(WHITE, opt.color or GOLD)
	e.LightEmission, e.LightInfluence = 0.75, 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, opt.size or 0.45), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(opt.life or 0.7, (opt.life or 0.7) * 1.5)
	e.Speed = NumberRange.new(opt.speed or 1, (opt.speed or 1) * 2.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = opt.accel or Vector3.new(0, -1.5, 0)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Rate = rate
	e.Enabled = false
	e.Parent = a
	return { e = e, a = a, rate = rate }
end

local function refresh(char, d)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local fly = char:GetAttribute("Flying") == true and switchOn()
	local glide = char:GetAttribute("SeraphGlide") == true and not fly and switchOn()
	local show = not visOff() and not hiddenFor(char)
	local m = pMul()
	for _, tr in ipairs(d.trails) do if tr.t.Parent then tr.t.Enabled = fly and show end end
	if d.stream and d.stream.e.Parent then d.stream.e.Rate = math.max(2, math.floor(d.stream.rate * m)) d.stream.e.Enabled = fly and show and m > 0 end
	if d.feathers and d.feathers.e.Parent then d.feathers.e.Rate = math.max(2, math.floor(d.feathers.rate * m)) d.feathers.e.Enabled = glide and show and m > 0 end
	-- her own wind loop while flying
	if mine(char) then
		if fly and not d.wind then
			local s = Instance.new("Sound")
			s.Name = "SeraphFX_Wind" s.SoundId = WIND_ID s.Looped = true s.Volume = 0 s.PlaybackSpeed = 1
			pcall(function() s.SoundGroup = A and A.group and A.group("SFX") or nil end)
			s.Parent = root s:Play()
			tw(s, 0.4, { Volume = 0.32 })
			d.wind = s
		elseif not fly and d.wind then
			local s = d.wind d.wind = nil
			tw(s, 0.35, { Volume = 0 }) Debris:AddItem(s, 0.4)
		end
	end
end

local function takeoff(char)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or hiddenFor(char) then return end
	local p = root.Position
	local g = groundBelow(char, root, 8) or (p - Vector3.new(0, 3, 0))
	column(g, C(255, 245, 215), 3.2, 22, 0.45)
	ring(g, HOLY, 1.2, 9, 0.5, 0.1)
	disc(g, WHITE, 0.6, 4.5, 0.35, 0.45)
	burst(p - Vector3.new(0, 1.5, 0), WHITE, 18, { size = 0.8, speed = 16, life = 0.75, gravity = 4 })
	light(p, HOLY, 18, 0.45)
	whoosh(root, 0.55, 1.05)
	sfx("MagicSwoosh", nil, p, 0.3, 1.2)
	if mine(char) and F and not motionOff() then pcall(F.fov, 4, 0.06, 0.45) end
end

local function landing(char, reason)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or hiddenFor(char) then return end
	local g = groundBelow(char, root, 7)
	if g then
		ring(g, GOLD, 1, 7, 0.45, 0.1)
		disc(g, WHITE, 0.5, 3.8, 0.3, 0.5)
		burst(g + Vector3.new(0, 0.4, 0), WHITE, 10, { size = 0.55, speed = 7, life = 0.6, gravity = 1 })
		sfx("BellDing", nil, g, 0.2, 1.25)
	else
		burst(root.Position, WHITE, 6, { size = 0.5, speed = 5, life = 0.6, gravity = 1 }) -- stopped in mid-air: a soft puff, the glide takes over
		if reason == "empty" then sfx("Chime", nil, root.Position, 0.18, 0.8) end
	end
end

local function unwatch(char)
	local d = watch[char]
	if not d then return end
	watch[char] = nil
	for _, c in ipairs(d.conns) do c:Disconnect() end
	for _, tr in ipairs(d.trails) do pcall(function() tr.t:Destroy() tr.a0:Destroy() tr.a1:Destroy() end) end
	for _, k in ipairs({ "stream", "feathers" }) do if d[k] then pcall(function() d[k].a:Destroy() end) end end
	if d.wind then pcall(function() d.wind:Destroy() end) end
end

local function watchChar(char)
	if watch[char] then return end
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not root or not char.Parent then return end
	local d = { conns = {}, trails = {} }
	watch[char] = d
	for _, n in ipairs({ "Left Arm", "Right Arm", "LeftHand", "RightHand" }) do
		if #d.trails < 2 then local tr = makeTrail(char, n) if tr then table.insert(d.trails, tr) end end
	end
	d.stream = makeEmitter(root, "SeraphFX_Stream", 10, { pos = Vector3.new(0, 0.6, 0.8), size = 0.4, life = 0.5, speed = 1, color = HOLY })
	d.feathers = makeEmitter(root, "SeraphFX_Feathers", 6, { pos = Vector3.new(0, 1, 0.5), size = 0.35, life = 1.2, speed = 0.6,
		accel = Vector3.new(0, -2.5, 0), color = GOLD })
	local was = char:GetAttribute("Flying") == true
	table.insert(d.conns, char:GetAttributeChangedSignal("Flying"):Connect(function()
		local f = char:GetAttribute("Flying") == true
		if switchOn() then
			if f and not was then takeoff(char)
			elseif was and not f then landing(char, char:GetAttribute("SeraphStopReason")) end
		end
		was = f
		refresh(char, d)
	end))
	table.insert(d.conns, char:GetAttributeChangedSignal("SeraphGlide"):Connect(function() refresh(char, d) end))
	table.insert(d.conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil then unwatch(char) end end))
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then table.insert(d.conns, hum.Died:Connect(function() unwatch(char) end)) end
	refresh(char, d)
end

local function considerPlayer(p)
	local function check()
		local c = p.Character
		if c and p:GetAttribute("CurrentKit") == "Seraph" then task.spawn(watchChar, c)
		elseif c and watch[c] then unwatch(c) end
	end
	p.CharacterAdded:Connect(function() task.defer(check) end)
	p:GetAttributeChangedSignal("CurrentKit"):Connect(check)
	check()
end
for _, p in ipairs(Players:GetPlayers()) do considerPlayer(p) end
Players.PlayerAdded:Connect(considerPlayer)

-- settings can change mid-flight: re-apply twice a second (cheap, only Seraphs on screen)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.5 then return end
	acc = 0
	for c, d in pairs(watch) do if c.Parent then refresh(c, d) end end
end)
