-- RewardsViewNov12 (assistant GUI-E, Nov 12 2026 overnight, SOP Test): the Free Rolls / Invite Friends panel, reworked.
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
if game.PlaceId == 0 --[[ID]] and player.UserId == 0 --[[ID]] then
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
