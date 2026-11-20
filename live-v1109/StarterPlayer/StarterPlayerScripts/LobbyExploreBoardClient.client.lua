-- LobbyExploreBoardClient (assistant overnight lane, Nov 7 2026, SOP Test v750): draws the EXPLORE board's face
-- (Workspace.LobbyExploreBoard, built by ServerScriptService.LobbyExploreBoard) for this player: five tap cards in the Shop's
-- card look (saturated 3-stop gradient, ink outline, gloss, hard drop, white FredokaOne with thick ink outlines) with the game's
-- own panel icons. A tap opens the game's OWN panel exactly the way its HUD button does (nothing else is touched):
--   Shop = PlayerGui.ShopGui.Enabled, Index = IndexGUI.Enabled, Quests = QuestsGUI "ToggleQuests" attribute (its drawer),
--   Daily Rewards = DailyRewardsGUI.Enabled, Battle Pass = BattlePassUI.Enabled.
-- Only from the lobby (not in a round) and within 45 studs of the board. Sends nothing to the server.
-- v751: a red "!" on Daily / Battle Pass / Quests whenever the HUD shows its own "!" for them.
-- ROLLBACK: delete this script (the board stays blank) and ServerScriptService.LobbyExploreBoard (no board).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local K = require(RS:WaitForChild("SopUI"))
local frame, corner, stroke, otext, new, hex = K.frame, K.corner, K.stroke, K.otext, K.new, K.hex
local WHITE, INK = Color3.new(1, 1, 1), Color3.fromRGB(21, 19, 31)
local ART = K.Art

local model = workspace:WaitForChild("LobbyExploreBoard", 60)
if not model then return end
local face = model:WaitForChild("Face", 20)
local crestFace = model:FindFirstChild("CrestFace")
if not face then return end

local PPS = 50
local CW, CH = math.floor((face:GetAttribute("SurfaceW") or 22) * PPS), math.floor((face:GetAttribute("SurfaceH") or 7.6) * PPS)
local sg = new("SurfaceGui", { Name = "ExploreBoardFace", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = PPS, LightInfluence = 0, Brightness = 1.3, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ResetOnSpawn = false,
	MaxDistance = 220, Adornee = face, ClipsDescendants = true }, pg)
local root = frame(sg, { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("1B1F3B") })
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("262B52"), hex("141733")) }, root)

-- the HUD's own Shop icon (HudSkin may have swapped it), else the shop icon from SopUI
local function hudShopIcon()
	local hud = pg:FindFirstChild("HUD")
	if hud then
		for _, d in ipairs(hud:GetDescendants()) do
			if d:IsA("LocalScript") and d.Name == "OpenShop" and d.Parent:IsA("ImageButton") and d.Parent.Image ~= "" then return d.Parent.Image end
		end
	end
	return K.Icon.shop
end

local function open(key)
	if key == "quests" then
		local q = pg:FindFirstChild("QuestsGUI")
		if q and q:GetAttribute("QuestsOpen") ~= true then q:SetAttribute("ToggleQuests", os.clock()) end
		return
	end
	local name = ({ shop = "ShopGui", index = "IndexGUI", daily = "DailyRewardsGUI", pass = "BattlePassUI" })[key]
	local gui = name and pg:FindFirstChild(name)
	if gui and not gui.Enabled then gui.Enabled = true end
end

local CARDS = {
	{ key = "shop", title = "SHOP", desc = "Rolls, passes & codes", pal = "gold", icon = function() return hudShopIcon() end },
	{ key = "index", title = "INDEX", desc = "Your blessings & stats", pal = "blue", icon = function() return ART.ic_index end },
	{ key = "quests", title = "QUESTS", desc = "Daily goals, free rewards", pal = "green", icon = function() return ART.ic_quests end },
	{ key = "daily", title = "DAILY", desc = "A gift every day you play", pal = "pink", icon = function() return ART.ic_daily end },
	{ key = "pass", title = "BATTLE PASS", desc = "Level up, unlock rewards", pal = "purple", icon = function() return ART.ic_pass end },
}

local PIPS = {}
local M = 18
local cw = math.floor((CW - M * (#CARDS + 1)) / #CARDS)
local chh = CH - M * 2 - 8
local function near()
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and (hrp.Position - face.Position).Magnitude <= 45
end

for i, c in ipairs(CARDS) do
	local x = M + (i - 1) * (cw + M)
	local holder = frame(root, { Name = "Card_" .. c.key, Position = UDim2.fromOffset(x + cw / 2, M + chh / 2), AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(cw, chh), ZIndex = 3 })
	local sc = new("UIScale", { Scale = 1 }, holder)
	local drop = frame(holder, { Name = "Drop", Position = UDim2.fromOffset(0, 8), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"),
		BackgroundTransparency = 0.3, ZIndex = 3 })
	corner(drop, 24)
	local f = frame(holder, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 4, ClipsDescendants = true })
	corner(f, 24)
	stroke(f, 5)
	K.grad(f, c.pal)
	K.gloss(f, chh, 24, 5)
	K.shade(f, chh, 24, 5, 10, 0.16)
	corner(holder, 24)
	local ring = new("UIStroke", { Thickness = 0, Color = hex("FFE23A"), Transparency = 0, LineJoinMode = Enum.LineJoinMode.Round }, holder)
	local _, art = K.shadowedImg(f, c.icon(), (cw - 150) / 2, 18, 150, 150, 8, 7, 0.65, "Icon")
	otext(f, { name = "Title", text = c.title, x = 6, y = 176, w = cw - 12, h = 52, size = c.title:len() > 8 and 34 or 44, sw = 10, sh = 4, z = 10 })
	otext(f, { name = "Desc", text = c.desc, x = 10, y = 232, w = cw - 20, h = 72, size = 25, sw = 6, sh = 2, z = 10, wrap = true, lineH = 0.95 })
	local hitB = K.hit(holder, "Hit", 30)
	local function scaleTo(s, t) TweenService:Create(sc, TweenInfo.new(t or 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = s }):Play() end
	hitB.MouseEnter:Connect(function() scaleTo(1.04) ring.Thickness = 4 end)
	hitB.MouseLeave:Connect(function() scaleTo(1) ring.Thickness = 0 end)
	hitB.MouseButton1Down:Connect(function() scaleTo(0.94, 0.06) end)
	hitB.MouseButton1Up:Connect(function() scaleTo(1) end)
	hitB.Activated:Connect(function()
		if player:GetAttribute("InRound") == true or not near() then return end
		K.sfx("Click", 0.5)
		scaleTo(1.06, 0.08)
		task.delay(0.1, function() scaleTo(1) end)
		open(c.key)
	end)
	-- v751: a red "!" pip on the card whenever the game's own HUD shows one for that feature (HudSkin's SkinPip on the Pass tile and
	-- the Daily Rewards button, QuestsView's claimable badge). Read-only: it only mirrors what the HUD already says.
	local pip = frame(holder, { Name = "Pip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(62, 62),
		BackgroundColor3 = WHITE, ZIndex = 40, Visible = false })
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, pip)
	stroke(pip, 5)
	local core = frame(pip, { Name = "Core", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8),
		BackgroundColor3 = hex("FF3B3B"), ZIndex = 41 })
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, core)
	K.grad(core, { "FF8A7A", "FF3B3B", "D41E2E" })
	otext(pip, { name = "Bang", text = "!", x = 0, y = -2, w = 62, h = 62, size = 46, sw = 8, sh = 2, z = 42 })
	local pipScale = new("UIScale", { Scale = 1 }, pip)
	PIPS[c.key] = { pip = pip, scale = pipScale }
	-- the Shop icon can change once HudSkin has skinned the HUD
	if c.key == "shop" then task.delay(4, function() local im = hudShopIcon() for _, d in ipairs(art.Parent:GetChildren()) do if d:IsA("ImageLabel") then d.Image = im end end end) end
end

-- ---------- v751: mirror the HUD's "!" pips ----------
local function pipIn(holder)
	for _, d in ipairs(holder:GetChildren()) do
		if d.Name == "SkinPip" and d:IsA("GuiObject") then return d.Visible end
	end
	return false
end
-- the HUD grid tile whose IconLabel reads `label` (HudSkin keys its tiles the same way), or a named HUD button
local function hudPipVisible(label, buttonName)
	local hud = pg:FindFirstChild("HUD")
	if not hud then return false end
	if buttonName then
		local b = hud:FindFirstChild(buttonName, true)
		return b ~= nil and pipIn(b)
	end
	local icons = hud:FindFirstChild("Icons")
	if not icons then return false end
	for _, p in ipairs(icons:GetChildren()) do
		if p:IsA("Frame") and p.Name == "IconPanel" then
			local lbl = p:FindFirstChild("IconLabel", true)
			if lbl and lbl:IsA("TextLabel") and string.lower(lbl.Text) == label then return pipIn(p) end
		end
	end
	return false
end
local function questsBadge()
	local q = pg:FindFirstChild("QuestsGUI")
	if not q then return false end
	for _, d in ipairs(q:GetDescendants()) do
		if d.Name == "Badge" and d:IsA("GuiObject") then return d.Visible end
	end
	return false
end
local WANT = {
	daily = function() return hudPipVisible(nil, "DailyRewardsButton") end,
	pass = function() return hudPipVisible("pass") end,
	quests = questsBadge,
}
task.spawn(function()
	while sg.Parent do
		for key, fn in pairs(WANT) do
			local p = PIPS[key]
			local ok, on = pcall(fn)
			on = ok and on == true
			if p and p.pip.Visible ~= on then
				p.pip.Visible = on
				if on and not K.reduced() then
					p.scale.Scale = 1.5
					TweenService:Create(p.scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
			end
		end
		task.wait(2)
	end
end)

-- crest text
if crestFace then
	local cg = new("SurfaceGui", { Name = "ExploreCrest", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 50, LightInfluence = 0, ResetOnSpawn = false, Adornee = crestFace, MaxDistance = 220 }, pg)
	otext(cg, { name = "Crest", text = "EXPLORE", x = 0, y = 2, w = 280, h = 54, size = 46, sw = 10, sh = 4, z = 2 })
end
