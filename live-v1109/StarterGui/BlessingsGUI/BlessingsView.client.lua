-- BlessingsView v792 (assistant, Nov 8 2026 overnight, SOP Test): the Blessings panel, WHITE SHOWCASE redesign in the Battle Pass look
-- the owner approved on Nov 7 (PassTrackView v783-v791): white panel (#FFFFFF, inner #F3F6FB), navy titles #1E2A4A, slate #5A6785,
-- FredokaOne, rarity colours (Common #9AA8BF, Rare #3D8BFF, Epic #A259FF, Legendary #FFB300, Mythical #FF4D6D, Celestial #36D6E7),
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
-- LAG PASS 2 (assistant, Nov 10 2026, the owner: "SUPER SUPER laggy ... minimize unnecessary stuff ... looks the same visually yet takes up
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
local RAR = { COMMON = hex("9AA8BF"), RARE = hex("3D8BFF"), EPIC = hex("A259FF"), LEGENDARY = hex("FFB300"), MYTHICAL = hex("FF4D6D"),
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
local GAW = PHONE and 490 or 648 -- grid area width
local L = { W = PHONE and (1200 - (648 - 490)) or 1200, H = (PHONE and 440 or 680) }
local IW, IH = L.W - 10, L.H - 10
local ctx = K.panel(gui, { W = L.W, H = L.H, phoneH = L.H, title = "", OV = { L = 14, R = 14, T = 20, B = 10 }, displayOrder = 193, name = "BlessMain" })
local panel, pop = ctx.panel, ctx.pop
local Z = 6
local function k() return (ctx.fitScale and ctx.fitScale.Scale) or 1 end
panel.BackgroundColor3 = C.white
for _, c in ipairs(panel:GetChildren()) do if c:IsA("UIStroke") then c.Thickness = 2 c.Color = C.line end end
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
local area = frame(panel, { Name = "GridArea", Position = UDim2.fromOffset(12, 92), Size = UDim2.fromOffset(GAW, IH - 104), BackgroundColor3 = C.area, ZIndex = Z - 2 })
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
	local TS, TH, GAP, PAD = (PHONE and 18 or 17), 40, (PHONE and 5 or 8), (PHONE and 20 or 34) -- phones: tighter tabs so they clear the title
	local widths, total = {}, 0
	for i, key in ipairs(FILTERS) do
		local label = key == "ALL" and "All" or RNAME[key]
		widths[i] = math.ceil(K.textW(label, TS)) + PAD + (key == "ALL" and 0 or 12)
		total += widths[i] + (i > 1 and GAP or 0)
	end
	local x = IW - 92 - total
	for i, key in ipairs(FILTERS) do
		local w = widths[i]
		local col = key == "ALL" and C.navy or rcol(key)
		local slot = frame(panel, { Name = "Tab_" .. key, Position = UDim2.fromOffset(x, 26), Size = UDim2.fromOffset(w, TH), ZIndex = Z + 2 })
		local sc = new("UIScale", { Scale = 1 }, slot)
		local sh = frame(slot, { Name = "Shadow", Position = UDim2.fromOffset(0, 3), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.92, ZIndex = Z + 2 })
		corner(sh, TH / 2)
		local face = frame(slot, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 3 })
		corner(face, TH / 2)
		local st = stroke(face, 2, C.line)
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
local COLS, CW, CH, GAPX, GAPY = (PHONE and 3 or 4), 142, 176, 14, 16
local GX, GY = CW + GAPX, CH + GAPY
local GW = COLS * CW + (COLS - 1) * GAPX
local grid = new("ScrollingFrame", { Name = "Grid", Position = UDim2.fromOffset(12, 92), Size = UDim2.fromOffset(GAW, IH - 104),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = hex("B9C3D6"), ScrollBarImageTransparency = 0.2,
	CanvasSize = UDim2.fromOffset(0, 0), ScrollingDirection = Enum.ScrollingDirection.Y, VerticalScrollBarInset = Enum.ScrollBarInset.None,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = Z, Selectable = false, ClipsDescendants = true }, panel)
local GPX, GPY = math.floor((GAW - 8 - GW) / 2), 14 -- inner padding (the scroll bar sits in the right gutter)
local cards = {}
local function owned(kk) return ownedKits[kk.name] == true end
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
	local st = stroke(face, 2, C.line)
	grad(face, WHITE, lerp(col, WHITE, 0.93))
	local stripe = frame(face, { Name = "Stripe", Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 0, 5), BackgroundColor3 = col, ZIndex = Z + 3 })
	corner(stripe, 3)
	local disc = frame(face, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, 66), Size = UDim2.fromOffset(98, 98), BackgroundColor3 = col,
		BackgroundTransparency = 0.82, ZIndex = Z + 2 })
	corner(disc, 49)
	local ring = stroke(disc, 2, col, 0.45)
	local icon = img(face, artFor(kk), { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, 64), Size = UDim2.fromOffset(92, 92), ZIndex = Z + 4 })
	local nm = text(face, { name = "Name", text = kk.name, x = 6, y = 118, w = CW - 12, h = 26, size = 19, color = C.navy, z = Z + 4 })
	fitText(nm, 19, PHONE and 18 or 12, CW - 16)
	if PHONE and K.textW(kk.name, 19) > CW - 16 then -- long names ("Keyboard Warrior") take two lines on phones instead of shrinking
		nm.TextSize = 18 nm.TextWrapped = true nm.LineHeight = 0.9 nm.Position = UDim2.fromOffset(6, 110) nm.Size = UDim2.fromOffset(CW - 12, 38)
	end
	local rw = text(face, { name = "Rarity", text = RNAME[kk.rarity], x = 6, y = PHONE and 148 or 142, w = CW - 12, h = 20, size = (PHONE and 18 or 15), color = rtext(kk.rarity), z = Z + 4 })
	local lock = img(face, IC("ui_lock"), { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2 + 36, 100), Size = UDim2.fromOffset(30, 30), ZIndex = Z + 6, Visible = false })
	local eq = frame(face, { Name = "Equipped", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, 12), Size = UDim2.fromOffset(92, 22), BackgroundColor3 = WHITE, ZIndex = Z + 7, Visible = false })
	corner(eq, 11) grad3(eq, C.goldL, C.gold, C.orange, 0)
	text(eq, { name = "T", text = "EQUIPPED", x = 0, y = -1, w = 92, h = 22, size = ((PHONE or DP.IsConsole) and 15 or 13), color = WHITE, z = Z + 8, outline = hex("B4700E"), outlineW = 1.5 })
	local shn, _, playShn = shine(face, Z + 5, 1.6, 2.4 + (i % 4) * 0.5, 25, 20, 0.6)
	local b = hit(slot, "Tap", Z + 9)
	local e = { k = kk, slot = slot, inner = inner, sc = sc, glow = glow, face = face, st = st, disc = disc, ring = ring, icon = icon, nm = nm, rw = rw, lock = lock, eq = eq,
		playShn = playShn, col = col, btn = b }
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
local SX, SY, SW, SH = GAW + 26, 92, IW - (GAW + 26) - 12, IH - 104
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
local vf = new("ViewportFrame", { Name = "RigView", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 212, 232),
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
		fallback.Visible = true
		fallback.Image = artFor(kk)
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
local countL = text(sface, { name = "Pos", text = "", x = IX, y = PHONE and 14 or (STH + 28), w = IWd, h = 30, size = 17, color = C.faint, z = Z + 3, alignX = Enum.TextXAlignment.Right })
do -- GuiLayoutNov11: on phones (667x375) these three labels drew at 9.8-10.4 px (emulator); one step bigger, still inside their boxes
	local glB = game:GetService("ReplicatedStorage"):FindFirstChild("GuiLayoutNov11")
	if glB and glB.Value == true and PHONE then badgeT.TextSize = 18 rtagT.TextSize = 18 countL.TextSize = 19 end
end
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
		e.nm.TextColor3 = o and C.navy or C.slate
		local isEq = o and equipped == e.k.name
		e.eq.Visible = isEq
		e.playShn(o and SHINY[e.k.rarity] == true)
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
