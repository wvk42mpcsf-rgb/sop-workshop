--!strict
-- Character select: a world-space showcase stage (Auras.pedestal with the chosen hero bobbing and turning,
-- framed by a scripted camera) plus a card for every hero with its own live ViewportFrame preview
-- (rotating rig on a neon ring). PLAY asks the server to switch; the server checks ownership.
-- R177 (picker-hint drop): "Pick a hero to fight" under the heading while the picker is open, and as a notice
-- when someone attacks with no hero. The picker closes only on the server's Net.HeroSelected Ok; a refusal or a
-- timed-out request keeps it open (Shared/Logic/PickerFlow). R178: each PLAY carries a RequestId the server
-- echoes, so only the answer to the request in flight counts; the hint stays until the first confirmed pick.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Auras = require(script.Parent.Parent.Vfx.Auras)
local CameraFollow = require(script.Parent.Parent.Controllers.CameraFollow)
local Config = require(ReplicatedStorage.Shared.Config)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local Net = require(script.Parent.Parent.Net)
local PickerFlow = require(ReplicatedStorage.Shared.Logic.PickerFlow)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Theme)
local Types = require(ReplicatedStorage.Shared.Data.Types)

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

type Card = { button: TextButton, rig: Model?, ring: BasePart?, viewport: ViewportFrame, lock: TextLabel }

local function stars(count: number): string
	return string.rep("★", count) .. string.rep("☆", 3 - count)
end

function CharacterSelect.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StarshardSelect"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local title = Theme.text({
		Size = UDim2.new(1, 0, 0, 60),
		Position = UDim2.fromOffset(0, 10),
		Text = "CHOOSE YOUR HERO",
		TextSize = 48,
		Font = Theme.fonts.display,
	}, gui)
	Theme.textStroke(title, Color3.fromRGB(40, 10, 70), 3)
	local hint = Theme.text({
		Size = UDim2.new(1, 0, 0, 24),
		Position = UDim2.fromOffset(0, 68),
		Text = PickerFlow.HINT,
		TextSize = 18,
		TextColor3 = Color3.new(1, 1, 1),
	}, gui)
	Theme.textStroke(hint, Color3.fromRGB(20, 6, 40), 2)
	local flow = PickerFlow.new()

	-- Cards on the left.
	-- R178 review (Phone HUD Audit): the cards start below the hint (y 68..92), not across it.
	local list = Theme.frame({ Size = UDim2.new(0, 280, 1, -116), Position = UDim2.fromOffset(16, 96) }, gui)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(132, 168)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list

	-- Details on the right.
	local details = Theme.panel({
		Size = UDim2.fromOffset(330, 420),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.55, 0),
	}, gui)
	Theme.padding(details, 14)
	local heroTitle = Theme.text({ Size = UDim2.new(1, 0, 0, 44), TextSize = 36, Font = Theme.fonts.display }, details)
	local roleLine =
		Theme.text({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 44), TextSize = 17 }, details)
	local tagline = Theme.text({
		Size = UDim2.new(1, 0, 0, 44),
		Position = UDim2.fromOffset(0, 68),
		TextSize = 16,
		TextWrapped = true,
		TextColor3 = Theme.colors.textDim,
	}, details)
	local moves = Theme.text({
		Size = UDim2.new(1, 0, 0, 170),
		Position = UDim2.fromOffset(0, 116),
		TextSize = 17,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		RichText = true,
	}, details)
	local play = Theme.button({
		Size = UDim2.new(1, 0, 0, 56),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Text = "PLAY",
		TextSize = 30,
	}, details, "gold")
	local close = Theme.button({
		Size = UDim2.fromOffset(110, 44), -- R178 review (Phone HUD Audit): touch target >= 44 px
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 16),
		Text = "BACK",
	}, gui, "ghost")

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
		roleLine.Text = `{hero.role} · {stars(hero.difficulty)}`
		tagline.Text = hero.tagline
		local lines = {}
		for index, move in hero.skills do
			table.insert(lines, `<b>{index}</b>  {move.glyph} {move.name}`)
		end
		table.insert(lines, `<font color="#FF78F0"><b>SURGE</b>  {hero.surge.name}</font>`)
		moves.Text = table.concat(lines, "\n")
		local equipped = State.profile:get()
		local isEquipped = equipped ~= nil and equipped.Equipped == hero.id
		play.Text = if not owns(hero.id)
			then "LOCKED"
			elseif flow.pending == hero.id then "JOINING…"
			elseif isEquipped then "PLAYING ✓"
			else "PLAY"
		Theme.buttonStyle(play, if owns(hero.id) then "gold" else "ghost")
		for id, card in cards do
			local stroke = card.button:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Thickness = if id == hero.id then 5 else 2
				stroke.Color = if id == hero.id then Theme.colors.gold else Theme.colors.stroke
			end
		end
	end

	local function showcase()
		if pedestal then
			pedestal.destroy()
		end
		pedestal = Auras.pedestal(STAGE, Auras.styled(selected, State.shop:get().aura))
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
		local button = Theme.button({ Text = "", LayoutOrder = index, AutoButtonColor = false }, list, "ghost")
		local viewport = Instance.new("ViewportFrame")
		viewport.Size = UDim2.new(1, -10, 1, -40)
		viewport.Position = UDim2.fromOffset(5, 5)
		viewport.BackgroundTransparency = 1
		viewport.Ambient = Color3.fromRGB(160, 150, 190)
		viewport.LightColor = HeroLook.paletteColor(hero, "glow"):Lerp(Color3.new(1, 1, 1), 0.5)
		viewport.LightDirection = Vector3.new(-0.4, -1, -0.6)
		viewport.Parent = button
		local camera = Instance.new("Camera")
		camera.FieldOfView = 34
		camera.CFrame = CFrame.lookAt(Vector3.new(0, 3.2, -11), Vector3.new(0, 2.6, 0))
		camera.Parent = viewport
		viewport.CurrentCamera = camera
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Material = Enum.Material.Neon
		ring.Color = HeroLook.paletteColor(hero, "glow")
		ring.Size = Vector3.new(0.15, 5, 5)
		ring.CFrame = CFrame.new(0, -0.05, 0) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Anchored = true
		ring.Parent = viewport
		local name = Theme.text({
			Size = UDim2.new(1, 0, 0, 30),
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -4),
			Text = hero.name,
			TextSize = 18,
			Font = Theme.fonts.display,
		}, button)
		name.TextColor3 = HeroLook.paletteColor(hero, "glow"):Lerp(Color3.new(1, 1, 1), 0.5)
		local lock = Theme.chip({
			Size = UDim2.fromOffset(70, 22),
			Position = UDim2.fromOffset(6, 6),
			Text = "🔒 LOCKED",
			TextSize = 12,
			Visible = false,
			ZIndex = 5,
		}, button, Theme.colors.bad)
		local card: Card = { button = button, rig = nil, ring = ring, viewport = viewport, lock = lock }
		cards[hero.id] = card
		task.spawn(function()
			local template = ReplicatedStorage:WaitForChild("HeroPreviewRig", 30)
			if template then
				local rig = previewRig(hero)
				if rig then
					for _, part in rig:GetDescendants() do
						if part:IsA("BasePart") then
							part.Anchored = true
						end
					end
					rig:PivotTo(CFrame.new(0, 2.9, 0))
					rig.Parent = viewport
					card.rig = rig
				end
			end
		end)
		button.Activated:Connect(function()
			choose(hero)
		end)
	end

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
			TweenService:Create(hint, TweenInfo.new(0.6), { TextColor3 = Color3.new(1, 1, 1) }):Play()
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

	-- Spin the card previews only while the menu is open.
	local spin: RBXScriptConnection? = nil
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
				if replaced then
					held.FieldOfView = 50
					return
				end
				local tween = TweenService:Create(held, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { FieldOfView = 50 })
				fovTween = tween
				tween:Play()
			end)
			spin = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				for _, card in cards do
					local rig = card.rig
					if rig and rig.Parent then
						rig:PivotTo(CFrame.new(0, 2.9 + math.sin(t * 2) * 0.12, 0) * CFrame.Angles(0, t * 0.9, 0))
					end
					local ring = card.ring
					if ring then
						ring.CFrame = CFrame.new(0, -0.05, 0)
							* CFrame.Angles(0, t * 1.2, 0)
							* CFrame.Angles(0, 0, math.pi / 2)
					end
				end
			end)
		else
			if spin then
				spin:Disconnect()
				spin = nil
			end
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
end

return CharacterSelect
