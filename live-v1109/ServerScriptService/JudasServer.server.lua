-- JudasServer (assistant, SOP Test): JUDAS's blessing "Thirty Pieces".
-- v527 REWORK (the owner, Oct 27 2026 10:38 PM: "he should throw a gold coin with 30 written on it, the same one behind his back he
-- grabs it and throws it at a person BUT he don't gotta aim it it auto aims perfectly never misses at a person if it's in his range
-- and then after the 30 coin lands he teleports behind them leaving small golden coins in his spawn before he teleported, make him
-- all mischievous and cool and good and have aura"):
--   Press (Q / Y / the BLESSING button, 14 s): he plucks the gold "30" coin off his back (the back-bling coin hides while it flies)
--   and flicks it. The coin AUTO-AIMS: it locks onto the player/bot he points at if there is one (aim cone 14 deg), else the NEAREST
--   one in range (115 studs, any direction), and homes onto them every frame, spinning with a gold trail - it cannot miss.
--   When it lands (gold burst + clink, a gold mark on them) he vanishes in violet-gold smoke, leaving a little pile of small gold
--   coins where he stood, and steps out RIGHT BEHIND them with the backstab shove (power 58, kill credit to him).
--   No target in range / no safe ground behind anyone = refused, no cooldown spent. A target that dies or leaves mid-flight = the coin
--   drops and the cooldown is refunded.
--   AURA: whenever he wears the Judas avatar, faint gold glints and violet wisps drift around him (server-made, everyone sees it).
--   Coin look: ServerStorage.SOPJudasAssets.Coin30 / CoinSmall (the avatar's own coin mesh) when present, else a built gold disc
--   with "30" on both faces.
--   (The v513-v526 Betrayal is kept in ServerStorage.SOPv527_Removed.JudasServer_v526.)
--   v531 (Oct 28): the oct28 Judas avatar is in. His back coin is the "Coin30BackBling" MeshPart on the rig (the same mesh as
--   SOPJudasAssets.Coin30). The new THIRTY-COIN THROW signature (2.0 s, release at 0.72 s) plays at x1.4: at ~0.26 s his gold hand
--   reaches the back coin -> the back coin hides and a copy sits in his right hand; at ~0.51 s he throws it (WINDUP 0.5).
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "betrayal" has no entry there). The aim ray still comes from JudasClient.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Judas"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)
local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 14, RANGE = DEF.radius or 115, AIM_CONE = 14, AIM_FRESH = 1.5,
	WINDUP = 0.5, COIN_SPEED = 130, COIN_TMIN = 0.28, COIN_ARC = 0.1, COIN_ARC_MAX = 9, COIN_D = 1.7,
	STAB_DELAY = 0.14, POWER = 58, LIFT = 0.38, PILE = 9, PILE_LIFE = 3,
	STAB_PCT = 0, -- Nov 10 2026 balance (BalanceNov10Config): % the backstab adds to whoever it hits, with NO push (0 = v999)
	DISTS = { 3.5, 3, 2.5, 2, 1.5 }, BEHIND = { 0, 30, -30, 60, -60 }, SIDE = { 90, -90, 120, -120, 150, -150, 180 },
}
local ANIM = { cloak = "rbxassetid://110772175685862", stab = "rbxassetid://108750556547324" } -- v531: cloak = the oct28 Judas avatar's THIRTY-COIN THROW signature (was 103369230261988)
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (assistant, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.cloak = "rbxassetid://113547381948754" ANIM.stab = "rbxassetid://104796145542247" end -- the throw clip has the hand on the back coin at 0.26 s and the release at 0.51 s at x1, the strike hits at 0.14 s
local SND = { swoosh = "rbxassetid://9116412767", cloth = "rbxassetid://9113840530", coins = "rbxassetid://9113849492", stab = "rbxassetid://9119746598", swing = "rbxassetid://9120742729", rumble = "rbxassetid://9118749929" }
local TEX = { smoke = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local SHADOW = Color3.fromRGB(40, 16, 52)
local VIOLET = Color3.fromRGB(120, 40, 160)
local CRIMSON = Color3.fromRGB(210, 24, 48)
local SILVER = Color3.fromRGB(215, 220, 230)
local GOLD = Color3.fromRGB(232, 176, 52)
local GOLD_HI = Color3.fromRGB(255, 225, 120)
local GOLD_DK = Color3.fromRGB(150, 98, 20)
local BLOOD = Color3.fromRGB(150, 0, 22)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local jEvent = RS:FindFirstChild("JudasEvent")
if not jEvent then jEvent = Instance.new("RemoteEvent") jEvent.Name = "JudasEvent" jEvent.Parent = RS end
local RunService = game:GetService("RunService")
local SS = game:GetService("ServerStorage")
local function now() return os.clock() end
local busy, readyAt, aimOf = {}, {}, {}
local Judas = { busy = busy, readyAt = readyAt, aimOf = aimOf, CFG = CFG }
_G.SOPJudas = Judas

local function sendCooldown(player, seconds, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, true, label) end) end
end
local function fail(player, msg)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end
end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function protected(m) return CombatUtil and CombatUtil.isProtected and CombatUtil.isProtected(m) or false end

-- every fighter but him: players in the round (not frozen before GO) and bots
local function targets(char)
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if c and c ~= char and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then
			local r = c:FindFirstChild("HumanoidRootPart") local h = c:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 and not protected(c) and c:GetAttribute("Phased") ~= true then table.insert(out, { model = c, root = r, player = p }) end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, b in ipairs(bots:GetChildren()) do
			local r = b:FindFirstChild("HumanoidRootPart") local h = b:FindFirstChildOfClass("Humanoid")
			if b:IsA("Model") and r and h and h.Health > 0 and not protected(b) then table.insert(out, { model = b, root = r }) end
		end
	end
	return out
end
local function params(char, tmodel)
	local ex = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "Skeletons", "AbilityFX", "JudasFX", "PhoenixFX", "BerserkerRageFX", "SwimmerDashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if tmodel then table.insert(ex, tmodel) end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	return rp
end
local function rotY(v, deg)
	local a = math.rad(deg) local c, s = math.cos(a), math.sin(a)
	return Vector3.new(v.X * c + v.Z * s, 0, -v.X * s + v.Z * c)
end
local function spotBehind(char, troot)
	local rp = params(char, troot.Parent)
	local tpos = troot.Position
	local under = Workspace:Raycast(tpos, Vector3.new(0, -40, 0), rp)
	local refY = under and under.Position.Y or (tpos.Y - 3)
	local lv = troot.CFrame.LookVector
	local back = Vector3.new(-lv.X, 0, -lv.Z)
	if back.Magnitude < 0.05 then back = Vector3.new(0, 0, 1) else back = back.Unit end
	local function try(deg, d)
		local dir = rotY(back, deg)
		if Workspace:Raycast(tpos, dir * d, rp) then return nil end
		local spot = tpos + dir * d
		local hit = Workspace:Raycast(Vector3.new(spot.X, tpos.Y + 2, spot.Z), Vector3.new(0, -14, 0), rp)
		if not hit or hit.Normal.Y < 0.6 or math.abs(hit.Position.Y - refY) > 3 then return nil end
		local o2 = spot + dir * 0.5
		local hit2 = Workspace:Raycast(Vector3.new(o2.X, tpos.Y + 2, o2.Z), Vector3.new(0, -14, 0), rp)
		if not hit2 or math.abs(hit2.Position.Y - hit.Position.Y) > 1 then return nil end
		local p = Vector3.new(spot.X, hit.Position.Y + 3.05, spot.Z)
		return CFrame.lookAt(p, Vector3.new(tpos.X, p.Y, tpos.Z))
	end
	for _, deg in ipairs(CFG.BEHIND) do for _, d in ipairs(CFG.DISTS) do local cf = try(deg, d) if cf then return cf end end end
	for _, deg in ipairs(CFG.SIDE) do for _, d in ipairs({ 2.5, 2, 1.5 }) do local cf = try(deg, d) if cf then return cf end end end
	return nil
end
Judas.spotBehind = spotBehind

-- ===== look =====
local fxFolder = Workspace:FindFirstChild("JudasFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "JudasFX" fxFolder.Parent = Workspace end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMaxDistance = 100 s.RollOffMinDistance = 8 s.Parent = parent s:Play()
	Debris:AddItem(s, 4)
end
local function anchored(name, size, cf, color, material, transp, shape)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = material or Enum.Material.Neon p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function smoke(pos, n, size, life, color, speed)
	local a = anchored("JudasSmoke", Vector3.new(1, 1, 1), CFrame.new(pos), SHADOW, Enum.Material.Neon, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.smoke e.Color = ColorSequence.new(color or SHADOW, VIOLET) e.LightEmission = 0.15
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.6), NumberSequenceKeypoint.new(1, size * 1.5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life) e.Speed = NumberRange.new((speed or 6) * 0.4, speed or 6) e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0 e.Drag = 3 e.RotSpeed = NumberRange.new(-60, 60) e.Rotation = NumberRange.new(0, 360) e.Acceleration = Vector3.new(0, 2, 0)
	e.Parent = a e:Emit(n)
	Debris:AddItem(a, life + 0.2)
end
-- v437: a shadow burst you can actually see on a bright pillar (the smoke alone was faint on the real client)
local function shadowBurst(pos)
	local b = anchored("JudasShadow", Vector3.new(2, 2, 2), CFrame.new(pos), VIOLET, Enum.Material.Neon, 0.35, Enum.PartType.Ball)
	TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(9, 9, 9), Transparency = 1 }):Play()
	Debris:AddItem(b, 0.4)
	local a = anchored("JudasShade2", Vector3.new(1, 1, 1), CFrame.new(pos), SHADOW, Enum.Material.Neon, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.smoke e.Color = ColorSequence.new(Color3.fromRGB(25, 5, 35)) e.LightEmission = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.4), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.8) e.Speed = NumberRange.new(3, 9) e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 4
	e.RotSpeed = NumberRange.new(-60, 60) e.Rotation = NumberRange.new(0, 360) e.Parent = a
	e:Emit(30)
	Debris:AddItem(a, 1)
end
local function afterimage(char)
	for _, n in ipairs({ "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }) do
		local p = char:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			local g = anchored("JudasShade", p.Size * 1.04, p.CFrame, VIOLET, Enum.Material.Neon, 0.35)
			TweenService:Create(g, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = p.Size * 1.25, CFrame = p.CFrame * CFrame.new(0, 0.6, 1.2) }):Play()
			Debris:AddItem(g, 0.75)
		end
	end
end
local function mark(model, t)
	local h = Instance.new("Highlight") h.Name = "JudasMark" h.FillColor = CRIMSON h.FillTransparency = 0.6 h.OutlineColor = CRIMSON h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded h.Adornee = model h.Parent = fxFolder
	TweenService:Create(h, TweenInfo.new(t + 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	Debris:AddItem(h, t + 0.6)
end
local function slash(cf)
	-- a crimson crescent: 7 thin neon blades fanned around the stab point, flashing out and fading
	local c = cf * CFrame.new(0, 0.3, -1.6)
	for i = -3, 3 do
		local b = anchored("JudasSlash", Vector3.new(0.18, 0.3, 2.6), c * CFrame.Angles(0, 0, math.rad(-35)) * CFrame.Angles(0, math.rad(i * 14), 0) * CFrame.new(0, 0, -0.8), BLOOD, Enum.Material.Neon, 0.2)
		TweenService:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.new(0.05, 0.1, 3.4) }):Play()
		Debris:AddItem(b, 0.3)
	end
	local a = anchored("JudasSpark", Vector3.new(1, 1, 1), c, CRIMSON, Enum.Material.Neon, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.spark e.Color = ColorSequence.new(BLOOD, CRIMSON) e.LightEmission = 0.5 e.Size = NumberSequence.new(0.6, 0)
	e.Lifetime = NumberRange.new(0.25, 0.45) e.Speed = NumberRange.new(10, 22) e.SpreadAngle = Vector2.new(50, 50) e.Rate = 0 e.Drag = 4 e.Parent = a
	e:Emit(26)
	Debris:AddItem(a, 0.6)
end
local function playAnim(hum, id, fade, speed)
	if not id or id == "rbxassetid://0" then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a) tr.Priority = Enum.AnimationPriority.Action tr:Play(fade or 0.05, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end
local function push(root, dir, power, lift, knocker)
	local ih = rawget(_G, "SOPItemHandler")
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, lift, knocker)
		if ok then return res end
	end
	local model = root.Parent
	if protected(model) then return false end
	if knocker and KnockTag and CombatUtil and not CombatUtil.isSelfKnock(model, knocker) then pcall(function() KnockTag:tag(model, knocker) end) end
	local f = unitFlat(dir, Vector3.new(1, 0, 0))
	local s = CombatUtil and CombatUtil.knockbackScale(model) or 1
	local bv = Instance.new("BodyVelocity") bv.Velocity = (f * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.4)
	return true
end
Judas.push = push


-- auto-aim: the one he points at (aim cone), else the nearest in range in any direction; only ones with safe ground behind them
local function pickAll(char, root, aim)
	local list = targets(char)
	local cands = {}
	for _, t in ipairs(list) do
		local dist = (t.root.Position - root.Position).Magnitude
		if dist <= CFG.RANGE and dist > 1 then
			local score = dist
			if aim and aim.o and aim.d then
				local to = t.root.Position - aim.o
				if to.Magnitude > 1 then
					local a = math.deg(math.acos(math.clamp(to.Unit:Dot(aim.d), -1, 1)))
					if a <= CFG.AIM_CONE then score = a - 1000 end -- anything under the aim comes first
				end
			end
			table.insert(cands, { t = t, score = score })
		end
	end
	table.sort(cands, function(a, b) return a.score < b.score end)
	return cands
end
local function pick(char, root, aim)
	local cands = pickAll(char, root, aim)
	if #cands == 0 then return nil, "No target in range!" end
	for _, c in ipairs(cands) do
		if spotBehind(char, c.t.root) then return c.t end
	end
	return nil, "No safe spot behind them!"
end
Judas.pick = pick

-- ===== the coin =====
local function assets() return SS:FindFirstChild("SOPJudasAssets") end
local function face(part, normal)
	local g = Instance.new("SurfaceGui") g.Name = "Face30" g.Face = normal g.LightInfluence = 0.6 g.CanvasSize = Vector2.new(200, 200)
	local l = Instance.new("TextLabel") l.Size = UDim2.fromScale(1, 1) l.BackgroundTransparency = 1 l.Font = Enum.Font.FredokaOne
	l.Text = "30" l.TextScaled = true l.TextColor3 = GOLD_DK l.TextStrokeColor3 = GOLD_HI l.TextStrokeTransparency = 0.2 l.Parent = g
	g.Parent = part
end
local function makeCoin(big)
	local a = assets()
	local tpl = a and a:FindFirstChild(big and "Coin30" or "CoinSmall")
	local c
	if tpl and tpl:IsA("BasePart") then
		c = tpl:Clone()
	else
		c = Instance.new("Part")
		c.Shape = Enum.PartType.Cylinder
		local d = big and CFG.COIN_D or 0.55
		c.Size = Vector3.new(d * 0.14, d, d)
		c.Color = GOLD c.Material = Enum.Material.Metal c.Reflectance = 0.25
		if big then face(c, Enum.NormalId.Right) face(c, Enum.NormalId.Left) end
	end
	c.Name = big and "JudasCoin30" or "JudasCoinSmall"
	-- v531: the avatar's coin mesh has its "30" face on local Z; the built disc on local X. zfix() turns X-normal poses into Z-normal ones.
	c:SetAttribute("ZFace", tpl ~= nil and tpl:IsA("BasePart"))
	c.Anchored = true c.CanCollide = false c.CanTouch = false c.CanQuery = false c.CastShadow = false
	return c
end
Judas.makeCoin = makeCoin
local ZFIX = CFrame.Angles(0, math.rad(90), 0)
local function zfix(c, cf) if c:GetAttribute("ZFace") then return cf * ZFIX end return cf end
local function backCoin(char)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and string.find(d.Name, "Coin", 1, true) and d.Transparency < 1 then return d end
	end
	return nil
end
local function goldBurst(pos)
	local a = anchored("JudasGoldBurst", Vector3.new(1, 1, 1), CFrame.new(pos), GOLD, Enum.Material.SmoothPlastic, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.spark e.Color = ColorSequence.new(GOLD_HI, GOLD) e.LightEmission = 1
	e.Size = NumberSequence.new(0.6, 0) e.Lifetime = NumberRange.new(0.25, 0.5) e.Speed = NumberRange.new(10, 20) e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0 e.Drag = 3 e.Parent = a e:Emit(26)
	local l = Instance.new("PointLight") l.Color = GOLD_HI l.Range = 14 l.Brightness = 4 l.Parent = a
	TweenService:Create(l, TweenInfo.new(0.35), { Brightness = 0 }):Play()
	local f = anchored("JudasGoldFlash", Vector3.new(1.2, 1.2, 1.2), CFrame.new(pos), GOLD_HI, Enum.Material.Neon, 0.2, Enum.PartType.Ball)
	TweenService:Create(f, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(5, 5, 5), Transparency = 1 }):Play()
	Debris:AddItem(f, 0.3) Debris:AddItem(a, 0.8)
end
local function goldMark(model, t)
	local h = Instance.new("Highlight") h.Name = "JudasMark" h.FillColor = GOLD h.FillTransparency = 0.55 h.OutlineColor = GOLD_HI h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded h.Adornee = model h.Parent = fxFolder
	TweenService:Create(h, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	Debris:AddItem(h, t + 0.1)
end
-- the little pile of gold coins left where he stood: they spill out, lie flat on the ground, then fade
local function coinPile(char, pos)
	local rp = params(char, nil)
	local hit = Workspace:Raycast(pos, Vector3.new(0, -10, 0), rp)
	local g = hit and hit.Position or (pos - Vector3.new(0, 3, 0))
	for i = 1, CFG.PILE do
		local c = makeCoin(false)
		local a = (i / CFG.PILE) * math.pi * 2 + math.random() * 0.6
		local r = 0.6 + math.random() * 2.2
		local fin = g + Vector3.new(math.cos(a) * r, 0.04 + i * 0.012, math.sin(a) * r)
		c.CFrame = zfix(c, CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0))
		c.Parent = fxFolder
		TweenService:Create(c, TweenInfo.new(0.28 + math.random() * 0.12, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = zfix(c, CFrame.new(fin) * CFrame.Angles(0, a, math.rad(90))) }):Play()
		task.delay(CFG.PILE_LIFE + i * 0.04, function() if c.Parent then TweenService:Create(c, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end)
		Debris:AddItem(c, CFG.PILE_LIFE + 0.6 + i * 0.04)
	end
	local s = anchored("JudasPileGlint", Vector3.new(1, 1, 1), CFrame.new(g + Vector3.new(0, 0.4, 0)), GOLD, Enum.Material.SmoothPlastic, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.spark e.Color = ColorSequence.new(GOLD_HI) e.LightEmission = 1
	e.Size = NumberSequence.new(0.35, 0) e.Lifetime = NumberRange.new(0.3, 0.6) e.Speed = NumberRange.new(0.5, 2) e.SpreadAngle = Vector2.new(180, 30)
	e.Rate = 6 e.Parent = s
	Debris:AddItem(s, CFG.PILE_LIFE)
end
Judas.coinPile = coinPile
local function handPos(char, root)
	local arm = char:FindFirstChild("Right Arm") or char:FindFirstChild("RightHand")
	if arm and arm:IsA("BasePart") then return (arm.CFrame * CFrame.new(0, -arm.Size.Y * 0.5, 0)).Position end
	return root.Position + root.CFrame.RightVector * 1.5
end
-- the throw: the coin homes onto the target's body every frame (it cannot miss); returns true when it lands on them
local function throwCoin(player, char, root, t)
	local coin = makeCoin(true)
	local p0 = handPos(char, root)
	coin.CFrame = CFrame.new(p0)
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.6, 0) a0.Parent = coin
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.6, 0) a1.Parent = coin
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Color = ColorSequence.new(GOLD_HI, GOLD) tr.LightEmission = 0.9
	tr.Transparency = NumberSequence.new(0.1, 1) tr.Lifetime = 0.22 tr.FaceCamera = true tr.Parent = coin
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.spark e.Color = ColorSequence.new(GOLD_HI, GOLD) e.LightEmission = 1
	e.Size = NumberSequence.new(0.45, 0) e.Lifetime = NumberRange.new(0.15, 0.3) e.Rate = 50 e.Speed = NumberRange.new(1, 3) e.SpreadAngle = Vector2.new(180, 180) e.Parent = coin
	local gl = Instance.new("PointLight") gl.Color = GOLD_HI gl.Range = 9 gl.Brightness = 2.5 gl.Parent = coin
	coin.Parent = fxFolder
	Judas.lastCoin = coin
	local dist0 = (t.root.Position - p0).Magnitude
	local T = math.max(CFG.COIN_TMIN, dist0 / CFG.COIN_SPEED)
	local arcH = math.min(CFG.COIN_ARC_MAX, dist0 * CFG.COIN_ARC)
	local t0 = now()
	local landed = false
	while true do
		RunService.Heartbeat:Wait()
		local th = t.model.Parent and t.model:FindFirstChildOfClass("Humanoid")
		if not t.root.Parent or not t.model.Parent or not th or th.Health <= 0 then break end
		local u = math.min(1, (now() - t0) / T)
		local goal = t.root.Position + Vector3.new(0, 0.4, 0)
		local p = p0:Lerp(goal, u) + Vector3.new(0, math.sin(u * math.pi) * arcH, 0)
		local dir = goal - p
		local spin = CFrame.Angles(0, 0, (now() - t0) * 28)
		coin.CFrame = zfix(coin, (dir.Magnitude > 0.05 and CFrame.lookAt(p, goal) or CFrame.new(p)) * CFrame.Angles(0, math.rad(90), 0) * spin)
		if u >= 1 then landed = true break end
	end
	-- land: the coin pings off them and drops spinning
	local at = coin.Position
	tr.Enabled = false e.Enabled = false
	if landed then
		goldBurst(at)
		soundAt(t.root, SND.coins, 1.0, 1.25)
	end
	TweenService:Create(coin, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = zfix(coin, CFrame.new(at - Vector3.new(0, 2.6, 0)) * CFrame.Angles(math.rad(90), 0, math.rad(200))), Transparency = 1 }):Play()
	Debris:AddItem(coin, 0.55)
	return landed
end
Judas.throwCoin = throwCoin

-- ===== the aura (whenever he wears the Judas avatar) =====
local function addAura(char)
	if not char or not char.Parent or char:GetAttribute("BlessingAvatar") ~= KIT then return end
	local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
	if not torso or torso:FindFirstChild("JudasAura") then return end
	local at = Instance.new("Attachment") at.Name = "JudasAura" at.Parent = torso
	local g = Instance.new("ParticleEmitter") g.Name = "JudasGlint" g.Texture = TEX.spark g.Color = ColorSequence.new(GOLD_HI, GOLD) g.LightEmission = 1
	g.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 0) })
	g.Lifetime = NumberRange.new(0.8, 1.4) g.Rate = 5 g.Speed = NumberRange.new(0.3, 1) g.SpreadAngle = Vector2.new(180, 180)
	g.Acceleration = Vector3.new(0, 0.8, 0) g.Shape = Enum.ParticleEmitterShape.Box g.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume g.Parent = at
	local w = Instance.new("ParticleEmitter") w.Name = "JudasWisp" w.Texture = TEX.smoke w.Color = ColorSequence.new(VIOLET, SHADOW) w.LightEmission = 0.2
	w.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.6) })
	w.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.75), NumberSequenceKeypoint.new(1, 1) })
	w.Lifetime = NumberRange.new(1.2, 1.8) w.Rate = 4 w.Speed = NumberRange.new(0.2, 0.6) w.SpreadAngle = Vector2.new(180, 180)
	w.RotSpeed = NumberRange.new(-40, 40) w.Acceleration = Vector3.new(0, 0.6, 0) w.Parent = at
	-- (feet: a slow violet shadow pooling under him)
	local root = char:FindFirstChild("HumanoidRootPart")
	if root then
		local ft = Instance.new("Attachment") ft.Name = "JudasAuraFeet" ft.Position = Vector3.new(0, -2.8, 0) ft.Parent = root
		local f = Instance.new("ParticleEmitter") f.Name = "JudasShadowPool" f.Texture = TEX.smoke f.Color = ColorSequence.new(SHADOW) f.LightEmission = 0
		f.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.4) })
		f.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.8), NumberSequenceKeypoint.new(1, 1) })
		f.Lifetime = NumberRange.new(1, 1.5) f.Rate = 3 f.Speed = NumberRange.new(0.1, 0.4) f.SpreadAngle = Vector2.new(180, 0)
		f.EmissionDirection = Enum.NormalId.Top f.Parent = ft
	end
end
Judas.addAura = addAura

local function still(player, char)
	return alive(player, char) ~= nil and not frozen(char) and player:GetAttribute("InRound") == true and not player:GetAttribute("RoundFrozen")
		and KitManager:getKitName(player) == KIT
end
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) or busy[player] then return end
	if (readyAt[player] or 0) > now() then return end
	local a = aimOf[player]
	local aim = (a and now() - a.t <= CFG.AIM_FRESH) and a or nil
	local t, why = pick(char, root, aim)
	if not t then fail(player, why or "No target in range!") return end
	readyAt[player] = now() + CFG.COOLDOWN
	busy[player] = true
	sendCooldown(player, CFG.COOLDOWN)
	Judas.lastTarget = t.model
	local bc = backCoin(char)
	local ok, err = pcall(function()
		-- 1) pluck the coin off his back and flick it
		local sigTr = playAnim(hum, ANIM.cloak, 0.04, N11A and 1 or 1.4)
		soundAt(root, SND.cloth, 0.7, 1.1)
		-- v531: grab - the back coin moves into his right hand (0.36 s of the clip at x1.4), thrown at the release
		local handCoin
		task.wait(0.26)
		if bc and bc.Parent then
			bc.Transparency = 1
			local arm = char:FindFirstChild("Right Arm")
			if arm then
				handCoin = makeCoin(true)
				handCoin.Name = "JudasHandCoin" handCoin.Anchored = false handCoin.Massless = true
				handCoin.CFrame = zfix(handCoin, arm.CFrame * CFrame.new(0, -1.05, -0.15))
				local w = Instance.new("Weld") w.Part0 = arm w.Part1 = handCoin w.C0 = arm.CFrame:ToObjectSpace(handCoin.CFrame) w.Parent = handCoin
				handCoin.Parent = char
				Debris:AddItem(handCoin, 2)
			end
		end
		task.wait(math.max(0, CFG.WINDUP - 0.26))
		if handCoin then handCoin:Destroy() handCoin = nil end
		if not still(player, char) then
			readyAt[player] = nil
			if bc and bc.Parent then bc.Transparency = 0 end
			fail(player, "Interrupted!") return
		end
		if bc and bc.Parent then bc.Transparency = 1 end
		soundAt(root, SND.swing, 0.6, 1.5)
		pcall(function() jEvent:FireAllClients("throw", player, root.Position, t.model) end)
		local landed = throwCoin(player, char, root, t)
		if not landed then fail(player, "No target in range!") readyAt[player] = nil return end
		if not still(player, char) then return end
		goldMark(t.model, 0.6)
		-- 2) vanish: a pile of small gold coins where he stood, violet-gold smoke, step out right behind them
		local cf = spotBehind(char, t.root)
		if not cf then readyAt[player] = nil fail(player, "No safe spot behind them!") return end -- (assistant, Oct 31 sweep) refunded, as the owner's v60 rule says ("no ground near the target = fails, cooldown refunded"); before, the button showed ready while the server kept it locked for 14 s
		local p0 = root.Position
		coinPile(char, p0)
		afterimage(char)
		smoke(p0, 22, 4, 0.8, SHADOW, 7)
		shadowBurst(p0)
		soundAt(root, SND.coins, 0.9, 0.9)
		pcall(function() jEvent:FireAllClients("cloak", player, p0, t.model) end)
		root.AssemblyLinearVelocity = Vector3.new()
		root.CFrame = cf
		smoke(cf.Position, 18, 3.5, 0.7, SHADOW, 5)
		shadowBurst(cf.Position)
		goldBurst(cf.Position + Vector3.new(0, 1, 0))
		soundAt(root, SND.swoosh, 0.9, 1.1)
		pcall(function() jEvent:FireAllClients("arrive", player, cf.Position, t.model) end)
		-- 3) the backstab
		if sigTr then pcall(function() sigTr:Stop(0.05) end) end
		playAnim(hum, ANIM.stab, 0.03)
		task.wait(CFG.STAB_DELAY)
		if not still(player, char) or not t.root.Parent then return end
		local look = unitFlat(t.root.Position - root.Position, cf.LookVector)
		slash(CFrame.lookAt(root.Position, root.Position + look))
		soundAt(t.root, SND.stab, 1.0, 0.95)
		if (t.root.Position - root.Position).Magnitude <= 9 and not protected(t.model) then
			-- Nov 9 2026 (the owner: "For Judas, remove his Knockbac when he uses his ability I don't want that"): no shove any more -
			-- the backstab keeps its slash, sound, mark and kill-credit tag, but pushes nobody (was push(t.root, look, CFG.POWER, CFG.LIFT, char)).
			if KnockTag and CombatUtil and not CombatUtil.isSelfKnock(t.model, char) then pcall(function() KnockTag:tag(t.model, char) end) end
			-- Nov 10 2026 balance (the owner 2:28 PM, damage %): the backstab still pushes nobody, but it adds CFG.STAB_PCT % (10) to them
			if CombatUtil and CombatUtil.dmgAdd and (tonumber(CFG.STAB_PCT) or 0) > 0 and not CombatUtil.isSelfKnock(t.model, char) then pcall(CombatUtil.dmgAdd, t.model, CFG.STAB_PCT) end
			Judas.lastHit = t.model
			pcall(function() jEvent:FireAllClients("stab", player, t.root.Position, t.model) end)
		end
	end)
	if not ok then warn("[JudasServer] " .. tostring(err)) end
	if bc and bc.Parent then
		-- v531: the 30 coin is back on his back when the blessing is ready again (refund/fail = right away)
		local back = math.max(0.4, (readyAt[player] or 0) - now())
		task.delay(back, function()
			if bc.Parent and bc.Transparency >= 1 then
				bc.Transparency = 0
				pcall(function() goldBurst(bc.Position) end)
			end
		end)
	end
	busy[player] = nil
end
Judas.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "JudasPress", 8, 1) then return end -- (assistant, Nov 10 code health) same limit as Flash / Kangaroo / Swimmer
		task.spawn(press, player)
	end)
end
jEvent.OnServerEvent:Connect(function(player, what, o, d)
	if not AntiCheat:isSane(player) or not AntiCheat:rateLimit(player, "JudasAim", 30, 1) then return end -- v571 (Gritz): same checks as the other ability remotes
	if what == "aim" and typeof(o) == "Vector3" and typeof(d) == "Vector3" and o.X == o.X and d.X == d.X and d.Magnitude > 0.1 and d.Magnitude < 2 then -- (assistant, Nov 10 code health) < 2: an inf direction made NaN aim (the client sends a unit vector)
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r and (o - r.Position).Magnitude < 60 then aimOf[player] = { o = o, d = d.Unit, t = now() } end
	end
end)
Players.PlayerRemoving:Connect(function(p) busy[p] = nil readyAt[p] = nil aimOf[p] = nil end)
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then readyAt[player] = nil end end)
	local function onChar(c)
		task.delay(0.5, function() pcall(addAura, c) end)
		task.delay(2, function() pcall(addAura, c) end)
	end
	player.CharacterAdded:Connect(onChar)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() task.delay(1, function() pcall(addAura, player.Character) end) end)
	if player.Character then onChar(player.Character) end
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
print("[JudasServer] Ready (v527 Thirty Pieces)")
