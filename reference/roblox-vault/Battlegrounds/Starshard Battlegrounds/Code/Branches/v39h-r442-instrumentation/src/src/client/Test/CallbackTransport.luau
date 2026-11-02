--!strict
-- Author: Lead Dev's Codex. Pure bounded callback fault adapter; no network sends.
local Transport = {}
function Transport.new(clock: () -> number, owner: (any) -> boolean, emit: (string, any) -> ())
	local rules: { [string]: string } = {}
	local held: { any } = {}
	local history: { any } = {}
	local serial = 0
	local api = {}
	function api.mode(route: string, mode: string)
		assert(route == "MoveFx" or route == "MoveResult", "R442 route must be MoveFx or MoveResult")
		assert(mode == "pass" or mode == "hold" or mode == "drop", "R442 mode must be pass, hold or drop")
		rules[route] = mode
	end
	function api.wrap(route: string, callback: (any) -> ())
		return function(data: any)
			serial += 1
			local item = { id = serial, route = route, data = table.clone(data), callback = callback, at = clock() }
			-- Only the local owner's cosmetic packets can be lost; observers are untouched.
			local mode = if route == "MoveFx" and not owner(data) then "pass" else (rules[route] or "pass")
			emit("arrival:" .. mode, item)
			if mode == "hold" then
				-- Overflow aborts visibly, never silently evicts an untested packet.
				assert(#held < 128, "R442 held queue overflow; abort case")
				table.insert(held, item)
			elseif mode == "pass" then
				callback(table.clone(item.data))
			end
			table.insert(history, item)
			if #history > 128 then
				table.remove(history, 1)
			end
		end
	end
	function api.list()
		local rows = {}
		for _, item in held do
			table.insert(rows, {
				id = item.id,
				route = item.route,
				RequestId = item.data.RequestId,
				Sequence = item.data.Sequence,
				Ok = item.data.Ok,
				age = clock() - item.at,
			})
		end
		return rows
	end
	function api.release(id: number)
		for index, item in held do
			if item.id == id then
				table.remove(held, index) -- dequeue before callback; a failure cannot replay it accidentally
				emit("release", item)
				item.callback(table.clone(item.data))
				return
			end
		end
		error("R442 unknown held id")
	end
	function api.replay(id: number, unknown: boolean?)
		for _, item in history do
			if item.id == id then
				assert(not unknown or item.route == "MoveResult", "R442 unknown injection is MoveResult-only")
				local data = table.clone(item.data)
				if unknown then
					data.RequestId = 4294967295
				end
				emit(if unknown then "synthetic:unknown" else "synthetic:duplicate", item)
				item.callback(data) -- explicit callback-only injection, never represented as wire evidence
				return
			end
		end
		error("R442 history evicted; capture another packet")
	end
	function api.reset()
		table.clear(rules)
		table.clear(held) -- explicit discard; never release stale packets as part of cleanup
		table.clear(history)
	end
	return api
end
return Transport
