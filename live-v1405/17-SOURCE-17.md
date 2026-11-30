# v1405 source pack 17

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0189-part-1

Path: `ServerScriptService/KitAbilityHandler.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `b34f71616dbff996d6bfa44a453a6a272a43b6bfae4de00c110e4d6449dca81d`.

````lua
-- KitAbilityHandler — server-authoritative kit abilities.
-- Abilities are DATA-DRIVEN: each entry in ReplicatedStorage.KitAbilities has a "kind"
-- (jump/speed/invis/glide/shield/knock/pull/slow/buff) and the handler dispatches on it.
-- Adding a new kit ability = add a data entry (no code change needed for existing kinds).
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- v395: Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService") -- (task 4bf8c332: the Sloth yawn wave)
Debris = (rawget(_G, "SOPWorldClock") and _G.SOPWorldClock.debris(Debris)) or Debris -- v395

local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local AirWalk = require(SSS:WaitForChild("AirWalk", 10))
local KnockTag = require(SSS:WaitForChild("KnockTag", 10))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) -- v43: abilities hit bots too

local remote = RS:FindFirstChild("UseKitAbility")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "UseKitAbility"
	remote.Parent = RS
end

-- Grappling (Web Shooter) --
local GrappleMain = nil
pcall(function()
	local gs = workspace:WaitForChild("GrapplingSystem", 5)
	GrappleMain = require(gs:WaitForChild("grappleMain", 5))
end)

local activeGrapples = {} -- [player] = grapple instance (legacy; swing is client-side now)

-- dedicated remote: tells the firing client to start its local swing
local grappleRemote = RS:FindFirstChild("GrappleStart")
if not grappleRemote then
	grappleRemote = Instance.new("RemoteEvent")
	grappleRemote.Name = "GrappleStart"
	grappleRemote.Parent = RS
end

local lastUse = {}
local function getRoot(player)
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart"), char
end
local function impulse(part, vel, normalKnocker, basePower)
	if normalKnocker then
		local ih = rawget(_G, "SOPItemHandler")
		if ih and type(ih.steerVelocity) == "function" then
			local ok, adjusted = pcall(ih.steerVelocity, part, vel, normalKnocker, basePower)
			if ok and typeof(adjusted) == "Vector3" then vel = adjusted end
		end
	end
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = vel
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Parent = part
	Debris:AddItem(bv, 0.4)
end

-- movement -----------------------------------------------------------
local function doJump(player, def)
	local root = getRoot(player)
	if not root then return false end
	impulse(root, Vector3.new(0, def.power or 140, 0))
	return true
end
local function doSpeed(player, def)
	local _, char = getRoot(player)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	-- v44: one speed system (a timed modifier; can't leave anyone stuck fast or slow)
	CombatUtil.setMod(hum, "ability_speed", { add = def.power or 50 }, def.duration or 3)
	return true
end
local function doBuff(player, def)
	local _, char = getRoot(player)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	CombatUtil.setMod(hum, "ability_buff", { add = def.power or 30, jumpAdd = def.jump or 50 }, def.duration or 4) -- v44
	return true
end

-- evasion ------------------------------------------------------------
local function doInvis(player, def)
	local char = player.Character
	if not char then return false end
	-- v56: hide the face / decals / name tags too (a floating face gave the Phantom away), and restore every part to
	-- what it was before (it used to set ALL parts to 0, so parts meant to be invisible came back as solid blocks).
	local saved = {}
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			saved[d] = d.Transparency d.Transparency = 1
		elseif d:IsA("Decal") or d:IsA("Texture") then
			saved[d] = d.Transparency d.Transparency = 1
		elseif d:IsA("BillboardGui") then
			saved[d] = d.Enabled d.Enabled = false
		end
	end
	char:SetAttribute("Phased", true)
	task.delay(def.duration or 3, function()
		if not char or not char.Parent then return end
		for d, v in pairs(saved) do
			if d.Parent then
				if d:IsA("BillboardGui") then d.Enabled = v else d.Transparency = v end
			end
		end
		char:SetAttribute("Phased", nil)
	end)
	return true
end
local function doGlide(player, def)
	local root = getRoot(player)
	if not root then return false end
	local elapsed = 0
	task.spawn(function()
		while elapsed < (def.duration or 4) and root and root.Parent do
			local char = player.Character
			-- (Cline, v592) Chronos's freeze holds the glide (nothing moves while time is stopped) and the
			-- glide ends when she leaves the round or loses the blessing; the loop used to keep capping
			-- her fall for its full 4 s in the lobby.
			if not char or char ~= root.Parent or player:GetAttribute("InRound") ~= true
				or KitManager:getKitName(player) ~= "Seraph" then return end
			local W = rawget(_G, "SOPWorldClock")
			local held = type(char:GetAttribute("ChronosStasis")) == "number" or (W ~= nil and W.stopped())
			if not held then
				if root.AssemblyLinearVelocity.Y < -2 then
					root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, -2, root.AssemblyLinearVelocity.Z)
				end
				elapsed = elapsed + 0.1
			end
			task.wait(0.1)
		end
	end)
	return true
end
local function doShield(player, def)
	local char = player.Character
	if not char then return false end
	-- v44: Fortify now really protects (knockback/pull/swap/freeze/slow/Judas skip shielded fighters)
	CombatUtil.addShield(char, def.duration or 4)
	return true
end

-- offensive ----------------------------------------------------------
-- Hermes Blink: teleport a short distance in the look direction, then stop
-- (so you don't carry momentum into a wall).
local function doBlink(player, def)
	local root, char = getRoot(player)
	if not root or not char then return false end
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) else flat = flat.Unit end
	local dest = root.Position + flat * (def.power or 40)
	-- keep them at the same height (don't blink into the air/ground)
	root.CFrame = CFrame.new(dest.X, root.Position.Y, dest.Z) * (root.CFrame - root.Position)
	root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	return true
end

local function doKnock(player, def)
	local myRoot = getRoot(player)
	if not myRoot then return false end
	for _, e in ipairs(CombatUtil.inRadius(myRoot.Position, player.Character, def.radius or 18, CombatUtil.notProtected)) do
		KnockTag:tag(e.model, player)
		local dir = (e.root.Position - myRoot.Position)
		if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
		impulse(e.root, (dir.Unit * (def.power or 70) + Vector3.new(0, 35, 0)) * CombatUtil.knockbackScale(e.model), player, def.power or 70) -- v67: Tank takes less (CombatUtil.TANK_KNOCKBACK)
	end
	return true
end
-- v93 (the owner OK'd 5:17 PM Oct 11, "ok fix all that"): Infinity's Void Pull used a fixed 0.4 s pull at 55 studs/s (~22 studs),
-- so anyone closer than that was flung past/behind the user. Clamped like v91 Magnet Pull: the same speed (55, Tank 35% less),
-- same radius 26 and cooldown 15, but each target only flies as long as it takes to reach VOID_GAP studs in front of the user
-- (never longer than the old 0.4 s), then its sideways speed is braked. Anyone already within VOID_GAP stays where they are.
-- Zero-vector / NaN guarded.
local VOID_GAP, VOID_MAX_TIME, VOID_BRAKE = 4, 0.4, 0.15
local function voidPullToward(targetRoot, toPos, speed)
	local dir = toPos - targetRoot.Position
	local dist = dir.Magnitude
	if dist ~= dist or speed ~= speed or speed <= 0 then return end -- NaN position / speed: do nothing
	local travel = dist - VOID_GAP
	if travel <= 0 then return end -- already right next to the user (also covers a shared spot = zero vector): leave them
	local t = math.min(VOID_MAX_TIME, travel / speed)
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = dir.Unit * speed
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Parent = targetRoot
	task.delay(t, function()
		if bv.Parent then
			bv.Velocity = Vector3.new(0, 0, 0)
			bv.MaxForce = Vector3.new(1e5, 0, 1e5) -- stop the sideways flight in front of the user, let them drop normally
		end
	end)
	Debris:AddItem(bv, t + VOID_BRAKE)
end
local function doPull(player, def)
	local myRoot = getRoot(player)
	if not myRoot then return false end
	for _, e in ipairs(CombatUtil.inRadius(myRoot.Position, player.Character, def.radius or 26, CombatUtil.notProtected)) do
		KnockTag:tag(e.model, player)
		voidPullToward(e.root, myRoot.Position, (def.power or 55) * CombatUtil.knockbackScale(e.model)) -- v67: Tank takes less (CombatUtil.TANK_KNOCKBACK)
	end
	return true
end
local function doSlow(player, def)
	local myRoot = getRoot(player)
	if not myRoot then return false end
	for _, e in ipairs(CombatUtil.inRadius(myRoot.Position, player.Character, def.radius or 20, CombatUtil.notProtected)) do
		CombatUtil.setMod(e.hum, "slow", { mult = 0.4 }, def.duration or 3) -- v44: same 40% slow, min 6, can't stick
	end
	return true
end

-- Sloth: collapse in place, immune to EVERYTHING (knockback included) for the
-- duration, but can't move at all. Anchoring the root is what makes the immunity
-- real - a BodyVelocity knockback can't move an anchored part.
local slothActive = {}
-- task 4bf8c332 (Oct 23 2026; the owner 1:59 PM "make them better"): the Sloth wakes from Hibernate with a giant YAWN. Before, Hibernate
-- only made him immune and stuck for 6 s, so it never touched anyone on another pillar. Now: Zzz bubbles float off him while he
-- sleeps, and when the sleep runs out (not on death) a sleepy wave rolls out the way he faced when he lay down: a 35 degree cone,
-- 90 studs long (the next pillar), travelling at 80 studs/s. Everyone it reaches is shoved away (36 + a little lift, credit to him)
-- and goes DROWSY: 40% slower for 2.5 s. Looks: a soft lilac cone of rings and Zzz puffs, a big yawn sound.
local YAWN_RANGE, YAWN_CONE, YAWN_SPEED, YAWN_POWER, YAWN_LIFT = 90, 35, 80, 44, 12 -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): yawn shove 36 -> 44 (it barely moved anyone)
local SLOTH_FX_COL = Color3.fromRGB(165, 120, 255) -- (v454: deeper lilac; 190,160,255 read white in the real client)
local slothFX = RS:FindFirstChild("SlothFX") -- (task d4ad5080) the yawn wave's look, drawn by StarterPlayerScripts.SlothYawnFX
if not slothFX then slothFX = Instance.new("RemoteEvent") slothFX.Name = "SlothFX" slothFX.Parent = RS end
local function slothFxFolder()
	local f = workspace:FindFirstChild("AbilityFX")
	if not f then f = Instance.new("Folder") f.Name = "AbilityFX" f.Parent = workspace end
	return f
end
local function slothPart(size, cf, transp, shape)
	local p = Instance.new("Part") p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.Neon p.Color = SLOTH_FX_COL p.Size = size p.CFrame = cf p.Transparency = transp
	if shape then p.Shape = shape end
	p.Name = "SlothYawnFX" p.Parent = slothFxFolder()
	return p
end
local function slothZzz(root, dur)
	local att = Instance.new("Attachment") att.Name = "SlothZzz" att.Position = Vector3.new(0, 2, 0) att.Parent = root
	local e = Instance.new("ParticleEmitter") e.Name = "SlothZzz"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds" e.Color = ColorSequence.new(SLOTH_FX_COL, Color3.fromRGB(255, 255, 255))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.6) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1.2, 1.8) e.Rate = 4 e.Speed = NumberRange.new(2, 3.5) e.SpreadAngle = Vector2.new(20, 20)
	e.EmissionDirection = Enum.NormalId.Top e.LightEmission = 0.6 e.Parent = att
	local bb = Instance.new("BillboardGui") bb.Name = "SlothZzzText" bb.Size = UDim2.fromOffset(90, 50) bb.StudsOffset = Vector3.new(1.5, 3, 0) bb.AlwaysOnTop = false bb.Parent = att
	local t = Instance.new("TextLabel") t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.Font = Enum.Font.FredokaOne t.Text = "Zzz" t.TextScaled = true
	t.TextColor3 = SLOTH_FX_COL t.TextStrokeTransparency = 0.4 t.Parent = bb
	local s = Instance.new("Sound") s.SoundId = "rbxassetid://9125550012" s.Volume = 0.25 s.PlaybackSpeed = 0.5 s.Looped = true s.RollOffMaxDistance = 60 s.Parent = root s:Play()
	Debris:AddItem(att, dur + 0.2) Debris:AddItem(s, dur + 0.2)
	return att, s
end
local function slothYawn(player, char, root, dir)
	if not (char.Parent and root.Parent) then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if type(char:GetAttribute("ChronosStasis")) == "number" then return end
	local pos = root.Position
	dir = Vector3.new(dir.X, 0, dir.Z)
	dir = dir.Magnitude > 0.05 and dir.Unit or Vector3.new(0, 0, -1)
	local s = Instance.new("Sound") s.SoundId = "rbxassetid://9125648137" s.Volume = 1.4 s.PlaybackSpeed = 0.45 s.RollOffMaxDistance = 200 s.Parent = root s:Play() Debris:AddItem(s, 4)
	local s2 = Instance.new("Sound") s2.SoundId = "rbxassetid://9114374049" s2.Volume = 0.8 s2.PlaybackSpeed = 0.7 s2.RollOffMaxDistance = 160 s2.Parent = root s2:Play() Debris:AddItem(s2, 4)
	-- the wave itself is drawn on every screen by StarterPlayerScripts.SlothYawnFX (task d4ad5080: a big rolling lilac wave across the
	-- whole 90-stud cone, YAWN! pop, camera kick); the old server rings read as a small white puff in the real game
	pcall(function() slothFX:FireAllClients("yawn", char, pos, dir) end)
	pcall(function() local fx = SSS:FindFirstChild("AbilityFX") local ev = fx and not fx.Disabled and fx:FindFirstChild("Cast") if ev then ev:Fire(player, "Sloth", { kind = "sloth_yawn" }, pos) end end)
	for _, t in ipairs(CombatUtil.inRadius(pos, char, YAWN_RANGE, function(e) return not CombatUtil.isProtected(e.model, pos) end)) do -- Nov 12: from pos, so a raised Shield wall facing the Sloth blocks the yawn (sides/back still land)
		local d = t.root.Position - pos
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude > 0.5 and math.abs(d.Y) < 40 and fl.Unit:Dot(dir) >= math.cos(math.rad(YAWN_CONE / 2)) then
			task.delay(fl.Magnitude / YAWN_SPEED, function()
				if not (t.model.Parent and t.root.Parent) or CombatUtil.isProtected(t.model, pos) then
					if CombatUtil.barrierBlocks and CombatUtil.barrierBlocks(t.model, pos) and CombatUtil.onBarrierBlock then pcall(CombatUtil.onBarrierBlock, t.model, player, YAWN_POWER, pos) end
					return
				end
				KnockTag:tag(t.model, player)
				local push = (fl.Unit * 0.6 + dir * 0.4).Unit
				impulse(t.root, (push * YAWN_POWER + Vector3.new(0, YAWN_LIFT, 0)) * CombatUtil.knockbackScale(t.model), player, YAWN_POWER)
				local th = t.model:FindFirstChildOfClass("Humanoid")
				if th then CombatUtil.setMod(th, "sloth_drowsy", { mult = 0.6 }, 2.5) end
				pcall(function() slothFX:FireAllClients("hit", t.model) end)
				local z = slothPart(Vector3.new(1, 1, 1), CFrame.new(t.root.Position + Vector3.new(0, 3, 0)), 1)
				local ze = Instance.new("ParticleEmitter") ze.Texture = "rbxasset://textures/particles/sparkles_main.dds" ze.Color = ColorSequence.new(SLOTH_FX_COL)
				ze.Size = NumberSequence.new(0.8, 0) ze.Lifetime = NumberRange.new(0.6, 1) ze.Speed = NumberRange.new(4, 8) ze.SpreadAngle = Vector2.new(180, 180) ze.Rate = 0 ze.LightEmission = 1 ze.Parent = z ze:Emit(16)
				Debris:AddItem(z, 1.2)
			end)
		end
	end
end
local function doSloth(player, def)
	local root, char = getRoot(player)
	if not root or not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end -- v572 (Gritz): no Hibernate while dead
	local dur = def.duration or 10

	player:SetAttribute("SlothImmune", true)
	player:SetAttribute("SlothUntil", os.clock() + dur)
	-- v44: through the speed system (anchored, can't move or jump), and SlothImmune is now read by every hit (CombatUtil.isProtected)
	CombatUtil.clearMod(hum, "freeze")
	CombatUtil.setMod(hum, "sloth", { freeze = true, noJump = true, anchor = root, platformStand = true }, nil)
	local token = {} -- v298: this cast's own release (an older timer never ends a newer Hibernate)
	slothActive[player] = token
	local faceDir = root.CFrame.LookVector -- (task 4bf8c332) the yawn rolls out this way
	local zAtt, zSnd = slothZzz(root, dur)

	local conns = {}
	local function release(byTimer)
		for _, c in ipairs(conns) do c:Disconnect() end
		table.clear(conns)
		if zAtt then zAtt:Destroy() zAtt = nil end
		if zSnd then zSnd:Destroy() zSnd = nil end
		if slothActive[player] ~= token then return end
		slothActive[player] = nil
		if player and player.Parent then
			player:SetAttribute("SlothImmune", false)
			player:SetAttribute("SlothUntil", 0)
		end
		CombatUtil.clearMod(hum, "sloth")
		-- Nov 10 2026 (task 97204762, the owner 8:27 AM "Sloth, should just be him sleeping, remove the whole yawn feature"): no yawn
		-- (no cone, no push, no drowsy slow) while ReplicatedStorage.SlothNoYawn is true. Set it false = the old yawn comes back.
		local noYawn = RS:FindFirstChild("SlothNoYawn")
		if byTimer == true and not (noYawn and noYawn.Value == true) then pcall(slothYawn, player, char, root, faceDir) end
	end
	-- v298 (bug sweep): a Sloth who died (or whose body was replaced) mid-Hibernate respawned still immune for the rest of
	-- the 6 s, because only the timer ended it. The immunity now ends with the body that cast it.
	pcall(function() table.insert(conns, hum.Died:Connect(function() release(false) end)) end)
	pcall(function() table.insert(conns, player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then release(false) end end)) end) -- v570 (Gritz): round end wakes a hibernating Sloth (was stuck anchored in the lobby up to 5 s)
	pcall(function() table.insert(conns, char.Destroying:Connect(function() release(false) end)) end)
	-- (task d4ad5080, sweep) a Chronos freeze that thaws while he still sleeps let go of his anchored root (its thaw only keeps
	-- "freeze" holds), so a sleeping Sloth came unpinned for the rest of the nap. He stays pinned until he wakes.
	pcall(function() table.insert(conns, root:GetPropertyChangedSignal("Anchored"):Connect(function()
		if slothActive[player] == token and not root.Anchored and root.Parent and hum.Health > 0 and CombatUtil.hasMod(hum, "sloth") then root.Anchored = true end
	end)) end)
	task.delay(dur, function() release(true) end)
	return true
end

-- Judas: teleport directly behind the aimed player (within radius).
-- v60 (the owner, Oct 10: "Judas should always teleport behind the opponent"): Judas ALWAYS lands BEHIND the target and on
-- solid ground. Before, he went 3.5 studs straight behind, which near a pillar edge is empty air, so he fell off.
-- Now: straight behind first, stepping closer (3.5 -> 1.5 studs), then a little to the left/right of behind (30, 60 deg).
-- Only if there is no ground anywhere behind: the closest-to-behind spot BESIDE the target (never on top of them).
-- No ground anywhere near the target (they are mid-air over the void) = the ability fails and the cooldown is refunded.
local JUDAS_DISTS = { 3.5, 3, 2.5, 2, 1.5 }
local JUDAS_BEHIND = { 0, 30, -30, 60, -60 }
local JUDAS_SIDE = { 90, -90, 120, -120, 150, -150, 180 }
local function judasParams(player, tmodel)
	local ex = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "Skeletons" }) do local f = workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if tmodel then table.insert(ex, tmodel) end
	if player.Character then table.insert(ex, player.Character) end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ex
	rp.IgnoreWater = true
	return rp
end
local function rotY(v, deg)
	local a = math.rad(deg)
	local c, s = math.cos(a), math.sin(a)
	return Vector3.new(v.X * c + v.Z * s, 0, -v.X * s + v.Z * c)
end
-- returns the CFrame for Judas's root, or nil when there is no standable spot around the target
local function judasSpot(player, root, troot)
	local params = judasParams(player, troot.Parent)
	local tpos = troot.Position
	local under = workspace:Raycast(tpos, Vector3.new(0, -40, 0), params)
	local refY = under and under.Position.Y or (tpos.Y - 3) -- the floor the target stands on
	local myHum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	local lift = 3 -- R6: root centre is 3 studs above the feet
	if myHum and myHum.RigType == Enum.HumanoidRigType.R15 then lift = myHum.HipHeight + root.Size.Y / 2 end
	local lv = troot.CFrame.LookVector
	local back = Vector3.new(-lv.X, 0, -lv.Z)
	if back.Magnitude < 0.05 then back = Vector3.new(0, 0, 1) else back = back.Unit end
	local function try(deg, d)
		local dir = rotY(back, deg)
		if workspace:Raycast(tpos, dir * d, params) then return nil end -- a wall between them
		local spot = tpos + dir * d
		local hit = workspace:Raycast(Vector3.new(spot.X, tpos.Y + 2, spot.Z), Vector3.new(0, -14, 0), params)
		if not hit or hit.Normal.Y < 0.6 or math.abs(hit.Position.Y - refY) > 3 then return nil end
		-- and a bit further out too, so his feet aren't hanging over the edge
		local o2 = spot + dir * 0.5
		local hit2 = workspace:Raycast(Vector3.new(o2.X, tpos.Y + 2, o2.Z), Vector3.new(0, -14, 0), params)
		if not hit2 or math.abs(hit2.Position.Y - hit.Position.Y) > 1 then return nil end
		local p = Vector3.new(spot.X, hit.Position.Y + lift + 0.05, spot.Z)
		local dx, dz = tpos.X - p.X, tpos.Z - p.Z
		return CFrame.new(p) * CFrame.Angles(0, math.atan2(-dx, -dz), 0) -- facing the target's back
	end
	for _, deg in ipairs(JUDAS_BEHIND) do
		for _, d in ipairs(JUDAS_DISTS) do local cf = try(deg, d) if cf then return cf, deg end end
	end
	for _, deg in ipairs(JUDAS_SIDE) do
		for _, d in ipairs({ 2.5, 2, 1.5 }) do local cf = try(deg, d) if cf then return cf, deg end end
	end
	return nil
end

local function doJudas(player, def, targetUserId)
	local root = getRoot(player)
	if not root then return false end
	local radius = def.radius or 60
	-- v43: targets players AND bots; an aimed player who is out of range falls back to the nearest one in range.
	local troot
	if type(targetUserId) == "number" then
		local tp = Players:GetPlayerByUserId(targetUserId)
		local tr = tp and tp ~= player and tp:GetAttribute("InRound") and tp.Character and tp.Character:FindFirstChild("HumanoidRootPart")
		if tr and (tr.Position - root.Position).Magnitude <= radius and not CombatUtil.isProtected(tp.Character) then troot = tr end
	end
	if not troot then
		local best = CombatUtil.nearest(root.Position, player.Character, radius + 0.001, CombatUtil.notProtected)
		troot = best and best.root
	end
	if not troot then return false end
	local cf = judasSpot(player, root, troot)
	if not cf then return false, "No safe spot behind them!" end
	root.CFrame = cf
	root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	return true
end

-- Necromancer: raise a skeleton via the Necromancer system's BindableFunction.
local function doRaise(player, def)
	local necro = SSS:FindFirstChild("Necromancer")
	local bf = necro and necro:FindFirstChild("RaiseSkeleton")
	if not bf then return false end
	local ok, result = pcall(function() return bf:Invoke(player) end)
	return ok and result == true
end

local function doGrapple(player, def, _targetUserId, targetPos)
	-- The swing runs on the CLIENT (which owns the character) so it's smooth; the server
	-- only validates the click here and tells that client to start the swing.
	if typeof(targetPos) ~= "Vector3" then return false end
	local root = getRoot(player)
	if not root then return false end
	local range = def.range or 160
	local dist = (targetPos - root.Position).Magnitude
	if dist > range or dist < 4 then return false end
	grappleRemote:FireClient(player, targetPos)
	return true
end

-- SOP v347 (Tab, Oct 20 2026; the owner, Oct 19 2:40 PM: "he will belly flop in a place that knocks people back"): the Tank's BELLY FLOP
-- replaces Ground Pound (same Q / button, 16 s cooldown, radius 18, lift 35, same KnockTag kill credit, same protection rules, bots
-- hit too, Tank targets take their 50% less).
-- SOP v350 (Tab, Oct 19 2026; the owner 6:18 PM: "he should be able to aim it ... if you hold it down and aim ... make the belly jump
-- thing go in the air more like he actually goes in the air and belly flops ... like a 2 second delay ... to enemies it should also be
-- visible the circle when the ability lands and it should be like a laser red"): an AIMED, BIG belly flop. Power 70 -> 56.
-- The client (StarterPlayerScripts.TankAim) sends where he wants to land; this server decides everything:
--   * the aim point must be within 28 + 6 studs (sideways) of him or the press is refused (cooldown refunded); then it is clamped
--     to 4..28 studs. No aim (a quick tap, or another client) = forward up to 10 studs onto ground (never off a pillar edge; in place
--     if there is no ground ahead). The landing height is the top surface under the point (never water); no ground there = he
--     flies to the point and then simply falls (the player's choice).
--   0.00 s  accepted: everyone gets ReplicatedStorage.BellyFlopCast (caster, start, landing, arc height, timings, radius, ground)
--           -> other players see a red danger circle where he lands, his own client plays the crouch. He can't walk or jump.
--   0.35 s  launch: the server owns his character and flies him along the arc (apex 18-22 studs above, higher the farther he aims)
--           with a rigid AlignPosition; mid-air he can't be knocked off course (CombatUtil.knockbackScale = 0 while BellyFlopAir).
--   1.95 s  touchdown (~2.0 s after the release on his screen): everyone else within 10 studs (v352; was 18) is knocked out (56) + up (35), smoke
--           cloud + boom + shake (unchanged v349 FX). Then 0.6 s recovery (still frozen), then his client owns his character again.
-- Nothing happens if he died, left the round, the round froze or he lost the Tank blessing before the belly hits.
local FLOP_MIN, FLOP_MAX, FLOP_TAP, FLOP_SLACK = 4, 100, 10, 6 -- task 1bcaddee (Oct 23 2026, the owner "make them better"): 28 -> 100, the flop now reaches the next pillar (~88 away)
local FLOP_WINDUP, FLOP_AIR, FLOP_RECOVER = 0.35, 1.6, 0.6
local FLOP_FALL_WAIT = 1.2 -- no ground at the target: how long a fall may still count as the landing
local flopFx = RS:FindFirstChild("BellyFlopImpact")
if not flopFx then
	flopFx = Instance.new("RemoteEvent")
	flopFx.Name = "BellyFlopImpact"
	flopFx.Parent = RS
end
local flopCast = RS:FindFirstChild("BellyFlopCast")
if not flopCast then
	flopCast = Instance.new("RemoteEvent")
	flopCast.Name = "BellyFlopCast"
	flopCast.Parent = RS
end
local function flopStillOk(player, char, hum)
	return player.Parent ~= nil and player.Character == char and char.Parent ~= nil and hum.Parent ~= nil and hum.Health > 0
		and player:GetAttribute("InRound") and not player:GetAttribute("RoundFrozen") and KitManager:getKitName(player) == "Tank"
		and type(char:GetAttribute("ChronosStasis")) ~= "number" -- (task 4bf8c332 sweep: Chronos's freeze mid-flop lets go; no mid-air belly impact)
end
local function flopApex(dist) return 18 + math.clamp(dist, 0, FLOP_MAX) / FLOP_MAX * 20 end -- (task 1bcaddee: 18-38, higher for the long flops over a gap)
-- the arc (same formula as the aim arc on his screen): straight line + a parabola bump of height hb
local function flopPath(p0, p1, hb, u) return p0:Lerp(p1, u) + Vector3.new(0, 4 * hb * u * (1 - u), 0) end
local function flopRay()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "AbilityFX" }) do local f = workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	rp.FilterDescendantsInstances = ex
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function isWater(hit)
	return hit.Material == Enum.Material.Water or (hit.Instance ~= nil and string.find(string.lower(hit.Instance.Name), "water", 1, true) ~= nil)
end
-- top of the ground at (x, z), searched from a bit above him down; nil = no ground there (water / nothing)
local function flopGroundY(x, z, fromY, rp)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 22, z), Vector3.new(0, -120, 0), rp)
	if hit and not isWater(hit) then return hit.Position.Y end
	return nil
end
-- task 4bf8c332 (Oct 23 2026): pillar snap. With the 100-stud reach most aims at a far pillar land a little short or wide, over the
-- sea. When there is no ground at the aimed point, the flop goes to the nearest safe spot on a pillar top within 30 degrees of the
-- aim and inside the reach (the same snap draws the circle on his screen); a spot 3 studs from an edge is pushed inward.
local function flopSafe(x, z, gy, fromY, rp)
	for _, o in ipairs({ Vector3.new(3, 0, 0), Vector3.new(-3, 0, 0), Vector3.new(0, 0, 3), Vector3.new(0, 0, -3) }) do
		local g2 = flopGroundY(x + o.X, z + o.Z, fromY, rp)
		if not g2 or math.abs(g2 - gy) > 2.5 then return false end
	end
	return true
end
-- a spot near a pillar edge moves to the nearest spot within 9 studs that has 3 studs of ground on every side
local function flopSettle(x, z, gy, here, rp)
	if flopSafe(x, z, gy, here.Y, rp) then return x, z, gy end
	for _, r in ipairs({ 3, 6, 9 }) do
		for a = 0, 315, 45 do
			local px, pz = x + math.cos(math.rad(a)) * r, z + math.sin(math.rad(a)) * r
			local g2 = flopGroundY(px, pz, here.Y, rp)
			if g2 and g2 <= here.Y + 20 and math.abs(g2 - gy) < 4 and flopSafe(px, pz, g2, here.Y, rp) then return px, pz, g2 end
		end
	end
	return x, z, gy
end
local function flopSnap(here, dir, want, rp)
	local best, bestD = nil, math.huge
	for a = -30, 30, 5 do
		local d2 = (CFrame.Angles(0, math.rad(a), 0) * dir)
		for r = FLOP_MIN + 8, FLOP_MAX, 4 do
			local x, z = here.X + d2.X * r, here.Z + d2.Z * r
			local gy = flopGroundY(x, z, here.Y, rp)
			if gy and gy <= here.Y + 20 then
				local dd = (Vector3.new(x, 0, z) - Vector3.new(want.X, 0, want.Z)).Magnitude
				if dd < bestD then best, bestD = { x = x, z = z, gy = gy, d = d2, r = r }, dd end
			end
		end
	end
	if not best then return nil end
	local sx, sz, sgy = flopSettle(best.x, best.z, best.gy, here, rp)
	if sx then return sx, sz, sgy, (Vector3.new(sx, 0, sz) - Vector3.new(here.X, 0, here.Z)).Magnitude, best.d end
	return best.x, best.z, best.gy, best.r, best.d
end
-- where he lands: returns landing HRP position, ground point (or nil), horizontal distance, direction; nil + why = refuse
local function flopTarget(char, root, aim)
	local here = root.Position
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
	local rp = flopRay()
	local hum = char:FindFirstChildOfClass("Humanoid")
	local feetOff = 3
	local gHere = flopGroundY(here.X, here.Z, here.Y - 2, rp)
	if gHere and here.Y - gHere > 1.5 and here.Y - gHere < 6 then feetOff = here.Y - gHere
	elseif hum and hum.HipHeight > 0 then feetOff = hum.HipHeight + root.Size.Y / 2 end
	local dir, dist
	if aim ~= nil then
		if typeof(aim) ~= "Vector3" or aim.X ~= aim.X or aim.Y ~= aim.Y or aim.Z ~= aim.Z then return nil, "Can't aim there!" end
		local d = Vector3.new(aim.X - here.X, 0, aim.Z - here.Z)
		if d.Magnitude > FLOP_MAX + 60 or math.abs(aim.Y - here.Y) > 120 then return nil, "Too far!" end -- (task 4bf8c332: a bit past the reach is clamped + snapped, not refused)
		dir = d.Magnitude > 0.05 and d.Unit or look
		dist = math.clamp(d.Magnitude, FLOP_MIN, FLOP_MAX)
	else
		dir, dist = look, 0
		local feetY = here.Y - feetOff
		for _, dd in ipairs({ FLOP_TAP, 8, 6, 4 }) do
			local p = here + look * dd
			local gy = flopGroundY(p.X, p.Z, here.Y - 2, rp)
			if gy and math.abs(gy - feetY) < 6 then dist = dd break end
		end
	end
	local x, z = here.X + dir.X * dist, here.Z + dir.Z * dist
	local gy = flopGroundY(x, z, here.Y, rp)
	if gy and gy > here.Y + 20 then gy = nil end
	if not gy and aim ~= nil then
		local sx, sz, sgy, sr, sd = flopSnap(here, dir, Vector3.new(x, 0, z), rp)
		if sx then x, z, gy, dist, dir = sx, sz, sgy, sr, sd end
	elseif gy and aim ~= nil and dist > FLOP_MIN + 6 then
		local sx, sz, sgy = flopSettle(x, z, gy, here, rp)
		local nd = Vector3.new(sx - here.X, 0, sz - here.Z)
		if nd.Magnitude > 1 then x, z, gy, dist, dir = sx, sz, sgy, nd.Magnitude, nd.Unit end
	end
	if gy then return Vector3.new(x, gy + feetOff, z), Vector3.new(x, gy, z), dist, dir end
	-- (task 4bf8c332, real client tk451a: aimed out to sea with the 100-stud reach he flopped into the water) past the old 28-stud
	-- reach, no pillar there = refused, cooldown kept; a short hop off his own edge is still his choice
	if aim ~= nil and dist > 34 then return nil, "No pillar there!" end
	return Vector3.new(x, here.Y, z), nil, dist, dir
end
local function flopImpact(player, def, char, root)
	local pos = root.Position
	for _, e in ipairs(CombatUtil.inRadius(pos, char, def.radius or 10, CombatUtil.notProtected)) do
		KnockTag:tag(e.model, player)
		local dir = (e.root.Position - pos)
		dir = Vector3.new(dir.X, 0, dir.Z)
		if dir.Magnitude < 0.1 then dir = root.CFrame.LookVector * Vector3.new(1, 0, 1) end
		if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
		local dmgM = CombatUtil.dmgHit and CombatUtil.dmgHit(e.model, def.power or 56) or 1 -- Nov 10 2026 DAMAGE %: x(1 + %/100), then +12%
		impulse(e.root, (dir.Unit * (def.power or 56) + Vector3.new(0, 35, 0)) * CombatUtil.knockbackScale(e.model) * dmgM, player, def.power or 56) -- Tank targets 50% less
	end
	local fx = SSS:FindFirstChild("AbilityFX")
	local castEv = fx and not fx.Disabled and fx:FindFirstChild("Cast")
	if castEv then castEv:Fire(player, "Tank", { kind = "bellyflop_impact", radius = def.radius or 10 }, pos) end
	flopFx:FireAllClients(pos, def.radius or 10, player)
end
local function doBellyFlop(player, def, _, aim)
	local root, char = getRoot(player)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return false end
	if char:GetAttribute("BellyFlop") then return false end
	local land, ground, dist, dir = flopTarget(char, root, aim)
	if not land then return false, ground end
	local start = root.Position
	local hb = flopApex(dist) + math.abs(land.Y - start.Y) / 2
	char:SetAttribute("BellyFlop", true)
	CombatUtil.setMod(hum, "ability_flop", { freeze = true, noJump = true }, FLOP_WINDUP + FLOP_AIR + FLOP_RECOVER) -- can't walk off mid-flop
	flopCast:FireAllClients(player, start, land, hb, FLOP_WINDUP, FLOP_AIR, def.radius or 10, ground)
	task.spawn(function()
		local owned, att, ap, ao, savedRotate = false, nil, nil, nil, nil
		local function release()
			if ap then ap:Destroy() ap = nil end
			if ao then ao:Destroy() ao = nil end
			if att then att:Destroy() att = nil end
			if savedRotate ~= nil and hum.Parent then hum.AutoRotate = savedRotate savedRotate = nil end
			if char.Parent then char:SetAttribute("BellyFlopAir", nil) end
		end
		local ok, err = pcall(function()
			task.wait(FLOP_WINDUP)
			if not flopStillOk(player, char, hum) or not root.Parent then return end
			local p0 = root.Position
			owned = pcall(function() root:SetNetworkOwner(nil) end)
			att = Instance.new("Attachment")
			att.Name = "SOPBellyFlopAtt"
			att.Parent = root
			ap = Instance.new("AlignPosition")
			ap.Name = "SOPBellyFlop"
			ap.Mode = Enum.PositionAlignmentMode.OneAttachment
			ap.Attachment0 = att
			ap.RigidityEnabled = true
			ap.Position = p0
			ap.Parent = root
			ao = Instance.new("AlignOrientation")
			ao.Name = "SOPBellyFlopTurn"
			ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
			ao.Attachment0 = att
			ao.RigidityEnabled = true
			ao.CFrame = CFrame.lookAt(Vector3.new(), dir)
			ao.Parent = root
			savedRotate = hum.AutoRotate
			hum.AutoRotate = false
			char:SetAttribute("BellyFlopAir", true)
			local t0 = os.clock()
			while true do
				local u = (os.clock() - t0) / FLOP_AIR
				if u >= 1 then break end
				if not flopStillOk(player, char, hum) or not root.Parent then release() return end
				ap.Position = flopPath(p0, land, hb, u)
				task.wait()
			end
			ap.Position = land
			release()
			if not flopStillOk(player, char, hum) or not root.Parent then return end
			do local WC = rawget(_G, "SOPWorldClock") if WC and WC.heldSince and WC.heldSince(t0) > 0 then return end end -- (Tab, Oct 31 sweep) a Chronos freeze caught him mid-air: he was let go there, no mid-air belly impact after the thaw
			if ground then
				root.AssemblyLinearVelocity = Vector3.new()
				flopImpact(player, def, char, root)
			else
				-- no ground at the target: he falls from there; a landing within FLOP_FALL_WAIT still counts
				root.AssemblyLinearVelocity = Vector3.new(0, -25, 0)
				local t1 = os.clock()
				while os.clock() - t1 < FLOP_FALL_WAIT do
					task.wait()
					if not flopStillOk(player, char, hum) or not root.Parent then return end
					if hum.FloorMaterial ~= Enum.Material.Air then flopImpact(player, def, char, root) break end
				end
			end
			task.wait(FLOP_RECOVER)
		end)
		if not ok then warn("[KitAbilityHandler] Belly Flop: " .. tostring(err)) end
		pcall(release)
		if owned and player.Parent and root.Parent and char.Parent then pcall(function() root:SetNetworkOwner(player) end) end
		if char.Parent then char:SetAttribute("BellyFlop", nil) end
	end)
	return true
end

local FAIL_MSG = { judas = "No target in range!", raise = "Can't raise right now!", grapple = "Too far!" }

local DISPATCH = {
	jump = doJump, speed = doSpeed, buff = doBuff,
	invis = doInvis, glide = doGlide, shield = doShield,
	knock = doKnock, pull = doPull, slow = doSlow,
	blink = doBlink, sloth = doSloth, judas = doJudas, raise = doRaise,
	grapple = doGrapple,
	bellyflop = doBellyFlop, -- SOP v347: the Tank
}

remote.OnServerEvent:Connect(function(player, targetUserId, targetPos)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "UseKitAbility", 8, 1) then return end
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end -- v58: nothing before GO!
	do local ch = player.Character if ch and type(ch:GetAttribute("ChronosStasis")) == "number" then return end end -- SOP v390: frozen by Chronos's Temporal Stasis = no blessing
	do local ch = player.Character if ch and (tonumber(ch:GetAttribute("SOPTimeStopUntil")) or 0) > os.clock() then return end end -- (Tab, Oct 31 sweep) frozen in time by a Clock Bomb = no blessing (same rule as the other blessing servers)

	local kitName = KitManager:getKitName(player)
	local def = KitAbilities[kitName]
	if not def then return end

	-- grapple target must be a real surface the player can actually see within range
	if def.kind == "grapple" then
		if typeof(targetPos) ~= "Vector3" then return end
		if targetPos.X ~= targetPos.X or targetPos.Y ~= targetPos.Y or targetPos.Z ~= targetPos.Z then return end -- v92: NaN passed the range check
		local root = getRoot(player)
		if not root then return end
		if (targetPos - root.Position).Magnitude > (def.range or 160) + 5 then return end
	end

	-- Nov 10 2026 (task deafae32, the owner 10:34 AM Seraph rework): with RS.SeraphV2 on, her press (the PC ability square; Q / Y /
	-- the phone button go to her client directly) toggles flight v2 on her client; the 6 s flight meter lives in
	-- ServerScriptService.SeraphFlightServer, so there is no cooldown here. Switch off = the old 5 s glide below.
	if kitName == "Seraph" then
		local sf = rawget(_G, "SOPSeraphFlight")
		if sf and sf.on() then
			sf.toggle(player)
			remote:FireClient(player, kitName, 0)
			return
		end
	end

	-- Toggle abilities (e.g. Keyboard Warrior air-walk): press to turn on/off.
	if def.toggle then
		if def.kind == "airwalk" then
			if AirWalk:isActive(player) then
				AirWalk:stop(player)
			else
				AirWalk:start(player)
			end
		end
		remote:FireClient(player, kitName, 0)
		return
	end

	local fn = DISPATCH[def.kind]
	if not fn then return end

	-- Batch 39 (blessing mastery, Pet Simulator 99 pattern) + batch 169:
	-- the effective Q cooldown lives in KitManager.effAbilityCooldown so
	-- every blessing server uses the same formula (-2% per 10 mastery
	-- levels, cap -10% at level 50; the swift augment a further 10%).
	-- Web Shooter 6 s -> 5.4 s at max; Berserker 30 s -> 27 s at max.
	local effCd = KitManager.effAbilityCooldown(player, kitName, def.cooldown or 10)

	local uid = player.UserId
	lastUse[uid] = lastUse[uid] or {}
	local now = os.clock()
	if lastUse[uid][kitName] and now - lastUse[uid][kitName] < effCd then return end
	local prevUse = lastUse[uid][kitName]
	lastUse[uid][kitName] = now

	-- v44: an ability that FAILS (no target, out of range, no charges, error) refunds its cooldown and says why.
	local preRoot = getRoot(player)
	local prePos = preRoot and preRoot.Position
	local ok, res, why = pcall(fn, player, def, targetUserId, targetPos)
	if ok and res ~= false then
		-- v57: look-only cast effect + sound for everyone (ServerScriptService.AbilityFX; skipped if it's missing/disabled)
		local fx = SSS:FindFirstChild("AbilityFX")
		local castEv = fx and not fx.Disabled and fx:FindFirstChild("Cast")
		if castEv then castEv:Fire(player, kitName, def, prePos) end
		remote:FireClient(player, kitName, effCd) -- Batch 39: Q button shows the mastery-scaled cooldown
	else
		if not ok then warn("[KitAbilityHandler] " .. kitName .. " errored: " .. tostring(res)) end
		lastUse[uid][kitName] = prevUse
		remote:FireClient(player, kitName, 0, (ok and type(why) == "string" and why) or FAIL_MSG[def.kind] or "No target!") -- v60: an ability may say why
	end
end)

-- safety: release Sloth on death / leave so nobody stays anchored
Players.PlayerRemoving:Connect(function(player)
	lastUse[player.UserId] = nil
	slothActive[player] = nil
	if activeGrapples[player] then
		pcall(function() activeGrapples[player]:Detach() end)
		activeGrapples[player] = nil
	end
end)
print("[KitAbilityHandler] Ready")
````

## s0190-part-1

Path: `ServerScriptService/KitHandler.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `0dfa229b402d60a4378e0750fe9d3674fda7453f715c9cf96a1d1711db00ecb2`.

````lua
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local KitManager = require(script.Parent:WaitForChild("KitManager"))
local InventoryManager = require(script.Parent:WaitForChild("InventoryManager"))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))

local RARITY_ORDER = {
	Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythical = 5, Celestial = 6,
}

local KIT_RARITIES = {
	Kangaroo = "Common", Flash = "Common", Tank = "Common",
	Swimmer = "Rare", ["Hot Potato"] = "Rare", Sloth = "Rare",
	Phantom = "Epic", ["Web Shooter"] = "Epic", Builderman = "Epic",
	["Keyboard Warrior"] = "Legendary", Phoenix = "Legendary", Judas = "Legendary",
	Berserker = "Mythical", Infinity = "Mythical", Necromancer = "Mythical",
	Seraph = "Celestial", Chronos = "Celestial",
}

-- v39 (Tab, Oct 10 2026, the owner's call): Epic 50 (was 15), Legendary 100 (new), Mythic 250 (was 80).
-- v255 (the owner, Oct 14 6:32 PM): "celestial shouldnt have a pity ... a mythic pity will always give you a mythic, a legendary pity
-- will always give u a legendary, none more none less ... remove epic pity". So: NO Epic pity (EpicPityCounter is no longer read or
-- written; the saved epicPityCounter field stays in saves, ignored). Legendary pity 100 -> EXACTLY a Legendary, Mythic pity 250 ->
-- EXACTLY a Mythical (evenly among that tier's blessings), Celestial has no pity. Each counter counts rolls since that rarity or better.
local LEGENDARY_PITY_THRESHOLD = 100
local MYTHIC_PITY_THRESHOLD = 250

local function rarityRank(rarity)
	return RARITY_ORDER[rarity] or 0
end

-- v40 (the owner, Oct 10): equipping a blessing no longer touches pity. Only PerformRoll changes the pity counters.

local selectEvent = RS:FindFirstChild("SelectKit")
if not selectEvent then
	selectEvent = Instance.new("RemoteEvent")
	selectEvent.Name = "SelectKit"
	selectEvent.Parent = RS
end
selectEvent.OnServerEvent:Connect(function(player, kitName)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "SelectKit", 6, 5) then return end
	-- v43: no equips mid-round (a mid-round morph replaced the body and the round lost track of the player)
	if player:GetAttribute("InRound") then return end
	if type(kitName) == "string" and #kitName <= 60 and InventoryManager:hasKit(player, kitName) then
		KitManager:setKit(player, kitName)
		-- v250 (review fix): attribute names can't hold spaces, so "Hot Potato" / "Web Shooter" / "Keyboard Warrior" threw here on
		-- every equip and their use count never went up. Same key shape as before for one-word names (Phoenix -> KitUseCount_Phoenix).
		local useKey = "KitUseCount_" .. (string.gsub(tostring(kitName), "[^%w_]", "_"))
		player:SetAttribute(useKey, (tonumber(player:GetAttribute(useKey)) or 0) + 1)
		print("[KitHandler] " .. player.Name .. " selected " .. kitName)
	end
end)

-- Server-authoritative roll pool. Rarer kits MUST have LOWER weight.
-- Weights are relative; drop chance = weight / total. Must match RollUI.Builder.
-- v255 (the owner approved, Oct 14 6:29 PM): weights sum to 100, so weight = % per roll with no luck: tiers COMMON 60 / RARE 24 /
-- EPIC 12 / LEGENDARY 3 / MYTHICAL 0.9 / CELESTIAL 0.1 (was 20/10/5/2/0.5/0.3). The live odds UI is RollUI.RollView (same table).
local KIT_POOL = {
	-- COMMON
	{name = "Kangaroo", rarity = "COMMON", weight = 20},
	{name = "Flash", rarity = "COMMON", weight = 20},
	{name = "Tank", rarity = "COMMON", weight = 20},
	-- RARE
	{name = "Swimmer", rarity = "RARE", weight = 8},
	{name = "Hot Potato", rarity = "RARE", weight = 8},
	{name = "Sloth", rarity = "RARE", weight = 8},
	-- EPIC
	{name = "Phantom", rarity = "EPIC", weight = 4},
	{name = "Web Shooter", rarity = "EPIC", weight = 4},
	{name = "Builderman", rarity = "EPIC", weight = 4},
	-- LEGENDARY
	{name = "Keyboard Warrior", rarity = "LEGENDARY", weight = 1},
	{name = "Phoenix", rarity = "LEGENDARY", weight = 1},
	{name = "Judas", rarity = "LEGENDARY", weight = 1},
	-- MYTHICAL
	{name = "Berserker", rarity = "MYTHICAL", weight = 0.3},
	{name = "Infinity", rarity = "MYTHICAL", weight = 0.3},
	{name = "Necromancer", rarity = "MYTHICAL", weight = 0.3},
	-- CELESTIAL
	{name = "Seraph", rarity = "CELESTIAL", weight = 0.05},
	{name = "Chronos", rarity = "CELESTIAL", weight = 0.05},
}

local RARITY_RANK = {
	COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6,
}

-- Luck (Tab, Oct 2026): SuperLuck keeps its +50% on MYTHICAL/CELESTIAL. The 2x Luck pass (Pass_Luck2x) and the
-- server-wide Global 2x Luck (workspace attribute GlobalLuck2x, set by ServerScriptService.GlobalLuck while an owner
-- is in the server) each double the weight of LEGENDARY, MYTHICAL and CELESTIAL. They stack (both = 4x).
local LUCKY = { LEGENDARY = true, MYTHICAL = true, CELESTIAL = true }
local function luckWeight(player, k)
	local weight = k.weight
	if player and player:GetAttribute("Pass_SuperLuck") and (k.rarity == "MYTHICAL" or k.rarity == "CELESTIAL") then
		weight = weight * 1.5
	end
	if LUCKY[k.rarity] then
		if player and player:GetAttribute("Pass_Luck2x") == true then weight = weight * 2 end
		if workspace:GetAttribute("GlobalLuck2x") == true then weight = weight * 2 end
	end
	return weight
end

-- v934 Luck Orb (Tab, Nov 9 2026; the owner 4:14 PM: "2x luck on their next spin"): the lobby Luck Orb (ServerScriptService.SOPLuckObby)
-- gives ONE charge (player attribute LuckOrbCharge = true, set by the server only). On the next RANDOM roll every rarity above COMMON
-- has its chance doubled and COMMON takes what is left (if doubling would pass 100 %, COMMON goes to 0 and the rest fill 100 %).
-- The roll uses the charge up (LuckOrbCharge -> false; SOPLuckObby saves that). Pity and luck-potion rolls pick an exact tier and leave
-- the charge for the next roll. Pity counters, passes, Global 2x Luck and the weights above are unchanged.
local function rollRandomKit(player)
	local cMul, nMul = 1, 1
	if player and player:GetAttribute("LuckOrbCharge") == true then
		local C, N = 0, 0
		for _, k in ipairs(KIT_POOL) do
			local w = luckWeight(player, k)
			if k.rarity == "COMMON" then C = C + w else N = N + w end
		end
		local T = C + N
		if N > 0 and C > 0 then
			if 2 * N >= T then nMul, cMul = T / N, 0 else nMul, cMul = 2, (T - 2 * N) / C end
		end
		player:SetAttribute("LuckOrbCharge", false)
	end
	local function orbWeight(k) return luckWeight(player, k) * (k.rarity == "COMMON" and cMul or nMul) end
	local total = 0
	for _, k in ipairs(KIT_POOL) do
		local weight = orbWeight(k)
		total = total + weight
	end
	local r = math.random() * total
	local acc = 0
	for _, k in ipairs(KIT_POOL) do
		local weight = orbWeight(k)
		acc = acc + weight
		if r <= acc then return k end
	end
	return KIT_POOL[1]
end

local function rollWithPityServer(player, mythicPity, legendaryPity)
	mythicPity = mythicPity or 0
	legendaryPity = legendaryPity or 0
	-- v255: the highest pity that is due wins (Mythic 250 > Legendary 100). It names ONE exact tier, never "or better".
	local pityRank = nil
	if mythicPity >= MYTHIC_PITY_THRESHOLD then
		pityRank = RARITY_RANK.MYTHICAL
	elseif legendaryPity >= LEGENDARY_PITY_THRESHOLD then
		pityRank = RARITY_RANK.LEGENDARY
	end
	local function candidatesOfRank(rank)
		local c = {}
		for _, k in ipairs(KIT_POOL) do
			if RARITY_RANK[k.rarity] == rank then table.insert(c, k) end
		end
		return c
	end
	local function pickEven(c)
		return c[math.random(1, #c)]
	end
	-- Luck potions (Tab, Oct 10 2026 fix): PotionManager sets RollLuck = "EPIC"/"LEGENDARY"/"MYTHICAL" when a luck potion is used.
	-- v255: a potion now gives EXACTLY its tier (it was "X or better", so a Mythic Potion could hand out a Celestial ~10% of the time).
	-- If a pity of a higher tier is due on the same roll, the pity's tier wins (still exact). Cleared after the roll.
	local luck = player and player:GetAttribute("RollLuck")
	local luckRank = type(luck) == "string" and RARITY_RANK[luck] or nil
	if luckRank then
		player:SetAttribute("RollLuck", nil)
		local c = candidatesOfRank(math.max(luckRank, pityRank or 0))
		if #c > 0 then return pickEven(c) end
	end
	if pityRank then
		local c = candidatesOfRank(pityRank)
		if #c > 0 then return pickEven(c) end
	end
	return rollRandomKit(player)
end

-- Main roll remote: server picks the kit, deducts the roll, and unlocks it.
local performRollFunction = Instance.new("RemoteFunction")
performRollFunction.Name = "PerformRoll"
performRollFunction.Parent = RS
performRollFunction.OnServerInvoke = function(player)
	if not AntiCheat:isSane(player) then return nil end
	if not AntiCheat:rateLimit(player, "PerformRoll", 3, 1) then return nil end
	-- v43: no rolls mid-round (a roll equips, and equipping mid-round broke elimination tracking)
	if player:GetAttribute("InRound") then return nil end
	-- v655 starter picker: pick your first blessing before any roll (StarterPickServer sets StarterPickNeeded)
	if player:GetAttribute("StarterPickNeeded") == true then return nil end

	local rolls = player:GetAttribute("Rolls") or 0
	if rolls <= 0 then return nil end

	player:SetAttribute("Rolls", rolls - 1)
	-- v255: no Epic pity; EpicPityCounter is left exactly as loaded (saved, ignored)
	local mythicPity = (player:GetAttribute("MythicPityCounter") or 0) + 1
	local legendaryPity = (player:GetAttribute("LegendaryPityCounter") or 0) + 1
	player:SetAttribute("MythicPityCounter", mythicPity)
	player:SetAttribute("LegendaryPityCounter", legendaryPity)

	local kit = rollWithPityServer(player, mythicPity, legendaryPity)
	if not kit then return nil end

	-- a hit resets its own counter and every lower one (Mythical/Celestial -> Mythic + Legendary, Legendary -> Legendary).
	-- v255: no Epic counter any more.
	local rank = RARITY_RANK[kit.rarity] or 0
	if rank >= RARITY_RANK.MYTHICAL then
		player:SetAttribute("MythicPityCounter", 0)
		player:SetAttribute("LegendaryPityCounter", 0)
	elseif rank >= RARITY_RANK.LEGENDARY then
		player:SetAttribute("LegendaryPityCounter", 0)
	end

	if not InventoryManager:hasKit(player, kit.name) then
		InventoryManager:addKit(player, kit.name)
	end
	-- v45 (the owner, Oct 10): only auto-equip the rolled kit if it's RARER than the equipped one (or nothing is equipped),
	-- so a Common roll no longer replaces an equipped Celestial.
	local current = KitManager.getKitName and KitManager:getKitName(player) or player:GetAttribute("CurrentKit")
	local currentRank = (current and current ~= "Default" and KIT_RARITIES[current]) and rarityRank(KIT_RARITIES[current]) or 0
	local equipped = false
	if currentRank == 0 or rank > currentRank then
		KitManager:setKit(player, kit.name)
		equipped = true
	end

	local rollSpentHook = script.Parent:FindFirstChild("RollSpent")
	if rollSpentHook then rollSpentHook:Fire(player) end

	return {name = kit.name, rarity = kit.rarity, equipped = equipped}
end

-- Legacy SpendRoll remote kept only for backwards compatibility.
-- New rolls should use PerformRoll so results are server-authoritative.
local spendRollEvent = RS:FindFirstChild("SpendRoll")
if not spendRollEvent then
	spendRollEvent = Instance.new("RemoteEvent")
	spendRollEvent.Name = "SpendRoll"
	spendRollEvent.Parent = RS
end

-- Daily free roll remote
local dailyRollEvent = RS:FindFirstChild("ClaimDailyRoll")
if not dailyRollEvent then
	dailyRollEvent = Instance.new("RemoteEvent")
	dailyRollEvent.Name = "ClaimDailyRoll"
	dailyRollEvent.Parent = RS
end
-- In-flight lock so a rapid double-fire can't pass the date check twice.
local dailyRollClaiming = {}

-- v48 (Tab, Oct 10 2026): the daily +1 is replaced by the Free Rolls panel (InviteRewards: 10 Rolls every 24 h).
-- The remote and the code stay for rollback; set DAILY_ROLL_ENABLED = true to turn the old +1 back on.
local DAILY_ROLL_ENABLED = false
dailyRollEvent.OnServerEvent:Connect(function(player)
	if not DAILY_ROLL_ENABLED then return end
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ClaimDailyRoll", 5, 60) then return end

	local uid = player.UserId
	if dailyRollClaiming[uid] then return end

	local today = os.date("%Y-%m-%d")
	local claimed = player:GetAttribute("DailyRollClaimedDate")
	if claimed == today then return end

	dailyRollClaiming[uid] = true
	-- mark FIRST, then grant
	player:SetAttribute("DailyRollClaimedDate", today)
	player:SetAttribute("Rolls", (player:GetAttribute("Rolls") or 0) + 1)
	dailyRollClaiming[uid] = nil
end)

Players.PlayerRemoving:Connect(function(player)
	dailyRollClaiming[player.UserId] = nil
end)

-- Starter values and saved/default data are owned by DataManager.
-- Do NOT assign coins/rolls/kits here, or saved data can be clobbered.
````

## s0191-part-1

Path: `ServerScriptService/KitManager.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `8cb61a681a1a774443569ad740d1e01a059ea91a587c0246525952efc1294e0c`.

````lua
local KitManager = {}
local playerKits = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Cosmetic avatar builder (optional: skipped if it fails to load).
local KitAvatarBuilder = nil
task.spawn(function()
	local m = ReplicatedStorage:WaitForChild("KitAvatarBuilder", 10)
	if m then
		local ok, mod = pcall(require, m)
		if ok then KitAvatarBuilder = mod end
	end
end)

--[[
	KITS — stats are relative to the base (16 walk, 50 jump, mass 1.0).
	mass = knockback resistance: HIGHER = harder to push off (good), LOWER = flies further (risky).
	Rarity guides overall power, but every kit keeps a clear identity (speed / jump / heavy / ability).
--]]
KitManager.Kits = {
	-- COMMON: simple, one clear strength
	Default = {name = "Default", walkSpeedBonus = 0, jumpPowerBonus = 0, mass = 1.0},
	Kangaroo = {name = "Kangaroo", walkSpeedBonus = 2, jumpPowerBonus = 25, mass = 0.7},
	Flash = {name = "Flash", walkSpeedBonus = 9, jumpPowerBonus = 0, mass = 0.55},
	Tank = {name = "Tank", walkSpeedBonus = -3, jumpPowerBonus = -4, mass = 2.2},

	-- RARE: a clear niche, mild downside
	Swimmer = {name = "Swimmer", walkSpeedBonus = 3, jumpPowerBonus = 6, mass = 0.9},
	["Hot Potato"] = {name = "Hot Potato", walkSpeedBonus = 1, jumpPowerBonus = 4, mass = 1.3},
	Sloth = {name = "Sloth", walkSpeedBonus = -4, jumpPowerBonus = 5, mass = 0.9}, -- lie down: immune, immobile. v323 (the owner OK'd Oct 18: "a sloth should be more slow than fast"): walk 12 (was +2 = 18), sprint 16.5

	-- EPIC: solid all-rounders with utility
	Phantom = {name = "Phantom", walkSpeedBonus = 5, jumpPowerBonus = 8, mass = 0.6},
	["Web Shooter"] = {name = "Web Shooter", walkSpeedBonus = 4, jumpPowerBonus = 16, mass = 0.7},
	Builderman = {name = "Builderman", walkSpeedBonus = 1, jumpPowerBonus = 7, mass = 0.95},

	-- LEGENDARY: strong + utility
	["Keyboard Warrior"] = {name = "Keyboard Warrior", walkSpeedBonus = 3, jumpPowerBonus = 8, mass = 0.85},
	Phoenix = {name = "Phoenix", walkSpeedBonus = 4, jumpPowerBonus = 10, mass = 0.8}, -- second chance
	Judas = {name = "Judas", walkSpeedBonus = 4, jumpPowerBonus = 8, mass = 0.7}, -- blink behind a targeted foe

	-- MYTHICAL: high-end
	Berserker = {name = "Berserker", walkSpeedBonus = 3, jumpPowerBonus = 6, mass = 1.15},
	Infinity = {name = "Infinity", walkSpeedBonus = 2, jumpPowerBonus = 12, mass = 0.7},
	Necromancer = {name = "Necromancer", walkSpeedBonus = 2, jumpPowerBonus = 8, mass = 0.85}, -- raise skeletons

	-- CELESTIAL: the best — strong but still fair
	Seraph = {name = "Seraph", walkSpeedBonus = 7, jumpPowerBonus = 26, mass = 0.5},
	Chronos = {name = "Chronos", walkSpeedBonus = 6, jumpPowerBonus = 18, mass = 0.55},
}

local KitMorph = nil
task.spawn(function()
	local ok, mod = pcall(require, game:GetService("ServerScriptService"):WaitForChild("KitMorph", 10))
	if ok then KitMorph = mod end
end)

function KitManager:setKit(player, kitName)
	if self.Kits[kitName] then
		playerKits[player] = kitName
		player:SetAttribute("CurrentKit", kitName)
		-- Only morph into the kit avatar while IN A ROUND. In the lobby the player
		-- keeps their normal avatar.
		if KitMorph then
			if player:GetAttribute("InRound") then
				task.spawn(function() KitMorph.equip(player, kitName) end)
			elseif KitMorph.isMorphed(player) then
				task.spawn(function() KitMorph.unequip(player) end)
			end
		end
		return true
	end
	return false
end

-- Morph into the equipped kit when a round starts; revert when it ends.
local function watchInRound(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if not KitMorph then return end
		if player:GetAttribute("InRound") then
			task.spawn(function()
				local kit = KitManager:getKitName(player)
				if kit then KitMorph.equip(player, kit) end
			end)
		else
			task.spawn(function()
				if KitMorph.isMorphed(player) then KitMorph.unequip(player) end
			end)
		end
	end)
end

function KitManager:getKitName(player)
	return playerKits[player] or "Default"
end

function KitManager:getKit(player)
	return self.Kits[playerKits[player] or "Default"]
end

-- Batch 169: the effective Q cooldown for a player (blessing mastery + the
-- swift augment) — the same formula KitAbilityHandler + the BlessingsView
-- chip use. Base is the caller's own cooldown number, so each blessing
-- server keeps its numbers; this only scales them. Mastery: -2% per 10
-- mastery levels, cap -10% at level 50 (100 XP per level). Swift: a
-- further 10% off.
function KitManager.effAbilityCooldown(player, kitName, baseCd)
	baseCd = tonumber(baseCd) or 10
	local mxp = tonumber(player:GetAttribute("MasteryXP_" .. string.gsub(kitName, "[^%w_]", "_"))) or 0
	local mLevel = math.floor(mxp / 100)
	local mReduce = math.min(0.10, math.floor(mLevel / 10) * 0.02)
	local eff = baseCd * (1 - mReduce)
	if player:GetAttribute("SOPAug") == "swift" then eff = eff * 0.9 end
	return eff
end

-- v280: the place's base jump height (StarterPlayer.CharacterJumpHeight, 7.2 in this place)
local function baseJumpHeight()
	local ok, h = pcall(function() return game:GetService("StarterPlayer").CharacterJumpHeight end)
	if ok and type(h) == "number" and h > 0 then return h end
	return 7.2
end

function KitManager:applyKit(player)
	local kit = self:getKit(player)
	local char = player.Character
	if not char then task.wait(0.3); char = player.Character end
	if not char then return end
	local hum = char:FindFirstChildWhichIsA("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if hum then
		hum.WalkSpeed = 16 + (kit.walkSpeedBonus or 0)
		hum.JumpPower = 50 + (kit.jumpPowerBonus or 0)
		-- v280 (the owner OK'd, Oct 15): the place jumps by JumpHeight (StarterPlayer.CharacterUseJumpPower = false), so on a normal
		-- (non-morph) body the JumpPower line above did nothing and every kit jumped the base 7.2. The 3 morph rigs (Kangaroo,
		-- Tank, Seraph) have UseJumpPower = true and are unchanged. For the rest, the same bonus as a height: a jump power of
		-- 50 + bonus goes (50 + bonus) / 50 times as fast, so (that)^2 times as high. Bonus 0 = exactly the base height.
		if not hum.UseJumpPower then
			local r = (50 + (kit.jumpPowerBonus or 0)) / 50
			hum.JumpHeight = baseJumpHeight() * r * r
		end
	end
	if root and kit.mass then
		root.CustomPhysicalProperties = PhysicalProperties.new(kit.mass, 0.7, 0.5)
	end
	-- avatar morphing is handled by KitMorph (R6 kit rigs), not block armor
end

function KitManager:resetStats(player)
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildWhichIsA("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if hum then
		-- v44: end any speed effects (slow/freeze/boost) left over from the round before resetting
		local cs = game:GetService("ServerScriptService"):FindFirstChild("CombatUtil")
		if cs then pcall(function() require(cs).clearAll(hum) end) end
		hum.WalkSpeed = 16; hum.JumpPower = 50
		if not hum.UseJumpPower then hum.JumpHeight = baseJumpHeight() end -- v280: undo the kit's jump height bonus
	end
	if root then root.CustomPhysicalProperties = PhysicalProperties.new(1.0, 0.7, 0.5) end
	if KitAvatarBuilder then
		pcall(function() KitAvatarBuilder.clear(char) end)
	end
end

-- Watch InRound so the kit avatar is applied during rounds and removed in the lobby.
local function hookChar(player)
	watchInRound(player)
	player.CharacterAdded:Connect(function(char)
		-- a fresh (normal) character spawned - if still in a round, re-morph into the kit
		task.wait(0.4)
		if KitMorph and player:GetAttribute("InRound") and not KitMorph.isMorphed(player) then
			local kit = KitManager:getKitName(player)
			if kit then task.spawn(function() KitMorph.equip(player, kit) end) end
		end
	end)
end
Players.PlayerAdded:Connect(hookChar)
for _, player in ipairs(Players:GetPlayers()) do
	hookChar(player)
end

-- v59: forget a player's kit entry when they leave
Players.PlayerRemoving:Connect(function(p) playerKits[p] = nil end)

return KitManager
````

## s0192-part-1

Path: `ServerScriptService/KitMorph.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `59283338d14e7e4451f1f47609698e9e4898bbab0175735f7539efb9994ea8c1`.

````lua
-- KitMorph — swaps the player into an R6 kit-morph rig (and back).
-- Players keep their normal R15 avatar; equipping a kit turns them into that kit's character.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KitMorph = {}
local morphing = {} -- [player] = true while a swap is in progress

-- tell the client to re-point their camera (created once)
local camEvent = ReplicatedStorage:FindFirstChild("KitMorphCamera")
if not camEvent then
	camEvent = Instance.new("RemoteEvent")
	camEvent.Name = "KitMorphCamera"
	camEvent.Parent = ReplicatedStorage
end

local function getRigFolder()
	return ServerStorage:FindFirstChild("KitRigs")
end

local function snapshotTools(player)
	local tools = {}
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, t in ipairs(backpack:GetChildren()) do
			if t:IsA("Tool") then table.insert(tools, t) end
		end
	end
	return tools
end

function KitMorph.equip(player, kitName)
	if morphing[player] then return false end
	if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then return false end
	if player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health <= 0 then return false end
	if player:GetAttribute("ActiveKit") == kitName then return false end

	local folder = getRigFolder()
	local rig = folder and folder:FindFirstChild(kitName)
	if not rig then return false end

	morphing[player] = true

	local oldChar = player.Character
	local hrp = oldChar:FindFirstChild("HumanoidRootPart")
	local savedCFrame = hrp.CFrame
	local savedHealthPct = 1
	local oldHum = oldChar:FindFirstChildOfClass("Humanoid")
	if oldHum then savedHealthPct = oldHum.Health / math.max(oldHum.MaxHealth, 1) end

	-- detach tools so they don't get destroyed with the old character
	local tools = snapshotTools(player)
	local equipped = oldChar:FindFirstChildOfClass("Tool")
	for _, t in ipairs(tools) do
		if t.Parent then t.Parent = player end
	end
	if equipped and equipped.Parent then equipped.Parent = player end

	local newChar = rig:Clone()
	newChar.Name = player.Name
	newChar.Parent = workspace
	newChar:PivotTo(savedCFrame)

	-- Roblox only copies StarterCharacterScripts into a normally-spawned character.
	-- Since we swap the character ourselves, copy them in manually so character-local
	-- scripts (BackpackUI hotbar, Flight, etc.) still load on the morph.
	local scs = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
	if scs then
		for _, c in ipairs(scs:GetChildren()) do
			if c:IsA("BaseScript") then
				c:Clone().Parent = newChar
			end
		end
	end

	player.Character = newChar
	player:SetAttribute("ActiveKit", kitName)

	-- restore health + tools
	local newHum = newChar:FindFirstChildOfClass("Humanoid")
	if newHum then
		newHum.Health = math.clamp(savedHealthPct * newHum.MaxHealth, 1, newHum.MaxHealth)
		-- lift the camera aim to the MESH's visual head (the mesh is taller than canonical R6)
		local camOff = newChar:GetAttribute("CameraLift")
		if typeof(camOff) == "number" then
			newHum.CameraOffset = Vector3.new(0, camOff, 0)
		elseif newChar:FindFirstChild("Skin_Head") and newChar:FindFirstChild("Head") then -- v571 (Gritz): checked Torso but read Head; a missing Head crashed the morph and left the player stuck
			local delta = newChar["Skin_Head"].Position.Y - newChar["Head"].Position.Y
			newHum.CameraOffset = Vector3.new(0, delta, 0)
		end
		newHum.Died:Connect(function()
			KitMorph.unequip(player)
		end)
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, t in ipairs(tools) do
		if backpack then t.Parent = backpack end
	end
	if equipped and backpack then equipped.Parent = newChar end

	-- re-apply the kit's stats (jump/speed/mass) to the NEW morphed character -
	-- the morph swaps the character AFTER stats were set, so the rig has defaults otherwise
	task.spawn(function()
		local ok, KM = pcall(function()
			return require(game:GetService("ServerScriptService"):WaitForChild("KitManager", 5))
		end)
		if ok and KM and KM.applyKit then
			pcall(function() KM:applyKit(player) end)
		end
	end)

	-- remove the old character
	if oldChar and oldChar.Parent then oldChar:Destroy() end

	camEvent:FireClient(player, newChar)
	morphing[player] = nil
	return true
end

function KitMorph.unequip(player)
	if morphing[player] then return false end
	if not player:GetAttribute("ActiveKit") then return false end
	morphing[player] = true

	local oldChar = player.Character
	local savedCFrame = nil
	local savedHealthPct = 1
	local died = false
	if oldChar then
		local hrp = oldChar:FindFirstChild("HumanoidRootPart")
		local hum = oldChar:FindFirstChildOfClass("Humanoid")
		if hum then
			savedHealthPct = hum.Health / math.max(hum.MaxHealth, 1)
			died = hum.Health <= 0
		end
		-- Only restore the previous position when the player is still alive (e.g. swapping
		-- kits in the lobby). If they just DIED, let LoadCharacter spawn them at the lobby
		-- spawn instead of yanking them back to where they fell on the arena.
		if hrp and not died then savedCFrame = hrp.CFrame end
	end

	player:SetAttribute("ActiveKit", nil)

	-- if the player has already left, there is nothing to respawn - bail out cleanly
	if not player.Parent then
		morphing[player] = nil
		return false
	end

	local tools = snapshotTools(player)
	local equipped = oldChar and oldChar:FindFirstChildOfClass("Tool")
	if died then
		-- v92: on a DEATH the round's items go with the body (as for every normal death). They used to be carried into the
		-- respawned body's hotbar (the round's own item clear could run before this and miss them), so a knocked-out
		-- Kangaroo / Tank / Seraph walked around the lobby with a hotbar full of dead items, and the held one was left
		-- parented under the Player forever.
		for _, t in ipairs(tools) do pcall(function() t:Destroy() end) end
		if equipped then pcall(function() equipped:Destroy() end) end
		tools, equipped = {}, nil
	end
	for _, t in ipairs(tools) do
		if t.Parent then t.Parent = player end
	end
	if equipped then equipped.Parent = player table.insert(tools, equipped) end -- v92: the held tool comes back too (it was left under the Player)

	local okLoad = pcall(function() player:LoadCharacter() end)
	if not okLoad then
		morphing[player] = nil
		return false
	end

	local newChar = player.Character
	if savedCFrame and newChar then newChar:PivotTo(savedCFrame) end
	-- LoadCharacter's new character doesn't run this module's equip, so just restore tools
	task.defer(function()
		local backpack = player:FindFirstChildOfClass("Backpack")
		for _, t in ipairs(tools) do
			if backpack then pcall(function() t.Parent = backpack end) end -- v92: a tool destroyed meanwhile can't error the restore
		end
	end)

	camEvent:FireClient(player, newChar)
	morphing[player] = nil
	return true
end

function KitMorph.isMorphed(player)
	return player:GetAttribute("ActiveKit") ~= nil
end

Players.PlayerRemoving:Connect(function(player)
	morphing[player] = nil
end)

return KitMorph
````

## s0193-part-1

Path: `ServerScriptService/KnockTag.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e92e9ceeea5efccf8c78cd76f53f2a3638d7eaeef015eb6ca276f6b0886b86ee`.

````lua
-- KnockTag — records WHO most recently knocked a player (pushed them off),
-- so RoundSystem can credit eliminations.
-- v229 (Tab, Oct 13 2026; the owner 9:45 PM: "the last person to hit you and if you fall off it's their kill no matter what"):
-- the last hitter no longer expires. It stays on the body for the whole life; a new hit from someone else overwrites it.
-- It is cleared when the life ends (a respawn is a fresh body with no record), when a player is placed into a new round
-- (InRound -> true) and when the round resets to the lobby (RoundStateEvent "Intermission"), so one life's hitter never
-- carries into the next. Self-hits never tag (the callers and ItemHandler's v200 wrapper drop them; who ~= targetModel below).
local Players = game:GetService("Players")
local KnockTag = {}

KnockTag.WINDOW = math.huge -- v229: no time limit (was 6 s)
KnockTag.LEGACY_WINDOW = 6 -- the old 6 s, kept for item effects that target "whoever knocked you recently" (Karma Bell)

local ATTRS = { "LastKnocker", "LastKnockTime", "LastHitBy", "LastHitTime" }
local lastHitAt = setmetatable({}, { __mode = "k" }) -- [Player] = os.clock() of the last hit on any of their bodies this life (Nov 10)

-- knocker = the Player who pushed; target = the character/part being pushed
-- v61 (Tab, Oct 10 2026): a bot can push too (knocker = the bot's Model). Its push is recorded as UserId 0, so the
-- last pusher really is the bot and nobody gets credit (bots earn nothing). LastHitBy (the knocker's character name)
-- lets a bot remember who hit it last.
function KnockTag:tag(targetModel, knocker)
	if not targetModel or not knocker then return end
	local isPlayer = typeof(knocker) == "Instance" and knocker:IsA("Player")
	local who = isPlayer and knocker.Character or knocker
	if who == targetModel then return end -- v229: never a self-hit (your own body can't be your own last hitter)
	targetModel:SetAttribute("LastKnocker", isPlayer and knocker.UserId or 0)
	targetModel:SetAttribute("LastKnockTime", os.clock())
	-- Nov 10 (economy, task c50d45ee): the same moment per PLAYER too, so the KO cash window can be read after a morph body
	-- (Kangaroo / Tank / Seraph) was already swapped for a fresh one (v92). Attribution above is unchanged.
	local victim = Players:GetPlayerFromCharacter(targetModel)
	if victim then lastHitAt[victim] = os.clock() end
	if typeof(who) == "Instance" and who ~= targetModel then
		targetModel:SetAttribute("LastHitBy", who.Name)
		targetModel:SetAttribute("LastHitTime", os.clock())
	end
end

-- Returns the Player who last knocked this model (this life; v229: no time limit unless a window is given), or nil.
-- nil when the last hitter was a bot (bots earn nothing) or has left the server.
function KnockTag:getLast(targetModel, window)
	if not targetModel then return nil end
	local uid = targetModel:GetAttribute("LastKnocker")
	local t = targetModel:GetAttribute("LastKnockTime")
	if not uid or not t then return nil end
	if os.clock() - t > (window or KnockTag.WINDOW) then return nil end
	if uid == 0 then return nil end
	return Players:GetPlayerByUserId(uid)
end

-- Nov 10 (economy, task c50d45ee): seconds since the last hit on this Player (any body this life) or this model (a bot);
-- nil when nothing hit it. Read by CoinHandler for the 15 s KO cash window; nothing else changes because of it.
function KnockTag:lastKnockAge(target)
	if typeof(target) ~= "Instance" then return nil end
	local t
	if target:IsA("Player") then
		t = lastHitAt[target]
		local ch = target.Character
		local ct = ch and ch:GetAttribute("LastKnockTime")
		if ct and (not t or ct > t) then t = ct end
	else
		t = target:GetAttribute("LastKnockTime")
	end
	if not t then return nil end
	return os.clock() - t
end

-- v229: wipe a body's hit record (a new life / a new round)
function KnockTag:clear(targetModel)
	if typeof(targetModel) ~= "Instance" then return end
	local owner = Players:GetPlayerFromCharacter(targetModel)
	if owner then lastHitAt[owner] = nil end
	for _, a in ipairs(ATTRS) do
		if targetModel:GetAttribute(a) ~= nil then targetModel:SetAttribute(a, nil) end
	end
end

-- v229: per-life reset hooks (attribution only; nothing here moves, hurts or times anything)
do
	local function hookPlayer(plr)
		plr:GetAttributeChangedSignal("InRound"):Connect(function()
			if plr:GetAttribute("InRound") == true then lastHitAt[plr] = nil pcall(KnockTag.clear, KnockTag, plr.Character) end -- placed into a new round
		end)
	end
	Players.PlayerAdded:Connect(hookPlayer)
	for _, plr in ipairs(Players:GetPlayers()) do hookPlayer(plr) end
	task.spawn(function()
		local ev = script.Parent and script.Parent:WaitForChild("RoundStateEvent", 60)
		if not (ev and ev:IsA("BindableEvent")) then return end
		ev.Event:Connect(function(state)
			if state ~= "Intermission" then return end -- the round reset to the lobby
			for _, plr in ipairs(Players:GetPlayers()) do lastHitAt[plr] = nil pcall(KnockTag.clear, KnockTag, plr.Character) end
			local bots = workspace:FindFirstChild("Bots")
			if bots then for _, b in ipairs(bots:GetChildren()) do pcall(KnockTag.clear, KnockTag, b) end end
		end)
	end)
end

return KnockTag
````

## s0194-part-1

Path: `ServerScriptService/LabItemsNov15Server.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `893cd44d39d1caf06564029fcb222df06c831553b209d762914957c109ac3867`.

````lua
-- LabItemsNov15Server (ServerScriptService Script, Nov 15 2026 overnight, content lane): server side of the 30 new
-- items from ReplicatedStorage.ItemSystem.ExtraDefs_OvernightNov15. Same framework contract as LabItemsR4Server /
-- PillarItemsNov12Server: this script ONLY adds mechanics to _G.SOPLabItems.HANDLERS, so ItemHandler.perform's gating
-- (in-round, GO!, frozen/silenced/sticky-hands, rate limit) runs first and every push goes through
-- _G.SOPItemsNov9.hit -> ItemHandler.pushItem (Shield barrier, protection, kill credit, Tank/Berserker scale intact).
-- Status effects compose through CombatUtil.setMod with n15_* ids and durations (auto-restore, no direct
-- WalkSpeed/Jump writes). No core/shared source edited. SWITCH: the Tools (ReplicatedStorage.NewItemsNov15).
local task = (function() local ok, Wc = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(Wc) == "table" and Wc.task or task end)()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and Lab.onCd and N9 and N9.hit and N9.pillars then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then warn("[N15] LabItemsServer / Nov9 items not running; Nov 15 items inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local IS = RS:WaitForChild("ItemSystem")
local Sh = require(IS:WaitForChild("N15Shared"))
local DeployableSupport = require(IS:WaitForChild("DeployableSupport"))
local Contact = require(IS:WaitForChild("ItemCombat"))
local playerDashes = {}
local WC = nil
pcall(function() WC = require(SSS:WaitForChild("SOPWorldClock", 5)) end)

local gen = 0 -- effect generation: clearRound bumps it; every delayed callback captures it and dies with it
local tetherSeq, projSeq = 0, 0
-- the live switch (ReplicatedStorage.NewItemsNov15, owned by NewItemsNov15ToolsBoot): off = every use refuses.
-- Truthful control: handlers gate on it live; parked Tools only matter for the NEXT startup's pool snapshot.
local function liveOn()
	local sw = RS:FindFirstChild("NewItemsNov15")
	return sw == nil or sw.Value ~= false
end
-- Roster20 reuses these two mechanics without enabling the retired Nov15 pool.
-- Keep the old switch authoritative for every legacy item and every other handler.
local EnabledR20 = require(IS:WaitForChild("EnabledItems"))
local function rosterReuseOn(def)
	if not (def and def.roster20 == true) then return false end
	local slug = (def.id == "R20_RocketDash" and "rocket_dash") or (def.id == "R20_SnapTrap" and "snap_trap")
	return slug ~= nil and EnabledR20.isEnabled(slug)
end
-- round state: the real broadcast (RoundSystem lines 19-23): ServerScriptService.RoundStateEvent fires
-- "Intermission" (resetToLobby) and "RoundStart" (GO!). Same listener pattern as PillarItemsNov9Server: clear on
-- EITHER value, generation bumped BEFORE cleanup so no delayed blast outlives its round.
-- direct (non-N9.hit) effects respect the same defenses the game's push does: the Shield's FRONT barrier and
-- PhantomPhase (isProtected with the attacker's position), and the Tank/Berserker knockback scale for raw velocity.
local function blocked(model, fromPos) return CombatUtil.isProtected(model, fromPos) end
local function kScale(model) return CombatUtil.knockbackScale and CombatUtil.knockbackScale(model) or 1 end
local N15 = { version = 1, stats = { uses = {}, hits = {}, saves = 0, refused = 0, grants = 0 } }
_G.SOPItemsNov15 = N15
local function now() return os.clock() end
local function fxAll(...) Lab.fx:FireAllClients("n15", ...) end
local function fxTo(p, ...) if p then Lab.fx:FireClient(p, "n15", ...) end end
local flat, unitFlat, finite = Sh.flat, Sh.unitFlat, Sh.finite
local function isUse(a) return a.phase == "use" or a.phase == "release" or a.phase == "swing" end
local function stopped() return WC ~= nil and WC.stopped and WC.stopped() end
local function refuse(player, text)
	N15.stats.refused += 1
	fxTo(player, "refuse", text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, delay or 0.4)
	N15.stats.uses[def.id] = (N15.stats.uses[def.id] or 0) + 1
end
local function hit(e, dir, power, lift, knocker, ownerId, id, kind)
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, kind)
	if ok then N15.stats.hits[id] = (N15.stats.hits[id] or 0) + 1 end
	return ok
end
local function aimOf(char, root, a)
	local head = char:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local dir = (finite(a.dir) and a.dir.Magnitude > 0.3) and a.dir.Unit or root.CFrame.LookVector
	-- the origin is ALWAYS the character's head: a forged a.origin never spawns a shot past a wall or a victim
	return hp, dir, hp
end
local function alive(m)
	local hum = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and m:FindFirstChild("HumanoidRootPart") ~= nil
end
local function humOf(m) return m and m.Parent and m:FindFirstChildOfClass("Humanoid") end
-- an effect's owner still counts: alive, parented, and (for players) actually in the round
local function charActive(char)
	if not alive(char) then return false end
	local pl = Players:GetPlayerFromCharacter(char)
	if pl then return pl:GetAttribute("InRound") == true end
	return char.Parent ~= nil -- bots: BotManager:clearBots() removes them at round end
end

local function waterY()
	local PX = _G.SOPPillarExtras
	if PX and PX.waterY then local ok, y = pcall(PX.waterY) if ok and type(y) == "number" then return y end end
	return 0
end
local n15Folder = nil
local function worldFolder()
	if not n15Folder or not n15Folder.Parent then
		n15Folder = Workspace:FindFirstChild("N15Items")
		if not n15Folder then n15Folder = Instance.new("Folder") n15Folder.Name = "N15Items" n15Folder.Parent = Workspace end
	end
	return n15Folder
end
-- rays see the arena and ice walls, never fighters or other items
local function rayExcl(ownerChar)
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11CItems", "N12Items" }) do
		local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end
	end
	if ownerChar then table.insert(ex, ownerChar) end
	prm.FilterDescendantsInstances = ex
	return prm
end
local function groundAt(pos, depth, ownerChar)
	local r = Workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -(depth or 14), 0), rayExcl(ownerChar))
	return r and r.Position or nil, r
end
-- pillar model of a hit instance (Arena child), for anchor validation
local function pillarOfInst(inst)
	local arena = Workspace:FindFirstChild("Arena")
	local i = inst
	while i and arena and i.Parent ~= arena do i = i.Parent end
	return (i and arena and i.Parent == arena) and i or nil
end
local function pillarGone(m)
	return (not m) or (not m.Parent) or m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true
end

-- ===================== projectiles (server-simmed, client-drawn) =====================
local projs = {}
-- cfg: speed, grav, radius, life, onFighter(p,e)->stop?, onLand(p,ray)->stop?, onStep(p,dt), onExpire(p), noFighters
local function spawnProj(char, root, def, a, cfg)
	local origin, dir = aimOf(char, root, a)
	local o, v0 = Sh.solveV0(origin, dir, cfg.speed)
	local p = { char = char, def = def, pos = o, vel = v0, grav = cfg.grav or 60, radius = cfg.radius or 0.7,
		til = now() + (cfg.life or 3), cfg = cfg, id = def.id, dist = 0 }
	projSeq += 1
	p.token = def.id .. "#" .. projSeq
	projs[p] = true
	fxAll("shot", def.id, o, v0, p.grav, cfg.life or 3, cfg.radius or 0.7, p.token)
	return p
end
local function killProj(p, why)
	if projs[p] == nil then return end
	projs[p] = nil
	fxAll("shotEnd", p.token, p.pos, why or "gone") -- the client's visual cancels HERE, never flies on
end
local function stepProjs(dt)
	for p in pairs(projs) do
		if not p.char.Parent or stopped() then killProj(p, "gone")
		else
			local steps = 2
			local dt2 = dt / steps
			local dead = false
			for _ = 1, steps do
				if dead then break end
				p.vel = p.vel + Vector3.new(0, -p.grav * dt2, 0)
				local move = p.vel * dt2
				-- nearer contact wins: the world ray first, then only a fighter closer than the wall can be hit
				local r = Workspace:Raycast(p.pos, move, rayExcl(p.char))
				local travel = r and (r.Position - p.pos).Magnitude or move.Magnitude
				if not p.cfg.noFighters then
					local mid = p.pos + move * (math.min(travel, move.Magnitude) / math.max(move.Magnitude, 1e-4)) * 0.5
					-- barrier-aware: a shot coming FROM mid respects the Shield's front wall, not just PhantomPhase
					local e = CombatUtil.nearest(mid, p.char, math.min(p.radius + 2.0, travel + p.radius), function(en) return not CombatUtil.isProtected(en.model, mid) end)
					if e and alive(e.model) then
						-- LOS: the sweep sphere reaches around thin walls; a world ray from the shot to the target decides
						local losParams = RaycastParams.new()
						losParams.FilterType = Enum.RaycastFilterType.Exclude
						losParams.FilterDescendantsInstances = { p.char, e.model }
						local losHit = Workspace:Raycast(p.pos, e.root.Position - p.pos, losParams)
						if not losHit then
							if p.cfg.onFighter and p.cfg.onFighter(p, e) ~= false then dead = true killProj(p, "hit") end
							if dead then break end
						end
					end
				end
				p.dist += move.Magnitude
				if r then
					p.pos = r.Position
					if p.cfg.onLand and p.cfg.onLand(p, r) ~= false then dead = true killProj(p, "land") end
					if dead then break end
				else
					p.pos = p.pos + move
				end
				if p.cfg.onStep then p.cfg.onStep(p, dt2) end
				if p.cfg.track then fxAll("shotPos", p.token, p.pos, p.radius * 2.5) end -- steered/grounded: the SERVER owns the path
				if p.pos.Y < waterY() - 10 then
					fxAll("splash", p.id, p.pos)
					dead = true killProj(p, "water")
					break
				end
				if now() > p.til then
					if p.cfg.onExpire then p.cfg.onExpire(p) end
					dead = true killProj(p, "life")
					break
				end
			end
		end
	end
end

-- ===================== zones / traps / tethers / anchors / marks =====================
local zones = {}   -- { pos, r, til, tick(z,dt), onEnd(z), id }
local traps = {}   -- { pos, r, armAt, til, owner, id, onTrip(z,e), part }
local tethers = {} -- { a, b, til, max, pull, id, lastA, lastB }
local anchors = {} -- [char] = { pos, pillar, til, id, player }
local marks = {}   -- [char] = { pos, t }
local springWatch = {} -- [char] = { jumpsLeft, conn, hum }
local charConns = setmetatable({}, { __mode = "k" }) -- per-char connections (balloon bot rides etc); declared BEFORE clearRound
local switchLive = true -- switch edge detector: OFF clears pending state exactly once

local function activeRosterSnap(t)
	return t.id == "R20_SnapTrap" and EnabledR20.isEnabled("snap_trap")
end

local function clearRound(keepRosterSnap)
 table.clear(playerDashes)
	local keptParts = {}
	for p in pairs(projs) do killProj(p, "round") end
	for z in pairs(zones) do if z.onEnd then pcall(z.onEnd, z, true) end zones[z] = nil end -- fromCleanup: no damage
	for t in pairs(traps) do
		if keepRosterSnap and activeRosterSnap(t) then
			if t.part then keptParts[t.part] = true end
		else
			if t.part and t.part.Parent then t.part:Destroy() end
			traps[t] = nil
		end
	end
	for t in pairs(tethers) do tethers[t] = nil if t.token then fxAll("tetherEnd", t.id, t.token) end end
	for c in pairs(anchors) do anchors[c] = nil end
	for c, m in pairs(marks) do marks[c] = nil if m.pad and m.pad.Parent then m.pad:Destroy() end end
	for c, s in pairs(springWatch) do
		springWatch[c] = nil
		if s.conn then s.conn:Disconnect() end
		CombatUtil.clearMod(s.hum, "n15_spring") -- the double jump does NOT survive the round
	end
	for c, l in pairs(charConns) do -- effect-scoped conns only (balloon bot rides); permanent listeners survive
		for _, cn in ipairs(l) do if cn then cn:Disconnect() end end
		charConns[c] = nil
	end
	local f = Workspace:FindFirstChild("N15Items")
	if f then
		for _, child in ipairs(f:GetChildren()) do
			if not keptParts[child] then child:Destroy() end
		end
	end
end

local function stepTraps(onlyRoster)
	for t in pairs(traps) do
        if t.id == "R20_SnapTrap" and not DeployableSupport.step(t) then
            if t.part and t.part.Parent then t.part:Destroy() end
            traps[t] = nil
            continue
        end
		local held = 0
		local rosterSnap = activeRosterSnap(t)
		if rosterSnap and WC and WC.heldSince then
			held = WC.heldSince(t.clockStarted or now())
			local delta = math.max(0, held - (t.clockHeld or 0))
			t.til += delta
			t.armAt += delta
			t.clockHeld = held
		end
		local isHeld = rosterSnap and WC and WC.isHeld and WC.isHeld(t.clockStarted or now())
		if rosterSnap and not isHeld and not t.dangerArmed then
			local ring = t.part and t.part:FindFirstChild("TrapDecal")
			if ring then
				local left = t.armAt - now()
				local p = math.clamp(1-left/math.max(t.armLength,.001),0,1)
				local amount = left <= 0 and 1 or math.floor(math.min(p,.999)*8)/8
				if ring:GetAttribute("SOPDangerFill") ~= amount then ring:SetAttribute("SOPDangerFill", amount) end
				t.dangerArmed = amount == 1
			end
		end
		if (onlyRoster and not activeRosterSnap(t)) or (t.id == "R20_SnapTrap" and not activeRosterSnap(t)) or now() > t.til or (stopped() and not rosterSnap) or (t.owner and not t.owner.Parent) then
			if t.part and t.part.Parent then t.part:Destroy() end
			traps[t] = nil
		elseif not isHeld and now() >= t.armAt then
			local targetFilter = CombatUtil.notProtected
			if rosterSnap then
				targetFilter = function(candidate)
					return CombatUtil.notProtected(candidate) and alive(candidate.model)
						and math.abs(candidate.root.Position.Y - t.pos.Y) < 4
				end
			end
			local e = CombatUtil.nearest(t.pos, t.owner, t.r, targetFilter)
			if e and alive(e.model) and math.abs(e.root.Position.Y - t.pos.Y) < 4 then
				if t.part and t.part.Parent then t.part:Destroy() end
				traps[t] = nil
				pcall(t.onTrip, t, e)
			end
		end
	end
end

local function stepZonesTraps(dt)
	for z in pairs(zones) do
		if now() > z.til or stopped() then
			if z.onEnd then pcall(z.onEnd, z, false) end
			zones[z] = nil
		elseif z.tick then
			pcall(z.tick, z, dt)
		end
	end
	stepTraps(false)
	for t in pairs(tethers) do
		local aR = t.a and t.a:FindFirstChild("HumanoidRootPart")
		local bR = t.b and t.b:FindFirstChild("HumanoidRootPart")
		local bad = now() > t.til or stopped() or not alive(t.a) or not alive(t.b)
		if not bad and t.lastA and t.lastB then
			-- teleport break: either fighter moved > 40 studs in one step
			if (aR.Position - t.lastA).Magnitude > 40 or (bR.Position - t.lastB).Magnitude > 40 then bad = true end
		end
		if bad then
			tethers[t] = nil
			fxAll("tetherEnd", t.id, t.token)
		else
			local va, vb = Sh.tetherPull(aR.Position, bR.Position, t.max, t.pull)
			-- dt-bounded: at most t.pull studs/s of added velocity, whatever the step rate; barrier + Tank/Berserker scale
			local function applyPull(root, v, model, fromPos)
				local m = v.Magnitude
				-- fromPos = the OTHER endpoint (the pull's source): the front-barrier check needs the attack direction
				if m < 1e-4 or blocked(model, fromPos) then return end
				root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + v.Unit * math.min(m, t.pull * dt) * kScale(model)
			end
			applyPull(aR, va, t.a, bR.Position)
			applyPull(bR, vb, t.b, aR.Position)
			t.lastA, t.lastB = aR.Position, bR.Position
		end
	end
	for char, an in pairs(anchors) do
		if now() > an.til or stopped() or not alive(char) or pillarGone(an.pillar) then
			if alive(char) and (pillarGone(an.pillar)) then fxAll("anchorGone", char) end
			anchors[char] = nil
		else
			local root = char:FindFirstChild("HumanoidRootPart")
			if root and root.Position.Y < an.pos.Y - 8 then
				local f = flat(root.Position - an.pos)
				if f.Magnitude < 60 then
					-- the save: the line back must be clear
					local from = root.Position
					local to = an.pos + Vector3.new(0, 2.5, 0)
					local r = Workspace:Raycast(from, to - from, rayExcl(char))
					if r then
						fxAll("anchorFizzle", char, from) -- a wall ate the line
					else
						root.CFrame = CFrame.new(to)
						root.AssemblyLinearVelocity = Vector3.new()
						root.AssemblyAngularVelocity = Vector3.new()
						N15.stats.saves += 1
						fxAll("anchorSave", char, to)
					end
					anchors[char] = nil
				end
			end
		end
	end
end

-- delayed strike scheduler (respects the world clock's task wrapper)
local function after(sec, fn, char)
	local g = gen
	task.delay(sec, function()
		if stopped() or g ~= gen or not liveOn() then return end -- round ended or the switch went OFF: the blast never lands
		if char and not charActive(char) then return end -- owner died or left the round
		pcall(fn)
	end)
end

-- ===================== handlers =====================
-- These listeners stay connected through their owning signals. Do not retain every old body connection forever.
local function addConn(conn) return conn end
local function addCharConn(char, conn) -- effect-scoped: swept on death/round
	local l = charConns[char]
	if not l then l = {} charConns[char] = l end
	table.insert(l, conn)
end
local function targetsAhead(char, pos, look, range, dot, dy)
	local out = Lab.inFront(char, pos, look, range, dot, dy)
	return out
end
local function throwCfg(def, extra)
	local T = def.lab
	local cfg = { speed = T.speed, grav = T.grav, radius = T.radius, life = T.life }
	if extra then for k, v in pairs(extra) do cfg[k] = v end end
	return cfg
end

-- 1. FOAM BAT: bop straight up
local function hFoamBat(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local e = targetsAhead(char, root.Position, look, T.range, T.dot, 7)[1]
	spend(char, def, player, tool)
	if not e then fxAll("whiff", def.id, char) return true end
	local to = flat(e.root.Position - root.Position)
	local d = (to.Magnitude > 0.5 and to.Unit or look) * 0.35 + Vector3.new(0, 1, 0)
	hit(e, d.Unit, T.power, T.lift, knocker, ownerId, def.id, "bop")
	fxAll("melee", def.id, char, e.model)
	return true
end

-- 2. METEOR MITT: lunge + crater punch
local function hMeteorMitt(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local isBot = player == nil
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local e = targetsAhead(char, root.Position, look, T.dash + T.reach, 0.5, 7)[1]
	local dashLen = T.dash
	if e then dashLen = math.clamp(flat(e.root.Position - root.Position).Magnitude - 2.2, 2, T.dash) end
	spend(char, def, player, tool)
	local startPos = root.Position -- capture BEFORE bot movement, matching the player lane
	fxAll("dash", char, look, dashLen, def.id)
	if isBot then
		local to = root.Position + look * dashLen
		local g = groundAt(to, 8, char)
		if g then root.CFrame = CFrame.new(g + Vector3.new(0, 3, 0)) end
	else
		fxTo(player, "dashMove", look, dashLen) -- the owning client flies its own body (network ownership)
	end
	after(0.12, function()
		if not alive(char) or not root.Parent then return end
		local list = Lab.inFront(char, startPos + look * (dashLen * 0.5), look, T.reach + dashLen * 0.5, 0.4, 7)
		local t = list[1]
		if t then
			local dd = flat(t.root.Position - root.Position)
			local d = dd.Magnitude > 0.5 and dd.Unit or look
			hit(t, d, T.power, T.lift, knocker, ownerId, def.id, "meteor")
		end
		fxAll("crater", def.id, startPos + look * dashLen, T.reach)
	end, char)
	return true
end

-- 3. TIDE TRIDENT: long narrow shove
local function hTideTrident(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local e = targetsAhead(char, root.Position, look, T.range, T.dot, 5)[1]
	spend(char, def, player, tool)
	fxAll("thrust", def.id, char, look, T.range)
	if not e then return true end
	hit(e, look, T.power, T.lift, knocker, ownerId, def.id, "trident")
	return true
end

-- 4. STORM ROD: zap + chain
local function hStormRod(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local e = targetsAhead(char, root.Position, unitFlat(dir), T.range, T.dot, 8)[1]
	if not e then return refuse(player, "no one in range") end
	spend(char, def, player, tool)
	local d1 = flat(e.root.Position - root.Position)
	hit(e, (d1.Magnitude > 0.5 and d1.Unit or unitFlat(dir)) + Vector3.new(0, 0.15, 0), T.power, T.lift, knocker, ownerId, def.id, "zap")
	fxAll("zap", def.id, root.Position + Vector3.new(0, 2, 0), e.root.Position, e.model)
	local best, bd = nil, nil
	for _, o in ipairs(CombatUtil.inRadius(e.root.Position, char, T.chain, CombatUtil.notProtected)) do
		if o.model ~= e.model and alive(o.model) then
			local d = (o.root.Position - e.root.Position).Magnitude
			if not bd or d < bd then best, bd = o, d end
		end
	end
	if best then
		local d2 = flat(best.root.Position - e.root.Position)
		hit(best, (d2.Magnitude > 0.5 and d2.Unit or Vector3.new(0, 0, -1)) + Vector3.new(0, 0.15, 0), T.chainPower, T.lift, knocker, ownerId, def.id, "chain")
		fxAll("zap", def.id, e.root.Position, best.root.Position, best.model)
	end
	return true
end

-- 5. COCO CANNON: flat fast shot
local function hCocoCannon(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p, e)
			local d = unitFlat(p.vel)
			hit(e, d, T.power, T.lift, knocker, ownerId, def.id, "coco")
			fxAll("blast", def.id, e.root.Position, T.splashR, def.color)
			return true
		end,
		onLand = function(p, r)
			for _, e in ipairs(CombatUtil.inRadius(p.pos, char, T.splashR, CombatUtil.notProtected)) do
				if alive(e.model) then hit(e, Sh.blastDir(p.pos, e.root.Position), T.splashPower, T.lift, knocker, ownerId, def.id, "cocoSplash") end
			end
			fxAll("blast", def.id, p.pos, T.splashR, def.color)
			return true
		end,
	}))
	return true
end

-- 6. CHERRY BOMB: arc throw, burst on landing
local function blastAt(char, pos, def, radius, power, lift, knocker, ownerId, tag)
	for _, e in ipairs(CombatUtil.inRadius(pos, char, radius, CombatUtil.notProtected)) do
		if alive(e.model) then hit(e, Sh.blastDir(pos, e.root.Position), power, lift, knocker, ownerId, def.id, tag) end
	end
	fxAll("blast", def.id, pos, radius, def.color)
end
local function hCherryBomb(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p, e) blastAt(char, e.root.Position, def, T.blastR, T.power, T.lift, knocker, ownerId, "cherry") return true end,
		onLand = function(p) blastAt(char, p.pos, def, T.blastR, T.power, T.lift, knocker, ownerId, "cherry") return true end,
	}))
	return true
end

-- 7. ZIPPY BEE: homing sting
local function hZippyBee(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local target = CombatUtil.nearest(root.Position, char, T.seek, CombatUtil.notProtected)
	if not target then return refuse(player, "no one to chase") end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, {
		speed = T.speed, grav = 0, radius = T.stingR - 2.0, life = T.life, track = true,
		onStep = function(p, dt)
			if not (target.root and target.root.Parent and alive(target.model)) then
				target = CombatUtil.nearest(p.pos, char, T.seek, CombatUtil.notProtected) or target
				if not (target and target.root and target.root.Parent) then return end
			end
			p.vel = Sh.beeSteer(p.pos, p.vel, target.root.Position + Vector3.new(0, 1, 0), T.speed, T.turn, dt)
		end,
		onFighter = function(p, e)
			hit(e, Vector3.new(0, 1, 0), T.power, T.lift, knocker, ownerId, def.id, "sting")
			fxAll("sting", def.id, e.model, e.root.Position)
			return true
		end,
		onLand = function(p) fxAll("fizzle", def.id, p.pos) return true end,
	})
	return true
end

-- 8./10. traps (Jack Box launcher, Snap Trap rooter)
local function placeTrap(char, root, def, a, player, tool, trig, life, arm, onTrip)
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local spot, ground = groundAt(root.Position + look * 2.5 + Vector3.new(0, 3, 0), 10, char)
	if not spot then return refuse(player, "no ground there") end
	spend(char, def, player, tool)
	local marker = Instance.new("Part")
	marker.Name = def.id .. "Trap"
	marker.Shape = Enum.PartType.Cylinder
	marker.Size = Vector3.new(0.25, trig * 2, trig * 2)
	marker.CFrame = CFrame.new(spot + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	marker.Color = def.color
	marker.Transparency = 0.35
	marker.Material = Enum.Material.SmoothPlastic
	marker.Anchored = true marker.CanCollide = false marker.CanQuery = false marker.CanTouch = false marker.CastShadow = false
	marker.Parent = worldFolder()
	traps[{ clockStarted = now(), clockHeld = 0, support = def.id == "R20_SnapTrap" and DeployableSupport.capture(ground and ground.Instance, spot, marker.CFrame) or nil, pos = spot, r = trig, armAt = now() + arm, armLength = arm, til = now() + life, owner = char, id = def.id, part = marker, onTrip = onTrip }] = true
	fxAll("place", def.id, spot)
	return true, marker
end
local function hJackBox(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	return placeTrap(char, root, def, a, player, tool, T.trig, T.life, T.arm, function(t, e)
		hit(e, Vector3.new(0, 1, 0), T.upPower, 1.0, knocker, ownerId, def.id, "spring")
		fxAll("spring", def.id, t.pos, e.model)
	end)
end
local function hSnapTrap(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or (not liveOn() and not rosterReuseOn(def)) then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	return placeTrap(char, root, def, a, player, tool, T.trig, T.life, T.arm, function(t, e)
		if blocked(e.model, t.pos) then fxAll("whiff", def.id, e.model) return end
		local h = humOf(e.model)
		if h then CombatUtil.freeze(h, e.root, T.root) end
		fxAll("snap", def.id, t.pos, e.model, T.root)
	end)
end

-- 9. SLIME PUDDLE: sticky zone
local function hSlimePuddle(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		noFighters = true,
		onLand = function(p)
			local z
			z = { pos = p.pos, r = T.zoneR, til = now() + T.zoneLife, id = def.id, tick = function(zz)
				for _, e in ipairs(CombatUtil.inRadius(zz.pos, char, zz.r)) do
					local h = humOf(e.model)
					if h and alive(e.model) and math.abs(e.root.Position.Y - zz.pos.Y) < 4 and not blocked(e.model, zz.pos) then
						CombatUtil.setMod(h, "n15_slime", { mult = T.mult, noJump = true }, 0.4)
					end
				end
			end }
			zones[z] = true
			fxAll("zone", "slime", def.id, z.pos, z.r, T.zoneLife)
			return true
		end,
	}))
	return true
end

-- 11. TORNADO TOTEM: pull vortex, pop at the end
local function hTornadoTotem(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local spot = groundAt(root.Position + look * 2.5 + Vector3.new(0, 3, 0), 10, char)
	if not spot then return refuse(player, "no ground there") end
	spend(char, def, player, tool)
	local marker = Instance.new("Part")
	marker.Name = "N15Totem"
	marker.Size = Vector3.new(1.2, 4, 1.2)
	marker.CFrame = CFrame.new(spot + Vector3.new(0, 2, 0))
	marker.Color = def.color marker.Material = Enum.Material.SmoothPlastic
	marker.Anchored = true marker.CanCollide = false marker.CanQuery = false marker.CanTouch = false marker.CastShadow = false
	marker.Parent = worldFolder()
	local z
	z = { pos = spot, r = T.zoneR, til = now() + T.life, id = def.id, tick = function(zz, dt)
		for _, e in ipairs(CombatUtil.inRadius(zz.pos, char, zz.r, CombatUtil.notProtected)) do
			-- direct pull (not a push): respects the barrier and the Tank/Berserker knockback scale
			if alive(e.model) and not blocked(e.model, zz.pos) then
				local to = flat(zz.pos - e.root.Position)
				local v = e.root.AssemblyLinearVelocity
				if to.Magnitude > 1.5 and flat(v).Magnitude < 30 then
					e.root.AssemblyLinearVelocity = v + to.Unit * math.min(T.pull * dt * 4, 20) * kScale(e.model)
				end
			end
		end
	end, onEnd = function(zz, fromCleanup)
		if marker.Parent then marker:Destroy() end
		if stopped() or fromCleanup then return end -- round cleanup never deals damage
		for _, e in ipairs(CombatUtil.inRadius(zz.pos, char, zz.r, CombatUtil.notProtected)) do
			if alive(e.model) then hit(e, Sh.blastDir(zz.pos, e.root.Position), T.popPower, T.popLift, knocker, ownerId, def.id, "totemPop") end
		end
		fxAll("totemPop", def.id, zz.pos, zz.r)
	end }
	zones[z] = true
	fxAll("zone", "totem", def.id, z.pos, z.r, T.life)
	return true
end

-- 12. SMOKE PUFF: cloud that blinds (bots read InSmokeUntil: BotAI refuses ranged aim)
local function hSmokePuff(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		noFighters = true,
		onLand = function(p)
			local z
			z = { pos = p.pos, r = T.zoneR, til = now() + T.zoneLife, id = def.id, tick = function(zz)
				for _, e in ipairs(CombatUtil.inRadius(zz.pos, nil, zz.r)) do
					if alive(e.model) then e.model:SetAttribute("InSmokeUntil", now() + 0.5) end
				end
			end }
			zones[z] = true
			fxAll("zone", "smoke", def.id, z.pos, z.r, T.zoneLife)
			return true
		end,
	}))
	return true
end

-- 13. SPRING BOOTS: 3 double jumps (CombatUtil.setMod jumpMult; restored by recompute, never overwrites kit jumps)
local function hSpringBoots(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local hum = humOf(char)
	if not hum then return false end
	if springWatch[char] then CombatUtil.clearMod(hum, "n15_spring") springWatch[char].conn:Disconnect() springWatch[char] = nil end
	spend(char, def, player, tool)
	CombatUtil.setMod(hum, "n15_spring", { jumpMult = T.jumpMult }, T.time)
	local s = { jumpsLeft = T.jumps, hum = hum }
	s.conn = hum.StateChanged:Connect(function(_, new)
		if new ~= Enum.HumanoidStateType.Jumping then return end
		local cur = springWatch[char]
		if not cur or cur ~= s then return end
		s.jumpsLeft -= 1
		if s.jumpsLeft <= 0 then
			springWatch[char] = nil
			s.conn:Disconnect()
			CombatUtil.clearMod(hum, "n15_spring")
		end
	end)
	springWatch[char] = s
	after(T.time, function()
		if springWatch[char] == s then springWatch[char] = nil s.conn:Disconnect() CombatUtil.clearMod(hum, "n15_spring") end
	end, char)
	fxAll("buff", def.id, char, T.time)
	return true
end

-- 14. ANCHOR LINE: sticks to a pillar, one fall save
local function hAnchorLine(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		noFighters = true,
		onLand = function(p, r)
			local pm = pillarOfInst(r.Instance)
			if not pm or pillarGone(pm) then
				fxAll("anchorFizzle", char, p.pos)
				return true
			end
			anchors[char] = { pos = p.pos + Vector3.new(0, 1.5, 0), pillar = pm, til = now() + T.tether, id = def.id }
			fxAll("anchorSet", char, p.pos, T.tether)
			return true
		end,
	}))
	return true
end

-- 15. BALLOON BUDDY: gentle rise (the owner's client flies its own body; the server flies bots)
local function hBalloonBuddy(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local isBot = player == nil
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	if isBot then
		local t0 = now()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if now() - t0 > T.time or not alive(char) or stopped() then conn:Disconnect() return end
			if root.Parent then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X * 0.7, T.rise * kScale(char), v.Z * 0.7)
			end
		end)
		addCharConn(char, conn)
	else
		fxTo(player, "balloon", T.rise, T.time)
	end
	fxAll("balloonUp", char, T.time)
	return true
end

-- 16. ECHO BELL: ring to mark, ring again to snap back
local function hEchoBell(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local m = marks[char]
	if m and now() - m.t <= T.window then
		marks[char] = nil
		if not Sh.echoOk(m.pos, root.Position, T.maxDist) then return refuse(player, "the mark is gone") end
		local g = groundAt(m.pos + Vector3.new(0, 3, 0), 30, char)
		if not g then fxAll("echoFizzle", char) return true end
		spend(char, def, player, tool)
		root.CFrame = CFrame.new(g + Vector3.new(0, 2, 0))
		root.AssemblyLinearVelocity = Vector3.new()
		root.AssemblyAngularVelocity = Vector3.new()
		fxAll("echoBack", char, g)
		return true
	end
	marks[char] = { pos = root.Position, t = now() }
	Lab.setCd(char, def.id, 0.3, player) -- a quick second ring; the mark itself costs nothing yet
	fxAll("echoMark", char, root.Position, T.window)
	return true
end

-- 17. DASH SNEAKERS: dash through, bumping everyone in the lane
local function hDashSneakers(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or (not liveOn() and not rosterReuseOn(def)) then return false end
	local isBot = player == nil
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	spend(char, def, player, tool)
	local startPos = root.Position -- every target is tested against the lane actually traveled
	fxAll("dash", char, look, T.dist, def.id)
	if isBot then
		local g = groundAt(root.Position + look * T.dist, 8, char)
		if g then root.CFrame = CFrame.new(g + Vector3.new(0, 3, 0)) end
	else
		fxTo(player, "dashMove", look, T.dist, def.id)
	end
    if player and def.id == "R20_RocketDash" then
        -- Existing movement remains client-owned. Only authorize bounded observed contact, never a claimed target.
        playerDashes[char]={root=root,player=player,start=startPos,last=startPos,look=look,t0=now(),generation=gen,
            path=0,seen={},power=T.power,lift=T.lift,knocker=knocker,ownerId=ownerId,id=def.id,radius=T.width/2}
        return true
    end
	for _, e in ipairs(CombatUtil.inRadius(startPos + look * (T.dist / 2), char, T.dist / 2 + 4, CombatUtil.notProtected)) do
		if alive(e.model) and Sh.inLane(startPos, look, T.dist, e.root.Position, T.width) then
			hit(e, look + Vector3.new(0, 0.15, 0), T.power, T.lift, knocker, ownerId, def.id, "dash")
		end
	end
	return true
end

-- 18. POGO STICK: boing up + shove the crowd
local function hPogoStick(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local isBot = player == nil
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	if isBot then
		root.AssemblyLinearVelocity = Vector3.new(0, T.up, 0)
	else
		fxTo(player, "hop", T.up)
	end
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, T.shockR, CombatUtil.notProtected)) do
		if alive(e.model) then hit(e, Sh.blastDir(root.Position, e.root.Position), T.shockPower, T.shockLift, knocker, ownerId, def.id, "pogo") end
	end
	fxAll("pogo", char, T.up)
	return true
end

-- 19./20. aimed delayed strikes (Comet Caller blast, Geyser Whistle launch)
local function pickSpot(char, root, a, range)
	local origin, dir = aimOf(char, root, a)
	local r = Workspace:Raycast(origin, dir * range, rayExcl(char))
	if r and r.Normal.Y > 0.6 then return r.Position end
	local look = unitFlat(dir)
	for d = range, 10, -4 do
		local g = groundAt(root.Position + look * d, 30, char)
		if g then return g end
	end
	return nil
end
local function hCometCaller(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local spot = pickSpot(char, root, a, T.range)
	if not spot then return refuse(player, "no ground to mark") end
	spend(char, def, player, tool)
	fxAll("cometMark", def.id, spot, T.blastR, T.delay)
	after(T.delay, function()
		for _, e in ipairs(CombatUtil.inRadius(spot, char, T.blastR, CombatUtil.notProtected)) do
			if alive(e.model) then hit(e, Sh.blastDir(spot, e.root.Position), T.power, T.lift, knocker, ownerId, def.id, "comet") end
		end
		fxAll("cometHit", def.id, spot, T.blastR)
	end, char)
	return true
end
local function hGeyserWhistle(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local spot = pickSpot(char, root, a, T.range)
	if not spot then return refuse(player, "no ground to mark") end
	spend(char, def, player, tool)
	fxAll("geyserMark", def.id, spot, T.r, T.delay)
	after(T.delay, function()
		for _, e in ipairs(CombatUtil.inRadius(spot, char, T.r, CombatUtil.notProtected)) do
			if alive(e.model) then hit(e, Vector3.new(0, 1, 0), T.power, T.lift, knocker, ownerId, def.id, "geyser") end
		end
		fxAll("geyser", def.id, spot, T.r)
	end, char)
	return true
end

-- 21. SNOWBALL ROLL: ground-hugging roller that grows
local function hSnowballRoll(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, {
		speed = T.speed, grav = 0, radius = T.r0 * 0.4, life = T.life, track = true,
		onStep = function(p)
			local size = Sh.snowballSize(p.dist, T.r0, T.r1, T.growDist)
			p.radius = size * 0.4
			local g = groundAt(p.pos + Vector3.new(0, 2, 0), 9, p.char)
			if g then p.pos = g + Vector3.new(0, size * 0.5, 0)
			else p.cfg.onLand(p, nil) killProj(p, "ground") end
		end,
		onFighter = function(p, e)
			local size = Sh.snowballSize(p.dist, T.r0, T.r1, T.growDist)
			local k = (size - T.r0) / math.max(T.r1 - T.r0, 0.01)
			hit(e, unitFlat(p.vel), T.powerMin + (T.powerMax - T.powerMin) * k, T.lift, knocker, ownerId, def.id, "snowball")
			fxAll("snowBreak", def.id, e.root.Position, size)
			return true
		end,
		onLand = function(p) fxAll("snowBreak", def.id, p.pos, Sh.snowballSize(p.dist, T.r0, T.r1, T.growDist)) return true end,
	})
	return true
end

-- 22. BOOMBOX: the bass drops on everyone nearby
local function hBoombox(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local spot = groundAt(root.Position + Vector3.new(0, 3, 0), 10, char)
	if not spot then return refuse(player, "no ground here") end
	spend(char, def, player, tool)
	local box = Instance.new("Part")
	box.Name = "N15Boombox" box.Size = Vector3.new(2.4, 1.5, 1)
	box.CFrame = CFrame.new(spot + Vector3.new(0, 0.75, 0))
	box.Color = def.color box.Material = Enum.Material.SmoothPlastic
	box.Anchored = true box.CanCollide = false box.CanQuery = false box.CanTouch = false
	box.Parent = worldFolder()
	fxAll("boomboxSet", def.id, spot, T.delay)
	after(T.delay, function()
		if box.Parent then box:Destroy() end
		if stopped() then return end
		for _, e in ipairs(CombatUtil.inRadius(spot, char, T.blastR, CombatUtil.notProtected)) do
			if alive(e.model) then hit(e, Sh.blastDir(spot, e.root.Position), T.power, T.lift, knocker, ownerId, def.id, "bass") end
		end
		-- "you too if close": the owner's own shove, no credit, through the same push
		if alive(char) then
			local ih = _G.SOPItemHandler
			local d = flat(root.Position - spot)
			if ih and ih.pushItem and root.Parent and d.Magnitude < T.blastR then
				pcall(ih.pushItem, root, d.Magnitude > 0.5 and d.Unit or Vector3.new(0, 0.3, -1), T.selfPower, 0.5, nil)
			end
		end
		fxAll("bassDrop", def.id, spot, T.blastR)
	end, char)
	return true
end

-- 23. FROST SHARD: freeze on contact
local function hFrostShard(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p, e)
			if blocked(e.model, p.pos) then fxAll("fizzle", def.id, p.pos) return true end
			local h = humOf(e.model)
			if h then CombatUtil.freeze(h, e.root, T.freeze) end
			fxAll("freeze", def.id, e.model, T.freeze)
			return true
		end,
		onLand = function(p) fxAll("fizzle", def.id, p.pos) return true end,
	}))
	return true
end

-- 24. WEB SHOT: straight line slow + no-jump
local function hWebShot(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local origin, dir = aimOf(char, root, a)
	local e = targetsAhead(char, origin, unitFlat(dir), T.range, T.dot, T.dy)[1]
	if not e then fxAll("whiff", def.id, char) Lab.setCd(char, def.id, 0.4, player) return true end
	if blocked(e.model, origin) then fxAll("whiff", def.id, char) Lab.setCd(char, def.id, 0.4, player) return true end -- Shield / front barrier eats the web
	local r = Workspace:Raycast(origin, e.root.Position - origin, rayExcl(char))
	if r then fxAll("whiff", def.id, char) Lab.setCd(char, def.id, 0.4, player) return true end -- a wall ate the web
	spend(char, def, player, tool)
	local h = humOf(e.model)
	if h then CombatUtil.setMod(h, "n15_web", { mult = T.mult, noJump = true }, T.time) end
	fxAll("web", def.id, origin, e.root.Position, e.model, T.time)
	return true
end

-- 25. GUM WAD: sticky jumps
local function hGumWad(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p, e)
			if blocked(e.model, p.pos) then fxAll("fizzle", def.id, p.pos) return true end
			local h = humOf(e.model)
			if h then CombatUtil.setMod(h, "n15_gum", { jumpMult = T.jumpMult, mult = T.mult }, T.time) end
			fxAll("gum", def.id, e.model, T.time)
			return true
		end,
		onLand = function(p) fxAll("fizzle", def.id, p.pos) return true end,
	}))
	return true
end

-- 26. TETHER BALL: 4 s leash
local function hTetherBall(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p, e)
			if blocked(e.model, p.pos) then fxAll("fizzle", def.id, p.pos) return true end
			for t in pairs(tethers) do if t.a == char then tethers[t] = nil fxAll("tetherEnd", t.id, t.token) end end
			tetherSeq += 1
			local t = { a = char, b = e.model, til = now() + T.time, max = T.max, pull = T.pull, id = def.id, token = def.id .. "#" .. tetherSeq }
			tethers[t] = true
			fxAll("tetherStart", def.id, char, e.model, T.time, t.token) -- per-cast token: two leashes never share a beam
			return true
		end,
		onLand = function(p) fxAll("fizzle", def.id, p.pos) return true end,
	}))
	return true
end

-- 27. MAGNET MITT: yank the nearest loose ground item into your hand (moves the instance; never clones)
local function hMagnetMitt(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	local best, bd = nil, nil
	for _, c in ipairs(Workspace:GetChildren()) do
		if c:IsA("Tool") then
			local hnd = c:FindFirstChild("Handle")
			if hnd then
				local d = (hnd.Position - root.Position).Magnitude
				if d <= T.range and (not bd or d < bd) then best, bd = c, d end
			end
		end
	end
	if not best then return refuse(player, "no loose items near") end
	spend(char, def, player, tool)
	local from = best.Handle.Position
	if player then
		best.Parent = player.Backpack -- ItemCap puts an overflow pick back on the ground by itself
	else
		best.Parent = char -- bots: parenting equips it (their heldTools scan the model); never cloned
	end
	N15.stats.grants += 1
	fxAll("magnet", def.id, char, from)
	return true
end

-- 28. ICE WALL: a real blocker where it lands
local function hIceWall(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	spawnProj(char, root, def, a, throwCfg(def, {
		noFighters = true,
		onLand = function(p)
			local dirF = unitFlat(p.vel)
			local base = Vector3.new(p.pos.X, p.pos.Y + T.wallH / 2 - 0.2, p.pos.Z)
			local wall = Instance.new("Part")
			wall.Name = "N15IceWall"
			wall.Size = Vector3.new(T.wallW, T.wallH, T.wallT)
			-- face the throw direction: thickness runs along it, wallW spans ACROSS the lane
			wall.CFrame = CFrame.new(base, base + dirF)
			wall.Color = Color3.fromRGB(190, 225, 245)
			wall.Material = Enum.Material.Glass
			wall.Transparency = 0.15
			wall.Anchored = true wall.CanCollide = true wall.CanQuery = true wall.CanTouch = false wall.CastShadow = true
			wall.Parent = worldFolder()
			fxAll("wallUp", def.id, base, dirF, T.wallLife)
			after(T.wallLife, function() if wall.Parent then wall:Destroy() end end)
			return true
		end,
	}))
	return true
end

-- 29. PARTY POPPER: confetti + tiny shove
local function hPartyPopper(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, T.blastR, CombatUtil.notProtected)) do
		if alive(e.model) then hit(e, Sh.blastDir(root.Position, e.root.Position), T.power, T.lift, knocker, ownerId, def.id, "party") end
	end
	fxAll("confetti", def.id, root.Position + Vector3.new(0, 2, 0), T.blastR)
	return true
end

-- 30. FIREWORK JAR: bursts into 5 mini-rockets
local function hFireworkJar(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or stopped() or not liveOn() then return false end
	local T = def.lab
	if Lab.onCd(char, def.id) then return false end
	spend(char, def, player, tool)
	local function burst(p)
		fxAll("blast", def.id, p.pos, 3, def.color)
		for i = 1, T.minis do
			local ang = (i / T.minis) * math.pi * 2 + math.random() * 0.6
			local d = Vector3.new(math.cos(ang), 0.35, math.sin(ang)).Unit
			local sp = T.miniSpeedMin + math.random() * (T.miniSpeedMax - T.miniSpeedMin)
			projSeq += 1
			local mini = { char = char, def = def, pos = p.pos + d * 0.8 + Vector3.new(0, 0.5, 0), vel = d * sp,
				grav = T.miniGrav, radius = 0.4, til = now() + 1.6, id = def.id, dist = 0, token = def.id .. "#" .. projSeq, cfg = {
					onFighter = function(m, e)
						hit(e, unitFlat(m.vel), T.miniPower, T.miniLift, knocker, ownerId, def.id, "mini")
						fxAll("miniPop", def.id, e.root.Position)
						return true
					end,
					onLand = function(m) fxAll("miniPop", def.id, m.pos) return true end,
				} }
			projs[mini] = true
			fxAll("mini", def.id, mini.pos, mini.vel, T.miniGrav, 1.6, mini.token)
		end
	end
	spawnProj(char, root, def, a, throwCfg(def, {
		onFighter = function(p) burst(p) return true end,
		onLand = function(p) burst(p) return true end,
	}))
	return true
end

-- ---------------------------------------------------------------- registry
local Hn = {
	n15_foambat = hFoamBat, n15_meteormitt = hMeteorMitt, n15_tidetrident = hTideTrident,
	n15_stormrod = hStormRod, n15_cococannon = hCocoCannon, n15_cherrybomb = hCherryBomb,
	n15_zippybee = hZippyBee, n15_jackbox = hJackBox, n15_snaptrap = hSnapTrap,
	n15_slime = hSlimePuddle, n15_totem = hTornadoTotem, n15_smoke = hSmokePuff,
	n15_spring = hSpringBoots, n15_anchor = hAnchorLine, n15_balloon = hBalloonBuddy,
	n15_echo = hEchoBell, n15_dash = hDashSneakers, n15_pogo = hPogoStick,
	n15_comet = hCometCaller, n15_geyser = hGeyserWhistle, n15_snowball = hSnowballRoll,
	n15_boombox = hBoombox, n15_frost = hFrostShard, n15_web = hWebShot,
	n15_gum = hGumWad, n15_tether = hTetherBall, n15_magnet = hMagnetMitt,
	n15_icewall = hIceWall, n15_party = hPartyPopper, n15_firework = hFireworkJar,
}
for k, f in pairs(Hn) do Lab.HANDLERS[k] = f end
N15.HANDLERS = Hn -- exposed for offline fixture coverage checks (no runtime use)
N15._state = { tethers = tethers, projs = projs, zones = zones, springWatch = springWatch } -- offline fixture introspection only (no runtime use)

-- Roster-only contact lifecycle must run even with the retired Nov15 pool disabled.
local function stepPlayerDashes()
 local t=now()
 for char,d in pairs(playerDashes)do
  local elapsed=t-d.t0
  local invalid=elapsed>.45 or d.generation~=gen or stopped() or not EnabledR20.isEnabled("rocket_dash")
      or not charActive(char) or d.player.Character~=char or char:FindFirstChild("HumanoidRootPart")~=d.root
  if invalid then playerDashes[char]=nil continue end
  local pos=d.root.Position
  local offset=flat(pos-d.start)
  local forward=offset:Dot(d.look)
  local lateral=(offset-d.look*forward).Magnitude
  local delta=pos-d.last
  local distance=flat(delta).Magnitude
  -- Reject teleport-sized/sideways/vertical paths instead of sweeping a ghost lane over them.
  if forward < -1 or forward > 18.5 or lateral>3 or math.abs(pos.Y-d.start.Y)>6
      or distance>10 or d.path+distance>20 or offset.Magnitude>65*elapsed+3 then
   playerDashes[char]=nil continue
  end
  if distance<.05 then continue end
  local params=rayExcl(char)
  params.RespectCanCollide=true
  local blocked=Workspace:Raycast(d.last,delta,params)
  if blocked then playerDashes[char]=nil continue end
  local mid=(d.last+pos)*.5
  for _,e in ipairs(CombatUtil.inRadius(mid,char,distance*.5+d.radius+4))do
   local vp=Players:GetPlayerFromCharacter(e.model)
   local live=(vp and vp:GetAttribute("InRound")==true)or(not vp and e.model.Parent==Workspace:FindFirstChild("Bots"))
   if live and not d.seen[e.model] and alive(e.model) and Contact.dashContact(
      d.last.X,d.last.Y,d.last.Z,pos.X,pos.Y,pos.Z,e.root.Position.X,e.root.Position.Y,e.root.Position.Z,d.radius) then
    -- Target-side cover matters too, not just the dasher's centerline.
    if not Workspace:Raycast(pos,e.root.Position-pos,params) then
     d.seen[e.model]=true
     hit(e,d.look+Vector3.new(0,.15,0),d.power,d.lift,d.knocker,d.ownerId,d.id,"dash")
    end
   end
  end
  d.path+=distance d.last=pos
 end
end

-- ------------------------------------------------------------ main loops
local hbAcc = 0
addConn(RunService.Heartbeat:Connect(function(dt)
 stepPlayerDashes()
	if not liveOn() then
		if switchLive then
			switchLive = false
			gen += 1 -- invalidate pending strikes
			clearRound(true) -- clear retired effects, not the enabled roster's Snap Trap
		end
		-- Snap Trap reuses this lifecycle without turning the retired pool back on.
		stepTraps(true)
		return
	end
	switchLive = true
	dt = math.min(dt or 0.016, 0.05)
	hbAcc += dt
	if hbAcc < 1 / 20 then return end
	local step = hbAcc hbAcc = 0

	if stopped() then return end
	stepProjs(step)
	stepZonesTraps(step) -- zones, traps, tethers, anchors all step here
end))

-- leaving players take their stuff with them
local function clearChar(char)
 playerDashes[char]=nil
	local m = marks[char]
	if m and m.pad and m.pad.Parent then m.pad:Destroy() end
	marks[char] = nil
	anchors[char] = nil
	local sw = springWatch[char]
	if sw then sw.conn:Disconnect() CombatUtil.clearMod(sw.hum, "n15_spring") springWatch[char] = nil end
	for pr in pairs(projs) do if pr.char == char then killProj(pr, "death") end end -- central cancel: clients get shotEnd
	for t in pairs(traps) do
		if t.owner == char then
			if t.part and t.part.Parent then t.part:Destroy() end
			traps[t] = nil
		end
	end
	for t in pairs(tethers) do
		if t.a == char or t.b == char then tethers[t] = nil fxAll("tetherEnd", t.id, t.token) end
	end
	local cc = charConns[char]
	if cc then for _, c in ipairs(cc) do c:Disconnect() end charConns[char] = nil end
end
addConn(Players.PlayerRemoving:Connect(function(p) if p.Character then clearChar(p.Character) end end))
-- deaths free the leash: hook every humanoid that appears
local function hookChar(char)
	local h = char:WaitForChild("Humanoid", 5)
	if not h then return end
	addConn(h.Died:Connect(function() clearChar(char) end))
end
for _, p in ipairs(Players:GetPlayers()) do
	if p.Character then task.spawn(hookChar, p.Character) end
	addConn(p.CharacterAdded:Connect(hookChar))
end
addConn(Players.PlayerAdded:Connect(function(p) addConn(p.CharacterAdded:Connect(hookChar)) end))

-- round lifecycle: the existing RoundStateEvent (no invented globals)
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then
			gen += 1 -- invalidate every pending delayed callback FIRST
			clearRound()
		end
	end)
else
	warn("[N15] RoundStateEvent missing; round cleanup disabled")
end

print(("[LabItemsNov15] %d overnight items online (Nov 15 batch)"):format(30))
````

## s0195-part-1

Path: `ServerScriptService/LabItemsR4Server.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `32587b4de7ebb9715ae8ee6a4a640646f60e7b2bc8be757e31e558cef961cc0b`.

````lua
-- LabItemsR4Server (Tab items lab, lane B, round 4, Oct 15 2026): three more lab weapons in the SAME framework as the six.
-- It adds their mechanics to LabItemsServer's handler table (_G.SOPLabItems.HANDLERS), so ItemHandler.perform -> v2Perform ->
-- LabItemsServer.perform runs them exactly like the others: server-authoritative hits, every push through ItemHandler.push
-- (protection, kill credit, the game's own knockback formula), owner never hit (CombatUtil.inRadius leaves the owner out).
--   BUBBLE WAND    a slow wobbly bubble; whoever it touches is trapped, lifted and floated away for 1.5 s, then POP.
--   COMET GAUNTLET leap to the farthest solid ground along your aim (never into the water while ground is ahead) and crash:
--                  a shockwave blasts everyone around the landing spot outward.
--   SPRING GLOVE   a boxing glove on a spring punches along a straight line, up to 16 studs (across the gap), 2 targets max.
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- v395: Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local Lab = _G.SOPLabItems
for _ = 1, 600 do
	if Lab then break end
	task.wait(0.1)
	Lab = _G.SOPLabItems
end
if not Lab then warn("[LabItemsR4] LabItemsServer is not running; the round 4 lab items stay inert") return nil end

local R4 = { version = 1, stats = { bubbles = 0, traps = 0, pops = 0, leaps = 0, crashes = 0, punches = 0 } }
local function now() return os.clock() end
local function opt123On()
 local v = RS:FindFirstChild("Options123Nov12")
 return v and v:IsA("BoolValue") and v.Value == true
end
-- First intersection of a swept bubble segment with a target sphere, not nearest-to-endpoint.
local function firstAlong(from, step, center, radius)
 local offset = from - center
 local a = step:Dot(step)
 local c = offset:Dot(offset) - radius*radius
 if c <= 0 then return 0 end
 if a < 1e-8 then return nil end
 local b = 2*offset:Dot(step)
 local disc = b*b - 4*a*c
 if disc < 0 then return nil end
 local t = (-b - math.sqrt(disc))/(2*a)
 return t >= 0 and t <= 1 and t or nil
end
R4.firstAlong = firstAlong
local function fxAll(...) Lab.fx:FireAllClients(...) end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local onCd, setCd, consume, lookDir, hit = Lab.onCd, Lab.setCd, Lab.consume, Lab.lookDir, Lab.hit

local function rayParams(char)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { char }
	local bots = Workspace:FindFirstChild("Bots")
	if bots then table.insert(ex, bots) end
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	local fx = Workspace:FindFirstChild("LabFX")
	if fx then table.insert(ex, fx) end
	p.FilterDescendantsInstances = ex
	return p
end
-- the aimed direction with a little up/down allowed (pillars sit at different heights)
local function aimDir(root, a, maxY)
	local look = lookDir(root, a)
	if finite(a.dir) and a.dir.Magnitude > 0.5 then
		local y = math.clamp(a.dir.Unit.Y, -maxY, maxY)
		return (look * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit, look
	end
	return look, look
end
-- Bubble-only aiming: choose no target, accept no client origin, and keep the server muzzle/range/wall tests.
local function bubbleAim(root,a,upgraded)
 local dir,look=aimDir(root,a,.25)
 local pos=root.Position+Vector3.new(0,1,0)+look*2.5
 if upgraded then
  -- aimPos is the existing crosshair ray's point, not an enemy lookup. It only supplies a direction from our own muzzle.
  if finite(a.aimPos) and (a.aimPos-pos).Magnitude>=.5 then dir=(a.aimPos-pos).Unit
  elseif finite(a.dir) and a.dir.Magnitude>.5 then dir=a.dir.Unit end
 end
 return pos,dir
end
local function isLabPhase(a) return a.phase == "release" or a.phase == "swing" end

-- ============================================================================================================
-- 1. BUBBLE WAND (a travelling bubble -> trap + float -> pop)
-- ============================================================================================================
local bubbles = {} -- [token] = flying bubble
local trapped = setmetatable({}, { __mode = "k" }) -- [model] = trap
local seq = 0
R4.bubbles, R4.trapped = bubbles, trapped
local function bubbleWand(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isLabPhase(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	R4.stats.bubbles += 1
 local upgraded=opt123On()
 local pos,dir=bubbleAim(root,a,upgraded)
	seq += 1
	local b = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, dir = dir, token = seq,
		pos = pos, t0 = now() + T.castDelay, travelled = 0, upgraded = upgraded }
	bubbles[seq] = b
	consume(tool, def, T.castDelay + 0.3)
	fxAll("bubbleShot", id, char, b.pos, dir, T.speed, T.range, seq, T.castDelay)
	return true
end
local function bubbleActorGuardOn()
 local f=RS:FindFirstChild('ItemActiveRideGuardCandidate')
 return f and f:IsA('BoolValue')and f.Value==true
end
local function bubbleActorValid(model,tr)
 local hum=model and model:FindFirstChildOfClass('Humanoid')
 if not model or not model.Parent or not tr.root or tr.root.Parent~=model or model:FindFirstChild('HumanoidRootPart')~=tr.root or not hum or hum~=tr.targetHum or hum.Health<=0 then return false end
 local p=tr.targetPlayer
 return not p or(p.Parent==Players and p.Character==model and p:GetAttribute('InRound')==true)
end
local function releaseTrap(model, tr, pop)
	if trapped[model] ~= tr then return end
	trapped[model] = nil
	if tr.bv then tr.bv:Destroy() end
 if tr.b.upgraded and tr.pending and tr.captureMover and tr.root:FindFirstChild("SOPItemKnock")==tr.captureMover then
  tr.captureMover:Destroy() -- cancel our pending hold only, never a newer item's knock
 end
	if model.Parent then model:SetAttribute("LabBubbled", nil) end
	local T = tr.b.T
	fxAll("bubblePop", tr.b.id, model, tr.root.Position, tr.b.ownerId)
	if pop and tr.root.Parent then
		R4.stats.pops += 1
		if tr.b.upgraded then
   local ih = _G.SOPItemHandler
   if ih and ih.pushOpt123 then ih.pushOpt123(tr.root, tr.drift, T.popKnock, T.popLift, tr.b.knocker,
    "BubbleWand", tr.root.Position - tr.drift*4, tr.b.ownerId) end
  else hit(tr.e, tr.drift, T.popKnock, T.popLift, tr.b.knocker, tr.b.ownerId, tr.b.id, "pop") end
	end
end
R4.releaseTrap = releaseTrap
local function trap(b, e)
	local T = b.T
	if CombatUtil.isProtected(e.model, b.upgraded and b.pos or nil) then -- a Shield / protection: the bubble bursts on it (block FX + the Shield's meter cost)
		if b.upgraded then
   local ih = _G.SOPItemHandler
   if ih and ih.pushOpt123 then ih.pushOpt123(e.root, flat(b.dir).Magnitude > .1 and flat(b.dir).Unit or Vector3.new(0,0,-1),
    T.popKnock, T.popLift, b.knocker, "BubbleWand", b.pos, b.ownerId) end
  else hit(e, flat(b.dir).Magnitude > 0.1 and flat(b.dir).Unit or Vector3.new(0, 0, -1), T.popKnock, T.popLift, b.knocker, b.ownerId, b.id, "pop") end
		fxAll("bubbleEnd", b.id, b.token, b.pos, true)
		return
	end
	local root, model = e.root, e.model
 local captureMover
 if b.upgraded then
  local ih = _G.SOPItemHandler
  local dir = flat(b.dir).Magnitude > .1 and flat(b.dir).Unit or Vector3.new(0,0,-1)
  -- The shared accepted-hit path owns protection, credit, damage%, flash and the 5-frame hold.
  -- Capture is a light contact; the large knock is the later pop.
  if not (ih and ih.pushOpt123 and ih.pushOpt123(root,dir,1,0,b.knocker,"BubbleWand",b.pos,b.ownerId)) then
   fxAll("bubbleEnd",b.id,b.token,b.pos,true) return
  end
  captureMover = root:FindFirstChild("SOPItemKnock")
  if not captureMover then fxAll("bubbleEnd",b.id,b.token,b.pos,true) return end
 end
	for _, nm in ipairs({ "SOPItemKnock", "LabBubbleBV", "LabLeapBV" }) do
		local o = root:FindFirstChild(nm)
		if o and o ~= captureMover then o:Destroy() end
	end
	if KnockTag and b.knocker then pcall(function() KnockTag:tag(model, b.knocker) end) end
	local drift = flat(b.dir)
	drift = drift.Magnitude > 0.1 and drift.Unit or Vector3.new(0, 0, -1)
	local bv = Instance.new("BodyVelocity")
	bv.Name = "LabBubbleBV"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Velocity = drift * T.drift + Vector3.new(0, T.rise, 0)
	if not b.upgraded then bv.Parent = root end
	local tr = { bv = bv, model = model, root = root, e = e, b = b, t0 = now(), drift = drift, risen = false,
  pending = b.upgraded, captureMover = captureMover, targetPlayer=Players:GetPlayerFromCharacter(model), targetHum=model:FindFirstChildOfClass("Humanoid") }
 if b.upgraded then
  task.delay(5/60,function()
   if trapped[model] ~= tr then bv:Destroy() return end
   local hum = model:FindFirstChildOfClass("Humanoid")
   if (bubbleActorGuardOn()and not bubbleActorValid(model,tr))or not root.Parent or not hum or hum.Health <= 0 or root:FindFirstChild("SOPItemKnock") ~= captureMover then
    releaseTrap(model,tr,false) return
   end
   captureMover:Destroy()
   tr.pending = false tr.t0 = now() bv.Parent = root
  end)
 end
	trapped[model] = tr
	model:SetAttribute("LabBubbled", true)
	model:SetAttribute("LastItemHit", now())
	R4.stats.traps += 1
	fxAll("bubbleEnd", b.id, b.token, b.pos, true)
	fxAll("bubbleTrap", b.id, model, T.trapTime, b.token, b.ownerId)
end
function R4.stepBubbles(dt)
	local t = now()
	for tok, b in pairs(bubbles) do
		if t >= b.t0 then
			if not b.char.Parent then
				bubbles[tok] = nil
				fxAll("bubbleEnd", b.id, tok, b.pos, false)
			else
				local step = b.dir * math.min(b.T.speed * dt, math.max(0,b.T.range-b.travelled))
				local r = Workspace:Raycast(b.pos, step, rayParams(b.char))
    if b.upgraded then
     local wallT = r and (r.Position-b.pos).Magnitude/math.max(step.Magnitude,1e-6) or math.huge
     local best, first = nil, wallT
     for _, e in ipairs(CombatUtil.getTargets(b.char)) do
      if not trapped[e.model] then
       local along = firstAlong(b.pos,step,e.root.Position,b.T.hitRadius)
       if along and along < first then best, first = e, along end
      end
     end
     if best then
      b.pos += step*first bubbles[tok] = nil trap(b,best)
     elseif r then
      bubbles[tok] = nil fxAll("bubbleEnd",b.id,tok,r.Position,false)
     else
      b.pos += step b.travelled += step.Magnitude
      if b.travelled >= b.T.range then bubbles[tok] = nil fxAll("bubbleEnd",b.id,tok,b.pos,false) end
     end
     continue
    end
				if r then
					bubbles[tok] = nil
					fxAll("bubbleEnd", b.id, tok, r.Position, false)
				else
					b.pos += step
					b.travelled += step.Magnitude
					local best, bd = nil, math.huge
					for _, e in ipairs(CombatUtil.inRadius(b.pos, b.char, b.T.hitRadius + 2)) do
						local d = (e.root.Position - b.pos).Magnitude
						if d <= b.T.hitRadius and d < bd and not trapped[e.model] then best, bd = e, d end
					end
					if best then
						bubbles[tok] = nil
						trap(b, best)
					elseif b.travelled >= b.T.range then
						bubbles[tok] = nil
						fxAll("bubbleEnd", b.id, tok, b.pos, false)
					end
				end
			end
		end
	end
end
function R4.stepTraps(dt)
	local t = now()
	for model, tr in pairs(trapped) do
		local T = tr.b.T
		local hum = model:FindFirstChildOfClass("Humanoid")
		local age = t - tr.t0
  local player = tr.b.upgraded and Players:GetPlayerFromCharacter(model)
  local invalidRound = player and (player.Character~=model or player:GetAttribute("InRound")~=true)
		if (tr.b.upgraded and bubbleActorGuardOn()and not bubbleActorValid(model,tr))or not model.Parent or not tr.root.Parent or not hum or hum.Health <= 0
   or (tr.b.upgraded and (tr.root.Parent~=model or model:FindFirstChild("HumanoidRootPart")~=tr.root or invalidRound)) then
			releaseTrap(model, tr, false)
		elseif not tr.pending and (tr.root:FindFirstChild("SOPItemKnock") or not tr.bv.Parent) then
			releaseTrap(model, tr, false) -- someone else's hit landed (or the bubble was removed): it bursts early, no extra push
		elseif tr.pending then
   -- Physical hold is still active; do not mistake our own capture mover for an interrupt.
  elseif age >= T.trapTime then
			releaseTrap(model, tr, true)
		else
			if not tr.risen and age >= T.riseTime then tr.risen = true end
			-- v733: the trapped fighter can lean against the drift (their MoveDirection * escape): a steerable escape, not a free ride
			local md = hum.MoveDirection
			local steer = Vector3.new(md.X, 0, md.Z) * (T.escape or 0)
			tr.bv.Velocity = tr.drift * T.drift + steer + Vector3.new(0, tr.risen and 0.6 or T.rise, 0)
		end
	end
end

-- Only the upgraded Bubble Wand is canceled at a round boundary. Other lab mechanics keep their existing lifecycle.
function R4.cancelOpt123()
 for tok,b in pairs(bubbles) do
  if b.upgraded then bubbles[tok]=nil fxAll("bubbleEnd",b.id,tok,b.pos,true) end
 end
 local list={}
 for model,tr in pairs(trapped) do if tr.b.upgraded then table.insert(list,{model,tr}) end end
 for _,entry in ipairs(list) do releaseTrap(entry[1],entry[2],false) end
end

-- ============================================================================================================
-- 2. COMET GAUNTLET (leap to solid ground along the aim -> crash shockwave)
-- ============================================================================================================
local leaping = setmetatable({}, { __mode = "k" }) -- [char] = leap
R4.leaping = leaping
-- solid ground under a point: from upTol above down to downTol below the fighter's feet
local function groundAt(char, p, feetY, upTol, downTol)
	local top = Vector3.new(p.X, feetY + upTol, p.Z)
	local r = Workspace:Raycast(top, Vector3.new(0, -(upTol + downTol), 0), rayParams(char))
	if r and r.Normal.Y > 0.6 then return r.Position end
	return nil
end
R4.groundAt = groundAt
function R4.cometTarget(char, root, look, T)
	local feetY = root.Position.Y - 3
	local d = T.maxDist
	while d >= T.minDist do
		local g = groundAt(char, root.Position + look * d, feetY, T.upTol, T.downTol)
		if g then return g, d end
		d -= T.stepDist
	end
	local here = groundAt(char, root.Position, feetY, 2, 12)
	return here or Vector3.new(root.Position.X, feetY, root.Position.Z), 0
end
local function leapVel(L, s)
	local horiz = (L.to - L.from) / L.T
	return Vector3.new(horiz.X, horiz.Y + 4 * L.h * (1 - 2 * s) / L.T, horiz.Z)
end
R4.leapVel = leapVel
local function comet(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not isLabPhase(a) then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) or leaping[char] then return false end
	if char:GetAttribute("LabBubbled") then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	R4.stats.leaps += 1
	local look = lookDir(root, a)
	local spot, dist = R4.cometTarget(char, root, look, T)
	local to = spot + Vector3.new(0, 3, 0)
	local L = { id = id, T = T.flight + T.flightPerStud * dist, h = T.apex + T.apexPerStud * dist, from = root.Position, to = to,
		t0 = now(), char = char, root = root, look = look, def = def, knocker = knocker, ownerId = ownerId }
	for _, nm in ipairs({ "LabLeapBV", "LabDash" }) do local o = root:FindFirstChild(nm) if o then o:Destroy() end end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "LabLeapBV"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 1e4
	bv.Velocity = leapVel(L, 0)
	bv.Parent = root
	L.bv = bv
	leaping[char] = L
	char:SetAttribute("LabLeaping", true)
	if T.dash then L.dash = true end -- v361 COMET DASH: a flat rocket (tiny hop), the first person you crash into is punched
	consume(tool, def, L.T + 0.5)
	fxAll("leap", id, char, L.from, to, L.T, L.h, dist, T.radius, T.dash == true)
	return true
end
local function crash(char, L, landed)
	if leaping[char] ~= L then return end
	leaping[char] = nil
	if L.bv.Parent then L.bv:Destroy() end
	if char.Parent then char:SetAttribute("LabLeaping", nil) end
	if not landed then return end
	local T = L.def.lab
	local root = L.root
	local c = root.Position
	local g = Lab.groundBelow(char, c, 8)
	local floorY = g and g.Y or c.Y - 3
	R4.stats.crashes += 1
	fxAll("crash", L.id, char, Vector3.new(c.X, floorY, c.Z), T.radius)
	for _, e in ipairs(CombatUtil.inRadius(c, char, T.radius + 2)) do
		local to = e.root.Position - c
		local fl = flat(to)
		if fl.Magnitude <= T.radius and math.abs(to.Y) < T.height and e.model ~= L.punched then
			local dir = fl.Magnitude > 0.3 and fl.Unit or L.look
			-- the closer to the crater, the harder: full knock inside half the radius, 75% at the rim
			local k = fl.Magnitude <= T.radius * 0.5 and 1 or 0.75
			hit(e, dir, T.knock * k, T.lift, L.knocker, L.ownerId, L.id, k == 1 and "crash" or "crashRim")
		end
	end
end
R4.crash = crash
function R4.stepLeaps(dt)
	local t = now()
	for char, L in pairs(leaping) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		local age = t - L.t0
		local s = age / L.T
		if not char.Parent or not L.root.Parent or not hum or hum.Health <= 0 or not L.bv.Parent then
			crash(char, L, false)
		elseif s >= 1 or age >= L.def.lab.maxFlight then
			crash(char, L, true)
		else
			if L.dash and not L.punched then -- v361: the dash punches the first fighter it reaches
				local T = L.def.lab
				for _, e in ipairs(CombatUtil.inRadius(L.root.Position, char, T.punchRadius or 3.6)) do
					if math.abs(e.root.Position.Y - L.root.Position.Y) < 5 then
						L.punched = e.model
						hit(e, L.look, T.punchKnock or 40, T.punchLift or 0.45, L.knocker, L.ownerId, L.id, "punch")
						break
					end
				end
			end
			if s > (L.dash and 0.97 or 0.55) then -- coming down: crash the moment the feet are on something
				local r = Workspace:Raycast(L.root.Position, Vector3.new(0, -3.6, 0), rayParams(char))
				if r then crash(char, L, true) continue end
			end
			L.bv.Velocity = leapVel(L, s)
		end
	end
end

-- ============================================================================================================
-- 3. SPRING GLOVE (a straight-line punch on a spring, reaches across the gap)
-- ============================================================================================================
-- OFFLINE CANDIDATE: one pending windup per fighter, direction captured once.
local glovePending = {}
local gloveSerial = 0
local GLOVE_WINDUP = 0.25
local function gloveValid(p)
	local ih = _G.SOPItemHandler
	if not ih or ih ~= p.ih or ih.roundGen ~= p.gen then return false end
	if not p.char.Parent or p.root.Parent ~= p.char or p.char:FindFirstChild("HumanoidRootPart") ~= p.root or p.tool.Parent ~= p.char or p.hum.Health <= 0 then return false end
	if p.player and (p.player.Character ~= p.char or p.player:GetAttribute("InRound") ~= true) then return false end
	if not p.player then local bots = Workspace:FindFirstChild("Bots") if not bots or p.char.Parent ~= bots then return false end end
	return true
end
local function gloveFinish(p, cancelled)
	if glovePending[p.char] ~= p then return end
	glovePending[p.char] = nil
	for _,c in ipairs(p.connections) do c:Disconnect() end
	fxAll("gloveWindEnd", p.id, p.char, p.token, cancelled == true)
end
local function gloveCancelAll()
	local list = {} for _,p in pairs(glovePending) do table.insert(list,p) end
	for _,p in ipairs(list) do gloveFinish(p,true) end
end
local gloveRound = SSS:FindFirstChild("RoundStateEvent")
if gloveRound then gloveRound.Event:Connect(function(s)
	if s == "RoundStart" or s == "Intermission" then gloveCancelAll() R4.cancelOpt123() end
end) end
R4.glovePending = glovePending
local function springGlove(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase == "cancel" then local p = glovePending[char] if p then gloveFinish(p,true) end return true end
	if not isLabPhase(a) then return a.phase == "start" end
	if onCd(char, id) or glovePending[char] then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ih = _G.SOPItemHandler
	if not hum or not ih or not tool then return false end
	local p = {char=char,root=root,hum=hum,tool=tool,player=player,ih=ih,gen=ih.roundGen,id=id,connections={}}
	if not gloveValid(p) then return false end
	local dir = aimDir(root, a, 0.3) -- immutable world-space direction; walking carries the origin, turning cannot steer
	gloveSerial += 1 p.token = gloveSerial
	glovePending[char] = p
	table.insert(p.connections, tool.AncestryChanged:Connect(function() if tool.Parent ~= char then gloveFinish(p,true) end end))
	table.insert(p.connections, hum.Died:Connect(function() gloveFinish(p,true) end))
	setCd(char, id, T.cooldown, player) -- same activation-to-activation cooldown, including existing grace
	Lab.stats.swings += 1 R4.stats.punches += 1
	fxAll("gloveWind",id,char,dir,GLOVE_WINDUP,p.token,tool)
	task.delay(GLOVE_WINDUP, function() -- existing SOPWorldClock-aware timer, not client timing
		if glovePending[char] ~= p then return end
		if not gloveValid(p) then gloveFinish(p,true) return end
		local from = root.Position + Vector3.new(0, 0.6, 0) + flat(dir).Unit * 1.4
		local reach = T.reach
		local wall = Workspace:Raycast(from, dir * reach, rayParams(char))
		if wall then reach = math.max(1, (wall.Position - from).Magnitude) end
		fxAll("gloveWindEnd",id,char,p.token)
		fxAll("punch", id, char, from, dir, reach, T.outTime, T.holdTime, T.backTime, wall ~= nil, true, p.token)
		consume(tool, def, T.outTime + T.holdTime + T.backTime + 0.1)
		local push = flat(dir)
		push = push.Magnitude > 0.1 and push.Unit or lookDir(root, a)
		task.delay(T.outTime * 0.8, function()
			if glovePending[char] ~= p then return end
			if not gloveValid(p) then gloveFinish(p,true) return end
			local hits = {}
			for _, e in ipairs(CombatUtil.inRadius(from + dir * (reach / 2), char, reach / 2 + T.width + 2)) do
				local rel = e.root.Position - from
				local along = rel:Dot(dir)
				if along > -0.5 and along <= reach + 1 then
					local closest = from + dir * math.clamp(along, 0, reach)
					if (e.root.Position - closest).Magnitude <= T.width then e.along = along table.insert(hits, e) end
				end
			end
			table.sort(hits, function(x,y) return x.along < y.along end)
			for i = 1, math.min(#hits,T.maxTargets) do
				hit(hits[i],push,i == 1 and T.knock or T.knock2,T.lift,knocker,ownerId,id,i == 1 and "punch" or "punch2")
			end
			gloveFinish(p)
		end)
	end)
	return true
end

Lab.HANDLERS.bubblewand = bubbleWand
Lab.HANDLERS.comet = comet
Lab.HANDLERS.springglove = springGlove
R4.HANDLERS = { bubblewand = bubbleWand, comet = comet, springglove = springGlove }

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	for _,p in pairs(glovePending) do if not gloveValid(p) then gloveFinish(p,true) end end
	local ok, err = pcall(R4.stepBubbles, dt)
	if not ok then warn("[LabItemsR4] bubbles: " .. tostring(err)) end
	ok, err = pcall(R4.stepTraps, dt)
	if not ok then warn("[LabItemsR4] traps: " .. tostring(err)) end
	ok, err = pcall(R4.stepLeaps, dt)
	if not ok then warn("[LabItemsR4] leaps: " .. tostring(err)) end
end)
-- a round ending / a fighter leaving: nothing is held (every bubble, trap and leap ends on its own within ~2 s, and a gone
-- character drops out of the weak tables)
_G.SOPLabItemsR4 = R4
return nil
````

## s0196-part-1

Path: `ServerScriptService/LabItemsServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `c7e84e2f0f7c8cfc9cc32e553c2943a121f93ce0bfb76dcfc6894bb1bb3e2aab`.

````lua
-- LabItemsServer (ServerScriptService Script) — Tab items lab (lane B), Oct 15 2026.
-- Five weapons made from the owner's low-poly weapon pack, each with its own mechanic (work/itemslab/HANDOFF.md):
--   Thunder Bat  hold to charge, let go to swing: a full charge calls lightning on the target + a shockwave ring + a chain
--   Frost Axe    throw it: it boomerangs back; on the way out it FREEZES (1 s), on the way back it smashes (shatter bonus)
--   Shadow Knife blink behind the nearest enemy in front of you and stab them back the way you came (no target = a dash)
--   Magma Wrench wind up and slam: a line of 4 fire geysers erupts in front of you and pops everyone up
--   Wind Sword   slash (close hit) that also sends a wide wind wave forward, shoving everyone it passes
-- How it plugs in: every lab item is v2 + lab in ItemDefs, so ItemHandler.perform (the engine, untouched) does its usual
-- gating (in round, after GO!, frozen / silenced / sticky hands, rate limit) and then hands the action to
-- ItemHandler.v2Perform, which this script wraps (lab items here, everything else to ItemsV2Server as before).
-- Server-authoritative: the client only says "start" / "release" + where it looks; the server times the charge, picks the
-- targets, checks range/angle/line of sight and runs every push through ItemHandler.push (protection, kill credit, the
-- Tank's 35 %, shatter, hex, etc. are exactly the game's). AOE never hits its owner (CombatUtil excludes the user).
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- v395: Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs"))
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local Lab = { version = 1 }
local fxEv = RS:FindFirstChild("LabItemsFX")
if not fxEv then
	fxEv = Instance.new("RemoteEvent")
	fxEv.Name = "LabItemsFX"
	fxEv.Parent = RS
end
Lab.fx = fxEv
local cooldownEv = RS:FindFirstChild("ItemCooldown")

local function IH() return _G.SOPItemHandler end
local function now() return os.clock() end
local function fxAll(...) fxEv:FireAllClients(...) end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function knockerOf(char)
	local plr = Players:GetPlayerFromCharacter(char)
	return plr or char, plr and plr.UserId or 0
end

-- ===================== per-fighter state =====================
local cd = setmetatable({}, { __mode = "k" })      -- [char] = { [id] = readyAt }
local charging = setmetatable({}, { __mode = "k" }) -- [char] = { id = , t0 = }
local flying = setmetatable({}, { __mode = "k" })   -- [tool] = axe flight
Lab.cd, Lab.charging, Lab.flying = cd, charging, flying
Lab.stats = { hits = 0, blocks = 0, swings = 0 }

local function onCd(char, id)
	local c = cd[char]
	return c ~= nil and c[id] ~= nil and now() < c[id]
end
local function setCd(char, id, dur, player)
	cd[char] = cd[char] or {}
	-- a player's client times its own cooldown from when it SENT the action: a small grace like ItemHandler's
	local grace = player and math.min(0.1, dur * 0.2) or 0
	cd[char][id] = now() + dur - grace
	if player and cooldownEv then
  local d=Defs.Items and Defs.Items[id]
  if d and d.roster20 then
   local deadline=Workspace:GetServerTimeNow()+math.max(0,cd[char][id]-now())
   cooldownEv:FireClient(player,id,dur,deadline)
  else cooldownEv:FireClient(player,id,dur) end
 end
end
Lab.setCd, Lab.onCd = setCd, onCd

local function consume(tool, def, delay)
	if not tool or (def.uses or 0) <= 0 then return end
	local left = (tool:GetAttribute("Uses") or def.uses) - 1
	tool:SetAttribute("Uses", math.max(0, left))
	if left <= 0 then
		tool:SetAttribute("UsedUp", true) -- (ItemsV2Server plays the used-up break for everyone)
		task.delay(delay or 0.4, function() if tool.Parent then tool:Destroy() end end)
	end
end
Lab.consume = consume

-- the aim: the client's look, flattened; never more than ~100 degrees off the body (no hitting behind you)
local function lookDir(root, a)
	local look = flat(root.CFrame.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	if a and finite(a.dir) then
		local f = flat(a.dir)
		-- Nov 2 day pass (real client v612): the crosshair wins, even behind your back. The old "ignore an aim more than
		-- ~100 degrees off your body's facing" rule sent a Wrecking Ball / Kick / Lasso the OPPOSITE way to the crosshair
		-- whenever you had walked toward the camera (classic camera turns the body to face where you walk).
		if f.Magnitude > 0.1 then return f.Unit end
	end
	return look
end
Lab.lookDir = lookDir

-- one push through the engine. Returns true if it landed. A protected target = the block FX (+ Shield meter cost in push)
local function hit(e, dir, power, lift, knocker, ownerId, id, tag)
	local ih = IH()
	if not ih or not ih.push then return false end
	local ipush = ih.pushItem or ih.push -- CANDIDATE: item path confirms "+knockback"
	if CombatUtil.isProtected(e.model) then
		ipush(e.root, dir, power, lift, knocker) -- (push itself refuses and charges the Shield meter)
		Lab.stats.blocks += 1
		fxAll("block", id, e.model, e.root.Position)
		return false
	end
	local ok = ipush(e.root, dir, power, lift, knocker)
	if ok then
		Lab.stats.hits += 1
		e.model:SetAttribute("LastItemHit", now())
		fxAll("hit", id, e.model, e.root.Position, ownerId, power, tag)
	end
	return ok == true
end
Lab.hit = hit

-- fighters in front of `pos` along `look` within `range` (flat cone: dot >= minDot), |dy| < dy. Owner excluded.
local function inFront(char, pos, look, range, minDot, dy)
	local out = {}
	for _, e in ipairs(CombatUtil.inRadius(pos, char, range)) do
		local to = e.root.Position - pos
		local f = flat(to)
		if math.abs(to.Y) < (dy or 7) and (f.Magnitude < 1.5 or f.Unit:Dot(look) >= minDot) then
			e.dist = f.Magnitude
			table.insert(out, e)
		end
	end
	table.sort(out, function(a, b) return a.dist < b.dist end)
	return out
end
Lab.inFront = inFront

local function rayParams(char)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { char }
	local bots = Workspace:FindFirstChild("Bots")
	if bots then table.insert(ex, bots) end
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	local fx = Workspace:FindFirstChild("LabFX")
	if fx then table.insert(ex, fx) end
	p.FilterDescendantsInstances = ex
	return p
end
local function clearLine(char, a, b)
	local r = Workspace:Raycast(a, b - a, rayParams(char))
	return r == nil
end
local function groundBelow(char, pos, depth)
	local r = Workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -(depth or 14), 0), rayParams(char))
	return r and r.Position or nil
end
Lab.groundBelow = groundBelow

-- ============================================================================================================
-- 1. THUNDER BAT
-- ============================================================================================================
local function thunderBat(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id = def.id
	local T = def.lab
	if a.phase == "start" then
		if onCd(char, id) then return false end
		charging[char] = { id = id, t0 = now() }
		fxAll("charge", id, char, true)
		return true
	elseif a.phase == "cancel" then
		if charging[char] and charging[char].id == id then charging[char] = nil fxAll("charge", id, char, false) end
		return true
	end
	if a.phase ~= "release" and a.phase ~= "swing" then return false end
	if onCd(char, id) then return false end
	local ch = charging[char]
	charging[char] = nil
	local charge
	if isBot then
		charge = math.clamp(tonumber(a.charge) or 0.7, 0, 1)
	else
		local held = (ch and ch.id == id) and (now() - ch.t0) or 0
		charge = math.clamp(held / T.chargeTime, 0, 1) -- the SERVER's clock decides how charged it is
	end
	local full = charge >= 0.95
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	-- v286 (the owner 4:05 PM Oct 15, "make misses use up ammo"): every swing costs one use, hit OR miss, like the Slam
	-- Hammer (was: only a landed hit / a lightning call). Spent at the swing, so swinging then switching away can't dodge
	-- it; the tool is removed only after the contact frame (T.impact) has played, so the last swing still lands.
	consume(tool, def, T.impact + 0.5)
	local look = lookDir(root, a)
	fxAll("swing", id, char, charge)
	if ch then fxAll("charge", id, char, false) end
	task.delay(T.impact, function() -- the swing's contact frame
		if not root.Parent or tool.Parent ~= char then return end
		local list = inFront(char, root.Position, look, T.range, T.arcDot, 7)
		local main = list[1]
		if not main then fxAll("whiff", id, char) return end
		local power = T.knockMin + (T.knockMax - T.knockMin) * charge
		local lift = T.liftMin + (T.liftMax - T.liftMin) * charge
		local dir = (flat(main.root.Position - root.Position).Magnitude > 0.5 and flat(main.root.Position - root.Position).Unit or look):Lerp(look, 0.5)
		local landed = hit(main, dir, power, lift, knocker, ownerId, id, full and "full" or "tap")
		if full then
			-- lightning from the sky onto the target, a shockwave ring around them, and a chain to the next enemy
			fxAll("bolt", id, char, main.model, main.root.Position)
			local done = { [main.model] = true }
			-- the shockwave ring: everyone close around the target
			for _, e in ipairs((T.ringKnock or 0) > 0 and CombatUtil.inRadius(main.root.Position, char, T.ringRadius) or {}) do -- v360: no ring when ringKnock is 0
				if not done[e.model] then
					done[e.model] = true
					local f = flat(e.root.Position - main.root.Position)
					hit(e, f.Magnitude > 0.3 and f.Unit or look, T.ringKnock, 0.5, knocker, ownerId, id, "ring")
				end
			end
			-- the chain: the lightning jumps on to the nearest enemy the ring didn't reach (extends your reach)
			local chainTo, cd2 = nil, T.chainRange
			for _, e in ipairs(CombatUtil.inRadius(main.root.Position, char, T.chainRange)) do
				local dd = (e.root.Position - main.root.Position).Magnitude
				if not done[e.model] and dd <= cd2 then chainTo, cd2 = e, dd end
			end
			if chainTo then
				done[chainTo.model] = true
				fxAll("chain", id, main.root.Position, chainTo.model)
				local f = flat(chainTo.root.Position - main.root.Position)
				hit(chainTo, f.Magnitude > 0.3 and f.Unit or look, T.chainKnock, 0.45, knocker, ownerId, id, "chain")
			end
			if (T.ringKnock or 0) > 0 then fxAll("ring", id, main.root.Position - Vector3.new(0, 2.6, 0), T.ringRadius) end
		end
		-- (v286: the use was already spent at the swing above; a whiff is no longer free)
	end)
	return true
end

-- ============================================================================================================
-- 2. FROST AXE (boomerang throw)
-- ============================================================================================================
local function axeCatch(tool, f)
	if flying[tool] ~= f then return end
	flying[tool] = nil
	fxAll("axeEnd", f.id, f.char, f.pos, f.token)
	for _, p in ipairs(tool:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("LabBaseT") ~= nil then p.Transparency = p:GetAttribute("LabBaseT") end
	end
	if f.char.Parent and f.player then setCd(f.char, f.id, f.T.catchCooldown, f.player) end
	consume(tool, f.def, 0.3)
end
local axeSeq = 0
local function frostAxe(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) or flying[tool] then return false end
	local look = lookDir(root, a)
	local dir = look
	if finite(a.dir) and a.dir.Magnitude > 0.5 then -- a little up/down aim is allowed (pillars sit at different heights)
		local y = math.clamp(a.dir.Unit.Y, -0.3, 0.3)
		dir = (look * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
	end
	axeSeq += 1
	local f = { id = id, def = def, T = T, char = char, root = root, tool = tool, player = player, knocker = knocker, ownerId = ownerId,
		pos = root.Position + Vector3.new(0, 1.2, 0) + look * 2, dir = dir, t0 = now(), out = true, hitOut = {}, hitBack = {}, token = axeSeq }
	flying[tool] = f
	setCd(char, id, T.maxFlight + T.catchCooldown, player) -- (cleared to the short cooldown when it's caught)
	Lab.stats.swings += 1
	for _, p in ipairs(tool:GetDescendants()) do -- the axe leaves the hand on everyone's screen
		if p:IsA("BasePart") then
			if p:GetAttribute("LabBaseT") == nil then p:SetAttribute("LabBaseT", p.Transparency) end
			p.Transparency = 1
		end
	end
	fxAll("axeThrow", id, char, f.pos, dir, T.speedOut, T.outTime, T.speedBack, f.token)
	return true
end
Lab.axeCatch = axeCatch
function Lab.stepAxes(dt)
	for tool, f in pairs(flying) do
		local t = now() - f.t0
		local done = false
		if not f.char.Parent or not f.root.Parent then
			done = true
		elseif f.out and t >= f.T.outTime then
			f.out = false
		end
		local prev = f.pos
		if not done then
			if f.out then
				f.pos = f.pos + f.dir * f.T.speedOut * dt
				-- a wall turns it around early
				local r = Workspace:Raycast(prev, f.pos - prev, rayParams(f.char))
				if r then f.pos = r.Position f.out = false fxAll("axeBounce", f.id, f.char, r.Position, f.token) end
			else
				local home = f.root.Position + Vector3.new(0, 1, 0)
				local to = home - f.pos
				if to.Magnitude < f.T.catchRadius or t > f.T.maxFlight then done = true
				else f.pos = f.pos + to.Unit * math.min(to.Magnitude, f.T.speedBack * dt) end
			end
		end
		if not done then
			-- everyone the spinning axe passed through this step (segment vs. body)
			local seg = f.pos - prev
			for _, e in ipairs(CombatUtil.inRadius(f.pos, f.char, f.T.hitRadius + seg.Magnitude + 2)) do
				local c = e.root.Position
				local tt = seg.Magnitude > 1e-4 and math.clamp((c - prev):Dot(seg) / seg:Dot(seg), 0, 1) or 0
				local d = (prev + seg * tt - c).Magnitude
				if d <= f.T.hitRadius then
					if f.out and not f.hitOut[e.model] then
						f.hitOut[e.model] = true
						if CombatUtil.isProtected(e.model) then
							hit(e, f.dir, 0, 0, f.knocker, f.ownerId, f.id, "out")
						elseif (f.T.freeze or 0) <= 0 then
							-- v361 pure boomerang: the way out knocks a little and CHILLS (slower for a moment), no freeze
							local d0 = flat(f.dir)
							d0 = d0.Magnitude > 0.1 and d0.Unit or flat(f.root.CFrame.LookVector).Unit
							if hit(e, d0, f.T.outKnock or 20, f.T.outLift or 0.15, f.knocker, f.ownerId, f.id, "out") and (f.T.chill or 0) > 0 then
								local hum = e.model:FindFirstChildOfClass("Humanoid")
								if hum and CombatUtil.setMod then pcall(CombatUtil.setMod, hum, "lab_frostaxe_chill", { mult = 1 - f.T.chill }, f.T.chillTime or 1.5) end
								local rr = RS:FindFirstChild("ItemRemotes") -- (itemFxEv is declared further down)
								local ev = rr and rr:FindFirstChild("ItemFX")
								if ev then pcall(function() ev:FireAllClients("frosty", e.model, "axe") end) end -- v509: "axe" = the Frost Axe chill (ItemClient shows the axe's own text, not the Snowman's)
							end
						else
							local ih = IH()
							if f.knocker and KnockTag then pcall(function() KnockTag:tag(e.model, f.knocker) end) end
							if ih and ih.freezeOn then ih.freezeOn(e.model, { duration = f.T.freeze, shatter = f.T.shatter }) end
							Lab.stats.hits += 1
							fxAll("hit", f.id, e.model, c, f.ownerId, 0, "freeze")
							fxAll("freeze", f.id, e.model, f.T.freeze)
						end
					elseif not f.out and not f.hitBack[e.model] then
						f.hitBack[e.model] = true
						local sdir = seg.Magnitude > 1e-3 and flat(seg) or f.dir
						if sdir.Magnitude < 0.1 then sdir = f.dir end
						hit(e, sdir.Unit, f.T.backKnock, f.T.backLift, f.knocker, f.ownerId, f.id, "back")
					end
				end
			end
		end
		if done then axeCatch(tool, f) end
	end
end

-- ============================================================================================================
-- 3. SHADOW KNIFE (blink strike)
-- ============================================================================================================
local function shadowKnife(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local head = char:FindFirstChild("Head") or root
	local target = nil
	for _, e in ipairs(inFront(char, root.Position, look, T.range, T.coneDot, 12)) do
		if e.dist > 1 and clearLine(char, head.Position, e.root.Position) then target = e break end
	end
	Lab.stats.swings += 1
	local from = root.Position
	if not target then
		-- nobody to strike: a short shadow dash where you look (mobility), cheaper cooldown
		setCd(char, id, T.dashCooldown, player)
		-- v286 (the owner 4:05 PM Oct 15, "make misses use up ammo"): the dash is the knife's miss, so it costs one use too
		-- (was: free). The dash itself still plays out; the tool goes after it.
		consume(tool, def, T.dashTime + 0.3)
		local old = root:FindFirstChild("LabDash") if old then old:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "LabDash"
		bv.MaxForce = Vector3.new(1e5, 0, 1e5)
		bv.Velocity = look * T.dashSpeed
		bv.Parent = root
		game:GetService("Debris"):AddItem(bv, T.dashTime)
		fxAll("dash", id, char, from, look)
		return true
	end
	setCd(char, id, T.cooldown, player)
	local tp = target.root.Position
	local away = flat(tp - from)
	away = away.Magnitude > 0.3 and away.Unit or look
	-- land BEHIND them (the far side), on solid ground; if there's no ground there, land in front of them instead
	local dest = tp + away * T.behind
	local g = groundBelow(char, dest, 12)
	local behind = true
	if not g then
		dest = tp - away * T.behind
		behind = false
	end
	dest = Vector3.new(dest.X, tp.Y, dest.Z)
	local face = flat(tp - dest)
	face = face.Magnitude > 0.1 and face.Unit or -away
	root.CFrame = CFrame.lookAt(dest, dest + face)
	pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	fxAll("blink", id, char, from, dest, target.model)
	task.delay(T.stabDelay, function()
		if not root.Parent or not target.root.Parent then return end
		-- the stab throws them back the way you came (from behind) / straight away from you (from the front)
		local sdir = behind and -away or away
		hit(target, sdir, T.knock, T.lift, knocker, ownerId, id, behind and "behind" or "front")
	end)
	consume(tool, def, 0.5)
	return true
end

-- ============================================================================================================
-- 4. MAGMA WRENCH (geyser line)
-- ============================================================================================================
local function magmaWrench(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	local look = lookDir(root, a)
	fxAll("windup", id, char, T.windup)
	consume(tool, def, T.windup + T.step * T.count + 0.3)
	task.delay(T.windup, function()
		if not root.Parent then return end
		local base = root.Position
		local floorY = base.Y - 3
		local g = groundBelow(char, base, 10)
		if g then floorY = g.Y end
		local hitSet = {}
		fxAll("slam", id, char, Vector3.new(base.X, floorY, base.Z))
		for i = 1, T.count do
			task.delay(T.step * (i - 1), function()
				local c = base + look * (T.first + T.gap * (i - 1))
				local gy = groundBelow(char, Vector3.new(c.X, base.Y, c.Z), 10)
				local spot = Vector3.new(c.X, gy and gy.Y or floorY, c.Z)
				fxAll("geyser", id, spot, T.radius, i, gy ~= nil)
				for _, e in ipairs(CombatUtil.inRadius(spot + Vector3.new(0, 3, 0), char, T.radius + 2)) do
					local to = e.root.Position - spot
					if not hitSet[e.model] and flat(to).Magnitude <= T.radius and to.Y > -2 and to.Y < T.height then
						hitSet[e.model] = true
						local side = flat(to)
						local dir = (look * 0.65 + (side.Magnitude > 0.3 and side.Unit or look) * 0.35)
						hit(e, dir.Unit, T.knock, T.lift, knocker, ownerId, id, "geyser")
					end
				end
			end)
		end
	end)
	return true
end

-- ============================================================================================================
-- 5. WIND SWORD (slash + travelling wind wave)
-- ============================================================================================================
local waves = {}
Lab.waves = waves
local function windSword(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	local look = lookDir(root, a)
	fxAll("swing", id, char, 1)
	local already = {}
	task.delay(T.impact, function()
		if not root.Parent then return end
		local n = 0
		for _, e in ipairs(inFront(char, root.Position, look, T.range, T.arcDot, 7)) do
			if n >= T.maxTargets then break end
			n += 1
			already[e.model] = true
			hit(e, look, T.knock, T.lift, knocker, ownerId, id, "slash")
		end
		local w = { id = id, T = T, char = char, knocker = knocker, ownerId = ownerId, dir = look,
			pos = root.Position + look * 2, start = root.Position + look * 2, t0 = now(), hitSet = already }
		table.insert(waves, w)
		fxAll("wave", id, char, w.pos, look, T.waveSpeed, T.waveRange, T.waveHalfWidth)
	end)
	consume(tool, def, 0.6)
	return true
end
function Lab.stepWaves(dt)
	for i = #waves, 1, -1 do
		local w = waves[i]
		local prev = w.pos
		w.pos = w.pos + w.dir * w.T.waveSpeed * dt
		local travelled = (w.pos - w.start).Magnitude
		local blocked = Workspace:Raycast(prev + Vector3.new(0, 1, 0), w.pos - prev, rayParams(w.char))
		for _, e in ipairs(CombatUtil.inRadius(w.pos, w.char, w.T.waveHalfWidth + w.T.waveSpeed * dt + 3)) do
			if not w.hitSet[e.model] then
				local to = e.root.Position - prev
				local along = to:Dot(w.dir)
				local side = flat(to - w.dir * along).Magnitude
				if along >= -1.5 and along <= (w.pos - prev).Magnitude + 1.5 and side <= w.T.waveHalfWidth and math.abs(to.Y) < w.T.waveHeight then
					w.hitSet[e.model] = true
					hit(e, w.dir, w.T.waveKnock, w.T.waveLift, w.knocker, w.ownerId, w.id, "wave")
				end
			end
		end
		if travelled >= w.T.waveRange or blocked or not w.char.Parent then
			table.remove(waves, i)
			fxAll("waveEnd", w.id, w.char, blocked and blocked.Position or w.pos)
		end
	end
end

-- ============================================================================================================
-- ============================================================================================================
-- 6. CYCLONE MACHETE (spin twice: a cyclone grows around you in 3 pulses and blasts everyone outward)
-- ============================================================================================================
local function cycloneMachete(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player)
	Lab.stats.swings += 1
	local total = T.first + T.pulseGap * (T.pulses - 1)
	fxAll("spin", id, char, total + 0.2)
	consume(tool, def, total + 0.4)
	local hitSet = {} -- each fighter is blasted at most once per spin
	for i = 1, T.pulses do
		task.delay(T.first + T.pulseGap * (i - 1), function()
			if not root.Parent then return end
			local c = root.Position
			local r = T.radius + T.grow * (i - 1)
			fxAll("pulse", id, char, c, r, i)
			for _, e in ipairs(CombatUtil.inRadius(c, char, r + 2)) do -- (inRadius leaves the owner out)
				local to = e.root.Position - c
				local fl = flat(to)
				if not hitSet[e.model] and fl.Magnitude <= r and math.abs(to.Y) < T.height then
					hitSet[e.model] = true
					local dir = fl.Magnitude > 0.3 and fl.Unit or lookDir(root, a)
					hit(e, dir, T.knock + 2 * (i - 1), T.lift, knocker, ownerId, id, "spin")
				end
			end
		end)
	end
	return true
end


-- ============================================================================================================
-- [ItemOverhaul v361] SHADOW KUNAI (aim + mark + blink) and WIND SWORD (parry). Plan: overnight-oct20/DESIGN-PLAN.md.
-- The old shadowKnife / windSword stay above for a def without the new flags (nothing uses them now).
-- ============================================================================================================
local itemFx = nil
local function itemFxEv()
	if itemFx == nil then
		local r = RS:FindFirstChild("ItemRemotes")
		itemFx = (r and r:FindFirstChild("ItemFX")) or false
	end
	return itemFx or nil
end
-- solid ground under a spot, never the sea: a CanCollide part (or terrain that is not water) above the water line
local function solidGround(char, pos, depth)
	local p = rayParams(char)
	pcall(function() p.RespectCanCollide = true end)
	local r = Workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -(depth or 14), 0), p)
	if not r or r.Normal.Y < 0.6 or r.Position.Y < 1.5 then return nil end
	if r.Instance and r.Instance:IsA("Terrain") and r.Material == Enum.Material.Water then return nil end
	return r.Position
end
Lab.solidGround = solidGround

local kunais = setmetatable({}, { __mode = "k" }) -- [char] = the kunai in flight / stuck
Lab.kunais = kunais
local kunaiSeq = 0
local function kunaiEnd(char, K, why)
	if kunais[char] ~= K then return end
	kunais[char] = nil
	fxAll("kunaiEnd", K.id, char, K.token, why)
	if char.Parent then setCd(char, K.id, K.T.cooldown, K.player) end
	consume(K.tool, K.def, 0.3) -- (the use goes when the kunai is done: the last kunai can still blink)
end
Lab.kunaiEnd = kunaiEnd
local function kunaiBlink(char, root, K)
	local T = K.T
	local from = root.Position
	local dest, face, victim, behind = nil, nil, K.victim, true
	if victim and victim.model.Parent and victim.root.Parent then
		local tp = victim.root.Position
		local away = flat(tp - from)
		away = away.Magnitude > 0.3 and away.Unit or flat(K.dir).Unit
		dest = tp + away * T.behind
		if not solidGround(char, dest, 14) then dest = tp - away * T.behind behind = false end
		if not solidGround(char, dest, 14) then dest = nil end -- v511: neither side has ground (victim over the gap / in the water): no blink into the sea
		if dest then
			dest = Vector3.new(dest.X, tp.Y, dest.Z)
			face = flat(tp - dest)
		end
	elseif K.stuckAt then
		dest = K.stuckAt
		face = flat(K.dir)
	end
	if not dest then kunaiEnd(char, K, "lost") return false end
	face = face.Magnitude > 0.1 and face.Unit or flat(root.CFrame.LookVector).Unit
	root.CFrame = CFrame.lookAt(dest, dest + face)
	pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	Lab.stats.blinks = (Lab.stats.blinks or 0) + 1
	fxAll("blink", K.id, char, from, dest, victim and victim.model or nil)
	if victim then
		task.delay(T.stabDelay, function()
			if not root.Parent or not victim.root.Parent then return end
			local sdir = flat(victim.root.Position - root.Position)
			sdir = sdir.Magnitude > 0.2 and sdir.Unit or face
			hit(victim, sdir, T.stabKnock, T.stabLift, K.knocker, K.ownerId, K.id, behind and "behind" or "front")
		end)
	end
	kunaiEnd(char, K, "blink")
	return true
end
Lab.kunaiBlink = kunaiBlink
local function shadowKunai(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not T.kunai then return shadowKnife(char, root, def, a, knocker, ownerId, player, tool, isBot) end
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	local K = kunais[char]
	if K then
		if K.stuck and K.tool == tool then return kunaiBlink(char, root, K) end
		return false -- (still flying)
	end
	if onCd(char, id) then return false end
	local look = lookDir(root, a)
	local dir = look
	if finite(a.dir) and a.dir.Magnitude > 0.5 then -- a little up/down aim (pillars sit at different heights)
		local y = math.clamp(a.dir.Unit.Y, -T.maxY, T.maxY)
		dir = (look * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
	end
	kunaiSeq += 1
	local start = root.Position + Vector3.new(0, 1.2, 0) + look * 1.5
	K = { id = id, def = def, T = T, char = char, root = root, tool = tool, player = player, knocker = knocker, ownerId = ownerId,
		isBot = isBot, pos = start, start = start, dir = dir, t0 = now(), token = kunaiSeq }
	kunais[char] = K
	setCd(char, id, T.rearm, player) -- the thrower may press again almost at once (the blink)
	Lab.stats.swings += 1
	fxAll("kunai", id, char, start, dir, T.speed, T.range, K.token)
	return true
end
Lab.shadowKunai = shadowKunai
function Lab.stepKunais(dt)
	local t = now()
	for char, K in pairs(kunais) do
		if not char.Parent or not K.root.Parent then
			kunaiEnd(char, K, "gone")
		elseif K.stuck then
			if t > K.stuckUntil then kunaiEnd(char, K, "expired")
			elseif K.victim and (not K.victim.model.Parent or not K.victim.root.Parent) then kunaiEnd(char, K, "lost")
			elseif K.isBot and t - K.stuckT >= 0.25 then kunaiBlink(char, K.root, K) end
		else
			local prev = K.pos
			local travelled = (prev - K.start).Magnitude
			local stepLen = math.min(K.T.speed * dt, math.max(0, K.T.range - travelled))
			local step = K.dir * stepLen
			local best, bt = nil, 2
			if stepLen > 1e-4 then
				local ss = step:Dot(step)
				for _, e in ipairs(CombatUtil.inRadius(prev + step / 2, char, stepLen / 2 + K.T.hitRadius + 2)) do
					local c = e.root.Position
					local tt = math.clamp((c - prev):Dot(step) / ss, 0, 1)
					if (prev + step * tt - c).Magnitude <= K.T.hitRadius and tt < bt then best, bt = e, tt end
				end
			end
			local wall = nil
			if stepLen > 1e-4 then
				local p = rayParams(char)
				pcall(function() p.RespectCanCollide = true end)
				wall = Workspace:Raycast(prev, step, p)
			end
			if wall and best and (wall.Position - prev).Magnitude < stepLen * bt then best = nil end
			if best then
				K.pos = prev + step * bt
				local fd = flat(K.dir)
				local landed = hit(best, fd.Magnitude > 0.1 and fd.Unit or flat(K.root.CFrame.LookVector).Unit, K.T.knock, K.T.lift, K.knocker, K.ownerId, K.id, "kunai")
				if landed then
					K.stuck, K.victim, K.stuckT, K.stuckUntil = true, best, t, t + K.T.window
					fxAll("kunaiStick", K.id, char, K.token, best.model, K.pos)
				else
					kunaiEnd(char, K, "blocked")
				end
			elseif wall then
				K.pos = wall.Position
				local spot = nil
				if wall.Normal.Y > 0.6 then
					local g = solidGround(char, wall.Position, 6)
					if g then spot = g + Vector3.new(0, 3, 0) end
				else
					local g = solidGround(char, wall.Position + wall.Normal * 2, 14)
					if g then spot = g + Vector3.new(0, 3, 0) end
				end
				if spot then
					K.stuck, K.stuckAt, K.stuckT, K.stuckUntil = true, spot, t, t + K.T.window
					fxAll("kunaiStick", K.id, char, K.token, nil, wall.Position, wall.Normal)
				else
					kunaiEnd(char, K, "miss")
				end
			else
				K.pos = prev + step
				if travelled + stepLen >= K.T.range - 1e-3 then kunaiEnd(char, K, "miss") end
			end
		end
	end
end

-- WIND SWORD PARRY: the guard window lives on the character (SOPParryUntil, os.clock); ItemHandler.push checks it, cancels the
-- hit, blows the attacker away and calls Lab.onParry (the short cooldown + the PARRY! effect)
local parryInfo = setmetatable({}, { __mode = "k" })
Lab.parryInfo = parryInfo
local function windParry(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local id, T = def.id, def.lab
	if not T.parry then return windSword(char, root, def, a, knocker, ownerId, player, tool, isBot) end
	if a.phase ~= "release" and a.phase ~= "swing" then return a.phase == "start" or a.phase == "cancel" end
	if onCd(char, id) then return false end
	setCd(char, id, T.cooldown, player) -- (cut to the short cooldown when the parry lands)
	Lab.stats.swings += 1
	local token = (char:GetAttribute("SOPParryTok") or 0) + 1
	char:SetAttribute("SOPParryTok", token)
	char:SetAttribute("SOPParryKnock", T.reflectKnock)
	char:SetAttribute("SOPParryLift", T.reflectLift)
	char:SetAttribute("SOPParryUntil", now() + T.window)
	parryInfo[char] = { id = id, T = T, player = player, token = token, landed = false }
	fxAll("guard", id, char, T.window)
	task.delay(T.window + 0.05, function()
		if char.Parent and char:GetAttribute("SOPParryTok") == token then char:SetAttribute("SOPParryUntil", nil) end
	end)
	return true
end
Lab.windParry = windParry
function Lab.onParry(model, attacker, attackerPos)
	local P = parryInfo[model]
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if P and not P.landed then
		P.landed = true
		Lab.stats.parries = (Lab.stats.parries or 0) + 1
		setCd(model, P.id, P.T.parryCooldown, P.player)
	end
	fxAll("parry", P and P.id or "WindSword", model, root and root.Position or attackerPos, attacker, attackerPos)
end
task.spawn(function()
	for _ = 1, 3000 do
		local ih = IH()
		if ih then ih.onParry = Lab.onParry return end
		task.wait(0.2)
	end
end)
-- ===================== [/ItemOverhaul v361] =====================

local HANDLERS = { thunderbat = thunderBat, frostaxe = frostAxe, shadowknife = shadowKunai, magmawrench = magmaWrench, windsword = windParry, cyclone = cycloneMachete }
Lab.HANDLERS = HANDLERS

function Lab.perform(key, player, char, knocker, id, a, tool, def)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or type(a) ~= "table" or type(a.phase) ~= "string" then return false end
	local fn = HANDLERS[def.lab and def.lab.mech or ""]
	if not fn then return false end
	if tool:GetAttribute("UsedUp") then return false end
	local isBot = player == nil
	local kn, ownerId = knockerOf(char)
	local ok, res = pcall(fn, char, root, def, a, knocker or kn, ownerId, player, tool, isBot)
	if not ok then warn("[LabItems] " .. tostring(id) .. ": " .. tostring(res)) return false end
	return res == true
end

function Lab.sweep()
	for ch, c in pairs(charging) do
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if not ch.Parent or not hum or hum.Health <= 0 then
			charging[ch] = nil
			fxAll("charge", c.id, ch, false)
		end
	end
end
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	pcall(Lab.sweep)
	local ok, err = pcall(Lab.stepAxes, dt)
	if not ok then warn("[LabItems] axes: " .. tostring(err)) end
	ok, err = pcall(Lab.stepWaves, dt)
	if not ok then warn("[LabItems] waves: " .. tostring(err)) end
	ok, err = pcall(Lab.stepKunais, dt) -- v361
	if not ok then warn("[LabItems] kunai: " .. tostring(err)) end
end)

-- cleanup: a fighter who dies / leaves loses any half-done charge; an axe in flight comes home (or vanishes) on its own
local function hookChar(ch)
	local hum = ch:FindFirstChildOfClass("Humanoid") or ch:WaitForChild("Humanoid", 5)
	if hum then hum.Died:Connect(function() charging[ch] = nil cd[ch] = nil end) end
end
for _, p in ipairs(Players:GetPlayers()) do if p.Character then task.spawn(hookChar, p.Character) end p.CharacterAdded:Connect(hookChar) end
Players.PlayerAdded:Connect(function(p) p.CharacterAdded:Connect(hookChar) end)

-- ===================== wiring: wrap ItemHandler.v2Perform (ItemsV2Server sets it; we sit in front of it) ==========
local wrapper
local inner = nil
wrapper = function(key, player, char, knocker, id, a, tool, def)
	if def and def.lab then return Lab.perform(key, player, char, knocker, id, a, tool, def) end
	if inner then return inner(key, player, char, knocker, id, a, tool, def) end
	return false
end
Lab.wrapper = wrapper
local ihRef = nil -- the ItemHandler this script wraps (captured once: never someone else's)
local function ensureWrapped()
	ihRef = ihRef or IH()
	local ih = ihRef
	if not ih then return false end
	local cur = ih.v2Perform
	if cur ~= wrapper then
		-- never take another lab wrapper as the inner one (a re-run of this script would loop forever)
		if cur ~= nil and _G.SOPLabWrappers and _G.SOPLabWrappers[cur] then return true end
		inner = cur -- (ItemsV2Server's, or nil if it isn't up yet: it will set its own and we re-wrap)
		ih.v2Perform = wrapper
	end
	return true
end
_G.SOPLabWrappers = _G.SOPLabWrappers or setmetatable({}, { __mode = "k" })
_G.SOPLabWrappers[wrapper] = true
Lab.ensureWrapped = ensureWrapped
task.spawn(function()
	for _ = 1, 3000 do -- keep re-wrapping for the first few minutes in case ItemsV2Server (re)sets it after us
		ensureWrapped()
		task.wait(0.2)
	end
	while true do ensureWrapped() task.wait(2) end
end)

_G.SOPLabItems = Lab
return nil

````

## s0197-part-1

Path: `ServerScriptService/LeaderboardManager.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `013003a6b93fb7c6465a0dfe77dde429488b0e5310ec204115deab53c70a762e`.

````lua
-- LeaderboardManager: tracks Most Rolls, Most Wins, Most Robux Spent
-- Updates 3 SurfaceGuis under Workspace.LeaderboardHub every 30s.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")

local STORE_VERSION = "v1"
local rollsStore = DataStoreService:GetOrderedDataStore("LB_TotalRolls_" .. STORE_VERSION)
local winsStore  = DataStoreService:GetOrderedDataStore("LB_TotalWins_" .. STORE_VERSION)
local robuxStore = DataStoreService:GetOrderedDataStore("LB_RobuxSpent_" .. STORE_VERSION)

-- v74 (Tab night shift): names are cached. The boards refresh every 30 s and used to look up all 30 names again each time
-- (30 web calls per refresh per server, each one yielding; a throttled call showed "Player_<id>" on the board).
local nameCache = {} -- [userId] = name (a failed lookup is retried on a later refresh)
local function safeGetName(userId)
	if nameCache[userId] then return nameCache[userId] end
	local inGame = Players:GetPlayerByUserId(userId)
	if inGame then nameCache[userId] = inGame.Name return inGame.Name end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	 end)
	if ok and name then nameCache[userId] = name return name end
	return "Player_" .. userId
end

-- ==================== Track TotalRolls ====================
local RollSpent = SSS:WaitForChild("RollSpent", 10)
if RollSpent then
	RollSpent.Event:Connect(function(player)
		local cur = player:GetAttribute("TotalRolls") or 0
		player:SetAttribute("TotalRolls", cur + 1)
	end)
end

-- ==================== Track RobuxSpent ====================
-- Product prices lookup via MarketplaceService
local productPriceCache = {}
local function getProductPrice(productId)
	if productPriceCache[productId] then return productPriceCache[productId] end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(productId, Enum.InfoType.Product)
	end)
	if ok and info and info.PriceInRobux then
		productPriceCache[productId] = info.PriceInRobux
		return info.PriceInRobux
	end
	return 0
end

-- Shared product config (single source of truth for ids + rewards)
local ShopProducts = require(RS:WaitForChild("ShopProducts", 10))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 10))

-- THE ONLY ProcessReceipt in the game (Tab, Oct 2026: hardened for the new shop's real developer products).
-- Grants cash / rolls from ShopConfig.Products (v13: and +1 hour of world-wide Global 2x Luck, see GlobalLuckService). Waits for the player's data to load, never grants the same
-- PurchaseId twice in one server, only counts RobuxSpent once the grant really happened, and asks DataManager
-- to save right away so a purchase isn't lost if the server closes before the next autosave.
local grantedReceipts = {} -- [PurchaseId] = true
local saveNow = SSS:FindFirstChild("DataSaveNow")
MarketplaceService.ProcessReceipt = function(receiptInfo)
	if grantedReceipts[receiptInfo.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		-- Player left before we could grant; Roblox retries the next time they join a server.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if player:GetAttribute("DataLoaded") ~= true then
		local t0 = os.clock()
		repeat task.wait(0.25) until player:GetAttribute("DataLoaded") == true or not player.Parent or os.clock() - t0 > 15
		if player:GetAttribute("DataLoaded") ~= true or not player.Parent then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	-- Tab (save-wipe fix follow-up, Oct 10 2026): a session whose save is blocked (its load failed, or another server owns the
	-- save) could never keep this grant, so don't consume the receipt: Roblox retries it on their next join. Studio is exempt.
	if player:GetAttribute("SaveBlocked") == true and not game:GetService("RunService"):IsStudio() then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local entry = ShopProducts:getByProductId(receiptInfo.ProductId)
	local rewardInfo = nil
	-- paid-roll restriction repair (Nov 13 2026): ONE fail-closed policy recheck at receipt time for every
	-- paid-random product type: bonusspins (paid Daily Spin spins), rolls (Robux roll packs), coins (Robux cash
	-- is spendable on rolls, so it is a paid in-game currency for random items) and globalluck (a "probability
	-- modifier item"). A restricted or unverified buyer is never granted: NotProcessedYet leaves the receipt
	-- pending and Roblox retries it the next time they join (official docs do not state how Roblox settles the
	-- charge for a permanently ungranted receipt; that remedy sits with Roblox support, not this code). The
	-- ShopService / DailySpinClient gates stay the first line for real players; this is the server-side backstop
	-- a client bypass cannot skip. Passes are not receipts (no blocking decision exists for them); the Luck2x
	-- pass stays client-gated in ShopService.
	if entry and (entry.def.type == "bonusspins" or entry.def.type == "rolls" or entry.def.type == "coins" or entry.def.type == "globalluck") then
		if player:GetAttribute("PaidRandomRestricted") ~= false then
			warn("[Shop] paid-random purchase blocked by policy for " .. player.Name .. " product " .. tostring(receiptInfo.ProductId))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	if entry and entry.def.type == "bonusspins" then
		local dss = SSS:FindFirstChild("DailySpinServer")
		local grantFn = dss and dss:FindFirstChild("GrantBonusSpins")
		local okG, granted = pcall(function()
			return grantFn and grantFn:Invoke(player, entry.def.amount, receiptInfo.PurchaseId) == true
		end)
		if not okG or not granted then
			warn("[Shop] could not grant spin product " .. tostring(receiptInfo.ProductId) .. " to " .. player.Name)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		rewardInfo = { type = "bonusspins", amount = entry.def.amount, key = entry.key }
	elseif entry and entry.def.type == "globalluck" then
		-- Global 2x Luck (1 hour, repeatable): extend the WORLD-WIDE end time (MemoryStore, atomic, idempotent per
		-- PurchaseId across servers). Granted only after the shared write succeeded; otherwise Roblox retries.
		local okGL, newEnd = pcall(function()
			return require(SSS:WaitForChild("GlobalLuckService", 10)).extend(receiptInfo.PurchaseId, entry.def.seconds or 3600, player)
		end)
		if not okGL or not newEnd then
			warn("[Shop] Global 2x Luck could not be extended for " .. player.Name .. ": " .. tostring(newEnd))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		rewardInfo = { type = "globalluck", amount = entry.def.seconds or 3600, key = entry.key, endsAt = newEnd }
	elseif entry then
		local def = entry.def
		local ok, granted = pcall(function()
			if def.type == "coins" then
				return ServerUtil:addCoins(player, def.amount) == true
			elseif def.type == "rolls" then
				ServerUtil:addAttribute(player, "Rolls", def.amount, 0)
				return true
			end
			return false
		end)
		if not ok or not granted then
			-- Do not consume the receipt if granting failed, so Roblox retries it.
			warn("[Shop] could not grant product " .. tostring(receiptInfo.ProductId) .. " to " .. player.Name)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	grantedReceipts[receiptInfo.PurchaseId] = true
	-- tell the buyer's client so the shop can play its reward animation (visual only; never affects the grant)
	if entry then
		local rewardEvent = RS:FindFirstChild("ShopRewardGranted")
		if rewardEvent then
			pcall(function() rewardEvent:FireClient(player, rewardInfo or { type = entry.def.type, amount = entry.def.amount, key = entry.key }) end)
		end
	end

	-- track RobuxSpent (leaderboard) once the purchase is granted
	local price = tonumber(receiptInfo.CurrencySpent) or 0
	if price <= 0 then price = getProductPrice(receiptInfo.ProductId) end
	if price > 0 then
		local cur = player:GetAttribute("RobuxSpent") or 0
		player:SetAttribute("RobuxSpent", cur + price)
	end
	-- v73: save right now and WAIT for it (up to ~10 s) before telling Roblox the purchase is done, so a server that closes
	-- a moment later can't lose a paid grant. Falls back to the old fire-and-forget save if the sync save isn't there.
	local saveSync = SSS:FindFirstChild("DataSaveSync")
	local synced = false
	if saveSync then
		local done = false
		task.spawn(function()
			local ok, r = pcall(function() return saveSync:Invoke(player) end)
			synced = ok and r == true
			done = true
		end)
		local t0 = os.clock()
		while not done and os.clock() - t0 < 10 do task.wait(0.1) end
	end
	if not synced then
		saveNow = saveNow or SSS:FindFirstChild("DataSaveNow")
		if saveNow then saveNow:Fire(player) end
	end

	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- Gamepass bought in this session: unlock it right away (DataManager also re-checks real ownership on every join).
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamepassId, wasPurchased)
	if not wasPurchased or not player then return end
	local entry = ShopProducts:getByGamePassId(gamepassId)
	if entry then
		pcall(function() player:SetAttribute("Pass_" .. entry.def.pass, true) end)
		saveNow = saveNow or SSS:FindFirstChild("DataSaveNow")
		if saveNow then saveNow:Fire(player) end
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(gamepassId, Enum.InfoType.GamePass)
	end)
	if ok and info and info.PriceInRobux then
		local cur = player:GetAttribute("RobuxSpent") or 0
		player:SetAttribute("RobuxSpent", cur + info.PriceInRobux)
	end
end)

-- ==================== Save to OrderedDataStores ====================
local lastWritten = {} -- [userId] = { r = rolls, w = wins, x = robux } last values this server wrote
local function saveStats(player)
	local uid = player.UserId
	local totalRolls = player:GetAttribute("TotalRolls") or 0
	local wins = 0
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local w = leaderstats:FindFirstChild("Wins")
		if w then wins = w.Value end
	end
	local robuxSpent = player:GetAttribute("RobuxSpent") or 0

	-- v74: only write a board value that changed since this server last wrote it (these writes share the per-server
	-- DataStore budget with player saves; unchanged values were rewritten for every player every minute)
	local last = lastWritten[uid] or {}
	lastWritten[uid] = last
	if totalRolls > 0 and last.r ~= totalRolls then if pcall(function() rollsStore:SetAsync(tostring(uid), totalRolls) end) then last.r = totalRolls end end
	if wins > 0       and last.w ~= wins then if pcall(function() winsStore:SetAsync(tostring(uid), wins) end) then last.w = wins end end
	if robuxSpent > 0 and last.x ~= robuxSpent then if pcall(function() robuxStore:SetAsync(tostring(uid), robuxSpent) end) then last.x = robuxSpent end end
end

Players.PlayerRemoving:Connect(function(player)
	task.spawn(function() pcall(saveStats, player) lastWritten[player.UserId] = nil end)
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, p in ipairs(Players:GetPlayers()) do
			pcall(saveStats, p)
		end
	end
end)

-- ==================== Update SurfaceGui displays ====================
local hub = workspace:WaitForChild("LeaderboardHub", 30)
if not hub then return end

local function formatNumber(n)
	if n >= 1000000 then return string.format("%.1fM", n/1000000) end
	if n >= 1000    then return string.format("%.1fK", n/1000) end
	return tostring(n)
end

local function fetchTop(store, count)
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, count or 10)
	end)
	-- bug hunt 2 (Nov 10): a failed read returns nil, so the board keeps the list it shows (it used to blank every row to "---" for 30 s)
	if not ok or not pages then return nil end
	local ok2, data = pcall(function() return pages:GetCurrentPage() end)
	if not ok2 or type(data) ~= "table" then return nil end
	local out = {}
	for _, entry in ipairs(data) do
		table.insert(out, {userId = tonumber(entry.key), value = entry.value})
	end
	return out
end

local function refreshBoard(boardModel, storeName, store)
	local display = boardModel:FindFirstChild("DisplayBoard")
	if not display then return end
	local ui = display:FindFirstChild("UI")
	if not ui then return end
	local list = ui:FindFirstChild("List")
	if not list then return end

	local top
	if storeName == "Leaderboard_MostRolls" then
		-- v498 (the owner 9:57 AM Oct 25, Oct-24 G4): until launch DevKitGrant tops the owner's account up to 1000 rolls, so the dev / test
		-- accounts are left off the MOST ROLLS board (display only: what is saved is not touched). Empty this list to show them again.
		local LB_HIDE_FROM_ROLLS = { [<owner user id>] = true, [11820914401] = true } -- KryptonationYT, SOP_Tester8
		local got = fetchTop(store, 12)
		if not got then return end
		top = {}
		for _, e in ipairs(got) do
			if not LB_HIDE_FROM_ROLLS[e.userId] and #top < 10 then table.insert(top, e) end
		end
	else
		top = fetchTop(store)
		if not top then return end
	end
	for i = 1, 10 do
		local row = list:FindFirstChild("Row_" .. i)
		if row then
			local pname = row:FindFirstChild("PlayerName")
			local val = row:FindFirstChild("Value")
			local entry = top[i]
			if entry then
				if pname then pname.Text = safeGetName(entry.userId) end
				if val then val.Text = formatNumber(entry.value) end
			else
				if pname then pname.Text = "---" end
				if val then val.Text = "0" end
			end
		end
	end
end

local boards = {
	{name = "Leaderboard_MostRolls", store = rollsStore},
	{name = "Leaderboard_MostWins",  store = winsStore},
	{name = "Leaderboard_MostRobux", store = robuxStore},
}

local function refreshAll()
	for _, b in ipairs(boards) do
		local model = hub:FindFirstChild(b.name)
		if model then
			pcall(refreshBoard, model, b.name, b.store)
		end
	end
end

-- Initial refresh after a short delay so data has time to appear
task.spawn(function()
	task.wait(3)
	refreshAll()
	while true do
		task.wait(30)
		refreshAll()
	end
end)
````
