--!strict
-- Gap 8 (Claude's Feel Gap Review 2026-10-23, codex/block-vfx-fix): the Surge confirm beat, client side.
-- A server HitFx with Finisher = true (a landed Surge-skill ender) gives the LOCAL attacker or victim one 0.35 s
-- beat: the camera curve through SurgeCamera's punch channel ("Confirm": -6 deg, +4 deg, exactly BaseFov; never a
-- second FOV writer) and a hero-tint edge vignette at Config.Feel.Confirm.VignetteAlpha. The Ender hit-stop is
-- Feel.onHit's existing slot (HitStopEnder). Spectators get nothing here (they keep the ring and the hit sound).
-- Rules (Shared/Logic/ConfirmLogic): one beat per Dedupe window; Reduced Motion / Camera Motion 0 / Reduced
-- Effects drop the camera part; Low and Reduced Effects drop the vignette. Death, respawn, hero swap, the picker
-- opening and the Surge ending cut it cleanly (vignette hidden, FOV back to exactly BaseFov). Built-in UI only, no
-- asset ids. Presentation only: no server wait, freeze or timing change.
--
--   ConfirmBeat.start()                      hooks (idempotent; CombatFx.start calls it)
--   ConfirmBeat.onHit(finisher, kind, mineAttacker, mineVictim, tint)   CombatFx's HitFx handler
--   ConfirmBeat.cut() / active()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Logic = require(ReplicatedStorage.Shared.Logic.ConfirmLogic)
local State = require(script.Parent.Parent.State)
local SurgeCamera = require(script.Parent.Parent.Controllers.SurgeCamera)
local VfxBudget = require(script.Parent.VfxBudget)

local ConfirmBeat = {}

local config = Config.Feel.Confirm :: Logic.ConfirmConfig
local state = Logic.newState()
local started = false
local playingAt: number? = nil
local gui: ScreenGui? = nil
local edges: { UIGradient } = {}
local connection: RBXScriptConnection? = nil

-- Four edge frames, each a gradient from the edge (alpha) to fully clear inward. Rotation points the opaque end out.
local SIDES = {
	{ anchor = Vector2.new(0, 0), position = UDim2.fromScale(0, 0), size = "x", rotation = 0 }, -- left
	{ anchor = Vector2.new(1, 0), position = UDim2.fromScale(1, 0), size = "x", rotation = 180 }, -- right
	{ anchor = Vector2.new(0, 0), position = UDim2.fromScale(0, 0), size = "y", rotation = 90 }, -- top
	{ anchor = Vector2.new(0, 1), position = UDim2.fromScale(0, 1), size = "y", rotation = 270 }, -- bottom
}

local function build(): ScreenGui?
	local existing = gui
	if existing and existing.Parent then
		return existing
	end
	local player = Players.LocalPlayer
	local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return nil
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "StarshardConfirmVignette"
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 5
	screen.Enabled = false
	edges = {}
	local depth = math.clamp(config.VignetteDepth, 0.05, 0.5)
	for _, side in SIDES do
		local frame = Instance.new("Frame")
		frame.Name = "Edge"
		frame.BorderSizePixel = 0
		frame.AnchorPoint = side.anchor
		frame.Position = side.position
		frame.Size = if side.size == "x" then UDim2.fromScale(depth, 1) else UDim2.fromScale(1, depth)
		frame.BackgroundColor3 = Color3.new(1, 1, 1)
		frame.BackgroundTransparency = 0
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = side.rotation
		gradient.Transparency = NumberSequence.new(1)
		gradient.Parent = frame
		frame.Parent = screen
		table.insert(edges, gradient)
	end
	screen.Parent = playerGui
	gui = screen
	return screen
end

local function setAlpha(alpha: number)
	local screen = gui
	if not screen then
		return
	end
	screen.Enabled = alpha > 0
	local edge = 1 - math.clamp(alpha, 0, 1)
	for _, gradient in edges do
		gradient.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, edge), NumberSequenceKeypoint.new(1, 1) })
	end
end

local function stopVignette()
	playingAt = nil
	local c = connection
	connection = nil
	if c then
		c:Disconnect()
	end
	setAlpha(0)
end

function ConfirmBeat.active(): boolean
	return playingAt ~= nil
end

-- Cuts the beat now: vignette off, the Confirm punch dropped (SurgeCamera writes the exact base if nothing else plays).
function ConfirmBeat.cut()
	stopVignette()
	SurgeCamera.cutConfirm()
end

local function playVignette(tint: Color3)
	local screen = build()
	if not screen then
		return
	end
	for _, gradient in edges do
		local frame = gradient.Parent
		if frame and frame:IsA("Frame") then
			frame.BackgroundColor3 = tint
		end
	end
	local startedAt = os.clock()
	playingAt = startedAt
	if connection then
		connection:Disconnect()
	end
	connection = RunService.RenderStepped:Connect(function()
		if playingAt ~= startedAt then
			return
		end
		if VfxBudget.reducedEffects() or VfxBudget.tier() == "Low" then
			stopVignette() -- a setting changed mid-beat
			return
		end
		local elapsed = os.clock() - startedAt
		if elapsed >= config.Duration then
			stopVignette()
			return
		end
		setAlpha(Logic.vignetteAlpha(elapsed, config))
	end)
end

function ConfirmBeat.onHit(finisher: boolean?, kind: number, mineAttacker: boolean, mineVictim: boolean, tint: Color3)
	if not Logic.involved(finisher, kind, mineAttacker, mineVictim) then
		return
	end
	if not Logic.accept(state, os.clock(), config) then
		return -- a second confirm inside the Dedupe window: still one beat
	end
	local camera, vignette = Logic.parts({
		tier = VfxBudget.tier(),
		reducedEffects = VfxBudget.reducedEffects(),
		reducedMotion = VfxBudget.reducedMotion(),
		cameraMotion = VfxBudget.cameraMotion(),
	})
	if camera then
		SurgeCamera.punch("Confirm")
	end
	if vignette then
		playVignette(tint)
	end
end

local function hookCharacter(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(ConfirmBeat.cut)
	end
end

function ConfirmBeat.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(function(character)
		ConfirmBeat.cut()
		task.spawn(hookCharacter, character)
	end)
	player.CharacterRemoving:Connect(ConfirmBeat.cut)
	if player.Character then
		task.spawn(hookCharacter, player.Character)
	end
	local wasSurge: boolean? = nil
	local wasHero: string? = nil
	State.fighter:observe(function(fighter)
		local isSurge = if fighter then fighter.SurgeActive else nil
		local isHero = if fighter then fighter.Hero else nil
		if Logic.cutOnFighter(wasSurge, isSurge, wasHero, isHero) then
			ConfirmBeat.cut()
		end
		wasSurge, wasHero = isSurge, isHero
	end)
	State.selectOpen:observe(function(open)
		if open then
			ConfirmBeat.cut()
		end
	end)
	VfxBudget.onChanged(function(reducedEffects)
		if reducedEffects then
			ConfirmBeat.cut()
		end
	end)
end

return ConfirmBeat
