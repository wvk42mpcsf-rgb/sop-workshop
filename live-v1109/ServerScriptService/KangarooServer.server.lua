-- KangarooServer (assistant, SOP Test, Oct 23 2026, task 1bcaddee): KANGAROO's blessing "Kangaroo Bound" (replaces Super Jump).
-- the owner 1:59 PM: "Check out all the other abilities and make them better too". Before: Q launched him straight up (power 175) and he
-- came back down on the same pillar - it never crossed a gap. Now (Q / Y / the BLESSING button, 10 s): he crouches, springs off in a
-- big bounding arc (a puff of dust, a tan trail, a front flip at the top) and lands on the pillar he is looking at (30 degree cone,
-- up to 150 studs, up to 32 higher or 70 lower) with a STOMP: a dust shockwave, cracks and a thud - anyone within 9 studs of where
-- he lands is knocked away (power 46, credit to him). Pressed in the air (falling off), he kicks off the air toward the nearest
-- pillar (up to 170 away, 75 below the top). "No pillar to jump to!" spends no cooldown. Built on Web Zip's checked path (it
-- never clips a capital); server-driven (AlignPosition): death, round end, a morph, Chronos's freeze or leaving let go at once.
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "bound" has no entry there, so the old straight-up jump no longer runs).
-- ROLLBACK: ServerStorage.SOProo_Removed (README inside).
-- Nov 10 2026 (task 97204762, the owner 8:27 AM: "it shouldn't be a instant dash to a pillar your looking at, it should just be a short
-- super high jump whenever the player uses it, super simple easy to understand ... high enough to actually go from pillar to pillar
-- but not too high that the player will hit their head on the ceiling"): while ReplicatedStorage.KangarooSuperJump is true (default)
-- the press is a plain SUPER JUMP straight up (vertical launch 165 studs/s for 0.1 s = about 85 studs up, ~1.9 s in the air). He
-- steers with normal movement and moves 1.5x faster in the air (CombatUtil.setMod "roo_air"), so walking or running he carries
-- ~50 studs sideways: enough to clear a 38-stud gap, not aimed for him. The apex is kept at least 60 studs under the arena's
-- invisible ceiling (Workspace.Arena.ArenaBarrier.Ceiling, bottom at Y 449; pillar tops 143-163). Works on the ground and in the
-- air. Landing on something = a STOMP (same as before: 9 studs, push 46; switch ReplicatedStorage.KangarooStomp). Animations: his
-- rig's own Animate already plays the Super Jump anim (crouch, stretch, front flip, spread) when a BodyVelocity of Y >= 120 lands
-- on his root, then the fall loop and the big landing squash. KangarooSuperJump = false brings the old aimed Kangaroo Bound back.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Kangaroo"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 10, CONE = 30, RANGE = 180, BACK_RANGE = 185, -- v539 (real client kg535a: from the middle pillar every press said "No pillar to jump to!" - the ring is 153+ from the middle's centre)
	 UP_MAX = 32, RESCUE_UP = 75, DOWN_MAX = 70, LAND_INSET = 7, FEET = 3.0,
	WEB_SPEED = 520, ZIP_SPEED = 95, T_MIN = 0.65, T_MAX = 1.3, CAST = 0.16, AIM_FRESH = 1.5, WATER_Y = -1,
	BUMP_R = 9, BUMP_POWER = 46, BUMP_LIFT = 0.5,
	-- Nov 10 super jump (task 97204762)
	JUMP_V = DEF.jumpVelocity or 121, PUSH_T = 0.4, ACK_WAIT = 0.6, RISE_MIN = 4, AIR_MULT = DEF.airSpeedMult or 1.5, CEIL_Y = 449, CEIL_MARGIN = 60,
	MIN_AIR = 0.3, MAX_AIR = 6, -- (R2: a 3-8 fps client took ~4 s of real time for the ~2 s jump)
}
local ANIM = { shoot = "rbxassetid://84453908338865", zip = "rbxassetid://131245898429276" }
local SND = { thwip = "rbxassetid://9126229490", splat = "rbxassetid://9113263647", boing = "rbxassetid://2772396665", stomp = "rbxassetid://9117982785" }
local TEX = { puff = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local WEB = Color3.fromRGB(226, 196, 150) -- (dust tan)
local RED = Color3.fromRGB(196, 132, 74)
local BLUE = Color3.fromRGB(120, 84, 52)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local wEvent = RS:FindFirstChild("KangarooEvent")
if not wEvent then wEvent = Instance.new("RemoteEvent") wEvent.Name = "KangarooEvent" wEvent.Parent = RS end
local function now() return os.clock() end
local active, readyAt, aimOf, acks = {}, {}, {}, {}
local Web = { active = active, readyAt = readyAt, aimOf = aimOf, CFG = CFG, acks = acks }
_G.SOPKangaroo = Web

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
local fxFolder = Workspace:FindFirstChild("KangarooFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "KangarooFX" fxFolder.Parent = Workspace end
local function rayParams(char)
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "SwimmerDashFX", "BerserkerRageFX", "FlashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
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

-- ===== the plan =====
local function ownPillar(char, B, rp)
	local ok, hit = pcall(function() return Workspace:Raycast(B, Vector3.new(0, -9, 0), rp) end)
	if ok and hit then return pillarOf(hit.Instance) end
	return nil
end
-- the swing: from B, dip under the straight line (like a swing), then rise over the target's edge and drop onto the spot
local function swingPath(B, land, topY, dip, over)
	local d = land - B
	local fd = flat(d)
	local u = unitFlat(fd, Vector3.new(0, 0, -1))
	local lowY = math.min(B.Y, land.Y)
	local p1 = B + fd * 0.3 + Vector3.new(0, (land.Y - B.Y) * 0.2 - dip, 0)
	local p2 = B + fd * 0.62 + Vector3.new(0, (land.Y - B.Y) * 0.55 - dip * 0.55, 0)
	local pre = land - u * math.min(9, fd.Magnitude * 0.15)
	local p3 = Vector3.new(pre.X, math.max(topY + over, land.Y + over), pre.Z)
	if p1.Y < lowY - 40 then p1 = Vector3.new(p1.X, lowY - 40, p1.Z) end
	return buildPath({ B, p1, p2, p3, land }, 14)
end
-- the climb: when he is below the top beside the pillar (fell off), the web hauls him straight up past the lip, then over
local function climbPath(B, land, topY, over)
	local fd = flat(land - B)
	local u = unitFlat(fd, Vector3.new(0, 0, -1))
	local upY = math.max(topY, land.Y) + over
	local p1 = Vector3.new(B.X, upY, B.Z) - u * 3
	local pre = land - u * math.min(8, fd.Magnitude * 0.3)
	return buildPath({ B, B:Lerp(p1, 0.5) - u * 2, p1, Vector3.new(pre.X, upY + 2, pre.Z), land }, 12)
end
local function candidates(char, B, dir, own, rp, any)
	local feetY = B.Y - CFG.FEET
	local wl = waterLine()
	local out = {}
	for _, pr in ipairs(pillars()) do
		local m, top = pr.model, pr.top
		if m ~= own and not falling(m) and top.CanCollide then
			local topY = top.Position.Y + top.Size.Y * 0.5
			local d = flat(top.Position - B)
			if topY > wl + 4 and topY - feetY <= (any and CFG.RESCUE_UP or CFG.UP_MAX) and feetY - topY <= CFG.DOWN_MAX and d.Magnitude > 8 then
				local land, gy = landingOn(top, B, rp)
				if land then
					local dl = flat(land - B)
					if any then
						if dl.Magnitude <= CFG.BACK_RANGE then table.insert(out, { m = m, top = top, land = land, gy = gy, topY = topY, dist = dl.Magnitude, score = dl.Magnitude }) end
					else
						local a = math.min(math.deg(math.acos(math.clamp(dl.Unit:Dot(dir), -1, 1))), math.deg(math.acos(math.clamp(d.Unit:Dot(dir), -1, 1))))
						if dl.Magnitude <= CFG.RANGE and a <= CFG.CONE then table.insert(out, { m = m, top = top, land = land, gy = gy, topY = topY, dist = dl.Magnitude, score = a + dl.Magnitude * 0.1 }) end
					end
				end
			end
		end
	end
	table.sort(out, function(a, b) return a.score < b.score end)
	return out
end
local function plan(char, B, dir)
	local rp = rayParams(char)
	local own = ownPillar(char, B, rp)
	local cands = candidates(char, B, dir, own, rp, false)
	local rescue = false
	if #cands == 0 and not own then cands = candidates(char, B, dir, own, rp, true) rescue = true end
	if #cands == 0 then return nil end
	local boxes = obstacles()
	for _, c in ipairs(cands) do
		for _, sh in ipairs({ { -26, 6 }, { -34, 8 }, { -44, 12 }, { -56, 16 } }) do -- (negative dip = a bound UP over the gap)
			local path = swingPath(B, c.land, math.max(c.gy or c.topY, c.topY), sh[1], sh[2])
			if pathClear(path, boxes, c.land, c.m, own) then
				-- where the web sticks: on the top's near edge, between him and the landing spot, a little in
				local anchor = c.land + Vector3.new(0, -CFG.FEET + 0.2, 0) + unitFlat(c.land - B, dir) * 3
				return { land = c.land, dist = c.dist, target = c.m, path = path, anchor = anchor, rescue = rescue }
			end
		end
		for _, over in ipairs({ 6, 12, 20 }) do
			local path = climbPath(B, c.land, math.max(c.gy or c.topY, c.topY), over)
			if pathClear(path, boxes, c.land, c.m, own) then
				local anchor = c.land + Vector3.new(0, -CFG.FEET + 0.2, 0) + unitFlat(c.land - B, dir) * 3
				return { land = c.land, dist = c.dist, target = c.m, path = path, anchor = anchor, rescue = rescue, climb = true }
			end
		end
	end
	return nil
end
Web.plan = plan
Web.candidates, Web.climbPath, Web.swingPath, Web.pathClear, Web.obstacles, Web.ownPillar, Web.rayParams = candidates, climbPath, swingPath, pathClear, obstacles, ownPillar, rayParams

-- ===== look =====
local function anchored(name, size, cf, color, transp, shape, mat)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = mat or Enum.Material.SmoothPlastic p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 120 s.RollOffMinDistance = 10
	s.Parent = parent s:Play() Debris:AddItem(s, 4)
end
local function puff(pos, n, speed, color)
	local a = anchored("WebPuff", Vector3.new(1, 1, 1), CFrame.new(pos), WEB, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.puff e.Color = ColorSequence.new(color or WEB) e.LightEmission = 0.2
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.2) })
	e.Transparency = NumberSequence.new(0.1, 1) e.Lifetime = NumberRange.new(0.35, 0.6) e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 4 e.Parent = a e:Emit(n)
	Debris:AddItem(a, 0.8)
end
-- the strand: a thick white cord with a thin bright core, from a to b
local function setStrand(st, a, b)
	local len = (b - a).Magnitude
	if len < 0.05 then return end
	local cf = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2)
	st.cord.Size = Vector3.new(0.32, 0.32, len) st.cord.CFrame = cf
	st.glow.Size = Vector3.new(0.75, 0.75, len) st.glow.CFrame = cf
end
local function newStrand()
	local st = {}
	st.cord = anchored("WebStrand", Vector3.new(0.32, 0.32, 1), CFrame.new(), WEB, 0, nil, Enum.Material.Neon)
	st.glow = anchored("WebStrandGlow", Vector3.new(0.75, 0.75, 1), CFrame.new(), WEB, 0.7, nil, Enum.Material.SmoothPlastic)
	return st
end
local function dropStrand(st)
	if not st then return end
	for _, p in ipairs({ st.cord, st.glow }) do
		if p and p.Parent then
			TweenService:Create(p, TweenInfo.new(0.25), { Transparency = 1 }):Play()
			Debris:AddItem(p, 0.3)
		end
	end
end
-- a cartoon web splat: a white disc, 8 spokes and two rings of thread, stuck flat on the top; fades after a couple of seconds
local function splat(pos, normal)
	local up = normal or Vector3.new(0, 1, 0)
	local base = CFrame.lookAt(pos, pos + up) * CFrame.Angles(math.rad(90), 0, 0) -- Y axis along the normal
	local parts = {}
	local disc = anchored("WebSplat", Vector3.new(0.12, 2.4, 2.4), base * CFrame.Angles(0, 0, math.rad(90)), WEB, 0.05, Enum.PartType.Cylinder)
	table.insert(parts, disc)
	for k = 0, 7 do
		local a = k * math.pi / 4 + math.random() * 0.2
		local len = 4.6 + math.random() * 1.6
		local cf = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.04, -len / 2)
		table.insert(parts, anchored("WebSpoke", Vector3.new(0.16, 0.08, len), cf, WEB, 0.05))
	end
	for _, r in ipairs({ 1.9, 3.4 }) do
		for k = 0, 7 do
			local a0 = k * math.pi / 4
			local seg = 2 * r * math.sin(math.pi / 8)
			local cf = base * CFrame.Angles(0, a0 + math.pi / 8, 0) * CFrame.new(0, 0.05, -r * math.cos(math.pi / 8))
			table.insert(parts, anchored("WebRing", Vector3.new(seg, 0.07, 0.12), cf, WEB, 0.1))
		end
	end
	for _, p in ipairs(parts) do
		local s = p.Size
		p.Size = s * 0.2
		TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = s }):Play()
		task.delay(2.2, function() if p.Parent then TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play() end end)
		Debris:AddItem(p, 3)
	end
	puff(pos, 10, 10)
end
local function ring(pos, d0, d1, t, color)
	local p = anchored("WebRingFX", Vector3.new(0.25, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, 0.15, Enum.PartType.Cylinder, Enum.Material.Neon)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
local function bodyFX(root)
	local made = {}
	local a0 = Instance.new("Attachment") a0.Name = "WebTrailA" a0.Position = Vector3.new(0, 1.4, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "WebTrailB" a1.Position = Vector3.new(0, -1.6, 0) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "WebTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.45 tr.LightEmission = 0.4
	tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WEB), ColorSequenceKeypoint.new(0.5, RED), ColorSequenceKeypoint.new(1, BLUE) })
	tr.Transparency = NumberSequence.new(0.2, 1) tr.WidthScale = NumberSequence.new(1, 0.2) tr.Parent = root
	local e = Instance.new("ParticleEmitter") e.Name = "WebSpeedLines" e.Texture = TEX.spark e.Color = ColorSequence.new(WEB) e.LightEmission = 0.6
	e.Size = NumberSequence.new(0.4, 0) e.Lifetime = NumberRange.new(0.15, 0.3) e.Rate = 50 e.Speed = NumberRange.new(2, 5) e.SpreadAngle = Vector2.new(180, 180) e.Parent = root
	for _, x in ipairs({ a0, a1, tr, e }) do table.insert(made, x) end
	return made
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
local function handPos(char, root)
	local arm = char:FindFirstChild("Right Arm")
	if arm and arm:IsA("BasePart") then return (arm.CFrame * CFrame.new(0, -arm.Size.Y * 0.5, 0)).Position end
	return root.Position + Vector3.new(0, 1.5, 0)
end

-- ===== the zip =====
local function release(r)
	if r.released then return end
	r.released = true
	for _, k in ipairs({ "ap", "ao", "att" }) do if r[k] then pcall(function() r[k]:Destroy() end) r[k] = nil end end
	for _, x in ipairs(r.fx or {}) do pcall(function() x:Destroy() end) end
	r.fx = {}
	dropStrand(r.strand) r.strand = nil
	for _, k in ipairs({ "anim", "anim2" }) do if r[k] then pcall(function() r[k]:Stop(0.12) end) r[k] = nil end end
	if r.hum and r.hum.Parent then pcall(function() r.hum.AutoRotate = true end) end
	if r.root and r.root.Parent and r.char.Parent and r.player.Parent then pcall(function() r.root:SetNetworkOwner(r.player) end) end
	if r.char and r.char.Parent then r.char:SetAttribute("RooBound", nil) end
	-- Nov 10 super jump: the launch, the air speed and the trail end with the jump (land, death, round end, freeze, morph, leave)
	if r.bv then pcall(function() r.bv:Destroy() end) r.bv = nil end
	if r.jump and r.player and r.player.Parent then
		if acks[r.player] == r then acks[r.player] = nil end
		if not r.landed then pcall(function() wEvent:FireClient(r.player, "superjumpstop", r.player) end) end -- cut short: his client drops its lift
	end
	if r.airMod then r.airMod = nil if CombatUtil and r.hum then pcall(CombatUtil.clearMod, r.hum, "roo_air") end end
	if r.char and r.char.Parent then r.char:SetAttribute("RooJump", nil) end
end
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	release(r)
end
Web.stop = stop
local function still(r)
	return active[r.player] == r and not r.released and alive(r.player, r.char) ~= nil and not frozen(r.char)
		and r.player:GetAttribute("InRound") == true and not r.player:GetAttribute("RoundFrozen") and KitManager:getKitName(r.player) == KIT
end
local function doZip(player, r, dir, p)
	local root, hum, char = r.root, r.hum, r.char
	local B = root.Position
	local face = CFrame.lookAt(Vector3.new(), dir)
	r.ao.CFrame = face
	-- the crouch: a squash, a puff of dust under his feet and the spring sound
	soundAt(root, SND.boing, 1.0, 0.85)
	pcall(function() wEvent:FireAllClients("crouch", player, B) end)
	local g0 = B - Vector3.new(0, CFG.FEET - 0.1, 0)
	ring(g0, 2, 14, 0.3, WEB)
	puff(g0 + Vector3.new(0, 0.4, 0), 14, 12)
	local t0 = now()
	while now() - t0 < 0.14 do if not still(r) then return end r.ap.Position = B - Vector3.new(0, 0.6 * (now() - t0) / 0.14, 0) task.wait() end
	-- the yank
	for _, x in ipairs(bodyFX(root)) do table.insert(r.fx, x) end
	pcall(function() wEvent:FireAllClients("zip", player, B, p.land) end)
	local path = p.path
	local T = math.clamp(path.total / CFG.ZIP_SPEED, CFG.T_MIN, CFG.T_MAX)
	local tStart = now()
	local flipped = false
	while true do
		if not still(r) then return end
		local u = math.clamp((now() - tStart) / T, 0, 1)
		local e = u < 0.5 and 2 * u * u or 1 - (-2 * u + 2) ^ 2 / 2 -- ease in-out: slow start, whip through the bottom, ease onto the top
		e = 0.75 * e + 0.25 * u
		local pos = pathAt(path, e * path.total)
		r.ap.Position = pos
		-- the last third: a front flip over the edge, the web lets go
		if u > 0.4 and u < 0.75 then
			local f = math.clamp((u - 0.4) / 0.35, 0, 1)
			r.ao.CFrame = face * CFrame.Angles(-math.pi * 2 * (f * f * (3 - 2 * f)), 0, 0) -- a front flip at the top of the bound
		elseif false then
			if not flipped then flipped = true end
			local f = math.clamp((u - 0.68) / 0.3, 0, 1)
			r.ao.CFrame = face * CFrame.Angles(-math.pi * 2 * (f * f * (3 - 2 * f)), 0, 0)
		else
			r.ao.CFrame = face
		end
		if u >= 1 then break end
		task.wait()
	end
	local L = p.land
	r.ap.Position = L
	r.ao.CFrame = face
	local t1 = now()
	while now() - t1 < 0.2 and (root.Position - L).Magnitude > 1 do task.wait() if not still(r) then return end end
	pcall(function()
		if (root.Position - L).Magnitude > 1 then root.CFrame = CFrame.new(L) * face end
		root.AssemblyLinearVelocity = Vector3.new() root.AssemblyAngularVelocity = Vector3.new()
	end)
	-- held still on the spot for a beat so he doesn't skid off (the Phoenix v435 lesson), then handed back
	local t2 = now()
	while now() - t2 < 0.12 do if not still(r) then return end r.ap.Position = L task.wait() end
	release(r)
	active[player] = nil
	local g = L - Vector3.new(0, CFG.FEET - 0.1, 0)
	-- the STOMP: two dust shockwaves, a ring of dust, ground cracks, rocks kicked up, a thud
	ring(g, 3, 34, 0.45, WEB)
	task.delay(0.07, function() ring(g + Vector3.new(0, 0.1, 0), 2, 20, 0.4, RED) end)
	puff(g + Vector3.new(0, 0.6, 0), 30, 22)
	for i = 1, 6 do
		local a = math.rad(i * 60 + math.random(-12, 12))
		local len = 5 + math.random() * 4
		local mid = g + Vector3.new(math.cos(a), 0, math.sin(a)) * (len * 0.5 + 1) + Vector3.new(0, 0.06, 0)
		local c = anchored("RooCrack", Vector3.new(len, 0.12, 0.45), CFrame.lookAt(mid, mid + Vector3.new(-math.sin(a), 0, math.cos(a))) * CFrame.Angles(0, math.rad(90), 0), BLUE, 0.1, nil, Enum.Material.Slate)
		TweenService:Create(c, TweenInfo.new(1.4, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
		Debris:AddItem(c, 1.5)
	end
	for i = 1, 8 do
		local rock = Instance.new("Part") rock.Name = "RooRock" rock.Size = Vector3.new(0.6, 0.5, 0.6) * (0.7 + math.random() * 0.8)
		rock.Material = Enum.Material.Slate rock.Color = BLUE rock.CanCollide = false rock.CanQuery = false rock.CanTouch = false rock.CastShadow = false rock.Massless = true
		rock.CFrame = CFrame.new(g + Vector3.new(0, 0.6, 0)) rock.Parent = fxFolder
		local a = math.rad(i * 45 + math.random(0, 20))
		rock.AssemblyLinearVelocity = Vector3.new(math.cos(a) * 18, 26 + math.random() * 10, math.sin(a) * 18)
		pcall(function() rock:SetNetworkOwner(nil) end)
		Debris:AddItem(rock, 1.2)
	end
	soundAt(root, SND.boing, 0.8, 1.2)
	soundAt(root, SND.stomp, 1.0, 0.6)
	pcall(function() wEvent:FireAllClients("land", player, L) end)
	for _, m in ipairs(fighters(char)) do
		local mr = m:FindFirstChild("HumanoidRootPart") local mh = m:FindFirstChildOfClass("Humanoid")
		if mr and mh and mh.Health > 0 and not frozen(m) and (mr.Position - L).Magnitude <= CFG.BUMP_R then
			if push(mr, unitFlat(mr.Position - L, dir), CFG.BUMP_POWER, CFG.BUMP_LIFT, char) then r.hits = (r.hits or 0) + 1 puff(mr.Position, 6, 8) end
		end
	end
	return true
end
-- ===== Nov 10 2026: the SUPER JUMP (task 97204762) =====
local function ceilingY()
	local arena = Workspace:FindFirstChild("Arena")
	local b = arena and arena:FindFirstChild("ArenaBarrier")
	local c = b and b:FindFirstChild("Ceiling")
	if c and c:IsA("BasePart") then return c.Position.Y - c.Size.Y * 0.5 end
	return CFG.CEIL_Y
end
-- the launch speed from this height: the full jump unless its top would come within CEIL_MARGIN of the ceiling
local function jumpSpeed(fromY)
	local g = math.max(Workspace.Gravity, 1)
	local function apexOf(v) return v * CFG.PUSH_T + v * v / (2 * g) end
	local v = CFG.JUMP_V
	local room = ceilingY() - CFG.CEIL_MARGIN - fromY
	if apexOf(v) > room then
		-- solve v*T + v^2/2g = room for v
		local a, b, c = 1 / (2 * g), CFG.PUSH_T, -math.max(room, 8)
		v = (-b + math.sqrt(b * b - 4 * a * c)) / (2 * a)
	end
	return v, apexOf(v)
end
Web.ceilingY, Web.jumpSpeed = ceilingY, jumpSpeed
local function switchOn(name) local v = RS:FindFirstChild(name) return not (v and v:IsA("BoolValue") and v.Value == false) end
-- the STOMP where he lands (same look and numbers as the Kangaroo Bound landing)
local function stompAt(player, r, L, dir)
	local char = r.char
	local g = L - Vector3.new(0, CFG.FEET - 0.1, 0)
	ring(g, 3, 34, 0.45, WEB)
	task.delay(0.07, function() ring(g + Vector3.new(0, 0.1, 0), 2, 20, 0.4, RED) end)
	puff(g + Vector3.new(0, 0.6, 0), 24, 22)
	for i = 1, 6 do
		local a = math.rad(i * 60 + math.random(-12, 12))
		local len = 5 + math.random() * 4
		local mid = g + Vector3.new(math.cos(a), 0, math.sin(a)) * (len * 0.5 + 1) + Vector3.new(0, 0.06, 0)
		local c = anchored("RooCrack", Vector3.new(len, 0.12, 0.45), CFrame.lookAt(mid, mid + Vector3.new(-math.sin(a), 0, math.cos(a))) * CFrame.Angles(0, math.rad(90), 0), BLUE, 0.1, nil, Enum.Material.Slate)
		TweenService:Create(c, TweenInfo.new(1.4, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
		Debris:AddItem(c, 1.5)
	end
	soundAt(r.root, SND.boing, 0.8, 1.2)
	soundAt(r.root, SND.stomp, 1.0, 0.6)
	pcall(function() wEvent:FireAllClients("land", player, L) end)
	for _, m in ipairs(fighters(char)) do
		local mr = m:FindFirstChild("HumanoidRootPart") local mh = m:FindFirstChildOfClass("Humanoid")
		if mr and mh and mh.Health > 0 and not frozen(m) and (mr.Position - L).Magnitude <= CFG.BUMP_R then
			if push(mr, unitFlat(mr.Position - L, dir), CFG.BUMP_POWER, CFG.BUMP_LIFT, char) then r.hits = (r.hits or 0) + 1 puff(mr.Position, 6, 8) end
		end
	end
end
Web.stompAt = stompAt
local function doSuperJump(player, r)
	local root, hum, char = r.root, r.hum, r.char
	local B = root.Position
	local vy, apex = jumpSpeed(B.Y)
	r.vy, r.apex, r.fromY, r.ceilY = vy, apex, B.Y, ceilingY()
	local rp = rayParams(char)
	local okG, hitG = pcall(function() return Workspace:Raycast(B, Vector3.new(0, -(CFG.FEET + 1.6), 0), rp) end)
	r.fromGround = okG and hitG ~= nil
	char:SetAttribute("RooJump", true)
	-- the launch: the spring sound, a dust ring + puff under his feet (only if he jumped off something)
	soundAt(root, SND.boing, 1.0, 0.85)
	pcall(function() wEvent:FireAllClients("crouch", player, B) end)
	if r.fromGround then
		local g0 = B - Vector3.new(0, CFG.FEET - 0.1, 0)
		ring(g0, 2, 16, 0.32, WEB)
		puff(g0 + Vector3.new(0, 0.4, 0), 12, 14)
	end
	-- straight up only (MaxForce on Y): left/right stays his own steering.
	-- Real client R1 (Nov 10): a 0.1 s BodyVelocity made on the SERVER never moved him (his own client owns his body and got the
	-- create + destroy in the same frame). Now HIS client makes the lift itself (0.4 s at vy, KangarooClient "superjump") and says
	-- "jumped"; only when that answer doesn't come within ACK_WAIT does the server push him (same 0.4 s lift) as a fallback.
	r.ack = false
	acks[player] = r
	local okC = pcall(function() wEvent:FireClient(player, "superjump", player, vy, CFG.PUSH_T) end)
	task.delay(okC and CFG.ACK_WAIT or 0, function()
		if r.ack or r.released or not root.Parent then return end
		r.fallback = true
		local bv = Instance.new("BodyVelocity") bv.Name = "RooJumpBV" bv.Velocity = Vector3.new(0, vy, 0) bv.MaxForce = Vector3.new(0, 1e6, 0) bv.P = 1e4 bv.Parent = root
		r.bv = bv
		Debris:AddItem(bv, CFG.PUSH_T)
	end)
	if CombatUtil and pcall(CombatUtil.setMod, hum, "roo_air", { mult = CFG.AIR_MULT }, CFG.MAX_AIR) then r.airMod = true end
	for _, x in ipairs(bodyFX(root)) do table.insert(r.fx, x) end
	pcall(function() wEvent:FireAllClients("zip", player, B, B + Vector3.new(0, apex, 0)) end)
	local tStart = now()
	r.topY = B.Y
	while true do
		task.wait(0.05)
		if not still(r) then return false end
		local t = now() - tStart
		if root.Position.Y > r.topY then r.topY = root.Position.Y end
		if t > CFG.MAX_AIR then return false end
		if root.Position.Y < waterLine() + 1 then return false end
		-- landed = falling/still AND (he really went up first, or long enough that the lift clearly never came)
		if t > CFG.MIN_AIR and root.AssemblyLinearVelocity.Y < 4 and (r.topY > r.fromY + CFG.RISE_MIN or t > CFG.ACK_WAIT + CFG.PUSH_T + 0.6) then
			local ok, hit = pcall(function() return Workspace:Raycast(root.Position, Vector3.new(0, -(CFG.FEET + 1.6), 0), rp) end)
			if ok and hit then r.landAt = Vector3.new(root.Position.X, hit.Position.Y + CFG.FEET, root.Position.Z) break end
		end
	end
	r.airTime = now() - tStart
	r.landed = true
	release(r)
	active[player] = nil
	if switchOn("KangarooStomp") then
		stompAt(player, r, r.landAt, unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1)))
	else
		pcall(function() wEvent:FireAllClients("land", player, r.landAt) end)
	end
	return true
end
Web.doSuperJump = doSuperJump
local function pressJump(player, char, root, hum)
	readyAt[player] = now() + CFG.COOLDOWN
	sendCooldown(player, CFG.COOLDOWN)
	local r = { player = player, char = char, root = root, hum = hum, fx = {}, jump = true }
	active[player] = r
	local ok, err = pcall(doSuperJump, player, r)
	if not ok then warn("[KangarooServer] super jump: " .. tostring(err)) end
	if active[player] == r then stop(player, "end") end
	release(r)
	Web.last = r
end
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) or active[player] then return end
	if (readyAt[player] or 0) > now() then return end
	if switchOn("KangarooSuperJump") then return pressJump(player, char, root, hum) end -- Nov 10: the plain super jump (above)
	local a = aimOf[player]
	local dir = (a and now() - a.t <= CFG.AIM_FRESH) and a.v or unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
	local p = plan(char, root.Position, dir)
	if not p then fail(player, "No pillar to jump to!") return end
	dir = unitFlat(p.land - root.Position, dir)
	Web.lastPlan = p
	readyAt[player] = now() + CFG.COOLDOWN
	sendCooldown(player, CFG.COOLDOWN) -- v498 (the owner 9:57 AM Oct 25, bug 2): the button counts the seconds down (was "BOUND" for the whole cooldown)
	local r = { player = player, char = char, root = root, hum = hum, fx = {} }
	local att = Instance.new("Attachment") att.Name = "RooAtt" att.Parent = root
	local ap = Instance.new("AlignPosition") ap.Name = "RooAP" ap.Mode = Enum.PositionAlignmentMode.OneAttachment ap.Attachment0 = att ap.RigidityEnabled = true ap.Position = root.Position ap.Parent = root
	local ao = Instance.new("AlignOrientation") ao.Name = "RooAO" ao.Mode = Enum.OrientationAlignmentMode.OneAttachment ao.Attachment0 = att ao.RigidityEnabled = true ao.CFrame = root.CFrame - root.Position ao.Parent = root
	r.att, r.ap, r.ao = att, ap, ao
	pcall(function() root:SetNetworkOwner(nil) end)
	hum.AutoRotate = false
	char:SetAttribute("RooBound", true)
	active[player] = r
	local ok, err = pcall(doZip, player, r, dir, p)
	if not ok then warn("[KangarooServer] zip: " .. tostring(err)) readyAt[player] = nil fail(player, "Bound failed, try again!") end -- v572 (Gritz): refund if the bound errors
	if active[player] == r then stop(player, "end") end
	release(r)
	Web.last = r
end
Web.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "KangarooBound", 8, 1) then return end -- (assistant, Oct 31 sweep) same limit as Flash / Swimmer
		task.spawn(press, player)
	end)
end
wEvent.OnServerEvent:Connect(function(player, what, v)
	if what == "jumped" then
		local r = acks[player]
		if r and not r.released then
			r.ack = true r.ackAt = now()
			if r.bv then pcall(function() r.bv:Destroy() end) r.bv = nil r.lateAck = true end -- his own lift came late: drop the fallback so it isn't doubled
		end
		acks[player] = nil
		return
	end
	if what == "aim" and typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z and math.abs(v.X) <= 2 and math.abs(v.Z) <= 2 then -- (assistant, Nov 10 code health) inf/huge aim rejected, same as Builderman/Web Shooter (the client sends the camera LookVector, |x|,|z| <= 1)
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
Players.PlayerRemoving:Connect(function(player) stop(player, "left") readyAt[player] = nil aimOf[player] = nil acks[player] = nil end)
print("[KangarooServer] Ready")
