-- Author: Lead Dev's Codex. Run with lune from a disposable repo after port. UNRUN on PC.
-- R453 port (Grok Bot): same seven assertions, wrapped in tests/run.luau's case-table shape so check.sh discovers them.
local Boundary = require("../src/server/Test/DecoderBoundary")
local cases = {}
local function test(name, fn)
	cases["R453 " .. name] = fn
end
test("OFF returns exact raw callback and errors", function()
	local raw = function()
		error("fixture")
	end
	local wrapped = Boundary.wrap(raw, false)
	assert(wrapped == raw and not pcall(wrapped))
end)
test("ON three wrong argument types never call decoder", function()
	local calls = 0
	local wrapped, summary = Boundary.wrap(function()
		calls += 1
	end, true)
	wrapped(nil, "bad", {})
	wrapped(nil, nil, {})
	wrapped(nil, buffer.create(19), false)
	assert(calls == 0 and summary().rejectedType == 3 and summary().decoderFaults == 0)
end)
test("ON all 18 truncated UseMove packets are rejected before the decoder (v42 stage)", function()
	local calls = 0
	local wrapped, summary = Boundary.wrap(function(_, bytes)
		calls += 1
		buffer.readu8(bytes, 18)
	end, true)
	for size = 1, 18 do
		assert(pcall(wrapped, nil, buffer.create(size), {}))
	end
	assert(calls == 0 and summary().rejectedPacket == 18 and summary().decoderFaults == 0)
end)
test("ON decoder errors on a packet the stage accepts are still contained", function()
	local wrapped, summary = Boundary.wrap(function()
		error("fixture")
	end, true)
	assert(pcall(wrapped, nil, buffer.create(19), {}))
	assert(summary().decoderFaults == 1)
end)
test("valid callback receives original identity and side channel", function()
	local bytes, instances, player, calls = buffer.create(19), {}, {}, 0
	local wrapped = Boundary.wrap(function(p, b, i)
		assert(p == player and b == bytes and i == instances)
		calls += 1
	end, true)
	wrapped(player, bytes, instances)
	assert(calls == 1)
end)
test("valid recovery follows malformed without poisoning boundary", function()
	local calls = 0
	local wrapped, summary = Boundary.wrap(function(_, bytes)
		buffer.readu8(bytes, 18)
		calls += 1
	end, true)
	wrapped(nil, buffer.create(1), {})
	wrapped(nil, buffer.create(19), {})
	assert(calls == 1 and summary().rejectedPacket == 1 and summary().decoderFaults == 0)
end)
test("empty optional side channel is forwarded", function()
	local calls = 0
	local wrapped = Boundary.wrap(function(_, _, instances)
		assert(next(instances) == nil)
		calls += 1
	end, true)
	wrapped(nil, buffer.create(19), {})
	assert(calls == 1)
end)
test("summary is a detached anonymous snapshot", function()
	local _, summary = Boundary.wrap(function() end, true)
	local snapshot = summary()
	snapshot.decoderFaults = 99
	assert(summary().decoderFaults == 0)
end)
return cases
