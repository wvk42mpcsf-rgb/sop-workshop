-- ItemAssets. One lookup for every roster tool's mesh.
-- meshId and textureId stay empty until the owner uploads art/export/*.fbx and pastes the ids.
-- An empty meshId means the game builds the procedural parts below (Neon accent, chunky colors).
-- Outlines: the Blender export bakes an inverted hull into the mesh, because Roblox has no outline
-- shader. Procedural tools (empty id) parent a Highlight with DepthMode Occluded instead.
local M = {}

M.WHY_OUTLINE = "Inverted hull is baked into the FBX (flipped normals, black, slightly larger). Roblox has no outline shader, so the hull has to live in the mesh. While meshId is empty, the tool uses a black Highlight (DepthMode Occluded) as the stand-in."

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
		meshSize = meshSize,
		grip = grip,
		parts = parts,
		accent = accent,
	}
end

-- Grip origin is the hand. Visuals grow up from there. OrbitRing is the idle accent the client spins.
M.BY_TOOL = {
	["Bonk Hammer"] = asset({ 1.4, 3.2, 1.2 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Grip", { 0, 0.7, 0 }, { 0.28, 1.4, 0.28 }, { 92, 58, 36 }, "Wood"),
		P("Cylinder", "Wrap", { 0, 0.45, 0 }, { 0.34, 0.28, 0.34 }, { 48, 36, 32 }),
		P("Block", "Head", { 0, 1.7, 0 }, { 1.35, 0.85, 0.95 }, { 196, 122, 52 }, "Wood"),
		P("Block", "CapL", { -0.62, 1.7, 0 }, { 0.16, 0.7, 0.8 }, { 70, 74, 82 }, "Metal"),
		P("Block", "CapR", { 0.62, 1.7, 0 }, { 0.16, 0.7, 0.8 }, { 70, 74, 82 }, "Metal"),
		P("Block", "Crack", { 0, 1.72, 0.42 }, { 0.18, 0.55, 0.08 }, { 72, 220, 255 }, "Neon"),
		P("Cylinder", "OrbitRing", { 0, 2.25, 0 }, { 0.9, 0.06, 0.9 }, { 72, 220, 255 }, "Neon"),
	}, { 72, 220, 255 }),
	["Boom Blaster"] = asset({ 1.5, 1.6, 1.5 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Ball", "Body", { 0, 0.7, 0 }, { 1.15, 1.15, 1.15 }, { 210, 42, 48 }),
		P("Cylinder", "Band", { 0, 0.7, 0 }, { 1.2, 0.22, 1.2 }, { 255, 196, 48 }),
		P("Cylinder", "Fuse", { 0, 1.35, 0 }, { 0.12, 0.35, 0.12 }, { 48, 32, 24 }),
		P("Ball", "Spark", { 0, 1.58, 0 }, { 0.22, 0.22, 0.22 }, { 255, 196, 48 }, "Neon"),
		P("Block", "Grip", { 0, 0.05, 0 }, { 0.28, 0.4, 0.28 }, { 40, 24, 28 }),
		P("Cylinder", "OrbitRing", { 0, 1.15, 0 }, { 1.45, 0.06, 1.45 }, { 255, 196, 48 }, "Neon"),
	}, { 255, 196, 48 }),
	["Punch Glove Gun"] = asset({ 1.2, 1.1, 2.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Block", "Body", { 0, 0.35, -0.2 }, { 0.45, 0.45, 1.3 }, { 28, 28, 32 }),
		P("Cylinder", "Spring", { 0, 0.35, 0.55 }, { 0.28, 0.45, 0.28 }, { 255, 210, 64 }, "Metal"),
		P("Ball", "Glove", { 0, 0.4, 1.05 }, { 0.7, 0.7, 0.7 }, { 220, 48, 52 }),
		P("Block", "Cuff", { 0, 0.4, 0.78 }, { 0.4, 0.28, 0.16 }, { 245, 245, 245 }),
		P("Cylinder", "OrbitRing", { 0, 0.85, 0.2 }, { 0.9, 0.05, 0.9 }, { 255, 210, 64 }, "Neon"),
	}, { 255, 210, 64 }),
	["Thunder Staff"] = asset({ 0.6, 3.2, 0.6 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Shaft", { 0, 1.1, 0 }, { 0.16, 2.0, 0.16 }, { 54, 64, 82 }, "Metal"),
		P("Cylinder", "Band", { 0, 1.5, 0 }, { 0.28, 0.12, 0.28 }, { 212, 168, 64 }, "Metal"),
		P("Ball", "Crystal", { 0, 2.25, 0 }, { 0.42, 0.42, 0.42 }, { 88, 214, 255 }, "Neon"),
		P("Block", "Prong", { 0.16, 2.15, 0 }, { 0.08, 0.4, 0.08 }, { 212, 168, 64 }, "Metal"),
		P("Block", "ProngB", { -0.16, 2.15, 0 }, { 0.08, 0.4, 0.08 }, { 212, 168, 64 }, "Metal"),
		P("Cylinder", "OrbitRing", { 0, 2.55, 0 }, { 0.7, 0.05, 0.7 }, { 88, 214, 255 }, "Neon"),
	}, { 88, 214, 255 }),
	["Stomp Boots"] = asset({ 1.4, 1.3, 2.2 }, { pos = { 0, 0, 0 }, rot = { 10, 90, 0 } }, {
		P("Block", "Boot", { 0, 0.45, 0.1 }, { 0.7, 0.7, 1.3 }, { 245, 196, 48 }),
		P("Block", "Sole", { 0, 0.12, 0.15 }, { 0.8, 0.18, 1.5 }, { 48, 32, 24 }),
		P("Block", "Cuff", { 0, 0.85, -0.35 }, { 0.62, 0.28, 0.4 }, { 245, 245, 245 }),
		P("Block", "Rune", { 0, 0.08, 0.35 }, { 0.35, 0.06, 0.35 }, { 255, 92, 36 }, "Neon"),
		P("Cylinder", "OrbitRing", { 0, 1.05, 0 }, { 1.1, 0.05, 1.1 }, { 255, 92, 36 }, "Neon"),
	}, { 255, 92, 36 }),
	["Rocket Dash"] = asset({ 0.9, 0.9, 2.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Body", { 0, 0.35, 0 }, { 0.42, 1.5, 0.42 }, { 236, 240, 244 }),
		P("Ball", "Nose", { 0, 0.35, -0.85 }, { 0.42, 0.42, 0.42 }, { 255, 106, 32 }),
		P("Wedge", "Fin", { 0.28, 0.35, 0.45 }, { 0.28, 0.4, 0.45 }, { 255, 106, 32 }),
		P("Wedge", "FinB", { -0.28, 0.35, 0.45 }, { 0.28, 0.4, 0.45 }, { 255, 106, 32 }),
		P("Ball", "Nozzle", { 0, 0.35, 0.85 }, { 0.28, 0.28, 0.28 }, { 255, 106, 32 }, "Neon"),
		P("Cylinder", "OrbitRing", { 0, 0.75, 0 }, { 0.85, 0.05, 0.85 }, { 255, 106, 32 }, "Neon"),
	}, { 255, 106, 32 }),
	["Grapple Hook"] = asset({ 1.2, 1.6, 1.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Spool", { 0, 0.4, 0 }, { 0.55, 0.35, 0.55 }, { 212, 168, 64 }, "Metal"),
		P("Block", "Hook", { 0, 1.05, 0.15 }, { 0.16, 0.7, 0.16 }, { 36, 168, 156 }, "Metal"),
		P("Block", "Tip", { 0.22, 1.35, 0.15 }, { 0.4, 0.14, 0.14 }, { 36, 168, 156 }, "Metal"),
		P("Ball", "Latch", { 0.4, 1.35, 0.15 }, { 0.2, 0.2, 0.2 }, { 255, 204, 72 }, "Neon"),
		P("Cylinder", "OrbitRing", { 0, 0.85, 0 }, { 0.9, 0.05, 0.9 }, { 255, 204, 72 }, "Neon"),
	}, { 255, 204, 72 }),
	["Bounce Pad"] = asset({ 1.8, 0.9, 1.8 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Base", { 0, 0.12, 0 }, { 1.5, 0.18, 1.5 }, { 255, 92, 168 }),
		P("Cylinder", "Spring", { 0, 0.45, 0 }, { 0.45, 0.45, 0.45 }, { 255, 220, 64 }, "Metal"),
		P("Cylinder", "Top", { 0, 0.75, 0 }, { 1.15, 0.12, 1.15 }, { 255, 245, 250 }),
		P("Cylinder", "OrbitRing", { 0, 0.95, 0 }, { 1.3, 0.05, 1.3 }, { 255, 220, 64 }, "Neon"),
	}, { 255, 220, 64 }),
	["Blink Crystal"] = asset({ 0.9, 1.6, 0.9 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Block", "Gem", { 0, 0.7, 0 }, { 0.55, 0.9, 0.55 }, { 168, 92, 255 }),
		P("Ball", "Core", { 0, 0.75, 0 }, { 0.28, 0.28, 0.28 }, { 255, 230, 120 }, "Neon"),
		P("Cylinder", "Cap", { 0, 0.2, 0 }, { 0.4, 0.16, 0.4 }, { 212, 168, 64 }, "Metal"),
		P("Cylinder", "OrbitRing", { 0, 1.3, 0 }, { 0.85, 0.05, 0.85 }, { 255, 230, 120 }, "Neon"),
	}, { 255, 230, 120 }),
	["Banana Peel"] = asset({ 0.7, 0.5, 1.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Wedge", "Peel", { 0, 0.15, 0.1 }, { 0.45, 0.2, 0.9 }, { 255, 214, 48 }),
		P("Wedge", "PeelB", { 0.2, 0.12, -0.15 }, { 0.35, 0.16, 0.7 }, { 255, 196, 32 }),
		P("Cylinder", "Stem", { 0, 0.22, -0.45 }, { 0.12, 0.28, 0.12 }, { 120, 72, 32 }),
		P("Cylinder", "OrbitRing", { 0, 0.45, 0 }, { 0.8, 0.04, 0.8 }, { 255, 214, 48 }, "Neon"),
	}, { 255, 214, 48 }),
	["Snap Trap"] = asset({ 1.6, 0.6, 1.4 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Block", "Base", { 0, 0.1, 0 }, { 1.2, 0.16, 0.8 }, { 176, 48, 48 }),
		P("Wedge", "JawL", { -0.35, 0.28, 0 }, { 0.55, 0.28, 0.7 }, { 168, 174, 184 }, "Metal"),
		P("Wedge", "JawR", { 0.35, 0.28, 0 }, { 0.55, 0.28, 0.7 }, { 168, 174, 184 }, "Metal"),
		P("Block", "Tooth", { 0, 0.22, 0.2 }, { 0.1, 0.16, 0.1 }, { 220, 48, 48 }, "Neon"),
		P("Cylinder", "OrbitRing", { 0, 0.5, 0 }, { 1.3, 0.05, 1.3 }, { 220, 48, 48 }, "Neon"),
	}, { 220, 48, 48 }),
	["Spring Mine"] = asset({ 1.3, 0.9, 1.3 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Body", { 0, 0.22, 0 }, { 1.05, 0.32, 1.05 }, { 150, 72, 220 }),
		P("Cylinder", "Coil", { 0, 0.55, 0 }, { 0.4, 0.4, 0.4 }, { 255, 220, 48 }, "Metal"),
		P("Ball", "Cap", { 0, 0.82, 0 }, { 0.32, 0.32, 0.32 }, { 255, 220, 48 }, "Neon"),
		P("Cylinder", "OrbitRing", { 0, 1.05, 0 }, { 1.15, 0.05, 1.15 }, { 255, 220, 48 }, "Neon"),
	}, { 255, 220, 48 }),
	["Fake Item Box"] = asset({ 1.3, 1.3, 1.3 }, { pos = { 0, 0, 0 }, rot = { 0, 20, 0 } }, {
		P("Block", "Crate", { 0, 0.55, 0 }, { 1.05, 1.05, 1.05 }, { 255, 196, 48 }),
		P("Block", "Ribbon", { 0, 0.55, 0 }, { 0.18, 1.12, 1.12 }, { 255, 92, 168 }),
		P("Block", "RibbonB", { 0, 0.55, 0 }, { 1.12, 1.12, 0.18 }, { 255, 92, 168 }),
		P("Ball", "Mark", { 0, 1.2, 0 }, { 0.28, 0.28, 0.28 }, { 255, 255, 255 }, "Neon"),
		P("Cylinder", "OrbitRing", { 0, 1.45, 0 }, { 1.2, 0.05, 1.2 }, { 255, 92, 168 }, "Neon"),
	}, { 255, 92, 168 }),
	["Giant Potion"] = asset({ 0.8, 1.6, 0.8 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Bottle", { 0, 0.55, 0 }, { 0.55, 0.85, 0.55 }, { 64, 200, 72 }, "Glass"),
		P("Cylinder", "Neck", { 0, 1.1, 0 }, { 0.22, 0.28, 0.22 }, { 64, 200, 72 }, "Glass"),
		P("Cylinder", "Cork", { 0, 1.32, 0 }, { 0.2, 0.16, 0.2 }, { 120, 78, 40 }, "Wood"),
		P("Cylinder", "Liquid", { 0, 0.45, 0 }, { 0.4, 0.45, 0.4 }, { 180, 255, 96 }, "Neon"),
		P("Cylinder", "OrbitRing", { 0, 1.55, 0 }, { 0.7, 0.05, 0.7 }, { 180, 255, 96 }, "Neon"),
	}, { 180, 255, 96 }),
	["Bubble Shield"] = asset({ 1.2, 1.2, 0.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Ring", { 0, 0.45, 0 }, { 0.85, 0.12, 0.85 }, { 212, 168, 64 }, "Metal"),
		P("Ball", "Bubble", { 0, 0.55, 0 }, { 0.7, 0.7, 0.7 }, { 120, 220, 255 }, "Glass"),
		P("Cylinder", "OrbitRing", { 0, 1.05, 0 }, { 1.05, 0.05, 1.05 }, { 120, 220, 255 }, "Neon"),
	}, { 120, 220, 255 }),
	["Speed Soda"] = asset({ 0.55, 1.4, 0.55 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Can", { 0, 0.55, 0 }, { 0.4, 0.95, 0.4 }, { 220, 40, 56 }),
		P("Cylinder", "Band", { 0, 0.7, 0 }, { 0.42, 0.16, 0.42 }, { 245, 245, 245 }),
		P("Block", "Bolt", { 0, 0.55, 0.18 }, { 0.12, 0.4, 0.04 }, { 88, 220, 255 }, "Neon"),
		P("Cylinder", "OrbitRing", { 0, 1.15, 0 }, { 0.65, 0.05, 0.65 }, { 88, 220, 255 }, "Neon"),
	}, { 88, 220, 255 }),
	["Angel Wings"] = asset({ 1.8, 1.2, 0.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Wedge", "WingL", { -0.45, 0.55, 0 }, { 0.7, 0.7, 0.12 }, { 245, 245, 250 }),
		P("Wedge", "WingR", { 0.45, 0.55, 0 }, { 0.7, 0.7, 0.12 }, { 245, 245, 250 }),
		P("Cylinder", "Halo", { 0, 1.15, 0 }, { 0.45, 0.06, 0.45 }, { 255, 214, 96 }, "Neon"),
		P("Block", "Grip", { 0, 0.15, 0 }, { 0.16, 0.35, 0.16 }, { 212, 168, 64 }, "Metal"),
		P("Cylinder", "OrbitRing", { 0, 1.4, 0 }, { 0.7, 0.04, 0.7 }, { 255, 214, 96 }, "Neon"),
	}, { 255, 214, 96 }),
	["Ice Wall"] = asset({ 0.8, 1.2, 0.5 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Block", "Brick", { 0, 0.45, 0 }, { 0.55, 0.7, 0.35 }, { 186, 230, 248 }, "Glass"),
		P("Block", "Frost", { 0, 0.45, 0.16 }, { 0.28, 0.4, 0.06 }, { 120, 210, 255 }, "Neon"),
		P("Block", "Cap", { 0, 0.85, 0 }, { 0.4, 0.12, 0.28 }, { 245, 250, 255 }),
		P("Cylinder", "OrbitRing", { 0, 1.1, 0 }, { 0.7, 0.05, 0.7 }, { 120, 210, 255 }, "Neon"),
	}, { 120, 210, 255 }),
	["Meteor Strike"] = asset({ 1.2, 1.2, 1.2 }, { pos = { 0, 0, 0 }, rot = { 0, 30, 0 } }, {
		P("Ball", "Rock", { 0, 0.55, 0 }, { 0.9, 0.9, 0.9 }, { 48, 36, 40 }),
		P("Block", "Crack", { 0, 0.6, 0.35 }, { 0.12, 0.5, 0.08 }, { 255, 120, 32 }, "Neon"),
		P("Block", "CrackB", { 0.2, 0.45, 0.3 }, { 0.35, 0.08, 0.08 }, { 255, 120, 32 }, "Neon"),
		P("Cylinder", "OrbitRing", { 0, 1.15, 0 }, { 1.15, 0.06, 1.15 }, { 255, 196, 64 }, "Neon"),
	}, { 255, 120, 32 }),
	["Tornado Fan"] = asset({ 1.4, 1.2, 0.5 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Hub", { 0, 0.45, 0 }, { 0.4, 0.2, 0.4 }, { 48, 180, 96 }),
		P("Block", "Blade", { 0, 0.45, 0 }, { 1.2, 0.12, 0.18 }, { 245, 245, 250 }),
		P("Block", "BladeB", { 0, 0.45, 0 }, { 0.18, 0.12, 1.2 }, { 245, 245, 250 }),
		P("Block", "Handle", { 0, 0.1, -0.15 }, { 0.16, 0.4, 0.16 }, { 32, 40, 36 }),
		P("Ball", "Core", { 0, 0.45, 0 }, { 0.22, 0.22, 0.22 }, { 210, 255, 220 }, "Neon"),
		P("Cylinder", "OrbitRing", { 0, 0.85, 0 }, { 1.15, 0.05, 1.15 }, { 210, 255, 220 }, "Neon"),
	}, { 210, 255, 220 }),
}

function M.get(name)
	return M.BY_TOOL[name]
end

function M.idsEmpty(spec)
	return type(spec) == "table" and spec.meshId == "" and spec.textureId == ""
end

function M.fallbackOk(spec)
	if type(spec) ~= "table" or type(spec.parts) ~= "table" or #spec.parts < 3 then return false end
	local neon = false
	local ring = false
	for _, p in ipairs(spec.parts) do
		if p.material == "Neon" then neon = true end
		if p.name == "OrbitRing" then ring = true end
		if type(p.size) ~= "table" or #p.size ~= 3 then return false end
		for i = 1, 3 do
			if type(p.size[i]) ~= "number" or p.size[i] < 0.04 or p.size[i] > 4 then return false end
		end
	end
	return neon and ring
end

return M
