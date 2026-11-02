--!strict
-- JADEWIND (stable id "Tenfold"): a wind-spear striker. Long reach, flowing footwork, cyclone spirals.
-- Look (R034, final): one long wind spear (no staff, no bo, no fans), a light flowing coat, no mask or veil,
-- teal and white with soft silver accents; "jade" survives only as a tiny charm. Motif: cyclone spirals,
-- never rings or halos, and nothing "ten". Behavior: src/server/Heroes/Tenfold.luau
-- Not a starter: unlocked with Shards (tier 2), so character select shows it locked on a fresh profile.
-- v2 look (R416, Claude's hero avatar redesign 2026-10-24; supersedes any look described above): R034 look kept and
-- polished: white coat, teal sash and trousers, mandarin collar, upright wind spear with a lit tip. No rings, halos
-- or "ten".
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local hero: Types.Hero = {
	id = "Tenfold",
	name = HeroNames.Tenfold,
	role = "Striker",
	tagline = "The wind always finds a way through.",
	difficulty = 3,
	walkSpeed = 18,
	weight = "Medium",
	tier = 2,
	motif = "Cyclone",
	palette = {
		primary = { 236, 246, 248 },
		secondary = { 34, 160, 160 },
		trim = { 196, 206, 216 },
		glow = { 70, 232, 214 },
		skin = { 214, 170, 132 },
		aura = { 236, 255, 252 },
	},
	gear = {
		{
			attach = "Head",
			shape = "Block",
			size = { 1.26, 0.4, 1.26 },
			offset = { 0, 0.45, 0.05 },
			color = "secondary",
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 1, 0.35, 1.1 },
			offset = { 0, 0.72, 0 },
			color = "secondary",
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.25, 1.65, 0.08 },
			offset = { 0.3, 0, -0.53 },
			rotation = { 0, 0, -20 },
			color = "secondary",
		},
		{
			attach = "LowerTorso",
			shape = "Block",
			size = { 2.06, 0.34, 1.06 },
			offset = { 0, 0.04, 0 },
			color = "secondary",
		},
		{
			attach = "LowerTorso",
			shape = "Block",
			size = { 0.5, 1.1, 0.12 },
			offset = { 0.6, -0.6, -0.5 },
			color = "secondary",
		},
		{
			attach = "RightHand",
			shape = "Cylinder",
			size = { 6.2, 0.22, 0.22 },
			offset = { 0, 1.2, -0.45 },
			rotation = { 0, 0, 90 },
			color = "trim",
		},
		{
			attach = "RightHand",
			shape = "Block",
			size = { 0.18, 0.8, 0.18 },
			offset = { 0, 4.6, -0.45 },
			color = "glow",
			neon = true,
		},
	},
	-- Spear thrusts: longer and narrower than the standard box.
	m1 = Common.m1({
		prefix = "Tenfold",
		names = { "Spear Thrust", "Spear Thrust", "Gale Thrust", "Piercing Gust" },
		box = { x = 3.5, y = 5, z = 8, forward = 4.5 },
		speed = 0.95,
	}),
	skills = {
		{
			id = "Tenfold.GustDash",
			name = "Gust Dash",
			kind = "Rush",
			hint = "Ride a gust forward, spear first.",
			duration = 0.45,
			cooldown = 8,
			rush = 20,
			box = { x = 4, y = 6, z = 9, forward = 3 },
			hits = { { at = 0.2, damage = 7, stun = 0.55, knockback = 28 } },
			glyph = "»",
		},
		{
			id = "Tenfold.GaleLance",
			name = "Gale Lance",
			kind = "Projectile",
			hint = "Thrust a blade of wind down the line.",
			duration = 0.5,
			cooldown = 9,
			projectiles = {
				{ at = 0.18, speed = 120, range = 55, radius = 2, damage = 8, stun = 0.5, knockback = 18 },
			},
			glyph = "➶",
		},
		{
			id = "Tenfold.OrbitDance",
			name = "Orbit Dance",
			kind = "Melee",
			hint = "Spin the spear inside a cyclone, sweeping everyone around you.",
			duration = 0.7,
			cooldown = 11,
			box = { x = 14, y = 7, z = 14, forward = 0 },
			hits = {
				{ at = 0.2, damage = 4, stun = 0.45 },
				{ at = 0.45, damage = 5, stun = 0, knockback = 40, lift = 10, ragdoll = 0.7 },
			},
			glyph = "🌀",
		},
		{
			id = "Tenfold.RisingCyclone",
			name = "Rising Cyclone",
			kind = "Melee",
			hint = "An upward spear swing that lifts the target on a spiral of wind.",
			duration = 0.65,
			cooldown = 13,
			box = { x = 6, y = 8, z = 8, forward = 3.5 },
			hits = { { at = 0.3, damage = 11, stun = 0, knockback = 8, lift = 42, ragdoll = 1.0 } },
			glyph = "⤴",
		},
	},
	surge = {
		name = "Spiral Gale", -- cleared R040 (Skybreak retired: Marvel Skybreaker)
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Tenfold.CycloneBarrage",
				name = "Cyclone Barrage",
				kind = "Rush",
				hint = "A flurry of thrusts carried on a cyclone.",
				duration = 0.7,
				cooldown = 9,
				rush = 14,
				box = { x = 5, y = 6, z = 9, forward = 3.5 },
				hits = {
					{ at = 0.15, damage = 4, stun = 0.45 },
					{ at = 0.3, damage = 4, stun = 0.45 },
					{ at = 0.5, damage = 5, stun = 0, knockback = 36 },
				},
				glyph = "≋",
			},
			{
				id = "Tenfold.SkyLance",
				name = "Sky Lance",
				kind = "Projectile",
				hint = "A long piercing lance of wind.",
				duration = 0.55,
				cooldown = 10,
				projectiles = {
					{
						at = 0.2,
						speed = 140,
						range = 80,
						radius = 2.4,
						damage = 9,
						stun = 0.5,
						knockback = 22,
						pierce = true,
						maxTargets = 4,
					},
				},
				glyph = "➹",
			},
			{
				id = "Tenfold.WindWall",
				name = "Wind Wall",
				kind = "Self",
				hint = "A wall of wind turns projectiles back for 2 s.",
				duration = 0.25,
				cooldown = 14,
				selfStatus = { kind = "Reflect", duration = 2 },
				glyph = "▥",
			},
			{
				id = "Tenfold.SpiralGale",
				name = "Spiral Gale",
				kind = "Melee",
				hint = "Spin up a towering updraft, then break it open on everyone caught inside.",
				duration = 1.15,
				cooldown = 20,
				box = { x = 18, y = 14, z = 18, forward = 0 },
				hits = { { at = 0.85, damage = 24, stun = 0, knockback = 30, lift = 55, ragdoll = 1.3, ender = true } },
				glyph = "✺",
			},
		},
	},
	counters = {
		strong = "Zoners: Gust Dash and Gale Lance close the gap.",
		weak = "Heavy armor that shrugs off the poke, like Rubblefist.",
	},
}

return table.freeze(hero)
