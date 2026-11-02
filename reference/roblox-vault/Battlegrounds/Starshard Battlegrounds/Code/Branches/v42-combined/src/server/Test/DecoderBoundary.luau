--!strict
-- Author: Lead Dev's Codex. R453 disposable reliable-decoder exception boundary.
-- Enabled only by the caller's explicit private-test flag (ReplicatedStorage R453DecodeGuardEnabled in Studio).
-- v42: when enabled, DecoderStage validates the whole packet before the real decoder runs, so a malformed
-- packet dispatches nothing (staged: validate everything, then dispatch). OFF stays the exact legacy callback.
local Stage = require("./DecoderStage")
local Boundary = {}
Boundary.FLAG = "R453DecodeGuardEnabled"
function Boundary.wrap(callback: any, enabled: boolean): (any, () -> any)
	local rejectedType, decoderFaults, rejectedPacket = 0, 0, 0
	local function summary()
		return { rejectedType = rejectedType, decoderFaults = decoderFaults, rejectedPacket = rejectedPacket }
	end
	if not enabled then
		return callback, summary -- exact legacy callback, including its errors
	end
	return function(player: Player, bytes: any, instances: any)
		if typeof(bytes) ~= "buffer" or type(instances) ~= "table" then
			rejectedType = math.min(rejectedType + 1, 1000000)
			return
		end
		if not Stage.validate(bytes) then
			rejectedPacket = math.min(rejectedPacket + 1, 1000000)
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
