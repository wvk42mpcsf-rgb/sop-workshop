# v1405 source pack 45

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0475-part-1

Path: `StarterPlayer/StarterPlayerScripts/MovementItemsClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `911bf230abe8f36b3d2c09a58d94a818fef65c9d3a58f57621e7b57ba146886c`.

````lua
local function itemActiveRideGuardOn()
 local f=game:GetService('ReplicatedStorage'):FindFirstChild('ItemActiveRideGuardCandidate')
 return f and f:IsA('BoolValue')and f.Value==true
end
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
-- MovementItemsClient (overnight Nov 2 2026, job B lane itemsM): the client side of the MOVEMENT ITEMS.
-- Input comes through LabItemsClient (click / tap / the ITEM button / X / R2, its cooldown ring), via its extension hooks
-- (_G.SOPLabClient.ext[mech] = { fire, aim, equip, unequip }). This script:
--   * aims with the shared crosshair (ItemSystem.AimController / AimCrosshair when present: camera ray through the crosshair,
--     no assist of any kind) and draws ONE clean marker where you'll end up (MovementCore = the server's own maths);
--   * flies the exact path the server orders for YOUR body (ReplicatedStorage.MovementItemsMove): the server validated and
--     computed it; a knock hit (the game's SOPItemKnock) or a bubble ends it at once;
--   * draws every movement effect the server announces on LabItemsFX for everyone (ItemVFX when present, else LabFX).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local ItemInputMode=require(IS:WaitForChild("ItemAimInputMode"))
local Defs = require(IS:WaitForChild("ItemDefs"))
local Core = require(IS:WaitForChild("MovementCore"))
local FX = require(IS:WaitForChild("LabFX"))
local V = nil
pcall(function() local m = IS:FindFirstChild("ItemVFX") if m then V = require(m) end end)
local AimC, Cross = nil, nil
pcall(function() local m = IS:FindFirstChild("AimController") if m then AimC = require(m) end end)
pcall(function() local m = IS:FindFirstChild("AimCrosshair") if m then Cross = require(m) end end)

local Lab = _G.SOPLabClient
for _ = 1, 600 do
	if Lab and Lab.H and Lab.api and Lab.api.send then break end
	task.wait(0.1)
	Lab = _G.SOPLabClient
end
if not (Lab and Lab.H and Lab.api and Lab.api.send) then warn("[MovementItemsClient] LabItemsClient is not running") return nil end
local api, H = Lab.api, Lab.H
local moveEv = RS:WaitForChild("MovementItemsMove", 30)

local MC = { stats = { sent = 0, refused = 0, moves = 0, cancelled = 0, airjumps = 0 } }
-- Nov 11 item VFX switch (RS.ItemFXNov11 = true): the new look for the five Nov 11 items lives in ItemSystem.ItemFXNov11;
-- false (or the module missing) = this script's own v1044 look, unchanged.
MC.n11fx = function()
	local v = RS:FindFirstChild("ItemFXNov11")
	if not (v and v:IsA("BoolValue") and v.Value == true) then return nil end
	local mod = IS:FindFirstChild("ItemFXNov11")
	if not mod then return nil end
	local ok, N = pcall(require, mod)
	if ok and type(N) == "table" and N.ready then return N end
	return nil
end
_G.SOPMovementClient = MC -- (test handle)
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 214, 90)
local function now() return os.clock() end
local flat = Core.flat
local function rootOf(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function isMe(m) return m ~= nil and m == player.Character end
local function lowFx() return FX.lowFx and FX.lowFx() or false end
local function colorOf(id)
	local d = Defs.Items[id]
	return d and d.color or WHITE
end
for id, d in pairs(Defs.MovementItems or {}) do
	if Defs.Items[id] then FX.COL[id] = FX.COL[id] or { main = d.color, hot = WHITE, edge = d.color } end
end

-- ===================== effects helpers (ItemVFX if it's in the place, LabFX otherwise) =====================
local E = {}
function E.burst(pos, color, size, dir)
	if V then return V.burst(pos, color, size or 1, dir and { dir = dir } or nil) end
	FX.burst(pos, { color = WHITE, color2 = color, n = math.floor(14 * (size or 1)), speed = 18 * (size or 1), life = 0.35, size = 0.6, tex = "star" })
end
function E.ring(pos, radius, color, normal)
	if V then return V.ring(pos, radius, color, normal and { normal = normal } or nil) end
	local cf = normal and CFrame.lookAt(pos, pos + normal) or CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0)
	FX.ring(pos, color, radius * 0.3, radius, 0.3, cf, 0.3)
end
function E.dust(pos, size)
	if V then return V.dust(pos, nil, size or 1) end
	FX.burst(pos, { color = Color3.fromRGB(235, 230, 220), n = 10, speed = 10, life = 0.45, size = 1.1 * (size or 1), tex = "smoke" })
end
function E.flash(pos, color, size)
	if V then return V.flash(pos, color, size or 1) end
	FX.pop(pos, color, 4 * (size or 1), 0.15)
	FX.light(pos, color, 4, 12, 0.2)
end
function E.sound(name, at, vol, pitch) return FX.sound(name, at, vol or 0.8, pitch) end
function E.trail(part, color, width, life)
	if not part or not part.Parent then return nil end
	if V then
		-- v951 (hover board 2nd-ride fix): ItemVFX's trail parks its two attachments (+ a glitter emitter) on the part and only
		-- the Trail was destroyed when a ride ended, so every ride left a sparkling emitter on your body and the next ride
		-- stacked another. The attachments now go with the trail.
		local tr = V.trail(part, color, { width = width or 1, life = life or 0.3 })
		if typeof(tr) == "Instance" then
			local a0, a1 = tr.Attachment0, tr.Attachment1
			tr.Destroying:Connect(function()
				if a0 and a0.Parent then a0:Destroy() end
				if a1 and a1.Parent then a1:Destroy() end
			end)
		end
		return tr
	end
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, (width or 1) / 2, 0) a0.Parent = part
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -(width or 1) / 2, 0) a1.Parent = part
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(WHITE, color)
	tr.Transparency = NumberSequence.new(0.2, 1)
	tr.Lifetime = life or 0.3
	tr.LightEmission = 0.8
	tr.FaceCamera = true
	tr.Parent = part
	tr.Destroying:Connect(function() a0:Destroy() a1:Destroy() end)
	return tr
end
function E.word(adornee, text, color, big) pcall(FX.word, adornee, text, color, big) end
MC.E = E

-- ===================== aim =====================
local aimFolder = nil
local function aimParent()
	if not aimFolder or not aimFolder.Parent then
		aimFolder = Instance.new("Folder")
		aimFolder.Name = "MvAim"
		aimFolder.Parent = Workspace
	end
	return aimFolder
end
local function castLocal(o, d)
	return Workspace:Raycast(o, d, Core.params(Workspace, Players, { aimFolder }))
end
MC.cast = castLocal
-- the aim ray: the shared crosshair's camera ray when the aim module is in the place, else the same thing done here
-- (screen centre on touch / controller / shift-lock, the cursor on a free PC mouse), started at the character's depth
function MC.aimRay()
	local cam = Workspace.CurrentCamera
	if not cam then return nil end
	local origin, dir
	if AimC and AimC.aimPoint then
		local ok, point, ray = pcall(AimC.aimPoint)
		if ok and typeof(ray) == "Ray" then origin, dir = ray.Origin, ray.Direction.Unit
		elseif ok and typeof(point) == "Vector3" and (point - cam.CFrame.Position).Magnitude > 0.1 then
			origin, dir = cam.CFrame.Position, (point - cam.CFrame.Position).Unit
		end
	end
	if not origin then
		local ray
		local freeMouse=UIS.MouseEnabled and not UIS.TouchEnabled and UIS.MouseBehavior == Enum.MouseBehavior.Default
  local flag=RS:FindFirstChild("ItemFeelCandidate")
  if flag and flag.Value then freeMouse=ItemInputMode.freeMouse(UIS)end
		if freeMouse then
			local m = UIS:GetMouseLocation()
			ray = cam:ViewportPointToRay(m.X, m.Y)
		else
			local vp = cam.ViewportSize
			ray = cam:ViewportPointToRay(vp.X / 2, vp.Y / 2)
		end
		origin, dir = ray.Origin, ray.Direction.Unit
	end
	local root = rootOf(player.Character)
	if root then
		local depth = (root.Position - origin):Dot(dir) - 2
		if depth > 0 then origin = origin + dir * depth end
	end
	return origin, dir
end

-- markers: one thin white disc + dot where you'll land (gold when ready, grey on cooldown); a few extras per item
local function mpart(name, shape)
	local f = aimParent()
	local p = f:FindFirstChild(name)
	if not p then
		p = Instance.new("Part")
		p.Name = name
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Shape = shape or Enum.PartType.Block
		p.Color = WHITE
		p.Transparency = 1
		p.Parent = f
	end
	return p
end
local function hideMarkers()
	if aimFolder then for _, p in ipairs(aimFolder:GetChildren()) do if p:IsA("BasePart") then p.Transparency = 1 end end end
end
MC.hideMarkers = hideMarkers
local function disc(name, pos, radius, ok, alpha)
	local p = mpart(name, Enum.PartType.Cylinder)
	p.Size = Vector3.new(0.08, radius * 2, radius * 2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Color = ok and WHITE or Color3.fromRGB(150, 150, 150)
	p.Transparency = alpha or (ok and 0.62 or 0.85)
	return p
end
-- day 2: a THIN white dashed ring (segments, direct children of the aim folder so hideMarkers hides them)
local function ringMarker(name, pos, radius, ok, alpha, n)
	n = n or 28
	local seg = 2 * math.pi * radius / n
	for i = 1, n do
		local p = mpart(name .. i)
		local a = (i - 0.5) / n * math.pi * 2
		local q = pos + Vector3.new(math.cos(a) * radius, 0.08, math.sin(a) * radius)
		p.Size = Vector3.new(0.14, 0.04, seg * 0.6)
		p.CFrame = CFrame.lookAt(q, q + Vector3.new(-math.sin(a), 0, math.cos(a)))
		p.Color = ok and WHITE or Color3.fromRGB(150, 150, 150)
		p.Transparency = alpha or (ok and 0.35 or 0.8)
	end
end
MC.ringMarker = ringMarker
local function landMarker(pos, radius, ok)
	disc("Land", pos, radius, ok, ok and 0.72 or 0.88)
	disc("LandDot", pos + Vector3.new(0, 0.01, 0), 0.45, ok, ok and 0.25 or 0.7)
end
local function dots(points, ok)
	for i = 1, 18 do
		local p = mpart("Dot" .. i, Enum.PartType.Ball)
		local q = points[i]
		if q then
			p.Size = Vector3.new(0.28, 0.28, 0.28)
			p.CFrame = CFrame.new(q)
			p.Color = ok and WHITE or Color3.fromRGB(150, 150, 150)
			p.Transparency = ok and 0.3 or 0.75
		else
			p.Transparency = 1
		end
	end
end

-- ===================== flying the server's path =====================
local mv = nil       -- the flight in progress
local airj = nil     -- Frog Charm window
local function myParts()
	local char = player.Character
	local root = rootOf(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return char, root, hum
end
-- something else is moving this body: a hit, a bubble, a leap, or a combat item's grab / lasso / tornado / life buoy
local OTHER_MOVERS = { "SOPItemKnock", "LabBubbleBV", "LabLeapBV", "CTornadoBV", "CGrabBV", "CLassoBV", "CBuoyBV" }
local function knocked(root)
	for _, nm in ipairs(OTHER_MOVERS) do
		if root:FindFirstChild(nm) then return true end
	end
	return false
end
local function endMove(vel, why)
	local m = mv
	if not m then return end
	mv = nil
	if m.bv and m.bv.Parent then m.bv:Destroy() end
	if m.trail then pcall(function() m.trail:Destroy() end) end
	local _, root = myParts()
	if root and vel then pcall(function() root.AssemblyLinearVelocity = vel end) end
	if why == "cancel" then MC.stats.cancelled += 1 end
	if m.onEnd then pcall(m.onEnd, why) end
end
MC.endMove = endMove
local function newBV(root, force)
	local bv = Instance.new("BodyVelocity")
	bv.Name = "MvItemBV"
	bv.MaxForce = force or Vector3.new(1e5, 1e5, 1e5)
	bv.P = 1e4
	bv.Velocity = root.AssemblyLinearVelocity
	bv.Parent = root
	return bv
end
local function groundBelow(root, depth)
	local r = Workspace:Raycast(root.Position, Vector3.new(0, -(depth or 3.6), 0), Core.params(Workspace, Players, { aimFolder }))
	return r
end
-- how high a fighter's root rides over the ground (R6: 3; R15: HipHeight + half the root; custom avatars differ)
local function standH(root, hum)
	local ok, h = pcall(function()
		if hum.RigType == Enum.HumanoidRigType.R6 then return 3 end
		return hum.HipHeight + root.Size.Y / 2
	end)
	if ok and type(h) == "number" and h > 0.8 and h < 20 then return h end
	return 3
end
MC.standH = standH
local function liftOff(hum)
	local st = hum:GetState()
	if st ~= Enum.HumanoidStateType.Freefall and st ~= Enum.HumanoidStateType.Jumping then
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
	end
end

-- velocity of each flight kind at time t (s = 0..1 for the arc). Pure: the tests drive it.
function MC.velocity(plan, t, ctx)
	local k = plan.k
	if k == "spring" then
		-- day 3: a vault (plan.rise) goes up first: the forward speed ramps 30 % -> 100 % over plan.rise s, so a taller pillar
		-- right in front is cleared instead of hit in the side. Other springs (no rise) are unchanged.
		if plan.rise and plan.rise > 0 and t < plan.rise then
			return plan.fwd * (0.3 + 0.7 * t / plan.rise) + Vector3.new(0, plan.up - plan.grav * t, 0)
		end
		return plan.fwd + Vector3.new(0, plan.up - plan.grav * t, 0)
	elseif k == "dash" then
		if t < plan.time then return plan.dir * plan.speed end
		local f = flat(plan.dir)
		return (f.Magnitude > 0.01 and f.Unit or f) * plan.keep
	elseif k == "jet" then
		local ramp = math.clamp(t / math.max(plan.ramp, 0.01), 0, 1)
		return plan.dir * plan.speed * ramp + Vector3.new(0, plan.lift * ramp, 0)
	elseif k == "arc" then
		local s = math.clamp(t / plan.dur, 0, 1)
		return Core.arcVel(ctx.from, plan.to, plan.dur, plan.h, s)
	elseif k == "float" then
		return Vector3.new(0, t < plan.riseTime and plan.rise or -plan.fall, 0)
	end
	return Vector3.zero
end


-- ===================== round 2 (lane itemsM2): Climbing Claws + Moon Milk states, Pogo bounces =====================
local claw = nil     -- Climbing Claws window: { untilT, left, plan, state = "free"|"cling", bv, wallN, t0, noUntil }
local moonS = nil    -- Moon Milk: { untilT, vf, att, plan }
MC.state = function() return { mv = mv, airj = airj, claw = claw, moon = moonS } end
local function wallCast(o, d)
	local r = Workspace:Raycast(o, d, Core.params(Workspace, Players, { aimFolder }))
	if Core.isWall(r) then return r end
	return nil
end
local function endClaw(vel, why)
	local c = claw
	if not c then return end
	if c.bv and c.bv.Parent then c.bv:Destroy() end
	c.bv = nil
	c.state = "free"
	local _, root = myParts()
	if root and vel then pcall(function() root.AssemblyLinearVelocity = vel end) end
	if why then MC.stats.clawEnds = (MC.stats.clawEnds or 0) + 1 MC.lastClawEnd = why end
end
MC.endClaw = endClaw
local function endMoon()
	local s = moonS
	moonS = nil
	if s then
		if s.vf and s.vf.Parent then s.vf:Destroy() end
		if s.att and s.att.Parent then s.att:Destroy() end
	end
end
MC.endMoon = endMoon
-- CLAWS: where is a wall to grab? (facing, moving and flying directions, at the root and the knees)
function MC.findWall(root, hum, reach)
	local dirs = {}
	local function add(v) v = flat(v) if v.Magnitude > 0.1 then table.insert(dirs, v.Unit) end end
	add(root.CFrame.LookVector)
	if hum then add(hum.MoveDirection) end
	add(root.AssemblyLinearVelocity)
	for _, d in ipairs(dirs) do
		for _, dy in ipairs({ 0, -1.6 }) do
			local r = wallCast(root.Position + Vector3.new(0, dy, 0), d * (reach + 0.6))
			if r then return r, Core.unitFlat(r.Normal) end
		end
	end
	return nil
end
-- one claw step (pure enough for the tests: it reads the world through raycasts and returns what it did)
function MC.clawStep(dt)
	local c = claw
	if not c then return "none" end
	local char, root, hum = myParts()
	if not char then claw = nil return "dead" end
	local t = now()
	if t > c.untilT and c.state == "free" then endClaw(nil, "over") claw = nil return "over" end
	local P = c.plan
	if c.state == "vault" then
		if knocked(root) or not c.bv or c.bv.Parent ~= root then endClaw(nil, "knock") return "knock" end
		if t - c.t0 >= (P.vaultTime or 0.3) then endClaw(Vector3.new(0, 10, 0) - c.wallN * (P.vaultIn * 0.8), "vault") return "vaulted" end
		return "vault"
	end
	if c.state == "cling" then
		if knocked(root) then endClaw(nil, "knock") c.noUntil = t + 0.5 return "knock" end
		if not c.bv or c.bv.Parent ~= root then endClaw(nil, "lost") return "lost" end
		local tc = t - c.t0
		if tc > P.stamina or t > c.untilT + 1 then endClaw(nil, "tired") c.noUntil = t + 0.6 return "tired" end
		-- the wall at your waist: still there? (a pillar can sink away)
		local here = wallCast(root.Position, -c.wallN * (P.reach + 1))
		if not here then endClaw(nil, "nowall") return "nowall" end
		-- the wall at head height gone = the top edge: vault up and onto it
		local head = wallCast(root.Position + Vector3.new(0, 2.6, 0), -c.wallN * (P.reach + 1.2))
		if not head then
			-- the top edge: a short held vault, up and over (the body clears the edge, then moves in)
			c.state = "vault"
			c.t0 = t
			c.bv.Velocity = Vector3.new(0, P.vaultUp, 0) - c.wallN * P.vaultIn
			c.noUntil = t + 0.9
			MC.lastClawEnd = "vault"
			E.dust(root.Position + Vector3.new(0, 2, 0), 0.8)
			E.sound("Whoosh", root, 0.6, 1.2)
			return "vault"
		end
		c.bv.Velocity = Vector3.new(0, P.climb, 0) - c.wallN * 3
		return "climb"
	end
	-- free: grab a wall you hit in the air
	if t < (c.noUntil or 0) or c.left <= 0 or mv then return "free" end
	local st = hum:GetState()
	if st ~= Enum.HumanoidStateType.Freefall and st ~= Enum.HumanoidStateType.Jumping then return "free" end
	if groundBelow(root, standH(root, hum) + 0.4) then return "free" end
	if knocked(root) then return "free" end
	local r, n = MC.findWall(root, hum, P.reach)
	if not r then return "free" end
	c.left -= 1
	c.state = "cling"
	c.wallN = n
	c.t0 = t
	local bv = Instance.new("BodyVelocity")
	bv.Name = "MvClawBV"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 1e4
	bv.Velocity = Vector3.new(0, P.climb, 0) - n * 3
	bv.Parent = root
	c.bv = bv
	pcall(function() root.CFrame = CFrame.lookAt(root.Position, root.Position - n) end)
	E.burst(r.Position, colorOf(c.id), 0.5, n)
	E.sound("Chain", root, 0.6, 1.4)
	MC.stats.clings = (MC.stats.clings or 0) + 1
	return "grab"
end
-- MOON: the lift force (a share of your weight), off while a hit pushes you or a flight carries you
function MC.moonForce(mass, gravity, lift, active) return active and Vector3.new(0, mass * gravity * lift, 0) or Vector3.zero end
function MC.moonStep()
	local s = moonS
	if not s then return "none" end
	local char, root = myParts()
	if not char then endMoon() return "dead" end
	if now() > s.untilT then endMoon() return "over" end
	if not s.vf or s.vf.Parent == nil or s.att.Parent ~= root then
		local att = Instance.new("Attachment") att.Name = "MvMoonAtt" att.Parent = root
		local vf = Instance.new("VectorForce")
		vf.Name = "MvMoonForce"
		vf.Attachment0 = att
		vf.RelativeTo = Enum.ActuatorRelativeTo.World
		vf.ApplyAtCenterOfMass = true
		vf.Parent = root
		s.att, s.vf = att, vf
	end
	local active = not knocked(root) and mv == nil and not (claw and claw.state == "cling")
	local mass = root.AssemblyMass or 1
	s.vf.Force = MC.moonForce(mass, Workspace.Gravity, s.plan.lift, active)
	local v = root.AssemblyLinearVelocity
	if active and v.Y < -s.plan.maxFall then root.AssemblyLinearVelocity = Vector3.new(v.X, -s.plan.maxFall, v.Z) end
	return active and "on" or "paused"
end


-- ZIPLINES: anyone (owner included) who is in the air next to a live line grabs it and rides it to the far end
function MC.zipGrab()
	if mv then return "busy" end
	local f = Workspace:FindFirstChild("MovementItems")
	if not f then return "none" end
	local char, root, hum = myParts()
	if not char then return "dead" end
	if now() - (MC.lastZipEnd or -10) < 0.8 then return "cool" end
	if knocked(root) then return "knocked" end
	if char:GetAttribute("SOPChainUntil") then return "chained" end -- Kettlebell: too heavy
	local st = hum:GetState()
	if st ~= Enum.HumanoidStateType.Freefall and st ~= Enum.HumanoidStateType.Jumping then return "ground" end
	for _, z in ipairs(f:GetChildren()) do
		if z.Name == "MvZip" then
			local a, b = z:GetAttribute("ZipA"), z:GetAttribute("ZipB")
			local hang, R, sp = z:GetAttribute("ZipHang") or 3.4, z:GetAttribute("ZipGrab") or 3.2, z:GetAttribute("ZipSpeed") or 48
			local untilT = z:GetAttribute("ZipUntil")
			local live = true
			if untilT then pcall(function() live = Workspace:GetServerTimeNow() < untilT - 0.3 end) end
			if live and typeof(a) == "Vector3" and typeof(b) == "Vector3" then
				local up = Vector3.new(0, hang, 0)
				local dist, s = Core.segDist(root.Position + up, a, b)
				if dist <= R and s < 0.9 then
					local to = b - up
					local plan = { k = "zip", id = "ZiplineGun", to = to, speed = sp, dur = (to - root.Position).Magnitude / sp, dir = (to - root.Position).Unit, grabbed = true, zip = z }
					MC.startMove(plan)
					MC.stats.zipGrabs = (MC.stats.zipGrabs or 0) + 1
					E.sound("Reel", root, 0.6, 1.3)
					return "grab"
				end
			end
		end
	end
	return "none"
end

-- TRAMPOLINES: land on a live one (anyone) and it bounces you, higher every bounce in a row
local tramp = { last = -10, n = 0 }
function MC.trampStep()
	local char, root, hum = myParts()
	if not char then return "dead" end
	if mv or knocked(root) or root:FindFirstChild("MvClawBV") then return "busy" end
	local f = Workspace:FindFirstChild("MovementItems")
	if not f then return "none" end
	local t = now()
	if t - tramp.last < 0.3 then return "cool" end
	local p, v = root.Position, root.AssemblyLinearVelocity
	if v.Y > 3 then return "rising" end
	for _, z in ipairs(f:GetChildren()) do
		if z.Name == "MvTramp" and not z:GetAttribute("Opt123Tramp") then
			local c0 = z:GetAttribute("TrampPos")
			local untilT = z:GetAttribute("TrampUntil")
			local live = true
			if untilT then pcall(function() live = Workspace:GetServerTimeNow() < untilT end) end
			if live and typeof(c0) == "Vector3" then
				local feet = p.Y - standH(root, hum)
				if flat(p - c0).Magnitude <= (z:GetAttribute("TrampR") or 3.6) and feet > c0.Y - 0.8 and feet < c0.Y + 1.4 then
					local n = (t - tramp.last < (z:GetAttribute("TrampChain") or 1.6)) and tramp.n + 1 or 1
					local vy = math.min((z:GetAttribute("TrampBase") or 70) + (z:GetAttribute("TrampAdd") or 12) * (n - 1), z:GetAttribute("TrampMax") or 106)
					tramp.last, tramp.n = t, n
					pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
					root.AssemblyLinearVelocity = Vector3.new(v.X, vy, v.Z)
					MC.stats.trampBounces = (MC.stats.trampBounces or 0) + 1
					E.sound("Boing", root, 0.8, 0.8 + 0.06 * math.min(n, 5))
					return "bounce", n, vy
				end
			end
		end
	end
	return "none"
end

-- UPDRAFT VENTS: anyone in a live column is lifted to hover over the vent (and caught when falling past below it).
-- Only the vertical speed is held, so you steer out of it freely; a hit, your own movement item or a cling turn it off.
function MC.ventStep()
	local char, root, hum = myParts()
	local bv = root and root:FindFirstChild("MvVentBV")
	local function off(why) if bv then bv:Destroy() end return why end
	if not char then return off("dead") end
	if mv or root:FindFirstChild("MvClawBV") or knocked(root) or char:GetAttribute("SOPChainUntil") then return off("busy") end -- (Kettlebell: too heavy)
	local f = Workspace:FindFirstChild("MovementItems")
	if not f then return off("none") end
	local p = root.Position
	for _, z in ipairs(f:GetChildren()) do
		if z.Name == "MvVent" then
			local c0 = z:GetAttribute("VentPos")
			local untilT = z:GetAttribute("VentUntil")
			local live = true
			if untilT then pcall(function() live = Workspace:GetServerTimeNow() < untilT end) end
			if live and typeof(c0) == "Vector3" then
				local R, hover, top, catch = z:GetAttribute("VentR") or 5, z:GetAttribute("VentHover") or 16, z:GetAttribute("VentTop") or 22, z:GetAttribute("VentCatch") or 34
				local dy = p.Y - c0.Y
				if flat(p - c0).Magnitude <= R and dy <= top + 2 and dy >= -catch then
					if not bv then
						bv = Instance.new("BodyVelocity")
						bv.Name = "MvVentBV"
						bv.MaxForce = Vector3.new(0, 1e5, 0)
						bv.P = 6000
						bv.Parent = root
						liftOff(hum)
						MC.stats.ventLifts = (MC.stats.ventLifts or 0) + 1
					end
					local gain, rise, sink = z:GetAttribute("VentGain") or 2.6, z:GetAttribute("VentRise") or 34, z:GetAttribute("VentSink") or 8
					bv.Velocity = Vector3.new(0, math.clamp((c0.Y + hover - p.Y) * gain, -sink, rise), 0)
					return "lift"
				end
			end
		end
	end
	return off("out")
end


-- ===================== DAY 2: Cloud Walkers (air walk) + Bounce Helmet (head bounces) =====================
local walkS = nil   -- { untilT, y, plat, id, warned }
local helmS = nil   -- { untilT, id, bounce, catchR, last }
local function endWalk(why)
	local s = walkS
	walkS = nil
	if s and s.plat and s.plat.Parent then s.plat:Destroy() end
	MC.lastWalkEnd = why
end
MC.endWalk = endWalk
-- one air-walk step: an invisible local floor under your feet at the height you started (your client owns your body, so
-- you stand on it); it follows you sideways, never up. A hit, a flight, a cling or the time running out ends it.
function MC.walkStep()
	local s = walkS
	if not s then return "none" end
	local char, root, hum = myParts()
	if not char then endWalk("dead") return "dead" end
	if now() > s.untilT then endWalk("over") return "over" end
	if knocked(root) or mv or (claw and claw.state == "cling") then endWalk("knock") return "knock" end
	if root.Position.Y < s.y + standH(root, hum) - 2.5 then endWalk("fell") return "fell" end -- dropped below it (sank, was pulled)
	if not s.plat or not s.plat.Parent then
		local p = Instance.new("Part")
		p.Name = "MvAirWalk"
		p.Size = Vector3.new(6, 1, 6)
		p.Anchored = true p.CanCollide = true p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Transparency = 1
		p.Parent = aimParent()
		s.plat = p
	end
	s.plat.CFrame = CFrame.new(root.Position.X, s.y - 0.5, root.Position.Z)
	if not s.warned and s.untilT - now() < (s.warn or 0.8) then
		s.warned = true
		E.word(root, "Clouds fading!", Color3.fromRGB(200, 225, 255), false)
	end
	return "walk"
end
-- pure (tested): is my feet height on top of that head?
function MC.onHead(feetY, headTop, flatDist, catchR)
	return flatDist <= catchR and feetY >= headTop - 1.2 and feetY <= headTop + 1.6
end
function MC.helmStep()
	local s = helmS
	if not s then return "none" end
	local char, root, hum = myParts()
	if not char then helmS = nil return "dead" end
	if now() > s.untilT then helmS = nil return "over" end
	local v = root.AssemblyLinearVelocity
	if v.Y > -4 or now() - s.last < 0.3 or knocked(root) then return "wait" end
	local feet = root.Position.Y - standH(root, hum)
	local cands = {}
	for _, p in ipairs(Players:GetPlayers()) do if p ~= player and p.Character then table.insert(cands, p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do table.insert(cands, b) end end
	for _, m in ipairs(cands) do
		local head = m:FindFirstChild("Head")
		local h2 = m:FindFirstChildOfClass("Humanoid")
		local r2 = rootOf(m)
		if head and h2 and h2.Health > 0 and r2 and head:IsA("BasePart") then
			local d = root.Position - r2.Position
			if MC.onHead(feet, head.Position.Y + head.Size.Y / 2, Vector3.new(d.X, 0, d.Z).Magnitude, s.catchR or 2.8) then
				s.last = now()
				pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
				root.AssemblyLinearVelocity = Vector3.new(v.X, s.bounce or 84, v.Z)
				E.sound("Boing", root, 0.9, 0.9)
				if moveEv then moveEv:FireServer({ k = "bonk", target = m }) end
				MC.stats.bonks = (MC.stats.bonks or 0) + 1
				return "bonk", m
			end
		end
	end
	return "look"
end
function MC.startMove(plan)
	local char, root, hum = myParts()
	if not char then return end
	endMove(nil, "replaced")
	local k = plan.k
	if k == "airjump" then
		airj = { untilT = now() + plan.window, left = plan.jumps, power = plan.power, gap = plan.gap, last = 0, id = plan.id }
		MC.stats.moves += 1
		return
	end
	if k == "claws" then
		endClaw(nil, nil)
		claw = { untilT = now() + plan.window, left = plan.clings, plan = plan, state = "free", id = plan.id, noUntil = 0 }
		MC.stats.moves += 1
		return
	end
	if k == "moon" then
		endMoon()
		moonS = { untilT = now() + plan.time, plan = plan, id = plan.id }
		MC.stats.moves += 1
		return
	end
	if k == "airwalk" then
		endWalk("replaced")
		local _, r0, h0 = myParts()
		walkS = { untilT = now() + plan.time, y = r0.Position.Y - standH(r0, h0), id = plan.id, warn = plan.warn }
		MC.stats.moves += 1
		return
	end
	if k == "helmet" then
		helmS = { untilT = now() + plan.time, id = plan.id, bounce = plan.bounce, catchR = plan.catchR, last = 0 }
		MC.stats.moves += 1
		return
	end
	local m = { plan = plan, t0 = now(), from = root.Position, k = k, waitKnock = knocked(root) }
	if k == "float" then
		m.bv = newBV(root, Vector3.new(0, 1e5, 0))
		m.dur = plan.time
	elseif k == "zip" then
		liftOff(hum)
		m.bv = newBV(root)
		m.dur = plan.dur + 0.6
	elseif k == "swing" then
		liftOff(hum)
		m.bv = newBV(root)
		m.dur = plan.via + plan.time + 0.5
	elseif k == "board" then
		liftOff(hum)
		m.bv = newBV(root)
		m.dur = plan.time
		m.head = plan.dir and flat(plan.dir).Magnitude > 0.1 and flat(plan.dir).Unit or flat(root.CFrame.LookVector).Unit
		m.spd = math.min(plan.speed, flat(root.AssemblyLinearVelocity).Magnitude)
		m.cruise = root.Position.Y + 1
		m.hoverH = standH(root, hum) + (plan.hover - 3)
		m.yv = 0
		m.vis = true
	elseif k == "pogo" then -- real physics all the way (an inert mover only marks the ride): every bounce sets the jump
		m.bv = newBV(root, Vector3.zero)
		m.dur = plan.time
		m.n = 0
		m.lastB = 0
		m.vis = true
	else
		liftOff(hum)
		m.bv = newBV(root)
		m.dur = (k == "spring" and plan.maxTime) or (k == "dash" and plan.time + plan.hang) or (k == "jet" and plan.time) or (k == "arc" and plan.dur + 0.25) or 1
	end
	m.trail = (k == "board") and E.trail(root, Color3.fromRGB(170, 230, 255), 0.5, 0.25) or E.trail(root, colorOf(plan.id), k == "float" and 0.6 or 1.2, 0.35) -- Nov 8: the hover board keeps a thin blue-white trail (its look draws its own tail trails)
	mv = m
	MC.stats.moves += 1
end

local function stepMove()
	local m = mv
	if not m then return end
	local char, root, hum = myParts()
 if itemActiveRideGuardOn()and m.k=='board'and player:GetAttribute('InRound')~=true then endMove(nil,'round')return end
	if not char or not m.bv.Parent or m.bv.Parent ~= root then endMove(nil, "cancel") return end
	local t = now() - m.t0
	if m.waitKnock then -- used while still flying from a hit: the flight starts the moment the hit's push ends (max 0.5 s)
		if knocked(root) and t < 0.5 then m.bv.MaxForce = Vector3.zero return end
		m.waitKnock = false
		m.t0 = now()
		m.from = root.Position
		m.bv.MaxForce = m.k == "float" and Vector3.new(0, 1e5, 0) or (m.k == "pogo" and Vector3.zero) or Vector3.new(1e5, 1e5, 1e5)
		t = 0
	elseif knocked(root) then
		endMove(nil, "cancel") -- a hit knocks you out of it
		return
	end
	local p = m.plan
	if m.k == "spring" then
		local v = MC.velocity(p, t)
		if t > 0.2 and v.Y < 0 and groundBelow(root) then endMove(flat(v) * 0.3, "landed") return end
		if t >= p.maxTime then endMove(v, "time") return end
		m.bv.Velocity = v
	elseif m.k == "dash" then
		if t >= p.time + p.hang then endMove(MC.velocity(p, t), "time") return end
		m.bv.Velocity = MC.velocity(p, t)
	elseif m.k == "jet" then
		if t >= p.time then endMove(MC.velocity(p, t) * p.keep, "time") return end
		m.bv.Velocity = MC.velocity(p, t)
	elseif m.k == "arc" then
		local s = t / p.dur
		if s >= 1 or t >= p.dur + 0.25 then endMove(Vector3.new(0, -12, 0), "landed") return end
		if s > 0.55 and groundBelow(root) then endMove(Vector3.new(0, -12, 0), "landed") return end
		m.bv.Velocity = MC.velocity(p, t, m)
	elseif m.k == "zip" then
		-- v733: ride the LIVE rope - the server reframes it as its pillars move and ends it when a support fails.
		-- Follow the current posts instead of the grab-time spots, and bail out where you are if the rope is gone.
		if p.zip then
			if not p.zip.Parent then endMove(nil, "cancel") return end
			local hangV = Vector3.new(0, p.zip:GetAttribute("ZipHang") or 3.4, 0)
			local bNow = p.zip:GetAttribute("ZipB")
			if typeof(bNow) == "Vector3" then p.to = bNow - hangV end
			if p.via and not m.viaDone then
				local aNow = p.zip:GetAttribute("ZipA")
				if typeof(aNow) == "Vector3" then p.via = aNow - hangV end
			end
		end
		-- first up to the line at your post (p.via), then along it to the far end
		if p.via and not m.viaDone then
			local dv = p.via - root.Position
			if dv.Magnitude < 1.2 or t > 0.6 then m.viaDone = true else m.bv.Velocity = dv.Unit * math.min(p.speed, dv.Magnitude / 0.05 + 2) return end
		end
		local to = p.to
		local d = to - root.Position
		if d.Magnitude < 1.6 or t >= p.dur + 0.6 then
			local f = flat(d.Magnitude > 0.1 and d or p.dir)
			endMove((f.Magnitude > 0.05 and f.Unit or Vector3.zero) * 12 + Vector3.new(0, 8, 0), "landed")
			m.lastZip = now()
			MC.lastZipEnd = now()
			return
		end
		m.bv.Velocity = d.Unit * math.min(p.speed, d.Magnitude / math.max(1 / 60, 0.05) + 2)
	elseif m.k == "swing" then
		-- 1) out to the take-off point just past your edge, 2) the swing (pendulum timing), 3) let go onto the far pillar
		if t < p.via and (p.S - root.Position).Magnitude > 1.2 then
			local d = p.S - root.Position
			m.bv.Velocity = d.Unit * math.min(p.toEdge, d.Magnitude / 0.05 + 2)
			return
		end
		m.swing0 = m.swing0 or t
		local s = (t - m.swing0) / p.time
		if s >= 1 then
			endMove(p.u * p.boostF + Vector3.new(0, p.boostUp, 0), "landed")
			MC.stats.swings = (MC.stats.swings or 0) + 1
			return
		end
		local ds = 1 / 120
		local q0 = Core.swingPos(p, s)
		local q1 = Core.swingPos(p, math.min(1, s + ds))
		local vel = (q1 - q0) / (ds * p.time)
		m.bv.Velocity = vel + (q0 - root.Position) * 10
	elseif m.k == "board" then
		local dt = math.clamp(t - (m.lastT or 0), 1 / 240, 0.1)
		m.lastT = t
		if t >= p.time then endMove(m.head * m.spd * 0.7, "time") return end
		-- steering: turn toward the move input, speed up; no input = coast and slow down
		local md = flat(hum.MoveDirection)
		if md.Magnitude > 0.1 then
			local want = md.Unit
   local bounded=boundedItemTurn(m.head,want,p.turn*dt)
   if bounded then m.head=bounded else
			local ang = math.acos(math.clamp(m.head:Dot(want), -1, 1))
			if ang > 1e-3 then
				local k2 = math.min(1, p.turn * dt / ang)
				local h2 = m.head:Lerp(want, k2)
				m.head = h2.Magnitude > 1e-3 and h2.Unit or want
			end
   end
			m.spd = math.min(p.speed, m.spd + p.accel * dt)
		else
			m.spd = math.max(0, m.spd - p.decel * dt)
		end
		-- height: hold the cruise height (sinking slowly), ride up onto ground that comes up under the board
		m.cruise -= p.sink * dt
		local hh = m.hoverH or p.hover
		local g = groundBelow(root, hh + p.stepUp + 1)
		if g then m.cruise = math.max(m.cruise, g.Position.Y + hh) end
		-- look ahead: a ledge up to stepUp higher lifts the board before you hit it
		if m.spd > 4 then
			local o = root.Position + m.head * 2.6 + Vector3.new(0, p.stepUp - hh + 0.2, 0)
			local ga = Workspace:Raycast(o, Vector3.new(0, -(p.stepUp + 1), 0), Core.params(Workspace, Players, { aimFolder }))
			if ga and ga.Normal.Y > 0.6 then m.cruise = math.max(m.cruise, ga.Position.Y + hh) end
		end
		local y = root.Position.Y
		if hum.Jump and m.yv <= 0.5 and math.abs(y - m.cruise) < 1.2 and (not m.lastHop or t - m.lastHop > 0.45) then
			m.yv = p.hop
			m.lastHop = t
			hum.Jump = false
			MC.stats.ollies = (MC.stats.ollies or 0) + 1
		end
		if m.yv ~= 0 then -- in an ollie: real-ish gravity until you come back down onto the board height
			m.yv -= p.grav * dt
			if m.yv < 0 and y + m.yv * dt <= m.cruise then m.yv = 0 end
		end
		local vy = m.yv ~= 0 and m.yv or math.clamp((m.cruise - y) * 8, -20, 24)
		m.bv.Velocity = m.head * m.spd + Vector3.new(0, vy, 0)
	elseif m.k == "pogo" then
		if t >= p.time then endMove(nil, "time") return end
		local v = root.AssemblyLinearVelocity
		if v.Y <= 2 and now() - m.lastB > 0.22 and groundBelow(root, standH(root, hum) + 0.5) then
			m.n += 1
			m.lastB = now()
			local vy = Core.pogoVy(m.n, p)
			-- the bounce goes where you steer (the move input), straight up with no input; a push in progress is never cancelled
			local md = flat(hum.MoveDirection)
			local h = md.Magnitude > 0.1 and md.Unit * p.fwd or Vector3.new(v.X, 0, v.Z) * 0.5
			pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
			root.AssemblyLinearVelocity = Vector3.new(h.X, vy, h.Z)
			MC.stats.bounces = (MC.stats.bounces or 0) + 1
			local feet = root.Position - Vector3.new(0, 3, 0)
			E.ring(feet, 2 + 0.25 * math.min(m.n, 5), colorOf(p.id))
			E.sound("Boing", root, 0.55, 0.85 + 0.07 * math.min(m.n, 5))
			if m.n >= 5 and m.n % 2 == 1 then E.dust(feet, 0.6) end
		end
	elseif m.k == "float" then
		if t >= p.time then endMove(nil, "time") return end
		if t > p.riseTime and groundBelow(root, standH(root, hum) + 0.3) then endMove(nil, "landed") return end
		m.bv.Velocity = MC.velocity(p, t)
	end
end

-- Frog Charm: a jump pressed in mid-air is an extra jump while the charm's window lasts
UIS.JumpRequest:Connect(function()
	local a = airj
	if not a then return end
	if now() > a.untilT or a.left <= 0 then airj = nil return end
	local char, root, hum = myParts()
	if not char then return end
	local st = hum:GetState()
	if st ~= Enum.HumanoidStateType.Freefall then return end
	if now() - a.last < a.gap then return end
	if knocked(root) then return end
	a.last = now()
	a.left -= 1
	MC.stats.airjumps += 1
	local v = root.AssemblyLinearVelocity
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
	root.AssemblyLinearVelocity = Vector3.new(v.X, a.power, v.Z)
	local feet = root.Position - Vector3.new(0, 3, 0)
	E.ring(feet, 2.6, colorOf(a.id))
	E.burst(feet, colorOf(a.id), 0.5, Vector3.new(0, -1, 0))
	E.sound("Boing", root, 0.6, 1.35 + 0.08 * (4 - a.left))
	if a.left <= 0 then airj = nil end
end)

RunService.Heartbeat:Connect(function()
	local ok, err = pcall(stepMove)
	if not ok then warn("[MovementItemsClient] move: " .. tostring(err)) endMove(nil, "cancel") end
	if airj and now() > airj.untilT then airj = nil end
	local okt, et = pcall(MC.trampStep)
	if not okt then warn("[MovementItemsClient] tramp: " .. tostring(et)) end
	local okv, ev2 = pcall(MC.ventStep)
	if not okv then warn("[MovementItemsClient] vent: " .. tostring(ev2)) end
	local okz, ez = pcall(MC.zipGrab)
	if not okz then warn("[MovementItemsClient] zip: " .. tostring(ez)) end
	if claw then local ok2, e2 = pcall(MC.clawStep) if not ok2 then warn("[MovementItemsClient] claws: " .. tostring(e2)) endClaw(nil, "err") claw = nil end end
	if moonS then local ok3, e3 = pcall(MC.moonStep) if not ok3 then warn("[MovementItemsClient] moon: " .. tostring(e3)) endMoon() end end
	if walkS then local ok4, e4 = pcall(MC.walkStep) if not ok4 then warn("[MovementItemsClient] airwalk: " .. tostring(e4)) endWalk("err") end end
	if helmS then local ok5, e5 = pcall(MC.helmStep) if not ok5 then warn("[MovementItemsClient] helmet: " .. tostring(e5)) helmS = nil end end
end)
player.CharacterAdded:Connect(function() mv = nil airj = nil claw = nil moonS = nil endWalk("respawn") helmS = nil end)
-- Climbing Claws: jump while clinging = kick off the wall (up and away)
UIS.JumpRequest:Connect(function()
	local c = claw
	if not c or c.state ~= "cling" then return end
	local _, root = myParts()
	if not root then return end
	local P = c.plan
	local n = c.wallN
	endClaw(n * P.kick + Vector3.new(0, P.kickUp, 0), "kick")
	c.noUntil = now() + 0.45
	E.burst(root.Position, colorOf(c.id), 0.5, n)
	E.sound("Whoosh", root, 0.6, 1.3)
end)

-- ===================== the server's orders for MY body =====================
local localCloud = nil
if moveEv then
	moveEv.OnClientEvent:Connect(function(plan)
		if type(plan) ~= "table" then return end
		if plan.k == "refused" then
			MC.stats.refused += 1
			if plan.id then Lab.readyAt[plan.id] = 0 end
			local _, root = myParts()
			if root then E.word(root, plan.text or "Can't!", Color3.fromRGB(255, 120, 120), false) end
			if localCloud and localCloud.Parent then localCloud:Destroy() end
			return
		end
		if plan.k == "tp" then
			local _, root = myParts()
			if root and Core.finite(plan.to) then
				endMove(nil, "replaced")
				local face = Core.unitFlat(plan.face or root.CFrame.LookVector)
				root.CFrame = CFrame.lookAt(plan.to, plan.to + face)
				root.AssemblyLinearVelocity = Vector3.zero
			end
			return
		end
		local ok, err = pcall(MC.startMove, plan)
		if not ok then warn("[MovementItemsClient] start: " .. tostring(err)) end
	end)
end

-- ===================== per item: fire (send), aim (marker), equip / unequip =====================
local AIMED = { mv_blink = true, mv_cloud = true, mv_cannon = true, mv_jet = true, mv_dash = true, mv_zip = true, mv_warp = true, mv_stairs = true, mv_vent = true, mv_tramp = true, mv_ladder = true, mv_swing = true }
local lastAim = { t = 0 }
local function noGo(c, text)
	Lab.readyAt[c.id] = 0
	local _, root = myParts()
	if root then E.word(root, text, Color3.fromRGB(255, 120, 120), false) end
	E.sound("Squeak", root, 0.4, 0.8)
end
local function send(c, extra)
	local origin, dir = MC.aimRay()
	local root = rootOf(player.Character)
	local a = { phase = "release", dir = dir, origin = origin, pos = root and root.Position or nil }
	if extra then for k, v in pairs(extra) do a[k] = v end end
	MC.stats.sent += 1
	pcall(function() if Cross then Cross.pulse() end end) -- Nov 5: fire pop on the shared crosshair
	api.send(c.id, a)
	return origin, dir
end
local function equipAim(c)
	if AIMED[c.def.lab.mech] and Cross and Cross.acquire then pcall(Cross.acquire, "Mv_" .. c.id) end
end
local function unequipAim(c)
	if Cross and Cross.release then pcall(Cross.release, "Mv_" .. c.id) end
	hideMarkers()
end
local function myRoot() local _, r = myParts() return r end

-- the marker spots, computed with the server's own functions (MovementCore), ~30 times a second
local function spotFor(c, root)
	local t = now()
	if lastAim.c == c and t - lastAim.t < 0.033 then return lastAim.res end
	local origin, dir = MC.aimRay()
	if not origin then return nil end
	local T, mech, res = c.def.lab, c.def.lab.mech, nil
	if mech == "mv_blink" then
		local s = Core.blinkSpot(castLocal, root.Position, origin, dir, T)
		res = s and { spot = s } or nil
	elseif mech == "mv_cannon" then
		local s, d = Core.cannonSpot(castLocal, root.Position, origin, dir, T)
		res = s and { spot = s, dist = d } or nil
	elseif mech == "mv_cloud" then
		local s, under = Core.cloudSpot(castLocal, root.Position, origin, dir, T)
		res = s and { spot = s, under = under } or nil
	elseif mech == "mv_pillar" then
		local s, under = Core.cloudSpot(castLocal, root.Position, origin, dir, T)
		res = s and { spot = s, under = under } or nil
	elseif mech == "mv_swing" then
		local plan, why = Core.swingPlan(castLocal, root.Position, Core.unitFlat(dir, root.CFrame.LookVector), T)
		res = plan and { plan = plan } or { why = why }
	elseif mech == "mv_ladder" then
		local plan, why = Core.ladderPlan(castLocal, root.Position, Core.unitFlat(dir, root.CFrame.LookVector), T)
		res = plan and { plan = plan } or { why = why }
	elseif mech == "mv_tramp" then
		local s = Core.blinkSpot(castLocal, root.Position, origin, dir, T) or Core.groundAt(castLocal, root.Position, root.Position.Y - 1.5, 4.5)
		res = { spot = s }
	elseif mech == "mv_vent" then
		local top = Core.cloudSpot(castLocal, root.Position, origin, dir, T)
		res = { top = top }
	elseif mech == "mv_zip" then
		local plan, why = Core.zipPlan(castLocal, root.Position, origin, dir, T)
		res = plan and { plan = plan } or { why = why }
	elseif mech == "mv_warp" then
		local gA = Core.groundAt(castLocal, root.Position, root.Position.Y - 1.5, 4.5)
		local s = gA and Core.blinkSpot(castLocal, root.Position, origin, dir, T)
		if not gA then res = { why = "Stand on a pillar first!" }
		elseif not s or flat(s - gA).Magnitude < T.minDist then res = { why = "Aim further away!" }
		else res = { spot = s } end
	elseif mech == "mv_stairs" then
		local look = Core.unitFlat(dir, flat(root.CFrame.LookVector).Unit)
		local plan, why = Core.stairsPlan(castLocal, root.Position, look, T)
		res = plan and { plan = plan } or { why = why }
	elseif mech == "mv_bridge" then
		local look = Core.unitFlat(dir, flat(root.CFrame.LookVector).Unit)
		local span, why = Core.bridgeSpan(castLocal, root.Position, look, T)
		res = span and { span = span } or { why = why }
	end
	lastAim.c, lastAim.t, lastAim.res = c, t, res
	return res
end
MC.spotFor = spotFor

local EXT = {}
EXT.mv_blink = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r then return noGo(c, "No ground there!") end
		api.playSwing(c)
		E.sound("Warp", api.handleOf(c.tool), 0.6, 1.3)
		send(c)
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r then hideMarkers() return end
		landMarker(r.spot, 1.8, ok)
		local g = mpart("Ghost", Enum.PartType.Block)
		g.Size = Vector3.new(1.6, 4.6, 0.9)
		local face = Core.unitFlat(r.spot - root.Position)
		g.CFrame = CFrame.lookAt(r.spot + Vector3.new(0, 2.4, 0), r.spot + Vector3.new(0, 2.4, 0) + face)
		g.Color = colorOf(c.id)
		g.Transparency = ok and 0.72 or 0.9
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_cannon = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r then return noGo(c, "No pillar there!") end
		api.playSwing(c)
		send(c)
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r then hideMarkers() return end
		local T = c.def.lab
		local to = r.spot + Vector3.new(0, 3.05, 0)
		local h = Core.arcApex(T, r.dist)
		local pts = {}
		for i = 1, 18 do pts[i] = Core.arcPos(root.Position, to, h, i / 19) - Vector3.new(0, 2.2, 0) end
		dots(pts, ok)
		landMarker(r.spot, 2.4, ok)
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_cloud = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r then return noGo(c, "Can't put a cloud there!") end
		api.playSwing(c)
		E.sound("BubblePop", api.handleOf(c.tool), 0.7, 0.8)
		if r.under then -- falling: a local copy of the cloud appears this frame (the server's lands ~a ping later)
			local T = c.def.lab
			local p = Instance.new("Part")
			p.Name = "MvCloudLocal"
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(T.thick, T.size, T.size)
			p.CFrame = CFrame.new(r.spot - Vector3.new(0, T.thick / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
			p.Anchored = true p.CanCollide = true p.CanTouch = false p.CanQuery = false
			p.Material = Enum.Material.SmoothPlastic p.Color = WHITE p.Transparency = 0.1
			p.Parent = aimParent()
			localCloud = p
			Debris:AddItem(p, 2.5)
		end
		send(c)
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r then hideMarkers() return end
		local T = c.def.lab
		local p = disc("CloudGhost", r.spot - Vector3.new(0, 0.07, 0), T.size / 2, ok, ok and 0.78 or 0.9)
		p.Size = Vector3.new(T.thick, T.size, T.size)
		p.CFrame = CFrame.new(r.spot - Vector3.new(0, T.thick / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		p.Material = Enum.Material.SmoothPlastic
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_pillar = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r then return noGo(c, "Can't pop a pillar there!") end
		api.playSwing(c)
		E.sound("BubblePop", api.handleOf(c.tool), 0.7, 0.7)
		if r.under then -- falling: a local copy appears this frame (the server's lands ~a ping later)
			local T = c.def.lab
			local p = Instance.new("Part")
			p.Name = "MvPillarLocal"
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(T.thick, T.size, T.size)
			p.CFrame = CFrame.new(r.spot - Vector3.new(0, T.thick / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
			p.Anchored = true p.CanCollide = true p.CanTouch = false p.CanQuery = false
			p.Material = Enum.Material.Sand p.Color = Color3.fromRGB(222, 200, 150)
			p.Parent = aimParent()
			localCloud = p
			Debris:AddItem(p, 2.5)
		end
		send(c)
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r then hideMarkers() return end
		local T = c.def.lab
		local p = disc("PillarGhost", r.spot - Vector3.new(0, 0.07, 0), T.size / 2, ok, ok and 0.78 or 0.9)
		p.Size = Vector3.new(T.thick, T.size, T.size)
		p.CFrame = CFrame.new(r.spot - Vector3.new(0, T.thick / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		p.Material = Enum.Material.Sand
		p.Color = ok and Color3.fromRGB(222, 200, 150) or Color3.fromRGB(170, 170, 170)
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_bridge = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r or not r.span then return noGo(c, (r and r.why == "blocked") and "Something's in the way!" or "Face a gap to lay a bridge!") end
		api.playSwing(c)
		send(c)
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r or not r.span then hideMarkers() return end
		local T = c.def.lab
		local a, b = r.span.from, r.span.to
		local L = (b - a).Magnitude
		local p = mpart("BridgeGhost", Enum.PartType.Block)
		p.Size = Vector3.new(T.width, 0.12, L)
		p.CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.08, 0), b + Vector3.new(0, 0.08, 0))
		p.Material = Enum.Material.SmoothPlastic
		p.Color = r.span.reached and WHITE or Color3.fromRGB(170, 170, 170) -- Nov 2 day: grey (not orange) when the plank falls short
		p.Transparency = ok and 0.72 or 0.9
		if r.span.reached then landMarker(b, 1.4, ok) else disc("Land", b, 0.01, ok, 1) disc("LandDot", b, 0.01, ok, 1) end
	end,
	equip = equipAim, unequip = unequipAim,
}
local function simpleFire(sound, pitch)
	return function(c)
		if not myRoot() then return end
		api.playSwing(c)
		E.sound(sound, api.handleOf(c.tool), 0.7, pitch)
		send(c)
	end
end
EXT.mv_spring = { fire = simpleFire("Boing", 0.9), equip = equipAim, unequip = unequipAim }
EXT.mv_dash = { fire = simpleFire("Whoosh", 1.2), equip = equipAim, unequip = unequipAim }
EXT.mv_jet = { fire = simpleFire("Rocket", 1.1), equip = equipAim, unequip = unequipAim }
EXT.mv_float = { fire = simpleFire("Squeak", 1.2), equip = equipAim, unequip = unequipAim }
EXT.mv_airjump = { fire = simpleFire("Drink", 1.3), equip = equipAim, unequip = unequipAim }
EXT.mv_recall = { fire = simpleFire("PowerUp", 1.2), equip = equipAim, unequip = unequipAim }
EXT.mv_pogo = { fire = simpleFire("Boing", 0.75), equip = equipAim, unequip = unequipAim }
EXT.mv_claws = { fire = simpleFire("Chain", 1.2), equip = equipAim, unequip = unequipAim }
EXT.mv_moon = { fire = simpleFire("Drink", 0.8), equip = equipAim, unequip = unequipAim }
-- day pass (Nov 2 2026): Stomp Boots (a thin white ring on the ground under you = where the shockwave lands, 7 studs),
-- Rewind Hourglass (no marker: it takes you back to where you stood ~3 s ago)
EXT.mv_stomp = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		if not groundBelow(root, c.def.lab.reach or 60) then return noGo(c, "No pillar under you!") end
		api.playSwing(c)
		E.sound("Whoosh", api.handleOf(c.tool), 0.7, 0.8)
		send(c)
	end,
	aim = function(c, root, ok)
		local r = groundBelow(root, c.def.lab.reach or 60)
		if not r then hideMarkers() return end
		-- day 2: a thin white ring at the shockwave's size (was a filled 14-stud disc that read as a fat white band)
		ringMarker("StompRing", r.Position, c.def.lab.radius or 7, ok)
		disc("LandDot", r.Position + Vector3.new(0, 0.01, 0), 0.45, ok, ok and 0.3 or 0.7)
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_rewind = { fire = simpleFire("PowerUp", 0.8), equip = equipAim, unequip = unequipAim }
-- day 2: Cloud Walkers / Bounce Helmet (no marker), Pole Vault (sends how fast you were running; the server caps it)
EXT.mv_airwalk = { fire = simpleFire("Wind", 1.3), equip = equipAim, unequip = unequipAim }
EXT.mv_helmet = { fire = simpleFire("Boing", 1.2), equip = equipAim, unequip = unequipAim }
EXT.mv_vault = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		if not groundBelow(root, 6) then return noGo(c, "Plant it on the ground!") end
		local v = root.AssemblyLinearVelocity
		api.playSwing(c)
		E.sound("Whoosh", api.handleOf(c.tool), 0.8, 0.9)
		send(c, { spd = Vector3.new(v.X, 0, v.Z).Magnitude })
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_stairs = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r or not r.plan then return noGo(c, (r and r.why == "air") and "Stand on something first!" or "Something's in the way!") end
		api.playSwing(c)
		send(c)
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r or not r.plan then hideMarkers() return end
		local T = c.def.lab
		local _, A, B = Core.stairsParts(r.plan, T)
		local p = mpart("StairGhost", Enum.PartType.Block)
		p.Size = Vector3.new(T.width, 0.12, (B - A).Magnitude)
		p.CFrame = CFrame.lookAt((A + B) / 2 + Vector3.new(0, 0.08, 0), B + Vector3.new(0, 0.08, 0))
		p.Material = Enum.Material.SmoothPlastic
		p.Color = WHITE
		p.Transparency = ok and 0.72 or 0.9
		landMarker(B, 1.4, ok)
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_zip = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r or not r.plan then
			local msg = ({ air = "Stand on a pillar first!", uphill = "Ziplines only go across or down!", blocked = "Something's in the way!" })[r and r.why or ""] or "No pillar there!"
			return noGo(c, msg)
		end
		api.playSwing(c)
		E.sound("Sling", api.handleOf(c.tool), 0.7, 1.1)
		send(c)
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r or not r.plan then hideMarkers() return end
		local pts = {}
		for i = 1, 18 do pts[i] = root.Position:Lerp(r.plan.bR, i / 19) + Vector3.new(0, r.plan.b.Y - r.plan.bR.Y, 0) end
		dots(pts, ok)
		landMarker(r.plan.groundB, 1.8, ok)
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_warp = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r or not r.spot then return noGo(c, (r and r.why) or "No ground there!") end
		api.playSwing(c)
		E.sound("Warp", api.handleOf(c.tool), 0.6, 1.5)
		send(c)
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r or not r.spot then hideMarkers() return end
		landMarker(r.spot, c.def.lab.radius, ok)
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_vent = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r or not r.top then return noGo(c, "Can't put a vent there!") end
		api.playSwing(c)
		E.sound("Wind", api.handleOf(c.tool), 0.6, 1.2)
		send(c)
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r or not r.top then hideMarkers() return end
		landMarker(r.top, c.def.lab.radius, ok)
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_board = { fire = simpleFire("Whoosh", 0.8), equip = equipAim, unequip = unequipAim }
EXT.mv_tramp = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r or not r.spot then return noGo(c, "Needs ground!") end
		api.playSwing(c)
		local flag=RS:FindFirstChild("Options123Nov12")
        if flag and flag.Value then
         task.delay(.09,function() if c.tool and c.tool.Parent==player.Character then send(c) end end)
        else E.sound("Boing", api.handleOf(c.tool), 0.6, 1.1) send(c) end
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r or not r.spot then hideMarkers() return end
		landMarker(r.spot, c.def.lab.radius, ok)
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_ladder = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r or not r.plan then
			return noGo(c, ({ air = "Stand on a pillar first!", noedge = "Face the edge!", blocked = "Something's in the way!" })[r and r.why or ""] or "Face the edge!")
		end
		api.playSwing(c)
		E.sound("Whip", api.handleOf(c.tool), 0.6, 0.9)
		send(c)
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r or not r.plan then hideMarkers() return end
		landMarker(r.plan.edgeP, 1.4, ok)
	end,
	equip = equipAim, unequip = unequipAim,
}
EXT.mv_swing = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local r = spotFor(c, root)
		if not r or not r.plan then
			return noGo(c, ({ air = "Stand on a pillar first!", noedge = "Face the edge!", noground = "No pillar in reach!", blocked = "Something's in the way!" })[r and r.why or ""] or "No pillar in reach!")
		end
		api.playSwing(c)
		E.sound("Whip", api.handleOf(c.tool), 0.7, 1.0)
		send(c)
	end,
	aim = function(c, root, ok)
		local r = spotFor(c, root)
		if not r or not r.plan then hideMarkers() return end
		local pts = {}
		for i = 1, 18 do pts[i] = Core.swingPos(r.plan, i / 19) end
		dots(pts, ok)
		landMarker(r.plan.landing, 1.8, ok)
	end,
	equip = equipAim, unequip = unequipAim,
}
for k, x in pairs(EXT) do Lab.ext[k] = x end
MC.EXT = EXT

-- ===================== effects everyone sees (announced by the server on LabItemsFX) =====================
local live = {} -- markers / decorations to clean up
H.mvBlink = function(id, char, from, to)
	local col = colorOf(id)
	E.flash(from, col, 1)
	E.burst(from, col, 1)
	E.ring(from - Vector3.new(0, 2.8, 0), 3, col)
	E.flash(to, col, 1.1)
	E.burst(to, col, 1.1, Vector3.new(0, 1, 0))
	E.ring(to - Vector3.new(0, 2.8, 0), 3.5, col)
	if V and V.beam then V.beam(from, to, col, 0.5, 0.2) elseif FX.bolt then pcall(FX.bolt, from, to, col, 0.35, 6) end
	E.sound("Warp", to, 0.9, 1.15)
	if isMe(char) and FX.tint then FX.tint(Color3.fromRGB(220, 190, 255), 0.18) end
end
H.mvUse = function(id, char, kind, dur, dir)
	local root = rootOf(char)
	if not root then return end
	local col = colorOf(id)
	local feet = root.Position - Vector3.new(0, 3, 0)
	if kind == "spring" then
		E.dust(feet, 1.2)
		E.burst(feet, col, 0.8, Vector3.new(0, 1, 0))
		E.ring(feet, 4, col)
		E.sound("Boing", feet, 1, 0.8)
	elseif kind == "dash" then
		if V and V.muzzle and dir then V.muzzle(root.Position, -dir, col, 1) else E.burst(root.Position, col, 0.7) end
		E.sound("Whoosh", root, 0.9, 1.25)
	elseif kind == "jet" then
		E.sound("Rocket", root, 0.9, 1.05)
		E.dust(feet, 0.9)
		if not lowFx() then
			local at = Instance.new("Attachment")
			at.Position = Vector3.new(0, -0.6, 0.9)
			at.Parent = root
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = FX.TEX.glow
			pe.Color = ColorSequence.new(Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 110, 30))
			pe.LightEmission = 1
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) })
			pe.Lifetime = NumberRange.new(0.15, 0.3)
			pe.Rate = 70
			pe.Speed = NumberRange.new(14, 22)
			pe.EmissionDirection = Enum.NormalId.Bottom
			pe.SpreadAngle = Vector2.new(12, 12)
			pe.Parent = at
			task.delay(dur or 1, function() pe.Enabled = false end)
			Debris:AddItem(at, (dur or 1) + 0.5)
		end
	elseif kind == "float" then
		E.sound("Squeak", root, 0.8, 1.3)
		-- three balloons tied above the floater (look only, follow the root)
		local m = Instance.new("Model")
		m.Name = "MvBalloons"
		local cols = { Color3.fromRGB(255, 90, 160), Color3.fromRGB(90, 200, 255), Color3.fromRGB(255, 214, 60) }
		local offs = { Vector3.new(-1.4, 6.2, 0), Vector3.new(1.3, 6.6, 0.4), Vector3.new(0, 7.4, -0.6) }
		local parts = {}
		for i = 1, 3 do
			local b = Instance.new("Part")
			b.Name = "Balloon" b.Size = Vector3.new(2.2, 2.6, 2.2) b.Color = cols[i]
			local bm = Instance.new("SpecialMesh") bm.MeshType = Enum.MeshType.Sphere bm.Parent = b
			b.Material = Enum.Material.SmoothPlastic b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false
			b.Parent = m
			local s = Instance.new("Part")
			s.Size = Vector3.new(0.06, 1, 0.06) s.Color = WHITE s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false
			s.Parent = m
			parts[i] = { b = b, s = s, off = offs[i] }
		end
		m.Parent = workspace
		local t0 = now()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = now() - t0
			if not root.Parent or t > (dur or 6) or not m.Parent then
				conn:Disconnect()
				if m.Parent then
					for _, q in ipairs(parts) do E.burst(q.b.Position, q.b.Color, 0.4) end
					E.sound("BubblePop", root, 0.8, 1.1)
					m:Destroy()
				end
				return
			end
			for i, q in ipairs(parts) do
				local bob = Vector3.new(math.sin(t * 2 + i) * 0.3, math.sin(t * 3 + i * 2) * 0.25, 0)
				local bp = root.Position + q.off + bob
				q.b.CFrame = CFrame.new(bp)
				local hand = root.Position + Vector3.new(0, 1.2, 0)
				local mid = (bp - Vector3.new(0, 1.3, 0) + hand) / 2
				local len = (bp - Vector3.new(0, 1.3, 0) - hand).Magnitude
				q.s.Size = Vector3.new(0.06, 0.06, len)
				q.s.CFrame = CFrame.lookAt(mid, hand)
			end
		end)
		live[char] = live[char] or {}
		live[char].balloons = m
	elseif kind == "airjump" then
		E.sound("Boing", root, 0.7, 1.5)
		E.burst(root.Position, col, 0.7)
		E.word(root, "x4 JUMPS!", col, false)
	elseif kind == "arc" then
		E.sound("Boom", root, 0.9, 1.1)
		E.flash(root.Position, Color3.fromRGB(255, 200, 120), 1)
		E.dust(feet, 1.3)
		if V and V.smoke then V.smoke(feet, Color3.fromRGB(120, 120, 130), 1.4) end
		task.delay(dur or 1, function()
			local r = rootOf(char)
			if r then E.dust(r.Position - Vector3.new(0, 3, 0), 1.2) E.sound("Pan", r, 0.5, 0.8) end
		end)
	end
	if kind ~= "float" and kind ~= "airjump" and not isMe(char) then
		local tr = E.trail(root, col, 1.1, 0.3)
		if tr then task.delay(math.min(dur or 1, 2), function() pcall(function() tr:Destroy() end) end) end
	end
end
-- a hit pops the balloons for everyone
RunService.Heartbeat:Connect(function()
	for char, l in pairs(live) do
		if l.balloons and l.balloons.Parent then
			local r = rootOf(char)
			if not r or r:FindFirstChild("SOPItemKnock") then
				for _, q in ipairs(l.balloons:GetChildren()) do if q.Name == "Balloon" then E.burst(q.Position, q.Color, 0.4) end end
				E.sound("BubblePop", r or l.balloons:GetChildren()[1], 1, 1)
				l.balloons:Destroy()
			end
		else
			live[char] = nil
		end
	end
end)

-- CLOUD: puffs dressed around the server's cloud disc, a flicker before it goes, a poof
local cloudDeco = {}
H.mvCloud = function(id, char, part, top, size, life, warn, under)
	if localCloud and localCloud.Parent then localCloud:Destroy() localCloud = nil end
	if typeof(part) ~= "Instance" then return end
	E.sound("BubblePop", top, 0.9, 0.7)
	E.dust(top, 1.4)
	local m = Instance.new("Model")
	m.Name = "MvCloudDeco"
	local n = lowFx() and 5 or 8
	for i = 1, n do
		local ang = (i / n) * math.pi * 2
		local r = size * 0.36
		local b = Instance.new("Part")
		local sm = Instance.new("SpecialMesh") sm.MeshType = Enum.MeshType.Sphere sm.Parent = b -- (an egg-shaped puff)
		local s = size * (0.36 + 0.08 * math.sin(i * 1.7))
		b.Size = Vector3.new(s, s * 0.62, s)
		b.CFrame = CFrame.new(top + Vector3.new(math.cos(ang) * r, -0.55 - 0.2 * math.cos(i * 2.3), math.sin(ang) * r))
		b.Color = Color3.fromRGB(255, 255, 255)
		b.Material = Enum.Material.SmoothPlastic
		b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false
		b.Parent = m
	end
	m.Parent = workspace
	cloudDeco[part] = m
	local t0 = now()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		if not part.Parent or t > life + 1 then
			conn:Disconnect()
			if m.Parent then m:Destroy() end
			cloudDeco[part] = nil
			return
		end
		if t > life - warn then
			local blink = (math.floor(t * 8) % 2 == 0) and 0.45 or 0.05
			for _, b in ipairs(m:GetChildren()) do b.Transparency = blink end
		end
	end)
end
H.mvCloudEnd = function(id, part)
	if typeof(part) ~= "Instance" then return end
	local pos = part:IsA("BasePart") and part.Position or nil
	local m = cloudDeco[part]
	if m and m.Parent then m:Destroy() end
	cloudDeco[part] = nil
	if pos then
		E.dust(pos, 1.6)
		E.sound("BubblePop", pos, 0.6, 1.2)
	end
end

-- PILLAR POP: a sandy ring and a splash where it rises; it blinks sandy before it sinks back
local pillarDeco = setmetatable({}, { __mode = "k" })
H.mvPillar = function(id, char, part, top, size, life, warn, under)
	if localCloud and localCloud.Parent then localCloud:Destroy() localCloud = nil end
	if typeof(part) ~= "Instance" then return end
	E.sound("BubblePop", top, 1.0, 0.6)
	E.dust(top, 1.6)
	local m = Instance.new("Model")
	m.Name = "MvPillarDeco"
	local n = lowFx() and 4 or 6
	for i = 1, n do
		local ang = (i / n) * math.pi * 2
		local r = size * 0.55
		local b = Instance.new("Part")
		local sm = Instance.new("SpecialMesh") sm.MeshType = Enum.MeshType.Sphere sm.Parent = b
		local s = size * 0.22
		b.Size = Vector3.new(s, s * 0.6, s)
		b.CFrame = CFrame.new(top + Vector3.new(math.cos(ang) * r, -0.4, math.sin(ang) * r))
		b.Color = Color3.fromRGB(120, 200, 255) -- the splash ring
		b.Material = Enum.Material.SmoothPlastic
		b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false
		b.Transparency = 0.35
		b.Parent = m
	end
	m.Parent = workspace
	pillarDeco[part] = m
	local t0 = now()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		if not part.Parent or t > life + 1 then
			conn:Disconnect()
			if m.Parent then m:Destroy() end
			pillarDeco[part] = nil
			return
		end
		if t > life - warn then
			local blink = (math.floor(t * 8) % 2 == 0) and 0.7 or 0.3
			if part:IsA("BasePart") then part.Transparency = blink end
		end
	end)
end
H.mvPillarEnd = function(id, part)
	if typeof(part) ~= "Instance" then return end
	local pos = part:IsA("BasePart") and part.Position or nil
	local m = pillarDeco[part]
	if m and m.Parent then m:Destroy() end
	pillarDeco[part] = nil
	if pos then
		E.dust(pos, 1.8)
		E.sound("BubblePop", pos, 0.8, 1.1)
	end
end

-- BRIDGE: thunk at both ends; the planks fall away when it breaks
H.mvBridge = function(id, char, model, from, to, life, warn, reached)
	E.dust(from, 1.1)
	E.dust(to, 1.1)
	E.sound("BatHit", from, 0.8, 0.7)
	task.delay(0.12, function() E.sound("BatHit", to, 0.7, 0.8) end)
	if typeof(model) == "Instance" and life and warn then
		task.delay(math.max(0, life - warn), function()
			if model.Parent then
				E.sound("Squeak", (from + to) / 2, 0.7, 0.55)
				for _, p in ipairs(model:GetChildren()) do
					if p:IsA("BasePart") and p.Name ~= "Deck" then p.Color = p.Color:Lerp(Color3.fromRGB(90, 60, 35), 0.4) end
				end
			end
		end)
	end
end
H.mvBridgeEnd = function(id, model)
	if typeof(model) ~= "Instance" then return end
	local n = 0
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "Deck" and p.Size.X > 3 and n < (lowFx() and 6 or 14) then
			n += 1
			local q = p:Clone()
			q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false
			q.Parent = workspace
			q.AssemblyLinearVelocity = Vector3.new(math.random(-6, 6), math.random(2, 10), math.random(-6, 6))
			q.AssemblyAngularVelocity = Vector3.new(math.random(-5, 5), math.random(-5, 5), math.random(-5, 5))
			Debris:AddItem(q, 1.6)
		end
	end
	local deck = model:FindFirstChild("Deck")
	if deck then E.sound("BatHit", deck.Position, 0.8, 0.55) E.dust(deck.Position, 1.2) end
end

-- RECALL BELL: a golden beacon on the marked spot (everyone sees it), the chime, the warp
local beacons = {}
local function clearBeacon(char)
	local b = beacons[char]
	beacons[char] = nil
	if b and b.Parent then b:Destroy() end
end
-- OFFLINE ROUTE REWORK: beacon follows support-local mark, same destination the server resolves.
local movingBeacons=setmetatable({}, {__mode="k"})
local beaconAcc=0
RunService.Heartbeat:Connect(function(dt)
	beaconAcc+=dt if beaconAcc<0.05 then return end beaconAcc=0
	for char,b in pairs(movingBeacons) do
		local m=beacons[char]
		if not m or not m.Parent or not b.part.Parent then
			movingBeacons[char]=nil if m then clearBeacon(char) end
		else
			local pos=b.part.CFrame:PointToWorldSpace(b.localPos)
			local shift=pos-b.pos
			for _,p in ipairs(m:GetChildren()) do if p:IsA("BasePart") then p.CFrame=p.CFrame+shift end end
			b.pos=pos
		end
	end
end)

H.mvMark = function(id, char, pos, window, ownerId, support, localPos)
	clearBeacon(char)
	local col = colorOf(id)
	local m = Instance.new("Model")
	m.Name = "MvBeacon"
	local beam = Instance.new("Part")
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(9, 0.5, 0.5)
	beam.CFrame = CFrame.new(pos + Vector3.new(0, 4.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	beam.Material = Enum.Material.Neon beam.Color = col beam.Transparency = 0.55
	beam.Anchored = true beam.CanCollide = false beam.CanQuery = false beam.CanTouch = false beam.CastShadow = false
	beam.Parent = m
	local ring = beam:Clone()
	ring.Size = Vector3.new(0.1, 4, 4)
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Transparency = 0.5
	ring.Parent = m
	m.Parent = workspace
	beacons[char] = m
	if typeof(support)=="Instance" and support:IsA("BasePart") and typeof(localPos)=="Vector3" then movingBeacons[char]={part=support,localPos=localPos,pos=pos} end
	E.ring(pos, 3.5, col)
	E.sound("PowerUp", pos, 0.6, 1.4)
	task.delay(window or 15, function() if beacons[char] == m then clearBeacon(char) end end)
end
H.mvMarkEnd = function(id, char) clearBeacon(char) end
H.mvChime = function(id, char, windup)
	local root = rootOf(char)
	if not root then return end
	local col = colorOf(id)
	E.sound("PowerUp", root, 0.9, 1.6)
	E.burst(root.Position, col, 0.7)
	E.ring(root.Position, 2.5, col, Vector3.new(0, 0, 1))
end
H.mvRecall = function(id, char, from, to)
	clearBeacon(char)
	local col = colorOf(id)
	E.flash(from, col, 1)
	E.burst(from, col, 1)
	E.flash(to, col, 1.1)
	E.burst(to, col, 1.1, Vector3.new(0, 1, 0))
	E.ring(to - Vector3.new(0, 2.8, 0), 3.5, col)
	E.sound("Warp", to, 0.9, 0.95)
	if isMe(char) and FX.tint then FX.tint(Color3.fromRGB(255, 240, 180), 0.2) end
end


-- day pass: Stomp Boots' landing (everyone sees it): a dust ring the size of the shockwave, a thud, a shake if it's near you
H.mvStomp = function(id, char, spot, radius)
	if typeof(spot) ~= "Vector3" then return end
	local col = colorOf(id)
	radius = radius or 7
	E.sound("Boom", spot, 0.9, 1.1)
	E.dust(spot + Vector3.new(0, 0.5, 0), 1.4)
	E.ring(spot + Vector3.new(0, 0.2, 0), radius, WHITE)
	E.burst(spot + Vector3.new(0, 0.6, 0), col, 0.8, Vector3.new(0, 1, 0))
	pcall(function()
		local cam = workspace.CurrentCamera
		if cam and FX.shake and (cam.CFrame.Position - spot).Magnitude < 40 then FX.shake(0.25, 0.3) end
	end)
end

-- ===================== round 2 effects (lane itemsM2) =====================
do
	local baseUse = H.mvUse
	local pogoLook = {} -- [char] = the pogo stick model under that rider
	local function attachLook(root, dur, build)
		-- a look-only model that follows a fighter's root for `dur` seconds (everyone sees it)
		local m = Instance.new("Model")
		m.Name = "MvAttached"
		local parts = build(m)
		m.Parent = workspace
		local t0 = now()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			if not root.Parent or not m.Parent or now() - t0 > dur then
				conn:Disconnect()
				if m.Parent then m:Destroy() end
				return
			end
			for _, q in ipairs(parts) do q.p.CFrame = root.CFrame * q.off end
		end)
		return m
	end
	local function lookPart(m, size, color, mat, shape)
		local p = Instance.new("Part")
		p.Size = size p.Color = color p.Material = mat or Enum.Material.SmoothPlastic
		if shape then p.Shape = shape end
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Parent = m
		return p
	end
	-- HOVER BOARD look (Nov 8, from the owner's "Hoverboard System" video): a red skate-shape deck with black flame
	-- streaks, rounded kicked nose and tail, two glowing blue hover rings underneath (nose + tail) with a soft glow on
	-- the ground, thin white trails off the tail, a gentle hover bob (0.15 studs), a bank into turns and a nose-up on an
	-- ollie, a low hover hum that rises with speed, a smoke puff when you hop on and off. LOOK ONLY: the ride itself
	-- (6 s, speed 38, hover 3.3, steering, ollie, a hit knocks you off) is unchanged in stepMove / the server.
	local BRD = { red = Color3.fromRGB(214, 38, 46), redDk = Color3.fromRGB(150, 22, 30), black = Color3.fromRGB(22, 22, 28),
		metal = Color3.fromRGB(58, 60, 70), blue = Color3.fromRGB(60, 175, 255), blueHot = Color3.fromRGB(170, 230, 255) }
	local function boardLook(char, root, dur)
		local TS = game:GetService("TweenService")
		local BOARD_RED, BOARD_RED_DK, BOARD_BLACK, BOARD_METAL, BOARD_BLUE, BOARD_BLUE_HOT = BRD.red, BRD.redDk, BRD.black, BRD.metal, BRD.blue, BRD.blueHot
		local hum = char:FindFirstChildOfClass("Humanoid")
		local yBase = -((hum and MC.standH and MC.standH(root, hum)) or 3) - 0.12
		local m = Instance.new("Model")
		m.Name = "MvHoverBoard"
		local parts = {}
		local function add(size, color, off, mat, shape, tr)
			local p = lookPart(m, size, color, mat, shape)
			p.Transparency = 1
			table.insert(parts, { p = p, off = off, tr = tr or 0 })
			return p
		end
		local CY = CFrame.Angles(0, 0, math.rad(90)) -- a cylinder standing up (its axis on Y): a disc
		-- Nov 9 p2: the deck, flames and thruster housings are one Blender mesh (ReplicatedStorage.N9Meshes.board, approved
		-- upload) when it is there; the glowing rings, cores, trails and glow stay as they were. Parts are the fallback.
		local bm = nil
		local bmSrc = game:GetService("ReplicatedStorage"):FindFirstChild("N9Meshes")
		bmSrc = bmSrc and bmSrc:FindFirstChild("board")
		if bmSrc and bmSrc:IsA("MeshPart") then pcall(function() bm = bmSrc:Clone() end) end
		if bm then
			bm.Name = "BoardMesh"
			bm.Anchored = true bm.CanCollide = false bm.CanQuery = false bm.CanTouch = false bm.CastShadow = false
			bm.Transparency = 1
			bm.Parent = m
			-- Nov 11 item models (RS.ItemModelsNov11): the new board mesh lies along its own X, so it carries N11Rot (deg about Y)
			local n11r = bmSrc:GetAttribute("N11Rot")
			bm:SetAttribute("N11Rot", n11r)
			table.insert(parts, { p = bm, off = CFrame.new(bmSrc:GetAttribute("Off") or Vector3.zero) * CFrame.Angles(0, math.pi, 0) * (typeof(n11r) == "number" and CFrame.Angles(0, math.rad(n11r), 0) or CFrame.new()), tr = 0 })
		end
		if not bm then
		-- deck: the long middle, a dark under-layer, rounded nose/tail discs kicked up
		add(Vector3.new(2.3, 0.26, 3.8), BOARD_RED, CFrame.new(0, 0, 0))
		add(Vector3.new(2.36, 0.12, 3.9), BOARD_BLACK, CFrame.new(0, -0.17, 0), Enum.Material.Metal)
		add(Vector3.new(0.26, 2.3, 2.3), BOARD_RED, CFrame.new(0, 0.14, -2.0) * CFrame.Angles(math.rad(10), 0, 0) * CY, nil, Enum.PartType.Cylinder)
		add(Vector3.new(0.26, 2.3, 2.3), BOARD_RED, CFrame.new(0, 0.14, 2.0) * CFrame.Angles(math.rad(-10), 0, 0) * CY, nil, Enum.PartType.Cylinder)
		add(Vector3.new(0.12, 2.36, 2.36), BOARD_BLACK, CFrame.new(0, -0.01, -2.02) * CFrame.Angles(math.rad(10), 0, 0) * CY, Enum.Material.Metal, Enum.PartType.Cylinder)
		add(Vector3.new(0.12, 2.36, 2.36), BOARD_BLACK, CFrame.new(0, -0.01, 2.02) * CFrame.Angles(math.rad(-10), 0, 0) * CY, Enum.Material.Metal, Enum.PartType.Cylinder)
		-- black flame streaks painted on top (chevrons pointing to the nose) + a dark-red centre line
		add(Vector3.new(0.16, 0.04, 3.4), BOARD_BLACK, CFrame.new(0, 0.15, 0.1))
		for _, cz in ipairs({ { -1.35, 1.3 }, { -0.6, 1.2 }, { 0.15, 1.1 }, { 0.9, 0.95 } }) do
			add(Vector3.new(0.26, 0.04, cz[2]), BOARD_BLACK, CFrame.new(-0.42, 0.155, cz[1]) * CFrame.Angles(0, math.rad(-40), 0))
			add(Vector3.new(0.26, 0.04, cz[2]), BOARD_BLACK, CFrame.new(0.42, 0.155, cz[1]) * CFrame.Angles(0, math.rad(40), 0))
		end
		end
		-- the two hover thrusters: a metal housing, a glowing blue ring, a dark centre (so the ring reads as a ring)
		local glows = {}
		for _, z in ipairs({ -1.55, 1.55 }) do
			if not bm then add(Vector3.new(0.22, 1.5, 1.5), BOARD_METAL, CFrame.new(0, -0.32, z) * CY, Enum.Material.Metal, Enum.PartType.Cylinder) end
			local ring = add(Vector3.new(0.08, 1.85, 1.85), BOARD_BLUE, CFrame.new(0, -0.46, z) * CY, Enum.Material.Neon, Enum.PartType.Cylinder, 0.05)
			if not bm then add(Vector3.new(0.1, 1.25, 1.25), BOARD_BLACK, CFrame.new(0, -0.48, z) * CY, Enum.Material.Metal, Enum.PartType.Cylinder) end
			local core = add(Vector3.new(0.1, 0.55, 0.55), BOARD_BLUE_HOT, CFrame.new(0, -0.5, z) * CY, Enum.Material.Neon, Enum.PartType.Cylinder, 0.1)
			table.insert(glows, ring) table.insert(glows, core)
		end
		-- the soft blue glow the rings throw on the ground (placed by a ray each frame)
		local spot = lookPart(m, Vector3.new(0.05, 5, 5), BOARD_BLUE, Enum.Material.Neon, Enum.PartType.Cylinder)
		spot.Transparency = 1
		local light
		pcall(function()
			light = Instance.new("PointLight")
			light.Color = BOARD_BLUE light.Range = 9 light.Brightness = 0 light.Shadows = false
			light.Parent = parts[1].p
		end)
		-- thin white trails off the tail corners + a blue shimmer falling from the rings
		local trails = {}
		local low = lowFx()
		local tail = parts[1].p
		for _, x in ipairs({ -0.8, 0.8 }) do
			local tz = bm and -2.9 or 2.9 -- the mesh sits turned 180 deg about Y, so its own +Z is the board's nose
			local n11r = bm and bm:GetAttribute("N11Rot")
			local rq = typeof(n11r) == "number" and CFrame.Angles(0, -math.rad(n11r), 0) or CFrame.new()
			local a0 = Instance.new("Attachment") a0.Position = rq * Vector3.new(x, 0.06, tz) a0.Parent = tail
			local a1 = Instance.new("Attachment") a1.Position = rq * Vector3.new(x, -0.06, tz) a1.Parent = tail
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Color = ColorSequence.new(WHITE, BOARD_BLUE_HOT)
			tr.Transparency = NumberSequence.new(0.1, 1)
			tr.WidthScale = NumberSequence.new(1, 0.3)
			tr.Lifetime = 0.38
			tr.MinLength = 0.05
			tr.LightEmission = 0.6
			tr.FaceCamera = true
			tr.Enabled = false
			tr.Parent = tail
			table.insert(trails, tr)
		end
		local shimmer = {}
		if not low then
			for i = 1, 2 do
				local ring = glows[(i - 1) * 2 + 1]
				local pe = Instance.new("ParticleEmitter")
				pe.Texture = FX.TEX and FX.TEX.glow or ""
				pe.Color = ColorSequence.new(BOARD_BLUE_HOT, BOARD_BLUE)
				pe.LightEmission = 0.9
				pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0) })
				pe.Transparency = NumberSequence.new(0.35, 1)
				pe.Lifetime = NumberRange.new(0.18, 0.3)
				pe.Rate = 22
				pe.Speed = NumberRange.new(5, 8)
				pe.EmissionDirection = Enum.NormalId.Left -- the disc's axis points down after the 90 deg turn
				pe.SpreadAngle = Vector2.new(12, 12)
				pe.Enabled = false
				pe.Parent = ring
				table.insert(shimmer, pe)
			end
		end
		-- a low hover hum (the game's own GravHum sound), louder for the rider
		local hum2
		pcall(function()
			local s = Defs.Sounds and Defs.Sounds.GravHum
			if s and not low then
				hum2 = Instance.new("Sound")
				hum2.SoundId = s.id
				hum2.Looped = true
				hum2.Volume = (s.vol or 0.5) * (isMe(char) and 0.32 or 0.2)
				hum2.PlaybackSpeed = 0.8
				hum2.RollOffMinDistance = 8 hum2.RollOffMaxDistance = 90
				hum2.Parent = tail
				hum2:Play()
			end
		end)
		m.Parent = workspace
		do -- Nov 11 (RS.ItemFXNov11): new thruster glow, wind streaks, ribbon trail, hop on/off bursts; hides the old rings
			local N11 = MC.n11fx()
			if N11 and N11.boardRide then
				local okN, eN = pcall(N11.boardRide, m, char, root, dur, parts, glows, shimmer, bm)
				if not okN then warn("[MovementItemsClient] n11 board: " .. tostring(eN)) end
			end
		end
		-- hop on: a smoke puff, the board rises into place and lights up
		E.dust(root.Position + Vector3.new(0, yBase, 0), 1.1)
		local params = Core.params(Workspace, Players, { m, char })
		local t0 = now()
		local lastLook = flat(root.CFrame.LookVector)
		local roll, pitch, yawRate = 0, 0, 0
		local leaving = nil
		local conn
		local function finish()
			if conn then conn:Disconnect() conn = nil end
			if m.Parent then m:Destroy() end
		end
		local function leave(why)
			if leaving then return end
			leaving = now()
			for _, tr in ipairs(trails) do tr.Enabled = false end
			for _, pe in ipairs(shimmer) do pe.Enabled = false end
			if hum2 then pcall(function() TS:Create(hum2, TweenInfo.new(0.3), { Volume = 0 }):Play() end) end
			if root.Parent and why ~= "gone" then E.dust(root.Position + Vector3.new(0, yBase, 0), 0.9) end
			task.delay(0.4, finish)
		end
		m:SetAttribute("MvBoardStart", t0)
		local myMove = (isMe(char) and mv and mv.k == "board") and mv or nil
		conn = RunService.RenderStepped:Connect(function(dt)
			if not m.Parent then if conn then conn:Disconnect() conn = nil end return end
			if not root.Parent then leave("gone") finish() return end
			local t = now() - t0
			if not leaving then
				if t > (dur or 6) then leave("time")
				elseif isMe(char) then
					-- v951: the look belongs to ONE ride (the move that was running when it appeared, or the first board move
					-- within 1.5 s if the start arrived late); it leaves when THAT ride ends or another one replaces it.
					-- (Was: any moment after 0.35 s with no board move -> a late start made the board vanish mid-ride.)
					if not myMove and mv and mv.k == "board" then myMove = mv end
					if (myMove and mv ~= myMove) or (not myMove and t > 1.5) then leave("ended") end
				end
			end
			dt = math.clamp(dt or 1 / 60, 1 / 240, 0.1)
			-- bank into turns (from how fast the heading swings), nose up on an ollie / climb, nose down on a drop
			local look = flat(root.CFrame.LookVector)
			if look.Magnitude < 0.1 then look = lastLook end
			local cross = lastLook:Cross(look).Y
			local ang = math.asin(math.clamp(cross, -1, 1))
			lastLook = look
			yawRate = yawRate + ((ang / dt) - yawRate) * math.min(1, dt * 8)
			local vel = root.AssemblyLinearVelocity
			local spd = Vector3.new(vel.X, 0, vel.Z).Magnitude
			local wantRoll = math.clamp(yawRate * 0.11 * math.clamp(spd / 20, 0.3, 1.2), -0.42, 0.42)
			local wantPitch = math.clamp(vel.Y * 0.018, -0.22, 0.26)
			roll = roll + (wantRoll - roll) * math.min(1, dt * 7)
			pitch = pitch + (wantPitch - pitch) * math.min(1, dt * 6)
			local bob = math.sin(t * 2 * math.pi * 0.55) * 0.15
			-- in: rise 1.2 studs and fade in over 0.2 s; out: drop and fade over 0.35 s
			local fade, drop = 0, 0
			if t < 0.2 then fade = 1 - t / 0.2 drop = -1.2 * (1 - t / 0.2) end
			if leaving then local k = math.clamp((now() - leaving) / 0.35, 0, 1) fade = math.max(fade, k) drop = drop - 1.4 * k end
			local base = CFrame.new(root.Position) * CFrame.lookAt(Vector3.zero, look)
				* CFrame.new(0, yBase + bob + drop, 0) * CFrame.Angles(pitch, 0, roll)
			for _, q in ipairs(parts) do
				q.p.CFrame = base * q.off
				q.p.Transparency = q.tr + (1 - q.tr) * fade
			end
			local on = not leaving and t > 0.15
			for _, tr in ipairs(trails) do tr.Enabled = on and spd > 6 end
			for _, pe in ipairs(shimmer) do pe.Enabled = on end
			local pulse = 0.5 + 0.5 * math.sin(t * 9)
			for _, g in ipairs(glows) do g.Color = BOARD_BLUE:Lerp(BOARD_BLUE_HOT, 0.25 * pulse + math.clamp(spd / 38, 0, 1) * 0.35) end
			if light then light.Brightness = (1 - fade) * (1.6 + pulse * 0.6) end
			if hum2 and not leaving then hum2.PlaybackSpeed = 0.78 + math.clamp(spd / 38, 0, 1) * 0.45 + bob * 0.3 end
			-- the glow on the ground under the board (only when there is ground close below)
			local hit = Workspace:Raycast(base.Position, Vector3.new(0, -14, 0), params)
			if hit then
				local h = base.Position.Y - hit.Position.Y
				local s = 3.2 + h * 0.35
				spot.Size = Vector3.new(0.05, s, s)
				spot.CFrame = CFrame.new(hit.Position + hit.Normal * 0.06) * CFrame.lookAt(Vector3.zero, look) * CY
				spot.Transparency = 1 - (1 - fade) * math.clamp(0.42 - h * 0.025, 0, 0.42)
			else
				spot.Transparency = 1
			end
		end)
		Debris:AddItem(m, (dur or 6) + 3)
		return m
	end
	H.mvUse = function(id, char, kind, dur, dir)
		local root = rootOf(char)
		if kind ~= "pogo" and kind ~= "claws" and kind ~= "moon" and kind ~= "board" and kind ~= "swing" then return baseUse(id, char, kind, dur, dir) end
		if not root then return end
		local col = colorOf(id)
		local feet = root.Position - Vector3.new(0, 3, 0)
		if kind == "pogo" then
			E.sound("Boing", root, 0.9, 0.7)
			E.dust(feet, 0.9)
			-- the pogo stick under the rider: a pole, a spring, handles and a foot bar
			local m = attachLook(root, dur or 8, function(mm)
				local list = {}
				local function add(size, color, off, mat, shape) table.insert(list, { p = lookPart(mm, size, color, mat, shape), off = off }) end
				add(Vector3.new(0.35, 5.6, 0.35), Color3.fromRGB(255, 140, 40), CFrame.new(0, -1.6, -0.8))
				add(Vector3.new(2.2, 0.3, 0.3), Color3.fromRGB(40, 40, 50), CFrame.new(0, 1.1, -0.8))
				add(Vector3.new(2.0, 0.25, 0.6), Color3.fromRGB(40, 40, 50), CFrame.new(0, -3.1, -0.8))
				add(Vector3.new(0.9, 0.6, 0.6), Color3.fromRGB(200, 205, 215), CFrame.new(0, -3.75, -0.8) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Metal, Enum.PartType.Cylinder)
				add(Vector3.new(0.5, 0.5, 0.5), Color3.fromRGB(30, 30, 36), CFrame.new(0, -4.3, -0.8), nil, Enum.PartType.Ball)
				return list
			end)
			pogoLook[char] = m
		elseif kind == "board" then
			E.sound("Whoosh", root, 0.9, 0.8)
			E.ring(feet, 4, Color3.fromRGB(60, 175, 255))
			local old = pogoLook[char]
			if old and old.Parent then old:Destroy() end
			pogoLook[char] = boardLook(char, root, dur or 6)
		elseif kind == "swing" then
			E.sound("Whip", root, 0.9, 0.9)
			E.word(root, "SWING!", col, false)
		elseif kind == "claws" then
			E.sound("Chain", root, 0.8, 1.2)
			E.burst(root.Position, col, 0.7)
			E.word(root, "CLIMB!", col, false)
		elseif kind == "moon" then
			E.sound("Drink", root, 0.8, 0.8)
			E.ring(feet, 4, col)
			E.burst(root.Position, Color3.fromRGB(240, 235, 255), 0.8, Vector3.new(0, 1, 0))
			if not lowFx() then
				local at = Instance.new("Attachment")
				at.Parent = root
				local pe = Instance.new("ParticleEmitter")
				pe.Texture = FX.TEX.star
				pe.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), col)
				pe.LightEmission = 0.8
				pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
				pe.Transparency = NumberSequence.new(0.2, 1)
				pe.Lifetime = NumberRange.new(0.6, 1.0)
				pe.Rate = 14
				pe.Speed = NumberRange.new(0.5, 2)
				pe.Acceleration = Vector3.new(0, 3, 0)
				pe.SpreadAngle = Vector2.new(180, 180)
				pe.Parent = at
				task.delay(dur or 9, function() pe.Enabled = false end)
				Debris:AddItem(at, (dur or 9) + 1.2)
			end
		end
	end
	-- a hit knocks the rider off the pogo stick for everyone (the rider's own client ends the bounces the same way)
	RunService.Heartbeat:Connect(function()
		for char, m in pairs(pogoLook) do
			if m.Parent then
				local r = rootOf(char)
				if not r or r:FindFirstChild("SOPItemKnock") then
					local any = m:GetChildren()[1]
					if any then E.sound("Pan", any.Position, 0.7, 1.2) end
					m:Destroy()
					pogoLook[char] = nil
				end
			else
				pogoLook[char] = nil
			end
		end
	end)

	-- SKY STAIRS: the steps light up one after another from the bottom; they flicker before they go
	local stairDeco = {}
	H.mvStairs = function(id, char, model, n, life, warn)
		if typeof(model) ~= "Instance" then return end
		local col = colorOf(id)
		local steps = {}
		for i = 1, (n or 12) do
			local s = model:FindFirstChild("Step" .. i)
			if s then table.insert(steps, s) s.LocalTransparencyModifier = 1 end
		end
		local base = model:FindFirstChild("Ramp")
		if base then E.dust(base.Position - base.CFrame.LookVector * (base.Size.Z / 2), 0.9) end
		E.sound("PowerUp", base or model:GetChildren()[1], 0.7, 1.5)
		for i, s in ipairs(steps) do
			task.delay(0.035 * i, function()
				if s.Parent then
					s.LocalTransparencyModifier = 0
					if i % 3 == 0 or i == #steps then E.burst(s.Position + Vector3.new(0, 0.4, 0), col, 0.35) end
				end
			end)
		end
		stairDeco[model] = true
		if life and warn then
			task.delay(math.max(0, life - warn), function()
				local t0 = now()
				local conn
				conn = RunService.Heartbeat:Connect(function()
					if not model.Parent or now() - t0 > warn + 0.5 then conn:Disconnect() return end
					local blink = (math.floor((now() - t0) * 8) % 2 == 0) and 0.6 or 0
					for _, s in ipairs(steps) do if s.Parent then s.LocalTransparencyModifier = blink end end
				end)
			end)
		end
	end
	H.mvStairsEnd = function(id, model)
		if typeof(model) ~= "Instance" then return end
		stairDeco[model] = nil
		local col = colorOf(id)
		local k = 0
		for _, p in ipairs(model:GetChildren()) do
			if p:IsA("BasePart") and p.Name:sub(1, 4) == "Step" then
				k += 1
				if k % 3 == 1 then E.burst(p.Position, col, 0.35) end
			end
		end
		local r = model:FindFirstChild("Ramp")
		if r then E.sound("BubblePop", r.Position, 0.7, 1.3) end
	end
end


-- ===================== round 2b effects: Zipline Gun, Warp Pads (lane itemsM2) =====================
do
	-- ZIPLINE: the line shoots across from your post (the rope grows), a twang at the far end; riders spark along it
	H.mvZip = function(id, char, model, a, b, life, warn)
		if typeof(model) ~= "Instance" then return end
		local col = colorOf(id)
		local rope = model:FindFirstChild("Rope")
		E.sound("Sling", a, 0.9, 1.0)
		E.burst(a, col, 0.6, (b - a).Unit)
		if rope then
			local full, L = rope.CFrame, (b - a).Magnitude
			local u = (b - a).Unit
			local t0 = now()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local k = math.clamp((now() - t0) / 0.18, 0, 1)
				if not rope.Parent or k >= 1 then
					conn:Disconnect()
					if rope.Parent then rope.Size = Vector3.new(rope.Size.X, rope.Size.Y, L) rope.CFrame = full end
					E.burst(b, col, 0.7, -u)
					E.sound("Reel", b, 0.7, 1.4)
					return
				end
				local len = math.max(0.1, L * k)
				rope.Size = Vector3.new(rope.Size.X, rope.Size.Y, len)
				rope.CFrame = CFrame.lookAt(a + u * (len / 2), b)
			end)
		end
		if life and warn then
			task.delay(math.max(0, life - warn), function()
				if rope and rope.Parent then rope.Color = Color3.fromRGB(150, 60, 50) end
			end)
		end
	end
	H.mvZipEnd = function(id, model)
		if typeof(model) ~= "Instance" then return end
		for _, p in ipairs(model:GetChildren()) do
			if p:IsA("BasePart") and p.Name == "Cap" then E.dust(p.Position, 0.7) end
		end
		local r = model:FindFirstChild("Rope")
		if r then E.sound("Whip", r.Position, 0.6, 1.2) end
	end
	-- WARP PADS: both pads glow and swirl; a flash at both ends of every warp
	local padFx = {}
	H.mvWarpPads = function(id, char, model, gA, gB, life, warn)
		if typeof(model) ~= "Instance" then return end
		local col = colorOf(id)
		for _, g in ipairs({ gA, gB }) do
			E.ring(g + Vector3.new(0, 0.3, 0), 3.4, col)
			E.burst(g + Vector3.new(0, 0.5, 0), col, 0.6, Vector3.new(0, 1, 0))
		end
		E.sound("Warp", gB, 0.8, 1.4)
		E.sound("Warp", gA, 0.6, 1.6)
		if V and V.beam then pcall(V.beam, gA + Vector3.new(0, 0.5, 0), gB + Vector3.new(0, 0.5, 0), col, 0.25, 0.35) end
		if not lowFx() then
			for _, nm in ipairs({ "PadA", "PadB" }) do
				local p = model:FindFirstChild(nm)
				if p then
					local at = Instance.new("Attachment")
					at.Position = Vector3.new(0.2, 0, 0)
					at.Parent = p
					local pe = Instance.new("ParticleEmitter")
					pe.Texture = FX.TEX.glow
					pe.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), col)
					pe.LightEmission = 1
					pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
					pe.Transparency = NumberSequence.new(0.1, 1)
					pe.Lifetime = NumberRange.new(0.5, 0.9)
					pe.Rate = 12
					pe.Speed = NumberRange.new(3, 6)
					pe.EmissionDirection = Enum.NormalId.Right
					pe.SpreadAngle = Vector2.new(25, 25)
					pe.Parent = at
				end
			end
		end
		padFx[model] = true
		if life and warn then
			task.delay(math.max(0, life - warn), function()
				local t0 = now()
				local conn
				conn = RunService.Heartbeat:Connect(function()
					if not model.Parent or now() - t0 > warn + 0.3 then conn:Disconnect() return end
					local blink = (math.floor((now() - t0) * 8) % 2 == 0) and 0.7 or 0.15
					for _, nm in ipairs({ "PadA", "PadB" }) do local p = model:FindFirstChild(nm) if p then p.Transparency = blink end end
				end)
			end)
		end
	end
	H.mvWarp = function(id, who, from, to)
		local col = colorOf(id)
		E.flash(from, col, 0.9)
		E.burst(from, col, 0.8, Vector3.new(0, 1, 0))
		E.flash(to, col, 1)
		E.burst(to, col, 0.9, Vector3.new(0, 1, 0))
		E.ring(to - Vector3.new(0, 2.8, 0), 3.2, col)
		E.sound("Warp", to, 0.8, 1.3)
		if isMe(who) and FX.tint then FX.tint(Color3.fromRGB(190, 255, 240), 0.18) end
	end
	H.mvWarpPadsEnd = function(id, model)
		if typeof(model) ~= "Instance" then return end
		padFx[model] = nil
		for _, nm in ipairs({ "PadA", "PadB" }) do
			local p = model:FindFirstChild(nm)
			if p then E.dust(p.Position, 0.8) E.sound("BubblePop", p.Position, 0.6, 1.3) end
		end
	end
end


-- ===================== round 2c effects: Updraft Vent (lane itemsM2) =====================
do
	H.mvVent = function(id, char, model, spot, life, warn)
		if typeof(model) ~= "Instance" then return end
		local col = colorOf(id)
		E.ring(spot + Vector3.new(0, 0.5, 0), 6, col)
		E.burst(spot + Vector3.new(0, 1, 0), col, 0.8, Vector3.new(0, 1, 0))
		E.sound("Wind", spot, 0.8, 1.0)
		local base = model:FindFirstChild("Base")
		if base and not lowFx() then
			local at = Instance.new("Attachment")
			at.Position = Vector3.new(0.4, 0, 0)
			at.Parent = base
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = FX.TEX.glow
			pe.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), col)
			pe.LightEmission = 0.6
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.4) })
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
			pe.Lifetime = NumberRange.new(0.7, 0.9)
			pe.Rate = 26
			pe.Speed = NumberRange.new(22, 30)
			pe.EmissionDirection = Enum.NormalId.Right
			pe.SpreadAngle = Vector2.new(12, 12)
			pe.Parent = at
		end
		-- the blades spin
		local blades = {}
		for _, p in ipairs(model:GetChildren()) do if p.Name == "Blade" then table.insert(blades, { p = p, cf = p.CFrame }) end end
		local t0 = now()
		local conn
		local column = model:FindFirstChild("Column")
		conn = RunService.RenderStepped:Connect(function()
			if not model.Parent then conn:Disconnect() return end
			-- your own camera inside / right by the wind column: it fades (never a screen-filling sheet)
			local cam = Workspace.CurrentCamera
			if column and column.Parent and cam then
				local near = flat(cam.CFrame.Position - spot).Magnitude < (column.Size.Y / 2 + 4)
				column.LocalTransparencyModifier = near and 0.85 or 0
			end
			local ang = (now() - t0) * 14
			for _, b in ipairs(blades) do
				if b.p.Parent then b.p.CFrame = CFrame.new(b.cf.Position) * CFrame.Angles(0, ang, 0) * (CFrame.new(b.cf.Position):Inverse() * b.cf) end
			end
		end)
		if life and warn then
			task.delay(math.max(0, life - warn), function()
				local col2 = model:FindFirstChild("Column")
				local t1 = now()
				local c2
				c2 = RunService.Heartbeat:Connect(function()
					if not model.Parent or now() - t1 > warn + 0.3 then c2:Disconnect() return end
					if col2 and col2.Parent then col2.Transparency = (math.floor((now() - t1) * 8) % 2 == 0) and 0.92 or 0.75 end
				end)
			end)
		end
	end
	H.mvVentEnd = function(id, model)
		if typeof(model) ~= "Instance" then return end
		local b = model:FindFirstChild("Base")
		if b then E.dust(b.Position, 0.8) E.sound("BubblePop", b.Position, 0.5, 0.8) end
	end
end


-- ===================== round 2e effects: Trampoline (lane itemsM2) =====================
do
	H.mvTramp = function(id, char, model, g, life, warn)
		if typeof(model) ~= "Instance" then return end
		local col = colorOf(id)
		E.ring(g + Vector3.new(0, 1.5, 0), 5, col)
		E.dust(g, 0.8)
		E.sound("Boing", g, 0.8, 0.9)
		if life and warn and not model:GetAttribute("Opt123Tramp") then
			task.delay(math.max(0, life - warn), function()
				local pad = model:FindFirstChild("Pad")
				local t1 = now()
				local c2
				c2 = RunService.Heartbeat:Connect(function()
					if not model.Parent or now() - t1 > warn + 0.3 then c2:Disconnect() return end
					if pad and pad.Parent then pad.Transparency = (math.floor((now() - t1) * 8) % 2 == 0) and 0.95 or 0.55 end
				end)
			end)
		end
	end
	H.mvTrampEnd = function(id, model)
		if typeof(model) ~= "Instance" then return end
		local m = model:FindFirstChild("Mat")
		if m then E.dust(m.Position, 0.9) E.sound("BubblePop", m.Position, 0.5, 0.7) end
	end
end


-- ===================== round 2f effects: Rope Ladder (lane itemsM2) =====================
do
	H.mvLadder = function(id, char, model, edgeP, n, len, life, warn)
		if typeof(model) ~= "Instance" then return end
		E.sound("Whip", edgeP, 0.8, 0.8)
		E.dust(edgeP, 0.7)
		-- the rope rails unroll from the top
		local ropes = {}
		for _, p in ipairs(model:GetChildren()) do if p.Name == "Rope" then table.insert(ropes, { p = p, cf = p.CFrame, size = p.Size }) end end
		local t0 = now()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local k = math.clamp((now() - t0) / 0.45, 0, 1)
			for _, r in ipairs(ropes) do
				if r.p.Parent then
					local L = math.max(0.2, r.size.Y * k)
					r.p.Size = Vector3.new(r.size.X, L, r.size.Z)
					r.p.CFrame = r.cf * CFrame.new(0, (r.size.Y - L) / 2, 0)
				end
			end
			if k >= 1 or not model.Parent then conn:Disconnect() end
		end)
		if life and warn then
			task.delay(math.max(0, life - warn), function()
				local t1 = now()
				local c2
				c2 = RunService.Heartbeat:Connect(function()
					if not model.Parent or now() - t1 > warn + 0.3 then c2:Disconnect() return end
					local tr = (math.floor((now() - t1) * 8) % 2 == 0) and 0.6 or 0
					for _, r in ipairs(ropes) do if r.p.Parent then r.p.Transparency = tr end end
				end)
			end)
		end
	end
	H.mvLadderEnd = function(id, model)
		if typeof(model) ~= "Instance" then return end
		local h = model:FindFirstChild("Hook")
		if h then E.dust(h.Position, 0.8) E.sound("Whip", h.Position, 0.5, 1.3) end
	end
end


-- ===================== round 2g effects: Swing Hook (lane itemsM2) =====================
do
	H.mvSwingEnd = function(id, model)
		if typeof(model) ~= "Instance" then return end
		local h = model:FindFirstChild("Hook")
		if h then E.burst(h.Position, colorOf(id), 0.5) E.sound("Whip", h.Position, 0.5, 1.4) end
	end
end


-- ===================== day 2 effects: Cloud Walkers, Pole Vault, Bounce Helmet (everyone sees them) =====================
do
	local function puff(pos, col, size, life)
		local p = Instance.new("Part")
		p.Name = "MvPuff"
		p.Shape = Enum.PartType.Ball
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = col
		p.Size = Vector3.new(size, size * 0.6, size)
		p.Transparency = 0.15
		p.CFrame = CFrame.new(pos)
		p.Parent = workspace
		pcall(function()
			game:GetService("TweenService"):Create(p, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = Vector3.new(size * 1.7, size, size * 1.7), Transparency = 1 }):Play()
		end)
		Debris:AddItem(p, life + 0.1)
	end
	MC.puff = puff
	local baseUse2 = H.mvUse
	H.mvUse = function(id, char, kind, dur, dir)
		local root = rootOf(char)
		if kind == "airwalk" then
			if not root then return end
			E.sound("Wind", root, 0.7, 1.3)
			-- clouds puff under the walker's feet while it lasts (fewer on low graphics), grey in the last moments
			local t0 = now()
			local every = lowFx() and 0.22 or 0.11
			local nextT = 0
			local conn
			conn = RunService.Heartbeat:Connect(function()
				local t = now() - t0
				if not root.Parent or t > (dur or 3.5) then conn:Disconnect() return end
				if now() < nextT then return end
				nextT = now() + every
				local feet = root.Position - Vector3.new(0, 3.1, 0)
				local late = (dur or 3.5) - t < 0.8
				local col = late and Color3.fromRGB(190, 195, 210) or Color3.new(1, 1, 1)
				puff(feet + Vector3.new((math.random() - 0.5) * 1.6, 0, (math.random() - 0.5) * 1.6), col, 1.8 + math.random() * 0.8, 0.55)
			end)
			return
		elseif kind == "vault" then
			if not root then return end
			-- the pole: planted ahead of the vaulter for a moment, then it tips away
			local d = (typeof(dir) == "Vector3" and dir.Magnitude > 0.1) and dir.Unit or root.CFrame.LookVector
			local foot = root.Position - Vector3.new(0, 3, 0) + Vector3.new(d.X, 0, d.Z) * 3
			local top = root.Position + Vector3.new(0, 4.5, 0)
			local pole = Instance.new("Part")
			pole.Name = "MvVaultPole"
			pole.Anchored = true pole.CanCollide = false pole.CanQuery = false pole.CanTouch = false pole.CastShadow = false
			pole.Material = Enum.Material.SmoothPlastic
			pole.Color = colorOf(id)
			pole.Size = Vector3.new(0.25, 0.25, (top - foot).Magnitude)
			pole.CFrame = CFrame.lookAt((top + foot) / 2, top)
			pole.Parent = workspace
			pcall(function() game:GetService("TweenService"):Create(pole, TweenInfo.new(0.5), { Transparency = 1 }):Play() end)
			Debris:AddItem(pole, 0.6)
			E.dust(foot, 1.0)
			E.ring(foot + Vector3.new(0, 0.1, 0), 3, WHITE)
			E.sound("Whoosh", root, 0.9, 0.85)
			E.sound("Boing", root, 0.5, 1.4)
			return
		elseif kind == "helmet" then
			if not root then return end
			E.sound("Boing", root, 0.8, 1.25)
			local head = char:FindFirstChild("Head")
			if not head then return end
			-- a springy helmet on the wearer's head for the whole time (look only)
			local m = Instance.new("Model")
			m.Name = "MvHelmet"
			local dome = Instance.new("Part")
			dome.Name = "Dome" dome.Shape = Enum.PartType.Ball dome.Size = Vector3.new(1.9, 1.9, 1.9)
			dome.Color = colorOf(id) dome.Material = Enum.Material.SmoothPlastic
			local spring = Instance.new("Part")
			spring.Name = "Spring" spring.Shape = Enum.PartType.Cylinder spring.Size = Vector3.new(0.9, 0.5, 0.5)
			spring.Color = Color3.fromRGB(255, 225, 90) spring.Material = Enum.Material.Neon
			local ball = Instance.new("Part")
			ball.Name = "Tip" ball.Shape = Enum.PartType.Ball ball.Size = Vector3.new(0.6, 0.6, 0.6)
			ball.Color = WHITE ball.Material = Enum.Material.SmoothPlastic
			for _, q in ipairs({ dome, spring, ball }) do
				q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false q.Parent = m
			end
			m.Parent = workspace
			local t0 = now()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local t = now() - t0
				if not head.Parent or t > (dur or 10) or not m.Parent then
					conn:Disconnect()
					if m.Parent then E.burst(dome.Position, dome.Color, 0.4) m:Destroy() end
					return
				end
				local cf = head.CFrame
				local wob = math.sin(t * 9) * 0.12
				dome.CFrame = cf * CFrame.new(0, head.Size.Y * 0.32, 0)
				spring.CFrame = cf * CFrame.new(0, head.Size.Y * 0.32 + 1.1 + wob, 0) * CFrame.Angles(0, 0, math.rad(90))
				ball.CFrame = cf * CFrame.new(0, head.Size.Y * 0.32 + 1.6 + wob * 2, 0)
			end)
			return
		end
		return baseUse2(id, char, kind, dur, dir)
	end
	H.mvBonk = function(id, char, target, pos)
		if typeof(pos) ~= "Vector3" then return end
		local col = colorOf(id)
		local th = typeof(target) == "Instance" and target:FindFirstChild("Head")
		local at = th and th.Position + Vector3.new(0, 1, 0) or pos + Vector3.new(0, 3, 0)
		E.sound("Boing", at, 1, 0.75)
		E.sound("Pan", at, 0.5, 1.6)
		E.burst(at, col, 0.8, Vector3.new(0, 1, 0))
		E.ring(at, 3, WHITE)
		E.word(th or at, "BONK!", col, true)
	end
end

return nil

````

## s0476-part-1

Path: `StarterPlayer/StarterPlayerScripts/Opt123HitClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `1e8513ecfc2abcad82070e526fc4e5e8ece026d773d2ff8ce462eba97b2fcf6d`.

````lua
-- Scoped server-confirmed feedback. No GUI/HUD objects or scripts are created or changed.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local FX = require(IS:WaitForChild("LabFX"))
local Look = require(IS:WaitForChild("ItemFXNov12"))
local Defs = require(IS:WaitForChild("ItemDefs"))
local Anims = require(IS:WaitForChild("ItemAnims"))
local seq = 0
local pitches = {0.92, 0.97, 1.03, 1.08}
local function flash(model)
	local h = Instance.new("Highlight")
	h.Name = "Opt123HitFlash" h.Adornee = model h.FillColor = Color3.new(1,1,1)
	h.OutlineColor = Color3.new(1,1,1) h.FillTransparency = 0 h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded h.Parent = model
	Debris:AddItem(h, .2)
	task.spawn(function()
		for _ = 1, 4 do RunService.RenderStepped:Wait() end
		h:Destroy()
	end)
end
RS:WaitForChild("ItemRemotes"):WaitForChild("ItemFX").OnClientEvent:Connect(function(kind,id,model,pos,dir,ownerId,pct,word,spin)
	if kind ~= "opt123Hit" then return end
	local v = RS:FindFirstChild("Options123Nov12")
	if not (v and v.Value) or not model or not model.Parent then return end
	if id ~= "BananaPeel" and id ~= "BubbleWand" and id ~= "Trampoline" then return end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not hum or not root then return end
	seq += 1
 local global=RS:FindFirstChild("KnockFeelNov12")
 if not (global and global.Value) then
	flash(model)
	-- Existing flinch clips, played only on the victim's client or locally for a bot.
	if model == player.Character or not Players:GetPlayerFromCharacter(model) then
		local tr = Anims.play(hum, "N11HitFront", .025)
		if tr then
			tr.Priority = Enum.AnimationPriority.Action4
			tr:AdjustSpeed(0)
			task.delay(5/60,function() if tr.IsPlaying then tr:AdjustSpeed(1) end end)
			task.delay(.4,function() if tr.IsPlaying then tr:Stop(.08) end end)
		end
	end
	if ownerId == player.UserId and player.Character then
		FX.hitstop(player.Character:FindFirstChildOfClass("Humanoid"),5/60)
	end
	if model == player.Character or ownerId == player.UserId then
		FX.shake(math.clamp(.65 + (tonumber(pct) or 0)/100, .65, 2.8), .18)
	end
 end
	local col = id == "BananaPeel" and Color3.fromRGB(255,212,48) or Color3.fromRGB(125,220,255)
	Look.emit(pos,{n=8,c1=col,c2=Color3.new(1,1,1),dir=dir,speed=14,spread=25,life=.25,s0=.4,s1=0})
	-- Reuse owned, existing sound data, with four bounded pitch choices. No sound/texture uploads.
	local snd = FX.sound(id == "Trampoline" and "Boing" or id == "BubbleWand" and "BubblePop" or "Whoosh",root,1,pitches[(seq-1)%4+1],2)
	if snd then snd.PlaybackSpeed = pitches[(seq-1)%4+1] end

end)
````

## s0477-part-1

Path: `StarterPlayer/StarterPlayerScripts/OvnSmokeSeeThrough.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `626e46c965324b76f27a42a2deaacad171f2d0bd16901236de051c48ef4272af`.

````lua
-- OvnSmokeSeeThrough (overnight Nov 2 2026, job B integrator): the Smoke Bomb cloud (client FX models named "CombatSmoke") hid the
-- whole screen from anyone whose third-person CAMERA was outside-but-near the cloud (the thrower above all). For the local camera
-- within (cloud size + 14) studs, the cloud's balls are hidden locally (LocalTransparencyModifier 1; 0.82 still stacked to a white wall in the real client, v604) and its smoke particles thin
-- out; everyone farther away still sees the dense cloud that hides the people inside.
local RunService = game:GetService("RunService")
local cam = workspace.CurrentCamera
local tracked = {} -- model -> { parts = {}, emitters = { [pe] = origTransparency } }
local function track(m)
	if tracked[m] then return end
	local rec = { parts = {}, emitters = {} }
	tracked[m] = rec
	m.AncestryChanged:Connect(function(_, parent) if not parent then tracked[m] = nil end end)
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Model") and d.Name == "CombatSmoke" then track(d) end
end)
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Model") and d.Name == "CombatSmoke" then track(d) end
end
local HAZE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.25, 0.55), NumberSequenceKeypoint.new(0.75, 0.62), NumberSequenceKeypoint.new(1, 1) })
-- Day 2 (after v616 live): inside your own cloud the particles alone still read as no smoke in the real client (low
-- graphics levels thin particles out), so a soft grey screen tint fades in while your camera is in or near a cloud:
-- desaturated and a little flatter, never a white wall. Local only; gone 0.4 s after you leave.
local Lighting = game:GetService("Lighting")
local tint = nil
local tintK = 0
-- Day 3: the ColorCorrection alone may be skipped at the lowest graphics levels, so a soft grey screen veil (under the HUD,
-- at most 22 % opaque, a mid grey, never white) fades in with it.
local Players = game:GetService("Players")
local veilGui, veil = nil, nil
local function setVeil(k)
	if k <= 0.001 then
		if veilGui then veilGui.Enabled = false end
		return
	end
	if not veilGui or not veilGui.Parent then
		local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then return end
		veilGui = Instance.new("ScreenGui")
		veilGui.Name = "SOPSmokeVeil"
		veilGui.IgnoreGuiInset = true
		veilGui.ResetOnSpawn = false
		veilGui.DisplayOrder = -20
		veil = Instance.new("Frame")
		veil.Name = "Veil"
		veil.BorderSizePixel = 0
		veil.Size = UDim2.fromScale(1, 1)
		veil.BackgroundColor3 = Color3.fromRGB(150, 153, 162)
		veil.BackgroundTransparency = 1
		veil.Active = false
		pcall(function() veil.Interactable = false end)
		veil.Parent = veilGui
		veilGui.Parent = pg
	end
	veilGui.Enabled = true
	veil.BackgroundTransparency = 1 - 0.22 * k
end
local function setTint(k)
	setVeil(k)
	if k <= 0.001 then
		if tint then tint.Enabled = false end
		return
	end
	if not tint or not tint.Parent then
		tint = Instance.new("ColorCorrectionEffect")
		tint.Name = "SOPSmokeHaze"
		tint.Parent = Lighting
	end
	tint.Enabled = true
	tint.Saturation = -0.5 * k
	tint.Contrast = -0.3 * k
	tint.Brightness = 0.04 * k
	tint.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(205, 205, 215), k)
end
local acc = 0
RunService.RenderStepped:Connect(function(dt)
	acc += dt
	if acc < 0.05 then return end
	local step = acc
	acc = 0
	if not next(tracked) then
		if tintK > 0 then tintK = math.max(0, tintK - step / 0.4) setTint(tintK) end
		return
	end
	cam = workspace.CurrentCamera or cam
	if not cam then return end
	local cpos = cam.CFrame.Position
	local anyNear = false
	for m, rec in pairs(tracked) do
		if not m.Parent then tracked[m] = nil continue end
		local okP, piv, size = pcall(function() return m:GetBoundingBox() end)
		if not okP then continue end
		local reach = math.max(size.X, size.Z) * 0.5 + 14
		local near = (piv.Position - cpos).Magnitude <= reach
		if near then anyNear = true end
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = near and 1 or 0
			elseif d:IsA("ParticleEmitter") then
				if rec.emitters[d] == nil then rec.emitters[d] = d.Transparency end
				-- Nov 2 day: a light haze stays visible up close (0.92 read as no smoke at all, 0.8 still very faint live; day 2: 0.7 mid
				-- still read as no smoke from inside the cloud in the real client on v615, now 0.55 mid).
				-- Day 2 fix: the old line kept "or rec.emitters[d]" inside its comment, so far away it assigned a boolean
				-- (an error every 0.05 s while any cloud was out) and never gave the dense cloud back. Never a whiteout: the
				-- cloud's balls stay hidden up close, only these particles show, and they stay mostly see-through.
				local want = near and HAZE or rec.emitters[d]
				if want and d.Transparency ~= want then d.Transparency = want end
			end
		end
	end
	local goal = anyNear and 1 or 0
	if tintK ~= goal then
		tintK = goal > tintK and math.min(goal, tintK + step / 0.3) or math.max(goal, tintK - step / 0.4)
		setTint(tintK)
	end
end)
````

## s0478-part-1

Path: `StarterPlayer/StarterPlayerScripts/OwnPillarMarker.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `776a04316708087af4c0c001bbfeee30c33b1cbb43eedcda8328be416e4d4b94`.

````lua
-- v334 (Tab worker 3fff780a, Oct 19 2026; real Roblox app: the YOU tag drew over the v333 DRAW screen's title): while the player's
-- attribute SOPResultScreen is true (RoundPodium sets it while the DRAW screen / podium is up) the tag stays hidden; back after.
-- OwnPillarMarker (Tab, lane A, SOP Test v303, rewritten v304 Oct 17 2026). Look-only LocalScript, client side only.
-- When a round begins, the pillar you are standing on (Workspace.Arena.OuterN) gets a coloured OUTLINE (a Highlight, outline
-- only, plus a thin rim in the same colour on the edge of its top so it shows on every device; the pillar's own colour never changes)
-- and a small floating "YOU" tag above it. The outline/rim colour is gold by default, cyan on warm pillars (batch 201: the
-- gold marker vanished on the gold pillar after batch 197 gave each pillar its own colour). Nothing is sent to the server and
-- nothing in the place is changed: everything is made here and destroyed here.
-- v304 (real-client retest of v303: 4 of 4 round starts showed nothing):
--  * the v303 tag was adorned to PlatformCover, which in this place is the BOTTOM block of each pillar (~150 studs under
--    you), so it was drawn far below the screen. The tag and rim now sit on the TOP part of your pillar (its highest part).
--  * the server teleports everyone during "ROUND STARTING... 1", 4-5 s before 3-2-1-GO, and with streaming the arena can
--    load a moment late ("Gameplay Paused"). The marker no longer looks once at one event: from the first sign of a round
--    (InRound turning on as you are teleported, the countdown, FIGHT!, GO!, RoundStart, a new character) it checks every
--    0.2 s for up to 12 s (again on each later sign) whether you are standing on an Arena.OuterN (ray down from your feet, or the pillar's top footprint), and
--    shows the marker the moment you are.
--  * it stays until 3 s after GO! (the owner: 3 s), or 3 s from when it appeared if that is later; at most 12 s.
--  * still removed at once if you die, leave the round, respawn, or the round ends / resets (Intermission / Winner /
--    ResetToLobby). Never shown in the lobby (needs InRound and an arena pillar under your feet). Once per round.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local SHOW_AFTER_GO = 3   -- seconds after GO! (the owner's word: 3 s)
local MIN_SHOW = 3        -- at least this long once shown
local MAX_SHOW = 12       -- safety cap
local POLL_STEP = 0.2
local POLL_FOR = 12       -- keep looking this long after the round's first sign
local FOOT_SLACK = 4      -- studs past the top's edge that still count as standing on it
local MARK_NAME, TAG_NAME, RIM_NAME = "SOPOwnPillarMarker", "SOPOwnPillarYou", "SOPOwnPillarRim"
local GOLD = Color3.fromRGB(245, 183, 59) -- Shop gold #F5B73B (Shop-style family gold; StarterPickClient_36 L46, SOPLobbyDecor_88 L20)
local CYAN = Color3.fromRGB(40, 236, 242) -- pillar-6 cyan #28ECF2: the complement of warm pillar tops (batch 201)
-- v201 (Nov 29 2026): batch 197 gave each pillar its own colour, so the gold rim/outline now sits on a gold
-- pillar top (Outer3 #FFC800, lerped to ~(243,210,80) by SOPGuiRedesignNov15) and nearly vanishes -- same
-- hue, same lightness. The marker colour adapts to the top part it sits on: warm tops (red/orange/gold/
-- peach) get cyan, the complementary contrast (Pixar T2); cool/dark tops keep Shop gold. Read at show()
-- time from the actual top.Color, so it is right whether or not the PillarLookNov15 lerp has run.
local function isWarmTop(c)
	return c.R > 0.8 and c.G > 0.4 and c.G < c.R and c.B < 0.7
end
-- v307 (real Roblox app, v306 round start: the camera sits right behind you on your pillar, so a tag 11 studs above the
-- pillar was drawn at the very top of the screen, over Roblox's own top-bar buttons). Every frame the tag checks where it
-- lands on screen: it stays on its pillar, but comes down (11 -> 2 studs above the top) until its top edge is below
-- Roblox's top bar; if even 2 studs is still up in that bar it hides for that frame (the gold outline + rim stay).
local TAG_H = 66            -- px: the tag's height on screen (BillboardGui offset size, box + pointer)
local TAG_UP, TAG_LOW = 11, 2 -- studs above the pillar's top: preferred, lowest
local TOPBAR_MIN = 64       -- px: the top band kept clear even when Roblox reports a smaller inset
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local ev = RS:WaitForChild("RoundUIEvent", 30)

local gen = 0          -- bumps on every clear / new round: stale loops stop
local current = nil    -- { hl, tag, rim, shownAt }
local doneThisRound = false
local polling = false
local goAt = nil       -- os.clock() of this round's GO!
local ended = false    -- Winner / ResetToLobby seen: no new marker until the next round's first sign

local function now() return os.clock() end
local function inRound() return player:GetAttribute("InRound") == true end

local function clear()
	gen += 1
	polling = false
	local c = current
	current = nil
	if c and c.conn then pcall(function() c.conn:Disconnect() end) end
	if c then
		for _, o in { c.hl, c.tag, c.rim } do
			if o then pcall(function() o:Destroy() end) end
		end
	end
end

local function newRound()
	clear()
	doneThisRound = false
	goAt = nil
end

-- the part of a pillar model whose top is highest, and that top's world Y
local function topOf(model)
	local best, bestY = nil, nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= RIM_NAME then
			local cf, h = d.CFrame, d.Size * 0.5
			local y = -math.huge
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = cf * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)
						if p.Y > y then y = p.Y end
					end
				end
			end
			if bestY == nil or y > bestY then best, bestY = d, y end
		end
	end
	return best, bestY
end

local function pillarModelOf(inst, arena)
	local m = inst
	while m and m.Parent ~= arena do m = m.Parent end
	if m and m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then return m end
	return nil
end

-- is this position standing on top of the given pillar? (footprint of its top part, in that part's own frame)
local function standsOn(model, pos)
	local top, topY = topOf(model)
	if not top then return false end
	local rel = top.CFrame:Inverse() * pos
	local hx, hz = top.Size.X / 2 + FOOT_SLACK, top.Size.Z / 2 + FOOT_SLACK
	return math.abs(rel.X) <= hx and math.abs(rel.Z) <= hz and pos.Y >= topY - 1 and pos.Y <= topY + 14, top, topY
end

local function findOwnPillar()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return nil end
	local pos = root.CFrame.Position
	-- 1) ray straight down from the feet, arena parts only
	local okR, hit = pcall(function()
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { arena }
		return Workspace:Raycast(pos, Vector3.new(0, -30, 0), rp)
	end)
	if okR and hit and hit.Instance then
		local m = pillarModelOf(hit.Instance, arena)
		if m then
			local _, top, topY = standsOn(m, pos)
			if not top then top, topY = topOf(m) end
			if top then return m, top, topY end
		end
	end
	-- 2) streaming-safe fallback: whichever loaded OuterN's top footprint you are standing in
	for _, m in arena:GetChildren() do
		if m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then
			local on, top, topY = standsOn(m, pos)
			if on then return m, top, topY end
		end
	end
	return nil
end

local function makeTag(top, topY)
	local bb = Instance.new("BillboardGui")
	bb.Name = TAG_NAME
	bb.Adornee = top
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.Size = UDim2.fromOffset(96, 66)
	bb.StudsOffsetWorldSpace = Vector3.new(0, (topY - top.CFrame.Position.Y) + TAG_UP, 0)
	bb.MaxDistance = 100000
	-- little pointer under the box (a turned square, drawn first so the box covers its top half)
	local tip = Instance.new("Frame")
	tip.Name = "Tip"
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	tip.Position = UDim2.new(0.5, 0, 0, 46)
	tip.Size = UDim2.fromOffset(16, 16)
	tip.Rotation = 45
	tip.BackgroundColor3 = Color3.new(1, 1, 1)
	tip.BorderSizePixel = 0
	local ts = Instance.new("UIStroke")
	ts.Color = Color3.fromRGB(17, 17, 21)
	ts.Thickness = 3
	ts.Parent = tip
	tip.Parent = bb
	local box = Instance.new("TextLabel")
	box.Name = "Box"
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, 3)
	box.Size = UDim2.fromOffset(88, 44)
	box.BackgroundColor3 = Color3.new(1, 1, 1)
	box.BorderSizePixel = 0
	box.Font = Enum.Font.FredokaOne
	box.Text = "YOU"
	box.TextSize = 30
	box.TextColor3 = Color3.fromRGB(17, 17, 21)
	box.ZIndex = 2
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = box
	local bs = Instance.new("UIStroke")
	bs.Color = Color3.fromRGB(17, 17, 21)
	bs.Thickness = 3
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bs.Parent = box
	box.Parent = bb
	return bb
end

-- thin bars along the edge of the pillar's top face (local parts: no collision, no queries, no shadow)
local function makeRim(model, top, col)
	local rim = Instance.new("Model")
	rim.Name = RIM_NAME
	local sx, sy, sz = top.Size.X, top.Size.Y, top.Size.Z
	local W, H = 1.1, 0.4
	local function bar(cx, cz, lx, lz)
		local p = Instance.new("Part")
		p.Name = RIM_NAME
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = col
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = Vector3.new(lx, H, lz)
		p.CFrame = top.CFrame * CFrame.new(cx, sy / 2 + H / 2 - 0.05, cz)
		p.Parent = rim
	end
	bar(0, sz / 2 - W / 2, sx, W)
	bar(0, -(sz / 2 - W / 2), sx, W)
	bar(sx / 2 - W / 2, 0, W, sz - 2 * W)
	bar(-(sx / 2 - W / 2), 0, W, sz - 2 * W)
	rim.Parent = model
	return rim
end

local function deadline(c)
	local t = c.shownAt + MIN_SHOW
	if goAt then t = math.max(t, goAt + SHOW_AFTER_GO) else t = math.max(t, c.shownAt + MAX_SHOW) end
	return math.min(t, c.shownAt + MAX_SHOW)
end

local function show(model, top, topY)
	if current then return end
	local my = gen
	-- v201: marker colour adapts to the pillar top it sits on (cyan on warm tops, gold elsewhere)
	local markColor = GOLD
	if top and isWarmTop(top.Color) then markColor = CYAN end
	local hl = Instance.new("Highlight")
	hl.Name = MARK_NAME
	hl.Adornee = model
	hl.FillTransparency = 1 -- outline only: the pillar keeps its own colour
	hl.FillColor = markColor
	hl.OutlineColor = markColor
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
	local rim = nil
	pcall(function() rim = makeRim(model, top, markColor) end)
	local gui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5)
	local tag = makeTag(top, topY)
	tag.Parent = gui
	current = { hl = hl, tag = tag, rim = rim, shownAt = now() }
	-- v307: keep the tag out of Roblox's top bar (see TAG_H / TAG_UP above)
	local base = topY - top.CFrame.Position.Y
	local function keepOutOfTopBar()
		local cam = Workspace.CurrentCamera
		if not cam or not tag.Parent or not top.Parent then return end
		local safe = TOPBAR_MIN
		pcall(function() safe = math.max(safe, GuiService:GetGuiInset().Y + 6) end)
		pcall(function()
			local r = GuiService.TopbarInset
			if r and r.Height > 0 then safe = math.max(safe, r.Max.Y + 6) end
		end)
		local tp = top.CFrame.Position
		local chosen = nil
		for up = TAG_UP, TAG_LOW, -1 do
			local sp, onScreen = cam:WorldToViewportPoint(tp + Vector3.new(0, base + up, 0))
			if sp.Z > 0 and (sp.Y - TAG_H / 2) >= safe then chosen = up break end
			if not onScreen and sp.Z <= 0 then break end
		end
		if player:GetAttribute("SOPResultScreen") == true then chosen = nil end -- v334: the round's result screen is up: no tag over it
		if chosen then
			local off = Vector3.new(0, base + chosen, 0)
			if tag.StudsOffsetWorldSpace ~= off then tag.StudsOffsetWorldSpace = off end
			if not tag.Enabled then tag.Enabled = true end
		elseif tag.Enabled then
			tag.Enabled = false
		end
		tag:SetAttribute("SOPv307Up", chosen or -1)
	end
	pcall(keepOutOfTopBar)
	current.conn = RunService.RenderStepped:Connect(function()
		local ok = pcall(keepOutOfTopBar)
		if not ok then tag.Enabled = player:GetAttribute("SOPResultScreen") ~= true end
	end)
	task.spawn(function()
		while gen == my and current do
			if now() >= deadline(current) then
				doneThisRound = true
				clear()
				return
			end
			task.wait(POLL_STEP)
		end
	end)
end

-- start looking for the pillar under your feet (once per round, while you are in it)
local function arm()
	if polling or current or doneThisRound or ended or not inRound() then return end
	polling = true
	local my = gen
	local started = now()
	task.spawn(function()
		while gen == my and polling do
			if not inRound() then polling = false return end
			local m, top, topY = findOwnPillar()
			if m and top then
				polling = false
				show(m, top, topY)
				return
			end
			if now() - started > POLL_FOR then polling = false return end
			task.wait(POLL_STEP)
		end
	end)
end

local function onDied()
	doneThisRound = true
	clear()
end

if ev then
	ev.OnClientEvent:Connect(function(kind, text)
		if kind == "Intermission" or kind == "Winner" or kind == "ResetToLobby" then
			newRound()
			if kind ~= "Intermission" then ended = true end
		elseif kind == "Countdown" then
			ended = false
			if text == "GO!" then goAt = goAt or now() end
			if text == "3" or text == "2" or text == "1" or text == "GO!" then arm() end
		elseif kind == "RoundBanner" then
			ended = false
			arm()
		elseif kind == "RoundStart" then
			goAt = goAt or (now() - 1) -- the server sends RoundStart 1 s after GO!
			arm()
		end
	end)
end

player:GetAttributeChangedSignal("InRound"):Connect(function()
	if inRound() then
		ended = false -- you were just put into a round
		arm()
	else
		newRound()
	end
end)

local deathConn = nil
local function hookCharacter(char)
	if not char or player.Character ~= char then return end
	local hum = char:WaitForChild("Humanoid", 10)
	if player.Character ~= char then return end
	if deathConn then deathConn:Disconnect() deathConn = nil end
	if hum then deathConn = hum.Died:Connect(function() if player.Character == char then onDied() end end) end
	arm()
end
if player.Character then task.spawn(hookCharacter, player.Character) end
player.CharacterAdded:Connect(function(char)
	clear()
	hookCharacter(char)
end)
player.CharacterRemoving:Connect(function(char)
	if player.Character ~= nil and player.Character ~= char then return end
	if deathConn then deathConn:Disconnect() deathConn = nil end
	clear()
end)
-- belt and braces: a round already running when this script starts
task.defer(arm)
````
