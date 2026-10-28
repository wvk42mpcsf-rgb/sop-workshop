--!strict
-- The fight HUD: health/guard/evasive/Surge bars, the skill bar with live cooldowns and key hints for the
-- current device, Shards counter, KO feed ("X bonked Y"), toasts, district/Surge/boss banners with speed
-- streaks, and big touch buttons on phones. Reads only State; never sends anything except via Input.press.
-- codex/ui-polish: one compact bottom-centre block (bars, plus skill cards on keyboard / gamepad) laid out by
-- Shared/Logic/HudLayout inside the device safe area (ScreenInsets = CoreUISafeInsets): touch buttons never below
-- 44 px, bars / cluster / KO feed / top row never overlap on phones. Banners hold still under Reduced Motion or
-- Camera Motion 0 (MotionPolicy.caption; no slide, no streaks).
-- codex/ui-overhaul-r2 (Lead Dev: "make it like the ones from battlegrounds and jjk shenanigans"): the TSB / JJS
-- layout in our own art. Four numbered skill boxes along the bottom centre on every device (tap them on phones),
-- the Surge (ult) bar right above them with its key prompt when full (on phones the bar itself is the button,
-- like JJS's Awakening bar), the health bar above that, a big hit counter for my own combos, and the phone
-- action buttons around Roblox's jump button with the thumbstick corner left empty (HudLayout).
-- graphics-r1 (TSB/JJS UI Study 2026-10-23, section 4 spec / section 6 P0+P1; Owner's TSB reference): the centre of
-- the screen stays clear. Slim bottom stack (Surge label + gold pill, four slim boxes with a top-anchored cooldown
-- fill and seconds, an evasive pip left of box 1), a slim HP bar top-right (hidden at full health out of combat,
-- numbers only with Settings "Show HP Numbers"), icon-only top-left chips (UI/Icons, drawn from Frames), the
-- "Pick a hero" reminder top-centre for 4 s, a 3-row KO feed, and icon touch buttons. No flashing anywhere: the
-- Surge-ready outline breathes in width (steady under Reduced Motion).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local HudLayout = require(ReplicatedStorage.Shared.Logic.HudLayout)
local HudMeters = require(ReplicatedStorage.Shared.Logic.HudMeters)
local Icons = require(script.Parent.Icons)
local Input = require(script.Parent.Parent.Controllers.Input)
local Map = require(ReplicatedStorage.Shared.Data.Map)
local Settings = require(script.Parent.Settings)
local Shop = require(script.Parent.Shop)
local MotionPolicy = require(ReplicatedStorage.Shared.Logic.MotionPolicy)
local MoveLookup = require(ReplicatedStorage.Shared.Logic.MoveLookup)
local PickerFlow = require(ReplicatedStorage.Shared.Logic.PickerFlow)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Theme)
local Types = require(ReplicatedStorage.Shared.Data.Types)
local UiTheme = require(ReplicatedStorage.Shared.Visual.UiTheme)
local VfxBudget = require(script.Parent.Parent.Vfx.VfxBudget)
local WriteOnChange = require(ReplicatedStorage.Shared.Logic.WriteOnChange)

local Hud = {}

local player = Players.LocalPlayer

local KEY_HINTS: { [string]: { [string]: string } } = {
	Keyboard = {
		M1 = "LMB",
		Skill1 = "1",
		Skill2 = "2",
		Skill3 = "3",
		Skill4 = "4",
		Surge = "G",
		Block = "F",
		Dash = "Q",
		BreakFree = "R",
		Select = "H",
	},
	Gamepad = {
		M1 = "R2",
		Skill1 = "X",
		Skill2 = "Y",
		Skill3 = "R1",
		Skill4 = "B",
		Surge = "↑",
		Block = "L2",
		Dash = "L1",
		BreakFree = "↓",
		Select = "←",
	},
	Touch = {},
}

-- Press handling for a HUD tap target that stands for an Input action (touch / mouse); held actions release.
local function pressable(button: GuiButton, action: Input.Action, hold: boolean, onDown: (() -> ())?, onUp: (() -> ())?)
	local function isPress(inputObject: InputObject): boolean
		return inputObject.UserInputType == Enum.UserInputType.Touch
			or inputObject.UserInputType == Enum.UserInputType.MouseButton1
	end
	button.InputBegan:Connect(function(inputObject)
		if isPress(inputObject) and button.Active then
			if onDown then
				onDown()
			end
			Input.press(action, true)
		end
	end)
	button.InputEnded:Connect(function(inputObject)
		if isPress(inputObject) then
			if onUp then
				onUp()
			end
			if hold then
				Input.press(action, false)
			end
		end
	end)
end

-- graphics-r1 (UI Study 4.1): a slim hotbar box. Translucent ink fill, 6 px corners, a faint 1 px pale outline; the
-- move name in the bottom 40% (BuilderSansBold 12, 11 minimum); while cooling a top-anchored fill drops from the
-- top (height = remaining / total) with the seconds in the middle. Ready again: a 0.15 s gold outline ping
-- (skipped under Reduced Motion). The slot number is a separate label (above the box on desktop, inside its top on
-- phones, HudLayout.barsBlock). A TextButton, so on phones tapping it is the skill.
type Slot = {
	frame: TextButton,
	stroke: UIStroke,
	number: TextLabel,
	name: TextLabel,
	key: TextLabel,
	drain: Frame,
	timer: TextLabel,
	cooling: boolean,
	pingToken: number,
}

local SLOT_STROKE_ALPHA = 0.75

local function hotbarSlot(parent: Instance, index: number): Slot
	local frame = Instance.new("TextButton")
	frame.Name = `Hotbar_Skill{index}`
	frame.Text = ""
	frame.AutoButtonColor = false
	frame.BorderSizePixel = 0
	frame.BackgroundTransparency = 0.45
	frame.BackgroundColor3 = Theme.colors.ink
	frame.ClipsDescendants = true
	frame.Parent = parent
	Theme.corner(frame, 6)
	local stroke = Theme.stroke(frame, Theme.colors.text, 1, SLOT_STROKE_ALPHA)
	local drain = Theme.frame({
		Name = "Cooldown",
		Size = UDim2.fromScale(1, 0),
		BackgroundTransparency = 0.25,
		BackgroundColor3 = Theme.colors.drain,
		Visible = false,
		ZIndex = 2,
	}, frame)
	local name = Theme.text({
		Size = UDim2.new(1, -8, 0.4, -2),
		Position = UDim2.new(0, 4, 0.6, 0),
		TextScaled = true,
		TextWrapped = true,
		FontFace = Theme.fonts.body,
		ZIndex = 4,
	}, frame)
	local nameMax = Instance.new("UITextSizeConstraint")
	nameMax.MaxTextSize = 12
	nameMax.MinTextSize = 11
	nameMax.Parent = name
	local timer = Theme.text({
		Size = UDim2.fromScale(1, 0.6),
		TextSize = 18,
		FontFace = Theme.fonts.number,
		ZIndex = 5,
	}, frame)
	Theme.textStroke(timer, nil, 2)
	local key = Theme.chip({
		Size = UDim2.fromOffset(24, 16),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -3, 0, 3),
		TextSize = 11,
		Visible = false,
		ZIndex = 6,
	}, frame, Theme.colors.gold)
	local number = Theme.text({
		Name = `Hotbar_Number{index}`,
		Text = tostring(index),
		TextSize = 14,
		FontFace = Theme.fonts.heading,
		ZIndex = 6,
	}, parent)
	Theme.textStroke(number, nil, 1.5)
	return {
		frame = frame,
		stroke = stroke,
		number = number,
		name = name,
		key = key,
		drain = drain,
		timer = timer,
		cooling = false,
		pingToken = 0,
	}
end

-- graphics-r1 (UI Study 4.4): a round icon button in our own shapes (M1 starburst, Block hex shield, Dash two
-- chevrons, Break Free broken ring; UI/Icons). Translucent ink fill, 2 px pale outline; pressed: a firmer fill and a
-- 0.94 press scale (no scale under Reduced Motion). A 10 px caption under the icon only with "Button Labels".
type TouchButton = { button: TextButton, caption: TextLabel, icon: Frame }

local TOUCH_ICONS: { [string]: (Instance, Color3, number?) -> Frame } = {
	M1 = Icons.starburst,
	Block = function(parent: Instance, color: Color3, size: number?): Frame
		return Icons.hexShield(parent, color, size, Theme.colors.ink)
	end,
	Dash = Icons.chevrons,
	BreakFree = Icons.brokenRing,
}

local function touchButton(parent: Instance, text: string, action: Input.Action, hold: boolean): TouchButton
	local button = Instance.new("TextButton")
	button.Name = `Touch_{action}`
	button.Text = ""
	button.AutoButtonColor = false
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.BackgroundColor3 = Theme.colors.ink
	button.BackgroundTransparency = 0.45
	button.BorderSizePixel = 0
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = button
	Theme.stroke(button, Theme.colors.text, 2, 0.5)
	local press = Instance.new("UIScale")
	press.Parent = button
	local holder = Theme.frame({ Size = UDim2.fromScale(1, 1) }, button)
	local draw: (Instance, Color3, number?) -> Frame = TOUCH_ICONS[action] or Icons.starburst
	local icon = draw(holder, Theme.colors.text, 0.46)
	local caption = Theme.text({
		Size = UDim2.new(1, 0, 0, 12),
		Position = UDim2.fromScale(0, 0.74),
		Text = text,
		TextSize = 10,
		FontFace = Theme.fonts.ui,
		Visible = false,
		ZIndex = 3,
	}, button)
	pressable(button, action, hold, function()
		button.BackgroundTransparency = 0.2
		press.Scale = if VfxBudget.reducedMotion() then 1 else 0.94
	end, function()
		button.BackgroundTransparency = 0.45
		press.Scale = 1
	end)
	return { button = button, caption = caption, icon = icon }
end

-- graphics-r1 (UI Study 4.5): a 44 x 44 icon chip (Heroes / Shop / Settings): #18202B at 0.2, 8 px corners, a
-- #BBC4D0 outline at 0.35, and a small name label under it on hover (mouse only).
-- R295: the chip tokens live in UiTheme.hudChip (the contrast spec composites them over the arena extremes).
local CHIP = UiTheme.hudChip
local CHIP_FILL = Color3.fromRGB(CHIP.fill[1], CHIP.fill[2], CHIP.fill[3])

local function iconChip(parent: Instance, name: string, label: string): (TextButton, TextLabel, Frame)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.BackgroundColor3 = CHIP_FILL
	button.BackgroundTransparency = CHIP.alpha
	button.Parent = parent
	Theme.corner(button, 8)
	Theme.stroke(button, Theme.colors.textDim, 1, CHIP.strokeTransparency)
	local holder = Theme.frame({ Size = UDim2.fromScale(1, 1) }, button)
	local tip = Theme.chip({
		Size = UDim2.fromOffset(84, 22),
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0, 0, 1, 6),
		Text = label,
		TextSize = 12,
		Visible = false,
		ZIndex = 20,
	}, button, Theme.colors.textDim)
	button.MouseEnter:Connect(function()
		tip.Visible = State.device:get() ~= "Touch"
	end)
	button.MouseLeave:Connect(function()
		tip.Visible = false
	end)
	button.InputBegan:Connect(function(inputObject)
		if inputObject.UserInputType == Enum.UserInputType.Touch then
			tip.Visible = false
		end
	end)
	return button, tip, holder
end

function Hud.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StarshardHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- the whole HUD stays inside notches and the home bar
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	-- graphics-r1: the HUD (bars, skills, top row) hides while the hero picker is open, so it no longer shows through
	-- the picker's open 3D stage. Toasts live in their own ScreenGui (below), so notices still show over the picker.
	-- R295 MUST FIX 1: the Shop and Settings panels isolate the same way (on 666x374 / 801x413 phones they overlapped
	-- the chip row and the fight HUD). PickerFlow.menuOpen is the one rule Input uses as well.
	local function refreshHudEnabled()
		gui.Enabled = not PickerFlow.menuOpen(State.selectOpen:get(), State.shopOpen:get(), State.settingsOpen:get())
	end
	State.selectOpen:observe(refreshHudEnabled)
	State.shopOpen:observe(refreshHudEnabled)
	State.settingsOpen:observe(refreshHudEnabled)
	refreshHudEnabled()
	local toastGui = Instance.new("ScreenGui")
	toastGui.Name = "StarshardToast"
	toastGui.ResetOnSpawn = false
	toastGui.IgnoreGuiInset = false
	toastGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	toastGui.DisplayOrder = 11
	toastGui.Parent = player:WaitForChild("PlayerGui")

	-- ── top-left icon chips: Heroes · Shop · Settings, then the small Shards counter (UI Study 4.5) ──
	local topLeft = Theme.frame({ Size = UDim2.fromScale(1, 1) }, gui) -- children placed by HudLayout
	local heroButton, heroTip, heroIcon = iconChip(topLeft, "HeroesChip", "Heroes")
	Icons.person(heroIcon, Theme.colors.text)
	heroButton.Activated:Connect(function()
		Input.press("Select", true)
	end)
	-- SHOP opens the Shop menu on click only, and only outside a fight (UI/Shop.request).
	local shopButton, _, shopIcon = iconChip(topLeft, "ShopChip", "Shop")
	Icons.bag(shopIcon, Theme.colors.text)
	shopButton.Activated:Connect(function()
		Shop.request()
	end)
	-- codex/ui-overhaul-r1: the gear opens UI/Settings.
	local gearButton, _, gearIcon = iconChip(topLeft, "SettingsGear", "Settings")
	Icons.gear(gearIcon, Theme.colors.text, nil, CHIP_FILL)
	gearButton.Activated:Connect(function()
		Settings.toggle()
	end)
	local shards = Theme.chip({ Size = UDim2.fromOffset(104, 28), TextSize = 12 }, topLeft, Theme.colors.shard)
	local setShards = Theme.shardCounter(shards)
	setShards(0)

	-- R178: until the server confirms a pick, a one-line reminder while the picker is closed. graphics-r1: top centre,
	-- shown for HudMeters.HINT_LIFE seconds each time it becomes due, never during a fight. Non-interactive.
	local pickerHint = Theme.text({
		Name = "PickerHint",
		Text = PickerFlow.REMINDER,
		TextSize = 14,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 0.2,
		BackgroundColor3 = Theme.colors.ink,
		Visible = false,
		Active = false,
	}, gui)
	Theme.corner(pickerHint, 8)
	local hintDue, hintDueAt = false, 0
	local function refreshPickerDue()
		local due = PickerFlow.reminderVisible(State.pickerConfirmed:get(), State.selectOpen:get())
		if due and not hintDue then
			hintDueAt = os.clock()
		end
		hintDue = due
	end
	State.pickerConfirmed:observe(refreshPickerDue)
	State.selectOpen:observe(refreshPickerDue)
	refreshPickerDue()

	-- ── slim HP, top-right (UI Study 4.3): bar + damage trail, optional numbers, 3 px guard while blocking ──
	local hp = Theme.bar({ Name = "HpBar" }, Theme.colors.health, gui, { trail = true, radius = 3 })
	hp.label.Visible = false
	local hpText = Theme.text({
		Name = "HpNumbers",
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 14,
		FontFace = Theme.fonts.number,
		Visible = false,
	}, gui)
	local guard = Theme.bar({ Name = "GuardBar" }, Theme.colors.guard, gui, { radius = 2 })
	guard.label.Visible = false
	local trail = HudMeters.newTrail(1)
	local lastCombatAt = -math.huge
	local lastHp = -1

	-- ── bottom-centre stack: Surge label + gold pill, four slim boxes, evasive pip (HudLayout.barsBlock) ──
	local bottom = Theme.frame({
		Size = UDim2.fromOffset(HudLayout.BARS_DESKTOP.x, HudLayout.BARS_DESKTOP.y),
		AnchorPoint = Vector2.new(0.5, 0.5),
	}, gui)
	local bottomScale = Instance.new("UIScale")
	bottomScale.Parent = bottom
	local surgeLabel = Theme.text({
		Name = "SurgeLabel",
		TextSize = 12,
		FontFace = Theme.fonts.heading,
		TextColor3 = Theme.colors.text,
	}, bottom)
	-- The Surge band: a clear button around the pill. On phones tapping it is Surge (JJS: tap the Awakening bar);
	-- off touch it is inert (Active false) and G / D-pad up stay the input.
	local surgeBand = Instance.new("TextButton")
	surgeBand.Name = "SurgeBar"
	surgeBand.Text = ""
	surgeBand.AutoButtonColor = false
	surgeBand.BackgroundTransparency = 1
	surgeBand.BorderSizePixel = 0
	surgeBand.Parent = bottom
	local surgeTrack = Theme.frame({
		Name = "SurgePill",
		BackgroundTransparency = 0.2,
		BackgroundColor3 = Theme.colors.ink,
		ZIndex = 2,
	}, bottom)
	Theme.corner(surgeTrack, 5)
	local surgeFill = Theme.frame({
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
	}, surgeTrack)
	Theme.corner(surgeFill, 5)
	local surgeGradient = Instance.new("UIGradient")
	surgeGradient.Color = ColorSequence.new(Theme.colors.surge, Theme.colors.surgeHi)
	surgeGradient.Parent = surgeFill
	local surgeGlow = Theme.stroke(surgeTrack, Theme.colors.gold, 1, 1)
	pressable(surgeBand, "Surge", false)
	local slots: { Slot } = {}
	for index = 1, 4 do
		local slot = hotbarSlot(bottom, index)
		slots[index] = slot
		local action: Input.Action = `Skill{index}` :: any
		pressable(slot.frame, action, false, function()
			slot.frame.BackgroundTransparency = 0.2
		end, function()
			slot.frame.BackgroundTransparency = 0.45
		end)
	end
	local evasive = Theme.frame({
		Name = "EvasivePip",
		BackgroundTransparency = 0.2,
		BackgroundColor3 = Theme.colors.ink,
	}, bottom)
	Theme.corner(evasive, 3)
	local evasiveFill = Theme.frame({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.colors.evasive,
	}, evasive)
	Theme.corner(evasiveFill, 3)

	local stunHint = Theme.chip({
		Size = UDim2.fromOffset(280, 32),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -8),
		Text = "",
		TextSize = 14,
		Visible = false,
	}, bottom, Theme.colors.evasive)

	-- ── hit counter (r2, battlegrounds style): my own server-confirmed combo, big number + HITS above the stack ──
	local comboFrame = Theme.frame({ Name = "ComboCounter", Visible = false }, gui)
	local comboScale = Instance.new("UIScale")
	comboScale.Parent = comboFrame
	local comboCount = Theme.text({
		Size = UDim2.fromScale(0.5, 1),
		TextScaled = true,
		Font = Theme.fonts.display,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, comboFrame)
	local comboStroke = Theme.textStroke(comboCount, nil, 3)
	local comboWord = Theme.text({
		Size = UDim2.new(0.5, -6, 0.62, 0),
		Position = UDim2.new(0.5, 6, 0.3, 0),
		Text = "HITS",
		TextScaled = true,
		Font = Theme.fonts.display,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, comboFrame)
	Theme.textStroke(comboWord, nil, 2.5)
	local combo = HudMeters.newCombo()
	local comboTones = { base = Theme.colors.text, gold = Theme.colors.gold, hot = Theme.colors.healthLow }
	State.comboHit:connect(function(count)
		local previous = combo.count
		HudMeters.comboHit(combo, count, os.clock())
		local tone = comboTones[HudMeters.comboTone(combo.count)]
		comboCount.Text = tostring(combo.count)
		comboCount.TextColor3 = tone
		comboWord.TextColor3 = tone:Lerp(Theme.colors.text, 0.4)
		comboStroke.Color = Theme.colors.ink
		-- Punch on each new hit only while UI motion is allowed (Roblox Reduced Motion); otherwise it just changes.
		if combo.count ~= previous and not VfxBudget.reducedMotion() then
			comboScale.Scale = 1.3
			TweenService:Create(comboScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		else
			comboScale.Scale = 1
		end
	end)

	-- ── KO feed (top-right): newest on top, at most HudMeters.FEED_MAX rows, gold edge on my own KOs ──
	local feed = Theme.frame({ Size = UDim2.fromOffset(300, 200), ClipsDescendants = true }, gui)
	local feedLayout = Instance.new("UIListLayout")
	feedLayout.Padding = UDim.new(0, 4)
	feedLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	feedLayout.SortOrder = Enum.SortOrder.LayoutOrder
	feedLayout.Parent = feed
	local feedOrder = 0
	local feedRows: { Frame } = {}
	State.koFeed:connect(function(entry)
		feedOrder -= 1
		local line = HudMeters.koLine(entry.attacker, entry.victim, player.DisplayName)
		local row = Theme.frame({
			Name = "KoRow",
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = Theme.alpha.hudPanel,
			BackgroundColor3 = if line.mine then Theme.colors.ink:Lerp(Theme.colors.gold, 0.18) else Theme.colors.ink,
			LayoutOrder = feedOrder,
		}, feed)
		Theme.corner(row, Theme.radius.sm)
		if line.mine then
			local edge = Theme.frame({
				Size = UDim2.new(0, 3, 1, 0),
				Position = UDim2.new(1, -3, 0, 0),
				BackgroundTransparency = 0,
				BackgroundColor3 = Theme.colors.gold,
			}, row)
			Theme.corner(edge, 2)
		end
		local label = Theme.text({
			Size = UDim2.new(1, -18, 1, 0),
			Position = UDim2.fromOffset(8, 0),
			Text = line.text,
			RichText = true,
			TextSize = Theme.textSizes.small,
			Font = Theme.fonts.ui,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)
		table.insert(feedRows, 1, row)
		while #feedRows > HudMeters.FEED_MAX do
			local oldest = table.remove(feedRows)
			if oldest then
				oldest:Destroy()
			end
		end
		task.delay(HudMeters.FEED_LIFE, function()
			if not row.Parent then
				return
			end
			local index = table.find(feedRows, row)
			if index then
				table.remove(feedRows, index)
			end
			if MotionPolicy.still(VfxBudget.motionPrefs()) then
				row:Destroy()
				return
			end
			TweenService:Create(row, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(label, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			task.delay(0.35, function()
				row:Destroy()
			end)
		end)
	end)

	-- ── toast ──
	local toast = Theme.chip({
		Size = UDim2.fromOffset(420, 40),
		TextSize = Theme.textSizes.body,
		TextWrapped = true,
		Visible = false,
	}, toastGui, Theme.colors.accent)
	toast.TextColor3 = Theme.colors.text
	local toastToken = 0
	State.notice:connect(function(text)
		toastToken += 1
		local token = toastToken
		toast.Text = text
		toast.Visible = true
		task.delay(2.6, function()
			if token == toastToken then
				toast.Visible = false
			end
		end)
	end)

	-- ── banner with speed streaks ──
	local banner = Theme.frame({
		Size = UDim2.new(1, 0, 0, 96),
		Position = UDim2.fromScale(-1, 0.22),
		BackgroundTransparency = 0.05,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ClipsDescendants = true,
		ZIndex = 10,
	}, gui)
	local bannerGradient = Theme.gradient(banner, Theme.colors.panel, Theme.colors.panelLight, 0)
	Theme.stroke(banner, Theme.colors.stroke, 1.5, 0.4)
	local bannerTitle = Theme.text({
		Size = UDim2.new(1, 0, 0, 56),
		Position = UDim2.fromOffset(0, 6),
		TextSize = 46,
		Font = Theme.fonts.display,
		ZIndex = 12,
	}, banner)
	local bannerSub = Theme.text(
		{ Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 62), TextSize = 20, ZIndex = 12 },
		banner
	)
	local streaks: { Frame } = {}
	for index = 1, 8 do
		local streak = Theme.frame({
			Size = UDim2.new(0.25, 0, 0, 3),
			Position = UDim2.fromOffset(0, 8 + index * 10),
			BackgroundTransparency = 0.4,
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 11,
		}, banner)
		table.insert(streaks, streak)
	end
	local bannerToken = 0
	local bannerTweens: { Tween } = {}
	local bannerPhase: ("in" | "out")? = nil -- a slide that is running right now (nil = still)
	local function slide(target: Instance, info: TweenInfo, goal: { [string]: any })
		local tween = TweenService:Create(target, info, goal)
		table.insert(bannerTweens, tween)
		tween:Play()
	end
	local function stopSlides()
		for _, tween in bannerTweens do
			tween:Cancel()
		end
		table.clear(bannerTweens)
	end
	State.banner:connect(function(info)
		bannerToken += 1
		local token = bannerToken
		stopSlides()
		bannerPhase = nil
		bannerTitle.Text = info.title
		bannerSub.Text = info.subtitle
		bannerGradient.Color = ColorSequence.new(Theme.colors.panel, info.color:Lerp(Theme.colors.panel, 0.4))
		bannerTitle.TextColor3 = info.color:Lerp(Color3.new(1, 1, 1), 0.55)
		-- Reduced Motion / Camera Motion 0: the banner just appears and disappears (no slide, no streaks).
		local still = MotionPolicy.caption(VfxBudget.motionPrefs()) == "static"
		for _, streak in streaks do
			streak.Visible = not still
		end
		if still then
			banner.Position = UDim2.fromScale(0, 0.22)
		else
			banner.Position = UDim2.fromScale(-1, 0.22)
			bannerPhase = "in"
			slide(banner, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0, 0.22) })
			for index, streak in streaks do
				streak.BackgroundColor3 = info.color
				streak.Position = UDim2.new(-0.3, 0, 0, 8 + index * 10)
				slide(streak, TweenInfo.new(0.5 + index * 0.05, Enum.EasingStyle.Quad), {
					Position = UDim2.new(1.1, 0, 0, 8 + index * 10),
				})
			end
			task.delay(0.6, function()
				if token == bannerToken and bannerPhase == "in" then
					bannerPhase = nil
				end
			end)
		end
		task.delay(2.4, function()
			if token == bannerToken then
				stopSlides()
				if MotionPolicy.caption(VfxBudget.motionPrefs()) == "static" then
					bannerPhase = nil
					banner.Position = UDim2.fromScale(-1, 0.22)
				else
					bannerPhase = "out"
					slide(banner, TweenInfo.new(0.3), { Position = UDim2.fromScale(1, 0.22) })
					task.delay(0.35, function()
						if token == bannerToken and bannerPhase == "out" then
							bannerPhase = nil
						end
					end)
				end
			end
		end)
	end)
	-- R-review finding 2: Reduced Motion / Camera Motion 0 chosen mid-slide snaps the banner to where it was going
	-- (on screen while showing, off screen while hiding) and hides the streaks. Nothing restarts.
	VfxBudget.onMotionChanged(function()
		if MotionPolicy.bannerSettle(VfxBudget.motionPrefs(), bannerPhase ~= nil) ~= "snap" then
			return
		end
		stopSlides()
		for _, streak in streaks do
			streak.Visible = false
		end
		banner.Position = if bannerPhase == "out" then UDim2.fromScale(-1, 0.22) else UDim2.fromScale(0, 0.22)
		bannerPhase = nil
	end)

	-- ── touch controls (placed by HudLayout; never below 44 px) ──
	local touch = Theme.frame({ Size = UDim2.fromScale(1, 1), Visible = false }, gui)
	local touchButtons: { [string]: TouchButton } = {}
	for _, spec in HudLayout.TOUCH_BUTTONS do
		local hold = spec.action == "Block"
		local action: Input.Action = spec.action :: any
		touchButtons[spec.action] = touchButton(touch, spec.text, action, hold)
	end
	local function refreshCaptions()
		local on = player:GetAttribute("Set_ButtonLabels") ~= false
		for _, t in touchButtons do
			t.caption.Visible = on
			t.icon.Position = if on then UDim2.fromScale(0.5, 0.42) else UDim2.fromScale(0.5, 0.5)
		end
	end
	player:GetAttributeChangedSignal("Set_ButtonLabels"):Connect(refreshCaptions)
	refreshCaptions()

	local function place(object: GuiObject, r: HudLayout.Rect)
		object.AnchorPoint = Vector2.zero
		object.Position = UDim2.fromOffset(r.x, r.y)
		object.Size = UDim2.fromOffset(r.w, r.h)
	end

	-- ── device- and screen-aware layout ──
	local function applyLayout()
		local device = State.device:get()
		local isTouch = device == "Touch"
		local size = gui.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			return
		end
		local plan = HudLayout.hud(size.X, size.Y, isTouch, Config.Ui.MinTouch)
		place(heroButton, plan.heroes)
		place(shards, plan.shards)
		place(shopButton, plan.shop)
		place(gearButton, plan.settings)
		place(hp.frame, plan.hp)
		place(hpText, plan.hpText)
		place(guard.frame, plan.guard)
		place(pickerHint, plan.hint)
		place(feed, plan.feed)
		place(toast, plan.toast)
		bottom.Size = UDim2.fromOffset(plan.barsDesign.x, plan.barsDesign.y)
		bottom.Position = UDim2.fromOffset(plan.bars.x + plan.bars.w / 2, plan.bars.y + plan.bars.h / 2)
		bottomScale.Scale = plan.barsScale
		local block = HudLayout.barsBlock(isTouch)
		place(surgeLabel, block.surgeLabel)
		place(surgeTrack, block.surge)
		place(surgeBand, block.surgeHit)
		place(evasive, block.evasive)
		surgeBand.Active = isTouch
		surgeBand.Visible = isTouch
		place(comboFrame, plan.combo)
		for index, slot in slots do
			local r = block.slots[index]
			slot.frame.Visible = plan.skills and r ~= nil
			slot.number.Visible = plan.skills and r ~= nil
			slot.frame.Active = isTouch -- phones tap the box; keyboard / gamepad use the keys
			if r then
				place(slot.frame, r)
				place(slot.number, block.numbers[index])
				slot.number.ZIndex = 6
			end
		end
		touch.Visible = isTouch
		for _, b in plan.buttons do
			local t = touchButtons[b.action]
			if t then
				t.button.Position = UDim2.fromOffset(b.x, b.y)
				t.button.Size = UDim2.fromOffset(b.size, b.size)
			end
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)

	State.device:observe(function(device)
		applyLayout()
		local hints: { [string]: string } = KEY_HINTS[device] or {}
		for index, slot in slots do
			local key = HudMeters.slotKey(index, hints[`Skill{index}`])
			slot.key.Text = key or ""
			slot.key.Visible = key ~= nil
		end
		heroTip.Text = if hints.Select then `Heroes  {hints.Select}` else "Heroes"
	end)

	State.profile:observe(function(profile)
		if profile then
			setShards(profile.Shards)
		end
	end)

	-- ── per-frame refresh from the latest server state ──
	local currentHero: Types.Hero? = nil
	local currentSurge = false
	local function refreshCards(hero: Types.Hero, surgeActive: boolean)
		local list = if surgeActive then hero.surge.skills else hero.skills
		for index, slot in slots do
			local move = list[index]
			slot.name.Text = string.upper(move.name)
			slot.stroke.Color = if surgeActive then Theme.colors.gold else Theme.colors.text
		end
	end

	local function cooldownLeft(fighter: any, hero: Types.Hero?, slot: number, elapsed: number): (number, number?)
		local key = MoveLookup.cooldownKey(slot, fighter.SurgeActive)
		local total: number? = nil
		if hero then
			local list = if fighter.SurgeActive then hero.surge.skills else hero.skills
			total = list[slot].cooldown
		end
		return math.max(0, (fighter.Cooldowns[key] or 0) - elapsed), total
	end

	-- Ready ping: a 0.15 s gold outline when a box comes off cooldown (none under Reduced Motion).
	local function ping(slot: Slot)
		if VfxBudget.reducedMotion() then
			return
		end
		slot.pingToken += 1
		local token = slot.pingToken
		slot.stroke.Color = Theme.colors.gold
		slot.stroke.Transparency = 0
		slot.stroke.Thickness = 2
		task.delay(0.15, function()
			if slot.pingToken == token then
				slot.stroke.Color = if currentSurge then Theme.colors.gold else Theme.colors.text
				slot.stroke.Transparency = SLOT_STROKE_ALPHA
				slot.stroke.Thickness = 1
			end
		end)
	end

	-- r309-polish-2 (R355 #7): the loop below writes a GUI property only when its value changed, and reads the
	-- Show HP Numbers setting from a cached attribute instead of calling GetAttribute every frame.
	local put = WriteOnChange.new()
	local showHpNumbers = player:GetAttribute("Set_ShowHpNumbers") == true
	player:GetAttributeChangedSignal("Set_ShowHpNumbers"):Connect(function()
		showHpNumbers = player:GetAttribute("Set_ShowHpNumbers") == true
	end)
	RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		local fighter = State.fighter:get()
		local inCombat = fighter ~= nil and (fighter.Phase ~= 0 or now - lastCombatAt < 1)
		put(pickerHint, "Visible", HudMeters.hintVisible(hintDue, hintDueAt, now, inCombat))
		if not fighter then
			return
		end
		local hero = HeroRegistry.get(fighter.Hero)
		if hero and (hero ~= currentHero or fighter.SurgeActive ~= currentSurge) then
			currentHero, currentSurge = hero, fighter.SurgeActive
			refreshCards(hero, fighter.SurgeActive)
		end
		local elapsed = now - fighter.ReceivedAt
		local maxHp = Config.Fighter.MaxHealth
		local hpValue = math.max(0, fighter.Hp)
		if hpValue ~= lastHp or fighter.Phase ~= 0 then
			lastHp = hpValue
			lastCombatAt = now
		end
		local fraction = hpValue / maxHp
		hp.set(fraction)
		HudMeters.stepTrail(trail, fraction, dt, VfxBudget.reducedMotion())
		hp.setTrail(trail.value)
		local tone = HudMeters.slimTone(hpValue, maxHp)
		hp.setColor(
			if tone == "low"
				then Theme.colors.healthLow
				elseif tone == "mid" then Theme.colors.healthMid
				else Theme.colors.health
		)
		local hpShown = HudMeters.hpVisible(hpValue, maxHp, now, lastCombatAt)
		put(hp.frame, "Visible", hpShown)
		put(hpText, "Visible", hpShown and showHpNumbers)
		put(hpText, "Text", `{math.ceil(hpValue)}`)
		put(guard.frame, "Visible", fighter.Phase == 1)
		guard.set(fighter.Guard / Config.Block.GuardMax)
		local freeReady = fighter.Evasive >= Config.Evasive.Max
		put(evasiveFill, "Size", UDim2.fromScale(1, math.clamp(fighter.Evasive / Config.Evasive.Max, 0, 1)))
		local device = State.device:get()
		local hints: { [string]: string } = KEY_HINTS[device] or {}
		local surgeReady = false
		if fighter.SurgeActive then
			local left = math.max(0, fighter.SurgeLeft - elapsed) / Config.Surge.Duration
			put(surgeFill, "Size", UDim2.fromScale(math.clamp(left, 0, 1), 1))
			put(surgeLabel, "Text", if hero then string.upper(hero.surge.name) else "SURGE")
			put(surgeLabel, "TextColor3", Theme.colors.gold)
		else
			surgeReady = fighter.Surge >= Config.Surge.Max
			-- Full: the key prompt over the pill (JJS / TSB), "TAP TO SURGE" on phones (the pill is the button).
			local prompt = if device == "Touch"
				then "TAP TO SURGE"
				elseif hints.Surge then `SURGE READY · {hints.Surge}`
				else "SURGE READY"
			put(surgeFill, "Size", UDim2.fromScale(math.clamp(fighter.Surge / Config.Surge.Max, 0, 1), 1))
			put(surgeLabel, "Text", if surgeReady then prompt else "SURGE")
			put(surgeLabel, "TextColor3", if surgeReady then Theme.colors.gold else Theme.colors.text)
		end
		-- Ready: the gold outline breathes 1 -> 2 px (never a blink; steady 2 px under Reduced Motion).
		put(surgeGlow, "Transparency", if surgeReady then 0 else 1)
		put(surgeGlow, "Thickness", HudMeters.readyStroke(now, VfxBudget.reducedMotion()))
		for index, slot in slots do
			local left, total = cooldownLeft(fighter, hero, index, elapsed)
			local remaining = HudMeters.cooldownFraction(left, total)
			local cooling = left > 0.05
			put(slot.drain, "Visible", cooling)
			put(slot.drain, "Size", UDim2.fromScale(1, remaining))
			put(slot.timer, "Text", HudMeters.cooldownText(left))
			if slot.cooling and not cooling then
				ping(slot)
			end
			slot.cooling = cooling
		end
		put(comboFrame, "Visible", HudMeters.comboVisible(combo, now, Config.Ui.ComboMin))
		local stunned = fighter.Phase == 3 or fighter.Phase == 4
		put(stunHint, "Visible", stunned and freeReady)
		put(
			stunHint,
			"Text",
			if hints.BreakFree then `Press {hints.BreakFree} to BREAK FREE` else "Tap FREE to break free"
		)
	end)

	-- ── district arrival banners ──
	local lastDistrict = ""
	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local district = Map.districtAt(root.Position.X, root.Position.Z)
				local id = if district then district.id else ""
				if id ~= lastDistrict then
					lastDistrict = id
					if district then
						State.banner:fire({
							title = string.upper(`Now entering · {district.name}`),
							subtitle = district.subtitle,
							color = Color3.fromRGB(district.color[1], district.color[2], district.color[3]),
						})
					end
				end
			end
		end
	end)
end
return Hud
