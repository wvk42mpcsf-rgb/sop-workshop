--!strict
-- TALONIX: a sleek tech striker. Runs along walls, tags fighters with hover drones (its M1 tags too), then
-- chain-dashes between the tagged targets. Stats from Lead Dev's Codex R054 (matched to the roster). Look: matte graphite plating, silver trim and cyan light lines. Panther-neutral: no
-- cat ears, claws or mask, and no owl or assassin styling. Original hero. (Lead Dev's Codex R050 drop,
-- integrated by the lead.) Behavior: src/server/Heroes/Talonix.luau (server-checked wall-run and routing).
-- v2 look (R416, Claude's hero avatar redesign 2026-10-24; supersedes any look described above): matte-black suit,
-- smooth helmet with a violet visor slit, silver collar, chevrons and bracers, violet kinetic lines. No cat ears,
-- claws, panther mask or tooth necklace.
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

-- A drone tag is a pure marker (value 0: no damage bonus, so the combo-cap search stays exact).
local DRONE_TAG: Types.Status = { kind = "Mark", duration = 4, value = 0 }
local CAGE_SLOW: Types.Status = { kind = "Slow", duration = 1.4, value = 0.55 }

local hero: Types.Hero = {
	id = "Talonix",
	name = HeroNames.Talonix,
	role = "Striker",
	tagline = "Tag the skyline. Own the chase.",
	difficulty = 2,
	walkSpeed = 19,
	weight = "Light",
	tier = 2,
	motif = "Prism",
	palette = {
		primary = { 26, 26, 34 },
		secondary = { 18, 18, 26 },
		trim = { 186, 190, 204 },
		glow = { 170, 110, 255 },
		skin = { 150, 104, 80 },
		aura = { 114, 238, 232 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.3, 1.3, 1.3 }, offset = { 0, 0.02, 0.02 }, color = "primary" },
		{
			attach = "Head",
			shape = "Block",
			size = { 0.95, 0.14, 0.06 },
			offset = { 0, 0.12, -0.66 },
			color = "glow",
			neon = true,
		},
		{ attach = "UpperTorso", shape = "Block", size = { 1.5, 0.22, 1.2 }, offset = { 0, 0.72, 0 }, color = "trim" },
		{
			attach = "UpperTorso",
			shape = "Wedge",
			size = { 0.9, 0.7, 0.1 },
			offset = { 0.42, 0.25, -0.54 },
			rotation = { 0, 0, 30 },
			color = "trim",
		},
		{
			attach = "UpperTorso",
			shape = "Wedge",
			size = { 0.9, 0.7, 0.1 },
			offset = { -0.42, 0.25, -0.54 },
			rotation = { 0, 180, -30 },
			color = "trim",
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.1, 1.1, 0.06 },
			offset = { 0, -0.2, -0.53 },
			color = "glow",
			neon = true,
		},
		{
			attach = "RightLowerArm",
			shape = "Block",
			size = { 1.06, 0.7, 1.06 },
			offset = { 0, -0.1, 0 },
			color = "trim",
		},
		{
			attach = "LeftLowerArm",
			shape = "Block",
			size = { 1.06, 0.7, 1.06 },
			offset = { 0, -0.1, 0 },
			color = "trim",
		},
		{
			attach = "RightLowerLeg",
			shape = "Block",
			size = { 0.08, 0.8, 0.06 },
			offset = { 0.3, 0, -0.52 },
			color = "glow",
		},
		{
			attach = "LeftLowerLeg",
			shape = "Block",
			size = { 0.08, 0.8, 0.06 },
			offset = { -0.3, 0, -0.52 },
			color = "glow",
		},
	},
	m1 = Common.m1({
		prefix = "Talonix",
		names = { "Edge Strike", "Edge Strike", "Drone Sweep", "Divebreaker" }, -- each landed hit drone-tags (behavior)
		damage = { 3, 3, 3, 4 },
		speed = 0.94,
	}),
	skills = {
		{
			id = "Talonix.Wallrun",
			name = "Wallrun",
			kind = "Self",
			hint = "Next to a wall: skim along it (up to 17 studs), then vault forward. No wall, no run (cooldown refunded).",
			duration = 0.45,
			cooldown = 10,
			rush = 17, -- the most the server lets the run cover
			effect = "Wallrun",
			glyph = "W",
		},
		{
			id = "Talonix.TagDrone",
			name = "Tag Drone",
			kind = "Projectile",
			hint = "Send a hover drone to tag a fighter for 4 s. Chain Dash hunts tagged fighters.",
			duration = 0.35,
			cooldown = 8,
			projectiles = {
				{ at = 0.16, speed = 105, range = 42, radius = 1, damage = 3, stun = 0.25, onHit = DRONE_TAG },
			},
			glyph = "⌖",
		},
		{
			id = "Talonix.ChainDash",
			name = "Chain Dash",
			kind = "Rush",
			hint = "Zig-zag through up to 3 tagged fighters. With no tags, a straight dash.",
			duration = 0.6,
			cooldown = 12,
			rush = 22,
			box = { x = 6, y = 7, z = 8, forward = 4 },
			hits = { { at = 0.22, damage = 7, stun = 0.45, knockback = 18 } },
			effect = "ChainDash",
			glyph = "≫",
		},
		{
			id = "Talonix.DroneDive",
			name = "Drone Dive",
			kind = "Melee",
			hint = "Dive from above with a wide finishing strike.",
			duration = 0.75,
			cooldown = 15,
			box = { x = 10, y = 7, z = 10, forward = 3 },
			hits = { { at = 0.48, damage = 15, stun = 0.65, knockback = 38, lift = 20, ragdoll = 0.8, ender = true } },
			glyph = "⬇",
		},
	},
	surge = {
		name = "Overclock",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Talonix.DroneSwarmCage",
				name = "Drone Swarm Cage",
				kind = "Melee",
				hint = "The drone swarm boxes in everyone close, slows them, then strikes together.",
				duration = 0.7,
				cooldown = 11,
				box = { x = 18, y = 11, z = 18, forward = 1 },
				hits = { { at = 0.42, damage = 12, stun = 0.55, onHit = CAGE_SLOW } },
				effect = "DroneSwarmCage",
				glyph = "▣",
			},
			{
				id = "Talonix.SurgeTag",
				name = "Hunter Drones",
				kind = "Projectile",
				hint = "Three tag drones at once.",
				duration = 0.45,
				cooldown = 11,
				projectiles = {
					{
						at = 0.2,
						speed = 110,
						range = 48,
						radius = 1.2,
						damage = 4,
						stun = 0.3,
						count = 3,
						spread = 12,
						onHit = DRONE_TAG,
					},
				},
				glyph = "⌖",
			},
			{
				id = "Talonix.SurgeChain",
				name = "Circuit Chain",
				kind = "Rush",
				hint = "A faster chain dash through every tagged fighter in range (server checks each hop).",
				duration = 0.7,
				cooldown = 13,
				rush = 28,
				box = { x = 7, y = 8, z = 9, forward = 4 },
				hits = { { at = 0.2, damage = 8, stun = 0.5, knockback = 20 } },
				effect = "ChainDash",
				glyph = "≫",
			},
			{
				id = "Talonix.SurgeFinisher",
				name = "Skyline Drop",
				kind = "Melee",
				hint = "A cinematic dive ends the chase with a ground burst.",
				duration = 0.9,
				cooldown = 16,
				box = { x = 12, y = 8, z = 12, forward = 3 },
				hits = { { at = 0.58, damage = 24, stun = 0.8, knockback = 46, lift = 16, ragdoll = 1, ender = true } },
				glyph = "⬇",
			},
		},
	},
	counters = {
		strong = "Ranged fighters caught by a tag-and-chase.",
		weak = "Wide area attacks that deny wall routes.",
	},
}

return table.freeze(hero)
