# v1405 source pack 28

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0297-part-1

Path: `StarterGui/BlessingsGUI/BlessingsView.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `7bd313b851c471fd13deb55f4bd084f32fa03c726b3c715de64b721f68b7ae80`.

````lua
-- BlessingsView v792 (Tab, Nov 8 2026 overnight, SOP Test): the Blessings panel, WHITE SHOWCASE redesign in the Battle Pass look
-- the owner approved on Nov 7 (PassTrackView v783-v791): white panel (#FFFFFF, inner #F3F6FB), navy titles #1E2A4A, slate #5A6785,
-- FredokaOne, rarity colours (Common #C9B8A3 warm sand, Rare #3D8BFF, Epic #A259FF, Legendary #FFB300, Mythical #FF4D6D, Celestial #36D6E7),
-- gold accent #F5B73B, soft shadows, rounded white cards, thin light strokes (no thick ink outlines, no lime, no emoji).
-- Owner, Nov 8 12:30 AM: "just like you did with the battle pass gui rework and improve the Settings GUI, as well as blessings GUI".
-- LAYOUT: header (title + FOUND x/17 bar, rarity filter tabs on the right, X) / left: the grid of all blessings (rarity stripe, icon on a
--   rarity disc, name, rarity word; owned / equipped / locked states) / right: the SHOWCASE - the blessing's real 3D rig turning in a
--   ViewportFrame on rays (display copies in ReplicatedStorage.BlessingPreview, made by ServerScriptService.BlessingPreviewSetup from
--   ServerStorage.KitRigs, scripts stripped), rarity band, OWNED / EQUIPPED / LOCKED badge, < > to browse, ability + cooldown chips,
--   description, and the same action button (Equip / Equipped / Roll to find / Battle Pass for Chronos).
-- MOTION: panel scale + fade on open, grid cascade, tab highlight, card hover lift / press squish, shimmer on owned Legendary+, twinkles
--   on the Legendary+ stage, a spin-in when you pick a blessing, ring burst on equip. All tweens on frames built once (pooled); the only
--   per-frame code is the rig turn (Heartbeat, only while the panel is open, off with Reduced Motion).
-- LOGIC (unchanged from v655): InventoryUpdate FullKitList / KitAdded, RequestInventory:FireServer(), CurrentKit attribute,
--   SelectKit:FireServer(name) (lobby only; InRound -> toast), locked -> opens RollUI (Chronos -> Battle Pass toast), Found = BlessingCatalog.percentOwned.
-- ICONS: every icon id lives in BL_ART below (one table: swapping in new icons is a one-line change per blessing).
-- ROLLBACK: the previous place version (v791) has the old BlessingsView source.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local K = require(RS:WaitForChild("SopUI"))
local HouseStyle = require(RS:WaitForChild("ShopStyle"))
local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
if not okDP or type(DP) ~= "table" then DP = {} end
local okCat, Catalog = pcall(function() return require(RS:WaitForChild("BlessingCatalog", 5)) end)
if not okCat then Catalog = nil end
local okKA, KitAbilities = pcall(function() return require(RS:WaitForChild("KitAbilities", 5)) end)
if not okKA or type(KitAbilities) ~= "table" then KitAbilities = {} end
local okIc, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 5)) end)
local function IC(n) if okIc and Icons and Icons.get then local ok, v = pcall(Icons.get, n) if ok and v then return v end end return "" end
local okCfg, ShopConfig = pcall(function() return require(RS:WaitForChild("ShopConfig", 10)) end)
local SART = (okCfg and ShopConfig and ShopConfig.Art) or {}
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
-- LAG PASS 2 (Tab, Nov 10 2026, the owner: "SUPER SUPER laggy ... minimize unnecessary stuff ... looks the same visually yet takes up
-- less lag"): the Blessings panel used to build all of its ~700 objects the moment a player joined, for a panel most players open later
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
local hex, WHITE = K.hex, K.WHITE
local frame, corner, img, hit, new, tween = K.frame, K.corner, K.img, K.hit, K.new, K.tween
local FONT = K.FONT

-- ===== ICONS: one table (new art drops in here) =====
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
-- the same list, order and words as v655
local kits = {
	{name="Kangaroo", rarity="COMMON", desc="Jump super high and stomp where you land"},
	{name="Flash", rarity="COMMON", desc="Dash across gaps in a flash"},
	{name="Tank", rarity="COMMON", desc="Belly flop across the gap and knock players back"},
	{name="Swimmer", rarity="RARE", desc="Survive in water and dash out to a pillar"},
	{name="Hot Potato", rarity="RARE", desc="Throw a ticking bomb at a nearby player"},
	{name="Sloth", rarity="RARE", desc="Fall asleep and nothing can touch you"},
	{name="Phantom", rarity="EPIC", desc="Vanish for 6 s: 1.5x speed, jump and push"},
	{name="Web Shooter", rarity="EPIC", desc="Swing across gaps on webs"},
	{name="Builderman", rarity="EPIC", desc="Build a bridge to the pillar you look at"},
	{name="Keyboard Warrior", rarity="LEGENDARY", desc="Key caps catch you when you fall"},
	{name="Phoenix", rarity="LEGENDARY", desc="Fireball dive to a pillar, revive once a round"},
	{name="Judas", rarity="LEGENDARY", desc="Throw a coin that never misses, then teleport behind"},
	{name="Berserker", rarity="MYTHICAL", desc="Rage for 10 s: 3x speed and jump"},
	{name="Infinity", rarity="MYTHICAL", desc="Hover and fire a charged knockback orb"},
	{name="Necromancer", rarity="MYTHICAL", desc="Raise sword skeletons that hunt your enemies"},
	{name="Seraph", rarity="CELESTIAL", desc="Soar up, fly freely, then float down"},
	{name="Chronos", rarity="CELESTIAL", desc="Freeze time for everyone else for 7 s"},
}

-- ===== the colour scheme (same as PassTrackView) =====
local C = {
	navy = hex("1E2A4A"), slate = hex("5A6785"), faint = hex("9AA6BF"), line = hex("DCE2EC"), area = hex("F3F6FB"), white = WHITE,
	sky = hex("4DA3FF"), skyL = hex("8CC4FF"), skyD = hex("2F86E6"), skyT = hex("E6F2FF"),
	gold = hex("F5B73B"), goldL = hex("FFD67A"), orange = hex("F08A24"), goldD = hex("C98A12"), goldT = hex("FFF4DC"),
	teal = hex("20C997"), tealD = hex("13A57B"),
}
local RAR = { COMMON = hex("C9B8A3"), RARE = hex("3D8BFF"), EPIC = hex("A259FF"), LEGENDARY = hex("FFB300"), MYTHICAL = hex("FF4D6D"), -- P5 (batch 199): COMMON warm sand, was steel #9AA8BF — muddy next to RARE blue
	CELESTIAL = hex("36D6E7") }
local RNAME = { COMMON = "Common", RARE = "Rare", EPIC = "Epic", LEGENDARY = "Legendary", MYTHICAL = "Mythical", CELESTIAL = "Celestial" }
local SHINY = { LEGENDARY = true, MYTHICAL = true, CELESTIAL = true }
local SPARK = SART.fx_sparkle or SART.sparkle or ""
local RAYS = SART.rays_card or ""
local function lerp(a, b, t) return a:Lerp(b, t) end
local function rcol(r) return RAR[r] or RAR.COMMON end
-- rarity word colour on white (the light ones darkened so they read)
local function rtext(r) local c = rcol(r) if r == "COMMON" then return lerp(c, C.navy, 0.35) end if r == "LEGENDARY" or r == "CELESTIAL" then return lerp(c, C.navy, 0.28) end return c end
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
local function abilityOf(k) local a = KitAbilities[k.name] return type(a) == "table" and a or nil end
local function artFor(k) return BL_ART[k.name] or ART.ic_blessings end

local ownedKits = preOwned or {} -- v820: Default is no longer a blessing in any view (the owner, Nov 8) (LAG PASS 2: seeded from the join-time list)
local equipped = player:GetAttribute("CurrentKit") or "Default"
local selected = kits[1]
local filter = "ALL"
local touchOnly = UIS.TouchEnabled and not UIS.MouseEnabled

-- ===== panel (SopUI frame: open/close, PanelHud, DP_Close, toast) =====
-- v(Nov 9 phone layouts p2): on a phone (390 pt tall) the 680-tall panel shrank to ~48 % (text 5-7 px). Phones get a 440-tall
-- panel (scale ~0.68): the grid scrolls in the shorter box and the showcase on the right is restacked (rig on the left, name /
-- chips / description / Equip on the right). PC / tablet / console are unchanged.
local PHONE = DP.IsPhone == true
-- Nov 10 GUI part 2: phones get a 3-column grid (was 4) and a 1042-wide panel (was 1200), so everything draws ~15 % bigger
-- (an iPhone SE showed names at 7.5 px); PC / tablet / console unchanged.
local GAW = PHONE and 524 or 696 -- grid area width
local L = { W = PHONE and 1100 or 1280, H = (PHONE and 520 or 740) }
local IW, IH = L.W - 10, L.H - 10
local ctx = K.panel(gui, { W = L.W, H = L.H, phoneH = L.H, title = "", OV = { L = 14, R = 14, T = 20, B = 10 }, displayOrder = 193, name = "BlessMain" })
local panel, pop = ctx.panel, ctx.pop
local Z = 6
local function k() return (ctx.fitScale and ctx.fitScale.Scale) or 1 end
panel.BackgroundColor3 = C.white
for _, c in ipairs(panel:GetChildren()) do if c:IsA("UIStroke") then c.Thickness = 4 c.Color = HouseStyle.INK end end
local closeX
do
	local d = pop:FindFirstChild("PanelDrop")
	if d then d.BackgroundColor3 = C.navy d.BackgroundTransparency = 0.86 d.Position = UDim2.fromOffset(0, 10) end
	local soft = frame(pop, { Name = "SoftShadow", Position = UDim2.fromOffset(-6, 2), Size = UDim2.new(1, 12, 1, 18), BackgroundColor3 = C.navy, BackgroundTransparency = 0.93, ZIndex = 2 })
	corner(soft, 40)
	if ctx.title then ctx.title.Visible = false local td = ctx.title.Parent:FindFirstChild("TitleDrop") if td then td.Visible = false end end
	closeX = pop:FindFirstChild("CloseX")
	if closeX then closeX.Size = UDim2.fromOffset(58, 58) closeX.Position = UDim2.fromOffset(5 + IW - 44, 5 + 42) end
	-- Nov 10 GUI part 2: the navy round X of the white panels (Daily / Settings / Index) in place of the Shop's red ink X; same ctx.close
	local okWK, WK = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("SOPWhiteKit", 5)) end)
	if closeX and okWK and WK and WK.closeX then
		closeX.Visible = false
		WK.closeX(panel, IW - 46, 46, Z + 8, function() ctx.close() end, 54)
	end
	local tst = pop:FindFirstChild("Toast")
	if tst then tst.AnchorPoint = Vector2.new(0.5, 1) tst.Position = UDim2.new(0.5, 0, 0, -8) end
end
local fader = frame(pop, { Name = "OpenFade", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Visible = false, ZIndex = 60 })
corner(fader, 29)
-- a faint inner area behind the grid so the white cards lift off it
local area = frame(panel, { Name = "GridArea", Position = UDim2.fromOffset(12, 150), Size = UDim2.fromOffset(GAW, IH - 166), BackgroundColor3 = C.area, ZIndex = Z - 2 })
corner(area, 22)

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
-- pill button (the Battle Pass button): gradient face, darker drop, gloss, white text; hover lift, press squish
local LOOKS = {
	sky = { C.skyL, C.sky, C.skyD, hex("2569BF") }, gold = { C.goldL, C.gold, C.orange, hex("B4700E") },
	teal = { hex("5FE0B9"), C.teal, C.tealD, hex("0E8A66") }, epic = { hex("C79BFF"), RAR.EPIC, hex("7B3FD6"), hex("5E2CB0") },
	grey = { hex("E3E8F0"), hex("CBD3E0"), hex("B7C1D3"), hex("8D99B3") },
}
local function button(parent, name, x, y, w, h, label, size, z, kind)
	local wrap = frame(parent, { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + h / 2), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local sc = new("UIScale", { Scale = 1 }, wrap)
	local d = frame(wrap, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.skyD, ZIndex = z })
	corner(d, math.floor(h / 2))
	local face = frame(wrap, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1, ClipsDescendants = true })
	corner(face, math.floor(h / 2))
	local g = grad3(face, C.skyL, C.sky, C.skyD)
	local gl = frame(face, { Name = "Gloss", Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0.4, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, ZIndex = z + 2 })
	corner(gl, math.floor(h / 4))
	local _, _, playShine = shine(face, z + 3, 1.3, 2.2, 20, math.floor(h / 2), 0.5)
	local t = text(face, { name = "Text", text = label, x = 0, y = -1, w = w, h = h, size = size, color = WHITE, z = z + 4, outline = C.skyD, outlineW = 2.5 })
	local tStroke = t:FindFirstChildOfClass("UIStroke")
	local b = hit(wrap, "Hit", z + 8)
	local api = { wrap = wrap, face = face, grad = g, text = t, btn = b, scale = sc, drop = d, playShine = playShine }
	function api.set(s) t.Text = s fitText(t, size, 14, w - 28) end
	function api.setLook(kk)
		local L4 = LOOKS[kk] or LOOKS.sky
		local hp = HouseStyle.PAL[kk == "sky" and "blue" or kk] or HouseStyle.PAL.blue
		L4 = { hex(hp[1]), hex(hp[2]), hex(hp[3]), HouseStyle.INK }
		g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, L4[1]), ColorSequenceKeypoint.new(0.5, L4[2]), ColorSequenceKeypoint.new(1, L4[3]) })
		d.BackgroundColor3 = L4[4] tStroke.Color = L4[4]
		-- GuiLayoutNov11: the grey "Equipped" look was white text on a pale grey outline (hard to read in the real client);
		-- the text outline is the game's slate #5A6785 on that look now
		local glv = game:GetService("ReplicatedStorage"):FindFirstChild("GuiLayoutNov11")
		if kk == "grey" and glv and glv.Value == true then tStroke.Color = hex("5A6785") end
		playShine(kk ~= "grey")
	end
	api.setLook(kind or "sky")
	local hov = false
	local function lift(on) hov = on tween(face, 0.12, { Position = UDim2.fromOffset(0, on and -3 or 0) }, Enum.EasingStyle.Quad) end
	if not touchOnly then b.MouseEnter:Connect(function() lift(true) tween(sc, 0.12, { Scale = 1.04 }, Enum.EasingStyle.Back) end) end
	b.MouseLeave:Connect(function() lift(false) tween(sc, 0.1, { Scale = 1 }) tween(wrap, 0.12, { Size = UDim2.fromOffset(w, h) }) end)
	b.MouseButton1Down:Connect(function()
		tween(face, 0.05, { Position = UDim2.fromOffset(0, 3) })
		tween(wrap, 0.06, { Size = UDim2.fromOffset(w * 1.04, h * 0.88) }, Enum.EasingStyle.Quad)
	end)
	b.MouseButton1Up:Connect(function()
		tween(face, 0.12, { Position = UDim2.fromOffset(0, (hov and not touchOnly) and -3 or 0) }, Enum.EasingStyle.Back)
		tween(wrap, 0.22, { Size = UDim2.fromOffset(w, h) }, Enum.EasingStyle.Back)
	end)
	return api
end

-- ===== HEADER: icon + title + FOUND bar (left, no buttons there: the hidden chat window eats clicks in that corner) =====
do
	local hi = img(panel, ART.ic_blessings, { Name = "TitleIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(52, 46), Size = UDim2.fromOffset(64, 64), Rotation = -8, ZIndex = Z + 2 })
	if not K.reduced() then tween(hi, 2.6, { Rotation = 6 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end
end
local titleL = text(panel, { name = "Title", text = "Blessings", x = 92, y = 10, w = 260, h = 46, size = PHONE and 34 or 40, color = C.navy, z = Z + 2, alignX = Enum.TextXAlignment.Left })
local foundBg = frame(panel, { Name = "FoundBar", Position = UDim2.fromOffset(94, 60), Size = UDim2.fromOffset(150, 12), BackgroundColor3 = C.line, ZIndex = Z + 2 })
corner(foundBg, 6)
local foundFill = frame(foundBg, { Name = "Fill", Size = UDim2.fromScale(0.3, 1), BackgroundColor3 = WHITE, ZIndex = Z + 3 })
corner(foundFill, 6) grad3(foundFill, C.goldL, C.gold, C.orange, 0)
local _, _, foundShine = shine(foundFill, Z + 4, 1.4, 2.5, 0, 6, 0.4)
local foundT = text(panel, { name = "FoundText", text = "", x = 252, y = 54, w = 140, h = 24, size = 18, color = C.slate, z = Z + 2, alignX = Enum.TextXAlignment.Left })

-- ===== filter tabs (right side of the header) =====
local FILTERS = { "ALL", "COMMON", "RARE", "EPIC", "LEGENDARY", "MYTHICAL", "CELESTIAL" }
local tabs = {}
local refreshGrid, updateDetail -- forward
do
	local TS, TH, GAP, PAD = (PHONE and 18 or 17), ((RS:FindFirstChild("GuiRedesignNov15") and RS.GuiRedesignNov15.Value == true) and 46 or 40), (PHONE and 5 or 8), (PHONE and 20 or 34) -- phones: tighter tabs so they clear the title
	local widths, total = {}, 0
	for i, key in ipairs(FILTERS) do
		local label = key == "ALL" and "All" or RNAME[key]
		widths[i] = math.ceil(K.textW(label, TS)) + PAD + (key == "ALL" and 0 or 12)
		total += widths[i] + (i > 1 and GAP or 0)
	end
	local x = math.floor((IW - total) / 2)
	for i, key in ipairs(FILTERS) do
		local w = widths[i]
		local col = key == "ALL" and C.navy or rcol(key)
		local slot = frame(panel, { Name = "Tab_" .. key, Position = UDim2.fromOffset(x, 92), Size = UDim2.fromOffset(w, TH), ZIndex = Z + 2 })
		local sc = new("UIScale", { Scale = 1 }, slot)
		local sh = frame(slot, { Name = "Shadow", Position = UDim2.fromOffset(0, 3), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.92, ZIndex = Z + 2 })
		corner(sh, TH / 2)
		local face = frame(slot, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 3 })
		corner(face, TH / 2)
		local st = stroke(face, 3, HouseStyle.INK)
		local fill = frame(face, { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = Z + 4 })
		corner(fill, TH / 2)
		grad3(fill, lerp(col, WHITE, 0.35), col, lerp(col, C.navy, 0.18))
		local dot
		if key ~= "ALL" then
			dot = frame(face, { Name = "Dot", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, PHONE and 9 or 14, 0.5, 0), Size = UDim2.fromOffset(PHONE and 8 or 10, PHONE and 8 or 10), BackgroundColor3 = col, ZIndex = Z + 6 })
			corner(dot, 5)
		end
		local label = text(face, { name = "Label", text = key == "ALL" and "All" or RNAME[key], x = key == "ALL" and 0 or 12, y = -1, w = w - (key == "ALL" and 0 or 12), h = TH, size = TS,
			color = key == "ALL" and C.navy or rtext(key), z = Z + 6 })
		local b = hit(slot, "Button", Z + 8)
		b.Size = UDim2.new(1, 6, 1, 14) b.Position = UDim2.fromOffset(-3, -7) -- a bigger finger target than the drawn tab
		tabs[key] = { slot = slot, face = face, st = st, fill = fill, dot = dot, label = label, col = col, sc = sc, off = key == "ALL" and C.navy or rtext(key) }
		if not touchOnly then
			b.MouseEnter:Connect(function() if filter ~= key then tween(face, 0.1, { Position = UDim2.fromOffset(0, -2) }) tween(st, 0.1, { Color = col }) end end)
			b.MouseLeave:Connect(function() tween(face, 0.1, { Position = UDim2.fromOffset(0, 0) }) if filter ~= key then tween(st, 0.1, { Color = C.line }) end end)
		end
		b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.93 }) end)
		b.Activated:Connect(function()
			tween(sc, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
			K.sfx("Click", 0.5)
			if filter == key then return end
			filter = key
			refreshGrid(true)
		end)
		x += w + GAP
	end
end
local function paintTabs(anim)
	for key, t in pairs(tabs) do
		local on = key == filter
		local tt = (anim and not K.reduced()) and 0.14 or 0
		if tt > 0 then
			tween(t.fill, tt, { BackgroundTransparency = on and 0 or 1 })
			tween(t.label, tt, { TextColor3 = on and WHITE or t.off })
		else
			t.fill.BackgroundTransparency = on and 0 or 1
			t.label.TextColor3 = on and WHITE or t.off
		end
		t.st.Color = on and lerp(t.col, C.navy, 0.15) or C.line
		t.st.Transparency = on and 0.4 or 0
		if t.dot then t.dot.BackgroundColor3 = on and WHITE or t.col end
		if on and anim and not K.reduced() then t.sc.Scale = 0.88 tween(t.sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back) end
	end
end

-- ===== the GRID (left) =====
local COLS, CW, CH, GAPX, GAPY = (PHONE and 3 or 4), 148, 186, 20, 22
local GX, GY = CW + GAPX, CH + GAPY
local GW = COLS * CW + (COLS - 1) * GAPX
local grid = new("ScrollingFrame", { Name = "Grid", Position = UDim2.fromOffset(12, 150), Size = UDim2.fromOffset(GAW, IH - 166),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = hex("B9C3D6"), ScrollBarImageTransparency = 0.2,
	CanvasSize = UDim2.fromOffset(0, 0), ScrollingDirection = Enum.ScrollingDirection.Y, VerticalScrollBarInset = Enum.ScrollBarInset.None,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = Z, Selectable = false, ClipsDescendants = true }, panel)
local GPX, GPY = math.floor((GAW - 8 - GW) / 2), 14 -- inner padding (the scroll bar sits in the right gutter)
local cards = {}
local function owned(kk) return ownedKits[kk.name] == true end
-- Batch 39 (blessing mastery, Pet Simulator 99 pattern): 100 XP per level,
-- -2% Q cooldown per 10 levels, cap -10% at level 50. XP is a replicated
-- player attribute (MasteryXP_<blessing>), so the card reads it live.
local function masteryKey(name) return "MasteryXP_" .. string.gsub(tostring(name), "[^%w_]", "_") end
local function masteryXP(name) return tonumber(player:GetAttribute(masteryKey(name))) or 0 end
local function masteryLevel(name) return math.floor(masteryXP(name) / 100) end
for i, kk in ipairs(kits) do
	local col = rcol(kk.rarity)
	local slot = frame(grid, { Name = "Card_" .. kk.name, Position = UDim2.fromOffset(GPX, GPY), Size = UDim2.fromOffset(CW, CH), ZIndex = Z })
	local inner = frame(slot, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = Z })
	local sc = new("UIScale", { Scale = 1 }, inner)
	local glow = frame(inner, { Name = "SelGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 14, 1, 14), BackgroundColor3 = col,
		BackgroundTransparency = 1, ZIndex = Z })
	corner(glow, 24)
	local sh = frame(inner, { Name = "Shadow", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.9, ZIndex = Z })
	corner(sh, 20)
	local face = frame(inner, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
	corner(face, 20)
	local st = stroke(face, 3, HouseStyle.INK)
	new("UIGradient", { Rotation = 90, Color = HouseStyle.seq(HouseStyle.PAL[HouseStyle.RARITY_PAL[kk.rarity] or "blue"]) }, face)
	local stripe = frame(face, { Name = "Stripe", Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 0, 5), BackgroundColor3 = col, ZIndex = Z + 3 })
	corner(stripe, 3)
	local disc = frame(face, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, 66), Size = UDim2.fromOffset(98, 98), BackgroundColor3 = col,
		BackgroundTransparency = 0.82, ZIndex = Z + 2 })
	corner(disc, 49)
	local ring = stroke(disc, 2, col, 0.45)
	local icon = img(face, artFor(kk), { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, 64), Size = UDim2.fromOffset(92, 92), ZIndex = Z + 4 })
	local nm = text(face, { name = "Name", text = kk.name, x = 6, y = 118, w = CW - 12, h = 26, size = 20, color = WHITE, z = Z + 4, outline = HouseStyle.INK, outlineW = 1.5 })
	fitText(nm, 19, PHONE and 18 or 12, CW - 16)
	if PHONE and K.textW(kk.name, 19) > CW - 16 then -- long names ("Keyboard Warrior") take two lines on phones instead of shrinking
		nm.TextSize = 18 nm.TextWrapped = true nm.LineHeight = 0.9 nm.Position = UDim2.fromOffset(6, 110) nm.Size = UDim2.fromOffset(CW - 12, 38)
	end
	local rw = text(face, { name = "Rarity", text = RNAME[kk.rarity], x = 6, y = PHONE and 156 or 154, w = CW - 12, h = 20, size = (PHONE and 18 or 15), color = WHITE, z = Z + 4, outline = HouseStyle.INK, outlineW = 1.2 })
	local lock = img(face, IC("ui_lock"), { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2 + 36, 100), Size = UDim2.fromOffset(30, 30), ZIndex = Z + 6, Visible = false })
	local eq = frame(face, { Name = "Equipped", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, 12), Size = UDim2.fromOffset(92, 22), BackgroundColor3 = WHITE, ZIndex = Z + 7, Visible = false })
	corner(eq, 11) grad3(eq, C.goldL, C.gold, C.orange, 0)
	text(eq, { name = "T", text = "EQUIPPED", x = 0, y = -1, w = 92, h = 22, size = ((PHONE or DP.IsConsole) and 15 or 13), color = WHITE, z = Z + 8, outline = hex("B4700E"), outlineW = 1.5 })
	-- Batch 39: mastery XP bar (visual-first: the bar IS the mastery display).
	local mTrack = frame(face, { Name = "MasteryBar", Position = UDim2.fromOffset(10, CH - 10), Size = UDim2.fromOffset(CW - 20, 6), BackgroundColor3 = C.navy, BackgroundTransparency = 0.55, ZIndex = Z + 4 })
	corner(mTrack, 3)
	local mFill = frame(mTrack, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = col, ZIndex = Z + 5 })
	corner(mFill, 3)
	local shn, _, playShn = shine(face, Z + 5, 1.6, 2.4 + (i % 4) * 0.5, 25, 20, 0.6)
	local b = hit(slot, "Tap", Z + 9)
	local e = { k = kk, slot = slot, inner = inner, sc = sc, glow = glow, face = face, st = st, disc = disc, ring = ring, icon = icon, nm = nm, rw = rw, lock = lock, eq = eq,
		playShn = playShn, col = col, btn = b, mFill = mFill }
	cards[i] = e
	local hov = false
	if not touchOnly then
		b.MouseEnter:Connect(function() hov = true tween(sc, 0.12, { Scale = 1.04 }, Enum.EasingStyle.Back) tween(inner, 0.12, { Position = UDim2.new(0.5, 0, 0.5, -3) }) if selected ~= kk then tween(st, 0.1, { Color = col }) end end)
		b.MouseLeave:Connect(function() hov = false tween(sc, 0.1, { Scale = 1 }) tween(inner, 0.12, { Position = UDim2.fromScale(0.5, 0.5) }) if selected ~= kk then tween(st, 0.1, { Color = C.line }) end end)
	end
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.95 }) end)
	b.Activated:Connect(function()
		tween(sc, 0.2, { Scale = (hov and not touchOnly) and 1.04 or 1 }, Enum.EasingStyle.Back)
		K.sfx("Click", 0.5)
		if selected ~= kk then selected = kk updateDetail(true) end
	end)
end

-- ===== the SHOWCASE (right) =====
local SX, SY, SW, SH = GAW + 26, 150, IW - (GAW + 26) - 12, IH - 166
local show = frame(panel, { Name = "Showcase", Position = UDim2.fromOffset(SX, SY), Size = UDim2.fromOffset(SW, SH), ZIndex = Z })
local showSc = new("UIScale", { Scale = 1 }, show)
do
	local s = frame(show, { Name = "Shadow", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.9, ZIndex = Z })
	corner(s, 26)
end
local sface = frame(show, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
corner(sface, 26)
local sStroke = stroke(sface, 2, C.line)
-- the stage: tinted sky, rays, glow, pedestal, the rig
local STW, STH = SW - 20, 262
-- phone: the rig stage is a column on the left of the showcase, the text block a column on its right
local IX, IWd = 24, SW - 48
if PHONE then STW, STH = 200, SH - 20 IX = 10 + STW + 14 IWd = SW - IX - 14 end
local stage = frame(sface, { Name = "Stage", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(STW, STH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z + 2 })
corner(stage, 20)
local stageG = grad3(stage, WHITE, C.skyT, hex("D4E9FF"), 90)
local stageSt = stroke(stage, 1.5, C.line)
local rays = img(stage, RAYS, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(STW / 2, STH / 2 + 10), Size = UDim2.fromOffset(560, 560),
	ImageColor3 = C.sky, ImageTransparency = 0.78, ZIndex = Z + 3 })
local halo = frame(stage, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(STW / 2, STH / 2 + 6), Size = UDim2.fromOffset((PHONE and 180 or 250), (PHONE and 180 or 250)), BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.25, ZIndex = Z + 3 })
corner(halo, 125)
new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90 }, halo)
local ped = frame(stage, { Name = "Pedestal", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(STW / 2, STH - 26), Size = UDim2.fromOffset((PHONE and 160 or 200), 36), BackgroundColor3 = C.sky,
	BackgroundTransparency = 0.72, ZIndex = Z + 3 })
corner(ped, 999)
local pedIn = frame(ped, { Name = "Top", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(1, -30, 1, -14), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, ZIndex = Z + 3 })
corner(pedIn, 999)
-- pooled twinkles (Legendary and up)
local twinkles = {}
for i, p in ipairs({ { 0.14, 0.26, 26 }, { 0.86, 0.22, 22 }, { 0.2, 0.7, 18 }, { 0.82, 0.66, 24 }, { 0.5, 0.1, 16 }, { 0.62, 0.84, 14 } }) do
	local s = img(stage, SPARK, { Name = "Twinkle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromOffset(p[3], p[3]),
		ImageColor3 = C.goldL, ImageTransparency = 1, ZIndex = Z + 6 })
	twinkles[i] = { img = s, s = p[3], tw = nil }
end
local function twinkleOn(on, col)
	for i, t in ipairs(twinkles) do
		if t.tw then t.tw:Cancel() t.tw = nil end
		t.img.ImageTransparency = 1
		t.img.Size = UDim2.fromOffset(t.s, t.s)
		t.img.Rotation = 0
		if on and not K.reduced() then
			t.img.ImageColor3 = lerp(col, WHITE, 0.35)
			t.tw = tween(t.img, 0.9 + (i % 3) * 0.25, { ImageTransparency = 0.05, Size = UDim2.fromOffset(t.s + 10, t.s + 10), Rotation = 90 }, Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut, -1, true, 0.15 * i)
		end
	end
end
-- the rig: one ViewportFrame + WorldModel, one cached display clone per blessing (cloned once, re-parented on pick)
local vf = new("ViewportFrame", { Name = "RigView", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.skyT, BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 212, 232),
	LightColor = WHITE, LightDirection = Vector3.new(-1, -1.2, -0.6), ZIndex = Z + 5 }, stage)
local wm = new("WorldModel", {}, vf)
local cam = new("Camera", { FieldOfView = 30 }, vf)
vf.CurrentCamera = cam
-- v(Nov 11 polish, SOPRigView): blur fix behind RS.PolishNov11 (whole-point placement, front light, framing that fits the turning rig)
local RV = nil pcall(function() RV = require(game:GetService("ReplicatedStorage"):WaitForChild("SOPRigView", 10)) end)
local function RVon() return RV ~= nil and RV.on() end
if RVon() then pcall(RV.light, vf) pcall(RV.snap, vf) end
-- v(Nov 9, blur fix): Roblox now picks a mesh's / texture's detail by how far it is from YOUR camera (mesh + texture streaming).
-- The rig sat at the world origin, ~400 studs below the lobby, so it was drawn with far-away detail. The stage (rig + its camera)
-- now sits right where your camera is; the picture in the panel is the same.
local function nearO()
	local c = workspace.CurrentCamera
	-- v(Nov 10 avatar pass): 10 studs IN FRONT of your camera (inside its view), not at its position: texture/mesh detail is picked by
	-- distance AND camera view. The picture in the panel is the same (the preview camera moves with the stage).
	return c and CFrame.new(c.CFrame.Position + c.CFrame.LookVector * 10) or CFrame.new()
end
local fallback = img(stage, "", { Name = "Portrait", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(STW / 2, STH / 2 - 4), Size = UDim2.fromOffset((PHONE and 160 or 190), (PHONE and 160 or 190)), ZIndex = Z + 5 })
fallback.Visible = false -- Keep the portrait off while the selected avatar is arriving.
local flash = frame(stage, { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = Z + 7 })
local rigCache = {}
local rig = { model = nil, base = nil, ang = 0, boost = 0, t0 = os.clock() }
vf:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() -- v(Nov 11 polish, SOPRigView)
	if RVon() and rig.ext and rig.model then local ok, cr = pcall(RV.camRel, rig.ext, RV.aspect(vf), cam.FieldOfView) if ok and cr then rig.camRel = cr end end
end)
-- lag pass (Nov 10): rigs are sent on demand into this player's own PlayerGui.SOPBlessingPreview (BlessingPreviewSetup);
-- ask for the one shown + its neighbours. ReplicatedStorage.BlessingPreview = the old shared folder (switch off).
local previewReq = RS:FindFirstChild("BlessingPreviewRequest")
local askedRig = {}
local function askRig(name)
	if type(name) ~= "string" or name == "Default" or askedRig[name] or not gui.Enabled then return end
	previewReq = previewReq or RS:FindFirstChild("BlessingPreviewRequest")
	if not previewReq then return end
	askedRig[name] = true
	pcall(function() previewReq:FireServer(name) end)
end
local prefetchNear = nil -- set once the browse list exists (below)
local function previewFolder()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	return (pg and pg:FindFirstChild("SOPBlessingPreview")) or RS:FindFirstChild("BlessingPreview")
end
local function rigFor(name)
	if rigCache[name] ~= nil then return rigCache[name] or nil end
	local f = previewFolder()
	local src = f and f:FindFirstChild(name)
	if not src then askRig(name) return nil end
	local entry = false
	pcall(function()
		local m = src:Clone()
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BaseScript") or d:IsA("ModuleScript") then d:Destroy() elseif d:IsA("BasePart") then d.Anchored = true end
		end
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff end
		local root = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
		local rot = root and (root.CFrame - root.CFrame.Position) or CFrame.new()
		m:PivotTo(CFrame.new() * rot:Inverse() * (m:GetPivot() - m:GetPivot().Position))
		local bcf, bsize = m:GetBoundingBox()
		local base = m:GetPivot() - bcf.Position
		local hgt = math.max(bsize.Y, bsize.X * 0.85, bsize.Z * 0.85, 4)
		local dist = (hgt / 2 * 1.16) / math.tan(math.rad(15))
		entry = { model = m, base = base, dist = dist, hgt = hgt }
		if RVon() then local ok, ex = pcall(RV.extents, m, bcf) if ok then entry.ext = ex end end -- v(Nov 11 polish, SOPRigView)
	end)
	rigCache[name] = entry
	return entry or nil
end
-- v(Nov 10 avatar pass): keep at most 5 rig clones (each rig is ~7 big textures); every rig you browsed used to stay in memory,
-- which pushes Roblox to lower texture detail on every model. The shown rig is preloaded so it arrives at full detail.
local rigLRU = {}
local function trimRigs(keep)
	while #rigLRU > keep do
		local old = table.remove(rigLRU, 1)
		local e = rigCache[old]
		if e and e.model == rig.model then table.insert(rigLRU, old) if #rigLRU <= keep + 1 then break end
		else
			if e and e.model then pcall(function() e.model:Destroy() end) end
			if e then rigCache[old] = nil end
		end
	end
end
local function touchRig(name, e)
	for i = #rigLRU, 1, -1 do if rigLRU[i] == name then table.remove(rigLRU, i) end end
	table.insert(rigLRU, name)
	if not e.preloaded then
		e.preloaded = true
		task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({ e.model }) end) end)
	end
	trimRigs(5)
end
local function showRig(kk, isOwned)
	if prefetchNear then pcall(prefetchNear, kk) end
	if rig.model then rig.model.Parent = nil end
	rig.model = nil
	local e = kk.name ~= "Default" and rigFor(kk.name) or nil
	if e then
		e.model.Parent = wm
		rig.model, rig.base = e.model, e.base
		pcall(touchRig, kk.name, e)
		rig.camRel = CFrame.lookAt(Vector3.new(0, e.hgt * 0.02, -e.dist), Vector3.new(0, -e.hgt * 0.04, 0))
		rig.ext = nil
		if RVon() and e.ext then local ok, cr = pcall(RV.camRel, e.ext, RV.aspect(vf), cam.FieldOfView) if ok and cr then rig.camRel = cr rig.ext = e.ext end end -- v(Nov 11 polish, SOPRigView)
		cam.CFrame = nearO() * rig.camRel
		rig.ang = math.rad(-200)
		rig.boost = K.reduced() and 0 or math.rad(720)
		e.model:PivotTo(nearO() * CFrame.Angles(0, rig.ang, 0) * rig.base)
		vf.Visible = true
		fallback.Visible = false
	else
		vf.Visible = false
		-- No portrait stand-in or previous blessing while the requested rig is unavailable.
		fallback.Visible = false
		fallback.Image = ""
	end
	-- locked = a dark silhouette (Index style)
	vf.ImageColor3 = isOwned and WHITE or hex("2A3557")
	vf.ImageTransparency = isOwned and 0 or 0.08
	fallback.ImageColor3 = isOwned and WHITE or C.navy
	fallback.ImageTransparency = isOwned and 0 or 0.25
end
-- badge (top-left) + rarity tag (top-right) + browse arrows
local badge = frame(stage, { Name = "StatusBadge", Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(130, 32), BackgroundColor3 = WHITE, ZIndex = Z + 8 })
corner(badge, 16)
local badgeG = grad3(badge, C.goldL, C.gold, C.orange, 0)
local badgeIcon = img(badge, IC("ui_check"), { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(22, 22), ZIndex = Z + 9 })
local badgeT = text(badge, { name = "T", text = "EQUIPPED", x = 30, y = -1, w = 94, h = 32, size = 16, color = WHITE, z = Z + 9, outline = hex("B4700E"), outlineW = 1.5 })
local badgeSc = new("UIScale", { Scale = 1 }, badge)
local rtag = frame(stage, { Name = "RarityTag", AnchorPoint = Vector2.new(1, 0), Position = (PHONE and UDim2.new(1, -10, 0, 52) or UDim2.new(1, -14, 0, 14)), Size = UDim2.fromOffset(120, 32), BackgroundColor3 = WHITE, ZIndex = Z + 8, ClipsDescendants = true })
corner(rtag, 16)
local rtagG = grad3(rtag, WHITE, WHITE, WHITE, 0)
local _, _, rtagShine = shine(rtag, Z + 9, 1.2, 2.0, 20, 16, 0.45)
local rtagT = text(rtag, { name = "T", text = "", x = 0, y = -1, w = 120, h = 32, size = 16, color = WHITE, z = Z + 10, outline = C.navy, outlineW = 1.5 })
local function arrowBtn(name, x, label)
	local wrap = frame(stage, { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, STH / 2 + 4), Size = UDim2.fromOffset(46, 46), ZIndex = Z + 8 })
	local sc = new("UIScale", { Scale = 1 }, wrap)
	local sh = frame(wrap, { Name = "Shadow", Position = UDim2.fromOffset(0, 3), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.88, ZIndex = Z + 8 })
	corner(sh, 23)
	local f = frame(wrap, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.06, ZIndex = Z + 9 })
	corner(f, 23) local st = stroke(f, 2, C.line)
	text(f, { name = "T", text = label, x = 0, y = -2, w = 46, h = 46, size = 28, color = C.navy, z = Z + 10 })
	local b = hit(wrap, "Hit", Z + 11)
	b.Size = UDim2.new(1, 16, 1, 16) b.Position = UDim2.fromOffset(-8, -8)
	if not touchOnly then
		b.MouseEnter:Connect(function() tween(sc, 0.12, { Scale = 1.1 }, Enum.EasingStyle.Back) tween(st, 0.1, { Color = C.sky }) end)
		b.MouseLeave:Connect(function() tween(sc, 0.1, { Scale = 1 }) tween(st, 0.1, { Color = C.line }) end)
	end
	b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.88 }) end)
	return b, sc
end
local prevB, prevSc = arrowBtn("Prev", 34, "<")
local nextB, nextSc = arrowBtn("Next", STW - 34, ">")
-- text block
local nameL = text(sface, { name = "BlessingName", text = "", x = IX, y = PHONE and 10 or (STH + 18), w = IWd, h = (PHONE and 40 or 46), size = (PHONE and 34 or 40), color = C.navy, z = Z + 3, alignX = Enum.TextXAlignment.Left })
local nameSc = new("UIScale", { Scale = 1 }, nameL)
local rarL = text(sface, { name = "RarityLine", text = "", x = IX + 2, y = PHONE and 50 or (STH + 62), w = IWd - 4, h = 24, size = (PHONE and 19 or 20), color = C.slate, z = Z + 3, alignX = Enum.TextXAlignment.Left })
local countL = text(sface, { name = "Pos", text = "", x = IX + IWd - 62, y = PHONE and 14 or (STH + 28), w = 62, h = 30, size = 16, color = C.faint, z = Z + 3, alignX = Enum.TextXAlignment.Right })
do -- GuiLayoutNov11: on phones (667x375) these three labels drew at 9.8-10.4 px (emulator); one step bigger, still inside their boxes
	local glB = game:GetService("ReplicatedStorage"):FindFirstChild("GuiLayoutNov11")
	if glB and glB.Value == true and PHONE then badgeT.TextSize = 18 rtagT.TextSize = 18 countL.TextSize = 19 end
end
countL.Visible = false -- Header already shows collection progress; keep name lane clear.
local CHY = PHONE and 82 or (STH + 96)
local function chip(name, x, w, icon)
	local f = frame(sface, { Name = name, Position = UDim2.fromOffset(x, CHY), Size = UDim2.fromOffset(w, 40), BackgroundColor3 = C.area, ZIndex = Z + 3 })
	corner(f, 14) local st = stroke(f, 1.5, C.line)
	local ic = img(f, icon, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(28, 28), ZIndex = Z + 4 })
	local t = text(f, { name = "T", text = "", x = 42, y = -1, w = w - 50, h = 40, size = 18, color = C.navy, z = Z + 4, alignX = Enum.TextXAlignment.Left })
	return f, t, st
end
local abChip, abT, abSt = chip("AbilityChip", IX, PHONE and IWd or (SW - 48 - 112), IC("act_blessing"))
local cdChip, cdT = chip("CooldownChip", PHONE and IX or (SW - 24 - 102), PHONE and 170 or 102, IC("hud_timer"))
if PHONE then cdChip.Position = UDim2.fromOffset(IX, CHY + 46) end -- phone: the cooldown chip gets its own line, so its words stay full size
local descL = text(sface, { name = "Desc", text = "", x = IX + 2, y = CHY + 50, w = IWd - 4, h = 66, size = 18, color = C.slate, z = Z + 3, alignX = Enum.TextXAlignment.Left,
	alignY = Enum.TextYAlignment.Top, wrap = true })
local action = button(sface, "Action", IX, PHONE and (SH - 12 - 54) or (SH - 24 - 56), IWd, PHONE and 54 or 56, "Equip", PHONE and 26 or 28, Z + 4, "sky")

-- ===== pooled FX: rings for the equip burst =====
local fxLayer = frame(sface, { Name = "FX", Size = UDim2.fromScale(1, 1), ZIndex = Z + 20 })
local rings = {}
for i = 1, 3 do
	local r = frame(fxLayer, { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, Visible = false, ZIndex = Z + 20 })
	corner(r, 999)
	rings[i] = { f = r, st = stroke(r, 4, C.gold) }
end
local ringN = 0
local function ringAt(x, y, col, size, dur)
	if K.reduced() then return end
	ringN = ringN % #rings + 1
	local r = rings[ringN]
	r.f.Position = UDim2.fromOffset(x, y) r.f.Size = UDim2.fromOffset(16, 16) r.f.Visible = true
	r.st.Color = col r.st.Transparency = 0
	tween(r.f, dur, { Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Quad)
	tween(r.st, dur, { Transparency = 1 }, Enum.EasingStyle.Quad)
	task.delay(dur + 0.02, function() r.f.Visible = false end)
end

-- ===== state -> pixels =====
local function visibleKits()
	local list = {}
	for _, e in ipairs(cards) do if filter == "ALL" or e.k.rarity == filter then table.insert(list, e) end end
	return list
end
local function indexIn(list, kk) for i, e in ipairs(list) do if e.k == kk then return i end end return nil end
prefetchNear = function(kk)
	local list = visibleKits()
	local i = indexIn(list, kk)
	if not i or #list == 0 then return end
	for d = -2, 2 do
		local e = list[((i - 1 + d) % #list) + 1]
		if e and e.k then askRig(e.k.name) end
	end
end
local function setBadge(kind)
	if kind == "equipped" then
		badgeG.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.goldL), ColorSequenceKeypoint.new(0.5, C.gold), ColorSequenceKeypoint.new(1, C.orange) })
		badgeT.Text = "EQUIPPED" badgeIcon.Image = IC("ui_check") badgeT:FindFirstChildOfClass("UIStroke").Color = hex("B4700E")
	elseif kind == "owned" then
		badgeG.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("5FE0B9")), ColorSequenceKeypoint.new(0.5, C.teal), ColorSequenceKeypoint.new(1, C.tealD) })
		badgeT.Text = "OWNED" badgeIcon.Image = IC("ui_check") badgeT:FindFirstChildOfClass("UIStroke").Color = hex("0E8A66")
	else
		badgeG.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("8C9AB8")), ColorSequenceKeypoint.new(0.5, C.slate), ColorSequenceKeypoint.new(1, hex("46526F")) })
		badgeT.Text = "LOCKED" badgeIcon.Image = IC("ui_lock") badgeT:FindFirstChildOfClass("UIStroke").Color = hex("36405A")
	end
	local w = math.ceil(K.textW(badgeT.Text, 16)) + 46
	badge.Size = UDim2.fromOffset(w, 32) badgeT.Size = UDim2.fromOffset(w - 36, 32)
end
function updateDetail(anim)
	local kk = selected or kits[1]
	local o = owned(kk)
	local col = rcol(kk.rarity)
	anim = anim and not K.reduced()
	-- stage colours follow the rarity
	stageG.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.55, lerp(col, WHITE, 0.86)), ColorSequenceKeypoint.new(1, lerp(col, WHITE, 0.7)) })
	rays.ImageColor3 = col
	rays.ImageTransparency = SHINY[kk.rarity] and 0.62 or 0.8
	ped.BackgroundColor3 = col
	stageSt.Color = lerp(col, WHITE, 0.55)
	rtagG.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, lerp(col, WHITE, 0.3)), ColorSequenceKeypoint.new(0.5, col), ColorSequenceKeypoint.new(1, lerp(col, C.navy, 0.2)) })
	rtagT.Text = string.upper(RNAME[kk.rarity])
	rtagT:FindFirstChildOfClass("UIStroke").Color = lerp(col, C.navy, 0.45)
	local tw = math.ceil(K.textW(rtagT.Text, 16)) + 30
	rtag.Size = UDim2.fromOffset(tw, 32) rtagT.Size = UDim2.fromOffset(tw, 32)
	rtagShine(SHINY[kk.rarity] == true)
	twinkleOn(SHINY[kk.rarity] == true and o, col)
	showRig(kk, o)
	setBadge(not o and "locked" or (equipped == kk.name and "equipped" or "owned"))
	nameL.Text = string.upper(kk.name)
	fitText(nameL, PHONE and 34 or 40, 22, IWd - (PHONE and 60 or 90))
	rarL.Text = RNAME[kk.rarity] .. " Blessing"
	rarL.TextColor3 = rtext(kk.rarity)
	local list = visibleKits()
	local idx = indexIn(list, kk)
	countL.Text = idx and (idx .. " of " .. #list) or "" -- v(Nov 9): "13 of 17" (the "13 / 17" read as a broken counter next to Found 13/17)
	countL.TextColor3 = C.slate
	local ab = abilityOf(kk)
	local abName = ab and ab.name and tostring(ab.name) or nil
	local cd = ab and tonumber(ab.cooldown) or nil
	-- SOP v342: the Seraph's Q is the Flight toggle on keyboards (phones still fire the 15 s Glide)
	-- v(Nov 9): her flight has the same 15 s take-off cooldown (Flight.SERAPH_FLIGHT_COOLDOWN), so the cooldown chip stays
	if kk.name == "Seraph" and UIS.KeyboardEnabled then abName = "Flight (Q)" end
	-- Nov 10 2026 (task deafae32): flight v2 (RS.SeraphV2) runs on a 6 s meter, not a cooldown: the chip says so
	do local sv = game:GetService("ReplicatedStorage"):FindFirstChild("SeraphV2")
		if kk.name == "Seraph" and sv and sv.Value == true then abName = "Angel Flight" cd = nil end end
	-- Batch 39: the chip shows the effective cooldown with mastery applied.
	-- Batch 171: same formula the server enforces (KitManager.effAbilityCooldown):
	-- the swift augment (SOPAug == "swift", session-only, never cleared) is
	-- another x0.9 on top of mastery, and the in-round Q button already counts
	-- from it -- the card overstated the cooldown ~11% for swift holders.
	if cd then
		local mLvl = masteryLevel(kk.name)
		local eff = cd * (1 - math.min(0.10, math.floor(mLvl / 10) * 0.02))
		if player:GetAttribute("SOPAug") == "swift" then eff = eff * 0.9 end
		cd = math.floor(eff * 10 + 0.5) / 10
	end
	abChip.Visible = abName ~= nil
	cdChip.Visible = cd ~= nil
	abChip.Size = UDim2.fromOffset(PHONE and IWd or (cd and (SW - 48 - 112) or (SW - 48)), 40)
	abT.Size = UDim2.fromOffset(abChip.Size.X.Offset - 50, 40)
	abT.Text = abName or "" fitText(abT, 18, 13, abChip.Size.X.Offset - 54)
	cdT.Text = cd and (tostring(cd) .. "s cooldown") or "" fitText(cdT, 18, 12, PHONE and 118 or 52)
	if cd then cdT.Text = tostring(cd) .. "s" end
	descL.Position = PHONE and UDim2.fromOffset(IX + 2, CHY + ((abName and 46 or 0) + (cd and 46 or 0))) or UDim2.fromOffset(26, (abName or cd) and (CHY + 52) or CHY)
	if PHONE then cdChip.Position = UDim2.fromOffset(IX, abName and (CHY + 46) or CHY) descL.Size = UDim2.fromOffset(IWd - 4, math.max(40, (SH - 12 - 54 - 6) - descL.Position.Y.Offset)) end
	descL.Text = kk.desc
	descL.TextSize = 18
	if not descL.TextFits then descL.TextSize = (PHONE and 17 or 16) end
	if not descL.TextFits then descL.TextSize = (PHONE and 16 or 14) end
	-- the action button: same rules as v655
	if not o then
		if kk.name == "Chronos" then action.setLook("epic") action.set("Unlock in the Battle Pass")
		else action.setLook("gold") action.set("Roll to find") end
	elseif equipped == kk.name then
		action.setLook("grey") action.set("Equipped")
	else
		action.setLook("sky") action.set("Equip")
	end
	for _, e in ipairs(cards) do
		local on = e.k == kk
		e.st.Color = on and e.col or C.line
		e.st.Thickness = on and 3 or 2
		e.glow.BackgroundTransparency = on and 0.8 or 1
	end
	if anim then
		nameSc.Scale = 0.86 tween(nameSc, 0.24, { Scale = 1 }, Enum.EasingStyle.Back)
		flash.BackgroundTransparency = 0.35 tween(flash, 0.3, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		badgeSc.Scale = 0.6 tween(badgeSc, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
		halo.Size = UDim2.fromOffset(180, 180) tween(halo, 0.35, { Size = UDim2.fromOffset(250, 250) }, Enum.EasingStyle.Back)
	end
end
local function refreshCards()
	for _, e in ipairs(cards) do
		local o = owned(e.k)
		e.icon.ImageColor3 = o and WHITE or C.navy
		e.icon.ImageTransparency = o and 0 or 0.3
		e.disc.BackgroundColor3 = o and e.col or C.faint
		e.disc.BackgroundTransparency = o and 0.8 or 0.86
		e.ring.Color = o and e.col or C.faint
		e.lock.Visible = not o
		e.nm.TextColor3 = WHITE
		local isEq = o and equipped == e.k.name
		e.eq.Visible = isEq
		e.playShn(o and SHINY[e.k.rarity] == true)
		-- Batch 39: mastery bar follows live XP (0 XP = empty track).
		local mxp = masteryXP(e.k.name)
		local maxed = math.floor(mxp / 100) >= 50
		e.mFill.Size = UDim2.fromScale(maxed and 1 or (mxp % 100) / 100, 1)
		e.mFill.BackgroundColor3 = maxed and C.gold or e.col
	end
end
function refreshGrid(cascade)
	paintTabs(cascade)
	local list = visibleKits()
	local shown = {}
	for n, e in ipairs(list) do
		shown[e] = true
		local col, row = (n - 1) % COLS, math.floor((n - 1) / COLS)
		e.slot.Position = UDim2.fromOffset(GPX + col * GX, GPY + row * GY)
		e.slot.Visible = true
		if cascade and not K.reduced() then
			e.sc.Scale = 0.6
			e.inner.Position = UDim2.new(0.5, 0, 0.5, 18)
			task.delay(0.03 + (n - 1) * 0.028, function()
				tween(e.sc, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
				tween(e.inner, 0.26, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
			end)
		end
	end
	for _, e in ipairs(cards) do if not shown[e] then e.slot.Visible = false end end
	grid.CanvasSize = UDim2.fromOffset(0, math.max(1, math.ceil(#list / COLS)) * GY + GPY * 2 - GAPY + 6)
	grid.CanvasPosition = Vector2.new(0, 0)
	-- the showcase follows the filter (keeps the pick when it is still in the list)
	if not indexIn(list, selected) and list[1] then selected = list[1].k end
	updateDetail(cascade)
end
local function refresh()
	refreshCards()
	local f, total = 0, 17
	if Catalog and Catalog.percentOwned then f, total = Catalog.percentOwned(ownedKits) else for _, e in ipairs(cards) do if owned(e.k) and e.k.name ~= "Default" then f += 1 end end end
	foundT.Text = "Found " .. f .. "/" .. total
	local frac = total > 0 and math.clamp(f / total, 0, 1) or 0
	foundFill.Size = UDim2.fromScale(math.max(frac, 0.04), 1)
	foundShine(true)
	updateDetail(false)
end

-- ===== browse < > =====
local function step(dir)
	local list = visibleKits()
	if #list == 0 then return end
	local i = indexIn(list, selected) or 1
	i = ((i - 1 + dir) % #list) + 1
	selected = list[i].k
	K.sfx("Click", 0.45)
	updateDetail(true)
	-- keep the picked card in view
	local row = math.floor((i - 1) / COLS)
	local y = GPY + row * GY
	local view = grid.AbsoluteWindowSize.Y / math.max(k(), 0.01)
	local cy = grid.CanvasPosition.Y
	if y < cy or y + CH > cy + view then
		tween(grid, 0.25, { CanvasPosition = Vector2.new(0, math.max(0, y - 12)) }, Enum.EasingStyle.Quad)
	end
	local e = list[i]
	if e and not K.reduced() then e.sc.Scale = 0.9 tween(e.sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back) end
end
prevB.Activated:Connect(function() tween(prevSc, 0.16, { Scale = 1 }, Enum.EasingStyle.Back) step(-1) end)
nextB.Activated:Connect(function() tween(nextSc, 0.16, { Scale = 1 }, Enum.EasingStyle.Back) step(1) end)

-- ===== actions (same calls as v655) =====
local function openRoll()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local roll = pg and pg:FindFirstChild("RollUI")
	gui.Enabled = false
	if roll then task.delay(0.12, function() roll.Enabled = true end) end
end
action.btn.Activated:Connect(function()
	local kk = selected or kits[1]
	if not owned(kk) then
		if kk.name == "Chronos" then ctx.toast("Unlock Chronos in the Battle Pass!", C.navy) return end
		openRoll()
		return
	end
	if equipped == kk.name then return end
	-- v276: the server refuses kit changes while you are in a round (KitHandler v43); InRound is on during the pre-round countdown too
	if player:GetAttribute("InRound") == true then ctx.toast("Equip " .. kk.name .. " in the lobby!", hex("E8A317")) return end
	local ev = RS:FindFirstChild("SelectKit")
	if ev then ev:FireServer(kk.name) K.sfx("Equip", 0.6) end
	equipped = kk.name
	refresh()
	ctx.toast(kk.name .. " equipped!", hex("1FAA50"))
	pcall(function()
		local bp = badge.AbsolutePosition - sface.AbsolutePosition
		local s = k()
		local cx, cy = (bp.X + badge.AbsoluteSize.X / 2) / s, (bp.Y + badge.AbsoluteSize.Y / 2) / s
		ringAt(cx, cy, C.gold, 170, 0.5) ringAt(cx, cy, rcol(kk.rarity), 240, 0.7)
		local ap = action.wrap.AbsolutePosition - sface.AbsolutePosition
		ringAt((ap.X + action.wrap.AbsoluteSize.X / 2) / s, (ap.Y + action.wrap.AbsoluteSize.Y / 2) / s, C.gold, 300, 0.55)
	end)
end)

-- ===== data (same as v655) =====
local invEvent = RS:WaitForChild("InventoryUpdate", 5)
if invEvent then
	invEvent.OnClientEvent:Connect(function(actionName, data)
		if actionName == "FullKitList" then
			ownedKits = {} -- v655: exactly what the server says (a starter pick replaces Default)
			for kitName in pairs(data) do ownedKits[kitName] = true end
			refresh()
		elseif actionName == "KitAdded" then
			ownedKits[data] = true
			refresh()
		end
	end)
end
local requestEv = RS:FindFirstChild("RequestInventory")
if requestEv then requestEv:FireServer() end
player:GetAttributeChangedSignal("CurrentKit"):Connect(function()
	equipped = player:GetAttribute("CurrentKit") or "Default"
	refresh()
end)
-- Batch 39: a KO/win while the panel is open moves the bars at once.
player.AttributeChanged:Connect(function(attr)
	if string.sub(attr, 1, 10) == "MasteryXP_" then
		refreshCards()
		if gui.Enabled then updateDetail(false) end
	end
end)

-- ===== living stage: the rig turns (Heartbeat only while open), the rays turn (tween) =====
local spinConn, raysTw
local function spinOn(on)
	if spinConn then spinConn:Disconnect() spinConn = nil end
	if raysTw then raysTw:Cancel() raysTw = nil end
	if not on or K.reduced() then return end
	rays.Rotation = 0
	raysTw = tween(rays, 40, { Rotation = 360 }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1)
	spinConn = RunService.Heartbeat:Connect(function(dt)
		if not rig.model or not rig.base then return end
		dt = math.min(dt, 0.1)
		rig.boost = rig.boost * math.exp(-dt * 4.5)
		rig.ang = (rig.ang + dt * (math.rad(26) + rig.boost)) % (math.pi * 2)
		local bob = 0.12 * math.sin((os.clock() - rig.t0) * 6.28 / 2.6)
		local o = nearO()
		if rig.camRel then cam.CFrame = o * rig.camRel end
		rig.model:PivotTo(o * CFrame.new(0, bob, 0) * CFrame.Angles(0, rig.ang, 0) * rig.base)
	end)
end
-- a rig can arrive after this script runs (lag pass: sent on demand into PlayerGui.SOPBlessingPreview; switch off: the
-- server copies the old shared ReplicatedStorage.BlessingPreview on start)
local function watchPreview(f)
	f.ChildAdded:Connect(function(c)
		task.defer(function() if selected and c.Name == selected.name then rigCache[c.Name] = nil updateDetail(false) end end)
	end)
	if selected then rigCache[selected.name] = nil updateDetail(false) end
end
task.spawn(function()
	local pg = player:WaitForChild("PlayerGui")
	local own = pg:FindFirstChild("SOPBlessingPreview")
	if own then watchPreview(own) else
		local cn
		cn = pg.ChildAdded:Connect(function(c) if c.Name == "SOPBlessingPreview" then cn:Disconnect() watchPreview(c) end end)
	end
end)
task.spawn(function()
	local f = RS:WaitForChild("BlessingPreview", 60)
	if f then watchPreview(f) end
end)

ctx.opts.onOpen = function()
	filter = "ALL"
	for _, kk in ipairs(kits) do if kk.name == equipped then selected = kk end end
	refreshCards()
	refreshGrid(false)
	refresh()
	-- the equipped card in view
	local list = visibleKits()
	local i = indexIn(list, selected) or 1
	grid.CanvasPosition = Vector2.new(0, math.max(0, GPY + math.floor((i - 1) / COLS) * GY - GY))
	spinOn(true)
	task.defer(function()
		if K.reduced() then return end
		ctx.popScale.Scale = 0.82
		tween(ctx.popScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		fader.Visible = true fader.BackgroundTransparency = 0
		tween(fader, 0.25, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		task.delay(0.27, function() fader.Visible = false end)
		show.Position = UDim2.fromOffset(SX + 40, SY) showSc.Scale = 0.94
		tween(show, 0.32, { Position = UDim2.fromOffset(SX, SY) }, Enum.EasingStyle.Back)
		tween(showSc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
		local n = 0
		for _, e in ipairs(list) do
			n += 1
			e.sc.Scale = 0.6 e.inner.Position = UDim2.new(0.5, 0, 0.5, 18)
			task.delay(0.06 + (n - 1) * 0.025, function()
				tween(e.sc, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
				tween(e.inner, 0.26, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
			end)
		end
		rig.boost = math.rad(540)
	end)
end
ctx.opts.onClose = function() spinOn(false) twinkleOn(false, C.gold) pcall(trimRigs, 1) end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function() if gui.Enabled then spinOn(true) updateDetail(false) end end)
selected = kits[1]
refreshCards()
refreshGrid(false)
refresh()
ctx.ready()
if lazyOpen then -- LAG PASS 2: built on the first open; now open it the normal way (SopUI's open: pop-in, dim, onOpen, controller selection)
	gui.Enabled = true
	task.defer(function() if gui.Enabled then pcall(function() DP.selectFirst(gui) end) end end)
end
````

## s0298-part-1

Path: `StarterGui/BlessingsGUI/DarkSkin.client.lua`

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

## s0299-part-1

Path: `StarterGui/BrainrotUI/ButtonAnimator.client.lua`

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

## s0300-part-1

Path: `StarterGui/BrainrotUI/CloseButtonScript.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `899066e16f6885595b0913a700ea55f5e1cf9f715641c0ba037454ca580b33d6`.

````lua
local gui = script.Parent
local close = gui:WaitForChild("LikeFrame", 10)
if close then close = close:WaitForChild("Top", 10) end
if close then close = close:WaitForChild("Main", 10) end
if close then close = close:WaitForChild("Close", 10) end

if close then
	close.MouseButton1Click:Connect(function()
		gui.Enabled = false
	end)
end
````

## s0301-part-1

Path: `StarterGui/BrainrotUI/DarkSkin.client.lua`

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

## s0302-part-1

Path: `StarterGui/BrainrotUI/RewardsView.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `3af8ca571aecb3db7cea291ca48a8adc37d1af3a77d988b41b3f0614d7a91cd3`.

````lua
-- RewardsView v841 (Tab, Nov 9 2026 overnight, SOP Test): the Free Rolls / Invite Friends panel, rebuilt on SOPWhiteKit.
-- Owner, Nov 8 11:00 PM: "make the ... Invite friends GUI ... way better 1000000000x better".
-- LOOK: white pearl panel (pearl header band, gold hairline, gold-ring medallion, vector X, layered soft shadow), a sky hero banner
--   (the dice on a turning sunburst + glow + sparkles, "FREE 10 ROLLS EVERY DAY", a gold +10 ticket), the two steps as roomy
--   side-by-side cards joined by an AND badge (each with its number / done check, icon, what to do and its button), the like line,
--   then INVITE FRIENDS, the big CLAIM (gold only when both steps are done) and the countdown.
-- DATA / LOGIC unchanged from v827 (the state / favorite / group / invite / claim / open code below is the v827 code, verbatim):
--   ServerScriptService.InviteRewards rule (10 Rolls once per UTC day, group AND favorite), the same remote calls
--   (InviteRewards "fav" / "group" / "step","invite" / "claim",fav), the same attributes, the HUD red dot, the 5 s live re-check.
-- Other GUIs: SopUI's panel hides them while this is open (PanelHud) and puts them back on close.
-- ROLLBACK: place version v840 has the v827 RewardsView source.
do -- InviteGuiNov12 (Tab GUI-E, Nov 12): while ReplicatedStorage.InviteGuiNov12 is true, the sibling RewardsViewNov12 builds this panel
	local sw = game:GetService("ReplicatedStorage"):WaitForChild("InviteGuiNov12", 5)
	if sw and sw:IsA("BoolValue") and sw.Value == true and script.Parent:FindFirstChild("RewardsViewNov12") then return end
end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local function svc(n) local ok, s = pcall(function() return game:GetService(n) end) return ok and s or nil end
local SocialService = svc("SocialService")
local AvatarEditorService = svc("AvatarEditorService")
local GroupService = svc("GroupService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local LOBBY_ONLY = false
local legacy = gui:FindFirstChild("LikeFrame")
if legacy then
	legacy.Visible = false
	for _, d in ipairs(legacy:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
			for _, cp in utf8.codes(d.Text) do if cp > 127 then d.Text = "" break end end
		end
	end
end

local hex, WHITE = K.hex, K.WHITE
local frame, corner, img, hit, new, tween = K.frame, K.corner, K.img, K.hit, K.new, K.tween
local ART = K.Art
local FONT = K.FONT
local okCfg, ShopConfig = pcall(function() return require(RS:WaitForChild("ShopConfig", 10)) end)
local SART = (okCfg and type(ShopConfig) == "table" and ShopConfig.Art) or {}
local touchOnly = UIS.TouchEnabled and not UIS.MouseEnabled

local WK = require(RS:WaitForChild("SOPWhiteKit"))
-- ===== the one white scheme (SOPWhiteKit) =====
local C = table.clone(WK.C)
C.red = hex("F2423C")
local RAR = WK.RAR
local tint, stroke, text, fitText, grad, fade = WK.tint, WK.stroke, WK.text, WK.fit, WK.grad, WK.fade
local function grad3(o, a, b, c, rot) return grad(o, { a, b, c }, rot or 90, { 0, 0.5, 1 }) end
local function button(parent, name, x, y, w, h, label, size, z, kind, icon)
	return WK.button(parent, { name = name, x = x, y = y, w = w, h = h, label = label, size = size, z = z, kind = kind, icon = icon })
end
-- looping motion: played while open, parked when closed / reduced motion
local Lp = WK.loops()
local function loop(obj, prop, from, to, t, style, rev) Lp.add(obj, prop, from, to, t, style, rev or false) end
local function stopLoops() Lp.stop() end
local function startLoops() Lp.start() end

local function hms(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
end
local function utcNow()
	local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
	return (ok and type(t) == "number") and math.floor(t) or os.time()
end
local function untilMidnight() return 86400 - (utcNow() % 86400) end
-- LAG PASS 3 (Tab, Nov 10 2026, the owner: "SUPER SUPER laggy ... change stuff visually so it looks the same visually yet takes up
-- less lag"): this panel used to build all of its objects the moment a player joined, for a panel most players open later or never.
-- Now it is built the first time it is opened (whatever opens it sets Enabled, as before), then opens exactly as before (ctx.ready()
-- runs the normal open; a controller's selection lands inside it). What it did at join for the rest of the game still runs at join
-- (the HUD's red dot on the Free Rolls button).
-- SWITCH: ReplicatedStorage.SOPLazyMenus (BoolValue, default true). false = built at join as before.
local lazyOpen = false
do
	local f = RS:FindFirstChild("SOPLazyMenus")
	if f and f:IsA("BoolValue") and f.Value == true then
		gui.Enabled = false -- (as before: closed until something opens it)
		-- built, a panel is never switched off by another open panel (PanelHud); the same holds before it is built
		pcall(function() gui:SetAttribute("PanelHudKeep", true) end)
		-- the HUD's red "!" dot on the Free Rolls button (today's rolls not claimed yet): same dot, same 1 s check, from join
		task.spawn(function()
			while not lazyOpen and gui.Parent do
				pcall(function()
					local last = tonumber(player:GetAttribute("InviteRollsLastClaim")) or 0
					local claimed = last > 0 and os.date("!%Y-%m-%d", last) == os.date("!%Y-%m-%d", utcNow())
					local pgx = player:FindFirstChildOfClass("PlayerGui")
					local hud = pgx and pgx:FindFirstChild("HUD")
					local hb = hud and hud:FindFirstChild("Icon")
					if hb and hb:IsA("GuiObject") then
						local dot = hb:FindFirstChild("RewardsDot")
						if not dot then
							dot = new("Frame", { Name = "RewardsDot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.16),
								Size = UDim2.fromScale(0.34, 0.34), BackgroundColor3 = C.red, ZIndex = (hb.ZIndex or 1) + 5 }, hb)
							new("UIAspectRatioConstraint", { AspectRatio = 1 }, dot)
							corner(dot, 999)
							stroke(dot, 2.5, WHITE)
							new("TextLabel", { Name = "Bang", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "!", TextScaled = true,
								Font = FONT, TextColor3 = WHITE, ZIndex = (hb.ZIndex or 1) + 6 }, dot)
						end
						dot.Visible = not claimed
					end
				end)
				task.wait(1)
			end
		end)
		local sig = gui:GetPropertyChangedSignal("Enabled")
		while not gui.Enabled do
			sig:Wait()
			if not gui.Enabled then task.wait() end -- (a test emulator whose Wait returns at once still yields here)
		end
		lazyOpen = true
	end
end
gui.Enabled = false -- (lazy: closed while it builds; it opens the normal way at the end of this script)

local ICON = {
	star = "rbxassetid://83348063130072",
	group = "rbxassetid://96989933570121",
	check = "rbxassetid://130526356070677",
	timer = "rbxassetid://80031726661097",
	lock = "rbxassetid://73745952581785",
}
local ROLL_BIG = SART.roll4 or "rbxassetid://113175513768343"
local ROLL_BAL = SART.bal_roll or "rbxassetid://77170855709570"
local okFR, FR = pcall(function() return require(RS:WaitForChild("FreeRollsConfig", 10)) end)
if not okFR or type(FR) ~= "table" then FR = {} end
local REWARD = tonumber(FR.Reward) or 10
local function groupId()
	local id = tonumber(FR.GroupId) or 0
	if id <= 0 then id = tonumber(okCfg and type(ShopConfig) == "table" and ShopConfig.GroupId) or 0 end
	return (id and id > 0) and math.floor(id) or 0
end
local GROUP = groupId()
local groupOn = GROUP ~= 0
local remote = RS:WaitForChild("InviteRewards", 10)

-- ===== panel =====
-- v(Nov 9 phone layouts p2): on a phone (390 pt tall) the 664-tall panel shrank to ~48 % (text 7 px, buttons 24 px).
-- Phones get a 436-tall panel (scale ~0.67): shorter header, a slimmer top card (the like line moves into it), compact
-- step cards and a tighter bottom row. PC / tablet / console are unchanged.
local PHONE = DP.IsPhone == true
local W, H = (PHONE and 960 or 1060), (PHONE and 436 or 664) -- Nov 10 GUI part 2: phones 960 wide (was 1060), ~10 % bigger on screen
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
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "", OV = { L = 20, R = 20, T = 24, B = 16 }, displayOrder = math.max(gui.DisplayOrder, 192),
	name = "FreeRollsMain", lobbyOnly = LOBBY_ONLY })
local panel, pop = ctx.panel, ctx.pop
local shell = WK.shell(ctx, { title = "Free Rolls", sub = "Two quick steps, then claim free rolls every day.", icon = ART.ic_invite or ROLL_BIG,
	accent = C.sky, headerH = (PHONE and 84 or 108), loops = Lp, seed = 4, subW = (PHONE and 600 or 520) })
local IW, IH, Z, HHd = shell.IW, shell.IH, shell.Z, shell.HH
-- rolls balance chip (left of the X)
local BCW, BCH = 176, 50
local bChip, balText = WK.chip(panel, { name = "RollsChip", x = IW - 92 - BCW, y = math.floor(HHd / 2 - BCH / 2), w = BCW, h = BCH, icon = ROLL_BAL, text = "0", size = 24,
	z = Z + 3, bg = C.rollT, line = tint(C.roll, 0.55), color = hex("2569BF") })

-- hero banner
local HX, HY, HW, HH = 20, HHd + (PHONE and 10 or 16), IW - 40, (PHONE and 104 or 156)
local hero = frame(panel, { Name = "Hero", Position = UDim2.fromOffset(HX, HY), Size = UDim2.fromOffset(HW, HH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z })
corner(hero, 28)
grad3(hero, hex("D9ECFF"), C.skyT, WHITE, 0)
stroke(hero, 2, hex("CFE3FA"))
local DX = PHONE and 70 or 104
WK.glow(hero, DX, HH / 2, (PHONE and 62 or 92), C.sky, Z + 1, 1.1)
local rays = WK.rays(hero, DX, HH / 2, (PHONE and 104 or 150), WHITE, Z + 1, 9, 0.85)
loop(rays, "Rotation", 0, 360, 24)
local heroIcon = img(hero, ROLL_BIG, { Name = "Dice", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(DX, HH / 2), Size = UDim2.fromOffset((PHONE and 84 or 122), (PHONE and 84 or 122)), ZIndex = Z + 3 })
loop(heroIcon, "Position", UDim2.fromOffset(DX, HH / 2 - 4), UDim2.fromOffset(DX, HH / 2 + 5), 1.5, Enum.EasingStyle.Sine, true)
loop(heroIcon, "Rotation", -6, 6, 2.2, Enum.EasingStyle.Sine, true)
WK.sparkleField(hero, Lp, { x = 30, y = 16, w = (PHONE and 110 or 170), h = HH - 32 }, 6, { WHITE, C.gold, C.skyL }, Z + 4, 31)
WK.sparkleField(hero, Lp, { x = HW - (PHONE and 180 or 260), y = 14, w = (PHONE and 160 or 230), h = HH - 28 }, 5, { WHITE, C.gold }, Z + 2, 32)
local HTX = PHONE and 136 or 200
local HTW = PHONE and (HW - 290) or (HW - 420)
local headline = WK.etext(hero, { name = "Headline", text = "FREE " .. REWARD .. " ROLLS EVERY DAY", x = HTX, y = (PHONE and 8 or 26), w = HTW, h = (PHONE and 46 or 58), size = (PHONE and 40 or 48), color = C.navy, z = Z + 3,
	alignX = Enum.TextXAlignment.Left, emboss = WHITE, drop = 3 })
fitText(headline, PHONE and 40 or 48, 24, HTW - 10)
local heroSub = text(hero, { name = "HeroSub", text = "Join the group AND favorite the game. You need both.", x = HTX + 2, y = (PHONE and 52 or 88), w = HTW - 10, h = (PHONE and 24 or 30), size = (PHONE and 19 or 21), color = C.slate, z = Z + 3,
	alignX = Enum.TextXAlignment.Left })
fitText(heroSub, PHONE and 19 or 21, PHONE and 17 or 14, HTW - 10)
-- the gold +10 ticket
local TKX = PHONE and (HW - 76) or (HW - 112)
local tkParent, tkPos = hero, UDim2.fromOffset(TKX, HH / 2)
if PHONE then -- phone: the same ticket drawn at 78 % in a holder, so it fits the slimmer card
	tkParent = frame(hero, { Name = "TicketHolder", AnchorPoint = Vector2.new(0.5, 0.5), Position = tkPos, Size = UDim2.fromOffset(122, 122), ZIndex = Z + 3 })
	new("UIScale", { Scale = 0.78 }, tkParent)
	tkPos = UDim2.fromOffset(61, 61)
end
local ticket = frame(tkParent, { Name = "Ticket", AnchorPoint = Vector2.new(0.5, 0.5), Position = tkPos, Size = UDim2.fromOffset(122, 122), ZIndex = Z + 3 })
local tkSc = new("UIScale", { Scale = 1 }, ticket)
local tkDrop = frame(ticket, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("C77812"), ZIndex = Z + 3 })
corner(tkDrop, 999)
local tkFace = frame(ticket, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 4 })
corner(tkFace, 999)
grad3(tkFace, hex("FFE29A"), C.gold, C.orange, 90)
stroke(tkFace, 4, WHITE, 0.2)
local tkIn = frame(ticket, { Name = "Inner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.82, ZIndex = Z + 5 })
corner(tkIn, 999)
stroke(tkIn, 2, WHITE, 0.45)
local tkT = text(ticket, { name = "Amount", text = "+" .. REWARD, x = 0, y = 20, w = 122, h = 50, size = 46, color = WHITE, z = Z + 6 })
local tkSt = stroke(tkT, 3, hex("A35F08")) tkSt.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
local tkL = text(ticket, { name = "Label", text = "ROLLS", x = 0, y = PHONE and 66 or 68, w = 122, h = PHONE and 30 or 26, size = PHONE and 25 or 21, color = WHITE, z = Z + 6 }) -- bug hunt 2: 25 on phones (the ticket draws at 78 %: 12 px on iPhone 15)
local tkLs = stroke(tkL, 2, hex("A35F08")) tkLs.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
loop(tkSc, "Scale", 1, 1.06, 0.9, Enum.EasingStyle.Sine, true)
loop(ticket, "Rotation", -5, 5, 1.7, Enum.EasingStyle.Sine, true)

-- the two steps, side by side, joined by an AND badge
local RY, RH = HY + HH + (PHONE and 10 or 18), (PHONE and 118 or 178)
local SGAP = 56
local SW = math.floor((IW - 40 - SGAP) / 2)
local rows = {}
local function row(i, key, title, icon, col, btnLabel)
	local x = 20 + (i - 1) * (SW + SGAP)
	local slot = frame(panel, { Name = "Step" .. key .. "Slot", Position = UDim2.fromOffset(x, RY), Size = UDim2.fromOffset(SW, RH), ZIndex = Z })
	local sh = frame(slot, { Name = "Shadow", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.93, ZIndex = Z })
	corner(sh, 26)
	local r = frame(slot, { Name = "Step" .. key, Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z })
	corner(r, 26)
	local st = stroke(r, 2, C.line)
	local wash = frame(r, { Name = "Wash", Size = UDim2.new(0, (PHONE and 124 or 150), 1, 0), BackgroundColor3 = WHITE, ZIndex = Z })
	corner(wash, 26)
	grad(wash, { tint(col, 0.8), tint(col, 0.94), WHITE }, 0, { 0, 0.7, 1 })
	-- icon disc (big) with the number / check badge on its corner
	local disc = frame(r, { Name = "IconDisc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((PHONE and 62 or 80), RH / 2), Size = UDim2.fromOffset((PHONE and 84 or 104), (PHONE and 84 or 104)), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
	corner(disc, 999)
	local dst = stroke(disc, 3, WHITE)
	grad(dst, { tint(col, 0.3), col }, 45)
	local dIn = frame(disc, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.84), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
	corner(dIn, 999)
	grad(dIn, { WHITE, tint(col, 0.75) }, 90)
	local ic = img(r, icon, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((PHONE and 62 or 80), RH / 2), Size = UDim2.fromOffset((PHONE and 54 or 66), (PHONE and 54 or 66)), ZIndex = Z + 2 })
	loop(ic, "Rotation", -5, 5, 1.6 + i * 0.3, Enum.EasingStyle.Sine, true)
	local circ = frame(r, { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((PHONE and 96 or 120), RH / 2 - (PHONE and 32 or 40)), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = C.area, ZIndex = Z + 3 })
	corner(circ, 21)
	local cst = stroke(circ, 3, WHITE)
	local num = text(circ, { name = "Num", text = tostring(i), x = 0, y = 0, w = 42, h = 42, size = 22, color = C.slate, z = Z + 4 })
	local chk = img(circ, ICON.check, { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26, 26), Visible = false, ZIndex = Z + 4 })
	local tx = PHONE and 124 or 152
	local stepNo = text(r, { name = "StepNo", text = "STEP " .. i, x = tx, y = 22, w = SW - tx - 16, h = 20, size = 16, color = WK.shade(col, 0.2), z = Z + 2, alignX = Enum.TextXAlignment.Left })
	if PHONE then stepNo.Visible = false end -- phone: the number already sits on the icon disc
	local tl = text(r, { name = "Title", text = title, x = tx, y = (PHONE and 6 or 42), w = SW - tx - 16, h = 34, size = 29, color = C.navy, z = Z + 2, alignX = Enum.TextXAlignment.Left })
	fitText(tl, 29, PHONE and 22 or 18, SW - tx - 20)
	local sub = text(r, { name = "Sub", text = "", x = tx + 1, y = (PHONE and 38 or 76), w = SW - tx - 18, h = 22, size = PHONE and 18 or 17, color = C.slate, z = Z + 2, alignX = Enum.TextXAlignment.Left })
	local BW2, BH2 = SW - tx - 22, (PHONE and 52 or 54)
	local b = button(r, "Go", tx, RH - BH2 - (PHONE and 6 or 22), BW2, BH2, btnLabel, 25, Z + 3, "sky")
	rows[key] = { r = r, st = st, circ = circ, cst = cst, num = num, chk = chk, sub = sub, b = b, label = btnLabel }
end
row(1, "group", "Join the group", ICON.group, C.roll, "JOIN")
row(2, "favorite", "Favorite the game", ICON.star, C.gold, "FAVORITE")
-- AND badge between the cards
local andB = frame(panel, { Name = "AndBadge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(20 + SW + SGAP / 2, RY + RH / 2), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = WHITE, ZIndex = Z + 4 })
corner(andB, 999)
local andSt = stroke(andB, 3, WHITE)
grad(andSt, { C.goldL, C.gold, C.orange }, 45)
text(andB, { name = "Text", text = "AND", x = 0, y = 0, w = 50, h = 50, size = 17, color = C.goldInk, z = Z + 5 })
local likeY = RY + RH + 12
if PHONE then -- phone: the like line sits in the top card, under its subtitle
	text(hero, { name = "Like", text = "...and leave a like on the game page! It really helps.", x = HTX + 2, y = 76, w = HTW - 10, h = 22, size = PHONE and 18 or 17, color = C.slate, z = Z + 3,
		alignX = Enum.TextXAlignment.Left })
	likeY = RY + RH + 10 - 36
else
text(panel, { name = "Like", text = "...and leave a like on the game page! It really helps.", x = 20, y = likeY, w = IW - 40, h = 26, size = 19, color = C.slate, z = Z + 2 })
end

-- bottom: invite (left), CLAIM (centre), steps chip (right), countdown under CLAIM
local BY = likeY + 36
local CBW, CBH = (PHONE and 300 or 320), (PHONE and 62 or 74)
local claimBtn = button(panel, "Claim", (IW - CBW) / 2, BY, CBW, CBH, "CLAIM", 36, Z + 4, "grey")
local claimPulse = new("UIScale", { Scale = 1 }, claimBtn.face)
local SBH = PHONE and 54 or 58
local invBtn = button(panel, "Invite", 24, BY + (PHONE and 4 or 10), 240, SBH, "INVITE FRIENDS", 22, Z + 4, "teal", ART.ic_invite)
local stepChip = frame(panel, { Name = "StepsChip", Position = UDim2.fromOffset(IW - 24 - 220, BY + (PHONE and 4 or 10)), Size = UDim2.fromOffset(220, SBH), BackgroundColor3 = C.area, ZIndex = Z + 1 })
corner(stepChip, 29) stroke(stepChip, 1.5, C.line)
local stepText = text(stepChip, { name = "Text", text = "0 / 2 done", x = 0, y = 0, w = 220, h = SBH, size = 22, color = C.slate, z = Z + 2 })
local timer = text(panel, { name = "Timer", text = "", x = 20, y = BY + CBH + (PHONE and 4 or 12), w = IW - 40, h = (PHONE and 24 or 26), size = 19, color = C.slate, z = Z + 2 })

-- ===== state =====
local function favDone() return player:GetAttribute("InviteStep_Favorite") == true end
local function groupDone() return groupOn and player:GetAttribute("InviteStep_Group") == true end
local function claimedToday()
	local last = tonumber(player:GetAttribute("InviteRollsLastClaim")) or 0
	return last > 0 and os.date("!%Y-%m-%d", last) == os.date("!%Y-%m-%d", utcNow())
end
local pending = {}
local claiming = false
local lastState
local function setRow(k, done, subText)
	local e = rows[k]
	e.chk.Visible = done
	e.num.Visible = not done
	e.circ.BackgroundColor3 = done and C.teal or C.area
	e.cst.Color = done and C.tealD or C.line
	e.st.Color = done and tint(C.teal, 0.45) or C.line
	e.r.BackgroundColor3 = done and hex("F4FCF9") or WHITE
	e.sub.Text = subText
	if PHONE then fitText(e.sub, 19, 18, e.sub.Size.X.Offset - 2) end -- bug hunt 2: 19 (12 px on iPhone 15) when it fits the row
	e.sub.TextColor3 = done and C.tealD or C.slate
	if not pending[k] then
		e.b.setLook(done and "grey" or "sky")
		e.b.set(done and "DONE" or e.label)
	end
end
local function refresh()
	balText.Text = K.format(player:GetAttribute("Rolls") or 0)
	fitText(balText, 24, 14, BCW - 64)
	local g, f = groupDone(), favDone()
	if not groupOn then
		setRow("group", false, PHONE and "Group coming soon!" or "Group coming soon. Check back!") -- bug hunt 2: shorter on phones so it stays 12 px
		if not pending.group then rows.group.b.setLook("grey") rows.group.b.set("SOON") end
	else
		setRow("group", g, g and "Done! You're in the group." or "Tap JOIN, then come back here.")
	end
	setRow("favorite", f, f and "Done! Thanks for the favorite." or "Tap FAVORITE and hit the star.")
	local n = (g and 1 or 0) + (f and 1 or 0)
	stepText.Text = n .. " / 2 done"
	stepText.TextColor3 = n == 2 and C.tealD or C.slate
	stepChip.BackgroundColor3 = n == 2 and C.tealT or C.area
	local state
	if claimedToday() then
		state = "wait"
		timer.Text = "Claimed! Next " .. REWARD .. " rolls in " .. hms(untilMidnight())
	elseif n < 2 then
		state = "locked"
		timer.Text = groupOn and "Do both steps to unlock CLAIM" or "The group step opens soon"
	else
		state = "ready"
		timer.Text = "Ready! Resets in " .. hms(untilMidnight())
	end
	if not claiming then
		claimBtn.set(state == "wait" and "CLAIMED" or "CLAIM")
		claimBtn.setLook(state == "ready" and "gold" or "grey")
	end
	if state ~= lastState then lastState = state claimPulse.Scale = 1 end
	-- HUD dot on the Free Rolls button: today's rolls not claimed yet
	local hud = player:FindFirstChildOfClass("PlayerGui") and player:FindFirstChildOfClass("PlayerGui"):FindFirstChild("HUD")
	local hb = hud and hud:FindFirstChild("Icon")
	if hb and hb:IsA("GuiObject") then
		local dot = hb:FindFirstChild("RewardsDot")
		if not dot then
			dot = new("Frame", { Name = "RewardsDot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.16),
				Size = UDim2.fromScale(0.34, 0.34), BackgroundColor3 = C.red, ZIndex = (hb.ZIndex or 1) + 5 }, hb)
			new("UIAspectRatioConstraint", { AspectRatio = 1 }, dot)
			corner(dot, 999)
			stroke(dot, 2.5, WHITE)
			new("TextLabel", { Name = "Bang", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "!", TextScaled = true,
				Font = FONT, TextColor3 = WHITE, ZIndex = (hb.ZIndex or 1) + 6 }, dot)
		end
		dot.Visible = not claimedToday()
	end
	return state
end

-- ===== favorite: Roblox's real favorite prompt + a live GetFavorite read =====
local function isFavorited()
	if not AvatarEditorService then return false end
	local ok, fav = pcall(function() return AvatarEditorService:GetFavorite(game.PlaceId, Enum.AvatarItemType.Asset) end)
	return ok and fav == true
end
local function sendFav(v) if remote then remote:FireServer("fav", v == true) end end
local function promptFavorite()
	if isFavorited() then return true end
	if not AvatarEditorService then return false end
	local done, result = false, nil
	local okC, conn = pcall(function() return AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(r) done = true result = r end) end)
	if not okC or not conn then return false end
	local ok = pcall(function() AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true) end)
	if not ok then conn:Disconnect() return false end
	local t0 = os.clock()
	while not done and os.clock() - t0 < 30 do task.wait(0.1) end
	conn:Disconnect()
	task.wait(0.5)
	return isFavorited() or result == Enum.AvatarPromptResult.Success
end
rows.favorite.b.btn.Activated:Connect(function()
	if favDone() or pending.favorite then return end
	pending.favorite = true
	rows.favorite.b.set("...")
	task.spawn(function()
		local fav = promptFavorite()
		sendFav(fav)
		pending.favorite = nil
		if fav then ctx.toast("Thanks for the favorite! Step done!", C.tealD)
		else ctx.toast("Tap the star to favorite the game!", C.navy) end
		task.delay(0.6, refresh)
		refresh()
	end)
end)
-- ===== group: Roblox's join prompt; membership is checked by the server =====
rows.group.b.btn.Activated:Connect(function()
	if not groupOn then ctx.toast("The group is coming soon!", C.navy) return end
	if groupDone() or pending.group then return end
	pending.group = true
	rows.group.b.set("...")
	task.spawn(function()
		local ok = GroupService and pcall(function() return GroupService:PromptJoinAsync(GROUP) end)
		if not ok then ctx.toast("Join the group from the game page!", C.navy) end
		if remote then remote:FireServer("group") end
		task.wait(2)
		pending.group = nil
		refresh()
		if not groupDone() and ok then ctx.toast("Join the group to finish this step!", C.navy) end
	end)
end)
-- ===== invite (kept from v2/v3: Roblox's invite prompt; optional now) =====
local inviteOpenedAt
if SocialService then
	pcall(function()
		SocialService.GameInvitePromptClosed:Connect(function(sender, recipientIds)
			if sender ~= player then return end
			local sent = type(recipientIds) == "table" and #recipientIds > 0
			local engaged = inviteOpenedAt ~= nil and (os.clock() - inviteOpenedAt) >= 4
			inviteOpenedAt = nil
			if sent or engaged then
				if remote then remote:FireServer("step", "invite") end
				ctx.toast("Invite sent! Thanks!", C.tealD)
			end
		end)
	end)
end
invBtn.btn.Activated:Connect(function()
	task.spawn(function()
		local okCan, can = pcall(function() return SocialService and SocialService:CanSendGameInviteAsync(player) end)
		if okCan and can then
			inviteOpenedAt = os.clock()
			local ok = pcall(function() SocialService:PromptGameInvite(player) end)
			if not ok then inviteOpenedAt = nil ctx.toast("Invites aren't available right now", C.navy) end
		else
			ctx.toast("Invites aren't available on this device", C.navy)
		end
	end)
end)
-- ===== claim (grey when not ready; a tap then says what is missing) =====
local function missingText()
	local m = {}
	if not groupOn then return "The group step opens soon!" end
	if not groupDone() then table.insert(m, "join the group") end
	if not favDone() then table.insert(m, "favorite the game") end
	if #m == 0 then return "Do both steps to get your " .. REWARD .. " rolls!" end
	return "First " .. table.concat(m, " and ") .. "!"
end
claimBtn.btn.Activated:Connect(function()
	local st = refresh()
	if st == "wait" then ctx.toast("Next " .. REWARD .. " rolls in " .. hms(untilMidnight()) .. "!", C.navy) return end
	if st == "locked" then ctx.toast(missingText(), C.navy) return end
	if claiming or not remote then return end
	claiming = true
	claimBtn.set("...")
	task.spawn(function()
		local fav = isFavorited()
		remote:FireServer("claim", fav)
		task.delay(5, function() if claiming then claiming = false refresh() end end)
	end)
end)
if remote then
	remote.OnClientEvent:Connect(function(status, a)
		claiming = false
		if status == "claimed" then
			K.sfx("Claim", 0.6)
			if not K.reduced() and gui.Enabled then
				local ap, as = heroIcon.AbsolutePosition, heroIcon.AbsoluteSize
				local p = ap + as / 2
				pcall(function()
					ctx.fx:burst(ctx.overlay, ROLL_BIG, p, ctx.fitScale.Scale, 12)
					ctx.fx:burst(ctx.overlay, ART.fx_sparkle, p, ctx.fitScale.Scale)
				end)
			end
			ctx.toast("+" .. tostring(a or REWARD) .. " Rolls! Spend them in Roll!", C.tealD)
		elseif status == "wait" then
			ctx.toast("Next " .. REWARD .. " rolls in " .. hms(tonumber(a) or untilMidnight()) .. "!", C.navy)
		elseif status == "steps" or status == "nogroup" then
			ctx.toast(missingText(), C.navy)
		else
			ctx.toast("That didn't work, try again!", C.navy)
		end
		refresh()
	end)
end
for _, a in ipairs({ "InviteStep_Favorite", "InviteStep_Group", "InviteRollsLastClaim", "Rolls" }) do
	player:GetAttributeChangedSignal(a):Connect(refresh)
end

-- ===== open / close =====
local openGen = 0
ctx.opts.onOpen = function()
	if legacy then legacy.Visible = false end
	refresh()
	startLoops()
	shell.intro({ hero, rows.group.r.Parent, rows.favorite.r.Parent, andB })
	if DP.IsConsole then pcall(function() GuiService.SelectedObject = claimBtn.btn end) end
	openGen += 1
	local gen = openGen
	-- live checklist while open: favorite read here, group read by the server, every 5 s
	task.spawn(function()
		while gui.Enabled and gen == openGen do
			if not pending.favorite then
				local f = isFavorited()
				if f ~= favDone() then sendFav(f) end
			end
			if groupOn and remote and not pending.group then remote:FireServer("group") end
			task.wait(5)
		end
	end)
end
ctx.opts.onClose = function() openGen += 1 stopLoops() claimPulse.Scale = 1 end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function()
	if not gui.Enabled then return end
	if K.reduced() then stopLoops() else startLoops() end
end)
refresh()
-- 1 Hz: the countdown, the HUD dot, and a gentle pulse on CLAIM while ready
task.spawn(function()
	local up = false
	while gui.Parent do
		refresh()
		if lastState == "ready" and gui.Enabled and not K.reduced() then
			up = not up
			tween(claimPulse, 0.5, { Scale = up and 1.06 or 1 })
		elseif claimPulse.Scale ~= 1 then
			up = false
			claimPulse.Scale = 1
		end
		task.wait(1)
	end
end)
ctx.ready()
if lazyOpen then -- LAG PASS 3: built on the first open; now open it the normal way (SopUI's open: pop-in, dim, onOpen, controller selection)
	gui.Enabled = true
	task.defer(function() if gui.Enabled then pcall(function() require(RS:WaitForChild("DeviceProfile")).selectFirst(gui) end) end end)
end
````

## s0303-part-1

Path: `StarterGui/BrainrotUI/RewardsViewNov12.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `5f40562fba0d55676e2117ebd98d6e73244993f9ff60bcddffc4cfc9175aa91d`.

````lua
-- RewardsViewNov12 (Tab GUI-E, Nov 12 2026 overnight, SOP Test): the Free Rolls / Invite Friends panel, reworked.
-- Owner brief, Nov 11 10:24 PM: "Improve Invite Friends so it looks intentional, clear and worth using ... better, unique imagery and a
-- layout that fits the current Shop/SOP style. Make the actual invite steps, claimed states, errors and buttons understandable. Don't
-- change rewards or invent claims about what inviting does ... a request for better images is NOT permission for new asset uploads."
-- WHAT CHANGED (look + words only; NO rule, reward, remote, key or attribute changed):
--  * two clear halves: LEFT "Free rolls" = a reward strip (+10 ticket, the real reset time: 00:00 UTC and the same moment in the
--    player's own clock), the two required steps as numbered rows (each with its own state + button), the optional like line, and
--    one CLAIM button with a status line under it that always says what is going on (what is missing, claimed + live countdown,
--    checking, the server's exact answer, no answer). RIGHT "Play with friends" = a drawn SOP scene (pillars over the sea with
--    three blessing avatars, using the game's already-approved blessing portraits) and the INVITE FRIENDS button, with the honest
--    line that invites don't change free rolls.
--  * NO GROUP SET (FreeRollsConfig.GroupId = 0 and ShopConfig.GroupId = 0): the server answers every claim "nogroup", so nobody can
--    claim. The panel now says that plainly (COMING SOON ribbon, CLAIM shows SOON, "Free rolls open when the SOP group launches")
--    instead of promising "two quick steps". The moment a group id is set, the normal flow shows with no other change.
--  * the server's "steps" answer now names the step it could not see (group / favorite) instead of a generic line; a claim the
--    server never answers (busy / rate limit) says so after 6 s; a favorite check that errors says "couldn't check".
-- SAME RULES (ServerScriptService.InviteRewards v827): 10 Rolls once per UTC day, needs group AND favorite, like is only asked,
--   invite is optional. Same remote calls ("fav" / "group" / "step","invite" / "claim",fav), same attributes, same HUD red dot.
-- SWITCH: ReplicatedStorage.InviteGuiNov12 (BoolValue). true = this script builds the panel and the old RewardsView returns at
--   its top; false / missing = this script does nothing and RewardsView (v841) runs exactly as before.
-- ROLLBACK: set InviteGuiNov12 false (or delete it).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local function svc(n) local ok, s = pcall(function() return game:GetService(n) end) return ok and s or nil end
local SocialService = svc("SocialService")
local AvatarEditorService = svc("AvatarEditorService")
local GroupService = svc("GroupService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
do
	local sw = RS:WaitForChild("InviteGuiNov12", 5)
	if not (sw and sw:IsA("BoolValue") and sw.Value == true) then return end
end
gui.Enabled = false
local LOBBY_ONLY = false
local legacy = gui:FindFirstChild("LikeFrame")
if legacy then
	legacy.Visible = false
	for _, d in ipairs(legacy:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
			for _, cp in utf8.codes(d.Text) do if cp > 127 then d.Text = "" break end end
		end
	end
end

local hex, WHITE = K.hex, K.WHITE
local frame, corner, img, hit, new, tween = K.frame, K.corner, K.img, K.hit, K.new, K.tween
local ART = K.Art
local FONT = K.FONT
local okCfg, ShopConfig = pcall(function() return require(RS:WaitForChild("ShopConfig", 10)) end)
local SART = (okCfg and type(ShopConfig) == "table" and ShopConfig.Art) or {}
local touchOnly = UIS.TouchEnabled and not UIS.MouseEnabled

local WK = require(RS:WaitForChild("SOPWhiteKit"))
-- ===== the one white scheme (SOPWhiteKit) =====
local C = table.clone(WK.C)
C.red = hex("F2423C")
local RAR = WK.RAR
local tint, stroke, text, fitText, grad, fade = WK.tint, WK.stroke, WK.text, WK.fit, WK.grad, WK.fade
local function grad3(o, a, b, c, rot) return grad(o, { a, b, c }, rot or 90, { 0, 0.5, 1 }) end
local function button(parent, name, x, y, w, h, label, size, z, kind, icon)
	return WK.button(parent, { name = name, x = x, y = y, w = w, h = h, label = label, size = size, z = z, kind = kind, icon = icon })
end
-- looping motion: played while open, parked when closed / reduced motion
local Lp = WK.loops()
local function loop(obj, prop, from, to, t, style, rev) Lp.add(obj, prop, from, to, t, style, rev or false) end
local function stopLoops() Lp.stop() end
local function startLoops() Lp.start() end

local function hms(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
end
local function utcNow()
	local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
	return (ok and type(t) == "number") and math.floor(t) or os.time()
end
local function untilMidnight() return 86400 - (utcNow() % 86400) end
-- LAG PASS 3 (Tab, Nov 10 2026, the owner: "SUPER SUPER laggy ... change stuff visually so it looks the same visually yet takes up
-- less lag"): this panel used to build all of its objects the moment a player joined, for a panel most players open later or never.
-- Now it is built the first time it is opened (whatever opens it sets Enabled, as before), then opens exactly as before (ctx.ready()
-- runs the normal open; a controller's selection lands inside it). What it did at join for the rest of the game still runs at join
-- (the HUD's red dot on the Free Rolls button).
-- SWITCH: ReplicatedStorage.SOPLazyMenus (BoolValue, default true). false = built at join as before.
local lazyOpen = false
do
	local f = RS:FindFirstChild("SOPLazyMenus")
	if f and f:IsA("BoolValue") and f.Value == true then
		gui.Enabled = false -- (as before: closed until something opens it)
		-- built, a panel is never switched off by another open panel (PanelHud); the same holds before it is built
		pcall(function() gui:SetAttribute("PanelHudKeep", true) end)
		-- the HUD's red "!" dot on the Free Rolls button (today's rolls not claimed yet): same dot, same 1 s check, from join
		task.spawn(function()
			while not lazyOpen and gui.Parent do
				pcall(function()
					local last = tonumber(player:GetAttribute("InviteRollsLastClaim")) or 0
					local claimed = last > 0 and os.date("!%Y-%m-%d", last) == os.date("!%Y-%m-%d", utcNow())
					local pgx = player:FindFirstChildOfClass("PlayerGui")
					local hud = pgx and pgx:FindFirstChild("HUD")
					local hb = hud and hud:FindFirstChild("Icon")
					if hb and hb:IsA("GuiObject") then
						local dot = hb:FindFirstChild("RewardsDot")
						if not dot then
							dot = new("Frame", { Name = "RewardsDot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.16),
								Size = UDim2.fromScale(0.34, 0.34), BackgroundColor3 = C.red, ZIndex = (hb.ZIndex or 1) + 5 }, hb)
							new("UIAspectRatioConstraint", { AspectRatio = 1 }, dot)
							corner(dot, 999)
							stroke(dot, 2.5, WHITE)
							new("TextLabel", { Name = "Bang", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "!", TextScaled = true,
								Font = FONT, TextColor3 = WHITE, ZIndex = (hb.ZIndex or 1) + 6 }, dot)
						end
						dot.Visible = not claimed
					end
				end)
				task.wait(1)
			end
		end)
		local sig = gui:GetPropertyChangedSignal("Enabled")
		while not gui.Enabled do
			sig:Wait()
			if not gui.Enabled then task.wait() end -- (a test emulator whose Wait returns at once still yields here)
		end
		lazyOpen = true
	end
end
gui.Enabled = false -- (lazy: closed while it builds; it opens the normal way at the end of this script)


local BUILD_T0 = os.clock()
local ICON = {
	star = "rbxassetid://83348063130072",
	group = "rbxassetid://96989933570121",
	check = "rbxassetid://130526356070677",
	timer = "rbxassetid://80031726661097",
	lock = "rbxassetid://73745952581785",
	like = "rbxassetid://70887214505299",
}
-- the game's own blessing portraits (already uploaded + approved; the Index uses the same ids)
local PORTRAIT = {
	Kangaroo = "rbxassetid://105227867047922",
	["Hot Potato"] = "rbxassetid://88392394927831",
	Builderman = "rbxassetid://80337170892137",
}
local ROLL_BIG = SART.roll4 or "rbxassetid://113175513768343"
local ROLL_BAL = SART.bal_roll or "rbxassetid://77170855709570"
local okFR, FR = pcall(function() return require(RS:WaitForChild("FreeRollsConfig", 10)) end)
if not okFR or type(FR) ~= "table" then FR = {} end
local REWARD = tonumber(FR.Reward) or 10
local function groupId()
	local id = tonumber(FR.GroupId) or 0
	if id <= 0 then id = tonumber(okCfg and type(ShopConfig) == "table" and ShopConfig.GroupId) or 0 end
	return (id and id > 0) and math.floor(id) or 0
end
local GROUP = groupId()
local groupOn = GROUP ~= 0
local remote = RS:WaitForChild("InviteRewards", 10)

-- the daily reset (00:00 UTC) said in the player's own clock too ("7:00 PM your time")
local function localResetText()
	local ok, s = pcall(function()
		local now = utcNow()
		local nxt = now - (now % 86400) + 86400
		local t = os.date("*t", nxt)
		local h = t.hour % 12
		if h == 0 then h = 12 end
		return string.format("%d:%02d %s", h, t.min, t.hour < 12 and "AM" or "PM")
	end)
	return ok and s or nil
end

-- ===== panel =====
local PHONE = DP.IsPhone == true
local W, H = (PHONE and 960 or 1060), (PHONE and 436 or 664)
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
		elseif tw > w - 10 then return end
		d.TextSize = MIN
	end
	gui.DescendantAdded:Connect(function(d)
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			task.defer(floor19, d)
			d:GetPropertyChangedSignal("Text"):Connect(function() task.defer(floor19, d) end)
		end
	end)
end
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "", OV = { L = 20, R = 20, T = 24, B = 16 }, displayOrder = math.max(gui.DisplayOrder, 192),
	name = "FreeRollsMain", lobbyOnly = LOBBY_ONLY })
local panel, pop = ctx.panel, ctx.pop
local shell = WK.shell(ctx, { title = "Free Rolls", sub = groupOn and ("Two steps, then claim " .. REWARD .. " free rolls every day.") or "Free rolls open when the SOP group launches.",
	icon = ART.ic_invite or ROLL_BIG, accent = C.sky, headerH = (PHONE and 84 or 108), loops = Lp, seed = 4, subW = (PHONE and 520 or 520) })
local IW, IH, Z, HHd = shell.IW, shell.IH, shell.Z, shell.HH
-- rolls balance chip (left of the X)
local BCW, BCH = 176, 50
local bChip, balText = WK.chip(panel, { name = "RollsChip", x = IW - 92 - BCW, y = math.floor(HHd / 2 - BCH / 2), w = BCW, h = BCH, icon = ROLL_BAL, text = "0", size = 24,
	z = Z + 3, bg = C.rollT, line = tint(C.roll, 0.55), color = hex("2569BF") })

-- two cards: LEFT free rolls, RIGHT play with friends
local Y0 = HHd + (PHONE and 10 or 16)
local BODY_H = IH - Y0 - (PHONE and 10 or 18)
local LW = math.floor((IW - 60) * 0.6)
local RW = IW - 60 - LW
local function card(name, x, w)
	local slot = frame(panel, { Name = name .. "Slot", Position = UDim2.fromOffset(x, Y0), Size = UDim2.fromOffset(w, BODY_H), ZIndex = Z })
	local sh = frame(slot, { Name = "Shadow", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.93, ZIndex = Z })
	corner(sh, 26)
	local c = frame(slot, { Name = name, Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = false, ZIndex = Z })
	corner(c, 26)
	stroke(c, 2, C.line)
	return slot, c
end
local leftSlot, left = card("FreeRollsCard", 20, LW)
local rightSlot, right = card("FriendsCard", 20 + LW + 20, RW)

-- ----- LEFT: reward strip -----
local RSH = PHONE and 60 or 92
local strip = frame(left, { Name = "RewardStrip", Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(LW - 16, RSH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z + 1 })
corner(strip, 20)
grad3(strip, hex("D9ECFF"), C.skyT, WHITE, 0)
stroke(strip, 2, hex("CFE3FA"))
local DX = PHONE and 36 or 52
WK.glow(strip, DX, RSH / 2, (PHONE and 34 or 50), C.sky, Z + 2, 1.1)
local rays = WK.rays(strip, DX, RSH / 2, (PHONE and 58 or 84), WHITE, Z + 2, 9, 0.85)
loop(rays, "Rotation", 0, 360, 24)
local dice = img(strip, ROLL_BIG, { Name = "Dice", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(DX, RSH / 2), Size = UDim2.fromOffset((PHONE and 50 or 74), (PHONE and 50 or 74)), ZIndex = Z + 3 })
loop(dice, "Rotation", -6, 6, 2.2, Enum.EasingStyle.Sine, true)
local STX = PHONE and 76 or 110
local TKW = PHONE and 92 or 120
local STW = LW - 16 - STX - TKW - 16
local stripTitle = WK.etext(strip, { name = "Headline", text = REWARD .. " FREE ROLLS EVERY DAY", x = STX, y = (PHONE and 4 or 12), w = STW, h = (PHONE and 32 or 40), size = (PHONE and 28 or 34),
	color = C.navy, z = Z + 3, alignX = Enum.TextXAlignment.Left, emboss = WHITE, drop = 2 })
fitText(stripTitle, PHONE and 28 or 34, 18, STW)
local lr = localResetText()
local stripSub = text(strip, { name = "ResetLine", text = "New rolls at 00:00 UTC" .. (lr and (" (" .. lr .. " your time)") or ""), x = STX + 1, y = (PHONE and 34 or 54), w = STW, h = (PHONE and 22 or 26),
	size = (PHONE and 19 or 19), color = C.slate, z = Z + 3, alignX = Enum.TextXAlignment.Left })
fitText(stripSub, 19, PHONE and 17 or 14, STW)
-- gold +10 ticket (a pill on the right of the strip)
local ticket = frame(strip, { Name = "Ticket", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LW - 16 - TKW / 2 - 10, RSH / 2), Size = UDim2.fromOffset(TKW, RSH - (PHONE and 16 or 24)), ZIndex = Z + 3 })
local tkSc = new("UIScale", { Scale = 1 }, ticket)
local tkDrop = frame(ticket, { Name = "Drop", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("C77812"), ZIndex = Z + 3 })
corner(tkDrop, 999)
local tkFace = frame(ticket, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 4 })
corner(tkFace, 999)
grad3(tkFace, hex("FFE29A"), C.gold, C.orange, 90)
stroke(tkFace, 3, WHITE, 0.2)
local tkT = text(ticket, { name = "Amount", text = "+" .. REWARD, x = 0, y = 0, w = TKW, h = RSH - (PHONE and 16 or 24), size = (PHONE and 28 or 36), color = WHITE, z = Z + 6 })
local tkSt = stroke(tkT, 3, hex("A35F08")) tkSt.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
loop(tkSc, "Scale", 1, 1.06, 0.9, Enum.EasingStyle.Sine, true)
-- COMING SOON ribbon (only while no group id is set)
local soon = frame(strip, { Name = "SoonRibbon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(LW - 16 - TKW / 2 - 10, RSH / 2), Size = UDim2.fromOffset(TKW + 18, PHONE and 26 or 30),
	Rotation = -8, BackgroundColor3 = C.navy, ZIndex = Z + 7, Visible = not groupOn })
corner(soon, 8)
stroke(soon, 2, WHITE)
text(soon, { name = "Text", text = "COMING SOON", x = 0, y = 0, w = TKW + 18, h = PHONE and 26 or 30, size = PHONE and 17 or 18, color = WHITE, z = Z + 8 })

-- ----- LEFT: the two required steps -----
local ROW_H = PHONE and 62 or 94
local ROW_G = PHONE and 6 or 10
local RX, RWd = 8, LW - 16
local rows = {}
local function row(i, key, title, icon, col, btnLabel)
	local y = 8 + RSH + ROW_G + (i - 1) * (ROW_H + ROW_G)
	local rr = frame(left, { Name = "Step" .. key, Position = UDim2.fromOffset(RX, y), Size = UDim2.fromOffset(RWd, ROW_H), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
	corner(rr, 18)
	local st = stroke(rr, 2, C.line)
	local wash = frame(rr, { Name = "Wash", Size = UDim2.new(0, (PHONE and 120 or 150), 1, 0), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
	corner(wash, 18)
	grad(wash, { tint(col, 0.8), tint(col, 0.94), WHITE }, 0, { 0, 0.7, 1 })
	local BS = PHONE and 34 or 44
	local circ = frame(rr, { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(12 + BS / 2, ROW_H / 2), Size = UDim2.fromOffset(BS, BS), BackgroundColor3 = C.area, ZIndex = Z + 3 })
	corner(circ, 999)
	local cst = stroke(circ, 3, C.line)
	local num = text(circ, { name = "Num", text = tostring(i), x = 0, y = 0, w = BS, h = BS, size = PHONE and 20 or 24, color = C.slate, z = Z + 4 })
	local chk = img(circ, ICON.check, { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(BS * 0.62, BS * 0.62), Visible = false, ZIndex = Z + 4 })
	local IS = PHONE and 36 or 50
	local icx = 12 + BS + 10 + IS / 2
	local ic = img(rr, icon, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(icx, ROW_H / 2), Size = UDim2.fromOffset(IS, IS), ZIndex = Z + 2 })
	loop(ic, "Rotation", -5, 5, 1.6 + i * 0.3, Enum.EasingStyle.Sine, true)
	local BW2, BH2 = (PHONE and 136 or 168), (PHONE and 44 or 54)
	local tx = icx + IS / 2 + 12
	local tw = RWd - tx - BW2 - 22
	local tl = text(rr, { name = "Title", text = title, x = tx, y = (PHONE and 6 or 14), w = tw, h = (PHONE and 26 or 34), size = (PHONE and 23 or 27), color = C.navy, z = Z + 2, alignX = Enum.TextXAlignment.Left })
	fitText(tl, PHONE and 23 or 27, PHONE and 19 or 18, tw)
	local sub = text(rr, { name = "Sub", text = "", x = tx + 1, y = (PHONE and 32 or 50), w = tw, h = (PHONE and 24 or 26), size = (PHONE and 19 or 18), color = C.slate, z = Z + 2, alignX = Enum.TextXAlignment.Left })
	local b = button(rr, "Go", RWd - BW2 - 14, (ROW_H - BH2) / 2 - 2, BW2, BH2, btnLabel, PHONE and 22 or 24, Z + 3, "sky")
	rows[key] = { r = rr, st = st, circ = circ, cst = cst, num = num, chk = chk, sub = sub, b = b, label = btnLabel, tw = tw }
end
row(1, "group", "Join the SOP group", ICON.group, C.roll, "JOIN")
row(2, "favorite", "Favorite the game", ICON.star, C.gold, "FAVORITE")
-- the optional like line (no Roblox API can see a like, so it is only asked for)
local likeY = 8 + RSH + ROW_G + 2 * (ROW_H + ROW_G) - (PHONE and 2 or 0)
local LKH = PHONE and 26 or 34
local likeIc = img(left, ICON.like, { Name = "LikeIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(RX + 16, likeY + LKH / 2), Size = UDim2.fromOffset(LKH - 4, LKH - 4), ZIndex = Z + 2 })
local likeT = text(left, { name = "Like", text = "Optional: leave a like on the game page. It really helps!", x = RX + 16 + LKH + 4, y = likeY, w = RWd - LKH - 36, h = LKH,
	size = PHONE and 19 or 18, color = C.slate, z = Z + 2, alignX = Enum.TextXAlignment.Left })
fitText(likeT, PHONE and 19 or 18, PHONE and 16 or 14, RWd - LKH - 36)

-- ----- LEFT: CLAIM + status line -----
local CBW, CBH = (PHONE and 260 or 320), (PHONE and 50 or 66)
local STH = PHONE and 22 or 28
local CY = BODY_H - CBH - STH - (PHONE and 10 or 18)
local claimBtn = button(left, "Claim", (LW - CBW) / 2, CY, CBW, CBH, "CLAIM", PHONE and 28 or 34, Z + 4, "grey")
local claimPulse = new("UIScale", { Scale = 1 }, claimBtn.face)
local statusL = text(left, { name = "Status", text = "", x = 14, y = CY + CBH + (PHONE and 6 or 10), w = LW - 28, h = STH, size = PHONE and 19 or 20, color = C.slate, z = Z + 2 })

-- ----- RIGHT: play with friends -----
local ILH = PHONE and 150 or 262
local scene = frame(right, { Name = "Scene", Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(RW - 16, ILH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z + 1 })
corner(scene, 20)
grad(scene, { hex("7CC2FF"), hex("B9DEFF"), hex("EAF5FF") }, 90, { 0, 0.55, 1 })
stroke(scene, 2, hex("CFE3FA"))
local SW_, SH_ = RW - 16, ILH
WK.glow(scene, SW_ * 0.78, SH_ * 0.22, SH_ * 0.22, hex("FFF3C4"), Z + 2, 1)
local srays = WK.rays(scene, SW_ * 0.78, SH_ * 0.22, SH_ * 0.5, WHITE, Z + 2, 9, 0.88)
loop(srays, "Rotation", 0, 360, 30)
-- drifting clouds (rounded pills)
for k, cd in ipairs({ { 0.12, 0.16, 0.26 }, { 0.55, 0.1, 0.2 }, { 0.32, 0.3, 0.16 } }) do
	local cl = frame(scene, { Name = "Cloud" .. k, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cd[1], cd[2]), Size = UDim2.fromOffset(SW_ * cd[3], SH_ * 0.09),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.25, ZIndex = Z + 2 })
	corner(cl, 999)
	loop(cl, "Position", UDim2.fromScale(cd[1] - 0.03, cd[2]), UDim2.fromScale(cd[1] + 0.03, cd[2]), 5 + k, Enum.EasingStyle.Sine, true)
end
-- the sea
local seaY = SH_ * 0.8
local sea = frame(scene, { Name = "Sea", Position = UDim2.fromOffset(0, seaY), Size = UDim2.new(1, 0, 0, SH_ - seaY + 2), BackgroundColor3 = hex("2F86E6"), ZIndex = Z + 4 })
grad(sea, { hex("4DB0FF"), hex("2F86E6"), hex("2263B5") }, 90, { 0, 0.4, 1 })
local crest = frame(scene, { Name = "Crest", Position = UDim2.fromOffset(0, seaY - 3), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, ZIndex = Z + 5 })
corner(crest, 999)
do -- a scalloped wave line + two lighter bands, so the sea reads as water, not a blue box
	local n = 9
	local wv = SW_ / n
	for q = 0, n do
		local bump = frame(scene, { Name = "Wave" .. q, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(q * wv, seaY + 1), Size = UDim2.fromOffset(wv * 0.9, SH_ * 0.07),
			BackgroundColor3 = hex("8ED3FF"), ZIndex = Z + 4 })
		corner(bump, 999)
	end
	for q, yy in ipairs({ 0.88, 0.95 }) do
		local band = frame(scene, { Name = "Band" .. q, Position = UDim2.new(0.08 * q, 0, 0, SH_ * yy), Size = UDim2.new(0.5, 0, 0, 3), BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.55, ZIndex = Z + 5 })
		corner(band, 999)
		loop(band, "Position", UDim2.new(0.08 * q, 0, 0, SH_ * yy), UDim2.new(0.08 * q + 0.3, 0, 0, SH_ * yy), 3 + q, Enum.EasingStyle.Sine, true)
	end
end
-- three pillars, a blessing avatar on each (the approved portraits)
local PIL = { { 0.2, 0.5, "Kangaroo", 0 }, { 0.5, 0.38, "Builderman", 0.6 }, { 0.8, 0.54, "Hot Potato", 1.2 } }
for k, p in ipairs(PIL) do
	local px, top = SW_ * p[1], SH_ * p[2]
	local pw = SW_ * 0.15
	local col = frame(scene, { Name = "Pillar" .. k, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(px, top), Size = UDim2.fromOffset(pw, SH_ - top), BackgroundColor3 = WHITE, ZIndex = Z + 3 })
	grad(col, { hex("FFFFFF"), hex("EEF3FB"), hex("C9D5E8") }, 0, { 0, 0.55, 1 })
	local cap = frame(scene, { Name = "Cap" .. k, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px, top), Size = UDim2.fromOffset(pw * 1.3, SH_ * 0.06), BackgroundColor3 = C.gold, ZIndex = Z + 3 })
	corner(cap, 6)
	grad(cap, { C.goldL, C.gold, C.orange }, 90)
	stroke(cap, 2, WHITE, 0.3)
	local AS = SH_ * (PHONE and 0.42 or 0.38)
	local av = img(scene, PORTRAIT[p[3]], { Name = "Avatar" .. k, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(px, top - SH_ * 0.02), Size = UDim2.fromOffset(AS, AS), ZIndex = Z + 4 })
	loop(av, "Position", UDim2.fromOffset(px, top - SH_ * 0.02), UDim2.fromOffset(px, top - SH_ * 0.06), 0.9 + p[4] * 0.25, Enum.EasingStyle.Sine, true, p[4] * 0.3)
end
-- words + button
local FY = 8 + ILH + (PHONE and 6 or 14)
local fTitle = WK.etext(right, { name = "FriendsTitle", text = "Play with friends", x = 16, y = FY, w = RW - 32, h = (PHONE and 28 or 36), size = (PHONE and 25 or 30), color = C.navy, z = Z + 2,
	alignX = Enum.TextXAlignment.Left, emboss = WHITE, drop = 2 })
local IBH = PHONE and 46 or 58
local IBY = BODY_H - IBH - (PHONE and 10 or 18)
local fSubY = FY + (PHONE and 28 or 40)
local fSub = text(right, { name = "FriendsSub", text = "Send a Roblox invite so friends can jump in and play with you.", x = 16, y = fSubY, w = RW - 32, h = math.max(20, IBY - fSubY - 6),
	size = PHONE and 18 or 19, color = C.slate, z = Z + 2, alignX = Enum.TextXAlignment.Left, alignY = Enum.TextYAlignment.Top, wrap = true })
local fNote = text(right, { name = "FriendsNote", text = "Invites don't change your free rolls.", x = 16, y = IBY - (PHONE and 24 or 30), w = RW - 32, h = PHONE and 22 or 24,
	size = PHONE and 17 or 16, color = C.faint, z = Z + 2, alignX = Enum.TextXAlignment.Left })
if PHONE then fSub.Visible = false fNote.Position = UDim2.fromOffset(16, fSubY) fNote.TextColor3 = C.slate end
local invBtn = button(right, "Invite", 16, IBY, RW - 32, IBH, "INVITE FRIENDS", PHONE and 22 or 25, Z + 4, "teal", ART.ic_invite)

-- ===== state =====
local favCheckFailed = false
local function favDone() return player:GetAttribute("InviteStep_Favorite") == true end
local function groupDone() return groupOn and player:GetAttribute("InviteStep_Group") == true end
local function claimedToday()
	local last = tonumber(player:GetAttribute("InviteRollsLastClaim")) or 0
	return last > 0 and os.date("!%Y-%m-%d", last) == os.date("!%Y-%m-%d", utcNow())
end
local pending = {}
local claiming = false
local lastState
-- a message from the last claim / step that stays on the status line for a few seconds
local note = { text = nil, color = nil, untilT = 0 }
local function setNote(t, color, secs) note.text, note.color, note.untilT = t, color or C.navy, os.clock() + (secs or 6) end
local function setRow(k, done, subText, subColor)
	local e = rows[k]
	e.chk.Visible = done
	e.num.Visible = not done
	e.circ.BackgroundColor3 = done and C.teal or C.area
	e.cst.Color = done and C.tealD or C.line
	e.st.Color = done and tint(C.teal, 0.45) or C.line
	e.r.BackgroundColor3 = done and hex("F4FCF9") or WHITE
	e.sub.Text = subText
	fitText(e.sub, PHONE and 19 or 18, PHONE and 16 or 14, e.tw)
	e.sub.TextColor3 = subColor or (done and C.tealD or C.slate)
	if not pending[k] then
		e.b.setLook(done and "grey" or "sky")
		e.b.set(done and "DONE" or e.label)
	end
end
local function refresh()
	balText.Text = K.format(player:GetAttribute("Rolls") or 0)
	fitText(balText, 24, 14, BCW - 64)
	local g, f = groupDone(), favDone()
	if not groupOn then
		setRow("group", false, "The SOP group opens soon. Check back!")
		if not pending.group then rows.group.b.setLook("grey") rows.group.b.set("SOON") end
	else
		setRow("group", g, g and "Done! You're in the group." or "Tap JOIN, then come back here.")
	end
	if f then setRow("favorite", true, "Done! Thanks for the favorite.")
	elseif favCheckFailed then setRow("favorite", false, (PHONE and "Couldn't check. Tap to retry." or "Couldn't check yet. Tap FAVORITE to retry."), C.goldInk)
	else setRow("favorite", false, "Tap FAVORITE, then press the star.") end
	local n = (g and 1 or 0) + (f and 1 or 0)
	local state, st, sc
	if claiming then
		state, st, sc = "claiming", "Checking your steps...", C.slate
	elseif claimedToday() then
		state, st, sc = "wait", "Claimed today! Next " .. REWARD .. " rolls in " .. hms(untilMidnight()), C.tealD
	elseif not groupOn then
		state, st, sc = "nogroup", f and "Free rolls unlock when the SOP group opens." or "Free rolls unlock when the SOP group opens. Favorite now to be ready!", C.slate
	elseif n < 2 then
		local m = {}
		if not g then table.insert(m, "join the group") end
		if not f then table.insert(m, "favorite the game") end
		state, st, sc = "locked", "To unlock: " .. table.concat(m, " and ") .. ".", C.slate
	else
		state, st, sc = "ready", "Ready! Tap CLAIM for " .. REWARD .. " rolls. Resets in " .. hms(untilMidnight()), C.goldInk
	end
	if note.text and os.clock() < note.untilT and state ~= "claiming" then st, sc = note.text, note.color end
	statusL.Text = st
	statusL.TextColor3 = sc
	fitText(statusL, PHONE and 19 or 20, PHONE and 15 or 14, LW - 28)
	if not claiming then
		local lbl = (state == "wait" and "CLAIMED") or (state == "nogroup" and "SOON") or (state == "ready" and ("CLAIM +" .. REWARD)) or "CLAIM"
		claimBtn.set(lbl)
		claimBtn.setLook(state == "ready" and "gold" or "grey")
	end
	if state ~= lastState then lastState = state claimPulse.Scale = 1 end
	-- HUD dot on the Free Rolls button: today's rolls not claimed yet (same rule as before)
	local hud = player:FindFirstChildOfClass("PlayerGui") and player:FindFirstChildOfClass("PlayerGui"):FindFirstChild("HUD")
	local hb = hud and hud:FindFirstChild("Icon")
	if hb and hb:IsA("GuiObject") then
		local dot = hb:FindFirstChild("RewardsDot")
		if not dot then
			dot = new("Frame", { Name = "RewardsDot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.16),
				Size = UDim2.fromScale(0.34, 0.34), BackgroundColor3 = C.red, ZIndex = (hb.ZIndex or 1) + 5 }, hb)
			new("UIAspectRatioConstraint", { AspectRatio = 1 }, dot)
			corner(dot, 999)
			stroke(dot, 2.5, WHITE)
			new("TextLabel", { Name = "Bang", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "!", TextScaled = true,
				Font = FONT, TextColor3 = WHITE, ZIndex = (hb.ZIndex or 1) + 6 }, dot)
		end
		dot.Visible = not claimedToday()
	end
	return state
end

-- ===== favorite: Roblox's real favorite prompt + a live GetFavorite read =====
local function readFavorite() -- true / false, or nil when Roblox could not answer
	if not AvatarEditorService then return nil end
	local ok, fav = pcall(function() return AvatarEditorService:GetFavorite(game.PlaceId, Enum.AvatarItemType.Asset) end)
	if not ok then return nil end
	return fav == true
end
local function isFavorited()
	local f = readFavorite()
	favCheckFailed = (f == nil)
	return f == true
end
local function sendFav(v) if remote then remote:FireServer("fav", v == true) end end
local function promptFavorite()
	if isFavorited() then return true end
	if not AvatarEditorService then return false end
	local done, result = false, nil
	local okC, conn = pcall(function() return AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(r) done = true result = r end) end)
	if not okC or not conn then return false end
	local ok = pcall(function() AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true) end)
	if not ok then conn:Disconnect() return false end
	local t0 = os.clock()
	while not done and os.clock() - t0 < 30 do task.wait(0.1) end
	conn:Disconnect()
	task.wait(0.5)
	return isFavorited() or result == Enum.AvatarPromptResult.Success
end
rows.favorite.b.btn.Activated:Connect(function()
	if favDone() or pending.favorite then return end
	pending.favorite = true
	rows.favorite.b.set("...")
	task.spawn(function()
		local fav = promptFavorite()
		sendFav(fav)
		pending.favorite = nil
		if fav then ctx.toast("Thanks for the favorite! Step 2 done!", C.tealD)
		elseif favCheckFailed then ctx.toast("Couldn't check your favorite. Try again in a moment!", C.navy)
		else ctx.toast("Press the star to favorite the game!", C.navy) end
		task.delay(0.6, refresh)
		refresh()
	end)
end)
-- ===== group: Roblox's join prompt; membership is checked by the server =====
rows.group.b.btn.Activated:Connect(function()
	if not groupOn then ctx.toast("The SOP group opens soon. Check back!", C.navy) return end
	if groupDone() or pending.group then return end
	pending.group = true
	rows.group.b.set("...")
	task.spawn(function()
		local ok = GroupService and pcall(function() return GroupService:PromptJoinAsync(GROUP) end)
		if not ok then ctx.toast("Join the group from the game page!", C.navy) end
		if remote then remote:FireServer("group") end
		task.wait(2)
		pending.group = nil
		refresh()
		if not groupDone() and ok then ctx.toast("Join the group to finish step 1!", C.navy) end
	end)
end)
-- ===== invite (Roblox's invite prompt; optional, gives nothing, gates nothing) =====
local inviteOpenedAt
if SocialService then
	pcall(function()
		SocialService.GameInvitePromptClosed:Connect(function(sender, recipientIds)
			if sender ~= player then return end
			local sent = type(recipientIds) == "table" and #recipientIds > 0
			local engaged = inviteOpenedAt ~= nil and (os.clock() - inviteOpenedAt) >= 4
			inviteOpenedAt = nil
			invBtn.set("INVITE FRIENDS")
			if sent or engaged then
				if remote then remote:FireServer("step", "invite") end
				ctx.toast("Invite sent! Thanks!", C.tealD)
			end
		end)
	end)
end
local inviteBusy = false
invBtn.btn.Activated:Connect(function()
	if inviteBusy then return end
	inviteBusy = true
	invBtn.set("OPENING...")
	task.spawn(function()
		local okCan, can = pcall(function() return SocialService and SocialService:CanSendGameInviteAsync(player) end)
		if okCan and can then
			inviteOpenedAt = os.clock()
			local ok = pcall(function() SocialService:PromptGameInvite(player) end)
			if not ok then inviteOpenedAt = nil ctx.toast("Invites aren't available right now. Try again soon!", C.navy) end
		elseif not okCan then
			ctx.toast("Invites aren't available right now. Try again soon!", C.navy)
		else
			ctx.toast("Invites aren't available on this account or device.", C.navy)
		end
		task.wait(1)
		invBtn.set("INVITE FRIENDS")
		inviteBusy = false
	end)
end)
-- ===== claim (grey when not ready; a tap then says what is missing) =====
local claimGen = 0
claimBtn.btn.Activated:Connect(function()
	local st = refresh()
	if st == "wait" then ctx.toast("Already claimed today. Next " .. REWARD .. " rolls in " .. hms(untilMidnight()) .. "!", C.navy) return end
	if st == "nogroup" then ctx.toast("Free rolls unlock when the SOP group opens!", C.navy) return end
	if st == "locked" then
		local m = {}
		if not groupDone() then table.insert(m, "join the group") end
		if not favDone() then table.insert(m, "favorite the game") end
		ctx.toast("First " .. table.concat(m, " and ") .. "!", C.navy) return
	end
	if claiming or not remote then return end
	claiming = true
	claimGen += 1
	local gen = claimGen
	claimBtn.set("...")
	refresh()
	task.spawn(function()
		local fav = isFavorited()
		remote:FireServer("claim", fav)
		task.delay(6, function()
			if claiming and gen == claimGen then
				claiming = false
				setNote("The server didn't answer. Try again in a moment.", C.goldInk, 8)
				ctx.toast("The server didn't answer. Try again!", C.navy)
				refresh()
			end
		end)
	end)
end)
local function onReply(status, a, b)
		claiming = false
		claimGen += 1
		if status == "claimed" then
			K.sfx("Claim", 0.6)
			if not K.reduced() and gui.Enabled then
				local ap, as = tkFace.AbsolutePosition, tkFace.AbsoluteSize
				local p = ap + as / 2
				pcall(function()
					ctx.fx:burst(ctx.overlay, ROLL_BIG, p, ctx.fitScale.Scale, 12)
					ctx.fx:burst(ctx.overlay, ART.fx_sparkle, p, ctx.fitScale.Scale)
				end)
			end
			setNote("+" .. tostring(a or REWARD) .. " rolls added! Spend them in Roll.", C.tealD, 6)
			ctx.toast("+" .. tostring(a or REWARD) .. " Rolls! Spend them in Roll!", C.tealD)
		elseif status == "wait" then
			ctx.toast("Already claimed today. Next " .. REWARD .. " rolls in " .. hms(tonumber(a) or untilMidnight()) .. "!", C.navy)
		elseif status == "nogroup" then
			setNote("Free rolls unlock when the SOP group opens.", C.slate, 6)
			ctx.toast("Free rolls unlock when the SOP group opens!", C.navy)
		elseif status == "steps" then
			-- the server's own read at the claim moment: a = in the group, b = favorite
			local m = {}
			if a ~= true then table.insert(m, "your group join") end
			if b ~= true then table.insert(m, "your favorite") end
			local line = #m > 0 and ((PHONE and "Not seen yet: " or "We couldn't see ") .. table.concat(m, " or ") .. (PHONE and ". Try again soon." or " yet. Give it a few seconds and try again.")) or "Finish both steps first!"
			setNote(line, C.goldInk, 8)
			ctx.toast(line, C.navy)
		else
			setNote("Something went wrong on our side. Try again in a moment.", C.goldInk, 8)
			ctx.toast("That didn't work, try again!", C.navy)
		end
		refresh()
end
if remote then remote.OnClientEvent:Connect(onReply) end
-- TEST HOOK (SOP Test place + the test alt only): lets the layout test client show each server answer on screen. Nobody else.
if game.PlaceId == <place id> and player.UserId == 11820914401 then
	local be = new("BindableEvent", { Name = "GuiE_TestReply" }, script)
	be.Event:Connect(function(status, a, b)
		if status == "timeout" then
			claiming = false
			setNote("The server didn't answer. Try again in a moment.", C.goldInk, 8)
			refresh()
		elseif status == "favfail" then
			favCheckFailed = true refresh()
		else
			onReply(status, a, b)
		end
	end)
end
for _, at in ipairs({ "InviteStep_Favorite", "InviteStep_Group", "InviteRollsLastClaim", "Rolls" }) do
	player:GetAttributeChangedSignal(at):Connect(function()
		-- a new claim time / a step that changed is newer news than an old error line: drop that line (a "+10 added" line stays)
		if at ~= "Rolls" and note.text and note.color ~= C.tealD then note.text = nil end
		refresh()
	end)
end

-- ===== open / close =====
local openGen = 0
ctx.opts.onOpen = function()
	if legacy then legacy.Visible = false end
	refresh()
	startLoops()
	shell.intro({ leftSlot, rightSlot })
	if DP.IsConsole then pcall(function() GuiService.SelectedObject = claimBtn.btn end) end
	openGen += 1
	local gen = openGen
	-- live checklist while open: favorite read here, group read by the server, every 5 s
	task.spawn(function()
		while gui.Enabled and gen == openGen do
			if not pending.favorite then
				local f = readFavorite()
				favCheckFailed = (f == nil)
				if f ~= nil and f ~= favDone() then sendFav(f) end
			end
			if groupOn and remote and not pending.group then remote:FireServer("group") end
			task.wait(5)
		end
	end)
end
ctx.opts.onClose = function() openGen += 1 stopLoops() claimPulse.Scale = 1 end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function()
	if not gui.Enabled then return end
	if K.reduced() then stopLoops() else startLoops() end
end)
refresh()
-- 1 Hz: the countdown, the HUD dot, and a gentle pulse on CLAIM while ready
task.spawn(function()
	local up = false
	while gui.Parent do
		refresh()
		if lastState == "ready" and gui.Enabled and not K.reduced() then
			up = not up
			tween(claimPulse, 0.5, { Scale = up and 1.06 or 1 })
		elseif claimPulse.Scale ~= 1 then
			up = false
			claimPulse.Scale = 1
		end
		task.wait(1)
	end
end)
ctx.ready()
print(string.format("[RewardsNov12] panel built in %.2f s (group %s)", os.clock() - BUILD_T0, groupOn and "set" or "not set"))
if lazyOpen then
	gui.Enabled = true
	task.defer(function() if gui.Enabled then pcall(function() require(RS:WaitForChild("DeviceProfile")).selectFirst(gui) end) end end)
end
````

## s0304-part-1

Path: `StarterGui/CrosshairUI/CrosshairBuilder.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `5fc97eede221b9406a0a0933c348f879fc1c5847e9360f9ac9e5f5fe8579a500`.

````lua
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end

-- v85 (Oct 11 2026, the owner: "remove this little + cross hair ... for all devices, I wanna add it later"):
-- The crosshair is OFF while the ScreenGui attribute "CrosshairEnabled" is false (StarterGui > CrosshairUI >
-- Properties > Attributes). Tick it back on (true) to bring the "+" back on every device, exactly as before.
-- While off: no "+" label is built, the gui is switched off and the normal mouse cursor stays visible on PC.
if true then -- owner selected no screen crosshair on every device
	gui.Enabled = false
	pcall(function() UIS.MouseIconEnabled = true end)
	return
end

for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script")) then c:Destroy() end
end

local function mk(className, props)
	local o = Instance.new(className)
	for k,v in pairs(props or {}) do o[k] = v end
	return o
end

local cross = mk("TextLabel", {
	Name = "Crosshair",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(40, 40),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Text = "+",
	Font = Enum.Font.FredokaOne,
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 36,
	TextScaled = false,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Center,
	ZIndex = 10,
	Parent = gui,
})

mk("UIStroke", {
	Thickness = 2,
	Color = Color3.fromRGB(0, 0, 0),
	ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
	LineJoinMode = Enum.LineJoinMode.Round,
	Parent = cross,
})

local isMousePlatform = UIS.MouseEnabled

-- Always show crosshair; hide real cursor on PC.
cross.Visible = true
if isMousePlatform then
	pcall(function()
		UIS.MouseIconEnabled = false
	end)
end

if isMousePlatform then
	RunService.RenderStepped:Connect(function()
		if not cross.Visible then return end
		local mousePos = UIS:GetMouseLocation()
		if mousePos.X < 0 or mousePos.Y < 0 then
			local cam = workspace.CurrentCamera
			if cam then
				mousePos = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
			end
		end
		cross.Position = UDim2.fromOffset(mousePos.X, mousePos.Y)
	end)
else
	cross.Position = UDim2.fromScale(0.5, 0.5)
end

gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled and isMousePlatform then
		pcall(function() UIS.MouseIconEnabled = true end)
	end
end)
````

## s0305-part-1

Path: `StarterGui/DailyRewardsGUI/DailyView.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `6e1a8fad9fd3b89d225c43dd12218a09b5a3f426e26888e06d8ce5a07ac1b242`.

````lua
-- DailyView v841 (Tab, Nov 9 2026 overnight, SOP Test): the Daily Rewards panel, rebuilt on SOPWhiteKit.
-- Owner, Nov 8 11:00 PM: "make the ... Daily Rewards GUI ... way better 1000000000x better".
-- LOOK: white pearl panel (pearl header band with drifting bubbles, gold hairline, gold-ring medallion, vector X, layered soft shadow).
--   Left: a big TODAY showcase card - the reward's icon on a slowly turning sunburst + glow, twinkling sparkles, the amount, what it
--   does, one big gold CLAIM and the countdown. Hover / tap any day and the showcase previews it.
--   Right (on the #F3F6FB inner area): a 7-node streak track, then Days 1-6 as roomy cards (3 x 2) and Day 7 as a tall jackpot card.
--   Today = gold ring + glow + gentle bob; claimed = teal check stamp; coming days = soft veil + lock.
-- DATA / LOGIC unchanged from v827: DailyRewardManager's rewards (same order and amounts), the same attributes (DailyRewardStreak /
--   DailyRewardLastClaimDate), the same day math (missed day = Day 1), the UTC-midnight countdown, the same remote
--   (ClaimDailyReward:FireServer() and its "Claimed" answer), the HUD "31" button take-over, lobby-only. No DataStore code here.
-- Other GUIs: SopUI's panel hides them while this is open (PanelHud) and puts them back on close.
-- ROLLBACK: place version v840 has the v827 DailyView source.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local K = require(RS:WaitForChild("SopUI"))
local WK = require(RS:WaitForChild("SOPWhiteKit"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local LOBBY_ONLY = true

-- the HUD's "31" button toggles HUD.DailyRewards.Visible; take that over (unchanged from v22)
local function bindHud(hud)
	local f = hud and hud:WaitForChild("DailyRewards", 10)
	if not f then return end
	f.Visible = false
	f:GetPropertyChangedSignal("Visible"):Connect(function()
		if f.Visible then
			f.Visible = false
			gui.Enabled = not gui.Enabled
		end
	end)
end
task.spawn(bindHud, pg:FindFirstChild("HUD") or pg:WaitForChild("HUD", 10))
pg.ChildAdded:Connect(function(c) if c.Name == "HUD" then task.spawn(bindHud, c) end end)
-- LAG PASS 3 (Tab, Nov 10 2026, the owner: "SUPER SUPER laggy ... change stuff visually so it looks the same visually yet takes up
-- less lag"): this panel used to build all of its objects the moment a player joined, for a panel most players open later or never.
-- Now it is built the first time it is opened (whatever opens it sets Enabled, as before), then opens exactly as before (ctx.ready()
-- runs the normal open; a controller's selection lands inside it). What it did at join for the rest of the game still runs at join
-- (the HUD "31" button take-over right above, and the claim sound on the server's "Claimed" answer).
-- SWITCH: ReplicatedStorage.SOPLazyMenus (BoolValue, default true). false = built at join as before.
local lazyOpen = false
do
	local f = RS:FindFirstChild("SOPLazyMenus")
	if f and f:IsA("BoolValue") and f.Value == true then
		gui.Enabled = false -- (as before: closed until something opens it)
		-- built, a panel is never switched off by another open panel (PanelHud); the same holds before it is built
		pcall(function() gui:SetAttribute("PanelHudKeep", true) end)
		-- the "Claimed" answer at join (Auto-Claim Daily) plays the same claim sound it did when the panel was built at join
		local cev = RS:WaitForChild("ClaimDailyReward", 5)
		local preConn = cev and cev.OnClientEvent:Connect(function(action) if action == "Claimed" then K.sfx("Claim", 0.6) end end)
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

local WHITE = K.WHITE
-- Keep the claim state louder than the decorations; this palette is local to Daily Rewards.
-- Batch 53 (v1371): the palette lied — PANEL was #151D29 dark navy, CARD #233040, EDGE #536C82 steel blue,
-- LIGHT #F4F7FA near-white — while this file's own header promises the white pearl panel + #F3F6FB inner
-- area. True Shop values now (white #FFFFFF, navy #1E2A4A text, slate #5A6785, gold #F5B73B, ink strokes).
local PANEL, SURFACE, CARD, LOCKED = Color3.fromHex("FFFFFF"), Color3.fromHex("F3F6FB"), Color3.fromHex("FFFFFF"), Color3.fromHex("E8EDF5")
local EDGE, LIGHT, SUB = Color3.fromHex("15131F"), Color3.fromHex("1E2A4A"), Color3.fromHex("5A6785")
local GOLD, INK, MINT = Color3.fromHex("F5B73B"), Color3.fromHex("15131F"), Color3.fromHex("12A47A")
local frame, corner, img, hit, new, tween = K.frame, K.corner, K.img, K.hit, K.new, K.tween
local ART = K.Art
local okCfg, ShopConfig = pcall(function() return require(RS:WaitForChild("ShopConfig", 10)) end)
local SART = (okCfg and type(ShopConfig) == "table" and ShopConfig.Art) or {}
local C, RAR, tint, shade, text, stroke, grad, fade = WK.C, WK.RAR, WK.tint, WK.shade, WK.text, WK.stroke, WK.grad, WK.fade

local function hms(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
end

local ICON = {
	pot_legendary = "rbxassetid://121257714311068",
	pot_mythic = "rbxassetid://137969808774172",
	streak = "rbxassetid://72559710570962",
	timer = "rbxassetid://80031726661097",
	lock = "rbxassetid://73745952581785",
	check = "rbxassetid://130526356070677",
}
-- the server's REWARDS (ServerScriptService.DailyRewardManager), same order; coins are "Cash" to players
local DAYS = {
	{ big = "+250", small = "Cash", art = SART.cash1 or "rbxassetid://137231125533467", col = C.teal, name = "250 Cash", desc = "Spend it in the Shop." },
	{ big = "+10", small = "Rolls", art = SART.roll3 or "rbxassetid://94630739906074", col = C.roll, name = "10 Rolls", desc = "Roll for new blessings." },
	{ big = "Legendary", small = "Potion", art = ICON.pot_legendary, col = RAR.LEGENDARY, name = "Legendary Potion", desc = "Your next roll is LEGENDARY." },
	{ big = "+25", small = "Rolls", art = SART.roll4 or "rbxassetid://113175513768343", col = C.roll, name = "25 Rolls", desc = "Roll for new blessings." },
	{ big = "+500", small = "Cash", art = SART.cash2 or "rbxassetid://79089179045034", col = C.teal, name = "500 Cash", desc = "Spend it in the Shop." },
	{ big = "+50", small = "Rolls", art = SART.roll4 or "rbxassetid://113175513768343", col = C.roll, name = "50 Rolls", desc = "Roll for new blessings." },
	{ big = "Mythic", small = "Potion", art = ICON.pot_mythic, col = RAR.MYTHICAL, name = "Mythic Potion", desc = "Your next roll is MYTHICAL." },
}
local claimEvent = RS:WaitForChild("ClaimDailyReward", 5)

-- ===== day math (unchanged from v2/v3/v827) =====
local function today() return os.date("!%Y-%m-%d", os.time()) end
local function claimedToday() return player:GetAttribute("DailyRewardLastClaimDate") == today() end
local function streakBroken()
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	if type(last) ~= "string" or last == "" then return false end
	return last ~= today() and last ~= os.date("!%Y-%m-%d", os.time() - 86400)
end
local function dayInCycle()
	local streak = player:GetAttribute("DailyRewardStreak") or 0
	if not claimedToday() and streakBroken() then streak = 0 end
	local shown = claimedToday() and streak or (streak + 1)
	return ((math.max(shown, 1) - 1) % 7) + 1, math.max(shown, 1)
end
local function timeUntilMidnight() return 86400 - (os.time() % 86400) end

-- ===== panel =====
-- v(Nov 9 phone layouts p2): on a phone (390 pt tall) the 640-tall panel shrank to ~48 % (text 7 px). Phones get a 432-tall
-- panel (scale ~0.67): a shorter header, a compact TODAY column and the 7 day cards in one row that scrolls sideways.
-- PC / tablet / console are unchanged.
local PHONE = DP.IsPhone == true
-- Nov 10 GUI part 2: phones are 1000 wide (was 1120, the panel drew at ~0.56 and text near 9 px on an SE) and the 7 day cards
-- sit in two rows (days 1-4, then 5, 6 and a wide Day 7) so every day shows at once; no sideways scrolling.
local W, H = (PHONE and 1000 or 1120), (PHONE and 432 or 640)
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
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "", OV = { L = 20, R = 20, T = 24, B = 16 }, displayOrder = math.max(gui.DisplayOrder, 194),
	name = "DailyMain", lobbyOnly = LOBBY_ONLY })
local panel = ctx.panel
local Lp = WK.loops()
local shell = WK.shell(ctx, { title = "Daily Rewards", sub = PHONE and "One reward a day" or "One reward a day. Miss a day to restart the streak.",
	icon = ART.ic_daily, accent = C.gold, headerH = (PHONE and 84 or 108), seed = 11, subW = (PHONE and 660 or 560) })
local IW, IH, Z = shell.IW, shell.IH, shell.Z
local HH = shell.HH
local function solid(o, col)
	if not o then return end
	o.BackgroundColor3 = col
	for _, child in ipairs(o:GetChildren()) do if child:IsA("UIGradient") then child.Enabled = false end end
end
shell.title.TextColor3, shell.sub.TextColor3 = LIGHT, SUB

-- streak chip in the header (left of the X)
local SCW, SCH = 220, 50
local sChip, sText = WK.chip(panel, { name = "StreakChip", x = IW - 92 - SCW, y = math.floor(HH / 2 - SCH / 2), w = SCW, h = SCH, icon = ICON.streak, text = "Day 1 of 7", size = 21, z = Z + 3 })
solid(sChip, SURFACE)
sText.TextColor3 = LIGHT

-- ===== the TODAY showcase (left) =====
local BY = HH + (PHONE and 10 or 18)
local HW, HHt = (PHONE and 330 or 372), IH - BY - (PHONE and 8 or 18)
local hero = frame(panel, { Name = "Showcase", Position = UDim2.fromOffset(20, BY), Size = UDim2.fromOffset(HW, HHt), BackgroundColor3 = SURFACE, ClipsDescendants = true, ZIndex = Z })
corner(hero, 28)
stroke(hero, 1.5, EDGE)
local heroTop = frame(hero, { Name = "Tint", Size = UDim2.new(1, 0, 0, (PHONE and 200 or 290)), BackgroundColor3 = CARD, ZIndex = Z })
corner(heroTop, 28)

local CXh, CYh = HW / 2, (PHONE and 82 or 144)
local heroDisc = frame(hero, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CXh, CYh), Size = UDim2.fromOffset((PHONE and 100 or 176), (PHONE and 100 or 176)), BackgroundColor3 = WHITE, ZIndex = Z + 2 })
corner(heroDisc, 999)
local heroDiscSt = stroke(heroDisc, 5, WHITE)
local heroDiscG = grad(heroDiscSt, { C.goldL, C.gold, C.orange }, 45)
local heroDiscIn = frame(heroDisc, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), BackgroundColor3 = WHITE, ZIndex = Z + 2 })
corner(heroDiscIn, 999)
local heroInG = grad(heroDiscIn, { WHITE, tint(C.teal, 0.82) }, 90)
local heroIconW = frame(hero, { Name = "IconWrap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CXh, CYh), Size = UDim2.fromOffset((PHONE and 88 or 150), (PHONE and 88 or 150)), ZIndex = Z + 3 })
local heroIconSc = new("UIScale", { Scale = 1 }, heroIconW)
local heroIcon = img(heroIconW, DAYS[1].art, { Name = "Icon", Size = UDim2.fromScale(1, 1), ZIndex = Z + 3 })
-- tag chip at the top
local TAGW = PHONE and 236 or 210 -- bug hunt 2: 19 on phones (12 px on iPhone 15), chip 26 wider to hold it
local tag, tagT = WK.chip(hero, { name = "Tag", x = (HW - TAGW) / 2, y = (PHONE and 6 or 16), w = TAGW, h = (PHONE and 32 or 36), text = "TODAY'S REWARD", size = PHONE and 19 or 18, z = Z + 5, bg = WHITE })
local amount = WK.etext(hero, { name = "Amount", text = "+250", x = 12, y = (PHONE and 133 or 238), w = HW - 24, h = (PHONE and 40 or 54), size = (PHONE and 40 or 50), color = LIGHT, z = Z + 5, emboss = WHITE, drop = 3 })
local amountL = text(hero, { name = "AmountLabel", text = "Cash", x = 12, y = (PHONE and 173 or 286), w = HW - 24, h = (PHONE and 21 or 30), size = (PHONE and 22 or 26), color = C.tealD, z = Z + 5 })
local desc = text(hero, { name = "Desc", text = "", x = 22, y = (PHONE and 195 or 316), w = HW - 44, h = (PHONE and 20 or 26), size = PHONE and 19 or 18, color = SUB, z = Z + 5 })
local BW, BH = (PHONE and 280 or 300), 70 -- keep the primary action comfortably tappable in the compact layout
-- v848: the button sits at least 16 px under the description line, so "Roll for new blessings." is never behind it
local claimY = PHONE and 219 or math.max(HHt - BH - 58, 316 + 26 + 16)
local claimBtn = WK.button(hero, { name = "Claim", x = (HW - BW) / 2, y = claimY, w = BW, h = BH, label = "CLAIM", size = 36, z = Z + 6, kind = "gold" })
local claimPulse = new("UIScale", { Scale = 1 }, claimBtn.face)
local timer = frame(hero, { Name = "Timer", Position = UDim2.fromOffset(16, PHONE and (HHt - 30) or (HHt - 46)), Size = UDim2.fromOffset(HW - 32, 30), ZIndex = Z + 5 })
local timerI = img(timer, ICON.timer, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(24, 24), ZIndex = Z + 6 })
timerI.ImageColor3 = SUB
local timerT = text(timer, { name = "Text", text = "", x = 30, y = 0, w = HW - 62, h = 30, size = 19, color = SUB, z = Z + 6, alignX = Enum.TextXAlignment.Left })
local function setTimer(s)
	timerT.Text = s
	local tw = K.textW(s, 19)
	local x0 = math.floor(((HW - 32) - (30 + tw)) / 2)
	timerI.Position = UDim2.new(0, x0, 0.5, 0)
	timerT.Position = UDim2.fromOffset(x0 + 30, 0)
end

-- ===== the track area (right) =====
local TX = 20 + HW + 18
local TW, TH = IW - TX - 20, HHt
local track = frame(panel, { Name = "Track", Position = UDim2.fromOffset(TX, BY), Size = UDim2.fromOffset(TW, TH), BackgroundColor3 = SURFACE, ZIndex = Z })
corner(track, 28)
stroke(track, 1.5, EDGE)
-- streak nodes
text(track, { name = "StreakTitle", text = "Your 7-day streak", x = 22, y = 12, w = 260, h = 30, size = 21, color = LIGHT, z = Z + 2, alignX = Enum.TextXAlignment.Left })
local progT = text(track, { name = "StreakCount", text = "", x = TW - 322, y = 12, w = 300, h = 30, size = 20, color = SUB, z = Z + 2, alignX = Enum.TextXAlignment.Right })
local NY = PHONE and 56 or 62
local nx0, nx1 = 44, TW - 44
local lineBg = frame(track, { Name = "NodeLine", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(nx0, NY), Size = UDim2.fromOffset(nx1 - nx0, 8), BackgroundColor3 = C.off, ZIndex = Z + 1 })
corner(lineBg, 4)
local lineFill = frame(lineBg, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = Z + 2 })
corner(lineFill, 4)
grad(lineFill, { C.goldL, C.gold, C.orange }, 0)
local nodes = {}
for d = 1, 7 do
	local x = nx0 + (nx1 - nx0) * (d - 1) / 6
	local n = frame(track, { Name = "Node" .. d, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, NY), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = WHITE, ZIndex = Z + 3 })
	corner(n, 999)
	local st = stroke(n, 3, C.off)
	local nsc = new("UIScale", { Scale = 1 }, n)
	local t = text(n, { name = "Num", text = tostring(d), x = 0, y = 0, w = 34, h = 34, size = 18, color = C.faint, z = Z + 4 })
	local ck = img(n, ICON.check, { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 20), ZIndex = Z + 4, Visible = false })
	nodes[d] = { f = n, st = st, t = t, ck = ck, sc = nsc }
end
-- day cards: 1-6 in a 3 x 2 grid, Day 7 tall on the right
local GX, GY, GAP = 18, NY + 34, 14
local D7W = 206
local CW = math.floor((TW - 2 * GX - D7W - GAP - 2 * GAP) / 3)
local CH = math.floor((TH - GY - 18 - GAP) / 2)
-- phone: the 7 cards sit in one row inside a strip that scrolls sideways (same cards, taller than the 3 x 2 grid would allow)
local strip
if PHONE then
	GY, GX, GAP = NY + 26, 14, 8
	CW = math.floor((TW - 2 * GX - 3 * GAP) / 4)
	CH = math.floor((TH - GY - 10 - GAP) / 2)
end
local cards = {}
for d, def in ipairs(DAYS) do
	local big7 = d == 7 and not PHONE
	local x, y, w, h
	if PHONE then
		local col, row = (d - 1) % 4, (d - 1) // 4
		x, y, w, h = GX + col * (CW + GAP), GY + row * (CH + GAP), (d == 7) and (2 * CW + GAP) or CW, CH
	elseif big7 then x, y, w, h = TW - GX - D7W, GY, D7W, CH * 2 + GAP
	else local col, row = (d - 1) % 3, (d - 1) // 3 x, y, w, h = GX + col * (CW + GAP), GY + row * (CH + GAP), CW, CH end
	local slot = frame(strip or track, { Name = "Day" .. d, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + h / 2), Size = UDim2.fromOffset(w, h), ZIndex = Z + 1 })
	local sc = new("UIScale", { Scale = 1 }, slot)
	local glow = frame(slot, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 16, 1, 16), BackgroundColor3 = C.gold,
		BackgroundTransparency = 0.8, Visible = false, ZIndex = Z + 1 })
	corner(glow, 30)
	local shadowF = frame(slot, { Name = "Shadow", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.93, ZIndex = Z + 1 })
	corner(shadowF, 24)
	local card = frame(slot, { Name = "Card", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z + 2 })
	corner(card, 24)
	local cst = stroke(card, 2, C.line)
	local wash = frame(card, { Name = "Wash", Size = UDim2.new(1, 0, 0.62, 0), BackgroundColor3 = WHITE, ZIndex = Z + 2 })
	corner(wash, 24)
	wash.Visible = false
	local dayL = text(card, { name = "DayLabel", text = "DAY " .. d, x = PHONE and 12 or 14, y = PHONE and 6 or 10, w = 90, h = PHONE and 22 or 24, size = 18, color = LIGHT, z = Z + 4, alignX = Enum.TextXAlignment.Left })
	local iconS = PHONE and 28 or (big7 and 128 or math.min(84, math.floor(h * 0.44)))
	local icy = PHONE and 22 or (big7 and 150 or math.floor(h * 0.42))
	local icx = PHONE and ((d == 7) and (w - 104) or (w - 28)) or w / 2 -- phones: small icon top-right, the amount gets the full width
	local disc = frame(card, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(icx, icy), Size = UDim2.fromOffset(iconS + (PHONE and 10 or 18), iconS + (PHONE and 10 or 18)),
		BackgroundColor3 = WHITE, BackgroundTransparency = big7 and 0.2 or 0, ZIndex = Z + 3 })
	corner(disc, 999)
	stroke(disc, 2, tint(def.col, 0.55))
	local iconW = frame(card, { Name = "IconWrap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(icx, icy), Size = UDim2.fromOffset(iconS, iconS), ZIndex = Z + 4 })
	local icon = img(iconW, def.art, { Name = "Icon", Size = UDim2.fromScale(1, 1), ZIndex = Z + 4 })
	local ay = big7 and 252 or math.floor(h * (PHONE and 0.66 or 0.7))
	local big, lab
	if PHONE then
		big = text(card, { name = "Amount", text = def.big, x = 10, y = 38, w = w - 20, h = 26, size = 25, color = LIGHT, z = Z + 4, alignX = Enum.TextXAlignment.Left })
		WK.fit(big, 25, 17, w - 22)
		lab = text(card, { name = "Label", text = def.small, x = 10, y = 62, w = w - 20, h = 20, size = 18, color = SUB, z = Z + 4, alignX = Enum.TextXAlignment.Left })
	else
		big = text(card, { name = "Amount", text = def.big, x = 6, y = ay - 18, w = w - 12, h = 34, size = big7 and 32 or 26, color = LIGHT, z = Z + 4 })
		WK.fit(big, big7 and 32 or 26, 14, w - 20)
		lab = text(card, { name = "Label", text = def.small, x = 0, y = ay + 12, w = w, h = 22, size = big7 and 22 or 17, color = SUB, z = Z + 4 })
	end
	-- status pill
	local spW = big7 and w - 40 or (PHONE and w - 16 or w - 26)
	local SPH = big7 and 40 or (PHONE and 24 or 30)
	local sp = frame(card, { Name = "Status", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, PHONE and -6 or -10), Size = UDim2.fromOffset(spW, SPH), BackgroundColor3 = C.area, ZIndex = Z + 4 })
	corner(sp, 20)
	local spIcon = img(sp, ICON.lock, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(18, 18), ZIndex = Z + 5 })
	local spText = text(sp, { name = "Text", text = "", x = 0, y = 0, w = spW, h = SPH, size = big7 and 19 or (PHONE and 18 or 16), color = C.slate, z = Z + 5 })
	local veil = frame(card, { Name = "Veil", Size = UDim2.new(1, 0, 1, -(big7 and 56 or (PHONE and 30 or 44))), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = Z + 6 })
	corner(veil, 24)
	-- claimed stamp: teal disc + check, tilted
	local stamp = frame(card, { Name = "Stamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = PHONE and UDim2.fromOffset(icx - 30, icy - 2) or UDim2.fromOffset(icx + iconS * 0.38, icy - iconS * 0.32), Size = UDim2.fromOffset(PHONE and 26 or 40, PHONE and 26 or 40),
		BackgroundColor3 = C.teal, Visible = false, Rotation = -12, ZIndex = Z + 7 })
	corner(stamp, 999) stroke(stamp, 3, WHITE)
	img(stamp, ICON.check, { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), ZIndex = Z + 8 })
	if big7 or (PHONE and d == 7) then
		local ribbon = frame(card, { Name = "Best", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(w - (PHONE and 10 or 12), PHONE and 6 or 10), Size = UDim2.fromOffset(70, PHONE and 24 or 28), BackgroundColor3 = WHITE, ZIndex = Z + 5 })
		corner(ribbon, 14)
		grad(ribbon, { RAR.MYTHICAL, shade(RAR.MYTHICAL, 0.15) }, 90)
		text(ribbon, { name = "Text", text = "BEST", x = 0, y = 0, w = 70, h = PHONE and 24 or 28, size = PHONE and 18 or 17, color = WHITE, z = Z + 6 })
		if big7 then text(card, { name = "Jackpot", text = "The big one!", x = 0, y = ay + 38, w = w, h = 22, size = 16, color = C.slate, z = Z + 4 })
	end
		end
	local b = hit(slot, "Button", Z + 9)
	cards[d] = { slot = slot, sc = sc, glow = glow, card = card, cst = cst, sp = sp, spIcon = spIcon, spText = spText, veil = veil, check = stamp, icon = icon, iconW = iconW,
		def = def, d = d, b = b, big7 = big7, spW = spW, sph = SPH, spSize = big7 and 19 or (PHONE and 18 or 16), icy = icy, icx = icx, w = w }
end

local pending = false
local cur = 1
local function updateTimer()
	if claimedToday() then setTimer("Next reward in " .. hms(timeUntilMidnight()))
	else setTimer("Resets in " .. hms(timeUntilMidnight())) end
end
-- the showcase shows day d (today by default)
local function setInfo(d)
	local def = DAYS[d]
	if not def then return end
	local isCur = d == cur
	heroIcon.Image = def.art
	amount.Text = def.big
	WK.fit(amount, PHONE and 40 or 50, 22, HW - 40)
	amountL.Text = def.small
	amountL.TextColor3 = LIGHT
	desc.Text = def.desc
	WK.fit(desc, PHONE and 19 or 18, PHONE and 16 or 13, HW - 44) -- bug hunt 2: 19 on phones
	heroInG.Color = ColorSequence.new(WHITE, tint(def.col, 0.8))
	if isCur then
		local done = claimedToday()
		tagT.Text = done and "CLAIMED TODAY" or "READY TODAY"
		tagT.TextColor3 = done and C.tealD or C.goldInk
	else
		tagT.Text = (d < cur or (d == cur and claimedToday())) and ("DAY " .. d .. " - CLAIMED") or ("DAY " .. d .. " - LOCKED")
		tagT.TextColor3 = C.slate
	end
	WK.fit(tagT, PHONE and 19 or 18, 12, TAGW - 14) -- bug hunt 2: 19 on phones (chip is TAGW wide)
end
local function refresh()
	local d0, shown = dayInCycle()
	cur = d0
	local done = claimedToday()
	local nClaimed = 0
	for d, e in ipairs(cards) do
		local state
		if d < cur or (d == cur and done) then state = "claimed" elseif d == cur then state = "ready" else state = "locked" end
		e.state = state
		if state == "claimed" then nClaimed += 1 end
		e.card.BackgroundColor3 = state == "locked" and LOCKED or CARD
		e.veil.Visible = false
		e.check.Visible = state == "claimed"
		e.cst.Color = state == "ready" and GOLD or EDGE
		e.cst.Thickness = state == "ready" and 4 or 2
		if state == "claimed" then
			e.sp.BackgroundColor3 = C.tealT e.spIcon.Image = ICON.check e.spIcon.Visible = true e.spIcon.ImageColor3 = MINT
			e.spText.Text = "CLAIMED" e.spText.TextColor3 = MINT
		elseif state == "ready" then
			e.sp.BackgroundColor3 = GOLD e.spIcon.Visible = false
			e.spText.Text = "READY" e.spText.TextColor3 = INK
		else
			e.sp.BackgroundColor3 = PANEL e.spIcon.Image = ICON.lock e.spIcon.Visible = true e.spIcon.ImageColor3 = SUB
			e.spText.Text = "LOCKED" e.spText.TextColor3 = SUB
		end
		local iw = e.spIcon.Visible and 24 or 0
		local spSize = e.spSize
		if PHONE and spSize < 19 and iw + K.textW(e.spText.Text, 19) + 12 <= e.spW then spSize = 19 end -- bug hunt 2: 12 px on iPhone 15 when it fits the pill
		e.spText.TextSize = spSize
		local tw = K.textW(e.spText.Text, spSize)
		local x0 = math.floor((e.spW - (iw + tw)) / 2)
		e.spIcon.Position = UDim2.new(0, x0, 0.5, 0)
		e.spText.Size = UDim2.fromOffset(tw + 4, e.sph)
		e.spText.Position = UDim2.fromOffset(x0 + iw, 0)
		-- streak node
		local n = nodes[d]
		n.ck.Visible = state == "claimed"
		n.t.Visible = state ~= "claimed"
		n.f.BackgroundColor3 = state == "claimed" and C.teal or WHITE
		n.st.Color = state == "claimed" and C.teal or (state == "ready" and C.gold or C.off)
		n.st.Thickness = state == "ready" and 4 or 3
		n.t.TextColor3 = state == "ready" and C.goldInk or C.faint
	end
	lineFill.Size = UDim2.fromScale(math.clamp((cur - 1 + (done and 0 or 0)) / 6, 0, 1), 1)
	lineFill.Visible = cur > 1
	-- v848: the label always shows the cycle day 1-7, the same day the track highlights (display only)
	local cd = math.clamp(math.floor(tonumber(cur) or 1), 1, 7)
	progT.Text = done and string.format("Day %d claimed", cd) or string.format("Day %d ready", cd)
	WK.fit(progT, 20, 15, 300)
	-- v848: the header chip shows the cycle day too (it read "Day 11 streak" past day 7); streak data untouched
	sText.Text = string.format("Day %d of 7", cd)
	WK.fit(sText, 21, 14, SCW - 64)
	if not pending then
		claimBtn.setLook(done and "grey" or "gold")
		claimBtn.set(done and "CLAIMED" or "CLAIM")
	end
	setInfo(cur)
	updateTimer()
end
-- today's card: glow pulse + gentle bob; today's node pulses
Lp.fn(function(on)
	for _, e in ipairs(cards) do
		if e.bobTw then e.bobTw:Cancel() e.bobTw = nil end
		e.iconW.Position = UDim2.fromOffset(e.icx, e.icy)
		if on and e.state == "ready" then
			e.bobTw = tween(e.iconW, 0.8, { Position = UDim2.fromOffset(e.icx, e.icy - (PHONE and 4 or 6)) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		end
	end
	for d, n in ipairs(nodes) do
		if n.tw then n.tw:Cancel() n.tw = nil end
		n.sc.Scale = 1
		if on and cards[d].state == "ready" then n.tw = tween(n.sc, 0.7, { Scale = 1.18 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end
	end
end)

-- ===== claim =====
local function claim()
	if claimedToday() then
		ctx.toast("Next reward in " .. hms(timeUntilMidnight()) .. "!", C.navy)
		return
	end
	if pending or not claimEvent then return end
	pending = true
	claimBtn.set("...")
	claimEvent:FireServer()
	task.delay(3, function()
		if pending then pending = false refresh() end
	end)
end
for _, e in ipairs(cards) do
	e.b.Activated:Connect(function()
		setInfo(e.d)
		if e.state == "ready" then claim()
		elseif e.state == "locked" then ctx.toast("Come back on Day " .. e.d .. "!", C.navy) end
		if not K.reduced() then
			e.sc.Scale = 0.94
			tween(e.sc, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
	WK.press(e.b, e.sc, function(on)
		if on then
			setInfo(e.d)
			if not K.reduced() then heroIconSc.Scale = 0.86 tween(heroIconSc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back) end
		else setInfo(cur) end
	end)
end
claimBtn.btn.Activated:Connect(claim)

if claimEvent then
	claimEvent.OnClientEvent:Connect(function(action, dayIndex)
		if action ~= "Claimed" then return end
		pending = false
		local d = tonumber(dayIndex) or 0
		local def = DAYS[d]
		K.sfx("Claim", 0.6)
		ctx.toast("Day " .. tostring(dayIndex) .. ": +" .. (def and def.name or "reward") .. "!", C.tealD)
		refresh()
		local e = cards[d]
		if gui.Enabled and not K.reduced() then
			local ap, as = heroIcon.AbsolutePosition, heroIcon.AbsoluteSize
			pcall(function() ctx.fx:burst(ctx.overlay, ART.fx_sparkle, ap + as / 2, ctx.fitScale.Scale) end)
			heroIconSc.Scale = 1.25
			tween(heroIconSc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			if e then
				e.sc.Scale = 1.12
				tween(e.sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
				e.check.Size = UDim2.fromOffset(80, 80)
				tween(e.check, 0.3, { Size = UDim2.fromOffset(40, 40) }, Enum.EasingStyle.Back)
			end
		end
	end)
end
player:GetAttributeChangedSignal("DailyRewardStreak"):Connect(refresh)
player:GetAttributeChangedSignal("DailyRewardLastClaimDate"):Connect(refresh)

-- live countdown while open; one loop at a time; rolls over at UTC midnight
local tickGen = 0
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	tickGen += 1
	if not gui.Enabled then return end
	local gen = tickGen
	task.spawn(function()
		local shownDay = today()
		local up = false
		while gui.Enabled and gen == tickGen do
			if today() ~= shownDay then shownDay = today() refresh() end
			updateTimer()
			if not claimedToday() and not K.reduced() then
				up = not up
				tween(claimPulse, 0.5, { Scale = up and 1.05 or 1 })
			elseif claimPulse.Scale ~= 1 then
				claimPulse.Scale = 1
			end
			task.wait(1)
		end
	end)
end)

-- (LAG PASS 3: the HUD "31" button take-over moved to the top of this script, unchanged, so it works before the panel is built)

-- ===== open / close =====
ctx.opts.onOpen = function()
	refresh()
	Lp.start()
	shell.intro({ hero, track })
	if DP.IsConsole then pcall(function() GuiService.SelectedObject = claimBtn.btn end) end
end
ctx.opts.onClose = function() Lp.stop() claimPulse.Scale = 1 end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function()
	if not gui.Enabled then return end
	if K.reduced() then Lp.stop() else Lp.start() end
end)

refresh()
ctx.ready()
if lazyOpen then -- LAG PASS 3: built on the first open; now open it the normal way (SopUI's open: pop-in, dim, onOpen, controller selection)
	gui.Enabled = true
	task.defer(function() if gui.Enabled then pcall(function() require(RS:WaitForChild("DeviceProfile")).selectFirst(gui) end) end end)
end
````

## s0306-part-1

Path: `StarterGui/DailyRewardsGUI/DarkSkin.client.lua`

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

## s0307-part-1

Path: `StarterGui/HUD/CurrencyContainer/CurrencyUpdater.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `bdc77d8d4bb591b60df1c545b950e61813d653efe614924861c21b077197e5ff`.

````lua
-- Cash presentation has one persistent owner: StarterPlayerScripts.RoundResults.
-- It writes Amount; HudSkin still mirrors that into the existing visible AmountView.
-- No second immediate writer is attached here.
````

## s0308-part-1

Path: `StarterGui/HUD/DailyRewards/ButtonAnimator.client.lua`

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

## s0309-part-1

Path: `StarterGui/HUD/DailyRewards/DailyRewardHandler.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `473c7745a66a6901a5bde38a1b9c40ae25b549c9b5c54b1d88045bdad24ecd64`.

````lua
-- Daily Rewards client handler: live countdown, exit button, claim button
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local panel = script.Parent
local nextReward = panel:FindFirstChild("NextReward")
local exitBtn = panel:FindFirstChild("Exit")
local claimBtn = panel:FindFirstChild("ClaimAll")

local claimEvent = ReplicatedStorage:WaitForChild("ClaimDailyReward", 5)
local player = Players.LocalPlayer

-- ===== Countdown to midnight =====
local function timeUntilMidnight()
	-- v46: the server resets at midnight UTC, so count down to UTC midnight (was the phone's local midnight)
	return 86400 - (os.time() % 86400)
end

local function formatHMS(sec)
	sec = math.max(0, math.floor(sec))
	local h = math.floor(sec / 3600)
	local m = math.floor((sec % 3600) / 60)
	local s = sec % 60
	return string.format("%02d:%02d:%02d", h, m, s)
end

local function streakSuffix()
	local streak = player:GetAttribute("DailyRewardStreak") or 0
	local today = os.date("!%Y-%m-%d")
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	local claimedToday = last == today
	-- v73: a missed day resets the server's streak to day 1, so show day 1
	if not claimedToday and type(last) == "string" and last ~= "" and last ~= os.date("!%Y-%m-%d", os.time() - 86400) then streak = 0 end
	local shown = claimedToday and streak or (streak + 1)
	local dayInCycle = ((math.max(shown, 1) - 1) % 7) + 1
	return "  ·  Day " .. dayInCycle .. "/7 (Streak " .. math.max(shown, 1) .. ")"
end

if nextReward then
	task.spawn(function()
		while nextReward.Parent do
			local remaining = timeUntilMidnight()
			local claimedToday = player:GetAttribute("DailyRewardLastClaimDate") == os.date("!%Y-%m-%d")
			if claimedToday then
				nextReward.Text = "Next Reward: " .. formatHMS(remaining) .. streakSuffix()
			else
				nextReward.Text = "DAILY REWARD READY!" .. streakSuffix()
			end
			task.wait(1)
		end
	end)
end

-- ===== Exit button =====
if exitBtn then
	exitBtn.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)
end

-- ===== Claim button =====
if claimBtn then
	claimBtn.MouseButton1Click:Connect(function()
		if not player then return end
		if claimEvent then
			claimEvent:FireServer()
			claimBtn.Text = "..."
			-- reset no matter what the server answers (or if it silently rejects)
			task.delay(2, function()
				if claimBtn.Text == "..." then claimBtn.Text = "CLAIM" end
			end)
		end
	end)
end

if claimEvent then
	claimEvent.OnClientEvent:Connect(function(action, dayIndex, rewardLabel, streak)
		if action == "Claimed" then
			if nextReward then
				nextReward.Text = "CLAIMED DAY " .. tostring(dayIndex) .. ": " .. tostring(rewardLabel)
					.. "  ·  Streak " .. tostring(streak or 0)
			end
			if claimBtn then
				claimBtn.Text = "CLAIMED!"
				task.delay(2, function() claimBtn.Text = "CLAIM" end)
			end
		end
	end)
end
````

## s0310-part-1

Path: `StarterGui/HUD/DailyRewards/Day7/Info/RainbowAnimated/Handler.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ae5a3faf4572a9202057c040c55b80340ee7e77e9e282786393ca10ce7423452`.

````lua
-- https://lua.expert/
-- v230 (Tab bug sweep): deprecated wait() -> task.wait(), and `z` is now local (it leaked into the global table).
local v1 = script.Parent
while task.wait(0.05) do -- v291 perf: 20x/s instead of every frame
	local v2 = os.clock() % 2.5 / 2.5
	local t = {}
	for i = 1, 7 do
		local z = Color3.fromHSV(v2 - (i - 1) / 6, 1, 1)
		if v2 - (i - 1) / 6 < 0 then
			z = Color3.fromHSV(v2 - (i - 1) / 6 + 1, 1, 1)
		end
		table.insert(t, (ColorSequenceKeypoint.new((i - 1) / 6, z)))
	end
	v1.Color = ColorSequence.new(t)
end
````

## s0311-part-1

Path: `StarterGui/HUD/DailyRewardsButton/OpenDailyRewards.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `4b2f54fb32f0e4b537d71309b87e1441e357f6cd444fb31b37de2152c536d30b`.

````lua
local btn = script.Parent
local player = game:GetService("Players").LocalPlayer

btn.MouseButton1Click:Connect(function()
    local pg = player:WaitForChild("PlayerGui", 5)
    if not pg then return end
    local hud = pg:FindFirstChild("HUD")
    local panel = hud and hud:FindFirstChild("DailyRewards")
    if panel then
        panel.Visible = not panel.Visible
    end
end)
````
