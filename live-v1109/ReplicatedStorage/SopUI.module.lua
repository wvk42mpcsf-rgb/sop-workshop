-- SopUI (assistant, Oct 10 2026, SOP Test v17+): the shop's look as ONE shared kit for every panel (battle pass, blessings, items,
-- settings, daily rewards, index, profile, invite, quests, ...). Extracted from StarterGui.ShopGui.ShopView (the approved
-- v4m shop) so every GUI gets the same: white panel with the faint tiled pattern + thick ink outline + drop, a chunky
-- glossy title icon hanging off the top-left, a white Fredoka title with a thick black outline ending in "!", the red-pink
-- X, saturated 3-stop gradient cards with gloss / bottom shade / drop / shine sweep, hover 1.04 + gold ring, press squish +
-- tap ripple + sparkle burst, lime CTA pills, open pop + card cascade.
-- Layout rule (the owner, Oct 10 12:29 AM): every panel is laid out ONCE on open (and on a viewport change), centred in the
-- screen below Roblox's top bar with 16 pt margins; nothing moves or rescales it per frame. While a panel is open every
-- other game GUI is off (ReplicatedStorage.PanelHud).
-- Effects: SopUI.FX (a copy of ShopGui.ShopFX: one RenderStepped loop while open, lite on phones, off with ReducedMotion).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
-- GuiCenterNov11 (task d36691c9): the shared centring rule (ReplicatedStorage.GuiCenter); off = exactly the old fit
local GCm = nil
local function gcOn()
	if not GCm then
		local ok, m = pcall(function() local x = ReplicatedStorage:FindFirstChild("GuiCenter") return x and require(x) end)
		GCm = (ok and type(m) == "table") and m or nil
	end
	return GCm ~= nil and GCm.on() or false
end

local K = {}
local FX = require(script:WaitForChild("FX"))
K.FX = FX
local rgb = Color3.fromRGB
local function hex(s) return Color3.fromHex(s) end
K.hex = hex
K.INK = rgb(21, 19, 31)
K.NAVY = rgb(27, 31, 59)
K.WHITE = Color3.new(1, 1, 1)
K.GOLD = hex("FFE23A")
K.FONT = Enum.Font.FredokaOne
local INK, NAVY, WHITE, GOLD, FONT = K.INK, K.NAVY, K.WHITE, K.GOLD, K.FONT
-- palettes (top, 55 %, bottom), the shop's
K.PAL = {
	gold = { "FFD43B", "FFAE1F", "FF8A0A" }, green = { "A8F04A", "5FD23A", "2FB53A" }, red = { "FF8A78", "F2423C", "C8172E" },
	purple = { "D98CFF", "A95CF5", "8240E8" }, blue = { "8FD3FF", "4FAAF8", "3386D3" }, mint = { "65D07B", "3FC45A", "37AC4F" },
	sky = { "85C9FF", "67BBFF", "5BA5E0" }, pink = { "FFA3D2", "FF6FB5", "E2408F" }, orange = { "FFC56B", "FF9A2E", "F0700F" },
	grey = { "F4F6FB", "DCE1EC", "B9C0D0" }, dark = { "6E6A8F", "4B4770", "34305A" }, teal = { "7FF0E0", "2FD4C0", "16A99A" },
	lime = { "D8FF6A", "8EE83A", "4DC22B" },
}
-- rarity -> palette (blessings / kits)
K.RARITY = { COMMON = "grey", RARE = "blue", EPIC = "purple", LEGENDARY = "gold", MYTHICAL = "pink", CELESTIAL = "teal", SECRET = "dark" }

-- shared art: the shop's uploaded set (ShopConfig.Art) + the overnight GUI set (K.ArtGui)
local okCfg, ShopConfig = pcall(function() return require(ReplicatedStorage:WaitForChild("ShopConfig", 5)) end)
local SHOPART = okCfg and ShopConfig and ShopConfig.Art or {}
K.ArtGui = {
	-- uploaded Oct 10 2026 by assistant for owner user 0 --[[ID]] (files/game/gui_art/asset_ids.json, all Approved)
	ic_pass = "rbxassetid://88602607648597",
	ic_blessings = "rbxassetid://123533359910688",
	ic_items = "rbxassetid://88558820020120",
	ic_settings = "rbxassetid://138665578550810",
	ic_daily = "rbxassetid://119020849548033",
	ic_index = "rbxassetid://84549031263268",
	ic_profile = "rbxassetid://127426215489118",
	ic_invite = "rbxassetid://89124723229311",
	ic_quests = "rbxassetid://92628888951814",
	ic_lock = "rbxassetid://136460706180065",
	ic_check = "rbxassetid://93133864357986",
	ic_star = "rbxassetid://86069541142639",
	ic_swords = "rbxassetid://105542328560003",
}
K.Art = setmetatable({}, { __index = function(_, k) return K.ArtGui[k] or SHOPART[k] end })
local ART = K.Art
-- real in-game HUD icons
K.Icon = { shop = "rbxassetid://114395480108146", cash = "rbxassetid://106254793390209", roll = "rbxassetid://85069773014362" }

local okSM, SoundManager = pcall(function() return require(ReplicatedStorage:WaitForChild("SoundManager", 5)) end)
-- v252: panel sounds obey the Settings "UI Sounds" switch (SoundManager:playUI; older SoundManager = as before)
function K.sfx(n, v) if okSM and SoundManager then pcall(function() if SoundManager.playUI then SoundManager:playUI(n, v) else SoundManager:playSFX(n, v) end end) end end
local player = Players.LocalPlayer
function K.reduced() return player:GetAttribute("ReducedMotion") == true end
function K.lowGfx()
	local ok, q = pcall(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)
	return ok and q ~= nil and q > 0 and q <= 3
end
K.tween = FX.tween
local tween = FX.tween

-- ===== primitives =====
function K.new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local new = K.new
function K.frame(parent, props)
	props.BackgroundTransparency = props.BackgroundTransparency or (props.BackgroundColor3 and 0 or 1)
	props.BorderSizePixel = 0
	return new("Frame", props, parent)
end
local frame = K.frame
function K.corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local corner = K.corner
function K.stroke(p, t, col, mode)
	return new("UIStroke", { Thickness = t, Color = col or INK, LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border }, p)
end
local stroke = K.stroke
function K.seq(cols, stops)
	local kp = {}
	for i, c in ipairs(cols) do table.insert(kp, ColorSequenceKeypoint.new(stops[i], c)) end
	return ColorSequence.new(kp)
end
function K.cols3(name) local t = type(name) == "table" and name or K.PAL[name] or K.PAL.blue return { hex(t[1]), hex(t[2]), hex(t[3]) } end
function K.grad(o, pal, rot)
	return new("UIGradient", { Rotation = rot or 90, Color = K.seq(K.cols3(pal), { 0, 0.55, 1 }) }, o)
end
function K.img(parent, asset, props)
	props.BackgroundTransparency = 1
	props.Image = asset or ""
	props.ScaleType = props.ScaleType or Enum.ScaleType.Fit
	return new("ImageLabel", props, parent)
end
local img = K.img
function K.textW(s, size) return TextService:GetTextSize(s, size, FONT, Vector2.new(4000, 400)).X end
local textW = K.textW
-- white text, thick ink outline + a hard drop copy (the shop's .o class). sw = CSS stroke width (outline = sw/2),
-- sh = drop. Returns label, setter(text, color), drop. NB: never name a label coin/roll/cash/count/currency (UIPolishVide).
function K.otext(parent, p)
	local z = p.z or 6
	local base = { BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size,
		Size = UDim2.fromOffset(p.w, p.h), Position = UDim2.fromOffset(p.x, p.y), AnchorPoint = p.anchor or Vector2.zero,
		TextXAlignment = p.alignX or Enum.TextXAlignment.Center, TextYAlignment = p.alignY or Enum.TextYAlignment.Center,
		LineHeight = p.lineH or 1, Name = p.name or "Label", TextWrapped = p.wrap or false }
	local sh
	if (p.sh or 3) > 0 then
		sh = new("TextLabel", base, parent)
		sh.Name = base.Name .. "Drop"
		sh.TextColor3 = INK
		sh.Position = base.Position + UDim2.fromOffset(0, p.sh or 3)
		sh.ZIndex = z
		stroke(sh, (p.sw or 8) / 2, INK, Enum.ApplyStrokeMode.Contextual)
	end
	local l = new("TextLabel", base, parent)
	l.TextColor3 = p.color or WHITE
	l.ZIndex = z + 1
	if (p.sw or 8) > 0 then stroke(l, (p.sw or 8) / 2, INK, Enum.ApplyStrokeMode.Contextual) end
	local function set(txt, col)
		l.Text = txt
		if sh then sh.Text = txt end
		if col then l.TextColor3 = col end
	end
	return l, set, sh
end
local otext = K.otext
-- plain navy text (descriptions / small labels on white)
function K.ptext(parent, p)
	return new("TextLabel", { Name = p.name or "Text", BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size or 20,
		TextColor3 = p.color or NAVY, Size = UDim2.fromOffset(p.w, p.h), Position = UDim2.fromOffset(p.x, p.y), AnchorPoint = p.anchor or Vector2.zero,
		TextXAlignment = p.alignX or Enum.TextXAlignment.Center, TextYAlignment = p.alignY or Enum.TextYAlignment.Center,
		TextWrapped = p.wrap or false, LineHeight = p.lineH or 1, ZIndex = p.z or 6, TextTransparency = p.transp or 0 }, parent)
end
function K.gloss(parent, h, r, z, lip)
	local f = frame(parent, { Name = "Gloss", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z })
	corner(f, r)
	local a = math.clamp((lip or 3) / h, 0.005, 0.2)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(a, 0.55), NumberSequenceKeypoint.new(a + 0.004, 0.78),
		NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(1, 1) }) }, f)
	return f
end
local gloss = K.gloss
function K.shade(parent, h, r, z, px, alpha)
	local f = frame(parent, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = z })
	corner(f, r)
	local a = 1 - math.clamp((px or 5) / h, 0.005, 0.3)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(a - 0.004, 1), NumberSequenceKeypoint.new(a, 1 - (alpha or 0.12)),
		NumberSequenceKeypoint.new(1, 1 - (alpha or 0.12)) }) }, f)
	return f
end
local shade = K.shade
function K.hit(parent, name, z)
	return new("TextButton", { Name = name or "Hit", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1), ZIndex = z or 30, Selectable = true }, parent)
end
local hit = K.hit
function K.shadowedImg(parent, asset, x, y, w, h, z, drop, alpha, name)
	local wrap = frame(parent, { Name = name or "IconWrap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + h / 2),
		Size = UDim2.fromOffset(w, h), ZIndex = z })
	local s = img(wrap, asset, { Name = "Drop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, drop or 5),
		ImageColor3 = rgb(10, 10, 25), ImageTransparency = alpha or 0.72, ZIndex = z })
	local i = img(wrap, asset, { Name = "Art", Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
	return wrap, i, s
end
local shadowedImg = K.shadowedImg
function K.format(n)
	n = math.floor(tonumber(n) or 0)
	local s = tostring(math.abs(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return (n < 0 and "-" or "") .. out
end

-- ===== a panel =====
-- opts: W, H (design px incl. the 5 px border), phoneH, title, icon (asset), iconSize (150), OV {L,R,T,B} overhang,
--       displayOrder, name ("Main"), lobbyOnly (bool), patternTile (150), onOpen(ctx), onClose(ctx)
function K.panel(gui, opts)
	local DP = require(ReplicatedStorage:WaitForChild("DeviceProfile"))
	local ctx = { gui = gui, opts = opts, DP = DP, cascade = {}, hooks = {} }
	local W, H = opts.W or 1004, opts.H or 660
	local PH = opts.phoneH or math.min(H, 370)
	local OV = opts.OV or { L = 36, R = 24, T = 76, B = 10 }
	ctx.W, ctx.H = W, H
	ctx.LITE = DP.IsPhone or K.lowGfx()
	local fx = FX.new({ lite = ctx.LITE, reduced = K.reduced })
	ctx.fx = fx
	gui.IgnoreGuiInset = true
	pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	if opts.displayOrder then gui.DisplayOrder = opts.displayOrder end
	local backdrop = new("TextButton", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(15, 20, 40),
		BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Selectable = false, ZIndex = 1 }, gui)
	local dimF = frame(backdrop, { Name = "DimMain", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(15, 20, 40), BackgroundTransparency = 1, ZIndex = 1 })
	dimF.Active = false
	local main = frame(gui, { Name = opts.name or "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), ZIndex = 2 })
	if gcOn() then main:SetAttribute("GuiCenterManaged", true) end -- SopUI centres its own panels (measured, below)
	local fitScale = new("UIScale", { Name = "Fit", Scale = 1 }, main)
	local pop = frame(main, { Name = "Pop", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	local popScale = new("UIScale", { Name = "PopScale", Scale = 1 }, pop)
	local drop = frame(pop, { Name = "PanelDrop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 7), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.45, ZIndex = 2 })
	corner(drop, 34)
	local panel = frame(pop, { Name = "Panel", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 3 })
	corner(panel, 29) stroke(panel, 5)
	-- v509 (bug sweep Oct 26, real client v508): a click on an empty spot INSIDE the panel (a gap between tabs, rows or cards)
	-- fell through the panel's plain frames to the Backdrop button underneath and closed the panel. An invisible button at the
	-- very back of the panel now takes those clicks (every real button sits in front of it); a click outside still closes.
	local clickCatcher = new("TextButton", { Name = "ClickCatcher", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, Selectable = false, ZIndex = 1 }, panel)
	clickCatcher.Active = true
	-- v262 (the owner 10:37 PM "the background icon thing was only for the shop"): panels are plain white; the pattern only on opts.pattern
	if opts.pattern then
		img(panel, ART.pattern, { Name = "Pattern", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(opts.patternTile or 150, opts.patternTile or 150), ZIndex = 3 })
	end
	local overlay = frame(gui, { Name = "TapFX", Size = UDim2.fromScale(1, 1), ZIndex = 50 })
	ctx.backdrop, ctx.main, ctx.fitScale, ctx.pop, ctx.popScale, ctx.panel, ctx.overlay = backdrop, main, fitScale, pop, popScale, panel, overlay
	-- header: icon (rotated -10, bobbing) + title + X
	-- v49: header icon at ~68% of its old size, pulled in onto the top-left corner (it used to overhang and cover the first row)
	local iconSize0 = opts.iconSize or 150
	local iconSize = math.floor(iconSize0 * 0.68 + 0.5)
	local iconX = opts.iconX2 or 0
	local iconY = opts.iconY2 or math.floor(-14 - iconSize / 2 + 0.5)
	local titleX = opts.titleX or 128
	if opts.icon then
		-- keep the old gap between the icon and the title
		local oldRight = (opts.iconX or -30) + 5 + iconSize0
		titleX = titleX - (oldRight - (iconX + iconSize))
	end
	if opts.icon then
		local iw = shadowedImg(pop, opts.icon, iconX, iconY, iconSize, iconSize, 20, 3, 0.5, "TitleIcon")
		iw.Rotation = opts.iconRot or -10
		ctx.iconScale = new("UIScale", { Scale = 1 }, iw)
		ctx.icon = iw
		fx:bob(iw, nil, { ay = 2.5, py = 2.6, ar = 3, pr = 3.4, rot0 = opts.iconRot or -10 })
	end
	local title, setTitle = otext(pop, { name = "Title", text = opts.title or "", x = titleX + 5, y = -58 + 5, w = 700, h = 90,
		size = opts.titleSize or 90, sw = 15, sh = 6, z = 21, alignX = Enum.TextXAlignment.Left })
	ctx.title, ctx.setTitle = title, setTitle
	local closeWrap = shadowedImg(pop, ART.close_x, W - 70 - 5, -30 + 5, 86, 86, 28, 5, 0.5, "CloseX")
	local closeScale = new("UIScale", { Scale = 1 }, closeWrap)
	local closeBtn = hit(closeWrap, "Close", 31)
	ctx.closeBtn = closeBtn
	-- v(Nov 9 layout pass): on touch screens a scaled-down panel left the X about 24-28 px wide on phones (too small to tap).
	-- The X picture is unchanged; only its invisible tap area grows to at least 48 px on screen, centred on the X.
	-- Not on the locked Shop panel. (Nov 9 phone pass 2: the owner unlocked Battle Pass + Roll for the phone fix, 10:21 AM:
	-- "Alr bet yeah unlock those js off those", so their X gets the same 48 px tap area.)
	local LOCKED_PANELS = { ShopGui = true }
	function ctx.padClose()
		if LOCKED_PANELS[gui.Name] or not closeBtn.Parent then return end
		local touch = DP.IsPhone or DP.IsTablet or DP.IsTouch
		local a = closeWrap.AbsoluteSize.X
		if touch and a > 2 and a < 48 then
			local k = math.min(2.2, 48 / a)
			closeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
			closeBtn.Position = UDim2.fromScale(0.5, 0.5)
			closeBtn.Size = UDim2.fromScale(k, k)
		elseif closeBtn.Size ~= UDim2.fromScale(1, 1) then
			closeBtn.AnchorPoint = Vector2.new(0, 0)
			closeBtn.Position = UDim2.fromScale(0, 0)
			closeBtn.Size = UDim2.fromScale(1, 1)
		end
	end
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if gui.Enabled then task.delay(0.4, function() pcall(ctx.padClose) end) end
	end)
	-- toast
	local toast = frame(pop, { Name = "Toast", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(520, 60),
		BackgroundColor3 = WHITE, Visible = false, ZIndex = 60 })
	corner(toast, 18) stroke(toast, 4)
	local toastT = new("TextLabel", { Name = "Msg", BackgroundTransparency = 1, Font = FONT, TextSize = 26, TextColor3 = NAVY, Text = "",
		Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), TextWrapped = true, ZIndex = 61 }, toast)
	local toastScale = new("UIScale", { Scale = 1 }, toast)
	local toastToken = 0
	-- v244 (assistant, lane A, Oct 14 2026): the shared toast in the Shop family, built on first use (a panel that never toasts keeps
	-- its old tree): white face + ink outline + hard drop, a gold check chip on the left, a shine sweep, a timer bar that runs
	-- down over the 2.6 s, signature = it pops in with a little tilt wobble and pops out. Same name (Toast / Msg), same call.
	local tdec
	local function toastDecor()
		if tdec then return tdec end
		tdec = {}
		toast.BackgroundTransparency = 1
		for _, c in ipairs(toast:GetChildren()) do if c:IsA("UIStroke") then c.Enabled = false end end
		local drop = frame(toast, { Name = "ToastDrop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25),
			BackgroundTransparency = 0.45, ZIndex = 58 })
		corner(drop, 30)
		local face = frame(toast, { Name = "ToastFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 59 })
		corner(face, 30) stroke(face, 4)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(236, 240, 248)) }, face)
		local shine = frame(face, { Name = "ToastShine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 60 })
		tdec.shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.3, 0), Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) }, shine)
		local barBg = frame(face, { Name = "ToastTimerBg", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 6),
			BackgroundColor3 = rgb(220, 226, 238), ZIndex = 60 })
		tdec.bar = frame(barBg, { Name = "ToastTimer", Size = UDim2.fromScale(1, 1), BackgroundColor3 = K.GOLD or rgb(255, 226, 58), ZIndex = 61 })
		local chip = frame(toast, { Name = "ToastChip", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, -1), Size = UDim2.fromOffset(42, 42),
			BackgroundColor3 = WHITE, ZIndex = 62 })
		corner(chip, 21) stroke(chip, 3)
		tdec.chipG = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("gold"), { 0, 0.55, 1 }) }, chip)
		img(chip, ART.ic_check, { Name = "ToastIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72), ZIndex = 63 })
		toastT.Position = UDim2.fromOffset(58, -2)
		toastT.Size = UDim2.new(1, -70, 1, 0)
		toastT.ZIndex = 62
		return tdec
	end
	function ctx.toast(msg, col)
		toastToken += 1
		local my = toastToken
		local dcr = toastDecor()
		toastT.Text = msg
		toastT.TextColor3 = col or NAVY
		toast.Size = UDim2.fromOffset(math.clamp(textW(msg, 26) + 110, 340, W - 80), 62)
		toast.Visible = true
		dcr.chipG.Color = K.seq(K.cols3((col and col ~= NAVY) and "green" or "gold"), { 0, 0.55, 1 })
		dcr.bar.Size = UDim2.fromScale(1, 1)
		if K.reduced() then
			toastScale.Scale = 1 toast.Rotation = 0
		else
			toastScale.Scale = 0.6
			toast.Rotation = -5
			tween(toastScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
			tween(toast, 0.3, { Rotation = 0 }, Enum.EasingStyle.Back)
			dcr.shineG.Offset = Vector2.new(-1.3, 0)
			tween(dcr.shineG, 0.55, { Offset = Vector2.new(1.3, 0) }, Enum.EasingStyle.Quad)
			tween(dcr.bar, 2.45, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
		end
		task.delay(2.45, function()
			if my ~= toastToken then return end
			if not K.reduced() then tween(toastScale, 0.12, { Scale = 0.75 }, Enum.EasingStyle.Quad) end
			task.delay(0.13, function() if my == toastToken then toast.Visible = false toastScale.Scale = 1 end end)
		end)
	end

	-- ===== cards =====
	local isTouchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	local cardIndex = 0
	-- opts: name, hero, radius (18), z (5), noShine, noDrop, strokeW (4)
	function ctx.card(parent, x, y, w, h, pal, o)
		o = o or {}
		cardIndex += 1
		local idx = cardIndex
		local R = o.radius or 18
		local z = o.z or 5
		local slot = frame(parent, { Name = o.name or "Card", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z })
		local popF = frame(slot, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z })
		local inScale = new("UIScale", { Scale = 1 }, popF)
		local hov = frame(popF, { Name = "Hov", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z })
		local hovScale = new("UIScale", { Scale = 1 }, hov)
		if not o.noDrop then
			local d = frame(hov, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.65, ZIndex = z })
			corner(d, R + 4)
		end
		local ring = frame(hov, { Name = "Ring", Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
		corner(ring, R + 4)
		local ringStroke = stroke(ring, 0, GOLD)
		ringStroke.Transparency = 1
		local card = frame(hov, { Name = "Face", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE,
			ClipsDescendants = true, ZIndex = z + 2 })
		corner(card, R)
		local cardStroke = stroke(card, o.strokeW or 4)
		local grad = new("UIGradient", { Rotation = o.rot or 90, Color = K.seq(K.cols3(pal), { 0, 0.55, 1 }) }, card)
		local ih = h - 8
		gloss(card, ih, R, 1)
		shade(card, ih, R, 20, 5, 0.12)
		local bright = frame(card, { Name = "Brighten", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 21 })
		corner(bright, R)
		local g = fx:group(slot)
		if not o.noShine then
			local shineF = frame(card, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 22 })
			corner(shineF, R)
			local shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.40, 0.9), NumberSequenceKeypoint.new(0.50, 0.45),
				NumberSequenceKeypoint.new(0.60, 0.9), NumberSequenceKeypoint.new(1, 1) }) }, shineF)
			fx:shine(shineG, g, o.hero and 2.4 or 3.6, o.hero and 0.85 or 0.75, o.hero and 0.3 or ((0.6 + (idx - 1) * 0.29) % 3.6))
		end
		local c = { slot = slot, pop = popF, inScale = inScale, hovScale = hovScale, ring = ringStroke, stroke = cardStroke,
			bright = bright, face = card, g = g, idx = idx, grad = grad, w = w, h = h }
		if not o.noCascade then table.insert(ctx.cascade, c) end
		return c
	end
	function ctx.setPal(c, pal) c.grad.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 }) end
	-- sunburst rays + soft glow behind an icon inside a card face; returns iconWrap, art, rays
	function ctx.art(c, cx, cy, raySize, rayAlpha, glowSize, icRect, asset, o)
		o = o or {}
		local rays = img(c.face, o.rays or ART.rays_card, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
			Size = UDim2.fromOffset(raySize, raySize), ImageTransparency = 1 - rayAlpha, ScaleType = Enum.ScaleType.Stretch,
			Rotation = (c.idx - 1) * 13, ZIndex = 2 })
		fx:spin(rays, c.g, o.raySpeed or 9, (c.idx - 1) * 13)
		local gl = img(c.face, ART.fx_softglow, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
			Size = UDim2.fromOffset(glowSize, glowSize), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.1, ZIndex = 4 })
		fx:breathe(gl, c.g, c.idx)
		local wrap, artImg = shadowedImg(c.face, asset, icRect[1], icRect[2], icRect[3], icRect[4], 5, 5, 0.72)
		if not o.noBob then fx:bob(wrap, c.g, { ay = 3, py = 2.4 + (c.idx % 3) * 0.3, ar = 4, pr = 3.1, ph1 = c.idx, ph2 = c.idx * 0.7 }) end
		return wrap, artImg, rays, gl
	end
	-- hover / press / tap wiring (UIScales live on frames, never on the button: UIPolishVide owns button scales)
	function ctx.wire(c, btn, onClick)
		local over, down = false, false
		local function setHover(on)
			over = on
			local s = on and 1.04 or 1
			tween(c.hovScale, 0.16, { Scale = down and s * 0.95 or s })
			tween(c.ring, 0.16, { Thickness = on and 5 or 0, Transparency = on and 0 or 1 })
			tween(c.stroke, 0.16, { Color = on and hex("33304A") or INK })
			tween(c.bright, 0.16, { BackgroundTransparency = on and 0.9 or 1 })
			c.slot.ZIndex = on and (c.slot.ZIndex + 1) or math.max(1, c.slot.ZIndex - 1)
		end
		if not isTouchOnly then
			btn.MouseEnter:Connect(function() if not over then setHover(true) end end)
			btn.MouseLeave:Connect(function() down = false if over then setHover(false) end end)
		end
		btn.SelectionGained:Connect(function() if not over then setHover(true) end end)
		btn.SelectionLost:Connect(function() if over then setHover(false) end end)
		btn.MouseButton1Down:Connect(function()
			down = true
			tween(c.hovScale, 0.08, { Scale = (over and 1.04 or 1) * 0.95 })
		end)
		btn.MouseButton1Up:Connect(function()
			if down then down = false tween(c.hovScale, 0.14, { Scale = over and 1.04 or 1 }, Enum.EasingStyle.Back) end
		end)
		btn.Activated:Connect(function(input)
			down = false
			tween(c.hovScale, 0.14, { Scale = over and 1.04 or 1 }, Enum.EasingStyle.Back)
			K.sfx("Click", 0.5)
			local ap, as = c.slot.AbsolutePosition, c.slot.AbsoluteSize
			local p = ap + as / 2
			if input and input.Position and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				local q = Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset()
				if q.X >= ap.X - 20 and q.X <= ap.X + as.X + 20 and q.Y >= ap.Y - 20 and q.Y <= ap.Y + as.Y + 20 then p = q end
			end
			if not K.reduced() then
				local s = fitScale.Scale
				fx:ripple(overlay, ART.fx_ripple, p, s)
				fx:burst(overlay, ART.fx_sparkle, p, s)
			end
			if onClick then onClick() end
		end)
	end
	-- a pill button (lime = main CTA): returns { slot, btn, set(text), setPal(pal) }
	function ctx.pill(parent, x, y, w, h, text, o)
		o = o or {}
		local c = ctx.card(parent, x, y, w, h, o.pal or "lime", { name = o.name or "Pill", radius = math.floor((h - 8) / 2), z = o.z or 8,
			noShine = o.noShine, noCascade = o.noCascade, strokeW = o.strokeW or 4 }) -- v262: o.strokeW (Roll! hero = 6)
		local l, set = otext(c.face, { name = "PillText", text = text, x = 0, y = -2, w = w - 8, h = h - 8, size = o.size or math.floor(h * 0.48),
			sw = o.sw or 7, sh = 3, z = 23 })
		local b = hit(c.slot, o.btnName or "Button", 40)
		-- GuiLayoutNov11: on touch screens a short pill (Index rarity filters: 31-37 px tall on a 667x375 phone, emulator)
		-- gets a taller INVISIBLE tap area (nothing drawn changes): at least 64 design px, i.e. ~42 px at the phone fit.
		do
			local glP = ReplicatedStorage:FindFirstChild("GuiLayoutNov11")
			if glP and glP.Value == true and DP.IsTouch and h < 64 then
				local pad = 64 - h
				b.Size = UDim2.new(1, 0, 1, pad)
				b.Position = UDim2.fromOffset(0, -math.floor(pad / 2))
			end
		end
		c.btn, c.set, c.label = b, set, l
		ctx.wire(c, b, o.onClick)
		if o.pulse and not K.reduced() then
			local ps = new("UIScale", { Scale = 1 }, c.pop)
			fx:pillPulse(ps, nil, nil, c.g)
		end
		return c
	end
	-- a section header ("Free!" with two bobbing icons), the shop's
	function ctx.header(parent, x, y, w, text, icon)
		local slot = frame(parent, { Name = "Header", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 62), ZIndex = 5 })
		local inF = frame(slot, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 5 })
		local inScale = new("UIScale", { Scale = 1 }, inF)
		local tw = textW(text, 32)
		local lbl = new("TextLabel", { Name = "HeaderText", BackgroundTransparency = 1, Font = FONT, TextSize = 32, TextColor3 = WHITE, Text = text,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w / 2, 31), Size = UDim2.fromOffset(tw + 8, 40), ZIndex = 6 }, inF)
		local gr = new("UIGradient", { Offset = Vector2.new(-1, 0), Color = K.seq({ hex("24233A"), hex("24233A"), hex("8F8CC4"), hex("24233A"), hex("24233A") },
			{ 0, 0.42, 0.5, 0.58, 1 }) }, lbl)
		local g = fx:group(slot)
		fx:shimmer(gr, g, (#ctx.cascade % 4) * 0.5)
		if icon then
			for side = -1, 1, 2 do
				local ix = w / 2 + side * (tw / 2 + 12 + 20)
				local wf = frame(inF, { Name = "HeaderIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ix, 31), Size = UDim2.fromOffset(40, 40), ZIndex = 6 })
				img(wf, icon, { Size = UDim2.fromScale(1, 1), ZIndex = 6 })
				fx:bob(wf, g, { ay = 2.5, py = 2.2, ar = 5, pr = 2.9, ph1 = side * 1.3, ph2 = side })
			end
		end
		table.insert(ctx.cascade, { slot = slot, pop = inF, inScale = inScale })
		return slot, lbl
	end
	-- a progress bar: dark track + lime fill + centred white text
	function ctx.bar(parent, x, y, w, h, o)
		o = o or {}
		local tr = frame(parent, { Name = o.name or "Bar", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = hex("2A2747"), ZIndex = o.z or 8 })
		corner(tr, h / 2) stroke(tr, 4)
		local fill = frame(tr, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = (o.z or 8) + 1 })
		corner(fill, h / 2)
		K.grad(fill, o.pal or "lime")
		gloss(fill, h, h / 2, (o.z or 8) + 1)
		local l, set = otext(tr, { name = "BarText", text = "", x = 0, y = -1, w = w, h = h, size = o.size or math.floor(h * 0.62), sw = 6, sh = 2, z = (o.z or 8) + 3 })
		local function setv(frac, text)
			frac = math.clamp(frac or 0, 0, 1)
			if frac > 0 and frac < h / w then frac = h / w end
			fill.Size = UDim2.fromScale(frac, 1)
			fill.Visible = frac > 0
			if text then set(text) end
		end
		return { track = tr, fill = fill, set = setv, label = l }
	end

	-- ===== fit: ONCE on open + on a viewport change, centred below the top bar =====
	local GAP = 16
	local function topbarBottom()
		local yb = DP.TopInset or 0
		pcall(function() local tl = GuiService:GetGuiInset() if tl then yb = math.max(yb, tl.Y) end end)
		pcall(function() local r = GuiService.TopbarInset if r and r.Height > 0 then yb = math.max(yb, r.Max.Y) end end)
		return yb
	end
	function ctx.computeFit()
		local phone = DP.IsPhone
		local h = phone and PH or H
		local vp = DP.Viewport
		local s = DP.Safe
		local m = phone and math.max(6, DP.Margin or 6) or (DP.IsConsole and (DP.Margin or 54) or GAP)
		local EH = h + OV.T + OV.B
		local WX = W + 2 * math.max(OV.L, OV.R)
		-- v(Nov 9 console pass): on a TV the panel may grow to 1.45x (was 1.15x, text read small from a couch) but stays
		-- inside the TV-safe area: 5% of the width each side, and above the controller hint strip at the bottom.
		local mx = DP.IsConsole and math.max(m, math.floor(vp.X * 0.05)) or m
		local left = s.Left + mx
		local right = vp.X - s.Right - mx
		local top = math.max(s.Top, topbarBottom()) + m
		local bottom = vp.Y - s.Bottom - m - (DP.IsConsole and 56 or 0)
		-- GuiCenterNov11: the biggest box centred on the SCREEN inside that area (centred = on the screen's middle,
		-- clear of the top bar / notch / home bar on both sides), so the panel below is centred on screen, not 29 px low
		if gcOn() then left, top, right, bottom = GCm.symmetric(left, top, right, bottom, vp) end
		local cap = DP.IsConsole and 1.45 or (DP.IsTablet and (DP.PanelBoost or 1) or 1)
		-- GuiLayoutNov11: on big PC screens (1440p, ultrawide) panels stayed at their 1080p pixel size and read tiny
		-- (Settings 1040 px wide in a 2560 x 1440 window). The cap now follows screen height: 1 at 1080 p and below
		-- (unchanged), 1.33 at 1440 p, never above 1.35. Still clamped to the usable area like before.
		local glb = ReplicatedStorage:FindFirstChild("GuiLayoutNov11")
		if glb and glb.Value == true and not phone and not DP.IsTablet and not DP.IsConsole then
			cap = math.max(cap, math.clamp(vp.Y / 1080, 1, 1.35))
		end
		local f = math.max(0.3, math.min(cap, (right - left) / WX, (bottom - top) / EH))
		ctx.fitCap = cap * (DP.UserScale or 1)
		-- v947 Settings "UI Size": multiplied in, then clamped to the room on screen (Normal = 1 = unchanged)
		local us = DP.UserScale or 1
		if us ~= 1 then f = math.max(0.3, math.min(f * us, (right - left) / WX, (bottom - top) / EH)) end
		local cx = (left + right) / 2
		local cy = (top + bottom) / 2
		ctx.area = { top = top, bottom = bottom, left = left, right = right }
		return f, cx, cy - EH * f / 2 + (OV.T + h / 2) * f, h
	end
	-- ===== GuiLayoutNov11 (task 082312e6): MEASURED centring =====
	-- The fit above centres a box of design size W x (h + OV.T + OV.B). The drawn content is not that box (the header medallion
	-- overhangs less than OV.T, shadows hang below), so panels sat 7-18 px low on every device and touched the bottom edge on
	-- phones (measured on v1015). Instead of tuning OV by eye, the panel is measured after it opens: the union of every drawn
	-- object's AbsolutePosition / AbsoluteSize (what the engine actually laid out, clipped by ClipsDescendants parents, shadows
	-- excluded) is centred in the usable area (screen minus top bar / notch / home bar / margins, ctx.area), and scaled down
	-- if it is taller or wider than that area. The correction is kept in design px, so later screen-size changes stay exact.
	ctx.adj = Vector2.new(0, 0)
	ctx.adjK = 1
	local function glOn() local b = ReplicatedStorage:FindFirstChild("GuiLayoutNov11") return b ~= nil and b.Value == true end
	function ctx.visibleBounds()
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		local function drawn(o)
			local nm = string.lower(o.Name)
			if string.find(nm, "drop", 1, true) or string.find(nm, "shadow", 1, true) then return false end
			if o.BackgroundTransparency < 0.95 then return true end
			if (o:IsA("ImageLabel") or o:IsA("ImageButton")) and o.Image ~= "" and o.ImageTransparency < 0.95 then return true end
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and o.TextTransparency < 0.9 then return true end
			return false
		end
		local function walk(o, cx0, cy0, cx1, cy1)
			for _, c in ipairs(o:GetChildren()) do
				if c:IsA("GuiObject") and c.Visible then
					local nm = string.lower(c.Name)
					if not (string.find(nm, "drop", 1, true) or string.find(nm, "shadow", 1, true)) then
						local p, sz = c.AbsolutePosition, c.AbsoluteSize
						local ax0, ay0 = math.max(p.X, cx0), math.max(p.Y, cy0)
						local ax1, ay1 = math.min(p.X + sz.X, cx1), math.min(p.Y + sz.Y, cy1)
						if ax1 - ax0 >= 2 and ay1 - ay0 >= 2 and drawn(c) then
							x0, y0, x1, y1 = math.min(x0, ax0), math.min(y0, ay0), math.max(x1, ax1), math.max(y1, ay1)
						end
						if c.ClipsDescendants or c:IsA("ScrollingFrame") then
							walk(c, math.max(cx0, p.X), math.max(cy0, p.Y), math.min(cx1, p.X + sz.X), math.min(cy1, p.Y + sz.Y))
						else
							walk(c, cx0, cy0, cx1, cy1)
						end
					end
				end
			end
		end
		walk(pop, -math.huge, -math.huge, math.huge, math.huge)
		if x0 == math.huge then return nil end
		-- AbsolutePosition is measured from the top-left of the area BELOW Roblox's top bar (real client, measured Nov 11:
		-- a ScreenInsets=None gui reports AbsolutePosition (0,-58)); ctx.area is in screen px, so add GetGuiInset's top-left
		local tl = Vector2.new(0, 0)
		pcall(function() tl = GuiService:GetGuiInset() end)
		return x0 + tl.X, y0 + tl.Y, x1 + tl.X, y1 + tl.Y
	end
	function ctx.recentre()
		if not (glOn() or gcOn()) or not gui.Enabled or popScale.Scale ~= 1 then return end
		local ok, x0, y0, x1, y1 = pcall(ctx.visibleBounds)
		-- GuiCenterNov11: the shared body rule (GuiCenter.drawn): corner X buttons / badges hang over, they do not
		-- pull the panel off-centre
		if gcOn() then
			local okB, bb = pcall(GCm.drawn, pop, false, true)
			if okB and bb then ok, x0, y0, x1, y1 = true, bb.x0, bb.y0, bb.x1, bb.y1 end
		end
		if not ok or not x0 or not ctx.area then return end
		local a = ctx.area
		local f = fitScale.Scale
		if f <= 0 then return end
		-- too big for the usable area: shrink once (kept as a factor on the fit)
		local bw, bh = x1 - x0, y1 - y0
		local aw, ah = a.right - a.left, a.bottom - a.top
		local k = 1
		if bw > aw + 1 or bh > ah + 1 then k = math.min(aw / bw, ah / bh) end
		if k < 0.995 then ctx.adjK = math.max(0.5, ctx.adjK * k) ctx.fit() task.defer(ctx.recentre) return end
		-- GuiCenterNov11: the fit sizes a design box with its overhang allowance, so what is drawn is often ~10 % smaller
		-- than the room; grow into the room (never past the size cap: phones never above their design size)
		if gcOn() and ctx.fitCap and f > 0 then
			local g2 = math.min(aw / bw, ah / bh, ctx.fitCap / f) * 0.995
			if g2 > 1.01 and ctx.adjK < 1.6 then ctx.adjK = math.min(1.6, ctx.adjK * g2) ctx.fit() task.defer(ctx.recentre) return end
		end
		local ex = (x0 + x1) / 2 - (a.left + a.right) / 2
		local ey = (y0 + y1) / 2 - (a.top + a.bottom) / 2
		if math.abs(ex) < 1 and math.abs(ey) < 1 then return end
		ctx.adj = ctx.adj + Vector2.new(ex, ey) / f
		local p0 = main.Position
		local p1 = UDim2.fromOffset(math.floor(p0.X.Offset - ex + 0.5), math.floor(p0.Y.Offset - ey + 0.5))
		if K.reduced() then main.Position = p1 else tween(main, 0.1, { Position = p1 }) end
		gui:SetAttribute("GL_Centred", string.format("%.0f,%.0f", ex, ey))
	end
	function ctx.fit()
		local f, x, y, h = ctx.computeFit()
		if glOn() or gcOn() then
			f = f * (ctx.adjK or 1)
			-- computeFit placed the design box for its own f; keep its centre, then take off the measured correction
			x = x - ctx.adj.X * f
			y = y - ctx.adj.Y * f
		end
		if main.Size.Y.Offset ~= h then main.Size = UDim2.fromOffset(W, h) if opts.onHeight then opts.onHeight(h) end end
		if fitScale.Scale ~= f then fitScale.Scale = f end
		local p = UDim2.fromOffset(x, y)
		if main.Position ~= p then main.Position = p end
		if ctx.padClose then task.delay(0.4, function() pcall(ctx.padClose) end) end
	end
	-- v263 (lane A): a panel can take the tallest box the screen allows (between minH and maxH design px). Chosen ONCE (the
	-- caller lays its rows out from the returned height); later viewport changes only rescale. Panels that never call it are
	-- unchanged.
	function ctx.fillHeight(minH, maxH)
		local ok, nh = pcall(function()
			ctx.computeFit()
			local a = ctx.area
			if not a or (a.right - a.left) < 300 or (a.bottom - a.top) < 150 then return nil end
			local cap = DP.IsConsole and 1.45 or (DP.IsTablet and (DP.PanelBoost or 1) or 1)
			local fW = math.max(0.3, math.min(cap, (a.right - a.left) / (W + 2 * math.max(OV.L, OV.R))))
			return math.clamp(math.floor((a.bottom - a.top) / fW - OV.T - OV.B), minH, maxH)
		end)
		if ok and nh then
			H, PH = nh, nh
			ctx.H = nh
			main.Size = UDim2.fromOffset(W, nh)
			ctx.fit()
			return nh
		end
		return DP.IsPhone and PH or H
	end
	DP.onChange(function() ctx.fit() task.delay(0.2, function() pcall(ctx.recentre) end) end)
	pcall(function()
		local cam = workspace.CurrentCamera
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() if gui.Enabled then task.defer(ctx.fit) end end) end
	end)

	-- ===== open / close =====
	local PanelHud = ReplicatedStorage:FindFirstChild("PanelHud") and require(ReplicatedStorage.PanelHud)
	local hudHider = PanelHud and PanelHud.new(gui, { reduced = K.reduced }) or { hide = function() end, show = function() end }
	ctx.hud = hudHider
	local closing = false
	local cascadeToken = 0
	local function dim(on, t)
		local a = on and 0.58 or 1
		if t and t > 0 then tween(dimF, t, { BackgroundTransparency = a }) else dimF.BackgroundTransparency = a end
	end
	function ctx.close()
		if closing or not gui.Enabled then return end
		closing = true
		K.sfx("Click", 0.4)
		cascadeToken += 1
		hudHider:show()
		if K.reduced() then gui.Enabled = false closing = false return end
		tween(popScale, 0.12, { Scale = 0.85 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		dim(false, 0.12)
		task.delay(0.13, function() gui.Enabled = false closing = false end)
	end
	-- cards inside a ScrollingFrame / clip that are on screen pop in 40 ms apart
	function ctx.runCascade(limitY)
		cascadeToken += 1
		local my = cascadeToken
		local n = 0
		for _, c in ipairs(ctx.cascade) do
			local onScreen = c.slot.Visible and c.slot.AbsolutePosition.Y < (limitY or math.huge) and c.slot.AbsolutePosition.X < (DP.Viewport.X + 40)
			if onScreen and n < 16 and not K.reduced() then
				local d = 0.06 + n * 0.025
				n += 1
				c.pop.Visible = false
				c.inScale.Scale = 0.85
				c.pop.Position = UDim2.new(0.5, 0, 0.5, 26)
				task.delay(d, function()
					c.pop.Visible = true
					if my ~= cascadeToken then c.inScale.Scale = 1 c.pop.Position = UDim2.fromScale(0.5, 0.5) return end
					tween(c.inScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
					tween(c.pop, 0.15, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
				end)
			else
				c.pop.Visible = true
				c.inScale.Scale = 1
				c.pop.Position = UDim2.fromScale(0.5, 0.5)
			end
		end
	end
	local function onOpen()
		ctx.fit()
		task.delay(K.reduced() and 0.05 or 0.4, function() pcall(ctx.recentre) end)
		if opts.onOpen then opts.onOpen(ctx) end
		if K.reduced() then
			popScale.Scale = 1
			dim(true)
			ctx.runCascade()
			fx:Stop()
			return
		end
		popScale.Scale = 0.8
		dim(false)
		tween(popScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
		dim(true, 0.12)
		if ctx.iconScale then
			ctx.iconScale.Scale = 0.5
			tween(ctx.iconScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.08)
		end
		task.defer(function() ctx.runCascade(opts.cascadeLimitY and opts.cascadeLimitY(ctx) or nil) end)
		fx:Start()
	end
	backdrop.MouseButton1Click:Connect(ctx.close)
	local function xHover(on)
		tween(closeWrap, on and 0.12 or 0.1, { Rotation = on and 14 or 0 }, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad)
		tween(closeScale, on and 0.12 or 0.1, { Scale = on and 1.08 or 1 }, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad)
	end
	if not isTouchOnly then
		closeBtn.MouseEnter:Connect(function() xHover(true) end)
		closeBtn.MouseLeave:Connect(function() xHover(false) end)
	end
	closeBtn.SelectionGained:Connect(function() xHover(true) end)
	closeBtn.SelectionLost:Connect(function() xHover(false) end)
	closeBtn.MouseButton1Down:Connect(function() tween(closeScale, 0.08, { Scale = 0.9 }) end)
	closeBtn.Activated:Connect(function() xHover(false) ctx.close() end)
	gui:SetAttribute("DP_CloseHook", true)
	-- v950: a panel with a popup inside it (the Roll screen's Stop-on picker) can take console B first: when
	-- opts.onBack(ctx) returns true it closed only its popup and the panel stays open. No onBack = same as before.
	gui:GetAttributeChangedSignal("DP_Close"):Connect(function()
		if opts.onBack then
			local ok, took = pcall(opts.onBack, ctx)
			if ok and took == true then return end
		end
		ctx.close()
	end)
	local function blocked() return opts.lobbyOnly == true and player:GetAttribute("InRound") == true end
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if gui.Enabled then
			if blocked() then
				gui.Enabled = false
				return
			end
			hudHider:hide()
			onOpen()
		else
			hudHider:show()
			closing = false
			fx:Stop()
			cascadeToken += 1
			if opts.onClose then opts.onClose(ctx) end
		end
	end)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if gui.Enabled and blocked() then ctx.close() end end)
	local function bindChar(char)
		local hum = char and char:WaitForChild("Humanoid", 10)
		if hum then hum.Died:Connect(function() if gui.Enabled then ctx.close() end end) end
	end
	if player.Character then task.spawn(bindChar, player.Character) end
	player.CharacterAdded:Connect(function(char)
		if gui.Enabled then gui.Enabled = false end
		task.spawn(bindChar, char)
	end)
	player:GetAttributeChangedSignal("ReducedMotion"):Connect(function()
		if gui.Enabled then if K.reduced() then fx:Stop() else fx:Start() end end
	end)
	-- call once everything is built: opens now if the gui is already enabled
	function ctx.ready()
		ctx.fit()
		if gui.Enabled then
			if blocked() then gui.Enabled = false else hudHider:hide() onOpen() end
		end
	end
	return ctx
end

return K
