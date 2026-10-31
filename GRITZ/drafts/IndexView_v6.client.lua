-- IndexView v6 (Gritz, Oct 31 2026): the Index rebuilt in the Shop's look on ReplicatedStorage.SopUI.
-- Layout (top to bottom): "N/17" found chip, "Your Profile!" header, hero card (headshot + Battle Pass level badge,
-- display name, XP bar, gold "Equipped!" card), 4 stat chips, Blessings! / Rewards! tabs, rarity filters + blessing grid,
-- collector reward cards. Background: plain white panel with a few faint drifting stars (off with ReducedMotion).
-- Data and hooks unchanged from v2: InventoryUpdate FullKitList / KitAdded, RequestInventory:FireServer(), leaderstats +
-- stat attributes, KitUseCount_<name>, CurrentKit, BattlePassData level math, ClaimIndexMilestone (FireServer(i),
-- "Milestones" / "Granted"), PlayerCard.OpenPlayerCard, DP_Close / console B via SopUI. No DataStore code.
-- ROLLBACK: delete this LocalScript and put the previous IndexView (v2, Tab Oct 14) back from
-- ServerStorage.SOPvNNN_Removed.IndexView_vNNN (source also in GRITZ/scripts/StarterGui/IndexGUI/IndexView.client.lua).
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
gui.Enabled = false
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
local W = PHONE and 980 or 1080
local H0 = PHONE and 392 or 680
local ctx = K.panel(gui, { W = W, H = H0, phoneH = H0, title = "Index!", icon = ART.ic_index, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 82, displayOrder = 193 })
local H = ctx.fillHeight(H0, PHONE and 440 or 780)
local panel, pop, fx = ctx.panel, ctx.pop, ctx.fx
local IW, IH = W - 10, H - 10

-- ===== background: 5 faint drifting stars + 2 static ones, clipped to the panel =====
local starLayer = frame(panel, { Name = "Stars", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 2 })
local STARS = {
	{ x = 0.10, y = 0.62, s = 54, vx = 11, vy = -4, vr = 9 },
	{ x = 0.36, y = 0.90, s = 40, vx = -8, vy = -6, vr = -12 },
	{ x = 0.58, y = 0.22, s = 62, vx = 9, vy = 5, vr = 7 },
	{ x = 0.80, y = 0.70, s = 46, vx = -10, vy = 3, vr = 11 },
	{ x = 0.94, y = 0.42, s = 36, vx = 7, vy = 8, vr = -8 },
}
local STATIC_STARS = { { x = 0.03, y = 0.96, s = 44, r = 14 }, { x = 0.50, y = 0.98, s = 38, r = -18 } }
local drifters = {}
for i, d in ipairs(STARS) do
	local im = img(starLayer, ART.ic_star, { Name = "Star" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(d.s, d.s),
		Position = UDim2.fromOffset(d.x * IW, d.y * IH), ImageTransparency = 0.85, ZIndex = 2 })
	table.insert(drifters, { im = im, d = d, x = d.x * IW, y = d.y * IH, rot = 0 })
end
for i, d in ipairs(STATIC_STARS) do
	img(starLayer, ART.ic_star, { Name = "StillStar" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(d.s, d.s),
		Position = UDim2.fromOffset(d.x * IW, d.y * IH), Rotation = d.r, ImageTransparency = 0.85, ZIndex = 2 })
end
local starConn = nil
local function stopStars()
	if starConn then starConn:Disconnect() starConn = nil end
end
local function stepStars(dt)
	for _, s in ipairs(drifters) do
		local d = s.d
		s.x += d.vx * dt
		s.y += d.vy * dt
		s.rot = (s.rot + d.vr * dt) % 360
		if s.x > IW + d.s then s.x = -d.s elseif s.x < -d.s then s.x = IW + d.s end
		if s.y > IH + d.s then s.y = -d.s elseif s.y < -d.s then s.y = IH + d.s end
		s.im.Position = UDim2.fromOffset(s.x, s.y)
		s.im.Rotation = s.rot
	end
end
local function startStars()
	stopStars()
	if K.reduced() or not gui.Enabled then return end
	starConn = RunService.Heartbeat:Connect(stepStars)
end

-- ===== top-right found chip ("N/17") =====
local FCW, FCH = 156, 56
local foundBox = whiteChip(pop, W - 75 - 14 - FCW, -24, FCW, FCH, 14, 22, "FoundChip")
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
local HEAD_Y = 22
local HERO_Y = HEAD_Y + 54
local HERO_H = 150
local STAT_Y = HERO_Y + HERO_H + (PHONE and 8 or 12)
local STAT_H = PHONE and 52 or 66
local TAB_Y = PHONE and 62 or (STAT_Y + STAT_H + 12)
local TAB_H = PHONE and 44 or 52
local PILL_Y = TAB_Y + TAB_H + (PHONE and 6 or 8)
local PILL_H = PHONE and 34 or 40
local GRID_Y = PILL_Y + PILL_H + (PHONE and 6 or 8)
local BOTTOM = PHONE and 10 or 14
local GRID_H = IH - GRID_Y - BOTTOM

-- ===== profile header + hero card =====
ctx.header(panel, LX, HEAD_Y, LW, "Your Profile!", ART.ic_star)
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
local LB = PHONE and 34 or 46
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
	size = PHONE and 16 or 22, sw = 6, sh = 2, z = 10, alignX = Enum.TextXAlignment.Left })
local xpBar = ctx.bar(hero.face, NX, PHONE and 58 or 96, NW, PHONE and 24 or 34, { name = "XPBar", pal = "gold", z = 10, size = PHONE and 14 or 20 })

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
		otext(mc.face, { name = "EqTitle", text = "Equipped!", x = tx, y = 0, w = eqW, h = mfh, size = fitSize("Equipped!", 16, eqW), sw = 5, sh = 2, z = 10,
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
}
local statVal = {}
do
	local cols = PHONE and 2 or 4
	local gap = PHONE and 8 or 12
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
		ptext(box, { name = "StatTitle", text = s.t, x = tx, y = PHONE and 3 or 5, w = bw - tx - 6, h = PHONE and 16 or 20, size = PHONE and 14 or 17,
			color = GREY, alignX = Enum.TextXAlignment.Left, z = 9 })
		statVal[s.k] = ptext(box, { name = "StatValue", text = "0", x = tx, y = PHONE and 19 or 24, w = bw - tx - 6, h = PHONE and 24 or (bh - 28),
			size = PHONE and 21 or 28, color = NAVY, alignX = Enum.TextXAlignment.Left, z = 9 })
	end
end

-- ===== tabs =====
local TW = PHONE and 190 or 230
local tabB = ctx.pill(panel, RX, TAB_Y, TW, TAB_H, "Blessings!", { pal = "green", size = PHONE and 20 or 24, name = "TabBlessings" })
local tabR = ctx.pill(panel, RX + TW + (PHONE and 8 or 12), TAB_Y, TW, TAB_H, "Rewards!", { pal = "grey", size = PHONE and 20 or 24, name = "TabRewards" })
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
	local pw = math.floor((RW - (#FILTERS - 1) * pg) / #FILTERS)
	for i, f in ipairs(FILTERS) do
		local p = ctx.pill(blessView, RX + (i - 1) * (pw + pg), PILL_Y, pw, PILL_H, f.t, { pal = "grey", name = "Filter_" .. f.t, noCascade = true,
			size = fitSize(f.t, PHONE and 16 or 20, pw - 18), sw = PHONE and 5 or 6 })
		pills[i] = { p = p, f = f }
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
	local ucT = ptext(ucBox, { name = "UseText", text = "x0", x = 0, y = 0, w = ucW - 4, h = chipH - 4, size = PHONE and 15 or 16, color = NAVY, z = 14 })
	local hint, _, hintSh = otext(c.face, { name = "FindHint", text = "Roll to find!", x = 4, y = fh - chipH - 8, w = fw - 8, h = chipH,
		size = fitSize("Roll to find!", PHONE and 15 or 17, fw - 12), sw = 5, sh = 2, z = 12 })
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
			local gl, gset, gsh = otext(hdr, { name = "GroupText", text = "", x = 2, y = 0, w = math.floor(GW * 0.6), h = GH, size = GROUP_BASE, sw = 7, sh = 2, z = 7,
				alignX = Enum.TextXAlignment.Left, color = Catalog.color(r) })
			local chance = ptext(hdr, { name = "GroupChance", text = "Roll chance " .. (CHANCE[r] or "?"), x = 0, y = 0, w = 220, h = GH,
				size = PHONE and 14 or 17, color = GREY, alignX = Enum.TextXAlignment.Left, z = 7 })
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

-- ===== Rewards view: one card per milestone =====
local REW_H = IH - PILL_Y - BOTTOM
local rewards = new("ScrollingFrame", { Name = "Rewards", Position = UDim2.fromOffset(RX, PILL_Y), Size = UDim2.fromOffset(RW, REW_H), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = SBW, ScrollBarImageColor3 = hex("C9CCD6"), CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ClipsDescendants = true, ZIndex = 5, Selectable = false, Visible = false }, panel)
local miles = {}
local function claimMile(i)
	local e = miles[i]
	if not e or e.state == "claimed" then return end
	if e.state ~= "ready" then ctx.toast("Find " .. e.def.count .. " blessings to claim this!", NAVY) return end
	local remote = RS:FindFirstChild("ClaimIndexMilestone")
	if remote then remote:FireServer(i) end
end
do
	local mw = RW - SBW - 10
	local mh = PHONE and 78 or 96
	local mg = PHONE and 8 or 12
	for i, m in ipairs(Catalog.Milestones) do
		local c = ctx.card(rewards, 4, 4 + (i - 1) * (mh + mg), mw, mh, "grey", { name = "Mile" .. i, radius = 16, z = 6 })
		local fw, fh = mw - 8, mh - 8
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
	rewards.CanvasSize = UDim2.fromOffset(0, 4 + #Catalog.Milestones * (mh + mg) + 8)
end

local function setTab(t)
	ctx.setPal(tabB, t == "B" and "green" or "grey")
	ctx.setPal(tabR, t == "R" and "green" or "grey")
	blessView.Visible = t == "B"
	rewards.Visible = t == "R"
end
tabB.btn.Activated:Connect(function() setTab("B") end)
tabR.btn.Activated:Connect(function() setTab("R") end)

-- ===== data (same as v2) =====
local ownedKits = { Default = true }
local claimed = {}
local function ownedCount()
	local n = Catalog.percentOwned(ownedKits)
	return n
end
local function refreshMiles()
	local n = ownedCount()
	local ready = 0
	for i, e in ipairs(miles) do
		local m = e.def
		e.bar.set(math.min(n, m.count) / m.count, math.min(n, m.count) .. "/" .. m.count)
		if claimed[tostring(i)] == true then
			ctx.setPal(e.c, "dark") ctx.setPal(e.p, "grey") e.p.set("CLAIMED") e.state = "claimed"
		elseif n >= m.count then
			ctx.setPal(e.c, "gold") ctx.setPal(e.p, "lime") e.p.set("CLAIM!") e.state = "ready" ready += 1
		else
			ctx.setPal(e.c, "purple") ctx.setPal(e.p, "grey") e.p.set("LOCKED") e.state = "locked"
		end
	end
	tabBadge.Visible = ready > 0
	setTabBadge(tostring(ready))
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
		g.chance.Position = UDim2.fromOffset(2 + K.textW(txt, GROUP_BASE) + 14, 0)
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
	statVal.played.Text = string.format("%dh %dm", math.floor(gt / 3600), math.floor((gt % 3600) / 60))
	local kit = tostring(player:GetAttribute("CurrentKit") or "Default")
	setFit(eq.l, eq.sh, eq.set, kit, eq.base, eq.nameW)
	local a = BL_ART[kit] or ART.ic_blessings
	eq.art.Image = a
	if eq.artS then eq.artS.Image = a end
end
local function refresh() refreshGrid() refreshMiles() end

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
local mileEvent = RS:WaitForChild("ClaimIndexMilestone", 5)
if mileEvent then
	mileEvent.OnClientEvent:Connect(function(action, a, b)
		if action == "Milestones" then
			claimed = a or {}
			refreshMiles()
		elseif action == "Granted" then
			claimed[tostring(a)] = true
			K.sfx("Claim", 0.6)
			ctx.toast("Claimed " .. tostring(b) .. "!", hex("1FAA50"))
			refreshMiles()
		end
	end)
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
ctx.ready()
