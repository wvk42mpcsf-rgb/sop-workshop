-- PillarItems11CServer (assistant, Nov 11 2026, SOP Test, ITEM REHAUL helper C). The server side of ReplicatedStorage.ItemSystem.ExtraDefs_Nov11C:
-- 13 new items (traps, defence, utility, moments), each ONE obvious thing a 9-year-old gets in ~5 s, each modelled on a proven party-game item:
--   Marbles       a 10x10 patch of marbles ahead for 12 s; rivals who run onto it skid (Mario Kart banana)            slip 26 (+8%)
--   Rolling Log   aim a pillar: shadow 0.8 s, then a log rolls across its top once; jump it (Fall Guys)               44 (+10%)
--   Sprinkler     placed 8 s: a water jet sweeps a 10-stud circle around it; jump it (Fall Guys sweeper)              24 (+7%)
--   Safety Fence  a low 14-stud fence on the edge you face for 8 s: nobody slides off there; big lifts fly over it    -
--   Bubble Wrap   the next 2 hits on you just pop a bubble (no push, no %), 12 s max (MK held banana / Smash shield)   -
--   Grab Bag      steal a random item from the rival you aim at (not the one in hand), hold cap 6 (Mario Kart Boo)    -
--   Mystery Box   2 random live items (only what fits in 6 slots) (Mario Kart item box)                               -
--   Star Shower   moment: warning, then 5 s of stars on every pillar, each with a 1 s shadow first; never you          34 (+9%)
--   Big Gust      moment: arrow warning, then 3 s of wind on everyone else (4.5 st/s x (1 + %/100), max 11), it can only push you to 3 studs from your edge; walk against it
--   Honey Pot     thrown: a honey puddle (r 7, 10 s): rivals in it move at 40% and can't jump (MK oil / Mario Party)  -
--   Bumper        placed 10 s: anyone else who touches it is bounced away (Smash Bumper)                               44 (+10%)
--   Snow Globe    moment: warning, then 5 s of slippery pillar tops for everyone but you, hits on them x1.2 (MP ice)   x1.2
--   Shuffle       moment: 3-2-1 over everyone, then every fighter on a pillar swaps to another one's spot (Mario Party) -
-- Rules kept (lead's design ITEM_DESIGN_NOV11.md): every knock goes through _G.SOPItemsNov9.hit -> ItemHandler.pushItem -> the damage %
-- helper (no knock maths here); nothing pushes harder than 44 (Glove 58); emulator 0% travel from the middle of a start pillar <= ~12 studs.
-- Placed things are stored as an offset from their pillar's capital and re-placed from it every step, so they ride a sliding (Closing Pillars)
-- or sinking (PillarCollapse) pillar and vanish if it goes under. Every timer is world time (SOPWorldClock): Chronos's freeze holds it.
-- A moment shows a big warning first and only one moment runs at a time. The wind and the ice move a player's own body on THEIR client
-- (R11CFX "r11cGustGo"/"r11cIceGo", like N9.fly); bots are moved here. Bubble Wrap uses push()'s parry hook (SOPParryUntil) and chains
-- onto ItemHandler.onParry (never replaces it), like the batch-1 Mirror. Grab Bag's preview uses the same rule (RS.R11CShared.grabPick).
-- Plugs into LabItemsServer HANDLERS (ItemHandler's gating runs first: round / GO! / frozen / rate limit). Effects: RS.R11CFX. Placed
-- things: Workspace.R11CItems (cleared at Intermission / RoundStart). No existing script is edited.
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and N9 and N9.hit then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then warn("[R11C] LabItemsServer / Nov9 items not running; helper C items inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local Sh = require(RS:WaitForChild("R11CShared"))
local WC = nil
pcall(function() WC = require(SSS:WaitForChild("SOPWorldClock", 5)) end)
local KnockTag, ItemCap, BB = nil, nil, nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
pcall(function() BB = require(SSS:WaitForChild("BotBackpack", 5)) end)

local fxEv = RS:FindFirstChild("R11CFX")
if not fxEv then fxEv = Instance.new("RemoteEvent") fxEv.Name = "R11CFX" fxEv.Parent = RS end
local C11 = { version = 1, stats = { uses = {}, hits = {}, misses = 0, refused = 0, pops = 0, steals = 0, gives = 0, shuffles = 0, stars = 0, conns = 0 } }
_G.SOPItems11C = C11
local function now() return os.clock() end
local function fxAll(...) fxEv:FireAllClients(...) end
local function fxTo(p, ...) if p then fxEv:FireClient(p, ...) end end
local flat = Sh.flat
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" end
local function log(s) print("[R11C] " .. s) end
local function who(char, player) return player and player.Name or (char and char.Name) or "?" end
local function stopped() return WC ~= nil and WC.stopped() end
local function folder()
	local f = Workspace:FindFirstChild("R11CItems")
	if not f then f = Instance.new("Folder") f.Name = "R11CItems" f.Parent = Workspace end
	return f
end
local function refuse(player, text)
	C11.stats.refused += 1
	fxTo(player, "r11cRefuse", text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, delay or 0.4)
	C11.stats.uses[def.id] = (C11.stats.uses[def.id] or 0) + 1
end
local function softCd(char, def, player, t) Lab.setCd(char, def.id, t or 0.4, player) end
local function hit(e, dir, power, lift, knocker, ownerId, id, kind)
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, kind)
	if ok then C11.stats.hits[id] = (C11.stats.hits[id] or 0) + 1 end
	return ok
end
C11.hit = hit
local function aimOf(char, root, a)
	local head = char:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local dir = (finite(a.dir) and a.dir.Magnitude > 0.3) and a.dir.Unit or root.CFrame.LookVector
	local origin = (finite(a.origin) and (a.origin - hp).Magnitude < 140) and a.origin or hp
	return origin, dir, hp
end
local function standH(char, root)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ok, h = pcall(function()
		if hum.RigType == Enum.HumanoidRigType.R6 then return 3 end
		return hum.HipHeight + root.Size.Y / 2
	end)
	return (ok and type(h) == "number" and h > 0.8 and h < 20) and h or 3
end
local function rayExcl()
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { folder() }
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	prm.FilterDescendantsInstances = ex
	return prm
end
local function waterY()
	local PX = _G.SOPPillarExtras
	if PX and PX.waterY then local ok, y = pcall(PX.waterY) if ok and type(y) == "number" then return y end end
	return 0
end
local function alive(m)
	local hum = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and m:FindFirstChild("HumanoidRootPart") ~= nil
end
local function playerOf(m) return m and Players:GetPlayerFromCharacter(m) end

-- ===================== pillars (square tops, in the capital's own frame) =====================
local pc, pcT = nil, -1
local function pillars()
	if pc and now() - pcT < 0.25 then return pc end
	local arena = Workspace:FindFirstChild("Arena")
	local all = Sh.pillarsFrom(arena)
	local wy, out = waterY(), {}
	for _, p in ipairs(all) do if p.center.Y > wy + 1 then table.insert(out, p) end end
	pc, pcT = out, now()
	return out
end
C11.pillars = pillars
local function pillarAt(pos, slack)
	local best, by = nil, -math.huge
	for _, p in ipairs(pillars()) do
		if Sh.onTop(p, pos, slack or 0) and p.center.Y > by then best, by = p, p.center.Y end
	end
	return best
end
C11.pillarAt = pillarAt
local function topY(p) return (p.cap.CFrame * CFrame.new(0, p.cap.Size.Y / 2, 0)).Position.Y end
-- is this fighter standing on (near the floor of) that pillar top? (feet within -2.5..up of the top)
local function feetOn(p, e, up)
	if not Sh.onTop(p, e.root.Position, 0.5) then return false end
	local feet = e.root.Position.Y - standH(e.model, e.root)
	local ty = topY(p)
	return feet > ty - 2.5 and feet < ty + (up or 2.2)
end
local function aimedPillar(char, root, a, range)
	local origin, dir = aimOf(char, root, a)
	local r = Workspace:Raycast(origin, dir * (range + 40), rayExcl())
	local p = r and pillarAt(r.Position + Vector3.new(0, 0.5, 0), 1)
	if p then return p end
	local under = pillarAt(root.Position, 1)
	local f = unitFlat(dir)
	local best, bs = nil, math.huge
	for _, q in ipairs(pillars()) do
		if not under or q.model ~= under.model then
			local to = flat(q.center - root.Position)
			local dd = to.Magnitude
			if dd > q.half * 0.6 and dd <= range then
				local dot = to.Unit:Dot(f)
				if dot > 0.8 then local s = dd * (1 + (1 - dot) * 7) if s < bs then best, bs = q, s end end
			end
		end
	end
	return best or under
end
-- a spot on a pillar top in front of you (straight down from `ahead` studs out, then closer)
local function groundAhead(root, look, aheads)
	local prm = rayExcl()
	for _, k in ipairs(aheads) do
		local g = Workspace:Raycast(root.Position + look * k + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), prm)
		if g and g.Position.Y > waterY() + 1 and g.Normal.Y > 0.6 then
			local p = pillarAt(g.Position + Vector3.new(0, 0.5, 0), 0.5)
			if p then return g.Position, p end
		end
	end
	return nil
end

-- ===================== placed things: everything rides its pillar =====================
local recs = {} -- list of records { kind, p, cap, rel (CFrame from the capital), age, life, owner, model, ... }
C11.recs = recs
local recN = 0
local function newRec(kind, p, worldCF, t)
	recN += 1
	t.kind, t.p, t.cap, t.rel, t.age, t.n = kind, p, p.cap, p.cap.CFrame:ToObjectSpace(worldCF), 0, recN
	t.last = t.last or setmetatable({}, { __mode = "k" })
	table.insert(recs, t)
	return t
end
local function recCF(r) return r.cap.CFrame * r.rel end
C11.recCF = recCF
local function recAlive(r)
	if not (r.cap and r.cap.Parent) then return false end
	if r.cap.Position.Y + r.cap.Size.Y / 2 < waterY() - 0.5 then return false end -- its pillar sank under the water
	return true
end
local endRec -- forward
local C = Color3.fromRGB
local WHITE, PEARL, NAVY, GOLD = C(255, 255, 255), C(243, 246, 251), C(30, 42, 74), C(245, 183, 59)
local PINK, BLUE, PURPLE, CYAN, SKY = C(255, 77, 109), C(61, 139, 255), C(162, 89, 255), C(54, 214, 231), C(150, 220, 255)
local function mk(cls, props, parent)
	local p = Instance.new(cls)
	if p:IsA("BasePart") then
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth p.Material = Enum.Material.SmoothPlastic
	end
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end
local function model(name, cf)
	local m = Instance.new("Model")
	m.Name = name
	local base = mk("Part", { Name = "Base", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = cf }, m)
	m.PrimaryPart = base
	return m, base
end
local function placeModel(r)
	if r.model and r.model.Parent then
		local cf = recCF(r)
		if not r.lastCF or (r.lastCF.Position - cf.Position).Magnitude > 0.01 or r.lastCF.LookVector:Dot(cf.LookVector) < 0.99999 then
			r.model:PivotTo(cf)
			r.lastCF = cf
		end
	end
end

-- ===================== 1. MARBLES =====================
local Hn = {}
local function buildMarbles(cf, half)
	local m = model("R11CMarbles", cf)
	local rng = Random.new()
	local cols = { WHITE, BLUE, GOLD, PINK, SKY, PURPLE }
	local n = 0
	for gx = -half + 0.8, half - 0.5, 1.65 do
		for gz = -half + 0.8, half - 0.5, 1.65 do
			n += 1
			local s = rng:NextNumber(0.55, 0.8)
			local q = Vector3.new(gx + rng:NextNumber(-0.4, 0.4), s / 2, gz + rng:NextNumber(-0.4, 0.4))
			mk("Part", { Name = "Marble", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s), CFrame = cf * CFrame.new(q), Color = cols[(n % #cols) + 1],
				Material = Enum.Material.Glass, Transparency = 0.1, Reflectance = 0.25 }, m)
		end
	end
	m.Parent = folder()
	m:PivotTo(cf)
	return m
end
function Hn.r11c_marbles(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local spot, p = groundAhead(root, look, { L.ahead, L.ahead * 0.6, 2 })
	if not spot then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar to spill them!") end
	spend(char, def, player, tool, 0.4)
	local up = p.cap.CFrame.UpVector
	local cf = CFrame.lookAt(spot, spot + look, up)
	local r = newRec("marbles", p, cf, { life = L.life, owner = char, knocker = knocker, ownerId = ownerId, def = def })
	r.model = buildMarbles(cf, L.half)
	fxAll("r11cMarbles", r.model, L.half, L.life)
	log("marbles by " .. who(char, player))
	return true
end
local function stepMarbles(r, list)
	local L = r.def.lab
	local cf = recCF(r)
	for _, e in ipairs(list) do
		if e.model ~= r.owner then
			local lp = cf:PointToObjectSpace(e.root.Position)
			local feet = lp.Y - standH(e.model, e.root)
			if math.abs(lp.X) <= L.half + 0.4 and math.abs(lp.Z) <= L.half + 0.4 and feet > -2.5 and feet < 1.6 and (r.last[e.model] or -1e9) < r.age - L.again then
				r.last[e.model] = r.age
				local v = flat(e.root.AssemblyLinearVelocity)
				local d = v.Magnitude > 3 and v.Unit or unitFlat(e.root.Position - cf.Position, unitFlat(e.root.CFrame.LookVector))
				fxAll("r11cSlip", e.model, e.root.Position)
				if hit(e, d, L.power, L.lift, r.knocker, r.ownerId, r.def.id, "marbles") then
					pcall(CombatUtil.setMod, e.hum, "r11c_trip", { mult = 0.5 }, L.trip)
				end
			end
		end
	end
end

-- ===================== 2. HONEY POT (thrown on an arc, a puddle where it lands) =====================
local shots = {} -- { start, vel, G, t, maxT, last, def, owner, knocker, ownerId, id }
local shotN = 0
local function buildHoney(cf, R)
	local m = model("R11CHoney", cf)
	mk("Part", { Name = "Puddle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, R * 2, R * 2), CFrame = cf * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C(255, 196, 64), Material = Enum.Material.Glass, Transparency = 0.15, Reflectance = 0.2 }, m)
	mk("Part", { Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, R * 2 + 0.6, R * 2 + 0.6), CFrame = cf * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C(232, 150, 30), Material = Enum.Material.SmoothPlastic }, m)
	local rng = Random.new()
	for i = 1, 7 do
		local a, rr = rng:NextNumber(0, math.pi * 2), rng:NextNumber(1, R - 1.5)
		local s = rng:NextNumber(0.9, 1.8)
		mk("Part", { Name = "Blob", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s), CFrame = cf * CFrame.new(math.cos(a) * rr, 0.08, math.sin(a) * rr),
			Color = C(255, 205, 80), Material = Enum.Material.Glass, Transparency = 0.1, Reflectance = 0.25 }, m)
	end
	m.Parent = folder()
	m:PivotTo(cf)
	return m
end
function Hn.r11c_honey(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir, hp = aimOf(char, root, a)
	local aimPt = origin + dir * L.range
	local r = Workspace:Raycast(origin, dir * (L.range + 40), rayExcl())
	if r then aimPt = r.Position end
	local start = hp + unitFlat(dir) * 2
	local v = aimPt - start
	if v.Magnitude > L.range then v = v.Unit * L.range end
	if v.Magnitude < 1 then v = unitFlat(dir) * 4 end
	local G = L.grav
	local T = math.max(v.Magnitude / L.speed, 0.25)
	local vel = v / T + Vector3.new(0, 0.5 * G * T, 0)
	spend(char, def, player, tool, 0.35)
	shotN += 1
	local s = { start = start, vel = vel, G = G, t = 0, maxT = math.min(T + 1.2, 3), last = start, def = def, owner = char, knocker = knocker, ownerId = ownerId, id = shotN }
	table.insert(shots, s)
	fxAll("r11cPot", shotN, start, vel, G, s.maxT)
	return true
end
local function stepShots(dt)
	for i = #shots, 1, -1 do
		local s = shots[i]
		s.t += dt
		local t = s.t
		local p = s.start + s.vel * t - Vector3.new(0, 0.5 * s.G * t * t, 0)
		local seg = p - s.last
		local g = seg.Magnitude > 0.01 and Workspace:Raycast(s.last, seg, rayExcl())
		s.last = p
		local done, at, pl = false, nil, nil
		if g then
			done, at = true, g.Position
			if g.Normal.Y > 0.6 then pl = pillarAt(g.Position + Vector3.new(0, 0.5, 0), 0.5) end
		elseif t >= s.maxT or p.Y < waterY() - 2 then
			done, at = true, p
		end
		if done then
			table.remove(shots, i)
			if pl and alive(s.owner) then
				local L = s.def.lab
				local up = pl.cap.CFrame.UpVector
				local cf = CFrame.lookAt(at, at + unitFlat(s.vel), up)
				local rr = newRec("honey", pl, cf, { life = L.life, owner = s.owner, knocker = s.knocker, ownerId = s.ownerId, def = s.def, inside = {} })
				rr.model = buildHoney(cf, L.radius)
				fxAll("r11cPotEnd", s.id, at, true, rr.model, L.radius)
			else
				C11.stats.misses += 1
				fxAll("r11cPotEnd", s.id, at, false)
			end
		end
	end
end
local function honeyOff(r, m)
	local hum = m and m:FindFirstChildOfClass("Humanoid")
	if hum then pcall(CombatUtil.clearMod, hum, "r11c_honey" .. r.n) end
	r.inside[m] = nil
end
local function stepHoney(r, list)
	local L = r.def.lab
	local cf = recCF(r)
	local seen = {}
	for _, e in ipairs(list) do
		if e.model ~= r.owner and not CombatUtil.isProtected(e.model) then
			local lp = cf:PointToObjectSpace(e.root.Position)
			local feet = lp.Y - standH(e.model, e.root)
			if Vector3.new(lp.X, 0, lp.Z).Magnitude <= L.radius and feet > -2.5 and feet < 2.5 then
				seen[e.model] = true
				if not r.inside[e.model] then
					r.inside[e.model] = true
					pcall(CombatUtil.setMod, e.hum, "r11c_honey" .. r.n, { mult = L.slow, noJump = true, jumpMult = 0.05 }, nil)
					fxAll("r11cSticky", e.model, true)
				end
			end
		end
	end
	for m in pairs(r.inside) do if not seen[m] then honeyOff(r, m) fxAll("r11cSticky", m, false) end end
end

-- ===================== 3. BUMPER =====================
local function buildBumper(cf)
	local m = model("R11CBumper", cf)
	local function cyl(name, h, d, y, col, mat, tr)
		mk("Part", { Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, d, d), CFrame = cf * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = mat or Enum.Material.SmoothPlastic, Transparency = tr or 0 }, m)
	end
	cyl("Foot", 0.5, 4.6, 0.25, NAVY)
	cyl("Body", 2.2, 3.6, 1.6, WHITE)
	cyl("Band", 0.5, 3.8, 1.2, PINK, Enum.Material.Neon)
	cyl("Band2", 0.5, 3.8, 2.0, PINK, Enum.Material.Neon)
	cyl("Cap", 0.4, 3.9, 2.85, GOLD)
	mk("Part", { Name = "Dome", Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), CFrame = cf * CFrame.new(0, 3.0, 0), Color = PINK, Material = Enum.Material.SmoothPlastic }, m)
	mk("Part", { Name = "Shine", Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), CFrame = cf * CFrame.new(-0.55, 3.85, -0.45), Color = WHITE, Material = Enum.Material.Neon, Transparency = 0.2 }, m)
	m.Parent = folder()
	m:PivotTo(cf)
	return m
end
function Hn.r11c_bumper(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local spot, p = groundAhead(root, look, { L.ahead, L.ahead * 0.6, 2.5 })
	if not spot then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar to set it!") end
	spend(char, def, player, tool, 0.4)
	local cf = CFrame.lookAt(spot, spot + look, p.cap.CFrame.UpVector)
	local r = newRec("bumper", p, cf, { life = L.life, owner = char, knocker = knocker, ownerId = ownerId, def = def })
	r.model = buildBumper(cf)
	fxAll("r11cBumper", r.model, L.life)
	log("bumper by " .. who(char, player))
	return true
end
local function stepBumper(r, list)
	local L = r.def.lab
	local c = recCF(r).Position
	for _, e in ipairs(list) do
		if e.model ~= r.owner then
			local v = e.root.Position - c
			if flat(v).Magnitude <= L.reach and v.Y > -1 and v.Y < 6.5 and (r.last[e.model] or -1e9) < r.age - L.again then
				r.last[e.model] = r.age
				fxAll("r11cBoing", r.model, e.model)
				hit(e, unitFlat(v, unitFlat(e.root.CFrame.LookVector)), L.power, L.lift, r.knocker, r.ownerId, r.def.id, "bumper")
			end
		end
	end
end

-- ===================== 4. SPRINKLER =====================
local function buildSprinkler(cf)
	local m = model("R11CSprinkler", cf)
	local function cyl(name, h, d, y, col, mat)
		mk("Part", { Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, d, d), CFrame = cf * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = mat or Enum.Material.SmoothPlastic }, m)
	end
	cyl("Foot", 0.35, 2.6, 0.18, NAVY)
	cyl("Stem", 1.3, 0.6, 0.95, WHITE)
	cyl("Ring", 0.25, 1.1, 1.55, GOLD, Enum.Material.Metal)
	mk("Part", { Name = "Head", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = cf * CFrame.new(0, 1.9, 0), Color = CYAN, Material = Enum.Material.SmoothPlastic }, m)
	m.Parent = folder()
	m:PivotTo(cf)
	return m
end
function Hn.r11c_sprinkler(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local spot, p = groundAhead(root, look, { L.ahead, 2, 0 })
	if not spot then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar to set it!") end
	spend(char, def, player, tool, 0.4)
	local cf = CFrame.lookAt(spot, spot + look, p.cap.CFrame.UpVector)
	local r = newRec("sprinkler", p, cf, { life = L.life, owner = char, knocker = knocker, ownerId = ownerId, def = def, a0 = 0 })
	r.model = buildSprinkler(cf)
	fxAll("r11cSprinkler", r.model, L.radius, L.period, L.life)
	log("sprinkler by " .. who(char, player))
	return true
end
local function sprinklerAngle(r) return r.a0 + (r.age / r.def.lab.period) * math.pi * 2 end
C11.sprinklerAngle = sprinklerAngle
local function stepSprinkler(r, list)
	local L = r.def.lab
	local cf = recCF(r)
	local ang = sprinklerAngle(r)
	if r.model then r.model:SetAttribute("R11CAng", ang) end -- the clients draw the jet at the server's own angle
	local bar = cf:VectorToWorldSpace(Vector3.new(math.cos(ang), 0, math.sin(ang)))
	local spin = cf:VectorToWorldSpace(Vector3.new(-math.sin(ang), 0, math.cos(ang)))
	for _, e in ipairs(list) do
		if e.model ~= r.owner then
			local v = e.root.Position - cf.Position
			local fv = flat(v)
			local along = fv:Dot(flat(bar))
			local perp = (fv - flat(bar) * along).Magnitude
			local feet = v.Y - standH(e.model, e.root)
			-- the jet runs 0.4..1.6 studs over the floor: a jump clears it
			if along >= 0.5 and along <= L.radius and perp <= 2.2 and feet > -2.5 and feet < 1.4 and (r.last[e.model] or -1e9) < r.age - L.again then
				r.last[e.model] = r.age
				local out = unitFlat(fv, flat(spin))
				hit(e, unitFlat(flat(spin) + out * 0.5, out), L.power, L.lift, r.knocker, r.ownerId, r.def.id, "sprinkler")
			end
		end
	end
end

-- ===================== 5. SAFETY FENCE (real, solid parts on the edge you face) =====================
local function buildFence(cf, len, h)
	local m = model("R11CFence", cf)
	local posts = 7
	for i = 0, posts - 1 do
		local z = -len / 2 + len * i / (posts - 1)
		mk("Part", { Name = "Post", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 0.55, 0.55), CFrame = cf * CFrame.new(0, h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), Color = WHITE }, m)
		mk("Part", { Name = "Cap", Shape = Enum.PartType.Ball, Size = Vector3.new(0.75, 0.75, 0.75), CFrame = cf * CFrame.new(0, h + 0.15, z), Color = GOLD }, m)
	end
	for _, y in ipairs({ h * 0.38, h * 0.82 }) do
		mk("Part", { Name = "Rail", Size = Vector3.new(0.3, 0.42, len), CFrame = cf * CFrame.new(0, y, 0), Color = NAVY }, m)
	end
	-- the solid wall bodies bump into (thin, invisible, the fence's full height)
	mk("Part", { Name = "Wall", Size = Vector3.new(0.8, h, len + 0.4), CFrame = cf * CFrame.new(0, h / 2, 0), Transparency = 1, CanCollide = true, CanQuery = false }, m)
	m.Parent = folder()
	m:PivotTo(cf)
	return m
end
function Hn.r11c_fence(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local p = pillarAt(root.Position, 1)
	if not p then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar first!") end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local ccf = p.cap.CFrame * CFrame.new(0, p.cap.Size.Y / 2, 0) -- the top's middle, in the capital's frame
	local lp = ccf:PointToObjectSpace(root.Position)
	local ld = ccf:VectorToObjectSpace(look)
	local edge = p.half - 0.7
	local along = math.clamp
	local cfL
	if math.abs(ld.X) >= math.abs(ld.Z) then
		local sx = ld.X >= 0 and 1 or -1
		cfL = CFrame.new(sx * edge, 0, along(lp.Z, -(p.half - L.len / 2 - 0.5), p.half - L.len / 2 - 0.5))
	else
		local sz = ld.Z >= 0 and 1 or -1
		cfL = CFrame.new(along(lp.X, -(p.half - L.len / 2 - 0.5), p.half - L.len / 2 - 0.5), 0, sz * edge) * CFrame.Angles(0, math.rad(90), 0)
	end
	spend(char, def, player, tool, 0.4)
	local cf = ccf * cfL
	local r = newRec("fence", p, cf, { life = L.life, owner = char, def = def })
	r.model = buildFence(cf, L.len, L.height)
	fxAll("r11cFence", r.model, L.len, L.height, L.life)
	log("safety fence by " .. who(char, player))
	return true
end

-- ===================== 6. ROLLING LOG (client draws it from the same numbers; the server sweeps) =====================
function Hn.r11c_log(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local p = aimedPillar(char, root, a, L.range)
	if not p then softCd(char, def, player, 0.4) return refuse(player, "Aim at a pillar!") end
	for _, r in ipairs(recs) do
		if r.kind == "log" and r.cap == p.cap then softCd(char, def, player, 0.4) return refuse(player, "A log is already rolling there!") end
	end
	spend(char, def, player, tool, 0.4)
	local ccf = p.cap.CFrame * CFrame.new(0, p.cap.Size.Y / 2, 0)
	-- it rolls from the side nearest the thrower to the far side (away from them), along the top's own axis
	local lfrom = ccf:VectorToObjectSpace(flat(p.center - root.Position))
	local axis
	if flat(p.center - root.Position).Magnitude < 2 then lfrom = ccf:VectorToObjectSpace(unitFlat(root.CFrame.LookVector)) end
	if math.abs(lfrom.X) >= math.abs(lfrom.Z) then axis = Vector3.new(lfrom.X >= 0 and 1 or -1, 0, 0) else axis = Vector3.new(0, 0, lfrom.Z >= 0 and 1 or -1) end
	local cf = ccf * CFrame.lookAt(Vector3.zero, axis) -- local -Z = the roll direction
	local r = newRec("log", p, cf, { life = L.warn + L.time + 0.1, owner = char, knocker = knocker, ownerId = ownerId, def = def, half = p.half })
	fxAll("r11cLog", p.cap, r.rel, p.half, L.warn, L.time, L.dia)
	log("rolling log on " .. p.model.Name .. " by " .. who(char, player))
	return true
end
local function logAt(r) -- the log's position along the roll (studs from the middle, -half-1 .. half+1), nil before / after
	local L = r.def.lab
	if r.age < L.warn then return nil end
	local s = math.clamp((r.age - L.warn) / L.time, 0, 1)
	return -(r.half + 1) + (2 * r.half + 2) * s
end
C11.logAt = logAt
local function stepLog(r, list)
	local L = r.def.lab
	local x = logAt(r)
	if not x then return end
	local cf = recCF(r)
	for _, e in ipairs(list) do
		if e.model ~= r.owner and not r.last[e.model] then
			local lp = cf:PointToObjectSpace(e.root.Position)
			local feet = lp.Y - standH(e.model, e.root)
			local along = -lp.Z -- distance along the roll direction
			if math.abs(lp.X) <= r.half + 0.5 and math.abs(along - x) <= L.dia / 2 + 0.9 and feet > -2.5 and feet < L.dia - 0.3 then
				r.last[e.model] = true
				hit(e, cf.LookVector, L.power, L.lift, r.knocker, r.ownerId, r.def.id, "log")
			end
		end
	end
end

-- ===================== 7. BUBBLE WRAP (push()'s parry hook) =====================
local wraps = setmetatable({}, { __mode = "k" }) -- [char] = { n, age, life, token }
C11.wraps = wraps
local function wrapEnd(char, why)
	local w = wraps[char]
	if not w then return end
	wraps[char] = nil
	pcall(function()
		char:SetAttribute("R11CWrapN", nil)
		local mir = char:GetAttribute("B1MirrorUntil")
		if type(mir) == "number" and mir > now() then char:SetAttribute("SOPParryUntil", mir) -- a Mirror is still up: leave its parry
		else char:SetAttribute("SOPParryUntil", nil) end
	end)
	fxAll("r11cWrapEnd", char, why)
end
function Hn.r11c_wrap(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	if wraps[char] then softCd(char, def, player, 0.4) return refuse(player, "Already wrapped!") end
	spend(char, def, player, tool, 0.4)
	wraps[char] = { n = L.hits, age = 0, life = L.time }
	char:SetAttribute("R11CWrapN", L.hits)
	char:SetAttribute("SOPParryKnock", 0) -- the hitter is not blown back (0 power = no push, no %): the hit just pops a bubble
	char:SetAttribute("SOPParryLift", 0)
	char:SetAttribute("SOPParryUntil", now() + 1)
	fxAll("r11cWrap", char, L.hits)
	return true
end
local function stepWraps(dt, frozen)
	for ch, w in pairs(wraps) do
		if not alive(ch) then wrapEnd(ch, "gone")
		else
			if not frozen then w.age += dt end
			if w.age >= w.life then wrapEnd(ch, "time")
			else
				-- keep the parry window open just ahead of now (a Mirror / Wind Sword ending clears it; we put it back)
				local u = ch:GetAttribute("SOPParryUntil")
				if type(u) ~= "number" or u < now() + 0.5 then ch:SetAttribute("SOPParryUntil", now() + 1) end
				if (ch:GetAttribute("B1MirrorUntil") or 0) <= now() then
					if ch:GetAttribute("SOPParryKnock") ~= 0 then ch:SetAttribute("SOPParryKnock", 0) end
					if ch:GetAttribute("SOPParryLift") ~= 0 then ch:SetAttribute("SOPParryLift", 0) end
				end
			end
		end
	end
end
local function popWrap(model, attacker, attackerPos)
	local w = wraps[model]
	if not w then return end
	w.n -= 1
	C11.stats.pops += 1
	local r = model:FindFirstChild("HumanoidRootPart")
	fxAll("r11cPop", model, r and r.Position or attackerPos, w.n)
	model:SetAttribute("R11CWrapN", w.n)
	if w.n <= 0 then wrapEnd(model, "popped") end
end
C11.popWrap = popWrap
-- chain onto ItemHandler.onParry (LabItemsServer's Wind Sword effect, the batch-1 Mirror): a wrapped fighter's parry pops a bubble,
-- everything else goes on to whatever was there. A Mirror that is up wins (it bounces the hit back; no bubble is spent).
local function parryWrapFor(prevFn)
	local fn
	fn = function(model, attacker, attackerPos)
		if typeof(model) == "Instance" and wraps[model] and not ((model:GetAttribute("B1MirrorUntil") or 0) > now()) then
			popWrap(model, attacker, attackerPos)
			return
		end
		if prevFn then return prevFn(model, attacker, attackerPos) end
	end
	return fn
end
task.spawn(function()
	for _ = 1, 3000 do
		local ih = _G.SOPItemHandler
		local prevFn = ih and ih.onParry
		if prevFn then
			C11.parryWrap = parryWrapFor(prevFn)
			ih.onParry = C11.parryWrap
			break
		end
		task.wait(0.2)
	end
	-- watchdog: if the bare Wind Sword handler is ever put back over us, wrap it again
	while true do
		task.wait(2)
		local ih = _G.SOPItemHandler
		if ih and Lab.onParry and ih.onParry == Lab.onParry then
			C11.parryWrap = parryWrapFor(ih.onParry)
			ih.onParry = C11.parryWrap
		end
	end
end)

-- ===================== 8. GRAB BAG + MYSTERY BOX (hold cap 6) =====================
local function counts(t)
	if not t:IsA("Tool") then return false end
	if ItemCap and ItemCap.counts then return ItemCap.counts(t) end
	return not t:GetAttribute("SOPStarter")
end
local function bagOf(m) -- where unequipped items live
	local pl = playerOf(m)
	if pl then return pl:FindFirstChildOfClass("Backpack") or pl:FindFirstChild("Backpack") end
	return BB and BB.get(m, true) or nil
end
local function heldCount(m) -- items held (bag + hand), not counting ones already used up
	local n = 0
	local pl = playerOf(m)
	local bag = pl and (pl:FindFirstChildOfClass("Backpack") or pl:FindFirstChild("Backpack")) or (BB and BB.get(m, false))
	for _, c in ipairs({ bag, m }) do
		if c then for _, t in ipairs(c:GetChildren()) do if counts(t) and not t:GetAttribute("UsedUp") then n += 1 end end end
	end
	return n
end
C11.heldCount = heldCount
local function stealable(m)
	local pl = playerOf(m)
	local bag = pl and (pl:FindFirstChildOfClass("Backpack") or pl:FindFirstChild("Backpack")) or (BB and BB.get(m, false))
	local out = {}
	if bag then for _, t in ipairs(bag:GetChildren()) do if counts(t) and not t:GetAttribute("UsedUp") then table.insert(out, t) end end end
	return out
end
C11.stealable = stealable
local function stealN(m) -- the number the preview reads (0 when shielded / dead)
	if not alive(m) or CombatUtil.isProtected(m) then return 0 end
	return #stealable(m)
end
local function grabCands(char)
	local out = {}
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		table.insert(out, { model = e.model, root = e.root, alive = e.hum.Health > 0, steal = stealN(e.model), e = e })
	end
	return out
end
local function sightFn(origin, v)
	local r = Workspace:Raycast(origin, v, rayExcl())
	return r == nil
end
local function giveTo(m, t)
	local bag = bagOf(m)
	if not bag then t:Destroy() return false end
	t.Parent = bag
	return true
end
local function liveTools(exclude)
	local out = {}
	local items = SS:FindFirstChild("Items")
	if items then for _, t in ipairs(items:GetChildren()) do if t:IsA("Tool") and not exclude[t.Name] then table.insert(out, t) end end end
	return out
end
function Hn.r11c_grab(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir = aimOf(char, root, a)
	local c = Sh.grabPick(origin, dir, L.range, grabCands(char), sightFn)
	if not c then
		softCd(char, def, player, 0.4)
		C11.stats.misses += 1
		fxAll("r11cGrabMiss", char)
		return refuse(player, "Aim at someone with items!")
	end
	local list = stealable(c.model)
	if #list == 0 then softCd(char, def, player, 0.4) return refuse(player, "Their bag is empty!") end
	local t = list[math.random(1, #list)]
	spend(char, def, player, tool, 0.3)
	local victim = c.model
	t.Parent = nil -- out of their bag right away (they can't use it any more)
	C11.stats.steals += 1
	fxAll("r11cGrab", char, victim, t.Name)
	local vp = playerOf(victim)
	if vp then fxTo(vp, "r11cRefuse", "Your " .. t.Name .. " got stolen!") end
	log(("grab bag: %s took %s from %s"):format(who(char, player), t.Name, victim.Name))
	task.delay(0.5, function()
		if alive(char) and heldCount(char) < (ItemCap and ItemCap.MAX or 6) then giveTo(char, t)
		elseif alive(victim) then giveTo(victim, t)
		else t:Destroy() end
	end)
	return true
end
function Hn.r11c_box(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local pool = liveTools({ [def.tool] = true })
	if #pool == 0 then softCd(char, def, player, 0.4) return refuse(player, "No items to find!") end
	spend(char, def, player, tool, 0.3)
	fxAll("r11cBox", char)
	task.delay(0.5, function()
		if not alive(char) then return end
		local got = {}
		local cap = ItemCap and ItemCap.MAX or 6
		local pick = _G.SOPItemPick -- (the lead's rarity-weighted pick, when there is one: fn(pool) -> Tool)
		for _ = 1, L.give do
			if heldCount(char) >= cap then break end
			local tpl = nil
			if type(pick) == "function" then local ok, x = pcall(pick, pool) if ok and typeof(x) == "Instance" and x:IsA("Tool") and x.Name ~= def.tool then tpl = x end end
			tpl = tpl or pool[math.random(1, #pool)]
			local t = tpl:Clone()
			if giveTo(char, t) then table.insert(got, t.Name) C11.stats.gives += 1 end
		end
		fxAll("r11cBoxGot", char, got)
		if player then fxTo(player, "r11cRefuse", #got > 0 and ("You got: " .. table.concat(got, " + ")) or "Your bag is full!") end
	end)
	return true
end
-- the Grab Bag preview's number on every fighter (only written when it changes)
local function publishSteal()
	for _, e in ipairs(CombatUtil.getTargets(nil)) do
		local n = stealN(e.model)
		if e.model:GetAttribute(Sh.ATTR_STEAL) ~= n then e.model:SetAttribute(Sh.ATTR_STEAL, n) end
	end
end

-- ===================== 9. MOMENTS (one at a time; a big warning first) =====================
local moment = nil -- { kind, owner, age, warn, time, def, knocker, ownerId, ... }
C11.moment = function() return moment end
local function momentBusy(char, def, player)
	if moment then softCd(char, def, player, 0.5) refuse(player, "Wait, a big item is already happening!") return true end
	return false
end
local function momentEnd(why)
	local m = moment
	if not m then return end
	moment = nil
	if m.kind == "gust" then fxAll("r11cGustEnd") end
	if m.kind == "ice" then
		fxAll("r11cIceEnd")
		for mdl in pairs(m.vuln or {}) do
			pcall(function() if mdl:GetAttribute("R11CIce") then mdl:SetAttribute("R11CIce", nil) mdl:SetAttribute("SOPKnockVulnUntil", nil) end end)
		end
	end
	if m.kind == "shuffle" then fxAll("r11cShuffleEnd", why) end
	fxAll("r11cMomentEnd", m.kind, why)
end
local function startMoment(kind, char, def, knocker, ownerId, extra)
	moment = { kind = kind, owner = char, age = 0, warn = def.lab.warn or 0, time = def.lab.time or 0, def = def, knocker = knocker, ownerId = ownerId, last = setmetatable({}, { __mode = "k" }) }
	for k, v in pairs(extra or {}) do moment[k] = v end
	return moment
end
-- STAR SHOWER
function Hn.r11c_stars(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	if momentBusy(char, def, player) then return false end
	spend(char, def, player, tool, 0.4)
	local L = def.lab
	startMoment("stars", char, def, knocker, ownerId, { nextAt = L.warn, stars = {} })
	fxAll("r11cMomentWarn", "stars", char, L.warn, L.time)
	log("star shower by " .. who(char, player))
	return true
end
local function spawnStars(m, list)
	local L = m.def.lab
	local rng = Random.new()
	local ownerR = m.owner and m.owner:FindFirstChild("HumanoidRootPart")
	for _, p in ipairs(pillars()) do
		local on = {}
		for _, e in ipairs(list) do if e.model ~= m.owner and Sh.onTop(p, e.root.Position, 1) then table.insert(on, e) end end
		if #on > 0 then
			local ccf = p.cap.CFrame * CFrame.new(0, p.cap.Size.Y / 2, 0)
			local spot = nil
			for _ = 1, 6 do
				local q
				if rng:NextNumber() < 0.6 then
					local e = on[rng:NextInteger(1, #on)]
					local lp = ccf:PointToObjectSpace(e.root.Position)
					local a, rr = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0, 3.5)
					q = Vector3.new(lp.X + math.cos(a) * rr, 0, lp.Z + math.sin(a) * rr)
				else
					q = Vector3.new(rng:NextNumber(-p.half + 3, p.half - 3), 0, rng:NextNumber(-p.half + 3, p.half - 3))
				end
				q = Vector3.new(math.clamp(q.X, -p.half + 1.5, p.half - 1.5), 0, math.clamp(q.Z, -p.half + 1.5, p.half - 1.5))
				local w = ccf:PointToWorldSpace(q)
				-- never on you: no star lands within 7 studs of the one who used it
				if not ownerR or flat(w - ownerR.Position).Magnitude > L.radius + 2 then spot = q break end
			end
			if spot then
				C11.stats.stars += 1
				local s = newRec("star", p, ccf * CFrame.new(spot), { life = L.shadow + 0.2, owner = m.owner, knocker = m.knocker, ownerId = m.ownerId, def = m.def, fired = false })
				fxAll("r11cStar", p.cap, s.rel, L.shadow, L.radius)
			end
		end
	end
end
local function stepStar(r, list)
	local L = r.def.lab
	if r.fired or r.age < L.shadow then return end
	r.fired = true
	local c = recCF(r).Position
	local m = moment
	for _, e in ipairs(list) do
		if e.model ~= r.owner then
			local v = e.root.Position - c
			local again = m and m.kind == "stars" and m.last[e.model]
			if flat(v).Magnitude <= L.radius and v.Y > -2 and v.Y < 7 and not (again and m.age - again < 1.2) then
				if m and m.kind == "stars" then m.last[e.model] = m.age end
				hit(e, unitFlat(v, unitFlat(e.root.CFrame.LookVector)), L.power, L.lift, r.knocker, r.ownerId, r.def.id, "star")
			end
		end
	end
end
-- BIG GUST
function Hn.r11c_gust(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	if momentBusy(char, def, player) then return false end
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	spend(char, def, player, tool, 0.4)
	local L = def.lab
	startMoment("gust", char, def, knocker, ownerId, { dir = look, going = false })
	fxAll("r11cMomentWarn", "gust", char, L.warn, L.time, look)
	log("big gust by " .. who(char, player))
	return true
end
local function gustSpeedFor(m, model)
	local L = m.def.lab
	local s = L.speed * (CombatUtil.dmgMult and CombatUtil.dmgMult(model) or 1)
	if (model:GetAttribute("SOPKnockResistUntil") or 0) > now() then s *= math.clamp(model:GetAttribute("SOPKnockResist") or 1, 0.2, 1) end
	return math.min(s, L.maxSpeed)
end
C11.gustSpeedFor = gustSpeedFor
local function stepGustBots(m, list, dt)
	local L = m.def.lab
	for _, e in ipairs(list) do
		if e.isBot and e.model ~= m.owner and not CombatUtil.isProtected(e.model) and not e.root:FindFirstChild("SOPItemKnock") then
			local step = Sh.safeStep(pillars(), e.root.Position, m.dir * gustSpeedFor(m, e.model) * dt, L.edge)
			if step.Magnitude > 0 then
				e.root.CFrame = e.root.CFrame + step
				m.moved = (m.moved or 0) + step.Magnitude
			end
		end
	end
end
-- SNOW GLOBE
function Hn.r11c_ice(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	if momentBusy(char, def, player) then return false end
	spend(char, def, player, tool, 0.4)
	local L = def.lab
	startMoment("ice", char, def, knocker, ownerId, { going = false, vuln = setmetatable({}, { __mode = "k" }), vel = setmetatable({}, { __mode = "k" }) })
	fxAll("r11cMomentWarn", "ice", char, L.warn, L.time)
	log("snow globe by " .. who(char, player))
	return true
end
local function stepIce(m, list, dt)
	local L = m.def.lab
	for _, e in ipairs(list) do
		if e.model ~= m.owner and not CombatUtil.isProtected(e.model) then
			-- hits on icy fighters x1.2 (push()'s own SOPKnockVuln hook, kept just ahead of now while the ice lasts; never lowers a bigger one)
			local cur = e.model:GetAttribute("SOPKnockVulnUntil")
			local foreign = type(cur) == "number" and cur > now() and not e.model:GetAttribute("R11CIce")
			if not (foreign and (e.model:GetAttribute("SOPKnockVuln") or 1) > L.mult) then
				e.model:SetAttribute("SOPKnockVuln", L.mult)
				e.model:SetAttribute("SOPKnockVulnUntil", now() + 0.4)
				e.model:SetAttribute("R11CIce", true)
				m.vuln[e.model] = true
			end
			if e.isBot then
				-- a bot slides: its sideways speed only slowly follows where it wants to go (players do this on their own client)
				local v = e.root.AssemblyLinearVelocity
				local prev = m.vel[e.model] or v
				local k = 1 - (1 - L.grip) ^ (math.max(dt, 1 / 240) * 60)
				local nv = prev:Lerp(v, k)
				local ok = Sh.safeStep(pillars(), e.root.Position, flat(nv) * 0.3, 1.5).Magnitude > 0.05 or flat(nv).Magnitude < 0.5
				if ok and not e.root:FindFirstChild("SOPItemKnock") then
					pcall(function() e.root.AssemblyLinearVelocity = Vector3.new(nv.X, v.Y, nv.Z) end)
					m.vel[e.model] = Vector3.new(nv.X, 0, nv.Z)
				else
					m.vel[e.model] = flat(v)
				end
			end
		end
	end
end
-- SHUFFLE
local function onAPillar(e)
	if CombatUtil.isProtected(e.model) or e.root:FindFirstChild("SOPItemKnock") then return nil end
	local p = pillarAt(e.root.Position, 0)
	if not p then return nil end
	local feet = e.root.Position.Y - standH(e.model, e.root)
	local ty = topY(p)
	if feet < ty - 2 or feet > ty + 4 then return nil end
	return p
end
local function shuffleCands(owner)
	local out = {}
	local all = CombatUtil.getTargets(nil)
	for _, e in ipairs(all) do if onAPillar(e) then table.insert(out, e) end end
	return out
end
C11.shuffleCands = shuffleCands
function Hn.r11c_shuffle(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	if momentBusy(char, def, player) then return false end
	local L = def.lab
	local c = shuffleCands(char)
	local others = 0
	for _, e in ipairs(c) do if e.model ~= char then others += 1 end end
	if #c < 2 or others < 1 then softCd(char, def, player, 0.4) return refuse(player, "Not enough fighters on pillars!") end
	spend(char, def, player, tool, 0.4)
	local models = {}
	for _, e in ipairs(c) do table.insert(models, e.model) end
	startMoment("shuffle", char, def, knocker, ownerId, { warn = L.count, time = 0.3, models = models, done = false })
	fxAll("r11cMomentWarn", "shuffle", char, L.count, 0.3, models)
	log(("shuffle by %s: %d fighters"):format(who(char, player), #models))
	return true
end
local function doShuffle(m)
	local set = {}
	for _, x in ipairs(m.models) do set[x] = true end
	local list = {}
	for _, e in ipairs(shuffleCands(nil)) do if set[e.model] then table.insert(list, e) end end
	if #list < 2 then fxAll("r11cShuffleFizzle") return 0 end
	-- Sattolo: one big cycle, so nobody lands on their own spot
	local idx = {}
	for i = 1, #list do idx[i] = i end
	for i = #list, 2, -1 do local j = math.random(1, i - 1) idx[i], idx[j] = idx[j], idx[i] end
	local spots = {}
	for i, e in ipairs(list) do spots[i] = e.root.Position - Vector3.new(0, standH(e.model, e.root), 0) end
	local pairsOut = {}
	for i, e in ipairs(list) do
		local to = spots[idx[i]] + Vector3.new(0, standH(e.model, e.root) + 0.2, 0)
		local look = unitFlat(e.root.CFrame.LookVector)
		local from = e.root.Position
		pcall(function() e.root.CFrame = CFrame.lookAt(to, to + look) e.root.AssemblyLinearVelocity = Vector3.zero end)
		e.model:SetAttribute("LastTeleport", os.clock())
		table.insert(pairsOut, { e.model, from, to })
	end
	C11.stats.shuffles += 1
	fxAll("r11cShuffled", pairsOut)
	return #list
end
C11.doShuffle = doShuffle
local function stepMoment(dt, frozen, list)
	local m = moment
	if not m then return end
	if not alive(m.owner) then momentEnd("owner gone") return end
	if frozen then return end
	m.age += dt
	local L = m.def.lab
	if m.kind == "stars" then
		if m.age >= m.warn and m.age <= m.warn + m.time and m.age >= m.nextAt then
			m.nextAt += L.every
			spawnStars(m, list)
		end
		if m.age > m.warn + m.time + L.shadow + 0.3 then momentEnd("done") end
	elseif m.kind == "gust" then
		if m.age >= m.warn and not m.going then m.going = true fxAll("r11cGustGo", m.owner, m.dir, L.speed, L.maxSpeed, L.edge, L.time) end
		if m.going then stepGustBots(m, list, dt) end
		if m.age > m.warn + m.time then momentEnd("done") end
	elseif m.kind == "ice" then
		if m.age >= m.warn and not m.going then m.going = true fxAll("r11cIceGo", m.owner, L.time, L.grip) end
		if m.going then stepIce(m, list, dt) end
		if m.age > m.warn + m.time then momentEnd("done") end
	elseif m.kind == "shuffle" then
		if m.age >= m.warn and not m.done then m.done = true m.count = doShuffle(m) end
		if m.age > m.warn + m.time then momentEnd("done") end
	end
end

-- ===================== the step loop (one connection) =====================
endRec = function(r, i, why)
	table.remove(recs, i)
	if r.kind == "honey" then for mdl in pairs(r.inside) do honeyOff(r, mdl) fxAll("r11cSticky", mdl, false) end end
	if r.model and r.model.Parent then
		fxAll("r11cGone", r.kind, r.model, recCF(r).Position)
		Debris:AddItem(r.model, 0.35)
	end
	if r.kind == "log" or r.kind == "star" then fxAll("r11cRecEnd", r.kind, r.n) end
end
local STEP = { marbles = stepMarbles, honey = stepHoney, bumper = stepBumper, sprinkler = stepSprinkler, log = stepLog, star = stepStar }
local pubT = 0
local function step(dt)
	dt = math.min(dt, 0.1)
	local frozen = stopped()
	if frozen ~= C11.frozen then C11.frozen = frozen Workspace:SetAttribute("R11CFrozen", frozen or nil) end -- the clients' wind / ice / log / star drawings hold too
	stepWraps(dt, frozen)
	if not frozen then stepShots(dt) end
	local list = nil
	if #recs > 0 or moment then list = CombatUtil.getTargets(nil) end
	stepMoment(dt, frozen, list or {})
	for i = #recs, 1, -1 do
		local r = recs[i]
		if not recAlive(r) then endRec(r, i, "pillar")
		elseif r.owner and not alive(r.owner) then endRec(r, i, "owner")
		else
			placeModel(r)
			if not frozen then
				r.age += dt
				if r.age > r.life then endRec(r, i, "time")
				else
					local f = STEP[r.kind]
					if f then local ok, err = pcall(f, r, list) if not ok then warn("[R11C] " .. r.kind .. ": " .. tostring(err)) end end
				end
			end
		end
	end
	pubT += dt
	if pubT >= 0.25 then pubT = 0 pcall(publishSteal) end
end
C11.step = step
for k, fn in pairs(Hn) do
	Lab.HANDLERS[k] = function(...)
		local ok, res = pcall(fn, ...)
		if not ok then warn("[R11C] " .. k .. ": " .. tostring(res)) return false end
		return res
	end
end
C11.HANDLERS = Hn
RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(step, dt)
	if not ok then warn("[R11C] step: " .. tostring(err)) end
end)
C11.stats.conns += 1
-- a new round: everything placed, thrown or running goes away
local function clearAll(why)
	for i = #recs, 1, -1 do endRec(recs[i], i, why) end
	table.clear(shots)
	for ch in pairs(wraps) do wrapEnd(ch, why) end
	momentEnd(why)
	local f = Workspace:FindFirstChild("R11CItems")
	if f then f:ClearAllChildren() end
	fxAll("r11cClear")
end
C11.clearAll = clearAll
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then clearAll(state) end
	end)
	C11.stats.conns += 1
end
log("ready")
return nil
