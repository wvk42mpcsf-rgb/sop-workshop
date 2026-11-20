-- HowToPlayView (assistant overnight lane, Nov 7 2026, SOP Test): a "How to Play" panel for new players.
-- v96x (Nov 10): restyled to the shared white / navy / gold SOPWhiteKit look (was the Shop look with black-outlined text, green pill).
-- Owner (Nov 7 12:22 AM): "help new players understand what to do". Three steps (Roll a blessing / Survive on your pillar /
-- Last one standing wins) + what to do while you wait. Opens BY ITSELF once per session for a player who has never played a round
-- (RoundsPlayed == 0), only in the lobby, only after the starter pick is done; any player can reopen it from the Arena screen's
-- "How to Play" prompt. Look and wording only: no remote, no data, no purchase. Says "blessing", never "power" / "kit".
-- Phone (DeviceProfile.IsPhone): shorter cards, same three steps side by side.
-- ROLLBACK: delete StarterGui.HowToPlayGUI.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false

local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local otext, ptext, frame, corner, stroke, img, new = K.otext, K.ptext, K.frame, K.corner, K.stroke, K.img, K.new

local function fitSize(s, size, maxW)
	local w = K.textW(s, size)
	return w > maxW and math.max(10, math.floor(size * maxW / w)) or size
end

local PHONE = DP.IsPhone == true
-- v96x (GUI helper, Nov 10): the same white / navy / gold look as Settings, Daily Rewards and Free Rolls (SOPWhiteKit shell:
-- pearl header + medallion, navy title, slate help line, white cards on the #F3F6FB inner area, gold Let's Go button).
-- Owner, Nov 9 10:57 PM: "all the GUIS ... same vibe and look like they were all from the same person". Steps, wording,
-- auto-open rule and the Arena screen prompt are unchanged.
local WK = require(RS:WaitForChild("SOPWhiteKit"))
local C = WK.C
local GuiService = game:GetService("GuiService")
local W = PHONE and 960 or 1060
local H = PHONE and 380 or 580
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "", OV = { L = 20, R = 20, T = 24, B = 16 }, displayOrder = 196, lobbyOnly = true, name = "HowToPlayMain" })
local panel = ctx.panel
local Lp = WK.loops()
local shell = WK.shell(ctx, { title = "How to Play", sub = "Three steps and you're ready for your first round.", icon = ART.ic_swords,
	accent = C.gold, headerH = (PHONE and 80 or 104), loops = Lp, seed = 7, subW = (PHONE and 600 or 620) })
local IW, IH, Z, HH = shell.IW, shell.IH, shell.Z, shell.HH

local STEPS = {
	{ n = "1", title = "Roll a Blessing", text = "Tap Roll to get a blessing. Every blessing gives you a special ability in the round.",
		art = "rbxassetid://80161755444471", col = WK.RAR.RARE }, -- the dice (SOPIcons cur_roll)
	{ n = "2", title = "Survive the Round", text = "Knock others off. Every hit raises your %. Higher % = you fly farther!",
		art = ART.ic_swords, col = WK.RAR.EPIC },
	{ n = "3", title = "Last One Standing Wins", text = "Win rounds to earn cash and a spot on the Champions podium in the lobby.",
		art = K.Icon.cash, col = C.gold },
}

local LX = PHONE and 16 or 26
local GAP = PHONE and 12 or 18
local TOP = HH + (PHONE and 10 or 18)
local BTN_H = PHONE and 56 or 70
local BOT = PHONE and 12 or 20
local CARD_H = IH - TOP - BOT - BTN_H - (PHONE and 12 or 18)
local CW = math.floor((IW - 2 * LX - 2 * GAP) / 3)
local area = frame(panel, { Name = "StepsArea", Position = UDim2.fromOffset(LX - 8, TOP - 8), Size = UDim2.fromOffset(IW - 2 * LX + 16, CARD_H + 16), BackgroundColor3 = C.area, ZIndex = Z - 1 })
corner(area, 24)
local cards = {}
for i, s in ipairs(STEPS) do
	local x = LX + (i - 1) * (CW + GAP)
	local card = frame(panel, { Name = "Step" .. i, Position = UDim2.fromOffset(x, TOP), Size = UDim2.fromOffset(CW, CARD_H), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
	corner(card, 20) WK.stroke(card, 2, C.line)
	local BAND = PHONE and 92 or 170
	local band = frame(card, { Name = "Band", Size = UDim2.new(1, 0, 0, BAND), BackgroundColor3 = WHITE, ZIndex = Z + 1 })
	corner(band, 20)
	WK.grad(band, { WK.tint(s.col, 0.72), WK.tint(s.col, 0.9) }, 90)
	local bandFill = frame(card, { Name = "BandFill", Position = UDim2.fromOffset(0, BAND - 20), Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = WK.tint(s.col, 0.9), ZIndex = Z + 1 })
	local line = frame(card, { Name = "BandLine", Position = UDim2.fromOffset(0, BAND), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = s.col, ZIndex = Z + 2 })
	local icS = PHONE and 64 or 118
	local ic = img(card, s.art, { Name = "Art", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, BAND / 2 + 2), Size = UDim2.fromOffset(icS, icS), ScaleType = Enum.ScaleType.Fit, ZIndex = Z + 3 })
	Lp.add(ic, "Rotation", -5, 5, 1.6 + i * 0.25, Enum.EasingStyle.Sine, true)
	-- the step number: a gold coin, top-left
	local chipS = PHONE and 36 or 48
	local chip = frame(card, { Name = "NumChip", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(chipS, chipS), BackgroundColor3 = WHITE, ZIndex = Z + 4 })
	corner(chip, chipS / 2)
	WK.grad(chip, { C.goldL, C.gold }, 90)
	WK.stroke(chip, 2.5, WHITE)
	WK.text(chip, { name = "Num", text = s.n, x = 0, y = 0, w = chipS, h = chipS, size = PHONE and 22 or 30, color = C.navy, z = Z + 5 })
	local ty = BAND + (PHONE and 8 or 16)
	local th = PHONE and 28 or 40
	local tl = WK.text(card, { name = "StepTitle", text = s.title, x = 10, y = ty, w = CW - 20, h = th, size = PHONE and 22 or 30, color = C.navy, z = Z + 4 })
	WK.fit(tl, PHONE and 22 or 30, 14, CW - 24)
	WK.text(card, { name = "StepText", text = s.text, x = 14, y = ty + th + (PHONE and 2 or 6), w = CW - 28, h = CARD_H - ty - th - (PHONE and 6 or 14),
		size = PHONE and 18 or 24, color = C.slate, z = Z + 4, wrap = true, alignY = Enum.TextYAlignment.Top })
	cards[i] = card
end

-- bottom row: "while you wait" note + Let's Go! button
local BTN_W = PHONE and 230 or 290
local PY = IH - BOT - BTN_H
local noteW = IW - 2 * LX - BTN_W - GAP
local note = frame(panel, { Name = "WaitChip", Position = UDim2.fromOffset(LX, PY + 4), Size = UDim2.fromOffset(noteW, BTN_H - 8), BackgroundColor3 = C.area, ZIndex = Z + 1 })
corner(note, 16) WK.stroke(note, 2, C.line)
local waitTxt = "Waiting for a round? Tap the Explore board for quests and gifts, spin the Daily Wheel or watch the Arena screen!" -- v750
WK.text(note, { name = "WaitText", text = waitTxt, x = 14, y = 0, w = noteW - 28, h = BTN_H - 8, size = PHONE and 17 or 21, color = C.slate, z = Z + 3, wrap = true })
local go = WK.button(panel, { name = "GoPill", x = IW - LX - BTN_W, y = PY, w = BTN_W, h = BTN_H, label = "Let's Go!", size = PHONE and 28 or 34, z = Z + 6, kind = "gold" })
go.btn.Activated:Connect(function() ctx.close() end)

ctx.opts.onOpen = function()
	Lp.start()
	shell.intro(cards)
	if DP.IsConsole or DP.IsGamepad then pcall(function() GuiService.SelectedObject = go.btn end) end
end
ctx.opts.onClose = function() Lp.stop() end
ctx.ready()

-- ---------- first-time auto open (once per session, never mid-round, never over the starter pick) ----------
task.spawn(function()
	local t0 = os.clock()
	while os.clock() - t0 < 120 do
		local rp = player:GetAttribute("RoundsPlayed")
		local picking = player:GetAttribute("StarterPickHold") == true or player:GetAttribute("StarterPickNeeded") == true
		if rp ~= nil and not picking then
			if rp ~= 0 then return end
			task.wait(4) -- let the pick reveal / join popups settle
			if player:GetAttribute("StarterPickHold") == true or player:GetAttribute("StarterPickNeeded") == true then continue end
			if player:GetAttribute("InRound") == true then return end
			-- Nov 10 (new-player tutorial, SOPTutorialClient): while the 4-card tutorial runs for this player it replaces this
			-- auto-open (the panel still opens from the Arena screen's "How to Play"). NewPlayerTutorial off = as before.
			local tf = RS:FindFirstChild("NewPlayerTutorial")
			if tf and tf:IsA("BoolValue") and tf.Value == true then
				local w0 = os.clock()
				while player:GetAttribute("SOPTutorialDone") == nil and os.clock() - w0 < 10 do task.wait(0.5) end
				if player:GetAttribute("SOPTutorialDone") == false then return end
			end
			-- Nov 10 journey QA (task b069d3e3): one big pop-up at a time (ReplicatedStorage.OnePopupAtATime false = old timing):
			-- wait for the starter "roll" hint / an open roll screen to go first (up to 12 s), never open over them
			do
				local q = RS:FindFirstChild("OnePopupAtATime")
				if not (q and q:IsA("BoolValue") and q.Value == false) then
					local pg = player:FindFirstChildOfClass("PlayerGui")
					local function busy()
						if not pg then return false end
						if pg:FindFirstChild("StarterRollHint") or pg:FindFirstChild("StarterPickGui") then return true end
						local r = pg:FindFirstChild("RollUI")
						return r ~= nil and r:IsA("ScreenGui") and r.Enabled
					end
					local w0 = os.clock()
					while busy() and os.clock() - w0 < 12 do task.wait(0.5) end
					if player:GetAttribute("InRound") == true then return end
				end
			end
			gui.Enabled = true
			return
		end
		task.wait(1)
	end
end)
