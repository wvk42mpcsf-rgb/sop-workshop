--!strict
-- STORMANVIL (names-r1; was "Storm King"): a thunder-maul bruiser (roster homage pass, 2026-10-23). Archetype: "storm god with a returning
-- hammer". Original look: slate and pewter storm plate, a squared anvil-head maul of our own shape, a short
-- three-point light crown. No winged helm, no red cape, no runed square hammer head. No behavior module needed.
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local hero: Types.Hero = {
	id = "Storm",
	name = HeroNames.Storm,
	role = "Bruiser",
	tagline = "Call the storm. Swing the anvil.",
	difficulty = 2,
	walkSpeed = 15,
	weight = "Heavy",
	tier = 2,
	motif = "Sunburst",
	palette = {
		primary = { 64, 74, 98 }, -- storm-slate plate
		secondary = { 38, 40, 52 }, -- charcoal
		trim = { 170, 176, 190 }, -- pewter
		glow = { 176, 150, 255 }, -- violet-white lightning
		skin = { 214, 170, 136 },
		aura = { 222, 214, 255 },
	},
	gear = {
		-- Anvil-head maul: a long grip and a wide wedge-ended head.
		{
			attach = "RightHand",
			shape = "Cylinder",
			size = { 3.2, 0.3, 0.3 },
			offset = { 0, -0.6, 0 },
			rotation = { 0, 0, 90 },
			color = "secondary",
		},
		{ attach = "RightHand", shape = "Block", size = { 1.9, 0.9, 0.9 }, offset = { 0, -2.2, 0 }, color = "trim" },
		{
			attach = "RightHand",
			shape = "Block",
			size = { 2.0, 0.2, 1.0 },
			offset = { 0, -2.2, 0 },
			color = "glow",
			neon = true,
		},
		-- Broad storm-cloud pauldrons.
		{ attach = "UpperTorso", shape = "Block", size = { 3.0, 0.5, 1.4 }, offset = { 0, 0.85, 0 }, color = "trim" },
		-- A short three-point light crown.
		{
			attach = "Head",
			shape = "Wedge",
			size = { 0.2, 0.45, 0.3 },
			offset = { 0, 0.75, -0.3 },
			color = "glow",
			neon = true,
		},
		{
			attach = "Head",
			shape = "Wedge",
			size = { 0.2, 0.35, 0.3 },
			offset = { -0.4, 0.7, -0.25 },
			color = "glow",
			neon = true,
		},
		{
			attach = "Head",
			shape = "Wedge",
			size = { 0.2, 0.35, 0.3 },
			offset = { 0.4, 0.7, -0.25 },
			color = "glow",
			neon = true,
		},
	},
	m1 = Common.m1({
		prefix = "Storm",
		names = { "Maul Swing", "Maul Swing", "Thunder Clap", "Anvil Drop" },
		speed = 1.1,
		finisherArmor = 0.3,
	}),
	skills = {
		{
			id = "Storm.MaulToss",
			name = "Maul Toss",
			kind = "Projectile",
			hint = "Hurl the maul: it smashes through and flies back to your hand.",
			duration = 0.5,
			cooldown = 9,
			projectiles = {
				{
					at = 0.2,
					speed = 70,
					range = 55,
					radius = 2.8,
					damage = 8,
					stun = 0.6,
					knockback = 14,
					returns = true,
				},
			},
			glyph = "⚒",
		},
		{
			id = "Storm.Skybolt",
			name = "Skybolt",
			kind = "Melee",
			hint = "Raise the maul: a lightning column strikes the spot ahead.",
			duration = 0.7,
			cooldown = 12,
			box = { x = 7, y = 14, z = 7, forward = 12 },
			hits = { { at = 0.45, damage = 11, stun = 0, knockback = 20, lift = 35, ragdoll = 0.9 } },
			glyph = "ϟ",
		},
		{
			id = "Storm.ThunderHop",
			name = "Thunder Hop",
			kind = "Melee",
			hint = "Leap forward and land in a crackling ring.",
			duration = 0.8,
			cooldown = 13,
			rush = 14,
			box = { x = 12, y = 7, z = 12, forward = 2 },
			hits = { { at = 0.5, damage = 10, stun = 0, knockback = 30, lift = 30, ragdoll = 0.9 } },
			glyph = "✺",
		},
		{
			id = "Storm.StaticGrab",
			name = "Static Grab",
			kind = "Grab",
			hint = "Grab, jolt and fling. Can't be blocked.",
			duration = 0.85,
			cooldown = 15,
			unblockable = true,
			box = { x = 5, y = 6, z = 5, forward = 3 },
			hits = { { at = 0.3, damage = 11, stun = 0, knockback = 38, lift = 24, ragdoll = 1.0 } },
			glyph = "✋",
		},
	},
	surge = {
		name = "Storm Crown",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Storm.ThunderVolley",
				name = "Thunder Volley",
				kind = "Melee",
				hint = "Four crackling maul blows; the last one launches.",
				duration = 0.85,
				cooldown = 10,
				box = { x = 6, y = 6, z = 7, forward = 3.5 },
				hits = {
					{ at = 0.15, damage = 4, stun = 0.45 },
					{ at = 0.3, damage = 4, stun = 0.45 },
					{ at = 0.45, damage = 4, stun = 0.45 },
					{ at = 0.62, damage = 5, stun = 0, knockback = 45, lift = 30, ragdoll = 1.0 },
				},
				glyph = "ϟ",
			},
			{
				id = "Storm.CrownBolts",
				name = "Crown Bolts",
				kind = "Projectile",
				hint = "Three bolts fork out from the crown.",
				duration = 0.5,
				cooldown = 9,
				projectiles = {
					{ at = 0.2, speed = 90, range = 60, radius = 2.2, damage = 6, stun = 0.5, count = 3, spread = 24 },
				},
				glyph = "ϟ",
			},
			{
				id = "Storm.StormSkin",
				name = "Storm Skin",
				kind = "Self",
				hint = "For 2 s, crackling plate shrugs off 70% of every hit.",
				duration = 0.2,
				cooldown = 14,
				selfStatus = { kind = "Armor", duration = 2, value = 0.7 },
				glyph = "⛨",
			},
			{
				id = "Storm.SkySplitter",
				name = "Sky Splitter",
				kind = "Melee",
				hint = "A huge leaping maul slam with a thunderclap. Breaks guard.",
				duration = 1.0,
				cooldown = 20,
				rush = 10,
				guardBreak = true,
				box = { x = 18, y = 10, z = 18, forward = 3 },
				hits = { { at = 0.7, damage = 23, stun = 0, knockback = 35, lift = 50, ragdoll = 1.2, ender = true } },
				glyph = "✹",
			},
		},
	},
	counters = {
		strong = "Bruisers: Static Grab can't be blocked.",
		weak = "Speedsters: the big swings are easy to dodge.",
	},
}

return table.freeze(hero)
