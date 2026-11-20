-- PillarItems11AServer (assistant, Nov 11 2026, SOP Test). The server side of ITEM REHAUL helper A: 16 HIT items
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Nov11A). the owner, 12:03 AM Nov 11: "Each item needs a clear purpose a kid can understand in
-- about 5 seconds, readable counterplay ... Make them feel different without turning every hit into an instant unfair knockout. Keep the
-- damage % system consistent." Each item does ONE obvious thing, modelled on a proven party-game item:
--   Foam Bat        hold to charge, let go to swing (Smash Home-Run Bat)                       push 40..52
--   Leaf Blower     2.5 s of wind in a lane ahead, step aside to escape (Smash FLUDD)           push 13 per gust, max 3 gusts each
--   Homing Bee      a slow bee chases the nearest rival for 4 s (Mario Kart homing shell)       push 44
--   Magnet          a warning ring, then rivals on your pillar get pulled close (no %)           pull 13 st/s, stops 4 studs from you
--   Cream Pie       lobbed pie: small push + cream on their screen corners 2 s                  push 36
--   Dodgeball       fast throw, bounces on to the next rival close by                           push 38 then 30
--   Party Bomb      lands, blinks 1.5 s with a ring, then pops everyone in the ring (Bob-omb)   push 50 centre .. 35 edge
--   Toy Car         a wind-up car drives along the floor, bumps the first rival (green shell)   push 40
--   Uppercut Mitt   punch straight UP: they land near where they were (Smash up-smash)          push 30, lift 1.3
--   Party Horn      unrolls 16 studs, boops the first rival on the line                         push 34
--   Pepper Shaker   a puff: anyone in it sneezes 3x, each ACHOO pushes them away                3 x push 18
--   Toss Mitts      grab the rival in front for 0.6 s, then toss them the way you face (grab)   push 50
--   Pin             pops item shields (Mirror, Metal Box, Bubble Wrap, Fort), then a poke       push 30
--   Tickle Feather  2 s giggles: no items, no jumping, tiny push (Slap Battles stun)            push 20
--   Bounce Cap      8 s: land on a rival's head, bounce up, bonk them (Mario stomp)            push 40
--   Mega Beach Ball a huge slow ball rolls straight ahead for 3 s (Fall Guys big balls)         push 46 each
-- Balance (lead's rule): nothing over the Boxing Glove (58); at 0% from the middle of a start pillar nothing travels over 17 emulator
-- studs (all <= 52 here: <= 14.6 studs). Every knock goes through _G.SOPItemsNov9.hit -> ItemHandler.pushItem, where the damage %
-- helper multiplies it and adds % (no knock maths here). Melee hits pick their target AT the contact frame (where the rival really is),
-- thrown things check walls / pillars / forts on every step (cover), anything left on a pillar rides that pillar (moving / sinking).
-- Movement of a PLAYER's own body (Magnet pull, Toss hold, Bounce Cap bounce) is done by that player's client (R11AFX), bots here.
-- Timers use the SOPWorldClock task shim and step loops stand still while Chronos has time stopped. Plugs into LabItemsServer HANDLERS
-- (ItemHandler's gating runs first: round / GO! / frozen / grabbed / silenced / rate limit). Locked scripts untouched; no uploads.
local WC = nil
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) if ok and type(W) == "table" then WC = W return W.task end return task end)()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and N9 and N9.hit and N9.pillars then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then warn("[R11A] LabItemsServer / Nov9 items not running; helper-A items inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))

local fxEv = RS:FindFirstChild("R11AFX")
if not fxEv then fxEv = Instance.new("RemoteEvent") fxEv.Name = "R11AFX" fxEv.Parent = RS end
local A = { version = 1, stats = { uses = {}, hits = {}, misses = 0, refused = 0, pops = 0, grabs = 0, stomps = 0 } }
_G.SOPItems11A = A
local function now() return os.clock() end
-- game time: stands still while Chronos has time stopped (all lifetimes / fuses below run on it)
local gt = 0
local function stopped() return WC ~= nil and WC.stopped and WC.stopped() == true end
local function gnow() return gt end
A.gnow = gnow
local function fxAll(...) fxEv:FireAllClients(...) end
local function fxTo(p, ...) if p then fxEv:FireClient(p, ...) end end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" end
local function log(s) print("[R11A] " .. s) end
local function who(char, player) return player and player.Name or (char and char.Name) or "?" end
local function folder()
	local f = Workspace:FindFirstChild("R11AItems")
	if not f then f = Instance.new("Folder") f.Name = "R11AItems" f.Parent = Workspace end
	return f
end
local function alive(m)
	if not (m and m.Parent) then return false end
	local h = m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0 and m:FindFirstChild("HumanoidRootPart") ~= nil
end
local function playerOf(m) return m and Players:GetPlayerFromCharacter(m) or nil end
local function refuse(player, text)
	A.stats.refused += 1
	fxTo(player, "r11refuse", text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, delay or 0.4)
	A.stats.uses[def.id] = (A.stats.uses[def.id] or 0) + 1
end
local function softCd(char, def, player, t) Lab.setCd(char, def.id, t or 0.4, player) end
local function hit(e, dir, power, lift, knocker, ownerId, id, kind)
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, kind)
	if ok then A.stats.hits[id] = (A.stats.hits[id] or 0) + 1 end
	return ok
end
A.hit = hit
local function entry(m)
	local r = m and m:FindFirstChild("HumanoidRootPart")
	local h = m and m:FindFirstChildOfClass("Humanoid")
	if not (r and h) then return nil end
	return { model = m, root = r, hum = h, player = playerOf(m) }
end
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
local function rayExcl(extra)
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { folder() }
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11AFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if extra then for _, x in ipairs(extra) do table.insert(ex, x) end end
	prm.FilterDescendantsInstances = ex
	return prm
end
A.rayExcl = rayExcl
-- cover: is there a wall / pillar / fort between a and b?
local function blocked(a, b, prm)
	local v = b - a
	if v.Magnitude < 0.05 then return false end
	return Workspace:Raycast(a, v, prm or rayExcl()) ~= nil
end
A.blocked = blocked
-- whoever is in front: within reach (flat), |dy| < 8, in a cone of the aim OR the body's facing, in sight; nearest first
local function inFront(char, root, look, reach, dotMin)
	local body = unitFlat(root.CFrame.LookVector, look)
	local e, bd = nil, math.huge
	local prm = nil
	for _, x in ipairs(CombatUtil.getTargets(char)) do
		local v = x.root.Position - root.Position
		local f = flat(v)
		local dd = f.Magnitude
		local dot = dd > 0.5 and math.max(f.Unit:Dot(look), f.Unit:Dot(body)) or 1
		if dd <= reach and math.abs(v.Y) < 8 and dot >= dotMin and dd < bd then
			prm = prm or rayExcl()
			if not blocked(root.Position, x.root.Position, prm) then e, bd = x, dd end
		end
	end
	return e
end
A.inFront = inFront
-- the rival nearest the aim ray, in sight
local function aimTarget(char, origin, dir, range, assist)
	local best, bs = nil, math.huge
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local v = e.root.Position - origin
		local along = v:Dot(dir)
		if along > 2 and along < range then
			local perp = (v - dir * along).Magnitude
			if perp <= 3.5 + along * (assist or 0.06) then
				local s = perp / math.max(along, 1) + along * 0.0015
				if s < bs and not blocked(origin, e.root.Position) then best, bs = e, s end
			end
		end
	end
	return best
end
local function waterY()
	local PX = _G.SOPPillarExtras
	if PX and PX.waterY then local ok, y = pcall(PX.waterY) if ok and type(y) == "number" then return y end end
	return 0
end
local C = Color3.fromRGB
local WHITE, PEARL, NAVY, GOLD = C(255, 255, 255), C(243, 246, 251), C(30, 42, 74), C(245, 183, 59)
local PINK, BLUE, PURPLE, CYAN, SKY = C(255, 77, 109), C(61, 139, 255), C(162, 89, 255), C(54, 214, 231), C(150, 220, 255)
local function mk(cls, props, parent)
	local p = Instance.new(cls)
	if p:IsA("BasePart") then
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	end
	for k, v in pairs(props) do if k ~= "Mesh" then p[k] = v end end
	if props.Mesh then local sm = Instance.new("SpecialMesh") sm.MeshType = props.Mesh sm.Parent = p end
	p.Parent = parent
	return p
end
-- a world model built of parts, all positioned relative to the model's pivot (one PivotTo moves it)
local function model(name, pivot, parts)
	local m = Instance.new("Model")
	m.Name = name
	local root = nil
	for _, s in ipairs(parts) do
		local cls = s.cls or "Part"
		local props = { Name = s.name or "Part", Size = s.size, CFrame = pivot * (s.cf or CFrame.new()), Color = s.color or WHITE,
			Material = s.mat or Enum.Material.SmoothPlastic, Transparency = s.tr or 0, Reflectance = s.refl or 0 }
		if s.shape then props.Shape = s.shape end
		if s.mesh then props.Mesh = s.mesh end
		local p = mk(cls, props, m)
		root = root or p
	end
	m.PrimaryPart = root
	m:SetAttribute("R11A", true)
	m.Parent = folder()
	return m
end
A.model = model
-- pillars: the part a thing sits on, so it rides that pillar when it moves (Closing Pillars) or sinks
local function capOf(pl)
	if not pl then return nil end
	local cap = pl.model:FindFirstChild("capital_geom") or pl.model:FindFirstChild("capital_geom", true)
	return (cap and cap:IsA("BasePart")) and cap or nil
end
local function attachAt(pos)
	local pl = N9.pillarUnder(pos, 1.5)
	local cap = capOf(pl)
	if not cap then return nil end
	return { part = cap, off = cap.CFrame:PointToObjectSpace(pos), pl = pl }
end
local function follow(att, fb)
	if att and att.part and att.part.Parent then return att.part.CFrame:PointToWorldSpace(att.off) end
	return fb
end
A.attachAt, A.follow = attachAt, follow
local function onPillar(e)
	local pl = N9.pillarUnder(e.root.Position, 1)
	return pl
end
local BALL, CYL, BLOCK = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Block
local SPH = Enum.MeshType.Sphere
local NEON, GLASS, METAL = Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Metal
local Hn = {}
local steps = {} -- name -> fn(dt) run every Heartbeat while time runs

-- ===================== MELEE (Foam Bat, Uppercut Mitt, Pin, Tickle Feather, Toss Mitts) =====================
-- The swing plays at once; the target is chosen AT the contact frame (o.windup later), from where everyone really is then.
-- A miss keeps the item (only a short cooldown); a hit spends one use.
local function meleeAt(char, root, def, a, knocker, ownerId, player, tool, o)
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	softCd(char, def, player, L.cooldown or 0.5)
	fxAll("r11swing", def.id, char, look, o.fx)
	task.delay(o.windup or L.windup or 0.08, function()
		if not alive(char) then return end
		local lk = look -- the aim of the press (the body's own facing also counts inside inFront)
		local e = inFront(char, root, lk, o.reach or L.reach, o.dot or L.dot or 0.3)
		if not e then
			A.stats.misses += 1
			fxAll("r11whiff", def.id, char, lk)
			return
		end
		spend(char, def, player, tool, 0.15)
		local to = unitFlat(e.root.Position - root.Position, lk)
		local hd = unitFlat(to + lk, lk)
		local okH, err = pcall(o.onHit, e, hd, lk)
		if not okH then warn("[R11A] " .. def.id .. " hit: " .. tostring(err)) end
	end)
	return true
end
A.meleeAt = meleeAt

-- 1. FOAM BAT: hold to charge (the server times it), let go to swing. A tap = 40, a full 1 s charge = 52.
local charging = setmetatable({}, { __mode = "k" })
A.charging = charging
function Hn.r11a_bat(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local L = def.lab
	if a.phase == "start" then
		if Lab.onCd(char, def.id) then return false end
		charging[char] = { t0 = now() }
		fxAll("r11charge", char, L.chargeTime)
		return true
	elseif a.phase == "cancel" then
		if charging[char] then charging[char] = nil fxAll("r11chargeEnd", char) end
		return true
	end
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local ch = charging[char]
	charging[char] = nil
	local charge
	if isBot then
		charge = tonumber(a.charge) or (math.random() < 0.35 and 1 or 0.25 + math.random() * 0.5)
	else
		charge = ch and (now() - ch.t0) / L.chargeTime or 0
	end
	charge = math.clamp(charge, 0, 1)
	local power = L.powerMin + (L.powerMax - L.powerMin) * charge
	local lift = L.liftMin + (L.liftMax - L.liftMin) * charge
	if ch then fxAll("r11chargeEnd", char) end
	return meleeAt(char, root, def, a, knocker, ownerId, player, tool, { fx = charge, reach = L.reach + charge,
		onHit = function(e, hd) hit(e, hd, power, lift, knocker, ownerId, def.id, charge >= 0.95 and "full" or "tap") end })
end

-- 9. UPPERCUT MITT: mostly UP (lift 1.3 on a push of 30): they pop up and land near where they were; at high % they fly
function Hn.r11a_upper(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	return meleeAt(char, root, def, a, knocker, ownerId, player, tool, {
		onHit = function(e, hd) hit(e, hd, L.power, L.lift, knocker, ownerId, def.id, "upper") end })
end

-- 13. PIN: pops the ITEM shields on whoever is in front (Mirror, Metal Box, Bubble Wrap, Pop-Up Fort, Bubble Shield), then a poke.
-- Never touches blessing protection (sleeping Sloth, flopping Tank, phasing Phantom), the round-start shield or the Super Star.
local function popShields(m)
	local popped = {}
	local t = now()
	if (m:GetAttribute("B1MirrorUntil") or 0) > t then
		m:SetAttribute("SOPParryUntil", nil) m:SetAttribute("B1MirrorUntil", nil)
		table.insert(popped, "mirror")
	end
	if (m:GetAttribute("B1MetalUntil") or 0) > Workspace:GetServerTimeNow() or (m:GetAttribute("SOPKnockResistUntil") or 0) > t and m:GetAttribute("B1MetalUntil") then
		m:SetAttribute("SOPKnockResist", nil) m:SetAttribute("SOPKnockResistUntil", nil) m:SetAttribute("B1MetalUntil", nil)
		table.insert(popped, "metal")
	end
	-- helper C's Bubble Wrap (and any later item shield) marks itself R11ItemShield / R11C_BubbleWrapUntil
	local C11 = _G.SOPItems11C -- (lead merge) helper C's Bubble Wrap lives in its own table: pop every bubble left
	if C11 and C11.wraps and C11.wraps[m] and C11.popWrap then
		for _ = 1, 4 do if not C11.wraps[m] then break end C11.popWrap(m, nil, nil) end
		table.insert(popped, "wrap")
	end
	if (m:GetAttribute("R11C_BubbleWrapUntil") or 0) > t or (m:GetAttribute("R11C_BubbleWrapHits") or 0) > 0 then
		m:SetAttribute("R11C_BubbleWrapUntil", nil) m:SetAttribute("R11C_BubbleWrapHits", nil)
		table.insert(popped, "wrap")
	end
	local star = (m:GetAttribute("B1StarUntil") or 0) > t
	for _, ff in ipairs(m:GetChildren()) do
		if ff:IsA("ForceField") and not star and (ff:GetAttribute("N9Fort") or ff:GetAttribute("NwBubble") or ff:GetAttribute("R11ItemShield")) then
			table.insert(popped, ff:GetAttribute("N9Fort") and "fort" or "bubble")
			ff:Destroy()
		end
	end
	return popped
end
A.popShields = popShields
function Hn.r11a_pin(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	return meleeAt(char, root, def, a, knocker, ownerId, player, tool, {
		onHit = function(e, hd)
			local popped = popShields(e.model)
			if #popped > 0 then A.stats.pops += #popped end
			fxAll("r11pop", e.model, e.root.Position, #popped)
			hit(e, hd, L.power, L.lift, knocker, ownerId, def.id, #popped > 0 and "pop" or "poke")
		end })
end

-- 14. TICKLE FEATHER: a landed tickle = 2 s of giggles: no items (ItemHandler's SOPSilenceUntil gate), no jumping, a tiny push
local tickled = setmetatable({}, { __mode = "k" })
function Hn.r11a_tickle(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	return meleeAt(char, root, def, a, knocker, ownerId, player, tool, {
		onHit = function(e, hd)
			if hit(e, hd, L.power, L.lift, knocker, ownerId, def.id, "tickle") then
				local tok = {}
				tickled[e.model] = tok
				e.model:SetAttribute("SOPSilenceUntil", math.max(e.model:GetAttribute("SOPSilenceUntil") or 0, now() + L.time))
				e.model:SetAttribute("R11TickleUntil", now() + L.time)
				CombatUtil.setMod(e.hum, "r11a_tickle", { noJump = true }, L.time + 2)
				fxAll("r11tickle", e.model, L.time)
				task.delay(L.time, function()
					if tickled[e.model] ~= tok then return end
					tickled[e.model] = nil
					if e.hum.Parent then CombatUtil.clearMod(e.hum, "r11a_tickle") end
					if e.model.Parent then e.model:SetAttribute("R11TickleUntil", nil) end
				end)
			end
		end })
end

-- 12. TOSS MITTS: grab the rival in front (reach 7) for 0.6 s - they hang in front of you (their client holds them there; a bot is
-- held here), can't use items - then a toss the way YOU face. The hold spot is kept on your pillar top (never out over the water).
local holds = {} -- [victim model] = { by, byRoot, e, untilT, def, knocker, ownerId, ahead }
A.holds = holds
local function holdSpot(byRoot, ahead, look)
	look = look or unitFlat(byRoot.CFrame.LookVector)
	local p = byRoot.Position + look * ahead
	local pl = N9.pillarUnder(byRoot.Position, 1.5)
	if pl then
		local off = flat(p - pl.center)
		local lim = math.max(pl.r - 1.8, 0.5)
		if off.Magnitude > lim then p = Vector3.new(pl.center.X, p.Y, pl.center.Z) + off.Unit * lim end
	end
	return p
end
A.holdSpot = holdSpot
local function release(m, toss)
	local h = holds[m]
	if not h then return end
	holds[m] = nil
	if m.Parent then m:SetAttribute("SOPGrabbedUntil", nil) m:SetAttribute("R11HeldBy", nil) end
	fxAll("r11release", m, h.by, toss == true)
	if toss and alive(m) and alive(h.by) then
		local dir = h.look or unitFlat(h.byRoot.CFrame.LookVector)
		hit(h.e, dir, h.def.lab.power, h.def.lab.lift, h.knocker, h.ownerId, h.def.id, "toss")
	end
end
A.release = release
function Hn.r11a_toss(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	if char:GetAttribute("R11HeldBy") then return false end
	local L = def.lab
	return meleeAt(char, root, def, a, knocker, ownerId, player, tool, {
		onHit = function(e, hd, lk)
			if CombatUtil.isProtected(e.model) or holds[e.model] or (e.model:GetAttribute("SOPParryUntil") or 0) > now() then
				-- a shield / a Mirror / already held: the grab bounces off (the hit shows the block / the Mirror bounces it back)
				hit(e, hd, 20, 0.3, knocker, ownerId, def.id, "grab")
				return
			end
			A.stats.grabs += 1
			-- the toss goes the way you faced when you grabbed (shown to everyone while they hang there)
			holds[e.model] = { by = char, byRoot = root, e = e, untilT = gnow() + L.hold, def = def, knocker = knocker, ownerId = ownerId, ahead = L.ahead, look = lk }
			e.model:SetAttribute("SOPGrabbedUntil", now() + L.hold + 0.3)
			e.model:SetAttribute("R11HeldBy", char.Name)
			pcall(function() local old = e.root:FindFirstChild("SOPItemKnock") if old then old:Destroy() end end)
			fxAll("r11grab", e.model, char, L.hold, lk)
			if e.player then fxTo(e.player, "r11held", char, L.hold, L.ahead, lk) end
		end })
end
steps.holds = function(dt)
	for m, h in pairs(holds) do
		local hurt = h.byRoot:FindFirstChild("SOPItemKnock") ~= nil -- the holder got knocked: they drop you
		if not alive(m) or not alive(h.by) or hurt then
			release(m, false)
		elseif gnow() >= h.untilT then
			release(m, true)
		elseif not h.e.player then
			local p = holdSpot(h.byRoot, h.ahead, h.look)
			local face = unitFlat(h.byRoot.Position - p, -h.look)
			pcall(function()
				h.e.root.CFrame = CFrame.lookAt(p, p + face)
				h.e.root.AssemblyLinearVelocity = Vector3.zero
			end)
		end
	end
end

-- ===================== THROWN (Cream Pie, Dodgeball, Party Bomb) =====================
-- one simulated arc on the server (gravity G), checked against walls / pillar tops / forts every step (cover), bodies within radius.
-- Every client draws the same arc from (start, vel, G) (r11shot) and the end (r11shotEnd).
local shotN = 0
local shots = {} -- [id] = shot
A.shots = shots
local function throwArc(char, root, def, a, isBot, o)
	local L = def.lab
	local origin, dir, hp = aimOf(char, root, a)
	local range = o.range or L.range
	local aimPt = nil
	if isBot then
		local e = aimTarget(char, origin, dir, range, 0.15)
		if e then aimPt = e.root.Position - Vector3.new(0, o.landing and standH(e.model, e.root) or 0.5, 0) end
	end
	if not aimPt then
		local r = Workspace:Raycast(origin, dir * (range + 40), rayExcl())
		aimPt = r and r.Position or (origin + dir * range)
	end
	local start = hp + unitFlat(dir) * 2
	local v = aimPt - start
	if v.Magnitude > range then v = v.Unit * range end
	if v.Magnitude < 1 then v = dir end
	local G = o.grav or L.grav or 30
	local T = math.max(v.Magnitude / (o.speed or L.speed), 0.05)
	local vel = v / T + Vector3.new(0, 0.5 * G * T, 0)
	shotN += 1
	local s = { id = shotN, kind = o.kind, char = char, start = start, vel = vel, G = G, t = 0, maxT = math.min(range / (o.speed or L.speed) + 0.8, 3),
		last = start, radius = o.radius or L.radius, onHit = o.onHit, onLand = o.onLand, hitsBodies = o.onHit ~= nil, prm = rayExcl() }
	shots[s.id] = s
	fxAll("r11shot", o.kind, s.id, char, start, vel, G, s.maxT)
	return s
end
A.throwArc = throwArc
steps.shots = function(dt)
	for id, s in pairs(shots) do
		s.t += dt
		local t = s.t
		local p = s.start + s.vel * t - Vector3.new(0, 0.5 * s.G * t * t, 0)
		local seg = p - s.last
		local wall = seg.Magnitude > 0.01 and Workspace:Raycast(s.last, seg, s.prm) or nil
		local found = nil
		if s.hitsBodies then
			local best = math.huge
			for _, e in ipairs(CombatUtil.getTargets(s.char)) do
				local c = e.root.Position
				local ab = seg
				local k = ab.Magnitude > 0.01 and math.clamp((c - s.last):Dot(ab) / ab:Dot(ab), 0, 1) or 1
				local q = s.last + ab * k
				-- the body must be reached before the wall is
				if (q - c).Magnitude <= s.radius and (not wall or (q - s.last).Magnitude <= (wall.Position - s.last).Magnitude + 0.5) and k < best then found, best = e, k end
			end
		end
		local prevP = s.last
		s.last = p
		if found then
			shots[id] = nil
			fxAll("r11shotEnd", id, found.root.Position, found.model)
			local okH, err = pcall(s.onHit, found, unitFlat(p - prevP, unitFlat(s.vel)), s)
			if not okH then warn("[R11A] shot hit: " .. tostring(err)) end
		elseif wall or t >= s.maxT or p.Y < waterY() - 4 then
			shots[id] = nil
			local at = wall and wall.Position or p
			fxAll("r11shotEnd", id, at, nil, wall and wall.Normal or nil)
			if s.onLand then
				local okL, err = pcall(s.onLand, at, wall, s)
				if not okL then warn("[R11A] shot land: " .. tostring(err)) end
			else
				A.stats.misses += 1
			end
		end
	end
end

-- 5. CREAM PIE: lobbed; SPLAT = a small push + cream on the corners of THEIR screen (their client; the centre stays clear) for 2 s
function Hn.r11a_pie(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.35)
	throwArc(char, root, def, a, isBot, { kind = "pie", onHit = function(e, d)
		if hit(e, d, L.power, L.lift, knocker, ownerId, def.id, "pie") then
			fxAll("r11pieHit", e.model, L.splat)
			if e.player then fxTo(e.player, "r11splat", L.splat) end
		end
	end })
	return true
end

-- 6. DODGEBALL: fast and nearly straight; a bonk, then it bounces on to the nearest OTHER rival within 25 studs (in sight) for 30
function Hn.r11a_dodge(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.35)
	throwArc(char, root, def, a, isBot, { kind = "dodge", onHit = function(e, d)
		hit(e, d, L.power, L.lift, knocker, ownerId, def.id, "dodge")
		local from = e.root.Position
		local nxt, bd = nil, L.bounce
		local prm = rayExcl()
		for _, x in ipairs(CombatUtil.getTargets(char)) do
			if x.model ~= e.model then
				local dd = (x.root.Position - from).Magnitude
				if dd <= bd and not blocked(from, x.root.Position, prm) then nxt, bd = x, dd end
			end
		end
		if nxt then
			local fly = math.clamp(bd / 70, 0.12, 0.4)
			fxAll("r11dodgeBounce", from, nxt.model, fly)
			task.delay(fly, function()
				if alive(nxt.model) then hit(nxt, unitFlat(nxt.root.Position - from, d), L.power2, L.lift, knocker, ownerId, def.id, "bounce") end
			end)
		end
	end })
	return true
end

-- 7. PARTY BOMB: a lobbed gift ball. It lands (on a pillar top: it rides that pillar), blinks + ticks 1.5 s with a ring on the ground,
-- then pops everyone in the ring outward (50 at the centre, 70% at the edge). Into the water = a fizzle.
local bombs = {} -- [model] = { att, at, t0, def, knocker, ownerId, owner }
A.bombs = bombs
local function buildBomb(at)
	local pv = CFrame.new(at + Vector3.new(0, 1.1, 0))
	return model("R11APartyBomb", pv, {
		{ name = "Ball", shape = BALL, size = Vector3.new(2.2, 2.2, 2.2), color = PEARL },
		{ name = "Ribbon1", size = Vector3.new(2.28, 2.28, 0.42), color = PURPLE, mesh = SPH },
		{ name = "Ribbon2", size = Vector3.new(0.42, 2.28, 2.28), color = PURPLE, mesh = SPH },
		{ name = "Bow1", size = Vector3.new(0.9, 0.5, 0.5), color = GOLD, mesh = SPH, cf = CFrame.new(-0.35, 1.2, 0) * CFrame.Angles(0, 0, math.rad(25)) },
		{ name = "Bow2", size = Vector3.new(0.9, 0.5, 0.5), color = GOLD, mesh = SPH, cf = CFrame.new(0.35, 1.2, 0) * CFrame.Angles(0, 0, math.rad(-25)) },
		{ name = "Fuse", shape = CYL, size = Vector3.new(0.5, 0.16, 0.16), color = NAVY, cf = CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)) },
		{ name = "Spark", shape = BALL, size = Vector3.new(0.4, 0.4, 0.4), color = GOLD, mat = NEON, cf = CFrame.new(0, 1.8, 0) },
	})
end
local function boom(m, b)
	bombs[m] = nil
	local at = follow(b.att, b.at)
	local L = b.def.lab
	local n = 0
	for _, e in ipairs(CombatUtil.getTargets(b.owner)) do
		local v = e.root.Position - at
		local d = flat(v).Magnitude
		if d <= L.radius and v.Y > -4 and v.Y < 9 then
			local k = 1 - (1 - L.edge) * math.clamp(d / L.radius, 0, 1)
			if hit(e, unitFlat(v, unitFlat(e.root.CFrame.LookVector)), L.power * k, L.lift, b.knocker, b.ownerId, b.def.id, "bomb") then n += 1 end
		end
	end
	if n == 0 then A.stats.misses += 1 end
	fxAll("r11bombBoom", at, L.radius)
	if m.Parent then m:Destroy() end
end
function Hn.r11a_bomb(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.35)
	throwArc(char, root, def, a, isBot, { kind = "bomb", landing = true, onLand = function(at, wall)
		local ground = nil
		if wall and wall.Normal.Y > 0.55 and at.Y > waterY() + 0.5 then ground = at
		else
			-- hit a wall side / ran out: drop straight down onto whatever is below (a pillar top), else fizzle in the sea
			local g = Workspace:Raycast(at + Vector3.new(0, 1, 0), Vector3.new(0, -60, 0), rayExcl())
			if g and g.Normal.Y > 0.55 and g.Position.Y > waterY() + 0.5 then ground = g.Position end
		end
		if not ground then fxAll("r11bombFizzle", at) A.stats.misses += 1 return end
		local m = buildBomb(ground)
		bombs[m] = { att = attachAt(ground + Vector3.new(0, 0.05, 0)), at = ground + Vector3.new(0, 0.05, 0), t0 = gnow(), def = def, knocker = knocker, ownerId = ownerId, owner = char }
		fxAll("r11bombSet", m, ground, L.radius, L.fuse)
	end })
	return true
end
steps.bombs = function(dt)
	for m, b in pairs(bombs) do
		if not m.Parent then bombs[m] = nil
		else
			local at = follow(b.att, b.at)
			if (at - b.at).Magnitude > 0.01 then
				pcall(function() m:PivotTo(CFrame.new(at + Vector3.new(0, 1.1, 0))) end)
				b.at = at
			end
			if gnow() - b.t0 >= b.def.lab.fuse then boom(m, b) end
		end
	end
end

-- ===================== 3. HOMING BEE: slow (18 st/s), turns gently, climbs slowly: outrun it, jump it, or put a wall between =====
local bees = {} -- [model] = bee
A.bees = bees
local function buildBee(at, look)
	local pv = CFrame.lookAt(at, at + look)
	return model("R11AHomingBee", pv, {
		{ name = "Body", size = Vector3.new(1.3, 1.2, 1.7), color = GOLD, mesh = SPH },
		{ name = "Stripe1", size = Vector3.new(1.36, 1.26, 0.28), color = NAVY, mesh = SPH, cf = CFrame.new(0, 0, 0.25) },
		{ name = "Stripe2", size = Vector3.new(1.2, 1.1, 0.24), color = NAVY, mesh = SPH, cf = CFrame.new(0, 0, 0.6) },
		{ name = "Head", shape = BALL, size = Vector3.new(0.85, 0.85, 0.85), color = NAVY, cf = CFrame.new(0, 0.1, -0.85) },
		{ name = "WingL", size = Vector3.new(1.1, 0.12, 0.7), color = WHITE, mat = GLASS, tr = 0.25, mesh = SPH, cf = CFrame.new(-0.6, 0.65, 0) * CFrame.Angles(0, 0, math.rad(25)) },
		{ name = "WingR", size = Vector3.new(1.1, 0.12, 0.7), color = WHITE, mat = GLASS, tr = 0.25, mesh = SPH, cf = CFrame.new(0.6, 0.65, 0) * CFrame.Angles(0, 0, math.rad(-25)) },
		{ name = "Antenna1", shape = BALL, size = Vector3.new(0.22, 0.22, 0.22), color = GOLD, cf = CFrame.new(0.22, 0.65, -1.05) },
		{ name = "Antenna2", shape = BALL, size = Vector3.new(0.22, 0.22, 0.22), color = GOLD, cf = CFrame.new(-0.22, 0.65, -1.05) },
	})
end
local function beeTarget(owner, pos, look, range, notM)
	local best, bs = nil, math.huge
	for _, e in ipairs(CombatUtil.getTargets(owner)) do
		if e.model ~= notM then
			local v = e.root.Position - pos
			local d = v.Magnitude
			if d <= range then
				local dot = d > 0.5 and unitFlat(v):Dot(look) or 1
				local s = d * (1.5 - 0.5 * dot)
				if s < bs then best, bs = e, s end
			end
		end
	end
	return best
end
function Hn.r11a_bee(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir, hp = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local tgt = beeTarget(char, root.Position, look, L.range)
	if not tgt then softCd(char, def, player, 0.4) return refuse(player, "No one close to chase!") end
	spend(char, def, player, tool, 0.35)
	local start = hp + look * 2
	local m = buildBee(start, look)
	bees[m] = { pos = start, dir = (look + Vector3.new(0, 0.15, 0)).Unit, t0 = gnow(), target = tgt, def = def, owner = char, knocker = knocker, ownerId = ownerId, prm = rayExcl() }
	fxAll("r11bee", m, tgt.model, L.life)
	return true
end
local function beeEnd(m, why, at)
	bees[m] = nil
	fxAll("r11beeEnd", m, at, why)
	if m.Parent then m:Destroy() end
end
steps.bees = function(dt)
	for m, b in pairs(bees) do
		local L = b.def.lab
		if not m.Parent then bees[m] = nil
		elseif gnow() - b.t0 > L.life then beeEnd(m, "tired", b.pos) A.stats.misses += 1
		else
			if not alive(b.target.model) then
				b.target = beeTarget(b.owner, b.pos, b.dir, L.range)
				if not b.target then beeEnd(m, "lost", b.pos) A.stats.misses += 1 continue end
			end
			local want = (b.target.root.Position + Vector3.new(0, 0.4, 0)) - b.pos
			local wd = want.Magnitude > 0.05 and want.Unit or b.dir
			-- turns gently far away (dodgeable), tighter up close so it never just circles a rival standing still
			local nd = (b.dir + (wd - b.dir) * math.clamp(L.turn * dt * math.max(1, 9 / math.max(want.Magnitude, 1)), 0, 1))
			nd = nd.Magnitude > 0.01 and nd.Unit or wd
			local vel = nd * L.speed
			vel = Vector3.new(vel.X, math.clamp(vel.Y, -L.climb, L.climb), vel.Z)
			local np = b.pos + vel * dt
			local wall = Workspace:Raycast(b.pos, np - b.pos, b.prm)
			if wall then beeEnd(m, "wall", wall.Position) A.stats.misses += 1 continue end
			local seg = np - b.pos
			for _, e in ipairs(CombatUtil.getTargets(b.owner)) do
				local c = e.root.Position
				local k = seg.Magnitude > 0.01 and math.clamp((c - b.pos):Dot(seg) / seg:Dot(seg), 0, 1) or 1
				if (b.pos + seg * k - c).Magnitude <= L.radius then
					beeEnd(m, "bonk", np)
					hit(e, unitFlat(nd, unitFlat(e.root.Position - np)), L.power, L.lift, b.knocker, b.ownerId, b.def.id, "bee")
					break
				end
			end
			if bees[m] then
				b.pos, b.dir = np, nd
				pcall(function() m:PivotTo(CFrame.lookAt(np, np + unitFlat(nd, Vector3.new(0, 0, -1)))) end)
			end
		end
	end
end

-- ===================== 8. TOY CAR: drives along the floor, bumps the first rival whose feet it reaches (jump it!), drives off edges ====
local cars = {} -- [model] = car
A.cars = cars
local function buildCar(at, look)
	local pv = CFrame.lookAt(at, at + look)
	return model("R11AToyCar", pv * CFrame.new(0, 0.75, 0), {
		{ name = "Body", size = Vector3.new(1.7, 0.75, 2.6), color = BLUE },
		{ name = "Cab", size = Vector3.new(1.4, 0.6, 1.2), color = WHITE, cf = CFrame.new(0, 0.6, 0.25) },
		{ name = "Window", size = Vector3.new(1.42, 0.38, 0.7), color = SKY, mat = GLASS, tr = 0.2, cf = CFrame.new(0, 0.65, -0.1) },
		{ name = "Stripe", size = Vector3.new(0.36, 0.77, 2.62), color = WHITE },
		{ name = "Bumper", size = Vector3.new(1.75, 0.3, 0.3), color = GOLD, cf = CFrame.new(0, -0.15, -1.35) },
		{ name = "Key", shape = CYL, size = Vector3.new(0.55, 0.14, 0.14), color = GOLD, mat = METAL, cf = CFrame.new(0, 0.55, 1.45) * CFrame.Angles(0, math.rad(90), 0) },
		{ name = "KeyLoop", size = Vector3.new(0.12, 0.55, 0.55), color = GOLD, mat = METAL, mesh = SPH, cf = CFrame.new(0, 0.95, 1.75) },
		{ name = "W1", shape = CYL, size = Vector3.new(0.3, 0.75, 0.75), color = NAVY, cf = CFrame.new(-0.88, -0.3, -0.8) },
		{ name = "W2", shape = CYL, size = Vector3.new(0.3, 0.75, 0.75), color = NAVY, cf = CFrame.new(0.88, -0.3, -0.8) },
		{ name = "W3", shape = CYL, size = Vector3.new(0.3, 0.75, 0.75), color = NAVY, cf = CFrame.new(-0.88, -0.3, 0.8) },
		{ name = "W4", shape = CYL, size = Vector3.new(0.3, 0.75, 0.75), color = NAVY, cf = CFrame.new(0.88, -0.3, 0.8) },
		{ name = "Light1", shape = BALL, size = Vector3.new(0.28, 0.28, 0.28), color = GOLD, mat = NEON, cf = CFrame.new(-0.55, 0.05, -1.32) },
		{ name = "Light2", shape = BALL, size = Vector3.new(0.28, 0.28, 0.28), color = GOLD, mat = NEON, cf = CFrame.new(0.55, 0.05, -1.32) },
	})
end
function Hn.r11a_car(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local prm = rayExcl()
	local spot = nil
	for _, k in ipairs({ 2.5, 1, 0 }) do
		local g = Workspace:Raycast(root.Position + look * k + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), prm)
		if g and g.Position.Y > waterY() + 1 and g.Normal.Y > 0.6 then spot = g.Position break end
	end
	if not spot then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar to set it down!") end
	spend(char, def, player, tool, 0.35)
	local m = buildCar(spot, look)
	cars[m] = { pos = spot, dir = look, vy = 0, gone = 0, startY = spot.Y, def = def, owner = char, knocker = knocker, ownerId = ownerId, prm = prm }
	fxAll("r11car", m, spot, look)
	return true
end
local function carEnd(m, why, at)
	cars[m] = nil
	fxAll("r11carEnd", m, at, why)
	if m.Parent then m:Destroy() end
end
steps.cars = function(dt)
	for m, c in pairs(cars) do
		local L = c.def.lab
		if not m.Parent then cars[m] = nil continue end
		local stepV = c.dir * L.speed * dt
		local wall = Workspace:Raycast(c.pos + Vector3.new(0, 0.7, 0), stepV + c.dir * 1.3, c.prm)
		if wall and wall.Normal.Y < 0.5 then carEnd(m, "wall", wall.Position) A.stats.misses += 1 continue end
		local np = c.pos + stepV
		local g = Workspace:Raycast(np + Vector3.new(0, 1.6, 0), Vector3.new(0, -3.4, 0), c.prm)
		if g and g.Normal.Y > 0.5 and c.vy >= -1 then
			np = Vector3.new(np.X, g.Position.Y, np.Z) c.vy = 0
		else
			c.vy -= Workspace.Gravity * dt
			np += Vector3.new(0, c.vy * dt, 0)
		end
		c.pos = np
		c.gone += L.speed * dt
		pcall(function() m:PivotTo(CFrame.lookAt(np, np + c.dir) * CFrame.new(0, 0.75, 0)) end)
		if np.Y < c.startY - 25 or np.Y < waterY() - 2 then carEnd(m, "sea", np) A.stats.misses += 1 continue end
		if c.gone >= L.dist then carEnd(m, "done", np) A.stats.misses += 1 continue end
		for _, e in ipairs(CombatUtil.getTargets(c.owner)) do
			local v = e.root.Position - np
			local feet = v.Y - standH(e.model, e.root)
			if flat(v).Magnitude <= 2.4 and feet > -1.2 and feet < L.height then
				carEnd(m, "bump", np)
				local side = unitFlat(v, c.dir)
				hit(e, unitFlat(c.dir * 1.6 + side * 0.4, c.dir), L.power, L.lift, c.knocker, c.ownerId, c.def.id, "car")
				break
			end
		end
	end
end

-- ===================== 10. PARTY HORN: unrolls 16 studs straight ahead, boops the first rival on the line (walls stop it) ============
function Hn.r11a_horn(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	spend(char, def, player, tool, 0.3)
	local o = root.Position + Vector3.new(0, 0.6, 0)
	local wall = Workspace:Raycast(o, look * L.length, rayExcl())
	local len = wall and (wall.Position - o).Magnitude or L.length
	local best, bd = nil, len + 0.01
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local v = e.root.Position - root.Position
		local along = flat(v):Dot(look)
		local perp = (flat(v) - look * along).Magnitude
		if along > 0.5 and along <= bd and perp <= L.half + 0.6 and math.abs(v.Y) < 6 then best, bd = e, along end
	end
	fxAll("r11horn", char, look, best and bd or len, best ~= nil)
	if not best then A.stats.misses += 1 return true end
	task.delay(L.unroll * math.clamp(bd / L.length, 0.3, 1), function()
		if alive(best.model) and alive(char) then hit(best, look, L.power, L.lift, knocker, ownerId, def.id, "horn") end
	end)
	return true
end

-- ===================== 11. PEPPER SHAKER: a puff ahead; anyone in it sneezes 3 times, each ACHOO pushes them away from you ========
local sneezing = setmetatable({}, { __mode = "k" })
function Hn.r11a_pepper(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	spend(char, def, player, tool, 0.35)
	local at = root.Position + look * L.ahead
	fxAll("r11pepper", char, at, L.radius)
	local caught = {}
	local function catch()
		local prm = rayExcl()
		for _, e in ipairs(CombatUtil.getTargets(char)) do
			local v = e.root.Position - at
			if not caught[e.model] and flat(v).Magnitude <= L.radius and math.abs(v.Y) < 7 and not blocked(root.Position, e.root.Position, prm) then
				caught[e.model] = true
				local tok = {}
				sneezing[e.model] = tok
				fxAll("r11sniff", e.model, L.first + L.gap * (L.sneezes - 1))
				for k = 1, L.sneezes do
					task.delay(L.first + L.gap * (k - 1), function()
						if sneezing[e.model] ~= tok or not alive(e.model) then return end
						local from = root.Parent and root.Position or at
						fxAll("r11sneeze", e.model, k)
						hit(e, unitFlat(e.root.Position - from, look), L.power, L.lift, knocker, ownerId, def.id, "sneeze")
						if k == L.sneezes then sneezing[e.model] = nil end
					end)
				end
			end
		end
	end
	catch()
	task.delay(0.35, catch) -- walking into the fresh puff counts too
	task.delay(0.4, function() if next(caught) == nil then A.stats.misses += 1 end end)
	return true
end
A.sneezing = sneezing

-- ===================== 2. LEAF BLOWER: 2.5 s of wind in a lane straight ahead of the body; you walk slowly while it runs ============
-- each rival in the lane (in sight: walls / pillars / forts block the wind) is pushed every 0.8 s, at most 3 gusts each
local blowers = {} -- [char] = { untilT, def, knocker, ownerId, last = {}, n = {}, hum }
A.blowers = blowers
local function blowEnd(ch)
	local b = blowers[ch]
	if not b then return end
	blowers[ch] = nil
	if b.hum and b.hum.Parent then CombatUtil.clearMod(b.hum, "r11a_blow") end
	fxAll("r11blowEnd", ch)
end
function Hn.r11a_blow(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	if blowers[char] then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.4)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then CombatUtil.setMod(hum, "r11a_blow", { mult = L.slow }, L.time + 3) end
	-- the lane is the way you aimed when you switched it on (the preview showed it): step sideways out of it
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	blowers[char] = { untilT = gnow() + L.time, def = def, knocker = knocker, ownerId = ownerId, last = {}, n = {}, hum = hum, root = root, look = look }
	fxAll("r11blow", char, L.time, L.length, look)
	return true
end
steps.blowers = function(dt)
	for ch, b in pairs(blowers) do
		if not alive(ch) or gnow() > b.untilT then blowEnd(ch)
		else
			local L = b.def.lab
			local root = b.root
			local look = b.look
			local o = root.Position
			local prm = nil
			for _, e in ipairs(CombatUtil.getTargets(ch)) do
				local v = e.root.Position - o
				local fv = flat(v)
				local along = fv:Dot(look)
				local perp = (fv - look * along).Magnitude
				if along > 0.5 and along <= L.length and perp <= L.half + along * 0.05 and math.abs(v.Y) < 8
					and (b.n[e.model] or 0) < 3 and (b.last[e.model] or -99) <= gnow() - L.every then
					prm = prm or rayExcl()
					if not blocked(o, e.root.Position, prm) then
						b.last[e.model] = gnow()
						b.n[e.model] = (b.n[e.model] or 0) + 1
						hit(e, unitFlat(look * 1.5 + unitFlat(fv, look) * 0.4, look), L.power, L.lift, b.knocker, b.ownerId, b.def.id, "blow")
					end
				end
			end
		end
	end
end

-- ===================== 4. MAGNET: a 0.5 s warning ring, then rivals ON YOUR PILLAR within 16 studs are pulled toward you for 1 s ====
-- (no %, never past you: it stops 4 studs away, never pulls anyone off a top: the pull only runs while they stay on the same top).
-- A player is pulled by their own client (r11pull), a bot here. Walking away beats it (13 vs 16 studs/s).
local pulls = {} -- [victim model] = { by, byRoot, pl, untilT, pull, stop }
A.pulls = pulls
function Hn.r11a_magnet(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local pl = N9.pillarUnder(root.Position, 1.5)
	if not pl then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar first!") end
	spend(char, def, player, tool, 0.35)
	fxAll("r11magWarn", char, L.radius, L.warn)
	task.delay(L.warn, function()
		if not alive(char) then return end
		local pl2 = N9.pillarUnder(root.Position, 1.5) or pl
		local models = {}
		for _, e in ipairs(CombatUtil.getTargets(char)) do
			local v = e.root.Position - root.Position
			local on = N9.pillarUnder(e.root.Position, 1)
			if flat(v).Magnitude <= L.radius and math.abs(v.Y) < 7 and on and on.model == pl2.model and not CombatUtil.isProtected(e.model) then
				table.insert(models, e.model)
				pulls[e.model] = { by = char, byRoot = root, pl = pl2, untilT = gnow() + L.time, pull = L.pull, stop = L.stop, e = e }
				if e.player then fxTo(e.player, "r11pull", char, L.time, L.pull, L.stop, pl2.model) end
			end
		end
		if #models == 0 then A.stats.misses += 1 end
		fxAll("r11magPull", char, models, L.time)
	end)
	return true
end
steps.pulls = function(dt)
	for m, p in pairs(pulls) do
		if gnow() > p.untilT or not alive(m) or not alive(p.by) or p.e.root:FindFirstChild("SOPItemKnock") then pulls[m] = nil
		elseif not p.e.player then
			local r = p.e.root
			local to = flat(p.byRoot.Position - r.Position)
			if to.Magnitude > p.stop then
				local np = r.Position + to.Unit * math.min(p.pull * dt, to.Magnitude - p.stop)
				if flat(np - p.pl.center).Magnitude <= p.pl.r - 1.2 then
					pcall(function() r.CFrame = r.CFrame + (np - r.Position) end)
				end
			end
		end
	end
end

-- ===================== 15. BOUNCE CAP: 8 s; land on a rival's head = you bounce up high, they get bonked away ========================
local caps = {} -- [char] = { untilT, def, knocker, ownerId, last = {}, player }
A.caps = caps
function Hn.r11a_cap(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.35)
	caps[char] = { untilT = gnow() + L.time, def = def, knocker = knocker, ownerId = ownerId, last = setmetatable({}, { __mode = "k" }), player = player, root = root }
	char:SetAttribute("R11CapUntil", Workspace:GetServerTimeNow() + L.time)
	fxAll("r11cap", char, L.time)
	return true
end
local function capEnd(ch)
	caps[ch] = nil
	if ch.Parent then ch:SetAttribute("R11CapUntil", nil) end
	fxAll("r11capEnd", ch)
end
steps.caps = function(dt)
	for ch, c in pairs(caps) do
		if not alive(ch) or gnow() > c.untilT then capEnd(ch)
		else
			local L = c.def.lab
			local r = c.root
			local vy = r.AssemblyLinearVelocity.Y
			for _, e in ipairs(CombatUtil.getTargets(ch)) do
				local v = r.Position - e.root.Position
				if v.Y >= 2.2 and v.Y <= 6.5 and flat(v).Magnitude <= 2.8 and vy <= 6 and (c.last[e.model] or -99) <= gnow() - L.again then
					c.last[e.model] = gnow()
					A.stats.stomps += 1
					fxAll("r11stomp", e.model, e.root.Position + Vector3.new(0, 2.5, 0), ch)
					hit(e, unitFlat(-v, unitFlat(r.CFrame.LookVector)), L.power, L.lift, c.knocker, c.ownerId, c.def.id, "stomp")
					if c.player then fxTo(c.player, "r11bounce", L.bounce)
					else pcall(function() local w = r.AssemblyLinearVelocity r.AssemblyLinearVelocity = Vector3.new(w.X, L.bounce, w.Z) end) end
					break
				end
			end
		end
	end
end

-- ===================== 16. MEGA BEACH BALL: puffs up 0.6 s (a ghost ball + its lane show), then rolls straight 3 s at 24 st/s ========
-- 14 studs wide and slow: easy to see, step aside. Bumps each rival it rolls over once. Never you.
local balls = {} -- [model] = ball
A.balls = balls
local function buildBall(at, size)
	local pv = CFrame.new(at)
	local s = size
	local parts = { { name = "Ball", shape = BALL, size = Vector3.new(s, s, s), color = WHITE } }
	-- three wide colour bands crossing at the poles = six colour lunes with white between (a real beach ball)
	local cols = { PINK, BLUE, GOLD }
	for k = 1, 3 do
		table.insert(parts, { name = "Gore" .. k, size = Vector3.new(s * 1.05, s * 1.05, s * 0.75), color = cols[k], mesh = SPH, cf = CFrame.Angles(0, math.rad(k * 60), 0) })
	end
	table.insert(parts, { name = "CapTop", shape = BALL, size = Vector3.new(s * 0.3, s * 0.3, s * 0.3), color = WHITE, cf = CFrame.new(0, s * 0.42, 0) })
	table.insert(parts, { name = "CapBot", shape = BALL, size = Vector3.new(s * 0.3, s * 0.3, s * 0.3), color = WHITE, cf = CFrame.new(0, -s * 0.42, 0) })
	return model("R11AMegaBeachBall", pv, parts)
end
function Hn.r11a_ball(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	spend(char, def, player, tool, 0.4)
	local feet = root.Position - Vector3.new(0, standH(char, root), 0)
	local start = feet + look * (L.size / 2 + 2) + Vector3.new(0, L.size / 2, 0)
	fxAll("r11ballWarn", char, start, look, L.size, L.inflate, L.speed * L.time)
	task.delay(L.inflate, function()
		if not alive(char) then return end
		local m = buildBall(start, L.size)
		balls[m] = { pos = start, dir = look, t0 = gnow(), def = def, owner = char, knocker = knocker, ownerId = ownerId, seen = {}, spin = 0, prm = rayExcl() }
		fxAll("r11ball", m, L.time)
	end)
	return true
end
local function ballEnd(m, why, at)
	balls[m] = nil
	fxAll("r11ballEnd", m, at, why)
	if m.Parent then m:Destroy() end
end
steps.balls = function(dt)
	for m, b in pairs(balls) do
		local L = b.def.lab
		if not m.Parent then balls[m] = nil continue end
		if gnow() - b.t0 > L.time then ballEnd(m, "done", b.pos) continue end
		local stepV = b.dir * L.speed * dt
		local R = L.size / 2
		local wall = Workspace:Raycast(b.pos, b.dir * (R + stepV.Magnitude), b.prm)
		if wall and wall.Normal.Y < 0.5 then ballEnd(m, "wall", wall.Position) continue end
		b.pos += stepV
		b.spin += L.speed * dt / R
		local axis = Vector3.new(-b.dir.Z, 0, b.dir.X)
		pcall(function() m:PivotTo(CFrame.new(b.pos) * CFrame.fromAxisAngle(axis, -b.spin)) end)
		for _, e in ipairs(CombatUtil.getTargets(b.owner)) do
			if not b.seen[e.model] and (e.root.Position - b.pos).Magnitude <= R + 1.4 then
				b.seen[e.model] = true
				local side = unitFlat(flat(e.root.Position - b.pos), b.dir)
				hit(e, unitFlat(b.dir * 1.2 + side * 0.8, b.dir), L.power, L.lift, b.knocker, b.ownerId, b.def.id, "ball")
			end
		end
	end
end

-- ===================== wiring =====================
for k, fn in pairs(Hn) do
	Lab.HANDLERS[k] = function(...)
		local ok, res = pcall(fn, ...)
		if not ok then warn("[R11A] " .. k .. ": " .. tostring(res)) return false end
		return res
	end
end
A.HANDLERS = Hn
local ORDER = { "holds", "shots", "bombs", "bees", "cars", "blowers", "pulls", "caps", "balls" }
RunService.Heartbeat:Connect(function(dt)
	if stopped() then return end -- Chronos: nothing of ours moves, ticks or counts down while time is stopped
	dt = math.min(dt, 0.1)
	gt += dt
	for _, n in ipairs(ORDER) do
		local ok, err = pcall(steps[n], dt)
		if not ok then warn("[R11A] " .. n .. ": " .. tostring(err)) end
	end
end)
-- a new round: clear everything left over (placed / flying things, holds, pulls, caps, blowers, sneezes, tickles)
local function clearAll()
	local f = Workspace:FindFirstChild("R11AItems")
	if f then f:ClearAllChildren() end
	for m in pairs(holds) do pcall(function() m:SetAttribute("SOPGrabbedUntil", nil) m:SetAttribute("R11HeldBy", nil) end) end
	for ch, b in pairs(blowers) do if b.hum and b.hum.Parent then pcall(CombatUtil.clearMod, b.hum, "r11a_blow") end end
	for ch in pairs(caps) do pcall(function() ch:SetAttribute("R11CapUntil", nil) end) end
	for m in pairs(tickled) do pcall(function() m:SetAttribute("R11TickleUntil", nil) end) end
	for _, t in ipairs({ shots, bombs, bees, cars, blowers, pulls, caps, balls, holds, charging, sneezing, tickled }) do table.clear(t) end
	fxAll("r11clear")
end
A.clearAll = clearAll
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then clearAll() end
	end)
end
log("ready")
return nil
