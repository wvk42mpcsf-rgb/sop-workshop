-- PillarCollapse (Tab, Oct 22 2026, v404 ENDGAME PACING & DRAW FIX; the owner 11:06 AM directive, written with Poke):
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

local Pacing = require(SSS:WaitForChild("SuddenDeathPacing", 10))
local arena = Workspace:WaitForChild("Arena", 30)
if not arena then return end

local RUMBLE_ID = "rbxassetid://9118749929" -- SOPAudio.Rumble, already in the game
local BOOM_ID = "rbxassetid://9117982785"   -- SOPKitSoundDefs.Boom, already in the game
local WARN_COLOR = Color3.fromRGB(255, 120, 40)

local pillars = {}
for _, m in ipairs(arena:GetChildren()) do
	if m:IsA("Model") and Pacing.isOuter(m.Name) then
		table.insert(pillars, { name = m.Name, model = m, home = m:GetPivot(), down = false })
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

local function collapse(e, my)
	e.down = true
	e.model:SetAttribute("SOPCollapsing", true)
	local hl = Instance.new("Highlight")
	hl.Name = "SOPCollapseFlash"
	hl.FillColor = WARN_COLOR
	hl.OutlineColor = Color3.fromRGB(255, 230, 120)
	hl.FillTransparency = 0.45
	hl.OutlineTransparency = 0.2
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = e.model
	hl.Parent = e.model
	local top = topPart(e)
	if top then playAt(RUMBLE_ID, top, 1.2, 0.8) end
	-- 1) warning: shake + flashing orange (WARN_TIME of un-frozen time)
	local t = 0
	while t < Pacing.WARN_TIME do
		local dt = RunService.Heartbeat:Wait()
		if token ~= my then return end
		if not frozen() then
			t += dt
			local amp = 0.35 + 0.65 * (t / Pacing.WARN_TIME)
			e.model:PivotTo(e.home * CFrame.new(rng:NextNumber(-amp, amp), 0, rng:NextNumber(-amp, amp))
				* CFrame.Angles(math.rad(rng:NextNumber(-0.6, 0.6)), 0, math.rad(rng:NextNumber(-0.6, 0.6))))
			hl.FillTransparency = 0.25 + 0.4 * (0.5 + 0.5 * math.cos(t * math.pi * 8))
		end
	end
	if token ~= my then return end
	-- 2) it goes: chunks fly off the top, a boom, and it sinks (ease-in, a slight cartoon tilt)
	chunks(e)
	if top then playAt(BOOM_ID, top, 0.9, 0.75) end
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
	running = false
	Pacing.resetKeeper()
	for _, e in ipairs(pillars) do
		pcall(function()
			local hl = e.model:FindFirstChild("SOPCollapseFlash")
			if hl then hl:Destroy() end
			e.model:PivotTo(e.home)
			e.model:SetAttribute("SOPCollapsing", nil)
			e.model:SetAttribute("SOPCollapsed", nil)
		end)
		e.down = false
	end
end

local function run(my)
	while token == my do
		local e = Pacing.pickPillar(pillars, rng)
		if not e then return end
		task.spawn(collapse, e, my)
		if not waitRun(Pacing.COLLAPSE_EVERY, my) then return end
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
