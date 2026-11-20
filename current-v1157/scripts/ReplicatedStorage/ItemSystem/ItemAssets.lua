-- ItemAssets. One lookup for every roster tool's mesh.
-- meshId / MeshId and textureId / TextureId stay empty until an uploaded AI mesh is pasted in.
-- ModelAssetId is the Open Cloud Model id from art/ai/asset_ids.lua. 0 keeps the procedural parts.
-- An empty id means the game builds the procedural parts below (Neon accent, chunky colors).
-- The FBX is Z-up, 1 unit tall, centred on the ground, with -Y forward.
-- No outline hull and no black Highlight. The FBX is smooth bevels plus one emissive accent.
local M = {}

M.WHY_OUTLINE = "No outline. The FBX uses smooth bevels, weighted normals, a dark or metal base, and one emissive accent. While meshId is empty, the tool uses the procedural parts below."

local function P(shape, name, pos, size, color, material)
	return {
		shape = shape, name = name, pos = pos, rot = { 0, 0, 0 }, size = size,
		color = color, material = material or "SmoothPlastic",
	}
end

local function asset(meshSize, grip, parts, accent)
	return {
		meshId = "",
		textureId = "",
		MeshId = "",
		TextureId = "",
		meshSize = meshSize,
		grip = grip,
		parts = parts,
		accent = accent,
	}
end

-- Each tool's grip CFrame is assigned below from ItemModels (pos, rot, hold).
-- No OrbitRing on the tool. Held items do not get an idle neon ring.
M.BY_TOOL = {
	["Bonk Hammer"] = asset({ 1.4, 3.2, 1.2 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Grip", { 0, 0.7, 0 }, { 0.28, 1.4, 0.28 }, { 92, 58, 36 }, "Wood"),
		P("Cylinder", "Wrap", { 0, 0.45, 0 }, { 0.34, 0.28, 0.34 }, { 48, 36, 32 }),
		P("Block", "Head", { 0, 1.7, 0 }, { 1.35, 0.85, 0.95 }, { 196, 122, 52 }, "Wood"),
		P("Block", "CapL", { -0.62, 1.7, 0 }, { 0.16, 0.7, 0.8 }, { 70, 74, 82 }, "Metal"),
		P("Block", "CapR", { 0.62, 1.7, 0 }, { 0.16, 0.7, 0.8 }, { 70, 74, 82 }, "Metal"),
		P("Block", "Crack", { 0, 1.72, 0.42 }, { 0.18, 0.55, 0.08 }, { 72, 220, 255 }, "Neon"),
		P("Block", "Spike", { 0, 2.15, 0 }, { 0.16, 0.42, 0.16 }, { 170, 176, 186 }, "Metal"),
		P("Cylinder", "Pommel", { 0, 0.08, 0 }, { 0.28, 0.14, 0.28 }, { 70, 74, 82 }, "Metal"),
	}, { 72, 220, 255 }),
	["Boom Blaster"] = asset({ 1.5, 1.6, 1.5 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Ball", "Body", { 0, 0.7, 0 }, { 1.15, 1.15, 1.15 }, { 210, 42, 48 }),
		P("Cylinder", "Band", { 0, 0.7, 0 }, { 1.2, 0.22, 1.2 }, { 255, 196, 48 }),
		P("Cylinder", "Fuse", { 0, 1.35, 0 }, { 0.12, 0.35, 0.12 }, { 48, 32, 24 }),
		P("Ball", "Spark", { 0, 1.58, 0 }, { 0.22, 0.22, 0.22 }, { 255, 196, 48 }, "Neon"),
		P("Block", "Grip", { 0, 0.05, 0 }, { 0.28, 0.4, 0.28 }, { 40, 24, 28 }),
		P("Block", "Plate", { 0, 0.7, 0.48 }, { 0.28, 0.22, 0.08 }, { 210, 42, 48 }),
		P("Block", "Nose", { 0, 0.7, 0.62 }, { 0.16, 0.16, 0.12 }, { 255, 196, 48 }, "Neon"),
		P("Cylinder", "Collar", { 0, 1.15, 0 }, { 0.36, 0.08, 0.36 }, { 220, 170, 64 }, "Metal"),
	}, { 255, 196, 48 }),
	["Punch Glove Gun"] = asset({ 1.2, 1.1, 2.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Block", "Body", { 0, 0.35, -0.2 }, { 0.45, 0.45, 1.3 }, { 28, 28, 32 }),
		P("Cylinder", "Spring", { 0, 0.35, 0.55 }, { 0.28, 0.45, 0.28 }, { 255, 210, 64 }, "Metal"),
		P("Ball", "Glove", { 0, 0.4, 1.05 }, { 0.7, 0.7, 0.7 }, { 220, 48, 52 }),
		P("Block", "Cuff", { 0, 0.4, 0.78 }, { 0.4, 0.28, 0.16 }, { 245, 245, 245 }),
		P("Block", "Mag", { 0, 0.05, -0.15 }, { 0.22, 0.28, 0.18 }, { 28, 28, 32 }),
		P("Block", "Barrel", { 0, 0.35, 0.35 }, { 0.22, 0.22, 0.28 }, { 170, 174, 180 }, "Metal"),
		P("Ball", "Gem", { 0.18, 0.55, -0.1 }, { 0.12, 0.12, 0.12 }, { 255, 210, 64 }, "Neon"),
		P("Block", "Thumb", { 0.28, 0.55, 0.95 }, { 0.16, 0.16, 0.28 }, { 220, 48, 52 }),
	}, { 255, 210, 64 }),
	["Thunder Staff"] = asset({ 0.6, 3.2, 0.6 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Shaft", { 0, 1.1, 0 }, { 0.16, 2.0, 0.16 }, { 54, 64, 82 }, "Metal"),
		P("Cylinder", "Band", { 0, 1.5, 0 }, { 0.28, 0.12, 0.28 }, { 212, 168, 64 }, "Metal"),
		P("Ball", "Crystal", { 0, 2.25, 0 }, { 0.42, 0.42, 0.42 }, { 88, 214, 255 }, "Neon"),
		P("Block", "Prong", { 0.16, 2.15, 0 }, { 0.08, 0.4, 0.08 }, { 212, 168, 64 }, "Metal"),
		P("Block", "ProngB", { -0.16, 2.15, 0 }, { 0.08, 0.4, 0.08 }, { 212, 168, 64 }, "Metal"),
		P("Block", "WingL", { -0.28, 1.55, 0 }, { 0.4, 0.08, 0.1 }, { 212, 168, 64 }, "Metal"),
		P("Block", "WingR", { 0.28, 1.55, 0 }, { 0.4, 0.08, 0.1 }, { 212, 168, 64 }, "Metal"),
		P("Ball", "Pommel", { 0, 0.1, 0 }, { 0.16, 0.16, 0.16 }, { 88, 214, 255 }, "Neon"),
	}, { 88, 214, 255 }),
	["Stomp Boots"] = asset({ 1.4, 1.3, 2.2 }, { pos = { 0, 0, 0 }, rot = { 10, 90, 0 } }, {
		P("Block", "Boot", { 0, 0.45, 0.1 }, { 0.7, 0.7, 1.3 }, { 245, 196, 48 }),
		P("Block", "Sole", { 0, 0.12, 0.15 }, { 0.8, 0.18, 1.5 }, { 48, 32, 24 }),
		P("Block", "Cuff", { 0, 0.85, -0.35 }, { 0.62, 0.28, 0.4 }, { 245, 245, 245 }),
		P("Block", "Rune", { 0, 0.08, 0.35 }, { 0.35, 0.06, 0.35 }, { 255, 92, 36 }, "Neon"),
		P("Block", "Toe", { 0, 0.28, 0.55 }, { 0.62, 0.28, 0.4 }, { 245, 196, 48 }),
		P("Block", "Lace", { 0, 0.62, 0.05 }, { 0.16, 0.06, 0.28 }, { 245, 245, 245 }),
		P("Block", "Cap", { 0, 0.22, 0.72 }, { 0.5, 0.12, 0.22 }, { 160, 164, 172 }, "Metal"),
		P("Block", "Spike", { 0, 0.18, 0.9 }, { 0.1, 0.1, 0.16 }, { 255, 92, 36 }, "Neon"),
	}, { 255, 92, 36 }),
	["Rocket Dash"] = asset({ 0.9, 0.9, 2.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Body", { 0, 0.35, 0 }, { 0.42, 1.5, 0.42 }, { 236, 240, 244 }),
		P("Ball", "Nose", { 0, 0.35, -0.85 }, { 0.42, 0.42, 0.42 }, { 255, 106, 32 }),
		P("Wedge", "Fin", { 0.28, 0.35, 0.45 }, { 0.28, 0.4, 0.45 }, { 255, 106, 32 }),
		P("Wedge", "FinB", { -0.28, 0.35, 0.45 }, { 0.28, 0.4, 0.45 }, { 255, 106, 32 }),
		P("Ball", "Nozzle", { 0, 0.35, 0.85 }, { 0.28, 0.28, 0.28 }, { 255, 106, 32 }, "Neon"),
		P("Cylinder", "TankL", { -0.22, 0.35, 0 }, { 0.28, 1.2, 0.28 }, { 236, 240, 244 }),
		P("Cylinder", "TankR", { 0.22, 0.35, 0 }, { 0.28, 1.2, 0.28 }, { 236, 240, 244 }),
		P("Block", "Strap", { 0, 0.55, 0.2 }, { 0.7, 0.08, 0.12 }, { 28, 28, 32 }),
	}, { 255, 106, 32 }),
	["Grapple Hook"] = asset({ 1.2, 1.6, 1.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Spool", { 0, 0.4, 0 }, { 0.55, 0.35, 0.55 }, { 212, 168, 64 }, "Metal"),
		P("Block", "Hook", { 0, 1.05, 0.15 }, { 0.16, 0.7, 0.16 }, { 36, 168, 156 }, "Metal"),
		P("Block", "Tip", { 0.22, 1.35, 0.15 }, { 0.4, 0.14, 0.14 }, { 36, 168, 156 }, "Metal"),
		P("Ball", "Latch", { 0.4, 1.35, 0.15 }, { 0.2, 0.2, 0.2 }, { 255, 204, 72 }, "Neon"),
		P("Block", "Shank", { 0, 0.85, 0.15 }, { 0.14, 0.4, 0.14 }, { 36, 168, 156 }, "Metal"),
		P("Block", "Grip", { 0, 0.12, 0 }, { 0.18, 0.16, 0.18 }, { 28, 30, 34 }),
		P("Block", "Barb", { 0.42, 1.22, 0.15 }, { 0.12, 0.16, 0.1 }, { 180, 184, 190 }, "Metal"),
		P("Cylinder", "Cable", { 0, 0.4, 0 }, { 0.4, 0.08, 0.4 }, { 36, 168, 156 }, "Metal"),
	}, { 255, 204, 72 }),
	["Bounce Pad"] = asset({ 1.8, 0.9, 1.8 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Base", { 0, 0.12, 0 }, { 1.5, 0.18, 1.5 }, { 255, 92, 168 }),
		P("Cylinder", "Spring", { 0, 0.45, 0 }, { 0.45, 0.45, 0.45 }, { 255, 220, 64 }, "Metal"),
		P("Cylinder", "Top", { 0, 0.75, 0 }, { 1.15, 0.12, 1.15 }, { 255, 245, 250 }),
		P("Cylinder", "Lip", { 0, 0.84, 0 }, { 1.25, 0.06, 1.25 }, { 255, 92, 168 }),
		P("Ball", "Core", { 0, 0.5, 0 }, { 0.18, 0.18, 0.18 }, { 255, 220, 64 }, "Neon"),
		P("Cylinder", "Bolt", { 0.55, 0.16, 0 }, { 0.08, 0.06, 0.08 }, { 255, 220, 64 }, "Metal"),
		P("Cylinder", "Rim", { 0, 0.2, 0 }, { 1.1, 0.06, 1.1 }, { 40, 20, 28 }),
		P("Block", "Rune", { 0, 0.82, 0.4 }, { 0.22, 0.04, 0.22 }, { 255, 220, 64 }, "Neon"),
	}, { 255, 220, 64 }),
	["Blink Crystal"] = asset({ 0.9, 1.6, 0.9 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Block", "Gem", { 0, 0.7, 0 }, { 0.55, 0.9, 0.55 }, { 168, 92, 255 }),
		P("Ball", "Core", { 0, 0.75, 0 }, { 0.28, 0.28, 0.28 }, { 255, 230, 120 }, "Neon"),
		P("Cylinder", "Cap", { 0, 0.2, 0 }, { 0.4, 0.16, 0.4 }, { 212, 168, 64 }, "Metal"),
		P("Block", "Shard", { 0.16, 0.85, 0 }, { 0.1, 0.28, 0.1 }, { 168, 92, 255 }),
		P("Block", "Grip", { 0, 0.08, 0 }, { 0.14, 0.16, 0.14 }, { 28, 16, 36 }),
		P("Ball", "Pommel", { 0, 0.02, 0 }, { 0.12, 0.12, 0.12 }, { 255, 230, 120 }, "Neon"),
		P("Block", "Wing", { 0.22, 0.28, 0 }, { 0.28, 0.06, 0.08 }, { 212, 168, 64 }, "Metal"),
		P("Cylinder", "Band", { 0, 0.32, 0 }, { 0.36, 0.06, 0.36 }, { 212, 168, 64 }, "Metal"),
	}, { 255, 230, 120 }),
	["Banana Peel"] = asset({ 0.7, 0.5, 1.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Wedge", "Peel", { 0, 0.15, 0.1 }, { 0.45, 0.2, 0.9 }, { 255, 214, 48 }),
		P("Wedge", "PeelB", { 0.2, 0.12, -0.15 }, { 0.35, 0.16, 0.7 }, { 255, 196, 32 }),
		P("Cylinder", "Stem", { 0, 0.22, -0.45 }, { 0.12, 0.28, 0.12 }, { 120, 72, 32 }),
		P("Wedge", "Inner", { 0, 0.18, 0.05 }, { 0.22, 0.1, 0.5 }, { 250, 236, 140 }),
		P("Block", "Tip", { 0, 0.08, 0.4 }, { 0.12, 0.08, 0.16 }, { 120, 72, 32 }),
		P("Ball", "Spot", { 0.08, 0.16, 0.15 }, { 0.08, 0.06, 0.1 }, { 120, 72, 32 }),
		P("Ball", "Crown", { 0, 0.16, -0.32 }, { 0.14, 0.14, 0.14 }, { 120, 72, 32 }),
		P("Ball", "Gem", { 0, 0.28, 0 }, { 0.08, 0.08, 0.08 }, { 255, 230, 120 }, "Neon"),
	}, { 255, 214, 48 }),
	["Snap Trap"] = asset({ 1.6, 0.6, 1.4 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Block", "Base", { 0, 0.1, 0 }, { 1.2, 0.16, 0.8 }, { 176, 48, 48 }),
		P("Wedge", "JawL", { -0.35, 0.28, 0 }, { 0.55, 0.28, 0.7 }, { 168, 174, 184 }, "Metal"),
		P("Wedge", "JawR", { 0.35, 0.28, 0 }, { 0.55, 0.28, 0.7 }, { 168, 174, 184 }, "Metal"),
		P("Block", "Tooth", { 0, 0.22, 0.2 }, { 0.1, 0.16, 0.1 }, { 220, 48, 48 }, "Neon"),
		P("Cylinder", "Hinge", { 0, 0.22, 0 }, { 0.12, 0.7, 0.12 }, { 40, 42, 48 }, "Metal"),
		P("Block", "Spring", { 0, 0.24, -0.28 }, { 0.16, 0.12, 0.16 }, { 220, 48, 48 }),
		P("Block", "Plate", { 0, 0.16, 0 }, { 0.7, 0.06, 0.45 }, { 36, 38, 44 }, "Metal"),
		P("Cylinder", "Bolt", { 0.4, 0.12, -0.2 }, { 0.08, 0.06, 0.08 }, { 180, 184, 190 }, "Metal"),
	}, { 220, 48, 48 }),
	["Spring Mine"] = asset({ 1.3, 0.9, 1.3 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Body", { 0, 0.22, 0 }, { 1.05, 0.32, 1.05 }, { 150, 72, 220 }),
		P("Cylinder", "Coil", { 0, 0.55, 0 }, { 0.4, 0.4, 0.4 }, { 255, 220, 48 }, "Metal"),
		P("Ball", "Cap", { 0, 0.82, 0 }, { 0.32, 0.32, 0.32 }, { 255, 220, 48 }, "Neon"),
		P("Cylinder", "Plate", { 0, 0.06, 0 }, { 1.15, 0.08, 1.15 }, { 28, 16, 36 }),
		P("Cylinder", "Neck", { 0, 0.68, 0 }, { 0.22, 0.12, 0.22 }, { 170, 174, 180 }, "Metal"),
		P("Cylinder", "Foot", { 0.35, 0.08, 0.35 }, { 0.1, 0.1, 0.1 }, { 170, 174, 180 }, "Metal"),
		P("Block", "Spike", { 0.28, 0.16, -0.28 }, { 0.08, 0.12, 0.08 }, { 255, 220, 48 }, "Neon"),
		P("Block", "Stripe", { 0, 0.22, 0.48 }, { 0.28, 0.08, 0.04 }, { 255, 220, 48 }, "Neon"),
	}, { 255, 220, 48 }),
	["Fake Item Box"] = asset({ 1.3, 1.3, 1.3 }, { pos = { 0, 0, 0 }, rot = { 0, 20, 0 } }, {
		P("Block", "Crate", { 0, 0.55, 0 }, { 1.05, 1.05, 1.05 }, { 255, 196, 48 }),
		P("Block", "Ribbon", { 0, 0.55, 0 }, { 0.18, 1.12, 1.12 }, { 255, 92, 168 }),
		P("Block", "RibbonB", { 0, 0.55, 0 }, { 1.12, 1.12, 0.18 }, { 255, 92, 168 }),
		P("Ball", "Mark", { 0, 1.2, 0 }, { 0.28, 0.28, 0.28 }, { 255, 255, 255 }, "Neon"),
		P("Block", "Lid", { 0, 1.05, 0 }, { 1.08, 0.1, 1.08 }, { 196, 140, 64 }, "Wood"),
		P("Block", "Bow", { 0.16, 1.18, 0 }, { 0.22, 0.12, 0.1 }, { 255, 92, 168 }),
		P("Block", "Bracket", { 0.46, 0.55, 0.46 }, { 0.12, 0.9, 0.12 }, { 220, 170, 64 }, "Metal"),
		P("Cylinder", "Nail", { 0.32, 1.08, 0.32 }, { 0.06, 0.06, 0.06 }, { 220, 170, 64 }, "Metal"),
	}, { 255, 92, 168 }),
	["Giant Potion"] = asset({ 0.8, 1.6, 0.8 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Bottle", { 0, 0.55, 0 }, { 0.55, 0.85, 0.55 }, { 64, 200, 72 }, "Glass"),
		P("Cylinder", "Neck", { 0, 1.1, 0 }, { 0.22, 0.28, 0.22 }, { 64, 200, 72 }, "Glass"),
		P("Cylinder", "Cork", { 0, 1.32, 0 }, { 0.2, 0.16, 0.2 }, { 120, 78, 40 }, "Wood"),
		P("Cylinder", "Liquid", { 0, 0.45, 0 }, { 0.4, 0.45, 0.4 }, { 180, 255, 96 }, "Neon"),
		P("Block", "Label", { 0, 0.5, 0.26 }, { 0.22, 0.28, 0.04 }, { 220, 180, 72 }),
		P("Ball", "Gem", { 0, 0.5, 0.3 }, { 0.1, 0.1, 0.1 }, { 180, 255, 96 }, "Neon"),
		P("Cylinder", "Foot", { 0, 0.08, 0 }, { 0.36, 0.08, 0.36 }, { 48, 100, 56 }),
		P("Block", "Vine", { 0.16, 0.6, 0 }, { 0.06, 0.4, 0.06 }, { 36, 110, 48 }),
	}, { 180, 255, 96 }),
	["Bubble Shield"] = asset({ 1.2, 1.2, 0.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Ring", { 0, 0.45, 0 }, { 0.85, 0.12, 0.85 }, { 212, 168, 64 }, "Metal"),
		P("Ball", "Bubble", { 0, 0.55, 0 }, { 0.7, 0.7, 0.7 }, { 120, 220, 255 }, "Glass"),
		P("Ball", "Boss", { 0, 0.55, 0.28 }, { 0.18, 0.18, 0.18 }, { 245, 250, 255 }, "Neon"),
		P("Block", "Grip", { 0, 0.2, -0.1 }, { 0.12, 0.32, 0.12 }, { 24, 32, 40 }),
		P("Block", "Spike", { 0, 0.55, 0.42 }, { 0.08, 0.08, 0.14 }, { 212, 168, 64 }, "Metal"),
		P("Cylinder", "Rivet", { 0.28, 0.4, 0.1 }, { 0.06, 0.05, 0.06 }, { 212, 168, 64 }, "Metal"),
		P("Block", "Handle", { 0.12, 0.35, -0.05 }, { 0.06, 0.22, 0.08 }, { 212, 168, 64 }, "Metal"),
		P("Block", "Plate", { 0, 0.5, 0.22 }, { 0.22, 0.22, 0.06 }, { 212, 168, 64 }, "Metal"),
	}, { 120, 220, 255 }),
	["Speed Soda"] = asset({ 0.55, 1.4, 0.55 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Can", { 0, 0.55, 0 }, { 0.4, 0.95, 0.4 }, { 220, 40, 56 }),
		P("Cylinder", "Band", { 0, 0.7, 0 }, { 0.42, 0.16, 0.42 }, { 245, 245, 245 }),
		P("Block", "Bolt", { 0, 0.55, 0.18 }, { 0.12, 0.4, 0.04 }, { 88, 220, 255 }, "Neon"),
		P("Cylinder", "Top", { 0, 1.02, 0 }, { 0.38, 0.06, 0.38 }, { 190, 194, 200 }, "Metal"),
		P("Block", "Tab", { 0.08, 1.08, 0 }, { 0.12, 0.04, 0.06 }, { 190, 194, 200 }, "Metal"),
		P("Block", "Stripe", { 0, 0.78, 0.18 }, { 0.22, 0.05, 0.04 }, { 88, 220, 255 }, "Neon"),
		P("Ball", "Bubble", { 0.1, 0.4, 0.16 }, { 0.08, 0.08, 0.08 }, { 88, 220, 255 }, "Neon"),
		P("Block", "Label", { 0, 0.55, 0.16 }, { 0.16, 0.28, 0.04 }, { 245, 245, 246 }),
	}, { 88, 220, 255 }),
	["Angel Wings"] = asset({ 1.8, 1.2, 0.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Wedge", "WingL", { -0.45, 0.55, 0 }, { 0.7, 0.7, 0.12 }, { 245, 245, 250 }),
		P("Wedge", "WingR", { 0.45, 0.55, 0 }, { 0.7, 0.7, 0.12 }, { 245, 245, 250 }),
		P("Block", "Gem", { 0, 0.55, 0.08 }, { 0.16, 0.16, 0.1 }, { 255, 214, 96 }, "Neon"),
		P("Block", "Grip", { 0, 0.15, 0 }, { 0.16, 0.35, 0.16 }, { 212, 168, 64 }, "Metal"),
		P("Wedge", "FeatherL", { -0.7, 0.4, 0 }, { 0.45, 0.4, 0.08 }, { 250, 244, 230 }),
		P("Wedge", "FeatherR", { 0.7, 0.4, 0 }, { 0.45, 0.4, 0.08 }, { 250, 244, 230 }),
		P("Block", "Trim", { -0.4, 0.7, 0 }, { 0.35, 0.06, 0.06 }, { 255, 214, 96 }, "Metal"),
		P("Block", "Clasp", { 0, 0.4, 0 }, { 0.12, 0.22, 0.1 }, { 255, 214, 96 }, "Metal"),
	}, { 255, 214, 96 }),
	["Ice Wall"] = asset({ 0.8, 1.2, 0.5 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Block", "Brick", { 0, 0.45, 0 }, { 0.55, 0.7, 0.35 }, { 186, 230, 248 }, "Glass"),
		P("Block", "Frost", { 0, 0.45, 0.16 }, { 0.28, 0.4, 0.06 }, { 120, 210, 255 }, "Neon"),
		P("Block", "Cap", { 0, 0.85, 0 }, { 0.4, 0.12, 0.28 }, { 245, 250, 255 }),
		P("Block", "Shard", { 0.16, 0.55, 0 }, { 0.16, 0.55, 0.16 }, { 186, 230, 248 }, "Glass"),
		P("Block", "Slab", { -0.12, 0.4, 0 }, { 0.22, 0.4, 0.2 }, { 160, 210, 235 }, "Glass"),
		P("Block", "Seam", { 0, 0.5, 0.14 }, { 0.04, 0.3, 0.04 }, { 120, 210, 255 }, "Neon"),
		P("Cylinder", "Rivet", { 0.22, 0.1, 0.12 }, { 0.06, 0.05, 0.06 }, { 245, 250, 255 }),
		P("Ball", "Core", { 0, 0.4, 0.1 }, { 0.12, 0.12, 0.12 }, { 120, 210, 255 }, "Neon"),
	}, { 120, 210, 255 }),
	["Meteor Strike"] = asset({ 1.2, 1.2, 1.2 }, { pos = { 0, 0, 0 }, rot = { 0, 30, 0 } }, {
		P("Ball", "Rock", { 0, 0.55, 0 }, { 0.9, 0.9, 0.9 }, { 48, 36, 40 }),
		P("Block", "Crack", { 0, 0.6, 0.35 }, { 0.12, 0.5, 0.08 }, { 255, 120, 32 }, "Neon"),
		P("Block", "CrackB", { 0.2, 0.45, 0.3 }, { 0.35, 0.08, 0.08 }, { 255, 120, 32 }, "Neon"),
		P("Ball", "Chunk", { 0.28, 0.6, 0.1 }, { 0.28, 0.28, 0.28 }, { 32, 22, 26 }),
		P("Block", "Seam", { -0.15, 0.5, 0.28 }, { 0.06, 0.28, 0.06 }, { 255, 120, 32 }, "Neon"),
		P("Ball", "Heart", { 0, 0.55, 0.2 }, { 0.16, 0.16, 0.16 }, { 255, 120, 32 }, "Neon"),
		P("Block", "Crust", { 0.1, 0.4, -0.15 }, { 0.3, 0.22, 0.22 }, { 24, 16, 18 }),
		P("Block", "Spike", { 0.22, 0.75, -0.1 }, { 0.1, 0.16, 0.1 }, { 48, 36, 40 }),
	}, { 255, 120, 32 }),
	["Tornado Fan"] = asset({ 1.4, 1.2, 0.5 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Hub", { 0, 0.45, 0 }, { 0.4, 0.2, 0.4 }, { 48, 180, 96 }),
		P("Block", "Blade", { 0, 0.45, 0 }, { 1.2, 0.12, 0.18 }, { 245, 245, 250 }),
		P("Block", "BladeB", { 0, 0.45, 0 }, { 0.18, 0.12, 1.2 }, { 245, 245, 250 }),
		P("Block", "Handle", { 0, 0.1, -0.15 }, { 0.16, 0.4, 0.16 }, { 32, 40, 36 }),
		P("Ball", "Core", { 0, 0.45, 0 }, { 0.22, 0.22, 0.22 }, { 210, 255, 220 }, "Neon"),
		P("Cylinder", "Cage", { 0, 0.45, 0 }, { 0.9, 0.08, 0.9 }, { 140, 150, 155 }, "Metal"),
		P("Block", "Bar", { 0.4, 0.45, 0 }, { 0.06, 0.28, 0.06 }, { 140, 150, 155 }, "Metal"),
		P("Block", "Grip", { 0, 0.08, -0.05 }, { 0.14, 0.12, 0.12 }, { 48, 140, 80 }),
		P("Ball", "Gem", { 0, 0.2, -0.12 }, { 0.1, 0.1, 0.1 }, { 210, 255, 220 }, "Neon"),
	}, { 210, 255, 220 }),
}

local Models = require("./ItemModels")

local function readAssetIds()
	local okScript, scriptObj = pcall(function()
		return script
	end)
	if okScript and typeof(scriptObj) == "Instance" and scriptObj.Parent then
		local ok, ids = pcall(function()
			return require(scriptObj.Parent:WaitForChild("AssetIds"))
		end)
		if ok and type(ids) == "table" then
			return ids
		end
	end
	local ok, ids = pcall(function()
		return require("../../../../art/ai/asset_ids")
	end)
	if ok and type(ids) == "table" then
		return ids
	end
	return {}
end

local ASSET_IDS = readAssetIds()
for name, spec in pairs(M.BY_TOOL) do
	local slug = Models.slugFor(name)
	spec.slug = slug
	spec.ModelAssetId = Models.idOf(ASSET_IDS, slug)
	local g = Models.gripFor(slug, spec.meshSize)
	spec.modelGrip = g
	local TARGET = {
		bonk_hammer = 5, boom_blaster = 3.6, punch_glove_gun = 4.2, thunder_staff = 5,
		stomp_boots = 2.2, rocket_dash = 4.4, grapple_hook = 3.8, bounce_pad = 4.2,
		blink_crystal = 3.5, banana_peel = 3.6, snap_trap = 4, spring_mine = 3.8,
		fake_item_box = 4.2, giant_potion = 3.6, bubble_shield = 3.5, speed_soda = 3.5,
		angel_wings = 4.8, ice_wall = 3.8, meteor_strike = 4.2, tornado_fan = 4,
	}
	spec.targetLength = TARGET[slug] or 4
	-- Hand CFrame: offset plus rotation, one per item. Worn items ignore it while equipped.
	spec.grip = { pos = g.pos, rot = g.rot }
end

function M.get(name)
	return M.BY_TOOL[name]
end

function M.idsEmpty(spec)
	return type(spec) == "table"
		and spec.meshId == "" and spec.textureId == ""
		and spec.MeshId == "" and spec.TextureId == ""
end

function M.fallbackOk(spec)
	if type(spec) ~= "table" or type(spec.parts) ~= "table" or #spec.parts < 8 then return false end
	local neon = false
	for _, p in ipairs(spec.parts) do
		if p.name == "OrbitRing" then return false end
		if p.material == "Neon" then neon = true end
		if type(p.size) ~= "table" or #p.size ~= 3 then return false end
		for i = 1, 3 do
			if type(p.size[i]) ~= "number" or p.size[i] < 0.04 or p.size[i] > 4 then return false end
		end
	end
	return neon
end

return M
