--!strict
-- RUBBLEFIST: a friendly mossy granite strongman. Slow, heavy, hard to interrupt.
-- Original hero (inspired only by the "rock strongman" archetype). Behavior: src/server/Heroes/Stone.luau
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local hero: Types.Hero = {
	id = "Stone",
	name = HeroNames.Stone,
	role = "Bruiser",
	tagline = "Gentle giant. Mostly.",
	difficulty = 1,
	walkSpeed = 14,
	weight = "Heavy",
	tier = 0,
	motif = "Stone",
	palette = {
		primary = { 108, 112, 98 }, -- granite
		secondary = { 58, 82, 120 }, -- denim overalls
		trim = { 140, 150, 120 }, -- mossy stone
		glow = { 112, 226, 173 }, -- jade-mint fissure glow
		skin = { 118, 120, 104 },
		aura = { 201, 180, 138 }, -- approved concept color (VFX Mockups/Starter Auras.html)
	},
	gear = {
		-- Boulder shoulders and fists.
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 1.3, 1.1, 1.4 },
			offset = { -1.2, 0.6, 0 },
			rotation = { 10, 0, 15 },
			color = "trim",
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 1.3, 1.1, 1.4 },
			offset = { 1.2, 0.6, 0 },
			rotation = { -10, 0, -15 },
			color = "trim",
		},
		{ attach = "LeftHand", shape = "Ball", size = { 1.7, 1.7, 1.7 }, offset = { 0, -0.2, 0 }, color = "primary" },
		{ attach = "RightHand", shape = "Ball", size = { 1.7, 1.7, 1.7 }, offset = { 0, -0.2, 0 }, color = "primary" },
		-- Glowing cracks.
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.12, 1.4, 1.12 },
			offset = { 0.35, 0, 0 },
			rotation = { 0, 0, 20 },
			color = "glow",
			neon = true,
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.12, 0.9, 1.12 },
			offset = { -0.45, 0.2, 0 },
			rotation = { 0, 0, -30 },
			color = "glow",
			neon = true,
		},
		{
			attach = "Head",
			shape = "Block",
			size = { 1.25, 0.12, 1.25 },
			offset = { 0, 0.25, 0 },
			color = "glow",
			neon = true,
		},
		-- A big friendly underbite.
		{ attach = "Head", shape = "Block", size = { 1.0, 0.35, 0.4 }, offset = { 0, -0.4, -0.5 }, color = "trim" },
	},
	m1 = Common.m1({
		prefix = "Stone",
		names = { "Rock Jab", "Rock Jab", "Boulder Swing", "Landslide Punch" },
		damage = { 4, 4, 4, 5 },
		box = { x = 6, y = 6, z = 6.5, forward = 3.8 },
		speed = 1.15,
		finisherArmor = 0.3,
	}),
	skills = {
		{
			id = "Stone.BoulderLob",
			name = "Boulder Lob",
			kind = "Projectile",
			hint = "Lob a heavy boulder.",
			duration = 0.6,
			cooldown = 11,
			projectiles = {
				{ at = 0.35, speed = 55, range = 55, radius = 3.4, damage = 10, stun = 0.7, knockback = 30 },
			},
			glyph = "●",
		},
		{
			id = "Stone.GroundPound",
			name = "Ground Pound",
			kind = "Melee",
			hint = "Pound the ground. Breaks guard.",
			duration = 0.75,
			cooldown = 12,
			guardBreak = true,
			armor = 0.3,
			box = { x = 14, y = 6, z = 14, forward = 2, up = -1 },
			hits = { { at = 0.4, damage = 10, stun = 0.8, lift = 22 } },
			glyph = "▼",
		},
		{
			id = "Stone.RockRoll",
			name = "Rock Roll",
			kind = "Rush",
			hint = "Curl up and roll into someone.",
			duration = 0.6,
			cooldown = 9,
			rush = 22,
			armor = 0.3,
			box = { x = 6, y = 6, z = 6, forward = 2 },
			hits = { { at = 0.35, damage = 9, stun = 0, knockback = 46, lift = 12, ragdoll = 0.8 } },
			glyph = "◉",
		},
		{
			id = "Stone.BigHug",
			name = "Big Hug",
			kind = "Grab",
			hint = "Grab, squeeze and toss. Can't be blocked.",
			duration = 0.9,
			cooldown = 15,
			unblockable = true,
			box = { x = 5, y = 6, z = 5, forward = 3 },
			hits = { { at = 0.3, damage = 12, stun = 0, knockback = 40, lift = 26, ragdoll = 1.0 } },
			glyph = "♥",
		},
	},
	surge = {
		name = "Landslide",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Stone.QuakeLine",
				name = "Quake Line",
				kind = "Melee",
				hint = "Send a quake line rolling forward.",
				duration = 0.75,
				cooldown = 10,
				box = { x = 6, y = 6, z = 30, forward = 15, up = -1 },
				hits = { { at = 0.45, damage = 14, stun = 0, lift = 40, ragdoll = 1.0 } },
				glyph = "≋",
			},
			{
				id = "Stone.MountainToss",
				name = "Mountain Toss",
				kind = "Grab",
				hint = "Grab and throw them over the horizon. Can't be blocked.",
				duration = 1.0,
				cooldown = 14,
				unblockable = true,
				box = { x = 5, y = 6, z = 5, forward = 3 },
				hits = { { at = 0.3, damage = 20, stun = 0, knockback = 60, lift = 45, ragdoll = 1.2, ender = true } },
				glyph = "♥",
			},
			{
				id = "Stone.RubbleRain",
				name = "Rubble Rain",
				kind = "Projectile",
				hint = "Hurl a spray of rubble.",
				duration = 0.55,
				cooldown = 9,
				projectiles = {
					{
						at = 0.25,
						speed = 60,
						range = 50,
						radius = 2.4,
						damage = 4,
						stun = 0.45,
						count = 5,
						spread = 40,
					},
				},
				glyph = "●",
			},
			{
				id = "Stone.PebbleShield",
				name = "Pebble Shield",
				kind = "Self",
				hint = "Orbiting pebbles absorb 30 damage for 6 s.",
				duration = 0.3,
				cooldown = 18,
				selfStatus = { kind = "Shield", duration = 6, value = 30 },
				glyph = "◍",
			},
		},
	},
	counters = {
		strong = "Strikers: armor on his heavy hits trades well.",
		weak = "Controllers who pull, slow and keep him at range.",
	},
}

return table.freeze(hero)
