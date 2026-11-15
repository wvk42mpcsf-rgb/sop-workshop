-- ItemVFX. Mesh-first effects for the 20-item roster.
-- Particles are sparks and embers only. Rings, domes, bolts, cracks and debris are parts.
-- Impact meshes snap to full size in 0.06 s (Back / Out), hold, then shrink away.
-- Call play() from Roster20Client. This module does not decide hits.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local M = {}

local SNAP = TweenInfo.new(0.06, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SHRINK = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local COL = {
	orange = Color3.fromRGB(214, 122, 48),
	cyan = Color3.fromRGB(72, 220, 255),
	crimson = Color3.fromRGB(214, 48, 56),
	gold = Color3.fromRGB(255, 196, 48),
	red = Color3.fromRGB(220, 48, 52),
	ice = Color3.fromRGB(186, 230, 248),
	green = Color3.fromRGB(64, 200, 72),
	purple = Color3.fromRGB(168, 92, 255),
	pink = Color3.fromRGB(255, 92, 168),
	white = Color3.fromRGB(245, 245, 250),
	teal = Color3.fromRGB(36, 168, 156),
	lava = Color3.fromRGB(255, 120, 32),
	rock = Color3.fromRGB(90, 78, 70),
	yellow = Color3.fromRGB(255, 214, 48),
}

local folderInst
local function folder()
	if folderInst and folderInst.Parent then return folderInst end
	folderInst = Workspace:FindFirstChild("Roster20FX")
	if not folderInst then
		folderInst = Instance.new("Folder")
		folderInst.Name = "Roster20FX"
		folderInst.Parent = Workspace
	end
	return folderInst
end

local function part(size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material or Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	if shape then p.Shape = shape end
	p.Parent = folder()
	return p
end

local function shrink(p, full, life)
	local goal = { Size = full * 0.04, Transparency = 1 }
	task.delay(0.06 + 0.08, function()
		if p.Parent then
			TweenService:Create(p, SHRINK, goal):Play()
		end
	end)
	Debris:AddItem(p, (life or 0.8))
end

local function snapSize(p, full)
	local shown = p.Size
	p.Size = shown * 0.05
	TweenService:Create(p, SNAP, { Size = full or shown }):Play()
	shrink(p, full or shown, 0.8)
end

local function holdThenShrink(p, full, hold)
	local shown = full or p.Size
	p.Size = shown * 0.05
	TweenService:Create(p, SNAP, { Size = shown }):Play()
	task.delay((hold or 0.45) + 0.06, function()
		if p.Parent then
			TweenService:Create(p, SHRINK, { Size = shown * 0.04, Transparency = 1 }):Play()
		end
	end)
	Debris:AddItem(p, (hold or 0.45) + 0.75)
end

function M.cast(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	M.rune(pos - Vector3.new(0, 2.5, 0), color or COL.gold, 3.4, 0.2)
end

function M.impact(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	M.flash(pos, color or Color3.new(1, 1, 1))
	M.ring(pos - Vector3.new(0, 2.5, 0), color or COL.gold, 5.5)
	M.debris(pos, color or COL.rock, 6)
	M.kick(pos, 0.55, 6)
end

function M.ending(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	local shard = part(Vector3.new(1.4, 0.16, 1.4), CFrame.new(pos - Vector3.new(0, 2.4, 0)), color or COL.white, Enum.Material.Neon)
	snapSize(shard, Vector3.new(1.4, 0.16, 1.4))
end

function M.rope(from, to, color, hold)
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
	local tint = color or COL.teal
	local a = part(Vector3.new(0.25, 0.25, 0.25), CFrame.new(from), tint, Enum.Material.Neon, Enum.PartType.Ball)
	local b = part(Vector3.new(0.25, 0.25, 0.25), CFrame.new(to), tint, Enum.Material.Neon, Enum.PartType.Ball)
	local att0 = Instance.new("Attachment")
	att0.Parent = a
	local att1 = Instance.new("Attachment")
	att1.Parent = b
	local beam = Instance.new("Beam")
	beam.Name = "GrappleRope"
	beam.Attachment0 = att0
	beam.Attachment1 = att1
	beam.Width0 = 0.28
	beam.Width1 = 0.16
	beam.Color = ColorSequence.new(tint)
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.Segments = 3
	beam.Parent = a
	local life = hold or 0.45
	task.delay(life, function()
		if beam.Parent then
			TweenService:Create(beam, SHRINK, { Width0 = 0.02, Width1 = 0.02 }):Play()
		end
	end)
	Debris:AddItem(a, life + 0.6)
	Debris:AddItem(b, life + 0.6)
	local delta = to - from
	local len = math.max(delta.Magnitude, 0.5)
	local mid = from + delta * 0.5
	local bar = part(Vector3.new(0.16, 0.16, len), CFrame.lookAt(mid, to), tint, Enum.Material.Neon)
	holdThenShrink(bar, Vector3.new(0.16, 0.16, len), life)
end

local function calm()
	local lp = Players.LocalPlayer
	return lp and lp:GetAttribute("ReducedMotion") == true
end

local fovToken = 0
function M.kick(pos, mag, fovAdd)
	if calm() or typeof(pos) ~= "Vector3" then return end
	local cam = Workspace.CurrentCamera
	local lp = Players.LocalPlayer
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not cam or not root then return end
	if (root.Position - pos).Magnitude > 55 then return end
	fovToken += 1
	local token = fovToken
	local base = cam.FieldOfView
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if token ~= fovToken then
			conn:Disconnect()
			return
		end
		local t = os.clock() - t0
		if t > 0.2 then
			conn:Disconnect()
			cam.FieldOfView = base
			return
		end
		local k = 1 - t / 0.2
		local jx = (math.noise(t * 48) - 0.5) * (mag or 0.6) * k
		local jy = (math.noise(t * 48, 3) - 0.5) * (mag or 0.6) * k
		cam.CFrame = cam.CFrame * CFrame.new(jx, jy, 0)
		cam.FieldOfView = base + (fovAdd or 8) * k
	end)
end

function M.flash(pos, color)
	local light = Instance.new("PointLight")
	local host = part(Vector3.new(0.4, 0.4, 0.4), CFrame.new(pos), Color3.new(1, 1, 1), Enum.Material.Neon, Enum.PartType.Ball)
	host.Transparency = 0
	light.Brightness = 8
	light.Range = 18
	light.Color = color or Color3.new(1, 1, 1)
	light.Parent = host
	local burst = Instance.new("Highlight")
	burst.FillColor = Color3.new(1, 1, 1)
	burst.FillTransparency = 0
	burst.OutlineTransparency = 1
	burst.Parent = host
	TweenService:Create(host, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(2.2, 2.2, 2.2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(host, 0.16)
end

function M.sparks(pos, color, n, texture)
	local host = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos), color, Enum.Material.Neon)
	host.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = texture or SPARK
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(0.18, 0.32)
	pe.Speed = NumberRange.new(12, 22)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new(0.22)
	pe.Transparency = NumberSequence.new(0)
	pe.Color = ColorSequence.new(color)
	pe.Parent = host
	pe:Emit(n or 14)
	Debris:AddItem(host, 0.5)
end

function M.debris(pos, color, n)
	local count = n or 8
	for i = 1, count do
		local ang = (i / count) * math.pi * 2
		local chunk = Instance.new("Part")
		chunk.Size = Vector3.new(0.45, 0.28, 0.38)
		chunk.Color = color or COL.rock
		chunk.Material = Enum.Material.Slate
		chunk.Anchored = false
		chunk.CanCollide = false
		chunk.CanQuery = false
		chunk.CanTouch = false
		chunk.CFrame = CFrame.new(pos + Vector3.new(0, 0.4, 0))
		chunk.AssemblyLinearVelocity = Vector3.new(math.cos(ang) * 22, 16 + (i % 3) * 4, math.sin(ang) * 22)
		chunk.AssemblyAngularVelocity = Vector3.new(8, 4, 2)
		chunk.Parent = folder()
		TweenService:Create(chunk, SHRINK, { Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 1 }):Play()
		Debris:AddItem(chunk, 0.7)
	end
end

function M.ring(pos, color, diameter, y)
	local d = diameter or 8
	local cf = CFrame.new(pos + Vector3.new(0, y or 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local p = part(Vector3.new(0.18, d, d), cf, color, Enum.Material.Neon, Enum.PartType.Cylinder)
	snapSize(p, Vector3.new(0.18, d, d))
	return p
end

function M.dome(pos, color, diameter)
	local d = diameter or 10
	for i = 1, 7 do
		local ang = (i / 7) * math.pi * 2
		local off = Vector3.new(math.cos(ang) * d * 0.22, (i % 3) * d * 0.08, math.sin(ang) * d * 0.22)
		local s = d * (i == 1 and 0.42 or 0.22)
		local p = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos + off), color, Enum.Material.Neon, Enum.PartType.Ball)
		p.Transparency = 0
		snapSize(p, Vector3.new(s, s, s))
	end
end

function M.rune(pos, color, diameter, fill)
	local d = diameter or 8
	local cf = CFrame.new(pos + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local p = part(Vector3.new(0.08, 0.4, 0.4), cf, color, Enum.Material.Neon, Enum.PartType.Cylinder)
	p.Transparency = 0
	TweenService:Create(p, TweenInfo.new(fill or 0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.1, d, d),
	}):Play()
	task.delay(fill or 0.35, function()
		if p.Parent then
			TweenService:Create(p, SHRINK, { Size = Vector3.new(0.04, d * 0.04, d * 0.04), Transparency = 1 }):Play()
		end
	end)
	Debris:AddItem(p, (fill or 0.35) + 0.7)
	return p
end

function M.cracks(pos, color, radius)
	for i = 1, 6 do
		local ang = (i / 6) * math.pi * 2
		local len = radius or 6
		local mid = pos + Vector3.new(math.cos(ang) * len * 0.5, 0.16, math.sin(ang) * len * 0.5)
		local cf = CFrame.lookAt(mid, mid + Vector3.new(math.cos(ang), 0, math.sin(ang)))
		local bar = part(Vector3.new(0.22, 0.08, len), cf, color, Enum.Material.Neon)
		snapSize(bar, Vector3.new(0.22, 0.08, len))
	end
end

function M.bolt(from, to, color)
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
	local delta = to - from
	local len = math.max(delta.Magnitude, 0.5)
	local mid = from + delta * 0.5
	local cf = CFrame.lookAt(mid, to)
	-- three hard jags instead of one soft beam
	for i = 1, 3 do
		local side = (i - 2) * 0.35
		local jag = part(Vector3.new(0.18, 0.18, len / 3), cf * CFrame.new(side, (i - 2) * 0.4, (i - 2) * len / 3), color, Enum.Material.Neon)
		snapSize(jag, Vector3.new(0.18, 0.18, len / 3))
	end
end

function M.debrisHighlight(model, color, dur)
	if typeof(model) ~= "Instance" then return end
	local h = Instance.new("Highlight")
	h.FillColor = color or Color3.new(1, 1, 1)
	h.FillTransparency = 0
	h.OutlineColor = Color3.new(1, 1, 1)
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = model
	Debris:AddItem(h, dur or 0.12)
end

local function rootOf(char)
	if typeof(char) ~= "Instance" then return nil end
	return char:FindFirstChild("HumanoidRootPart")
end

-- compositions
function M.bonk(char)
	local r = rootOf(char)
	if not r then return end
	local pos = r.Position - Vector3.new(0, 2.5, 0)
	M.cracks(pos, COL.cyan, 7)
	M.ring(pos, COL.orange, 9)
	M.debris(pos, COL.rock, 8)
	M.sparks(pos, COL.cyan, 12)
	M.flash(r.Position, COL.cyan)
	M.kick(r.Position, 0.7, 7)
	M.debrisHighlight(char, COL.orange, 0.1)
end

function M.boomBlast(pos, radius)
	if typeof(pos) ~= "Vector3" then return end
	local d = (radius or 10) * 1.6
	M.dome(pos, COL.crimson, d)
	M.ring(pos, COL.gold, d * 1.15)
	M.cracks(pos, COL.gold, radius or 8)
	M.debris(pos, COL.rock, 10)
	M.sparks(pos, COL.gold, 16, SMOKE)
	M.flash(pos, COL.gold)
	M.kick(pos, 1.1, 12)
end

function M.boomFuse(pos, dur)
	if typeof(pos) ~= "Vector3" then return end
	M.rune(pos, COL.gold, 6, dur or 0.5)
	M.sparks(pos, COL.gold, 6)
end

function M.glove(from, to, victim)
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
	local delta = to - from
	local len = math.max(delta.Magnitude, 1)
	local mid = from + delta * 0.55
	local cf = CFrame.lookAt(mid, to)
	local glove = part(Vector3.new(1.3, 1.3, 1.3), CFrame.new(from), COL.red, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	TweenService:Create(glove, SNAP, { CFrame = CFrame.new(to), Size = Vector3.new(1.6, 1.6, 1.6) }):Play()
	shrink(glove, Vector3.new(1.6, 1.6, 1.6), 0.7)
	local disc = part(Vector3.new(0.2, 3.2, 3.2), CFrame.new(to) * CFrame.Angles(0, 0, math.rad(90)), COL.gold, Enum.Material.Neon, Enum.PartType.Cylinder)
	snapSize(disc, Vector3.new(0.2, 3.2, 3.2))
	M.ring(to - Vector3.new(0, 2.5, 0), COL.gold, 4)
	M.sparks(to, COL.gold, 10)
	M.flash(to, Color3.new(1, 1, 1))
	M.debrisHighlight(victim, COL.red, 0.1)
	M.kick(to, 0.8, 8)
	local spring = part(Vector3.new(0.2, 0.2, len), cf, COL.gold, Enum.Material.Neon)
	snapSize(spring, Vector3.new(0.2, 0.2, len))
end

function M.thunderTell(pos)
	if typeof(pos) ~= "Vector3" then return end
	local ground = pos - Vector3.new(0, 2.6, 0)
	M.rune(ground, COL.cyan, 5, 0.24)
end

function M.thunderHit(from, to)
	M.bolt(from, to, COL.cyan)
	if typeof(to) == "Vector3" then
		M.ring(to - Vector3.new(0, 2.6, 0), COL.cyan, 6)
		M.debris(to, COL.ice, 7)
		M.sparks(to, COL.cyan, 14)
		M.flash(to, Color3.new(1, 1, 1))
		M.kick(to, 0.7, 8)
	end
end

function M.stomp(pos, radius)
	if typeof(pos) ~= "Vector3" then return end
	M.ring(pos, COL.yellow, (radius or 15) * 2)
	M.cracks(pos, COL.lava, radius or 12)
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2
		local at = pos + Vector3.new(math.cos(ang) * 4, 0, math.sin(ang) * 4)
		local pillar = part(Vector3.new(0.6, 2.4, 0.6), CFrame.new(at + Vector3.new(0, 0.2, 0)), COL.lava, Enum.Material.Neon)
		snapSize(pillar, Vector3.new(0.6, 2.4, 0.6))
	end
	M.debris(pos, COL.rock, 10)
	M.sparks(pos, COL.yellow, 12)
	M.flash(pos, COL.gold)
	M.kick(pos, 1.2, 11)
end

function M.rocket(char, look, dist)
	local r = rootOf(char)
	if not r or typeof(look) ~= "Vector3" then return end
	local dir = Vector3.new(look.X, 0, look.Z)
	if dir.Magnitude < 0.05 then return end
	dir = dir.Unit
	local length = dist or 24
	for i = 1, 6 do
		local at = r.Position + dir * (length * i / 6) + Vector3.new(0, 0.4, 0)
		local flame = part(Vector3.new(0.7, 0.7, 1.4), CFrame.lookAt(at, at + dir), COL.lava, Enum.Material.Neon)
		snapSize(flame, Vector3.new(0.7, 0.7, 1.4))
		local scorch = part(Vector3.new(0.8, 0.06, 1.6), CFrame.new(at - Vector3.new(0, 2.4, 0)), COL.rock, Enum.Material.Slate)
		snapSize(scorch, Vector3.new(0.8, 0.06, 1.6))
	end
	M.sparks(r.Position, COL.lava, 10, SMOKE)
	M.flash(r.Position, COL.gold)
	M.kick(r.Position, 0.45, 6)
end

function M.grapple(from, to, dest, mode)
	M.bolt(from, to, COL.teal)
	M.rope(from, typeof(dest) == "Vector3" and dest or to, COL.teal, 0.45)
	local latch = typeof(to) == "Vector3" and to or dest
	if typeof(latch) == "Vector3" then
		M.rune(latch, COL.gold, 3.5, 0.2)
		M.debris(latch, COL.rock, 5)
		M.flash(latch, COL.gold)
		M.kick(latch, mode == "yank" and 0.7 or 0.45, 6)
	end
end

function M.blink(from, to)
	for _, pos in ipairs({ from, to }) do
		if typeof(pos) == "Vector3" then
			for i = 1, 5 do
				local ang = (i / 5) * math.pi * 2
				local shard = part(Vector3.new(0.28, 0.9, 0.28), CFrame.new(pos + Vector3.new(math.cos(ang), 1.2, math.sin(ang))), COL.purple, Enum.Material.Neon)
				snapSize(shard, Vector3.new(0.28, 0.9, 0.28))
			end
			M.rune(pos - Vector3.new(0, 2.5, 0), COL.gold, 4, 0.2)
			M.sparks(pos, COL.gold, 10)
			M.flash(pos, COL.purple)
		end
	end
	if typeof(from) == "Vector3" then M.kick(from, 0.4, 10) end
end

function M.pad(pos)
	if typeof(pos) ~= "Vector3" then return end
	M.ring(pos, COL.pink, 6)
end

function M.padPop(pos)
	if typeof(pos) ~= "Vector3" then return end
	M.ring(pos, COL.gold, 8)
	local coil = part(Vector3.new(1.2, 2.2, 1.2), CFrame.new(pos + Vector3.new(0, 0.4, 0)), COL.gold, Enum.Material.Neon, Enum.PartType.Cylinder)
	snapSize(coil, Vector3.new(1.2, 3.4, 1.2))
	M.debris(pos, COL.pink, 6)
	M.flash(pos, COL.gold)
	M.kick(pos, 0.5, 6)
end

function M.banana(pos)
	if typeof(pos) ~= "Vector3" then return end
	M.ring(pos, COL.yellow, 3.5)
end

function M.bananaSlip(pos, model)
	if typeof(pos) == "Vector3" then
		for i = 1, 4 do
			local ribbon = part(Vector3.new(0.15, 0.15, 2.2), CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, i, 0.6), COL.yellow, Enum.Material.Neon)
			snapSize(ribbon, Vector3.new(0.15, 0.15, 2.2))
		end
		M.sparks(pos, COL.yellow, 8)
		M.flash(pos, COL.yellow)
	end
	M.debrisHighlight(model, COL.yellow, 0.2)
end

function M.snap(pos, model)
	if typeof(pos) == "Vector3" then
		M.ring(pos, Color3.fromRGB(220, 48, 48), 4)
		local jaw = part(Vector3.new(1.6, 0.35, 0.3), CFrame.new(pos + Vector3.new(0, 0.4, 0)), Color3.fromRGB(180, 184, 190), Enum.Material.Metal)
		snapSize(jaw, Vector3.new(1.6, 0.35, 0.3))
		M.debris(pos, Color3.fromRGB(140, 144, 150), 5)
		M.flash(pos, Color3.fromRGB(220, 48, 48))
		M.kick(pos, 0.4, 4)
	end
	M.debrisHighlight(model, Color3.fromRGB(220, 48, 48), 0.15)
end

function M.springPop(pos)
	if typeof(pos) ~= "Vector3" then return end
	M.ring(pos, COL.gold, 6)
	local coil = part(Vector3.new(1, 4, 1), CFrame.new(pos + Vector3.new(0, 0.5, 0)), COL.gold, Enum.Material.Neon, Enum.PartType.Cylinder)
	snapSize(coil, Vector3.new(1, 6, 1))
	M.debris(pos, Color3.fromRGB(150, 72, 220), 8)
	M.flash(pos, COL.gold)
	M.kick(pos, 0.8, 8)
end

function M.fakeBoom(pos, radius)
	M.boomBlast(pos, radius or 8)
end

function M.giant(char, dur)
	local r = rootOf(char)
	if r then
		M.rune(r.Position - Vector3.new(0, 2.6, 0), COL.green, 7, 0.25)
		M.ring(r.Position - Vector3.new(0, 2.6, 0), COL.green, 8)
		M.sparks(r.Position, COL.green, 12)
		M.flash(r.Position, COL.green)
	end
	M.debrisHighlight(char, COL.green, math.min(dur or 8, 8))
end

function M.bubblePop(model, pos)
	local at = typeof(pos) == "Vector3" and pos or (rootOf(model) and rootOf(model).Position)
	if at then
		M.dome(at, COL.cyan, 7)
		M.debris(at, COL.ice, 8)
		M.sparks(at, COL.cyan, 12)
		M.flash(at, Color3.new(1, 1, 1))
		M.kick(at, 0.6, 7)
	end
end

function M.speed(char, dur)
	local r = rootOf(char)
	if not r then return end
	M.flash(r.Position, COL.cyan)
	local t0 = os.clock()
	local nextLine = t0
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if os.clock() - t0 > (dur or 5) or not r.Parent then
			conn:Disconnect()
			return
		end
		local now = os.clock()
		if now < nextLine then return end
		nextLine = now + 0.14
		local line = part(Vector3.new(0.12, 0.12, 1.6), r.CFrame * CFrame.new(0, 0, 1.4), COL.cyan, Enum.Material.Neon)
		snapSize(line, Vector3.new(0.12, 0.12, 1.6))
	end)
end

function M.wings(char)
	M.debrisHighlight(char, COL.gold, 0.4)
	local r = rootOf(char)
	if r then
		M.ring(r.Position - Vector3.new(0, 2.5, 0), COL.gold, 4)
		M.sparks(r.Position + Vector3.new(0, 2, 0), COL.gold, 8)
	end
end

function M.wingsSave(char, pos)
	local at = typeof(pos) == "Vector3" and pos or (rootOf(char) and rootOf(char).Position)
	if not at then return end
	for i = 1, 3 do
		M.ring(at + Vector3.new(0, i * 1.2, 0), COL.gold, 3 + i)
	end
	M.sparks(at, COL.white, 12)
	M.flash(at, COL.gold)
	M.kick(at, 0.5, 8)
	M.debrisHighlight(char, COL.gold, 0.4)
end

function M.wall(pos, look)
	if typeof(pos) ~= "Vector3" then return end
	M.rune(pos - Vector3.new(0, 3, 0), COL.ice, 8, 0.25)
	M.flash(pos, COL.ice)
	for i = 1, 4 do
		local brick = part(Vector3.new(2, 1.2, 0.4), CFrame.new(pos + Vector3.new(0, (i - 2.5) * 1.2, 0)), COL.ice, Enum.Material.Glass)
		snapSize(brick, Vector3.new(2, 1.2, 0.4))
	end
end

function M.meteorTell(pos, radius, delay)
	if typeof(pos) ~= "Vector3" then return end
	M.rune(pos, COL.lava, (radius or 11) * 2, delay or 1.2)
end

function M.meteorHit(pos, radius)
	if typeof(pos) ~= "Vector3" then return end
	local rock = part(Vector3.new(3.2, 3.2, 3.2), CFrame.new(pos + Vector3.new(0, 18, 0)), Color3.fromRGB(48, 36, 40), Enum.Material.Slate, Enum.PartType.Ball)
	TweenService:Create(rock, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0)),
	}):Play()
	task.delay(0.12, function()
		if rock.Parent then
			M.cracks(pos, COL.lava, radius or 10)
			M.ring(pos, COL.gold, (radius or 11) * 2)
			M.dome(pos, COL.lava, (radius or 11) * 1.2)
			M.debris(pos, COL.rock, 12)
			M.sparks(pos, COL.lava, 16, SMOKE)
			M.flash(pos, COL.gold)
			M.kick(pos, 1.4, 14)
			rock:Destroy()
		end
	end)
end

function M.fan(origin, look, length, dur)
	if typeof(origin) ~= "Vector3" or typeof(look) ~= "Vector3" then return end
	local dir = Vector3.new(look.X, 0, look.Z)
	if dir.Magnitude < 0.05 then return end
	dir = dir.Unit
	local len = length or 24
	local mid = origin + dir * (len * 0.45) + Vector3.new(0, 1.2, 0)
	for i = 1, 4 do
		local side = (i - 2.5) * 1.4
		local panel = part(Vector3.new(0.35, 3.2, len * 0.7), CFrame.lookAt(mid, mid + dir) * CFrame.new(side, 0, 0), COL.green, Enum.Material.Neon)
		panel.Name = "WindVolume"
		panel.Transparency = 0
		holdThenShrink(panel, Vector3.new(0.35, 3.2, len * 0.8), dur or 1.6)
	end
	M.ring(origin - Vector3.new(0, 2.4, 0), COL.green, 6)
	M.sparks(origin, COL.green, 10)
	M.flash(origin, COL.white)
	M.kick(origin, 0.55, 6)
	for i = 1, 5 do
		local ang = (i / 5) * math.pi * 2
		local cube = part(Vector3.new(0.45, 0.45, 0.45), CFrame.new(mid + Vector3.new(math.cos(ang) * 1.6, math.sin(ang) * 1.6, 0)), COL.white, Enum.Material.SmoothPlastic)
		snapSize(cube, Vector3.new(0.45, 0.45, 0.45))
	end
end

function M.selfHop(up)
	local lp = Players.LocalPlayer
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local v = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(v.X, up or 60, v.Z)
end

function M.selfZip(dest, dur)
	local lp = Players.LocalPlayer
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not r or typeof(dest) ~= "Vector3" then return end
	local from = r.Position
	local t0 = os.clock()
	local T = dur or 0.35
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = (os.clock() - t0) / T
		if t >= 1 or not r.Parent then
			conn:Disconnect()
			if r.Parent then
				r.CFrame = CFrame.new(dest, dest + r.CFrame.LookVector)
				r.AssemblyLinearVelocity = Vector3.new()
			end
			return
		end
		local s = 1 - (1 - t) * (1 - t)
		r.CFrame = CFrame.new(from:Lerp(dest, s), dest)
	end)
end

local MAX_FX = 24
local fxCount = 0

function M.crescent(pos, color)
	if typeof(pos) ~= "Vector3" or fxCount >= MAX_FX then return end
	for i = 1, 5 do
		local ang = math.rad(-70 + i * 28)
		local at = pos + Vector3.new(math.cos(ang) * 3.2, 1.2, math.sin(ang) * 3.2)
		local blade = part(Vector3.new(0.22, 1.6, 0.7), CFrame.new(at) * CFrame.Angles(0, -ang, math.rad(70)), color or COL.gold, Enum.Material.Neon)
		blade.Transparency = 0
		snapSize(blade, Vector3.new(0.22, 1.6, 0.7))
	end
end

function M.spiral(from, to, color)
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
	local orb = part(Vector3.new(0.3, 0.3, 0.3), CFrame.new(from), color or COL.cyan, Enum.Material.Neon, Enum.PartType.Ball)
	orb.Transparency = 0
	snapSize(orb, Vector3.new(1.1, 1.1, 1.1))
	local delta = to - from
	for i = 1, 8 do
		local t = i / 8
		local at = from + delta * t
		local spin = math.rad(i * 45)
		local bead = part(Vector3.new(0.28, 0.28, 0.55), CFrame.lookAt(at, to) * CFrame.Angles(spin, 0, 0) * CFrame.new(0.55, 0, 0), color or COL.cyan, Enum.Material.Neon)
		bead.Transparency = 0
		snapSize(bead, Vector3.new(0.28, 0.28, 0.55))
	end
end

function M.spikes(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	M.rune(pos, color or COL.ice, 8, 0.25)
	for i = 1, 6 do
		local ang = (i / 6) * math.pi * 2
		local at = pos + Vector3.new(math.cos(ang) * 2.4, 1.3, math.sin(ang) * 2.4)
		local spike = part(Vector3.new(0.45, 2.6, 0.45), CFrame.new(at) * CFrame.Angles(0.15, ang, 0), color or COL.ice, Enum.Material.Neon)
		spike.Transparency = 0
		snapSize(spike, Vector3.new(0.45, 2.6, 0.45))
	end
end

function M.brickBurst(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2
		local brick = Instance.new("Part")
		brick.Size = Vector3.new(0.7, 0.35, 0.35)
		brick.Color = color or COL.ice
		brick.Material = Enum.Material.Slate
		brick.Transparency = 0
		brick.Anchored = false
		brick.CanCollide = false
		brick.CanQuery = false
		brick.CanTouch = false
		brick.CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0))
		brick.AssemblyLinearVelocity = Vector3.new(math.cos(ang) * 18, 14, math.sin(ang) * 18)
		brick.Parent = folder()
		TweenService:Create(brick, SHRINK, { Size = Vector3.new(0.04, 0.04, 0.04), Transparency = 1 }):Play()
		Debris:AddItem(brick, 0.7)
	end
end

function M.ascend(pos, color)
	if typeof(pos) ~= "Vector3" then return end
	for i = 1, 3 do
		local y = 0.4 + i * 1.6
		local ring = part(Vector3.new(0.16, 2.2 + i, 2.2 + i), CFrame.new(pos + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)), color or COL.gold, Enum.Material.Neon, Enum.PartType.Cylinder)
		ring.Transparency = 0
		snapSize(ring, Vector3.new(0.16, 3.4 + i, 3.4 + i))
	end
end

function M.bubbleDome(char, dur)
	local root = rootOf(char)
	if not root then return end
	local life = dur or 8
	local facets = {}
	for i = 1, 10 do
		local ang = (i / 10) * math.pi * 2
		local elev = (i % 2 == 0) and 1.1 or 2.2
		local at = root.Position + Vector3.new(math.cos(ang) * 3.1, elev, math.sin(ang) * 3.1)
		local facet = part(Vector3.new(1.3, 1.3, 0.18), CFrame.lookAt(at, root.Position), COL.cyan, Enum.Material.Neon)
		facet.Transparency = 0
		holdThenShrink(facet, Vector3.new(1.3, 1.3, 0.18), life)
		facets[#facets + 1] = { part = facet, ang = ang, elev = elev }
	end
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if os.clock() - t0 > life or not root.Parent then
			conn:Disconnect()
			return
		end
		for _, f in ipairs(facets) do
			if f.part.Parent then
				local at = root.Position + Vector3.new(math.cos(f.ang) * 3.1, f.elev, math.sin(f.ang) * 3.1)
				f.part.CFrame = CFrame.lookAt(at, root.Position)
			end
		end
	end)
end

function M.flourish(action, a, b, c)
	if fxCount >= MAX_FX then
		return
	end
	fxCount += 1
	task.delay(1.3, function()
		fxCount = math.max(0, fxCount - 1)
	end)
	local function at(v)
		if typeof(v) == "Vector3" then
			return v
		end
		if typeof(v) == "Instance" then
			local r = v:FindFirstChild("HumanoidRootPart")
			if r then
				return r.Position
			end
			if v:IsA("BasePart") then
				return v.Position
			end
		end
		return nil
	end
	local here = at(a)
	if action == "bonk" or action == "glove" then
		M.crescent(here, COL.gold)
		if here then
			M.rune(here - Vector3.new(0, 2.6, 0), COL.gold, 6, 0.28)
		end
	elseif action == "boomThrow" then
		local there = at(b) or (here and here + Vector3.new(0, 0, -8))
		M.spiral(here, there, COL.crimson)
	elseif action == "thunderTell" or action == "thunderHit" then
		local there = at(b)
		if here and there then
			M.spiral(here, there, COL.cyan)
		end
		M.bolt(here, there or here, COL.cyan)
	elseif action == "wall" then
		M.spikes(here, COL.ice)
	elseif action == "wallBreak" then
		M.brickBurst(here, COL.ice)
	elseif action == "wings" or action == "wingsSave" then
		M.ascend(here or at(b), COL.gold)
	elseif action == "bubble" then
		M.bubbleDome(a, b)
	elseif action == "meteorTell" or action == "stompHop" or action == "spring" or action == "pad" then
		if here then
			M.rune(here - Vector3.new(0, 2.6, 0), COL.gold, 7, 0.35)
		end
	elseif action == "meteorHit" or action == "stompSlam" then
		M.debris(here, COL.rock, 8)
	end
end

local function beatPos(v)
	if typeof(v) == "Vector3" then
		return v
	end
	if typeof(v) == "Instance" then
		local r = v:FindFirstChild("HumanoidRootPart")
		if r then
			return r.Position
		end
	end
	return nil
end

function M.play(action, a, b, c, d)
	M.flourish(action, a, b, c)
	local here = beatPos(a) or beatPos(b)
	local there = beatPos(b) or here
	if action == "giant" or action == "speed" then
		M.cast(here, COL.green)
		M.impact(here, COL.gold)
		M.ending(here, COL.green)
	elseif action == "boomThrow" or action == "stompHop" or action == "pad" or action == "banana" or action == "spring" or action == "fake" or action == "bubble" or action == "thunderTell" or action == "wings" then
		M.cast(here, COL.gold)
	elseif action == "blink" or action == "grapple" then
		M.cast(here, COL.teal)
		M.impact(there, COL.gold)
		M.ending(there, COL.teal)
	elseif action == "boomBlast" or action == "thunderHit" or action == "stompSlam" or action == "padPop" or action == "bananaSlip" or action == "springPop" or action == "fakeBoom" or action == "bubblePop" or action == "glove" or action == "wall" or action == "wingsSave" then
		M.impact(here, COL.white)
		M.ending(here, COL.gold)
	elseif action == "fan" then
		M.cast(here, COL.green)
		M.impact(here, COL.white)
	elseif action == "fanEnd" then
		M.ending(here, COL.green)
	end
	if action == "boomThrow" then
		if typeof(a) == "Vector3" then M.sparks(a, COL.gold, 6) end
	elseif action == "boomBounce" then
		if typeof(a) == "Vector3" then M.ring(a, COL.gold, 3) end
	elseif action == "boomFuse" then
		M.boomFuse(a, b)
	elseif action == "boomBlast" then
		M.boomBlast(a, b)
	elseif action == "glove" then
		M.glove(a, b, c)
	elseif action == "thunderTell" then
		M.thunderTell(a)
	elseif action == "thunderHit" then
		M.thunderHit(a, b)
	elseif action == "stompHop" then
		M.debrisHighlight(a, COL.yellow, 0.3)
	elseif action == "stompSlam" then
		M.stomp(a, b)
	elseif action == "grapple" then
		M.grapple(a, b, c, d)
	elseif action == "pad" then
		M.pad(a)
	elseif action == "padPop" then
		M.padPop(a)
	elseif action == "blink" then
		M.blink(a, b)
	elseif action == "banana" then
		M.banana(a)
	elseif action == "bananaSlip" then
		M.bananaSlip(a, b)
	elseif action == "spring" then
		if typeof(a) == "Vector3" then M.ring(a, Color3.fromRGB(150, 72, 220), 4) end
	elseif action == "springPop" then
		M.springPop(a)
	elseif action == "fake" then
		if typeof(a) == "Vector3" then M.ring(a, COL.pink, 4) end
	elseif action == "fakeBoom" then
		M.fakeBoom(a, b)
	elseif action == "giant" then
		M.giant(a, b)
	elseif action == "bubble" then
		M.debrisHighlight(a, COL.cyan, 0.3)
	elseif action == "bubblePop" then
		M.bubblePop(a, b)
	elseif action == "speed" then
		M.speed(a, b)
	elseif action == "wings" then
		M.wings(a)
	elseif action == "wingsSave" then
		M.wingsSave(a, b)
	elseif action == "wall" then
		M.wall(a, b)
	elseif action == "fan" then
		M.fan(a, b, c, d)
	elseif action == "fanEnd" then
		-- ending beat already ran above
	elseif action == "wallBreak" then
		-- brick burst already ran in flourish
	elseif action == "selfHop" then
		M.selfHop(a)
	elseif action == "selfZip" then
		M.selfZip(a, b)
	end
end

function M.fromLegacy(action, ...)
	local args = { ... }
	if action == "melee" and args[1] == "R20_BonkHammer" then
		M.bonk(args[2])
		M.flourish("bonk", args[2])
		M.cast(args[2], COL.orange)
		M.impact(args[2], COL.cyan)
		M.ending(args[2], COL.orange)
	elseif action == "dash" and args[4] == "R20_RocketDash" then
		M.rocket(args[1], args[2], args[3])
		M.cast(args[1], COL.lava)
		M.impact(args[2], COL.gold)
		M.ending(args[2], COL.lava)
	elseif action == "cometMark" and args[1] == "R20_MeteorStrike" then
		M.meteorTell(args[2], args[3], args[4])
		M.flourish("meteorTell", args[2])
		M.cast(args[2], COL.lava)
	elseif action == "cometHit" and args[1] == "R20_MeteorStrike" then
		M.meteorHit(args[2], args[3])
		M.flourish("meteorHit", args[2])
		M.impact(args[2], COL.lava)
		M.ending(args[2], COL.gold)
	elseif action == "snap" and args[1] == "R20_SnapTrap" then
		M.snap(args[2], args[3])
		M.impact(args[2], Color3.fromRGB(220, 48, 48))
		M.ending(args[2], COL.gold)
	elseif action == "place" and args[1] == "R20_SnapTrap" then
		M.ring(args[2], Color3.fromRGB(220, 48, 48), 4)
		M.cast(args[2], Color3.fromRGB(220, 48, 48))
	end
end

local idleAngle = 0
local idleRings = {}

local function accentOf(tool)
	local accent = tool:GetAttribute("R20Accent")
	if typeof(accent) == "Color3" then
		return accent
	end
	return Color3.fromRGB(255, 220, 120)
end

local function trackTool(tool, seen)
	local handle = tool:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then
		return
	end
	seen[tool] = true
	local color = accentOf(tool)
	local ring = idleRings[tool]
	if not ring or not ring.Parent then
		ring = part(Vector3.new(0.045, 2.4, 2.4), handle.CFrame, color, Enum.Material.Neon, Enum.PartType.Cylinder)
		ring.Name = "ClientOrbit"
		idleRings[tool] = ring
	end
	ring.Color = color
	-- Thin ring, tilted, orbiting outside the mesh so it does not cover the silhouette.
	ring.CFrame = handle.CFrame * CFrame.new(0, 0.85, 0) * CFrame.Angles(math.rad(68), idleAngle, math.rad(90))
	local equipped = tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid") ~= nil
	local glow = tool:FindFirstChild("PickupGlow")
	if equipped then
		if glow then
			glow:Destroy()
		end
	elseif not glow then
		glow = Instance.new("Highlight")
		glow.Name = "PickupGlow"
		glow.FillTransparency = 0.85
		glow.OutlineTransparency = 1
		glow.FillColor = color
		glow.OutlineColor = color
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = tool
	end
end

function M.stepIdle(dt)
	idleAngle += dt * 2.2
	local seen = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local char = pl.Character
		if char then
			for _, child in ipairs(char:GetChildren()) do
				if child:IsA("Tool") and child:GetAttribute("Roster20") == true then
					trackTool(child, seen)
				end
			end
		end
	end
	for _, child in ipairs(Workspace:GetChildren()) do
		if child:IsA("Tool") and child:GetAttribute("Roster20") == true then
			trackTool(child, seen)
		end
	end
	for tool, ring in pairs(idleRings) do
		if not seen[tool] then
			if ring then ring:Destroy() end
			local glow = tool.Parent and tool:FindFirstChild("PickupGlow")
			if glow then glow:Destroy() end
			idleRings[tool] = nil
		end
	end
end

return M
