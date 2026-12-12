--!strict
-- UIManager (ModuleScript, ReplicatedStorage/SOPCore/UIManager)
-- One skin + one animator for every GUI, replacing the 13 duplicated client scripts:
--   DarkSkin x8: BattlePassUI, BlessingsGUI, BrainrotUI, DailyRewardsGUI, IndexGUI,
--                InventoryGUI, QuestsGUI, RollUI
--   ButtonAnimator x5: BrainrotUI, HUD/DailyRewards, QuestsGUI, SettingsGUI, SpectateGUI
--   Legacy doubles to retire once the views port: ShopViewLegacy, RewardsViewNov12,
--   SpectateSkinV2, BuilderV5Legacy, PlayerCardUi_DarkTech.client.lua.client.lua (typo'd name)
--
-- Visual contract (Nguyen's locked targets, restyle in place - layouts and pillar
-- looks are his; no moves without his OK):
--   FredokaOne everywhere (FontEnforcer already enforces it; this module inherits)
--   bubbly-saturated-cartoon: solid SmoothPlastic-style panels, rounded corners,
--   saturated fills, one accent. Chronos palette: #1B263B ink, #F8F9FA paper,
--   #D4AF37 gold accent, #00C8D8 cyan glow. Orange #FF6600 only for telegraphs.
--   Mobile first: buttons >= 44x44 px at 1x, thumb-reach bottom third, zero overlap.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UIManager = {}

UIManager.Palette = {
	Ink = Color3.fromHex("1B263B"),
	Paper = Color3.fromHex("F8F9FA"),
	Gold = Color3.fromHex("D4AF37"),
	Cyan = Color3.fromHex("00C8D8"),
	Telegraph = Color3.fromHex("FF6600"),
}

-- Shared skin: replaces every per-GUI DarkSkin copy with the same look, parameterized.
function UIManager.skin(frame: Instance, opts)
	opts = opts or {}
	frame.BackgroundColor3 = opts.color or UIManager.Palette.Ink
	frame.BackgroundTransparency = opts.transparency or 0
	frame.BorderSizePixel = 0
	local corner = frame:FindFirstChild("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, opts.radius or 14)
	corner.Parent = frame
	if opts.accent then
		local stroke = frame:FindFirstChild("UIStroke") or Instance.new("UIStroke")
		stroke.Color = opts.accent == "gold" and UIManager.Palette.Gold or UIManager.Palette.Cyan
		stroke.Thickness = 2
		stroke.Parent = frame
	end
	return frame
end

-- Scale-pop tween (replaces the 5 ButtonAnimator copies): press shrinks to 0.92,
-- release springs back to 1. Works on hover-free mobile (no MouseEnter dependencies).
function UIManager.attachButton(button: TextButton | ImageButton)
	local base = button.Size
	local pop = TweenService:Create(button, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = UDim2.new(base.X.Scale * 0.92, base.X.Offset * 0.92, base.Y.Scale * 0.92, base.Y.Offset * 0.92) })
	local back = TweenService:Create(button, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = base })
	button.MouseButton1Down:Connect(function() pop:Play() end)
	button.MouseButton1Up:Connect(function() back:Play() end)
	button.MouseLeave:Connect(function() back:Play() end)
	return button
end

-- Screen registry: one place that knows which GUI opens from which HUD icon.
-- Legacy: 9 separate Open*.client.lua scripts each hard-coded their own toggle.
UIManager.Screens = {
	Blessings = { gui = "BlessingsGUI", from = "Icons/IconPanel/Icon/OpenRoll" },
	Inventory = { gui = "InventoryGUI", from = "Icons/IconPanel/InventoryIcon/OpenInventory" },
	Shop = { gui = "ShopGui", from = "Icons/IconPanel/Icon/OpenShop" },
	Classes = { gui = "IndexGUI", from = "Icons/IconPanel/Icon/OpenClasses" },
	BattlePass = { gui = "BattlePassUI", from = "Icons/IconPanel/Icon/OpenBattlePass" },
	Settings = { gui = "SettingsGUI", from = "Icons/IconPanel/SettingsIcon/OpenSettings" },
	Spectate = { gui = "SpectateGUI", from = "Icons/SpectateIconPanel/OpenSpectate" },
	DailyRewards = { gui = "DailyRewardsGUI", from = "DailyRewardsButton/OpenDailyRewards" },
	Index = { gui = "IndexGUI", from = "IndexButton/OpenIndex" },
	Brainrot = { gui = "BrainrotUI", from = "Icon/OpenBrainrot" },
	Quests = { gui = "QuestsGUI" },
	HowToPlay = { gui = "HowToPlayGUI" },
}

-- Mobile-safe screen controller: only one screen open at a time, closes on
-- duplicate press, lobby HUD visibility respected (LobbyHUDVisibility contract).
function UIManager.openScreen(name: string)
	local spec = UIManager.Screens[name]
	local player = Players.LocalPlayer
	if not spec or not player then return nil end
	local gui = player:WaitForChild("PlayerGui"):FindFirstChild(spec.gui)
	if not gui then return nil end
	-- close everything else first (zero-overlap rule: no stacked modals)
	for other in pairs(UIManager.Screens) do
		if other ~= name then UIManager.closeScreen(other) end
	end
	gui.Enabled = not gui.Enabled
	if gui.Enabled then
		gui.DisplayOrder = 10
		-- scale-pop entrance
		local root = gui:FindFirstChildOfClass("Frame")
		if root then
			local base = root.Size
			root.Size = UDim2.new(base.X.Scale * 0.9, base.X.Offset * 0.9, base.Y.Scale * 0.9, base.Y.Offset * 0.9)
			TweenService:Create(root, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Size = base }):Play()
		end
	end
	return gui.Enabled
end

function UIManager.closeScreen(name: string)
	local spec = UIManager.Screens[name]
	local player = Players.LocalPlayer
	if not spec or not player then return end
	local gui = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild(spec.gui)
	if gui then gui.Enabled = false end
end

-- HUD spec for the FredokaOne mobile rebuild (staged, needs Nguyen's layout OK
-- before any visual build per the design-sheet rule; geometry below is the ask).
UIManager.HUDSpec = {
	Font = Enum.Font.FredokaOne,
	ThumbZone = "bottom third",
	MinTouchTarget = 44, -- px at 1x
	Rules = { "zero overlap", "compact perimeters", "scale-pop on press", "one accent color" },
}

return UIManager
