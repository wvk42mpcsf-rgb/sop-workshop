-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: StarterGui.BlessingsGUI.BlessingsView (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- v264 (lane A, Oct 15 2026, panel audit on plain white): grid cards 16 apart, chips clear of the grid, phone showcase re-laid (header row,
-- 12+ gaps; was stacked 1-3 px apart), grid clip edge lined up with the showcase.
-- BlessingsView v239 (Tab, lane A, Oct 14 2026): FULL REDESIGN of the Blessings panel per night/GUI-SYSTEM.md 6.3.
-- Same data and remotes as v18/v24 (InventoryUpdate FullKitList / KitAdded, RequestInventory, CurrentKit attribute,
-- SelectKit:FireServer(name), DP_Close via SopUI). New look: rarity FILTER CHIPS + "Found" book chip, cards with a
-- rarity chip and the kit's ability, LOCKED kits as ink silhouettes with a lock badge and "Roll to find!" (opens the
-- Roll machine), a SHOWCASE on the right (portrait on rays, CELESTIAL halo, ability + cooldown chips, EQUIPPED ribbon)
-- and the signature: slow drifting FEATHERS behind the cards (pooled, one RenderStepped only while open, fewer on phones,
-- off with ReducedMotion). Custom icons only (SOPIcons / SopUI art). ROLLBACK: ServerStorage.SOPv239_Removed.BlessingsView_v238.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local K = require(RS:WaitForChild("SopUI"))
local okCat, Catalog = pcall(function() return require(RS:WaitForChild("BlessingCatalog", 5)) end)
if not okCat then Catalog = nil end
local okKA, KitAbilities = pcall(function() return require(RS:WaitForChild("KitAbilities", 5)) end)
if not okKA or type(KitAbilities) ~= "table" then KitAbilities = {} end
local okIc, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 5)) end)
local function IC(n) if okIc and Icons and Icons.get then local ok, v = pcall(Icons.get, n) if ok and v then return v end end return "" end
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end
local ART = K.Art
local hex, WHITE, INK, NAVY = K.hex, K.WHITE, K.INK, K.NAVY
local otext, ptext, frame, corner, stroke, img, hit, new = K.otext, K.ptext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new

-- custom blessing icons (uploaded Oct 10 2026 by Tab, files/game/blessings/asset_ids.json, all Approved)
local BL_ART = {
	["Default"] = "rbxassetid://97008888044516",
	["Kangaroo"] = "rbxassetid://73990236728009",
	["Flash"] = "rbxassetid://108111471479047",
	["Tank"] = "rbxassetid://77696773306977",
	["Swimmer"] = "rbxassetid://103102187349169",
	["Hot Potato"] = "rbxassetid://75586836165427",
	["Sloth"] = "rbxassetid://91648709855906",
	["Phantom"] = "rbxassetid://102891831496924",
	["Web Shooter"] = "rbxassetid://78860406099451",
	["Keyboard Warrior"] = "rbxassetid://108163722850253",
	["Phoenix"] = "rbxassetid://81883157035746",
	["Judas"] = "rbxassetid://101033657750349",
	["Berserker"] = "rbxassetid://121230811761338",
	["Infinity"] = "rbxassetid://124327545099983",
	["Necromancer"] = "rbxassetid://103610917447037",
	["Seraph"] = "rbxassetid://102557917513927",
	["Chronos"] = "rbxassetid://104361814825420",
	["Builderman"] = "rbxassetid://74179753088028",
}
-- the legacy builder's list, same order, same words (its emoji icons are replaced by BL_ART)
local kits = {
	{name="Default", rarity="COMMON", desc="Balanced baseline. No special traits, but no weaknesses either."},
	{name="Kangaroo", rarity="COMMON", desc="Bounds across the gap to the pillar you look at and lands with a stomp that knocks everyone nearby away."},
	{name="Flash", rarity="COMMON", desc="A lightning bolt strikes and she vanishes, leaving only a black outline afterglow."},
	{name="Tank", rarity="COMMON", desc="Hold to aim a huge Belly Flop across the gap! Takes 50% less knockback."},
	{name="Swimmer", rarity="RARE", desc="Born in the deep. Survives 5 s in water, swims fast."},
	{name="Hot Potato", rarity="RARE", desc="Tick tock... pass the heat or get burned. Explosive chaos."},
	{name="Sloth", rarity="RARE", desc="Sleep 5 s, untouchable, then a giant YAWN shoves and slows everyone in front of you."},
	{name="Phantom", rarity="EPIC", desc="Phase Walk: go invisible and float across the gap, then BOO! everyone near you away."},
	{name="Web Shooter", rarity="EPIC", desc="Swings across the gaps on white webs and saves you when you fall. Swing too much and the web snaps!"},
	{name="Builderman", rarity="EPIC", desc="Hammers a bridge across the gap to the pillar you look at. Catches you with a platform when you fall."},
	{name="Keyboard Warrior", rarity="LEGENDARY", desc="Fires a giant CAPS LOCK key at the enemy you aim at. Walks on keys across thin air."},
	{name="Phoenix", rarity="LEGENDARY", desc="Dive-bombs pillars in a fireball. Fall in the water once a round: hatch from a phoenix egg and glide back as a true phoenix."},
	{name="Judas", rarity="LEGENDARY", desc="Flicks a gold 30 coin that never misses, then steps out right behind them."},
	{name="Berserker", rarity="MYTHICAL", desc="A furious brawler. Rages for 10 s: twice as fast, twice the jump, half the knockback."}, -- v509: was the pre-Oct 23 line ("grows stronger the closer to defeat"); now the BlessingCatalog text
	{name="Infinity", rarity="MYTHICAL", desc="Boundless energy that never runs out."},
	{name="Necromancer", rarity="MYTHICAL", desc="Raises skeletons that leap across the gaps to hunt your enemies."},
	{name="Seraph", rarity="CELESTIAL", desc="Angelic radiance. The rarest blessing - touched by the divine."},
	{name="Chronos", rarity="CELESTIAL", desc="Master of time itself. Bends moments to his will."},
}
-- v300: "Tab Test" (a leftover test entry, client list only: never in the server's BlessingCatalog, never rollable) removed
-- (the owner, Oct 16 2026). A save that somehow names it just has no card for it; nothing on the server reads this list.
local function artFor(k) return BL_ART[k.name] or ART.ic_blessings end
local function palFor(k) return K.RARITY[k.rarity] or "blue" end
local function rarityWord(r) return string.upper(string.sub(r, 1, 1)) .. string.lower(string.sub(r, 2)) end
local function abilityOf(k) local a = KitAbilities[k.name] return type(a) == "table" and a or nil end

local ownedKits = { Default = true }
local equipped = player:GetAttribute("CurrentKit") or "Default"
local selected = nil
local filter = "ALL"

local ctx = K.panel(gui, { W = 1004, H = 660, phoneH = 370, title = "Blessings!", icon = ART.ic_blessings, iconSize = 150, iconRot = -10,
	titleX = 146, titleSize = 82, displayOrder = 193 })
local panel = ctx.panel
local PHONE = ctx.DP.IsPhone
local DH = (PHONE and 370 or 660) - 10 -- inner design height of the white panel
local IW = 994

-- ===== signature: drifting feathers (behind everything on the white panel) =====
local featherLayer = frame(panel, { Name = "Feathers", Size = UDim2.fromOffset(IW, DH), ClipsDescendants = true, ZIndex = 2 })
local feathers = {}
local FEATHER = IC("fx_feather")
local NF = PHONE and 5 or 8
for i = 1, NF do
	local s = 18 + ((i * 7) % 17)
	local f = img(featherLayer, FEATHER, { Name = "Feather", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s, s),
		ImageColor3 = hex("B9B4E6"), ImageTransparency = 0.45 + ((i * 3) % 4) * 0.06, ZIndex = 2 })
	feathers[i] = { f = f, x0 = (i - 0.5) * IW / NF + ((i * 37) % 60) - 30, y = (i * 113) % DH, v = 12 + (i * 5) % 9,
		amp = 26 + (i * 11) % 16, w = 0.5 + (i % 3) * 0.12, ph = i * 1.7, s = s }
end
local function stepFeathers(dt, t)
	for _, F in ipairs(feathers) do
		F.y += F.v * dt
		if F.y > DH + 30 then F.y = -30 F.x0 = math.random(30, IW - 30) end
		local sway = math.sin(t * F.w + F.ph)
		F.f.Position = UDim2.fromOffset(F.x0 + sway * F.amp, F.y)
		F.f.Rotation = sway * 25
	end
end
local featherConn
local function setFeathers(on)
	if featherConn then featherConn:Disconnect() featherConn = nil end
	featherLayer.Visible = on and not K.reduced()
	if on and not K.reduced() then
		local t = 0
		featherConn = RunService.RenderStepped:Connect(function(dt) t += dt stepFeathers(math.min(dt, 0.1), t) end)
	end
end
stepFeathers(0, 0)

-- ===== top row: rarity filter chips + found counter =====
-- v301 (real client, v300 retest: with Roblox's chat hidden from the top bar, the hidden chat window still takes clicks
-- in the screen's top-left corner, about 300 x 240 px - the ALL / COMMON / RARE / EPIC chips sat there and were dead,
-- 3 sessions; v300's chat-off-while-a-panel-is-open did not stop it). The chip row is now RIGHT-aligned (it ends just
-- left of the close X, same height as before) and a little more compact (no rarity dot: an unselected chip says
-- its rarity in the rarity's colour, like the cards' own white rarity pills), so no chip is in that corner on any screen
-- (tests: v301 C, 800x600 / 1280x720 / 1366x768 / 1920x1080 / phones / tablets). Same white boxes, black outline, gradient
-- when picked.
local CHIP_H = PHONE and 36 or 40 -- v598: phones 30 -> 36 (the tabs were ~18 px tall on an iPhone SE)
local CHIP_Y = PHONE and 40 or 34 -- below the hanging title
local CHIP_PAD, CHIP_GAP = PHONE and 12 or 12, 4 -- v498 (bug 7): 18 -> 12 on PC so the words can be bigger
-- the row ends left of the panel's close X (it hangs over the top-right corner down to y ~57) and starts no further left
-- than CHIP_MINX: at the smallest panel scale we support (800x600 window, iPhone SE) that design x is right of the
-- ~300 px hidden-chat corner (+ margin). The largest text size that fits that span is used (PC 16 -> ~15, phones 16/15).
local CHIP_END = IW - 90
local CHIP_MINX = PHONE and 480 or 400
local FILTERS = { { "ALL", "lime" }, { "COMMON" }, { "RARE" }, { "EPIC" }, { "LEGENDARY" }, { "MYTHICAL" }, { "CELESTIAL" } }
local chips = {}
local refreshGrid -- forward
-- v498 (the owner 9:57 AM Oct 25 "Fix all of the bugs", bug 7: the rarity tabs were tiny, dark rarity words on the dark plate):
-- an unselected tab says its rarity in the rarity's BRIGHT colour (white for ALL, light grey for Common); bigger words.
local function chipOffColor(key, pal)
	-- v598 (overnight GUI lane, Nov 2): the menus are on the Shop's white again, so an unselected tab says its rarity in the
	-- rarity's DEEP colour (navy for ALL, slate for Common) - the bright v498 words were for the dark plate and vanished on white.
	if key == "ALL" then return NAVY end
	if key == "COMMON" then return hex("7C8299") end
	return K.cols3(pal)[3]
end
-- phones: the two long words shortened the way the Roll odds already say them (text stays >= 8.5 px on the smallest phone)
local SHORT = { LEGENDARY = "Legend", MYTHICAL = "Mythic" }
local function chipLabel(key) return key == "ALL" and "ALL" or SHORT[key] or rarityWord(key) end -- v498: short words on every screen
local chipFS, chipW, rowW
for fsz = PHONE and 17 or 20, PHONE and 15 or 13, -1 do -- v498: was 16 max
	chipFS, chipW, rowW = fsz, {}, 0
	for i, fdef in ipairs(FILTERS) do
		chipW[i] = math.ceil(K.textW(chipLabel(fdef[1]), fsz)) + CHIP_PAD
		rowW += chipW[i] + (i > 1 and CHIP_GAP or 0)
	end
	if rowW <= CHIP_END - CHIP_MINX then break end
end
local cx = CHIP_END - rowW -- right-aligned, left of the X
for i, fdef in ipairs(FILTERS) do
	local key = fdef[1]
	local pal = fdef[2] or K.RARITY[key] or "grey"
	local label = chipLabel(key)
	local w = chipW[i]
	local slot = frame(panel, { Name = "Chip_" .. key, Position = UDim2.fromOffset(cx, CHIP_Y), Size = UDim2.fromOffset(w, CHIP_H), ZIndex = 8 })
	local drop = frame(slot, { Name = "Drop", Position = UDim2.fromOffset(0, 3), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.6, ZIndex = 8 })
	corner(drop, 14)
	local face = frame(slot, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 9 })
	corner(face, 14) stroke(face, 3)
	local g = K.grad(face, pal)
	local l, set = otext(face, { name = "ChipText", text = label, x = 0, y = -1, w = w, h = CHIP_H, size = chipFS, sw = 5, sh = 2, z = 11 })
	local b = hit(slot, "Button", 14)
	if PHONE then b.Size = UDim2.new(1, 2, 1, 12) b.Position = UDim2.fromOffset(-1, -6) end -- v598: a bigger finger target than the drawn tab
	local sc = new("UIScale", { Scale = 1 }, slot)
	chips[key] = { slot = slot, face = face, g = g, pal = pal, l = l, set = set, off = chipOffColor(key, pal) }
	b.MouseButton1Down:Connect(function() K.tween(sc, 0.06, { Scale = 0.94 }) end)
	b.Activated:Connect(function()
		K.tween(sc, 0.12, { Scale = 1 }, Enum.EasingStyle.Back)
		K.sfx("Click", 0.5)
		filter = key
		refreshGrid(true)
	end)
	cx += w + CHIP_GAP
end
local function paintChips()
	for key, c in pairs(chips) do
		local on = key == filter
		c.g.Color = on and K.seq(K.cols3(c.pal), { 0, 0.55, 1 }) or K.seq({ WHITE, hex("F3F5FA"), hex("E6E9F2") }, { 0, 0.55, 1 })
		c.l.TextColor3 = on and WHITE or c.off
		local st = c.l:FindFirstChildOfClass("UIStroke") if st then st.Enabled = on end
		local dr = c.face:FindFirstChild("ChipTextDrop") if dr then dr.Visible = on end
	end
end
-- found chip (book glyph overhanging the left edge, navy number, the Shop's balance-box look)
local FW = PHONE and 214 or 236
local found = frame(ctx.pop, { Name = "FoundChip", Position = UDim2.fromOffset(IW - 104 - FW, -CHIP_H / 2 - 4), --[[ straddles the top edge, left of the X ]] Size = UDim2.fromOffset(FW, CHIP_H), BackgroundColor3 = WHITE, ZIndex = 21 })
corner(found, 14) stroke(found, 4)
K.grad(found, { "FFFFFF", "F7F8FC", "F3F5FA" })
img(found, IC("ui_book"), { Name = "BookIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(CHIP_H + 12, CHIP_H + 12), Rotation = -8, ZIndex = 23 })
local foundT = ptext(found, { name = "FoundText", text = "", x = CHIP_H, y = 0, w = FW - CHIP_H - 10, h = CHIP_H, size = PHONE and 19 or 22, z = 22 })

-- ===== the grid (left) =====
local TOPY = CHIP_Y + CHIP_H + (PHONE and 14 or 12) -- v264: phone chips no longer sit on the grid
local COLS, CW, CH, GX, GY = 4, 140, 178, 156, 194 -- v264: cards 16 apart (were 8: ~5 px on phones)
local GW = COLS * GX + 6
local gridH = DH - TOPY - 20 -- v264: the grid's clip edge lines up with the showcase bottom (was 8 off the box edge)
local grid = new("ScrollingFrame", { Name = "Grid", Position = UDim2.fromOffset(16, TOPY - 6), Size = UDim2.fromOffset(GW + 14, gridH + 12),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 9, ScrollBarImageColor3 = hex("C9CCD6"),
	CanvasSize = UDim2.fromOffset(0, math.ceil(#kits / COLS) * GY + 16), ScrollingDirection = Enum.ScrollingDirection.Y,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 4, Selectable = false, ClipsDescendants = true }, panel)
ctx.fx.clip = grid

local cards = {}
local updateDetail -- forward
local function fitSize(s, size, maxW) local w = K.textW(s, size) return w > maxW and math.floor(size * maxW / w) or size end
for i, k in ipairs(kits) do
	local c = ctx.card(grid, 6, 6, CW, CH, palFor(k), { name = "Card_" .. k.name })
	local wrap, artImg = ctx.art(c, (CW - 8) / 2, 60, 180, 0.38, 130, { 24, 12, 84, 84 }, artFor(k))
	local nmS, nmT, nmLH = fitSize(k.name, 25, CW - 20), k.name, 1
	if nmS < 18 and string.find(k.name, " ", 1, true) then -- long names (Keyboard Warrior) go on two lines instead of shrinking
		local a, b = string.match(k.name, "^(%S+)%s+(.+)$")
		nmT = a .. "\n" .. b
		nmS = math.min(fitSize(a, 20, CW - 20), fitSize(b, 20, CW - 20))
		nmLH = 0.82
	end
	otext(c.face, { name = "KitName", text = nmT, x = 0, y = 99, w = CW - 8, h = 34, size = nmS, sw = 7, sh = 3, z = 10, lineH = nmLH })
	-- rarity chip (white pill, rarity-coloured word)
	local rc = frame(c.face, { Name = "RarityChip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset((CW - 8) / 2, 134), Size = UDim2.fromOffset(CW - 30, 26), BackgroundColor3 = WHITE, ZIndex = 10 })
	corner(rc, 10) stroke(rc, 2.5)
	local rcT = ptext(rc, { name = "RarityText", text = rarityWord(k.rarity), x = 0, y = 0, w = CW - 30, h = 26, size = 16, z = 11,
		color = k.rarity == "COMMON" and hex("737A8C") or K.cols3(palFor(k))[3] })
	local dim = frame(c.face, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 9 })
	corner(dim, 18)
	local lock = img(c.face, IC("ui_lock"), { Name = "Lock", Position = UDim2.fromOffset(CW - 8 - 40, 4), Size = UDim2.fromOffset(36, 36), Rotation = 8, ZIndex = 26, Visible = false })
	local tag = frame(c.slot, { Name = "EquippedTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(122, 30),
		BackgroundColor3 = WHITE, ZIndex = 30, Visible = false })
	corner(tag, 15) stroke(tag, 4)
	K.grad(tag, "lime")
	K.gloss(tag, 30, 15, 30)
	img(tag, IC("ui_check"), { Name = "Check", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(24, 24), ZIndex = 32 })
	otext(tag, { name = "TagText", text = "Equipped", x = 22, y = -1, w = 96, h = 30, size = 17, sw = 6, sh = 2, z = 31 })
	local sel = frame(c.pop, { Name = "Selected", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8), ZIndex = 4, Visible = false })
	corner(sel, 24)
	stroke(sel, 5, K.GOLD)
	local b = hit(c.slot, "Button", 40)
	local e = { c = c, k = k, art = artImg, artDrop = wrap:FindFirstChild("Drop"), dim = dim, lock = lock, tag = tag, sel = sel, rc = rc, rcT = rcT, btn = b }
	ctx.wire(c, b, function() selected = k updateDetail() end)
	cards[i] = e
end

-- ===== the showcase (right) =====
local DX = GW + 40
local DW = IW - DX - 16
local DHt = DH - TOPY - 14
local det = ctx.card(panel, DX, TOPY, DW, DHt, "blue", { name = "Detail", hero = true })
-- v264 phones: the showcase was stacked 1-3 px apart; now a header row (portrait left, name + rarity right), then the ability
-- chips, the description and Equip!, each 12+ apart. Wide screens keep the centred stack.
local A = PHONE and { ax = 46, cy = 46, ray = 120, glow = 90, ic = 62, nameX = 88, nameY = 12, nameS = 24, rarX = 88, rarY = 48, rarW = 124, abY = 110, abH = 28,
		descY = 150, descH = 40, descS = 15, pillH = 42, pillGap = 12 }
	or { ax = (DW - 8) / 2, cy = 120, ray = 300, glow = 230, ic = 168, nameX = 6, nameY = 214, nameS = 42, rarW = 150, rarY = 264, abY = 306, abH = 40, descY = 354, descH = 88,
		descS = 20, pillH = 74, pillGap = 16 }
local dWrap, dArt = ctx.art(det, A.ax, A.cy, A.ray, 0.5, A.glow, { A.ax - A.ic / 2, A.cy - A.ic / 2, A.ic, A.ic }, ART.ic_blessings, { raySpeed = 7 })
-- CELESTIAL halo: a ring above the portrait that bobs
local halo = img(det.face, IC("fx_ring"), { Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(A.ax, A.cy - A.ic / 2 - 4),
	Size = UDim2.fromOffset(A.ic * 0.75, A.ic * 0.24), ImageColor3 = hex("FFF1A8"), ImageTransparency = 0.15, ScaleType = Enum.ScaleType.Stretch, ZIndex = 8, Visible = false })
-- EQUIPPED ribbon across the top-left corner of the showcase
-- v264 phones: the ribbon sits across the bottom of the portrait (top-left it covered the art and the name), narrower so it clears the rarity pill
local RBW = PHONE and 94 or 160
local ribbon = frame(det.slot, { Name = "EquippedRibbon", Position = UDim2.fromOffset(PHONE and -8 or -10, PHONE and 74 or 16), Size = UDim2.fromOffset(RBW, PHONE and 24 or 38), BackgroundColor3 = WHITE, Rotation = -6, ZIndex = 30, Visible = false })
corner(ribbon, 10) stroke(ribbon, 4)
K.grad(ribbon, "lime")
img(ribbon, IC("ui_check"), { Name = "Check", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(PHONE and 18 or 30, PHONE and 18 or 30), ZIndex = 32 })
otext(ribbon, { name = "RibbonText", text = "EQUIPPED", x = PHONE and 22 or 32, y = -1, w = RBW - (PHONE and 26 or 36), h = PHONE and 24 or 38, size = PHONE and 13 or 20, sw = 6, sh = 2, z = 31 })
local DNW = PHONE and (DW - 8 - A.nameX - 10) or (DW - 20)
local dNameL, setDName, dNameD = otext(det.face, { name = "DetailName", text = "", x = A.nameX, y = A.nameY, w = DNW, h = A.nameS + 8, size = A.nameS, sw = PHONE and 10 or 12, sh = 4, z = 10,
	alignX = PHONE and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center })
local rarF = frame(det.face, { Name = "RarityPill", AnchorPoint = Vector2.new(PHONE and 0 or 0.5, 0), Position = UDim2.fromOffset(PHONE and A.rarX or (DW - 8) / 2, A.rarY), Size = UDim2.fromOffset(A.rarW, PHONE and 26 or 34),
	BackgroundColor3 = WHITE, ZIndex = 10 })
corner(rarF, 17) stroke(rarF, 4)
local rarG = K.grad(rarF, "grey")
local _, setRar = otext(rarF, { name = "RarityText", text = "", x = 0, y = -1, w = A.rarW, h = PHONE and 26 or 34, size = PHONE and 16 or 21, sw = 6, sh = 2, z = 11 })
-- ability chip + cooldown chip (ink-glass chips on the colour card)
local abW = DW - 8 - 36
local cdW = PHONE and 74 or 96
local abChip = frame(det.face, { Name = "AbilityChip", Position = UDim2.fromOffset(18, A.abY), Size = UDim2.fromOffset(abW - cdW - 8, A.abH), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, ZIndex = 10 }) -- gui2b Nov 2: Shop white glass (was dark ink glass)
corner(abChip, 14) stroke(abChip, 3)
img(abChip, IC("act_blessing"), { Name = "AbilityIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(A.abH - 4, A.abH - 4), ZIndex = 11 })
local abL, setAb = otext(abChip, { name = "AbilityText", text = "", x = A.abH, y = -1, w = abW - cdW - 8 - A.abH - 6, h = A.abH, size = PHONE and 15 or 19, sw = 4, sh = 0, z = 11, alignX = Enum.TextXAlignment.Left })
-- v427 (fix pass; sweep #4): a long ability name ("Temporal Stasis") was cut to "Temporal Stasi" on phones: shrink it to fit
local AB_FS, AB_W = PHONE and 15 or 19, abW - cdW - 8 - A.abH - 6 - 4
local function setAbFit(t) setAb(t) abL.TextSize = fitSize(t, AB_FS, AB_W) end
local cdChip = frame(det.face, { Name = "CooldownChip", Position = UDim2.fromOffset(18 + abW - cdW, A.abY), Size = UDim2.fromOffset(cdW, A.abH), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, ZIndex = 10 }) -- gui2b Nov 2: Shop white glass (was dark ink glass)
corner(cdChip, 14) stroke(cdChip, 3)
img(cdChip, IC("hud_timer"), { Name = "TimerIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(A.abH - 6, A.abH - 6), ZIndex = 11 })
local _, setCd = otext(cdChip, { name = "CooldownText", text = "", x = A.abH - 4, y = -1, w = cdW - A.abH, h = A.abH, size = PHONE and 15 or 19, sw = 4, sh = 0, z = 11 })
local _, setDesc = otext(det.face, { name = "Desc", text = "", x = 16, y = A.descY, w = DW - 40, h = A.descH, size = A.descS, sw = 5, sh = 2, z = 10,
	wrap = true, lineH = 1.05 })
local equip = ctx.pill(det.face, 18, DHt - 8 - A.pillH - A.pillGap, DW - 8 - 36, A.pillH, "Equip!", { pal = "lime", size = PHONE and 25 or 32, name = "Equip", noCascade = true, z = 12 })
local haloTw
local function owned(k) return ownedKits[k.name] == true end
function updateDetail()
	local k = selected or kits[1]
	local o = owned(k)
	ctx.setPal(det, palFor(k))
	dArt.Image = artFor(k)
	local drop = dWrap:FindFirstChild("Drop") if drop then drop.Image = artFor(k) drop.Visible = o end
	dArt.ImageColor3 = o and WHITE or INK
	setDName(k.name .. "!", k.rarity == "CELESTIAL" and K.GOLD or WHITE)
	if PHONE then local s = fitSize(k.name .. "!", A.nameS, DNW - 6) dNameL.TextSize = s if dNameD then dNameD.TextSize = s end end
	setRar(rarityWord(k.rarity))
	rarG.Color = K.seq(K.cols3(palFor(k)), { 0, 0.55, 1 })
	local ab = abilityOf(k)
	abChip.Visible = ab ~= nil and ab.name ~= nil
	cdChip.Visible = ab ~= nil and tonumber(ab.cooldown) ~= nil
	if ab then setAbFit(tostring(ab.name or "")) setCd(tostring(ab.cooldown or "") .. "s") end
	-- SOP v342: the Seraph's Q is the Flight toggle (no time limit), not the 15 s Glide - say so on keyboards. Phones keep
	-- "Glide 15s": their BLESSING button still fires the Glide (flight there is a double-tap of jump).
	if k.name == "Seraph" and game:GetService("UserInputService").KeyboardEnabled then setAbFit("Flight (Q)") cdChip.Visible = false end
	setDesc(k.desc)
	halo.Visible = k.rarity == "CELESTIAL"
	if haloTw then haloTw:Cancel() haloTw = nil end
	if halo.Visible and not K.reduced() then
		halo.Position = UDim2.fromOffset(A.ax, A.cy - A.ic / 2 - 4)
		haloTw = K.tween(halo, 1.1, { Position = UDim2.fromOffset(A.ax, A.cy - A.ic / 2 - 10) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	end
	ribbon.Visible = o and equipped == k.name
	if not o then
		if k.name == "Chronos" then ctx.setPal(equip, "purple") equip.set("Battle Pass!")
		else ctx.setPal(equip, "gold") equip.set("Roll to find!") end
	elseif equipped == k.name then
		ctx.setPal(equip, "grey")
		equip.set("Equipped")
	else
		ctx.setPal(equip, "lime")
		equip.set("Equip!")
	end
	for _, e in ipairs(cards) do e.sel.Visible = (e.k == k) end
end
local function visibleKits()
	local list = {}
	for _, e in ipairs(cards) do if filter == "ALL" or e.k.rarity == filter then table.insert(list, e) end end
	return list
end
function refreshGrid(cascade)
	paintChips()
	local list = visibleKits()
	local shown = {}
	for n, e in ipairs(list) do
		shown[e] = true
		local col, row = (n - 1) % COLS, math.floor((n - 1) / COLS)
		e.c.slot.Position = UDim2.fromOffset(6 + col * GX, 6 + row * GY)
		e.c.slot.Visible = true
		if cascade and not K.reduced() then
			e.c.inScale.Scale = 0.86
			task.delay((n - 1) * 0.025, function() K.tween(e.c.inScale, 0.12, { Scale = 1 }, Enum.EasingStyle.Back) end)
		end
	end
	for _, e in ipairs(cards) do if not shown[e] then e.c.slot.Visible = false end end
	grid.CanvasSize = UDim2.fromOffset(0, math.max(1, math.ceil(#list / COLS)) * GY + 16)
	grid.CanvasPosition = Vector2.new(0, 0)
end
local function refresh()
	for _, e in ipairs(cards) do
		local o = owned(e.k)
		e.dim.BackgroundTransparency = o and 1 or 0.62
		e.art.ImageColor3 = o and WHITE or INK
		e.art.ImageTransparency = o and 0 or 0.12
		if e.artDrop then e.artDrop.Visible = o end
		e.lock.Visible = not o
		e.rcT.Text = o and rarityWord(e.k.rarity) or "Roll to find!"
		local isEq = o and equipped == e.k.name
		e.tag.Visible = isEq
		e.rc.Visible = not isEq
	end
	local n = 0
	for _, e in ipairs(cards) do if owned(e.k) and e.k.name ~= "Tab Test" then n += 1 end end
	-- v24 rule: the same source and count as the Index (BlessingCatalog.percentOwned over the 17 rollable blessings)
	local f, total = n, 0
	if Catalog and Catalog.percentOwned then f, total = Catalog.percentOwned(ownedKits) end
	foundT.Text = "Found " .. f .. "/" .. total
	updateDetail()
end

local function openRoll()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local roll = pg and pg:FindFirstChild("RollUI")
	gui.Enabled = false
	if roll then task.delay(0.12, function() roll.Enabled = true end) end
end
equip.btn.Activated:Connect(function()
	local k = selected or kits[1]
	if not owned(k) then
		if k.name == "Chronos" then ctx.toast("Unlock Chronos in the Battle Pass!", NAVY) return end
		openRoll()
		return
	end
	if equipped == k.name then return end
	-- v276: the server refuses kit changes while you are in a round (KitHandler v43). InRound is already on during the
	-- pre-round countdown while this panel can still be open, so say so instead of a false "equipped!" (same as Battle Pass v236).
	if player:GetAttribute("InRound") == true then ctx.toast("Equip " .. k.name .. " in the lobby!", hex("E8A317")) return end
	local ev = RS:FindFirstChild("SelectKit")
	if ev then ev:FireServer(k.name) K.sfx("Equip", 0.6) end
	equipped = k.name
	refresh()
	ctx.toast(k.name .. " equipped!", hex("1FAA50"))
end)

local invEvent = RS:WaitForChild("InventoryUpdate", 5)
if invEvent then
	invEvent.OnClientEvent:Connect(function(action, data)
		if action == "FullKitList" then
			ownedKits = { Default = true }
			for kitName in pairs(data) do ownedKits[kitName] = true end
			refresh()
		elseif action == "KitAdded" then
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
gui:GetPropertyChangedSignal("Enabled"):Connect(function() setFeathers(gui.Enabled) end)
ctx.opts.onOpen = function()
	filter = "ALL"
	refreshGrid(false)
	for i, k in ipairs(kits) do
		if k.name == equipped then
			selected = k
			grid.CanvasPosition = Vector2.new(0, math.max(0, math.floor((i - 1) / COLS) * GY - (PHONE and 0 or GY)))
		end
	end
	refresh()
end
selected = nil
refreshGrid(false)
refresh()
ctx.ready()


