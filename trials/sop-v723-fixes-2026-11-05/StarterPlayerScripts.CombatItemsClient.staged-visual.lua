-- [!] PARKED VISUAL CANDIDATE - NOT LIVE. Held for the owner's preview verdict. The live game runs the stock version of this file; see CHANGELOG.md (v730) and ROSTER.md.
-- CombatItemsClient (overnight job B, lane itemsC, Nov 2 2026): the client side of the new combat + unique items
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Combat). Same pattern as LabItemsR4Client: it plugs into LabItemsClient's input path
-- (tool click / screen tap / ITEM button / X key / gamepad, the same cooldown ring) through _G.SOPLabClient.ext, and adds its
-- effect handlers to the shared LabItemsFX table (Lab.H). Look-only: the server decides every hit.
-- r2 adds Bowling Ball, Kick Me Sign, Iron Anchor, Life Buoy (props welded to characters are client-only, massless, no collisions).
-- r3 adds Lasso (rope + loop to the yanked fighter), Wrecking Ball (shadow lane, pendulum ball synced to the server's sweep)
-- and Glue Bottle (arcing bottle, glossy puddle, STUCK!).
-- Aim helpers are thin and white (grey while not ready), like the rest of tonight's aim pass: no coloured bands, no target pick.
-- Low Detail / Visual Effects Off / Particles Low cut the extras (LabFX.lowFx); Camera Shake off / Reduced Motion = no shake.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local Defs = require(IS:WaitForChild("ItemDefs"))
local FX = require(IS:WaitForChild("LabFX"))
local V = nil -- the vfx lane's shared helper (ItemSystem.ItemVFX), optional
pcall(function() local m = IS:FindFirstChild("ItemVFX") if m then V = require(m) end end)
local AimC, Cross = nil, nil -- the aim lane's shared aim (AimController.aimPoint) + crosshair, optional
pcall(function() local m = IS:FindFirstChild("AimController") if m then AimC = require(m) end end)
pcall(function() local m = IS:FindFirstChild("AimCrosshair") if m then Cross = require(m) end end)

local Lab = _G.SOPLabClient
for _ = 1, 600 do
	if Lab and Lab.H and Lab.api and Lab.api.send then break end
	task.wait(0.1)
	Lab = _G.SOPLabClient
end
if not (Lab and Lab.H and Lab.api and Lab.api.send) then warn("[CombatItemsClient] LabItemsClient is not running") return nil end
local api, H = Lab.api, Lab.H
local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(150, 150, 150)
local C = Color3.fromRGB
FX.COL.ShockwaveDrum = { main = C(255, 70, 90), hot = C(255, 236, 200), edge = C(255, 196, 60) }
FX.COL.AnvilDrop = { main = C(150, 160, 180), hot = C(255, 244, 220), edge = C(255, 120, 40) }
FX.COL.TornadoJar = { main = C(170, 215, 235), hot = C(240, 252, 255), edge = C(110, 160, 200) }
local COL = FX.COL
local CI = { tornados = {}, catches = {}, anvils = {} }
_G.SOPCombatItemsClient = CI -- (test handle)
local function now() return os.clock() end
local flat, rootOf, isMe, handleOf = api.flat, api.rootOf, api.isMe, api.handleOf
local function lowFx() return FX.lowFx() end
local function calm() return player:GetAttribute("ReducedMotion") == true end
local function vfx(name, ...) -- the shared helper when it is there; returns true if it drew
	if not V or type(V[name]) ~= "function" then return false end
	local ok = pcall(V[name], ...)
	return ok
end
local function shakeNear(pos, mag, radius)
	local r = rootOf(api.myChar())
	if not r or calm() then return end
	local d = (r.Position - pos).Magnitude
	if d > radius then return end
	FX.shake(mag * (1 - d / radius) + 0.3, 0.25)
end
local function folder()
	local f = Workspace:FindFirstChild("CombatFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "CombatFX"
		f.Parent = Workspace
	end
	return f
end
CI.folder = folder

local function rayParams(extra)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "SOPItemVFX", "CombatFX" }) do
		local f = Workspace:FindFirstChild(n)
		if f then table.insert(ex, f) end
	end
	if extra then table.insert(ex, extra) end
	p.FilterDescendantsInstances = ex
	return p
end
-- the same floor rule as the server (CombatItemsServer.floorAt)
local function floorAt(p, up, down, extra)
	local r = Workspace:Raycast(p + Vector3.new(0, up, 0), Vector3.new(0, -(up + down), 0), rayParams(extra))
	if r and r.Normal.Y > 0.55 then return r.Position end
	return nil
end
CI.floorAt = floorAt

-- ===================== aim =====================
local aimFolder = nil
local function aimFold()
	if not aimFolder or not aimFolder.Parent then
		aimFolder = Instance.new("Folder")
		aimFolder.Name = "CombatAim"
		aimFolder.Parent = Workspace.CurrentCamera or Workspace
	end
	return aimFolder
end
local function hideAim()
	if aimFolder then aimFolder:Destroy() aimFolder = nil end
end
CI.hideAim = hideAim
-- a thin flat ring (outline) lying on the ground: 24 short neon segments, reused
local function ringOutline(name, center, radius, color, transp)
	local f = aimFold()
	local m = f:FindFirstChild(name)
	local N = 28
	if not m then
		m = Instance.new("Model")
		m.Name = name
		for i = 1, N do
			local p = FX.part({ Size = Vector3.new(0.14, 0.04, 1), Color = WHITE, Transparency = 1, Parent = m })
			p.Name = "S" .. i
			p.Material = Enum.Material.Neon
		end
		m.Parent = f
	end
	local seg = 2 * math.pi * radius / N
	for i = 1, N do
		local a = (i - 0.5) / N * math.pi * 2
		local p = m:FindFirstChild("S" .. i)
		if p then
			local at = center + Vector3.new(math.cos(a) * radius, 0.08, math.sin(a) * radius)
			p.Size = Vector3.new(radius > 8 and 0.2 or 0.14, 0.04, seg * 0.62)
			p.CFrame = CFrame.lookAt(at, at + Vector3.new(-math.sin(a), 0, math.cos(a)))
			p.Color = color
			p.Transparency = transp
		end
	end
	return m
end
local function dots(name, pts, color, transp)
	local f = aimFold()
	local m = f:FindFirstChild(name)
	if not m then
		m = Instance.new("Model")
		m.Name = name
		m.Parent = f
	end
	for i, pt in ipairs(pts) do
		local p = m:FindFirstChild("D" .. i)
		if not p then
			p = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 0.5, 0.5), Color = WHITE, Transparency = 1, Parent = m })
			p.Name = "D" .. i
		end
		p.CFrame = CFrame.new(pt + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
		p.Color = color
		p.Transparency = transp
	end
	for _, p in ipairs(m:GetChildren()) do
		local n = tonumber(string.sub(p.Name, 2))
		if n and n > #pts then p.Transparency = 1 end
	end
end
local function aimLook(root)
	local look = flat(api.camLook())
	return look.Magnitude > 0.1 and look.Unit or flat(root.CFrame.LookVector).Unit
end
-- the world point under the crosshair: the aim lane's AimController.aimPoint when it exists, else a camera ray through the
-- screen centre (touch, controller, shift-lock) or the mouse cursor (free PC mouse)
function CI.aimPoint()
	if AimC and type(AimC.aimPoint) == "function" then
		local ok, p = pcall(AimC.aimPoint)
		if ok and typeof(p) == "Vector3" then return p end
	end
	local cam = Workspace.CurrentCamera
	if not cam then return nil end
	local vp = cam.ViewportSize
	local sx, sy = vp.X / 2, vp.Y / 2
	local free = UIS.MouseEnabled and not UIS.TouchEnabled and UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter
		and UIS:GetLastInputType() ~= Enum.UserInputType.Gamepad1
	if free then
		local m = UIS:GetMouseLocation()
		sx, sy = m.X, m.Y
	end
	local ray = cam:ViewportPointToRay(sx, sy)
	local r = Workspace:Raycast(ray.Origin, ray.Direction * 400, rayParams(aimFolder))
	return r and r.Position or (ray.Origin + ray.Direction * 60)
end
-- the anvil's landing spot, the server's rule (CombatItemsServer.anvilSpot): range-clamped, then the floor under it
function CI.anvilSpot(root, T, want)
	local o = root.Position
	local p = want or (o + aimLook(root) * 20 - Vector3.new(0, 3, 0))
	local f = flat(p - o)
	if f.Magnitude > T.range then p = Vector3.new(o.X, p.Y, o.Z) + f.Unit * T.range end
	p = Vector3.new(p.X, math.clamp(p.Y, o.Y - 80, o.Y + 40), p.Z)
	local top = math.max(p.Y, o.Y) + 30
	local r = Workspace:Raycast(Vector3.new(p.X, top, p.Z), Vector3.new(0, -(top - p.Y) - 40, 0), rayParams(aimFolder))
	if r and r.Normal.Y > 0.5 then return r.Position, true end
	return p, false
end

local EXT = {}
EXT.cdrum = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Drum", handleOf(c.tool), 1.4, 0.8)
		FX.aura(c.tool, true, 30)
		task.delay(0.5, function() FX.aura(c.tool, true, 6) end)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok)
		local g = floorAt(root.Position, 1, 8, aimFolder) or (root.Position - Vector3.new(0, 3, 0))
		ringOutline("DrumRing", g, c.def.lab.radius, ok and WHITE or GREY, ok and 0.55 or 0.85)
	end,
	unequip = hideAim,
}
EXT.canvil = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.8, 0.8)
		local p = CI.aimPoint()
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = p })
	end,
	aim = function(c, root, ok)
		local spot = CI.anvilSpot(root, c.def.lab, CI.aimPoint())
		local col = ok and WHITE or GREY
		ringOutline("AnvilRing", spot, c.def.lab.radius, col, ok and 0.35 or 0.8)
		ringOutline("AnvilDot", spot, 0.6, col, ok and 0.2 or 0.8)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatAnvil") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatAnvil") end
		hideAim()
	end,
}
EXT.ctornado = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Wind", handleOf(c.tool), 0.9, 1.2)
		FX.aura(c.tool, true, 40)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok)
		local T = c.def.lab
		local look = aimLook(root)
		local pts = {}
		local y = root.Position.Y - 3
		local total = T.speed * T.life
		for i = 0, 9 do
			local q = root.Position + look * (T.ahead + total * i / 9)
			local g = floorAt(Vector3.new(q.X, y, q.Z), 8, 12, aimFolder)
			if g then y = g.Y end
			table.insert(pts, Vector3.new(q.X, y, q.Z))
		end
		dots("TornadoPath", pts, ok and WHITE or GREY, ok and 0.35 or 0.8)
	end,
	unequip = hideAim,
}
EXT.cbowl = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.8, 0.7)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok) -- dots down its lane on the floor, as far as it will roll (a gap it can't hop ends the dots)
		local T = c.def.lab
		local look = aimLook(root)
		local pts = {}
		local g0 = floorAt(root.Position, 1, 8, aimFolder)
		if g0 then
			local y = g0.Y
			local total = T.speed * T.life
			for i = 1, 10 do
				local q = root.Position + look * (2.5 + total * i / 10)
				local g = floorAt(Vector3.new(q.X, y, q.Z), 2.5, 4, aimFolder)
				if not g then break end
				y = g.Y
				table.insert(pts, Vector3.new(q.X, y, q.Z))
			end
		end
		dots("BowlLane", pts, ok and WHITE or GREY, ok and 0.35 or 0.8)
	end,
	unequip = hideAim,
}
EXT.ckickme = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.6, 1.3)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok) -- Nov 2 day: the reach along your aim line (the pick follows the line, not a wide cone)
		local T = c.def.lab
		local g = floorAt(root.Position, 1, 8, aimFolder) or (root.Position - Vector3.new(0, 3, 0))
		local look = aimLook(root)
		local pts = {}
		for i = 1, 7 do table.insert(pts, g + look * (T.reach * i / 7) + Vector3.new(0, 0.15, 0)) end
		dots("KickLane", pts, ok and WHITE or GREY, ok and 0.45 or 0.85)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatKick") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatKick") end
		hideAim()
	end,
}
EXT.canchor = {
	fire = function(c)
		api.playSwing(c)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
}
EXT.cbuoy = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Equip", handleOf(c.tool), 1, 0.9)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
}
EXT.classo = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("ArrowWhoosh", handleOf(c.tool), 0.9, 0.8)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok) -- a dotted line from you toward the crosshair, as far as the loop flies
		local T = c.def.lab
		local o = root.Position + Vector3.new(0, 1.2, 0)
		local p = CI.aimPoint()
		local d = (p and (p - o).Magnitude > 2) and (p - o).Unit or aimLook(root)
		local pts = {}
		for i = 1, 10 do table.insert(pts, o + d * (T.range * i / 10) - Vector3.new(0, 0.08, 0)) end
		dots("LassoLine", pts, ok and WHITE or GREY, ok and 0.45 or 0.85)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatLasso") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatLasso") end
		hideAim()
	end,
}
EXT.cwreck = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Wind", handleOf(c.tool), 0.8, 0.6)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok) -- the lane's two edges as dotted lines on the floor
		local T = c.def.lab
		local look = aimLook(root)
		local side = Vector3.new(-look.Z, 0, look.X)
		local g = floorAt(root.Position, 1, 8, aimFolder) or (root.Position - Vector3.new(0, 3, 0))
		local pts = {}
		for i = 0, 7 do
			local q = g + look * (T.startAhead + T.length * i / 7)
			table.insert(pts, q + side * T.width)
			table.insert(pts, q - side * T.width)
		end
		dots("WreckLane", pts, ok and WHITE or GREY, ok and 0.45 or 0.85)
	end,
	unequip = hideAim,
}
EXT.cglue = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.7, 1.1)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok) -- the puddle's size at the spot it will land (same range + floor rule as the anvil)
		local spot = CI.anvilSpot(root, c.def.lab, CI.aimPoint())
		local col = ok and WHITE or GREY
		ringOutline("GlueRing", spot, c.def.lab.radius, col, ok and 0.4 or 0.82)
		ringOutline("GlueDot", spot, 0.5, col, ok and 0.25 or 0.8)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatGlue") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatGlue") end
		hideAim()
	end,
}

-- ===================== itemsC2 r1: Sticky Bomb, Bumper Post, Bear Trap (aim) =====================
EXT.csticky = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.8, 0.9)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok) -- the blast size at the spot it lands (same range + floor rule as the anvil)
		local spot = CI.anvilSpot(root, c.def.lab, CI.aimPoint())
		local col = ok and WHITE or GREY
		ringOutline("StickyRing", spot, c.def.lab.radius, col, ok and 0.45 or 0.82)
		ringOutline("StickyDot", spot, 0.5, col, ok and 0.25 or 0.8)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatSticky") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatSticky") end
		hideAim()
	end,
}
EXT.cbumper = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.6, 1.2)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok) -- where the post stands + its bounce reach; grey when there is no ground there
		local spot, solid = CI.anvilSpot(root, c.def.lab, CI.aimPoint())
		local good = ok and solid
		local col = good and WHITE or GREY
		ringOutline("BumperRing", spot, c.def.lab.radius, col, good and 0.4 or 0.82)
		ringOutline("BumperDot", spot, 1.0, col, good and 0.25 or 0.8)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatBumper") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatBumper") end
		hideAim()
	end,
}
EXT.cbeartrap = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Pan", handleOf(c.tool), 0.4, 1.3)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok)
		local spot, solid = CI.anvilSpot(root, c.def.lab, CI.aimPoint())
		local good = ok and solid
		local col = good and WHITE or GREY
		ringOutline("TrapRing", spot, c.def.lab.radius, col, good and 0.35 or 0.82)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatTrap") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatTrap") end
		hideAim()
	end,
}

EXT.cwhoopee = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Squeak", handleOf(c.tool), 0.5, 0.8)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok)
		local spot, solid = CI.anvilSpot(root, c.def.lab, CI.aimPoint())
		local good = ok and solid
		ringOutline("WhoopRing", spot, c.def.lab.radius, good and WHITE or GREY, good and 0.35 or 0.82)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatWhoop") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatWhoop") end
		hideAim()
	end,
}

-- ===================== itemsC2 r2: Thunder Cloud, Smoke Bomb, Bola (aim) =====================
EXT.ccloud = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Wind", handleOf(c.tool), 0.6, 1.4)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok) -- where the cloud forms + its strike size
		local spot = CI.anvilSpot(root, c.def.lab, CI.aimPoint())
		local col = ok and WHITE or GREY
		ringOutline("CloudRing", spot, c.def.lab.radius, col, ok and 0.4 or 0.82)
		ringOutline("CloudDot", spot, 0.5, col, ok and 0.25 or 0.8)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatCloud") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatCloud") end
		hideAim()
	end,
}
EXT.csmokebomb = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Pan", handleOf(c.tool), 0.5, 0.7)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok) -- the cloud's size around your feet
		local g = floorAt(root.Position, 1, 10, aimFolder) or (root.Position - Vector3.new(0, 3, 0))
		ringOutline("SmokeRing", g, c.def.lab.radius, ok and WHITE or GREY, ok and 0.6 or 0.88)
	end,
	unequip = hideAim,
}
EXT.cbola = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("ArrowWhoosh", handleOf(c.tool), 0.9, 1.1)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok) -- a dotted line from you toward the crosshair, as far as the bola flies
		local T = c.def.lab
		local o = root.Position + Vector3.new(0, 1.2, 0)
		local p = CI.aimPoint()
		local d = (p and (p - o).Magnitude > 2) and (p - o).Unit or aimLook(root)
		local pts = {}
		for i = 1, 10 do table.insert(pts, o + d * (T.range * i / 10) - Vector3.new(0, 0.08, 0)) end
		dots("BolaLine", pts, ok and WHITE or GREY, ok and 0.45 or 0.85)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatBola") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatBola") end
		hideAim()
	end,
}

-- ===================== itemsC2 r3: Frying Pan, Flash Bomb, Grabby Hand (aim) =====================
EXT.cpan = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.6, 1.3)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
}
EXT.cflash = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.7, 1.2)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok)
		local spot = CI.anvilSpot(root, c.def.lab, CI.aimPoint())
		local col = ok and WHITE or GREY
		ringOutline("FlashRing", spot, c.def.lab.popR, col, ok and 0.4 or 0.82)
		ringOutline("FlashDot", spot, 0.5, col, ok and 0.25 or 0.8)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatFlash") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatFlash") end
		hideAim()
	end,
}
EXT.cgrab = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.8, 0.8)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok) -- Nov 2 day: the reach along your aim line (the pick follows the line, not a wide cone)
		local T = c.def.lab
		local g = floorAt(root.Position, 1, 8, aimFolder) or (root.Position - Vector3.new(0, 3, 0))
		local look = aimLook(root)
		local pts = {}
		for i = 1, 7 do table.insert(pts, g + look * (T.reach * i / 7) + Vector3.new(0, 0.15, 0)) end
		dots("GrabLane", pts, ok and WHITE or GREY, ok and 0.45 or 0.85)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatGrab") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatGrab") end
		hideAim()
	end,
}

-- ===================== itemsC2 r4: Spud Bomb, Wind-Up Chomper, Cactus Suit (aim) =====================
EXT.cpotato = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.8, 1.2)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok)
		local T = c.def.lab
		local o = root.Position + Vector3.new(0, 1.2, 0)
		local p = CI.aimPoint()
		local d = (p and (p - o).Magnitude > 2) and (p - o).Unit or aimLook(root)
		local pts = {}
		for i = 1, 10 do table.insert(pts, o + d * (T.range * i / 10) - Vector3.new(0, 0.08, 0)) end
		dots("PotatoLine", pts, ok and WHITE or GREY, ok and 0.45 or 0.85)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatPotato") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatPotato") end
		hideAim()
	end,
}
EXT.cchomp = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.5, 1.4)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok) -- where it is set down, and which way it starts walking
		local look = aimLook(root)
		local g = floorAt(root.Position + look * 2.5, 2, 8, aimFolder)
		if not g then hideAim() return end
		ringOutline("ChompSpot", g, 1.1, ok and WHITE or GREY, ok and 0.35 or 0.8)
		local pts = {}
		for i = 1, 5 do table.insert(pts, g + look * (1.5 + i * 1.2) + Vector3.new(0, 0.1, 0)) end
		dots("ChompPath", pts, ok and WHITE or GREY, ok and 0.5 or 0.85)
	end,
	unequip = function(c) hideAim() end,
}
EXT.ccactus = {
	fire = function(c)
		api.playSwing(c)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
}

-- ===================== itemsC2 r7: Trip Wire, Snow Plow (aim) =====================
EXT.cwire = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Whoosh", handleOf(c.tool), 0.5, 1.5)
		api.send(c.id, { phase = "release", dir = api.camLook(), pos = CI.aimPoint() })
	end,
	aim = function(c, root, ok) -- the wire's line: from your feet to the aimed spot, clamped to its length
		local T = c.def.lab
		local A = floorAt(root.Position, 1, 8, aimFolder)
		if not A then hideAim() return end
		local p = CI.aimPoint()
		local f = p and flat(p - A) or aimLook(root) * T.range
		if f.Magnitude > T.range then f = f.Unit * T.range end
		if f.Magnitude < T.minLen then f = (f.Magnitude > 0.1 and f.Unit or aimLook(root)) * T.minLen end
		local pts = {}
		for i = 0, 10 do table.insert(pts, A + f * (i / 10) + Vector3.new(0, 0.3, 0)) end
		dots("WireLine", pts, ok and WHITE or GREY, ok and 0.4 or 0.85)
	end,
	equip = function(c) if Cross and Cross.acquire then pcall(Cross.acquire, "CombatWire") end end,
	unequip = function(c)
		if Cross and Cross.release then pcall(Cross.release, "CombatWire") end
		hideAim()
	end,
}
EXT.cplow = {
	fire = function(c)
		api.playSwing(c)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok) -- the first stretch of the charge lane, as wide as the plow (a floor gap ends the dots)
		local look = aimLook(root)
		local pts = {}
		local g0 = floorAt(root.Position, 1, 8, aimFolder)
		if g0 then
			local y = g0.Y
			for i = 1, 8 do
				local q = root.Position + look * (2 + i * 1.6)
				local g = floorAt(Vector3.new(q.X, y, q.Z), 2.5, 4, aimFolder)
				if not g then break end
				y = g.Y
				table.insert(pts, Vector3.new(q.X, y + 0.1, q.Z))
			end
		end
		dots("PlowLane", pts, ok and WHITE or GREY, ok and 0.4 or 0.82)
	end,
	unequip = hideAim,
}
EXT.cgull = {
	fire = function(c)
		api.playSwing(c)
		FX.sound("Flap", handleOf(c.tool), 1.0, 0.9)
		FX.aura(c.tool, true, 30)
		api.send(c.id, { phase = "release", dir = api.camLook() })
	end,
	aim = function(c, root, ok) -- the gull's call range around you (it picks the nearest enemy inside it)
		local g = floorAt(root.Position, 1, 8, aimFolder)
		if not g then hideAim() return end
		ringOutline("GullRange", g, c.def.lab.range or 30, ok and WHITE or GREY, ok and 0.55 or 0.85)
	end,
	unequip = hideAim,
}
for k, v in pairs(EXT) do Lab.ext[k] = v end
CI.EXT = EXT

-- ===================== effects everyone sees (from the server) =====================
local function ringPart(radius, color, transp, thick)
	local assets = IS:FindFirstChild("LabAssets")
	local tpl = assets and assets:FindFirstChild("Ring")
	local m
	if tpl then
		m = tpl:Clone()
		m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false m.CastShadow = false
		m.Size = Vector3.new(radius * 2, thick or 0.5, radius * 2)
		m.Material = Enum.Material.Neon
		m.Color = color
		m.Transparency = transp
		m.Parent = folder()
	else
		m = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick or 0.2, radius * 2, radius * 2), Color = color, Transparency = math.max(transp, 0.6), Parent = folder() })
	end
	return m, tpl ~= nil
end
local function placeRing(m, isMesh, pos, radius, thick)
	if isMesh then
		m.Size = Vector3.new(radius * 2, thick or 0.5, radius * 2)
		m.CFrame = CFrame.new(pos)
	else
		m.Size = Vector3.new(thick or 0.2, radius * 2, radius * 2)
		m.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	end
end

-- SHOCKWAVE DRUM: the beat on the drum, then a ground ring rolling out to the radius at the server's speed
-- GULL CALL (Nov 5): every client draws its own copy of the bird (white ball body, flapping grey wings, orange
-- beak); the server owns the timing and the hit. cgull = orbit over the owner, cgullDive = the swoop, cgullHit = KAPOW.
local gullRec = setmetatable({}, { __mode = "k" }) -- [owner char] = { m, body, wl, wr, beak, conn }
local function gullModel(pos)
	local m = Instance.new("Model")
	m.Name = "SOPGullLocal"
	local function gp(name, size, color, shape)
		local p = Instance.new("Part")
		p.Name = name
		if shape then p.Shape = shape end
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
		p.Parent = m
		return p
	end
	local body = gp("Body", Vector3.new(1.3, 1.3, 1.3), C(245, 247, 250), Enum.PartType.Ball)
	local wl = gp("WingL", Vector3.new(1.7, 0.14, 0.8), C(205, 212, 222))
	local wr = gp("WingR", Vector3.new(1.7, 0.14, 0.8), C(205, 212, 222))
	local beak = gp("Beak", Vector3.new(0.28, 0.24, 0.55), C(255, 190, 60))
	body.CFrame = CFrame.new(pos)
	m.Parent = folder()
	return { m = m, body = body, wl = wl, wr = wr, beak = beak }
end
local function gullPlace(rec, pos, look, flap)
	local cf = CFrame.lookAt(pos, pos + (look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)))
	rec.body.CFrame = cf
	rec.wl.CFrame = cf * CFrame.new(-0.95, 0.15, 0) * CFrame.Angles(0, 0, -flap)
	rec.wr.CFrame = cf * CFrame.new(0.95, 0.15, 0) * CFrame.Angles(0, 0, flap)
	rec.beak.CFrame = cf * CFrame.new(0, 0.08, -0.85)
end
local function gullGone(char)
	local rec = gullRec[char]
	if not rec then return end
	gullRec[char] = nil
	if rec.conn then rec.conn:Disconnect() end
	if rec.m and rec.m.Parent then rec.m:Destroy() end
end
H.cgullMark = function(id, model, warn)
	local r = rootOf(model)
	if not r then return end
	FX.sound("Squeak", r.Position, 1.0, 1.5)
	FX.word(r, "SQUAWK!", C(255, 200, 60), true)
	local g = Instance.new("Part")
	g.Name = "GullMark"
	g.Shape = Enum.PartType.Cylinder
	g.Size = Vector3.new(0.12, 7, 7)
	g.CFrame = CFrame.new(r.Position - Vector3.new(0, 2.4, 0)) * CFrame.Angles(0, 0, math.rad(90))
	g.Anchored = true g.CanCollide = false g.CanTouch = false g.CanQuery = false g.CastShadow = false
	g.Material = Enum.Material.Neon
	g.Color = C(255, 200, 60)
	g.Transparency = 0.4
	g.Parent = folder()
	FX.tween(g, math.max(0.1, (warn or 0.9) - 0.1), { Transparency = 1 })
	Debris:AddItem(g, warn or 0.9)
end
H.cgull = function(id, char, warn)
	if typeof(char) ~= "Instance" then return end
	local root = rootOf(char)
	if not root then return end
	gullGone(char)
	local rec = gullModel(root.Position + Vector3.new(3, 10, 0))
	gullRec[char] = rec
	FX.sound("Flap", root.Position + Vector3.new(0, 8, 0), 1.1, 0.8)
	local t0 = now()
	local dur = warn or 0.9
	rec.conn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		local r = rootOf(char)
		if t > dur + 2 or not r or not rec.m.Parent then gullGone(char) return end
		if t > dur + 0.05 then return end -- the dive event lands any frame now; hold the last orbit pose
		local ang = t * 5
		local pos = r.Position + Vector3.new(math.cos(ang) * 3, 10 + math.sin(t * 3) * 0.6, math.sin(ang) * 3)
		gullPlace(rec, pos, Vector3.new(-math.sin(ang), 0, math.cos(ang)), math.sin(t * 18) * 0.5)
	end)
end
H.cgullDive = function(id, char, from, to, dur)
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
	local rec = gullRec[char]
	if not rec then return end
	if rec.conn then rec.conn:Disconnect() rec.conn = nil end
	FX.sound("Whoosh", from, 1.1, 1.3)
	local t0 = now()
	local d = dur or 0.5
	rec.conn = RunService.Heartbeat:Connect(function()
		local al = math.clamp((now() - t0) / d, 0, 1)
		if now() - t0 > d + 2 or not rec.m.Parent then gullGone(char) return end
		local pos = from:Lerp(to, al) + Vector3.new(0, math.sin(al * math.pi) * 1.5, 0)
		gullPlace(rec, pos, to - from, math.sin(now() * 24) * 0.7)
	end)
end
H.cgullHit = function(id, char, pos)
	if typeof(pos) ~= "Vector3" then return end
	FX.sound("Pow", pos, 1.0, 0.8)
	FX.burst(pos + Vector3.new(0, 0.6, 0), { color = C(245, 247, 250), color2 = C(205, 212, 222), n = 16, speed = 14, life = 0.7, size = 1.2, tex = "smoke" })
	FX.burst(pos + Vector3.new(0, 0.6, 0), { color = C(255, 200, 60), n = 8, speed = 10, life = 0.4, size = 0.7, tex = "star" })
	shakeNear(pos, 1.2, 24)
	gullGone(char)
end
H.cgullNone = function(id, char, pos)
	if typeof(pos) ~= "Vector3" then return end
	FX.sound("Squeak", pos, 0.7, 1.6)
	local r = rootOf(char)
	if r and isMe(char) then FX.word(r, "No one close!", WHITE, false) end
end
H.cdrum = function(id, char, center, radius, speed, delay, token)
	local col = COL.ShockwaveDrum
	local tool = api.toolOf(char)
	local hp = handleOf(tool)
	local at = hp and hp.Position or center + Vector3.new(0, 3, 0)
	FX.pop(at, col.hot, 3, 0.12)
	FX.burst(at, { color = col.hot, color2 = col.edge, n = 10, speed = 18, life = 0.3, size = 0.6, tex = "star" })
	FX.sound("Drum", at, 1.5, 0.75)
	FX.sound("Boom", center, 0.6, 1.4)
	local dur = radius / math.max(speed, 1)
	task.delay(delay or 0, function()
		local p = center + Vector3.new(0, 0.25, 0)
		local front, mesh1 = ringPart(1, col.main, 0.05, 0.9)
		local back, mesh2 = ringPart(1, col.edge, 0.35, 0.5)
		placeRing(front, mesh1, p, 1, 0.9)
		placeRing(back, mesh2, p, 0.6, 0.5)
		if not vfx("dust", center, col.hot, 1.4) then
			FX.burst(center, { color = col.hot, n = 10, speed = 20, life = 0.4, size = 1.2, tex = "smoke", spread = 80,
				cf = CFrame.new(center) * CFrame.Angles(math.rad(90), 0, 0) })
		end
		FX.light(p, col.main, 6, 16, 0.3)
		shakeNear(center, 1.6, radius + 4)
		local t0 = now()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local k = (now() - t0) / dur
			if k >= 1 or not front.Parent then
				conn:Disconnect()
				if front.Parent then FX.tween(front, 0.18, { Transparency = 1 }) Debris:AddItem(front, 0.2) end
				if back.Parent then FX.tween(back, 0.18, { Transparency = 1 }) Debris:AddItem(back, 0.2) end
				return
			end
			local r = math.max(0.5, radius * k)
			placeRing(front, mesh1, p, r, 0.9 - 0.4 * k)
			placeRing(back, mesh2, p, math.max(0.4, r * 0.82), 0.5)
			front.Transparency = 0.05 + 0.45 * k
			back.Transparency = 0.35 + 0.55 * k
		end)
		Debris:AddItem(front, dur + 1)
		Debris:AddItem(back, dur + 1)
		-- dust kicked up along the front (a handful of puffs, fewer on low)
		local puffs = lowFx() and 3 or 7
		for i = 1, puffs do
			task.delay(dur * i / (puffs + 1), function()
				local a = math.random() * math.pi * 2
				local rr = radius * i / (puffs + 1)
				local q = center + Vector3.new(math.cos(a) * rr, 0.3, math.sin(a) * rr)
				FX.burst(q, { color = col.hot, n = 4, speed = 8, life = 0.35, size = 1.1, tex = "smoke", spread = 50,
					cf = CFrame.new(q) * CFrame.Angles(math.rad(90), 0, 0) })
			end)
		end
	end)
end
H.cdrumDodge = function(id, model, pos)
	local r = rootOf(model)
	local p = (r and r.Position or pos) - Vector3.new(0, 3, 0)
	FX.burst(p, { color = WHITE, color2 = COL.ShockwaveDrum.hot, n = 6, speed = 10, life = 0.3, size = 0.5, tex = "star" })
	if isMe(model) then FX.sound("Whoosh", p, 0.5, 1.4) end
end

-- ANVIL DROP: the shadow + red warning ring on the ground, the anvil falling from the sky, the slam
local function anvilModel(scale)
	local m = Instance.new("Model")
	m.Name = "CombatAnvil"
	local iron = C(72, 78, 92)
	local function blk(size, off, color, shape)
		local p = FX.part({ Size = size * scale, Color = color or iron, Transparency = 0, Parent = m })
		p.Material = Enum.Material.Metal
		if shape then p.Shape = shape end
		p:SetAttribute("Off", off * scale)
		return p
	end
	blk(Vector3.new(2.2, 0.5, 1.4), Vector3.new(0, -0.95, 0))
	blk(Vector3.new(1.2, 0.8, 0.8), Vector3.new(0, -0.3, 0))
	blk(Vector3.new(2.6, 0.6, 1.3), Vector3.new(0.1, 0.4, 0), C(96, 104, 120))
	local horn = blk(Vector3.new(1.3, 0.6, 1.0), Vector3.new(-1.85, 0.4, 0), C(96, 104, 120))
	local wm = Instance.new("SpecialMesh") wm.MeshType = Enum.MeshType.Wedge wm.Parent = horn
	horn:SetAttribute("Rot", true)
	blk(Vector3.new(2.62, 0.08, 1.32), Vector3.new(0.1, 0.71, 0), C(200, 210, 225)) -- the polished face
	m.Parent = folder()
	return m
end
local function placeAnvil(m, pos, yaw)
	local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			local cf = base * CFrame.new(p:GetAttribute("Off") or Vector3.zero)
			if p:GetAttribute("Rot") then cf = cf * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, 0) end
			p.CFrame = cf
		end
	end
end
CI.anvilModel, CI.placeAnvil = anvilModel, placeAnvil
H.canvilMark = function(id, char, spot, radius, delay, token, solid)
	local col = COL.AnvilDrop
	local p = spot + Vector3.new(0, 0.1, 0)
	local shadow = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, radius * 0.5, radius * 0.5), Color = C(10, 10, 16),
		Transparency = 0.75, CFrame = CFrame.new(p) * CFrame.Angles(0, 0, math.rad(90)), Parent = folder() })
	shadow.Material = Enum.Material.SmoothPlastic
	FX.tween(shadow, delay, { Size = Vector3.new(0.06, radius * 2, radius * 2), Transparency = 0.35 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(shadow, delay + 0.2)
	local warn, isMesh = ringPart(radius, WHITE, 0.3, 0.2) -- Nov 2 day: thin white, not red
	placeRing(warn, isMesh, p + Vector3.new(0, 0.05, 0), radius, 0.35)
	Debris:AddItem(warn, delay + 0.15)
	task.spawn(function() -- the warning ring blinks faster as the anvil comes down
		local t0 = now()
		while warn.Parent and now() - t0 < delay do
			local k = (now() - t0) / delay
			warn.Transparency = (math.floor((now() - t0) * (6 + 14 * k)) % 2 == 0) and 0.15 or 0.6
			task.wait(0.03)
		end
	end)
	local scale = 2.2
	local m = anvilModel(scale)
	local yaw = math.random() * math.pi * 2
	local h = 46
	local t0 = now()
	CI.anvils[token] = { m = m }
	FX.sound("ArrowWhoosh", p + Vector3.new(0, 20, 0), 1.2, 0.55)
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((now() - t0) / delay, 0, 1)
		if not m.Parent then conn:Disconnect() return end
		placeAnvil(m, p + Vector3.new(0, 1.15 * scale + h * (1 - k * k), 0), yaw + k * 0.6)
		if k >= 1 then conn:Disconnect() end
	end)
	Debris:AddItem(m, delay + 2)
end
H.canvilHit = function(id, spot, radius, token)
	local col = COL.AnvilDrop
	local A = CI.anvils[token]
	CI.anvils[token] = nil
	local p = spot + Vector3.new(0, 0.2, 0)
	FX.sound("Pan", p, 1.6, 0.6)
	FX.sound("Boom", p, 1, 0.9)
	if not vfx("explosion", p, radius, col.edge, { fire = false, smoke = C(120, 110, 100), shake = 1 }) then
		FX.pop(p + Vector3.new(0, 1, 0), col.hot, radius * 1.4, 0.18)
		FX.ring(p, col.hot, 1, radius * 1.3, 0.35, nil, 0.6)
		FX.burst(p, { color = C(190, 180, 160), n = 18, speed = 26, life = 0.6, size = 1.6, tex = "smoke", spread = 70,
			cf = CFrame.new(p) * CFrame.Angles(math.rad(90), 0, 0) })
		FX.burst(p, { color = col.hot, color2 = col.edge, n = 16, speed = 40, life = 0.35, size = 0.7, tex = "star" })
		FX.light(p, col.edge, 8, radius * 3, 0.3)
	end
	shakeNear(p, 2.2, radius * 4)
	if A and A.m and A.m.Parent then -- it sits a moment, then sinks into the ground and is gone
		local m = A.m
		task.delay(0.5, function()
			for _, q in ipairs(m:GetChildren()) do
				if q:IsA("BasePart") then FX.tween(q, 0.45, { Transparency = 1, CFrame = q.CFrame - Vector3.new(0, 2.5, 0) }) end
			end
			Debris:AddItem(m, 0.5)
		end)
	end
end

-- TORNADO JAR: a spinning funnel of rings + swirling dust that drifts over the server's path; caught fighters spin in it
local function tornadoModel()
	local col = COL.TornadoJar
	local m = Instance.new("Model")
	m.Name = "CombatTornado"
	local rings = {}
	local layers = lowFx() and 5 or 8
	for i = 1, layers do
		local k = (i - 1) / (layers - 1)
		local r = 1.2 + 3.8 * k
		local part, isMesh = ringPart(r, i % 2 == 0 and col.main or col.hot, 0.35 + 0.25 * k, 0.6)
		part.Parent = m
		table.insert(rings, { p = part, mesh = isMesh, r = r, y = 0.6 + 10 * k, ph = math.random() * 6.28 })
	end
	local core = FX.part({ Size = Vector3.new(1, 1, 1), Transparency = 1, Parent = m })
	core.Name = "Core"
	if not lowFx() then
		local at = Instance.new("Attachment") at.Parent = core
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = FX.TEX.smoke
		pe.Color = ColorSequence.new(col.hot, col.edge)
		pe.LightEmission = 0.3
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.2) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		pe.Lifetime = NumberRange.new(0.5, 0.8)
		pe.Rate = 26
		pe.Speed = NumberRange.new(6, 10)
		pe.SpreadAngle = Vector2.new(25, 25)
		pe.EmissionDirection = Enum.NormalId.Top
		pe.RotSpeed = NumberRange.new(200, 360)
		pe.Rotation = NumberRange.new(0, 360)
		pe.Parent = at
	end
	m.Parent = folder()
	return m, rings, core
end
H.ctornado = function(id, char, start, dir, speed, life, radius, token)
	local old = CI.tornados[token]
	if old and old.m.Parent then old.m:Destroy() end
	local m, rings, core = tornadoModel()
	local snd = FX.sound("Wind", core, 1.1, 0.8, life + 0.6)
	if snd then snd.Looped = true end
	local tor = { m = m, rings = rings, core = core, pos = start, dir = dir, speed = speed, life = life, t0 = now(), snd = snd }
	CI.tornados[token] = tor
	FX.burst(start, { color = COL.TornadoJar.hot, n = 12, speed = 18, life = 0.5, size = 1.4, tex = "smoke" })
	FX.sound("Whoosh", start, 1, 0.7)
	Debris:AddItem(m, life + 1.5)
end
local function endTornado(tor)
	if not tor or tor.ended then return end
	tor.ended = true
	if tor.snd then tor.snd:Destroy() end
	FX.burst(tor.pos + Vector3.new(0, 3, 0), { color = COL.TornadoJar.hot, n = 14, speed = 22, life = 0.5, size = 1.6, tex = "smoke" })
	for _, R in ipairs(tor.rings) do
		if R.p.Parent then FX.tween(R.p, 0.35, { Transparency = 1 }) end
	end
	Debris:AddItem(tor.m, 0.4)
end
H.ctornadoEnd = function(id, token, pos)
	local tor = CI.tornados[token]
	CI.tornados[token] = nil
	if tor then
		if typeof(pos) == "Vector3" then tor.pos = pos end
		endTornado(tor)
	end
end
H.ctornadoCatch = function(id, model, token, spinTime, ownerId)
	local root = rootOf(model)
	if not root then return end
	local col = COL.TornadoJar
	FX.flash(model, col.hot, 0.25)
	FX.sound("Whoosh", root, 1.1, 0.9)
	FX.burst(root.Position, { color = col.hot, color2 = col.main, n = 12, speed = 18, life = 0.4, size = 0.9, tex = "smoke" })
	local tr = nil
	if not lowFx() then
		local a0 = Instance.new("Attachment") a0.Name = "CTorA0" a0.Position = Vector3.new(0, 1.2, 0) a0.Parent = root
		local a1 = Instance.new("Attachment") a1.Name = "CTorA1" a1.Position = Vector3.new(0, -1.2, 0) a1.Parent = root
		tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Color = ColorSequence.new(col.hot, col.main)
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		tr.LightEmission = 0.6 tr.Lifetime = 0.3
		tr.Parent = root
		Debris:AddItem(a0, spinTime + 0.6) Debris:AddItem(a1, spinTime + 0.6) Debris:AddItem(tr, spinTime + 0.6)
	end
	if isMe(model) then
		FX.tint(C(220, 240, 255), 0.5)
		if not calm() then FX.shake(1.2, spinTime) end
	end
	api.attackerFeel(ownerId, false)
end
H.ctornadoFling = function(id, model, pos, dir)
	local col = COL.TornadoJar
	local cf = (typeof(dir) == "Vector3" and dir.Magnitude > 0.1) and CFrame.lookAt(pos, pos + dir) or CFrame.new(pos)
	FX.burst(pos, { cf = cf, color = col.hot, color2 = col.main, n = 16, speed = 40, life = 0.4, size = 1, spread = 30, tex = "streak" })
	FX.sound("Wind", pos, 0.9, 1.3, 1.2)
end

-- the tornados drift on the client the way the server moves them (same speed, same floor rule)
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	for tok, tor in pairs(CI.tornados) do
		local age = now() - tor.t0
		if age > tor.life + 0.8 or not tor.m.Parent then
			CI.tornados[tok] = nil
			endTornado(tor)
		elseif not tor.ended then
			local p = tor.pos + tor.dir * tor.speed * dt
			local g = floorAt(p, 8, 12)
			tor.pos = Vector3.new(p.X, g and g.Y or tor.pos.Y, p.Z)
			local spin = calm() and 4 or 9
			local grow = math.clamp(age / 0.35, 0.2, 1)
			for i, R in ipairs(tor.rings) do
				local wob = Vector3.new(math.cos(age * 3 + R.ph) * 0.35 * i / #tor.rings, 0, math.sin(age * 3 + R.ph) * 0.35 * i / #tor.rings)
				local cf = CFrame.new(tor.pos + Vector3.new(0, R.y * grow, 0) + wob) * CFrame.Angles(0, age * spin * (i % 2 == 0 and 1 or -1.3) + R.ph, 0)
				if R.mesh then
					R.p.Size = Vector3.new(R.r * 2 * grow, 0.6, R.r * 2 * grow)
					R.p.CFrame = cf
				else
					R.p.Size = Vector3.new(0.3, R.r * 2 * grow, R.r * 2 * grow)
					R.p.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
				end
			end
			tor.core.CFrame = CFrame.new(tor.pos + Vector3.new(0, 0.5, 0))
		end
	end
end)
-- ===================== r2: BOWLING BALL / KICK ME SIGN / IRON ANCHOR / LIFE BUOY =====================
FX.COL.BowlingBall = { main = C(70, 60, 200), hot = C(235, 235, 255), edge = C(255, 210, 80) }
FX.COL.KickMeSign = { main = C(230, 190, 120), hot = C(255, 245, 220), edge = C(230, 40, 40) }
FX.COL.IronAnchor = { main = C(95, 105, 125), hot = C(220, 230, 245), edge = C(60, 66, 80) }
FX.COL.LifeBuoy = { main = C(255, 90, 70), hot = C(255, 255, 255), edge = C(120, 210, 255) }
CI.balls, CI.signs, CI.anchors, CI.buoys = {}, {}, {}, {}
local function bodyPart(model)
	return model and (model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or model:FindFirstChild("HumanoidRootPart"))
end
-- a client-only prop welded to a character (massless, no collisions); offset in that body part's frame
local function weldProp(model, parts, offset)
	local bp = bodyPart(model)
	if not bp then return nil end
	local m = Instance.new("Model")
	m.Name = "CombatProp"
	for _, p in ipairs(parts) do
		p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true p.CastShadow = false
		p.CFrame = bp.CFrame * offset * (p:GetAttribute("Off") or CFrame.new())
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = bp, p
		w.Parent = p
		p.Parent = m
	end
	m.Parent = folder()
	return m
end
local function propPart(size, color, offCF, shape, mat)
	local p = Instance.new("Part")
	p.Size = size p.Color = color p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p:SetAttribute("Off", offCF)
	return p
end

-- BOWLING BALL: the ball rolls on the client along the server's path rule (same speed, same floor / gap rule)
local function ballModel(r)
	local col = COL.BowlingBall
	local b = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(r * 2, r * 2, r * 2), Color = col.main, Transparency = 0, Parent = folder() })
	b.Material = Enum.Material.SmoothPlastic
	b.Reflectance = 0.15
	for i, o in ipairs({ Vector3.new(0.35, 0.55, -0.6), Vector3.new(-0.35, 0.55, -0.6), Vector3.new(0, 0.2, -0.85) }) do
		local h = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.42, 0.42, 0.42) * r, Color = C(20, 20, 30), Transparency = 0, Parent = b })
		h.Name = "Hole" .. i
		h:SetAttribute("Off", o * r * 0.86)
	end
	return b
end
H.cbowl = function(id, char, start, dir, speed, life, r, gapHop, delay, token)
	local old = CI.balls[token]
	if old and old.b.Parent then old.b:Destroy() end
	local b = ballModel(r)
	b.CFrame = CFrame.new(start)
	local ball = { b = b, pos = start, dir = dir, speed = speed, life = life, r = r, gapHop = gapHop, t0 = now() + (delay or 0), air = 0, roll = 0, char = char, vy = 0 }
	CI.balls[token] = ball
	FX.sound("Pan", start, 0.5, 0.5)
	Debris:AddItem(b, life + (delay or 0) + 3)
end
H.cbowlHit = function(id, model, pos, dir, pins)
	local col = COL.BowlingBall
	FX.pop(pos, col.hot, 3, 0.12)
	FX.burst(pos, { color = col.hot, color2 = col.edge, n = 10, speed = 24, life = 0.35, size = 0.6, tex = "star" })
	FX.sound("Pan", pos, 1.1, 1.1 + 0.08 * (pins or 1))
	shakeNear(pos, 1, 14)
	if pins == 3 then
		local r = rootOf(model)
		if r then FX.word(r, "STRIKE!", col.edge, true) end
		FX.burst(pos + Vector3.new(0, 2, 0), { color = col.edge, color2 = col.hot, n = 20, speed = 30, life = 0.6, size = 0.8, tex = "star" })
	end
end
H.cbowlEnd = function(id, token, pos, why, pins)
	local ball = CI.balls[token]
	CI.balls[token] = nil
	if not ball then return end
	if ball.snd then ball.snd:Destroy() end
	local b = ball.b
	if not b.Parent then return end
	if typeof(pos) == "Vector3" and why ~= "fall" then ball.pos = pos b.CFrame = CFrame.new(pos) end
	if why == "wall" then
		FX.sound("Pan", ball.pos, 1, 0.7)
		FX.burst(ball.pos, { color = C(200, 190, 170), n = 8, speed = 12, life = 0.4, size = 1, tex = "smoke" })
	end
	-- it drops away (off an edge) or just fades where it stopped
	local fall = why == "fall"
	for _, q in ipairs({ b, table.unpack(b:GetChildren()) }) do
		if q:IsA("BasePart") then FX.tween(q, fall and 0.8 or 0.35, { Transparency = 1 }) end
	end
	if fall then FX.tween(b, 0.8, { CFrame = b.CFrame - Vector3.new(0, 18, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
	Debris:AddItem(b, fall and 0.9 or 0.4)
end
local function stepBalls(dt)
	for tok, ball in pairs(CI.balls) do
		local b = ball.b
		local t = now()
		if not b.Parent or t - ball.t0 > ball.life + 1 then
			CI.balls[tok] = nil
			if ball.snd then ball.snd:Destroy() end
			if b.Parent then b:Destroy() end
		elseif t >= ball.t0 then
			local p = ball.pos + ball.dir * ball.speed * dt
			local g = floorAt(Vector3.new(p.X, ball.pos.Y - ball.r, p.Z), 2.5, 4)
			if g then ball.air = 0 p = Vector3.new(p.X, g.Y + ball.r, p.Z) else ball.air += dt end
			if ball.air <= ball.gapHop then ball.pos = p end
			ball.roll += ball.speed * dt / ball.r
			local axis = Vector3.new(ball.dir.Z, 0, -ball.dir.X)
			local rot = (axis.Magnitude > 0.1) and CFrame.fromAxisAngle(axis.Unit, -ball.roll) or CFrame.new()
			b.CFrame = CFrame.new(ball.pos) * rot
			for _, h in ipairs(b:GetChildren()) do
				if h:IsA("BasePart") then h.CFrame = b.CFrame * CFrame.new(h:GetAttribute("Off") or Vector3.zero) end
			end
		else
			b.CFrame = CFrame.new(ball.pos)
		end
	end
end

-- KICK ME SIGN: a cardboard sign taped to their back with KICK ME on it, for everyone to see
local function signModel(model)
	local col = COL.KickMeSign
	local board = propPart(Vector3.new(2.1, 1.5, 0.08), col.main, CFrame.new(), nil, Enum.Material.Cardboard)
	local tape1 = propPart(Vector3.new(0.5, 0.18, 0.1), C(240, 240, 235), CFrame.new(-0.85, 0.68, 0.01) * CFrame.Angles(0, 0, math.rad(25)))
	local tape2 = propPart(Vector3.new(0.5, 0.18, 0.1), C(240, 240, 235), CFrame.new(0.85, 0.68, 0.01) * CFrame.Angles(0, 0, math.rad(-25)))
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(210, 150)
	sg.LightInfluence = 0.3
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Size = UDim2.fromScale(0.9, 0.84)
	tl.Position = UDim2.fromScale(0.05, 0.08)
	tl.Font = Enum.Font.FredokaOne
	tl.Text = "KICK\nME"
	tl.TextScaled = true
	tl.TextColor3 = col.edge
	tl.Rotation = -4
	tl.Parent = sg
	sg.Parent = board
	-- on the back: torso local +Z is behind the character
	return weldProp(model, { board, tape1, tape2 }, CFrame.new(0, 0.15, 0.56))
end
H.ckickme = function(id, char, target, duration, mult)
	local old = CI.signs[target]
	if old and old.Parent then old:Destroy() end
	local r = rootOf(target)
	local col = COL.KickMeSign
	local m = signModel(target)
	CI.signs[target] = m
	if m then Debris:AddItem(m, duration + 1) end
	if r then
		FX.sound("Pan", r, 0.5, 1.6)
		FX.pop(r.Position + Vector3.new(0, 0.5, 0), col.hot, 2.4, 0.12)
		FX.burst(r.Position, { color = col.main, color2 = col.edge, n = 8, speed = 14, life = 0.3, size = 0.5, tex = "star" })
		FX.word(r, "KICK ME!", col.edge, false)
	end
	FX.flash(target, col.edge, 0.3)
	if isMe(target) then FX.tint(C(255, 225, 225), 0.4) end
end
H.ckickmeEnd = function(id, target)
	local m = CI.signs[target]
	CI.signs[target] = nil
	if m and m.Parent then
		for _, q in ipairs(m:GetChildren()) do
			if q:IsA("BasePart") then
				for _, w in ipairs(q:GetChildren()) do if w:IsA("WeldConstraint") then w:Destroy() end end
				q.CanCollide = false
				FX.tween(q, 0.5, { Transparency = 1 })
			end
		end
		Debris:AddItem(m, 0.6)
	end
end
H.ckickmeMiss = function(id, char, pos)
	FX.burst(pos, { color = COL.KickMeSign.hot, n = 4, speed = 8, life = 0.25, size = 0.4, tex = "star" })
end
H.ckickmeBlock = function(id, char, target, pos)
	FX.sound("Pan", pos, 0.6, 1.8)
	FX.burst(pos, { color = WHITE, n = 6, speed = 12, life = 0.3, size = 0.5, tex = "star" })
end

-- IRON ANCHOR: a heavy anchor on a chain at your hip; the ground thuds when it drops; a grey sheen while heavy
local function anchorModel(model)
	local iron, dark = C(95, 105, 125), C(60, 66, 80)
	local M = Enum.Material.Metal
	local parts = {
		propPart(Vector3.new(0.28, 1.7, 0.28), iron, CFrame.new(0, -0.2, 0), nil, M), -- shank
		propPart(Vector3.new(1.2, 0.22, 0.22), iron, CFrame.new(0, 0.45, 0), nil, M), -- stock
		propPart(Vector3.new(0.5, 0.5, 0.12), dark, CFrame.new(0, 0.85, 0), nil, M), -- ring
		propPart(Vector3.new(1.0, 0.24, 0.26), iron, CFrame.new(-0.42, -0.95, 0) * CFrame.Angles(0, 0, math.rad(35)), nil, M), -- arm L
		propPart(Vector3.new(1.0, 0.24, 0.26), iron, CFrame.new(0.42, -0.95, 0) * CFrame.Angles(0, 0, math.rad(-35)), nil, M), -- arm R
		propPart(Vector3.new(0.3, 0.42, 0.3), dark, CFrame.new(-0.86, -0.62, 0), nil, M), -- fluke L
		propPart(Vector3.new(0.3, 0.42, 0.3), dark, CFrame.new(0.86, -0.62, 0), nil, M), -- fluke R
	}
	for i = 1, 3 do -- the chain up to the belt
		table.insert(parts, propPart(Vector3.new(0.12, 0.3, 0.2), dark, CFrame.new(0, 1.1 + i * 0.26, 0) * CFrame.Angles(0, (i % 2) * math.rad(90), 0), nil, M))
	end
	return weldProp(model, parts, CFrame.new(1.25, -1.3, 0.35) * CFrame.Angles(0, 0, math.rad(8)))
end
H.canchor = function(id, char, duration)
	local col = COL.IronAnchor
	local old = CI.anchors[char]
	if old and old.Parent then old:Destroy() end
	local m = anchorModel(char)
	CI.anchors[char] = m
	if m then Debris:AddItem(m, duration + 1) end
	local r = rootOf(char)
	if r then
		local g = r.Position - Vector3.new(0, 3, 0)
		FX.sound("Pan", r, 1.2, 0.45)
		FX.sound("Boom", r, 0.5, 1.6)
		FX.ring(g + Vector3.new(0, 0.2, 0), col.hot, 1, 5, 0.3, nil, 0.4)
		FX.burst(g, { color = C(190, 180, 160), n = 10, speed = 14, life = 0.45, size = 1.2, tex = "smoke", spread = 70,
			cf = CFrame.new(g) * CFrame.Angles(math.rad(90), 0, 0) })
		FX.word(r, "HEAVY!", col.hot, false)
		shakeNear(g, 1, 10)
	end
	FX.flash(char, col.main, 0.4)
end
H.canchorEnd = function(id, char)
	local m = CI.anchors[char]
	CI.anchors[char] = nil
	if m and m.Parent then
		for _, q in ipairs(m:GetChildren()) do if q:IsA("BasePart") then FX.tween(q, 0.4, { Transparency = 1 }) end end
		Debris:AddItem(m, 0.5)
	end
end

-- LIFE BUOY: a red-and-white ring round your waist; the save = splash + the ring tugging you up and over
local function buoyModel(model)
	local parts = {}
	local N = 12
	local R = 1.45
	for i = 1, N do
		local a = (i - 0.5) / N * math.pi * 2
		local seg = 2 * math.pi * R / N
		local col = (math.floor((i - 1) / 2) % 2 == 0) and C(240, 60, 50) or C(250, 250, 250)
		local p = propPart(Vector3.new(0.5, 0.5, seg * 1.08), col,
			CFrame.new(math.cos(a) * R, 0, math.sin(a) * R) * CFrame.Angles(0, -a, 0))
		table.insert(parts, p)
	end
	return weldProp(model, parts, CFrame.new(0, -0.7, 0))
end
H.cbuoy = function(id, char, duration)
	local old = CI.buoys[char]
	if old and old.Parent then old:Destroy() end
	local m = buoyModel(char)
	CI.buoys[char] = m
	if m then Debris:AddItem(m, duration + 4) end
	local r = rootOf(char)
	if r then
		FX.sound("Equip", r, 1, 0.8)
		FX.burst(r.Position, { color = COL.LifeBuoy.hot, color2 = COL.LifeBuoy.main, n = 8, speed = 10, life = 0.35, size = 0.5, tex = "star" })
	end
end
H.cbuoySave = function(id, char, pos, target)
	local col = COL.LifeBuoy
	FX.sound("Whoosh", pos, 1.2, 0.8)
	FX.sound("Wind", pos, 0.8, 1.4, 1.5)
	FX.burst(pos, { color = col.edge, color2 = col.hot, n = 18, speed = 26, life = 0.5, size = 1, tex = "smoke" })
	FX.pop(pos, col.hot, 4, 0.15)
	local r = rootOf(char)
	if r then
		FX.word(r, "SAVED!", col.main, true)
		if not lowFx() then
			local a0 = Instance.new("Attachment") a0.Name = "CBuoyA0" a0.Position = Vector3.new(0, 1, 0) a0.Parent = r
			local a1 = Instance.new("Attachment") a1.Name = "CBuoyA1" a1.Position = Vector3.new(0, -1, 0) a1.Parent = r
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Color = ColorSequence.new(col.hot, col.edge)
			tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			tr.LightEmission = 0.5 tr.Lifetime = 0.35
			tr.Parent = r
			Debris:AddItem(a0, 3.5) Debris:AddItem(a1, 3.5) Debris:AddItem(tr, 3.5)
		end
	end
	if typeof(target) == "Vector3" then
		FX.ring(target + Vector3.new(0, 0.2, 0), col.hot, 1, 4, 0.5, nil, 0.3)
	end
	if isMe(char) then FX.tint(C(220, 240, 255), 0.5) end
end
H.cbuoyEnd = function(id, char, why)
	local m = CI.buoys[char]
	CI.buoys[char] = nil
	if m and m.Parent then
		local r = rootOf(char)
		if why == "saved" and r then
			FX.burst(r.Position, { color = COL.LifeBuoy.main, color2 = WHITE, n = 10, speed = 16, life = 0.4, size = 0.6, tex = "star" })
			FX.sound("Pan", r, 0.4, 1.9)
		end
		for _, q in ipairs(m:GetChildren()) do if q:IsA("BasePart") then FX.tween(q, 0.4, { Transparency = 1 }) end end
		Debris:AddItem(m, 0.5)
	end
end
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local ok, err = pcall(stepBalls, dt)
	if not ok then warn("[CombatItemsClient] bowl: " .. tostring(err)) end
end)
-- ===================== r3: LASSO / WRECKING BALL =====================
FX.COL.Lasso = { main = C(200, 150, 90), hot = C(255, 240, 210), edge = C(140, 95, 50) }
FX.COL.WreckingBall = { main = C(60, 60, 70), hot = C(255, 230, 190), edge = C(255, 170, 60) }
CI.ropes, CI.wrecks = {}, {}
local function handPos(char)
	local t = api.toolOf(char)
	local h = t and handleOf(t)
	if h then return h.Position end
	local r = rootOf(char)
	return r and (r.Position + Vector3.new(0, 1, 0)) or nil
end
local function ropeBetween(rope, a, b)
	local d = (b - a).Magnitude
	rope.Size = Vector3.new(0.16, 0.16, math.max(0.1, d))
	rope.CFrame = CFrame.lookAt((a + b) / 2, b)
end
local function newRope()
	local col = COL.Lasso
	local rope = FX.part({ Size = Vector3.new(0.16, 0.16, 1), Color = col.main, Transparency = 0, Parent = folder() })
	rope.Material = Enum.Material.Fabric
	local loop = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 2.6, 2.6), Color = col.main, Transparency = 0.15, Parent = folder() })
	loop.Material = Enum.Material.Fabric
	return rope, loop
end
H.classo = function(id, char, target, dur)
	local old = CI.ropes[target]
	if old then old.rope:Destroy() old.loop:Destroy() end
	local rope, loop = newRope()
	local rec = { rope = rope, loop = loop, char = char, target = target, t1 = now() + (dur or 0) + 0.25 }
	CI.ropes[target] = rec
	Debris:AddItem(rope, (dur or 0) + 2) Debris:AddItem(loop, (dur or 0) + 2)
	local r = rootOf(target)
	if r then
		FX.sound("Pan", r, 0.5, 1.5)
		FX.word(r, "YOINK!", COL.Lasso.hot, false)
		FX.burst(r.Position, { color = COL.Lasso.hot, color2 = COL.Lasso.main, n = 8, speed = 12, life = 0.3, size = 0.5, tex = "star" })
	end
	if isMe(target) then FX.shake(1.2, 0.25) end
end
H.classoEnd = function(id, target)
	local rec = CI.ropes[target]
	if rec then rec.t1 = math.min(rec.t1, now() + 0.2) end
end
H.classoBlock = function(id, char, target, pos)
	FX.sound("Pan", pos, 0.6, 1.8)
	FX.burst(pos, { color = WHITE, n = 6, speed = 12, life = 0.3, size = 0.5, tex = "star" })
end
H.classoMiss = function(id, char, o, d, range)
	if typeof(o) ~= "Vector3" or typeof(d) ~= "Vector3" then return end
	local rope, loop = newRope()
	local t0 = now()
	local out, back = 0.22, 0.25
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		local hp = handPos(char) or o
		local k = t < out and t / out or math.max(0, 1 - (t - out) / back)
		local tip = o + d * (range * k)
		if not rope.Parent or t > out + back then
			conn:Disconnect()
			if rope.Parent then rope:Destroy() end
			if loop.Parent then loop:Destroy() end
			return
		end
		ropeBetween(rope, hp, tip)
		loop.CFrame = CFrame.lookAt(tip, tip + d) * CFrame.Angles(0, math.rad(90), 0)
	end)
end
local function stepRopes()
	local t = now()
	for target, rec in pairs(CI.ropes) do
		local r = rootOf(target)
		local hp = handPos(rec.char)
		if t > rec.t1 or not r or not hp or not rec.rope.Parent then
			CI.ropes[target] = nil
			if rec.rope.Parent then rec.rope:Destroy() end
			if rec.loop.Parent then rec.loop:Destroy() end
		else
			ropeBetween(rec.rope, hp, r.Position)
			rec.loop.CFrame = CFrame.new(r.Position - Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		end
	end
end

-- WRECKING BALL: shadow lane, then the ball swings in on its chain from high behind you and sweeps the lane
local function wreckModel(ballR)
	local col = COL.WreckingBall
	local m = Instance.new("Model")
	m.Name = "WreckingBall"
	local ball = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(ballR * 2, ballR * 2, ballR * 2), Color = col.main, Transparency = 0, Parent = m })
	ball.Name = "Ball"
	ball.Material = Enum.Material.Metal
	local cap = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 1.4, 1.4), Color = C(40, 40, 46), Transparency = 0, Parent = m })
	cap.Name = "Cap"
	cap.Material = Enum.Material.Metal
	local chain = FX.part({ Size = Vector3.new(0.35, 0.35, 1), Color = C(90, 92, 100), Transparency = 0, Parent = m })
	chain.Name = "Chain"
	chain.Material = Enum.Material.DiamondPlate
	m.Parent = folder()
	return m, ball, cap, chain
end
H.cwreck = function(id, char, start, dir, length, width, warn, sweep, ballR, token)
	if typeof(start) ~= "Vector3" or typeof(dir) ~= "Vector3" then return end
	local col = COL.WreckingBall
	local side = Vector3.new(-dir.Z, 0, dir.X)
	-- the shadow lane (dark, pulsing) on the floor
	-- Nov 2 day pass (owner: coloured previews become thin white): a faint shadow lane with thin white edges, no orange
	local lane = FX.part({ Size = Vector3.new(width * 2, 0.06, length + ballR), Color = C(20, 20, 26), Transparency = 0.85, Parent = folder() })
	lane.Material = Enum.Material.SmoothPlastic
	lane.CFrame = CFrame.lookAt(start + dir * (length / 2) + Vector3.new(0, 0.07, 0), start + dir * length + Vector3.new(0, 0.07, 0))
	Debris:AddItem(lane, warn + sweep + 0.5)
	local edges = {}
	for _, s in ipairs({ -1, 1 }) do
		local e = FX.part({ Size = Vector3.new(0.12, 0.08, length + ballR), Color = WHITE, Transparency = 0.35, Parent = folder() })
		e.CFrame = lane.CFrame + side * (width * s)
		table.insert(edges, e)
		Debris:AddItem(e, warn + sweep + 0.5)
	end
	-- the pendulum: pivot high above the lane's middle; the ball's lowest point = the lane, ball centre ballR up
	local R = 44
	local pivot = start + dir * (length / 2) + Vector3.new(0, ballR + R, 0)
	local th0 = math.asin(math.clamp((length / 2) / R, 0, 0.95))
	local thBack, thOut = math.rad(-80), math.rad(55)
	local m, ball, cap, chain = wreckModel(ballR)
	Debris:AddItem(m, warn + sweep + 1.6)
	local function place(th)
		local p = pivot + dir * (math.sin(th) * R) - Vector3.new(0, math.cos(th) * R, 0)
		local up = (pivot - p).Unit
		ball.CFrame = CFrame.new(p)
		cap.CFrame = CFrame.lookAt(p + up * (ballR + 0.2), p + up * 10) * CFrame.Angles(0, math.rad(90), 0)
		local top = pivot
		local bot = p + up * (ballR + 0.6)
		chain.Size = Vector3.new(0.35, 0.35, (top - bot).Magnitude)
		chain.CFrame = CFrame.lookAt((top + bot) / 2, top)
		return p
	end
	place(thBack)
	FX.sound("Wind", start, 1, 0.5, 2)
	local t0 = now()
	local rec = { m = m }
	CI.wrecks[token] = rec
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		if not m.Parent then conn:Disconnect() CI.wrecks[token] = nil return end
		lane.Transparency = 0.84 + 0.08 * math.sin(t * 18)
		if t < warn then -- falling in from high behind (ease in: gravity)
			local k = t / warn
			place(thBack + (-th0 - thBack) * k * k)
		elseif t < warn + sweep then -- the sweep the server checks: linear along the lane
			local k = (t - warn) / sweep
			local x = -length / 2 + length * k
			place(math.asin(math.clamp(x / R, -0.95, 0.95)))
		elseif t < warn + sweep + 0.9 then -- and on up the far side, slowing
			local k = (t - warn - sweep) / 0.9
			place(th0 + (thOut - th0) * (1 - (1 - k) * (1 - k)))
			if not rec.fading then
				rec.fading = true
				for _, q in ipairs({ ball, cap, chain }) do FX.tween(q, 0.9, { Transparency = 1 }) end
				lane.Transparency = 1
				for _, e in ipairs(edges) do e.Transparency = 1 end
			end
		else
			conn:Disconnect()
			CI.wrecks[token] = nil
			m:Destroy()
		end
	end)
	task.delay(warn, function()
		FX.sound("Boom", start + dir * (length / 2), 0.8, 0.7)
		shakeNear(start + dir * (length / 2), 2, 30)
	end)
end
H.cwreckHit = function(id, model, pos, dir)
	local col = COL.WreckingBall
	FX.sound("Boom", pos, 1.1, 0.9)
	FX.pop(pos, col.hot, 5, 0.15)
	FX.burst(pos, { color = col.hot, color2 = col.edge, n = 16, speed = 34, life = 0.45, size = 1, tex = "star" })
	FX.flash(model, WHITE, 0.15)
	shakeNear(pos, 2.5, 20)
end
H.cwreckEnd = function(id, token) end
RunService.Heartbeat:Connect(function()
	local ok, err = pcall(stepRopes)
	if not ok then warn("[CombatItemsClient] lasso: " .. tostring(err)) end
end)
-- GLUE BOTTLE: the bottle arcs to the spot, splats; a glossy yellow puddle with slow bubbles; STUCK! on whoever steps in
FX.COL.GlueBottle = { main = C(240, 220, 90), hot = C(255, 250, 210), edge = C(200, 170, 40) }
CI.puddles = {}
H.cglue = function(id, char, from, spot, flight, radius, life, solid, token)
	if typeof(from) ~= "Vector3" or typeof(spot) ~= "Vector3" then return end
	local col = COL.GlueBottle
	local bottle = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 0.55, 0.55), Color = col.main, Transparency = 0.1, Parent = folder() })
	bottle.Material = Enum.Material.Glass
	local t0 = now()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local k = (now() - t0) / math.max(0.05, flight)
		if k >= 1 or not bottle.Parent then
			conn:Disconnect()
			if bottle.Parent then bottle:Destroy() end
			return
		end
		local p = from:Lerp(spot, k) + Vector3.new(0, 6 * 4 * k * (1 - k), 0)
		bottle.CFrame = CFrame.new(p) * CFrame.Angles(k * 9, k * 4, 0)
	end)
	task.delay(flight, function()
		if not solid then -- into the gap: a little splash in the air, nothing stays
			FX.burst(spot, { color = col.main, n = 6, speed = 10, life = 0.4, size = 0.6, tex = "smoke" })
			return
		end
		FX.sound("Pan", spot, 0.7, 0.6)
		FX.burst(spot + Vector3.new(0, 0.5, 0), { color = col.main, color2 = col.hot, n = 14, speed = 18, life = 0.4, size = 0.8, tex = "smoke" })
		local pud = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 1, 1), Color = col.main, Transparency = 0.15, Parent = folder() })
		pud.Material = Enum.Material.Glass
		pud.Reflectance = 0.2
		pud.CFrame = CFrame.new(spot + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, 0, math.rad(90))
		FX.tween(pud, 0.18, { Size = Vector3.new(0.12, radius * 2, radius * 2) })
		local rec = { pud = pud, bubbles = {} }
		CI.puddles[token] = rec
		Debris:AddItem(pud, life + 1)
		if not lowFx() then
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				local b = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), Color = col.hot, Transparency = 0.35, Parent = folder() })
				b.Material = Enum.Material.Glass
				b.CFrame = CFrame.new(spot + Vector3.new(math.cos(a) * radius * 0.5, 0.15, math.sin(a) * radius * 0.5))
				table.insert(rec.bubbles, b)
				Debris:AddItem(b, life + 1)
			end
		end
	end)
end
H.cglueStuck = function(id, model, pos)
	local col = COL.GlueBottle
	local r = rootOf(model)
	if r then FX.word(r, "STUCK!", col.edge, false) end
	FX.flash(model, col.main, 0.3)
	FX.sound("Pan", pos, 0.4, 0.5)
	if isMe(model) then FX.tint(C(255, 250, 215), 0.35) end
end
H.cglueEnd = function(id, token)
	local rec = CI.puddles[token]
	CI.puddles[token] = nil
	if not rec then return end
	for _, q in ipairs({ rec.pud, table.unpack(rec.bubbles) }) do
		if q.Parent then FX.tween(q, 0.5, { Transparency = 1 }) Debris:AddItem(q, 0.6) end
	end
end
local bubbleT = 0
RunService.Heartbeat:Connect(function(dt)
	bubbleT += math.min(dt, 0.1)
	for _, rec in pairs(CI.puddles) do
		for i, b in ipairs(rec.bubbles) do
			if b.Parent then
				local s = 0.3 + 0.35 * (0.5 + 0.5 * math.sin(bubbleT * 2.2 + i * 1.7))
				b.Size = Vector3.new(s, s, s)
			end
		end
	end
end)

-- ===================== itemsC2 r1 effects =====================
-- STICKY BOMB: a red bomb lobbed in an arc; it clings to whoever it lands on (or the floor), its fuse blinks faster and
-- faster with beeps, then a big blast. On you: a red edge tint + "RUN!" so you know it's on your back.
FX.COL.StickyBomb = { main = C(255, 90, 60), hot = C(255, 236, 200), edge = C(255, 200, 60) }
CI.stickies = {}
local function bombModel()
	local col = COL.StickyBomb
	local m = Instance.new("Model")
	m.Name = "CombatSticky"
	local body = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), Color = C(40, 40, 48), Parent = m })
	body.Name = "Body"
	body.Material = Enum.Material.SmoothPlastic
	local goo = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.34, 1.46, 1.46), Color = C(120, 220, 90), Transparency = 0.15, Parent = m })
	goo.Name = "Goo"
	goo.Material = Enum.Material.Glass
	local lamp = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.42, 0.42, 0.42), Color = col.main, Parent = m })
	lamp.Name = "Lamp"
	lamp.Material = Enum.Material.Neon
	m.PrimaryPart = body
	m.Parent = folder()
	return m, body, goo, lamp
end
local function placeBomb(rec, at)
	rec.body.CFrame = CFrame.new(at)
	rec.goo.CFrame = CFrame.new(at - Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	rec.lamp.CFrame = CFrame.new(at + Vector3.new(0, 0.7, 0))
end
H.csticky = function(id, char, from, spot, flight, fuse, radius, solid, token)
	if typeof(from) ~= "Vector3" or typeof(spot) ~= "Vector3" then return end
	local m, body, goo, lamp = bombModel()
	local rec = { m = m, body = body, goo = goo, lamp = lamp, t0 = now(), flight = flight, fuse = fuse, from = from, spot = spot,
		boom = now() + flight + fuse, on = nil, beep = 0 }
	CI.stickies[token] = rec
	Debris:AddItem(m, flight + fuse + 2)
	placeBomb(rec, from)
	local tr = nil
	if V then local ok, t = pcall(V.trail, body, COL.StickyBomb.main, { width = 0.4, life = 0.2 }) if ok then tr = t end end
	task.delay(flight, function()
		if tr then pcall(function() tr:Destroy() end) end
		if not rec.on and solid then
			FX.sound("Pan", spot, 0.5, 1.6)
			FX.burst(spot + Vector3.new(0, 0.4, 0), { color = C(120, 220, 90), n = 8, speed = 10, life = 0.3, size = 0.5, tex = "smoke" })
		end
	end)
end
H.cstickyOn = function(id, token, model, pos)
	local rec = CI.stickies[token]
	local r = rootOf(model)
	if not rec or not r then return end
	rec.on = model
	rec.offset = Vector3.new(0, 0.6, 0.75) -- on their back
	FX.sound("Pan", pos, 0.7, 1.8)
	FX.burst(pos, { color = C(120, 220, 90), n = 10, speed = 12, life = 0.3, size = 0.6, tex = "smoke" })
	FX.word(r, "STUCK!", COL.StickyBomb.main, false)
	if isMe(model) then
		FX.tint(C(255, 120, 100), 0.4)
		FX.word(r, "RUN!", COL.StickyBomb.edge, true)
	end
end
H.cstickyEnd = function(id, token, pos, blew, radius)
	local rec = CI.stickies[token]
	CI.stickies[token] = nil
	if rec and rec.m and rec.m.Parent then rec.m:Destroy() end
	if typeof(pos) ~= "Vector3" then return end
	local col = COL.StickyBomb
	if not blew then -- sank into the water
		FX.burst(pos, { color = C(200, 230, 255), n = 8, speed = 12, life = 0.4, size = 0.7, tex = "smoke" })
		return
	end
	FX.sound("Boom", pos, 1.4, 1.0)
	if not vfx("explosion", pos, radius or 7, col.main, { smoke = C(90, 90, 90), shake = 1.2 }) then
		FX.pop(pos, col.hot, (radius or 7) * 1.2, 0.2)
		FX.ring(pos, col.edge, 1, (radius or 7) * 1.25, 0.35, nil, 0.5)
		FX.burst(pos, { color = col.hot, color2 = col.main, n = 22, speed = 44, life = 0.4, size = 0.9, tex = "star" })
		FX.burst(pos, { color = C(80, 80, 80), n = 14, speed = 18, life = 0.8, size = 2, tex = "smoke" })
		FX.light(pos, col.main, 9, (radius or 7) * 3, 0.3)
	end
	shakeNear(pos, 2, (radius or 7) * 4)
end
RunService.Heartbeat:Connect(function()
	local t = now()
	for tok, rec in pairs(CI.stickies) do
		if not rec.m.Parent then CI.stickies[tok] = nil
		else
			local at
			if rec.on then
				local r = rootOf(rec.on)
				if r then at = (r.CFrame * CFrame.new(rec.offset)).Position end
			end
			if not at then
				local k = math.clamp((t - rec.t0) / math.max(0.05, rec.flight), 0, 1)
				at = rec.from:Lerp(rec.spot, k) + Vector3.new(0, 7 * 4 * k * (1 - k) + 0.65 * k, 0)
			end
			placeBomb(rec, at)
			-- the fuse: blinks + beeps faster as the boom comes
			local left = rec.boom - t
			local period = math.clamp(left * 0.28, 0.07, 0.5)
			local on = (t % period) < period * 0.5
			rec.lamp.Color = on and COL.StickyBomb.main or C(90, 20, 20)
			rec.lamp.Size = on and Vector3.new(0.55, 0.55, 0.55) or Vector3.new(0.4, 0.4, 0.4)
			if left < rec.fuse and t >= rec.beep then
				rec.beep = t + period
				FX.sound("Pan", at, 0.25, 2.4)
			end
		end
	end
end)

-- BUMPER POST: a chunky pinball bumper (pink rim, white band, neon cap) pops up out of the ground; it pulses, and BOING!
FX.COL.BumperPost = { main = C(255, 70, 160), hot = C(255, 240, 250), edge = C(255, 210, 60) }
CI.bumpers = {}
H.cbumper = function(id, char, spot, rise, life, radius, token)
	if typeof(spot) ~= "Vector3" then return end
	local col = COL.BumperPost
	local m = Instance.new("Model")
	m.Name = "CombatBumper"
	local base = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 4.6, 4.6), Color = C(60, 60, 75), Parent = m })
	local body = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.6, 3.4, 3.4), Color = col.main, Parent = m })
	local band = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 3.6, 3.6), Color = WHITE, Parent = m })
	local cap = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 2.4, 2.4), Color = col.edge, Parent = m })
	cap.Material = Enum.Material.Neon
	band.Material = Enum.Material.Neon
	local parts = { { base, 0.3 }, { body, 1.9 }, { band, 2.1 }, { cap, 3.45 } }
	m.Parent = folder()
	local rec = { m = m, parts = parts, spot = spot, t0 = now(), rise = rise, life = life, pulse = 0, band = band, cap = cap }
	CI.bumpers[token] = rec
	Debris:AddItem(m, rise + life + 1.5)
	FX.sound("Boing", spot, 0.8, 0.8)
	FX.burst(spot + Vector3.new(0, 0.5, 0), { color = C(170, 150, 120), n = 10, speed = 14, life = 0.4, size = 1, tex = "smoke" })
	if not vfx("dust", spot, nil, 1) then FX.ring(spot, col.hot, 1, 4, 0.3, nil, 0.5) end
end
H.cbumperHit = function(id, token, model, spot, ok)
	local rec = CI.bumpers[token]
	local col = COL.BumperPost
	local r = rootOf(model)
	if rec then rec.pulse = now() + 0.25 end
	local at = r and r.Position or spot
	FX.sound("Boing", at, 1.2, 1.0 + math.random() * 0.2)
	if ok then
		if not vfx("impact", at, col.main, "medium", { dir = r and flat(r.Position - spot) or nil }) then
			FX.pop(at, col.hot, 3, 0.14)
			FX.burst(at, { color = col.edge, color2 = col.main, n = 12, speed = 26, life = 0.3, size = 0.6, tex = "star" })
		end
		if r then FX.word(r, "BOING!", col.main, false) end
	end
end
H.cbumperEnd = function(id, token)
	local rec = CI.bumpers[token]
	CI.bumpers[token] = nil
	if not rec or not rec.m.Parent then return end
	for _, pp in ipairs(rec.parts) do FX.tween(pp[1], 0.3, { Transparency = 1 }) end
	FX.burst(rec.spot + Vector3.new(0, 1.5, 0), { color = COL.BumperPost.main, n = 8, speed = 10, life = 0.3, size = 0.6, tex = "star" })
	Debris:AddItem(rec.m, 0.4)
end
H.cbumperNo = function(id, char, spot)
	if typeof(spot) == "Vector3" then FX.burst(spot, { color = GREY, n = 4, speed = 6, life = 0.3, size = 0.5, tex = "smoke" }) end
end


-- WHOOPEE CUSHION (day pass Nov 2): a flat pink cushion on the ground (low and easy to miss); PFFFT: it flattens, a green
-- puff and the launched fighter gets "PFFFT!"
FX.COL.WhoopeeCushion = { main = C(255, 95, 170), hot = C(255, 220, 240), edge = C(170, 225, 110) }
CI.cushions = {}
H.cwhoop = function(id, char, spot, arm, life, token)
	if typeof(spot) ~= "Vector3" then return end
	local col = COL.WhoopeeCushion
	local m = Instance.new("Model")
	m.Name = "CombatWhoopee"
	local body = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 2.4, 2.4), Color = col.main, Parent = m })
	body.Material = Enum.Material.Fabric
	body.CFrame = CFrame.new(spot + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local top = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 1.8, 1.8), Color = C(255, 150, 200), Parent = m })
	top.Material = Enum.Material.Fabric
	top.CFrame = CFrame.new(spot + Vector3.new(0, 0.52, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local neck = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 0.4, 0.4), Color = C(220, 60, 140), Parent = m })
	neck.Material = Enum.Material.Fabric
	neck.CFrame = CFrame.new(spot + Vector3.new(1.45, 0.2, 0))
	m.Parent = folder()
	CI.cushions[token] = { m = m, spot = spot, body = body, top = top }
	Debris:AddItem(m, arm + life + 2)
	FX.sound("Squeak", spot, 0.5, 0.7)
end
H.cwhoopPop = function(id, token, model, spot, ok)
	local rec = CI.cushions[token]
	CI.cushions[token] = nil
	local col = COL.WhoopeeCushion
	local at = typeof(spot) == "Vector3" and spot or nil
	local r = rootOf(model)
	if not at and r then at = r.Position end
	if not at then return end
	FX.sound("Squeak", at, 1.4, 0.45)
	FX.sound("Boing", at, 1.0, 0.7)
	FX.burst(at + Vector3.new(0, 0.6, 0), { color = col.edge, color2 = WHITE, n = 14, speed = 12, life = 0.6, size = 1.4, tex = "smoke" })
	if r and ok then FX.word(r, "PFFFT!", col.main, true) end
	if rec and rec.m.Parent then
		pcall(function()
			FX.tween(rec.body, 0.15, { Size = Vector3.new(0.12, 2.6, 2.6) })
			FX.tween(rec.top, 0.15, { Transparency = 1 })
		end)
		task.delay(0.6, function()
			if rec.m.Parent then
				for _, q in ipairs(rec.m:GetChildren()) do if q:IsA("BasePart") then FX.tween(q, 0.4, { Transparency = 1 }) end end
				Debris:AddItem(rec.m, 0.5)
			end
		end)
	end
end
H.cwhoopEnd = function(id, token)
	local rec = CI.cushions[token]
	CI.cushions[token] = nil
	if not rec or not rec.m.Parent then return end
	for _, q in ipairs(rec.m:GetChildren()) do if q:IsA("BasePart") then FX.tween(q, 0.4, { Transparency = 1 }) end end
	Debris:AddItem(rec.m, 0.5)
end
H.cwhoopNo = function(id, char, spot)
	if typeof(spot) == "Vector3" then FX.burst(spot, { color = GREY, n = 4, speed = 6, life = 0.3, size = 0.5, tex = "smoke" }) end
end

-- BEAR TRAP: grey steel jaws on the ground (a little red ring blinks once it is armed); SNAP: jaws shut, sparks, "SNAP!"
FX.COL.BearTrap = { main = C(170, 175, 185), hot = C(255, 250, 235), edge = C(230, 60, 50) }
CI.traps = {}
H.ctrap = function(id, char, spot, arm, life, token)
	if typeof(spot) ~= "Vector3" then return end
	local col = COL.BearTrap
	local m = Instance.new("Model")
	m.Name = "CombatTrap"
	local plate = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 1.6, 1.6), Color = C(90, 90, 98), Parent = m })
	plate.Material = Enum.Material.Metal
	plate.CFrame = CFrame.new(spot + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local jaws = {}
	for s = -1, 1, 2 do
		local hinge = CFrame.new(spot + Vector3.new(0, 0.15, 0))
		local j = FX.part({ Size = Vector3.new(3.2, 0.18, 1.5), Color = col.main, Parent = m })
		j.Material = Enum.Material.Metal
		local teeth = {}
		for i = -3, 3 do
			local tooth = FX.part({ Size = Vector3.new(0.18, 0.42, 0.18), Color = C(230, 232, 238), Parent = m })
			tooth.Material = Enum.Material.Metal
			table.insert(teeth, { p = tooth, x = i * 0.45 })
		end
		table.insert(jaws, { j = j, s = s, hinge = hinge, teeth = teeth })
	end
	local lamp = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.28, 0.28, 0.28), Color = C(80, 30, 30), Parent = m })
	lamp.Material = Enum.Material.Neon
	lamp.CFrame = CFrame.new(spot + Vector3.new(0, 0.3, 0))
	m.Parent = folder()
	local rec = { m = m, jaws = jaws, lamp = lamp, spot = spot, armAt = now() + arm, shut = false, closeK = 0 }
	CI.traps[token] = rec
	Debris:AddItem(m, arm + life + 2)
	FX.sound("Pan", spot, 0.5, 1.1)
	FX.burst(spot + Vector3.new(0, 0.3, 0), { color = C(170, 150, 120), n = 6, speed = 8, life = 0.3, size = 0.6, tex = "smoke" })
end
local function poseTrap(rec)
	local open = (1 - rec.closeK) * math.rad(88)
	for _, J in ipairs(rec.jaws) do
		-- each jaw lies flat away from the middle when open and stands up to meet the other when shut
		local cf = J.hinge * CFrame.Angles(J.s * (math.rad(90) - open) * -1, 0, 0) * CFrame.new(0, 0, J.s * 0.75)
		J.j.CFrame = cf
		for _, T in ipairs(J.teeth) do
			T.p.CFrame = cf * CFrame.new(T.x, 0.2, J.s * 0.7)
		end
	end
end
H.ctrapSnap = function(id, token, model, spot, hold)
	local rec = CI.traps[token]
	local col = COL.BearTrap
	if rec then rec.shut = true rec.shutAt = now() end
	local r = rootOf(model)
	local at = typeof(spot) == "Vector3" and spot or (r and r.Position)
	if not at then return end
	FX.sound("Pan", at, 1.4, 1.5)
	FX.sound("Punch", at, 0.8, 0.8)
	if not vfx("impact", at + Vector3.new(0, 0.6, 0), col.edge, "light", { debris = false }) then
		FX.burst(at + Vector3.new(0, 0.6, 0), { color = col.hot, color2 = C(255, 200, 80), n = 14, speed = 22, life = 0.25, size = 0.5, tex = "star" })
	end
	if r then
		FX.word(r, "SNAP!", col.edge, true)
		FX.flash(model, col.edge, 0.25)
	end
	if isMe(model) then
		FX.tint(C(255, 200, 190), 0.3)
		shakeNear(at, 1.4, 10)
	end
	if rec then
		task.delay((hold or 1.4) + 0.3, function()
			if rec.m.Parent then
				for _, q in ipairs(rec.m:GetChildren()) do if q:IsA("BasePart") then FX.tween(q, 0.4, { Transparency = 1 }) end end
				Debris:AddItem(rec.m, 0.5)
			end
			CI.traps[token] = nil
		end)
	end
end
-- v730 (design CSV BearTrap: "visible escape countdown"): a small billboard over the snapped fighter counts down the
-- root; it goes early when a knock breaks the snap (ctrapFree) or when the time runs out. Built-in BillboardGui only.
local trapCountdowns = {} -- [model] = BillboardGui
H.ctrapFree = function(id, model)
	local bb = model and trapCountdowns[model]
	if bb then trapCountdowns[model] = nil bb:Destroy() end
end
H.ctrapCount = function(id, model, hold)
	local r = rootOf(model)
	if not r then return end
	H.ctrapFree(id, model) -- one countdown per fighter
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPTrapCount"
	bb.Size = UDim2.fromOffset(56, 30)
	bb.StudsOffset = Vector3.new(0, 3.6, 0)
	bb.AlwaysOnTop = true
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Font = Enum.Font.FredokaOne
	tl.TextScaled = true
	tl.TextColor3 = Color3.fromRGB(255, 235, 150)
	tl.TextStrokeTransparency = 0.4
	tl.Text = tostring(hold or 1.4)
	tl.Parent = bb
	bb.Parent = r
	trapCountdowns[model] = bb
	local t0 = now()
	local dur = hold or 1.4
	task.spawn(function()
		while bb.Parent and now() - t0 < dur do
			tl.Text = string.format("%.1f", math.max(0, dur - (now() - t0)))
			task.wait(0.1)
		end
		if trapCountdowns[model] == bb then trapCountdowns[model] = nil end
		bb:Destroy()
	end)
end
H.ctrapEnd = function(id, token)
	local rec = CI.traps[token]
	CI.traps[token] = nil
	if not rec or not rec.m.Parent then return end
	for _, q in ipairs(rec.m:GetChildren()) do if q:IsA("BasePart") then FX.tween(q, 0.4, { Transparency = 1 }) end end
	Debris:AddItem(rec.m, 0.5)
end
H.ctrapNo = function(id, char, spot)
	if typeof(spot) == "Vector3" then FX.burst(spot, { color = GREY, n = 4, speed = 6, life = 0.3, size = 0.5, tex = "smoke" }) end
end
RunService.Heartbeat:Connect(function(dt)
	local t = now()
	for tok, rec in pairs(CI.bumpers) do
		if not rec.m.Parent then CI.bumpers[tok] = nil
		else
			local k = math.clamp((t - rec.t0) / math.max(0.05, rec.rise), 0, 1)
			local up = (1 - (1 - k) ^ 3)
			local squash = rec.pulse > t and (1 + 0.18 * math.sin((rec.pulse - t) / 0.25 * math.pi)) or 1
			for _, pp in ipairs(rec.parts) do
				local p, h = pp[1], pp[2]
				p.CFrame = CFrame.new(rec.spot + Vector3.new(0, (h - 3.6 * (1 - up)) * squash, 0)) * CFrame.Angles(0, 0, math.rad(90))
			end
			local glow = rec.pulse > t
			rec.band.Color = glow and COL.BumperPost.edge or WHITE
			rec.cap.Color = glow and WHITE or COL.BumperPost.edge
		end
	end
	for tok, rec in pairs(CI.traps) do
		if not rec.m.Parent then CI.traps[tok] = nil
		else
			if rec.shut then rec.closeK = math.min(1, rec.closeK + math.min(dt, 0.1) / 0.06) end
			poseTrap(rec)
			if not rec.shut then
				local armed = t >= rec.armAt
				rec.lamp.Color = (armed and (t % 1.2) < 0.25) and COL.BearTrap.edge or C(80, 30, 30)
			end
		end
	end
end)

-- ===================== itemsC2 r2 effects =====================
-- THUNDER CLOUD: a dark puffy cloud (balls) with a blinking blue core and a dark shadow ring on the ground under it; it glides
-- between the server's 5 Hz position updates, flickers faster before the strike, then a jagged neon bolt + blast.
FX.COL.ThunderCloud = { main = C(120, 150, 255), hot = C(235, 245, 255), edge = C(255, 240, 120) }
CI.clouds = {}
H.ccloud = function(id, char, spot, height, form, hunt, radius, token)
	if typeof(spot) ~= "Vector3" then return end
	local col = COL.ThunderCloud
	local m = Instance.new("Model")
	m.Name = "CombatCloud"
	local puffs = {}
	local layout = { { 0, 0, 0, 4.2 }, { 2.6, -0.3, 0.8, 3.2 }, { -2.6, -0.2, -0.6, 3.4 }, { 0.8, 0.9, -2.0, 3.0 }, { -1.0, 0.6, 2.2, 3.0 }, { 0, 1.4, 0, 2.8 } }
	if lowFx() then layout = { layout[1], layout[2], layout[3], layout[4] } end
	for i, L5 in ipairs(layout) do
		local p = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(L5[4], L5[4], L5[4]), Color = i == 1 and C(70, 72, 92) or C(95, 98, 120), Transparency = 1, Parent = m })
		table.insert(puffs, { p = p, off = Vector3.new(L5[1], L5[2], L5[3]) })
	end
	local core = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Color = col.main, Transparency = 1, Parent = m })
	core.Material = Enum.Material.Neon
	local shadow = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, radius * 2, radius * 2), Color = C(30, 30, 45), Transparency = 1, Parent = m })
	m.Parent = folder()
	local rec = { m = m, puffs = puffs, core = core, shadow = shadow, pos = spot, target = spot, height = height or 11, t0 = now(),
		form = form, strikeAt = now() + form + hunt, radius = radius }
	CI.clouds[token] = rec
	Debris:AddItem(m, form + hunt + 2)
	FX.sound("Wind", spot + Vector3.new(0, height or 11, 0), 0.7, 0.6)
end
H.ccloudPos = function(id, token, pos)
	local rec = CI.clouds[token]
	if rec and typeof(pos) == "Vector3" then rec.target = pos end
end
H.ccloudStrike = function(id, token, pos, radius, height)
	local rec = CI.clouds[token]
	CI.clouds[token] = nil
	if typeof(pos) ~= "Vector3" then return end
	local col = COL.ThunderCloud
	local top = pos + Vector3.new(0, height or 11, 0)
	-- a jagged bolt: 5 neon segments from the cloud to the ground
	local pts = { top }
	for i = 1, 4 do
		local k = i / 5
		table.insert(pts, top:Lerp(pos, k) + Vector3.new((math.random() - 0.5) * 2.2, 0, (math.random() - 0.5) * 2.2))
	end
	table.insert(pts, pos)
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local seg = FX.part({ Size = Vector3.new(0.45, 0.45, (b - a).Magnitude), Color = col.hot, Parent = folder() })
		seg.Material = Enum.Material.Neon
		seg.CFrame = CFrame.lookAt((a + b) / 2, b)
		FX.tween(seg, 0.3, { Transparency = 1, Size = Vector3.new(0.1, 0.1, (b - a).Magnitude) })
		Debris:AddItem(seg, 0.35)
	end
	FX.sound("Boom", pos, 1.3, 1.3)
	FX.sound("Pan", pos, 0.6, 2.2)
	if not vfx("explosion", pos, radius or 5.5, col.main, { fire = false, smoke = C(150, 160, 190), shake = 1.2 }) then
		FX.pop(pos, col.hot, (radius or 5.5) * 1.3, 0.16)
		FX.ring(pos, col.main, 1, (radius or 5.5) * 1.3, 0.3, nil, 0.5)
		FX.burst(pos, { color = col.hot, color2 = col.main, n = 20, speed = 38, life = 0.35, size = 0.7, tex = "star" })
		FX.light(pos, col.main, 10, (radius or 5.5) * 3, 0.25)
	end
	shakeNear(pos, 2, (radius or 5.5) * 4)
	if rec and rec.m.Parent then
		for _, pf in ipairs(rec.puffs) do FX.tween(pf.p, 0.6, { Transparency = 1 }) end
		FX.tween(rec.core, 0.2, { Transparency = 1 })
		rec.shadow.Transparency = 1
		Debris:AddItem(rec.m, 0.7)
	end
end
-- SMOKE BOMB: a thick grey cloud of overlapping smoke balls (single-sided parts: from outside you can't see in, from inside you
-- can see out) + billowing smoke particles; the thrower gets a short speed trail.
FX.COL.SmokeBomb = { main = C(150, 150, 165), hot = C(235, 235, 240), edge = C(90, 90, 105) }
CI.smokeClouds = {}
local SMOKE_HAZE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.25, 0.55), NumberSequenceKeypoint.new(0.75, 0.62), NumberSequenceKeypoint.new(1, 1) })
H.csmoke = function(id, char, spot, radius, life, speedTime, token)
	if typeof(spot) ~= "Vector3" then return end
	local col = COL.SmokeBomb
	local m = Instance.new("Model")
	m.Name = "CombatSmoke"
	local balls = {}
	local n = lowFx() and 7 or 11
	for i = 1, n do
		local a = i / n * math.pi * 2
		local rr = (i % 3 == 0) and 0 or radius * 0.45
		local sz = radius * ((i % 3 == 0) and 1.25 or 0.95)
		local p = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Color = (i % 2 == 0) and col.main or C(175, 175, 188), Transparency = 1, Parent = m })
		p.CastShadow = false
		local at = spot + Vector3.new(math.cos(a) * rr, radius * 0.35 + (i % 2) * 1.6, math.sin(a) * rr)
		p.CFrame = CFrame.new(at)
		table.insert(balls, { p = p, size = sz, at = at, ph = math.random() * 6.28 })
	end
	local emitPart = FX.part({ Size = Vector3.new(radius * 1.6, 1, radius * 1.6), Transparency = 1, Parent = m })
	emitPart.CFrame = CFrame.new(spot + Vector3.new(0, 1, 0))
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(C(170, 170, 182), C(120, 120, 135))
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 9) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(2, 3)
	pe.Speed = NumberRange.new(1, 3)
	pe.Rate = lowFx() and 7 or 14
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.RotSpeed = NumberRange.new(-30, 30)
	pe.Parent = emitPart
	m.Parent = folder()
	local rec = { m = m, balls = balls, pe = pe, t0 = now(), t1 = now() + life, center = spot + Vector3.new(0, radius * 0.35, 0), radius = radius,
		peT = pe.Transparency, near = nil }
	CI.smokeClouds[token] = rec
	Debris:AddItem(m, life + 2)
	FX.sound("Boom", spot, 0.6, 0.6)
	FX.sound("Wind", spot, 0.8, 0.8)
	if not vfx("smoke", spot + Vector3.new(0, 1, 0), col.main, 2) then
		FX.burst(spot + Vector3.new(0, 1, 0), { color = col.main, n = 16, speed = 20, life = 0.6, size = 2.4, tex = "smoke" })
	end
	FX.ring(spot, col.hot, 1, radius * 1.2, 0.3, nil, 0.5)
	local r = rootOf(char)
	if r and V then
		local ok, tr = pcall(V.trail, r, col.hot, { width = 1.0, life = 0.3 })
		if ok and tr then task.delay(speedTime or 2.5, function() pcall(function() tr:Destroy() end) end) end
	end
	task.delay(math.max(0, life - 1), function() if pe.Parent then pe.Enabled = false end end)
	task.delay(life + 1.2, function()
		CI.smokeClouds[token] = nil
		if m.Parent then m:Destroy() end
	end)
end
-- BOLA: three weighted balls on cords spin out to the target; on a catch the cords wrap round their legs ("TANGLED!")
FX.COL.Bola = { main = C(210, 160, 90), hot = C(255, 240, 210), edge = C(120, 80, 40) }
CI.bolas = {}
local function bolaModel()
	local col = COL.Bola
	local m = Instance.new("Model")
	m.Name = "CombatBola"
	local balls, cords = {}, {}
	for i = 1, 3 do
		local b = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.55, 0.55, 0.55), Color = C(90, 92, 105), Parent = m })
		b.Material = Enum.Material.Metal
		table.insert(balls, b)
		local cd = FX.part({ Size = Vector3.new(0.1, 0.1, 1), Color = col.main, Parent = m })
		table.insert(cords, cd)
	end
	m.Parent = folder()
	return m, balls, cords
end
local function poseBola(balls, cords, at, spin, r)
	for i = 1, 3 do
		local a = spin + i / 3 * math.pi * 2
		local p = at + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		balls[i].CFrame = CFrame.new(p)
		local d = (p - at).Magnitude
		cords[i].Size = Vector3.new(0.1, 0.1, math.max(0.1, d))
		cords[i].CFrame = CFrame.lookAt((p + at) / 2, p)
	end
end
H.cbola = function(id, char, model, fly, hold)
	local r = rootOf(model)
	local from = handPos(char)
	if not r or not from then return end
	local col = COL.Bola
	local m, balls, cords = bolaModel()
	local rec = { m = m, balls = balls, cords = cords, from = from, target = model, t0 = now(), fly = math.max(0.05, fly or 0.2),
		t1 = now() + (fly or 0.2) + (hold or 2.5), wrapped = false }
	table.insert(CI.bolas, rec)
	Debris:AddItem(m, (fly or 0.2) + (hold or 2.5) + 1)
	task.delay(rec.fly, function()
		local rr = rootOf(model)
		if not rr then return end
		FX.sound("Pan", rr.Position, 0.5, 1.4)
		FX.word(rr, "TANGLED!", col.main, false)
		if not vfx("impact", rr.Position - Vector3.new(0, 1.5, 0), col.main, "light", { debris = false, shake = false }) then
			FX.burst(rr.Position - Vector3.new(0, 1.5, 0), { color = col.hot, color2 = col.main, n = 10, speed = 14, life = 0.3, size = 0.5, tex = "star" })
		end
		if isMe(model) then FX.tint(C(255, 235, 200), 0.3) end
	end)
end
H.cbolaMiss = function(id, char, o, d, range)
	if typeof(o) ~= "Vector3" or typeof(d) ~= "Vector3" then return end
	local m, balls, cords = bolaModel()
	table.insert(CI.bolas, { m = m, balls = balls, cords = cords, from = o, dir = d, range = range or 30, t0 = now(), fly = 0.45, t1 = now() + 0.45 })
	Debris:AddItem(m, 1)
end
H.cbolaBlock = function(id, char, model, pos, fly)
	local r = rootOf(model)
	if r then
		task.delay(fly or 0.2, function()
			FX.sound("ShieldBlock", r.Position, 0.6, 1.2)
			FX.burst(r.Position, { color = WHITE, n = 8, speed = 12, life = 0.25, size = 0.5, tex = "star" })
		end)
	end
	H.cbolaMiss(id, char, handPos(char) or pos, r and (r.Position - (handPos(char) or pos)).Unit or Vector3.new(0, 0, -1), r and (r.Position - (handPos(char) or pos)).Magnitude or 10)
end
H.cbolaFree = function(id, char, model)
	for _, rec in ipairs(CI.bolas) do
		if rec.target == model then rec.t1 = math.min(rec.t1, now() + 0.2) end
	end
	local r = rootOf(model)
	if r then
		FX.sound("Pan", r.Position, 0.5, 2.0)
		FX.word(r, "BROKE FREE!", COL.Bola.hot, false)
		FX.burst(r.Position, { color = COL.Bola.hot, color2 = COL.Bola.main, n = 10, speed = 14, life = 0.3, size = 0.6, tex = "star" })
	end
end
RunService.Heartbeat:Connect(function(dt)
	local t = now()
	dt = math.min(dt, 0.1)
	for tok, rec in pairs(CI.clouds) do
		if not rec.m.Parent then CI.clouds[tok] = nil
		else
			rec.pos = rec.pos:Lerp(rec.target, math.clamp(dt * 6, 0, 1))
			local k = math.clamp((t - rec.t0) / math.max(0.05, rec.form), 0, 1)
			local top = rec.pos + Vector3.new(0, rec.height, 0)
			for i, pf in ipairs(rec.puffs) do
				local bob = Vector3.new(0, math.sin(t * 2 + i) * 0.25, 0)
				pf.p.CFrame = CFrame.new(top + pf.off * (0.5 + 0.5 * k) + bob)
				pf.p.Transparency = 1 - 0.95 * k
			end
			local left = rec.strikeAt - t
			local period = math.clamp(left * 0.3, 0.08, 0.6)
			local flick = (t % period) < period * 0.4
			rec.core.CFrame = CFrame.new(top - Vector3.new(0, 0.6, 0))
			rec.core.Transparency = flick and 0.1 or 0.7
			rec.shadow.CFrame = CFrame.new(rec.pos + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, 0, math.rad(90))
			rec.shadow.Transparency = 0.45 + (flick and 0 or 0.15)
		end
	end
	for tok, rec in pairs(CI.smokeClouds) do
		if not rec.m.Parent then
			CI.smokeClouds[tok] = nil
			if rec.edge then pcall(function() rec.edge:Destroy() end) rec.edge = nil end
		else
			local grow = math.clamp((t - rec.t0) / 0.35, 0, 1)
			local fade = math.clamp((rec.t1 - t) / 1.0, 0, 1)
			-- (from the integrator's real-client fix, v604 OvnSmokeSeeThrough) a camera inside or near the cloud - the thrower's
			-- third-person camera above all - saw a white wall: within cloud size + 14 studs the balls are hidden locally and the
			-- smoke particles thin out; everyone farther away still sees the dense cloud that hides the people inside
			local cam = Workspace.CurrentCamera
			local near = false
			if cam and rec.center then near = (rec.center - cam.CFrame.Position).Magnitude <= (rec.radius or 9) + 14 end
			for _, b in ipairs(rec.balls) do
				local s = b.size * (0.3 + 0.7 * grow) * (1 + 0.04 * math.sin(t * 1.5 + b.ph))
				b.p.Size = Vector3.new(s, s, s)
				b.p.Transparency = 1 - (0.92 * grow * fade)
				if near ~= rec.near then b.p.LocalTransparencyModifier = near and 1 or 0 end
			end
			if near ~= rec.near then
				rec.near = near
				-- Nov 2 day pass (real client v611: the thrower saw NO smoke at all): a light haze stays visible up close
				if rec.pe and rec.pe.Parent then rec.pe.Transparency = near and SMOKE_HAZE or rec.peT end -- day 2: a bit more visible (0.8 was very faint live), same as OvnSmokeSeeThrough
				-- and a thin white ring on the ground marks the cloud's edge, so you can see where your cover ends
				if near and not rec.edge and rec.center then
					local okE, e = pcall(function()
						local r = rec.radius or 9
						local m, isMesh = ringPart(r, Color3.new(1, 1, 1), 0.55, 0.25)
						placeRing(m, isMesh, rec.center - Vector3.new(0, r * 0.35 - 0.12, 0), r, 0.25)
						m.Name = "SmokeEdge"
						return m
					end)
					if okE then rec.edge = e end
				end
			end
			if rec.edge then
				if not rec.edge.Parent then rec.edge = nil
				else rec.edge.Transparency = near and (1 - 0.45 * grow * fade) or 1 end
			end
		end
	end
	for i = #CI.bolas, 1, -1 do
		local rec = CI.bolas[i]
		if t > rec.t1 or not rec.m.Parent then
			if rec.m.Parent then rec.m:Destroy() end
			table.remove(CI.bolas, i)
		else
			local k = math.clamp((t - rec.t0) / rec.fly, 0, 1)
			local at, rad
			if rec.target then
				local r = rootOf(rec.target)
				if not r then rec.t1 = 0 continue end
				local legs = r.Position - Vector3.new(0, 2, 0)
				if k < 1 then at, rad = rec.from:Lerp(legs, k), 1.1 else at, rad = legs, 0.75 end
			else
				at, rad = rec.from + rec.dir * (rec.range * k), 1.1
			end
			poseBola(rec.balls, rec.cords, at, t * 22, rad)
		end
	end
end)

-- ===================== itemsC2 r3 effects =====================
-- FRYING PAN: the pan swings up with a white glint ring around you for the window (the PARRY! itself is LabItemsClient's
-- shared parry effect, fired by the server when a hit is cancelled)
FX.COL.FryingPan = { main = C(200, 205, 215), hot = WHITE, edge = C(255, 210, 90) }
H.cpan = function(id, char, window)
	local r = rootOf(char)
	if not r then return end
	local col = COL.FryingPan
	local w = tonumber(window) or 0.6
	FX.ring(r.Position, col.hot, 2.4, 4.2, w, CFrame.new(r.Position) * CFrame.Angles(math.rad(90), 0, 0), 0.3)
	local tool = api.toolOf(char)
	local hp = handleOf(tool)
	if hp then FX.pop(hp.Position + Vector3.new(0, 0.8, 0), col.hot, 1.6, 0.12) end
	FX.sound("Pan", r.Position, 0.35, 1.5)
end
-- FLASH BOMB: a glowing white canister arcs to the spot, then a huge white flash + ring; victims' screens go white and fade
FX.COL.FlashBomb = { main = C(255, 245, 170), hot = WHITE, edge = C(255, 220, 90) }
CI.flashes = {}
local function whiteout(dur)
	local ok = pcall(function()
		local pg = player:FindFirstChildOfClass("PlayerGui")
		if not pg then error("no PlayerGui") end
		local sg = Instance.new("ScreenGui")
		sg.Name = "CombatFlashOut"
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 50
		sg.ResetOnSpawn = true
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundColor3 = WHITE
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 0
		f.Parent = sg
		sg.Parent = pg
		-- solid for most of it, then a quick fade so you can see again exactly when it ends
		task.delay(math.max(0.1, dur - 0.45), function()
			if f.Parent then FX.tween(f, 0.45, { BackgroundTransparency = 1 }) end
		end)
		Debris:AddItem(sg, dur + 0.2)
		task.delay(dur + 0.2, function() if sg.Parent then sg:Destroy() end end)
	end)
	if not ok then FX.tint(WHITE, dur) end
end
CI.whiteout = whiteout
H.cflash = function(id, char, from, spot, flight, token)
	if typeof(from) ~= "Vector3" or typeof(spot) ~= "Vector3" then return end
	local col = COL.FlashBomb
	local can = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 0.5, 0.5), Color = col.main, Parent = folder() })
	can.Material = Enum.Material.Neon
	local t0 = now()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local k = (now() - t0) / math.max(0.05, flight)
		if k >= 1 or not can.Parent then
			conn:Disconnect()
			if can.Parent then can:Destroy() end
			return
		end
		local p = from:Lerp(spot + Vector3.new(0, 1, 0), k) + Vector3.new(0, 5 * 4 * k * (1 - k), 0)
		can.CFrame = CFrame.new(p) * CFrame.Angles(k * 10, k * 5, 0)
		can.Transparency = ((now() * 12) % 1 < 0.5) and 0 or 0.4
	end)
	Debris:AddItem(can, flight + 0.5)
end
H.cflashPop = function(id, token, pos, radius, blind)
	if typeof(pos) ~= "Vector3" then return end
	local col = COL.FlashBomb
	FX.sound("Boom", pos, 0.9, 1.8)
	FX.sound("Pan", pos, 0.6, 2.6)
	FX.pop(pos, col.hot, 10, 0.25)
	FX.light(pos, col.hot, 14, (radius or 16) * 2, 0.35)
	if not vfx("flash", pos, col.hot, 3) then FX.burst(pos, { color = col.hot, color2 = col.main, n = 18, speed = 30, life = 0.3, size = 1, tex = "star" }) end
	FX.ring(pos, col.hot, 1, (radius or 16) * 0.8, 0.35, nil, 0.5)
	if type(blind) == "table" then
		for _, b in ipairs(blind) do
			local m, dur = b[1], b[2]
			if typeof(m) == "Instance" then
				local r = rootOf(m)
				if r then FX.word(r, "BLINDED!", col.edge, false) end
				if isMe(m) then whiteout(tonumber(dur) or 1) end
			end
		end
	end
end
-- GRABBY HAND: a giant yellow foam hand (palm + fingers) appears over your head holding the victim, then flings them
FX.COL.GrabbyHand = { main = C(255, 200, 40), hot = C(255, 245, 200), edge = C(255, 120, 40) }
CI.grabs = {}
local function handModel()
	local col = COL.GrabbyHand
	local m = Instance.new("Model")
	m.Name = "CombatGrabHand"
	local palm = FX.part({ Size = Vector3.new(2.2, 0.7, 2.2), Color = col.main, Parent = m })
	local fingers = {}
	for i = 1, 4 do
		local f = FX.part({ Size = Vector3.new(0.45, 0.45, 1.5), Color = col.main, Parent = m })
		table.insert(fingers, f)
	end
	local thumb = FX.part({ Size = Vector3.new(0.5, 0.5, 1.2), Color = col.main, Parent = m })
	local cuff = FX.part({ Size = Vector3.new(2.4, 0.9, 0.6), Color = col.edge, Parent = m })
	local arm = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 0.7, 0.7), Color = col.edge, Parent = m })
	arm.Transparency = 1
	m.Parent = folder()
	return m, palm, fingers, thumb, cuff, arm
end
local function poseHand(rec, cf, curl)
	rec.palm.CFrame = cf
	for i, f in ipairs(rec.fingers) do
		local x = -0.8 + (i - 1) * 0.53
		f.CFrame = cf * CFrame.new(x, -0.1, -1.4) * CFrame.Angles(math.rad(-curl), 0, 0) * CFrame.new(0, 0, -0.5)
	end
	rec.thumb.CFrame = cf * CFrame.new(1.3, -0.1, -0.3) * CFrame.Angles(0, math.rad(-35), 0) * CFrame.Angles(math.rad(-curl * 0.6), 0, 0)
	rec.cuff.CFrame = cf * CFrame.new(0, 0, 1.3)
	-- the stretchy foam arm back to the hand that holds the tool
	if rec.arm then
		local from = rec.char and handPos(rec.char)
		local to = rec.cuff.CFrame.Position
		if from and (to - from).Magnitude > 0.5 then
			local len = (to - from).Magnitude
			rec.arm.Size = Vector3.new(len, 0.7, 0.7)
			rec.arm.CFrame = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0)
			rec.arm.Transparency = 0
		else
			rec.arm.Transparency = 1
		end
	end
end
H.cgrab = function(id, char, model, hold)
	local r = rootOf(model)
	if not r then return end
	local m, palm, fingers, thumb, cuff, arm = handModel()
	local rec = { m = m, palm = palm, fingers = fingers, thumb = thumb, cuff = cuff, arm = arm, char = char, target = model, t0 = now(), t1 = now() + (hold or 0.6) + 0.5 }
	CI.grabs[model] = rec
	Debris:AddItem(m, (hold or 0.6) + 1.5)
	FX.sound("Punch", r.Position, 0.9, 0.7)
	FX.word(r, "GRABBED!", COL.GrabbyHand.edge, true)
	if isMe(model) then FX.tint(C(255, 240, 200), 0.3) end
end
H.cgrabMiss = function(id, char, look, reach)
	local r = rootOf(char)
	if not r or typeof(look) ~= "Vector3" then return end
	local m, palm, fingers, thumb, cuff, arm = handModel()
	local rec = { m = m, palm = palm, fingers = fingers, thumb = thumb, cuff = cuff, arm = arm, char = char }
	local t0 = now()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		if t > 0.4 or not m.Parent then
			conn:Disconnect()
			if m.Parent then m:Destroy() end
			return
		end
		local k = t < 0.18 and t / 0.18 or math.max(0, 1 - (t - 0.18) / 0.22)
		local rr = rootOf(char)
		local at = (rr and rr.Position or r.Position) + Vector3.new(0, 0.5, 0) + look * (2 + (reach or 9) * k)
		poseHand(rec, CFrame.lookAt(at, at + look), 70 * (t > 0.18 and 1 or 0))
	end)
end
H.cgrabBlock = function(id, char, model, pos)
	H.cgrabMiss(id, char, (rootOf(model) and rootOf(char)) and flat(rootOf(model).Position - rootOf(char).Position).Unit or Vector3.new(0, 0, -1), 6)
	if typeof(pos) == "Vector3" then
		FX.sound("ShieldBlock", pos, 0.6, 1.1)
		FX.burst(pos, { color = WHITE, n = 8, speed = 12, life = 0.25, size = 0.5, tex = "star" })
	end
end
H.cgrabEnd = function(id, model, thrown, dir)
	local rec = CI.grabs[model]
	CI.grabs[model] = nil
	if rec and rec.m.Parent then
		for _, q in ipairs(rec.m:GetChildren()) do if q:IsA("BasePart") then FX.tween(q, 0.25, { Transparency = 1 }) end end
		Debris:AddItem(rec.m, 0.3)
		task.delay(0.3, function() if rec.m.Parent then rec.m:Destroy() end end)
	end
	local r = rootOf(model)
	if thrown and r then
		FX.sound("Whoosh", r.Position, 1.2, 0.7)
		if not vfx("impact", r.Position, COL.GrabbyHand.main, "medium", { dir = typeof(dir) == "Vector3" and dir or nil }) then
			FX.burst(r.Position, { color = COL.GrabbyHand.hot, color2 = COL.GrabbyHand.main, n = 14, speed = 30, life = 0.3, size = 0.7, tex = "star" })
		end
		if V then
			local ok, tr = pcall(V.trail, r, COL.GrabbyHand.main, { width = 1.0, life = 0.3 })
			if ok and tr then task.delay(0.9, function() pcall(function() tr:Destroy() end) end) end
		end
		shakeNear(r.Position, 1.2, 14)
	end
end
RunService.Heartbeat:Connect(function()
	local t = now()
	for model, rec in pairs(CI.grabs) do
		local r = rootOf(model)
		local oc = rootOf(rec.char)
		if t > rec.t1 or not r or not oc or not rec.m.Parent then
			CI.grabs[model] = nil
			if rec.m.Parent then rec.m:Destroy() end
		else
			local look = flat(oc.CFrame.LookVector)
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			-- the hand sits on top of the victim, fingers curled round them
			local at = r.Position + Vector3.new(0, 3.0, 0)
			poseHand(rec, CFrame.lookAt(at, at + look), 80)
		end
	end
end)

-- ===================== itemsC2 r4 effects =====================
-- SPUD BOMB (was Hot Potato): a brown potato with a fizzing fuse rides above the holder's head, glowing redder and beeping faster as it runs out
FX.COL.SpudBomb = { main = C(190, 130, 65), hot = C(255, 80, 40), edge = C(255, 200, 60) }
CI.potatoes = {}
local function potatoModel()
	local col = COL.SpudBomb
	local m = Instance.new("Model")
	m.Name = "CombatPotato"
	local body = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), Color = col.main, Parent = m })
	local lump = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Color = col.main, Parent = m })
	local fuse = FX.part({ Size = Vector3.new(0.12, 0.45, 0.12), Color = C(60, 50, 40), Parent = m })
	local spark = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), Color = col.edge, Parent = m })
	spark.Material = Enum.Material.Neon
	m.Parent = folder()
	return m, body, lump, fuse, spark
end
local function posePotato(rec, p, heat)
	local wob = math.sin(now() * (8 + heat * 20)) * 0.15 * (0.4 + heat)
	rec.body.CFrame = CFrame.new(p) * CFrame.Angles(wob, now() * 2, -wob)
	rec.lump.CFrame = rec.body.CFrame * CFrame.new(0.45, 0.1, 0.1)
	rec.fuse.CFrame = rec.body.CFrame * CFrame.new(0, 0.75, 0)
	rec.spark.CFrame = rec.body.CFrame * CFrame.new(0, 1.0, 0)
	local col = COL.SpudBomb
	local c3 = col.main:Lerp(col.hot, math.clamp(heat, 0, 1))
	rec.body.Color = c3
	rec.lump.Color = c3
	rec.spark.Transparency = ((now() * (6 + heat * 18)) % 1 < 0.5) and 0 or 0.7
end
H.cpotato = function(id, char, model, fly, fuse, token)
	local r = rootOf(model)
	if not r then return end
	local m, body, lump, fuse_, spark = potatoModel()
	local rec = { m = m, body = body, lump = lump, fuse = fuse_, spark = spark, holder = model, from = handPos(char) or r.Position,
		t0 = now(), fly = math.max(0.05, fly or 0.2), boom = now() + (fly or 0.2) + (fuse or 4), nextBeep = now() + (fly or 0.2) }
	CI.potatoes[token] = rec
	Debris:AddItem(m, (fly or 0.2) + (fuse or 4) + 2)
	task.delay(rec.fly, function()
		local rr = rootOf(model)
		if rr then
			FX.word(rr, "SPUD BOMB!", COL.SpudBomb.hot, true)
			if isMe(model) then FX.word(rr, "TOUCH SOMEONE TO PASS IT!", COL.SpudBomb.edge, false) end
		end
	end)
end
H.cpotatoPass = function(id, token, from, to, left)
	local rec = CI.potatoes[token]
	local fr, tr = rootOf(from), rootOf(to)
	if not rec or not tr then return end
	rec.passFrom = fr and fr.Position + Vector3.new(0, 3.4, 0) or nil
	rec.passT0 = now()
	rec.holder = to
	FX.sound("Boing", tr.Position, 0.6, 1.4)
	FX.word(tr, "PASSED!", COL.SpudBomb.edge, false)
	if isMe(to) then FX.word(tr, "PASS IT ON!", COL.SpudBomb.hot, true) end
end
H.cpotatoEnd = function(id, token, why, model, pos)
	local rec = CI.potatoes[token]
	CI.potatoes[token] = nil
	if rec and rec.m.Parent then rec.m:Destroy() end
	if why == "boom" and typeof(pos) == "Vector3" then
		local col = COL.SpudBomb
		FX.sound("Boom", pos, 1, 1.1)
		if not vfx("impact", pos, col.hot, "heavy") then
			FX.burst(pos, { color = col.edge, color2 = col.hot, n = 26, speed = 40, life = 0.4, size = 1, tex = "star" })
		end
		FX.pop(pos, col.edge, 8, 0.2)
		FX.light(pos, col.hot, 10, 18, 0.3)
		local r = rootOf(model)
		if r then FX.word(r, "BAKED!", col.hot, true) end
		shakeNear(pos, 1.6, 20)
	end
end
H.cpotatoMiss = function(id, char, o, d, range)
	if typeof(o) ~= "Vector3" or typeof(d) ~= "Vector3" then return end
	local m, body, lump, fuse, spark = potatoModel()
	local rec = { m = m, body = body, lump = lump, fuse = fuse, spark = spark }
	local t0 = now()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local k = (now() - t0) / 0.5
		if k >= 1 or not m.Parent then
			conn:Disconnect()
			if m.Parent then m:Destroy() end
			return
		end
		posePotato(rec, o + d * ((range or 30) * k) + Vector3.new(0, 2 * 4 * k * (1 - k), 0), 0)
	end)
	Debris:AddItem(m, 1)
end
H.cpotatoBlock = function(id, char, model, pos, fly)
	local r = rootOf(model)
	local o = handPos(char) or pos
	if typeof(o) ~= "Vector3" then return end
	local tgt = r and r.Position or pos
	H.cpotatoMiss(id, char, o, (tgt - o).Magnitude > 0.1 and (tgt - o).Unit or Vector3.new(0, 0, -1), (tgt - o).Magnitude)
	task.delay(fly or 0.2, function()
		FX.sound("ShieldBlock", tgt, 0.6, 1.2)
		FX.burst(tgt, { color = WHITE, n = 8, speed = 12, life = 0.25, size = 0.5, tex = "star" })
	end)
end

-- WIND-UP CHOMPER: chattering wind-up teeth (white teeth, red gums, a gold key turning on its back) waddling along the floor
FX.COL.WindUpChomper = { main = C(245, 245, 240), hot = C(220, 60, 70), edge = C(255, 200, 60) }
CI.chompers = {}
local function chomperModel()
	local col = COL.WindUpChomper
	local m = Instance.new("Model")
	m.Name = "CombatChomper"
	local lowGum = FX.part({ Size = Vector3.new(2.1, 0.45, 1.7), Color = col.hot, Parent = m })
	local upGum = FX.part({ Size = Vector3.new(2.1, 0.45, 1.7), Color = col.hot, Parent = m })
	local lowT = FX.part({ Size = Vector3.new(1.9, 0.33, 0.33), Color = col.main, Parent = m })
	local upT = FX.part({ Size = Vector3.new(1.9, 0.33, 0.33), Color = col.main, Parent = m })
	local key = FX.part({ Size = Vector3.new(0.16, 0.8, 0.9), Color = col.edge, Parent = m })
	key.Material = Enum.Material.Metal
	local feet = FX.part({ Size = Vector3.new(1.3, 0.33, 0.8), Color = C(255, 150, 40), Parent = m })
	m.Parent = folder()
	return { m = m, lowGum = lowGum, upGum = upGum, lowT = lowT, upT = upT, key = key, feet = feet }
end
local function poseChomper(rec, pos, dir, t)
	local d = (typeof(dir) == "Vector3" and dir.Magnitude > 0.1) and dir.Unit or Vector3.new(0, 0, -1)
	local bob = math.abs(math.sin(t * 14)) * 0.15
	local S = 1.3
	local base = CFrame.lookAt(pos, pos + d) * CFrame.new(0, 0.4 + bob, 0) * CFrame.Angles(0, 0, math.sin(t * 14) * 0.12)
	local open = (math.sin(t * 22) * 0.5 + 0.5) * 0.6
	rec.feet.CFrame = base * CFrame.new(0, -0.2 * S, 0)
	rec.lowGum.CFrame = base * CFrame.new(0, 0.2 * S, 0)
	rec.lowT.CFrame = base * CFrame.new(0, 0.45 * S, -0.5 * S)
	local hinge = base * CFrame.new(0, 0.4 * S, 0.6 * S) * CFrame.Angles(open, 0, 0)
	rec.upGum.CFrame = hinge * CFrame.new(0, 0.2 * S, -0.6 * S)
	rec.upT.CFrame = hinge * CFrame.new(0, 0.0, -1.1 * S)
	rec.key.CFrame = base * CFrame.new(0, 0.5 * S, 0.95 * S) * CFrame.Angles(0, 0, t * 6)
end
H.cchomp = function(id, char, pos, dir, life, token)
	if typeof(pos) ~= "Vector3" then return end
	local rec = chomperModel()
	rec.pos, rec.dir, rec.goal, rec.gdir, rec.t0 = pos, dir, pos, dir, now()
	rec.t1 = now() + (life or 6) + 1.5
	CI.chompers[token] = rec
	Debris:AddItem(rec.m, (life or 6) + 2)
	poseChomper(rec, pos, dir, 0)
	FX.sound("Pan", pos, 0.4, 2.2)
end
H.cchompPos = function(id, token, pos, dir)
	local rec = CI.chompers[token]
	if not rec or typeof(pos) ~= "Vector3" then return end
	rec.goal, rec.gdir = pos, dir
	if (now() - (rec.lastClack or 0)) > 0.35 then
		rec.lastClack = now()
		FX.sound("Pan", pos, 0.25, 2.6)
	end
end
H.cchompFall = function(id, token, pos, dir)
	local rec = CI.chompers[token]
	if rec then rec.falling = now() rec.goal = pos end
end
H.cchompEnd = function(id, token, pos, why, model)
	local rec = CI.chompers[token]
	CI.chompers[token] = nil
	local col = COL.WindUpChomper
	if rec and rec.m.Parent then
		for _, q in ipairs(rec.m:GetChildren()) do if q:IsA("BasePart") then FX.tween(q, 0.3, { Transparency = 1 }) end end
		Debris:AddItem(rec.m, 0.35)
		task.delay(0.35, function() if rec.m.Parent then rec.m:Destroy() end end)
	end
	if typeof(pos) ~= "Vector3" then return end
	if why == "chomp" then
		local r = rootOf(model)
		local p = r and r.Position or pos
		FX.sound("Punch", p, 1, 0.8)
		FX.sound("Pan", p, 0.7, 1.6)
		FX.word(r or p, "CHOMP!", col.hot, true)
		if not vfx("impact", p, col.hot, "medium") then
			FX.burst(p, { color = col.main, color2 = col.hot, n = 16, speed = 26, life = 0.3, size = 0.7, tex = "star" })
		end
		shakeNear(p, 1.1, 12)
	elseif why == "stop" then
		FX.burst(pos + Vector3.new(0, 0.5, 0), { color = WHITE, n = 6, speed = 6, life = 0.4, size = 0.6 })
	end
end

-- CACTUS SUIT: a ring of green spikes stands out all round the wearer; a prick sparks and says OUCH!
FX.COL.CactusSuit = { main = C(80, 170, 70), hot = C(170, 240, 120), edge = C(255, 120, 170) }
CI.cacti = {}
H.ccactus = function(id, char, life)
	local r = rootOf(char)
	if not r then return end
	local col = COL.CactusSuit
	local m = Instance.new("Model")
	m.Name = "CombatCactus"
	local spikes = {}
	local low = lowFx()
	local nRing = low and 6 or 9
	for ring = 0, 2 do
		for i = 1, nRing do
			local s2 = FX.part({ Size = Vector3.new(0.18, 0.18, 1.1), Color = col.main, Parent = m })
			table.insert(spikes, { p = s2, a = (i + ring * 0.5) / nRing * math.pi * 2, y = -1.4 + ring * 1.3 })
		end
	end
	local flower = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Color = col.edge, Parent = m })
	m.Parent = folder()
	CI.cacti[char] = { m = m, spikes = spikes, flower = flower, t1 = now() + (life or 6) }
	Debris:AddItem(m, (life or 6) + 1)
	FX.sound("Boing", r.Position, 0.5, 0.7)
	FX.ring(r.Position, col.main, 1, 5, 0.3, nil, 0.5)
	FX.word(r, "SPIKY!", col.main, false)
end
H.ccactusPrick = function(id, char, model, pos)
	if typeof(pos) ~= "Vector3" then return end
	local col = COL.CactusSuit
	FX.sound("Punch", pos, 0.6, 1.6)
	FX.burst(pos, { color = col.hot, color2 = col.main, n = 10, speed = 18, life = 0.25, size = 0.4, tex = "star" })
	local r = rootOf(model)
	if r then FX.word(r, "OUCH!", col.main, false) end
	if isMe(model) then FX.tint(C(200, 255, 190), 0.2) end
end
H.ccactusEnd = function(id, char)
	local rec = CI.cacti[char]
	CI.cacti[char] = nil
	if rec and rec.m.Parent then rec.m:Destroy() end
end
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt or 0.016, 0.1)
	local t = now()
	for tok, rec in pairs(CI.potatoes) do
		local r = rootOf(rec.holder)
		if not rec.m.Parent or t > rec.boom + 1.5 then
			CI.potatoes[tok] = nil
			if rec.m.Parent then rec.m:Destroy() end
		elseif r then
			local top = r.Position + Vector3.new(0, 3.4, 0)
			local p
			if t < rec.t0 + rec.fly then
				local k = (t - rec.t0) / rec.fly
				p = rec.from:Lerp(top, k) + Vector3.new(0, 3 * 4 * k * (1 - k), 0)
			elseif rec.passT0 and t < rec.passT0 + 0.2 and rec.passFrom then
				local k = (t - rec.passT0) / 0.2
				p = rec.passFrom:Lerp(top, k) + Vector3.new(0, 2 * 4 * k * (1 - k), 0)
			else
				p = top
			end
			local total = math.max(0.1, rec.boom - (rec.t0 + rec.fly))
			local heat = 1 - math.clamp((rec.boom - t) / total, 0, 1)
			posePotato(rec, p, heat)
			if t >= rec.nextBeep and t < rec.boom then
				FX.sound("Pan", p, 0.3 + heat * 0.4, 2 + heat)
				rec.nextBeep = t + math.max(0.12, 0.7 * (1 - heat))
			end
		end
	end
	for tok, rec in pairs(CI.chompers) do
		if not rec.m.Parent or t > rec.t1 then
			CI.chompers[tok] = nil
			if rec.m.Parent then rec.m:Destroy() end
		else
			if rec.falling then
				rec.pos = rec.pos + Vector3.new(0, -30 * dt * math.min(1, (t - rec.falling) * 3), 0)
			else
				rec.pos = rec.pos:Lerp(rec.goal, math.min(1, dt * 10))
				if typeof(rec.gdir) == "Vector3" then rec.dir = rec.gdir end
			end
			poseChomper(rec, rec.pos, rec.dir, t - rec.t0)
		end
	end
	for char, rec in pairs(CI.cacti) do
		local r = rootOf(char)
		if not r or not rec.m.Parent or t > rec.t1 then
			CI.cacti[char] = nil
			if rec.m.Parent then rec.m:Destroy() end
		else
			local base = CFrame.new(r.Position) * CFrame.Angles(0, t * 0.6, 0)
			for _, s2 in ipairs(rec.spikes) do
				local out = Vector3.new(math.cos(s2.a), 0, math.sin(s2.a))
				local at = r.Position + base:VectorToWorldSpace(out) * 1.6 + Vector3.new(0, s2.y, 0)
				s2.p.CFrame = CFrame.lookAt(at, at + base:VectorToWorldSpace(out))
			end
			rec.flower.CFrame = CFrame.new(r.Position + Vector3.new(0, 2.7, 0))
		end
	end
end)

-- ===================== itemsC2 r7 effects =====================
-- TRIP WIRE: a taut red-and-white cord between two little stakes, just above the floor; it twangs when someone trips
FX.COL.TripWire = { main = C(230, 60, 60), hot = WHITE, edge = C(255, 210, 90) }
CI.wires = {}
H.cwire = function(id, char, a, b, arm, life, token)
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return end
	local col = COL.TripWire
	local m = Instance.new("Model")
	m.Name = "CombatWire"
	local A, Bp = a + Vector3.new(0, 0.45, 0), b + Vector3.new(0, 0.45, 0)
	local len = (Bp - A).Magnitude
	local cord = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(math.max(0.2, len), 0.14, 0.14), Color = col.main, Parent = m })
	cord.CFrame = CFrame.lookAt((A + Bp) / 2, Bp) * CFrame.Angles(0, math.pi / 2, 0)
	cord.Transparency = 0.5
	local stakes = {}
	for _, p in ipairs({ a, b }) do
		local s2 = FX.part({ Size = Vector3.new(0.25, 1.1, 0.25), Color = C(120, 80, 50), Parent = m })
		s2.CFrame = CFrame.new(p + Vector3.new(0, 0.45, 0))
		table.insert(stakes, s2)
	end
	m.Parent = folder()
	CI.wires[token] = { m = m, cord = cord, t1 = now() + (arm or 0.5) + (life or 15) + 1 }
	Debris:AddItem(m, (arm or 0.5) + (life or 15) + 1.5)
	task.delay(arm or 0.5, function()
		if cord.Parent then
			cord.Transparency = 0
			FX.sound("Pan", (A + Bp) / 2, 0.25, 2.8)
		end
	end)
end
H.ctripped = function(id, token, model, pos, dir)
	local w = CI.wires[token]
	if w and w.cord.Parent then
		w.cord.Color = WHITE
		task.delay(0.15, function() if w.cord.Parent then w.cord.Color = COL.TripWire.main end end)
	end
	if typeof(pos) ~= "Vector3" then return end
	local r = rootOf(model)
	FX.sound("Boing", pos, 0.6, 0.8)
	FX.word(r or pos, "TRIPPED!", COL.TripWire.main, true)
	FX.burst(pos - Vector3.new(0, 2.5, 0), { color = C(230, 220, 200), n = 8, speed = 10, life = 0.35, size = 0.6, tex = "smoke" })
	if isMe(model) then FX.tint(C(255, 220, 200), 0.25) end
end
H.cwireEnd = function(id, token, snapped)
	local w = CI.wires[token]
	CI.wires[token] = nil
	if not w or not w.m.Parent then return end
	if snapped and w.cord.Parent then
		local p = w.cord.CFrame.Position
		FX.sound("Pan", p, 0.5, 2.2)
		FX.burst(p, { color = COL.TripWire.main, n = 8, speed = 14, life = 0.3, size = 0.4, tex = "star" })
	end
	for _, q in ipairs(w.m:GetChildren()) do if q:IsA("BasePart") then FX.tween(q, 0.3, { Transparency = 1 }) end end
	Debris:AddItem(w.m, 0.35)
	task.delay(0.35, function() if w.m.Parent then w.m:Destroy() end end)
end
-- SNOW PLOW: a big orange plow blade rides in front of you, kicking up snow; each shove puffs snow on whoever it pushes
FX.COL.SnowPlow = { main = C(255, 170, 40), hot = C(240, 248, 255), edge = C(70, 70, 80) }
CI.plows = {}
H.cplow = function(id, char, time)
	local r = rootOf(char)
	if not r then return end
	local col = COL.SnowPlow
	local m = Instance.new("Model")
	m.Name = "CombatPlow"
	local blade = FX.part({ Size = Vector3.new(5.6, 2.0, 0.35), Color = col.main, Parent = m })
	local edge = FX.part({ Size = Vector3.new(5.8, 0.3, 0.5), Color = col.edge, Parent = m })
	local armL = FX.part({ Size = Vector3.new(0.25, 0.25, 1.6), Color = col.edge, Parent = m })
	local armR = FX.part({ Size = Vector3.new(0.25, 0.25, 1.6), Color = col.edge, Parent = m })
	m.Parent = folder()
	CI.plows[char] = { m = m, blade = blade, edge = edge, armL = armL, armR = armR, t1 = now() + (time or 3) + 0.5, puff = 0 }
	Debris:AddItem(m, (time or 3) + 1)
	FX.sound("Wind", r.Position, 0.6, 0.7)
	if isMe(char) then FX.word(r, "PLOW!", col.main, true) end
end
H.cplowShove = function(id, char, model, pos)
	if typeof(pos) ~= "Vector3" then return end
	FX.burst(pos - Vector3.new(0, 1.5, 0), { color = COL.SnowPlow.hot, n = 6, speed = 10, life = 0.3, size = 0.7, tex = "smoke" })
	if isMe(model) then FX.shake(0.4, 0.08) end
end
H.cplowEnd = function(id, char, heaved)
	local rec = CI.plows[char]
	CI.plows[char] = nil
	local r = rootOf(char)
	if heaved and r then
		local look = flat(r.CFrame.LookVector)
		local p = r.Position + (look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)) * 3
		FX.sound("Punch", p, 1, 0.7)
		FX.word(r, "HEAVE!", COL.SnowPlow.main, true)
		FX.burst(p, { color = COL.SnowPlow.hot, color2 = COL.SnowPlow.main, n = 16, speed = 24, life = 0.4, size = 0.9, tex = "smoke" })
		shakeNear(p, 1, 12)
	end
	if rec and rec.m.Parent then
		for _, q in ipairs(rec.m:GetChildren()) do if q:IsA("BasePart") then FX.tween(q, 0.25, { Transparency = 1 }) end end
		Debris:AddItem(rec.m, 0.3)
		task.delay(0.3, function() if rec.m.Parent then rec.m:Destroy() end end)
	end
end
RunService.Heartbeat:Connect(function()
	local t = now()
	for tok, w in pairs(CI.wires) do
		if not w.m.Parent or t > w.t1 then
			CI.wires[tok] = nil
			if w.m.Parent then w.m:Destroy() end
		end
	end
	for char, rec in pairs(CI.plows) do
		local r = rootOf(char)
		if not r or not rec.m.Parent or t > rec.t1 then
			CI.plows[char] = nil
			if rec.m.Parent then rec.m:Destroy() end
		else
			local look = flat(r.CFrame.LookVector)
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			local base = CFrame.lookAt(r.Position, r.Position + look)
			rec.blade.CFrame = base * CFrame.new(0, -1.6, -2.4) * CFrame.Angles(math.rad(-12), 0, 0)
			rec.edge.CFrame = base * CFrame.new(0, -2.6, -2.55)
			rec.armL.CFrame = base * CFrame.new(-1.4, -1.6, -1.4)
			rec.armR.CFrame = base * CFrame.new(1.4, -1.6, -1.4)
			if t >= rec.puff and not lowFx() then
				rec.puff = t + 0.15
				FX.burst(r.Position + look * 3 - Vector3.new(0, 2.6, 0), { color = COL.SnowPlow.hot, n = 3, speed = 8, life = 0.35, size = 0.6, tex = "smoke" })
			end
		end
	end
end)
_G.SOPCombatItemsClient = CI
return nil
