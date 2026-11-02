--!strict
-- Lead Dev's Codex: unregistered proposal for master 712150e. See New Heroes.md.
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local function strike(id: string, name: string, at: number, duration: number, cooldown: number, damage: number, ender: boolean): Types.Move
	return {
		id = "Bellbrace." .. id, name = name, kind = "Melee",
		hint = if ender then "A slow, blockable finishing push." else "A short, blockable cuff strike.",
		duration = duration, cooldown = cooldown, glyph = if ender then "!" else ">",
		box = { x = 6, y = 6, z = 7, forward = 4, maxTargets = 1 },
		hits = { { at = at, damage = damage, stun = if ender then 0 else 0.35,
			knockback = if ender then 55 else 15, ragdoll = if ender then 0.8 else nil, ender = ender } },
	}
end
local function brace(id: string): Types.Move
	return { id = "Bellbrace." .. id, name = "Brace Beat", kind = "Self", hint = "Brief counter; bait it out.",
		duration = 0.3, cooldown = 14, selfStatus = { kind = "Counter", duration = 0.45, value = 4 }, glyph = "[]" }
end
local function sweep(id: string, damage: number): Types.Move
	local move = strike(id, "Low Note", 0.35, 0.7, 10, damage, false)
	move.hits = { { at = 0.35, damage = damage, stun = 0, knockback = 32 } }
	return move
end
local hero: Types.Hero = {
	id = "Bellbrace", name = HeroNames.Bellbrace, role = "Striker", tagline = "Make room for the next beat.",
	difficulty = 2, walkSpeed = 16, weight = "Medium", tier = 1, motif = "Sunburst",
	palette = { primary = { 48, 57, 94 }, secondary = { 27, 32, 51 }, trim = { 190, 118, 74 },
		glow = { 146, 210, 233 }, skin = { 172, 119, 84 }, aura = { 190, 158, 116 } },
	gear = { { attach = "RightLowerArm", shape = "Block", size = { 1.2, 0.9, 1.2 }, offset = { 0, 0, 0 }, color = "trim" },
		{ attach = "LeftLowerArm", shape = "Block", size = { 1.2, 0.9, 1.2 }, offset = { 0, 0, 0 }, color = "trim" } },
	m1 = Common.m1({ prefix = "Bellbrace", names = { "Knuckle Tap", "Cuff Cross", "Shoulder Beat", "Bass Push" } }),
	skills = { strike("PocketBeat", "Pocket Beat", 0.25, 0.55, 8, 7, false), sweep("LowNote", 8), brace("BraceBeat"),
		strike("ClosingChord", "Closing Chord", 0.55, 0.95, 16, 12, true) },
	surge = { name = "Full Measure", m1Multiplier = 1.15, skills = {
		strike("SurgePocket", "Strong Beat", 0.25, 0.55, 8, 9, false), sweep("SurgeLow", 10), brace("SurgeBrace"),
		strike("SurgeChord", "Final Measure", 0.55, 0.95, 16, 16, true) } },
	counters = { strong = "Punishes missed close-range moves.", weak = "Long reach and patient counter baiting." },
}
return table.freeze(hero)
