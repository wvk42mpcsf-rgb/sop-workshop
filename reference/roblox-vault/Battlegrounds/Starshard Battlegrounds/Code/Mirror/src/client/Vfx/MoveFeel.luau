--!strict
-- Per-hero move feel. One entry per hero id lives in FeelLogic.HeroFeel (pure, covered by tests/Feel.spec.luau);
-- this module only presents it.
--   * Rubblefist (R135, Lead Dev's Codex `client/Vfx/MoveFx.luau`): heavy-M1 wind-up, mossy debris and a jade ring.
--   * Cinderstreak (R138, Lead Dev's Codex `client/Vfx/CinderstreakFeel.luau`): Comet Dive anticipation in ember
--     orange, replacing (not stacking on) the generic slow-startup cue.
--   * R142 roster (Lead Dev's Codex HeroFeel roster drop): Shieldwright, Prismshade, Jadewind, Talonix, Ferrovane,
--     Hexcharge and Skipstep, each a wind-up on named skills in a colour from the hero's own palette.
-- Wind-up timing comes from the move data (`MoveLookup.firstImpact`), never hard-coded startups; hit-stop and
-- shake come from Feel.onHit with the server's HitFx.Weight (§7 tiers, R136), never a call here. Debris is dust,
-- the cues are lights and particles on the hero; no Neon parts in the world, no asset ids. Every effect goes through
-- Feel, which budgets it with Vfx/VfxBudget (R139: tier, slots, particle rates, Reduced Effects); nothing here
-- creates an Instance or caps anything itself, so the hero entries can't double-cap. Client-only: never touches physics, input, damage or the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FeelLogic = require(ReplicatedStorage.Shared.Logic.FeelLogic)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local MoveLookup = require(ReplicatedStorage.Shared.Logic.MoveLookup)
local Types = require(ReplicatedStorage.Shared.Data.Types)
local Feel = require(script.Parent.Feel)

local MoveFeel = {}

local SLOW_STARTUP = FeelLogic.SLOW_STARTUP -- generic anticipation threshold (s) for moves without a hero entry

export type MoveRef = {
	hero: Types.Hero,
	move: Types.Move,
	chainIndex: number?, -- 1-based position in hero.m1.chain; nil for launcher, slam and skills
}

-- The single wind-up cue of a move start: the hero's own entry if it has one for this move, else the generic
-- cue (hero glow) on slow non-projectile startups, else nothing.
function MoveFeel.windup(model: Model, hero: Types.Hero?, move: Types.Move, chainIndex: number?, generic: Color3)
	local firstImpact = MoveLookup.firstImpact(move)
	local source = FeelLogic.windupSource(hero, move, chainIndex, firstImpact, SLOW_STARTUP)
	if not firstImpact or not source then
		return
	end
	local rgb = if source == "hero" and hero then FeelLogic.heroWindup(hero, move, chainIndex) else nil
	Feel.windup(model, firstImpact, if rgb then HeroLook.color(rgb) else generic)
end

-- A landed hit of a matched move (any watcher sees it).
function MoveFeel.impact(ref: MoveRef, position: Vector3, kind: number)
	local debris, ring = FeelLogic.heroCrack(ref.hero, ref.move, ref.chainIndex, kind)
	if debris and ring then
		local ground = position - Vector3.new(0, 2.5, 0)
		Feel.debris(ground, Vector3.yAxis, 8, HeroLook.color(debris))
		Feel.shockwave(ground, 9, HeroLook.color(ring))
	end
end

return MoveFeel
