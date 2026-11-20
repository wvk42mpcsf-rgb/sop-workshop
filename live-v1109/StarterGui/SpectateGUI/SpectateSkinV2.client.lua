-- SpectateSkinV2 (assistant, Nov 9 2026, SOP Test overnight bug lane): the spectate bar in the white / navy / gold panel look.
-- LOOK-ONLY, like the old SpectateSkin (now Disabled): SpectateController still owns every behaviour (targets, camera, arrows,
-- auto-switch when the watched fighter is knocked out). This script restyles Main / Status / TargetName / PrevBtn / NextBtn /
-- ExitBtn once, and adds a blessing line under the name (rarity colour) read from the controller's Main attribute "TargetKey".
-- Arrows: white round buttons with a navy chevron, a soft hover and a press squish. Q / E (and gamepad L1 / R1) also flip targets.
-- ROLLBACK: SpectateGUI.SpectateSkinV2.Disabled = true and SpectateGUI.SpectateSkin.Disabled = false.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local screen = script.Parent
local main = screen:WaitForChild("Main", 5)
if not main then return end
local status = main:WaitForChild("Status", 5)
local targetLabel = main:WaitForChild("TargetName", 5)
local prevBtn = main:WaitForChild("PrevBtn", 5)
local nextBtn = main:WaitForChild("NextBtn", 5)
local exitBtn = main:WaitForChild("ExitBtn", 5)
if not (status and targetLabel and prevBtn and nextBtn and exitBtn) then return end
if main:FindFirstChild("V2Face") or main:FindFirstChild("SkinFace") then return end

local function hex(s) return Color3.fromHex(s) end
local WHITE, INNER, NAVY, SLATE, GOLD, GOLDL, LINE = hex("FFFFFF"), hex("F3F6FB"), hex("1E2A4A"), hex("5A6785"), hex("F5B73B"), hex("FFD67A"), hex("DCE2EC")
local FONT = Enum.Font.FredokaOne
local RAR = { COMMON = hex("9AA8BF"), RARE = hex("3D8BFF"), EPIC = hex("A259FF"), LEGENDARY = hex("FFB300"), MYTHICAL = hex("FF4D6D"), CELESTIAL = hex("36D6E7") }
local RTEXT = { COMMON = hex("6E7C96"), RARE = hex("2F74DB"), EPIC = hex("8A3FE6"), LEGENDARY = hex("D68F00"), MYTHICAL = hex("E8385A"), CELESTIAL = hex("1AA9BA") }
local RNAME = { COMMON = "Common", RARE = "Rare", EPIC = "Epic", LEGENDARY = "Legendary", MYTHICAL = "Mythical", CELESTIAL = "Celestial" }

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function strokeOf(o) for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") then return c end end return nil end
local function tw(o, t, props, style) local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props) x:Play() return x end
local function reduced() return player:GetAttribute("ReducedMotion") == true end

local rarityOf = {}
pcall(function()
	local Catalog = require(RS:WaitForChild("BlessingCatalog", 5))
	for _, b in ipairs(Catalog.List) do rarityOf[b.name] = b.rarity end
end)
local okI, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 5)) end)
local function ic(n) local ok, v = pcall(function() return (okI and Icons) and Icons.get(n) or "" end) return ok and v or "" end

screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local W, H = 470, 108
main.Size = UDim2.fromOffset(W, H)
main.Position = UDim2.new(0.5, 0, 1, -26)
main.BackgroundTransparency = 1
for _, c in ipairs(main:GetChildren()) do if c:IsA("UIStroke") then c.Enabled = false end end

-- soft navy shadow + white card with a pearl inner band
local shadow = new("Frame", { Name = "V2Shadow", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = NAVY,
	BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 1, Active = false }, main)
corner(shadow, 26)
local face = new("Frame", { Name = "V2Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2, Active = false }, main)
corner(face, 24)
new("UIStroke", { Color = LINE, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, face)
local band = new("Frame", { Name = "Inner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.new(1, -150, 1, -34),
	BackgroundColor3 = INNER, BorderSizePixel = 0, ZIndex = 3, Active = false }, face)
corner(band, 16)

-- gold status pill on the top edge (Status text from the controller: "SPECTATING (2/5)", "LOADING", "TARGET ELIMINATED")
local pill = new("Frame", { Name = "V2Pill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(250, 34),
	BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 5, Active = false }, main)
corner(pill, 17)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(GOLDL, GOLD) }, pill)
new("UIStroke", { Color = WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
status.AnchorPoint = Vector2.new(0.5, 0.5)
status.Position = UDim2.new(0.5, 0, 0, 0)
status.Size = UDim2.fromOffset(226, 24)
status.BackgroundTransparency = 1
status.Font = FONT
status.TextColor3 = NAVY
status.TextScaled = true
status.ZIndex = 6
do
	local s = strokeOf(status) if s then s.Enabled = false end
	local c = status:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, status)
	c.MaxTextSize = 19 c.MinTextSize = 11
end

-- the name (navy, big) and the blessing line under it
targetLabel.AnchorPoint = Vector2.new(0.5, 0.5)
targetLabel.Position = UDim2.new(0.5, 0, 0.5, -3)
targetLabel.Size = UDim2.new(1, -170, 0, 36)
targetLabel.BackgroundTransparency = 1
targetLabel.Font = FONT
targetLabel.TextColor3 = NAVY
targetLabel.TextScaled = true
targetLabel.ZIndex = 6
do
	local s = strokeOf(targetLabel) if s then s.Enabled = false end
	local c = targetLabel:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, targetLabel)
	c.MaxTextSize = 30 c.MinTextSize = 14
end
local bRow = new("Frame", { Name = "V2Blessing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 26), Size = UDim2.fromOffset(240, 22),
	BackgroundTransparency = 1, ZIndex = 6, Active = false, Visible = false }, main)
local dot = new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(10, 10),
	BackgroundColor3 = RAR.COMMON, BorderSizePixel = 0, ZIndex = 7, Active = false }, bRow)
corner(dot, 5)
local bText = new("TextLabel", { Name = "Text", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.new(1, -16, 1, 0),
	BackgroundTransparency = 1, Font = FONT, TextSize = 17, TextColor3 = SLATE, TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 7 }, bRow)

-- arrows: white round buttons, navy chevron, hover lift + press squish
local function arrow(b, left)
	b.AnchorPoint = Vector2.new(left and 0 or 1, 0.5)
	b.Position = UDim2.new(left and 0 or 1, left and 16 or -16, 0.5, 6)
	b.Size = UDim2.fromOffset(54, 54)
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.Text = ""
	b.ZIndex = 7
	local s = strokeOf(b) if s then s.Enabled = false end
	local sc = b:FindFirstChildOfClass("UIScale") or new("UIScale", { Scale = 1 }, b)
	local f = new("Frame", { Name = "V2Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 7, Active = false }, b)
	corner(f, 27)
	local st = new("UIStroke", { Color = NAVY, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	local g = new("ImageLabel", { Name = "V2Glyph", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, left and -1 or 1, 0.5, 0),
		Size = UDim2.fromScale(0.56, 0.56), BackgroundTransparency = 1, Image = ic(left and "ui_arrow_l" or "ui_arrow_r"), ImageColor3 = NAVY,
		ScaleType = Enum.ScaleType.Fit, ZIndex = 9, Active = false }, b)
	if g.Image == "" then
		g:Destroy()
		new("TextLabel", { Name = "V2Glyph", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, TextSize = 30, TextColor3 = NAVY,
			Text = left and "<" or ">", ZIndex = 9, Active = false }, b)
	end
	b.MouseEnter:Connect(function() tw(f, 0.12, { BackgroundColor3 = hex("FFF6E2") }) st.Color = GOLD if not reduced() then tw(sc, 0.12, { Scale = 1.06 }) end end)
	b.MouseLeave:Connect(function() tw(f, 0.12, { BackgroundColor3 = WHITE }) st.Color = NAVY tw(sc, 0.12, { Scale = 1 }) end)
	b.MouseButton1Down:Connect(function() if not reduced() then tw(sc, 0.07, { Scale = 0.9 }) end end)
	b.Activated:Connect(function()
		if reduced() then return end
		sc.Scale = 0.9
		tw(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end
arrow(prevBtn, true)
arrow(nextBtn, false)

-- close: small round navy X on the top-right corner
exitBtn.AnchorPoint = Vector2.new(0.5, 0.5)
exitBtn.Position = UDim2.new(1, -6, 0, 2)
exitBtn.Size = UDim2.fromOffset(40, 40)
exitBtn.BackgroundTransparency = 1
exitBtn.AutoButtonColor = false
exitBtn.Text = ""
exitBtn.ZIndex = 9
do
	local s = strokeOf(exitBtn) if s then s.Enabled = false end
	local f = new("Frame", { Name = "V2Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = NAVY, BorderSizePixel = 0, ZIndex = 9, Active = false }, exitBtn)
	corner(f, 20)
	new("UIStroke", { Color = WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	new("TextLabel", { Name = "V2X", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, TextSize = 22, TextColor3 = WHITE, Text = "X",
		ZIndex = 10, Active = false }, exitBtn)
	exitBtn.MouseEnter:Connect(function() tw(f, 0.12, { BackgroundColor3 = hex("2C3C66") }) end)
	exitBtn.MouseLeave:Connect(function() tw(f, 0.12, { BackgroundColor3 = NAVY }) end)
end

-- blessing line: players carry CurrentKit; bots have no blessing (line hidden)
local function blessingFor(key)
	if type(key) ~= "string" or string.sub(key, 1, 1) ~= "P" then return nil end
	local uid = tonumber(string.sub(key, 2))
	local plr = uid and Players:GetPlayerByUserId(uid)
	if not plr then return nil end
	local k = plr:GetAttribute("CurrentKit") or plr:GetAttribute("ActiveKit")
	if type(k) ~= "string" or k == "" or k == "Default" then return nil end
	return k
end
local lastKey = nil
local function refreshBlessing()
	local key = main:GetAttribute("TargetKey")
	local k = blessingFor(key)
	if k then
		local r = rarityOf[k] or "COMMON"
		dot.BackgroundColor3 = RAR[r] or RAR.COMMON
		bText.Text = k .. "  " .. utf8.char(183) .. "  " .. (RNAME[r] or "") .. " Blessing"
		bText.TextColor3 = RTEXT[r] or SLATE
		bRow.Visible = true
		targetLabel.Position = UDim2.new(0.5, 0, 0.5, -5)
	else
		bRow.Visible = false
		targetLabel.Position = UDim2.new(0.5, 0, 0.5, 6)
	end
	if key ~= lastKey then
		lastKey = key
		-- a little pop on the name when the target changes
		if key and not reduced() then
			local sc = targetLabel:FindFirstChildOfClass("UIScale") or new("UIScale", { Scale = 1 }, targetLabel)
			sc.Scale = 0.86
			tw(sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
end
main:GetAttributeChangedSignal("TargetKey"):Connect(refreshBlessing)
targetLabel:GetPropertyChangedSignal("Text"):Connect(refreshBlessing)
refreshBlessing()

-- pill colour follows the state: gold watching, slate looking / loading, pink when the target was knocked out
local function refreshPill()
	local t = string.upper(status.Text or "")
	if string.find(t, "ELIMINATED", 1, true) then
		pill.BackgroundColor3 = hex("FF4D6D") status.TextColor3 = WHITE
		local g = pill:FindFirstChildOfClass("UIGradient") if g then g.Color = ColorSequence.new(hex("FF7A92"), hex("FF4D6D")) end
	elseif string.find(t, "SPECTATING", 1, true) then
		pill.BackgroundColor3 = GOLD status.TextColor3 = NAVY
		local g = pill:FindFirstChildOfClass("UIGradient") if g then g.Color = ColorSequence.new(GOLDL, GOLD) end
	else
		pill.BackgroundColor3 = INNER status.TextColor3 = SLATE
		local g = pill:FindFirstChildOfClass("UIGradient") if g then g.Color = ColorSequence.new(WHITE, INNER) end
	end
end
status:GetPropertyChangedSignal("Text"):Connect(refreshPill)
refreshPill()

-- keyboard / gamepad: Q previous, E next (only while the bar is open and you are not typing)
UIS.InputBegan:Connect(function(input, gp)
	if gp or not screen.Enabled or main.Visible == false then return end
	if player:GetAttribute("InRound") and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		and player.Character:FindFirstChildOfClass("Humanoid").Health > 0 and (player.Character:GetPivot().Position.Y < 300) then return end -- you are fighting: Q/E belong to your blessing
	local b = nil
	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonL1 then b = prevBtn
	elseif input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonR1 then b = nextBtn end
	if b then main:SetAttribute("V2Step", b == prevBtn and -1 or 1) end
end)
