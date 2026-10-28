--!strict
-- STEEL GENIUS: a flying tech-suit blaster (roster homage pass, 2026-10-23). Archetype: "armored tech genius
-- with palm blasters". Original look: gunmetal and brushed-white plates with teal light lines, a square chest
-- vent and boxy shoulder pods. Never red-and-gold, never a round chest light. No behavior module needed.
-- v2 look (R416, Claude's hero avatar redesign 2026-10-24; supersedes any look described above): deep-crimson
-- armour with gunmetal faceplate, chest plate, shoulder pods and hands, lit eye slit, lit SQUARE chest vent. Never
-- gold, never a round or triangular chest light. Higher IP risk: the safer one-line palette swap is in the vault
-- notes (Code/Branches/v41-hero-looks-v2).
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local hero: Types.Hero = {
	id = "Steel",
	name = HeroNames.Steel,
	role = "Blaster",
	tagline = "Built it last night. Testing it now.",
	difficulty = 2,
	walkSpeed = 17,
	weight = "Medium",
	tier = 2,
	motif = "Prism",
	palette = {
		primary = { 150, 32, 40 },
		secondary = { 60, 64, 74 },
		trim = { 200, 206, 214 },
		glow = { 120, 226, 255 },
		skin = { 200, 156, 120 },
		aura = { 170, 255, 240 },
	},
	gear = {
		{
			attach = "Head",
			shape = "Block",
			size = { 1.32, 1.32, 1.32 },
			offset = { 0, 0.02, 0.02 },
			color = "primary",
		},
		{
			attach = "Head",
			shape = "Block",
			size = { 1, 0.9, 0.08 },
			offset = { 0, -0.08, -0.68 },
			color = "secondary",
		},
		{
			attach = "Head",
			shape = "Block",
			size = { 0.8, 0.12, 0.06 },
			offset = { 0, 0.12, -0.73 },
			color = "glow",
			neon = true,
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.62, 0.62, 0.08 },
			offset = { 0, 0.25, -0.55 },
			color = "glow",
			neon = true,
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 1.4, 1.4, 0.1 },
			offset = { 0, 0.1, -0.52 },
			color = "secondary",
		},
		{
			attach = "RightUpperArm",
			shape = "Block",
			size = { 1.3, 0.8, 1.3 },
			offset = { 0.12, 0.3, 0 },
			color = "secondary",
		},
		{
			attach = "LeftUpperArm",
			shape = "Block",
			size = { 1.3, 0.8, 1.3 },
			offset = { -0.12, 0.3, 0 },
			color = "secondary",
		},
		{
			attach = "RightLowerArm",
			shape = "Block",
			size = { 1.12, 0.85, 1.12 },
			offset = { 0, -0.05, 0 },
			color = "primary",
		},
		{
			attach = "LeftLowerArm",
			shape = "Block",
			size = { 1.12, 0.85, 1.12 },
			offset = { 0, -0.05, 0 },
			color = "primary",
		},
		{
			attach = "RightHand",
			shape = "Block",
			size = { 1.06, 0.46, 1.06 },
			offset = { 0, 0, 0 },
			color = "secondary",
		},
		{
			attach = "LeftHand",
			shape = "Block",
			size = { 1.06, 0.46, 1.06 },
			offset = { 0, 0, 0 },
			color = "secondary",
		},
		{
			attach = "RightLowerLeg",
			shape = "Block",
			size = { 1.08, 0.7, 1.08 },
			offset = { 0, -0.15, 0 },
			color = "primary",
		},
		{
			attach = "LeftLowerLeg",
			shape = "Block",
			size = { 1.08, 0.7, 1.08 },
			offset = { 0, -0.15, 0 },
			color = "primary",
		},
	},
	m1 = Common.m1({
		prefix = "Steel",
		names = { "Gauntlet Jab", "Gauntlet Jab", "Servo Hook", "Pulse Knuckle" },
		speed = 0.98,
	}),
	skills = {
		{
			id = "Steel.PalmPulse",
			name = "Palm Pulse",
			kind = "Projectile",
			hint = "A quick pulse blast from the palm.",
			duration = 0.35,
			cooldown = 6,
			projectiles = {
				{ at = 0.14, speed = 110, range = 70, radius = 1.8, damage = 7, stun = 0.55, knockback = 10 },
			},
			glyph = "✦",
		},
		{
			id = "Steel.ThrusterHover",
			name = "Thruster Hover",
			kind = "Self",
			hint = "Boot thrusters: hover in the air for 2.5 s.",
			duration = 0.2,
			cooldown = 12,
			selfStatus = { kind = "Hover", duration = 2.5 },
			glyph = "⇡",
		},
		{
			id = "Steel.MicroSwarm",
			name = "Micro Swarm",
			kind = "Projectile",
			hint = "Shoulder pods fire four little darts in a fan.",
			duration = 0.45,
			cooldown = 10,
			projectiles = {
				{ at = 0.2, speed = 85, range = 55, radius = 1.6, damage = 3.5, stun = 0.4, count = 4, spread = 36 },
			},
			glyph = "⁂",
		},
		{
			id = "Steel.BoosterRam",
			name = "Booster Ram",
			kind = "Rush",
			hint = "Thrusters on full: ram forward. Breaks guard.",
			duration = 0.65,
			cooldown = 12,
			rush = 18,
			guardBreak = true,
			armor = 0.3,
			box = { x = 6, y = 6, z = 5, forward = 3 },
			hits = { { at = 0.3, damage = 10, stun = 0, knockback = 50, lift = 12, ragdoll = 0.8 } },
			glyph = "»",
		},
	},
	surge = {
		name = "Max Output", -- names-r1: was "Overclock" (Talonix's Surge name)
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Steel.FocusBeam",
				name = "Focus Beam",
				kind = "Projectile",
				hint = "Both palms together: a long beam that passes through everyone in line.",
				duration = 0.6,
				cooldown = 14,
				projectiles = {
					{
						at = 0.3,
						speed = 160,
						range = 80,
						radius = 3,
						damage = 14,
						stun = 0,
						knockback = 30,
						lift = 18,
						ragdoll = 0.9,
						pierce = true,
					},
				},
				glyph = "═",
			},
			{
				id = "Steel.PlateUp",
				name = "Plate Up",
				kind = "Self",
				hint = "Extra plates snap on: absorb 30 damage for 4 s.",
				duration = 0.25,
				cooldown = 14,
				selfStatus = { kind = "Shield", duration = 4, value = 30 },
				glyph = "▣",
			},
			{
				id = "Steel.SwarmVolley",
				name = "Swarm Volley",
				kind = "Projectile",
				hint = "Six darts fan out wide.",
				duration = 0.5,
				cooldown = 9,
				projectiles = {
					{ at = 0.2, speed = 90, range = 55, radius = 1.6, damage = 3, stun = 0.35, count = 6, spread = 50 },
				},
				glyph = "⁂",
			},
			{
				id = "Steel.SkyfallStrike",
				name = "Skyfall Strike",
				kind = "Melee",
				hint = "Rocket up and crash down fist-first. Breaks guard.",
				duration = 1.0,
				cooldown = 20,
				rush = 10,
				guardBreak = true,
				box = { x = 16, y = 8, z = 16, forward = 3 },
				hits = { { at = 0.7, damage = 22, stun = 0, knockback = 35, lift = 48, ragdoll = 1.2, ender = true } },
				glyph = "✹",
			},
		},
	},
	counters = {
		strong = "Bruisers: hover out of reach and pulse them down.",
		weak = "Reflectors: shields send the pulses back.",
	},
}

return table.freeze(hero)
