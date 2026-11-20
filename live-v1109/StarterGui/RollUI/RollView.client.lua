-- RollView v795 (assistant, Nov 8 2026 overnight, SOP Test): the Roll screen, WHITE REDESIGN in the Battle Pass look the owner approved
-- (PassTrackView v783-v791, BlessingsView v793). Owner, Nov 8 12:32 AM: "Roll GUI really make roll gui way better bro it sucks rn".
-- Look: white panel, inner #F3F6FB areas, navy #1E2A4A titles, slate #5A6785 text, FredokaOne, rarity colours (Common #9AA8BF,
-- Rare #3D8BFF, Epic #A259FF, Legendary #FFB300, Mythical #FF4D6D, Celestial #36D6E7), gold accent #F5B73B, soft shadows, rounded
-- cards, thin light strokes. Layout: header (title, session line, Rolls balance + gold "+"), the REEL card (white tiles in rarity
-- discs, gold pointers, soft edge fades, slow rays), the RESULT card, a RECENT strip (last 10 rolls), the controls row
-- (Fast | Roll | Auto), and a right column: EQUIPPED card, PITY card (Legendary 100 / Mythic 250 bars), ODDS card.
-- Reveal scales with rarity (all pooled, built once): tile slam, ring shockwaves (1-3), reel flash, sparks (0-18), panel edge glow,
-- Legendary+ banner (Celestial types itself in on a rainbow), SOPAudio.reveal sounds.
-- LOGIC (unchanged from v263): PerformRoll:InvokeServer() -> {name, rarity}; attributes Rolls / LegendaryPityCounter /
-- MythicPityCounter / RollLuck / Pass_FastRoll / Pass_FastRollPass / Pass_AutoRoll / RollFastOn / Pass_Luck2x / Pass_SuperLuck /
-- workspace GlobalLuck2x; pass prompts ShopProducts.GamePasses FastRollPass / AutoRoll (prompt only, never buys); reel 4.0 s normal,
-- 2.0 s fast, auto follows the Fast toggle (v949); auto stops on EPIC or better; a tap while spinning queues ONE more roll; "+" opens the shop on Cash & Rolls.
-- The odds are display only and mirror KitHandler.luckWeight exactly (same table as before).
-- SOPBlessingCutscenes reads the TextLabel "ResultName" (it must start with "<name>!"): kept. ReelTick sounds keep their name.
-- The panel is named "RollMain" so the old Shop skin (RollUI.DarkSkin -> ShopStyle.skin on "Main") leaves it alone.
-- ROLLBACK: previous place version (v794) or files/game/surviveonpillars-TEST-pre-v794.rbxl.
-- v948 (assistant, Nov 10 2026, ROLL + AUTO ROLL OVERHAUL; the owner unlocked the roll screen for this, 9:06 PM Nov 9). UI + auto-roll
-- behaviour only. Odds, pity, KitHandler, PerformRoll (same remote, same call, no args), the Fast / Auto Roll pass prompts
-- (promptPass, byte-identical) and every price are unchanged.
--  * AUTO ROLL FIX: it used to start only when the reel was idle; a tap while a roll was spinning did nothing after that roll
--    (the roll's tail only chained when the RUNNING roll was itself an auto roll). Now Auto starts at once, or straight after the
--    roll on screen; one run token (AR.tok) means a chain can never double-fire; it checks Rolls before every roll and stops with
--    a clear message when out; off = stops after the roll on screen. It no longer always stops on Epic+.
--  * STOP ON: the "Stop on" button (and Auto with nothing picked) opens a picker: all 17 blessings with their icons in rarity
--    frames, tap to pick (gold ring + check + glow), "All <rarity>" chips, Clear, "Start Auto Roll". Auto stops the moment any
--    picked blessing lands, with a big "GOT <NAME>!" banner + a gold confetti rain (SOPFeelCore). Nothing picked = it offers
--    "Legendary or better". Picks save in SOPSettings_v1 (key AutoStopOn, via SOPSettingsSet).
--  * Auto stops when the screen closes, a round starts or AFK Mode goes on; a Legendary+ blessing cutscene (which closes and
--    reopens this screen) pauses it and it carries on after. Live line: "Auto rolling... 23 rolls  ·  stops on: 3 selected".
--  * Odds card shows the 2x Luck orb odds while a charge is waiting (same maths as KitHandler.rollRandomKit). NEW! tag on the
--    result when the blessing was not owned before the roll. While Auto runs the big button reads "Stop Auto".
-- ROLLBACK v948: place v947 (md5 6e1595263a1c8c79a8d6918156e15962).
-- v95x CUTSCENE FIRST (assistant, Nov 10 2026, owner Nov 9 10:57 PM: "I want the cutscene to somehow appear before they get the
-- blessing so they guess what they got off of the cutscene"). A roll that will play a blessing cutscene (Legendary+ with a scene
-- under StarterPlayerScripts.SOPBlessingCutscenes) spins the reel for the first ~55 %, whites the reel out (no tile is readable),
-- tells the cutscene to start (RollUI attribute SOPCutsceneGo = "<name>#<clock>") and HOLDS the result card, name, rarity,
-- banner, NEW! tag, recent chip and Stop-on check until the cutscene closes (or is skipped / aborted), then lands the reel on
-- the blessing and reveals it at once. No cutscene within 2.5 s (8 s once the cutscene says it is loading) = the reel lands as
-- before, so nothing can get stuck. Odds, pity, PerformRoll, prices and the pass prompts are untouched.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local K = require(RS:WaitForChild("SopUI"))
local okCat, Catalog = pcall(function() return require(RS:WaitForChild("BlessingCatalog", 5)) end)
local okIc, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 5)) end)
local function IC(n) if okIc and Icons and Icons.get then local ok, v = pcall(Icons.get, n) if ok and v then return v end end return "" end
local okCfg, ShopConfig = pcall(function() return require(RS:WaitForChild("ShopConfig", 10)) end)
local SART = (okCfg and ShopConfig and ShopConfig.Art) or {}
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end
local ART = K.Art
local hex, WHITE = K.hex, K.WHITE
local frame, corner, img, hit, new, tween = K.frame, K.corner, K.img, K.hit, K.new, K.tween
local FONT = K.FONT

-- ONE icon table (the same ids as BlessingsView BL_ART; new icons get swapped in here)
local BL_ART = {
	["Kangaroo"] = "rbxassetid://105227867047922", ["Flash"] = "rbxassetid://97114264630066", ["Tank"] = "rbxassetid://138243221736016",
	["Swimmer"] = "rbxassetid://97772569775814", ["Hot Potato"] = "rbxassetid://88392394927831", ["Sloth"] = "rbxassetid://87577031608451",
	["Phantom"] = "rbxassetid://91381023193869", ["Web Shooter"] = "rbxassetid://71891550094851", ["Builderman"] = "rbxassetid://80337170892137",
	["Keyboard Warrior"] = "rbxassetid://72461600563111", ["Phoenix"] = "rbxassetid://79409599997087", ["Judas"] = "rbxassetid://135712896651908",
	["Berserker"] = "rbxassetid://85770690157443", ["Infinity"] = "rbxassetid://111298084331375", ["Necromancer"] = "rbxassetid://93440338143132",
	["Seraph"] = "rbxassetid://73056765683371", ["Chronos"] = "rbxassetid://115864487614744",
}
-- same table as before (KitHandler is the authority; this is for the reel filler + the odds display)
local kits = {
	{ name = "Kangaroo", rarity = "COMMON", weight = 20 }, { name = "Flash", rarity = "COMMON", weight = 20 }, { name = "Tank", rarity = "COMMON", weight = 20 },
	{ name = "Swimmer", rarity = "RARE", weight = 8 }, { name = "Hot Potato", rarity = "RARE", weight = 8 }, { name = "Sloth", rarity = "RARE", weight = 8 },
	{ name = "Phantom", rarity = "EPIC", weight = 4 }, { name = "Web Shooter", rarity = "EPIC", weight = 4 }, { name = "Builderman", rarity = "EPIC", weight = 4 },
	{ name = "Keyboard Warrior", rarity = "LEGENDARY", weight = 1 }, { name = "Phoenix", rarity = "LEGENDARY", weight = 1 }, { name = "Judas", rarity = "LEGENDARY", weight = 1 },
	{ name = "Berserker", rarity = "MYTHICAL", weight = 0.3 }, { name = "Infinity", rarity = "MYTHICAL", weight = 0.3 }, { name = "Necromancer", rarity = "MYTHICAL", weight = 0.3 },
	{ name = "Seraph", rarity = "CELESTIAL", weight = 0.05 }, { name = "Chronos", rarity = "CELESTIAL", weight = 0.05 },
}
local function descOf(name)
	if okCat and Catalog and Catalog.get then
		local ok, e = pcall(Catalog.get, name)
		if ok and type(e) == "table" and type(e.desc) == "string" then return e.desc end
	end
	return ""
end
for _, k in ipairs(kits) do k.desc = descOf(k.name) end
local rarityOrder = { "COMMON", "RARE", "EPIC", "LEGENDARY", "MYTHICAL", "CELESTIAL" }
local RANK = { COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6 }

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

-- ===== panel (SopUI frame: open/close, PanelHud, DP_Close, toast) =====
local L = { W = 1200, H = 680 }
local IW, IH = L.W - 10, L.H - 10
-- v(Nov 9 phone pass 2): on a phone the overhang is smaller and the panel is as tall as the screen allows (PHONE LAYOUT below).
local ctx = K.panel(gui, { W = L.W, H = L.H, phoneH = L.H, title = "", OV = (require(RS:WaitForChild("DeviceProfile")).IsPhone == true) and { L = 14, R = 14, T = 4, B = 4 } or { L = 14, R = 14, T = 20, B = 10 }, displayOrder = 194, name = "RollMain" })
local panel, pop = ctx.panel, ctx.pop
local Z = 6
local function fitK() return (ctx.fitScale and ctx.fitScale.Scale) or 1 end
panel.BackgroundColor3 = WHITE
local panelStroke
for _, c in ipairs(panel:GetChildren()) do if c:IsA("UIStroke") then c.Thickness = 2 c.Color = C.line panelStroke = c end end
ctx.backdrop.Visible = false -- no tap-outside-to-close (spam-tapping Roll must never close it); X / B closes
do
	local d = pop:FindFirstChild("PanelDrop")
	if d then d.BackgroundColor3 = C.navy d.BackgroundTransparency = 0.86 d.Position = UDim2.fromOffset(0, 10) end
	local soft = frame(pop, { Name = "SoftShadow", Position = UDim2.fromOffset(-6, 2), Size = UDim2.new(1, 12, 1, 18), BackgroundColor3 = C.navy, BackgroundTransparency = 0.93, ZIndex = 2 })
	corner(soft, 40)
	if ctx.title then ctx.title.Visible = false local td = ctx.title.Parent:FindFirstChild("TitleDrop") if td then td.Visible = false end end
	local closeX = pop:FindFirstChild("CloseX")
	if closeX then closeX.Size = UDim2.fromOffset(58, 58) closeX.Position = UDim2.fromOffset(5 + IW - 44, 5 + 42) end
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

-- ===== HEADER (left: icon + title + subtitle; no buttons there: the hidden chat window eats clicks in that corner) =====
local UI = {} -- widgets hang off tables so this file stays far under Luau's 200-local limit
do
	local hi = img(panel, ART.roll3 or K.Icon.roll, { Name = "TitleIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(52, 46), Size = UDim2.fromOffset(66, 66), Rotation = -8, ZIndex = Z + 2 })
	if not K.reduced() then tween(hi, 2.4, { Rotation = 7 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end
	text(panel, { name = "Title", text = "Roll", x = 94, y = 10, w = 200, h = 46, size = 42, color = C.navy, z = Z + 2, alignX = Enum.TextXAlignment.Left })
	text(panel, { name = "Subtitle", text = "Find a new blessing", x = 96, y = 54, w = 300, h = 24, size = 18, color = C.slate, z = Z + 2, alignX = Enum.TextXAlignment.Left })
end
-- the Rolls balance (right of the header, clear of the X): dice | number over "Rolls" | gold "+" (opens the shop; nothing is bought here)
do
	local BW, BH = 236, 58
	local bx = IW - 76 - BW
	local wrap, face = card(panel, "Balance", bx, 18, BW, BH, BH / 2, WHITE, Z + 2)
	grad(face, WHITE, C.area)
	img(face, ART.roll3 or K.Icon.roll, { Name = "Dice", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(32, BH / 2), Size = UDim2.fromOffset(42, 42), Rotation = -10, ZIndex = Z + 4 })
	UI.balNum = text(face, { name = "BalNum", text = "0", x = 60, y = 4, w = 110, h = 30, size = 28, color = C.navy, z = Z + 4, alignX = Enum.TextXAlignment.Left })
	text(face, { name = "BalCaption", text = "Rolls", x = 61, y = 31, w = 110, h = 20, size = 15, color = C.slate, z = Z + 4, alignX = Enum.TextXAlignment.Left })
	local pw = frame(wrap, { Name = "Plus", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BW - 30, BH / 2), Size = UDim2.fromOffset(44, 44), ZIndex = Z + 5 })
	local psc = new("UIScale", { Scale = 1 }, pw)
	local pd = frame(pw, { Name = "Drop", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("B4700E"), ZIndex = Z + 5 })
	corner(pd, 22)
	local pf = frame(pw, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 6, ClipsDescendants = true })
	corner(pf, 22) grad3(pf, C.goldL, C.gold, C.orange)
	local _, _, ps = shine(pf, Z + 7, 1.2, 3.0, 20, 22, 0.45)
	UI.plusShine = ps
	text(pf, { name = "T", text = "+", x = 0, y = -3, w = 44, h = 44, size = 38, color = WHITE, z = Z + 8, outline = hex("B4700E"), outlineW = 2.5 })
	local pb = hit(pw, "Hit", Z + 9)
	pb.Size = UDim2.new(1, 16, 1, 16) pb.Position = UDim2.fromOffset(-8, -8)
	pb.MouseButton1Down:Connect(function() tween(psc, 0.06, { Scale = 0.88 }) end)
	pb.MouseLeave:Connect(function() tween(psc, 0.1, { Scale = 1 }) end)
	if not touchOnly then pb.MouseEnter:Connect(function() tween(psc, 0.12, { Scale = 1.08 }, Enum.EasingStyle.Back) end) end
	UI.plusBtn, UI.plusScale = pb, psc
	-- session line, left of the balance
	UI.session = text(panel, { name = "SessionLine", text = "", x = 330, y = 30, w = bx - 18 - 330, h = 34, size = 19, color = C.slate, z = Z + 2, alignX = Enum.TextXAlignment.Right })
end

-- ===== LEFT COLUMN =====
local LX, LW = 16, 780
local RY, RH = 92, 258
local REEL = { boost = 0 }
do
	local wrap, face, st = card(panel, "ReelCard", LX, RY, LW, RH, 26, C.area, Z)
	face.ClipsDescendants = true
	grad3(face, WHITE, C.area, hex("E9EEF7"), 90)
	REEL.wrap, REEL.face, REEL.stroke = wrap, face, st
	REEL.rays = img(face, RAYS, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 620),
		ImageColor3 = C.gold, ImageTransparency = 0.9, ZIndex = Z + 1 })
	REEL.glow = img(face, GLOW, { Name = "CenterGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(330, 300),
		ImageColor3 = C.gold, ImageTransparency = 0.75, ScaleType = Enum.ScaleType.Stretch, ZIndex = Z + 1 })
end
local ITEM_W, ITEM_H, ITEM_GAP = 150, 206, 14
local STEP = ITEM_W + ITEM_GAP
local ICON = 100
local REEL_ITEMS, REEL_WIN_INDEX = 52, 45
local REEL_W = LW
local strip = frame(REEL.face, { Name = "Strip", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(REEL_ITEMS * STEP, ITEM_H), ZIndex = Z + 3 })
local tiles = {}
for i = 1, REEL_ITEMS do
	local slot = frame(strip, { Name = "Tile" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((i - 1) * STEP + ITEM_W / 2, ITEM_H / 2), Size = UDim2.fromOffset(ITEM_W, ITEM_H), ZIndex = Z + 3 })
	local sc = new("UIScale", { Scale = 1 }, slot)
	local sh = frame(slot, { Name = "Shadow", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.9, ZIndex = Z + 3 })
	corner(sh, 22)
	local face = frame(slot, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 4 })
	corner(face, 22)
	local st = stroke(face, 2, C.line)
	local g = grad(face, WHITE, WHITE)
	local stripe = frame(face, { Name = "Stripe", Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 0, 6), BackgroundColor3 = C.line, ZIndex = Z + 6 })
	corner(stripe, 3)
	local disc = frame(face, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ITEM_W / 2, 74), Size = UDim2.fromOffset(112, 112), BackgroundColor3 = C.line,
		BackgroundTransparency = 0.8, ZIndex = Z + 5 })
	corner(disc, 56)
	local ring = stroke(disc, 2, C.line, 0.4)
	local art = img(face, "", { Name = "TileArt", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ITEM_W / 2, 72), Size = UDim2.fromOffset(ICON, ICON), ZIndex = Z + 7 })
	local nm = text(face, { name = "TileName", text = "", x = 6, y = 136, w = ITEM_W - 12, h = 30, size = 20, color = C.navy, z = Z + 7 })
	local rw = text(face, { name = "TileRarity", text = "", x = 6, y = 164, w = ITEM_W - 12, h = 22, size = 15, color = C.slate, z = Z + 7 })
	tiles[i] = { slot = slot, sc = sc, face = face, st = st, g = g, stripe = stripe, disc = disc, ring = ring, art = art, nm = nm, rw = rw }
end
local function skinTile(i, kit)
	local e = tiles[i]
	local col = rcol(kit.rarity)
	e.sc.Scale = 1
	e.st.Color = C.line e.st.Thickness = 2
	e.g.Color = ColorSequence.new(WHITE, lerp(col, WHITE, 0.9))
	e.stripe.BackgroundColor3 = col
	e.disc.BackgroundColor3 = col
	e.ring.Color = col
	e.art.Image = BL_ART[kit.name] or ART.ic_blessings
	e.nm.Text = kit.name
	fitText(e.nm, 20, 13, ITEM_W - 16)
	e.rw.Text = nice(kit.rarity)
	e.rw.TextColor3 = rtext(kit.rarity)
end
-- soft edge fades + gold pointers + the landed-card highlight + pooled flash/rings
do
	for side = 0, 1 do
		local f = frame(REEL.face, { Name = side == 0 and "FadeL" or "FadeR", AnchorPoint = Vector2.new(side, 0), Position = UDim2.fromScale(side, 0), Size = UDim2.new(0, 150, 1, 0),
			BackgroundColor3 = C.area, ZIndex = Z + 9 })
		new("UIGradient", { Rotation = side == 0 and 0 or 180, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, f)
	end
	REEL.pointers = {}
	for side = 0, 1 do
		local p = frame(REEL.face, { Name = side == 0 and "PointerTop" or "PointerBottom", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, side, side == 0 and 2 or -2),
			Size = UDim2.fromOffset(30, 30), Rotation = 45, BackgroundColor3 = WHITE, ZIndex = Z + 11 })
		corner(p, 6)
		grad3(p, C.goldL, C.gold, C.orange, side == 0 and 45 or 225)
		stroke(p, 2, hex("B4700E"), 0.3)
		local sc = new("UIScale", { Scale = 1 }, p)
		REEL.pointers[side] = { o = p, sc = sc }
	end
	local sel = frame(REEL.face, { Name = "Selector", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(ITEM_W + 14, ITEM_H + 14), ZIndex = Z + 8, Visible = false })
	corner(sel, 26)
	REEL.selStroke = stroke(sel, 4, C.gold)
	REEL.selScale = new("UIScale", { Scale = 1 }, sel)
	REEL.sel = sel
	REEL.flash = frame(REEL.face, { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = Z + 12 })
	corner(REEL.flash, 26)
	REEL.rings = {}
	for i = 1, 3 do
		local r = frame(REEL.face, { Name = "Ring" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60), ZIndex = Z + 10, Visible = false })
		corner(r, 999)
		REEL.rings[i] = { o = r, st = stroke(r, 6, C.gold) }
	end
end
-- the reel filler: look-only and weighted like the real odds, with teases (unchanged from v38). The RESULT is the server's.
local byRar = {}
for _, k in ipairs(kits) do byRar[k.rarity] = byRar[k.rarity] or {} table.insert(byRar[k.rarity], k) end
local FILL_W = { COMMON = 56, RARE = 28, EPIC = 11, LEGENDARY = 2.5, MYTHICAL = 0.7, CELESTIAL = 0.3 }
local CALM_W = { COMMON = 62, RARE = 30, EPIC = 8 }
local TEASE_W = { LEGENDARY = 45, MYTHICAL = 33, CELESTIAL = 22 }
local function pickRar(w)
	local tot = 0
	for _, r in ipairs(rarityOrder) do tot += (w[r] or 0) end
	local x = math.random() * tot
	for _, r in ipairs(rarityOrder) do
		x -= (w[r] or 0)
		if x <= 0 and w[r] then return r end
	end
	return "COMMON"
end
local function pickKit(w, avoid)
	local list = byRar[pickRar(w)] or kits
	local k
	for _ = 1, 8 do
		k = list[math.random(1, #list)]
		if not avoid or (k.name ~= avoid[1] and k.name ~= avoid[2]) then break end
	end
	return k
end
local lastTease = {}
local function buildReel(winningKit, winIndex)
	local out, teaseAt = {}, {}
	if winningKit then
		local wr = RANK[winningKit.rarity] or 1
		if wr <= 3 and math.random() < 0.62 then
			local side = (math.random() < 0.6) and 1 or -1
			teaseAt[winIndex + side] = TEASE_W
			if math.random() < 0.12 then teaseAt[winIndex - side] = TEASE_W end
		elseif wr >= 4 and math.random() < 0.25 then
			teaseAt[winIndex + 1] = { LEGENDARY = 70, MYTHICAL = 30 }
		end
		if math.random() < 0.55 then teaseAt[math.random(6, winIndex - 14)] = TEASE_W end
		if math.random() < 0.15 then teaseAt[math.random(winIndex - 13, winIndex - 7)] = TEASE_W end
	end
	lastTease = teaseAt
	for i = 1, REEL_ITEMS do
		local kit
		local avoid = { out[i - 1] and out[i - 1].name, (winningKit and i == winIndex - 1) and winningKit.name or nil }
		if winningKit and i == winIndex then kit = winningKit
		elseif teaseAt[i] then kit = pickKit(teaseAt[i], avoid)
		elseif winningKit and i >= winIndex - 6 and i <= winIndex + 4 then kit = pickKit(CALM_W, avoid)
		else kit = pickKit(FILL_W, avoid) end
		out[i] = kit
	end
	return out
end
local function fillStrip(winningKit, winIndex)
	local list = buildReel(winningKit, winIndex)
	for i = 1, REEL_ITEMS do skinTile(i, list[i]) end
	return list
end
local function targetX() return REEL_W / 2 - ITEM_W / 2 - (REEL_WIN_INDEX - 1) * STEP end
fillStrip(nil, 0)
strip.Position = UDim2.new(0, targetX(), 0.5, 0)

-- the RESULT card
local RES = {}
do
	local y = RY + RH + 14
	local wrap, face, st = card(panel, "ResultCard", LX, y, LW, 104, 24, WHITE, Z)
	RES.wrap, RES.face, RES.stroke = wrap, face, st
	RES.g = grad(face, WHITE, WHITE)
	local disc = frame(face, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(62, 52), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = C.gold,
		BackgroundTransparency = 0.82, ZIndex = Z + 2 })
	corner(disc, 42)
	RES.disc, RES.ring = disc, stroke(disc, 2, C.gold, 0.4)
	RES.icon = img(face, ART.roll3 or K.Icon.roll, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(62, 50), Size = UDim2.fromOffset(76, 76), ZIndex = Z + 3 })
	RES.iconSc = new("UIScale", { Scale = 1 }, RES.icon)
	-- Nov 10 polish (task 53686cfc, after the journey QA): the idle hint said "Tap Roll" on PC and on a controller too. It now names
	-- the player's own input, the way StarterPickClient's roll hint does (v981). NewPlayerPolish false = "Tap Roll" for everyone.
	local idleHint = "Tap Roll to find a blessing!"
	pcall(function()
		local pv = RS:FindFirstChild("NewPlayerPolish")
		if pv and pv:IsA("BoolValue") and pv.Value == false then return end
		local con = require(RS:WaitForChild("DeviceProfile", 2)).IsConsole == true
		if con or (UIS.GamepadEnabled and (GuiService:IsTenFootInterface() or tostring(UIS:GetLastInputType()):find("Gamepad"))) then
			idleHint = "Press Roll to find a blessing!"
		elseif UIS.MouseEnabled and UIS.KeyboardEnabled then
			idleHint = "Click Roll to find a blessing!"
		end
	end)
	RES.name = text(face, { name = "ResultName", text = idleHint, x = 118, y = 12, w = LW - 140, h = 42, size = 32, color = C.navy, z = Z + 3, alignX = Enum.TextXAlignment.Left })
	RES.nameSc = new("UIScale", { Scale = 1 }, RES.name)
	RES.desc = text(face, { name = "ResultDesc", text = "Pity: a Legendary by 100 rolls, a Mythical by 250.", x = 120, y = 54, w = LW - 144, h = 40, size = 18, color = C.slate, z = Z + 3,
		alignX = Enum.TextXAlignment.Left, alignY = Enum.TextYAlignment.Top, wrap = true })
	RES.desc.TextScaled = true
	new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 13 }, RES.desc)
	RES.tag = frame(face, { Name = "RarityTag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 18), Size = UDim2.fromOffset(120, 32), BackgroundColor3 = WHITE, ZIndex = Z + 4, Visible = false })
	corner(RES.tag, 16)
	RES.tagG = grad3(RES.tag, WHITE, WHITE, WHITE, 0)
	RES.tagT = text(RES.tag, { name = "T", text = "", x = 0, y = -1, w = 120, h = 32, size = 17, color = WHITE, z = Z + 5, outline = C.navy, outlineW = 1.5 })
	local _, _, ts = shine(RES.tag, Z + 5, 1.2, 2.2, 20, 16, 0.45)
	RES.tagShine = ts
	-- v948: NEW! (the blessing was not owned before this roll), left of the rarity chip
	RES.newTag = frame(face, { Name = "NewTag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -148, 0, 18), Size = UDim2.fromOffset(82, 32), BackgroundColor3 = WHITE, ZIndex = Z + 4, Visible = false })
	corner(RES.newTag, 16)
	grad3(RES.newTag, C.goldL, C.gold, C.orange, 90)
	stroke(RES.newTag, 2, WHITE)
	RES.newSc = new("UIScale", { Scale = 1 }, RES.newTag)
	text(RES.newTag, { name = "T", text = "NEW!", x = 0, y = -1, w = 82, h = 32, size = 18, color = WHITE, z = Z + 5, outline = hex("B4700E"), outlineW = 1.5 })
end
local function setResult(name, col, desc)
	RES.name.Text = name
	RES.name.TextColor3 = col or C.navy
	fitText(RES.name, 32, 20, LW - 140 - (RES.tag.Visible and 136 or 0) - (RES.newTag.Visible and 92 or 0))
	if desc then RES.desc.Text = desc ~= "" and desc or " " end
end

-- the RECENT strip (last 10 rolls; chips pooled, built once)
local REC = { list = {}, chips = {} }
do
	local y = RY + RH + 14 + 104 + 12
	local _, face = card(panel, "RecentCard", LX, y, LW, 60, 20, C.area, Z)
	face.ClipsDescendants = true
	text(face, { name = "RecentCaption", text = "Recent", x = 18, y = 0, w = 80, h = 60, size = 18, color = C.slate, z = Z + 3, alignX = Enum.TextXAlignment.Left })
	REC.empty = text(face, { name = "RecentEmpty", text = "Your rolls show up here", x = 100, y = 0, w = 400, h = 60, size = 17, color = C.faint, z = Z + 3, alignX = Enum.TextXAlignment.Left })
	for i = 1, 10 do
		local c = frame(face, { Name = "Chip" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(124 + (i - 1) * 64, 30), Size = UDim2.fromOffset(48, 48),
			BackgroundColor3 = WHITE, ZIndex = Z + 3, Visible = false })
		corner(c, 24)
		local st = stroke(c, 3, C.line)
		local ic = img(c, "", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(42, 42), ZIndex = Z + 4 })
		local sc = new("UIScale", { Scale = 1 }, c)
		REC.chips[i] = { o = c, st = st, ic = ic, sc = sc }
	end
end
local function pushRecent(kit)
	table.insert(REC.list, 1, kit)
	if #REC.list > 10 then table.remove(REC.list) end
	REC.empty.Visible = false
	for i, ch in ipairs(REC.chips) do
		local k = REC.list[i]
		ch.o.Visible = k ~= nil
		if k then
			local col = rcol(k.rarity)
			ch.st.Color = col
			ch.o.BackgroundColor3 = lerp(col, WHITE, 0.82)
			ch.ic.Image = BL_ART[k.name] or ART.ic_blessings
			local home = UDim2.fromOffset(124 + (i - 1) * 64, 30)
			if K.reduced() then ch.o.Position = home ch.sc.Scale = 1
			elseif i == 1 then ch.o.Position = home ch.sc.Scale = 0.2 tween(ch.sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			else ch.o.Position = UDim2.fromOffset(124 + (i - 2) * 64, 30) tween(ch.o, 0.22, { Position = home }, Enum.EasingStyle.Quad) end
		end
	end
end

-- the CONTROLS row: Fast | Roll | Auto
local CY = RY + RH + 14 + 104 + 12 + 60 + 14
local CH = IH - CY - 14
local rollB = button(panel, "RollButton", LX + 188, CY + (CH - 92) / 2 - 3, 280, 92, "Roll", 46, Z + 4, "gold") -- v948: Fast | Roll | Auto + Stop on
local AR = { sel = {}, fallback = false, owned = {}, invLoaded = false, tok = 0, count = 0, stateMax = 15, csEnd = -99, paused = false, pausedAt = 0 }
local function makeToggle(name, label, cx, tw)
	local TW, TH = tw or 176, 76
	local wrap, face, st = card(panel, name, cx - TW / 2, CY + (CH - TH) / 2 - 3, TW, TH, 22, WHITE, Z + 2)
	local sc = new("UIScale", { Scale = 1 }, wrap)
	text(face, { name = "Label", text = label, x = 18, y = 9, w = 90, h = 30, size = 24, color = C.navy, z = Z + 5, alignX = Enum.TextXAlignment.Left })
	local stateL = text(face, { name = "State", text = "OFF", x = 18, y = 39, w = 100, h = 22, size = 15, color = C.slate, z = Z + 5, alignX = Enum.TextXAlignment.Left })
	local track = frame(face, { Name = "Track", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(60, 32), BackgroundColor3 = C.red, ZIndex = Z + 5 })
	corner(track, 16)
	local knob = frame(track, { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = WHITE, ZIndex = Z + 6 })
	corner(knob, 13)
	stroke(knob, 1.5, C.line)
	local lockArt = IC("ui_lock") ~= "" and IC("ui_lock") or (ART.ic_lock or "")
	local lock = img(track, lockArt, { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(22, 22), ZIndex = Z + 7, Visible = false })
	local b = hit(wrap, "Hit", Z + 9)
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.94 }) end)
	b.MouseButton1Up:Connect(function() tween(sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() tween(sc, 0.1, { Scale = 1 }) end)
	local T = { wrap = wrap, btn = b }
	function T.set(on, locked, instant)
		local kp = UDim2.new(0, on and 44 or 16, 0.5, 0)
		local col = locked and hex("C9D1DE") or (on and C.teal or C.red)
		if instant or K.reduced() then knob.Position = kp track.BackgroundColor3 = col
		else tween(knob, 0.16, { Position = kp }, Enum.EasingStyle.Back) tween(track, 0.16, { BackgroundColor3 = col }) end
		knob.Visible = not locked
		lock.Visible = locked
		stateL.Text = locked and "Get the pass" or (on and "ON" or "OFF")
		fitText(stateL, AR.stateMax, 11, TW - 96)
		stateL.TextColor3 = locked and C.goldD or (on and C.tealD or C.slate)
		st.Color = (on and not locked) and lerp(C.teal, WHITE, 0.4) or C.line
	end
	return T
end
local fastT = makeToggle("FastToggle", "Fast", LX + 88)
local autoT = makeToggle("AutoToggle", "Auto", LX + 568)
-- v948: "Stop on" (right of Auto): opens the blessing picker; the gold badge = how many blessings Auto Roll stops on
local stopB = {}
do
	local SW, SH = 112, 76
	local wrap, face, st = card(panel, "StopOnButton", LX + LW - SW, CY + (CH - SH) / 2 - 3, SW, SH, 22, WHITE, Z + 2)
	stopB.wrap, stopB.st = wrap, st
	stopB.sc = new("UIScale", { Scale = 1 }, wrap)
	grad(face, WHITE, C.area)
	img(face, ART.ic_blessings or "", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(SW / 2, 27), Size = UDim2.fromOffset(40, 40), ZIndex = Z + 5 })
	stopB.label = text(face, { name = "Label", text = "Stop on", x = 4, y = 47, w = SW - 8, h = 24, size = 18, color = C.navy, z = Z + 5 })
	local badge = frame(wrap, { Name = "Count", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = WHITE, ZIndex = Z + 7, Visible = false })
	corner(badge, 16) grad3(badge, C.goldL, C.gold, C.orange) stroke(badge, 2, WHITE)
	stopB.badge = badge
	stopB.count = text(badge, { name = "N", text = "0", x = 0, y = -1, w = 32, h = 32, size = 17, color = WHITE, z = Z + 8, outline = hex("B4700E"), outlineW = 1.5 })
	local b = hit(wrap, "Hit", Z + 9)
	b.MouseButton1Down:Connect(function() tween(stopB.sc, 0.06, { Scale = 0.94 }) end)
	b.MouseButton1Up:Connect(function() tween(stopB.sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() tween(stopB.sc, 0.1, { Scale = 1 }) end)
	stopB.btn = b
end

-- ===== RIGHT COLUMN =====
local RX = LX + LW + 14
local RW = IW - RX - 14
local EQ = {}
do
	local _, face = card(panel, "EquippedCard", RX, RY, RW, 140, 24, WHITE, Z)
	EQ.g = grad(face, WHITE, WHITE)
	text(face, { name = "Caption", text = "EQUIPPED", x = 128, y = 18, w = RW - 140, h = 20, size = 15, color = C.slate, z = Z + 3, alignX = Enum.TextXAlignment.Left })
	local disc = frame(face, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(66, 70), Size = UDim2.fromOffset(100, 100), BackgroundColor3 = C.line,
		BackgroundTransparency = 0.8, ZIndex = Z + 2 })
	corner(disc, 50)
	EQ.disc, EQ.ring = disc, stroke(disc, 2, C.line, 0.4)
	EQ.icon = img(face, "", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(66, 68), Size = UDim2.fromOffset(92, 92), ZIndex = Z + 3 })
	EQ.name = text(face, { name = "EqName", text = "", x = 128, y = 40, w = RW - 140, h = 40, size = 30, color = C.navy, z = Z + 3, alignX = Enum.TextXAlignment.Left })
	EQ.rar = text(face, { name = "EqRarity", text = "", x = 129, y = 80, w = RW - 140, h = 24, size = 18, color = C.slate, z = Z + 3, alignX = Enum.TextXAlignment.Left })
end
local function updateEquipped()
	local cur = player:GetAttribute("CurrentKit")
	local kit
	for _, k in ipairs(kits) do if k.name == cur then kit = k break end end
	if kit then
		local col = rcol(kit.rarity)
		EQ.icon.Image = BL_ART[kit.name] or ART.ic_blessings
		EQ.disc.BackgroundColor3 = col EQ.ring.Color = col
		EQ.g.Color = ColorSequence.new(WHITE, lerp(col, WHITE, 0.9))
		EQ.name.Text = kit.name fitText(EQ.name, 30, 16, RW - 146)
		EQ.rar.Text = nice(kit.rarity) .. " blessing" EQ.rar.TextColor3 = rtext(kit.rarity)
	else
		EQ.icon.Image = ART.ic_blessings or ""
		EQ.disc.BackgroundColor3 = C.line EQ.ring.Color = C.line
		EQ.g.Color = ColorSequence.new(WHITE, WHITE)
		EQ.name.Text = "No blessing yet" fitText(EQ.name, 30, 16, RW - 146)
		EQ.rar.Text = "Roll to find one!" EQ.rar.TextColor3 = C.slate
	end
end
player:GetAttributeChangedSignal("CurrentKit"):Connect(updateEquipped)

-- PITY card (same counters, same thresholds as before: Legendary 100, Mythic 250)
local PITY = {
	{ attr = "LegendaryPityCounter", max = 100, rar = "LEGENDARY", label = "Legendary", name = "LegendaryPity" },
	{ attr = "MythicPityCounter", max = 250, rar = "MYTHICAL", label = "Mythic", name = "MythicPity" },
}
do
	local y = RY + 140 + 12
	local _, face = card(panel, "PityCard", RX, y, RW, 150, 24, WHITE, Z)
	text(face, { name = "PityTitle", text = "Pity", x = 20, y = 10, w = 120, h = 32, size = 25, color = C.navy, z = Z + 3, alignX = Enum.TextXAlignment.Left })
	text(face, { name = "PitySub", text = "guaranteed drops", x = RW - 220, y = 15, w = 200, h = 24, size = 16, color = C.faint, z = Z + 3, alignX = Enum.TextXAlignment.Right })
	for i, p in ipairs(PITY) do
		local py = 50 + (i - 1) * 48
		local col = rcol(p.rar)
		text(face, { name = p.name .. "Name", text = p.label, x = 20, y = py, w = 140, h = 22, size = 18, color = rtext(p.rar), z = Z + 3, alignX = Enum.TextXAlignment.Left })
		p.num = text(face, { name = p.name .. "Num", text = "0/" .. p.max, x = RW - 160, y = py, w = 140, h = 22, size = 18, color = C.navy, z = Z + 3, alignX = Enum.TextXAlignment.Right })
		local track = frame(face, { Name = p.name .. "Track", Position = UDim2.fromOffset(20, py + 24), Size = UDim2.fromOffset(RW - 40, 14), BackgroundColor3 = C.area, ZIndex = Z + 3 })
		corner(track, 7) stroke(track, 1.5, C.line)
		local fill = frame(track, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = Z + 4, ClipsDescendants = true })
		corner(fill, 7) grad3(fill, lerp(col, WHITE, 0.4), col, lerp(col, C.navy, 0.12), 0)
		local _, _, sp = shine(fill, Z + 5, 1.5, 2.6 + i * 0.7, 0, 7, 0.4)
		p.track, p.fill, p.playShine = track, fill, sp
	end
end

-- ODDS card (display only; mirrors KitHandler.luckWeight exactly, same as before)
local ODDS = { rows = {} }
ODDS.lw = function(k)
	local w = k.weight
	if player and player:GetAttribute("Pass_SuperLuck") and (k.rarity == "MYTHICAL" or k.rarity == "CELESTIAL") then w = w * 1.5 end
	if k.rarity == "LEGENDARY" or k.rarity == "MYTHICAL" or k.rarity == "CELESTIAL" then
		if player and player:GetAttribute("Pass_Luck2x") == true then w = w * 2 end
		if workspace:GetAttribute("GlobalLuck2x") == true then w = w * 2 end
	end
	return w
end
ODDS.orbOn = function() return player:GetAttribute("LuckOrbCharge") == true end
ODDS.snap = function()
	local total, acc = 0, {}
	-- v948: a waiting 2x Luck orb charge, the same maths as KitHandler.rollRandomKit (every rarity above Common x2, Common takes
	-- what is left; past 100 % Common goes to 0). Display only. Pity / potion rolls name their own tier (shown in the note instead).
	local cMul, nMul = 1, 1
	if ODDS.orbOn() then
		local Cw, Nw = 0, 0
		for _, k in ipairs(kits) do local w = ODDS.lw(k) if k.rarity == "COMMON" then Cw += w else Nw += w end end
		local T = Cw + Nw
		if Nw > 0 and Cw > 0 then
			if 2 * Nw >= T then nMul, cMul = T / Nw, 0 else nMul, cMul = 2, (T - 2 * Nw) / Cw end
		end
	end
	for _, k in ipairs(kits) do local w = ODDS.lw(k) * (k.rarity == "COMMON" and cMul or nMul) total += w acc[k.rarity] = (acc[k.rarity] or 0) + w end
	local out = {}
	for rar, w in pairs(acc) do out[rar] = (total > 0) and (w / total * 100) or 0 end
	return out
end
-- the plain numbers (no passes, no global luck): the "boost on" check compares against these
ODDS.plain = (function()
	local total, acc = 0, {}
	for _, k in ipairs(kits) do total += k.weight acc[k.rarity] = (acc[k.rarity] or 0) + k.weight end
	local out = {}
	for rar, w in pairs(acc) do out[rar] = w / total * 100 end
	return out
end)()
-- the server bumps the counters BEFORE the roll, so the NEXT roll is guaranteed at stored 249 (Mythic) / 99 (Legendary)
ODDS.guarantee = function()
	local r = nil
	if (player:GetAttribute("MythicPityCounter") or 0) >= 249 then r = "MYTHICAL"
	elseif (player:GetAttribute("LegendaryPityCounter") or 0) >= 99 then r = "LEGENDARY" end
	local luck = player:GetAttribute("RollLuck")
	if type(luck) == "string" and RANK[luck] and (not r or RANK[luck] > RANK[r]) then r = luck end
	return r
end
do
	local y = RY + 140 + 12 + 150 + 12
	local h = IH - y - 14
	local _, face = card(panel, "OddsCard", RX, y, RW, h, 24, WHITE, Z)
	text(face, { name = "OddsTitle", text = "Odds", x = 20, y = 10, w = 120, h = 32, size = 25, color = C.navy, z = Z + 3, alignX = Enum.TextXAlignment.Left })
	ODDS.note = text(face, { name = "OddsNote", text = "", x = 86, y = 15, w = RW - 106, h = 24, size = 16, color = C.faint, z = Z + 3, alignX = Enum.TextXAlignment.Right })
	local rowH = math.floor((h - 52 - 10) / 6)
	for i, rar in ipairs(rarityOrder) do
		local ry = 48 + (i - 1) * rowH
		local col = rcol(rar)
		local dot = frame(face, { Name = "Dot_" .. rar, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28, ry + rowH / 2), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = col, ZIndex = Z + 3 })
		corner(dot, 7)
		text(face, { name = "OddsName_" .. rar, text = nice(rar), x = 42, y = ry, w = 110, h = rowH, size = 18, color = C.navy, z = Z + 3, alignX = Enum.TextXAlignment.Left })
		local bw = RW - 150 - 20 - 84
		local track = frame(face, { Name = "OddsTrack_" .. rar, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(150, ry + rowH / 2), Size = UDim2.fromOffset(bw, 10), BackgroundColor3 = C.area, ZIndex = Z + 3 })
		corner(track, 5)
		local fill = frame(track, { Name = "Fill", Size = UDim2.fromScale(0.1, 1), BackgroundColor3 = col, ZIndex = Z + 4 })
		corner(fill, 5)
		local pct = text(face, { name = "OddsPct_" .. rar, text = "", x = RW - 20 - 80, y = ry, w = 80, h = rowH, size = 18, color = rtext(rar), z = Z + 3, alignX = Enum.TextXAlignment.Right })
		ODDS.rows[i] = { rar = rar, fill = fill, pct = pct }
	end
end
local function refreshOdds(anim)
	local cur = ODDS.snap()
	local boosted = false
	for _, rar in ipairs(rarityOrder) do if math.abs((cur[rar] or 0) - (ODDS.plain[rar] or 0)) > 1e-6 then boosted = true end end
	local g = ODDS.guarantee()
	for _, row in ipairs(ODDS.rows) do
		local p = cur[row.rar] or 0
		row.pct.Text = fmtPct(p)
		row.pct.TextColor3 = (p - (ODDS.plain[row.rar] or 0) > 1e-6 and not g) and C.goldD or rtext(row.rar) -- v948: boosted rows read gold
		local wv = math.clamp(math.sqrt(p / 100), 0.04, 1) -- square root so 0.1% still shows a sliver
		if anim and not K.reduced() then tween(row.fill, 0.4, { Size = UDim2.fromScale(wv, 1) }, Enum.EasingStyle.Quad) else row.fill.Size = UDim2.fromScale(wv, 1) end
	end
	if g then ODDS.note.Text = "Next roll: " .. nice(g) .. "!" ODDS.note.TextColor3 = rtext(g)
	elseif ODDS.orbOn() then ODDS.note.Text = "2x Luck orb: next roll!" ODDS.note.TextColor3 = C.goldD
	elseif boosted then ODDS.note.Text = "Luck boost on!" ODDS.note.TextColor3 = C.goldD
	else ODDS.note.Text = "per roll" ODDS.note.TextColor3 = C.faint end
end
refreshOdds(false)
for _, a in ipairs({ "Pass_Luck2x", "Pass_SuperLuck", "LegendaryPityCounter", "MythicPityCounter", "RollLuck", "LuckOrbCharge" }) do
	player:GetAttributeChangedSignal(a):Connect(function() refreshOdds(true) end)
end
workspace:GetAttributeChangedSignal("GlobalLuck2x"):Connect(function() refreshOdds(true) end)

-- ===== reveal FX (all pooled, built once) =====
local FXL = { sparks = {} }
do
	FXL.layer = frame(panel, { Name = "RevealFX", Size = UDim2.fromScale(1, 1), ZIndex = Z + 30 })
	for i = 1, 18 do
		FXL.sparks[i] = img(FXL.layer, SPARK, { Name = "Spark" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(26, 26), ImageColor3 = WHITE, ZIndex = Z + 31, Visible = false })
	end
	-- the big banner (Legendary+), centred on the reel
	local bw = frame(panel, { Name = "Banner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LX + LW / 2, RY + RH / 2), Size = UDim2.fromOffset(560, 130), ZIndex = Z + 40, Visible = false })
	FXL.bsc = new("UIScale", { Scale = 1 }, bw)
	FXL.brays = img(bw, RAYS, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 640), ImageTransparency = 0.4, ZIndex = Z + 40 })
	local bs = frame(bw, { Name = "BoxShadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 8), Size = UDim2.fromOffset(520, 110), BackgroundColor3 = C.navy, BackgroundTransparency = 0.85, ZIndex = Z + 41 })
	corner(bs, 55)
	local box = frame(bw, { Name = "Box", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 110), BackgroundColor3 = WHITE, ZIndex = Z + 42 })
	corner(box, 55)
	FXL.bstroke = stroke(box, 4, C.gold)
	FXL.box, FXL.boxShadow = box, bs
	FXL.btext = text(bw, { name = "BannerText", text = "", anchor = Vector2.new(0.5, 0.5), x = 0, y = 0, w = 520, h = 110, size = 72, color = WHITE, z = Z + 43, outline = C.navy, outlineW = 3 })
	FXL.btext.Position = UDim2.new(0.5, 0, 0.5, -2)
	FXL.bgrad = new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, C.gold) }, FXL.btext)
	FXL.banner = bw
end
local RAINBOW = { hex("FF5A5A"), hex("FFB13B"), hex("FFE23A"), hex("3BD6C6"), hex("3BC8FF"), hex("8F6BFF"), hex("FF6FD8") }
local revealToken = 0
local function hideBanner() revealToken += 1 FXL.banner.Visible = false end
local function sparkBurst(n, col, cx, cy, spread)
	for i = 1, math.min(n, #FXL.sparks) do
		local s = FXL.sparks[i]
		local a = (i / n) * math.pi * 2 + math.random() * 0.5
		local d = spread * (0.6 + math.random() * 0.6)
		local sz = math.random(18, 34)
		s.ImageColor3 = (i % 3 == 0) and WHITE or lerp(col, WHITE, 0.25)
		s.Position = UDim2.fromOffset(cx, cy)
		s.Size = UDim2.fromOffset(sz, sz)
		s.Rotation = math.random(0, 90)
		s.ImageTransparency = 0
		s.Visible = true
		tween(s, 0.55 + math.random() * 0.25, { Position = UDim2.fromOffset(cx + math.cos(a) * d, cy + math.sin(a) * d * 0.7), ImageTransparency = 1,
			Rotation = s.Rotation + 120, Size = UDim2.fromOffset(sz * 0.4, sz * 0.4) }, Enum.EasingStyle.Quad)
	end
end
local function reveal(kit, got)
	revealToken += 1
	local my = revealToken
	local rk = RANK[kit.rarity] or 1
	local col = rcol(kit.rarity)
	local wt = tiles[REEL_WIN_INDEX]
	local red = K.reduced()
	wt.st.Color = col wt.st.Thickness = 4
	REEL.selStroke.Color = col
	if not red then
		wt.sc.Scale = 1.16 tween(wt.sc, 0.3, { Scale = 1.03 }, Enum.EasingStyle.Back)
		-- rings: 1 (Common/Rare), 2 (Epic/Legendary), 3 (Mythical+)
		local nr = rk >= 5 and 3 or (rk >= 3 and 2 or 1)
		for i = 1, nr do
			local r = REEL.rings[i]
			r.st.Color = lerp(col, WHITE, 0.1)
			r.st.Transparency = 0.05
			r.st.Thickness = 6
			r.o.Size = UDim2.fromOffset(ITEM_W, ITEM_W)
			r.o.Visible = true
			task.delay((i - 1) * 0.12, function()
				if my ~= revealToken then return end
				local d = ITEM_W * (1.8 + rk * 0.35 + i * 0.3)
				tween(r.o, 0.55, { Size = UDim2.fromOffset(d, d) }, Enum.EasingStyle.Quad)
				tween(r.st, 0.55, { Transparency = 1, Thickness = 1 }, Enum.EasingStyle.Quad)
			end)
		end
		-- sparks: 0 / 4 / 8 / 12 / 16 / 18 (pooled)
		local ns = ({ 0, 4, 8, 12, 16, 18 })[rk] or 0
		if ns > 0 then sparkBurst(ns, col, LX + LW / 2, RY + RH / 2, 140 + rk * 30) end
	end
	-- reel flash + centre glow + rays in the rarity colour
	REEL.flash.BackgroundColor3 = col
	REEL.flash.BackgroundTransparency = rk >= 3 and 0.55 or 0.8
	tween(REEL.flash, rk >= 3 and 0.7 or 0.4, { BackgroundTransparency = 1 })
	REEL.glow.ImageColor3 = col REEL.rays.ImageColor3 = col
	REEL.glow.ImageTransparency = rk >= 3 and 0.35 or 0.6
	REEL.rays.ImageTransparency = rk >= 4 and 0.6 or (rk >= 3 and 0.75 or 0.86)
	tween(REEL.glow, 1.6, { ImageTransparency = 0.75, ImageColor3 = C.gold })
	tween(REEL.rays, 1.8, { ImageTransparency = 0.9, ImageColor3 = C.gold })
	REEL.boost = rk >= 4 and 1.6 or (rk >= 3 and 0.7 or 0.2)
	-- the panel edge glows Epic+
	if rk >= 3 and panelStroke then
		panelStroke.Color = col panelStroke.Thickness = rk >= 5 and 7 or 5
		tween(panelStroke, rk >= 4 and 1.6 or 0.9, { Thickness = 2, Color = C.line })
	end
	if rk >= 3 and not red then
		pcall(function()
			local ap, as = REEL.face.AbsolutePosition, REEL.face.AbsoluteSize
			ctx.fx:burst(ctx.overlay, SPARK, ap + as / 2, fitK())
		end)
	end
	if rk >= 4 or got then
		local word = ({ [4] = "LEGENDARY!", [5] = "MYTHICAL!!", [6] = "CELESTIAL!!!" })[rk] or "WOW!"
		if got then word = "GOT " .. string.upper(kit.name) .. "!" end -- v948: Auto Roll found a picked blessing
		local bts = 72
		while bts > 34 and K.textW(word, bts) > 590 do bts -= 2 end
		FXL.btext.TextSize = bts
		FXL.btext.Text = word
		local bwid = math.min(700, K.textW(word, bts) + 110)
		FXL.box.Size = UDim2.fromOffset(bwid, 110) FXL.boxShadow.Size = UDim2.fromOffset(bwid, 110) FXL.btext.Size = UDim2.fromOffset(bwid, 110)
		FXL.bstroke.Color = col
		FXL.bgrad.Color = rk >= 6 and K.seq(RAINBOW, { 0, 0.17, 0.33, 0.5, 0.67, 0.83, 1 }) or ColorSequence.new(lerp(col, WHITE, 0.45), lerp(col, C.navy, 0.05))
		FXL.brays.ImageColor3 = col
		FXL.brays.ImageTransparency = 0.35
		FXL.btext.TextTransparency = 0
		FXL.box.BackgroundTransparency = 0 FXL.bstroke.Transparency = 0 FXL.boxShadow.BackgroundTransparency = 0.85
		FXL.banner.Visible = true
		if not red then
			FXL.bsc.Scale = 2.2
			tween(FXL.bsc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			tween(FXL.brays, 2.4, { Rotation = FXL.brays.Rotation + 160 }, Enum.EasingStyle.Linear)
			if rk >= 6 then
				task.spawn(function() -- Celestial types itself in, 40 ms a letter
					for i = 1, #word do
						if my ~= revealToken then return end
						FXL.btext.Text = string.sub(word, 1, i)
						task.wait(0.04)
					end
				end)
				task.spawn(function() -- the reel flashes through the rainbow once
					for _, c in ipairs(RAINBOW) do
						if my ~= revealToken then return end
						REEL.flash.BackgroundColor3 = c REEL.flash.BackgroundTransparency = 0.6
						tween(REEL.flash, 0.22, { BackgroundTransparency = 0.85 })
						task.wait(0.2)
					end
					if my == revealToken then tween(REEL.flash, 0.5, { BackgroundTransparency = 1 }) end
				end)
			end
		else
			FXL.bsc.Scale = 1
		end
		task.delay(got and 2.6 or (rk >= 5 and 1.9 or 1.4), function()
			if my ~= revealToken then return end
			tween(FXL.btext, 0.3, { TextTransparency = 1 })
			tween(FXL.brays, 0.3, { ImageTransparency = 1 })
			tween(FXL.box, 0.3, { BackgroundTransparency = 1 })
			tween(FXL.bstroke, 0.3, { Transparency = 1 })
			tween(FXL.boxShadow, 0.3, { BackgroundTransparency = 1 })
			task.delay(0.32, function() if my == revealToken then FXL.banner.Visible = false end end)
		end)
	end
	-- a bigger sound for rarer rolls (SOPAudio.reveal: Epic chime, Legendary bell, Mythical stinger, Celestial both), same as before
	local revealed = false
	pcall(function() local m = RS:FindFirstChild("SOPAudio") if m then revealed = require(m).reveal(rk) == true end end)
	if not revealed then
		if rk >= 4 then K.sfx("Rare", 0.7) elseif rk >= 2 then K.sfx("Success", 0.5) else K.sfx("Claim", 0.4) end
	end
end
local function applyKit(kit)
	local col = rcol(kit.rarity)
	RES.tag.Visible = true
	RES.tagT.Text = nice(kit.rarity)
	RES.tagG.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, lerp(col, WHITE, 0.3)), ColorSequenceKeypoint.new(0.5, col), ColorSequenceKeypoint.new(1, lerp(col, C.navy, 0.15)) })
	RES.tagShine((RANK[kit.rarity] or 1) >= 4)
	RES.newTag.Visible = kit.isNew == true
	if kit.isNew and not K.reduced() then RES.newSc.Scale = 0.2 tween(RES.newSc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end
	-- "<name>!" first: SOPBlessingCutscenes waits for exactly that start
	setResult(kit.name .. "!", rtext(kit.rarity), kit.desc)
	RES.icon.Image = BL_ART[kit.name] or ART.ic_blessings
	RES.disc.BackgroundColor3 = col RES.ring.Color = col
	RES.g.Color = ColorSequence.new(WHITE, lerp(col, WHITE, 0.88))
	RES.stroke.Color = col
	tween(RES.stroke, 1.2, { Color = lerp(col, WHITE, 0.55) })
	if not K.reduced() then
		RES.iconSc.Scale = 0.3 tween(RES.iconSc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		RES.nameSc.Scale = 0.7 tween(RES.nameSc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

-- ===== sounds: the game's own Click sfx as the reel tick (no new audio; the name ReelTick is what SoundSystem mutes) =====
local TICK = { pool = {}, idx = 0, last = -1 }
pcall(function() local SM = require(RS:WaitForChild("SoundManager", 2)) TICK.id = SM and SM.SFX and SM.SFX.Click end)
if TICK.id then for i = 1, 4 do TICK.pool[i] = new("Sound", { Name = "ReelTick", SoundId = TICK.id, Volume = 0.22 }, gui) end end
local clock = 0
local function tick(speedFrac)
	if #TICK.pool == 0 or clock - TICK.last < 0.05 then return end
	TICK.last = clock
	TICK.idx = TICK.idx % #TICK.pool + 1
	local s = TICK.pool[TICK.idx]
	s.Volume = 0.22 * (player:GetAttribute("GameVolume") or 1)
	s.PlaybackSpeed = 0.9 + 0.35 * (speedFrac or 0) + math.random() * 0.05
	pcall(function() s:Play() end)
end

-- ===== state =====
local function ownsFast() return player:GetAttribute("Pass_FastRoll") == true or player:GetAttribute("Pass_FastRollPass") == true end
local function ownsAuto() return player:GetAttribute("Pass_FastRoll") == true or player:GetAttribute("Pass_AutoRoll") == true end
local ST = { busy = false, auto = false, queued = false, n = 0, best = nil }
-- v948 Auto Roll "Stop on" picks (AR is declared with the controls row). Saved as names joined by "," (SOPSettings_v1 AutoStopOn).
AR.byName = {}
for _, k in ipairs(kits) do AR.byName[k.name] = k end
function AR.nSel() local n = 0 for nm in pairs(AR.sel) do if AR.byName[nm] then n += 1 end end return n end
function AR.str()
	local list = {}
	for _, k in ipairs(kits) do if AR.sel[k.name] then list[#list + 1] = k.name end end
	return table.concat(list, ",")
end
function AR.refreshBadge()
	local n = AR.nSel()
	stopB.badge.Visible = n > 0
	stopB.count.Text = tostring(n)
	stopB.st.Color = n > 0 and lerp(C.gold, WHITE, 0.35) or C.line
end
function AR.load()
	local v = player:GetAttribute("AutoStopOn")
	if type(v) ~= "string" or v == AR.savedStr then return end
	AR.sel = {}
	for nm in string.gmatch(v, "[^,]+") do if AR.byName[nm] then AR.sel[nm] = true end end
	AR.savedStr = v
	AR.refreshBadge()
end
function AR.save()
	local v = AR.str()
	AR.savedStr = v
	local r = RS:FindFirstChild("SOPSettingsSet")
	if r and r:IsA("RemoteEvent") then pcall(function() r:FireServer("AutoStopOn", v) end) end
	AR.refreshBadge()
end
function AR.hits(kit)
	if AR.fallback then return (RANK[kit.rarity] or 1) >= 4 end
	return AR.sel[kit.name] == true
end
function AR.stopsOn()
	if AR.fallback then return "Legendary or better" end
	local n = AR.nSel()
	if n == 1 then for nm in pairs(AR.sel) do if AR.byName[nm] then return nm end end end
	return n .. " selected"
end
AR.load()
player:GetAttributeChangedSignal("AutoStopOn"):Connect(function() if not (AR.picker and AR.picker.root.Visible) then AR.load() end end)
-- what the player owns (the same InventoryUpdate the Blessings screen reads): NEW! on the result + "Owned" in the picker
task.spawn(function()
	local inv = RS:WaitForChild("InventoryUpdate", 10)
	if not (inv and inv:IsA("RemoteEvent")) then return end
	inv.OnClientEvent:Connect(function(a, data)
		if a == "FullKitList" and type(data) == "table" then
			AR.owned = {}
			for nm in pairs(data) do AR.owned[nm] = true end
			AR.invLoaded = true
		elseif a == "KitAdded" and type(data) == "string" then
			AR.owned[data] = true
		end
		if AR.refreshOwned then AR.refreshOwned() end
	end)
	task.wait(8) -- the other screens ask at join (the server allows 4 asks per 5 s); ask once more only if nothing came
	if not AR.invLoaded then local r = RS:FindFirstChild("RequestInventory") if r then pcall(function() r:FireServer() end) end end
end)
local function fastOn() return ownsFast() and player:GetAttribute("RollFastOn") == true end
local function refreshToggles(instant)
	fastT.set(fastOn(), not ownsFast(), instant)
	if not ownsAuto() then ST.auto = false end
	autoT.set(ST.auto, not ownsAuto(), instant)
end
local function updateLeft()
	local old = UI.balNum.Text
	UI.balNum.Text = K.format(player:GetAttribute("Rolls") or 0)
	fitText(UI.balNum, 28, 16, 110)
	if old ~= UI.balNum.Text and gui.Enabled and not K.reduced() then
		UI.balNum.TextColor3 = C.goldD
		tween(UI.balNum, 0.5, { TextColor3 = C.navy })
	end
end
local function updatePity()
	for _, p in ipairs(PITY) do
		local n = math.max(0, math.floor(player:GetAttribute(p.attr) or 0))
		local shown = math.min(n, p.max) -- an old counter above the threshold reads full (the next roll pays it out)
		p.num.Text = string.format("%d/%d", shown, p.max)
		local f = shown / p.max
		if gui.Enabled and not K.reduced() then tween(p.fill, 0.35, { Size = UDim2.fromScale(f, 1) }, Enum.EasingStyle.Quad) else p.fill.Size = UDim2.fromScale(f, 1) end
		p.full = n >= p.max - 1
		if not p.full then p.track.BackgroundColor3 = C.area end
		p.playShine(gui.Enabled and f > 0.02)
	end
end
local function updateSession()
	if ST.auto then -- v948: the live Auto Roll line
		UI.session.Text = "Auto rolling... " .. AR.count .. (AR.count == 1 and " roll" or " rolls") .. "  ·  stops on: " .. AR.stopsOn()
		fitText(UI.session, 19, 12, UI.session.Size.X.Offset)
		UI.session.TextColor3 = C.goldD
		return
	end
	if ST.n == 0 then UI.session.Text = "" return end
	local t = ST.n .. (ST.n == 1 and " roll" or " rolls")
	if ST.best then t = t .. "  /  best: " .. ST.best.name end
	UI.session.Text = t
	fitText(UI.session, 19, 13, UI.session.Size.X.Offset)
	UI.session.TextColor3 = (ST.best and (RANK[ST.best.rarity] or 1) >= 3) and rtext(ST.best.rarity) or C.slate
end
refreshToggles(true) updateLeft() updatePity() updateEquipped() AR.refreshBadge()
for _, a in ipairs({ "Pass_FastRoll", "Pass_FastRollPass", "Pass_AutoRoll", "RollFastOn" }) do
	player:GetAttributeChangedSignal(a):Connect(function() refreshToggles(false) end)
end
player:GetAttributeChangedSignal("Rolls"):Connect(updateLeft)
for _, p in ipairs(PITY) do player:GetAttributeChangedSignal(p.attr):Connect(updatePity) end

-- ===== the ambience loop: only while the screen is open; nothing moves with Reduced Motion =====
local spin = { on = false, x0 = 0, last = 0 }
local function step(dt)
	clock += dt
	REEL.boost = math.max(0, REEL.boost - dt * 1.1)
	REEL.rays.Rotation = (REEL.rays.Rotation + dt * (6 + REEL.boost * 40)) % 360
	local b = math.sin(clock * 3) * 2
	REEL.pointers[0].o.Position = UDim2.new(0.5, 0, 0, 2 + b)
	REEL.pointers[1].o.Position = UDim2.new(0.5, 0, 1, -2 - b)
	-- the Roll button breathes a soft gold glow while it is ready
	rollB.glow.ImageTransparency = (ST.busy or ST.auto) and 0.85 or (0.7 + 0.14 * math.sin(clock * 2.4))
	for _, p in ipairs(PITY) do
		if p.full then p.track.BackgroundColor3 = lerp(C.area, rcol(p.rar), 0.25 + 0.2 * math.sin(clock * 5)) end
	end
	if spin.on then
		local x = strip.Position.X.Offset
		local idx = math.floor((spin.x0 - x) / STEP)
		if idx ~= spin.last then
			local v = math.abs(x - (spin.prevX or x)) / math.max(dt, 1e-3)
			spin.last = idx
			tick(math.clamp(v / 4000, 0, 1))
			for side = 0, 1 do
				REEL.pointers[side].sc.Scale = 1.25
				tween(REEL.pointers[side].sc, 0.12, { Scale = 1 })
			end
		end
		spin.prevX = x
	end
end
local loopConn
local function startLoop()
	if loopConn or K.reduced() then return end
	loopConn = RunService.RenderStepped:Connect(step)
end
local function stopLoop()
	if loopConn then loopConn:Disconnect() loopConn = nil end
end

-- reel timing (v949, the owner Nov 9): NORMAL 4.0 s, FAST 2.0 s; Auto follows the Fast toggle, read fresh on every roll
local DUR = { normal = 4.0, fast = 2.0 }
local function reelCurve(u)
	u = math.clamp(u, 0, 1)
	local r = 1 - u
	return 0.7 * (1 - r ^ 6) + 0.3 * (1 - r ^ 2.2)
end
local spinConn
local function spinReel(winningKit, mode)
	REEL.sel.Visible = false
	fillStrip(winningKit, REEL_WIN_INDEX)
	local s0 = math.ceil(REEL_W / 2 / STEP) + 1
	local x0 = REEL_W / 2 - ITEM_W / 2 - (s0 - 1) * STEP
	local lean = (math.random() * 0.5 + 0.12) * ITEM_W * 0.5
	if lastTease[REEL_WIN_INDEX + 1] then lean = -lean elseif not lastTease[REEL_WIN_INDEX - 1] and math.random() < 0.5 then lean = -lean end
	local x1 = targetX() + lean
	strip.Position = UDim2.new(0, x0, 0.5, 0)
	spin.on, spin.x0, spin.last, spin.prevX = true, x0, 0, x0
	if mode == "auto" then mode = fastOn() and "fast" or "normal" end -- v949: auto = 4.0 s, or 2.0 s with Fast on (flip mid-auto -> next roll)
	local dur = DUR[mode] or DUR.normal
	local el = 0
	if spinConn then spinConn:Disconnect() end
	spinConn = RunService.RenderStepped:Connect(function(dt)
		el += dt
		strip.Position = UDim2.new(0, x0 + (x1 - x0) * reelCurve(el / dur), 0.5, 0)
	end)
	task.wait(dur)
	if spinConn then spinConn:Disconnect() spinConn = nil end
	spin.on = false
	strip.Position = UDim2.new(0, x1, 0.5, 0)
	-- landing: the strip settles onto the pointer, the highlight pops onto the winning card
	tween(strip, 0.22, { Position = UDim2.new(0, targetX(), 0.5, 0) }, Enum.EasingStyle.Back)
	REEL.sel.Visible = true
	if not K.reduced() then
		REEL.selScale.Scale = 1.25 tween(REEL.selScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

-- a waiting luck potion shows on the result line (same as before)
local function showLuck()
	if ST.busy then return end
	local l = player:GetAttribute("RollLuck")
	if type(l) == "string" and RANK[l] then
		RES.tag.Visible = false
		RES.newTag.Visible = false
		setResult("Luck: " .. nice(l) .. " next roll!", rtext(l), "Your luck potion is ready. Roll to use it!")
	end
end
player:GetAttributeChangedSignal("RollLuck"):Connect(showLuck)

local performRoll
local function setRollLabel(s)
	rollB.set(s)
	rollB.setLook(s == "Roll" and "gold" or "sky")
end
local function pulsePlus()
	if not K.reduced() then UI.plusScale.Scale = 1.35 tween(UI.plusScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back) end
end
-- a blessing cutscene (SOPBlessingCutscenes) is on screen: it closes this screen for its length and reopens it after
local function cutscenePlaying()
	local pgui = player:FindFirstChildOfClass("PlayerGui")
	local cs = pgui and pgui:FindFirstChild("SOPBlessingCutscene")
	return cs ~= nil and cs:GetAttribute("Playing") ~= nil
end
-- v95x CUTSCENE FIRST: will this roll play a blessing cutscene? (the same rule as SOPBlessingCutsceneServer: Legendary+ and a scene)
local CS_HIGH = { LEGENDARY = true, MYTHICAL = true, CELESTIAL = true }
local function csExpected(kit)
	if not (kit and CS_HIGH[kit.rarity]) then return false end
	if player:GetAttribute("InRound") == true then return false end
	local ok, has = pcall(function()
		local pgui = player:FindFirstChildOfClass("PlayerGui")
		if not (pgui and pgui:FindFirstChild("SOPBlessingCutscene")) then return false end
		local ps = player:FindFirstChild("PlayerScripts")
		local eng = ps and ps:FindFirstChild("SOPBlessingCutscenes")
		if not eng then return true end -- (PlayerScripts children are not always visible to a GUI script: trust the gui)
		return eng:FindFirstChild((string.gsub(kit.name, "%s", ""))) ~= nil
	end)
	return ok and has == true
end
local function csArming(name)
	local pgui = player:FindFirstChildOfClass("PlayerGui")
	local cs = pgui and pgui:FindFirstChild("SOPBlessingCutscene")
	return cs ~= nil and cs:GetAttribute("Arming") == name
end
-- spin, white the reel out, hand over to the cutscene, wait for it to close, land on the blessing. true = the cutscene played.
local function csSpin(winningKit, mode)
	REEL.sel.Visible = false
	fillStrip(winningKit, REEL_WIN_INDEX)
	local s0 = math.ceil(REEL_W / 2 / STEP) + 1
	local x0 = REEL_W / 2 - ITEM_W / 2 - (s0 - 1) * STEP
	local x1 = targetX()
	strip.Position = UDim2.new(0, x0, 0.5, 0)
	spin.on, spin.x0, spin.last, spin.prevX = true, x0, 0, x0
	if mode == "auto" then mode = fastOn() and "fast" or "normal" end
	local dur = DUR[mode] or DUR.normal
	local el = 0
	if spinConn then spinConn:Disconnect() end
	spinConn = RunService.RenderStepped:Connect(function(dt)
		el += dt
		strip.Position = UDim2.new(0, x0 + (x1 - x0) * reelCurve(el / dur), 0.5, 0)
	end)
	task.wait(dur * 0.55)
	-- white-out: the reel is still flying, nothing on it can be read; the cutscene takes the screen from here
	REEL.flash.BackgroundColor3 = WHITE
	REEL.flash.BackgroundTransparency = 0.6
	tween(REEL.flash, 0.15, { BackgroundTransparency = 0 })
	pcall(function() gui:SetAttribute("SOPCutsceneGo", winningKit.name .. "#" .. string.format("%.3f", os.clock())) end)
	local t0 = os.clock()
	local started = false
	while true do
		if cutscenePlaying() then started = true break end
		local limit = csArming(winningKit.name) and 8 or 2.5
		if os.clock() - t0 > limit then break end
		task.wait(0.05)
	end
	if started then
		if spinConn then spinConn:Disconnect() spinConn = nil end
		spin.on = false
		local t1 = os.clock()
		while cutscenePlaying() and os.clock() - t1 < 900 do task.wait(0.05) end
		strip.Position = UDim2.new(0, x1, 0.5, 0)
	else
		-- no cutscene came (the server skipped it): finish the spin quickly from where it is
		local left = math.max(0, dur - el)
		dur = el + math.min(left, 0.9)
		task.wait(math.min(left, 0.9))
		if spinConn then spinConn:Disconnect() spinConn = nil end
		spin.on = false
		strip.Position = UDim2.new(0, x1, 0.5, 0)
	end
	pcall(function() gui:SetAttribute("SOPCutsceneGo", nil) end)
	REEL.sel.Visible = true
	tween(REEL.flash, started and 0.35 or 0.25, { BackgroundTransparency = 1 })
	if not K.reduced() then
		REEL.selScale.Scale = 1.25 tween(REEL.selScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	return started
end
local function stopAuto(msg, keepPause)
	if not keepPause then AR.paused = false end
	if ST.auto then
		ST.auto = false
		AR.tok += 1 -- ends the chain: a roll on screen finishes, nothing starts after it
		autoT.set(false, not ownsAuto())
		setRollLabel(ST.busy and "Rolling..." or "Roll")
		if msg then ctx.toast(msg, C.navy) end
	end
	updateSession()
end
-- v948: Auto starts NOW (or straight after the roll on screen). Same server roll, reel 4.0 s (2.0 s with Fast on), one chain per run.
local function startAuto(resume)
	if player:GetAttribute("InRound") == true then ctx.toast("Auto Roll works in the lobby only", C.navy) return false end
	if player:GetAttribute("AFKWanted") == true then ctx.toast("Turn AFK Mode off to Auto Roll", C.navy) return false end
	if not ST.busy and (player:GetAttribute("Rolls") or 0) <= 0 then
		ctx.toast("Out of rolls! Tap the + to get more!", C.navy)
		pulsePlus()
		return false
	end
	ST.auto = true
	ST.queued = false
	AR.tok += 1
	AR.paused = false
	if not resume then AR.count = 0 end
	autoT.set(true, false)
	updateSession()
	if not resume then ctx.toast("Auto Roll on: stops on " .. AR.stopsOn(), C.navy) end
	if ST.busy then setRollLabel("Stop Auto") -- the roll on screen finishes, then Auto carries straight on
	else task.spawn(performRoll, "auto") end
	return true
end
function AR.got(kit)
	local n = AR.count
	stopAuto(nil)
	ctx.toast("Got " .. kit.name .. "! Auto Roll stopped after " .. n .. (n == 1 and " roll." or " rolls."), C.navy)
	K.sfx("Claim", 0.6)
	pcall(function() -- the v944 feel layer on top of SOPFeelRolls' rarity burst: a gold confetti rain + a gold edge glow
		local m = RS:FindFirstChild("SOPFeelCore")
		local F = m and require(m)
		if not F then return end
		task.delay(0.35, function()
			pcall(function()
				F.confetti(50, nil, { C.gold, C.goldL, WHITE, rcol(kit.rarity) }, { life = 1.6 })
				F.edge(C.gold, 0.5, 1.1, 0.4)
			end)
		end)
	end)
end
performRoll = function(mode)
	if ST.busy then return end
	if mode == "auto" and not ST.auto then return end
	if mode == "auto" and (player:GetAttribute("Rolls") or 0) <= 0 then -- never asks the server without a roll to spend
		stopAuto("Out of rolls! Auto Roll stopped after " .. AR.count .. (AR.count == 1 and " roll." or " rolls."))
		pulsePlus()
		return
	end
	ST.busy = true
	ST.queued = false
	setRollLabel(ST.auto and "Stop Auto" or "Rolling...")
	local remote = RS:FindFirstChild("PerformRoll")
	if not remote then ST.busy = false setRollLabel("Roll") return end
	if FXL.banner.Visible then hideBanner() end
	K.sfx("Roll", 0.5)
	local before = AR.invLoaded and table.clone(AR.owned) or nil
	local result = nil
	local ok = pcall(function() result = remote:InvokeServer() end)
	if not ok or not result then
		ST.busy = false
		ST.queued = false
		setRollLabel("Roll")
		updateLeft()
		if (player:GetAttribute("Rolls") or 0) <= 0 then
			ctx.toast("Out of rolls! Tap the + to get more!", C.navy)
			pulsePlus()
			stopAuto()
		else
			stopAuto(ST.auto and "Auto Roll stopped: can't roll right now" or nil)
		end
		return
	end
	local picked
	for _, k in ipairs(kits) do
		if k.name == result.name then picked = { name = k.name, rarity = result.rarity or k.rarity, desc = k.desc, weight = k.weight } break end
	end
	if not picked then picked = { name = tostring(result.name), rarity = result.rarity or "COMMON", desc = "", weight = 1 } end
	picked.isNew = before ~= nil and before[picked.name] ~= true
	if ST.auto then AR.count += 1 end
	local target = ST.auto and AR.hits(picked)
	local csPlayed = false
	-- the show runs in a pcall, so an error in the reel/reveal can never leave the machine stuck on "Rolling..."
	local okShow, errShow = pcall(function()
		updateLeft()
		if csExpected(picked) then
			-- v95x: the cutscene plays FIRST (it closes this screen and reopens it); the reveal below runs the moment it closes
			csPlayed = csSpin(picked, mode)
		else
			spinReel(picked, mode)
		end
		target = (ST.auto or (csPlayed and AR.paused)) and AR.hits(picked) -- Auto may have been switched off (or on) while the reel ran; a cutscene only PAUSES it
		applyKit(picked)
		reveal(picked, target)
		pushRecent(picked)
		local rk = RANK[picked.rarity] or 1
		ST.n += 1
		if not ST.best or rk > (RANK[ST.best.rarity] or 0) then ST.best = picked end
		updateSession()
		if target then AR.got(picked) end
		task.wait(rk >= 3 and 0.45 or 0.25)
	end)
	if not okShow then warn("[RollView] roll show failed: " .. tostring(errShow)) stopAuto() ST.queued = false end
	ST.busy = false
	if ST.auto then
		setRollLabel("Stop Auto")
		local tok = AR.tok
		-- a Legendary+ roll plays its blessing cutscene a moment later: hold, so Auto never rolls underneath it
		task.wait(((RANK[picked.rarity] or 1) >= 4 and not csPlayed) and 2.2 or 0.3) -- v95x: a cutscene that already played is over
		if ST.auto and AR.tok == tok and gui.Enabled and not ST.busy and not cutscenePlaying() then performRoll("auto") end
	else
		setRollLabel("Roll")
		if ST.queued and gui.Enabled then
			ST.queued = false
			performRoll(fastOn() and "fast" or "normal")
		end
	end
end

local function promptPass(key)
	local ok, products = pcall(function() return require(RS:WaitForChild("ShopProducts")) end)
	local gid = 0
	if ok and products and products.GamePasses and products.GamePasses[key] then gid = products.GamePasses[key].gamepassId or 0 end
	if gid > 0 then MarketplaceService:PromptGamePassPurchase(player, gid) end
end

-- Roll: tap = roll; a tap while the reel spins queues ONE more roll (same server timing, no skipping)
rollB.btn.Activated:Connect(function()
	if ST.auto then stopAuto("Auto Roll off") return end -- v948: while Auto runs the big button reads "Stop Auto"
	if ST.busy then
		if not ST.queued then ST.queued = true setRollLabel("Next!") end
		return
	end
	performRoll(fastOn() and "fast" or "normal")
end)
fastT.btn.Activated:Connect(function()
	if not ownsFast() then promptPass("FastRollPass") return end
	player:SetAttribute("RollFastOn", not (player:GetAttribute("RollFastOn") == true))
	fastT.set(fastOn(), false)
	K.sfx("Click", 0.4)
end)
autoT.btn.Activated:Connect(function()
	if not ownsAuto() then promptPass("AutoRoll") return end
	if ST.auto then
		stopAuto()
	elseif AR.nSel() > 0 then
		AR.fallback = false
		startAuto(false)
	else
		AR.show() -- nothing picked yet: the picker first, its Start button starts Auto
	end
	K.sfx("Click", 0.4)
end)
stopB.btn.Activated:Connect(function() AR.show() K.sfx("Click", 0.4) end)

-- ===== v948 STOP-ON PICKER (built on first open; sits over the roll panel inside the same scaled pop) =====
local function focusRing(b, r) -- console: a gold ring with a navy inner line (same as the Settings screen)
	local ring = new("Frame", { Name = "SOPFocus", BackgroundTransparency = 1, Size = UDim2.new(1, 12, 1, 12), Position = UDim2.fromOffset(-6, -6) })
	new("UICorner", { CornerRadius = UDim.new(0, (r or 18) + 6) }, ring)
	new("UIStroke", { Thickness = 4, Color = C.gold, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
	local inner = new("Frame", { Name = "Inner", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4) }, ring)
	new("UICorner", { CornerRadius = UDim.new(0, (r or 18) + 2) }, inner)
	new("UIStroke", { Thickness = 1.5, Color = C.navy, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inner)
	b.SelectionImageObject = ring
end
function AR.build()
	if AR.picker then return AR.picker end
	local P = { cards = {}, chips = {} }
	AR.picker = P
	local PZ = 50 -- under the panel toast (60)
	local phone = require(RS:WaitForChild("DeviceProfile")).IsPhone == true
	local small = phone and 17 or 15 -- phone text floor (the phone pass raised panel text to 18 design px)
	local root = new("TextButton", { Name = "StopOnPicker", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.25, Text = "", AutoButtonColor = false, Selectable = false, ZIndex = PZ, Visible = false }, pop)
	corner(root, 29)
	P.root = root
	local cardW = frame(root, { Name = "Sheet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -36, 1, -28), ZIndex = PZ + 1 })
	P.sc = new("UIScale", { Scale = 1 }, cardW)
	local sh = frame(cardW, { Name = "Shadow", Position = UDim2.fromOffset(0, 8), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.88, ZIndex = PZ + 1 })
	corner(sh, 28)
	local face = frame(cardW, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = PZ + 2 })
	corner(face, 28)
	stroke(face, 2, C.line)
	-- header
	img(face, ART.ic_blessings or "", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(52, 44), Size = UDim2.fromOffset(58, 58), ZIndex = PZ + 3 })
	text(face, { name = "Title", text = "Auto Roll: stop on...", x = 92, y = 10, w = 600, h = 42, size = 34, color = C.navy, z = PZ + 3, alignX = Enum.TextXAlignment.Left })
	local sub = text(face, { name = "Sub", text = "Pick blessings. Auto Roll keeps rolling until you get one of them.", x = 94, y = 50, w = 760, h = 24, size = small + 2,
		color = C.slate, z = PZ + 3, alignX = Enum.TextXAlignment.Left })
	sub.Visible = not phone -- phone: the grid gets the room (the title says what it is)
	local xw = frame(face, { Name = "CloseX", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -44, 0, 42), Size = UDim2.fromOffset(56, 56), ZIndex = PZ + 4 })
	img(xw, ART.close_x or "", { Name = "Img", Size = UDim2.fromScale(1, 1), ZIndex = PZ + 4 })
	local xsc = new("UIScale", { Scale = 1 }, xw)
	local xb = hit(xw, "Hit", PZ + 5)
	focusRing(xb, 28)
	xb.MouseButton1Down:Connect(function() tween(xsc, 0.06, { Scale = 0.9 }) end)
	xb.MouseLeave:Connect(function() tween(xsc, 0.1, { Scale = 1 }) end)
	xb.Activated:Connect(function() AR.hide() K.sfx("Click", 0.4) end)
	P.closeB = xb
	-- chips: All <rarity> (tap again = none of that rarity) + Clear
	local cx = 22
	local function chip(label, col, onTap)
		local w = math.floor(K.textW(label, 18)) + 34
		local c = new("TextButton", { Name = "Chip_" .. label:gsub("%s", ""), Position = UDim2.fromOffset(cx, phone and 60 or 88), Size = UDim2.fromOffset(w, 40), BackgroundColor3 = WHITE,
			Text = "", AutoButtonColor = false, Selectable = true, ZIndex = PZ + 3 }, face)
		corner(c, 20)
		local st = stroke(c, 2, col)
		local t = text(c, { name = "T", text = label, x = 0, y = -1, w = w, h = 40, size = 18, color = col, z = PZ + 4 })
		local sc = new("UIScale", { Scale = 1 }, c)
		focusRing(c, 20)
		c.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.92 }) end)
		c.MouseButton1Up:Connect(function() tween(sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Back) end)
		c.MouseLeave:Connect(function() tween(sc, 0.1, { Scale = 1 }) end)
		c.Activated:Connect(function() onTap() K.sfx("Click", 0.4) end)
		cx += w + 10
		return { o = c, st = st, t = t, col = col }
	end
	for _, rar in ipairs(rarityOrder) do
		local ch = chip("All " .. nice(rar), rtext(rar), function()
			local all = true
			for _, k in ipairs(byRar[rar] or {}) do if not AR.sel[k.name] then all = false end end
			for _, k in ipairs(byRar[rar] or {}) do AR.sel[k.name] = (not all) or nil end
			AR.paint()
		end)
		ch.rar = rar
		P.chips[#P.chips + 1] = ch
	end
	P.clear = chip("Clear", C.slate, function() AR.sel = {} AR.paint() end)
	-- the grid: two rarity groups per row, three cards each, in a scrolling inner area
	local GY = phone and 108 or 140
	local area = new("ScrollingFrame", { Name = "Grid", Position = UDim2.fromOffset(18, GY), Size = UDim2.new(1, -36, 1, -GY - 92), BackgroundColor3 = C.area, BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = C.faint, ScrollBarImageTransparency = 0.2,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, Selectable = false, ZIndex = PZ + 3, ClipsDescendants = true }, face)
	corner(area, 20)
	P.area = area
	local CW, CHh, GAP = 166, 150, 12
	local GW = 3 * CW + 2 * GAP
	local rowH = 36 + CHh + 22
	local cnt = 0
	for gi, rar in ipairs(rarityOrder) do
		local col = rcol(rar)
		local gx = 16 + ((gi - 1) % 2) * (GW + 34)
		local gy = 14 + math.floor((gi - 1) / 2) * rowH
		local dot = frame(area, { Name = "Dot_" .. rar, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(gx + 9, gy + 16), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = col, ZIndex = PZ + 4 })
		corner(dot, 7)
		text(area, { name = "Head_" .. rar, text = nice(rar), x = gx + 24, y = gy, w = 200, h = 32, size = 22, color = rtext(rar), z = PZ + 4, alignX = Enum.TextXAlignment.Left })
		for i, k in ipairs(byRar[rar] or {}) do
			local x, y = gx + (i - 1) * (CW + GAP), gy + 36
			local slot = frame(area, { Name = "Slot_" .. k.name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CW, CHh), ZIndex = PZ + 4 })
			local glow = img(slot, GLOW, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1.35, 0, 1.35, 0),
				ImageColor3 = C.gold, ImageTransparency = 1, ScaleType = Enum.ScaleType.Stretch, ZIndex = PZ + 4 })
			local b = new("TextButton", { Name = "Pick_" .. k.name, Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Text = "", AutoButtonColor = false, Selectable = true, ZIndex = PZ + 5 }, slot)
			corner(b, 20)
			local st = stroke(b, 2.5, lerp(col, WHITE, 0.35))
			local sc = new("UIScale", { Scale = 1 }, b)
			local stripe = frame(b, { Name = "Stripe", Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -40, 0, 6), BackgroundColor3 = col, ZIndex = PZ + 6 })
			corner(stripe, 3)
			local disc = frame(b, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, 60), Size = UDim2.fromOffset(86, 86), BackgroundColor3 = lerp(col, WHITE, 0.8), ZIndex = PZ + 6 })
			corner(disc, 43)
			stroke(disc, 2, col, 0.45)
			img(b, BL_ART[k.name] or ART.ic_blessings, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, 58), Size = UDim2.fromOffset(80, 80), ZIndex = PZ + 7 })
			local nm = text(b, { name = "Name", text = k.name, x = 6, y = 104, w = CW - 12, h = 24, size = 19, color = C.navy, z = PZ + 7 })
			fitText(nm, 19, 13, CW - 14)
			local own = text(b, { name = "Owned", text = "", x = 6, y = 126, w = CW - 12, h = 18, size = small, color = C.slate, z = PZ + 7 })
			local chk = frame(b, { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 0, 18), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = WHITE, ZIndex = PZ + 8, Visible = false })
			corner(chk, 17) grad3(chk, C.goldL, C.gold, C.orange) stroke(chk, 2, WHITE)
			img(chk, ART.ic_check or "", { Name = "Tick", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 24), ImageColor3 = WHITE, ZIndex = PZ + 9 })
			local chkSc = new("UIScale", { Scale = 1 }, chk)
			focusRing(b, 20)
			b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.93 }) end)
			b.MouseLeave:Connect(function() tween(sc, 0.1, { Scale = AR.sel[k.name] and 1.03 or 1 }) end)
			b.Activated:Connect(function()
				AR.sel[k.name] = (not AR.sel[k.name]) or nil
				AR.paint(k.name)
				K.sfx("Click", 0.4)
			end)
			cnt += 1
			P.cards[k.name] = { b = b, st = st, sc = sc, glow = glow, chk = chk, chkSc = chkSc, own = own, col = col, order = cnt }
		end
	end
	area.CanvasSize = UDim2.fromOffset(0, 14 + 3 * rowH)
	if phone then area.Size = UDim2.new(1, -36, 1, -GY - 84) end
	-- footer: what it stops on + Cancel + Start
	P.note = text(face, { name = "Note", text = "", x = 26, y = 0, w = 560, h = 30, size = small + 3, color = C.slate, z = PZ + 3, alignX = Enum.TextXAlignment.Left })
	P.note.AnchorPoint = Vector2.new(0, 0.5)
	P.note.Position = UDim2.new(0, 26, 1, -46)
	P.note.TextWrapped = true
	P.note.Size = UDim2.fromOffset(520, 56)
	local cancelB = button(face, "CancelButton", 0, 0, 170, 62, "Cancel", 28, PZ + 4, "grey")
	cancelB.wrap.Position = UDim2.new(1, -24 - 280 - 14 - 85, 1, -46)
	local startB = button(face, "StartButton", 0, 0, 280, 62, "Start Auto Roll", 28, PZ + 4, "gold")
	startB.wrap.Position = UDim2.new(1, -24 - 140, 1, -46)
	focusRing(cancelB.btn, 31) focusRing(startB.btn, 31)
	P.cancelB, P.startB = cancelB, startB
	cancelB.btn.Activated:Connect(function() AR.hide() end)
	startB.btn.Activated:Connect(function() AR.start() end)
	root.Activated:Connect(function() end) -- the scrim takes taps so nothing behind it is pressed
	return P
end
function AR.refreshOwned()
	local P = AR.picker
	if not P then return end
	for nm, c in pairs(P.cards) do
		if AR.invLoaded then
			c.own.Text = AR.owned[nm] and "Owned" or "Not found yet"
			c.own.TextColor3 = AR.owned[nm] and C.slate or C.faint
		else c.own.Text = nice((AR.byName[nm] or {}).rarity or "COMMON") c.own.TextColor3 = C.slate end
	end
end
function AR.paint(changed)
	local P = AR.picker
	if not P then return end
	local red = K.reduced()
	for nm, c in pairs(P.cards) do
		local on = AR.sel[nm] == true
		c.st.Color = on and C.gold or lerp(c.col, WHITE, 0.35)
		c.st.Thickness = on and 4 or 2.5
		c.chk.Visible = on
		c.glow.ImageTransparency = on and 0.45 or 1
		c.b.BackgroundColor3 = on and lerp(C.gold, WHITE, 0.9) or WHITE
		if nm == changed and not red then
			c.sc.Scale = on and 1.12 or 0.9
			tween(c.sc, 0.25, { Scale = on and 1.03 or 1 }, Enum.EasingStyle.Back)
			if on then c.chkSc.Scale = 0.2 tween(c.chkSc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end
		else c.sc.Scale = on and 1.03 or 1 c.chkSc.Scale = 1 end
	end
	for _, ch in ipairs(P.chips) do
		local all = true
		for _, k in ipairs(byRar[ch.rar] or {}) do if not AR.sel[k.name] then all = false end end
		ch.o.BackgroundColor3 = all and rcol(ch.rar) or WHITE
		ch.t.TextColor3 = all and WHITE or ch.col
		ch.st.Color = all and rcol(ch.rar) or ch.col
	end
	local n = AR.nSel()
	AR.emptyOk = false
	if n == 0 then P.note.Text = "Nothing picked yet. Tap the blessings you want." P.note.TextColor3 = C.slate
	else
		local list, shown = {}, 0
		for _, k in ipairs(kits) do if AR.sel[k.name] and shown < 3 then list[#list + 1] = k.name shown += 1 end end
		local more = n > 3 and (" + " .. (n - 3) .. " more") or ""
		P.note.Text = n .. " selected: stops on " .. table.concat(list, ", ") .. more
		P.note.TextColor3 = C.navy
	end
	if not ownsAuto() then P.startB.set("Get Auto Roll")
	elseif ST.auto then P.startB.set("Save")
	else P.startB.set("Start Auto Roll") end
end
function AR.show()
	local P = AR.build()
	if not P then return end
	AR.load()
	AR.refreshOwned()
	AR.paint()
	P.root.Visible = true
	P.area.CanvasPosition = Vector2.new(0, 0)
	if not K.reduced() then
		P.sc.Scale = 0.86 tween(P.sc, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		P.root.BackgroundTransparency = 1 tween(P.root, 0.15, { BackgroundTransparency = 0.25 })
	else P.sc.Scale = 1 P.root.BackgroundTransparency = 0.25 end
	local lt = UIS:GetLastInputType()
	if UIS.GamepadEnabled and (string.find(tostring(lt), "Gamepad") or GuiService.SelectedObject ~= nil) then
		local first
		for _, c in pairs(P.cards) do if c.order == 1 then first = c.b end end
		pcall(function() GuiService.SelectedObject = first end)
	end
end
function AR.hide()
	local P = AR.picker
	if not (P and P.root.Visible) then return end
	P.root.Visible = false
	local so = GuiService.SelectedObject
	if so and so:IsDescendantOf(P.root) then pcall(function() GuiService.SelectedObject = gui.Enabled and stopB.btn or nil end) end
end
function AR.start()
	if not ownsAuto() then promptPass("AutoRoll") return end
	local P = AR.picker
	local n = AR.nSel()
	if n == 0 then
		if not AR.emptyOk then -- first tap with nothing picked: say so, offer Legendary or better
			AR.emptyOk = true
			P.note.Text = "Nothing picked. Tap Start again to stop on Legendary or better."
			P.note.TextColor3 = C.goldD
			P.startB.set("Start: Legendary+")
			return
		end
		AR.fallback = true
	else
		AR.fallback = false
	end
	AR.save()
	AR.hide()
	K.sfx("Click", 0.4)
	if ST.auto then updateSession() ctx.toast("Auto Roll now stops on " .. AR.stopsOn(), C.navy)
	else startAuto(false) end
end
-- v950 console B: with the Stop-on picker open, B closes ONLY the picker (the Roll screen stays open); with it shut,
-- B closes the Roll screen as before. SopUI calls opts.onBack before its own close. Only a real B press counts, so the
-- blessing cutscene's own DP_Close still closes the whole screen.
local lastPadB = 0
UIS.InputBegan:Connect(function(input) if input.KeyCode == Enum.KeyCode.ButtonB then lastPadB = os.clock() end end)
local function padBNow()
	if os.clock() - lastPadB < 0.3 then return true end
	local ok, pads = pcall(function() return UIS:GetConnectedGamepads() end)
	for _, gp in ipairs(ok and pads or {}) do
		local ok2, down = pcall(function() return UIS:IsGamepadButtonDown(gp, Enum.KeyCode.ButtonB) end)
		if ok2 and down then return true end
	end
	return false
end
ctx.opts.onBack = function()
	local P = AR.picker
	if P and P.root.Visible and padBNow() then
		AR.hide()
		K.sfx("Click", 0.4)
		return true
	end
	return false
end
-- Auto also stops when a round starts or AFK Mode goes on (the server never rolls mid-round either)
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") == true then AR.paused = false stopAuto("Auto Roll stopped: a round is starting") end
end)
player:GetAttributeChangedSignal("AFKWanted"):Connect(function()
	if player:GetAttribute("AFKWanted") == true then AR.paused = false stopAuto("Auto Roll stopped: AFK Mode is on") end
end)
-- "+": opens the shop on Cash & Rolls (Rolls are sold there). Nothing is bought here.
UI.plusBtn.Activated:Connect(function()
	tween(UI.plusScale, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
	stopAuto()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local shop = pg and pg:FindFirstChild("ShopGui")
	ctx.close()
	task.delay(0.3, function()
		if shop and shop:IsA("ScreenGui") and not shop.Enabled then shop:SetAttribute("OpenSection", "rolls") shop.Enabled = true end
	end)
end)

-- open: the cards rise in one after another, the Roll button pops, the bars fill from empty
local HOME = {}
for _, nm in ipairs({ "ReelCard", "ResultCard", "RecentCard", "EquippedCard", "PityCard", "OddsCard", "FastToggle", "AutoToggle", "StopOnButton" }) do
	local w = panel:FindFirstChild(nm)
	if w then HOME[#HOME + 1] = { o = w, p = w.Position } end
end
local function openAnim()
	for _, h in ipairs(HOME) do h.o.Position = h.p end
	if K.reduced() then return end
	for i, h in ipairs(HOME) do
		h.o.Position = h.p + UDim2.fromOffset(0, 26)
		task.delay(0.025 * i, function() if gui.Enabled then tween(h.o, 0.3, { Position = h.p }, Enum.EasingStyle.Back) else h.o.Position = h.p end end)
	end
	rollB.scale.Scale = 0.6
	task.delay(0.16, function() tween(rollB.scale, 0.36, { Scale = 1 }, Enum.EasingStyle.Back) end)
	for _, p in ipairs(PITY) do
		local f = p.fill.Size
		p.fill.Size = UDim2.fromScale(0, 1)
		task.delay(0.25, function() tween(p.fill, 0.6, { Size = f }, Enum.EasingStyle.Quad) end)
	end
	for i, row in ipairs(ODDS.rows) do
		local f = row.fill.Size
		row.fill.Size = UDim2.fromScale(0, 1)
		task.delay(0.25 + i * 0.05, function() tween(row.fill, 0.45, { Size = f }, Enum.EasingStyle.Quad) end)
	end
end
-- v948: closing the screen stops Auto; a blessing cutscene closing it (Legendary+ roll) only PAUSES it: when the cutscene
-- reopens the screen, Auto carries on (same run, same count). A screen the player opens later themselves never auto-starts.
task.spawn(function()
	local pgui = player:WaitForChild("PlayerGui")
	local cs = pgui:WaitForChild("SOPBlessingCutscene", 120)
	if cs then cs:GetAttributeChangedSignal("Playing"):Connect(function() if cs:GetAttribute("Playing") == nil then AR.csEnd = os.clock() end end) end
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled then
		startLoop()
		local byCutscene = cutscenePlaying() or (os.clock() - AR.csEnd < 1.5)
		if AR.paused and byCutscene and os.clock() - AR.pausedAt < 240 then
			task.spawn(function()
				local t0 = os.clock()
				while cutscenePlaying() and os.clock() - t0 < 4 do task.wait(0.1) end
				task.wait(0.6)
				if gui.Enabled and AR.paused and not ST.auto and not cutscenePlaying() then startAuto(true) end
				AR.paused = false
			end)
		else
			AR.paused = false
		end
	else
		stopLoop()
		AR.hide()
		if ST.auto and cutscenePlaying() then
			AR.paused, AR.pausedAt = true, os.clock()
			stopAuto(nil, true)
		else
			stopAuto()
		end
		ST.queued = false
	end
end)
ctx.opts.onOpen = function()
	refreshToggles(true) updateLeft() updatePity() updateSession() updateEquipped() refreshOdds(false) showLuck()
	UI.plusShine(true) rollB.setLook(ST.busy and "sky" or "gold")
	openAnim()
	startLoop()
	for _, d in ipairs({ 0, 0.25, 1 }) do task.delay(d, function() if gui.Enabled then ctx.fit() end end) end
end
ctx.opts.onClose = function()
	AR.hide() -- v950: the picker never stays open behind a closed Roll screen
	stopLoop()
	UI.plusShine(false)
	for _, p in ipairs(PITY) do p.playShine(false) end
end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function() if gui.Enabled then if K.reduced() then stopLoop() else startLoop() end end end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if gui.Enabled then task.defer(ctx.fit) end end)
-- ===== PHONE LAYOUT (v Nov 9 phone pass 2; only when DeviceProfile says Phone) =====
-- Before (844x390): the 1200x680 panel was height-bound at ~42 %: text 5-6 px, X 22-26 px.
-- Now: full width (~68 %), as tall as the screen allows; the Fast | Roll | Auto row moves up right under the reel (so the
-- Roll button is on screen when it opens), the Result + Recent cards go below it, and the panel scrolls up/down for the rest.
-- Text under 18 design px is raised to 18 (~12 px). Same cards, art and colours. Roll logic, odds, pity, timing: untouched.
do
	local DPp = require(RS:WaitForChild("DeviceProfile"))
	if DPp.IsPhone == true then
		local CY2, CH2 = RY + RH + 6, 94
		local dyC = (CY2 + CH2 / 2) - (CY + CH / 2)
		local dyR = (CY2 + CH2 + 10) - (RY + RH + 14)
		local function shift(nm, dy)
			local o = panel:FindFirstChild(nm)
			if o then o.Position = o.Position + UDim2.fromOffset(0, dy) end
		end
		shift("RollButton", dyC) shift("FastToggle", dyC) shift("AutoToggle", dyC) shift("StopOnButton", dyC)
		shift("ResultCard", dyR) shift("RecentCard", dyR)
		for _, h in ipairs(HOME) do h.p = h.o.Position end
		local ps = new("ScrollingFrame", { Name = "PhoneScroll", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(1, 0, 0, IH), ScrollBarThickness = 8,
			ScrollBarImageColor3 = C.faint, ScrollBarImageTransparency = 0.25, VerticalScrollBarInset = Enum.ScrollBarInset.None,
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, Selectable = false, ZIndex = 2 }, panel)
		for _, c in ipairs(panel:GetChildren()) do
			if c ~= ps and c:IsA("GuiObject") and c.Name ~= "ClickCatcher" then c.Parent = ps end
		end
		local function bump(d)
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and not d.TextScaled and d.TextSize < 18 then d.TextSize = 18 end
		end
		for _, d in ipairs(ps:GetDescendants()) do bump(d) end
		ps.DescendantAdded:Connect(function(d) task.defer(bump, d) end)
		for _, nm in ipairs({ "FastToggle", "AutoToggle" }) do -- "Get the pass" must stay clear of the switch: 16 there
			local t = ps:FindFirstChild(nm)
			local st = t and t:FindFirstChild("State", true)
			if st then st.TextSize = 16 end
			AR.stateMax = 16
		end
		local tst = pop:FindFirstChild("Toast")
		if tst then tst.AnchorPoint = Vector2.new(0.5, 0) tst.Position = UDim2.new(0.5, 0, 0, 14) end
		ctx.fillHeight(400, L.H)
		local prevOpen = ctx.opts.onOpen
		ctx.opts.onOpen = function(...)
			ctx.fillHeight(400, L.H)
			ps.CanvasPosition = Vector2.new(0, 0)
			if prevOpen then prevOpen(...) end
		end
	end
end
ctx.ready()
if gui.Enabled then startLoop() end
