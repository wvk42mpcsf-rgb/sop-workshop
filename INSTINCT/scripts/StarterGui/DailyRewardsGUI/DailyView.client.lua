-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: StarterGui.DailyRewardsGUI.DailyView (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- DailyView v3 (Instinct, Oct 31 2026): the Daily Rewards panel rebuilt in the Shop's look on ReplicatedStorage.SopUI,
-- matching the owner-approved "Daily Rewards!" design.
-- Layout: K.panel "Daily Rewards!" (daily icon), white "Day N Streak" chip (flame) top-right, "This Week!" header,
-- 6 reward tiles (Day 1-6) in the Shop's "+500 Cash!" tile style, a purple/pink Day 7 hero card with an "N / 7" bar,
-- a white "Next reward in HH:MM:SS" clock chip and a big green "Claim!" pill.
-- Phone (DeviceProfile.IsPhone): the tiles go 3 per row in 2 rows on the left, the hero / clock / Claim! stack on the right.
-- Behaviour unchanged from v2: the HUD "31" button still toggles HUD.DailyRewards.Visible (this script takes that over),
-- same attributes (DailyRewardStreak / DailyRewardLastClaimDate), same day math (missed day = day 1), same UTC midnight
-- countdown, same remote (ClaimDailyReward:FireServer(), its "Claimed" answer). No DataStore code here.
-- Motion only while open (SopUI FX + a few looping tweens), none with ReducedMotion, all stopped on close.
-- ROLLBACK: disable / delete this LocalScript and restore ServerStorage.SOPv574_Removed.DailyView_v573.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false

local ART = K.Art
local hex, WHITE, NAVY, GOLD = K.hex, K.WHITE, K.NAVY, K.GOLD
local otext, ptext, frame, corner, stroke, img, hit, new = K.otext, K.ptext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new

-- reward art (same ids as v2, night/ICON-IDS.json)
local ICON = {
	cur_cash_stack = "rbxassetid://79089179045034",
	cur_cash_pile = "rbxassetid://100753751850655",
	cur_roll = "rbxassetid://80161755444471",
	cur_roll2 = "rbxassetid://74853785672566",
	cur_roll3 = "rbxassetid://94630739906074",
	pot_legendary = "rbxassetid://130084341271003",
	pot_mythic = "rbxassetid://80367979447570",
	hud_streak = "rbxassetid://72559710570962",
	hud_timer = "rbxassetid://80031726661097",
	ui_ribbon = "rbxassetid://119576936164896",
	ui_lock = "rbxassetid://73745952581785",
	ui_check = "rbxassetid://130526356070677",
}

-- the server's REWARDS (ServerScriptService.DailyRewardManager), same order; coins are "Cash" to players
local HERO_PAL = { "D98CFF", "C25FE8", "FF6FB5" } -- purple -> pink
local DAYS = {
	{ title = "+250 Cash!", art = ICON.cur_cash_stack, pal = "green" },
	{ title = "+10 Rolls!", art = ICON.cur_roll, pal = "blue" },
	{ title = "Legendary Potion!", art = ICON.pot_legendary, pal = "orange" },
	{ title = "+25 Rolls!", art = ICON.cur_roll2, pal = "teal" },
	{ title = "+500 Cash!", art = ICON.cur_cash_pile, pal = "green" },
	{ title = "+50 Rolls!", art = ICON.cur_roll3, pal = "blue" },
	{ title = "Mythical Potion!", art = ICON.pot_mythic, pal = HERO_PAL },
}
local claimEvent = RS:WaitForChild("ClaimDailyReward", 5)

-- ===== day math (unchanged from v2) =====
local function today() return os.date("!%Y-%m-%d", os.time()) end
local function claimedToday() return player:GetAttribute("DailyRewardLastClaimDate") == today() end
local function streakBroken()
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	if type(last) ~= "string" or last == "" then return false end
	return last ~= today() and last ~= os.date("!%Y-%m-%d", os.time() - 86400)
end
-- returns the day in the 7-day cycle (1..7) and the streak count to show
local function dayInCycle()
	local streak = player:GetAttribute("DailyRewardStreak") or 0
	if not claimedToday() and streakBroken() then streak = 0 end
	local shown = claimedToday() and streak or (streak + 1)
	return ((math.max(shown, 1) - 1) % 7) + 1, math.max(shown, 1)
end
local function timeUntilMidnight() return 86400 - (os.time() % 86400) end
local function hms(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
end

-- ===== helpers =====
-- shrink a text size so the string fits maxW
local function fitSize(s, size, maxW)
	local w = K.textW(s, size)
	return w > maxW and math.max(10, math.floor(size * maxW / w)) or size
end
-- white chip in the Shop's balance-box look (as IndexView v6); returns the inner box and the holder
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
-- bottom status label: optional icon + outlined text, centred in w; returns { set(text, icon, color) }
local function makeStatus(parent, x, y, w, h, size, z)
	local holder = frame(parent, { Name = "Status", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local icon = img(holder, "", { Name = "StatusIcon", Size = UDim2.fromOffset(h, h), ZIndex = z + 1, Visible = false })
	local l, setL, sh = otext(holder, { name = "StatusText", text = "", x = 0, y = 0, w = w, h = h, size = size, sw = 6, sh = 2, z = z + 1,
		alignX = Enum.TextXAlignment.Left })
	local s = {}
	function s.set(text, iconId, col)
		local iw = iconId and (h + 4) or 0
		local ts = fitSize(text, size, w - iw - 6)
		l.TextSize = ts
		if sh then sh.TextSize = ts end
		local tw = K.textW(text, ts)
		local x0 = math.floor((w - iw - tw) / 2)
		icon.Visible = iconId ~= nil
		if iconId then
			icon.Image = iconId
			icon.Position = UDim2.fromOffset(x0, 0)
		end
		l.Position = UDim2.fromOffset(x0 + iw, 0)
		l.Size = UDim2.fromOffset(tw + 6, h)
		if sh then
			sh.Position = l.Position + UDim2.fromOffset(0, 2)
			sh.Size = l.Size
		end
		setL(text, col or WHITE)
	end
	return s
end

-- ===== panel =====
local PHONE = DP.IsPhone == true
local W = PHONE and 960 or 1080
local H = PHONE and 358 or 570
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "Daily Rewards!", icon = ART.ic_daily, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = PHONE and 66 or 78, displayOrder = 194, lobbyOnly = true })
local panel, pop = ctx.panel, ctx.pop
local IW, IH = W - 10, H - 10

-- looping tweens (RepeatCount -1): played while open, parked when closed / reduced motion (as v2)
local loops = {}
local function loop(obj, prop, from, to, t, style, rev)
	table.insert(loops, { obj = obj, prop = prop, from = from, to = to, t = t, style = style or Enum.EasingStyle.Linear, rev = rev or false })
end
local function stopLoops()
	for _, l in ipairs(loops) do
		if l.tw then l.tw:Cancel() l.tw = nil end
		l.obj[l.prop] = l.from
	end
end
local function startLoops()
	stopLoops()
	if K.reduced() or not gui.Enabled then return end
	for _, l in ipairs(loops) do
		l.obj[l.prop] = l.from
		l.tw = TweenService:Create(l.obj, TweenInfo.new(l.t, l.style, Enum.EasingDirection.InOut, -1, l.rev), { [l.prop] = l.to })
		l.tw:Play()
	end
end

-- ===== top-right streak chip ("Day N Streak" + flame) =====
local SCW, SCH = PHONE and 210 or 240, PHONE and 50 or 56
local streakBox = whiteChip(pop, W - 75 - 14 - SCW, -24, SCW, SCH, 14, 22, "StreakChip")
local flame = K.shadowedImg(streakBox, ICON.hud_streak, -18, -10, SCH + 4, SCH + 4, 25, 3, 0.45, "StreakFlame")
loop(flame, "Rotation", -6, 6, 0.55, Enum.EasingStyle.Sine, true)
local STX = SCH - 6
local STW = SCW - 4 - STX - 10
local STS = PHONE and 24 or 28
local streakText = ptext(streakBox, { name = "StreakText", text = "Day 1 Streak", x = STX, y = 0, w = STW, h = SCH - 4, size = STS,
	color = NAVY, z = 27 })
local function setStreak(n)
	local s = "Day " .. tostring(n) .. " Streak"
	streakText.TextSize = fitSize(s, STS, STW)
	streakText.Text = s
end

-- ===== layout grid (design px inside the panel) =====
local LX = PHONE and 14 or 22
local COLS = PHONE and 3 or 6
local GAP = PHONE and 10 or 14
local LW = PHONE and 560 or (IW - 2 * LX)
local CW = math.floor((LW - (COLS - 1) * GAP) / COLS)
local CH = PHONE and 130 or 200
local HEAD_Y = PHONE and 0 or 16
local TILE_Y = PHONE and 58 or 84
local RX = PHONE and (LX + LW + 16) or LX
local RW = PHONE and (IW - RX - 14) or LW
local HERO_Y = PHONE and TILE_Y or (TILE_Y + CH + 14)
local HERO_H = PHONE and 156 or 152
local PILL_W, PILL_H = PHONE and RW or 300, PHONE and 56 or 78
local CHIP_W, CHIP_H = PHONE and RW or 560, PHONE and 44 or 64
local PILL_X = PHONE and RX or (IW - LX - PILL_W)
local PILL_Y = IH - 14 - PILL_H
local CHIP_X = PHONE and RX or LX
local CHIP_Y = PHONE and (PILL_Y - 8 - CHIP_H) or (PILL_Y + math.floor((PILL_H - CHIP_H) / 2))

-- ===== "This Week!" header =====
ctx.header(panel, LX, HEAD_Y, LW, "This Week!")

-- one gold glow behind whichever card is today's (moved by refresh)
local glow = img(panel, ART.fx_softglow, { Name = "TodayGlow", AnchorPoint = Vector2.new(0.5, 0.5), ImageColor3 = hex("FFD21F"),
	ImageTransparency = 0.2, ScaleType = Enum.ScaleType.Stretch, ZIndex = 4, Visible = false })
loop(glow, "ImageTransparency", 0.15, 0.55, 0.9, Enum.EasingStyle.Sine, true)

-- shared state layers on a card: gold ring (today), dark wash (claimed), tap button
local function stateLayers(c, radius)
	local ring = frame(c.face.Parent, { Name = "TodayRing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 6, 1, 6), ZIndex = 8, Visible = false })
	corner(ring, radius + 6)
	stroke(ring, 5, GOLD)
	-- v598 (overnight GUI lane): claimed days fade WHITE like the Shop's owned cards (the dark wash read as muddy on the white panel)
	local wash = frame(c.face, { Name = "ClaimedWash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 24 })
	corner(wash, radius)
	local btn = hit(c.slot, "Button", 45)
	return ring, wash, btn
end

-- ===== Day 1-6 tiles (the Shop's "+500 Cash!" tile: title top, art centre, label bottom) =====
local tiles = {}
local function makeTile(d, x, y)
	local def = DAYS[d]
	local c = ctx.card(panel, x, y, CW, CH, def.pal, { name = "Day" .. d, radius = 18, z = 5, noShine = PHONE })
	local fw, fh = CW - 8, CH - 8
	local titleH = PHONE and 22 or 28
	local labelH = PHONE and 24 or 30
	local titleY = PHONE and 5 or 9
	local labelY = fh - labelH - (PHONE and 5 or 8)
	local icS = PHONE and 54 or 96
	local cx = fw / 2
	local cy = math.floor((titleY + titleH + labelY) / 2)
	ctx.art(c, cx, cy, math.floor(fw * 2.2), 0.3, math.floor(icS * 1.4), { cx - icS / 2, cy - icS / 2, icS, icS }, def.art, { noBob = PHONE })
	local tBase = PHONE and 17 or 22
	otext(c.face, { name = "Title", text = def.title, x = 4, y = titleY, w = fw - 8, h = titleH, size = fitSize(def.title, tBase, fw - 14),
		sw = PHONE and 5 or 7, sh = PHONE and 2 or 3, z = 12 })
	local status = makeStatus(c.face, 2, labelY, fw - 4, labelH, PHONE and 16 or 20, 26)
	local ring, wash, btn = stateLayers(c, 18)
	tiles[d] = { c = c, d = d, x = x, y = y, w = CW, h = CH, ring = ring, wash = wash, btn = btn, status = status, state = "locked" }
end
for d = 1, 6 do
	local i = d - 1
	local col, row = i % COLS, math.floor(i / COLS)
	makeTile(d, LX + col * (CW + GAP), TILE_Y + row * (CH + GAP))
end

-- ===== Day 7 hero card =====
local bar
do
	local c = ctx.card(panel, RX, HERO_Y, RW, HERO_H, HERO_PAL, { name = "Day7", hero = true, radius = 20, z = 5, rot = PHONE and 60 or 10 })
	local fw, fh = RW - 8, HERO_H - 8
	local icS = PHONE and 62 or 112
	local cx, cy = PHONE and 44 or 86, PHONE and 50 or math.floor(fh / 2)
	ctx.art(c, cx, cy, PHONE and 420 or 700, 0.35, math.floor(icS * 1.5), { cx - icS / 2, cy - icS / 2, icS, icS }, ICON.pot_mythic)
	local title, sub = "Day 7: Mythical Potion!", "Claim 7 days in a row!"
	local status
	if PHONE then
		local tx = 88
		local tw = fw - tx - 8
		otext(c.face, { name = "HeroTitle", text = title, x = tx, y = 8, w = tw, h = 28, size = fitSize(title, 22, tw), sw = 6, sh = 2, z = 12,
			alignX = Enum.TextXAlignment.Left })
		otext(c.face, { name = "HeroSub", text = sub, x = tx, y = 38, w = tw, h = 20, size = fitSize(sub, 15, tw), sw = 4, sh = 1, z = 12,
			alignX = Enum.TextXAlignment.Left })
		status = makeStatus(c.face, tx, 64, tw, 24, 16, 26)
		bar = ctx.bar(c.face, 10, fh - 34, fw - 20, 24, { name = "StreakBar", pal = "gold", z = 12, size = 14 })
	else
		local tx = 168
		local tw = fw - tx - 250
		otext(c.face, { name = "HeroTitle", text = title, x = tx, y = 12, w = tw, h = 46, size = fitSize(title, 40, tw), sw = 10, sh = 4, z = 12,
			alignX = Enum.TextXAlignment.Left })
		otext(c.face, { name = "HeroSub", text = sub, x = tx, y = 60, w = tw, h = 26, size = 22, sw = 6, sh = 2, z = 12,
			alignX = Enum.TextXAlignment.Left })
		bar = ctx.bar(c.face, tx, 96, 520, 32, { name = "StreakBar", pal = "gold", z = 12, size = 20 })
		status = makeStatus(c.face, fw - 240, math.floor((fh - 40) / 2), 220, 40, 30, 26)
	end
	local ring, wash, btn = stateLayers(c, 20)
	tiles[7] = { c = c, d = 7, x = RX, y = HERO_Y, w = RW, h = HERO_H, ring = ring, wash = wash, btn = btn, status = status, state = "locked" }
end

-- ===== bottom row: clock chip + Claim! pill =====
local timerBox = whiteChip(panel, CHIP_X, CHIP_Y, CHIP_W, CHIP_H, 14, 8, "TimerChip")
local clock = K.shadowedImg(timerBox, ICON.hud_timer, -14, -6, CHIP_H + 8, CHIP_H + 8, 11, 3, 0.45, "Clock")
loop(clock, "Rotation", -8, 8, 1, Enum.EasingStyle.Sine, true)
local TTX = CHIP_H + 2
local timerText = ptext(timerBox, { name = "NextText", text = "", x = TTX, y = 0, w = CHIP_W - 4 - TTX - 10, h = CHIP_H - 4,
	size = PHONE and 20 or 28, color = NAVY, z = 12 })
local claimPill = ctx.pill(panel, PILL_X, PILL_Y, PILL_W, PILL_H, "Claim!", { pal = "green", size = PHONE and 28 or 38, name = "ClaimPill", z = 12 })

local function updateTimer()
	if claimedToday() then
		timerText.Text = "Next reward in " .. hms(timeUntilMidnight())
	else
		timerText.Text = "Ready!"
	end
end

-- ===== refresh =====
local current = 1
local function refresh()
	local cur, shown = dayInCycle()
	current = cur
	local done = claimedToday()
	local target
	for d, e in ipairs(tiles) do
		local state = (d < cur or (d == cur and done)) and "claimed" or ((d == cur) and "ready" or "locked")
		e.state = state
		e.wash.BackgroundTransparency = state == "claimed" and 0.45 or 1
		e.ring.Visible = state == "ready"
		if state == "claimed" then
			e.status.set("CLAIMED", ICON.ui_check, WHITE)
		elseif state == "ready" then
			e.status.set("TODAY!", nil, GOLD)
			target = e
		else
			e.status.set("Day " .. d, ICON.ui_lock, WHITE)
		end
	end
	glow.Visible = target ~= nil
	if target then
		glow.Position = UDim2.fromOffset(target.x + target.w / 2, target.y + target.h / 2)
		glow.Size = UDim2.fromOffset(math.floor(target.w * 1.5), math.floor(target.h * 1.6))
	end
	local n = done and cur or (cur - 1)
	bar.set(n / 7, n .. " / 7")
	setStreak(shown)
	ctx.setPal(claimPill, done and "grey" or "green")
	claimPill.set("Claim!")
	updateTimer()
end

-- ===== claim =====
local pending = false
local function claim(e)
	if e and e.state ~= "ready" then
		if e.state == "locked" then
			ctx.toast("Come back on Day " .. e.d .. "!", NAVY)
		else
			ctx.toast("Already claimed!", NAVY)
		end
		return
	end
	if claimedToday() then
		ctx.toast("Next reward in " .. hms(timeUntilMidnight()) .. "!", NAVY)
		return
	end
	if pending or not claimEvent then return end
	pending = true
	claimPill.set("...")
	claimEvent:FireServer()
	task.delay(2, function()
		if pending then
			pending = false
			refresh()
		end
	end)
end
for _, e in ipairs(tiles) do
	ctx.wire(e.c, e.btn, function() claim(e) end)
end
claimPill.btn.Activated:Connect(function() claim(nil) end)

if claimEvent then
	claimEvent.OnClientEvent:Connect(function(action, dayIndex)
		if action ~= "Claimed" then return end
		pending = false
		local d = tonumber(dayIndex) or 0
		local def = DAYS[d]
		K.sfx("Claim", 0.6)
		ctx.toast("Day " .. tostring(dayIndex) .. ": " .. (def and def.title or "Reward claimed!"), hex("1FAA50"))
		refresh()
		local t = tiles[d]
		if t and gui.Enabled and not K.reduced() then
			local ap, as = t.c.slot.AbsolutePosition, t.c.slot.AbsoluteSize
			ctx.fx:burst(ctx.overlay, ART.fx_sparkle, ap + as / 2, ctx.fitScale.Scale)
		end
	end)
end
player:GetAttributeChangedSignal("DailyRewardStreak"):Connect(refresh)
player:GetAttributeChangedSignal("DailyRewardLastClaimDate"):Connect(refresh)

-- live countdown while open; one loop at a time; rolls over at UTC midnight (v276)
local tickGen = 0
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	tickGen += 1
	if not gui.Enabled then return end
	local gen = tickGen
	task.spawn(function()
		local shownDay = today()
		while gui.Enabled and gen == tickGen do
			if today() ~= shownDay then
				shownDay = today()
				refresh()
			end
			updateTimer()
			task.wait(1)
		end
	end)
end)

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

-- ===== open / close =====
ctx.opts.onOpen = function()
	refresh()
	startLoops()
	if DP.IsConsole then
		pcall(function() GuiService.SelectedObject = claimPill.btn end)
	end
end
ctx.opts.onClose = function() stopLoops() end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function()
	if not gui.Enabled then return end
	if K.reduced() then stopLoops() else startLoops() end
end)

refresh()
ctx.ready()
