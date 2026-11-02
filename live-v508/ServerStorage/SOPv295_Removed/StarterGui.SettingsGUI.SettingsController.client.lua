--__UIWRAP__
local __ok, __err = pcall(function()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
-- v268 (bug sweep): the place's own GlobalShadows, read BEFORE anything here changes Lighting. Low Detail (wired below)
-- turns shadows off at once when it is already on at start, so reading it later (as v266 did) saved "off" as the place's
-- value and shadows never came back for that session. Kept on Lighting so a re-run of this script reads the same value.
local PLACE_SHADOWS = Lighting:GetAttribute("SOPPlaceShadows")
if type(PLACE_SHADOWS) ~= "boolean" then
	PLACE_SHADOWS = Lighting.GlobalShadows
	pcall(function() Lighting:SetAttribute("SOPPlaceShadows", PLACE_SHADOWS) end)
end
local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui"):WaitForChild("SettingsGUI", 10) or game:GetService("StarterGui"):WaitForChild("SettingsGUI")
local settingsFrame = gui:WaitForChild("Holder"):WaitForChild("Main"):WaitForChild("Settings")
local visualsRoot = settingsFrame:WaitForChild("Visuals"):WaitForChild("Settings")
local miscRoot = settingsFrame:WaitForChild("Misc"):WaitForChild("Settings")
local audioRoot = settingsFrame:WaitForChild("Audio"):WaitForChild("Settings")
local accessSec = settingsFrame:FindFirstChild("Accessibility")
local accessRoot = accessSec and accessSec:FindFirstChild("Settings")

local ON_BG = Color3.fromRGB(76, 200, 120)
local ON_BALL = Color3.fromRGB(255, 255, 255)
local OFF_BG = Color3.fromRGB(120, 132, 156)
local OFF_BALL = Color3.fromRGB(238, 242, 250)
local TWEEN_INFO = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function paintToggle(slider, on)
	if not slider then return end
	local ball = slider:FindFirstChild("Ball")
	if ball then ball.AnchorPoint = Vector2.new(0.5, 0.5) end
	TweenService:Create(slider, TWEEN_INFO, {BackgroundColor3 = on and ON_BG or OFF_BG}):Play()
	if ball then
		TweenService:Create(ball, TWEEN_INFO, {
			BackgroundColor3 = on and ON_BALL or OFF_BALL,
			Position = on and UDim2.new(0.82, 0, 0.5, 0) or UDim2.new(0.18, 0, 0.5, 0)
		}):Play()
	end
end

local function bindToggle(frame, attrName, onChange)
	if not frame then return end
	local slider = frame:FindFirstChild("Slider")
	local btn = slider and slider:FindFirstChild("Button")
	if not btn then return end
	local function refresh()
		local v = player:GetAttribute(attrName)
		if v == nil then v = false end
		paintToggle(slider, v)
		if onChange then onChange(v) end
	end
	btn.MouseButton1Click:Connect(function()
		local cur = player:GetAttribute(attrName) or false
		player:SetAttribute(attrName, not cur)
	end)
	player:GetAttributeChangedSignal(attrName):Connect(refresh)
	refresh()
end

local function bindCycle(frame, attrName, options, onChange)
	if not frame then return end
	local sb = frame:FindFirstChild("SettingButton")
	local btn = sb and sb:FindFirstChild("Button")
	local label = sb and sb:FindFirstChild("SettingValue")
	if not btn or not label then return end
	local function indexOf(v)
		for i, o in ipairs(options) do if o == v then return i end end
		return 1
	end
	local function refresh()
		local v = player:GetAttribute(attrName) or options[1]
		label.Text = tostring(v)
		if onChange then onChange(v) end
	end
	btn.MouseButton1Click:Connect(function()
		local cur = player:GetAttribute(attrName) or options[1]
		local i = indexOf(cur)
		local nextV = options[(i % #options) + 1]
		player:SetAttribute(attrName, nextV)
	end)
	player:GetAttributeChangedSignal(attrName):Connect(refresh)
	refresh()
end

local function bindVolumeSlider(frame, attrName, onChange)
	if not frame then return end
	local sc = frame:FindFirstChild("SliderContainer")
	local main = sc and sc:FindFirstChild("SliderMain")
	local bg = main and main:FindFirstChild("SliderBackground")
	local pivot = main and main:FindFirstChild("SliderPivot")
	local valueLabel = sc and sc:FindFirstChild("SliderValue")
	local muted = frame:FindFirstChild("MutedContainer")
	local iconContainer = frame:FindFirstChild("IconContainer")
	local muteBtn = iconContainer and iconContainer:FindFirstChild("Button")
	if not (main and bg and pivot) then return end
	local function paint()
		local v = player:GetAttribute(attrName)
		if v == nil then v = 1 end
		v = math.clamp(v, 0, 1)
		bg.Size = UDim2.new(v, 0, 1, 0)
		pivot.Position = UDim2.new(v, 0, 0.5, 0)
		if valueLabel then valueLabel.Text = tostring(math.floor(v * 100 + 0.5)) end
		if muted then muted.Visible = (v <= 0.001) end
		if onChange then onChange(v) end
	end
	local dragging = false
	local function setFromMouseX(mx)
		local absPos = main.AbsolutePosition.X
		local absSize = main.AbsoluteSize.X
		if absSize <= 0 then return end
		local rel = math.clamp((mx - absPos) / absSize, 0, 1)
		player:SetAttribute(attrName, rel)
	end
	local overlay = main:FindFirstChild("__DragOverlay")
	if not overlay then
		overlay = Instance.new("TextButton")
		overlay.Name = "__DragOverlay"
		overlay.BackgroundTransparency = 1
		overlay.Text = ""
		overlay.Size = UDim2.new(1, 20, 1, 20)
		overlay.Position = UDim2.new(0, -10, 0, -10)
		overlay.ZIndex = (pivot.ZIndex or 1) + 1
		overlay.AutoButtonColor = false
		overlay.Parent = main
	end
	overlay.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromMouseX(input.Position.X)
		end
	end)
	overlay.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromMouseX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	if muteBtn then
		muteBtn.MouseButton1Click:Connect(function()
			local cur = player:GetAttribute(attrName) or 1
			if cur > 0.001 then
				player:SetAttribute("__preMute_" .. attrName, cur)
				player:SetAttribute(attrName, 0)
			else
				local restore = player:GetAttribute("__preMute_" .. attrName) or 1
				player:SetAttribute(attrName, restore)
			end
		end)
	end
	player:GetAttributeChangedSignal(attrName):Connect(paint)
	paint()
end

local function bindSegmentedSlider(frame, attrName, minVal, maxVal, steps, onChange)
	if not frame then return end
	local sc = frame:FindFirstChild("SliderContainer")
	local main = sc and sc:FindFirstChild("SliderMain")
	local valueLabel = sc and sc:FindFirstChild("SliderValue")
	if not main then return end
	local ACTIVE_COLOR = Color3.fromRGB(60, 180, 60)
	local INACTIVE_COLOR = Color3.fromRGB(50, 55, 70)
	local function paint()
		local v = player:GetAttribute(attrName)
		if v == nil then v = 1 end
		local stepIndex = math.clamp(math.floor((v - minVal) / ((maxVal - minVal) / steps) + 0.5) + 1, 1, steps)
		for i = 1, steps do
			local cell = main:FindFirstChild(tostring(i))
			if cell then
				local color = (i <= stepIndex) and ACTIVE_COLOR or INACTIVE_COLOR
				if cell:IsA("Frame") then cell.BackgroundColor3 = color
				elseif cell:IsA("ImageLabel") then cell.BackgroundColor3 = color end
			end
		end
		if valueLabel then valueLabel.Text = string.format("%d%%", math.floor(v * 100 + 0.5)) end
		if onChange then onChange(v) end
	end
	for i = 1, steps do
		local cell = main:FindFirstChild(tostring(i))
		if cell then
			local btn = cell:FindFirstChild("Button")
			if btn then
				btn.MouseButton1Click:Connect(function()
					local newVal = minVal + (i - 1) * ((maxVal - minVal) / (steps - 1))
					player:SetAttribute(attrName, math.clamp(newVal, minVal, maxVal))
				end)
			end
		end
	end
	player:GetAttributeChangedSignal(attrName):Connect(paint)
	paint()
end

-- Effects
-- v268 (bug sweep): Low Detail and Visual Effects Off both switch world effects off and each remembers the effect's own
-- state. When the other one already switched it off, its remembered state (not the current "off") is the real one, and
-- turning one setting off no longer switches effects back on while the other is still on.
-- v27x (bug sweep): each remembered "original" state is forgotten once it is restored, so a later Low Detail / Visual
-- Effects Off cycle remembers the state the effect has THEN (it used to restore the first cycle's state forever).
local function fxOrig(d, otherAttr, otherSetting)
	local o = d:GetAttribute(otherAttr)
	if o ~= nil and player:GetAttribute(otherSetting) == true then return o end
	return d.Enabled
end
local savedLighting = {}
-- v274 (bug sweep): SurfaceAppearances Low Detail takes off, with the part each came from, so turning Low Detail off
-- puts them back (it never did: kit wings / skins stayed untextured for the rest of that life).
local removedSA = {}
local function applyLowDetail(on)
	pcall(function()
		local ugs = UserSettings():GetService("UserGameSettings")
		ugs.SavedQualityLevel = on and Enum.SavedQualitySetting.QualityLevel1 or Enum.SavedQualitySetting.Automatic
	end)
	if on then
		if not savedLighting.GlobalShadows then
			savedLighting.GlobalShadows = Lighting.GlobalShadows
			savedLighting.Technology = Lighting.Technology
			savedLighting.EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale
			savedLighting.EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale
		end
		Lighting.GlobalShadows = false
		pcall(function() Lighting.Technology = Enum.Technology.Compatibility end)
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
	else
		if savedLighting.GlobalShadows ~= nil then
			Lighting.GlobalShadows = savedLighting.GlobalShadows
			pcall(function() Lighting.Technology = savedLighting.Technology end)
			Lighting.EnvironmentDiffuseScale = savedLighting.EnvironmentDiffuseScale
			Lighting.EnvironmentSpecularScale = savedLighting.EnvironmentSpecularScale
		end
	end
	local atmos = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmos then
		if on then
			if not savedLighting.AtmosDensity then savedLighting.AtmosDensity = atmos.Density; savedLighting.AtmosGlare = atmos.Glare; savedLighting.AtmosHaze = atmos.Haze end
			atmos.Density = 0; atmos.Glare = 0; atmos.Haze = 0
		else
			if savedLighting.AtmosDensity ~= nil then atmos.Density = savedLighting.AtmosDensity; atmos.Glare = savedLighting.AtmosGlare; atmos.Haze = savedLighting.AtmosHaze end
		end
	end
	for _, fx in ipairs(Lighting:GetChildren()) do
		if fx:IsA("PostEffect") then
			if on then
				if fx:GetAttribute("__origEnabled") == nil then fx:SetAttribute("__origEnabled", fx.Enabled) end
				fx.Enabled = false
			else
				local orig = fx:GetAttribute("__origEnabled")
				if orig ~= nil then fx.Enabled = orig; fx:SetAttribute("__origEnabled", nil) end -- forget it once restored (stale-marker fix)
			end
		end
	end
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
			if on then
				if d:GetAttribute("__origEnabled_LD") == nil then d:SetAttribute("__origEnabled_LD", fxOrig(d, "__origEnabled", "DisableVisualEffects")) end
				pcall(function() d.Enabled = false end)
			else
				local orig = d:GetAttribute("__origEnabled_LD")
				-- v268: Visual Effects Off still on keeps it off (it used to come back on here)
				if orig ~= nil then
					if player:GetAttribute("DisableVisualEffects") ~= true then pcall(function() d.Enabled = orig end)
					elseif d:GetAttribute("__origEnabled") == nil then d:SetAttribute("__origEnabled", orig) end -- VFX Off now holds it
					d:SetAttribute("__origEnabled_LD", nil) -- forget it, so the next cycle remembers the state it has THEN
				end
			end
		elseif d:IsA("Decal") or d:IsA("Texture") then
			if on then
				if d:GetAttribute("__origTrans_LD") == nil then d:SetAttribute("__origTrans_LD", d.Transparency) end
				d.Transparency = 1
			else
				local orig = d:GetAttribute("__origTrans_LD")
				if orig ~= nil then d.Transparency = orig; d:SetAttribute("__origTrans_LD", nil) end
			end
		elseif d:IsA("SurfaceAppearance") then
			if on then
				if d:GetAttribute("__origParent_LD") == nil then d:SetAttribute("__origParent_LD", d.Parent:GetFullName()) end
				table.insert(removedSA, { d, d.Parent })
				d.Parent = nil
			end
		end
	end
	if not on and #removedSA > 0 then
		for _, e in ipairs(removedSA) do
			local sa, parent = e[1], e[2]
			pcall(function()
				if parent and parent:IsDescendantOf(game) and sa.Parent == nil then
					sa.Parent = parent
					sa:SetAttribute("__origParent_LD", nil)
				end
			end)
		end
		table.clear(removedSA)
	end
	pcall(function()
		local terrain = Workspace.Terrain
		if on then
			if not savedLighting.TerrainDecoration then savedLighting.TerrainDecoration = terrain.Decoration; savedLighting.TerrainWaterWaveSize = terrain.WaterWaveSize; savedLighting.TerrainWaterReflectance = terrain.WaterReflectance end
			terrain.Decoration = false; terrain.WaterWaveSize = 0; terrain.WaterReflectance = 0
		else
			if savedLighting.TerrainDecoration ~= nil then terrain.Decoration = savedLighting.TerrainDecoration; terrain.WaterWaveSize = savedLighting.TerrainWaterWaveSize; terrain.WaterReflectance = savedLighting.TerrainWaterReflectance end
		end
	end)
end

local function applyDisableFx(on)
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") or d:IsA("Explosion") then
			if on then
				if d:GetAttribute("__origEnabled") == nil then d:SetAttribute("__origEnabled", fxOrig(d, "__origEnabled_LD", "LowDetailMode")) end
				pcall(function() d.Enabled = false end)
			else
				local orig = d:GetAttribute("__origEnabled")
				-- v268: Low Detail still on keeps it off (it used to come back on here)
				if orig ~= nil then
					if player:GetAttribute("LowDetailMode") ~= true then pcall(function() d.Enabled = orig end)
					elseif d:GetAttribute("__origEnabled_LD") == nil then d:SetAttribute("__origEnabled_LD", orig) end -- Low Detail now holds it
					d:SetAttribute("__origEnabled", nil) -- forget it, so the next cycle remembers the state it has THEN
				end
			end
		end
	end
end

-- v268 (bug sweep): an effect that appears while Low Detail / Visual Effects Off is on (a respawned body's trails and
-- auras, a new round's map effects) used to be switched off WITHOUT remembering its own state, so turning the setting
-- back off never switched it on again. Its real state is now kept the same way applyLowDetail / applyDisableFx keep it.
-- Read one defer later, after the script that made it has finished setting it up (a burst emitter made with
-- Enabled = false stays off; it is never assumed on).
local function fxOffNew(d)
	if not d.Parent then return end
	local ld = player:GetAttribute("LowDetailMode") == true
	local df = player:GetAttribute("DisableVisualEffects") == true
	if not (ld or df) then return end
	local cur = d.Enabled
	if ld and d:GetAttribute("__origEnabled_LD") == nil then d:SetAttribute("__origEnabled_LD", cur) end
	if df and d:GetAttribute("__origEnabled") == nil then d:SetAttribute("__origEnabled", cur) end
	d.Enabled = false
end
Workspace.DescendantAdded:Connect(function(d)
	if player:GetAttribute("DisableVisualEffects") or player:GetAttribute("LowDetailMode") then
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
			task.defer(function() pcall(fxOffNew, d) end)
		end
	end
end)

local function applyDisableChat(on)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, not on) end)
end

local function applyTradeRequest(v) end

local afkGui = nil
local function ensureAfkGui()
	local char = player.Character
	if not char then return end
	local head = char:FindFirstChild("Head")
	if not head then return end
	if afkGui and afkGui.Parent == head then return end
	if afkGui then pcall(function() afkGui:Destroy() end) end
	afkGui = Instance.new("BillboardGui")
	afkGui.Name = "AFKIndicator"
	afkGui.Adornee = head
	afkGui.Size = UDim2.new(0, 150, 0, 46)
	afkGui.StudsOffset = Vector3.new(0, 3.2, 0)
	afkGui.AlwaysOnTop = true
	afkGui.LightInfluence = 0
	-- pill badge background
	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.fromScale(0.86, 0.82)
	pill.BackgroundColor3 = Color3.fromRGB(28, 22, 48)
	pill.BackgroundTransparency = 0.1
	pill.BorderSizePixel = 0
	pill.Parent = afkGui
	local pillCorner = Instance.new("UICorner")
	pillCorner.CornerRadius = UDim.new(1, 0)
	pillCorner.Parent = pill
	local pillStroke = Instance.new("UIStroke")
	pillStroke.Thickness = 2.5
	pillStroke.Color = Color3.fromRGB(255, 210, 60)
	pillStroke.Parent = pill
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Text = "\u{1F319} AFK"
	lbl.TextColor3 = Color3.fromRGB(255, 224, 130)
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.Parent = pill
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = lbl
	local ts = Instance.new("UITextSizeConstraint")
	ts.MaxTextSize = 22
	ts.MinTextSize = 10
	ts.Parent = lbl
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = lbl
	afkGui.Parent = head
end

local function applyAFK(on)
	if on then ensureAfkGui()
	else if afkGui then pcall(function() afkGui:Destroy() end); afkGui = nil end end
	task.spawn(function()
		local ev = ReplicatedStorage:WaitForChild("SettingsUpdate", 5)
		if ev then ev:FireServer("AFKMode", on and true or false) end
	end)
end

player.CharacterAdded:Connect(function()
	task.wait(0.5)
	if player:GetAttribute("AFKMode") then ensureAfkGui() end
end)

local function applyUIScale(v)
	local uiScale = gui:FindFirstChild("UIScale")
	if uiScale and uiScale:IsA("UIScale") then uiScale.Scale = v end
end

local function applyGameVolume(_v)
	-- v27x (bug sweep): Game Volume is the GameVolume attribute (bindVolumeSlider sets it), which SoundManager multiplies
	-- into every sound. Roblox's SoundService has no Volume property, so the old write here only ever threw inside a pcall.
end

local function applyMusicVolume(v)
	local group = SoundService:FindFirstChild("Music") or SoundService:FindFirstChild("MusicGroup")
	if group and (group:IsA("SoundGroup") or group:IsA("Sound")) then
		group.Volume = v
	else
		for _, s in ipairs(SoundService:GetDescendants()) do
			if s:IsA("Sound") and (s.Looped or s.Name:lower():find("music")) then s.Volume = v end
		end
	end
end

-- Wire everything
bindToggle(visualsRoot:FindFirstChild("LowDetailMode"), "LowDetailMode", applyLowDetail)
bindToggle(visualsRoot:FindFirstChild("DisableVisualEffects"), "DisableVisualEffects", applyDisableFx)
bindToggle(visualsRoot:FindFirstChild("CameraShake"), "CameraShake", function(on) end)
bindToggle(visualsRoot:FindFirstChild("ReducedMotion"), "ReducedMotion", function(on) end)
bindToggle(miscRoot:FindFirstChild("DisableGlobalMessages"), "DisableGlobalMessages", applyDisableChat)
bindToggle(miscRoot:FindFirstChild("AFKMode"), "AFKMode", applyAFK)
bindCycle(miscRoot:FindFirstChild("TradeRequest"), "TradeRequest", {"All", "Friends", "None"}, applyTradeRequest)
bindVolumeSlider(audioRoot:FindFirstChild("GameVolume"), "GameVolume", applyGameVolume)
bindVolumeSlider(audioRoot:FindFirstChild("MusicVolume"), "MusicVolume", applyMusicVolume)
if accessRoot then
	bindSegmentedSlider(accessRoot:FindFirstChild("UIScale"), "UIScaleSetting", 0.5, 1.5, 9, applyUIScale)
end

-- Close button
local closeBtn = gui:WaitForChild("Holder"):WaitForChild("CloseButton")
if closeBtn and closeBtn:IsA("GuiButton") then
	closeBtn.MouseButton1Click:Connect(function()
		gui.Enabled = false
	end)
end

-- Set defaults
if player:GetAttribute("GameVolume") == nil then player:SetAttribute("GameVolume", 1) end
if player:GetAttribute("MusicVolume") == nil then player:SetAttribute("MusicVolume", 1) end
if player:GetAttribute("TradeRequest") == nil then player:SetAttribute("TradeRequest", "All") end
if player:GetAttribute("UIScaleSetting") == nil then player:SetAttribute("UIScaleSetting", 1) end
if player:GetAttribute("CameraShake") == nil then player:SetAttribute("CameraShake", true) end
if player:GetAttribute("ReducedMotion") == nil then player:SetAttribute("ReducedMotion", false) end
if player:GetAttribute("UISounds") == nil then player:SetAttribute("UISounds", true) end -- v252: Settings "UI Sounds" (menu sounds), on by default

-- ===== v266 (lane A, Oct 15 2026): Settings expansion. Every new setting is a player attribute (saved through the same
-- SettingsUpdate path, DataManager v266 allowlist); nil (older saves) = the default below. All of it is client-side only.
if player:GetAttribute("SFXVolume") == nil then player:SetAttribute("SFXVolume", 1) end
if player:GetAttribute("UIVolume") == nil then player:SetAttribute("UIVolume", 1) end
if player:GetAttribute("Shadows") == nil then player:SetAttribute("Shadows", true) end
if player:GetAttribute("ParticleQuality") == nil then player:SetAttribute("ParticleQuality", "High") end
if player:GetAttribute("ShowStats") == nil then player:SetAttribute("ShowStats", false) end
if player:GetAttribute("ButtonSize") == nil then player:SetAttribute("ButtonSize", "Normal") end
if player:GetAttribute("HotbarSize") == nil then player:SetAttribute("HotbarSize", "Normal") end
if player:GetAttribute("ShiftLockButton") == nil then player:SetAttribute("ShiftLockButton", true) end

-- Effects Volume: every game sound in the world (hits, items, splashes, footsteps...) plays through one local SoundGroup;
-- SoundManager's own effect sounds multiply by SFXVolume and its menu sounds by UIVolume (music has its own slider).
local fxGroup = SoundService:FindFirstChild("SOPEffects")
if not (fxGroup and fxGroup:IsA("SoundGroup")) then
	fxGroup = Instance.new("SoundGroup")
	fxGroup.Name = "SOPEffects"
	fxGroup.Parent = SoundService
end
local function vol01(a) local v = player:GetAttribute(a) if type(v) ~= "number" then return 1 end return math.clamp(v, 0, 1) end
local function applySFXVolume() fxGroup.Volume = vol01("SFXVolume") end
local function groupSound(s)
	if not s:IsA("Sound") or s.SoundGroup ~= nil then return end
	if string.find(string.lower(s.Name), "music", 1, true) then return end
	pcall(function() s.SoundGroup = fxGroup end)
end
for _, d in ipairs(Workspace:GetDescendants()) do if d:IsA("Sound") then groupSound(d) end end
Workspace.DescendantAdded:Connect(function(d) if d:IsA("Sound") then groupSound(d) end end)
applySFXVolume()
player:GetAttributeChangedSignal("SFXVolume"):Connect(applySFXVolume)
-- UI Volume 0 is the same as UI Sounds off; moving it up turns UI Sounds back on (one control, no stuck-off state)
player:GetAttributeChangedSignal("UIVolume"):Connect(function()
	if vol01("UIVolume") > 0.001 and player:GetAttribute("UISounds") == false then player:SetAttribute("UISounds", true) end
end)

-- Shadows: Lighting.GlobalShadows locally (Low Detail Mode also turns them off; turning either back on restores the place's own value)
local placeShadows = PLACE_SHADOWS -- v268: read at the top, before Low Detail could change it
local function applyShadows()
	local want = placeShadows and player:GetAttribute("Shadows") ~= false and player:GetAttribute("LowDetailMode") ~= true
	pcall(function() Lighting.GlobalShadows = want end)
end
player:GetAttributeChangedSignal("Shadows"):Connect(applyShadows)
player:GetAttributeChangedSignal("LowDetailMode"):Connect(function() task.defer(applyShadows) end)
applyShadows()

-- Particles: Low = every particle emitter in the world runs at 40% of its rate (auras, sparkles, smoke, trails of dust);
-- High = their own rate. The original rate is kept on the emitter and put back.
local PQ_LOW = 0.4
local function pqOne(d)
	if not d:IsA("ParticleEmitter") then return end
	local low = player:GetAttribute("ParticleQuality") == "Low"
	local orig = d:GetAttribute("__origRate_PQ")
	if low then
		if orig == nil then orig = d.Rate d:SetAttribute("__origRate_PQ", orig) end
		pcall(function() d.Rate = orig * PQ_LOW end)
	elseif orig ~= nil then
		pcall(function() d.Rate = orig end)
		d:SetAttribute("__origRate_PQ", nil)
	end
end
local function applyParticles() for _, d in ipairs(Workspace:GetDescendants()) do pqOne(d) end end
Workspace.DescendantAdded:Connect(function(d)
	if d:IsA("ParticleEmitter") and player:GetAttribute("ParticleQuality") == "Low" then task.defer(pqOne, d) end
end)
player:GetAttributeChangedSignal("ParticleQuality"):Connect(applyParticles)
applyParticles()

-- Show FPS & Ping: a small white pill (ink outline) at the top right, under Roblox's top bar
local statsGui, statsConn = nil, nil
do -- this script re-runs if its gui resets on spawn: drop a pill left by the previous run (its updater died with it)
	local pg0 = player:FindFirstChildOfClass("PlayerGui")
	local old = pg0 and pg0:FindFirstChild("SOPStats")
	if old then old:Destroy() end
end
local function applyShowStats()
	local on = player:GetAttribute("ShowStats") == true
	if not on then
		if statsConn then statsConn:Disconnect() statsConn = nil end
		if statsGui then statsGui:Destroy() statsGui = nil end
		return
	end
	if statsGui then return end
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	statsGui = Instance.new("ScreenGui")
	statsGui.Name = "SOPStats"
	statsGui.ResetOnSpawn = false
	statsGui.DisplayOrder = 60
	statsGui.IgnoreGuiInset = false
	local pill = Instance.new("Frame")
	pill.Name = "StatsPill"
	pill.AnchorPoint = Vector2.new(1, 0)
	pill.Position = UDim2.new(1, -14, 0, 10)
	pill.Size = UDim2.fromOffset(136, 30)
	pill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	pill.Parent = statsGui
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 15) c.Parent = pill
	local st = Instance.new("UIStroke") st.Thickness = 3 st.Color = Color3.fromRGB(21, 19, 31) st.Parent = pill
	local lbl = Instance.new("TextLabel")
	lbl.Name = "StatsText"
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextSize = 16
	lbl.TextColor3 = Color3.fromRGB(28, 36, 74)
	lbl.Text = "-- FPS | -- ms"
	lbl.Parent = pill
	statsGui.Parent = pg
	local frames, acc = 0, 0
	statsConn = game:GetService("RunService").RenderStepped:Connect(function(dt)
		frames += 1
		acc += dt
		if acc >= 0.5 then
			local fps = math.floor(frames / acc + 0.5)
			frames, acc = 0, 0
			local okP, ping = pcall(function() return player:GetNetworkPing() end)
			local ms = (okP and type(ping) == "number") and math.floor(ping * 1000 + 0.5) or nil
			lbl.Text = fps .. " FPS | " .. (ms and (ms .. " ms") or "-- ms")
			lbl.TextColor3 = (fps < 30 or (ms and ms > 200)) and Color3.fromRGB(226, 60, 60) or Color3.fromRGB(28, 36, 74)
		end
	end)
end
player:GetAttributeChangedSignal("ShowStats"):Connect(applyShowStats)
applyShowStats()

-- v47: settings are saved now. Once the save has loaded (the server sets the saved values as attributes, which re-apply through
-- the bindings above), every change is sent to the server (debounced) and kept in the player's save.
task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("SettingsUpdate", 30)
	if not ev then return end
	local t0 = os.clock()
	while not player:GetAttribute("DataLoaded") and os.clock() - t0 < 60 do task.wait(0.5) end
	task.wait(1.5)
	local SAVED = { "GameVolume", "MusicVolume", "UIScaleSetting", "CameraShake", "ReducedMotion", "LowDetailMode", "DisableVisualEffects", "DisableGlobalMessages", "TradeRequest", "UISounds", -- v252: + UISounds
		"SFXVolume", "UIVolume", "Shadows", "ParticleQuality", "ShowStats", "ButtonSize", "HotbarSize", "ShiftLockButton" } -- v266
	for _, k in ipairs(SAVED) do
		local seq = 0
		player:GetAttributeChangedSignal(k):Connect(function()
			seq += 1
			local my = seq
			task.delay(0.6, function()
				if my == seq then ev:FireServer(k, player:GetAttribute(k)) end
			end)
		end)
	end
end)

end)
if not __ok then game.ReplicatedStorage:SetAttribute('UIError', tostring(__err)) end
