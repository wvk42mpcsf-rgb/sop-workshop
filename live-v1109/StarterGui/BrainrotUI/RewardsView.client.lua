-- RewardsView v841 (assistant, Nov 9 2026 overnight, SOP Test): the Free Rolls / Invite Friends panel, rebuilt on SOPWhiteKit.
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
do -- InviteGuiNov12 (assistant GUI-E, Nov 12): while ReplicatedStorage.InviteGuiNov12 is true, the sibling RewardsViewNov12 builds this panel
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
-- LAG PASS 3 (assistant, Nov 10 2026, the owner: "SUPER SUPER laggy ... change stuff visually so it looks the same visually yet takes up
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
