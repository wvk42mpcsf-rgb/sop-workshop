--!strict
-- RIFT SAGE: a cosmic-star controller (roster homage pass, 2026-10-23). Archetype: "master of space-bending
-- star energy". Kid-safe: star-chart light and gravity, never spells, chants, summoned spirits or dark magic.
-- Original look: ivory and teal-slate robes, brass trim, a floating star-compass orb. No cape or cloak, no
-- amulet, no orange spark circles. No behavior module needed.
-- v2 look (R416, Claude's hero avatar redesign 2026-10-24; supersedes any look described above): deep-blue high-
-- collar coat, gold sash and belt, coat tail, floating star-compass orb with 2 rings. No cloak, no amulet, no
-- orange spell circles.
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local ORBIT_SLOW: Types.Status = { kind = "Slow", duration = 1.5, value = 0.3 }

local hero: Types.Hero = {
	id = "Rift",
	name = HeroNames.Rift,
	role = "Controller",
	tagline = "Fold the arena. Read the stars.",
	difficulty = 3,
	walkSpeed = 16,
	weight = "Light",
	tier = 2,
	motif = "Prism",
	palette = {
		primary = { 34, 52, 112 },
		secondary = { 30, 30, 40 },
		trim = { 196, 160, 92 },
		glow = { 160, 170, 255 },
		skin = { 190, 140, 112 },
		aura = { 214, 220, 255 },
	},
	gear = {
		{
			attach = "Head",
			shape = "Block",
			size = { 1.26, 0.4, 1.26 },
			offset = { 0, 0.46, 0.05 },
			color = "secondary",
		},
		{
			attach = "UpperTorso",
			shape = "Wedge",
			size = { 0.6, 0.9, 0.5 },
			offset = { 0.7, 1, 0.2 },
			rotation = { 0, 0, -12 },
			color = "primary",
		},
		{
			attach = "UpperTorso",
			shape = "Wedge",
			size = { 0.6, 0.9, 0.5 },
			offset = { -0.7, 1, 0.2 },
			rotation = { 0, 0, 12 },
			color = "primary",
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.3, 1.6, 0.08 },
			offset = { 0.3, 0, -0.53 },
			rotation = { 0, 0, -12 },
			color = "trim",
		},
		{ attach = "LowerTorso", shape = "Block", size = { 2.06, 0.3, 1.06 }, offset = { 0, 0.06, 0 }, color = "trim" },
		{
			attach = "LowerTorso",
			shape = "Block",
			size = { 2.05, 1.6, 0.12 },
			offset = { 0, -0.85, 0.55 },
			color = "primary",
		},
		{
			attach = "LeftHand",
			shape = "Ball",
			size = { 0.9, 0.9, 0.9 },
			offset = { 0, 0.2, -0.9 },
			color = "glow",
			transparency = 0.35,
		},
		{
			attach = "LeftHand",
			shape = "Cylinder",
			size = { 0.08, 1.3, 1.3 },
			offset = { 0, 0.2, -0.9 },
			rotation = { 0, 0, 90 },
			color = "trim",
		},
		{
			attach = "LeftHand",
			shape = "Cylinder",
			size = { 0.08, 1.2, 1.2 },
			offset = { 0, 0.2, -0.9 },
			rotation = { 90, 0, 0 },
			color = "glow",
			neon = true,
		},
	},
	m1 = Common.m1({
		prefix = "Rift",
		names = { "Palm Strike", "Palm Strike", "Rift Snap", "Star Push" },
	}),
	skills = {
		{
			id = "Rift.OrbitSnare",
			name = "Orbit Snare",
			kind = "Projectile",
			hint = "A slow star that drags its target's feet (slows for 1.5 s).",
			duration = 0.4,
			cooldown = 9,
			projectiles = {
				{ at = 0.15, speed = 60, range = 50, radius = 3, damage = 5, stun = 0.7, onHit = ORBIT_SLOW },
			},
			glyph = "✧",
		},
		{
			id = "Rift.RiftPull",
			name = "Rift Pull",
			kind = "Melee",
			hint = "Fold the space ahead: yanks a far target right up to you.",
			duration = 0.6,
			cooldown = 11,
			box = { x = 6, y = 6, z = 20, forward = 12 },
			hits = { { at = 0.35, damage = 6, stun = 0.6, pull = 30 } },
			glyph = "⇲",
		},
		{
			id = "Rift.StarLattice",
			name = "Star Lattice",
			kind = "Self",
			hint = "A lattice of starlight for 1.5 s: projectiles bounce back at their thrower.",
			duration = 0.25,
			cooldown = 12,
			selfStatus = { kind = "Reflect", duration = 1.5 },
			glyph = "⬡",
		},
		{
			id = "Rift.PhaseShift",
			name = "Phase Shift",
			kind = "Self",
			hint = "Slip half out of sight for 2 s (ends when you attack).",
			duration = 0.2,
			cooldown = 14,
			selfStatus = { kind = "Fade", duration = 2 },
			glyph = "◌",
		},
	},
	surge = {
		name = "Star Chart",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Rift.Starfall",
				name = "Starfall",
				kind = "Projectile",
				hint = "Five falling stars fan out.",
				duration = 0.5,
				cooldown = 9,
				projectiles = {
					{ at = 0.2, speed = 70, range = 55, radius = 2, damage = 4, stun = 0.45, count = 5, spread = 40 },
				},
				glyph = "✧",
			},
			{
				id = "Rift.Stillpoint",
				name = "Stillpoint",
				kind = "Melee",
				hint = "Freeze the space around you: everyone close is held in place.",
				duration = 0.6,
				cooldown = 12,
				box = { x = 16, y = 8, z = 16, forward = 0 },
				hits = { { at = 0.3, damage = 8, stun = 1.0 } },
				glyph = "◎",
			},
			{
				id = "Rift.ConstellationWard",
				name = "Constellation Ward",
				kind = "Self",
				hint = "A shell of stars absorbs 35 damage for 4 s.",
				duration = 0.25,
				cooldown = 14,
				selfStatus = { kind = "Shield", duration = 4, value = 35 },
				glyph = "⬡",
			},
			{
				id = "Rift.RiftCollapse",
				name = "Rift Collapse",
				kind = "Melee",
				hint = "Crush the space ahead into a single bright point. Breaks guard.",
				duration = 1.0,
				cooldown = 20,
				guardBreak = true,
				box = { x = 16, y = 10, z = 16, forward = 8 },
				hits = { { at = 0.7, damage = 22, stun = 0, knockback = 35, lift = 45, ragdoll = 1.2, ender = true } },
				glyph = "✹",
			},
		},
	},
	counters = {
		strong = "Blasters: Star Lattice sends their shots home.",
		weak = "Bruisers who close in fast: light frame, low armor.",
	},
}

return table.freeze(hero)
