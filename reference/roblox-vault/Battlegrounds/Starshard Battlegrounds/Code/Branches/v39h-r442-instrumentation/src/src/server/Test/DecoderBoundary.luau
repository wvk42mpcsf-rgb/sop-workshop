--!strict
-- Author: Lead Dev's Codex. R453 disposable reliable-decoder exception boundary.
-- Enabled only by the caller's explicit private-test flag. Not a transactional packet validator.
local Boundary = {}
function Boundary.wrap(callback: any, enabled: boolean): (any, () -> any)
	local rejectedType, decoderFaults = 0, 0
	local function summary()
		return { rejectedType = rejectedType, decoderFaults = decoderFaults }
	end
	if not enabled then
		return callback, summary -- exact legacy callback, including its errors
	end
	return function(player: Player, bytes: any, instances: any)
		if typeof(bytes) ~= "buffer" or type(instances) ~= "table" then
			rejectedType = math.min(rejectedType + 1, 1000000)
			return
		end
		local ok = pcall(callback, player, bytes, instances)
		if not ok then
			decoderFaults = math.min(decoderFaults + 1, 1000000)
		end
	end,
		summary
end
return Boundary
