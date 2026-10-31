-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.SOPAfterFlood (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPAfterFlood (Tab, SOP Test v315, Oct 18 2026, overnight). CLIENT ONLY, LOOKS ONLY: a rainbow after the flood.
-- the owner asked for "good and innovative stuff". When a round ends and the flood drains back to the sea, a soft rainbow fades
-- in over the sea for ~25 s, then fades away. A calm, happy beat between the danger of the rise and the next round.
-- Built from 7 soft see-through Beams (no parts, no collision, nothing clickable) in workspace.SOPAfterFlood on this screen
-- only. No remotes, no sound, no gameplay. Off with Low Detail / Disable Visual Effects.
-- ROLLBACK: StarterPlayer.StarterPlayerScripts.SOPAfterFlood.Disabled = true.
-- v320 (Oct 18 2026): stands in front of the LOBBY view (where everyone is when it shows), not behind / under the lobby.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local CX, CZ = 200, 0
-- v320: the rainbow shows on "ResetToLobby", when everyone has just been put in the LOBBY (Workspace.LobbyHub: a see-through
-- platform at Y ~480 straight above the arena). v315 stood it 540 studs NE of the arena, 430 tall: from the lobby that was BEHIND
-- the spawn's view and BELOW the lobby floor (emulator: 0 of 111 arch points on the default lobby camera's screen). It now stands
-- in front of the lobby spawn's view, out over the open sea past the arena, a round arch whose top sits in the sky above the
-- leaderboards (~22 deg above the lobby eye line) and whose feet reach the sea at the edges of a normal screen.
local VIEW_DIST = 598    -- horizontal distance from the lobby spawn to the middle of the rainbow
local SPAN = 736         -- half the width of the outer (red) band at the sea = its height
local BAND = 14          -- width of one colour band (studs; about v315's look)
local DIST = 540         -- (v315 fallback placement, used only if the lobby spawn cannot be found)
local SHOW_S, FADE_IN, FADE_OUT = 26, 3, 5
local PEAK_ALPHA = 0.5   -- most solid it gets (Beam transparency); soft, never a solid stripe
local BANDS = {
	Color3.fromRGB(255, 92, 92), Color3.fromRGB(255, 168, 72), Color3.fromRGB(255, 232, 96), Color3.fromRGB(110, 226, 120),
	Color3.fromRGB(96, 186, 255), Color3.fromRGB(120, 120, 255), Color3.fromRGB(196, 120, 255),
}

local old = workspace:FindFirstChild("SOPAfterFlood")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPAfterFlood"
if not pcall(function() folder.Parent = workspace end) then folder.Parent = workspace.Terrain end
folder:SetAttribute("Shows", 0)

local function fxOff() return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true end

-- one invisible anchor holds the attachments (Beams need attachments in the world)
local anchor = Instance.new("Part")
anchor.Name = "RainbowAnchor"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanTouch = false
anchor.CanQuery = false
anchor.CastShadow = false
anchor.Transparency = 1
anchor.Size = Vector3.new(1, 1, 1)
anchor.CFrame = CFrame.new(CX, 0, CZ)
anchor.Parent = folder

-- where the rainbow stands (v320): straight ahead of the lobby spawn's look, VIEW_DIST out over the sea. Fallback (no spawn
-- found): the v315 spot, 540 studs north-east of the arena.
local rcx, rcz, sideX, sideZ = CX + math.cos(math.rad(35)) * DIST, CZ + math.sin(math.rad(35)) * DIST, -math.sin(math.rad(35)), math.cos(math.rad(35))
local span = 430
local band = 12
do
	local hub = workspace:FindFirstChild("LobbyHub")
	local sp = hub and hub:FindFirstChild("LobbySpawn")
	if sp and sp:IsA("BasePart") then
		local lv = sp.CFrame.LookVector
		local fx, fz = lv.X, lv.Z
		local m = math.sqrt(fx * fx + fz * fz)
		if m > 0.1 then
			fx, fz = fx / m, fz / m
			rcx, rcz = sp.Position.X + fx * VIEW_DIST, sp.Position.Z + fz * VIEW_DIST
			sideX, sideZ = -fz, fx -- across the view
			span, band = SPAN, BAND
		end
	end
end
folder:SetAttribute("Placement", (span == SPAN) and "lobby view" or "v315 fallback")
local beams = {}
for i, col in ipairs(BANDS) do
	local r = span - (i - 1) * band -- red outermost
	local cx, cz = rcx, rcz
	local a0 = Instance.new("Attachment")
	a0.Name = "Foot0_" .. i
	-- the attachment's X axis (its "Axis") points UP: the beam curves up out of each foot
	a0.CFrame = CFrame.fromMatrix(Vector3.new(cx + sideX * r - CX, -2, cz + sideZ * r - CZ), Vector3.new(0, 1, 0), Vector3.new(sideX, 0, sideZ)) -- (anchor sits at CX,0,CZ, unrotated)
	a0.Parent = anchor
	local a1 = Instance.new("Attachment")
	a1.Name = "Foot1_" .. i
	a1.CFrame = CFrame.fromMatrix(Vector3.new(cx - sideX * r - CX, -2, cz - sideZ * r - CZ), Vector3.new(0, -1, 0), Vector3.new(sideX, 0, sideZ))
	a1.Parent = anchor
	local b = Instance.new("Beam")
	b.Name = "Band" .. i
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.CurveSize0 = r * 1.33 -- a cubic curve this tall peaks at ~r: a round arch
	b.CurveSize1 = r * 1.33
	b.Width0 = band + 1
	b.Width1 = band + 1
	b.FaceCamera = true
	b.Segments = 40
	b.LightEmission = 0.35
	b.LightInfluence = 0
	b.Color = ColorSequence.new(col)
	b.Transparency = NumberSequence.new(1)
	b.Enabled = false
	b.Parent = anchor
	beams[i] = b
end

local function setAlpha(a) -- a: 0 = hidden .. 1 = full
	local t = 1 - (1 - PEAK_ALPHA) * math.clamp(a, 0, 1)
	-- the feet fade into the sea haze, the arch is clearest high up
	local seq = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, math.min(1, t + 0.25)), NumberSequenceKeypoint.new(0.5, t),
		NumberSequenceKeypoint.new(0.88, math.min(1, t + 0.25)), NumberSequenceKeypoint.new(1, 1),
	})
	for _, b in ipairs(beams) do b.Transparency = seq b.Enabled = a > 0.001 end
end
setAlpha(0)

local showAt, shows = nil, 0
local function show()
	if fxOff() then return end
	showAt = os.clock()
	shows += 1
	folder:SetAttribute("Shows", shows)
end
local function hide() showAt = nil setAlpha(0) end

task.spawn(function()
	local event = RS:WaitForChild("RoundUIEvent", 10)
	if not event then return end
	local floodThisRound = false
	event.OnClientEvent:Connect(function(action)
		if action == "WaterRising" or action == "SuddenDeath" then floodThisRound = true hide()
		elseif action == "RoundStart" then hide()
		elseif action == "ResetToLobby" then
			-- the flood drains: rainbow (only after a round that actually flooded, so it stays special)
			if floodThisRound then show() end
			floodThisRound = false
		end
	end)
end)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 1 / 20 then return end
	acc = 0
	if not showAt then return end
	if fxOff() then hide() return end
	local t = os.clock() - showAt
	local a
	if t < FADE_IN then a = t / FADE_IN
	elseif t < SHOW_S - FADE_OUT then a = 1
	elseif t < SHOW_S then a = (SHOW_S - t) / FADE_OUT
	else hide() return end
	setAlpha(a)
end)
