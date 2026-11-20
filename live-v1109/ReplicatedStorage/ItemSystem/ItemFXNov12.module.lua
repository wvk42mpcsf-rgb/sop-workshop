-- ItemFXNov12 (assistant, Nov 12 2026 overnight, SOP Test): one clear, chunky VFX language for the kept items, built from
-- Blender-made effect shapes (ReplicatedStorage.ItemFXNov12Lib: Ring, Star4 flare, Puff, Star5, Swoosh, Shard; uploaded as
-- plain untextured meshes) plus the place's own particle textures and its own sound list. the owner Nov 11: "VFX + ANIMATIONS + SFX
-- WORKING TOGETHER ... one clear sequence per item ... no huge effect hiding the hit ... budget for several players on a phone".
-- Lessons from his reference clips (bbstudios: a 1-frame white flash, a sharp 4-point flare, a thin ring, cube shards, all gone in
-- ~1 s; EgorV: readable timing beats particle count) are applied here:
--   * every effect is short (<= ~0.6 s), sharp-edged (flare / ring / shard / swoosh), two hues + white, low LightEmission
--     (the arena has almost no bloom);
--   * a ring is drawn at the REAL reach of the server's action (Shockwave radius, star landing radius), so what you see = what hits;
--   * hit feedback only comes from the server's hit event (n9hit), never from the client's own input;
--   * a live-part budget (70, Low Detail 28) drops decoration first; the flash/ring that tell you a hit landed always play.
-- Behind ReplicatedStorage.ItemFXNov12 (BoolValue). false / missing = every caller keeps its own previous look, exactly.
-- LOOK + SOUND ONLY: nothing here sends to the server or reads/changes a gameplay value.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local IS = RS:WaitForChild("ItemSystem")
local FX = require(IS:WaitForChild("LabFX"))

local M = { ready = true, stats = { fx = {}, skipped = 0, live = 0 } }
local C = Color3.fromRGB
local WHITE, NAVY, GOLD, PEARL, SKY = Color3.new(1, 1, 1), C(30, 42, 74), C(255, 196, 46), C(243, 246, 251), C(150, 214, 255)
local CYAN, CREAM, BLUE, LILAC = C(84, 206, 236), C(255, 244, 205), C(76, 150, 255), C(176, 128, 255)
M.COL = { WHITE = WHITE, NAVY = NAVY, GOLD = GOLD, PEARL = PEARL, SKY = SKY, CYAN = CYAN, CREAM = CREAM, BLUE = BLUE, LILAC = LILAC }
local TEX = {
	glow = "rbxassetid://115262059642167", streak = "rbxassetid://97065097549905", smoke = "rbxassetid://96133699881625",
	feather = "rbxassetid://93624976240149", star4 = "rbxassetid://99065666106233", sparkle = "rbxassetid://112381050041303",
	ring = "rbxassetid://96543115647296",
}
M.TEX = TEX
local player = Players.LocalPlayer

function M.on()
	local v = RS:FindFirstChild("ItemFXNov12")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
local function low() return FX.lowFx and FX.lowFx() or false end
M.low = low
local function now() return os.clock() end
local function count(k) M.stats.fx[k] = (M.stats.fx[k] or 0) + 1 end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function sound(name, at, vol, pitch, len) pcall(FX.sound, name, at, vol, pitch, len) end
M.sound = sound
local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function folder() local ok, f = pcall(FX.folder) if ok and f then return f end return Workspace end
local function NS(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
local function rootOf(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function isMe(m) return m ~= nil and m == player.Character end

-- ===== the budget: decoration is dropped first, the essential cue (flash / reach ring) always plays =====
local CAP_HI, CAP_LO = 70, 28
local function room(n, essential)
	if essential then return true end
	local cap = low() and CAP_LO or CAP_HI
	if M.stats.live + (n or 1) > cap then M.stats.skipped += 1 return false end
	return true
end
M.room = room
local function libPart(name)
	local f = RS:FindFirstChild("ItemFXNov12Lib")
	local p = f and f:FindFirstChild(name)
	if p and p:IsA("BasePart") then return p:Clone() end
	return nil
end
-- one effect piece: a Blender shape when the lib has it (else a plain part of that size), anchored, no collisions, auto-removed
local FALLBACK = { Ring = Vector3.new(2, 0.13, 2), Star4 = Vector3.new(2, 2, 0.12), Puff = Vector3.new(1.2, 1.1, 1.1),
	Star5 = Vector3.new(1.85, 0.64, 1.76), Swoosh = Vector3.new(0.84, 1.94, 0.12), Shard = Vector3.new(0.39, 0.68, 0.38) }
local function piece(name, cf, size, color, transp, life)
	local p = libPart(name)
	if not p then
		p = Instance.new("Part")
		if name == "Puff" or name == "Star5" then p.Shape = Enum.PartType.Ball end
	end
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color or WHITE
	p.Transparency = transp or 0
	p.Size = size or p.Size
	p.CFrame = cf
	p.Parent = folder()
	M.stats.live += 1
	local gone = false
	local function done() if gone then return end gone = true M.stats.live -= 1 if p.Parent then p:Destroy() end end
	task.delay(life or 1, done)
	return p
end
M.piece = piece
local function scaled(name, k)
	local s = FALLBACK[name]
	if name == "Swoosh" and not (RS:FindFirstChild("ItemFXNov12Lib") and RS.ItemFXNov12Lib:FindFirstChild("Swoosh")) then
		s = Vector3.new(0.14, 1.94, 0.14) -- no crescent shape in the lib: a thin wind streak instead of a flat card
	end
	return Vector3.new(s.X * k, s.Y * k, s.Z * k)
end
local function camPos() local cam = Workspace.CurrentCamera return cam and cam.CFrame.Position or Vector3.new(0, 50, 0) end

-- ===== building blocks =====
-- 1-frame white flash on a body (bbstudios): full white for ~50 ms, gone by 0.12 s
local flashes = 0
function M.flash(model, color)
	if not model or flashes > 10 then return end
	flashes += 1
	local h = Instance.new("Highlight")
	h.FillColor = color or WHITE h.OutlineColor = WHITE h.FillTransparency = 0 h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded h.Adornee = model h.Parent = model
	task.delay(0.05, function() if h.Parent then tw(h, 0.07, { FillTransparency = 1, OutlineTransparency = 1 }) end end)
	task.delay(0.14, function() flashes -= 1 h:Destroy() end)
end
-- a sharp 4-point flare facing the camera: big -> small, quick (the "hit" frame)
function M.flare(pos, size, color, dur, essential)
	if not room(1, essential) then return end
	dur = dur or 0.2
	local k = (size or 6) / 2
	local base = CFrame.lookAt(pos, camPos()) * CFrame.Angles(0, 0, math.rad(math.random(-12, 12)))
	local p = piece("Star4", base, scaled("Star4", k), color or WHITE, 0, dur + 0.05)
	tw(p, dur, { Size = scaled("Star4", k * 0.25), Transparency = 0.15, CFrame = base * CFrame.Angles(0, 0, math.rad(25)) }, Enum.EasingStyle.Quart)
	-- a cream echo slightly bigger and behind (the soft edge of the flare)
	if not low() and room(1) then
		local q = piece("Star4", base * CFrame.new(0, 0, 0.2) * CFrame.Angles(0, 0, math.rad(45)), scaled("Star4", k * 0.7), CREAM, 0.35, dur + 0.05)
		tw(q, dur, { Size = scaled("Star4", k * 0.15), Transparency = 1 }, Enum.EasingStyle.Quart)
	end
end
-- a chunky ring that grows to exactly radius r (the real reach), flat unless cf is given
function M.ring(pos, r, color, dur, cf, essential, thick)
	if not room(1, essential) then return end
	dur = dur or 0.3
	local base = cf or CFrame.new(pos)
	local th = thick or 1
	local p = piece("Ring", base, Vector3.new(0.4, 0.13 * th * 1.4, 0.4), color or WHITE, 0, dur + 0.05)
	tw(p, dur, { Size = Vector3.new(r * 2, 0.13 * th * 0.5, r * 2), Transparency = 1 }, Enum.EasingStyle.Quart)
	return p
end
-- cartoon dust puffs: pop up with a little overshoot, drift, shrink away
function M.puffs(pos, n, color, size, spread, dur, up)
	n = low() and math.min(n, 2) or n
	for i = 1, n do
		if not room(1) then return end
		local a = math.rad(i * 360 / n + math.random(-15, 15))
		local off = Vector3.new(math.cos(a), 0, math.sin(a)) * (spread or 1.5)
		local s = (size or 1.6) * (0.75 + math.random() * 0.5)
		local p = piece("Puff", CFrame.new(pos + off * 0.3) * CFrame.Angles(0, math.random() * 6.28, 0), scaled("Puff", s * 0.3), color or PEARL, 0.05, (dur or 0.55) + 0.1)
		tw(p, 0.12, { Size = scaled("Puff", s) }, Enum.EasingStyle.Back)
		task.delay(0.12, function()
			if p.Parent then tw(p, (dur or 0.55) - 0.1, { Size = scaled("Puff", s * 0.2), Transparency = 0.6, CFrame = CFrame.new(pos + off + Vector3.new(0, up or 1.2, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
		end)
	end
end
-- crystal shards flying out and dropping (the "debris" layer)
function M.shards(pos, n, color, speed, dur, dirBias)
	n = low() and 0 or n
	for i = 1, n do
		if not room(1) then return end
		local d = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.2, math.random() - 0.5)
		if dirBias then d = d + dirBias * 0.8 end
		d = d.Unit
		local T = (dur or 0.45) * (0.8 + math.random() * 0.4)
		local to = pos + d * (speed or 9) * T + Vector3.new(0, -4 * T, 0)
		local s = 0.7 + math.random() * 0.6
		local p = piece("Shard", CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), scaled("Shard", s), color or WHITE, 0, T + 0.05)
		tw(p, T, { CFrame = CFrame.new(to) * CFrame.Angles(math.random() * 9, math.random() * 9, math.random() * 9), Size = scaled("Shard", s * 0.3) }, Enum.EasingStyle.Quad)
	end
end
-- a crescent wind swoosh that sweeps round and fades (Big Gust / Leaf Blower / Swap / Boomerang)
function M.swoosh(cf, size, color, dur, turn, essential)
	if not room(1, essential) then return end
	dur = dur or 0.3
	local k = size or 2
	local p = piece("Swoosh", cf, scaled("Swoosh", k * 0.8), color or WHITE, 0.1, dur + 0.05)
	tw(p, dur, { CFrame = cf * CFrame.Angles(0, 0, math.rad(turn or 70)) , Size = scaled("Swoosh", k * 1.15), Transparency = 1 }, Enum.EasingStyle.Quad)
	return p
end
-- a flat ground disc that fades (shows the area for a moment)
function M.disc(pos, r, color, dur, transp)
	if not room(1) then return end
	local p = Instance.new("Part") p.Shape = Enum.PartType.Cylinder
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic p.Color = color or WHITE p.Transparency = transp or 0.45
	p.Size = Vector3.new(0.1, r * 2, r * 2) p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)) p.Parent = folder()
	M.stats.live += 1
	tw(p, dur or 0.4, { Transparency = 1 })
	task.delay((dur or 0.4) + 0.05, function() M.stats.live -= 1 p:Destroy() end)
end
local function emitOnce(pos, o)
	if not room(1, o.essential) then return end
	local a = Instance.new("Attachment") a.Parent = Workspace.Terrain a.WorldPosition = pos
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = o.tex or TEX.glow pe.Color = o.seq or ColorSequence.new(o.c1 or WHITE, o.c2 or o.c1 or WHITE)
	pe.LightEmission = o.le or 0.15 pe.LightInfluence = o.li or 0.3 pe.Size = o.size or NS(o.s0 or 0.8, o.s1 or 0)
	pe.Transparency = o.tr or NS(0, 1) pe.Lifetime = NumberRange.new((o.life or 0.4) * 0.7, o.life or 0.4)
	pe.Speed = NumberRange.new((o.speed or 10) * 0.6, o.speed or 10) pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Drag = o.drag or 3 pe.RotSpeed = NumberRange.new(-(o.rot or 120), o.rot or 120) pe.Rotation = NumberRange.new(0, 360)
	pe.Acceleration = o.accel or Vector3.zero pe.Rate = 0 pe.Parent = a
	if o.dir then a.WorldCFrame = CFrame.lookAt(pos, pos + o.dir) pe.EmissionDirection = Enum.NormalId.Front end
	M.stats.live += 1
	pe:Emit(low() and math.ceil((o.n or 10) * 0.4) or (o.n or 10))
	task.delay((o.life or 0.4) + 0.3, function() M.stats.live -= 1 a:Destroy() end)
end
M.emit = emitOnce

-- ===== the shared hit look (every server-confirmed knock, n9hit) =====
-- before: 3 particle bursts (~40 sprites) + 2 neon rings + a 22-stud light per hit. Now: a flare on the contact point, one ring
-- squashed along the knock direction (it reads WHICH way they fly), 3 shards, one puff behind; under 8 pieces per hit.
local recent = {}
function M.hitLook(model, p, dir, col, big)
	count("hit")
	local t = now()
	for i = #recent, 1, -1 do if t - recent[i] > 0.15 then table.remove(recent, i) end end
	table.insert(recent, t)
	local crowd = #recent > 3 -- several hits in the same instant (a shockwave into a crowd): essentials only
	dir = typeof(dir) == "Vector3" and dir.Magnitude > 0.05 and dir.Unit or Vector3.new(0, 0, -1)
	local face = unitFlat(dir)
	M.flare(p - face * 0.6 + Vector3.new(0, 0.4, 0), big and 7.5 or 5.5, WHITE, big and 0.2 or 0.16, true)
	local cf = CFrame.lookAt(p, p + dir) * CFrame.Angles(math.rad(90), 0, 0)
	M.ring(p, big and 4.6 or 3.4, col or WHITE, 0.24, cf, true, 1.2)
	if crowd then return end
	M.shards(p, big and 5 or 3, col or WHITE, big and 16 or 12, 0.4, face)
	M.puffs(p - face * 1.2 - Vector3.new(0, 1.2, 0), 1, PEARL, big and 2.2 or 1.6, 0.4, 0.45, 0.6)
end

-- ===== SHOCKWAVE ORB (server n9shock: char, pos, radius) =====
-- before: a ForceField dome blown up to 2.1x the reach, a 60-stud neon column, ~80 sprites, a 50-stud light (it hid the hits and
-- did not show the real reach). Now: flash on the slammer, a flare at the orb, a thick white ring that stops EXACTLY at the
-- reach (radius) with a cyan ring under it, dust puffs standing on that edge, a ground disc, shards. Gone in ~0.5 s.
function M.shock(char, pos, radius)
	count("shock")
	local g = pos - Vector3.new(0, 2.8, 0)
	sound("Boom", pos, 1.5, 0.75) sound("Thunder", pos, 1.0, 1.35) sound("Wind", pos, 0.7, 0.8)
	if char then M.flash(char) end
	M.flare(pos, 10, WHITE, 0.22, true)
	M.ring(g + Vector3.new(0, 0.25, 0), radius, WHITE, 0.3, nil, true, 2.2)
	task.delay(0.04, function() M.ring(g + Vector3.new(0, 0.12, 0), radius * 0.97, CYAN, 0.36, nil, true, 1.4) end)
	M.disc(g + Vector3.new(0, 0.06, 0), radius, CYAN, 0.35, 0.55)
	-- dust standing on the reach edge (where the push stops)
	task.delay(0.16, function()
		local n = low() and 4 or 8
		for i = 1, n do
			local a = math.rad(i * 360 / n)
			M.puffs(g + Vector3.new(math.cos(a), 0, math.sin(a)) * radius + Vector3.new(0, 0.6, 0), 1, PEARL, 2.2, 0.3, 0.5, 1.4)
		end
	end)
	M.shards(pos, 8, WHITE, 18, 0.5)
	emitOnce(pos, { tex = TEX.star4, c1 = WHITE, c2 = CYAN, n = 10, speed = 40, life = 0.3, s0 = 1.2, s1 = 0, spread = 180, drag = 6 })
	local r = rootOf(player.Character)
	if r then
		local d = (r.Position - pos).Magnitude
		if d < 70 then pcall(FX.shake, 8 * (1 - d / 70) + (isMe(char) and 2 or 0), 0.4) end
	end
end

-- ===== STAR SHOWER: each star is a chunky gold Blender star that spins down a short trail and lands with a flare + reach ring =====
function M.starPart()
	local p = libPart("Star5")
	if not p then return nil end
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic p.Color = GOLD p.Transparency = 1
	p.Size = scaled("Star5", 1.35)
	p.Parent = folder()
	if not low() then
		local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0.7, 0, 0) a0.Parent = p
		local a1 = Instance.new("Attachment") a1.Position = Vector3.new(-0.7, 0, 0) a1.Parent = p
		local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.22 tr.MinLength = 0.1
		tr.Color = ColorSequence.new(CREAM, GOLD) tr.Transparency = NS(0.2, 1) tr.LightEmission = 0.2 tr.FaceCamera = true
		tr.WidthScale = NS(1, 0.1) tr.Parent = p
	end
	return p
end
function M.starLand(pos, radius)
	count("starLand")
	M.flare(pos + Vector3.new(0, 1.2, 0), 6, WHITE, 0.18, true)
	M.ring(pos + Vector3.new(0, 0.2, 0), radius, GOLD, 0.28, nil, true, 1.6)
	M.shards(pos + Vector3.new(0, 0.6, 0), 4, GOLD, 12, 0.4)
	M.puffs(pos + Vector3.new(0, 0.4, 0), 3, CREAM, 1.5, radius * 0.6, 0.45, 0.8)
	sound("Boom", pos, 0.5, 1.6)
end

-- ===== BIG GUST: while the wind blows, swooshes stream past the local player along the wind (what pushes you is visible) =====
local gustTok = nil
function M.gust(dir, time)
	count("gust")
	local tok = {}
	gustTok = tok
	dir = unitFlat(dir)
	local side = Vector3.new(0, 1, 0):Cross(dir)
	task.spawn(function()
		local t0 = now()
		while gustTok == tok and now() - t0 < (time or 3) do
			local r = rootOf(player.Character)
			local c = r and r.Position or camPos()
			for _ = 1, low() and 1 or 2 do
				local at = c - dir * 14 + side * math.random(-14, 14) + Vector3.new(0, math.random(-2, 6), 0)
				local cf = CFrame.lookAt(at, at + dir) * CFrame.Angles(0, math.rad(90), math.rad(math.random(-20, 20)))
				local p = M.swoosh(cf, 2.2 + math.random() * 1.2, math.random() < 0.5 and WHITE or SKY, 0.5, 30)
				if p then tw(p, 0.5, { CFrame = cf + dir * 22, Transparency = 1 }, Enum.EasingStyle.Linear) end
			end
			task.wait(0.12)
		end
	end)
end
function M.gustEnd() gustTok = nil end

-- ===== SNOW GLOBE: the snow falls around YOU (the old emitter sat at the world origin) =====
local snow = nil
function M.snowOn(tex)
	M.snowOff()
	if low() then return end
	local p = Instance.new("Part") p.Name = "N12Snow" p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false
	p.Transparency = 1 p.Size = Vector3.new(70, 1, 70) p.Parent = folder()
	local pe = Instance.new("ParticleEmitter") pe.Texture = tex or TEX.glow pe.Rate = 45 pe.Lifetime = NumberRange.new(2.5, 3.5)
	pe.Speed = NumberRange.new(5, 9) pe.SpreadAngle = Vector2.new(15, 15) pe.Size = NS(0.45, 0.3) pe.Color = ColorSequence.new(WHITE)
	pe.LightEmission = 0.1 pe.LightInfluence = 0.6 pe.EmissionDirection = Enum.NormalId.Bottom pe.RotSpeed = NumberRange.new(-60, 60)
	pe.Acceleration = Vector3.new(1.5, 0, 0) pe.Parent = p
	local cn = RunService.RenderStepped:Connect(function()
		local c = camPos()
		local r = rootOf(player.Character)
		local at = r and r.Position or c
		p.CFrame = CFrame.new(at.X, math.max(at.Y, c.Y) + 22, at.Z)
	end)
	snow = { p = p, cn = cn }
end
function M.snowOff()
	if snow then snow.cn:Disconnect() if snow.p.Parent then snow.p:Destroy() end snow = nil end
end
function M.iceFlash(pos, r)
	M.ring(pos + Vector3.new(0, 0.15, 0), r, C(200, 240, 255), 0.4, nil, true, 1.2)
	M.flare(pos + Vector3.new(0, 1, 0), 4, WHITE, 0.16)
end

-- ===== SHUFFLE: a flash on each body that is moved, a lilac swoosh where it left, a flare where it lands =====
function M.shuffled(model, from, to)
	if typeof(from) == "Vector3" then
		M.swoosh(CFrame.new(from) * CFrame.Angles(math.rad(90), 0, 0), 2.6, LILAC, 0.3, 120, true)
		M.puffs(from - Vector3.new(0, 1.5, 0), 2, LILAC, 1.4, 1.2, 0.4, 0.6)
	end
	if typeof(to) == "Vector3" then
		M.flare(to, 5, WHITE, 0.18, true)
		M.ring(to - Vector3.new(0, 2.7, 0), 3.2, GOLD, 0.28, nil, true)
	end
	if model then M.flash(model, C(235, 220, 255)) end
end

-- ===== SWAP: both bodies flash, a swoosh swirl at each spot, a flare where each lands =====
function M.swapGo(pa, pb)
	for _, p in ipairs({ pa, pb }) do
		if typeof(p) == "Vector3" then
			M.swoosh(CFrame.new(p) * CFrame.Angles(math.rad(90), 0, 0), 2.4, BLUE, 0.22, 160, true)
			M.swoosh(CFrame.new(p) * CFrame.Angles(math.rad(90), math.rad(180), 0), 2.0, WHITE, 0.22, 160)
		end
	end
end
function M.swapped(a, b, pa, pb)
	for _, m in ipairs({ a, b }) do if m then M.flash(m, C(220, 236, 255)) end end
	for _, p in ipairs({ pa, pb }) do
		if typeof(p) == "Vector3" then
			M.flare(p, 5, WHITE, 0.18, true)
			M.ring(p - Vector3.new(0, 2.7, 0), 3.4, BLUE, 0.26, nil, true)
			M.puffs(p - Vector3.new(0, 2.2, 0), 3, PEARL, 1.4, 1.6, 0.4, 0.6)
		end
	end
end

-- ===== BOOMERANG: a ribbon trail on the flying toy (its path reads), and a quieter whirr =====
function M.boomTrail(part)
	if not part or low() then return end
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.35, 0) a0.Parent = part
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.35, 0) a1.Parent = part
	-- on the hub (it spins in place): a thin ribbon that draws the flight path, not a spinning smear
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.3 tr.MinLength = 0.05
	tr.Color = ColorSequence.new(WHITE, SKY) tr.Transparency = NS(0.25, 1) tr.LightEmission = 0.1 tr.FaceCamera = true
	tr.WidthScale = NS(1, 0.2)
	tr.Parent = part
end

-- ===== LEAF BLOWER: leaves (not gold stars) ride the wind lane, and a swoosh pulses down the REAL push lane =====
function M.blowLeaves(pe2)
	if not pe2 then return end
	pe2.Texture = TEX.feather
	pe2.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 170, 60)), ColorSequenceKeypoint.new(0.5, C(240, 110, 60)), ColorSequenceKeypoint.new(1, C(255, 210, 80)) })
	pe2.LightEmission = 0 pe2.LightInfluence = 0.8 pe2.Size = NS(0.55, 0.4) pe2.RotSpeed = NumberRange.new(-400, 400)
	pe2.Rotation = NumberRange.new(0, 360)
end
function M.blowPulse(root, look, len)
	if not root or not root.Parent then return end
	local from = root.Position + Vector3.new(0, 0.3, 0) + look * 2.5
	local cf = CFrame.lookAt(from, from + look) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, math.rad(90), 0)
	local p = M.swoosh(cf, 1.6, WHITE, 0.35, 0)
	if p then tw(p, 0.35, { CFrame = cf + look * math.min(len or 20, 22), Transparency = 1 }, Enum.EasingStyle.Linear) end
end

-- ===== GRAPPLE PLUNGER: the stick point pops (flare + red ring + a puff) =====
function M.plungerStick(pos, from)
	M.flare(pos, 3.5, WHITE, 0.14, true)
	M.ring(pos, 2.2, C(235, 70, 80), 0.22, CFrame.lookAt(pos, from) * CFrame.Angles(math.rad(90), 0, 0), true)
	M.puffs(pos, 2, PEARL, 1.2, 0.8, 0.4, 0.4)
end

-- ===== holding the pose through the used-up break =====
-- A one-use item's Tool is removed ~0.4 s after the use, and the client's unequip stops every item track: the Leaf Blower's
-- 2.6 s braced hold (and the moments' summon) were cut at 0.4 s, so the stream came out of an empty, dropped hand. Here, on your
-- own character only (your Animator replicates to everyone): if one of these use clips is stopped early because its tool left your
-- hand, the same clip carries on from where it was on a private track, and fades out at its end. For the Leaf Blower a copy of the
-- blower stays in your hand for the stream's time.
M.keepClips = {} -- [animation id number] = true (filled by ItemFXNov12Client from Defs)
local resumed = setmetatable({}, { __mode = "k" })
function M.watchTrack(track, animator, tool)
	if not (track and animator) then return end
	local okN, n = pcall(function() return tonumber(string.match(track.Animation.AnimationId, "%d+")) end)
	if not (okN and n and M.keepClips[n]) or resumed[track] then return end
	local t0 = now()
	track.Stopped:Once(function()
		if not M.on() then return end
		local len = track.Length
		local el = now() - t0
		if not (len and len > 0) or el >= len - 0.12 then return end
		if tool and tool:IsDescendantOf(game) then return end -- a real unequip / switch: the item still exists, leave it stopped
		local hum = animator.Parent
		if not (hum and hum:IsA("Humanoid") and hum.Health > 0) then return end
		local a = Instance.new("Animation") a.AnimationId = track.Animation.AnimationId
		local ok, t2 = pcall(function() return animator:LoadAnimation(a) end)
		if not (ok and t2) then return end
		resumed[t2] = true
		t2:Play(0, 1, 1)
		t2.TimePosition = math.min(el, len - 0.05)
		count("resume")
		task.delay(math.max(0, len - el - 0.2), function() if t2.IsPlaying then t2:Stop(0.2) end end)
	end)
end
-- a local stand-in of a held item (all its visible parts, welded to the arm) for `dur` seconds after the Tool is gone
function M.keepInHand(char, tool, dur)
	if not (char and tool) then return end
	local arm = char:FindFirstChild("Right Arm") or char:FindFirstChild("RightHand")
	if not arm then return end
	local copies = {}
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			local ok, c = pcall(function() return d:Clone() end)
			if ok and c then
				for _, k in ipairs(c:GetChildren()) do if not (k:IsA("SpecialMesh") or k:IsA("Decal") or k:IsA("Texture") or k:IsA("SurfaceAppearance")) then k:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanTouch = false c.CanQuery = false c.Massless = true
				local want = c.Transparency
				c.Transparency = 1
				local wc = Instance.new("WeldConstraint")
				c.CFrame = d.CFrame
				c.Parent = folder()
				wc.Part0 = arm wc.Part1 = c wc.Parent = c
				table.insert(copies, { p = c, want = want, src = d })
			end
		end
	end
	local shown = false
	local function show()
		if shown then return end
		shown = true
		for _, e in ipairs(copies) do if e.p.Parent then e.p.Transparency = e.want end end
	end
	tool.AncestryChanged:Connect(function() if not tool:IsDescendantOf(char) then show() end end)
	task.delay(dur, function() for _, e in ipairs(copies) do if e.p.Parent then e.p:Destroy() end end end)
end

return M
