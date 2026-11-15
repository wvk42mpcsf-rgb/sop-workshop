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

-- hold is the mesh center relative to the hand. rot is Tool.Grip in degrees.
-- attach "feet" and "back" move the mesh onto the body while the tool is equipped.
M.GRIP = {
	bonk_hammer = { attach = "hand", hold = { 0, 1.15, 0 }, rot = { -80, 0, 0 } },
	boom_blaster = { attach = "hand", hold = { 0, 0.15, 0.45 }, rot = { 0, 90, 0 } },
	punch_glove_gun = { attach = "hand", hold = { 0, 0.1, 0.35 }, rot = { 0, 90, 0 } },
	thunder_staff = { attach = "hand", hold = { 0, 0.9, 0 }, rot = { -80, 0, 0 } },
	stomp_boots = { attach = "feet", hold = { 0, 0.35, 0.15 }, rot = { 0, 90, 0 } },
	rocket_dash = { attach = "hand", hold = { 0, 0.1, 0.4 }, rot = { 0, 90, 0 } },
	grapple_hook = { attach = "hand", hold = { 0, 0.35, 0.2 }, rot = { -20, 90, 0 } },
	bounce_pad = { attach = "hand", hold = { 0, 0.25, 0 }, rot = { 0, 0, 0 } },
	blink_crystal = { attach = "hand", hold = { 0, 0.45, 0 }, rot = { 0, 0, 0 } },
	banana_peel = { attach = "hand", hold = { 0, 0.15, 0.2 }, rot = { 0, 90, 0 } },
	snap_trap = { attach = "hand", hold = { 0, 0.2, 0 }, rot = { 0, 0, 0 } },
	spring_mine = { attach = "hand", hold = { 0, 0.25, 0 }, rot = { 0, 0, 0 } },
	fake_item_box = { attach = "hand", hold = { 0, 0.45, 0 }, rot = { 0, 20, 0 } },
	giant_potion = { attach = "hand", hold = { 0, 0.35, 0 }, rot = { 0, 0, 0 } },
	bubble_shield = { attach = "hand", hold = { 0, 0.2, 0.15 }, rot = { 0, 90, 0 } },
	speed_soda = { attach = "hand", hold = { 0, 0.4, 0 }, rot = { 0, 0, 0 } },
	angel_wings = { attach = "back", hold = { 0, 0.4, 0.35 }, rot = { 0, 0, 0 } },
	ice_wall = { attach = "hand", hold = { 0, 0.35, 0 }, rot = { 0, 0, 0 } },
	meteor_strike = { attach = "hand", hold = { 0, 0.35, 0 }, rot = { 0, 30, 0 } },
	tornado_fan = { attach = "hand", hold = { 0, 0.15, 0.25 }, rot = { 0, 90, 0 } },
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

function M.gripFor(slug)
	local g = M.GRIP[M.normalizeSlug(slug)]
	if g then
		return g
	end
	return { attach = "hand", hold = { 0, 0.3, 0 }, rot = { 0, 90, 0 } }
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
