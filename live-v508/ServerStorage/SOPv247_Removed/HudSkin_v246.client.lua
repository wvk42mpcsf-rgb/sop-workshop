-- HudSkin v242 (Tab, lane A, Oct 14 2026: white tiles + colour label chips, red pips, icon hop wave, rolls box, coin glint; see the v242 block below).
-- ROLLBACK v242: ServerStorage.SOPv242_Removed.HudSkin_v241. v243: pips sit inside the tile corner (the tile clips), cash number keeps a gap before +, rolls box laid out like the cash box.
-- HudSkin (Tab, Oct 10 2026, SOP Test v16): the lobby HUD in the shop's look (Pet Simulator style, as approved for the shop).
-- LOOK ONLY, applied at runtime on top of the existing HUD instances: every button, script, name and position stays as it
-- is (OpenShop / OpenRoll / ... still sit on the same ImageButtons; DeviceLayout still lays the grid out; HUDIconAnimator and
-- UIPolishVide still do the hover / press springs on the icons). What it adds:
--   * each grid tile (HUD.Icons.IconPanel x6 + SpectateIconPanel): a saturated 3-stop gradient face with a thick ink outline,
--     a white gloss lip + top gloss, a dark inner bottom band, a hard drop shadow, a slow shine sweep, a gold ring + brighten
--     on hover / gamepad selection;
--   * the labels: FredokaOne, thick ink outline + a hard drop copy (like the shop's titles);
--   * the cash box (HUD.CurrencyContainer.CashBar): the shop's white balance box (ink outline, drop, navy number) and a lime
--     "+" pill, which now opens the shop (it had no click handler before);
--   * the 3 top-left icons (31 / book / face): a soft drop under each; v53: evened outlines, the Free Rolls "!" on its corner,
--     the cash number shortened when long (22.7K) on a copy label (CurrencyUpdater's Amount keeps its binding).
-- ROLLBACK: disable this script (HUD.HudSkin.Enabled = false) - nothing else changes.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local hud = script.Parent
local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local function hex(s) return Color3.fromHex(s) end
local INK = rgb(21, 19, 31)
local NAVY = rgb(27, 31, 59)
local WHITE = Color3.new(1, 1, 1)
local GOLD = hex("FFE23A")
local FONT = Enum.Font.FredokaOne
local function reduced() return player:GetAttribute("ReducedMotion") == true end

-- palette by the tile's label (top, middle, bottom of the gradient)
local LOOK = {
	pass = { "E3A6FF", "B26BF7", "7F3BE0" },
	blessings = { "9BDCFF", "4FAAF8", "2F7FD0" },
	shop = { "FFDA4A", "FFAA1F", "FF7F0A" },
	roll = { "FF9A88", "F2483F", "C21A31" },
	settings = { "FFFFFF", "E7EAF2", "B8BECD" },
	items = { "B6F55C", "62D43C", "2DAE38" },
	spectate = { "FFE76A", "FFC423", "F29A0B" },
}
local FALLBACK = { "9FD8FF", "5AAEF5", "3384D0" }

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function frame(parent, props)
	props.BackgroundTransparency = props.BackgroundTransparency or (props.BackgroundColor3 and 0 or 1)
	props.BorderSizePixel = 0
	return new("Frame", props, parent)
end
local function seq3(c)
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, hex(c[1])), ColorSequenceKeypoint.new(0.55, hex(c[2])), ColorSequenceKeypoint.new(1, hex(c[3])) })
end
local function tween(o, t, props, style, dir, rep, rev, delay)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, rep or 0, rev or false, delay or 0), props)
	tw:Play()
	return tw
end
local function padOf(o)
	local p = o:FindFirstChildOfClass("UIPadding")
	if not p then return 0, 0, 0, 0 end
	return p.PaddingLeft.Offset, p.PaddingTop.Offset, p.PaddingRight.Offset, p.PaddingBottom.Offset
end
-- gloss: 3 px white lip + soft white top 45%
local function gloss(parent, h, r, z)
	local f = frame(parent, { Name = "SkinGloss", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z })
	new("UICorner", { CornerRadius = UDim.new(0, r) }, f)
	local a = math.clamp(3 / h, 0.01, 0.2)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(a, 0.5), NumberSequenceKeypoint.new(a + 0.01, 0.76),
		NumberSequenceKeypoint.new(0.46, 1), NumberSequenceKeypoint.new(1, 1) }) }, f)
	return f
end
local function shade(parent, h, r, z)
	local f = frame(parent, { Name = "SkinShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = z })
	new("UICorner", { CornerRadius = UDim.new(0, r) }, f)
	local a = 1 - math.clamp(6 / h, 0.02, 0.3)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(a - 0.01, 1), NumberSequenceKeypoint.new(a, 0.86), NumberSequenceKeypoint.new(1, 0.86) }) }, f)
	return f
end
-- a label in the shop's title style: Fredoka, thick ink outline, hard drop copy behind it
local function styleLabel(l, sw)
	if not l or l:GetAttribute("HudSkinned") then return end
	l:SetAttribute("HudSkinned", true)
	l.Font = FONT
	l.TextColor3 = WHITE
	local st = l:FindFirstChildOfClass("UIStroke") or new("UIStroke", {}, l)
	st.Color = INK
	st.Thickness = sw
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Transparency = 0
	local d = l:Clone()
	for _, c in ipairs(d:GetChildren()) do if not c:IsA("UIStroke") and not c:IsA("UITextSizeConstraint") then c:Destroy() end end
	d.Name = l.Name .. "Drop"
	d.TextColor3 = INK
	d.Position = l.Position + UDim2.fromOffset(0, 2)
	d.ZIndex = math.max(1, l.ZIndex - 1)
	d:SetAttribute("HudSkinned", true)
	d.Parent = l.Parent
	-- keep the drop in sync if a script changes the label
	l:GetPropertyChangedSignal("Text"):Connect(function() d.Text = l.Text end)
	l:GetPropertyChangedSignal("Visible"):Connect(function() d.Visible = l.Visible end)
end

local tiles = 0
local labelChip, makePip

-- ===== v242 (Tab, lane A, Oct 14 2026): Lobby HUD refine per GUI-SYSTEM 6.11 / 6.12 =====
-- white tiles + a colour label chip, red notification pips with counts (Battle Pass tiers to claim, rolls you have,
-- daily reward ready), the signature ICON HOP WAVE every 9 s (Roll's die tumbles), a ROLLS box beside cash (lime + opens
-- the shop on Cash & Rolls) and a glint across the coin every 5 s. Look only: same buttons, scripts, remotes and data.
local RS = game:GetService("ReplicatedStorage")
local TILE = {}
local okIc, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 5)) end)
local function IC(n) if okIc and Icons and Icons.get then local ok, v = pcall(Icons.get, n) if ok and v then return v end end return "" end
-- a rounded chip in the tile's colour behind the label (follows the label's own layout)
labelChip = function(l, cols)
	if not l or l:GetAttribute("HudChip") then return end
	l:SetAttribute("HudChip", true)
	local chip = frame(l.Parent, { Name = "SkinLabelChip", AnchorPoint = l.AnchorPoint, BackgroundColor3 = WHITE, ZIndex = math.max(1, l.ZIndex - 2) })
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, chip)
	new("UIStroke", { Thickness = 2.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, chip)
	new("UIGradient", { Rotation = 90, Color = seq3(cols) }, chip)
	local function sync()
		local tb = l.TextBounds
		local w = math.max(tb.X + 14, 24)
		chip.Size = UDim2.new(0, w, l.Size.Y.Scale * 0.86, l.Size.Y.Offset * 0.86)
		chip.Position = UDim2.new(l.Position.X.Scale, l.Position.X.Offset + (l.AbsoluteSize.X - w) * (0.5 - l.AnchorPoint.X), l.Position.Y.Scale,
			l.Position.Y.Offset + (l.AbsoluteSize.Y * 0.07))
		chip.Visible = l.Visible and l.Text ~= ""
	end
	sync()
	for _, p in ipairs({ "TextBounds", "Position", "Size", "Visible", "AbsoluteSize" }) do l:GetPropertyChangedSignal(p):Connect(sync) end
end
-- a red pip with a white count on the tile's top-right corner (hidden at 0)
makePip = function(parent, full)
	local pip = frame(parent, { Name = "SkinPip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.84, 0, 0.16, 0),
		Size = UDim2.new(0.34, 0, 0.34, 0), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = hex("FF3B3B"), ZIndex = 9, Visible = false })
	new("UIAspectRatioConstraint", { AspectRatio = 1 }, pip)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, pip)
	new("UIStroke", { Thickness = 2.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pip)
	new("UIGradient", { Rotation = 90, Color = seq3({ "FF8A7A", "FF3B3B", "D41E2E" }) }, pip)
	local t = new("TextLabel", { Name = "PipNum", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FONT, Text = "0",
		TextScaled = true, TextColor3 = WHITE, ZIndex = 10 }, pip)
	new("UIStroke", { Thickness = 2, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, t)
	new("UIPadding", { PaddingTop = UDim.new(0.14, 0), PaddingBottom = UDim.new(0.14, 0), PaddingLeft = UDim.new(0.1, 0), PaddingRight = UDim.new(0.1, 0) }, t)
	new("UIScale", { Scale = 1 }, pip)
	return pip
end
local function setPip(pip, n)
	if not pip then return end
	n = math.max(0, math.floor(tonumber(n) or 0))
	local was = pip.Visible
	pip.Visible = n > 0
	local txt = n > 99 and "99+" or tostring(n)
	local lbl = pip:FindFirstChild("PipNum")
	if lbl and lbl.Text ~= txt then
		lbl.Text = txt
		local sc = pip:FindFirstChildOfClass("UIScale")
		if sc and pip.Visible and not reduced() then sc.Scale = was and 1.3 or 0.4 tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back) end
	end
end
local function skinTile(panel, labelText, buttons)
	if panel:GetAttribute("HudSkinned") then return end
	panel:SetAttribute("HudSkinned", true)
	tiles += 1
	local idx = tiles
	local key = string.lower(labelText or "")
	local cols = LOOK[key] or FALLBACK
	local pl, pt, pr, pb = padOf(panel)
	local R = 16
	-- the original panel keeps its size / position / padding; its own fill, outline and gradient step aside
	panel.BackgroundTransparency = 1
	for _, c in ipairs(panel:GetChildren()) do
		if c:IsA("UIStroke") or c:IsA("UIGradient") then c.Enabled = false end
		if c:IsA("UICorner") then c.CornerRadius = UDim.new(0, R) end
	end
	local full = { Position = UDim2.fromOffset(-pl, -pt), Size = UDim2.new(1, pl + pr, 1, pt + pb) }
	local drop = frame(panel, { Name = "SkinDrop", Position = full.Position + UDim2.fromOffset(0, 4), Size = full.Size,
		BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.5, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, drop)
	local ring = frame(panel, { Name = "SkinRing", Position = full.Position, Size = full.Size, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, ring)
	local ringStroke = new("UIStroke", { Thickness = 0, Color = GOLD, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round }, ring)
	local face = frame(panel, { Name = "SkinFace", Position = full.Position, Size = full.Size, BackgroundColor3 = WHITE,
		ClipsDescendants = true, ZIndex = 2 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, face)
	local faceStroke = new("UIStroke", { Thickness = 3.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round }, face)
	-- v242: white tile (GUI-SYSTEM 6.11); the tile's colour lives in a soft tint at the bottom + its label chip
	local tintC = hex(cols[2]):Lerp(WHITE, 0.62)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.5, hex("F6F8FC")),
		ColorSequenceKeypoint.new(1, tintC) }) }, face)
	local h = 70
	gloss(face, h, R, 2)
	shade(face, h, R, 2)
	local bright = frame(face, { Name = "SkinBright", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 2 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, bright)
	local shine = frame(face, { Name = "SkinShine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 2 })
	local shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 0.92), NumberSequenceKeypoint.new(0.5, 0.5),
		NumberSequenceKeypoint.new(0.58, 0.92), NumberSequenceKeypoint.new(1, 1) }) }, shine)
	if not reduced() then
		tween(shineG, 0.9, { Offset = Vector2.new(1.4, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 3.2 + (idx % 4) * 0.45)
	else
		shine.Visible = false
	end
	-- the existing icon buttons / labels sit above the face
	for _, d in ipairs(panel:GetDescendants()) do
		if d:IsA("GuiObject") and d ~= face and not d:IsDescendantOf(face) and d ~= drop and d ~= ring then
			if d.ZIndex < 3 then d.ZIndex = 3 end
		end
	end
	for _, d in ipairs(panel:GetDescendants()) do
		if d:IsA("TextLabel") and d.Name == "IconLabel" then styleLabel(d, 2.6) labelChip(d, cols) end
	end
	local iconBtn
	for _, d in ipairs(panel:GetDescendants()) do if d:IsA("ImageButton") and d.Image ~= "" then iconBtn = d break end end
	TILE[key] = { panel = panel, pip = makePip(panel, full), icon = iconBtn, idx = idx }
	-- hover / gamepad selection: gold ring + brighten (the icon itself still springs via HUDIconAnimator)
	local function hover(on)
		tween(ringStroke, 0.16, { Thickness = on and 4 or 0, Transparency = on and 0 or 1 })
		tween(bright, 0.16, { BackgroundTransparency = on and 0.86 or 1 })
		tween(faceStroke, 0.16, { Color = on and hex("33304A") or INK })
	end
	local touchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	for _, b in ipairs(buttons) do
		if not touchOnly then
			b.MouseEnter:Connect(function() hover(true) end)
			b.MouseLeave:Connect(function() hover(false) end)
		end
		b.SelectionGained:Connect(function() hover(true) end)
		b.SelectionLost:Connect(function() hover(false) end)
		b.MouseButton1Down:Connect(function() tween(bright, 0.06, { BackgroundTransparency = 0.8 }) end)
		b.MouseButton1Up:Connect(function() tween(bright, 0.2, { BackgroundTransparency = 1 }) end)
	end
end

-- v52e (Oct 10 2026): same icons with evened outlines + Roll = the shop's single die. Swapped by old id, so nothing else changes.
local V52E_ICONS = {
	["97820217837176"] = "rbxassetid://91493040497513",
	["117390238481250"] = "rbxassetid://77770882627706",
	["114395480108146"] = "rbxassetid://137204074799741",
	["106571268306006"] = "rbxassetid://99048006767034",
	["125897597093319"] = "rbxassetid://83563198114553",
	["117095880752669"] = "rbxassetid://79547273167241",
	["85069773014362"] = "rbxassetid://107674802909112",
}
local function swapIcons(root)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("ImageButton") or d:IsA("ImageLabel") then
			local id = string.match(d.Image, "%d+")
			if id and V52E_ICONS[id] then d.Image = V52E_ICONS[id] end
		end
	end
end

local function skinGrid()
	local icons = hud:FindFirstChild("Icons")
	if icons then swapIcons(icons) end
	if not icons then return end
	for _, p in ipairs(icons:GetChildren()) do
		if p:IsA("Frame") and (p.Name == "IconPanel" or p.Name == "SpectateIconPanel") then
			local lbl = p:FindFirstChild("IconLabel", true)
			local buttons = {}
			for _, d in ipairs(p:GetDescendants()) do if d:IsA("GuiButton") then table.insert(buttons, d) end end
			local text = lbl and lbl.Text or ""
			if p.Name == "SpectateIconPanel" then text = "spectate" end
			skinTile(p, text, buttons)
		end
	end
end

-- ===== cash box: the shop's white balance box + a lime "+" pill =====
local function skinCash()
	local cc = hud:FindFirstChild("CurrencyContainer")
	local bar = cc and cc:FindFirstChild("CashBar")
	if not bar or bar:GetAttribute("HudSkinned") then return end
	bar:SetAttribute("HudSkinned", true)
	local R = 14
	bar.BackgroundTransparency = 1
	for _, c in ipairs(bar:GetChildren()) do
		if c:IsA("UIStroke") then c.Enabled = false end
		if c:IsA("UICorner") then c.CornerRadius = UDim.new(0, R) end
	end
	local drop = frame(bar, { Name = "SkinDrop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.5, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, drop)
	local box = frame(bar, { Name = "SkinBox", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, box)
	new("UIStroke", { Thickness = 3.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, box)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("EEF1F8")) }, box)
	shade(box, 60, R, 1)
	for _, d in ipairs(bar:GetChildren()) do
		if d:IsA("GuiObject") and d ~= box and d ~= drop and d.ZIndex < 3 then d.ZIndex = 3 end
	end
	local amount = bar:FindFirstChild("Amount")
	if amount and amount:IsA("TextLabel") then
		-- v53: CurrencyUpdater still writes Amount.Text (binding unchanged); what you see is a copy with the number
		-- shortened when long (22,750 -> 22.7K, never rounded up), dark navy Fredoka like the shop's balance box, a size floor.
		amount.Font = FONT
		local st = amount:FindFirstChildOfClass("UIStroke")
		if st then st.Enabled = false end
		amount.TextTransparency = 1
		local view = amount:Clone()
		for _, c in ipairs(view:GetChildren()) do if not c:IsA("UIAspectRatioConstraint") then c:Destroy() end end
		view.Name = "AmountView"
		view.TextTransparency = 0
		view.TextColor3 = NAVY
		view.TextScaled = true
		view.TextXAlignment = Enum.TextXAlignment.Center
		view.ZIndex = math.max(4, amount.ZIndex + 1)
		-- v243: leave a 14 px gap before the + pill (the old label ran right up to it at 1,000 and up)
		local add0 = bar:FindFirstChild("AddCurrency")
		if add0 and add0:IsA("GuiObject") and amount.Size.X.Scale == 1 then
			view.Size = UDim2.new(1, amount.Size.X.Offset - 14, amount.Size.Y.Scale, math.floor(amount.Size.Y.Offset * 0.88))
		end
		new("UITextSizeConstraint", { MinTextSize = 14, MaxTextSize = 60 }, view)
		local function short(s)
			local digits = string.gsub(s or "", "[^%d]", "")
			local n = tonumber(digits)
			if not n then return s end
			local function fmt(v, suf)
				local t = math.floor(v * 10) / 10
				if t >= 100 then return string.format("%d%s", math.floor(v), suf) end
				local str = string.format("%.1f", t)
				str = string.gsub(str, "%.0$", "")
				return str .. suf
			end
			if n >= 1e12 then return fmt(n / 1e12, "T") end
			if n >= 1e9 then return fmt(n / 1e9, "B") end
			if n >= 1e6 then return fmt(n / 1e6, "M") end
			if n >= 1e4 then return fmt(n / 1e3, "K") end
			return s
		end
		view.Text = short(amount.Text)
		view.Parent = bar
		amount:GetPropertyChangedSignal("Text"):Connect(function() view.Text = short(amount.Text) end)
		amount:GetPropertyChangedSignal("Visible"):Connect(function() view.Visible = amount.Visible end)
	end
	local icon = bar:FindFirstChild("CashIcon")
	if icon and icon:IsA("ImageLabel") then
		local d = icon:Clone()
		for _, c in ipairs(d:GetChildren()) do if not c:IsA("UIAspectRatioConstraint") then c:Destroy() end end
		d.Name = "CashIconDrop"
		d.ImageColor3 = rgb(10, 10, 25)
		d.ImageTransparency = 0.55
		d.Position = icon.Position + UDim2.fromOffset(0, 3)
		d.ZIndex = 2
		d.Parent = bar
	end
	local add = bar:FindFirstChild("AddCurrency")
	if add and add:IsA("ImageButton") then
		add.ImageTransparency = 1
		local pill = frame(add, { Name = "SkinPlus", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = math.max(3, add.ZIndex) })
		new("UICorner", { CornerRadius = UDim.new(0, 12) }, pill)
		new("UIStroke", { Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, pill)
		new("UIGradient", { Rotation = 90, Color = seq3({ "D8FF6A", "8EE83A", "4DC22B" }) }, pill)
		gloss(pill, 40, 12, pill.ZIndex)
		local plus = new("TextLabel", { Name = "Plus", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, -1),
			Font = FONT, Text = "+", TextScaled = true, TextColor3 = WHITE, ZIndex = pill.ZIndex + 1 }, pill)
		new("UIStroke", { Thickness = 2.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, plus)
		new("UIPadding", { PaddingTop = UDim.new(0.08, 0), PaddingBottom = UDim.new(0.08, 0) }, plus)
		-- the + had no click handler: it opens the shop (same toggle as the Shop button)
		add.Activated:Connect(function()
			local pg = player:FindFirstChildOfClass("PlayerGui")
			local shop = pg and pg:FindFirstChild("ShopGui")
			if shop and shop:IsA("ScreenGui") and not shop.Enabled then shop:SetAttribute("OpenSection", "cash") shop.Enabled = true end -- v39: straight to Cash & Rolls
		end)
	end
end

-- v242: a ROLLS box beside the cash box (same white balance-box look), and the coin glint
local function short2(n)
	n = math.floor(tonumber(n) or 0)
	if n >= 1e6 then return string.format("%.1fM", math.floor(n / 1e5) / 10):gsub("%.0M", "M") end
	if n >= 1e4 then return string.format("%.1fK", math.floor(n / 1e2) / 10):gsub("%.0K", "K") end
	return tostring(n)
end
local function skinRolls()
	local cc = hud:FindFirstChild("CurrencyContainer")
	local bar = cc and cc:FindFirstChild("CashBar")
	if not bar or bar:FindFirstChild("SkinRollsBox") then return end
	local R = 14
	local holder = frame(bar, { Name = "SkinRollsBox", Position = UDim2.new(1, 22, 0, 0), Size = UDim2.new(0.8, 0, 1, 0), ZIndex = 1 })
	local drop = frame(holder, { Name = "SkinDrop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.5, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, drop)
	local box = frame(holder, { Name = "SkinBox", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, box)
	new("UIStroke", { Thickness = 3.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, box)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("EEF1F8")) }, box)
	shade(box, 60, R, 1)
	local ic = IC("cur_roll")
	-- v243: same geometry as the cash box (icon 50 inside at x 6, number from x 62, + 40 at the right) so nothing hangs off the edge
	local BH = bar.Size.Y.Offset > 0 and bar.Size.Y.Offset or 60
	local isz = math.floor(BH * 50 / 60)
	local iconL = new("ImageLabel", { Name = "RollsIcon", BackgroundTransparency = 1, Image = ic, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, math.floor(BH / 10), 0.5, 0), Size = UDim2.fromOffset(isz, isz), ScaleType = Enum.ScaleType.Fit, ZIndex = 4, Rotation = -8 }, holder)
	local num = new("TextLabel", { Name = "RollsAmount", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, isz + 12, 0.5, 0),
		Size = UDim2.new(1, -(isz + 12) - math.floor(BH * 40 / 60) - 22, 0, math.floor(BH * 0.73)),
		Font = FONT, Text = "0", TextScaled = true, TextColor3 = NAVY, ZIndex = 4 }, holder)
	new("UITextSizeConstraint", { MinTextSize = 12, MaxTextSize = 60 }, num)
	local asz = math.floor(BH * 40 / 60)
	local addB = new("ImageButton", { Name = "AddRolls", BackgroundTransparency = 1, Image = "", AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(asz, asz), ZIndex = 4 }, holder)
	local pill = frame(addB, { Name = "SkinPlus", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 4 })
	new("UICorner", { CornerRadius = UDim.new(0, 12) }, pill)
	new("UIStroke", { Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, pill)
	new("UIGradient", { Rotation = 90, Color = seq3({ "D8FF6A", "8EE83A", "4DC22B" }) }, pill)
	gloss(pill, 40, 12, 4)
	local plus = new("TextLabel", { Name = "Plus", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, -1),
		Font = FONT, Text = "+", TextScaled = true, TextColor3 = WHITE, ZIndex = 5 }, pill)
	new("UIStroke", { Thickness = 2.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, plus)
	new("UIPadding", { PaddingTop = UDim.new(0.08, 0), PaddingBottom = UDim.new(0.08, 0) }, plus)
	addB.Activated:Connect(function()
		local pg = player:FindFirstChildOfClass("PlayerGui")
		local shop = pg and pg:FindFirstChild("ShopGui")
		if shop and shop:IsA("ScreenGui") and not shop.Enabled then shop:SetAttribute("OpenSection", "rolls") shop.Enabled = true end
	end)
	local last = nil
	local function upd()
		local n = player:GetAttribute("Rolls") or 0
		num.Text = short2(n)
		if last and n > last and not reduced() then
			local sc = num:FindFirstChildOfClass("UIScale") or new("UIScale", { Scale = 1 }, num)
			sc.Scale = 1.25 tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		last = n
	end
	upd()
	player:GetAttributeChangedSignal("Rolls"):Connect(upd)
	-- only where there is room: if the box would overlap the top-left icons (31 / book / face) on a small screen it stays
	-- hidden (the Roll tile's red pip still shows the count)
	local function overlaps()
		local p, s = holder.AbsolutePosition, holder.AbsoluteSize
		if s.X < 2 then return false end
		for _, n in ipairs({ "DailyRewardsButton", "IndexButton", "Icon" }) do
			local b = hud:FindFirstChild(n)
			if b and b:IsA("GuiObject") and b.Visible then
				local q, t = b.AbsolutePosition, b.AbsoluteSize
				if p.X < q.X + t.X + 4 and q.X < p.X + s.X + 4 and p.Y < q.Y + t.Y + 4 and q.Y < p.Y + s.Y + 4 then return true end
			end
		end
		local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
		if vp and p.Y < 0 then return true end
		return false
	end
	local function vis()
		holder.Visible = bar.Visible
		if holder.Visible and overlaps() then holder.Visible = false end
	end
	vis()
	task.defer(vis)
	bar:GetPropertyChangedSignal("Visible"):Connect(vis)
	bar:GetPropertyChangedSignal("AbsolutePosition"):Connect(function() holder.Visible = bar.Visible vis() end)
	bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() holder.Visible = bar.Visible vis() end)
	-- the coin glint: a white band crossing the cash coin every 5 s
	local coin = bar:FindFirstChild("CashIcon")
	if coin and coin:IsA("ImageLabel") and not bar:FindFirstChild("CashGlint") then
		local g = coin:Clone()
		for _, c in ipairs(g:GetChildren()) do if not c:IsA("UIAspectRatioConstraint") then c:Destroy() end end
		g.Name = "CashGlint"
		g.ImageColor3 = WHITE
		g.ZIndex = coin.ZIndex + 1
		local gg = new("UIGradient", { Rotation = 25, Offset = Vector2.new(-1.2, 0), Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) }, g)
		g.Parent = bar
		if not reduced() then
			tween(gg, 0.6, { Offset = Vector2.new(1.2, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 4.4)
		else
			g.Visible = false
		end
	end
end

-- ===== the 3 top-left icons: a soft drop under each =====
-- v53 (Oct 10 2026): same 31 / book / face art with the outline evened to the grid icons' ink + thickness. Swapped by old id.
local V53_TOP = {
	["138354540135024"] = "rbxassetid://124958364850954",
	["113950422557662"] = "rbxassetid://80431905233488",
	["98047834328348"] = "rbxassetid://92176218057196",
}
local function topImage(b)
	local id = string.match(b.Image, "%d+")
	if id and V53_TOP[id] then b.Image = V53_TOP[id] end
end
-- the Free Rolls "!" badge (RewardsView builds it): sits on the icon's top-right corner, same ink outline
local function skinDot(dot)
	if not (dot:IsA("Frame") and dot.Name == "RewardsDot") then return end
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.9, 0.1)
	dot.Size = UDim2.fromScale(0.38, 0.38)
	dot.ZIndex = 8
	local st = dot:FindFirstChildOfClass("UIStroke")
	if st then st.Color = INK st.Thickness = 2.5 end
	for _, c in ipairs(dot:GetDescendants()) do if c:IsA("GuiObject") then c.ZIndex = 9 end end
end
local function skinTopIcons()
	for _, name in ipairs({ "DailyRewardsButton", "IndexButton", "Icon" }) do
		local b = hud:FindFirstChild(name)
		if b and b:IsA("ImageButton") and not b:GetAttribute("HudSkinned") then
			b:SetAttribute("HudSkinned", true)
			topImage(b)
			local d = new("ImageLabel", { Name = "SkinDrop", BackgroundTransparency = 1, Image = b.Image, ImageColor3 = rgb(10, 10, 25),
				ImageTransparency = 0.6, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 3), ZIndex = math.max(1, b.ZIndex - 1),
				ScaleType = b.ScaleType }, b)
			local top = new("ImageLabel", { Name = "SkinFront", BackgroundTransparency = 1, Image = b.Image, Size = UDim2.fromScale(1, 1),
				ZIndex = b.ZIndex, ScaleType = b.ScaleType }, b)
			b:GetPropertyChangedSignal("Image"):Connect(function() topImage(b) d.Image = b.Image top.Image = b.Image end)
			b.ImageTransparency = 1
			b:GetPropertyChangedSignal("ImageTransparency"):Connect(function()
				if b.ImageTransparency < 1 then b.ImageTransparency = 1 end
			end)
			if name == "DailyRewardsButton" and not TILE.daily then TILE.daily = { pip = makePip(b) } end
			if name == "Icon" then
				for _, c in ipairs(b:GetChildren()) do skinDot(c) end
				b.ChildAdded:Connect(function(c) task.defer(skinDot, c) end)
			end
		end
	end
end

local function run()
	pcall(skinGrid)
	pcall(skinCash)
	pcall(skinRolls)
	pcall(skinTopIcons)
end
run()
hud.DescendantAdded:Connect(function(d)
	if d:IsA("Frame") and (d.Name == "IconPanel" or d.Name == "SpectateIconPanel") then task.defer(run) end
end)

-- ===== v242: pips (recomputed on attribute changes, throttled) =====
local okBP, BP = pcall(function() return require(RS:WaitForChild("BattlePassData", 5)) end)
local function today() return os.date("!%Y-%m-%d", os.time()) end
local function refreshPips()
	if TILE.pass then
		local n = 0
		if okBP and BP and BP.claimable then
			local ok, list = pcall(function() return BP:claimable(function(a) return player:GetAttribute(a) end) end)
			if ok and type(list) == "table" then n = #list end
		end
		setPip(TILE.pass.pip, n)
	end
	if TILE.roll then setPip(TILE.roll.pip, player:GetAttribute("Rolls") or 0) end
	if TILE.daily then
		local last = player:GetAttribute("DailyRewardLastClaimDate")
		setPip(TILE.daily.pip, (last ~= nil and last ~= today()) and 1 or 0)
	end
end
local pipQueued = false
player.AttributeChanged:Connect(function()
	if pipQueued then return end
	pipQueued = true
	task.delay(0.25, function() pipQueued = false pcall(refreshPips) end)
end)
pcall(refreshPips)
task.spawn(function() while true do task.wait(30) pcall(refreshPips) end end) -- UTC midnight rolls the daily pip over

-- ===== v242 signature: the ICON HOP WAVE every 9 s (8 px up, 60 ms stagger; Roll's die tumbles once) =====
local ORDER = { "shop", "roll", "blessings", "pass", "items", "settings", "spectate" }
local function hopOnce()
	if reduced() or not hud.Enabled then return end
	local k = 0
	for _, key in ipairs(ORDER) do
		local t = TILE[key]
		local ic = t and t.icon
		if ic and ic.Parent and ic.AbsoluteSize.X > 2 and ic.Visible then
			k += 1
			task.delay((k - 1) * 0.06, function()
				local p0 = ic.Position
				local up = p0 - UDim2.fromOffset(0, 8)
				tween(ic, 0.12, { Position = up }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				task.delay(0.12, function()
					if ic.Position == up then tween(ic, 0.16, { Position = p0 }, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out) end
				end)
				if key == "roll" then
					local r0 = ic.Rotation
					tween(ic, 0.45, { Rotation = r0 + 360 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
					task.delay(0.47, function() ic.Rotation = r0 end)
				end
			end)
		end
	end
end
task.spawn(function() while true do task.wait(9) pcall(hopOnce) end end)
