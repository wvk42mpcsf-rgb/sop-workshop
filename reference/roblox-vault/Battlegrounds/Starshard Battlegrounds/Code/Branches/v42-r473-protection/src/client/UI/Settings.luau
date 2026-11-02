--!strict
-- codex/ui-overhaul-r1: the Settings panel behind the HUD gear. One row per Shared/Logic/SettingsModel.ROWS entry;
-- each row writes a LocalPlayer attribute the client already listens to (VfxBudget: FlashingLights and
-- Set_CameraMotion; AudioBus: Set_SfxVolume / Set_MusicVolume). Flashing Lights starts OFF. Session only (no
-- DataStore). Every target is 46 px (Config.Ui.MenuTargetMin) so it stays >= 44 px mid-pop; the panel pops with
-- UI/Polish.menu (snaps under Reduced Motion). Never touches the camera or FOV itself.
-- codex/ui-overhaul-r2 (R264 MUST FIX 1): no fixed 520 x 380 frame. HudLayout.settingsPanel sizes the panel to the
-- actual safe area on every AbsoluteSize change (rotation included); rows scroll inside it, narrow panels put the
-- controls on their own line (never shrinking a target), and the close button stays in the header. Tapping the
-- dimmed backdrop also closes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HudLayout = require(ReplicatedStorage.Shared.Logic.HudLayout)
local Onboarding = require(script.Parent.Onboarding)
local Polish = require(script.Parent.Polish)
local SettingsModel = require(ReplicatedStorage.Shared.Logic.SettingsModel)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Theme)
local UiTheme = require(ReplicatedStorage.Shared.Visual.UiTheme)

local Settings = {}

local player = Players.LocalPlayer

local ROW_H = 64
local TARGET = 46

-- R295 MUST FIX 3: the steppers draw their - / + as solid bars (UiTheme.stepIcon, 4 px thick) in the ghost text
-- colour; the "–" / "+" glyphs were hairlines on phones. The button keeps its accessible name in Name.
local function stepBars(button: TextButton, plus: boolean)
	local icon = UiTheme.stepIcon
	local function bar(name: string, w: number, h: number)
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.BorderSizePixel = 0
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Size = UDim2.fromOffset(w, h)
		frame.BackgroundColor3 = button.TextColor3
		frame.Parent = button
		Theme.corner(frame, 1)
	end
	bar("Horizontal", icon.length, icon.thickness)
	if plus then
		bar("Vertical", icon.thickness, icon.length)
	end
end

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
	local scrim = Instance.new("TextButton")
	scrim.Name = "SettingsBackdrop"
	scrim.Text = ""
	scrim.AutoButtonColor = false
	scrim.BorderSizePixel = 0
	scrim.Size = UDim2.fromScale(1, 1)
	scrim.BackgroundColor3 = Theme.colors.ink
	scrim.BackgroundTransparency = Theme.alpha.scrim
	scrim.Parent = gui
	scrim.Activated:Connect(function()
		State.settingsOpen:set(false)
	end)
	local panel = Theme.panel({
		Name = "SettingsPanel",
		Size = UDim2.fromOffset(520, 380),
		Active = true, -- taps on the panel don't fall through to the backdrop
	}, gui)
	panel.BackgroundTransparency = Theme.alpha.menuPanel -- R295: opaque, so nothing shows through the header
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
		Name = "SettingsClose",
		Size = UDim2.fromOffset(TARGET, TARGET),
		Text = "X",
	}, panel, "ghost")
	close.Activated:Connect(function()
		State.settingsOpen:set(false)
	end)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Rows"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = Theme.colors.textDim
	scroll.Parent = panel
	type RowParts = { frame: Frame, label: TextLabel, hint: TextLabel, controls: Frame }
	local rowParts: { RowParts } = {}

	local refreshers: { () -> () } = {}
	for index, row in rows do
		local frame = Theme.frame({
			Size = UDim2.new(1, -8, 0, ROW_H),
			Position = UDim2.fromOffset(0, 8 + (index - 1) * (ROW_H + 8)),
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.colors.panelLight,
		}, scroll)
		Theme.corner(frame, Theme.radius.md)
		local label = Theme.text({
			Size = UDim2.new(1, -200, 0, 24),
			Position = UDim2.fromOffset(14, 9),
			Text = row.label,
			TextSize = Theme.textSizes.label,
			Font = Theme.fonts.heading,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, frame)
		local hint = Theme.text({
			Size = UDim2.new(1, -200, 0, 20),
			Position = UDim2.fromOffset(14, 34),
			Text = row.hint,
			TextSize = Theme.textSizes.small,
			TextColor3 = Theme.colors.textDim,
			Font = Theme.fonts.body,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, frame)
		-- The controls sit in one group: beside the label on wide panels, on their own line on narrow ones.
		local controls = Theme.frame({ Name = "Controls", Size = UDim2.fromOffset(0, TARGET) }, frame)
		table.insert(rowParts, { frame = frame, label = label, hint = hint, controls = controls })
		local function current(): number | boolean
			return SettingsModel.read(row, player:GetAttribute(row.attribute))
		end
		if row.kind == "toggle" then
			local button = Theme.button({
				Size = UDim2.fromOffset(96, TARGET),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -9, 0.5, 0),
				Text = "OFF",
			}, controls, "ghost")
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
				Text = "",
			}, controls, "ghost")
			minus.Name = "StepMinus"
			stepBars(minus, false)
			local valueLabel = Theme.text({
				Size = UDim2.fromOffset(74, TARGET),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -(9 + TARGET + 2), 0.5, 0),
				TextSize = Theme.textSizes.label,
				Font = Theme.fonts.number,
			}, controls)
			local plus = Theme.button({
				Size = UDim2.fromOffset(TARGET, TARGET),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -9, 0.5, 0),
				Text = "",
			}, controls, "ghost")
			plus.Name = "StepPlus"
			stepBars(plus, true)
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
	table.insert(rowParts, Onboarding.replayRow(scroll, #rows + 1, ROW_H, TARGET)) -- roblox-dev/onboarding
	-- R473_CREDIT: final scrolling row; never covers combat controls.
	local creditFrame = Instance.new("Frame")
	creditFrame.Name = "OwnerCreditRow"
	creditFrame.BackgroundTransparency = 1
	creditFrame.Parent = scroll
	local unmountCredit = require(script.Parent.OwnerCredit).mount(creditFrame)
	gui.Destroying:Connect(unmountCredit)
	local function creditVisible(): boolean
		return type(game:GetService("ReplicatedStorage"):GetAttribute("StarshardOwnerCredit")) == "string"
	end
	local function refreshAll()
		for _, fn in refreshers do
			fn()
		end
	end
	refreshAll()

	-- Reflow to the real safe area (ScreenInsets) on open, resize and rotation.
	local function applyLayout()
		local size = gui.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			return
		end
		local plan = HudLayout.settingsPanel(size.X, size.Y, #rows + 1 + (if creditVisible() then 1 else 0))
		panel.AnchorPoint = Vector2.new(0.5, 0.5) -- the pop (UIScale) grows from the centre
		panel.Position = UDim2.fromOffset(plan.panel.x + plan.panel.w / 2, plan.panel.y + plan.panel.h / 2)
		panel.Size = UDim2.fromOffset(plan.panel.w, plan.panel.h)
		close.AnchorPoint = Vector2.zero
		close.Position = UDim2.fromOffset(plan.close.x, plan.close.y)
		scroll.Position = UDim2.fromOffset(plan.scroll.x, plan.scroll.y)
		scroll.Size = UDim2.fromOffset(plan.scroll.w, plan.scroll.h)
		scroll.CanvasSize = UDim2.fromOffset(0, plan.canvas)
		creditFrame.Visible = creditVisible()
		creditFrame.Position = UDim2.fromOffset(0, 8 + (#rows + 1) * (plan.rowH + 8))
		creditFrame.Size = UDim2.new(1, -8, 0, plan.rowH)
		local textRoom = if plan.stacked then 28 else plan.controlsW + 24
		for index, parts in rowParts do
			parts.frame.Position = UDim2.fromOffset(0, 8 + (index - 1) * (plan.rowH + 8))
			parts.frame.Size = UDim2.new(1, -8, 0, plan.rowH)
			parts.label.Size = UDim2.new(1, -textRoom, 0, 24)
			parts.hint.Size = UDim2.new(1, -textRoom, 0, 20)
			parts.controls.Size = UDim2.fromOffset(plan.controlsW, TARGET)
			parts.controls.AnchorPoint = if plan.stacked then Vector2.new(1, 1) else Vector2.new(1, 0.5)
			parts.controls.Position = if plan.stacked then UDim2.new(1, 0, 1, -6) else UDim2.fromScale(1, 0.5)
		end
	end
	local creditChanged =
		game:GetService("ReplicatedStorage"):GetAttributeChangedSignal("StarshardOwnerCredit"):Connect(applyLayout)
	gui.Destroying:Connect(function()
		creditChanged:Disconnect()
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
	applyLayout()

	local setPanelOpen = Polish.menu(panel)
	State.settingsOpen:observe(function(open)
		gui.Enabled = open
		setPanelOpen(open)
		if open then
			applyLayout()
			refreshAll()
		end
	end)
end

return Settings
