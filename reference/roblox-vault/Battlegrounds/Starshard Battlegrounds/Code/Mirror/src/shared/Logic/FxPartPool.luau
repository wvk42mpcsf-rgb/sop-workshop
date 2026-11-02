--!strict
-- codex/r309-polish-2 (obsidian pro's R355 perf read, item #11): CombatFx's steady glow (the Flashing Lights OFF
-- flash stand-in) and the shock ring used to build a new Part for every effect and hand it to Debris. They now
-- come from a small free list per kind: a finished effect parks its part (unparented) for the next call, up to
-- `cap` parked parts; past the cap the caller destroys it, so a quiet server holds at most `cap` spare parts.
-- Pure ledger (no Instances), so tests can drive it; Controllers/CombatFx owns the parts.
local FxPartPool = {}

FxPartPool.CAP = 8

export type Pool<T> = { free: { T }, cap: number, made: number, reused: number }

function FxPartPool.new<T>(cap: number?): Pool<T>
	return { free = {}, cap = math.max(0, cap or FxPartPool.CAP), made = 0, reused = 0 }
end

-- A parked item to reuse, or nil (the caller builds one and calls made()).
function FxPartPool.take<T>(pool: Pool<T>): T?
	local item = table.remove(pool.free)
	if item ~= nil then
		pool.reused += 1
	end
	return item
end

function FxPartPool.made<T>(pool: Pool<T>)
	pool.made += 1
end

-- Parks a finished item. Returns false when the free list is full (the caller destroys the item).
function FxPartPool.give<T>(pool: Pool<T>, item: T): boolean
	if #pool.free >= pool.cap then
		return false
	end
	for _, parked in pool.free do
		if parked == item then
			return true -- already parked (double release)
		end
	end
	table.insert(pool.free, item)
	return true
end

return FxPartPool
