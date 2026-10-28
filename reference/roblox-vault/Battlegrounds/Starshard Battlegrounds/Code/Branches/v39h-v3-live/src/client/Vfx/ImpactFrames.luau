--!strict
-- Impact frames, client-only (R177; rules in Shared/Logic/ImpactFrameLogic, values in Config.ImpactFrame).
-- Only a server-confirmed Ender or a guard break from a HitFx the local player is part of; at most 2 per rolling
-- second; one VfxBudget slot per cue on the one ColorCorrectionEffect VfxBudget owns. Fully off while Flashing
-- Lights is off (LocalPlayer attribute "FlashingLights", default Config.ImpactFrame.FlashingLightsDefault) or
-- Reduced Effects is on; switching either mid-cue, dying or losing the character cancels it at once.
--
--   ImpactFrames.start()                        settings / death hooks (idempotent; Feel.start calls it)
--   ImpactFrames.onHit(weight, kind, attacker)  HitFx.Weight, HitFx.Kind, HitFx.Attacker exactly as sent
--   ImpactFrames.flashingLights() / cancel()
--   ImpactFrames.claimFlash() -> boolean        codex/hit-vfx: a white hit flash takes a place in the same rolling cap
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local Types = require(ReplicatedStorage.Shared.Data.Types)
local Logic = require(ReplicatedStorage.Shared.Logic.ImpactFrameLogic)
local VfxBudget = require(script.Parent.VfxBudget)

local ImpactFrames = {}

local ATTRIBUTE = "FlashingLights"
local config = Config.ImpactFrame :: Logic.ImpactConfig
local controller = Logic.newController()
local budget: Logic.Budget = { claim = VfxBudget.claimSlot, release = VfxBudget.releaseSlot }
local started = false

local function neutral()
	local effect = VfxBudget.gradeEffect(false)
	if effect then
		effect.TintColor = Color3.new(1, 1, 1)
		effect.Saturation = 0
		effect.Contrast = 0
		effect.Brightness = 0
	end
end

-- R178: VfxBudget reads the setting (flight lights follow it too); one reading, not two.
function ImpactFrames.flashingLights(): boolean
	return VfxBudget.flashingLights()
end

function ImpactFrames.claimFlash(): boolean
	return Logic.recordFlash(controller, os.clock(), config)
end

function ImpactFrames.cancel()
	if Logic.cancel(controller, budget) then
		neutral()
	end
end

local function heroOf(model: Model?): Types.Hero?
	if not model then
		return nil
	end
	local id = model:GetAttribute("HeroId")
	return if type(id) == "string" then HeroRegistry.get(id) else nil
end

-- graphics-r1 feel pass: true while a cue holds the shared grade (Feel.dim stays off it).
function ImpactFrames.busy(): boolean
	return controller.active ~= nil
end

-- Returns true when a cue was admitted (it owns the grade; Feel skips the finisher dim).
function ImpactFrames.onHit(weight: string?, kind: number, attacker: Model?): boolean
	local token = Logic.request(controller, {
		weight = weight,
		kind = kind,
		attacker = attacker,
		now = os.clock(),
		flashingLights = ImpactFrames.flashingLights(),
		reducedEffects = VfxBudget.reducedEffects(),
		tier = VfxBudget.tier(),
		reducedMotion = VfxBudget.reducedMotion(), -- R232: the white parry path's RM gate
	}, budget, config)
	if not token then
		return false
	end
	local effect = VfxBudget.gradeEffect(true)
	if not effect then
		Logic.finish(controller, token, budget)
		return false
	end
	if Logic.usesStack(kind, config) then
		-- graphics-r1 item 9: the three-phase stack, each phase only while this cue is still the one on screen
		-- (a cancel / settings change / newer cue ends it at once and neutral() restores the grade).
		local timeline, total = Logic.stackTimeline(config)
		effect.TintColor = Color3.new(1, 1, 1)
		for _, step in timeline do
			task.delay(step.at, function()
				if controller.active ~= token then
					return
				end
				effect.Saturation = step.phase.Saturation
				effect.Contrast = step.phase.Contrast
				effect.Brightness = step.phase.Brightness
			end)
		end
		task.delay(total, function()
			if Logic.finish(controller, token, budget) then
				neutral()
			end
		end)
		return true
	end
	local peak = if kind == 2
		then Logic.parryPeak(config, Config.Feel.ImpactFrameContrastMax, Config.Feel.ImpactFrameBrightnessMax)
		else Logic.peak(
			Logic.accent(heroOf(attacker)),
			config,
			Config.Feel.ImpactFrameContrastMax,
			Config.Feel.ImpactFrameBrightnessMax
		)
	effect.TintColor = Color3.fromRGB(peak.tint[1], peak.tint[2], peak.tint[3])
	effect.Saturation = peak.saturation
	effect.Contrast = peak.contrast
	effect.Brightness = peak.brightness
	task.delay(config.Duration, function()
		if Logic.finish(controller, token, budget) then
			neutral()
		end
	end)
	return true
end

local function hookCharacter(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(ImpactFrames.cancel)
	end
end

function ImpactFrames.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	VfxBudget.onChanged(function(reducedEffects)
		if reducedEffects then
			ImpactFrames.cancel()
		end
	end)
	player:GetAttributeChangedSignal(ATTRIBUTE):Connect(function()
		if not ImpactFrames.flashingLights() then
			ImpactFrames.cancel()
		end
	end)
	-- R232: live Reduced Motion / Flashing Lights / Reduced Effects reconciliation (a white cue cut on RM on)
	local function reconcile()
		if
			Logic.reconcile(
				controller,
				ImpactFrames.flashingLights(),
				VfxBudget.reducedEffects(),
				VfxBudget.reducedMotion()
			)
		then
			ImpactFrames.cancel()
		end
	end
	VfxBudget.onMotionChanged(reconcile)
	player.CharacterRemoving:Connect(ImpactFrames.cancel)
	player.CharacterAdded:Connect(function(character)
		task.spawn(hookCharacter, character)
	end)
	if player.Character then
		task.spawn(hookCharacter, player.Character)
	end
end

return ImpactFrames
