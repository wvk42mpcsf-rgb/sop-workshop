-- SOPFeelRound (StarterPlayerScripts, LocalScript) - assistant, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK ONLY.
-- What already exists and stays as it is: the 3 / 2 / 1 / GO! stamp-slam badges (CenterPopupV2) with the climbing beeps and
-- the GO! whistle (SOPAudio.round), the win sting + crowd + Victory track, KnockoffFX's win flash, the podium and the 3D
-- celebration particles, the collapse rumble/boom sounds (PillarCollapse, server) and the closing-pillars rumble.
-- This ADDS the camera/screen layer (listening only: RoundUIEvent's Countdown / Winner messages, the SOPCollapsing /
-- SOPCollapseFallAt attributes PillarCollapse already puts on the pillar models, Workspace.SOPCPT0 from ClosingPillars):
--  * 3, 2, 1: a small FOV punch + a soft white edge each number (growing); GO!: a big FOV kick-out, a gold edge burst and a
--    short shake.
--  * PILLAR COLLAPSE near you (within ~110 studs): a rumble shake when it starts shaking, scaled by distance, and a heavy
--    jolt + orange edge when the pillar under YOU crumbles.
--  * CLOSING PILLARS: a light rumble shake each time the pillars start sliding (in a round only).
--  * YOU WIN: a big confetti burst + a long confetti rain, two gold pop rings, a held gold edge glow and an FOV punch.
-- Nothing in RoundSystem / PillarCollapse / ClosingPillars / RoundUI is edited or read beyond those signals.
-- Settings: Camera Shake off / Reduced Motion = no shake/FOV; Disable Visual Effects = no confetti/edges. ROLLBACK: delete.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
if not player then return end
local F = require(RS:WaitForChild("SOPFeelCore", 20))

local function myPos()
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return r and r.Position
end

-- ===== countdown / win =====
local CD = { ["3"] = 1, ["2"] = 2, ["1"] = 3 }
local lastWin = 0
local function win()
	local now = os.clock()
	if now - lastWin < 5 then return end
	lastWin = now
	local cam = Workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local o = Vector2.new(vs.X / 2, vs.Y * 0.4)
	F.ring(o, F.GOLD, 420, 0.6)
	task.delay(0.12, function() F.ring(o, F.WHITE, 520, 0.7) end)
	F.edge(F.GOLD, 0.5, 1.2, 0.8)
	F.confetti(70, o, nil, { spread = 360, life = 1.5 })
	task.delay(0.3, function() F.confetti(60, nil, nil, { life = 1.6 }) end)
	task.delay(1.4, function() F.confetti(45, nil, nil, { life = 1.6 }) end)
	F.fov(6, 0.1, 0.9)
end
task.spawn(function()
	local ev = RS:WaitForChild("RoundUIEvent", 30)
	if not (ev and ev:IsA("RemoteEvent")) then return end
	ev.OnClientEvent:Connect(function(action, text)
		if action == "Countdown" then
			local n = CD[text]
			if n then
				F.fov(-1.5 - n * 0.8, 0.05, 0.3)
				F.edge(F.WHITE, 0.12 + n * 0.06, 0.45)
			elseif text == "GO!" then
				F.fov(7, 0.06, 0.6)
				F.edge(F.GOLD, 0.45, 0.7)
				F.shake(0.5, 0.25)
			end
		elseif action == "Winner" and type(text) == "string" then
			local me = player.Name
			if string.sub(text, 1, #me + 1) == me .. " " and string.find(text, "won the round", 1, true) then win() end
		end
	end)
end)

-- ===== pillar collapse rumble =====
local hooked = setmetatable({}, { __mode = "k" })
local lastRumble = 0
local function near(m, maxD)
	local p = myPos()
	if not p then return nil end
	local ok, piv = pcall(function() return m:GetPivot().Position end)
	if not ok then return nil end
	local d = Vector3.new(p.X - piv.X, 0, p.Z - piv.Z).Magnitude
	if d > maxD then return nil end
	return 1 - d / maxD
end
local function hookPillar(m)
	if hooked[m] or not m:IsA("Model") then return end
	hooked[m] = true
	m:GetAttributeChangedSignal("SOPCollapsing"):Connect(function()
		if m:GetAttribute("SOPCollapsing") ~= true or not F.inRound() then return end
		local k = near(m, 110)
		if not k then return end
		local now = os.clock()
		if now - lastRumble < 0.5 then return end
		lastRumble = now
		F.shake(0.3 + 0.7 * k, 0.6 + 0.6 * k)
	end)
end
task.spawn(function()
	local arena = Workspace:WaitForChild("Arena", 120)
	if not arena then return end
	for _, m in ipairs(arena:GetChildren()) do hookPillar(m) end
	arena.ChildAdded:Connect(hookPillar)
end)

-- the pillar you stand on crumbles under you (PillarCollapse marks your body SOPCollapseFallAt): a heavy jolt
local function hookChar(c)
	c:GetAttributeChangedSignal("SOPCollapseFallAt"):Connect(function()
		if c:GetAttribute("SOPCollapseFallAt") == nil then return end
		F.shake(1.2, 0.5)
		F.fov(-3, 0.05, 0.4)
		F.edge(Color3.fromRGB(255, 102, 0), 0.35, 0.6)
	end)
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end

-- ===== closing pillars =====
Workspace:GetAttributeChangedSignal("SOPCPT0"):Connect(function()
	if type(Workspace:GetAttribute("SOPCPT0")) ~= "number" or not F.inRound() then return end
	F.shake(0.3, 0.4)
end)
