--!strict
-- FERROVANE: a magnetic plate surfer. Rides a floating metal plate, yanks fighters into range and raises
-- plate walls. Stats from Lead Dev's Codex R054. Original hero. (Lead Dev's Codex R050 drop, integrated by the lead.)
-- Behavior: src/server/Heroes/Ferrovane.luau (server-validated plate paths and wall placement).
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local CLAMP_SLOW: Types.Status = { kind = "Slow", duration = 1.2, value = 0.8 }

local hero: Types.Hero = {
	id = "Ferrovane",
	name = HeroNames.Ferrovane,
	role = "Controller",
	tagline = "Every piece finds its place.",
	difficulty = 3,
	walkSpeed = 15,
	weight = "Heavy",
	tier = 2,
	motif = "Stone",
	palette = {
		primary = { 74, 91, 112 }, -- brushed steel
		secondary = { 47, 61, 78 },
		trim = { 148, 169, 190 },
		glow = { 82, 183, 232 }, -- magnetic blue
		skin = { 194, 157, 130 },
		aura = { 176, 218, 241 },
	},
	gear = {
		{ attach = "UpperTorso", shape = "Block", size = { 2.2, 1.8, 0.3 }, offset = { 0, 0, 0.75 }, color = "trim" },
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 2.3, 0.18, 0.35 },
			offset = { 0, 0.6, 0.78 },
			color = "glow",
			neon = true,
		},
		{
			attach = "LeftHand",
			shape = "Ball",
			size = { 0.8, 0.8, 0.8 },
			offset = { 0, 0, 0 },
			color = "glow",
			neon = true,
			transparency = 0.3,
		},
		{
			attach = "RightHand",
			shape = "Ball",
			size = { 0.8, 0.8, 0.8 },
			offset = { 0, 0, 0 },
			color = "glow",
			neon = true,
			transparency = 0.3,
		},
	},
	m1 = Common.m1({
		prefix = "Ferrovane",
		names = { "Plate Jab", "Plate Jab", "Magnet Sweep", "Ferro Pulse" },
		damage = { 3, 3, 3, 4 },
		box = { x = 5.5, y = 6, z = 7, forward = 4.2 },
		speed = 1.05,
		finisherArmor = 0.2,
	}),
	skills = {
		{
			id = "Ferrovane.SurfPlate",
			name = "Surf Plate",
			kind = "Rush",
			hint = "Ride a metal plate in a sharp burst. It stops at walls and never surfs off a ledge.",
			duration = 0.5,
			cooldown = 9,
			rush = 18,
			box = { x = 6, y = 6, z = 8, forward = 4 },
			hits = { { at = 0.28, damage = 6, stun = 0.45, knockback = 16 } },
			effect = "SurfPlate",
			glyph = "▰",
		},
		{
			id = "Ferrovane.MagneticYank",
			name = "Magnetic Yank",
			kind = "Melee",
			hint = "Yank a nearby fighter into combo range.",
			duration = 0.55,
			cooldown = 10,
			box = { x = 8, y = 7, z = 13, forward = 6 },
			hits = { { at = 0.32, damage = 6, stun = 0.55, pull = 32 } },
			glyph = "<",
		},
		{
			id = "Ferrovane.PlateGuard",
			name = "Plate Guard",
			kind = "Self",
			hint = "Orbiting plates absorb 20 damage, and a plate wall rises ahead for 3 s (blocks shots and paths).",
			duration = 0.3,
			cooldown = 12,
			selfStatus = { kind = "Shield", duration = 2, value = 20 },
			effect = "PlateWall",
			glyph = "▥",
		},
		{
			id = "Ferrovane.ScrapStorm",
			name = "Scrap Storm",
			kind = "Projectile",
			hint = "Hurl three metal shards.",
			duration = 0.6,
			cooldown = 14,
			projectiles = {
				{ at = 0.25, speed = 90, range = 42, radius = 1.4, damage = 5, stun = 0.4, count = 3, spread = 22 },
			},
			glyph = "✦",
		},
	},
	surge = {
		name = "Polarity",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Ferrovane.SurgeSurf",
				name = "Railbreaker",
				kind = "Rush",
				hint = "Surf a plate through the fight and knock fighters aside.",
				duration = 0.65,
				cooldown = 9,
				rush = 25,
				box = { x = 8, y = 7, z = 10, forward = 4 },
				hits = { { at = 0.32, damage = 10, stun = 0.55, knockback = 24 } },
				effect = "SurfPlate",
				glyph = "▰",
			},
			{
				id = "Ferrovane.MagnetLock",
				name = "Magnet Lock",
				kind = "Melee",
				hint = "Pin a target briefly with a magnetic clamp.",
				duration = 0.65,
				cooldown = 14,
				unblockable = true,
				box = { x = 8, y = 7, z = 14, forward = 6 },
				hits = { { at = 0.35, damage = 8, stun = 1.0, onHit = CLAMP_SLOW } },
				glyph = "⊗",
			},
			{
				id = "Ferrovane.FieldFlip",
				name = "Field Flip",
				kind = "Self",
				hint = "Turn projectiles back for 2 s.",
				duration = 0.3,
				cooldown = 14,
				selfStatus = { kind = "Reflect", duration = 2 },
				glyph = "↔",
			},
			{
				id = "Ferrovane.FerroCrush",
				name = "Ferro Crush",
				kind = "Melee",
				hint = "An orbiting scrap storm slams down around you.",
				duration = 0.8,
				cooldown = 16,
				box = { x = 12, y = 8, z = 12, forward = 3 },
				hits = { { at = 0.48, damage = 25, stun = 0.8, knockback = 45, lift = 15, ragdoll = 1, ender = true } },
				glyph = "✸",
			},
		},
	},
	counters = {
		strong = "Grouped fighters inside magnetic range.",
		weak = "Fast fighters who break plate routes.",
	},
}

return table.freeze(hero)
