--!strict
-- PRISMSHADE: a calm force-field guardian. Shields herself, shoves crowds away, traps one target.
-- Original hero (inspired only by the "force fields and fading" archetype). Behavior: src/server/Heroes/Prism.luau
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local hero: Types.Hero = {
	id = "Prism",
	name = HeroNames.Prism,
	role = "Controller",
	tagline = "You can't hit what you can't reach.",
	difficulty = 2,
	walkSpeed = 16,
	weight = "Medium",
	tier = 0,
	motif = "Prism",
	palette = {
		primary = { 40, 58, 92 }, -- deep blue suit
		secondary = { 30, 40, 66 },
		trim = { 200, 240, 255 },
		glow = { 117, 232, 255 }, -- pale aqua
		skin = { 238, 196, 170 },
		aura = { 217, 184, 255 }, -- approved concept color (VFX Mockups/Starter Auras.html)
	},
	gear = {
		-- Shimmering cape and crystal-glass gauntlets.
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 2.2, 3.3, 0.12 },
			offset = { 0, -0.7, 0.7 },
			rotation = { -8, 0, 0 },
			color = "glow",
			neon = true,
			transparency = 0.6,
		},
		{
			attach = "LeftLowerArm",
			shape = "Block",
			size = { 1.1, 1.2, 1.1 },
			offset = { 0, -0.2, 0 },
			color = "glow",
			neon = true,
			transparency = 0.35,
		},
		{
			attach = "RightLowerArm",
			shape = "Block",
			size = { 1.1, 1.2, 1.1 },
			offset = { 0, -0.2, 0 },
			color = "glow",
			neon = true,
			transparency = 0.35,
		},
		-- Hexagon chest gem and a circlet.
		{
			attach = "UpperTorso",
			shape = "Cylinder",
			size = { 0.2, 0.9, 0.9 },
			offset = { 0, 0.2, -0.6 },
			rotation = { 0, 90, 0 },
			color = "glow",
			neon = true,
		},
		{
			attach = "Head",
			shape = "Block",
			size = { 1.3, 0.14, 1.3 },
			offset = { 0, 0.15, 0 },
			color = "trim",
			neon = true,
		},
	},
	m1 = Common.m1({
		prefix = "Prism",
		names = { "Palm Push", "Palm Push", "Field Pulse", "Wave Push" },
		box = { x = 5.5, y = 6, z = 7, forward = 4 },
	}),
	skills = {
		{
			id = "Prism.Bubble",
			name = "Bubble",
			kind = "Self",
			hint = "A bubble absorbs 25 damage for 4 s.",
			duration = 0.25,
			cooldown = 12,
			selfStatus = { kind = "Shield", duration = 4, value = 25 },
			glyph = "◯",
		},
		{
			id = "Prism.FieldShove",
			name = "Field Shove",
			kind = "Melee",
			hint = "A wide wave that pushes everyone in front of you away.",
			duration = 0.5,
			cooldown = 9,
			box = { x = 14, y = 7, z = 8, forward = 5 },
			hits = { { at = 0.25, damage = 8, stun = 0.5, knockback = 62 } },
			glyph = "≫",
		},
		{
			id = "Prism.Fade",
			name = "Fade",
			kind = "Self",
			hint = "Fade almost out of sight for 2.5 s. Attacking ends it.",
			duration = 0.2,
			cooldown = 14,
			selfStatus = { kind = "Fade", duration = 2.5 },
			glyph = "◌",
		},
		{
			id = "Prism.GlassCage",
			name = "Glass Cage",
			kind = "Melee",
			hint = "Trap one target in a glass field for 1.5 s. Can't be blocked.",
			duration = 0.6,
			cooldown = 15,
			unblockable = true,
			box = { x = 6, y = 7, z = 14, forward = 7 },
			hits = { { at = 0.35, damage = 3, stun = 1.5 } },
			effect = "GlassCage",
			glyph = "▢",
		},
	},
	surge = {
		name = "Clear Sky",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Prism.Dome",
				name = "Dome",
				kind = "Self",
				hint = "A dome bounces projectiles back and absorbs 20 damage for 4 s.",
				duration = 0.3,
				cooldown = 14,
				selfStatus = { kind = "Shield", duration = 4, value = 20 },
				effect = "Dome",
				glyph = "◠",
			},
			{
				id = "Prism.CrushField",
				name = "Crush Field",
				kind = "Melee",
				hint = "Squeeze a field shut in front of you.",
				duration = 0.8,
				cooldown = 12,
				box = { x = 12, y = 8, z = 12, forward = 5 },
				hits = { { at = 0.5, damage = 18, stun = 0, knockback = 20, lift = 30, ragdoll = 0.8, ender = true } },
				glyph = "▣",
			},
			{
				id = "Prism.MirrorField",
				name = "Mirror Field",
				kind = "Self",
				hint = "For 2.5 s, projectiles that touch you fly back.",
				duration = 0.2,
				cooldown = 10,
				selfStatus = { kind = "Reflect", duration = 2.5 },
				glyph = "◇",
			},
			{
				id = "Prism.PrismBurst",
				name = "Prism Burst",
				kind = "Projectile",
				hint = "Eight prism shards burst out in every direction.",
				duration = 0.6,
				cooldown = 16,
				projectiles = {
					{
						at = 0.25,
						speed = 85,
						range = 50,
						radius = 2.2,
						damage = 5,
						stun = 0.5,
						count = 8,
						spread = 315,
					},
				},
				glyph = "✳",
			},
		},
	},
	counters = {
		strong = "Blasters: shields and reflects blunt their pressure.",
		weak = "Guard-breakers and grabs that go straight through her defense.",
	},
}

return table.freeze(hero)
