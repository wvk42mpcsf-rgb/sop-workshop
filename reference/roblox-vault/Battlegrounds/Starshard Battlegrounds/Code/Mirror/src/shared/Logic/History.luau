--!strict
-- A short ring buffer of timestamped samples (e.g. root positions) for lag compensation: "where was this
-- fighter 90 ms ago?". Generic over the sample type; the caller interpolates between the two neighbours.

export type History<T> = {
	times: { number },
	values: { T },
	capacity: number,
	head: number, -- index of the newest sample
	count: number,
}

export type Lookup<T> = {
	older: T,
	newer: T,
	alpha: number, -- 0 = older, 1 = newer
}

local History = {}

function History.new<T>(capacity: number): History<T>
	assert(capacity >= 2, "capacity must be >= 2")
	return { times = {}, values = {}, capacity = capacity, head = 0, count = 0 }
end

function History.push<T>(history: History<T>, time: number, value: T)
	history.head = history.head % history.capacity + 1
	history.times[history.head] = time
	history.values[history.head] = value
	history.count = math.min(history.count + 1, history.capacity)
end

-- Sample at `time`, clamped to the oldest and newest samples. Nil when empty.
function History.at<T>(history: History<T>, time: number): Lookup<T>?
	if history.count == 0 then
		return nil
	end
	local newest = history.head
	if time >= history.times[newest] or history.count == 1 then
		return { older = history.values[newest], newer = history.values[newest], alpha = 1 }
	end
	local index = newest
	for _ = 1, history.count - 1 do
		local previous = (index - 2) % history.capacity + 1
		local previousTime = history.times[previous]
		if previousTime <= time then
			local span = history.times[index] - previousTime
			local alpha = if span > 0 then (time - previousTime) / span else 1
			return { older = history.values[previous], newer = history.values[index], alpha = alpha }
		end
		index = previous
	end
	-- Older than everything we kept: use the oldest sample.
	return { older = history.values[index], newer = history.values[index], alpha = 0 }
end

-- How far back to rewind for a client with this round-trip ping, capped so laggy clients can't reach
-- far into the past (Hitbox.LagCompensationCap).
-- R029: rewind = min(ping / 2 + extra, cap). Bad ping values (NaN, negative) rewind nothing.
function History.rewindTime(now: number, pingSeconds: number, cap: number, extra: number?): number
	if pingSeconds ~= pingSeconds or pingSeconds < 0 then
		return now
	end
	return now - math.clamp(pingSeconds * 0.5 + (extra or 0), 0, cap)
end

return table.freeze(History)
