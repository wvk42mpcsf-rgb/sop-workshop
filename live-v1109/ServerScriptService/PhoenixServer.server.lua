-- PhoenixServer (assistant, SOP Test, Oct 23 2026, nextpass task ee7ad545): PHOENIX's blessing.
-- the owner 11:06 AM: "give abilities to blessings who don't got any yet and visuals to them too". Phoenix only had a passive revive.
-- (1) PHOENIX DIVE (Q / Y / the BLESSING button, 16 s): he bursts into flame (fire wings flare out), takes off, flies in an arc to the
--     pillar the camera is looking at (within 60 degrees, up to 140 studs: the next pillar is ~88 away), then dives on it head first as
--     a fireball: a fire blast where he lands knocks everyone within 14 studs away (players and bots, kill credit = him).
--     Nothing in front: he leaps up on the spot and slams back down on his own pillar (the same blast). In the air with nothing under
--     him: the nearest pillar any way round. The path is checked against every pillar so he never clips a capital.
-- (2) REBIRTH -> v529: the PHOENIX EGG rebirth (see the rebirth section below). Before v529: when he'd die (falls / drowns), PassiveKits now calls Phoenix.rebirth here: he's
--     put back on a pillar top that isn't collapsing (the last one he stood on if it's still up, else the nearest), explodes out of a
--     pillar of fire (same knock, 12 studs), and gets 1.5 s of shield so he isn't knocked straight back off.
-- Server-driven flight like Swimmer's Water Dash / Berserker's leap: the server owns his body in flight (AlignPosition + AlignOrientation,
-- rigid); death, round end, a morph, Chronos's freeze, leaving or a respawn mid-flight let go at once and clean everything up.
-- Hooks: UseKitAbility beside KitAbilityHandler (its kind "phoenixdive" has no entry there, so the handler does nothing);
-- KitAbilityUI / SOPActionHUD untouched. Look: anims + fire from here; the owner's FOV kick / shake from PhoenixClient.
-- Numbers: ReplicatedStorage.KitAbilities.Phoenix (cooldown) + CFG below.
-- ROLLBACK: disable this script + PhoenixClient, restore KitAbilities / PassiveKits from ServerStorage.SOPphoenix_Removed.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local SS = game:GetService("ServerStorage")

local KIT = "Phoenix"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = { DEBUG_LABEL = false, -- v535 diagnosis label; off since v537 (real client px536a verified the rise/glide/landing)
	
	COOLDOWN = DEF.cooldown or 16,
	CAST = 0.36, AIM_CONE = 60, RANGE = 195, BACK_RANGE = 200, -- v539: the middle pillar <-> the ring is 170 centre to centre (was out of reach both ways)
	 LAND_INSET = 7, FEET = 3.0, APEX = 22, MARGIN = 3.5,
	T0 = 0.6, TPER = 1 / 115, DIVE_AT = 0.66, -- flight time 0.6 s + 1 s per 115 studs of path; the last third is the dive
	SELF_UP = 16, SELF_T = 0.75, -- nothing ahead: leap up on the spot and slam back down
	LAND_R = 14, BOT_R = 15, POWER = 54, LIFT = 0.55, -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): dive blast 64 -> 54 (it out-shoved the mythicals on top of a free revive)
	REBIRTH_R = 12, REBIRTH_POWER = 58, REBIRTH_SHIELD = 1.5,
	WATER_Y = -1, WATER_MARGIN = 2, AIM_FRESH = 1.5,
}
local ANIM = { cast = "rbxassetid://83450829714967", -- assistant Oct 31 2026 anim fix: same wing-flare cast with the arms swept up/back (was 100177861981139, read as a T-pose for ~0.4 s) -- v514 (Oct 27): cast = the new Phoenix avatar's wing-flare signature (2.3x in the 0.36 s cast, 1x on rebirth); was 114912838667627
	 fly = "rbxassetid://75264606336292" --[[ assistant Oct 31: same flight loop, arms raised into a wing V (was 71816951305954, an upright T-pose) ]], dive = "rbxassetid://82929838398281", land = "rbxassetid://133513907290421" }
local BIRD = { rebirth = "rbxassetid://103956327620274", glide = "rbxassetid://100785907818306", flap = "rbxassetid://84892341522496" } -- v534: the oct28 TRUE PHOENIX form's own clips (REBIRTH burst, GLIDE, FLAP)
local SND = { whoosh = "rbxassetid://9126229490", fire = "rbxassetid://9114446852", boom = "rbxassetid://9117982785", rare = "rbxassetid://134464238316794", flap = "rbxassetid://9126229255" }
local TEX = { fire = "rbxasset://textures/particles/fire_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds" }
local FLAME = Color3.fromRGB(255, 140, 40)
local GOLD = Color3.fromRGB(255, 214, 90)
local EMBER = Color3.fromRGB(255, 70, 30)
local ASH = Color3.fromRGB(70, 60, 55)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local phEvent = RS:FindFirstChild("PhoenixEvent")
if not phEvent then phEvent = Instance.new("RemoteEvent") phEvent.Name = "PhoenixEvent" phEvent.Parent = RS end
local function now() return os.clock() end

local active = {} -- [Player] = run
local readyAt, aimOf = {}, {}
local Phoenix = { active = active, readyAt = readyAt, aimOf = aimOf, CFG = CFG }
_G.SOPPhoenix = Phoenix -- harness / live-smoke handle + PassiveKits' rebirth hook

local function sendCooldown(player, seconds, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, true, label) end) end
end
local function fail(player, msg)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end
end
local function fxAll(what, a, b, c) pcall(function() phEvent:FireAllClients(what, a, b, c) end) end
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

-- ===== the water line (WaterDeath -1; RoundSystem's risen line = its KillPlane - 1) =====
local kp, kpLook = nil, 0
local function waterLine()
	if (kp == nil or kp.Parent == nil) and now() >= kpLook then
		kpLook = now() + 2
		local arena = Workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	local y = CFG.WATER_Y
	if kp and kp.Parent and kp.Position.Y > 0 then y = math.max(y, kp.Position.Y - 1) end
	return y
end

-- ===== pillars =====
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom")
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end
	end
	return t
end
local function pillarFalling(m) return m ~= nil and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillars()
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and m.Name ~= "WaterController" then
			local top = pillarTop(m)
			if top and top.Size.X > 20 and top.Size.Z > 20 then table.insert(out, { model = m, top = top }) end
		end
	end
	return out
end
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena and inst:IsA("Model")) and inst or nil
end
Phoenix.pillars, Phoenix.pillarFalling = pillars, pillarFalling
local fxFolder = Workspace:FindFirstChild("PhoenixFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "PhoenixFX" fxFolder.Parent = Workspace end
local function rayParams(char)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "AbilityFX", "SwimmerDashFX", "BerserkerRageFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if char then table.insert(ex, char) end
	rp.FilterDescendantsInstances = ex
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function obstacles()
	local boxes = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return boxes end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and d.CanCollide and d.Size.Magnitude > 4 then
					local c, s = d.Position, d.Size * 0.5
					table.insert(boxes, { min = c - s, max = c + s, model = m, part = d })
				end
			end
		end
	end
	return boxes
end
local function hits(b, p)
	return p.X > b.min.X - 1.4 and p.X < b.max.X + 1.4 and p.Z > b.min.Z - 1.4 and p.Z < b.max.Z + 1.4 and p.Y > b.min.Y - 2.2 and p.Y < b.max.Y + 2.7
end
-- ===== paths (centripetal Catmull-Rom, arc-length sampled) =====
local function crPoint(p0, p1, p2, p3, t)
	local function tj(ti, a, b) return ti + math.max((b - a).Magnitude, 1e-3) ^ 0.5 end
	local t0 = 0
	local t1 = tj(t0, p0, p1) local t2 = tj(t1, p1, p2) local t3 = tj(t2, p2, p3)
	local u = t1 + (t2 - t1) * t
	local a1 = p0 * ((t1 - u) / (t1 - t0)) + p1 * ((u - t0) / (t1 - t0))
	local a2 = p1 * ((t2 - u) / (t2 - t1)) + p2 * ((u - t1) / (t2 - t1))
	local a3 = p2 * ((t3 - u) / (t3 - t2)) + p3 * ((u - t2) / (t3 - t2))
	local b1 = a1 * ((t2 - u) / (t2 - t0)) + a2 * ((u - t0) / (t2 - t0))
	local b2 = a2 * ((t3 - u) / (t3 - t1)) + a3 * ((u - t1) / (t3 - t1))
	return b1 * ((t2 - u) / (t2 - t1)) + b2 * ((u - t1) / (t2 - t1))
end
local function buildPath(wp, perSeg)
	perSeg = perSeg or 16
	local ext = { wp[1] * 2 - wp[2] }
	for _, p in ipairs(wp) do table.insert(ext, p) end
	table.insert(ext, wp[#wp] * 2 - wp[#wp - 1])
	local pts = { wp[1] }
	for i = 2, #ext - 2 do
		for k = 1, perSeg do table.insert(pts, crPoint(ext[i - 1], ext[i], ext[i + 1], ext[i + 2], k / perSeg)) end
	end
	local len = { 0 }
	for i = 2, #pts do len[i] = len[i - 1] + (pts[i] - pts[i - 1]).Magnitude end
	return { pts = pts, len = len, total = len[#len] }
end
local function pathAt(path, s)
	local pts, len = path.pts, path.len
	if s <= 0 then return pts[1] end
	if s >= path.total then return pts[#pts] end
	local lo, hi = 1, #len
	while hi - lo > 1 do local mid = (lo + hi) // 2 if len[mid] <= s then lo = mid else hi = mid end end
	local a = (s - len[lo]) / math.max(len[hi] - len[lo], 1e-6)
	return pts[lo]:Lerp(pts[hi], a)
end
Phoenix.buildPath, Phoenix.pathAt = buildPath, pathAt
local function pathClear(path, boxes, land, targetModel, ownModel)
	for i, p in ipairs(path.pts) do
		if i > 1 then
			for _, b in ipairs(boxes) do
				if hits(b, p) then
					local onTarget = land and b.model == targetModel and p.Y >= land.Y - 0.4 and path.len[i] > path.total * 0.5
					local leaving = ownModel and b.model == ownModel and path.len[i] < path.total * 0.35 and p.Y >= b.max.Y - 0.5
					if not onTarget and not leaving then return false, b, p end
				end
			end
		end
	end
	return true
end
Phoenix.pathClear = pathClear
-- the landing spot on a pillar top: in from the edge nearest him, LAND_INSET studs inside the top's narrower half-width
local function landingOn(top, from, rp)
	local c = top.Position
	local u = unitFlat(from - c, Vector3.new(1, 0, 0))
	local half = math.min(top.Size.X, top.Size.Z) * 0.5
	local r = math.max(0, half - CFG.LAND_INSET)
	local m = top:FindFirstAncestorOfClass("Model")
	for _, rr in ipairs({ r, r * 0.5, 0 }) do
		local x, z = c.X + u.X * rr, c.Z + u.Z * rr
		local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(x, c.Y + top.Size.Y * 0.5 + 30, z), Vector3.new(0, -60, 0), rp) end)
		if ok and hit and hit.Instance and m and hit.Instance:IsDescendantOf(m) then
			return Vector3.new(x, hit.Position.Y + CFG.FEET, z), hit.Position.Y
		end
	end
	return nil
end
Phoenix.landingOn = landingOn
-- an enemy standing on that top: land right beside them (4 studs short, clamped LAND_INSET inside the edge) so the blast reaches
local function enemyOn(top, char)
	local c, h = top.Position, top.Size * 0.5
	local best, bd
	local function consider(m)
		if m == char then return end
		local r = m:FindFirstChild("HumanoidRootPart")
		local hm = m:FindFirstChildOfClass("Humanoid")
		if not r or not hm or hm.Health <= 0 then return end
		local q = r.Position
		if math.abs(q.X - c.X) <= h.X and math.abs(q.Z - c.Z) <= h.Z and q.Y > c.Y + h.Y - 1 and q.Y < c.Y + h.Y + 12 then
			local d = (flat(q - c)).Magnitude
			if not bd or d < bd then best, bd = q, d end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then consider(p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then consider(b) end end end
	return best
end
local function landingNear(top, q, from, rp)
	local c, h = top.Position, top.Size * 0.5
	local u = unitFlat(q - from, Vector3.new(1, 0, 0))
	local x = math.clamp(q.X - u.X * 4, c.X - h.X + CFG.LAND_INSET, c.X + h.X - CFG.LAND_INSET)
	local z = math.clamp(q.Z - u.Z * 4, c.Z - h.Z + CFG.LAND_INSET, c.Z + h.Z - CFG.LAND_INSET)
	local m = top:FindFirstAncestorOfClass("Model")
	local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(x, c.Y + h.Y + 30, z), Vector3.new(0, -60, 0), rp) end)
	if ok and hit and hit.Instance and m and hit.Instance:IsDescendantOf(m) then return Vector3.new(x, hit.Position.Y + CFG.FEET, z), hit.Position.Y end
	return nil
end
Phoenix.landingNear = landingNear
local function groundUnder(char, pos, rp, depth)
	local ok, hit = pcall(function() return Workspace:Raycast(pos, Vector3.new(0, -(depth or 12), 0), rp or rayParams(char)) end)
	if ok and hit then return hit end
	return nil
end
local function flightPath(B, land, topY, apexUp)
	local apexY = math.max(B.Y, topY) + apexUp
	local d = flat(land - B)
	local mid = B + d * 0.45
	local pre = land - unitFlat(d, Vector3.new(0, 0, -1)) * math.min(10, d.Magnitude * 0.18)
	local wp = { B, B + d * 0.08 + Vector3.new(0, math.max(8, (apexY - B.Y) * 0.45), 0), Vector3.new(mid.X, apexY, mid.Z),
		Vector3.new(pre.X, topY + 16, pre.Z), land }
	return buildPath(wp, 18)
end
-- the plan: which pillar, the landing spot and a clear path
local function plan(char, B, aim, ownModel)
	local rp = rayParams(char)
	local boxes = obstacles()
	local wl = waterLine()
	local cands = {}
	for _, pr in ipairs(pillars()) do
		local m, top = pr.model, pr.top
		if m ~= ownModel and not pillarFalling(m) and top.CanCollide then
			local topY = top.Position.Y + top.Size.Y * 0.5
			local d = flat(top.Position - B)
			local dist = d.Magnitude
			if topY > wl + 4 and dist <= CFG.RANGE and dist > 6 then
				local ang = math.deg(math.acos(math.clamp(d.Unit:Dot(aim), -1, 1)))
				if ang <= CFG.AIM_CONE then table.insert(cands, { m = m, top = top, score = ang + dist * 0.12, dist = dist }) end
			end
		end
	end
	table.sort(cands, function(a, b) return a.score < b.score end)
	if #cands == 0 and not ownModel then -- in the air over nothing: the nearest pillar any way round
		for _, pr in ipairs(pillars()) do
			local m, top = pr.model, pr.top
			local topY = top.Position.Y + top.Size.Y * 0.5
			local dist = flat(top.Position - B).Magnitude
			if not pillarFalling(m) and top.CanCollide and topY > wl + 4 and dist <= CFG.BACK_RANGE then
				table.insert(cands, { m = m, top = top, score = dist, dist = dist, back = true })
			end
		end
		table.sort(cands, function(a, b) return a.score < b.score end)
	end
	for _, c in ipairs(cands) do
		local land, gy
		local foe = enemyOn(c.top, char)
		if foe then land, gy = landingNear(c.top, foe, B, rp) end
		if not land then land, gy = landingOn(c.top, B, rp) end
		if land then
			for _, up in ipairs({ CFG.APEX, CFG.APEX + 10, CFG.APEX + 22 }) do
				local path = flightPath(B, land, math.max(gy, c.top.Position.Y + c.top.Size.Y * 0.5), up)
				if pathClear(path, boxes, land, c.m, ownModel) then
					return { target = c.m, land = land, path = path, dist = c.dist }
				end
			end
		end
	end
	-- nothing reachable ahead but ground under him: leap up on the spot and slam back down
	local g = groundUnder(char, B, rp, 10)
	if g then
		local land = Vector3.new(B.X, g.Position.Y + CFG.FEET, B.Z)
		local path = buildPath({ B, B + Vector3.new(0, CFG.SELF_UP * 0.7, 0), B + Vector3.new(0, CFG.SELF_UP, 0), land + Vector3.new(0, CFG.SELF_UP * 0.4, 0), land }, 10)
		return { target = pillarOf(g.Instance), land = land, path = path, self = true, dist = 0 }
	end
	return nil
end
Phoenix.plan = plan

-- ===== look =====
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMaxDistance = 110 s.RollOffMinDistance = 10 s.Parent = parent s:Play()
	Debris:AddItem(s, 5)
	return s
end
local function anchored(name, size, cf, color, material, transp, shape)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = material or Enum.Material.Neon p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end
local function seq(a, b) return NumberSequence.new(a, b) end
local function fireSeq() return ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.4, FLAME), ColorSequenceKeypoint.new(1, EMBER) }) end
local function ring(pos, d0, d1, t, color, transp)
	local p = anchored("PhoenixRing", Vector3.new(0.35, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Neon, transp or 0.15, Enum.PartType.Cylinder)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.12, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
local function burst(pos, n, speed, life, size, tex, color, spread)
	local a = anchored("PhoenixBurst", Vector3.new(1, 1, 1), CFrame.new(pos), FLAME, Enum.Material.Neon, 1)
	local e = emitter(a, { Texture = tex or TEX.fire, Color = color or fireSeq(), LightEmission = 0.9, Size = seq(size or 3, 0), Transparency = seq(0.05, 1),
		Lifetime = NumberRange.new(life * 0.6, life), Speed = NumberRange.new(speed * 0.5, speed), SpreadAngle = Vector2.new(spread or 180, spread or 180),
		Rate = 0, Drag = 2.5, Acceleration = Vector3.new(0, 8, 0), RotSpeed = NumberRange.new(-120, 120), Rotation = NumberRange.new(0, 360) })
	e:Emit(n)
	Debris:AddItem(a, life + 0.2)
end
local function flash(pos, d0, d1, t, color)
	local p = anchored("PhoenixFlash", Vector3.new(d0, d0, d0), CFrame.new(pos), color or GOLD, Enum.Material.Neon, 0.25, Enum.PartType.Ball)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d1, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
-- the fire blast where he lands: two rings of fire racing out, a fire column, embers, a flash, a scorch mark that fades, a boom
local function blastFX(pos, radius)
	local g = pos - Vector3.new(0, CFG.FEET - 0.15, 0)
	ring(g, 3, radius * 2.2, 0.45, GOLD, 0.05)
	ring(g + Vector3.new(0, 0.1, 0), 2, radius * 1.7, 0.6, EMBER, 0.15)
	flash(g + Vector3.new(0, 1.5, 0), 4, radius * 1.1, 0.35, GOLD)
	burst(g + Vector3.new(0, 1, 0), 46, 46, 0.8, 4.5, TEX.fire, nil, 80)
	burst(g + Vector3.new(0, 1, 0), 30, 70, 0.9, 0.9, TEX.spark, ColorSequence.new(GOLD, EMBER), 70)
	burst(g + Vector3.new(0, 1.5, 0), 14, 12, 1.6, 6, TEX.smoke, ColorSequence.new(ASH), 180)
	local col = anchored("PhoenixColumn", Vector3.new(4, 2, 4), CFrame.new(g + Vector3.new(0, 1, 0)), FLAME, Enum.Material.Neon, 0.3, Enum.PartType.Cylinder)
	col.CFrame = CFrame.new(g + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	col.Size = Vector3.new(2, 5, 5)
	TweenService:Create(col, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(26, 1, 1), CFrame = CFrame.new(g + Vector3.new(0, 13, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 1 }):Play()
	Debris:AddItem(col, 0.5)
	local scorch = anchored("PhoenixScorch", Vector3.new(0.05, radius * 1.3, radius * 1.3), CFrame.new(g + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 25, 20), Enum.Material.SmoothPlastic, 0.35, Enum.PartType.Cylinder)
	TweenService:Create(scorch, TweenInfo.new(2.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(scorch, 2.6)
	local lp = anchored("PhoenixLight", Vector3.new(1, 1, 1), CFrame.new(g + Vector3.new(0, 3, 0)), FLAME, Enum.Material.Neon, 1)
	local L = Instance.new("PointLight") L.Color = FLAME L.Range = 26 L.Brightness = 6 L.Parent = lp
	TweenService:Create(L, TweenInfo.new(0.7), { Brightness = 0 }):Play()
	Debris:AddItem(lp, 0.8)
	soundAt(lp, SND.boom, 1.6, 0.85)
	soundAt(lp, SND.fire, 1.1, 0.9)
	fxAll("blast", g, radius)
end
Phoenix.blastFX = blastFX
-- the body: two flame wings on his back, a fire aura, a trail and a light; returns the parts to clean up
local function bodyFX(char, root)
	local made = {}
	local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or root
	for _, side in ipairs({ -1, 1 }) do
		local wing = Instance.new("Part")
		wing.Name = "PhoenixWing" wing.Size = Vector3.new(0.2, 2.6, 5.2) wing.Transparency = 1 wing.CanCollide = false wing.CanTouch = false
		wing.CanQuery = false wing.Massless = true wing.CastShadow = false
		wing.CFrame = torso.CFrame * CFrame.new(side * 2.4, 0.9, 0.9) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(side * -24), 0, math.rad(-18))
		local wc = Instance.new("WeldConstraint") wc.Part0 = torso wc.Part1 = wing wc.Parent = wing
		wing.Parent = char
		emitter(wing, { Texture = TEX.fire, Color = fireSeq(), LightEmission = 1, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(0.5, 2.2), NumberSequenceKeypoint.new(1, 0) }),
			Transparency = seq(0.1, 1), Lifetime = NumberRange.new(0.25, 0.45), Rate = 140, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(10, 10),
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, LockedToPart = true, RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360) })
		emitter(wing, { Texture = TEX.spark, Color = ColorSequence.new(GOLD), LightEmission = 1, Size = seq(0.35, 0), Transparency = seq(0, 1),
			Lifetime = NumberRange.new(0.4, 0.8), Rate = 30, Speed = NumberRange.new(2, 5), Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Acceleration = Vector3.new(0, -6, 0) })
		table.insert(made, wing)
	end
	local aura = emitter(root, { Name = "PhoenixAura", Texture = TEX.fire, Color = fireSeq(), LightEmission = 0.9, Size = seq(2.4, 0.3), Transparency = seq(0.2, 1),
		Lifetime = NumberRange.new(0.3, 0.5), Rate = 70, Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180), Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
	table.insert(made, aura)
	local a0 = Instance.new("Attachment") a0.Name = "PhoenixTrailA" a0.Position = Vector3.new(0, 0.7, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "PhoenixTrailB" a1.Position = Vector3.new(0, -0.7, 0) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "PhoenixTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.3 tr.LightEmission = 0.7 -- v436: was a wide near-white band on the real client; narrower + fire-coloured
	tr.Color = ColorSequence.new(FLAME, EMBER) tr.Transparency = seq(0.35, 1) tr.WidthScale = seq(1, 0.2) tr.FaceCamera = true tr.Parent = root
	local L = Instance.new("PointLight") L.Name = "PhoenixGlow" L.Color = FLAME L.Range = 18 L.Brightness = 3 L.Parent = root
	for _, x in ipairs({ a0, a1, tr, L }) do table.insert(made, x) end
	return made
end
local function fireball(char, root)
	local b = Instance.new("Part") b.Name = "PhoenixFireball" b.Shape = Enum.PartType.Ball b.Size = Vector3.new(6.5, 6.5, 6.5) b.Material = Enum.Material.Neon
	b.Color = FLAME b.Transparency = 0.55 b.CanCollide = false b.CanTouch = false b.CanQuery = false b.Massless = true b.CastShadow = false
	b.CFrame = root.CFrame
	local wc = Instance.new("WeldConstraint") wc.Part0 = root wc.Part1 = b wc.Parent = b
	b.Parent = char
	emitter(b, { Texture = TEX.fire, Color = fireSeq(), LightEmission = 1, Size = seq(4, 0.5), Transparency = seq(0.1, 1), Lifetime = NumberRange.new(0.25, 0.4),
		Rate = 160, Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180) })
	return b
end
local function playAnim(hum, id, fade, speed)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a)
		tr.Priority = Enum.AnimationPriority.Action
		tr:Play(fade or 0.1, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end

-- v535 (real client px534a: the true phoenix popped out of the egg but never rose; the sequence stopped there): a stage marker on the
-- character (attribute PhoenixDbg) and, while CFG.DEBUG_LABEL is on (SOP Test only), a small label over him with the stage / the error
local function dbg(char, text)
	if not char then return end
	pcall(function() char:SetAttribute("PhoenixDbg", text) end)
	if not CFG.DEBUG_LABEL then return end
	pcall(function()
		local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
		if not head then return end
		local bb = head:FindFirstChild("PhoenixDbgLabel")
		if not bb then
			bb = Instance.new("BillboardGui") bb.Name = "PhoenixDbgLabel" bb.Size = UDim2.fromOffset(420, 40) bb.StudsOffset = Vector3.new(0, 6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 400
			local t = Instance.new("TextLabel") t.Name = "T" t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 0.4 t.BackgroundColor3 = Color3.new(0, 0, 0)
			t.TextColor3 = Color3.fromRGB(255, 230, 120) t.TextScaled = true t.Font = Enum.Font.GothamBold t.Parent = bb
			bb.Parent = head
		end
		bb.T.Text = "[phoenix] " .. string.sub(tostring(text), 1, 120)
		local stamp = os.clock() bb:SetAttribute("Stamp", stamp)
		task.delay(10, function() if bb.Parent and bb:GetAttribute("Stamp") == stamp then bb:Destroy() end end)
	end)
end
Phoenix.dbg = dbg

-- ===== the knock =====
local function push(root, dir, power, lift, knocker)
	local ih = rawget(_G, "SOPItemHandler")
	local kfBefore = (CombatUtil and CombatUtil.dmgPct) and CombatUtil.dmgPct(root.Parent) or nil -- KNOCKFIX Nov 10c
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, lift, knocker)
		if ok then return res end
	end
	local model = root.Parent
	if CombatUtil and CombatUtil.isProtected(model) then return false end
	if knocker and KnockTag and CombatUtil and not CombatUtil.isSelfKnock(model, knocker) then pcall(function() KnockTag:tag(model, knocker) end) end
	local f = unitFlat(dir, Vector3.new(1, 0, 0))
	local s = CombatUtil and CombatUtil.knockbackScale(model) or 1
	-- KNOCKFIX Nov 10c (assistant, the owner 10:18 PM Nov 10 'fix 2 1 and 3'; switch ReplicatedStorage.KnockFixNov10c, false = v1012 exactly)
	-- backup push: now x(1 + %/100) x KnockbackScale and adds % like every other push (Tank / Berserker / shields / Sloth as before)
	if CombatUtil and CombatUtil.kfFallbackMult then s *= CombatUtil.kfFallbackMult(model, power, kfBefore) end
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = (f * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.4)
	return true
end
Phoenix.push = push
local function fighters()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then table.insert(out, p.Character) end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then table.insert(out, b) end end end
	return out
end
local function blastHit(player, char, pos, radius, power)
	local n = 0
	for _, m in ipairs(fighters()) do
		if m ~= char then
			local r = m:FindFirstChild("HumanoidRootPart")
			local h = m:FindFirstChildOfClass("Humanoid")
			local isBot = Players:GetPlayerFromCharacter(m) == nil
			local rr = isBot and CFG.BOT_R * radius / CFG.LAND_R or radius
			if r and h and h.Health > 0 and (r.Position - pos).Magnitude <= rr and not frozen(m) then
				local dir = flat(r.Position - pos)
				if dir.Magnitude < 0.3 then dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) end
				if push(r, dir, power, CFG.LIFT, char) then n += 1 end
			end
		end
	end
	return n
end
Phoenix.blastHit = blastHit

-- ===== flight =====
local function release(r)
	if r.released then return end
	r.released = true
	for _, k in ipairs({ "ap", "ao", "att", "ball" }) do if r[k] then pcall(function() r[k]:Destroy() end) r[k] = nil end end
	for _, x in ipairs(r.fx or {}) do pcall(function() x:Destroy() end) end
	r.fx = {}
	for _, k in ipairs({ "aCast", "aFly", "aDive" }) do if r[k] then pcall(function() r[k]:Stop(0.15) end) r[k] = nil end end
	if r.hum and r.hum.Parent then pcall(function() r.hum.AutoRotate = true end) end
	if r.root and r.root.Parent and r.char.Parent and r.player.Parent then
		pcall(function() r.root:SetNetworkOwner(r.player) end)
	end
	if r.char and r.char.Parent then r.char:SetAttribute("PhoenixDive", nil) end
end
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why or "stop"
	release(r)
end
Phoenix.stop = stop
local function still(r)
	return active[r.player] == r and not r.released and alive(r.player, r.char) ~= nil
		and r.player:GetAttribute("InRound") == true and not r.player:GetAttribute("RoundFrozen") and KitManager:getKitName(r.player) == KIT
end
-- (Cline, v593, owner's call) Chronos's freeze used to ABORT the dive, so he dropped out of the sky
-- after the thaw with the cooldown spent. The dive now holds in the air while time is stopped and
-- carries on from the same point afterwards; r.frozenAcc is the paused time, taken off the progress
-- clock so the flight cannot skip ahead.
local function holdFrozen(r)
	while frozen(r.char) do
		if active[r.player] ~= r or r.released or alive(r.player, r.char) == nil
			or r.player:GetAttribute("InRound") ~= true or r.player:GetAttribute("RoundFrozen")
			or KitManager:getKitName(r.player) ~= KIT then return false end
		local t = now()
		task.wait(0.05)
		r.frozenAcc = (r.frozenAcc or 0) + (now() - t)
	end
	return true
end
local function grab(player, char, root, hum)
	local r = { player = player, char = char, root = root, hum = hum, t0 = now(), fx = {} }
	local att = Instance.new("Attachment") att.Name = "PhoenixAtt" att.Parent = root
	local ap = Instance.new("AlignPosition") ap.Name = "PhoenixAP" ap.Mode = Enum.PositionAlignmentMode.OneAttachment ap.Attachment0 = att
	ap.RigidityEnabled = true ap.Position = root.Position ap.Parent = root
	local ao = Instance.new("AlignOrientation") ao.Name = "PhoenixAO" ao.Mode = Enum.OrientationAlignmentMode.OneAttachment ao.Attachment0 = att
	ao.RigidityEnabled = true ao.CFrame = root.CFrame - root.Position ao.Parent = root
	r.att, r.ap, r.ao = att, ap, ao
	pcall(function() root:SetNetworkOwner(nil) end)
	hum.AutoRotate = false
	char:SetAttribute("PhoenixDive", true)
	active[player] = r
	return r
end
local function upright(dir) return CFrame.lookAt(Vector3.new(), unitFlat(dir, Vector3.new(0, 0, -1))) end

local function doDive(player, r, aim, p)
	local root, hum, char = r.root, r.hum, r.char
	local face = upright(flat(p.land - root.Position).Magnitude > 1 and (p.land - root.Position) or aim)
	-- cast: crouch, wings flare, fire bursts out
	r.aCast = playAnim(hum, ANIM.cast, 0.05, 2.3) -- v514: gather + flare fit the cast
	for _, x in ipairs(bodyFX(char, root)) do table.insert(r.fx, x) end
	local g = root.Position - Vector3.new(0, CFG.FEET - 0.15, 0)
	ring(g, 2, 16, 0.4, FLAME, 0.1)
	burst(root.Position, 26, 26, 0.6, 3, TEX.fire, nil, 60)
	soundAt(root, SND.fire, 0.9, 1.15)
	soundAt(root, SND.whoosh, 0.8, 0.9)
	fxAll("cast", player, root.Position)
	local t0 = now()
	while now() - t0 - (r.frozenAcc or 0) < CFG.CAST do -- (Cline, v593) cast clock pauses while frozen
		if not holdFrozen(r) or not still(r) then return end
		r.ao.CFrame = face
		task.wait()
	end
	if r.aCast then r.aCast:Stop(0.1) r.aCast = nil end
	-- flight + dive
	local path = p.path
	local T = p.self and CFG.SELF_T or (CFG.T0 + path.total * CFG.TPER)
	r.aFly = playAnim(hum, ANIM.fly, 0.1)
	soundAt(root, SND.flap, 0.7, 0.8)
	local diving = false
	r.frozenAcc = 0 -- (Cline, v593) the cast is done; the dive counts its own paused time
	local tStart = now()
	while true do
		if not holdFrozen(r) or not still(r) then return end -- (Cline, v593) hold in the air, do not abort
		local u = math.clamp((now() - tStart - (r.frozenAcc or 0)) / T, 0, 1)
		-- ease: quick lift, steady glide, accelerate into the dive
		local e = u < CFG.DIVE_AT and (u / CFG.DIVE_AT) ^ 0.85 * CFG.DIVE_AT or CFG.DIVE_AT + ((u - CFG.DIVE_AT) / (1 - CFG.DIVE_AT)) ^ 1.6 * (1 - CFG.DIVE_AT)
		local s = e * path.total
		local pos = pathAt(path, s)
		local ahead = pathAt(path, math.min(path.total, s + 2))
		r.ap.Position = pos
		r.ao.CFrame = upright(flat(ahead - pos).Magnitude > 0.2 and (ahead - pos) or face.LookVector)
		if not diving and u >= CFG.DIVE_AT then
			diving = true
			if r.aFly then r.aFly:Stop(0.08) r.aFly = nil end
			r.aDive = playAnim(hum, ANIM.dive, 0.08)
			r.ball = fireball(char, root)
			soundAt(root, SND.whoosh, 1.0, 1.25)
			fxAll("dive", player)
		end
		if u >= 1 then break end
		task.wait()
	end
	if not still(r) then return end
	-- impact: hold the landing until he is on it (<= 0.25 s), then put him exactly there, still, while the server still owns him
	-- (real client ph434a: releasing on the last flight frame handed him back mid-dive at full speed and he slid off the far side)
	local pos = p.land
	r.ap.Position = pos
	local faceL = upright(flat(pos - root.Position).Magnitude > 0.5 and (pos - root.Position) or face.LookVector)
	r.ao.CFrame = faceL
	local t1 = now()
	while now() - t1 < 0.25 and (root.Position - pos).Magnitude > 1 do
		task.wait()
		if not still(r) then return end
	end
	pcall(function()
		if (root.Position - pos).Magnitude > 1 then root.CFrame = CFrame.new(pos) * faceL end
		root.AssemblyLinearVelocity = Vector3.new()
		root.AssemblyAngularVelocity = Vector3.new()
	end)
	release(r)
	active[player] = nil
	pcall(function() root.AssemblyLinearVelocity = Vector3.new() end)
	playAnim(hum, ANIM.land, 0.03)
	blastFX(pos, CFG.LAND_R)
	r.hits = blastHit(player, char, pos, CFG.LAND_R, CFG.POWER)
	return true
end

local function aimFor(player, root)
	local a = aimOf[player]
	if a and now() - a.t <= CFG.AIM_FRESH then return a.v end
	return unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
end
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root then return end
	if frozen(char) or active[player] then return end
	if (readyAt[player] or 0) > now() then return end
	local aim = aimFor(player, root)
	local rp = rayParams(char)
	local g = groundUnder(char, root.Position, rp, 8)
	local own = g and pillarOf(g.Instance) or nil
	local B = root.Position
	local p = plan(char, B, aim, own)
	if not p then fail(player, "No pillar in reach!") return end
	readyAt[player] = now() + CFG.COOLDOWN
	sendCooldown(player, CFG.COOLDOWN) -- v498 (the owner 9:57 AM Oct 25, bug 2): the button counts the seconds down (was "DIVE" for the whole cooldown)
	local r = grab(player, char, root, hum)
	local ok, err = pcall(doDive, player, r, aim, p)
	if not ok then warn("[PhoenixServer] dive: " .. tostring(err)) end
	if active[player] == r then stop(player, "end") end
	release(r)
end
Phoenix.press = press

-- ===== rebirth (PassiveKits' once-a-round revive calls this) =====
-- v529 PHOENIX EGG REBIRTH (the owner, Oct 27 10:38 PM: "his ability whenever he falls in the water the guy should morph into a phoenix egg
-- in the water, then for 4 seconds it should shake around until finally pop up rise up super high and the guy should fall down and glide
-- down slowly with the new phoenix avatar"). Once per round, when he would die in the water (or fall out):
--   EGG (4 s): he vanishes into a big phoenix egg sitting in a floating nest on the water where he fell (ServerStorage.SOPPhoenixAssets
--     .Egg / .Nest when ART's meshes are there, else a built egg + twig nest). It wobbles harder and harder, cracks glow, embers rise
--     (every client animates the wobble: PhoenixClient "egg"). He is held just above the water and shielded, so nothing can drown or
--     knock him.
--   POP: the shell bursts into shards in a ring of fire; he shoots up out of it, super high (RISE_TO studs over the tallest top), now the
--     TRUE PHOENIX (ServerStorage.SOPPhoenixAssets.BirdRig: its Skin_* parts and props replace his schoolboy skin; without it, flame
--     wings). He keeps the bird form until he dies / the round ends.
--   GLIDE: he glides down slowly (GLIDE_SPEED studs/s) in a gentle arc to a pillar top that isn't collapsing (the last one he stood on,
--     else the nearest), then lands in the old rebirth blast (knock 12 studs, 1.5 s shield).
-- Returns true at once (PassiveKits / WaterDeath then spare him); the sequence runs on its own.
local EGG = { HOLD = 4, LIFT = 4.5, RISE_TO = 75, RISE_T = 1.1, GLIDE_SPEED = 17, GLIDE_MIN = 3.2, GLIDE_MAX = 6.5, EGG_H = 7.5 }
Phoenix.EGG = EGG
local rebirthing = {}
Phoenix.rebirthing = rebirthing
local function bestLanding(char, from, lastGround, rp)
	local wl = waterLine()
	local best, bestD, prefer
	if typeof(lastGround) == "Vector3" then
		local ok, hit = pcall(function() return Workspace:Raycast(lastGround + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), rp) end)
		if ok and hit then prefer = pillarOf(hit.Instance) end
	end
	for _, pr in ipairs(pillars()) do
		local m, top = pr.model, pr.top
		local topY = top.Position.Y + top.Size.Y * 0.5
		if not pillarFalling(m) and top.CanCollide and topY > wl + 4 then
			local d = flat(top.Position - from).Magnitude
			if m == prefer then d = -1 end
			if not bestD or d < bestD then best, bestD = pr, d end
		end
	end
	if not best then return nil end
	local land = landingOn(best.top, from, rp)
	if not land then
		local c = best.top.Position
		land = Vector3.new(c.X, c.Y + best.top.Size.Y * 0.5 + CFG.FEET, c.Z)
	end
	if prefer == best.model and typeof(lastGround) == "Vector3" then
		local ok, hit = pcall(function() return Workspace:Raycast(lastGround + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), rp) end)
		if ok and hit and pillarOf(hit.Instance) == best.model then land = Vector3.new(lastGround.X, hit.Position.Y + CFG.FEET, lastGround.Z) end
	end
	return land, best
end
Phoenix.bestLanding = bestLanding
local function tallest()
	local y = 150
	for _, pr in ipairs(pillars()) do y = math.max(y, pr.top.Position.Y + pr.top.Size.Y * 0.5) end
	return y
end
-- hide / show his whole body (server Transparency, saved per part)
local function hideBody(char)
	local saved = {}
	for _, d in ipairs(char:GetDescendants()) do
		if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
			saved[d] = d.Transparency d.Transparency = 1
		elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("BillboardGui") or d:IsA("PointLight") then
			saved[d] = d.Enabled d.Enabled = false
		end
	end
	return saved
end
local function showBody(saved)
	for d, v in pairs(saved or {}) do
		if d.Parent then pcall(function() if type(v) == "boolean" then d.Enabled = v else d.Transparency = v end end) end
	end
end
-- the egg + nest model at pos (the water surface)
local function buildEgg(pos)
	local model = Instance.new("Model") model.Name = "PhoenixEgg"
	local assets = SS:FindFirstChild("SOPPhoenixAssets")
	local eggT = assets and assets:FindFirstChild("Egg")
	local nestT = assets and assets:FindFirstChild("Nest")
	local eggNestT = assets and assets:FindFirstChild("EggNest") -- v534: ART's egg-in-a-nest mesh (one piece)
	local egg
	if eggNestT and eggNestT:IsA("BasePart") then
		egg = eggNestT:Clone()
		local k = (EGG.EGG_H * 1.25) / math.max(0.1, egg.Size.Y)
		egg.Size = egg.Size * k
		nestT = nil
	elseif eggT and eggT:IsA("BasePart") then
		egg = eggT:Clone()
		local k = EGG.EGG_H / math.max(0.1, egg.Size.Y)
		egg.Size = egg.Size * k
	else
		egg = Instance.new("Part") egg.Shape = Enum.PartType.Ball egg.Size = Vector3.new(EGG.EGG_H * 0.74, EGG.EGG_H * 0.74, EGG.EGG_H * 0.74)
		local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.Sphere m.Scale = Vector3.new(1, 1.35, 1) m.Parent = egg
		egg.Color = Color3.fromRGB(255, 196, 120) egg.Material = Enum.Material.SmoothPlastic
		-- flame speckles
		for k = 1, 9 do
			local sp = Instance.new("Part") sp.Name = "Speckle" sp.Shape = Enum.PartType.Ball sp.Size = Vector3.new(0.9, 0.9, 0.9) sp.Material = Enum.Material.Neon
			sp.Color = (k % 2 == 0) and EMBER or FLAME sp.Anchored = true sp.CanCollide = false sp.CanQuery = false sp.CanTouch = false sp.CastShadow = false
			local a, h = k * 2.39, (k / 9 - 0.5) * 0.8
			local r = egg.Size.X * 0.5 * math.sqrt(1 - h * h)
			sp:SetAttribute("Off", Vector3.new(math.cos(a) * r * 0.97, h * egg.Size.Y * 0.5 * 1.35, math.sin(a) * r * 0.97))
			sp.Parent = model
		end
	end
	egg.Name = "Egg" egg.Anchored = true egg.CanCollide = false egg.CanQuery = false egg.CanTouch = false egg.CastShadow = true
	egg.CFrame = CFrame.new(pos + Vector3.new(0, eggNestT and (egg.Size.Y * 0.5 - 0.9) or EGG.EGG_H * 0.42, 0)) -- (v534: the nest sits in the water line)
	egg.Parent = model
	model.PrimaryPart = egg
	for _, sp in ipairs(model:GetChildren()) do
		local off = sp:GetAttribute("Off")
		if off then sp.CFrame = egg.CFrame * CFrame.new(off) end
	end
	if nestT and nestT:IsA("BasePart") then
		local n = nestT:Clone()
		local k = (EGG.EGG_H * 1.35) / math.max(0.1, math.max(n.Size.X, n.Size.Z))
		n.Size = n.Size * k
		n.Name = "Nest" n.Anchored = true n.CanCollide = false n.CanQuery = false n.CanTouch = false
		n.CFrame = CFrame.new(pos + Vector3.new(0, n.Size.Y * 0.3, 0))
		n.Parent = model
	elseif eggNestT then -- v534: the nest is part of the mesh
	else -- a twig ring floating on the water
		for k = 0, 13 do
			local a = k * math.pi * 2 / 14
			local tw = Instance.new("Part") tw.Name = "Twig" tw.Shape = Enum.PartType.Cylinder
			tw.Size = Vector3.new(4.2, 0.75, 0.75) tw.Material = Enum.Material.Wood
			tw.Color = (k % 3 == 0) and Color3.fromRGB(110, 72, 40) or Color3.fromRGB(140, 96, 52)
			tw.Anchored = true tw.CanCollide = false tw.CanQuery = false tw.CanTouch = false
			local r = EGG.EGG_H * 0.48
			tw.CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * r, 0.5 + (k % 2) * 0.45, math.sin(a) * r)) * CFrame.Angles(0, -a + math.pi / 2, math.rad((k % 2 == 0) and 12 or -12))
			tw.Parent = model
		end
	end
	local glow = Instance.new("PointLight") glow.Name = "EggGlow" glow.Color = FLAME glow.Range = 20 glow.Brightness = 1 glow.Parent = egg
	emitter(egg, { Name = "EggEmbers", Texture = TEX.spark, Color = ColorSequence.new(GOLD, EMBER), LightEmission = 1, Size = seq(0.5, 0),
		Transparency = seq(0, 1), Lifetime = NumberRange.new(0.8, 1.4), Rate = 8, Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(25, 25),
		Acceleration = Vector3.new(0, 5, 0) })
	model.Parent = fxFolder
	return model, egg
end
-- the TRUE PHOENIX: the BirdRig's skins + props replace his skins (welded to his own limbs, the same weld offsets)
local function birdForm(char)
	local assets = SS:FindFirstChild("SOPPhoenixAssets")
	local rig = assets and assets:FindFirstChild("BirdRig")
	if not rig then return false end
	local hidden = 0
	for _, d in ipairs(char:GetChildren()) do
		if d:IsA("BasePart") and (string.sub(d.Name, 1, 5) == "Skin_" or d.Name == "BackpackBling") then d.Transparency = 1 hidden += 1 end -- (v534: + the schoolboy backpack)
		if d:IsA("Accessory") then pcall(function() d.Handle.Transparency = 1 end) end
	end
	local added = 0
	for _, p in ipairs(rig:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and not (char:FindFirstChild(p.Name) and not string.find(p.Name, "_")) then
			local w = p:FindFirstChildWhichIsA("JointInstance")
			local other = w and ((w.Part0 == p) and w.Part1 or w.Part0)
			local limb = other and char:FindFirstChild(other.Name)
			if limb and limb:IsA("BasePart") then
				local skinIs0 = (w.Part0 == p)
				local c = p:Clone()
				c.Name = (string.sub(p.Name, 1, 4) == "Wing") and p.Name or ("Bird_" .. p.Name) -- v534: WingL / WingR keep their names (the bird clips pose them)
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				local cw = c:FindFirstChildWhichIsA("JointInstance")
				if skinIs0 then cw.Part0 = c cw.Part1 = limb else cw.Part0 = limb cw.Part1 = c end
				c.Parent = char
				added += 1
			end
		end
	end
	char:SetAttribute("PhoenixForm", "bird")
	return added > 0
end
Phoenix.birdForm = birdForm
local function eggOK(player, char)
	return alive(player, char) ~= nil and player:GetAttribute("InRound") == true and KitManager:getKitName(player) == KIT
end
function Phoenix.rebirth(player, lastGround)
	local char = player.Character
	local root, hum = alive(player, char)
	if not root then return false end
	if rebirthing[player] then return true end
	stop(player, "rebirth")
	local rp = rayParams(char)
	local land0 = bestLanding(char, typeof(lastGround) == "Vector3" and lastGround or root.Position, lastGround, rp)
	if not land0 then return false end
	local wl = waterLine()
	local eggPos = Vector3.new(root.Position.X, wl + 0.2, root.Position.Z)
	local r = grab(player, char, root, hum)
	r.rebirth = true
	rebirthing[player] = r
	char:SetAttribute("PhoenixDive", nil)
	char:SetAttribute("PhoenixEgg", true)
	local hold = CFrame.new(eggPos + Vector3.new(0, EGG.LIFT, 0))
	root.AssemblyLinearVelocity = Vector3.new() root.AssemblyAngularVelocity = Vector3.new()
	root.CFrame = hold
	r.ap.Position = hold.Position
	if CombatUtil and CombatUtil.addShield then pcall(function() CombatUtil.addShield(char, EGG.HOLD + EGG.RISE_T + EGG.GLIDE_MAX + 1) end) end
	local saved = hideBody(char)
	r.saved = saved
	local model, egg = buildEgg(eggPos)
	r.egg = model
	soundAt(egg, SND.rare, 0.8, 0.8)
	fxAll("egg", player, model, EGG.HOLD)
	task.spawn(function()
		local okSeq, err = pcall(function()
			-- EGG: hold him there (re-asserted every beat: the water scripts must find him above the line)
			local t0 = now()
			while now() - t0 < EGG.HOLD do
				task.wait(0.1)
				if not eggOK(player, char) then error("gone: egg not ok") end
				if rebirthing[player] ~= r then error("gone: replaced (egg)") end
				-- (assistant, Oct 31 sweep) the sea keeps RISING in sudden death; RoundSystem drowns anyone below water + 1, egg shield or not.
				-- The egg was held at the water height from the moment he died, so ~2 s in the rise drowned him. It now rides up with the water.
				local wlNow = waterLine()
				if wlNow > wl then
					local dy = wlNow - wl
					wl = wlNow
					hold = hold + Vector3.new(0, dy, 0)
					if r.ap then r.ap.Position = hold.Position end
					pcall(function() model:PivotTo(model:GetPivot() + Vector3.new(0, dy, 0)) model:SetAttribute("Lift", (tonumber(model:GetAttribute("Lift")) or 0) + dy) end)
				end
				if root.Position.Y < wl + 2.5 then root.CFrame = hold end
				local u = (now() - t0) / EGG.HOLD
				local gl = egg:FindFirstChild("EggGlow") if gl then gl.Brightness = 1 + 5 * u end
				local em = egg:FindFirstChild("EggEmbers") if em then em.Rate = 8 + 60 * u end
			end
			-- POP
			local top = egg.Position
			blastFX(top, 9)
			fxAll("eggpop", player, top)
			soundAt(root, SND.boom, 0.9, 1.1)
			for _, pt in ipairs(model:GetChildren()) do
				if pt:IsA("BasePart") and pt ~= egg and pt.Name ~= "Nest" and pt.Name ~= "Twig" then pt:Destroy() end
			end
			for k = 1, 12 do -- shell shards
				local a = k * math.pi * 2 / 12
				local sh = anchored("EggShard", Vector3.new(1.8, 1.4, 0.3), CFrame.new(top + Vector3.new(math.cos(a) * 2, math.random() * 2, math.sin(a) * 2)) * CFrame.Angles(math.random() * 3, a, 0),
					(egg:IsA("MeshPart") and Color3.fromRGB(255, 176, 92) or egg.Color), Enum.Material.SmoothPlastic, 0)
				TweenService:Create(sh, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = sh.CFrame + Vector3.new(math.cos(a) * 11, 7 + math.random() * 6, math.sin(a) * 11), Transparency = 1 }):Play()
				Debris:AddItem(sh, 1)
			end
			egg.Transparency = 1
			for _, x in ipairs(egg:GetChildren()) do pcall(function() x.Enabled = false end) end
			Debris:AddItem(model, 3)
			r.egg = nil
			char:SetAttribute("PhoenixEgg", nil)
			showBody(saved)
			r.saved = nil
			dbg(char, "pop")
			local okB, bird = pcall(birdForm, char)
			if not okB then dbg(char, "birdForm error: " .. tostring(bird)) bird = false end
			pcall(function() root:SetNetworkOwner(nil) end) -- v535: new parts joined his assembly: keep the server driving it
			dbg(char, "anch " .. tostring(root.Anchored) .. " aroot " .. tostring(root.AssemblyRootPart and root.AssemblyRootPart.Name) .. " mass " .. tostring(math.floor(tonumber(root.AssemblyMass) or -1)) .. " ap " .. tostring(r.ap and r.ap.Enabled) .. " " .. tostring(r.ap and r.ap.Parent ~= nil))
			dbg(char, (char:GetAttribute("PhoenixDbg") or "") .. " | bird " .. tostring(bird) .. " owner " .. tostring((function() local o local ok = pcall(function() o = root:GetNetworkOwner() end) return ok and (o and o.Name or "server") or "?" end)()))
			if not bird then for _, x in ipairs(bodyFX(char, root)) do table.insert(r.fx, x) end end
			r.aFly = playAnim(hum, bird and BIRD.rebirth or ANIM.cast, 0.05, 1) -- v534: the true phoenix bursts open (REBIRTH clip)
			-- RISE: straight up, super high
			local y1 = math.max(tallest() + EGG.RISE_TO, hold.Position.Y + 60)
			local p0 = hold.Position
			local p1 = Vector3.new(p0.X, y1, p0.Z)
			t0 = now()
			local nextOwn = 0
			while now() - t0 < EGG.RISE_T do
				RunService.Heartbeat:Wait()
				if not eggOK(player, char) then error("gone: rise not ok") end
				if rebirthing[player] ~= r then error("gone: replaced (rise)") end
				if not r.ap or not r.ap.Parent then error("gone: lift lost (rise)") end
				if now() >= nextOwn then nextOwn = now() + 0.25 pcall(function() root:SetNetworkOwner(nil) end) end
				local u = math.clamp((now() - t0) / EGG.RISE_T, 0, 1)
				local tp = p0:Lerp(p1, 1 - (1 - u) ^ 3)
				r.ap.Position = tp
				-- v536 (real client px535a: the lift alone left the bird at the water line - "rose to 62 (asked 238)"): carry him there too
				if (root.Position - tp).Magnitude > 2.5 then
					root.CFrame = CFrame.new(tp) * (root.CFrame - root.Position)
					root.AssemblyLinearVelocity = Vector3.new()
				end
			end
			-- GLIDE: a slow arc down to a standing top (re-picked now: pillars may have fallen while he was an egg)
			dbg(char, string.format("rose to %d (asked %d) anch %s aroot %s", math.floor(root.Position.Y), math.floor(p1.Y), tostring(root.Anchored), tostring(root.AssemblyRootPart and root.AssemblyRootPart.Name)))
			local land = bestLanding(char, p1, lastGround, rp) or land0
			local dist = (land - p1).Magnitude
			local T = math.clamp(dist / EGG.GLIDE_SPEED, EGG.GLIDE_MIN, EGG.GLIDE_MAX)
			local dir = unitFlat(land - p1, Vector3.new(0, 0, -1))
			r.ao.CFrame = upright(dir)
			soundAt(root, SND.flap, 0.8, 0.9)
			if bird then -- v534: glide down on spread wings (GLIDE clip, looped), a few strong flaps first
				if r.aFly then pcall(function() r.aFly:Stop(0.25) end) end
				r.aFly = playAnim(hum, BIRD.glide, 0.25, 1)
				if r.aFly then pcall(function() r.aFly.Looped = true end) end
				local fl = playAnim(hum, BIRD.flap, 0.1, 1)
				if fl then pcall(function() fl.Looped = false end) task.delay(1.1, function() pcall(function() fl:Stop(0.3) end) end) end
			end
			fxAll("glide", player, land, T)
			t0 = now()
			while now() - t0 < T do
				RunService.Heartbeat:Wait()
				if not eggOK(player, char) then error("gone: glide not ok") end
				if rebirthing[player] ~= r then error("gone: replaced (glide)") end
				if now() >= nextOwn then nextOwn = now() + 0.25 pcall(function() root:SetNetworkOwner(nil) end) end
				local u = math.clamp((now() - t0) / T, 0, 1)
				local h = Vector3.new(p1.X, 0, p1.Z):Lerp(Vector3.new(land.X, 0, land.Z), u)
				local y = p1.Y + (land.Y - p1.Y) * (u * u * (3 - 2 * u)) + math.sin(u * math.pi) * 6
				local gp = Vector3.new(h.X, y, h.Z)
				r.ap.Position = gp
				if (root.Position - gp).Magnitude > 2.5 then -- v536: carried along the glide too (see the rise)
					root.CFrame = CFrame.new(gp) * (r.ao and r.ao.CFrame or (root.CFrame - root.Position))
					root.AssemblyLinearVelocity = Vector3.new()
				end
			end
			r.ap.Position = land
			task.wait(0.05)
			-- LAND: the rebirth blast (as before)
			blastFX(land, CFG.REBIRTH_R)
			soundAt(root, SND.rare, 0.9, 1)
			fxAll("rebirth", player, land)
			blastHit(player, char, land, CFG.REBIRTH_R, CFG.REBIRTH_POWER)
			if CombatUtil and CombatUtil.addShield then pcall(function() CombatUtil.addShield(char, CFG.REBIRTH_SHIELD) end) end
			playAnim(hum, ANIM.land, 0.05, 1)
		end)
		if not okSeq and tostring(err):find("gone") == nil then warn("[PhoenixServer] rebirth: " .. tostring(err)) end
		if not okSeq then dbg(char, "stopped: " .. tostring(err)) else dbg(char, "landed") end
		if r.egg then pcall(function() r.egg:Destroy() end) r.egg = nil end
		if r.saved then showBody(r.saved) r.saved = nil end
		if char.Parent then char:SetAttribute("PhoenixEgg", nil) end
		if rebirthing[player] == r then rebirthing[player] = nil end
		if active[player] == r then active[player] = nil end
		release(r)
		-- dropped mid-sequence (round end / morph / left) while still above the sea: nothing else to do; the water scripts own him again
	end)
	return true
end

-- ===== wiring =====
if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "PhoenixPress", 8, 1) then return end -- (assistant, Nov 10 code health) same limit as Flash / Kangaroo / Swimmer
		task.spawn(press, player)
	end)
end
phEvent.OnServerEvent:Connect(function(player, what, v)
	if not AntiCheat:isSane(player) or not AntiCheat:rateLimit(player, "PhoenixAim", 30, 1) then return end -- (assistant, Oct 31 sweep) same checks as the Judas aim remote
	if what == "aim" and typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z and math.abs(v.X) < 1e4 and math.abs(v.Z) < 1e4 then
		local f = flat(v)
		if f.Magnitude > 0.05 then aimOf[player] = { v = f.Unit, t = now() } end
	end
end)
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then stop(player, "round") readyAt[player] = nil end
	end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function() if player:GetAttribute("RoundFrozen") then stop(player, "frozen") end end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
	player.CharacterAdded:Connect(function(c)
		local h = c:WaitForChild("Humanoid", 10)
		if h then h.Died:Connect(function() stop(player, "died") end) end
	end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player)
	stop(player, "left")
	readyAt[player] = nil
	aimOf[player] = nil
end)
print("[PhoenixServer] Ready (v534 oct28 true phoenix)")
