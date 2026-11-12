-- PillarExtrasClient (assistant, Nov 7 2026 afternoon, SOP Test). The client side of the two Nov 7 movement items
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Nov7; server ServerScriptService.PillarExtrasServer):
--  * LILY PAD: a soft green ring on the water shows where the pad will land while you hold it; a splash + ripple when it
--    lands, a blink in its last 2 s, a splash when it sinks.
--  * PAPER GLIDER: when the server says go, YOUR body hops and glides where the camera looks (a client owns its body);
--    landing, a knock or the 4 s ending stops it. Everyone sees a pearl + gold paper glider over the glider's head.
-- Input comes from LabItemsClient (Lab.ext hooks), the same as every movement item. Sounds = ItemDefs.Sounds (in the game).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local IS = RS:WaitForChild("ItemSystem")
local Defs = require(IS:WaitForChild("ItemDefs"))
local FX = require(IS:WaitForChild("LabFX"))

local Lab
for _ = 1, 600 do
	Lab = _G.SOPLabClient
	if Lab and Lab.H and Lab.api and Lab.api.send and Lab.ext then break end
	task.wait(0.1)
end
if not (Lab and Lab.H and Lab.api and Lab.api.send and Lab.ext) then warn("[PillarExtrasClient] LabItemsClient is not running") return nil end
local api, H = Lab.api, Lab.H
local moveEv = RS:WaitForChild("PillarExtrasMove", 30)

local PC = { stats = { sent = 0, pads = 0, glides = 0, glideEnds = {} } }
_G.SOPPillarExtrasClient = PC -- (test handle)
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 214, 90)
local NAVY = Color3.fromRGB(24, 38, 74)
local PEARL = Color3.fromRGB(240, 236, 226)
local GREEN = Color3.fromRGB(76, 160, 104)
local WATER = Color3.fromRGB(200, 240, 255)
local function now() return os.clock() end
local function lowFx() return FX.lowFx and FX.lowFx() or false end
local function rootOf(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function myRoot() return rootOf(player.Character) end
for _, id in ipairs({ "LilyPad", "PaperGlider" }) do
	local d = Defs.Items[id]
	if d and FX.COL then FX.COL[id] = FX.COL[id] or { main = d.color, hot = WHITE, edge = d.color } end
end
local function sound(name, at, vol, pitch) pcall(FX.sound, name, at, vol, pitch) end
local function word(at, text, col, big) pcall(FX.word, at, text, col, big) end
local function burst(pos, col, n, speed, size)
	pcall(FX.burst, pos, { color = col, color2 = WHITE, n = n or 14, speed = speed or 26, size = size or 0.7, tex = "glow", life = 0.45, accel = Vector3.new(0, -40, 0) })
end
local function splash(pos, big)
	burst(pos + Vector3.new(0, 0.6, 0), WATER, big and 22 or 12, big and 34 or 24, big and 0.9 or 0.6)
	pcall(FX.ring, pos + Vector3.new(0, 0.15, 0), WATER, 1.5, big and 9 or 6, 0.55)
end
local function aimRay()
	local MC = _G.SOPMovementClient
	if MC and MC.aimRay then
		local ok, o, d = pcall(MC.aimRay)
		if ok and typeof(o) == "Vector3" and typeof(d) == "Vector3" then return o, d end
	end
	local cam = Workspace.CurrentCamera
	return cam.CFrame.Position, cam.CFrame.LookVector
end
local function send(c, extra)
	local origin, dir = aimRay()
	local root = myRoot()
	local a = { phase = "release", dir = dir, origin = origin, pos = root and root.Position or nil }
	if extra then for k, v in pairs(extra) do a[k] = v end end
	PC.stats.sent += 1
	api.send(c.id, a)
end
local function noGo(c, text)
	print("[PillarExtras] not used: " .. tostring(text))
	Lab.readyAt[c.id] = 0
	local root = myRoot()
	if root then word(root, text, Color3.fromRGB(255, 120, 120), false) end
	sound("Squeak", root, 0.4, 0.8)
end

-- ===================== where the pad will land (the same rule the server uses) =====================
local SEA_Y = 0
local killPlane
local function waterY()
	if Workspace:GetAttribute("SOPWaterPct") == nil then return SEA_Y, false end
	if not (killPlane and killPlane.Parent) then
		local wc = Workspace:FindFirstChild("WaterController", true)
		killPlane = wc and wc:FindFirstChild("KillPlane", true) or Workspace:FindFirstChild("KillPlane", true)
	end
	if killPlane then return math.max(SEA_Y, killPlane.Position.Y - 1), true end
	return SEA_Y, false
end
local function padTopY() local y, r = waterY() return y + (r and 2.0 or 0.7) end
local castP = RaycastParams.new()
castP.FilterType = Enum.RaycastFilterType.Exclude
castP.IgnoreWater = true
local function solidAbove(x, z, fromY, toY)
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "MovementItems", "LabFX", "PillarExtrasAim" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	castP.FilterDescendantsInstances = ex
	local r = Workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, toY - fromY, 0), castP)
	if r and r.Instance and r.Instance ~= Workspace.Terrain and r.Instance.CanCollide then return r end
	return nil
end
local function lilySpot(T)
	local root = myRoot()
	if not root then return nil end
	local base = root.Position
	local top = padTopY()
	local vel = root.AssemblyLinearVelocity
	-- v770: "under me" only when really airborne (standing on a round pillar's rim used to count) - same rule as the server
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local air = vel.Y < 3 and not (hum and hum.FloorMaterial ~= Enum.Material.Air)
	if air then
		local d = base.Y - (T.fallUnder or 12)
		for _, o in ipairs({ Vector3.zero, Vector3.new(2.2, 0, 0), Vector3.new(-2.2, 0, 0), Vector3.new(0, 0, 2.2), Vector3.new(0, 0, -2.2) }) do
			if solidAbove(base.X + o.X, base.Z + o.Z, base.Y, d) then air = false break end
		end
	end
	if air and base.Y - top > 5 then
		if not solidAbove(base.X, base.Z, base.Y - 4, top - 1) then return Vector3.new(base.X, top, base.Z), true end
	end
	local origin, dir = aimRay()
	if not (origin and dir) then return nil end
	if dir.Y < -0.03 then
		local t = (top - origin.Y) / dir.Y
		if t > 0 and t < 600 then
			local hit = origin + dir * t
			local fl = Vector3.new(hit.X - base.X, 0, hit.Z - base.Z)
			if fl.Magnitude > T.range then fl = fl.Unit * T.range end
			local s = Vector3.new(base.X + fl.X, top, base.Z + fl.Z)
			if not solidAbove(s.X, s.Z, top + 150, top - 1) then return s, false end
		end
	end
	-- not aiming at open water: toss it ahead, onto the first open water past the pillar's edge
	local look = Vector3.new(dir.X, 0, dir.Z)
	if look.Magnitude < 0.05 then return nil end
	look = look.Unit
	for d = 14, T.range, 5 do
		local s = Vector3.new(base.X + look.X * d, top, base.Z + look.Z * d)
		if not solidAbove(s.X, s.Z, top + 150, top - 1) then return s, false end
	end
	return nil, false, "pillar"
end
PC.lilySpot = lilySpot

-- the aim ring on the water (only you see it)
local aimFolder
local ring = {}
local function aimParent()
	if aimFolder and aimFolder.Parent then return aimFolder end
	aimFolder = Instance.new("Folder")
	aimFolder.Name = "PillarExtrasAim"
	aimFolder.Parent = Workspace
	return aimFolder
end
local function hideRing() for _, p in ipairs(ring) do p.Transparency = 1 end end
local function showRing(pos, radius, ok)
	local n = 24
	if #ring == 0 then
		for i = 1, n do
			local p = Instance.new("Part")
			p.Name = "LilyAim" .. i
			p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
			p.Material = Enum.Material.Neon
			p.Size = Vector3.new(0.35, 0.12, 1)
			p.Parent = aimParent()
			ring[i] = p
		end
	end
	local seg = 2 * math.pi * radius / n
	for i = 1, n do
		local p = ring[i]
		local a = (i - 0.5) / n * math.pi * 2
		local q = pos + Vector3.new(math.cos(a) * radius, 0.12, math.sin(a) * radius)
		p.Size = Vector3.new(0.35, 0.12, seg * 0.6)
		p.CFrame = CFrame.lookAt(q, q + Vector3.new(-math.sin(a), 0, math.cos(a)))
		p.Color = ok and GREEN or Color3.fromRGB(160, 160, 160)
		p.Transparency = ok and 0.25 or 0.6
	end
end

Lab.ext.nw_lily = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local s, under, why = lilySpot(c.def.lab)
		if not s then return noGo(c, why == "pillar" and "No open water ahead!" or "Face the water!") end
		api.playSwing(c)
		sound("Throw", api.handleOf(c.tool), 0.6, 1.1)
		send(c)
	end,
	aim = function(c, root, ok)
		local s = lilySpot(c.def.lab)
		if not s then hideRing() return end
		showRing(s, c.def.lab.size / 2, ok)
	end,
	equip = function() end,
	unequip = function() hideRing() end,
}

Lab.ext.nw_glide = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		api.playSwing(c)
		sound("Whoosh", api.handleOf(c.tool), 0.6, 1.0)
		send(c)
	end,
	equip = function() end,
	unequip = function() end,
}

-- ===================== effects everyone sees =====================
H.nwLily = function(id, char, model, spot, size, life, warn, under)
	if typeof(spot) ~= "Vector3" then return end
	PC.stats.pads += 1
	if char == player.Character then print(string.format("[PillarExtras] lily pad landed at %.0f,%.0f,%.0f under=%s", spot.X, spot.Y, spot.Z, tostring(under))) end
	splash(spot, true)
	sound("BubblePop", spot, 1.0, 0.55)
	sound("Bubbles", spot, 0.6, 1.0)
	if under and char == player.Character then word(myRoot() or spot, "SAVED!", GREEN, true) end
	-- v771 (real client: a pad dropped under a long fall was fallen straight through and you drowned): your own client
	-- catches you on it - over the pad and about to pass its top while falling fast, the fall is stopped on the pad
	if under and char == player.Character and typeof(spot) == "Vector3" then
		local r0 = (type(size) == "number" and size or 10) / 2 + 1
		local t0 = now()
		local cc
		cc = RunService.Heartbeat:Connect(function()
			local root = myRoot()
			if not root or (typeof(model) == "Instance" and not model.Parent and now() - t0 > 1) or now() - t0 > 8 then cc:Disconnect() return end
			local p, v = root.Position, root.AssemblyLinearVelocity
			local topY = spot.Y
			if typeof(model) == "Instance" then
				for _, b in ipairs(model:GetDescendants()) do
					if b:IsA("BasePart") then topY = math.max(topY, b.Position.Y + b.Size.Y / 2) break end
				end
			end
			local flat = Vector2.new(p.X - spot.X, p.Z - spot.Z).Magnitude
			if flat > r0 then return end
			local nextY = p.Y + math.min(v.Y, 0) * 1 / 20 - 6 -- where the feet will be ~1 frame ahead (generous)
			if v.Y < -25 and p.Y > topY and nextY < topY + 3 then
				root.AssemblyLinearVelocity = Vector3.new(v.X * 0.3, 0, v.Z * 0.3)
				root.CFrame = CFrame.new(p.X, topY + 3.2, p.Z) * (root.CFrame - root.CFrame.Position)
				print("[PillarExtras] lily pad caught your fall")
				cc:Disconnect()
			elseif p.Y < topY - 2 then
				cc:Disconnect()
			end
		end)
	end
	-- blink in its last moments so nobody is surprised when it sinks
	if typeof(model) == "Instance" and type(life) == "number" and type(warn) == "number" then
		task.delay(math.max(0, life - warn), function()
			if not model.Parent then return end
			local t1 = now()
			local c2
			c2 = RunService.Heartbeat:Connect(function()
				if not model.Parent or now() - t1 > warn + 0.2 then c2:Disconnect() return end
				local on = (math.floor((now() - t1) * 6) % 2 == 0)
				for _, p in ipairs(model:GetChildren()) do
					if p:IsA("BasePart") then p.LocalTransparencyModifier = on and 0.45 or 0 end
				end
			end)
		end)
	end
end
H.nwLilyEnd = function(id, model, pos)
	if typeof(pos) == "Vector3" then print(string.format("[PillarExtras] lily pad sank at y %.0f", pos.Y)) end
	if typeof(pos) == "Vector3" then splash(pos, false) sound("BubblePop", pos, 0.7, 1.2) end
end

-- ===================== PAPER GLIDER =====================
local gliders = {} -- [char] = model
local function buildGlider()
	local m = Instance.new("Model")
	m.Name = "NwPaperGlider"
	local function bit(name, size, col)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = col
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	bit("WingL", Vector3.new(2.8, 0.1, 5.0), PEARL)
	bit("WingR", Vector3.new(2.8, 0.1, 5.0), PEARL)
	bit("StripeL", Vector3.new(0.45, 0.12, 4.4), GOLD)
	bit("StripeR", Vector3.new(0.45, 0.12, 4.4), GOLD)
	bit("Keel", Vector3.new(0.3, 0.7, 5.2), NAVY)
	m.Parent = Workspace
	return m
end
-- a paper plane over the head: two pearl wings swept back in a V (nose forward), a gold stripe on each, a navy keel
local SWEEP = math.rad(24)
local function placeGlider(m, root, t)
	local cf = root.CFrame * CFrame.new(0, 3.6 + math.sin(t * 5) * 0.12, 0)
	local bank = math.sin(t * 2.3) * math.rad(4)
	cf = cf * CFrame.Angles(0, 0, bank)
	local nose = cf * CFrame.new(0, 0, -2.4)
	local function wing(name, side, out, w)
		local p = m:FindFirstChild(name)
		if not p then return end
		p.CFrame = nose * CFrame.Angles(0, side * SWEEP, 0) * CFrame.new(side * out, 0.0, 2.4) * CFrame.Angles(0, 0, side * math.rad(-6))
	end
	wing("WingL", -1, 1.35)
	wing("WingR", 1, 1.35)
	local sL, sR = m:FindFirstChild("StripeL"), m:FindFirstChild("StripeR")
	if sL then sL.CFrame = nose * CFrame.Angles(0, -SWEEP, 0) * CFrame.new(-2.1, 0.05, 2.6) * CFrame.Angles(0, 0, math.rad(6)) end
	if sR then sR.CFrame = nose * CFrame.Angles(0, SWEEP, 0) * CFrame.new(2.1, 0.05, 2.6) * CFrame.Angles(0, 0, math.rad(-6)) end
	local k = m:FindFirstChild("Keel")
	if k then k.CFrame = cf * CFrame.new(0, -0.35, 0.2) end
end
local function foldGlider(char)
	local m = gliders[char]
	gliders[char] = nil
	if m and m.Parent then
		local p = m:FindFirstChild("Keel")
		if p then burst(p.Position, PEARL, 10, 18, 0.6) end
		m:Destroy()
	end
end
H.nwGlide = function(id, char, dur)
	local root = rootOf(char)
	if not root then return end
	foldGlider(char)
	local m = buildGlider()
	gliders[char] = m
	sound("Whoosh", root, 0.9, 0.8)
	sound("Flap", root, 0.7, 1.2)
	burst(root.Position + Vector3.new(0, 3, 0), PEARL, 12, 22, 0.6)
	local t0 = now()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		if gliders[char] ~= m or not m.Parent or not root.Parent or t > (dur or 4) + 0.3 then
			conn:Disconnect()
			if gliders[char] == m then foldGlider(char) end
			return
		end
		placeGlider(m, root, t)
	end)
end
H.nwGlideEnd = function(id, char)
	if char ~= player.Character then foldGlider(char) end
end

-- MY glide: the server said go
local glideConn, glideBV, glideFrom
local function endGlide(why)
	if glideConn then glideConn:Disconnect() glideConn = nil end
	if glideBV then glideBV:Destroy() glideBV = nil end
	if glideFrom then
		local from = glideFrom
		glideFrom = nil
		PC.stats.glideEnds[why or "?"] = (PC.stats.glideEnds[why or "?"] or 0) + 1
		local r = myRoot()
		if r then print(string.format("[PillarExtras] glide ended (%s) after %.0f studs", tostring(why), (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude)) end
		pcall(function() moveEv:FireServer({ k = "glideEnd", why = why }) end)
		foldGlider(player.Character)
	end
end
PC.endGlide = endGlide
local function grounded(root)
	local ex = { player.Character }
	local f = Workspace:FindFirstChild("PillarExtrasAim") if f then table.insert(ex, f) end
	castP.FilterDescendantsInstances = ex
	local r = Workspace:Raycast(root.Position, Vector3.new(0, -3.7, 0), castP)
	if r ~= nil then return true end
	-- v774 (real client v773, shot rc/d29-d31: I stood on the red pillar while the log still said the glide ran out on
	-- 'time'): a taller avatar's root rides higher than the 3.7 stud ray, so also trust the humanoid's own floor
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local okF, fm = pcall(function() return hum and hum.FloorMaterial end)
	return okF and fm ~= nil and fm ~= Enum.Material.Air
end
if moveEv then moveEv.OnClientEvent:Connect(function(plan)
	if type(plan) ~= "table" or plan.k ~= "glide" then return end
	local char = player.Character
	local root = myRoot()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then return end
	endGlide("replaced")
	PC.stats.glides += 1
	glideFrom = root.Position
	print("[PillarExtras] glide started")
	local bv = Instance.new("BodyVelocity")
	bv.Name = "NwGlideBV"
	bv.MaxForce = Vector3.new(4e4, 4e4, 4e4)
	bv.P = 6000
	bv.Velocity = Vector3.new(0, plan.hop or 26, 0)
	bv.Parent = root
	glideBV = bv
	local t0 = now()
	local dur = tonumber(plan.time) or 4
	local speed = tonumber(plan.speed) or 32
	local sink = tonumber(plan.sink) or 7
	local hopT = tonumber(plan.hopTime) or 0.28
	glideConn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		if not root.Parent or hum.Health <= 0 then return endGlide("died") end
		if t > dur then return endGlide("time") end
		if root:FindFirstChild("SOPItemKnock") or root:FindFirstChild("LabLeapBV") then return endGlide("hit") end
		if t > hopT + 0.25 and grounded(root) then
			-- land softly: keep the fall, drop the glide speed so you stop on the pillar instead of sliding off its edge
			pcall(function() local v = root.AssemblyLinearVelocity root.AssemblyLinearVelocity = Vector3.new(v.X * 0.1, math.min(v.Y, 0), v.Z * 0.1) end)
			return endGlide("landed")
		end
		local cam = Workspace.CurrentCamera
		local look = cam and cam.CFrame.LookVector or root.CFrame.LookVector
		local fl = Vector3.new(look.X, 0, look.Z)
		fl = fl.Magnitude > 0.05 and fl.Unit or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
		if t < hopT then
			bv.Velocity = Vector3.new(0, plan.hop or 26, 0) + fl * (speed * 0.4)
		else
			local ramp = math.clamp((t - hopT) / 0.35, 0, 1)
			bv.Velocity = fl * (speed * (0.4 + 0.6 * ramp)) + Vector3.new(0, -sink, 0)
		end
		-- face where you glide
		pcall(function() root.CFrame = CFrame.lookAt(root.Position, root.Position + fl) end)
	end)
end) end
player.CharacterAdded:Connect(function() endGlide("respawn") end)
-- ===================== v772: BUBBLE SHIELD + SHORT DASH =====================
local FXF
local function fxFolder()
	if FXF and FXF.Parent then return FXF end
	FXF = Instance.new("Folder")
	FXF.Name = "PillarExtrasFX"
	FXF.Parent = Workspace
	return FXF
end
local function fxPart(name, shape, size, color, mat, transp)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = mat
	p.Transparency = transp
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end
local bubbleFx = setmetatable({}, { __mode = "k" }) -- [char] = { model, conn }
local function popBubble(char, quiet)
	local b = bubbleFx[char]
	bubbleFx[char] = nil
	if not b then return end
	if b.conn then b.conn:Disconnect() end
	if b.model and b.model.Parent then
		local s = b.model:FindFirstChild("Shell")
		if s and not quiet then
			burst(s.Position, PEARL, 18, 26, 0.7)
			burst(s.Position, GOLD, 8, 20, 0.5)
			sound("BubblePop", s.Position, 0.9, 1.0)
		end
		b.model:Destroy()
	end
	if char == player.Character and not quiet then print("[PillarExtras] bubble shield ended") end
end
H.nwBubble = function(id, char, dur)
	local root = rootOf(char)
	if not root then return end
	popBubble(char, true)
	dur = tonumber(dur) or 5
	local m = Instance.new("Model")
	m.Name = "BubbleShieldFx"
	local D = 8.6
	local shell = fxPart("Shell", Enum.PartType.Ball, Vector3.new(D, D, D), Color3.fromRGB(250, 244, 230), Enum.Material.Glass, 0.78)
	shell.Parent = m
	local inner = fxPart("Inner", Enum.PartType.Ball, Vector3.new(D - 0.5, D - 0.5, D - 0.5), Color3.fromRGB(255, 236, 196), Enum.Material.SmoothPlastic, 0.9)
	inner.Parent = m
	local ring = fxPart("Ring", Enum.PartType.Cylinder, Vector3.new(0.22, D + 0.5, D + 0.5), GOLD, Enum.Material.Neon, 0.45)
	ring.Parent = m
	local ring2 = fxPart("Ring2", Enum.PartType.Cylinder, Vector3.new(0.16, D + 0.3, D + 0.3), GOLD, Enum.Material.Neon, 0.6)
	ring2.Parent = m
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 232, 170) light.Range = 10 light.Brightness = 0.8
	light.Parent = shell
	m.Parent = fxFolder()
	local b = { model = m }
	bubbleFx[char] = b
	sound("Bubbles", root, 0.8, 0.9)
	sound("Equip", root, 0.5, 1.4)
	burst(root.Position, PEARL, 16, 22, 0.6)
	if char == player.Character then
		print(string.format("[PillarExtras] bubble shield up for %.0f s", dur))
		word(root, "BUBBLE!", GOLD, true)
	end
	local t0 = now()
	b.conn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		if bubbleFx[char] ~= b or not root.Parent or not m.Parent or t > dur + 0.4 then
			if bubbleFx[char] == b then popBubble(char) end
			return
		end
		local grow = math.min(1, t / 0.18)
		local wob = 1 + 0.03 * math.sin(t * 9)
		local sc = (0.4 + 0.6 * grow) * wob
		local c = root.CFrame.Position + Vector3.new(0, 0.6, 0)
		shell.Size = Vector3.new(D, D, D) * sc
		inner.Size = Vector3.new(D - 0.5, D - 0.5, D - 0.5) * sc
		shell.CFrame = CFrame.new(c)
		inner.CFrame = CFrame.new(c)
		ring.Size = Vector3.new(0.22, (D + 0.5) * sc, (D + 0.5) * sc)
		ring2.Size = Vector3.new(0.16, (D + 0.3) * sc, (D + 0.3) * sc)
		ring.CFrame = CFrame.new(c) * CFrame.Angles(0, t * 1.6, 0) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(math.rad(12), 0, 0)
		ring2.CFrame = CFrame.new(c) * CFrame.Angles(0, -t * 1.2, 0) * CFrame.Angles(math.rad(70), 0, 0) * CFrame.Angles(0, 0, math.rad(90))
		-- last second: blink so you know it is about to pop
		local left = dur - t
		local blink = (left < 1.2 and math.floor(t * 8) % 2 == 0) and 0.12 or 0
		shell.Transparency = 0.78 + blink
		ring.Transparency = 0.45 + blink * 2
	end)
end
H.nwBubbleEnd = function(id, char) popBubble(char) end
H.nwBubbleBlock = function(id, char)
	local root = rootOf(char)
	if not root then return end
	local b = bubbleFx[char]
	local s = b and b.model and b.model:FindFirstChild("Shell")
	local at = s and s.Position or root.Position
	word(root, "BLOCKED!", GOLD, true)
	burst(at, GOLD, 12, 26, 0.6)
	pcall(FX.ring, at, GOLD, 2, 7, 0.35)
	sound("BubblePop", at, 0.6, 1.5)
	if char == player.Character then print("[PillarExtras] bubble blocked a hit") end
end

-- v773 (real client v772: the Dash Boots trail on a Short Dash was too thin to see in play): a wide gold + pearl streak
-- behind the dasher that everyone sees, a gold puff where it starts.
H.nwDash = function(id, char, dur, dir)
	local root = rootOf(char)
	if not root then return end
	dur = tonumber(dur) or 0.36
	burst(root.Position, GOLD, 14, 24, 0.6)
	if lowFx() then return end
	local a0 = Instance.new("Attachment") a0.Name = "NwDashA0" a0.Position = Vector3.new(0, 1.1, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "NwDashA1" a1.Position = Vector3.new(0, -1.6, 0) a1.Parent = root
	local tr = Instance.new("Trail")
	tr.Name = "NwDashTrail"
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(GOLD, PEARL)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	tr.Lifetime = 0.5
	tr.LightEmission = 0.6
	tr.MinLength = 0.05
	tr.Parent = root
	task.delay(dur + 0.05, function() if tr.Parent then tr.Enabled = false end end)
	Debris:AddItem(tr, dur + 0.7) Debris:AddItem(a0, dur + 0.7) Debris:AddItem(a1, dur + 0.7)
end
Lab.ext.nw_bubble = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		api.playSwing(c)
		send(c)
	end,
	equip = function() end,
	unequip = function() end,
}
-- SHORT DASH: your move direction rides along (stick / WASD); the flight itself is MovementItemsClient's dash
local dashT = 0
Lab.ext.nw_dash = {
	fire = function(c)
		local root = myRoot()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not (root and hum) then return end
		api.playSwing(c)
		local md = hum.MoveDirection
		send(c, { move = md })
		local from = root.Position
		local my = {}
		dashT = my
		task.delay(0.75, function()
			if dashT ~= my then return end
			local r = myRoot()
			if r then print(string.format("[PillarExtras] short dash moved %.0f studs (%s)", (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude, md.Magnitude > 0.2 and "move dir" or "look dir")) end
		end)
	end,
	equip = function() end,
	unequip = function() end,
}
for _, id in ipairs({ "BubbleShield", "ShortDash" }) do
	local d = Defs.Items[id]
	if d and FX.COL then FX.COL[id] = FX.COL[id] or { main = d.color, hot = WHITE, edge = d.color } end
end
player.CharacterAdded:Connect(function() for ch in pairs(bubbleFx) do if not ch.Parent then popBubble(ch, true) end end end)
-- the server's "no" for these two items (it rides MovementItemsServer's refusal event, which shows the words)
pcall(function()
	local mv = RS:WaitForChild("MovementItemsMove", 30)
	if mv then mv.OnClientEvent:Connect(function(plan)
		if type(plan) == "table" and plan.k == "refused" and (plan.id == "LilyPad" or plan.id == "PaperGlider" or plan.id == "BubbleShield" or plan.id == "ShortDash") then
			print("[PillarExtras] server refused " .. tostring(plan.id) .. ": " .. tostring(plan.text))
		end
	end) end
end)
return nil
