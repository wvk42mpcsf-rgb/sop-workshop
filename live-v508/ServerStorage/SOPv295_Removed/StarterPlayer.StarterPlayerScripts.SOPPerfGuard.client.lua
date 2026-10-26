-- SOPPerfGuard (v291 perf pass): keeps particles cheap on low-end phones. Client only, no gameplay.
-- Low mode = graphics quality 1-3, or Low Detail / Disable Visual Effects setting on, or (Automatic quality)
-- the frame rate stays under 35 fps. In low mode every ParticleEmitter's Rate is cut to 40% (max 60/s).
-- Normal mode restores the exact rate. No per-frame scans: emitters are tracked as they appear.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local MULT, CAP = 0.4, 60
local tracked = setmetatable({}, { __mode = "k" }) -- emitter -> {base=, wrote=}
local isLow = false
local writing = false

local function quality()
	local ok, q = pcall(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)
	return ok and q or 0
end
local function settingLow()
	return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true
end

local function setRate(e, v)
	writing = true
	e.Rate = v
	writing = false
end

local function shape(e)
	local t = tracked[e]
	if not t then return end
	if isLow then
		if t.wrote == nil then
			t.base = e.Rate
			local v = math.min(t.base * MULT, CAP)
			t.wrote = v
			setRate(e, v)
		end
	elseif t.wrote ~= nil then
		if e.Rate == t.wrote then setRate(e, t.base) end -- only restore if nobody changed it since
		t.wrote = nil
	end
end

local function track(e)
	if tracked[e] or not e:IsA("ParticleEmitter") then return end
	tracked[e] = { base = e.Rate }
	e:GetPropertyChangedSignal("Rate"):Connect(function()
		if writing then return end
		local t = tracked[e]
		if not t then return end
		t.wrote = nil -- another script set a new rate: take it as the new base
		if isLow then shape(e) end
	end)
	shape(e)
end

local function setLow(v)
	if v == isLow then return end
	isLow = v
	for e in pairs(tracked) do
		if e.Parent then shape(e) end
	end
end

for _, d in ipairs(Workspace:GetDescendants()) do track(d) end
Workspace.DescendantAdded:Connect(track)

-- frame-time check: count frames, decide every 2 s, with hysteresis
local frames, acc, slow, fast = 0, 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	frames += 1
	acc += dt
	if acc < 2 then return end
	local fps = frames / acc
	frames, acc = 0, 0
	local q = quality()
	if settingLow() or (q >= 1 and q <= 3) then
		setLow(true)
		return
	end
	if q == 0 then
		if fps < 35 then slow += 1; fast = 0 elseif fps > 50 then fast += 1; slow = 0 end
		if slow >= 2 then setLow(true) elseif fast >= 3 then setLow(false) end
	else
		setLow(false)
	end
end)
