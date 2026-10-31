-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ServerScriptService.PillarCollapse (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- PillarCollapse (Tab, Oct 22 2026, v404 ENDGAME PACING & DRAW FIX; the owner 11:06 AM directive, written with a helper):
--   "When water level reaches 70%, trigger Pillar Collapse: randomly sink or crumble remaining outer pillars one by one every
--    4 seconds, forcing surviving players onto the central 1-2 pillars to fight."
-- RoundSystem publishes the water level as Workspace.SOPWaterPct (0-100) during the rise and clears it when the round ends.
-- From 70%: every 4 s a random outer pillar that is still up shakes and flashes for 1 s (low rumble), then breaks off a few
-- chunks and sinks into the sea. Whoever stands on it falls in and the normal water rules take them (DROWNED!). The
-- MiddlePillar never goes. Everything waits while Chronos has time frozen (Workspace.SOPTimeStoppedUntil) and carries on
-- after. All pillars are back in place at the end of the round (and again at intermission / round start).
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")

-- v407 COLLAPSE RETUNE (Tab, Oct 22 2026; the owner 3:32 PM directive with a helper): from 52% water (was 70%) one random outer pillar
--   every 2.5 s (was 4 s). Telegraph 1.0 s: aggressive X/Z shake + neon orange #FF6600 flash + rumble. Crumble 1.5 s: every part's
--   CanCollide = false (whoever stands on it drops into the sea), a rock + dust burst off the top, a splash at the water line, and
--   it sinks fast. 2 neighbouring outer pillars (random each round; the arena has no inner ring) are protected until 85% water,
--   then join the same 2.5 s cadence. The MiddlePillar never goes. Bodies on a crumbling pillar get SOPCollapseFallAt (server
--   time) so the client labels the death DROWNED!, not a knock-off. Freeze pause + round reset as before (collision restored).
local Pacing = require(SSS:WaitForChild("SuddenDeathPacing", 10))
local arena = Workspace:WaitForChild("Arena", 30)
if not arena then return end

local RUMBLE_ID = "rbxassetid://9118749929" -- SOPAudio.Rumble, already in the game
local BOOM_ID = "rbxassetid://9117982785"   -- SOPKitSoundDefs.Boom, already in the game
local WARN_COLOR = Pacing.WARN_COLOR or Color3.fromRGB(255, 102, 0) -- v407: #FF6600 (was 255,120,40)
local Players = game:GetService("Players")
local DUST_TEX = "rbxasset://textures/particles/smoke_main.dds" -- built-in
local DROP_TEX = "rbxassetid://102205518711597" -- WaterFX's droplet, already in the game
local SPRAY_TEX = "rbxassetid://74946196921889" -- WaterFX's white spray flipbook, already in the game

local pillars = {}
for _, m in ipairs(arena:GetChildren()) do
	if m:IsA("Model") and Pacing.isOuter(m.Name) then
		local e = { name = m.Name, model = m, home = m:GetPivot(), down = false, cc = {} }
		e.pos = e.home.Position
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then e.cc[d] = d.CanCollide end end -- v407: restored at reset
		table.insert(pillars, e)
	end
end
table.sort(pillars, function(a, b) return a.name < b.name end)

local token = 0
local running = false
local rng = Random.new()

local function frozen()
	return (tonumber(Workspace:GetAttribute("SOPTimeStoppedUntil")) or 0) > Workspace:GetServerTimeNow()
end

-- waits `secs` of un-frozen time; false if the round moved on meanwhile
local function waitRun(secs, my)
	local left = secs
	while left > 0 do
		local dt = RunService.Heartbeat:Wait()
		if token ~= my then return false end
		if not frozen() then left -= dt end
	end
	return true
end

local function playAt(id, part, vol, speed)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.PlaybackSpeed = speed or 1
	s.RollOffMaxDistance = 700
	s.Parent = part
	s:Play()
	Debris:AddItem(s, 4)
end

local function topPart(e)
	local best, by = nil, -math.huge
	for _, d in ipairs(e.model:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y > by then best, by = d, d.Position.Y end
	end
	return best
end

local function chunks(e)
	local top = topPart(e)
	if not top then return end
	local c = top.Position
	local w = top.Size.X * 0.5
	for i = 1, 7 do
		local p = Instance.new("Part")
		p.Name = "SOPPillarChunk"
		local s = rng:NextNumber(2.5, 5.5)
		p.Size = Vector3.new(s, s * rng:NextNumber(0.6, 1), s)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = top.Color
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		local a = (i / 7) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		p.CFrame = CFrame.new(c + Vector3.new(math.cos(a) * w * 0.8, top.Size.Y * 0.3, math.sin(a) * w * 0.8))
			* CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		p.AssemblyLinearVelocity = Vector3.new(math.cos(a) * rng:NextNumber(18, 32), rng:NextNumber(22, 40), math.sin(a) * rng:NextNumber(18, 32))
		p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-6, 6), rng:NextNumber(-6, 6))
		p.Parent = Workspace
		Debris:AddItem(p, 3)
	end
end

-- v407: every body standing on (or just above) this pillar's top as it crumbles: SOPCollapseFallAt = server time. The client
-- (KnockoffFX / kill cam / kill feed) then calls it a drowning, not a knock-off. Look only; kill credit is untouched.
local function markFallers(e, top)
	if not top then return end
	local c, r = top.Position, math.max(top.Size.X, top.Size.Z) * 0.5 + 6
	local now = Workspace:GetServerTimeNow()
	local function check(model)
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local p = root.Position
			local dx, dz = p.X - c.X, p.Z - c.Z
			if dx * dx + dz * dz <= r * r and p.Y > c.Y - top.Size.Y * 0.5 - 4 and p.Y < c.Y + 40 then model:SetAttribute("SOPCollapseFallAt", now) end
		end
	end
	for _, plr in ipairs(Players:GetPlayers()) do pcall(check, plr.Character) end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then pcall(check, b) end end end
end

-- v407: where the sea surface is beside this pillar (a ray down onto the terrain water), else from the water %
local waterRay = RaycastParams.new()
waterRay.FilterType = Enum.RaycastFilterType.Include
waterRay.FilterDescendantsInstances = { Workspace.Terrain }
waterRay.IgnoreWater = false
local function seaY(e, top)
	local c = (top and top.Position) or e.home.Position
	local off = ((top and top.Size.X) or 40) * 0.5 + 8
	local from = Vector3.new(c.X + off, c.Y + 10, c.Z)
	local ok, hit = pcall(function() return Workspace:Raycast(from, Vector3.new(0, -300, 0), waterRay) end)
	if ok and hit and hit.Material == Enum.Material.Water then return hit.Position.Y end
	local pct = tonumber(Workspace:GetAttribute("SOPWaterPct")) or 50
	return -16 + 211 * pct / 100
end

-- v407: one-shot particle burst on an invisible anchored holder (Enabled for a moment: property changes replicate)
local function emitAt(pos, props, secs, life)
	local holder = Instance.new("Part")
	holder.Name = "SOPCollapseFX"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(30, 1, 30)
	holder.CFrame = CFrame.new(pos)
	local pe = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do pe[k] = v end
	pe.Parent = holder
	holder.Parent = Workspace
	task.delay(secs, function() pe.Enabled = false end)
	Debris:AddItem(holder, secs + life + 0.5)
end

local function burst(e, top)
	if not top then return end
	local c = top.Position
	-- rock + dust off the top
	pcall(emitAt, c + Vector3.new(0, top.Size.Y * 0.4, 0), {
		Texture = DUST_TEX, Rate = 180, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(14, 30),
		SpreadAngle = Vector2.new(70, 70), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 9) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(196, 170, 140), Color3.fromRGB(120, 105, 90)), Acceleration = Vector3.new(0, -25, 0),
		RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360), LightEmission = 0,
	}, 0.35, 1.4)
	-- splash at the water line where it goes in
	local y = seaY(e, top)
	pcall(emitAt, Vector3.new(c.X, y + 1, c.Z), {
		Texture = DROP_TEX, Rate = 220, Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(30, 55),
		SpreadAngle = Vector2.new(35, 35), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 1.2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(235, 250, 255)), Acceleration = Vector3.new(0, -60, 0),
		EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityParallel,
	}, 0.5, 1.2)
	pcall(emitAt, Vector3.new(c.X, y + 2, c.Z), {
		Texture = DUST_TEX, Rate = 90, Lifetime = NumberRange.new(1.0, 1.6), Speed = NumberRange.new(8, 18),
		SpreadAngle = Vector2.new(80, 80), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 8), NumberSequenceKeypoint.new(1, 18) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(240, 250, 255)), Acceleration = Vector3.new(0, 4, 0),
		EmissionDirection = Enum.NormalId.Top,
	}, 0.6, 1.6)
end

local function collapse(e, my)
	e.down = true
	e.model:SetAttribute("SOPCollapsing", true)
	local hl = Instance.new("Highlight")
	hl.Name = "SOPCollapseFlash"
	hl.FillColor = WARN_COLOR
	hl.OutlineColor = WARN_COLOR -- v407: neon orange rim too
	hl.FillTransparency = 0.2
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = e.model
	hl.Parent = e.model
	local top = topPart(e)
	local glow = nil
	if top then
		playAt(RUMBLE_ID, top, 1.4, 0.8)
		glow = Instance.new("PointLight") -- v407: the orange flash lights up the pillar top too
		glow.Name = "SOPCollapseGlow"
		glow.Color = WARN_COLOR
		glow.Range = 40
		glow.Brightness = 4
		glow.Parent = top
	end
	-- 1) telegraph: aggressive X/Z shake + flashing neon orange (WARN_TIME of un-frozen time)
	local t = 0
	while t < Pacing.WARN_TIME do
		local dt = RunService.Heartbeat:Wait()
		if token ~= my then if glow then glow:Destroy() end return end
		if not frozen() then
			t += dt
			local amp = 0.9 + 1.6 * (t / Pacing.WARN_TIME) -- v407: 0.9 -> 2.5 studs (was 0.35 -> 1)
			e.model:PivotTo(e.home * CFrame.new(rng:NextNumber(-amp, amp), 0, rng:NextNumber(-amp, amp))
				* CFrame.Angles(math.rad(rng:NextNumber(-1.2, 1.2)), 0, math.rad(rng:NextNumber(-1.2, 1.2))))
			local on = math.floor(t * 12) % 2 == 0 -- v407: hard on/off flash, 6 per second
			hl.FillTransparency = on and 0.05 or 0.65
			if glow then glow.Enabled = on end
		end
	end
	if glow then glow:Destroy() end
	if token ~= my then return end
	-- 2) crumble: collision off (whoever is on it drops), chunks + dust off the top, a splash at the water line, a boom, and it
	--    sinks fast (ease-in, a slight cartoon tilt)
	for part in pairs(e.cc) do if part.Parent then part.CanCollide = false end end -- v407
	markFallers(e, top) -- v407
	chunks(e)
	burst(e, top) -- v407
	if top then playAt(BOOM_ID, top, 1.0, 0.75) end
	local splash = SS:FindFirstChild("WaterSplash")
	if splash and top then local s = splash:Clone() s.Parent = top s:Play() Debris:AddItem(s, 3) end
	local tiltX, tiltZ = math.rad(rng:NextNumber(-7, 7)), math.rad(rng:NextNumber(-7, 7))
	t = 0
	while t < Pacing.SINK_TIME do
		local dt = RunService.Heartbeat:Wait()
		if token ~= my then return end
		if not frozen() then
			t = math.min(Pacing.SINK_TIME, t + dt)
			local k = t / Pacing.SINK_TIME
			local ease = k * k
			e.model:PivotTo(e.home * CFrame.new(0, -Pacing.SINK_DEPTH * ease, 0) * CFrame.Angles(tiltX * k, 0, tiltZ * k))
			hl.FillTransparency = 0.45 + 0.5 * k
		end
	end
	hl:Destroy()
	e.model:SetAttribute("SOPCollapsing", nil)
	e.model:SetAttribute("SOPCollapsed", true)
end

local function resetAll()
	token += 1
	if Workspace:GetAttribute("SOPCollapseProtected") ~= nil then Workspace:SetAttribute("SOPCollapseProtected", nil) end -- v407
	running = false
	Pacing.resetKeeper()
	for _, e in ipairs(pillars) do
		pcall(function()
			local hl = e.model:FindFirstChild("SOPCollapseFlash")
			if hl then hl:Destroy() end
			for _, d in ipairs(e.model:GetDescendants()) do if d.Name == "SOPCollapseGlow" then d:Destroy() end end -- v407
			for part, cc in pairs(e.cc) do if part.Parent then part.CanCollide = cc end end -- v407: solid again
			e.model:PivotTo(e.home)
			e.model:SetAttribute("SOPCollapsing", nil)
			e.model:SetAttribute("SOPCollapsed", nil)
			e.model:SetAttribute("SOPCollapseProtected", nil) -- v407
		end)
		e.down = false
		e.protected = nil
	end
end

local function waterPct() return tonumber(Workspace:GetAttribute("SOPWaterPct")) or 0 end
local function run(my)
	Pacing.pickProtected(pillars, rng) -- v407: this round's protected pair (neighbours)
	local names = {}
	for _, e in ipairs(pillars) do if e.protected then table.insert(names, e.name) e.model:SetAttribute("SOPCollapseProtected", true) end end
	Workspace:SetAttribute("SOPCollapseProtected", table.concat(names, ","))
	while token == my do
		local e = Pacing.pickPillar(pillars, rng, waterPct())
		if e then
			task.spawn(collapse, e, my)
			if not waitRun(Pacing.COLLAPSE_EVERY, my) then return end
		elseif Pacing.waitingProtected(pillars, waterPct()) then
			-- v407: only the protected pair is left: wait for 85% (frozen time doesn't count; the water waits too)
			if not waitRun(0.1, my) then return end
		else
			return
		end
	end
end

Workspace:GetAttributeChangedSignal("SOPWaterPct"):Connect(function()
	local pct = Workspace:GetAttribute("SOPWaterPct")
	if pct == nil then
		resetAll()
		return
	end
	if not running and tonumber(pct) and pct >= Pacing.COLLAPSE_AT then
		running = true
		task.spawn(run, token)
	end
end)

local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then
			if running or Workspace:GetAttribute("SOPWaterPct") ~= nil then Workspace:SetAttribute("SOPWaterPct", nil) end
			resetAll()
		end
	end)
end
