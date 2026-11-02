-- BerserkerRageServer (Tab, SOP Test, Oct 23 2026): BERSERKER's blessing "Rage".
-- Press the blessing (Q / BLESSING button): he plants his feet and ROARS (0.4 s): a crimson-ember shockwave knocks everyone
-- within 11 studs back. If an enemy (player or bot) is within 95 studs he then LEAPS at the nearest one (an arc like the Tank's
-- Belly Flop, server-driven, ~1 s) and SLAMS down beside them: everyone within 10 studs of the landing is knocked flying.
-- (v422 real-client playtest: spawn pillars sit ~88 studs apart, so a run-into-them rage alone never reached anybody.)
-- Then he RAGES for 4 s: much faster, higher jumps, his fists burn ember-orange, and anyone (player or bot) he charges into is
-- slammed away (kill credit = him). Cooldown 18 s from the press, shown as "RAGE" on the button while it runs.
-- Hooks: listens on ReplicatedStorage.UseKitAbility beside KitAbilityHandler (its kind "rage" has no entry in that handler's table,
-- so the handler returns without doing anything) - the same way HotPotatoServer / TemporalStasisServer hook in; cooldown messages go
-- back on that remote (KitAbilityUI / SOPActionHUD untouched). Speed/jump through CombatUtil.setMod (one speed system, nothing can
-- stick). Knockback through ItemHandler.push (shields, parry, Tank weight and every item rule apply), plain impulse if it's missing.
-- The look/sound of the cast: AbilityFX.Cast is fired like a normal "speed" blessing (red highlight + trail + SOPKitSoundFeel drum
-- and camera kick), plus the roar animation, the shockwave ring and the fist flames from here.
-- Numbers: ReplicatedStorage.KitAbilities.Berserker (cooldown, duration, power = speed add, jumpMult, radius, knock).
-- ROLLBACK: disable this script and restore KitAbilities from ServerStorage.SOPberserker_Removed.
-- v427 fix pass (the owner "Go" Oct 23 9:17 AM): (1) the leap lands ON the target's own pillar top, a few studs in from its edge
-- (ray to the pillar under the target, landing clamped inside that top) - v426 real client: he came down beside the pillar,
-- slid down its side and drowned; (2) never leaps at someone on a pillar that is shaking/crumbling (SOPCollapsing/SOPCollapsed);
-- (3) his own cast sound + camera kick play again (the first RAGE cooldown message is a normal cast message).
-- v426 copy: ServerStorage.SOPv427_Removed.BerserkerRageServer_v426.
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
	COOLDOWN = DEF.cooldown or 18, DURATION = DEF.duration or 4, SPEED = DEF.power or 30, JUMP = DEF.jumpMult or 1.45,
	CAST = 0.42, CAST_SLOW = 0.3,
	ROAR_R = DEF.radius or 11, ROAR_POWER = 52, ROAR_LIFT = 0.45,
	SLAM_R = 4.6, BOT_SLAM_R = 5.4, SLAM_POWER = DEF.knock or 72, SLAM_LIFT = 0.55, REHIT = 1.2,
	LEAP_RANGE = DEF.range or 95, LEAP_MIN = 7, LEAP_UP = 45, LEAP_STOP = 2, LAND_R = 10, LAND_INWARD = 3, LAND_INSET = 6, WATER_LINE = 3.5, -- WaterDeath: WATER_Y -1 + 2 margin; feet must stay above it
	LEAP_T0 = 0.5, LEAP_TPER = 1 / 170, -- flight time = 0.5 s + 1 s per 170 studs (88 studs ~ 1 s)
}
local ANIM = { roar = "rbxassetid://123073761689855" }
local SND = { whoosh = "rbxassetid://9126229490", boom = "rbxassetid://9117982785", punch = "rbxassetid://9117969687", pow = "rbxassetid://9117969892", fire = "rbxassetid://9114446852" }
local EMBER = Color3.fromRGB(255, 122, 26)
local CRIMSON = Color3.fromRGB(200, 30, 50)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local function now() return os.clock() end

local active = {} -- [Player] = { char, hum, root, t0, endT, hits = {[Model]=t}, fx = {}, phase = "roar"|"rage", token }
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

local function push(root, dir, power, lift, knocker)
	local ih = rawget(_G, "SOPItemHandler")
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, lift, knocker)
		if ok then return res end
	end
	local model = root.Parent
	if CombatUtil.isProtected(model) then return false end
	if knocker and KnockTag and not CombatUtil.isSelfKnock(model, knocker) then pcall(function() KnockTag:tag(model, knocker) end) end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(1, 0, 0)
	local s = CombatUtil.knockbackScale(model)
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = (flat * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.4)
	return true
end
Rage.push = push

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
local function slamFX(pos)
	local a = anchoredPart("SlamHit", Vector3.new(1, 1, 1), CFrame.new(pos), EMBER, Enum.Material.SmoothPlastic, 1)
	local sp = Instance.new("ParticleEmitter")
	sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(Color3.fromRGB(255, 230, 160), EMBER) sp.LightEmission = 1
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	sp.Lifetime = NumberRange.new(0.2, 0.4) sp.Speed = NumberRange.new(10, 20) sp.SpreadAngle = Vector2.new(180, 180) sp.Rate = 0 sp.Parent = a
	sp:Emit(22)
	local fl = anchoredPart("SlamFlash", Vector3.new(1.5, 1.5, 1.5), CFrame.new(pos), EMBER, Enum.Material.Neon, 0.2)
	fl.Shape = Enum.PartType.Ball
	TweenService:Create(fl, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(5.5, 5.5, 5.5), Transparency = 1 }):Play()
	Debris:AddItem(fl, 0.3)
	soundAt(a, SND.punch, 0.8, 0.85)
	soundAt(a, SND.pow, 0.45, 0.9)
	Debris:AddItem(a, 1)
end

local function playRoar(hum)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, track = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = ANIM.roar
		local t = animator:LoadAnimation(a)
		t.Priority = Enum.AnimationPriority.Action
		t:Play(0.08, 1, 1)
		return t
	end)
	return ok and track or nil
end

-- ===== the leap =====
local function leapRay(char)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "AbilityFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if char then table.insert(ex, char) end
	rp.FilterDescendantsInstances = ex
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function groundY(x, z, fromY, rp)
	local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(x, fromY + 20, z), Vector3.new(0, -80, 0), rp) end)
	if ok and hit and not (hit.Material == Enum.Material.Water or string.find(string.lower(hit.Instance and hit.Instance.Name or ""), "water", 1, true)) then
		return hit.Position.Y, hit.Instance
	end
	return nil
end
-- v427: the Arena pillar (a Model straight under Workspace.Arena) a ground hit belongs to, and its top (the highest part, the
-- same rule PillarCollapse uses: the capital_geom on every pillar)
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	if not arena or typeof(inst) ~= "Instance" then return nil end
	local m = inst
	while m and m.Parent ~= arena do m = m.Parent end
	if m and m:IsA("Model") then return m end
	return nil
end
local topOf = setmetatable({}, { __mode = "k" })
local function pillarTop(m)
	local t = topOf[m]
	if t and t.Parent then return t end
	local by = -math.huge
	t = nil
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.CanCollide and d.Position.Y > by then t, by = d, d.Position.Y end
	end
	topOf[m] = t
	return t
end
local function pillarFalling(m) return m ~= nil and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
Rage.pillarOf, Rage.pillarTop = pillarOf, pillarTop
-- the nearest enemy he can leap at: alive, 7..95 studs away flat, not far above/below, not shielded, and STANDING ON GROUND with
-- ground where he would land (v423 real client: a bot already knocked into the water was the nearest "enemy" and the leap
-- carried him off his own pillar after it)
local landingFor
local function leapTarget(char, root)
	local cands = {}
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local d = e.root.Position - root.Position
		local flat = Vector3.new(d.X, 0, d.Z).Magnitude
		if flat >= CFG.LEAP_MIN and flat < CFG.LEAP_RANGE and math.abs(d.Y) <= CFG.LEAP_UP and not CombatUtil.isProtected(e.model) then
			table.insert(cands, { e = e, d = flat })
		end
	end
	table.sort(cands, function(a, b) return a.d < b.d end)
	local rp = nil
	for _, c in ipairs(cands) do
		rp = rp or leapRay(char)
		local tp = c.e.root.Position
		local plr = Players:GetPlayerFromCharacter(c.e.model)
		local drowning = (plr and plr:GetAttribute("Drowning")) or c.e.model:GetAttribute("Drowning")
		-- v426 (real client bz425a): a bot already down in the water still counted as standing on ground (the sea floor
		-- under the water line); WaterDeath kills below y = 1, so anyone that low is not a target
		if tp.Y >= CFG.WATER_LINE and not drowning then
			local gy, gInst = groundY(tp.X, tp.Z, tp.Y, rp)
			-- v427 (sweep bug 3): not at someone whose pillar is already shaking / crumbling (he'd land on it as it goes down)
			if gy and tp.Y - gy < 7 and gy >= CFG.WATER_LINE - 3 and not pillarFalling(pillarOf(gInst)) then
				local land, onGround = landingFor(char, root, c.e)
				if onGround and land.Y >= CFG.WATER_LINE then return c.e, c.d end
			end
		end
	end
	return nil
end
Rage.leapTarget = leapTarget
-- landing spot: just short of the target, on the ground there (nil ground = over water: he lands there and falls)
function landingFor(char, root, e)
	local here, there = root.Position, e.root.Position
	local d = Vector3.new(there.X - here.X, 0, there.Z - here.Z)
	local dir = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, 0, -1)
	local dist = math.max(0, d.Magnitude - CFG.LEAP_STOP)
	local x, z = here.X + dir.X * dist, here.Z + dir.Z * dist
	local rp = leapRay(char)
	local gHere = groundY(here.X, here.Z, here.Y, rp)
	local feetOff = (gHere and here.Y - gHere > 1.5 and here.Y - gHere < 6) and (here.Y - gHere) or 3
	-- v427 (sweep bug 1): when the target stands on an Arena pillar, land ON that pillar's top: the point just short of them,
	-- pulled LAND_INWARD studs toward the top's centre and clamped inside it (LAND_INSET studs in from its narrower half-width),
	-- and only if a ray there really hits the same pillar. v426 landed wherever the stop point found ground - beside the lip.
	do
		local gt, gInst = groundY(there.X, there.Z, there.Y, rp)
		local pm = gt and pillarOf(gInst)
		local top = pm and pillarTop(pm)
		if top then
			local c = top.Position
			local ax, az = there.X - dir.X * CFG.LEAP_STOP, there.Z - dir.Z * CFG.LEAP_STOP
			local ix, iz = c.X - ax, c.Z - az
			local il = math.sqrt(ix * ix + iz * iz)
			if il > 0.05 then local k = math.min(il, CFG.LAND_INWARD) / il ax += ix * k az += iz * k end
			local maxR = math.max(0, math.min(top.Size.X, top.Size.Z) * 0.5 - CFG.LAND_INSET)
			local ox, oz = ax - c.X, az - c.Z
			local ol = math.sqrt(ox * ox + oz * oz)
			if ol > maxR and ol > 0.001 then ox, oz = ox / ol * maxR, oz / ol * maxR end
			local lx, lz = c.X + ox, c.Z + oz
			local ly, lInst = groundY(lx, lz, math.max(there.Y, here.Y), rp)
			if ly and pillarOf(lInst) == pm and math.abs(ly - gt) < 1.5 then -- (the same top level, not a lower ledge of it)
				local ld = Vector3.new(lx - here.X, 0, lz - here.Z)
				return Vector3.new(lx, ly + feetOff, lz), true, ld.Magnitude, (ld.Magnitude > 0.05 and ld.Unit or dir)
			end
			return Vector3.new(there.X, gt + feetOff, there.Z), true, d.Magnitude, dir -- (the target's own spot on it)
		end
	end
	local gy = groundY(x, z, math.max(there.Y, here.Y), rp)
	if gy then return Vector3.new(x, gy + feetOff, z), true, dist, dir end
	-- the stop point is off the edge (target standing at its lip): land on the target's own spot instead
	local gt = groundY(there.X, there.Z, there.Y, rp)
	if gt then return Vector3.new(there.X, gt + feetOff, there.Z), true, d.Magnitude, dir end
	return Vector3.new(x, there.Y, z), false, dist, dir
end
Rage.landingFor = landingFor
local function arc(p0, p1, h, u) return p0:Lerp(p1, u) + Vector3.new(0, 4 * h * u * (1 - u), 0) end
local function landSlam(player, r)
	local root = r.root
	if not root or not root.Parent then return 0 end
	shockwave(r.char, root, CFG.LAND_R)
	local n = 0
	for _, e in ipairs(CombatUtil.inRadius(root.Position, r.char, CFG.LAND_R)) do
		local dir = e.root.Position - root.Position
		if Vector3.new(dir.X, 0, dir.Z).Magnitude < 0.2 then dir = r.leapDir or Vector3.new(1, 0, 0) end
		if push(e.root, dir, CFG.SLAM_POWER, CFG.SLAM_LIFT, player) then n += 1 slamFX((root.Position + e.root.Position) / 2) end
		r.hits[e.model] = now()
	end
	return n
end
Rage.landSlam = landSlam
-- flies him along the arc (server owns his body for the flight, like the Tank's Belly Flop), returns when he has landed
local function doLeap(player, r, e)
	local char, hum, root = r.char, r.hum, r.root
	local land, onGround, dist, dir = landingFor(char, root, e)
	r.leapDir = dir
	local p0 = root.Position
	local T = CFG.LEAP_T0 + dist * CFG.LEAP_TPER
	local h = math.clamp(dist * 0.28, 8, 30) + math.abs(land.Y - p0.Y) * 0.5 -- v426: a lower target too (the arc cleared his own pillar's lip)
	local owned, att, ap, ao, savedRotate = false, nil, nil, nil, nil
	local function release()
		if ap then ap:Destroy() ap = nil end
		if ao then ao:Destroy() ao = nil end
		if att then att:Destroy() att = nil end
		if savedRotate ~= nil and hum.Parent then hum.AutoRotate = savedRotate savedRotate = nil end
		if char.Parent then char:SetAttribute("BerserkerLeap", nil) end
	end
	r.release = release
	local ok, err = pcall(function()
		owned = pcall(function() root:SetNetworkOwner(nil) end)
		att = Instance.new("Attachment") att.Name = "SOPBerserkerLeapAtt" att.Parent = root
		ap = Instance.new("AlignPosition") ap.Name = "SOPBerserkerLeap" ap.Mode = Enum.PositionAlignmentMode.OneAttachment
		ap.Attachment0 = att ap.RigidityEnabled = true ap.Position = p0 ap.Parent = root
		ao = Instance.new("AlignOrientation") ao.Name = "SOPBerserkerLeapTurn" ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
		ao.Attachment0 = att ao.RigidityEnabled = true ao.CFrame = CFrame.lookAt(Vector3.new(), dir) ao.Parent = root
		savedRotate = hum.AutoRotate hum.AutoRotate = false
		char:SetAttribute("BerserkerLeap", true)
		soundAt(root, SND.whoosh, 0.6, 0.9)
		local t0 = now()
		while true do
			local u = (now() - t0) / T
			if u >= 1 then break end
			if active[player] ~= r or not fighter(char) or frozen(char) then return end
			ap.Position = arc(p0, land, h, u)
			RunService.Heartbeat:Wait()
		end
		ap.Position = land
		-- v425 (real client bz424a): released the same frame he lagged a few studs short of the lip and dropped. Hold the
		-- end point until he is there (<= 0.25 s), then put him exactly on it while the server still owns him.
		local t1 = now()
		while now() - t1 < 0.25 and (root.Position - land).Magnitude > 1 do
			if active[player] ~= r or not fighter(char) then return end
			RunService.Heartbeat:Wait()
		end
		if (root.Position - land).Magnitude > 1 then
			pcall(function() root.CFrame = CFrame.lookAt(land, land + dir) end)
		end
		pcall(function() root.AssemblyLinearVelocity = Vector3.new() end)
	end)
	if not ok then warn("[BerserkerRage] leap: " .. tostring(err)) end
	pcall(release)
	r.release = nil
	if owned and player.Parent and root.Parent and char.Parent then pcall(function() root:SetNetworkOwner(player) end) end
	if active[player] ~= r or not fighter(char) then return false end
	if frozen(char) then return false end
	if onGround then
		pcall(function() root.AssemblyLinearVelocity = Vector3.new() end)
	else
		pcall(function() root.AssemblyLinearVelocity = Vector3.new(0, -25, 0) end)
	end
	landSlam(player, r)
	return true
end
Rage.doLeap = doLeap

-- ===== rage =====
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	if r.release then pcall(r.release) end
	if r.hum and r.hum.Parent then pcall(CombatUtil.clearMod, r.hum, "berserker_rage") pcall(CombatUtil.clearMod, r.hum, "berserker_roar") end
	for _, at in ipairs(r.fx or {}) do pcall(function() at:Destroy() end) end
	if r.track then pcall(function() r.track:Stop(0.15) end) end
	if r.char and r.char.Parent then pcall(function() r.char:SetAttribute("BerserkerRage", nil) end) end
	if player.Parent and why ~= "left" then
		local left = (readyAt[player] or 0) - now()
		sendCooldown(player, math.max(0.05, left), true)
	end
end
Rage.stop = stop

local function roarHit(player, r)
	local root = r.root
	if not root or not root.Parent then return 0 end
	local n = 0
	for _, e in ipairs(CombatUtil.inRadius(root.Position, r.char, CFG.ROAR_R)) do
		local dir = e.root.Position - root.Position
		if push(e.root, dir, CFG.ROAR_POWER, CFG.ROAR_LIFT, player) then n += 1 end
		r.hits[e.model] = now()
	end
	return n
end
Rage.roarHit = roarHit

local function start(player, char, hum, root)
	local t = now()
	readyAt[player] = t + CFG.COOLDOWN
	local r = { char = char, hum = hum, root = root, t0 = t, endT = t + CFG.CAST + CFG.DURATION, hits = {}, fx = {}, phase = "roar", token = {} }
	active[player] = r
	char:SetAttribute("BerserkerRage", t + CFG.CAST + CFG.DURATION)
	sendCooldown(player, CFG.CAST + CFG.DURATION, nil, "RAGE") -- v427: a normal cast message (nil, not true), so SOPKitSoundFeel plays his own cast set + camera kick
	-- the normal blessing cast look + sound (red highlight + trail on him, SOPKitSoundFeel drum/pow + camera kick)
	local fx = SSS:FindFirstChild("AbilityFX")
	local castEv = fx and not fx.Disabled and fx:FindFirstChild("Cast")
	if castEv then pcall(function() castEv:Fire(player, KIT, { kind = "speed", duration = CFG.CAST + CFG.DURATION, cooldown = CFG.COOLDOWN }, root.Position) end) end
	-- plant the feet for the roar
	CombatUtil.setMod(hum, "berserker_roar", { mult = CFG.CAST_SLOW, noJump = true }, CFG.CAST)
	r.track = playRoar(hum)
	local token = r.token
	task.delay(CFG.CAST, function()
		if active[player] ~= r or r.token ~= token then return end
		if not fighter(char) then stop(player, "gone") return end
		shockwave(char, root)
		roarHit(player, r)
		local e = leapTarget(char, root)
		if e then
			r.phase = "leap"
			-- the button keeps showing RAGE for the flight too
			local _, _, dist = landingFor(char, root, e)
			local T = CFG.LEAP_T0 + (dist or 0) * CFG.LEAP_TPER
			r.endT = now() + T + CFG.DURATION
			sendCooldown(player, T + CFG.DURATION, true, "RAGE")
			pcall(function() char:SetAttribute("BerserkerRage", r.endT) end)
			local landed = doLeap(player, r, e)
			if active[player] ~= r or r.token ~= token then return end
			if not landed and not fighter(char) then stop(player, "gone") return end
		end
		r.phase = "rage"
		CombatUtil.setMod(hum, "berserker_rage", { add = CFG.SPEED, jumpMult = CFG.JUMP }, CFG.DURATION)
		r.fx = fistFlames(char)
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
	if active[player] then return end -- already raging (the button shows RAGE)
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left, true) return end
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

-- ===== the charge: anyone he runs into while raging gets slammed =====
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(active) == nil then return end
	acc += dt
	if acc < 0.05 then return end
	acc = 0
	local t = now()
	for player, r in pairs(active) do
		local ok, err = pcall(function()
			if not player.Parent or not fighter(r.char) then stop(player, "gone") return end
			if r.phase ~= "rage" or frozen(r.char) then return end
			local root = r.root
			for _, e in ipairs(CombatUtil.inRadius(root.Position, r.char, math.max(CFG.SLAM_R, CFG.BOT_SLAM_R))) do
				local isBot = not e.player
				if (e.root.Position - root.Position).Magnitude <= (isBot and CFG.BOT_SLAM_R or CFG.SLAM_R) and t - (r.hits[e.model] or -99) >= CFG.REHIT then
					r.hits[e.model] = t
					local dir = e.root.Position - root.Position
					local mv = root.AssemblyLinearVelocity
					mv = Vector3.new(mv.X, 0, mv.Z)
					if mv.Magnitude > 6 then dir = dir.Unit * 0.5 + mv.Unit * 0.5 end -- a charge carries them the way he was running
					if push(e.root, dir, CFG.SLAM_POWER, CFG.SLAM_LIFT, player) then
						slamFX((root.Position + e.root.Position) / 2)
					end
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
print("[BerserkerRageServer] Ready")
