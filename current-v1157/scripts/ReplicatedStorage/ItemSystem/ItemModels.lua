-- ItemModels. Pure decisions for the uploaded AI models. No game services.
-- Roster20Tools loads a Model with InsertService and welds the MeshPart.
-- A missing id, or a load that returns nothing, keeps the procedural parts.
local M = {}

M.SLUG = {
	["Bonk Hammer"] = "bonk_hammer",
	["Boom Blaster"] = "boom_blaster",
	["Punch Glove Gun"] = "punch_glove_gun",
	["Thunder Staff"] = "thunder_staff",
	["Stomp Boots"] = "stomp_boots",
	["Rocket Dash"] = "rocket_dash",
	["Grapple Hook"] = "grapple_hook",
	["Bounce Pad"] = "bounce_pad",
	["Blink Crystal"] = "blink_crystal",
	["Banana Peel"] = "banana_peel",
	["Snap Trap"] = "snap_trap",
	["Spring Mine"] = "spring_mine",
	["Fake Item Box"] = "fake_item_box",
	["Giant Potion"] = "giant_potion",
	["Bubble Shield"] = "bubble_shield",
	["Speed Soda"] = "speed_soda",
	["Angel Wings"] = "angel_wings",
	["Ice Wall"] = "ice_wall",
	["Meteor Strike"] = "meteor_strike",
	["Tornado Fan"] = "tornado_fan",
}

-- No uploaded model for these four. Bubble Shield may get a model later;
-- its in-game bubble is still a VFX dome around a small emitter.
M.UNMADE = {
	speed_soda = true,
	angel_wings = true,
	ice_wall = true,
	meteor_strike = true,
}

-- hold moves the mesh center so the gripped end sits on the Handle.
-- pos and rot are Tool.Grip in the R15 RightHand (studs and degrees). Each item is different.
-- pose is the procedural animation. feet and back are worn, not held in the hand.
-- A slug with no row uses boundsHold: the long axis, grip at one end.
M.GRIP = {
	bonk_hammer = { attach = "hand", pose = "heavy", hold = { 0, 1.7, 0 }, pos = { 0, -0.12, -0.28 }, rot = { -98, 180, 4 } },
	boom_blaster = { attach = "hand", pose = "throw", hold = { 0, 0.05, -0.35 }, pos = { 0.12, -0.18, -0.05 }, rot = { -6, 188, 14 } },
	punch_glove_gun = { attach = "hand", pose = "pistol", hold = { 0, 0.08, -0.55 }, pos = { 0.02, -0.1, -0.12 }, rot = { 2, 176, -8 } },
	thunder_staff = { attach = "hand", pose = "staff", hold = { 0, 0.15, 0 }, pos = { 0.08, -0.22, -0.18 }, rot = { -82, 6, 10 } },
	stomp_boots = { attach = "feet", pose = "stomp", hold = { 0, 0.12, 0.05 }, pos = { 0, -4, 0 }, rot = { 0, 90, 0 } },
	rocket_dash = { attach = "hand", pose = "pistol", hold = { 0, 0.05, -0.7 }, pos = { 0.18, -0.16, 0.05 }, rot = { -12, 168, 6 } },
	grapple_hook = { attach = "hand", pose = "throw", hold = { 0, 0.25, -0.2 }, pos = { 0.05, -0.2, -0.42 }, rot = { -28, 74, 18 } },
	bounce_pad = { attach = "hand", pose = "throw", hold = { 0, 0.2, 0 }, pos = { -0.05, -0.22, -0.38 }, rot = { -42, 58, -12 } },
	blink_crystal = { attach = "hand", pose = "palm", hold = { 0, 0.35, 0.02 }, pos = { 0.04, -0.06, -0.08 }, rot = { -18, 32, 14 } },
	banana_peel = { attach = "hand", pose = "throw", hold = { 0, 0.08, 0.15 }, pos = { 0.1, -0.14, -0.36 }, rot = { -22, 96, 28 } },
	snap_trap = { attach = "hand", pose = "throw", hold = { 0, 0.12, 0 }, pos = { 0, -0.24, -0.48 }, rot = { -48, 40, 8 } },
	spring_mine = { attach = "hand", pose = "throw", hold = { 0, 0.16, 0.02 }, pos = { -0.08, -0.18, -0.4 }, rot = { -30, 110, -16 } },
	fake_item_box = { attach = "hand", pose = "throw", hold = { 0, 0.4, 0 }, pos = { 0.06, -0.28, -0.5 }, rot = { -16, 24, 6 } },
	giant_potion = { attach = "hand", pose = "drink", hold = { 0, 0.42, 0 }, pos = { 0.02, -0.04, -0.06 }, rot = { -12, -18, 8 } },
	bubble_shield = { attach = "hand", pose = "self", hold = { 0, 0.15, 0.2 }, pos = { 0.1, -0.12, -0.22 }, rot = { -64, 96, -8 } },
	speed_soda = { attach = "hand", pose = "drink", hold = { 0, 0.38, 0 }, pos = { -0.02, -0.05, -0.04 }, rot = { -8, 40, -6 } },
	angel_wings = { attach = "back", pose = "self", hold = { 0, 0.35, 0.55 }, pos = { 0, 0.2, 0.7 }, rot = { 0, 180, 0 } },
	ice_wall = { attach = "hand", pose = "throw", hold = { 0, 0.3, 0.04 }, pos = { 0.12, -0.2, -0.34 }, rot = { -36, 12, 20 } },
	meteor_strike = { attach = "hand", pose = "staff", hold = { 0, 0.4, 0.1 }, pos = { 0, -0.16, -0.2 }, rot = { -74, -24, 12 } },
	tornado_fan = { attach = "hand", pose = "fan", hold = { 0, 0.1, -0.35 }, pos = { 0.04, -0.14, -0.26 }, rot = { -6, 92, 78 } },
}

function M.normalizeSlug(slug)
	if type(slug) ~= "string" then
		return ""
	end
	return string.lower((string.gsub(slug, "-", "_")))
end

function M.slugFor(toolName)
	return M.SLUG[toolName]
end

function M.idOf(ids, slug)
	if type(ids) ~= "table" then
		return 0
	end
	local n = ids[M.normalizeSlug(slug)]
	if type(n) ~= "number" or n ~= math.floor(n) or n <= 0 then
		return 0
	end
	return n
end

function M.shouldLoad(id)
	return type(id) == "number" and id > 0
end

-- "model" only when LoadAsset actually produced a MeshPart.
-- A failed load ignores any leftover MeshId and uses the procedural parts.
function M.visualPlan(modelId, loadedOk, meshId)
	if M.shouldLoad(modelId) then
		if loadedOk then
			return "model"
		end
		return "procedural"
	end
	if type(meshId) == "string" and meshId ~= "" then
		return "mesh"
	end
	return "procedural"
end

-- Longest axis of the gameplay box. The grip sits at one end of that axis.
function M.boundsHold(meshSize)
	local x, y, z = M.scaleOf(meshSize)
	local best, len, hold = "y", y, { 0, y * 0.5, 0 }
	if x > len then
		best, len, hold = "x", x, { x * 0.5, 0, 0 }
	end
	if z > len then
		best, len, hold = "z", z, { 0, 0, -z * 0.5 }
	end
	return hold, best
end

function M.gripFor(slug, meshSize)
	local g = M.GRIP[M.normalizeSlug(slug)]
	if g then
		return g
	end
	local hold, axis = M.boundsHold(meshSize)
	return {
		attach = "hand",
		pose = "melee",
		hold = hold,
		pos = { 0, -0.1, -0.2 },
		rot = { -90, 0, 0 },
		axis = axis,
	}
end

-- Uniform scale so the longest axis of a loaded mesh equals targetLength. Zero axes stay at least 0.05.
function M.fitSize(native, targetLength)
	local x = 1
	local y = 1
	local z = 1
	if type(native) == "table" then
		x = native.X or native[1] or 1
		y = native.Y or native[2] or 1
		z = native.Z or native[3] or 1
	end
	local longest = math.max(x, y, z, 0.05)
	local want = (type(targetLength) == "number" and targetLength > 0) and targetLength or 4
	local s = want / longest
	return math.max(x * s, 0.05), math.max(y * s, 0.05), math.max(z * s, 0.05), s
end

function M.scaleOf(meshSize)
	if type(meshSize) ~= "table" then
		return 2, 2, 2
	end
	local x = (type(meshSize[1]) == "number" and meshSize[1] > 0) and meshSize[1] or 2
	local y = (type(meshSize[2]) == "number" and meshSize[2] > 0) and meshSize[2] or 2
	local z = (type(meshSize[3]) == "number" and meshSize[3] > 0) and meshSize[3] or 2
	return x, y, z
end

return M
