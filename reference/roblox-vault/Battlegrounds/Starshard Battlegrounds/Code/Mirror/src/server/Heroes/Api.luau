--!strict
-- The contract for hero behavior modules (src/server/Heroes/<Hero>.luau). Generic moves need no code: the
-- data module drives hits, projectiles, rushes, grabs and self statuses. A behavior module only adds the
-- special parts, keyed by move id:
--   onStart(ctx, fighter, move)              when the move begins (after the server approved it). Return true
--                                            to take over the move: the generic rush/hits/projectiles are skipped
--   onHit(ctx, attacker, victim, move, report) after one of the move's hits landed cleanly
--   onFollowUp(ctx, fighter, move, step)     an extra press of a move with `followUp` (step 1, 2, ...)
--   onProjectileEnd(ctx, owner, move, position, hitAny)  one of the move's projectiles finished
-- Every position a hook moves anyone to comes from ctx.cast-based checks in Shared/Logic/Traverse.
-- `ctx` is built by CombatService; behavior modules never touch Net or other services directly.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatRules = require(ReplicatedStorage.Shared.Logic.CombatRules)
local Fighter = require(script.Parent.Parent.Combat.Fighter)
local Traverse = require(ReplicatedStorage.Shared.Logic.Traverse)
local Types = require(ReplicatedStorage.Shared.Data.Types)

export type Fighter = Fighter.Fighter

export type Ctx = {
	now: () -> number,
	addStatus: (fighter: Fighter, status: Types.Status) -> (),
	lunge: (fighter: Fighter, velocity: Vector3, duration: number) -> (),
	glow: (fighter: Fighter) -> Color3,
	cast: Traverse.Cast, -- map raycast for Traverse (fighters and effects are ignored)
	toV3: (position: Vector3) -> Traverse.V3,
	fromV3: (position: Traverse.V3) -> Vector3,
	fighters: () -> { Fighter }, -- everyone alive and in play
	refund: (fighter: Fighter, move: Types.Move) -> (), -- the move fizzled: cooldown and busy time back
	notice: (fighter: Fighter, text: string) -> (),
	rushTo: (fighter: Fighter, move: Types.Move, target: Vector3) -> (), -- server-validated end point
	teleport: (fighter: Fighter, position: Vector3, facing: Vector3) -> (), -- server-validated destination
	at: (fighter: Fighter) -> Vector3, -- R080: the server-trusted position; use it for every origin, never root
	hit: (attacker: Fighter, victim: Fighter, hit: Types.Hit, move: Types.Move, source: Vector3) -> (),
	armFollowUp: (fighter: Fighter, move: Types.Move, presses: number, window: number) -> (),
	moveFx: (fighter: Fighter, move: Types.Move) -> (),
}

export type MoveHooks = {
	onStart: ((ctx: Ctx, fighter: Fighter, move: Types.Move) -> ...any)?,
	onHit: ((ctx: Ctx, attacker: Fighter, victim: Fighter, move: Types.Move, report: CombatRules.Report) -> ())?,
	onFollowUp: ((ctx: Ctx, fighter: Fighter, move: Types.Move, step: number) -> ())?,
	onProjectileEnd: ((ctx: Ctx, owner: Fighter, move: Types.Move, position: Vector3, hitAny: boolean) -> ())?,
}

export type Behavior = {
	moves: { [string]: MoveHooks },
	-- The fighter record is gone for good (KO cleanup, respawn, hero swap, leaving): drop any state about it.
	forget: ((fighter: Fighter) -> ())?,
	-- Test-only introspection (runtime leak checks).
	debugState: (() -> any)?,
}

return {}
