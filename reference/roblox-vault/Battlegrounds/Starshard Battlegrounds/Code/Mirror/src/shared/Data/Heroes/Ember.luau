--!strict
-- CINDERSTREAK: a sporty fire-flyer. Fast, light, pokes from range and dives in.
-- Original hero (inspired only by the "fire flight" archetype). Behavior: src/server/Heroes/Ember.luau
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local hero: Types.Hero = {
	id = "Ember",
	name = HeroNames.Ember,
	role = "Speedster",
	tagline = "Catch me if you can. You can't.",
	difficulty = 2,
	walkSpeed = 19,
	weight = "Light",
	tier = 0,
	motif = "Ember",
	palette = {
		primary = { 236, 104, 34 }, -- sporty orange jumpsuit
		secondary = { 44, 40, 52 }, -- charcoal panels
		trim = { 255, 226, 120 },
		glow = { 255, 104, 61 }, -- ember orange
		skin = { 186, 128, 92 },
		aura = { 255, 194, 122 }, -- approved concept color (VFX Mockups/Starter Auras.html)
	},
	gear = {
		-- Flame-swept hair (neon wedges; the aura particles add flicker on top).
		{
			attach = "Head",
			shape = "Wedge",
			size = { 1.2, 0.8, 1.3 },
			offset = { 0, 0.75, 0.1 },
			rotation = { 0, 180, 0 },
			color = "glow",
			neon = true,
		},
		{
			attach = "Head",
			shape = "Wedge",
			size = { 0.8, 0.6, 0.9 },
			offset = { 0, 1.05, 0.4 },
			rotation = { 0, 180, 0 },
			color = "trim",
			neon = true,
		},
		-- Racing stripes and ember cuffs.
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.35, 1.7, 1.12 },
			offset = { 0, 0, 0 },
			color = "trim",
			neon = true,
		},
		{
			attach = "LeftHand",
			shape = "Ball",
			size = { 1.0, 1.0, 1.0 },
			offset = { 0, 0, 0 },
			color = "glow",
			neon = true,
			transparency = 0.25,
		},
		{
			attach = "RightHand",
			shape = "Ball",
			size = { 1.0, 1.0, 1.0 },
			offset = { 0, 0, 0 },
			color = "glow",
			neon = true,
			transparency = 0.25,
		},
		{
			attach = "LeftFoot",
			shape = "Block",
			size = { 1.05, 0.3, 1.2 },
			offset = { 0, -0.2, 0 },
			color = "glow",
			neon = true,
		},
		{
			attach = "RightFoot",
			shape = "Block",
			size = { 1.05, 0.3, 1.2 },
			offset = { 0, -0.2, 0 },
			color = "glow",
			neon = true,
		},
	},
	m1 = Common.m1({
		prefix = "Ember",
		names = { "Spark Jab", "Spark Jab", "Ember Hook", "Flare Kick" },
		speed = 0.92,
	}),
	skills = {
		{
			id = "Ember.EmberShot",
			name = "Ember Shot",
			kind = "Projectile",
			hint = "Flick three quick embers.",
			duration = 0.4,
			cooldown = 7,
			projectiles = {
				{ at = 0.12, speed = 110, range = 70, radius = 1.8, damage = 4, stun = 0.35, count = 3, spread = 12 },
			},
			glyph = "✦",
		},
		{
			id = "Ember.BlazeDash",
			name = "Blaze Dash",
			kind = "Rush",
			hint = "Streak forward in flame, knocking aside anyone in the way.",
			duration = 0.5,
			cooldown = 9,
			rush = 22,
			box = { x = 5, y = 6, z = 8, forward = 2 },
			hits = { { at = 0.22, damage = 9, stun = 0.6, knockback = 34 } },
			glyph = "»",
		},
		{
			id = "Ember.FlareHover",
			name = "Flare Hover",
			kind = "Self",
			hint = "Hover in the air for 3 s.",
			duration = 0.2,
			cooldown = 10,
			selfStatus = { kind = "Hover", duration = 3 },
			glyph = "▲",
		},
		{
			id = "Ember.CometDive",
			name = "Comet Dive",
			kind = "Rush",
			hint = "Dive like a comet and burst on landing.",
			duration = 0.75,
			cooldown = 13,
			rush = 18,
			box = { x = 12, y = 8, z = 12, forward = 2 },
			hits = { { at = 0.45, damage = 12, stun = 0, knockback = 30, lift = 36, ragdoll = 1.0 } },
			glyph = "☄",
		},
	},
	surge = {
		name = "Wildfire",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Ember.EmberRain",
				name = "Ember Rain",
				kind = "Projectile",
				hint = "A wide fan of six embers.",
				duration = 0.5,
				cooldown = 8,
				projectiles = {
					{
						at = 0.15,
						speed = 100,
						range = 70,
						radius = 2,
						damage = 3.5,
						stun = 0.4,
						count = 6,
						spread = 50,
					},
				},
				glyph = "✦",
			},
			{
				id = "Ember.FireRing",
				name = "Fire Ring",
				kind = "Melee",
				hint = "A ring of flame bursts out around you.",
				duration = 0.55,
				cooldown = 10,
				box = { x = 16, y = 8, z = 16, forward = 0 },
				hits = { { at = 0.3, damage = 11, stun = 0, knockback = 55, lift = 20, ragdoll = 0.8 } },
				glyph = "◯",
			},
			{
				id = "Ember.MeteorLoop",
				name = "Meteor Loop",
				kind = "Rush",
				hint = "Loop through the target twice.",
				duration = 0.6,
				cooldown = 11,
				rush = 26,
				box = { x = 6, y = 7, z = 9, forward = 2 },
				hits = { { at = 0.2, damage = 7, stun = 0.5 }, { at = 0.42, damage = 8, stun = 0.5, knockback = 30 } },
				glyph = "∞",
			},
			{
				id = "Ember.Starburst",
				name = "Starburst",
				kind = "Melee",
				hint = "Charge up and explode into a burst of stars.",
				duration = 1.1,
				cooldown = 20,
				box = { x = 22, y = 10, z = 22, forward = 0 },
				hits = { { at = 0.8, damage = 24, stun = 0, knockback = 40, lift = 45, ragdoll = 1.3, ender = true } },
				glyph = "✹",
			},
		},
	},
	counters = {
		strong = "Slow Bruisers: dive in, poke, fly away.",
		weak = "Prismshade's shields and anyone who reflects projectiles.",
	},
}

return table.freeze(hero)
