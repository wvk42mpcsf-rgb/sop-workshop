-- TEMPORARY v39h R449c dash-camera client probe (Grok Bot, 2026-10-24 local). TEMP Studio build only.
-- Gated: Studio + preboot ReplicatedStorage.R449Enabled. Owner (client-A) runs rows; observer (client-B) samples.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("R449Enabled") == true) then
	return
end
local ctl = RS:WaitForChild("R449Ctl_tmp", 120)
if not ctl then
	return
end
local player = Players.LocalPlayer
local role = "?"
local function log(s)
	warn("LNCH C[" .. role .. "] " .. s)
end
local errCount, errs = 0, {}
LogService.MessageOut:Connect(function(msg, kind)
	if string.find(msg, "LNCH ", 1, true) then
		return
	end
	if kind == Enum.MessageType.MessageError then
		errCount += 1
		if #errs < 6 then
			table.insert(errs, string.sub(msg, 1, 140))
		end
	end
end)
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Feel = require(script.Parent:WaitForChild("Vfx"):WaitForChild("Feel"))
local VfxBudget = require(script.Parent:WaitForChild("Vfx"):WaitForChild("VfxBudget"))
local SurgeCamera = require(script.Parent:WaitForChild("Controllers"):WaitForChild("SurgeCamera"))
local CameraFollow = require(script.Parent:WaitForChild("Controllers"):WaitForChild("CameraFollow"))
local gui = player:WaitForChild("PlayerGui")
local psc = player:WaitForChild("PlayerScripts")
local dev = psc:WaitForChild("StarshardDevInput", 60)
local devUi = psc:FindFirstChild("StarshardDevUi") or psc:WaitForChild("StarshardDevUi", 10)
local BASE = Config.Camera.BaseFov
local State = require(script.Parent:WaitForChild("State"))
local intents = 0
State.dashIntent:connect(function()
	intents += 1
end)
local function ready()
	local sel = gui:WaitForChild("StarshardSelect", 60)
	for _ = 1, 80 do
		if sel and sel.Enabled then
			break
		end
		task.wait(0.25)
	end
	task.wait(1.5)
	if devUi then
		devUi:Fire("Play")
	end
	task.wait(1.5)
	if sel and sel.Enabled and dev then
		dev:Fire("Select")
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
-- sampler: P198 (before Feel unshake 199 / camera 200 / Feel shake 201 / SurgeCamera 202) and P210 (after all)
local rec: { any }? = nil
local t0 = 0
local watchCam: Camera? = nil
local preCF: CFrame? = nil
local onPost: ((number) -> ())? = nil
local frames = 0
local function angle(a: CFrame, b: CFrame): number
	local _, ang = (a:ToObjectSpace(b)):ToAxisAngle()
	return math.abs(ang)
end
RunService:BindToRenderStep("R449TmpPre", 198, function()
	local cam = watchCam or workspace.CurrentCamera
	preCF = cam and cam.CFrame
end)
RunService:BindToRenderStep("R449TmpPost", 210, function(dt)
	frames += 1
	local cam = workspace.CurrentCamera
	local w = watchCam or cam
	if rec and cam then
		table.insert(rec, {
			t = os.clock() - t0,
			fov = cam.FieldOfView,
			roll = math.abs(cam.CFrame.RightVector.Y),
			d = if w and preCF then angle(preCF, w.CFrame) else 0,
			dt = dt,
		})
	end
	if onPost then
		onPost(dt)
	end
end)
local function startRec()
	rec = {}
	t0 = os.clock()
end
local function stopRec()
	local r = rec or {}
	rec = nil
	return r
end
local function r3(x)
	return math.floor(x * 1000 + 0.5) / 1000
end
local function fovStats(r, from)
	local peak, last, maxima, prev, rising = 0, 0, 0, 0, false
	for _, s in r do
		if s.t >= (from or 0) then
			local dev = math.abs(s.fov - BASE)
			if dev > peak then
				peak = dev
			end
			if dev > 0.01 then
				last = s.t
			end
			if dev > prev + 1e-4 then
				rising = true
			elseif dev < prev - 1e-4 and rising then
				maxima += 1
				rising = false
			end
			prev = dev
		end
	end
	return r3(peak), r3(last), maxima
end
local function rollMax(r, from, to)
	local m = 0
	for _, s in r do
		if s.t >= (from or 0) and s.t <= (to or 99) and s.roll > m then
			m = s.roll
		end
	end
	return r3(m * 1000) / 1000
end
local function fps(r)
	local sum, n = 0, 0
	for _, s in r do
		sum += s.dt
		n += 1
	end
	return if sum > 0 then math.floor(n / sum + 0.5) else 0
end
local function reset()
	Feel.setReducedShake(false)
	player:SetAttribute("R449TempForceReducedMotion", nil)
	player:SetAttribute(Config.Ui.CameraMotionAttribute, nil)
	VfxBudget.setReducedEffects(false)
	task.wait(0.9)
end
local ROWS = {}
-- ===== R449c: Codex's discriminating D5/D6 plan on the ACTUAL Feel writes (TEMP trace hook) =====
local fpsCap = 60
RunService:BindToRenderStep("R449cFpsCap", 1, function()
	if fpsCap < 60 then
		local s = os.clock()
		while os.clock() - s < (1 / fpsCap - 1 / 60) do
		end
	end
end)
local function trace(): { any }
	return (Feel :: any).r449Trace or {}
end
local function startTrace()
	(Feel :: any).r449Trace = {}
end
local function stopTrace(): { any }
	local t = trace()
	;(Feel :: any).r449Trace = nil
	return t
end
local function firstApply(timeout: number): any
	local s = os.clock()
	while os.clock() - s < timeout do
		for _, r in trace() do
			if r.stage == "apply" and r.deg > 1e-4 then
				return r
			end
		end
		RunService.RenderStepped:Wait()
	end
	return nil
end
local function waitAfter(priority: number, fn: () -> ())
	local done = false
	local name = "R449cOnce" .. tostring(os.clock())
	RunService:BindToRenderStep(name, priority, function()
		if not done then
			done = true
			fn()
		end
	end)
	while not done do
		RunService.RenderStepped:Wait()
	end
	RunService:UnbindFromRenderStep(name)
end
-- D5: after a nonidentity apply, at priority 203 swap CurrentCamera to a distinct camera with the written CFrame.
ROWS["D5"] = function()
	local old = workspace.CurrentCamera
	startTrace()
	Feel.shake(3, 0.28)
	local a = firstApply(0.5)
	if not a then
		stopTrace()
		return "INVALID no-nonidentity-apply"
	end
	local newCam = Instance.new("Camera")
	newCam.Name = "R449cTmpCam"
	local swapFrame = -1
	waitAfter(203, function()
		newCam.CameraType = old.CameraType
		newCam.FieldOfView = old.FieldOfView
		newCam.CFrame = old.CFrame -- equals Feel's written CFrame this frame
		newCam.Parent = workspace
		workspace.CurrentCamera = newCam
		local tr = trace()
		swapFrame = if #tr > 0 then tr[#tr].frame else -1
	end)
	for _ = 1, 3 do
		RunService.RenderStepped:Wait()
	end
	local tr = stopTrace()
	workspace.CurrentCamera = old
	newCam:Destroy()
	local invOnNew, invOnNewDeg, applyOnNew, firstRemoveFrame = 0, 0, 0, -1
	local newTok = nil
	for _, r in tr do
		if r.frame > swapFrame and r.cam ~= a.cam then
			newTok = r.cam
			if r.stage == "remove" then
				invOnNew += 1
				invOnNewDeg = math.max(invOnNewDeg, r.deg)
				if firstRemoveFrame < 0 then
					firstRemoveFrame = r.frame
				end
			else
				applyOnNew += 1
			end
		end
	end
	task.wait(0.4)
	return string.format(
		"fps=%d applyCam=%s applyDeg=%s swapFrame=%d replacementCam=%s inverseWritesOnReplacement=%d maxInverseDeg=%s firstRemoveFrame=%d appliesOnReplacement=%d traceRows=%d",
		fpsCap, a.cam, tostring(a.deg), swapFrame, tostring(newTok), invOnNew, tostring(invOnNewDeg), firstRemoveFrame, applyOnNew, #tr
	)
end
-- D6: after the first nonzero apply, set Scriptable; then return to Custom inside the beat.
ROWS["D6"] = function()
	local cam = workspace.CurrentCamera
	startTrace()
	Feel.shake(3, 0.4)
	local a = firstApply(0.5)
	if not a then
		stopTrace()
		return "INVALID no-nonidentity-apply"
	end
	local f0 = -1
	waitAfter(203, function()
		cam.CameraType = Enum.CameraType.Scriptable
		local tr = trace()
		f0 = tr[#tr].frame
	end)
	task.wait(0.1)
	local f1 = -1
	waitAfter(203, function()
		cam.CameraType = Enum.CameraType.Custom
		local tr = trace()
		f1 = if #tr > 0 then tr[#tr].frame else f0
	end)
	task.wait(0.25)
	local tr = stopTrace()
	local appliesScript, removesScript, appliesAfter, removesAfter = 0, 0, 0, 0
	for _, r in tr do
		if r.frame > f0 and r.frame <= f1 then
			if r.stage == "apply" then
				appliesScript += 1
			else
				removesScript += 1
			end
		elseif r.frame > f1 then
			if r.stage == "apply" then
				appliesAfter += 1
			else
				removesAfter += 1
			end
		end
	end
	task.wait(0.4)
	return string.format(
		"fps=%d firstApplyAge=%s scriptableFrame=%d customFrame=%d appliesWhileScriptable=%d inverseCleanupsWhileScriptable=%d appliesAfterCustom=%d removesAfterCustom=%d traceRows=%d",
		fpsCap, tostring(a.age), f0, f1, appliesScript, removesScript, appliesAfter, removesAfter, #tr
	)
end
-- Real dash via the ordinary input path (StarshardDevInput -> Input), before any LoadCharacter.
ROWS["D2-real"] = function()
	local i0 = intents
	local f = State.fighter:get()
	local phase0 = if f then tostring(f.Phase) else "nil"
	local adopted, seenPhase = 0, {}
	local conn = State.fighter:observe(function(v)
		if v and v.Phase then
			seenPhase[tostring(v.Phase)] = true
		end
	end)
	startRec()
	startTrace()
	dev:Fire("Dash")
	task.wait(1.0)
	local tr = stopTrace()
	local r = stopRec()
	conn()
	for k in seenPhase do
		if string.find(string.lower(k), "dash", 1, true) then
			adopted += 1
		end
	end
	local peak, last, maxima = fovStats(r)
	local phases = {}
	for k in seenPhase do
		table.insert(phases, k)
	end
	table.sort(phases)
	return string.format(
		"predictedIntents=%d adoptedDashPhaseSeen=%d phase0=%s phases=%s fovPeak=%s fovEnd=%s maxima=%d feelApplies=%d fps=%d",
		intents - i0, adopted, phase0, table.concat(phases, "/"), peak, last, maxima, #tr, fps(r)
	)
end
ROWS["D7-lifecycle"] = function()
	startRec()
	dev:Fire("Dash")
	task.wait(0.1)
	ctl:FireServer("respawn")
	task.wait(2.5)
	local r = stopRec()
	local cam = workspace.CurrentCamera
	return string.format("respawnFinalFov=%s camType=%s respawnSamples=%d base=%s", r3(cam.FieldOfView), cam.CameraType.Name, #r, tostring(BASE))
end
ctl.OnClientEvent:Connect(function(cmd, v)
	if cmd == "role" then
		role = v
	elseif cmd == "row" then
		Config.Feel.DashCamera.Enabled = v.flag
		fpsCap = v.fps or 60
		local res
		if role == "client-A" then
			reset()
			local ok, out = pcall(ROWS[v.name])
			res = if ok then out else "ERROR " .. string.sub(tostring(out), 1, 160)
		else
			res = "observer"
		end
		fpsCap = 60
		log(string.format("ROW %s rep=%s flag=%s %s", v.name, tostring(v.rep), tostring(v.flag), res))
		ctl:FireServer("ack", v.key)
	elseif cmd == "final" then
		log(string.format("FINAL errors=%d ping=%dms samples=%s", errCount, math.floor(player:GetNetworkPing() * 1000), table.concat(errs, " | ")))
		ctl:FireServer("ack", "final")
	end
end)
ready()
ctl:FireServer("ready")
