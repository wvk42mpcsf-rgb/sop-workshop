-- v249 (assistant, lane A, Oct 14 2026): the red count dots become red "!" ALERT BADGES (same red circle + white ring, a bold white "!",
-- no numbers; the owner: "an ! or sum to emphasize something is lurking there they need to check"). A "!" shows on Roll (>= 1 roll),
-- Pass (a tier to claim), the 31 Daily icon (reward ready), Blessings (a kit you got and have not looked at yet) and Items (a potion
-- you got and have not looked at yet); Blessings / Items clear when you open that panel. Unseen tracking is CLIENT-SIDE, PER
-- SESSION (no saved field). v248's in-tile shine / wiggle / pulse now runs on any tile wearing a "!". ROLLBACK v249:
-- ServerStorage.SOPv249_Removed.HudSkin_v248.
-- v248 (assistant, lane A, Oct 14 2026): the v247 ROLL NUDGE speech bubble is GONE (the owner: "put it as a small indicator in the box").
-- While you have rolls, the Roll tile itself gets a small cue: a bright shine sweeps across the tile every 4 s, the die gives a
-- little wiggle and the red count dot gives a soft pulse. Nothing outside the tile. Off at 0 rolls, in a round, while the Roll
-- machine is open, and with Reduced Motion. ROLLBACK v248: ServerStorage.SOPv248_Removed.HudSkin_v247.
-- v247 (assistant, lane A, Oct 14 2026): tiles back to their own solid colour faces (the v241 look the owner asked back), red count pips get a
-- white ring so they read on any tile, the ROLLS box sits UNDER the cash box with the Roll button's own die, and a ROLL NUDGE bubble
-- ("YOU HAVE 3 ROLLS! ROLL NOW!") pops + pulses beside the grid while you have rolls. ROLLBACK v247: ServerStorage.SOPv247_Removed.HudSkin_v246.
-- HudSkin v242 (assistant, lane A, Oct 14 2026: white tiles + colour label chips, red pips, icon hop wave, rolls box, coin glint; see the v242 block below).
-- ROLLBACK v242: ServerStorage.SOPv242_Removed.HudSkin_v241. v243: pips sit inside the tile corner (the tile clips), cash number keeps a gap before +, rolls box laid out like the cash box.
-- HudSkin (assistant, Oct 10 2026, SOP Test v16): the lobby HUD in the shop's look (Pet Simulator style, as approved for the shop).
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

-- ===== v242 (assistant, lane A, Oct 14 2026): Lobby HUD refine per GUI-SYSTEM 6.11 / 6.12 =====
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
-- v249: a red "!" alert badge on the tile's top-right corner (same red core + white ring + ink outline as v247's count pip,
-- but a bold white "!" instead of a number: "something is waiting in here, go check"). Hidden when nothing is waiting.
makePip = function(parent, full)
	local pip = frame(parent, { Name = "SkinPip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.84, 0, 0.16, 0),
		Size = UDim2.new(0.36, 0, 0.36, 0), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundColor3 = WHITE, ZIndex = 9, Visible = false })
	new("UIAspectRatioConstraint", { AspectRatio = 1 }, pip)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, pip)
	new("UIStroke", { Thickness = 2.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pip)
	local core = frame(pip, { Name = "PipCore", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8),
		BackgroundColor3 = hex("FF3B3B"), ZIndex = 9 })
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, core)
	new("UIGradient", { Rotation = 90, Color = seq3({ "FF8A7A", "FF3B3B", "D41E2E" }) }, core)
	local t = new("TextLabel", { Name = "PipBang", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FONT, Text = "!",
		TextScaled = true, TextColor3 = WHITE, ZIndex = 10 }, pip)
	new("UIStroke", { Thickness = 2, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, t)
	new("UIPadding", { PaddingTop = UDim.new(0.1, 0), PaddingBottom = UDim.new(0.1, 0), PaddingLeft = UDim.new(0.1, 0), PaddingRight = UDim.new(0.1, 0) }, t)
	new("UIScale", { Scale = 1 }, pip)
	return pip
end
local function setPip(pip, on)
	if not pip then return end
	on = on == true
	local was = pip.Visible
	pip.Visible = on
	local lbl = pip:FindFirstChild("PipBang")
	if lbl and lbl.Text ~= "!" then lbl.Text = "!" end
	if on and not was then
		local sc = pip:FindFirstChildOfClass("UIScale")
		if sc and not reduced() then sc.Scale = 0.4 tween(sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back) end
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
	-- v247: the tile's own saturated colour fills the whole face again (v241 look; the owner: "fully distinguished color")
	face.BackgroundColor3 = hex(cols[2]):Lerp(hex(cols[3]), 0.4) -- v253: one solid, rich colour (the old gradient's body tone)
	-- v253 (the owner: "the top part is a lighter shade"): ONE solid colour top to bottom. No light-to-dark gradient, no white
	-- top gloss, no dark bottom band. The gradient stays as a disabled object so nothing that looks it up breaks.
	new("UIGradient", { Name = "SkinFaceColor", Rotation = 90, Color = seq3(cols), Enabled = false }, face)
	local h = 70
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
		if d:IsA("TextLabel") and d.Name == "IconLabel" then styleLabel(d, 2.6) end -- v247: no chip, the colour is the tile
	end
	local iconBtn
	for _, d in ipairs(panel:GetDescendants()) do if d:IsA("ImageButton") and d.Image ~= "" then iconBtn = d break end end
	TILE[key] = { panel = panel, pip = makePip(panel, full), icon = iconBtn, idx = idx, face = face, r0 = iconBtn and iconBtn.Rotation or 0,
		p0 = iconBtn and iconBtn.Position } -- v943: the icon's designed rest spot, read once (the hop wave always returns here) -- v248: face + base rotation for the roll cue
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
	-- v253: solid white box, no gradient / bottom band (same as the tiles)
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
	-- v247: directly UNDER the cash box, same width and height. Where the currency box grows up from the grid (PC, tablet,
	-- console: AnchorPoint.Y = 1) the cash box moves up one row so the pair ends where cash used to; where it hangs from
	-- the top (phones: AnchorPoint.Y = 0) the ROLLS box hangs below the cash box.
	local GAP = 8
	local holder = frame(bar, { Name = "SkinRollsBox", Position = UDim2.new(0, 0, 1, GAP), Size = UDim2.fromScale(1, 1), ZIndex = 1 })
	local barY0 = bar.Position
	local function stack()
		local h = bar.Size.Y.Offset > 0 and bar.Size.Y.Offset or 60
		local up = cc.AnchorPoint.Y > 0.5
		bar.Position = UDim2.new(barY0.X.Scale, barY0.X.Offset, barY0.Y.Scale, barY0.Y.Offset - (up and (h + GAP) or 0))
	end
	stack()
	cc:GetPropertyChangedSignal("AnchorPoint"):Connect(stack)
	local drop = frame(holder, { Name = "SkinDrop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.5, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, drop)
	local box = frame(holder, { Name = "SkinBox", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, box)
	new("UIStroke", { Thickness = 3.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, box)
	-- v253: solid white box, no gradient / bottom band (same as the tiles)
	-- v247: the die is the Roll button's own image (same id), kept in sync if the button's art changes
	local rollBtn = TILE.roll and TILE.roll.icon
	local ic = (rollBtn and rollBtn.Image ~= "") and rollBtn.Image or IC("cur_roll")
	-- v243: same geometry as the cash box (icon 50 inside at x 6, number from x 62, + 40 at the right) so nothing hangs off the edge
	local BH = bar.Size.Y.Offset > 0 and bar.Size.Y.Offset or 60
	local isz = math.floor(BH * 50 / 60)
	local iconL = new("ImageLabel", { Name = "RollsIcon", BackgroundTransparency = 1, Image = ic, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, math.floor(BH / 10), 0.5, 0), Size = UDim2.fromOffset(isz, isz), ScaleType = Enum.ScaleType.Fit, ZIndex = 4 }, holder)
	if rollBtn then rollBtn:GetPropertyChangedSignal("Image"):Connect(function() if rollBtn.Image ~= "" then iconL.Image = rollBtn.Image end end) end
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
	-- v302 (real client, v301 retest, 2x: after a free roll the box still said 7 while the Roll panel said 6; right again only
	-- after a rejoin. v299's re-write + 1 s check did not hold). Both read the same thing, the player's "Rolls" attribute.
	-- Now every change of Rolls (its own signal AND the player's AttributeChanged), every time the HUD / the currency box /
	-- this box comes back on screen (after the panel's slide-in), and the 1 s check SWAP IN A BRAND-NEW number label with
	-- the value (a fresh object draws fresh, an old picture can't stay), and any stray second ROLLS box is removed. The box
	-- notes what it shows in its SOPRollsShown attribute. Same look, same place, same + button.
	local shown = nil
	-- v498: the cash number (same box row, same fades) says how see-through the number should be right now
	local V498ROLLS = { alpha = function()
		local ref = bar:FindFirstChild("AmountView") or bar:FindFirstChild("Amount")
		if ref and ref:IsA("TextLabel") and ref.Visible then return ref.TextTransparency end
		return 0
	end }
	local function fresh()
		local n = player:GetAttribute("Rolls") or 0
		local n2 = num:Clone()
		local sc0 = n2:FindFirstChildOfClass("UIScale")
		if sc0 then sc0.Scale = 1 end
		-- v498 (bug 4, real client v497: the number went blank in the lobby): a copy made while the HUD was fading (a menu or a
		-- cutscene opening / closing) kept the fade's see-through text, and the fade only puts back the label it started with
		n2.TextTransparency = V498ROLLS.alpha()
		n2.Text = short2(n)
		n2.Parent = holder
		num:Destroy()
		num = n2
		shown = n
		holder:SetAttribute("SOPRollsShown", n)
		for _, c in ipairs(bar:GetChildren()) do
			if c ~= holder and c.Name == "SkinRollsBox" then c:Destroy() end
		end
		return n
	end
	local function upd()
		local n = player:GetAttribute("Rolls") or 0
		if shown ~= n or num.Text ~= short2(n) or not num.Parent then fresh() end
		if last and n > last and not reduced() then
			local sc = num:FindFirstChildOfClass("UIScale") or new("UIScale", { Scale = 1 }, num)
			sc.Scale = 1.25 tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		last = n
	end
	fresh()
	last = shown
	player:GetAttributeChangedSignal("Rolls"):Connect(upd)
	player.AttributeChanged:Connect(function(a) if a == "Rolls" then upd() end end)
	-- v299 (real client: after a roll the Roll panel and Shop said 8 while this box kept showing 9, through respawns, until a
	-- rejoin; the same code updates fine in the test emulator). The roll happens while the Roll panel has the HUD switched off,
	-- and the box kept its old picture. v302: back on screen = a fresh label (after the 0.14 s slide-in), checked again 1 s on.
	local function repaint()
		fresh()
		last = shown
	end
	local function onShow() task.delay(0.3, repaint) task.delay(1.2, repaint) end
	hud:GetPropertyChangedSignal("Enabled"):Connect(function() if hud.Enabled then onShow() end end)
	cc:GetPropertyChangedSignal("Visible"):Connect(function() if cc.Visible then onShow() end end)
	holder:GetPropertyChangedSignal("Visible"):Connect(function() if holder.Visible then onShow() end end)
	task.spawn(function()
		while holder.Parent do
			task.wait(1)
			local n = player:GetAttribute("Rolls") or 0
			if shown ~= n or num.Text ~= short2(n) or not num.Parent then repaint() end
			-- v498 (bug 4): left see-through after a fade while the cash number is fully shown -> show it
			local a = V498ROLLS.alpha()
			if a < 0.05 and num.TextTransparency > 0.05 then num.TextTransparency = a end
		end
	end)
	-- safety net only (v247: stacked under cash it fits on all 8 test screens): if the box would still overlap the top-left
	-- icons (31 / book / face) it stays hidden (the Roll tile's red pip still shows the count)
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

-- ===== v249: "!" badges (recomputed on attribute changes / inventory events, throttled) =====
-- Roll: >= 1 roll. Pass: >= 1 earned tier not claimed yet. Daily: today's reward ready. Blessings / Items: something you got
-- that you have not looked at yet. UNSEEN TRACKING IS CLIENT-SIDE, PER SESSION (no DataStore field, nothing saved): once your
-- data has loaded (DataLoaded, or 20 s), the kits you own (InventoryUpdate FullKitList / KitAdded) and your potion counts
-- (Potion_<id> attributes) are the "seen" snapshot; a kit not in it, or a potion count above it, is NEW until you open that
-- panel, which re-snapshots. Roll / Pass / Daily clear when the condition is gone.
local okBP, BP = pcall(function() return require(RS:WaitForChild("BattlePassData", 5)) end)
local function today() return os.date("!%Y-%m-%d", os.time()) end
local refreshQueued = false
local queueRefresh
local SEEN = { loaded = false, kits = nil, owned = {}, gotList = false, potSeen = {} }
-- v250: the "seen" snapshot is also SAVED (attributes HudSeenKits / HudSeenPotions, written by the server's HudSeenServer from its
-- own data when you open Blessings / Items). At load a saved snapshot is used instead of "whatever you own now", so a blessing or
-- potion you got last session and never looked at still shows its "!" after a rejoin. No saved snapshot yet (every save from before
-- v250) = exactly the v249 behaviour, and that baseline is saved once.
local function savedSet(attr)
	local v = player:GetAttribute(attr)
	if type(v) ~= "string" then return nil end
	local t = {}
	for part in string.gmatch(v, "[^,]+") do t[part] = true end
	return t
end
local function savedCounts(attr)
	local v = player:GetAttribute(attr)
	if type(v) ~= "string" then return nil end
	local t = {}
	for id, n in string.gmatch(v, "([^,=]+)=(%d+)") do t[id] = tonumber(n) end
	return t
end
local seenSent = {}
local function tellSeen(which, sig)
	if seenSent[which] == sig then return end
	local ev = RS:FindFirstChild("HudSeen")
	if not (ev and ev:IsA("RemoteEvent")) then return end
	seenSent[which] = sig
	pcall(function() ev:FireServer(which) end)
end
local function guiOpen(name)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local ui = pg and pg:FindFirstChild(name)
	return ui ~= nil and ui:IsA("ScreenGui") and ui.Enabled
end
local function potionCounts()
	local t = {}
	for name, v in pairs(player:GetAttributes()) do
		if type(name) == "string" and string.sub(name, 1, 7) == "Potion_" and type(v) == "number" then t[string.sub(name, 8)] = v end
	end
	return t
end
local function snapKits()
	SEEN.kits = {}
	local l = {}
	for k in pairs(SEEN.owned) do SEEN.kits[k] = true table.insert(l, k) end
	table.sort(l)
	tellSeen("blessings", table.concat(l, ","))
end
local function snapPotions()
	SEEN.potSeen = potionCounts()
	local l = {}
	for id, c in pairs(SEEN.potSeen) do table.insert(l, id .. "=" .. c) end
	table.sort(l)
	tellSeen("items", table.concat(l, ","))
end
local function newKits()
	if not (SEEN.loaded and SEEN.kits) then return 0 end
	local n = 0
	for k in pairs(SEEN.owned) do if k ~= "Default" and not SEEN.kits[k] then n += 1 end end
	return n
end
local function newPotions()
	if not SEEN.loaded then return 0 end
	local n = 0
	for id, c in pairs(potionCounts()) do if c > (SEEN.potSeen[id] or 0) then n += 1 end end
	return n
end
local function markLoaded()
	if SEEN.loaded then return end
	SEEN.loaded = true
	local savedPot, savedKits = savedCounts("HudSeenPotions"), savedSet("HudSeenKits") -- v250
	if savedPot then SEEN.potSeen = savedPot else snapPotions() end
	if savedKits then SEEN.kits = savedKits elseif SEEN.gotList then snapKits() end
	queueRefresh()
end
task.spawn(function()
	local invEv = RS:WaitForChild("InventoryUpdate", 10)
	if not (invEv and invEv:IsA("RemoteEvent")) then return end
	invEv.OnClientEvent:Connect(function(action, data)
		if action == "FullKitList" and type(data) == "table" then
			SEEN.owned = { Default = true }
			for k, v in pairs(data) do
				if type(k) == "string" then SEEN.owned[k] = true elseif type(v) == "string" then SEEN.owned[v] = true end
			end
			SEEN.gotList = true
			if not SEEN.kits and SEEN.loaded then snapKits() end
		elseif action == "KitAdded" and type(data) == "string" then
			SEEN.owned[data] = true
		end
		if SEEN.kits and guiOpen("BlessingsGUI") then snapKits() end -- got it while looking at it = seen
		queueRefresh()
	end)
end)
task.spawn(function()
	local t0 = os.clock()
	while not SEEN.loaded do
		if player:GetAttribute("DataLoaded") == true or os.clock() - t0 > 20 then
			task.wait(1) -- let the loader finish setting every Potion_ attribute
			markLoaded()
		else
			task.wait(0.5)
		end
	end
	-- nobody asked for the kit list yet (the Blessings script asks once at start): ask once, so new kits can be spotted
	task.wait(4)
	if not SEEN.gotList then
		local req = RS:FindFirstChild("RequestInventory")
		if req and req:IsA("RemoteEvent") then pcall(function() req:FireServer() end) end
	end
end)
local function watchOpen(name, onOpen)
	local function hook(ui)
		if not ui:IsA("ScreenGui") then return end
		ui:GetPropertyChangedSignal("Enabled"):Connect(function() if ui.Enabled then onOpen() queueRefresh() end end)
		if ui.Enabled then onOpen() end
	end
	local pg = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
	if not pg then return end
	local ui = pg:FindFirstChild(name)
	if ui then hook(ui) end
	pg.ChildAdded:Connect(function(c) if c.Name == name then hook(c) end end)
end
task.spawn(watchOpen, "BlessingsGUI", function() if SEEN.loaded and SEEN.gotList then snapKits() end end)
task.spawn(watchOpen, "InventoryGUI", function() if SEEN.loaded then snapPotions() end end)

local WANT = {}
local function refreshPips()
	local claim = 0
	if okBP and BP and BP.claimable then
		local ok, list = pcall(function() return BP:claimable(function(a) return player:GetAttribute(a) end) end)
		if ok and type(list) == "table" then claim = #list end
	end
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	if SEEN.loaded and guiOpen("InventoryGUI") then snapPotions() end
	WANT.pass = claim > 0
	WANT.roll = (tonumber(player:GetAttribute("Rolls")) or 0) >= 1
	WANT.daily = last ~= nil and last ~= today()
	WANT.blessings = newKits() > 0
	WANT.items = newPotions() > 0
	for key, on in pairs(WANT) do
		local t = TILE[key]
		if t then setPip(t.pip, on) end
	end
end
queueRefresh = function()
	if refreshQueued then return end
	refreshQueued = true
	task.delay(0.25, function() refreshQueued = false pcall(refreshPips) end)
end
player.AttributeChanged:Connect(function() queueRefresh() end)
pcall(refreshPips)
task.spawn(function() while true do task.wait(30) pcall(refreshPips) end end) -- UTC midnight rolls the daily badge over

-- ===== v242 signature: the ICON HOP WAVE every 9 s (8 px up, 60 ms stagger; Roll's die tumbles once) =====
local ORDER = { "shop", "roll", "blessings", "pass", "items", "settings", "spectate" }
local rollHopBusy = false -- v248: the roll cue skips its wiggle while the hop wave tumbles the die
local function hopOnce()
	if reduced() or not hud.Enabled then return end
	local k = 0
	for _, key in ipairs(ORDER) do
		local t = TILE[key]
		local ic = t and t.icon
		if ic and ic.Parent and ic.AbsoluteSize.X > 2 and ic.Visible then
			k += 1
			task.delay((k - 1) * 0.06, function()
				-- v943 FIX (icons creeping up out of their tiles): the rest spot used to be read live (p0 = ic.Position) and the
				-- icon only came back down if the up-tween had exactly finished when the 0.12 s timer fired. When the timer beat
				-- the tween by a frame the icon stayed 8 px up, and the next wave hopped from there: +8 px every missed return.
				-- Now the rest spot is the designed Position captured once, the up-tween is cancelled, the icon always bounces
				-- back to it, and it is snapped exactly onto it at the end. Same 8 px hop, same timing, same look.
				if not t.p0 then t.p0 = ic.Position end
				local p0 = t.p0
				local up = p0 - UDim2.fromOffset(0, 8)
				local upTw = tween(ic, 0.12, { Position = up }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				task.delay(0.12, function()
					pcall(function() upTw:Cancel() end)
					if not ic.Parent then return end
					local downTw = tween(ic, 0.16, { Position = p0 }, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
					task.delay(0.2, function()
						pcall(function() downTw:Cancel() end)
						if ic.Parent then ic.Position = p0 end
					end)
				end)
				if key == "roll" then
					local r0 = t.r0 or 0 -- v248: the die's base rotation (the roll cue's wiggle never leaves it tilted)
					rollHopBusy = true
					tween(ic, 0.45, { Rotation = r0 + 360 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
					task.delay(0.47, function() ic.Rotation = r0 rollHopBusy = false end)
				end
			end)
		end
	end
end
task.spawn(function() while true do task.wait(9) pcall(hopOnce) end end)

-- ===== v249: the ALERT CUE (v248's roll cue, now on ANY tile wearing a "!") =====
-- While a tile shows its "!": every 4 s a bright shine sweeps across that tile's face, its icon gives a small wiggle and the
-- "!" a soft pulse. Everything lives inside the tile (the face clips). Off when the "!" is off, in a round, while that tile's
-- panel is open or the grid is hidden, and with Reduced Motion (the "!" itself still shows). Tiles beat a little apart.
local CUE_EVERY = 4
local CUE_KEYS = { roll = "RollUI", pass = "BattlePassUI", blessings = "BlessingsGUI", items = "InventoryGUI" }
local CUE_ORDER = { "roll", "pass", "blessings", "items" }
local cues = {}
local cueT = 0
local function buildCue(key)
	if cues[key] then return cues[key] end
	local t = TILE[key]
	if not (t and t.face and t.face.Parent) then return nil end
	local nm = key == "roll" and "SkinRollCue" or ("SkinCue_" .. key)
	local sweep = frame(t.face, { Name = nm, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 251, 228),
		ZIndex = 2, Visible = false })
	sweep:SetAttribute("SkinAlertCue", key)
	local g = new("UIGradient", { Name = nm .. "Grad", Rotation = 24, Offset = Vector2.new(-1.5, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.36, 1), NumberSequenceKeypoint.new(0.45, 0.6),
		NumberSequenceKeypoint.new(0.5, 0.18), NumberSequenceKeypoint.new(0.55, 0.6), NumberSequenceKeypoint.new(0.64, 1),
		NumberSequenceKeypoint.new(1, 1) }) }, sweep)
	local c = { key = key, sweep = sweep, g = g, nextAt = 0, was = false, on = false }
	cues[key] = c
	return c
end
local function busy(key) return key == "roll" and rollHopBusy end
local function cueAllowed(key)
	local t = TILE[key]
	local icons = hud:FindFirstChild("Icons")
	if reduced() or not hud.Enabled or not t or not icons or not icons.Visible then return false end
	if not (t.pip and t.pip.Visible) then return false end
	if player:GetAttribute("InRound") == true or guiOpen(CUE_KEYS[key]) then return false end
	local p = t.panel
	if not p or not p.Parent or not p.Visible or p.AbsoluteSize.X < 4 then return false end
	if icons.AbsolutePosition.X + icons.AbsoluteSize.X < 0 then return false end -- slid away by an open panel
	return true
end
local function cueOff(c)
	c.on = false
	c.sweep.Visible = false
	c.g.Offset = Vector2.new(-1.5, 0)
	local t = TILE[c.key]
	if t and t.icon and not busy(c.key) then t.icon.Rotation = t.r0 or 0 end
end
local function cueBeat(c)
	local key = c.key
	local t = TILE[key]
	c.on = true
	-- 1) the shine sweep across the tile (clipped by the face)
	c.sweep.Visible = true
	c.g.Offset = Vector2.new(-1.5, 0)
	tween(c.g, 0.75, { Offset = Vector2.new(1.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	-- 2) a small icon wiggle (rotation only, so HUDIconAnimator's scale and the hop wave's position stay theirs);
	--    if the hop wave is tumbling the die right now, the wiggle waits for it to land
	local ic = t.icon
	local function wiggle()
		if not (ic and ic.Parent) or busy(key) or not c.on then return end
		local r0 = t.r0 or 0
		tween(ic, 0.09, { Rotation = r0 - 13 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.09, function()
			if busy(key) or not c.on then return end
			tween(ic, 0.12, { Rotation = r0 + 9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			task.delay(0.12, function()
				if busy(key) then return end
				tween(ic, 0.22, { Rotation = r0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			end)
		end)
	end
	task.delay(0.2, function()
		if busy(key) then task.delay(0.6, wiggle) else wiggle() end
	end)
	-- 3) a soft pulse of the "!"
	local pip = t.pip
	local sc = pip and pip.Visible and pip:FindFirstChildOfClass("UIScale")
	if sc then
		tween(sc, 0.14, { Scale = 1.18 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.14, function() tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out) end)
	end
end
local function dailyPulse()
	-- the 31 icon is not a tile (no face to sweep): its "!" just gives the same soft pulse on the beat
	local t = TILE.daily
	local sc = t and t.pip and t.pip.Visible and not reduced() and player:GetAttribute("InRound") ~= true and not guiOpen("DailyRewardsGUI")
		and t.pip:FindFirstChildOfClass("UIScale")
	if sc then
		tween(sc, 0.14, { Scale = 1.18 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.14, function() tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out) end)
	end
end
local dailyNext = 0
local function cueTick()
	-- the ROLLS box die follows the Roll button's image (kept from v247)
	local rb = hud:FindFirstChild("RollsIcon", true)
	if rb and TILE.roll and TILE.roll.icon and TILE.roll.icon.Image ~= "" and rb.Image ~= TILE.roll.icon.Image then rb.Image = TILE.roll.icon.Image end
	cueT += 0.5 -- the tick's own clock (0.5 s per tick)
	local now = cueT
	-- opening Blessings / Items marks what is in there as seen (polled with the tick, like the Roll machine check)
	local bOpen, iOpen = guiOpen("BlessingsGUI"), guiOpen("InventoryGUI")
	if bOpen and SEEN.loaded and SEEN.gotList and newKits() > 0 then snapKits() queueRefresh() end
	if iOpen and SEEN.loaded and newPotions() > 0 then snapPotions() queueRefresh() end
	for i, key in ipairs(CUE_ORDER) do
		local c = buildCue(key)
		if c then
			local allowed = cueAllowed(key)
			if not allowed then
				if c.on or c.sweep.Visible then cueOff(c) end
				c.nextAt = now + (i - 1) * 0.5 -- first beat comes at once (staggered a touch) when it is allowed again
			elseif now >= c.nextAt then
				c.nextAt = now + CUE_EVERY
				cueBeat(c)
			end
		end
	end
	if now >= dailyNext then dailyNext = now + CUE_EVERY pcall(dailyPulse) end
end
task.spawn(function()
	task.wait(2) -- let the lobby settle first
	while hud.Parent do
		pcall(cueTick)
		task.wait(0.5)
	end
end)
