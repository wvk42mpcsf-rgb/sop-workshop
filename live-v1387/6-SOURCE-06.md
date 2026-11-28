# v1387 source pack 06

Dated Nov 28, 2026 reference, exported Nov 28. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0074-part-1

Path: `ReplicatedStorage/ItemSystem/WorldAimPlans.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `3067857e725c4970c35925f69fb8c48c5f0270184f5fc57b85200af8c82b3f46`.

````lua
-- Read-only presentation mirrors of existing planners. No input, damage, remote or movement writes.
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local RS=game:GetService("ReplicatedStorage")
local Defs=require(RS:WaitForChild("KitAbilities"))
local M={}
local function now() return os.clock() end
local function Builderman()
local DEF=Defs['Builderman'] or {}
local CFG = { COOLDOWN = DEF.cooldown or 16, RANGE = 110, CONE = 30, WIDE_CONE = 60, WIDTH = 6, PLANK = 2, GAP = 0.25, THICK = 0.6, BUILD_DT = 0.028,
	LIFE = 7, WARN = 1.5, SHORT_LIFE = 5, LEDGE = 22, PAD = 12, INSET = 4, AIM_FRESH = 1.5, WATER_Y = -1 }
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom", true)
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end end
	return t
end
local function falling(m) return m and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena) and inst or nil
end
local function rayParams(char)
	local ex = {} local folder=Workspace:FindFirstChild("BuilderBridges") if folder then table.insert(ex,folder) end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "FlashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	return rp
end
-- the plan: the target pillar (aim cone), the bridge start (his own edge along the line) and end (INSET inside the far edge)
local function plan(char, pos, aim)
	local rp = rayParams(char)
	local g = Workspace:Raycast(pos, Vector3.new(0, -8, 0), rp)
	local own = g and pillarOf(g.Instance) or nil
	local feetY = g and g.Position.Y or (pos.Y - 3)
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return nil end
	local best, bestS
	-- the aimed pillar inside the cone; nothing there -> the pillar nearest his look inside a wider cone (so a bridge, not a
	-- ledge out to sea, whenever he faces roughly toward any pillar)
	for _, cone in ipairs({ CFG.CONE, CFG.WIDE_CONE }) do
		for _, m in ipairs(arena:GetChildren()) do
			if m:IsA("Model") and m.Name ~= "WaterController" and m ~= own and not falling(m) then
				local t = pillarTop(m)
				if t and t.Size.X > 20 then
					local d = flat(t.Position - pos)
					local ang = math.deg(math.acos(math.clamp(d.Unit:Dot(aim), -1, 1)))
					local topY = t.Position.Y + t.Size.Y / 2
					if ang <= cone and d.Magnitude <= CFG.RANGE + math.min(t.Size.X, t.Size.Z) / 2 and topY > CFG.WATER_Y + 4 then
						local s = ang + d.Magnitude * 0.1
						if not bestS or s < bestS then best, bestS = { m = m, t = t, topY = topY }, s end
					end
				end
			end
		end
		if best then break end
	end
	if not best then return nil, own, g end
	local dir = unitFlat(best.t.Position - pos, aim)
	-- walk from him toward the target: the last ground point on his side, the first ground point on the far side
	local startP, endP
	local lastOwn
	for d = 0, CFG.RANGE + 30, 1 do
		local p = pos + dir * d
		local hit = Workspace:Raycast(Vector3.new(p.X, math.max(feetY, best.topY) + 6, p.Z), Vector3.new(0, -30, 0), rp)
		local m = hit and pillarOf(hit.Instance)
		if not startP then
			if m ~= nil and m ~= best.m and math.abs(hit.Position.Y - feetY) < 3 then lastOwn = hit.Position
			elseif lastOwn then startP = lastOwn end
		elseif m == best.m and hit and hit.Position.Y > best.topY - 1.2 then
			-- on the flat top now (not the capital's flared lip): end INSET studs further in, at the top's real height there
			local e = hit.Position + dir * CFG.INSET
			local h2 = Workspace:Raycast(Vector3.new(e.X, best.topY + 8, e.Z), Vector3.new(0, -20, 0), rp)
			endP = (h2 and pillarOf(h2.Instance) == best.m) and h2.Position or e
			break
		end
	end
	if not startP then startP = Vector3.new(pos.X, feetY, pos.Z) end
	if not endP then return nil, own, g end
	local span = flat(endP - startP).Magnitude
	if span < 6 or span > CFG.RANGE + 10 then return nil, own, g end
	return { start = startP - dir * 1.5, finish = endP, dir = dir, target = best.m, span = span }
end
-- the fallbacks: in the air -> a pad under his feet; on a pillar with nothing in the cone -> a ledge out from his edge
local function fallbackPlan(char, pos, aim, own, g, vel)
	local rp = rayParams(char)
	if not g then
		-- he is falling and his own client moves him: put the pad where he will be when it reaches his screen (~0.3 s), not where he was
		local vy = math.min(0, vel and vel.Y or 0)
		local lead = vel and Vector3.new(vel.X, 0, vel.Z) * 0.2 or Vector3.new()
		local feet = pos + lead + Vector3.new(0, math.max(vy * 0.3, -30) - 3.4, 0)
		if feet.Y < CFG.WATER_Y + 2 then return nil end
		return { pad = true, center = feet, dir = aim, life = CFG.SHORT_LIFE }
	end
	local feetY = g.Position.Y
	local edge
	for d = 0, 60, 1 do
		local p = pos + aim * d
		local hit = Workspace:Raycast(Vector3.new(p.X, feetY + 5, p.Z), Vector3.new(0, -12, 0), rp)
		if hit and math.abs(hit.Position.Y - feetY) < 3 then edge = Vector3.new(p.X, hit.Position.Y, p.Z) elseif edge then break end
	end
	if not edge then return nil end
	return { start = edge - aim * 1.5, finish = edge + aim * CFG.LEDGE, dir = aim, span = CFG.LEDGE, ledge = true, life = CFG.SHORT_LIFE }
end
local function bridgePlan(char, pos, aim, vel)
	local p, own, g = plan(char, pos, aim)
	if p then p.life = CFG.LIFE return p end
	return fallbackPlan(char, pos, aim, own, g, vel)
end



return {plan=bridgePlan}
end
local function Phoenix()
local DEF=Defs['Phoenix'] or {}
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
local fxFolder = Workspace:FindFirstChild("PhoenixFX")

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


local function preview(char,root,aim) local g=groundUnder(char,root.Position,rayParams(char),8) return plan(char,root.Position,aim,g and pillarOf(g.Instance) or nil) end

return {plan=preview,flightPath=flightPath,buildPath=buildPath}
end
local function WebShooter()
local DEF=Defs['Web Shooter'] or {}
local CFG = {
	-- v528 WEB SWING (the owner Oct 27: "he should swing around with his white webs BUT his webs can snap if he swings too much")
	SNAP_CD = DEF.cooldown or 6, GAP = 0.3, AIM_FRESH = 1.5, WATER_Y = -1, FEET = 3.0, LAND_INSET = 9,
	CONE = 40, WIDE_CONE = 75, RANGE = 185, MIN_D = 26, -- a target pillar: in a 40 (else 75) degree cone of his aim, 26-185 studs away (v533: 150 -> 185 so the middle pillar reaches the outer ring, 170 away)
	SWING_H = 60, D_FRAC = 0.3, D_MIN = 20, D_MAX = 45, -- the web's anchor: 60 studs up, 30% of the way to the target (20-45 studs ahead)
	FREE_D = 32, FREE_H = 55,                           -- no pillar in his aim: the web sticks 32 ahead / 55 up anyway (a free swing)
	KICK_F = 50, KICK_UP = 40, AIR_KICK = 18,           -- the tug when the web catches (from standing: he leaps off; mid-air: a push)
	ANTI = 0.5,                                         -- while he hangs on the web gravity is halved (the floaty superhero swing)
	FLING_MIN = 45, FLING_MAX = 95, FLY_T = 0.45, FLY_TMAX = 1.2, HANG_MAX = 2.6, VY_MIN = 22, VY_MAX = 140, FREE_FLING_UP = 45,
	STRAIN_BASE = 1 / 4.5, -- v533: one web holds ~4.5 s (was 3.2: a single swing from the middle snapped and dropped him in the sea)
	 STRAIN_SPEED = 1 / 520, CHAIN_STRAIN = 0.3, CARRY_DECAY = 0.25, -- the web gives way at strain 1
	MAX_CHAIN = 6, RESCUE_DROP = 8, RESCUE_R = 175, RESCUE_UP = 26, RESCUE_OUT = 3, WINCH_SPEED = 80, RESCUE_STRAIN = 0.5, AIR_RESCUE_ABOVE = 12,
	SWING_CARRY_T = 1.0, CARRY_SPEED = 95, CARRY_TMIN = 0.55, CARRY_TMAX = 1.4, -- v542: the server finishes every swing/lifesaver along a checked arc (real client: his own physics left him dangling) -- v540: a lifesaver web starts at most half strained
}
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local fxFolder = Workspace:FindFirstChild("WebShooterFX")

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
local function grounded(char, root)
	local ok, hit = pcall(function() return Workspace:Raycast(root.Position, Vector3.new(0, -3.9, 0), rayParams(char)) end)
	return ok and hit ~= nil
end
local function topOf(t) return t.Position.Y + t.Size.Y * 0.5 end
-- studs from pos to the edge of top t along the flat direction dir (0 when already off it)
local function edgeDist(t, pos, dir)
	local lp = t.CFrame:PointToObjectSpace(pos)
	local ld = t.CFrame:VectorToObjectSpace(dir)
	local best = math.huge
	for _, ax in ipairs({ "X", "Z" }) do
		local h, p, d = t.Size[ax] * 0.5, lp[ax], ld[ax]
		if math.abs(p) > h then return 0 end
		if math.abs(d) > 1e-6 then best = math.min(best, ((d > 0 and h or -h) - p) / d) end
	end
	return best == math.huge and 0 or best
end
local function onTop(t, pos, pad)
	local lp = t.CFrame:PointToObjectSpace(pos)
	return math.abs(lp.X) <= t.Size.X * 0.5 + (pad or 0) and math.abs(lp.Z) <= t.Size.Z * 0.5 + (pad or 0)
end
-- where the web goes. mode "swing" (a target pillar), "free" (none in his aim) or "rescue" (he is below the tops)
local function choose(char, pos, aim, force)
	local list = pillars()
	local own, nearest, nd = nil, nil, math.huge
	for _, P in ipairs(list) do
		if onTop(P.top, pos, 1) and pos.Y >= topOf(P.top) - 1 then own = P end
		local d = flat(P.top.Position - pos).Magnitude
		if not pillarFalling(P.model) and d < nd then nearest, nd = P, d end
	end
	-- the lifesaver: falling past a top (not standing on one) -> the nearest standing pillar, reel him up
	-- (v535: force = a web left hanging - any height below the top +1, a wider reach)
	if not own and nearest and nd <= CFG.RESCUE_R * (force and 1.6 or 1) and pos.Y < topOf(nearest.top) - (force and -1 or CFG.RESCUE_DROP) and not grounded(char, char.HumanoidRootPart) then
		local t = nearest.top
		local c = t.Position
		local u = unitFlat(pos - c, Vector3.new(1, 0, 0))
		local half = math.min(t.Size.X, t.Size.Z) * 0.5
		local anchor = Vector3.new(c.X, topOf(t), c.Z) + u * (half + CFG.RESCUE_OUT) + Vector3.new(0, CFG.RESCUE_UP, 0)
		return { mode = "rescue", anchor = anchor, target = nearest, dir = -u }
	end
	local best, bs = nil, math.huge
	for _, P in ipairs(list) do
		if P ~= own and not pillarFalling(P.model) then
			local v = flat(P.top.Position - pos)
			local d = v.Magnitude
			if d >= CFG.MIN_D and d <= CFG.RANGE then
				local ang = math.deg(math.acos(math.clamp(v.Unit:Dot(aim), -1, 1)))
				if ang <= CFG.CONE then
					local sc = ang * 1.5 + d * 0.1
					if sc < bs then best, bs = P, sc end
				end
			end
		end
	end
	if not best then -- v530: nothing in the 40 degree cone: a wider look (75 degrees) before a free swing
		for _, P in ipairs(list) do
			if P ~= own and not pillarFalling(P.model) then
				local v = flat(P.top.Position - pos)
				local d = v.Magnitude
				if d >= CFG.MIN_D and d <= CFG.RANGE then
					local ang = math.deg(math.acos(math.clamp(v.Unit:Dot(aim), -1, 1)))
					if ang <= CFG.WIDE_CONE then
						local sc = ang * 1.5 + d * 0.1
						if sc < bs then best, bs = P, sc end
					end
				end
			end
		end
	end
	if not best and own and not force then -- v540 (real client ws537a on v539: standing on the pink pillar with no pillar in his aim, a
		-- free web went straight up, the leap carried him off his own top and he drowned): standing on a top = the web always goes to
		-- the nearest standing pillar in reach, whatever way he faces; a free swing only happens in the air
		for _, P in ipairs(list) do
			if P ~= own and not pillarFalling(P.model) then
				local d = flat(P.top.Position - pos).Magnitude
				if d >= CFG.MIN_D and d <= CFG.RANGE then
					if d < bs then best, bs = P, d end
				end
			end
		end
	end
	if not best and not own and not force and nearest and nd <= CFG.RESCUE_R * 1.6 and pos.Y < topOf(nearest.top) + CFG.AIR_RESCUE_ABOVE then
		-- v541 (real client ws537a, read frame by frame: he went off the pink top's edge, both tops beside him were closer than MIN_D or
		-- outside his aim, so the press gave a free web into the sky and he hung there until it snapped): in the air near a top's height
		-- with nothing in his aim = the lifesaver reels him onto the nearest standing top instead of a free web
		local t = nearest.top
		local c = t.Position
		local u = unitFlat(pos - c, Vector3.new(1, 0, 0))
		local half = math.min(t.Size.X, t.Size.Z) * 0.5
		local anchor = Vector3.new(c.X, topOf(t), c.Z) + u * (half + CFG.RESCUE_OUT) + Vector3.new(0, CFG.RESCUE_UP, 0)
		return { mode = "rescue", anchor = anchor, target = nearest, dir = -u }
	end
	if best then
		local v = flat(best.top.Position - pos)
		local dir = v.Unit
		local ahead = math.clamp(v.Magnitude * CFG.D_FRAC, CFG.D_MIN, CFG.D_MAX)
		return { mode = "swing", anchor = pos + dir * ahead + Vector3.new(0, CFG.SWING_H, 0), target = best, dir = dir, own = own }
	end
	return { mode = "free", anchor = pos + aim * CFG.FREE_D + Vector3.new(0, CFG.FREE_H, 0), dir = aim, own = own }
end


return {plan=choose}
end
local function Judas()
local DEF=Defs['Judas'] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 14, RANGE = DEF.radius or 115, AIM_CONE = 14, AIM_FRESH = 1.5,
	WINDUP = 0.5, COIN_SPEED = 130, COIN_TMIN = 0.28, COIN_ARC = 0.1, COIN_ARC_MAX = 9, COIN_D = 1.7,
	STAB_DELAY = 0.14, POWER = 58, LIFT = 0.38, PILE = 9, PILE_LIFE = 3,
	STAB_PCT = 0, -- Nov 10 2026 balance (BalanceNov10Config): % the backstab adds to whoever it hits, with NO push (0 = v999)
	DISTS = { 3.5, 3, 2.5, 2, 1.5 }, BEHIND = { 0, 30, -30, 60, -60 }, SIDE = { 90, -90, 120, -120, 150, -150, 180 },
}
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function protected(m) if not m then return false end
 if m:FindFirstChild("SOPShield") or m:GetAttribute("SlothImmune") or m:GetAttribute("BellyFlopAir") or m:GetAttribute("PhantomPhase") then return true end
 local pl=Players:GetPlayerFromCharacter(m) return pl and pl:GetAttribute("SlothImmune") or false end

-- every fighter but him: players in the round (not frozen before GO) and bots
local function targets(char)
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if c and c ~= char and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then
			local r = c:FindFirstChild("HumanoidRootPart") local h = c:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 and not protected(c) and c:GetAttribute("Phased") ~= true then table.insert(out, { model = c, root = r, player = p }) end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, b in ipairs(bots:GetChildren()) do
			local r = b:FindFirstChild("HumanoidRootPart") local h = b:FindFirstChildOfClass("Humanoid")
			if b:IsA("Model") and r and h and h.Health > 0 and not protected(b) then table.insert(out, { model = b, root = r }) end
		end
	end
	return out
end
local function params(char, tmodel)
	local ex = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "Skeletons", "AbilityFX", "JudasFX", "PhoenixFX", "BerserkerRageFX", "SwimmerDashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if tmodel then table.insert(ex, tmodel) end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	return rp
end
local function rotY(v, deg)
	local a = math.rad(deg) local c, s = math.cos(a), math.sin(a)
	return Vector3.new(v.X * c + v.Z * s, 0, -v.X * s + v.Z * c)
end
local function spotBehind(char, troot)
	local rp = params(char, troot.Parent)
	local tpos = troot.Position
	local under = Workspace:Raycast(tpos, Vector3.new(0, -40, 0), rp)
	local refY = under and under.Position.Y or (tpos.Y - 3)
	local lv = troot.CFrame.LookVector
	local back = Vector3.new(-lv.X, 0, -lv.Z)
	if back.Magnitude < 0.05 then back = Vector3.new(0, 0, 1) else back = back.Unit end
	local function try(deg, d)
		local dir = rotY(back, deg)
		if Workspace:Raycast(tpos, dir * d, rp) then return nil end
		local spot = tpos + dir * d
		local hit = Workspace:Raycast(Vector3.new(spot.X, tpos.Y + 2, spot.Z), Vector3.new(0, -14, 0), rp)
		if not hit or hit.Normal.Y < 0.6 or math.abs(hit.Position.Y - refY) > 3 then return nil end
		local o2 = spot + dir * 0.5
		local hit2 = Workspace:Raycast(Vector3.new(o2.X, tpos.Y + 2, o2.Z), Vector3.new(0, -14, 0), rp)
		if not hit2 or math.abs(hit2.Position.Y - hit.Position.Y) > 1 then return nil end
		local p = Vector3.new(spot.X, hit.Position.Y + 3.05, spot.Z)
		return CFrame.lookAt(p, Vector3.new(tpos.X, p.Y, tpos.Z))
	end
	for _, deg in ipairs(CFG.BEHIND) do for _, d in ipairs(CFG.DISTS) do local cf = try(deg, d) if cf then return cf end end end
	for _, deg in ipairs(CFG.SIDE) do for _, d in ipairs({ 2.5, 2, 1.5 }) do local cf = try(deg, d) if cf then return cf end end end
	return nil
end


local function pickAll(char, root, aim)
	local list = targets(char)
	local cands = {}
	for _, t in ipairs(list) do
		local dist = (t.root.Position - root.Position).Magnitude
		if dist <= CFG.RANGE and dist > 1 then
			local score = dist
			if aim and aim.o and aim.d then
				local to = t.root.Position - aim.o
				if to.Magnitude > 1 then
					local a = math.deg(math.acos(math.clamp(to.Unit:Dot(aim.d), -1, 1)))
					if a <= CFG.AIM_CONE then score = a - 1000 end -- anything under the aim comes first
				end
			end
			table.insert(cands, { t = t, score = score })
		end
	end
	table.sort(cands, function(a, b) return a.score < b.score end)
	return cands
end
local function pick(char, root, aim)
	local cands = pickAll(char, root, aim)
	if #cands == 0 then return nil, "No target in range!" end
	for _, c in ipairs(cands) do
		if spotBehind(char, c.t.root) then return c.t end
	end
	return nil, "No safe spot behind them!"
end

return {plan=pick,spotBehind=spotBehind}
end
M.Builderman=Builderman()
M.Phoenix=Phoenix()
M.WebShooter=WebShooter()
M.Judas=Judas()
return M
````

## s0075-part-1

Path: `ReplicatedStorage/KitAbilities.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `f77749064058e96783af2e77bc2ca8d60ec781b298dba22231547e6e356aa0a0`.

````lua
--[[
	KitAbilities — data for each kit's signature ability (shared client + server).
	The server holds the actual activation logic (KitAbilityHandler); this is just the data
	so the client can show the right icon and cooldown.
	Press Q (or tap the ability button) to use your current kit's ability.
--]]
local KitAbilities = {
	-- movement
	-- SOP nextpass (Oct 23 2026, task 1bcaddee): Kangaroo Bound = ServerScriptService.KangarooServer (the old straight-up Super Jump no longer runs)
	Kangaroo = { name = "Super Jump", emoji = "🦘", cooldown = 10, kind = "bound", jumpVelocity = 121, airSpeedMult = 1.5, desc = "Jump super high and stomp where you land" }, -- Nov 10 2026 (task 97204762, the owner 8:27 AM "just a short super high jump ... super simple"): Kangaroo Bound (aimed leap) -> plain Super Jump (KangarooServer; switch RS.KangarooSuperJump)
	-- SOP nextpass (Oct 23 2026): Lightning Dash = ServerScriptService.FlashServer
	Flash    = { name = "Lightning Dash", emoji = "⚡", cooldown = 10, kind = "lightningdash", distance = 52, speed = 120, desc = "Dash across gaps in a flash" }, -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 16 -> 10 (the dash is all she has) -- v918 (the owner Nov 9 12:44 PM: "it's just a dash no cloak", a lil more than 1 pillar gap, no speed after; was v527 Lightning Cloak: invisible 5 s + 1.5x speed)
	Berserker= { name = "Rage",       emoji = "😡", cooldown = 30, kind = "rage", duration = 10, speedMult = 3, jumpMult = 3, knockTaken = 0.5, radius = 11, desc = "Rage for 10 s: 3x speed and jump" }, -- v527 (the owner Oct 27 10:38 PM spec; was roar+leap+slam, 18 s / 4 s); all logic in BerserkerRageServer

	-- evasion / recovery
	-- task 4bf8c332 (Oct 23 2026): Phase Walk = ServerScriptService.PhantomServer (invisible + weightless 4 s, drift across the gap, BOO! on exit); kind "phasewalk" has no KitAbilityHandler entry
	Phantom  = { name = "Vanish", emoji = "👻", cooldown = 16, kind = "phasewalk", duration = 6, boostMult = 1.5, desc = "Vanish for 6 s: 1.5x speed, jump and push" }, -- Nov 10 2026 (task 97204762, the owner 8:27 AM): while invisible her walk speed, jump and the knockback she deals are 1.5x (PhantomServer + ItemHandler.push; switch RS.PhantomBoost); old name "Phase Walk" -> -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): invisible 4 -> 6 s; -- Nov 9 2026 (task 62f92cb9, the owner 1:21 PM "js be invisible nun else"): invisibility ONLY now (no float, speed, immunity or BOO)
	Seraph   = { name = "Angel Flight", emoji = "🪽", cooldown = 12, kind = "glide", duration = 5, meter = 6, desc = "Soar up, fly freely, then float down" }, -- Nov 10 2026 (task deafae32, the owner 10:34 AM): flight v2 (RS.SeraphV2) = passive glide + Q/Y/button flight on a 6 s meter (SeraphFlightCore); cooldown/duration/kind below only apply with the switch off (old 5 s glide) -- -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 15 -> 12, glide 4 -> 5 s
	-- SOP nextpass (Oct 23 2026, task 1bcaddee): Bridge Builder = ServerScriptService.BuildermanServer (the old 4 s shield no longer runs)
	Builderman = { name = "Bridge Builder", emoji = "🔨", cooldown = 12, kind = "bridge", desc = "Build a bridge to the pillar you look at" }, -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 16 -> 12

	-- offensive
	Tank        = { name = "Belly Flop", emoji = "💥", cooldown = 12, kind = "bellyflop", radius = 10, power = 56, range = 100, desc = "Belly flop across the gap and knock players back" }, -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 16 -> 12 -- task 4bf8c332 (Oct 23 2026): reach 28 -> 100 + pillar snap; SOP v350: aimed + big jump, power 70 -> 56 (v347: was Ground Pound); v352: knock radius 18 -> 10 (the owner: fit the gas cloud)
	["Hot Potato"] = { name = "Bomb Pass", emoji = "💣", cooldown = 16, kind = "hotpotato", range = 80, fuse = 8, desc = "Throw a ticking bomb at a nearby player" }, -- SOP Hot Potato blessing (Poke directive #3, Oct 23): was Heat Wave; all logic in HotPotatoServer -- Nov 9 2026 (task 62f92cb9, the owner 1:21 PM "one pillar range"): range 15 -> 65 = reaches the next pillar (edge gap 38, centres 88) but not 2 away (126+) -- Nov 10 2026 (task 97204762, the owner 8:27 AM "a lil bit more range"): 65 -> 80
	Infinity    = { name = "Hollow Singularity", emoji = "🔮", cooldown = 18, kind = "singularity", desc = "Hover and fire a charged knockback orb" }, -- SOP v389 (the owner's spec): was Void Pull; all logic in InfinitySingularityServer / InfinitySingularityConfig

	-- RARE / LEGENDARY / MYTHICAL specials
	-- task 4bf8c332 (Oct 23 2026): cooldown 25 -> 18, sleep 6 -> 5 s, wakes with a YAWN wave (KitAbilityHandler slothYawn: 35 deg cone, 90 studs, shove 36 + drowsy 40% slower 2.5 s)
	Sloth    = { name = "Hibernate", emoji = "🛌", cooldown = 15, kind = "sloth", duration = 5, desc = "Fall asleep and nothing can touch you" }, -- Nov 10 2026 (task 97204762, the owner 8:27 AM "should just be him sleeping, remove the whole yawn"): no yawn (switch RS.SlothNoYawn) -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 18 -> 15 (+ yawn shove 36 -> 44 in KitAbilityHandler)
	-- SOP Judas Betrayal (nextpass, Oct 23 2026): kind "betrayal" = JudasServer (mark, coins, shadow step behind them, backstab); 115 studs reaches the next pillar
	Judas           = { name = "Thirty Pieces", emoji = "💰", cooldown = 11, radius = 115, kind = "betrayal", desc = "Throw a coin that never misses, then teleport behind" }, -- v527 (the owner Oct 27 10:38 PM spec); all logic in JudasServer -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): cooldown 14 -> 11 (his stab no longer shoves, Nov 9)
	-- SOP nextpass (Oct 23 2026): skeletons rise from the ground and BONE LEAP across the gaps to hunt (ServerScriptService.Necromancer)
	Necromancer = { name = "Raise Dead", emoji = "💀", cooldown = 15, kind = "raise", desc = "Raise sword skeletons that hunt your enemies" }, -- NecroV2 (Nov 10): 15 s between raises (was 16)

	-- control
	-- SOP nextpass (Oct 23 2026, task 1bcaddee): Web Zip = ServerScriptService.WebShooterServer (the old click-to-swing grapple no longer runs)
	["Web Shooter"] = { name = "Web Swing", emoji = "🕸️", cooldown = 6, kind = "webswing", range = 150, desc = "Swing across gaps on webs" }, -- v528 (the owner Oct 27 10:38 PM): was Web Zip (cooldown 15, kind webzip); cooldown = the snap regrow; logic in WebShooterServer
	Chronos         = { name = "Temporal Stasis", emoji = "⏳", cooldown = 25, kind = "stasis", desc = "Freeze time for everyone else for 7 s" }, -- SOP v391 (the owner's v2 spec, Oct 21 11:15 PM): global freeze (v397: 7 s, the owner Oct 22 10:12 AM); all logic in TemporalStasisServer / TemporalStasisConfig; v400: the sky hourglass (Poke directive, Oct 22)

	-- SOP Water Dash (the owner 10:16 AM Oct 23: "swimmer can't jump or get above the water ... an ability to dash and kinda swirl in the water
	-- forward then jump up highly"): Swimmer keeps her passive water meter AND gets this button; all logic in SwimmerDashServer
	Swimmer         = { name = "Water Dash", emoji = "🌊", cooldown = 24, kind = "waterdash", desc = "Survive in water and dash out to a pillar" }, -- v522 (was: '... and land on the pillar you're looking at.') v526: cooldown 14 -> 24 (the owner 8:44 PM Oct 27)

	-- SOP Phoenix Dive (nextpass, Oct 23: the owner "give abilities to blessings who don't got any yet"): Phoenix keeps his once-a-round
	-- revive (now a rebirth blast, PassiveKits -> PhoenixServer) AND gets this button; all logic in PhoenixServer
	Phoenix         = { name = "Phoenix Dive", emoji = "🔥", cooldown = 16, kind = "phoenixdive", desc = "Fireball dive to a pillar, revive once a round" },

	-- v(Nov 9 2026, task b298affa; the owner 8:02 AM): CAPS LOCK removed. Her blessing is the passive key caps (ServerScriptService.AirWalk);
	-- the button is DROP KEYS (let the caps go mid-air), LOCKED any other time (ServerScriptService.KeyboardWarriorServer). No cooldown.
	["Keyboard Warrior"] = { name = "DROP KEYS", emoji = "⌨️", kind = "keycapdrop", desc = "Key caps catch you when you fall" }
	-- PASSIVE parts: Keyboard Warrior
	-- (air-walk key caps), Phoenix (one revive per round). (Swimmer's water meter is still passive, see above.)
	-- Their logic lives in their own server modules / handlers, not here.
}

return KitAbilities
````

## s0076-part-1

Path: `ReplicatedStorage/KitAvatarBuilder.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `ece4db52238560095ed43ec5af5721041d7435ce76d8aa78a7204537b31a771e`.

````lua
-- KitAvatarBuilder — welds themed armor onto a normal R6 character (overlay, never replaces).
local KitAvatarDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("KitAvatarDefs"))

-- Kits that use a full MESH avatar (from ServerStorage.KitAvatarMeshes) instead of block armor.
local MESH_KITS = { Kangaroo = true }
local MESH_FOLDER_NAME = "KitAvatarMeshes"

local KitAvatarBuilder = {}

local FOLDER_NAME = "KitAvatarRig"
local BODY = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local function shapeEnum(s)
	if s == "Ball" then return Enum.PartType.Ball end
	if s == "Wedge" then return Enum.PartType.Wedge end
	if s == "Cylinder" then return Enum.PartType.Cylinder end
	return Enum.PartType.Block
end

local function roleColor(pal, role)
	if role == "skin" then return Color3.fromRGB(232, 192, 152) end
	local c = pal[role] or pal.primary or { 120, 120, 130 }
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function makeArmorPart(piece, pal, parentPart, parentFolder, anchor)
	local part = Instance.new("Part")
	part.Name = "KA_" .. piece.p
	part.Shape = shapeEnum(piece.s)
	part.Size = Vector3.new(piece.z[1], piece.z[2], piece.z[3])
	part.Color = roleColor(pal, piece.c)
	part.Material = KitAvatarDefs.Materials[piece.m] or Enum.Material.SmoothPlastic
	part.Anchored = anchor and true or false
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	local cf = parentPart.CFrame * CFrame.new(piece.o[1], piece.o[2], piece.o[3])
	if piece.r then
		cf = cf * CFrame.Angles(math.rad(piece.r[1]), math.rad(piece.r[2]), math.rad(piece.r[3]))
	end
	part.CFrame = cf
	part.Parent = parentFolder
	local w = Instance.new("WeldConstraint")
	w.Part0 = part
	w.Part1 = parentPart
	w.Parent = part
	return part
end

local function buildWings(char, folder, wingType, pal, anchor)
	local torso = char:FindFirstChild("Torso")
	if not torso then return end
	local accent = roleColor(pal, "accent")
	local secondary = roleColor(pal, "secondary")
	local feathers = wingType == "feather"
	local energy = wingType == "energy"
	for side = -1, 1, 2 do
		for i = 1, 4 do
			local part = Instance.new("Part")
			part.Name = "KA_Wing" .. side .. "_" .. i
			part.Size = feathers and Vector3.new(0.25, 1.6, 0.55) or Vector3.new(0.3, 1.4, 0.6)
			part.Color = energy and accent or (feathers and Color3.fromRGB(245, 245, 250) or secondary)
			part.Material = energy and Enum.Material.Neon or Enum.Material.SmoothPlastic
			if energy then part.Transparency = 0.25 end
			part.Anchored = anchor and true or false
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true
			part.CFrame = torso.CFrame
				* CFrame.new(side * (0.9 + i * 0.28), 0.7 + i * 0.22, 0.7)
				* CFrame.Angles(math.rad(-18 - i * 9), 0, math.rad(side * (30 + i * 12)))
			part.Parent = folder
			local w = Instance.new("WeldConstraint")
			w.Part0 = part
			w.Part1 = torso
			w.Parent = part
		end
	end
end

local function buildAura(char, folder, pal, anchor)
	local torso = char:FindFirstChild("Torso")
	if not torso then return end
	local accent = roleColor(pal, "accent")
	for i = 0, 5 do
		local ang = math.rad(i * 60)
		local orb = Instance.new("Part")
		orb.Name = "KA_AuraOrb" .. i
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(0.45, 0.45, 0.45)
		orb.Color = accent
		orb.Material = Enum.Material.Neon
		orb.Transparency = 0.15
		orb.Anchored = anchor and true or false
		orb.CanCollide = false
		orb.CanTouch = false
		orb.CanQuery = false
		orb.Massless = true
		orb.CFrame = torso.CFrame * CFrame.new(math.sin(ang) * 1.9, 1.4, math.cos(ang) * 1.4)
		orb.Parent = folder
		local w = Instance.new("WeldConstraint")
		w.Part0 = orb
		w.Part1 = torso
		w.Parent = orb
	end
end

function KitAvatarBuilder.clear(char)
	local f = char:FindFirstChild(FOLDER_NAME)
	if f then f:Destroy() end
	-- restore any base body part colours changed by build()
	for _, name in ipairs(BODY) do
		local bp = char:FindFirstChild(name)
		if bp and bp:IsA("BasePart") then
			local saved = bp:GetAttribute("KA_OrigColor")
			if typeof(saved) == "Color3" then
				bp.Color = saved
				bp:SetAttribute("KA_OrigColor", nil)
			end
			local savedT = bp:GetAttribute("KA_OrigTrans")
			if typeof(savedT) == "number" then
				bp.Transparency = savedT
				bp:SetAttribute("KA_OrigTrans", nil)
			end
		end
	end
end

-- opts.anchor = true -> static preview on a display rig; otherwise welds to a live character.
function KitAvatarBuilder.build(char, kitName, opts)
	opts = opts or {}
	if not char or not char:FindFirstChild("Torso") then return false end
	KitAvatarBuilder.clear(char)

	-- MESH avatar path (full character mesh split into R6 parts)
	if MESH_KITS[kitName] then
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = char
		local meshes = game:GetService("ServerStorage"):FindFirstChild(MESH_FOLDER_NAME)
		local rig = meshes and meshes:FindFirstChild(kitName .. "_Mesh")
		if rig then
			for _, name in ipairs(BODY) do
				local bp = char:FindFirstChild(name)
				if bp and bp:IsA("BasePart") then
					if bp:GetAttribute("KA_OrigTrans") == nil then bp:SetAttribute("KA_OrigTrans", bp.Transparency) end
					bp.Transparency = 1
				end
			end
			local ok = false
			for _, mp in ipairs(rig:GetChildren()) do
				if mp:IsA("MeshPart") then
					local r6Name = mp:GetAttribute("R6Part")
					local host = r6Name and char:FindFirstChild(r6Name)
					if host and host:IsA("BasePart") then
						local clone = mp:Clone()
						clone.Anchored = opts.anchor and true or false
						clone.CanCollide = false
						clone.CanTouch = false
						clone.CanQuery = false
						clone.Massless = true
						clone.CFrame = host.CFrame * mp.CFrame
						clone.Parent = folder
						local w = Instance.new("WeldConstraint")
						w.Part0 = clone
						w.Part1 = host
						w.Parent = clone
						ok = true
					end
				end
			end
			folder:SetAttribute("KitName", kitName)
			return ok
		end
	end

	local spec = KitAvatarDefs.resolve(kitName)
	local arch = KitAvatarDefs.Archetypes[spec.arch] or KitAvatarDefs.Archetypes.knight
	local pal = spec.pal
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = char
	for _, name in ipairs(BODY) do
		local bp = char:FindFirstChild(name)
		if bp and bp:IsA("BasePart") then
			if bp:GetAttribute("KA_OrigColor") == nil then
				bp:SetAttribute("KA_OrigColor", bp.Color)
			end
			if bp:GetAttribute("KA_OrigTrans") == nil then
				bp:SetAttribute("KA_OrigTrans", bp.Transparency)
			end
			bp.Color = roleColor(pal, "primary")
			bp.Transparency = 1
		end
	end
	for _, piece in ipairs(arch) do
		local parentPart = char:FindFirstChild(piece.p)
		if parentPart and parentPart:IsA("BasePart") then
			makeArmorPart(piece, pal, parentPart, folder, opts.anchor)
		end
	end
	if spec.wings then buildWings(char, folder, spec.wings, pal, opts.anchor) end
	if spec.aura then buildAura(char, folder, pal, opts.anchor) end
	folder:SetAttribute("KitName", kitName)
	return true
end

return KitAvatarBuilder
````

## s0077-part-1

Path: `ReplicatedStorage/KitAvatarDefs.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `69ff04e3ae14ba5568892ba6a10c3f89042e8ebd1c9c7bc4be3318a693f316fc`.

````lua
-- KitAvatarDefs — R6 blessing-avatar skin definitions
-- Armor OVERLAY welded onto the normal R6 character (never replace the model).
-- Kit -> archetype (silhouette) + palette + optional wings/aura.

local Defs = {}

Defs.Materials = {
	metal = Enum.Material.Metal,
	cloth = Enum.Material.Fabric,
	glow  = Enum.Material.Neon,
	gem   = Enum.Material.Glass,
	hide  = Enum.Material.SmoothPlastic,
}

-- piece shorthand: parent, shape, size, offset, colorRole, materialRole, rotationDeg
local function p(parent, shape, size, offset, color, mat, rot)
	return { p=parent, s=shape, z=size, o=offset, c=color, m=mat, r=rot }
end

Defs.Archetypes = {}

-- KNIGHT: heavy plated silhouette
Defs.Archetypes.knight = {
	p("Torso","Block",{2.35,2.05,1.45},{0,0,0},"primary","metal"),
	p("Torso","Block",{1.7,0.45,1.25},{0,1.05,-0.08},"secondary","metal"),
	p("Torso","Block",{2.2,0.38,1.3},{0,-0.95,0},"secondary","metal"),
	p("Torso","Block",{0.65,0.65,0.25},{0,0.35,-0.62},"accent","glow"),
	p("Torso","Block",{1.15,0.95,1.25},{1.45,0.7,0},"secondary","metal"),
	p("Torso","Block",{1.15,0.95,1.25},{-1.45,0.7,0},"secondary","metal"),
	p("Torso","Wedge",{0.7,0.8,0.9},{1.9,1.25,0},"accent","metal"),
	p("Torso","Wedge",{0.7,0.8,0.9},{-1.9,1.25,0},"accent","metal"),
	p("Head","Block",{2.15,1.3,1.35},{0,0.1,0},"primary","metal"),
	p("Head","Block",{1.75,0.38,0.4},{0,0,-0.56},"accent","glow"),
	p("Head","Wedge",{0.45,0.7,1.4},{0,0.75,0},"secondary","metal"),
	p("Left Arm","Block",{1.2,0.95,1.2},{0,0.5,0},"secondary","metal"),
	p("Right Arm","Block",{1.2,0.95,1.2},{0,0.5,0},"secondary","metal"),
	p("Left Arm","Block",{1.15,0.5,1.15},{0,-0.78,0},"primary","metal"),
	p("Right Arm","Block",{1.15,0.5,1.15},{0,-0.78,0},"primary","metal"),
	p("Left Leg","Block",{1.2,1.35,1.2},{0,0.32,0},"primary","metal"),
	p("Right Leg","Block",{1.2,1.35,1.2},{0,0.32,0},"primary","metal"),
	p("Left Leg","Block",{1.2,0.4,1.35},{0,-0.85,-0.05},"secondary","metal"),
	p("Right Leg","Block",{1.2,0.4,1.35},{0,-0.85,-0.05},"secondary","metal"),
}

-- MAGE: robed caster
Defs.Archetypes.mage = {
	p("Torso","Block",{2.2,2.15,1.35},{0,-0.05,0},"primary","cloth"),
	p("Torso","Block",{1.5,2.9,1.2},{0,-1.35,0},"primary","cloth"),
	p("Torso","Block",{2.0,0.5,1.45},{0,1.05,-0.02},"secondary","cloth"),
	p("Torso","Block",{0.55,0.55,0.25},{0,0.45,-0.58},"accent","glow"),
	p("Torso","Block",{2.25,0.3,1.4},{0,-0.55,0},"secondary","cloth"),
	p("Head","Block",{2.2,1.45,1.5},{0,0.15,-0.02},"primary","cloth"),
	p("Head","Block",{1.7,0.55,0.25},{0,-0.02,-0.62},"skin","hide"),
	p("Left Arm","Block",{1.25,1.5,1.25},{0,-0.15,0},"primary","cloth"),
	p("Right Arm","Block",{1.25,1.5,1.25},{0,-0.15,0},"primary","cloth"),
	p("Left Arm","Block",{1.2,0.5,1.2},{0,-0.95,0},"secondary","cloth"),
	p("Right Arm","Block",{1.2,0.5,1.2},{0,-0.95,0},"secondary","cloth"),
	p("Left Leg","Block",{1.15,1.15,1.15},{0,0.4,0},"secondary","cloth"),
	p("Right Leg","Block",{1.15,1.15,1.15},{0,0.4,0},"secondary","cloth"),
}

-- BRUTE: huge shoulders, small head
Defs.Archetypes.brute = {
	p("Torso","Block",{2.6,2.2,1.6},{0,0,0},"primary","metal"),
	p("Torso","Block",{1.9,0.5,1.4},{0,1.15,-0.05},"secondary","metal"),
	p("Torso","Block",{0.7,0.7,0.3},{0,0.35,-0.68},"accent","glow"),
	p("Torso","Block",{1.5,1.1,1.4},{1.75,0.75,0},"primary","metal"),
	p("Torso","Block",{1.5,1.1,1.4},{-1.75,0.75,0},"primary","metal"),
	p("Torso","Wedge",{0.9,1.0,1.0},{2.25,1.35,0},"accent","metal"),
	p("Torso","Wedge",{0.9,1.0,1.0},{-2.25,1.35,0},"accent","metal"),
	p("Head","Block",{1.7,1.05,1.1},{0,0.05,0},"secondary","metal"),
	p("Head","Block",{1.4,0.32,0.35},{0,0,-0.5},"accent","glow"),
	p("Left Arm","Block",{1.45,1.1,1.45},{0,0.45,0},"primary","metal"),
	p("Right Arm","Block",{1.45,1.1,1.45},{0,0.45,0},"primary","metal"),
	p("Left Arm","Block",{1.5,0.75,1.5},{0,-0.8,0},"secondary","metal"),
	p("Right Arm","Block",{1.5,0.75,1.5},{0,-0.8,0},"secondary","metal"),
	p("Left Leg","Block",{1.4,1.4,1.4},{0,0.3,0},"secondary","metal"),
	p("Right Leg","Block",{1.4,1.4,1.4},{0,0.3,0},"secondary","metal"),
}

-- NINJA: slim + scarf
Defs.Archetypes.ninja = {
	p("Torso","Block",{2.1,2.05,1.15},{0,0,0},"primary","cloth"),
	p("Torso","Block",{1.6,2.6,1.05},{0,-1.3,0},"primary","cloth"),
	p("Torso","Block",{2.15,0.35,1.2},{0,-0.55,0},"secondary","cloth"),
	p("Torso","Block",{1.4,0.4,1.25},{0,0.95,-0.02},"secondary","cloth"),
	p("Torso","Block",{1.2,0.7,0.35},{0.5,0.8,0.62},"accent","cloth",{-15,0,0}),
	p("Torso","Block",{0.4,0.4,0.2},{0,0.3,-0.58},"accent","glow"),
	p("Head","Block",{2.05,1.15,1.15},{0,0.05,0},"primary","cloth"),
	p("Head","Block",{1.75,0.32,0.3},{0,-0.02,-0.5},"accent","glow"),
	p("Left Arm","Block",{1.1,1.0,1.1},{0,0.45,0},"primary","cloth"),
	p("Right Arm","Block",{1.1,1.0,1.1},{0,0.45,0},"primary","cloth"),
	p("Left Arm","Block",{1.15,0.45,1.15},{0,-0.78,0},"secondary","cloth"),
	p("Right Arm","Block",{1.15,0.45,1.15},{0,-0.78,0},"secondary","cloth"),
	p("Left Leg","Block",{1.15,1.3,1.15},{0,0.3,0},"primary","cloth"),
	p("Right Leg","Block",{1.15,1.3,1.15},{0,0.3,0},"primary","cloth"),
	p("Left Leg","Block",{1.15,0.35,1.3},{0,-0.85,-0.05},"secondary","cloth"),
	p("Right Leg","Block",{1.15,0.35,1.3},{0,-0.85,-0.05},"secondary","cloth"),
}

-- BEAST: fur tufts, ears, tail
Defs.Archetypes.beast = {
	p("Torso","Block",{2.25,2.05,1.4},{0,0,0},"primary","hide"),
	p("Torso","Block",{1.7,1.5,1.25},{0,0.15,-0.15},"secondary","hide"),
	p("Torso","Block",{1.4,0.4,1.35},{0,1.05,-0.05},"secondary","hide"),
	p("Torso","Block",{0.4,1.6,0.4},{0,0.4,0.85},"primary","hide",{25,0,0}),
	p("Torso","Block",{0.32,0.9,0.32},{0,-0.35,1.2},"accent","hide",{35,0,0}),
	p("Head","Block",{2.1,1.25,1.3},{0,0.1,0},"primary","hide"),
	p("Head","Block",{1.5,0.6,0.6},{0,-0.15,-0.6},"secondary","hide"),
	p("Head","Block",{0.4,0.9,0.35},{0.6,0.7,0},"primary","hide",{0,0,-12}),
	p("Head","Block",{0.4,0.9,0.35},{-0.6,0.7,0},"primary","hide",{0,0,12}),
	p("Left Arm","Block",{1.15,1.1,1.15},{0,0.45,0},"primary","hide"),
	p("Right Arm","Block",{1.15,1.1,1.15},{0,0.45,0},"primary","hide"),
	p("Left Arm","Block",{1.2,0.6,1.2},{0,-0.75,0},"secondary","hide"),
	p("Right Arm","Block",{1.2,0.6,1.2},{0,-0.75,0},"secondary","hide"),
	p("Left Leg","Block",{1.2,1.35,1.2},{0,0.3,0},"primary","hide"),
	p("Right Leg","Block",{1.2,1.35,1.2},{0,0.3,0},"primary","hide"),
	p("Left Leg","Block",{1.25,0.4,1.4},{0,-0.85,-0.08},"secondary","hide"),
	p("Right Leg","Block",{1.25,0.4,1.4},{0,-0.85,-0.08},"secondary","hide"),
}

-- ELEMENTAL: light plate + floating orbs
Defs.Archetypes.elemental = {
	p("Torso","Block",{2.15,2.0,1.25},{0,0,0},"primary","cloth"),
	p("Torso","Block",{1.6,2.6,1.15},{0,-1.3,0},"primary","cloth"),
	p("Torso","Block",{1.7,0.4,1.3},{0,1.0,-0.02},"secondary","metal"),
	p("Torso","Block",{0.6,0.6,0.25},{0,0.4,-0.6},"accent","glow"),
	p("Torso","Ball",{0.5,0.5,0.5},{1.6,0.6,-0.5},"accent","glow"),
	p("Torso","Ball",{0.5,0.5,0.5},{-1.6,0.6,-0.5},"accent","glow"),
	p("Torso","Ball",{0.4,0.4,0.4},{0,1.2,0.7},"accent","glow"),
	p("Head","Block",{2.05,1.2,1.2},{0,0.08,0},"secondary","metal"),
	p("Head","Block",{1.7,0.3,0.35},{0,0,-0.52},"accent","glow"),
	p("Left Arm","Block",{1.15,1.2,1.15},{0,0.35,0},"primary","cloth"),
	p("Right Arm","Block",{1.15,1.2,1.15},{0,0.35,0},"primary","cloth"),
	p("Left Arm","Block",{1.2,0.5,1.2},{0,-0.85,0},"accent","glow"),
	p("Right Arm","Block",{1.2,0.5,1.2},{0,-0.85,0},"accent","glow"),
	p("Left Leg","Block",{1.15,1.3,1.15},{0,0.3,0},"primary","cloth"),
	p("Right Leg","Block",{1.15,1.3,1.15},{0,0.3,0},"primary","cloth"),
}

-- SPECS: kit -> archetype + palette (+ wings / aura). Colours are {r,g,b}.
Defs.Specs = {
	Default = { arch="knight", pal={ primary={120,120,130}, secondary={70,70,80}, accent={200,200,210} } },
	Kangaroo = { arch="beast", pal={ primary={150,110,70}, secondary={90,60,40}, accent={255,200,90} } },
	Flash = { arch="ninja", pal={ primary={235,190,40}, secondary={30,30,40}, accent={255,240,150} } },
	Tank = { arch="brute", pal={ primary={95,115,90}, secondary={50,60,50}, accent={255,120,40} } },
	Swimmer = { arch="elemental", pal={ primary={40,120,200}, secondary={20,60,120}, accent={120,220,255} } },
	["Hot Potato"] = { arch="elemental", pal={ primary={200,80,30}, secondary={120,40,20}, accent={255,180,60} }, aura=true },
	Sloth = { arch="beast", pal={ primary={120,100,90}, secondary={80,70,60}, accent={150,220,150} } },
	Phantom = { arch="mage", pal={ primary={90,90,130}, secondary={50,50,80}, accent={160,220,255} }, aura=true },
	["Web Shooter"] = { arch="ninja", pal={ primary={180,40,50}, secondary={40,40,60}, accent={230,230,240} } },
	Builderman = { arch="knight", pal={ primary={245,195,60}, secondary={60,60,70}, accent={255,120,40} } },
	["Keyboard Warrior"] = { arch="ninja", pal={ primary={30,30,40}, secondary={60,60,80}, accent={0,255,180} } },
	Phoenix = { arch="mage", pal={ primary={220,90,30}, secondary={140,40,20}, accent={255,210,90} }, wings="feather" },
	Judas = { arch="knight", pal={ primary={60,40,80}, secondary={30,20,50}, accent={200,50,60} }, wings="bat" },
	Berserker = { arch="brute", pal={ primary={140,30,30}, secondary={70,20,20}, accent={255,80,40} }, wings="bat" },
	Infinity = { arch="elemental", pal={ primary={30,30,70}, secondary={20,20,50}, accent={150,120,255} }, aura=true },
	Necromancer = { arch="mage", pal={ primary={40,60,50}, secondary={25,35,30}, accent={120,255,150} }, aura=true },
	Seraph = { arch="knight", pal={ primary={245,245,250}, secondary={215,175,60}, accent={120,200,255} }, wings="feather" },
	Chronos = { arch="mage", pal={ primary={40,60,110}, secondary={200,180,90}, accent={120,240,220} }, wings="energy" },
}

-- fallback for any kit not yet given a spec
Defs.FallbackSpec = { arch="knight", pal={ primary={120,120,130}, secondary={70,70,80}, accent={200,200,210} } }

function Defs.resolve(kitName)
	return Defs.Specs[kitName] or Defs.FallbackSpec
end

return Defs
````

## s0078-part-1

Path: `ReplicatedStorage/Net.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5e1435a072758433604fe7f669a7836998204d748ebf26ab6586a887144b46da`.

````lua
local RunService = game:GetService("RunService")

--[=[
	@class Net
	Basic networking module for creating and handling static
	RemoteEvents and RemoteFunctions.
]=]
local Net = {}

--[=[
	Gets a RemoteEvent with the given name.

	On the server, if the RemoteEvent does not exist, then
	it will be created with the given name.

	On the client, if the RemoteEvent does not exist, then
	it will wait until it exists for at least 10 seconds.
	If the RemoteEvent does not exist after 10 seconds, an
	error will be thrown.

	```lua
	local remoteEvent = Net:RemoteEvent("PointsChanged")
	```
]=]
function Net:RemoteEvent(name: string): RemoteEvent
	name = "RE/" .. name
	if RunService:IsServer() then
		local r = script:FindFirstChild(name)
		if not r then
			r = Instance.new("RemoteEvent")
			r.Name = name
			r.Parent = script
		end
		return r
	else
		local r = script:WaitForChild(name, 10)
		if not r then
			error("Failed to find RemoteEvent: " .. name, 2)
		end
		return r
	end
end

--[=[
	Gets an UnreliableRemoteEvent with the given name.

	On the server, if the UnreliableRemoteEvent does not
	exist, then it will be created with the given name.

	On the client, if the UnreliableRemoteEvent does not
	exist, then it will wait until it exists for at least
	10 seconds. If the UnreliableRemoteEvent does not exist
	after 10 seconds, an error will be thrown.

	```lua
	local unreliableRemoteEvent = Net:UnreliableRemoteEvent("PositionChanged")
	```
]=]
function Net:UnreliableRemoteEvent(name: string): UnreliableRemoteEvent
	name = "URE/" .. name
	if RunService:IsServer() then
		local r = script:FindFirstChild(name)
		if not r then
			r = Instance.new("UnreliableRemoteEvent")
			r.Name = name
			r.Parent = script
		end
		return r
	else
		local r = script:WaitForChild(name, 10)
		if not r then
			error("Failed to find UnreliableRemoteEvent: " .. name, 2)
		end
		return r
	end
end

--[=[
	Connects a handler function to the given RemoteEvent.

	```lua
	-- Client
	Net:Connect("PointsChanged", function(points)
		print("Points", points)
	end)

	-- Server
	Net:Connect("SomeEvent", function(player, ...) end)
	```
]=]
function Net:Connect(name: string, handler: (...any) -> ()): RBXScriptConnection
	if RunService:IsServer() then
		return self:RemoteEvent(name).OnServerEvent:Connect(handler)
	else
		return self:RemoteEvent(name).OnClientEvent:Connect(handler)
	end
end

--[=[
	Connects a handler function to the given UnreliableRemoteEvent.

	```lua
	-- Client
	Net:ConnectUnreliable("PositionChanged", function(position)
		print("Position", position)
	end)

	-- Server
	Net:ConnectUnreliable("SomeEvent", function(player, ...) end)
	```
]=]
function Net:ConnectUnreliable(name: string, handler: (...any) -> ()): RBXScriptConnection
	if RunService:IsServer() then
		return self:UnreliableRemoteEvent(name).OnServerEvent:Connect(handler)
	else
		return self:UnreliableRemoteEvent(name).OnClientEvent:Connect(handler)
	end
end

--[=[
	Gets a RemoteFunction with the given name.

	On the server, if the RemoteFunction does not exist, then
	it will be created with the given name.

	On the client, if the RemoteFunction does not exist, then
	it will wait until it exists for at least 10 seconds.
	If the RemoteFunction does not exist after 10 seconds, an
	error will be thrown.

	```lua
	local remoteFunction = Net:RemoteFunction("GetPoints")
	```
]=]
function Net:RemoteFunction(name: string): RemoteFunction
	name = "RF/" .. name
	if RunService:IsServer() then
		local r = script:FindFirstChild(name)
		if not r then
			r = Instance.new("RemoteFunction")
			r.Name = name
			r.Parent = script
		end
		return r
	else
		local r = script:WaitForChild(name, 10)
		if not r then
			error("Failed to find RemoteFunction: " .. name, 2)
		end
		return r
	end
end

--[=[
	@server
	Sets the invocation function for the given RemoteFunction.

	```lua
	Net:Handle("GetPoints", function(player)
		return 10
	end)
	```
]=]
function Net:Handle(name: string, handler: (player: Player, ...any) -> ...any)
	self:RemoteFunction(name).OnServerInvoke = handler
end

--[=[
	@client
	Invokes the RemoteFunction with the given arguments.

	```lua
	local points = Net:Invoke("GetPoints")
	```
]=]
function Net:Invoke(name: string, ...: any): ...any
	return self:RemoteFunction(name):InvokeServer(...)
end

--[=[
	@server
	Destroys all RemoteEvents and RemoteFunctions. This
	should really only be used in testing environments
	and not during runtime.
]=]
function Net:Clean()
	script:ClearAllChildren()
end

return Net
````

## s0079-part-1

Path: `ReplicatedStorage/PanelHud.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `0ca44cce1b790024feb753cbf56586058ddcba1b10d4f3bb8912811ce73130ed`.

````lua
-- PanelHud (Tab, Oct 10 2026, SOP Test v15): the ONE shared "a big panel is open" HUD manager for every panel in the
-- game (shop, battle pass, blessings, items, settings, ...). the owner, Oct 10 12:29 AM: "remove all the gui except the shop
-- one when the shop is open". While any panel is open:
--   * the lobby HUD items in SLIDE (HUD/Icons, HUD/CurrencyContainer, the 3 top-left icons, the Quests tab) slide + fade
--     out over 0.2 s (as the v13 shop did), then
--   * EVERY other enabled ScreenGui in PlayerGui is switched off (RoundUI's banner / timer / players-left / kill feed,
--     CrosshairUI, the hotbar, mobile buttons, ...) except the panels themselves, Roblox's own TouchGui (joystick) and the
--     KEEP list below, and Roblox's player list is closed if it was open;
--   * ScreenGuis that appear while a panel is open are switched off too.
-- Close restores EXACTLY: every item / gui gets the value its own scripts want now (if LobbyHUDVisibility or RoundUI
-- shows / hides something while a panel is open, that is what comes back), and a round start keeps the lobby HUD hidden
-- (RoundUIEvent "RoundStart", the same signal LobbyHUDVisibility uses). Several panels share one hide (ref-counted).
-- Rollback: a view that requires this can go back to its old hider (ShopConfig.UsePanelHud = false for the shop).
-- API:  local hud = PanelHud.new(ownerScreenGui, { reduced = fn })   hud:hide()  hud:show()  hud:isHidden()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local PanelHud = {}
PanelHud.__index = PanelHud
local lobbyHudParked -- v768 (defined below)

-- lobby HUD pieces that slide away (nice motion) before their ScreenGui is switched off
PanelHud.SLIDE = {
	"HUD/Icons", "HUD/CurrencyContainer", "HUD/DailyRewardsButton", "HUD/IndexButton", "HUD/Icon", "QuestsGUI/Container",
}
-- ScreenGuis that are never switched off (Roblox's touch controls, the reward fly-to-counter layer, gamepad hints,
-- chat). Any ScreenGui with the attribute PanelHudKeep = true is kept as well.
PanelHud.KEEP = {
	TouchGui = true, RewardFX = true, DP_GamepadMenuHints = true, Chat = true, BubbleChat = true, Freecam = true,
	DP_Probe = true, DP_ProbeSafe = true,
}
PanelHud.CORE = { "PlayerList" } -- Roblox core guis closed (only if they were open)
PanelHud.DURATION = 0.14

local FADE_PROPS = {
	GuiObject = { "BackgroundTransparency" },
	ImageLabel = { "ImageTransparency" }, ImageButton = { "ImageTransparency" },
	TextLabel = { "TextTransparency", "TextStrokeTransparency" }, TextButton = { "TextTransparency", "TextStrokeTransparency" },
	TextBox = { "TextTransparency", "TextStrokeTransparency" },
	UIStroke = { "Transparency" },
}

-- ===== one shared state for the whole client =====
local S = {
	player = nil, pg = nil, inited = false,
	owners = {},      -- ScreenGui -> true while that panel is open
	panels = {},      -- every ScreenGui that ever registered as a panel (never switched off by another panel)
	hidden = nil,     -- { slides = {...}, guis = {...}, cores = {...} } while any panel is open
	roundHidden = false,
	tweens = {}, token = 0, reduced = function() return false end,
	lastRestored = nil,
}

local function tween(o, props, dur, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(dur or PanelHud.DURATION, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	table.insert(S.tweens, tw)
	return tw
end
local function cancelTweens()
	for _, tw in ipairs(S.tweens) do pcall(function() tw:Cancel() end) end
	S.tweens = {}
end

local function snapshotFade(root)
	local snap = {}
	local function add(o)
		for cls, props in pairs(FADE_PROPS) do
			if o:IsA(cls) then
				for _, p in ipairs(props) do
					local ok, v = pcall(function() return o[p] end)
					if ok and type(v) == "number" and v < 1 then table.insert(snap, { o, p, v }) end
				end
			end
		end
	end
	add(root)
	for _, d in ipairs(root:GetDescendants()) do add(d) end
	return snap
end

local function slideOffset(o, dist)
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local c = o.AbsolutePosition + o.AbsoluteSize / 2
	local dl, dr, dt = c.X, vp.X - c.X, c.Y
	if dt < dl and dt < dr and dt < vp.Y * 0.2 then return UDim2.fromOffset(0, -dist) end
	if dr < dl then return UDim2.fromOffset(dist, 0) end
	return UDim2.fromOffset(-dist, 0)
end

local function resolveChild(path)
	local guiName, child = path:match("^([^/]+)/(.+)$")
	if not guiName then return nil end
	local sg = S.pg:FindFirstChild(guiName)
	if not (sg and sg:IsA("ScreenGui")) then return nil end
	local o = sg
	for part in child:gmatch("[^/]+") do o = o and o:FindFirstChild(part) end
	if o and o:IsA("GuiObject") then return o, sg end
	return nil
end

local function keepGui(sg)
	if S.panels[sg] or S.owners[sg] then return true end
	if PanelHud.KEEP[sg.Name] then return true end
	local ok, v = pcall(function() return sg:GetAttribute("PanelHudKeep") end)
	return ok and v == true
end

-- v768: the lobby HUD stays parked after a panel closes only while a round runs AND this player is in it
-- (the same rule LobbyHUDVisibility uses: InRound players lose the lobby HUD, AFK / lobby players keep it)
lobbyHudParked = function()
	if not S.roundHidden then return false end
	local p = S.player
	if not p then return true end
	if p:GetAttribute("AFKMode") == true then return false end
	return p:GetAttribute("InRound") == true
end

local function init()
	if S.inited then return end
	S.inited = true
	S.player = Players.LocalPlayer
	S.pg = S.player:WaitForChild("PlayerGui")
	local function onRound(action)
		if action == "RoundStart" then
			if not S.player:GetAttribute("AFKMode") then
				S.roundHidden = true
				-- v768 (Tab, Nov 7): wait until the server has marked who is in the round (InRound), then park the HUD
				-- for those players only. A player left in the LOBBY during a round keeps the lobby HUD
				-- (LobbyHUDVisibility only hides it for InRound players), so a panel closed by them must give it back.
				task.delay(0.6, function()
					if not lobbyHudParked() then return end
					-- LobbyHUDVisibility hides every top-level HUD item at round start; never bring them back mid-round
					for _, r in ipairs(S.lastRestored or {}) do
						if r.gui and r.gui.Name == "HUD" and r.obj.Parent == r.gui then r.obj.Visible = false end
					end
					if S.hidden then
						for _, r in ipairs(S.hidden.slides) do if r.gui.Name == "HUD" then r.was = false end end
					end
				end)
			end
		elseif action == "ResetToLobby" or action == "Intermission" then
			S.roundHidden = false
		end
	end
	local ev = ReplicatedStorage:FindFirstChild("RoundUIEvent")
	if ev then ev.OnClientEvent:Connect(onRound)
	else task.spawn(function()
		ev = ReplicatedStorage:WaitForChild("RoundUIEvent", 30)
		if ev then ev.OnClientEvent:Connect(onRound) end
	end) end
	S.player.CharacterAdded:Connect(function() S.roundHidden = false end)
	S.player:GetAttributeChangedSignal("AFKMode"):Connect(function()
		if S.player:GetAttribute("AFKMode") then S.roundHidden = false end
	end)
	-- a ScreenGui that shows up while a panel is open is switched off too (and restored on close)
	S.pg.ChildAdded:Connect(function(c)
		if not S.hidden or not c:IsA("ScreenGui") then return end
		task.defer(function()
			if S.hidden and c.Parent == S.pg then
				local ok = pcall(function() return c.Enabled end)
				if ok then PanelHud._hideGui(c) end
			end
		end)
	end)
end

-- switch one ScreenGui off and keep it off while panels are open (its own scripts' wishes are remembered)
function PanelHud._hideGui(sg)
	local H = S.hidden
	if not H or keepGui(sg) then return end
	for _, r in ipairs(H.guis) do if r.obj == sg then return end end
	local r = { obj = sg, was = sg.Enabled }
	table.insert(H.guis, r)
	r.conn = sg:GetPropertyChangedSignal("Enabled"):Connect(function()
		if S.hidden ~= H or r.dropped then return end
		if keepGui(sg) then return end -- it opened as a panel itself
		if sg.Enabled then
			r.was = true
			sg.Enabled = false
		end
	end)
	if sg.Enabled then sg.Enabled = false end
end

local function hideAll()
	cancelTweens()
	S.token += 1
	local my = S.token
	local H = { slides = {}, guis = {}, cores = {}, chat = {} }
	S.hidden = H
	local instant = S.reduced()
	-- 1) lobby HUD slides away
	local slideGuis = {}
	for _, path in ipairs(PanelHud.SLIDE) do
		local o, sg = resolveChild(path)
		if o and sg and sg.Enabled and not keepGui(sg) and o.Visible then
			-- v769 (Tab, Nov 7, real client: Daily Spin wheel -> CODES -> Shop -> close left the lobby HUD invisible): a panel
			-- that opens while the HUD is still sliding back in from the last close (one panel handing over to another)
			-- used to remember the HUD at its half-way spot with its fade at 1 (fully see-through), and put back exactly
			-- that. Inside that slide-in window the resting position and fade of the last restore are used instead.
			local prev = nil
			for _, q in ipairs(S.lastRestored or {}) do if q.obj == o and q.home then prev = q break end end
			local r = { obj = o, gui = sg, was = true, pos = prev and prev.home or o.Position, fade = prev and prev.fade or snapshotFade(o),
				off = slideOffset(o, math.max(60, o.AbsoluteSize.X * 0.6)), parked = false }
			table.insert(H.slides, r)
			slideGuis[sg] = true
			r.conn = o:GetPropertyChangedSignal("Visible"):Connect(function()
				if S.hidden ~= H or not o.Visible or not r.parked then return end
				r.was = true
				o.Visible = false
			end)
			if instant then
				o.Visible = false
				r.parked = true
			else
				tween(o, { Position = r.pos + r.off }, PanelHud.DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				for _, f in ipairs(r.fade) do tween(f[1], { [f[2]] = 1 }) end
			end
		end
	end
	local function park()
		if my ~= S.token or S.hidden ~= H then return end
		for _, r in ipairs(H.slides) do
			if not r.parked then
				r.obj.Visible = false
				r.obj.Position = r.pos
				for _, f in ipairs(r.fade) do pcall(function() f[1][f[2]] = f[3] end) end
				r.parked = true
			end
		end
		-- 2) every other ScreenGui off (the HUD's own ScreenGui too, once its pieces have slid away)
		for _, c in ipairs(S.pg:GetChildren()) do
			if c:IsA("ScreenGui") then PanelHud._hideGui(c) end
		end
	end
	-- guis that are not sliding go off at once; the sliding ones after their 0.2 s slide
	for _, c in ipairs(S.pg:GetChildren()) do
		if c:IsA("ScreenGui") and not slideGuis[c] then PanelHud._hideGui(c) end
	end
	if instant then park() else task.delay(PanelHud.DURATION + 0.02, park) end
	-- 4) v299 (real client, PC): Roblox's chat window (TextChatService) stays on top of every game GUI and takes the clicks
	-- in its rectangle even when it looks closed/faded: in the Blessings panel the ALL / COMMON / RARE / EPIC chips sat under
	-- it and did nothing. While a panel is open the chat window and its input bar are off; close puts back what was there.
	-- v300 (real-client retest: the chips were dead AGAIN when the player had hidden chat with Roblox's top-bar chat button
	-- before opening the panel: the hidden window kept its click area, and switching only the window's config off didn't free
	-- it). Now, whatever state chat was in: the window + input bar configs go off (each restored to EXACTLY its old value) AND
	-- Roblox's whole chat UI is switched off (CoreGuiType.Chat, which removes the window and its click area entirely; only if
	-- it was on), and close puts the chat back open / hidden the way the player had it ("ChatActive", when Roblox reports it).
	pcall(function()
		local TCS = game:GetService("TextChatService")
		for _, cname in ipairs({ "ChatWindowConfiguration", "ChatInputBarConfiguration" }) do
			local cfg = TCS:FindFirstChildOfClass(cname)
			if cfg then
				table.insert(H.chat, { cfg = cfg, was = cfg.Enabled })
				if cfg.Enabled then cfg.Enabled = false end
			end
		end
	end)
	pcall(function()
		local okA, active = pcall(function() return StarterGui:GetCore("ChatActive") end)
		if okA and type(active) == "boolean" then H.chatActive = active end
		local ok2, on = pcall(function() return StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) end)
		if ok2 and on then
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
			H.chatCore = true
		end
	end)
	-- 3) Roblox's player list
	for _, name in ipairs(PanelHud.CORE) do
		local ok, ct = pcall(function() return Enum.CoreGuiType[name] end)
		if ok and ct then
			local ok2, on = pcall(function() return StarterGui:GetCoreGuiEnabled(ct) end)
			if ok2 and on then
				pcall(function() StarterGui:SetCoreGuiEnabled(ct, false) end)
				table.insert(H.cores, ct)
			end
		end
	end
end

local function showAll()
	local H = S.hidden
	if not H then return end
	S.hidden = nil
	cancelTweens()
	S.token += 1
	local instant = S.reduced()
	for _, ct in ipairs(H.cores) do pcall(function() StarterGui:SetCoreGuiEnabled(ct, true) end) end
	for _, c in ipairs(H.chat or {}) do pcall(function() c.cfg.Enabled = c.was end) end -- v299 / v300: exactly the old value
	if H.chatCore then pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true) end) end -- v300
	if H.chatActive ~= nil then
		local want = H.chatActive
		task.delay(0.15, function() -- v300: after Roblox's chat UI is back on
			if S.hidden == nil then pcall(function() StarterGui:SetCore("ChatActive", want) end) end
		end)
	end
	-- guis first (so the HUD is on again before its pieces slide back in)
	for _, r in ipairs(H.guis) do
		if r.conn then r.conn:Disconnect() r.conn = nil end
		local sg = r.obj
		if sg.Parent and r.was and not r.dropped then
			-- RoundUI etc.: whatever their scripts want now. A popup panel that something enabled meanwhile stays shut.
			sg.Enabled = true
		end
	end
	for _, r in ipairs(H.slides) do
		if r.conn then r.conn:Disconnect() r.conn = nil end
		local o = r.obj
		local home = r.parked and o.Position or r.pos
		r.home = home -- v769: the real resting spot, for a panel that opens again mid slide-in (see hideAll)
		for _, f in ipairs(r.fade) do pcall(function() f[1][f[2]] = f[3] end) end
		local want = r.was
		if r.gui.Name == "HUD" and lobbyHudParked() then want = false end
		if want and o.Parent then
			if instant then
				o.Position = home
				o.Visible = true
			else
				o.Position = home + r.off
				o.Visible = true
				tween(o, { Position = home })
				for _, f in ipairs(r.fade) do
					pcall(function() f[1][f[2]] = 1 end)
					tween(f[1], { [f[2]] = f[3] })
				end
			end
		else
			o.Position = home
			if not want then o.Visible = false end
		end
	end
	S.lastRestored = H.slides
	task.delay(1, function() if S.lastRestored == H.slides then S.lastRestored = nil end end)
end

-- v252 (Tab, lane A, Oct 14): a soft whoosh when a panel opens and a soft pop when it closes (SoundManager PanelOpen /
-- PanelClose, obeys the Settings "UI Sounds" switch). The Shop keeps its own sounds (no PanelHud sound for ShopGui).
local SM_OK, SM = nil, nil
local lastPanelSfx = -1
local function panelSfx(owner, name)
	if owner and owner.Name == "ShopGui" then return end
	local now = os.clock()
	if now - lastPanelSfx < 0.12 then return end -- one sound when one panel swaps for another
	lastPanelSfx = now
	pcall(function()
		if SM_OK == nil then
			local m = ReplicatedStorage:FindFirstChild("SoundManager")
			SM_OK, SM = pcall(require, m)
			if not m then SM_OK = false end
		end
		if SM_OK and SM and SM.playUI then SM:playUI(name, name == "PanelOpen" and 0.32 or 0.3) end
	end)
end

function PanelHud.new(owner, opts)
	init()
	opts = opts or {}
	if opts.reduced then S.reduced = opts.reduced end
	S.panels[owner] = true
	return setmetatable({ owner = owner }, PanelHud)
end

function PanelHud:hide()
	local owner = self.owner
	if S.owners[owner] then return end
	S.owners[owner] = true
	panelSfx(owner, "PanelOpen")
	if S.hidden then
		-- another panel already hid everything: if it had switched this one off, forget that record
		for _, r in ipairs(S.hidden.guis) do if r.obj == owner then r.dropped = true end end
		return
	end
	hideAll()
end

function PanelHud:show()
	local owner = self.owner
	if not S.owners[owner] then return end
	S.owners[owner] = nil
	panelSfx(owner, "PanelClose")
	if next(S.owners) == nil then showAll() end
end

function PanelHud:isHidden() return S.hidden ~= nil end
function PanelHud.state() return S end -- (harness)

return PanelHud
````

## s0080-part-1

Path: `ReplicatedStorage/R11CShared.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `0f0d6fe80b8dfc39c12cac3f12bd1ee1d7734710990ef682015a2478eb758d57`.

````lua
-- R11CShared (Tab, Nov 11 2026, item rehaul helper C). Rules the server AND the client both use, so an aim preview shows exactly
-- what the server will do (the owner's review note: "Swap's preview needs to match who the server will actually let you swap with";
-- the same rule for the Grab Bag here).
local S = {}
S.ATTR_STEAL = "R11CSteal" -- set by the server on every fighter: how many items in their bag can be stolen (0 = shielded / none)
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
S.flat = flat
-- GRAB BAG target: the fighter nearest the aim ray, inside `range`, alive, with something to steal, in sight.
-- cands = { { model, root, alive, steal } ...}; sight(origin, vec) -> true when nothing is in the way
function S.grabPick(origin, dir, range, cands, sight)
	if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.3 then return nil end
	dir = dir.Unit
	local list = {}
	for _, c in ipairs(cands) do
		if c.alive and (c.steal or 0) > 0 and c.root then
			local v = c.root.Position - origin
			local along = v:Dot(dir)
			if along > 2 and along < range then
				local perp = (v - dir * along).Magnitude
				if perp <= 3.5 + along * 0.06 then table.insert(list, { c = c, s = perp / math.max(along, 1) + along * 0.0015, v = v }) end
			end
		end
	end
	table.sort(list, function(a, b) return a.s < b.s end)
	for _, x in ipairs(list) do
		if sight(origin, x.v) then return x.c end
	end
	return nil
end
-- the pillar under a point, from a list of { model, cap, center (top middle), half } (square tops, in the cap's own frame)
function S.onTop(p, pos, slack)
	local lp = p.cap.CFrame:PointToObjectSpace(pos)
	local top = p.cap.Size.Y / 2
	return math.abs(lp.X) <= p.half + (slack or 0) and math.abs(lp.Z) <= p.half + (slack or 0) and lp.Y >= top - 3 and lp.Y <= top + 12
end
function S.pillarsFrom(arena)
	local out = {}
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		local cap = m:IsA("Model") and m:FindFirstChild("capital_geom", true)
		if cap and cap:IsA("BasePart") then
			local cf = cap.CFrame
			table.insert(out, { model = m, cap = cap, center = (cf * CFrame.new(0, cap.Size.Y / 2, 0)).Position, half = math.min(cap.Size.X, cap.Size.Z) / 2 })
		end
	end
	return out
end
-- how far from `pos` to the edge of that pillar's top going along flat direction `d` (square top), or nil when not on it
function S.edgeDist(p, pos, d)
	local lp = p.cap.CFrame:PointToObjectSpace(pos)
	local ld = p.cap.CFrame:VectorToObjectSpace(d)
	local best = math.huge
	for _, ax in ipairs({ "X", "Z" }) do
		local dv = ld[ax]
		if math.abs(dv) > 1e-4 then
			local lim = (dv > 0) and (p.half - lp[ax]) or (p.half + lp[ax])
			best = math.min(best, lim / math.abs(dv))
		end
	end
	return best
end
-- drift step for the wind / ice: never moves a fighter closer than `keep` studs to the edge it is heading for
function S.safeStep(pills, pos, step, keep)
	local d = flat(step)
	local m = d.Magnitude
	if m < 1e-4 then return Vector3.zero end
	local u = d / m
	for _, p in ipairs(pills) do
		if S.onTop(p, pos, 0.5) then
			local e = S.edgeDist(p, pos, u)
			local room = e - keep
			if room <= 0 then return Vector3.zero end
			return u * math.min(m, room)
		end
	end
	return Vector3.zero -- not on a pillar (in the air / in the water): the wind does nothing
end
-- a read-only copy of CombatUtil.isProtected (attributes + the shield ForceField replicate, so a client can ask too):
-- shielded / Super Star / sleeping Sloth / flopping Tank / phasing Phantom fighters are immune to the wind, the ice, the honey and the shuffle
function S.isProtected(model, player)
	if not model then return false end
	if model:FindFirstChild("SOPShield") then return true end
	if model:GetAttribute("SlothImmune") or model:GetAttribute("BellyFlopAir") or model:GetAttribute("PhantomPhase") then return true end
	if player and player:GetAttribute("SlothImmune") then return true end
	return false
end
return S
````

## s0081-part-1

Path: `ReplicatedStorage/SOPActionHUDCore.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `57281851fe4b285f94e18725e2c628fdf0e2ba32357f64bc04bf19101e12ae87`.

````lua
-- SOPActionHUDCore (ReplicatedStorage ModuleScript) - Tab, lane C, Oct 14 2026.
-- The pure rules of the mobile action HUD (no Instances here, so every rule is unit-tested in Lune):
--   * which ICON the context item button shows for the held Tool (data-driven, see actionFor)
--   * where the buttons go around Roblox's jump button on any phone / tablet (layout)
--   * the two-half radial wipe used for the blessing cooldown and the sprint stamina arc (radial)
-- Geometry follows night/GUI-SYSTEM.md 6.13 (BedWars-mobile cluster around the jump button).
local Core = {}

Core.Config = {
	INK = Color3.fromRGB(21, 19, 31),
	DISC = Color3.fromRGB(255, 255, 255),
	PRESS = Color3.fromRGB(255, 243, 176),   -- disc tint while pressed
	SPRINT_ON = Color3.fromRGB(22, 212, 138), -- mint disc while sprint is on
	DISABLED = Color3.fromRGB(220, 225, 236),
	GOLD = Color3.fromRGB(255, 212, 59),
	Stroke = 4, Drop = 4, GlyphScale = 0.62,
	MinGap = 8,           -- px between any two buttons (and the jump button)
	MaxLeftFrac = 0.5,    -- the cluster never reaches into the left half (thumbstick side)
	MinButton = 46,       -- never draw a tap target smaller than this (px; Apple's 44 pt minimum + margin)
	PortraitLeftFrac = 0.3, -- portrait phones: the thumbstick sits low-left, so the cluster may reach further left
	-- centre offsets and sizes in units of the jump button's size j, from the jump button's centre (GUI-SYSTEM 6.13)
	Slots = {
		item     = { dx = -1.15, dy = -0.15, size = 1.00 },
		blessing = { dx = -0.45, dy = -1.15, size = 0.80 },
		sprint   = { dx = -2.05, dy = 0.25, size = 0.66 },
	},
	-- v235: when the main cluster would cover the hotbar (phones with 4+ items), SPRINT moves up beside ITEM instead
	AltSlots = {
		item     = { dx = -1.15, dy = -0.15, size = 1.00 },
		blessing = { dx = -0.45, dy = -1.15, size = 0.80 },
		sprint   = { dx = -1.90, dy = -0.95, size = 0.66 },
	},
	-- v235: smallest phones (iPhone SE) with a full hotbar: the whole cluster lifts above the hotbar line
	TightSlots = {
		item     = { dx = -1.20, dy = -0.85, size = 1.00 },
		blessing = { dx = 0.00, dy = -1.25, size = 0.80 },
		sprint   = { dx = -2.20, dy = -0.90, size = 0.66 },
	},
	-- v254: the arc (see Core.arc). Sizes in units of j; Gap = GapFrac * j clamped to GapMin..GapMax px between neighbours.
	Sizes = { item = 1.00, blessing = 0.80, shiftlock = 0.62, sprint = 0.66 },
	GapFrac = 0.2, GapMin = 12, GapMax = 18, -- (v254 values; v257 uses GapTablet / GapPhone below)
	-- v257 (the owner 9:06 PM Oct 14, 2nd time: "the UIs still are too close together bro reorganize it"): v254 kept 12-18 px
	-- between the button CIRCLES, but the gold rarity ring, the stamina arc and the item's "2" badge stick out past the
	-- circle, so on his iPad the real gaps were 0-6 px. Now every gap is measured edge to edge INCLUDING those (Core.shape)
	-- and is a fixed size that never shrinks: 26 px on tablets, 20 px on phones (min 24 / 18 in the tests).
	GapTablet = 26, GapPhone = 20, TabletMinSide = 500,
	Extra = { item = 2, blessing = 6.5, shiftlock = 3, sprint = 5.5 }, -- px past the circle: disc stroke / rarity ring / stamina arc
	Badge = { x = 0.80, y = 0.20, size = 0.32, stroke = 2.5 }, -- the item's uses badge (scale of the item button)
	-- { ITEM's angle round the jump button (deg, 180 = straight left), SHIFT LOCK on the outer row? }; tried in order
	Variants = { { 182, false }, { 165, false }, { 182, true }, { 165, true }, { 150, true }, { 132, true }, { 150, false }, { 132, false } },
	BaseMin = 64, BaseMax = 104, -- j is clamped to this (Roblox's jump is 70 on phones, 120 on tablets)
}

-- ===== context item icon =====
-- Explicit data wins:  ItemDefs.Items[id].action  >  ItemDefs.Items[id].ui.action  >  Tool attribute "ActionIcon".
-- Then the item's name (a Shield is kind "self" but must show a shield), then its kind, then the generic use glyph.
Core.KindIcon = {
	charge = "act_aim", target = "act_aim", throw = "act_throw", melee = "act_sword", place = "act_place",
	tramp = "act_place", trap = "act_place", tnt = "act_place", pad = "act_place", gust = "act_wind",
	tornado = "act_wind", windsock = "act_wind", windmill = "act_wind", dash = "act_dash", meter = "act_shield",
}
Core.NameIcon = { -- lower-case substrings of the tool / item name, checked in this order
	{ "shield", "act_shield" }, { "hammer", "act_slam" }, { "mallet", "act_slam" }, { "slam", "act_slam" },
	{ "sword", "act_sword" }, { "blade", "act_sword" }, { "katana", "act_sword" }, { "bat", "act_sword" },
	{ "bow", "act_aim" }, { "sling", "act_aim" }, { "blaster", "act_aim" }, { "gun", "act_aim" },
	{ "grapple", "act_grapple" }, { "hook", "act_grapple" }, { "drink", "act_drink" }, { "potion", "act_drink" },
	{ "soda", "act_drink" }, { "blower", "act_wind" }, { "fan", "act_wind" }, { "dash", "act_dash" },
}
Core.Labels = { -- what the icon means, for the PC/console caption and the text fallback (never emoji)
	act_sword = "SWING", act_aim = "AIM", act_shield = "BLOCK", act_throw = "THROW", act_place = "PLACE",
	act_drink = "DRINK", act_dash = "DASH", act_grapple = "HOOK", act_wind = "BLOW", act_slam = "SLAM",
	act_use = "USE", act_blessing = "ABILITY", act_sprint_on = "RUN", act_sprint_off = "RUN",
}

local function attr(tool, k)
	local ok, v = pcall(function() return tool:GetAttribute(k) end)
	return ok and v or nil
end

function Core.defFor(tool, defs)
	if not tool then return nil end
	local id = attr(tool, "ItemId")
	local items = defs and (defs.Items or defs)
	return (id and items and items[id]) or nil, id
end

function Core.actionFor(tool, defs): string?
	if not tool then return nil end
	local def, id = Core.defFor(tool, defs)
	if def then
		if type(def.action) == "string" then return def.action end
		if type(def.ui) == "table" and type(def.ui.action) == "string" then return def.ui.action end
	end
	local a = attr(tool, "ActionIcon")
	if type(a) == "string" and a ~= "" then return a end
	local names = string.lower(tostring(tool.Name or "") .. " " .. tostring(id or "") .. " " .. tostring(def and def.tool or ""))
	for _, pair in ipairs(Core.NameIcon) do
		if string.find(names, pair[1], 1, true) then return pair[2] end
	end
	if def then
		if def.kind == "self" and type(def.anims) == "table" and def.anims.use == "Drink" then return "act_drink" end
		local k = Core.KindIcon[def.kind]
		if k then return k end
	end
	return "act_use"
end

function Core.label(icon) return Core.Labels[icon or ""] or "USE" end

-- remaining uses for the gold badge (nil = unlimited / unknown -> no badge)
function Core.usesFor(tool, defs)
	if not tool then return nil end
	local u = attr(tool, "Uses")
	if type(u) ~= "number" then return nil end
	local def = Core.defFor(tool, defs)
	if def and (def.uses or 0) <= 0 then return nil end -- v286: no-ammo items (uses = 0) never badge, even with a stray Uses attribute
	local max = attr(tool, "MaxUses") or (def and def.uses)
	if type(max) == "number" and max <= 0 then return nil end
	return math.max(0, math.floor(u))
end

-- ===== layout =====
-- vp: Vector2 screen size (local px), safe: {Left,Top,Right,Bottom}, jumpPos/jumpSize: the jump button's rect in the
-- same local space. Returns { item = {x,y,s}, blessing = ..., sprint = ..., k = scale used } where x,y = CENTRE.
local function rect(c) return c.x - c.s / 2, c.y - c.s / 2, c.x + c.s / 2, c.y + c.s / 2 end
Core.rect = rect
local function gapBetween(a, b) -- edge gap between two circles (negative = overlap)
	local dx, dy = a.x - b.x, a.y - b.y
	return math.sqrt(dx * dx + dy * dy) - (a.s + b.s) / 2
end
Core.gap = gapBetween

-- circle vs rect: edge gap in px (negative = overlap)
local function gapRect(c, r)
	local px = math.clamp(c.x, r[1], r[3])
	local py = math.clamp(c.y, r[2], r[4])
	return math.sqrt((c.x - px) ^ 2 + (c.y - py) ^ 2) - c.s / 2
end
Core.gapRect = gapRect

-- avoid (v235, optional): list of rects { x0, y0, x1, y1 } in the same local space (the hotbar) that no button may cover
-- v254 (the owner: "organize all the control UIs together so they don't take up too much space ... BUT they also have space
-- away from each other"): one compact ARC around the jump button, built so every neighbour gap is the SAME (Gap px, 12-18
-- scaled): ITEM left of jump, BLESSING up-left, SHIFT LOCK on top, SPRINT tucked in the notch outside ITEM + BLESSING.
-- If the arc would cover the hotbar / NEXT ITEM pill / water meter or leave the screen, it rotates upward (Variants), then
-- shrinks (k), so it is never worse than before.
local function deg(a) return math.rad(a) end
-- v257: a button's footprint = its disc + whatever is drawn past it (ring / arc / stroke) + the item's badge, as circles
-- relative to the button centre. gapShapes = the smallest edge-to-edge gap between two footprints (negative = overlap).
function Core.shape(name, c)
	local C = Core.Config
	local list = { { dx = 0, dy = 0, r = c.s / 2 + ((C.Extra and C.Extra[name]) or 0) } }
	if name == "item" and C.Badge then
		local B = C.Badge
		table.insert(list, { dx = (B.x - 0.5) * c.s, dy = (B.y - 0.5) * c.s, r = B.size * c.s / 2 + B.stroke })
	end
	return list
end
local function circles(name, c)
	local out = {}
	for _, p in ipairs(Core.shape(name, c)) do table.insert(out, { x = c.x + p.dx, y = c.y + p.dy, r = p.r }) end
	return out
end
Core.circles = circles
local function gapShapes(na, a, nb, b)
	local best = math.huge
	for _, p in ipairs(circles(na, a)) do
		for _, q in ipairs(circles(nb, b)) do
			best = math.min(best, math.sqrt((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2) - p.r - q.r)
		end
	end
	return best
end
Core.gapShapes = gapShapes
local function gapShapeRect(name, c, r)
	local best = math.huge
	for _, p in ipairs(circles(name, c)) do
		local px, py = math.clamp(p.x, r[1], r[3]), math.clamp(p.y, r[2], r[4])
		best = math.min(best, math.sqrt((p.x - px) ^ 2 + (p.y - py) ^ 2) - p.r)
	end
	return best
end
Core.gapShapeRect = gapShapeRect
function Core.gapFor(vp)
	local C = Core.Config
	return (math.min(vp.X, vp.Y) > C.TabletMinSide) and C.GapTablet or C.GapPhone
end
-- v257 arc: ITEM left of the jump button, BLESSING up-left, SHIFT LOCK on top, SPRINT in the notch outside ITEM +
-- BLESSING (or, lockOuter, SHIFT LOCK on the outer row too). Every footprint keeps at least G from every other one.
function Core.arc(jump, j, itemAng, sizes, lockOuter, G)
	local C = Core.Config
	G = G or C.GapTablet
	local rj = jump.s / 2
	local function sz(n) return math.max(C.MinButton, sizes[n] * j) end
	local function at(a, d, s) return { x = jump.x + d * math.cos(deg(a)), y = jump.y - d * math.sin(deg(a)), s = s } end
	local o = { gapPx = G }
	local placed = { { "jump", jump } }
	local function clear(name, c)
		for _, pr in ipairs(placed) do
			if gapShapes(name, c, pr[1], pr[2]) < G - 0.01 then return false end
		end
		return true
	end
	local si, sb, ss, sp = sz("item"), sz("blessing"), sz("shiftlock"), sz("sprint")
	-- ITEM: as close to the jump button as its footprint (badge included) allows
	local d = rj + si / 2
	local c = at(itemAng, d, si)
	for _ = 1, 400 do
		if clear("item", c) then break end
		d += 0.5
		c = at(itemAng, d, si)
	end
	o.item = c
	table.insert(placed, { "item", c })
	-- walk round the ring (upward) until the next button clears everything placed so far by G; the ring radius is the
	-- smallest that clears the jump button
	local a = itemAng
	local function nextOnRing(name, s)
		local dd = rj + s / 2
		while gapShapes(name, at(a, dd, s), "jump", jump) < G do dd += 0.5 end
		for _ = 1, 720 do
			a -= 0.5
			local cc = at(a, dd, s)
			if clear(name, cc) then return cc end
		end
		return at(a, dd, s)
	end
	-- the spot outside two placed buttons A, B (away from the jump button), as close to the jump button as allowed
	local function notch(name, s, A, B, nA, nB)
		local ex = (C.Extra and C.Extra[name]) or 0
		local ra = A.s / 2 + ((C.Extra and C.Extra[nA]) or 0) + s / 2 + ex + G
		local rb = B.s / 2 + ((C.Extra and C.Extra[nB]) or 0) + s / 2 + ex + G
		local dx, dy = B.x - A.x, B.y - A.y
		local dd = math.max(math.sqrt(dx * dx + dy * dy), 1e-3)
		local m = (ra * ra - rb * rb + dd * dd) / (2 * dd)
		local h = math.sqrt(math.max(ra * ra - m * m, 0))
		local mx, my = A.x + m * dx / dd, A.y + m * dy / dd
		local p1 = { x = mx + h * dy / dd, y = my - h * dx / dd, s = s }
		local p2 = { x = mx - h * dy / dd, y = my + h * dx / dd, s = s }
		local function far(p) return (p.x - jump.x) ^ 2 + (p.y - jump.y) ^ 2 end
		local cc = far(p1) >= far(p2) and p1 or p2
		-- (the badge or a third button can still be too close: step straight away from the jump button until clear)
		local ux, uy = cc.x - jump.x, cc.y - jump.y
		local ul = math.max(math.sqrt(ux * ux + uy * uy), 1e-3)
		ux, uy = ux / ul, uy / ul
		for _ = 1, 300 do
			if clear(name, cc) then break end
			cc = { x = cc.x + ux, y = cc.y + uy, s = s }
		end
		return cc
	end
	o.blessing = nextOnRing("blessing", sb)
	table.insert(placed, { "blessing", o.blessing })
	if lockOuter then
		o.sprint = notch("sprint", sp, o.item, o.blessing, "item", "blessing")
		table.insert(placed, { "sprint", o.sprint })
		o.shiftlock = notch("shiftlock", ss, o.blessing, o.sprint, "blessing", "sprint") -- (tight screens: SHIFT LOCK on the outer row, above SPRINT)
	else
		o.shiftlock = nextOnRing("shiftlock", ss) -- SHIFT LOCK on the ring, on top of the jump button
		table.insert(placed, { "shiftlock", o.shiftlock })
		o.sprint = notch("sprint", sp, o.item, o.blessing, "item", "blessing") -- SPRINT: tucked in outside ITEM + BLESSING
	end
	return o
end
Core.Buttons = { "item", "blessing", "shiftlock", "sprint" }
-- smallest edge gap between any two of jump + the 4 buttons, footprints included (what the tests and mockups check)
function Core.minGap(o)
	local names = { "jump", "item", "blessing", "shiftlock", "sprint" }
	local best, pair = math.huge, ""
	for i = 1, #names do
		for k = i + 1, #names do
			local g = gapShapes(names[i], o[names[i]], names[k], o[names[k]])
			if g < best then best, pair = g, names[i] .. "/" .. names[k] end
		end
	end
	return best, pair
end
-- v266: startK (optional) = the player's Settings "Button Size" (Small 0.86 / Normal 1 / Big 1.14). The search starts there
-- and still steps down until every button fits with the same gaps, so Big never overlaps (nil = 1, the old behaviour).
function Core.layout(vp, safe, jumpPos, jumpSize, avoid, startK)
	local C = Core.Config
	safe = safe or { Left = 0, Top = 0, Right = 0, Bottom = 0 }
	local jx, jy = jumpPos.X + jumpSize.X / 2, jumpPos.Y + jumpSize.Y / 2
	local jump = { x = jx, y = jy, s = math.max(jumpSize.X, jumpSize.Y) }
	local j0 = math.clamp(jump.s, C.BaseMin, C.BaseMax)
	local G = Core.gapFor(vp)
	local leftFrac = (vp.Y > vp.X) and C.PortraitLeftFrac or C.MaxLeftFrac
	local minX = math.max(safe.Left + C.MinGap, vp.X * leftFrac)
	local minY = math.max(safe.Top, 0) + C.MinGap
	local maxX = vp.X - (safe.Right or 0) - C.MinGap
	local maxY = vp.Y - (safe.Bottom or 0) - C.MinGap
	avoid = avoid or {}
	local function place(k, v)
		local j = j0 * k
		local out = Core.arc(jump, j, v[1], C.Sizes, v[2], G)
		out.k, out.j, out.jump, out.ang, out.lockOuter = k, j, jump, v[1], v[2]
		return out
	end
	local function fits(o, useAvoid)
		local need = G - 0.01
		for _, name in ipairs(Core.Buttons) do
			for _, p in ipairs(circles(name, o[name])) do
				if p.x - p.r < minX or p.y - p.r < minY or p.x + p.r > maxX or p.y + p.r > maxY then return false end
			end
			if useAvoid ~= false then for _, r in ipairs(avoid) do if gapShapeRect(name, o[name], r) < C.MinGap then return false end end end
		end
		return Core.minGap(o) >= need
	end
	local function search(useAvoid) -- v257: biggest buttons first (any arc shape), then the next size down
		local k0 = math.clamp(tonumber(startK) or 1, 0.66, 1.2)
		-- v266: Big tries 1.14, 1.12 ... 1.02 and then the Normal steps (1.0, 0.98, ...), so Big is never smaller than Normal (0.02 steps: the arc fit is not monotonic)
		local ks, k = {}, k0
		local step = (k0 == 1) and 0.04 or 0.02 -- Normal keeps the v257 steps exactly (same layouts as before)
		while k > 1.0001 do table.insert(ks, k) k -= step end
		k = math.min(k0, 1)
		while k > 0.62 do table.insert(ks, k) k -= step end
		for _, kk in ipairs(ks) do
			for _, v in ipairs(C.Variants) do
				local o = place(kk, v)
				if fits(o, useAvoid) then return o, true end
			end
		end
		return place(0.62, C.Variants[1]), false
	end
	local o, ok = search(true)
	if ok and (o.ang ~= C.Variants[1][1] or o.lockOuter ~= C.Variants[1][2]) then o.alt = true end
	if not ok and #avoid > 0 then o, ok = search(false) end
	-- last resort (tiny or odd screens): keep the scaled cluster, then push each button inside the screen
	if not ok then
		for _, name in ipairs(Core.Buttons) do
			local b = o[name]
			b.x = math.clamp(b.x, minX + b.s / 2, math.max(minX + b.s / 2, maxX - b.s / 2))
			b.y = math.clamp(b.y, minY + b.s / 2, math.max(minY + b.s / 2, maxY - b.s / 2))
		end
	end
	o.fits = fits(o, true)
	o.fitsScreen = fits(o, false)
	o.minGap = Core.minGap(o)
	return o
end
-- ===== radial wipe =====
-- f in [0,1] = how much of the circle is covered, clockwise from 12 o'clock. Two clipped halves each hold a circle with a
-- UIGradient (Transparency 0 on the gradient's first half, 1 on its second). Returns the two gradients' Rotation and
-- whether each half is shown at all.
function Core.radial(f)
	f = math.clamp(f or 0, 0, 1)
	local a = f * 360
	local right = math.clamp(a, 0, 180)        -- right half: 12 -> 6 o'clock
	local left = 180 + math.clamp(a - 180, 0, 180) -- left half: 6 -> 12 o'clock
	return right, left, a > 0, a > 180
end
Core.RADIAL_TRANSPARENCY = { { 0, 0 }, { 0.5, 0 }, { 0.501, 1 }, { 1, 1 } }

function Core.cooldownText(remain)
	if remain <= 0 then return "" end
	if remain < 1 then return string.format("%.1f", remain) end
	return tostring(math.ceil(remain))
end

return Core
````

## s0082-part-1

Path: `ReplicatedStorage/SOPAmmoCore.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `8661e99f12170acaa7c477356d1ecaec1c616f8a639c87a2350e9ba980e86011`.

````lua
-- SOPAmmoCore (ReplicatedStorage ModuleScript) - Tab ammo lab, Oct 15 2026 (SOP Test v286).
-- The pure rules of the AMMO BAR (the uses-left display for items that run out). No Instances are made here, so every
-- rule is unit-tested in Lune. ItemsV2Client draws the bar, BackpackUI's slot badge and SOPActionHUD's item badge use
-- the same state words + colours, so all three counters agree. Presentation only: no ammo count, cooldown or server rule
-- is read from or written to anything but the Tool's own "Uses" / "MaxUses" attributes (set by the server).
local Core = {}

Core.Config = {
	INK = Color3.fromRGB(21, 19, 31),
	WHITE = Color3.fromRGB(255, 255, 255),
	SOCKET = Color3.fromRGB(226, 229, 236),   -- an empty segment
	LOW = Color3.fromRGB(242, 66, 60),        -- last shot / empty (the hotbar's coral)
	FALLBACK = Color3.fromRGB(255, 190, 30),  -- an item with no palette entry (the old pip gold)
	H = 36,             -- bar height (px at scale 1)
	Pad = 7,            -- inner padding
	CountW = 30,        -- the big number
	MaxW = 22,          -- the small "/5"
	Gap = 4,            -- between segments
	SegMax = 22, SegMin = 7, SegH = 16,
	SegRun = 132,       -- the segments never run wider than this (a 6-shot Thunder Bat = 6 x 18)
	DockGap = 8,        -- px between the bar and the top of the hotbar (scaled)
	MinScale = 0.82, MaxScale = 1.25, -- follows the hotbar's DeviceScale, but never smaller than readable on a phone
	Fallback = { 0.5, -122 }, -- UDim2 (scaleY 1, offset) when there is no hotbar to dock on (the old pip spot)
	PulseHz = 2.2,
}

-- per-item colour: the v284 rev3 palette (w/v284/palette284.json: revamp.color / lab.main) and, for the lab items that
-- palette left unset, the item's own rev3 accent from styletest3 mat.json (named beside each).
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
Core.Colors = {
	Longbow = rgb(70, 190, 110), FreezeRay = rgb(159, 227, 255), Hookshot = rgb(230, 161, 36),
	SwapBlaster = rgb(20, 194, 180), BlackHoleBomb = rgb(43, 240, 255), BananaPeel = rgb(255, 210, 30),
	LaunchPad = rgb(255, 194, 26), TurboSoda = rgb(140, 242, 26), SlamHammer = rgb(214, 122, 58),
	Sword = rgb(255, 179, 26), Shield = rgb(255, 179, 26), GustFan = rgb(60, 200, 150),
	WindSword = rgb(58, 168, 255), CometGauntlet = rgb(255, 179, 26), ShadowKnife = rgb(160, 64, 255),
	Fireball = rgb(255, 138, 28),       -- Fireball_shell_FF8A1C
	ThunderBat = rgb(255, 226, 26),     -- ThunderBat_bolt_FFE21A
	MagmaWrench = rgb(255, 90, 16),     -- MagmaWrench_glowjaw_FF5A10
	FrostAxe = rgb(143, 216, 255),      -- FrostAxe_head_8FD8FF
	CycloneMachete = rgb(232, 48, 140), -- CycloneMachete_blade_E8308C
	BubbleWand = rgb(181, 140, 255),    -- BubbleWand_grip_B58CFF
	SpringGlove = rgb(31, 75, 216),     -- SpringGlove_body_1F4BD8
	PhoenixFeather = rgb(255, 178, 30), -- PhoenixFeather_vaneOuter_FFB21E
}

function Core.colorFor(id, def)
	local c = id and Core.Colors[id]
	if c then return c end
	if def and typeof(def.color) == "Color3" then return def.color end
	return Core.Config.FALLBACK
end

local function attr(tool, k)
	if not tool then return nil end
	local ok, v = pcall(function() return tool:GetAttribute(k) end)
	return ok and v or nil
end

-- (left, max) for a held tool, or nil when it has no ammo to show (unlimited items, meter items, no def)
function Core.countFor(tool, defs)
	if not tool then return nil end
	local id = attr(tool, "ItemId")
	local items = defs and (defs.Items or defs)
	local def = id and items and items[id]
	if not def or (def.uses or 0) <= 0 then return nil end
	local mx = attr(tool, "MaxUses")
	if type(mx) ~= "number" or mx <= 0 then mx = def.uses end
	local u = attr(tool, "Uses")
	if type(u) ~= "number" then u = def.uses end
	u = math.max(0, math.floor(u))
	mx = math.max(math.floor(mx), u) -- a refill past max (the bag's +1) grows the bar instead of overflowing it
	return u, mx, id, def
end

-- the state word all three counters share
--   hidden: nothing to show · empty: 0 left (the tool is about to break) · low: the last shot of a multi-shot item
--   full: every segment lit · ok: anything else
function Core.state(left, max)
	if type(max) ~= "number" or max <= 0 or type(left) ~= "number" then return "hidden" end
	if left <= 0 then return "empty" end
	if left == 1 and max >= 2 then return "low" end
	if left >= max then return "full" end
	return "ok"
end

-- geometry at scale 1: segment width, bar width, and each segment's left x inside the bar
function Core.layout(max)
	local C = Core.Config
	max = math.max(1, math.floor(max or 1))
	local seg = math.floor((C.SegRun - C.Gap * (max - 1)) / max)
	seg = math.clamp(seg, C.SegMin, C.SegMax)
	local x0 = C.Pad + C.CountW + C.MaxW + 6
	local xs = {}
	for i = 1, max do xs[i] = x0 + (i - 1) * (seg + C.Gap) end
	local w = x0 + max * seg + (max - 1) * C.Gap + C.Pad + 2
	return { seg = seg, segH = C.SegH, xs = xs, w = w, h = C.H, countX = C.Pad, maxX = C.Pad + C.CountW }
end

-- what changed between two readings of the same item: "down" (shots spent), "up" (refill), or nil
function Core.delta(prevLeft, left)
	if type(prevLeft) ~= "number" or type(left) ~= "number" or prevLeft == left then return nil end
	return left < prevLeft and "down" or "up"
end

-- the bar's scale from the hotbar's DeviceScale (phones ~0.7 read too small: floor 0.82)
function Core.scaleFor(deviceScale)
	local C = Core.Config
	return math.clamp(type(deviceScale) == "number" and deviceScale or 1, C.MinScale, C.MaxScale)
end

-- where the bar's bottom edge goes (absolute Y, same IgnoreGuiInset space as BackpackHUD) above a hotbar whose top is hotTop
function Core.dockBottom(hotTop, scale)
	return hotTop - Core.Config.DockGap * (scale or 1)
end

-- the empty-state shake: x offset (px) at time t after it started (0 after 0.32 s)
function Core.shake(t)
	if t < 0 or t >= 0.32 then return 0 end
	return math.sin(t * 60) * 7 * (1 - t / 0.32)
end

-- the low-ammo pulse: 0..1 at time t
function Core.pulse(t)
	return 0.5 + 0.5 * math.sin(t * Core.Config.PulseHz * 2 * math.pi)
end

-- the small tag over the bar's corner
function Core.tagFor(state)
	if state == "empty" then return "EMPTY" end
	if state == "low" then return "LAST" end
	return nil
end

-- the number's colour
function Core.countColor(state)
	if state == "empty" or state == "low" then return Core.Config.LOW end
	return Core.Config.INK
end

-- v286 melee rule (the owner 4:05 PM Oct 15): a swing weapon with NO ammo (ItemDefs uses = 0) gets the cooldown bar instead
-- of segments: an infinity mark + one bar that refills over the item's cooldown (ItemsV2Client draws it)
function Core.cooldownOnly(def)
	return type(def) == "table" and (def.uses or 0) <= 0 and (def.kind == "melee" or def.kind == "lab")
end
-- 0 (just swung) .. 1 (ready)
function Core.cdFrac(t0, dur, now)
	if type(t0) ~= "number" or type(dur) ~= "number" or dur <= 0 then return 1 end
	return math.clamp((now - t0) / dur, 0, 1)
end

return Core
````

## s0083-part-1

Path: `ReplicatedStorage/SOPAudio.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `fff8df1d4b0fa6e2711b9b8c42d8991f653a90f43e171130ac4adb4ca4e34439`.

````lua
-- SOPAudio (ReplicatedStorage, ModuleScript) - Tab, v287 whole-game sound pass, Oct 15 2026.
-- One place for the game's mix. CLIENT presentation only (no gameplay, purchase, DataStore or Battle Pass logic).
--  * SoundService groups (made in the place by v287 and re-made here if missing; idempotent):
--      SOPMaster (1.0, CompressorSoundEffect so nothing blasts: threshold -14 dB, ratio 3, attack 0.01, release 0.15)
--        SOP_SFX      items / hits / world  = 0.85 x Effects Volume x Game Volume
--        SOP_UI       menus                 = 0.7  (SoundManager already scales menu sounds by Game x UI volume)
--        SOP_Round    round stingers        = 0.85 (SoundManager / play() scale by Game x Effects volume)
--        SOP_Ambience wind at height        = 0.6 x Game Volume (0 when AmbienceMuted)
--        SOP_Music    the music player      = 0.8 x Game Volume (the player keeps its own Music Volume)
--    Other scripts (the v288 kit sounds too) reuse these names: SOPA.group("SFX"|"UI"|"Round"|"Ambience"|"Music").
--  * LIB: every new sound id, all verified loadable live (w/v287/sndcheck287.json: Roblox / ProSoundEffects free library).
--  * play(key, opt) / vary(snd, pct) / dress(snd, name) / round(action, text) / reveal(rank).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local A = {}
A.GROUPS = { SFX = "SOP_SFX", UI = "SOP_UI", Round = "SOP_Round", Ambience = "SOP_Ambience", Music = "SOP_Music" }
A.BASE = { SFX = 0.85, UI = 0.7, Round = 0.85, Ambience = 0.6, Music = 0.8 }
A.COMP = { Threshold = -14, Ratio = 3, Attack = 0.01, Release = 0.15 }
A.PITCH = 0.06 -- +-6 % pitch jitter for repeated sounds

local function id(n) return "rbxassetid://" .. tostring(n) end
A.LIB = {
	-- existing game sounds (SoundManager.SFX / ItemDefs.Sounds)
	Click = id(87437544236708), Roll = id(78639523732426), Claim = id(93529351909119), Success = id(83905358972606),
	Rare = id(134464238316794), Beep = id(7743999789), Victory = id(3454671965), KO = id(79476956608476),
	Whoosh = id(9126229255), PanelOpen = id(15675012262), PanelClose = id(15675081158), Boing = id(2772396665),
	-- new (verified)
	Hover = id(17208339919), Notify = id(17208372272), Purchase = id(17208380755), TonalStinger = id(15675043410),
	MagicStinger = id(9125641284), BellDing = id(9126073001), Chime = id(9116395089), Whistle = id(9118113825),
	GongWhoosh = id(9114631615), Rumble = id(9118749929), Charge = id(9125980435), DrumRoll = id(9116512298),
	PowerDown = id(9117869243), Cheer = id(9112766176), MagicSwoosh = id(9116412767), MetalClick = id(16480551554),
	BodyImpact2 = id(9113524237), FallThud1 = id(9113480917), ClothWhoosh = id(9113840530), WindLoop = id(9114057104),
	SplashOut = id(9126173160), CoinJingle = id(9113849492),
}

local isClient = RunService:IsClient()
local function lp() return Players.LocalPlayer end
local function attr(a, default)
	local p = lp()
	local v = p and p:GetAttribute(a)
	if type(v) ~= "number" then return default end
	return math.clamp(v, 0, 1)
end

-- ===================== groups =====================
local master, groups = nil, {}
local function ensure(parent, name, vol)
	local g = parent:FindFirstChild(name)
	if not (g and g:IsA("SoundGroup")) then
		g = Instance.new("SoundGroup")
		g.Name = name
		g.Volume = vol
		g.Parent = parent
	end
	return g
end
function A.ensureGroups()
	if master and master.Parent then return master end
	master = ensure(SoundService, "SOPMaster", 1)
	local c = master:FindFirstChildOfClass("CompressorSoundEffect")
	if not c then
		c = Instance.new("CompressorSoundEffect")
		c.Name = "SOPLimiter"
		c.Threshold, c.Ratio, c.Attack, c.Release = A.COMP.Threshold, A.COMP.Ratio, A.COMP.Attack, A.COMP.Release
		c.Parent = master
	end
	for k, n in pairs(A.GROUPS) do groups[k] = ensure(master, n, A.BASE[k]) end
	return master
end
function A.group(kind)
	if not isClient then
		local m = SoundService:FindFirstChild("SOPMaster")
		return m and m:FindFirstChild(A.GROUPS[kind] or "") or nil
	end
	A.ensureGroups()
	return groups[kind]
end
function A.applyVolumes()
	if not isClient then return end
	A.ensureGroups()
	local game_ = attr("GameVolume", 1)
	groups.SFX.Volume = A.BASE.SFX * attr("SFXVolume", 1) * game_
	groups.UI.Volume = A.BASE.UI
	groups.Round.Volume = A.BASE.Round
	local p = lp()
	groups.Ambience.Volume = (p and p:GetAttribute("AmbienceMuted") == true) and 0 or A.BASE.Ambience * game_
	groups.Music.Volume = A.BASE.Music * game_
end
if isClient then
	pcall(A.applyVolumes)
	local p = lp()
	if p then
		for _, a in ipairs({ "GameVolume", "SFXVolume", "AmbienceMuted" }) do
			p:GetAttributeChangedSignal(a):Connect(function() pcall(A.applyVolumes) end)
		end
	end
end

-- ===================== play =====================
function A.uiOn()
	local p = lp()
	return not (p and p:GetAttribute("UISounds") == false)
end
function A.vary(snd, pct)
	pct = pct or A.PITCH
	if snd and pct > 0 then snd.PlaybackSpeed = snd.PlaybackSpeed * (1 + (math.random() * 2 - 1) * pct) end
	return snd
end
-- key = A.LIB name or an rbxassetid. opt = { kind = "SFX"|"UI"|"Round"|"Ambience", vol, speed, var (pitch +-), at, fade, looped }
function A.play(key, opt)
	if not isClient then return nil end
	opt = opt or {}
	local kind = opt.kind or "SFX"
	if kind == "UI" and not A.uiOn() then return nil end
	local sid = A.LIB[key] or key
	if type(sid) ~= "string" then return nil end
	local s = Instance.new("Sound")
	s.Name = "SOPA_" .. tostring(key)
	s.SoundId = sid
	local v = opt.vol or 0.5
	-- UI / round sounds scale by the Settings sliders here (their groups are flat), like SoundManager does
	if kind == "UI" then v *= attr("GameVolume", 1) * attr("UIVolume", 1)
	elseif kind == "Round" then v *= attr("GameVolume", 1) * attr("SFXVolume", 1) end
	s.Volume = v
	s.PlaybackSpeed = opt.speed or 1
	A.vary(s, opt.var == nil and A.PITCH or opt.var)
	s.Looped = opt.looped == true
	s.SoundGroup = A.group(kind) -- before parenting (Settings' Effects group then leaves it alone)
	if typeof(opt.at) == "Instance" then s.Parent = opt.at
	elseif typeof(opt.at) == "Vector3" then
		local a = Instance.new("Attachment")
		a.WorldPosition = opt.at
		a.Parent = Workspace.Terrain
		s.Parent = a
		Debris:AddItem(a, opt.life or 6)
	else
		s.Parent = SoundService
	end
	s:Play()
	if opt.fade then
		task.delay(opt.fade[1], function() if s.Parent then TweenService:Create(s, TweenInfo.new(opt.fade[2]), { Volume = 0 }):Play() end end)
		Debris:AddItem(s, opt.fade[1] + opt.fade[2] + 0.1)
	elseif not s.Looped then
		Debris:AddItem(s, opt.life or 8)
	end
	return s
end

-- dress an item / lab sound right before it plays (ItemClient.sound, LabFX.sound): the SOP_SFX group, and the attacker's
-- hit-confirm tick ("HitMarker", was the menu click) becomes a short metal click with its own pitch range.
function A.dress(snd, name)
	if not (isClient and snd and snd:IsA("Sound")) then return snd end
	if snd.SoundGroup == nil then snd.SoundGroup = A.group("SFX") end
	if name == "HitMarker" then
		snd.SoundId = A.LIB.MetalClick
		snd.Volume = snd.Volume * 0.8
		snd.PlaybackSpeed = 0.95 + math.random() * 0.13
	end
	return snd
end

-- ===================== round stingers (RoundUILocalScript asks; true = handled, the old sound is skipped) =====================
function A.iWon(text)
	local p = lp()
	if not p then return false end
	-- RoundSystem sends the exact username followed by this suffix, never a display name.
	return tostring(text or "") == p.Name .. " won the round!"
end
A.CHEER_DELAY = 0.7 -- v290: the crowd waits for the win sting to land
A.CHEER_VOL = 0.2 -- v290: was 0.35 on top of the sting
local CD = { ["3"] = 0.94, ["2"] = 1.0, ["1"] = 1.08 }
function A.round(action, text)
	if not isClient then return false end
	if action == "Countdown" then
		if CD[text] then -- 3-2-1 builds up: the beep climbs, a metal click under it
			A.play("Beep", { kind = "Round", vol = 0.42, speed = CD[text], var = 0 })
			A.play("MetalClick", { kind = "Round", vol = 0.22, speed = CD[text], var = 0 })
			return true
		elseif text == "GO!" then
			A.play("Success", { kind = "Round", vol = 0.6, var = 0 })
			A.play("Whistle", { kind = "Round", vol = 0.3, var = 0 })
			return true
		end
		return false
	elseif action == "Final3" then
		A.play("Whoosh", { kind = "Round", vol = 0.5, var = 0.04 })
		A.play("GongWhoosh", { kind = "Round", vol = 0.35, var = 0 })
		return true
	elseif action == "Final2" then
		A.play("TonalStinger", { kind = "Round", vol = 0.5, var = 0 })
		A.play("DrumRoll", { kind = "Round", vol = 0.35, var = 0, fade = { 1.6, 0.6 } })
		return true
	elseif action == "SuddenDeath" then
		A.play("Charge", { kind = "Round", vol = 0.45, var = 0 })
		A.play("TonalStinger", { kind = "Round", vol = 0.45, speed = 0.8, var = 0 })
		return true
	elseif action == "WaterRising" then
		A.play("Rumble", { kind = "Round", vol = 0.3, var = 0, fade = { 1.5, 1.5 } }) -- v313 calmer water (v312 0.45)
		return true
	elseif action == "Winner" then
		if A.iWon(text) then
			-- v290: staggered so nothing piles up: the win sting lands alone, the crowd comes in quieter just after it, and
			-- SoundSystem fades the Victory track up underneath at 1.2 s (v287 fired sting + cheer + track in one frame)
			A.play("Victory", { kind = "Round", vol = 0.6, var = 0 })
			task.delay(A.CHEER_DELAY, function()
				A.play("Cheer", { kind = "Round", vol = A.CHEER_VOL, var = 0, fade = { 2, 1.5 } })
			end)
		else
			A.play("PowerDown", { kind = "Round", vol = 0.4, var = 0 })
			A.play("TonalStinger", { kind = "Round", vol = 0.35, speed = 0.7, var = 0 })
		end
		return true
	elseif action == "ResetToLobby" then
		A.play("MagicSwoosh", { kind = "Round", vol = 0.35, var = 0.03 })
		return true
	end
	return false
end

-- ===================== Roll reveal tiers (RollView asks; rank 1 Common .. 6+ Celestial) =====================
function A.reveal(rk)
	if not isClient then return false end
	if not A.uiOn() then return true end -- UI Sounds off: silent, and the old sound is skipped too
	rk = tonumber(rk) or 1
	if rk >= 6 then
		A.play("Rare", { kind = "UI", vol = 0.7, var = 0 })
		A.play("MagicStinger", { kind = "UI", vol = 0.5, var = 0 })
		task.delay(0.35, function() A.play("BellDing", { kind = "UI", vol = 0.4, var = 0 }) end)
	elseif rk == 5 then
		A.play("Rare", { kind = "UI", vol = 0.7, var = 0 })
		A.play("MagicStinger", { kind = "UI", vol = 0.45, var = 0 })
	elseif rk == 4 then
		A.play("Rare", { kind = "UI", vol = 0.65, var = 0 })
		A.play("BellDing", { kind = "UI", vol = 0.35, var = 0 })
	elseif rk == 3 then
		A.play("Success", { kind = "UI", vol = 0.5, var = 0 })
		A.play("Chime", { kind = "UI", vol = 0.3, var = 0 })
	elseif rk == 2 then
		A.play("Success", { kind = "UI", vol = 0.5, var = 0.03 })
	else
		A.play("Claim", { kind = "UI", vol = 0.4, var = 0.04 })
	end
	return true
end

return A
````

## s0084-part-1

Path: `ReplicatedStorage/SOPDenyToast.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `b68f53edcbf68a9025f600b3b4aba7c7a5b724b1f3410e7930d4f563e3a47f6b`.

````lua
-- SOPDenyToast (ReplicatedStorage ModuleScript, client side) - Tab, Nov 8 2026. Owner (the owner, 3:54 PM Nov 8): "do all of them".
-- DENIED-PRESS FEEDBACK: when an item or blessing press is refused (cooling down, round hasn't started, not in a round, used up,
-- frozen...), a small white toast says why for about 1.2 s instead of nothing happening.
-- Look: white panel #FFFFFF, navy #1E2A4A text, slate #5A6785 for the item / blessing name, FredokaOne. Sits low-centre, near the HUD.
-- No spam: the same reason key shows at most once per 0.5 s (callers can ask for a longer gap). A new reason replaces the old one.
-- Callers: ItemClient, LabItemsClient (items) and StarterPlayerScripts.SOPDenyFeedback (blessings). Look only: changes no rule.
-- ROLLBACK: delete this module (every caller falls back to what it did before).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local M = {}
M.SHOW = 1.2
M.GAP = 0.5
local PANEL = Color3.fromRGB(255, 255, 255)
local NAVY = Color3.fromRGB(30, 42, 74)
local SLATE = Color3.fromRGB(90, 103, 133)
local FONT = Enum.Font.FredokaOne

local last = {}
-- v(Nov 11 bugfix 3): the real client showed "SOAP BAR / round hasn't started" while GO! was on screen: a press during 3-2-1 left
-- its 1.2 s toast up past GO!, and a press in the moment between GO! landing and RoundFrozen clearing was refused too. With the
-- ReplicatedStorage BoolValue BugfixNov11 on: GO! (RoundUIEvent "Countdown" "GO!", the same signal that draws GO!) or RoundFrozen
-- clearing dismisses a "round hasn't started" toast at once, and that reason is never shown from GO! on. M.goNow() says whether
-- the round's GO! has landed for this player (callers use it so a press at GO! is not refused). Off: as before.
local RSV = game:GetService("ReplicatedStorage")
local function bugfixOn() local v = RSV:FindFirstChild("BugfixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value == true end
local ROUND_WORDS = "round hasn't started"
local goAt, armedAt = -1e9, -1e9
local function dismissRound() end
function M.goNow()
	if not bugfixOn() then return false end
	local pl = Players.LocalPlayer
	if not pl or pl:GetAttribute("InRound") ~= true then return false end
	return goAt > armedAt and os.clock() - goAt < 8
end
local gui, frame, title, sub, scale, strokeObj = nil, nil, nil, nil, nil, nil
local seq = 0
local fadeTweens = {}
local function cancelFade()
	for _, tween in ipairs(fadeTweens) do pcall(function() tween:Cancel() end) end
	table.clear(fadeTweens)
end
M.count = 0

local function build()
	if gui and gui.Parent and frame and frame.Parent then return true end
	local pl = Players.LocalPlayer
	local pg = pl and pl:FindFirstChildOfClass("PlayerGui")
	if not pg then return false end
	local old = pg:FindFirstChild("SOPDenyToast")
	if old then old:Destroy() end
	gui = Instance.new("ScreenGui")
	gui.Name = "SOPDenyToast"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 230
	frame = Instance.new("Frame")
	frame.Name = "Toast"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.68)
	frame.Size = UDim2.fromOffset(0, 0)
	frame.AutomaticSize = Enum.AutomaticSize.XY
	frame.BackgroundColor3 = PANEL
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = gui
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 12) c.Parent = frame
	strokeObj = Instance.new("UIStroke") strokeObj.Thickness = 2 strokeObj.Color = NAVY strokeObj.Transparency = 0.2
	strokeObj.ApplyStrokeMode = Enum.ApplyStrokeMode.Border strokeObj.Parent = frame
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14) pad.PaddingRight = UDim.new(0, 14) pad.PaddingTop = UDim.new(0, 5) pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = frame
	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Vertical
	lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Padding = UDim.new(0, 0)
	lay.Parent = frame
	local function lbl(name, size, color, order)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromOffset(0, 0)
		l.AutomaticSize = Enum.AutomaticSize.XY
		l.Font = FONT
		l.Text = ""
		l.TextSize = size
		l.TextColor3 = color
		l.LayoutOrder = order
		l.Parent = frame
		return l
	end
	sub = lbl("Name", 12, SLATE, 1)
	title = lbl("Reason", 18, NAVY, 2)
	scale = Instance.new("UIScale") scale.Parent = frame
	gui.Parent = pg
	return true
end

-- the countdown words for a refused press ("cooling down 3s" / "cooling down 0.6s")
function M.cooldownText(sec)
	sec = tonumber(sec) or 0
	if sec >= 1 then return ("cooling down %ds"):format(math.ceil(sec - 0.05)) end
	return ("cooling down %.1fs"):format(math.max(0.1, sec))
end

-- show(reason, key, name, gap): reason = the words; key = what the no-spam gap is per (default: the reason);
-- name = the item / blessing it is about (small slate line above, optional); gap = seconds between two of this key (default 0.5)
function M.show(reason, key, name, gap)
	if type(reason) ~= "string" or reason == "" then return false end
	-- POLISH (the owner, playtest clip): a press during a cooldown no longer pops a text box ("BOUNCE PAD cooling down 0.8s").
	-- The hotbar slot already shows the cooldown as a radial sweep with the seconds on it. Other refusals still speak.
	if string.sub(reason, 1, 12) == "cooling down" then return false end
	key = key or reason
	local t = os.clock()
	if last[key] and t - last[key] < (gap or M.GAP) then return false end
	last[key] = t
	if not build() then return false end
	cancelFade() -- an older toast may already be fading when this one replaces it
	seq += 1
	local my = seq
	M.count += 1
	M.last = { reason = reason, key = key, name = name, t = t }
	title.Text = reason
	local hasName = type(name) == "string" and name ~= ""
	sub.Text = hasName and string.upper(name) or ""
	sub.Visible = hasName
	frame.BackgroundTransparency = 0
	title.TextTransparency = 0
	sub.TextTransparency = 0
	strokeObj.Transparency = 0.2
	frame.Visible = true
	scale.Scale = 0.86
	pcall(function() TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end)
	task.delay(M.SHOW - 0.22, function()
		if my ~= seq or not frame then return end
		local ti = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		pcall(function()
			fadeTweens = {
				TweenService:Create(frame, ti, { BackgroundTransparency = 1 }),
				TweenService:Create(title, ti, { TextTransparency = 1 }),
				TweenService:Create(sub, ti, { TextTransparency = 1 }),
				TweenService:Create(strokeObj, ti, { Transparency = 1 }),
			}
			for _, tween in ipairs(fadeTweens) do tween:Play() end
		end)
	end)
	task.delay(M.SHOW, function() if my == seq and frame then frame.Visible = false end end)
	return true
end

-- v(Nov 11 bugfix 3): GO! / unfreeze watch (see M.goNow above)
function dismissRound()
	if not bugfixOn() then return end
	if frame and frame.Visible and M.last and M.last.reason == ROUND_WORDS then
		seq += 1
		frame.Visible = false
	end
end
local _origShow = M.show
function M.show(reason, key, name, gap)
	if reason == ROUND_WORDS and bugfixOn() then
		local pl = Players.LocalPlayer
		if M.goNow() or (pl and pl:GetAttribute("RoundFrozen") ~= true) then return false end
	end
	return _origShow(reason, key, name, gap)
end
task.spawn(function()
	local pl = Players.LocalPlayer
	if not pl then return end
	pcall(function()
		pl:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
			if pl:GetAttribute("RoundFrozen") == true then armedAt = os.clock() else goAt = os.clock() dismissRound() end
		end)
	end)
	pcall(function()
		local ev = RSV:WaitForChild("RoundUIEvent", 30)
		if ev and ev:IsA("RemoteEvent") then
			ev.OnClientEvent:Connect(function(kind, word)
				if kind == "Countdown" then
					if word == "GO!" then goAt = os.clock() dismissRound()
					elseif word == "3" then armedAt = os.clock() end
				end
			end)
		end
	end)
end)
_G.SOPDenyToast = M -- test handle
return M
````

## s0085-part-1

Path: `ReplicatedStorage/SOPFeelCore.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5042f53799aa4ee36551269a8460474d1f45bcb5c77ff36dcef046defe9619eb`.

````lua
-- SOPFeelCore (ReplicatedStorage, ModuleScript) - Tab, v944 "juice everything" feel pass, Nov 9 2026. CLIENT LOOK/SOUND ONLY.
-- Owner, Nov 9 7:16 PM: "do that for Everything and I mean everything if possible to improve the game as much as possible".
-- Shared helpers for the SOPFeel* LocalScripts (StarterPlayerScripts). Nothing here reads or changes knockback, odds,
-- prices, rewards, data, abilities or layouts. No uploads: every sound is an id the game already uses (SOPAudio.LIB /
-- SoundManager.SFX); every particle is a plain UI Frame or a built-in rbxasset texture.
--  * shake(mag, dur): camera shake through ItemSystem.ItemFeel's own shake (one camera writer for the whole game, with its
--    v289 undo so the view never creeps). Mild on phone (x0.55), x0.8 on console. Settings > Camera Shake off or Reduced
--    Motion = no shake at all.
--  * kick(deg): the attacker's camera nudge (ItemFeel.kick, never stacks).
--  * fov(delta, upT, downT): a short FOV punch, ADDED on top of whatever FOV other scripts set (sprint etc.) and taken back
--    exactly; never stacks past +-10.
--  * edge(color, alpha, dur) / flash(color, alpha, dur): a screen-edge vignette (4 gradient frames) and a full-screen flash,
--    pooled in PlayerGui.SOPFeelFX (DisplayOrder 950, never clickable, never selectable). Off with Disable Visual Effects;
--    Reduced Motion keeps them at half strength.
--  * confetti(n, origin, colors, opt): 2D confetti from a pool of 90 rounded Frames (no new instances after the first build).
--  * sound(key, vol, kind): SOPAudio.play with a per-key throttle (UI kind obeys Settings > UI Sounds).
-- ROLLBACK: delete this module with the SOPFeel* scripts (place v943).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local F = {}
local lp = Players.LocalPlayer

F.RARITY = {
	COMMON = Color3.fromHex("9AA8BF"), RARE = Color3.fromHex("3D8BFF"), EPIC = Color3.fromHex("A259FF"),
	LEGENDARY = Color3.fromHex("FFB300"), MYTHICAL = Color3.fromHex("FF4D6D"), CELESTIAL = Color3.fromHex("36D6E7"),
}
F.RANK = { COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, MYTHIC = 5, CELESTIAL = 6 }
F.GOLD = Color3.fromHex("F5B73B")
F.NAVY = Color3.fromHex("1E2A4A")
F.WHITE = Color3.new(1, 1, 1)
F.RED = Color3.fromHex("FF4D6D")
F.CONFETTI = { Color3.fromHex("F5B73B"), Color3.fromHex("3D8BFF"), Color3.fromHex("A259FF"), Color3.fromHex("FF4D6D"),
	Color3.fromHex("36D6E7"), Color3.fromHex("FFFFFF"), Color3.fromHex("FFB300") }

function F.rarityOf(s)
	if type(s) ~= "string" then return nil end
	local u = string.upper(s)
	for _, k in ipairs({ "CELESTIAL", "MYTHICAL", "MYTHIC", "LEGENDARY", "EPIC", "RARE", "COMMON" }) do
		if string.find(u, k, 1, true) then return k == "MYTHIC" and "MYTHICAL" or k end
	end
	return nil
end

-- ===== settings / device =====
local Feel
pcall(function() Feel = require(RS:WaitForChild("ItemSystem", 10):WaitForChild("ItemFeel", 10)) end)
local DP
pcall(function() DP = require(RS:WaitForChild("DeviceProfile", 5)) end)
local SOPA
pcall(function() SOPA = require(RS:WaitForChild("SOPAudio", 5)) end)

local function attr(a) return lp and lp:GetAttribute(a) end
function F.motionOff() return attr("ReducedMotion") == true or attr("CameraShake") == false end
function F.reduced() return attr("ReducedMotion") == true end
function F.vfxOff() return attr("DisableVisualEffects") == true end
-- v96x (GUI helper): Settings > Screen Flash off = no full-screen flashes and no coloured screen edges (ScreenFlash, SOPSettings_v1)
function F.flashOff() return attr("ScreenFlash") == false end
function F.lowDetail() return attr("LowDetailMode") == true or attr("DisableVisualEffects") == true end
function F.devMul()
	if DP and DP.IsPhone then return 0.55 end
	if DP and DP.IsConsole then return 0.8 end
	return 1
end
F.Feel = Feel

-- ===== camera =====
function F.shake(mag, dur)
	if not Feel or F.motionOff() then return false end
	mag = math.min((mag or 0.5) * F.devMul(), 1.6)
	dur = dur or 0.3
	if mag <= 0 then return false end
	local steps = math.max(1, math.floor(dur / 0.12 + 0.5))
	for i = 0, steps - 1 do
		local m = mag * (1 - i / steps)
		if i == 0 then pcall(Feel.victimShake, m) else task.delay(i * 0.12, function() pcall(Feel.victimShake, m) end) end
	end
	return true
end
function F.kick(deg)
	if not Feel or F.motionOff() then return false end
	local ok = pcall(Feel.kick, (deg or 0.4) * F.devMul(), 0.6)
	return ok
end

-- FOV punch: impulses summed and added on top of the camera's own FOV, removed exactly
local imp = {} -- up to 4 { d, t0, up, down }
local appliedFov = 0
local fovBound = false
local function fovNow()
	local now = os.clock()
	local sum = 0
	for i = #imp, 1, -1 do
		local e = imp[i]
		local t = now - e.t0
		if t >= e.up + e.down then
			table.remove(imp, i)
		elseif t < e.up then
			local u = t / e.up
			sum += e.d * (1 - (1 - u) * (1 - u))
		else
			local u = (t - e.up) / e.down
			sum += e.d * (1 - u * u * (3 - 2 * u))
		end
	end
	return math.clamp(sum, -10, 10)
end
local lastSet = nil
local fovCamera = nil
local function releaseFovCamera()
	if fovCamera and lastSet and math.abs(fovCamera.FieldOfView - lastSet) < 1e-3 then
		fovCamera.FieldOfView -= appliedFov
	end
	fovCamera = nil
	appliedFov = 0
	lastSet = nil
	table.clear(imp)
end
local function fovStep()
	if F.motionOff() then table.clear(imp) end -- stop running punches; existing unwind removes only our offset
	local cam = Workspace.CurrentCamera
	if fovCamera and cam ~= fovCamera then releaseFovCamera() return end
	if not cam then return end
	local want = fovNow()
	if want == 0 and appliedFov == 0 then return end
	-- someone else wrote the FOV since our last frame (sprint, a cutscene, the kill cam): their value is the new base
	local base
	if lastSet and math.abs(cam.FieldOfView - lastSet) > 1e-3 then base = cam.FieldOfView else base = cam.FieldOfView - appliedFov end
	local v = math.clamp(base + want, 1, 120)
	fovCamera = cam
	cam.FieldOfView = v
	lastSet = cam.FieldOfView
	appliedFov = lastSet - base
	if want == 0 then appliedFov = 0 lastSet = nil fovCamera = nil end
end
function F.fov(delta, up, down)
	if F.motionOff() then return false end
	if fovCamera and Workspace.CurrentCamera ~= fovCamera then releaseFovCamera() end
	if #imp >= 4 then table.remove(imp, 1) end
	table.insert(imp, { d = delta * (F.devMul() < 1 and 0.7 or 1), t0 = os.clock(), up = up or 0.06, down = down or 0.3 })
	if not fovBound then
		fovBound = true
		local ok = pcall(function() RunService:BindToRenderStep("SOPFeelFov", Enum.RenderPriority.Camera.Value + 5, fovStep) end)
		if not ok then RunService.RenderStepped:Connect(fovStep) end
	end
	return true
end

-- ===== screen layer (pooled) =====
local gui, flashF, edges, cRoot
local pool, poolI = {}, 0
local rings, ringI = {}, 0
local tok = {} -- piece -> spawn counter (a recycled piece is never hidden by its old timer)
local function pg() return lp and (lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 10)) end
local function mk(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function ensureGui()
	if gui and gui.Parent then return gui end
	local p = pg()
	if not p then return nil end
	gui = p:FindFirstChild("SOPFeelFX")
	if gui and gui:FindFirstChild("Flash") then
		flashF = gui.Flash
		edges = { gui:FindFirstChild("EdgeT"), gui:FindFirstChild("EdgeB"), gui:FindFirstChild("EdgeL"), gui:FindFirstChild("EdgeR") }
		cRoot = gui:FindFirstChild("Confetti")
		rings = {}
		for _, r in ipairs(gui:GetChildren()) do if r.Name == "Ring" then table.insert(rings, { f = r, st = r:FindFirstChildOfClass("UIStroke") }) end end
		pool = {}
		for _, c in ipairs(cRoot:GetChildren()) do if c:IsA("Frame") then table.insert(pool, c) end end
		return gui
	end
	gui = mk("ScreenGui", { Name = "SOPFeelFX", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 950,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, p)
	flashF = mk("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = F.WHITE, BackgroundTransparency = 1,
		BorderSizePixel = 0, Active = false, Selectable = false, ZIndex = 1, Visible = false }, gui)
	edges = {}
	local spec = {
		{ "EdgeT", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.24), 90 },
		{ "EdgeB", UDim2.fromScale(0, 0.76), UDim2.fromScale(1, 0.24), -90 },
		{ "EdgeL", UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0 },
		{ "EdgeR", UDim2.fromScale(0.84, 0), UDim2.fromScale(0.16, 1), 180 },
	}
	for i, s in ipairs(spec) do
		local f = mk("Frame", { Name = s[1], Position = s[2], Size = s[3], BackgroundColor3 = F.RED, BackgroundTransparency = 1,
			BorderSizePixel = 0, Active = false, Selectable = false, ZIndex = 2, Visible = false }, gui)
		mk("UIGradient", { Rotation = s[4], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.55, 0.7), NumberSequenceKeypoint.new(1, 1) }) }, f)
		edges[i] = f
	end
	cRoot = mk("Frame", { Name = "Confetti", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = false,
		Selectable = false, ZIndex = 3 }, gui)
	pool = {}
	for i = 1, 90 do
		local c = mk("Frame", { Name = "C", Size = UDim2.fromOffset(10, 6), AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = F.WHITE, BorderSizePixel = 0, Active = false, Selectable = false, Visible = false, ZIndex = 3 }, cRoot)
		mk("UICorner", { CornerRadius = UDim.new(0, 2) }, c)
		pool[i] = c
	end
	return gui
end
F.ensureGui = ensureGui

local tweens = {} -- object -> tween (so a new effect replaces the old one instead of fighting it)
local function tw(o, t, props, style, dir)
	local old = tweens[o]
	if old then old:Cancel() end
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tweens[o] = x
	x:Play()
	return x
end
F.tw = tw

local function stopScreenFlash()
	if not F.flashOff() then return end
	local function clear(f)
		if not f then return end
		local owned = tweens[f]
		tweens[f] = nil
		if owned then owned:Cancel() end
		if f.Parent then f.BackgroundTransparency = 1 f.Visible = false end
	end
	clear(flashF)
	for _, f in ipairs(edges or {}) do clear(f) end
end
if lp then lp:GetAttributeChangedSignal("ScreenFlash"):Connect(stopScreenFlash) end

function F.flash(color, alpha, dur)
	if F.vfxOff() or F.flashOff() or not ensureGui() then return false end
	if F.reduced() then alpha = alpha * 0.5 end
	flashF.BackgroundColor3 = color or F.WHITE
	flashF.BackgroundTransparency = 1 - math.clamp(alpha or 0.2, 0, 0.6)
	flashF.Visible = true
	tw(flashF, dur or 0.25, { BackgroundTransparency = 1 })
	return true
end
function F.edge(color, alpha, dur, hold)
	if F.vfxOff() or F.flashOff() or not ensureGui() then return false end
	if F.reduced() then alpha = alpha * 0.5 end
	local a = 1 - math.clamp(alpha or 0.4, 0, 0.85)
	for _, f in ipairs(edges) do
		f.BackgroundColor3 = color or F.RED
		f.Visible = true
		if (hold or 0) > 0 then
			local heldTween = tw(f, 0.05, { BackgroundTransparency = a })
			local ff = f
			task.delay(hold, function() if tweens[ff] == heldTween and ff.Parent and ff.BackgroundTransparency <= a + 0.01 then tw(ff, dur or 0.4, { BackgroundTransparency = 1 }) end end)
		else
			f.BackgroundTransparency = a
			tw(f, dur or 0.4, { BackgroundTransparency = 1 })
		end
	end
	return true
end

-- confetti: origin = Vector2 (screen px, burst) or nil (rain across the top); opt = { spread, up, life, size }
function F.confetti(n, origin, colors, opt)
	if F.vfxOff() or not ensureGui() then return 0 end
	opt = opt or {}
	n = math.floor(n or 30)
	if F.lowDetail() then n = math.floor(n * 0.4) end
	if F.reduced() then n = math.floor(n * 0.6) end
	n = math.clamp(n, 0, #pool)
	local vs = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local sc = math.clamp(vs.Y / 720, 0.6, 1.6)
	colors = colors or F.CONFETTI
	for i = 1, n do
		poolI = poolI % #pool + 1
		local c = pool[poolI]
		local col = colors[(i - 1) % #colors + 1]
		local w = math.random(7, 13) * sc
		local h = math.random(4, 7) * sc
		c.Size = UDim2.fromOffset(w, h)
		c.BackgroundColor3 = col
		c.BackgroundTransparency = 0
		c.Rotation = math.random(0, 360)
		local p0
		if origin then p0 = origin else p0 = Vector2.new(math.random() * vs.X, -20 - math.random() * vs.Y * 0.15) end
		c.Position = UDim2.fromOffset(p0.X, p0.Y)
		c.Visible = true
		local life = (opt.life or 1.3) * (0.8 + math.random() * 0.5)
		local fall = vs.Y * (origin and 0.35 or 1.05) * (0.7 + math.random() * 0.5)
		local my = c
		tok[c] = (tok[c] or 0) + 1
		local myTok = tok[c]
		if origin then
			local a = math.random() * math.pi * 2
			local spread = (opt.spread or 220) * sc * (0.35 + math.random() * 0.65)
			local p1 = p0 + Vector2.new(math.cos(a) * spread, math.sin(a) * spread * 0.75 - (opt.up or 90) * sc)
			tw(c, 0.32 + math.random() * 0.12, { Position = UDim2.fromOffset(p1.X, p1.Y), Rotation = c.Rotation + math.random(-180, 180) })
			task.delay(0.4, function()
				if tok[my] == myTok then
					tw(my, life, { Position = UDim2.fromOffset(p1.X + math.random(-40, 40) * sc, p1.Y + fall),
						Rotation = my.Rotation + math.random(-360, 360), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end
			end)
		else
			tw(c, life * 1.6, { Position = UDim2.fromOffset(p0.X + math.random(-80, 80) * sc, p0.Y + fall),
				Rotation = c.Rotation + math.random(-540, 540), BackgroundTransparency = 0.15 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		end
		task.delay((origin and 0.45 or 0) + life * (origin and 1 or 1.6) + 0.05, function()
			if tok[my] == myTok then my.Visible = false end
		end)
	end
	return n
end


-- a pop ring: a circle outline that blasts out from a screen point and fades (3 pooled rings)
function F.ring(origin, color, size, t)
	if F.vfxOff() or not ensureGui() then return false end
	if #rings == 0 then
		for i = 1, 3 do
			local r = mk("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(10, 10),
				Active = false, Selectable = false, Visible = false, ZIndex = 4 }, gui)
			mk("UICorner", { CornerRadius = UDim.new(0.5, 0) }, r)
			local st = mk("UIStroke", { Thickness = 6, Color = F.WHITE, Transparency = 0 }, r)
			rings[i] = { f = r, st = st }
		end
	end
	ringI = ringI % #rings + 1
	local e = rings[ringI]
	local vs = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	origin = origin or Vector2.new(vs.X / 2, vs.Y * 0.42)
	local sc = math.clamp(vs.Y / 720, 0.6, 1.6)
	local d = (size or 260) * sc
	e.f.Position = UDim2.fromOffset(origin.X, origin.Y)
	e.f.Size = UDim2.fromOffset(d * 0.15, d * 0.15)
	e.f.Visible = true
	e.st.Color = color or F.WHITE
	e.st.Transparency = 0.05
	e.st.Thickness = 7 * sc
	tw(e.f, t or 0.45, { Size = UDim2.fromOffset(d, d) })
	tw(e.st, t or 0.45, { Transparency = 1, Thickness = 1 })
	return true
end

-- ===== sound =====
local lastAt = {}
function F.sound(key, vol, kind, opt)
	if not SOPA then return nil end
	local now = os.clock()
	if lastAt[key] and now - lastAt[key] < ((opt and opt.gap) or 0.08) then return nil end
	lastAt[key] = now
	local o = { kind = kind or "SFX", vol = vol or 0.5 }
	if opt then for k, v in pairs(opt) do if k ~= "gap" then o[k] = v end end end
	local ok, s = pcall(SOPA.play, key, o)
	return ok and s or nil
end

-- pop a GuiObject of OUR OWN (or any object through a dedicated UIScale named SOPFeelPop when it has no UIScale)
function F.pop(obj, peak, t)
	if not obj or F.reduced() then return end
	local sc = obj:FindFirstChildOfClass("UIScale")
	if not sc then sc = mk("UIScale", { Name = "SOPFeelPop", Scale = 1 }, obj) end
	if sc.Name ~= "SOPFeelPop" then return end -- someone else owns this object's scale: leave it alone
	sc.Scale = peak or 1.15
	tw(sc, t or 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end

function F.inRound() return attr("InRound") == true end
return F
````

## s0086-part-1

Path: `ReplicatedStorage/SOPIcons.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d91e166bd98b48c4ef704cca12a3c1dc3549c5fda924e046310bdcd7b4fc6f82`.

````lua
-- SOPIcons (ReplicatedStorage ModuleScript) — Tab, lane C, Oct 14 2026.
-- ONE table of the game's custom 2D icon asset ids (lane B draws + uploads them; night/ICON-IDS.json is the source).
-- Regenerate the IDS block with:  python3 night/modules/Shared/sync_icons.py   (reads night/ICON-IDS.json)
-- An id of 0 = not uploaded yet: get() returns "" so an ImageLabel shows nothing instead of a broken image, and
-- every HUD draws its own fallback (a clean black-outlined white glyph made of Frames) until the real icon exists.
local Icons = {}

-- BEGIN IDS (generated)
Icons.IDS = {
	act_aim = 127406756791757, act_blessing = 88282825089516, act_boost = 104464473382828, act_dash = 138150454795198,
	act_drink = 85742175013351, act_grapple = 131863768849749, act_place = 118459659138410, act_shield = 76426023665041,
	act_slam = 80575361564956, act_sprint_off = 128315453358579, act_sprint_on = 123745204148510, act_sword = 108889973791888,
	act_throw = 117754224275146, act_use = 90257004801211, act_wind = 134233446558298, bp_claim_all = 129320673673458,
	bp_free = 118498297083427, bp_lock_premium = 91987292359106, bp_premium = 139749258229291, bp_tier_badge = 105018278195230,
	bp_tier_celestial = 110422511545524, bp_tier_gold = 134251669761298, cur_cash = 89949741033281, cur_cash_pile = 100753751850655,
	cur_cash_stack = 79089179045034, cur_roll = 80161755444471, cur_roll2 = 74853785672566, cur_roll3 = 94630739906074,
	cur_xp = 89540706322663, emo_fire = 82276656979110, emo_ghost = 117303900132002, emo_skull = 131233839199357,
	emo_smile = 101483661483412, emo_wave = 91337019424496, emo_zzz = 90627256642782, fx_bubble = 81434648127336,
	fx_bulb = 72676336828434, fx_burst = 122297289894991, fx_feather = 93624976240149, fx_ring = 96543115647296,
	fx_star4 = 99065666106233, hud_alive = 112165457602369, hud_crown = 91387803537919, hud_gift = 77095094093877,
	hud_ko = 111506393557292, hud_skull = 84972506199296, hud_splash = 112071342623441, hud_streak = 72559710570962,
	hud_timer = 80031726661097, hud_trophy = 125136464314563, hud_water = 129695365434330, pot_cash = 102893455034960,
	pot_celestial = 72363061850345, pot_legendary = 130084341271003, pot_luck = 124320132590486, pot_mythic = 80367979447570,
	pot_xp = 96652883009546, set_afk = 137890116920389, set_chat = 129627296048030, set_fx = 80462935077276,
	set_gear = 114627573158362, set_lowgfx = 73172175115230, set_motion = 97326325430723, set_music = 138299052046198,
	set_shake = 122922754035068, set_sound = 124739034029496, set_sound_off = 102595934077666, set_trade = 94953140015886,
	ui_arrow_l = 109230774621742, ui_arrow_r = 88441634407329, ui_book = 105367631010240, ui_calendar = 102489646177023,
	ui_check = 130526356070677, ui_eye = 123421863676139, ui_group = 96989933570121, ui_info = 90412071797549,
	ui_like = 70887214505299, ui_lock = 73745952581785, ui_pin = 109642256848720, ui_reticle = 76870209178185,
	ui_ribbon = 119576936164896, ui_scroll = 85472364967417, ui_skip = 86267072306115, ui_stamp = 90971163336434,
	ui_star_fav = 83348063130072,
}
-- END IDS

-- v246 (Oct 14 2026): cur_* currency ids now point at the Shop's own cash/roll art (ShopConfig.Art bal_cash/cash2/cash3/roll1/roll2/roll3), so every screen shows the same cash + die as the Shop and top bar.
function Icons.id(name: string): number
	return tonumber(Icons.IDS[name]) or 0
end

function Icons.get(name: string?): string
	if not name then return "" end
	local id = Icons.id(name)
	if id > 0 then return "rbxassetid://" .. id end
	return ""
end

function Icons.has(name: string?): boolean
	return name ~= nil and Icons.id(name) > 0
end

return Icons
````

## s0087-part-1

Path: `ReplicatedStorage/SOPKitSoundDefs.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `407c864d24c62b514fb1d29bd66a1a68292e7beba2a66ba5641d3ae33edce438`.

````lua
-- SOPKitSoundDefs (Tab kit sound lab, Oct 15 2026, SOP Test v288): per-kit SOUND + FEEL data for all 17 blessings.
-- Data only. Read by StarterPlayerScripts.SOPKitSoundFeel (client). Every id is a sound that already ships in this game
-- (ItemDefs / SoundManager / Flight SoundIDs / AbilityFX) and was checked to load on the live server (kitsoundlab sndcheck).
-- Fields per cue: id, vol (0..1 before the player's GameVolume x SFXVolume), pitch (centre PlaybackSpeed), delay (s, optional).
-- Pitch is randomised +/- PITCH_VAR around each cue's centre so repeats never sound identical.
-- tier = how hard the activate feel hits (1 light, 2 medium, 3 heavy). col = flash colour (matches AbilityFX KIT_COL).
local D = {}
D.PITCH_VAR = 0.065 -- +/- 6.5 %
D.ID = {
	Boing = 2772396665, Flap = 9120776015, Wind = 9114374049, Warp = 9125648137, Zap = 9114237487, Thunder = 9126082854,
	PowerUp = 9116422213, ShieldUp = 9116418035, ShieldBlock = 9119072674, Boom = 9117982785, Fire = 9114446852,
	GravHum = 9125550012, Shrink = 9117869243, Whip = 9113611449, Bubbles = 9112872239, BubblePop = 9113263647,
	Drum = 9125514370, Pow = 9117969892, Punch = 9117969687, Swap = 9116421550, Sling = 9119215650, Unsheath = 9119742750,
	Whoosh2 = 9126229490, Reel = 9114452629, Beep = 7743999789, Click = 87437544236708, PanelOpen = 15675012262,
	PanelClose = 15675081158, FlightWind = 596046130, FlightLaunch = 14950556619,
}
local I = D.ID
-- long library sounds are cut short with a quick fade (LEN, seconds of the original) so a cue stays a punch, not a tail
D.LEN = { [I.Zap] = 0.7, [I.Drum] = 1.0, [I.Sling] = 0.8, [I.ShieldUp] = 1.4, [I.Thunder] = 1.6, [I.Reel] = 0.6 }
local function c(id, vol, pitch, delay) return { id = id, vol = vol, pitch = pitch or 1, delay = delay, len = D.LEN[id] } end
D.KITS = {
	Kangaroo = { tier = 3, col = Color3.fromRGB(255, 255, 255), fov = 7, shake = 0.35, dir = "up",
		activate = { c(I.Boing, 0.7, 0.92), c(I.FlightLaunch, 0.45, 1.0) }, land = { c(I.Punch, 0.5, 0.7) } },
	Flash = { tier = 2, col = Color3.fromRGB(255, 220, 60), fov = 9, shake = 0.15,
		activate = { c(I.Zap, 0.55, 1.15), c(I.Whoosh2, 0.6, 1.25) }, loop = c(I.Wind, 0.18, 1.3), loopFor = "duration",
		finish = { c(I.Whoosh2, 0.35, 0.8) } },
	Berserker = { tier = 3, col = Color3.fromRGB(235, 45, 45), fov = 6, shake = 0.4,
		activate = { c(I.Drum, 0.75, 0.8), c(I.Pow, 0.55, 0.85, 0.05) }, loop = c(I.GravHum, 0.14, 0.6), loopFor = "duration",
		finish = { c(I.Shrink, 0.35, 0.9) } },
	Phantom = { tier = 1, col = Color3.fromRGB(150, 110, 255), fov = 0, shake = 0,
		activate = { c(I.Warp, 0.6, 0.85) }, loop = c(I.GravHum, 0.08, 1.45), loopFor = "Phased",
		finish = { c(I.Swap, 0.45, 1.15) } },
	Seraph = { tier = 1, col = Color3.fromRGB(255, 250, 220), fov = 3, shake = 0.05, dir = "up",
		activate = { c(I.Flap, 0.65, 1.0), c(I.Flap, 0.45, 1.1, 0.18) }, loop = c(I.FlightWind, 0.22, 1.0), loopFor = "duration",
		finish = { c(I.Flap, 0.4, 0.85) } },
	Builderman = { tier = 2, col = Color3.fromRGB(80, 170, 255), fov = 0, shake = 0.12,
		activate = { c(I.ShieldUp, 0.7, 1.0) }, loop = c(I.GravHum, 0.08, 1.0), loopFor = "duration",
		finish = { c(I.ShieldBlock, 0.4, 0.8) } },
	-- SOP v347: Belly Flop - the hop whoosh here; the LOUD boom/thud/rumble is played by AbilityFX at the real impact (heard by everyone
	-- within 80 studs) and the hit shake comes from BellyFlopFeel at the impact
	Tank = { tier = 3, col = Color3.fromRGB(170, 120, 70), fov = 4, shake = 0,
		activate = { c(I.Whoosh2, 0.4, 0.8, 0.16) }, victim = { c(I.Pow, 0.6, 0.8, 0.52) } },
	["Hot Potato"] = { tier = 3, col = Color3.fromRGB(255, 120, 30), fov = 4, shake = 0.2,
		activate = { c(I.Whoosh2, 0.6, 1.15), c(I.Fire, 0.35, 1.4) }, victim = { c(I.Fire, 0.45, 1.2) } }, -- SOP Hot Potato: the throw (the boom is the explosion)
	Infinity = { tier = 3, col = Color3.fromRGB(160, 80, 255), fov = -6, shake = 0.3,
		activate = { c(I.GravHum, 0.7, 0.55), c(I.Warp, 0.55, 0.7) }, victim = { c(I.Warp, 0.5, 1.2) } },
	Sloth = { tier = 1, col = Color3.fromRGB(120, 190, 255), fov = 0, shake = 0,
		activate = { c(I.Bubbles, 0.5, 0.65), c(I.ShieldUp, 0.4, 0.7) }, loop = c(I.Bubbles, 0.12, 0.55), loopFor = "SlothImmune",
		finish = { c(I.PowerUp, 0.5, 1.0) } },
	Judas = { tier = 2, col = Color3.fromRGB(150, 20, 30), fov = 5, shake = 0.2,
		activate = { c(I.Warp, 0.55, 1.2), c(I.Unsheath, 0.65, 1.0, 0.08) } },
	Necromancer = { tier = 2, col = Color3.fromRGB(90, 220, 110), fov = 3, shake = 0.25,
		activate = { c(I.Thunder, 0.5, 0.7), c(I.Drum, 0.55, 0.6, 0.1) } },
	["Web Shooter"] = { tier = 1, col = Color3.fromRGB(235, 235, 245), fov = 3, shake = 0.08,
		activate = { c(I.Whip, 0.6, 1.3), c(I.Sling, 0.45, 1.15) }, attach = { c(I.Reel, 0.35, 1.2) } },
	Chronos = { tier = 2, col = Color3.fromRGB(255, 225, 140), fov = -4, shake = 0.1,
		activate = { c(I.Warp, 0.6, 0.6), c(I.Shrink, 0.4, 0.7, 0.1) }, tick = c(I.Beep, 0.12, 0.55), loopFor = "duration",
		finish = { c(I.Warp, 0.45, 1.3) }, victim = { c(I.Warp, 0.35, 0.5) } },
	-- passives (no Q ability)
	Swimmer = { tier = 1, col = Color3.fromRGB(60, 170, 255), fov = 0, shake = 0,
		start = { c(I.Bubbles, 0.45, 1.0) }, low = { c(I.Beep, 0.35, 1.25) }, empty = { c(I.BubblePop, 0.55, 0.8) } },
	["Keyboard Warrior"] = { tier = 1, col = Color3.fromRGB(240, 240, 240), fov = 0, shake = 0.06,
		start = { c(I.Click, 0.5, 1.25), c(I.Click, 0.4, 1.4, 0.06), c(I.Click, 0.4, 1.15, 0.12), c(I.PanelOpen, 0.35, 1.0) },
		type = c(I.Click, 0.12, 1.3), finish = { c(I.PanelClose, 0.4, 1.0) } },
	Phoenix = { tier = 3, col = Color3.fromRGB(255, 140, 40), fov = 8, shake = 0.4, dir = "up",
		activate = { c(I.Fire, 0.75, 0.9), c(I.PowerUp, 0.6, 1.0, 0.08), c(I.Whoosh2, 0.5, 0.7, 0.2) } },
}
D.MORPH_IN = { c(I.Swap, 0.5, 0.95), c(I.PowerUp, 0.35, 1.15, 0.06) }
D.MORPH_OUT = { c(I.Swap, 0.4, 0.75) }
D.VICTIM_RADIUS_PAD = 4
-- generic AbilityFX ids this client hides (locally) when it plays the kit's own set instead; filled by apply_kitsound288
D.SUPPRESS = { 9126229255, 96359585058783, 134464238316794, 83905358972606, 126105529228330 }
return D
````

## s0088-part-1

Path: `ReplicatedStorage/SOPMeterItem.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `630e498cd3bf30b56ed5e96caab023c5c9860968ed616df0c984db75d8adfcbb`.

````lua
-- SOPMeterItem (ReplicatedStorage ModuleScript) — Tab, lane C, Oct 14 2026.
-- The reusable "meter item" base: a % meter that drains while the item is in use and either RECHARGES (Shield) or is
-- FUEL that never refills (Phoenix Feather, Gust Fan). Pure time math (no Instances), shared by server and client, so
-- every number is unit-tested. Numbers for the Shield are lane B's canonical ones (night/ITEMS-REBUILD.md 3.1).
local Meter = {}
Meter.__index = Meter

-- ===== per-item config (keyed by ItemDefs id; an item is a meter item when ItemDefs.Items[id].kind == "meter") =====
Meter.Items = {
	Shield = {
		mode = "recharge",
		max = 100,
		seconds = 7.0,          -- full meter = 7 s raised (14.29 %/s)
		minToUse = 15,          -- can only raise at >= 15 %
		hitCost = 8,            -- each blocked hit
		heavyCost = 15,         -- blocked explosion / Slam Hammer (or any push at >= HeavyPower)
		heavyPower = 55,        -- a push this strong counts as heavy when the caller doesn't say
		rechargeDelay = 1.25,   -- s after lowering
		rechargePerSec = 12.5,  -- empty -> full in 8 s
		breakLockout = 2.5,     -- 0 % = BROKEN: auto-lowers, 2.5 s lockout, then recharges from 0 (10.5 s to full)
		protect = true,         -- while in use: the SOPShield ForceField (CombatUtil.isProtected = immune to all knockback)
		walkMult = 0.6, jumpMult = 0.8, noSprint = true, noAttack = true,
		color = Color3.fromRGB(59, 163, 255), icon = "act_shield", label = "SHIELD",
	},
	-- examples for the next meter items (ITEMS-REBUILD 3.7 / 3.9); inert until ItemDefs marks them kind = "meter"
	PhoenixFeather = { mode = "fuel", max = 100, seconds = 5.0, minToUse = 1, color = Color3.fromRGB(255, 154, 46), icon = "fx_feather", label = "FEATHER" },
	GustFan = { mode = "fuel", max = 100, seconds = 4.0, minToUse = 1, color = Color3.fromRGB(143, 211, 255), icon = "act_wind", label = "FAN" },
}

-- Nov 12 (Tab, overnight lead): the OG Shield as a FORWARD BARRIER (switch ReplicatedStorage.ShieldBarrierNov12). Durability, not a
-- stopwatch: it drains slowly while raised (20 s max) and each blocked hit costs durability by its strength (MeterItemServer);
-- lowered, it waits 1.5 s then refills at 25 %/s (4 s from empty); shattered = 4 s lockout, then refills from 0.
-- Slower walk (x0.7), lower jump (x0.8), no sprint, no other items while it's up. false = the v1077 numbers above, unchanged.
do
	local ok, sw = pcall(function() return game:GetService("ReplicatedStorage"):FindFirstChild("ShieldBarrierNov12") end)
	if ok and sw and sw:IsA("BoolValue") and sw.Value then
		local s = Meter.Items.Shield
		s.barrier = true
		s.seconds = 20.0
		s.minToUse = 20
		s.rechargeDelay = 1.5
		s.rechargePerSec = 25
		s.breakLockout = 4.0
		s.walkMult = 0.7
		s.jumpMult = 0.8
		s.color = Color3.fromRGB(96, 190, 255)
	end
end

function Meter.config(id)
	return id and Meter.Items[id] or nil
end

function Meter.new(cfg, now)
	local self = setmetatable({}, Meter)
	self.cfg = cfg
	self.value = cfg.max
	self.active = false
	self.brokenUntil = nil
	self.rechargeFrom = -math.huge
	self.t = now or 0
	return self
end

function Meter:drainRate() return self.cfg.max / self.cfg.seconds end

-- advance the meter to `now` (exact, piecewise: a step of 10 s == a hundred steps of 0.1 s). Returns "broke"/"empty" if
-- the meter hit 0 during this step, else nil.
function Meter:step(now)
	local c, ev = self.cfg, nil
	if now <= self.t then return nil end
	if self.active and self.paused then -- (ItemsV2) held but not in effect, e.g. a Phoenix Feather on the ground: no drain
		self.t = now
		return nil
	end
	if self.active then
		local tz = self.t + self.value / self:drainRate()
		if now < tz then
			self.value -= self:drainRate() * (now - self.t)
			self.t = now
			return nil
		end
		self.value = 0
		self.active = false
		self.t = tz
		if c.mode == "recharge" then
			self.brokenUntil = tz + (c.breakLockout or 0)
			self.rechargeFrom = self.brokenUntil
			ev = "broke"
		else
			ev = "empty"
		end
	end
	if c.mode == "recharge" and self.value < c.max then
		local from = math.max(self.t, self.rechargeFrom)
		if now > from then self.value = math.min(c.max, self.value + c.rechargePerSec * (now - from)) end
	end
	if self.brokenUntil and now >= self.brokenUntil then self.brokenUntil = nil end
	self.t = now
	return ev
end

-- try to start using it. Returns ok, reason ("broken" | "low" | "empty" | "active")
function Meter:start(now)
	self:step(now)
	if self.active then return false, "active" end
	if self.brokenUntil then return false, "broken" end
	if self.cfg.mode == "fuel" and self.value <= 0 then return false, "empty" end
	if self.value < (self.cfg.minToUse or 0) then return false, "low" end
	self.active = true
	return true
end

function Meter:stop(now)
	self:step(now)
	if not self.active then return false end
	self.active = false
	self.paused = nil
	self.rechargeFrom = now + (self.cfg.rechargeDelay or 0)
	return true
end

-- a blocked hit while in use. Returns the cost taken and "broke" if it broke the meter.
function Meter:hit(now, heavy)
	self:step(now)
	if not self.active then return 0, nil end
	local cost = heavy and (self.cfg.heavyCost or self.cfg.hitCost or 0) or (self.cfg.hitCost or 0)
	local before = self.value
	self.value = math.max(0, self.value - cost)
	if self.value <= 0 then
		self.active = false
		if self.cfg.mode == "recharge" then
			self.brokenUntil = now + (self.cfg.breakLockout or 0)
			self.rechargeFrom = self.brokenUntil
			return before, "broke"
		end
		return before, "empty"
	end
	return cost, nil
end

-- (ItemsV2) pause / resume the drain while in use (the item's own code decides, e.g. Feather: only while airborne)
function Meter:setPaused(now, paused)
	self:step(now)
	self.paused = paused and true or nil
end

-- (ItemsV2) spend a lump (Phoenix Feather flap = 20 %). Takes what is left if there is less. Returns the amount taken and
-- "empty" / "broke" when it hit 0.
function Meter:spend(now, amount)
	self:step(now)
	local take = math.min(self.value, math.max(0, amount or 0))
	self.value -= take
	if self.value <= 0 then
		self.value = 0
		self.active = false
		self.paused = nil
		if self.cfg.mode == "recharge" then
			self.brokenUntil = now + (self.cfg.breakLockout or 0)
			self.rechargeFrom = self.brokenUntil
			return take, "broke"
		end
		return take, "empty"
	end
	return take, nil
end

function Meter:refill(now)
	self:step(now)
	self.value = self.cfg.max
	self.brokenUntil = nil
end

function Meter:percent() return math.clamp(self.value / self.cfg.max * 100, 0, 100) end

-- "active" | "broken" | "empty" | "waiting" (lowered, recharge not started) | "recharging" | "ready"
function Meter:state(now)
	self:step(now)
	if self.active then return "active" end
	if self.brokenUntil then return "broken" end
	if self.cfg.mode == "fuel" then return self.value <= 0 and "empty" or "ready" end
	if self.value >= self.cfg.max then return "ready" end
	if now < self.rechargeFrom then return "waiting" end
	return "recharging"
end

-- the client's text for the pill
function Meter.text(state, pct, brokenLeft)
	if state == "broken" then return string.format("BROKEN %.1f", math.max(0, brokenLeft or 0)) end
	if state == "empty" then return "EMPTY" end
	if state == "recharging" then return string.format("RECHARGING %d%%", math.floor(pct + 0.5)) end
	return string.format("%d%%", math.floor(pct + 0.5))
end

return Meter
````

## s0089-part-1

Path: `ReplicatedStorage/SOPPresentationWaterHeight.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `b3a1b6a0a106b8db5a8043bfdf5a0e4dc2d3922539e06978b749153ccab1b1a9`.

````lua
-- Read-only presentation height. Never changes water, damage or round state.
local Workspace = game:GetService("Workspace")
local WaterHeight = {}
function WaterHeight.get()
    -- Prefer the currently displayed smooth sheet, including its half-height.
    local sheet = Workspace:FindFirstChild("SOPRiseSurface")
    local terrain = Workspace:FindFirstChildOfClass("Terrain")
    if not sheet and terrain then sheet = terrain:FindFirstChild("SOPRiseSurface") end
    if sheet and sheet:IsA("BasePart") and sheet.Transparency < 1 then
        return math.max(0, sheet.Position.Y + sheet.Size.Y * 0.5)
    end
    local arena = Workspace:FindFirstChild("Arena")
    local controller = arena and arena:FindFirstChild("WaterController")
    local plane = controller and controller:FindFirstChild("KillPlane")
    if plane and plane:IsA("BasePart") then
        return math.max(0, plane.Position.Y - 1)
    end
    return 0
end
return WaterHeight
````

## s0090-part-1

Path: `ReplicatedStorage/SOPRigView.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `695c37a72fdadd0ea7bcd17bfcd5e7284ec12581df7d4b0cfd6e0f24bfd10bf7`.

````lua
-- SOPRigView (Tab, Nov 11 2026, POLISH_NOV11 blur fix): the shared setup for the blessing rig previews (3D models in a ViewportFrame).
-- What was wrong (measured on the real client and in his Nov 8 screenshot, see files/game/POLISH_NOV11.md):
--  1. SCALING: a ViewportFrame is drawn at 1 pixel per UI point. On a phone the menus are shrunk by a UIScale (0.64 on an iPhone 15), so the
--     preview landed at a fractional position and size (e.g. 432.4,142.4 / 128.5x196.6). The finished 3D picture was then re-sampled onto that
--     fractional rectangle, which smears every pixel into its neighbours on top of the phone's own 3x stretch. snap() keeps the preview on whole
--     points, so each rendered pixel lands exactly on the screen's pixel grid.
--  2. FRAMING: the camera distance only looked at the rig's height, so on the narrow phone stage the arms / wings / fists of 13 of the 17 rigs
--     went past the edge (clipped) when the rig turned. camRel() fits height AND the turning width to the box's real shape.
--  3. LIGHTING: very high ambient (200,212,232) plus a white light from behind-left left the front of every rig flat (no shading), which reads as
--     mush at low pixel counts. light() lights the rig from the front-left with lower ambient (+20% local contrast, measured).
-- SWITCH: ReplicatedStorage.PolishNov11 (BoolValue). false = the old preview exactly. ROLLBACK: set it false, or delete this module.
local RS = game:GetService("ReplicatedStorage")
local M = {}
M.AMBIENT = Color3.fromRGB(150, 156, 170)
M.LIGHT = Color3.fromRGB(235, 232, 225)
M.DIR = Vector3.new(-0.5, -0.8, 1)
M.FILL = 0.92 -- the rig's height / turning width fills 92% of the box (6% margin top+bottom)
function M.on()
	local v = RS:FindFirstChild("PolishNov11")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
function M.light(vf)
	vf.Ambient = M.AMBIENT
	vf.LightColor = M.LIGHT
	vf.LightDirection = M.DIR
end
-- extents of a model that is already pivoted so its bounding-box centre is the turning centre (bcf = model:GetBoundingBox())
function M.extents(model, bcf)
	local c = bcf.Position
	local pts = {}
	local ymin, ymax, r = math.huge, -math.huge, 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.99 and d.Name ~= "HumanoidRootPart" then
			local h = d.Size / 2
			for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
				local p = d.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)) - c
				if p.Y < ymin then ymin = p.Y end
				if p.Y > ymax then ymax = p.Y end
				local rr = math.sqrt(p.X * p.X + p.Z * p.Z)
				if rr > r then r = rr end
				table.insert(pts, { rr, p.Y })
			end end end
		end
	end
	if ymin == math.huge then return nil end
	local mid = (ymin + ymax) / 2
	for _, q in ipairs(pts) do q[2] = math.abs(q[2] - mid) end
	return { ymin = ymin, ymax = ymax, h = ymax - ymin, mid = mid, r = r, pts = pts }
end
-- the preview camera (relative to the stage origin) so the whole turning rig fits a box of this aspect (width / height)
function M.camRel(ext, aspect, fov)
	local tv = math.tan(math.rad((fov or 30) / 2))
	local th = tv * math.max(0.2, aspect or 1)
	local f = M.FILL
	-- height: every corner stays inside even at the moment it swings closest to the camera (perspective makes near parts bigger)
	local kv = tv * f
	local dV = (ext.h / 2) / kv
	for _, q in ipairs(ext.pts or {}) do
		local need = q[1] + q[2] / kv
		if need > dV then dV = need end
	end
	-- width: the turning circle never crosses the side edges
	local kh = th * f
	local dH = ext.r * math.sqrt(1 + 1 / (kh * kh))
	local d = math.max(dV, dH)
	local y = ext.mid
	return CFrame.lookAt(Vector3.new(0, y, -d), Vector3.new(0, y, 0)), d
end
-- keep a ViewportFrame (Size 1,0,1,0 inside its parent) on whole UI points. Returns a disconnect function.
function M.snap(vf)
	local p = vf.Parent
	if not (p and p:IsA("GuiObject")) then return function() end end
	local busy = false
	local function upd()
		if busy or not vf.Parent then return end
		busy = true
		local P, S = p.AbsolutePosition, p.AbsoluteSize
		-- (UDim offsets are whole numbers and get multiplied by the menu's UIScale, so position by fractions of the parent instead)
		if S.X > 2 and S.Y > 2 then
			local x0, y0 = math.ceil(P.X - 0.001), math.ceil(P.Y - 0.001)
			local x1, y1 = math.floor(P.X + S.X + 0.001), math.floor(P.Y + S.Y + 0.001)
			vf.Position = UDim2.fromScale((x0 - P.X) / S.X, (y0 - P.Y) / S.Y)
			vf.Size = UDim2.fromScale(math.max(1, x1 - x0) / S.X, math.max(1, y1 - y0) / S.Y)
		end
		busy = false
	end
	local c1 = p:GetPropertyChangedSignal("AbsolutePosition"):Connect(upd)
	local c2 = p:GetPropertyChangedSignal("AbsoluteSize"):Connect(upd)
	-- (a tween on a menu, or a UIScale changing, does not always fire the signals above: look again twice a second while on screen)
	local lastP, lastS, acc = nil, nil, 0
	local c3 = game:GetService("RunService").Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then return end
		acc = 0
		if not vf.Parent then return end
		local P, S = p.AbsolutePosition, p.AbsoluteSize
		if P ~= lastP or S ~= lastS then lastP, lastS = P, S upd() end
	end)
	upd()
	return function() c1:Disconnect() c2:Disconnect() c3:Disconnect() vf.Position = UDim2.new() vf.Size = UDim2.fromScale(1, 1) end
end
function M.aspect(vf)
	local a = vf.AbsoluteSize
	return (a.Y > 1) and (a.X / a.Y) or 1
end
return M
````

## s0091-part-1

Path: `ReplicatedStorage/SOPSprint.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `3d60b048a2fce49b59225b7d4150fc9bc660b798956e7329960d8c9b9468e075`.

````lua
--!strict
-- SOPSprint (ReplicatedStorage ModuleScript) — Tab, lane C, Oct 14 2026.
-- Config + the pure stamina state machine shared by SprintServer (authority) and SprintClient (UI prediction).
-- Nothing here touches the world, so the server and the Lune tests run the exact same rules.
local Sprint = {}

Sprint.Config = {
	-- numbers from night/GUI-SYSTEM.md 6.13 (lane B): 16 -> 22, drain 18/s, refill 25/s after 0.8 s, off at 0, FOV +4
	SpeedMult = 22 / 16,      -- 16 -> 22 walk speed while sprinting (a Flash kit's bonus is multiplied too)
	NoStackWithBoosts = true, -- an item speed boost (Energy Drink...) already running = sprint adds nothing on top
	UseStamina = true,        -- false = unlimited sprint
	StaminaMax = 100,
	DrainPerSec = 18,         -- a full bar = ~5.5 s of running
	RegenPerSec = 25,         -- empty -> full in 4 s ...
	RegenDelay = 0.8,         -- ... starting 0.8 s after you stop sprinting
	ExhaustTurnsOff = true,   -- run the bar to 0 and sprint switches OFF (tap again to restart, once there's stamina)
	WindedRecover = 20,       -- after running dry you can't restart until the bar is back to 20
	MovingSpeed = 2,          -- studs/s of horizontal speed that counts as "running" (standing still never drains)
	AllowInLobby = false,     -- v258 (the owner 9:38 PM): no sprint and no shift lock in the lobby; both only in a round
	KeyboardMode = "toggle",  -- "toggle" (tap Shift) or "hold" (hold Shift)
	Keys = { "LeftShift" },   -- keyboard
	PadKeys = { "ButtonL3" }, -- controller: click the left stick (console standard)
	ShiftLockKeys = "LeftControl,RightControl", -- Shift belonged to Roblox shift-lock; it moves to Ctrl (nil = leave it)
	FovKick = 4,              -- camera FOV +4 while sprinting (0 = off). Never fights another script's FOV.
	TickRate = 10,            -- server updates per second
	RemoteName = "SOPSprintRequest",
}

export type State = { on: boolean, stamina: number, winded: boolean, sinceRun: number, active: boolean }

function Sprint.newState(): State
	return { on = false, stamina = Sprint.Config.StaminaMax, winded = false, sinceRun = math.huge, active = false }
end

-- may this state sprint right now (ignoring world eligibility)?
function Sprint.canRun(st: State, cfg: any?): boolean
	local c = cfg or Sprint.Config
	if not st.on then return false end
	if not c.UseStamina then return true end
	return not st.winded and st.stamina > 0
end

-- advance dt seconds. moving = the character is actually running; eligible = the world allows sprinting.
-- returns st.active (true = apply the speed boost now)
function Sprint.step(st: State, dt: number, moving: boolean, eligible: boolean, cfg: any?): boolean
	local c = cfg or Sprint.Config
	if dt < 0 or dt ~= dt then dt = 0 end
	if dt > 1 then dt = 1 end -- a server hitch never drains or refills more than 1 s at once
	local active = eligible and Sprint.canRun(st, c)
	if c.UseStamina then
		if active and moving then
			st.stamina = math.max(0, st.stamina - c.DrainPerSec * dt)
			st.sinceRun = 0
			if st.stamina <= 0 then
				st.winded = true
				active = false
				if c.ExhaustTurnsOff then st.on = false end
			end
		else
			st.sinceRun += dt
			if st.sinceRun >= c.RegenDelay and st.stamina < c.StaminaMax then
				st.stamina = math.min(c.StaminaMax, st.stamina + c.RegenPerSec * dt)
			end
		end
		if st.winded and st.stamina >= c.WindedRecover then st.winded = false end
	else
		st.stamina = c.StaminaMax
		st.winded = false
	end
	st.active = active
	return active
end

-- what a client may ask for: only a boolean. Anything else is ignored by the server.
function Sprint.parseRequest(v: any): boolean?
	if v == true or v == false then return v end
	return nil
end

return Sprint
````

## s0092-part-1

Path: `ReplicatedStorage/SOPWhiteKit.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5f64fa7e145fd222b2ed02c4198eb9e0056f4bf5d2628def1eddd40161f64c41`.

````lua
-- SOPWhiteKit (Tab, Nov 9 2026 overnight, SOP Test): ONE shared look for the Daily Rewards, Free Rolls (invite) and Settings panels.
-- Owner, Nov 8 11:00 PM: "make the Roll GUI, Daily Rewards GUI, Invite friends GUI and Settings GUI ... 1000000000x better".
-- His taste rules: WHITE panels (#FFFFFF, inner #F3F6FB), navy #1E2A4A text, slate #5A6785, gold #F5B73B, FredokaOne, one colour
-- scheme, roomy. Everything here is drawn from UI shapes (Frame / UICorner / UIStroke / UIGradient / UIScale); no new images.
-- LOOK ONLY: this module builds visuals and motion. It never reads or writes data, remotes or attributes.
-- Pieces: shell (pearl header band, gold hairline, medallion icon, title + sub, vector X, soft layered shadow, intro motion),
--   button (3D pill: drop, gradient face, gloss, shine sweep on hover, lift on hover, squish on press, optional icon),
--   rays (slow sunburst), glow (soft rings), sparkles (twinkling diamonds), bubbles (drifting pearl dots), loops (start/stop).
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local K = require(RS:WaitForChild("SopUI"))
local WK = {}
local hex, WHITE = K.hex, K.WHITE
local frame, corner, img, hit, new, tween = K.frame, K.corner, K.img, K.hit, K.new, K.tween
local FONT = K.FONT
WK.FONT = FONT
local touchOnly = UIS.TouchEnabled and not UIS.MouseEnabled
WK.touchOnly = touchOnly

local C = {
	navy = hex("1E2A4A"), slate = hex("5A6785"), faint = hex("9AA6BF"), line = hex("DCE2EC"), line2 = hex("E8EDF5"), area = hex("F3F6FB"), white = WHITE,
	pearl = hex("F7F9FD"), pearl2 = hex("EEF3FB"),
	sky = hex("4DA3FF"), skyL = hex("8CC4FF"), skyD = hex("2F86E6"), skyT = hex("E6F2FF"),
	gold = hex("F5B73B"), goldL = hex("FFD67A"), goldD = hex("D9901A"), goldT = hex("FFF4DC"), goldInk = hex("A8650C"), orange = hex("F08A24"),
	teal = hex("20C997"), tealD = hex("12A47A"), tealT = hex("DDF7EE"), roll = hex("3D8BFF"), rollT = hex("E3EEFF"),
	off = hex("D5DCE8"), red = hex("FF4D6D"), redT = hex("FFE5EA"),
}
WK.C = C
WK.RAR = { COMMON = hex("9AA8BF"), RARE = hex("3D8BFF"), EPIC = hex("A259FF"), LEGENDARY = hex("FFB300"), MYTHICAL = hex("FF4D6D"), CELESTIAL = hex("36D6E7") }
function WK.tint(c, a) return c:Lerp(WHITE, a or 0.85) end
function WK.shade(c, a) return c:Lerp(hex("1E2A4A"), a or 0.25) end
local tint, shade = WK.tint, WK.shade

function WK.stroke(p, t, col, tr)
	local s = new("UIStroke", { Thickness = t, Color = col or C.line, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
	if tr then s.Transparency = tr end
	return s
end
local stroke = WK.stroke
function WK.grad(o, cols, rot, stops)
	local kp = {}
	for i, c in ipairs(cols) do table.insert(kp, ColorSequenceKeypoint.new(stops and stops[i] or ((i - 1) / math.max(1, #cols - 1)), c)) end
	return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new(kp) }, o)
end
local grad = WK.grad
function WK.fade(o, pts, rot)
	local kp = {}
	for _, p in ipairs(pts) do table.insert(kp, NumberSequenceKeypoint.new(p[1], p[2])) end
	return new("UIGradient", { Rotation = rot or 0, Transparency = NumberSequence.new(kp) }, o)
end
local fade = WK.fade
function WK.text(parent, p)
	return new("TextLabel", { Name = p.name or "Text", BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size or 22,
		TextColor3 = p.color or C.navy, Size = UDim2.fromOffset(p.w or 100, p.h or 30), Position = UDim2.fromOffset(p.x or 0, p.y or 0), AnchorPoint = p.anchor or Vector2.zero,
		TextXAlignment = p.alignX or Enum.TextXAlignment.Center, TextYAlignment = p.alignY or Enum.TextYAlignment.Center,
		TextWrapped = p.wrap or false, ZIndex = p.z or 10, TextTransparency = p.tt or 0 }, parent)
end
local text = WK.text
function WK.fit(l, maxSize, minSize, maxW)
	local s = maxSize
	while s > minSize and K.textW(l.Text, s) > maxW do s -= 1 end
	l.TextSize = s
end
-- text with a soft light "emboss" copy 2 px below (reads printed-on, not flat)
function WK.etext(parent, p)
	local shadowP = table.clone(p)
	shadowP.name = (p.name or "Text") .. "Emboss"
	shadowP.color = p.emboss or C.line
	shadowP.y = (p.y or 0) + (p.drop or 2)
	shadowP.z = (p.z or 10) - 1
	local d = text(parent, shadowP)
	local l = text(parent, p)
	l:GetPropertyChangedSignal("Text"):Connect(function() d.Text = l.Text end)
	l:GetPropertyChangedSignal("TextSize"):Connect(function() d.TextSize = l.TextSize end)
	l:GetPropertyChangedSignal("Visible"):Connect(function() d.Visible = l.Visible end)
	return l, d
end

-- ===== loops: looping tweens that run only while a panel is open (and never with ReducedMotion) =====
function WK.loops()
	local L = { list = {}, fns = {}, on = false }
	function L.add(obj, prop, from, to, t, style, rev, delay)
		table.insert(L.list, { obj = obj, prop = prop, from = from, to = to, t = t, style = style or Enum.EasingStyle.Linear, rev = rev ~= false, delay = delay or 0 })
	end
	-- fn(start:boolean) for custom loops (task loops check L.gen)
	function L.fn(f) table.insert(L.fns, f) end
	L.gen = 0
	function L.stop()
		L.on = false
		L.gen += 1
		for _, l in ipairs(L.list) do if l.tw then l.tw:Cancel() l.tw = nil end pcall(function() l.obj[l.prop] = l.from end) end
		for _, f in ipairs(L.fns) do pcall(f, false) end
	end
	function L.start()
		L.stop()
		if K.reduced() then return end
		L.on = true
		for _, l in ipairs(L.list) do
			l.obj[l.prop] = l.from
			l.tw = tween(l.obj, l.t, { [l.prop] = l.to }, l.style, Enum.EasingDirection.InOut, -1, l.rev, l.delay)
		end
		for _, f in ipairs(L.fns) do pcall(f, true) end
	end
	return L
end

-- ===== decorative shapes =====
-- soft glow: concentric discs fading out
function WK.glow(parent, cx, cy, r, col, z, strength)
	local g = frame(parent, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(r * 2, r * 2), ZIndex = z })
	local s = strength or 1
	for i, k in ipairs({ { 1, 0.93 }, { 0.78, 0.88 }, { 0.56, 0.82 } }) do
		local d = frame(g, { Name = "Ring" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(k[1], k[1]),
			BackgroundColor3 = col, BackgroundTransparency = 1 - (1 - k[2]) * s, ZIndex = z })
		corner(d, 999)
	end
	return g
end
-- sunburst: n soft beams through the centre, rotate with loops.add(rays, "Rotation", 0, 360, 24, Linear, false)
function WK.rays(parent, cx, cy, r, col, z, n, alpha)
	local holder = frame(parent, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(r * 2, r * 2), ZIndex = z })
	n = n or 8
	for i = 0, n - 1 do
		local b = frame(holder, { Name = "Beam" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, math.max(8, r * 0.28)),
			BackgroundColor3 = col, BackgroundTransparency = 0, Rotation = i * (180 / n), ZIndex = z })
		corner(b, math.floor(r * 0.14))
		fade(b, { { 0, 1 }, { 0.22, 1 - (alpha or 0.22) * 0.4 }, { 0.5, 1 - (alpha or 0.22) }, { 0.78, 1 - (alpha or 0.22) * 0.4 }, { 1, 1 } }, 0)
	end
	return holder
end
-- one twinkling diamond (a rotated rounded square with a bright core)
function WK.sparkle(parent, x, y, s, col, z)
	local w = frame(parent, { Name = "Sparkle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s), Rotation = 45, ZIndex = z })
	local sc = new("UIScale", { Scale = 1 }, w)
	local d = frame(w, { Name = "D", Size = UDim2.fromScale(1, 1), BackgroundColor3 = col or C.gold, ZIndex = z })
	corner(d, math.max(1, math.floor(s * 0.22)))
	local core = frame(w, { Name = "Core", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.42), BackgroundColor3 = WHITE, ZIndex = z })
	corner(core, 999)
	return w, sc, d
end
-- a field of sparkles in a rect, twinkling out of phase
function WK.sparkleField(parent, L, rect, n, cols, z, seed)
	local rng = Random.new(seed or 7)
	for i = 1, n do
		local s = rng:NextInteger(7, 15)
		local x = rect.x + rng:NextNumber() * rect.w
		local y = rect.y + rng:NextNumber() * rect.h
		local w, sc, d = WK.sparkle(parent, x, y, s, cols[(i - 1) % #cols + 1], z)
		local t = 0.9 + rng:NextNumber() * 1.1
		local dl = rng:NextNumber() * 1.6
		L.add(sc, "Scale", 0.35, 1.05, t, Enum.EasingStyle.Sine, true, dl)
		L.add(w, "Rotation", 45, 135, t * 2, Enum.EasingStyle.Sine, true, dl)
		L.add(d, "BackgroundTransparency", 0.65, 0.05, t, Enum.EasingStyle.Sine, true, dl)
	end
end
-- drifting pearl bubbles (soft discs that float up and down)
function WK.bubbles(parent, L, rect, n, col, z, seed)
	local rng = Random.new(seed or 3)
	for i = 1, n do
		local r = rng:NextInteger(14, 46)
		local x = rect.x + rng:NextNumber() * rect.w
		local y = rect.y + rng:NextNumber() * rect.h
		local b = frame(parent, { Name = "Bubble", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(r, r),
			BackgroundColor3 = col, BackgroundTransparency = 0.82 + rng:NextNumber() * 0.1, ZIndex = z })
		corner(b, 999)
		local rim = stroke(b, 1.5, WHITE, 0.4)
		L.add(b, "Position", UDim2.fromOffset(x, y), UDim2.fromOffset(x + rng:NextInteger(-10, 10), y - rng:NextInteger(8, 18)), 2.2 + rng:NextNumber() * 2, Enum.EasingStyle.Sine, true, rng:NextNumber())
	end
end

-- ===== the vector X (two rounded bars; no image) =====
function WK.closeX(parent, x, y, z, onClick, size)
	size = size or 54
	local wrap = frame(parent, { Name = "CloseXW", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), ZIndex = z })
	local sc = new("UIScale", { Scale = 1 }, wrap)
	local dsk = frame(wrap, { Name = "Disc", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.area, ZIndex = z })
	corner(dsk, 999)
	local st = stroke(dsk, 2, C.line)
	local cross = frame(wrap, { Name = "Cross", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
	local bars = {}
	for i, rot in ipairs({ 45, -45 }) do
		local b = frame(cross, { Name = "Bar" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.floor(size * 0.44), math.max(4, math.floor(size * 0.09))),
			BackgroundColor3 = C.navy, Rotation = rot, ZIndex = z + 1 })
		corner(b, 3)
		bars[i] = b
	end
	local b = hit(wrap, "Close", z + 3)
	-- v(Nov 9 layout pass): on touch screens a scaled-down panel left this X about 23-26 px wide on phones (too small to tap).
	-- The X itself is unchanged; only its invisible tap area grows to at least 48 px on screen, centred on the X.
	do
		local okDP, DP = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile", 5)) end)
		local function pad()
			local touch = okDP and type(DP) == "table" and (DP.IsPhone or DP.IsTablet or DP.IsTouch)
			local a = wrap.AbsoluteSize.X
			if touch and a > 2 and a < 48 then
				local k = math.min(2.2, 48 / a)
				b.AnchorPoint = Vector2.new(0.5, 0.5)
				b.Position = UDim2.fromScale(0.5, 0.5)
				b.Size = UDim2.fromScale(k, k)
			elseif b.Size ~= UDim2.fromScale(1, 1) then
				b.AnchorPoint = Vector2.new(0, 0)
				b.Position = UDim2.fromScale(0, 0)
				b.Size = UDim2.fromScale(1, 1)
			end
		end
		wrap:GetPropertyChangedSignal("AbsoluteSize"):Connect(pad)
		task.defer(pad)
	end
	local function hov(on)
		tween(cross, 0.18, { Rotation = on and 90 or 0 }, Enum.EasingStyle.Back)
		tween(sc, 0.14, { Scale = on and 1.08 or 1 }, Enum.EasingStyle.Back)
		tween(dsk, 0.14, { BackgroundColor3 = on and C.redT or C.area })
		tween(st, 0.14, { Color = on and tint(C.red, 0.5) or C.line })
		for _, bb in ipairs(bars) do tween(bb, 0.14, { BackgroundColor3 = on and C.red or C.navy }) end
	end
	if not touchOnly then
		b.MouseEnter:Connect(function() hov(true) end)
		b.MouseLeave:Connect(function() hov(false) end)
	end
	b.SelectionGained:Connect(function() hov(true) end)
	b.SelectionLost:Connect(function() hov(false) end)
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.86 }) end)
	b.Activated:Connect(function() hov(false) if onClick then onClick() end end)
	return wrap, b
end

-- ===== 3D pill button =====
local LOOKS = {
	gold = { hex("FFDB7E"), C.gold, C.orange, hex("C77812"), hex("A35F08") },
	teal = { hex("6BE6C1"), C.teal, C.tealD, hex("0C7F5E"), hex("0B7656") },
	sky = { C.skyL, C.sky, C.skyD, hex("2263B5"), hex("1F5BA8") },
	pink = { hex("FF9BB0"), hex("FF6B88"), hex("E2435F"), hex("B12A44"), hex("A3263E") },
	grey = { hex("EEF1F6"), hex("DEE3EC"), hex("C6CEDC"), hex("A9B3C6"), hex("8D99B3") },
	white = { WHITE, hex("F7F9FC"), hex("EAEFF7"), hex("C9D2E1"), hex("5A6785") },
}
WK.LOOKS = LOOKS
function WK.button(parent, o)
	local w, h, z = o.w, o.h, o.z or 10
	local wrap = frame(parent, { Name = o.name or "Button", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(o.x + w / 2, o.y + h / 2), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local sc = new("UIScale", { Scale = 1 }, wrap)
	local r = math.floor(h / 2)
	local d = frame(wrap, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.skyD, ZIndex = z })
	corner(d, r)
	local soft = frame(wrap, { Name = "Soft", Position = UDim2.fromOffset(4, 12), Size = UDim2.new(1, -8, 1, 0), BackgroundColor3 = C.navy, BackgroundTransparency = 0.9, ZIndex = z - 1 })
	corner(soft, r)
	local face = frame(wrap, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = z + 1 })
	corner(face, r)
	local g = grad(face, { C.skyL, C.sky, C.skyD }, 90, { 0, 0.5, 1 })
	local fst = stroke(face, 2, WHITE, 0.55)
	local gl = frame(face, { Name = "Gloss", Position = UDim2.fromOffset(math.floor(h * 0.3), 4), Size = UDim2.new(1, -math.floor(h * 0.6), 0.4, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, ZIndex = z + 2 })
	corner(gl, math.floor(h / 4))
	local shine = frame(face, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 3 })
	local shineG = fade(shine, { { 0, 1 }, { 0.4, 1 }, { 0.5, 0.45 }, { 0.6, 1 }, { 1, 1 } }, 20)
	shineG.Offset = Vector2.new(-1.3, 0)
	local iconW = 0
	local icon
	if o.icon then
		iconW = math.floor(h * 0.62)
		icon = img(face, o.icon, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(iconW, iconW), ZIndex = z + 4 })
	end
	local size = o.size or math.floor(h * 0.48)
	local t = text(face, { name = "Text", text = o.label or "", x = 0, y = -1, w = w, h = h, size = size, color = WHITE, z = z + 5 })
	local tStroke = stroke(t, 2.5, C.skyD)
	tStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	local b = hit(wrap, "Hit", z + 8)
	local api = { wrap = wrap, face = face, text = t, btn = b, scale = sc, icon = icon, enabled = true }
	local function layout()
		local tw = K.textW(t.Text, t.TextSize)
		local total = tw + (icon and (iconW + 8) or 0)
		local x0 = math.floor((w - total) / 2)
		if icon then icon.Position = UDim2.new(0, x0, 0.5, 0) end
		t.Size = UDim2.fromOffset(tw + 6, h)
		t.Position = UDim2.fromOffset(x0 + (icon and (iconW + 8) or 0) - 3, -1)
	end
	function api.set(s)
		t.Text = s
		WK.fit(t, size, 12, w - 30 - (icon and iconW + 8 or 0))
		layout()
	end
	function api.setLook(k)
		local L = LOOKS[k] or LOOKS.sky
		g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, L[1]), ColorSequenceKeypoint.new(0.5, L[2]), ColorSequenceKeypoint.new(1, L[3]) })
		d.BackgroundColor3 = L[4]
		tStroke.Color = L[5]
		if k == "white" then t.TextColor3 = C.navy tStroke.Transparency = 1 else t.TextColor3 = WHITE tStroke.Transparency = 0 end
		if k == "grey" then tStroke.Transparency = 0.25 end
		api.look = k
	end
	api.setLook(o.kind or "sky")
	api.set(o.label or "")
	local hov = false
	local function lift(on)
		hov = on
		tween(face, 0.14, { Position = UDim2.fromOffset(0, on and -3 or 0) }, Enum.EasingStyle.Quad)
	end
	local function sweep()
		if K.reduced() then return end
		shineG.Offset = Vector2.new(-1.3, 0)
		tween(shineG, 0.5, { Offset = Vector2.new(1.3, 0) }, Enum.EasingStyle.Quad)
	end
	api.sweep = sweep
	if not touchOnly then
		b.MouseEnter:Connect(function() lift(true) sweep() tween(sc, 0.14, { Scale = 1.04 }, Enum.EasingStyle.Back) end)
	end
	b.SelectionGained:Connect(function() lift(true) sweep() tween(sc, 0.14, { Scale = 1.04 }, Enum.EasingStyle.Back) end)
	b.SelectionLost:Connect(function() lift(false) tween(sc, 0.1, { Scale = 1 }) end)
	b.MouseLeave:Connect(function() lift(false) tween(sc, 0.1, { Scale = 1 }) tween(wrap, 0.12, { Size = UDim2.fromOffset(w, h) }) end)
	b.MouseButton1Down:Connect(function()
		tween(face, 0.05, { Position = UDim2.fromOffset(0, 4) })
		tween(wrap, 0.06, { Size = UDim2.fromOffset(w * 1.04, h * 0.88) }, Enum.EasingStyle.Quad)
	end)
	b.MouseButton1Up:Connect(function()
		tween(face, 0.14, { Position = UDim2.fromOffset(0, (hov and not touchOnly) and -3 or 0) }, Enum.EasingStyle.Back)
		tween(wrap, 0.24, { Size = UDim2.fromOffset(w, h) }, Enum.EasingStyle.Back)
	end)
	return api
end

-- hover / press feedback for any card-like slot (slot has a UIScale sc; b is its hit button)
function WK.press(b, sc, onHover)
	if not touchOnly then
		b.MouseEnter:Connect(function() tween(sc, 0.14, { Scale = 1.035 }, Enum.EasingStyle.Back) if onHover then onHover(true) end end)
		b.MouseLeave:Connect(function() tween(sc, 0.12, { Scale = 1 }) if onHover then onHover(false) end end)
	end
	b.SelectionGained:Connect(function() tween(sc, 0.14, { Scale = 1.035 }, Enum.EasingStyle.Back) if onHover then onHover(true) end end)
	b.SelectionLost:Connect(function() tween(sc, 0.12, { Scale = 1 }) if onHover then onHover(false) end end)
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.95 }) end)
	b.MouseButton1Up:Connect(function() tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back) end)
end

-- a soft rounded chip: icon + text
function WK.chip(parent, o)
	local f = frame(parent, { Name = o.name or "Chip", Position = UDim2.fromOffset(o.x, o.y), Size = UDim2.fromOffset(o.w, o.h), BackgroundColor3 = o.bg or C.goldT, ZIndex = o.z or 10 })
	corner(f, math.floor(o.h / 2))
	stroke(f, 1.5, o.line or tint(C.gold, 0.45))
	local ic
	if o.icon then ic = img(f, o.icon, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(o.h - 12, o.h - 12), ZIndex = (o.z or 10) + 1 }) end
	local t = text(f, { name = "Text", text = o.text or "", x = o.icon and (o.h - 2) or 0, y = 0, w = o.w - (o.icon and (o.h + 6) or 0), h = o.h, size = o.size or 20,
		color = o.color or C.goldInk, z = (o.z or 10) + 1 })
	return f, t, ic
end

-- ===== the shell: restyles a SopUI K.panel ctx into the white pearl look =====
-- o: title, sub, icon, accent (Color3), headerH (104), W, H (the K.panel design size), loops (WK.loops())
function WK.shell(ctx, o)
	local panel, pop = ctx.panel, ctx.pop
	local W, H = ctx.W, ctx.H
	local IW = W - 10
	local HH = o.headerH or 104
	local acc = o.accent or C.gold
	local L = o.loops
	panel.BackgroundColor3 = WHITE
	for _, c in ipairs(panel:GetChildren()) do
		if c:IsA("UIStroke") then c.Thickness = 2 c.Color = C.line end
		if c:IsA("UICorner") then c.CornerRadius = UDim.new(0, 30) end
	end
	local dpp = pop:FindFirstChild("PanelDrop")
	if dpp then dpp.BackgroundColor3 = C.navy dpp.BackgroundTransparency = 0.88 dpp.Position = UDim2.fromOffset(0, 12) local cc = dpp:FindFirstChildOfClass("UICorner") if cc then cc.CornerRadius = UDim.new(0, 36) end end
	for i, k in ipairs({ { 10, 0.95 }, { 22, 0.965 }, { 38, 0.978 } }) do
		local s = frame(pop, { Name = "SoftShadow" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 10 + i * 3), Size = UDim2.new(1, k[1] * 2, 1, k[1] * 2),
			BackgroundColor3 = C.navy, BackgroundTransparency = k[2], ZIndex = 1 })
		corner(s, 36 + k[1])
	end
	if ctx.title then ctx.title.Visible = false local td = ctx.title.Parent:FindFirstChild("TitleDrop") if td then td.Visible = false end end
	local oldX = pop:FindFirstChild("CloseX")
	if oldX then oldX.Visible = false end
	local oldIcon = pop:FindFirstChild("TitleIcon")
	if oldIcon then oldIcon.Visible = false end
	local tst = pop:FindFirstChild("Toast")
	if tst then tst.AnchorPoint = Vector2.new(0.5, 1) tst.Position = UDim2.new(0.5, 0, 0, -10) end
	local Z = 6
	-- header band: pearl gradient tinted by the accent, drifting bubbles, gold hairline
	-- (UICorner does not clip children: the band has its own rounded top + a square filler under it, same horizontal gradient)
	local header = frame(panel, { Name = "PearlHeader", Size = UDim2.new(1, 0, 0, HH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z - 2 })
	corner(header, 30)
	local hcols = { WHITE, tint(acc, 0.9), tint(acc, 0.78) }
	grad(header, hcols, 0, { 0, 0.55, 1 })
	local hfill = frame(panel, { Name = "PearlHeaderFill", Position = UDim2.fromOffset(0, HH - 34), Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = WHITE, ZIndex = Z - 2 })
	grad(hfill, hcols, 0, { 0, 0.55, 1 })
	if L then WK.bubbles(header, L, { x = IW * 0.42, y = 24, w = IW * 0.4, h = HH - 52 }, 7, WHITE, Z - 1, o.seed or 5) end
	-- a slow sheen that crosses the header once on open
	local sheen = frame(header, { Name = "Sheen", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z })
	local sheenG = fade(sheen, { { 0, 1 }, { 0.42, 1 }, { 0.5, 0.35 }, { 0.58, 1 }, { 1, 1 } }, 25)
	sheenG.Offset = Vector2.new(-1.4, 0)
	local hair = frame(panel, { Name = "GoldHairline", Position = UDim2.fromOffset(0, HH - 2), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = C.gold, ZIndex = Z })
	grad(hair, { C.goldL, C.gold, C.orange, C.gold, C.goldL }, 0)
	fade(hair, { { 0, 1 }, { 0.12, 0.1 }, { 0.88, 0.1 }, { 1, 1 } }, 0)
	-- medallion
	local MS = 78
	local med = frame(panel, { Name = "Medallion", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28 + MS / 2, HH / 2), Size = UDim2.fromOffset(MS, MS), ZIndex = Z + 1 })
	local medSc = new("UIScale", { Scale = 1 }, med)
	local ring = frame(med, { Name = "Ring", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
	corner(ring, 999)
	local rs = stroke(ring, 4, WHITE)
	grad(rs, { C.goldL, C.gold, C.orange }, 45)
	local inner = frame(med, { Name = "Inner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.82), BackgroundColor3 = WHITE, ZIndex = Z + 2 })
	corner(inner, 999)
	grad(inner, { tint(acc, 0.7), tint(acc, 0.88) }, 90)
	local icon
	if o.icon then
		icon = img(med, o.icon, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), Rotation = -6, ZIndex = Z + 3 })
		if L then
			if o.iconSpin then icon.Rotation = 0 L.add(icon, "Rotation", 0, 360, o.iconSpin, Enum.EasingStyle.Linear, false)
			else L.add(icon, "Rotation", -6, 6, 1.9, Enum.EasingStyle.Sine, true) end
		end
	end
	if L then
		local gsp = WK.sparkle(med, MS - 6, 8, 12, WHITE, Z + 4)
		L.add(gsp, "Rotation", 45, 225, 3.2, Enum.EasingStyle.Sine, true)
	end
	local tx = 28 + MS + 18
	local title = WK.etext(panel, { name = "Title", text = o.title or "", x = tx, y = math.floor(HH / 2) - 36, w = 520, h = 46, size = 40, color = C.navy, z = Z + 2,
		alignX = Enum.TextXAlignment.Left, emboss = WHITE, drop = 2 })
	local sub = text(panel, { name = "Sub", text = o.sub or "", x = tx + 2, y = math.floor(HH / 2) + 10, w = o.subW or 560, h = 24, size = 18, color = C.slate, z = Z + 2,
		alignX = Enum.TextXAlignment.Left })
	WK.fit(sub, 18, 13, o.subW or 560)
	-- X
	local xw = WK.closeX(panel, IW - 46, HH / 2, Z + 6, function() ctx.close() end, 54)
	local api = { header = header, HH = HH, IW = IW, IH = H - 10, title = title, sub = sub, medal = med, icon = icon, Z = Z, closeW = xw, accent = acc }
	-- intro motion, called from the view's onOpen: medallion pops, header sheen crosses, the body content rises
	function api.intro(bodyItems)
		if K.reduced() then return end
		medSc.Scale = 0.4
		tween(medSc, 0.42, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.05)
		sheenG.Offset = Vector2.new(-1.4, 0)
		tween(sheenG, 1.1, { Offset = Vector2.new(1.4, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, false, 0.12)
		api.home = api.home or {}
		for i, it in ipairs(bodyItems or {}) do
			api.home[it] = api.home[it] or it.Position
			local target = api.home[it]
			it.Position = target + UDim2.fromOffset(0, 26)
			tween(it, 0.36, { Position = target }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, 0.03 + (i - 1) * 0.045)
		end
	end
	return api
end

return WK
````

## s0093-part-1

Path: `ReplicatedStorage/SOPWhiteSkin.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `2d8efbc80777aee9948059bdd43a0f0076795f78beba0ec85e9875c55d4b664c`.

````lua
-- SOPWhiteSkin (Tab, Nov 10 2026 overnight, GUI part 2, SOP Test): puts a SopUI-built view (the Shop-kit cards, outlined
-- text, lime pills) into the ONE white look the Daily / Settings / How to Play panels use (SOPWhiteKit): white and soft-tinted
-- cards with a thin #DCE2EC line, navy #1E2A4A FredokaOne text with no ink outline, gold #F5B73B for the active tab / main
-- button / progress fill, rarity tints for rarity cards. Owner, Nov 9 10:57 PM: "all the mostly GUIS so they all have the same
-- vibe and look like they were all from the same person".
-- LOOK ONLY: it re-colours instances a view already built. It never reads or writes a remote, a value or a button's wiring.
-- Use (inside a view, right after K.panel):  local WS = require(RS.SOPWhiteSkin); WS.wrap(ctx)   then at the end: WS.skin(ctx.panel)
-- ROLLBACK: remove the two WS lines from the view (its own Shop-kit look comes back).
local RS = game:GetService("ReplicatedStorage")
local K = require(RS:WaitForChild("SopUI"))
local WK = require(RS:WaitForChild("SOPWhiteKit"))
local C = WK.C
local hex, WHITE = K.hex, K.WHITE
local WS = {}
local tint = WK.tint
local function near(a, b, e) return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < (e or 0.08) end
local INK = K.INK
local DARKS = { INK, hex("0A0A19"), Color3.fromRGB(10, 10, 25), hex("33304A"), Color3.new(0, 0, 0) }
local function isDark(c) for _, d in ipairs(DARKS) do if near(c, d, 0.1) then return true end end return false end
local RARMAP = { blue = WK.RAR.RARE, purple = WK.RAR.EPIC, pink = WK.RAR.MYTHICAL, teal = WK.RAR.CELESTIAL, mint = WK.RAR.COMMON,
	red = C.red, sky = C.sky, orange = C.orange }
WS.ACCENT = {}
-- 3 colours (top, 55 %, bottom) for a SopUI palette name, in the white look
function WS.cols(pal)
	if pal == "green" or pal == "lime" then return { hex("FFDB7E"), C.gold, hex("F5A524") }, C.goldD end -- active / main button = gold
	if pal == "grey" then return { WHITE, hex("F7F9FC"), hex("EEF2F8") }, C.line end
	if pal == "dark" then return { hex("EEF1F6"), hex("E2E7EF"), hex("D5DCE8") }, C.off end
	if pal == "gold" then return { hex("FFF7E3"), hex("FFEBC0"), hex("FFDC8A") }, tint(C.gold, 0.25) end
	local mid
	if type(pal) == "table" then mid = hex(pal[2]) elseif RARMAP[pal] then mid = RARMAP[pal] else mid = K.cols3(pal)[2] end
	return { tint(mid, 0.9), tint(mid, 0.8), tint(mid, 0.68) }, tint(mid, 0.35)
end
function WS.seq(pal) local c = WS.cols(pal) return K.seq(c, { 0, 0.55, 1 }) end
local function mark(o) pcall(function() o:SetAttribute("WS", true) end) end
-- wrap the ctx builders so every card / pill / bar / setPal of this view is drawn white from the start
function WS.wrap(ctx)
	local card0, setPal0, bar0 = ctx.card, ctx.setPal, ctx.bar
	function ctx.card(parent, x, y, w, h, pal, o)
		local c = card0(parent, x, y, w, h, pal, o)
		local real = c.stroke
		real.Thickness = 2
		local _, line = WS.cols(pal)
		real.Color = line
		mark(real)
		c.stroke = Instance.new("UIStroke") -- the hover tween's ink colour lands on this spare, the real line stays light
		c.wsStroke = real
		c.grad.Color = WS.seq(pal)
		for _, d in ipairs(c.face:GetChildren()) do
			if d.Name == "Shade" and d:IsA("Frame") then d.Visible = false end
		end
		local drop = c.slot:FindFirstChild("Drop", true)
		if drop and drop:IsA("Frame") then drop.BackgroundColor3 = C.navy drop.BackgroundTransparency = 0.9 mark(drop) end
		return c
	end
	function ctx.setPal(c, pal)
		if c.wsStroke then c.grad.Color = WS.seq(pal) local _, line = WS.cols(pal) c.wsStroke.Color = line else setPal0(c, pal) end
	end
	function ctx.bar(parent, x, y, w, h, o)
		local b = bar0(parent, x, y, w, h, o)
		b.track.BackgroundColor3 = C.line2
		mark(b.track)
		for _, s in ipairs(b.track:GetChildren()) do if s:IsA("UIStroke") then s.Thickness = 2 s.Color = C.line mark(s) end end
		local g = b.fill:FindFirstChildOfClass("UIGradient")
		if g then g.Color = K.seq({ C.goldL, C.gold, hex("F5A524") }, { 0, 0.55, 1 }) end
		return b
	end
end
-- one instance into the white look (text without ink outline + navy, thin light lines, soft drops)
local function one(d)
	if d:GetAttribute("WS") then return end
	if d:IsA("TextLabel") or d:IsA("TextButton") then
		if d.Name:sub(-4) == "Drop" and isDark(d.TextColor3) then
			d.TextTransparency = 1
			for _, s in ipairs(d:GetChildren()) do if s:IsA("UIStroke") then s.Enabled = false end end
			return
		end
		local outlined = false
		for _, s in ipairs(d:GetChildren()) do if s:IsA("UIStroke") and isDark(s.Color) then s.Enabled = false outlined = true end end
		local last = nil
		local function recol()
			local c = d.TextColor3
			if last and c == last then return end
			if near(c, WHITE, 0.1) then d.TextColor3 = C.navy
			elseif near(c, hex("6E6A8F"), 0.1) then d.TextColor3 = C.slate
			elseif near(c, K.NAVY, 0.1) then d.TextColor3 = C.navy
			elseif outlined and not near(c, C.navy, 0.1) and not near(c, C.slate, 0.1) then d.TextColor3 = c:Lerp(C.navy, 0.3) end -- coloured words lost their ink outline: a touch darker so they read on white
			last = d.TextColor3
		end
		recol()
		d:GetPropertyChangedSignal("TextColor3"):Connect(recol)
	elseif d:IsA("UIStroke") then
		local p = d.Parent
		if p and (p:IsA("Frame") or p:IsA("ImageLabel") or p:IsA("ScrollingFrame")) and isDark(d.Color) then
			d.Color = C.line
			d.Thickness = math.min(d.Thickness, 2)
		end
	elseif d:IsA("Frame") then
		if (d.Name == "Drop" or d.Name == "PanelDrop") and isDark(d.BackgroundColor3) then d.BackgroundColor3 = C.navy d.BackgroundTransparency = math.max(d.BackgroundTransparency, 0.9) end
		if near(d.BackgroundColor3, Color3.fromRGB(42, 39, 71), 0.05) then d.BackgroundColor3 = C.line2 end
	end
end
WS.one = one
function WS.skin(root)
	for _, d in ipairs(root:GetDescendants()) do one(d) end
	root.DescendantAdded:Connect(function(d) task.defer(function() if d.Parent then one(d) end end) end)
end
return WS
````
