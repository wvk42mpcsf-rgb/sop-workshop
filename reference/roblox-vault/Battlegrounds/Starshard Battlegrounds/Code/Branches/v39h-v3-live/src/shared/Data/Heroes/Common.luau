--!strict
-- Shared building blocks for hero data: the standard 4-hit M1 chain and its launcher/slam extenders.
-- Heroes call `Common.m1` with their own names, damage and boxes, so frame data stays consistent across
-- the roster and the true-combo test (tests/ComboCap.spec.luau) can reason about every hero the same way.
local Config = require("../../Config")
local Types = require("../Types")

type Move = Types.Move
type Box = Types.Box

export type M1Options = {
	prefix: string, -- move id prefix, e.g. "Shield" (the stable hero id)
	names: { string }, -- display names for hits 1..4
	damage: { number }?, -- per hit; default 3, 3, 3, 4
	box: Box?, -- default reach box
	speed: number?, -- 1 = standard timing; 1.15 = 15% slower
	finisherArmor: number?, -- armor during the last two hits (heavy heroes)
}

local Common = {}

Common.defaultBox = table.freeze({ x = 5, y = 6, z = 6, forward = 3.5 }) :: Box

function Common.m1(options: M1Options): Types.M1Set
	local damage = options.damage or { 3, 3, 3, 4 }
	local box = options.box or Common.defaultBox
	local pace = options.speed or 1
	local chain: { Move } = {}
	for index = 1, #damage do
		local last = index == #damage
		local move: Move = {
			id = `{options.prefix}.M1.{index}`,
			name = options.names[index] or `Strike {index}`,
			kind = "Melee",
			hint = if last then "Chain finisher: knocks back and ragdolls." else "Light attack.",
			duration = (if last then 0.5 else 0.32) * pace,
			cooldown = if last then 0.9 else 0,
			box = box,
			hits = {
				if last
					then {
						at = 0.16 * pace,
						damage = damage[index],
						stun = 0,
						knockback = Config.Stun.M1FinisherKnockback,
						lift = Config.Stun.M1FinisherLift,
						ragdoll = Config.Stun.M1Finisher,
					}
					else { at = 0.12 * pace, damage = damage[index], stun = Config.Stun.M1 },
			},
			armor = if options.finisherArmor and index >= #damage - 1 then options.finisherArmor else nil,
			glyph = "M1",
		}
		table.insert(chain, move)
	end
	return {
		chain = chain,
		launcher = {
			id = `{options.prefix}.M1.Launcher`,
			name = "Launcher",
			kind = "Melee",
			hint = "Hold Jump on the 4th hit: launches the target upward.",
			duration = 0.45 * pace,
			cooldown = 0.9,
			box = box,
			hits = { { at = 0.15 * pace, damage = 4, stun = 0.9, lift = 58 } },
			glyph = "M1",
		},
		slam = {
			id = `{options.prefix}.M1.Slam`,
			name = "Downslam",
			kind = "Melee",
			hint = "4th hit while airborne: slams through blocks. One slam per knockdown: a second slam deals damage only.",
			duration = 0.45 * pace,
			cooldown = 0.9,
			unblockable = true,
			box = { x = box.x + 1, y = box.y + 2, z = box.z, forward = box.forward, up = -1.5 },
			hits = { { at = 0.15 * pace, damage = 4, stun = 0, ragdoll = 0.8, knockback = 10, downslam = true } },
			glyph = "M1",
		},
	}
end

-- Evenly spaced multi-hit helper for barrages: `count` hits from `first` seconds, `gap` apart.
function Common.barrage(count: number, first: number, gap: number, damage: number, stun: number): { Types.Hit }
	local hits: { Types.Hit } = {}
	for index = 1, count do
		table.insert(hits, { at = first + (index - 1) * gap, damage = damage, stun = stun })
	end
	return hits
end

-- A skill hit with the R029 defaults (0.55 s hitstun, 35 studs/s knockback) unless overridden.
function Common.skillHit(at: number, damage: number, overrides: { [string]: any }?): Types.Hit
	local hit: Types.Hit = {
		at = at,
		damage = damage,
		stun = Config.Stun.SkillDefault,
		knockback = Config.Stun.SkillKnockbackDefault,
	}
	if overrides then
		for key, value in overrides do
			(hit :: any)[key] = value
		end
	end
	return hit
end

return table.freeze(Common)
