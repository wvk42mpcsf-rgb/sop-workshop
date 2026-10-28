--!strict
-- WILD CLAW: a tough, fast close-range brawler (roster homage pass, 2026-10-23). Archetype: "gruff fighter with
-- claws who shrugs off damage". Kid-safe: the claws are blunt light-blades on tech gauntlets; hits throw sparks,
-- never blood. Original look: moss-charcoal coat, umber fur collar, bone-white gauntlets with two mint light
-- blades each. Never yellow-and-blue, no pointed cowl, no three metal claws. No behavior module needed.
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local hero: Types.Hero = {
	id = "Claw",
	name = HeroNames.Claw,
	role = "Striker",
	tagline = "Knocked down? Good. Watch this.",
	difficulty = 2,
	walkSpeed = 19,
	weight = "Medium",
	tier = 2,
	motif = "Ember",
	palette = {
		primary = { 58, 62, 52 }, -- moss-charcoal coat
		secondary = { 60, 44, 36 }, -- dark umber
		trim = { 222, 212, 190 }, -- bone-white gauntlets
		glow = { 120, 255, 170 }, -- mint light blades
		skin = { 196, 150, 118 },
		aura = { 200, 255, 220 },
	},
	gear = {
		-- Fur collar, a headband, and gauntlets with two light blades each.
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 2.3, 0.6, 1.3 },
			offset = { 0, 0.85, 0 },
			color = "secondary",
		},
		{ attach = "Head", shape = "Block", size = { 1.25, 0.2, 1.25 }, offset = { 0, 0.3, 0 }, color = "trim" },
		{
			attach = "LeftLowerArm",
			shape = "Block",
			size = { 0.55, 0.8, 0.55 },
			offset = { 0, -0.2, 0 },
			color = "trim",
		},
		{
			attach = "RightLowerArm",
			shape = "Block",
			size = { 0.55, 0.8, 0.55 },
			offset = { 0, -0.2, 0 },
			color = "trim",
		},
		{
			attach = "LeftHand",
			shape = "Wedge",
			size = { 0.12, 1.1, 0.35 },
			offset = { -0.15, -0.8, 0 },
			color = "glow",
			neon = true,
		},
		{
			attach = "LeftHand",
			shape = "Wedge",
			size = { 0.12, 1.1, 0.35 },
			offset = { 0.15, -0.8, 0 },
			color = "glow",
			neon = true,
		},
		{
			attach = "RightHand",
			shape = "Wedge",
			size = { 0.12, 1.1, 0.35 },
			offset = { -0.15, -0.8, 0 },
			color = "glow",
			neon = true,
		},
		{
			attach = "RightHand",
			shape = "Wedge",
			size = { 0.12, 1.1, 0.35 },
			offset = { 0.15, -0.8, 0 },
			color = "glow",
			neon = true,
		},
	},
	m1 = Common.m1({
		prefix = "Claw",
		names = { "Claw Swipe", "Claw Swipe", "Cross Rake", "Pounce Slash" },
		speed = 0.92,
	}),
	skills = {
		{
			id = "Claw.WildLunge",
			name = "Wild Lunge",
			kind = "Rush",
			hint = "Lunge forward claws-first.",
			duration = 0.5,
			cooldown = 8,
			rush = 18,
			box = { x = 5, y = 6, z = 5, forward = 3 },
			hits = { { at = 0.25, damage = 9, stun = 0.6, knockback = 10 } },
			glyph = "»",
		},
		{
			id = "Claw.SpinRake",
			name = "Spin Rake",
			kind = "Melee",
			hint = "Spin with both gauntlets out: three hits all around you.",
			duration = 0.65,
			cooldown = 10,
			box = { x = 10, y = 6, z = 10, forward = 0 },
			hits = {
				{ at = 0.15, damage = 3, stun = 0.45 },
				{ at = 0.3, damage = 3, stun = 0.45 },
				{ at = 0.45, damage = 5, stun = 0, knockback = 36, lift = 14, ragdoll = 0.7 },
			},
			glyph = "✺",
		},
		{
			id = "Claw.SecondWind",
			name = "Second Wind",
			kind = "Self",
			hint = "Shake it off: absorb 30 damage for 5 s.",
			duration = 0.25,
			cooldown = 16,
			selfStatus = { kind = "Shield", duration = 5, value = 30 },
			glyph = "♥",
		},
		{
			id = "Claw.PouncePin",
			name = "Pounce Pin",
			kind = "Grab",
			hint = "Pounce, pin and kick away. Can't be blocked.",
			duration = 0.8,
			cooldown = 15,
			unblockable = true,
			box = { x = 5, y = 6, z = 5, forward = 3 },
			hits = { { at = 0.3, damage = 10, stun = 0, knockback = 40, lift = 20, ragdoll = 1.0 } },
			glyph = "✋",
		},
	},
	surge = {
		name = "Wild Rush",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Claw.FrenzyRake",
				name = "Frenzy Rake",
				kind = "Melee",
				hint = "Five fast rakes; the last one launches.",
				duration = 0.85,
				cooldown = 10,
				box = { x = 6, y = 6, z = 7, forward = 3.5 },
				hits = {
					{ at = 0.15, damage = 3.5, stun = 0.4 },
					{ at = 0.25, damage = 3.5, stun = 0.4 },
					{ at = 0.35, damage = 3.5, stun = 0.4 },
					{ at = 0.45, damage = 3.5, stun = 0.4 },
					{ at = 0.6, damage = 5, stun = 0, knockback = 45, lift = 30, ragdoll = 1.0 },
				},
				glyph = "✺",
			},
			{
				id = "Claw.ToughHide",
				name = "Tough Hide",
				kind = "Self",
				hint = "For 2 s, shrug off 75% of every hit.",
				duration = 0.2,
				cooldown = 14,
				selfStatus = { kind = "Armor", duration = 2, value = 0.75 },
				glyph = "⛨",
			},
			{
				id = "Claw.ClawWave",
				name = "Claw Wave",
				kind = "Projectile",
				hint = "Three light slashes fly out in a fan.",
				duration = 0.45,
				cooldown = 9,
				projectiles = {
					{ at = 0.18, speed = 85, range = 45, radius = 2.2, damage = 6, stun = 0.5, count = 3, spread = 30 },
				},
				glyph = "≋",
			},
			{
				id = "Claw.FangDive",
				name = "Fang Dive",
				kind = "Melee",
				hint = "Leap high and dive down claws-first. Breaks guard.",
				duration = 1.0,
				cooldown = 20,
				rush = 12,
				guardBreak = true,
				box = { x = 14, y = 8, z = 14, forward = 3 },
				hits = { { at = 0.7, damage = 22, stun = 0, knockback = 35, lift = 48, ragdoll = 1.2, ender = true } },
				glyph = "✹",
			},
		},
	},
	counters = {
		strong = "Controllers: Second Wind lets him push through their slows.",
		weak = "Blasters who keep their distance.",
	},
}

return table.freeze(hero)
