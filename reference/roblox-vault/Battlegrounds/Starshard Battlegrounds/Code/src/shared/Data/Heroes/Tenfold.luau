--!strict
-- JADEWIND (stable id "Tenfold"): a wind-spear striker. Long reach, flowing footwork, cyclone spirals.
-- Look (R034, final): one long wind spear (no staff, no bo, no fans), a light flowing coat, no mask or veil,
-- teal and white with soft silver accents; "jade" survives only as a tiny charm. Motif: cyclone spirals,
-- never rings or halos, and nothing "ten". Behavior: src/server/Heroes/Tenfold.luau
-- Not a starter: unlocked with Shards (tier 2), so character select shows it locked on a fresh profile.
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
		primary = { 236, 246, 248 }, -- light flowing coat, near white
		secondary = { 34, 160, 160 }, -- teal sash and trousers
		trim = { 196, 206, 216 }, -- soft silver accents
		glow = { 70, 232, 214 }, -- teal wind
		skin = { 214, 170, 132 },
		aura = { 236, 255, 252 }, -- white gusts
	},
	gear = {
		-- The wind spear: a silver shaft with a glowing teal leaf-blade tip, held in the right hand.
		{
			attach = "RightHand",
			shape = "Cylinder",
			size = { 7.2, 0.22, 0.22 },
			offset = { 0, -0.2, -1.6 },
			rotation = { 0, 90, 0 },
			color = "trim",
		},
		{
			attach = "RightHand",
			shape = "Wedge",
			size = { 0.18, 0.5, 1.1 },
			offset = { 0, -0.2, -5.6 },
			rotation = { 0, 0, 0 },
			color = "glow",
			neon = true,
		},
		-- Coat tails that flow behind (white panels) and a teal sash.
		{
			attach = "LowerTorso",
			shape = "Wedge",
			size = { 1.9, 1.6, 0.25 },
			offset = { 0, -1.0, 0.55 },
			rotation = { 0, 180, 0 },
			color = "primary",
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 2.05, 0.3, 1.1 },
			offset = { 0, -0.75, 0 },
			color = "secondary",
		},
		-- Silver shoulder guard and the small jade charm (the only "jade" left in the look).
		{
			attach = "LeftUpperArm",
			shape = "Wedge",
			size = { 1.1, 0.4, 1.1 },
			offset = { 0, 0.55, 0 },
			color = "trim",
		},
		{
			attach = "UpperTorso",
			shape = "Ball",
			size = { 0.3, 0.3, 0.3 },
			offset = { 0.45, 0.35, -0.55 },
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
			glyph = "Â»",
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
			glyph = "âž¶",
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
			glyph = "ðŸŒ€",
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
			glyph = "â¤´",
		},
	},
	surge = {
		name = "Spiral Gale", -- confirmed R040; Skybreak is retired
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
				glyph = "â‰‹",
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
				glyph = "âž¹",
			},
			{
				id = "Tenfold.WindWall",
				name = "Wind Wall",
				kind = "Self",
				hint = "A wall of wind turns projectiles back for 2 s.",
				duration = 0.25,
				cooldown = 14,
				selfStatus = { kind = "Reflect", duration = 2 },
				glyph = "â–¥",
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
				glyph = "âœº",
			},
		},
	},
	counters = {
		strong = "Zoners: Gust Dash and Gale Lance close the gap.",
		weak = "Heavy armor that shrugs off the poke, like Rubblefist.",
	},
}

return table.freeze(hero)

