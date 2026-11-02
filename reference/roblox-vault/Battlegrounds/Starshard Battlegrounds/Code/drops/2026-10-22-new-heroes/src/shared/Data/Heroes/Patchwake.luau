--!strict
-- Lead Dev's Codex: unregistered proposal for master 712150e. All support is self-only.
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local function defense(id: string, armor: boolean, surge: boolean): Types.Move
	return { id = "Patchwake." .. id, name = if armor then "Cushion Up" else "Foam Brace", kind = "Self",
		hint = "Self-only protection. No healing or ally buff.", duration = 0.3, cooldown = if armor then 15 else 14,
		selfStatus = if armor then { kind = "Armor", duration = 1.5, value = if surge then 0.3 else 0.2 }
			else { kind = "Shield", duration = if surge then 3 else 2.5, value = if surge then 18 else 12 }, glyph = "[]" }
end
local function push(id: string, ender: boolean, surge: boolean): Types.Move
	return { id = "Patchwake." .. id, name = if ender then "Packdown" else "Clear Lane", kind = "Melee",
		hint = if ender then "Slow, blockable pack slam." else "Push away nearby fighters.", glyph = ">>",
		duration = if ender then 1 else 0.65, cooldown = if ender then 17 else 9,
		box = { x = 8, y = 6, z = 7, forward = 4, maxTargets = if ender then 1 else 3 },
		hits = { { at = if ender then 0.6 else 0.35,
			damage = if ender then (if surge then 15 else 11) else (if surge then 9 else 7), stun = 0,
			knockback = if ender then 50 else 45, ragdoll = if ender then 0.8 else nil, ender = ender } } }
end
local hero: Types.Hero = {
	id = "Patchwake", name = HeroNames.Patchwake, role = "Support", tagline = "Ready for the next round.",
	difficulty = 1, walkSpeed = 16, weight = "Medium", tier = 1, motif = "Prism",
	palette = { primary = { 38, 109, 112 }, secondary = { 28, 58, 65 }, trim = { 240, 157, 72 },
		glow = { 153, 226, 206 }, skin = { 118, 78, 58 }, aura = { 200, 236, 222 } },
	gear = { { attach = "RightLowerArm", shape = "Block", size = { 1.3, 1.1, 1.3 }, offset = { 0, 0, 0 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 2.1, 0.35, 1.2 }, offset = { 0, 0.7, 0 }, color = "glow" } },
	m1 = Common.m1({ prefix = "Patchwake", names = { "Pad Tap", "Tool Cuff", "Brace Palm", "Clear Space" } }),
	skills = { defense("FoamBrace", false, false), push("ClearLane", false, false), defense("CushionUp", true, false), push("Packdown", true, false) },
	surge = { name = "Ready Again", m1Multiplier = 1.1, skills = {
		defense("SurgeFoam", false, true), push("SurgeLane", false, true), defense("SurgeCushion", true, true), push("SurgePackdown", true, true) } },
	counters = { strong = "Survives brief pressure and creates breathing room.", weak = "Patient opponents, guard breakers and long-range pressure." },
}
return table.freeze(hero)
