-- BerserkerRageServer (assistant, SOP Test): BERSERKER's blessing "Rage".
-- v527 REWORK (the owner's spec, Oct 27 2026 10:38 PM: "he should be 2x faster, jump 2x higher and 2x less knockback ... 30 second
-- cooldown with his ability lasting 10 seconds and his cooldown should go down while his ability is in use"):
--   Press the blessing (Q / BLESSING button): a short furious ROAR (0.35 s, feet planted, crimson shockwave ring - look only, it
--   knocks nobody), then he RAGES for 10 s:
--     * WalkSpeed x2 (CombatUtil.setMod mult 2 - the one speed system, nothing sticks)
--     * jump HEIGHT x2 (setMod jumpMult 2: JumpHeight x2 / JumpPower x sqrt2)
--     * knockback taken x0.5 (character attribute BerserkerRage = end time; CombatUtil.knockbackScale halves every push that goes
--       through it: ItemHandler.push, blessings, Belly Flops; stacks with Tank weight)
--     * angry aura: crimson rim highlight, flames licking up his body, burning fists, steam puffing off his head, ember trail at
--       his feet, a pulsing red glow; a last puff of smoke when it ends.
--   The 30 s cooldown starts AT THE PRESS and counts down on the button while he rages (the button shows 30, 29, ... from the
--   press; no "RAGE" label any more), so it is ready 20 s after the rage ends.
--   The old v515 version (roar knock + leap + slam + 4 s charge) is kept in ServerStorage.SOPv527_Removed.BerserkerRageServer_v526.
-- Hooks: listens on ReplicatedStorage.UseKitAbility beside KitAbilityHandler (kind "rage" is not in that handler's table, so the
-- handler does nothing for it); cooldown messages go back on that remote (KitAbilityUI / SOPActionHUD untouched).
-- Numbers: ReplicatedStorage.KitAbilities.Berserker (cooldown 30, duration 10, speedMult 3, jumpMult 3, knockTaken 0.5).
-- Nov 9 2026 (the owner 7:59 AM: "Berserker needs to be 3x faster and jump 3x higher, not 2x"): speedMult/jumpMult 2 -> 3.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Berserker"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 30, DURATION = DEF.duration or 10,
	SPEED_MULT = DEF.speedMult or 3, JUMP = DEF.jumpMult or 3, KNOCK_TAKEN = DEF.knockTaken or 0.5,
	CAST = 0.35, CAST_SLOW = 0.3, ROAR_R = DEF.radius or 11,
	STEAM_EVERY = 0.55,
}
CombatUtil.BERSERKER_KNOCKBACK = CFG.KNOCK_TAKEN -- read by CombatUtil.knockbackScale while his BerserkerRage attribute is live
local ANIM = { roar = "rbxassetid://95359115344430" } -- v529: the oct28 Berserker avatar's RAGE signature (was 118341344167508) -- the Berserker avatar's rage-roar signature, from 0.5 s so the roar lands with the ring
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (assistant, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.roar = "rbxassetid://131591322947886" end -- plays whole from 0
local SND = { boom = "rbxassetid://9117982785", fire = "rbxassetid://9114446852", whoosh = "rbxassetid://9126229490" }
local EMBER = Color3.fromRGB(255, 122, 26)
local CRIMSON = Color3.fromRGB(200, 30, 50)
local BLOOD = Color3.fromRGB(140, 10, 20)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local function now() return os.clock() end

local active = {} -- [Player] = { char, hum, root, t0, endT, fx = {}, token, track }
local readyAt = {}
local Rage = { active = active, readyAt = readyAt, CFG = CFG }
_G.SOPBerserkerRage = Rage -- harness / live-smoke handle

local function sendCooldown(player, seconds, msg, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, msg, label) end) end
end
local function fighter(model)
	if typeof(model) ~= "Instance" or not model.Parent then return nil end
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	local pl = Players:GetPlayerFromCharacter(model)
	if pl and (not pl:GetAttribute("InRound") or pl:GetAttribute("RoundFrozen")) then return nil end
	return root, hum, pl
end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end


-- ===== look =====
-- ===== look =====
local fxFolder = Workspace:FindFirstChild("BerserkerRageFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "BerserkerRageFX" fxFolder.Parent = Workspace end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMaxDistance = 90 s.RollOffMinDistance = 8 s.Parent = parent s:Play()
	Debris:AddItem(s, 4)
end
local function groundBelow(char, root)
	local ok, hit = pcall(function()
		local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = { char, fxFolder }
		return Workspace:Raycast(root.Position, Vector3.new(0, -14, 0), rp)
	end)
	if ok and hit then return hit.Position + Vector3.new(0, 0.12, 0) end
	return root.Position - Vector3.new(0, 2.9, 0)
end
local function anchoredPart(name, size, cf, color, material, transp)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = material or Enum.Material.Neon p.Transparency = transp or 0
	p.Parent = fxFolder
	return p
end
-- the roar shockwave: a flat crimson/ember ring racing out along the ground + an ember dust burst
local function shockwave(char, root, radius)
	local g = groundBelow(char, root)
	local d = (radius or CFG.ROAR_R) * 2
	for i, col in ipairs({ EMBER, CRIMSON }) do -- flat discs racing out along the ground (the same shape AbilityFX's ring uses)
		local t = 0.3 + 0.08 * i
		local ring = anchoredPart("RoarRing", Vector3.new(0.3, 2, 2), CFrame.new(g + Vector3.new(0, 0.06 * i, 0)) * CFrame.Angles(0, 0, math.rad(90)), col, Enum.Material.Neon, 0.25 + 0.15 * i)
		ring.Shape = Enum.PartType.Cylinder
		TweenService:Create(ring, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.15, d * (1.08 - 0.08 * i), d * (1.08 - 0.08 * i)), Transparency = 1 }):Play()
		Debris:AddItem(ring, t + 0.1)
	end
	local a = anchoredPart("RoarDust", Vector3.new(1, 1, 1), CFrame.new(g + Vector3.new(0, 0.5, 0)), EMBER, Enum.Material.SmoothPlastic, 1)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 160, 90), Color3.fromRGB(120, 40, 40))
	pe.LightEmission = 0.4 pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.2) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.45, 0.75) pe.Speed = NumberRange.new(16, 26) pe.SpreadAngle = Vector2.new(180, 6)
	pe.EmissionDirection = Enum.NormalId.Top pe.Rate = 0 pe.Drag = 4 pe.Parent = a
	pe:Emit(26)
	local sp = Instance.new("ParticleEmitter")
	sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(Color3.fromRGB(255, 220, 140), EMBER) sp.LightEmission = 1
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	sp.Lifetime = NumberRange.new(0.3, 0.6) sp.Speed = NumberRange.new(14, 24) sp.SpreadAngle = Vector2.new(180, 40) sp.Rate = 0 sp.Parent = a
	sp:Emit(30)
	local l = Instance.new("PointLight") l.Color = EMBER l.Range = 16 l.Brightness = 3 l.Parent = a
	TweenService:Create(l, TweenInfo.new(0.5), { Brightness = 0 }):Play()
	soundAt(a, SND.boom, 0.55, 0.8)
	Debris:AddItem(a, 1.5)
end
-- fists on fire for the rage: ember flames + glow on each hand (the morph's arms, or a plain R6 body's)
local function fistFlames(char)
	local made = {}
	for _, n in ipairs({ "Right Arm", "Left Arm" }) do
		local arm = char:FindFirstChild(n)
		if arm and arm:IsA("BasePart") then
			local at = Instance.new("Attachment") at.Name = "RageFist" at.Position = Vector3.new(0, -1.05, 0) at.Parent = arm
			local fl = Instance.new("ParticleEmitter") fl.Name = "RageFlame"
			fl.Texture = "rbxasset://textures/particles/fire_main.dds"
			fl.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 220, 120)), ColorSequenceKeypoint.new(0.5, EMBER), ColorSequenceKeypoint.new(1, CRIMSON) })
			fl.LightEmission = 0.9 fl.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0.2) })
			fl.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			fl.Lifetime = NumberRange.new(0.25, 0.45) fl.Rate = 38 fl.Speed = NumberRange.new(2, 4) fl.SpreadAngle = Vector2.new(25, 25)
			fl.Acceleration = Vector3.new(0, 9, 0) fl.LockedToPart = false fl.Parent = at
			local gl = Instance.new("PointLight") gl.Name = "RageGlow" gl.Color = EMBER gl.Range = 8 gl.Brightness = 1.8 gl.Shadows = false gl.Parent = at
			table.insert(made, at)
		end
	end
	return made
end
local function playRoar(hum)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, track = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = ANIM.roar
		local t = animator:LoadAnimation(a)
		t.Priority = Enum.AnimationPriority.Action
		t:Play(0.08, 1, 1)
		if not N11A then pcall(function() t.TimePosition = 0.5 end) end -- v515
		return t
	end)
	return ok and track or nil
end


-- the rage aura (server-made so everyone sees it; every piece is parented to his body and removed at the end)
local function emitter(parent, props)
	local pe = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do pe[k] = v end
	pe.Parent = parent
	return pe
end
local function rageAura(char, root)
	local made = {}
	local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or root
	local head = char:FindFirstChild("Head")
	-- crimson rim light around his whole body
	local hl = Instance.new("Highlight") hl.Name = "RageHighlight"
	hl.FillColor = CRIMSON hl.FillTransparency = 0.82 hl.OutlineColor = EMBER hl.OutlineTransparency = 0.15
	hl.DepthMode = Enum.HighlightDepthMode.Occluded hl.Adornee = char hl.Parent = char
	table.insert(made, hl)
	-- flames licking up his body
	local at = Instance.new("Attachment") at.Name = "RageAura" at.Parent = torso
	emitter(at, { Name = "RageBodyFlame", Texture = "rbxasset://textures/particles/fire_main.dds",
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 110)), ColorSequenceKeypoint.new(0.45, EMBER), ColorSequenceKeypoint.new(1, BLOOD) }),
		LightEmission = 0.75, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 0.4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.35, 0.6), Rate = 34, Speed = NumberRange.new(1.5, 3.5), SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 14, 0), LockedToPart = false, ZOffset = -0.5, Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
	emitter(at, { Name = "RageEmbers", Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 220, 140), EMBER), LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.6, 1.1), Rate = 22, Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, 6, 0), EmissionDirection = Enum.NormalId.Top })
	local gl = Instance.new("PointLight") gl.Name = "RageGlow" gl.Color = CRIMSON gl.Range = 12 gl.Brightness = 2.2 gl.Shadows = false gl.Parent = at
	TweenService:Create(gl, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Brightness = 0.9, Range = 9 }):Play()
	table.insert(made, at)
	-- steam puffing off his head (cartoon fuming)
	if head and head:IsA("BasePart") then
		local hat = Instance.new("Attachment") hat.Name = "RageSteam" hat.Position = Vector3.new(0, head.Size.Y * 0.5, 0) hat.Parent = head
		emitter(hat, { Name = "RageSteamPuff", Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(255, 235, 230), Color3.fromRGB(255, 150, 140)), LightEmission = 0.15,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 2.2) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.5, 0.8), Rate = 0, Speed = NumberRange.new(7, 11), SpreadAngle = Vector2.new(28, 28),
			EmissionDirection = Enum.NormalId.Top, Drag = 3, RotSpeed = NumberRange.new(-90, 90) })
		table.insert(made, hat)
	end
	-- ember streak at his feet while he runs
	local a0 = Instance.new("Attachment") a0.Name = "RageTrail0" a0.Position = Vector3.new(0, -2.6, 0.4) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "RageTrail1" a1.Position = Vector3.new(0, -1.2, 0.4) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "RageTrail" tr.Attachment0 = a0 tr.Attachment1 = a1
	tr.Color = ColorSequence.new(EMBER, CRIMSON) tr.LightEmission = 0.8 tr.Lifetime = 0.28 tr.MinLength = 0.2
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) }) tr.FaceCamera = true
	tr.Parent = root
	table.insert(made, tr) table.insert(made, a0) table.insert(made, a1)
	for _, f in ipairs(fistFlames(char)) do table.insert(made, f) end
	return made
end
Rage.rageAura = rageAura
local function endPuff(root)
	if not root or not root.Parent then return end
	local a = anchoredPart("RageEndPuff", Vector3.new(1, 1, 1), CFrame.new(root.Position), BLOOD, Enum.Material.SmoothPlastic, 1)
	local pe = emitter(a, { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(110, 80, 80), Color3.fromRGB(60, 50, 50)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1), Rate = 0, Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(180, 180), Drag = 2 })
	pe:Emit(14)
	Debris:AddItem(a, 1.5)
end

-- ===== rage =====
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	if r.hum and r.hum.Parent then pcall(CombatUtil.clearMod, r.hum, "berserker_rage") pcall(CombatUtil.clearMod, r.hum, "berserker_roar") end
	for _, at in ipairs(r.fx or {}) do pcall(function() at:Destroy() end) end
	if r.track then pcall(function() r.track:Stop(0.15) end) end
	if r.char and r.char.Parent then pcall(function() r.char:SetAttribute("BerserkerRage", nil) end) end
	if why == "time" then pcall(endPuff, r.root) end
	if player.Parent and why ~= "left" and why ~= "time" then
		-- the button keeps counting the same cooldown (it already shows it from the press); resend only when the body went
		local left = (readyAt[player] or 0) - now()
		if left > 0.05 then sendCooldown(player, left, true) end
	end
end
Rage.stop = stop

local function start(player, char, hum, root)
	local t = now()
	readyAt[player] = t + CFG.COOLDOWN
	local endT = t + CFG.CAST + CFG.DURATION
	local r = { char = char, hum = hum, root = root, t0 = t, endT = endT, fx = {}, token = {} }
	active[player] = r
	char:SetAttribute("BerserkerRage", endT)
	-- the cooldown counts down from the press, while he rages (the owner: "his cooldown should go down while his ability is in use")
	sendCooldown(player, CFG.COOLDOWN) -- a normal cast message, so SOPKitSoundFeel plays his cast set + camera kick
	local fx = SSS:FindFirstChild("AbilityFX")
	local castEv = fx and not fx.Disabled and fx:FindFirstChild("Cast")
	if castEv then pcall(function() castEv:Fire(player, KIT, { kind = "speed", duration = CFG.CAST + CFG.DURATION, cooldown = CFG.COOLDOWN }, root.Position) end) end
	-- plant the feet for the roar
	CombatUtil.setMod(hum, "berserker_roar", { mult = CFG.CAST_SLOW, noJump = true }, CFG.CAST)
	r.track = playRoar(hum)
	pcall(shockwave, char, root)
	local token = r.token
	task.delay(CFG.CAST, function()
		if active[player] ~= r or r.token ~= token then return end
		if not fighter(char) then stop(player, "gone") return end
		CombatUtil.clearMod(hum, "berserker_roar")
		CombatUtil.setMod(hum, "berserker_rage", { mult = CFG.SPEED_MULT, jumpMult = CFG.JUMP }, CFG.DURATION)
		local ok, made = pcall(rageAura, char, root)
		if ok then r.fx = made else warn("[BerserkerRage] aura: " .. tostring(made)) end
		soundAt(root, SND.fire, 0.45, 0.9)
		task.delay(CFG.DURATION, function()
			if active[player] == r then stop(player, "time") end
		end)
	end)
	return r
end
Rage.start = start

local function press(player)
	if KitManager:getKitName(player) ~= KIT then return end
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	local char = player.Character
	local root, hum = fighter(char)
	if not root then return end
	if frozen(char) then return end
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left, true) return end
	if active[player] then return end
	start(player, char, hum, root)
end
Rage.press = press
if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "BerserkerRage", 8, 1) then return end
		local ok, err = pcall(press, player)
		if not ok then warn("[BerserkerRage] " .. tostring(err)) end
	end)
end

-- steam puffs off his head + a watchdog (body gone / frozen by Chronos keeps the timer, nothing else)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(active) == nil then return end
	acc += dt
	if acc < CFG.STEAM_EVERY then return end
	acc = 0
	for player, r in pairs(active) do
		local ok, err = pcall(function()
			if not player.Parent or not fighter(r.char) then stop(player, "gone") return end
			if frozen(r.char) then return end
			for _, f in ipairs(r.fx) do
				if f.Name == "RageSteam" and f.Parent then
					local pe = f:FindFirstChild("RageSteamPuff")
					if pe then pe:Emit(3) end
				end
			end
		end)
		if not ok then warn("[BerserkerRage] " .. tostring(err)) pcall(stop, player, "error") end
	end
end)

-- ===== resets =====
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then
			stop(player, "round over")
			local had = (readyAt[player] or 0) > now()
			readyAt[player] = nil
			if had and KitManager:getKitName(player) == KIT then sendCooldown(player, 0.05, true) end
		end
	end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
end
Players.PlayerAdded:Connect(hook)
for _, pl in ipairs(Players:GetPlayers()) do hook(pl) end
Players.PlayerRemoving:Connect(function(player)
	stop(player, "left")
	readyAt[player] = nil
end)
print("[BerserkerRageServer] Ready (Nov 9: 10 s rage, x3 speed, x3 jump, half knockback, 30 s cooldown from the press)")
