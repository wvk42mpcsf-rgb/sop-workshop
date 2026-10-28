--!strict
-- HEXCHARGE: plant hex chips, then pick the moment. Chips stick to the first fighter they hit or bounce off
-- walls up to twice and plant where they stop; pressing the chip skill again detonates every chip.
-- Original hero. (Lead Dev's Codex R050/R054 drop, stats matched to the roster; integrated by the lead.)
-- Behavior: src/server/Heroes/Hexcharge.luau (server-owned chip state, Shared/Logic/Charges).
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

-- One detonation hit per fighter per press, wherever their chips are (the box covers the blast radius).
local DETONATION: Types.Hit = {
	at = 0.05,
	damage = 6,
	stun = 0.45,
	knockback = 24,
	lift = 8,
	box = { x = 14, y = 8, z = 40, forward = 18 },
}

-- A chip-hit tag (value 0: a visible marker only, so the combo-cap search stays exact).
local CHIP_TAG: Types.Status = { kind = "Mark", duration = 2, value = 0 }

local hero: Types.Hero = {
	id = "Hexcharge",
	name = HeroNames.Hexcharge,
	role = "Trickster",
	tagline = "Plant a spark. Pick the moment.",
	difficulty = 2,
	walkSpeed = 17,
	weight = "Medium",
	tier = 2,
	motif = "Ember",
	palette = {
		primary = { 78, 55, 92 }, -- plum jacket
		secondary = { 42, 34, 62 },
		trim = { 188, 138, 206 },
		glow = { 255, 121, 75 }, -- hot chip orange
		skin = { 196, 153, 128 },
		aura = { 255, 151, 105 },
	},
	gear = {
		-- A bandolier of hex chips.
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.3, 2.2, 1.15 },
			offset = { 0, 0, 0 },
			rotation = { 0, 0, 35 },
			color = "secondary",
		},
		{
			attach = "UpperTorso",
			shape = "Cylinder",
			size = { 0.15, 0.45, 0.45 },
			offset = { -0.3, 0.3, -0.6 },
			rotation = { 0, 90, 0 },
			color = "glow",
			neon = true,
		},
		{
			attach = "UpperTorso",
			shape = "Cylinder",
			size = { 0.15, 0.45, 0.45 },
			offset = { 0.2, -0.1, -0.6 },
			rotation = { 0, 90, 0 },
			color = "glow",
			neon = true,
		},
		{ attach = "Head", shape = "Block", size = { 1.3, 0.25, 1.3 }, offset = { 0, 0.55, 0 }, color = "trim" },
	},
	m1 = Common.m1({
		prefix = "Hexcharge",
		names = { "Chip Jab", "Chip Jab", "Spark Sweep", "Flashpoint" },
		damage = { 3, 3, 3, 4 },
		speed = 0.98,
	}),
	skills = {
		{
			id = "Hexcharge.StickyChip",
			name = "Sticky Chip",
			kind = "Projectile",
			hint = "Throw a chip: it sticks to a fighter or bounces off walls (2x) and plants. Press again to detonate.",
			duration = 0.4,
			cooldown = 8,
			projectiles = {
				{
					at = 0.2,
					speed = 88,
					range = 38,
					radius = 1.4,
					damage = 5,
					stun = 0.35,
					wallBounces = 2,
					maxTargets = 1,
					onHit = CHIP_TAG,
				},
			},
			followUp = { presses = 1, window = 6, duration = 0.3, hits = { DETONATION } },
			effect = "StickyChip",
			glyph = "⬢",
		},
		{
			id = "Hexcharge.BounceBurst",
			name = "Bounce Burst",
			kind = "Projectile",
			hint = "A bouncing chip hops between up to 3 fighters.",
			duration = 0.45,
			cooldown = 10,
			projectiles = {
				{
					at = 0.22,
					speed = 82,
					range = 42,
					radius = 1.5,
					damage = 7,
					stun = 0.45,
					bounces = 2,
					maxTargets = 3,
				},
			},
			glyph = "↗",
		},
		{
			id = "Hexcharge.FuseFeint",
			name = "Spark Feint",
			kind = "Self",
			hint = "Fade for a moment and drop a chip at your feet (Sticky Chip detonates it).",
			duration = 0.3,
			cooldown = 11,
			selfStatus = { kind = "Fade", duration = 0.6 },
			effect = "FuseFeint",
			glyph = "~",
		},
		{
			id = "Hexcharge.Detonate",
			name = "Flash Burst",
			kind = "Melee",
			hint = "A compact burst all around you.",
			duration = 0.55,
			cooldown = 13,
			box = { x = 10, y = 7, z = 10, forward = 2 },
			hits = { { at = 0.32, damage = 11, stun = 0.6, knockback = 30, lift = 8 } },
			effect = "Detonate",
			glyph = "✹",
		},
	},
	surge = {
		name = "Chain Reaction",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Hexcharge.SurgeSticky",
				name = "Cluster Charge",
				kind = "Projectile",
				hint = "Scatter three sticky chips across a lane. Press again to detonate them all.",
				duration = 0.5,
				cooldown = 9,
				projectiles = {
					{
						at = 0.2,
						speed = 92,
						range = 40,
						radius = 1.5,
						damage = 5,
						stun = 0.35,
						count = 3,
						spread = 28,
						wallBounces = 2,
						maxTargets = 1,
						onHit = CHIP_TAG,
					},
				},
				followUp = { presses = 1, window = 6, duration = 0.3, hits = { DETONATION } },
				effect = "StickyChip",
				glyph = "⬢",
			},
			{
				id = "Hexcharge.SurgeBounce",
				name = "Pinball Chips",
				kind = "Projectile",
				hint = "Bouncing chips ricochet through a tight group.",
				duration = 0.5,
				cooldown = 11,
				projectiles = {
					{
						at = 0.2,
						speed = 90,
						range = 48,
						radius = 1.8,
						damage = 7,
						stun = 0.45,
						bounces = 3,
						maxTargets = 4,
					},
				},
				glyph = "↗",
			},
			{
				id = "Hexcharge.SurgeTrap",
				name = "Hexfield",
				kind = "Self",
				hint = "Arm a brief counter that bursts at the attacker.",
				duration = 0.3,
				cooldown = 13,
				selfStatus = { kind = "Counter", duration = 1.2, value = 8 },
				glyph = "⌁",
			},
			{
				id = "Hexcharge.SurgeDetonate",
				name = "Grand Hex",
				kind = "Melee",
				hint = "A bright, bounded blast ends the setup.",
				duration = 0.9,
				cooldown = 16,
				box = { x = 13, y = 8, z = 13, forward = 2 },
				hits = { { at = 0.58, damage = 24, stun = 0.8, knockback = 44, lift = 18, ragdoll = 1, ender = true } },
				glyph = "✺",
			},
		},
	},
	counters = {
		strong = "Predictable approaches into a prepared lane.",
		weak = "Mobile fighters who leave before chips can chain.",
	},
}

return table.freeze(hero)
