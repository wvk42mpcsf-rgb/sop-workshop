-- KillCam (assistant, Oct 13 2026, SOP Test v226; the owner 8:42 PM: a kill cam). CLIENT ONLY, LOOK ONLY.
-- When YOU are eliminated:
--   * someone (player OR bot) hit/pushed you this life (v229: no time limit, the LAST hitter) -> the camera glides to a third-person follow-cam on them for
--     3 s with a "KNOCKED OFF BY <name>" banner (+ their kit and its rarity colour), then hands the camera back.
--   * nobody did (self-fall, water rise, kill plane) -> the camera holds on your own fall/splash for 1.5 s with "YOU FELL!".
-- Who hit you comes from the attributes the server's KnockTag already writes on your character every time an item, kit or
-- bot push lands (LastHitBy / LastHitTime); this script only reads them. No remotes, no server code, no physics, no balance.
-- Never blocks anything: respawn / lobby teleport happen as normal underneath; it stops early if a new round starts, if
-- another script takes the camera (Spectate), or if the killer disappears. Reduced Motion: banner only, camera untouched.
-- v229 (the owner 9:45 PM): the killer is the LAST person who hit you this life, no matter how long the fall took. The record
-- is cleared when the server clears it (new round / lobby), on Intermission / ResetToLobby / the 3-2-1, and after your
-- elimination. If the killer has left the server (or their body is gone) the camera holds on your own splash, still with
-- "KNOCKED OFF BY <name>". Nobody hit you this life -> "YOU FELL!" as before.
-- v395 (assistant, Oct 22; playtest bug: sudden-death drownings said "knocked off"): the rising water reaching you while you stood
-- (KnockoffFX's rule, shared.SOPIsRiseDrown) shows "DROWNED!" on your own splash instead of "KNOCKED OFF BY <old hitter>".
-- ROLLBACK: StarterPlayerScripts.KillCam.Disabled = true (or delete it).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local HIT_WINDOW = math.huge -- v229: no time limit (was 5 s); the last hitter this life is your killer
local FOLLOW_TIME = 3     -- s on the killer
local FELL_TIME = 1.5     -- s on your own splash
local BIND = "SOPKillCam"

local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
if not okDP then DP = nil end
local okBC, BC = pcall(function() return require(RS:WaitForChild("BlessingCatalog", 10)) end)
if not okBC then BC = nil end

local INK = Color3.fromRGB(17, 17, 21)
local WHITE = Color3.fromRGB(255, 255, 255)
local CORAL = Color3.fromRGB(242, 66, 60)
local BLUE = Color3.fromRGB(33, 150, 243)
local FONT = Enum.Font.FredokaOne

---------------------------------------------------------------- who hit me last (read from my own character)
local lastHitName, lastHitAt, lastHitDisplay = nil, -1e9, nil
local hitConn
local resolveKiller -- (below)
local function clearHit() lastHitName, lastHitAt, lastHitDisplay = nil, -1e9, nil end
local function hookChar(c)
	if hitConn then hitConn:Disconnect() hitConn = nil end
	if not c then return end
	-- (no clear here: a Kangaroo/Tank/Seraph body is replaced the instant it dies, before the elimination message arrives)
	hitConn = c:GetAttributeChangedSignal("LastHitTime"):Connect(function()
		local n = c:GetAttribute("LastHitBy")
		if type(n) == "string" and n ~= "" and n ~= player.Name then
			lastHitName, lastHitAt = n, os.clock()
			local okR, k = pcall(resolveKiller, n) -- v229: remember the name now, in case they leave before you land
			lastHitDisplay = (okR and k and k.display) or n
		elseif n == nil and c:GetAttribute("LastHitTime") == nil and c == player.Character then
			clearHit() -- v229: the server wiped this life's record (new round / lobby)
		end
	end)
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end

-- v296 (assistant): where my last body went out. A Kangaroo / Tank / Seraph morph body is swapped for a fresh lobby body the instant
-- it dies (KitMorph: Died -> unequip -> LoadCharacter), BEFORE the elimination message reaches this script, so player.Character
-- was already the new lobby body when the kill cam started and the 1.5 s "YOU FELL!" shot looked at you standing in the lobby
-- instead of at your fall. Remember the old body's spot when it dies / is removed, and aim there.
local FELL_MEMORY = 4 -- s: an old body's spot counts as "where I fell" this long
local lastBodyPos, lastBodyAt = nil, -1e9
local diedConn
local function noteBody(c)
	local r = c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso"))
	if r and r:IsA("BasePart") then lastBodyPos, lastBodyAt = r.Position, os.clock() end
end
local function hookDied(c)
	if diedConn then diedConn:Disconnect() diedConn = nil end
	if not c then return end
	task.spawn(function()
		local h = c:WaitForChild("Humanoid", 5)
		if h and h:IsA("Humanoid") and c == player.Character then
			if diedConn then diedConn:Disconnect() end
			diedConn = h.Died:Connect(function() noteBody(c) end)
		end
	end)
end
player.CharacterRemoving:Connect(noteBody)
player.CharacterAdded:Connect(hookDied)
if player.Character then hookDied(player.Character) end

resolveKiller = function(name)
	local plr = Players:FindFirstChild(name)
	if plr and plr:IsA("Player") then
		if plr == player then return nil end
		local kit = plr:GetAttribute("CurrentKit") or plr:GetAttribute("ActiveKit")
		return { model = plr.Character, plr = plr, display = plr.DisplayName, kit = (type(kit) == "string" and kit ~= "" and kit ~= "Default") and kit or nil }
	end
	local bots = workspace:FindFirstChild("Bots")
	local m = bots and bots:FindFirstChild(name)
	if not m and bots then
		for _, b in bots:GetChildren() do if b:GetAttribute("BotName") == name then m = b break end end
	end
	if m then return { model = m, display = m:GetAttribute("BotDisplayName") or m:GetAttribute("BotName") or m.Name } end
	return nil
end
local function rarityOf(kit)
	if not (BC and BC.List and kit) then return nil, nil end
	for _, e in ipairs(BC.List) do
		if e.name == kit then return e.rarity, BC.RarityColors and BC.RarityColors[e.rarity] end
	end
	return nil, nil
end

---------------------------------------------------------------- banner (Shop style: white card, ink outline, colour pill)
local gui = Instance.new("ScreenGui")
gui.Name = "KillCamGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 30
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = pg

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function stroke(o, t) new("UIStroke", { Thickness = t, Color = INK, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, o) end

-- v312 (real client: in the lobby the banner at 74 % height sat over the SPECTATE button): docked at the bottom centre
local holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(420, 132), BackgroundTransparency = 1 }, gui)
local scale = new("UIScale", { Scale = 1 }, holder)
local shadow = new("Frame", { Name = "Shadow", Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 1, -18),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 1 }, holder)
new("UICorner", { CornerRadius = UDim.new(0, 22) }, shadow)
local card = new("Frame", { Name = "Card", Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 1, -18),
	BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, holder)
new("UICorner", { CornerRadius = UDim.new(0, 22) }, card)
new("UIStroke", { Thickness = 5, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, card)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(226, 240, 255)) }, card)
local pill = new("Frame", { Name = "Header", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 18),
	Size = UDim2.fromOffset(250, 40), BackgroundColor3 = CORAL, BorderSizePixel = 0, ZIndex = 4 }, holder)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
new("UIStroke", { Thickness = 4.5, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, pill)
local pillGrad = new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 120, 105), CORAL) }, pill)
local gloss = new("Frame", { Name = "Gloss", Position = UDim2.new(0.08, 0, 0.12, 0), Size = UDim2.new(0.84, 0, 0.32, 0), BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 5 }, pill)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, gloss)
local title = new("TextLabel", { Name = "Title", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, Text = "KNOCKED OFF BY",
	TextColor3 = WHITE, TextSize = 24, ZIndex = 6 }, pill)
stroke(title, 3)
local nameL = new("TextLabel", { Name = "Who", Position = UDim2.new(0, 16, 0, 44), Size = UDim2.new(1, -32, 0, 42), BackgroundTransparency = 1,
	Font = FONT, Text = "", TextColor3 = Color3.fromRGB(25, 30, 45), TextScaled = true, ZIndex = 4 }, holder)
new("UITextSizeConstraint", { MaxTextSize = 38 }, nameL)
local kitL = new("TextLabel", { Name = "Kit", Position = UDim2.new(0, 16, 0, 88), Size = UDim2.new(1, -32, 0, 28), BackgroundTransparency = 1,
	Font = FONT, RichText = false, Text = "", TextColor3 = Color3.fromRGB(255, 160, 20), TextScaled = true, ZIndex = 4 }, holder)
new("UITextSizeConstraint", { MaxTextSize = 24 }, kitL)
stroke(kitL, 2.5)

-- v237 signature (GUI-SYSTEM 6.22): COMIC IMPACT BURST + SPEED LINES. A jagged white burst (SOPIcons fx_burst, ink outline)
-- pops and turns slowly behind the card, with a 4-point star in the killer's rarity colour inside it; thin white speed lines
-- streak across the bottom third while the camera follows the killer. "YOU FELL!" gets our splash icon on the pill and a
-- small downward wobble instead. Reduced Motion: the burst stays still and there are no speed lines.
local okI, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 10)) end)
local function ic(n) return (okI and Icons) and Icons.get(n) or "" end
local burst = new("ImageLabel", { Name = "Burst", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 10),
	Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 1, Image = ic("fx_burst"), ScaleType = Enum.ScaleType.Fit,
	ImageTransparency = 0.05, ZIndex = 0 }, holder)
local burstStar = new("ImageLabel", { Name = "BurstStar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.55, 0.55), BackgroundTransparency = 1, Image = ic("fx_star4"), ScaleType = Enum.ScaleType.Fit,
	ImageColor3 = Color3.fromRGB(255, 196, 40), ZIndex = 0 }, burst)
local splashIcon = new("ImageLabel", { Name = "SplashIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 4, 0.5, 0),
	Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, Image = ic("hud_splash"), ScaleType = Enum.ScaleType.Fit,
	Rotation = -10, Visible = false, ZIndex = 7 }, pill)
local speed = new("Frame", { Name = "SpeedLines", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.34),
	BackgroundTransparency = 1, ClipsDescendants = true, Visible = false, ZIndex = 0 }, gui)
local lines = {}
for i = 1, 9 do
	local ln = new("Frame", { Name = "Line", AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.new(0.22 + (i % 3) * 0.08, 0, 0, (i % 2 == 0) and 3 or 2),
		Position = UDim2.new(1, 0, (i - 0.5) / 9, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 0 }, speed)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, ln)
	lines[i] = ln
end
local fxTweens = {}
local function stopFx()
	for _, t in ipairs(fxTweens) do pcall(function() t:Cancel() end) end
	table.clear(fxTweens)
	speed.Visible = false
	burst.Rotation = 0
end
local function playFx(mode, color)
	stopFx()
	local reduced = player:GetAttribute("ReducedMotion") == true
	local fell = mode == "fell"
	burst.Visible = not fell
	splashIcon.Visible = fell
	burstStar.ImageColor3 = color or Color3.fromRGB(255, 196, 40)
	if fell then
		if not reduced then
			holder.Rotation = -3
			local t = TweenService:Create(holder, TweenInfo.new(0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 })
			t:Play() table.insert(fxTweens, t)
		end
		return
	end
	holder.Rotation = 0
	if reduced then return end
	burst.Size = UDim2.fromOffset(170, 170)
	local t1 = TweenService:Create(burst, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(300, 300) })
	local t2 = TweenService:Create(burst, TweenInfo.new(6, Enum.EasingStyle.Linear), { Rotation = 25 })
	t1:Play() t2:Play()
	table.insert(fxTweens, t1) table.insert(fxTweens, t2)
	speed.Visible = true
	for i, ln in ipairs(lines) do
		ln.Position = UDim2.new(1, 0, (i - 0.5) / 9, 0)
		local t = TweenService:Create(ln, TweenInfo.new(0.42 + (i % 4) * 0.09, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false, (i % 5) * 0.07),
			{ Position = UDim2.new(-0.5, 0, (i - 0.5) / 9, 0) })
		t:Play() table.insert(fxTweens, t)
	end
end

local okHP_, HP_ = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("HudPlan", 10)) end)
local function gfx() return okHP_ and HP_ ~= nil and HP_.on() end -- GuiFixNov11b (task e3b33d95): the HUD screen plan (ReplicatedStorage.HudPlan)
local function place()
	local hs = DP and DP.HudScale or 1
	scale.Scale = hs * ((DP and DP.IsPhone) and 0.85 or 1)
	-- GuiFixNov11b (real client 874x402: the KNOCKED OFF BY card sat on the hotbar): when the hotbar is on screen the
	-- card docks 8 px above it (and above the next-item bar over it); otherwise at the bottom centre as before
	holder.Position = UDim2.new(0.5, 0, 1, -14)
	if gfx() then
		pcall(function()
			local top = nil
			local bp = pg:FindFirstChild("BackpackHUD")
			for _, n in ipairs({ "Hotbar", "NextItemTimer" }) do
				local o = bp and bp.Enabled and bp:FindFirstChild(n, true)
				if o and HP_.shown(o) and o.AbsoluteSize.Y > 4 then
					local _, y0 = HP_.rect(o)
					top = top and math.min(top, y0) or y0
				end
			end
			if top then
				local _, ly = HP_.toLocal(gui, 0, top - 8)
				holder.Position = UDim2.new(0.5, 0, 0, math.floor(ly))
			end
		end)
	end
end
place()
if DP and DP.onChange then pcall(function() DP.onChange(place) end) end

local bannerSeq = 0
local bannerUntil = -1e9 -- v312: when the banner must be gone at the latest (a watchdog, whatever its timers did)
local function showBanner(head, headColor, who, kitText, kitColor, dur)
	bannerSeq += 1
	local my = bannerSeq
	bannerUntil = os.clock() + dur + 0.6
	title.Text = head
	pill.BackgroundColor3 = headColor
	pillGrad.Color = ColorSequence.new(headColor:Lerp(WHITE, 0.3), headColor)
	nameL.Text = who or ""
	kitL.Text = kitText or ""
	kitL.Visible = kitText ~= nil
	kitL.TextColor3 = kitColor or Color3.fromRGB(255, 160, 20)
	if kitText == nil then holder.Size = UDim2.fromOffset(420, 104) else holder.Size = UDim2.fromOffset(420, 132) end
	place()
	pcall(playFx, (head == "YOU FELL!" or head == "DROWNED!") and "fell" or "knock", kitColor)
	local base = scale.Scale
	scale.Scale = base * 0.7
	gui.Enabled = true
	TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
	task.delay(dur, function()
		if my ~= bannerSeq then return end
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = base * 0.7 }):Play()
		task.delay(0.13, function() if my == bannerSeq then gui.Enabled = false scale.Scale = base pcall(stopFx) end end)
	end)
end
local function hideBanner()
	bannerSeq += 1
	bannerUntil = -1e9
	gui.Enabled = false
	pcall(stopFx)
end
RunService.Heartbeat:Connect(function()
	if gui.Enabled and os.clock() > bannerUntil then hideBanner() end
end)

---------------------------------------------------------------- the camera
local cam = workspace.CurrentCamera
local active, camSeq = false, 0
local function rootOf(m)
	return m and (m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso") or (m:IsA("Model") and m.PrimaryPart))
end
-- v296: the spot to look at for "YOU FELL!": my body, or where my last body went out when it was just replaced (morph kits)
local function myFallPos()
	local r = rootOf(player.Character)
	local now = (r and r:IsA("BasePart")) and r.Position or nil
	if lastBodyPos and os.clock() - lastBodyAt <= FELL_MEMORY and (not now or (now - lastBodyPos).Magnitude > 25) then
		return lastBodyPos
	end
	return now
end
local function stopCam(restore)
	if not active then return end
	active = false
	_G.SOPKillCamActive = nil
	pcall(function() RunService:UnbindFromRenderStep(BIND) end)
	if restore then
		cam = workspace.CurrentCamera
		if cam and cam.CameraType == Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Custom
			local c = player.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if h then cam.CameraSubject = h end
		end
	end
end
_G.SOPKillCamStop = function() stopCam(true) hideBanner() end

local function runCam(mode, target, dur, focusPos)
	cam = workspace.CurrentCamera
	if not cam then return end
	stopCam(false)
	camSeq += 1
	local my = camSeq
	active = true
	_G.SOPKillCamActive = true
	local started = os.clock()
	local camCF = cam.CFrame
	local lastPos = focusPos or (rootOf(target) and rootOf(target).Position) or camCF.Position
	local lostAt = nil
	cam.CameraType = Enum.CameraType.Scriptable
	local back = mode == "follow" and 13 or 18
	local up = mode == "follow" and 6 or 10
	-- "fell": look at the splash from where the camera already is, pulled back and up a bit
	local fellFrom = nil
	if mode == "fell" then
		local flat = Vector3.new(camCF.Position.X - lastPos.X, 0, camCF.Position.Z - lastPos.Z)
		if flat.Magnitude < 1 then flat = Vector3.new(0, 0, 1) end
		fellFrom = lastPos + flat.Unit * back + Vector3.new(0, up, 0)
	end
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 5, function(dt)
		if my ~= camSeq or not active then return end
		local c = workspace.CurrentCamera
		if not c then stopCam(false) return end
		-- someone else took the camera (Spectate etc.): let them have it
		if c.CameraType ~= Enum.CameraType.Scriptable then stopCam(false) hideBanner() return end
		local t = os.clock() - started
		local goal
		if mode == "follow" then
			local r = target and target.Parent and rootOf(target)
			local h = target and target:FindFirstChildOfClass("Humanoid")
			if r and r.Parent and (not h or h.Health > 0) then
				lostAt = nil
				lastPos = r.Position
				local look = r.CFrame.LookVector
				local flat = Vector3.new(look.X, 0, look.Z)
				if flat.Magnitude < 0.1 then flat = Vector3.new(0, 0, -1) end
				local eye = lastPos - flat.Unit * back + Vector3.new(0, up, 0)
				goal = CFrame.lookAt(eye, lastPos + Vector3.new(0, 2, 0))
			else
				-- the killer left / died / respawned: hold where they were, then hand back early
				lostAt = lostAt or os.clock()
				goal = CFrame.lookAt(camCF.Position, lastPos)
				if os.clock() - lostAt > 0.6 then stopCam(true) hideBanner() return end
			end
		else
			goal = CFrame.lookAt(fellFrom, lastPos + Vector3.new(0, 1, 0))
		end
		local a = 1 - math.exp(-dt * (t < 0.4 and 7 or 9))
		camCF = camCF:Lerp(goal, a)
		c.CFrame = camCF
		if t >= dur then stopCam(true) end
	end)
end

---------------------------------------------------------------- elimination -> kill cam
local lastRun = -1e9
local function onMyElimination()
	if os.clock() - lastRun < 6 then return end
	lastRun = os.clock()
	-- v96x (GUI helper): Settings > Kill Cam off = the "KNOCKED OFF BY" banner only, your camera is not moved (same as Reduced Motion)
	local reduced = player:GetAttribute("ReducedMotion") == true or player:GetAttribute("ShowKillCam") == false
	local killer = nil
	local hitName = (lastHitName and os.clock() - lastHitAt <= HIT_WINDOW) and lastHitName or nil
	local riseDrown = false -- v395
	pcall(function() riseDrown = shared.SOPIsRiseDrown ~= nil and shared.SOPIsRiseDrown(player.Character) == true end)
	-- v395c: by now player.Character is usually the NEW body (KitMorph respawns first); ask by name (latched at water contact)
	if not riseDrown then pcall(function() riseDrown = shared.SOPIsRiseDrownName ~= nil and shared.SOPIsRiseDrownName(player.Name) == true end) end
	if riseDrown then hitName = nil end
	if hitName then
		local okR, k = pcall(resolveKiller, hitName)
		killer = okR and k or nil
		if not killer then killer = { display = lastHitDisplay or hitName } end -- v229: the killer left the server / their bot is gone
	end
	if killer then
		local kitText, kitColor = nil, nil
		if killer.kit then
			local rar, col = rarityOf(killer.kit)
			kitText = rar and (string.upper(killer.kit) .. "  •  " .. rar) or string.upper(killer.kit)
			kitColor = col
		end
		showBanner("KNOCKED OFF BY", CORAL, killer.display, kitText, kitColor, FOLLOW_TIME)
		if not reduced then
			if killer.model and rootOf(killer.model) then runCam("follow", killer.model, FOLLOW_TIME)
			else -- v229: nobody to follow: hold on your own splash, still with their name
				local p = myFallPos() -- v296: not the lobby body a morph kit was just swapped for
				if p then runCam("fell", nil, FELL_TIME, p) end
			end
		end
	else
		showBanner(riseDrown and "DROWNED!" or "YOU FELL!", BLUE, "Better luck next round!", nil, nil, FELL_TIME)
		local p = myFallPos() -- v296: not the lobby body a morph kit was just swapped for
		if not reduced and p then runCam("fell", nil, FELL_TIME, p) end
	end
	clearHit()
end

local ev = RS:WaitForChild("RoundUIEvent", 30)
if not ev then return end
local function isMe(text)
	return type(text) == "string" and string.sub(text, 1, #player.Name + 1) == player.Name .. " "
end
-- v312: put on a pillar for the next round (InRound / RoundFrozen set by the server) = the last life's banner and camera go
local function newRoundHide()
	if player:GetAttribute("InRound") == true or player:GetAttribute("RoundFrozen") == true then
		if active then stopCam(true) end
		hideBanner()
	end
end
player:GetAttributeChangedSignal("InRound"):Connect(newRoundHide)
player:GetAttributeChangedSignal("RoundFrozen"):Connect(newRoundHide)
ev.OnClientEvent:Connect(function(action, text)
	if action == "WaterDeath" or action == "KillFeed" then
		if isMe(text) then onMyElimination() end
	elseif action == "ResetToLobby" then
		clearHit() -- v229: back to the lobby = that life's hitter is gone (the camera/banner are left alone: Winner fires the same frame)
	elseif action == "RoundStart" or action == "Intermission" or action == "RoundBanner" or action == "Countdown" then
		-- v312: ANY countdown hides it ("Starting in 10..." in the lobby, the pillar countdown) - the real client showed
		-- "YOU FELL!" over the next round's lobby countdown and pillar for ~3 s
		-- v229: a new round = a new life: forget the last one's hitter (not on RoundStart/GO!, hits can already land then)
		if action == "Intermission" or (action == "Countdown" and (text == "3" or text == "2" or text == "1")) then clearHit() end
		if active then stopCam(true) end
		hideBanner()
	elseif action == "Winner" then
		-- the win modal takes the middle of the screen: the banner steps aside after a beat (the camera keeps going)
		local my = bannerSeq
		task.delay(1, function() if my == bannerSeq then hideBanner() end end)
	end
end)
