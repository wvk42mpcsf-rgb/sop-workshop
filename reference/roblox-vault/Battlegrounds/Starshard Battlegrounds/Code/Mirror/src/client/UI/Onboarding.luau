--!strict
-- roblox-dev/onboarding (P0-6): the first-time tutorial overlay. Rules, prompts and layout live in
-- Shared/Logic/OnboardingLogic (Lune-tested); this file only draws and listens.
-- After the first spawn with a hero (State.fighter set, picker closed), a card under the toast lane walks the
-- player through Hit x4 -> Dash -> Block -> Skill at the Training Grove's Standing Dummy (a "TRAINING DUMMY"
-- marker floats over it). Steps tick from server-confirmed signals only: State.comboHit (my landed hits) and the
-- synced fighter snapshot (Phase 1 = Blocking, fresh DashSide/DashFrontBack or S1-4/U1-4 cooldowns).
-- On touch a ring sits on the real HUD button (Touch_M1 / Touch_Dash / Touch_Block / Hotbar_Skill1, parented to
-- that button so it follows every layout); keyboard and gamepad get a key chip. SKIP is always there (44 px,
-- gamepad: the View/Back button); a step nobody manages in 15 s moves on by itself; it ends itself after 2 min.
-- Reduced Motion, Camera Motion 0 or Low graphics: a still ring, no pulse; never flashes, never moves the camera.
-- Menus (picker, Shop, Settings) hide it while open.
--   Onboarding.start()           -- once, from Main.client (hook: start("Onboarding", Onboarding))
--   Onboarding.replay()          -- from Settings ("Replay tutorial")
--   Onboarding.onFinished(fn)    -- fn(skipped) once per run (progress-save sends the done flag)
--   Onboarding.replayRow(...)    -- builds the Settings "Replay tutorial" row in Settings' own row style
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local HudLayout = require(ReplicatedStorage.Shared.Logic.HudLayout)
local Logic = require(ReplicatedStorage.Shared.Logic.OnboardingLogic)
local MotionPolicy = require(ReplicatedStorage.Shared.Logic.MotionPolicy)
local State = require(script.Parent.Parent.State)
local VfxBudget = require(script.Parent.Parent.Vfx.VfxBudget)
local Theme = require(script.Parent.Theme)

local Onboarding = {}

local SKIP_ACTION = "SB_OnboardingSkip"
local RING_NAME = "OnboardingRing"
local MARKER_NAME = "OnboardingDummyMarker"

local player = Players.LocalPlayer
local gui: ScreenGui? = nil
local card: Frame? = nil
local titleLabel: TextLabel? = nil
local detailLabel: TextLabel? = nil
local progressLabel: TextLabel? = nil
local keyChip: TextLabel? = nil
-- codex/release-fixes-r1: the pieces the tight card (OnboardingLogic.metrics) re-sizes on short phones.
local skipButton: GuiObject? = nil
local textLimits: { [TextLabel]: UITextSizeConstraint } = {}
local ring: Frame? = nil
local ringStroke: UIStroke? = nil
local marker: BillboardGui? = nil
local run: Logic.State? = nil
local phase: "idle" | "intro" | "steps" | "done" = "idle"
local phaseAt = 0
local lastCooldowns: { [string]: number }? = nil
local started = false
local lastFrame = os.clock()
local finishedListeners: { (boolean) -> () } = {}

local function menusOpen(): boolean
	return State.selectOpen:get() or State.shopOpen:get() or State.settingsOpen:get()
end

local function clearRing()
	if ring then
		ring:Destroy()
		ring, ringStroke = nil, nil
	end
end

local function clearMarker()
	if marker then
		marker:Destroy()
		marker = nil
	end
end

local function findHud(name: string): GuiObject?
	local hud = player:FindFirstChildOfClass("PlayerGui")
	local root = hud and hud:FindFirstChild("StarshardHud")
	local found = root and root:FindFirstChild(name, true)
	if found and found:IsA("GuiObject") and found.Visible then
		return found
	end
	return nil
end

-- The ring is a child of the real button, so it follows the HUD layout, its UIScale and rotation. A clipping
-- parent (the hotbar boxes) gets an inset ring so the stroke stays visible.
local function placeRing(targetName: string?)
	if not targetName then
		clearRing()
		return
	end
	local target = findHud(targetName)
	if not target then
		clearRing()
		return
	end
	if ring and ring.Parent == target then
		return
	end
	clearRing()
	local inset = target.ClipsDescendants
	local frame = Theme.frame({
		Name = RING_NAME,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = if inset then UDim2.new(1, -8, 1, -8) else UDim2.new(1, 14, 1, 14),
		ZIndex = target.ZIndex + 5,
		Active = false,
	}, target)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = if target.Name:match("^Touch_") then UDim.new(0.5, 0) else UDim.new(0, 8)
	corner.Parent = frame
	ringStroke = Theme.stroke(frame, Theme.colors.gold, 3, 0)
	ring = frame
end

local function placeMarker(show: boolean)
	if not show then
		clearMarker()
		return
	end
	local dummies = workspace:FindFirstChild("Dummies")
	local dummy = dummies and dummies:FindFirstChild(Logic.DUMMY)
	if not (dummy and dummy:IsA("Model")) then
		clearMarker() -- not streamed in yet: the card still says what to do
		return
	end
	if marker and marker.Adornee == dummy then
		return
	end
	clearMarker()
	local board = Instance.new("BillboardGui")
	board.Name = MARKER_NAME
	board.Adornee = dummy
	board.AlwaysOnTop = true
	board.Size = UDim2.fromOffset(170, 34)
	board.StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0)
	board.MaxDistance = 400
	board.ResetOnSpawn = false
	local label = Theme.text({
		Size = UDim2.fromScale(1, 1),
		Text = "TRAINING DUMMY",
		TextSize = 18,
		Font = Theme.fonts.heading,
		TextColor3 = Theme.colors.gold,
	}, board)
	label.Name = "Label"
	board.Parent = player:FindFirstChildOfClass("PlayerGui")
	marker = board
end

local function layout()
	local screen, frame = gui, card
	if not (screen and frame) then
		return
	end
	local size = screen.AbsoluteSize
	local touch = State.device:get() == "Touch"
	local hud = HudLayout.hud(size.X, size.Y, touch, Config.Ui.MinTouch)
	local r = Logic.card(size.X, size.Y, hud)
	frame.Position = UDim2.fromOffset(r.x, r.y)
	frame.Size = UDim2.fromOffset(r.w, r.h)
	-- 1.7: the tight card (66 px, 16 / 12 px text, 44 px SKIP) on short phones instead of the full-width fallback.
	local m = Logic.metrics(r.tight)
	local pad = m.skip.inset
	local besideSkip = -(m.skip.w + 2 * pad + 12)
	local skipB, title, chip, progress, detail = skipButton, titleLabel, keyChip, progressLabel, detailLabel
	if skipB then
		skipB.Position = UDim2.new(1, -pad, 0, pad)
		skipB.Size = UDim2.fromOffset(m.skip.w, m.skip.h)
	end
	if title then
		title.Position = UDim2.fromOffset(12, m.rows.title)
		title.Size = UDim2.new(1, besideSkip - 44, 0, m.titleH)
	end
	if chip then
		chip.Position = UDim2.new(1, -(m.skip.w + 2 * pad), 0, m.rows.title + 1)
		chip.Size = UDim2.fromOffset(40, m.titleH)
	end
	if progress then
		progress.Position = UDim2.fromOffset(12, m.rows.progress)
		progress.Size = UDim2.new(1, besideSkip, 0, m.progressH)
		progress.TextSize = m.text.progress
	end
	if detail then
		detail.Position = UDim2.fromOffset(12, m.rows.detail)
		detail.Size = UDim2.new(1, -24, 0, m.rows.detailH)
	end
	for label, limit in textLimits do
		limit.MinTextSize = m.text.min
		limit.MaxTextSize = if label == title then m.text.title else m.text.detail
	end
end

local function render()
	local frame, title, detail, progress, chip = card, titleLabel, detailLabel, progressLabel, keyChip
	if not (frame and title and detail and progress and chip and gui) then
		return
	end
	local s = run
	local showing = phase ~= "idle" and not menusOpen()
	gui.Enabled = showing
	if phase == "idle" or s == nil then
		clearRing()
		clearMarker()
		return
	end
	local device = State.device:get()
	local step = Logic.current(s)
	if phase == "intro" then
		title.Text, detail.Text, progress.Text = Logic.INTRO.title, Logic.INTRO.detail, ""
		chip.Visible = false
		clearRing()
		placeMarker(showing)
	elseif phase == "done" or step == nil then
		title.Text, detail.Text, progress.Text = Logic.DONE.title, Logic.DONE.detail, ""
		chip.Visible = false
		clearRing()
		clearMarker()
	else
		local prompt = Logic.prompt(device, step :: Logic.StepId)
		title.Text = prompt.title
		detail.Text = prompt.detail
		progress.Text = Logic.progressText(s, device)
		chip.Visible = prompt.key ~= nil
		chip.Text = prompt.key or ""
		placeRing(if showing then prompt.target else nil)
		placeMarker(showing and step == "Hit")
	end
end

local function finish(skipped: boolean)
	player:SetAttribute(Logic.SESSION_ATTRIBUTE, true)
	ContextActionService:UnbindAction(SKIP_ACTION)
	for _, fn in finishedListeners do
		task.spawn(fn, skipped)
	end
end

local function stop()
	phase = "idle"
	run = nil
	ContextActionService:UnbindAction(SKIP_ACTION)
	render()
end

local function skip()
	local s = run
	if not s or phase == "idle" then
		return
	end
	local wasDone = phase == "done"
	Logic.skip(s, os.clock())
	if not wasDone then
		finish(true)
	end
	stop()
end

local onEvent: (Logic.Event) -> ()
function onEvent(event: Logic.Event)
	local s = run
	if phase ~= "steps" or s == nil or menusOpen() then
		return
	end
	if Logic.event(s, event, os.clock()) or event == "Hit" then
		if s.finished then
			phase, phaseAt = "done", os.clock()
			finish(false)
		end
		render()
		-- Already holding block when the Block step starts: the snapshot may not change again, so check it now.
		local fighter = State.fighter:get()
		if fighter and Logic.current(s) == "Block" and fighter.Phase == 1 then
			onEvent("Block")
		end
	end
end

local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "StarshardOnboarding"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = false
	screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screen.DisplayOrder = 8 -- under Settings (9) and the toasts (11): a menu always covers the card
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Enabled = false
	screen.Parent = player:WaitForChild("PlayerGui")
	gui = screen

	local frame = Theme.panel({ Name = "Card", BackgroundColor3 = Theme.colors.ink }, screen)
	Theme.accentBar(frame, Theme.colors.gold, 3)
	card = frame
	local skipB = Theme.button({
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -Logic.SKIP.inset, 0, Logic.SKIP.inset),
		Size = UDim2.fromOffset(Logic.SKIP.w, Logic.SKIP.h),
		Text = "SKIP",
		TextSize = 16,
	}, frame, "ghost")
	skipB.Activated:Connect(skip)
	skipButton = skipB
	local rows, text, pad = Logic.ROWS, Logic.TEXT, Logic.SKIP.inset
	local function fit(label: TextLabel, max: number)
		label.TextScaled = true -- shrinks a long line on a narrow phone, never under TEXT.min
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = max
		limit.MinTextSize = text.min
		limit.Parent = label
		textLimits[label] = limit
	end
	local besideSkip = -(Logic.SKIP.w + 2 * pad + 12)
	titleLabel = Theme.text({
		Name = "Title",
		Position = UDim2.fromOffset(12, rows.title),
		Size = UDim2.new(1, besideSkip - 44, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Theme.fonts.heading,
	}, frame)
	fit(titleLabel :: TextLabel, text.title)
	keyChip = Theme.chip({
		Name = "Key",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -(Logic.SKIP.w + 2 * pad), 0, rows.title + 1),
		Size = UDim2.fromOffset(40, 26),
		TextSize = 16,
		Visible = false,
	}, frame, Theme.colors.gold)
	progressLabel = Theme.text({
		Name = "Progress",
		Position = UDim2.fromOffset(12, rows.progress),
		Size = UDim2.new(1, besideSkip, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = text.progress,
		TextColor3 = Theme.colors.textDim,
	}, frame)
	detailLabel = Theme.text({
		Name = "Detail",
		Position = UDim2.fromOffset(12, rows.detail),
		Size = UDim2.new(1, -24, 0, rows.detailH),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, frame)
	fit(detailLabel :: TextLabel, text.detail)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
end

local function begin()
	if not gui then
		build()
	end
	run = Logic.new(os.clock())
	phase, phaseAt = "intro", os.clock()
	-- lastCooldowns is kept: a cooldown already running at replay time must not count as a fresh press.
	-- Gamepad: View/Back skips (unbound everywhere else in Controllers/Input).
	ContextActionService:BindAction(SKIP_ACTION, function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			skip()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.ButtonSelect)
	layout()
	render()
end

-- Per frame: intro -> steps after 2.5 s, the "done" card's hold, a stuck step moving on, the cap, the pulse.
local function step()
	local now = os.clock()
	local dt = now - lastFrame
	lastFrame = now
	if phase == "idle" then
		return
	end
	local s = run
	if not s then
		return
	end
	-- Paused while a menu covers the card: no auto-advance, no cap, no intro or done timer behind Settings / Shop.
	if menusOpen() then
		phaseAt += dt
		s.startedAt += dt
		s.stepStartedAt += dt
		return
	end
	if phase == "intro" and now - phaseAt >= 2.5 then
		phase, phaseAt = "steps", now
		s.stepStartedAt = now
		render()
	elseif phase == "done" and now - phaseAt >= Logic.DONE_HOLD then
		stop()
		return
	elseif phase == "steps" then
		local ticked = Logic.tick(s, now)
		if ticked == "capped" then
			finish(true)
			stop()
			return
		elseif ticked == "advanced" then
			if s.finished then
				phase, phaseAt = "done", now
				finish(false)
			end
			render()
		end
	end
	local stroke = ringStroke
	if stroke then
		local animated = Logic.animated(MotionPolicy.still(VfxBudget.motionPrefs()), VfxBudget.tier())
		stroke.Transparency = if animated then 0.45 * Logic.pulse(now - phaseAt) else 0
	end
end

function Onboarding.onFinished(fn: (boolean) -> ())
	table.insert(finishedListeners, fn)
end

function Onboarding.active(): boolean
	return phase ~= "idle"
end

-- Settings "Replay tutorial": closes Settings and starts from step 1 (even if done). Needs a live fighter.
function Onboarding.replay()
	State.settingsOpen:set(false)
	if State.fighter:get() == nil then
		return
	end
	begin()
end

export type ReplayRow = { frame: Frame, label: TextLabel, hint: TextLabel, controls: Frame }

-- The Settings hook (UI/Settings is Codex-owned): one extra row after SettingsModel.ROWS, built in the same style
-- (panelLight row, heading label, dim hint, a 46 px button in a "Controls" group), returned in Settings' RowParts
-- shape so its applyLayout positions it like every other row. Settings counts it in HudLayout.settingsPanel.
function Onboarding.replayRow(scroll: Instance, index: number, rowH: number, target: number): ReplayRow
	local frame = Theme.frame({
		Name = "ReplayTutorial",
		Size = UDim2.new(1, -8, 0, rowH),
		Position = UDim2.fromOffset(0, 8 + (index - 1) * (rowH + 8)),
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.colors.panelLight,
	}, scroll)
	Theme.corner(frame, Theme.radius.md)
	local label = Theme.text({
		Size = UDim2.new(1, -200, 0, 24),
		Position = UDim2.fromOffset(14, 9),
		Text = "Tutorial",
		TextSize = Theme.textSizes.label,
		Font = Theme.fonts.heading,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, frame)
	local hint = Theme.text({
		Size = UDim2.new(1, -200, 0, 20),
		Position = UDim2.fromOffset(14, 34),
		Text = "Practice the basic moves again",
		TextSize = Theme.textSizes.small,
		Font = Theme.fonts.body,
		TextColor3 = Theme.colors.textDim,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, frame)
	local controls = Theme.frame({ Name = "Controls", Size = UDim2.fromOffset(0, target) }, frame)
	local button = Theme.button({
		Name = "Replay",
		Size = UDim2.fromOffset(96, target),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -9, 0.5, 0),
		Text = "REPLAY",
	}, controls, "ghost")
	button.Activated:Connect(Onboarding.replay)
	return { frame = frame, label = label, hint = hint, controls = controls }
end

function Onboarding.start()
	if started then
		return
	end
	started = true
	State.comboHit:connect(function()
		onEvent("Hit")
	end)
	State.fighter:observe(function(fighter)
		if not fighter then
			lastCooldowns = nil
			return
		end
		for _, event in Logic.fighterEvents(lastCooldowns, fighter.Phase, fighter.Cooldowns) do
			onEvent(event :: Logic.Event)
		end
		lastCooldowns = table.clone(fighter.Cooldowns)
	end)
	for _, v in { State.selectOpen, State.shopOpen, State.settingsOpen } :: { State.Value<boolean> } do
		v:observe(function()
			render()
		end)
	end
	State.device:observe(function()
		layout()
		render()
	end)
	RunService.RenderStepped:Connect(step)

	-- First time only: after the first spawn with a hero, once the picker is closed and the hero intro had its
	-- moment. Waits up to Logic.SAVE_WAIT for the save's flag, never longer.
	task.spawn(function()
		while State.fighter:get() == nil or State.selectOpen:get() do
			task.wait(0.5)
		end
		local spawnedAt = os.clock()
		task.wait(2)
		while true do
			local decision = Logic.decide(
				player:GetAttribute(Logic.SAVED_ATTRIBUTE) :: boolean?,
				player:GetAttribute(Logic.SESSION_ATTRIBUTE) :: boolean?,
				player:GetAttribute(Logic.SAVE_STATE_ATTRIBUTE) :: string?,
				os.clock() - spawnedAt
			)
			if decision == "skip" then
				return
			elseif decision == "show" then
				if phase == "idle" then
					begin()
				end
				return
			end
			task.wait(0.5)
		end
	end)
end

return Onboarding
