# v1275 source pack 20

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0217-part-1

Path: `ServerScriptService/PillarItems11BServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `4b80cd1e7bf5c5b8bf55280d3100487af4ddd3a02137a093f2a7b0ef24c27e04`.

````lua
-- PillarItems11BServer (Tab, Nov 11 2026, SOP Test). ITEM REHAUL NOV 11, GROUP B: MOVEMENT + RECOVERY (defs: ReplicatedStorage.ItemSystem.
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
````

## s0218-part-1

Path: `ServerScriptService/PillarItems11CServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `261fb4798ec99afd28b33b9545d5c9cbccf0be5910ae3b8fb687ffa9c0ff4935`.

````lua
local function aimFeelOn()
 local v=game:GetService("ReplicatedStorage"):FindFirstChild("AimFeelNov12")
 return v and v:IsA("BoolValue") and v.Value==true
end
-- PillarItems11CServer (Tab, Nov 11 2026, SOP Test, ITEM REHAUL helper C). The server side of ReplicatedStorage.ItemSystem.ExtraDefs_Nov11C:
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
 if aimFeelOn() and Players:GetPlayerFromCharacter(char) then return nil end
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
 local lifecycleFlag=RS:FindFirstChild('ItemHazardLifecycleCandidate')
 if lifecycleFlag and lifecycleFlag:IsA('BoolValue')and lifecycleFlag.Value==true then
  r.logLifecycleToken=game:GetService('HttpService'):GenerateGUID(false)
 end
 fxAll("r11cLog", p.cap, r.rel, p.half, L.warn, L.time, L.dia, r.logLifecycleToken)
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
    local lifecycleFlag=RS:FindFirstChild('ItemHazardLifecycleCandidate')
    if lifecycleFlag and lifecycleFlag:IsA('BoolValue')and lifecycleFlag.Value==true then
     s.starLifecycleToken=game:GetService('HttpService'):GenerateGUID(false)
    end
    fxAll("r11cStar", p.cap, s.rel, L.shadow, L.radius, s.starLifecycleToken)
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
	if r.kind == "log" or r.kind == "star" then fxAll("r11cRecEnd", r.kind, r.n, r.logLifecycleToken or r.starLifecycleToken) end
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
````

## s0219-part-1

Path: `ServerScriptService/PillarItems11DServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `afa97d26c4db2d6c72694403191d36169b2ebc1572799b1754a5b7511981df86`.

````lua
-- PillarItems11DServer (Tab, Nov 11 2026, SOP Test). The server side of ITEM REHAUL helper D (ReplicatedStorage.ItemSystem.ExtraDefs_Nov11D):
-- three items with a mechanic none of the other items has. the owner, 12:03 AM Nov 11: "not the same mechanic renamed 10 times ... readable
-- counterplay ... Make them feel different without turning every hit into an instant unfair knockout."
--   Fishing Net   a slow lobbed net; everyone it lands on can't walk or jump for 1.2 s. No push, no %. Shields / Mirror / Super Star /
--                 Ghost Cape / Bubble Wrap / a sleeping Sloth slip out of it. A net over the water just sinks. 1.5 s re-catch immunity.
--   Copycat Mask  8 s: the next item a rival within 40 studs uses (its "Uses" goes down) is copied: you get a fresh one-use clone from
--                 ServerStorage.Items (marked R11Rolled before it is parented, hold cap 6). Legendary / moment items are never copied.
--                 Nothing copied = the mask is kept (refund).
--   Decoy Duck    a big rubber duck in your colours for 5 s, riding your pillar. BotAI's own decoy rule (Workspace.SOPPlaced, attr Decoy +
--                 OwnerName: bots within 110 studs go after it) steers the bots; helper A's Homing Bees chasing you turn to the duck
--                 (through _G.SOPItems11A.bees, no edit to that script). Anyone who bumps the duck pops it and gets bonked back (push 24).
-- Every push goes through _G.SOPItemsNov9.hit (the damage % path). Timers use the SOPWorldClock task shim; step loops stand still while
-- Chronos has time stopped. Plugs into LabItemsServer HANDLERS (ItemHandler's gating runs first). No existing script edited; no uploads.
local WC = nil
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) if ok and type(W) == "table" then WC = W return W.task end return task end)()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and N9 and N9.hit and N9.pillars then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then warn("[R11D] LabItemsServer / Nov9 items not running; helper-D items inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local ItemCap, BB = nil, nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
pcall(function() BB = require(SSS:WaitForChild("BotBackpack", 5)) end)
local Defs = nil
pcall(function() Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs", 10)) end)

local fxEv = RS:FindFirstChild("R11DFX")
if not fxEv then fxEv = Instance.new("RemoteEvent") fxEv.Name = "R11DFX" fxEv.Parent = RS end
local Dx = { version = 1, stats = { uses = {}, hits = {}, misses = 0, refused = 0, caught = 0, slipped = 0, sunk = 0, copies = 0, refunds = 0, tooBig = 0, pops = 0, bonks = 0, beeTurns = 0 } }
_G.SOPItems11D = Dx
local function now() return os.clock() end
local function stime() return Workspace:GetServerTimeNow() end
-- game time: stands still while Chronos has time stopped (all lifetimes below run on it)
local gt = 0
local function stopped() return WC ~= nil and WC.stopped and WC.stopped() == true end
local function gnow() return gt end
Dx.gnow = gnow
Dx.stime = function() return stime() end
local function fxAll(...) fxEv:FireAllClients(...) end
local function fxTo(p, ...) if p then fxEv:FireClient(p, ...) end end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" or a.phase == "fire" end
local function log(s) print("[R11D] " .. s) end
local function who(char, player) return player and player.Name or (char and char.Name) or "?" end
local function folder()
	local f = Workspace:FindFirstChild("R11DItems")
	if not f then f = Instance.new("Folder") f.Name = "R11DItems" f.Parent = Workspace end
	return f
end
local function placedFolder() -- BotAI's decoy folder (v114: bots go after a Decoy in here)
	local f = Workspace:FindFirstChild("SOPPlaced")
	if not f then f = Instance.new("Folder") f.Name = "SOPPlaced" f.Parent = Workspace end
	return f
end
local function alive(m)
	if not (m and m.Parent) then return false end
	local h = m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0 and m:FindFirstChild("HumanoidRootPart") ~= nil
end
local function playerOf(m) return m and Players:GetPlayerFromCharacter(m) or nil end
local function refuse(player, text)
	Dx.stats.refused += 1
	fxTo(player, "r11dRefuse", text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, delay or 0.4)
	Dx.stats.uses[def.id] = (Dx.stats.uses[def.id] or 0) + 1
end
local function softCd(char, def, player, t) Lab.setCd(char, def.id, t or 0.4, player) end
local function hit(e, dir, power, lift, knocker, ownerId, id, kind)
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, kind)
	if ok then Dx.stats.hits[id] = (Dx.stats.hits[id] or 0) + 1 end
	return ok
end
local function entry(m)
	local r = m and m:FindFirstChild("HumanoidRootPart")
	local h = m and m:FindFirstChildOfClass("Humanoid")
	if not (r and h) then return nil end
	return { model = m, root = r, hum = h, player = playerOf(m), isBot = playerOf(m) == nil }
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
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11AItems", "R11BItems", "R11CItems", "SOPPlaced" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if extra then for _, x in ipairs(extra) do table.insert(ex, x) end end
	prm.FilterDescendantsInstances = ex
	return prm
end
local function blocked(a, b, prm)
	local v = b - a
	if v.Magnitude < 0.05 then return false end
	return Workspace:Raycast(a, v, prm or rayExcl()) ~= nil
end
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
	return { part = cap, off = cap.CFrame:ToObjectSpace(CFrame.new(pos)), pl = pl }
end
local function follow(att)
	if att and att.part and att.part.Parent then return (att.part.CFrame * att.off).Position end
	return nil
end
Dx.attachAt, Dx.follow = attachAt, follow
-- who can't be netted / is safe from the duck's bonk: blessing + item shields, Mirror, Super Star, Ghost Cape, Bubble Wrap, sleeping Sloth,
-- flopping Tank, phasing Phantom (CombatUtil.isProtected covers the shields / Sloth / Tank / Phantom)
local function guarded(m)
	if not m then return false end
	if CombatUtil.isProtected(m) then return true end
	local t, st = now(), stime()
	if (m:GetAttribute("B1MirrorUntil") or 0) > t then return true end
	if (m:GetAttribute("SOPRollUntil") or 0) > t then return true end -- Ghost Cape / rolls: untouchable
	if (m:GetAttribute("B1StarUntil") or 0) > st then return true end
	if (m:GetAttribute("R11GhostUntil") or 0) > st then return true end
	local C11 = _G.SOPItems11C
	if C11 and type(C11.wraps) == "table" and C11.wraps[m] then return true end
	return false
end
Dx.guarded = guarded
local C = Color3.fromRGB
local WHITE, PEARL, NAVY, GOLD, SKY, SLATE = C(255, 255, 255), C(243, 246, 251), C(30, 42, 74), C(245, 183, 59), C(150, 220, 255), C(90, 103, 133)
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
local Hn = {}
local steps = {}

-- ===================== 1. FISHING NET =====================
local shots = {} -- [id] = shot
local shotN = 0
local netted = {} -- [model] = { t0, hold, hum, def }
local immuneTill = setmetatable({}, { __mode = "k" }) -- [model] = gnow() until which a net can't catch them again
Dx.shots, Dx.netted, Dx.immuneTill = shots, netted, immuneTill
local function freeNet(m, why)
	local n = netted[m]
	if not n then return end
	netted[m] = nil
	if n.hum and n.hum.Parent then pcall(CombatUtil.clearMod, n.hum, "r11d_net") end
	pcall(function() if m.Parent then m:SetAttribute("R11NetUntil", nil) end end)
	immuneTill[m] = gnow() + (n.def and n.def.lab.immune or 1.5)
	fxAll("r11dNetFree", m, why)
end
Dx.freeNet = freeNet
local function catchAt(pos, s)
	local L = s.def.lab
	local caught, slipped = {}, {}
	for _, e in ipairs(CombatUtil.getTargets(s.char)) do
		local v = e.root.Position - pos
		if flat(v).Magnitude <= L.radius and v.Y > -3 and v.Y < 7 then
			if guarded(e.model) then
				table.insert(slipped, e.model)
			elseif netted[e.model] or (immuneTill[e.model] or -1) > gnow() then
				table.insert(slipped, e.model)
			else
				if CombatUtil.setMod(e.hum, "r11d_net", { freeze = true, noJump = true }) ~= false then
					netted[e.model] = { t0 = gnow(), hold = L.hold, hum = e.hum, def = s.def }
					e.model:SetAttribute("R11NetUntil", stime() + L.hold)
					table.insert(caught, e.model)
				else
					table.insert(slipped, e.model) -- (a Sombrero's shade: nothing harmful sticks)
				end
			end
		end
	end
	Dx.stats.caught += #caught
	Dx.stats.slipped += #slipped
	if #caught == 0 then Dx.stats.misses += 1 end
	fxAll("r11dNetLand", s.id, pos, L.radius, caught, slipped, L.hold)
	if #caught > 0 then log(("net: %s caught %d"):format(s.char.Name, #caught)) end
	return caught
end
function Hn.r11d_net(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir, hp = aimOf(char, root, a)
	local aimPt = nil
	if isBot then
		local e = aimTarget(char, origin, dir, L.range, 0.15)
		if e then aimPt = e.root.Position - Vector3.new(0, standH(e.model, e.root), 0) end
	end
	if not aimPt then
		local r = Workspace:Raycast(origin, dir * (L.range + 40), rayExcl())
		aimPt = r and r.Position or (origin + dir * L.range)
	end
	local start = hp + unitFlat(dir) * 2
	local v = aimPt - start
	if flat(v).Magnitude > L.range then
		local f = flat(v).Unit * L.range
		v = Vector3.new(f.X, v.Y, f.Z)
	end
	if v.Magnitude < 1 then v = unitFlat(dir) * 4 - Vector3.new(0, 3, 0) end
	-- slow and readable: at least 0.75 s in the air, even close up
	local T = math.max(flat(v).Magnitude / L.speed, 0.75)
	local G = L.grav
	local vel = v / T + Vector3.new(0, 0.5 * G * T, 0)
	spend(char, def, player, tool, 0.35)
	shotN += 1
	local s = { id = shotN, char = char, def = def, start = start, vel = vel, G = G, t = 0, maxT = T + 4, last = start, prm = rayExcl({ char }),
		land = start + v, knocker = knocker, ownerId = ownerId }
	shots[s.id] = s
	fxAll("r11dNet", s.id, char, start, vel, G, s.maxT, s.land, L.radius)
	return true
end
steps.nets = function(dt)
	for id, s in pairs(shots) do
		s.t += dt
		local t = s.t
		local p = s.start + s.vel * t - Vector3.new(0, 0.5 * s.G * t * t, 0)
		local seg = p - s.last
		local wall = seg.Magnitude > 0.01 and Workspace:Raycast(s.last, seg, s.prm) or nil
		-- a net that comes down onto a body lands on them (at their feet)
		local body, bk = nil, math.huge
		if s.vel.Y - s.G * t < 0 then
			for _, e in ipairs(CombatUtil.getTargets(s.char)) do
				local c = e.root.Position
				local k = seg.Magnitude > 0.01 and math.clamp((c - s.last):Dot(seg) / seg:Dot(seg), 0, 1) or 1
				local q = s.last + seg * k
				if (q - c).Magnitude <= s.def.lab.catchR and (not wall or (q - s.last).Magnitude <= (wall.Position - s.last).Magnitude + 0.5) and k < bk then body, bk = e, k end
			end
		end
		s.last = p
		local landAt, onWater = nil, false
		if body then
			landAt = body.root.Position - Vector3.new(0, standH(body.model, body.root), 0)
		elseif wall then
			landAt = wall.Position
		elseif p.Y < waterY() + 0.3 or t >= s.maxT then
			landAt, onWater = p, true
		end
		if landAt then
			shots[id] = nil
			if not onWater and (landAt.Y < waterY() + 0.5 or N9.pillarUnder(landAt + Vector3.new(0, 0.5, 0), 1.5) == nil and not body) then onWater = true end
			if onWater then
				Dx.stats.sunk += 1
				Dx.stats.misses += 1
				fxAll("r11dNetSink", id, Vector3.new(landAt.X, math.max(waterY(), landAt.Y), landAt.Z))
			else
				catchAt(landAt, s)
			end
		end
	end
	for m, n in pairs(netted) do
		if not (m.Parent and n.hum and n.hum.Parent and n.hum.Health > 0) then freeNet(m, "gone")
		elseif gnow() - n.t0 >= n.hold then freeNet(m, "time") end
	end
end

-- ===================== 2. COPYCAT MASK =====================
local masks = {} -- [char] = { t0, def, tool, player, seen = { [Tool] = { uses, up } } }
Dx.masks = masks
local NEVER = { R11C_StarShower = true, R11C_BigGust = true, R11C_SnowGlobe = true, R11C_Shuffle = true }
local function rarityOf(name, tpl)
	local RH = _G.SOPItemRehaul
	if RH and type(RH.rarityOf) == "function" then
		local ok, r = pcall(RH.rarityOf, name, tpl)
		if ok and type(r) == "string" then return r end
	end
	local r = tpl and tpl:GetAttribute("Rarity")
	if type(r) == "string" then return r end
	local id = tpl and tpl:GetAttribute("ItemId")
	local d = Defs and Defs.Items and id and Defs.Items[id]
	return d and d.ui and d.ui.rarity or "Common"
end
-- can this Tool be copied? -> template, or nil + why
local function copyable(t, maskDef)
	if t:GetAttribute("SOPStarter") then return nil, "starter" end
	local items = SS:FindFirstChild("Items")
	local tpl = items and items:FindFirstChild(t.Name)
	if not (tpl and tpl:IsA("Tool")) then return nil, "notpool" end
	if t.Name == maskDef.tool or tpl:GetAttribute("R11Id") == maskDef.id then return nil, "mask" end
	local id = tpl:GetAttribute("ItemId")
	local d = Defs and Defs.Items and id and Defs.Items[id]
	local r = string.lower(rarityOf(t.Name, tpl))
	if NEVER[id or ""] or (d and (d.moment or (d.lab and d.lab.moment))) or r:find("legend") or r:find("mythic") or r:find("moment") then return nil, "big" end
	return tpl
end
Dx.copyable = copyable
local function counts(t)
	if not t:IsA("Tool") then return false end
	if ItemCap and ItemCap.counts then return ItemCap.counts(t) end
	return not t:GetAttribute("SOPStarter")
end
local function bagOf(m)
	local pl = playerOf(m)
	if pl then return pl:FindFirstChildOfClass("Backpack") or pl:FindFirstChild("Backpack") end
	return BB and BB.get(m, true) or nil
end
local function heldCount(m, except)
	local n = 0
	local pl = playerOf(m)
	local bag = pl and (pl:FindFirstChildOfClass("Backpack") or pl:FindFirstChild("Backpack")) or (BB and BB.get(m, false))
	for _, c in ipairs({ bag, m }) do
		if c then for _, t in ipairs(c:GetChildren()) do if t ~= except and counts(t) and not t:GetAttribute("UsedUp") then n += 1 end end end
	end
	return n
end
Dx.heldCount = heldCount
local function maskEnd(char, why)
	local m = masks[char]
	if not m then return end
	masks[char] = nil
	pcall(function() if char.Parent then char:SetAttribute("R11CopyUntil", nil) end end)
	if why == "time" then
		Dx.stats.refunds += 1
		if char.Parent and m.tool and m.tool.Parent then Lab.setCd(char, m.def.id, 1.0, m.player) end
		fxTo(m.player, "r11dRefuse", "Nothing to copy. You keep the mask!")
	end
	fxAll("r11dMaskEnd", char, why)
end
Dx.maskEnd = maskEnd
function Hn.r11d_mask(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	if masks[char] then softCd(char, def, player, 0.4) return refuse(player, "Your mask is already on!") end
	local L = def.lab
	softCd(char, def, player, 0.6)
	local m = { t0 = gnow(), def = def, tool = tool, player = player, seen = setmetatable({}, { __mode = "k" }), warned = setmetatable({}, { __mode = "k" }) }
	masks[char] = m
	Dx.stats.uses[def.id] = (Dx.stats.uses[def.id] or 0) + 1
	char:SetAttribute("R11CopyUntil", stime() + L.time)
	fxAll("r11dMask", char, L.time, L.range)
	log(("mask on: %s"):format(who(char, player)))
	return true
end
local function giveCopy(char, m, tpl, from)
	local c = tpl:Clone()
	c:SetAttribute("Uses", 1)
	c:SetAttribute("UsedUp", nil)
	c:SetAttribute("R11Rolled", true) -- (the rehaul switch never re-draws it)
	c:SetAttribute("R11Copied", true)
	local bag = bagOf(char)
	if not bag then c:Destroy() return false end
	-- the mask goes, the copy takes its place (one for one: the hold cap 6 is kept)
	if m.tool and m.tool.Parent then Lab.consume(m.tool, m.def, 0) end
	c.Parent = bag
	return true
end
local function maskCopy(char, m, rival, t, tpl)
	if heldCount(char, m.tool) >= ((ItemCap and ItemCap.MAX) or 6) then
		if not m.warned.full then m.warned.full = true fxTo(m.player, "r11dRefuse", "Your bag is full!") end
		return false
	end
	if not giveCopy(char, m, tpl, rival) then return false end
	masks[char] = nil
	Dx.stats.copies += 1
	pcall(function() char:SetAttribute("R11CopyUntil", nil) end)
	fxAll("r11dCopied", char, rival, t.Name)
	fxTo(m.player, "r11dRefuse", "Copied: " .. t.Name .. "!")
	local rp = playerOf(rival)
	if rp then fxTo(rp, "r11dRefuse", "Copycat copied your " .. t.Name .. "!") end
	log(("mask: %s copied %s from %s"):format(char.Name, t.Name, rival.Name))
	return true
end
steps.masks = function(dt)
	for char, m in pairs(masks) do
		if not alive(char) then maskEnd(char, "gone")
		elseif not (m.tool and m.tool.Parent) then maskEnd(char, "lost")
		elseif gnow() - m.t0 >= m.def.lab.time then maskEnd(char, "time")
		else
			local root = char:FindFirstChild("HumanoidRootPart")
			local range = m.def.lab.range
			local done = false
			for _, e in ipairs(CombatUtil.getTargets(char)) do
				if done then break end
				local near = root and (e.root.Position - root.Position).Magnitude <= range
				for _, t in ipairs(e.model:GetChildren()) do
					if t:IsA("Tool") then
						local u, up = t:GetAttribute("Uses"), t:GetAttribute("UsedUp") == true
						local prev = m.seen[t]
						if prev and near and type(u) == "number" and ((type(prev.u) == "number" and u < prev.u) or (up and not prev.up)) then
							local tpl, why = copyable(t, m.def)
							if tpl then
								if maskCopy(char, m, e.model, t, tpl) then done = true break end
							elseif why == "big" and not m.warned[t] then
								m.warned[t] = true
								Dx.stats.tooBig += 1
								fxTo(m.player, "r11dRefuse", t.Name .. " is too big to copy!")
							end
						end
						m.seen[t] = { u = u, up = up }
					end
				end
			end
		end
	end
end

-- ===================== 3. DECOY DUCK =====================
local ducks = {} -- [model] = duck
Dx.ducks = ducks
local function notGreen(c)
	if typeof(c) ~= "Color3" then return GOLD end
	if c.G > c.R * 1.15 and c.G > c.B * 1.15 then return GOLD end
	return c
end
local function coloursOf(char)
	local bc = char:FindFirstChildOfClass("BodyColors")
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	local head = char:FindFirstChild("Head")
	local body = (torso and torso:IsA("BasePart") and torso.Color) or (bc and bc.TorsoColor3) or GOLD
	local hc = (head and head:IsA("BasePart") and head.Color) or (bc and bc.HeadColor3) or PEARL
	return notGreen(body), notGreen(hc)
end
local function buildDuck(at, look, body, head, size)
	local k = size / 5
	local pv = CFrame.lookAt(at, at + look)
	local m = Instance.new("Model")
	m.Name = "R11DDecoyDuck"
	local function part(name, sz, cf, color, mat, refl)
		return mk("Part", { Name = name, Size = sz * k, CFrame = pv * CFrame.new(cf.Position * k) * (cf - cf.Position), Color = color, Material = mat or Enum.Material.SmoothPlastic,
			Reflectance = refl or 0.08, Mesh = Enum.MeshType.Sphere }, m)
	end
	-- Nov 11 item models (RS.ItemModelsNov11 = true): the approved Blender duck mesh, tinted with your shirt colour (its texture lets
	-- MeshPart.Color show through the body). "Body" stays as the invisible PrimaryPart in the same spot, so nothing else changes.
	local flag = RS:FindFirstChild("ItemModelsNov11")
	local lib = SS:FindFirstChild("ItemModelsNov11Lib")
	local src = flag and flag:IsA("BoolValue") and flag.Value and lib and lib:FindFirstChild("DecoyDuckWorld")
	if src and src:IsA("MeshPart") then
		local b = part("Body", Vector3.new(3.4, 2.6, 4.2), CFrame.new(0, 1.35, 0.3), body)
		b.Transparency = 1
		local dm = src:Clone()
		dm.Name = "DuckMesh"
		dm.Anchored = true dm.CanCollide = false dm.CanQuery = false dm.CanTouch = false dm.CastShadow = false
		dm.Size = src.Size * k
		dm.Color = body
		dm.CFrame = pv * CFrame.new(0, dm.Size.Y / 2, 0)
		dm.Parent = m
		m.PrimaryPart = b
		m:SetAttribute("R11D", true)
		m:SetAttribute("N11Mesh", true)
		return m
	end
	local b = part("Body", Vector3.new(3.4, 2.6, 4.2), CFrame.new(0, 1.35, 0.3), body)
	part("Belly", Vector3.new(3.0, 1.8, 3.6), CFrame.new(0, 0.95, 0.2), WHITE)
	part("Tail", Vector3.new(1.2, 1.2, 1.4), CFrame.new(0, 2.25, 2.25) * CFrame.Angles(math.rad(-35), 0, 0), body)
	part("WingL", Vector3.new(0.5, 1.4, 2.4), CFrame.new(-1.65, 1.55, 0.5) * CFrame.Angles(0, 0, math.rad(-12)), WHITE)
	part("WingR", Vector3.new(0.5, 1.4, 2.4), CFrame.new(1.65, 1.55, 0.5) * CFrame.Angles(0, 0, math.rad(12)), WHITE)
	part("Neck", Vector3.new(1.7, 1.2, 1.7), CFrame.new(0, 2.6, -1.0), body)
	part("Head", Vector3.new(2.2, 2.1, 2.2), CFrame.new(0, 3.55, -1.15), head)
	part("Beak", Vector3.new(1.3, 0.55, 1.4), CFrame.new(0, 3.35, -2.35), GOLD, nil, 0.15)
	part("Bow", Vector3.new(1.6, 0.6, 0.55), CFrame.new(0, 2.55, -1.85), NAVY)
	part("BowKnot", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 2.55, -2.05), GOLD)
	part("Shine", Vector3.new(0.5, 0.9, 0.9), CFrame.new(-0.7, 4.05, -1.45), WHITE, Enum.Material.Neon, 0)
	m.PrimaryPart = b
	m:SetAttribute("R11D", true)
	return m
end
local function duckEnd(m, why, by)
	local d = ducks[m]
	if not d then return end
	ducks[m] = nil
	-- bees that were sent at the duck go back to chasing its owner
	local A = _G.SOPItems11A
	if A and type(A.bees) == "table" then
		for bm, b in pairs(A.bees) do
			if b.r11dDuck == m then
				b.r11dDuck = nil
				local back = alive(d.owner) and entry(d.owner) or nil
				if back then b.target = back elseif b.r11dWas then b.target = b.r11dWas end
				b.r11dWas = nil
			end
		end
	end
	local at = m.PrimaryPart and m.PrimaryPart.Position or d.pos
	if why == "bonk" or why == "bee" then Dx.stats.pops += 1 end
	fxAll("r11dDuckPop", m, at, why)
	if m.Parent then m:Destroy() end
end
Dx.duckEnd = duckEnd
function Hn.r11d_duck(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local feet = root.Position - Vector3.new(0, standH(char, root), 0)
	local side = Vector3.new(-look.Z, 0, look.X)
	local spot = nil
	for _, off in ipairs({ look * L.ahead, look * 2.5, side * 3.5, -side * 3.5, -look * 3 }) do
		local q = feet + off
		local pl = N9.pillarUnder(q + Vector3.new(0, 0.5, 0), 0.5)
		if pl and capOf(pl) and pl.center.Y > waterY() + 0.5 then
			local top = pl.center.Y
			if math.abs(top - feet.Y) < 4 then spot = Vector3.new(q.X, top, q.Z) break end
		end
	end
	if not spot then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar to drop it!") end
	spend(char, def, player, tool, 0.3)
	for om, od in pairs(ducks) do if od.owner == char then duckEnd(om, "new") end end -- one duck each
	local body, head = coloursOf(char)
	local m = buildDuck(spot, -look, body, body, L.size) -- (all in your shirt colour; it faces you: it looks like it's standing beside you)
	m:SetAttribute("Decoy", true)
	m:SetAttribute("OwnerName", char.Name)
	m.Parent = placedFolder()
	local att = attachAt(spot)
	-- anyone already standing where it lands isn't bonked until they step out and come back (a duck is never a shove)
	local ignore = setmetatable({}, { __mode = "k" })
	local centre = spot + Vector3.new(0, 1.6 * L.size / 5, 0)
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local v = e.root.Position - centre
		if flat(v).Magnitude <= L.bumpR + 1 and math.abs(v.Y) < 5 then ignore[e.model] = true end
	end
	ducks[m] = { owner = char, def = def, t0 = gnow(), pos = spot, att = att, look = -look, knocker = knocker, ownerId = ownerId, player = player, ignore = ignore }
	fxAll("r11dDuck", m, spot, L.time)
	log(("duck: %s dropped a decoy"):format(who(char, player)))
	return true
end
steps.ducks = function(dt)
	local A = _G.SOPItems11A
	for m, d in pairs(ducks) do
		local L = d.def.lab
		if not m.Parent then ducks[m] = nil continue end
		if gnow() - d.t0 >= L.time then duckEnd(m, "time") continue end
		if not alive(d.owner) then duckEnd(m, "owner") continue end
		-- ride the pillar (Closing Pillars slides it, sinking pillars take it down)
		local p = follow(d.att)
		if d.att and not p then duckEnd(m, "sink") continue end
		if p then
			if p.Y < waterY() + 0.2 then duckEnd(m, "sink") continue end
			if (p - d.pos).Magnitude > 0.01 then
				d.pos = p
				local cur = m.PrimaryPart and m.PrimaryPart.Position
				if cur then
					local want = p + Vector3.new(0, 1.35 * L.size / 5, 0)
					m:PivotTo(m:GetPivot() + (want - cur))
				end
			end
		end
		local centre = d.pos + Vector3.new(0, 1.6 * L.size / 5, 0)
		-- someone bumps into it: POP, and they get bonked back (the trap)
		local bumped = nil
		for _, e in ipairs(CombatUtil.getTargets(d.owner)) do
			local v = e.root.Position - centre
			local inside = flat(v).Magnitude <= L.bumpR and math.abs(v.Y) < 5
			if d.ignore[e.model] then
				if not inside and flat(v).Magnitude > L.bumpR + 1 then d.ignore[e.model] = nil end
			elseif inside and gnow() - d.t0 >= 0.25 then bumped = e break end
		end
		if bumped then
			local away = unitFlat(bumped.root.Position - centre, unitFlat(-d.look))
			duckEnd(m, "bonk", bumped.model)
			if not guarded(bumped.model) then
				if hit(bumped, away, L.power, L.lift, d.knocker, d.ownerId, d.def.id, "duck") then Dx.stats.bonks += 1 end
			end
			continue
		end
		-- helper A's Homing Bees: one that is chasing the duck's owner turns to the duck; at the duck it pops it
		if A and type(A.bees) == "table" then
			for bm, b in pairs(A.bees) do
				if b.r11dDuck == nil and b.target and b.target.model == d.owner and b.owner ~= d.owner and bm.Parent then
					b.r11dWas = b.target
					b.r11dDuck = m
					b.target = { model = d.owner, root = m.PrimaryPart, hum = b.target.hum, player = nil, isBot = true }
					Dx.stats.beeTurns += 1
					fxAll("r11dBeeTurn", bm, m)
				end
				if b.r11dDuck == m and typeof(b.pos) == "Vector3" and (b.pos - centre).Magnitude <= 3.2 then
					A.bees[bm] = nil
					if bm.Parent then bm:Destroy() end
					duckEnd(m, "bee")
					break
				end
			end
		end
	end
end

-- ===================== wiring =====================
for k, f in pairs(Hn) do Lab.HANDLERS[k] = f end
Dx.HANDLERS = Hn
RunService.Heartbeat:Connect(function(dt)
	if stopped() then return end
	dt = math.min(dt, 0.1)
	gt += dt
	for name, f in pairs(steps) do
		local ok, err = pcall(f, dt)
		if not ok then warn("[R11D] step " .. name .. ": " .. tostring(err)) end
	end
end)
local function clearAll()
	for m in pairs(netted) do freeNet(m, "clear") end
	for ch in pairs(masks) do maskEnd(ch, "clear") end
	for m in pairs(ducks) do duckEnd(m, "clear") end
	table.clear(shots) table.clear(netted) table.clear(masks) table.clear(ducks)
	local f = Workspace:FindFirstChild("R11DItems")
	if f then f:ClearAllChildren() end
	fxAll("r11dClear")
end
Dx.clearAll = clearAll
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then clearAll() end
	end)
end
-- a fighter in the water is out: free them, drop their mask, pop their duck
Players.PlayerRemoving:Connect(function(p)
	local ch = p.Character
	if ch then freeNet(ch, "left") maskEnd(ch, "left") for m, d in pairs(ducks) do if d.owner == ch then duckEnd(m, "owner") end end end
end)
log("ready")
return nil
````

## s0220-part-1

Path: `ServerScriptService/PillarItemsB1Server.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `d3c08aea43921342fd4979a7ed5c1a858db8c0311ecc762f5cf4c8d2cda79aeb`.

````lua
local function deferredItemGuardOn()
 local f=game:GetService('ReplicatedStorage'):FindFirstChild('ItemDeferredGuardCandidate')
 return f and f:IsA('BoolValue')and f.Value==true
end
local function deferredItemActorActive(char,root,player)
 if not char or not char.Parent or not root or root.Parent~=char or char:FindFirstChild('HumanoidRootPart')~=root then return false end
 local hum=char:FindFirstChildOfClass('Humanoid')
 if not hum or hum.Health<=0 then return false end
 if player and(not player.Parent or player.Character~=char or player:GetAttribute('InRound')~=true)then return false end
 return true
end
-- PillarItemsB1Server (Tab, Nov 10 2026, SOP Test). The server side of ITEMS BATCH 1 (ReplicatedStorage.ItemSystem.ExtraDefs_Nov10B).
-- the owner, Nov 10: items "aren't enough, they aren't good and they don't fit"; a simple loop that clicks for everyone. 12 new items, each
-- modelled on a proven party-game item, each ONE obvious thing:
--   Pillow          4 soft whacks on whoever is in front (Slap Battles slap)                         push 40 (+10%)
--   Snowballs       3 throws that reach the next pillar (Fortnite / Tower of Luck snowballs)           push 38 (+9%)
--   Boomerang       out and back, bonks anyone it passes both ways (Smash Bros / Mario Kart 8)        push 46 (+10%) each way
--   Squeaky Hammer  one big bonk in front, a miss keeps it (Smash Bros Hammer / Home-Run Bat)          push 60 (+12%)
--   Confetti Popper a cone blast in front of you, 2 pops (Smash Bros Fan / party popper)               push 56 (+12%)
--   Spinner         a bar spins across an aimed pillar for 7 s, jump it or get swept (Fall Guys)       push 44 (+10%)
--   Jack-in-the-Box set it down, the first rival who comes near is sprung up (Smash Motion-Sensor Bomb)push 50 (+11%)
--   Lightning       zaps every other fighter in the round at once (Mario Kart / Smash Lightning)       push 30 (+8%) each
--   Mirror          2 s: a hit on you bounces back and blasts the hitter (Smash Franklin Badge)        reflect 56 (+12%)
--   Metal Box       8 s: hits move you 40% as far, they still add % (Smash Bros Metal Box)             -
--   Super Star      5 s: can't be knocked, faster, anyone you touch is bumped (Mario Kart Super Star)  bump 44 (+10%)
--   Swap            swap places with the rival you aim at (Mario Party Warp Block)                     -
-- Balance rule (his): no batch item knocks a 0% player off a start pillar from the middle (emulator 0% travel <= ~17 studs; the pillar's
-- middle-to-edge is ~25). At ~100% the strong ones do.
-- Every knock goes through _G.SOPItemsNov9.hit -> ItemHandler.pushItem, where the damage-% helper (CombatUtil.dmgHit) multiplies it and
-- adds % (no new knock maths here). The Mirror uses push()'s own parry hook (SOPParryUntil), the Metal Box its knock-resist hook
-- (SOPKnockResist). Plugs into LabItemsServer HANDLERS (ItemHandler's gating runs first: round / GO! / frozen / rate limit). Bots use
-- them too (ExtraDefs_Nov10B bot.use). Effects ride ReplicatedStorage.B1ItemsFX (PillarItemsB1Client). Locked scripts untouched.
-- SWITCH: ReplicatedStorage.ItemsBatch1Nov10 (false = SOPItemsBatch1Switch takes the 12 Tools out of the pool; these handlers then idle).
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
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and N9 and N9.hit and N9.pillars then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then warn("[B1Items] LabItemsServer / Nov9 items not running; batch 1 inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local fxEv = RS:FindFirstChild("B1ItemsFX")
if not fxEv then fxEv = Instance.new("RemoteEvent") fxEv.Name = "B1ItemsFX" fxEv.Parent = RS end
local B1 = { version = 1, stats = { uses = {}, hits = {}, misses = 0, refused = 0, reflects = 0, swaps = 0 } }
_G.SOPItemsB1 = B1
local function now() return os.clock() end
-- ITEM REHAUL Nov 11 switch (ReplicatedStorage.ItemRehaulNov11; false = v1014's items exactly, balance-wise)
local function rh() local v = RS:FindFirstChild("ItemRehaulNov11") return v ~= nil and v.Value == true end
B1.rh = rh
local function fxAll(...) fxEv:FireAllClients(...) end
local function fxTo(p, ...) if p then fxEv:FireClient(p, ...) end end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" end
local function log(s) print("[B1] " .. s) end
local function who(char, player) return player and player.Name or (char and char.Name) or "?" end
local function folder()
	local f = Workspace:FindFirstChild("B1Items")
	if not f then f = Instance.new("Folder") f.Name = "B1Items" f.Parent = Workspace end
	return f
end
local function refuse(player, text)
	B1.stats.refused += 1
	fxTo(player, "b1refuse", text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	if tool and tool.Parent then Lab.consume(tool, def, delay or 0.4) end -- (a tool already gone, e.g. dropped during a wind-up: nothing to spend)
	B1.stats.uses[def.id] = (B1.stats.uses[def.id] or 0) + 1
end
local function softCd(char, def, player, t) Lab.setCd(char, def.id, t or 0.4, player) end
local function hit(e, dir, power, lift, knocker, ownerId, id, kind)
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, kind)
	if ok then B1.stats.hits[id] = (B1.stats.hits[id] or 0) + 1 end
	return ok
end
B1.hit = hit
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
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	prm.FilterDescendantsInstances = ex
	return prm
end
B1.rayExcl = rayExcl
-- whoever is in front: within reach (flat), |dy| < 8, in a wide cone of the aim OR the body's facing; nearest first
local function inFront(char, root, look, reach, dotMin)
	local body = unitFlat(root.CFrame.LookVector, look)
	local e, bd = nil, math.huge
	for _, x in ipairs(CombatUtil.getTargets(char)) do
		local v = x.root.Position - root.Position
		local f = flat(v)
		local dd = f.Magnitude
		local dot = dd > 0.5 and math.max(f.Unit:Dot(look), f.Unit:Dot(body)) or 1
		if dd <= reach and math.abs(v.Y) < 8 and dot >= dotMin and dd < bd then e, bd = x, dd end
	end
	return e
end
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
				if s < bs then
					local r = Workspace:Raycast(origin, v, rayExcl())
					if not r then best, bs = e, s end
				end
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

local Hn = {}
-- ===================== 1. PILLOW (and the shared melee) =====================
local function melee(char, root, def, a, knocker, ownerId, player, tool, kind)
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local e = inFront(char, root, look, L.reach, L.dot or 0.3)
	if not e then
		softCd(char, def, player, L.cooldown or 0.4)
		B1.stats.misses += 1
		fxAll("b1swing", def.id, char, look, nil)
		return true
	end
	local windup = L.windup or 0.06
	fxAll("b1swing", def.id, char, look, e.model)
	-- Nov 11 (code-review finding, reproduced in the emulator): the hit used to land on whoever was in front at the CLICK, wherever they
	-- were at impact (a rival 20 studs away by then still got bonked). Now the swing lands on whoever is ACTUALLY in front when it
	-- connects (same reach + a little slack, same cone), from the swinger's position at that moment; nobody there = a miss.
	-- A miss keeps the item: the use is spent only when the hit really lands.
	if windup <= 0.1 then
		spend(char, def, player, tool, 0.35)
		task.delay(windup, function()
			if not (char.Parent and root.Parent) then return end
			local now2 = inFront(char, root, look, L.reach + 1.5, (L.dot or 0.3) - 0.1) or nil
			local tgt = now2
			if tgt and tgt.root.Parent then
				local to = unitFlat(tgt.root.Position - root.Position, look)
				local hd = (to + look).Magnitude > 0.1 and (to + look).Unit or look
				hit(tgt, hd, L.power, L.lift, knocker, ownerId, def.id, kind)
			else
				B1.stats.misses += 1
			end
		end)
		return true
	end
	softCd(char, def, player, windup + 0.15)
	task.delay(windup, function()
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not (char.Parent and root.Parent and hum and hum.Health > 0) then return end
		-- the swing still points where it was aimed at the click (inFront also accepts the body's facing)
		local aim2 = look
		local tgt = inFront(char, root, aim2, L.reach + 1.5, (L.dot or 0.3) - 0.1)
		if not (tgt and tgt.root.Parent) then
			B1.stats.misses += 1
			softCd(char, def, player, L.cooldown or 0.4)
			fxAll("b1swingMiss", def.id, char, aim2)
			return
		end
		spend(char, def, player, tool, 0.05)
		local to = unitFlat(tgt.root.Position - root.Position, aim2)
		local hd = (to + aim2).Magnitude > 0.1 and (to + aim2).Unit or aim2
		hit(tgt, hd, L.power, L.lift, knocker, ownerId, def.id, kind)
	end)
	return true
end
function Hn.b1_pillow(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	return melee(char, root, def, a, knocker, ownerId, player, tool, "pillow")
end
-- ===================== 4. SQUEAKY HAMMER (a wind-up, then the same melee) =====================
function Hn.b1_hammer(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	return melee(char, root, def, a, knocker, ownerId, player, tool, "hammer")
end

-- ===================== 2. SNOWBALLS / thrown balls =====================
local shotN = 0
-- Only these legacy item flights register here; round reset disconnects before another hit query.
local flightConns={}
local function flightStep(fn)
 local cn
 cn=RunService.Heartbeat:Connect(function(...) if flightConns[cn] then fn(...) end end)
 flightConns[cn]=true
 return {Disconnect=function() flightConns[cn]=nil;cn:Disconnect() end}
end
local function clearFlights()
 for cn in pairs(flightConns) do cn:Disconnect() end
 table.clear(flightConns)
end

local function throwBall(char, root, def, a, knocker, ownerId, onHit)
	local L = def.lab
	local origin, dir, hp = aimOf(char, root, a)
	local aimPt = origin + dir * L.range
	local r = Workspace:Raycast(origin, dir * (L.range + 40), rayExcl())
	if r then aimPt = r.Position end
	local start = hp + unitFlat(dir) * 2
	local v = aimPt - start
	if v.Magnitude < 1 then v = dir end
	local G = L.grav or 30
	local dist = v.Magnitude
	local T = math.max(dist / L.speed, 0.05)
	-- aim so the arc lands on the aim point (gravity compensated), never slower than the base speed
	local vel = v / T + Vector3.new(0, 0.5 * G * T, 0)
	shotN += 1
	local id = shotN
	local maxT = math.min(L.range / L.speed + 0.6, 2.5)
	fxAll("b1ball", def.id, id, char, start, vel, G, maxT)
	local t0 = now()
	local last = start
	local prm = rayExcl()
	local cn
	cn = flightStep(function()
		local t = now() - t0
		local p = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		local seg = p - last
		local wall = seg.Magnitude > 0.01 and Workspace:Raycast(last, seg, prm)
		-- Nov 11 (code-review finding, reproduced): the ball used to count a rival within its radius even when a wall / fort / pillar
		-- stood between them in the same step. Now a rival only counts if the ball gets to them BEFORE any wall on this step, and
		-- nothing solid is between the ball and their body (cover works: hide behind a Pop-Up Fort or a pillar).
		local wallS = 2
		if wall then wallS = (wall.Position - last).Magnitude / math.max(seg.Magnitude, 1e-3) end
		local found, foundS = nil, math.huge
		for _, e in ipairs(CombatUtil.getTargets(char)) do
			local c = e.root.Position
			local ab = seg
			local s = ab.Magnitude > 0.01 and math.clamp((c - last):Dot(ab) / ab:Dot(ab), 0, 1) or 1
			local q = last + ab * s
			if (q - c).Magnitude <= L.radius and s <= wallS and s < foundS then
				local toBody = c - q
				local blocked = toBody.Magnitude > 0.3 and Workspace:Raycast(q, toBody, prm)
				if not blocked then found, foundS = e, s end
			end
		end
		local prevP = last
		last = p
		if found then
			cn:Disconnect()
			fxAll("b1ballEnd", def.id, id, found.root.Position, found.model)
			onHit(found, unitFlat(p - prevP, unitFlat(dir)))
		elseif wall or t >= maxT or p.Y < waterY() - 4 then
			cn:Disconnect()
			B1.stats.misses += 1
			fxAll("b1ballEnd", def.id, id, wall and wall.Position or p, nil)
		end
	end)
end
function Hn.b1_snow(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.35)
	throwBall(char, root, def, a, knocker, ownerId, function(e, d)
		hit(e, d, L.power, L.lift, knocker, ownerId, def.id, "snow")
	end)
	return true
end

-- ===================== 3. BOOMERANG =====================
-- the path (s = t / T in 0..1): straight out along the aim, a curl to one side at the far end, and back the same way to where it was thrown
local function boomPos(start, f, side, out, s)
	local k = math.sin(math.pi * s)
	return start + f * (out * k) + side * (out * 0.18 * k * k)
end
B1.boomPos = boomPos
function Hn.b1_boom(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir, hp = aimOf(char, root, a)
	local f = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local side = Vector3.new(-f.Z, 0, f.X)
	local start = hp + f * 1.5 - Vector3.new(0, 0.6, 0)
	-- a bot aims at its target; it flies a little lower so it meets bodies on the next pillar too
	local dy = math.clamp(dir.Y, -0.35, 0.35) * L.out
	spend(char, def, player, tool, 0.4)
	shotN += 1
	local id = shotN
	fxAll("b1boom", id, char, start, f, side, L.out, L.time, dy)
	local t0 = now()
	local hitOut, hitBack = {}, {}
	local cn
	cn = flightStep(function()
		local t = now() - t0
		local s = math.clamp(t / L.time, 0, 1)
		local p = boomPos(start, f, side, L.out, s) + Vector3.new(0, dy * math.sin(math.pi * s), 0)
		local seen = s < 0.5 and hitOut or hitBack
		for _, e in ipairs(CombatUtil.getTargets(char)) do
			if not seen[e.model] and (e.root.Position - p).Magnitude <= L.radius then
				seen[e.model] = true
				local travel = boomPos(start, f, side, L.out, math.min(s + 0.03, 1)) - boomPos(start, f, side, L.out, s)
				local d = unitFlat(travel, f)
				d = unitFlat(d + unitFlat(e.root.Position - p, d) * 0.6, d)
				hit(e, d, L.power, L.lift, knocker, ownerId, def.id, "boom")
			end
		end
		if s >= 1 or not char.Parent then
			cn:Disconnect()
			fxAll("b1boomEnd", id)
		end
	end)
	return true
end

-- ===================== 5. CONFETTI POPPER =====================
function Hn.b1_popper(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	spend(char, def, player, tool, 0.35)
	fxAll("b1pop", char, root.Position, look, L.range)
	local n = 0
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local v = e.root.Position - root.Position
		local fv = flat(v)
		local dd = fv.Magnitude
		if dd <= L.range and math.abs(v.Y) < 9 and (dd < 2.5 or fv.Unit:Dot(look) >= L.dot) then
			local k = 1 - 0.25 * math.clamp(dd / L.range, 0, 1)
			if hit(e, unitFlat(fv + look * 4, look), L.power * k, L.lift, knocker, ownerId, def.id, "pop") then n += 1 end
		end
	end
	if n == 0 then B1.stats.misses += 1 end
	return true
end

-- ===================== 6. SPINNER =====================
local spinners = {} -- list of { pl = pillar, t0, life, period, a0, owner, char, def, last = {} }
local function spinAngle(s, t) return s.a0 + (t / s.period) * math.pi * 2 end
function Hn.b1_spin(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir = aimOf(char, root, a)
	local under = N9.pillarUnder(root.Position, 2)
	local target
	local r = Workspace:Raycast(origin, dir * (L.range + 40), rayExcl())
	if r then target = N9.pillarUnder(r.Position + Vector3.new(0, 0.5, 0), 3) end
	if not target then target = N9.facingPillar(root.Position, dir, L.range, under) end
	if not target then target = under end
	if not target then softCd(char, def, player, 0.4) return refuse(player, "Aim at a pillar!") end
	for _, s in ipairs(spinners) do
		if s.pl.model == target.model then softCd(char, def, player, 0.4) return refuse(player, "That pillar already has one!") end
	end
	spend(char, def, player, tool, 0.4)
	local s = { pl = target, t0 = now(), life = L.life, period = L.period, a0 = math.random() * math.pi * 2, owner = char, knocker = knocker,
		ownerId = ownerId, def = def, last = setmetatable({}, { __mode = "k" }) }
	-- Nov 11 (code-review finding, reproduced): the sweep used the pillar's centre from the moment it was placed, so on a pillar that
	-- slid (Closing Pillars) or sank it swept empty air. Now it follows the pillar's top part every step (and ends if it goes under).
	local cap = target.model:FindFirstChild("capital_geom") or target.model:FindFirstChild("capital_geom", true)
	if cap and cap:IsA("BasePart") then s.cap = cap s.topOff = target.center - cap.Position end
	table.insert(spinners, s)
	fxAll("b1spin", target.model, target.center, target.r, s.a0, s.period, s.life, Workspace:GetServerTimeNow())
	log("spinner on " .. target.model.Name .. " by " .. who(char, player))
	return true
end
local function stepSpinners()
	if #spinners == 0 then return end
	local t = now()
	local list = nil
	for i = #spinners, 1, -1 do
		local s = spinners[i]
		local age = t - s.t0
		local c0 = s.cap and s.cap.Parent and (s.cap.Position + s.topOff) or s.pl.center
		if age > s.life or not s.pl.model.Parent or c0.Y < waterY() + 0.3 then
			table.remove(spinners, i)
			if age <= s.life then fxAll("b1spinEnd", s.pl.model) end
		else
			list = list or CombatUtil.getTargets(nil)
			local ang = spinAngle(s, age)
			local bar = Vector3.new(math.cos(ang), 0, math.sin(ang))
			local spinDir = Vector3.new(-math.sin(ang), 0, math.cos(ang)) -- which way the bar is moving
			local c, R = c0, s.pl.r
			for _, e in ipairs(list) do
				if e.model ~= s.owner then
					local v = e.root.Position - c
					local fv = flat(v)
					local along = fv:Dot(bar)
					local perp = (fv - bar * along).Magnitude
					local h = v.Y - standH(e.model, e.root)
					-- on this top, against the bar (it is 3 studs tall: a jump clears it), not hit by it in the last 0.8 s
					if math.abs(along) <= R + 0.5 and perp <= 2.2 and h > -2.5 and h < 2.2 and (s.last[e.model] or 0) < t - 0.8 then
						s.last[e.model] = t
						local side = (fv:Dot(spinDir) >= 0) and 1 or -1
						local out = unitFlat(fv, spinDir)
						hit(e, unitFlat(spinDir * side * 1.0 + out * 0.6, out), s.def.lab.power, s.def.lab.lift, s.knocker, s.ownerId, s.def.id, "spin")
					end
				end
			end
		end
	end
end

-- ===================== 7. JACK-IN-THE-BOX =====================
local boxes = {} -- [model] = { at, armAt, untilT, owner, knocker, ownerId, def }
local C = Color3.fromRGB
local function mk(cls, props, parent)
	local p = Instance.new(cls)
	if p:IsA("BasePart") then
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = true
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	end
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end
local function buildBox(at, look)
	local m = Instance.new("Model")
	m.Name = "B1JackBox"
	local cf = CFrame.lookAt(at, at + look)
	local S = 2.6
	mk("Part", { Name = "Box", Size = Vector3.new(S, S, S), CFrame = cf * CFrame.new(0, S / 2, 0), Color = C(255, 255, 255), Material = Enum.Material.SmoothPlastic }, m)
	for i, off in ipairs({ Vector3.new(0, S / 2, -S / 2 - 0.02), Vector3.new(0, S / 2, S / 2 + 0.02) }) do
		mk("Part", { Name = "Stripe" .. i, Size = Vector3.new(S * 0.32, S + 0.04, 0.06), CFrame = cf * CFrame.new(off), Color = C(61, 139, 255), Material = Enum.Material.SmoothPlastic }, m)
	end
	for i, off in ipairs({ Vector3.new(-S / 2 - 0.02, S / 2, 0), Vector3.new(S / 2 + 0.02, S / 2, 0) }) do
		mk("Part", { Name = "Side" .. i, Size = Vector3.new(0.06, S + 0.04, S * 0.32), CFrame = cf * CFrame.new(off), Color = C(255, 77, 109), Material = Enum.Material.SmoothPlastic }, m)
	end
	mk("Part", { Name = "Lid", Size = Vector3.new(S + 0.3, 0.32, S + 0.3), CFrame = cf * CFrame.new(0, S + 0.16, 0), Color = C(245, 183, 59), Material = Enum.Material.SmoothPlastic }, m)
	mk("Part", { Name = "Knob", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = cf * CFrame.new(0, S + 0.55, 0), Color = C(30, 42, 74), Material = Enum.Material.SmoothPlastic }, m)
	mk("Part", { Name = "Crank", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 0.22, 0.22), CFrame = cf * CFrame.new(S / 2 + 0.45, S * 0.55, 0), Color = C(245, 183, 59), Material = Enum.Material.Metal }, m)
	mk("Part", { Name = "CrankKnob", Shape = Enum.PartType.Ball, Size = Vector3.new(0.42, 0.42, 0.42), CFrame = cf * CFrame.new(S / 2 + 0.9, S * 0.55 + 0.3, 0), Color = C(255, 77, 109), Material = Enum.Material.SmoothPlastic }, m)
	m.PrimaryPart = m:FindFirstChild("Box")
	m.Parent = folder()
	return m
end
function Hn.b1_jack(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local prm = rayExcl()
	local spot, under = nil, nil
	for _, k in ipairs({ L.ahead, L.ahead * 0.5, 0 }) do
		local g = Workspace:Raycast(root.Position + look * k + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), prm)
		if g and g.Position.Y > waterY() + 1 and g.Normal.Y > 0.6 then spot, under = g.Position, g.Instance break end
	end
	if not spot then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar to set it!") end
	spend(char, def, player, tool, 0.4)
	local m = buildBox(spot, -look)
	m:SetAttribute("Owner", ownerId)
	boxes[m] = { at = spot, armAt = now() + L.arm, untilT = now() + L.life, owner = char, knocker = knocker, ownerId = ownerId, def = def }
	-- Nov 11 (code-review finding, reproduced): the box stayed where it was set even when its pillar slid (Closing Pillars) or sank.
	-- Now it rides the part it was set on: every step it keeps the same offset from that part; a pillar top that goes under the
	-- water takes the box with it (it is cleared).
	if typeof(under) == "Instance" and under:IsA("BasePart") then
		local b = boxes[m]
		b.anchor = under
		b.anchorCF = under.CFrame
		b.rel = {}
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then b.rel[p] = under.CFrame:ToObjectSpace(p.CFrame) end end
		b.atRel = under.CFrame:PointToObjectSpace(spot)
	end
	fxAll("b1jackSet", m, spot)
	log("jack-in-the-box set by " .. who(char, player))
	return true
end
local function stepBoxes()
	if next(boxes) == nil then return end
	local t = now()
	local list = nil
	for m, b in pairs(boxes) do
		if not m.Parent or t > b.untilT then
			boxes[m] = nil
			if m.Parent then fxAll("b1jackGone", m, b.at) Debris:AddItem(m, 0.3) end
		elseif b.anchor and (not b.anchor.Parent or (b.at.Y < waterY() + 0.3)) then
			-- its pillar is gone or under the water: the box goes too
			boxes[m] = nil
			fxAll("b1jackGone", m, b.at)
			Debris:AddItem(m, 0.3)
		elseif t >= b.armAt or b.anchor then
			if b.anchor then
				local cf = b.anchor.CFrame
				if (cf.Position - b.anchorCF.Position).Magnitude > 0.01 or cf.LookVector:Dot(b.anchorCF.LookVector) < 0.99999 then
					b.anchorCF = cf
					for p, rel in pairs(b.rel) do if p.Parent then p.CFrame = cf:ToWorldSpace(rel) end end
					b.at = cf:PointToWorldSpace(b.atRel)
				end
			end
			if t < b.armAt then continue end
			list = list or CombatUtil.getTargets(nil)
			-- (the box rides its pillar top: if the top moved, the box moves with the part under it)
			local box = m:FindFirstChild("Box")
			local at = b.at or (box and (box.Position - Vector3.new(0, box.Size.Y / 2, 0)))
			local victim = nil
			for _, e in ipairs(list) do
				if e.model ~= b.owner then
					local v = e.root.Position - at
					if flat(v).Magnitude <= b.def.lab.trigger and v.Y > -3 and v.Y < 9 then victim = e break end
				end
			end
			if victim then
				boxes[m] = nil
				fxAll("b1jackPop", m, at, victim.model)
				local d = unitFlat(victim.root.Position - at, unitFlat(victim.root.CFrame.LookVector))
				task.delay(0.12, function()
					if victim.root.Parent then hit(victim, d, b.def.lab.power, b.def.lab.lift, b.knocker, b.ownerId, b.def.id, "jack") end
				end)
				Debris:AddItem(m, 1.2)
			end
		end
	end
end

-- ===================== 8. LIGHTNING =====================
function Hn.b1_bolt(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local list = {}
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		if (e.root.Position - root.Position).Magnitude <= L.range then table.insert(list, e) end
	end
	if #list == 0 then softCd(char, def, player, 0.4) return refuse(player, "Nobody to zap!") end
	spend(char, def, player, tool, 0.4)
	local models = {}
	for _, e in ipairs(list) do table.insert(models, e.model) end
	-- Nov 11 rework (readable counterplay): a longer warning ring under everyone (0.55 -> 0.95 s, "JUMP!" over your own head),
	-- and anyone in the AIR when it strikes dodges it. Mario Kart's lightning with a Smash-style dodge.
	local dly = rh() and 0.95 or L.delay
	fxAll("b1boltWarn", char, models, dly, rh())
	local from = root.Position
	task.delay(dly, function()
		local hitM = {}
		for _, e in ipairs(list) do
			if e.root.Parent and e.hum.Health > 0 then
				local air = false
				if rh() then
					pcall(function() air = e.hum.FloorMaterial == Enum.Material.Air end)
					if air then pcall(function() if e.hum:GetState() == Enum.HumanoidStateType.Seated then air = false end end) end
				end
				if air then
					fxAll("b1boltDodge", e.model)
				else
					local d = unitFlat(e.root.Position - from, Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit)
					hit(e, d, L.power, L.lift, knocker, ownerId, def.id, "bolt")
					table.insert(hitM, e.model)
				end
			end
		end
		fxAll("b1bolt", char, rh() and hitM or models)
	end)
	log(("lightning by %s: %d zapped"):format(who(char, player), #list))
	return true
end

-- ===================== 9. MIRROR (push()'s parry hook: the hit is cancelled and the hitter is blasted away) =====================
local mirrorTok = setmetatable({}, { __mode = "k" })
local mirrorInfo = setmetatable({}, { __mode = "k" })
function Hn.b1_mirror(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	if (char:GetAttribute("SOPParryUntil") or 0) > now() then softCd(char, def, player, 0.4) return refuse(player, "Already up!") end
	spend(char, def, player, tool, 0.4)
	local token = {}
	mirrorTok[char] = token
	-- push()'s own blow-back is set to nothing; the Mirror's onParry below does the real bounce through N9.hit (the damage % helper),
	-- so the hitter gets the % and the Pow like any item hit
	char:SetAttribute("SOPParryKnock", 0)
	char:SetAttribute("SOPParryLift", 0)
	char:SetAttribute("SOPParryUntil", now() + L.time)
	char:SetAttribute("B1MirrorUntil", now() + L.time)
	mirrorInfo[char] = { knock = L.knock, lift = L.lift, knocker = knocker, ownerId = ownerId, id = def.id }
	fxAll("b1mirror", char, L.time)
	task.delay(L.time + 0.05, function()
		if mirrorTok[char] == token and char.Parent then
			char:SetAttribute("SOPParryUntil", nil)
			char:SetAttribute("B1MirrorUntil", nil)
			mirrorTok[char] = nil
			mirrorInfo[char] = nil
		end
	end)
	return true
end
-- ItemHandler calls ih.onParry(model, attacker, attackerPos) on every parried hit; LabItemsServer installs Lab.onParry there (Wind
-- Sword's effect). A Mirror parry gets the Mirror's effect instead; everything else goes on to the original.
task.spawn(function()
	for _ = 1, 3000 do
		local ih = _G.SOPItemHandler
		local prevFn = ih and ih.onParry
		if prevFn and not (B1.parryWrap and prevFn == B1.parryWrap) then
			B1.parryWrap = function(model, attacker, attackerPos)
				if typeof(model) == "Instance" and (model:GetAttribute("B1MirrorUntil") or 0) > now() then
					if B1._reflecting then return end -- two Mirrors facing each other: one bounce, no ping-pong
					B1.stats.reflects += 1
					local r = model:FindFirstChild("HumanoidRootPart")
					fxAll("b1reflect", model, r and r.Position or attackerPos, attacker, attackerPos)
					local mi = mirrorInfo[model]
					local kr = typeof(attacker) == "Instance" and attacker:IsA("Model") and attacker ~= model and attacker:FindFirstChild("HumanoidRootPart")
					if mi and kr and r then
						local away = flat(kr.Position - r.Position)
						if away.Magnitude < 0.1 then away = flat(-r.CFrame.LookVector) end
						if away.Magnitude < 0.1 then away = Vector3.new(1, 0, 0) end
						B1._reflecting = true
						pcall(hit, { model = attacker, root = kr, hum = attacker:FindFirstChildOfClass("Humanoid") }, away.Unit, mi.knock, mi.lift, mi.knocker, mi.ownerId, mi.id, "mirror")
						B1._reflecting = false
					end
					return
				end
				return prevFn(model, attacker, attackerPos)
			end
			ih.onParry = B1.parryWrap
			return
		end
		task.wait(0.2)
	end
end)

-- ===================== 10. METAL BOX (push()'s knock-resist hook) =====================
local metalTok = setmetatable({}, { __mode = "k" })
function Hn.b1_metal(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.4)
	local token = {}
	metalTok[char] = token
	char:SetAttribute("SOPKnockResist", L.resist)
	char:SetAttribute("SOPKnockResistUntil", now() + L.time)
	char:SetAttribute("B1MetalUntil", Workspace:GetServerTimeNow() + L.time)
	fxAll("b1metal", char, L.time)
	task.delay(L.time + 0.05, function()
		if metalTok[char] == token and char.Parent then
			char:SetAttribute("SOPKnockResist", nil)
			char:SetAttribute("SOPKnockResistUntil", nil)
			char:SetAttribute("B1MetalUntil", nil)
			metalTok[char] = nil
		end
	end)
	return true
end

-- ===================== 11. SUPER STAR =====================
local starTok = setmetatable({}, { __mode = "k" })
local stars = {} -- [char] = { untilT, knocker, ownerId, def, last = {} }
function Hn.b1_star(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.4)
	local ff = nil
	pcall(function() ff = CombatUtil.addShield(char, L.time) end)
	ff = char:FindFirstChild(CombatUtil.SHIELD_NAME)
	if ff and ff:IsA("ForceField") then ff.Visible = false ff:SetAttribute("B1Star", true) end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		-- no duration on the mod itself: the Star takes its own speed back (only if no newer Star is on), so a fighter who is gone
		-- by then is just skipped
		local tok = {}
		starTok[char] = tok
		pcall(CombatUtil.setMod, hum, "b1_star", { mult = L.speed }, nil)
		task.delay(L.time, function()
			if starTok[char] == tok then starTok[char] = nil pcall(CombatUtil.clearMod, hum, "b1_star") end
		end)
	end
	stars[char] = { untilT = now() + L.time, knocker = knocker, ownerId = ownerId, def = def, last = setmetatable({}, { __mode = "k" }) }
	char:SetAttribute("B1StarUntil", Workspace:GetServerTimeNow() + L.time)
	fxAll("b1star", char, L.time)
	task.delay(L.time + 0.05, function() if char.Parent and stars[char] == nil then char:SetAttribute("B1StarUntil", nil) end end)
	return true
end
local function stepStars()
	if next(stars) == nil then return end
	local t = now()
	local list = nil
	for ch, s in pairs(stars) do
		local r = ch:FindFirstChild("HumanoidRootPart")
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if not (r and ch.Parent and hum and hum.Health > 0) or t > s.untilT then
			stars[ch] = nil
			pcall(function() ch:SetAttribute("B1StarUntil", nil) end)
		else
			list = list or CombatUtil.getTargets(nil)
			local L = s.def.lab
			for _, e in ipairs(list) do
				if e.model ~= ch and (s.last[e.model] or 0) < t - L.again then
					local v = e.root.Position - r.Position
					if flat(v).Magnitude <= L.radius and math.abs(v.Y) < 6 then
						s.last[e.model] = t
						hit(e, unitFlat(v, unitFlat(r.CFrame.LookVector)), L.power, L.lift, s.knocker, s.ownerId, s.def.id, "star")
					end
				end
			end
		end
	end
end

-- ===================== 12. SWAP =====================
local SwapRule = require(RS:WaitForChild("ItemSystem"):WaitForChild("B1SwapRule"))
B1.SwapRule = SwapRule
function Hn.b1_swap(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local origin, dir = aimOf(char, root, a)
	-- Nov 11 (code-review finding, reproduced): the holder's preview used a looser rule than this server check. Both now use ONE
	-- rule (RS.ItemSystem.B1SwapRule): range, line of sight, shield, water. The ring you see is who you get.
	local prm = rayExcl()
	local list = CombatUtil.getTargets(char)
	local e, why, cand = SwapRule.pick(origin, dir, L.range, { list = list, assist = isBot and 0.12 or 0.06, waterY = waterY(), myY = root.Position.Y,
		raycast = function(o, v) return Workspace:Raycast(o, v, prm) end })
	if not e then
		softCd(char, def, player, 0.4)
		if why == "shielded" and cand then
			fxAll("b1swapBlock", cand.model, cand.root.Position)
			return refuse(player, "They're shielded!")
		elseif why == "water" then
			return refuse(player, "Not over the water!")
		end
		B1.stats.misses += 1
		fxAll("b1swapMiss", char, origin, dir)
		return refuse(player, "Aim at a player!")
	end
	e = { model = e.model, root = e.root, hum = e.model:FindFirstChildOfClass("Humanoid") }
	spend(char, def, player, tool, 0.3)
	local myFeet = root.Position - Vector3.new(0, standH(char, root), 0)
	local theirFeet = e.root.Position - Vector3.new(0, standH(e.model, e.root), 0)
	fxAll("b1swapGo", char, e.model, root.Position, e.root.Position)
 local deferredSwapTargetPlayer=Players:GetPlayerFromCharacter(e.model)
	task.delay(0.12, function()
  if deferredItemGuardOn()then
   local otherPlayer=deferredSwapTargetPlayer
   if not deferredItemActorActive(char,root,player)or not deferredItemActorActive(e.model,e.root,otherPlayer)then return end
  elseif not(root.Parent and e.root.Parent)then return end
		local myLook = unitFlat(root.CFrame.LookVector)
		local thLook = unitFlat(e.root.CFrame.LookVector)
		local myTo = theirFeet + Vector3.new(0, standH(char, root) + 0.2, 0)
		local thTo = myFeet + Vector3.new(0, standH(e.model, e.root) + 0.2, 0)
		pcall(function() root.CFrame = CFrame.lookAt(myTo, myTo + myLook) root.AssemblyLinearVelocity = Vector3.zero end)
		pcall(function() e.root.CFrame = CFrame.lookAt(thTo, thTo + thLook) e.root.AssemblyLinearVelocity = Vector3.zero end)
		char:SetAttribute("LastTeleport", os.clock())
		e.model:SetAttribute("LastTeleport", os.clock())
		-- they fall off your edge: you get the knockout
		if KnockTag and knocker then pcall(function() KnockTag:tag(e.model, knocker) end) end
		B1.stats.swaps += 1
		fxAll("b1swapped", char, e.model, myTo, thTo)
	end)
	return true
end

for k, fn in pairs(Hn) do
	Lab.HANDLERS[k] = function(...)
		local ok, res = pcall(fn, ...)
		if not ok then warn("[B1] " .. k .. ": " .. tostring(res)) return false end
		return res
	end
end
B1.HANDLERS = Hn
B1.spinners, B1.boxes, B1.stars = spinners, boxes, stars
RunService.Heartbeat:Connect(function()
	local ok, err = pcall(stepSpinners)
	if not ok then warn("[B1] spinners: " .. tostring(err)) end
	ok, err = pcall(stepBoxes)
	if not ok then warn("[B1] boxes: " .. tostring(err)) end
	ok, err = pcall(stepStars)
	if not ok then warn("[B1] stars: " .. tostring(err)) end
end)
-- a new round: clear left-over boxes / spinners / stars
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then
            clearFlights()
			local f = Workspace:FindFirstChild("B1Items")
			if f then f:ClearAllChildren() end
			table.clear(boxes)
			table.clear(spinners)
			table.clear(stars)
			fxAll("b1clear")
		end
	end)
end
log("ready")
return nil
````

## s0221-part-1

Path: `ServerScriptService/PillarItemsNov12Server.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `7ce5c0774173189fcd1acdb9ce31c56d239e0e615039faba95e172962b6522a9`.

````lua
local function boundedItemTurn(heading,want,maxRadians)
 local RS=game:GetService('ReplicatedStorage')
 local flag=RS:FindFirstChild('ItemSteeringCandidate')
 if not(flag and flag:IsA('BoolValue')and flag.Value==true)then return nil end
 local is=RS:FindFirstChild('ItemSystem');local mod=is and is:FindFirstChild('ItemSteeringCandidate')
 if not mod then return nil end
 local ok,M=pcall(require,mod)
 if not(ok and type(M)=='table'and type(M.turn)=='function')then return nil end
 local worked,v=pcall(M.turn,heading,want,maxRadians)
 if worked and typeof(v)=='Vector3'and v.X==v.X and v.Y==v.Y and v.Z==v.Z and v.Magnitude>.5 and v.Magnitude<1.5 then return v end
 return nil
end
local function prelaunchDevToolsOn()
 local f=game:GetService("ReplicatedStorage"):FindFirstChild("PrelaunchDevToolsNov13")
 return f and f:IsA("BoolValue")and f.Value==true
end
-- PillarItemsNov12Server (Tab, Nov 12 2026 overnight, SOP Test, helper NEW-D). The server side of ReplicatedStorage.ItemSystem.ExtraDefs_Nov12:
-- two NEW player choices for the pillars (the owner's brief: "Fortnite battle rockets ... Minecraft Ender Pearl ... prefer a useful new player
-- choice over five items that do the same thing in different colors"):
--   Warp Pearl   THROW it on a real gravity arc (the same throw maths as the other thrown items). The first pillar top it touches is where
--                you blink to, with a small arrival pop that bumps anyone within 5.5 studs. It works while you are FALLING after a knock,
--                so a good throw is a clutch save. Water / off the map / a wall = it fizzles and you stay where you are (never into water).
--                It just clips a pillar's side near the top? You land on that edge (a ledge save). 2 pearls.
--   Rocket Ride  hop ON a firework from a pillar top and STEER it (move stick / WASD) for 2.6 s of flat flight. Ram a rival: they get a big
--                knock, you bounce off. Jump to hop off (a short glide). Fuel runs out over water = you fall. Can't be lit in mid-air,
--                so the pearl stays THE recovery item. 1 rocket.
-- Every knock goes through _G.SOPItemsNov9.hit -> ItemHandler.pushItem (the damage % helper, the OG Shield's front barrier, Metal Box ...).
-- The rider's own client flies its body (like N9.fly / Big Gust); this server owns the ride's clock, the crash hits and the end.
-- Bots: a bot holding a Warp Pearl throws it at the nearest pillar top when it is knocked off (and toward rivals otherwise); bots ride rockets
-- at a rival (the server flies them). Effects ride ReplicatedStorage.N12ItemsFX; the rider talks back on ReplicatedStorage.N12ItemsAct.
-- SWITCH: ReplicatedStorage.NewItemsNov12 (BoolValue). false = both items do nothing and their Tools move out of ServerStorage.Items into
-- ServerStorage.NewItemsNov12_Off (true moves them back). No existing script is edited.
local task = (function() local ok, Wc = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(Wc) == "table" and Wc.task or task end)()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local sw = RS:FindFirstChild("NewItemsNov12") or RS:WaitForChild("NewItemsNov12", 10)
local function on() return sw ~= nil and sw:IsA("BoolValue") and sw.Value == true end
-- the switch moves the Tools in and out of the pool
local function offFolder()
	local f = SS:FindFirstChild("NewItemsNov12_Off")
	if not f then f = Instance.new("Folder") f.Name = "NewItemsNov12_Off" f.Parent = SS end
	return f
end
local function applySwitch()
	local items = SS:FindFirstChild("Items")
	if not items then return end
	if on() then
		for _, t in ipairs(offFolder():GetChildren()) do if t:IsA("Tool") then t.Parent = items end end
	else
		for _, t in ipairs(items:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("NewItemsNov12") == true then t.Parent = offFolder() end end
	end
end
pcall(applySwitch)
if sw then sw:GetPropertyChangedSignal("Value"):Connect(function() pcall(applySwitch) end) end

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and N9 and N9.hit then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then warn("[N12] LabItemsServer / Nov9 items not running; Nov 12 items inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local Sh = require(RS:WaitForChild("R11CShared"))
local WC = nil
pcall(function() WC = require(SSS:WaitForChild("SOPWorldClock", 5)) end)
local BB = nil
pcall(function() BB = require(SSS:WaitForChild("BotBackpack", 5)) end)
local Defs = nil
pcall(function() Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs", 10)) end)

local fxEv = RS:FindFirstChild("N12ItemsFX")
if not fxEv then fxEv = Instance.new("RemoteEvent") fxEv.Name = "N12ItemsFX" fxEv.Parent = RS end
local actEv = RS:FindFirstChild("N12ItemsAct")
if not actEv then actEv = Instance.new("RemoteEvent") actEv.Name = "N12ItemsAct" actEv.Parent = RS end
local N12 = { version = 1, stats = { uses = {}, hits = {}, lands = 0, ledges = 0, fizzles = 0, rides = 0, crashes = 0, walls = 0, botSaves = 0, refused = 0 } }
_G.SOPItemsNov12 = N12
local function now() return os.clock() end
local function fxAll(...) fxEv:FireAllClients(...) end
local function fxTo(p, ...) if p then fxEv:FireClient(p, ...) end end
local flat = Sh.flat
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" end
local function log(s) if prelaunchDevToolsOn()then if N12 and N12.autoOn then warn("[N12] " .. s)else print("[N12] " .. s)end end end
local function who(char, player) return player and player.Name or (char and char.Name) or "?" end
local function stopped() return WC ~= nil and WC.stopped and WC.stopped() end
local function refuse(player, text)
	N12.stats.refused += 1
	if N12.autoOn then warn("[N12] refused: " .. tostring(text)) end
	fxTo(player, "n12refuse", text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, delay or 0.4)
	N12.stats.uses[def.id] = (N12.stats.uses[def.id] or 0) + 1
end
local function softCd(char, def, player, t) Lab.setCd(char, def.id, t or 0.4, player) end
local function hit(e, dir, power, lift, knocker, ownerId, id, kind)
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, kind)
	if ok then N12.stats.hits[id] = (N12.stats.hits[id] or 0) + 1 end
	return ok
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
local function rayExcl()
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11CItems", "N12Items" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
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
local function busy(char)
	if char:GetAttribute("LabBubbled") then return "Bubbled!" end
	if char:GetAttribute("CTornadoCaught") then return "Not now!" end
	if (char:GetAttribute("SOPChainUntil") or 0) > now() then return "Too heavy!" end
	return nil
end

-- ===================== pillars (square tops, in the capital's own frame) =====================
local pc, pcT = nil, -1
local function pillars()
	if pc and now() - pcT < 0.25 then return pc end
	local all = Sh.pillarsFrom(Workspace:FindFirstChild("Arena"))
	local wy, out = waterY(), {}
	for _, p in ipairs(all) do if p.cap.Parent and p.center.Y > wy + 1 then table.insert(out, p) end end
	pc, pcT = out, now()
	return out
end
local function pillarAt(pos, slack)
	local best, by = nil, -math.huge
	for _, p in ipairs(pillars()) do
		if Sh.onTop(p, pos, slack or 0) and p.center.Y > by then best, by = p, p.center.Y end
	end
	return best
end
-- a point on the top of pillar p, pulled `inset` studs inside its edge (square top, the cap's frame)
local function insideTop(p, pos, inset)
	local ccf = p.cap.CFrame * CFrame.new(0, p.cap.Size.Y / 2, 0)
	local lp = ccf:PointToObjectSpace(pos)
	local lim = math.max(p.half - inset, 0.5)
	return (ccf * CFrame.new(math.clamp(lp.X, -lim, lim), 0, math.clamp(lp.Z, -lim, lim))).Position
end
-- a clip on a pillar's side close under its top: the nearest spot on that top (the "ledge save")
local function ledgeOf(at, snapH)
	for _, p in ipairs(pillars()) do
		local ccf = p.cap.CFrame * CFrame.new(0, p.cap.Size.Y / 2, 0)
		local lp = ccf:PointToObjectSpace(at)
		if lp.Y <= 0.2 and lp.Y >= -snapH and math.abs(lp.X) <= p.half + 1.2 and math.abs(lp.Z) <= p.half + 1.2 then
			return insideTop(p, at, 1.6), p
		end
	end
	return nil
end

-- the same teleport the Blink Crystal uses (a server CFrame on the root replicates; the owner's client also snaps, below)
local function teleport(char, root, feet, face)
	local dest = feet + Vector3.new(0, standH(char, root) + 0.05, 0)
	face = unitFlat(face or root.CFrame.LookVector, unitFlat(root.CFrame.LookVector))
	for _, nm in ipairs({ "SOPItemKnock", "LabLeapBV", "N9Fly", "N12Ride", "N12RideGyro" }) do local o = root:FindFirstChild(nm) if o then o:Destroy() end end
	root.CFrame = CFrame.lookAt(dest, dest + face)
	pcall(function() root.AssemblyLinearVelocity = Vector3.zero root.AssemblyAngularVelocity = Vector3.zero end)
	return dest
end

local function ownerActive(char, player)
	if not alive(char) then return false end
	if player then
		return player.Parent == Players and player.Character == char and player:GetAttribute("InRound") == true
	end
	return true
end
-- ===================== 1. WARP PEARL =====================
local shots, shotN = {}, 0
local function throwPearl(char, root, def, origin, dir, hp, knocker, ownerId, player)
	local L = def.lab
	local aimPt = origin + dir * L.range
	local r = Workspace:Raycast(origin, dir * (L.range + 40), rayExcl())
	if r then aimPt = r.Position end
	local start = hp + unitFlat(dir) * 1.5
	local v = aimPt - start
	if v.Magnitude > L.range then v = v.Unit * L.range end
	if v.Magnitude < 1 then v = unitFlat(dir) * 4 end
	local G = L.grav
	local T = math.max(v.Magnitude / L.speed, 0.22)
	local vel = v / T + Vector3.new(0, 0.5 * G * T, 0)
	shotN += 1
	local s = { start = start, vel = vel, G = G, t = 0, maxT = math.min(T + 1.4, 3.2), last = start, def = def, owner = char, player = player,
		knocker = knocker, ownerId = ownerId, id = shotN, face = unitFlat(v, unitFlat(root.CFrame.LookVector)) }
	table.insert(shots, s)
	fxAll("n12pearl", shotN, char, start, vel, G, s.maxT)
	return s
end
N12.throwPearl = throwPearl
local Hn = {}
function Hn.n12_pearl(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not on() then return false end
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local b = busy(char)
	if b then softCd(char, def, player, 0.4) return refuse(player, b) end
	local origin, dir, hp = aimOf(char, root, a)
	spend(char, def, player, tool, 0.3)
	throwPearl(char, root, def, origin, dir, hp, knocker, ownerId, player)
	log("pearl thrown by " .. who(char, player) .. (char:FindFirstChildOfClass("Humanoid").FloorMaterial == Enum.Material.Air and " (in the air)" or ""))
	return true
end
local function arrive(s, feet, p, ledge)
	local char = s.owner
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local from = root.Position
	local dest = teleport(char, root, feet, s.face)
 if s.player then
  local guard=RS:FindFirstChild('ItemDeferredGuardCandidate')
  if guard and guard:IsA('BoolValue')and guard.Value==true then fxTo(s.player,'n12tp',dest,s.face,char,true)
  else fxTo(s.player,'n12tp',dest,s.face)end
 end
	N12.stats.lands += 1
	if ledge then N12.stats.ledges += 1 end
	local L = s.def.lab
	-- the arrival pop: a small bump for anyone standing right where you land (through the game's own push)
	local pops = 0
	local list = CombatUtil.getTargets(nil)
	for _, e in ipairs(list) do
		if e.model ~= char and e.root then
			local v = e.root.Position - dest
			if v.Magnitude <= L.pop and math.abs(v.Y) < 5 then
				if hit(e, unitFlat(v, s.face), L.power, L.lift, s.knocker, s.ownerId, s.def.id, "pop") then pops += 1 end
			end
		end
	end
	fxAll("n12pearlEnd", s.id, char, feet, true, from, dest, ledge == true, pops)
	log("pearl " .. (ledge and "ledge-landed " or "landed ") .. who(char, s.player) .. " pops " .. pops)
end
local function stepShots(dt)
	for i = #shots, 1, -1 do
		local s = shots[i]
		if not ownerActive(s.owner, s.player) then
			table.remove(shots, i)
			fxAll("n12pearlEnd", s.id, s.owner, s.last, false)
			continue
		end
		s.t += dt
		local t = s.t
		local p = s.start + s.vel * t - Vector3.new(0, 0.5 * s.G * t * t, 0)
		local seg = p - s.last
		local g = seg.Magnitude > 0.01 and Workspace:Raycast(s.last, seg, rayExcl())
		s.last = p
		local done, at, land, ledge, pl = false, nil, nil, false, nil
		if g then
			done, at = true, g.Position
			if g.Normal.Y > 0.6 then
				pl = pillarAt(g.Position + Vector3.new(0, 0.5, 0), 0.6)
				if pl then land = insideTop(pl, g.Position, 1.2) end
			end
			if not land then
				local lt, lp = ledgeOf(g.Position, s.def.lab.snap or 4)
				if lt then land, ledge, pl = lt, true, lp end
			end
		elseif t >= s.maxT or p.Y < waterY() - 1 then
			done, at = true, p
		end
		if done then
			table.remove(shots, i)
			if land and alive(s.owner) and (s.owner:GetAttribute("LabBubbled") ~= true) then
				arrive(s, land, pl, ledge)
			else
				N12.stats.fizzles += 1
				fxAll("n12pearlEnd", s.id, s.owner, at, false)
				log("pearl fizzled (" .. (g and "no pillar top" or "water / sky") .. ") " .. who(s.owner, s.player))
			end
		end
	end
end
-- bots: a knocked-off bot holding a Warp Pearl throws it at the nearest pillar top it can still reach (its "up-B")
local function botPearlTool(m)
	for _, holder in ipairs({ m, BB and BB.get and BB.get(m, false) or nil }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("ItemId") == "N12_WarpPearl" and not t:GetAttribute("UsedUp") then return t end
			end
		end
	end
	return nil
end
local botT = 0
local function stepBots(dt)
	botT += dt
	if botT < 0.12 then return end
	botT = 0
	local bots = Workspace:FindFirstChild("Bots")
	if not bots or not Defs then return end
	local def = Defs.Items and Defs.Items.N12_WarpPearl
	if not def then return end
	for _, m in ipairs(bots:GetChildren()) do
		local hum = m:IsA("Model") and m:FindFirstChildOfClass("Humanoid")
		local root = m:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 and hum.FloorMaterial == Enum.Material.Air and root.AssemblyLinearVelocity.Y < -8 and not Lab.onCd(m, def.id) then
			local under = Workspace:Raycast(root.Position, Vector3.new(0, -40, 0), rayExcl())
			local overTop = under and under.Normal.Y > 0.6 and pillarAt(under.Position + Vector3.new(0, 0.5, 0), 0) ~= nil
			if not overTop then
				local tool = botPearlTool(m)
				if tool then
					-- nearest pillar top in throw reach, not much higher than the bot
					local best, bd = nil, math.huge
					for _, p in ipairs(pillars()) do
						local d = flat(p.center - root.Position).Magnitude
						if d < def.lab.range * 0.85 and p.center.Y < root.Position.Y + 14 and d < bd then best, bd = p, d end
					end
					if best then
						local tgt = insideTop(best, best.center + unitFlat(root.Position - best.center, unitFlat(root.CFrame.LookVector)) * 2, 2)
						local hp = root.Position + Vector3.new(0, 1.5, 0)
						Lab.setCd(m, def.id, def.lab.cooldown or 0.9, nil)
						Lab.consume(tool, def, 0.3)
						N12.stats.uses[def.id] = (N12.stats.uses[def.id] or 0) + 1
						N12.stats.botSaves += 1
						throwPearl(m, root, def, hp, (tgt - hp).Unit, hp, m, nil, nil)
						log("bot recovery pearl " .. m.Name)
					end
				end
			end
		end
	end
end

-- ===================== 2. ROCKET RIDE =====================
local rides = {} -- [char] = ride
N12.rides = rides
local endRide
local function grounded(char, root)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and hum.FloorMaterial ~= Enum.Material.Air then return true end
	local g = Workspace:Raycast(root.Position, Vector3.new(0, -(standH(char, root) + 1.2), 0), rayExcl())
	return g ~= nil
end
function Hn.n12_ride(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local function dbg(w) if N12.autoOn and player then warn("[N12] ride refused for " .. player.Name .. ": " .. w) end end
	if not on() then dbg("switch off") return false end
	if not isUse(a) then dbg("phase " .. tostring(a.phase)) return false end
	if Lab.onCd(char, def.id) then dbg("cooldown") return false end
	if rides[char] then dbg("already riding") return false end
	local b = busy(char)
	if b then softCd(char, def, player, 0.4) return refuse(player, b) end
	if not grounded(char, root) then softCd(char, def, player, 0.3) return refuse(player, "Light it on a pillar!") end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local heading = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	spend(char, def, player, tool, 0.15)
	local r = { char = char, player = player, def = def, t0 = now(), dur = L.time, heading = heading, knocker = knocker, ownerId = ownerId, bot = isBot, done = false, y0 = root.Position.Y }
	rides[char] = r
	char:SetAttribute("N12Riding", true)
	N12.stats.rides += 1
	fxAll("n12rideStart", char, L.time, heading)
	if isBot then
		local bv = Instance.new("BodyVelocity") bv.Name = "N12Ride" bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 1e4 bv.Velocity = heading * L.speed bv.Parent = root
		local bg = Instance.new("BodyGyro") bg.Name = "N12RideGyro" bg.MaxTorque = Vector3.new(4e5, 4e5, 4e5) bg.P = 2e4 bg.D = 500 bg.CFrame = CFrame.lookAt(root.Position, root.Position + heading) bg.Parent = root
		r.bv, r.bg = bv, bg
		pcall(function() char:FindFirstChildOfClass("Humanoid").PlatformStand = true end)
	end
	log("rocket ride by " .. who(char, player))
	return true
end
endRide = function(char, why, victim)
	local r = rides[char]
	if not r or r.done then return end
	r.done = true
	rides[char] = nil
	if char.Parent then char:SetAttribute("N12Riding", nil) end
	local root = char:FindFirstChild("HumanoidRootPart")
	local pos = root and root.Position or Vector3.zero
	local back = -r.heading
	if r.bot then
		if r.bv then r.bv:Destroy() end
		if r.bg then r.bg:Destroy() end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then pcall(function() hum.PlatformStand = false hum:ChangeState(Enum.HumanoidStateType.Freefall) end) end
		if root and (why == "crash" or why == "wall" or why == "fuel" or why == "jump") then
			local v = (why == "crash" or why == "wall") and (back * 14 + Vector3.new(0, 24, 0)) or (r.heading * r.def.lab.speed * 0.5 + Vector3.new(0, 10, 0))
			pcall(function() root.AssemblyLinearVelocity = v end)
		end
	end
	fxTo(r.player, "n12rideOff", why, back)
	fxAll("n12rideEnd", char, why, pos, victim)
	if why == "crash" then N12.stats.crashes += 1 elseif why == "wall" then N12.stats.walls += 1 end
	log("ride end " .. who(char, r.player) .. " " .. tostring(why))
end
N12.endRide = endRide
local function nearestRival(char, pos)
	local best, bd = nil, math.huge
	for _, e in ipairs(CombatUtil.getTargets(nil)) do
		if e.model ~= char and e.root then
			local d = (e.root.Position - pos).Magnitude
			if d < bd then best, bd = e, d end
		end
	end
	return best
end
local function stepRides(dt, frozen)
	for char, r in pairs(rides) do
		local root = char:FindFirstChild("HumanoidRootPart")
		local L = r.def.lab
		if not ownerActive(char, r.player) or not root then endRide(char, "gone")
		elseif frozen then r.t0 += dt -- Chronos's freeze holds the fuel too
		else
			local t = now() - r.t0
			if root:FindFirstChild("SOPItemKnock") then endRide(char, "knocked")
			elseif t > r.dur + (r.bot and 0 or 0.45) then endRide(char, "fuel")
			else
				local vel = root.AssemblyLinearVelocity
				local hd = unitFlat(vel, r.heading)
				if flat(vel).Magnitude > 6 then r.heading = hd end
				if r.bot and r.bv then
					-- the server flies a bot: gentle turn toward the nearest rival, same speed and turn rate as a player
					local e = nearestRival(char, root.Position)
					local want = e and unitFlat(e.root.Position - root.Position, r.heading) or r.heading
     local bounded=boundedItemTurn(r.heading,want,math.rad(L.turn)*dt)
     if bounded then r.heading=bounded else
					local ang = math.acos(math.clamp(r.heading:Dot(want), -1, 1))
					local maxA = math.rad(L.turn) * dt
					if ang > 1e-3 then
						local k = math.min(1, maxA / ang)
						r.heading = (r.heading:Lerp(want, k)).Unit
					end
     end
					local vy = (t < 0.35) and (L.rise / 0.35) or ((t > r.dur - 0.6) and -L.sink or 0)
					r.bv.Velocity = r.heading * L.speed + Vector3.new(0, vy, 0)
					r.bg.CFrame = CFrame.lookAt(root.Position, root.Position + r.heading)
					local wall = Workspace:Raycast(root.Position, r.heading * 3.2, rayExcl())
					if wall and wall.Normal.Y < 0.5 then endRide(char, "wall") end
				end
				if rides[char] and t > 0.12 then
					-- ram check: a rival within reach of the rocket's nose
					for _, e in ipairs(CombatUtil.getTargets(nil)) do
						if e.model ~= char and e.root then
							local v = e.root.Position - root.Position
							if flat(v).Magnitude <= L.reach and math.abs(v.Y) <= 4.5 then
								local landed = hit(e, unitFlat(v, r.heading) * 0.35 + r.heading * 0.65, L.power, L.lift, r.knocker, r.ownerId, r.def.id, "ram")
								log("rocket ram " .. who(char, r.player) .. " -> " .. e.model.Name .. (landed and " landed" or " blocked"))
								endRide(char, "crash", e.model)
								break
							end
						end
					end
				end
			end
		end
	end
end
local function autoAllowed(p)
 if not prelaunchDevToolsOn()then return false end
	if game.PlaceId ~= <place id> or not p then return false end
	return p.UserId == <test account user id> -- the shared test alt only (the auto playtest clears the tester's items; never the owner)
end
actEv.OnServerEvent:Connect(function(player, kind, why)
	if kind == "autoGive" then
		-- SOP Test auto playtest only (owner / test alt): one of the two Nov 12 tools into the backpack, same as /ti one
		if not autoAllowed(player) or (why ~= "Warp Pearl" and why ~= "Rocket Ride" and why ~= "Fishing Rod") then return end
		local items = game:GetService("ServerStorage"):FindFirstChild("Items")
		local t = items and items:FindFirstChild(why)
		local test = game:GetService("ServerStorage"):FindFirstChild("NewItemsNov12_Test")
		if not t and test then t = test:FindFirstChild(why) end
		local bp = player:FindFirstChildOfClass("Backpack")
		if t and bp then
			-- like "/ti one": clear the tester's round items first (the hold cap would drop the new one)
			for _, holder in ipairs({ bp, player.Character }) do
				if holder then for _, o in ipairs(holder:GetChildren()) do if o:IsA("Tool") and not o:GetAttribute("SOPStarter") then o:Destroy() end end end
			end
			local cc = t:Clone() cc:SetAttribute("R11Rolled", true) cc.Parent = bp
			N12.autoOn = true
			warn("[N12] auto gave " .. player.Name .. " " .. why)
		end
		return
	end
	if kind == "autoAFK" then
		-- SOP Test auto playtest only: the shared test alt often sits with AFK on (it is never put in a round then).
		-- "off" clears AFK for this session so the round places it; "restore" puts back what it was.
		if not autoAllowed(player) then return end
		N12.afkWas = N12.afkWas or {}
		local sw = RS:FindFirstChild("InviteGuiNov12")
		local holdUntil = sw and tonumber(sw:GetAttribute("GuiETestUntil")) or 0
		if why == "off" and os.time() < holdUntil then
			warn("[N12] auto: GUI-E keeps the alt in the lobby until " .. holdUntil .. " - not touching AFK") return
		end
		if why == "off" then
			if N12.afkWas[player] == nil then N12.afkWas[player] = { player:GetAttribute("AFKWanted") == true, player:GetAttribute("AFKMode") == true } end
			player:SetAttribute("AFKWanted", false) player:SetAttribute("AFKMode", false)
			warn("[N12] auto AFK off for " .. player.Name)
		elseif why == "restore" and N12.afkWas[player] then
			local w = N12.afkWas[player] N12.afkWas[player] = nil
			player:SetAttribute("AFKWanted", w[1]) player:SetAttribute("AFKMode", w[2])
			warn("[N12] auto AFK restored for " .. player.Name .. " " .. tostring(w[2]))
		end
		return
	end
	if kind == "autoPlace" then
		-- SOP Test auto playtest only: stand the tester on the nearest pillar top of the live arena
		if not autoAllowed(player) then return end
		local char = player.Character local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (root and hum and hum.Health > 0) or player:GetAttribute("InRound") ~= true then return end
		local Sh = require(RS:WaitForChild("R11CShared"))
		local best, bd = nil, 1e9
		for _, p in ipairs(Sh.pillarsFrom(workspace:FindFirstChild("Arena"))) do
			local d = (p.center - root.Position).Magnitude
			if d < bd then best, bd = p, d end
		end
		if best then root.CFrame = CFrame.new(best.center + Vector3.new(0, 3.2, 0)) root.AssemblyLinearVelocity = Vector3.zero print("[N12] auto placed", player.Name) end
		return
	end
	if kind ~= "rideOff" then return end
	local char = player.Character
	local r = char and rides[char]
	if not r then return end
	if now() - r.t0 < 0.15 then return end
	endRide(char, (why == "wall") and "wall" or "jump")
end)


-- ===================== 3. FISHING ROD =====================
-- Cast a bobber off your pillar into the flood water; after a short bite you reel up a random round item (never a Legendary,
-- moment or Nov 12 item). Standing at the edge fishing is the risk: get bumped, move away or get knocked and the line snaps.
-- No rolls, pity or RollView: the catch is a plain ServerStorage.Items clone, the same as Copycat Mask's copy (hold cap kept).
local ItemCap = nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
local CATCH_W = { common = 10, rare = 6, epic = 2.5 }
local casts = {} -- [char] = cast
N12.casts = casts
local function counts(t)
	if not t:IsA("Tool") then return false end
	if ItemCap and ItemCap.counts then local ok, r = pcall(ItemCap.counts, t) if ok then return r end end
	return not t:GetAttribute("SOPStarter")
end
local function bagOf(char, player)
	if player then return player:FindFirstChildOfClass("Backpack") end
	return BB and BB.get and BB.get(char, true) or nil
end
local function heldCount(char, player, except)
	local n = 0
	for _, c in ipairs({ bagOf(char, player), char }) do
		if c then for _, t in ipairs(c:GetChildren()) do if t ~= except and counts(t) and not t:GetAttribute("UsedUp") then n += 1 end end end
	end
	return n
end
local function rarityOf(tpl)
	local id = tpl:GetAttribute("ItemId")
	local d = Defs and Defs.Items and id and Defs.Items[id]
	return string.lower(tostring(tpl:GetAttribute("Rarity") or (d and d.ui and d.ui.rarity) or "common")), d
end
local function catchPool()
	local items = SS:FindFirstChild("Items")
	local out, total = {}, 0
	if not items then return out, 0 end
	local Dx = _G.SOPItems11D
	for _, tpl in ipairs(items:GetChildren()) do
		if tpl:IsA("Tool") and tpl:GetAttribute("NewItemsNov12") ~= true and not tpl:GetAttribute("SOPStarter") then
			local r, d = rarityOf(tpl)
			local ok = CATCH_W[r] ~= nil and not (d and (d.moment or (d.lab and d.lab.moment)))
			if ok and Dx and Dx.copyable then
				local good, tp = pcall(Dx.copyable, tpl, { tool = "", id = "" })
				if good and tp == nil then ok = false end
			end
			if ok then local w = CATCH_W[r] total += w table.insert(out, { tpl = tpl, w = w }) end
		end
	end
	return out, total
end
N12.catchPool = catchPool
local function pickCatch()
	local pool, total = catchPool()
	if total <= 0 then return nil end
	local x = math.random() * total
	for _, e in ipairs(pool) do x -= e.w if x <= 0 then return e.tpl end end
	return pool[#pool].tpl
end
local function snapLine(c, why)
	casts[c.char] = nil
	if c.bot and c.tool and c.tool.Parent then spend(c.char, c.def, nil, c.tool, 0) end -- (bots wander: a bot's snapped line uses the rod up, so no recast spam)
	fxAll("n12fishEnd", c.id, c.char, false, why)
	if c.player then fxTo(c.player, "n12refuse", why == "far" and "Line snapped!" or (why == "knock" and "Line snapped!" or "The fish got away!")) end
	-- the rod is kept (nothing was caught)
	log("fish snapped (" .. why .. ") " .. who(c.char, c.player))
end
local function catchFish(c)
	casts[c.char] = nil
	local tpl = pickCatch()
	if not tpl then snapLine(c, "empty") return end
	if heldCount(c.char, c.player, c.tool) >= ((ItemCap and ItemCap.MAX) or 6) then
		fxAll("n12fishEnd", c.id, c.char, false, "full")
		if c.player then fxTo(c.player, "n12refuse", "Your bag is full!") end
		return
	end
	local bag = bagOf(c.char, c.player)
	if not bag then snapLine(c, "gone") return end
	local cc = tpl:Clone()
	cc:SetAttribute("R11Rolled", true)
	cc:SetAttribute("N12Caught", true)
	if c.tool and c.tool.Parent then spend(c.char, c.def, c.player, c.tool, 0) end
	cc.Parent = bag
	N12.stats.catches = (N12.stats.catches or 0) + 1
	local r = rarityOf(tpl)
	fxAll("n12fishEnd", c.id, c.char, true, tpl.Name, c.bob, r)
	log("fish caught " .. tpl.Name .. " (" .. r .. ") by " .. who(c.char, c.player))
end
local castN = 0
function Hn.n12_fish(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not on() then return false end
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	if casts[char] then return false end
	local b = busy(char)
	if b then softCd(char, def, player, 0.4) return refuse(player, b) end
	if not grounded(char, root) then softCd(char, def, player, 0.3) return refuse(player, "Fish from a pillar!") end
	if heldCount(char, player, tool) >= ((ItemCap and ItemCap.MAX) or 6) then softCd(char, def, player, 0.5) return refuse(player, "Your bag is full!") end
	local L = def.lab
	local _, dir, hp = aimOf(char, root, a)
	local fwd = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	if isBot then
		local under = pillarAt(root.Position - Vector3.new(0, 2.5, 0), 0.5)
		if not under then softCd(char, def, nil, 1.5) return false end
		fwd = unitFlat(root.Position - under.center, fwd) -- a bot casts straight out over its own edge
	end
	-- a lob: out over the edge, down to the water (the arc is fixed, only the direction is aimed: easy on phones)
	local start = hp + fwd * 2 + Vector3.new(0, 1.5, 0)
	local vel = fwd * L.out + Vector3.new(0, L.up, 0)
	castN += 1
	local c = { id = castN, char = char, player = player, def = def, tool = tool, start = start, vel = vel, G = L.grav, t = 0, last = start,
		phase = "fly", spot = root.Position, bob = nil, biteAt = 0, bot = isBot == true }
	casts[char] = c
	softCd(char, def, player, 0.5)
	N12.stats.casts = (N12.stats.casts or 0) + 1
	fxAll("n12fishCast", c.id, char, start, vel, L.grav)
	log("fish cast by " .. who(char, player))
	return true
end
local function stepFish(dt, frozen)
	for char, c in pairs(casts) do
		local root = char:FindFirstChild("HumanoidRootPart")
		if not ownerActive(char, c.player) or not root then casts[char] = nil fxAll("n12fishEnd", c.id, char, false, "gone")
		elseif frozen then -- time stopped: preserve the remaining bite wait too
			if c.phase == "wait" and c.biteAt then c.biteAt += dt end
		elseif root:FindFirstChild("SOPItemKnock") or char:GetAttribute("LabBubbled") then snapLine(c, "knock")
		elseif flat(root.Position - c.spot).Magnitude > c.def.lab.leash * (c.bot and 2 or 1) then snapLine(c, "far")
		elseif c.phase == "fly" then
			c.t += dt
			local t = c.t
			local p = c.start + c.vel * t - Vector3.new(0, 0.5 * c.G * t * t, 0)
			local wy = waterY()
			local g = Workspace:Raycast(c.last, p - c.last, rayExcl())
			c.last = p
			if g and g.Normal.Y < 0.5 and g.Position.Y > wy then
				-- it clipped a pillar's side: the bobber drops down the wall into the water (forgiving, never a dud)
				local q = g.Position + unitFlat(g.Normal, unitFlat(-c.vel)) * 0.7
				c.phase = "drop" c.dropFrom = q c.dropT = 0
			elseif g then
				fxAll("n12fishEnd", c.id, char, false, "dry", g.Position)
				casts[char] = nil
				softCd(char, c.def, c.player, 0.4)
				if c.bot and c.tool and c.tool.Parent then spend(char, c.def, nil, c.tool, 0) end
				if c.player then fxTo(c.player, "n12refuse", "Cast it into the water!") end
			elseif p.Y <= wy + 0.3 then
				c.phase = "wait"
				c.bob = Vector3.new(p.X, wy + 0.3, p.Z)
				local L = c.def.lab
				c.biteAt = now() + L.biteMin + math.random() * (L.biteMax - L.biteMin)
				fxAll("n12fishSplash", c.id, char, c.bob, c.biteAt - now())
			elseif t > 4 then
				casts[char] = nil
				fxAll("n12fishEnd", c.id, char, false, "lost")
			end
		elseif c.phase == "drop" then
			c.dropT += dt
			local wy = waterY()
			local y = c.dropFrom.Y - 0.5 * 60 * c.dropT * c.dropT
			if y <= wy + 0.3 then
				c.phase = "wait"
				c.bob = Vector3.new(c.dropFrom.X, wy + 0.3, c.dropFrom.Z)
				local L = c.def.lab
				c.biteAt = now() + L.biteMin + math.random() * (L.biteMax - L.biteMin)
				fxAll("n12fishSplash", c.id, char, c.bob, c.biteAt - now())
			elseif c.dropT > 4 then casts[char] = nil fxAll("n12fishEnd", c.id, char, false, "lost") end
		elseif c.phase == "wait" and now() >= c.biteAt then
			catchFish(c)
		end
	end
end

-- ===================== the step loop =====================
local function step(dt)
	local elapsedDt = dt -- absolute fuel/bite clocks need the whole frozen interval, even on a slow device
	dt = math.min(dt, 0.1)
	local frozen = stopped()
	if not frozen then stepShots(dt) pcall(stepBots, dt) end
	stepRides(frozen and elapsedDt or dt, frozen)
	stepFish(frozen and elapsedDt or dt, frozen)
end
for k, fn in pairs(Hn) do
	Lab.HANDLERS[k] = function(...)
		local ok, res = pcall(fn, ...)
		if not ok then warn("[N12] " .. k .. ": " .. tostring(res)) return false end
		return res
	end
end
N12.HANDLERS = Hn
RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(step, dt)
	if not ok then warn("[N12] step: " .. tostring(err)) end
end)
local function clearAll(why)
	table.clear(shots)
	for char in pairs(rides) do endRide(char, "round") end
	table.clear(casts)
	fxAll("n12clear")
end
N12.clearAll = clearAll
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then clearAll(state) end
	end)
end
log("ready (switch " .. tostring(on()) .. ")")
return nil
````

