-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ServerScriptService.SwimmerDashServer (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SwimmerDashServer (Tab, SOP Test, Oct 23 2026): SWIMMER's blessing "Water Dash".
-- the owner 10:16 AM: "swimmer can't jump or get above the water when it's in there, a good fix would be swimmer having an ability to
-- dash and kinda swirl in the water forward then jump up highly ... make it visually appealing and good".
-- In the water, press the blessing (Q / Y / the BLESSING button): she CORKSCREWS forward through the sea (0.5 s, ~44 studs, spinning
-- on her long axis with a double-helix water trail, bubbles and foam rings), then BURSTS out of the sea in a geyser and rockets up
-- in a spinning spiral high over the pillar tops, front-flips at the top and drops onto the pillar she was facing (the camera's
-- look direction picks it, within 75 degrees; a gentle assist puts her a few studs in from its edge). No pillar ahead: the nearest
-- one within 175 studs any way round; nothing in reach at all (everything collapsed / under water): a big arc back into the sea.
-- On land the button just says "Only in the water!" (no cooldown spent). Cooldown 24 s from the press ("DASH" on the button while
-- she flies). JUMP in the water (Space / the jump button) = a dolphin hop up out of the sea and back in (WaterDeath pins a Swimmer
-- in its swim band under the surface every 0.1 s, so before this she could never get out).
-- Server-driven flight like Berserker's leap / the Tank's Belly Flop: the server owns her body for the flight (AlignPosition +
-- AlignOrientation, rigid), the path is checked against every pillar so it never clips a capital. Hooks: UseKitAbility beside
-- KitAbilityHandler (its kind "waterdash" has no entry there) - KitAbilityUI / SOPActionHUD / WaterDeath / WaterImmune untouched;
-- the water meter drains exactly as before (only while she is in the water). Cooldown messages carry failMsg = true (no generic
-- cast sound); the look (anims, trail, splash, geyser) is from here, the owner's FOV kick from StarterPlayerScripts.SwimmerDashClient.
-- Numbers: ReplicatedStorage.KitAbilities.Swimmer (cooldown) + CFG below.
-- v521 (Tab, Oct 27 2026; the owner 6:56 PM "improve her dash in the water animations and ability ... improve the vfx and effects"):
-- new DashSwim burst anim for the underwater part (pull-out stroke + dolphin kicks, body flat, arms locked forward) replaces the
-- looping Swirl; 1 smooth roll instead of 2 (SWIRL_SPINS 2 -> 1), snappier start (swirl ease 0.35u+0.65u^2 -> 0.55u+0.45u^2);
-- cleaner VFX: a splash + bubble pop where she kicks off, a foam wake on the surface over her path (other players see where she
-- is going), one underwater ring instead of ~7, lighter trails / particle counts at the breach and the landing. Cooldown (14),
-- distance, range, targeting unchanged. Rollback = v520's copy in ServerStorage.SOPv521_Removed.
-- v522 (Tab, Oct 27 2026; the owner 7:27 PM "why does it teleport her back to the pillar bro? It should just launch her up super high,
-- high enough that if she's next to a pillar she can get back on it"): NO pillar targeting any more. After the underwater burst
-- (unchanged) she breaches (0.08 s, straight up to the line + 4.5) and the server lets go of her body: a real velocity straight up
-- (sqrt(2 g h) to an apex 20 studs over the tallest live pillar top, feet level; 186 at the base sea = ~268 studs/s) plus 12 studs/s
-- along her aim; the server simulates the rise (plain physics) and hands her body to her own client once she is above every capital
-- -> normal gravity + normal air control: the PLAYER steers onto a top or drops back in the sea. Only guard: ending the swim under / within 9 studs of a capital's overhang (she would bonk it on the way up) moves the
-- end of the swim out to 9 studs from it (<= 20 studs).
-- The geyser is about half size and quicker (72 -> 34 tall, 7 -> 3.6 wide, ~1.0 -> ~0.6 s). Rollback = v521's copy in
-- ServerStorage.SOPv522_Removed.
-- ROLLBACK: disable this script + SwimmerDashClient and restore KitAbilities / KitRigs.Swimmer.Animate from ServerStorage.SOPv428_Removed.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Swimmer"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))

local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 24, -- v526 (the owner 8:44 PM Oct 27 "give the ability a 24 second cooldown"): was 14; the real number is KitAbilities.Swimmer.cooldown
	WATER_Y = -1, WATER_MARGIN = 2, BAND_TOP = -3.5, BAND_BOT = -6.5, -- WaterDeath's numbers (in the water below -1 + 2; swim band)
	SWIRL_T = 0.5, SWIRL_DIST = 44, SWIRL_SPINS = 1, SWIRL_Y = -4.4, RISEN_SWIRL = 2.3, -- risen water: skim at line + 2.3 (RoundSystem lifts below line + 1)
	FEET = 3.0,
	-- v522 launch (physics): breach to line + BREACH_UP in BREACH_T, then velocity up to an apex CLEAR studs (feet) over the tallest
	-- live pillar top (at least MIN_UP over the line), CARRY studs/s along the aim; AIR_MAX = give-up time for the airborne watch
	BREACH_UP = 4.5, BREACH_T = 0.08, CLEAR = 20, MIN_UP = 60, CARRY = 12, AIR_MAX = 8,
	HAND_UP = 2, HAND_VY = 40, -- her client takes her over above every capital (tallest top + feet + 2) or once vy <= 40
	SAFE = 9, SHIFT_MAX = 20, -- overhead guard: launch at least SAFE studs outside any capital's box; the swim end moves at most this far
	GEYSER_H = 34, GEYSER_W = 3.6, -- v522: was 72 tall / 7 wide
	HOP_UP = 9, HOP_FWD = 14, HOP_T = 0.62, HOP_GAP = 0.9,
	AIM_FRESH = 1.5,
}
local ANIM = { dash = "rbxassetid://81864897467601", swirl = "rbxassetid://81938794010048", rise = "rbxassetid://139700679521805", flip = "rbxassetid://138891659481862", hop = "rbxassetid://119089965285804" }
local SND = { whoosh = "rbxassetid://9126229490", bubbles = "rbxassetid://9112872239", pop = "rbxassetid://9113263647" }
local TEX = { bubble = "rbxassetid://81434648127336", drop = "rbxassetid://102205518711597", spray = "rbxassetid://74946196921889", sparkle = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds" }
local AQUA = Color3.fromRGB(60, 190, 255)
local FOAM = Color3.fromRGB(225, 248, 255)
local DEEP = Color3.fromRGB(20, 110, 210)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local dashEvent = RS:FindFirstChild("SwimmerDashEvent")
if not dashEvent then dashEvent = Instance.new("RemoteEvent") dashEvent.Name = "SwimmerDashEvent" dashEvent.Parent = RS end
local function now() return os.clock() end

local active = {} -- [Player] = run
local readyAt, aimOf, hopAt = {}, {}, {}
local Dash = { active = active, readyAt = readyAt, aimOf = aimOf, CFG = CFG }
_G.SOPSwimmerDash = Dash -- harness / live-smoke handle

local function sendCooldown(player, seconds, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, true, label) end) end
end
local function fail(player, msg)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end
end
local function fx(player, what, a, b)
	pcall(function() dashEvent:FireClient(player, what, a, b) end)
end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end

-- ===== the water =====
local kp, kpLook = nil, 0
local function killPlane()
	if (kp == nil or kp.Parent == nil) and now() >= kpLook then
		kpLook = now() + 2
		local arena = Workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	return kp and kp.Parent and kp or nil
end
-- the sea's line: -1 (WaterDeath) or, during / after the sudden-death rise, RoundSystem's risen line (its KillPlane = line + 1)
local function waterLine()
	local k = killPlane()
	local y = CFG.WATER_Y
	if k and k.Position.Y > 0 then y = math.max(y, k.Position.Y - 1) end
	return y, y > CFG.WATER_Y + 0.5
end
Dash.waterLine = waterLine
local function inWater(root)
	local y, risen = waterLine()
	if risen then return root.Position.Y < y + 2.6 end
	return root.Position.Y < CFG.WATER_Y + CFG.WATER_MARGIN
end
Dash.inWater = inWater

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
Dash.pillars, Dash.pillarFalling = pillars, pillarFalling
local function rayParams(char)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "AbilityFX", "SwimmerDashFX", "BerserkerRageFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if char then table.insert(ex, char) end
	rp.FilterDescendantsInstances = ex
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
-- the solid boxes of every pillar part (capital / shaft / base) for the clearance check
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
-- does a body at p (root) overlap this box? (body: 1.4 to the side, 2.2 up for the head, 3 down for the feet)
local function hits(b, p)
	return p.X > b.min.X - 1.4 and p.X < b.max.X + 1.4 and p.Z > b.min.Z - 1.4 and p.Z < b.max.Z + 1.4 and p.Y > b.min.Y - 2.2 and p.Y < b.max.Y + 2.7
end

-- ===== paths =====
-- centripetal Catmull-Rom through the waypoints, sampled into an arc-length table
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
Dash.buildPath, Dash.pathAt = buildPath, pathAt
local function pathClear(path, boxes, land, targetModel)
	for i, p in ipairs(path.pts) do
		if i > 1 then
			for _, b in ipairs(boxes) do
				if hits(b, p) then
					-- the final drop onto the target top: fine once her feet are over that top
					local onTarget = land and b.model == targetModel and p.Y >= land.Y - 0.4 and path.len[i] > path.total * 0.5
					if not onTarget then return false, b, p end
				end
			end
		end
	end
	return true
end
Dash.pathClear = pathClear

local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end

-- a spot beside a capital, outside its box (v522: where the launch goes if she would otherwise hit its overhang from below)
local function riseColumn(top, B, margin, rot)
	local c = top.Position
	local u = unitFlat(B - c, Vector3.new(1, 0, 0))
	if rot and rot ~= 0 then local cs, sn = math.cos(math.rad(rot)), math.sin(math.rad(rot)) u = Vector3.new(u.X * cs - u.Z * sn, 0, u.X * sn + u.Z * cs) end
	local hx, hz = top.Size.X * 0.5 + margin, top.Size.Z * 0.5 + margin
	local need = math.min(math.abs(u.X) > 1e-3 and hx / math.abs(u.X) or math.huge, math.abs(u.Z) > 1e-3 and hz / math.abs(u.Z) or math.huge)
	local d = flat(B - c).Magnitude
	local t = math.max(d, need)
	return Vector3.new(c.X + u.X * t, 0, c.Z + u.Z * t), t > d + 0.5
end
-- v522: the launch numbers
local function gravity() local g = tonumber(Workspace.Gravity) return (g and g > 1) and g or 196.2 end
-- the highest live pillar top (capital), or nil when nothing stands above the sea
local function tallestTop()
	local wl = waterLine()
	local best = nil
	for _, pr in ipairs(pillars()) do
		local top = pr.top
		if not pillarFalling(pr.model) and top.CanCollide then
			local y = top.Position.Y + top.Size.Y * 0.5
			if y > wl + 4 and (best == nil or y > best) then best = y end
		end
	end
	return best
end
Dash.tallestTop = tallestTop
-- the apex (root height) of a launch from the water line wl
local function apexFor(wl)
	local t = tallestTop()
	local y = wl + CFG.BREACH_UP + CFG.MIN_UP
	if t then y = math.max(y, t + CFG.FEET + CFG.CLEAR) end
	return y
end
Dash.apexFor = apexFor
-- is the column straight up from p (her body, 1.6 to each side) clear up to y? returns the part in the way
local function columnBlock(p, y0, y1, rp)
	for _, o in ipairs({ Vector3.new(0, 0, 0), Vector3.new(1.6, 0, 0), Vector3.new(-1.6, 0, 0), Vector3.new(0, 0, 1.6), Vector3.new(0, 0, -1.6) }) do
		local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(p.X + o.X, y0, p.Z + o.Z), Vector3.new(0, y1 - y0 + 2.5, 0), rp) end)
		if ok and hit and hit.Instance then return hit.Instance end
	end
	return nil
end
Dash.columnBlock = columnBlock
-- the overhead guard: a capital (they overhang their shafts by ~7 studs) right over B or within SAFE studs of it would stop her head on
-- the way up (she drifts a few studs while she rises past it: her carry + the player's own air control) -> the end of the swim moves
-- out to SAFE studs outside that capital (straight out first, then swung round it), reachable underwater from `from`; nil = no change
local function capitalNear(p, wl)
	for _, pr in ipairs(pillars()) do
		local top = pr.top
		if top.CanCollide and top.Position.Y - top.Size.Y * 0.5 > wl then
			local c, hx, hz = top.Position, top.Size.X * 0.5, top.Size.Z * 0.5
			local dx, dz = math.max(math.abs(p.X - c.X) - hx, 0), math.max(math.abs(p.Z - c.Z) - hz, 0)
			if dx * dx + dz * dz < (CFG.SAFE - 0.05) ^ 2 then return pr end
		end
	end
	return nil
end
Dash.capitalNear = capitalNear
local function clearSpot(B, from, sy, wl, apexY, rp)
	local pr = capitalNear(B, wl)
	if not pr then
		local blk = columnBlock(B, wl + CFG.BREACH_UP, apexY, rp)
		return nil, blk
	end
	for _, rot in ipairs({ 0, 35, -35, 70, -70 }) do
		local R = riseColumn(pr.top, B, CFG.SAFE, rot)
		local Bn = Vector3.new(R.X, sy, R.Z)
		if flat(Bn - B).Magnitude <= CFG.SHIFT_MAX and not capitalNear(Bn, wl) and not columnBlock(Bn, wl + CFG.BREACH_UP, apexY, rp) then
			local d = Bn - from
			if d.Magnitude < 0.5 then return Bn, pr.top end
			local okR, hit = pcall(function() return Workspace:Raycast(from, d.Unit * (d.Magnitude + 2), rp) end)
			if not (okR and hit) then return Bn, pr.top end
		end
	end
	return nil, pr.top
end
Dash.clearSpot = clearSpot

-- ===== look =====
local fxFolder = Workspace:FindFirstChild("SwimmerDashFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "SwimmerDashFX" fxFolder.Parent = Workspace end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMaxDistance = 140 s.RollOffMinDistance = 10 s.Parent = parent s:Play()
	Debris:AddItem(s, 4)
	return s
end
local function splashSound(parent, vol, pitch)
	local src = SS:FindFirstChild("WaterSplash")
	if src and src:IsA("Sound") then
		local s = src:Clone() s.Volume = vol or 0.8 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 160 s.Parent = parent s:Play()
		Debris:AddItem(s, 4)
	else
		soundAt(parent, SND.pop, vol, pitch)
	end
end
local function anchored(name, size, cf, color, material, transp)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = material or Enum.Material.Neon p.Transparency = transp or 0
	p.Parent = fxFolder
	return p
end
local function emitter(parent, props)
	local pe = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do pe[k] = v end
	pe.Parent = parent
	return pe
end
local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
-- a flat ring disc racing out (on the sea surface, or upright around her path)
local function ring(cf, d0, d1, t, color, transp)
	local r = anchored("DashRing", Vector3.new(0.25, d0, d0), cf * CFrame.Angles(0, 0, math.rad(90)), color or FOAM, Enum.Material.Neon, transp or 0.35)
	r.Shape = Enum.PartType.Cylinder
	TweenService:Create(r, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.12, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(r, t + 0.1)
end
local function burst(pos, n, speed, spread, up, life, size)
	local a = anchored("DashBurst", Vector3.new(1, 1, 1), CFrame.new(pos), FOAM, Enum.Material.SmoothPlastic, 1)
	local drops = emitter(a, { Texture = TEX.drop, Color = ColorSequence.new(FOAM, AQUA), LightEmission = 0.35,
		Size = NS({ NK(0, size or 0.9), NK(1, 0.25) }), Transparency = NS({ NK(0, 0.05), NK(0.8, 0.3), NK(1, 1) }),
		Lifetime = NumberRange.new(life or 0.7, (life or 0.7) * 1.5), Speed = NumberRange.new(speed * 0.6, speed), SpreadAngle = Vector2.new(spread, spread),
		Acceleration = Vector3.new(0, -110, 0), Rate = 0, EmissionDirection = up and Enum.NormalId.Top or Enum.NormalId.Front })
	drops:Emit(n)
	local spray = emitter(a, { Texture = TEX.spray, Color = ColorSequence.new(FOAM), LightEmission = 0.25,
		Size = NS({ NK(0, 2.5), NK(1, 6) }), Transparency = NS({ NK(0, 0.25), NK(1, 1) }),
		Lifetime = NumberRange.new(0.45, 0.8), Speed = NumberRange.new(speed * 0.25, speed * 0.45), SpreadAngle = Vector2.new(spread * 0.6, spread * 0.6),
		Acceleration = Vector3.new(0, -30, 0), Rate = 0, Drag = 2, EmissionDirection = Enum.NormalId.Top })
	spray:Emit(math.max(6, n // 4))
	Debris:AddItem(a, 2.5)
end
-- the breach: a geyser column bursting up out of the sea, a splash ring and spray
-- v522: about half the size and quicker (the owner: it filled too much of the screen): column 72 -> 34 tall, 7 -> 3.6 wide,
-- grow 0.25 -> 0.18 s, fade 0.75 -> 0.45 s; core 2.4 -> 1.4 wide; rings 52/30 -> 30/18; drops 100 @ 86 -> 60 @ 60; crown 40 -> 24;
-- rain off its top 50 @ 66 up -> 24 @ 34 up; mists 18 + 10 -> 10 + 6
local function breachFX(pos, wl)
	local base = Vector3.new(pos.X, wl + 0.2, pos.Z)
	local h, w = CFG.GEYSER_H, CFG.GEYSER_W
	ring(CFrame.new(base), 6, 30, 0.6, FOAM, 0.1)
	ring(CFrame.new(base + Vector3.new(0, 0.1, 0)), 4, 18, 0.45, AQUA, 0.2)
	burst(base, 60, 60, 18, true, 0.85, 1.4)
	burst(base + Vector3.new(0, 0.5, 0), 24, 34, 80, true, 0.6, 1.1) -- the splash crown out to the sides
	task.delay(0.15, function()
		local top = anchored("GeyserTop", Vector3.new(1, 1, 1), CFrame.new(base + Vector3.new(0, h, 0)), FOAM, Enum.Material.SmoothPlastic, 1)
		local rain = emitter(top, { Texture = TEX.drop, Color = ColorSequence.new(FOAM, AQUA), LightEmission = 0.35,
			Size = NS({ NK(0, 0.9), NK(1, 0.25) }), Transparency = NS({ NK(0, 0.05), NK(0.85, 0.35), NK(1, 1) }),
			Lifetime = NumberRange.new(0.7, 1.0), Speed = NumberRange.new(8, 18), SpreadAngle = Vector2.new(60, 60),
			Acceleration = Vector3.new(0, -80, 0), Rate = 0, EmissionDirection = Enum.NormalId.Top })
		rain:Emit(24)
		local mist = emitter(top, { Texture = TEX.smoke, Color = ColorSequence.new(FOAM), LightEmission = 0.25, Size = NS({ NK(0, 2.5), NK(1, 6) }),
			Transparency = NS({ NK(0, 0.55), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(3, 7),
			SpreadAngle = Vector2.new(180, 180), Rate = 0, Drag = 3 })
		mist:Emit(6)
		Debris:AddItem(top, 2)
	end)
	local col = anchored("Geyser", Vector3.new(2, w * 1.2, w * 1.2), CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 225, 255), Enum.Material.Glass, 0.35)
	col.Shape = Enum.PartType.Cylinder
	local inner = anchored("GeyserCore", Vector3.new(2, 2.4, 2.4), CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(200, 245, 255), Enum.Material.Neon, 0.35)
	inner.Shape = Enum.PartType.Cylinder
	TweenService:Create(inner, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(h * 0.85, 1.4, 1.4), CFrame = CFrame.new(base + Vector3.new(0, h * 0.425, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play()
	task.delay(0.18, function() if inner.Parent then TweenService:Create(inner, TweenInfo.new(0.35), { Transparency = 1, Size = Vector3.new(h * 0.5, 0.4, 0.4) }):Play() end end)
	Debris:AddItem(inner, 0.6)
	TweenService:Create(col, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(h, w, w), CFrame = CFrame.new(base + Vector3.new(0, h * 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play()
	task.delay(0.18, function()
		if col.Parent then TweenService:Create(col, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(h * 0.6, 0.8, 0.8), Transparency = 1, CFrame = CFrame.new(base + Vector3.new(0, h * 0.7, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play() end
	end)
	Debris:AddItem(col, 0.7)
	local a = anchored("GeyserMist", Vector3.new(1, 1, 1), CFrame.new(base), FOAM, Enum.Material.SmoothPlastic, 1)
	emitter(a, { Texture = TEX.smoke, Color = ColorSequence.new(FOAM), LightEmission = 0.2, Size = NS({ NK(0, 2.5), NK(1, 6.5) }),
		Transparency = NS({ NK(0, 0.5), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(6, 12),
		SpreadAngle = Vector2.new(180, 10), Rate = 0, Drag = 3 }):Emit(10)
	Debris:AddItem(a, 2)
	splashSound(a, 1.0, 0.85)
	soundAt(a, SND.whoosh, 0.7, 0.75)
end
local function landFX(pos)
	local g = pos - Vector3.new(0, CFG.FEET - 0.1, 0)
	ring(CFrame.new(g), 3, 22, 0.45, FOAM, 0.2)
	ring(CFrame.new(g + Vector3.new(0, 0.05, 0)), 2, 13, 0.35, AQUA, 0.25) -- (VFX pass) a second, tighter ring
	burst(g + Vector3.new(0, 0.5, 0), 30, 32, 70, true, 0.6, 0.95) -- v521: was 48
	-- a water print that dries off the top
	local print_ = anchored("LandPuddle", Vector3.new(0.08, 7, 7), CFrame.new(g + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.rad(90)), AQUA, Enum.Material.Glass, 0.35)
	print_.Shape = Enum.PartType.Cylinder
	TweenService:Create(print_, TweenInfo.new(1.6, Enum.EasingStyle.Linear), { Transparency = 1, Size = Vector3.new(0.08, 9, 9) }):Play()
	Debris:AddItem(print_, 1.7)
	local a = anchored("LandSnd", Vector3.new(1, 1, 1), CFrame.new(g), FOAM, Enum.Material.SmoothPlastic, 1)
	splashSound(a, 0.55, 1.35)
	Debris:AddItem(a, 2)
end
-- v521: the kick-off - a small splash on the surface over her, a ring and a pop of bubbles where she pushes off
local function startFX(pos, wl, aim)
	local s = Vector3.new(pos.X, wl + 0.15, pos.Z)
	ring(CFrame.new(s), 3, 16, 0.5, FOAM, 0.2)
	burst(s, 26, 26, 35, true, 0.55, 0.8)
	local a = anchored("DashKick", Vector3.new(1, 1, 1), CFrame.new(pos), FOAM, Enum.Material.SmoothPlastic, 1)
	emitter(a, { Texture = TEX.bubble, Color = ColorSequence.new(Color3.fromRGB(235, 250, 255)), LightEmission = 0.25,
		Size = NS({ NK(0, 0.5), NK(0.6, 0.8), NK(1, 0.2) }), Transparency = NS({ NK(0, 0.05), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 18, 0), Rate = 0, Drag = 3 }):Emit(40)
	Debris:AddItem(a, 1.2)
	splashSound(a, 0.45, 1.25)
end
-- v521: a foam streak on the sea surface over her path (readable from above: everyone sees where she is going)
local function wakeMark(p, wl, aim)
	local s = Vector3.new(p.X, wl + 0.06, p.Z)
	local m = anchored("DashWake", Vector3.new(0.1, 2.4, 2.4), CFrame.new(s) * CFrame.Angles(0, 0, math.rad(90)), FOAM, Enum.Material.SmoothPlastic, 0.3)
	m.Shape = Enum.PartType.Cylinder
	TweenService:Create(m, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, 6.5, 6.5), Transparency = 1 }):Play()
	Debris:AddItem(m, 0.75)
end
-- the body FX for the whole dash: a double-helix water trail (two ribbons off her sides spin with her), bubbles, falling drops
local function bodyFX(root)
	local made = {}
	local function att(name, pos) local a = Instance.new("Attachment") a.Name = name a.Position = pos a.Parent = root table.insert(made, a) return a end
	for i, side in ipairs({ 1, -1 }) do
		local a0, a1 = att("DashHelix" .. i .. "a", Vector3.new(2.1 * side, 0.85, 0)), att("DashHelix" .. i .. "b", Vector3.new(2.1 * side, -0.85, 0))
		local tr = Instance.new("Trail") tr.Name = "DashHelix" tr.Attachment0 = a0 tr.Attachment1 = a1
		tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, FOAM), ColorSequenceKeypoint.new(0.4, AQUA), ColorSequenceKeypoint.new(1, DEEP) })
		tr.Transparency = NS({ NK(0, 0), NK(0.55, 0.3), NK(1, 1) })
		tr.Lifetime = 0.6 tr.LightEmission = 0.7 tr.FaceCamera = true tr.MinLength = 0.05 tr.WidthScale = NS({ NK(0, 1.0), NK(1, 0.2) }) -- v521: was 0.9 s / 1.7 wide -- (VFX pass: wider, longer)
		tr.Parent = root table.insert(made, tr)
	end
	local c0, c1 = att("DashCore0", Vector3.new(0, 1.3, 0)), att("DashCore1", Vector3.new(0, -1.3, 0))
	local core = Instance.new("Trail") core.Name = "DashCore" core.Attachment0 = c0 core.Attachment1 = c1
	core.Color = ColorSequence.new(Color3.fromRGB(170, 230, 255), AQUA) core.Transparency = NS({ NK(0, 0.35), NK(1, 1) })
	core.Lifetime = 0.45 core.LightEmission = 0.45 core.FaceCamera = true core.Parent = root table.insert(made, core)
	local bub = emitter(root, { Name = "DashBubbles", Texture = TEX.bubble, Color = ColorSequence.new(Color3.fromRGB(230, 250, 255)), LightEmission = 0.2,
		Size = NS({ NK(0, 0.35), NK(0.5, 0.6), NK(1, 0.15) }), Transparency = NS({ NK(0, 0.1), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 14, 0), Rate = 90, Drag = 2 }) -- v521: was 150
	table.insert(made, bub)
	local drops = emitter(root, { Name = "DashDrops", Texture = TEX.drop, Color = ColorSequence.new(FOAM, AQUA), LightEmission = 0.3,
		Size = NS({ NK(0, 1.0), NK(1, 0.25) }), Transparency = NS({ NK(0, 0.05), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(5, 12), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -90, 0), Rate = 0, Enabled = true })
	table.insert(made, drops)
	-- (VFX pass, task 1bcaddee) a white foam wake that streams off her for the whole dash
	local foam = emitter(root, { Name = "DashFoam", Texture = TEX.spray, Color = ColorSequence.new(FOAM), LightEmission = 0.3,
		Size = NS({ NK(0, 1.6), NK(1, 4.5) }), Transparency = NS({ NK(0, 0.3), NK(1, 1) }), Lifetime = NumberRange.new(0.5, 0.8),
		Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 4, 0), Rate = 16, Drag = 2 }) -- v521: was 40
	table.insert(made, foam)
	return made, bub, drops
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

-- ===== flight =====
local function release(r)
	if r.released then return end
	r.released = true
	for _, k in ipairs({ "ap", "ao", "att" }) do if r[k] then pcall(function() r[k]:Destroy() end) r[k] = nil end end
	for _, f in ipairs(r.fx or {}) do pcall(function() f:Destroy() end) end
	r.fx = {}
	for _, t in ipairs(r.tracks or {}) do pcall(function() t:Stop(0.2) end) end
	r.tracks = {}
	if r.hum and r.hum.Parent and r.savedRotate ~= nil then pcall(function() r.hum.AutoRotate = r.savedRotate end) end
	r.savedRotate = nil
	if r.char and r.char.Parent then pcall(function() r.char:SetAttribute("SwimmerDash", nil) end) end
	if r.owned and r.player.Parent and r.root and r.root.Parent and r.char.Parent then pcall(function() r.root:SetNetworkOwner(r.player) end) end
	r.owned = false
end
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	pcall(release, r)
	if player.Parent and why ~= "left" and why ~= "round over" and r.kind == "dash" then
		local left = (readyAt[player] or 0) - now()
		if left > 0.05 then sendCooldown(player, left) end
	end
end
Dash.stop = stop
local function grab(player, char, root, hum, kind)
	local r = { player = player, char = char, root = root, hum = hum, kind = kind, tracks = {}, fx = {}, t0 = now() }
	r.owned = pcall(function() root:SetNetworkOwner(nil) end)
	r.att = Instance.new("Attachment") r.att.Name = "SOPSwimmerDashAtt" r.att.Parent = root
	r.ap = Instance.new("AlignPosition") r.ap.Name = "SOPSwimmerDash" r.ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	r.ap.Attachment0 = r.att r.ap.RigidityEnabled = true r.ap.Position = root.Position r.ap.Parent = root
	r.ao = Instance.new("AlignOrientation") r.ao.Name = "SOPSwimmerDashTurn" r.ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	r.ao.Attachment0 = r.att r.ao.RigidityEnabled = true r.ao.CFrame = root.CFrame - root.Position r.ao.Parent = root
	r.savedRotate = hum.AutoRotate hum.AutoRotate = false
	char:SetAttribute("SwimmerDash", kind)
	active[player] = r
	return r
end
local function still(r)
	if active[r.player] ~= r or r.released then r.why = r.why or "replaced" return false end
	if alive(r.player, r.char) == nil then r.why = r.why or "dead/respawned" return false end
	if frozen(r.char) then r.why = r.why or "frozen" return false end
	if r.player:GetAttribute("InRound") ~= true then r.why = r.why or "not in round" return false end
	if r.player:GetAttribute("RoundFrozen") then r.why = r.why or "round frozen" return false end -- v570 (Instinct): a dash already in the air stops when the round freezes, like Kangaroo/Flash
	return true
end
local function setPose(r, p, cf) r.ap.Position = p r.ao.CFrame = cf end
-- follow a path for T seconds; ease(t) -> 0..1 of its length; orient(u, p, prev) -> rotation; onStep(u, p)
local function fly(r, path, T, ease, orient, onStep)
	local t0 = now()
	local prev = pathAt(path, 0)
	while true do
		local u = math.min(1, (now() - t0) / T)
		local p = pathAt(path, path.total * ease(u))
		setPose(r, p, orient(u, p, prev))
		if onStep and onStep(u, p) == true then return "break" end
		prev = p
		if u >= 1 then return true end
		RunService.Heartbeat:Wait()
		if not still(r) then return false end
	end
end
local function upright(dir) return CFrame.lookAt(Vector3.new(), unitFlat(dir, Vector3.new(0, 0, -1))) end

local function doDash(player, r, aim)
	local char, root, hum = r.char, r.root, r.hum
	local wl, risen = waterLine()
	local start = root.Position
	-- 1) the underwater burst (v521, unchanged): DashSwim forward through the sea
	local meter = tonumber(player:GetAttribute("WaterMeter")) or 0
	local swirlT = risen and CFG.SWIRL_T or math.clamp(meter - 0.2, 0, CFG.SWIRL_T) -- never outlast the meter (WaterDeath drains it below the line)
	local sy = risen and (wl + CFG.RISEN_SWIRL) or CFG.SWIRL_Y
	local d = CFG.SWIRL_DIST * (swirlT / CFG.SWIRL_T)
	local rp = rayParams(char)
	for _, dy in ipairs({ 0, 2.2, -1.6 }) do -- her body, head to knees (the arena walls stop at y -4, inside the swim band)
		local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(start.X, sy + dy, start.Z), aim * (d + 4), rp) end)
		if ok and hit then d = math.max(0, math.min(d, hit.Distance - 4)) end
	end
	local B = Vector3.new(start.X, sy, start.Z) + aim * d
	-- v522: the launch goes straight up from where the swim ends; a capital right overhead would stop her head, so then the swim ends
	-- just outside that capital instead (no pillar is aimed at; this only keeps the way up open)
	local apexY = apexFor(wl)
	r.apexY = apexY
	local Bn, blk = clearSpot(B, Vector3.new(start.X, sy, start.Z), sy, wl, apexY, rp)
	if Bn then r.shift = flat(Bn - B).Magnitude B = Bn end
	-- ask the place's streaming for the sky she is about to fly through (StreamingEnabled + PauseOutsideLoadedArea)
	local streamAt = Vector3.new(B.X, (wl + apexY) * 0.5, B.Z)
	task.spawn(function() pcall(function() player:RequestStreamAroundAsync(streamAt, 2) end) pcall(function() player:RequestStreamAroundAsync(Vector3.new(B.X, apexY, B.Z), 2) end) end)
	r.blocked = blk and blk:GetFullName() or nil
	r.swirlT = swirlT
	r.fx, r.bub, r.drops = bodyFX(root)
	fx(player, "swirl", swirlT)
	if swirlT > 0.05 then
		-- v521: the DashSwim burst (0.5 s long) is timed to the swirl, whatever the meter allowed
		table.insert(r.tracks, playAnim(hum, ANIM.dash, 0.08, math.clamp(0.5 / swirlT, 1, 2.5)))
		local swirlPath = buildPath({ start, start:Lerp(B, 0.3) + Vector3.new(0, (sy - start.Y) * 0.7, 0), B }, 10)
		soundAt(root, SND.bubbles, 0.7, 1.15)
		soundAt(root, SND.whoosh, 0.5, 1.3)
		pcall(startFX, start, wl, aim)
		local function sEase(u) return 0.55 * u + 0.45 * u * u end -- v521: snappier kick-off (was 0.35u + 0.65u^2)
		local lastWake, midRing = 0, false
		local okF = fly(r, swirlPath, swirlT, sEase, function(u, p)
			return CFrame.lookAt(Vector3.new(), aim) * CFrame.Angles(0, 0, -math.pi * 2 * CFG.SWIRL_SPINS * sEase(u))
		end, function(u, p)
			-- v521: one ring halfway (was a ring every 0.07 s) + a foam wake on the surface above her
			if not midRing and u >= 0.5 then midRing = true ring(CFrame.lookAt(p, p + aim) * CFrame.Angles(-math.pi / 2, 0, 0), 2.5, 9, 0.4, FOAM, 0.4) end
			if now() - lastWake > 0.09 then lastWake = now() pcall(wakeMark, p, wl, aim) end
		end)
		if not okF then return false end
	end
	if player:GetAttribute("Drowning") == true then return false end
	-- 2) BREACH: up out of the sea to just over the line (0.08 s, still server-held so WaterDeath's band pin can't catch her)
	for _, t in ipairs(r.tracks) do pcall(function() t:Stop(0.1) end) end
	r.tracks = {}
	wl = waterLine()
	local up = Vector3.new(B.X, wl + CFG.BREACH_UP, B.Z)
	breachFX(B, wl)
	if r.bub then r.bub.Rate = 0 end
	if r.drops then r.drops.Rate = 110 end
	-- v525 (the owner 8:28 PM Oct 27 "fix the see thru tube"): the underwater dash trails stop drawing at the breach, so they no longer
	-- stretch over the ~180-stud rise into a pale tube under her; the segments already drawn underwater fade out as before.
	for _, f in ipairs(r.fx or {}) do if f:IsA("Trail") then pcall(function() f.Enabled = false end) end end
	local rise = playAnim(hum, ANIM.rise, 0.1, 1)
	table.insert(r.tracks, rise)
	local p0 = root.Position
	local okB = fly(r, buildPath({ p0, up }, 4), CFG.BREACH_T, function(u) return u end, function() return upright(aim) end)
	if not okB then return false end
	-- 3) LAUNCH: the server lets go of the constraints and gives her a real velocity; gravity does the rest (no CFrame, no path)
	apexY = math.max(apexFor(wl), up.Y + 10)
	r.apexY = apexY
	local vy = math.sqrt(2 * gravity() * (apexY - up.Y))
	local v = aim * CFG.CARRY + Vector3.new(0, vy, 0)
	r.v = v
	for _, k in ipairs({ "ap", "ao", "att" }) do if r[k] then pcall(function() r[k]:Destroy() end) r[k] = nil end end
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end) -- out of the sea's Swimming state
	pcall(function() root.AssemblyAngularVelocity = Vector3.new() root.AssemblyLinearVelocity = v end)
	char:SetAttribute("SwimmerDash", "launch") -- stays on while she is airborne (her button stays up; the swim hold steps aside)
	fx(player, "launch")
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left) end
	-- v522 real client sd522a: handing her body to her client at the bottom of a 267 studs/s rise left it in the Swimming state and
	-- outran the place's streaming (StreamingIntegrityMode PauseOutsideLoadedArea -> "Gameplay Paused", she hung in the air). So the
	-- RISE is simulated by the server (same physics: velocity + gravity, nothing scripted), and her client takes her over once she is
	-- above every capital (HAND_UP over the tallest live top) or nearly at the top (vy <= HAND_VY): from there it is her own air control
	-- for the rest of the rise and the whole way down (~1 s over an outer top, ~0.9 s over the middle one).
	local tall = tallestTop()
	local handY = tall and (tall + CFG.FEET + CFG.HAND_UP) or (up.Y + 30)
	local function handOff()
		if r.handed then return end
		r.handed = true
		if r.savedRotate ~= nil then pcall(function() hum.AutoRotate = r.savedRotate end) r.savedRotate = nil end
		if r.owned then pcall(function() root:SetNetworkOwner(r.player) end) r.owned = false end
		local vel = root.AssemblyLinearVelocity
		local st = nil
		pcall(function() st = Workspace:GetServerTimeNow() end)
		r.handY = root.Position.Y
		fx(player, "air", vel, st)
	end
	fx(player, "result", string.format("phase launch: up=(%.1f,%.1f,%.1f) vy=%.1f apexY=%.1f handY=%.1f shift=%.1f", up.X, up.Y, up.Z, vy, apexY, handY, r.shift or 0))
	-- 4) AIRBORNE: watch only (nothing moves her): hand-off, flip at the top, then her normal fall; done once she stands on something
	-- or is back in the sea
	local t0 = now()
	local flipped = false
	r.maxY = root.Position.Y
	while true do
		RunService.Heartbeat:Wait()
		if not still(r) then return false end
		local pos = root.Position
		local vel = root.AssemblyLinearVelocity
		if pos.Y > r.maxY then r.maxY = pos.Y end
		local t = now() - t0
		if not r.handed and (pos.Y >= handY or vel.Y <= CFG.HAND_VY or t > 2.5) then handOff() end
		if t >= (r.nextDiag or 0.5) then r.nextDiag = t + 1 fx(player, "result", string.format("phase air (server view): t=%.1f y=%.1f vy=%.1f handed=%s", t, pos.Y, vel.Y, tostring(r.handed == true))) end
		if not flipped and t > 0.25 and vel.Y <= 6 then
			flipped = true
			if rise then pcall(function() rise:Stop(0.08) end) end
			table.insert(r.tracks, playAnim(hum, ANIM.flip, 0.06, 1))
			soundAt(root, SND.whoosh, 0.4, 1.5)
			for _, f in ipairs(r.fx or {}) do pcall(function() f:Destroy() end) end -- the water trails end at the top
			r.fx = {}
		end
		if t > 0.3 and vel.Y <= 2 then
			if inWater(root) then handOff() return true, "water" end
			local okG, g = pcall(function() return Workspace:Raycast(pos, Vector3.new(0, -(CFG.FEET + 1.2), 0), rp) end)
			if okG and g and g.Position.Y > waterLine() + 1 then
				handOff()
				landFX(Vector3.new(pos.X, g.Position.Y + CFG.FEET, pos.Z))
				fx(player, "land")
				return true, "landed"
			end
		end
		if t > CFG.AIR_MAX then handOff() return true, "airtime" end
	end
end
Dash.doDash = doDash

local function aimFor(player, root, hum)
	local a = aimOf[player]
	if a and now() - a.t <= CFG.AIM_FRESH then
		local f = unitFlat(a.v, nil)
		if f then return f end
	end
	local md = hum.MoveDirection
	if flat(md).Magnitude > 0.2 then return flat(md).Unit end
	return unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
end
Dash.aimFor = aimFor

local function press(player)
	if KitManager:getKitName(player) ~= KIT then return end
	if player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root then return end
	if frozen(char) or player:GetAttribute("Drowning") == true then return end
	if active[player] then return end
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left) return end
	if not inWater(root) then fail(player, "Only in the water!") return end
	local meter = tonumber(player:GetAttribute("WaterMeter")) or 0
	if meter <= 0 then fail(player, "Out of air!") return end
	readyAt[player] = now() + CFG.COOLDOWN
	local aim = aimFor(player, root, hum)
	local r = grab(player, char, root, hum, "dash")
	sendCooldown(player, 1.0, "DASH") -- v522: the swim + breach (~0.6 s); the real cooldown follows at the launch
	r.meter0 = meter
	r.y0 = root.Position.Y
	task.spawn(function()
		local ok, done, how = pcall(doDash, player, r, aim)
		if not ok then warn("[SwimmerDash] " .. tostring(done)) end
		r.result = ok and how or "aborted"
		local why = r.stopped
		if active[player] == r then stop(player, ok and done and "done" or "aborted") end
		-- one line in her own client's console per dash (what happened, for testing; nothing on screen)
		local wl = waterLine()
		fx(player, "result", string.format("result=%s stop=%s meter=%.2f swirl=%.2f apexY=%.1f maxY=%.1f vy=%.1f shift=%.1f blocked=%s wl=%.1f y0=%.1f yEnd=%.1f T=%.2f err=%s", tostring(r.result), tostring(why or r.stopped) .. "/" .. tostring(r.why),
			r.meter0 or -1, r.swirlT or -1, r.apexY or -1, r.maxY or -1, r.v and r.v.Y or -1, r.shift or 0, tostring(r.blocked),
			wl, r.y0 or -999, (r.root and r.root.Parent and r.root.Position.Y) or -999, now() - r.t0, ok and "-" or tostring(done)))
	end)
	return r
end
Dash.press = press

-- JUMP in the water: a dolphin hop up out of the sea (0.6 s) and back in
local function hop(player, aimV)
	local function no(why) fx(player, "result", "hop refused: " .. why) end
	if KitManager:getKitName(player) ~= KIT then return end
	if player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") then return no("not in round / frozen") end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or active[player] or frozen(char) or player:GetAttribute("Drowning") == true then return no("busy/dead/frozen/drowning") end
	if now() - (hopAt[player] or -99) < CFG.HOP_GAP then return no("gap") end
	if not inWater(root) then return no(string.format("not in water y=%.1f", root.Position.Y)) end
	if (tonumber(player:GetAttribute("WaterMeter")) or 0) <= 0 then return no("no meter") end
	hopAt[player] = now()
	local aim = unitFlat(typeof(aimV) == "Vector3" and aimV or Vector3.new(), nil) or aimFor(player, root, hum)
	local wl = waterLine()
	local p0 = root.Position
	local fwd = CFG.HOP_FWD
	local rp = rayParams(char)
	for _, y in ipairs({ p0.Y, wl + CFG.HOP_UP * 0.6 }) do
		local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(p0.X, y, p0.Z), aim * (fwd + 5), rp) end)
		if ok and hit then fwd = math.max(0, math.min(fwd, hit.Distance - 5)) end
	end
	local path = buildPath({ p0, p0:Lerp(p0 + aim * fwd, 0.45) + Vector3.new(0, (wl - p0.Y) + CFG.HOP_UP, 0), p0 + aim * fwd + Vector3.new(0, (wl - p0.Y) + CFG.HOP_UP * 0.55, 0) }, 10)
	local clearH, blkH = pathClear(path, obstacles())
	if not clearH then return no("blocked by " .. (blkH and blkH.part:GetFullName() or "?")) end
	local r = grab(player, char, root, hum, "hop")
	task.spawn(function()
		local okH, err = pcall(function()
			table.insert(r.tracks, playAnim(hum, ANIM.hop, 0.06, 0.7 / CFG.HOP_T))
			burst(Vector3.new(p0.X, wl + 0.2, p0.Z), 24, 34, 25, true, 0.6, 0.8)
			ring(CFrame.new(Vector3.new(p0.X, wl + 0.2, p0.Z)), 3, 12, 0.4, FOAM, 0.3)
			splashSound(root, 0.5, 1.25)
			fx(player, "hop")
			fly(r, path, CFG.HOP_T, function(u) return u end, function(u, p, prev)
				local v = p - prev
				local pitch = v.Magnitude > 0.01 and math.atan2(v.Y, flat(v).Magnitude) or 0
				return upright(aim) * CFrame.Angles(math.clamp(pitch, -1.2, 1.2) * 0.5, 0, 0)
			end)
		end)
		if not okH then warn("[SwimmerDash] hop: " .. tostring(err)) end
		fx(player, "result", "hop " .. (okH and "ok" or ("err=" .. tostring(err))) .. " stop=" .. tostring(r.stopped))
		if active[player] == r then
			stop(player, "done")
			pcall(function() root.AssemblyLinearVelocity = aim * 18 + Vector3.new(0, -20, 0) end)
		end
	end)
	return r
end
Dash.hop = hop

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if not AntiCheat:isSane(player) then return end
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:rateLimit(player, "SwimmerDash", 8, 1) then return end
		local ok, err = pcall(press, player)
		if not ok then warn("[SwimmerDash] " .. tostring(err)) end
	end)
end
dashEvent.OnServerEvent:Connect(function(player, what, v)
	if what == "aim" then
		if not AntiCheat:rateLimit(player, "SwimmerAim", 30, 1) then return end
		if typeof(v) == "Vector3" and v.Magnitude > 0.01 and v.Magnitude < 2 then aimOf[player] = { v = v, t = now() } end
	elseif what == "hop" then
		if not AntiCheat:rateLimit(player, "SwimmerHop", 6, 1) then return end
		if typeof(v) == "Vector3" and v.Magnitude > 0.01 and v.Magnitude < 2 then aimOf[player] = { v = v, t = now() } end
		local ok, err = pcall(hop, player, (typeof(v) == "Vector3" and v.Magnitude > 0.01 and v.Magnitude < 2) and v or nil) -- (Tab, Oct 31 sweep) only a sane aim reaches hop (NaN/inf fell through)
		if not ok then warn("[SwimmerDash] hop: " .. tostring(err)) end
	end
end)

-- ===== resets =====
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then
			stop(player, "round over")
			local had = (readyAt[player] or 0) > now()
			readyAt[player] = nil
			if had and KitManager:getKitName(player) == KIT then sendCooldown(player, 0.05) end
		end
	end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player:GetAttributeChangedSignal("Drowning"):Connect(function() if player:GetAttribute("Drowning") == true then stop(player, "drowning") end end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
end
Players.PlayerAdded:Connect(hook)
for _, pl in ipairs(Players:GetPlayers()) do hook(pl) end
Players.PlayerRemoving:Connect(function(player)
	stop(player, "left")
	readyAt[player], aimOf[player], hopAt[player] = nil, nil, nil
end)
-- a dead body or one taken out of the round mid-flight lets go at once (the flight loop checks every frame too)
RunService.Heartbeat:Connect(function()
	if next(active) == nil then return end
	for player, r in pairs(active) do
		if not still(r) then stop(player, "gone:" .. tostring(r.why)) end
	end
end)
print("[SwimmerDashServer] Ready")
