--!strict
-- RIFT SAGE: a cosmic-star controller (roster homage pass, 2026-10-23). Archetype: "master of space-bending
-- star energy". Kid-safe: star-chart light and gravity, never spells, chants, summoned spirits or dark magic.
-- Original look: ivory and teal-slate robes, brass trim, a floating star-compass orb. No cape or cloak, no
-- amulet, no orange spark circles. No behavior module needed.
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
		primary = { 226, 222, 208 }, -- ivory robe
		secondary = { 44, 86, 96 }, -- teal-slate
		trim = { 196, 160, 92 }, -- brass
		glow = { 160, 170, 255 }, -- periwinkle starlight
		skin = { 170, 120, 92 },
		aura = { 214, 220, 255 },
	},
	gear = {
		-- High collar, a floating star-compass orb over the shoulder and a light panel on the left hand.
		{ attach = "UpperTorso", shape = "Block", size = { 2.1, 0.7, 1.2 }, offset = { 0, 0.95, 0.1 }, color = "trim" },
		{
			attach = "UpperTorso",
			shape = "Ball",
			size = { 0.7, 0.7, 0.7 },
			offset = { 1.5, 1.6, 0.3 },
			color = "glow",
			neon = true,
		},
		{
			attach = "LeftHand",
			shape = "Block",
			size = { 1.4, 1.4, 0.1 },
			offset = { 0, -0.2, -0.6 },
			color = "glow",
			neon = true,
			transparency = 0.45,
		},
		{ attach = "LowerTorso", shape = "Block", size = { 2.1, 0.25, 1.15 }, offset = { 0, 0.3, 0 }, color = "trim" },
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
