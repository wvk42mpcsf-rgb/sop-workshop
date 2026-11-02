--!strict
-- SHIELDWRIGHT (names-r1 2026-10-23; briefly "Star Soldier", now blocked): a disciplined shield soldier. Easy, sturdy,
-- good at reflecting ranged pressure. Archetype: "shield-throwing soldier". Original look: olive field
-- jacket, slate trousers, a round bronze buckler with a gold rim. Never red-white-blue, never a star on the chest
-- or the shield. Behavior: src/server/Heroes/Shield.luau
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local hero: Types.Hero = {
	id = "Shield",
	name = HeroNames.Shield,
	role = "Bruiser",
	tagline = "Never quits. Never misses the rebound.",
	difficulty = 1,
	walkSpeed = 16,
	weight = "Medium",
	tier = 0,
	motif = "Sunburst",
	palette = {
		primary = { 92, 98, 62 }, -- olive field jacket
		secondary = { 52, 58, 74 }, -- slate trousers
		trim = { 196, 198, 204 }, -- grey beard and buckles
		glow = { 255, 212, 92 }, -- warm gold
		skin = { 224, 178, 142 },
		aura = { 255, 243, 196 }, -- approved concept color (VFX Mockups/Starter Auras.html)
	},
	gear = {
		-- Hexagonal bronze buckler (a short cylinder reads as a round plate; the gold ring makes it glow).
		{
			attach = "LeftLowerArm",
			shape = "Cylinder",
			size = { 0.35, 3.4, 3.4 },
			offset = { -0.65, 0, 0 },
			color = "trim",
		},
		{
			attach = "LeftLowerArm",
			shape = "Cylinder",
			size = { 0.3, 3.8, 3.8 },
			offset = { -0.55, 0, 0 },
			color = "glow",
			neon = true,
			transparency = 0.35,
		},
		{
			attach = "LeftLowerArm",
			shape = "Ball",
			size = { 1.1, 1.1, 1.1 },
			offset = { -0.85, 0, 0 },
			color = "glow",
			neon = true,
		},
		-- Jacket collar, a short grey beard and a gold belt.
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 2.2, 0.45, 1.25 },
			offset = { 0, 0.85, 0 },
			color = "primary",
		},
		{ attach = "Head", shape = "Block", size = { 0.95, 0.45, 0.35 }, offset = { 0, -0.45, -0.5 }, color = "trim" },
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 2.15, 0.12, 1.15 },
			offset = { 0, -0.6, 0 },
			color = "glow",
			neon = true,
		},
	},
	m1 = Common.m1({
		prefix = "Shield",
		names = { "Jab", "Cross", "Buckler Bash", "Rim Hook" },
	}),
	skills = {
		{
			id = "Shield.RicochetBuckler",
			name = "Ricochet Buckler",
			kind = "Projectile",
			hint = "Throw the buckler: it bounces to 2 more targets, then flies home.",
			duration = 0.45,
			cooldown = 9,
			projectiles = {
				{
					at = 0.18,
					speed = 75,
					range = 60,
					radius = 2.6,
					damage = 7,
					stun = 0.6,
					knockback = 12,
					bounces = 2,
					returns = true,
				},
			},
			glyph = "◎",
		},
		{
			id = "Shield.ShieldCharge",
			name = "Shield Charge",
			kind = "Rush",
			hint = "Charge forward behind the buckler. Breaks guard.",
			duration = 0.65,
			cooldown = 11,
			rush = 16,
			guardBreak = true,
			armor = 0.3,
			box = { x = 6, y = 6, z = 5, forward = 3 },
			hits = { { at = 0.3, damage = 10, stun = 0, knockback = 52, lift = 14, ragdoll = 0.8 } },
			glyph = "»",
		},
		{
			id = "Shield.RallyStance",
			name = "Rally Stance",
			kind = "Self",
			hint = "Brace for 1.5 s: counter the next hit and send projectiles back.",
			duration = 0.25,
			cooldown = 12,
			selfStatus = { kind = "Counter", duration = 1.5, value = 9 },
			effect = "RallyStance",
			glyph = "▣",
		},
		{
			id = "Shield.DawnSlam",
			name = "Dawn Slam",
			kind = "Melee",
			hint = "Leap and slam the buckler down in a golden ring.",
			duration = 0.85,
			cooldown = 16,
			rush = 8,
			box = { x = 14, y = 7, z = 14, forward = 3 },
			hits = { { at = 0.55, damage = 13, stun = 0, knockback = 28, lift = 40, ragdoll = 1.0 } },
			glyph = "✹",
		},
	},
	surge = {
		name = "Golden Hour",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Shield.SunriseBarrage",
				name = "Sunrise Barrage",
				kind = "Melee",
				hint = "Five fast buckler strikes; the last one launches.",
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
				glyph = "☀",
			},
			{
				id = "Shield.Unbroken",
				name = "Unbroken",
				kind = "Self",
				hint = "For 2 s, shrug off 85% of every hit from any side.",
				duration = 0.2,
				cooldown = 14,
				selfStatus = { kind = "Armor", duration = 2, value = 0.85 },
				glyph = "⛨",
			},
			{
				id = "Shield.BucklerStorm",
				name = "Buckler Storm",
				kind = "Projectile",
				hint = "Three spinning bucklers fan out.",
				duration = 0.5,
				cooldown = 9,
				projectiles = {
					{ at = 0.2, speed = 80, range = 55, radius = 2.4, damage = 6, stun = 0.5, count = 3, spread = 30 },
				},
				glyph = "◎",
			},
			{
				id = "Shield.DaybreakDrop",
				name = "Daybreak Drop",
				kind = "Melee",
				hint = "A huge leaping slam. Breaks guard.",
				duration = 1.0,
				cooldown = 20,
				rush = 10,
				guardBreak = true,
				box = { x = 18, y = 9, z = 18, forward = 3 },
				hits = { { at = 0.7, damage = 24, stun = 0, knockback = 35, lift = 50, ragdoll = 1.2, ender = true } },
				glyph = "✹",
			},
		},
	},
	counters = {
		strong = "Blasters: Rally Stance sends projectiles straight back.",
		weak = "Tricksters and kiting: he's slow to chase.",
	},
}

return table.freeze(hero)
