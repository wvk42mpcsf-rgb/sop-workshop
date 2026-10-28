--!strict
-- The fight HUD: health/guard/evasive/Surge bars, the skill bar with live cooldowns and key hints for the
-- current device, Shards counter, KO feed ("X bonked Y"), toasts, district/Surge/boss banners with speed
-- streaks, and big touch buttons on phones. Reads only State; never sends anything except via Input.press.
-- codex/ui-polish: one compact bottom-centre block (bars, plus skill cards on keyboard / gamepad) laid out by
-- Shared/Logic/HudLayout inside the device safe area (ScreenInsets = CoreUISafeInsets): touch buttons never below
-- 44 px, bars / cluster / KO feed / top row never overlap on phones. Banners hold still under Reduced Motion or
-- Camera Motion 0 (MotionPolicy.caption; no slide, no streaks).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local HudLayout = require(ReplicatedStorage.Shared.Logic.HudLayout)
local Input = require(script.Parent.Parent.Controllers.Input)
local Map = require(ReplicatedStorage.Shared.Data.Map)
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

type SkillCard = { frame: Frame, name: TextLabel, key: TextLabel, cover: Frame, timer: TextLabel, glyph: TextLabel }

local function skillCard(parent: Instance, order: number): SkillCard
	local frame = Theme.panel({ Size = UDim2.fromOffset(96, 80), LayoutOrder = order }, parent)
	local glyph = Theme.text({
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.fromOffset(0, 4),
		TextSize = 26,
		Font = Theme.fonts.display,
	}, frame)
	local name = Theme.text({
		Size = UDim2.new(1, -8, 0, 30),
		Position = UDim2.fromOffset(4, 36),
		TextSize = 13,
		TextWrapped = true,
	}, frame)
	local key = Theme.chip({
		Size = UDim2.fromOffset(28, 22),
		Position = UDim2.new(1, -20, 0, -10),
		TextSize = 14,
		ZIndex = 4,
	}, frame, Theme.colors.gold)
	key.TextColor3 = Theme.colors.textOnLight
	Theme.textStroke(key, nil, 0)
	local cover = Theme.frame({
		Size = UDim2.fromScale(1, 0),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		BackgroundTransparency = 0.35,
		BackgroundColor3 = Color3.fromRGB(10, 14, 20),
		ZIndex = 3,
	}, frame)
	Theme.corner(cover, 12)
	local timer =
		Theme.text({ Size = UDim2.fromScale(1, 1), TextSize = 26, ZIndex = 4, Font = Theme.fonts.display }, frame)
	return { frame = frame, name = name, key = key, cover = cover, timer = timer, glyph = glyph }
end

local function touchButton(
	parent: Instance,
	text: string,
	size: number,
	position: UDim2,
	action: Input.Action,
	hold: boolean
): TextButton
	local button = Theme.button({
		Size = UDim2.fromOffset(size, size),
		Position = position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Text = text,
		TextSize = math.floor(size / 4.2),
		TextWrapped = true,
	}, parent, if action == "M1" then "coral" elseif action == "Surge" then "gold" else "primary")
	local corner = button:FindFirstChildOfClass("UICorner") or Theme.corner(button)
	corner.CornerRadius = UDim.new(0, size // 2)
	button.InputBegan:Connect(function(inputObject)
		if
			inputObject.UserInputType == Enum.UserInputType.Touch
			or inputObject.UserInputType == Enum.UserInputType.MouseButton1
		then
			Input.press(action, true)
		end
	end)
	button.InputEnded:Connect(function(inputObject)
		if
			hold
			and (
				inputObject.UserInputType == Enum.UserInputType.Touch
				or inputObject.UserInputType == Enum.UserInputType.MouseButton1
			)
		then
			Input.press(action, false)
		end
	end)
	return button
end

function Hud.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StarshardHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- the whole HUD stays inside notches and the home bar
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	-- ── top-left: hero + shards ──
	local topLeft = Theme.frame({ Size = UDim2.fromScale(1, 1) }, gui) -- children placed by HudLayout
	local heroButton = Theme.button({ Size = UDim2.fromOffset(150, 44), Text = "HEROES" }, topLeft, "gold")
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
		TextSize = 18,
		TextWrapped = true,
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.colors.panel,
		Active = false,
	}, gui)
	local hintSize = Instance.new("UISizeConstraint")
	hintSize.MaxSize = Vector2.new(300, 46)
	hintSize.Parent = pickerHint
	Theme.corner(pickerHint, 8)
	local function refreshPickerHint()
		pickerHint.Visible = PickerFlow.reminderVisible(State.pickerConfirmed:get(), State.selectOpen:get())
	end
	State.pickerConfirmed:observe(refreshPickerHint)
	State.selectOpen:observe(refreshPickerHint)
	refreshPickerHint()
	local shards = Theme.chip(
		{ Size = UDim2.fromOffset(150, 40), Position = UDim2.fromOffset(160, 2), TextSize = 18 },
		topLeft,
		Theme.colors.panelLight
	)
	-- SHOP opens the Shop menu on click only, and only outside a fight (UI/Shop.request).
	local shopButton = Theme.button(
		{ Size = UDim2.fromOffset(100, 44), Position = UDim2.fromOffset(320, 0), Text = "SHOP" },
		topLeft,
		"primary"
	)
	shopButton.Activated:Connect(function()
		Shop.request()
	end)
	local setShards = Theme.shardCounter(shards)
	setShards(0)

	-- ── bottom-centre: bars (+ skill cards off touch), one block scaled by HudLayout ──
	local bottom = Theme.frame({
		Size = UDim2.fromOffset(HudLayout.BARS_DESKTOP.x, HudLayout.BARS_DESKTOP.y),
		AnchorPoint = Vector2.new(0.5, 0.5),
	}, gui)
	local bottomScale = Instance.new("UIScale")
	bottomScale.Parent = bottom
	local heroName = Theme.text({
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.fromOffset(0, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 20,
		Font = Theme.fonts.display,
	}, bottom)
	local hp =
		Theme.bar({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 26) }, Theme.colors.health, bottom)
	local guard =
		Theme.bar({ Size = UDim2.new(0.5, -4, 0, 12), Position = UDim2.fromOffset(0, 54) }, Theme.colors.guard, bottom)
	local evasive = Theme.bar(
		{ Size = UDim2.new(0.5, -4, 0, 12), Position = UDim2.new(0.5, 4, 0, 54) },
		Theme.colors.evasive,
		bottom
	)
	local surge =
		Theme.bar({ Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 70) }, Theme.colors.surge, bottom)
	local skillRow = Theme.frame({ Size = UDim2.new(1, 0, 0, 80), Position = UDim2.fromOffset(0, 94) }, bottom)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = skillRow
	local cards: { SkillCard } = {}
	for index = 1, 5 do
		cards[index] = skillCard(skillRow, index)
	end

	local stunHint = Theme.chip({
		Size = UDim2.fromOffset(260, 36),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -8),
		Text = "",
		TextSize = 18,
		Visible = false,
	}, bottom, Theme.colors.evasive)
	stunHint.TextColor3 = Theme.colors.textOnLight
	Theme.textStroke(stunHint, nil, 0)

	-- ── KO feed (top-right) ──
	local feed = Theme.frame({ Size = UDim2.fromOffset(300, 200), ClipsDescendants = true }, gui)
	local feedLayout = Instance.new("UIListLayout")
	feedLayout.Padding = UDim.new(0, 6)
	feedLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	feedLayout.SortOrder = Enum.SortOrder.LayoutOrder
	feedLayout.Parent = feed
	local feedOrder = 0
	State.koFeed:connect(function(entry)
		feedOrder -= 1
		local text = if entry.attacker ~= ""
			then `{entry.attacker} bonked {entry.victim}!`
			else `{entry.victim} took a tumble!`
		local chip = Theme.chip({
			Size = UDim2.new(1, -10, 0, 30),
			Text = text,
			TextSize = 16,
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = feedOrder,
		}, feed, Theme.colors.panelLight)
		task.delay(6, function()
			TweenService:Create(chip, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			task.wait(0.45)
			chip:Destroy()
		end)
		local children = feed:GetChildren()
		if #children > 7 then
			for _, child in children do
				if child:IsA("TextLabel") and child.LayoutOrder > feedOrder + 4 then
					child:Destroy()
				end
			end
		end
	end)

	-- ── toast ──
	local toast = Theme.chip({
		Size = UDim2.fromOffset(420, 40),
		TextSize = 18,
		TextWrapped = true,
		Visible = false,
	}, gui, Theme.colors.accent)
	toast.TextColor3 = Theme.colors.textOnLight
	Theme.textStroke(toast, nil, 0)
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
	local touchButtons: { [string]: TextButton } = {}
	for _, spec in HudLayout.TOUCH_BUTTONS do
		local hold = spec.action == "Block"
		local action: Input.Action = spec.action :: any
		touchButtons[spec.action] =
			touchButton(touch, spec.text, spec.size, UDim2.fromOffset(spec.x, spec.y), action, hold)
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
		place(pickerHint, plan.hint)
		place(feed, plan.feed)
		place(toast, plan.toast)
		bottom.Size = UDim2.fromOffset(plan.barsDesign.x, plan.barsDesign.y)
		bottom.Position = UDim2.fromOffset(plan.bars.x + plan.bars.w / 2, plan.bars.y + plan.bars.h / 2)
		bottomScale.Scale = plan.barsScale
		skillRow.Visible = plan.skills
		touch.Visible = isTouch
		for _, b in plan.buttons do
			local button = touchButtons[b.action]
			if button then
				button.Position = UDim2.fromOffset(b.x, b.y)
				button.Size = UDim2.fromOffset(b.size, b.size)
				button.TextSize = math.max(12, math.floor(b.size / 4.2))
				local corner = button:FindFirstChildOfClass("UICorner")
				if corner then
					corner.CornerRadius = UDim.new(0, b.size // 2)
				end
			end
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)

	State.device:observe(function(device)
		applyLayout()
		local hints: { [string]: string } = KEY_HINTS[device] or {}
		local keys = { "M1", "Skill1", "Skill2", "Skill3", "Skill4" }
		for index, card in cards do
			card.key.Text = hints[keys[index]] or ""
			card.key.Visible = card.key.Text ~= ""
		end
		heroButton.Text = if hints.Select then `HEROES ({hints.Select})` else "HEROES"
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
		cards[1].glyph.Text = "✊"
		cards[1].name.Text = "Combo"
		for slot = 1, 4 do
			local move = list[slot]
			cards[slot + 1].glyph.Text = move.glyph
			cards[slot + 1].name.Text = move.name
		end
		local glow = HeroLook.paletteColor(hero, "glow")
		for _, card in cards do
			local stroke = card.frame:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = if surgeActive then Theme.colors.surge else glow
			end
		end
		heroName.Text = if surgeActive then `{hero.name} · {hero.surge.name}` else hero.name
		heroName.TextColor3 = glow:Lerp(Color3.new(1, 1, 1), 0.5)
	end

	RunService.RenderStepped:Connect(function()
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
		local hpValue = math.max(0, fighter.Hp)
		hp.set(hpValue / Config.Fighter.MaxHealth, `{math.ceil(hpValue)} / {Config.Fighter.MaxHealth}`)
		hp.fill.BackgroundColor3 = if hpValue <= Config.Evasive.LowHealthThreshold
			then Theme.colors.healthLow
			else Theme.colors.health
		guard.set(fighter.Guard / Config.Block.GuardMax, "GUARD")
		evasive.set(
			fighter.Evasive / Config.Evasive.Max,
			if fighter.Evasive >= Config.Evasive.Max then "BREAK FREE READY" else "EVASIVE"
		)
		if fighter.SurgeActive then
			surge.set(math.max(0, fighter.SurgeLeft - elapsed) / Config.Surge.Duration, "SURGE ACTIVE")
		else
			surge.set(
				fighter.Surge / Config.Surge.Max,
				if fighter.Surge >= Config.Surge.Max then "SURGE READY!" else "SURGE"
			)
		end
		for index, card in cards do
			local key = if index == 1 then "M1" else MoveLookup.cooldownKey(index - 1, fighter.SurgeActive)
			local total: number? = nil
			if hero and index > 1 then
				local list = if fighter.SurgeActive then hero.surge.skills else hero.skills
				total = list[index - 1].cooldown
			end
			local left = math.max(0, (fighter.Cooldowns[key] or 0) - elapsed)
			card.cover.Size = UDim2.fromScale(1, if left > 0 then math.clamp(left / (total or 1), 0, 1) else 0)
			card.timer.Text = if left > 0.05 then string.format("%.1f", left) else ""
		end
		local stunned = fighter.Phase == 3 or fighter.Phase == 4
		stunHint.Visible = stunned and fighter.Evasive >= Config.Evasive.Max
		local hints: { [string]: string } = KEY_HINTS[State.device:get()] or {}
		stunHint.Text = if hints.BreakFree then `Press {hints.BreakFree} to BREAK FREE!` else "Tap FREE to break free!"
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
