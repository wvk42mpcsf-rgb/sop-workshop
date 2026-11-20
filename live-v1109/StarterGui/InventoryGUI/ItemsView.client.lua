-- ItemsView v796 (assistant, Nov 8 2026 overnight, SOP Test): the Items (potions) panel, WHITE REDESIGN in the Battle Pass look the owner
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
-- LAG PASS 3 (assistant, Nov 10 2026, the owner: "SUPER SUPER laggy ... change stuff visually so it looks the same visually yet takes up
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
local PW, PH = (PHONE and 980 or 1100), (PHONE and 440 or 620) -- Nov 10 GUI part 2: phones 980 wide (was 1100), ~12 % bigger on screen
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
for _, c in ipairs(panel:GetChildren()) do if c:IsA("UIStroke") then c.Thickness = 2 c.Color = C.line end end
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
	local st = stroke(face, 2, C.line)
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
local GX, GY, CW, GAP = 16, 94, 186, 14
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
	local g = grad(face, WHITE, lerp(col, WHITE, 0.92))
	local stripe = frame(face, { Name = "Stripe", Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 0, 6), BackgroundColor3 = col, ZIndex = Z + 3 })
	corner(stripe, 3)
	local disc = frame(face, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, (PHONE and 54 or 98)), Size = UDim2.fromOffset((PHONE and 74 or 124), (PHONE and 74 or 124)), BackgroundColor3 = col,
		BackgroundTransparency = 0.84, ZIndex = Z + 2 })
	corner(disc, 62)
	local ring = stroke(disc, 2, col, 0.45)
	local ic = img(face, POTION_ICONS[id], { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, (PHONE and 53 or 96)), Size = UDim2.fromOffset((PHONE and 66 or 112), (PHONE and 66 or 112)), ZIndex = Z + 4 })
	local icSc = new("UIScale", { Scale = 1 }, ic)
	local nm = text(face, { name = "PotionName", text = d.name, x = 8, y = CH - 70, w = CW - 16, h = 28, size = 20, color = C.navy, z = Z + 4 })
	fitText(nm, 20, 13, CW - 18)
	local tag = text(face, { name = "Tag", text = d.rarity and nice(d.rarity) .. " luck" or "Boost", x = 8, y = CH - 42, w = CW - 16, h = 22, size = PHONE and 18 or 16, color = tcol(d), z = Z + 4 })
	-- the count badge (top right): gold when you have some, grey when none
	local bdg = frame(face, { Name = "Badge", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 14), Size = UDim2.fromOffset(52, 28), BackgroundColor3 = WHITE, ZIndex = Z + 6 })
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
		e.st.Color = on and e.col or C.line
		e.st.Thickness = on and 3 or 2
		e.g.Color = ColorSequence.new(WHITE, lerp(e.col, WHITE, on and 0.8 or 0.92))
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
