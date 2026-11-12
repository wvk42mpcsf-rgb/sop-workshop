-- DailyView v841 (assistant, Nov 9 2026 overnight, SOP Test): the Daily Rewards panel, rebuilt on SOPWhiteKit.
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
-- LAG PASS 3 (assistant, Nov 10 2026, the owner: "SUPER SUPER laggy ... change stuff visually so it looks the same visually yet takes up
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
local shell = WK.shell(ctx, { title = "Daily Rewards", sub = PHONE and "Come back every day for a bigger reward." or "Come back every day for a bigger reward. Miss a day and you start again at Day 1.",
	icon = ART.ic_daily, accent = C.gold, headerH = (PHONE and 84 or 108), loops = Lp, seed = 11, subW = (PHONE and 660 or 560) })
local IW, IH, Z = shell.IW, shell.IH, shell.Z
local HH = shell.HH

-- streak chip in the header (left of the X)
local SCW, SCH = 220, 50
local sChip, sText = WK.chip(panel, { name = "StreakChip", x = IW - 92 - SCW, y = math.floor(HH / 2 - SCH / 2), w = SCW, h = SCH, icon = ICON.streak, text = "Day 1 of 7", size = 21, z = Z + 3 })
local flame = sChip:FindFirstChild("Icon")
if flame then Lp.add(flame, "Rotation", -8, 8, 0.9, Enum.EasingStyle.Sine, true) end

-- ===== the TODAY showcase (left) =====
local BY = HH + (PHONE and 10 or 18)
local HW, HHt = (PHONE and 330 or 372), IH - BY - (PHONE and 8 or 18)
local hero = frame(panel, { Name = "Showcase", Position = UDim2.fromOffset(20, BY), Size = UDim2.fromOffset(HW, HHt), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z })
corner(hero, 28)
stroke(hero, 2, C.line)
local heroTop = frame(hero, { Name = "Tint", Size = UDim2.new(1, 0, 0, (PHONE and 200 or 290)), BackgroundColor3 = WHITE, ZIndex = Z })
corner(heroTop, 28)
local heroG = grad(heroTop, { tint(C.teal, 0.7), tint(C.teal, 0.92), WHITE }, 90, { 0, 0.6, 1 })
local CXh, CYh = HW / 2, (PHONE and 88 or 144)
local heroGlow = WK.glow(hero, CXh, CYh, (PHONE and 88 or 132), C.teal, Z + 1, 1)
local heroRays = WK.rays(hero, CXh, CYh, (PHONE and 116 or 170), WHITE, Z + 1, 9, 0.75)
Lp.add(heroRays, "Rotation", 0, 360, 26, Enum.EasingStyle.Linear, false)
local heroDisc = frame(hero, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CXh, CYh), Size = UDim2.fromOffset((PHONE and 110 or 176), (PHONE and 110 or 176)), BackgroundColor3 = WHITE, ZIndex = Z + 2 })
corner(heroDisc, 999)
local heroDiscSt = stroke(heroDisc, 5, WHITE)
local heroDiscG = grad(heroDiscSt, { C.goldL, C.gold, C.orange }, 45)
local heroDiscIn = frame(heroDisc, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), BackgroundColor3 = WHITE, ZIndex = Z + 2 })
corner(heroDiscIn, 999)
local heroInG = grad(heroDiscIn, { WHITE, tint(C.teal, 0.82) }, 90)
local heroIconW = frame(hero, { Name = "IconWrap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CXh, CYh), Size = UDim2.fromOffset((PHONE and 94 or 150), (PHONE and 94 or 150)), ZIndex = Z + 3 })
local heroIconSc = new("UIScale", { Scale = 1 }, heroIconW)
local heroIcon = img(heroIconW, DAYS[1].art, { Name = "Icon", Size = UDim2.fromScale(1, 1), ZIndex = Z + 3 })
Lp.add(heroIconW, "Position", UDim2.fromOffset(CXh, CYh), UDim2.fromOffset(CXh, CYh - 8), 1.4, Enum.EasingStyle.Sine, true)
Lp.add(heroIcon, "Rotation", -4, 4, 2.1, Enum.EasingStyle.Sine, true)
WK.sparkleField(hero, Lp, { x = 30, y = (PHONE and 30 or 40), w = HW - 60, h = (PHONE and 120 or 210) }, 9, { C.gold, WHITE, C.goldL }, Z + 4, 21)
-- tag chip at the top
local TAGW = PHONE and 236 or 210 -- bug hunt 2: 19 on phones (12 px on iPhone 15), chip 26 wider to hold it
local tag, tagT = WK.chip(hero, { name = "Tag", x = (HW - TAGW) / 2, y = (PHONE and 6 or 16), w = TAGW, h = (PHONE and 32 or 36), text = "TODAY'S REWARD", size = PHONE and 19 or 18, z = Z + 5, bg = WHITE })
local amount = WK.etext(hero, { name = "Amount", text = "+250", x = 12, y = (PHONE and 144 or 238), w = HW - 24, h = (PHONE and 42 or 54), size = (PHONE and 40 or 50), color = C.navy, z = Z + 5, emboss = C.line, drop = 3 })
local amountL = text(hero, { name = "AmountLabel", text = "Cash", x = 12, y = (PHONE and 182 or 286), w = HW - 24, h = (PHONE and 24 or 30), size = (PHONE and 22 or 26), color = C.tealD, z = Z + 5 })
local desc = text(hero, { name = "Desc", text = "", x = 22, y = (PHONE and 205 or 316), w = HW - 44, h = (PHONE and 22 or 26), size = PHONE and 19 or 18, color = C.slate, z = Z + 5 })
local BW, BH = (PHONE and 280 or 300), (PHONE and 54 or 70) -- Nov 10: 54 on phones so the timer line no longer touches the button
-- v848: the button sits at least 16 px under the description line, so "Roll for new blessings." is never behind it
local claimY = PHONE and (205 + 22 + 4) or math.max(HHt - BH - 58, 316 + 26 + 16)
local claimBtn = WK.button(hero, { name = "Claim", x = (HW - BW) / 2, y = claimY, w = BW, h = BH, label = "CLAIM", size = 36, z = Z + 6, kind = "gold" })
local claimPulse = new("UIScale", { Scale = 1 }, claimBtn.face)
local timer = frame(hero, { Name = "Timer", Position = UDim2.fromOffset(16, PHONE and (HHt - 30) or (HHt - 46)), Size = UDim2.fromOffset(HW - 32, 30), ZIndex = Z + 5 })
local timerI = img(timer, ICON.timer, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(24, 24), ZIndex = Z + 6 })
timerI.ImageColor3 = C.slate
local timerT = text(timer, { name = "Text", text = "", x = 30, y = 0, w = HW - 62, h = 30, size = 19, color = C.slate, z = Z + 6, alignX = Enum.TextXAlignment.Left })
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
local track = frame(panel, { Name = "Track", Position = UDim2.fromOffset(TX, BY), Size = UDim2.fromOffset(TW, TH), BackgroundColor3 = C.area, ZIndex = Z })
corner(track, 28)
stroke(track, 1.5, C.line2)
-- streak nodes
text(track, { name = "StreakTitle", text = "Your 7-day streak", x = 22, y = 12, w = 260, h = 30, size = 21, color = C.navy, z = Z + 2, alignX = Enum.TextXAlignment.Left })
local progT = text(track, { name = "StreakCount", text = "", x = TW - 322, y = 12, w = 300, h = 30, size = 20, color = C.navy, z = Z + 2, alignX = Enum.TextXAlignment.Right })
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
	grad(wash, { tint(def.col, big7 and 0.62 or 0.8), WHITE }, 90)
	local dayL = text(card, { name = "DayLabel", text = "DAY " .. d, x = PHONE and 12 or 14, y = PHONE and 6 or 10, w = 90, h = PHONE and 22 or 24, size = 18, color = shade(def.col, 0.35), z = Z + 4, alignX = Enum.TextXAlignment.Left })
	local iconS = PHONE and 28 or (big7 and 128 or math.min(84, math.floor(h * 0.44)))
	local icy = PHONE and 22 or (big7 and 150 or math.floor(h * 0.42))
	local icx = PHONE and ((d == 7) and (w - 104) or (w - 28)) or w / 2 -- phones: small icon top-right, the amount gets the full width
	local rays
	if big7 then
		WK.glow(card, w / 2, icy, 104, def.col, Z + 2, 1)
		rays = WK.rays(card, w / 2, icy, 130, WHITE, Z + 2, 8, 0.85)
		Lp.add(rays, "Rotation", 0, -360, 30, Enum.EasingStyle.Linear, false)
		WK.sparkleField(card, Lp, { x = 16, y = 40, w = w - 32, h = 200 }, 6, { def.col, WHITE, C.gold }, Z + 5, 77)
	end
	local disc = frame(card, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(icx, icy), Size = UDim2.fromOffset(iconS + (PHONE and 10 or 18), iconS + (PHONE and 10 or 18)),
		BackgroundColor3 = WHITE, BackgroundTransparency = big7 and 0.2 or 0, ZIndex = Z + 3 })
	corner(disc, 999)
	stroke(disc, 2, tint(def.col, 0.55))
	local iconW = frame(card, { Name = "IconWrap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(icx, icy), Size = UDim2.fromOffset(iconS, iconS), ZIndex = Z + 4 })
	local icon = img(iconW, def.art, { Name = "Icon", Size = UDim2.fromScale(1, 1), ZIndex = Z + 4 })
	local ay = big7 and 252 or math.floor(h * (PHONE and 0.66 or 0.7))
	local big, lab
	if PHONE then
		big = text(card, { name = "Amount", text = def.big, x = 10, y = 38, w = w - 20, h = 26, size = 25, color = C.navy, z = Z + 4, alignX = Enum.TextXAlignment.Left })
		WK.fit(big, 25, 17, w - 22)
		lab = text(card, { name = "Label", text = def.small, x = 10, y = 62, w = w - 20, h = 20, size = 18, color = shade(def.col, 0.25), z = Z + 4, alignX = Enum.TextXAlignment.Left })
	else
		big = text(card, { name = "Amount", text = def.big, x = 6, y = ay - 18, w = w - 12, h = 34, size = big7 and 32 or 26, color = C.navy, z = Z + 4 })
		WK.fit(big, big7 and 32 or 26, 14, w - 20)
		lab = text(card, { name = "Label", text = def.small, x = 0, y = ay + 12, w = w, h = 22, size = big7 and 22 or 17, color = shade(def.col, 0.25), z = Z + 4 })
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
	else setTimer("Ready now! Resets in " .. hms(timeUntilMidnight())) end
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
	amountL.TextColor3 = shade(def.col, 0.2)
	desc.Text = def.desc
	WK.fit(desc, PHONE and 19 or 18, PHONE and 16 or 13, HW - 44) -- bug hunt 2: 19 on phones
	heroG.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, tint(def.col, 0.66)), ColorSequenceKeypoint.new(0.6, tint(def.col, 0.9)), ColorSequenceKeypoint.new(1, WHITE) })
	heroInG.Color = ColorSequence.new(WHITE, tint(def.col, 0.8))
	for _, r in ipairs(heroGlow:GetChildren()) do if r:IsA("Frame") then r.BackgroundColor3 = def.col end end
	if isCur then
		local done = claimedToday()
		tagT.Text = done and "CLAIMED TODAY" or "TODAY'S REWARD"
		tagT.TextColor3 = done and C.tealD or C.goldInk
	else
		tagT.Text = (d < cur or (d == cur and claimedToday())) and ("DAY " .. d .. " - CLAIMED") or ("DAY " .. d .. " - COMING UP")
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
		e.veil.BackgroundTransparency = state == "claimed" and 0.4 or (state == "locked" and 0.45 or 1)
		e.check.Visible = state == "claimed"
		e.glow.Visible = state == "ready"
		e.cst.Color = state == "ready" and C.gold or C.line
		e.cst.Thickness = state == "ready" and 4 or 2
		if state == "claimed" then
			e.sp.BackgroundColor3 = C.tealT e.spIcon.Image = ICON.check e.spIcon.Visible = true e.spIcon.ImageColor3 = C.tealD
			e.spText.Text = "CLAIMED" e.spText.TextColor3 = C.tealD
		elseif state == "ready" then
			e.sp.BackgroundColor3 = C.gold e.spIcon.Visible = false
			e.spText.Text = "TODAY" e.spText.TextColor3 = WHITE
		else
			e.sp.BackgroundColor3 = WHITE e.spIcon.Image = ICON.lock e.spIcon.Visible = true e.spIcon.ImageColor3 = C.faint
			e.spText.Text = "DAY " .. d e.spText.TextColor3 = C.faint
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
	progT.Text = done and string.format("Day %d done! See you tomorrow", cd) or string.format("Day %d is ready to claim!", cd)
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
for _, e in ipairs(cards) do Lp.add(e.glow, "BackgroundTransparency", 0.74, 0.9, 1.1, Enum.EasingStyle.Sine, true) end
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
