--!strict
-- The one owner of camera FOV and shake during a Surge cinematic (R177; rules in Shared/Logic/SurgeCameraLogic,
-- values in Config.Camera). Starts only on the local character's SurgeCinematic. Each frame writes
-- Config.Camera.BaseFov + offset; never reads the camera's FOV, so overlapping Surges can't drift it. Death,
-- respawn / hero change (new character), a replaced camera, the hero picker opening and Reduced Effects turning on
-- all cancel and write the base back. Reduced Effects: no FOV move and no shake. Client-only, visual only.
--
--   SurgeCamera.start()   interrupt hooks (idempotent)
--   SurgeCamera.play()    CombatFx calls it for the local character's SurgeCinematic
--   SurgeCamera.cancel() / active()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Feel = require(script.Parent.Parent.Vfx.Feel)
local Logic = require(ReplicatedStorage.Shared.Logic.SurgeCameraLogic)
local State = require(script.Parent.Parent.State)
local VfxBudget = require(script.Parent.Parent.Vfx.VfxBudget)

local SurgeCamera = {}

local STEP = "StarshardSurgeCamera"
local config = Config.Camera.Surge :: Logic.SurgeConfig
local channel = Logic.newChannel()
local owned: Camera? = nil
local bound = false
local started = false

local function settings(): Logic.Settings
	return {
		tier = VfxBudget.tier(),
		reducedEffects = VfxBudget.reducedEffects(),
		reducedShake = Feel.reducedShake(),
	}
end

-- Writes the base back to the camera this play owned and drops the render step.
local function release()
	local camera = owned
	owned = nil
	if camera and camera.Parent then
		camera.FieldOfView = Config.Camera.BaseFov
	end
	if bound then
		bound = false
		RunService:UnbindFromRenderStep(STEP)
	end
end

function SurgeCamera.cancel()
	if Logic.cancel(channel) then
		release()
	end
end

function SurgeCamera.active(): boolean
	return Logic.active(channel)
end

local function step()
	local camera = owned
	if not camera or workspace.CurrentCamera ~= camera then
		SurgeCamera.cancel()
		return
	end
	local fov, done =
		Logic.sample(channel, os.clock(), Config.Camera.BaseFov, Logic.amplitude(settings(), config), config)
	camera.FieldOfView = fov
	if done then
		release()
	end
end

function SurgeCamera.play()
	local camera = workspace.CurrentCamera
	if not camera or State.selectOpen:get() then
		return
	end
	local current = settings()
	if Logic.amplitude(current, config) <= 0 then
		return -- Reduced Effects: the camera stays put
	end
	local gen = Logic.start(channel, os.clock())
	if not gen then
		return -- a Surge cinematic is already playing: duplicate ignored, nothing queued
	end
	owned = camera
	if not bound then
		bound = true
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, step)
	end
	task.delay(config.RevealAt, function()
		if Logic.isCurrent(channel, gen) then
			local degrees = Logic.revealShake(settings(), config)
			if degrees > 0 then
				Feel.shake(degrees, Config.Feel.ShakeDuration)
			end
		end
	end)
end

local function hookCharacter(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(SurgeCamera.cancel)
	end
end

function SurgeCamera.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(function(character)
		SurgeCamera.cancel()
		task.spawn(hookCharacter, character)
	end)
	player.CharacterRemoving:Connect(SurgeCamera.cancel)
	if player.Character then
		task.spawn(hookCharacter, player.Character)
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(SurgeCamera.cancel)
	VfxBudget.onChanged(function(reducedEffects)
		if reducedEffects then
			SurgeCamera.cancel()
		end
	end)
	State.selectOpen:observe(function(open)
		if open then
			SurgeCamera.cancel()
		end
	end)
end

return SurgeCamera
