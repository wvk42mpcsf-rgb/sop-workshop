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
-- v441 (task 1bcaddee): aim assist to the pillar in a 30 degree cone (landing <= 118, low lightning arc with a clear path), a
-- thunderclap on landing (10 studs, power 46), bolder look (white core + electric-blue glow, solid streak along the path,
-- orange afterimages, scorch mark, light flash); v442 tones the white glare down (first-person view was washed out). v440 kept as ServerStorage.SOPflash441_Removed.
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
	HIT_R = 5, POWER = 52, LIFT = 0.35, AFTER_SPEED = 24, AFTER_T = 2, CAST = 0.22, AIM_FRESH = 1.5, WATER_Y = -1,
}
local ANIM = { dash = "rbxassetid://109015214627077" }
local SND = { zap = "rbxassetid://9125980435", crack = "rbxassetid://9117982785", whoosh = "rbxassetid://9126229490" }
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds" }
local VOLT = Color3.fromRGB(255, 230, 60)
local WHITE = Color3.fromRGB(255, 255, 220)
local RED = Color3.fromRGB(220, 40, 30)
local CYAN = Color3.fromRGB(110, 215, 255)
local ORANGE = Color3.fromRGB(255, 135, 25)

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

-- ===== v441: aim assist to the pillar he is looking at =====
-- In the real client (v440, run fl440a) a straight line from the camera rarely ran exactly over the next pillar's top, so most
-- presses near an edge said "No room to dash!" or stopped on his own pillar. Now: the pillar top inside a 30 degree cone of where
-- he looks (landing <= 118 studs away, top no more than 14 above / 40 below his feet) wins; he streaks there in a low lightning
-- arc (a clear path is checked against every pillar's boxes). No pillar in the cone: the old straight dash along his own top.
CFG.CONE, CFG.JUMP_RANGE, CFG.LAND_INSET, CFG.UP_MAX, CFG.DOWN_MAX = 30, 118, 6, 14, 40
CFG.CLAP_R, CFG.CLAP_POWER, CFG.CLAP_LIFT = 10, 46, 0.45
local function ownPillar(char, B, rp)
	local ok, hit = pcall(function() return Workspace:Raycast(B, Vector3.new(0, -12, 0), rp) end)
	if ok and hit then return pillarOf(hit.Instance) end
	return nil
end
local function linePath(B, L, hop)
	local d = L - B
	local wp = { B, B + d * 0.5 + Vector3.new(0, hop, 0), L }
	if hop < 0.8 then wp = { B, B:Lerp(L, 0.5), L } end
	return buildPath(wp, 12)
end
local function aimPlan(char, B, dir)
	local rp = rayParams(char)
	local own = ownPillar(char, B, rp)
	local feetY = B.Y - CFG.FEET
	local wl = waterLine()
	local cands = {}
	for _, pr in ipairs(pillars()) do
		local m, top = pr.model, pr.top
		if m ~= own and not falling(m) and top.CanCollide then
			local topY = top.Position.Y + top.Size.Y * 0.5
			local d = flat(top.Position - B)
			if topY > wl + 4 and topY - feetY <= CFG.UP_MAX and feetY - topY <= CFG.DOWN_MAX and d.Magnitude > 10 then
				local land, gy = landingOn(top, B, rp)
				if land then
					local dl = flat(land - B)
					local ang = math.deg(math.acos(math.clamp(dl.Unit:Dot(dir), -1, 1)))
					local angC = math.deg(math.acos(math.clamp(d.Unit:Dot(dir), -1, 1)))
					local a = math.min(ang, angC)
					if dl.Magnitude <= CFG.JUMP_RANGE and a <= CFG.CONE then
						table.insert(cands, { m = m, top = top, land = land, gy = gy, dist = dl.Magnitude, score = a + dl.Magnitude * 0.1 })
					end
				end
			end
		end
	end
	table.sort(cands, function(a, b) return a.score < b.score end)
	if #cands == 0 then return nil end
	local boxes = obstacles()
	for _, c in ipairs(cands) do
		local rise = math.max(0, c.land.Y - B.Y)
		for _, hop in ipairs({ 4 + rise + c.dist * 0.04, 10 + rise + c.dist * 0.05, 18 + rise + c.dist * 0.06 }) do
			local path = linePath(B, c.land, hop)
			if pathClear(path, boxes, c.land, c.m, own) then
				return { land = c.land, dist = c.dist, gap = true, target = c.m, path = path, aimed = true }
			end
		end
	end
	return nil
end
local function planAll(char, B, dir)
	local p = aimPlan(char, B, dir)
	if p then return p end
	p = plan(char, B, dir)
	if p then p.path = linePath(B, p.land, p.gap and (2.5 + p.dist * 0.04) or 0.6) end
	return p
end
Flash.aimPlan, Flash.planAll, Flash.linePath = aimPlan, planAll, linePath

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
	-- (VFX pass, task 1bcaddee: The owner 1:36 PM "Improve visuals for Flash") every body part, R6 or R15 (the old list only knew the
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
local function stopAuraFn(player)
	local au = auras[player]
	if not au then return end
	auras[player] = nil
	au.dead = true
	for _, x in ipairs(au.parts) do pcall(function() x:Destroy() end) end
end
-- the 2 s afterburn: crackling arcs around his body, a glow and sparks, while he keeps the +24 speed
local function aura(player, char, root, dur)
	stopAuraFn(player)
	local au = { parts = {} }
	auras[player] = au
	local e = Instance.new("ParticleEmitter") e.Name = "FlashAura" e.Texture = TEX.spark e.Color = ColorSequence.new(WHITE, CYAN) e.LightEmission = 1
	e.Size = NumberSequence.new(0.7, 0) e.Lifetime = NumberRange.new(0.12, 0.25) e.Rate = 70 e.Speed = NumberRange.new(5, 11) e.SpreadAngle = Vector2.new(180, 180)
	e.Shape = Enum.ParticleEmitterShape.Box e.Parent = root
	local L = Instance.new("PointLight") L.Name = "FlashAuraGlow" L.Color = CYAN L.Range = 14 L.Brightness = 3 L.Parent = root
	table.insert(au.parts, e) table.insert(au.parts, L)
	Flash.auras = auras
	task.spawn(function()
		local t0 = now()
		local k = 0
		while not au.dead and now() - t0 < dur do
			task.wait(0.06)
			if not root.Parent or not char.Parent or not alive(player, char) or player:GetAttribute("InRound") ~= true or KitManager:getKitName(player) ~= KIT then break end
			k += 1
			local c = root.Position
			local a = c + Vector3.new((math.random() - 0.5) * 3.2, (math.random() - 0.3) * 4.5, (math.random() - 0.5) * 3.2)
			local b = c + Vector3.new((math.random() - 0.5) * 3.2, (math.random() - 0.6) * 4.5, (math.random() - 0.5) * 3.2)
			bolt(a, b, WHITE, 0.12, 0.12, (k % 2 == 0) and CYAN or VOLT, 0)
			-- (VFX pass) electric footsteps: while he runs with the buff, every ~0.18 s a crackling print on the ground under him
			if k % 3 == 0 then
				local v = root.AssemblyLinearVelocity
				if Vector3.new(v.X, 0, v.Z).Magnitude > 6 then
					local rp = rayParams(char)
					local g = Workspace:Raycast(c, Vector3.new(0, -7, 0), rp)
					if g then
						local fp = anchored("FlashStep", Vector3.new(0.12, 2.6, 2.6), CFrame.new(g.Position + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), (k % 2 == 0) and CYAN or VOLT, 0.05, Enum.PartType.Cylinder)
						TweenService:Create(fp, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.12, 0.6, 0.6), Transparency = 1 }):Play()
						Debris:AddItem(fp, 0.5)
						local back = -flat(v).Unit
						bolt(g.Position + Vector3.new(0, 0.2, 0), g.Position + back * 3.5 + Vector3.new((math.random() - 0.5) * 2, 0.2, (math.random() - 0.5) * 2), WHITE, 0.1, 0.18, CYAN, 0)
						sparks(g.Position + Vector3.new(0, 0.3, 0), 5, 9)
					end
				end
			end
		end
		if auras[player] == au then stopAuraFn(player) end
	end)
end
local function bodyFX(char, root)
	local made = {}
	local a0 = Instance.new("Attachment") a0.Name = "FlashTrailA" a0.Position = Vector3.new(0, 1.6, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "FlashTrailB" a1.Position = Vector3.new(0, -1.8, 0) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "FlashTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.55 tr.LightEmission = 1
	tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.35, VOLT), ColorSequenceKeypoint.new(0.7, ORANGE), ColorSequenceKeypoint.new(1, RED) })
	tr.Transparency = NumberSequence.new(0, 1) tr.WidthScale = NumberSequence.new(1, 0.3) tr.Parent = root
	local e = Instance.new("ParticleEmitter") e.Name = "FlashCrackle" e.Texture = TEX.spark e.Color = ColorSequence.new(WHITE, VOLT) e.LightEmission = 1
	e.Size = NumberSequence.new(0.9, 0) e.Lifetime = NumberRange.new(0.15, 0.3) e.Rate = 140 e.Speed = NumberRange.new(4, 10) e.SpreadAngle = Vector2.new(180, 180)
	e.Shape = Enum.ParticleEmitterShape.Box e.Parent = root
	local L = Instance.new("PointLight") L.Name = "FlashGlow" L.Color = VOLT L.Range = 22 L.Brightness = 6 L.Parent = root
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
local stopAura = stopAuraFn
local function stop(player, why)
	if why ~= "end" and stopAura then stopAura(player) end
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
	for _ = 1, 5 do bolt(B + Vector3.new(0, 1.5, 0), B + Vector3.new((math.random() - 0.5) * 10, -2.8, (math.random() - 0.5) * 10), WHITE, 0.2) end
	ring(B - Vector3.new(0, CFG.FEET - 0.1, 0), 2, 12, 0.3, CYAN)
	soundAt(root, SND.zap, 0.8, 1.4)
	pcall(function() fEvent:FireAllClients("cast", player, B) end)
	local t0 = now()
	local k = 0
	while now() - t0 < CFG.CAST do
		if not still(r) then return end
		k += 1
		local c = root.Position
		for _ = 1, 2 do
			local a = c + Vector3.new((math.random() - 0.5) * 7, (math.random() - 0.2) * 6, (math.random() - 0.5) * 7)
			bolt(a, c + Vector3.new((math.random() - 0.5) * 1.5, (math.random() - 0.5) * 2, (math.random() - 0.5) * 1.5), WHITE, 0.2, 0.16, (k % 2 == 0) and CYAN or VOLT, 1)
		end
		task.wait(0.03)
	end
	r.anim = playAnim(hum, ANIM.dash, 0.05)
	soundAt(root, SND.whoosh, 1.0, 1.6)
	pcall(function() fEvent:FireAllClients("dash", player, B, p.land) end)
	local path = p.path or linePath(B, p.land, 0.6)
	local T = math.max(CFG.T_MIN, path.total / CFG.SPEED)
	local L = p.land
	local hit = {}
	local lastGhost, lastBolt = 0, B
	local tStart = now()
	while true do
		if not still(r) then return end
		local u = math.clamp((now() - tStart) / T, 0, 1)
		local pos = pathAt(path, u * path.total)
		r.ap.Position = pos
		r.ao.CFrame = face
		if now() - lastGhost > 0.035 then lastGhost = now() afterimage(char) end
		if (pos - lastBolt).Magnitude > 5 then
			streak(lastBolt + Vector3.new(0, 0.4, 0), pos + Vector3.new(0, 0.4, 0))
			r.nb = (r.nb or 0) + 1
			bolt(lastBolt + Vector3.new(0, 1.2, 0), pos + Vector3.new(0, 1.2, 0), WHITE, 0.34, 0.55, (r.nb % 2 == 0) and CYAN or VOLT, 1)
			bolt(lastBolt + Vector3.new(0, -0.6, 0), pos + Vector3.new(0, -0.6, 0), WHITE, 0.2, 0.45, (r.nb % 2 == 1) and CYAN or VOLT, 0)
			lastBolt = pos
		end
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
						sparks(mr.Position, 18, 16)
						bolt(pos + Vector3.new(0, 1, 0), mr.Position, WHITE, 0.2)
					end
				end
			end
		end
		if u >= 1 then break end
		task.wait()
	end
	r.hitSet = hit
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
	ring(g, 3, 44, 0.55, CYAN)
	ring(g + Vector3.new(0, 0.15, 0), 2, 26, 0.42, VOLT)
	task.delay(0.1, function() ring(g + Vector3.new(0, 0.2, 0), 2, 34, 0.5, WHITE) end) -- (VFX pass) a second shock wave
	ring(g + Vector3.new(0, 0.3, 0), 1, 12, 0.25, WHITE)
	dome(L - Vector3.new(0, 1, 0), 22, CYAN, 0.4)
	scorch(g)
	cracks(g, 7, 9)
	glowFlash(L)
	sparks(L, 90, 34)
	afterimage(char)
	for _ = 1, 12 do bolt(L + Vector3.new(0, 1, 0), g + Vector3.new((math.random() - 0.5) * 18, 0, (math.random() - 0.5) * 18), WHITE, 0.24, 0.35, (math.random() < 0.5) and CYAN or VOLT, 1) end
	local sky = L + Vector3.new((math.random() - 0.5) * 4, 70, (math.random() - 0.5) * 4)
	bolt(sky, L + Vector3.new(0, 1, 0), WHITE, 0.7, 0.5, CYAN, 3) -- the thunderbolt from the sky
	bolt(sky + Vector3.new(4, -10, 3), L + Vector3.new(2, 2, -1), WHITE, 0.4, 0.4, VOLT, 2)
	task.delay(0.08, function() bolt(L + Vector3.new((math.random() - 0.5) * 6, 60, (math.random() - 0.5) * 6), L + Vector3.new(0, 1, 0), WHITE, 0.5, 0.3, CYAN, 2) end)
	soundAt(root, SND.crack, 1.6, 1.15)
	soundAt(root, SND.crack, 1.2, 0.7)
	soundAt(root, SND.zap, 1.0, 0.9)
	-- thunderclap: anyone within CLAP_R of where he lands is blown outward (the ones he blurred past already got theirs)
	local hitSet = r.hitSet or {}
	for _, m in ipairs(fighters(char)) do
		if not hitSet[m] then
			local mr = m:FindFirstChild("HumanoidRootPart") local mh = m:FindFirstChildOfClass("Humanoid")
			if mr and mh and mh.Health > 0 and not frozen(m) and (mr.Position - L).Magnitude <= CFG.CLAP_R then
				if push(mr, unitFlat(mr.Position - L, dir), CFG.CLAP_POWER, CFG.CLAP_LIFT, char) then
					r.hits = (r.hits or 0) + 1
					bolt(L + Vector3.new(0, 1, 0), mr.Position, WHITE, 0.25)
					sparks(mr.Position, 16, 16)
				end
			end
		end
	end
	pcall(function() fEvent:FireAllClients("arrive", player, L) end)
	if CombatUtil and CombatUtil.setMod then pcall(function() CombatUtil.setMod(hum, "flash_afterburn", { add = CFG.AFTER_SPEED }, CFG.AFTER_T) end) end
	aura(player, char, root, CFG.AFTER_T)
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
	local p = planAll(char, root.Position, dir)
	if not p then fail(player, "No room to dash!") return end
	dir = unitFlat(p.land - root.Position, dir)
	Flash.lastPlan = p
	readyAt[player] = now() + CFG.COOLDOWN
	sendCooldown(player, CFG.COOLDOWN) -- v498 (the owner 9:57 AM Oct 25, bug 2): the button counts the seconds down (was "DASH" for the whole cooldown)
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
