-- IndexView v6 (Gritz, Oct 31 2026): the Index rebuilt in the Shop's look on ReplicatedStorage.SopUI.
-- Layout (top to bottom): "N/17" found chip, "Your Profile!" header, hero card (headshot + Battle Pass level badge,
-- display name, XP bar, gold "Equipped!" card), 4 stat chips, Blessings! / Rewards! tabs, rarity filters + blessing grid,
-- quest reward cards (v7, IndexQuests tracks). Background: white panel with a wide, very faint drifting star pattern (off with ReducedMotion).
-- Data and hooks unchanged from v2: InventoryUpdate FullKitList / KitAdded, RequestInventory:FireServer(), leaderstats +
-- stat attributes, KitUseCount_<name>, CurrentKit, BattlePassData level math, ClaimIndexMilestone (FireServer(i),
-- "Milestones" / "Granted"), PlayerCard.OpenPlayerCard, DP_Close / console B via SopUI. No DataStore code.
-- ROLLBACK: delete this LocalScript and put the previous IndexView (v2, assistant Oct 14) back from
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
-- LAG PASS 2 (assistant, Nov 10 2026, the owner: "SUPER SUPER laggy ... minimize unnecessary stuff ... looks the same visually yet takes up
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
do
	local mw = RW - SBW - 10
	for i, t in ipairs(Q.Tracks) do
		local c = ctx.card(rewards, 4, 4 + (i - 1) * (QH + QG), mw, QH, t.pal, { name = "Quest_" .. t.id, radius = 18, z = 6 })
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
	rewards.CanvasSize = UDim2.fromOffset(0, 4 + #Q.Tracks * (QH + QG) + 8)
end


-- ===== Items view (v598, assistant overnight GUI lane, Nov 2 2026): every round item, read LIVE from ReplicatedStorage.ItemSystem.ItemDefs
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
	local s = sw:GetAttribute("Tools") -- normally there at join; if not yet, every item shows and the list rebuilds when it lands
	if type(s) ~= "string" or s == "" then return nil end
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
	-- Nov 10 (assistant, the owner "Bet do all 3"): only the items you can actually get. The server script SOPLiveItemsIndex puts the names of
	-- the Tools in ServerStorage.Items (the round pool) on ReplicatedStorage.IndexLiveItemsOnly as the attribute "Tools"; shelved items
	-- drop out and come back by themselves when un-shelved. SWITCH: IndexLiveItemsOnly false (or no "Tools" yet) = every defined item.
	local live = liveItemSet()
	-- roster: Defs.Order first, then any other defined item (sorted) so nothing new is ever missed
	local list, seen = {}, {}
	local function add(id)
		local def = Defs.Items[id]
		if seen[id] or type(def) ~= "table" or not def.tool or def.hidden or def.removed then return end
		if live and not live[def.tool] then return end
		seen[id] = true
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
	for i, e in ipairs(list) do e.c.slot.Position = UDim2.fromOffset(4, 4 + (i - 1) * (QH + QG)) end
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
local function refresh() refreshGrid() refreshMiles() end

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
