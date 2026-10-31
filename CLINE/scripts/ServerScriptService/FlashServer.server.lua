-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ServerScriptService.FlashServer (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- FlashServer (Tab, SOP Test): FLASH's blessing "Lightning Cloak".
-- v527 REWORK (the owner, Oct 27 2026 10:38 PM: "her ability should pop a lighting bolt vfx and her going invis with a black lined
-- afterglow you can see and stuff and balance her ability and make it look super good with the vfx"):
--   Press (Q / Y / the BLESSING button): a LIGHTNING BOLT cracks down out of the sky onto her (white-hot core in a saturated yellow
--   glow, forks, a second and third flicker strike, ground flash, electric cracks, scorch, thunder) and she goes INVISIBLE for 5 s:
--   her body, face, name tag and every glow on her vanish, but a BLACK-LINED AFTERGLOW stays: a black outline around her and black
--   outline echoes of her body left behind as she runs (with a faint electric-yellow shimmer), so everyone can still just about
--   track her - that is the balance. While cloaked she runs 1.5x as fast. Bots lose her (like Phantom); Keyboard Warrior's key skips
--   her. When it ends (or she dies / the round ends / a morph / Chronos's freeze) she pops back with a small bolt + sparks.
--   Cooldown 16 s from the press, counting down on the button while she is cloaked.
--   (The v513-v526 Lightning Dash is kept in ServerStorage.SOPv527_Removed.FlashServer_v526.)
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "lightningcloak" has no entry there). FlashEvent: "cloak"/"uncloak" to clients
-- (FlashClient: her own screen gets a yellow edge + INVISIBLE, an FOV punch; anyone near the strike gets a white flash + shake).
-- Numbers: ReplicatedStorage.KitAbilities.Flash (cooldown, duration, speedMult).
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
	COOLDOWN = DEF.cooldown or 16, DURATION = DEF.duration or 5, SPEED_MULT = DEF.speedMult or 1.5,
	CAST = 0.12, HIDE_T = 0.985, ECHO_EVERY = 0.13, ECHO_LIFE = 0.45, ECHO_MOVE = 3, SKY = 75,
}
local SND = { zap = "rbxassetid://9125980435", crack = "rbxassetid://9117982785", whoosh = "rbxassetid://9126229490" }
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds" }
local VOLT = Color3.fromRGB(255, 225, 0)
local WHITE = Color3.fromRGB(255, 255, 230)
local RED = Color3.fromRGB(235, 30, 20)
local CYAN = Color3.fromRGB(255, 200, 0) -- (v527: the bolt helpers' glow is saturated yellow now - the owner "stronger and more saturated")
local ORANGE = Color3.fromRGB(255, 120, 0)
local INK = Color3.fromRGB(8, 8, 12)
local ANIM = { cast = "rbxassetid://113470000307414" } -- v529: the oct28 Flash avatar's LIGHTNING VANISH signature (was 138452366864704) -- her own signature (the dash pose), played short as the bolt hits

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
local auras = {}
-- ===== v527: the cloak =====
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
	if ok and hit then return hit.Position end
	return root.Position - Vector3.new(0, 3, 0)
end
-- the strike: a thick jagged bolt from the sky onto her, two more flickers, ground flash, cracks, scorch, sparks, thunder
local function strike(char, root, small)
	local g = groundUnder(char, root)
	local top = g + Vector3.new((math.random() - 0.5) * 10, small and 26 or CFG.SKY, (math.random() - 0.5) * 10)
	bolt(top, g + Vector3.new(0, 0.3, 0), WHITE, small and 0.3 or 1.15, small and 0.18 or 0.45, VOLT, small and 1 or 3) -- v534: the big sky bolt 0.6 -> 1.15 wide, lasts 0.45 s (real client fl529a: it read as a thin line from the game camera)
	if not small then
		task.delay(0.07, function() bolt(top + Vector3.new(2, 0, -2), g + Vector3.new(0, 0.3, 0), WHITE, 0.75, 0.3, ORANGE, 2) end)
		task.delay(0.15, function() bolt(top + Vector3.new(-2, 0, 1), g + Vector3.new(0, 0.3, 0), WHITE, 0.6, 0.28, VOLT, 2) end)
		cracks(g, 7, 7)
		scorch(g)
		ring(g + Vector3.new(0, 0.15, 0), 2, 20, 0.45, VOLT)
		ring(g + Vector3.new(0, 0.25, 0), 1, 13, 0.35, WHITE)
		soundAt(root, SND.crack, 0.9, 1.05)
	else
		ring(g + Vector3.new(0, 0.15, 0), 1, 9, 0.3, VOLT)
	end
	glowFlash(g + Vector3.new(0, 2.5, 0))
	sparks(g + Vector3.new(0, 1, 0), small and 14 or 30, small and 14 or 22)
	soundAt(root, SND.zap, small and 0.5 or 0.8, small and 1.3 or 1)
	return g
end
Flash.strike = strike

local HIDE_FX = { ParticleEmitter = true, Trail = true, Beam = true, PointLight = true, SpotLight = true, SurfaceLight = true, Fire = true, Smoke = true, Sparkles = true }
local function hideOne(r, d)
	if r.saved[d] ~= nil then return end
	if d:IsA("BasePart") then
		if d.Name ~= "HumanoidRootPart" and d.Transparency < CFG.HIDE_T then r.saved[d] = d.Transparency d.Transparency = CFG.HIDE_T end
	elseif d:IsA("Decal") or d:IsA("Texture") then
		if d.Transparency < 1 then r.saved[d] = d.Transparency d.Transparency = 1 end
	elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
		if d.Enabled then r.saved[d] = true d.Enabled = false end
	elseif HIDE_FX[d.ClassName] then
		if d.Enabled and d.Name ~= "FlashOutline" then r.saved[d] = true d.Enabled = false end
	end
end
local function hideChar(r)
	for _, d in ipairs(r.char:GetDescendants()) do hideOne(r, d) end
end
local function showChar(r)
	for d, v in pairs(r.saved) do
		if d.Parent then
			pcall(function()
				if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then d.Transparency = v else d.Enabled = true end
			end)
		end
	end
	r.saved = {}
end
-- a black-lined echo of her body where she just was: geometry-only copies of her visible parts (as good as invisible) with a
-- black outline and a faint electric-yellow fill that fade out
local function echo(r)
	local m = Instance.new("Model") m.Name = "FlashEcho"
	local n = 0
	for _, p in ipairs(r.char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and (r.saved[p] or 1) < 0.9 and p.Size.Magnitude > 0.3 then
			local ok, c = pcall(function() return p:Clone() end)
			if ok and c then
				c:ClearAllChildren()
				c.Anchored = true c.CanCollide = false c.CanTouch = false c.CanQuery = false c.CastShadow = false c.Massless = true
				c.Transparency = CFG.HIDE_T c.CFrame = p.CFrame c.Parent = m
				n += 1
			end
		end
	end
	if n == 0 then m:Destroy() return nil end
	local h = Instance.new("Highlight") h.Name = "EchoLine" h.Adornee = m h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillColor = VOLT h.FillTransparency = 0.8 h.OutlineColor = INK h.OutlineTransparency = 0.05 h.Parent = m
	m.Parent = fxFolder
	TweenService:Create(h, TweenInfo.new(CFG.ECHO_LIFE, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { OutlineTransparency = 1, FillTransparency = 1 }):Play()
	Debris:AddItem(m, CFG.ECHO_LIFE + 0.05)
	return m
end
Flash.echo = echo

local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	if r.conn then pcall(function() r.conn:Disconnect() end) r.conn = nil end
	if r.outline then pcall(function() r.outline:Destroy() end) r.outline = nil end
	pcall(showChar, r)
	if r.hum and r.hum.Parent and CombatUtil and CombatUtil.clearMod then pcall(CombatUtil.clearMod, r.hum, "flash_cloak") end
	if r.char and r.char.Parent then
		r.char:SetAttribute("FlashCloak", nil)
		r.char:SetAttribute("Invisible", nil)
		if why ~= "left" and why ~= "respawn" and r.root and r.root.Parent then pcall(strike, r.char, r.root, true) end
	end
	pcall(function() fEvent:FireAllClients("uncloak", player) end)
end
Flash.stop = stop

local function cloak(player, r)
	local char, root, hum = r.char, r.root, r.hum
	-- black outline around her while she is cloaked
	local hl = Instance.new("Highlight") hl.Name = "FlashOutline" hl.Adornee = char hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.FillColor = VOLT hl.FillTransparency = 0.92 hl.OutlineColor = INK hl.OutlineTransparency = 0 hl.Parent = char
	r.outline = hl
	hideChar(r)
	r.conn = char.DescendantAdded:Connect(function(d)
		if active[player] == r then task.defer(function() if active[player] == r and d.Parent then hideOne(r, d) end end) end
	end)
	char:SetAttribute("FlashCloak", true)
	char:SetAttribute("Invisible", true) -- (KeyboardWarriorServer skips targets with this)
	if CombatUtil and CombatUtil.setMod then pcall(CombatUtil.setMod, hum, "flash_cloak", { mult = CFG.SPEED_MULT }, CFG.DURATION + 0.2) end
	pcall(function() fEvent:FireAllClients("cloak", player, root.Position, CFG.DURATION) end)
end

local function still(r)
	return active[r.player] == r and alive(r.player, r.char) ~= nil and not frozen(r.char)
		and r.player:GetAttribute("InRound") == true and not r.player:GetAttribute("RoundFrozen") and KitManager:getKitName(r.player) == KIT
end
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) then return end
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left) return end
	if active[player] then return end
	readyAt[player] = now() + CFG.COOLDOWN
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, CFG.COOLDOWN) end) end -- normal cast message: counts down from the press
	local r = { player = player, char = char, root = root, hum = hum, saved = {}, t0 = now() }
	active[player] = r
	Flash.last = r
	do -- v529: from 0.45 s at 1.8x, so her burst pose (0.66 s) lands with the bolt (CAST 0.12 s)
		local tr = playAnim(hum, ANIM.cast, 0.05, 1.8)
		if tr then pcall(function() tr.TimePosition = 0.45 end) end
	end
	strike(char, root, false)
	task.wait(CFG.CAST)
	if not still(r) then if active[player] == r then stop(player, "gone") end return end
	cloak(player, r)
	local endAt = r.t0 + CFG.CAST + CFG.DURATION
	local lastEcho, lastPos = 0, root.Position
	while active[player] == r do
		task.wait(0.05)
		if active[player] ~= r then return end
		if not still(r) then stop(player, "gone") return end
		local t = now()
		if t >= endAt then stop(player, "time") return end
		if t - lastEcho >= CFG.ECHO_EVERY and (root.Position - lastPos).Magnitude >= CFG.ECHO_MOVE then
			lastEcho, lastPos = t, root.Position
			pcall(echo, r)
		end
	end
end
Flash.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "FlashCloak", 8, 1) then return end
		task.spawn(function()
			local ok, err = pcall(press, player)
			if not ok then warn("[FlashServer] " .. tostring(err)) pcall(stop, player, "error") end
		end)
	end)
end
fEvent.OnServerEvent:Connect(function() end) -- (old clients still send "aim"; nothing reads it now)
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
print("[FlashServer] Ready (v527 Lightning Cloak)")
