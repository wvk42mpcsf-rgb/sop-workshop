# v1398 source pack 29

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0312-part-1

Path: `StarterGui/HUD/HudSkin.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `3514e5e30efdb2340e7dfbc225a1d3558a1d9b281fbaec3e4f3b957569076682`.

````lua
-- Quiet lobby: one readable label per action and no repeating decorative motion. Existing controls and badges preserved.
-- v249 (Tab, lane A, Oct 14 2026): the red count dots become red "!" ALERT BADGES (same red circle + white ring, a bold white "!",
-- no numbers; the owner: "an ! or sum to emphasize something is lurking there they need to check"). A "!" shows on Roll (>= 1 roll),
-- Pass (a tier to claim), the 31 Daily icon (reward ready), Blessings (a kit you got and have not looked at yet) and Items (a potion
-- you got and have not looked at yet); Blessings / Items clear when you open that panel. Unseen tracking is CLIENT-SIDE, PER
-- SESSION (no saved field). v248's in-tile shine / wiggle / pulse now runs on any tile wearing a "!". ROLLBACK v249:
-- ServerStorage.SOPv249_Removed.HudSkin_v248.
-- v248 (Tab, lane A, Oct 14 2026): the v247 ROLL NUDGE speech bubble is GONE (the owner: "put it as a small indicator in the box").
-- While you have rolls, the Roll tile itself gets a small cue: a bright shine sweeps across the tile every 4 s, the die gives a
-- little wiggle and the red count dot gives a soft pulse. Nothing outside the tile. Off at 0 rolls, in a round, while the Roll
-- machine is open, and with Reduced Motion. ROLLBACK v248: ServerStorage.SOPv248_Removed.HudSkin_v247.
-- v247 (Tab, lane A, Oct 14 2026): tiles back to their own solid colour faces (the v241 look the owner asked back), red count pips get a
-- white ring so they read on any tile, the ROLLS box sits UNDER the cash box with the Roll button's own die, and a ROLL NUDGE bubble
-- ("YOU HAVE 3 ROLLS! ROLL NOW!") pops + pulses beside the grid while you have rolls. ROLLBACK v247: ServerStorage.SOPv247_Removed.HudSkin_v246.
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
-- Touch up the two known lobby shortcuts only. Preserve all existing button instances and art bindings.
local function polishLobbyIcon(key, button)
	if not button then return end
	if key == "pass" and button.Name == "Icon" and button:FindFirstChild("OpenBattlePass")
		and button.Image == "rbxassetid://91493040497513" then
		-- Same familiar gold-star ticket as the Explore board, not a new asset.
		button.Image = "rbxassetid://88602607648597"
		return
	end
	local eyeAsset = "rbxassetid://79547273167241"
	if key ~= "spectate" or button.Name ~= "Icon" or button.Image ~= eyeAsset or button.ImageTransparency ~= 0
		or button.ImageRectSize ~= Vector2.zero or button.ClipsDescendants then return end
	-- The eye texture has transparent margins. Fit the art, not the button.
	local eye = new("ImageLabel", { Name = "SpectateEye", Image = eyeAsset, ImageColor3 = button.ImageColor3,
		BackgroundTransparency = 1, Active = false, Selectable = false,
		AnchorPoint = Vector2.new(.5,.5), Position = UDim2.fromScale(.5,.5), Size = UDim2.fromScale(1.13,1.13),
		ScaleType = Enum.ScaleType.Fit, ZIndex = button.ZIndex }, button)
	button.ImageTransparency = 1
	button:GetPropertyChangedSignal("ImageColor3"):Connect(function() eye.ImageColor3 = button.ImageColor3 end)
	button:GetPropertyChangedSignal("Image"):Connect(function()
		-- If a later editor/runtime supplies a different icon, restore normal rendering.
		local same = button.Image == eyeAsset
		eye.Visible = same
		button.ImageTransparency = same and 1 or 0
	end)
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
	local ring = frame(panel, { Name = "SkinRing", Position = full.Position, Size = full.Size, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, ring)
	local ringStroke = new("UIStroke", { Thickness = 0, Color = GOLD, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round }, ring)
	local face = frame(panel, { Name = "SkinFace", Position = full.Position, Size = full.Size, BackgroundColor3 = WHITE,
		ClipsDescendants = true, ZIndex = 2 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, face)
	local faceStroke = new("UIStroke", { Thickness = 2, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round }, face)
	-- v247: the tile's own saturated colour fills the whole face again (v241 look; the owner: "fully distinguished color")
	face.BackgroundColor3 = hex(cols[2]):Lerp(hex(cols[3]), 0.4) -- v253: one solid, rich colour (the old gradient's body tone)
	-- v253 (the owner: "the top part is a lighter shade"): ONE solid colour top to bottom. No light-to-dark gradient, no white
	-- top gloss, no dark bottom band. The gradient stays as a disabled object so nothing that looks it up breaks.
	local bright = frame(face, { Name = "SkinBright", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 2 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, bright)
	-- the existing icon buttons / labels sit above the face
	for _, d in ipairs(panel:GetDescendants()) do
		if d:IsA("GuiObject") and d ~= face and not d:IsDescendantOf(face) and d ~= ring then
			if d.ZIndex < 3 then d.ZIndex = 3 end
		end
	end
	for _, d in ipairs(panel:GetDescendants()) do
		if d:IsA("TextLabel") and d.Name == "IconLabel" then
   if key == "spectate" then
    local fit = d:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", { MinTextSize = 12 }, d)
    fit.MaxTextSize = math.max(fit.MinTextSize, 24)
   end
   styleLabel(d, 1.05)
  end
	end
	local iconBtn
	for _, d in ipairs(panel:GetDescendants()) do if d:IsA("ImageButton") and d.Image ~= "" then iconBtn = d break end end
	polishLobbyIcon(key, iconBtn)
	TILE[key] = { panel = panel, pip = makePip(panel, full), icon = iconBtn, idx = idx, face = face, r0 = iconBtn and iconBtn.Rotation or 0,
		p0 = iconBtn and iconBtn.Position }
	-- hover / gamepad selection: gold ring + brighten (the icon itself still springs via HUDIconAnimator)
	local function hover(on)
		tween(ringStroke, 0.16, { Thickness = on and 2 or 0, Transparency = on and 0 or 1 })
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
	new("UIStroke", { Thickness = 2, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, box)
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
	new("UIStroke", { Thickness = 2, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, box)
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
			local top = new("ImageLabel", { Name = "SkinFront", BackgroundTransparency = 1, Image = b.Image, Size = UDim2.fromScale(1, 1),
				ZIndex = b.ZIndex, ScaleType = b.ScaleType }, b)
			b:GetPropertyChangedSignal("Image"):Connect(function() topImage(b) top.Image = b.Image end)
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

-- Badges still show new rewards and inventory, and tap/focus feedback stays with the buttons.
-- Skip decorative repeat hops, wiggles and highlights in the lobby, even with motion enabled.
local function cueTick()
	-- the ROLLS box die follows the Roll button's image (kept from v247)
	local rb = hud:FindFirstChild("RollsIcon", true)
	if rb and TILE.roll and TILE.roll.icon and TILE.roll.icon.Image ~= "" and rb.Image ~= TILE.roll.icon.Image then rb.Image = TILE.roll.icon.Image end
	-- opening Blessings / Items marks what is in there as seen (polled with the tick, like the Roll machine check)
	local bOpen, iOpen = guiOpen("BlessingsGUI"), guiOpen("InventoryGUI")
	if bOpen and SEEN.loaded and SEEN.gotList and newKits() > 0 then snapKits() queueRefresh() end
	if iOpen and SEEN.loaded and newPotions() > 0 then snapPotions() queueRefresh() end

end
task.spawn(function()
	task.wait(2) -- let the lobby settle first
	while hud.Parent do
		pcall(cueTick)
		task.wait(0.5)
	end
end)

-- batch 166 (DevEx GAP 2): the roll screen shows your luck state on its Odds card (RollView L713-714: "2x Luck orb: next
-- roll!" / "Luck boost on!") but sells no luck there - the only buy path is the Shop's Global Boost hero. A small gold
-- "2x" orb on the Odds card opens the Shop on that hero (Global 2x Luck, 2499 R$/1h, stacks), the same OpenSection jump
-- the cash/rolls "+" pills use. RollView is LOCKED, so this is a runtime skin like the cash "+" pill above: look +
-- wiring only, no odds/reward/price/purchase change. The orb rides with the card (child of its Face) through the open
-- animation and the phone scroll re-parent; the phone text bump only touches TextSize < 18, so the 18 px "2x" is safe.
local function skinRollLuck()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local rollGui = pg and pg:FindFirstChild("RollUI")
	if not rollGui then return end
	local odds = rollGui:FindFirstChild("OddsCard", true)
	if not odds then return end
	local face = odds:FindFirstChild("Face") or odds
	if face:FindFirstChild("SopLuckBtn") then return end
	local btn = new("TextButton", {
		Name = "SopLuckBtn",
		Position = UDim2.fromOffset(90, 5),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = hex("F5B73B"),
		BorderSizePixel = 0,
		Font = FONT, Text = "2x", TextSize = 18, TextColor3 = NAVY,
		ZIndex = 10,
	}, face)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, btn)
	new("UIStroke", { Thickness = 2, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, btn)
	btn.Activated:Connect(function()
		if rollGui.Enabled then rollGui.Enabled = false end -- SopUI watcher releases the PanelHud hide + RollView stops auto-roll
		task.delay(0.3, function() -- same beat as RollView's own "+" button
			local pg2 = player:FindFirstChildOfClass("PlayerGui")
			local shop = pg2 and pg2:FindFirstChild("ShopGui")
			if shop and shop:IsA("ScreenGui") and not shop.Enabled then shop:SetAttribute("OpenSection", "boost") shop.Enabled = true end
		end)
	end)
end
task.spawn(function()
	while hud.Parent do
		pcall(skinRollLuck)
		task.wait(1)
	end
end)
````

## s0313-part-1

Path: `StarterGui/HUD/Icon/OpenBrainrot.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `c43390e08ff56e4a6671940dc9acfeb89771c2b504c64c040e9b5ef10b221c5c`.

````lua
local btn = script.Parent
local player = game:GetService("Players").LocalPlayer
-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
btn.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local pg = player:WaitForChild("PlayerGui", 5)
	if not pg then return end
	local ui = pg:FindFirstChild("BrainrotUI")
	if ui then ui.Enabled = not ui.Enabled end
end)
````

## s0314-part-1

Path: `StarterGui/HUD/Icons/HUDIconAnimator.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `5a4e016a2b20f192d947865afb5a2c5a326372b451b96d7550390c0ed2ede843`.

````lua
-- HUDIconAnimator: Vide hover/press springs for all HUD icon buttons
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Vide = require(ReplicatedStorage:WaitForChild("Vide"))
local container = script.Parent
if not container then return end

local animated = {}
local ownerConnections = {}
local stopped = false

local function cleanupButton(button)
	local entry = animated[button]
	animated[button] = nil
	if type(entry) ~= "table" then return end
	for _, connection in ipairs(entry.connections) do connection:Disconnect() end
	entry.destroy()
end

local function animate(btn)
	if stopped or animated[btn] then return end
	animated[btn] = true

	local us = btn:FindFirstChildOfClass("UIScale")
	if not us then
		us = Instance.new("UIScale")
		us.Scale = 1
		us.Parent = btn
	end

	local target = Vide.source(1)
	local sp
	local destroyRoot = Vide.root(function()
		sp = Vide.spring(function() return target() end, 0.35, 0.65)
		target(1)
		-- v74: write the scale only when the spring moves (was a Heartbeat per button, every frame, forever)
		Vide.effect(function()
			local v = sp()
			if us and us.Parent then us.Scale = v end
		end)
	end)


	local entry = { destroy = destroyRoot, connections = {} }
	animated[btn] = entry
	table.insert(entry.connections, btn.MouseEnter:Connect(function() target(1.08) end))
	table.insert(entry.connections, btn.MouseLeave:Connect(function() target(1) end))
	table.insert(entry.connections, btn.MouseButton1Down:Connect(function() target(0.95) end))
	table.insert(entry.connections, btn.MouseButton1Up:Connect(function() target(1.08) end))
	table.insert(entry.connections, btn.Destroying:Connect(function() cleanupButton(btn) end))
end

local function scan()
	for _, desc in ipairs(container:GetDescendants()) do
		if desc:IsA("ImageButton") then animate(desc) end
	end
end

scan()
ownerConnections[1] = container.DescendantAdded:Connect(function(desc)
	if desc:IsA("ImageButton") then animate(desc) end
end)

local function cleanupAll()
	if stopped then return end
	stopped = true
	for button in pairs(animated) do cleanupButton(button) end
	for _, connection in ipairs(ownerConnections) do connection:Disconnect() end
	table.clear(ownerConnections)
end
ownerConnections[2] = container.DescendantRemoving:Connect(cleanupButton)
ownerConnections[3] = container.Destroying:Connect(cleanupAll)
ownerConnections[4] = script.Destroying:Connect(cleanupAll)
````

## s0315-part-1

Path: `StarterGui/HUD/Icons/IconPanel/Icon/OpenBattlePass.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e2e08cce2327ad92da652a3bcfc59eed0dc9a22b2e02cbdae7fc4acc7481bacf`.

````lua
local player = game:GetService("Players").LocalPlayer
local pg = player:WaitForChild("PlayerGui", 5)
-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
script.Parent.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local gui = pg:FindFirstChild("BattlePassUI")
	if gui then gui.Enabled = not gui.Enabled end
end)
````

## s0316-part-1

Path: `StarterGui/HUD/Icons/IconPanel/Icon/OpenClasses.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `802dfd70f5059ab6b82cd1942808f2e18b5d39a2d4fb9c556d1ea38125733e91`.

````lua
local btn = script.Parent
local player = game:GetService("Players").LocalPlayer

local function setAlpha(root, a)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiObject") then
			local ob = d:GetAttribute("_OrigBg") or d.BackgroundTransparency
			d:SetAttribute("_OrigBg", ob)
			d.BackgroundTransparency = ob + (1 - ob) * a
			if d:IsA("ImageLabel") or d:IsA("ImageButton") then
				local oi = d:GetAttribute("_OrigIm") or d.ImageTransparency
				d:SetAttribute("_OrigIm", oi)
				d.ImageTransparency = oi + (1 - oi) * a
			end
			if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
				local ot = d:GetAttribute("_OrigTx") or d.TextTransparency
				d:SetAttribute("_OrigTx", ot)
				d.TextTransparency = ot + (1 - ot) * a
			end
		end
	end
end

-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
btn.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local pg = player:WaitForChild("PlayerGui", 5)
	if not pg then return end
	local ui = pg:FindFirstChild("BlessingsGUI")
	if not ui then return end
	if ui.Enabled then ui.Enabled = false return end
	setAlpha(ui, 1)
	ui.Enabled = true
	local steps = 18
	for i = 1, steps do
		setAlpha(ui, 1 - i / steps)
		task.wait(0.02)
	end
	setAlpha(ui, 0)
end)
````

## s0317-part-1

Path: `StarterGui/HUD/Icons/IconPanel/Icon/OpenRoll.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `bb8c360d7a62d766eb10701d97dcc24163127c3777ec26c5019b33422f924fe3`.

````lua
local btn = script.Parent
local player = game:GetService("Players").LocalPlayer
-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
btn.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local ui = pg and pg:FindFirstChild("RollUI")
	if ui then ui.Enabled = not ui.Enabled end
end)
````

## s0318-part-1

Path: `StarterGui/HUD/Icons/IconPanel/Icon/OpenShop.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ce6c7dbc8002c7c017dbbb8b53fb8c9d45172eb0ce98b9cd5edb2e5474cc205e`.

````lua
local btn = script.Parent
local player = game:GetService("Players").LocalPlayer

-- v292 (bug lab): a fast double-tap/double-click toggled the Shop open and straight shut again (no close animation).
-- One toggle per 0.35 s.
local lastTap = -1
btn.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local pg = player:WaitForChild("PlayerGui", 5)
	if not pg then return end
	local shop = pg:FindFirstChild("ShopGui")
	if shop then
		shop.Enabled = not shop.Enabled
	end
end)
````

## s0319-part-1

Path: `StarterGui/HUD/Icons/IconPanel/InventoryIcon/OpenInventory.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `0b5c4f9fad2c43cc4d5355a4cc5d81b21a996a0556fac7abe215bc2137f88ad0`.

````lua
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then return end

local button = script.Parent
if not button:IsA("GuiButton") then return end

-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
button.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local gui = playerGui:FindFirstChild("InventoryGUI")
	if not gui then
		gui = playerGui:WaitForChild("InventoryGUI", 5)
	end
	if gui then
		gui.Enabled = not gui.Enabled
	end
end)
````

## s0320-part-1

Path: `StarterGui/HUD/Icons/IconPanel/SettingsIcon/OpenSettings.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `2e258edf061293b4efcc5d0e0f230d655cbf265c8241cbfb4f245da506861d0b`.

````lua
-- Toggle the imported SettingsGUI when the SettingsIcon is clicked
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then return end

local button = script.Parent
if not button:IsA("GuiButton") then return end

-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
button.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local gui = playerGui:FindFirstChild("SettingsGUI")
	if not gui then
		gui = playerGui:WaitForChild("SettingsGUI", 5)
	end
	if gui then
		gui.Enabled = not gui.Enabled
	end
end)
````

## s0321-part-1

Path: `StarterGui/HUD/Icons/SpectateIconPanel/OpenSpectate.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `6e0e98d09a09d94838ab2ba2c42e3d6a515998aab061f086c826a5d7de872180`.

````lua
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local panel = script.Parent

-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
local function toggleSpectate()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local pg = player:WaitForChild("PlayerGui", 5)
	if not pg then return end
	local ui = pg:FindFirstChild("SpectateGUI")
	if not ui then return end
	ui.Enabled = not ui.Enabled
end

local fullBtn = panel:WaitForChild("FullClickButton", 5)
if fullBtn and fullBtn:IsA("GuiButton") then
	fullBtn.MouseButton1Click:Connect(toggleSpectate)
end

local icon = panel:FindFirstChild("Icon")
if icon and icon:IsA("GuiButton") then
	icon.MouseButton1Click:Connect(toggleSpectate)
end
````

## s0322-part-1

Path: `StarterGui/HUD/IndexButton/OpenIndex.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `8905d224e8fcfc59d952e8beed8c35e20294378fa608ca57f7b9ecf23bd15350`.

````lua
local btn = script.Parent
local player = game:GetService("Players").LocalPlayer
-- v292 (lane A): a fast double-tap toggled this panel open and straight shut again. One toggle per 0.35 s (same guard as OpenShop).
local lastTap = -1
btn.MouseButton1Click:Connect(function()
	local now = os.clock()
	if now - lastTap < 0.35 then return end
	lastTap = now
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local gui = pg and pg:FindFirstChild("IndexGUI")
	if gui then gui.Enabled = not gui.Enabled end
end)
````

## s0323-part-1

Path: `StarterGui/HUD/LobbyHUDVisibility.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `6287c223acb9007fd2d4c667840b503157b003725df526c8fc31a5205e1419a9`.

````lua
-- LobbyHUDVisibility: hides ALL top-level HUD elements while a round is active,
-- and restores them once the round ends.
-- v308 (lane A, Oct 17 2026): also hidden from the moment you are placed on your pillar until GO even when your kit body
-- is swapped in there (that new character used to bring the lobby HUD + SPECTATE back for the whole 3-2-1).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local hud = script.Parent -- the HUD ScreenGui

-- Snapshot every top-level GUI object so we hide and restore them accurately.
local hudObjects = {}
local originalVisible = {}
for _, child in ipairs(hud:GetChildren()) do
	if child:IsA("GuiObject") then
		table.insert(hudObjects, child)
		originalVisible[child] = child.Visible
	end
end

local POPUPS = {
	"IndexGUI",
	"SettingsGUI", "ShopGUI", "ShopGui", "Shop", "BrainrotUI", "SpectateGUI", -- ShopGui: real name (was never closed at round start)
	"InventoryGUI", "BattlePassUI", "BlessingsGUI",
	"QuestsGUI", "RollUI",
	"PlayerCard", -- v277: the Player Card (opened from Index) stayed open over the arena; PanelHud kept RoundUI/hotbar off
}
-- v15 fix (Tab, Oct 10 2026): this used to remember each popup's Enabled ONCE (at the first round start, when every
-- panel is normally closed) and then re-applied that value on EVERY "Intermission" tick, i.e. after the first round any
-- panel the player opened in the lobby was shut again within a second. Now: only what THIS script switched off at a
-- round start is put back, once, and only for the always-on guis (QuestsGUI); popup panels simply stay closed.
local PERSISTENT = { QuestsGUI = true }
local hiddenByRound = {}

local function setLobbyVisible(visible)
	for _, obj in ipairs(hudObjects) do
		if obj.Parent == hud then
			if visible then
				obj.Visible = originalVisible[obj]
			else
				obj.Visible = false
			end
		end
	end

	local pg = player:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, guiName in ipairs(POPUPS) do
			local gui = pg:FindFirstChild(guiName)
			if gui and gui:IsA("ScreenGui") then
				if visible then
					if hiddenByRound[gui] ~= nil then
						if hiddenByRound[gui] == true and PERSISTENT[gui.Name] then gui.Enabled = true end
						hiddenByRound[gui] = nil
					end
				else
					if hiddenByRound[gui] == nil then
						hiddenByRound[gui] = gui.Enabled
					end
					gui.Enabled = false
				end
			end
		end
	end
end

local event = ReplicatedStorage:WaitForChild("RoundUIEvent", 10)
if not event then return end

local roundActive = false

event.OnClientEvent:Connect(function(action)
	if action == "RoundStart" then
		roundActive = true
		-- v195 fix (the owner 12:37 PM Oct 12, "loaded in and I didn't see no gui"): RoundStart goes to EVERY client, but the
		-- round's players are picked several seconds earlier (before pillar placement + countdown). Anyone who joined in
		-- that window, or couldn't be placed, stayed in the lobby with the whole HUD hidden until the round ended. Only hide
		-- it for players who are actually in this round (the server sets InRound before it fires RoundStart).
		if not player:GetAttribute("AFKMode") and player:GetAttribute("InRound") == true then
			setLobbyVisible(false)
		end
	elseif action == "ResetToLobby" or action == "Intermission" then
		roundActive = false
		setLobbyVisible(true)
	end
end)

-- v307 (real Roblox app, v306: at round start you are already standing on your pillar, items in hand, while the lobby HUD
-- - SPECTATE in the middle of the screen, Shop, Pass ... - is still up for the ~4 s until RoundStart). The server puts you
-- InRound as it teleports you onto your pillar, so the lobby HUD goes away right then (same as RoundStart does, only
-- earlier). It comes back exactly as before (round over / Intermission / reset, or a new character in the lobby).
local v307Hid = false -- this handler (not RoundStart) hid the HUD
local preRoundGuard -- v308: set below (keeps the HUD down on the pillar until RoundStart)
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") == true then
		if not player:GetAttribute("AFKMode") and not roundActive then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum == nil or hum.Health > 0 then
				v307Hid = true
				setLobbyVisible(false)
				if preRoundGuard then preRoundGuard() end -- v308
			end
		end
	elseif v307Hid then
		-- taken out of the round before it started (round called off / you left it): the lobby HUD comes straight back
		v307Hid = false
		if not roundActive then setLobbyVisible(true) end
	end
end)

player:GetAttributeChangedSignal("AFKMode"):Connect(function()
	if roundActive then
		if player:GetAttribute("AFKMode") or player:GetAttribute("InRound") ~= true then -- v195: lobby players keep the HUD
			setLobbyVisible(true)
		else
			setLobbyVisible(false)
		end
	end
end)

-- When a player dies mid-round and respawns in the lobby, restore the lobby GUIs
-- immediately instead of waiting for the whole round to end.
-- v308 (real Roblox app, v307: the lobby HUD + SPECTATE stayed up on the pillar through the whole 3-2-1, 3/3 sessions):
-- a player with a kit gets a NEW character right on the pillar (KitMorph swaps the body in, player.Character = newChar,
-- as RoundSystem applies the kit after the teleport), and this "new character = back in the lobby" rule then put the
-- whole lobby HUD straight back up until GO. A new body that is standing in the arena (below the lobby, Y < 300, the
-- same line RoundSystem / BarrierAlert use) while you are InRound and alive keeps the HUD hidden; a body in the lobby
-- (death respawn, round over) brings it back exactly as before.
local LOBBY_Y = 300
local function inArena(char)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	return root.CFrame.Position.Y < LOBBY_Y
end
local function aliveIn(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum == nil or hum.Health > 0
end
local function playingOnPillar(char)
	if player:GetAttribute("InRound") ~= true or player:GetAttribute("AFKMode") then return false end
	char = char or player.Character
	if not aliveIn(char) then return false end
	return inArena(char) ~= false -- no body yet: the server's InRound is the word
end
-- while you wait on the pillar (before RoundStart) nothing else may put the lobby HUD back: re-checked 4x a second
local guardOn = false
preRoundGuard = function()
	if guardOn then return end
	guardOn = true
	task.spawn(function()
		local n = 0
		while v307Hid and not roundActive and n < 120 do -- at most ~30 s (the countdown is ~4 s)
			n += 1
			if playingOnPillar() then
				for _, obj in ipairs(hudObjects) do
					if obj.Parent == hud and obj.Visible then setLobbyVisible(false) break end
				end
			end
			task.wait(0.25)
		end
		guardOn = false
	end)
end
local function hideOnPillar()
	if roundActive then return end
	if playingOnPillar() then
		v307Hid = true
		setLobbyVisible(false)
		preRoundGuard()
	end
end
player.CharacterAdded:Connect(function(char)
	local here = inArena(char)
	if here == nil and char and char.WaitForChild then
		local ok = pcall(function() char:WaitForChild("HumanoidRootPart", 2) end)
		if ok then here = inArena(char) end
	end
	if here == true and player.Character == char and playingOnPillar(char) then
		-- your kit body was swapped in on the pillar (or mid-round in the arena): stay in round mode
		if not roundActive then v307Hid = true preRoundGuard() end
		setLobbyVisible(false)
		return
	end
	setLobbyVisible(true)
end)
-- the countdown on your pillar (FIGHT! banner, 3-2-1) is a second signal for the same moment
event.OnClientEvent:Connect(function(action, msg)
	if action == "RoundBanner" or (action == "Countdown" and (msg == "3" or msg == "2" or msg == "1")) then
		hideOnPillar()
	end
end)

-- Restore lobby GUIs when the AFK spectate view is manually closed.
local pg = player:FindFirstChildOfClass("PlayerGui")
if pg then
	local spectateGui = pg:FindFirstChild("SpectateGUI")
	if spectateGui and spectateGui:IsA("ScreenGui") then
		spectateGui:GetPropertyChangedSignal("Enabled"):Connect(function()
			if not spectateGui.Enabled and not player:GetAttribute("InRound") then
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not root or root.Position.Y > 300 then
					setLobbyVisible(true)
				end
			end
		end)
	end
end
````

## s0324-part-1

Path: `StarterGui/HowToPlayGUI/HowToPlayView.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `3ac6546fd60908b034518f7d72f978d511921386c9e8ee673f03ba4dd03cd07c`.

````lua
-- Batch 52 (Nov 25): restored the promised white / navy / gold look. The local C
-- overrides + ink/deck repaints below had turned the whole panel dark navy
-- (navy #F4F7FA, area #1B2634, line #5B7389, ink #151D29, deck #233040,
-- bright #9ACCF2, chip #2C495D/#213546) — the same lying-palette disease as
-- SettingsView (batch 50) and SpectateSkinV2 (batch 51). Colour values only:
-- the dark overrides are deleted so WK.shell / WK.C paint the true white look,
-- step cards go white with light rarity-tint bands, the number chip is a real
-- gold coin. No geometry, wiring, text, or auto-open rule changed.
-- HowToPlayView (Tab overnight lane, Nov 7 2026, SOP Test): a "How to Play" panel for new players.
-- v96x (Nov 10): restyled to the shared white / navy / gold SOPWhiteKit look (was the Shop look with black-outlined text, green pill).
-- Owner (Nov 7 12:22 AM): "help new players understand what to do". Three steps (Roll a blessing / Survive on your pillar /
-- Last one standing wins) + what to do while you wait. Opens BY ITSELF once per session for a player who has never played a round
-- (RoundsPlayed == 0), only in the lobby, only after the starter pick is done; any player can reopen it from the Arena screen's
-- "How to Play" prompt. Look and wording only: no remote, no data, no purchase. Says "blessing", never "power" / "kit".
-- Phone (DeviceProfile.IsPhone): shorter cards, same three steps side by side.
-- ROLLBACK: delete StarterGui.HowToPlayGUI.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false

local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local otext, ptext, frame, corner, stroke, img, new = K.otext, K.ptext, K.frame, K.corner, K.stroke, K.img, K.new

local function fitSize(s, size, maxW)
	local w = K.textW(s, size)
	return w > maxW and math.max(10, math.floor(size * maxW / w)) or size
end

local PHONE = DP.IsPhone == true
-- v96x (GUI helper, Nov 10): the same white / navy / gold look as Settings, Daily Rewards and Free Rolls (SOPWhiteKit shell:
-- pearl header + medallion, navy title, slate help line, white cards on the #F3F6FB inner area, gold Let's Go button).
-- Owner, Nov 9 10:57 PM: "all the GUIS ... same vibe and look like they were all from the same person". Steps, wording,
-- auto-open rule and the Arena screen prompt are unchanged.
local WK = require(RS:WaitForChild("SOPWhiteKit"))
local C = table.clone(WK.C) -- local presentation palette; never mutate the shared theme module
-- Batch 52: the old line here overrode C with dark values (navy #F4F7FA near-white,
-- slate #BECEDE, area #1B2634 dark navy, line #5B7389 steel blue) — deleted, so C is
-- now the true SOPWhiteKit palette: navy #1E2A4A, slate #5A6785, area #F3F6FB, line #DCE2EC.
local GuiService = game:GetService("GuiService")
local W = PHONE and 960 or 1060
local H = PHONE and 380 or 580
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "", OV = { L = 20, R = 20, T = 24, B = 16 }, displayOrder = 196, lobbyOnly = true, name = "HowToPlayMain" })
local panel = ctx.panel
local Lp = WK.loops()
local shell = WK.shell(ctx, { title = "How to Play", sub = "Quick guide", icon = ART.ic_swords,
	accent = C.gold, headerH = (PHONE and 80 or 104), loops = Lp, seed = 7, subW = (PHONE and 600 or 620) })
local IW, IH, Z, HH = shell.IW, shell.IH, shell.Z, shell.HH
-- Batch 52: WK.shell already paints the white panel, pearl header, gold hairline,
-- navy title and slate sub. The old block here repainted all of it dark navy
-- (panel #151D29, header #233040 with gradients killed, hairline #9ACCF2) — deleted.

local STEPS = {
	{ n = "1", title = "Roll a Blessing", text = "Roll to get a blessing. Each has its own ability.",
		art = "rbxassetid://80161755444471", col = WK.RAR.RARE }, -- the dice (SOPIcons cur_roll)
	{ n = "2", title = "Survive the Round", text = "Knock players off. More damage % means more knockback.",
		art = ART.ic_swords, col = WK.RAR.EPIC },
	{ n = "3", title = "Last One Standing Wins", text = "Stay on the pillars. Win to earn coins.",
		art = K.Icon.cash, col = C.gold },
}

local LX = PHONE and 16 or 26
local GAP = PHONE and 12 or 18
local TOP = HH + (PHONE and 10 or 18)
-- Keep the manual guide dismissal usable after compact-phone / Small UI scaling.
local BTN_H = PHONE and 84 or 70
local BOT = PHONE and 12 or 20
local CARD_H = IH - TOP - BOT - BTN_H - (PHONE and 12 or 18)
local CW = math.floor((IW - 2 * LX - 2 * GAP) / 3)
local area = frame(panel, { Name = "StepsArea", Position = UDim2.fromOffset(LX - 8, TOP - 8), Size = UDim2.fromOffset(IW - 2 * LX + 16, CARD_H + 16), BackgroundColor3 = C.area, ZIndex = Z - 1 })
corner(area, 24)
local cards = {}
for i, s in ipairs(STEPS) do
	local x = LX + (i - 1) * (CW + GAP)
	local card = frame(panel, { Name = "Step" .. i, Position = UDim2.fromOffset(x, TOP), Size = UDim2.fromOffset(CW, CARD_H), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
	corner(card, 20) WK.stroke(card, 2, C.line)
	local BAND = PHONE and 92 or 170
	local band = frame(card, { Name = "Band", Size = UDim2.new(1, 0, 0, BAND), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
	corner(band, 20)
	WK.grad(band, { WK.tint(s.col, 0.78), WK.tint(s.col, 0.88) }, 90)
	local bandFill = frame(card, { Name = "BandFill", Position = UDim2.fromOffset(0, BAND - 20), Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = WK.tint(s.col, 0.88), ZIndex = Z + 1 })
	local line = frame(card, { Name = "BandLine", Position = UDim2.fromOffset(0, BAND), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = s.col, ZIndex = Z + 2 })
	local icS = PHONE and 64 or 118
	local ic = img(card, s.art, { Name = "Art", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, BAND / 2 + 2), Size = UDim2.fromOffset(icS, icS), ScaleType = Enum.ScaleType.Fit, ZIndex = Z + 3 })
	Lp.add(ic, "Rotation", -5, 5, 1.6 + i * 0.25, Enum.EasingStyle.Sine, true)
	-- the step number: a gold coin, top-left
	local chipS = PHONE and 36 or 48
	local chip = frame(card, { Name = "NumChip", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(chipS, chipS), BackgroundColor3 = WHITE, ZIndex = Z + 4 })
	corner(chip, chipS / 2)
	WK.grad(chip, { C.goldL, C.gold }, 90)
	WK.stroke(chip, 1.5, C.goldD)
	WK.text(chip, { name = "Num", text = s.n, x = 0, y = 0, w = chipS, h = chipS, size = PHONE and 22 or 30, color = C.navy, z = Z + 5 })
	local ty = BAND + (PHONE and 8 or 16)
	local th = PHONE and 28 or 40
	local tl = WK.text(card, { name = "StepTitle", text = s.title, x = 10, y = ty, w = CW - 20, h = th, size = PHONE and 22 or 30, color = C.navy, z = Z + 4 })
	WK.fit(tl, PHONE and 22 or 30, 14, CW - 24)
	WK.text(card, { name = "StepText", text = s.text, x = 14, y = ty + th + (PHONE and 2 or 6), w = CW - 28, h = CARD_H - ty - th - (PHONE and 6 or 14),
		size = PHONE and 18 or 24, color = C.slate, z = Z + 4, wrap = true, alignY = Enum.TextYAlignment.Top })
	cards[i] = card
end

-- bottom row: "while you wait" note + Let's Go! button
local BTN_W = PHONE and 230 or 290
local PY = IH - BOT - BTN_H
local noteW = IW - 2 * LX - BTN_W - GAP
local note = frame(panel, { Name = "WaitChip", Position = UDim2.fromOffset(LX, PY + 4), Size = UDim2.fromOffset(noteW, BTN_H - 8), BackgroundColor3 = C.area, ZIndex = Z + 1 })
corner(note, 16) WK.stroke(note, 2, C.line)
local waitTxt = "In the lobby: Explore, Daily Wheel, or watch the arena." -- v750
WK.text(note, { name = "WaitText", text = waitTxt, x = 14, y = 0, w = noteW - 28, h = BTN_H - 8, size = PHONE and 17 or 21, color = C.slate, z = Z + 3, wrap = true })
local go = WK.button(panel, { name = "GoPill", x = IW - LX - BTN_W, y = PY, w = BTN_W, h = BTN_H, label = "Got it", size = PHONE and 28 or 34, z = Z + 6, kind = "gold" })
go.btn.Activated:Connect(function() ctx.close() end)

ctx.opts.onOpen = function()
	Lp.start()
	shell.intro(cards)
	if DP.IsConsole or DP.IsGamepad then pcall(function() GuiService.SelectedObject = go.btn end) end
end
ctx.opts.onClose = function() Lp.stop() end
ctx.ready()

-- Help stays available from its manual menu; never auto-open onboarding.
-- ---------- first-time auto open (disabled) ----------
task.spawn(function()
	if true then return end
	local t0 = os.clock()
	while os.clock() - t0 < 120 do
		local rp = player:GetAttribute("RoundsPlayed")
		local picking = player:GetAttribute("StarterPickHold") == true or player:GetAttribute("StarterPickNeeded") == true
		if rp ~= nil and not picking then
			if rp ~= 0 then return end
			task.wait(4) -- let the pick reveal / join popups settle
			if player:GetAttribute("StarterPickHold") == true or player:GetAttribute("StarterPickNeeded") == true then continue end
			if player:GetAttribute("InRound") == true then return end
			-- Nov 10 (new-player tutorial, SOPTutorialClient): while the 4-card tutorial runs for this player it replaces this
			-- auto-open (the panel still opens from the Arena screen's "How to Play"). NewPlayerTutorial off = as before.
			local tf = RS:FindFirstChild("NewPlayerTutorial")
			if tf and tf:IsA("BoolValue") and tf.Value == true then
				local w0 = os.clock()
				while player:GetAttribute("SOPTutorialDone") == nil and os.clock() - w0 < 10 do task.wait(0.5) end
				if player:GetAttribute("SOPTutorialDone") == false then return end
			end
			-- Nov 10 journey QA (task b069d3e3): one big pop-up at a time (ReplicatedStorage.OnePopupAtATime false = old timing):
			-- wait for the starter "roll" hint / an open roll screen to go first (up to 12 s), never open over them
			do
				local q = RS:FindFirstChild("OnePopupAtATime")
				if not (q and q:IsA("BoolValue") and q.Value == false) then
					local pg = player:FindFirstChildOfClass("PlayerGui")
					local function busy()
						if not pg then return false end
						if pg:FindFirstChild("StarterRollHint") or pg:FindFirstChild("StarterPickGui") then return true end
						local r = pg:FindFirstChild("RollUI")
						return r ~= nil and r:IsA("ScreenGui") and r.Enabled
					end
					local w0 = os.clock()
					while busy() and os.clock() - w0 < 12 do task.wait(0.5) end
					if player:GetAttribute("InRound") == true or busy() then return end
				end
			end
			-- All waits above may cross a round or another starter-pick step.
			if player:GetAttribute("InRound") == true or player:GetAttribute("StarterPickHold") == true or player:GetAttribute("StarterPickNeeded") == true then return end
			gui.Enabled = true
			return
		end
		task.wait(1)
	end
end)
````

## s0325-part-1

Path: `StarterGui/IndexGUI/DarkSkin.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `51f284eb566224f04ae889b2beb4e7f0fc4861c98ebb0d5b371d810b73c79a30`.

````lua
-- Nov 10 2026 (GUI part 2): the Index now draws itself in the white SOPWhiteKit look (IndexView + SOPWhiteSkin), so the
-- Shop-ribbon repaint this slot used to run is switched off here. ROLLBACK: put the lines below back (remove the leading "--").
--[[
-- ShopSkin (Tab, overnight GUI lane, Nov 2 2026; replaces the Oct 22 DarkSkin in this script slot). Owner, Nov 1 10:56 PM: every
-- main GUI gets the Shop GUI's design + colour scheme. A SEPARATE LocalScript so the menu's own view script stays untouched
-- (RollView is locked): it only runs ReplicatedStorage.ShopStyle.skin on this ScreenGui - look only, no wiring/odds/data change.
-- ROLLBACK: disable this script (the view's own white Shop-kit look stays) or put the old DarkSkin source back
-- (ServerStorage.SOPovnB_Removed_gui).
local RS = game:GetService("ReplicatedStorage")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
local ok, ShopStyle = pcall(function() return require(RS:WaitForChild("ShopStyle", 10)) end)
if ok and ShopStyle then ShopStyle.skin(gui) end

]]
````

## s0326-part-1

Path: `StarterGui/IndexGUI/IndexView.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `6d603e3fe28eb466af9adfac5b18a4a3afa2854658dc48192fe05a516972276e`.

````lua
-- IndexView v6 (Gritz, Oct 31 2026): the Index rebuilt in the Shop's look on ReplicatedStorage.SopUI.
-- Layout (top to bottom): "N/17" found chip, "Your Profile!" header, hero card (headshot + Battle Pass level badge,
-- display name, XP bar, gold "Equipped!" card), 4 stat chips, Blessings! / Rewards! tabs, rarity filters + blessing grid,
-- quest reward cards (v7, IndexQuests tracks). Background: white panel with a wide, very faint drifting star pattern (off with ReducedMotion).
-- Data and hooks unchanged from v2: InventoryUpdate FullKitList / KitAdded, RequestInventory:FireServer(), leaderstats +
-- stat attributes, KitUseCount_<name>, CurrentKit, BattlePassData level math, ClaimIndexMilestone (FireServer(i),
-- "Milestones" / "Granted"), PlayerCard.OpenPlayerCard, DP_Close / console B via SopUI. No DataStore code.
-- ROLLBACK: delete this LocalScript and put the previous IndexView (v2, Tab Oct 14) back from
-- ServerStorage.SOPv573_Removed.IndexView_v572 (source also in GRITZ/scripts/StarterGui/IndexGUI/IndexView.client.lua).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local Catalog = require(RS:WaitForChild("BlessingCatalog"))
local okBP, BPData = pcall(function() return require(RS:WaitForChild("BattlePassData", 5)) end)
local XPL = (okBP and BPData and BPData.XP_PER_LEVEL) or 3000
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
-- LAG PASS 2 (Tab, Nov 10 2026, the owner: "SUPER SUPER laggy ... minimize unnecessary stuff ... looks the same visually yet takes up
-- less lag"): the Index used to build all of its ~2,100 objects the moment a player joined, for a panel most players open later
-- or never. Now it is built the first time it is opened (whatever opens it sets Enabled, as before), then opens exactly as
-- before (ctx.ready() runs the normal open; a controller's selection lands inside it). Only the data side still starts at join:
-- the owned-blessings list is asked for and kept, so the cards are right the moment they are drawn.
-- SWITCH: ReplicatedStorage.SOPLazyMenus (BoolValue, default true). false = built at join as before.
local lazyOpen = false
local preOwned = nil
do
	local f = RS:FindFirstChild("SOPLazyMenus")
	if f and f:IsA("BoolValue") and f.Value == true then
		gui.Enabled = false -- (as before: closed until something opens it)
		local inv = RS:WaitForChild("InventoryUpdate", 5)
		local preConn = nil
		if inv then
			preConn = inv.OnClientEvent:Connect(function(action, data)
				if action == "FullKitList" and type(data) == "table" then
					preOwned = {}
					for kitName in pairs(data) do preOwned[kitName] = true end
				elseif action == "KitAdded" then
					preOwned = preOwned or {}
					preOwned[data] = true
				end
			end)
		end
		local req = RS:FindFirstChild("RequestInventory")
		if req then req:FireServer() end
		local sig = gui:GetPropertyChangedSignal("Enabled")
		while not gui.Enabled do
			sig:Wait()
			if not gui.Enabled then task.wait() end -- (a test emulator whose Wait returns at once still yields here)
		end
		if preConn then preConn:Disconnect() end
		lazyOpen = true
	end
end
gui.Enabled = false -- (lazy: closed while it builds; it opens the normal way at the end of this script)
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end

local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local GREY = hex("6E6A8F")
local otext, ptext, frame, corner, stroke, img, hit, new = K.otext, K.ptext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new

local ICON = {
	hud_timer = "rbxassetid://80031726661097",
	hud_trophy = "rbxassetid://125136464314563",
	hud_ko = "rbxassetid://111506393557292",
	hud_alive = "rbxassetid://112165457602369",
	ui_book = "rbxassetid://105367631010240",
	cur_roll = "rbxassetid://80161755444471",
	cur_cash = "rbxassetid://89949741033281",
}
local BL_ART = {
	["Kangaroo"] = "rbxassetid://105227867047922",
	["Flash"] = "rbxassetid://97114264630066",
	["Tank"] = "rbxassetid://138243221736016",
	["Swimmer"] = "rbxassetid://97772569775814",
	["Hot Potato"] = "rbxassetid://88392394927831",
	["Sloth"] = "rbxassetid://87577031608451",
	["Phantom"] = "rbxassetid://91381023193869",
	["Web Shooter"] = "rbxassetid://71891550094851",
	["Keyboard Warrior"] = "rbxassetid://72461600563111",
	["Phoenix"] = "rbxassetid://79409599997087",
	["Judas"] = "rbxassetid://135712896651908",
	["Berserker"] = "rbxassetid://85770690157443",
	["Infinity"] = "rbxassetid://111298084331375",
	["Necromancer"] = "rbxassetid://93440338143132",
	["Seraph"] = "rbxassetid://73056765683371",
	["Chronos"] = "rbxassetid://115864487614744",
	["Builderman"] = "rbxassetid://80337170892137",
}
-- final roll odds (09-DESIGN-PHILOSOPHY: 60 / 24 / 12 / 3 / 0.9 / 0.1)
local CHANCE = { COMMON = "60%", RARE = "24%", EPIC = "12%", LEGENDARY = "3%", MYTHICAL = "0.9%", CELESTIAL = "0.1%" }

-- ===== helpers =====
local function rarityWord(r) return string.upper(string.sub(r, 1, 1)) .. string.lower(string.sub(r, 2)) end
local function fitSize(s, size, maxW)
	local w = K.textW(s, size)
	return w > maxW and math.max(10, math.floor(size * maxW / w)) or size
end
local function useAttr(name) return "KitUseCount_" .. (string.gsub(name, "[^%w_]", "_")) end
-- rarity -> SopUI palette (COMMON uses mint because grey is the "not found" card)
local function rpal(r)
	if r == "COMMON" then return "mint" end
	return K.RARITY[r] or "blue"
end
-- set an otext label and shrink it to fit maxW
local function setFit(l, sh, set, txt, base, maxW)
	local s = fitSize(txt, base, maxW)
	l.TextSize = s
	if sh then sh.TextSize = s end
	set(txt)
end
-- white chip in the Shop's balance-box look; returns the inner box and the holder
local function whiteChip(parent, x, y, w, h, r, z, name)
	local holder = frame(parent, { Name = name or "Chip", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local d = frame(holder, { Name = "Drop", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"),
		BackgroundTransparency = 0.6, ZIndex = z })
	corner(d, r + 2)
	local box = frame(holder, { Name = "Box", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundColor3 = WHITE, ZIndex = z + 1 })
	corner(box, r)
	stroke(box, 3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("EEF1F8")) }, box)
	return box, holder
end
-- Battle Pass level, XP into it, XP needed for the next (0 at max): BattlePassData's own math, flat curve as fallback
local function levelInfo(xp)
	if okBP and BPData and BPData.progress then
		local ok, l, into, need = pcall(BPData.progress, BPData, xp)
		if ok and l then return l, into or 0, need or 0 end
	end
	local l = (okBP and BPData and BPData.levelFromXP) and BPData:levelFromXP(xp) or (math.floor(xp / XPL) + 1)
	return l, xp % XPL, XPL
end

-- ===== panel =====
local PHONE = DP.IsPhone == true
-- Nov 10 GUI part 2: the white look (SOPWhiteKit shell header + navy round X, SOPWhiteSkin cards/text). Phones: 880 wide (was
-- 980) and a slim edge overhang, so the panel draws ~10 % bigger and its smallest text reaches 11+ px on an iPhone SE.
local W = PHONE and 880 or 1080
local H0 = PHONE and 404 or 700
local WK = require(RS:WaitForChild("SOPWhiteKit"))
local WS = require(RS:WaitForChild("SOPWhiteSkin"))
local ctx = K.panel(gui, { W = W, H = H0, phoneH = H0, title = "", OV = { L = 20, R = 20, T = 24, B = 16 }, displayOrder = 193 })
WS.wrap(ctx)
local H = ctx.fillHeight(H0, PHONE and 440 or 800)
local panel, pop, fx = ctx.panel, ctx.pop, ctx.fx
local IW, IH = W - 10, H - 10
local HH = PHONE and 76 or 100
local shell = WK.shell(ctx, { title = "Index", sub = "Your profile, blessings, rewards and items.", icon = ART.ic_index,
	accent = WK.C.sky, headerH = HH, seed = 13, subW = PHONE and 520 or 520 })

-- ===== background (v7): a wide, very faint tiled star pattern like the Shop's icon pattern; the whole sheet drifts slowly =====
local starLayer = frame(panel, { Name = "Stars", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 2 })
local SP = 120 -- spacing between stars (design px)
local sheet = frame(starLayer, { Name = "StarSheet", Size = UDim2.fromOffset(IW + SP * 2, IH + SP * 2), ZIndex = 2 })
do
	local cols, rows = math.ceil((IW + SP * 2) / SP), math.ceil((IH + SP * 2) / SP)
	for row = 0, rows do
		for col = 0, cols do
			local off = (row % 2 == 1) and SP / 2 or 0
			local s = ((row + col) % 3 == 0) and 26 or 20
			img(sheet, ART.ic_star, { Name = "Star", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s, s),
				Position = UDim2.fromOffset(col * SP + off, row * SP), Rotation = ((row * 7 + col * 13) % 5 - 2) * 9,
				ImageTransparency = 0.9, ZIndex = 2 })
		end
	end
end
local starConn = nil
local sheetT = 0
local function stopStars()
	if starConn then starConn:Disconnect() starConn = nil end
end
local function stepStars(dt)
	sheetT += dt
	local o = (sheetT * 6) % SP -- 6 px/s, wraps every SP so the pattern looks endless
	sheet.Position = UDim2.fromOffset(-SP + o, -SP + o)
end
local function startStars()
	stopStars()
	if K.reduced() or not gui.Enabled then return end
	starConn = RunService.Heartbeat:Connect(stepStars)
end

-- ===== top-right found chip ("N/17") =====
local FCW, FCH = 156, 56
if PHONE then FCW, FCH = 136, 46 end
local foundBox = whiteChip(pop, 5 + IW - 46 - 27 - 18 - FCW, 5 + math.floor((HH - FCH) / 2), FCW, FCH, 14, 22, "FoundChip")
K.shadowedImg(foundBox, ART.ic_star, -16, -10, 58, 58, 25, 3, 0.45, "FoundStar")
local foundText = ptext(foundBox, { name = "FoundText", text = "0/" .. Catalog.Total, x = 44, y = 0, w = FCW - 4 - 44 - 12, h = FCH - 4, size = 30,
	color = NAVY, alignX = Enum.TextXAlignment.Right, z = 27 })

-- ===== layout grid (design px inside the panel) =====
local LX, LW, RX, RW
if PHONE then
	LX, LW = 14, 330
	RX = LX + LW + 14
	RW = IW - RX - 14
else
	LX, LW = 22, IW - 44
	RX, RW = LX, LW
end
local HEAD_Y = HH + 12 -- the shell header names the panel; the old "Your Profile!" title row is gone
local HERO_Y = HEAD_Y
local HERO_H = PHONE and 142 or 150
local STAT_Y = HERO_Y + HERO_H + (PHONE and 6 or 12)
local STAT_H = PHONE and 44 or 66 -- v7: phone has 3 rows of 2 (Wins/KOs, Rounds/Played, Rolls/Deaths)
local TAB_Y = PHONE and HEAD_Y or (STAT_Y + STAT_H + 12)
local TAB_H = PHONE and 54 or 52 -- p2: 44 drew ~29 px on an 844x390 phone
local PILL_Y = TAB_Y + TAB_H + (PHONE and 6 or 8)
local PILL_H = PHONE and 46 or 40 -- p2: 34 drew ~22 px on an 844x390 phone
local GRID_Y = PILL_Y + PILL_H + (PHONE and 6 or 8)
local BOTTOM = PHONE and 10 or 14
local GRID_H = IH - GRID_Y - BOTTOM

-- ===== profile header + hero card =====
local hero = ctx.card(panel, LX, HERO_Y, LW, HERO_H, { "6FC3FF", "2FB8E0", "16A99A" }, { name = "Hero", hero = true, radius = 20, z = 5, rot = 10 })
local hfw, hfh = LW - 8, HERO_H - 8

-- sunburst rays + soft glow inside a card face (the Shop's art() without the icon)
local function sunburst(c, cx, cy, size, alpha, glow, speed)
	local rays = img(c.face, ART.rays_hero or ART.rays_card, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(size, size), ImageTransparency = 1 - alpha, ScaleType = Enum.ScaleType.Stretch, ZIndex = 2 })
	fx:spin(rays, c.g, speed or 9, 0)
	local gl = img(c.face, ART.fx_softglow, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(glow, glow), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.1, ZIndex = 4 })
	fx:breathe(gl, c.g, c.idx)
	return rays, gl
end

local function openPlayerCard()
	local pg = player:FindFirstChild("PlayerGui")
	local pcg = pg and pg:FindFirstChild("PlayerCard")
	local ev = pcg and pcg:FindFirstChild("OpenPlayerCard")
	if ev then
		K.sfx("Click", 0.5)
		ctx.close()
		task.delay(0.16, function() ev:Fire() end)
	end
end

local AV = PHONE and 72 or 112
local AX = PHONE and 10 or 18
local AY = PHONE and 10 or math.floor((hfh - AV) / 2)
sunburst(hero, AX + AV / 2, AY + AV / 2, PHONE and 900 or 1500, 0.27, AV + 70, 6)
-- headshot in a white ring (tap -> PlayerCard)
local ring = frame(hero.face, { Name = "AvatarRing", Position = UDim2.fromOffset(AX, AY), Size = UDim2.fromOffset(AV, AV), BackgroundColor3 = WHITE, ZIndex = 8 })
corner(ring, AV / 2)
stroke(ring, 5)
local avatar = img(ring, "", { Name = "Avatar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8), ZIndex = 9 })
corner(avatar, AV / 2)
task.spawn(function()
	local ok, content = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
	end)
	if ok and type(content) == "string" then avatar.Image = content end
end)
hit(ring, "OpenCard", 40).Activated:Connect(openPlayerCard)
-- gold level badge on the ring
local LB = PHONE and 36 or 46
local badge = frame(hero.face, { Name = "LevelBadge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(AX + AV - LB * 0.3, AY + AV - LB * 0.3),
	Size = UDim2.fromOffset(LB, LB), BackgroundColor3 = WHITE, ZIndex = 11 })
corner(badge, LB / 2)
stroke(badge, 3)
K.grad(badge, "gold")
K.gloss(badge, LB, LB / 2, 11)
local lvlL, setLvlBadge, lvlSh = otext(badge, { name = "LevelNum", text = "1", x = 0, y = -1, w = LB, h = LB, size = math.floor(LB * 0.5), sw = 6, sh = 2, z = 13 })

-- name, level text, XP bar, equipped card
local NX = AX + AV + (PHONE and 12 or 20)
local MW = PHONE and 0 or 280
local NW = PHONE and (hfw - NX - 8) or (hfw - NX - MW - 30)
local NAME_BASE = PHONE and 26 or 42
local nameL, setName, nameSh = otext(hero.face, { name = "DisplayName", text = "", x = NX, y = PHONE and 4 or 14, w = NW, h = PHONE and 32 or 48,
	size = NAME_BASE, sw = PHONE and 8 or 11, sh = PHONE and 2 or 4, z = 10, alignX = Enum.TextXAlignment.Left })
setFit(nameL, nameSh, setName, player.DisplayName or player.Name, NAME_BASE, NW)
local _, setLvlText = otext(hero.face, { name = "LevelText", text = "Level 1", x = NX, y = PHONE and 36 or 64, w = NW, h = PHONE and 20 or 26,
	size = PHONE and 18 or 22, sw = 6, sh = 2, z = 10, alignX = Enum.TextXAlignment.Left })
local xpBar = ctx.bar(hero.face, NX, PHONE and 58 or 96, NW, PHONE and 24 or 34, { name = "XPBar", pal = "gold", z = 10, size = PHONE and 18 or 20 }) -- gui2: 15 (14 drew 8.49 px on Android)

local eq = {}
do
	local ex, ey, ew, eh
	if PHONE then
		ex, ey, ew, eh = 8, 90, hfw - 16, hfh - 90 - 4
	else
		ex, ey, ew, eh = hfw - MW - 12, 12, MW, hfh - 24
	end
	local mc = ctx.card(hero.face, ex, ey, ew, eh, "gold", { name = "Equipped", radius = PHONE and 12 or 16, z = 10, noCascade = true })
	local mfw, mfh = ew - 8, eh - 8
	local as = PHONE and (mfh - 6) or 88
	local ax, ay = PHONE and 6 or 10, PHONE and 3 or math.floor((mfh - as) / 2)
	sunburst(mc, ax + as / 2, ay + as / 2, PHONE and 220 or 380, 0.22, as + 26, 9)
	local _, artI, artS = K.shadowedImg(mc.face, ART.ic_blessings, ax, ay, as, as, 5, 4, 0.6, "EqArt")
	local tx = ax + as + (PHONE and 8 or 10)
	local tw = mfw - tx - 8
	if PHONE then
		local eqW = math.min(96, math.floor(tw * 0.4))
		otext(mc.face, { name = "EqTitle", text = "Equipped!", x = tx, y = 0, w = eqW, h = mfh, size = math.max(17, fitSize("Equipped!", 18, eqW)), sw = 5, sh = 2, z = 10,
			alignX = Enum.TextXAlignment.Left })
		eq.nameX, eq.nameW, eq.base = tx + eqW + 6, tw - eqW - 6, 22
		eq.l, eq.set, eq.sh = otext(mc.face, { name = "EqName", text = "", x = eq.nameX, y = -1, w = eq.nameW, h = mfh, size = 22, sw = 6, sh = 2, z = 10,
			alignX = Enum.TextXAlignment.Left })
	else
		otext(mc.face, { name = "EqTitle", text = "Equipped!", x = tx, y = 10, w = tw, h = 32, size = fitSize("Equipped!", 28, tw), sw = 8, sh = 3, z = 10,
			alignX = Enum.TextXAlignment.Left })
		eq.nameW, eq.base = tw, 30
		eq.l, eq.set, eq.sh = otext(mc.face, { name = "EqName", text = "", x = tx, y = 50, w = tw, h = 42, size = 30, sw = 8, sh = 3, z = 10,
			alignX = Enum.TextXAlignment.Left })
	end
	eq.art, eq.artS = artI, artS
end

-- ===== stat chips =====
local STATS = {
	{ k = "wins", t = "Wins", icon = ICON.hud_trophy },
	{ k = "kos", t = "KOs", icon = ICON.hud_ko },
	{ k = "rounds", t = "Rounds", icon = ICON.hud_alive },
	{ k = "played", t = "Played", icon = ICON.hud_timer },
	{ k = "rolls", t = "Rolls", icon = ICON.cur_roll },
	{ k = "deaths", t = "Deaths", icon = ICON.hud_ko },
}
local statVal = {}
do
	local cols = PHONE and 2 or 6
	local gap = PHONE and 6 or 12
	local sw = math.floor((LW - (cols - 1) * gap) / cols)
	for i, s in ipairs(STATS) do
		local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
		local box = whiteChip(panel, LX + col * (sw + gap), STAT_Y + row * (STAT_H + gap), sw, STAT_H, 14, 6, "Stat_" .. s.k)
		local bw, bh = sw - 4, STAT_H - 4
		local is = bh - 14
		local ic = frame(box, { Name = "IconChip", Position = UDim2.fromOffset(7, 7), Size = UDim2.fromOffset(is, is), BackgroundColor3 = WHITE, ZIndex = 8 })
		corner(ic, is / 2)
		stroke(ic, 3)
		K.grad(ic, "sky")
		img(ic, s.icon, { Name = "StatIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), ZIndex = 9 })
		local tx = is + 16
		ptext(box, { name = "StatTitle", text = s.t, x = tx, y = PHONE and 1 or 5, w = bw - tx - 6, h = PHONE and 18 or 20, size = PHONE and 18 or 17, -- gui2: 15 on phones (13 drew 7.9 px on Android)
			color = GREY, alignX = Enum.TextXAlignment.Left, z = 9 })
		statVal[s.k] = ptext(box, { name = "StatValue", text = "0", x = tx, y = PHONE and 17 or 24, w = bw - tx - 6, h = PHONE and 22 or (bh - 28),
			size = PHONE and 19 or 28, color = NAVY, alignX = Enum.TextXAlignment.Left, z = 9 })
		-- Nov 2 day pass: long values ("49h 22m") were cut off at the chip's edge on PC; shrink to fit instead
		pcall(function()
			local lbl = statVal[s.k]
			local cap = Instance.new("UITextSizeConstraint")
			cap.MaxTextSize = PHONE and 19 or 28
			cap.MinTextSize = 10
			cap.Parent = lbl
			lbl.TextScaled = true
		end)
	end
end

-- ===== tabs =====
local TW = PHONE and math.min(190, math.floor((RW - 16) / 3)) or 230 -- v598: 3 tabs (Items! added)
local tabB = ctx.pill(panel, RX, TAB_Y, TW, TAB_H, "Blessings!", { pal = "green", size = PHONE and 20 or 24, name = "TabBlessings" })
local tabR = ctx.pill(panel, RX + TW + (PHONE and 8 or 12), TAB_Y, TW, TAB_H, "Rewards!", { pal = "grey", size = PHONE and 20 or 24, name = "TabRewards" })
local tabI = ctx.pill(panel, RX + 2 * (TW + (PHONE and 8 or 12)), TAB_Y, TW, TAB_H, "Items!", { pal = "grey", size = PHONE and 20 or 24, name = "TabItems" })
local tabBadge = frame(tabR.slot, { Name = "TabBadge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(30, 30),
	BackgroundColor3 = hex("F2423C"), ZIndex = 45, Visible = false })
corner(tabBadge, 15)
stroke(tabBadge, 3)
local _, setTabBadge = otext(tabBadge, { name = "BadgeNum", text = "", x = 0, y = -1, w = 30, h = 30, size = 18, sw = 5, sh = 1, z = 46 })

-- ===== Blessings view: filters + grid =====
local blessView = frame(panel, { Name = "BlessingsView", Size = UDim2.fromScale(1, 1), ZIndex = 4 })
local FILTERS = { { key = "ALL", t = "All", pal = "lime" } }
for _, r in ipairs(Catalog.RarityOrder) do table.insert(FILTERS, { key = r, t = rarityWord(r), pal = rpal(r) }) end
local filter = "ALL"
local pills = {}
do
	local pg = PHONE and 6 or 8
	-- Nov 10 GUI part 2: each pill as wide as its word (+ padding), so "Legendary" no longer shrinks to 8 px on phones
	local FS = PHONE and 18 or 20
	local tws, sum = {}, 0
	for i, f in ipairs(FILTERS) do tws[i] = math.max(PHONE and 54 or 80, K.textW(f.t, FS) + (PHONE and 18 or 28)) sum += tws[i] end
	local room = RW - (#FILTERS - 1) * pg
	local k = room / sum
	local x = RX
	for i, f in ipairs(FILTERS) do
		local pw = (i == #FILTERS) and (RX + RW - x) or math.floor(tws[i] * k)
		local p = ctx.pill(blessView, x, PILL_Y, pw, PILL_H, f.t, { pal = "grey", name = "Filter_" .. f.t, noCascade = true,
			size = fitSize(f.t, FS, pw - (PHONE and 8 or 16)), sw = PHONE and 4 or 6 })
		pills[i] = { p = p, f = f }
		x += pw + pg
	end
end
local SBW = PHONE and 6 or 8
local grid = new("ScrollingFrame", { Name = "Grid", Position = UDim2.fromOffset(RX, GRID_Y), Size = UDim2.fromOffset(RW, GRID_H), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = SBW, ScrollBarImageColor3 = hex("C9CCD6"), CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ClipsDescendants = true, ZIndex = 5, Selectable = false }, blessView)
local COLS = PHONE and 3 or 6
local CG = PHONE and 8 or 12
local GW = RW - SBW - 10
local CW = math.floor((GW - (COLS - 1) * CG) / COLS)
local CH = PHONE and 150 or 172
local GH = PHONE and 30 or 36
local GROUP_BASE = PHONE and 20 or 24

local function makeBlessCard(b, r)
	local c = ctx.card(grid, 0, 0, CW, CH, rpal(r), { name = "B_" .. b.name, radius = 16, z = 6, noShine = PHONE })
	local fw, fh = CW - 8, CH - 8
	local nameH = PHONE and 24 or 26
	local chipH = PHONE and 22 or 24
	local artY = nameH + 6
	local as = fh - artY - chipH - 12
	local _, artImg = ctx.art(c, fw / 2, artY + as / 2, math.floor(fw * 2.4), 0.24, math.floor(as * 1.25), { (fw - as) / 2, artY, as, as },
		BL_ART[b.name] or ART.ic_blessings, { noBob = PHONE })
	local nameBase = PHONE and 18 or 20
	local nl, setN, nsh = otext(c.face, { name = "BName", text = b.name, x = 4, y = 3, w = fw - 8, h = nameH, size = nameBase, sw = 6, sh = 2, z = 12 })
	local lock = img(c.face, ART.ic_lock, { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(fw / 2, artY + as / 2),
		Size = UDim2.fromOffset(as * 0.5, as * 0.5), ZIndex = 14, Visible = false })
	local ucW = PHONE and 56 or 62
	local ucBox, ucHolder = whiteChip(c.face, (fw - ucW) / 2, fh - chipH - 8, ucW, chipH, 10, 12, "UseChip")
	local ucT = ptext(ucBox, { name = "UseText", text = "x0", x = 0, y = 0, w = ucW - 4, h = chipH - 4, size = (PHONE or DP.IsConsole) and 17 or 16, color = NAVY, z = 14 })
	local hint, _, hintSh = otext(c.face, { name = "FindHint", text = "Roll to find!", x = 4, y = fh - chipH - 8, w = fw - 8, h = chipH,
		size = fitSize("Roll to find!", PHONE and 18 or 17, fw - 12), sw = 5, sh = 2, z = 12 })
	return { b = b, r = r, c = c, art = artImg, nl = nl, nsh = nsh, setName = setN, nameBase = nameBase, fw = fw, lock = lock,
		uc = ucHolder, ucT = ucT, hint = hint, hintSh = hintSh }
end

local groups, cards = {}, {}
do
	local byR = {}
	for _, b in ipairs(Catalog.List) do
		byR[b.rarity] = byR[b.rarity] or {}
		table.insert(byR[b.rarity], b)
	end
	for _, r in ipairs(Catalog.RarityOrder) do
		local list = byR[r]
		if list then
			local hdr = frame(grid, { Name = "Group_" .. r, Size = UDim2.fromOffset(GW, GH), ZIndex = 6 })
			local gl, gset, gsh = otext(hdr, { name = "GroupText", text = "", x = 14, y = 0, w = math.floor(GW * 0.6), h = GH, size = GROUP_BASE, sw = 7, sh = 2, z = 7,
				alignX = Enum.TextXAlignment.Left, color = Catalog.color(r) })
			local chance = ptext(hdr, { name = "GroupChance", text = "Roll chance " .. (CHANCE[r] or "?"), x = 0, y = 0, w = 220, h = GH,
				size = PHONE and 18 or 17, color = GREY, alignX = Enum.TextXAlignment.Left, z = 7 }) -- gui2: 15 (14 drew 8.49 px on Android)
			local g = { r = r, list = list, hdr = hdr, gl = gl, gset = gset, gsh = gsh, chance = chance, cards = {} }
			for _, b in ipairs(list) do
				local e = makeBlessCard(b, r)
				table.insert(g.cards, e)
				table.insert(cards, e)
			end
			table.insert(groups, g)
		end
	end
end

local function layoutGrid()
	local y = 4
	for _, g in ipairs(groups) do
		local on = filter == "ALL" or filter == g.r
		g.hdr.Visible = on
		for _, e in ipairs(g.cards) do e.c.slot.Visible = on end
		if on then
			g.hdr.Position = UDim2.fromOffset(4, y)
			y += GH + 4
			for j, e in ipairs(g.cards) do
				local col, row = (j - 1) % COLS, math.floor((j - 1) / COLS)
				e.c.slot.Position = UDim2.fromOffset(4 + col * (CW + CG), y + row * (CH + CG))
			end
			y += math.ceil(#g.cards / COLS) * (CH + CG) + 4
		end
	end
	grid.CanvasSize = UDim2.fromOffset(0, y + 8)
end

local function setFilter(key)
	filter = key
	for _, e in ipairs(pills) do
		ctx.setPal(e.p, e.f.key == key and e.f.pal or "grey")
	end
	layoutGrid()
	grid.CanvasPosition = Vector2.zero
end
for _, e in ipairs(pills) do
	e.p.btn.Activated:Connect(function() setFilter(e.f.key) end)
end

-- ===== Rewards view (v7): one quest card per track (ReplicatedStorage.IndexQuests). Claim a tier -> the next, bigger goal
-- appears in the same card. Server: IndexQuestHandler (ClaimIndexQuest). =====
local okQ, Q = pcall(function() return require(RS:WaitForChild("IndexQuests", 10)) end)
if not okQ then Q = { Tracks = {}, ById = {} } end
-- per-track icon: custom art once uploaded (QART), in-game icons until then
local QART = { collect = "rbxassetid://138023781272616", wins = "rbxassetid://91563148520901", rounds = "rbxassetid://108838127274321", time = "rbxassetid://88235813306731", falls = "rbxassetid://101909307288042" }
local QFALL = { collect = ICON.ui_book, kos = ICON.hud_ko, wins = ICON.hud_trophy, rounds = ART.ic_swords, rolls = ICON.cur_roll,
	time = ICON.hud_timer, falls = ICON.hud_alive }
local REW_H = IH - PILL_Y - BOTTOM
local rewards = new("ScrollingFrame", { Name = "Rewards", Position = UDim2.fromOffset(RX, PILL_Y), Size = UDim2.fromOffset(RW, REW_H), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = SBW, ScrollBarImageColor3 = hex("C9CCD6"), CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ClipsDescendants = true, ZIndex = 5, Selectable = false, Visible = false }, panel)
local quests = {}
local miles = {}
local MH = PHONE and 78 or 96
local MG = PHONE and 8 or 12
local MILE_H = 4 + #Catalog.Milestones * (MH + MG) + 8
local QH = PHONE and 96 or 118
local QG = PHONE and 8 or 12
local function claimQuest(id)
	local e = quests[id]
	if not e then return end
	if e.state == "done" then ctx.toast("All " .. e.t.title .. " rewards claimed!", NAVY) return end
	if e.state ~= "ready" then ctx.toast(Q.questText(e.t, e.t.goals[e.tier + 1]) .. " to claim this!", NAVY) return end
	local remote = RS:FindFirstChild("ClaimIndexQuest")
	if remote then remote:FireServer(id) end
end
local function claimMile(i)
	local e = miles[i]
	if not e or e.state == "claimed" then return end
	if e.state ~= "ready" then ctx.toast("Find " .. e.def.count .. " blessings to claim this!", NAVY) return end
	local remote = RS:FindFirstChild("ClaimIndexMilestone")
	if remote then remote:FireServer(i) end
end
-- ===== Milestones (restored, batch 167): one card per Catalog.Milestone, above the quests.
-- Server: IndexMilestoneHandler (ClaimIndexMilestone). Same pattern as the archived v232 IndexView. =====
do
	local mw = RW - SBW - 10
	for i, m in ipairs(Catalog.Milestones) do
		local c = ctx.card(rewards, 4, 4 + (i - 1) * (MH + MG), mw, MH, "grey", { name = "Mile" .. i, radius = 16, z = 6 })
		local fw, fh = mw - 8, MH - 8
		local bs = fh - 12
		local mb = frame(c.face, { Name = "NeedBadge", Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(bs, bs), BackgroundColor3 = WHITE, ZIndex = 12 })
		corner(mb, bs / 2)
		stroke(mb, 3)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("E9ECF5")) }, mb)
		img(mb, ICON.ui_book, { Name = "BookIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.6, 0.6),
			ImageTransparency = 0.15, ZIndex = 13 })
		otext(mb, { name = "Need", text = tostring(m.count), x = 0, y = bs * 0.46, w = bs, h = bs * 0.5, size = math.floor(bs * 0.38), sw = 5, sh = 2, z = 14 })
		local pw, ph = PHONE and 116 or 150, PHONE and 40 or 52
		local x0 = bs + 18
		local iconS = PHONE and 26 or 34
		img(c.face, (m.reward == "rolls") and ICON.cur_roll or ICON.cur_cash, { Name = "RewardIcon", Position = UDim2.fromOffset(x0, PHONE and 5 or 8),
			Size = UDim2.fromOffset(iconS, iconS), ZIndex = 12 })
		local lw = fw - x0 - iconS - 8 - pw - 24
		otext(c.face, { name = "MileLabel", text = m.label, x = x0 + iconS + 8, y = PHONE and 4 or 7, w = lw, h = iconS,
			size = fitSize(m.label, PHONE and 20 or 26, lw), sw = 7, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left })
		local barH = PHONE and 20 or 26
		local bar = ctx.bar(c.face, x0, fh - barH - (PHONE and 8 or 12), fw - x0 - pw - 30, barH, { z = 12, size = PHONE and 13 or 16, name = "MileBar", pal = "lime" })
		local p = ctx.pill(c.face, fw - pw - 10, math.floor((fh - ph) / 2), pw, ph, "LOCKED", { pal = "grey", size = PHONE and 17 or 21, name = "MileBtn", noCascade = true, z = 14 })
		miles[i] = { c = c, p = p, bar = bar, def = m, state = "locked" }
		p.btn.Activated:Connect(function() claimMile(i) end)
	end
end
do
	local mw = RW - SBW - 10
	for i, t in ipairs(Q.Tracks) do
		local c = ctx.card(rewards, 4, MILE_H + 4 + (i - 1) * (QH + QG), mw, QH, t.pal, { name = "Quest_" .. t.id, radius = 18, z = 6 })
		local fw, fh = mw - 8, QH - 8
		-- big icon on a white disc
		local bs = fh - (PHONE and 12 or 16)
		local disc = frame(c.face, { Name = "IconDisc", Position = UDim2.fromOffset(PHONE and 8 or 10, math.floor((fh - bs) / 2)), Size = UDim2.fromOffset(bs, bs),
			BackgroundColor3 = WHITE, ZIndex = 12 })
		corner(disc, bs / 2)
		stroke(disc, 4)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("E6EAF4")) }, disc)
		local icon = img(disc, QART[t.id] or QFALL[t.id] or ART.ic_star, { Name = "QuestIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.8, 0.8), ZIndex = 13 })
		-- right column: reward chip (the star of the card) above the claim button
		local RCW = PHONE and 132 or 176
		local rx = fw - RCW - (PHONE and 8 or 12)
		local chipH = PHONE and 38 or 48
		local btnH = PHONE and 34 or 44
		local gapY = math.floor((fh - chipH - btnH) / 3)
		local chip = whiteChip(c.face, rx, gapY, RCW, chipH, 12, 12, "RewardChip")
		local riS = chipH - 10
		local rIcon = img(chip, ICON.cur_cash, { Name = "RewardIcon", Position = UDim2.fromOffset(4, 1), Size = UDim2.fromOffset(riS, riS), ZIndex = 15 })
		local rText = ptext(chip, { name = "RewardText", text = "", x = riS + 8, y = 0, w = RCW - riS - 16, h = chipH - 4, size = PHONE and 19 or 25,
			color = NAVY, alignX = Enum.TextXAlignment.Left, z = 15 })
		local p = ctx.pill(c.face, rx, gapY * 2 + chipH, RCW, btnH, "CLAIM!", { pal = "grey", size = PHONE and 17 or 21, name = "QuestBtn", noCascade = true, z = 14 })
		-- middle: title + tier, quest text, progress bar
		local mx = (PHONE and 8 or 10) + bs + (PHONE and 10 or 16)
		local mwid = rx - mx - (PHONE and 10 or 16)
		local _, setTitle = otext(c.face, { name = "TrackTitle", text = t.title, x = mx, y = PHONE and 4 or 6, w = mwid, h = PHONE and 20 or 26,
			size = PHONE and 17 or 21, sw = 5, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left })
		local ql, setQuest = otext(c.face, { name = "QuestText", text = "", x = mx, y = PHONE and 24 or 32, w = mwid, h = PHONE and 28 or 36,
			size = PHONE and 22 or 29, sw = 7, sh = 3, z = 12, alignX = Enum.TextXAlignment.Left })
		local barH = PHONE and 20 or 26
		local bar = ctx.bar(c.face, mx, fh - barH - (PHONE and 8 or 12), mwid, barH, { z = 12, size = PHONE and 16 or 16, name = "QuestBar", pal = "lime" })
		quests[t.id] = { t = t, c = c, p = p, bar = bar, rIcon = rIcon, rText = rText, setTitle = setTitle, setQuest = setQuest, ql = ql, mwid = mwid,
			icon = icon, tier = 0, state = "locked", order = i }
		p.btn.Activated:Connect(function() claimQuest(t.id) end)
	end
	rewards.CanvasSize = UDim2.fromOffset(0, MILE_H + 4 + #Q.Tracks * (QH + QG) + 8)
end


-- ===== Items view (v598, Tab overnight GUI lane, Nov 2 2026): every round item, read LIVE from ReplicatedStorage.ItemSystem.ItemDefs
-- (Defs.Order + Defs.Items[id]: tool name, ui.rarity, ShortDesc / desc, color, optional icon = "rbxassetid://..."), so items added
-- later (ExtraDefs_* modules) show up here with no change. Grouped by rarity, one Shop-style card per item: a white badge with the
-- item's icon (or its initials in the item's own colour), the name, a rarity chip and what it does. Look only: no data, no remote.
local itemsView = new("ScrollingFrame", { Name = "ItemsList", Position = UDim2.fromOffset(RX, PILL_Y), Size = UDim2.fromOffset(RW, REW_H), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = SBW, ScrollBarImageColor3 = hex("C9CCD6"), CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ClipsDescendants = true, ZIndex = 5, Selectable = false, Visible = false }, panel)
local itemsBuilt = false
-- the hotbar's own item pictures (BackpackUI ITEM_PICS / ITEM_PIC_RECT, Open Cloud, moderation Approved): used when a def has no icon
local ITEM_PICS = {
	BananaPeel = { "rbxassetid://113632807348648", 20, 22, 212 },
	BlackHoleBomb = { "rbxassetid://124792379647535", 13, 8, 222 },
	BubbleWand = { "rbxassetid://87884579612536", 26, 29, 190 },
	CometGauntlet = { "rbxassetid://96487909941142", 24, 28, 206 },
	CycloneMachete = { "rbxassetid://120338286803321", 28, 28, 188 },
	Fireball = { "rbxassetid://94177406076683", 18, 23, 212 },
	FireworkRocket = { "rbxassetid://124650142704739", 12, 39, 206 },
	FreezeRay = { "rbxassetid://107795595912601", 17, 30, 204 },
	FrostAxe = { "rbxassetid://87006794026798", 31, 28, 186 },
	GustFan = { "rbxassetid://109756522119825", 20, 26, 198 },
	Hookshot = { "rbxassetid://86761822400512", 14, 26, 210 },
	JellyWall = { "rbxassetid://131448358406069", 24, 33, 209 },
	LaunchPad = { "rbxassetid://72285610000151", 30, 29, 205 },
	Longbow = { "rbxassetid://128317063784546", 27, 28, 189 },
	MagmaWrench = { "rbxassetid://71514665217866", 28, 26, 191 },
	MirrorDecoy = { "rbxassetid://132674941478657", 26, 25, 189 },
	PhoenixFeather = { "rbxassetid://98823315060879", 26, 28, 188 },
	RubberBall = { "rbxassetid://70972188435587", 24, 22, 211 },
	ShadowKnife = { "rbxassetid://121375880617101", 30, 28, 189 },
	Shield = { "rbxassetid://78978216832016", 19, 28, 203 },
	SlamHammer = { "rbxassetid://140052312622403", 29, 22, 194 },
	SpringGlove = { "rbxassetid://74434133751503", 19, 28, 208 },
	SwapBlaster = { "rbxassetid://92523804397956", 18, 23, 209 },
	Sword = { "rbxassetid://94660737754801", 26, 26, 190 },
	ThunderBat = { "rbxassetid://108635081888459", 26, 26, 193 },
	TurboSoda = { "rbxassetid://103150669079596", 20, 16, 214 },
	WindSword = { "rbxassetid://125343427275323", 26, 26, 189 },
}
local ITEM_RARITY_ORDER = { "Starter", "Common", "Rare", "Epic", "Legendary", "Mythical" }
local ITEM_PAL = { Starter = "grey", Common = "mint", Rare = "blue", Epic = "purple", Legendary = "gold", Mythical = "pink" }
local function itemInitials(name)
	local out = ""
	for w in string.gmatch(name, "%a+") do out ..= string.upper(string.sub(w, 1, 1)) if #out >= 2 then break end end
	if #out < 2 then out = string.upper(string.sub(name, 1, 2)) end
	return out
end
local function itemBlurb(id, def, Defs)
	local s = (Defs.ShortDesc and Defs.ShortDesc[id]) or (def.ui and def.ui.verb) or def.desc or ""
	s = tostring(s)
	if def.desc and #s < 24 and #tostring(def.desc) > #s then s = tostring(def.desc) end
	local first = string.match(s, "^(.-[%.!])%s") -- first sentence keeps the card readable
	if first and #first >= 18 then s = first end
	local cap = PHONE and 74 or 96 -- phones: shorter so the text never has to shrink under ~9 px on the smallest screens
	if #s > cap then
		local cut = string.sub(s, 1, cap - 3)
		cut = string.match(cut, "^(.*)%s%S*$") or cut -- end on a whole word
		s = cut .. "..."
	end
	s = string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2)
	return s
end
local function liveItemSet()
	local sw = RS:FindFirstChild("IndexLiveItemsOnly")
	if not (sw and sw:IsA("BoolValue") and sw.Value) then return nil end
	local s = sw:GetAttribute("Tools")
	-- With the live filter on, a missing list is still loading; an empty list really means zero drops.
	if type(s) ~= "string" then return nil, true end
	local set = {}
	for _, n in ipairs(string.split(s, "|")) do if n ~= "" then set[n] = true end end
	return set
end
local function buildItems()
	if itemsBuilt then return end
	itemsBuilt = true
	local okD, Defs = pcall(function() return require(RS:WaitForChild("ItemSystem", 10):WaitForChild("ItemDefs", 10)) end)
	if not okD or type(Defs) ~= "table" or type(Defs.Items) ~= "table" then
		ptext(itemsView, { name = "ItemsMissing", text = "Items are loading...", x = 0, y = 20, w = RW - 20, h = 40, size = 24, color = GREY })
		return
	end
	-- The server publishes the actual gated round pool. Never show archived cards while waiting for it.
	local live, waiting = liveItemSet()
	if waiting then
		ptext(itemsView, { name = "ItemsLoading", text = "Checking round items…", x = 4, y = 18, w = RW - 24, h = 44, size = 22, color = GREY })
		return
	end
	local list, seen, seenTool = {}, {}, {}
	local function add(id)
		local def = Defs.Items[id]
		if seen[id] or type(def) ~= "table" or not def.tool or def.hidden or def.removed or seenTool[def.tool] then return end
		if live and not live[def.tool] then return end
		-- A tool can have archived definitions. Show its current canonical definition only.
		local canonical = Defs.ByTool and Defs.ByTool[def.tool]
		if canonical and Defs.Items[canonical] and canonical ~= id then return end
		seen[id], seenTool[def.tool] = true, true
		table.insert(list, { id = id, def = def })
	end
	for _, id in ipairs(Defs.Order or {}) do add(id) end
	local rest = {}
	for id in pairs(Defs.Items) do if not seen[id] then table.insert(rest, id) end end
	table.sort(rest)
	for _, id in ipairs(rest) do add(id) end
	local byR = {}
	for _, e in ipairs(list) do
		local r = (e.def.ui and e.def.ui.rarity) or e.def.rarity or "Common"
		r = string.upper(string.sub(r, 1, 1)) .. string.lower(string.sub(r, 2))
		e.r = r
		byR[r] = byR[r] or {}
		table.insert(byR[r], e)
	end
	local order = table.clone(ITEM_RARITY_ORDER)
	for r in pairs(byR) do if not table.find(order, r) then table.insert(order, r) end end
	local mw = RW - SBW - 10
	local ICOLS = PHONE and 2 or 3
	local IG = PHONE and 8 or 12
	local IWc = math.floor((mw - (ICOLS - 1) * IG) / ICOLS)
	local IHc = PHONE and 104 or 128
	local y = 4
	if #list == 0 then
		ptext(itemsView, { name = "NoRoundItems", text = "No items in the round pool.", x = 4, y = 18, w = RW - 24, h = 44, size = 22, color = GREY })
		return
	end
	-- count line
	local cnt = whiteChip(itemsView, 4, y, PHONE and 150 or 180, PHONE and 34 or 40, 12, 6, "ItemCount")
	ptext(cnt, { name = "ItemCountText", text = #list .. " items", x = 0, y = 0, w = (PHONE and 150 or 180) - 4, h = (PHONE and 34 or 40) - 4,
		size = PHONE and 18 or 22, color = NAVY, z = 8 })
	ptext(itemsView, { name = "ItemsHint", text = "Grab them in rounds!", x = (PHONE and 162 or 196), y = y, w = mw - (PHONE and 166 or 200), h = PHONE and 34 or 40,
		size = PHONE and 17 or 19, color = GREY, alignX = Enum.TextXAlignment.Left, z = 7 })
	y += (PHONE and 34 or 40) + 8
	for _, r in ipairs(order) do
		local grp = byR[r]
		if grp then
			local pal = ITEM_PAL[r] or "blue"
			local hdr = frame(itemsView, { Name = "ItemGroup_" .. r, Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(mw, GH), ZIndex = 6 })
			otext(hdr, { name = "GroupText", text = r .. " (" .. #grp .. ")", x = 14, y = 0, w = math.floor(mw * 0.7), h = GH, size = GROUP_BASE, sw = 7, sh = 2, z = 7,
				alignX = Enum.TextXAlignment.Left, color = hex(K.PAL[pal] and K.PAL[pal][2] or "4FAAF8") })
			y += GH + 4
			for j, e in ipairs(grp) do
				local col, row = (j - 1) % ICOLS, math.floor((j - 1) / ICOLS)
				local c = ctx.card(itemsView, 4 + col * (IWc + IG), y + row * (IHc + IG), IWc, IHc, pal, { name = "Item_" .. e.id, radius = 16, z = 6, noShine = PHONE })
				local fw, fh = IWc - 8, IHc - 8
				local bs = fh - (PHONE and 30 or 18) -- Nov 10: smaller badge on phones, so the name + text get room
				local bx, by = PHONE and 7 or 9, math.floor((fh - bs) / 2)
				local disc = frame(c.face, { Name = "ItemBadge", Position = UDim2.fromOffset(bx, by), Size = UDim2.fromOffset(bs, bs), BackgroundColor3 = WHITE, ZIndex = 12 })
				corner(disc, 14)
				stroke(disc, 4)
				new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("E6EAF4")) }, disc)
				local icon = e.def.icon or (e.def.ui and e.def.ui.icon)
				local pic = ITEM_PICS[e.id]
				if not (type(icon) == "string" and string.find(icon, "rbxassetid://", 1, true)) and pic then
					local ii = img(disc, pic[1], { Name = "ItemIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), ZIndex = 13 })
					ii.ImageRectOffset = Vector2.new(pic[2], pic[3])
					ii.ImageRectSize = Vector2.new(pic[4], pic[4])
				elseif type(icon) == "string" and string.find(icon, "rbxassetid://", 1, true) then
					img(disc, icon, { Name = "ItemIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.82), ZIndex = 13 })
				else
					local col3 = typeof(e.def.color) == "Color3" and e.def.color or hex(K.PAL[pal] and K.PAL[pal][2] or "4FAAF8")
					local ini = itemInitials(e.def.tool)
					otext(disc, { name = "Initials", text = ini, x = 0, y = -2, w = bs, h = bs, size = math.floor(bs * 0.46), sw = 8, sh = 3, z = 14, color = col3 })
				end
				local tx = bx + bs + (PHONE and 8 or 12)
				local tw = fw - tx - (PHONE and 6 or 10)
				-- Nov 10: phones drop the rarity chip (the group title above already names the rarity) and give the name the full width
				local chipRoom = PHONE and 0 or 104
				local nmSize = math.max(PHONE and 16 or 18, fitSize(e.def.tool, PHONE and 19 or 24, tw - chipRoom))
				local nmL = otext(c.face, { name = "ItemName", text = e.def.tool, x = tx, y = PHONE and 4 or 6, w = tw - chipRoom, h = PHONE and 26 or 32, size = nmSize,
					sw = PHONE and 6 or 7, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left })
				nmL.TextTruncate = Enum.TextTruncate.AtEnd
				if not PHONE then
					local rcW, rcH = 96, 26
					local rc = whiteChip(c.face, fw - rcW - 8, 8, rcW, rcH, 9, 12, "RarityChip")
					ptext(rc, { name = "RarityText", text = r, x = 0, y = 0, w = rcW - 4, h = rcH - 4, size = fitSize(r, 17, rcW - 10),
						color = hex(K.PAL[pal] and K.PAL[pal][3] or "3386D3"), z = 14 })
				end
				local blurb = itemBlurb(e.id, e.def, Defs)
				local dy = (PHONE and 32 or 40)
				local dl, _, dsh = otext(c.face, { name = "ItemDesc", text = blurb, x = tx, y = dy, w = tw, h = fh - dy - (PHONE and 4 or 6),
					size = PHONE and 17 or 17, sw = 4, sh = 1, z = 12, alignX = Enum.TextXAlignment.Left })
				for _, lb in ipairs({ dl, dsh }) do
					if lb then lb.TextWrapped = true lb.TextYAlignment = Enum.TextYAlignment.Top lb.LineHeight = 1.0 end
				end
				-- shrink long blurbs until they fit the card (2-3 lines)
				local ts = dl.TextSize
				local maxLines = math.max(1, math.floor((fh - dy - 6) / ts))
				while ts > (PHONE and 16 or 13) do
					local need = math.ceil(K.textW(blurb, ts) / math.max(1, tw - 6)) + 0.4
					if need * ts <= fh - dy - 4 then break end
					ts -= 1
				end
				dl.TextSize = ts
				if dsh then dsh.TextSize = ts end
			end
			y += math.ceil(#grp / ICOLS) * (IHc + IG) + 6
		end
	end
	itemsView.CanvasSize = UDim2.fromOffset(0, y + 8)
end

local function setTab(t)
	ctx.setPal(tabB, t == "B" and "green" or "grey")
	ctx.setPal(tabR, t == "R" and "green" or "grey")
	ctx.setPal(tabI, t == "I" and "green" or "grey")
	if t == "I" then buildItems() end
	blessView.Visible = t == "B"
	rewards.Visible = t == "R"
	itemsView.Visible = t == "I"
end
tabB.btn.Activated:Connect(function() setTab("B") end)
tabR.btn.Activated:Connect(function() setTab("R") end)
tabI.btn.Activated:Connect(function() setTab("I") end)
do -- Nov 10: the live item list changed (an item was shelved / un-shelved, or the switch flipped): rebuild the Items tab
	local liveSw = RS:FindFirstChild("IndexLiveItemsOnly")
	if liveSw and liveSw:IsA("BoolValue") then
		local function rebuild()
			if not itemsBuilt then return end
			itemsBuilt = false
			for _, c in ipairs(itemsView:GetChildren()) do c:Destroy() end
			itemsView.CanvasSize = UDim2.new()
			if itemsView.Visible then buildItems() end
		end
		liveSw:GetAttributeChangedSignal("Tools"):Connect(rebuild)
		liveSw.Changed:Connect(rebuild)
	end
end

-- ===== data (same as v2) =====
local ownedKits = preOwned or {} -- v820: no Default blessing (LAG PASS 2: seeded from the join-time list)
local claimed = {}
local questReady, mileReady = 0, 0
local function ownedCount()
	local n = Catalog.percentOwned(ownedKits)
	return n
end
local function refreshMiles()
	local n = ownedCount()
	local ready = 0
	local list = {}
	for id, e in pairs(quests) do
		local t = e.t
		local tier = Q.tier(player, id)
		e.tier = tier
		if tier >= #t.goals then
			local last = t.goals[#t.goals]
			e.setTitle(t.title .. "  -  ALL DONE")
			local txt = Q.questText(t, last)
			e.setQuest(txt)
			e.ql.TextSize = fitSize(txt, PHONE and 22 or 29, e.mwid)
			e.bar.set(1, "COMPLETE")
			e.rText.Text = "All claimed!"
			e.rIcon.Image = ART.ic_check
			ctx.setPal(e.c, "grey") ctx.setPal(e.p, "dark") e.p.set("DONE") e.state = "done"
			e.rank = 3
		else
			local goal = t.goals[tier + 1]
			local rw = t.rewards[tier + 1]
			local have = Q.statValue(player, t, n)
			e.setTitle(t.title .. "  -  Tier " .. (tier + 1) .. "/" .. #t.goals)
			local txt = Q.questText(t, goal)
			e.setQuest(txt)
			e.ql.TextSize = fitSize(txt, PHONE and 22 or 29, e.mwid)
			local shown = math.min(have, goal)
			local btxt = t.time and (math.floor(shown / 60) .. "/" .. math.floor(goal / 60) .. " min") or (K.format(shown) .. "/" .. K.format(goal))
			e.bar.set(shown / goal, btxt)
			e.rText.Text = Q.rewardText(rw)
			e.rIcon.Image = (rw.kind == "rolls") and ICON.cur_roll or ICON.cur_cash
			if have >= goal then
				ctx.setPal(e.c, "gold") ctx.setPal(e.p, "lime") e.p.set("CLAIM!") e.state = "ready" ready += 1
				e.rank = 1
			else
				ctx.setPal(e.c, t.pal) ctx.setPal(e.p, "grey") e.p.set("IN PROGRESS") e.state = "locked"
				e.rank = 2
			end
			e.frac = shown / goal
		end
		table.insert(list, e)
	end
	-- ready first, then closest to done, finished tracks last
	table.sort(list, function(x, y)
		if x.rank ~= y.rank then return x.rank < y.rank end
		if x.rank == 2 and (x.frac or 0) ~= (y.frac or 0) then return (x.frac or 0) > (y.frac or 0) end
		return x.order < y.order
	end)
	for i, e in ipairs(list) do e.c.slot.Position = UDim2.fromOffset(4, MILE_H + 4 + (i - 1) * (QH + QG)) end
	questReady = ready
	tabBadge.Visible = (ready + mileReady) > 0
	setTabBadge(tostring(ready + mileReady))
end
local function refreshMilestones()
	local n = ownedCount()
	local ready = 0
	for i, e in ipairs(miles) do
		local m = e.def
		if player:GetAttribute("IndexMilestone_" .. i) == true then claimed[tostring(i)] = true end
		e.bar.set(math.min(n, m.count) / m.count, math.min(n, m.count) .. "/" .. m.count)
		if claimed[tostring(i)] == true then
			ctx.setPal(e.c, "dark") ctx.setPal(e.p, "grey") e.p.set("CLAIMED") e.state = "claimed"
		elseif n >= m.count then
			ctx.setPal(e.c, "gold") ctx.setPal(e.p, "lime") e.p.set("CLAIM!") e.state = "ready" ready += 1
		else
			ctx.setPal(e.c, "purple") ctx.setPal(e.p, "grey") e.p.set("LOCKED") e.state = "locked"
		end
	end
	mileReady = ready
	tabBadge.Visible = (questReady + ready) > 0
	setTabBadge(tostring(questReady + ready))
end
local function refreshGrid()
	local owned, total = Catalog.percentOwned(ownedKits)
	foundText.Text = owned .. "/" .. total
	for _, e in ipairs(cards) do
		local o = ownedKits[e.b.name] == true
		ctx.setPal(e.c, o and rpal(e.r) or "grey")
		e.art.ImageColor3 = o and WHITE or hex("2A2747")
		setFit(e.nl, e.nsh, e.setName, o and e.b.name or "???", e.nameBase, e.fw - 10)
		local uses = tonumber(player:GetAttribute(useAttr(e.b.name))) or 0
		e.ucT.Text = "x" .. K.format(uses)
		e.uc.Visible = o
		e.hint.Visible = not o
		if e.hintSh then e.hintSh.Visible = not o end
		e.lock.Visible = not o
	end
	for _, g in ipairs(groups) do
		local n = 0
		for _, b in ipairs(g.list) do if ownedKits[b.name] then n += 1 end end
		local txt = rarityWord(g.r) .. "! " .. n .. "/" .. #g.list
		g.gset(txt)
		g.chance.Position = UDim2.fromOffset(14 + K.textW(txt, GROUP_BASE) + 30, 0) -- gui2: room for the rarity ribbon (text at x 14 so the ribbon is not clipped by the grid)
	end
end
local function refreshProfile()
	local bpxp = tonumber(player:GetAttribute("BattlePassXP")) or 0
	local lvl, into, need = levelInfo(bpxp)
	setFit(lvlL, lvlSh, setLvlBadge, tostring(lvl), math.floor(LB * 0.5), LB - 6)
	setLvlText("Level " .. lvl)
	if need > 0 then
		xpBar.set(into / need, K.format(into) .. " / " .. K.format(need) .. " XP")
	else
		xpBar.set(1, "MAX LEVEL")
	end
	local ls = player:FindFirstChild("leaderstats")
	local wins = ls and ls:FindFirstChild("Wins")
	statVal.wins.Text = K.format(wins and wins.Value or 0)
	statVal.kos.Text = K.format(player:GetAttribute("Eliminations") or 0)
	statVal.rounds.Text = K.format(player:GetAttribute("RoundsPlayed") or 0)
	local gt = tonumber(player:GetAttribute("GameTime")) or 0
	statVal.played.Text = gt >= 36000 and string.format("%dh", math.floor(gt / 3600)) -- Nov 2 day: 10h+ shows hours only
		or string.format("%dh %dm", math.floor(gt / 3600), math.floor((gt % 3600) / 60))
	statVal.rolls.Text = K.format(tonumber(player:GetAttribute("TotalRolls")) or 0)
	statVal.deaths.Text = K.format(tonumber(player:GetAttribute("Deaths")) or 0)
	local kit = tostring(player:GetAttribute("CurrentKit") or "")
	if kit == "" or kit == "Default" then kit = "No blessing yet" end -- v820: Default is not shown as a blessing
	setFit(eq.l, eq.sh, eq.set, kit, eq.base, eq.nameW)
	local a = BL_ART[kit] or ART.ic_blessings
	eq.art.Image = a
	if eq.artS then eq.artS.Image = a end
end
local function refresh() refreshGrid() refreshMiles() refreshMilestones() end

local invEvent = RS:WaitForChild("InventoryUpdate", 5)
if invEvent then
	invEvent.OnClientEvent:Connect(function(action, data)
		if action == "FullKitList" then
			ownedKits = {}
			for kitName in pairs(data) do ownedKits[kitName] = true end
			refresh()
		elseif action == "KitAdded" then
			ownedKits[data] = true
			refresh()
		end
	end)
end
local questEvent = RS:WaitForChild("ClaimIndexQuest", 5)
if questEvent then
	questEvent.OnClientEvent:Connect(function(action, id, tier, label)
		if action == "Granted" then
			K.sfx("Claim", 0.6)
			ctx.toast("Claimed " .. tostring(label) .. "!", hex("1FAA50"))
			task.defer(refreshMiles)
		end
	end)
end
local mileEvent = RS:WaitForChild("ClaimIndexMilestone", 5)
if mileEvent then
	mileEvent.OnClientEvent:Connect(function(action, a, b)
		if action == "Milestones" then
			claimed = a or {}
			refreshMilestones()
		elseif action == "Granted" then
			claimed[tostring(a)] = true
			K.sfx("Claim", 0.6)
			ctx.toast("Claimed " .. tostring(b) .. "!", hex("1FAA50"))
			refreshMilestones()
		end
	end)
end
for _, t in ipairs(Q.Tracks) do
	player:GetAttributeChangedSignal(Q.attr(t.id)):Connect(function() if gui.Enabled then refreshMiles() end end)
end
local requestEv = RS:FindFirstChild("RequestInventory")
if requestEv then requestEv:FireServer() end
for _, b in ipairs(Catalog.List) do
	player:GetAttributeChangedSignal(useAttr(b.name)):Connect(function() if gui.Enabled then refreshGrid() end end)
end

-- profile refresh once per second while open; one loop at a time (v278 guard)
local profileLoopGen = 0
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	profileLoopGen += 1
	if not gui.Enabled then return end
	local gen = profileLoopGen
	task.spawn(function()
		while gui.Enabled and gen == profileLoopGen do
			refreshProfile()
			if rewards.Visible then refreshMiles() end
			task.wait(1)
		end
	end)
end)
ctx.opts.onOpen = function()
	grid.CanvasPosition = Vector2.zero
	rewards.CanvasPosition = Vector2.zero
	setTab("B")
	refreshProfile()
	refresh()
	startStars()
end
ctx.opts.onClose = function() stopStars() end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function()
	if not gui.Enabled then return end
	if K.reduced() then stopStars() else startStars() end
end)

setFilter("ALL")
setTab("B")
refreshProfile()
refresh()
WS.skin(panel)
WS.skin(pop:FindFirstChild("FoundChip") or pop)
ctx.ready()
if lazyOpen then -- LAG PASS 2: built on the first open; now open it the normal way (SopUI's open: pop-in, dim, onOpen, controller selection)
	gui.Enabled = true
	task.defer(function() if gui.Enabled then pcall(function() DP.selectFirst(gui) end) end end)
end
````

## s0327-part-1

Path: `StarterGui/InventoryGUI/DarkSkin.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `29b1bf7accf950f0ecc1169cd5ee375be140feae2b7732b94941b466cc804695`.

````lua
-- ShopSkin (Tab, overnight GUI lane, Nov 2 2026; replaces the Oct 22 DarkSkin in this script slot). Owner, Nov 1 10:56 PM: every
-- main GUI gets the Shop GUI's design + colour scheme. A SEPARATE LocalScript so the menu's own view script stays untouched
-- (RollView is locked): it only runs ReplicatedStorage.ShopStyle.skin on this ScreenGui - look only, no wiring/odds/data change.
-- ROLLBACK: disable this script (the view's own white Shop-kit look stays) or put the old DarkSkin source back
-- (ServerStorage.SOPovnB_Removed_gui).
local RS = game:GetService("ReplicatedStorage")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
local ok, ShopStyle = pcall(function() return require(RS:WaitForChild("ShopStyle", 10)) end)
if ok and ShopStyle then ShopStyle.skin(gui) end
````

## s0328-part-1

Path: `StarterGui/InventoryGUI/ItemsView.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `d214a142b99be135aa6c7477b1edac9c51df9e9e2e54bc335254f994e0ad9895`.

````lua
-- ItemsView v796 (Tab, Nov 8 2026 overnight, SOP Test): the Items (potions) panel, WHITE REDESIGN in the Battle Pass look the owner
-- approved (PassTrackView v783-v791, BlessingsView v793, RollView v795). Owner, Nov 8 12:32 AM: "make all the GUIs better ... the wheel
-- the lobby the items etc". White panel, inner #F3F6FB, navy #1E2A4A titles, slate #5A6785 text, FredokaOne, soft shadows, rounded
-- white cards with a colour stripe + disc, gold accent, no lime (the old lime USE pill is gold now), no emoji.
-- Layout: header (icon, title, subtitle) | codes banner + 3x2 potion cards (left) | big detail card (right) with the potion on a
-- turning sunburst, name, kind, count, text, where to get more, and one big action button (USE / GET MORE / WAITING).
-- Behaviour is IDENTICAL to v6: same six potions / order, same data (PotionUpdate {id,count} list + Potion_<id> attributes), same
-- remote (UsePotion:FireServer(id)), same one-luck-potion rule (RollLuck attribute), "GET MORE" only toasts where to get them,
-- "Go to Codes" closes Items, opens the shop and scrolls to its Codes card. DP_Close via SopUI. No DataStore code.
-- ROLLBACK: previous place version (v795) or files/game/surviveonpillars-TEST-pre-v795.rbxl.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local K = require(RS:WaitForChild("SopUI"))
local HouseStyle = require(RS:WaitForChild("ShopStyle"))
local okCfg, ShopConfig = pcall(function() return require(RS:WaitForChild("ShopConfig", 10)) end)
local SART = (okCfg and ShopConfig and ShopConfig.Art) or {}
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end
local prePotions = {}
-- LAG PASS 3 (Tab, Nov 10 2026, the owner: "SUPER SUPER laggy ... change stuff visually so it looks the same visually yet takes up
-- less lag"): this panel used to build all of its objects the moment a player joined, for a panel most players open later or never.
-- Now it is built the first time it is opened (whatever opens it sets Enabled, as before), then opens exactly as before (ctx.ready()
-- runs the normal open; a controller's selection lands inside it). What it did at join for the rest of the game still runs at join
-- (the server's potion lists are kept, so the counts are right the moment the cards are drawn).
-- SWITCH: ReplicatedStorage.SOPLazyMenus (BoolValue, default true). false = built at join as before.
local lazyOpen = false
do
	local f = RS:FindFirstChild("SOPLazyMenus")
	if f and f:IsA("BoolValue") and f.Value == true then
		gui.Enabled = false -- (as before: closed until something opens it)
		-- built, a panel is never switched off by another open panel (PanelHud); the same holds before it is built
		pcall(function() gui:SetAttribute("PanelHudKeep", true) end)
		local pu = RS:WaitForChild("PotionUpdate", 5)
		local preConn = pu and pu.OnClientEvent:Connect(function(data) if type(data) == "table" then prePotions[1] = data end end) -- SOAK (Nov 10): each list is the full state, so keep only the newest (the list grew every round until Items was opened)
		local sig = gui:GetPropertyChangedSignal("Enabled")
		while not gui.Enabled do
			sig:Wait()
			if not gui.Enabled then task.wait() end -- (a test emulator whose Wait returns at once still yields here)
		end
		if preConn then preConn:Disconnect() end
		lazyOpen = true
	end
end
gui.Enabled = false -- (lazy: closed while it builds; it opens the normal way at the end of this script)
local ART = K.Art
local hex, WHITE = K.hex, K.WHITE
local frame, corner, img, hit, new, tween = K.frame, K.corner, K.img, K.hit, K.new, K.tween
local FONT = K.FONT
local ICON = { fx_ring = "rbxassetid://96543115647296", fx_star4 = "rbxassetid://99065666106233" }
-- approved round-3 icon set (owner-approved uploads, Nov 4 2026), same six ids as PotionManager
local POTION_ICONS = {
	CashPotion = "rbxassetid://80807937457663", XPPotion = "rbxassetid://97666597491841", LuckPotion = "rbxassetid://122243150407940",
	LegendaryLuckPotion = "rbxassetid://121257714311068", MythicLuckPotion = "rbxassetid://137969808774172", CelestialPotion = "rbxassetid://112330622088522",
}
-- ===== the colour scheme (same as PassTrackView / BlessingsView) =====
local C = {
	navy = hex("1E2A4A"), slate = hex("5A6785"), faint = hex("9AA6BF"), line = hex("DCE2EC"), area = hex("F3F6FB"),
	sky = hex("4DA3FF"), skyL = hex("8CC4FF"), skyD = hex("2F86E6"),
	gold = hex("F5B73B"), goldL = hex("FFD67A"), orange = hex("F08A24"), goldD = hex("C98A12"),
	teal = hex("20C997"), tealD = hex("13A57B"), red = hex("FF6B6B"),
}
local RAR = { COMMON = hex("9AA8BF"), RARE = hex("3D8BFF"), EPIC = hex("A259FF"), LEGENDARY = hex("FFB300"), MYTHICAL = hex("FF4D6D"), CELESTIAL = hex("36D6E7") }
local RNAME = { COMMON = "Common", RARE = "Rare", EPIC = "Epic", LEGENDARY = "Legendary", MYTHICAL = "Mythical", CELESTIAL = "Celestial" }
local SPARK = SART.fx_sparkle or SART.sparkle or ART.fx_sparkle or ""
local RAYS = SART.rays_card or ""
local GLOW = SART.fx_softglow or ART.fx_softglow or ""
local function lerp(a, b, t) return a:Lerp(b, t) end
local function rcol(r) return RAR[r] or RAR.COMMON end
local function rtext(r) local c = rcol(r) if r == "COMMON" then return lerp(c, C.navy, 0.35) end if r == "LEGENDARY" or r == "CELESTIAL" then return lerp(c, C.navy, 0.28) end return c end
local function nice(r) return RNAME[r] or (string.upper(string.sub(r, 1, 1)) .. string.lower(string.sub(r, 2))) end
local function fmtPct(p)
	local r = math.floor(p * 100 + 0.5) / 100
	if r == math.floor(r) then return string.format("%d%%", r) end
	if math.abs(r * 10 - math.floor(r * 10 + 0.5)) < 1e-6 then return string.format("%.1f%%", r) end
	return string.format("%.2f%%", r)
end
local function grad(o, a, b, rot) return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new(a, b) }, o) end
local function grad3(o, a, b, c, rot) return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a),
	ColorSequenceKeypoint.new(0.5, b), ColorSequenceKeypoint.new(1, c) }) }, o) end
local function stroke(p, t, col, tr)
	local s = new("UIStroke", { Thickness = t, Color = col or C.line, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
	if tr then s.Transparency = tr end
	return s
end
local function text(parent, p)
	local l = new("TextLabel", { Name = p.name or "Text", BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size or 22,
		TextColor3 = p.color or C.navy, Size = UDim2.fromOffset(p.w, p.h), Position = UDim2.fromOffset(p.x or 0, p.y or 0), AnchorPoint = p.anchor or Vector2.zero,
		TextXAlignment = p.alignX or Enum.TextXAlignment.Center, TextYAlignment = p.alignY or Enum.TextYAlignment.Center,
		TextWrapped = p.wrap or false, ZIndex = p.z or 10 }, parent)
	if p.outline then stroke(l, p.outlineW or 2, p.outline).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual end
	return l
end
local function fitText(l, maxSize, minSize, maxW)
	local s = maxSize
	while s > minSize and K.textW(l.Text, s) > maxW do s -= 1 end
	l.TextSize = s
end
local touchOnly = UIS.TouchEnabled and not UIS.MouseEnabled

-- PotionManager's six potions, same order + words as v6 (col = the card colour in the new scheme)
local ORDER = { "CashPotion", "XPPotion", "LuckPotion", "LegendaryLuckPotion", "MythicLuckPotion", "CelestialPotion" }
local DEFS = {
	CashPotion = { name = "Cash Potion", tag = "BOOST", desc = "+500 Cash, right away!", col = C.teal,
		where = "Battle Pass", hint = "Earn Cash Potions in the Battle Pass!" },
	XPPotion = { name = "XP Potion", tag = "BOOST", desc = "+300 Battle Pass XP!", col = RAR.RARE,
		where = "Battle Pass", hint = "Earn XP Potions in the Battle Pass!" },
	LuckPotion = { name = "Luck Potion", tag = "EPIC", desc = "Your next roll is EPIC!", col = RAR.EPIC,
		where = "Battle Pass", hint = "Earn Luck Potions in the Battle Pass!", rarity = "EPIC" },
	LegendaryLuckPotion = { name = "Legendary Potion", tag = "LEGENDARY", desc = "Your next roll is LEGENDARY!", col = RAR.LEGENDARY,
		where = "Daily Rewards day 3", hint = "Legendary Potions: Daily Rewards day 3 + the Battle Pass!", rarity = "LEGENDARY" },
	MythicLuckPotion = { name = "Mythic Potion", tag = "MYTHICAL", desc = "Your next roll is MYTHICAL!", col = RAR.MYTHICAL,
		where = "Daily Rewards day 7", hint = "Mythic Potions: Daily Rewards day 7 + the Battle Pass!", rarity = "MYTHICAL" },
	CelestialPotion = { name = "Celestial Potion", tag = "CELESTIAL", desc = "Your next roll is CELESTIAL!", col = RAR.CELESTIAL,
		where = "Super rare (not in Season 1 yet)", hint = "Celestial Potions are super rare. Not in Season 1 yet!", rarity = "CELESTIAL" },
}
local LUCK_BY_RARITY = { EPIC = "LuckPotion", LEGENDARY = "LegendaryLuckPotion", MYTHICAL = "MythicLuckPotion", CELESTIAL = "CelestialPotion" }
local counts = {}
local lastUsed = nil
local selected = "CashPotion"
local function tcol(d) local c = d.col if d.rarity == "LEGENDARY" or d.rarity == "CELESTIAL" or c == C.teal then return lerp(c, C.navy, 0.28) end return c end

-- ===== panel (SopUI frame: open/close, PanelHud, DP_Close, toast) =====
-- v(Nov 9 phone layouts p2): on a phone (390 pt tall) the 620-tall panel shrank to ~48 % (text 7 px, buttons 20 px). Phones get
-- a 440-tall panel (scale ~0.68): smaller icon discs on the potion cards so the cards fit, and a shorter stage in the detail
-- card. PC / tablet / console are unchanged.
local okDP, DP = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile", 10)) end)
local PHONE = okDP and type(DP) == "table" and DP.IsPhone == true
local PW, PH = (PHONE and 980 or 1100), (PHONE and 490 or 660) -- Nov 10 GUI part 2: phones 980 wide (was 1100), ~12 % bigger on screen
local IW, IH = PW - 10, PH - 10
-- bug hunt 2 (Nov 10): iPhone-size text floor. On phones every fixed-size label in this panel draws at least 19 design px
-- (= 12 px on an iPhone 15 after the panel fit), but only when the text still fits its box at 19 (one line: measured width;
-- wrapped: measured lines x line height); otherwise it keeps its size. Re-checked when the label's text changes.
if PHONE then
	local MIN = 19
	local function floor19(d)
		if not (d:IsA("TextLabel") or d:IsA("TextButton")) or d.TextScaled or d.TextSize >= MIN or d.Text == "" then return end
		if d.Size.X.Scale ~= 0 or d.Size.Y.Scale ~= 0 then return end
		local w, h = d.Size.X.Offset, d.Size.Y.Offset
		local ok, tw = pcall(K.textW, d.Text, MIN)
		if not ok or type(tw) ~= "number" then return end
		if d.TextWrapped then
			if math.ceil((tw + 1) / math.max(w, 1)) * MIN * 1.2 > h + 2 then return end
		elseif tw > w - 10 then return end -- keep ~5 px each side
		d.TextSize = MIN
	end
	gui.DescendantAdded:Connect(function(d)
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			task.defer(floor19, d)
			d:GetPropertyChangedSignal("Text"):Connect(function() task.defer(floor19, d) end)
		end
	end)
end
local ctx = K.panel(gui, { W = PW, H = PH, phoneH = PH, title = "", OV = { L = 14, R = 14, T = 20, B = 10 }, displayOrder = math.max(gui.DisplayOrder, 190), name = "ItemsMain" })
local panel, pop = ctx.panel, ctx.pop
local Z = 6
panel.BackgroundColor3 = WHITE
for _, c in ipairs(panel:GetChildren()) do if c:IsA("UIStroke") then c.Thickness = 4 c.Color = HouseStyle.INK end end
do
	local d = pop:FindFirstChild("PanelDrop")
	if d then d.BackgroundColor3 = C.navy d.BackgroundTransparency = 0.86 d.Position = UDim2.fromOffset(0, 10) end
	local soft = frame(pop, { Name = "SoftShadow", Position = UDim2.fromOffset(-6, 2), Size = UDim2.new(1, 12, 1, 18), BackgroundColor3 = C.navy, BackgroundTransparency = 0.93, ZIndex = 2 })
	corner(soft, 40)
	if ctx.title then ctx.title.Visible = false local td = ctx.title.Parent:FindFirstChild("TitleDrop") if td then td.Visible = false end end
	local closeX = pop:FindFirstChild("CloseX")
	if closeX then closeX.Size = UDim2.fromOffset(58, 58) closeX.Position = UDim2.fromOffset(5 + IW - 44, 5 + 42) end
-- Nov 10 GUI part 2: the navy round X of the white panels in place of the Shop's red ink X; same ctx.close
do
	local okWK, WK = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("SOPWhiteKit", 5)) end)
	if closeX and okWK and WK and WK.closeX then
		closeX.Visible = false
		WK.closeX(panel, IW - 46, 46, Z + 8, function() ctx.close() end, 54)
	end
end
	local tst = pop:FindFirstChild("Toast")
	if tst then tst.AnchorPoint = Vector2.new(0.5, 1) tst.Position = UDim2.new(0.5, 0, 0, -8) end
end
-- ===== builders =====
local function shine(parent, z, per, delay, rot, r, alpha)
	local f = frame(parent, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z })
	corner(f, r or 999)
	local g = new("UIGradient", { Rotation = rot or 25, Offset = Vector2.new(-1.2, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, alpha or 0.55),
		NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) }, f)
	local tw
	local function play(on)
		if tw then tw:Cancel() tw = nil end
		g.Offset = Vector2.new(-1.2, 0)
		if on and not K.reduced() then tw = tween(g, per or 1.4, { Offset = Vector2.new(1.2, 0) }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false, delay or 1.6) end
	end
	return f, g, play
end
local function card(parent, name, x, y, w, h, r, bg, z)
	local wrap = frame(parent, { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local sh = frame(wrap, { Name = "Shadow", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.92, ZIndex = z })
	corner(sh, r)
	local face = frame(wrap, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = bg or WHITE, ZIndex = z + 1 })
	corner(face, r)
	local st = stroke(face, 3, HouseStyle.INK)
	return wrap, face, st
end
local LOOKS = {
	sky = { C.skyL, C.sky, C.skyD, hex("2569BF") }, gold = { C.goldL, C.gold, C.orange, hex("B4700E") },
	grey = { hex("E3E8F0"), hex("CBD3E0"), hex("B7C1D3"), hex("8D99B3") },
}
local function button(parent, name, x, y, w, h, label, size, z, kind)
	local wrap = frame(parent, { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + h / 2), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local sc = new("UIScale", { Scale = 1 }, wrap)
	local glow = img(wrap, GLOW, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.new(1.35, 0, 1.9, 0),
		ImageColor3 = C.gold, ImageTransparency = 1, ScaleType = Enum.ScaleType.Stretch, ZIndex = z - 1 })
	local d = frame(wrap, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.skyD, ZIndex = z })
	corner(d, math.floor(h / 2))
	local face = frame(wrap, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, ClipsDescendants = true })
	corner(face, math.floor(h / 2))
	local g = grad3(face, C.skyL, C.sky, C.skyD)
	local gl = frame(face, { Name = "Gloss", Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0.4, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, ZIndex = z + 2 })
	corner(gl, math.floor(h / 4))
	local _, _, playShine = shine(face, z + 3, 1.3, 2.2, 20, math.floor(h / 2), 0.5)
	local t = text(face, { name = "Text", text = label, x = 0, y = -2, w = w, h = h, size = size, color = WHITE, z = z + 4, outline = C.skyD, outlineW = 3 })
	local tStroke = t:FindFirstChildOfClass("UIStroke")
	local b = hit(wrap, "Hit", z + 8)
	local api = { wrap = wrap, face = face, grad = g, text = t, btn = b, scale = sc, drop = d, glow = glow, playShine = playShine }
	function api.set(s) t.Text = s fitText(t, size, 14, w - 28) end
	function api.setLook(kk)
		local L4 = LOOKS[kk] or LOOKS.sky
		local hp = HouseStyle.PAL[kk == "sky" and "blue" or kk] or HouseStyle.PAL.blue
		L4 = { hex(hp[1]), hex(hp[2]), hex(hp[3]), HouseStyle.INK }
		g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, L4[1]), ColorSequenceKeypoint.new(0.5, L4[2]), ColorSequenceKeypoint.new(1, L4[3]) })
		d.BackgroundColor3 = L4[4] tStroke.Color = L4[4]
		playShine(kk ~= "grey")
	end
	api.setLook(kind or "sky")
	local hov = false
	local function lift(on) hov = on tween(face, 0.12, { Position = UDim2.fromOffset(0, on and -3 or 0) }, Enum.EasingStyle.Quad) end
	if not touchOnly then b.MouseEnter:Connect(function() lift(true) tween(sc, 0.12, { Scale = 1.04 }, Enum.EasingStyle.Back) end) end
	b.MouseLeave:Connect(function() lift(false) tween(sc, 0.1, { Scale = 1 }) tween(wrap, 0.12, { Size = UDim2.fromOffset(w, h) }) end)
	b.MouseButton1Down:Connect(function()
		tween(face, 0.05, { Position = UDim2.fromOffset(0, 4) })
		tween(wrap, 0.06, { Size = UDim2.fromOffset(w * 1.04, h * 0.88) }, Enum.EasingStyle.Quad)
	end)
	b.MouseButton1Up:Connect(function()
		tween(face, 0.12, { Position = UDim2.fromOffset(0, (hov and not touchOnly) and -3 or 0) }, Enum.EasingStyle.Back)
		tween(wrap, 0.22, { Size = UDim2.fromOffset(w, h) }, Enum.EasingStyle.Back)
	end)
	return api
end


-- ===== HEADER (left: icon + title; the codes banner sits right of it, clear of the X) =====
do
	local hi = img(panel, ART.ic_items, { Name = "TitleIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(52, 46), Size = UDim2.fromOffset(66, 66), Rotation = -8, ZIndex = Z + 2 })
	if not K.reduced() then tween(hi, 2.6, { Rotation = 6 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end
	text(panel, { name = "Title", text = "Items", x = 94, y = 10, w = 200, h = 46, size = 42, color = C.navy, z = Z + 2, alignX = Enum.TextXAlignment.Left })
	text(panel, { name = "Subtitle", text = "Your potions", x = 96, y = 54, w = 260, h = 24, size = 18, color = C.slate, z = Z + 2, alignX = Enum.TextXAlignment.Left })
end
local UI = {}
-- the codes banner: "Redeem codes for free potions" + a gold Go to Codes button that lands on the shop's Codes card
local function goToCodes()
	local sg = player.PlayerGui:FindFirstChild("ShopGui")
	gui.Enabled = false -- close Items the normal way first
	if not sg then return end
	sg.Enabled = true
	task.delay(0.65, function()
		if not sg.Enabled then return end
		local list = sg:FindFirstChild("List", true)
		if not (list and list:IsA("ScrollingFrame")) then return end
		local target = list:FindFirstChild("Codes", true)
		if not (target and target:IsA("GuiObject")) then return end
		local function aim()
			local dy = target.AbsolutePosition.Y - list.AbsolutePosition.Y
			list.CanvasPosition = Vector2.new(0, math.max(0, list.CanvasPosition.Y + dy - 8))
		end
		aim()
		task.delay(0.6, function() if sg.Enabled then aim() end end)
	end)
end
do
	local bx, bw = 380, IW - 80 - 380
	local _, face = card(panel, "CodesBanner", bx, 18, bw, 60, 30, WHITE, Z + 1)
	grad(face, WHITE, lerp(RAR.EPIC, WHITE, 0.86), 0)
	local tg = img(face, ICON.fx_star4, { Name = "Star", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(32, 30), Size = UDim2.fromOffset(30, 30), ImageColor3 = RAR.EPIC, ZIndex = Z + 3 })
	if not K.reduced() then tween(tg, 3, { Rotation = 360 }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1) end
	local t = text(face, { name = "CodesText", text = "Redeem codes for free potions", x = 54, y = 0, w = bw - 54 - 200, h = 60, size = 20, color = C.navy, z = Z + 3, alignX = Enum.TextXAlignment.Left })
	if PHONE then -- bug hunt 2: phones keep 19 (12 px on iPhone 15) on two lines instead of shrinking to 17 on one
		t.TextWrapped = true
		t.TextSize = K.textW(t.Text, 20) <= bw - 54 - 206 and 20 or 19
	else
		fitText(t, 20, 13, bw - 54 - 206)
	end
	UI.go = button(panel, "GoCodes", bx + bw - 186 - 10, PHONE and 21 or (18 + 9), 186, PHONE and 54 or 42, "Go to Codes", PHONE and 22 or 20, Z + 4, "gold")
	UI.go.btn.Activated:Connect(function() K.sfx("Click", 0.5) goToCodes() end)
end

-- ===== the potion cards (left, 3 x 2) =====
local GX, GY, CW, GAP = 18, 100, 182, 20
local CH = math.floor((IH - GY - 16 - GAP) / 2)
local cards = {}
local select -- forward
do
	local area = frame(panel, { Name = "GridArea", Position = UDim2.fromOffset(GX - 6, GY - 6), Size = UDim2.fromOffset(3 * CW + 2 * GAP + 12, 2 * CH + GAP + 12), BackgroundColor3 = C.area, ZIndex = Z - 2 })
	corner(area, 26)
end
for i, id in ipairs(ORDER) do
	local d = DEFS[id]
	local col = d.col
	local cx, cy = GX + ((i - 1) % 3) * (CW + GAP), GY + math.floor((i - 1) / 3) * (CH + GAP)
	local wrap, face, st = card(panel, "Potion_" .. id, cx, cy, CW, CH, 22, WHITE, Z)
	local sc = new("UIScale", { Scale = 1 }, wrap)
	local g = new("UIGradient", { Rotation = 90, Color = HouseStyle.seq(HouseStyle.PAL[d.rarity and HouseStyle.RARITY_PAL[d.rarity] or (id == "CashPotion" and "mint" or "blue")]) }, face)
	local stripe = frame(face, { Name = "Stripe", Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 0, 6), BackgroundColor3 = col, ZIndex = Z + 3 })
	corner(stripe, 3)
	local disc = frame(face, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, (PHONE and 54 or 98)), Size = UDim2.fromOffset((PHONE and 74 or 124), (PHONE and 74 or 124)), BackgroundColor3 = col,
		BackgroundTransparency = 0.84, ZIndex = Z + 2 })
	corner(disc, 62)
	local ring = stroke(disc, 2, col, 0.45)
	local ic = img(face, POTION_ICONS[id], { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, (PHONE and 53 or 96)), Size = UDim2.fromOffset((PHONE and 66 or 112), (PHONE and 66 or 112)), ZIndex = Z + 4 })
	local icSc = new("UIScale", { Scale = 1 }, ic)
	local nm = text(face, { name = "PotionName", text = d.name, x = 8, y = CH - 70, w = CW - 16, h = 28, size = 21, color = WHITE, z = Z + 4, outline = HouseStyle.INK, outlineW = 1.6 })
	fitText(nm, 20, 13, CW - 18)
	local tag = text(face, { name = "Tag", text = d.rarity and nice(d.rarity) .. " luck" or "Boost", x = 8, y = CH - 42, w = CW - 16, h = 22, size = PHONE and 18 or 16, color = WHITE, z = Z + 4, outline = HouseStyle.INK, outlineW = 1.2 })
	-- the count badge (top right): gold when you have some, grey when none
	local bdg = frame(face, { Name = "Badge", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 14), Size = UDim2.fromOffset(50, 28), BackgroundColor3 = WHITE, ZIndex = Z + 6 })
	corner(bdg, 14)
	local bdgG = grad3(bdg, C.goldL, C.gold, C.orange, 0)
	local bdgT = text(bdg, { name = "T", text = "x0", x = 0, y = -1, w = 52, h = 28, size = PHONE and 18 or 17, color = WHITE, z = Z + 7, outline = hex("B4700E"), outlineW = 1.5 })
	local bdgSc = new("UIScale", { Scale = 1 }, bdg)
	-- "ON NEXT ROLL!" (gold pill over the tag line) while this luck potion waits on the next roll
	local act = frame(face, { Name = "Active", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, CH - 44), Size = UDim2.fromOffset(CW - 30, 26), BackgroundColor3 = WHITE, ZIndex = Z + 6, Visible = false })
	corner(act, 13) grad3(act, C.goldL, C.gold, C.orange, 0)
	text(act, { name = "T", text = "ON NEXT ROLL!", x = 0, y = -1, w = CW - 30, h = 26, size = (PHONE and 17 or 15), color = WHITE, z = Z + 7, outline = hex("B4700E"), outlineW = 1.5 })
	local b = hit(wrap, "Tap", Z + 9)
	local e = { id = id, wrap = wrap, sc = sc, face = face, st = st, g = g, disc = disc, ring = ring, ic = ic, icSc = icSc, tag = tag, bdgG = bdgG, bdgT = bdgT, bdgSc = bdgSc, act = act, col = col }
	cards[id] = e
	if not touchOnly then
		b.MouseEnter:Connect(function() if selected ~= id then tween(sc, 0.12, { Scale = 1.03 }, Enum.EasingStyle.Back) tween(st, 0.12, { Color = lerp(col, WHITE, 0.3) }) end end)
		b.MouseLeave:Connect(function() if selected ~= id then tween(sc, 0.1, { Scale = 1 }) tween(st, 0.1, { Color = C.line }) end end)
	end
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.95 }) end)
	b.Activated:Connect(function()
		tween(sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
		K.sfx("Click", 0.45)
		select(id, true)
	end)
end

-- ===== the detail card (right) =====
local DX = GX + 3 * CW + 2 * GAP + 18
local DW = IW - DX - 16
local DY, DH = GY - 2, IH - GY - 14
local DET = {}
do
	local wrap, face, st = card(panel, "Detail", DX, DY, DW, DH, 26, WHITE, Z)
	DET.wrap, DET.face, DET.stroke = wrap, face, st
	DET.sc = new("UIScale", { Scale = 1 }, wrap)
	local SW, SH = DW - 28, (PHONE and 120 or 218)
	local stage = frame(face, { Name = "Stage", Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(SW, SH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z + 2 })
	corner(stage, 20)
	DET.stageG = grad3(stage, WHITE, C.area, hex("E9EEF7"), 90)
	stroke(stage, 1.5, C.line)
	DET.stage = stage
	DET.SW = SW
	DET.rays = img(stage, RAYS, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(460, 460), ImageColor3 = C.gold, ImageTransparency = 0.8, ZIndex = Z + 3 })
	DET.glow = img(stage, GLOW, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset((PHONE and 220 or 300), (PHONE and 150 or 260)), ImageColor3 = C.gold, ImageTransparency = 0.5,
		ScaleType = Enum.ScaleType.Stretch, ZIndex = Z + 3 })
	local ped = frame(stage, { Name = "Pedestal", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, (PHONE and -16 or -26)), Size = UDim2.fromOffset((PHONE and 150 or 200), (PHONE and 24 or 34)), BackgroundColor3 = C.line, BackgroundTransparency = 0.3, ZIndex = Z + 3 })
	corner(ped, 17)
	DET.ped = ped
	DET.bigWrap = frame(stage, { Name = "BigWrap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -6), Size = UDim2.fromOffset((PHONE and 96 or 170), (PHONE and 96 or 170)), ZIndex = Z + 4 })
	DET.bigSc = new("UIScale", { Scale = 1 }, DET.bigWrap)
	DET.big = img(DET.bigWrap, "", { Name = "BigIcon", Size = UDim2.fromScale(1, 1), ZIndex = Z + 5 })
	-- pooled use FX: one splash ring + 10 sparks, built once
	local ring = frame(stage, { Name = "Splash", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -6), Size = UDim2.fromOffset(40, 40), ZIndex = Z + 6, Visible = false })
	corner(ring, 999)
	DET.ring, DET.ringSt = ring, stroke(ring, 6, C.gold)
	DET.sparks = {}
	for i = 1, 10 do
		DET.sparks[i] = img(stage, ICON.fx_star4, { Name = "Spark" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(22, 22), ZIndex = Z + 7, Visible = false })
	end
	-- the count pill (top left) + the kind tag (top right) on the stage
	local HAVEW = PHONE and 92 or 130 -- bug hunt 2: phones "Have N" in a 92 pill so the 19 px rarity pill fits beside it
	local cp = frame(stage, { Name = "Have", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(HAVEW, 32), BackgroundColor3 = WHITE, ZIndex = Z + 8 })
	corner(cp, 16) stroke(cp, 1.5, C.line)
	DET.have = text(cp, { name = "T", text = "", x = 0, y = -1, w = HAVEW, h = 32, size = PHONE and 18 or 17, color = C.navy, z = Z + 9 })
	DET.havePill = cp
	local kt = frame(stage, { Name = "Kind", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(PHONE and 176 or 150, 32), BackgroundColor3 = WHITE, ZIndex = Z + 8 }) -- bug hunt 2: 176 on phones for 19 px text
	corner(kt, 16)
	DET.kindG = grad3(kt, WHITE, WHITE, WHITE, 0)
	DET.kind = text(kt, { name = "T", text = "", x = 0, y = -1, w = PHONE and 176 or 150, h = 32, size = PHONE and 18 or 16, color = WHITE, z = Z + 9, outline = C.navy, outlineW = 1.5 })
	DET.kindPill = kt
	local _, _, ks = shine(kt, Z + 9, 1.2, 2.2, 20, 16, 0.45)
	DET.kindShine = ks
	local y = 14 + SH + (PHONE and 8 or 14)
	DET.name = text(face, { name = "PotionTitle", text = "", x = 22, y = y, w = DW - 44, h = (PHONE and 36 or 42), size = (PHONE and 30 or 34), color = C.navy, z = Z + 3, alignX = Enum.TextXAlignment.Left })
	DET.nameSc = new("UIScale", { Scale = 1 }, DET.name)
	DET.desc = text(face, { name = "Desc", text = "", x = 23, y = y + (PHONE and 36 or 44), w = DW - 46, h = (PHONE and 48 or 56), size = (PHONE and 19 or 21), color = C.slate, z = Z + 3, alignX = Enum.TextXAlignment.Left, alignY = Enum.TextYAlignment.Top, wrap = true })
	DET.where = text(face, { name = "WhereText", text = "", x = 23, y = y + (PHONE and 84 or 104), w = DW - 46, h = (PHONE and 22 or 24), size = PHONE and 18 or 17, color = C.faint, z = Z + 3, alignX = Enum.TextXAlignment.Left })
	DET.btn = button(face, "UseButton", 14, PHONE and (DH - 10 - 58) or (DH - 14 - 74), DW - 28, PHONE and 56 or 70, "USE!", PHONE and 30 or 34, Z + 4, "gold")
end

local function luckWaiting() return player:GetAttribute("RollLuck") end
local useId -- forward
local function refreshDetail()
	local id = selected
	local d = DEFS[id]
	local n = counts[id] or 0
	local col = d.col
	DET.name.Text = d.name fitText(DET.name, 34, 20, DW - 46)
	DET.name.TextColor3 = C.navy
	DET.kind.Text = d.rarity and (string.upper(d.rarity) .. " LUCK") or "BOOST"
	fitText(DET.kind, PHONE and 19 or 16, 11, PHONE and 162 or 138)
	DET.kindG.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, lerp(col, WHITE, 0.3)), ColorSequenceKeypoint.new(0.5, col), ColorSequenceKeypoint.new(1, lerp(col, C.navy, 0.15)) })
	DET.kindShine(gui.Enabled)
	DET.have.Text = (PHONE and "Have " or "You have ") .. n
	DET.have.TextColor3 = n > 0 and C.navy or C.slate
	DET.stageG.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.6, lerp(col, WHITE, 0.88)), ColorSequenceKeypoint.new(1, lerp(col, WHITE, 0.75)) })
	DET.rays.ImageColor3 = col DET.glow.ImageColor3 = col
	DET.ringSt.Color = col
	DET.stroke.Color = lerp(col, WHITE, 0.55)
	local waiting = luckWaiting()
	local blocked = d.rarity ~= nil and waiting ~= nil
	local activeId = waiting and LUCK_BY_RARITY[tostring(waiting)] or nil
	DET.desc.Text = (activeId == id) and (d.desc .. "\nIt's waiting on your next roll!") or d.desc
	DET.where.Text = "Get more: " .. d.where
	DET.where.Visible = id ~= "CelestialPotion"
	DET.big.ImageColor3 = n > 0 and WHITE or Color3.fromRGB(170, 170, 180)
	DET.big.ImageTransparency = n > 0 and 0 or 0.25
	if n <= 0 then DET.btn.set("GET MORE") DET.btn.setLook("sky")
	elseif blocked then DET.btn.set("WAITING") DET.btn.setLook("grey")
	else DET.btn.set("USE!") DET.btn.setLook("gold") end
end
local function refresh()
	local waiting = luckWaiting()
	local activeId = waiting and LUCK_BY_RARITY[tostring(waiting)] or nil
	for _, id in ipairs(ORDER) do
		local n = counts[id] or 0
		local e = cards[id]
		e.bdgT.Text = "x" .. n
		e.bdgG.Color = n > 0 and ColorSequence.new({ ColorSequenceKeypoint.new(0, C.goldL), ColorSequenceKeypoint.new(0.5, C.gold), ColorSequenceKeypoint.new(1, C.orange) })
			or ColorSequence.new(hex("CBD3E0"), hex("AEB8CB"))
		e.ic.ImageColor3 = n > 0 and WHITE or Color3.fromRGB(150, 150, 165)
		e.ic.ImageTransparency = n > 0 and 0 or 0.3
		e.disc.BackgroundTransparency = n > 0 and 0.82 or 0.92
		e.act.Visible = activeId == id
		e.tag.Visible = activeId ~= id
		local on = id == selected
		e.st.Color = on and HouseStyle.GOLD or HouseStyle.INK
		e.st.Thickness = on and 4 or 3
		e.g.Color = HouseStyle.seq(HouseStyle.PAL[DEFS[id].rarity and HouseStyle.RARITY_PAL[DEFS[id].rarity] or (id == "CashPotion" and "mint" or "blue")])
		if not on then e.sc.Scale = 1 end
	end
	refreshDetail()
end
function select(id, user)
	if not DEFS[id] then return end
	local changed = id ~= selected
	selected = id
	if changed then DET.big.Image = POTION_ICONS[id] DET.bigWrap.Rotation = 0 end
	refresh()
	if user and changed and not K.reduced() then
		DET.bigSc.Scale = 0.6 tween(DET.bigSc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		DET.nameSc.Scale = 0.85 tween(DET.nameSc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		local e = cards[id]
		e.icSc.Scale = 1.2 tween(e.icSc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

-- the "use" motion: the big icon tips and glugs, a coloured splash ring + sparks (pooled) + the kit burst
local motion = { pouring = false, tip = 0 }
local function pourFx(id)
	if K.reduced() then return end
	motion.pouring = true
	local tv = Instance.new("NumberValue")
	tv.Value = 0
	tv.Changed:Connect(function(v) DET.bigWrap.Rotation = v end)
	tween(tv, 0.14, { Value = -26 }, Enum.EasingStyle.Back)
	task.delay(0.65, function() tween(tv, 0.16, { Value = 0 }, Enum.EasingStyle.Back) task.delay(0.2, function() tv:Destroy() motion.pouring = false end) end)
	for k = 0, 2 do
		task.delay(0.16 + k * 0.15, function()
			DET.bigSc.Scale = 1
			tween(DET.bigSc, 0.07, { Scale = 1.1 }).Completed:Connect(function() tween(DET.bigSc, 0.07, { Scale = 1 }) end)
		end)
	end
	task.delay(0.6, function()
		local col = DEFS[id].col
		DET.ring.Size = UDim2.fromOffset(40, 40) DET.ringSt.Transparency = 0.05 DET.ringSt.Thickness = 6 DET.ring.Visible = true
		tween(DET.ring, 0.42, { Size = UDim2.fromOffset(300, 300) }, Enum.EasingStyle.Quad)
		tween(DET.ringSt, 0.42, { Transparency = 1, Thickness = 1 }, Enum.EasingStyle.Quad)
		local cx, cy = DET.SW / 2, 103
		for i, s in ipairs(DET.sparks) do
			local a = (i / #DET.sparks) * math.pi * 2 + math.random() * 0.4
			local dd = 90 + math.random() * 60
			s.ImageColor3 = (i % 3 == 0) and WHITE or lerp(col, WHITE, 0.2)
			s.Position = UDim2.fromOffset(cx, cy) s.Size = UDim2.fromOffset(22, 22) s.ImageTransparency = 0 s.Visible = true
			tween(s, 0.6, { Position = UDim2.fromOffset(cx + math.cos(a) * dd, cy + math.sin(a) * dd * 0.7), ImageTransparency = 1, Rotation = 140, Size = UDim2.fromOffset(8, 8) }, Enum.EasingStyle.Quad)
		end
		local ap, as = DET.bigWrap.AbsolutePosition, DET.bigWrap.AbsoluteSize
		pcall(function() ctx.fx:burst(ctx.overlay, ICON.fx_star4, ap + as / 2, ctx.fitScale.Scale, 8) end)
	end)
end
function useId(id)
	local d = DEFS[id]
	if (counts[id] or 0) <= 0 then
		ctx.toast(d.hint, C.navy)
		return
	end
	if d.rarity and luckWaiting() ~= nil then
		ctx.toast("Your next roll already has a luck potion!", C.navy)
		return
	end
	local ev = RS:FindFirstChild("UsePotion")
	if ev then
		ev:FireServer(id)
		lastUsed = { id = id, n = counts[id], t = os.clock() }
		pourFx(id)
	end
end
DET.btn.btn.Activated:Connect(function() useId(selected) end)

-- PotionManager keeps each count in the Potion_<id> player attribute too (same as v6)
for _, id in ipairs(ORDER) do
	local v = player:GetAttribute("Potion_" .. id)
	if type(v) == "number" then counts[id] = v end
end
local function usedCheck()
	if lastUsed and os.clock() - lastUsed.t < 5 and (counts[lastUsed.id] or 0) < lastUsed.n then
		K.sfx("Claim", 0.5)
		ctx.toast(DEFS[lastUsed.id].name .. " used!", hex("1FAA50"))
		local e = cards[lastUsed.id]
		if e and not K.reduced() then
			e.bdgSc.Scale = 1
			tween(e.bdgSc, 0.09, { Scale = 1.3 }).Completed:Connect(function() tween(e.bdgSc, 0.09, { Scale = 1 }) end)
		end
		lastUsed = nil
	end
end
player.AttributeChanged:Connect(function(name)
	if name == "RollLuck" then refresh() return end
	if type(name) ~= "string" or string.sub(name, 1, 7) ~= "Potion_" then return end
	local id = string.sub(name, 8)
	if not DEFS[id] then return end
	local v = player:GetAttribute(name)
	counts[id] = type(v) == "number" and v or 0
	usedCheck()
	refresh()
end)
local potionUpdateEvent = RS:WaitForChild("PotionUpdate", 5)
if potionUpdateEvent then
	local function onPotionData(data)
		if type(data) ~= "table" then return end
		for _, potion in ipairs(data) do if type(potion) == "table" and potion.id then counts[potion.id] = potion.count end end
		usedCheck()
		refresh()
	end
	potionUpdateEvent.OnClientEvent:Connect(onPotionData)
	for _, d in ipairs(prePotions) do onPotionData(d) end -- LAG PASS 3: the server's potion lists that came before the panel was built, in order
end

-- ===== idle motion (only while open): rays turn, the big potion rocks + bobs, the selected card breathes =====
local stepConn
local function stopLoops()
	if stepConn then stepConn:Disconnect() stepConn = nil end
	DET.bigWrap.Rotation = 0
end
local function startLoops()
	stopLoops()
	if K.reduced() then return end
	local t0 = os.clock()
	stepConn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		DET.rays.Rotation = (DET.rays.Rotation + dt * 8) % 360
		if not motion.pouring then DET.bigWrap.Rotation = math.sin(t * 1.3) * 3 end
		DET.bigWrap.Position = UDim2.new(0.5, 0, 0.5, -6 + math.sin(t * 1.8) * 4)
		DET.ped.Size = UDim2.fromOffset(200 - math.sin(t * 1.8) * 10, 34)
		DET.glow.ImageTransparency = 0.5 + 0.12 * math.sin(t * 1.6)
		local e = cards[selected]
		if e then e.st.Transparency = 0.15 + 0.15 * math.sin(t * 3) end
	end)
end
local function openAnim()
	if K.reduced() then return end
	local i = 0
	for _, id in ipairs(ORDER) do
		i += 1
		local w = cards[id].wrap
		local p = cards[id].home or w.Position
		cards[id].home = p
		w.Position = p + UDim2.fromOffset(0, 24)
		task.delay(0.03 * i, function() if gui.Enabled then tween(w, 0.3, { Position = p }, Enum.EasingStyle.Back) else w.Position = p end end)
	end
	DET.sc.Scale = 0.92
	tween(DET.sc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
end
local function pickDefault()
	if (counts[selected] or 0) > 0 then return selected end
	for _, id in ipairs(ORDER) do if (counts[id] or 0) > 0 then return id end end
	return selected
end
ctx.opts.onOpen = function() select(pickDefault(), false) openAnim() startLoops() DET.kindShine(true) end
ctx.opts.onClose = function() stopLoops() DET.kindShine(false) end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function() if gui.Enabled then startLoops() end end)
DET.big.Image = POTION_ICONS[selected]
refresh()
ctx.ready()
if lazyOpen then -- LAG PASS 3: built on the first open; now open it the normal way (SopUI's open: pop-in, dim, onOpen, controller selection)
	gui.Enabled = true
	task.defer(function() if gui.Enabled then pcall(function() require(RS:WaitForChild("DeviceProfile")).selectFirst(gui) end) end end)
end
````

## s0329-part-1

Path: `StarterGui/InventoryGUI/PotionsClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `b8eeea78dda71bb0f1628379f42a90b04396720d8bde8c956132dfdcf70ae1f9`.

````lua
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local gui = script.Parent

local potionDefs = {
	CashPotion = {name="Cash Potion", desc="Instantly grants $500 cash.", icon="\240\159\146\176"},
	XPPotion = {name="XP Potion", desc="Instantly grants 300 Battle Pass XP.", icon="\226\154\161"},
	LuckPotion = {name="Luck Potion", desc="Next roll: guaranteed EPIC.", icon="\240\159\140\159"},
	MythicLuckPotion = {name="Mythic Potion", desc="Next roll: guaranteed MYTHICAL.", icon="\240\159\147\128"},
	CelestialPotion = {name="Celestial Potion", desc="Next roll: GUARANTEED CELESTIAL blessing.", icon="\240\159\145\188"},
}
local potionCounts = {}
local potionContainer = nil

local function waitForPotionContainer()
	-- v276: bounded. Nothing in the game builds "PotionsSection" any more (ItemsView owns the potions panel since v35 and
	-- InventoryUISetupLegacy is disabled), so this used to poll every 0.5 s for the whole session.
	local deadline = os.clock() + 60
	repeat
		potionContainer = gui:FindFirstChild("PotionsSection")
		if potionContainer then break end
		task.wait(0.5)
	until os.clock() >= deadline
end

local function refreshPotions()
	if not potionContainer then return end

	-- Clear existing cards (preserve empty label)
	for _, c in ipairs(potionContainer:GetChildren()) do
		if c:IsA("TextButton") or (c:IsA("Frame") and c.Name:sub(1,7) == "Potion_") then
			c:Destroy()
		end
	end

	local potionEmpty = potionContainer:FindFirstChild("PotionEmpty")
	local hasAny = false
	local order = {"CashPotion", "XPPotion", "LuckPotion", "MythicLuckPotion", "CelestialPotion"}
	for _, id in ipairs(order) do
		local count = potionCounts[id] or 0
		if count > 0 then
			hasAny = true
			local def = potionDefs[id]
			local card = Instance.new("Frame")
			card.Name = "Potion_" .. id
			card.Size = UDim2.new(0, 108, 0, 108)
			card.BackgroundColor3 = Color3.fromRGB(28, 26, 48)
			card.BorderSizePixel = 0
			card.ZIndex = 5
			card.Parent = potionContainer
			local cardCorner = Instance.new("UICorner") cardCorner.CornerRadius = UDim.new(0, 10) cardCorner.Parent = card
			local cs = Instance.new("UIStroke")
			cs.Color = Color3.fromRGB(140, 100, 220)
			cs.Thickness = 1.5
			cs.Parent = card

			local iconLabel = Instance.new("TextLabel")
			iconLabel.BackgroundTransparency = 1
			iconLabel.Position = UDim2.new(0, 4, 0, 4)
			iconLabel.Size = UDim2.new(0, 30, 0, 30)
			iconLabel.Font = Enum.Font.FredokaOne
			iconLabel.Text = def.icon
			iconLabel.TextSize = 22
			iconLabel.ZIndex = 6
			iconLabel.Parent = card

			local nameLabel = Instance.new("TextLabel")
			nameLabel.BackgroundTransparency = 1
			nameLabel.Position = UDim2.new(0, 4, 0, 34)
			nameLabel.Size = UDim2.new(1, -8, 0, 20)
			nameLabel.Font = Enum.Font.FredokaOne
			nameLabel.Text = def.name
			nameLabel.TextSize = 11
			nameLabel.TextColor3 = Color3.new(1,1,1)
			nameLabel.ZIndex = 6
			nameLabel.Parent = card

			local descLabel = Instance.new("TextLabel")
			descLabel.BackgroundTransparency = 1
			descLabel.Position = UDim2.new(0, 4, 0, 52)
			descLabel.Size = UDim2.new(1, -8, 0, 24)
			descLabel.Font = Enum.Font.FredokaOne
			descLabel.Text = def.desc
			descLabel.TextSize = 8
			descLabel.TextColor3 = Color3.fromRGB(180, 175, 205)
			descLabel.TextWrapped = true
			descLabel.ZIndex = 6
			descLabel.Parent = card

			local countLabel = Instance.new("TextLabel")
			countLabel.BackgroundTransparency = 1
			countLabel.Position = UDim2.new(0, 4, 0, 78)
			countLabel.Size = UDim2.new(0, 50, 0, 18)
			countLabel.Font = Enum.Font.FredokaOne
			countLabel.Text = "x" .. count
			countLabel.TextSize = 13
			countLabel.TextColor3 = Color3.fromRGB(255, 220, 100)
			countLabel.ZIndex = 6
			countLabel.Parent = card

			local useBtn = Instance.new("TextButton")
			useBtn.AnchorPoint = Vector2.new(1, 1)
			useBtn.Position = UDim2.new(1, -6, 1, -6)
			useBtn.Size = UDim2.new(0, 46, 0, 22)
			useBtn.BackgroundColor3 = Color3.fromRGB(60, 190, 90)
			useBtn.BorderSizePixel = 0
			useBtn.Text = "USE"
			useBtn.Font = Enum.Font.FredokaOne
			useBtn.TextSize = 12
			useBtn.TextColor3 = Color3.new(1,1,1)
			useBtn.ZIndex = 7
			useBtn.Parent = card
			local useBtnCorner = Instance.new("UICorner") useBtnCorner.CornerRadius = UDim.new(0, 6) useBtnCorner.Parent = useBtn

			useBtn.MouseButton1Click:Connect(function()
				local useEvent = RS:FindFirstChild("UsePotion")
				if useEvent then useEvent:FireServer(id) end
			end)
		end
	end
	if potionEmpty then potionEmpty.Visible = (not hasAny) end
end

task.spawn(function()
	waitForPotionContainer()
	-- v276: a PotionUpdate that arrived before the section existed was dropped (refreshPotions returned early); draw it now
	if potionContainer then refreshPotions() end
end)

local potionUpdateEvent = RS:WaitForChild("PotionUpdate", 5)
if potionUpdateEvent then
	potionUpdateEvent.OnClientEvent:Connect(function(data)
		if data == "LuckConsumed" then
			return
		end
		for _, potion in ipairs(data or {}) do
			potionCounts[potion.id] = potion.count
		end
		refreshPotions()
	end)
end
````

## s0330-part-1

Path: `StarterGui/PlayerCard/PlayerCardUi_DarkTech.client.lua.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `f0a6b8db53b011fdd35f2023519db4d5d46a6b8ee07d86ea8551a5902211b07c`.

````lua
-- PlayerCard v235 (Tab, lane A, Oct 14 2026): the player profile as a holographic TRADING CARD in the Shop's family
-- (replaces the imported third-party "Dark Tech" card and its 9 emoji). Built on ReplicatedStorage.SopUI.
-- Card colour = the rarity of your equipped blessing; art window = your avatar on that rarity's rays with the blessing's
-- portrait chip; level shield (battle pass tier, same curve as the pass); name plate; stats with the game's own icons.
-- Signature: a pastel holo-foil sheen sweeps across every 4 s and the card tilts toward the mouse / your finger (+-6 deg).
-- Opens like before: the "OpenPlayerCard" BindableEvent in this ScreenGui, or a GuiButton named PlayerCardButton. Esc / X / B close.
-- Same data as before: leaderstats Wins, attributes Eliminations, Deaths, RoundsPlayed, TotalRolls, GameTime, BattlePassXP, CurrentKit.
-- ROLLBACK: the old script is ServerStorage.SOPv235_Removed.PlayerCardUi_DarkTech.client.lua_v234 (copy its Source back).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local okBP, BP = pcall(function() return require(RS:WaitForChild("BattlePassData", 10)) end)
local okI, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 10)) end)
local okBC, BC = pcall(function() return require(RS:WaitForChild("BlessingCatalog", 5)) end)
local function ic(n) if okI and Icons then return Icons.get(n) end return "" end
local plr = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
for _, c in ipairs(gui:GetChildren()) do
	if c:IsA("GuiObject") and c.Name ~= "PlayerCardButton" then c:Destroy() end
end
-- LAG PASS 3 (Tab, Nov 10 2026, the owner: "SUPER SUPER laggy ... change stuff visually so it looks the same visually yet takes up
-- less lag"): this panel used to build all of its objects the moment a player joined, for a panel most players open later or never.
-- Now it is built the first time it is opened (whatever opens it sets Enabled, as before), then opens exactly as before (ctx.ready()
-- runs the normal open; a controller's selection lands inside it). What it did at join for the rest of the game still runs at join
-- (the "OpenPlayerCard" bridge and the open button).
-- SWITCH: ReplicatedStorage.SOPLazyMenus (BoolValue, default true). false = built at join as before.
local lazyOpen = false
do
	local f = RS:FindFirstChild("SOPLazyMenus")
	if f and f:IsA("BoolValue") and f.Value == true then
		gui.Enabled = false -- (as before: closed until something opens it)
		-- built, a panel is never switched off by another open panel (PanelHud); the same holds before it is built
		pcall(function() gui:SetAttribute("PanelHudKeep", true) end)
		-- the "OpenPlayerCard" bridge (Index's profile ring) and the legacy button open it before it is built, with the same click
		local function preOpen() if gui.Enabled then return end K.sfx("Click", 0.5) gui.Enabled = true end
		local bridge0 = gui:FindFirstChild("OpenPlayerCard")
		if not bridge0 then bridge0 = Instance.new("BindableEvent") bridge0.Name = "OpenPlayerCard" bridge0.Parent = gui end
		local preConns = { bridge0.Event:Connect(preOpen) }
		task.defer(function()
			local pgx = plr:WaitForChild("PlayerGui")
			local b = pgx:FindFirstChild("PlayerCardButton", true)
			if b and b:IsA("GuiButton") and not lazyOpen then table.insert(preConns, b.Activated:Connect(preOpen)) end
		end)
		local sig = gui:GetPropertyChangedSignal("Enabled")
		while not gui.Enabled do
			sig:Wait()
			if not gui.Enabled then task.wait() end -- (a test emulator whose Wait returns at once still yields here)
		end
		for _, c in ipairs(preConns) do c:Disconnect() end
		lazyOpen = true
	end
end
gui.Enabled = false -- (lazy: closed while it builds; it opens the normal way at the end of this script)
local ART = K.Art
local hex, WHITE, INK, NAVY = K.hex, K.WHITE, K.INK, K.NAVY
local otext, ptext, frame, corner, stroke, img, hit, new, tween = K.otext, K.ptext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new, K.tween

local PORTRAIT = {
	Kangaroo = "rbxassetid://105227867047922", Flash = "rbxassetid://97114264630066",
	Tank = "rbxassetid://138243221736016", Swimmer = "rbxassetid://97772569775814", ["Hot Potato"] = "rbxassetid://88392394927831",
	Sloth = "rbxassetid://87577031608451", Phantom = "rbxassetid://91381023193869", ["Web Shooter"] = "rbxassetid://71891550094851",
	["Keyboard Warrior"] = "rbxassetid://72461600563111", Phoenix = "rbxassetid://79409599997087", Judas = "rbxassetid://135712896651908",
	Berserker = "rbxassetid://85770690157443", Infinity = "rbxassetid://111298084331375", Necromancer = "rbxassetid://93440338143132",
	Seraph = "rbxassetid://73056765683371", Chronos = "rbxassetid://115864487614744", Builderman = "rbxassetid://80337170892137",
}
local function rarityOf(kit)
	if okBC and BC and BC.List then for _, k in ipairs(BC.List) do if k.name == kit then return k.rarity end end end
	return "COMMON"
end

local PHONE = DP.IsPhone == true
-- Nov 10 GUI part 2: the white look of the other panels (SOPWhiteKit shell header "Profile" + navy round X, SOPWhiteSkin
-- soft card colours and navy text without the ink outline) and bigger phone text (stat labels were 7.9 px on an iPhone SE).
local HH = PHONE and 70 or 96
local W, H = 520, 660 + HH - 16
if PHONE then W, H = 880, 380 + HH - 12 end
local WK = require(RS:WaitForChild("SOPWhiteKit"))
local WS = require(RS:WaitForChild("SOPWhiteSkin"))
-- bug hunt 2 (Nov 10): iPhone-size text floor. On phones every fixed-size label in this panel draws at least 19 design px
-- (= 12 px on an iPhone 15 after the panel fit), but only when the text still fits its box at 19 (one line: measured width;
-- wrapped: measured lines x line height); otherwise it keeps its size. Re-checked when the label's text changes.
if PHONE then
	local MIN = 19
	local function floor19(d)
		if not (d:IsA("TextLabel") or d:IsA("TextButton")) or d.TextScaled or d.TextSize >= MIN or d.Text == "" then return end
		if d.Size.X.Scale ~= 0 or d.Size.Y.Scale ~= 0 then return end
		local w, h = d.Size.X.Offset, d.Size.Y.Offset
		local ok, tw = pcall(K.textW, d.Text, MIN)
		if not ok or type(tw) ~= "number" then return end
		if d.TextWrapped then
			if math.ceil((tw + 1) / math.max(w, 1)) * MIN * 1.2 > h + 2 then return end
		elseif tw > w - 10 then return end -- keep ~5 px each side
		d.TextSize = MIN
	end
	gui.DescendantAdded:Connect(function(d)
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			task.defer(floor19, d)
			d:GetPropertyChangedSignal("Text"):Connect(function() task.defer(floor19, d) end)
		end
	end)
end
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "", OV = { L = 20, R = 20, T = 24, B = 16 }, displayOrder = 195 })
WS.wrap(ctx)
local panel = ctx.panel
local fx = ctx.fx
local shell = WK.shell(ctx, { title = "Profile", sub = PHONE and "Your stats and blessing." or "Your stats, level and blessing.", icon = ART.ic_profile,
	accent = WK.C.sky, headerH = HH, seed = 17, subW = PHONE and 520 or 300 })

-- ===== the trading card =====
local CX, CY, CWd, CHt = 20, HH + 14, W - 50, H - HH - 34
if PHONE then CX, CY, CWd, CHt = 14, HH + 10, W - 38, H - HH - 30 end
local card = ctx.card(panel, CX, CY, CWd, CHt, "grey", { name = "TradingCard", hero = true, radius = 26 })
local face = card.face
local FW, FH = CWd - 8, CHt - 8
card.hov = face.Parent -- SopUI card: slot > In > Hov > Face; the tilt rotates Hov (shadow + ring follow)

-- art window
local AX, AY, AW, AH = 14, 14, FW - 28, PHONE and FH - 28 or 280
if PHONE then AW = 300 end
local art = frame(face, { Name = "ArtWindow", Position = UDim2.fromOffset(AX, AY), Size = UDim2.fromOffset(AW, AH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 6 })
corner(art, 20) stroke(art, 4)
local artGrad = K.grad(art, "grey")
local rays = img(art, ART.rays_card, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(AW * 1.6, AW * 1.6),
	ImageTransparency = 0.55, ScaleType = Enum.ScaleType.Stretch, ZIndex = 6 })
fx:spin(rays, card.g, 7, 0)
local glow = img(art, ART.fx_softglow, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromOffset(AH * 1.1, AH * 1.1),
	ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.15, ZIndex = 7 })
local AV = math.min(AW, AH) * (PHONE and 0.82 or 0.86)
local avatarWrap = frame(art, { Name = "AvatarWrap", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(AV, AV), ZIndex = 8 })
local avatarBase = avatarWrap.Position
local avatar = img(avatarWrap, "", { Name = "Avatar", Size = UDim2.fromScale(1, 1), ZIndex = 8 })
task.spawn(function()
	local ok, url = pcall(function() return Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.AvatarBust, Enum.ThumbnailSize.Size420x420) end)
	if ok and url then avatar.Image = url end
end)
-- blessing chip (portrait) bottom-right of the art window
local BCS = PHONE and 84 or 96
local bchip = frame(art, { Name = "BlessingChip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -10), Size = UDim2.fromOffset(BCS, BCS), BackgroundColor3 = WHITE, ZIndex = 12 })
corner(bchip, BCS / 2)
local bchipStroke = stroke(bchip, 4)
local bchipGrad = K.grad(bchip, "grey")
local bportrait = img(bchip, "", { Name = "Portrait", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.92), ZIndex = 13 })
-- level shield top-left
local LB = PHONE and 78 or 88
local lvWrap = K.shadowedImg(art, ic("bp_tier_badge"), 8, 8, LB, LB, 14, 3, 0.55, "LevelBadge")
local _, setLv = otext(lvWrap, { name = "LevelNum", text = "1", x = 0, y = -LB * 0.08, w = LB, h = LB, size = math.floor(LB * 0.42), sw = 8, sh = 3, z = 16 })
otext(lvWrap, { name = "LevelTag", text = "LEVEL", x = 0, y = LB * 0.62, w = LB, h = 18, size = PHONE and 17 or 13, sw = 4, sh = 1, z = 16 })

-- right / lower side
local RX, RY, RW
if PHONE then RX, RY, RW = AX + AW + 14, 14, FW - (AX + AW + 14) - 14 else RX, RY, RW = 14, AY + AH + 10, FW - 28 end
local plate = frame(face, { Name = "NamePlate", Position = UDim2.fromOffset(RX, RY), Size = UDim2.fromOffset(RW, 54), BackgroundColor3 = WHITE, ZIndex = 8 })
corner(plate, 20) stroke(plate, 4)
K.gloss(plate, 54, 20, 8)
local nameL, setName = otext(plate, { name = "PlayerName", text = plr.DisplayName or plr.Name, x = 0, y = -2, w = RW, h = 54, size = 30, sw = 8, sh = 3, z = 10 })
do
	local w = K.textW(nameL.Text, 30)
	if w > RW - 30 then nameL.TextSize = math.max(16, math.floor(30 * (RW - 30) / w)) end
end
local userL = ptext(face, { text = "@" .. plr.Name, x = RX, y = RY + 56, w = RW, h = 20, size = PHONE and 17 or 15, color = hex("4B4770"), z = 9 })
local blY = RY + 80
local blChip = frame(face, { Name = "BlessingLine", Position = UDim2.fromOffset(RX + RW / 2, blY), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(RW - 40, 32), BackgroundColor3 = WHITE, ZIndex = 8 })
corner(blChip, 14) stroke(blChip, 3)
local blGrad = K.grad(blChip, "grey")
local _, setBl = otext(blChip, { name = "BlessingText", text = "", x = 0, y = -1, w = RW - 40, h = 32, size = 17, sw = 5, sh = 2, z = 10 })

-- stats grid
local STATS = {
	{ key = "kos", icon = "hud_ko", label = PHONE and "KOs" or "KNOCK-OFFS" }, -- phones: short word, so it stays 11+ px
	{ key = "wins", icon = "hud_trophy", label = "WINS" },
	{ key = "rounds", icon = "hud_alive", label = "ROUNDS" },
	{ key = "kd", icon = "hud_streak", label = "K/D" },
	{ key = "rolls", icon = "cur_roll", label = "ROLLS" },
	{ key = "time", icon = "hud_timer", label = "PLAYED" },
}
local cols = PHONE and 3 or 2
local gx, gy = RX, blY + 42
local gap = 8
local cw = math.floor((RW - gap * (cols - 1)) / cols)
local chH = PHONE and 66 or 48
local statSet = {}
for i, s in ipairs(STATS) do
	local cI, rI = (i - 1) % cols, math.floor((i - 1) / cols)
	local x, y = gx + cI * (cw + gap), gy + rI * (chH + gap)
	local cell = frame(face, { Name = "Stat_" .. s.key, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(cw, chH), BackgroundColor3 = WHITE, ZIndex = 8 })
	corner(cell, 14) stroke(cell, 3)
	local isz = chH - 14
	img(cell, ic(s.icon), { Name = "Icon", Position = UDim2.fromOffset(6, 7), Size = UDim2.fromOffset(isz, isz), ZIndex = 9 })
	local vX = isz + 12
	local _, set = otext(cell, { name = "Value", text = "0", x = vX, y = PHONE and 6 or 0, w = cw - vX - 6, h = PHONE and 34 or 30, size = PHONE and 26 or 24, sw = 7, sh = 2, z = 10,
		alignX = Enum.TextXAlignment.Left })
	local lsz = PHONE and 17 or 13
	while lsz > (PHONE and 14 or 11) and K.textW(s.label, lsz) > cw - vX - 8 do lsz -= 1 end -- shrink a long label ("KNOCK-OFFS") to fit its cell
	ptext(cell, { text = s.label, x = vX, y = PHONE and 38 or 28, w = cw - vX - 4, h = PHONE and 20 or 16, size = lsz, color = hex("4B4770"), alignX = Enum.TextXAlignment.Left, z = 10 })
	statSet[s.key] = set
end

-- signature: holo foil sheen (pastel rainbow band) + tilt
local foil = frame(face, { Name = "Foil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 23 })
corner(foil, 26)
local foilGrad = new("UIGradient", { Rotation = 25, Offset = Vector2.new(-1.5, 0),
	Color = K.seq({ hex("FFB3E6"), hex("B3E0FF"), hex("C9FFB3"), hex("FFF3B3"), hex("FFB3E6") }, { 0, 0.3, 0.5, 0.7, 1 }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.32, 1), NumberSequenceKeypoint.new(0.45, 0.72),
		NumberSequenceKeypoint.new(0.55, 0.72), NumberSequenceKeypoint.new(0.68, 1), NumberSequenceKeypoint.new(1, 1) }) }, foil)

local function fmtTime(sec)
	sec = math.floor(tonumber(sec) or 0)
	local h, m = math.floor(sec / 3600), math.floor(sec % 3600 / 60)
	if h > 0 then return h .. "h " .. m .. "m" end
	return m .. "m"
end
local function refresh()
	local kit = plr:GetAttribute("CurrentKit") or "Default"
	local none = (kit == "Default" or kit == "") -- v820: Default is not a blessing any more; show "no blessing yet"
	local rar = rarityOf(kit)
	local pal = K.RARITY[rar] or "grey"
	ctx.setPal(card, pal)
	artGrad.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 })
	bchipGrad.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 })
	blGrad.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 })
	bportrait.Image = PORTRAIT[kit] or ART.ic_blessings
	if none then bportrait.Image = ART.ic_blessings or "" setBl("NO BLESSING YET") else
	setBl(string.upper(kit) .. "  \u{B7}  " .. rar) end
	local xp = tonumber(plr:GetAttribute("BattlePassXP")) or 0
	local lv = (okBP and BP and BP.levelFromXP) and BP:levelFromXP(xp) or 1
	setLv(tostring(lv))
	local ls = plr:FindFirstChild("leaderstats")
	local wins = ls and ls:FindFirstChild("Wins")
	local e = tonumber(plr:GetAttribute("Eliminations")) or 0
	local d = tonumber(plr:GetAttribute("Deaths")) or 0
	statSet.kos(K.format(e))
	statSet.wins(K.format(wins and wins.Value or 0))
	statSet.rounds(K.format(plr:GetAttribute("RoundsPlayed") or 0))
	statSet.kd(string.format("%.2f", d > 0 and e / d or e))
	statSet.rolls(K.format(plr:GetAttribute("TotalRolls") or 0))
	statSet.time(fmtTime(plr:GetAttribute("GameTime") or 0))
end

-- ===== per-frame: foil sweep + tilt (only while open) =====
local hb
local t0 = os.clock()
local tiltTarget, tilt = 0, 0
local function step(dt)
	local t = os.clock() - t0
	if K.reduced() then foilGrad.Offset = Vector2.new(-1.5, 0) card.hov.Rotation = 0 return end
	local ph = t % 4
	foilGrad.Offset = Vector2.new(ph < 1.2 and (-1.5 + 3 * ph / 1.2) or -1.5, 0)
	tilt += (tiltTarget - tilt) * math.min(1, dt * 8)
	card.hov.Rotation = tilt
	avatarWrap.Position = avatarBase + UDim2.fromOffset(-tilt * 1.2, 0)
end
local function setTiltFrom(x)
	local ap, as = card.slot.AbsolutePosition, card.slot.AbsoluteSize
	if as.X <= 0 then return end
	local u = math.clamp((x - (ap.X + as.X / 2)) / (as.X / 2), -1, 1)
	tiltTarget = u * 6
end
UIS.InputChanged:Connect(function(input)
	if not gui.Enabled then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		setTiltFrom(input.Position.X)
	end
end)
UIS.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.Touch then tiltTarget = 0 end end)
UIS.InputBegan:Connect(function(input, gp)
	if gp or not gui.Enabled then return end
	if input.KeyCode == Enum.KeyCode.Escape then ctx.close() end
end)

ctx.opts.onOpen = function()
	refresh()
	t0 = os.clock()
	tilt, tiltTarget = 0, 0
	if not hb then hb = RunService.RenderStepped:Connect(step) end
end
ctx.opts.onClose = function()
	if hb then hb:Disconnect() hb = nil end
	card.hov.Rotation = 0
end
local function open()
	if gui.Enabled then return end
	K.sfx("Click", 0.5)
	gui.Enabled = true
end
-- bridge for other GUIs + the legacy (hidden) open button
local bridge = gui:FindFirstChild("OpenPlayerCard")
if not bridge then bridge = Instance.new("BindableEvent") bridge.Name = "OpenPlayerCard" bridge.Parent = gui end
bridge.Event:Connect(open)
task.defer(function()
	local pg = plr:WaitForChild("PlayerGui")
	local b = pg:FindFirstChild("PlayerCardButton", true)
	if b and b:IsA("GuiButton") then b.Activated:Connect(open) end
end)
for _, a in ipairs({ "CurrentKit", "BattlePassXP", "Eliminations", "Deaths", "RoundsPlayed", "TotalRolls", "GameTime" }) do
	plr:GetAttributeChangedSignal(a):Connect(function() if gui.Enabled then refresh() end end)
end
refresh()
WS.skin(panel)
ctx.ready()
if lazyOpen then -- LAG PASS 3: built on the first open; now open it the normal way (SopUI's open: pop-in, dim, onOpen, controller selection)
	gui.Enabled = true
	task.defer(function() if gui.Enabled then pcall(function() require(RS:WaitForChild("DeviceProfile")).selectFirst(gui) end) end end)
end
````

## s0331-part-1

Path: `StarterGui/QuestsGUI/ButtonAnimator.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `e31ff1be864c0b55585f6e05665e6eb1119deace2a62e363c8e89c9074d57128`.

````lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Vide = require(ReplicatedStorage:WaitForChild("Vide"))
local root = script.Parent
local animated = {}
local ownerConnections = {}
local stopped = false

local function cleanupButton(button)
	local entry = animated[button]
	animated[button] = nil
	if type(entry) ~= "table" then return end
	for _, connection in ipairs(entry.connections) do connection:Disconnect() end
	entry.destroy()
end

local function animate(obj)
	if stopped or animated[obj] then return end
	animated[obj] = true
	if not (obj:IsA("GuiButton") and obj.Visible) then return end
	if obj.Name == "Backdrop" or obj.Name:sub(1,2) == "__" then return end
	local us = obj:FindFirstChildOfClass("UIScale")
	if not us then
		us = Instance.new("UIScale")
		us.Scale = 1
		us.Parent = obj
	end
	local target = Vide.source(1)
	local sp
	local destroyRoot = Vide.root(function()
		sp = Vide.spring(function() return target() end, 0.35, 0.7)
		target(1)
		-- v74: write the scale only when the spring moves (was a Heartbeat per button, every frame, forever)
		Vide.effect(function()
			local v = sp()
			if us.Parent == obj then us.Scale = v end
		end)
	end)
	local entry = { destroy = destroyRoot, connections = {} }
	animated[obj] = entry
	table.insert(entry.connections, obj.MouseEnter:Connect(function() target(1.06) end))
	table.insert(entry.connections, obj.MouseLeave:Connect(function() target(1) end))
	table.insert(entry.connections, obj.MouseButton1Down:Connect(function() target(0.96) end))
	table.insert(entry.connections, obj.MouseButton1Up:Connect(function() target(1.06) end))
	table.insert(entry.connections, obj.Destroying:Connect(function() cleanupButton(obj) end))
end

local function scan()
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiButton") then animate(d) end
	end
end
scan()
ownerConnections[1] = root.DescendantAdded:Connect(function(d)
	if d:IsA("GuiButton") then animate(d) end
end)

local function cleanupAll()
	if stopped then return end
	stopped = true
	for button in pairs(animated) do cleanupButton(button) end
	for _, connection in ipairs(ownerConnections) do connection:Disconnect() end
	table.clear(ownerConnections)
end
ownerConnections[2] = root.DescendantRemoving:Connect(cleanupButton)
ownerConnections[3] = root.Destroying:Connect(cleanupAll)
ownerConnections[4] = script.Destroying:Connect(cleanupAll)
````

## s0332-part-1

Path: `StarterGui/QuestsGUI/DarkSkin.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `10f7a581e989970bf6ef1c9e6b9eb91befbd13d46d95976e836ea1515af4f18b`.

````lua
-- ShopSkin (Tab, overnight GUI lane, Nov 2 2026; replaces the Oct 22 DarkSkin in this script slot). Owner, Nov 1 10:56 PM: every
-- main GUI gets the Shop GUI's design + colour scheme. A SEPARATE LocalScript so the menu's own view script stays untouched
-- (RollView is locked): it only runs ReplicatedStorage.ShopStyle.skin on this ScreenGui - look only, no wiring/odds/data change.
-- Nov 11 (the owner 9:53 PM): back on, for the v730-v949 look. the owner 9:55 PM: "for the new quests every single day though ion want
-- that yellow back" - so the gold ribbon behind "New quests every day" (gui2b) is NOT re-added; that line stays plain text.
-- ROLLBACK: v1076 (this slot was commented out there).
local RS = game:GetService("ReplicatedStorage")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
local ok, ShopStyle = pcall(function() return require(RS:WaitForChild("ShopStyle", 10)) end)
if ok and ShopStyle then ShopStyle.skin(gui) end
````
