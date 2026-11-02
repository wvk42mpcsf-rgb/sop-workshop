-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.SOPSeaLife (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPSeaLife (Tab, SOP Test v314, Oct 18 2026, overnight). CLIENT ONLY, LOOKS ONLY: ambient life around the arena.
-- the owner asked for "good and innovative stuff" + polish. The sea and sky were empty. Now:
--   * SEAGULLS: 3 gulls circle high over the arena (slow loops, a few wing flaps then a glide, banking into the turn).
--     They always fly well above the water, so while the flood rises they climb with it.
--   * JUMPING FISH: every few seconds a fish (sometimes a little school of 2-3) leaps out of the calm sea in an arc and
--     dives back in, with a small quiet splash in and out (WaterFX's own splash). Only while the sea is calm at sea level:
--     no fish while the water rises (the flood is the danger, not a fish tank).
-- Everything is local to this screen in workspace.SOPSeaLife: Anchored, CanCollide / CanTouch / CanQuery off, no shadow,
-- so nothing can be hit, stood on, aimed at or clicked. No remotes, no server, no gameplay, no sound.
-- Settings: Low Detail or Disable Visual Effects -> no gulls, no fish. Reduced Motion -> gulls glide (no flapping), no fish.
-- ROLLBACK: StarterPlayer.StarterPlayerScripts.SOPSeaLife.Disabled = true.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local CX, CZ = 200, 0
local SEA_Y = 0
local MAX_Y = 195
local GULL_ABOVE_WATER = 70 -- a gull never flies lower than this above the water
local PILLARS_R = 170       -- outer pillar ring radius (12 pillars) + the middle one at the centre
local PILLAR_CLEAR = 24     -- a fish never leaps within this many studs of a pillar's centre

local old = workspace:FindFirstChild("SOPSeaLife")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPSeaLife"
if not pcall(function() folder.Parent = workspace end) then folder.Parent = workspace.Terrain end
folder:SetAttribute("FishJumps", 0)

local function attr(n) return player and player:GetAttribute(n) end
local function fxOff() return attr("LowDetailMode") == true or attr("DisableVisualEffects") == true end
local function still() return attr("ReducedMotion") == true end

local function vpart(name, size, color, cls)
	local p = Instance.new(cls or "Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.Color = color
	p.Transparency = 1
	p.CFrame = CFrame.new(CX, -500, CZ)
	p.Parent = folder
	return p
end
local function ball(p) local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.Sphere m.Parent = p return p end

---------------------------------------------------------------- where the water is (read only, the same rule as WaterFX)
local rising, pct = false, 0
local killPlane, nextLook = nil, 0
local function findKillPlane()
	local arena = workspace:FindFirstChild("Arena")
	local wc = arena and arena:FindFirstChild("WaterController")
	return wc and wc:FindFirstChild("KillPlane")
end
local function waterY()
	local now = os.clock()
	if (not killPlane or not killPlane.Parent) and now >= nextLook then killPlane = findKillPlane() nextLook = now + 2 end
	if killPlane and killPlane.Parent and killPlane.CFrame.Position.Y > -40 then
		return math.max(SEA_Y, killPlane.CFrame.Position.Y - 1)
	elseif rising then
		return math.max(SEA_Y, MAX_Y * math.clamp(pct / 100, 0, 1))
	end
	return SEA_Y
end
task.spawn(function()
	local event = RS:WaitForChild("RoundUIEvent", 10)
	if not event then return end
	event.OnClientEvent:Connect(function(action, v)
		if action == "WaterRising" or action == "SuddenDeath" then rising = true pct = 0
		elseif action == "WaterLevel" then pct = tonumber(v) or pct
		elseif action == "ResetToLobby" or action == "Winner" then rising = false pct = 0 end
	end)
end)

---------------------------------------------------------------- seagulls
local WHITE = Color3.fromRGB(246, 247, 249)
local GREY = Color3.fromRGB(196, 202, 210) -- light grey back of the wing
local TIP = Color3.fromRGB(52, 54, 60)
local BEAK = Color3.fromRGB(255, 176, 52)
local S = 1.4 -- gull scale (readable from the pillar tops)
local gulls = {}
for i = 1, 3 do
	local g = {
		r = ({ 120, 205, 260 })[i], alt = ({ 168, 190, 214 })[i], speed = ({ 20, 23, 21 })[i] * (i == 2 and -1 or 1),
		a = (i - 1) * 2.1, phase = i * 1.7, parts = {},
	}
	g.body = ball(vpart("GullBody", Vector3.new(0.95, 0.8, 2.5) * S, WHITE))
	g.head = ball(vpart("GullHead", Vector3.new(0.62, 0.62, 0.7) * S, WHITE))
	g.beak = vpart("GullBeak", Vector3.new(0.16, 0.14, 0.5) * S, BEAK)
	g.lw = vpart("GullWing", Vector3.new(2.8, 0.12, 1.0) * S, GREY)
	g.rw = vpart("GullWing", Vector3.new(2.8, 0.12, 1.0) * S, GREY)
	g.lt = vpart("GullTip", Vector3.new(0.9, 0.11, 0.7) * S, TIP)
	g.rt = vpart("GullTip", Vector3.new(0.9, 0.11, 0.7) * S, TIP)
	g.tail = vpart("GullTail", Vector3.new(0.6, 0.1, 0.7) * S, WHITE)
	g.parts = { g.body, g.head, g.beak, g.lw, g.rw, g.lt, g.rt, g.tail }
	gulls[i] = g
end
local function placeGull(g, t, dt, show, flapOk)
	for _, p in ipairs(g.parts) do p.Transparency = show and 0 or 1 end
	if not show then return end
	g.a += (g.speed / g.r) * dt
	local wy = waterY()
	local y = math.max(g.alt, wy + GULL_ABOVE_WATER) + 3 * math.sin(t * 0.5 + g.phase)
	local pos = Vector3.new(CX + math.cos(g.a) * g.r, y, CZ + math.sin(g.a) * g.r)
	local dir = g.speed > 0 and 1 or -1
	local tangent = Vector3.new(-math.sin(g.a) * dir, 0, math.cos(g.a) * dir)
	local bank = math.rad(16) * dir -- lean into the turn (the centre is on the inside)
	local cf = CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(0, 0, bank)
	-- a few flaps (2.2 s) then a glide (3.4 s), each gull on its own clock; Reduced Motion = glide only
	local cyc = (t + g.phase * 3) % 5.6
	local ang
	if flapOk and cyc < 2.2 then ang = math.rad(8 + 34 * math.sin(cyc * 7.5)) else ang = math.rad(8) end
	g.body.CFrame = cf
	g.head.CFrame = cf * CFrame.new(0, 0.25 * S, -1.25 * S)
	g.beak.CFrame = cf * CFrame.new(0, 0.17 * S, -1.72 * S)
	g.tail.CFrame = cf * CFrame.new(0, 0.05 * S, 1.45 * S)
	for side = -1, 1, 2 do
		local root = cf * CFrame.new(side * 0.35 * S, 0.15 * S, 0.1 * S) * CFrame.Angles(0, 0, side * ang)
		local w = side < 0 and g.lw or g.rw
		local tp = side < 0 and g.lt or g.rt
		w.CFrame = root * CFrame.new(side * 1.4 * S, 0, 0)
		tp.CFrame = root * CFrame.new(side * (2.8 + 0.4) * S, 0, 0.12 * S) * CFrame.Angles(0, 0, side * ang * 0.35)
	end
end

---------------------------------------------------------------- jumping fish
local FISH_COLORS = {
	{ Color3.fromRGB(150, 182, 205), Color3.fromRGB(96, 128, 158) },  -- silver-blue
	{ Color3.fromRGB(168, 196, 210), Color3.fromRGB(110, 140, 160) }, -- pale silver
	{ Color3.fromRGB(255, 152, 66), Color3.fromRGB(226, 104, 40) },   -- orange (now and then)
}
local fish = {}
for i = 1, 4 do
	local f = { busy = false }
	f.body = ball(vpart("FishBody", Vector3.new(1.2, 1.6, 4.6), FISH_COLORS[1][1])) -- big enough to read from a pillar top
	f.tail = vpart("FishTail", Vector3.new(0.18, 0.95, 1.3), FISH_COLORS[1][2], "WedgePart") -- upper + lower half: a < tail fan
	f.tail2 = vpart("FishTail", Vector3.new(0.18, 0.95, 1.3), FISH_COLORS[1][2], "WedgePart")
	f.fin = vpart("FishFin", Vector3.new(0.16, 0.75, 1.2), FISH_COLORS[1][2], "WedgePart")
	f.parts = { f.body, f.tail, f.tail2, f.fin }
	fish[i] = f
end
local function freeFish() for _, f in ipairs(fish) do if not f.busy then return f end end return nil end
local pillarXZ = { Vector2.new(CX, CZ) }
for k = 0, 11 do local a = k * math.pi / 6 table.insert(pillarXZ, Vector2.new(CX + math.cos(a) * PILLARS_R, CZ + math.sin(a) * PILLARS_R)) end
local function clearSpot(x, z, len, hx, hz)
	for _, p in ipairs(pillarXZ) do
		for _, u in ipairs({ 0, 0.5, 1 }) do
			local px, pz = x + hx * len * u, z + hz * len * u
			if (Vector2.new(px, pz) - p).Magnitude < PILLAR_CLEAR then return false end
		end
	end
	return true
end
local function splashAt(x, z, s)
	local fn = _G.SOPWaterSplash
	if type(fn) == "function" then pcall(fn, x, z, s, nil, nil, { sound = false, heavy = false }) end
end
local jumps = 0
local function leap(f, x, z, hx, hz, len, h, dur, colors, startAt)
	f.busy = true
	f.body.Color = colors[1] f.tail.Color = colors[2] f.tail2.Color = colors[2] f.fin.Color = colors[2]
	f.x, f.z, f.hx, f.hz, f.len, f.h, f.dur, f.t0 = x, z, hx, hz, len, h, dur, startAt
	f.started = false
end
local function hideFish(f) f.busy = false f.started = false for _, p in ipairs(f.parts) do p.Transparency = 1 end end
local function placeFish(f, now)
	if not f.busy then return end
	if fxOff() or still() then hideFish(f) return end
	if now < f.t0 then return end -- waiting for its turn in a little school
	if not f.started then
		if rising or waterY() > SEA_Y + 1 then hideFish(f) return end
		f.started = true
		f.y0 = waterY()
		jumps += 1
		folder:SetAttribute("FishJumps", jumps)
		splashAt(f.x, f.z, 0.55)
	end
	local u = (now - f.t0) / f.dur
	if u >= 1 then
		splashAt(f.x + f.hx * f.len, f.z + f.hz * f.len, 0.5)
		hideFish(f)
		return
	end
	local y = f.y0 - 0.6 + 4 * f.h * u * (1 - u) -- a parabola: out of the water, over, back in
	local pos = Vector3.new(f.x + f.hx * f.len * u, y, f.z + f.hz * f.len * u)
	local vel = Vector3.new(f.hx * f.len, 4 * f.h * (1 - 2 * u), f.hz * f.len)
	local cf = CFrame.lookAt(pos, pos + vel.Unit)
	local wag = math.sin((now - f.t0) * 18) * 0.35
	f.body.CFrame = cf
	local tb = cf * CFrame.new(0, 0, 2.2) * CFrame.Angles(0, wag, 0) -- tail root, wagging
	f.tail.CFrame = tb * CFrame.new(0, 0.475, 0.55)
	f.tail2.CFrame = tb * CFrame.new(0, -0.475, 0.55) * CFrame.Angles(0, 0, math.pi)
	f.fin.CFrame = cf * CFrame.new(0, 0.86, 0.3) * CFrame.Angles(0, math.pi, 0)
	for _, p in ipairs(f.parts) do p.Transparency = 0 end
end
local nextLeap = os.clock() + 3 + math.random() * 3
local function maybeLeap(now)
	if now < nextLeap then return end
	nextLeap = now + 4 + math.random() * 5
	if fxOff() or still() or rising or waterY() > SEA_Y + 1 then return end
	-- a spot inside the pillar ring or just outside it, clear of every pillar
	for _ = 1, 8 do
		local outside = math.random() < 0.35
		local r = outside and (200 + math.random() * 90) or (45 + math.random() * 95)
		local a = math.random() * math.pi * 2
		local x, z = CX + math.cos(a) * r, CZ + math.sin(a) * r
		local hd = math.random() * math.pi * 2
		local hx, hz = math.cos(hd), math.sin(hd)
		local len = 11 + math.random() * 7
		if clearSpot(x, z, len + 3, hx, hz) then
			local n = (math.random() < 0.3) and (2 + (math.random() < 0.4 and 1 or 0)) or 1
			local colors = (math.random() < 0.18) and FISH_COLORS[3] or FISH_COLORS[math.random(1, 2)]
			local h = 5 + math.random() * 3
			local dur = 1.25 + math.random() * 0.35
			for k = 1, n do
				local f = freeFish()
				if not f then break end
				local ox, oz = -hz * (k - 1) * 2.4, hx * (k - 1) * 2.4 -- side by side, a beat apart
				leap(f, x + ox, z + oz, hx, hz, len, h - (k - 1) * 0.6, dur, colors, now + (k - 1) * 0.22)
			end
			return
		end
	end
end

---------------------------------------------------------------- per frame (30 Hz)
local acc = 0
local function frame(dt)
	acc += dt
	if acc < 1 / 30 then return end
	local step = math.min(acc, 0.25) acc = 0
	local now = os.clock()
	local off = fxOff()
	for _, g in ipairs(gulls) do placeGull(g, now, step, not off, not still()) end
	for _, f in ipairs(fish) do placeFish(f, now) end
	maybeLeap(now)
end
local conn = RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(frame, dt)
	if not ok and not _G.SOPSeaLifeWarned then _G.SOPSeaLifeWarned = true warn("[SOPSeaLife] " .. tostring(err)) end
end)
script.Destroying:Connect(function() conn:Disconnect() if folder then folder:Destroy() end end)
