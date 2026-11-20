-- SOPTutorialClient (assistant, Nov 10 2026, overnight). NEW-PLAYER TUTORIAL: 4 big simple cards, once per account, skippable.
-- the owner, Nov 9: the game is "too complicated esp for kids". Each card shows at the moment it matters and leaves by itself after
-- 3 s; it never blocks input (only its SKIP button is clickable) and never covers the middle of the screen (top slot, under the
-- round timer). Words match the device: PC (click / Q), phone & tablet (tap ITEM / BLESSING), console (R2 / Y; B = skip; SKIP is
-- selectable with a gold focus ring).
--   card "KNOCK PEOPLE OFF!"        lobby, ~3 s after the starter pick is done (or at the first round's FIGHT! if the lobby was skipped)
--   card "LAST ONE STANDING WINS!"  the first round's FIGHT! / 3-2-1 (while everyone is frozen)
--   card "GRAB ITEMS!"              the first round's GO! (your start item lands now)
--   card "USE YOUR BLESSING!"       3.6 s after GO!
--   anything not shown yet (knocked out early) shows in the lobby after that round. After the 4th card, or SKIP, the server saves
--   TutorialDone (SOPTutorialServer, SOPSettings_v1). Server attribute SOPTutorialDone: false = show, true / nil = don't.
-- The old auto-opening How to Play panel stays shut while this runs (HowToPlayView checks the same flag); it still opens from the
-- Arena screen. Look: WHITE panel (#FFFFFF -> #F3F6FB), navy #1E2A4A FredokaOne title, slate #5A6785 line, gold #F5B73B outline,
-- icon disc, timer bar and SKIP. No emoji, no uploads (existing icons + the settings icon sheet). Says "blessing".
-- SWITCH: ReplicatedStorage.NewPlayerTutorial (BoolValue) false = off. ROLLBACK: delete this script.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui")
local flag = RS:WaitForChild("NewPlayerTutorial", 20)
local remote = RS:WaitForChild("SOPTutorial", 20)
local event = RS:WaitForChild("RoundUIEvent", 20)
if not (flag and remote and event) then return end
local DP = nil
pcall(function() DP = require(RS:WaitForChild("DeviceProfile", 10)) end)
local F = nil
pcall(function() F = require(RS:WaitForChild("SOPFeelCore", 10)) end)

local WHITE = Color3.new(1, 1, 1)
local INNER = Color3.fromHex("F3F6FB")
local NAVY = Color3.fromHex("1E2A4A")
local SLATE = Color3.fromHex("5A6785")
local GOLD = Color3.fromHex("F5B73B")
local FONT = Enum.Font.FredokaOne
local SHEET = "rbxassetid://109779688296860" -- the Settings icon sheet (5 x 5 cells of 204 px)
local CARD_T = 3.0
-- Nov 10 polish (task 53686cfc, after the journey QA): after GO! on phones cards 3 + 4 sat mid-screen (over your own pillar) for
-- ~6.5 s. The cards that show after GO! are now "compact": up 2.6 s each (gone within 3 s), wait for the GO! badge to clear instead
-- of dropping under it, and sit just under the timer / ALIVE pills, smaller on phones. Lobby and countdown cards are unchanged.
-- Switch: ReplicatedStorage BoolValue "NewPlayerPolish" false = the old size, place and 3 s.
local CARD_T_ROUND = 2.6
local compactNow = false
local function polishOn()
	local v = RS:FindFirstChild("NewPlayerPolish")
	return not (v and v:IsA("BoolValue") and v.Value == false)
end

local function pending()
	return flag.Value == true and player:GetAttribute("SOPTutorialDone") == false
end
local function inRound() return player:GetAttribute("InRound") == true end
local function picking() return player:GetAttribute("StarterPickHold") == true or player:GetAttribute("StarterPickNeeded") == true end
-- Nov 10 journey QA (task b069d3e3): ONE BIG POP-UP AT A TIME in the lobby. Switch: ReplicatedStorage BoolValue "OnePopupAtATime"
-- (missing or true = on, false = the old timing). While another lobby pop-up owns the screen (the starter picker, the "You can get new
-- blessings by rolling!" hint, the roll screen, How to Play, a blessing cutscene) the lobby tutorial cards wait for it to close.
-- Before this, card 1 "KNOCK PEOPLE OFF!" came up at the same second as the roll hint, and on phones the hint covered the card's title.
local function queueOn()
	local v = RS:FindFirstChild("OnePopupAtATime")
	return not (v and v:IsA("BoolValue") and v.Value == false)
end
local function lobbyBusy()
	if not queueOn() then return false end
	if picking() or pg:FindFirstChild("StarterPickGui") or pg:FindFirstChild("StarterRollHint") then return true end
	for _, n in ipairs({ "RollUI", "HowToPlayGUI" }) do
		local g = pg:FindFirstChild(n)
		if g and g:IsA("ScreenGui") and g.Enabled then return true end
	end
	local cs = pg:FindFirstChild("SOPBlessingCutscene")
	if cs and cs:GetAttribute("Playing") then return true end
	return false
end
local function inCutscene() return (tonumber(player:GetAttribute("SOPCutsceneUntil")) or 0) > Workspace:GetServerTimeNow() end
local function padMode()
	if DP and DP.IsConsole then return true end
	local last = UIS:GetLastInputType()
	return last ~= nil and string.find(tostring(last), "Gamepad") ~= nil
end
local function touchMode()
	if padMode() then return false end
	if DP and DP.IsTouch and not UIS.MouseEnabled then return true end
	return UIS.TouchEnabled and not UIS.KeyboardEnabled
end

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

-- ===== the cards' words (device-matched) =====
local CARDS = {
	knock = { title = "KNOCK PEOPLE OFF!", icon = { "rbxassetid://112071342623441" },
		text = function() return "Push everyone off into the water. Higher % = they fly farther!" end },
	items = { title = "GRAB ITEMS!", icon = { SHEET, 18 },
		text = function()
			if padMode() then return "You get a new item every few seconds. PRESS R2 to use it." end
			if touchMode() then return "You get a new item every few seconds. TAP ITEM to use it." end
			return "You get a new item every few seconds. CLICK to use it."
		end },
	blessing = { title = "USE YOUR BLESSING!", icon = { SHEET, 13 },
		text = function()
			if padMode() then return "PRESS Y for your blessing's special move." end
			if touchMode() then return "TAP the BLESSING button for its special move." end
			return "PRESS Q for your blessing's special move."
		end },
	last = { title = "LAST ONE STANDING WINS!", icon = { "rbxassetid://125136464314563" },
		text = function() return "Don't fall in. Be the last one on a pillar!" end },
}
local ORDER = { "knock", "items", "blessing", "last" }
local shown = {} -- [card id] = true
local nShown = 0

-- ===== gui =====
local old = pg:FindFirstChild("SOPTutorialGUI")
if old then old:Destroy() end
local gui = new("ScreenGui", { Name = "SOPTutorialGUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = true }, pg)
local W, H = 620, 156
local card = new("Frame", { Name = "TutorialCard", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(W, H),
	BackgroundColor3 = WHITE, Visible = false, Active = false, Selectable = false }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 24) }, card)
new("UIStroke", { Color = GOLD, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, INNER) }, card)
local scale = new("UIScale", { Scale = 1 }, card)
local disc = new("Frame", { Name = "Disc", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 18, 0.5, -4),
	Size = UDim2.fromOffset(108, 108), BackgroundColor3 = GOLD }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
new("UIStroke", { Color = WHITE, Thickness = 4 }, disc)
local icon = new("ImageLabel", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.7, 0.7), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = "" }, disc)
local stepPill = new("TextLabel", { Name = "Step", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12),
	Size = UDim2.fromOffset(78, 30), BackgroundColor3 = GOLD, Font = FONT, Text = "", TextColor3 = NAVY, TextSize = 20 }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, stepPill)
local title = new("TextLabel", { Name = "Title", Position = UDim2.new(0, 142, 0, 14), Size = UDim2.new(1, -250, 0, 52),
	BackgroundTransparency = 1, Font = FONT, Text = "", TextColor3 = NAVY, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left }, card)
new("UITextSizeConstraint", { MaxTextSize = 46, MinTextSize = 18 }, title)
local body = new("TextLabel", { Name = "Body", Position = UDim2.new(0, 142, 0, 68), Size = UDim2.new(1, -310, 0, 64),
	BackgroundTransparency = 1, Font = FONT, Text = "", TextColor3 = SLATE, TextScaled = true, TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, card)
new("UITextSizeConstraint", { MaxTextSize = 26, MinTextSize = 14 }, body)
-- the gold focus ring a controller sees on SKIP
local ring = new("Frame", { Name = "GoldRing", BackgroundTransparency = 1, Size = UDim2.new(1, 12, 1, 12), Position = UDim2.fromOffset(-6, -6) })
new("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
new("UIStroke", { Color = GOLD, Thickness = 5 }, ring)
local skip = new("TextButton", { Name = "Skip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -18),
	Size = UDim2.fromOffset(136, 60), BackgroundColor3 = WHITE, AutoButtonColor = true, Font = FONT, Text = "SKIP",
	TextColor3 = NAVY, TextSize = 24, Selectable = true, SelectionImageObject = ring }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, skip)
new("UIStroke", { Color = GOLD, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, skip)
local barBg = new("Frame", { Name = "TimerBar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6),
	Size = UDim2.new(1, -60, 0, 6), BackgroundColor3 = INNER, BorderSizePixel = 0 }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, barBg)
local bar = new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, barBg)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)

local function baseScale()
	local s = (DP and DP.HudScale) or 1
	if DP and DP.IsPhone then s = math.min(s, compactNow and 0.6 or 0.72) end
	return math.clamp(s, 0.5, 1.4)
end
-- bug hunt 2 (Nov 10): on short screens (iPhone SE / iPhone 15 landscape) the top slot sat right on the 3-2-1-GO! badge
-- (CenterPopupGUI, 38 % down), so the first round's "LAST ONE STANDING" / "GRAB ITEMS" cards covered the countdown. While the
-- countdown badge is up and the card would touch it, the card drops just below the badge (kept on screen), then goes back up.
local function countBottom()
	local cg = pg:FindFirstChild("CenterPopupGUI")
	local pop = cg and cg:FindFirstChild("Popup")
	local inner = pop and pop:FindFirstChild("Inner")
	local badge = inner and inner:FindFirstChild("CountBadge")
	if not (cg and cg.Enabled ~= false and pop and pop.Visible and badge and badge.Visible) then return nil end
	local ok, y0, y1 = pcall(function()
		local off = cg.IgnoreGuiInset and 0 or GuiService:GetGuiInset().Y
		-- the badge's resting size (not its slam-in pop, which grows it for a moment)
		local ps = inner:FindFirstChild("PopScale")
		local k = (ps and ps:IsA("UIScale") and ps.Scale > 0.05) and ps.Scale or 1
		local cy = badge.AbsolutePosition.Y + badge.AbsoluteSize.Y / 2 + off
		local half = badge.AbsoluteSize.Y / 2 / k
		return cy - half, cy + half
	end)
	if ok then return y0, y1 end
	return nil
end
local function place()
	local top = ((DP and DP.TopInset) or 58) + 84
	if compactNow and DP and DP.IsPhone then top = ((DP and DP.TopInset) or 58) + 12 end
	local ct, cb
	if not compactNow then ct, cb = countBottom() end
	if ct and cb then
		local h = H * baseScale()
		local vh = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize.Y) or 0
		local touches = top < cb + 6 and top + h > ct - 6
		if touches and (vh <= 0 or cb + 8 + h <= vh - 6) then top = cb + 8 end
	end
	local want = UDim2.new(0.5, 0, 0, top)
	if card.Position ~= want then
		if card.Visible then tw(card, 0.15, { Position = want }) else card.Position = want end
	end
end
place()
if DP and DP.Changed then DP.Changed:Connect(place) end
task.spawn(function()
	local cg = pg:WaitForChild("CenterPopupGUI", 30)
	local pop = cg and cg:WaitForChild("Popup", 10)
	local inner = pop and pop:WaitForChild("Inner", 10)
	local badge = inner and inner:WaitForChild("CountBadge", 10)
	if pop then pop:GetPropertyChangedSignal("Visible"):Connect(place) end
	if badge then badge:GetPropertyChangedSignal("Visible"):Connect(place) end
end)

local seq = 0
local finished = false
local function hide()
	seq += 1
	shared.SOPTutorialCardUp = false
	if GuiService.SelectedObject == skip then GuiService.SelectedObject = nil end
	card.Visible = false
end
local function finish()
	if finished then return end
	finished = true
	hide()
	pcall(function() remote:FireServer("done") end)
end
local function show(id, compact)
	if finished or shown[id] or not pending() then return false end
	local c = CARDS[id]
	compactNow = compact == true and polishOn()
	local dur = compactNow and CARD_T_ROUND or CARD_T
	shown[id] = true
	nShown += 1
	seq += 1
	local my = seq
	title.Text = c.title
	body.Text = c.text()
	stepPill.Text = nShown .. " / 4"
	icon.Image = c.icon[1]
	if c.icon[2] then
		local i = c.icon[2]
		icon.ImageRectOffset = Vector2.new((i % 5) * 204, math.floor(i / 5) * 204)
		icon.ImageRectSize = Vector2.new(204, 204)
	else
		icon.ImageRectOffset = Vector2.zero
		icon.ImageRectSize = Vector2.zero
	end
	skip.Text = padMode() and "SKIP (B)" or "SKIP"
	shared.SOPTutorialCardUp = true
	place()
	card.Visible = true
	local b = baseScale()
	if F and F.reduced() then scale.Scale = b else scale.Scale = 0.4 * b tw(scale, 0.3, { Scale = b }, Enum.EasingStyle.Back) end
	bar.Size = UDim2.fromScale(1, 1)
	tw(bar, dur, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
	if F then pcall(F.sound, "MetalClick", 0.4, "SFX", { var = 0.05 }) end
	task.delay(dur, function()
		if seq ~= my then return end
		tw(scale, 0.18, { Scale = 0.6 * b }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.18, function()
			if seq ~= my then return end
			hide()
			if nShown >= #ORDER then finish() end
		end)
	end)
	return true
end
skip.Activated:Connect(finish)
UIS.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonB and card.Visible and (GuiService.SelectedObject == nil or GuiService.SelectedObject == skip) then
		finish()
	end
end)

-- ===== the moments =====
local roundSeq = 0
local queueRunning = false
-- bug hunt 2 (Nov 10): the lobby catch-up queue is only for a player who has PLAYED a round (knocked out before every card showed).
-- A new player who joined while a round was running (or before their first round) saw all 4 cards in a row in the lobby the moment
-- that round ended, and then nothing at their own first FIGHT! / GO!. Now they keep the GO! / blessing / last cards for their round.
local playedRound = inRound()
player:GetAttributeChangedSignal("InRound"):Connect(function() if inRound() then playedRound = true end end)
local function lobbyQueue()
	-- whatever is left (lobby first visit, or knocked out before every card was shown), one after another
	if queueRunning then return end
	queueRunning = true
	task.spawn(function()
		local ok = pcall(function()
		local my = roundSeq
		task.wait(1.5)
		for _, id in ipairs(ORDER) do
			if my ~= roundSeq or finished or not pending() or inRound() then return end
			if not shown[id] then
				while (picking() or inCutscene() or card.Visible or lobbyBusy()) and my == roundSeq and not inRound() do task.wait(0.3) end
				if my ~= roundSeq or inRound() then return end
				if show(id) then task.wait(CARD_T + 0.6) end
			end
		end
		end)
		queueRunning = false
		if not ok then hide() end
	end)
end

event.OnClientEvent:Connect(function(action, text)
	if finished or not pending() then return end
	if action == "RoundBanner" then
		roundSeq += 1
		if not inRound() then return end
		if not shown.knock then show("knock") else show("last") end
	elseif action == "Countdown" and text == "GO!" then
		if not inRound() then return end
		local my = roundSeq
		shared.SOPTutorialCardUp = true -- claim the slot before the start item lands (SOPRoundStartV2Client skips its hint)
		task.delay(0.15, function()
			-- polish: one thing at a time, the card waits (up to 1.2 s) for the GO! badge to leave instead of dropping under it
			if polishOn() then local w0 = os.clock() while countBottom() and os.clock() - w0 < 1.2 and my == roundSeq do task.wait(0.05) end end
			if my == roundSeq and inRound() then if not show("items", true) then shared.SOPTutorialCardUp = card.Visible end end
		end)
		task.delay(3.6, function() if my == roundSeq and inRound() then show("blessing", true) end end)
		task.delay(7.2, function() if my == roundSeq and inRound() then show("last", true) end end)
	elseif action == "ResetToLobby" or action == "Intermission" then
		if action == "ResetToLobby" then roundSeq += 1 end
		if playedRound and nShown > 0 and nShown < #ORDER and not inRound() and not card.Visible then lobbyQueue() end
	end
end)

-- first visit to the lobby: the first card, once the join / starter pick has settled
task.spawn(function()
	local t0 = os.clock()
	while os.clock() - t0 < 180 do
		if finished then return end
		local d = player:GetAttribute("SOPTutorialDone")
		if d == true or flag.Value ~= true then
			if d == true then return end
		elseif d == false and not picking() and not inRound() and not inCutscene() then
			task.wait(3) -- let the pick reveal / join pop-ups settle
			if lobbyBusy() then
				-- one at a time: wait for the roll hint / roll screen / How to Play to close (up to 60 s; the round's FIGHT! shows it otherwise)
				local w0 = os.clock()
				while lobbyBusy() and not inRound() and not finished and os.clock() - w0 < 60 do task.wait(0.3) end
				if lobbyBusy() then return end
				task.wait(0.8)
			end
			if pending() and not picking() and not inRound() and not inCutscene() and not shown.knock and not lobbyBusy() then show("knock") end
			return
		end
		task.wait(0.5)
	end
end)
-- the test helper "/tutorial" (server) flips the attribute back to false: start over
player:GetAttributeChangedSignal("SOPTutorialDone"):Connect(function()
	if player:GetAttribute("SOPTutorialDone") == false and finished then
		finished = false
		table.clear(shown)
		nShown = 0
		if not inRound() then task.delay(0.5, function() if pending() and not inRound() then show("knock") end end) end
	end
end)
