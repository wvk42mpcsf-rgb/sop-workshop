--!strict
-- codex/r309-polish-2 (obsidian pro's R355 perf read, items #7 and #10): per-frame UI loops write a property
-- only when its value changed. Setting a GUI property to the value it already holds still costs a property
-- write (and can dirty layout), so the HUD's RenderStepped and the nameplates' Heartbeat remember the last value
-- they wrote per (instance, property) and skip equal writes. Roblox value types (UDim2, Color3, Vector2) compare
-- by value with ==, so a fresh UDim2.fromScale(1, 0.5) equals the last one.
--
-- Only use this for properties that no other code writes (the cache would go stale); the callers below own
-- every write to the props they pass in. Keys are weak, so a destroyed instance drops out with its cache.
local WriteOnChange = {}

export type Put = (target: any, prop: string, value: any) -> boolean

export type Stats = { writes: number, skipped: number }

-- A write-on-change setter plus its counters (the tests read them). Returns true when it wrote.
function WriteOnChange.new(): (Put, Stats)
	local cache: { [any]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any
	local stats: Stats = { writes = 0, skipped = 0 }
	local function put(target: any, prop: string, value: any): boolean
		local row = cache[target]
		if row == nil then
			row = {}
			cache[target] = row
		elseif row[prop] == value and value ~= nil then
			stats.skipped += 1
			return false
		end
		row[prop] = value
		target[prop] = value
		stats.writes += 1
		return true
	end
	return put, stats
end

return WriteOnChange
