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
-- R232 MUST FIX (camera lifecycle): ownership lives in Logic's Life (owned / bound / yielded), apart from the camera
-- instance and from whether an envelope is live. cancel() and a CurrentCamera replacement always release or
-- re-target the binding (even with both channels empty after a yield), never write the obsolete camera, never
-- write into another holder's view, and restore the exact base on the NEW camera once that holder lets go; fresh
-- effects are admitted again afterwards.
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
local life = Logic.newLife() -- R232: owned camera, render binding, yielded (another holder owns the view)
local surgeAdmitted = 0 -- the Surge amplitude when this cinematic started (the live no-jump cap)
local started = false

local function punchPrefs(): Logic.PunchPrefs
	-- R449: remove only dash envelopes when Reduced Shake is enabled mid-beat.
	if Config.Feel.DashCamera.Enabled and Feel.reducedShake() then
		for index = #punches.punches, 1, -1 do
			if punches.punches[index].kind == "Dash" then
				table.remove(punches.punches, index)
			end
		end
	end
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

-- Applies a Life action: unbind the render step, and write the exact base to `camera` (only ever the current one).
local function apply(unbind: boolean, camera: Camera?)
	if camera and camera.Parent and camera == workspace.CurrentCamera then
		camera.FieldOfView = Config.Camera.BaseFov
	end
	if unbind then
		RunService:UnbindFromRenderStep(STEP)
	end
end

-- Drops the render step; the base goes back to the owned camera only if it is still current and nobody holds it.
local function release()
	apply(Logic.lifeRelease(life, workspace.CurrentCamera, viewHeld()))
end

-- R232: unconditional on the binding, not on whether an envelope was still live.
function SurgeCamera.cancel()
	Logic.cancel(channel)
	Logic.clearPunches(punches)
	apply(Logic.lifeCancel(life, workspace.CurrentCamera, viewHeld()))
end

-- R232: CurrentCamera replaced. Effects are dropped; the obsolete camera is never written.
local function cameraChanged()
	Logic.cancel(channel)
	Logic.clearPunches(punches)
	apply(Logic.lifeCameraChanged(life, workspace.CurrentCamera, viewHeld()))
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
	local camera: Camera? = workspace.CurrentCamera
	local own = Logic.lifeStep(life, camera, viewHeld())
	if own == "changed" or not camera then
		cameraChanged()
		return
	elseif own == "yield" then
		-- another holder took the view: drop the Surge and punches, write NOTHING into its view
		Logic.lifeYield(life)
		Logic.cancel(channel)
		Logic.clearPunches(punches)
		return
	elseif own == "wait" then
		return
	elseif own == "restore" then
		release() -- ownership is back: the exact base, once, on the camera that is current now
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
	if Logic.lifeBind(life, camera) then
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, step)
	end
end

function SurgeCamera.punch(kind: Logic.PunchKind)
	local camera = workspace.CurrentCamera
	if not camera or not Logic.lifeAdmit(life, camera) then
		return
	end
	local amp = Logic.punchAmplitude(punchPrefs(), punchConfig)
	local now = os.clock()
	-- R449: dash beats obey Reduced Shake and cannot stack/restart an active dash beat.
	-- Existing amplitude/live settings and FOV ownership remain in charge.
	if Config.Feel.DashCamera.Enabled and kind == "Dash" then
		if Feel.reducedShake() then
			return
		end
		for _, punch in punches.punches do
			if punch.kind == "Dash" and now - punch.at < Logic.punchLength(punch) then
				return
			end
		end
	end
	if Logic.addPunch(punches, now, kind, amp, punchConfig) then
		bind(camera)
	end
end

function SurgeCamera.play()
	local camera = workspace.CurrentCamera
	if not camera or viewHeld() or not Logic.lifeAdmit(life, camera) then
		return -- another holder owns the view (or a stale camera)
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
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(cameraChanged)
	VfxBudget.onChanged(function(reducedEffects)
		if reducedEffects then
			SurgeCamera.cancel()
		end
	end)
	VfxBudget.onMotionChanged(function()
		if life.yielded then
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
		if open and life.bound then
			Logic.lifeYield(life)
			Logic.cancel(channel)
			Logic.clearPunches(punches)
		end
	end)
end

return SurgeCamera
