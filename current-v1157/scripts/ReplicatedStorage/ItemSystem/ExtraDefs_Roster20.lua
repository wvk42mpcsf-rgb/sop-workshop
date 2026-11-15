-- ExtraDefs_Roster20. Registers the 20 live items onto ItemDefs.
-- Numbers, roles and verbs come from ItemRoster20 so the tests and the game share one table.
-- Anim aliases (N15Slam and the rest) are resolved by ExtraDefs_OvernightNov15, which sorts first.
-- SFX keys are existing sounds. This module does not upload anything.
local Roster = require(script.Parent:WaitForChild("ItemRoster20"))
local Phase1 = require(script.Parent:WaitForChild("ItemPhase1"))

return function(Defs)
	Defs.LabOrder = Defs.LabOrder or {}
	Defs.Items = Defs.Items or {}
	for _, item in ipairs(Roster.ITEMS) do
		local id = item.id
		local lab = {}
		for k, v in pairs(item.lab) do
			lab[k] = v
		end
		local e = {
			id = id,
			tool = item.tool,
			kind = "lab",
			v2 = true,
			roster20 = true,
			uses = item.uses,
			cooldown = item.cooldown,
			action = item.action,
			ui = { action = item.action, rarity = item.tier, verb = item.verb },
			color = Color3.fromRGB(item.color[1], item.color[2], item.color[3]),
			model = item.tool,
			desc = item.desc,
			anims = { idle = "N15Hold", equip = "N15Equip", swing = { item.anim } },
			sounds = item.sounds,
			lab = lab,
			bot = item.bot,
			role = item.role,
			tier = item.tier,
			counter = item.counter,
			telegraph = item.telegraph,
			timed = item.timed,
			category = item.category,
			source = item.source,
		}
		Defs.Items[id] = e
		if Defs.ByTool then
			Defs.ByTool[e.tool] = id
		end
		local seen = false
		for _, o in ipairs(Defs.Order or {}) do
			if o == id then seen = true end
		end
		if Defs.Order and not seen then
			table.insert(Defs.Order, id)
		end
		local seenL = false
		for _, o in ipairs(Defs.LabOrder) do
			if o == id then seenL = true end
		end
		if not seenL then
			table.insert(Defs.LabOrder, id)
		end
		if Defs.ShortDesc and e.ui and e.ui.verb then
			local v = e.ui.verb
			Defs.ShortDesc[id] = v:sub(1, 1):upper() .. v:sub(2)
		end
	end
	-- Overnight overlay ran before these defs existed. Run it again so the 20 get their cards
	-- and the shelved knock fixes (Shockwave, Whale, Boomerang, Leaf Blower) still apply.
	local tune = true
	local sw = game:GetService("ReplicatedStorage"):FindFirstChild("ItemPhase1Tune")
	if sw and sw:IsA("BoolValue") then tune = sw.Value == true end
	Phase1.overlay(Defs, { tune = tune })
end
