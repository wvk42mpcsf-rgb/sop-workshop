--!nocheck
-- Disposable R442 decoder/encoder negatives. Runs the ACTUAL generated Blink v0.18.9 server decoder closure
-- (seamed per StudioAcceptance) and the ACTUAL generated client encoder, wired to the REAL CombatService
-- UseMove handler in an OwnerAck-ON harness world. Bypasses only engine remote dispatch/serialization.
-- `lune run tests/r442/decoder.luau <out.json>`
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Harness = require("../runtime/harness/OwnerAckHarness")
local Boot = require("../runtime/harness/Boot")

local SERVER_SHA = "d4f2a702538d9675f721469af31eb5815e6969ce120bdbcd4153f0d6c65ecbf6"
local CLIENT_SHA = "dea0f8cbce33274acaa7f3c3558f1a6191a1940e907d861b4f9aee1f5891497c"
local OLD = "Reliable.OnServerEvent:Connect(function(Player: Player, Buffer: buffer, Instances: {Instance})"
local NEW =
	"R442Decoder.connect(Reliable.OnServerEvent, function(Player: Player, Buffer: buffer, Instances: {Instance})"
local ANCHOR = "-- This file is not meant to be edited\n"

local serverSrc = fs.readFile("src/server/Net.luau")
local clientSrc = fs.readFile("src/client/Net.luau")
assert(serde.hash("sha256", serverSrc) == SERVER_SHA, "server Net bytes differ from verified hash; stop")
assert(serde.hash("sha256", clientSrc) == CLIENT_SHA, "client Net bytes differ from verified hash; stop")
local function count(s, pat)
	local n, i = 0, 1
	while true do
		local a, b = string.find(s, pat, i, true)
		if not a then
			return n
		end
		n += 1
		i = b + 1
	end
end
assert(count(serverSrc, OLD) == 1, "reliable decoder signature differs; stop and adapt seam explicitly")
assert(count(serverSrc, ANCHOR) == 1, "header anchor missing")
local seamed =
	string.gsub(serverSrc, ANCHOR, ANCHOR .. "local R442Decoder = require(script.Parent.Test.DecoderProbe)\n", 1)
local a, b = string.find(seamed, OLD, 1, true)
seamed = string.sub(seamed, 1, a - 1) .. NEW .. string.sub(seamed, b + 1)
local outDir = process.args[1] or "/workspace/launch/v39h"
fs.writeFile(outDir .. "/Net.server.seamed.luau", seamed)

local function loadServerNet(world)
	local env = table.clone(world.globals)
	env._G = {}
	env.script = world.game:FindFirstChild("ServerScriptService"):FindFirstChild("Server"):FindFirstChild("Net")
	env.require = function(target)
		local name = target:GetFullName():gsub("^game%.", "")
		return world.require(name)
	end
	return luau.load(luau.compile(seamed), { debugName = "server/Net.luau(seamed)", environment = env })()
end

-- Actual generated client encoder in its own env. FireServer captures what the engine would serialize.
local function loadClientNet(world)
	local captured = {}
	local remote = {
		FireServer = function(_, buf, instances)
			table.insert(captured, { bytes = buf, instances = table.clone(instances) })
		end,
		OnClientEvent = { Connect = function() end },
	}
	local services = {
		ReplicatedStorage = {
			WaitForChild = function()
				return remote
			end,
		},
		RunService = {
			IsRunning = function()
				return true
			end,
			IsClient = function()
				return true
			end,
			IsServer = function()
				return false
			end,
			Heartbeat = { Connect = function() end },
		},
		Players = { PlayerRemoving = { Connect = function() end } },
	}
	local env = table.clone(world.globals)
	env._G = {}
	env.game = {
		GetService = function(_, n)
			return assert(services[n], n)
		end,
	}
	local net = luau.load(luau.compile(clientSrc), { debugName = "client/Net.luau", environment = env })()
	return net, captured
end

local function session()
	local world = Harness.new()
	world.game:FindFirstChild("ReplicatedStorage"):SetAttribute("R442DecoderEnabled", true)
	world.game:FindFirstChild("ReplicatedStorage"):SetAttribute("R453DecodeGuardEnabled", process.args[2] == "on")
	local s = Boot.server(world)
	assert(s.Config.OwnerAck.Enabled == true, "OwnerAck must be ON")
	local player, fighter = Boot.player(s, "R442A", 4201, nil, Boot.v(0, 3, 0), Boot.v(0, 0, -1))
	local probe = world.require("ServerScriptService.Server.Test.DecoderProbe")
	assert(probe.enabled == true, "DecoderProbe not enabled before server require")
	local serverNet = loadServerNet(world)
	local realHandler = assert(world.handlers.UseMove, "real CombatService UseMove handler missing")
	local stat = { handler = 0 }
	serverNet.UseMove.On(function(p, data)
		stat.handler += 1
		return realHandler(p, data)
	end)
	local remote = world.game:FindFirstChild("ReplicatedStorage"):FindFirstChild("BLINK_RELIABLE_REMOTE")
	assert(remote, "generated server Net did not create reliable remote")
	local clientNet, captured = loadClientNet(world)
	local function deliver(packet)
		-- Engine stand-in: fire the reliable remote's OnServerEvent with the captured buffer + instance table.
		local sig = world.signalOf and world.signalOf(remote, "OnServerEvent") or remote.OnServerEvent
		sig:Fire(player, packet.bytes, packet.instances)
		world.flush()
		world.advance(0.2)
	end
	local function okReplies()
		local n = 0
		for _, r in world.sentOf("MoveResult", player) do
			if r.Ok then
				n += 1
			end
		end
		return n, #world.sentOf("MoveResult", player), #world.sentOf("MoveFx")
	end
	return {
		world = world,
		s = s,
		player = player,
		fighter = fighter,
		probe = probe,
		clientNet = clientNet,
		captured = captured,
		deliver = deliver,
		okReplies = okReplies,
		stat = stat,
	}
end

local results = { decoder = {}, encoder = {}, meta = {} }
results.meta.r453Guard = process.args[2] == "on"
results.meta.serverNetSha256 = SERVER_SHA
results.meta.clientNetSha256 = CLIENT_SHA
results.meta.seamedServerNetSha256 = serde.hash("sha256", seamed)

-- ───────── decoder suite ─────────
do
	local x = session()
	x.clientNet.UseMove.Fire({ Slot = 0, Aim = Boot.v(0, 0, -1), Jump = false, RequestId = 1, Rig = x.player.Character })
	x.clientNet.StepReplication()
	assert(#x.captured == 1, "expected exactly one captured packet")
	local packet = x.captured[1]
	local len = buffer.len(packet.bytes)
	local tag = buffer.readu8(packet.bytes, 0)
	local verified = len == 19 and tag == 0 and #packet.instances == 1 and typeof(packet.instances[1]) == "userdata"
	-- (instances[1] is a Lune-side fake Instance; check against the world's typeof)
	verified = len == 19
		and tag == 0
		and #packet.instances == 1
		and x.world.globals.typeof(packet.instances[1]) == "Instance"
	results.meta.frame =
		{ length = len, tag = tag, instanceSlots = #packet.instances, verifiedSingleUseMove = verified }
	assert(verified, "captured packet is not one isolated UseMove frame")
	local ok1, total1, fx1 = x.okReplies()
	x.deliver(packet)
	local ok2, total2, fx2 = x.okReplies()
	results.meta.firstDelivery =
		{ handlerCalls = x.stat.handler, okMoveResults = ok2 - ok1, moveResults = total2 - total1, moveFx = fx2 - fx1 }
	assert(ok2 - ok1 == 1, "real first UseMove did not start through actual decoder")
	local rows = x.probe.list()
	results.meta.samples = rows
	local out, err
	local done = false
	x.world.task.spawn(function()
		local ok, value = pcall(x.probe.run, rows[#rows].id, verified)
		out, err, done = if ok then value else nil, if ok then nil else value, true
	end)
	for _ = 1, 400 do
		if done then
			break
		end
		x.world.advance(0.05)
	end
	assert(done, "DecoderProbe.run stalled (watchdog) -> BLOCKED")
	assert(out, "DecoderProbe.run aborted: " .. tostring(err))
	results.decoder = out
	results.meta.r453Boundary = x.probe.boundarySummary()
	results.meta.decoderWorldErrors = #x.world.errors
end

-- ───────── encoder negatives, fresh session per case ─────────
local function encoderCase(name, mutate)
	local x = session()
	local data = { Slot = 0, Aim = Boot.v(0, 0, -1), Jump = false, RequestId = 7, Rig = x.player.Character }
	mutate(data, x)
	local h0 = x.stat.handler
	local ok0, t0, f0 = x.okReplies()
	local fireOk, fireErr = pcall(x.clientNet.UseMove.Fire, data)
	x.clientNet.StepReplication()
	local sent = #x.captured
	local wire = nil
	if sent > 0 then
		local p = x.captured[sent]
		wire = {
			length = buffer.len(p.bytes),
			instanceTypes = (function()
				local t = {}
				for i = 1, #p.instances do
					t[i] = x.world.globals.typeof(p.instances[i])
				end
				return t
			end)(),
			requestIdOnWire = if buffer.len(p.bytes) >= 19 then buffer.readu32(p.bytes, 15) else nil,
			instanceSlots = #p.instances,
		}
		for _, packet in x.captured do
			x.deliver(packet)
		end
	end
	local ok1, t1, f1 = x.okReplies()
	local row = {
		case = name,
		encoderThrew = not fireOk,
		encoderError = if fireOk then nil else tostring(fireErr):sub(1, 160),
		packetsSent = sent,
		wire = wire,
		handlerCalls = x.stat.handler - h0,
		okMoveResults = ok1 - ok0,
		rejectedMoveResults = (t1 - t0) - (ok1 - ok0),
		moveFx = f1 - f0,
	}
	-- valid control in the same session (after a possible partial batch)
	x.world.advance(3) -- let any accepted negative finish so busy/cooldown does not mask the control
	local before = #x.captured
	local h1 = x.stat.handler
	x.clientNet.UseMove.Fire({
		Slot = 0,
		Aim = Boot.v(0, 0, -1),
		Jump = false,
		RequestId = 50,
		Rig = x.player.Character,
	})
	x.clientNet.StepReplication()
	for i = before + 1, #x.captured do
		x.deliver(x.captured[i])
	end
	local ok2 = x.okReplies()
	row.control = {
		packets = #x.captured - before,
		length = if #x.captured > before then buffer.len(x.captured[#x.captured].bytes) else 0,
		handlerCalls = x.stat.handler - h1,
		okMoveResults = ok2 - ok1,
	}
	row.worldErrors = #x.world.errors
	if #x.world.errors > 0 then
		row.firstWorldError = tostring(x.world.errors[1]):sub(1, 200)
	end
	table.insert(results.encoder, row)
end
encoderCase("valid-baseline", function() end)
encoderCase("RequestId-nil", function(d)
	d.RequestId = nil
end)
encoderCase("RequestId-string", function(d)
	d.RequestId = "9"
end)
encoderCase("RequestId-fraction", function(d)
	d.RequestId = 7.5
end)
encoderCase("RequestId-out-of-range-2^32", function(d)
	d.RequestId = 4294967296
end)
encoderCase("RequestId-negative", function(d)
	d.RequestId = -1
end)
encoderCase("Rig-nil", function(d)
	d.Rig = nil
end)
encoderCase("Rig-foreign", function(d, x)
	d.Rig = x.world.makeRig()
end)
encoderCase("Aim-nonfinite", function(d)
	d.Aim = require("@lune/roblox").Vector3.new(0 / 0, math.huge, -1)
end)

fs.writeFile(outDir .. "/decoder-results.json", serde.encode("json", results, true))
local pass, fail = 0, 0
for _, r in results.decoder do
	if r.status == "pass" then
		pass += 1
	else
		fail += 1
	end
	print(
		string.format(
			"DECODER %-34s %s returned=%s handler=%d action=%d",
			r.case,
			r.status,
			tostring(r.decoderReturned),
			r.handlerCalls,
			r.actionStarts
		)
	)
end
print(`DECODER {pass} pass, {fail} fail`)
for _, r in results.encoder do
	print(
		string.format(
			"ENCODER %-28s threw=%s sent=%d wireId=%s handler=%d ok=%d rej=%d | control ok=%d len=%d handler=%d err=%d",
			r.case,
			tostring(r.encoderThrew),
			r.packetsSent,
			tostring(r.wire and r.wire.requestIdOnWire),
			r.handlerCalls,
			r.okMoveResults,
			r.rejectedMoveResults,
			r.control.okMoveResults,
			r.control.length,
			r.control.handlerCalls,
			r.worldErrors
		)
	)
end
