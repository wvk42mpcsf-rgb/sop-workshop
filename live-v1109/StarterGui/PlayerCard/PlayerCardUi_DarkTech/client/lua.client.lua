-- PlayerCard v235 (assistant, lane A, Oct 14 2026): the player profile as a holographic TRADING CARD in the Shop's family
-- (replaces the imported third-party "Dark Tech" card and its 9 emoji). Built on ReplicatedStorage.SopUI.
-- Card colour = the rarity of your equipped blessing; art window = your avatar on that rarity's rays with the blessing's
-- portrait chip; level shield (battle pass tier, same curve as the pass); name plate; stats with the game's own icons.
-- Signature: a pastel holo-foil sheen sweeps across every 4 s and the card tilts toward the mouse / your finger (+-6 deg).
-- Opens like before: the "OpenPlayerCard" BindableEvent in this ScreenGui, or a GuiButton named PlayerCardButton. Esc / X / B close.
-- Same data as before: leaderstats Wins, attributes Eliminations, Deaths, RoundsPlayed, TotalRolls, GameTime, BattlePassXP, CurrentKit.
-- ROLLBACK: the old script is ServerStorage.SOPv235_Removed.PlayerCardUi_DarkTech.client.lua_v234 (copy its Source back).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local okBP, BP = pcall(function() return require(RS:WaitForChild("BattlePassData", 10)) end)
local okI, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 10)) end)
local okBC, BC = pcall(function() return require(RS:WaitForChild("BlessingCatalog", 5)) end)
local function ic(n) if okI and Icons then return Icons.get(n) end return "" end
local plr = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
for _, c in ipairs(gui:GetChildren()) do
	if c:IsA("GuiObject") and c.Name ~= "PlayerCardButton" then c:Destroy() end
end
-- LAG PASS 3 (assistant, Nov 10 2026, the owner: "SUPER SUPER laggy ... change stuff visually so it looks the same visually yet takes up
-- less lag"): this panel used to build all of its objects the moment a player joined, for a panel most players open later or never.
-- Now it is built the first time it is opened (whatever opens it sets Enabled, as before), then opens exactly as before (ctx.ready()
-- runs the normal open; a controller's selection lands inside it). What it did at join for the rest of the game still runs at join
-- (the "OpenPlayerCard" bridge and the open button).
-- SWITCH: ReplicatedStorage.SOPLazyMenus (BoolValue, default true). false = built at join as before.
local lazyOpen = false
do
	local f = RS:FindFirstChild("SOPLazyMenus")
	if f and f:IsA("BoolValue") and f.Value == true then
		gui.Enabled = false -- (as before: closed until something opens it)
		-- built, a panel is never switched off by another open panel (PanelHud); the same holds before it is built
		pcall(function() gui:SetAttribute("PanelHudKeep", true) end)
		-- the "OpenPlayerCard" bridge (Index's profile ring) and the legacy button open it before it is built, with the same click
		local function preOpen() if gui.Enabled then return end K.sfx("Click", 0.5) gui.Enabled = true end
		local bridge0 = gui:FindFirstChild("OpenPlayerCard")
		if not bridge0 then bridge0 = Instance.new("BindableEvent") bridge0.Name = "OpenPlayerCard" bridge0.Parent = gui end
		local preConns = { bridge0.Event:Connect(preOpen) }
		task.defer(function()
			local pgx = plr:WaitForChild("PlayerGui")
			local b = pgx:FindFirstChild("PlayerCardButton", true)
			if b and b:IsA("GuiButton") and not lazyOpen then table.insert(preConns, b.Activated:Connect(preOpen)) end
		end)
		local sig = gui:GetPropertyChangedSignal("Enabled")
		while not gui.Enabled do
			sig:Wait()
			if not gui.Enabled then task.wait() end -- (a test emulator whose Wait returns at once still yields here)
		end
		for _, c in ipairs(preConns) do c:Disconnect() end
		lazyOpen = true
	end
end
gui.Enabled = false -- (lazy: closed while it builds; it opens the normal way at the end of this script)
local ART = K.Art
local hex, WHITE, INK, NAVY = K.hex, K.WHITE, K.INK, K.NAVY
local otext, ptext, frame, corner, stroke, img, hit, new, tween = K.otext, K.ptext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new, K.tween

local PORTRAIT = {
	Kangaroo = "rbxassetid://105227867047922", Flash = "rbxassetid://97114264630066",
	Tank = "rbxassetid://138243221736016", Swimmer = "rbxassetid://97772569775814", ["Hot Potato"] = "rbxassetid://88392394927831",
	Sloth = "rbxassetid://87577031608451", Phantom = "rbxassetid://91381023193869", ["Web Shooter"] = "rbxassetid://71891550094851",
	["Keyboard Warrior"] = "rbxassetid://72461600563111", Phoenix = "rbxassetid://79409599997087", Judas = "rbxassetid://135712896651908",
	Berserker = "rbxassetid://85770690157443", Infinity = "rbxassetid://111298084331375", Necromancer = "rbxassetid://93440338143132",
	Seraph = "rbxassetid://73056765683371", Chronos = "rbxassetid://115864487614744", Builderman = "rbxassetid://80337170892137",
}
local function rarityOf(kit)
	if okBC and BC and BC.List then for _, k in ipairs(BC.List) do if k.name == kit then return k.rarity end end end
	return "COMMON"
end

local PHONE = DP.IsPhone == true
-- Nov 10 GUI part 2: the white look of the other panels (SOPWhiteKit shell header "Profile" + navy round X, SOPWhiteSkin
-- soft card colours and navy text without the ink outline) and bigger phone text (stat labels were 7.9 px on an iPhone SE).
local HH = PHONE and 70 or 96
local W, H = 520, 660 + HH - 16
if PHONE then W, H = 880, 380 + HH - 12 end
local WK = require(RS:WaitForChild("SOPWhiteKit"))
local WS = require(RS:WaitForChild("SOPWhiteSkin"))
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
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "", OV = { L = 20, R = 20, T = 24, B = 16 }, displayOrder = 195 })
WS.wrap(ctx)
local panel = ctx.panel
local fx = ctx.fx
local shell = WK.shell(ctx, { title = "Profile", sub = PHONE and "Your stats and blessing." or "Your stats, level and blessing.", icon = ART.ic_profile,
	accent = WK.C.sky, headerH = HH, seed = 17, subW = PHONE and 520 or 300 })

-- ===== the trading card =====
local CX, CY, CWd, CHt = 20, HH + 14, W - 50, H - HH - 34
if PHONE then CX, CY, CWd, CHt = 14, HH + 10, W - 38, H - HH - 30 end
local card = ctx.card(panel, CX, CY, CWd, CHt, "grey", { name = "TradingCard", hero = true, radius = 26 })
local face = card.face
local FW, FH = CWd - 8, CHt - 8
card.hov = face.Parent -- SopUI card: slot > In > Hov > Face; the tilt rotates Hov (shadow + ring follow)

-- art window
local AX, AY, AW, AH = 14, 14, FW - 28, PHONE and FH - 28 or 280
if PHONE then AW = 300 end
local art = frame(face, { Name = "ArtWindow", Position = UDim2.fromOffset(AX, AY), Size = UDim2.fromOffset(AW, AH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 6 })
corner(art, 20) stroke(art, 4)
local artGrad = K.grad(art, "grey")
local rays = img(art, ART.rays_card, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(AW * 1.6, AW * 1.6),
	ImageTransparency = 0.55, ScaleType = Enum.ScaleType.Stretch, ZIndex = 6 })
fx:spin(rays, card.g, 7, 0)
local glow = img(art, ART.fx_softglow, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromOffset(AH * 1.1, AH * 1.1),
	ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.15, ZIndex = 7 })
local AV = math.min(AW, AH) * (PHONE and 0.82 or 0.86)
local avatarWrap = frame(art, { Name = "AvatarWrap", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(AV, AV), ZIndex = 8 })
local avatarBase = avatarWrap.Position
local avatar = img(avatarWrap, "", { Name = "Avatar", Size = UDim2.fromScale(1, 1), ZIndex = 8 })
task.spawn(function()
	local ok, url = pcall(function() return Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.AvatarBust, Enum.ThumbnailSize.Size420x420) end)
	if ok and url then avatar.Image = url end
end)
-- blessing chip (portrait) bottom-right of the art window
local BCS = PHONE and 84 or 96
local bchip = frame(art, { Name = "BlessingChip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -10), Size = UDim2.fromOffset(BCS, BCS), BackgroundColor3 = WHITE, ZIndex = 12 })
corner(bchip, BCS / 2)
local bchipStroke = stroke(bchip, 4)
local bchipGrad = K.grad(bchip, "grey")
local bportrait = img(bchip, "", { Name = "Portrait", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.92), ZIndex = 13 })
-- level shield top-left
local LB = PHONE and 78 or 88
local lvWrap = K.shadowedImg(art, ic("bp_tier_badge"), 8, 8, LB, LB, 14, 3, 0.55, "LevelBadge")
local _, setLv = otext(lvWrap, { name = "LevelNum", text = "1", x = 0, y = -LB * 0.08, w = LB, h = LB, size = math.floor(LB * 0.42), sw = 8, sh = 3, z = 16 })
otext(lvWrap, { name = "LevelTag", text = "LEVEL", x = 0, y = LB * 0.62, w = LB, h = 18, size = PHONE and 17 or 13, sw = 4, sh = 1, z = 16 })

-- right / lower side
local RX, RY, RW
if PHONE then RX, RY, RW = AX + AW + 14, 14, FW - (AX + AW + 14) - 14 else RX, RY, RW = 14, AY + AH + 10, FW - 28 end
local plate = frame(face, { Name = "NamePlate", Position = UDim2.fromOffset(RX, RY), Size = UDim2.fromOffset(RW, 54), BackgroundColor3 = WHITE, ZIndex = 8 })
corner(plate, 20) stroke(plate, 4)
K.gloss(plate, 54, 20, 8)
local nameL, setName = otext(plate, { name = "PlayerName", text = plr.DisplayName or plr.Name, x = 0, y = -2, w = RW, h = 54, size = 30, sw = 8, sh = 3, z = 10 })
do
	local w = K.textW(nameL.Text, 30)
	if w > RW - 30 then nameL.TextSize = math.max(16, math.floor(30 * (RW - 30) / w)) end
end
local userL = ptext(face, { text = "@" .. plr.Name, x = RX, y = RY + 56, w = RW, h = 20, size = PHONE and 17 or 15, color = hex("4B4770"), z = 9 })
local blY = RY + 80
local blChip = frame(face, { Name = "BlessingLine", Position = UDim2.fromOffset(RX + RW / 2, blY), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(RW - 40, 32), BackgroundColor3 = WHITE, ZIndex = 8 })
corner(blChip, 14) stroke(blChip, 3)
local blGrad = K.grad(blChip, "grey")
local _, setBl = otext(blChip, { name = "BlessingText", text = "", x = 0, y = -1, w = RW - 40, h = 32, size = 17, sw = 5, sh = 2, z = 10 })

-- stats grid
local STATS = {
	{ key = "kos", icon = "hud_ko", label = PHONE and "KOs" or "KNOCK-OFFS" }, -- phones: short word, so it stays 11+ px
	{ key = "wins", icon = "hud_trophy", label = "WINS" },
	{ key = "rounds", icon = "hud_alive", label = "ROUNDS" },
	{ key = "kd", icon = "hud_streak", label = "K/D" },
	{ key = "rolls", icon = "cur_roll", label = "ROLLS" },
	{ key = "time", icon = "hud_timer", label = "PLAYED" },
}
local cols = PHONE and 3 or 2
local gx, gy = RX, blY + 42
local gap = 8
local cw = math.floor((RW - gap * (cols - 1)) / cols)
local chH = PHONE and 66 or 48
local statSet = {}
for i, s in ipairs(STATS) do
	local cI, rI = (i - 1) % cols, math.floor((i - 1) / cols)
	local x, y = gx + cI * (cw + gap), gy + rI * (chH + gap)
	local cell = frame(face, { Name = "Stat_" .. s.key, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(cw, chH), BackgroundColor3 = WHITE, ZIndex = 8 })
	corner(cell, 14) stroke(cell, 3)
	local isz = chH - 14
	img(cell, ic(s.icon), { Name = "Icon", Position = UDim2.fromOffset(6, 7), Size = UDim2.fromOffset(isz, isz), ZIndex = 9 })
	local vX = isz + 12
	local _, set = otext(cell, { name = "Value", text = "0", x = vX, y = PHONE and 6 or 0, w = cw - vX - 6, h = PHONE and 34 or 30, size = PHONE and 26 or 24, sw = 7, sh = 2, z = 10,
		alignX = Enum.TextXAlignment.Left })
	local lsz = PHONE and 17 or 13
	while lsz > (PHONE and 14 or 11) and K.textW(s.label, lsz) > cw - vX - 8 do lsz -= 1 end -- shrink a long label ("KNOCK-OFFS") to fit its cell
	ptext(cell, { text = s.label, x = vX, y = PHONE and 38 or 28, w = cw - vX - 4, h = PHONE and 20 or 16, size = lsz, color = hex("4B4770"), alignX = Enum.TextXAlignment.Left, z = 10 })
	statSet[s.key] = set
end

-- signature: holo foil sheen (pastel rainbow band) + tilt
local foil = frame(face, { Name = "Foil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 23 })
corner(foil, 26)
local foilGrad = new("UIGradient", { Rotation = 25, Offset = Vector2.new(-1.5, 0),
	Color = K.seq({ hex("FFB3E6"), hex("B3E0FF"), hex("C9FFB3"), hex("FFF3B3"), hex("FFB3E6") }, { 0, 0.3, 0.5, 0.7, 1 }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.32, 1), NumberSequenceKeypoint.new(0.45, 0.72),
		NumberSequenceKeypoint.new(0.55, 0.72), NumberSequenceKeypoint.new(0.68, 1), NumberSequenceKeypoint.new(1, 1) }) }, foil)

local function fmtTime(sec)
	sec = math.floor(tonumber(sec) or 0)
	local h, m = math.floor(sec / 3600), math.floor(sec % 3600 / 60)
	if h > 0 then return h .. "h " .. m .. "m" end
	return m .. "m"
end
local function refresh()
	local kit = plr:GetAttribute("CurrentKit") or "Default"
	local none = (kit == "Default" or kit == "") -- v820: Default is not a blessing any more; show "no blessing yet"
	local rar = rarityOf(kit)
	local pal = K.RARITY[rar] or "grey"
	ctx.setPal(card, pal)
	artGrad.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 })
	bchipGrad.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 })
	blGrad.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 })
	bportrait.Image = PORTRAIT[kit] or ART.ic_blessings
	if none then bportrait.Image = ART.ic_blessings or "" setBl("NO BLESSING YET") else
	setBl(string.upper(kit) .. "  \u{B7}  " .. rar) end
	local xp = tonumber(plr:GetAttribute("BattlePassXP")) or 0
	local lv = (okBP and BP and BP.levelFromXP) and BP:levelFromXP(xp) or 1
	setLv(tostring(lv))
	local ls = plr:FindFirstChild("leaderstats")
	local wins = ls and ls:FindFirstChild("Wins")
	local e = tonumber(plr:GetAttribute("Eliminations")) or 0
	local d = tonumber(plr:GetAttribute("Deaths")) or 0
	statSet.kos(K.format(e))
	statSet.wins(K.format(wins and wins.Value or 0))
	statSet.rounds(K.format(plr:GetAttribute("RoundsPlayed") or 0))
	statSet.kd(string.format("%.2f", d > 0 and e / d or e))
	statSet.rolls(K.format(plr:GetAttribute("TotalRolls") or 0))
	statSet.time(fmtTime(plr:GetAttribute("GameTime") or 0))
end

-- ===== per-frame: foil sweep + tilt (only while open) =====
local hb
local t0 = os.clock()
local tiltTarget, tilt = 0, 0
local function step(dt)
	local t = os.clock() - t0
	if K.reduced() then foilGrad.Offset = Vector2.new(-1.5, 0) card.hov.Rotation = 0 return end
	local ph = t % 4
	foilGrad.Offset = Vector2.new(ph < 1.2 and (-1.5 + 3 * ph / 1.2) or -1.5, 0)
	tilt += (tiltTarget - tilt) * math.min(1, dt * 8)
	card.hov.Rotation = tilt
	avatarWrap.Position = avatarBase + UDim2.fromOffset(-tilt * 1.2, 0)
end
local function setTiltFrom(x)
	local ap, as = card.slot.AbsolutePosition, card.slot.AbsoluteSize
	if as.X <= 0 then return end
	local u = math.clamp((x - (ap.X + as.X / 2)) / (as.X / 2), -1, 1)
	tiltTarget = u * 6
end
UIS.InputChanged:Connect(function(input)
	if not gui.Enabled then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		setTiltFrom(input.Position.X)
	end
end)
UIS.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.Touch then tiltTarget = 0 end end)
UIS.InputBegan:Connect(function(input, gp)
	if gp or not gui.Enabled then return end
	if input.KeyCode == Enum.KeyCode.Escape then ctx.close() end
end)

ctx.opts.onOpen = function()
	refresh()
	t0 = os.clock()
	tilt, tiltTarget = 0, 0
	if not hb then hb = RunService.RenderStepped:Connect(step) end
end
ctx.opts.onClose = function()
	if hb then hb:Disconnect() hb = nil end
	card.hov.Rotation = 0
end
local function open()
	if gui.Enabled then return end
	K.sfx("Click", 0.5)
	gui.Enabled = true
end
-- bridge for other GUIs + the legacy (hidden) open button
local bridge = gui:FindFirstChild("OpenPlayerCard")
if not bridge then bridge = Instance.new("BindableEvent") bridge.Name = "OpenPlayerCard" bridge.Parent = gui end
bridge.Event:Connect(open)
task.defer(function()
	local pg = plr:WaitForChild("PlayerGui")
	local b = pg:FindFirstChild("PlayerCardButton", true)
	if b and b:IsA("GuiButton") then b.Activated:Connect(open) end
end)
for _, a in ipairs({ "CurrentKit", "BattlePassXP", "Eliminations", "Deaths", "RoundsPlayed", "TotalRolls", "GameTime" }) do
	plr:GetAttributeChangedSignal(a):Connect(function() if gui.Enabled then refresh() end end)
end
refresh()
WS.skin(panel)
ctx.ready()
if lazyOpen then -- LAG PASS 3: built on the first open; now open it the normal way (SopUI's open: pop-in, dim, onOpen, controller selection)
	gui.Enabled = true
	task.defer(function() if gui.Enabled then pcall(function() require(RS:WaitForChild("DeviceProfile")).selectFirst(gui) end) end end)
end
