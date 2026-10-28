--!strict
-- Every live fighter, findable by model or player. Kept separate so services can look fighters up without
-- requiring each other.
local Fighter = require(script.Parent.Fighter)

type Fighter = Fighter.Fighter

local Registry = {}

local byModel: { [Model]: Fighter } = {}
local byPlayer: { [Player]: Fighter } = {}
local version = 0 -- codex/fx-cull: bumped on every add / remove (Hitboxes caches its RaycastParams on it)

function Registry.add(fighter: Fighter)
	version += 1
	byModel[fighter.model] = fighter
	if fighter.player then
		byPlayer[fighter.player] = fighter
	end
end

function Registry.remove(fighter: Fighter)
	version += 1
	if byModel[fighter.model] == fighter then
		byModel[fighter.model] = nil
	end
	local player = fighter.player
	if player and byPlayer[player] == fighter then
		byPlayer[player] = nil
	end
end

function Registry.version(): number
	return version
end

function Registry.fromModel(model: Model): Fighter?
	return byModel[model]
end

function Registry.fromPlayer(player: Player): Fighter?
	return byPlayer[player]
end

-- Walks up from any part to its fighter.
function Registry.fromPart(part: Instance): Fighter?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		local fighter = byModel[model]
		if fighter then
			return fighter
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

function Registry.all(): { Fighter }
	local list = {}
	for _, fighter in byModel do
		table.insert(list, fighter)
	end
	return list
end

function Registry.models(): { Instance }
	local list: { Instance } = {}
	for model in byModel do
		table.insert(list, model)
	end
	return list
end

return Registry
