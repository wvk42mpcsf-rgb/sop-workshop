-- Necromancer — raises skeletons.
-- * Passive: every time a player dies in a round, you GAIN a charge (capped).
-- * Active (Q): spend 1 charge to raise a small skeleton that carries one random
--   item and follows you. Skeletons never attack you.
-- Player attribute "SkeletonCharges" drives the UI indicator.
-- Nov 10 2026 (task 24045f21): NECRO V2 skeletons (see the NECRO V2 block), switch ReplicatedStorage.NecroV2. ROLLBACK: NecroV2.Value = false.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local SSS = game:GetService("ServerScriptService")
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 10)) end)
-- v45 (assistant, Oct 10 2026): skeletons FIGHT. Each one chases the nearest enemy (player or bot, not its owner, not shielded)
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

-- ===== SOP nextpass (assistant, Oct 23 2026, task ee7ad545; the owner 11:06 AM: "give abilities to blessings who don't got any yet and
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

-- ===== NECRO V2 (assistant, Nov 10 2026, task 24045f21; the owner 10:34 AM: "make a miniature Roblox avatar Skelton feature that actually looks
-- good and rises from the dead ... only spawns with 1 Skeleton ... gets 1 every time someone dies ... like a 15 second cooldown ...
-- smart Kinda like the AI bots ... one single wooden or sum sword ... not too crazy knockback but nun too minimal").
-- Switch: ReplicatedStorage.NecroV2 (BoolValue). true = everything below; false = the Oct 23 skeletons above, exactly as before.
--   * Look: a mini R6 avatar skeleton (scale 0.65) built in place from bone parts (round skull with dark sockets + glowing green eyes,
--     jaw, spine, 3 ribs, collarbone, pelvis, thin limb bones with knobs, little feet) on an invisible R6 rig with real R6 joints, and ONE
--     wooden sword (handle, pommel, crossguard, wooden blade) in its right hand. No uploads, no catalog items, no layered clothing.
--   * Rise: it waits under the ground while the ground cracks and glows (0.35 s), then claws up out of it (0.75 s, with a wobble); the
--     cracks, glow, dust, bone bits and sounds are drawn by every client (StarterPlayerScripts.SOPNecroV2FX, settings-aware).
--   * Brain (server, 5 ticks/s, staggered): picks a target like the bots do (nearest, a big bonus on its own pillar, a penalty when other
--     skeletons already chase that one, keeps its target unless another is clearly better), never its owner, a skeleton, a shielded /
--     sleeping / invisible fighter. Same pillar: walks to it, every walk point is checked for ground with a 2.5-stud rim margin, so it
--     never walks off by itself; stuck for 1.2 s = it hops. Another pillar within 110: BONE LEAP over the gap (every 5 s, crash 44 + 16 up,
--     radius 7). In reach (5.5): a sword swing (0.28 s wind-up, re-checked) = knock 42 + 15 up, once per 1.4 s, credit to the Necromancer.
--   * Charges: 1 at round start, +1 for every fighter knocked out (player or bot, any cause), at most 5 stored, at most 3 skeletons out,
--     15 s between raises (KitAbilities cooldown). Each skeleton lives 40 s, crumbles into bones + smoke at the end of its life, in the
--     water, at round end, or when its Necromancer is out / leaves.
local RSv2 = game:GetService("ReplicatedStorage")
local V2 = { START = 1, MAX_CHARGES = 5, MAX_ALIVE = 3, LIFE = 40, SPEED = 17, SCALE = 0.65, TICK = 0.2,
	SWING_R = 5.5, SWING_CD = 1.4, WINDUP = 0.28, SWING_POWER = 42, SWING_UP = 15,
	LEAP_RANGE = 110, LEAP_CD = 5, LEAP_POWER = 44, LEAP_UP = 16, LEAP_R = 7, EDGE = 2.5,
	CRACK_T = 0.35, RISE_T = 0.75, RETARGET = 1.0, SWITCH_BY = 12, PILE = 25, SAME_PILLAR = 30 }
local function v2on() local b = RSv2:FindFirstChild("NecroV2") return b ~= nil and b:IsA("BoolValue") and b.Value == true end
local fxRemote = RSv2:FindFirstChild("SOPNecroFX")
if not (fxRemote and fxRemote:IsA("RemoteEvent")) then fxRemote = Instance.new("RemoteEvent") fxRemote.Name = "SOPNecroFX" fxRemote.Parent = RSv2 end
local function v2fx(kind, sk, pos, extra) pcall(function() fxRemote:FireAllClients(kind, sk, pos, extra) end) end
local SOUL = Color3.fromRGB(80, 255, 140)
local SOUL_DK = Color3.fromRGB(20, 120, 60)
local BONE = Color3.fromRGB(238, 238, 230)
local NSND = { rise = "rbxassetid://9116412767", crack = "rbxassetid://9113524237", leap = "rbxassetid://9113840530", land = "rbxassetid://9113480917", swipe = "rbxassetid://9120742729", crumble = "rbxassetid://9118749929" }
local NTEX = { fire = "rbxasset://textures/particles/fire_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local NECRO_CAST = "rbxassetid://94432238020742" -- v513 (Oct 27): the new Necromancer avatar's summon-raise signature (was the raise-the-dead anim 88087328686354)
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (assistant, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then NECRO_CAST = "rbxassetid://73537901981807" end -- plays at x1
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
	-- Nov 10 2026 TUNE (TuneNov10b, the owner 4:44 PM: "the skeletons should only do 5% per hit not 10% ... the knockback is WAYYYY too
	-- damn much ... for the skeletons"): every skeleton hit (sword swing AND bone leap) adds 5% and pushes x0.8 (on top of the game-wide
	-- KnockbackScale 0.6, so a skeleton hit is x0.48 = about half of v1001's). Numbers: attributes NecroPushScale / NecroHitPct on RS.TuneNov10b.
	local tsw = RSv2:FindFirstChild("TuneNov10b")
	local tuned = tsw ~= nil and tsw:IsA("BoolValue") and tsw.Value == true
	if tuned then
		local ps = tonumber(tsw:GetAttribute("NecroPushScale")) or 0.8
		if ps ~= ps then ps = 0.8 end
		ps = math.clamp(ps, 0.1, 1.5)
		power, up = power * ps, up * ps
	end
	local kfBefore = (CombatUtil and CombatUtil.dmgPct) and CombatUtil.dmgPct(model) or nil -- KNOCKFIX Nov 10c
	if type(ih) == "table" and type(ih.push) == "function" then
		if tuned and CombatUtil then
			local hp = tonumber(tsw:GetAttribute("NecroHitPct")) or 5
			CombatUtil._nextGain = (hp == hp) and math.clamp(hp, 0, 20) or 5
		end
		local ok, res = pcall(ih.push, root, dir, power, up / power, owner.Character)
		if CombatUtil then CombatUtil._nextGain = nil end
		if ok then return res end
	end
	if KnockTag then KnockTag:tag(model, owner) end
	-- KNOCKFIX Nov 10c (assistant, the owner 10:18 PM Nov 10 'fix 2 1 and 3'; switch ReplicatedStorage.KnockFixNov10c, false = v1012 exactly)
	-- backup push: now x(1 + %/100) x KnockbackScale and adds the skeleton's % (5 with TuneNov10b) like the normal path
	local kfM = 1
	if CombatUtil and CombatUtil.kfFallbackMult and CombatUtil.kfOn and CombatUtil.kfOn() then
		if tuned then local hp = tonumber(tsw:GetAttribute("NecroHitPct")) or 5 CombatUtil._nextGain = (hp == hp) and math.clamp(hp, 0, 20) or 5 end
		kfM = CombatUtil.kfFallbackMult(model, power, kfBefore)
		CombatUtil._nextGain = nil
	end
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = (dir.Unit * power + Vector3.new(0, up, 0)) * ((CombatUtil and CombatUtil.knockbackScale) and CombatUtil.knockbackScale(model) or 1) * kfM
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
	local isV2 = sk:GetAttribute("NecroV2") == true
	local LP = isV2 and V2 or SKEL
	local torso = sk:FindFirstChild("Torso") or sk:FindFirstChild("UpperTorso") or sHrp
	local tr = torso and torso:FindFirstChild("BoneTrail")
	-- crouch + launch
	if isV2 then v2fx("leap", sk, a - Vector3.new(0, hip - 0.3, 0)) else
	nburst(a - Vector3.new(0, hip - 0.3, 0), 10, NTEX.smoke, ColorSequence.new(SOUL_DK), 1.6, 5, 0.5)
	nsound(sHrp, NSND.leap, 0.6, 1.3)
	end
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
		do local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then t0 += RunService.Heartbeat:Wait() continue end end -- (assistant, Oct 31 sweep) Chronos's freeze holds a leap mid-air (it used to land its crash during the freeze, and Chronos got the kill credit)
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
	if isV2 then v2fx("land", sk, gpos, LP.LEAP_R) else
	nring(gpos, 2, SKEL.LEAP_R * 2.2, 0.4, SOUL, 0.1)
	nburst(gpos + Vector3.new(0, 0.8, 0), 18, NTEX.smoke, ColorSequence.new(BONE, SOUL_DK), 2.2, 10, 0.7)
	nburst(gpos + Vector3.new(0, 0.8, 0), 14, NTEX.spark, ColorSequence.new(SOUL), 0.5, 18, 0.4, Vector3.new(0, -10, 0))
	nsound(sHrp, NSND.land, 0.9, 1.1)
	nsound(sHrp, NSND.crack, 0.7, 1.4)
	end
	local hits = 0
	local function tryHit(m)
		if m == owner.Character or m == sk or m.Name == "Skeleton" then return end
		local r = m:FindFirstChild("HumanoidRootPart") local hh = m:FindFirstChildOfClass("Humanoid")
		if r and hh and hh.Health > 0 and (r.Position - gpos).Magnitude <= LP.LEAP_R + 2 and not (isV2 and m:GetAttribute("PhantomInvisible") == true) then
			if knock(owner, m, r, gpos, LP.LEAP_POWER, LP.LEAP_UP) then hits += 1 end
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
	if not spot then -- (assistant, Oct 31 sweep) pressed in the air: it used to rise in mid-air and fall; over the sea it crumbled and the charge was gone.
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
			do local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then continue end end -- v570 (Gritz): skeletons stand still during Chronos's freeze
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

local V2ANIM = { idle = "rbxassetid://180435571", walk = "rbxassetid://180426354", jump = "rbxassetid://125750702", fall = "rbxassetid://180436148",
	hold = "rbxassetid://182393478", slash1 = "rbxassetid://133036783858316", slash2 = "rbxassetid://93294264712633" } -- Roblox's own R6 idle/walk/jump/fall/tool-hold + the game's R6 sword slashes
local BONE2 = Color3.fromRGB(240, 234, 216)
local BONE_SH = Color3.fromRGB(214, 206, 186)
local WOOD_L, WOOD_D, WOOD_M = Color3.fromRGB(198, 150, 96), Color3.fromRGB(112, 72, 42), Color3.fromRGB(140, 92, 54)
local function c6(x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22) return CFrame.new(x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22) end
local function bonePart(rig, host, name, size, rel, color, shape, material, neon)
	local p = Instance.new("Part") p.Name = name p.Size = size p.Color = color p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false p.Massless = true p.Anchored = false
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	if neon then p.Material = Enum.Material.Neon end
	p.CFrame = host.CFrame * rel
	local w = Instance.new("Weld") w.Name = "BoneWeld" w.Part0 = host w.Part1 = p w.C0 = rel w.Parent = p
	p.Parent = rig
	return p
end
local VERT = CFrame.Angles(0, 0, math.rad(90)) -- a cylinder's axis (X) turned upright
local v2template = nil
local function buildV2Template()
	if v2template then return v2template end
	local m = Instance.new("Model") m.Name = "Skeleton"
	local function body(name, size, cf, collide)
		local p = Instance.new("Part") p.Name = name p.Size = size p.CFrame = cf p.Transparency = 1 p.CanCollide = collide == true
		p.CanTouch = false p.CastShadow = false p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth p.Parent = m
		return p
	end
	local base = CFrame.new(0, 3, 0)
	local hrp = body("HumanoidRootPart", Vector3.new(2, 2, 1), base, false)
	local torso = body("Torso", Vector3.new(2, 2, 1), base, true)
	local head = body("Head", Vector3.new(2, 1, 1), base * CFrame.new(0, 1.5, 0), true)
	local ra = body("Right Arm", Vector3.new(1, 2, 1), base * CFrame.new(1.5, 0, 0), false)
	local la = body("Left Arm", Vector3.new(1, 2, 1), base * CFrame.new(-1.5, 0, 0), false)
	local rl = body("Right Leg", Vector3.new(1, 2, 1), base * CFrame.new(0.5, -2, 0), false)
	local ll = body("Left Leg", Vector3.new(1, 2, 1), base * CFrame.new(-0.5, -2, 0), false)
	m.PrimaryPart = hrp
	local function joint(name, p0, p1, C0, C1)
		local j = Instance.new("Motor6D") j.Name = name j.Part0 = p0 j.Part1 = p1 j.C0 = C0 j.C1 = C1 j.MaxVelocity = 0.1 j.Parent = p0
	end
	-- the standard R6 joints, so every R6 animation bends at the shoulders / hips / neck
	joint("RootJoint", hrp, torso, c6(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), c6(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	joint("Neck", torso, head, c6(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), c6(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	joint("Right Shoulder", torso, ra, c6(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), c6(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	joint("Left Shoulder", torso, la, c6(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), c6(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))
	joint("Right Hip", torso, rl, c6(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), c6(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	joint("Left Hip", torso, ll, c6(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), c6(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))
	local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
	-- skull: a round cranium, a jaw, dark eye sockets with glowing green eyes, a little nose
	bonePart(m, head, "Skull", Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 0.12, 0), BONE2, BALL)
	bonePart(m, head, "Jaw", Vector3.new(0.86, 0.32, 0.7), CFrame.new(0, -0.42, -0.1), BONE_SH)
	for _, sx in ipairs({ -1, 1 }) do
		bonePart(m, head, "Socket", Vector3.new(0.4, 0.4, 0.4), CFrame.new(sx * 0.26, 0.14, -0.5), Color3.fromRGB(28, 26, 34), BALL)
		bonePart(m, head, "SoulEye", Vector3.new(0.2, 0.2, 0.2), CFrame.new(sx * 0.26, 0.14, -0.64), SOUL, BALL, nil, true)
	end
	bonePart(m, head, "Nose", Vector3.new(0.14, 0.14, 0.1), CFrame.new(0, -0.1, -0.62), Color3.fromRGB(40, 36, 44))
	-- chest: spine, 3 ribs, collarbone, pelvis
	bonePart(m, torso, "Spine", Vector3.new(2.0, 0.34, 0.34), CFrame.new(0, 0, 0.18) * VERT, BONE_SH, CYL)
	for i, r in ipairs({ { 0.55, 1.75 }, { 0.12, 1.6 }, { -0.3, 1.35 } }) do
		bonePart(m, torso, "Rib" .. i, Vector3.new(r[2], 0.22, 0.22), CFrame.new(0, r[1], -0.12), BONE2, CYL)
	end
	bonePart(m, torso, "Collar", Vector3.new(2.1, 0.24, 0.24), CFrame.new(0, 0.88, 0), BONE2, CYL)
	bonePart(m, torso, "Pelvis", Vector3.new(1.5, 0.36, 0.62), CFrame.new(0, -0.82, 0), BONE2)
	-- arms + legs: thin bones with round knobs, little feet
	for _, a in ipairs({ ra, la }) do
		bonePart(m, a, "ArmBone", Vector3.new(1.75, 0.3, 0.3), VERT, BONE2, CYL)
		bonePart(m, a, "ShoulderKnob", Vector3.new(0.46, 0.46, 0.46), CFrame.new(0, 0.82, 0), BONE2, BALL)
		bonePart(m, a, "Hand", Vector3.new(0.44, 0.44, 0.44), CFrame.new(0, -0.9, 0), BONE_SH, BALL)
	end
	for _, l in ipairs({ rl, ll }) do
		bonePart(m, l, "LegBone", Vector3.new(1.7, 0.32, 0.32), CFrame.new(0, 0.05, 0) * VERT, BONE2, CYL)
		bonePart(m, l, "Foot", Vector3.new(0.52, 0.28, 0.82), CFrame.new(0, -0.88, -0.14), BONE_SH)
	end
	-- ONE wooden sword in the right hand (the tool grip spot: the blade points forward, up when the arm is raised)
	local hand = CFrame.new(0, -1, 0)
	bonePart(m, ra, "SwordHandle", Vector3.new(0.22, 0.22, 0.8), hand * CFrame.new(0, 0, 0.05), WOOD_D, nil, Enum.Material.Wood)
	bonePart(m, ra, "SwordPommel", Vector3.new(0.32, 0.32, 0.32), hand * CFrame.new(0, 0, 0.5), WOOD_M, BALL, Enum.Material.Wood)
	bonePart(m, ra, "SwordGuard", Vector3.new(0.95, 0.22, 0.24), hand * CFrame.new(0, 0, -0.42), WOOD_M, nil, Enum.Material.Wood)
	local blade = bonePart(m, ra, "SwordBlade", Vector3.new(0.14, 0.46, 2.2), hand * CFrame.new(0, 0, -1.62), WOOD_L, nil, Enum.Material.Wood)
	bonePart(m, ra, "SwordTip", Vector3.new(0.14, 0.33, 0.33), hand * CFrame.new(0, 0, -2.72) * CFrame.Angles(math.rad(45), 0, 0), WOOD_L, nil, Enum.Material.Wood)
	local ta = Instance.new("Attachment") ta.Name = "BladeA" ta.Position = Vector3.new(0, 0, 0.9) ta.Parent = blade
	local tb = Instance.new("Attachment") tb.Name = "BladeB" tb.Position = Vector3.new(0, 0, -1.25) tb.Parent = blade
	local hum = Instance.new("Humanoid") hum.RigType = Enum.HumanoidRigType.R6 hum.DisplayName = "Skeleton"
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false hum.WalkSpeed = V2.SPEED hum.UseJumpPower = true hum.JumpPower = 50 hum.Parent = m
	Instance.new("Animator").Parent = hum
	pcall(function() m:ScaleTo(V2.SCALE) end)
	v2template = m
	return m
end
local v2targets = {} -- [skeleton] = target model (to spread skeletons over several fighters)
local function pileOn(model, except)
	local n = 0
	for s, t in pairs(v2targets) do if t == model and s ~= except and s.Parent then n += 1 end end
	return n
end
local function v2valid(e)
	if not e or not e.model or not e.model.Parent or not e.root or not e.root.Parent then return false end
	if e.model.Name == "Skeleton" then return false end
	if e.hum and e.hum.Health <= 0 then return false end
	if e.model:GetAttribute("PhantomInvisible") == true then return false end
	if CombatUtil and CombatUtil.isProtected(e.model) then return false end
	if e.player and e.player:GetAttribute("RoundFrozen") then return false end
	return true
end
-- walk point toward `to`, pulled back until there is ground under it AND EDGE studs past it (never walks itself off the rim)
local function safeWalkPoint(from, to, rp)
	local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	if d.Magnitude < 0.5 then return from end
	local dir = d.Unit
	for _, f in ipairs({ 1, 0.75, 0.5, 0.25 }) do
		local p = from + d * f
		local g1 = groundAt(Vector3.new(p.X, from.Y, p.Z), rp, 9)
		local q = p + dir * V2.EDGE
		local g2 = groundAt(Vector3.new(q.X, from.Y, q.Z), rp, 9)
		if g1 and g2 and math.abs(g1.Position.Y - g2.Position.Y) < 2 and g1.Position.Y > 2 then return Vector3.new(p.X, from.Y, p.Z) end
	end
	return nil
end
local function v2crumble(sk)
	if not sk or not sk.Parent then return end
	v2targets[sk] = nil
	local r = sk:FindFirstChild("HumanoidRootPart")
	local pos = r and r.Position or sk:GetPivot().Position
	v2fx("crumble", nil, pos, pos.Y > -10)
	sk:Destroy()
end
local function v2anims(hum)
	local an = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local T = {}
	for k, id in pairs(V2ANIM) do
		local ok, tr = pcall(function() local a = Instance.new("Animation") a.AnimationId = id return an:LoadAnimation(a) end)
		if ok and tr then
			tr.Priority = (k == "idle") and Enum.AnimationPriority.Idle or (k == "hold") and Enum.AnimationPriority.Action
				or (k == "slash1" or k == "slash2") and Enum.AnimationPriority.Action2 or Enum.AnimationPriority.Movement
			tr.Looped = (k == "idle" or k == "walk" or k == "hold" or k == "fall")
			T[k] = tr
		end
	end
	return T
end
local function v2base(T, st, name)
	if st.anim == name then return end
	st.anim = name
	for k, t in pairs(T) do if (k == "idle" or k == "walk" or k == "jump" or k == "fall") and k ~= name and t.IsPlaying then t:Stop(0.15) end end
	if T[name] then T[name]:Play(0.15) end
end
local function raiseV2(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local sk = buildV2Template():Clone()
	sk.Name = "Skeleton"
	sk:SetAttribute("NecroV2", true)
	sk:SetAttribute("OwnerId", player.UserId)
	local rp0 = skelParams(sk, player)
	local look = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local spot
	for _, off in ipairs({ look * 5 + Vector3.new(math.random(-2, 2), 0, math.random(-2, 2)), look * 3, -look * 3, Vector3.new(3, 0, 0), Vector3.new(-3, 0, 0), Vector3.new() }) do
		local g = groundAt(hrp.Position + off, rp0, 10)
		if g and math.abs(g.Position.Y - (hrp.Position.Y - 3)) < 3 then
			local q = g.Position + look * V2.EDGE -- not right on the rim
			local g2 = groundAt(Vector3.new(q.X, g.Position.Y + 1, q.Z), rp0, 4)
			if g2 or off.Magnitude < 0.1 then spot = g.Position break end
		end
	end
	if not spot then
		local g = groundAt(hrp.Position, rp0, 80)
		local gn = g and string.lower(g.Instance.Name) or ""
		if g and g.Position.Y > 1 and not string.find(gn, "water", 1, true) and gn ~= "killplane" then spot = g.Position else sk:Destroy() return nil end
	end
	local _, size = sk:GetBoundingBox()
	local h = size.Y
	local standCF = CFrame.lookAt(spot + Vector3.new(0, h / 2 + 0.05, 0), spot + Vector3.new(0, h / 2 + 0.05, 0) + look)
	local sHrp = sk:FindFirstChild("HumanoidRootPart")
	local hum = sk:FindFirstChildOfClass("Humanoid")
	if not (sHrp and hum) then sk:Destroy() return nil end
	hum.WalkSpeed = V2.SPEED hum.JumpPower = 50 -- ScaleTo(0.65) also scales these (the real client showed walk 11); set them back
	sHrp.Anchored = true
	local below = standCF * CFrame.new(0, -h - 0.4, 0)
	sk:PivotTo(below)
	sk.Parent = workspace
	v2fx("rise", sk, spot, { crack = V2.CRACK_T, rise = V2.RISE_T, look = look })
	-- crack, then claw up out of the ground with a wobble (anchored, so nobody's physics fights it)
	task.spawn(function()
		task.wait(V2.CRACK_T)
		local t0 = os.clock()
		while sk.Parent do
			local u = math.clamp((os.clock() - t0) / V2.RISE_T, 0, 1)
			local e = 1 - (1 - u) ^ 3 + math.sin(u * math.pi) * 0.12 -- ease out with a little overshoot
			local wob = CFrame.Angles(math.rad(math.sin(u * 18) * 9 * (1 - u)), 0, math.rad(math.cos(u * 15) * 7 * (1 - u)))
			sk:PivotTo(below:Lerp(standCF, math.min(e, 1.04)) * wob)
			if u >= 1 then break end
			RunService.Heartbeat:Wait()
		end
		if not sk.Parent then return end
		sk:PivotTo(standCF)
		sHrp.Anchored = false
		pcall(function() sHrp:SetNetworkOwner(nil) end)
		v2fx("risen", sk, spot)
	end)
	-- the brain
	task.spawn(function()
		task.wait(V2.CRACK_T + V2.RISE_T + 0.1 + math.random() * 0.1)
		if not sk.Parent then return end
		local T = v2anims(hum)
		local ast = {}
		if T.hold then T.hold:Play(0.2) end
		v2base(T, ast, "idle")
		hum.Running:Connect(function(speed) if sk:GetAttribute("Leaping") then return end if speed > 1 then v2base(T, ast, "walk") else v2base(T, ast, "idle") end end)
		local born = os.clock()
		local nextLeap = os.clock() + 0.8
		local lastSwing = 0
		local swingN = 0
		local target, retargetAt = nil, 0
		local rp, rpAt = nil, 0
		local lastPos, stuckT = sHrp.Position, 0
		local walking = false
		while sk.Parent and os.clock() - born < V2.LIFE do
			task.wait(V2.TICK)
			if not sk.Parent or not sHrp.Parent then break end
			do local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then born += V2.TICK continue end end -- Chronos freeze holds them (and their clock)
			if hum.Health <= 0 then break end
			if not player.Parent or player:GetAttribute("InRound") ~= true then break end
			if sHrp.Position.Y < 1 then break end -- in the sea
			if sk:GetAttribute("Leaping") then continue end
			local now = os.clock()
			if not rp or now - rpAt > 1 then rp = skelParams(sk, player) rpAt = now end
			-- pick / keep a target
			if now >= retargetAt or not (target and v2valid(target)) then
				retargetAt = now + V2.RETARGET
				local best, bestS = nil, math.huge
				local curS = math.huge
				local myG0 = groundAt(sHrp.Position, rp, 8)
				local myPillar = myG0 and arenaModelOf(myG0.Instance)
				if CombatUtil then
					for _, e in ipairs(CombatUtil.getTargets(player.Character)) do
						if v2valid(e) then
							local d = (e.root.Position - sHrp.Position).Magnitude
							if d <= V2.LEAP_RANGE + 10 then
								local eg = groundAt(e.root.Position, rp, 14)
								local s = d + pileOn(e.model, sk) * V2.PILE
								if myPillar and eg and arenaModelOf(eg.Instance) == myPillar then s -= V2.SAME_PILLAR end
								if not eg then s += 60 end -- in the air / over the sea: not worth it yet
								if target and e.model == target.model then curS = s end
								if s < bestS then best, bestS = e, s end
							end
						end
					end
				end
				if best and target and best.model ~= target.model and curS < math.huge and bestS > curS - V2.SWITCH_BY then best = target end
				target = best
				v2targets[sk] = target and target.model or nil
			end
			-- stuck = a hop
			local moved = (sHrp.Position - lastPos).Magnitude
			lastPos = sHrp.Position
			if walking and moved < 0.25 then stuckT += V2.TICK else stuckT = 0 end
			if stuckT >= 1.2 then stuckT = 0 hum.Jump = true end
			if target then
				local troot = target.root
				local myG = groundAt(sHrp.Position, rp, 8)
				local theirG = groundAt(troot.Position, rp, 14)
				local samePillar = myG and theirG and arenaModelOf(myG.Instance) ~= nil and arenaModelOf(myG.Instance) == arenaModelOf(theirG.Instance)
				local dist = (troot.Position - sHrp.Position).Magnitude
				if samePillar or (myG and theirG and math.abs(myG.Position.Y - theirG.Position.Y) < 4 and dist < 30) then
					local wp = safeWalkPoint(sHrp.Position, troot.Position, rp)
					if wp and (wp - sHrp.Position).Magnitude > 1 then hum:MoveTo(wp) walking = true else hum:MoveTo(sHrp.Position) walking = false end
					if dist <= V2.SWING_R and now - lastSwing >= V2.SWING_CD then
						lastSwing = now
						swingN += 1
						sk:SetAttribute("Swing", swingN)
						local tr = (swingN % 2 == 1) and T.slash1 or T.slash2
						if tr then tr:Play(0.05, 1, 1.15) end
						v2fx("swing", sk, sHrp.Position)
						local tgt = target
						task.delay(V2.WINDUP, function()
							if not sk.Parent or not sHrp.Parent or hum.Health <= 0 or not v2valid(tgt) then return end
							do local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then return end end
							if (tgt.root.Position - sHrp.Position).Magnitude <= V2.SWING_R + 1.5 then
								if knock(player, tgt.model, tgt.root, sHrp.Position, V2.SWING_POWER, V2.SWING_UP) then
									sk:SetAttribute("Hits", (sk:GetAttribute("Hits") or 0) + 1)
									v2fx("hit", sk, tgt.root.Position)
									retargetAt = 0
								end
							end
						end)
					end
				elseif myG and theirG and now >= nextLeap and dist <= V2.LEAP_RANGE then
					nextLeap = now + V2.LEAP_CD
					hum:MoveTo(sHrp.Position) walking = false
					v2base(T, ast, "jump")
					local ok, err = pcall(boneLeap, player, sk, sHrp, hum, target)
					if not ok then warn("[Necromancer] v2 leap: " .. tostring(err)) if sHrp.Parent then sHrp.Anchored = false end sk:SetAttribute("Leaping", nil) end
					v2base(T, ast, "idle")
				elseif myG then
					-- wait at our own rim, facing them (a step short of the edge)
					local wp = safeWalkPoint(sHrp.Position, troot.Position, rp)
					if wp and (wp - sHrp.Position).Magnitude > 2 then hum:MoveTo(wp) walking = true else hum:MoveTo(sHrp.Position) walking = false end
				end
			else
				-- nobody to chase: stay near the Necromancer on this pillar
				local myHrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if myHrp and (myHrp.Position - sHrp.Position).Magnitude > 12 then
					local wp = safeWalkPoint(sHrp.Position, myHrp.Position + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6)), rp)
					if wp then hum:MoveTo(wp) walking = true end
				else walking = false end
			end
		end
		v2crumble(sk)
	end)
	return sk
end

local function necroRaise(player)
	if player:GetAttribute("CurrentKit") ~= KIT then return false end
	local charges = player:GetAttribute("SkeletonCharges") or 0
	if charges <= 0 then return false, "No skeletons left to raise!" end -- (Cline, v592) say why
	local data = skellies[player]
	if not data then data = { models = {} } skellies[player] = data end
	-- v45: prune destroyed / dead skeletons so they stop counting against the cap
	for i = #data.models, 1, -1 do
		local m = data.models[i]
		local h = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then table.remove(data.models, i) end
	end
	if #data.models >= (v2on() and V2.MAX_ALIVE or MAX_SKELETONS) then return false, "Too many skeletons out!" end -- (Cline, v592)
	local sk
	if v2on() then sk = raiseV2(player) else sk = raiseSkeleton(player) end -- NecroV2 switch
	if not sk then return false, "No ground here to raise from!" end -- (Cline, v592)
	pcall(function() -- SOP nextpass: the Necromancer's raise-the-dead animation
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local an = h and h:FindFirstChildOfClass("Animator")
		if an and NECRO_CAST ~= "rbxassetid://0" then
			local A = Instance.new("Animation") A.AnimationId = NECRO_CAST
			local t = an:LoadAnimation(A) t.Priority = Enum.AnimationPriority.Action t:Play(0.05, 1, N11A and 1 or 1.2) -- v513: 1.2x, arms up as the skeleton breaks the ground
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
	player:SetAttribute("SkeletonCharges", v2on() and V2.START or START_CHARGES)
end)
for _, p in ipairs(Players:GetPlayers()) do
	p:SetAttribute("SkeletonCharges", v2on() and V2.START or START_CHARGES)
end

-- grant a charge to every Necromancer in the round (one death = +1 each, max MAX_CHARGES)
local function grantDeathCharge()
	for _, other in ipairs(Players:GetPlayers()) do
		if other:GetAttribute("CurrentKit") == KIT and other:GetAttribute("InRound") then
			local c = other:GetAttribute("SkeletonCharges") or 0
			other:SetAttribute("SkeletonCharges", math.min(v2on() and V2.MAX_CHARGES or MAX_CHARGES, c + 1))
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
local roundOutAt = setmetatable({}, { __mode = "k" }) -- [player] = os.clock() when their InRound last went from true to false (bug sweep Nov 10: weak keys, so a player who left is not kept in memory)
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
			other:SetAttribute("SkeletonCharges", math.min(v2on() and V2.MAX_CHARGES or MAX_CHARGES, c + 1))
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
			for _, data in pairs(skellies) do -- NecroV2: nothing left over from the last round
				for _, m in ipairs(data.models) do if m and m.Parent and m:GetAttribute("NecroV2") then v2crumble(m) end end
			end
			for _, player in ipairs(Players:GetPlayers()) do
				player:SetAttribute("SkeletonCharges", v2on() and V2.START or START_CHARGES)
			end
		elseif state == "Intermission" then
			for _, data in pairs(skellies) do
				for _, m in ipairs(data.models) do if m and m.Parent then if m:GetAttribute("NecroV2") then v2crumble(m) else m:Destroy() end end end
				data.models = {}
			end
		end
	end)
end
Players.PlayerRemoving:Connect(function(player) local d0 = skellies[player] if d0 then for _, m in ipairs(d0.models) do if m and m.Parent and m:GetAttribute("NecroV2") then v2crumble(m) end end end skellies[player] = nil roundOutAt[player] = nil end)

_G.SOPNecro = { raise = raiseSkeleton, raiseV2 = raiseV2, v2on = v2on, V2 = V2, boneLeap = boneLeap, clearArc = clearArc, SKEL = SKEL, raisePress = necroRaise, v2targets = v2targets, crumble = v2crumble } -- harness / live-smoke handle
print("[Necromancer] Ready")
