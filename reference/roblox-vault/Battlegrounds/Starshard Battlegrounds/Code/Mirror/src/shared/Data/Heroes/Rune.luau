--!strict
-- RUNE EMPEROR: an armored villain-king (roster homage pass, 2026-10-23). Archetype: "armored tyrant-genius who
-- mixes tech with rune energy". Kid-safe: tech-rune force fields and blasts, never dark magic or worship.
-- Original look: obsidian-violet and gunmetal plate, bronze trim, an open crown helm with an amber visor slit.
-- No cloak or hood (no green anywhere), no silver face mask. No behavior module needed.
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local hero: Types.Hero = {
	id = "Rune",
	name = HeroNames.Rune,
	role = "Controller",
	tagline = "Every arena is my throne room.",
	difficulty = 3,
	walkSpeed = 15,
	weight = "Heavy",
	tier = 3,
	motif = "Ember",
	palette = {
		primary = { 52, 40, 72 }, -- obsidian violet
		secondary = { 46, 48, 56 }, -- gunmetal
		trim = { 176, 128, 72 }, -- bronze
		glow = { 255, 176, 64 }, -- amber rune light
		skin = { 150, 110, 90 },
		aura = { 255, 214, 150 },
	},
	gear = {
		-- Open crown helm with an amber visor slit, squared pauldrons, a chest plate and a floating rune tablet.
		{ attach = "Head", shape = "Block", size = { 1.3, 0.35, 1.3 }, offset = { 0, 0.55, 0 }, color = "trim" },
		{
			attach = "Head",
			shape = "Wedge",
			size = { 0.25, 0.5, 0.4 },
			offset = { 0, 0.95, -0.4 },
			color = "trim",
		},
		{
			attach = "Head",
			shape = "Block",
			size = { 1.0, 0.12, 0.2 },
			offset = { 0, 0.15, -0.55 },
			color = "glow",
			neon = true,
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.9, 0.6, 1.2 },
			offset = { -1.45, 0.75, 0 },
			color = "trim",
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.9, 0.6, 1.2 },
			offset = { 1.45, 0.75, 0 },
			color = "trim",
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 1.6, 1.2, 0.2 },
			offset = { 0, 0, -0.55 },
			color = "secondary",
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.9, 1.2, 0.12 },
			offset = { -1.8, 1.4, 0.4 },
			rotation = { 0, 0, 15 },
			color = "glow",
			neon = true,
			transparency = 0.3,
		},
	},
	m1 = Common.m1({
		prefix = "Rune",
		names = { "Gauntlet Smash", "Gauntlet Smash", "Rune Knuckle", "Decree Blow" },
		speed = 1.12,
		finisherArmor = 0.3,
	}),
	skills = {
		{
			id = "Rune.RuneBolt",
			name = "Rune Bolt",
			kind = "Projectile",
			hint = "A heavy bolt of amber rune energy.",
			duration = 0.45,
			cooldown = 7,
			projectiles = {
				{ at = 0.18, speed = 95, range = 65, radius = 2, damage = 8, stun = 0.6, knockback = 12 },
			},
			glyph = "✦",
		},
		{
			id = "Rune.ForceAegis",
			name = "Force Aegis",
			kind = "Self",
			hint = "A rune force field absorbs 25 damage for 3 s.",
			duration = 0.25,
			cooldown = 13,
			selfStatus = { kind = "Shield", duration = 3, value = 25 },
			glyph = "⬢",
		},
		{
			id = "Rune.EdictWave",
			name = "Edict Wave",
			kind = "Melee",
			hint = "Slam the gauntlet down: a ring of force shoves everyone back.",
			duration = 0.7,
			cooldown = 13,
			box = { x = 14, y = 6, z = 14, forward = 2 },
			hits = { { at = 0.4, damage = 9, stun = 0, knockback = 34, lift = 10, ragdoll = 0.7 } },
			glyph = "◎",
		},
		{
			id = "Rune.RoyalGrip",
			name = "Royal Grip",
			kind = "Grab",
			hint = "Seize, lift and hurl. Can't be blocked.",
			duration = 0.85,
			cooldown = 15,
			unblockable = true,
			box = { x = 5, y = 6, z = 5, forward = 3 },
			hits = { { at = 0.3, damage = 11, stun = 0, knockback = 36, lift = 26, ragdoll = 1.0 } },
			glyph = "✋",
		},
	},
	surge = {
		name = "Rune Crown",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Rune.RuneStorm",
				name = "Rune Storm",
				kind = "Projectile",
				hint = "Five rune bolts fan out.",
				duration = 0.5,
				cooldown = 9,
				projectiles = {
					{ at = 0.2, speed = 85, range = 60, radius = 2, damage = 4, stun = 0.45, count = 5, spread = 50 },
				},
				glyph = "✦",
			},
			{
				id = "Rune.EmperorsWill",
				name = "Emperor's Will",
				kind = "Self",
				hint = "For 2 s, the armor shrugs off 80% of every hit.",
				duration = 0.2,
				cooldown = 14,
				selfStatus = { kind = "Armor", duration = 2, value = 0.8 },
				glyph = "⛨",
			},
			{
				id = "Rune.GlyphBeam",
				name = "Glyph Beam",
				kind = "Projectile",
				hint = "A wide rune beam that passes through everyone in line.",
				duration = 0.6,
				cooldown = 14,
				projectiles = {
					{
						at = 0.3,
						speed = 150,
						range = 75,
						radius = 3,
						damage = 14,
						stun = 0,
						knockback = 30,
						lift = 16,
						ragdoll = 0.9,
						pierce = true,
					},
				},
				glyph = "═",
			},
			{
				id = "Rune.FinalEdict",
				name = "Final Edict",
				kind = "Melee",
				hint = "A crushing rune slam that shakes the arena. Breaks guard.",
				duration = 1.0,
				cooldown = 20,
				rush = 8,
				guardBreak = true,
				box = { x = 18, y = 9, z = 18, forward = 3 },
				hits = { { at = 0.7, damage = 23, stun = 0, knockback = 35, lift = 50, ragdoll = 1.2, ender = true } },
				glyph = "✹",
			},
		},
	},
	counters = {
		strong = "Blasters: Force Aegis eats their chip damage.",
		weak = "Speedsters: slow wind-ups and a heavy frame.",
	},
}

return table.freeze(hero)
