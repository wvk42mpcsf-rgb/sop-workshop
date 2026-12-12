-- QuestsView v2 (Tab, gui2 lane, Oct 14 2026): FULL redesign of the Daily Quests drawer.
-- Look: a PAPER SCROLL drawer on the right edge. Cream rolled ends top and bottom (ink outline, end caps), a parchment body
-- with faint ruled lines and a ruler of ink ticks down the left edge, "QUESTS!" on the top roll with the quests icon hanging
-- off its corner. Each quest is a gradient card (red knock-outs, purple rolls, gold wins...) with its own custom icon chip,
-- an ink progress bar, and 3 reward chips (cash / XP / rolls, custom icons). Finished = pulsing lime CLAIM pill + gold ring.
-- Claimed = greyed card with a red DONE! stamp. The tab is a little scroll with a red count badge of claimable quests.
-- Signature: the scroll UNROLLS when it opens (bottom roll drops, body height 0 -> full in 0.18 s), and claiming THUMPS the
-- DONE! stamp in (1.6 -> 1, -14 deg, 0.12 s) with a 2 px shake.
-- Centring fix: v25/v54 centred the drawer on the FULL screen (DP.panelOffsetY only nudged it under the top bar); v2 centres
-- it in the area below the top bar and inside the safe area, on every device.
-- Same behaviour as v25/v54: the drawer root is still "Container" (LobbyHUDVisibility / PanelHud hide it), the tab slides
-- it in and out, the ToggleQuests attribute toggles it, same DeviceProfile fit, same data (DailyQuestUpdate list: id, name,
-- desc, goal, progress, claimed, rewardCash / rewardXP / rewardRolls), same claim (ClaimDailyQuest:FireServer(id)).
-- No DataStore code. Custom icons only. ROLLBACK: put the previous QuestsView back (ServerStorage.SOPvNNN_Removed).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
-- Nov 11 (the owner 9:53 PM: "it was v730 to v949 that's the one ... I want it to look like that"): the drawer is drawn in the
-- v949 look again (parchment rolls under the Shop skin, "QUESTS!" title, bold quest cards); the Nov 10 white look (SOPWhiteSkin)
-- is no longer applied here. Kept from later builds: quest-list cache read, edge/inset placement, closed-state hiding, 1.3x on PC.
-- ROLLBACK: v1076.
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = true
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 20
-- v1074 (the owner's iPhone, Nov 11): don't clip this gui at the camera-safe edge, so the closed tab sits at the real screen edge
-- exactly as v999 places it (on screens with no side inset this changes nothing).
gui.ClipToDeviceSafeArea = false
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end
local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local INK = hex("15131F")
-- Dark quest cards inside the existing scroll silhouette. Gold means there is a reward to act on.
local PANEL, CARD, DONE_CARD = hex("151D29"), hex("233040"), hex("1D2936")
local EDGE, TEXT, MUTED = hex("536C82"), hex("F4F7FA"), hex("BECEDE")
local TRACK, FILL, REWARD = hex("16212C"), hex("577E9C"), hex("F3C983")
local otext, frame, corner, stroke, img, new, ptext = K.otext, K.frame, K.corner, K.stroke, K.img, K.new, K.ptext
local tween = K.tween
local ICON = {
	ui_scroll = "rbxassetid://85472364967417",
	ui_stamp = "rbxassetid://90971163336434",
	hud_ko = "rbxassetid://111506393557292",
	cur_roll = "rbxassetid://80161755444471",
	hud_trophy = "rbxassetid://125136464314563",
	hud_timer = "rbxassetid://80031726661097",
	hud_streak = "rbxassetid://72559710570962",
	hud_gift = "rbxassetid://77095094093877",
	hud_crown = "rbxassetid://91387803537919",
	cur_cash = "rbxassetid://89949741033281",
	cur_xp = "rbxassetid://89540706322663",
}

local PARCH = { hex("FFF6D6"), hex("F6E2A8"), hex("DDBB72") } -- the rolled ends
local function parchGrad(o, rot) return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, PARCH[1]), ColorSequenceKeypoint.new(0.55, PARCH[2]), ColorSequenceKeypoint.new(1, PARCH[3]) }) }, o) end

-- looping motion while the drawer is open
local loops = {}
local function loop(obj, prop, from, to, t, style, rev, delay)
	local l = { obj = obj, prop = prop, from = from, to = to, t = t, style = style or Enum.EasingStyle.Linear, rev = rev or false, delay = delay or 0 }
	table.insert(loops, l)
	return l
end
local looping = false
local function playLoop(l)
	l.obj[l.prop] = l.from
	l.tw = TweenService:Create(l.obj, TweenInfo.new(l.t, l.style, Enum.EasingDirection.InOut, -1, l.rev, l.delay), { [l.prop] = l.to })
	l.tw:Play()
end
local function stopLoops() looping = false for _, l in ipairs(loops) do if l.tw then l.tw:Cancel() l.tw = nil end if l.obj.Parent then l.obj[l.prop] = l.from end end end
local function startLoops()
	stopLoops()
	if K.reduced() then return end
	looping = true
	for _, l in ipairs(loops) do if l.obj.Parent then playLoop(l) end end
end
local function pruneLoops() local keep = {} for _, l in ipairs(loops) do if l.obj.Parent then table.insert(keep, l) elseif l.tw then l.tw:Cancel() end end loops = keep end

local PANEL_W, PANEL_H, TAB_W, TAB_H = 400, 612, 50, 120 -- 612: all 3 quests show without scrolling on PC / iPad
local HIDDEN_X, SHOWN_X = PANEL_W, 0
local ROLL_H = 40
local container = frame(gui, { Name = "Container", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, HIDDEN_X, 0.5, 0),
	Size = UDim2.new(0, PANEL_W + TAB_W, 0, PANEL_H), ZIndex = 2 })
local qScale = new("UIScale", { Name = "DeviceScale", Scale = 1 }, container)
local tabHit
local isOpen = false
local roundHidden = false -- v257: true while this player is in a round (drawer + tab hidden)
local curH = PANEL_H
-- the area below Roblox's top bar (and outside notches / home bar): the drawer is centred in THIS, not on the full screen
local function area()
	local top = math.max(DP.Safe.Top or 0, DP.TopInset or 0) + (DP.Margin or 16)
	local bottom = DP.Viewport.Y - (DP.Safe.Bottom or 0) - (DP.Margin or 16)
	return top, bottom
end
local function qFit()
	local top, bottom = area()
	local avail = bottom - top
	local ph = PANEL_H
	if DP.IsPhone then ph = math.floor(math.clamp(avail / DP.HudScale, 300, PANEL_H)) end
	container.Size = UDim2.new(0, PANEL_W + TAB_W, 0, ph)
	curH = ph
	local boost = (not DP.IsPhone and not DP.IsTablet and not DP.IsConsole) and 1.3 or 1 -- Nov 10: PC drawer read tiny at 1x
	local s = math.min(DP.HudScale * boost, avail / ph)
	qScale.Scale = s
	if tabHit then
		-- Leave the visible tab and its edge position alone; extend its hit area inwards on touch.
		local w = DP.IsTouch and math.max(TAB_W, math.ceil(44 / math.max(s, 0.01))) or TAB_W
		tabHit.Size = UDim2.fromOffset(w, TAB_H)
	end
	return s, ph
end
local function qPos(state)
	local s, ph = qFit()
	local top, bottom = area()
	-- the gui ignores the inset, so (0.5, off) is the screen centre; move it to the centre of the area below the top bar
	local off = math.floor((top + bottom) / 2 - DP.Viewport.Y / 2 + 0.5)
	-- v1074: open = 8 px inside the safe edge (this gui already ends at it; v999 added the inset twice when open).
	-- v1075 (the owner's iPhone, Nov 11 9:22 PM: "extend that out just a little"): closed = the whole tab on screen, its right side
	-- flush with the real screen edge (v999/v1074 left 4*s + 8 px of it past the edge, cutting the "<" in half).
	-- tab right = container right - (PANEL_W + TAB_W - 4 - TAB_W) * s = container right - (PANEL_W - 4) * s.
	-- v1076 (the owner's iPhone 16 Pro, Nov 11 9:30 PM: "when I open it there's way too much damn space to the right side"): this gui
	-- ends at the safe edge (ScreenInsets DeviceSafeInsets; iOS reports the landscape inset on BOTH sides, ~59 pt), so open now adds
	-- that inset back: the open panel sits 8 px from the REAL right screen edge, as v999 looks on a phone with no right inset.
	-- (Not clipped: ClipToDeviceSafeArea is false since v1074.) Closed tab and vertical position unchanged from v1075.
	-- GuiRedesignNov15: on touch screens the OPEN drawer is pulled left so it never covers Roblox's jump button (it sat on top of
	-- it and the chat corner). Closed tab and desktop unchanged. ReplicatedStorage.GuiRedesignNov15 = false -> the line below as before.
	local clr15 = 0
	do
		local sw15 = RS:FindFirstChild("GuiRedesignNov15")
		if state and sw15 and sw15:IsA("BoolValue") and sw15.Value == true and (DP.IsPhone or DP.IsTouch) then
			pcall(function()
				local tg = player.PlayerGui:FindFirstChild("TouchGui")
				local jb = tg and tg:FindFirstChild("JumpButton", true)
				if jb and jb:IsA("GuiObject") and jb.AbsoluteSize.X > 4 then
					-- v1410: only pull when the jump button actually overlaps the drawer's vertical range
					local jbTop = jb.AbsolutePosition.Y
					local jbBot = jbTop + jb.AbsoluteSize.Y
					local dTop, dBot = area()
					if jbBot > dTop and jbTop < dBot then
						local vx = DP.Viewport.X
						clr15 = math.clamp(vx - jb.AbsolutePosition.X, 0, vx * 0.3)
					end
				end
			end)
		end
	end
	-- v1410 (the owner's playtest, Dec 12): the open drawer sat ~110 px off the right edge on the iPhone. Two causes:
	-- the sideways-rotation state made iOS report the portrait insets in landscape space (Safe.Right inflated), and the
	-- GuiRedesignNov15 jump-button pull fired on every touch screen even when the jump button is nowhere near the drawer
	-- (on a portrait phone it sits below the centred drawer, so no pull is needed at all). Cap the inset and only pull when
	-- the jump button actually overlaps the drawer's vertical range.
	local rightInset = math.min(DP.Safe.Right or 0, 60)
	return UDim2.new(1, state and (rightInset - 8 - clr15) or ((PANEL_W - 4) * s + rightInset), 0.5, off)
end

-- ===== the tab: a little scroll with a red count badge =====
local tabWrap = frame(container, { Name = "TabWrap", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(TAB_W, TAB_H), ZIndex = 3 })
local tabDrop = frame(tabWrap, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 10, 25), BackgroundTransparency = 0.5, ZIndex = 3 })
corner(tabDrop, 14)
local tabFace = frame(tabWrap, { Name = "TabFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 4 })
corner(tabFace, 14) stroke(tabFace, 4)
parchGrad(tabFace, 0)
K.gloss(tabFace, TAB_H, 14, 4)
local tab = new("TextButton", { Name = "Tab", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(TAB_W, TAB_H), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "", ZIndex = 4 }, tabWrap)
tabHit = tab
local tabIcon = img(tabWrap, ICON.ui_scroll, { Name = "TabIcon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(42, 42), ZIndex = 6 })
local _, setChev = otext(tabWrap, { name = "Chevron", text = "<", x = 0, y = 60, w = TAB_W, h = 44, size = 36, sw = 9, sh = 3, z = 6 })
local tabScale = new("UIScale", { Scale = 1 }, tabWrap)
local badge = frame(tabWrap, { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(2, 4), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = WHITE, ZIndex = 8, Visible = false })
corner(badge, 15) stroke(badge, 3)
K.grad(badge, "red")
local _, setBadge = otext(badge, { name = "BadgeText", text = "0", x = 0, y = -1, w = 30, h = 30, size = 18, sw = 5, sh = 2, z = 9 })
local badgeScale = new("UIScale", { Scale = 1 }, badge)

-- ===== the scroll =====
local outer = frame(container, { Name = "Outer", Position = UDim2.new(0, TAB_W + 6, 0, 0), Size = UDim2.new(0, PANEL_W - 6, 1, 0), ZIndex = 2 })
local OW = PANEL_W - 6
local function roll(name, y)
	local r = frame(outer, { Name = name, Position = UDim2.fromOffset(-6, y), Size = UDim2.new(1, 12, 0, ROLL_H), ZIndex = 20 })
	local d = frame(r, { Name = "Drop", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 10, 25), BackgroundTransparency = 0.5, ZIndex = 20 })
	corner(d, ROLL_H / 2)
	local f = frame(r, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 21 })
	corner(f, ROLL_H / 2) stroke(f, 4)
	parchGrad(f)
	K.gloss(f, ROLL_H, ROLL_H / 2, 21)
	for _, side in ipairs({ 0, 1 }) do -- the end caps (rolled paper seen end-on)
		local cap = frame(f, { Name = "Cap", AnchorPoint = Vector2.new(side, 0.5), Position = UDim2.new(side, side == 0 and 4 or -4, 0.5, 0), Size = UDim2.fromOffset(ROLL_H - 12, ROLL_H - 6),
			BackgroundColor3 = PARCH[3], ZIndex = 23 })
		corner(cap, (ROLL_H - 6) / 2) stroke(cap, 3)
		local inner = frame(cap, { Name = "Core", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.42), BackgroundColor3 = hex("A8823F"), ZIndex = 24 })
		corner(inner, 20)
	end
	return r, f
end
-- body (what unrolls): a clip under the top roll; the bottom roll rides its bottom edge
local clip = frame(outer, { Name = "BodyClip", Position = UDim2.fromOffset(0, ROLL_H / 2), Size = UDim2.new(1, 0, 1, -ROLL_H), ClipsDescendants = true, ZIndex = 3 })
local pdrop = frame(clip, { Name = "PanelDrop", Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 1, 0), BackgroundColor3 = Color3.fromRGB(10, 10, 25), BackgroundTransparency = 0.6, ZIndex = 3 })
local body = frame(clip, { Name = "Panel", Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -14, 1, -2), BackgroundColor3 = PANEL, ClipsDescendants = true, ZIndex = 4 })
stroke(body, 1.5, EDGE)
-- v253: no ruled lines / red margin / ruler ticks (the owner: "irrelevant, chalk the paper effect"): a clean flat cream body
local topRoll, topFace = roll("TopRoll", 0)
local botRoll = roll("BottomRoll", 0)
local function placeBottom(h) botRoll.Position = UDim2.new(0, -6, 0, ROLL_H / 2 + h - ROLL_H / 2) end
otext(topFace, { name = "Title", text = "Quests", x = 70, y = -2, w = 220, h = ROLL_H, size = 30, sw = 8, sh = 3, z = 26, alignX = Enum.TextXAlignment.Left })
local titleIcon = K.shadowedImg(topRoll, ART.ic_quests or ICON.ui_scroll, -14, -26, 78, 78, 30, 3, 0.5, "TitleIcon")
titleIcon.Rotation = -10
ptext(body, { name = "Sub", text = "New quests every day", x = 18, y = ROLL_H / 2 + 6, w = OW - 40, h = 24, size = 18, color = MUTED, alignX = Enum.TextXAlignment.Left, z = 6 })

local scroll = new("ScrollingFrame", { Name = "Scroll", Position = UDim2.fromOffset(14, ROLL_H / 2 + 34), Size = UDim2.new(1, -22, 1, -(ROLL_H / 2 + 34) - ROLL_H / 2 - 6), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = EDGE, CanvasSize = UDim2.new(), ZIndex = 6, Selectable = false }, body)
local CW = OW - 14 - 22 - 10

local function questStyle(q, i)
	local n = string.lower((q.name or "") .. " " .. (q.desc or ""))
	if n:find("knock") or n:find("elim") or n:find("kill") then return "red", ICON.hud_ko end
	if n:find("roll") then return "purple", ICON.cur_roll end
	if n:find("win") or n:find("champion") or n:find("victor") then return "gold", ICON.hud_trophy end
	if n:find("play") or n:find("round") or n:find("survive") then return "blue", ICON.hud_timer end
	local cyc = { { "orange", ICON.hud_streak }, { "pink", ICON.hud_gift }, { "green", ICON.hud_crown } }
	local c = cyc[((i - 1) % 3) + 1]
	return c[1], c[2]
end
local function rewardChip(parent, x, w, icon, text)
	local h = 32
	local f = frame(parent, { Name = "Chip", Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, h), BackgroundColor3 = TRACK, ZIndex = 9 })
	corner(f, 10) stroke(f, 1, EDGE)
	img(f, icon, { Name = "ChipIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -6, 0.5, -1), Size = UDim2.fromOffset(38, 38), ZIndex = 10 })
	local size = 20
	while size > 14 and K.textW(text, size) > w - 40 do size -= 1 end
	ptext(f, { name = "ChipText", text = text, x = 32, y = 0, w = w - 36, h = h, size = size, color = TEXT, z = 10 })
	return f
end

local stampNext = {} -- quest ids claimed from this drawer: their stamp thumps in on the next update
local isTouchOnly = UIS.TouchEnabled and not UIS.MouseEnabled
local function shake()
	if K.reduced() then return end
	local p0 = outer.Position
	task.spawn(function()
		for _, dx in ipairs({ 2, -2, 1, -1, 0 }) do outer.Position = p0 + UDim2.fromOffset(dx, 0) task.wait(0.03) end
		outer.Position = p0
	end)
end
local function buildQuests(data, waitingText)
	for _, c in ipairs(scroll:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	pruneLoops()
	local claimable = 0
	if type(data) ~= "table" or #data == 0 then
		scroll.CanvasSize = UDim2.new()
		local f = frame(scroll, { Name = "Empty", Size = UDim2.new(1, 0, 0, 80), ZIndex = 7 })
		img(f, ICON.ui_scroll, { Name = "EmptyIcon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(44, 44), ImageTransparency = 0.3, ZIndex = 7 })
		ptext(f, { name = "EmptyText", text = waitingText or "No quests right now", x = 0, y = 52, w = CW, h = 26, size = 20, color = TEXT, z = 7 })
		badge.Visible = false
		return
	end
	local CH = 140
	for i, q in ipairs(data) do
		local claimed = q.claimed == true
		local goal = math.max(q.goal or 1, 1)
		local prog = math.min(q.progress or 0, goal)
		local done = prog >= goal
		local _, icon = questStyle(q, i)
		if done and not claimed then claimable += 1 end
		local slot = frame(scroll, { Name = "Quest_" .. tostring(q.id), Position = UDim2.fromOffset(4, 6 + (i - 1) * (CH + 14)), Size = UDim2.new(1, -12, 0, CH + 6), ZIndex = 7 })
		scroll.CanvasSize = UDim2.fromOffset(0, 6 + i * (CH + 14) + 6)
		local hov = frame(slot, { Name = "Hov", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 7 })
		local hs = new("UIScale", { Scale = 1 }, hov)
		local d = frame(hov, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, CH), BackgroundColor3 = Color3.fromRGB(10, 10, 25), BackgroundTransparency = 0.8, ZIndex = 7 })
		corner(d, 22)
		local face = frame(hov, { Name = "Face", Size = UDim2.new(1, 0, 0, CH), BackgroundColor3 = claimed and DONE_CARD or CARD, ClipsDescendants = true, ZIndex = 8 })
		corner(face, 16)
		stroke(face, 1.5, done and not claimed and REWARD or EDGE)
		-- icon chip
		local chip = frame(face, { Name = "IconChip", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = WHITE, ZIndex = 10 })
		corner(chip, 28) stroke(chip, 3)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("E9ECF5")) }, chip)
		img(chip, icon, { Name = "QuestIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(44, 44), ZIndex = 11 })
		local tw = CW - 12 - 76 - ((done or claimed) and 112 or 6)
		local name = q.name or "Quest"
		local ns = 23
		while ns > 16 and K.textW(name, ns) > tw do ns -= 1 end
		local heading = ptext(face, { name = "QuestName", text = name, x = 76, y = 8, w = tw, h = 28, size = ns, color = TEXT, z = 12, alignX = Enum.TextXAlignment.Left })
		heading.TextTruncate = Enum.TextTruncate.AtEnd
		local desc = (q.desc and #q.desc > 0) and q.desc or ""
		-- v253: the description stays LEFT of the CLAIM tag (was clipped under it) and wraps to 2 lines if it still doesn't fit
		local dw = tw - 6
		local ds = 16
		while ds > 13 and K.textW(desc, ds) > dw do ds -= 1 end
		local dwrap = K.textW(desc, ds) > dw
		ptext(face, { name = "QuestDesc", text = desc, x = 76, y = dwrap and 35 or 38, w = dw, h = dwrap and 34 or 22, size = ds, color = MUTED, z = 12, alignX = Enum.TextXAlignment.Left, wrap = dwrap, lineH = dwrap and 0.95 or 1 })
		-- ink progress bar
		local trW = CW - 12 - 20
		local tr = frame(face, { Name = "Bar", Position = UDim2.fromOffset(10, 72), Size = UDim2.fromOffset(trW, 22), BackgroundColor3 = TRACK, ZIndex = 12 })
		corner(tr, 11) stroke(tr, 1, EDGE)
		local frac = math.clamp(prog / goal, 0, 1)
		if frac > 0 then
			local fill = frame(tr, { Name = "Fill", Size = UDim2.fromScale(math.max(frac, 22 / trW), 1), BackgroundColor3 = FILL, ZIndex = 13 })
			corner(fill, 11)
		end
		otext(tr, { name = "BarText", text = claimed and "Claimed" or (prog .. " / " .. tostring(goal)), x = 0, y = -1, w = trW, h = 22, size = 16, sw = 5, sh = 2, z = 15 })
		-- rewards
		local row = frame(face, { Name = "Rewards", Position = UDim2.fromOffset(16, 100), Size = UDim2.fromOffset(trW - 6, 32), ZIndex = 9 })
		local GAPW = 14
		local pw = math.floor((trW - 6 - 2 * GAPW) / 3)
		rewardChip(row, 6, pw - 6, ICON.cur_cash, K.format(q.rewardCash or 0))
		rewardChip(row, 6 + pw + GAPW, pw - 6, ICON.cur_xp, tostring(q.rewardXP or 0))
		rewardChip(row, 6 + 2 * (pw + GAPW), pw - 6, ICON.cur_roll, tostring(q.rewardRolls or 0))
		if claimed then
			local st = img(slot, ICON.ui_stamp, { Name = "DoneStamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -61, 0, 34), Size = UDim2.fromOffset(96, 52), Rotation = -7, ZIndex = 30 })
			if stampNext[q.id] then
				stampNext[q.id] = nil
				if not K.reduced() then
					local ss = new("UIScale", { Scale = 1.6 }, st)
					st.ImageTransparency = 0.4
					TweenService:Create(ss, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
					TweenService:Create(st, TweenInfo.new(0.12), { ImageTransparency = 0 }):Play()
					task.delay(0.1, shake)
				end
			end
		elseif done then
			local tag = frame(slot, { Name = "ClaimTag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(98, 40), BackgroundColor3 = REWARD, ZIndex = 30 })
			corner(tag, 11)
			ptext(tag, { name = "ClaimText", text = "Claim", x = 0, y = 0, w = 98, h = 40, size = 21, color = INK, z = 31 })
			local btn = new("TextButton", { Name = "Button", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 40, Selectable = true }, slot)
			if not isTouchOnly then
				btn.MouseEnter:Connect(function() tween(hs, 0.08, { Scale = 1.03 }) end)
				btn.MouseLeave:Connect(function() tween(hs, 0.08, { Scale = 1 }) end)
			end
			btn.MouseButton1Down:Connect(function() tween(hs, 0.06, { Scale = 0.95 }) end)
			btn.MouseButton1Up:Connect(function() tween(hs, 0.10, { Scale = 1 }, Enum.EasingStyle.Back) end)
			btn.Activated:Connect(function()
				tween(hs, 0.10, { Scale = 1 }, Enum.EasingStyle.Back)
				K.sfx("Claim", 0.5)
				local ev = RS:FindFirstChild("ClaimDailyQuest")
				if ev then
					stampNext[q.id] = true
					ev:FireServer(q.id)
				end
			end)
		end
	end
	badge.Visible = claimable > 0
	setBadge(tostring(claimable))
	if claimable > 0 and not K.reduced() then
		badgeScale.Scale = 1.4
		tween(badgeScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

-- Keep in-flight drawer tweens from restoring stale phone/rotation dimensions.
local drawerTweens = {}
local function stopDrawerTweens()
	for _, tw in ipairs(drawerTweens) do tw:Cancel() end
	table.clear(drawerTweens)
end
local function drawerTween(object, info, goal)
	local tw = TweenService:Create(object, info, goal)
	table.insert(drawerTweens, tw)
	return tw
end
local function setOpen(state)
	if state == true and roundHidden then return end -- v257: never opens (even invisibly) during a round
	isOpen = state
	stopDrawerTweens()
	gui:SetAttribute("QuestsOpen", state == true) -- v253: the mobile action buttons step aside while the drawer is open
	setChev(state and ">" or "<")
	local s, ph = qFit()
	-- v1075: the scroll (rolls, title icon, body) only exists on screen while open; closed shows the tab and nothing else
	-- (the title icon and the top roll's left end used to poke in at the right edge above the tab).
	if state then outer.Visible = true end
	local tw = drawerTween(container, TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = qPos(state) })
	if not state then tw.Completed:Connect(function() if not isOpen then outer.Visible = false end end) end
	tw:Play()
	local full = ph - ROLL_H
	if state then
		startLoops()
		if not K.reduced() then
			-- signature: the scroll unrolls (body 0 -> full, bottom roll rides its edge)
			clip.Size = UDim2.new(1, 0, 0, 0)
			placeBottom(0)
			drawerTween(clip, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.05), { Size = UDim2.new(1, 0, 0, full) }):Play()
			drawerTween(botRoll, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.05), { Position = UDim2.new(0, -6, 0, full) }):Play()
		else
			clip.Size = UDim2.new(1, 0, 0, full) placeBottom(full)
		end
	else
		stopLoops()
	end
end
local function layoutBody()
	stopDrawerTweens()
	local _, ph = qFit()
	local full = ph - ROLL_H
	clip.Size = UDim2.new(1, 0, 0, full)
	placeBottom(full)
end
layoutBody()
container.Position = qPos(false)
outer.Visible = false -- v1075: closed at start = tab only
DP.Changed:Connect(function() container.Position = qPos(isOpen) layoutBody() end)
tab.MouseButton1Click:Connect(function() K.sfx("Click", 0.4) setOpen(not isOpen) end)
tab.MouseEnter:Connect(function() tween(tabScale, 0.12, { Scale = 1.06 }) end)
tab.MouseLeave:Connect(function() tween(tabScale, 0.12, { Scale = 1 }) end)
gui:SetAttribute("ToggleQuests", 0)
gui:GetAttributeChangedSignal("ToggleQuests"):Connect(function() setOpen(not isOpen) end)
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function() if isOpen then startLoops() end end)

-- v257 (the owner 9:06 PM Oct 14: "players shouldn't be able to see the quests gui when they are in the round"): the whole
-- drawer AND its tab are hidden while this player is in a round (the server's InRound attribute, the same signal the
-- action HUD uses), closing it first if it was open. Back in the lobby it comes back. If anything else shows it again
-- mid-round (a panel closing, a respawn), it is hidden again at once.
local function applyRound()
	if player:GetAttribute("InRound") == true then
		if not roundHidden then
			roundHidden = true
			if isOpen then setOpen(false) end
		end
		if container.Visible then container.Visible = false end
	elseif roundHidden then
		roundHidden = false
		container.Visible = true
	end
	gui:SetAttribute("RoundHidden", roundHidden)
end
player:GetAttributeChangedSignal("InRound"):Connect(applyRound)
container:GetPropertyChangedSignal("Visible"):Connect(function()
	if roundHidden and container.Visible then container.Visible = false end
end)
applyRound()

-- quest-list fix (v1073) (the owner Nov 11: "it said no quests available"): the server sends the list ONCE about 1 s after join
-- and SOPFeelExtras (starts first) keeps a copy in shared.SOPQuestList; start from that copy, and pick it up if it lands in
-- the next 30 s. Display only: claims, rewards and progress stay the server's.
local gotList = false
local updateEvent = RS:WaitForChild("DailyQuestUpdate", 5)
if updateEvent then
	updateEvent.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then return end
		shared.SOPQuestList = data
		gotList = true
		buildQuests(data)
	end)
end
if type(shared.SOPQuestList) == "table" then buildQuests(shared.SOPQuestList) gotList = true else buildQuests(nil, "Loading quests…") end
if not gotList then
	task.spawn(function()
		for _ = 1, 60 do
			task.wait(0.5)
			if gotList then return end
			if type(shared.SOPQuestList) == "table" then gotList = true buildQuests(shared.SOPQuestList) return end
		end
		if not gotList then buildQuests(nil, "Quests unavailable") end
	end)
end