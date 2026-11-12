-- PillarItems11BServer (assistant, Nov 11 2026, SOP Test). ITEM REHAUL NOV 11, GROUP B: MOVEMENT + RECOVERY (defs: ReplicatedStorage.ItemSystem.
-- ExtraDefs_Nov11B; client: StarterPlayer.StarterPlayerScripts.PillarItems11BClient). the owner, Nov 11 12:03 AM: items that are actually fun,
-- useful and fit knocking people off pillars, each clear to a kid in ~5 s, readable counterplay, proper mobile/controller input.
-- Batch-1 is weak on movement / escape / saving yourself; these fill that gap:
--   Rocket Sneakers  a short dash (20 studs), one dash in the air per jump (recovery)        Mario Kart mushroom / Smash side-B
--   Flappy Wings     10 s: press JUMP in the air to flap, 3 flaps                            Kirby / Pit multi-jump
--   Bungee Belt      15 s armed: fall off and a cord yanks you back onto your pillar, once    Smash tether recovery
--   Umbrella         5 s: you float down slowly and can steer; a hit closes it                Peach's parasol
--   Pop Platform     a cloud pops under your feet for 3 s (above the water only)              Smash / Mario Maker cloud
--   Belly Slide      a belly dive along the floor that bumps the first rival (push 38)        Fall Guys dive
--   Twirl Top        spin up like a top for 1.2 s, bumping anyone close (push 30)            Mario down-B / Luigi Cyclone
--   Tether Rope      6 s: a rope ties you to your spot; knocks can't take you past 12 studs   Fall Guys / grapple tether
--   Giant Mode       6 s: grow 1.6x, knocks on you half, walking bumps people (push 34)       Mario Kart Mega Mushroom
--   Ghost Cape       1.5 s: hits pass through you, you can't use items either                  Smash air dodge
-- MOVEMENT RULE: a player's own body is moved by THEIR client (the server validates the use and tells that client what to do, like N9.fly);
-- bots are moved here. Self-movement is never a hit (no % on yourself). Every knock on someone else goes through _G.SOPItemsNov9.hit ->
-- ItemHandler.pushItem -> the damage % helper. Nothing here pushes harder than 38 (the Boxing Glove is 58). Nothing saves you once you are
-- in the water (no water saves, no extra life): the belt, wings, cloud, umbrella and twirl only work above the water line.
-- Timers advance only while time runs (Chronos's freeze pauses them: SOPWorldClock.stopped()). Effects ride ReplicatedStorage.R11BFX.
-- Placed clouds live in Workspace.R11BItems, cleared on Intermission / RoundStart. Locked scripts untouched; no existing script edited.
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and N9 and N9.hit and N9.pillars and N9.fly then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit and N9.fly) then warn("[R11B] LabItemsServer / Nov9 items not running; group B inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local WC = nil
pcall(function() WC = require(SSS:WaitForChild("SOPWorldClock", 5)) end)
local Defs = nil
pcall(function() Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs", 5)) end)

local fxEv = RS:FindFirstChild("R11BFX")
if not fxEv then fxEv = Instance.new("RemoteEvent") fxEv.Name = "R11BFX" fxEv.Parent = RS end
local R = { version = 1, stats = { uses = {}, hits = {}, misses = 0, refused = 0, saves = 0, flaps = 0, ended = {} } }
_G.SOPItems11B = R
local function now() return os.clock() end
local function frozen() local ok, s = pcall(function() return WC and WC.stopped and WC.stopped() end) return ok and s == true end
local function fxAll(...) fxEv:FireAllClients(...) end
local function fxTo(p, ...) if p then fxEv:FireClient(p, ...) end end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" end
local function log(s) print("[R11B] " .. s) end
local function who(char, player) return player and player.Name or (char and char.Name) or "?" end
local function folder()
	local f = Workspace:FindFirstChild("R11BItems")
	if not f then f = Instance.new("Folder") f.Name = "R11BItems" f.Parent = Workspace end
	return f
end
local function refuse(player, text)
	R.stats.refused += 1
	fxTo(player, "r11refuse", text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, delay or 0.4)
	R.stats.uses[def.id] = (R.stats.uses[def.id] or 0) + 1
end
local function softCd(char, def, player, t) Lab.setCd(char, def.id, t or 0.4, player) end
local function hit(e, dir, power, lift, knocker, ownerId, id, kind)
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, kind)
	if ok then R.stats.hits[id] = (R.stats.hits[id] or 0) + 1 end
	return ok
end
R.hit = hit
local function standH(char, root)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ok, h = pcall(function()
		if hum.RigType == Enum.HumanoidRigType.R6 then return 3 end
		return hum.HipHeight + root.Size.Y / 2
	end)
	return (ok and type(h) == "number" and h > 0.8 and h < 20) and h or 3
end
local function waterY()
	local PX = _G.SOPPillarExtras
	if PX and PX.waterY then local ok, y = pcall(PX.waterY) if ok and type(y) == "number" then return y end end
	return 0
end
local function grounded(hum) local ok, m = pcall(function() return hum.FloorMaterial end) return ok and m ~= nil and m ~= Enum.Material.Air end
local function knocked(root) return root:FindFirstChild("SOPItemKnock") ~= nil end
local function aimFlat(root, a)
	if finite(a.move) and flat(a.move).Magnitude > 0.3 then return unitFlat(a.move) end
	if finite(a.dir) and flat(a.dir).Magnitude > 0.1 then return unitFlat(a.dir) end
	return unitFlat(root.CFrame.LookVector)
end
-- the pillar a model is standing on / over (fresh every call: pillars slide and sink)
local function pillarByModel(m)
	for _, p in ipairs(N9.pillars()) do if p.model == m then return p end end
	return nil
end
local function nearestPillar(pos, minTop)
	local best, bd = nil, math.huge
	for _, p in ipairs(N9.pillars()) do
		if p.center.Y > (minTop or -math.huge) then
			local d = flat(pos - p.center).Magnitude - p.r
			if d < bd then best, bd = p, d end
		end
	end
	return best, bd
end
local function capOf(pl) return pl and pl.model and (pl.model:FindFirstChild("capital_geom") or pl.model:FindFirstChild("capital_geom", true)) end

-- ===================== the effect list (one stepper, freeze-aware) =====================
-- every running effect is { kind, id = n, char, root, hum, player, left = seconds, clock = seconds run, step(st, dt), stop(st, why) }
local effects = {}
local nextId = 0
R.effects = effects
local function findFx(char, kind) for _, st in ipairs(effects) do if st.char == char and st.kind == kind and not st.done then return st end end return nil end
local function endFx(st, why)
	if st.done then return end
	st.done = true
	R.stats.ended[why or "?"] = (R.stats.ended[why or "?"] or 0) + 1
	if st.stop then pcall(st.stop, st, why) end
	if st.player then fxTo(st.player, "r11stop", st.id, st.kind, why) end
	fxAll("r11end", st.kind, st.char, st.id, why)
	for i = #effects, 1, -1 do if effects[i] == st then table.remove(effects, i) end end
end
R.endFx = endFx
local function startFx(kind, char, root, player, life, extra)
	nextId += 1
	local st = { kind = kind, id = nextId, char = char, root = root, hum = char:FindFirstChildOfClass("Humanoid"), player = player, left = life,
		clock = 0, last = setmetatable({}, { __mode = "k" }) }
	for k, v in pairs(extra or {}) do st[k] = v end
	table.insert(effects, st)
	return st
end
local function stepAll(dt)
	if #effects == 0 then return end
	if frozen() then return end
	for i = #effects, 1, -1 do
		local st = effects[i]
		if st and not st.done then
			local alive = st.char.Parent and st.root.Parent and st.hum and st.hum.Parent and st.hum.Health > 0
			if not alive then
				endFx(st, "gone")
			else
				st.clock += dt
				st.left -= dt
				if st.step then
					local ok, err = pcall(st.step, st, dt)
					if not ok then warn("[R11B] " .. st.kind .. ": " .. tostring(err)) endFx(st, "error") end
				end
				if not st.done and st.left <= 0 then endFx(st, "time") end
			end
		end
	end
end
-- bumps for the moving items: anyone within radius of pos (flat) and |dy| < dy, once per `again` seconds each
local function bumpNear(st, pos, radius, dy, power, lift, again, id, kind, dirFn)
	local n = 0
	for _, e in ipairs(CombatUtil.getTargets(st.char)) do
		if (st.last[e.model] or -1e9) < st.clock - again then
			local v = e.root.Position - pos
			if flat(v).Magnitude <= radius and math.abs(v.Y) < dy then
				st.last[e.model] = st.clock
				local d = dirFn and dirFn(e, v) or unitFlat(v, unitFlat(st.root.CFrame.LookVector))
				if hit(e, d, power, lift, st.knocker, st.ownerId, id, kind) then n += 1 end
			end
		end
	end
	return n
end
-- a bot's body (server-owned): a horizontal-only push for a while
local function botMover(root, name, vel, maxY)
	local old = root:FindFirstChild(name) if old then old:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = name
	bv.MaxForce = Vector3.new(1e5, maxY or 0, 1e5)
	bv.P = 1e4
	bv.Velocity = vel
	bv.Parent = root
	return bv
end
local function setVy(root, vy, mode)
	pcall(function()
		local v = root.AssemblyLinearVelocity
		local y = (mode == "max") and math.max(v.Y, vy) or vy
		root.AssemblyLinearVelocity = Vector3.new(v.X, y, v.Z)
	end)
end
-- knock resist (the push()'s own SOPKnockResist hook, shared with the Metal Box): we combine with what is on, and only take back our own
local function resistOn(char, mult, life)
	local untilT = now() + life
	local cur = (char:GetAttribute("SOPKnockResistUntil") or 0) > now() and (char:GetAttribute("SOPKnockResist") or 1) or 1
	local v = math.clamp(cur * mult, 0.2, 1)
	char:SetAttribute("SOPKnockResist", v)
	char:SetAttribute("SOPKnockResistUntil", math.max(untilT, char:GetAttribute("SOPKnockResistUntil") or 0))
	return { v = v, untilT = char:GetAttribute("SOPKnockResistUntil"), prev = cur, prevUntil = untilT }
end
local function resistOff(char, tok)
	if not (tok and char.Parent) then return end
	if char:GetAttribute("SOPKnockResist") == tok.v then
		-- ours is the last word: anything else still on (a Metal Box) keeps its own value
		local B1m = char:GetAttribute("B1MetalUntil")
		if B1m and B1m > Workspace:GetServerTimeNow() then
			char:SetAttribute("SOPKnockResist", 0.4)
		else
			char:SetAttribute("SOPKnockResist", nil)
			char:SetAttribute("SOPKnockResistUntil", nil)
		end
	end
end

local Hn = {}

-- ===================== 1. ROCKET SNEAKERS: a short dash; one air dash per jump =====================
local airDashed = setmetatable({}, { __mode = "k" })
function Hn.r11b_dash(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local hum = char:FindFirstChildOfClass("Humanoid")
	local inAir = hum and not grounded(hum)
	if inAir and airDashed[char] then softCd(char, def, player, 0.3) return refuse(player, "Land first, then dash again!") end
	if root.Position.Y < waterY() + 1 then softCd(char, def, player, 0.3) return refuse(player, "Not in the water!") end
	local dir = aimFlat(root, a)
	spend(char, def, player, tool, 0.35)
	if inAir then airDashed[char] = true end
	local speed = L.dist / L.time
	local st = startFx("dash", char, root, player, L.time, { dir = dir })
	fxAll("r11dashFx", char, dir, L.time, st.id)
	if player then
		fxTo(player, "r11dash", st.id, dir, speed, L.time, L.hop)
	else
		setVy(root, L.hop, "max")
		local bv = botMover(root, "R11Dash", dir * speed)
		st.step = function(s) if knocked(root) then endFx(s, "knocked") end end
		st.stop = function() if bv.Parent then bv:Destroy() end pcall(function() local v = root.AssemblyLinearVelocity root.AssemblyLinearVelocity = Vector3.new(v.X * 0.3, v.Y, v.Z * 0.3) end) end
	end
	return true
end

-- ===================== 2. FLAPPY WINGS: 10 s, JUMP in the air = a flap, 3 flaps =====================
local function botFlapStep(st, dt)
	-- a bot flaps when it is falling below the top it last stood on (as a player would), and steers back over the pillar
	local r = st.root
	if grounded(st.hum) then
		local p = N9.pillarUnder(r.Position, 1)
		if p then st.home = p.model end
		return
	end
	if st.flapsLeft <= 0 or knocked(r) or st.clock - (st.lastFlap or -9) < 0.35 then return end
	local home = st.home and pillarByModel(st.home) or nearestPillar(r.Position, waterY() + 1)
	if not home then return end
	local v = r.AssemblyLinearVelocity
	if v.Y < -4 and r.Position.Y < home.center.Y + standH(st.char, r) + 1 and r.Position.Y > waterY() + 0.5 then
		st.flapsLeft -= 1
		st.lastFlap = st.clock
		R.stats.flaps += 1
		local to = unitFlat(home.center - r.Position)
		pcall(function() r.AssemblyLinearVelocity = Vector3.new(to.X * 16, st.vy, to.Z * 16) end)
		st.char:SetAttribute("R11WingsLeft", st.flapsLeft)
		fxAll("r11flap", st.char, st.flapsLeft)
	end
end
function Hn.r11b_wings(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	if findFx(char, "wings") then softCd(char, def, player, 0.4) return refuse(player, "Wings are already on!") end
	spend(char, def, player, tool, 0.4)
	local st = startFx("wings", char, root, player, L.time, { flapsLeft = L.flaps, vy = L.flapVy })
	char:SetAttribute("R11WingsLeft", L.flaps)
	char:SetAttribute("R11WingsUntil", Workspace:GetServerTimeNow() + L.time)
	fxAll("r11wings", char, L.time, L.flaps, st.id)
	if player then
		fxTo(player, "r11wingsOn", st.id, L.time, L.flaps, L.flapVy)
	else
		local p = N9.pillarUnder(root.Position, 1)
		st.home = p and p.model or nil
		st.step = botFlapStep
	end
	st.stop = function() if char.Parent then char:SetAttribute("R11WingsLeft", nil) char:SetAttribute("R11WingsUntil", nil) end end
	return true
end
-- the owner's client flapped (it moves its own body at once; this only counts it and shows it to everyone)
local function onFlap(player, id)
	local char = player.Character
	if not char then return end
	local st = findFx(char, "wings")
	if not st or st.id ~= id or st.flapsLeft <= 0 then return end
	if st.clock - (st.lastFlap or -9) < 0.15 then return end
	st.flapsLeft -= 1
	st.lastFlap = st.clock
	R.stats.flaps += 1
	char:SetAttribute("R11WingsLeft", st.flapsLeft)
	fxAll("r11flap", char, st.flapsLeft)
end

-- ===================== 3. BUNGEE BELT: 15 s armed; fall off and a cord yanks you back, once =====================
function Hn.r11b_bungee(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	if findFx(char, "bungee") then softCd(char, def, player, 0.4) return refuse(player, "Your belt is already on!") end
	local under = N9.pillarUnder(root.Position, 1.5)
	spend(char, def, player, tool, 0.4)
	local st = startFx("bungee", char, root, player, L.arm, { home = under and under.model or nil })
	char:SetAttribute("R11BungeeUntil", Workspace:GetServerTimeNow() + L.arm)
	fxAll("r11bungee", char, L.arm, st.id)
	st.step = function(s)
		local r = s.root
		local p = N9.pillarUnder(r.Position, 0.5)
		if p and r.Position.Y >= p.center.Y - 1 and grounded(s.hum) then s.home = p.model return end
		if not s.home or knocked(r) then return end
		local home = pillarByModel(s.home)
		local wy = waterY()
		if r.Position.Y <= wy + 0.5 then return end -- in the water: no save (never a water save / extra life)
		local top = home and home.center.Y or (r.Position.Y + 99)
		local off = (not home) or flat(r.Position - home.center).Magnitude > home.r + 0.5
		if r.Position.Y < top - L.drop and off then
			-- the pillar it was tied to sank or slid away: the nearest pillar still above the water
			if not home or home.center.Y < wy + 1.5 then home = nearestPillar(r.Position, wy + 1.5) end
			if not home then endFx(s, "nowhere") return end
			local back = unitFlat(r.Position - home.center, Vector3.new(1, 0, 0))
			local to = home.center + back * math.min(home.r * 0.3, 6)
			R.stats.saves += 1
			s.saved = true
			fxAll("r11bungeeSnap", s.char, to, s.id)
			N9.fly(s.char, r, s.player, to, L.flyT, def.id, L.flyH)
			log("bungee save for " .. who(s.char, s.player))
			endFx(s, "saved")
		end
	end
	st.stop = function() if char.Parent then char:SetAttribute("R11BungeeUntil", nil) end end
	return true
end

-- ===================== 4. UMBRELLA: 5 s float, fall speed capped; a hit closes it =====================
function Hn.r11b_umbrella(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	if findFx(char, "umbrella") then softCd(char, def, player, 0.4) return refuse(player, "It's already open!") end
	if root.Position.Y < waterY() + 1 then softCd(char, def, player, 0.3) return refuse(player, "Not in the water!") end
	spend(char, def, player, tool, 0.4)
	local st = startFx("umbrella", char, root, player, L.time, {})
	char:SetAttribute("R11UmbrellaUntil", Workspace:GetServerTimeNow() + L.time)
	fxAll("r11umbrella", char, L.time, st.id)
	if player then fxTo(player, "r11umbrellaOn", st.id, L.time, L.fall) end
	local home = isBot and nearestPillar(root.Position, waterY() + 1) or nil
	st.step = function(s)
		local r = s.root
		if knocked(r) then endFx(s, "hit") return end -- a hit closes it (the knock flies as normal)
		if s.player then return end -- a player's client caps its own fall
		local v = r.AssemblyLinearVelocity
		if not grounded(s.hum) and v.Y < -L.fall then
			local hx, hz = v.X, v.Z
			if home then local to = unitFlat(home.center - r.Position) hx, hz = to.X * 14, to.Z * 14 end
			pcall(function() r.AssemblyLinearVelocity = Vector3.new(hx, -L.fall, hz) end)
		end
	end
	st.stop = function() if char.Parent then char:SetAttribute("R11UmbrellaUntil", nil) end end
	return true
end

-- ===================== 5. POP PLATFORM: a cloud under your feet for 3 s =====================
local clouds = {}
R.clouds = clouds
local C = Color3.fromRGB
local function mk(cls, props, parent)
	local p = Instance.new(cls)
	if p:IsA("BasePart") then
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	end
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end
local function buildCloud(feet, size)
	local m = Instance.new("Model")
	m.Name = "R11Cloud"
	local cf = CFrame.new(feet)
	-- the floor you stand on: a flat invisible slab; the look is soft white puffs around it
	local floor = mk("Part", { Name = "Floor", Size = Vector3.new(size, 1, size), CFrame = cf * CFrame.new(0, -0.5, 0), Transparency = 1, CanCollide = true, CanQuery = true }, m)
	mk("Part", { Name = "Puff", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.3, size + 0.6, size + 0.6), CFrame = cf * CFrame.new(0, -0.62, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = C(255, 255, 255), Material = Enum.Material.SmoothPlastic }, m)
	mk("Part", { Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, size + 1.2, size + 1.2), CFrame = cf * CFrame.new(0, -1.15, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = C(245, 183, 59), Material = Enum.Material.SmoothPlastic }, m)
	for k = 0, 7 do
		local ang = k / 8 * math.pi * 2
		local rr = size * 0.5 + 0.1
		local s = (k % 2 == 0) and 2.2 or 1.7
		mk("Part", { Name = "Puff", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s), CFrame = cf * CFrame.new(math.cos(ang) * rr, -0.55, math.sin(ang) * rr), Color = (k % 2 == 0) and C(255, 255, 255) or C(243, 246, 251), Material = Enum.Material.SmoothPlastic }, m)
	end
	mk("Part", { Name = "Under", Shape = Enum.PartType.Ball, Size = Vector3.new(size * 0.8, 1.8, size * 0.8), CFrame = cf * CFrame.new(0, -1.2, 0), Color = C(232, 242, 255), Material = Enum.Material.SmoothPlastic }, m)
	m.PrimaryPart = floor
	m.Parent = folder()
	return m
end
function Hn.r11b_cloud(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local h = standH(char, root)
	local srvFeet = root.Position - Vector3.new(0, h, 0)
	-- the owner's client says where its feet are right now (it is ahead of what the server has seen while falling); trust it within reach
	local feet = srvFeet
	if player and finite(a.pos) and (a.pos - root.Position).Magnitude < 16 then feet = a.pos - Vector3.new(0, h, 0) end
	local wy = waterY()
	if feet.Y < wy + L.minAbove then softCd(char, def, player, 0.3) return refuse(player, "Too close to the water!") end
	if grounded(char:FindFirstChildOfClass("Humanoid")) and N9.pillarUnder(root.Position, 0) then softCd(char, def, player, 0.3) return refuse(player, "Use it in the air!") end
	spend(char, def, player, tool, 0.35)
	local m = buildCloud(feet, L.size)
	m:SetAttribute("Owner", ownerId)
	local c = { model = m, left = L.life, feet = feet }
	table.insert(clouds, c)
	fxAll("r11cloud", m, feet, L.life, L.size)
	if player then fxTo(player, "r11cloudMine", feet, L.life, L.size) end
	if isBot then
		setVy(root, 0)
		pcall(function() root.CFrame = CFrame.new(feet + Vector3.new(0, h, 0)) * (root.CFrame - root.CFrame.Position) end)
	end
	log("cloud by " .. who(char, player))
	return true
end
local function stepClouds(dt)
	if #clouds == 0 or frozen() then return end
	for i = #clouds, 1, -1 do
		local c = clouds[i]
		c.left -= dt
		if c.left <= 0 or not c.model.Parent then
			table.remove(clouds, i)
			if c.model.Parent then fxAll("r11cloudPoof", c.model, c.feet) c.model:Destroy() end
		end
	end
end

-- ===================== 6. BELLY SLIDE: a belly dive that bumps the first rival =====================
-- (started on a pillar, the slide stops short of the edge: you never dive yourself into the water)
local function slideLen(pos, dir, want, onGround)
	if not onGround then return want end
	local p = N9.pillarUnder(pos, 0)
	if not p then return want end
	-- the longest s <= want with |pos + dir*s - c| <= r - 2
	local c = flat(p.center) local q = flat(pos) - c
	local R2 = math.max(p.r - 2, 0)
	local b = q:Dot(dir)
	local disc = b * b - (q:Dot(q) - R2 * R2)
	if disc < 0 then return 0 end
	return math.clamp(-b + math.sqrt(disc), 0, want)
end
R.slideLen = slideLen
function Hn.r11b_slide(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	if findFx(char, "slide") then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local dir = aimFlat(root, a)
	local len = slideLen(root.Position, dir, L.dist, hum and grounded(hum))
	if len < 3 then softCd(char, def, player, 0.3) return refuse(player, "Too close to the edge!") end
	spend(char, def, player, tool, 0.35)
	local T = L.time * len / L.dist
	local speed = len / T
	local st = startFx("slide", char, root, player, T + (player and 0.3 or 0.05), { dir = dir, knocker = knocker, ownerId = ownerId, hitOne = false })
	fxAll("r11slideFx", char, dir, T, st.id)
	if player then
		fxTo(player, "r11slide", st.id, dir, speed, T)
	else
		local bv = botMover(root, "R11Slide", dir * speed)
		st.stop = function() if bv.Parent then bv:Destroy() end pcall(function() local v = root.AssemblyLinearVelocity root.AssemblyLinearVelocity = Vector3.new(v.X * 0.2, v.Y, v.Z * 0.2) end) end
	end
	st.step = function(s)
		if knocked(root) then endFx(s, "knocked") return end
		if s.hitOne then return end
		local front = root.Position + s.dir * 1.5
		for _, e in ipairs(CombatUtil.getTargets(char)) do
			local v = e.root.Position - front
			if flat(v).Magnitude <= L.radius and math.abs(v.Y) < 5 then
				s.hitOne = true
				local d = unitFlat(s.dir + unitFlat(v, s.dir) * 0.4, s.dir)
				hit(e, d, L.power, L.lift, knocker, ownerId, def.id, "slide")
				if s.player then fxTo(s.player, "r11slideStop", s.id) end
				endFx(s, "bumped")
				return
			end
		end
	end
	return true
end

-- ===================== 7. TWIRL TOP: spin up for 1.2 s, bump anyone close =====================
function Hn.r11b_twirl(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	if findFx(char, "twirl") then return false end
	if root.Position.Y < waterY() + 1 then softCd(char, def, player, 0.3) return refuse(player, "Not in the water!") end
	spend(char, def, player, tool, 0.4)
	local st = startFx("twirl", char, root, player, L.time, { knocker = knocker, ownerId = ownerId })
	fxAll("r11twirlFx", char, L.time, L.radius, st.id)
	local bv
	if player then
		fxTo(player, "r11twirl", st.id, L.time, L.rise)
	else
		local home = nearestPillar(root.Position, waterY() + 1)
		local to = Vector3.zero
		if home and flat(root.Position - home.center).Magnitude > home.r - 3 then to = unitFlat(home.center - root.Position) * 13 end
		bv = botMover(root, "R11Twirl", Vector3.new(to.X, L.rise, to.Z), 1e5)
	end
	st.step = function(s)
		if knocked(root) then endFx(s, "knocked") return end
		bumpNear(s, root.Position, L.radius, 6, L.power, L.lift, 99, def.id, "twirl")
	end
	st.stop = function() if bv and bv.Parent then bv:Destroy() end end
	return true
end

-- ===================== 8. TETHER ROPE: 6 s, a rope to your spot; knocks can't take you past 12 studs =====================
-- the anchor is stored in the pillar top's own space, so a pillar that slides or sinks takes the anchor with it
local function tetherStep(st, dt)
	local r = st.root
	local cap = st.cap
	if not (cap and cap.Parent) then endFx(st, "pillar") return end
	local anchor = cap.CFrame:PointToWorldSpace(st.off)
	if st.player then return end -- a player's client holds its own rope (the server only keeps the time)
	local d = r.Position - anchor
	local len = st.len
	if d.Magnitude > len then
		local u = d.Unit
		pcall(function()
			r.CFrame = r.CFrame - u * (d.Magnitude - len)
			local v = r.AssemblyLinearVelocity
			local out = v:Dot(u)
			if out > 0 then r.AssemblyLinearVelocity = v - u * out * 1.4 end
		end)
	end
	-- dangling under the pillar top: the rope winds you back up
	if r.Position.Y < anchor.Y - 1.5 and not knocked(r) then
		local to = (anchor + Vector3.new(0, standH(st.char, r) + 1, 0)) - r.Position
		if to.Magnitude > 0.5 then pcall(function() r.AssemblyLinearVelocity = to.Unit * st.winch + Vector3.new(0, 6, 0) end) end
	end
end
R.tetherStep = tetherStep
function Hn.r11b_tether(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	if findFx(char, "tether") then softCd(char, def, player, 0.4) return refuse(player, "You're already tied!") end
	local p = N9.pillarUnder(root.Position, 0)
	local h = standH(char, root)
	if not p or root.Position.Y - h > p.center.Y + 3 then softCd(char, def, player, 0.3) return refuse(player, "Stand on a pillar to tie the rope!") end
	local cap = capOf(p)
	if not cap then softCd(char, def, player, 0.3) return refuse(player, "Stand on a pillar to tie the rope!") end
	spend(char, def, player, tool, 0.4)
	local spot = Vector3.new(root.Position.X, p.center.Y, root.Position.Z)
	local off = cap.CFrame:PointToObjectSpace(spot)
	local st = startFx("tether", char, root, player, L.time, { cap = cap, off = off, len = L.len, winch = L.winch })
	st.step = tetherStep
	char:SetAttribute("R11TetherUntil", Workspace:GetServerTimeNow() + L.time)
	fxAll("r11tether", char, cap, off, L.time, st.id)
	if player then fxTo(player, "r11tetherOn", st.id, cap, off, L.len, L.winch, L.time) end
	st.stop = function() if char.Parent then char:SetAttribute("R11TetherUntil", nil) end end
	return true
end

-- ===================== 9. GIANT MODE: 6 s, grow 1.6x, knocks on you half, walking bumps people =====================
local function scaleOf(m) local ok, s = pcall(function() return m:GetScale() end) return (ok and type(s) == "number") and s or 1 end
local function scaleTo(m, s) local ok = pcall(function() m:ScaleTo(s) end) return ok end
function Hn.r11b_giant(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	if findFx(char, "giant") or (char:GetAttribute("R11GiantUntil") or 0) > Workspace:GetServerTimeNow()
		or (char:GetAttribute("SOPGrowUntil") or 0) > os.clock() then softCd(char, def, player, 0.4) return refuse(player, "You're already giant!") end -- (+ the Super Mushroom's grow)
	spend(char, def, player, tool, 0.4)
	local s0 = scaleOf(char)
	local grew = scaleTo(char, s0 * L.scale)
	local tok = resistOn(char, L.resist, L.time)
	local st = startFx("giant", char, root, player, L.time, { s0 = s0, grew = grew, tok = tok, knocker = knocker, ownerId = ownerId })
	char:SetAttribute("R11GiantUntil", Workspace:GetServerTimeNow() + L.time)
	fxAll("r11giant", char, L.time, st.id, L.scale)
	st.step = function(s)
		-- keep the resist on while time is frozen-and-resumed (its clock is os time; refresh it each step)
		if char:GetAttribute("SOPKnockResist") == s.tok.v then char:SetAttribute("SOPKnockResistUntil", now() + math.max(s.left, 0.05)) end
		bumpNear(s, root.Position, L.radius, 7, L.power, L.lift, L.again, def.id, "giant")
	end
	st.stop = function(s)
		resistOff(char, s.tok)
		if s.grew and char.Parent then
			-- another size item started while I was giant: it remembers 1.6x as "normal" -> hand it my real size instead
			if char:GetAttribute("SOPGrowFrom") then char:SetAttribute("SOPGrowFrom", s.s0) -- (a Super Mushroom: it brings you back to s0 when it ends)
			elseif char:GetAttribute("SOPShrinkFrom") then
				local f = scaleOf(char) / (s.s0 * L.scale)
				char:SetAttribute("SOPShrinkFrom", s.s0) scaleTo(char, s.s0 * f) -- (shrunk while giant: stay shrunk, from my real size)
			else scaleTo(char, s.s0) end
		end
		if char.Parent then char:SetAttribute("R11GiantUntil", nil) end
	end
	log(("giant mode by %s (scaled=%s)"):format(who(char, player), tostring(grew)))
	return true
end

-- ===================== 10. GHOST CAPE: 1.5 s, hits pass through you; you can't use items either =====================
-- push()'s own "untouchable" hook (SOPRollUntil returns before any knock or %); a ghost's own lab items are on cooldown for the same time
local function heldIds(char, player)
	local out = {}
	if not (Defs and Defs.idForTool) then return out end
	local bins = { char }
	if player then table.insert(bins, player:FindFirstChild("Backpack")) end
	for _, b in ipairs(bins) do
		if b then for _, t in ipairs(b:GetChildren()) do
			if t:IsA("Tool") then local ok, id = pcall(Defs.idForTool, t) if ok and id then out[id] = true end end
		end end
	end
	return out
end
function Hn.r11b_ghost(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	if findFx(char, "ghost") then return false end
	spend(char, def, player, tool, 0.3)
	char:SetAttribute("SOPRollUntil", now() + L.time)
	char:SetAttribute("R11GhostUntil", Workspace:GetServerTimeNow() + L.time)
	for id in pairs(heldIds(char, player)) do if id ~= def.id then pcall(Lab.setCd, char, id, L.time, player) end end
	local st = startFx("ghost", char, root, player, L.time, {})
	fxAll("r11ghost", char, L.time, st.id)
	st.step = function(s)
		-- keep "untouchable" exactly as long as the effect (its clock pauses in a time freeze)
		char:SetAttribute("SOPRollUntil", now() + math.max(s.left, 0.02))
	end
	st.stop = function() if char.Parent then char:SetAttribute("SOPRollUntil", nil) char:SetAttribute("R11GhostUntil", nil) end end
	return true
end

-- ===================== wiring =====================
for k, fn in pairs(Hn) do
	Lab.HANDLERS[k] = function(...)
		local ok, res = pcall(fn, ...)
		if not ok then warn("[R11B] " .. k .. ": " .. tostring(res)) return false end
		return res
	end
end
R.HANDLERS = Hn
fxEv.OnServerEvent:Connect(function(player, kind, id)
	if kind == "flap" and type(id) == "number" then pcall(onFlap, player, id) end
end)
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt or 0.016, 0.1)
	local ok, err = pcall(stepAll, dt)
	if not ok then warn("[R11B] step: " .. tostring(err)) end
	ok, err = pcall(stepClouds, dt)
	if not ok then warn("[R11B] clouds: " .. tostring(err)) end
	-- an air dash comes back when you touch the ground
	for ch in pairs(airDashed) do
		local hum = ch.Parent and ch:FindFirstChildOfClass("Humanoid")
		if not hum then airDashed[ch] = nil elseif grounded(hum) then airDashed[ch] = nil end
	end
end)
local function clearAll(why)
	for i = #effects, 1, -1 do local st = effects[i] if st then endFx(st, why) end end
	table.clear(effects)
	for _, c in ipairs(clouds) do if c.model.Parent then c.model:Destroy() end end
	table.clear(clouds)
	table.clear(airDashed)
	local f = Workspace:FindFirstChild("R11BItems")
	if f then f:ClearAllChildren() end
	fxAll("r11clear")
end
R.clearAll = clearAll
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then clearAll("round") end
	end)
end
log("ready")
return nil
