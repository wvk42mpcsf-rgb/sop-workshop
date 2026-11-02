--!strict
-- Lead Dev's Codex, 2026-10-22. Unregistered UI-only sketch; not compiled or Studio tested.
-- Integration: one menu controller per visual wrapper; one preview per selected phone card.
-- Call destroy on GUI teardown. No workspace camera, combat, remotes, asset loads or aura driver.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Polish = {}

function Polish.menu(panel: GuiObject)
	local scale = Instance.new("UIScale") -- wrapper must have no existing UIScale
	scale.Parent = panel
	local tween: Tween? = nil
	local completion: RBXScriptConnection? = nil
	local serial = 0
	local dead = false
	local wanted = panel.Visible
	local function cancel()
		serial += 1
		if completion then completion:Disconnect(); completion = nil end
		if tween then tween:Cancel(); tween = nil end
	end
	local function setOpen(open: boolean)
		if dead then return end
		wanted = open
		cancel()
		local generation = serial
		if GuiService.ReducedMotionEnabled then
			scale.Scale = 1
			panel.Visible = open
			return
		end
		if open and not panel.Visible then scale.Scale = 0.96 end
		panel.Visible = true
		local nextTween = TweenService:Create(scale,
			TweenInfo.new(if open then 0.18 else 0.10,
				if open then Enum.EasingStyle.Back else Enum.EasingStyle.Quad,
				if open then Enum.EasingDirection.Out else Enum.EasingDirection.In),
			{ Scale = if open then 1 else 0.98 })
		tween = nextTween
		completion = nextTween.Completed:Connect(function(state)
			if dead or serial ~= generation or state ~= Enum.PlaybackState.Completed then return end
			if not open then panel.Visible = false; scale.Scale = 1 end
		end)
		nextTween:Play()
	end
	local preference = GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
		if GuiService.ReducedMotionEnabled then setOpen(wanted) end
	end)
	return {
		setOpen = setOpen,
		destroy = function()
			if dead then return end
			dead = true
			cancel()
			preference:Disconnect()
			scale:Destroy()
		end,
	}
end

-- Input must be a prepared/sanitized HeroPreviewRig with HeroLook already applied.
-- Caller owns viewport.Visible and replaces this handle on selected-hero changes.
function Polish.preview(viewport: ViewportFrame, prepared: Model, phone: boolean, canSpin: () -> boolean)
	local world = Instance.new("WorldModel")
	world.Parent = viewport
	local rig = prepared:Clone()
	for _, item in rig:GetDescendants() do
		if item:IsA("LuaSourceContainer") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		elseif item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") or item:IsA("Light") then
			item:Destroy() -- previews use simple geometry, no world VFX dependency
		end
	end
	rig.Parent = world
	local bounds, size = rig:GetBoundingBox()
	local target = bounds.Position
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.Ambient = Color3.fromRGB(155, 159, 169)
	viewport.LightColor = Color3.fromRGB(255, 225, 184)
	viewport.LightDirection = Vector3.new(-0.4, -1, -0.6)
	local angle, elapsed = 0, 0
	local dead = false
	local function draw()
		local pixels = viewport.AbsoluteSize
		local aspect = math.max(0.1, pixels.X / math.max(1, pixels.Y))
		-- Bounding sphere fits every orientation; horizontal FOV narrows on portrait previews.
		local vertical = math.rad(camera.FieldOfView * 0.5)
		local horizontal = math.atan(math.tan(vertical) * aspect)
		local distance = math.max(1, size.Magnitude * 0.5) / math.sin(math.min(vertical, horizontal)) * 1.1
		camera.CFrame = CFrame.lookAt(target + Vector3.new(math.sin(angle), 0.08, -math.cos(angle)) * distance, target)
	end
	draw()
	local layout = viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(draw)
	local preference = GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
		if GuiService.ReducedMotionEnabled then angle = 0; draw() end
	end)
	local step = RunService.RenderStepped:Connect(function(dt)
		-- Caller canSpin also checks picker open, visible selected card, Low tier and CameraMotion.
		if not viewport.Visible or GuiService.ReducedMotionEnabled or not canSpin() then
			elapsed = 0
			return
		end
		elapsed += dt
		if elapsed < (if phone then 1 / 15 else 1 / 30) then return end
		angle = (angle + math.rad(12) * math.min(elapsed, 0.1)) % (2 * math.pi)
		elapsed = 0
		draw()
	end)
	return {
		destroy = function()
			if dead then return end
			dead = true
			step:Disconnect()
			layout:Disconnect()
			preference:Disconnect()
			if viewport.CurrentCamera == camera then viewport.CurrentCamera = nil end
			camera:Destroy()
			world:Destroy()
		end,
	}
end

return Polish
