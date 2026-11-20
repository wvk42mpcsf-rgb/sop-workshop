-- FlashServer (assistant, SOP Test): FLASH's blessing "Lightning Dash".
-- v918 (the owner, Nov 9 2026 12:44 PM: "She isn't supposed to be invisible or nun it's just a dash no cloak" ... "make it a lil more
-- than 1 pillar gap js to make sure they don't fall while dashing and also don't make her faster after using the ability she should
-- js naturally be fast only her ability is dash"; 12:45 PM: "Also lighting bolt vfx when it happens a big thunderstorms lighting vfx"):
--   Press (Q / Y / the BLESSING button): a BIG thunderstorm lightning strike cracks down out of the sky onto the spot she leaves
--   (tall jagged bolt + flickers, a sky flash, ground flash, cracks, thunder) and she DASHES flat the way she is steering (her move
--   direction; where she faces with no input; the camera does not matter), CFG.DIST studs at CFG.SPEED with no gravity, a short
--   hang, then a clean stop that keeps a little speed. Works in the air. No invisibility, no speed boost, no push, no aim assist.
--   The dash itself runs on her own client (FlashClient "dashgo") so it is instant and exact. Cooldown 16 s from the press.
--   Her speed is her passive: KitManager Flash walkSpeedBonus 9 (walk 25 vs 16 default), unchanged.
--   (v527-v917 "Lightning Cloak" (invisible 5 s + 1.5x speed) removed; the v513-v526 camera Lightning Dash is in
--   ServerStorage.SOPv527_Removed.FlashServer_v526.)
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "lightningdash" has no entry there). FlashEvent: "dashgo"/"dashstop" to her
-- client, "dash" to all (BlessingSignatureFX afterimages), client -> server "dashend" (her landing point, for the streak + spark).
-- Numbers: ReplicatedStorage.KitAbilities.Flash (cooldown, distance, speed).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Flash"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
local DEF = KitAbilities[KIT] or {}
local CFG = {
	-- v918: the DASH. DIST = how far one dash carries her flat (the edge-to-edge gap between neighbouring pillars x ~1.3, so a dash
	-- from a pillar's edge lands well onto the next one and never reaches the one after), SPEED studs/s while dashing, HANG = a short
	-- float at the end (no gravity), KEEP = the little speed she keeps when it lets go (under her walk speed, so no boost).
	COOLDOWN = DEF.cooldown or 16, DIST = DEF.distance or 52, SPEED = DEF.speed or 120, HANG = 0.1, KEEP = 14,
	SKY = 150,
}
local SND = { zap = "rbxassetid://9125980435", crack = "rbxassetid://9117982785", whoosh = "rbxassetid://9126229490", thunder = "rbxassetid://9114277757" } -- (thunder: the lab thunder already used in the place)
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds" }
local VOLT = Color3.fromRGB(255, 225, 0)
local WHITE = Color3.fromRGB(255, 255, 230)
local RED = Color3.fromRGB(235, 30, 20)
local CYAN = Color3.fromRGB(255, 200, 0) -- (v527: the bolt helpers' glow is saturated yellow now - the owner "stronger and more saturated")
local ORANGE = Color3.fromRGB(255, 120, 0)
local ANIM = { cast = "rbxassetid://113470000307414" } -- v529: the oct28 Flash avatar's LIGHTNING VANISH signature (was 138452366864704) -- her own signature (the dash pose), played short as the bolt hits
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (assistant, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.cast = "rbxassetid://99467862363050" end -- plays whole at x1 (was a slice of the old clip from 0.45 s at x1.8)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local fEvent = RS:FindFirstChild("FlashEvent")
if not fEvent then fEvent = Instance.new("RemoteEvent") fEvent.Name = "FlashEvent" fEvent.Parent = RS end
local function now() return os.clock() end

local active, readyAt = {}, {}
local Flash = { active = active, readyAt = readyAt, CFG = CFG }
_G.SOPFlash = Flash
local function sendCooldown(player, s, label) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, s, true, label) end) end end
local function fail(player, msg) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart") local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local fxFolder = Workspace:FindFirstChild("FlashFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "FlashFX" fxFolder.Parent = Workspace end
local function rayParams(char)
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "SwimmerDashFX", "BerserkerRageFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	for _, m in ipairs(Workspace:GetChildren()) do if m.Name == "Skeleton" then table.insert(ex, m) end end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end

-- ===== look =====
local function anchored(name, size, cf, color, transp, shape)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = Enum.Material.Neon p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 110 s.RollOffMinDistance = 10
	s.Parent = parent s:Play() Debris:AddItem(s, 4)
end
local function sparks(pos, n, speed)
	local a = anchored("FlashSpark", Vector3.new(1, 1, 1), CFrame.new(pos), VOLT, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.spark e.Color = ColorSequence.new(WHITE, VOLT) e.LightEmission = 1
	e.Size = NumberSequence.new(0.7, 0) e.Lifetime = NumberRange.new(0.2, 0.4) e.Speed = NumberRange.new(speed * 0.5, speed) e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0 e.Drag = 3 e.Parent = a e:Emit(n)
	Debris:AddItem(a, 0.6)
end
local function ring(pos, d0, d1, t, color)
	local p = anchored("FlashRing", Vector3.new(0.25, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, 0.1, Enum.PartType.Cylinder)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
-- a jagged lightning arc from a to b: a white-hot core inside an electric-blue glow (v441: v440's yellow-on-yellow vanished on the
-- yellow pillars), 3-8 kinked segments, gone in about 0.25 s
local function bolt(a, b, color, w, life, glowC, branches)
	w = w or 0.18
	local n = math.clamp(math.floor((b - a).Magnitude / 3), 3, 9)
	local prev = a
	local kink = math.clamp(w * 12, 2.2, 5)
	life = life or (0.2 + math.random() * 0.1)
	glowC = glowC or CYAN
	for i = 1, n do
		local u = i / n
		local p = a:Lerp(b, u)
		if i < n then p = p + Vector3.new((math.random() - 0.5) * kink, (math.random() - 0.5) * kink, (math.random() - 0.5) * kink) end
		local len = (p - prev).Magnitude
		if len > 0.05 then
			local cf = CFrame.lookAt(prev, p) * CFrame.new(0, 0, -len / 2)
			local seg = anchored("FlashBolt", Vector3.new(w, w, len + w * 0.5), cf, color or WHITE, 0)
			local glow = anchored("FlashBoltGlow", Vector3.new(w * 3.6, w * 3.6, len + w), cf, glowC, 0.5)
			local t = life * (0.85 + math.random() * 0.3)
			TweenService:Create(seg, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
			TweenService:Create(glow, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
			Debris:AddItem(seg, t + 0.05) Debris:AddItem(glow, t + 0.05)
			-- a fork off this kink
			if branches and branches > 0 and i < n and math.random() < 0.55 then
				local dirB = (p - prev).Unit + Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5) * 1.6
				bolt(p, p + dirB.Unit * (2.5 + math.random() * 4), color, w * 0.55, life * 0.7, glowC, branches - 1)
			end
		end
		prev = p
	end
end
Flash.bolt = bolt
-- a solid white-blue streak along the path he just covered (reads as one bright line across the gap)
local function streak(a, b)
	local len = (b - a).Magnitude
	if len < 0.1 then return end
	local cf = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2)
	local core = anchored("FlashStreak", Vector3.new(0.8, 0.8, len + 0.6), cf, WHITE, 0)
	local glow = anchored("FlashStreakGlow", Vector3.new(3.2, 3.2, len + 1.2), cf, CYAN, 0.55)
	TweenService:Create(core, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(0.1, 0.1, len + 0.6) }):Play()
	TweenService:Create(glow, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(0.6, 0.6, len + 1.2) }):Play()
	Debris:AddItem(core, 0.65) Debris:AddItem(glow, 0.65)
end
local function afterimage(char)
	-- (VFX pass, task 1bcaddee: the owner 1:36 PM "Improve visuals for Flash") every body part, R6 or R15 (the old list only knew the
	-- R6 names, so a normal R15 avatar left no afterimage at all): a bright electric silhouette that fades yellow -> cyan
	for _, p in ipairs(char:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.9 then
			local g = anchored("FlashGhost", p.Size * 1.08, p.CFrame, VOLT, 0.12)
			TweenService:Create(g, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Color = CYAN, Size = p.Size * 1.25 }):Play()
			Debris:AddItem(g, 0.6)
		end
	end
end
local function scorch(pos)
	local s = anchored("FlashScorch", Vector3.new(0.12, 11, 11), CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(30, 30, 40), 0.25, Enum.PartType.Cylinder)
	s.Material = Enum.Material.SmoothPlastic
	TweenService:Create(s, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(s, 1.7)
end
local function glowFlash(pos)
	local a = anchored("FlashGlowBall", Vector3.new(5, 5, 5), CFrame.new(pos), WHITE, 0.45, Enum.PartType.Ball)
	local l = Instance.new("PointLight") l.Color = CYAN l.Range = 34 l.Brightness = 8 l.Parent = a
	TweenService:Create(a, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.new(11, 11, 11) }):Play()
	TweenService:Create(l, TweenInfo.new(0.3), { Brightness = 0 }):Play()
	Debris:AddItem(a, 0.35)
end

local function dome(pos, d1, color, t)
	local a = anchored("FlashDome", Vector3.new(3, 3, 3), CFrame.new(pos), color, 0.35, Enum.PartType.Ball)
	a.Material = Enum.Material.ForceField
	TweenService:Create(a, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d1, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(a, t + 0.05)
end
-- scorched electric cracks running out along the ground from the landing spot
local function cracks(g, n, len)
	for k = 1, n do
		local a = (k / n) * math.pi * 2 + math.random() * 0.5
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local prev = g + Vector3.new(0, 0.12, 0)
		local segs = 4
		for i = 1, segs do
			local p = g + Vector3.new(0, 0.12, 0) + d * (len * i / segs) + Vector3.new((math.random() - 0.5) * 1.6, 0, (math.random() - 0.5) * 1.6)
			local l = (p - prev).Magnitude
			local cf = CFrame.lookAt(prev, p) * CFrame.new(0, 0, -l / 2)
			local c = anchored("FlashCrack", Vector3.new(0.45 - i * 0.07, 0.1, l), cf, CYAN, 0.1)
			TweenService:Create(c, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Color = VOLT }):Play()
			Debris:AddItem(c, 1.15)
			prev = p
		end
	end
end
local function playAnim(hum, id, fade, speed)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a) tr.Priority = Enum.AnimationPriority.Action tr.Looped = false tr:Play(fade or 0.05, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end
local function groundUnder(char, root)
	local ok, hit = pcall(function() return Workspace:Raycast(root.Position, Vector3.new(0, -12, 0), rayParams(char)) end)
	if ok and hit then return hit.Position, true end
	return root.Position - Vector3.new(0, 3, 0), false
end
-- v918 storm cloud: a dark thundercloud blooms where the bolt comes out of the sky, lit from inside by the flash, gone in ~0.55 s
-- (world-space parts, so nobody's screen is whited out)
local function skyFlash(pos)
	for k = 1, 6 do
		local a = (k / 6) * math.pi * 2 + math.random() * 0.6
		local off = Vector3.new(math.cos(a) * (6 + math.random() * 8), (math.random() - 0.5) * 5, math.sin(a) * (6 + math.random() * 8))
		local d0 = 16 + math.random() * 10
		local p = anchored("FlashCloud", Vector3.new(d0, d0, d0), CFrame.new(pos + off), Color3.fromRGB(72, 80, 104), 0.3, Enum.PartType.Ball)
		p.Material = Enum.Material.SmoothPlastic
		TweenService:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(d0, d0, d0) * 1.35 }):Play()
		Debris:AddItem(p, 0.6)
	end
	local core = anchored("FlashCloudFlash", Vector3.new(14, 14, 14), CFrame.new(pos + Vector3.new(0, -3, 0)), Color3.fromRGB(235, 240, 255), 0.25, Enum.PartType.Ball)
	local l = Instance.new("PointLight") l.Color = Color3.fromRGB(220, 230, 255) l.Range = 60 l.Brightness = 10 l.Parent = core
	TweenService:Create(core, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.new(26, 26, 26) }):Play()
	TweenService:Create(l, TweenInfo.new(0.35), { Brightness = 0 }):Play()
	Debris:AddItem(core, 0.4)
end
-- the strike: small = the spark where she lands; big = v918 THUNDERSTORM strike where she dashes from: a thick tall jagged bolt
-- from high in the sky (white-hot core, saturated yellow glow, forks), two flickers, a sky flash, ground flash, cracks, thunder.
-- All of it is gone in about 0.5 s (the scorch mark fades a bit after).
local function strike(char, root, small, at)
	local g = at or groundUnder(char, root)
	local top = g + Vector3.new((math.random() - 0.5) * 12, small and 26 or CFG.SKY, (math.random() - 0.5) * 12)
	bolt(top, g + Vector3.new(0, 0.3, 0), WHITE, small and 0.3 or 2.4, small and 0.18 or 0.5, VOLT, small and 1 or 4)
	if not small then
		task.delay(0.06, function() bolt(top + Vector3.new(3, 0, -3), g + Vector3.new(0, 0.3, 0), WHITE, 1.4, 0.32, ORANGE, 3) end)
		task.delay(0.14, function() bolt(top + Vector3.new(-3, 0, 2), g + Vector3.new(0, 0.3, 0), WHITE, 0.8, 0.3, VOLT, 2) end)
		skyFlash(top + Vector3.new(0, 6, 0))
		cracks(g, 8, 8)
		scorch(g)
		ring(g + Vector3.new(0, 0.15, 0), 2, 24, 0.45, VOLT)
		ring(g + Vector3.new(0, 0.25, 0), 1, 15, 0.35, WHITE)
		soundAt(root, SND.crack, 0.9, 1.05)
		soundAt(root, SND.thunder, 0.75, 1)
	else
		ring(g + Vector3.new(0, 0.15, 0), 1, 9, 0.3, VOLT)
	end
	glowFlash(g + Vector3.new(0, 2.5, 0))
	sparks(g + Vector3.new(0, 1, 0), small and 14 or 34, small and 14 or 24)
	soundAt(root, SND.zap, small and 0.5 or 0.8, small and 1.3 or 1)
	return g
end
Flash.strike = strike

local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	if r.char and r.char.Parent then r.char:SetAttribute("FlashDashing", nil) end
	if why ~= "time" and why ~= "landed" and player.Parent then pcall(function() fEvent:FireClient(player, "dashstop", player) end) end
end
Flash.stop = stop

local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) or root.Anchored then return end
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left) return end
	if active[player] then return end
	readyAt[player] = now() + CFG.COOLDOWN
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, CFG.COOLDOWN) end) end -- normal cast message: counts down from the press
	local r = { player = player, char = char, root = root, hum = hum, t0 = now(), from = root.Position }
	active[player] = r
	Flash.last = r
	char:SetAttribute("FlashDashing", true)
	-- the dash goes first (her client moves her at once), the storm lands on the spot she leaves
	pcall(function() fEvent:FireClient(player, "dashgo", player, CFG.DIST, CFG.SPEED, CFG.KEEP, CFG.HANG) end)
	pcall(function() fEvent:FireAllClients("dash", player, root.Position) end) -- (BlessingSignatureFX: lightning afterimages)
	do -- her own signature (the dash pose), played short
		local tr = playAnim(hum, ANIM.cast, 0.05, N11A and 1 or 1.8)
		if tr and not N11A then pcall(function() tr.TimePosition = 0.45 end) end
	end
	local g, onGround = groundUnder(char, root)
	-- v923 THUNDERSTRIKE: every client draws the strike itself (FlashClient "storm": thick flickering bolt + forks, flashes, rings,
	-- cracks, sparks, thunder) so it is smooth everywhere and nothing replicates; the old server-built thin bolt (strike()) is unused
	pcall(function() fEvent:FireAllClients("storm", player, onGround and g or (root.Position - Vector3.new(0, 3, 0))) end)
	pcall(afterimage, char)
	task.delay(CFG.DIST / CFG.SPEED + CFG.HANG + 0.6, function() if active[player] == r then stop(player, "time") end end)
end
Flash.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "FlashDash", 8, 1) then return end
		task.spawn(function()
			local ok, err = pcall(press, player)
			if not ok then warn("[FlashServer] " .. tostring(err)) pcall(stop, player, "error") end
		end)
	end)
end
-- her client says where the dash ended: a bright streak along the path + a small spark strike where she lands (looks only)
fEvent.OnServerEvent:Connect(function(player, what, endPos)
	if what ~= "dashend" then return end
	local r = active[player]
	if not r or typeof(endPos) ~= "Vector3" or endPos.X ~= endPos.X or endPos.Y ~= endPos.Y or endPos.Z ~= endPos.Z then return end
	if (endPos - r.from).Magnitude > CFG.DIST + 30 then stop(player, "landed") return end
	stop(player, "landed")
	-- v923: the crackle along the path + the landing bolt / spark burst, drawn on every client (FlashClient "stormland")
	local landAt = nil
	if r.root and r.root.Parent then
		local ok, hit = pcall(function() return Workspace:Raycast(endPos, Vector3.new(0, -8, 0), rayParams(r.char)) end)
		if ok and hit then landAt = hit.Position end
	end
	pcall(function() fEvent:FireAllClients("stormland", player, r.from, endPos, landAt) end)
end)
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then stop(player, "round") readyAt[player] = nil end end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function() if player:GetAttribute("RoundFrozen") then stop(player, "frozen") end end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
	player.CharacterAdded:Connect(function(c) local h = c:WaitForChild("Humanoid", 10) if h then h.Died:Connect(function() stop(player, "died") end) end end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player) stop(player, "left") readyAt[player] = nil end)
print("[FlashServer] Ready (v923 Lightning Dash + thunderstrike)")
