-- v266 (lane A, Oct 15 2026, the owner: "settings needs more stuff and maybe one more category and more stuff in each category"):
-- 4 sections now. Sound: Game / Music / Effects / UI volume. Graphics: Low Detail, Visual Effects, Shadows, Particles
-- (Low/High), Reduced Motion. Controls (NEW): Button Size, Hotbar Size, Shift Lock Button. Gameplay: Camera Shake (moved
-- from Graphics), Show FPS & Ping, Global Messages, AFK Mode, Trade Requests. Every one is a saved player attribute that
-- SettingsController / SoundManager / SOPActionHUD / DeviceLayout apply. iPad box 900x600 (rows 76 / 16 apart, no scroll);
-- phones keep 880x396 and each page scrolls (rows 50 / 12, inset so the outlines are never clipped).
-- v264 (lane A, Oct 15 2026, panel audit on plain white): phone rows 50 tall / 12 apart (4 Graphics rows ended ~5 px off the box edge).
-- SettingsView v2 (Tab, gui2 lane, Oct 14 2026): FULL redesign of the Settings panel.
-- Look: a white Shop panel with a GEAR-TOOTH edge (ink-outlined teeth all around it) and a big watermark gear slowly
-- turning in the corner. Left: a rail of 3 big section tabs (Sound / Graphics / Gameplay, each its own colour and
-- custom icon); the open tab slides out with a gold ring. Right: that section's rows - white balance-box rows with a
-- coloured icon chip (grey when the setting is off), the name, and the control: a lime/grey switch with a sliding knob,
-- a gold volume slider (tap the speaker chip to mute), or a 3-way All / Friends / None segment for trades.
-- Signature: switching tabs turns the gears (watermark + tab gear clunk 45 deg) and the rows deal in from the right.
-- Phones: the 3 tabs sit across the top, rows below. Reduced Motion: no idle motion, open/close/press only.
-- LOOK-ONLY like v20: SettingsGUI.SettingsController still applies every setting from the same player attributes:
-- LowDetailMode, DisableVisualEffects, CameraShake, ReducedMotion, DisableGlobalMessages, AFKMode (booleans),
-- TradeRequest (All / Friends / None), GameVolume and MusicVolume (0..1; mute keeps __preMute_<attr>).
-- "Visual Effects" and "Global Messages" read ON when DisableVisualEffects / DisableGlobalMessages are false (same data,
-- clearer words). The legacy Holder stays (the controller binds to it) but is hidden. No DataStore code here.
-- ROLLBACK: put the previous SettingsView back (ServerStorage.SOPvNNN_Removed.SettingsView_vNNN) or disable this one.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local holder = gui:FindFirstChild("Holder")
if holder then
	holder.Visible = false
	-- the hidden legacy Holder still carries Roblox emoji glyphs; blank them so none can ever show (controller binds stay)
	for _, d in ipairs(holder:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
			local ok, n = pcall(utf8.len, d.Text)
			local nonAscii = false
			for _, cp in utf8.codes(d.Text) do if cp > 127 then nonAscii = true break end end
			if nonAscii then d.Text = "" end
		end
	end
end
local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local INK = hex("15131F")
local otext, frame, corner, stroke, img, hit, new, ptext, tween = K.otext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new, K.ptext, K.tween
local ICON = {
	set_gear = "rbxassetid://114627573158362",
	set_sound = "rbxassetid://124739034029496",
	set_sound_off = "rbxassetid://102595934077666",
	set_music = "rbxassetid://138299052046198",
	set_lowgfx = "rbxassetid://73172175115230",
	set_fx = "rbxassetid://80462935077276",
	set_shake = "rbxassetid://122922754035068",
	set_motion = "rbxassetid://97326325430723",
	set_chat = "rbxassetid://129627296048030",
	set_afk = "rbxassetid://137890116920389",
	set_trade = "rbxassetid://94953140015886",
	-- v266 (from night/ICON-IDS.json)
	set_sfx = "rbxassetid://122297289894991", set_ui = "rbxassetid://130526356070677", set_shadow = "rbxassetid://72676336828434",
	set_particles = "rbxassetid://99065666106233", set_stats = "rbxassetid://80031726661097", set_buttons = "rbxassetid://90257004801211",
	set_hotbar = "rbxassetid://108889973791888", set_lock = "rbxassetid://73745952581785",
}

local PHONE = DP.IsPhone
local W = PHONE and 880 or 900
local H = PHONE and 396 or 600 -- v266: 600 (was 540) so 5 rows fit with room on wide screens
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "Settings!", icon = ART.ic_settings, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 82, displayOrder = math.max(gui.DisplayOrder, 192) })
local panel = ctx.panel
local IW, IH = W - 10, H - 10

-- looping motion: played while open, parked when closed / reduced motion
local loops = {}
local function loop(obj, prop, from, to, t, style, rev)
	table.insert(loops, { obj = obj, prop = prop, from = from, to = to, t = t, style = style or Enum.EasingStyle.Linear, rev = rev or false })
end
local function stopLoops() for _, l in ipairs(loops) do if l.tw then l.tw:Cancel() l.tw = nil end l.obj[l.prop] = l.from end end
local function startLoops()
	stopLoops()
	if K.reduced() then return end
	for _, l in ipairs(loops) do
		l.obj[l.prop] = l.from
		l.tw = TweenService:Create(l.obj, TweenInfo.new(l.t, l.style, Enum.EasingDirection.InOut, -1, l.rev), { [l.prop] = l.to })
		l.tw:Play()
	end
end

-- ===== signature 1: the gear-tooth edge (teeth behind the panel, half outside it) =====
do
	local teeth = frame(ctx.pop, { Name = "GearTeeth", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	local P, TW_, TH_ = 46, 22, 14
	local function tooth(x, y, w, h)
		local t = frame(teeth, { Name = "Tooth", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE, ZIndex = 2 })
		corner(t, 5) stroke(t, 4)
	end
	for x = 60, W - 60, P do tooth(x, H - 3, TW_, TH_ + 8) end -- bottom
	for y = 70, H - 50, P do tooth(3, y, TH_ + 8, TW_) tooth(W - 3, y, TH_ + 8, TW_) end -- sides
	for x = PHONE and 560 or 600, W - 120, P do tooth(x, 3, TW_, TH_ + 8) end -- top, right of the title, left of the X
end
-- ===== signature 2: the watermark gear =====
local wm = img(panel, ICON.set_gear, { Name = "WatermarkGear", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -40, 1, -30),
	Size = UDim2.fromOffset(PHONE and 220 or 300, PHONE and 220 or 300), ImageColor3 = INK, ImageTransparency = 0.93, ZIndex = 3 })
loop(wm, "Rotation", 0, 360, 60)

-- ===== small kit: white row, icon chip, switch, slider, segment =====
local function whiteBox(parent, x, y, w, h, name, z)
	local slot = frame(parent, { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local inF = frame(slot, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z })
	local d = frame(inF, { Name = "Drop", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.62, ZIndex = z })
	corner(d, 14)
	local f = frame(inF, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1 })
	corner(f, 14)
	local st = stroke(f, 4)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("F3F5FA")) }, f)
	return slot, f, inF, st
end
local function iconChip(parent, x, y, s, icon, pal, z)
	local c = frame(parent, { Name = "IconChip", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s), BackgroundColor3 = WHITE, ZIndex = z })
	corner(c, 14) stroke(c, 3)
	local g = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3(pal), { 0, 0.55, 1 }) }, c)
	K.gloss(c, s, 14, z)
	local i = img(c, icon, { Name = "Glyph", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s * 0.78, s * 0.78), ZIndex = z + 2 })
	return c, g, i
end

local RH = PHONE and 50 or 76 -- v266 wide: 76 (5 rows); v264: phone rows 50 / 12 apart so 4 rows end ~16 px above the box edge (were 56 / 10, ~5 px)
local RG = PHONE and 12 or 16
local rowsByAttr = {}
local paints = {}

local function rowShell(page, i, label, icon, pal)
	local px, pw = page.x, page.w - (page.inset or 0) * 2 - (page.bar or 0)
	local y = page.y0 + (i - 1) * (RH + RG)
	page.rows = math.max(page.rows or 0, i)
	local slot, face, inF, st = whiteBox(page.f, page.inset or 0, y - page.y0 + (page.inset or 0), pw, RH, "Row_" .. label:gsub("%s", ""), 6)
	local cs = RH - (PHONE and 14 or 18)
	local chip, g, glyph = iconChip(face, PHONE and 8 or 10, math.floor((RH - cs) / 2), cs, icon, pal, 8)
	local lx = cs + (PHONE and 18 or 24)
	otext(face, { name = "SettingName", text = label, x = lx, y = 0, w = pw - lx - (PHONE and 170 or 200), h = RH, size = PHONE and 22 or 26, sw = 0, sh = 0, z = 9,
		alignX = Enum.TextXAlignment.Left, color = NAVY })
	return { slot = slot, face = face, inF = inF, chipG = g, glyph = glyph, chip = chip, pal = pal, y = y, stroke = st }
end

-- press squish + gold ring hover on a row
local isTouchOnly = UIS.TouchEnabled and not UIS.MouseEnabled
local function wireRow(r, btn, onClick)
	local sc = new("UIScale", { Scale = 1 }, r.inF)
	if not isTouchOnly then
		btn.MouseEnter:Connect(function() tween(sc, 0.08, { Scale = 1.02 }) tween(r.stroke, 0.08, { Color = hex("FFC21A") }) end)
		btn.MouseLeave:Connect(function() tween(sc, 0.08, { Scale = 1 }) tween(r.stroke, 0.08, { Color = INK }) end)
	end
	btn.SelectionGained:Connect(function() tween(r.stroke, 0.08, { Color = hex("FFC21A") }) end)
	btn.SelectionLost:Connect(function() tween(r.stroke, 0.08, { Color = INK }) end)
	btn.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.96 }) end)
	btn.Activated:Connect(function()
		tween(sc, 0.10, { Scale = 1 }, Enum.EasingStyle.Back)
		K.sfx("Click", 0.5)
		if onClick then onClick() end
	end)
end

local function toggleRow(page, i, label, attr, icon, pal, default, invert)
	local r = rowShell(page, i, label, icon, pal)
	local TWd, THd = PHONE and 80 or 92, PHONE and 36 or 46
	local tr = frame(r.face, { Name = "Switch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(PHONE and 12 or 16), 0.5, 0), Size = UDim2.fromOffset(TWd, THd),
		BackgroundColor3 = WHITE, ZIndex = 9 })
	corner(tr, THd / 2) stroke(tr, 4)
	local g = K.grad(tr, "grey")
	K.gloss(tr, THd, THd / 2, 9)
	local word = ptext(tr, { name = "OnOff", text = "OFF", x = 0, y = 0, w = TWd, h = THd, size = PHONE and 16 or 18, z = 10, color = WHITE })
	stroke(word, 2.5, INK, Enum.ApplyStrokeMode.Contextual)
	local ks = THd - 10
	local knob = frame(tr, { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 5 + ks / 2, 0.5, 0), Size = UDim2.fromOffset(ks, ks), BackgroundColor3 = WHITE, ZIndex = 12 })
	corner(knob, ks / 2) stroke(knob, 3.5)
	local function on()
		local v = player:GetAttribute(attr)
		if v == nil then v = default end
		v = v == true
		if invert then return not v end
		return v
	end
	local function paint(anim)
		local o = on()
		g.Color = K.seq(K.cols3(o and "lime" or "grey"), { 0, 0.55, 1 })
		r.chipG.Color = K.seq(K.cols3(o and r.pal or "grey"), { 0, 0.55, 1 })
		r.glyph.ImageTransparency = o and 0 or 0.35
		word.Text = o and "ON" or "OFF"
		word.Position = UDim2.fromOffset(o and -(ks / 2) or (ks / 2), 0)
		local p = o and UDim2.new(1, -5 - ks / 2, 0.5, 0) or UDim2.new(0, 5 + ks / 2, 0.5, 0)
		if anim and not K.reduced() then tween(knob, 0.1, { Position = p }, Enum.EasingStyle.Back) else knob.Position = p end
	end
	local b = hit(r.slot, "Button", 30)
	wireRow(r, b, function()
		local nv = not on()
		if invert then nv = not nv end
		player:SetAttribute(attr, nv)
	end)
	player:GetAttributeChangedSignal(attr):Connect(function() paint(true) end)
	paint(false)
	table.insert(paints, function() paint(false) end)
	rowsByAttr[attr] = r
	r.btn = b
	return r
end

local sliders = {}
-- v266: icon (row glyph) and offAttr (a boolean attribute that, when false, reads as 0% - "UISounds" for UI Volume)
local function volumeRow(page, i, label, attr, pal, icon, offAttr)
	icon = icon or (attr == "MusicVolume" and ICON.set_music or ICON.set_sound)
	local r = rowShell(page, i, label, icon, pal)
	r.glyph.Image = icon
	local function setA(x)
		player:SetAttribute(attr, x)
		if offAttr and x > 0.001 then player:SetAttribute(offAttr, true) end
	end
	local SWd = PHONE and 250 or 290
	local BH = PHONE and 16 or 18
	local track = frame(r.face, { Name = "VolumeBar", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(PHONE and 76 or 88), 0.5, 0), Size = UDim2.fromOffset(SWd - 70, BH),
		BackgroundColor3 = hex("2A2747"), BackgroundTransparency = 0.75, ZIndex = 9 })
	corner(track, BH / 2) stroke(track, 3)
	local fill = frame(track, { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 10 })
	corner(fill, BH / 2)
	K.grad(fill, "gold")
	local ks = PHONE and 28 or 32
	local knob = frame(track, { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(ks, ks), BackgroundColor3 = WHITE, ZIndex = 12 })
	corner(knob, ks / 2) stroke(knob, 3.5)
	local pct = ptext(r.face, { name = "Percent", text = "100%", x = 0, y = 0, w = PHONE and 64 or 74, h = RH, size = PHONE and 19 or 22, z = 9, color = NAVY,
		alignX = Enum.TextXAlignment.Right })
	pct.AnchorPoint = Vector2.new(1, 0) pct.Position = UDim2.new(1, -(PHONE and 10 or 12), 0, 0)
	local drag = new("TextButton", { Name = "Drag", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Size = UDim2.new(1, 28, 1, 34),
		Position = UDim2.fromOffset(-14, -17), ZIndex = 16 }, track)
	local muteBtn = hit(r.chip, "Mute", 20)
	local function v()
		if offAttr and player:GetAttribute(offAttr) == false then return 0 end
		local a = player:GetAttribute(attr)
		if a == nil then a = 1 end
		return math.clamp(a, 0, 1)
	end
	local function paint()
		local a = v()
		fill.Size = UDim2.fromScale(math.max(a, 0.001), 1)
		fill.Visible = a > 0.001
		knob.Position = UDim2.fromScale(a, 0.5)
		pct.Text = math.floor(a * 100 + 0.5) .. "%"
		local muted = a <= 0.001
		r.glyph.Image = muted and ICON.set_sound_off or icon
		r.chipG.Color = K.seq(K.cols3(muted and "grey" or r.pal), { 0, 0.55, 1 })
	end
	local function setFromX(mx)
		local p, s = track.AbsolutePosition.X, track.AbsoluteSize.X
		if s <= 0 then return end
		setA(math.clamp((mx - p) / s, 0, 1))
	end
	local st = { dragging = false, setFromX = setFromX }
	drag.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			st.dragging = true
			setFromX(input.Position.X)
		end
	end)
	drag.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then st.dragging = false end
	end)
	-- mute = tap the speaker chip (same __preMute_ rule as v20)
	muteBtn.Activated:Connect(function()
		K.sfx("Click", 0.5)
		local cur = v()
		if cur > 0.001 then
			player:SetAttribute("__preMute_" .. attr, cur)
			player:SetAttribute(attr, 0)
		else
			local back = player:GetAttribute("__preMute_" .. attr) or 1
			if back <= 0.001 then back = 1 end
			setA(back)
		end
	end)
	-- console / keyboard: the row's own button nudges the volume in 10 % steps (wraps 100 -> 0)
	local b = hit(r.slot, "Button", 7)
	wireRow(r, b, function()
		local a = v()
		setA(a >= 0.999 and 0 or math.clamp(math.floor(a * 10 + 0.5) / 10 + 0.1, 0, 1))
	end)
	player:GetAttributeChangedSignal(attr):Connect(paint)
	if offAttr then player:GetAttributeChangedSignal(offAttr):Connect(paint) end
	paint()
	table.insert(paints, paint)
	table.insert(sliders, st)
	rowsByAttr[attr] = r
	r.btn = b
	return r
end
UIS.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		for _, s in ipairs(sliders) do if s.dragging then s.setFromX(input.Position.X) end end
	end
end)
UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		for _, s in ipairs(sliders) do s.dragging = false end
	end
end)

local function segmentRow(page, i, label, attr, options, pal, icon)
	local r = rowShell(page, i, label, icon or ICON.set_trade, pal)
	local SWd, SHd = PHONE and 240 or 288, PHONE and 36 or 46
	local seg = frame(r.face, { Name = "Segment", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(PHONE and 12 or 16), 0.5, 0), Size = UDim2.fromOffset(SWd, SHd),
		BackgroundColor3 = hex("F4F6FB"), ZIndex = 9 })
	corner(seg, SHd / 2) stroke(seg, 4)
	local sw = SWd / #options
	local sel = frame(seg, { Name = "Selected", Size = UDim2.fromOffset(sw, SHd), BackgroundColor3 = WHITE, ZIndex = 10 })
	corner(sel, SHd / 2) stroke(sel, 3)
	K.grad(sel, "blue")
	K.gloss(sel, SHd, SHd / 2, 10)
	local labels = {}
	for k, o in ipairs(options) do
		local l = ptext(seg, { name = "Opt_" .. o, text = o, x = (k - 1) * sw, y = 0, w = sw, h = SHd, size = PHONE and 16 or 19, z = 12, color = NAVY })
		local ls = stroke(l, 2.5, INK, Enum.ApplyStrokeMode.Contextual)
		local b = hit(l, "Pick", 13)
		b.Activated:Connect(function() K.sfx("Click", 0.5) player:SetAttribute(attr, o) end)
		labels[k] = { l = l, s = ls, b = b }
	end
	local function cur() return player:GetAttribute(attr) or options[1] end
	local function paint(anim)
		local idx = 1
		for k, o in ipairs(options) do if o == cur() then idx = k end end
		local p = UDim2.fromOffset((idx - 1) * sw, 0)
		if anim and not K.reduced() then tween(sel, 0.1, { Position = p }, Enum.EasingStyle.Back) else sel.Position = p end
		for k, e in ipairs(labels) do
			e.l.TextColor3 = k == idx and WHITE or NAVY
			e.s.Enabled = k == idx
		end
	end
	-- the row's own button cycles (console / keyboard)
	local b = hit(r.slot, "Button", 7)
	wireRow(r, b, function()
		local idx = 1
		for k, o in ipairs(options) do if o == cur() then idx = k end end
		player:SetAttribute(attr, options[(idx % #options) + 1])
	end)
	player:GetAttributeChangedSignal(attr):Connect(function() paint(true) end)
	paint(false)
	table.insert(paints, function() paint(false) end)
	rowsByAttr[attr] = r
	r.btn = b
	return r
end

-- ===== tabs + pages =====
local SECTIONS = {
	{ key = "Sound", label = "Sound", icon = ICON.set_sound, pal = "blue" },
	{ key = "Graphics", label = "Graphics", icon = ICON.set_lowgfx, pal = "purple" },
	{ key = "Controls", label = "Controls", icon = ICON.set_buttons, pal = "orange" }, -- v266: NEW section
	{ key = "Gameplay", label = "Gameplay", icon = ICON.set_gear, pal = "green" },
}
local tabs, pages = {}, {}
local PX, PW, PY0
if PHONE then
	PX, PW, PY0 = 22, IW - 44, 124
else
	PX, PW, PY0 = 262, IW - 262 - 26, 128
end
local TAB = {}
for i, s in ipairs(SECTIONS) do
	local x, y, w, h
	if PHONE then
		w = math.floor((IW - 44 - (#SECTIONS - 1) * 14) / #SECTIONS) h = 62 x = 22 + (i - 1) * (w + 14) y = 46
	else
		w, h = 214, 112 x = 26 y = 60 + (i - 1) * (h + 18)
	end
	local c = ctx.card(panel, x, y, w, h, s.pal, { name = "Tab" .. s.key })
	local fw, fh = w - 8, h - 8
	local gs = PHONE and 40 or 64
	local gx, gy = PHONE and 10 or math.floor((fw - gs) / 2), PHONE and math.floor((fh - gs) / 2) or 6
	local gw = K.shadowedImg(c.face, s.icon, gx, gy, gs, gs, 10, 3, 0.55, "TabIcon")
	otext(c.face, { name = "TabText", text = s.label, x = PHONE and (gs + 14) or 0, y = PHONE and 0 or (fh - 40), w = PHONE and (fw - gs - 18) or fw, h = PHONE and fh or 34,
		size = PHONE and 22 or 26, sw = 7, sh = 3, z = 12, alignX = PHONE and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center })
	local b = hit(c.slot, "Button", 40)
	tabs[i] = { c = c, b = b, x = x, y = y, icon = gw, key = s.key, pal = s.pal }
	local pf
	if PHONE then
		-- v266 phones: each page scrolls (5 rows do not fit 50 / 12 apart); rows sit 6 px inside so their outline is never clipped
		pf = new("ScrollingFrame", { Name = "Page" .. s.key, Position = UDim2.fromOffset(PX, PY0 - 6), Size = UDim2.fromOffset(PW, IH - PY0 - 4),
			BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5, Visible = i == 1, ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 8, ScrollBarImageColor3 = INK, ScrollBarImageTransparency = 0.25, CanvasSize = UDim2.fromOffset(0, 0),
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, VerticalScrollBarInset = Enum.ScrollBarInset.None }, panel)
	else
		pf = frame(panel, { Name = "Page" .. s.key, Position = UDim2.fromOffset(PX, PY0), Size = UDim2.fromOffset(PW, IH - PY0), ZIndex = 5, Visible = i == 1 })
	end
	pages[i] = { f = pf, x = PX, w = PW, y0 = PY0, inset = PHONE and 6 or 0, bar = PHONE and 12 or 0 }
end
-- page headers (shop shine headers) live in one strip above the rows
local headerSlot, headerLbl = ctx.header(panel, PX, PHONE and 112 - 62 + 4 or 56, PW, "Sound!", nil)
if PHONE then headerSlot.Visible = false end

-- rows. v266: 4 sections, more in each (every row is a saved player attribute; see the header)
local PG = { Sound = pages[1], Graphics = pages[2], Controls = pages[3], Gameplay = pages[4] }
volumeRow(PG.Sound, 1, "Game Volume", "GameVolume", "blue")
volumeRow(PG.Sound, 2, "Music Volume", "MusicVolume", "purple")
volumeRow(PG.Sound, 3, "Effects Volume", "SFXVolume", "orange", ICON.set_sfx) -- v266
volumeRow(PG.Sound, 4, "UI Volume", "UIVolume", "green", ICON.set_ui, "UISounds") -- v266 (replaces the v252 UI Sounds switch: 0% = off)
toggleRow(PG.Graphics, 1, "Low Detail Mode", "LowDetailMode", ICON.set_lowgfx, "purple", false)
toggleRow(PG.Graphics, 2, "Visual Effects", "DisableVisualEffects", ICON.set_fx, "pink", false, true)
toggleRow(PG.Graphics, 3, "Shadows", "Shadows", ICON.set_shadow, "gold", true) -- v266
segmentRow(PG.Graphics, 4, "Particles", "ParticleQuality", { "Low", "High" }, "teal", ICON.set_particles) -- v266
toggleRow(PG.Graphics, 5, "Reduced Motion", "ReducedMotion", ICON.set_motion, "teal", false)
segmentRow(PG.Controls, 1, "Button Size", "ButtonSize", { "Small", "Normal", "Big" }, "orange", ICON.set_buttons) -- v266
segmentRow(PG.Controls, 2, "Hotbar Size", "HotbarSize", { "Small", "Normal", "Big" }, "blue", ICON.set_hotbar) -- v266
toggleRow(PG.Controls, 3, "Shift Lock Button", "ShiftLockButton", ICON.set_lock, "purple", true) -- v266
toggleRow(PG.Gameplay, 1, "Camera Shake", "CameraShake", ICON.set_shake, "orange", true) -- v266: moved here from Graphics
toggleRow(PG.Gameplay, 2, "Show FPS & Ping", "ShowStats", ICON.set_stats, "green", false) -- v266
toggleRow(PG.Gameplay, 3, "Global Messages", "DisableGlobalMessages", ICON.set_chat, "blue", false, true)
toggleRow(PG.Gameplay, 4, "AFK Mode", "AFKMode", ICON.set_afk, "orange", false)
segmentRow(PG.Gameplay, 5, "Trade Requests", "TradeRequest", { "All", "Friends", "None" }, "green")
-- tips under the rows
local function tip(page, text)
	local y = (page.rows or 0) * (RH + RG) + (page.inset or 0) + 2
	ptext(page.f, { name = "Tip", text = text, x = page.inset or 0, y = y, w = page.w - (page.inset or 0) * 2 - (page.bar or 0), h = 30, size = PHONE and 17 or 20, z = 6, color = hex("8A90A6") })
	page.tipH = 30
end
tip(PG.Sound, "Tip: tap a speaker to mute it")
tip(PG.Controls, "Button settings are for touch screens")
-- phones: each page's scroll height = its rows + tip + 6 px of room under the last outline
if PHONE then
	for _, pg in ipairs(pages) do
		local h = (pg.rows or 0) * (RH + RG) - RG + (pg.inset or 0) * 2 + (pg.tipH and (pg.tipH + RG) or 0) + 6
		pg.f.CanvasSize = UDim2.fromOffset(0, h)
	end
end
-- long names fit their row
for _, d in ipairs(panel:GetDescendants()) do
	if d:IsA("TextLabel") and d.Name == "SettingName" then
		local w = K.textW(d.Text, d.TextSize)
		if w > d.Size.X.Offset then d.TextSize = math.max(16, math.floor(d.TextSize * d.Size.X.Offset / w)) end
	end
end

local current = 1
local function selectTab(i, anim)
	current = i
	headerLbl.Text = SECTIONS[i].label .. "!"
	for k, t in ipairs(tabs) do
		local on = k == i
		ctx.setPal(t.c, on and t.pal or "grey")
		t.c.ring.Thickness = on and 5 or 0
		t.c.ring.Transparency = on and 0 or 1
		local p = PHONE and UDim2.fromOffset(t.x, t.y - (on and 6 or 0)) or UDim2.fromOffset(t.x + (on and 12 or 0), t.y)
		if anim and not K.reduced() then tween(t.c.slot, 0.12, { Position = p }, Enum.EasingStyle.Back) else t.c.slot.Position = p end
	end
	for k, pgx in ipairs(pages) do
		pgx.f.Visible = k == i
		if k == i and pgx.f:IsA("ScrollingFrame") then pgx.f.CanvasPosition = Vector2.new(0, 0) end
	end
	if anim and not K.reduced() then
		-- signature: the gears clunk 45 deg and the rows deal in from the right
		local ic = tabs[i].icon
		ic.Rotation = -45
		tween(ic, 0.15, { Rotation = 0 }, Enum.EasingStyle.Back)
		local n = 0
		for _, ch in ipairs(pages[i].f:GetChildren()) do
			if ch:IsA("Frame") and ch:FindFirstChild("In") then
				n += 1
				local inF = ch.In
				inF.Position = UDim2.new(0.5, 60, 0.5, 0)
				task.delay(0.03 * (n - 1), function() tween(inF, 0.14, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back) end)
			end
		end
	end
end
for i, t in ipairs(tabs) do
	ctx.wire(t.c, t.b, function() if current ~= i then selectTab(i, true) end end)
end

ctx.opts.onOpen = function()
	if holder then holder.Visible = false end
	for _, p in ipairs(paints) do p() end
	selectTab(current, false)
	startLoops()
	if DP.IsConsole then pcall(function() GuiService.SelectedObject = tabs[current].b end) end
end
ctx.opts.onClose = function() stopLoops() end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function() if gui.Enabled then startLoops() end end)
selectTab(1, false)
ctx.ready()
