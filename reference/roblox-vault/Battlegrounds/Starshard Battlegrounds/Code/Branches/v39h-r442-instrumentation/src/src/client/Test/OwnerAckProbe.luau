--!strict
-- Author: Lead Dev's Codex. Disposable Studio-only observability; OFF unless opted in before boot.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(RS.Shared.Config)
local Transport = require(script.Parent.CallbackTransport)
local enabled = RunService:IsStudio() and RS:GetAttribute("R442Enabled") == true and Config.OwnerAck.Enabled
local Probe = { enabled = enabled }
local rows: { any } = {}
local rigs: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any
local rigSerial, eventSerial = 0, 0
local readState: (() -> any)? = nil
local caseName = "unassigned"
local function guard()
	assert(enabled, "R442 requires Studio + preboot R442Enabled + OwnerAck ON")
end
function Probe.rig(model: Instance?): string
	if not enabled then
		return "disabled"
	end
	if not model then
		return "none"
	end
	if not rigs[model] then
		rigSerial += 1
		rigs[model] = "rig-" .. tostring(rigSerial)
	end
	return rigs[model]
end
function Probe.record(kind: string, fields: any?)
	if not enabled then
		return
	end
	assert(#rows < 4096, "R442 trace overflow; export and reset case")
	eventSerial += 1
	local row: any =
		{ n = eventSerial, t = os.clock(), shared = workspace:GetServerTimeNow(), case = caseName, kind = kind }
	-- Deliberate allowlist. Never export Instances, names, UserIds or arbitrary payload tables.
	for _, key in
		{
			"id",
			"request",
			"sequence",
			"move",
			"rig",
			"gen",
			"decision",
			"matches",
			"present",
			"settle",
			"fade",
			"verdict",
			"route",
			"packet",
			"ok",
			"chain",
			"busy",
			"m1End",
			"deadline",
			"count",
			"expired",
		}
	do
		if fields then
			local value = fields[key]
			if type(value) == "number" or type(value) == "string" or type(value) == "boolean" then
				row[key] = value
			end
		end
	end
	table.insert(rows, row)
end
local adapter = Transport.new(os.clock, function(data)
	return data.Fighter == Players.LocalPlayer.Character
end, function(kind, item)
	Probe.record(kind, {
		packet = item.id,
		route = item.route,
		request = item.data.RequestId,
		sequence = item.data.Sequence,
		ok = item.data.Ok,
		move = item.data.Move,
		rig = Probe.rig(item.data.Rig or item.data.Fighter),
	})
end)
function Probe.wrap(route: string, callback: (any) -> ())
	return if enabled then adapter.wrap(route, callback) else callback
end
function Probe.bind(reader: () -> any)
	if enabled then
		readState = reader
	end
end
function Probe.state()
	guard()
	return assert(readState, "CombatFx.start not ready")()
end
function Probe.begin(name: string)
	guard()
	assert(
		name == "N1" or name == "N2" or name == "N3" or name == "N4" or name == "N5" or name == "baseline",
		"R442 unknown case name"
	)
	adapter.reset()
	table.clear(rows)
	caseName = name
	Probe.record("begin")
end
function Probe.mode(route: string, mode: string)
	guard()
	adapter.mode(route, mode)
end
function Probe.held()
	guard()
	return adapter.list()
end
function Probe.release(id: number)
	guard()
	adapter.release(id)
end
function Probe.replay(id: number)
	guard()
	adapter.replay(id, false)
end
function Probe.unknown(id: number)
	guard()
	assert(Probe.state().nextId < 4294967295, "reserved unknown id already issued")
	adapter.replay(id, true)
end
function Probe.trace()
	guard()
	local result = {}
	for _, row in rows do
		table.insert(result, table.clone(row))
	end
	return result
end
function Probe.count(kind: string, after: number?): number
	guard()
	local count = 0
	for _, row in rows do
		if row.kind == kind and row.n > (after or 0) then
			count += 1
		end
	end
	return count
end
function Probe.check(label: string, condition: boolean)
	guard()
	Probe.record(if condition then "assert:pass" else "assert:fail", { decision = label })
	assert(condition, "R442 FAIL: " .. label)
end
function Probe.expired(gen: number): boolean
	guard()
	for _, row in rows do
		if row.kind == "expire" and row.gen == gen then
			return true
		end
	end
	return false
end
function Probe.assertIgnored(id: number, unknown: boolean?)
	local before, count = Probe.state(), #rows
	if unknown then
		Probe.unknown(id)
	else
		Probe.replay(id)
	end
	local after = Probe.state()
	for key, value in before do
		Probe.check("ignored reply preserves " .. key, after[key] == value)
	end
	local found = false
	for i = count + 1, #rows do
		if rows[i].kind == "decision" then
			found = true
			Probe.check("duplicate/unknown ignored", rows[i].decision == "ignore")
		end
		Probe.check("no presenter or fade", rows[i].kind ~= "presenter" and rows[i].kind ~= "fade")
	end
	Probe.check("actual result callback ran", found)
end
function Probe.assertBounded()
	local s = Probe.state()
	Probe.check("ticket ledger bounded", s.tickets <= 32 and s.order <= 32)
end
function Probe.waitExpiry()
	local s = Probe.state()
	Probe.check("prediction exists", s.gen ~= 0)
	local waitFor = s.deadline - os.clock() + 0.15
	assert(waitFor <= 5, "unexpected deadline; inspect instead of waiting indefinitely")
	if waitFor > 0 then
		task.wait(waitFor)
	end
	Probe.check("actual Stepped expiration observed", Probe.expired(s.gen))
	return s.gen
end
return Probe
