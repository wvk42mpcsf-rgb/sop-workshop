-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: StarterGui.BrainrotUI.RewardsView (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- RewardsView v3 (Instinct, Oct 31 2026): the "Free Rolls!" panel rebuilt in the approved Shop / Index v6 look on ReplicatedStorage.SopUI.
-- Layout (top to bottom): white Rolls chip top-right, "Do these, get rolls!" header, coral sunburst hero (Invite Friends! + pink
-- Invite! pill), two half cards (gold Favorite! / blue Join Group!, green GO! pills or a grey COMING SOON ribbon), and a purple
-- prize bar like the Shop's "Got a code?" bar (dice art, "10 Free Rolls!", 24 h timer, Steps X/Y bar, big green Claim! pill).
-- Logic unchanged from v2 (kept line for line below the layout): InviteRewards remote ("step", key) / ("group") / ("claim") and
-- its answers; InviteStep_Invite / _Favorite / _Group, InviteRollsLastClaim (server clock, 24 h); Roblox's own invite, favorite
-- and group prompts; "COMING SOON" while ShopConfig.GroupId == 0; the red dot on the HUD Free Rolls button. No like step.
-- Motion: only SopUI's FX loop + the Claim! pulse, both only while open, off with ReducedMotion, stopped on close. No DataStore code.
-- ROLLBACK: delete this LocalScript and restore ServerStorage.SOPv574_Removed.RewardsView_v573.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local function svc(n) local ok, s = pcall(function() return game:GetService(n) end) return ok and s or nil end
local SocialService = svc("SocialService")
local AvatarEditorService = svc("AvatarEditorService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local legacy = gui:FindFirstChild("LikeFrame")
if legacy then
	legacy.Visible = false
	-- the hidden legacy frame still carries Roblox emoji glyphs; blank them so none can ever show
	for _, d in ipairs(legacy:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
			for _, cp in utf8.codes(d.Text) do if cp > 127 then d.Text = "" break end end
		end
	end
end

local ART = K.Art
local hex, NAVY, WHITE = K.hex, K.NAVY, K.WHITE
local otext, ptext, frame, corner, stroke, img, hit, new = K.otext, K.ptext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new
local ICON = {
	cur_roll = "rbxassetid://80161755444471",
	cur_roll2 = "rbxassetid://74853785672566",
	cur_roll3 = "rbxassetid://94630739906074",
	ui_star_fav = "rbxassetid://83348063130072",
	ui_group = "rbxassetid://96989933570121",
	ui_lock = "rbxassetid://73745952581785",
	ui_check = "rbxassetid://130526356070677",
	hud_timer = "rbxassetid://80031726661097",
}
-- card colours (3-stop tables, same format as K.PAL)
local CORAL = { "FFA08C", "FF6F7E", "EE4466" }
local CODES_PURPLE = { "A8A0FF", "7F6BFF", "6248F0" } -- the Shop's "Got a code?" bar

local REWARD = 10
local COOLDOWN = 24 * 60 * 60

local remote = RS:WaitForChild("InviteRewards", 10)
local function groupId()
	local ok, cfg = pcall(function() return require(RS:WaitForChild("ShopConfig", 5)) end)
	local id = ok and type(cfg) == "table" and tonumber(cfg.GroupId) or 0
	return (id and id > 0) and math.floor(id) or 0
end
local GROUP = groupId()
local groupOn = GROUP ~= 0
local function serverNow()
	local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
	return (ok and type(t) == "number") and t or os.time()
end
local function hms(s)
	s = math.max(0, math.floor(s))
	return string.format("%02d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
end

-- ===== helpers =====
-- shrink a text size until it fits maxW
local function fitSize(s, size, maxW)
	local w = K.textW(s, size)
	return w > maxW and math.max(10, math.floor(size * maxW / w)) or size
end
-- set an otext label (and its drop copy) and shrink it to fit maxW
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
-- green check badge shown on a finished step
local function doneBadge(parent, x, y, s, z)
	local b = frame(parent, { Name = "DoneBadge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s),
		BackgroundColor3 = WHITE, ZIndex = z or 30, Visible = false })
	corner(b, s / 2) stroke(b, 3)
	K.grad(b, "green")
	img(b, ICON.ui_check, { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = (z or 30) + 1 })
	return b
end

-- ===== panel =====
local PHONE = DP.IsPhone == true
local W = PHONE and 900 or 980
local H0 = PHONE and 396 or 600
local ctx = K.panel(gui, { W = W, H = H0, phoneH = H0, title = "Free Rolls!", icon = ART.ic_invite, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = PHONE and 72 or 78, displayOrder = math.max(gui.DisplayOrder, 192) })
local H = ctx.fillHeight(H0, PHONE and 430 or 660)
local panel, pop = ctx.panel, ctx.pop
local IW, IH = W - 10, H - 10

-- ===== top-right Rolls chip =====
local FCW, FCH = PHONE and 170 or 180, 56
local balBox = whiteChip(pop, W - 75 - 14 - FCW, -24, FCW, FCH, 14, 22, "BalanceChip")
K.shadowedImg(balBox, ICON.cur_roll, -16, -10, 58, 58, 25, 3, 0.45, "BalIcon")
local balText = ptext(balBox, { name = "BalanceText", text = "0", x = 44, y = 0, w = FCW - 4 - 44 - 12, h = FCH - 4, size = 30,
	color = NAVY, alignX = Enum.TextXAlignment.Right, z = 27 })

-- ===== layout grid (design px inside the panel) =====
local X = PHONE and 16 or 24
local CW = IW - 2 * X
local GAP = PHONE and 8 or 12
local HEAD_Y = PHONE and -6 or 4
local TOP = PHONE and 50 or 66
local BOT = PHONE and 10 or 16
local avail = IH - TOP - BOT - 2 * GAP
local HERO_H = math.floor(avail * 0.36)
local HALF_H = math.floor(avail * 0.29)
local PRIZE_H = avail - HERO_H - HALF_H
local HERO_Y = TOP
local HALF_Y = HERO_Y + HERO_H + GAP
local PRIZE_Y = HALF_Y + HALF_H + GAP

ctx.header(panel, X, HEAD_Y, CW, "Do these, get rolls!", nil)

-- ===== 1. hero: Invite Friends! =====
local inv = ctx.card(panel, X, HERO_Y, CW, HERO_H, CORAL, { name = "InviteCard", hero = true, radius = 20 })
local ifw, ifh = CW - 8, HERO_H - 8
local IAS = math.min(ifh - (PHONE and 12 or 18), PHONE and 96 or 136)
local IAX = PHONE and 14 or 22
ctx.art(inv, IAX + IAS / 2, ifh / 2, PHONE and 700 or 1100, 0.3, IAS * 1.45, { IAX, (ifh - IAS) / 2, IAS, IAS }, ART.ic_invite,
	{ rays = ART.rays_hero, raySpeed = 7 })
local invPW, invPH = PHONE and 160 or 220, PHONE and 54 or 72
local itx = IAX + IAS + (PHONE and 14 or 22)
local itw = ifw - itx - invPW - (PHONE and 24 or 36)
otext(inv.face, { name = "InviteTitle", text = "Invite Friends!", x = itx, y = math.floor(ifh / 2) - (PHONE and 34 or 48), w = itw,
	h = PHONE and 34 or 50, size = fitSize("Invite Friends!", PHONE and 30 or 46, itw), sw = PHONE and 9 or 11, sh = PHONE and 3 or 4, z = 12,
	alignX = Enum.TextXAlignment.Left })
local SUB_BASE = PHONE and 18 or 24
local invSubL, setInvSubRaw, invSubSh = otext(inv.face, { name = "InviteSub", text = "", x = itx, y = math.floor(ifh / 2) + (PHONE and 2 or 6),
	w = itw, h = PHONE and 24 or 30, size = SUB_BASE, sw = 6, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left })
local function setInvSub(t) setFit(invSubL, invSubSh, setInvSubRaw, t, SUB_BASE, itw) end
setInvSub("Send an invite to a friend!")
local invPill = ctx.pill(inv.face, ifw - invPW - (PHONE and 12 or 20), math.floor((ifh - invPH) / 2), invPW, invPH, "Invite!",
	{ pal = "pink", size = PHONE and 26 or 34, name = "Invite", noCascade = true, z = 14 })
local invBadge = doneBadge(inv.face, IAX + IAS - 6, math.floor((ifh - IAS) / 2) + IAS - 6, PHONE and 32 or 44, 30)

-- ===== 2. two half cards: Favorite! / Join Group! =====
local HW = math.floor((CW - GAP) / 2)
local steps = {}
local STEPS = {
	{ key = "favorite", attr = "InviteStep_Favorite", t = "Favorite!", s = "Favorite the game", btn = "GO!", pal = "gold", icon = ICON.ui_star_fav },
	{ key = "group", attr = "InviteStep_Group", t = "Join Group!", s = "Join our group", btn = "GO!", pal = "blue", icon = ICON.ui_group },
}
for i, st in ipairs(STEPS) do
	local c = ctx.card(panel, X + (i - 1) * (HW + GAP), HALF_Y, HW, HALF_H, st.pal, { name = "Step" .. i, radius = 18 })
	local fw, fh = HW - 8, HALF_H - 8
	local as = math.min(fh - (PHONE and 16 or 22), PHONE and 70 or 104)
	local ax = PHONE and 10 or 16
	ctx.art(c, ax + as / 2, fh / 2, math.floor(fw * 1.6), 0.24, as * 1.4, { ax, (fh - as) / 2, as, as }, st.icon)
	local pW, pH = PHONE and 104 or 140, PHONE and 42 or 56
	local tx = ax + as + (PHONE and 10 or 16)
	local tw = fw - tx - pW - (PHONE and 18 or 26)
	otext(c.face, { name = "StepTitle", text = st.t, x = tx, y = math.floor(fh / 2) - (PHONE and 28 or 40), w = tw, h = PHONE and 28 or 40,
		size = fitSize(st.t, PHONE and 24 or 34, tw), sw = PHONE and 7 or 9, sh = 3, z = 12, alignX = Enum.TextXAlignment.Left })
	otext(c.face, { name = "StepSub", text = st.s, x = tx, y = math.floor(fh / 2) + (PHONE and 2 or 4), w = tw, h = PHONE and 20 or 28,
		size = fitSize(st.s, PHONE and 15 or 21, tw), sw = 5, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left })
	local px, py = fw - pW - (PHONE and 8 or 14), math.floor((fh - pH) / 2)
	local pill = ctx.pill(c.face, px, py, pW, pH, st.btn, { pal = "green", size = PHONE and 22 or 28, name = "StepBtn", noCascade = true, z = 14 })
	local badge = doneBadge(c.face, ax + as - 4, math.floor((fh - as) / 2) + as - 4, PHONE and 28 or 38, 30)
	steps[st.key] = { card = c, pill = pill, badge = badge, def = st, px = px, py = py, pW = pW, pH = pH }
end
-- COMING SOON ribbon over the group card while ShopConfig.GroupId == 0
if not groupOn then
	local g = steps.group
	g.pill.slot.Visible = false
	-- gui2 (Nov 2): the ribbon sits exactly where the GO! pill would be (it used to be 36-48 px wider and covered "Join Group!");
	-- COMING / SOON on two lines so the words stay big on phones
	local rw, rh = g.pW + (PHONE and 8 or 10), g.pH + (PHONE and 6 or 8)
	local rib = frame(g.card.face, { Name = "ComingSoon", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(g.px + g.pW / 2, g.py + g.pH / 2), Size = UDim2.fromOffset(rw, rh), Rotation = -6,
		BackgroundColor3 = WHITE, ZIndex = 26 })
	corner(rib, 10) stroke(rib, 3) K.grad(rib, "grey")
	K.gloss(rib, rh, 10, 26)
	local lh = math.floor((rh - 4) / 2)
	local ls = math.min(fitSize("COMING", PHONE and 18 or 23, rw - 14), lh + 2)
	otext(rib, { name = "SoonText", text = "COMING", x = 0, y = 1, w = rw, h = lh, size = ls, sw = 5, sh = 2, z = 27 })
	otext(rib, { name = "SoonText2", text = "SOON", x = 0, y = 1 + lh, w = rw, h = lh, size = ls, sw = 5, sh = 2, z = 27 })
	hit(rib, "SoonBtn", 28).Activated:Connect(function() K.sfx("Click", 0.4) ctx.toast("The group is coming soon!", NAVY) end)
end

-- ===== 3. prize bar: 10 Free Rolls! + timer + Steps X/Y + Claim! =====
local prize = ctx.card(panel, X, PRIZE_Y, CW, PRIZE_H, CODES_PURPLE, { name = "ClaimBar", hero = true, radius = 20 })
local bfw, bfh = CW - 8, PRIZE_H - 8
local PAS = math.min(bfh - (PHONE and 14 or 22), PHONE and 86 or 124)
local PAX = PHONE and 12 or 20
ctx.art(prize, PAX + PAS / 2, bfh / 2, PHONE and 600 or 900, 0.26, PAS * 1.4, { PAX, (bfh - PAS) / 2, PAS, PAS }, ICON.cur_roll3, { raySpeed = 7 })
local cPW, cPH = PHONE and 170 or 240, PHONE and 60 or 84
local claimPill = ctx.pill(prize.face, bfw - cPW - (PHONE and 10 or 18), math.floor((bfh - cPH) / 2), cPW, cPH, "Claim!",
	{ pal = "grey", size = PHONE and 30 or 42, name = "ClaimBtn", noCascade = true, z = 14, strokeW = 5 })
local claimPulse = new("UIScale", { Name = "ReadyPulse", Scale = 1 }, claimPill.pop)
local ptx = PAX + PAS + (PHONE and 12 or 20)
local ptw = bfw - ptx - cPW - (PHONE and 22 or 36)
otext(prize.face, { name = "PrizeTitle", text = "10 Free Rolls!", x = ptx, y = PHONE and 6 or 14, w = ptw, h = PHONE and 30 or 44,
	size = fitSize("10 Free Rolls!", PHONE and 26 or 40, ptw), sw = PHONE and 8 or 10, sh = 3, z = 12, alignX = Enum.TextXAlignment.Left })
local TI = PHONE and 18 or 26
img(prize.face, ICON.hud_timer, { Name = "TimerIcon", Position = UDim2.fromOffset(ptx, (PHONE and 37 or 59)), Size = UDim2.fromOffset(TI, TI), ZIndex = 12 })
local _, setPrizeSub = otext(prize.face, { name = "PrizeSub", text = "Every 24 hours", x = ptx + TI + 6, y = PHONE and 36 or 58, w = ptw - TI - 6,
	h = PHONE and 20 or 28, size = PHONE and 16 or 22, sw = 5, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left, color = K.GOLD })
local SBH = PHONE and 24 or 34
local stepBar = ctx.bar(prize.face, ptx, bfh - SBH - (PHONE and 8 or 16), ptw, SBH, { name = "StepBar", pal = "lime", z = 12, size = PHONE and 15 or 20 })

-- ===== state =====
local function stepDone(key)
	if key == "group" then return groupOn and player:GetAttribute("InviteStep_Group") == true end
	return player:GetAttribute(steps[key] and steps[key].def.attr or "InviteStep_Invite") == true
end
local function inviteDone() return player:GetAttribute("InviteStep_Invite") == true end
local function activeCount()
	local n, done = 2, 0 -- invite + favorite (+ group when it exists)
	if groupOn then n += 1 end
	if inviteDone() then done += 1 end
	for _, k in ipairs({ "favorite", "group" }) do
		if (k ~= "group" or groupOn) and stepDone(k) then done += 1 end
	end
	return done, n
end
local function timeLeft()
	local last = tonumber(player:GetAttribute("InviteRollsLastClaim")) or 0
	if last <= 0 then return 0 end
	return math.max(0, last + COOLDOWN - serverNow())
end
-- toast text naming the active steps still to do
local function missingText()
	local m = {}
	if not inviteDone() then table.insert(m, "Invite") end
	if not stepDone("favorite") then table.insert(m, "Favorite") end
	if groupOn and not stepDone("group") then table.insert(m, "Join Group") end
	if #m == 0 then return "Do ALL the steps to get your 10 rolls!" end
	return "Do these first: " .. table.concat(m, ", ") .. "!"
end
local pending = {}
local claiming = false
local lastState
local function refresh()
	balText.Text = K.format(player:GetAttribute("Rolls") or 0)
	invBadge.Visible = inviteDone()
	invPill.set(inviteDone() and "DONE!" or "Invite!")
	setInvSub(inviteDone() and "Invite more friends anytime!" or "Send an invite to a friend!")
	for _, k in ipairs({ "favorite", "group" }) do
		local s = steps[k]
		if k ~= "group" or groupOn then
			local d = stepDone(k)
			s.badge.Visible = d
			if not pending[k] then
				ctx.setPal(s.pill, d and "grey" or "green")
				s.pill.set(d and "DONE!" or s.def.btn)
			end
		end
	end
	local done, n = activeCount()
	local left = timeLeft()
	local state
	stepBar.set(done / n, string.format("Steps %d/%d", done, n))
	if left > 0 then
		state = "wait"
		setPrizeSub("Ready in " .. hms(left))
	elseif done < n then
		state = "locked"
		setPrizeSub("Every 24 hours")
	else
		state = "ready"
		setPrizeSub("Every 24 hours")
	end
	if not claiming then claimPill.set("Claim!") end
	if state ~= lastState then
		lastState = state
		ctx.setPal(claimPill, state == "ready" and "green" or "grey")
		claimPulse.Scale = 1
	end
	-- HUD dot on the Free Rolls button: the 10 rolls are up for grabs (24 h passed)
	local hud = player:FindFirstChildOfClass("PlayerGui") and player:FindFirstChildOfClass("PlayerGui"):FindFirstChild("HUD")
	local btn = hud and hud:FindFirstChild("Icon")
	if btn and btn:IsA("GuiObject") then
		local dot = btn:FindFirstChild("RewardsDot")
		if not dot then
			dot = new("Frame", { Name = "RewardsDot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.16),
				Size = UDim2.fromScale(0.34, 0.34), BackgroundColor3 = hex("F2423C"), ZIndex = (btn.ZIndex or 1) + 5 }, btn)
			new("UIAspectRatioConstraint", { AspectRatio = 1 }, dot)
			corner(dot, 999)
			stroke(dot, 2.5)
			new("TextLabel", { Name = "Bang", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "!", TextScaled = true,
				Font = K.FONT, TextColor3 = Color3.new(1, 1, 1), ZIndex = (btn.ZIndex or 1) + 6 }, dot)
		end
		dot.Visible = left <= 0
	end
	return state
end

local function fireStep(key)
	if remote then remote:FireServer("step", key) end
end
-- invite: Roblox's own prompt; done when the prompt closes with someone invited (stays tappable to invite more)
local inviteOpenedAt
local function onInviteClosed(sender, recipientIds)
	if sender ~= player then return end
	local sent = type(recipientIds) == "table" and #recipientIds > 0
	-- some platforms report an empty list even after sending; a prompt kept open a few seconds counts too (honor system)
	local engaged = inviteOpenedAt ~= nil and (os.clock() - inviteOpenedAt) >= 4
	inviteOpenedAt = nil
	if sent or engaged then
		if not inviteDone() then fireStep("invite") ctx.toast("Invite sent! Step done!", hex("1FAA50")) end
	elseif not inviteDone() then
		ctx.toast("Invite a friend to finish this step!", NAVY)
	end
end
if SocialService then pcall(function() SocialService.GameInvitePromptClosed:Connect(onInviteClosed) end) end
invPill.btn.Activated:Connect(function()
	task.spawn(function()
		local okCan, can = pcall(function() return SocialService and SocialService:CanSendGameInviteAsync(player) end)
		if okCan and can then
			inviteOpenedAt = os.clock()
			local ok = pcall(function() SocialService:PromptGameInvite(player) end)
			if not ok then inviteOpenedAt = nil ctx.toast("Invites aren't available right now", NAVY) end
		else
			ctx.toast("Invites aren't available on this device", NAVY)
		end
	end)
end)
-- favorite: Roblox's real favorite prompt (v46 flow)
local function isFavorited()
	local ok, fav = pcall(function() return AvatarEditorService:GetFavorite(game.PlaceId, Enum.AvatarItemType.Asset) end)
	return ok and fav == true
end
local function promptFavorite()
	if isFavorited() then return true end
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
steps.favorite.pill.btn.Activated:Connect(function()
	if stepDone("favorite") or pending.favorite then return end
	pending.favorite = true
	steps.favorite.pill.set("...")
	task.spawn(function()
		local fav = promptFavorite()
		pending.favorite = nil
		if fav then fireStep("favorite") ctx.toast("Thanks for the favorite! Step done!", hex("1FAA50"))
		else ctx.toast("Tap the star to favorite the game!", NAVY) end
		task.delay(0.6, refresh)
		refresh()
	end)
end)
-- group: server-checked (IsInGroup); "COMING SOON" while ShopConfig.GroupId == 0
steps.group.pill.btn.Activated:Connect(function()
	if not groupOn then ctx.toast("The group is coming soon!", NAVY) return end
	if stepDone("group") or pending.group then return end
	pending.group = true
	steps.group.pill.set("...")
	task.spawn(function()
		local ok = pcall(function() return game:GetService("GroupService"):PromptJoinAsync(GROUP) end)
		if not ok then ctx.toast("Join the group from the game page!", NAVY) end
		if remote then remote:FireServer("group") end
		task.wait(2)
		pending.group = nil
		refresh()
		if not stepDone("group") and ok then ctx.toast("Join the group to finish this step!", NAVY) end
	end)
end)
-- claim (grey when not ready; a tap then says what is missing)
claimPill.btn.Activated:Connect(function()
	local st = refresh()
	if st == "wait" then ctx.toast("Next 10 rolls in " .. hms(timeLeft()) .. "!", NAVY) return end
	if st == "locked" then ctx.toast(missingText(), NAVY) return end
	if claiming or not remote then return end
	claiming = true
	claimPill.set("...")
	remote:FireServer("claim")
	task.delay(5, function() if claiming then claiming = false refresh() end end)
end)
if remote then
	remote.OnClientEvent:Connect(function(status, a)
		claiming = false
		if status == "claimed" then
			K.sfx("Claim", 0.6)
			if not K.reduced() and gui.Enabled then
				-- dice burst out of the prize bar
				local ap, as = prize.slot.AbsolutePosition, prize.slot.AbsoluteSize
				local p = ap + Vector2.new(as.X * 0.12, as.Y * 0.5)
				ctx.fx:burst(ctx.overlay, ICON.cur_roll, p, ctx.fitScale.Scale, 12)
				ctx.fx:burst(ctx.overlay, ART.fx_sparkle, p, ctx.fitScale.Scale)
			end
			ctx.toast("+" .. tostring(a or REWARD) .. " Rolls! Spend them in Roll!", hex("1FAA50"))
		elseif status == "wait" then
			ctx.toast("Next 10 rolls in " .. hms(tonumber(a) or 0) .. "!", NAVY)
		elseif status == "steps" then
			ctx.toast(missingText(), NAVY)
		else
			ctx.toast("That didn't work, try again!", NAVY)
		end
		refresh()
	end)
end
for _, a in ipairs({ "InviteStep_Invite", "InviteStep_Favorite", "InviteStep_Group", "InviteRollsLastClaim", "Rolls" }) do
	player:GetAttributeChangedSignal(a):Connect(refresh)
end

-- ===== open / close =====
local function onOpen()
	if legacy then legacy.Visible = false end
	refresh()
	task.spawn(function()
		if not stepDone("favorite") and isFavorited() then fireStep("favorite") end
		if groupOn and not stepDone("group") and remote then remote:FireServer("group") end
	end)
end
ctx.opts.onOpen = function() onOpen() end
ctx.opts.onClose = function() claimPulse.Scale = 1 end
refresh()
-- 1 Hz: the countdown, the HUD dot, and a gentle pulse on Claim! while ready (only while open, off with ReducedMotion)
task.spawn(function()
	local up = false
	while gui.Parent do
		refresh()
		if lastState == "ready" and gui.Enabled and not K.reduced() then
			up = not up
			K.tween(claimPulse, 0.5, { Scale = up and 1.06 or 1 })
		elseif claimPulse.Scale ~= 1 then
			up = false
			claimPulse.Scale = 1
		end
		task.wait(1)
	end
end)
ctx.ready()
