-- PATCHED COPY (video-bug fixes, Dec 12 2026). Original: live-v1405 pack 32, StarterGui/SpectateGUI/SpectateController.client.lua
-- Apply on import over the live script. See overhaul/patches/video-bugs/FIXES.md

--!strict
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local screen = script.Parent
local main = screen:WaitForChild("Main", 5)
if not main then return end

local status = main:WaitForChild("Status", 5)
local targetLabel = main:WaitForChild("TargetName", 5)
local prevBtn = main:WaitForChild("PrevBtn", 5)
local nextBtn = main:WaitForChild("NextBtn", 5)
local exitBtn = main:WaitForChild("ExitBtn", 5)

local DUMMY_NAME_PATTERN = "^Dummy_"
local ARENA_MAX_Y = 300 -- Lobby is at Y=400, arena is at Y=143

local targets = {}
local spectatingIndex = 1
local currentTarget = nil
local spectating = false
local deathConnection = nil
local ancestryConnection = nil

-- Free camera control (right-click drag to look, WASD to move, Q/E up/down, scroll to zoom)
local camera = Workspace.CurrentCamera
local camYaw = 0
local camPitch = -0.35
local camDist = 20
local camFocus = Vector3.new(200, 140, 0) -- v300: the arena's centre until a fighter is found (was 0,0,0 = open sea)
local freeCamConnection = nil
local inputBeganConnection = nil
local inputChangedConnection = nil
local inputEndedConnection = nil
local focusReleasedConnection = nil
local textBoxFocusConnection = nil
local menuOpenedConnection = nil
local isDragging = false
local pressedKeys = {}
local camTouches = {} -- v295 (bug lab): fingers dragging the spectate view on a phone / tablet (it only read the mouse)
local pinchDist = nil -- v295 (bug lab): two-finger pinch zoom
local camMoveSpeed = 30

local function getTargetRoot(target)
	if not target or not target.character then return nil end
	return target.character:FindFirstChild("HumanoidRootPart")
		or target.character:FindFirstChild("Torso")
		or target.character:FindFirstChild("UpperTorso")
		or (target.character:IsA("Model") and target.character.PrimaryPart)
end

-- v(Nov 9 overnight): SMOOTH FOLLOW. The camera eases after the fighter you watch (tight, so a knockback still reads), glides over
-- to the next fighter when you switch (about half a second) instead of cutting, and the zoom eases too. Huge jumps still cut.
-- Reduced Motion: the old hard follow.
local smoothFocus: Vector3? = nil
local smoothDist = camDist
local glideKey: any = nil
local gliding = false
local function updateFreeCamera(dt)
	if not spectating then return end
	local cam = Workspace.CurrentCamera
	if not cam then return end
	dt = math.clamp(tonumber(dt) or 1 / 60, 0, 0.1)

	-- Stay locked onto the current spectate target.
	local root = currentTarget and getTargetRoot(currentTarget)
	if root then
		camFocus = root.Position + Vector3.new(0, 1.5, 0)
	elseif currentTarget and typeof(currentTarget.pos) == "Vector3" then
		-- v300: their body hasn't reached this device yet: look where the server says they are (the pillars are always loaded)
		camFocus = currentTarget.pos + Vector3.new(0, 1.5, 0)
	end

	local key = currentTarget and currentTarget.key
	if key ~= glideKey then glideKey = key gliding = smoothFocus ~= nil end
	local reduced = player:GetAttribute("ReducedMotion") == true
	if not smoothFocus or reduced or (camFocus - smoothFocus).Magnitude > 320 then
		smoothFocus = camFocus
		gliding = false
	else
		local rate = gliding and 5.5 or 16
		smoothFocus = smoothFocus:Lerp(camFocus, 1 - math.exp(-rate * dt))
		if gliding and (camFocus - smoothFocus).Magnitude < 1 then gliding = false end
	end
	if reduced then smoothDist = camDist else smoothDist = smoothDist + (camDist - smoothDist) * (1 - math.exp(-10 * dt)) end

	local yawCF = CFrame.Angles(0, camYaw, 0)
	local pitchCF = CFrame.Angles(camPitch, 0, 0)
	local offset = yawCF * pitchCF * Vector3.new(0, 0, smoothDist)
	cam.CameraType = Enum.CameraType.Custom
	cam.CFrame = CFrame.lookAt(smoothFocus + offset, smoothFocus)
end

local function cancelCameraInput()
 isDragging = false
 pressedKeys = {}
 camTouches = {}
 pinchDist = nil
end

local function stopFreeCamera()
	if freeCamConnection then
		freeCamConnection:Disconnect()
		freeCamConnection = nil
	end
	if inputBeganConnection then
		inputBeganConnection:Disconnect()
		inputBeganConnection = nil
	end
	if inputChangedConnection then
		inputChangedConnection:Disconnect()
		inputChangedConnection = nil
	end
	if inputEndedConnection then
		inputEndedConnection:Disconnect()
		inputEndedConnection = nil
	end
 if focusReleasedConnection then focusReleasedConnection:Disconnect() focusReleasedConnection = nil end
 if textBoxFocusConnection then textBoxFocusConnection:Disconnect() textBoxFocusConnection = nil end
 if menuOpenedConnection then menuOpenedConnection:Disconnect() menuOpenedConnection = nil end
 cancelCameraInput()
	smoothFocus = nil -- v(Nov 9): the next open starts on the fighter, no glide from the old spot
end

local function startFreeCamera()
	if freeCamConnection then return end

	local root = currentTarget and getTargetRoot(currentTarget)
	if root then
		camFocus = root.Position + Vector3.new(0, 1.5, 0)
	elseif currentTarget and typeof(currentTarget.pos) == "Vector3" then
		camFocus = currentTarget.pos + Vector3.new(0, 1.5, 0) -- v300
	end

	camera = Workspace.CurrentCamera
	if not camera then return end

	camera.CameraType = Enum.CameraType.Custom
	freeCamConnection = RunService.RenderStepped:Connect(updateFreeCamera)

	inputBeganConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then return end
		if input.UserInputType == Enum.UserInputType.Touch then
			-- v295 (bug lab): a finger on the world (not on a button / the thumbstick) turns the spectate camera
			if not gameProcessed then camTouches[input] = true pinchDist = nil end
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			isDragging = true
		elseif input.KeyCode == Enum.KeyCode.Left then
			camYaw = camYaw + math.rad(10)
		elseif input.KeyCode == Enum.KeyCode.Right then
			camYaw = camYaw - math.rad(10)
		elseif input.KeyCode == Enum.KeyCode.Up then
			camPitch = math.clamp(camPitch + math.rad(10), -1.35, 1.35)
		elseif input.KeyCode == Enum.KeyCode.Down then
			camPitch = math.clamp(camPitch - math.rad(10), -1.35, 1.35)
		end
	end)

	inputChangedConnection = UserInputService.InputChanged:Connect(function(input, gameProcessed)
        if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then cancelCameraInput() return end
		if input.UserInputType == Enum.UserInputType.Touch and camTouches[input] then
			-- v295 (bug lab): one finger drags the view round the player you watch, two fingers pinch to zoom (phones had no way to
			-- move it: this camera is re-placed every frame from camYaw/camPitch/camDist, which only the mouse and arrow keys changed)
			local fingers = {}
			for t in pairs(camTouches) do table.insert(fingers, t) end
			if #fingers == 1 then
				camYaw = camYaw - math.rad(input.Delta.X) * 0.4
				camPitch = math.clamp(camPitch - math.rad(input.Delta.Y) * 0.4, -1.35, 1.35)
			elseif #fingers == 2 then
				local d = (fingers[1].Position - fingers[2].Position).Magnitude
				if pinchDist and d > 1 then camDist = math.clamp(camDist * pinchDist / d, 4, 120) end
				pinchDist = d
			end
		elseif input.UserInputType == Enum.UserInputType.MouseMovement and isDragging then
			camYaw = camYaw - math.rad(input.Delta.X) * 0.4
			camPitch = math.clamp(camPitch - math.rad(input.Delta.Y) * 0.4, -1.35, 1.35)
		elseif input.UserInputType == Enum.UserInputType.MouseWheel and not gameProcessed then
			-- v407 (bug: the wheel did nothing): Roblox sends the mouse wheel as InputChanged, never InputBegan (it was read there)
			camDist = math.clamp(camDist - input.Position.Z * 4, 4, 120)
		end
	end)

 -- A release outside the app may never arrive. A later mouse move must not continue that hold.
 focusReleasedConnection = UserInputService.WindowFocusReleased:Connect(cancelCameraInput)
 textBoxFocusConnection = UserInputService.TextBoxFocused:Connect(cancelCameraInput)
 menuOpenedConnection = GuiService.MenuOpened:Connect(cancelCameraInput)
	inputEndedConnection = UserInputService.InputEnded:Connect(function(input, gameProcessed)
		if input.UserInputType == Enum.UserInputType.Touch then camTouches[input] = nil pinchDist = nil end -- v295 (bug lab)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			isDragging = false
		end
	end)
end

local function getRootPart(model: Instance?)
	if not model then return nil end
	return model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or (model:IsA("Model") and model.PrimaryPart)
end

local function isAliveModel(model)
	if not model or not model.Parent then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	local root = getRootPart(model)
	if not root or not root:IsA("BasePart") then return false end
	-- Must be in the arena area (below lobby)
	if root.Position.Y > ARENA_MAX_Y or root.Position.Y < -10 then return false end
	return true
end

local function getDummyCandidates()
	local candidates = Workspace:GetChildren()
	local dummyFolder = Workspace:FindFirstChild("Dummies")
	if dummyFolder then
		local children = dummyFolder:GetChildren()
		if #children > 0 then candidates = children end
	end
	local botsFolder = Workspace:FindFirstChild("Bots")
	if botsFolder then
		local children = botsFolder:GetChildren()
		for _, child in ipairs(children) do
			table.insert(candidates, child)
		end
	end
	return candidates
end

-- v296 (Tab): phones stream the map (Workspace.StreamingEnabled, MinRadius 64, Opportunistic stream-out). Spectating from the
-- lobby (~340 studs above the arena) the arena, its pillars and the fighters could be streamed out on a phone, so the panel said
-- "NO PLAYERS IN ARENA" while a round was on, or the camera showed an empty sea. Ask the server to stream the arena to us when the
-- panel opens / finds nobody, and keep the watched fighter's surroundings streamed in. Throttled, never blocks, all pcall'd.
local ARENA_CENTER = Vector3.new(200, 130, 0) -- Workspace.Arena.MiddlePillar (the arena's centre; pillars sit ~170 studs around it)
local STREAM_GAP = 2 -- s between stream requests
local streamBusy, lastStreamAt = false, -1e9
local function streamAround(pos: Vector3, after: (() -> ())?)
	if not Workspace.StreamingEnabled or typeof(pos) ~= "Vector3" then return false end
	if streamBusy or os.clock() - lastStreamAt < STREAM_GAP then return false end
	streamBusy, lastStreamAt = true, os.clock()
	task.spawn(function()
		pcall(function() player:RequestStreamAroundAsync(pos, 3) end)
		streamBusy = false
		if after then pcall(after) end
	end)
	return true
end

-- v299 (real client: Spectate from the lobby showed one frame of the fighter, then only empty sea). Streaming keeps the map
-- around YOUR body (in the lobby), and Opportunistic stream-out dropped the arena again right after each short
-- RequestStreamAroundAsync. Now the server streams around the fighter you watch (ServerScriptService.SpectateFocus sets
-- player.ReplicationFocus to their HumanoidRootPart) until you stop watching; nil = back to your own body.
local RS299 = game:GetService("ReplicatedStorage")
local focusEv: RemoteEvent? = nil
local focusSent: any = nil
local focusSentOnce = false
local focusGeneration = 0
local function sendFocus(model: any) -- a body, fighter key, or nil to stop
	if focusSentOnce and focusSent == model then return end
	if not focusEv then
		local e = RS299:FindFirstChild("SpectateFocusEvent")
		if e and e:IsA("RemoteEvent") then focusEv = e end
	end
	if not focusEv then return end
	focusSent, focusSentOnce = model, true
	focusGeneration += 1
	local generation = focusGeneration
	pcall(function() (focusEv :: RemoteEvent):FireServer(model) end)
	-- A rapid switch can reach the server inside its unchanged rate limit. The cache records
	-- our desired target, not an acknowledgement. Retry only this selection, twice at most.
	-- Stop, a newer selection, a closed panel or removal cancels these pending retries.
	if model ~= nil then
		for _, delaySeconds in ipairs({ 0.2, 0.6 }) do
			task.delay(delaySeconds, function()
				if generation ~= focusGeneration or not spectating or not screen.Enabled or not script.Parent then return end
				pcall(function() (focusEv :: RemoteEvent):FireServer(model) end)
			end)
		end
	end
end

local function localAliveTargets()
	local list = {}

	-- Real players currently fighting in the arena
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			local char = plr.Character
			if isAliveModel(char) then
				table.insert(list, {
					name = plr.DisplayName or plr.Name,
					character = char,
					isPlayer = true,
					player = plr,
					key = "P" .. plr.UserId, -- v300
				})
			end
		end
	end

	-- Dummy NPCs and smart bots in Arena
	local myChar = player.Character
	for _, model in ipairs(getDummyCandidates()) do
		if model:IsA("Model")
			and model ~= myChar
			and (model:GetAttribute("IsBot") or model.Name:match(DUMMY_NAME_PATTERN) or model.Name:lower():find("dummy"))
			and isAliveModel(model)
			and not Players:GetPlayerFromCharacter(model) then
			local cleanName
			if model:GetAttribute("IsBot") then
				cleanName = model:GetAttribute("BotDisplayName") or model:GetAttribute("BotName") or model.Name -- v63: shown like a player's display name
			else
				cleanName = model.Name:gsub("^Dummy_", "Dummy ")
			end
			table.insert(list, {
				name = cleanName,
				character = model,
				isPlayer = false,
				player = nil,
				key = "B" .. model.Name, -- v300
			})
		end
	end

	table.sort(list, function(a, b) return tostring(a.name) < tostring(b.name) end)
	return list
end

-- v300 (real-client retest of v299: still empty sea, the arrows stuck on "1/11"). The list the arrows walk now comes from the
-- SERVER (ServerScriptService.SpectateFocus publishes ReplicatedStorage.SpectateFocusEvent's "Alive" attribute: key, name,
-- position per living fighter), so it is the same on every device, whether or not a body has reached this one yet. A target
-- whose body isn't here yet still counts: the camera looks at where the server says they are, the server streams around them
-- (we send the KEY, not the body: a body this device doesn't have can't be sent), and every second we look for the body again.
-- No list from the server (older server) -> the old local scan.
local function resolveKey(key: string?)
	if type(key) ~= "string" or #key < 2 then return nil end
	local kind, rest = string.sub(key, 1, 1), string.sub(key, 2)
	if kind == "P" then
		local uid = tonumber(rest)
		local plr = uid and Players:GetPlayerByUserId(uid)
		return plr and plr.Character or nil, plr
	elseif kind == "B" then
		local bots = Workspace:FindFirstChild("Bots")
		local m = bots and bots:FindFirstChild(rest)
		if not m then
			local dummies = Workspace:FindFirstChild("Dummies")
			m = dummies and dummies:FindFirstChild(rest)
		end
		return m, nil
	end
	return nil
end

local function serverAliveTargets()
	local ev = RS299:FindFirstChild("SpectateFocusEvent")
	local raw = ev and ev:GetAttribute("Alive")
	if type(raw) ~= "string" then return nil end
	local list = {}
	local me = "P" .. tostring(player.UserId)
	for _, line in ipairs(string.split(raw, "\n")) do
		local f = string.split(line, "\t")
		local key, name, pos = f[1], f[2], f[3]
		if key and key ~= "" and key ~= me then
			local v: Vector3? = nil
			if pos then
				local xyz = string.split(pos, ",")
				local x, y, z = tonumber(xyz[1]), tonumber(xyz[2]), tonumber(xyz[3])
				if x and y and z then v = Vector3.new(x, y, z) end
			end
			local model, plr = resolveKey(key)
			if model and model == player.Character then model = nil end
			local dead = false
			if model then
				local hum = model:FindFirstChildOfClass("Humanoid")
				dead = hum ~= nil and hum.Health <= 0 -- already dead here, the server's list is up to 0.5 s behind
			end
			if not dead then table.insert(list, {
				name = (name and name ~= "") and name or key,
				character = model,
				isPlayer = string.sub(key, 1, 1) == "P",
				player = plr,
				key = key,
				pos = v,
				server = true,
			}) end
		end
	end
	return list
end

local function getAliveTargets()
	local ok, list = pcall(serverAliveTargets)
	if ok and list then return list end
	return localAliveTargets()
end

-- a target is ready to watch when its body is here and alive (else: still loading)
local function targetReady(t)
	return t ~= nil and t.character ~= nil and isAliveModel(t.character)
end
local function refreshTargetBody(t)
	if not t or not t.key then return end
	if t.character and t.character.Parent then return end
	local m = resolveKey(t.key)
	if m and m ~= player.Character then t.character = m end
end

-- v302 (real client, v301 retest: once the panel read "SPECTATING (1/4)" with no name under it): a target whose name is
-- missing or blank shows the player's display name, else the body's own name, else "Fighter <n>".
local function v302Name(t): string
	local nm = t and t.name
	if type(nm) == "string" and string.match(nm, "%S") then return nm end
	local plr = t and t.player
	if plr and type(plr.DisplayName) == "string" and string.match(plr.DisplayName, "%S") then return plr.DisplayName end
	local ch = t and t.character
	if ch then
		local bn = ch:GetAttribute("BotDisplayName") or ch:GetAttribute("BotName") or ch.Name
		if type(bn) == "string" and string.match(bn, "%S") then return bn end
	end
	return "Fighter " .. tostring(spectatingIndex)
end

local function updateTargetLabel()
	main:SetAttribute("TargetKey", currentTarget and currentTarget.key or nil) -- v(Nov 9): SpectateSkinV2 shows their blessing
	if #targets > 0 then spectatingIndex = math.clamp(spectatingIndex, 1, #targets) end -- video-bug Dec 12 (real client: the counter read "SPECTATING (7/5)"): the target list shrinks while the watched fighter stays alive, so the index could pass the count; clamp it before the label builds
	if currentTarget and currentTarget.character and isAliveModel(currentTarget.character) then
		targetLabel.Text = v302Name(currentTarget)
		status.Text = "SPECTATING (" .. spectatingIndex .. "/" .. #targets .. ")"
	elseif currentTarget and currentTarget.server then
		-- v300: on the server's list, body still on its way to this device
		targetLabel.Text = v302Name(currentTarget)
		status.Text = "LOADING (" .. spectatingIndex .. "/" .. #targets .. ")"
	else
		targetLabel.Text = "No Active Fighters"
		status.Text = "LOOKING FOR MATCH..."
	end
end

local function resetCamera()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local subject: Instance? = nil
	if player.Character then
		subject = player.Character:FindFirstChildOfClass("Humanoid") or player.Character
	else
		subject = player
	end
	camera.CameraSubject = subject
	camera.CameraType = Enum.CameraType.Custom
end

-- v300: the camera's subject is the watched fighter while their body is here (Roblox's camera follows them too, so the view
-- can never be left on an empty spot); resetCamera puts your own body back.
local function subjectTarget(t)
	local cam = Workspace.CurrentCamera
	if not cam or not t or not t.character then return end
	local hum = t.character:FindFirstChildOfClass("Humanoid")
	if hum and cam.CameraSubject ~= hum then pcall(function() cam.CameraSubject = hum end) end
end

local targetGeneration = 0
local function unwatchTarget()
	targetGeneration += 1
	if deathConnection then
		deathConnection:Disconnect()
		deathConnection = nil
	end
	if ancestryConnection then
		ancestryConnection:Disconnect()
		ancestryConnection = nil
	end
end

local setTargetByIndex

local function stopSpectating()
	main:SetAttribute("FollowAction", false)
	spectating = false
	sendFocus(nil) -- v299
	stopFreeCamera()
	unwatchTarget()
	currentTarget = nil
	targets = {}
	spectatingIndex = 1
	status.Text = "SPECTATE"
	main:SetAttribute("TargetKey", nil)
	targetLabel.Text = "—"
	resetCamera()
end

local function focusTarget()
	if not spectating then return end
	refreshTargetBody(currentTarget) -- v300
	if currentTarget and currentTarget.server and not targetReady(currentTarget) then
		-- v300: listed by the server, body not here yet: aim at their spot, ask for it, look again every second
		startFreeCamera()
		updateTargetLabel()
		if currentTarget.pos then streamAround(currentTarget.pos) end
		return
	end
	if not (currentTarget and currentTarget.character and isAliveModel(currentTarget.character)) then
		targets = getAliveTargets()
		if #targets == 0 then
			stopSpectating()
			status.Text = "NO PLAYERS IN ARENA"
			targetLabel.Text = "Waiting for round..."
			return
		end
		setTargetByIndex(spectatingIndex)
		return
	end

	startFreeCamera()
	subjectTarget(currentTarget) -- v300
	updateTargetLabel()
end

local function watchTarget(target)
	unwatchTarget()
	if not target or not target.character then return end
	local hum = target.character:FindFirstChildOfClass("Humanoid")
	if hum then
		deathConnection = hum.Died:Connect(function()
			unwatchTarget()
			local myGeneration = targetGeneration
			status.Text = "TARGET ELIMINATED — SWITCHING..."
			task.wait(0.7)
			-- v271: the panel may have been closed during the wait; don't re-target (re-hook a target, reset the camera) then.
			if not spectating or not screen.Enabled or myGeneration ~= targetGeneration then return end
			targets = getAliveTargets()
			if #targets == 0 then
				stopSpectating()
				status.Text = "NO PLAYERS IN ARENA"
				targetLabel.Text = "Waiting for round..."
			else
				spectatingIndex = math.clamp(spectatingIndex, 1, #targets)
				setTargetByIndex(spectatingIndex)
			end
		end)
	end
	ancestryConnection = target.character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			unwatchTarget()
			local myGeneration = targetGeneration
			task.wait(0.2)
			-- v271: the panel may have been closed during the wait; don't re-target (re-hook a target, reset the camera) then.
			if not spectating or not screen.Enabled or myGeneration ~= targetGeneration then return end
			targets = getAliveTargets()
			if #targets == 0 then
				stopSpectating()
				status.Text = "NO PLAYERS IN ARENA"
				targetLabel.Text = "Waiting for round..."
			else
				setTargetByIndex(spectatingIndex)
			end
		end
	end)
end

setTargetByIndex = function(idx)
	if #targets == 0 then
		stopSpectating()
		return
	end
	if idx < 1 then idx = #targets end
	if idx > #targets then idx = 1 end
	spectatingIndex = idx
	currentTarget = targets[spectatingIndex]
	focusTarget()
	watchTarget(currentTarget)
	-- v299: stream around the watched fighter (focusTarget may have stopped spectating: then it already sent nil)
	-- v300: the body when it's here, else its key (a body this device doesn't have can't be sent)
	if spectating and currentTarget then
		if targetReady(currentTarget) then sendFocus(currentTarget.character)
		elseif currentTarget.key then sendFocus(currentTarget.key) end
	end
end

local function refreshAndStart()
	targets = getAliveTargets()
	if #targets == 0 then
		spectating = true
		status.Text = "NO PLAYERS IN ARENA"
		targetLabel.Text = "Waiting for round..."
		resetCamera()
		-- v296: on a streaming phone the arena may just not be loaded here yet: load it, then look again
		local asked = streamAround(ARENA_CENTER, function()
			if not spectating or not screen.Enabled then return end
			if currentTarget and currentTarget.character and isAliveModel(currentTarget.character) then return end
			local list = getAliveTargets()
			if #list > 0 then
				targets = list
				setTargetByIndex(1)
			else
				status.Text = "NO PLAYERS IN ARENA"
			end
		end)
		if asked and streamBusy then status.Text = "LOADING ARENA..." end
		return
	end

	spectating = true
	setTargetByIndex(1)
end

-- Nov12: optional nearby-encounter selector. No camera owner or new server data.
local lastDirectorSwitch = -math.huge
local function chooseAction(entries, currentKey)
 local best, bestScore, currentScore = nil, math.huge, math.huge
 for i, a in ipairs(entries) do
  if a.ready and a.pos then
   local nearest = math.huge
   for j, b in ipairs(entries) do
    if i ~= j and b.ready and b.pos then nearest = math.min(nearest, (a.pos - b.pos).Magnitude) end
   end
   if a.key == currentKey then currentScore = nearest end
   if nearest < bestScore then best, bestScore = i, nearest end
  end
 end
 -- No isolated targets or repeated switches between the same two fighters.
 if not best or bestScore > 100 or currentScore <= bestScore + 16 then return nil end
 return best
end
local function directAction()
 if main:GetAttribute("FollowAction") ~= true or not screen.Enabled or not main.Visible or not spectating or player:GetAttribute("InRound") == true then return end
 local gap = player:GetAttribute("ReducedMotion") == true and 12 or 8
 if os.clock() - lastDirectorSwitch < gap then return end
 local list, entries = getAliveTargets(), {}
 for i, t in ipairs(list) do
  local root = getTargetRoot(t)
  entries[i] = {key=t.key, ready=targetReady(t), pos=root and root.Position or nil}
 end
 local index = chooseAction(entries, currentTarget and currentTarget.key)
 if index then targets = list lastDirectorSwitch = os.clock() setTargetByIndex(index) end
end

-- v412 (Tab, Oct 22 2026 — the owner 5:16 PM "ok fix it", sweep bug 1): the spectate camera keeps Roblox's own camera running
-- underneath (CameraType Custom, lines 69/109), and that camera ALSO read the mouse wheel. So scrolling to zoom the spectate view
-- zoomed your own camera too, and the next round you started in first person. While the panel is open your own zoom is now held
-- where it was (CameraMin/MaxZoomDistance pinned to it), and the exact old limits come back when it closes. The spectate zoom
-- itself (camDist above) is untouched.
local DEFAULT_ZOOM = 12.5 -- Roblox's starting zoom; used only if your zoom can't be read when the panel opens (e.g. a kill cam owns the camera)
local zoomLock = nil -- { min, max, at } while the panel is open
local function near(a, b) return math.abs(a - b) < 1e-3 end -- these properties are 32-bit floats in Roblox (see v410)
local function readZoom(): number?
	local cam = Workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Custom then return nil end
	local d = (cam.CFrame.Position - cam.Focus.Position).Magnitude
	if d ~= d or d > 1000 then return nil end
	return d
end
local function lockZoom()
	if zoomLock then return end
	local mn, mx = player.CameraMinZoomDistance, player.CameraMaxZoomDistance
	local at = math.clamp(readZoom() or DEFAULT_ZOOM, mn, mx)
	zoomLock = { min = mn, max = mx, at = at }
	pcall(function()
		player.CameraMaxZoomDistance = at -- max first (at >= min), then min (at <= the new max)
		player.CameraMinZoomDistance = at
	end)
end
local function unlockZoom()
	local z = zoomLock
	if not z then return end
	zoomLock = nil
	pcall(function()
		-- put back the exact old limits, unless something else changed them while the panel was open
		if near(player.CameraMaxZoomDistance, z.at) then player.CameraMaxZoomDistance = z.max end
		if near(player.CameraMinZoomDistance, z.at) then player.CameraMinZoomDistance = z.min end
	end)
end

screen:GetPropertyChangedSignal("Enabled"):Connect(function()
	-- v277: you are a fighter in this round (placed on a pillar): spectating someone else is never right, it shuts.
	if screen.Enabled and player:GetAttribute("InRound") == true then screen.Enabled = false return end
	if screen.Enabled then
		lockZoom() -- v412: before the camera leaves your body
		refreshAndStart()
	else
		stopSpectating()
		unlockZoom() -- v412: after the camera is back on your body
	end
end)

-- v300: the arrows walk the (server's) alive list from the fighter you are watching now, loaded or not
local function stepTarget(d)
	main:SetAttribute("FollowAction", false)
	if not screen.Enabled then return end
	if player:GetAttribute("InRound") == true then return end
	local curKey = currentTarget and currentTarget.key
	targets = getAliveTargets()
	if #targets == 0 then
		stopSpectating()
		status.Text = "NO PLAYERS IN ARENA"
		targetLabel.Text = "Waiting for round..."
		return
	end
	local idx = spectatingIndex
	if curKey then
		for i, t in ipairs(targets) do if t.key == curKey then idx = i break end end
	end
	spectating = true
	setTargetByIndex(idx + d)
end

prevBtn.MouseButton1Click:Connect(function() stepTarget(-1) end)

nextBtn.MouseButton1Click:Connect(function() stepTarget(1) end)

exitBtn.MouseButton1Click:Connect(function()
	screen.Enabled = false
end)

-- Reset spectate if local player is teleported/respawned for a new round
player.CharacterAdded:Connect(function()
	if not player:GetAttribute("AFKMode") and screen.Enabled then
		screen.Enabled = false
	end
end)

-- v277 (Tab): a player watching Spectate in the lobby who gets picked for the next round is put on a pillar WITHOUT a new
-- character (only kit morphs respawn), so the CharacterAdded close above never ran. The camera stayed locked on the
-- other fighter through the 3-2-1 countdown and the first second after GO! (until RoundStart closed the lobby panels),
-- and the open panel's 1 s look-again loop even locked onto the new round's fighters. Close it the moment you're InRound.
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") == true and screen.Enabled then
		screen.Enabled = false
	end
end)

-- AFK no longer auto-opens spectate. The player can open it manually.

-- Removed auto-open on RoundStart for AFK players.

-- v80 (Tab): when the last fighter went out, spectate said "Waiting for round..." and stayed on it: nothing picked the next
-- round's fighters up until you pressed a side arrow. While the panel is open with nobody to watch, look again every second.
-- v300: every second, keep the target honest: follow the server's list (their spot, the body arriving, them dying), never jump
-- back to fighter 1 just because a body is still loading (v299 did: the old "nobody to watch" check below reset the arrows).
local function tick1()
	if not screen.Enabled then return end
	if spectating and currentTarget and currentTarget.server then
		local list = getAliveTargets()
		local found = nil
		for i, t in ipairs(list) do
			if t.key == currentTarget.key then found = i break end
		end
		if found then
			local fresh = list[found]
			targets = list
			spectatingIndex = found
			currentTarget.pos = fresh.pos or currentTarget.pos
			currentTarget.name = fresh.name or currentTarget.name
			local wasReady = targetReady(currentTarget)
			if not wasReady then
				refreshTargetBody(currentTarget)
				if fresh.character then currentTarget.character = fresh.character end
			end
			if targetReady(currentTarget) then
				if not wasReady or not deathConnection then
					watchTarget(currentTarget)
					sendFocus(currentTarget.character)
				end
				startFreeCamera()
				subjectTarget(currentTarget)
				local root = getTargetRoot(currentTarget)
				if root then streamAround(root.Position) end
			elseif currentTarget.pos then
				streamAround(currentTarget.pos)
			end
			updateTargetLabel()
		elseif #list > 0 then
			targets = list
			setTargetByIndex(math.clamp(spectatingIndex, 1, #list))
		else
			stopSpectating()
			spectating = true -- keep looking (same as the panel opening with nobody in the arena)
			status.Text = "NO PLAYERS IN ARENA"
			targetLabel.Text = "Waiting for round..."
			streamAround(ARENA_CENTER)
		end
		return
	end
	if not (currentTarget and currentTarget.character and isAliveModel(currentTarget.character)) then
		local list = getAliveTargets()
		if #list > 0 then
			targets = list
			spectating = true
			setTargetByIndex(1)
		else
			streamAround(ARENA_CENTER) -- v296: nobody found: keep asking for the arena (a round may start any moment)
		end
	elseif spectating then
		-- v296: keep the watched fighter and the pillars around them streamed in (the camera is far from your own body)
		local root = currentTarget and getTargetRoot(currentTarget)
		if root then streamAround(root.Position) end
	end
end

task.spawn(function()
	while true do
		task.wait(1)
		local ok, err = pcall(function() tick1() directAction() end)
		if not ok then warn("[Spectate] " .. tostring(err)) end
	end
end)

-- v(Nov 9 overnight): Q / E (gamepad L1 / R1) flip targets too; SpectateSkinV2 asks through Main's "V2Step" attribute.
main:GetAttributeChangedSignal("V2Step"):Connect(function()
	local d = main:GetAttribute("V2Step")
	if d == 1 or d == -1 then
		main:SetAttribute("V2Step", 0)
		stepTarget(d)
	end
end)

-- Above the spectate card. Match its visual hierarchy without changing the follow mode or controls.
main:SetAttribute("FollowAction", false)
local actionButton = Instance.new("TextButton")
actionButton.Name = "FollowActionButton"
actionButton.AnchorPoint = Vector2.new(0.5, 1)
actionButton.Position = UDim2.new(0.5, 0, 0, -28)
actionButton.Size = UDim2.fromOffset(250, 44)
actionButton.Visible = false
actionButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
actionButton.TextColor3 = Color3.fromRGB(30, 42, 74)
actionButton.Font = Enum.Font.FredokaOne
actionButton.TextSize = 17
actionButton.ZIndex = 12
actionButton.Parent = screen
local actionCorner = Instance.new("UICorner") actionCorner.CornerRadius = UDim.new(0, 16) actionCorner.Parent = actionButton
local actionStroke = Instance.new("UIStroke") actionStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border actionStroke.Color = Color3.fromRGB(21, 19, 31) actionStroke.Thickness = 4 actionStroke.Parent = actionButton
-- Batch 163 (v1391): navy drop shadow, same as the batch-51 bar (V2Shadow #0E1722, 0.82, +6px); positioned with the button every Heartbeat.
local actionShadow = Instance.new("Frame")
actionShadow.Name = "FollowActionShadow"
actionShadow.AnchorPoint = Vector2.new(0.5, 1)
actionShadow.Position = UDim2.new(0.5, 0, 0, -28)
actionShadow.Size = UDim2.fromOffset(250, 44)
actionShadow.Visible = false
actionShadow.BackgroundColor3 = Color3.fromRGB(14, 23, 34)
actionShadow.BackgroundTransparency = 0.82
actionShadow.BorderSizePixel = 0
actionShadow.ZIndex = 11
actionShadow.Parent = screen
local actionShadowCorner = Instance.new("UICorner") actionShadowCorner.CornerRadius = UDim.new(0, 16) actionShadowCorner.Parent = actionShadow
local function showActionMode()
 local on = main:GetAttribute("FollowAction") == true
 actionButton.Text = on and "Follow action: ON" or "Follow action: OFF"
 actionButton.BackgroundColor3 = on and Color3.fromRGB(245, 183, 59) or Color3.fromRGB(255, 255, 255)
 actionButton.TextColor3 = Color3.fromRGB(30, 42, 74)
end
local function toggleAction()
 if not screen.Enabled or not main.Visible or player:GetAttribute("InRound") == true then return end
 main:SetAttribute("FollowAction", main:GetAttribute("FollowAction") ~= true)
 lastDirectorSwitch = -math.huge
 directAction()
end
actionButton.Activated:Connect(toggleAction)
UserInputService.InputBegan:Connect(function(input, processed)
 if processed or UserInputService:GetFocusedTextBox() then return end
 if input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonY then toggleAction() end
end)
main:GetAttributeChangedSignal("FollowAction"):Connect(showActionMode)
showActionMode()
RunService.Heartbeat:Connect(function()
 actionButton.Visible = screen.Enabled and main.Visible and player:GetAttribute("InRound") ~= true
 local hint = UserInputService.TouchEnabled and "" or (UserInputService.GamepadEnabled and " [Y]" or " [F]")
 actionButton.Text = (main:GetAttribute("FollowAction") == true and "Follow action: ON" or "Follow action: OFF") .. hint
 local ratio = main.AbsoluteSize.X / 470
 actionButton.Position = UDim2.fromOffset(main.AbsolutePosition.X - screen.AbsolutePosition.X + main.AbsoluteSize.X / 2, main.AbsolutePosition.Y - screen.AbsolutePosition.Y - 17 * ratio - 10)
 actionShadow.Visible = actionButton.Visible
 actionShadow.Position = actionButton.Position + UDim2.fromOffset(0, 6)
end)

-- Batch 29 (3e, Anime Vanguards spectate): "Watch the leader" — jump the camera to the fighter
-- with the most KOs this round. The server publishes the leader as the "Leader" attribute on
-- SpectateFocusEvent ("<key>\t<KOs>"); the button hides when nobody has a KO yet or you already
-- watch the leader, and tapping it turns Follow Action off (same as the arrows) so the director
-- does not yank the camera away again. Plain ASCII text only: FredokaOne may not carry the star glyph.
local function leaderInfo()
	local ev2 = RS299:FindFirstChild("SpectateFocusEvent")
	local raw = ev2 and ev2:GetAttribute("Leader")
	if type(raw) ~= "string" then return nil end
	local f = string.split(raw, "\t")
	local k = f[1]
	if type(k) ~= "string" or #k < 2 then return nil end
	return k, tonumber(f[2]) or 0
end
local function leaderName(key)
	for _, t in ipairs(targets) do
		if t.key == key then return t.name end
	end
	return nil
end
local leaderButton = Instance.new("TextButton")
leaderButton.Name = "WatchLeaderButton"
leaderButton.AnchorPoint = Vector2.new(0.5, 1)
leaderButton.Position = UDim2.new(0.5, 0, 0, -28)
leaderButton.Size = UDim2.fromOffset(250, 44)
leaderButton.Visible = false
leaderButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
leaderButton.TextColor3 = Color3.fromRGB(30, 42, 74)
leaderButton.Font = Enum.Font.FredokaOne
leaderButton.TextSize = 17
leaderButton.ZIndex = 12
leaderButton.Parent = screen
local leaderCorner = Instance.new("UICorner") leaderCorner.CornerRadius = UDim.new(0, 16) leaderCorner.Parent = leaderButton
local leaderStroke = Instance.new("UIStroke") leaderStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border leaderStroke.Color = Color3.fromRGB(21, 19, 31) leaderStroke.Thickness = 4 leaderStroke.Parent = leaderButton
-- Batch 163 (v1391): navy drop shadow, same as the batch-51 bar; positioned with the button every Heartbeat.
local leaderShadow = Instance.new("Frame")
leaderShadow.Name = "WatchLeaderShadow"
leaderShadow.AnchorPoint = Vector2.new(0.5, 1)
leaderShadow.Position = UDim2.new(0.5, 0, 0, -28)
leaderShadow.Size = UDim2.fromOffset(250, 44)
leaderShadow.Visible = false
leaderShadow.BackgroundColor3 = Color3.fromRGB(14, 23, 34)
leaderShadow.BackgroundTransparency = 0.82
leaderShadow.BorderSizePixel = 0
leaderShadow.ZIndex = 11
leaderShadow.Parent = screen
local leaderShadowCorner = Instance.new("UICorner") leaderShadowCorner.CornerRadius = UDim.new(0, 16) leaderShadowCorner.Parent = leaderShadow
local function watchLeader()
	if not screen.Enabled or not main.Visible or player:GetAttribute("InRound") == true then return end
	local key = leaderInfo()
	if not key then return end
	main:SetAttribute("FollowAction", false)
	targets = getAliveTargets()
	for i, t in ipairs(targets) do
		if t.key == key then setTargetByIndex(i) return end
	end
	-- Stale: the leader left the alive list between the publish and the tap; nothing to watch.
end
leaderButton.Activated:Connect(watchLeader)
RunService.Heartbeat:Connect(function()
	local key, kos = leaderInfo()
	local watchingLeader = currentTarget ~= nil and key ~= nil and currentTarget.key == key
	leaderButton.Visible = screen.Enabled and main.Visible and player:GetAttribute("InRound") ~= true and key ~= nil and not watchingLeader
	if key then
		local nm = leaderName(key)
		if nm and kos and kos > 0 then
			leaderButton.Text = "LEADER: " .. tostring(nm) .. " (" .. tostring(kos) .. (kos == 1 and " KO)" or " KOs)")
		else
			leaderButton.Text = "Watch the leader"
		end
	end
	local ratio = main.AbsoluteSize.X / 470
	leaderButton.Position = UDim2.fromOffset(main.AbsolutePosition.X - screen.AbsolutePosition.X + main.AbsoluteSize.X / 2, main.AbsolutePosition.Y - screen.AbsolutePosition.Y - 17 * ratio - 10 - 54)
	leaderShadow.Visible = leaderButton.Visible
	leaderShadow.Position = leaderButton.Position + UDim2.fromOffset(0, 6)
end)
