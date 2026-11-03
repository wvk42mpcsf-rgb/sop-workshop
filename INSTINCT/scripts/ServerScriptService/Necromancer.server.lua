-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ServerScriptService.Necromancer (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- Necromancer — raises skeletons.
-- * Passive: every time a player dies in a round, you GAIN a charge (capped).
-- * Active (Q): spend 1 charge to raise a small skeleton that carries one random
--   item and follows you. Skeletons never attack you.
-- Player attribute "SkeletonCharges" drives the UI indicator.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local SSS = game:GetService("ServerScriptService")
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 10)) end)
-- v45 (Tab, Oct 10 2026): skeletons FIGHT. Each one chases the nearest enemy (player or bot, not its owner, not shielded)
-- within AGGRO studs and knocks it back (modest) when it gets within HIT_RANGE, at most once per HIT_COOLDOWN s.
local AGGRO, HIT_RANGE, HIT_COOLDOWN, HIT_POWER, HIT_UP = 35, 5, 1.5, 38, 14

local KIT = "Necromancer"
local MAX_CHARGES = 8
local MAX_SKELETONS = 10
local START_CHARGES = 2

local skellies = {}      -- [player] = { models = {model,...} }

-- pick a dummy template + item list
local templates = ServerStorage:FindFirstChild("DummyTemplates")
local templateList = {}
if templates then
	for _, c in ipairs(templates:GetChildren()) do
		if c:IsA("Model") then table.insert(templateList, c) end
	end
end

local itemsFolder = ServerStorage:FindFirstChild("Items")
local itemList = {}
if itemsFolder then
	for _, c in ipairs(itemsFolder:GetChildren()) do
		if c:IsA("Tool") then table.insert(itemList, c) end
	end
end

local function bones(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Color = Color3.fromRGB(238, 238, 230)
			d.Material = Enum.Material.SmoothPlastic
			pcall(function() d.Anchored = false end)
		end
	end
end

-- ===== SOP nextpass (Tab, Oct 23 2026, task ee7ad545; the owner 11:06 AM: "give abilities to blessings who don't got any yet and
-- visuals to them too"): RAISE DEAD, rebuilt. The old skeletons walked, so they could never cross the sea between pillars (~88 studs)
-- and never reached anyone. Now:
--   * Summon: a green summoning circle opens at his feet, soul fire bursts out and the skeleton CLAWS UP OUT OF THE GROUND (0.55 s)
--     with glowing green eyes and a soul-fire aura; he plays a raise-the-dead animation.
--   * Fight: each skeleton hunts the nearest enemy (player or bot; never its owner, another skeleton or a shielded one). On the same
--     pillar it runs at them (speed 16) and swipes (knock 38 + 14 up, every 1.5 s, credit to the Necromancer). Up to LEAP_RANGE away
--     on ANOTHER pillar it does a BONE LEAP: crouches, flies in an arc over the gap (a green trail) and crashes down beside them in a
--     burst of bone dust that knocks them (48 + 18 up). The arc is checked against the arena so it never clips a pillar; no clear
--     arc = it waits. One leap per skeleton every 4 s.
--   * A skeleton that falls into the sea or reaches the end of its 60 s life crumbles into bones and green smoke.
-- Charges, the cap of 10, round resets and every other rule are unchanged. ROLLBACK: ServerStorage.SOPnecro_Removed.Necromancer_pre.
local TweenService = game:GetService("TweenService")
local SKEL = { SPEED = 16, LEAP_RANGE = 115, LEAP_CD = 4, LEAP_POWER = 48, LEAP_UP = 18, LEAP_R = 7, RISE_T = 0.55, LIFE = 60, TICK = 0.25 }
local SOUL = Color3.fromRGB(80, 255, 140)
local SOUL_DK = Color3.fromRGB(20, 120, 60)
local BONE = Color3.fromRGB(238, 238, 230)
local NSND = { rise = "rbxassetid://9116412767", crack = "rbxassetid://9113524237", leap = "rbxassetid://9113840530", land = "rbxassetid://9113480917", swipe = "rbxassetid://9120742729", crumble = "rbxassetid://9118749929" }
local NTEX = { fire = "rbxasset://textures/particles/fire_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local NECRO_CAST = "rbxassetid://94432238020742" -- v513 (Oct 27): the new Necromancer avatar's summon-raise signature (was the raise-the-dead anim 88087328686354)
local nfx = workspace:FindFirstChild("NecromancerFX")
if not nfx then nfx = Instance.new("Folder") nfx.Name = "NecromancerFX" nfx.Parent = workspace end
local function nsound(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 100 s.RollOffMinDistance = 8
	s.Parent = parent s:Play() Debris:AddItem(s, 4)
end
local function npart(name, size, cf, color, transp, shape, material)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Transparency = transp or 0 p.Material = material or Enum.Material.Neon
	if shape then p.Shape = shape end
	p.Parent = nfx
	return p
end
local function nburst(pos, n, tex, color, size, speed, life, accel)
	local a = npart("NecroBurst", Vector3.new(1, 1, 1), CFrame.new(pos), SOUL, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = tex e.Color = color e.LightEmission = (tex == NTEX.smoke) and 0.2 or 1 e.Size = NumberSequence.new(size, 0)
	e.Transparency = NumberSequence.new(0.1, 1) e.Lifetime = NumberRange.new(life * 0.6, life) e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 3 e.Acceleration = accel or Vector3.new(0, 6, 0)
	e.RotSpeed = NumberRange.new(-90, 90) e.Rotation = NumberRange.new(0, 360) e.Parent = a
	e:Emit(n)
	Debris:AddItem(a, life + 0.2)
end
local function nring(pos, d0, d1, t, color, transp)
	local p = npart("NecroRing", Vector3.new(0.3, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, transp or 0.15, Enum.PartType.Cylinder)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
-- the summoning circle: a dark disc with a glowing rim and a slowly turning inner ring, fading after the rise
local function circle(pos)
	local disc = npart("NecroCircle", Vector3.new(0.1, 7, 7), CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(15, 30, 20), 0.25, Enum.PartType.Cylinder, Enum.Material.SmoothPlastic)
	local rim = npart("NecroRim", Vector3.new(0.12, 7.4, 7.4), CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), SOUL, 0.2, Enum.PartType.Cylinder)
	local inner = npart("NecroInner", Vector3.new(0.14, 4.2, 4.2), CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)), SOUL_DK, 0.3, Enum.PartType.Cylinder)
	for _, p in ipairs({ disc, rim, inner }) do
		p.Size = Vector3.new(p.Size.X, 0.5, 0.5)
		TweenService:Create(p, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(p.Size.X, (p == disc and 7) or (p == rim and 7.4) or 4.2, (p == disc and 7) or (p == rim and 7.4) or 4.2) }):Play()
		task.delay(0.9, function() if p.Parent then TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play() end end)
		Debris:AddItem(p, 1.6)
	end
	TweenService:Create(inner, TweenInfo.new(1.5, Enum.EasingStyle.Linear), { CFrame = inner.CFrame * CFrame.Angles(math.rad(270), 0, 0) }):Play()
	local L = Instance.new("PointLight") L.Color = SOUL L.Range = 14 L.Brightness = 3 L.Parent = rim
end
local function skelLook(sk)
	local head = sk:FindFirstChild("Head")
	if head then
		for _, sx in ipairs({ -1, 1 }) do
			local eye = Instance.new("Part") eye.Name = "SoulEye" eye.Shape = Enum.PartType.Ball eye.Material = Enum.Material.Neon eye.Color = SOUL
			eye.Size = Vector3.new(0.22, 0.22, 0.22) eye.CanCollide = false eye.CanTouch = false eye.CanQuery = false eye.Massless = true
			eye.CFrame = head.CFrame * CFrame.new(sx * head.Size.X * 0.2, head.Size.Y * 0.08, -head.Size.Z * 0.48)
			local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = eye w.Parent = eye
			eye.Parent = sk
		end
		local face = head:FindFirstChildOfClass("Decal") if face then face.Transparency = 1 end
	end
	local torso = sk:FindFirstChild("Torso") or sk:FindFirstChild("UpperTorso") or sk:FindFirstChild("HumanoidRootPart")
	if torso then
		local e = Instance.new("ParticleEmitter") e.Name = "SoulFire" e.Texture = NTEX.fire
		e.Color = ColorSequence.new(SOUL, SOUL_DK) e.LightEmission = 1 e.Size = NumberSequence.new(1.0, 0) e.Transparency = NumberSequence.new(0.35, 1)
		e.Lifetime = NumberRange.new(0.3, 0.6) e.Rate = 22 e.Speed = NumberRange.new(0.5, 2) e.Acceleration = Vector3.new(0, 5, 0) e.Parent = torso
		local L = Instance.new("PointLight") L.Color = SOUL L.Range = 8 L.Brightness = 1.5 L.Parent = torso
		local hl = Instance.new("Highlight") hl.Name = "SoulOutline" hl.FillColor = SOUL hl.FillTransparency = 0.85 hl.OutlineColor = SOUL hl.OutlineTransparency = 0.1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded hl.Parent = sk
		local a0 = Instance.new("Attachment") a0.Name = "BoneTrailA" a0.Position = Vector3.new(0, 1.0, 0) a0.Parent = torso
		local a1 = Instance.new("Attachment") a1.Name = "BoneTrailB" a1.Position = Vector3.new(0, -1.0, 0) a1.Parent = torso
		local tr = Instance.new("Trail") tr.Name = "BoneTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.5 tr.LightEmission = 0.8
		tr.Color = ColorSequence.new(SOUL, SOUL_DK) tr.Transparency = NumberSequence.new(0.3, 1) tr.Enabled = false tr.Parent = torso
	end
end
local function crumble(sk)
	local r = sk:FindFirstChild("HumanoidRootPart")
	local pos = r and r.Position or sk:GetPivot().Position
	if pos.Y > -10 then
		nburst(pos, 16, NTEX.smoke, ColorSequence.new(SOUL_DK, Color3.fromRGB(60, 60, 55)), 2.5, 6, 0.9)
		for i = 1, 8 do
			local bone = npart("NecroBone", Vector3.new(0.25, 0.25, 0.9), CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), BONE, 0, nil, Enum.Material.SmoothPlastic)
			local to = pos + Vector3.new(math.random(-30, 30) / 10, -1.5, math.random(-30, 30) / 10)
			TweenService:Create(bone, TweenInfo.new(0.4, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = CFrame.new(to) * CFrame.Angles(0, math.random() * 6, math.rad(90)) }):Play()
			task.delay(0.8, function() if bone.Parent then TweenService:Create(bone, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end)
			Debris:AddItem(bone, 1.4)
		end
		if r then nsound(nfx, NSND.crumble, 0.5, 1.6) end
	end
	sk:Destroy()
end
local function skelParams(sk, owner)
	local ex = { nfx, sk }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX" }) do local f = workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	for _, m in ipairs(workspace:GetChildren()) do if m.Name == "Skeleton" then table.insert(ex, m) end end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	return rp
end
-- the ground (part + point) under a position
local function groundAt(pos, rp, depth)
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -(depth or 12), 0), rp)
	return hit
end
local function arenaModelOf(inst)
	local arena = workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena) and inst or nil
end
-- a clear arc from a to b (sampled; every segment raycast against the arena)
local function arcPoint(a, b, h, u) return a:Lerp(b, u) + Vector3.new(0, 4 * h * u * (1 - u), 0) end
local function clearArc(a, b, rp)
	local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
	for _, extra in ipairs({ 0, 10, 22 }) do
		local h = math.max(b.Y - a.Y, 0) + 14 + d * 0.1 + extra
		local ok = true
		local prev = a
		for i = 1, 20 do
			local u = i / 20
			local p = arcPoint(a, b, h, u)
			if u < 0.92 then
				local hit = workspace:Raycast(prev, p - prev, rp)
				if hit then ok = false break end
			end
			prev = p
		end
		if ok then return h end
	end
	return nil
end
local function knock(owner, model, root, from, power, up)
	if CombatUtil and CombatUtil.isProtected(model) then return false end
	local ih = rawget(_G, "SOPItemHandler")
	local dir = Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z)
	if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, up / power, owner.Character)
		if ok then return res end
	end
	if KnockTag then KnockTag:tag(model, owner) end
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = (dir.Unit * power + Vector3.new(0, up, 0)) * ((CombatUtil and CombatUtil.knockbackScale) and CombatUtil.knockbackScale(model) or 1)
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.3)
	return true
end
-- BONE LEAP: anchored flight along the arc, then the crash
local function boneLeap(owner, sk, sHrp, hum, enemy)
	local rp = skelParams(sk, owner)
	local eroot = enemy.root
	local g = groundAt(eroot.Position, rp, 14)
	if not g or g.Position.Y < 2 then return false end
	local away = Vector3.new(sHrp.Position.X - eroot.Position.X, 0, sHrp.Position.Z - eroot.Position.Z)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.new(1, 0, 0)
	local landXZ = eroot.Position + away * 3
	local lg = groundAt(Vector3.new(landXZ.X, g.Position.Y + 2, landXZ.Z), rp, 8)
	if not lg or arenaModelOf(lg.Instance) ~= arenaModelOf(g.Instance) then lg = g landXZ = eroot.Position end
	local hip = sHrp.Position.Y - (groundAt(sHrp.Position, rp, 10) and groundAt(sHrp.Position, rp, 10).Position.Y or sHrp.Position.Y - 2)
	hip = math.clamp(hip, 1, 4)
	local a = sHrp.Position
	local b = Vector3.new(landXZ.X, lg.Position.Y + hip, landXZ.Z)
	local h = clearArc(a, b, rp)
	if not h then return false end
	sk:SetAttribute("Leaping", true)
	local torso = sk:FindFirstChild("Torso") or sk:FindFirstChild("UpperTorso") or sHrp
	local tr = torso and torso:FindFirstChild("BoneTrail")
	-- crouch + launch
	nburst(a - Vector3.new(0, hip - 0.3, 0), 10, NTEX.smoke, ColorSequence.new(SOUL_DK), 1.6, 5, 0.5)
	nsound(sHrp, NSND.leap, 0.6, 1.3)
	sHrp.Anchored = true
	if tr then tr.Enabled = true end
	local sf = torso and torso:FindFirstChild("SoulFire")
	if sf then sf.Rate = 70 end
	local dist = (b - a).Magnitude
	local T = 0.45 + dist / 95
	local t0 = os.clock()
	local face = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	face = face.Magnitude > 0.1 and face.Unit or Vector3.new(0, 0, -1)
	while true do
		do local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then t0 += RunService.Heartbeat:Wait() continue end end -- (Tab, Oct 31 sweep) Chronos's freeze holds a leap mid-air (it used to land its crash during the freeze, and Chronos got the kill credit)
		local u = math.clamp((os.clock() - t0) / T, 0, 1)
		if not sk.Parent or not sHrp.Parent or hum.Health <= 0 then return true end
		local p = arcPoint(a, b, h, u)
		local spin = CFrame.Angles(-math.rad(360 * u), 0, 0) -- a front flip through the air
		sk:PivotTo(CFrame.lookAt(p, p + face) * spin)
		if u >= 1 then break end
		RunService.Heartbeat:Wait()
	end
	sk:PivotTo(CFrame.lookAt(b, b + face))
	sHrp.Anchored = false
	pcall(function() sHrp:SetNetworkOwner(nil) end)
	sHrp.AssemblyLinearVelocity = Vector3.new()
	if tr then tr.Enabled = false end
	if sf then sf.Rate = 22 end
	sk:SetAttribute("Leaping", nil)
	-- crash: bone dust ring + knock anyone close
	local gpos = Vector3.new(b.X, lg.Position.Y + 0.1, b.Z)
	nring(gpos, 2, SKEL.LEAP_R * 2.2, 0.4, SOUL, 0.1)
	nburst(gpos + Vector3.new(0, 0.8, 0), 18, NTEX.smoke, ColorSequence.new(BONE, SOUL_DK), 2.2, 10, 0.7)
	nburst(gpos + Vector3.new(0, 0.8, 0), 14, NTEX.spark, ColorSequence.new(SOUL), 0.5, 18, 0.4, Vector3.new(0, -10, 0))
	nsound(sHrp, NSND.land, 0.9, 1.1)
	nsound(sHrp, NSND.crack, 0.7, 1.4)
	local hits = 0
	local function tryHit(m)
		if m == owner.Character or m == sk or m.Name == "Skeleton" then return end
		local r = m:FindFirstChild("HumanoidRootPart") local hh = m:FindFirstChildOfClass("Humanoid")
		if r and hh and hh.Health > 0 and (r.Position - gpos).Magnitude <= SKEL.LEAP_R + 2 then
			if knock(owner, m, r, gpos, SKEL.LEAP_POWER, SKEL.LEAP_UP) then hits += 1 end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then tryHit(p.Character) end end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do if m:IsA("Model") then tryHit(m) end end end
	sk:SetAttribute("LastHit", os.clock())
	sk:SetAttribute("LeapHits", (sk:GetAttribute("LeapHits") or 0) + hits)
	return true
end

local function raiseSkeleton(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	if #templateList == 0 then return nil end

	local template = templateList[math.random(1, #templateList)]
	local sk = template:Clone()
	sk.Name = "Skeleton"
	bones(sk)
	sk:ScaleTo(0.75) -- v439: 0.55 was a speck on the real client; a bit bigger + a green outline so you can follow it
	-- rises from the ground beside the necromancer (in front of him, on his pillar)
	local rp0 = skelParams(sk, player)
	local look = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local spot
	for _, off in ipairs({ look * 5 + Vector3.new(math.random(-2, 2), 0, math.random(-2, 2)), look * 3, -look * 3, Vector3.new(3, 0, 0), Vector3.new(-3, 0, 0), Vector3.new() }) do
		local g = groundAt(hrp.Position + off, rp0, 10)
		if g and math.abs(g.Position.Y - (hrp.Position.Y - 3)) < 3 then spot = g.Position break end
	end
	if not spot then -- (Tab, Oct 31 sweep) pressed in the air: it used to rise in mid-air and fall; over the sea it crumbled and the charge was gone.
		-- A pillar below him still counts; over the open sea the raise is refused (cooldown refunded, no charge spent).
		local g = groundAt(hrp.Position, rp0, 80)
		local gn = g and string.lower(g.Instance.Name) or ""
		if g and g.Position.Y > 1 and not string.find(gn, "water", 1, true) and gn ~= "killplane" then spot = g.Position else sk:Destroy() return nil end
	end
	local _, size = sk:GetBoundingBox()
	local standCF = CFrame.lookAt(spot + Vector3.new(0, size.Y / 2 + 0.05, 0), spot + Vector3.new(0, size.Y / 2 + 0.05, 0) + look)
	local sHrp0 = sk:FindFirstChild("HumanoidRootPart")
	if sHrp0 then sHrp0.Anchored = true end
	sk:PivotTo(standCF * CFrame.new(0, -size.Y - 0.3, 0))
	skelLook(sk)
	sk.Parent = workspace
	circle(spot)
	nburst(spot + Vector3.new(0, 0.5, 0), 22, NTEX.fire, ColorSequence.new(SOUL, SOUL_DK), 2.4, 9, 0.7)
	nsound(nfx, NSND.rise, 0.8, 0.7)
	local rv = Instance.new("CFrameValue") rv.Value = sk:GetPivot()
	rv.Changed:Connect(function(v) if sk.Parent then sk:PivotTo(v) end end)
	TweenService:Create(rv, TweenInfo.new(SKEL.RISE_T, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = standCF }):Play()
	task.delay(SKEL.RISE_T + 0.05, function()
		rv:Destroy()
		if sk.Parent then
			sk:PivotTo(standCF)
			if sHrp0 and sHrp0.Parent then sHrp0.Anchored = false pcall(function() sHrp0:SetNetworkOwner(nil) end) end
			nburst(spot + Vector3.new(0, 0.5, 0), 10, NTEX.smoke, ColorSequence.new(Color3.fromRGB(90, 80, 70)), 1.8, 5, 0.6)
		end
	end)

	-- a humanoid, made passive
	local hum = sk:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = SKEL.SPEED
		hum.DisplayName = "Skeleton"
	end

	-- give it ONE random item
	if #itemList > 0 and hum then
		local tool = itemList[math.random(1, #itemList)]:Clone()
		tool.Parent = sk
		pcall(function() hum:EquipTool(tool) end)
	end

	-- the hunt: swipe on the same pillar, BONE LEAP across the gap to an enemy on another one
	task.spawn(function()
		task.wait(SKEL.RISE_T + 0.1)
		local born = os.clock()
		local nextLeap = os.clock() + 0.6
		while sk.Parent and os.clock() - born < SKEL.LIFE do
			task.wait(SKEL.TICK)
			if not sk.Parent then break end
			do local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then continue end end -- v570 (Instinct): skeletons stand still during Chronos's freeze
			if hum and hum.Health <= 0 then break end
			-- v56: a Necromancer who is eliminated / leaves takes their skeletons with them
			if not player.Parent or player:GetAttribute("InRound") ~= true then break end
			local myChar = player.Character
			local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
			local sHrp = sk:FindFirstChild("HumanoidRootPart")
			if not sHrp then break end
			if sHrp.Position.Y < 1 then break end -- in the sea: crumble
			if sk:GetAttribute("Leaping") then continue end
			local enemy = nil
			if hum and CombatUtil then
				enemy = CombatUtil.nearest(sHrp.Position, myChar, SKEL.LEAP_RANGE, function(e)
					return e.model ~= sk and e.model.Name ~= "Skeleton" and not CombatUtil.isProtected(e.model)
				end)
			end
			if enemy then
				local rp = skelParams(sk, player)
				local myG = groundAt(sHrp.Position, rp, 8)
				local theirG = groundAt(enemy.root.Position, rp, 14)
				local samePillar = myG and theirG and arenaModelOf(myG.Instance) ~= nil and arenaModelOf(myG.Instance) == arenaModelOf(theirG.Instance)
				local flatD = Vector3.new(enemy.root.Position.X - sHrp.Position.X, 0, enemy.root.Position.Z - sHrp.Position.Z).Magnitude
				if samePillar or (flatD <= AGGRO and myG and theirG and math.abs(myG.Position.Y - theirG.Position.Y) < 4) then
					hum:MoveTo(enemy.root.Position)
					local now = os.clock()
					if (enemy.root.Position - sHrp.Position).Magnitude <= HIT_RANGE and now - (sk:GetAttribute("LastHit") or 0) >= HIT_COOLDOWN then
						sk:SetAttribute("LastHit", now)
						if knock(player, enemy.model, enemy.root, sHrp.Position, HIT_POWER, HIT_UP) then
							nburst(enemy.root.Position, 10, NTEX.spark, ColorSequence.new(SOUL), 0.6, 14, 0.35, Vector3.new())
							nsound(sHrp, NSND.swipe, 0.6, 1.3)
						end
					end
				elseif myG and theirG and os.clock() >= nextLeap then
					nextLeap = os.clock() + SKEL.LEAP_CD
					hum:MoveTo(sHrp.Position)
					local ok, err = pcall(boneLeap, player, sk, sHrp, hum, enemy)
					if not ok then warn("[Necromancer] leap: " .. tostring(err)) if sHrp.Parent then sHrp.Anchored = false end sk:SetAttribute("Leaping", nil) end
				end
			elseif myHrp and sHrp and hum then
				local d = (myHrp.Position - sHrp.Position)
				if d.Magnitude > 14 then
					hum:MoveTo(myHrp.Position + Vector3.new(math.random(-8,8), 0, math.random(-8,8)))
				end
			end
		end
		if sk and sk.Parent then crumble(sk) end
	end)

	return sk
end

local function necroRaise(player)
	if player:GetAttribute("CurrentKit") ~= KIT then return false end
	local charges = player:GetAttribute("SkeletonCharges") or 0
	if charges <= 0 then return false, "No skeletons left to raise!" end -- (Instinct, v592) say why
	local data = skellies[player]
	if not data then data = { models = {} } skellies[player] = data end
	-- v45: prune destroyed / dead skeletons so they stop counting against the cap
	for i = #data.models, 1, -1 do
		local m = data.models[i]
		local h = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then table.remove(data.models, i) end
	end
	if #data.models >= MAX_SKELETONS then return false, "Too many skeletons out!" end -- (Instinct, v592)
	local sk = raiseSkeleton(player)
	if not sk then return false, "No ground here to raise from!" end -- (Instinct, v592)
	pcall(function() -- SOP nextpass: the Necromancer's raise-the-dead animation
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local an = h and h:FindFirstChildOfClass("Animator")
		if an and NECRO_CAST ~= "rbxassetid://0" then
			local A = Instance.new("Animation") A.AnimationId = NECRO_CAST
			local t = an:LoadAnimation(A) t.Priority = Enum.AnimationPriority.Action t:Play(0.05, 1, 1.2) -- v513: 1.2x, arms up as the skeleton breaks the ground
		end
	end)
	table.insert(data.models, sk)
	player:SetAttribute("SkeletonCharges", charges - 1)
	return true
end

-- expose to KitAbilityHandler via a BindableFunction
local bf = Instance.new("BindableFunction")
bf.Name = "RaiseSkeleton"
bf.OnInvoke = function(player)
	return necroRaise(player)
end
bf.Parent = script

-- gain a charge whenever any player dies in a round
Players.PlayerAdded:Connect(function(player)
	player:SetAttribute("SkeletonCharges", START_CHARGES)
end)
for _, p in ipairs(Players:GetPlayers()) do
	p:SetAttribute("SkeletonCharges", START_CHARGES)
end

-- grant a charge to every Necromancer in the round (one death = +1 each, max MAX_CHARGES)
local function grantDeathCharge()
	for _, other in ipairs(Players:GetPlayers()) do
		if other:GetAttribute("CurrentKit") == KIT and other:GetAttribute("InRound") then
			local c = other:GetAttribute("SkeletonCharges") or 0
			other:SetAttribute("SkeletonCharges", math.min(MAX_CHARGES, c + 1))
		end
	end
end

-- v67 (the owner OK'd 3:27 PM Oct 10, "#5"): a bot going out counts exactly like a player death. RoundSystem fires this
-- once per bot when it removes the bot from the round (bots fill empty pillars and should count like players).
local botOut = Instance.new("BindableEvent")
botOut.Name = "BotEliminated"
botOut.Event:Connect(function() grantDeathCharge() end)
botOut.Parent = script

-- v91 (the owner OK'd 4:50 PM Oct 11, "fix both of them"): only the death of ANOTHER fighter who was in the running round
-- (on the arena) gives a charge. A friend resetting in the lobby, a reset outside a round, or the Necromancer's own death
-- gives nothing. Bots still count through BotEliminated above. Charge amount, cap and everything else unchanged.
-- RoundSystem may take the dead player out of the round (InRound = false) in the same frame as the death, so a player
-- who left the round within the last moment still counts as "in the round".
local roundOutAt = {} -- [player] = os.clock() when their InRound last went from true to false
local function watchInRound(player)
	local was = player:GetAttribute("InRound") == true
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		local now = player:GetAttribute("InRound") == true
		if was and not now then roundOutAt[player] = os.clock() end
		was = now
	end)
end
local function wasInRound(victim)
	if victim:GetAttribute("InRound") == true then return true end
	local t = roundOutAt[victim]
	return t ~= nil and os.clock() - t <= 1.5
end
local function grantFromDeathOf(victim)
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= victim and other:GetAttribute("CurrentKit") == KIT and other:GetAttribute("InRound") then
			local c = other:GetAttribute("SkeletonCharges") or 0
			other:SetAttribute("SkeletonCharges", math.min(MAX_CHARGES, c + 1))
		end
	end
end

-- hook deaths via Humanoid.Died on each character
local function hookChar(player, char)
	local hum = char:WaitForChild("Humanoid", 5)
	if not hum then return end
	hum.Died:Connect(function()
		local inNow = player:GetAttribute("InRound") == true
		task.wait(0.1) -- let RoundSystem's own death handling (InRound -> false) land first, whichever order they run in
		if player.Parent and (inNow or wasInRound(player)) then grantFromDeathOf(player) end
	end)
end
Players.PlayerAdded:Connect(function(p) watchInRound(p) p.CharacterAdded:Connect(function(c) hookChar(p, c) end) if p.Character then hookChar(p, p.Character) end end)
for _, p in ipairs(Players:GetPlayers()) do
	watchInRound(p)
	p.CharacterAdded:Connect(function(c) hookChar(p, c) end)
	if p.Character then hookChar(p, p.Character) end
end

-- reset charges + clear skeletons at round start
local RoundStateEvent = game.ServerScriptService:FindFirstChild("RoundStateEvent")
if RoundStateEvent then
	RoundStateEvent.Event:Connect(function(state)
		if state == "RoundStart" then
			for _, player in ipairs(Players:GetPlayers()) do
				player:SetAttribute("SkeletonCharges", START_CHARGES)
			end
		elseif state == "Intermission" then
			for _, data in pairs(skellies) do
				for _, m in ipairs(data.models) do if m and m.Parent then m:Destroy() end end
				data.models = {}
			end
		end
	end)
end
Players.PlayerRemoving:Connect(function(player) skellies[player] = nil roundOutAt[player] = nil end)

_G.SOPNecro = { raise = raiseSkeleton, boneLeap = boneLeap, clearArc = clearArc, SKEL = SKEL } -- harness / live-smoke handle
print("[Necromancer] Ready")
