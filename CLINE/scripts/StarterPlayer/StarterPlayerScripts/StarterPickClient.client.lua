-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.StarterPickClient (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- StarterPickClient (v293 lab, shipped v294, phone polish v295; Tab, Oct 15-16 2026): the first-join "Pick your first blessing!" screen + the one-time first-round line.
-- v295: sized from the real screen (the ScreenGui's AbsoluteSize, then the camera; re-laid out when either changes, also
-- when the camera object is replaced); the tapped card gets a green "SELECTED" tag and the other cards dim; on phones the
-- PICK button sits to the right of the cards (StarterPickLayout r.side) so the cards and art are much bigger; the status line
-- goes back to grey after a "Try again"; a missing layout module can no longer kill the script with an error.
-- Server side: ServerScriptService.StarterPickServer (sets StarterPickNeeded, owns RS.StarterPick).
-- Look: plain white boxes, black outline, FredokaOne (the icon pattern is Shop-only). One card per starter (Kangaroo + Tank
-- while StarterPickLayout.STARTER_FLASH_READY is false, Flash + Kangaroo + Tank once it's true), a big PICK button.
-- Can't be skipped: there is no close button and the backdrop eats taps, so nothing behind it can be pressed. It hides while
-- a round is on (no equips mid-round, same as SelectKit) and comes back after; if they leave without picking, the server
-- asks again next join. The first-round line shows once, in the player's first round ever (RoundsPlayed == 0), ~3.5 s.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local layoutModule = RS:WaitForChild("StarterPickLayout", 30)
if not layoutModule then warn("[StarterPickClient] StarterPickLayout missing") return end
local L = require(layoutModule)
local FONT = Enum.Font.FredokaOne
local INK = Color3.fromRGB(20, 20, 24)
local WHITE = Color3.new(1, 1, 1)

local function rect(o, r)
	o.Position = UDim2.fromOffset(r.x, r.y)
	o.Size = UDim2.fromOffset(r.w, r.h)
end
local function stroke(o, t)
	local s = o:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = INK
	s.Thickness = t
	s.Parent = o
	return s
end
local function corner(o, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = o
end
local function label(parent, name, text)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Font = FONT
	t.TextColor3 = INK
	t.Text = text
	t.TextWrapped = true
	t.Parent = parent
	return t
end

-- ===== the picker =====
local gui, cards, button, status = nil, {}, nil, nil
local chosen, sending, confirming = nil, false, false

local function layout()
	if not gui then return end
	local vp
	pcall(function() local a = gui.AbsoluteSize if a and a.X > 50 and a.Y > 50 then vp = a end end)
	if not vp then
		local cam = workspace.CurrentCamera
		vp = cam and cam.ViewportSize or Vector2.new(844, 390)
		if vp.X <= 50 or vp.Y <= 50 then vp = Vector2.new(844, 390) end
	end
	local inset = 36
	pcall(function() inset = GuiService:GetGuiInset().Y end)
	local r = L.compute(vp.X, vp.Y, inset)
	rect(gui.Panel, r.panel)
	local function rel(o, a) o.Position = UDim2.fromOffset(a.x - r.panel.x, a.y - r.panel.y) o.Size = UDim2.fromOffset(a.w, a.h) end
	rel(gui.Panel.Title, r.title)
	gui.Panel.Title.TextSize = r.text.title
	rel(gui.Panel.Subtitle, r.subtitle)
	gui.Panel.Subtitle.TextSize = r.text.subtitle
	rel(button, r.button)
	button.TextSize = r.text.button
	for i, c in ipairs(cards) do
		rel(c, r.cards[i])
		rect(c.Art, r.art[i])
		rect(c.CardName, r.nameRect[i])
		c.CardName.TextSize = r.text.name
		c.CardName.TextXAlignment = r.portrait and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
		rect(c.Line, r.lineRect[i])
		c.Line.TextSize = r.text.line
		c.Line.TextXAlignment = c.CardName.TextXAlignment
		local tag = c:FindFirstChild("PickedTag")
		if tag then
			local tw = math.floor(math.min(r.cards[i].w * 0.7, 120))
			local tagH = r.tagH or 22
			tag.Size = UDim2.fromOffset(tw, tagH)
			tag.Position = UDim2.new(0.5, 0, 0, 0)
			tag.TextSize = math.max(14, tagH - 8)
		end
	end
end

local function refresh()
	for _, c in ipairs(cards) do
		local on = c.Name == chosen
		stroke(c, on and 6 or 3)
		c.BackgroundColor3 = on and Color3.fromRGB(255, 249, 214) or WHITE
		local tag = c:FindFirstChild("PickedTag")
		if tag then tag.Visible = on end
		local art = c:FindFirstChild("Art")
		if art then art.ImageTransparency = (chosen and not on) and 0.4 or 0 end
	end
	if chosen then
		button.Text = sending and "..." or ("PICK " .. string.upper(chosen))
		button.BackgroundColor3 = Color3.fromRGB(120, 230, 95)
		button.AutoButtonColor = true
	else
		button.Text = "TAP ONE"
		button.BackgroundColor3 = Color3.fromRGB(225, 225, 225)
		button.AutoButtonColor = false
	end
end

local function build()
	if gui then return end
	gui = Instance.new("ScreenGui")
	gui.Name = "StarterPickGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 250 -- above every lobby panel (highest today is 215)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false

	-- full-screen tap catcher: nothing behind the picker can be pressed until a blessing is picked
	local block = Instance.new("TextButton")
	block.Name = "Blocker"
	block.Text = ""
	block.AutoButtonColor = false
	block.BackgroundColor3 = Color3.new(0, 0, 0)
	block.BackgroundTransparency = 0.35
	block.Size = UDim2.fromScale(1, 1)
	block.Parent = gui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.BackgroundColor3 = WHITE
	panel.Parent = gui
	corner(panel, 14)
	stroke(panel, 4)
	label(panel, "Title", L.TITLE)
	local sub = label(panel, "Subtitle", L.SUBTITLE)
	sub.TextColor3 = Color3.fromRGB(90, 90, 100)

	for _, d in ipairs(L.CARDS) do
		local c = Instance.new("TextButton")
		c.Name = d.name
		c.Text = ""
		c.AutoButtonColor = false
		c.BackgroundColor3 = WHITE
		c.Parent = panel
		corner(c, 12)
		stroke(c, 3)
		local art = Instance.new("ImageLabel")
		art.Name = "Art"
		art.BackgroundTransparency = 1
		art.Image = d.art
		art.ScaleType = Enum.ScaleType.Fit
		art.Parent = c
		label(c, "CardName", d.name)
		local line = label(c, "Line", d.line)
		line.TextColor3 = Color3.fromRGB(60, 60, 70)
		line.TextYAlignment = Enum.TextYAlignment.Top
		-- v295: green "SELECTED" tag on the chosen card (sits on its top edge, so it covers nothing inside the card)
		local tag = label(c, "PickedTag", "SELECTED")
		tag.BackgroundTransparency = 0
		tag.BackgroundColor3 = Color3.fromRGB(120, 230, 95)
		tag.AnchorPoint = Vector2.new(0.5, 0.5)
		tag.ZIndex = 5
		tag.TextWrapped = false
		tag.Visible = false
		corner(tag, 8)
		stroke(tag, 3)
		c.Activated:Connect(function()
			if sending then return end
			chosen = d.name
			refresh()
		end)
		table.insert(cards, c)
	end

	button = Instance.new("TextButton")
	button.Name = "PickButton"
	button.Font = FONT
	button.TextColor3 = INK
	button.Parent = panel
	corner(button, 12)
	stroke(button, 4)
	status = sub -- messages ("Try again", "Yours forever") reuse the subtitle line, so nothing new can overlap the cards

	button.Activated:Connect(function()
		if not chosen or sending then return end
		local rf = RS:WaitForChild("StarterPick", 10)
		if not rf then status.Text = L.RETRY_LINE return end
		sending = true
		status.TextColor3 = Color3.fromRGB(90, 90, 100) -- v295: back to grey after a "Try again"
		status.Text = L.SUBTITLE
		refresh()
		local ok, res = pcall(function() return rf:InvokeServer(chosen) end)
		sending = false
		if ok and type(res) == "table" and res.why == "done" and not res.pick then
			gui.Enabled = false -- nothing to pick (already settled on the server)
		elseif ok and type(res) == "table" and (res.ok or res.why == "done") then
			local got = res.pick or chosen
			confirming = true
			chosen = got
			sending = true -- keeps the cards locked while the "yours forever" line shows
			button.Text = L.DONE_BUTTON
			status.TextColor3 = INK
			status.Text = L.DONE_LINE
			task.delay(1.6, function() confirming = false gui.Enabled = false end)
		elseif ok and type(res) == "table" and res.why == "round" then
			gui.Enabled = false -- the round started; the cards come back after it
		else
			status.TextColor3 = Color3.fromRGB(200, 40, 40)
			status.Text = L.RETRY_LINE
			refresh()
		end
	end)

	refresh()
	gui.Parent = pg
	layout()
	-- v295: re-lay out whenever the real screen size changes (the ScreenGui's own size, the camera's, or a new camera)
	pcall(function() gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout) end)
	local camConn
	local function hookCam()
		if camConn then camConn:Disconnect() camConn = nil end
		local cam = workspace.CurrentCamera
		if cam then camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
		layout()
	end
	hookCam()
	pcall(function() workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCam) end)
end

-- v294 (Oct 16): the picker waits for the v293 loading screen to finish (it sets SOPLoadingDone = true on the LocalPlayer
-- once it is gone), with a LOAD_WAIT_MAX fallback from this script's start so the picker can never hang if the loading
-- screen is missing or errors.
local LOAD_WAIT_MAX = 16
local loadGateOpen = player:GetAttribute("SOPLoadingDone") == true
local update
local function openLoadGate()
	if loadGateOpen then return end
	loadGateOpen = true
	if update then update() end
end
player:GetAttributeChangedSignal("SOPLoadingDone"):Connect(function()
	if player:GetAttribute("SOPLoadingDone") == true then openLoadGate() end
end)
if not loadGateOpen then task.delay(LOAD_WAIT_MAX, openLoadGate) end

function update()
	local need = player:GetAttribute("StarterPickNeeded") == true
	local inRound = player:GetAttribute("InRound") == true
	if need and not loadGateOpen then return end -- v294: not while the loading screen is up
	if need then build() end
	if gui and not confirming then gui.Enabled = need and not inRound end
end
player:GetAttributeChangedSignal("StarterPickNeeded"):Connect(update)
player:GetAttributeChangedSignal("InRound"):Connect(update)
update()

-- ===== the one-time first-round line =====
-- RoundSystem sets InRound and then RoundsPlayed + 1 at round start, so in a player's first round ever RoundsPlayed is 1.
local lineShown = false
local function showLine()
	if lineShown or player:GetAttribute("InRound") ~= true then return end
	if player:GetAttribute("DataLoaded") ~= true then return end
	if (tonumber(player:GetAttribute("RoundsPlayed")) or 0) > 1 then return end
	lineShown = true
	local g = Instance.new("ScreenGui")
	g.Name = "FirstRoundLine"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 60
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(844, 390)
	local ts = math.floor(math.max(20, math.min(34, vp.Y * 0.06)))
	local box = Instance.new("TextLabel")
	box.Name = "Line"
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0.2, 0)
	box.Size = UDim2.fromOffset(math.min(vp.X - 24, ts * 15), ts + 22)
	box.BackgroundColor3 = WHITE
	box.Font = FONT
	box.TextColor3 = INK
	box.TextSize = ts
	box.Text = L.FIRST_ROUND_LINE
	box.TextWrapped = true
	box.Parent = g
	corner(box, 12)
	stroke(box, 4)
	g.Parent = pg
	task.delay(3.5, function()
		pcall(function()
			local ti = TweenInfo.new(0.4)
			TweenService:Create(box, ti, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			TweenService:Create(box:FindFirstChildOfClass("UIStroke"), ti, { Transparency = 1 }):Play()
		end)
		task.wait(0.45)
		g:Destroy()
	end)
end
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") == true then task.delay(1.5, showLine) end
end)
