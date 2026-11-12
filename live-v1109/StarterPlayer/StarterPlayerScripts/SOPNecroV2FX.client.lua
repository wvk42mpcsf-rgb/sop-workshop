-- SOPNecroV2FX (StarterPlayerScripts, LocalScript) - assistant, SOP Test, Nov 10 2026 (task 24045f21, NecroV2).
-- Owner, Nov 10 10:34 AM: the Necromancer's skeletons should "rise from the dead" with "rlly good vfx of it rising". LOOKS + SOUNDS ONLY.
-- Listens to ReplicatedStorage.SOPNecroFX (fired by ServerScriptService.Necromancer for NecroV2 skeletons) and draws, on every client:
--   rise   : the ground cracks open in green (8 cracks + a glowing rift disc), soul light, dust + little bone bits pop up, a crack, a rumble
--            and a magic swoosh; then dirt bursts as the skeleton claws out
--   swing  : a light trail on its wooden sword + a whoosh;   hit: a spark star + a small green ring + a hit sound
--   leap / land: dust puff + whoosh / bone-dust ring + thud;   crumble: bones scatter, green smoke, a crumble sound
-- Each skeleton also gets (locally): a soft soul-fire on its chest, glowing eyes, and a quiet bone rattle now and then when you are near.
-- On the Necromancer's own phone/tablet BLESSING button: a small charge badge ("x2"), like the PC button's (AbilityFeel).
-- Settings: Particles Off = nothing drawn; Low Detail = rings/discs/cracks only (no particles, no lights, no rattle dressing);
-- Particles Low = half; Screen Flash off = no light flash; Reduced Motion / Camera Shake off = no shake. At most CAP effect parts alive.
-- It never fires a remote and never changes anything about the skeletons. ROLLBACK: this script's Disabled = true (or NecroV2 = false).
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

local function st(a) return lp:GetAttribute(a) end
local function visOff() return st("DisableVisualEffects") == true end
local function lowDetail() return st("LowDetailMode") == true end
local function flashOff() return st("ScreenFlash") == false end
local function motionOff() return st("ReducedMotion") == true or st("CameraShake") == false end
local function devMul() return (F and F.devMul and F.devMul()) or 1 end
local function pMul()
	if visOff() or lowDetail() then return 0 end
	return (st("ParticleQuality") == "Low" and 0.5 or 1) * math.clamp(devMul() + 0.15, 0.5, 1)
end
local SOUL, SOUL_DK, PURPLE = Color3.fromRGB(80, 255, 140), Color3.fromRGB(20, 120, 60), Color3.fromRGB(150, 90, 255)
local BONE, DIRT = Color3.fromRGB(238, 232, 214), Color3.fromRGB(92, 78, 64)
local FLAT = CFrame.Angles(0, 0, math.rad(90))
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds", fire = "rbxasset://textures/particles/fire_main.dds" }

local CAP = 34
local live = 0
local folder = Instance.new("Folder") folder.Name = "SOPNecroV2FX_Local" folder.Parent = Workspace
local function room(n) return not visOff() and live + (n or 1) <= CAP end
local function tw(o, t, props, style, dir) local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props) x:Play() return x end
local function part(props, life)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false p.Massless = true
	p.Material = Enum.Material.Neon p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = folder
	live += 1
	p.Destroying:Connect(function() live -= 1 end)
	Debris:AddItem(p, life)
	return p
end
local function disc(pos, color, r0, r1, t, transp, mat)
	if not pos or not room(1) then return end
	local p = part({ Name = "Disc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, r0 * 2, r0 * 2), Color = color, Transparency = transp or 0.3,
		Material = mat or Enum.Material.Neon, CFrame = CFrame.new(pos) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.05, r1 * 2, r1 * 2), Transparency = 1 })
	return p
end
local function ring(pos, color, r0, r1, t)
	if not pos or not room(1) then return end
	local p = part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, r0 * 2, r0 * 2), Color = color, Transparency = 0.15,
		CFrame = CFrame.new(pos + Vector3.new(0, 0.08, 0)) * FLAT }, t + 0.1)
	tw(p, t, { Size = Vector3.new(0.04, r1 * 2, r1 * 2), Transparency = 1 })
end
local function light(pos, color, range, bright, t)
	if not pos or lowDetail() or flashOff() or not room(1) then return end
	local p = part({ Name = "Light", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, t + 0.1)
	local l = Instance.new("PointLight") l.Color = color l.Range = range l.Brightness = bright l.Shadows = false l.Parent = p
	tw(l, t, { Brightness = 0 })
end
local function burst(pos, color, n, opt)
	opt = opt or {}
	n = math.floor((n or 10) * pMul() + 0.5)
	if not pos or n <= 0 or not room(1) then return end
	local life = opt.life or 0.6
	local p = part({ Name = "Burst", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) }, life + 0.4)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX[opt.tex or "spark"] e.Color = opt.colors or ColorSequence.new(color) e.LightEmission = opt.emission or 0.7 e.LightInfluence = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, opt.size or 1), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life) e.Speed = NumberRange.new((opt.speed or 10) * 0.5, opt.speed or 10)
	e.SpreadAngle = opt.up and Vector2.new(35, 35) or Vector2.new(180, 180) e.Acceleration = Vector3.new(0, -(opt.gravity or 6), 0)
	if opt.up then e.EmissionDirection = Enum.NormalId.Top end
	e.Drag = 3 e.Rotation = NumberRange.new(0, 360) e.RotSpeed = NumberRange.new(-120, 120) e.Rate = 0 e.Enabled = false e.Parent = p
	e:Emit(n)
end
-- little bone bits that pop up and fall (skipped on Low Detail)
local function bits(pos, n, up, out, t)
	if not pos or lowDetail() then return end
	n = math.floor(n * math.clamp(devMul() + 0.2, 0.5, 1) + 0.5)
	for i = 1, n do
		if not room(1) then return end
		local ang = (i / n) * math.pi * 2 + math.random() * 0.6
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local s = 0.18 + math.random() * 0.12
		local p = part({ Name = "Bit", Size = Vector3.new(s, s, s * 3), Color = (i % 3 == 0) and DIRT or BONE, Material = Enum.Material.SmoothPlastic,
			CFrame = CFrame.new(pos + dir * 0.6) * CFrame.Angles(math.random() * 6, math.random() * 6, 0) }, t + 0.15)
		local apex = pos + dir * (out * 0.5) + Vector3.new(0, up * (0.6 + math.random() * 0.5), 0)
		local land = pos + dir * out * (0.7 + math.random() * 0.5) + Vector3.new(0, -0.2, 0)
		tw(p, t * 0.45, { CFrame = CFrame.new(apex) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			.Completed:Connect(function() if p.Parent then tw(p, t * 0.55, { CFrame = CFrame.new(land) * CFrame.Angles(0, math.random() * 6, math.rad(90)), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end end)
	end
end
-- the ground cracking open: short jagged cracks (two segments, a kink), a thin green glow in the first segment, growing out from the spot
local function cracks(pos, look, t, hold)
	if not pos then return end
	local n = lowDetail() and 4 or 6
	for i = 1, n do
		if not room(3) then return end
		local ang = (i / n) * math.pi * 2 + math.random() * 0.5
		local l1 = 0.7 + math.random() * 0.45
		local l2 = 0.45 + math.random() * 0.35
		local kink = (math.random() < 0.5 and -1 or 1) * (0.35 + math.random() * 0.35)
		local c1 = CFrame.new(pos + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -0.45)
		local c2 = c1 * CFrame.new(0, 0, -l1) * CFrame.Angles(0, kink, 0)
		local life = t + hold + 0.6
		local d1 = part({ Name = "Crack", Size = Vector3.new(0.2, 0.05, 0.05), Color = Color3.fromRGB(30, 24, 30), Material = Enum.Material.SmoothPlastic, Transparency = 0.05, CFrame = c1 }, life)
		local g1 = part({ Name = "CrackGlow", Size = Vector3.new(0.07, 0.07, 0.05), Color = (i % 3 == 0) and PURPLE or SOUL, Transparency = 0.1, CFrame = c1 * CFrame.new(0, 0.01, 0) }, life)
		local d2 = part({ Name = "Crack", Size = Vector3.new(0.14, 0.05, 0.05), Color = Color3.fromRGB(30, 24, 30), Material = Enum.Material.SmoothPlastic, Transparency = 0.05, CFrame = c2 }, life)
		tw(d1, t * 0.6, { Size = Vector3.new(0.2, 0.05, l1), CFrame = c1 * CFrame.new(0, 0, -l1 / 2) }, Enum.EasingStyle.Quart)
		tw(g1, t * 0.6, { Size = Vector3.new(0.07, 0.07, l1 * 0.85), CFrame = c1 * CFrame.new(0, 0.01, -l1 * 0.45) }, Enum.EasingStyle.Quart)
		task.delay(t * 0.5, function() if d2.Parent then tw(d2, t * 0.5, { Size = Vector3.new(0.14, 0.05, l2), CFrame = c2 * CFrame.new(0, 0, -l2 / 2) }, Enum.EasingStyle.Quart) end end)
		task.delay(t + hold, function()
			for _, p in ipairs({ d1, g1, d2 }) do if p.Parent then tw(p, 0.5, { Transparency = 1 }) end end
		end)
	end
end
-- sounds: through the game's SFX group so the Effects volume applies
local SND = { swoosh = 9116412767, crack = 9113524237, rumble = 9118749929, thud = 9113480917, whoosh = 9113840530, swing = 9120742729, hit = 9119746598, clack = 16480551554 }
local sndN, sndT = 0, 0
local function sfx(key, pos, vol, speed)
	if not pos then return end
	local now = os.clock()
	if now - sndT > 0.5 then sndN, sndT = 0, now end
	if sndN >= 7 then return end
	sndN += 1
	local terr = Workspace:FindFirstChildOfClass("Terrain")
	local holder
	if terr then holder = Instance.new("Attachment") holder.Name = "NecroV2Snd" holder.Position = pos holder.Parent = terr -- no part needed for a positional sound
	else holder = Instance.new("Part") holder.Anchored = true holder.CanCollide = false holder.CanQuery = false holder.CanTouch = false holder.Transparency = 1
		holder.Size = Vector3.new(0.2, 0.2, 0.2) holder.CFrame = CFrame.new(pos) holder.Parent = Workspace end
	local s = Instance.new("Sound") s.SoundId = "rbxassetid://" .. SND[key] s.Volume = vol or 0.5 s.PlaybackSpeed = (speed or 1) * (0.96 + math.random() * 0.08)
	s.RollOffMinDistance = 10 s.RollOffMaxDistance = 140
	pcall(function() local g = A and A.group and A.group("SFX") if g then s.SoundGroup = g end end)
	s.Parent = holder s:Play()
	Debris:AddItem(holder, 4)
end
local function shake(m, t, pos)
	if motionOff() or not F or not F.shake then return end
	local ch = lp.Character local r = ch and ch:FindFirstChild("HumanoidRootPart")
	if not r or (r.Position - pos).Magnitude > 30 then return end
	pcall(F.shake, m, t)
end

-- ===== the effects =====
local function onRise(sk, spot, info)
	if visOff() or typeof(spot) ~= "Vector3" then return end
	local tc = (type(info) == "table" and info.crack) or 0.35
	local tr = (type(info) == "table" and info.rise) or 0.75
	cracks(spot, nil, tc, tr * 0.6)
	disc(spot + Vector3.new(0, 0.05, 0), Color3.fromRGB(18, 30, 22), 0.6, 2.6, tc + tr, 0.15, Enum.Material.SmoothPlastic)
	disc(spot + Vector3.new(0, 0.07, 0), SOUL, 0.4, 2.2, tc + tr * 0.6, 0.35)
	ring(spot, SOUL, 0.8, 4.5, tc + 0.25)
	light(spot + Vector3.new(0, 1.5, 0), SOUL, 16, 3, tc + tr)
	burst(spot, SOUL, 10, { tex = "fire", size = 1.1, speed = 6, life = 0.7, gravity = -5, emission = 1, up = true })
	sfx("crack", spot, 0.55, 1.35)
	sfx("rumble", spot, 0.4, 1.3)
	shake(0.18, 0.3, spot)
	task.delay(tc, function()
		bits(spot, 7, 3.2, 3, 0.75)
		burst(spot, DIRT, 12, { tex = "smoke", size = 1.6, speed = 7, life = 0.8, gravity = 2, emission = 0, colors = ColorSequence.new(DIRT, Color3.fromRGB(140, 130, 115)) })
		burst(spot + Vector3.new(0, 0.5, 0), SOUL, 8, { tex = "spark", size = 0.5, speed = 12, life = 0.6, gravity = 4, emission = 1, up = true })
		sfx("swoosh", spot, 0.5, 0.75)
	end)
end
local function onRisen(sk, spot)
	if visOff() or typeof(spot) ~= "Vector3" then return end
	ring(spot, SOUL_DK, 1, 3.5, 0.4)
	burst(spot, DIRT, 6, { tex = "smoke", size = 1.2, speed = 4, life = 0.6, gravity = 1, emission = 0 })
	sfx("thud", spot, 0.3, 1.5)
end
local trails = {}
local function swordTrail(sk)
	if trails[sk] and trails[sk].Parent then return trails[sk] end
	local blade = sk and sk:FindFirstChild("SwordBlade")
	local a0, a1 = blade and blade:FindFirstChild("BladeA"), blade and blade:FindFirstChild("BladeB")
	if not (a0 and a1) then return nil end
	local t = Instance.new("Trail") t.Name = "V2SwordTrail" t.Attachment0 = a0 t.Attachment1 = a1 t.Lifetime = 0.16 t.MinLength = 0.05
	t.Color = ColorSequence.new(Color3.fromRGB(255, 240, 210), SOUL) t.LightEmission = 0.6
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new(1, 0.3) t.FaceCamera = true t.Enabled = false t.Parent = blade
	trails[sk] = t
	return t
end
local function onSwing(sk, pos)
	if visOff() or typeof(sk) ~= "Instance" or not sk.Parent then return end
	if not lowDetail() then
		local t = swordTrail(sk)
		if t then t.Enabled = true task.delay(0.42, function() if t.Parent then t.Enabled = false end end) end
	end
	sfx("swing", pos, 0.42, 1.2)
end
local function onHit(sk, pos)
	if visOff() or typeof(pos) ~= "Vector3" then return end
	burst(pos, Color3.fromRGB(255, 245, 210), 9, { tex = "spark", size = 0.7, speed = 16, life = 0.35, gravity = 0, emission = 1 })
	burst(pos, SOUL, 5, { tex = "spark", size = 0.5, speed = 9, life = 0.4, gravity = 0, emission = 1 })
	if room(1) then
		local p = part({ Name = "HitStar", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Color = Color3.fromRGB(255, 250, 230), Transparency = 0.2, CFrame = CFrame.new(pos) }, 0.25)
		tw(p, 0.18, { Size = Vector3.new(2.6, 2.6, 2.6), Transparency = 1 })
	end
	sfx("hit", pos, 0.5, 1.1)
	shake(0.22, 0.2, pos)
end
local function onLeap(sk, pos)
	if visOff() or typeof(pos) ~= "Vector3" then return end
	burst(pos, SOUL_DK, 8, { tex = "smoke", size = 1.4, speed = 5, life = 0.5, gravity = 0, emission = 0.3 })
	ring(pos, SOUL, 0.5, 2.5, 0.3)
	sfx("whoosh", pos, 0.45, 1.3)
end
local function onLand(sk, pos, r)
	if visOff() or typeof(pos) ~= "Vector3" then return end
	r = type(r) == "number" and r or 7
	ring(pos, SOUL, 2, r * 2.2, 0.4)
	disc(pos, SOUL_DK, 1, r, 0.35, 0.4)
	burst(pos + Vector3.new(0, 0.8, 0), BONE, 14, { tex = "smoke", size = 2, speed = 9, life = 0.7, gravity = 1, emission = 0, colors = ColorSequence.new(BONE, SOUL_DK) })
	bits(pos, 5, 2, 3, 0.6)
	sfx("thud", pos, 0.7, 1.1)
	sfx("crack", pos, 0.5, 1.4)
	shake(0.3, 0.25, pos)
end
local function onCrumble(_, pos, visible)
	if visOff() or typeof(pos) ~= "Vector3" or visible == false then return end
	burst(pos, SOUL_DK, 12, { tex = "smoke", size = 2.2, speed = 5, life = 0.9, gravity = -2, emission = 0.4, colors = ColorSequence.new(SOUL_DK, Color3.fromRGB(70, 66, 60)) })
	burst(pos, SOUL, 6, { tex = "fire", size = 0.8, speed = 4, life = 0.6, gravity = -6, emission = 1, up = true })
	bits(pos - Vector3.new(0, 0.8, 0), 8, 1.5, 2.5, 0.7)
	sfx("rumble", pos, 0.35, 1.7)
	sfx("clack", pos, 0.35, 1.9)
end

-- ===== per-skeleton dressing (soul fire, eye glow, rattle) =====
local dressed = {}
local nDressed = 0
local function dress(sk)
	if dressed[sk] or visOff() then return end
	dressed[sk] = true
	sk.Destroying:Connect(function() if dressed[sk] == true then nDressed -= 1 end dressed[sk] = nil trails[sk] = nil end)
	nDressed += 1
	if lowDetail() or nDressed > 8 then return end
	local torso = sk:WaitForChild("Torso", 3)
	if torso and pMul() > 0 then
		local e = Instance.new("ParticleEmitter") e.Name = "V2SoulFire" e.Texture = TEX.fire e.Color = ColorSequence.new(SOUL, SOUL_DK) e.LightEmission = 1 e.LightInfluence = 0
		e.Size = NumberSequence.new(0.7, 0) e.Transparency = NumberSequence.new(0.45, 1) e.Lifetime = NumberRange.new(0.25, 0.5)
		e.Rate = math.floor(10 * pMul() + 0.5) e.Speed = NumberRange.new(0.3, 1.5) e.Acceleration = Vector3.new(0, 4, 0) e.Parent = torso
	end
	local eye = sk:FindFirstChild("SoulEye", true)
	if eye and not flashOff() then
		local l = Instance.new("PointLight") l.Color = SOUL l.Range = 5 l.Brightness = 1.2 l.Shadows = false l.Parent = eye
	end
	-- a quiet bone rattle now and then, only when you are close
	task.spawn(function()
		task.wait(1.5 + math.random() * 2)
		while sk.Parent do
			local ch = lp.Character local r = ch and ch:FindFirstChild("HumanoidRootPart")
			local sr = sk:FindFirstChild("HumanoidRootPart")
			if r and sr and (r.Position - sr.Position).Magnitude < 45 and not visOff() then
				for i = 1, 3 do if sk.Parent then sfx("clack", sr.Position, 0.16, 2.1 + i * 0.12) task.wait(0.07) end end
			end
			task.wait(4 + math.random() * 4)
		end
	end)
end
Workspace.ChildAdded:Connect(function(c)
	if c.Name == "Skeleton" and c:IsA("Model") then
		task.defer(function() if c.Parent and c:GetAttribute("NecroV2") then pcall(dress, c) end end)
	end
end)
for _, c in ipairs(Workspace:GetChildren()) do if c.Name == "Skeleton" and c:IsA("Model") and c:GetAttribute("NecroV2") then pcall(dress, c) end end

local H = { rise = onRise, risen = onRisen, swing = onSwing, hit = onHit, leap = onLeap, land = onLand, crumble = onCrumble }
task.spawn(function()
	local r = RS:WaitForChild("SOPNecroFX", 60)
	if not (r and r:IsA("RemoteEvent")) then return end
	r.OnClientEvent:Connect(function(kind, sk, pos, extra)
		local f = H[kind]
		if f then local ok, err = pcall(f, sk, pos, extra) if not ok then warn("[SOPNecroV2FX] " .. tostring(err)) end end
	end)
end)

-- ===== charge badge on the phone / tablet BLESSING button (SOPActionHUD is locked: this only adds a child label) =====
task.spawn(function()
	local pg = lp:WaitForChild("PlayerGui", 30)
	if not pg then return end
	local badge
	local function refresh()
		if not (badge and badge.Parent) then return end
		local n = lp:GetAttribute("SkeletonCharges")
		local on = lp:GetAttribute("CurrentKit") == "Necromancer" and type(n) == "number"
		local sw = RS:FindFirstChild("NecroV2")
		local tb = RS:FindFirstChild("TuneNov10b") -- TuneNov10b: AbilityFeel's badge is the only one now (it follows the button on every device)
		badge.Visible = on and (sw == nil or sw.Value == true) and not (tb and tb:IsA("BoolValue") and tb.Value == true)
		if badge.Visible then
			badge.Text = "x" .. tostring(n)
			badge.TextColor3 = n > 0 and Color3.fromRGB(30, 42, 74) or Color3.fromRGB(90, 103, 133)
		end
	end
	local function hook(btn)
		if btn:FindFirstChild("NecroV2Badge") then badge = btn.NecroV2Badge refresh() return end
		local b = Instance.new("TextLabel") b.Name = "NecroV2Badge" b.Text = "" b.AnchorPoint = Vector2.new(1, 1) b.Position = UDim2.fromScale(1.08, 1.08)
		b.Size = UDim2.fromScale(0.46, 0.3) b.BackgroundColor3 = Color3.fromRGB(255, 255, 255) b.Font = Enum.Font.FredokaOne b.TextScaled = true
		b.TextColor3 = Color3.fromRGB(30, 42, 74) b.ZIndex = 30 b.Visible = false b.Active = false
		local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = b
		local s = Instance.new("UIStroke") s.Color = Color3.fromRGB(245, 183, 59) s.Thickness = 2 s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = b
		local pad = Instance.new("UIPadding") pad.PaddingTop = UDim.new(0.12, 0) pad.PaddingBottom = UDim.new(0.12, 0) pad.Parent = b
		b.Parent = btn
		badge = b
		refresh()
	end
	local function scan(d)
		if d.Name == "BlessingButton" and d:IsA("GuiObject") and d:FindFirstAncestor("SOPActionHUD") then local ok, e = pcall(hook, d) if not ok then warn("[SOPNecroV2FX] badge: " .. tostring(e)) end end
	end
	for _, d in ipairs(pg:GetDescendants()) do scan(d) end
	pg.DescendantAdded:Connect(scan)
	lp:GetAttributeChangedSignal("SkeletonCharges"):Connect(refresh)
	lp:GetAttributeChangedSignal("CurrentKit"):Connect(refresh)
	local tb = RS:FindFirstChild("TuneNov10b") or RS:WaitForChild("TuneNov10b", 30)
	if tb then tb:GetPropertyChangedSignal("Value"):Connect(refresh) refresh() end
end)
