--!strict
-- The one owner of camera FOV and shake during a Surge cinematic (R177; rules in Shared/Logic/SurgeCameraLogic,
-- values in Config.Camera). Starts only on the local character's SurgeCinematic. Each frame writes
-- Config.Camera.BaseFov + offset; never reads the camera's FOV, so overlapping Surges can't drift it. Death,
-- respawn / hero change (new character), a replaced camera, the hero picker opening and Reduced Effects turning on
-- all cancel and write the base back. Reduced Effects: no FOV move and no shake. Client-only, visual only.
--
--   SurgeCamera.start()   interrupt hooks (idempotent)
--   SurgeCamera.play()    CombatFx calls it for the local character's SurgeCinematic
--   SurgeCamera.punch(kind)  codex/hit-vfx FOV punch ("Heavy" | "Ender" | "Dash") for the local player's own
--                            server-confirmed hit / dash; sums with a playing Surge, clamped +6 / -12, back to
--                            exactly BaseFov. None while the picker / CameraFollow holds the camera, under Reduced
--                            Motion / Reduced Effects or at Camera Motion 0; Low x0.5 (Config.Camera.Punch).
--   SurgeCamera.cutConfirm()  gap 8: drop only the Surge confirm beat ("Confirm" punch), base back exactly
--   SurgeCamera.cancel() / active()
--
-- R-review 2026-10-23 (Hit VFX Review):
--   * punches keep unscaled peaks; the CURRENT amplitude is applied every frame (Logic.liveScale: drops apply at
--     once, rises never lift a playing punch / Surge above its starting scale), clamped, back to exactly BaseFov;
--   * while another CameraFollow holder (or the picker) owns the view, nothing here writes FieldOfView: the Surge
--     and punches are dropped once ("yield"), and the exact base is written only after ownership returns;
--   * the Surge, its delayed reveal shake and the punches all follow the global motion policy (Reduced Motion or
--     Camera Motion 0 = no FOV motion; Camera Motion scales it); a live change cancels what is now disallowed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CameraFollow = require(script.Parent.CameraFollow)
local Config = require(ReplicatedStorage.Shared.Config)
local Feel = require(script.Parent.Parent.Vfx.Feel)
local Logic = require(ReplicatedStorage.Shared.Logic.SurgeCameraLogic)
local State = require(script.Parent.Parent.State)
local VfxBudget = require(script.Parent.Parent.Vfx.VfxBudget)

local SurgeCamera = {}

local STEP = "StarshardSurgeCamera"
local config = Config.Camera.Surge :: Logic.SurgeConfig
local punchConfig = Config.Camera.Punch :: Logic.PunchConfig
local channel = Logic.newChannel()
local punches = Logic.newPunches()
local owned: Camera? = nil
local bound = false
local yielded = false -- another holder owns the view: write nothing until it comes back
local surgeAdmitted = 0 -- the Surge amplitude when this cinematic started (the live no-jump cap)
local started = false

local function punchPrefs(): Logic.PunchPrefs
	return {
		tier = VfxBudget.tier(),
		reducedEffects = VfxBudget.reducedEffects(),
		reducedMotion = VfxBudget.reducedMotion(),
		cameraMotion = VfxBudget.cameraMotion(),
		held = CameraFollow.held() or State.selectOpen:get(),
	}
end

local function settings(): Logic.Settings
	return {
		tier = VfxBudget.tier(),
		reducedEffects = VfxBudget.reducedEffects(),
		reducedShake = Feel.reducedShake(),
		reducedMotion = VfxBudget.reducedMotion(),
		cameraMotion = VfxBudget.cameraMotion(),
	}
end

local function viewHeld(): boolean
	return CameraFollow.held() or State.selectOpen:get()
end

-- Drops the render step; writes the base back to the camera this play owned unless another holder owns the view.
local function release()
	local camera = owned
	owned = nil
	local write = not yielded and not viewHeld()
	yielded = false
	if write and camera and camera.Parent then
		camera.FieldOfView = Config.Camera.BaseFov
	end
	if bound then
		bound = false
		RunService:UnbindFromRenderStep(STEP)
	end
end

function SurgeCamera.cancel()
	local surge = Logic.cancel(channel)
	local punch = Logic.clearPunches(punches)
	if surge or punch then
		release()
	end
end

-- Drops only the punches (Reduced Motion / Camera Motion 0 turned on mid-punch); a playing Surge keeps going.
local function cancelPunches()
	if Logic.clearPunches(punches) and not Logic.active(channel) then
		release()
	end
end

-- Gap 8: drops only the confirm beat (death, swap, picker or Surge end); the base goes back exactly once nothing
-- else is playing. A playing Surge cinematic or other punches keep going.
function SurgeCamera.cutConfirm()
	if Logic.clearKind(punches, "Confirm") and #punches.punches == 0 and not Logic.active(channel) then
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
	local own = Logic.ownership(viewHeld(), yielded)
	if own == "yield" then
		-- another holder took the view: drop the Surge and punches, write NOTHING into its view
		yielded = true
		Logic.cancel(channel)
		Logic.clearPunches(punches)
		return
	elseif own == "wait" then
		return
	elseif own == "restore" then
		yielded = false
		release() -- ownership is back: the exact base, once
		return
	end
	local now = os.clock()
	local base = Config.Camera.BaseFov
	local surgeAmp = Logic.liveScale(surgeAdmitted, Logic.amplitude(settings(), config))
	local surgeFov, surgeDone = Logic.sample(channel, now, base, surgeAmp, config)
	local punchAmp = Logic.punchAmplitude(punchPrefs(), punchConfig)
	if punchAmp <= 0 then
		Logic.clearPunches(punches) -- a motion setting turned on
	end
	local punch, punchDone = Logic.punchOffset(punches, now, punchConfig, punchAmp)
	camera.FieldOfView = Logic.combine(surgeFov, punch, base, punchConfig)
	if surgeDone and punchDone then
		release()
	end
end

local function bind(camera: Camera)
	owned = camera
	if not bound then
		bound = true
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, step)
	end
end

function SurgeCamera.punch(kind: Logic.PunchKind)
	local camera = workspace.CurrentCamera
	if not camera or (owned and owned ~= camera) or yielded then
		return
	end
	local amp = Logic.punchAmplitude(punchPrefs(), punchConfig)
	if Logic.addPunch(punches, os.clock(), kind, amp, punchConfig) then
		bind(camera)
	end
end

function SurgeCamera.play()
	local camera = workspace.CurrentCamera
	if not camera or viewHeld() or yielded then
		return -- another holder owns the view
	end
	local amp = Logic.amplitude(settings(), config)
	if amp <= 0 then
		return -- Reduced Effects / Reduced Motion / Camera Motion 0: the camera stays put
	end
	local gen = Logic.start(channel, os.clock())
	if not gen then
		return -- a Surge cinematic is already playing: duplicate ignored, nothing queued
	end
	surgeAdmitted = amp
	bind(camera)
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
	VfxBudget.onMotionChanged(function()
		if yielded then
			return
		end
		-- R-review: the Surge follows the global motion policy too (not only the punches).
		if Logic.amplitude(settings(), config) <= 0 and Logic.active(channel) then
			Logic.cancel(channel)
			if #punches.punches == 0 then
				release()
				return
			end
		end
		if Logic.punchAmplitude(punchPrefs(), punchConfig) <= 0 then
			cancelPunches()
		end
	end)
	State.selectOpen:observe(function(open)
		-- the picker owns the view now: no write here (it could land after the picker's own snap to 50); the step
		-- yields and restores the base only once the picker has let go
		if open and bound then
			yielded = true
			Logic.cancel(channel)
			Logic.clearPunches(punches)
		end
	end)
end

return SurgeCamera
