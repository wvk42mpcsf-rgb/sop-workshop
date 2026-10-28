--!strict
-- Author: Lead Dev's Codex. Captures and calls the ACTUAL generated decoder, not a substitute parser.
-- Connect ONLY the reliable OnServerEvent closure in disposable generated Net via the README seam.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local enabled = RunService:IsStudio() and RS:GetAttribute("R442DecoderEnabled") == true
local Boundary = require(script.Parent.DecoderBoundary)
local Probe = { enabled = enabled }
local samples: { any } = {}
local decoder: any = nil
local serial, handlers, starts = 0, 0, 0
local function guard()
	assert(enabled, "R442 decoder probe disabled")
end
local function copyBuffer(value: buffer): buffer
	local b = buffer.create(buffer.len(value))
	buffer.copy(b, 0, value)
	return b
end
function Probe.handler()
	if enabled then
		handlers += 1
	end
end
function Probe.started()
	if enabled then
		starts += 1
	end
end
function Probe.connect(signal: any, callback: any)
	if not enabled then
		return signal:Connect(callback)
	end
	assert(decoder == nil, "connect reliable decoder once")
	-- R453: private preboot opt-in; production and absent attribute preserve raw behavior.
	local guarded, summary =
		Boundary.wrap(callback, RunService:IsStudio() and RS:GetAttribute("R453DecodeGuardEnabled") == true)
	Probe.boundarySummary = summary
	decoder = guarded
	return signal:Connect(function(player: Player, bytes: any, instances: any)
		if typeof(bytes) == "buffer" and type(instances) == "table" and buffer.len(bytes) <= 256 then
			serial += 1
			table.insert(
				samples,
				{ id = serial, player = player, bytes = copyBuffer(bytes), instances = table.clone(instances) }
			)
			if #samples > 32 then
				table.remove(samples, 1)
			end
		end
		guarded(player, bytes, instances) -- same boundary for remote traffic and direct negative calls
	end)
end
function Probe.list()
	guard()
	local rows = {}
	for _, sample in samples do
		table.insert(rows, { id = sample.id, bytes = buffer.len(sample.bytes), instances = #sample.instances })
	end
	return rows -- no player identifiers or raw instance names
end
-- STOP normal client input before running. CRD must verify selected packet contains ONE complete UseMove frame
-- and no other event, from actual generated code/packet boundaries. Never infer this from packet length alone.
function Probe.run(id: number, verifiedSingleUseMove: boolean)
	guard()
	assert(verifiedSingleUseMove, "inspect exact generated layout first; no guessed offsets")
	local sample: any = nil
	for _, row in samples do
		if row.id == id then
			sample = row
		end
	end
	assert(sample and decoder, "sample or generated decoder missing")
	local out = {}
	local function exercise(name: string, bytes: any, instances: any, expectHandler: boolean)
		local before, beforeStarts = handlers, starts
		local ok = pcall(decoder, sample.player, bytes, instances)
		task.wait(0.15) -- SingleAsync callback must finish; concurrent traffic invalidates this run
		local calls, actions = handlers - before, starts - beforeStarts
		local pass = ok and actions == 0 and (if expectHandler then calls == 1 else calls == 0)
		table.insert(out, {
			case = name,
			status = if pass then "pass" else "fail",
			decoderReturned = ok,
			handlerCalls = calls,
			actionStarts = actions,
		})
	end
	-- Replay already-handled id: reaches handler, but duplicate correlation must not start another move.
	exercise("valid-duplicate-positive-control", copyBuffer(sample.bytes), table.clone(sample.instances), true)
	assert(out[1].status == "pass", "invalid fixture, unsettled session or missing handler instrumentation")
	for length = 1, buffer.len(sample.bytes) - 1 do
		local b = buffer.create(length)
		buffer.copy(b, 0, sample.bytes, 0, length)
		exercise("truncated-" .. tostring(length), b, table.clone(sample.instances), false)
	end
	exercise("wrong-buffer-type", "not-a-buffer", table.clone(sample.instances), false)
	exercise("nil-buffer", nil, table.clone(sample.instances), false)
	exercise("wrong-instance-table-type", copyBuffer(sample.bytes), false, false)
	-- Rig is OPTIONAL in the schema: missing side channel may decode nil or throw. Neither is asserted as
	-- decoder rejection. Require bounded/quiet processing, zero action, then inspect actual handler transcript.
	local before, beforeStarts = handlers, starts
	local ok = pcall(decoder, sample.player, copyBuffer(sample.bytes), {})
	task.wait(0.15)
	table.insert(out, {
		case = "missing-instance-side-channel",
		status = if ok and starts == beforeStarts then "pass" else "fail",
		decoderReturned = ok,
		handlerCalls = handlers - before,
		actionStarts = starts - beforeStarts,
	})
	exercise("post-malformed-valid-recovery", copyBuffer(sample.bytes), table.clone(sample.instances), true)
	return out
end
-- R453 Studio extras (Grok Bot, disposable tree only): observe, do not assert, three extra malformed shapes.
-- Containment is not transactional: a valid leading event in a concatenated packet may still dispatch.
function Probe.runExtra(id: number, verifiedSingleUseMove: boolean)
	guard()
	assert(verifiedSingleUseMove, "inspect exact generated layout first; no guessed offsets")
	local sample: any = nil
	for _, row in samples do
		if row.id == id then
			sample = row
		end
	end
	assert(sample and decoder, "sample or generated decoder missing")
	local out = {}
	local function observe(name: string, bytes: any, instances: any)
		local before, beforeStarts = handlers, starts
		local ok, err = pcall(decoder, sample.player, bytes, instances)
		task.wait(0.15)
		table.insert(out, {
			case = name,
			decoderReturned = ok,
			decoderError = if ok then nil else string.sub(tostring(err), 1, 120),
			handlerCalls = handlers - before,
			actionStarts = starts - beforeStarts,
		})
	end
	local len = buffer.len(sample.bytes)
	observe("empty-buffer", buffer.create(0), table.clone(sample.instances))
	local unknown = copyBuffer(sample.bytes)
	buffer.writeu8(unknown, 0, 255)
	observe("unknown-tag-255", unknown, table.clone(sample.instances))
	local cat = buffer.create(len + math.floor(len / 2))
	buffer.copy(cat, 0, sample.bytes, 0, len)
	buffer.copy(cat, len, sample.bytes, 0, math.floor(len / 2))
	observe("valid-then-truncated", cat, table.clone(sample.instances))
	observe("post-extra-valid-recovery", copyBuffer(sample.bytes), table.clone(sample.instances))
	return out
end
return Probe
