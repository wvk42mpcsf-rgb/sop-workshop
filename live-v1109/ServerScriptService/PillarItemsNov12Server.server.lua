-- PillarItemsNov12Server (assistant, Nov 12 2026 overnight, SOP Test, helper NEW-D). The server side of ReplicatedStorage.ItemSystem.ExtraDefs_Nov12:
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
local function log(s) if N12 and N12.autoOn then warn("[N12] " .. s) else print("[N12] " .. s) end end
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
	if s.player then fxTo(s.player, "n12tp", dest, s.face) end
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
						local tgt = insideTop(best, best.center + flat(root.Position - best.center).Unit * 2, 2)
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
		if root then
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
		if not alive(char) or not root then endRide(char, "gone")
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
					local ang = math.acos(math.clamp(r.heading:Dot(want), -1, 1))
					local maxA = math.rad(L.turn) * dt
					if ang > 1e-3 then
						local k = math.min(1, maxA / ang)
						r.heading = (r.heading:Lerp(want, k)).Unit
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
	if game.PlaceId ~= 0 --[[SOP_TEST_PLACE_ID]] or not p then return false end
	return p.UserId == 0 --[[TEST_USER]] -- the shared test alt only (the auto playtest clears the tester's items; never the owner)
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
		if not alive(char) or not root then casts[char] = nil fxAll("n12fishEnd", c.id, char, false, "gone")
		elseif frozen then -- time stopped: the bobber waits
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
				local q = g.Position + flat(g.Normal).Unit * 0.7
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
	dt = math.min(dt, 0.1)
	local frozen = stopped()
	if not frozen then stepShots(dt) pcall(stepBots, dt) end
	stepRides(dt, frozen)
	stepFish(dt, frozen)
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
