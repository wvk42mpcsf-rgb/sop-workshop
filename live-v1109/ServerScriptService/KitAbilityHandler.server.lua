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
local function impulse(part, vel)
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
		impulse(e.root, (dir.Unit * (def.power or 70) + Vector3.new(0, 35, 0)) * CombatUtil.knockbackScale(e.model)) -- v67: Tank takes less (CombatUtil.TANK_KNOCKBACK)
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
				impulse(t.root, (push * YAWN_POWER + Vector3.new(0, YAWN_LIFT, 0)) * CombatUtil.knockbackScale(t.model))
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

-- SOP v347 (assistant, Oct 20 2026; the owner, Oct 19 2:40 PM: "he will belly flop in a place that knocks people back"): the Tank's BELLY FLOP
-- replaces Ground Pound (same Q / button, 16 s cooldown, radius 18, lift 35, same KnockTag kill credit, same protection rules, bots
-- hit too, Tank targets take their 50% less).
-- SOP v350 (assistant, Oct 19 2026; the owner 6:18 PM: "he should be able to aim it ... if you hold it down and aim ... make the belly jump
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
		impulse(e.root, (dir.Unit * (def.power or 56) + Vector3.new(0, 35, 0)) * CombatUtil.knockbackScale(e.model) * dmgM) -- Tank targets 50% less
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
			do local WC = rawget(_G, "SOPWorldClock") if WC and WC.heldSince and WC.heldSince(t0) > 0 then return end end -- (assistant, Oct 31 sweep) a Chronos freeze caught him mid-air: he was let go there, no mid-air belly impact after the thaw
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
	do local ch = player.Character if ch and (tonumber(ch:GetAttribute("SOPTimeStopUntil")) or 0) > os.clock() then return end end -- (assistant, Oct 31 sweep) frozen in time by a Clock Bomb = no blessing (same rule as the other blessing servers)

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

	local uid = player.UserId
	lastUse[uid] = lastUse[uid] or {}
	local now = os.clock()
	if lastUse[uid][kitName] and now - lastUse[uid][kitName] < (def.cooldown or 10) then return end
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
		remote:FireClient(player, kitName, def.cooldown or 10)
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
