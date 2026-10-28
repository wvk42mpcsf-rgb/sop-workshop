--!strict
-- SKIPSTEP (id Hopscotch; display name from HeroNames): a teleport trickster. Blinks behind a target, and can chain up to 3 blinks, leaving blue star
-- confetti; a landed chain hit gives a short movement pulse. Original hero. (Lead Dev's Codex R050/R054 drop,
-- stats matched to the roster; integrated by the lead.)
-- Behavior: src/server/Heroes/Hopscotch.luau (destinations checked by Shared/Logic/Traverse.blink:
-- raycast, never through walls, range cap, ground snap).
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

-- Teleport reach for the combo search: a blink lands next to its target wherever it is (within range).
local BLINK_BOX: Types.Box = { x = 6, y = 7, z = 40, forward = 18 }

local SNARE_SLOW: Types.Status = { kind = "Slow", duration = 1.5, value = 0.25 }

local hero: Types.Hero = {
	id = "Hopscotch",
	name = HeroNames.Hopscotch,
	role = "Trickster",
	tagline = "Catch me on the next square.",
	difficulty = 3,
	walkSpeed = 18,
	weight = "Light",
	tier = 2,
	motif = "Prism",
	palette = {
		primary = { 48, 74, 140 }, -- star-blue hoodie
		secondary = { 32, 45, 90 },
		trim = { 104, 161, 255 },
		glow = { 107, 166, 255 },
		skin = { 205, 159, 130 },
		aura = { 153, 200, 255 },
	},
	gear = {
		{
			attach = "Head",
			shape = "Wedge",
			size = { 0.3, 0.9, 0.5 },
			offset = { -0.45, 0.85, 0 },
			color = "glow",
			neon = true,
		},
		{
			attach = "Head",
			shape = "Wedge",
			size = { 0.3, 0.9, 0.5 },
			offset = { 0.45, 0.85, 0 },
			color = "glow",
			neon = true,
		},
		{ attach = "LowerTorso", shape = "Block", size = { 0.4, 0.4, 1.6 }, offset = { 0, 0, 1 }, color = "trim" },
		{
			attach = "UpperTorso",
			shape = "Ball",
			size = { 0.5, 0.5, 0.5 },
			offset = { 0, 0.3, -0.6 },
			color = "glow",
			neon = true,
		},
	},
	m1 = Common.m1({
		prefix = "Hopscotch",
		names = { "Quickstep", "Quickstep", "Tail Sweep", "Starfall Kick" },
		damage = { 3, 3, 3, 4 },
		speed = 0.9,
	}),
	skills = {
		{
			id = "Hopscotch.BlinkChain",
			name = "Blink Chain",
			kind = "Melee",
			hint = "Blink behind the nearest fighter in front (or ahead). Press again for up to 3 blinks.",
			duration = 0.3,
			cooldown = 10,
			box = BLINK_BOX,
			hits = { { at = 0.05, damage = 5, stun = 0.4 } },
			followUp = {
				presses = 2,
				window = 1.2,
				duration = 0.28,
				auto = true,
				hits = {
					{ at = 0.05, damage = 5, stun = 0.4, box = BLINK_BOX },
					{ at = 0.05, damage = 7, stun = 0.5, knockback = 22, box = BLINK_BOX },
				},
			},
			effect = "Blink",
			glyph = "✦",
		},
		{
			id = "Hopscotch.StarFeint",
			name = "Star Feint",
			kind = "Self",
			hint = "Slip past one attack with a quick afterimage.",
			duration = 0.3,
			cooldown = 10,
			selfStatus = { kind = "Fade", duration = 0.7 },
			glyph = "~",
		},
		{
			id = "Hopscotch.TailTrip",
			name = "Tail Trip",
			kind = "Melee",
			hint = "Sweep the legs with a playful spin.",
			duration = 0.5,
			cooldown = 9,
			box = { x = 7, y = 5, z = 7, forward = 2 },
			hits = { { at = 0.25, damage = 8, stun = 0.55, knockback = 25 } },
			glyph = "↻",
		},
		{
			id = "Hopscotch.StarlightSnare",
			name = "Starlight Snare",
			kind = "Melee",
			hint = "A star burst briefly slows nearby fighters.",
			duration = 0.6,
			cooldown = 14,
			box = { x = 9, y = 7, z = 9, forward = 2 },
			hits = { { at = 0.35, damage = 6, stun = 0.5, onHit = SNARE_SLOW } },
			glyph = "☆",
		},
	},
	surge = {
		name = "Blue Comet",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Hopscotch.CometRun",
				name = "Comet Run",
				kind = "Rush",
				hint = "Zip through a short line of fighters.",
				duration = 0.45,
				cooldown = 9,
				rush = 20,
				box = { x = 5, y = 6, z = 7, forward = 3 },
				hits = { { at = 0.22, damage = 9, stun = 0.55 } },
				glyph = "»",
			},
			{
				id = "Hopscotch.StarVolley",
				name = "Star Volley",
				kind = "Projectile",
				hint = "Fan a volley of bright stars.",
				duration = 0.5,
				cooldown = 10,
				projectiles = {
					{
						at = 0.2,
						speed = 105,
						range = 45,
						radius = 1.5,
						damage = 4,
						stun = 0.35,
						count = 3,
						spread = 20,
					},
				},
				glyph = "✦",
			},
			{
				id = "Hopscotch.SkySkip",
				name = "Sky Skip",
				kind = "Self",
				hint = "Blink ahead to escape. Press again for up to 3 blinks.",
				duration = 0.25,
				cooldown = 12,
				followUp = { presses = 2, window = 1.2, duration = 0.25, auto = true },
				effect = "Blink",
				glyph = "⇢",
			},
			{
				id = "Hopscotch.ConstellationCrash",
				name = "Constellation Crash",
				kind = "Melee",
				hint = "Finish with a starburst landing.",
				duration = 0.8,
				cooldown = 16,
				box = { x = 11, y = 8, z = 11, forward = 2 },
				hits = { { at = 0.48, damage = 22, stun = 0.8, knockback = 40, lift = 16, ragdoll = 1, ender = true } },
				glyph = "☆",
			},
		},
	},
	counters = {
		strong = "Heavy fighters with predictable swings.",
		weak = "Wide area attacks that cover escape routes.",
	},
}

return table.freeze(hero)
