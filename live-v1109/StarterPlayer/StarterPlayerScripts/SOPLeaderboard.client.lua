-- SOPLeaderboard (assistant, Oct 23 2026, nextpass task ee7ad545): the People / Wins / Coins board starts COLLAPSED.
-- Why: Roblox's own player list opens by itself on every PC join and sat over the top-right "Starting in" banner and the
-- podium card (fix-pass sweep P2-9). Roblox gives games no way to start its list closed, so the list is switched off here
-- and this compact board stands in for it: a small trophy pill in the top-right corner of the top bar, tap/click it (or
-- press assistant, like Roblox's) to open the same People / Wins / Coins table, tap it again (or assistant) to close. Reads the same
-- leaderstats (Wins, Coins), nothing written anywhere. Rollback: delete this LocalScript (Roblox's list comes back).
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

task.spawn(function() -- SetCoreGuiEnabled can fail until the core scripts are up
	for _ = 1, 40 do
		if pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end) then break end
		task.wait(0.25)
	end
end)

local function hex(h) return Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)) end
-- Nov 2 2026 (overnight job B, lane gui2b; the owner Nov 1: every GUI in the Shop GUI's colour scheme): the dark board takes the Shop's
-- white "balance box" look - white face, ink outline, navy text, a light-gold row for you, orange wins. Look only.
local D0, D1, D2, GOLD, TXT, DIM = hex("FFFFFF"), hex("E9EDF6"), hex("FFE7A3"), hex("F0700F"), hex("1B1F3B"), hex("6B7090")
local FONT = Enum.Font.FredokaOne

local function new(cls, props, kids)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	for _, c in ipairs(kids or {}) do c.Parent = o end
	return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(t, c) return new("UIStroke", { Thickness = t + 0.5, Color = c or hex("15131F"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end

local gui = new("ScreenGui", { Name = "SOPLeaderboardGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

local function topInset()
	local ok, a = pcall(function() return GuiService:GetGuiInset() end)
	local h = (ok and a and a.Y) or 0
	if h < 30 then h = 36 end
	return h
end

local pill = new("TextButton", { Name = "BoardPill", AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = D0, AutoButtonColor = false,
	Text = "", Size = UDim2.fromOffset(44, 32), Parent = gui }, { corner(16), stroke(2) })
-- Nov 10 journey QA (task b069d3e3): the pill showed the trophy EMOJI (looks different per device, not the game's style);
-- now the game's own trophy icon (hud_trophy, already used by the HUD, Quests, Index and the win screen)
local pillIcon = new("ImageLabel", { Name = "TrophyIcon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.78), Image = "rbxassetid://125136464314563",
	ScaleType = Enum.ScaleType.Fit, ImageColor3 = Color3.new(1, 1, 1), Parent = pill })

local panel = new("Frame", { Name = "Board", AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = D0, BackgroundTransparency = 0,
	Size = UDim2.fromOffset(250, 60), Visible = false, Parent = gui }, { corner(12), stroke(2) })
local header = new("Frame", { BackgroundColor3 = D1, Size = UDim2.new(1, 0, 0, 28), Parent = panel }, { corner(12) })
local function col(parent, text, x, w, align, color, size)
	return new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(x, 0, 0, 0), Size = UDim2.new(w, 0, 1, 0), Font = FONT,
		Text = text, TextColor3 = color, TextSize = size or 14, TextXAlignment = align, TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent })
end
col(header, "  People", 0, 0.5, Enum.TextXAlignment.Left, DIM, 13)
col(header, "Wins", 0.5, 0.22, Enum.TextXAlignment.Center, DIM, 13)
col(header, "Coins", 0.72, 0.24, Enum.TextXAlignment.Center, DIM, 13)
local list = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -32), Parent = panel },
	{ new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }) })

local ROW = 24
local rows = {}
local function stat(p, n)
	local ls = p:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild(n)
	return (v and (v:IsA("IntValue") or v:IsA("NumberValue"))) and v.Value or 0
end
local function fmt(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return out
end
local open = false
local function refresh()
	if not open then return end
	local ps = Players:GetPlayers()
	table.sort(ps, function(a, b)
		local wa, wb = stat(a, "Wins"), stat(b, "Wins")
		if wa ~= wb then return wa > wb end
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	for p, r in pairs(rows) do if not p.Parent then r:Destroy() rows[p] = nil end end
	for i, p in ipairs(ps) do
		local r = rows[p]
		if not r then
			r = new("Frame", { BackgroundColor3 = (p == player) and D2 or D1, BackgroundTransparency = (p == player) and 0.1 or 0.5,
				Size = UDim2.new(1, -8, 0, ROW), Position = UDim2.fromOffset(4, 0), Parent = list }, { corner(8) })
			col(r, "  " .. p.DisplayName, 0, 0.5, Enum.TextXAlignment.Left, TXT, 14).Name = "N"
			col(r, "0", 0.5, 0.22, Enum.TextXAlignment.Center, GOLD, 14).Name = "W"
			col(r, "0", 0.72, 0.24, Enum.TextXAlignment.Center, TXT, 14).Name = "C"
			rows[p] = r
		end
		r.LayoutOrder = i
		r.W.Text = fmt(stat(p, "Wins"))
		r.C.Text = fmt(stat(p, "Coins"))
	end
	panel.Size = UDim2.fromOffset(250, 34 + #ps * (ROW + 2))
end

local function place()
	local h = topInset()
	pill.Position = UDim2.new(1, -10, 0, h / 2)
	pill.Size = UDim2.fromOffset(44, math.clamp(h - 10, 26, 40))
	panel.Position = UDim2.new(1, -10, 0, h + 4)
end
local function setOpen(v)
	open = v
	panel.Visible = v
	pillIcon.ImageColor3 = v and Color3.fromRGB(215, 220, 232) or Color3.new(1, 1, 1)
	pill.BackgroundColor3 = v and D2 or D0
	if v then refresh() end
end
pill.Activated:Connect(function() setOpen(not open) end)
UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.assistant then setOpen(not open) end
end)
-- GuiFixNov11b (the owner's iPhone, Nov 11 7:41 PM: in the countdown the trophy had grown and covered the cash box's +): on touch
-- screens every tap / camera swipe over the pill fires MouseEnter but often no MouseLeave, and the hover grew the pill by
-- 4x2 px from its CURRENT size each time, so it kept growing. Now the hover is mouse-only, grows from the fixed resting
-- size (never stacks) and the resting size is put back. Switch off = the old hover.
local function fixOn() local b = game:GetService("ReplicatedStorage"):FindFirstChild("GuiFixNov11b") return b ~= nil and b.Value == true end
local function restSize() local h = topInset() return UDim2.fromOffset(44, math.clamp(h - 10, 26, 40)) end
pill.MouseEnter:Connect(function()
	if fixOn() then
		if UIS.TouchEnabled and not UIS.MouseEnabled then return end
		TweenService:Create(pill, TweenInfo.new(0.1), { Size = restSize() + UDim2.fromOffset(4, 2) }):Play()
		return
	end
	TweenService:Create(pill, TweenInfo.new(0.1), { Size = pill.Size + UDim2.fromOffset(4, 2) }):Play()
end)
pill.MouseLeave:Connect(function() place() end)
pill.Activated:Connect(function() if fixOn() then task.delay(0.12, place) end end) -- a tap never leaves it grown

place()
pcall(function() workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(place) end)
gui.Parent = player:WaitForChild("PlayerGui")
setOpen(false) -- starts collapsed on every join
task.spawn(function()
	while gui.Parent do
		task.wait(1)
		if open then pcall(refresh) end
	end
end)
