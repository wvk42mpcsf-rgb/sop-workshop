--!strict
-- codex/ui-overhaul-r1: the Settings panel behind the HUD gear. One row per Shared/Logic/SettingsModel.ROWS entry;
-- each row writes a LocalPlayer attribute the client already listens to (VfxBudget: FlashingLights and
-- Set_CameraMotion; AudioBus: Set_SfxVolume / Set_MusicVolume). Flashing Lights starts OFF. Session only (no
-- DataStore). Every target is 46 px (Config.Ui.MenuTargetMin) so it stays >= 44 px mid-pop; the panel pops with
-- UI/Polish.menu (snaps under Reduced Motion). Never touches the camera or FOV itself.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Polish = require(script.Parent.Polish)
local SettingsModel = require(ReplicatedStorage.Shared.Logic.SettingsModel)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Theme)

local Settings = {}

local player = Players.LocalPlayer

local ROW_H = 64
local TARGET = 46

function Settings.toggle()
	State.settingsOpen:set(not State.settingsOpen:get())
end

function Settings.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StarshardSettings"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 9
	gui.Enabled = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	local rows = SettingsModel.ROWS
	local height = 76 + #rows * (ROW_H + 8) + 16
	local panel = Theme.panel({
		Size = UDim2.fromOffset(520, height),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}, gui)
	local fit = Instance.new("UISizeConstraint")
	fit.MaxSize = Vector2.new(520, height)
	fit.Parent = panel
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 520 / height
	aspect.Parent = panel
	Theme.accentBar(panel, Theme.colors.accent)
	Theme.text({
		Size = UDim2.new(1, -90, 0, 40),
		Position = UDim2.fromOffset(20, 14),
		Text = "SETTINGS",
		TextSize = Theme.textSizes.title,
		Font = Theme.fonts.display,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	local close = Theme.button({
		Size = UDim2.fromOffset(TARGET, TARGET),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Text = "X",
	}, panel, "ghost")
	close.Activated:Connect(function()
		State.settingsOpen:set(false)
	end)

	local refreshers: { () -> () } = {}
	for index, row in rows do
		local frame = Theme.frame({
			Size = UDim2.new(1, -40, 0, ROW_H),
			Position = UDim2.fromOffset(20, 72 + (index - 1) * (ROW_H + 8)),
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.colors.panelLight,
		}, panel)
		Theme.corner(frame, Theme.radius.md)
		Theme.text({
			Size = UDim2.new(1, -200, 0, 24),
			Position = UDim2.fromOffset(14, 9),
			Text = row.label,
			TextSize = Theme.textSizes.label,
			Font = Theme.fonts.heading,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, frame)
		Theme.text({
			Size = UDim2.new(1, -200, 0, 20),
			Position = UDim2.fromOffset(14, 34),
			Text = row.hint,
			TextSize = Theme.textSizes.small,
			TextColor3 = Theme.colors.textDim,
			Font = Theme.fonts.body,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, frame)
		local function current(): number | boolean
			return SettingsModel.read(row, player:GetAttribute(row.attribute))
		end
		if row.kind == "toggle" then
			local button = Theme.button({
				Size = UDim2.fromOffset(96, TARGET),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -9, 0.5, 0),
				Text = "OFF",
			}, frame, "ghost")
			local function refresh()
				local on = current() == true
				button.Text = SettingsModel.format(row, on)
				Theme.buttonStyle(button, if on then "gold" else "ghost")
			end
			button.Activated:Connect(function()
				player:SetAttribute(row.attribute, not (current() == true))
			end)
			table.insert(refreshers, refresh)
		else
			local minus = Theme.button({
				Size = UDim2.fromOffset(TARGET, TARGET),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -(9 + TARGET + 78), 0.5, 0),
				Text = "–",
			}, frame, "ghost")
			local valueLabel = Theme.text({
				Size = UDim2.fromOffset(74, TARGET),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -(9 + TARGET + 2), 0.5, 0),
				TextSize = Theme.textSizes.label,
				Font = Theme.fonts.number,
			}, frame)
			local plus = Theme.button({
				Size = UDim2.fromOffset(TARGET, TARGET),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -9, 0.5, 0),
				Text = "+",
			}, frame, "ghost")
			local function nudge(direction: number)
				local value = current()
				local number = if type(value) == "number" then value else 0
				player:SetAttribute(row.attribute, SettingsModel.step(row, number, direction))
			end
			minus.Activated:Connect(function()
				nudge(-1)
			end)
			plus.Activated:Connect(function()
				nudge(1)
			end)
			table.insert(refreshers, function()
				valueLabel.Text = SettingsModel.format(row, current())
			end)
		end
		player:GetAttributeChangedSignal(row.attribute):Connect(function()
			for _, fn in refreshers do
				fn()
			end
		end)
	end
	local function refreshAll()
		for _, fn in refreshers do
			fn()
		end
	end
	refreshAll()

	local setPanelOpen = Polish.menu(panel)
	State.settingsOpen:observe(function(open)
		gui.Enabled = open
		setPanelOpen(open)
		if open then
			refreshAll()
		end
	end)
end

return Settings
