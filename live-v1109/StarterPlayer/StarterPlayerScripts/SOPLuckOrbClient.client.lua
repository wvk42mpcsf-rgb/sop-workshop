-- SOPLuckOrbClient (StarterPlayerScripts LocalScript) - assistant, Nov 9 2026, SOP Test. The player's side of the lobby Luck Orb
-- (ServerScriptService.SOPLuckObby): toasts, the prompt's countdown text, the "2x LUCK" badge on the Roll button (and on the
-- roll screen) while a charge is waiting, and the orb's gentle bob. Look only: every rule lives on the server.
-- Style: white panel #FFFFFF, navy #1E2A4A text, slate #5A6785, gold #F5B73B, FredokaOne. ROLLBACK: delete this script.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local function hex(s) return Color3.fromHex(s) end
local WHITE, NAVY, SLATE, GOLD = hex("FFFFFF"), hex("1E2A4A"), hex("5A6785"), hex("F5B73B")
local GREEN, GREENL, GREEND = hex("2EE88A"), hex("A8FFD0"), hex("12B866")
local FONT = Enum.Font.FredokaOne
local COOLDOWN = 300

local function now() return workspace:GetServerTimeNow() end
local function hasCharge() return player:GetAttribute("LuckOrbCharge") == true end
local function left() return math.max(0, (tonumber(player:GetAttribute("LuckOrbReadyAt")) or 0) - now()) end
local function mmss(sec) sec = math.ceil(sec) return string.format("%d:%02d", sec // 60, sec % 60) end

-- ===== toast =====
local pg = player:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "SOPLuckOrbUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 520 -- above the roll screen (500)
gui:SetAttribute("PanelHudKeep", true) -- PanelHud switches every other ScreenGui off while a panel (the roll screen) is open
gui.Parent = pg

-- v941: a bigger, clearer toast (the owner, 5:49 PM Nov 9: "it's super small ... add like luck gui icon"), at 0.34 of the screen height.
-- v942 (the owner, 6:12 PM Nov 9: "give sum more space for the 2x luck then for the gui, the clover luck icon rn is sum random one u
-- made i dont want that, use the 2x luck icon in the Shop GUI instead"): the home-made clover is gone; the icon is the Shop's own
-- 2x Luck pass art (ShopConfig.Art.luck2x, the image the Shop's "2x LUCK" pass card shows; an already-approved image, no upload),
-- with the Shop's soft drop shadow. The panel is laid out by hand from the real text sizes (TextService), wider, with 26 px between
-- the icon and the text, 40 px after the text and 22 px above and below, so the words never touch or clip the panel; on a small
-- screen the whole toast shrinks to fit inside 92 % of the screen width.
local TextService = game:GetService("TextService")
local LUCK_ICON = "rbxassetid://121521400614244" -- = ReplicatedStorage.ShopConfig Art.luck2x (Shop pass card "2x LUCK"), no ImageRect
local NAVYD = hex("040D29")
local PAD_L, ICON, GAP, PAD_R, PAD_Y, LINE_GAP, MIN_W = 24, 84, 26, 40, 22, 4, 470
local TITLE_SIZE, SUB_SIZE = 32, 19
local shadow = Instance.new("Frame")
shadow.Name = "ToastShadow"
shadow.AnchorPoint = Vector2.new(0.5, 0.5)
shadow.BackgroundColor3 = NAVYD
shadow.BackgroundTransparency = 0.82
shadow.BorderSizePixel = 0
shadow.Visible = false
shadow.ZIndex = 1
shadow.Parent = gui
Instance.new("UICorner", shadow).CornerRadius = UDim.new(0, 22)

local toast = Instance.new("Frame")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 0.5)
toast.Position = UDim2.fromScale(0.5, 0.34)
toast.Size = UDim2.fromOffset(MIN_W, 124)
toast.BackgroundColor3 = WHITE
toast.BorderSizePixel = 0
toast.ClipsDescendants = false
toast.Visible = false
toast.ZIndex = 2
toast.Parent = gui
Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 20)
local tStroke = Instance.new("UIStroke") tStroke.Thickness = 3 tStroke.Color = GREEND tStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border tStroke.Parent = toast

-- the Shop's 2x Luck icon, square, Fit, with the Shop's hard drop shadow under it
local icon = Instance.new("Frame")
icon.Name = "LuckIcon"
icon.AnchorPoint = Vector2.new(0.5, 0.5)
icon.Size = UDim2.fromOffset(ICON, ICON)
icon.BackgroundTransparency = 1
icon.ZIndex = 2
icon.Parent = toast
local iconDrop = Instance.new("ImageLabel")
iconDrop.Name = "Drop"
iconDrop.BackgroundTransparency = 1
iconDrop.Image = LUCK_ICON
iconDrop.ScaleType = Enum.ScaleType.Fit
iconDrop.ImageColor3 = Color3.fromRGB(10, 10, 25)
iconDrop.ImageTransparency = 0.72
iconDrop.Size = UDim2.fromScale(1, 1)
iconDrop.Position = UDim2.fromOffset(0, 4)
iconDrop.ZIndex = 3
iconDrop.Parent = icon
local iconImg = Instance.new("ImageLabel")
iconImg.Name = "Art"
iconImg.BackgroundTransparency = 1
iconImg.Image = LUCK_ICON
iconImg.ScaleType = Enum.ScaleType.Fit
iconImg.Size = UDim2.fromScale(1, 1)
iconImg.ZIndex = 4
iconImg.Parent = icon
local iconScale = Instance.new("UIScale") iconScale.Parent = icon

local function lbl(name, size, color)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = FONT l.TextSize = size l.TextColor3 = color l.Text = ""
	l.TextXAlignment = Enum.TextXAlignment.Left l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextWrapped = false
	l.ZIndex = 3
	l.Parent = toast
	return l
end
local tTitle = lbl("Title", TITLE_SIZE, NAVY)
local tSub = lbl("Sub", SUB_SIZE, SLATE)
local tScale = Instance.new("UIScale") tScale.Parent = toast
local sScale = Instance.new("UIScale") sScale.Parent = shadow
local function textSize(s, size)
	if s == "" then return Vector2.zero end
	local ok, v = pcall(function() return TextService:GetTextSize(s, size, FONT, Vector2.new(4000, 400)) end)
	return ok and v or Vector2.new(#s * size * 0.56, size * 1.2)
end
-- lays the panel out from the text actually showing: [pad][icon][gap][text][pad], the panel as wide as it needs (never under MIN_W)
local panelW, panelH = MIN_W, 124
local holdW = 0 -- a toast never shrinks while it shows (the countdown's digits change width), so it doesn't wobble
local function layout()
	local a = textSize(tTitle.Text, TITLE_SIZE)
	local b = tSub.Visible and textSize(tSub.Text, SUB_SIZE) or Vector2.zero
	local textW = math.ceil(math.max(a.X, b.X)) + 4
	local textH = math.ceil(a.Y + (b.Y > 0 and (LINE_GAP + b.Y) or 0))
	panelW = math.max(MIN_W, PAD_L + ICON + GAP + textW + PAD_R, holdW)
	holdW = panelW
	panelH = math.max(ICON, textH) + 2 * PAD_Y
	toast.Size = UDim2.fromOffset(panelW, panelH)
	icon.Position = UDim2.fromOffset(PAD_L + ICON / 2, panelH / 2)
	local x = PAD_L + ICON + GAP
	local y = (panelH - textH) / 2
	tTitle.Size = UDim2.fromOffset(textW, math.ceil(a.Y))
	tTitle.Position = UDim2.fromOffset(x, y)
	tSub.Size = UDim2.fromOffset(textW, math.ceil(b.Y))
	tSub.Position = UDim2.fromOffset(x, y + math.ceil(a.Y) + LINE_GAP)
end
-- phones: shrink with the screen (never below 0.62, never above 1), and always small enough to sit inside 92 % of the width
local function fitScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local s = math.clamp(math.min(vp.X / 1100, vp.Y / 620), 0.62, 1)
	return math.min(s, vp.X * 0.92 / panelW)
end
local function syncShadow()
	shadow.Size = UDim2.fromOffset(panelW, panelH)
	shadow.Position = UDim2.new(0.5, 0, 0.34, 5 * tScale.Scale)
	sScale.Scale = tScale.Scale
	shadow.Visible = toast.Visible
end
local seq = 0
local liveCooldown = false -- the recharging toast counts down while it shows
local function setTitle(s)
	if tTitle.Text ~= s then tTitle.Text = s layout() syncShadow() end
end
local function showToast(title, sub, good, secs, counting)
	seq += 1
	local my = seq
	liveCooldown = counting == true
	tTitle.Text = title
	tSub.Text = sub or ""
	tSub.Visible = sub ~= nil and sub ~= ""
	tStroke.Color = good and GREEND or hex("C9D4E6")
	holdW = 0
	layout()
	toast.Visible = true
	local fit = fitScale()
	tScale.Scale = fit * 0.85
	syncShadow()
	TweenService:Create(tScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit }):Play()
	iconScale.Scale = 0.8
	TweenService:Create(iconScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(secs or 2.6, function() if my == seq then toast.Visible = false liveCooldown = false syncShadow() end end)
end
tScale:GetPropertyChangedSignal("Scale"):Connect(syncShadow)

local ev = RS:WaitForChild("SOPLuckOrbEvent", 30)
if ev then
	ev.OnClientEvent:Connect(function(kind, a)
		if kind == "granted" then
			showToast("2x Luck active for your next spin!", "Roll a blessing to use it", true, 3.6)
		elseif kind == "cooldown" then
			showToast("Luck Orb recharging: " .. mmss(tonumber(a) or left()), "One 2x Luck every 5 minutes", false, 3, true)
		elseif kind == "stacked" then
			showToast("Your 2x Luck is already waiting!", "Use it on your next spin first", false, 2.4)
		elseif kind == "used" then
			showToast("2x Luck used on this roll!", "Every rarity above Common had double the chance", true, 4)
		elseif kind == "wait" then
			showToast("The Luck Orb is waking up", "Try again in a moment", false, 2)
		end
	end)
end

-- ===== the prompt's text (local only: shows YOUR countdown) + the orb dims while it is not ready for you =====
local obby = workspace:WaitForChild("SOPLuckObby", 60)
local orbModel = obby and obby:WaitForChild("LuckOrb", 10)
local orb = orbModel and orbModel:WaitForChild("Orb", 10)
local prompt = orb and orb:WaitForChild("PromptAttachment", 10)
prompt = prompt and prompt:WaitForChild("LuckPrompt", 10)
local halo = orbModel and orbModel:FindFirstChild("Halo")
local light = orb and orb:FindFirstChildOfClass("PointLight")
local sparkles = orb and orb:FindFirstChild("FX") and orb.FX:FindFirstChild("Sparkles")

local function lowDetail() return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true end

-- gentle bob (client side, look only; v941: the gold bead rings are gone)
local basePos = orb and orb.Position

local lastText = ""
local function refresh()
	if not prompt then return end
	local txt
	local ready = false
	if hasCharge() then
		txt = "2x Luck (waiting)"
	elseif left() > 0 then
		txt = "2x Luck (" .. mmss(left()) .. ")"
	else
		txt = "2x Luck"
		ready = true
	end
	if txt ~= lastText then prompt.ActionText = txt lastText = txt end
	if orb then
		orb.Color = ready and GREEN or hex("8FD9B4")
		if halo then halo.Transparency = ready and 0.25 or 0.7 end
		if light then light.Enabled = not lowDetail() light.Brightness = ready and 2.2 or 0.7 end
		if sparkles then sparkles.Enabled = ready and not lowDetail() end
	end
end

-- ===== "2x LUCK" badge on the Roll button and on the roll screen while a charge is waiting =====
local badges = {}
local function makeBadge(parent, scale)
	local b = Instance.new("Frame")
	b.Name = "SOPLuckBadge"
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = WHITE
	b.BorderSizePixel = 0
	b.ZIndex = 50
	b.Visible = false
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	local st = Instance.new("UIStroke") st.Color = GREEND st.Thickness = 2.5 st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border st.Parent = b
	local g = Instance.new("UIGradient") g.Color = ColorSequence.new(GREENL, GREEN) g.Rotation = 90 g.Parent = b
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1 t.Size = UDim2.fromScale(0.9, 0.86) t.Position = UDim2.fromScale(0.05, 0.07)
	t.Font = FONT t.TextScaled = true t.Text = "2x LUCK" t.TextColor3 = WHITE t.ZIndex = 51 t.Parent = b
	local ts = Instance.new("UIStroke") ts.Color = hex("0E6B3E") ts.Thickness = 1.6 ts.Parent = t
	table.insert(badges, b)
	return b
end
-- v943: the Roll badge lives INSIDE the Roll tile (the HUD's IconPanel frame that holds the Roll icon button), so it moves
-- with the tile in every slide / layout and can never drift into the gap between tiles. It is a small pill centred on the
-- tile's bottom edge, below the "Roll" label (never over the dice or the text). No position-follow loop any more; the
-- 0.2 s refresh only re-attaches it if the tile was rebuilt. The tile panel has a 6 px UIPadding, so positions are taken
-- from the padded content box: content bottom + 6 = the tile's bottom edge.
local rollBtn, rollTile
local function findRollButton()
	local hud = pg:FindFirstChild("HUD")
	if not hud then return nil end
	for _, d in ipairs(hud:GetDescendants()) do
		if d.Name == "OpenRoll" and d:IsA("LocalScript") and d.Parent and d.Parent:IsA("GuiButton") then
			local btn = d.Parent
			local tile = btn.Parent
			if tile and tile:IsA("GuiObject") and tile.Name == "IconPanel" then return btn, tile end
			return btn, btn
		end
	end
	return nil
end
local rollBtnBadge = makeBadge(nil)
rollBtnBadge.Name = "SOPLuckBadge"
rollBtnBadge.AnchorPoint = Vector2.new(0.5, 0.5)
rollBtnBadge.Size = UDim2.new(0.9, 0, 0, 13)
rollBtnBadge.ZIndex = 50
do
	local st = rollBtnBadge:FindFirstChildOfClass("UIStroke")
	if st then st.Thickness = 1.5 end
end
for _, d in ipairs(rollBtnBadge:GetDescendants()) do
	if d:IsA("GuiObject") then d.ZIndex = 51 end
end
local function padBottom(tile)
	local pad = tile:FindFirstChildOfClass("UIPadding")
	return pad and pad.PaddingBottom.Offset or 0
end
local function attachRollBadge()
	if not (rollBtn and rollBtn.Parent and rollTile and rollTile.Parent and rollBtn:IsDescendantOf(rollTile)) then
		rollBtn, rollTile = findRollButton()
	end
	if not rollTile then rollBtnBadge.Parent = nil return false end
	if rollBtnBadge.Parent ~= rollTile then rollBtnBadge.Parent = rollTile end
	local pos = UDim2.new(0.5, 0, 1, padBottom(rollTile) + 1) -- centred on the tile's bottom edge, just under the icon button's box
	if rollBtnBadge.Position ~= pos then rollBtnBadge.Position = pos end
	return true
end
local function placeRollBadge(on)
	local ok = attachRollBadge()
	rollBtnBadge.Visible = on and ok
end
do
	local hud = pg:FindFirstChild("HUD")
	if hud then hud.DescendantAdded:Connect(function(d)
		if d.Name == "OpenRoll" then task.defer(function() rollBtn, rollTile = nil, nil placeRollBadge(hasCharge()) end) end
	end) end
end
local screenBadge = makeBadge(gui)
screenBadge.Size = UDim2.fromOffset(170, 40)
screenBadge.Position = UDim2.new(0.5, 0, 0, 54)
local screenSub = Instance.new("TextLabel")
screenSub.BackgroundTransparency = 1 screenSub.Size = UDim2.fromOffset(260, 18) screenSub.AnchorPoint = Vector2.new(0.5, 0)
screenSub.Position = UDim2.new(0.5, 0, 1, 4) screenSub.Font = FONT screenSub.TextSize = 15 screenSub.TextColor3 = WHITE
screenSub.Text = "active on your next roll" screenSub.Parent = screenBadge
local ss = Instance.new("UIStroke") ss.Color = NAVY ss.Thickness = 1.5 ss.Parent = screenSub

local function refreshBadges()
	local on = hasCharge()
	placeRollBadge(on)
	local rollUI = pg:FindFirstChild("RollUI")
	screenBadge.Visible = on and rollUI ~= nil and rollUI:IsA("ScreenGui") and rollUI.Enabled
end
player:GetAttributeChangedSignal("LuckOrbCharge"):Connect(function() refresh() refreshBadges() end)
player:GetAttributeChangedSignal("LuckOrbReadyAt"):Connect(refresh)

local t, acc, slow = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	slow += dt
	if slow >= 0.2 then
		slow = 0
		refresh()
		refreshBadges()
		if liveCooldown and toast.Visible then
			local l = left()
			setTitle(l > 0 and ("Luck Orb recharging: " .. mmss(l)) or "Luck Orb is ready!")
		end
	end
	if acc < 1 / 30 or not orb or not basePos then return end
	local step = acc acc = 0
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp or (hrp.Position - basePos).Magnitude > 220 then return end -- only animate near the obby
	t += step
	if player:GetAttribute("ReducedMotion") == true then return end
	local bob = math.sin(t * 1.4) * 0.35
	local c = basePos + Vector3.new(0, bob, 0)
	orb.CFrame = CFrame.new(c)
	if halo then halo.CFrame = CFrame.new(c) end
end)
refresh()
refreshBadges()
