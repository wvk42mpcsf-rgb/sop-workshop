-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ServerScriptService.SOPWorldClock (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPWorldClock (Tab, SOP Test v395, Oct 22 2026; the owner 8:31 AM: "whenever the freeze occurs only Chronos can move").
-- Server-side "world time" for Chronos's Temporal Stasis. TemporalStasisServer calls stop() at the snap and resume() when time
-- comes back. Scripts that time things in the world (item fuses, effect lifetimes, step loops) use W.task in place of the
-- built-in task library: task.delay / task.wait then do not count the seconds time was stopped, so a fuse that had 1.2 s left
-- still has 1.2 s left after the freeze. Rule: a timer only waits out a stop that BEGAN after the timer was started, so
-- whatever Chronos starts during his own freeze runs normally. task.spawn / task.defer / task.cancel are the built-in ones.
-- Self-healing: a stop that is never resumed ends by itself at its own end time (+0.5 s).
local W = {}
local stops = {} -- { a = os.clock() at the snap, b = os.clock() when time came back (nil while stopped), untilT = latest end }
local current = nil

local function prune(now)
	local i = 1
	while i <= #stops do
		local s = stops[i]
		if s.b and now - s.b > 600 then table.remove(stops, i) else i += 1 end
	end
end
local function settle(now)
	if current and now >= current.untilT then current.b = current.untilT current = nil end
end

-- the snap: world time stands still until resume() (or until `seconds` + 0.5 s at the latest)
function W.stop(seconds)
	local now = os.clock()
	settle(now)
	local untilT = now + math.max(0, tonumber(seconds) or 4.5) + 0.5
	if current then
		current.untilT = math.max(current.untilT, untilT)
	else
		current = { a = now, b = nil, untilT = untilT }
		table.insert(stops, current)
	end
	prune(now)
	return current
end
function W.resume()
	local now = os.clock()
	settle(now)
	if current then current.b = now current = nil end
end
function W.stopped()
	settle(os.clock())
	return current ~= nil
end
-- seconds of stopped time since t0, counting only stops that began at or after t0
function W.heldSince(t0)
	local now = os.clock()
	settle(now)
	local s = 0
	for _, st in ipairs(stops) do
		if st.a >= t0 then
			local b = st.b or now
			if b > st.a then s += b - st.a end
		end
	end
	return s
end
local function blockedSince(t0) -- is time stopped right now by a stop that began after t0? (seconds left in it)
	settle(os.clock())
	if current and current.a >= t0 then return math.max(0.03, current.untilT - os.clock()) end
	return nil
end

function W.delay(d, fn, ...)
	local args = table.pack(...)
	local t0 = os.clock()
	d = tonumber(d) or 0
	local function tick()
		local left = blockedSince(t0)
		if left then task.delay(math.min(left, 0.25), tick) return end
		local due = t0 + d + W.heldSince(t0) -- the plain due time, pushed back by every stop since it was set
		local now = os.clock()
		if due - now > 0.005 then task.delay(due - now, tick) return end
		task.spawn(fn, table.unpack(args, 1, args.n))
	end
	return task.delay(d, tick)
end
function W.wait(d)
	local t0 = os.clock()
	local r = task.wait(d)
	local base = os.clock() - t0 -- what the plain wait took
	while true do
		local left = blockedSince(t0)
		if left then
			task.wait(math.min(left, 0.25))
		else
			local due = t0 + base + W.heldSince(t0)
			local now = os.clock()
			if due - now <= 0.005 then break end
			task.wait(due - now)
		end
	end
	return r -- what the plain wait would have said (a step loop's dt doesn't jump after a freeze)
end
-- Debris:AddItem that waits out a freeze the same way (an effect that had 0.3 s left still has 0.3 s left)
function W.debris(real)
	local proxy = {}
	function proxy:AddItem(inst, life)
		W.delay(tonumber(life) or 10, function() if inst then pcall(function() inst:Destroy() end) end end)
	end
	return setmetatable(proxy, { __index = function(_, k) local v = real[k] if type(v) == "function" then return function(_, ...) return v(real, ...) end end return v end })
end
W.task = setmetatable({ delay = W.delay, wait = W.wait }, { __index = task })
_G.SOPWorldClock = W
return W
