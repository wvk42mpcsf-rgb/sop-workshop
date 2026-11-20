-- SettingsView v946 (assistant, Nov 10 2026, SOP Test): the Settings panel, remade from scratch as a finished product.
-- the owner, Nov 9 7:57 PM: "the text for setting is too far right in the top left section and the icon isn't even the setting icon
-- ... the whole settings tab ... is js ugly ... there is barely enough settings, plus most settings don't work especially the afk mode
-- ... just fully make the settings tab a finished product use custom images ... take notes from the icons in the shop gui like 2x luck".
-- LOOK: the game's white panel (SopUI K.panel: white, ink outline, the one-ring X, fit-to-screen), a header with the HUD Settings
--   tile's OWN gear and the title right beside it, a section list on the left (Gameplay / Audio / Graphics / Controls) and roomy white
--   setting cards on the #F3F6FB inner area. Every icon is one custom glossy cartoon icon (navy outline, the Shop pass icons' finish)
--   from ONE icon sheet (ICON_SHEET, ImageRectOffset per icon). Gold #F5B73B accents, navy #1E2A4A text, slate #5A6785 help lines.
--   Pill switches slide with a squash, sliders drag with a gold fill, pickers slide a gold highlight. Pop-in open.
--   Console: every control is selectable with a gold #F5B73B focus ring and a navy inner line; d-pad left/right moves a slider.
-- DATA: the same player attributes as before for the old settings (SettingsController / SoundManager / SOPActionHUD / DeviceLayout /
--   SOPPerfGuard apply them, SettingsController saves them through SettingsUpdate -> DataManager). AFK and the new settings go to the
--   server through RS.SOPSettingsSet (SOPSettingsServer saves them in SOPSettings_v1; AFKWanted keeps the player out of rounds).
-- ROLLBACK: place version v945 has the previous SettingsView (v841) source.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local holder = gui:FindFirstChild("Holder")
if holder then
	holder.Visible = false -- the old panel's tree stays (SettingsController binds to it); it is never shown
	for _, d in ipairs(holder:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
			local nonAscii = false
			for _, cp in utf8.codes(d.Text) do if cp > 127 then nonAscii = true break end end
			if nonAscii then d.Text = "" end
		end
	end
end
local setRemote = RS:WaitForChild("SOPSettingsSet", 10)
-- LAG PASS 3 (assistant, Nov 10 2026, the owner: "SUPER SUPER laggy ... change stuff visually so it looks the same visually yet takes up
-- less lag"): this panel used to build all of its objects the moment a player joined, for a panel most players open later or never.
-- Now it is built the first time it is opened (whatever opens it sets Enabled, as before), then opens exactly as before (ctx.ready()
-- runs the normal open; a controller's selection lands inside it). What it did at join for the rest of the game still runs at join
-- (the old Holder panel is still hidden and cleaned at join; every setting lives in player attributes, read when the panel is built).
-- SWITCH: ReplicatedStorage.SOPLazyMenus (BoolValue, default true). false = built at join as before.
local lazyOpen = false
do
	local f = RS:FindFirstChild("SOPLazyMenus")
	if f and f:IsA("BoolValue") and f.Value == true then
		gui.Enabled = false -- (as before: closed until something opens it)
		-- built, a panel is never switched off by another open panel (PanelHud); the same holds before it is built
		pcall(function() gui:SetAttribute("PanelHudKeep", true) end)
		local sig = gui:GetPropertyChangedSignal("Enabled")
		while not gui.Enabled do
			sig:Wait()
			if not gui.Enabled then task.wait() end -- (a test emulator whose Wait returns at once still yields here)
		end
		lazyOpen = true
	end
end
gui.Enabled = false -- (lazy: closed while it builds; it opens the normal way at the end of this script)

local hex, WHITE = K.hex, K.WHITE
local frame, corner, img, new, tween = K.frame, K.corner, K.img, K.new, K.tween
local FONT = K.FONT

-- ===== icons =====
local HUD_GEAR = "rbxassetid://99048006767034" -- the HUD Settings tile's own gear (HudSkin)
local ICON_SHEET = "rbxassetid://109779688296860" -- one 1020x1020 sheet, 5 x 5 cells of 204 px
local CELL = 204
local SHEET_INDEX = { gear = 0, speaker = 1, monitor = 2, controller = 3, moon = 4, camera = 5, gauge = 6, chat = 7, chats = 8, music = 9, bell = 10, cursor = 11, wave = 12, bolt = 13, sun = 14, sparkle = 15, eyeoff = 16, feather = 17, hotbar = 18, phone = 19, padlock = 20 }
local OLD = { -- the previous icons, used only if the sheet is missing
	gear = "rbxassetid://114627573158362", speaker = "rbxassetid://124739034029496", music = "rbxassetid://138299052046198",
	bell = "rbxassetid://122297289894991", monitor = "rbxassetid://73172175115230", controller = "rbxassetid://90257004801211",
	moon = "rbxassetid://137890116920389", camera = "rbxassetid://122922754035068", bolt = "rbxassetid://73172175115230",
	sun = "rbxassetid://72676336828434", gauge = "rbxassetid://80031726661097", chat = "rbxassetid://129627296048030",
	chats = "rbxassetid://129627296048030", phone = "rbxassetid://90257004801211", sparkle = "rbxassetid://99065666106233",
	wave = "rbxassetid://124739034029496", padlock = "rbxassetid://73745952581785", hotbar = "rbxassetid://108889973791888",
	cursor = "rbxassetid://130526356070677", eyeoff = "rbxassetid://80462935077276", feather = "rbxassetid://97326325430723",
}
-- v947: two existing game icons reused for the new rows (no upload): the Shop basket (ShopConfig Art.basket) and the HUD's
-- Daily "31" (HudSkin V53_TOP)
local EXTRA = { shopbasket = "rbxassetid://128243723889060", daily31 = "rbxassetid://124958364850954",
	-- v96x: three more of the game's own approved icons (SOPIcons hud_ko / ui_eye / fx_burst / ui_group), no upload
	x_ko = "rbxassetid://111506393557292", x_eye = "rbxassetid://123421863676139", x_burst = "rbxassetid://122297289894991", x_group = "rbxassetid://96989933570121" }
local function setIcon(il, key)
	local i = SHEET_INDEX[key]
	if EXTRA[key] then
		il.Image = EXTRA[key]
		il.ImageRectOffset = Vector2.zero
		il.ImageRectSize = Vector2.zero
		il.ScaleType = Enum.ScaleType.Fit
	elseif ICON_SHEET ~= "" and i then
		il.Image = ICON_SHEET
		il.ImageRectOffset = Vector2.new((i % 5) * CELL, math.floor(i / 5) * CELL)
		il.ImageRectSize = Vector2.new(CELL, CELL)
	else
		il.Image = OLD[key] or ""
		il.ImageRectOffset = Vector2.zero
		il.ImageRectSize = Vector2.zero
	end
end

-- ===== colours =====
local C = {
	navy = hex("1E2A4A"), slate = hex("5A6785"), faint = hex("9AA6BF"), line = hex("E3E8F0"), area = hex("F3F6FB"), white = WHITE,
	gold = hex("F5B73B"), goldL = hex("FFD67A"), goldD = hex("D9921A"), ink = hex("040D29"), off = hex("DCE2EC"), offD = hex("C9D2E0"),
}
local function lerp(a, b, t) return a:Lerp(b, t) end
local function stroke(p, t, col, tr)
	local s = new("UIStroke", { Thickness = t, Color = col or C.line, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
	if tr then s.Transparency = tr end
	return s
end
local function grad(o, a, b, rot) return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new(a, b) }, o) end
local function text(parent, p)
	return new("TextLabel", { Name = p.name or "Text", BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size or 22,
		TextColor3 = p.color or C.navy, Size = p.sizeU or UDim2.fromOffset(p.w or 100, p.h or 30), Position = p.pos or UDim2.fromOffset(p.x or 0, p.y or 0),
		AnchorPoint = p.anchor or Vector2.zero, TextXAlignment = p.alignX or Enum.TextXAlignment.Left, TextYAlignment = p.alignY or Enum.TextYAlignment.Center,
		TextWrapped = p.wrap or false, TextTruncate = p.trunc and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None, ZIndex = p.z or 10 }, parent)
end
local function btn(parent, name, z)
	local b = new("TextButton", { Name = name, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = z or 40, Selectable = true }, parent)
	return b
end
-- console focus: a gold ring with a navy inner line, on every selectable control
local function focusRing(b, r)
	local ring = new("Frame", { Name = "SOPFocus", BackgroundTransparency = 1, Size = UDim2.new(1, 12, 1, 12), Position = UDim2.fromOffset(-6, -6) })
	new("UICorner", { CornerRadius = UDim.new(0, (r or 18) + 6) }, ring)
	new("UIStroke", { Thickness = 4, Color = C.gold, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
	local inner = new("Frame", { Name = "Inner", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4) }, ring)
	new("UICorner", { CornerRadius = UDim.new(0, (r or 18) + 2) }, inner)
	new("UIStroke", { Thickness = 1.5, Color = C.navy, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inner)
	b.SelectionImageObject = ring
end
local function reduced() return K.reduced() end
local function tw(o, t, props, style, dir)
	if reduced() then for k, v in pairs(props) do o[k] = v end return end
	tween(o, t, props, style or Enum.EasingStyle.Quint, dir)
end
local TOUCH = UIS.TouchEnabled
local CONSOLE = DP.IsConsole == true
local PHONE = DP.IsPhone == true

-- ===== panel =====
local W, H = (PHONE and 940 or 1040), (PHONE and 400 or 640) -- Nov 10 GUI part 2: phones 940 wide (was 1040) so the panel draws ~10 % bigger
local IW, IH = W - 10, H - 10
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "", OV = { L = 14, R = 14, T = 20, B = 10 }, displayOrder = math.max(gui.DisplayOrder, 192), name = "SettingsMain" })
local panel, pop = ctx.panel, ctx.pop
local Z = 6

-- header: the HUD gear + "Settings" right beside it (one line, left-aligned, same baseline as the icon's centre)
local HDR = PHONE and 84 or 100
local gearWrap = frame(panel, { Name = "HeaderIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28 + 31, HDR / 2 + 2), Size = UDim2.fromOffset(62, 62), ZIndex = Z + 2 })
local gearDrop = img(gearWrap, HUD_GEAR, { Name = "Drop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 3), ImageColor3 = C.ink, ImageTransparency = 0.8, ZIndex = Z + 2 })
local gear = img(gearWrap, HUD_GEAR, { Name = "Gear", Size = UDim2.fromScale(1, 1), ZIndex = Z + 3 })
local titleX = 28 + 62 + 14
local title = text(panel, { name = "HeaderTitle", text = "Settings", x = titleX, y = HDR / 2 - 26, w = 420, h = 40, size = 40, color = C.navy, z = Z + 3 })
local sub = text(panel, { name = "Subtitle", text = "Make the game feel just right", x = titleX + 1, y = HDR / 2 + 14, w = 420, h = 22, size = 18, color = C.slate, z = Z + 3 })
local hair = frame(panel, { Name = "HeaderLine", Position = UDim2.fromOffset(24, HDR), Size = UDim2.new(1, -48, 0, 3), BackgroundColor3 = C.gold, ZIndex = Z + 1 })
corner(hair, 2)
new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1) }) }, hair)
-- Nov 10 GUI part 2: the navy round X of the white panels (Daily / How to Play / Index) in place of the Shop's red ink X.
-- Same close path (ctx.close); console B and the backdrop tap still close through SopUI as before.
do
	local okWK, WK = pcall(function() return require(RS:WaitForChild("SOPWhiteKit", 5)) end)
	local oldX = pop:FindFirstChild("CloseX")
	if okWK and WK and WK.closeX and oldX then
		oldX.Visible = false
		WK.closeX(panel, IW - 46, HDR / 2, Z + 6, function() ctx.close() end, 54)
		-- and the white panels' thin light edge + soft shadow (was the Shop's 5 px ink outline + hard drop)
		for _, c in ipairs(panel:GetChildren()) do if c:IsA("UIStroke") then c.Thickness = 2 c.Color = WK.C.line end end
		local dpp = pop:FindFirstChild("PanelDrop")
		if dpp then dpp.BackgroundColor3 = WK.C.navy dpp.BackgroundTransparency = 0.88 end
	end
end

-- left: the sections
local SECTIONS = {
	{ key = "Gameplay", label = "Gameplay", icon = "gear", col = hex("F5B73B"), sub = PHONE and "AFK, kill cam" or "AFK, kill cam, chat" },
	{ key = "Audio", label = "Audio", icon = "speaker", col = hex("3D8BFF"), sub = PHONE and "Volume, sounds" or "Volume and sounds" }, -- bug hunt 2: shorter on phones so the 18 px sub fits
	{ key = "Graphics", label = "Graphics", icon = "monitor", col = hex("A259FF"), sub = "Quality, effects" },
	{ key = "Controls", label = "Controls", icon = "controller", col = hex("FF8A3D"), sub = PHONE and "UI size, buttons" or (TOUCH and "UI size, buttons, hotbar" or "UI size, hotbar") },
}
local TOP = HDR + 16
local TABW = PHONE and 232 or 262
local tabArea = frame(panel, { Name = "Sections", Position = UDim2.fromOffset(16, TOP), Size = UDim2.fromOffset(TABW, IH - TOP - 16), BackgroundColor3 = C.area, ZIndex = Z })
corner(tabArea, 24)
local TABH = PHONE and 56 or 80
local TABGAP = PHONE and 6 or 12
local tabs = {}
-- the selected-tab card (one white card that slides between tabs)
local sel = frame(tabArea, { Name = "Selected", Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, TABH), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
corner(sel, 20)
local selSt = stroke(sel, 3, C.gold)
local selShadow = frame(tabArea, { Name = "SelectedShadow", Position = UDim2.fromOffset(10, 14), Size = UDim2.new(1, -20, 0, TABH), BackgroundColor3 = C.navy, BackgroundTransparency = 0.9, ZIndex = Z })
corner(selShadow, 20)
local selBar = frame(sel, { Name = "Accent", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.new(0, 6, 0.56, 0), BackgroundColor3 = C.gold, ZIndex = Z + 2 })
corner(selBar, 3)
for i, s in ipairs(SECTIONS) do
	local y = 10 + (i - 1) * (TABH + TABGAP)
	local t = frame(tabArea, { Name = "Tab_" .. s.key, Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -20, 0, TABH), ZIndex = Z + 3 })
	local isz = PHONE and 42 or 54
	local ic = img(t, "", { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 22, 0.5, 0), Size = UDim2.fromOffset(isz, isz), ZIndex = Z + 4 })
	setIcon(ic, s.icon)
	local isc = new("UIScale", { Scale = 1 }, ic)
	local lx = 22 + isz + 12
	local l = text(t, { name = "Label", text = s.label, x = lx, y = PHONE and 4 or 12, w = TABW - 20 - lx - 8, h = 28, size = PHONE and 22 or 25, color = C.slate, z = Z + 4 })
	local d = text(t, { name = "Sub", text = s.sub, x = lx + 1, y = PHONE and 30 or 42, w = TABW - 20 - lx - 8, h = 18, size = PHONE and 18 or 15, color = C.faint, z = Z + 4, trunc = true }) -- bug hunt 2: phones 18 (was 16: 11.2 px on iPhone 15)
	local b = btn(t, "Button", Z + 6)
	focusRing(b, 20)
	tabs[i] = { f = t, y = y, icon = ic, isc = isc, label = l, sub = d, b = b }
end

-- right: the rows
local RX = 16 + TABW + 14
local RW = IW - RX - 16
local rowsArea = frame(panel, { Name = "RowsArea", Position = UDim2.fromOffset(RX, TOP), Size = UDim2.fromOffset(RW, IH - TOP - 16), BackgroundColor3 = C.area, ClipsDescendants = true, ZIndex = Z })
corner(rowsArea, 24)
local ROWH = PHONE and 84 or 88
local pages = {}
for i, s in ipairs(SECTIONS) do
	local sf = new("ScrollingFrame", { Name = "Page_" .. s.key, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 6, ScrollBarImageColor3 = C.offD, ScrollBarImageTransparency = 0.2, Visible = i == 1, ZIndex = Z + 1,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, Selectable = false }, rowsArea)
	new("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 20) }, sf)
	new("UIListLayout", { Padding = UDim.new(0, PHONE and 10 or 12), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
	pages[i] = { f = sf, s = s, n = 0, rows = {} }
end

local paints = {}
local function send(k, v)
	player:SetAttribute(k, v) -- shows at once; the server sends the saved value back
	if setRemote then setRemote:FireServer(k, v) end
end
local function click() K.sfx("Click", 0.5) end

-- one setting card: icon tile, name, help line; the control sits on the right (controlW wide)
local function card(page, label, help, iconKey, controlW)
	page.n += 1
	local s = page.s
	local r = frame(page.f, { Name = "Row_" .. label:gsub("%W", ""), LayoutOrder = page.n, Size = UDim2.new(1, 0, 0, ROWH), ZIndex = Z + 2 })
	local inF = frame(r, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = Z + 2 })
	local sh = frame(inF, { Name = "Shadow", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.93, ZIndex = Z + 2 })
	corner(sh, 20)
	local face = frame(inF, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 3 })
	corner(face, 20)
	local faceSt = stroke(face, 1.5, C.line)
	local tsz = ROWH - 22
	local tile = frame(face, { Name = "IconTile", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(tsz, tsz), BackgroundColor3 = lerp(s.col, WHITE, 0.86), ZIndex = Z + 4 })
	corner(tile, 16)
	local ic = img(tile, "", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), ZIndex = Z + 5 })
	setIcon(ic, iconKey)
	local isc = new("UIScale", { Scale = 1 }, ic)
	local lx = 12 + tsz + 14
	local tw_ = RW - 34 - lx - controlW - 26
	local l = text(face, { name = "Label", text = label, x = lx, y = PHONE and 12 or 14, w = tw_, h = 30, size = 24, color = C.navy, z = Z + 5 })
	local h = text(face, { name = "Help", text = help, x = lx + 1, y = PHONE and 42 or 46, w = tw_, h = 30, size = PHONE and 18 or 15, color = C.slate, z = Z + 5, wrap = true, alignY = Enum.TextYAlignment.Top })
	local ctl = frame(face, { Name = "Control", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(controlW, ROWH - 20), ZIndex = Z + 5 })
	local o = { row = r, inF = inF, face = face, faceSt = faceSt, icon = ic, isc = isc, ctl = ctl, s = s }
	table.insert(page.rows, o)
	function o.bump()
		if reduced() then return end
		isc.Scale = 0.78 tween(isc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	function o.hover(on)
		tw(faceSt, 0.15, { Color = on and lerp(s.col, WHITE, 0.35) or C.line, Thickness = on and 2.5 or 1.5 }, Enum.EasingStyle.Quad)
	end
	return o
end

-- pill switch
local function switchRow(page, label, help, iconKey, get, set, watch)
	local TWd, THd = 92, 46
	local o = card(page, label, help, iconKey, TWd + 64)
	local word = text(o.ctl, { name = "State", text = "", anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -TWd - 12, 0.5, 0), w = 54, h = 26, size = 18, color = C.faint, z = Z + 6, alignX = Enum.TextXAlignment.Right })
	local tr = frame(o.ctl, { Name = "Switch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(TWd, THd), BackgroundColor3 = C.off, ZIndex = Z + 6 })
	corner(tr, THd / 2)
	local trSt = stroke(tr, 2, C.offD)
	local fill = frame(tr, { Name = "OnFill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = Z + 6 })
	corner(fill, THd / 2)
	grad(fill, C.goldL, C.gold)
	local ks = THd - 10
	local function kpos(on) return on and UDim2.new(1, -5 - ks / 2, 0.5, 0) or UDim2.new(0, 5 + ks / 2, 0.5, 0) end
	local ksh = frame(tr, { Name = "KnobShadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = kpos(false) + UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(ks, ks), BackgroundColor3 = C.ink, BackgroundTransparency = 0.8, ZIndex = Z + 7 })
	corner(ksh, ks / 2)
	local knob = frame(tr, { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = kpos(false), Size = UDim2.fromOffset(ks, ks), BackgroundColor3 = WHITE, ZIndex = Z + 8 })
	corner(knob, ks / 2)
	grad(knob, WHITE, hex("EEF2F8"))
	local last
	local function paint(anim)
		local on = get() == true
		word.Text = on and "On" or "Off"
		word.TextColor3 = on and C.goldD or C.faint
		local p = kpos(on)
		if anim and last ~= nil and last ~= on and not reduced() then
			tween(knob, 0.26, { Position = p }, Enum.EasingStyle.Back)
			tween(ksh, 0.26, { Position = p + UDim2.fromOffset(0, 2) }, Enum.EasingStyle.Back)
			tween(fill, 0.18, { BackgroundTransparency = on and 0 or 1 }, Enum.EasingStyle.Quad)
			tween(trSt, 0.18, { Color = on and C.goldD or C.offD }, Enum.EasingStyle.Quad)
			knob.Size = UDim2.fromOffset(ks + 12, ks - 4)
			tween(knob, 0.3, { Size = UDim2.fromOffset(ks, ks) }, Enum.EasingStyle.Back)
			o.bump()
		else
			knob.Position = p ksh.Position = p + UDim2.fromOffset(0, 2)
			fill.BackgroundTransparency = on and 0 or 1
			trSt.Color = on and C.goldD or C.offD
		end
		last = on
	end
	local b = btn(o.face, "Toggle", Z + 12)
	focusRing(b, 20)
	b.Activated:Connect(function() click() set(not (get() == true)) end)
	b.MouseEnter:Connect(function() o.hover(true) end)
	b.MouseLeave:Connect(function() o.hover(false) end)
	b.SelectionGained:Connect(function() o.hover(true) end)
	b.SelectionLost:Connect(function() o.hover(false) end)
	for _, a in ipairs(watch) do player:GetAttributeChangedSignal(a):Connect(function() paint(true) end) end
	paint(false)
	table.insert(paints, function() paint(false) end)
	o.btn = b
	return o
end
local function attrSwitch(page, label, help, iconKey, attr, default, invert)
	return switchRow(page, label, help, iconKey, function()
		local v = player:GetAttribute(attr)
		if v == nil then v = default end
		v = v == true
		if invert then return not v end
		return v
	end, function(want)
		local v = want
		if invert then v = not v end
		player:SetAttribute(attr, v)
	end, { attr })
end
local function serverSwitch(page, label, help, iconKey, attr, default, invert)
	return switchRow(page, label, help, iconKey, function()
		local v = player:GetAttribute(attr)
		if v == nil then v = default end
		v = v == true
		if invert then return not v end
		return v
	end, function(want)
		local v = want
		if invert then v = not v end
		send(attr, v)
	end, { attr })
end

-- slider (0..1 attribute), shows a percent
local function sliderRow(page, label, help, iconKey, attr)
	local SW = PHONE and 220 or 270
	local o = card(page, label, help, iconKey, SW + 78)
	local val = text(o.ctl, { name = "Value", text = "", anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, 0, 0.5, 0), w = 64, h = 30, size = 20, color = C.navy, z = Z + 6, alignX = Enum.TextXAlignment.Right })
	local trk = frame(o.ctl, { Name = "Track", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(SW, 14), BackgroundColor3 = C.off, ZIndex = Z + 6 })
	corner(trk, 7)
	local fillF = frame(trk, { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 7 })
	corner(fillF, 7)
	grad(fillF, C.goldL, C.gold, 0)
	local KS = 34
	local kn = frame(trk, { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(KS, KS), BackgroundColor3 = WHITE, ZIndex = Z + 9 })
	corner(kn, KS / 2)
	stroke(kn, 3, C.gold)
	local ksc = new("UIScale", { Scale = 1 }, kn)
	local knsh = frame(trk, { Name = "KnobShadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 2), Size = UDim2.fromOffset(KS, KS), BackgroundColor3 = C.ink, BackgroundTransparency = 0.82, ZIndex = Z + 8 })
	corner(knsh, KS / 2)
	local function get() local v = player:GetAttribute(attr) if type(v) ~= "number" then v = 1 end return math.clamp(v, 0, 1) end
	local function paint()
		local v = get()
		fillF.Size = UDim2.new(v, 0, 1, 0)
		fillF.Visible = v > 0.005
		kn.Position = UDim2.fromScale(v, 0.5)
		knsh.Position = UDim2.new(v, 0, 0.5, 2)
		val.Text = (v <= 0.005) and "Off" or (tostring(math.floor(v * 100 + 0.5)) .. "%")
		val.TextColor3 = (v <= 0.005) and C.faint or C.navy
	end
	local function setV(v)
		v = math.clamp(math.floor(v * 20 + 0.5) / 20, 0, 1) -- 5 % steps
		if math.abs(v - get()) > 0.001 then player:SetAttribute(attr, v) end
	end
	local hitF = frame(o.ctl, { Name = "Grab", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -14, 0.5, 0), Size = UDim2.fromOffset(SW + 28, 56), ZIndex = Z + 11 })
	local b = btn(hitF, "Slider", Z + 12)
	focusRing(b, 26)
	local dragging = false
	local function fromX(x)
		local a, w = trk.AbsolutePosition.X, trk.AbsoluteSize.X
		if w > 1 then setV((x - a) / w) end
	end
	b.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			page.f.ScrollingEnabled = false
			fromX(io.Position.X)
			if not reduced() then tween(ksc, 0.12, { Scale = 1.22 }, Enum.EasingStyle.Back) end
		end
	end)
	UIS.InputChanged:Connect(function(io)
		if dragging and (io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch) then fromX(io.Position.X) end
	end)
	UIS.InputEnded:Connect(function(io)
		if dragging and (io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			page.f.ScrollingEnabled = true
			tw(ksc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
			click()
		end
	end)
	-- console: d-pad / stick left-right moves the slider while it has focus (selection stays on it)
	b.NextSelectionLeft = b
	b.NextSelectionRight = b
	UIS.InputBegan:Connect(function(io)
		if GuiService.SelectedObject ~= b then return end
		local k = io.KeyCode
		if k == Enum.KeyCode.DPadLeft or k == Enum.KeyCode.Left then setV(get() - 0.1) click()
		elseif k == Enum.KeyCode.DPadRight or k == Enum.KeyCode.Right then setV(get() + 0.1) click() end
	end)
	b.MouseEnter:Connect(function() o.hover(true) end)
	b.MouseLeave:Connect(function() o.hover(false) end)
	b.SelectionGained:Connect(function() o.hover(true) end)
	b.SelectionLost:Connect(function() o.hover(false) end)
	player:GetAttributeChangedSignal(attr):Connect(paint)
	paint()
	table.insert(paints, paint)
	o.btn = b
	return o
end

-- picker (2-3 choices) with a sliding gold highlight
local function pickRow(page, label, help, iconKey, choices, get, set, watch)
	local CW = PHONE and 84 or 96
	local PW = CW * #choices + 8
	local o = card(page, label, help, iconKey, PW)
	local box = frame(o.ctl, { Name = "Picker", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(PW, 46), BackgroundColor3 = C.area, ZIndex = Z + 6 })
	corner(box, 23)
	stroke(box, 1.5, C.line)
	local hl = frame(box, { Name = "Highlight", Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(CW, 38), BackgroundColor3 = WHITE, ZIndex = Z + 7 })
	corner(hl, 19)
	grad(hl, C.goldL, C.gold)
	stroke(hl, 1.5, C.goldD)
	local labels, buttons = {}, {}
	for i, ch in ipairs(choices) do
		local cell = frame(box, { Name = "Choice_" .. ch, Position = UDim2.fromOffset(4 + (i - 1) * CW, 4), Size = UDim2.fromOffset(CW, 38), ZIndex = Z + 8 })
		labels[i] = text(cell, { name = "Label", text = ch, sizeU = UDim2.fromScale(1, 1), size = 18, color = C.slate, z = Z + 9, alignX = Enum.TextXAlignment.Center }) -- bug hunt 2: phones 18 too (was 17)
		local b = btn(cell, "Pick", Z + 12)
		focusRing(b, 19)
		b.Activated:Connect(function() if get() ~= ch then click() set(ch) end end)
		b.MouseEnter:Connect(function() o.hover(true) end)
		b.MouseLeave:Connect(function() o.hover(false) end)
		b.SelectionGained:Connect(function() o.hover(true) end)
		b.SelectionLost:Connect(function() o.hover(false) end)
		buttons[i] = b
	end
	local last
	local function paint(anim)
		local cur = get()
		local idx = 1
		for i, ch in ipairs(choices) do if ch == cur then idx = i end end
		local p = UDim2.fromOffset(4 + (idx - 1) * CW, 4)
		if anim and last and last ~= idx and not reduced() then
			tween(hl, 0.24, { Position = p }, Enum.EasingStyle.Back)
			o.bump()
		else hl.Position = p end
		for i, l in ipairs(labels) do l.TextColor3 = (i == idx) and C.navy or C.slate end
		last = idx
	end
	for _, a in ipairs(watch) do player:GetAttributeChangedSignal(a):Connect(function() paint(true) end) end
	paint(false)
	table.insert(paints, function() paint(false) end)
	o.btn = buttons[1]
	return o
end
local function attrPick(page, label, help, iconKey, attr, choices, default)
	return pickRow(page, label, help, iconKey, choices, function()
		local v = player:GetAttribute(attr)
		if type(v) ~= "string" then v = default end
		return v
	end, function(v) player:SetAttribute(attr, v) end, { attr })
end

-- ===== the settings =====
local PG = {}
for i, s in ipairs(SECTIONS) do PG[s.key] = pages[i] end
-- Gameplay
serverSwitch(PG.Gameplay, "AFK Mode", "Sit out rounds and chill in the lobby. Stays on when you rejoin.", "moon", "AFKWanted", false)
attrSwitch(PG.Gameplay, "Camera Shake", "Shake the camera on hits, rumbles and big moments.", "camera", "CameraShake", true)
-- v96x (GUI helper, Nov 10): Kill Cam / Kill Feed / Bot Chat (saved in SOPSettings_v1 by SOPSettingsServer)
serverSwitch(PG.Gameplay, "Kill Cam", "When you get knocked off, the camera shows who did it.", "x_eye", "ShowKillCam", true)
serverSwitch(PG.Gameplay, "Kill Feed", "The small knock-off list in the top right.", "x_ko", "ShowKillFeed", true)
attrSwitch(PG.Gameplay, "Show FPS & Ping", "A small frame-rate and ping counter, top right.", "gauge", "ShowStats", false)
attrSwitch(PG.Gameplay, "Chat Window", "Show the chat window on your screen.", "chat", "DisableGlobalMessages", false, true)
serverSwitch(PG.Gameplay, "Chat Bubbles", "Speech bubbles over players' heads.", "chats", "BubbleChat", true)
serverSwitch(PG.Gameplay, "Bot Chat", "Show what the bots type in chat.", "x_group", "ShowBotChat", true)
-- v947
serverSwitch(PG.Gameplay, "Confirm Before Buying", "A quick check before any Robux buy in the Shop.", "shopbasket", "ConfirmBuy", true)
serverSwitch(PG.Gameplay, "Auto-Claim Daily", "Grab your daily reward the moment it's ready.", "daily31", "AutoClaimDaily", false)
-- Audio
sliderRow(PG.Audio, "Master Volume", "Every sound in the game.", "speaker", "GameVolume")
sliderRow(PG.Audio, "Music", "Lobby, round and victory music.", "music", "MusicVolume")
sliderRow(PG.Audio, "Effects", "Hits, items, splashes and blessings.", "bell", "SFXVolume")
sliderRow(PG.Audio, "Menu Sounds", "Clicks, pops and menu sounds.", "cursor", "UIVolume")
serverSwitch(PG.Audio, "Ocean Sounds", "Waves and wind around the map.", "wave", "AmbienceMuted", false, true)
-- Graphics
attrSwitch(PG.Graphics, "Low Detail Mode", "Turns off shadows and effects for a smoother game.", "bolt", "LowDetailMode", false)
attrSwitch(PG.Graphics, "Shadows", "Shadows from the sun on players and the map.", "sun", "Shadows", true)
pickRow(PG.Graphics, "Particles", "Sparkles, auras, smoke and trails.", "sparkle", { "Off", "Low", "High" }, function()
	if player:GetAttribute("DisableVisualEffects") == true then return "Off" end
	return player:GetAttribute("ParticleQuality") == "Low" and "Low" or "High"
end, function(v)
	if v == "Off" then
		player:SetAttribute("DisableVisualEffects", true)
	else
		player:SetAttribute("ParticleQuality", v)
		player:SetAttribute("DisableVisualEffects", false)
	end
end, { "DisableVisualEffects", "ParticleQuality" })
serverSwitch(PG.Graphics, "Screen Flash", "White flashes and coloured screen edges on hits and big moments.", "x_burst", "ScreenFlash", true) -- v96x
serverSwitch(PG.Graphics, "Hide Others' Effects", "Hide trails and auras on other players. Yours stay.", "eyeoff", "HideOthersFX", false)
attrSwitch(PG.Graphics, "Reduced Motion", "No camera kicks or zooms, calmer menus and effects.", "feather", "ReducedMotion", false)
-- Controls (touch-only rows show only on touch screens)
-- v947: UI Size scales the HUD and the menus (x0.85 / x1 / x1.15 on top of the phone / console scaling), saved in SOPSettings_v1
pickRow(PG.Controls, "UI Size", "Size of the buttons and menus.", "monitor", { "Small", "Normal", "Large" }, function()
	local v = player:GetAttribute("UISize")
	if v ~= "Small" and v ~= "Large" then v = "Normal" end
	return v
end, function(v) send("UISize", v) end, { "UISize" })
attrPick(PG.Controls, "Hotbar Size", "The size of your item hotbar.", "hotbar", "HotbarSize", { "Small", "Normal", "Big" }, "Normal")
if TOUCH then
	attrPick(PG.Controls, "Button Size", "The size of the jump, item and blessing buttons.", "phone", "ButtonSize", { "Small", "Normal", "Big" }, "Normal")
	attrSwitch(PG.Controls, "Shift Lock Button", "Show the shift lock button on screen.", "padlock", "ShiftLockButton", true)
end

-- console: tabs go down the left column, right moves into the rows
for i, t in ipairs(tabs) do
	if tabs[i - 1] then t.b.NextSelectionUp = tabs[i - 1].b end
	if tabs[i + 1] then t.b.NextSelectionDown = tabs[i + 1].b end
end

-- ===== section switching =====
local current = 1
local function selectTab(i, anim)
	local prev = current
	current = i
	local s = SECTIONS[i]
	anim = anim and not reduced()
	local p = UDim2.fromOffset(10, tabs[i].y)
	if anim then
		tween(sel, 0.28, { Position = p }, Enum.EasingStyle.Back)
		tween(selShadow, 0.28, { Position = p + UDim2.fromOffset(0, 4) }, Enum.EasingStyle.Back)
	else
		sel.Position = p selShadow.Position = p + UDim2.fromOffset(0, 4)
	end
	selSt.Color = C.gold
	selBar.BackgroundColor3 = s.col
	for k2, t in ipairs(tabs) do
		local on = k2 == i
		t.label.TextColor3 = on and C.navy or C.slate
		t.sub.TextColor3 = on and C.slate or C.faint
		t.icon.ImageTransparency = on and 0 or 0.25
		if on and anim then t.isc.Scale = 0.75 tween(t.isc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back) end
		local first = pages[k2].rows[1]
		if first and first.btn then t.b.NextSelectionRight = first.btn end
	end
	for k2, pg in ipairs(pages) do pg.f.Visible = k2 == i end
	pages[i].f.CanvasPosition = Vector2.new(0, 0)
	for _, r in ipairs(pages[i].rows) do if r.btn then r.btn.NextSelectionLeft = r.btn.NextSelectionLeft == r.btn and r.btn or tabs[i].b end end
	if anim then
		local dir = (i >= prev) and 1 or -1
		for n2, r in ipairs(pages[i].rows) do
			r.inF.Position = UDim2.new(0.5, 0, 0.5, 26 * dir)
			r.inF.Size = UDim2.fromScale(0.97, 0.97)
			task.delay(0.035 * (n2 - 1), function()
				tween(r.inF, 0.26, { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
			end)
		end
	end
end
for i, t in ipairs(tabs) do
	if not (TOUCH and not UIS.MouseEnabled) then
		t.b.MouseEnter:Connect(function() if current ~= i then tween(t.isc, 0.12, { Scale = 1.08 }, Enum.EasingStyle.Back) end end)
		t.b.MouseLeave:Connect(function() tween(t.isc, 0.12, { Scale = 1 }) end)
	end
	t.b.Activated:Connect(function()
		if current ~= i then click() selectTab(i, true) end
	end)
	t.b.SelectionGained:Connect(function() if CONSOLE and current ~= i then selectTab(i, true) end end)
end

-- ===== open / close =====
ctx.opts.onOpen = function()
	if holder then holder.Visible = false end
	for _, pnt in ipairs(paints) do pnt() end
	selectTab(current, false)
	if CONSOLE or GuiService.SelectedObject ~= nil then pcall(function() GuiService.SelectedObject = tabs[current].b end) end
	if reduced() then return end
	task.defer(function()
		ctx.popScale.Scale = 0.82
		tween(ctx.popScale, 0.34, { Scale = 1 }, Enum.EasingStyle.Back)
		gear.Rotation = -90
		tween(gear, 0.6, { Rotation = 0 }, Enum.EasingStyle.Back)
		for n2, r in ipairs(pages[current].rows) do
			r.inF.Position = UDim2.new(0.5, 0, 0.5, 22)
			task.delay(0.07 + 0.04 * (n2 - 1), function() tween(r.inF, 0.28, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back) end)
		end
		for n2, t in ipairs(tabs) do
			t.isc.Scale = 0.6
			task.delay(0.05 * n2, function() tween(t.isc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
	end)
end
ctx.opts.onClose = function()
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then pcall(function() GuiService.SelectedObject = nil end) end
end
selectTab(1, false)
ctx.ready()
if lazyOpen then -- LAG PASS 3: built on the first open; now open it the normal way (SopUI's open: pop-in, dim, onOpen, controller selection)
	gui.Enabled = true
	task.defer(function() if gui.Enabled then pcall(function() require(RS:WaitForChild("DeviceProfile")).selectFirst(gui) end) end end)
end
