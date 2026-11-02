--!strict
-- Character select: a world-space showcase stage (Auras.pedestal with the chosen hero bobbing and turning,
-- framed by a scripted camera) plus a flat card for every hero. PLAY asks the server to switch; the server checks
-- ownership.
-- codex/ui-polish (TikTok triage, UI Polish Spec, Claude R192): cards are flat on every tier (colour swatch, name,
-- role pill, POWER / SPEED / RANGE segment bars from Shared/Logic/HeroCard; no rarity, ever) in a scrolling list,
-- so the world stage is the one live preview (no per-card ViewportFrames, rigs or spin loop). The stage holds
-- still on Low and under Reduced Motion (MotionPolicy.pedestal). Layout from Shared/Logic/HudLayout.picker inside
-- the safe area; BACK and PLAY are >= 46 px; the details panel pops open with UI/Polish.menu.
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
local Net = require(script.Parent.Parent.Net)
local PickerFlow = require(ReplicatedStorage.Shared.Logic.PickerFlow)
local Polish = require(script.Parent.Polish)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Theme)
local Types = require(ReplicatedStorage.Shared.Data.Types)
local VfxBudget = require(script.Parent.Parent.Vfx.VfxBudget)

local CharacterSelect = {}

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

type Card = { button: TextButton, lock: TextLabel }

local SURGE_HEX = Palette.hex(Palette.surgeText)

function CharacterSelect.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StarshardSelect"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.Enabled = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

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
	Theme.textStroke(title, Theme.colors.panel, 3)
	local hint = Theme.text({
		Size = UDim2.new(1, 0, 0, 24),
		Position = UDim2.fromOffset(0, 68),
		Text = PickerFlow.HINT,
		TextSize = 18,
		TextColor3 = Theme.colors.text,
		TextScaled = true,
	}, gui)
	Theme.textStroke(hint, Theme.colors.panel, 2)
	local flow = PickerFlow.new()

	-- Cards on the left.
	-- R178 review (Phone HUD Audit): the cards start below the hint (y 68..92), not across it.
	-- codex/ui-polish: a scrolling list so every hero is reachable on a 360 px-tall phone.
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
	local heroTitle = Theme.text({
		Size = UDim2.new(1, 0, 0, 36),
		TextSize = 32,
		TextScaled = true,
		Font = Theme.fonts.display,
	}, details)
	local pillRow = Theme.frame({ Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 38) }, details)
	local rolePill = Theme.chip({ Size = UDim2.fromOffset(120, 24), TextSize = 14 }, pillRow, Theme.colors.panelLight)
	local difficulty = Theme.text({
		Size = UDim2.new(1, -128, 1, 0),
		Position = UDim2.fromOffset(128, 0),
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.colors.gold,
	}, pillRow)
	local tagline = Theme.text({
		Size = UDim2.new(1, 0, 0, 38),
		Position = UDim2.fromOffset(0, 64),
		TextSize = 15,
		TextWrapped = true,
		TextColor3 = Theme.colors.textDim,
	}, details)
	local statsFrame = Theme.frame({ Size = UDim2.new(1, 0, 0, 54), Position = UDim2.fromOffset(0, 104) }, details)
	local moves = Theme.text({
		Size = UDim2.new(1, 0, 1, -236),
		Position = UDim2.fromOffset(0, 164),
		TextSize = 16,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		RichText = true,
	}, details)
	local play = Theme.button({
		Name = "PickerPlay", -- stable Names for the Studio MCP smoke suite (R214)
		Size = UDim2.new(1, 0, 0, 52),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Text = "PLAY",
		TextSize = 28,
	}, details, "gold")
	local close = Theme.button({
		Name = "PickerBack",
		Size = UDim2.fromOffset(110, 46), -- codex/ui-polish: >= 46 px (44 px after the 0.96 menu pop)
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Text = "BACK",
	}, gui, "ghost")
	local setDetailsOpen = Polish.menu(details)

	-- Segmented stat bars (display only; Shared/Logic/HeroCard).
	type StatRow = { label: TextLabel, segments: { Frame } }
	local function statRows(parent: Instance, rowHeight: number, textSize: number): { StatRow }
		local LABEL_W = if textSize >= 12 then 66 else 48
		local rows: { StatRow } = {}
		for index, labelText in HeroCard.STATS do
			local y = (index - 1) * rowHeight
			local label = Theme.text({
				Size = UDim2.fromOffset(LABEL_W - 2, rowHeight),
				Position = UDim2.fromOffset(0, y),
				Text = labelText,
				TextSize = textSize,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Theme.colors.textDim,
			}, parent)
			local segments: { Frame } = {}
			for segment = 1, HeroCard.SEGMENTS do
				local bit = Theme.frame({
					AnchorPoint = Vector2.new(0, 0.5),
					-- Five equal segments across (width - 66 px): each is 0.2 scale minus a fifth of the label.
					Size = UDim2.new(0.2, -LABEL_W / HeroCard.SEGMENTS - 3, 0, math.max(4, rowHeight - 8)),
					Position = UDim2.new(
						(segment - 1) * 0.2,
						LABEL_W - (segment - 1) * LABEL_W / HeroCard.SEGMENTS,
						0,
						y + rowHeight / 2
					),
					BackgroundTransparency = 0,
					BackgroundColor3 = Theme.colors.panelLight,
				}, parent)
				Theme.corner(bit, 3)
				table.insert(segments, bit)
			end
			table.insert(rows, { label = label, segments = segments })
		end
		return rows
	end
	local function fillRows(rows: { StatRow }, card: HeroCard.Card, color: Color3)
		for index, row in rows do
			local value = card.stats[index].value
			for segment, bit in row.segments do
				bit.BackgroundColor3 = if segment <= value then color else Theme.colors.panelLight
			end
		end
	end
	local detailStats = statRows(statsFrame, 18, 13)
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

	local function refreshDetails()
		local hero = selected
		local glow = HeroLook.paletteColor(hero, "glow")
		heroTitle.Text = string.upper(hero.name)
		heroTitle.TextColor3 = glow:Lerp(Color3.new(1, 1, 1), 0.45)
		local info = heroCards[hero.id]
		rolePill.Text = info.rolePill
		difficulty.Text = HeroCard.stars(info.difficulty)
		tagline.Text = info.tagline
		fillRows(detailStats, info, glow)
		local lines = {}
		for index, move in hero.skills do
			table.insert(lines, `<b>{index}</b>  {move.glyph} {move.name}`)
		end
		table.insert(lines, `<font color="{SURGE_HEX}"><b>SURGE</b>  {hero.surge.name}</font>`)
		moves.Text = table.concat(lines, "\n")
		local equipped = State.profile:get()
		local isEquipped = equipped ~= nil and equipped.Equipped == hero.id
		play.Text = HeroCard.action(owns(hero.id), isEquipped, flow.pending == hero.id)
		Theme.buttonStyle(play, if owns(hero.id) then "gold" else "ghost")
		for id, card in cards do
			local stroke = card.button:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Thickness = if id == hero.id then 3 else 1.5
				stroke.Color = if id == hero.id then Theme.colors.gold else Theme.colors.stroke
			end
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

	for index, hero in HeroRegistry.order do
		local info = heroCards[hero.id]
		local glow = HeroLook.paletteColor(hero, "glow")
		local button = Theme.button(
			{ Name = "HeroCard_" .. hero.id, Text = "", LayoutOrder = index, AutoButtonColor = false },
			list,
			"ghost"
		)
		local swatch = Theme.frame({
			Size = UDim2.fromOffset(6, 0),
			Position = UDim2.fromOffset(6, 8),
			BackgroundTransparency = 0,
			BackgroundColor3 = glow,
		}, button)
		swatch.Size = UDim2.new(0, 6, 1, -16)
		Theme.corner(swatch, 3)
		local name = Theme.text({
			Size = UDim2.new(1, -24, 0, 24),
			Position = UDim2.fromOffset(18, 6),
			Text = info.name,
			TextSize = 18,
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Theme.fonts.display,
		}, button)
		local nameSize = Instance.new("UITextSizeConstraint")
		nameSize.MaxTextSize = 18
		nameSize.Parent = name
		name.TextColor3 = glow:Lerp(Color3.new(1, 1, 1), 0.5)
		Theme.chip({
			Size = UDim2.fromOffset(84, 18),
			Position = UDim2.fromOffset(18, 32),
			Text = info.rolePill,
			TextSize = 11,
		}, button, Theme.colors.panel)
		local stats = Theme.frame({ Size = UDim2.new(1, -28, 0, 42), Position = UDim2.fromOffset(18, 56) }, button)
		fillRows(statRows(stats, 14, 10), info, glow)
		local lock = Theme.chip({
			Size = UDim2.fromOffset(28, 22),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6),
			Text = "🔒",
			TextSize = 12,
			Visible = false,
			ZIndex = 5,
		}, button, Theme.colors.panel)
		local card: Card = { button = button, lock = lock }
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
		local plan = HudLayout.picker(size.X, size.Y)
		place(title, plan.title)
		titleSize.MaxTextSize = plan.titleSize
		place(hint, plan.hint)
		place(close, plan.back)
		place(list, plan.list)
		place(details, plan.details)
		moves.Visible = plan.showMoves
		play.Size = UDim2.new(1, 0, 0, plan.play.h)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
	applyLayout()

	play.Activated:Connect(function()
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
	end)
	Net.HeroSelected.On(function(data)
		local action = PickerFlow.onResult(flow, data.RequestId, data.Hero, data.Ok)
		State.pickerConfirmed:set(flow.confirmed ~= nil)
		hint.Visible = PickerFlow.hintVisible(flow)
		refreshDetails()
		if action == "close" then
			State.selectOpen:set(false)
		end
	end)
	State.attackBlocked:connect(function()
		local action = PickerFlow.attackBlocked(flow, State.fighter:get() ~= nil, os.clock())
		if action == "picker" then
			if not hint.Visible then
				return -- R178 review nit: no pulse on a hidden hint (onboarding already confirmed)
			end
			hint.TextColor3 = Theme.colors.gold
			TweenService:Create(hint, TweenInfo.new(0.6), { TextColor3 = Theme.colors.text }):Play()
		elseif action == "notice" then
			State.notice:fire(PickerFlow.HINT)
		end
	end)
	close.Activated:Connect(function()
		State.selectOpen:set(false)
	end)

	State.profile:observe(function(profile)
		for id, card in cards do
			card.lock.Visible = not owns(id)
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
