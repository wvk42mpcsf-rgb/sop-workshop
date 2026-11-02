-- TEMPORARY v39h R453 rerun driver (from R442; chunked records, swapped N2-N5, N5 validity, rig diag) (Grok Bot, 2026-10-24 local). Lives ONLY in the TEMP Studio build
-- (never in the repo). Gated: Studio + preboot ReplicatedStorage.R442Enabled. Uses the real OwnerAckProbe in the
-- game context and the real Input path (PlayerScripts.StarshardDevInput). Callback-only fault injection.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("R442Enabled") == true) then
	return
end
local ctl = RS:WaitForChild("R442Ctl_tmp", 120)
if not ctl then
	return
end
local player = Players.LocalPlayer
local function log(s)
	warn("LNCH C[" .. player.Name .. "] " .. s)
end
local errCount, errs = 0, {}
LogService.MessageOut:Connect(function(msg, kind)
	if string.find(msg, "LNCH ", 1, true) then
		return
	end
	if kind == Enum.MessageType.MessageError then
		errCount += 1
		if #errs < 15 then
			table.insert(errs, string.sub(msg, 1, 200))
		end
	end
end)
local okProbe, Probe = pcall(function()
	return require(script.Parent.Test.OwnerAckProbe)
end)
local gui = player:WaitForChild("PlayerGui")
local psc = player:WaitForChild("PlayerScripts")
local dev = psc:WaitForChild("StarshardDevInput", 60)
local devUi = psc:FindFirstChild("StarshardDevUi") or psc:WaitForChild("StarshardDevUi", 10)
local cam = workspace.CurrentCamera
local function press(a, down)
	if dev then
		dev:Fire(a, down)
	end
end
local function ui(c, v)
	if devUi then
		devUi:Fire(c, v)
	end
end
local function ready()
	local sel = gui:WaitForChild("StarshardSelect", 60)
	for _ = 1, 80 do
		if sel and sel.Enabled then
			break
		end
		task.wait(0.25)
	end
	task.wait(1.5)
	ui("Play")
	task.wait(1.5)
	if sel and sel.Enabled then
		press("Select")
	end
	local tE = os.clock()
	while os.clock() - tE < 30 do
		local c = player.Character
		if c and c:FindFirstChild("HumanoidRootPart") and not (sel and sel.Enabled) then
			break
		end
		task.wait(0.25)
	end
	task.wait(3)
end
local function aimForward()
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if root then
		local f = root.CFrame.LookVector
		cam.CFrame = CFrame.lookAt(root.Position - f * 12 + Vector3.new(0, 5, 0), root.Position + f * 10)
	end
end
local function rows()
	return Probe.trace()
end
local function since(n0, kind)
	local out = {}
	for _, r in rows() do
		if r.n > n0 and (kind == nil or r.kind == kind) then
			table.insert(out, r)
		end
	end
	return out
end
local function lastN()
	local t = rows()
	return if #t > 0 then t[#t].n else 0
end
local function count(kind, rig, n0)
	local c = 0
	for _, r in rows() do
		if r.kind == kind and r.n > (n0 or 0) and (rig == nil or r.rig == rig) then
			c += 1
		end
	end
	return c
end
local function packetOf(route, modeKind, n0)
	for _, r in since(n0 or 0, modeKind) do
		if r.route == route then
			return r.packet, r
		end
	end
	return nil
end
local function heldOf(route)
	local out = {}
	for _, h in Probe.held() do
		if h.route == route then
			table.insert(out, h)
		end
	end
	return out
end
local function waitHeld(route, n, t)
	local t0 = os.clock()
	while os.clock() - t0 < (t or 3) do
		if #heldOf(route) >= n then
			return true
		end
		task.wait(0.05)
	end
	return false
end
local function decisions(n0)
	local out = {}
	for _, r in since(n0 or 0, "decision") do
		table.insert(out, { request = r.request, sequence = r.sequence, decision = r.decision, ok = r.ok, rig = r.rig })
	end
	return out
end
local function checks()
	local pass, fail, failed = 0, 0, {}
	for _, r in rows() do
		if r.kind == "assert:pass" then
			pass += 1
		elseif r.kind == "assert:fail" then
			fail += 1
			table.insert(failed, r.decision)
		end
	end
	return pass, fail, failed
end
local function dumpTrace(name)
	local s = Http:JSONEncode(rows())
	local n = math.ceil(#s / 900)
	for i = 1, n do
		log(string.format("TRACE %s %d/%d %s", name, i, n, string.sub(s, (i - 1) * 900 + 1, i * 900)))
	end
end
local function mine()
	return Probe.rig(player.Character)
end
local function idle(t)
	task.wait(t or 1.6)
end

local A = {}
function A.baseline(res)
	Probe.begin("baseline")
	aimForward()
	press("M1")
	idle(1.6)
	local rig = mine()
	res.issue = count("issue")
	res.predicted = count("predicted")
	res.decisions = decisions()
	res.ownPose = count("pose-attempt", rig)
	res.ownWhoosh = count("whoosh-attempt", rig)
	res.presenterOwn = count("presenter", rig)
	res.fade = count("fade")
	res.expire = count("expire")
	res.state = Probe.state()
	Probe.check("baseline one issue", res.issue == 1)
	Probe.check("baseline one accept", #res.decisions == 1 and res.decisions[1].decision ~= "ignore")
end
function A.N1(res)
	Probe.begin("N1")
	aimForward()
	local rig = mine()
	-- (a) owner MoveFx DROPPED, then replayed twice (callback-only duplicates)
	Probe.mode("MoveFx", "drop")
	press("M1")
	idle(1.6)
	local pkt = packetOf("MoveFx", "arrival:drop")
	res.dropPacket = pkt
	res.dropPoseBefore = count("pose-attempt", rig)
	res.dropWhooshBefore = count("whoosh-attempt", rig)
	local n0 = lastN()
	if pkt then
		Probe.replay(pkt)
		Probe.replay(pkt)
	end
	task.wait(0.6)
	res.replayExtraPose = count("pose-attempt", rig, n0)
	res.replayExtraWhoosh = count("whoosh-attempt", rig, n0)
	res.replayExtraPresenter = count("presenter", rig, n0)
	res.replayExtraFade = count("fade", nil, n0)
	res.dropDecisions = decisions()
	Probe.check("N1 drop: owner MoveFx found", pkt ~= nil)
	Probe.check("N1 drop: result still presented once", res.dropPoseBefore >= 1 and #res.dropDecisions == 1)
	Probe.check("N1 replay x2: no extra presenter/pose/whoosh/fade", res.replayExtraPose == 0 and res.replayExtraWhoosh == 0 and res.replayExtraPresenter == 0 and res.replayExtraFade == 0)
	-- (b) owner MoveFx HELD past the result, released late
	Probe.mode("MoveFx", "hold")
	idle(0.6)
	local n1 = lastN()
	press("M1")
	idle(1.6)
	local held = heldOf("MoveFx")
	res.heldCount = #held
	local n2 = lastN()
	res.lateBeforePose = count("pose-attempt", rig, n1)
	for _, h in held do
		Probe.release(h.id)
	end
	task.wait(0.6)
	res.lateExtraPose = count("pose-attempt", rig, n2)
	res.lateExtraWhoosh = count("whoosh-attempt", rig, n2)
	res.lateExtraPresenter = count("presenter", rig, n2)
	Probe.mode("MoveFx", "pass")
	Probe.check("N1 hold: owner MoveFx held", #held >= 1)
	Probe.check("N1 late MoveFx: no extra presenter/pose/whoosh", res.lateExtraPose == 0 and res.lateExtraWhoosh == 0 and res.lateExtraPresenter == 0)
end
function A.N2(res)
	Probe.begin("N2")
	aimForward()
	Probe.mode("MoveResult", "hold")
	press("M1")
	task.wait(0.45)
	press("M1")
	idle(1.4)
	local held = heldOf("MoveResult")
	res.held = held
	res.issue = count("issue")
	local n0 = lastN()
	-- release newest first, then the older one (reversed order)
	for i = #held, 1, -1 do
		Probe.release(held[i].id)
		task.wait(0.2)
	end
	task.wait(0.4)
	res.decisions = decisions(n0)
	res.fade = count("fade", nil, n0)
	res.plans = since(n0, "plan")
	res.state = Probe.state()
	Probe.mode("MoveResult", "pass")
	Probe.check("N2 two requests held", #held >= 2)
	if #held >= 2 and #res.decisions >= 2 then
		Probe.check("N2 older-after-newer ignored", res.decisions[#res.decisions].decision == "ignore")
	end
end
function A.N3(res)
	Probe.begin("N3")
	aimForward()
	Probe.mode("MoveResult", "hold")
	press("M1")
	task.wait(0.05)
	local okW, gen = pcall(Probe.waitExpiry)
	res.waitExpiry = okW
	res.gen = if okW then gen else tostring(gen)
	waitHeld("MoveResult", 1, 2)
	local held = heldOf("MoveResult")
	res.held = #held
	res.stateBeforeLate = Probe.state()
	local n0 = lastN()
	for _, h in held do
		Probe.release(h.id)
	end
	task.wait(0.5)
	res.lateDecisions = decisions(n0)
	res.latePlans = since(n0, "plan")
	res.lateFade = count("fade", nil, n0)
	res.lateExtraPose = count("pose-attempt", mine(), n0)
	res.stateAfterLate = Probe.state()
	Probe.mode("MoveResult", "pass")
	if held[1] then
		local okI, e = pcall(Probe.assertIgnored, held[1].id)
		res.dupAfterLate = if okI then "ignored" else tostring(e)
	end
	Probe.check("N3 expiry observed and late result decided", okW and #res.lateDecisions >= 1)
end
function A.N4(res, ask)
	Probe.begin("N4")
	aimForward()
	local oldRig = mine()
	local before = Probe.state()
	Probe.mode("MoveResult", "hold")
	press("M1")
	waitHeld("MoveResult", 1, 2)
	local old = heldOf("MoveResult")
	res.oldHeld = #old
	local oldChar = player.Character
	ask("respawn")
	local t0 = os.clock()
	while os.clock() - t0 < 20 and (player.Character == oldChar or not (player.Character and player.Character:FindFirstChild("HumanoidRootPart"))) do
		task.wait(0.1)
	end
	task.wait(3.2)
	res.respawned = player.Character ~= oldChar
	local newRig = mine()
	res.rigChanged = newRig ~= oldRig
	aimForward()
	press("M1")
	waitHeld("MoveResult", #old + 1, 3)
	local all = heldOf("MoveResult")
	res.heldTotal = #all
	local n0 = lastN()
	for i = #all, 1, -1 do -- new rig's result first, then the stale old-rig result
		Probe.release(all[i].id)
		task.wait(0.2)
	end
	task.wait(0.5)
	res.decisions = decisions(n0)
	res.after = Probe.state()
	res.nextIdMonotonic = res.after.nextId > before.nextId
	res.oldPoseOnNewRig = count("pose-attempt", newRig, n0)
	Probe.mode("MoveResult", "pass")
	Probe.check("N4 respawned to a new rig", res.respawned and res.rigChanged)
	Probe.check("N4 request ids monotonic across respawn", res.nextIdMonotonic)
	local lastD = res.decisions[#res.decisions]
	if lastD then
		Probe.check("N4 stale old-rig result ignored", lastD.decision == "ignore")
	end
end
function A.N5(res)
	Probe.begin("N5")
	aimForward()
	press("M1")
	idle(1.4)
	local pkt = packetOf("MoveResult", "arrival:pass")
	res.packet = pkt
	if pkt then
		local ok1, e1 = pcall(Probe.assertIgnored, pkt)
		res.duplicate = if ok1 then "ignored" else tostring(e1)
		local ok2, e2 = pcall(Probe.assertIgnored, pkt, true)
		res.unknown = if ok2 then "ignored" else tostring(e2)
	end
	local okB, eB = pcall(Probe.assertBounded)
	res.bounded = if okB then "ok" else tostring(eB)
	-- R453: N5 is INVALID unless the stress actually holds callbacks. Settle, then prove one hold first.
	local hum0 = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	res.preHealth = hum0 and hum0.Health
	task.wait(1.5)
	aimForward()
	Probe.mode("MoveResult", "hold")
	local nPre = lastN()
	press("M1")
	res.preHoldOk = waitHeld("MoveResult", 1, 3)
	res.preHoldArrivals = { pass = count("arrival:pass", nil, nPre), hold = count("arrival:hold", nil, nPre), issue = count("issue", nil, nPre) }
	for _, h in heldOf("MoveResult") do
		Probe.release(h.id)
	end
	task.wait(1.2)
	-- bounded ledger stress: 34 requests with results held, then released in order
	local s0 = Probe.state()
	local nS = lastN()
	for _ = 1, 34 do
		press("M1")
		task.wait(0.5)
	end
	waitHeld("MoveResult", 34, 3)
	local held = heldOf("MoveResult")
	res.stressHeld = #held
	res.stressArrivals = { pass = count("arrival:pass", nil, nS), hold = count("arrival:hold", nil, nS), issue = count("issue", nil, nS) }
	res.stressValid = #held > 0
	res.stressStateHeld = Probe.state()
	local okB2, eB2 = pcall(Probe.assertBounded)
	res.boundedWhileHeld = if okB2 then "ok" else tostring(eB2)
	local n0 = lastN()
	for _, h in held do
		Probe.release(h.id)
	end
	task.wait(0.6)
	local d = decisions(n0)
	local kinds = {}
	for _, x in d do
		kinds[x.decision] = (kinds[x.decision] or 0) + 1
	end
	res.stressDecisionKinds = kinds
	res.stressFirstDecision = d[1] and d[1].decision
	res.stressIssued = Probe.state().nextId - s0.nextId
	local okB3, eB3 = pcall(Probe.assertBounded)
	res.boundedAfter = if okB3 then "ok" else tostring(eB3)
	Probe.mode("MoveResult", "pass")
	Probe.check("N5 stress held nonzero (else INVALID)", res.stressValid)
end

-- R444 diagnostic only (OFF flags as shipped, OwnerAck ON): real M1 chain onto B, grounded then jump-held 4th M1.
function A.R444diag(res)
	Probe.begin("baseline")
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local function chain(jump)
		for i = 1, 4 do
			if i == 4 and jump and hum then
				hum.Jump = true
				task.wait(0.22)
			end
			press("M1")
			task.wait(0.45)
		end
		task.wait(1.8)
	end
	chain(false)
	local mid = lastN()
	task.wait(2.5)
	chain(true)
	local own = {}
	for _, r in rows() do
		if r.kind == "predicted" or r.kind == "decision" then
			table.insert(own, { kind = r.kind, move = r.move, request = r.request, decision = r.decision, ok = r.ok, second = r.n > mid })
		end
	end
	res.own = own
end
local actorRig = nil
local function observe(name, actorName)
	Probe.begin(name)
	local actor = Players:FindFirstChild(actorName)
	actorRig = actor and actor.Character and Probe.rig(actor.Character)
end
local function observed(res, actorName)
	local actor = Players:FindFirstChild(actorName)
	local rigNow = actor and actor.Character and Probe.rig(actor.Character)
	res.actorRigs = { actorRig, rigNow }
	local pres, poses = 0, 0
	for _, r in rows() do
		if r.kind == "presenter" and (r.rig == actorRig or r.rig == rigNow) then
			pres += 1
		end
		if r.kind == "pose-attempt" and (r.rig == actorRig or r.rig == rigNow) then
			poses += 1
		end
	end
	res.observerPresenterForActor = pres
	res.observerPoseForActor = poses
	res.observerMoveFxArrivals = count("arrival:pass")
	res.observerDrops = count("arrival:drop") + count("arrival:hold")
	local moves = {}
	for _, r in rows() do
		if r.kind == "presenter" and (r.rig == actorRig or r.rig == rigNow) then
			table.insert(moves, r.move)
		end
	end
	res.observerMoves = moves
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	res.observerHealth = h and h.Health
end

local busy = false
ctl.OnClientEvent:Connect(function(cmd, name, role, other)
	if cmd == "case" then
		task.spawn(function()
			while busy do
				task.wait(0.05)
			end
			busy = true
			local res = { case = name, role = role, player = player.Name }
			local ok, e = pcall(function()
				if role == "A" then
					A[name](res, function(what)
						ctl:FireServer(what)
					end)
				elseif role == "B-arm" then
					observe(name, other)
				elseif role == "B-collect" then
					observed(res, other)
				end
			end)
			res.ok = ok
			res.err = if ok then nil else tostring(e)
			if role ~= "B-arm" then
				local p, f, failed = checks()
				res.checksPass, res.checksFail, res.failed = p, f, failed
				res.clientErrors = errCount
				res.clientErrorSamples = errs
				dumpTrace(name .. "-" .. role)
			end
			local ok2, s = pcall(Http.JSONEncode, Http, res)
			if not ok2 then
				s = Http:JSONEncode({ case = name, role = role, encodeFailed = tostring(s) })
			end
			local key = name .. ":" .. role .. ":" .. string.sub(player.Name, -1)
			local n = math.ceil(#s / 700)
			for i = 1, n do
				log(string.format("REC %s %d/%d %s", key, i, n, string.sub(s, (i - 1) * 700 + 1, i * 700)))
			end
			busy = false
			ctl:FireServer("done", name .. ":" .. role)
		end)
	elseif cmd == "one" then
		aimForward()
		press("M1")
	end
end)

local function rigDiag(model)
	local out = { motor6d = 0, animationConstraint = 0, ballSocket = 0, joints = {} }
	if not model then
		return out
	end
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			out.motor6d += 1
		elseif d.ClassName == "AnimationConstraint" then
			out.animationConstraint += 1
		elseif d:IsA("BallSocketConstraint") then
			out.ballSocket += 1
		end
		if d.Name == "Waist" or d.Name == "Neck" or d.Name == "Root" or d.Name == "RightShoulder" then
			table.insert(out.joints, d.Name .. "=" .. d.ClassName .. "@" .. (if d.Parent then d.Parent.Name else "nil"))
		end
	end
	return out
end
ready()
log("RIGDIAG " .. Http:JSONEncode(rigDiag(player.Character)))
log("ENV probeLoaded=" .. tostring(okProbe) .. " probeEnabled=" .. tostring(okProbe and Probe.enabled) .. " R442=" .. tostring(RS:GetAttribute("R442Enabled")) .. " dec=" .. tostring(RS:GetAttribute("R442DecoderEnabled")) .. " ownerAck=" .. tostring(require(RS.Shared.Config).OwnerAck.Enabled))
ctl:FireServer("ready")
