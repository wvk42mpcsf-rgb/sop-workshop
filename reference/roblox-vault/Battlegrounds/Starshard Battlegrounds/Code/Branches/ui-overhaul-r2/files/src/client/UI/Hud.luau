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
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local HudLayout = require(ReplicatedStorage.Shared.Logic.HudLayout)
local HudMeters = require(ReplicatedStorage.Shared.Logic.HudMeters)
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
local VfxBudget = require(script.Parent.Parent.Vfx.VfxBudget)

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

-- codex/ui-overhaul-r1: one clockwise radial cooldown sweep (Shared/Logic/HudMeters.sweep) over a slot or a round
-- touch button: two half masks, each clipping a full-size dark square whose UIGradient is a hard 0 / 1 step.
local SWEEP_STEP = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.499, 0),
	NumberSequenceKeypoint.new(0.5, 1),
	NumberSequenceKeypoint.new(1, 1),
})

type Sweep = { root: Frame, set: (remaining: number) -> () }

local function sweepOverlay(parent: Instance, radius: UDim, z: number): Sweep
	local root = Theme.frame({ Name = "Sweep", Size = UDim2.fromScale(1, 1), ZIndex = z, Visible = false }, parent)
	local function half(right: boolean): (Frame, UIGradient)
		local mask = Theme.frame({
			Size = UDim2.fromScale(0.5, 1),
			Position = UDim2.fromScale(if right then 0.5 else 0, 0),
			ClipsDescendants = true,
			ZIndex = z,
		}, root)
		local square = Theme.frame({
			Size = UDim2.fromScale(2, 1),
			Position = UDim2.fromScale(if right then -1 else 0, 0),
			BackgroundTransparency = Theme.alpha.cooldown,
			BackgroundColor3 = Theme.colors.cooldown,
			ZIndex = z,
		}, mask)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = radius
		corner.Parent = square
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = SWEEP_STEP
		gradient.Parent = square
		return mask, gradient
	end
	local rightMask, rightGradient = half(true)
	local leftMask, leftGradient = half(false)
	return {
		root = root,
		set = function(remaining: number)
			local s = HudMeters.sweep(remaining)
			root.Visible = s.right or s.left
			rightMask.Visible = s.right
			rightGradient.Rotation = s.rightRotation
			leftMask.Visible = s.left
			leftGradient.Rotation = s.leftRotation
		end,
	}
end

-- r2: a numbered hotbar box (TSB / JJS style): big slot number top-left, the gamepad key top-right when it isn't
-- the number, glyph in the middle, move name on a band along the bottom. Cooling down: the whole box darkens,
-- the radial sweep runs and the seconds left sit on top. A TextButton, so on phones tapping it is the skill.
type Slot = {
	frame: TextButton,
	stroke: UIStroke,
	number: TextLabel,
	glyph: TextLabel,
	name: TextLabel,
	band: Frame,
	key: TextLabel,
	dim: Frame,
	sweep: Sweep,
	timer: TextLabel,
	cooling: boolean,
}

local function hotbarSlot(parent: Instance, index: number): Slot
	local frame = Instance.new("TextButton")
	frame.Name = `Hotbar_Skill{index}`
	frame.Text = ""
	frame.AutoButtonColor = false
	frame.BorderSizePixel = 0
	frame.BackgroundTransparency = Theme.alpha.hudPanel
	frame.BackgroundColor3 = Theme.colors.ink
	frame.Parent = parent
	Theme.corner(frame, Theme.radius.sm)
	local stroke = Theme.stroke(frame, Theme.colors.line, Theme.strokes.focus, 0)
	local glyph = Theme.text({
		Size = UDim2.fromScale(1, 0.5),
		Position = UDim2.fromScale(0, 0.14),
		TextScaled = true,
		Font = Theme.fonts.display,
		ZIndex = 2,
	}, frame)
	local glyphMax = Instance.new("UITextSizeConstraint")
	glyphMax.MaxTextSize = 34
	glyphMax.Parent = glyph
	local band = Theme.frame({
		Size = UDim2.fromScale(1, 0.3),
		Position = UDim2.fromScale(0, 0.7),
		BackgroundTransparency = 0.15,
		BackgroundColor3 = Theme.colors.ink,
		ZIndex = 2,
	}, frame)
	Theme.corner(band, Theme.radius.sm)
	local name = Theme.text({
		Size = UDim2.new(1, -6, 1, 0),
		Position = UDim2.fromOffset(3, 0),
		TextScaled = true,
		Font = Theme.fonts.ui,
		ZIndex = 3,
	}, band)
	local nameMax = Instance.new("UITextSizeConstraint")
	nameMax.MaxTextSize = Theme.textSizes.caption
	nameMax.MinTextSize = 11
	nameMax.Parent = name
	local number = Theme.text({
		Size = UDim2.fromOffset(22, 24),
		Position = UDim2.fromOffset(4, 1),
		Text = tostring(index),
		TextSize = Theme.textSizes.heading,
		Font = Theme.fonts.display,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 8,
	}, frame)
	Theme.textStroke(number, nil, 2)
	local key = Theme.chip({
		Size = UDim2.fromOffset(28, 20),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -3, 0, 3),
		TextSize = Theme.textSizes.caption,
		Visible = false,
		ZIndex = 8,
	}, frame, Theme.colors.gold)
	local dim = Theme.frame({
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0.45,
		BackgroundColor3 = Theme.colors.cooldown,
		Visible = false,
		ZIndex = 4,
	}, frame)
	Theme.corner(dim, Theme.radius.sm)
	local sweep = sweepOverlay(frame, UDim.new(0, Theme.radius.sm), 5)
	local timer = Theme.text({
		Size = UDim2.fromScale(1, 0.62),
		Position = UDim2.fromScale(0, 0.08),
		TextSize = Theme.textSizes.number + 6,
		Font = Theme.fonts.number,
		ZIndex = 7,
	}, frame)
	Theme.textStroke(timer, nil, 2.5)
	return {
		frame = frame,
		stroke = stroke,
		number = number,
		glyph = glyph,
		name = name,
		band = band,
		key = key,
		dim = dim,
		sweep = sweep,
		timer = timer,
		cooling = false,
	}
end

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

-- A round thumb-cluster button (touch): big glyph or word, the move name under skill glyphs, and a sweep + number
-- while it cools down. Pressing darkens the fill (no motion). Never below Config.Ui.MinTouch (HudLayout).
type TouchButton = {
	button: TextButton,
	stroke: UIStroke,
	main: TextLabel,
	name: TextLabel,
	sweep: Sweep,
	timer: TextLabel,
	skill: boolean,
}

local function touchButton(parent: Instance, text: string, action: Input.Action, hold: boolean): TouchButton
	local skill = string.sub(action, 1, 5) == "Skill"
	local tint = if action == "M1"
		then Theme.colors.healthLow
		elseif action == "Surge" then Theme.colors.surge
		elseif action == "Block" then Theme.colors.guard
		elseif action == "BreakFree" then Theme.colors.evasive
		elseif skill then Theme.colors.accent
		else Theme.colors.line
	local button = Instance.new("TextButton")
	button.Name = `Touch_{action}`
	button.Text = ""
	button.AutoButtonColor = false
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.BackgroundColor3 = Theme.colors.ink
	button.BackgroundTransparency = Theme.alpha.hudPanel
	button.BorderSizePixel = 0
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = button
	local stroke = Theme.stroke(button, tint, Theme.strokes.bold, 0)
	local main = Theme.text({
		Size = if skill then UDim2.fromScale(1, 0.56) else UDim2.fromScale(1, 1),
		Position = if skill then UDim2.fromScale(0, 0.12) else UDim2.fromScale(0, 0),
		Text = text,
		Font = if skill then Theme.fonts.display else Theme.fonts.ui,
		ZIndex = 2,
	}, button)
	local name = Theme.text({
		Size = UDim2.new(1, -10, 0.24, 0),
		Position = UDim2.new(0, 5, 0.62, 0),
		TextSize = Theme.textSizes.caption,
		Font = Theme.fonts.ui,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Visible = skill,
		ZIndex = 2,
	}, button)
	local sweep = sweepOverlay(button, UDim.new(0.5, 0), 5)
	local timer = Theme.text({
		Size = UDim2.fromScale(1, 1),
		Font = Theme.fonts.number,
		ZIndex = 7,
	}, button)
	Theme.textStroke(timer, nil, 2)
	pressable(button, action, hold, function()
		button.BackgroundTransparency = 0
		button.BackgroundColor3 = Theme.colors.ink:Lerp(tint, 0.35)
	end, function()
		button.BackgroundTransparency = Theme.alpha.hudPanel
		button.BackgroundColor3 = Theme.colors.ink
	end)
	return { button = button, stroke = stroke, main = main, name = name, sweep = sweep, timer = timer, skill = skill }
end

function Hud.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StarshardHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- the whole HUD stays inside notches and the home bar
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	-- ── top row: HEROES · Shards · SHOP · gear ──
	local topLeft = Theme.frame({ Size = UDim2.fromScale(1, 1) }, gui) -- children placed by HudLayout
	local heroButton = Theme.button({ Size = UDim2.fromOffset(140, 44), Text = "HEROES" }, topLeft, "gold")
	heroButton.Activated:Connect(function()
		Input.press("Select", true)
	end)
	-- R178 (from the ChatGPT picker patch): until the server confirms a pick, a reminder under HEROES while the
	-- picker is closed. Non-interactive; at most 300 px wide so it fits phone portrait.
	local pickerHint = Theme.text({
		Name = "PickerHint",
		Size = UDim2.new(1, -24, 0, 46),
		Position = UDim2.fromOffset(12, 60),
		Text = PickerFlow.REMINDER,
		TextSize = Theme.textSizes.body,
		TextWrapped = true,
		BackgroundTransparency = Theme.alpha.hudPanel,
		BackgroundColor3 = Theme.colors.ink,
		Active = false,
	}, gui)
	local hintSize = Instance.new("UISizeConstraint")
	hintSize.MaxSize = Vector2.new(300, 46)
	hintSize.Parent = pickerHint
	Theme.corner(pickerHint, Theme.radius.md)
	Theme.stroke(pickerHint, Theme.colors.gold, Theme.strokes.hair, 0.2)
	local function refreshPickerHint()
		pickerHint.Visible = PickerFlow.reminderVisible(State.pickerConfirmed:get(), State.selectOpen:get())
	end
	State.pickerConfirmed:observe(refreshPickerHint)
	State.selectOpen:observe(refreshPickerHint)
	refreshPickerHint()
	local shards =
		Theme.chip({ Size = UDim2.fromOffset(140, 40), TextSize = Theme.textSizes.label }, topLeft, Theme.colors.shard)
	-- SHOP opens the Shop menu on click only, and only outside a fight (UI/Shop.request).
	local shopButton = Theme.button({ Size = UDim2.fromOffset(100, 44), Text = "SHOP" }, topLeft, "ghost")
	shopButton.Activated:Connect(function()
		Shop.request()
	end)
	-- codex/ui-overhaul-r1: the gear opens UI/Settings (Flashing Lights, Camera Motion, volumes).
	local gearButton =
		Theme.button({ Name = "SettingsGear", Size = UDim2.fromOffset(48, 44), Text = "⚙" }, topLeft, "ghost")
	gearButton.Activated:Connect(function()
		Settings.toggle()
	end)
	local setShards = Theme.shardCounter(shards)
	setShards(0)

	-- ── bottom-centre stack (r2): name + HP, guard | evasive, Surge bar, four numbered boxes (HudLayout.barsBlock) ──
	local bottom = Theme.frame({
		Size = UDim2.fromOffset(HudLayout.BARS_DESKTOP.x, HudLayout.BARS_DESKTOP.y),
		AnchorPoint = Vector2.new(0.5, 0.5),
	}, gui)
	local bottomScale = Instance.new("UIScale")
	bottomScale.Parent = bottom
	local heroName = Theme.text({
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = Theme.textSizes.label + 2,
		Font = Theme.fonts.display,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, bottom)
	local hpText = Theme.text({
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = Theme.textSizes.label + 2,
		Font = Theme.fonts.number,
		RichText = true,
	}, bottom)
	local hp = Theme.bar({}, Theme.colors.health, bottom, { trail = true, ticks = 4, radius = Theme.radius.sm })
	local guard = Theme.bar({}, Theme.colors.guard, bottom)
	local evasive = Theme.bar({}, Theme.colors.evasive, bottom)
	-- The Surge band: a clear button around the Surge bar. On phones tapping it is Surge (JJS: tap the Awakening
	-- bar); off touch it is inert (Active false) and G / D-pad up stay the input.
	local surgeBand = Instance.new("TextButton")
	surgeBand.Name = "SurgeBar"
	surgeBand.Text = ""
	surgeBand.AutoButtonColor = false
	surgeBand.BackgroundTransparency = 1
	surgeBand.BorderSizePixel = 0
	surgeBand.Parent = bottom
	local surge = Theme.bar({}, Theme.colors.surge, bottom, { ticks = 4 })
	surge.label.TextSize = Theme.textSizes.small
	surge.label.FontFace = Theme.fonts.display
	surge.frame.ZIndex = 2
	local surgeGlow = Theme.stroke(surge.frame, Theme.colors.gold, Theme.strokes.focus, 1)
	pressable(surgeBand, "Surge", false)
	local slots: { Slot } = {}
	for index = 1, 4 do
		local slot = hotbarSlot(bottom, index)
		slots[index] = slot
		local action: Input.Action = `Skill{index}` :: any
		pressable(slot.frame, action, false, function()
			slot.frame.BackgroundTransparency = 0
		end, function()
			slot.frame.BackgroundTransparency = Theme.alpha.hudPanel
		end)
	end
	local trail = HudMeters.newTrail(1)
	local barsLabels = true

	local stunHint = Theme.chip({
		Size = UDim2.fromOffset(280, 36),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -8),
		Text = "",
		TextSize = Theme.textSizes.label,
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
	}, gui, Theme.colors.accent)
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
		place(pickerHint, plan.hint)
		place(feed, plan.feed)
		place(toast, plan.toast)
		bottom.Size = UDim2.fromOffset(plan.barsDesign.x, plan.barsDesign.y)
		bottom.Position = UDim2.fromOffset(plan.bars.x + plan.bars.w / 2, plan.bars.y + plan.bars.h / 2)
		bottomScale.Scale = plan.barsScale
		local block = HudLayout.barsBlock(isTouch)
		place(heroName, block.name)
		place(hpText, block.hpText)
		place(hp.frame, block.hp)
		place(guard.frame, block.guard)
		place(evasive.frame, block.evasive)
		place(surge.frame, block.surge)
		place(surgeBand, block.surgeHit)
		surgeBand.Active = isTouch
		surgeBand.Visible = isTouch
		place(comboFrame, plan.combo)
		barsLabels = block.labels
		guard.label.Visible = block.labels
		evasive.label.Visible = block.labels
		for index, slot in slots do
			local r = block.slots[index]
			slot.frame.Visible = plan.skills and r ~= nil
			slot.frame.Active = isTouch -- phones tap the box; keyboard / gamepad use the keys
			if r then
				place(slot.frame, r)
			end
		end
		touch.Visible = isTouch
		for _, b in plan.buttons do
			local t = touchButtons[b.action]
			if t then
				t.button.Position = UDim2.fromOffset(b.x, b.y)
				t.button.Size = UDim2.fromOffset(b.size, b.size)
				t.main.TextSize = if t.skill
					then math.max(Theme.textSizes.label, math.floor(b.size / 2.6))
					else math.max(Theme.textSizes.caption, math.floor(b.size / 4.4))
				t.timer.TextSize = math.max(Theme.textSizes.label, math.floor(b.size / 3))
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
		heroButton.Text = if hints.Select then `HEROES  {hints.Select}` else "HEROES"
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
			slot.glyph.Text = move.glyph
			slot.name.Text = string.upper(move.name)
		end
		local glow = HeroLook.paletteColor(hero, "glow")
		for _, slot in slots do
			slot.stroke.Color = if surgeActive then Theme.colors.surge else glow:Lerp(Theme.colors.line, 0.35)
			slot.band.BackgroundColor3 = Theme.colors.ink:Lerp(glow, 0.22)
		end
		heroName.Text = string.upper(if surgeActive then `{hero.name} · {hero.surge.name}` else hero.name)
		heroName.TextColor3 = glow:Lerp(Color3.new(1, 1, 1), 0.55)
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

	local whiteHex = Theme.hex(Theme.colors.text)
	local dimHex = Theme.hex(Theme.colors.textDim)
	RunService.RenderStepped:Connect(function(dt: number)
		local fighter = State.fighter:get()
		if not fighter then
			return
		end
		local hero = HeroRegistry.get(fighter.Hero)
		if hero and (hero ~= currentHero or fighter.SurgeActive ~= currentSurge) then
			currentHero, currentSurge = hero, fighter.SurgeActive
			refreshCards(hero, fighter.SurgeActive)
		end
		local elapsed = os.clock() - fighter.ReceivedAt
		local maxHp = Config.Fighter.MaxHealth
		local hpValue = math.max(0, fighter.Hp)
		local fraction = hpValue / maxHp
		hp.set(fraction)
		HudMeters.stepTrail(trail, fraction, dt, VfxBudget.reducedMotion())
		hp.setTrail(trail.value)
		local tone = HudMeters.healthTone(hpValue, maxHp, Config.Evasive.LowHealthThreshold)
		hp.setColor(
			if tone == "low"
				then Theme.colors.healthLow
				elseif tone == "mid" then Theme.colors.healthMid
				else Theme.colors.health
		)
		hpText.Text =
			`<font color="{whiteHex}">{math.ceil(hpValue)}</font><font color="{dimHex}" size="14"> / {maxHp}</font>`
		guard.set(fighter.Guard / Config.Block.GuardMax, if barsLabels then "GUARD" else nil)
		local freeReady = fighter.Evasive >= Config.Evasive.Max
		evasive.set(
			fighter.Evasive / Config.Evasive.Max,
			if not barsLabels then nil elseif freeReady then "BREAK FREE READY" else "EVASIVE"
		)
		local device = State.device:get()
		local hints: { [string]: string } = KEY_HINTS[device] or {}
		local surgeReady = false
		if fighter.SurgeActive then
			surge.set(math.max(0, fighter.SurgeLeft - elapsed) / Config.Surge.Duration, "SURGE ACTIVE")
			surge.setColor(Theme.colors.gold)
		else
			surgeReady = fighter.Surge >= Config.Surge.Max
			-- Full: the key prompt on the bar itself (JJS / TSB), "TAP TO SURGE" on phones (the bar is the button).
			local prompt = if device == "Touch"
				then "TAP TO SURGE"
				elseif hints.Surge then `SURGE READY  ·  {hints.Surge}`
				else "SURGE READY"
			surge.set(fighter.Surge / Config.Surge.Max, if surgeReady then prompt else "SURGE")
			surge.setColor(if surgeReady then Theme.colors.gold else Theme.colors.surge)
		end
		-- A steady gold outline when ready (no blinking: Flashing Lights stays off by default).
		surgeGlow.Transparency = if surgeReady then 0 else 1
		for index, slot in slots do
			local left, total = cooldownLeft(fighter, hero, index, elapsed)
			slot.sweep.set(HudMeters.cooldownFraction(left, total))
			slot.timer.Text = HudMeters.cooldownText(left)
			local cooling = left > 0.05
			slot.dim.Visible = cooling
			slot.glyph.TextTransparency = if cooling then 0.6 else 0
			slot.cooling = cooling
		end
		comboFrame.Visible = HudMeters.comboVisible(combo, os.clock(), Config.Ui.ComboMin)
		local stunned = fighter.Phase == 3 or fighter.Phase == 4
		stunHint.Visible = stunned and freeReady
		stunHint.Text = if hints.BreakFree then `Press {hints.BreakFree} to BREAK FREE` else "Tap FREE to break free"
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
