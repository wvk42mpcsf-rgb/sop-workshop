-- FlashServer (Tab, SOP Test, Oct 23 2026, nextpass task ee7ad545): FLASH's blessing "Lightning Dash".
-- The owner 11:06 AM: "give abilities to blessings who don't got any yet and visuals to them too". Before: a plain +60 speed for 3 s.
-- Now (Q / Y / the BLESSING button, 12 s): he crackles with electricity and DASHES in a straight blur where the camera looks, up to
-- 100 studs in under half a second, right across the gap to the next pillar (~88 studs) if it is in line. He stops at the farthest
-- solid ground along that line (never past an edge: no ground ahead = he dashes to just inside his own pillar's edge). Anyone he
-- blurs past (players and bots, within 5 studs of his line) is shoved sideways off the line (power 52, kill credit to him).
-- Look: a yellow lightning trail, yellow afterimages of his body every few frames, jagged lightning arcs along the path, sparks and a
-- thunder crack at both ends, an FOV punch on his screen (FlashClient). After the dash he keeps +24 speed for 2 s.
-- Server-driven like Phoenix Dive / Water Dash (AlignPosition, rigid); death, round end, a morph, Chronos's freeze, leaving or a
-- respawn mid-dash let go at once. Hooks: UseKitAbility beside KitAbilityHandler (kind "lightningdash" has no entry there).
-- ROLLBACK: disable this script + FlashClient, restore KitAbilities from ServerStorage.SOPflash_Removed (kind back to "speed").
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
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 12, RANGE = 100, MIN = 8, STEP = 2, EDGE = 3.5, FEET = 3.0, SPEED = 210, T_MIN = 0.22,
	HIT_R = 5, POWER = 52, LIFT = 0.35, AFTER_SPEED = 24, AFTER_T = 2, CAST = 0.12, AIM_FRESH = 1.5, WATER_Y = -1,
}
local ANIM = { dash = "rbxassetid://109015214627077" }
local SND = { zap = "rbxassetid://9125980435", crack = "rbxassetid://9117982785", whoosh = "rbxassetid://9126229490" }
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds" }
local VOLT = Color3.fromRGB(255, 230, 60)
local WHITE = Color3.fromRGB(255, 255, 220)
local RED = Color3.fromRGB(220, 40, 30)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local fEvent = RS:FindFirstChild("FlashEvent")
if not fEvent then fEvent = Instance.new("RemoteEvent") fEvent.Name = "FlashEvent" fEvent.Parent = RS end
local function now() return os.clock() end
local active, readyAt, aimOf = {}, {}, {}
local Flash = { active = active, readyAt = readyAt, aimOf = aimOf, CFG = CFG }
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
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena) and inst or nil
end
local function falling(m) return m and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
-- solid ground under (x, z) near his feet height: the hit, or nil
local function groundAt(x, z, feetY, rp)
	local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(x, feetY + 7, z), Vector3.new(0, -22, 0), rp) end)
	if not ok or not hit or hit.Normal.Y < 0.7 then return nil end
	if hit.Position.Y < CFG.WATER_Y + 3 or hit.Position.Y > feetY + 5 or hit.Position.Y < feetY - 14 then return nil end
	if falling(pillarOf(hit.Instance)) then return nil end
	return hit
end
-- the plan: walk the aim line in STEP increments, keep the farthest point that has ground and EDGE studs of ground before an edge,
-- and stop at the first wall
local function plan(char, B, dir)
	local rp = rayParams(char)
	local feetY = B.Y - CFG.FEET
	local samples = {}
	local n = math.floor(CFG.RANGE / CFG.STEP)
	for i = 1, n do
		local d = i * CFG.STEP
		local p = B + dir * d
		local g = groundAt(p.X, p.Z, feetY, rp)
		samples[i] = { d = d, g = g }
	end
	-- walls: a ray along the line at chest and knee height
	local wallAt = CFG.RANGE + 1
	for _, h in ipairs({ 0.5, -1.8 }) do
		local ok, hit = pcall(function() return Workspace:Raycast(B + Vector3.new(0, h, 0), dir * CFG.RANGE, rp) end)
		if ok and hit and hit.Normal.Y < 0.6 then wallAt = math.min(wallAt, hit.Distance - 2) end
	end
	-- the farthest sample with ground all round it (EDGE studs in 8 directions, so he never stops on a lip or a corner)
	local best
	for i = n, 1, -1 do
		local s = samples[i]
		if s.d <= wallAt and s.d >= CFG.MIN and s.g then
			local p = B + dir * s.d
			local okRing = true
			for k = 0, 7 do
				local a = k * math.pi / 4
				if not groundAt(p.X + math.cos(a) * CFG.EDGE, p.Z + math.sin(a) * CFG.EDGE, feetY, rp) then okRing = false break end
			end
			if okRing then best = s break end
		end
	end
	if not best then return nil end
	local land = Vector3.new(B.X + dir.X * best.d, best.g.Position.Y + CFG.FEET, B.Z + dir.Z * best.d)
	-- a gap crossed on the way? (any sample with no ground before the landing)
	local gap = false
	for i = 1, n do local s = samples[i] if s.d >= best.d then break end if not s.g then gap = true break end end
	return { land = land, dist = best.d, gap = gap, target = pillarOf(best.g.Instance) }
end
Flash.plan = plan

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
-- a jagged lightning arc from a to b: 4-6 thin neon segments with random kinks, gone in 0.15-0.25 s
local function bolt(a, b, color, w)
	local n = math.clamp(math.floor((b - a).Magnitude / 3), 3, 7)
	local prev = a
	for i = 1, n do
		local u = i / n
		local p = a:Lerp(b, u)
		if i < n then p = p + Vector3.new((math.random() - 0.5) * 2.2, (math.random() - 0.5) * 2.2, (math.random() - 0.5) * 2.2) end
		local len = (p - prev).Magnitude
		if len > 0.05 then
			local seg = anchored("FlashBolt", Vector3.new(w or 0.18, w or 0.18, len), CFrame.lookAt(prev, p) * CFrame.new(0, 0, -len / 2), color or WHITE, 0)
			TweenService:Create(seg, TweenInfo.new(0.18 + math.random() * 0.08), { Transparency = 1 }):Play()
			Debris:AddItem(seg, 0.3)
		end
		prev = p
	end
end
Flash.bolt = bolt
local function afterimage(char)
	for _, nm in ipairs({ "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }) do
		local p = char:FindFirstChild(nm)
		if p and p:IsA("BasePart") then
			local g = anchored("FlashGhost", p.Size, p.CFrame, VOLT, 0.45)
			TweenService:Create(g, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1 }):Play()
			Debris:AddItem(g, 0.3)
		end
	end
end
local function bodyFX(char, root)
	local made = {}
	local a0 = Instance.new("Attachment") a0.Name = "FlashTrailA" a0.Position = Vector3.new(0, 1, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "FlashTrailB" a1.Position = Vector3.new(0, -1.2, 0) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "FlashTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.35 tr.LightEmission = 0.8
	tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.5, VOLT), ColorSequenceKeypoint.new(1, RED) })
	tr.Transparency = NumberSequence.new(0.15, 1) tr.WidthScale = NumberSequence.new(1, 0.3) tr.Parent = root
	local e = Instance.new("ParticleEmitter") e.Name = "FlashCrackle" e.Texture = TEX.spark e.Color = ColorSequence.new(WHITE, VOLT) e.LightEmission = 1
	e.Size = NumberSequence.new(0.5, 0) e.Lifetime = NumberRange.new(0.1, 0.25) e.Rate = 90 e.Speed = NumberRange.new(4, 10) e.SpreadAngle = Vector2.new(180, 180)
	e.Shape = Enum.ParticleEmitterShape.Box e.Parent = root
	local L = Instance.new("PointLight") L.Name = "FlashGlow" L.Color = VOLT L.Range = 16 L.Brightness = 4 L.Parent = root
	for _, x in ipairs({ a0, a1, tr, e, L }) do table.insert(made, x) end
	return made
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
	if CombatUtil and CombatUtil.isProtected(model) then return false end
	if knocker and KnockTag and CombatUtil and not CombatUtil.isSelfKnock(model, knocker) then pcall(function() KnockTag:tag(model, knocker) end) end
	local f = unitFlat(dir, Vector3.new(1, 0, 0))
	local s = CombatUtil and CombatUtil.knockbackScale(model) or 1
	local bv = Instance.new("BodyVelocity") bv.Velocity = (f * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.4)
	return true
end
local function fighters(char)
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p.Character ~= char and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then table.insert(out, p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then table.insert(out, b) end end end
	return out
end

-- ===== the dash =====
local function release(r)
	if r.released then return end
	r.released = true
	for _, k in ipairs({ "ap", "ao", "att" }) do if r[k] then pcall(function() r[k]:Destroy() end) r[k] = nil end end
	for _, x in ipairs(r.fx or {}) do pcall(function() x:Destroy() end) end
	r.fx = {}
	if r.anim then pcall(function() r.anim:Stop(0.1) end) r.anim = nil end
	if r.hum and r.hum.Parent then pcall(function() r.hum.AutoRotate = true end) end
	if r.root and r.root.Parent and r.char.Parent and r.player.Parent then pcall(function() r.root:SetNetworkOwner(r.player) end) end
	if r.char and r.char.Parent then r.char:SetAttribute("FlashDash", nil) end
end
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	release(r)
end
Flash.stop = stop
local function still(r)
	return active[r.player] == r and not r.released and alive(r.player, r.char) ~= nil and not frozen(r.char)
		and r.player:GetAttribute("InRound") == true and not r.player:GetAttribute("RoundFrozen") and KitManager:getKitName(r.player) == KIT
end
local function doDash(player, r, dir, p)
	local root, hum, char = r.root, r.hum, r.char
	local B = root.Position
	local face = CFrame.lookAt(Vector3.new(), dir)
	r.ao.CFrame = face
	for _, x in ipairs(bodyFX(char, root)) do table.insert(r.fx, x) end
	sparks(B, 20, 18)
	for _ = 1, 3 do bolt(B + Vector3.new(0, 1, 0), B + Vector3.new((math.random() - 0.5) * 8, -2.5, (math.random() - 0.5) * 8), WHITE, 0.14) end
	soundAt(root, SND.zap, 0.8, 1.4)
	pcall(function() fEvent:FireAllClients("cast", player, B) end)
	local t0 = now()
	while now() - t0 < CFG.CAST do if not still(r) then return end task.wait() end
	r.anim = playAnim(hum, ANIM.dash, 0.05)
	soundAt(root, SND.whoosh, 1.0, 1.6)
	pcall(function() fEvent:FireAllClients("dash", player, B, p.land) end)
	local T = math.max(CFG.T_MIN, p.dist / CFG.SPEED)
	local L = p.land
	local hop = p.gap and (2.5 + p.dist * 0.04) or 0.6
	local hit = {}
	local lastGhost, lastBolt = 0, B
	local tStart = now()
	while true do
		if not still(r) then return end
		local u = math.clamp((now() - tStart) / T, 0, 1)
		local pos = B:Lerp(L, u) + Vector3.new(0, 4 * hop * u * (1 - u), 0)
		r.ap.Position = pos
		r.ao.CFrame = face
		if now() - lastGhost > 0.04 then lastGhost = now() afterimage(char) end
		if (pos - lastBolt).Magnitude > 7 then bolt(lastBolt + Vector3.new(0, 0.6, 0), pos + Vector3.new(0, 0.6, 0), VOLT, 0.2) lastBolt = pos end
		for _, m in ipairs(fighters(char)) do
			if not hit[m] then
				local mr = m:FindFirstChild("HumanoidRootPart") local mh = m:FindFirstChildOfClass("Humanoid")
				if mr and mh and mh.Health > 0 and (mr.Position - pos).Magnitude <= CFG.HIT_R and not frozen(m) then
					hit[m] = true
					local side = flat(mr.Position - pos)
					local perp = Vector3.new(-dir.Z, 0, dir.X)
					if side:Dot(perp) < 0 then perp = -perp end
					if push(mr, perp + dir * 0.4, CFG.POWER, CFG.LIFT, char) then
						r.hits = (r.hits or 0) + 1
						sparks(mr.Position, 14, 14)
						bolt(pos + Vector3.new(0, 1, 0), mr.Position, WHITE, 0.16)
					end
				end
			end
		end
		if u >= 1 then break end
		task.wait()
	end
	-- arrive: hold until on the spot (<= 0.2 s), then put him there, still, and hand him back
	r.ap.Position = L
	local t1 = now()
	while now() - t1 < 0.2 and (root.Position - L).Magnitude > 1 do task.wait() if not still(r) then return end end
	pcall(function()
		if (root.Position - L).Magnitude > 1 then root.CFrame = CFrame.new(L) * face end
		root.AssemblyLinearVelocity = dir * 6
		root.AssemblyAngularVelocity = Vector3.new()
	end)
	release(r)
	active[player] = nil
	pcall(function() root.AssemblyLinearVelocity = dir * 6 end)
	local g = L - Vector3.new(0, CFG.FEET - 0.1, 0)
	ring(g, 2, 14, 0.35, VOLT)
	sparks(L, 24, 22)
	for _ = 1, 4 do bolt(L + Vector3.new(0, 1, 0), g + Vector3.new((math.random() - 0.5) * 10, 0, (math.random() - 0.5) * 10), WHITE, 0.14) end
	bolt(L + Vector3.new((math.random() - 0.5) * 4, 40, (math.random() - 0.5) * 4), L + Vector3.new(0, 1, 0), WHITE, 0.35) -- the thunderbolt from the sky
	soundAt(root, SND.crack, 1.2, 1.3)
	pcall(function() fEvent:FireAllClients("arrive", player, L) end)
	if CombatUtil and CombatUtil.setMod then pcall(function() CombatUtil.setMod(hum, "flash_afterburn", { add = CFG.AFTER_SPEED }, CFG.AFTER_T) end) end
	return true
end
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) or active[player] then return end
	if (readyAt[player] or 0) > now() then return end
	local a = aimOf[player]
	local dir = (a and now() - a.t <= CFG.AIM_FRESH) and a.v or unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
	local p = plan(char, root.Position, dir)
	if not p then fail(player, "No room to dash!") return end
	readyAt[player] = now() + CFG.COOLDOWN
	sendCooldown(player, CFG.COOLDOWN, "DASH")
	local r = { player = player, char = char, root = root, hum = hum, fx = {} }
	local att = Instance.new("Attachment") att.Name = "FlashAtt" att.Parent = root
	local ap = Instance.new("AlignPosition") ap.Name = "FlashAP" ap.Mode = Enum.PositionAlignmentMode.OneAttachment ap.Attachment0 = att ap.RigidityEnabled = true ap.Position = root.Position ap.Parent = root
	local ao = Instance.new("AlignOrientation") ao.Name = "FlashAO" ao.Mode = Enum.OrientationAlignmentMode.OneAttachment ao.Attachment0 = att ao.RigidityEnabled = true ao.CFrame = root.CFrame - root.Position ao.Parent = root
	r.att, r.ap, r.ao = att, ap, ao
	pcall(function() root:SetNetworkOwner(nil) end)
	hum.AutoRotate = false
	char:SetAttribute("FlashDash", true)
	active[player] = r
	local ok, err = pcall(doDash, player, r, dir, p)
	if not ok then warn("[FlashServer] dash: " .. tostring(err)) end
	if active[player] == r then stop(player, "end") end
	release(r)
	Flash.last = r
end
Flash.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		task.spawn(press, player)
	end)
end
fEvent.OnServerEvent:Connect(function(player, what, v)
	if what == "aim" and typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z then
		local f = flat(v)
		if f.Magnitude > 0.05 then aimOf[player] = { v = f.Unit, t = now() } end
	end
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
Players.PlayerRemoving:Connect(function(player) stop(player, "left") readyAt[player] = nil aimOf[player] = nil end)
print("[FlashServer] Ready")
