-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.SOPPerfGuard (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPPerfGuard (v291 perf pass, rewritten v295): keeps particles cheap on low-end phones. Client only, no gameplay.
-- The ONE owner of particle-emitter Rate scaling on this client (v295: Settings > Particles Low used to scale the same
-- emitters on its own; now it is just one of the reasons for low mode here, and the two never stack).
-- Low mode = graphics quality 1-3, or Low Detail / Disable Visual Effects / Particles Low setting on, or (Automatic quality)
-- the frame rate stays under 35 fps. In low mode every ParticleEmitter's Rate is cut to 40% (max 60/s).
-- Normal mode restores the exact rate. No per-frame scans: emitters are tracked as they appear.
-- v295 fix (the owner's iPhone, v294: 119,830 "Maximum event re-entrancy depth exceeded for Object.RateChanged" errors at
-- line 48 in 30 min): the place runs Workspace.SignalBehavior = Deferred, so the Rate-changed handler ran AFTER the old
-- `writing` flag was already false, saw the guard's own write as "another script set a new rate", took the cut rate as
-- the new base and cut it again, forever (the rate fell toward 0 and every step threw). Now each emitter remembers the
-- exact value the guard wrote; a change to that value is our own echo and is ignored, so the base is only ever taken from
-- a value some OTHER script wrote. Works the same with Immediate or Deferred signals.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local MULT, CAP = 0.4, 60
local tracked = setmetatable({}, { __mode = "k" }) -- emitter -> { base = their own rate, wrote = the value we wrote or nil }
local perfLow = false -- quality / settings / frame rate say low
local isLow = false   -- perfLow or Settings > Particles Low

local function quality()
	local ok, q = pcall(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)
	return ok and q or 0
end
local function settingLow()
	return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true
end
local function particlesLow() return player:GetAttribute("ParticleQuality") == "Low" end

local function same(a, b) return math.abs(a - b) < 1e-3 end

-- put emitter e at the rate the current mode wants (writes only when the value really changes)
local function shape(e)
	local t = tracked[e]
	if not t then return end
	if isLow then
		local v = math.min(t.base * MULT, CAP)
		if t.wrote ~= nil and same(t.wrote, v) and same(e.Rate, v) then return end
		t.wrote = v
		if not same(e.Rate, v) then pcall(function() e.Rate = v end) end
	elseif t.wrote ~= nil then
		local w = t.wrote
		t.wrote = nil
		if same(e.Rate, w) then pcall(function() e.Rate = t.base end) end -- only restore if nobody changed it since
	end
end

local function onRate(e)
	local t = tracked[e]
	if not t then return end
	local r = e.Rate
	if t.wrote ~= nil and same(r, t.wrote) then return end -- our own write coming back (Deferred signals): ignore
	if not isLow and t.wrote == nil and same(r, t.base) then return end
	-- another script set a new rate: that is the new base
	t.base = r
	t.wrote = nil
	if isLow then shape(e) end
end

local function track(e)
	if tracked[e] or not e:IsA("ParticleEmitter") then return end
	tracked[e] = { base = e.Rate }
	e:GetPropertyChangedSignal("Rate"):Connect(function() onRate(e) end)
	shape(e)
end

local function refresh()
	local v = perfLow or particlesLow()
	if v == isLow then return end
	isLow = v
	for e in pairs(tracked) do
		if e.Parent then shape(e) end
	end
end
local function setPerfLow(v)
	if v == perfLow then return end
	perfLow = v
	refresh()
end

for _, d in ipairs(Workspace:GetDescendants()) do track(d) end
Workspace.DescendantAdded:Connect(track)
player:GetAttributeChangedSignal("ParticleQuality"):Connect(refresh)
refresh()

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
		setPerfLow(true)
		return
	end
	if q == 0 then
		if fps < 35 then slow += 1; fast = 0 elseif fps > 50 then fast += 1; slow = 0 end
		if slow >= 2 then setPerfLow(true) elseif fast >= 3 then setPerfLow(false) end
	else
		setPerfLow(false)
	end
end)
