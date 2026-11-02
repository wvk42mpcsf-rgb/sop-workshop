-- JudasServer (Tab, SOP Test, Oct 23 2026, nextpass task ee7ad545): JUDAS's blessing "Betrayal", rebuilt.
-- Before: teleport behind a player within 60 studs. Spawn pillars are ~88 apart, so it almost never had a target, and the look
-- was two smoke puffs. Now (Q / Y / the BLESSING button, 14 s): he marks the player he's aiming at (up to 115 studs: the next
-- pillar), throws down his thirty pieces of silver, melts into shadow (a dark afterimage is left where he stood), steps out of the
-- shadows right behind them and BACKSTABS: a crimson slash that shoves them forward, off their pillar if they're near the edge.
-- Target: the player/bot nearest your aim (mouse on PC, screen centre on phone/console, within 14 degrees), else the nearest one
-- within 40 degrees of where you look; players and bots, never a shielded one. Behind them must be solid ground (the old rule:
-- straight behind, then a little to the side); no ground anywhere = "No safe spot!" and no cooldown spent.
-- Hooks: UseKitAbility beside KitAbilityHandler (its kind "betrayal" has no entry there). The aim ray comes from JudasClient.
-- ROLLBACK: disable this script + JudasClient, restore KitAbilities from ServerStorage.SOPjudas_Removed (kind back to "judas").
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
	COOLDOWN = DEF.cooldown or 14, RANGE = DEF.radius or 115, AIM_CONE = 14, LOOK_CONE = 40, AIM_FRESH = 1.5,
	MARK = 0.3, STAB_DELAY = 0.14, POWER = 58, LIFT = 0.38,
	DISTS = { 3.5, 3, 2.5, 2, 1.5 }, BEHIND = { 0, 30, -30, 60, -60 }, SIDE = { 90, -90, 120, -120, 150, -150, 180 },
}
local ANIM = { cloak = "rbxassetid://91267979131896", stab = "rbxassetid://108750556547324" }
local SND = { swoosh = "rbxassetid://9116412767", cloth = "rbxassetid://9113840530", coins = "rbxassetid://9113849492", stab = "rbxassetid://9119746598", swing = "rbxassetid://9120742729", rumble = "rbxassetid://9118749929" }
local TEX = { smoke = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local SHADOW = Color3.fromRGB(40, 16, 52)
local VIOLET = Color3.fromRGB(120, 40, 160)
local CRIMSON = Color3.fromRGB(210, 24, 48)
local SILVER = Color3.fromRGB(215, 220, 230)
local BLOOD = Color3.fromRGB(150, 0, 22) -- v437: the slash in plain CRIMSON neon glowed white on the real client

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local jEvent = RS:FindFirstChild("JudasEvent")
if not jEvent then jEvent = Instance.new("RemoteEvent") jEvent.Name = "JudasEvent" jEvent.Parent = RS end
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
local function pick(char, root, aim)
	local best, bestA
	local list = targets(char)
	-- 1) along the aim ray (camera origin + direction)
	if aim and aim.o and aim.d then
		for _, t in ipairs(list) do
			local to = t.root.Position - aim.o
			local dist = (t.root.Position - root.Position).Magnitude
			if dist <= CFG.RANGE and to.Magnitude > 1 then
				local a = math.deg(math.acos(math.clamp(to.Unit:Dot(aim.d), -1, 1)))
				if a <= CFG.AIM_CONE and (not bestA or a < bestA) then best, bestA = t, a end
			end
		end
		if best then return best end
	end
	-- 2) the nearest one roughly where he's looking
	local look = aim and aim.d and unitFlat(aim.d, root.CFrame.LookVector) or unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
	local bd
	for _, t in ipairs(list) do
		local d = flat(t.root.Position - root.Position)
		local dist = (t.root.Position - root.Position).Magnitude
		if dist <= CFG.RANGE and d.Magnitude > 0.5 then
			local a = math.deg(math.acos(math.clamp(d.Unit:Dot(look), -1, 1)))
			if a <= CFG.LOOK_CONE and (not bd or dist < bd) then best, bd = t, dist end
		end
	end
	return best
end
Judas.pick = pick

-- the spot right behind the target, on solid ground at their height (the old KitAbilityHandler rule)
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
-- thirty pieces of silver: a spray of spinning coins that bounce off the ground and fade
local function coins(pos, n)
	for i = 1, n do
		local c = anchored("JudasCoin", Vector3.new(0.18, 0.75, 0.75), CFrame.new(pos + Vector3.new(0, 1.5, 0)), SILVER, Enum.Material.Metal, 0, Enum.PartType.Cylinder)
		c.Reflectance = 0.35
		local a = math.random() * math.pi * 2
		local r = 3 + math.random() * 5
		local up = 2 + math.random() * 3
		local mid = pos + Vector3.new(math.cos(a) * r * 0.5, 1.5 + up, math.sin(a) * r * 0.5)
		local fin = pos + Vector3.new(math.cos(a) * r, -2.7, math.sin(a) * r)
		local spin = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		TweenService:Create(c, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(mid) * spin }):Play()
		task.delay(0.22, function()
			if c.Parent then TweenService:Create(c, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(fin) * CFrame.Angles(0, a, math.rad(90)) }):Play() end
		end)
		task.delay(0.9 + i * 0.02, function() if c.Parent then TweenService:Create(c, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end)
		Debris:AddItem(c, 1.6 + i * 0.02)
	end
end
-- the shadow he leaves behind: dark violet copies of his body parts that drift back and fade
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
	local t = pick(char, root, aim)
	if not t then fail(player, "No target in range!") return end
	if not spotBehind(char, t.root) then fail(player, "No safe spot behind them!") return end
	readyAt[player] = now() + CFG.COOLDOWN
	busy[player] = true
	sendCooldown(player, CFG.COOLDOWN) -- v498 (the owner 9:57 AM Oct 25, bug 2): the button counts the seconds down (was "STAB" for the whole cooldown)
	local ok, err = pcall(function()
		-- 1) mark + cloak: coins thrown down, he sinks into shadow
		mark(t.model, CFG.MARK)
		playAnim(hum, ANIM.cloak, 0.04)
		local p0 = root.Position
		coins(p0 - Vector3.new(0, 1.5, 0), 14)
		smoke(p0, 22, 4, 0.8, SHADOW, 7)
		shadowBurst(p0)
		soundAt(root, SND.coins, 0.9, 1)
		soundAt(root, SND.cloth, 0.8, 0.8)
		pcall(function() jEvent:FireAllClients("cloak", player, p0, t.model) end)
		local t0 = now()
		while now() - t0 < CFG.MARK do
			if not still(player, char) then return end
			task.wait()
		end
		-- 2) step through the shadows: afterimage here, smoke there, right behind them
		if not t.root.Parent or not t.model.Parent then return end
		local cf = spotBehind(char, t.root)
		if not cf then fail(player, "No safe spot behind them!") readyAt[player] = nil return end
		afterimage(char)
		root.AssemblyLinearVelocity = Vector3.new()
		root.CFrame = cf
		smoke(cf.Position, 18, 3.5, 0.7, SHADOW, 5)
		shadowBurst(cf.Position)
		soundAt(root, SND.swoosh, 0.9, 1.1)
		pcall(function() jEvent:FireAllClients("arrive", player, cf.Position, t.model) end)
		-- 3) the backstab
		playAnim(hum, ANIM.stab, 0.03)
		task.wait(CFG.STAB_DELAY)
		if not still(player, char) or not t.root.Parent then return end
		local look = unitFlat(t.root.Position - root.Position, cf.LookVector)
		slash(CFrame.lookAt(root.Position, root.Position + look))
		soundAt(t.root, SND.stab, 1.0, 0.95)
		soundAt(root, SND.swing, 0.7, 1.2)
		if (t.root.Position - root.Position).Magnitude <= 9 and not protected(t.model) then
			push(t.root, look, CFG.POWER, CFG.LIFT, char)
			Judas.lastHit = t.model
			pcall(function() jEvent:FireAllClients("stab", player, t.root.Position, t.model) end)
		end
	end)
	if not ok then warn("[JudasServer] " .. tostring(err)) end
	busy[player] = nil
end
Judas.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		task.spawn(press, player)
	end)
end
jEvent.OnServerEvent:Connect(function(player, what, o, d)
	if what == "aim" and typeof(o) == "Vector3" and typeof(d) == "Vector3" and o.X == o.X and d.X == d.X and d.Magnitude > 0.1 then
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r and (o - r.Position).Magnitude < 60 then aimOf[player] = { o = o, d = d.Unit, t = now() } end
	end
end)
Players.PlayerRemoving:Connect(function(p) busy[p] = nil readyAt[p] = nil aimOf[p] = nil end)
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then readyAt[player] = nil end end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
print("[JudasServer] Ready")
