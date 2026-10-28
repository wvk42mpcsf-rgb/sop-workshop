--!strict
-- SKY SWINGER: an acrobatic tether trickster (roster homage pass, 2026-10-23). Archetype: "agile wall-crawling
-- hero who swings on lines" (not a confirmed Doomsday character; Lead Dev's ask). Original look: sunflower-yellow
-- and charcoal suit, lime light-lines, goggles, wrist tether launchers and a back spool. No spider or web motif,
-- never red-and-blue, no full-face mask. No behavior module needed.
-- v2 look (R416, Claude's hero avatar redesign 2026-10-24; supersedes any look described above): sunflower-yellow
-- and charcoal suit, goggles with lit lenses, wrist launchers, back tether spool. No spider or web motif, never
-- red-and-blue, no full-face mask.
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local TETHER_SLOW: Types.Status = { kind = "Slow", duration = 1.5, value = 0.3 }

local hero: Types.Hero = {
	id = "Swing",
	name = HeroNames.Swing,
	role = "Trickster",
	tagline = "Up, over, and already behind you.",
	difficulty = 2,
	walkSpeed = 20,
	weight = "Light",
	tier = 1,
	motif = "Prism",
	palette = {
		primary = { 246, 196, 46 },
		secondary = { 40, 42, 50 },
		trim = { 236, 238, 242 },
		glow = { 170, 255, 90 },
		skin = { 222, 170, 130 },
		aura = { 230, 255, 190 },
	},
	gear = {
		{
			attach = "Head",
			shape = "Block",
			size = { 1.26, 0.4, 1.26 },
			offset = { 0, 0.46, 0.06 },
			color = "secondary",
		},
		{ attach = "Head", shape = "Block", size = { 1.3, 0.3, 0.2 }, offset = { 0, 0.12, -0.6 }, color = "secondary" },
		{
			attach = "Head",
			shape = "Block",
			size = { 0.85, 0.2, 0.08 },
			offset = { 0, 0.12, -0.7 },
			color = "glow",
			neon = true,
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.12, 1.5, 0.06 },
			offset = { 0.6, 0, -0.52 },
			color = "secondary",
		},
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.12, 1.5, 0.06 },
			offset = { -0.6, 0, -0.52 },
			color = "secondary",
		},
		{
			attach = "UpperTorso",
			shape = "Cylinder",
			size = { 0.6, 1.1, 1.1 },
			offset = { 0, 0.1, 0.75 },
			rotation = { 0, 90, 0 },
			color = "trim",
		},
		{
			attach = "RightLowerArm",
			shape = "Block",
			size = { 1.1, 0.5, 1.1 },
			offset = { 0, -0.2, 0 },
			color = "trim",
		},
		{ attach = "LeftLowerArm", shape = "Block", size = { 1.1, 0.5, 1.1 }, offset = { 0, -0.2, 0 }, color = "trim" },
		{
			attach = "RightLowerArm",
			shape = "Block",
			size = { 0.3, 0.12, 0.12 },
			offset = { 0, -0.2, -0.6 },
			color = "glow",
			neon = true,
		},
	},
	m1 = Common.m1({
		prefix = "Swing",
		names = { "Flip Kick", "Flip Kick", "Tether Snap", "Swing Heel" },
		speed = 0.92,
	}),
	skills = {
		{
			id = "Swing.TetherYank",
			name = "Tether Yank",
			kind = "Melee",
			hint = "Fire a light-line and yank a far target to you.",
			duration = 0.55,
			cooldown = 9,
			box = { x = 5, y = 6, z = 22, forward = 13 },
			hits = { { at = 0.3, damage = 5, stun = 0.6, pull = 30 } },
			glyph = "⇲",
		},
		{
			id = "Swing.TetherSnare",
			name = "Tether Snare",
			kind = "Projectile",
			hint = "A sticky line ball that slows its target for 1.5 s.",
			duration = 0.35,
			cooldown = 8,
			projectiles = {
				{ at = 0.12, speed = 90, range = 55, radius = 2, damage = 5, stun = 0.6, onHit = TETHER_SLOW },
			},
			glyph = "✧",
		},
		{
			id = "Swing.SwingKick",
			name = "Swing Kick",
			kind = "Rush",
			hint = "Swing in feet-first and kick them away.",
			duration = 0.55,
			cooldown = 10,
			rush = 22,
			box = { x = 5, y = 6, z = 5, forward = 3 },
			hits = { { at = 0.3, damage = 9, stun = 0, knockback = 40, lift = 16, ragdoll = 0.8 } },
			glyph = "»",
		},
		{
			id = "Swing.ZipUp",
			name = "Zip Up",
			kind = "Self",
			hint = "Zip up a line and hang in the air for 2 s.",
			duration = 0.2,
			cooldown = 11,
			selfStatus = { kind = "Hover", duration = 2 },
			glyph = "⇡",
		},
	},
	surge = {
		name = "Rooftop Run", -- names-r1: was "Skyline"
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Swing.TetherBarrage",
				name = "Tether Barrage",
				kind = "Projectile",
				hint = "Five line balls fan out.",
				duration = 0.5,
				cooldown = 9,
				projectiles = {
					{ at = 0.2, speed = 90, range = 55, radius = 1.8, damage = 4, stun = 0.45, count = 5, spread = 40 },
				},
				glyph = "✧",
			},
			{
				id = "Swing.Slingshot",
				name = "Slingshot",
				kind = "Rush",
				hint = "Stretch a line and launch yourself through them. Breaks guard.",
				duration = 0.6,
				cooldown = 12,
				rush = 26,
				guardBreak = true,
				box = { x = 6, y = 6, z = 5, forward = 3 },
				hits = { { at = 0.3, damage = 13, stun = 0, knockback = 50, lift = 18, ragdoll = 0.9 } },
				glyph = "»",
			},
			{
				id = "Swing.QuickRead",
				name = "Quick Read",
				kind = "Self",
				hint = "Watch closely for 1.2 s: counter the next hit.",
				duration = 0.2,
				cooldown = 13,
				selfStatus = { kind = "Counter", duration = 1.2, value = 8 },
				glyph = "▣",
			},
			{
				id = "Swing.SkylineDrop",
				name = "Rooftop Drop", -- names-r1: was "Skyline Drop" (Talonix's finisher); id unchanged
				kind = "Melee",
				hint = "Swing up high and drop down in a big stomp. Breaks guard.",
				duration = 1.0,
				cooldown = 20,
				rush = 10,
				guardBreak = true,
				box = { x = 16, y = 8, z = 16, forward = 3 },
				hits = { { at = 0.7, damage = 21, stun = 0, knockback = 35, lift = 48, ragdoll = 1.2, ender = true } },
				glyph = "✹",
			},
		},
	},
	counters = {
		strong = "Blasters: pull them in before they can line up a shot.",
		weak = "Bruisers: a light frame flies far.",
	},
}

return table.freeze(hero)
