-- SOPBlessingFXPlus (StarterPlayerScripts, LocalScript) - assistant, SOP Test, Nov 10 2026 (overnight blessing-FX helper #9).
-- Owner, Nov 9 10:57 PM: "Improve and add VFX, SFX, animations, improvements etc to all the Blessings abilities so they all
-- actually look good and nice".  LOOKS + SOUNDS ONLY, drawn on every client for every caster, so everyone sees the same thing.
-- It only LISTENS to what the blessing servers already send to everyone (character / player attributes and their FX remotes,
-- plus RS.SOPBlessingFXCast from ServerScriptService.SOPBlessingFXRelay for the Seraph glide). It never fires a remote, never
-- touches damage, knockback, speed, cooldowns, durations or hitboxes. Every part is anchored, CanCollide/CanTouch/CanQuery off,
-- no shadow, in Workspace.SOPBlessingFXPlus_Local, and removed by Debris; at most CAP effect parts alive at once.
-- Each blessing gets a wind-up (gather ring / charge glow, the caster's camera pulls in a touch), a main effect in its own
-- colour (shock rings, flash discs, light, particles) and an impact (ring + dust/sparks + light), with cast/impact sounds
-- from the game's own library (SOPAudio.LIB / SOPKitSoundDefs ids, all already in this game).
-- Settings: Particles Off (DisableVisualEffects) = no visuals at all; Low Detail Mode = rings/discs only (no particles, no
-- lights); Particles Low = half the particles; Hide Others' Effects = nothing stuck to other players' bodies; Reduced Motion /
-- Camera Shake off = no FOV or shake. Phones get fewer particles.
-- PHANTOM: nothing is ever drawn at an invisible Phantom for other players (only HIS own screen gets a violet edge).
-- CHRONOS: untouched (its ability show is locked and already the best one).
-- ROLLBACK: StarterPlayerScripts.SOPBlessingFXPlus.Disabled = true (and SSS.SOPBlessingFXRelay.Disabled = true).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local lp = Players.LocalPlayer
if not lp then return end

local okF, F = pcall(function() return require(RS:WaitForChild("SOPFeelCore", 20)) end)
if not okF or type(F) ~= "table" then F = nil end
local okA, A = pcall(function() return require(RS:WaitForChild("SOPAudio", 20)) end)
if not okA or type(A) ~= "table" then A = nil end
local okK, KA = pcall(function() return require(RS:WaitForChild("KitAbilities", 20)) end)
if not okK or type(KA) ~= "table" then KA = {} end

-- ===== settings =====
local function st(a) return lp:GetAttribute(a) end
local function visOff() return st("DisableVisualEffects") == true end
local function lowDetail() return st("LowDetailMode") == true end
local function motionOff() return st("ReducedMotion") == true or st("CameraShake") == false end
local function devMul() return (F and F.devMul and F.devMul()) or 1 end
local function pMul()
	if visOff() or lowDetail() then return 0 end
	local m = st("ParticleQuality") == "Low" and 0.5 or 1
	return m * math.clamp(devMul() + 0.15, 0.5, 1)
end

-- ===== pool / cap =====
local CAP = 40
local live = 0
local folder = Instance.new("Folder")
folder.Name = "SOPBlessingFXPlus_Local"
folder.Parent = Workspace

local function room(n) return not visOff() and live + (n or 1) <= CAP end
local function track(inst, life)
	live += 1
	inst.Destroying:Connect(function() live -= 1 end)
	Debris:AddItem(inst, life)
	return inst
end
local function tw(o, t, props, style, dir, rep, rev)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, rep or 0, rev or false), props)
	x:Play()
	return x
end
local function part(props, life)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = folder
	return track(p, life)
end

local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- a Cylinder part lies on its side: this stands its axis up (a flat disc)

-- a shock ring on the ground: ForceField draws the bright rim, so it reads as a ring, not a plate
local function ring(pos, color, r0, r1, t, transp, mat)
	if not pos or not room(1) then return end
	local p = part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, r0 * 2, r0 * 2), Color = color,
		Transparency = transp or 0, Material = mat or Enum.Material.ForceField, CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.12, r1 * 2, r1 * 2), Transparency = 1 })
	return p
end
-- a gather ring that closes in (the wind-up)
local function gather(pos, color, r0, r1, t)
	if not pos or not room(1) then return end
	local p = part({ Name = "Gather", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, r0 * 2, r0 * 2), Color = color,
		Transparency = 0.7, Material = Enum.Material.ForceField, CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.3, r1 * 2, r1 * 2), Transparency = 0.05 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	return p
end
-- a flat glowing disc flash on the ground
local function disc(pos, color, r0, r1, t, transp)
	if not pos or not room(1) then return end
	local p = part({ Name = "Disc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, r0 * 2, r0 * 2), Color = color,
		Transparency = transp or 0.35, CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.05, r1 * 2, r1 * 2), Transparency = 1 })
	return p
end
-- a ball that grows (burst) or shrinks (charge / implode)
local function ball(pos, color, d0, d1, t, transp0, transp1, mat, style)
	if not pos or not room(1) then return end
	local p = part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = Vector3.new(d0, d0, d0), Color = color,
		Transparency = transp0 or 0.4, Material = mat or Enum.Material.Neon, CFrame = CFrame.new(pos) }, t + 0.1)
	tw(p, t, { Size = Vector3.new(d1, d1, d1), Transparency = transp1 or 1 }, style or Enum.EasingStyle.Quad)
	return p
end
-- a vertical beam of light (column) that fades
local function column(pos, color, w, h, t, fromAbove)
	if not pos or not room(1) then return end
	local c = CFrame.new(pos + Vector3.new(0, h / 2, 0))
	local p = part({ Name = "Column", Shape = Enum.PartType.Cylinder, Size = Vector3.new(fromAbove and h or 0.5, w, w), Color = color,
		Transparency = 0.25, CFrame = c * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(h, w * 0.15, w * 0.15), Transparency = 1 })
	return p
end
-- a short point-light flash (skipped on Low Detail)
local function light(pos, color, range, bright, t)
	if not pos or lowDetail() or not room(1) then return end
	local p = part({ Name = "Light", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, t + 0.1)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = bright or 3
	l.Shadows = false
	l.Parent = p
	tw(l, t, { Brightness = 0 })
end
local TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
}
-- one-shot particle burst (Emit, no running emitter); opt = { tex, speed, size, life, up, drag, spread, colors }
local function burst(pos, color, n, opt)
	opt = opt or {}
	n = math.floor((n or 10) * pMul() + 0.5)
	if not pos or n <= 0 or not room(1) then return end
	local life = opt.life or 0.6
	local p = part({ Name = "Burst", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, life + 0.4)
	local a = Instance.new("Attachment")
	a.Parent = p
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX[opt.tex or "spark"]
	e.Color = opt.colors or ColorSequence.new(color)
	e.LightEmission = opt.emission or 0.7
	e.LightInfluence = 0
	local sz = opt.size or 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, sz), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life)
	local sp = opt.speed or 12
	e.Speed = NumberRange.new(sp * 0.5, sp)
	e.SpreadAngle = opt.spread or Vector2.new(180, 180)
	e.Acceleration = opt.accel or Vector3.new(0, -(opt.gravity or 6), 0)
	e.Drag = opt.drag or 3
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-120, 120)
	if opt.up then e.EmissionDirection = Enum.NormalId.Top e.SpreadAngle = Vector2.new(35, 35) end
	e.Rate = 0
	e.Enabled = false
	e.Parent = a
	e:Emit(n)
end
-- small solid pieces that fly out and drop (key-cap shards, bone bits); skipped on Low Detail
local function shards(pos, colors, n, out, t)
	if not pos or lowDetail() then return end
	n = math.floor(n * math.clamp(devMul() + 0.2, 0.5, 1) + 0.5)
	for i = 1, n do
		if not room(1) then return end
		local s = 0.35 + math.random() * 0.35
		local ang = (i / n) * math.pi * 2 + math.random() * 0.5
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local p = part({ Name = "Shard", Size = Vector3.new(s, s * 0.55, s), Color = colors[(i - 1) % #colors + 1], Material = Enum.Material.SmoothPlastic,
			Transparency = 0, CFrame = CFrame.new(pos + dir * 0.8) * CFrame.Angles(math.random() * 6, math.random() * 6, 0) }, t + 0.1)
		local to = pos + dir * (out * (0.6 + math.random() * 0.4)) + Vector3.new(0, -2 - math.random() * 3, 0)
		tw(p, t, { CFrame = CFrame.new(to) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
end

-- ===== sound (SOPAudio = the game's mix: Settings Effects volume applies) =====
local sndAt = {}
local sndN, sndT = 0, 0
local function sfx(key, pos, vol, speed, cut)
	if not A or not A.play then return end
	local now = os.clock()
	if sndAt[key] and now - sndAt[key] < 0.06 then return end -- the same sound twice in one frame = one sound
	if now - sndT > 0.5 then sndN, sndT = 0, now end
	if sndN >= 8 then return end -- never more than 8 of these sounds in half a second
	sndN += 1
	sndAt[key] = now
	local o = { kind = "SFX", vol = vol or 0.4, speed = speed or 1, at = pos, var = 0.04 }
	if cut then o.fade = { cut, 0.25 } end
	pcall(A.play, key, o)
end
local function id(n) return "rbxassetid://" .. tostring(n) end
local SND = {
	BubblePop = id(9113263647), Bubbles = id(9112872239), Warp = id(9125648137), Fire = id(9114446852), Boom = id(9117982785),
	Flap = id(9120776015), Punch = id(9117969687), Thunder = id(9126082854),
}

-- ===== caster camera (small; SOPFeelAbility already punches the FOV the moment a blessing fires) =====
local function mine(char) return char ~= nil and char == lp.Character end
local function camPull(char, d) if F and mine(char) and not motionOff() then pcall(F.fov, -(d or 2), 0.08, 0.35) end end
local function camPunch(char, d) if F and mine(char) and not motionOff() then pcall(F.fov, d or 2.5, 0.05, 0.3) end end
local function camShake(char, m, t) if F and mine(char) and not motionOff() then pcall(F.shake, m or 0.3, t or 0.25) end end

-- ===== characters =====
local function rootOf(char) return char and char.Parent and char:FindFirstChild("HumanoidRootPart") end
local function hidden(char) return char ~= nil and char:GetAttribute("PhantomInvisible") == true end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.IgnoreWater = false
local function ground(char, from, depth)
	local root = rootOf(char)
	from = from or (root and root.Position)
	if not from then return nil end
	rp.FilterDescendantsInstances = { folder, char }
	local ok, hit = pcall(function() return Workspace:Raycast(from, Vector3.new(0, -(depth or 14), 0), rp) end)
	if ok and hit then return hit.Position + Vector3.new(0, 0.12, 0) end
	return nil
end
local function feet(char)
	local root = rootOf(char)
	if not root then return nil end
	return ground(char, root.Position, 6) or (root.Position - Vector3.new(0, 2.9, 0))
end
local function airborne(char)
	local root = rootOf(char)
	return root ~= nil and ground(char, root.Position, 6) == nil
end
-- poll (10 Hz, bounded) until the character is on the ground again after having left it; then fn(feetPos)
local function onLanding(char, maxT, fn, needAir)
	task.spawn(function()
		local t0 = os.clock()
		local wasAir = not needAir
		while os.clock() - t0 < maxT do
			task.wait(0.1)
			if not rootOf(char) then return end
			if airborne(char) then wasAir = true
			elseif wasAir and os.clock() - t0 > 0.25 then
				local g = feet(char)
				if g then pcall(fn, g) end
				return
			end
		end
	end)
end
local function othersHidden(char) return st("HideOthersFX") == true and not mine(char) end
local function asChar(who)
	if typeof(who) ~= "Instance" then return nil end
	if who:IsA("Player") then return who.Character end
	if who:IsA("Model") then return who end
	return nil
end
local function v3(x, fallback)
	if typeof(x) == "Vector3" then return x end
	if typeof(x) == "CFrame" then return x.Position end
	return fallback
end
local gap = {}
local function throttle(key, s)
	local now = os.clock()
	if gap[key] and now - gap[key] < s then return false end
	gap[key] = now
	return true
end

local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local COL = {
	Kangaroo = C(255, 236, 200), Flash = C(255, 225, 60), Tank = C(200, 150, 90), Swimmer = C(70, 180, 255),
	HotPotato = C(255, 130, 40), Sloth = C(130, 200, 255), Phantom = C(168, 110, 255), Web = C(240, 242, 250),
	Builder = C(80, 170, 255), Keys = C(235, 240, 255), Phoenix = C(255, 140, 40), Judas = C(255, 205, 80),
	Berserker = C(235, 45, 45), Infinity = C(160, 80, 255), Necro = C(90, 255, 140), Seraph = C(255, 230, 150),
	Dust = C(205, 190, 165), DarkDust = C(120, 95, 70), White = C(255, 255, 255),
}
local KEYCAPS = { C(245, 246, 250), C(210, 214, 225), C(120, 220, 255), C(255, 140, 220), C(255, 225, 90) }

-- =====================================================================================================================
-- KEYBOARD WARRIOR: the key caps arriving under her (player attribute AirWalking) and DROP KEYS / caps running out mid-air
-- =====================================================================================================================
local function keysOn(char)
	if hidden(char) or not throttle("kw_on" .. tostring(char), 1.2) then return end
	local f = feet(char)
	if not f then return end
	ring(f, COL.Keys, 1, 5, 0.35, 0.1)
	burst(f, C(150, 225, 255), 5, { size = 0.5, speed = 6, life = 0.45, gravity = -2 })
	sfx("MetalClick", f, 0.22, 1.35)
end
local function keysDrop(char)
	if hidden(char) or not throttle("kw_drop" .. tostring(char), 0.6) then return end
	local f = feet(char) or (rootOf(char) and rootOf(char).Position)
	if not f then return end
	-- cast: the caps burst apart under her
	disc(f, C(200, 235, 255), 0.5, 4.5, 0.25, 0.3)
	ring(f, COL.Keys, 1, 8, 0.4, 0)
	shards(f, KEYCAPS, 10, 7, 0.6)
	burst(f, C(160, 230, 255), 12, { size = 0.6, speed = 14, life = 0.5 })
	sfx("MetalClick", f, 0.4, 0.95)
	task.delay(0.05, function() sfx("MetalClick", f, 0.32, 1.3) end)
	sfx("ClothWhoosh", f, 0.3, 1.1)
	camPunch(char, 2)
	-- impact: when she lands
	onLanding(char, 4, function(g)
		ring(g, COL.Dust, 1, 7, 0.4, 0.2)
		burst(g, COL.Dust, 8, { tex = "smoke", size = 1.6, speed = 6, life = 0.6, gravity = 1, emission = 0 })
		sfx("FallThud1", g, 0.35, 1.05)
	end, false)
end

-- =====================================================================================================================
-- SERAPH: Glide (relay kind "glide"): halo + light from above at take-off, drifting gold sparkles while she glides, soft landing
-- =====================================================================================================================
local seraphTrail = {}
local function seraphGlide(char, dur)
	local root = rootOf(char)
	if not root or hidden(char) then return end
	dur = math.clamp(tonumber(dur) or (KA.Seraph and KA.Seraph.duration) or 5, 1, 8)
	local p = root.Position
	-- wind-up / cast
	ball(p, COL.Seraph, 7, 1.2, 0.18, 0.75, 0.2, Enum.Material.ForceField, Enum.EasingStyle.Quad)
	camPull(char, 1.5)
	task.delay(0.16, function()
		if not rootOf(char) then return end
		local q = rootOf(char).Position
		column(q - Vector3.new(0, 3, 0), C(255, 245, 210), 3, 18, 0.4, true)
		ring(q + Vector3.new(0, 2.6, 0), COL.Seraph, 1, 7, 0.45, 0)
		ring(q - Vector3.new(0, 2.8, 0), C(255, 250, 230), 1.5, 9, 0.5, 0.2)
		burst(q, C(255, 240, 190), 16, { size = 0.7, speed = 10, life = 0.8, gravity = -1 })
		light(q, COL.Seraph, 16, 3, 0.4)
		sfx("Chime", q, 0.35, 1.1, 1.0)
		sfx("MagicSwoosh", q, 0.35, 1.15)
	end)
	-- main: gold sparkles drifting off her while she glides (a local emitter on HER root; gone when the glide ends)
	if pMul() > 0 and not othersHidden(char) then
		if seraphTrail[char] then pcall(function() seraphTrail[char]:Destroy() end) end
		local a = Instance.new("Attachment")
		a.Name = "SOPBlessingFXPlus_Glide"
		a.Position = Vector3.new(0, 0.5, 0.6)
		local e = Instance.new("ParticleEmitter")
		e.Texture = TEX.spark
		e.Color = ColorSequence.new(C(255, 245, 205), COL.Seraph)
		e.LightEmission = 0.8
		e.LightInfluence = 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.6, 1.0)
		e.Speed = NumberRange.new(0.5, 2)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = Vector3.new(0, -2, 0)
		e.Rate = math.max(3, math.floor(10 * pMul()))
		e.Parent = a
		a.Parent = root
		seraphTrail[char] = a
		Debris:AddItem(a, dur + 1.2)
		task.delay(dur, function() if e.Parent then e.Enabled = false end end)
		a.Destroying:Connect(function() if seraphTrail[char] == a then seraphTrail[char] = nil end end)
	end
	-- impact: the landing
	onLanding(char, dur + 2.5, function(g)
		ring(g, COL.Seraph, 1, 6, 0.4, 0.1)
		disc(g, C(255, 250, 235), 0.5, 3.5, 0.3, 0.5)
		burst(g, C(255, 240, 190), 8, { size = 0.5, speed = 6, life = 0.6, gravity = -1 })
		sfx("BellDing", g, 0.22, 1.2, 0.8)
	end, true)
end

-- =====================================================================================================================
-- SLOTH: Hibernate (player attribute SlothImmune): a soft blue bubble shell while he sleeps untouchable; it POPS when he wakes
-- =====================================================================================================================
local slothShell = {}
local function slothSleep(char)
	local root = rootOf(char)
	if not root or hidden(char) then return end
	local p = root.Position
	local f = feet(char)
	gather(f, COL.Sloth, 6, 1.2, 0.25)
	disc(f, C(190, 225, 255), 0.5, 5, 0.4, 0.4)
	sfx("Chime", p, 0.28, 0.7, 0.9)
	camPull(char, 1.5)
	if othersHidden(char) or not room(1) then return end
	if slothShell[char] then pcall(function() slothShell[char]:Destroy() end) end
	local max = ((KA.Sloth and KA.Sloth.duration) or 5) + 2
	local b = part({ Name = "SlothShell", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Color = COL.Sloth,
		Transparency = 0.15, Material = Enum.Material.ForceField, CFrame = CFrame.new(p) }, max)
	slothShell[char] = b
	tw(b, 0.35, { Size = Vector3.new(8.5, 8.5, 8.5) }, Enum.EasingStyle.Back)
	task.delay(0.36, function()
		if b.Parent and slothShell[char] == b and not (F and F.reduced and F.reduced()) then
			tw(b, 1.1, { Size = Vector3.new(9.3, 9.3, 9.3) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		end
	end)
	-- follow him (he is held still while asleep; this only matters if something moves him)
	-- Nov 10 (task 97204762): + a slow "breathing" pulse while he sleeps: a soft ring at his feet and two drifting sparkles about
	-- once a second (at most 6 a nap), so the nap reads as a nap now that there is no yawn after it
	task.spawn(function()
		local nextPulse, pulses = os.clock() + 0.7, 0
		while b.Parent and slothShell[char] == b do
			local r = rootOf(char)
			if not r then break end
			if (r.Position - b.Position).Magnitude > 0.4 then b.CFrame = CFrame.new(r.Position) end
			if os.clock() >= nextPulse and pulses < 6 then
				nextPulse, pulses = os.clock() + 1.05, pulses + 1
				local f2 = feet(char)
				ring(f2, C(190, 225, 255), 2, 6.5, 0.9, 0.35)
				burst(r.Position + Vector3.new(0, 3.2, 0), C(200, 230, 255), 2, { size = 0.5, speed = 2, life = 1.1, gravity = -2.5, up = true })
			end
			task.wait(0.1)
		end
	end)
end
local function slothWake(char)
	local b = slothShell[char]
	slothShell[char] = nil
	local root = rootOf(char)
	local p = (b and b.Parent and b.Position) or (root and root.Position)
	if b and b.Parent then
		TweenService:Create(b, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(13, 13, 13), Transparency = 1 }):Play()
		Debris:AddItem(b, 0.3)
	end
	if not p or hidden(char) then return end
	local f = feet(char) or (p - Vector3.new(0, 2.9, 0))
	ring(f, COL.Sloth, 2, 14, 0.45, 0)
	ball(p, C(210, 235, 255), 6, 12, 0.25, 0.55, 1)
	burst(p, C(170, 220, 255), 14, { size = 0.8, speed = 16, life = 0.5 })
	light(p, COL.Sloth, 16, 2.5, 0.35)
	sfx(SND.BubblePop, p, 0.5, 0.9)
	-- Nov 10: he just wakes up now (no yawn): a soft upward sparkle stretch and a bright chime
	task.delay(0.12, function() burst(p + Vector3.new(0, 1, 0), C(225, 240, 255), 8, { size = 0.6, speed = 7, life = 0.7, gravity = -3, up = true }) end)
	sfx("Chime", p, 0.2, 1.25, 0.6)
	camShake(char, 0.2, 0.2)
end

-- =====================================================================================================================
-- PHANTOM: Vanish (character attribute PhantomInvisible; Nov 10: 1.5x speed/jump/push while hidden). Invisible must stay invisible: OTHER players get nothing new
-- while he is hidden. His own screen gets a violet edge for the whole 6 s; everyone sees a small "materialise" when he is back.
-- =====================================================================================================================
-- Nov 10 (task 97204762): while hidden she is 1.5x fast / high / strong; HER screen only (this LocalScript's parts never replicate)
-- gets a faint violet trail and drifting wisps on her body so she can feel the boost. Other players still get nothing.
local phantomLocal = {}
local function phantomLocalOff(char)
	local t = phantomLocal[char]
	phantomLocal[char] = nil
	if t then for _, x in ipairs(t) do pcall(function() x:Destroy() end) end end
end
local function phantomOn(char)
	if not mine(char) then return end
	local dur = (KA.Phantom and KA.Phantom.duration) or 6
	if F then pcall(F.edge, COL.Phantom, 0.32, 0.5, math.max(0.5, dur - 0.5)) end
	camPull(char, 3)
	sfx("MagicSwoosh", nil, 0.3, 0.8)
	if char:GetAttribute("PhantomBoost") ~= nil then sfx(SND.Warp, nil, 0.22, 1.35) end
	local root = rootOf(char)
	if not root or visOff() then return end
	phantomLocalOff(char)
	local made = {}
	local a0 = Instance.new("Attachment") a0.Name = "SOPPhantomLocalA" a0.Position = Vector3.new(0, 1.2, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "SOPPhantomLocalB" a1.Position = Vector3.new(0, -1.8, 0) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "SOPPhantomLocalTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.35
	tr.LightEmission = 0.6 tr.LightInfluence = 0 tr.Color = ColorSequence.new(COL.Phantom, C(220, 200, 255))
	tr.Transparency = NumberSequence.new(0.55, 1) tr.WidthScale = NumberSequence.new(1, 0.1) tr.Parent = root
	table.insert(made, a0) table.insert(made, a1) table.insert(made, tr)
	local n = pMul()
	if n > 0 then
		local e = Instance.new("ParticleEmitter") e.Name = "SOPPhantomLocalWisps" e.Texture = TEX.spark
		e.Color = ColorSequence.new(C(205, 175, 255)) e.LightEmission = 0.8 e.LightInfluence = 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new(0.3, 1) e.Lifetime = NumberRange.new(0.35, 0.6) e.Rate = math.floor(10 * n + 0.5)
		e.Speed = NumberRange.new(1, 3) e.SpreadAngle = Vector2.new(180, 180) e.Parent = a1
		table.insert(made, e)
	end
	phantomLocal[char] = made
	for _, x in ipairs(made) do Debris:AddItem(x, dur + 1.5) end
end
local function phantomOff(char)
	phantomLocalOff(char)
	local root = rootOf(char)
	if not root then return end
	local p = root.Position
	ball(p, COL.Phantom, 7, 1.5, 0.25, 0.7, 0.3, Enum.Material.ForceField, Enum.EasingStyle.Quad)
	task.delay(0.24, function()
		local f = feet(char) or (p - Vector3.new(0, 2.9, 0))
		ring(f, COL.Phantom, 1, 6, 0.35, 0.1)
		ring(f, C(220, 200, 255), 1, 10, 0.5, 0.4) -- Nov 10: a second, wider soft ring
		burst(p, C(205, 175, 255), 10, { size = 0.6, speed = 8, life = 0.5 })
		light(p, COL.Phantom, 14, 2, 0.35)
	end)
	sfx("Chime", p, 0.22, 1.35, 0.6)
	sfx(SND.Warp, p, 0.18, 1.5, 0.5)
	if mine(char) and F then pcall(F.edge, COL.Phantom, 0.25, 0.3) end
end

-- =====================================================================================================================
-- TANK: Belly Flop (character attributes BellyFlop / BellyFlopAir, remote BellyFlopImpact)
-- =====================================================================================================================
local function tankWindup(char)
	if hidden(char) then return end
	local f = feet(char)
	gather(f, COL.Tank, 7, 1.5, 0.32)
	burst(f, COL.Dust, 6, { tex = "smoke", size = 1.4, speed = 4, life = 0.5, gravity = 1, emission = 0 })
	sfx("ClothWhoosh", f, 0.35, 0.8)
	camPull(char, 2.5)
end
local function tankTakeoff(char)
	if hidden(char) then return end
	local f = feet(char)
	ring(f, COL.Tank, 1, 8, 0.4, 0.1)
	burst(f, COL.Dust, 10, { tex = "smoke", size = 2, speed = 8, life = 0.6, gravity = 1, emission = 0 })
	sfx("Whoosh", f, 0.3, 0.8)
end
local function tankImpact(pos, radius, who)
	pos = v3(pos)
	if not pos then return end
	local r = math.clamp(tonumber(radius) or 10, 4, 20)
	local g = ground(nil, pos + Vector3.new(0, 3, 0), 10) or pos
	disc(g, COL.DarkDust, 1.5, r * 1.1, 0.5, 0.25)
	ring(g, C(255, 190, 120), 2, r * 2.2, 0.5, 0)
	light(g + Vector3.new(0, 2, 0), C(255, 170, 90), 24, 3, 0.4)
	burst(g, COL.Dust, 14, { tex = "smoke", size = 2.4, speed = 14, life = 0.7, gravity = 2, emission = 0 })
	sfx("BodyImpact2", g, 0.45, 0.75)
	local char = asChar(who)
	camShake(char, 0.45, 0.35)
end

-- =====================================================================================================================
-- NECROMANCER: Raise Dead (player attribute SkeletonCharges going down) + every skeleton CLIMBING out of the ground
-- =====================================================================================================================
local function necroCast(char)
	local root = rootOf(char)
	if not root or hidden(char) then return end
	local f = feet(char)
	local front = f and (f + root.CFrame.LookVector * 4)
	gather(f, COL.Necro, 7, 1.5, 0.25)
	camPull(char, 1.5)
	task.delay(0.22, function()
		disc(front, COL.Necro, 1, 7, 0.45, 0.3)
		column(front, COL.Necro, 2.2, 14, 0.5, false)
		light(front and (front + Vector3.new(0, 2, 0)), COL.Necro, 18, 3, 0.45)
		burst(front, C(140, 255, 170), 12, { tex = "smoke", size = 1.6, speed = 7, life = 0.8, gravity = -3, emission = 0.6, up = true })
		sfx("MagicStinger", front, 0.32, 0.8, 1.1)
	end)
end
local function skeletonRise(sk)
	if sk:GetAttribute("NecroV2") then return end -- Nov 10: NecroV2 skeletons are drawn by SOPNecroV2FX
	task.spawn(function()
		local hrp = sk:WaitForChild("HumanoidRootPart", 2)
		if not hrp or not sk.Parent then return end
		if not throttle("skel", 0.25) then return end
		local g = ground(sk, hrp.Position + Vector3.new(0, 2, 0), 12) or (hrp.Position - Vector3.new(0, 2.9, 0))
		disc(g, C(40, 30, 25), 1, 4.5, 0.6, 0.2)
		ring(g, COL.Necro, 1, 6, 0.45, 0)
		shards(g, { C(235, 230, 215), C(210, 205, 190) }, 6, 4, 0.55)
		burst(g, C(140, 255, 170), 10, { tex = "smoke", size = 1.2, speed = 6, life = 0.7, gravity = -2, emission = 0.5, up = true })
		sfx("FallThud1", g, 0.35, 0.7)
	end)
end

-- =====================================================================================================================
-- KANGAROO: Super Jump (Nov 10; KangarooEvent crouch = launch / zip / land)
-- =====================================================================================================================
-- Nov 10 (task 97204762): "crouch" = the Super Jump launch. A spring flash under his feet, a short upward light streak that
-- shoots up with him, dust and a whoosh; on landing ("land") the stomp below plus a few dust chunks and a thud.
local function rooCrouch(char, at)
	if hidden(char) then return end
	local f = feet(char) or v3(at)
	gather(f, COL.Kangaroo, 6, 1.2, 0.25)
	burst(f, COL.Dust, 5, { tex = "smoke", size = 1.2, speed = 4, life = 0.45, gravity = 1, emission = 0 })
	if f and not airborne(char) then
		disc(f, C(255, 245, 225), 0.6, 5, 0.25, 0.25)
		column(f, COL.Kangaroo, 2.4, 20, 0.4, false)
		burst(f + Vector3.new(0, 0.6, 0), C(255, 240, 200), 8, { size = 0.6, speed = 14, life = 0.45, up = true, gravity = 4 })
	else
		ring(rootOf(char) and (rootOf(char).Position - Vector3.new(0, 2.6, 0)) or f, COL.Kangaroo, 1, 8, 0.3, 0.15) -- mid-air: a kick-off ring under him
	end
	sfx("Whoosh", f, 0.4, 1.15)
	camPull(char, 2)
end
local function rooZip(char, at)
	if hidden(char) then return end
	local f = v3(at) and (ground(char, v3(at) + Vector3.new(0, 1, 0), 8) or v3(at)) or feet(char)
	ring(f, COL.Kangaroo, 1, 7, 0.35, 0.1)
	burst(f, COL.Dust, 8, { tex = "smoke", size = 1.6, speed = 8, life = 0.5, gravity = 1, emission = 0 })
end
local function rooLand(char, at)
	local p = v3(at) or (rootOf(char) and rootOf(char).Position)
	if not p or hidden(char) then return end
	local g = ground(char, p + Vector3.new(0, 3, 0), 10) or p
	disc(g, COL.Kangaroo, 1, 6, 0.3, 0.3)
	ring(g, COL.Kangaroo, 2, 20, 0.45, 0)
	task.delay(0.08, function() ring(g, COL.Dust, 2, 13, 0.45, 0.1) end)
	light(g + Vector3.new(0, 2, 0), C(255, 240, 210), 18, 2.5, 0.35)
	burst(g, COL.Dust, 14, { tex = "smoke", size = 2, speed = 12, life = 0.6, gravity = 2, emission = 0 })
	shards(g + Vector3.new(0, 0.4, 0), { COL.Dust, COL.DarkDust }, 5, 6, 0.5) -- Nov 10: a few dust chunks
	sfx("BodyImpact2", g, 0.35, 0.9)
	sfx("FallThud1", g, 0.3, 0.8)
end

-- =====================================================================================================================
-- BUILDERMAN: Bridge Builder (BuildermanEvent "build", from s to f): blue cast ring, then a blueprint light sweeps the bridge
-- =====================================================================================================================
local function buildCast(char, s, f)
	if hidden(char) then return end
	local ft = feet(char)
	ring(ft, COL.Builder, 1, 7, 0.4, 0.1)
	burst(ft and ft + Vector3.new(0, 2, 0), C(150, 210, 255), 8, { size = 0.6, speed = 9, life = 0.45 })
	sfx("MetalClick", ft, 0.35, 0.9)
	camPunch(char, 1.5)
	s, f = v3(s), v3(f)
	if not (s and f) or (f - s).Magnitude < 2 then return end
	task.delay(1.25, function()
		if not room(1) then return end
		local len = (f - s).Magnitude
		local bar = part({ Name = "Sweep", Size = Vector3.new(5, 0.3, 0.6), Color = C(140, 210, 255), Transparency = 0.2,
			CFrame = CFrame.lookAt(s + Vector3.new(0, 0.6, 0), f + Vector3.new(0, 0.6, 0)) }, 0.75)
		tw(bar, math.clamp(len / 160, 0.25, 0.6), { CFrame = CFrame.lookAt(f + Vector3.new(0, 0.6, 0), f + (f - s).Unit + Vector3.new(0, 0.6, 0)) }, Enum.EasingStyle.Sine)
		task.delay(0.6, function() if bar.Parent then tw(bar, 0.12, { Transparency = 1 }) end end)
		task.delay(math.clamp(len / 160, 0.25, 0.6), function()
			ring(f, COL.Builder, 1, 6, 0.35, 0.1)
			sfx("BellDing", f, 0.2, 1.3, 0.7)
		end)
	end)
end

-- =====================================================================================================================
-- WEB SHOOTER: Web Swing (character attribute WebSwing): a white thwip flash on the cast, a ring + dust when he lands
-- =====================================================================================================================
local function webStart(char)
	local root = rootOf(char)
	if not root or hidden(char) then return end
	local hand = char:FindFirstChild("Right Arm")
	local hp = hand and (hand.CFrame * CFrame.new(0, -1.1, 0)).Position or root.Position
	ball(hp, COL.Web, 0.6, 3, 0.18, 0.2, 1)
	burst(hp, COL.Web, 6, { size = 0.45, speed = 10, life = 0.35 })
end
local function webEnd(char)
	onLanding(char, 3, function(g)
		if hidden(char) then return end
		ring(g, COL.Web, 1, 7, 0.35, 0.1)
		burst(g, COL.Dust, 6, { tex = "smoke", size = 1.2, speed = 5, life = 0.5, gravity = 1, emission = 0 })
		sfx("FallThud1", g, 0.25, 1.1)
	end, false)
end

-- =====================================================================================================================
-- SWIMMER: Water Dash (character attribute SwimmerDash): a blue breach ring on the launch, a splash ring on the landing
-- =====================================================================================================================
local function swimLaunch(char)
	local root = rootOf(char)
	if not root or hidden(char) or not throttle("sw_l" .. tostring(char), 0.8) then return end
	local p = root.Position
	ring(p - Vector3.new(0, 1.5, 0), COL.Swimmer, 2, 12, 0.45, 0)
	burst(p, C(160, 220, 255), 14, { size = 0.7, speed = 16, life = 0.6, gravity = 18, up = true })
	light(p, COL.Swimmer, 16, 2, 0.35)
	sfx("SplashOut", p, 0.3, 1.1)
	camPunch(char, 2)
end
local function swimLand(char)
	onLanding(char, 3, function(g)
		if hidden(char) then return end
		ring(g, COL.Swimmer, 1, 8, 0.4, 0.1)
		burst(g, C(160, 220, 255), 8, { size = 0.6, speed = 9, life = 0.5, gravity = 14 })
		sfx(SND.Bubbles, g, 0.22, 1.2, 0.6)
	end, false)
end

-- =====================================================================================================================
-- BERSERKER: Rage (character attribute BerserkerRage set): a red light flash + crack disc + rage ring at the roar
-- =====================================================================================================================
local function rageStart(char)
	local root = rootOf(char)
	if not root or hidden(char) then return end
	local f = feet(char)
	gather(f, COL.Berserker, 6, 1.4, 0.2)
	task.delay(0.2, function()
		disc(f, C(90, 10, 10), 1, 9, 0.6, 0.25)
		ring(f, COL.Berserker, 2, 18, 0.45, 0)
		light(f and f + Vector3.new(0, 3, 0), COL.Berserker, 20, 3, 0.45)
		burst(f, C(255, 90, 60), 12, { tex = "fire", size = 1.4, speed = 10, life = 0.5, gravity = -4, up = true })
		camShake(char, 0.3, 0.3)
	end)
end

-- =====================================================================================================================
-- SMALL FINISHING TOUCHES on the blessings that already have a full show (Hot Potato, Infinity, Judas, Phoenix, Flash)
-- =====================================================================================================================
local function boomRing(pos, color, r, lightRange)
	pos = v3(pos)
	if not pos then return end
	local g = ground(nil, pos + Vector3.new(0, 3, 0), 10) or pos
	ring(g, color, 2, r, 0.45, 0)
	light(pos + Vector3.new(0, 2, 0), color, lightRange or 20, 3, 0.4)
end


-- v963 (batch B): Hot Potato - the bomb landing on someone (HPBombUntil appears on the new holder): an orange flash + sparks + fuse hiss
local function bombCaught(char)
	local root = rootOf(char)
	if not root or hidden(char) or not throttle("hp" .. tostring(char), 0.5) then return end
	local p = root.Position + Vector3.new(0, 1.5, 0)
	ball(p, COL.HotPotato, 1, 5, 0.22, 0.3, 1)
	ring(feet(char), COL.HotPotato, 1, 6, 0.35, 0.1)
	burst(p, C(255, 190, 90), 10, { tex = "fire", size = 0.9, speed = 10, life = 0.45, gravity = -2 })
	sfx(SND.Fire, p, 0.3, 1.3, 0.6)
	-- Nov 10 (task 97204762): the last 2.5 s of the fuse, a red warning pulse at the holder's feet every half second
	task.spawn(function()
		local pulses = 0
		while pulses < 6 do
			task.wait(0.25)
			local untilT = char.Parent and char:GetAttribute("HPBombUntil")
			if type(untilT) ~= "number" or not rootOf(char) then return end
			if char:GetAttribute("HPBombLeft") == nil then
				local left = untilT - Workspace:GetServerTimeNow()
				if left <= 2.5 and left > 0 and throttle("hpw" .. tostring(char), 0.45) then
					pulses += 1
					if not hidden(char) then
						ring(feet(char), C(255, 70, 50), 1.5, 7, 0.4, 0.05)
						light(rootOf(char).Position, C(255, 90, 40), 12, 1.6, 0.3)
					end
				end
			end
		end
	end)
end
-- Nov 10: the bomb leaving someone's hands (thrown or passed on): a small orange toss puff
local function bombTossed(char)
	local root = rootOf(char)
	if not root or hidden(char) or not throttle("hpt" .. tostring(char), 0.4) then return end
	local p = root.Position + Vector3.new(0, 1.5, 0)
	ring(p - Vector3.new(0, 1, 0), COL.HotPotato, 0.8, 4.5, 0.3, 0.2)
	burst(p, C(255, 170, 80), 6, { tex = "fire", size = 0.6, speed = 8, life = 0.35, gravity = -1 })
end
-- =====================================================================================================================
-- wiring: character attributes (players + bots), player attributes, the blessing servers' FX remotes
-- =====================================================================================================================
local function safe(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then warn("[SOPBlessingFXPlus] " .. tostring(err)) end
end

local CHAR_ATTRS = {
	BellyFlop = function(char, v, old) if v == true and old ~= true then tankWindup(char) end end,
	BellyFlopAir = function(char, v, old) if v == true and old ~= true then tankTakeoff(char) end end,
	PhantomInvisible = function(char, v, old)
		if v == true and old ~= true then phantomOn(char)
		elseif v ~= true and old == true then phantomOff(char) end
	end,
	WebSwing = function(char, v, old)
		if v ~= nil and old == nil then webStart(char)
		elseif v == nil and old ~= nil then webEnd(char) end
	end,
	SwimmerDash = function(char, v, old)
		if v == "launch" and old ~= "launch" then swimLaunch(char)
		elseif v == nil and old == "launch" then swimLand(char) end
	end,
	BerserkerRage = function(char, v, old) if type(v) == "number" and type(old) ~= "number" then rageStart(char) end end,
	HPBombUntil = function(char, v, old)
		if type(v) == "number" and type(old) ~= "number" then bombCaught(char)
		elseif v == nil and type(old) == "number" then bombTossed(char) end
	end,
}

local watched = setmetatable({}, { __mode = "k" })
local function watchChar(char)
	if not char or watched[char] then return end
	watched[char] = true
	local conns = {}
	local last = {}
	for name, fn in pairs(CHAR_ATTRS) do
		last[name] = char:GetAttribute(name)
		table.insert(conns, char:GetAttributeChangedSignal(name):Connect(function()
			local v = char:GetAttribute(name)
			local old = last[name]
			last[name] = v
			safe(fn, char, v, old)
		end))
	end
	local function drop()
		for _, c in ipairs(conns) do c:Disconnect() end
		table.clear(conns)
		watched[char] = nil
		phantomLocalOff(char)
		if slothShell[char] then pcall(function() slothShell[char]:Destroy() end) slothShell[char] = nil end
		seraphTrail[char] = nil
	end
	table.insert(conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil then drop() end end))
end

local function watchPlayer(plr)
	if plr.Character then watchChar(plr.Character) end
	plr.CharacterAdded:Connect(watchChar)
	local lastAir = plr:GetAttribute("AirWalking")
	plr:GetAttributeChangedSignal("AirWalking"):Connect(function()
		local v = plr:GetAttribute("AirWalking")
		local old = lastAir
		lastAir = v
		local char = plr.Character
		if not char then return end
		if v == true and old ~= true then safe(keysOn, char)
		elseif v ~= true and old == true and airborne(char) then safe(keysDrop, char) end
	end)
	local lastSloth = plr:GetAttribute("SlothImmune")
	plr:GetAttributeChangedSignal("SlothImmune"):Connect(function()
		local v = plr:GetAttribute("SlothImmune")
		local old = lastSloth
		lastSloth = v
		local char = plr.Character
		if not char then return end
		if v == true and old ~= true then safe(slothSleep, char)
		elseif v ~= true and old == true then safe(slothWake, char) end
	end)
	local lastCh = plr:GetAttribute("SkeletonCharges")
	plr:GetAttributeChangedSignal("SkeletonCharges"):Connect(function()
		local v = plr:GetAttribute("SkeletonCharges")
		local old = lastCh
		lastCh = v
		if type(v) == "number" and type(old) == "number" and v == old - 1 and plr.Character then safe(necroCast, plr.Character) end
	end)
end
for _, plr in ipairs(Players:GetPlayers()) do safe(watchPlayer, plr) end
Players.PlayerAdded:Connect(function(plr) safe(watchPlayer, plr) end)

-- bots wear blessings too (their models live in Workspace.Bots)
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 60)
	if not bots then return end
	for _, m in ipairs(bots:GetChildren()) do if m:IsA("Model") then watchChar(m) end end
	bots.ChildAdded:Connect(function(m) if m:IsA("Model") then watchChar(m) end end)
end)

-- skeletons (Necromancer) are parented straight to Workspace with the name "Skeleton"
Workspace.ChildAdded:Connect(function(c)
	if c.Name == "Skeleton" and c:IsA("Model") then skeletonRise(c) end
end)

local function listen(name, fn)
	task.spawn(function()
		local r = RS:WaitForChild(name, 60)
		if not (r and r:IsA("RemoteEvent")) then return end
		r.OnClientEvent:Connect(function(...) safe(fn, ...) end)
	end)
end

listen("SOPBlessingFXCast", function(who, kitName, kind, pos, dur)
	local char = asChar(who)
	if kind == "glide" and char then seraphGlide(char, dur) end
end)
listen("BellyFlopImpact", function(pos, radius, who) tankImpact(pos, radius, who) end)
listen("KangarooEvent", function(what, who, a)
	local char = asChar(who)
	if not char then return end
	if what == "crouch" then rooCrouch(char, a)
	elseif what == "zip" then rooZip(char, a)
	elseif what == "land" then rooLand(char, a) end
end)
listen("BuildermanEvent", function(what, who, s, f)
	local char = asChar(who)
	if what == "build" and char then buildCast(char, s, f) end
end)
listen("HotPotatoFX", function(what, pos)
	if what == "boom" then boomRing(pos, COL.HotPotato, 22, 26) end
end)
listen("InfinitySingularityFX", function(what, who, a, b, c2)
	if what == "fire" then
		-- (what, player, id, origin, dir, ...): a purple muzzle flash where the orb leaves his hands
		local o = v3(b)
		if o then ball(o, COL.Infinity, 1.5, 6, 0.2, 0.25, 1) light(o, COL.Infinity, 14, 2.5, 0.25) end
		return
	end
	if what ~= "impact" then return end
	local pos, charge = a, c2
	local c = math.clamp(tonumber(charge) or 0.5, 0, 1)
	boomRing(pos, COL.Infinity, 10 + 10 * c, 22)
end)
listen("JudasEvent", function(what, who, pos)
	local char = asChar(who)
	if what == "arrive" then
		local p = v3(pos)
		if not p or (char and hidden(char)) then return end
		local g = ground(char, p + Vector3.new(0, 2, 0), 10) or p
		ring(g, COL.Judas, 1, 9, 0.35, 0)
		burst(p, C(255, 220, 120), 10, { size = 0.6, speed = 10, life = 0.45 })
		light(p, COL.Judas, 14, 2.5, 0.3)
	elseif what == "stab" then
		local p = v3(pos)
		if not p then return end
		ball(p, C(255, 225, 140), 1, 4.5, 0.18, 0.3, 1)
		burst(p, COL.Judas, 8, { size = 0.5, speed = 12, life = 0.35 })
	end
end)
listen("PhoenixEvent", function(what, a, b)
	if what == "blast" then
		boomRing(a, COL.Phoenix, math.clamp((tonumber(b) or 10) * 2, 10, 30), 26)
	elseif what == "rebirth" then
		local p = v3(b)
		if p then
			column(p, C(255, 200, 90), 3, 16, 0.5, false)
			ring(p, C(255, 210, 120), 1.5, 12, 0.45, 0)
			light(p + Vector3.new(0, 3, 0), COL.Phoenix, 22, 3, 0.5)
		end
	elseif what == "cast" then
		local char = asChar(a)
		local r = rootOf(char)
		if r and not hidden(char) then
			ball(r.Position, COL.Phoenix, 7, 1.2, 0.25, 0.75, 0.2, Enum.Material.ForceField)
			camPull(char, 2)
		end
	end
end)
listen("FlashEvent", function(what, who, from, endPos)
	if what == "stormland" then
		local p = v3(endPos)
		if p then
			local g = ground(asChar(who), p + Vector3.new(0, 2, 0), 10) or p
			ring(g, COL.Flash, 1, 10, 0.3, 0)
		end
	end
end)

print("[SOPBlessingFXPlus] ready")
