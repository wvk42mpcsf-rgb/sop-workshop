-- SOPDenyToast (ReplicatedStorage ModuleScript, client side) - assistant, Nov 8 2026. Owner (the owner, 3:54 PM Nov 8): "do all of them".
-- DENIED-PRESS FEEDBACK: when an item or blessing press is refused (cooling down, round hasn't started, not in a round, used up,
-- frozen...), a small white toast says why for about 1.2 s instead of nothing happening.
-- Look: white panel #FFFFFF, navy #1E2A4A text, slate #5A6785 for the item / blessing name, FredokaOne. Sits low-centre, near the HUD.
-- No spam: the same reason key shows at most once per 0.5 s (callers can ask for a longer gap). A new reason replaces the old one.
-- Callers: ItemClient, LabItemsClient (items) and StarterPlayerScripts.SOPDenyFeedback (blessings). Look only: changes no rule.
-- ROLLBACK: delete this module (every caller falls back to what it did before).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local M = {}
M.SHOW = 1.2
M.GAP = 0.5
local PANEL = Color3.fromRGB(255, 255, 255)
local NAVY = Color3.fromRGB(30, 42, 74)
local SLATE = Color3.fromRGB(90, 103, 133)
local FONT = Enum.Font.FredokaOne

local last = {}
-- v(Nov 11 bugfix 3): the real client showed "SOAP BAR / round hasn't started" while GO! was on screen: a press during 3-2-1 left
-- its 1.2 s toast up past GO!, and a press in the moment between GO! landing and RoundFrozen clearing was refused too. With the
-- ReplicatedStorage BoolValue BugfixNov11 on: GO! (RoundUIEvent "Countdown" "GO!", the same signal that draws GO!) or RoundFrozen
-- clearing dismisses a "round hasn't started" toast at once, and that reason is never shown from GO! on. M.goNow() says whether
-- the round's GO! has landed for this player (callers use it so a press at GO! is not refused). Off: as before.
local RSV = game:GetService("ReplicatedStorage")
local function bugfixOn() local v = RSV:FindFirstChild("BugfixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value == true end
local ROUND_WORDS = "round hasn't started"
local goAt, armedAt = -1e9, -1e9
local function dismissRound() end
function M.goNow()
	if not bugfixOn() then return false end
	local pl = Players.LocalPlayer
	if not pl or pl:GetAttribute("InRound") ~= true then return false end
	return goAt > armedAt and os.clock() - goAt < 8
end
local gui, frame, title, sub, scale, strokeObj = nil, nil, nil, nil, nil, nil
local seq = 0
M.count = 0

local function build()
	if gui and gui.Parent and frame and frame.Parent then return true end
	local pl = Players.LocalPlayer
	local pg = pl and pl:FindFirstChildOfClass("PlayerGui")
	if not pg then return false end
	local old = pg:FindFirstChild("SOPDenyToast")
	if old then old:Destroy() end
	gui = Instance.new("ScreenGui")
	gui.Name = "SOPDenyToast"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 230
	frame = Instance.new("Frame")
	frame.Name = "Toast"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.68)
	frame.Size = UDim2.fromOffset(0, 0)
	frame.AutomaticSize = Enum.AutomaticSize.XY
	frame.BackgroundColor3 = PANEL
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = gui
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 12) c.Parent = frame
	strokeObj = Instance.new("UIStroke") strokeObj.Thickness = 2 strokeObj.Color = NAVY strokeObj.Transparency = 0.2
	strokeObj.ApplyStrokeMode = Enum.ApplyStrokeMode.Border strokeObj.Parent = frame
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14) pad.PaddingRight = UDim.new(0, 14) pad.PaddingTop = UDim.new(0, 5) pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = frame
	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Vertical
	lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Padding = UDim.new(0, 0)
	lay.Parent = frame
	local function lbl(name, size, color, order)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromOffset(0, 0)
		l.AutomaticSize = Enum.AutomaticSize.XY
		l.Font = FONT
		l.Text = ""
		l.TextSize = size
		l.TextColor3 = color
		l.LayoutOrder = order
		l.Parent = frame
		return l
	end
	sub = lbl("Name", 12, SLATE, 1)
	title = lbl("Reason", 18, NAVY, 2)
	scale = Instance.new("UIScale") scale.Parent = frame
	gui.Parent = pg
	return true
end

-- the countdown words for a refused press ("cooling down 3s" / "cooling down 0.6s")
function M.cooldownText(sec)
	sec = tonumber(sec) or 0
	if sec >= 1 then return ("cooling down %ds"):format(math.ceil(sec - 0.05)) end
	return ("cooling down %.1fs"):format(math.max(0.1, sec))
end

-- show(reason, key, name, gap): reason = the words; key = what the no-spam gap is per (default: the reason);
-- name = the item / blessing it is about (small slate line above, optional); gap = seconds between two of this key (default 0.5)
function M.show(reason, key, name, gap)
	if type(reason) ~= "string" or reason == "" then return false end
	key = key or reason
	local t = os.clock()
	if last[key] and t - last[key] < (gap or M.GAP) then return false end
	last[key] = t
	if not build() then return false end
	seq += 1
	local my = seq
	M.count += 1
	M.last = { reason = reason, key = key, name = name, t = t }
	title.Text = reason
	local hasName = type(name) == "string" and name ~= ""
	sub.Text = hasName and string.upper(name) or ""
	sub.Visible = hasName
	frame.BackgroundTransparency = 0
	title.TextTransparency = 0
	sub.TextTransparency = 0
	strokeObj.Transparency = 0.2
	frame.Visible = true
	scale.Scale = 0.86
	pcall(function() TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end)
	task.delay(M.SHOW - 0.22, function()
		if my ~= seq or not frame then return end
		local ti = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		pcall(function()
			TweenService:Create(frame, ti, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(title, ti, { TextTransparency = 1 }):Play()
			TweenService:Create(sub, ti, { TextTransparency = 1 }):Play()
			TweenService:Create(strokeObj, ti, { Transparency = 1 }):Play()
		end)
	end)
	task.delay(M.SHOW, function() if my == seq and frame then frame.Visible = false end end)
	return true
end

-- v(Nov 11 bugfix 3): GO! / unfreeze watch (see M.goNow above)
function dismissRound()
	if not bugfixOn() then return end
	if frame and frame.Visible and M.last and M.last.reason == ROUND_WORDS then
		seq += 1
		frame.Visible = false
	end
end
local _origShow = M.show
function M.show(reason, key, name, gap)
	if reason == ROUND_WORDS and bugfixOn() then
		local pl = Players.LocalPlayer
		if M.goNow() or (pl and pl:GetAttribute("RoundFrozen") ~= true) then return false end
	end
	return _origShow(reason, key, name, gap)
end
task.spawn(function()
	local pl = Players.LocalPlayer
	if not pl then return end
	pcall(function()
		pl:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
			if pl:GetAttribute("RoundFrozen") == true then armedAt = os.clock() else goAt = os.clock() dismissRound() end
		end)
	end)
	pcall(function()
		local ev = RSV:WaitForChild("RoundUIEvent", 30)
		if ev and ev:IsA("RemoteEvent") then
			ev.OnClientEvent:Connect(function(kind, word)
				if kind == "Countdown" then
					if word == "GO!" then goAt = os.clock() dismissRound()
					elseif word == "3" then armedAt = os.clock() end
				end
			end)
		end
	end)
end)
_G.SOPDenyToast = M -- test handle
return M
