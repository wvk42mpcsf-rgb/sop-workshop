--!strict
-- Character select: a world-space showcase stage (Auras.pedestal with the chosen hero bobbing and turning,
-- framed by a scripted camera) plus a flat card for every hero. PLAY asks the server to switch; the server checks
-- ownership.
-- codex/ui-polish (TikTok triage, UI Polish Spec, Claude R192): cards are flat on every tier (colour swatch, name,
-- role pill, POWER / SPEED / RANGE segment bars from Shared/Logic/HeroCard; no rarity, ever) in a scrolling list,
-- so the world stage is the one live preview (no per-card ViewportFrames, rigs or spin loop). The stage holds
-- still on Low and under Reduced Motion (MotionPolicy.pedestal). Layout from Shared/Logic/HudLayout.picker inside
-- the safe area; BACK and PLAY are >= 46 px; the details panel pops open with UI/Polish.menu.
-- codex/ui-overhaul-r1: flat slate cards (hero strip, name, role pill, difficulty, a plain role blurb from
-- HeroCard.roleBlurb, lock), the chosen card gets a gold outline and edge bar, a dark header band and card scrim,
-- and a "SELECTED: NAME" confirm line right above PLAY. The neon-galaxy stage is now a clean slate pedestal.
-- R177 (picker-hint drop): "Pick a hero to fight" under the heading while the picker is open, and as a notice
-- when someone attacks with no hero. The picker closes only on the server's Net.HeroSelected Ok; a refusal or a
-- timed-out request keeps it open (Shared/Logic/PickerFlow). R178: each PLAY carries a RequestId the server
-- echoes, so only the answer to the request in flight counts; the hint stays until the first confirmed pick.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Auras = require(script.Parent.Parent.Vfx.Auras)
local CameraFollow = require(script.Parent.Parent.Controllers.CameraFollow)
local Config = require(ReplicatedStorage.Shared.Config)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local HeroCard = require(ReplicatedStorage.Shared.Logic.HeroCard)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local HudLayout = require(ReplicatedStorage.Shared.Logic.HudLayout)
local MotionPolicy = require(ReplicatedStorage.Shared.Logic.MotionPolicy)
local Palette = require(ReplicatedStorage.Shared.Visual.Palette)
local UiTheme = require(ReplicatedStorage.Shared.Visual.UiTheme)
local Net = require(script.Parent.Parent.Net)
local PickerFlow = require(ReplicatedStorage.Shared.Logic.PickerFlow)
local Polish = require(script.Parent.Polish)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Theme)
local Types = require(ReplicatedStorage.Shared.Data.Types)
local VfxBudget = require(script.Parent.Parent.Vfx.VfxBudget)

local CharacterSelect = {}
local devPlay: (() -> ())? = nil

-- Studio-only screenshot / evidence hook (Main.client StarshardDevUi "Play"): the same path as pressing PLAY on
-- the selected card (PickerFlow + Net.SelectHero; the server still decides). Never wired outside Studio.
function CharacterSelect.devPlay()
	if devPlay then
		devPlay()
	end
end

local player = Players.LocalPlayer
local STAGE = CFrame.new(0, 600, 0) -- far above the map so nothing else is in shot

local function previewRig(hero: Types.Hero): Model?
	local template = ReplicatedStorage:FindFirstChild("HeroPreviewRig")
	if not template or not template:IsA("Model") then
		return nil
	end
	local rig = template:Clone()
	HeroLook.apply(rig, hero)
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	return rig
end

type Card = { button: TextButton, lock: TextLabel, mark: GuiObject, name: TextLabel, blurb: TextLabel, glow: Color3 }

local SURGE_HEX = Palette.hex(Palette.surgeText)
local GOLD_HEX = Palette.hex(Palette.gold)

function CharacterSelect.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StarshardSelect"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.Enabled = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	-- codex/ui-overhaul-r1: a dark header band (title + hint) and a scrim behind the cards so text reads over the
	-- 3D stage; flat slate cards with role, a one-line role blurb and difficulty; a clear SELECTED line over PLAY.
	local header = Theme.frame({
		Name = "Header",
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.colors.ink,
		Size = UDim2.new(1, 0, 0, 100),
		ZIndex = 0,
	}, gui)
	local headerFade = Instance.new("UIGradient")
	headerFade.Rotation = 90
	headerFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.7, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	headerFade.Parent = header
	local title = Theme.text({
		Size = UDim2.new(1, 0, 0, 60),
		Position = UDim2.fromOffset(0, 10),
		Text = "CHOOSE YOUR HERO",
		TextSize = 48,
		Font = Theme.fonts.display,
	}, gui)
	title.TextScaled = true
	local titleSize = Instance.new("UITextSizeConstraint")
	titleSize.MaxTextSize = 48
	titleSize.Parent = title
	Theme.textStroke(title, Theme.colors.ink, 1.5)
	local hint = Theme.text({
		Size = UDim2.new(1, 0, 0, 24),
		Position = UDim2.fromOffset(0, 68),
		Text = PickerFlow.HINT,
		TextSize = 18,
		TextColor3 = Theme.colors.textDim,
		TextScaled = true,
		Font = Theme.fonts.body,
	}, gui)
	local hintSize = Instance.new("UITextSizeConstraint")
	hintSize.MaxTextSize = 18
	hintSize.MinTextSize = 11
	hintSize.Parent = hint
	local flow = PickerFlow.new()

	-- Cards on the left, on a soft dark scrim.
	-- R178 review (Phone HUD Audit): the cards start below the hint (y 68..92), not across it.
	-- codex/ui-polish: a scrolling list so every hero is reachable on a 360 px-tall phone.
	local scrim = Theme.frame({
		Name = "CardScrim",
		BackgroundTransparency = Theme.alpha.scrim,
		BackgroundColor3 = Theme.colors.ink,
	}, gui)
	Theme.corner(scrim, Theme.radius.xl)
	local list = Instance.new("ScrollingFrame")
	list.Name = "Cards"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = Theme.colors.textDim
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Size = UDim2.new(0, 318, 1, -116)
	list.Position = UDim2.fromOffset(16, 96)
	list.Parent = gui
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(HudLayout.CARD.x, HudLayout.CARD.y)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list

	-- Details on the right (portrait: along the bottom).
	local details = Theme.panel({
		Size = UDim2.fromOffset(330, 420),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.55, 0),
	}, gui)
	Theme.padding(details, 12)
	local detailAccent = Theme.accentBar(details, Theme.colors.gold, 3)
	detailAccent.Position = UDim2.fromOffset(0, -6)
	local heroTitle = Theme.text({
		Size = UDim2.new(1, 0, 0, 32),
		TextSize = 30,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Theme.fonts.display,
	}, details)
	local heroTitleSize = Instance.new("UITextSizeConstraint")
	heroTitleSize.MaxTextSize = 30
	heroTitleSize.Parent = heroTitle
	local pillRow = Theme.frame({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 36) }, details)
	local rolePill = Theme.chip({ Size = UDim2.fromOffset(110, 22), TextSize = 13 }, pillRow, Theme.colors.accent)
	local difficulty = Theme.text({
		Size = UDim2.new(1, -118, 1, 0),
		Position = UDim2.fromOffset(118, 0),
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.colors.gold,
		Font = Theme.fonts.ui,
	}, pillRow)
	local blurb = Theme.text({
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 62),
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, details)
	-- codex/release-fixes-r1 (5.1): when the blurb is shortened (HudLayout.pickerBlurb tooltip), hover or tap it
	-- for the full line.
	local blurbTip = Theme.text({
		Name = "BlurbTip",
		Size = UDim2.new(1, 0, 0, 40),
		Position = UDim2.fromOffset(0, 80),
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 0.05,
		BackgroundColor3 = Theme.colors.ink,
		Visible = false,
		ZIndex = 20,
	}, details)
	local blurbHasTip = false
	blurb.Active = true
	blurb.MouseEnter:Connect(function()
		blurbTip.Visible = blurbHasTip
	end)
	blurb.MouseLeave:Connect(function()
		blurbTip.Visible = false
	end)
	blurb.InputBegan:Connect(function(input)
		if blurbHasTip and input.UserInputType == Enum.UserInputType.Touch then
			blurbTip.Visible = true
			task.delay(3, function()
				blurbTip.Visible = false
			end)
		end
	end)
	local tagline = Theme.text({
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 80),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = Theme.colors.text, -- R307: was textDim, measured 4.20:1 as drawn
	}, details)
	local statsFrame = Theme.frame({ Size = UDim2.new(1, 0, 0, 54), Position = UDim2.fromOffset(0, 102) }, details)
	local moves = Theme.text({
		Size = UDim2.new(1, 0, 1, -246),
		Position = UDim2.fromOffset(0, 162),
		TextSize = 15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		RichText = true,
	}, details)
	local confirm = Theme.text({
		Name = "PickerConfirm",
		Size = UDim2.new(1, 0, 0, 22),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -56),
		TextSize = 15,
		TextScaled = true,
		Font = Theme.fonts.ui,
		TextColor3 = Theme.colors.goldText, -- R307: was gold, measured 4.23:1 as drawn
	}, details)
	local confirmSize = Instance.new("UITextSizeConstraint")
	confirmSize.MaxTextSize = 15
	confirmSize.MinTextSize = 11
	confirmSize.Parent = confirm
	local play = Theme.button({
		Name = "PickerPlay", -- stable Names for the Studio MCP smoke suite (R214)
		Size = UDim2.new(1, 0, 0, 52),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Text = "PLAY",
		TextSize = 26,
		Font = Theme.fonts.display,
	}, details, "gold")
	local close = Theme.button({
		Name = "PickerBack",
		Size = UDim2.fromOffset(110, 46), -- codex/ui-polish: >= 46 px (44 px after the 0.96 menu pop)
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Text = "‹  BACK",
	}, gui, "ghost")
	local setDetailsOpen = Polish.menu(details)

	-- Segmented stat bars (display only; Shared/Logic/HeroCard).
	type StatRow = { label: TextLabel, segments: { Frame } }
	-- r309-polish: rows are re-laid out by applyLayout (HudLayout.pickerDetail tightens them on short phones).
	local function layoutRows(rows: { StatRow }, rowHeight: number, textSize: number)
		local LABEL_W = if textSize >= 12 then 66 else 48
		for index, row in rows do
			local y = (index - 1) * rowHeight
			row.label.Size = UDim2.fromOffset(LABEL_W - 2, rowHeight)
			row.label.Position = UDim2.fromOffset(0, y)
			row.label.TextSize = textSize
			for segment, bit in row.segments do
				-- Five equal segments across (width - 66 px): each is 0.2 scale minus a fifth of the label.
				bit.Size = UDim2.new(0.2, -LABEL_W / HeroCard.SEGMENTS - 3, 0, math.max(4, rowHeight - 8))
				bit.Position = UDim2.new(
					(segment - 1) * 0.2,
					LABEL_W - (segment - 1) * LABEL_W / HeroCard.SEGMENTS,
					0,
					y + rowHeight / 2
				)
			end
		end
	end
	local function statRows(parent: Instance, rowHeight: number, textSize: number): { StatRow }
		local rows: { StatRow } = {}
		for _, labelText in HeroCard.STATS do
			local label = Theme.text({
				Text = labelText,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Theme.colors.textDim,
			}, parent)
			local segments: { Frame } = {}
			for _ = 1, HeroCard.SEGMENTS do
				local bit = Theme.frame({
					AnchorPoint = Vector2.new(0, 0.5),
					BackgroundTransparency = 0,
					BackgroundColor3 = Theme.colors.ink,
				}, parent)
				Theme.corner(bit, 2)
				table.insert(segments, bit)
			end
			table.insert(rows, { label = label, segments = segments })
		end
		layoutRows(rows, rowHeight, textSize)
		return rows
	end
	local function fillRows(rows: { StatRow }, card: HeroCard.Card, color: Color3)
		for index, row in rows do
			local value = card.stats[index].value
			for segment, bit in row.segments do
				bit.BackgroundColor3 = if segment <= value then color else Theme.colors.ink
			end
		end
	end
	local detailStats = statRows(statsFrame, 18, 13)
	-- r309-polish-2: the tight layout's single stat line (HeroCard.statLine), shown instead of the bars.
	local statLine = Theme.text({
		Name = "PickerStatLine",
		Size = UDim2.fromScale(1, 1),
		TextSize = 13,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.colors.textDim,
		Font = Theme.fonts.ui,
		Visible = false,
	}, statsFrame)
	local statLineSize = Instance.new("UITextSizeConstraint")
	statLineSize.MaxTextSize = 13
	statLineSize.MinTextSize = 12
	statLineSize.Parent = statLine
	local heroCards: { [string]: HeroCard.Card } = {}
	for _, card in HeroCard.build(HeroRegistry.order) do
		heroCards[card.id] = card
	end

	local selected: Types.Hero = HeroRegistry.byId[HeroRegistry.defaultId]
	local pedestal: Auras.Handle? = nil
	local cards: { [string]: Card } = {}
	-- R205: the picker no longer saves and restores CameraType (that parked the camera: see CameraFollowLogic).
	local staged = false

	local function owns(id: string): boolean
		local profile = State.profile:get()
		if not profile then
			return table.find(HeroRegistry.starterIds, id) ~= nil
		end
		return table.find(profile.Owned, id) ~= nil
	end

	local relayout: () -> () = function() end
	local function refreshDetails()
		local hero = selected
		local glow = HeroLook.paletteColor(hero, "glow")
		local tint = glow:Lerp(Color3.new(1, 1, 1), 0.45)
		heroTitle.Text = string.upper(hero.name)
		heroTitle.TextColor3 = tint
		detailAccent.BackgroundColor3 = glow
		local info = heroCards[hero.id]
		rolePill.Text = info.rolePill
		difficulty.Text = HeroCard.stars(info.difficulty)
		blurb.Text = HeroCard.roleBlurb(info.role)
		tagline.Text = `"{info.tagline}"`
		fillRows(detailStats, info, glow)
		statLine.Text = HeroCard.statLine(info)
		relayout() -- 5.1: the blurb's fit (size / wrap / tooltip) depends on this hero's text
		local lines = {}
		for index, move in hero.skills do
			table.insert(
				lines,
				`<font color="{GOLD_HEX}"><b>{index}</b></font>   {HeroCard.safeGlyph(move.glyph, move.name)}  {move.name}`
			)
		end
		table.insert(lines, `<font color="{SURGE_HEX}"><b>G</b>   SURGE  {hero.surge.name}</font>`)
		moves.Text = table.concat(lines, "\n")
		local equipped = State.profile:get()
		local isEquipped = equipped ~= nil and equipped.Equipped == hero.id
		local owned = owns(hero.id)
		local pending = flow.pending == hero.id
		play.Text = HeroCard.action(owned, isEquipped, pending)
		Theme.buttonStyle(play, if owned then "gold" else "ghost")
		local name = string.upper(hero.name)
		confirm.Text = if not owned
			then "🔒  LOCKED: unlock with Shards"
			elseif pending then `JOINING AS {name}…`
			elseif isEquipped then `NOW PLAYING: {name}`
			else `SELECTED: {name}`
		confirm.TextColor3 = if owned then Theme.colors.goldText else Theme.colors.text
		for id, card in cards do
			local chosen = id == hero.id
			local stroke = card.button:FindFirstChildOfClass("UIStroke")
			if stroke then
				-- r2: the chosen tile gets a thick gold frame (battlegrounds-style select), the rest a thin hero rim
				stroke.Thickness = if chosen then 3 else 1
				stroke.Color = if chosen then Theme.colors.gold else card.glow:Lerp(Theme.colors.line, 0.5)
			end
			local gradient = card.button:FindFirstChildOfClass("UIGradient")
			if gradient then
				-- graphics-r1: the card's colour is all in its gradient (its text is in child labels), so the fill
				-- stays white; buttonStyle now puts the style colour in BackgroundColor3, which would double-darken.
				card.button.BackgroundColor3 = Color3.new(1, 1, 1)
				local top = card.glow:Lerp(Theme.colors.panel, if chosen then 0.35 else 0.6)
				gradient.Color = ColorSequence.new(top, Theme.colors.ink)
			end
			card.mark.Visible = chosen
		end
	end

	local function showcase()
		if pedestal then
			pedestal.destroy()
		end
		local motion = MotionPolicy.pedestal(VfxBudget.motionPrefs())
		pedestal = Auras.pedestal(STAGE, Auras.styled(selected, State.shop:get().aura), motion)
		local current = pedestal
		if current then
			current.setModel(previewRig(selected))
		end
	end

	local function choose(hero: Types.Hero)
		if flow.pending ~= nil then
			return -- R178: the shown hero stays the one being joined until the server answers
		end
		selected = hero
		refreshDetails()
		if gui.Enabled then
			showcase()
		end
	end

	local names = {}
	for _, hero in HeroRegistry.order do
		table.insert(names, heroCards[hero.id].name)
	end
	local monograms = HeroCard.monograms(names)
	for index, hero in HeroRegistry.order do
		local info = heroCards[hero.id]
		local glow = HeroLook.paletteColor(hero, "glow")
		local button = Theme.button(
			{ Name = "HeroCard_" .. hero.id, Text = "", LayoutOrder = index, AutoButtonColor = false },
			list,
			"ghost"
		)
		-- codex/ui-overhaul-r2: a portrait tile like a battlegrounds roster: the hero's initials big on its own
		-- colour, the name on a band along the bottom, a gold SELECTED tab when chosen. Our art only (no images).
		local mono = Theme.text({
			Name = "Monogram",
			Size = UDim2.new(1, 0, 1, -44),
			Position = UDim2.fromOffset(0, 6),
			Text = monograms[info.name] or HeroCard.monogram(info.name),
			TextSize = 54,
			TextScaled = true,
			Font = Theme.fonts.display,
			TextColor3 = glow:Lerp(Color3.new(1, 1, 1), 0.7),
		}, button)
		local monoSize = Instance.new("UITextSizeConstraint")
		monoSize.MaxTextSize = 54
		monoSize.Parent = mono
		Theme.textStroke(mono, Theme.colors.ink, 2)
		local band = Theme.frame({
			Name = "NameBand",
			Size = UDim2.new(1, 0, 0, 38),
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			BackgroundTransparency = 0.15,
			BackgroundColor3 = Theme.colors.ink,
		}, button)
		Theme.corner(band, Theme.radius.md)
		local name = Theme.text({
			Size = UDim2.new(1, -8, 0, 20),
			Position = UDim2.fromOffset(4, 2),
			Text = string.upper(info.name),
			TextSize = 16,
			TextScaled = true,
			Font = Theme.fonts.display,
		}, band)
		local nameSize = Instance.new("UITextSizeConstraint")
		nameSize.MaxTextSize = 16
		nameSize.MinTextSize = 11
		nameSize.Parent = name
		name.TextColor3 = glow:Lerp(Color3.new(1, 1, 1), UiTheme.cardNameLift) -- R307: was 0.55 (4.44:1)
		local blurbText = Theme.text({
			Size = UDim2.new(1, -8, 0, 14),
			Position = UDim2.fromOffset(4, 22),
			Text = `{info.rolePill}  {HeroCard.stars(info.difficulty)}`,
			TextSize = 11,
			TextScaled = true,
			TextColor3 = Theme.colors.textDim,
			Font = Theme.fonts.body,
		}, band)
		local blurbSize = Instance.new("UITextSizeConstraint")
		blurbSize.MaxTextSize = 12
		blurbSize.MinTextSize = 9
		blurbSize.Parent = blurbText
		local mark = Theme.chip({
			Name = "Selected",
			Size = UDim2.fromOffset(66, 16),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, -2),
			Text = "SELECTED",
			TextSize = 10,
			Visible = false,
			ZIndex = 4,
		}, button, Theme.colors.gold)
		local lock = Theme.chip({
			Size = UDim2.fromOffset(30, 22),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6),
			Text = "🔒",
			TextSize = 12,
			Visible = false,
			ZIndex = 5,
		}, button, Theme.colors.textDim)
		local card: Card = { button = button, lock = lock, mark = mark, name = name, blurb = blurbText, glow = glow }
		cards[hero.id] = card
		button.Activated:Connect(function()
			choose(hero)
		end)
	end

	-- Layout for the current safe-area size (HudLayout.picker).
	local function place(object: GuiObject, r: HudLayout.Rect)
		object.AnchorPoint = Vector2.zero
		object.Position = UDim2.fromOffset(r.x, r.y)
		object.Size = UDim2.fromOffset(r.w, r.h)
	end
	local function applyLayout()
		local size = gui.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			return
		end
		local plan = HudLayout.picker(size.X, size.Y, #HeroRegistry.order)
		place(title, plan.title)
		titleSize.MaxTextSize = plan.titleSize
		place(hint, plan.hint)
		place(close, plan.back)
		place(list, plan.list)
		place(scrim, {
			x = plan.list.x - 6,
			y = plan.list.y - 6,
			w = plan.list.w + 12,
			h = math.min(plan.list.h, HudLayout.canvasHeight(#HeroRegistry.order, plan.columns, plan.cell.y)) + 12,
		})
		header.Size = UDim2.new(1, 0, 0, plan.hint.y + plan.hint.h + 24)
		grid.CellSize = UDim2.fromOffset(plan.cell.x, plan.cell.y)
		place(details, plan.details)
		-- r309-polish: the whole details stack comes from HudLayout.pickerDetail, so on short phones NOW PLAYING
		-- and PLAY never sit on the POWER / SPEED / RANGE bars (R309 at 667x375 and 706x339).
		-- codex/release-fixes-r1 (5.1): the stack for the selected hero's blurb (wrapped, shrunk or shortened).
		local blurbText = HeroCard.roleBlurb(heroCards[selected.id].role)
		local d = HudLayout.pickerDetailFor(plan.details.w - 24, plan.details.h - 24, blurbText)
		place(heroTitle, d.title)
		heroTitleSize.MaxTextSize = d.titleSize
		place(pillRow, d.pill)
		rolePill.Size = UDim2.fromOffset(110, d.pill.h)
		blurb.Visible = d.blurb ~= nil
		blurbTip.Visible = false
		blurbHasTip = false
		if d.blurb then
			place(blurb, d.blurb)
			local fit = d.blurbFit
			if fit then
				blurb.Text = fit.text
				blurb.TextSize = fit.textSize
				blurb.TextWrapped = fit.wrapped
				blurb.TextYAlignment = Enum.TextYAlignment.Top
				blurbHasTip = fit.tooltip
				blurbTip.Text = blurbText
				local tipLines = HudLayout.blurbLines(blurbText, d.blurb.w - 8, 13)
				blurbTip.Position = UDim2.fromOffset(d.blurb.x, d.blurb.y + d.blurb.h + 2)
				blurbTip.Size = UDim2.fromOffset(d.blurb.w, tipLines * 16 + 6)
			end
		end
		tagline.Visible = d.tagline ~= nil
		if d.tagline then
			place(tagline, d.tagline)
		end
		place(statsFrame, d.stats)
		local asLine = d.statLine == true
		statLine.Visible = asLine
		for _, row in detailStats do
			row.label.Visible = not asLine
			for _, bit in row.segments do
				bit.Visible = not asLine
			end
		end
		if not asLine then
			layoutRows(detailStats, d.statRow, d.statText)
		end
		-- tight: the pill sits alone at the right end of the name line (no room for the difficulty stars there)
		difficulty.Visible = d.tight ~= true
		moves.Visible = d.moves ~= nil
		if d.moves then
			place(moves, d.moves)
		end
		place(confirm, d.confirm)
		place(play, d.play)
	end
	relayout = applyLayout
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
	applyLayout()

	local function onPlay()
		local result, requestId = PickerFlow.requestPlay(flow, selected.id, owns(selected.id), os.clock())
		if result == "locked" then
			State.notice:fire("Earn Shards to unlock this hero!")
			return
		elseif result == "pending" or requestId == nil then
			return
		end
		Net.SelectHero.Fire({ Hero = selected.id, RequestId = requestId })
		refreshDetails()
		-- The picker stays open until the server answers (Net.HeroSelected below).
		task.delay(PickerFlow.PendingTimeout + 0.1, function()
			if PickerFlow.expire(flow, requestId, os.clock()) then
				refreshDetails()
				State.notice:fire(PickerFlow.TIMEOUT_NOTICE)
			end
		end)
	end
	play.Activated:Connect(onPlay)
	devPlay = onPlay
	Net.HeroSelected.On(function(data)
		local action = PickerFlow.onResult(flow, data.RequestId, data.Hero, data.Ok)
		State.pickerConfirmed:set(flow.confirmed ~= nil)
		hint.Visible = PickerFlow.hintVisible(flow)
		refreshDetails()
		if action == "close" then
			State.selectOpen:set(false)
			if data.Ok then
				State.heroConfirmed:fire(data.Hero) -- graphics-r1 item 8: UI/HeroIntro
			end
		end
	end)
	State.attackBlocked:connect(function()
		local action = PickerFlow.attackBlocked(flow, State.fighter:get() ~= nil, os.clock())
		if action == "picker" then
			if not hint.Visible then
				return -- R178 review nit: no pulse on a hidden hint (onboarding already confirmed)
			end
			hint.TextColor3 = Theme.colors.gold
			if MotionPolicy.still(VfxBudget.motionPrefs()) then
				task.delay(0.6, function()
					hint.TextColor3 = Theme.colors.textDim
				end)
			else
				TweenService:Create(hint, TweenInfo.new(0.6), { TextColor3 = Theme.colors.textDim }):Play()
			end
		elseif action == "notice" then
			State.notice:fire(PickerFlow.HINT)
		end
	end)
	close.Activated:Connect(function()
		State.selectOpen:set(false)
	end)

	State.profile:observe(function(profile)
		for id, card in cards do
			local owned = owns(id)
			card.lock.Visible = not owned
			card.name.TextTransparency = if owned then 0 else 0.35
			card.blurb.TextTransparency = if owned then 0 else 0.35
			local monogram = card.button:FindFirstChild("Monogram")
			if monogram and monogram:IsA("TextLabel") then
				monogram.TextTransparency = if owned then 0 else 0.5
			end
		end
		if profile and not gui.Enabled and flow.pending == nil then
			local equipped = HeroRegistry.get(profile.Equipped)
			if equipped then
				selected = equipped
			end
		end
		refreshDetails()
	end)

	-- R178 review fix (inherited from master): the open zoom is retained so a close (or a reopen) cancels it;
	-- otherwise a close inside its 0.5 s would write BaseFov and then be overwritten by the still-running tween.
	local fovTween: Tween? = nil
	local function cancelFov()
		local tween = fovTween
		fovTween = nil
		if tween then
			tween:Cancel()
		end
	end
	State.selectOpen:observe(function(open)
		PickerFlow.setOpen(flow, open) -- closing ends the picker session (a pending PLAY can't close a reopen)
		hint.Visible = PickerFlow.hintVisible(flow)
		gui.Enabled = open
		if open then
			applyLayout()
		end
		setDetailsOpen(open)
		refreshDetails()
		cancelFov()
		local camera = workspace.CurrentCamera
		if open then
			showcase()
			-- Scriptable via the one camera owner; the subject keeps tracking the newest Humanoid. R206: the owner
			-- calls this again on a replaced CurrentCamera (replaced = true: snap, no tween on a fresh camera).
			CameraFollow.hold("picker", function(held: Camera, replaced: boolean)
				staged = true
				cancelFov()
				local goal = STAGE * CFrame.new(-3.2, 4.2, -12)
				held.CFrame = CFrame.lookAt(goal.Position, (STAGE * CFrame.new(-1.6, 3.3, 0)).Position)
				-- Picker zoom (restored to Config.Camera.BaseFov on close). The snap runs inside the owner's frame
				-- callback, so it also applies to a replaced camera (which always snaps). R-review: Camera Motion 0
				-- snaps too (MotionPolicy.pickerZoom uses the combined still() policy, not Reduced Motion alone).
				if MotionPolicy.pickerZoom(VfxBudget.motionPrefs(), replaced) == "snap" then
					held.FieldOfView = 50
					return
				end
				local tween = TweenService:Create(held, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { FieldOfView = 50 })
				fovTween = tween
				tween:Play()
			end)
		else
			if pedestal then
				pedestal.destroy()
				pedestal = nil
			end
			-- R205: always back to Custom on the CURRENT Humanoid (a PLAY or a respawn replaced the character).
			CameraFollow.release("picker")
			if camera and staged then
				camera.FieldOfView = Config.Camera.BaseFov
			end
			staged = false
		end
	end)

	-- R-review finding 2: a setting changed while the picker is open (Reduced Motion, Camera Motion, tier or Reduced
	-- Effects). Rebuild the pedestal with the new motion (showcase() destroys the old one first: no duplicates), and
	-- finish a running zoom at 50 when the zoom should now snap. Only while the picker still holds the camera.
	VfxBudget.onMotionChanged(function()
		if not State.selectOpen:get() then
			return
		end
		if pedestal then
			showcase()
		end
		local tween = fovTween
		if tween and MotionPolicy.pickerZoom(VfxBudget.motionPrefs(), false) == "snap" then
			cancelFov()
			-- the camera the picker's own hold zoomed (tween.Instance), never whichever camera is current now
			local held = tween.Instance
			if staged and held:IsA("Camera") then
				held.FieldOfView = 50
			end
		end
	end)
end

return CharacterSelect
