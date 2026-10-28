-- TEMPORARY v39h R453 rerun coordinator (from R442) (Grok Bot, 2026-10-24 local). Lives ONLY in the TEMP Studio build.
-- Gated: Studio + preboot ReplicatedStorage.R442Enabled. Counters/logs only; never changes gameplay rules.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SS = game:GetService("ServerStorage")
local Http = game:GetService("HttpService")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("R442Enabled") == true) then
	return
end
local function log(s)
	warn("LNCH S " .. s)
end
local T0 = os.clock()
local errCount, errs = 0, {}
LogService.MessageOut:Connect(function(msg, kind)
	if string.find(msg, "LNCH ", 1, true) then
		return
	end
	if kind == Enum.MessageType.MessageError then
		errCount += 1
		if #errs < 20 then
			table.insert(errs, string.format("[%.0fs] %s", os.clock() - T0, string.sub(msg, 1, 220)))
		end
	end
end)
local ctl = Instance.new("RemoteEvent")
ctl.Name = "R442Ctl_tmp"
ctl.Parent = RS
local readyP, done = {}, {}
local respawns = 0
ctl.OnServerEvent:Connect(function(plr, cmd, data)
	if cmd == "ready" then
		readyP[plr] = true
		log("ready " .. plr.Name)
	elseif cmd == "done" then
		done[tostring(data)] = true
	elseif cmd == "respawn" then
		respawns += 1
		task.spawn(function()
			local ok, e = pcall(function()
				plr:LoadCharacter()
			end)
			log("respawn " .. plr.Name .. " " .. tostring(ok) .. " " .. tostring(e))
		end)
	end
end)
-- independent raw observer on the SAME reliable remote (same filter as DecoderProbe.connect), for frame checks
local raw = {}
local reliable = RS:WaitForChild("BLINK_RELIABLE_REMOTE", 30)
reliable.OnServerEvent:Connect(function(plr, bytes, instances)
	if typeof(bytes) == "buffer" and type(instances) == "table" and buffer.len(bytes) <= 256 then
		local inst = instances[1]
		table.insert(raw, {
			player = plr,
			len = buffer.len(bytes),
			tag = if buffer.len(bytes) > 0 then buffer.readu8(bytes, 0) else -1,
			ninst = #instances,
			instIsChar = inst ~= nil and inst == plr.Character,
			requestId = if buffer.len(bytes) >= 19 then buffer.readu32(bytes, 15) else -1,
		})
	end
end)
local function finish(reason)
	log(string.format("END reason=%s serverErrors=%d respawns=%d samples=%s", reason, errCount, respawns, table.concat(errs, " | ")))
	task.wait(0.5)
	SS:SetAttribute("R442Done", reason)
end
task.delay(900, function()
	finish("timeout")
end)

local t0 = os.clock()
while os.clock() - t0 < 180 do
	local n = 0
	for _ in readyP do
		n += 1
	end
	if n >= 2 then
		break
	end
	task.wait(0.5)
end
local list = {}
for p in readyP do
	table.insert(list, p)
end
table.sort(list, function(a, b)
	return a.Name < b.Name
end)
log("players=" .. #list .. " ownerAck=" .. tostring(require(RS.Shared.Config).OwnerAck.Enabled) .. " dec=" .. tostring(RS:GetAttribute("R442DecoderEnabled")))
if #list < 2 then
	finish("fewer-than-two-clients")
	return
end
local dev = SS:WaitForChild("StarshardDev", 30)
local function place(a, b)
	local ra = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
	if not ra then
		return
	end
	local base = ra.Position
	local look = ra.CFrame.LookVector
	local right = ra.CFrame.RightVector
	pcall(function()
		dev.PlaceFighter:Invoke(a, CFrame.lookAt(base, base + look))
		local pb = base + right * 14
		dev.PlaceFighter:Invoke(b, CFrame.lookAt(pb, pb + look)) -- side by side, both facing away from each other's line
	end)
end
local function waitDone(key, t)
	local s = os.clock()
	while not done[key] and os.clock() - s < (t or 90) do
		task.wait(0.1)
	end
	local ok = done[key] == true
	done[key] = nil
	if not ok then
		log("TIMEOUT waiting " .. key)
	end
	return ok
end
local function face(a, b)
	local ra = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
	if not ra then
		return
	end
	local base = ra.Position
	local look = ra.CFrame.LookVector
	pcall(function()
		dev.PlaceFighter:Invoke(a, CFrame.lookAt(base, base + look))
		local pb = base + look * 4.5
		dev.PlaceFighter:Invoke(b, CFrame.lookAt(pb, base))
	end)
end
local function runCase(name, a, b)
	if name == "R444diag" then
		face(a, b)
	else
		place(a, b)
	end
	task.wait(1.2)
	log(string.format("CASE %s A=%s B=%s", name, a.Name, b.Name))
	ctl:FireClient(b, "case", name, "B-arm", a.Name)
	waitDone(name .. ":B-arm", 20)
	ctl:FireClient(a, "case", name, "A", b.Name)
	waitDone(name .. ":A", 120)
	task.wait(0.3)
	ctl:FireClient(b, "case", name, "B-collect", a.Name)
	waitDone(name .. ":B-collect", 30)
end
local P1, P2 = list[1], list[2]
for _, name in { "baseline", "N1", "N2", "N3", "N4", "N5" } do
	runCase(name, P1, P2)
end
log("ROLE-REVERSAL")
for _, name in { "baseline", "N1", "N2", "N3", "N4", "N5" } do
	runCase(name, P2, P1)
end
do
	local m = P1.Character
	local c = { motor6d = 0, animationConstraint = 0 }
	for _, d in (m and m:GetDescendants() or {}) do
		if d:IsA("Motor6D") then
			c.motor6d += 1
		elseif d.ClassName == "AnimationConstraint" then
			c.animationConstraint += 1
		end
	end
	log("RIGDIAG-SERVER " .. Http:JSONEncode(c) .. " guard=" .. tostring(RS:GetAttribute("R453DecodeGuardEnabled")))
end

-- ===== decoder probe on the ACTUAL generated reliable closure (seamed TEMP Net) =====
local okD, D = pcall(function()
	return require(game:GetService("ServerScriptService").Server.Test.DecoderProbe)
end)
local decRes = { loaded = okD, enabled = okD and D.enabled }
if okD and D.enabled then
	task.wait(2.5) -- quiet: both clients idle (no cases running)
	local before = #D.list()
	local rawBefore = #raw
	local lastId = (D.list()[#D.list()] or {}).id or 0
	ctl:FireClient(P1, "one")
	task.wait(1.6)
	local rows = D.list()
	local new = {}
	for _, r in rows do
		if r.id > lastId then
			table.insert(new, r)
		end
	end
	local rawNew = {}
	for i = rawBefore + 1, #raw do
		table.insert(rawNew, raw[i])
	end
	decRes.newSamples = #new
	decRes.rawNew = {}
	for _, r in rawNew do
		table.insert(decRes.rawNew, { len = r.len, tag = r.tag, ninst = r.ninst, instIsChar = r.instIsChar, requestId = r.requestId, fromP1 = r.player == P1 })
	end
	local verified = #new == 1 and #rawNew == 1 and new[1].bytes == 19 and new[1].instances == 1 and rawNew[1].len == 19
		and rawNew[1].tag == 0 and rawNew[1].ninst == 1 and rawNew[1].instIsChar and rawNew[1].player == P1
	decRes.verifiedSingleUseMove = verified
	decRes.samplesBefore = before
	if verified then
		local okR, out = pcall(D.run, new[1].id, true)
		decRes.runOk = okR
		if okR then
			local pass, fail = 0, 0
			for _, r in out do
				if r.status == "pass" then
					pass += 1
				else
					fail += 1
				end
			end
			decRes.pass, decRes.fail, decRes.cases = pass, fail, out
		else
			decRes.runErr = tostring(out)
		end
		local okX, extra = pcall(D.runExtra, new[1].id, true)
		decRes.extraOk, decRes.extra = okX, if okX then extra else tostring(extra)
		decRes.boundary = D.boundarySummary and D.boundarySummary()
		decRes.guard = RS:GetAttribute("R453DecodeGuardEnabled") == true
	end
end
local s = Http:JSONEncode(decRes)
local n = math.ceil(#s / 700)
for i = 1, n do
	log(string.format("DECODER %d/%d %s", i, n, string.sub(s, (i - 1) * 700 + 1, i * 700)))
end
finish("complete")
