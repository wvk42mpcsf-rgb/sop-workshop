--!strict
-- R415 (Claude, 2026-10-24): neon shock rings, a white core pop and the launcher pillar on landed contact, the look
-- Lead Dev picked (TikTok ZTfuGCRnV). Rules in Shared/Logic/NeonImpactLogic. Drawn with CylinderHandleAdornment /
-- SphereHandleAdornment on workspace.Terrain: unlit (Shading Default), hollow via InnerRadius, no parts, no physics,
-- no asset ids. v39d (CRD): gated by Config.Feel.NeonImpact; ground rings no longer use lookAt straight up.
-- One VfxBudget.claim per burst (the tier's concurrent-effect cap), Reduced Effects / Motion honoured
-- through the plan. Client-only and cosmetic: never touches damage, input or the server.
--
--   NeonImpact.play(style, contact, facing, footY, glow)   CombatFx's HitFx handler, after HitVfx.onHit
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Logic = require(ReplicatedStorage.Shared.Logic.NeonImpactLogic)
local VfxBudget = require(script.Parent.VfxBudget)

local NeonImpact = {}

local WHITE = Color3.new(1, 1, 1)
local OUT = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) -- time replaced per piece

-- v39d (CRD): the gate is Config.Feel.NeonImpact (+ its Workspace attribute); the values are Logic.DEFAULTS, with
-- Enabled forced on once the gate is open (DEFAULTS stays Enabled = false so the plan is off by default).
local gate = Config.Feel.NeonImpact
local ON: Logic.NeonConfig = table.freeze({
	Enabled = true,
	AccentHueShift = Logic.DEFAULTS.AccentHueShift,
	ReducedMotionLife = Logic.DEFAULTS.ReducedMotionLife,
	ReducedMotionSize = Logic.DEFAULTS.ReducedMotionSize,
	Styles = Logic.DEFAULTS.Styles,
}) :: Logic.NeonConfig

function NeonImpact.active(): boolean
	return Logic.active(gate.Enabled, workspace:GetAttribute(gate.Attribute))
end

local function tint(which: Logic.Tint, glow: Color3, shift: number): Color3
	if which == "white" then
		return WHITE
	elseif which == "accent" then
		local h, s, _ = glow:ToHSV()
		return Color3.fromHSV(Logic.accentHue(h, shift), math.max(s, 0.6), 1)
	end
	return glow
end

local function tween(instance: Instance, life: number, goal: { [string]: any })
	local info = TweenInfo.new(life, OUT.EasingStyle, OUT.EasingDirection)
	TweenService:Create(instance, info, goal):Play()
end

local function draw(piece: Logic.Piece, contact: Vector3, facing: Vector3, footY: number, glow: Color3, shift: number)
	local at = if piece.ground then Vector3.new(contact.X, footY + 0.05, contact.Z) else contact
	local color = tint(piece.tint, glow, shift)
	local adornment: HandleAdornment
	if piece.kind == "core" then
		local ball = Instance.new("SphereHandleAdornment")
		ball.Radius = piece.r0
		ball.CFrame = CFrame.new(at)
		adornment = ball
		tween(ball, piece.life, { Radius = piece.r1, Transparency = 1 })
	elseif piece.kind == "pillar" then
		local beam = Instance.new("CylinderHandleAdornment")
		beam.Height = piece.thick
		beam.Radius = piece.r0
		-- the cylinder's axis is its CFrame's Z; point it up and lift it so the base sits on the floor
		beam.CFrame = CFrame.new(at + Vector3.new(0, piece.thick / 2, 0)) * CFrame.Angles(math.rad(90), 0, 0)
		adornment = beam
		tween(beam, piece.life, { Radius = piece.r1, Transparency = 1 })
	else
		local ringPart = Instance.new("CylinderHandleAdornment")
		ringPart.Height = 0.08
		ringPart.Radius = piece.r0
		ringPart.InnerRadius = math.max(0, piece.r0 - piece.thick)
		-- v39d (CRD): a ground ring lies flat with the same turn as the pillar (axis Z -> up); lookAt straight up is
		-- the degenerate case of CFrame.lookAt (look parallel to its up vector), so it is never asked for.
		if piece.axis == "up" then
			ringPart.CFrame = CFrame.new(at) * CFrame.Angles(math.rad(90), 0, 0)
		else
			local axis = if facing.Magnitude > 1e-3 then facing.Unit else Vector3.zAxis
			ringPart.CFrame = CFrame.lookAt(at, at + axis)
		end
		adornment = ringPart
		tween(ringPart, piece.life, {
			Radius = piece.r1,
			InnerRadius = math.max(0, piece.r1 - piece.thick),
			Transparency = 1,
		})
	end
	adornment.Name = "LocalNeonImpact"
	adornment.Color3 = color
	adornment.Transparency = 0.05
	adornment.ZIndex = 1
	adornment.Adornee = workspace.Terrain
	adornment.Parent = workspace.Terrain
	task.delay(piece.life + 0.05, function()
		adornment:Destroy()
	end)
end

-- contact: the HitFx position; facing: attacker -> victim (flat); footY: the victim's floor height (root Y minus
-- hip height), used by ground rings and the pillar; glow: the attacker hero's glow (HeroLook.paletteColor).
function NeonImpact.play(style: Logic.Style, contact: Vector3, facing: Vector3, footY: number, glow: Color3)
	if not NeonImpact.active() then
		return
	end
	local cfg = ON
	local pieces = Logic.plan(style, {
		tier = VfxBudget.tier(),
		reducedEffects = VfxBudget.reducedEffects(),
		reducedMotion = VfxBudget.reducedMotion(),
	}, cfg)
	if #pieces == 0 or not VfxBudget.claim(Logic.burstLife(pieces)) then
		return
	end
	for _, piece in pieces do
		if piece.delay > 0 then
			task.delay(piece.delay, draw, piece, contact, facing, footY, glow, cfg.AccentHueShift)
		else
			draw(piece, contact, facing, footY, glow, cfg.AccentHueShift)
		end
	end
end

return NeonImpact
