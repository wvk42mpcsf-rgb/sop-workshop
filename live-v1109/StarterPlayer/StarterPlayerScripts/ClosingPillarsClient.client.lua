-- ClosingPillarsClient (assistant, Nov 4 2026) — client half of the TEST feature ServerScriptService.ClosingPillars.
-- Does nothing unless the server is sliding pillars (ReplicatedStorage.ClosingPillars on + a round running).
--  * renders each step smoothly every frame from the server's schedule (Workspace SOPCPT0/From/To/Dur = studs travelled,
--    each pillar's SOPCPDir and each part's SOPCPHomePos), so the pillar glides instead of stepping with network updates.
--    It renders before the frame AND again right before physics, so the server's (older) network copy of the pillar never
--    reaches the screen or your feet (v2: that fight is what made v1 look steppy).
--  * carries you: while you stand on (or jump above) a sliding pillar, you move with it exactly
--  * a "PILLARS CLOSING!" pop-up and a soft rumble on every step (v681: every step, was first step only)
--  * test only (creator / test-alt): "/cpcam on|off" parks the camera to the side of your pillar so a clip can show
--    your own pillar moving (the normal camera rides along with you, so your pillar always looks still)
--  * "/closing on|off" in chat for the creator / test alt (the server checks who you are)
-- ROLLBACK: delete this LocalScript (with ServerScriptService.ClosingPillars).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local okHP_, HP_ = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("HudPlan", 10)) end)
local function gfx() return okHP_ and HP_ ~= nil and HP_.on() end -- GuiFixNov11b (task e3b33d95): the HUD screen plan (ReplicatedStorage.HudPlan)
-- GuiFixNov11b (the owner's iPhone, Nov 11: the huge PILLARS CLOSING text owned the top of the screen): on short screens
-- (phones) the three closing-pillars texts are smaller, and all three live in the shared top-centre lane under the status
-- row (HudPlan "announce"), so they stack with the other round banners instead of drawing over them / the stats pill.
local function shortScreen() local c = workspace.CurrentCamera return c ~= nil and c.ViewportSize.Y < 500 end
local function gsz(x, y, px, py) if gfx() and shortScreen() then return UDim2.fromScale(px, py) end return UDim2.fromScale(x, y) end
local function gmax(lim, v, pv) if gfx() and shortScreen() then lim.MaxTextSize = pv else lim.MaxTextSize = v end end
local cmd = RS:WaitForChild("ClosingPillarsCmd", 30)
local arena = Workspace:WaitForChild("Arena", 30)
if not arena then return end

-- chat command -> server (the server decides if you may)
local camOn
local function onText(t)
	local low = string.lower(tostring(t or ""))
	local w = string.match(low, "^/closing%s+(%a+)%s*$")
	if w and cmd then cmd:FireServer("set", w) end
	local cw = string.match(low, "^/cpcam%s+(%a+)%s*$")
	if cw and camOn then camOn(cw == "on") end
end
pcall(function()
	game:GetService("TextChatService").SendingMessage:Connect(function(m) onText(m.Text) end)
end)
pcall(function() player.Chatted:Connect(onText) end)

---------------------------------------------------------------------------------------------------------------------
-- banner
---------------------------------------------------------------------------------------------------------------------
local gui, label
local function banner(text, color)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	if not gui or not gui.Parent then
		gui = Instance.new("ScreenGui")
		gui.Name = "ClosingPillarsBanner"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 40
		label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.3)
		label.Size = UDim2.fromScale(0.6, 0.08)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 214, 64)
		label.TextStrokeTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Name = "Stroke"
		stroke.Thickness = 3
		stroke.Color = Color3.fromRGB(60, 30, 10)
		stroke.Parent = label
		local lim = Instance.new("UITextSizeConstraint")
		lim.MaxTextSize = 54
		lim.MinTextSize = 14
		gmax(lim, 54, 30)
		lim.Parent = label
		label.Parent = gui
		gui.Parent = pg
		if gfx() then HP_.join("announce", label, 1) end
	end
	label.Text = text
	label.TextColor3 = color or Color3.fromRGB(255, 214, 64)
	label.TextTransparency = 0
	label.Visible = true
	local st = label:FindFirstChild("Stroke")
	if st then st.Transparency = 0 end
	label.Size = gsz(0.45, 0.06, 0.33, 0.049)
	TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = gsz(0.6, 0.08, 0.44, 0.065) }):Play()
	task.delay(2.2, function()
		if label.Text == text then
			TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			local s2 = label:FindFirstChild("Stroke")
			if s2 then TweenService:Create(s2, TweenInfo.new(0.5), { Transparency = 1 }):Play() end
			-- hide it for good after the fade (an outline stayed on screen all round in the v674 test)
			task.delay(0.6, function() if label.Text == text then label.Visible = false end end)
		end
	end)
end
if cmd then
	cmd.OnClientEvent:Connect(function(action, on, status)
		if action == "cam" then
			if camOn then camOn(on == true) end
			return
		end
		if action == "ack" then
			local tail = (status and status ~= "ready") and (" [" .. tostring(status) .. "]") or ""
			banner((on and "Closing pillars: ON (next round)" or "Closing pillars: OFF") .. tail, on and Color3.fromRGB(120, 255, 140) or Color3.fromRGB(255, 140, 140))
		end
	end)
end
---------------------------------------------------------------------------------------------------------------------
-- "PILLARS CLOSING!" alert on EVERY step (owner ask, Nov 4 9:04 AM). Only fires while the server is sliding pillars,
-- i.e. ClosingPillars on + a round running (the server only sets SOPCPStage then). Pop in, hold, fade: ~1.7 s total.
---------------------------------------------------------------------------------------------------------------------
local alertGui, alertLabel, alertScale, alertStroke
local alertSeq = 0
local function closingAlert()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	if not alertGui or not alertGui.Parent then
		alertGui = Instance.new("ScreenGui")
		alertGui.Name = "ClosingPillarsAlert"
		alertGui.ResetOnSpawn = false
		alertGui.IgnoreGuiInset = true
		alertGui.DisplayOrder = 41
		alertLabel = Instance.new("TextLabel")
		alertLabel.Name = "Alert"
		alertLabel.AnchorPoint = Vector2.new(0.5, 0.5)
		alertLabel.Position = UDim2.fromScale(0.5, 0.2)
		alertLabel.Size = gsz(0.7, 0.09, 0.46, 0.07)
		alertLabel.BackgroundTransparency = 1
		alertLabel.Font = Enum.Font.FredokaOne
		alertLabel.Text = "PILLARS CLOSING!"
		alertLabel.TextScaled = true
		alertLabel.TextColor3 = Color3.new(1, 1, 1)
		alertLabel.TextStrokeTransparency = 1
		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Color = ColorSequence.new(Color3.fromRGB(255, 236, 120), Color3.fromRGB(255, 150, 40))
		grad.Parent = alertLabel
		alertStroke = Instance.new("UIStroke")
		alertStroke.Thickness = 3
		alertStroke.Color = Color3.fromRGB(70, 30, 5)
		alertStroke.Parent = alertLabel
		local lim = Instance.new("UITextSizeConstraint")
		lim.MaxTextSize = 60
		lim.MinTextSize = 20
		gmax(lim, 60, 34)
		lim.Parent = alertLabel
		alertScale = Instance.new("UIScale")
		alertScale.Parent = alertLabel
		alertLabel.Parent = alertGui
		alertGui.Parent = pg
		if gfx() then HP_.join("announce", alertLabel, 3) end
	end
	alertSeq += 1
	local my = alertSeq
	alertLabel.Visible = true
	alertLabel.TextTransparency = 0
	alertStroke.Transparency = 0
	alertScale.Scale = 0.55
	TweenService:Create(alertScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.25, function()
		if my ~= alertSeq then return end
		local ti = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(alertLabel, ti, { TextTransparency = 1 }):Play()
		TweenService:Create(alertStroke, ti, { Transparency = 1 }):Play()
		TweenService:Create(alertScale, ti, { Scale = 1.08 }):Play()
		task.delay(0.45, function() if my == alertSeq then alertLabel.Visible = false end end)
	end)
end
local RUMBLE_ID = "rbxassetid://9118749929" -- SOPAudio.Rumble, already in the game (PillarCollapse uses it)
Workspace:GetAttributeChangedSignal("SOPCPStage"):Connect(function()
	local st = Workspace:GetAttribute("SOPCPStage")
	-- Nov 8 (job C): only for players in the round (like RoundUI's banners since v302/v304); the lobby got the pop-up + rumble too
	if type(st) == "number" and st > 0 and player:GetAttribute("InRound") == true then
		closingAlert()
		local s = Instance.new("Sound")
		s.SoundId = RUMBLE_ID
		s.Volume = 0.3
		s.Parent = Workspace.CurrentCamera or Workspace
		s:Play()
		game:GetService("Debris"):AddItem(s, 5)
	end
end)

---------------------------------------------------------------------------------------------------------------------
-- smooth slide + carry
---------------------------------------------------------------------------------------------------------------------
local pillars = {}  -- { model, parts, home, dir }
local byModel = {}
local function collect()
	pillars, byModel = {}, {}
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then
			local dir = m:GetAttribute("SOPCPDir")
			if typeof(dir) == "Vector3" then
				local e = { model = m, parts = {}, home = {}, dir = dir }
				for _, d in ipairs(m:GetDescendants()) do
					-- PlatformCover is left to PillarCrumbling's sudden-death jitter (it follows the server's OriginalPos)
					if d:IsA("BasePart") and d.Name ~= "PlatformCover" then
						local h = d:GetAttribute("SOPCPHomePos")
						if typeof(h) == "Vector3" then
							table.insert(e.parts, d)
							table.insert(e.home, CFrame.new(h) * d.CFrame.Rotation) -- slides never rotate a pillar
						end
					end
				end
				if #e.parts > 0 then table.insert(pillars, e) byModel[m] = e end
			end
		end
	end
end
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include

local function smooth(u) return (1 - math.cos(math.pi * u)) / 2 end -- sine in-out (same as the server)
local function downed(m) return m:GetAttribute("SOPCollapsing") ~= nil or m:GetAttribute("SOPCollapsed") ~= nil end
local lastOff = {}
local wasActive = false

local function frame()
	local t0 = Workspace:GetAttribute("SOPCPT0")
	if type(t0) ~= "number" then
		if wasActive then wasActive = false lastOff = {} end
		return
	end
	if not wasActive then
		wasActive = true
		collect()
		local inc = {}
		for _, e in ipairs(pillars) do table.insert(inc, e.model) end
		ray.FilterDescendantsInstances = inc
	end
	local fFrom = tonumber(Workspace:GetAttribute("SOPCPFrom")) or 0
	local fTo = tonumber(Workspace:GetAttribute("SOPCPTo")) or 0
	local dur = tonumber(Workspace:GetAttribute("SOPCPDur")) or 4
	local u = math.clamp((Workspace:GetServerTimeNow() - t0) / dur, 0, 1)
	local f = fFrom + (fTo - fFrom) * smooth(u)

	-- what am I standing on, or jumping above (before this frame's move)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local support = nil
	if root and not root.Anchored then
		local hit = Workspace:Raycast(root.Position, Vector3.new(0, -14, 0), ray)
		if hit then
			local m = hit.Instance
			while m and not byModel[m] do m = m.Parent end
			support = m
		end
	end
	local newOff = {}
	for _, e in ipairs(pillars) do
		if e.model.Parent and not downed(e.model) then
			local off = e.dir * f
			newOff[e.model] = off
			local cfs = table.create(#e.parts)
			for i, h in ipairs(e.home) do cfs[i] = h + off end
			pcall(function() Workspace:BulkMoveTo(e.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end)
		end
	end
	-- carry: move you by exactly what your pillar moved since the last time this ran (no slip, idle, walking or mid-jump)
	if support and root and lastOff[support] and newOff[support] then
		local d = newOff[support] - lastOff[support]
		if d.Magnitude > 0 and d.Magnitude < 5 then root.CFrame = root.CFrame + d end
	end
	lastOff = newOff
end
RunService:BindToRenderStep("ClosingPillars", Enum.RenderPriority.First.Value, frame)
-- again right before physics: network updates of the pillars land between the two, and this puts them back
pcall(function() RunService.PreSimulation:Connect(frame) end)

---------------------------------------------------------------------------------------------------------------------
-- Nov 8 (job C): a clear WARNING before every step. The server publishes Workspace.SOPCPNextAt (server time the next step
-- starts). For the last 3 s: "PILLARS CLOSING IN 3 / 2 / 1" with the game's own soft beep each second, and a glowing gold
-- rim around the top edge of every outer pillar that is about to move (it pulses gold-orange). The rim stays on, steady, while
-- the pillars slide, then fades out. Then the usual "PILLARS CLOSING!" pop-up shows as the step starts.
-- Pooled: 4 thin bars per outer pillar made once (48 parts: anchored, no collision / touch / query / shadow), moved with
-- BulkMoveTo and only while shown. Nothing here moves a pillar or a player.
---------------------------------------------------------------------------------------------------------------------
do
	local WARN_LEAD = 3
	local GOLD = Color3.fromRGB(245, 183, 59)
	local HOT = Color3.fromRGB(255, 122, 40)
	local BEEP_ID = "rbxassetid://7743999789" -- SoundManager.Beep, already in the game
	local rims, rimParts, rimCFs = {}, {}, {}
	local rimFolder
	local function capOf(m)
		local best, by = nil, -math.huge
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "PlatformCover" and d.Position.Y + d.Size.Y / 2 > by then
				best, by = d, d.Position.Y + d.Size.Y / 2
			end
		end
		return best
	end
	local function buildRims()
		if rimFolder and rimFolder.Parent then return true end
		rims, rimParts, rimCFs = {}, {}, {}
		rimFolder = Instance.new("Folder")
		rimFolder.Name = "SOPClosingRims"
		for _, m in ipairs(arena:GetChildren()) do
			if m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then
				local cap = capOf(m)
				if cap then
					local w = math.max(cap.Size.X, cap.Size.Z) -- the capital's footprint (slides never rotate a pillar)
					local r = { model = m, cap = cap, h = w / 2, bars = {}, tr = -1 }
					for i = 1, 4 do
						local b = Instance.new("Part")
						b.Name = "Rim"
						b.Anchored = true
						b.CanCollide = false
						b.CanTouch = false
						b.CanQuery = false
						b.CastShadow = false
						b.Massless = true
						b.Material = Enum.Material.Neon
						b.Color = GOLD
						b.Transparency = 1
						b.Size = (i <= 2) and Vector3.new(w + 0.9, 0.35, 0.9) or Vector3.new(0.9, 0.35, w + 0.9)
						b.Parent = rimFolder
						r.bars[i] = b
						table.insert(rimParts, b)
						table.insert(rimCFs, CFrame.new())
					end
					table.insert(rims, r)
				end
			end
		end
		rimFolder.Parent = Workspace
		return #rims > 0
	end
	local SIDE = { Vector3.new(0, 0, 1), Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0) }

	-- countdown label (made once)
	local cdGui, cdLabel, cdScale, cdStroke
	local function cdMake()
		local pg = player:FindFirstChildOfClass("PlayerGui")
		if not pg then return false end
		if cdGui and cdGui.Parent then return true end
		cdGui = Instance.new("ScreenGui")
		cdGui.Name = "ClosingPillarsCountdown"
		cdGui.ResetOnSpawn = false
		cdGui.IgnoreGuiInset = true
		cdGui.DisplayOrder = 41
		cdLabel = Instance.new("TextLabel")
		cdLabel.Name = "Countdown"
		cdLabel.AnchorPoint = Vector2.new(0.5, 0.5)
		cdLabel.Position = UDim2.fromScale(0.5, 0.2)
		cdLabel.Size = gsz(0.62, 0.075, 0.44, 0.065)
		cdLabel.BackgroundTransparency = 1
		cdLabel.Font = Enum.Font.FredokaOne
		cdLabel.TextScaled = true
		cdLabel.TextColor3 = Color3.new(1, 1, 1)
		cdLabel.TextStrokeTransparency = 1
		cdLabel.Visible = false
		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Color = ColorSequence.new(Color3.fromRGB(255, 236, 120), Color3.fromRGB(255, 150, 40))
		grad.Parent = cdLabel
		cdStroke = Instance.new("UIStroke")
		cdStroke.Thickness = 3
		cdStroke.Color = Color3.fromRGB(70, 30, 5)
		cdStroke.Parent = cdLabel
		local lim = Instance.new("UITextSizeConstraint")
		lim.MaxTextSize = 46
		lim.MinTextSize = 16
		gmax(lim, 46, 30)
		lim.Parent = cdLabel
		cdScale = Instance.new("UIScale")
		cdScale.Parent = cdLabel
		cdLabel.Parent = cdGui
		cdGui.Parent = pg
		if gfx() then HP_.join("announce", cdLabel, 4) end
		return true
	end
	local beep = Instance.new("Sound")
	beep.Name = "ClosingPillarsBeep"
	beep.SoundId = BEEP_ID
	beep.Volume = 0.3
	beep.Parent = game:GetService("SoundService")
	local function showCount(n)
		if not cdMake() then return end
		cdLabel.Text = "PILLARS CLOSING IN " .. tostring(n)
		cdLabel.TextTransparency = 0
		cdStroke.Transparency = 0
		cdLabel.Visible = true
		cdScale.Scale = 0.7
		TweenService:Create(cdScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		pcall(function() game:GetService("SoundService"):PlayLocalSound(beep) end)
	end
	local function hideCount()
		if cdLabel then cdLabel.Visible = false end
	end

	local lastCount, rimOn, fade, ready = nil, false, 0, false
	RunService:BindToRenderStep("ClosingPillarsRims", Enum.RenderPriority.First.Value + 1, function(dt)
		local nextAt = Workspace:GetAttribute("SOPCPNextAt")
		local now = Workspace:GetServerTimeNow()
		local lead = (type(nextAt) == "number") and (nextAt - now) or nil
		local warnOn = lead ~= nil and lead > 0 and lead <= WARN_LEAD
		local sliding = type(Workspace:GetAttribute("SOPCPT0")) == "number"
		local inRound = player:GetAttribute("InRound") == true
		if warnOn and inRound then
			local n = math.ceil(lead)
			if n ~= lastCount then lastCount = n showCount(n) end
		elseif lastCount then
			lastCount = nil
			hideCount()
		end
		local pulse = 0.5 + 0.5 * math.cos(now * math.pi * 4)
		local target
		if warnOn then
			target = 0.1 + 0.4 * pulse
			fade = 0
		elseif sliding then
			target = 0.3
			fade = 0
		elseif rimOn then
			fade += dt
			target = math.min(1, 0.3 + 0.7 * fade / 0.6)
		end
		if not target then return end
		if not rimOn then
			rimOn = true
			ready = buildRims()
		end
		if not ready then rimOn = false return end
		local col = warnOn and GOLD:Lerp(HOT, pulse) or GOLD
		local k = 0
		for _, r in ipairs(rims) do
			local cap = r.cap
			local hidden = (not cap.Parent) or (not r.model.Parent) or downed(r.model)
			local tr = hidden and 1 or (math.floor(target * 50 + 0.5) / 50)
			local p = cap.Position
			local y = p.Y + cap.Size.Y / 2 + 0.1
			for i, b in ipairs(r.bars) do
				k += 1
				if r.tr ~= tr then b.Transparency = tr end
				if not hidden then b.Color = col end
				local s = SIDE[i] * r.h
				rimCFs[k] = CFrame.new(p.X + s.X, y, p.Z + s.Z)
			end
			r.tr = tr
		end
		pcall(function() Workspace:BulkMoveTo(rimParts, rimCFs, Enum.BulkMoveMode.FireCFrameChanged) end)
		if target >= 1 then
			rimOn = false
			for _, r in ipairs(rims) do
				for _, b in ipairs(r.bars) do b.Transparency = 1 end
				r.tr = 1
			end
		end
	end)
end

---------------------------------------------------------------------------------------------------------------------
-- test-only side camera (creator / test-alt)
---------------------------------------------------------------------------------------------------------------------
local CREATOR_ID = 0 --[[ID]]
if player.UserId == CREATOR_ID or player.Name == "test-alt" then
	local camCF = nil
	camOn = function(on)
		local cam = Workspace.CurrentCamera
		if not cam then return end
		pcall(function() RunService:UnbindFromRenderStep("ClosingPillarsTestCam") end)
		if not on then camCF = nil cam.CameraType = Enum.CameraType.Custom return end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local mid = arena:FindFirstChild("MiddlePillar")
		if not (root and mid) then return end
		local c = mid:GetPivot().Position
		local p = root.Position
		local inward = Vector3.new(c.X - p.X, 0, c.Z - p.Z)
		if inward.Magnitude < 1 then return end
		inward = inward.Unit
		local side = Vector3.new(-inward.Z, 0, inward.X)
		local at = p + inward * 30 - Vector3.new(0, 10, 0)
		camCF = CFrame.lookAt(p + side * 95 - inward * 25 + Vector3.new(0, 45, 0), at)
		cam.CameraType = Enum.CameraType.Scriptable
		-- after every other camera script, every frame, so nothing pulls it back while it is on
		RunService:BindToRenderStep("ClosingPillarsTestCam", Enum.RenderPriority.Last.Value + 1, function()
			if camCF then
				if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
				cam.CFrame = camCF
			end
		end)
	end
end
