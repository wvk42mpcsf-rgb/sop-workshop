-- PhantomServer (assistant, SOP Test, Oct 23 2026, task 4bf8c332; Nov 9 2026 task 62f92cb9): PHANTOM's blessing = INVISIBILITY ONLY.
-- the owner 1:21 PM Nov 9: "phantom's invisible needs to js be invisible nun else". Press (Q / Y / the BLESSING button, 16 s cooldown):
-- a violet puff and he goes INVISIBLE to everyone else for 4 s (body, accessories, face, name/health tag; bots lose him); on his own
-- screen he is a see-through ghost so he knows. Nothing else: no float, no speed boost, no no-jump, no knockback immunity, no BOO
-- shock ring, no pull to a pillar, no camera kick. Death, round end, a morph or Chronos's freeze ends it at once and puts everything back.
-- (Nov 9 removed from the old "Phase Walk": weightless float + 1.4x walk + no jump, 2.5 s over-sea extension + ghost pull to the
-- nearest pillar, PhantomPhase knockback immunity, BOO! knock ring (12 studs, power 50), early-BOO second press, wisp trail,
-- float loop anim, exit cast anim, camera kick + BOO flash/shake.) Rollback: SOP Test v922 (the old Phase Walk).
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "phasewalk" has no entry there, so the old invis no longer runs).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Phantom"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 16, DURATION = DEF.duration or 4,
}
local SND = { whoosh = "rbxassetid://9125648137", boo = "rbxassetid://9117982785", swish = "rbxassetid://9126229490" } -- (SOPKitSoundDefs Warp / Boom / Whoosh2)
local TEX = { puff = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
-- assistant Oct 31 2026 anim fix: the phase float was the Phoenix Fly loop = an upright T-pose on the Phantom; now the same loop with the arms low and forward (70444711694607)
local ANIM = { cast = "rbxassetid://81922638531831", float = "rbxassetid://70444711694607" } -- v512 (Oct 27): cast = the new Phantom avatar's own signature move (was the reused Phoenix Cast) -- (reused R6 animations: Phoenix Cast / Fly)
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (assistant, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.cast = "rbxassetid://72965002536177" end -- plays at x1
local VIOLET = Color3.fromRGB(150, 90, 255)
local PALE = Color3.fromRGB(220, 200, 255)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local fxFolder = Workspace:FindFirstChild("PhantomFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "PhantomFX" fxFolder.Parent = Workspace end
local pEvent = RS:FindFirstChild("PhantomEvent")
if not pEvent then pEvent = Instance.new("RemoteEvent") pEvent.Name = "PhantomEvent" pEvent.Parent = RS end
local function now() return os.clock() end
local active, readyAt = {}, {}
local PH = { active = active, readyAt = readyAt, CFG = CFG }
_G.SOPPhantom = PH

local function sendCooldown(player, s, label) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, s, true, label) end) end end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart") local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function anchored(name, size, cf, color, transp, shape, mat)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = mat or Enum.Material.SmoothPlastic p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 140 s.RollOffMinDistance = 10
	s.Parent = parent s:Play() Debris:AddItem(s, 4)
end
local function cloud(pos, n, speed, color, size)
	local a = anchored("PhantomPuff", Vector3.new(1, 1, 1), CFrame.new(pos), VIOLET, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.puff e.Color = ColorSequence.new(color or VIOLET, PALE) e.LightEmission = 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 2), NumberSequenceKeypoint.new(1, (size or 2) * 2.6) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.9) e.Speed = NumberRange.new(speed * 0.4, speed) e.RotSpeed = NumberRange.new(-120, 120)
	e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 3 e.Parent = a e:Emit(n)
	local s = Instance.new("ParticleEmitter") s.Texture = TEX.spark s.Color = ColorSequence.new(PALE) s.LightEmission = 1
	s.Size = NumberSequence.new(0.6, 0) s.Lifetime = NumberRange.new(0.4, 0.8) s.Speed = NumberRange.new(speed, speed * 2) s.SpreadAngle = Vector2.new(180, 180)
	s.Rate = 0 s.Parent = a s:Emit(math.floor(n * 0.8))
	Debris:AddItem(a, 1.2)
end
local function ring(pos, d0, d1, t, color, transp)
	local p = anchored("PhantomRing", Vector3.new(0.3, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, transp or 0.15, Enum.PartType.Cylinder, Enum.Material.Neon)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
-- ===== the phase =====
local function hideChar(r)
	-- (Cline, v592) All parts go transparent, but the engine still draws the Humanoid's own
	-- name/health text - it is not a BillboardGui, so a floating name gave the Phantom away.
	if r.hum and not r.humSaved then
		r.humSaved = { name = r.hum.NameDisplayDistance, health = r.hum.HealthDisplayDistance }
		r.hum.NameDisplayDistance = 0
		r.hum.HealthDisplayDistance = 0
	end
	for _, d in ipairs(r.char:GetDescendants()) do
		if d:FindFirstAncestor("SOPBlessingBomb") then continue end -- (assistant, Oct 31 sweep) a Hot Potato bomb in his hand stays visible (and visible on whoever he passes it to)
		if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") or d:IsA("Texture") then
			if r.saved[d] == nil then r.saved[d] = d.Transparency pcall(d.SetAttribute, d, "SOPPhantomT", d.Transparency) end d.Transparency = 1
		elseif d:IsA("BillboardGui") then
			if r.saved[d] == nil then r.saved[d] = d.Enabled end d.Enabled = false
		end
	end
end
local function showChar(r)
	if r.humSaved and r.hum and r.hum.Parent then -- (Cline, v592) give the name/health tag back
		r.hum.NameDisplayDistance = r.humSaved.name
		r.hum.HealthDisplayDistance = r.humSaved.health
	end
	r.humSaved = nil
	for d, v in pairs(r.saved) do
		if d.Parent then
			if d:IsA("BillboardGui") then d.Enabled = v else d.Transparency = v pcall(d.SetAttribute, d, "SOPPhantomT", nil) end
		end
	end
	r.saved = {}
end
local function playAnim(hum, id, fade, speed, looped)
	if not id or id == "rbxassetid://0" then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a) tr.Priority = Enum.AnimationPriority.Action if looped ~= nil then tr.Looped = looped end tr:Play(fade or 0.05, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	if r.conn then r.conn:Disconnect() r.conn = nil end
	pcall(showChar, r)
	if r.boosted then -- Nov 10 2026 (task 97204762): the 1.5x speed / jump ends the moment she is visible again (any reason)
		r.boosted = nil
		if CombatUtil and r.hum then pcall(CombatUtil.clearMod, r.hum, "phantom_boost") end
	end
	if r.char and r.char.Parent then r.char:SetAttribute("Phased", nil) r.char:SetAttribute("PhantomInvisible", nil) r.char:SetAttribute("PhantomBoost", nil) end
	pcall(function() pEvent:FireAllClients("off", player, why) end)
	if why ~= "left" and player.Parent then
		local left = (readyAt[player] or 0) - now()
		if left > 0.05 then sendCooldown(player, left) end
	end
end
PH.stop = stop
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) then return end
	if active[player] then return end -- already invisible
	if (readyAt[player] or 0) > now() then return end
	readyAt[player] = now() + CFG.COOLDOWN
	sendCooldown(player, CFG.COOLDOWN)
	local r = { player = player, char = char, root = root, hum = hum, saved = {}, t0 = now() }
	active[player] = r
	char:SetAttribute("Phased", true) -- (bots, Judas, sound + look scripts read this)
	char:SetAttribute("PhantomInvisible", true) -- (KeyboardWarriorServer / HotPotatoServer skip targets with this)
	do -- (assistant, Oct 31 sweep) a Ghost Potion's own timer would un-hide him mid-invisibility: the potion ends here
		local ih = rawget(_G, "SOPItemHandler")
		if (char:GetAttribute("SOPGhostUntil") or 0) > 0 and type(ih) == "table" and type(ih.ghostOff) == "function" then pcall(ih.ghostOff, char) end
	end
	hideChar(r)
	-- Nov 10 2026 (task 97204762, the owner 8:27 AM "make her speed, knockback and jump 1.5x ... when she's invisible ... all 3"):
	-- walk speed x1.5 and jump height x1.5 through the game's one speed system (CombatUtil.setMod, so slows/freezes still combine),
	-- and every push she lands is x1.5 (ItemHandler.push reads the PhantomBoost attribute on her character). Ends in stop().
	-- Switch: ReplicatedStorage.PhantomBoost (false = invisibility only, like v986).
	do
		local sw = RS:FindFirstChild("PhantomBoost")
		local mult = tonumber(DEF.boostMult) or 1.5
		if CombatUtil and not (sw and sw.Value == false) then
			if pcall(CombatUtil.setMod, hum, "phantom_boost", { mult = mult, jumpMult = mult }, CFG.DURATION + 1) then r.boosted = true end
			char:SetAttribute("PhantomBoost", mult)
		end
	end
	playAnim(hum, ANIM.cast, 0.05, N11A and 1 or 1.3, false)
	cloud(root.Position, 22, 16, VIOLET, 2.2)
	ring(root.Position - Vector3.new(0, 2.8, 0), 2, 16, 0.4, VIOLET, 0.2)
	soundAt(root, SND.whoosh, 0.9, 0.8)
	pcall(function() pEvent:FireAllClients("on", player, root.Position, CFG.DURATION) end)
	r.conn = char.DescendantAdded:Connect(function(d) if active[player] == r then task.defer(function() if active[player] == r then hideChar(r) end end) end end)
	local endAt = now() + CFG.DURATION
	while active[player] == r do
		task.wait(0.05)
		if active[player] ~= r then return end
		if not alive(player, char) then stop(player, "died") return end
		if frozen(char) then stop(player, "frozen") return end
		if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then stop(player, "round") return end
		if KitManager:getKitName(player) ~= KIT then stop(player, "morph") return end
		if now() >= endAt then break end
	end
	if active[player] ~= r then return end
	stop(player, "end")
end
PH.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "PhantomPress", 8, 1) then return end -- (assistant, Nov 10 code health) same limit as Flash / Kangaroo / Swimmer
		task.spawn(press, player)
	end)
end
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
print("[PhantomServer] Ready")
