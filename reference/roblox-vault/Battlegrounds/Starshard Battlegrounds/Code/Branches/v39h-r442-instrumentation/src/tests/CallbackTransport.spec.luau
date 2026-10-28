-- Author: Lead Dev's Codex. Pure actual-adapter regression cases; copied to tests/ for normal discovery.
local Transport = require("../src/client/Test/CallbackTransport")
local expect = require("./lib/expect")
local cases = {}
local function setup()
	local delivered, events = {}, {}
	local rig = {}
	local adapter = Transport.new(function()
		return 5
	end, function(d)
		return d.Fighter == rig
	end, function(kind)
		table.insert(events, kind)
	end)
	local result = adapter.wrap("MoveResult", function(d)
		table.insert(delivered, d)
	end)
	local fx = adapter.wrap("MoveFx", function(d)
		table.insert(delivered, d)
	end)
	return adapter, result, fx, delivered, events, rig
end
cases["default pass preserves data but isolates top-level mutation"] = function()
	local a, result, _, delivered = setup()
	local data = { RequestId = 7 }
	result(data)
	delivered[1].RequestId = 8
	expect.equal(data.RequestId, 7)
	expect.equal(#a.list(), 0)
end
cases["loss targets owner cosmetics only"] = function()
	local a, result, fx, delivered, _, rig = setup()
	a.mode("MoveFx", "drop")
	fx({ Fighter = rig })
	fx({ Fighter = {} })
	result({ RequestId = 1 })
	expect.equal(#delivered, 2)
end
cases["held results can be delivered newest first"] = function()
	local a, result, _, delivered = setup()
	a.mode("MoveResult", "hold")
	result({ RequestId = 1 })
	result({ RequestId = 2 })
	local held = a.list()
	expect.equal(#delivered, 0)
	a.release(held[2].id)
	a.release(held[1].id)
	expect.equal(delivered[1].RequestId, 2)
	expect.equal(delivered[2].RequestId, 1)
end
cases["release dequeues once; duplicate is explicit"] = function()
	local a, result, _, delivered = setup()
	a.mode("MoveResult", "hold")
	result({ RequestId = 4 })
	local id = a.list()[1].id
	a.release(id)
	expect.equal(pcall(a.release, id), false)
	expect.equal(#delivered, 1)
	a.replay(id)
	expect.equal(#delivered, 2)
end
cases["unknown injection cannot mutate captured original"] = function()
	local a, result, _, delivered = setup()
	result({ RequestId = 4 })
	a.replay(1, true)
	a.replay(1)
	expect.equal(delivered[2].RequestId, 4294967295)
	expect.equal(delivered[3].RequestId, 4)
end
cases["reset discards holds and restores pass mode"] = function()
	local a, result, _, delivered = setup()
	a.mode("MoveResult", "hold")
	result({})
	a.reset()
	result({})
	expect.equal(#delivered, 1)
	expect.equal(#a.list(), 0)
	expect.equal(pcall(a.replay, 1), false)
end
cases["overflow aborts; no silent hold eviction"] = function()
	local a, result = setup()
	a.mode("MoveResult", "hold")
	for i = 1, 128 do
		result({ RequestId = i })
	end
	expect.equal(pcall(result, { RequestId = 129 }), false)
	expect.equal(#a.list(), 128)
end
cases["held-list edits do not change real queue"] = function()
	local a, result = setup()
	a.mode("MoveResult", "hold")
	result({ RequestId = 1 })
	a.list()[1].RequestId = 100
	expect.equal(a.list()[1].RequestId, 1)
end
cases["invalid route or mode fails closed"] = function()
	local a = setup()
	expect.equal(pcall(a.mode, "HitFx", "drop"), false)
	expect.equal(pcall(a.mode, "MoveResult", "guess"), false)
end
return cases
