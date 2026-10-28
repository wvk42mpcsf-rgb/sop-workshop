-- Author: Lead Dev's Codex. Opt-in simulated-client adapter. NEVER use in a production Rojo tree.
-- Installs the flag before real server modules load. Explicit identities are never repaired.
local World = require("./World")
local Harness = {}

function Harness.new()
	local world = World.new({
		patch = {
			["src/shared/Config.luau"] = function(config)
				assert(config.OwnerAck, "install the dae264d integration before running flag-on tests")
				config.OwnerAck.Enabled = true
				return config
			end,
		},
	})
	local raw = world.client
	local nextId = setmetatable({}, { __mode = "k" })
	world.rawClient = raw -- explicit malformed/missing/duplicate/old-rig protocol cases bypass adaptation
	world.ownerAckInputs = { adapted = 0, explicit = 0 }
	world.client = function(eventName, player, data)
		if eventName == "UseMove" and type(data) == "table" then
			local config = world.require("ReplicatedStorage.Shared.Config")
			assert(config.OwnerAck.Enabled == true, "flag-on test accidentally disabled OwnerAck")
			if data.RequestId == nil and data.Rig == nil then
				-- Match real Input: ids increase for this client even across respawns; rig is the current Character.
				local id = (nextId[player] or 0) + 1
				assert(id <= 4294967295, "test request-id exhausted; never wrap")
				nextId[player] = id
				local payload = table.clone(data) -- shared fixture tables must not be mutated
				payload.RequestId = id
				payload.Rig = player.Character
				world.ownerAckInputs.adapted += 1
				return raw(eventName, player, payload)
			else
				-- A partly filled identity is intentionally invalid. Leave it invalid.
				world.ownerAckInputs.explicit += 1
				local id = data.RequestId
				if type(id) == "number" and id >= 1 and id <= 4294967295 and id % 1 == 0 then
					nextId[player] = math.max(nextId[player] or 0, id)
				end
			end
		end
		return raw(eventName, player, data)
	end
	return world
end
return Harness
