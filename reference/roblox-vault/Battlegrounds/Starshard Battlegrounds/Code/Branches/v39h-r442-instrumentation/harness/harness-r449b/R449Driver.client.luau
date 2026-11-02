-- TEMPORARY v39h R449 dash-camera client probe (Grok Bot, 2026-10-24 local). TEMP Studio build only.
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
-- D1/D2: injected overlapping Dash pulse (+0.10 s), then a fresh Dash after expiry
ROWS["D2-overlap"] = function()
	startRec()
	SurgeCamera.punch("Dash")
	task.wait(0.1)
	SurgeCamera.punch("Dash")
	task.wait(0.9)
	local r = stopRec()
	local peak, last, maxima = fovStats(r)
	startRec()
	SurgeCamera.punch("Dash")
	task.wait(0.8)
	local r2 = stopRec()
	local p2, l2 = fovStats(r2)
	return string.format(
		"peak=%s end=%s maxima=%d afterExpiryPeak=%s afterExpiryEnd=%s fps=%d",
		peak,
		last,
		maxima,
		p2,
		l2,
		fps(r)
	)
end
-- D2/D8: one REAL dash press (prediction + OwnerAck echo); observer samples the same window
ROWS["D2-real"] = function()
	local f = State.fighter:get()
	local phase = if f then tostring(f.Phase) else "nil"
	local i0 = intents
	startRec()
	dev:Fire("Dash")
	task.wait(1.0)
	local r = stopRec()
	local peak, last, maxima = fovStats(r)
	return string.format(
		"peak=%s end=%s maxima=%d roll=%s fps=%d predictedIntents=%d fighterPhase=%s",
		peak,
		last,
		maxima,
		rollMax(r),
		fps(r),
		intents - i0,
		phase
	)
end
-- D3: Reduced Shake before, and toggled during a Dash+Heavy pair; Heavy-only reference
ROWS["D3-shake"] = function()
	Feel.setReducedShake(true)
	startRec()
	SurgeCamera.punch("Dash")
	task.wait(0.6)
	local pBefore = fovStats(stopRec())
	Feel.setReducedShake(false)
	task.wait(0.6)
	startRec()
	SurgeCamera.punch("Heavy")
	task.wait(0.6)
	local rh = stopRec()
	local hPeak, hEnd = fovStats(rh)
	task.wait(0.4)
	startRec()
	SurgeCamera.punch("Dash")
	SurgeCamera.punch("Heavy")
	task.wait(0.1)
	Feel.setReducedShake(true)
	task.wait(0.1)
	Feel.setReducedShake(false)
	task.wait(0.6)
	local r = stopRec()
	local afterPeak, afterEnd = fovStats(r, 0.12)
	return string.format(
		"beforePeak=%s heavyOnlyPeak=%s heavyOnlyEnd=%s pairAfterTogglePeak=%s pairEnd=%s",
		pBefore,
		hPeak,
		hEnd,
		afterPeak,
		afterEnd
	)
end
-- D4: existing gates applied DURING an active Dash beat
ROWS["D4-gates"] = function()
	local out = {}
	for _, gate in { "rm", "cm0", "re", "held" } do
		startRec()
		SurgeCamera.punch("Dash")
		task.wait(0.1)
		if gate == "rm" then
			player:SetAttribute("R449TempForceReducedMotion", true)
		elseif gate == "cm0" then
			player:SetAttribute(Config.Ui.CameraMotionAttribute, 0)
		elseif gate == "re" then
			VfxBudget.setReducedEffects(true)
		else
			CameraFollow.hold("r449tmp")
		end
		task.wait(0.6)
		local r = stopRec()
		local before = fovStats(r)
		local after = fovStats(r, 0.15)
		if gate == "held" then
			CameraFollow.release("r449tmp")
		end
		reset()
		table.insert(out, gate .. ":" .. tostring(before) .. "/" .. tostring(after))
	end
	return "peakBefore/after0.15 " .. table.concat(out, " ")
end
-- D5: equal-frame camera replacement during a Feel shake; plus ordinary-camera residual roll
ROWS["D5-replace"] = function()
	local old = workspace.CurrentCamera
	Feel.shake(3, 0.28)
	local n, newCam, setCF = 0, nil, nil
	local drift, oldTouched = 0, 0
	local oldCF: CFrame? = nil
	onPost = function()
		n += 1
		if n == 4 then
			newCam = Instance.new("Camera")
			newCam.Name = "R449TmpCam"
			newCam.CameraType = Enum.CameraType.Scriptable
			newCam.CFrame = old.CFrame
			setCF = old.CFrame
			newCam.FieldOfView = old.FieldOfView
			newCam.Parent = workspace
			workspace.CurrentCamera = newCam
			oldCF = old.CFrame
		elseif n > 4 and n <= 12 and newCam and setCF then
			drift = math.max(drift, angle(setCF, newCam.CFrame))
			if oldCF and angle(oldCF, old.CFrame) > 1e-6 then
				oldTouched += 1
			end
		end
	end
	task.wait(0.6)
	onPost = nil
	workspace.CurrentCamera = old
	if newCam then
		newCam:Destroy()
	end
	task.wait(1.2)
	startRec()
	Feel.shake(3, 0.28)
	task.wait(0.9)
	local r = stopRec()
	return string.format(
		"newCamDriftDeg=%s oldCamWritesAfterSwap=%d ordinaryShakeRollPeak=%s residualRollAfter0.5=%s",
		r3(math.deg(drift)),
		oldTouched,
		rollMax(r, 0, 0.3),
		rollMax(r, 0.5, 0.9)
	)
end
-- D6: Scriptable takeover mid-shake, then Custom release (old beat must not replay when ON)
ROWS["D6-scriptable"] = function()
	local cam = workspace.CurrentCamera
	Feel.shake(3, 0.28)
	task.wait(0.05)
	cam.CameraType = Enum.CameraType.Scriptable
	startRec()
	task.wait(0.12)
	local r = stopRec()
	local writes = 0
	for i, s in r do
		if i > 1 and s.d > 1e-5 then
			writes += 1
		end
	end
	cam.CameraType = Enum.CameraType.Custom
	startRec()
	task.wait(0.4)
	local r2 = stopRec()
	return string.format(
		"scriptableFrames=%d feelWritesWhileScriptable(after first)=%d rollAfterCustomRelease=%s",
		#r,
		writes,
		rollMax(r2, 0.02, 0.4)
	)
end
-- D7: respawn during an active dash beat; nested hold/release during a Dash beat
ROWS["D7-lifecycle"] = function()
	startRec()
	dev:Fire("Dash")
	task.wait(0.1)
	ctl:FireServer("respawn")
	task.wait(2.5)
	local r = stopRec()
	local cam = workspace.CurrentCamera
	local finalFov = cam and cam.FieldOfView or -1
	local camType = cam and cam.CameraType.Name or "nil"
	task.wait(2)
	startRec()
	SurgeCamera.punch("Dash")
	task.wait(0.05)
	CameraFollow.hold("r449a")
	CameraFollow.hold("r449b")
	task.wait(0.1)
	CameraFollow.release("r449b")
	task.wait(0.1)
	CameraFollow.release("r449a")
	task.wait(0.6)
	local r2 = stopRec()
	local _, l2 = fovStats(r2, 0.3)
	return string.format(
		"respawnFinalFov=%s camType=%s respawnSamples=%d nestedHoldFinalFov=%s nestedLateDevEnd=%s",
		r3(finalFov),
		camType,
		#r,
		r3(workspace.CurrentCamera.FieldOfView),
		l2
	)
end
ctl.OnClientEvent:Connect(function(cmd, v)
	if cmd == "role" then
		role = v
	elseif cmd == "row" then
		Config.Feel.DashCamera.Enabled = v.flag
		local res
		if role == "client-A" then
			reset()
			local ok, out = pcall(ROWS[v.name])
			res = if ok then out else "ERROR " .. string.sub(tostring(out), 1, 120)
		else
			-- observer: sample the owner's row window
			startRec()
			while not v.done do
				task.wait(0.1)
				if os.clock() - t0 > (v.window or 6) then
					break
				end
			end
			local r = stopRec()
			local peak, last = fovStats(r)
			res = string.format("observerPeak=%s observerEnd=%s fps=%d", peak, last, fps(r))
		end
		log(string.format("ROW %s flag=%s %s", v.name, tostring(v.flag), res))
		log(string.format("ROWERR %s flag=%s errors=%d", v.name, tostring(v.flag), errCount))
		ctl:FireServer("ack", v.name .. ":" .. tostring(v.flag))
	elseif cmd == "final" then
		log(
			string.format(
				"FINAL errors=%d ping=%dms samples=%s",
				errCount,
				math.floor(player:GetNetworkPing() * 1000),
				table.concat(errs, " | ")
			)
		)
		ctl:FireServer("ack", "final")
	end
end)
ready()
ctl:FireServer("ready")
