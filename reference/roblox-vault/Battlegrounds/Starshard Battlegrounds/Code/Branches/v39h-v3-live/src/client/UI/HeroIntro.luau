--!strict
-- graphics-r1 item 8: the hero intro card (rules in Shared/Logic/HeroIntroLogic). After the server confirms a pick
-- (Net.HeroSelected Ok, relayed by CharacterSelect as State.heroConfirmed) and the new character is in, a ~1.5 s
-- card: the hero's name in its own glow colour, its role
-- line, and a slow camera push-in toward the face (CameraFollow.hold "intro"; never FieldOfView, SurgeCamera owns
-- that). Any key, click, tap or gamepad button skips it; taking damage or opening the picker ends it. Reduced
-- Motion: a still card, the camera keeps following; Camera Motion 0 also skips the push; both react live (R287). It never flashes (fades only).
--   HeroIntro.start() / HeroIntro.play(hero) / HeroIntro.stop()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HeroCard = require(ReplicatedStorage.Shared.Logic.HeroCard)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local Logic = require(ReplicatedStorage.Shared.Logic.HeroIntroLogic)
local Types = require(ReplicatedStorage.Shared.Data.Types)
local CameraFollow = require(script.Parent.Parent.Controllers.CameraFollow)
local State = require(script.Parent.Parent.State)
local VfxBudget = require(script.Parent.Parent.Vfx.VfxBudget)
local Theme = require(script.Parent.Theme)

local HeroIntro = {}

local gui: ScreenGui? = nil
local card: Frame? = nil
local nameLabel: TextLabel? = nil
local roleLabel: TextLabel? = nil
local bar: Frame? = nil
local running: RBXScriptConnection? = nil
local skipConn: RBXScriptConnection? = nil
local hurtConn: RBXScriptConnection? = nil
local held = false
local started = false
local active: Logic.Plan? = nil -- the running card's plan (reconciled live on a motion-prefs change)
local home = UDim2.new(0, 24, 0.42, 0)

local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "HeroIntro"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 30
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Enabled = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- Lower-left third, clear of the screen centre and of the phone touch stack (bottom 28%).
	local frame = Theme.frame({
		Name = "Card",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 24, 0.42, 0),
		Size = UDim2.fromOffset(300, 74),
		BackgroundColor3 = Theme.colors.ink,
		BackgroundTransparency = 0.25,
	}, screen)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame
	local accent = Theme.frame({
		Name = "Accent",
		Size = UDim2.new(0, 5, 1, 0),
		BackgroundTransparency = 0,
	}, frame)
	nameLabel = Theme.text({
		Name = "HeroName",
		Position = UDim2.fromOffset(18, 8),
		Size = UDim2.new(1, -26, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 32,
		FontFace = Theme.fonts.display,
		Text = "",
	}, frame)
	Theme.textStroke(nameLabel :: TextLabel, Theme.colors.ink, 2)
	roleLabel = Theme.text({
		Name = "Role",
		Position = UDim2.fromOffset(18, 46),
		Size = UDim2.new(1, -26, 0, 18),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 15,
		FontFace = Theme.fonts.ui,
		TextColor3 = Theme.colors.textDim,
		Text = "",
	}, frame)
	gui, card, bar = screen, frame, accent
end

local function setOpacity(a: number)
	local c = card :: Frame
	c.BackgroundTransparency = 1 - 0.75 * a;
	(bar :: Frame).BackgroundTransparency = 1 - a;
	(nameLabel :: TextLabel).TextTransparency = 1 - a;
	(roleLabel :: TextLabel).TextTransparency = 1 - a
	local stroke = (nameLabel :: TextLabel):FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = 1 - a * 0.6
	end
end

function HeroIntro.stop()
	if running then
		running:Disconnect()
		running = nil
	end
	for _, conn in { skipConn, hurtConn } do
		if conn then
			conn:Disconnect()
		end
	end
	skipConn, hurtConn = nil, nil
	active = nil
	if held then
		held = false
		CameraFollow.release("intro")
	end
	if gui then
		gui.Enabled = false
	end
end

function HeroIntro.playing(): boolean
	return running ~= nil
end

function HeroIntro.play(hero: Types.Hero)
	HeroIntro.stop()
	if not gui then
		build()
	end
	local character = Players.LocalPlayer.Character
	local head = character and character:FindFirstChild("Head")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local plan = Logic.plan(VfxBudget.reducedMotion(), VfxBudget.cameraMotion())
	active = plan
	local glow = HeroLook.paletteColor(hero, "glow");
	(nameLabel :: TextLabel).Text = string.upper(hero.name);
	(nameLabel :: TextLabel).TextColor3 = glow;
	(bar :: Frame).BackgroundColor3 = glow;
	(roleLabel :: TextLabel).Text = HeroCard.roleBlurb(hero.role)
	local c = card :: Frame
	c.Position = home
	setOpacity(if plan.fadeIn > 0 then 0 else 1);
	(gui :: ScreenGui).Enabled = true
	if plan.push and head and head:IsA("BasePart") then
		held = true
		CameraFollow.hold("intro")
	end
	local t0 = os.clock()
	running = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - t0
		if elapsed >= plan.duration then
			HeroIntro.stop()
			return
		end
		plan = active or plan
		setOpacity(Logic.opacity(plan, elapsed))
		if plan.slide then
			local k = Logic.ease(elapsed / 0.3)
			c.Position = home + UDim2.fromOffset(math.floor(-40 * (1 - k)), 0)
		end
		local camera = workspace.CurrentCamera
		if held and camera and head and head:IsA("BasePart") and head.Parent then
			local face = head.CFrame
			local eye = face.Position + face.LookVector * Logic.distance(elapsed) + Vector3.new(0, Logic.LIFT, 0)
			camera.CFrame = CFrame.lookAt(eye, face.Position)
		end
	end)
	skipConn = UserInputService.InputBegan:Connect(function(input)
		if Logic.skips(input.UserInputType.Name) then
			HeroIntro.stop()
		end
	end)
	if humanoid then
		local last = humanoid.Health
		hurtConn = humanoid.HealthChanged:Connect(function(hp)
			if hp < last then
				HeroIntro.stop()
			end
			last = hp
		end)
	end
end

-- The new character for `heroId` (HeroId attribute) within `timeout` seconds, else nil.
local function waitForHero(heroId: string, timeout: number): boolean
	local deadline = os.clock() + timeout
	while os.clock() < deadline do
		local character = Players.LocalPlayer.Character
		if character and character:GetAttribute("HeroId") == heroId and character:FindFirstChild("Head") then
			return true
		end
		task.wait(0.1)
	end
	return false
end

function HeroIntro.start()
	if started then
		return
	end
	started = true
	-- CharacterSelect owns Net.HeroSelected (Blink keeps one listener per event) and fires this on a confirmed pick.
	State.heroConfirmed:connect(function(heroId: string)
		local hero = HeroRegistry.get(heroId)
		if not hero then
			return
		end
		task.spawn(function()
			if waitForHero(hero.id, 5) and not State.selectOpen:get() then
				HeroIntro.play(hero)
			end
		end)
	end)
	-- R287 MUST FIX: a live Reduced Motion / Camera Motion change while the card runs releases the camera hold at once
	-- and (RM) settles the card still and fully shown; the timer, skip and hurt exits are unchanged.
	VfxBudget.onMotionChanged(function()
		local current = active
		if not current then
			return
		end
		local plan = Logic.reconcile(current, VfxBudget.reducedMotion(), VfxBudget.cameraMotion())
		active = plan
		if not plan.push and held then
			held = false
			CameraFollow.release("intro")
		end
		if not plan.slide and card then
			card.Position = home
		end
	end)
	State.selectOpen:observe(function(open)
		if open then
			HeroIntro.stop()
		end
	end)
end

return HeroIntro
