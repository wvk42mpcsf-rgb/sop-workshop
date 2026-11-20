-- SeraphFlightServer (Nov 10 2026, assistant task deafae32): the server side of Seraph's flight v2 (switch RS.SeraphV2, default true).
-- Owns her flight METER (6 s full, drains 1/s while flying, refills 0.75/s starting 1 s after she stops; full again at every
-- round start / respawn), says yes or no to every take-off, ends a flight when the meter is empty / the round ends / she is
-- frozen, and mirrors the state on her character (attributes Flying, SeraphGlide) so every client draws her flight + glide.
-- The body itself is moved by her own client (StarterPlayerScripts.SeraphFlightV2): a server velocity on a player-owned
-- character is dropped by that client (Nov 10 real-client lesson). The arena's Ceiling + walls (CanCollide) stay the hard limit.
-- Switch off (RS.SeraphV2 = false): this script turns the old StarterCharacterScripts.Flight back on for the next spawn and
-- KitAbilityHandler goes back to the old 5 s button glide. Nothing else changes.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local Core = require(RS:WaitForChild("SeraphFlightCore"))

local switch = RS:FindFirstChild("SeraphV2")
if not switch then
	switch = Instance.new("BoolValue")
	switch.Name = "SeraphV2"
	switch.Value = true
	switch.Parent = RS
end
local function on() return switch.Value == true end

local remote = RS:FindFirstChild("SeraphFlightV2")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SeraphFlightV2"
	remote.Parent = RS
end

-- the old flight system: off while v2 is on (kept in place, untouched, as the rollback)
local function applyOldFlight()
	local scs = StarterPlayer:FindFirstChild("StarterCharacterScripts")
	local old = scs and scs:FindFirstChild("Flight")
	if not old then return end
	pcall(function() old.Enabled = not on() end)
	local srv = old:FindFirstChild("Scripts") and old.Scripts:FindFirstChild("Server")
	if srv then pcall(function() srv.Enabled = not on() end) end
end
applyOldFlight()

local S = {} -- [player] = { meter, flying, stopAt, startAt, lastMsg, msgN, msgT }
local function st(p)
	local s = S[p]
	if not s then
		s = { meter = Core.METER_MAX, flying = false, stopAt = -math.huge, startAt = 0, msgN = 0, msgT = 0, sent = -1 }
		S[p] = s
	end
	return s
end
local function isSeraph(p) return p:GetAttribute("CurrentKit") == "Seraph" end
local function charOf(p) return p.Character end
local function alive(c)
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end

local function why(p)
	if not on() then return "off" end
	if not isSeraph(p) then return "kit" end
	if p:GetAttribute("InRound") ~= true then return "lobby" end
	if p:GetAttribute("RoundFrozen") then return "frozen" end
	local c = charOf(p)
	if not alive(c) then return "dead" end
	if type(c:GetAttribute("ChronosStasis")) == "number" then return "time" end
	if (tonumber(c:GetAttribute("SOPTimeStopUntil")) or 0) > os.clock() then return "time" end
	if (tonumber(c:GetAttribute("SOPFrozenUntil")) or 0) > 0 then return "ice" end
	return nil
end

local function writeMeter(p, s)
	local v = math.floor(s.meter * 10 + 0.5) / 10
	if v ~= s.sent then
		s.sent = v
		p:SetAttribute("SeraphMeter", v)
	end
end

local function setFlying(p, s, f, reason)
	s.flying = f
	if f then s.startAt = os.clock() else s.stopAt = os.clock() end
	local c = charOf(p)
	if c then
		c:SetAttribute("Flying", f)
		if not f and reason then c:SetAttribute("SeraphStopReason", reason) end
	end
end

local function stop(p, reason, tell)
	local s = S[p]
	if not s or not s.flying then return end
	setFlying(p, s, false, reason)
	if tell then remote:FireClient(p, reason == "empty" and "empty" or "stop", reason) end
end

local function rate(s)
	local now = os.clock()
	if now - s.msgT > 1 then s.msgT, s.msgN = now, 0 end
	s.msgN += 1
	return s.msgN <= 12
end

remote.OnServerEvent:Connect(function(p, what, a)
	local s = st(p)
	if not rate(s) then return end
	if what == "start" then
		if s.flying then return end
		local w = why(p)
		if not w and s.meter < Core.START_MIN - 0.15 then w = "meter" end
		if w then
			remote:FireClient(p, "deny", w == "meter" and "Wings need a moment!" or "")
			return
		end
		setFlying(p, s, true)
	elseif what == "stop" then
		if s.flying then setFlying(p, s, false, type(a) == "string" and a:sub(1, 12) or "button") end
	elseif what == "glide" then
		local c = charOf(p)
		if c and isSeraph(p) and on() then c:SetAttribute("SeraphGlide", (a == true and p:GetAttribute("InRound") == true) or nil) end
	end
end)

-- the meter clock (10 Hz)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then return end
	local step = math.min(acc, 0.5)
	acc = 0
	for p, s in pairs(S) do
		if p.Parent ~= Players then S[p] = nil continue end
		if s.flying then
			local w = why(p)
			if w then stop(p, w, true)
			else
				s.meter = Core.meter(s.meter, step, true, 0)
				if s.meter <= 0 then s.meter = 0 stop(p, "empty", true) end
				-- a flight can never outlast a full meter (+ a little lag slack)
				if s.flying and os.clock() - s.startAt > Core.METER_MAX + 1.5 then stop(p, "empty", true) end
			end
		else
			local gc = charOf(p) -- TuneNov10b: no refill while she glides in the air (the client mirrors the glide on her character)
			s.meter = Core.meter(s.meter, step, false, os.clock() - s.stopAt, gc ~= nil and gc:GetAttribute("SeraphGlide") == true)
		end
		if isSeraph(p) then writeMeter(p, s) end
	end
end)

local function reset(p)
	local s = st(p)
	if s.flying then setFlying(p, s, false, "reset") end
	s.meter = Core.METER_MAX
	s.stopAt = -math.huge
	writeMeter(p, s)
end

local function hook(p)
	st(p)
	p.CharacterAdded:Connect(function(c)
		reset(p)
		local h = c:WaitForChild("Humanoid", 10)
		if h then h.Died:Connect(function() stop(p, "dead", true) local cc = charOf(p) if cc then cc:SetAttribute("SeraphGlide", nil) end end) end
	end)
	p:GetAttributeChangedSignal("InRound"):Connect(function()
		if p:GetAttribute("InRound") == true then reset(p)
		else
			stop(p, "round", true)
			local c = charOf(p) if c then c:SetAttribute("SeraphGlide", nil) end
		end
	end)
	p:GetAttributeChangedSignal("CurrentKit"):Connect(function()
		if not isSeraph(p) then
			stop(p, "kit", true)
			local c = charOf(p) if c then c:SetAttribute("SeraphGlide", nil) end
		end
		reset(p)
	end)
end
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerAdded:Connect(hook)
Players.PlayerRemoving:Connect(function(p) S[p] = nil end)

switch.Changed:Connect(function()
	applyOldFlight()
	if not on() then for p in pairs(S) do stop(p, "off", true) end end
end)

-- KitAbilityHandler hands the Seraph's UseKitAbility (the PC ability square) here: her client toggles, the meter decides
_G.SOPSeraphFlight = {
	on = on,
	toggle = function(p) remote:FireClient(p, "toggle") end,
	isFlying = function(p) local s = S[p] return s ~= nil and s.flying end,
	meter = function(p) local s = S[p] return s and s.meter or Core.METER_MAX end,
}
print("[SeraphFlightServer] Ready (v2 " .. (on() and "ON" or "OFF") .. ")")
