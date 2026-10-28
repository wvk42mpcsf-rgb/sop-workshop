-- TEMPORARY v39h R457 real-Animator replay client (Grok Bot, 2026-10-24 local). TEMP Studio build only.
-- Gated: Studio + preboot ReplicatedStorage.R457Enabled and workspace.R457ReplayProbe. Arms Codex's ReplayProbe on the
-- attacker's real model (own track on the attacker client, the observer's local track on the victim client).
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("R457Enabled") == true and workspace:GetAttribute("R457ReplayProbe") == true) then
	return
end
local ctl = RS:WaitForChild("R457Ctl_tmp", 120)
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
		if #errs < 10 then
			table.insert(errs, string.sub(msg, 1, 160))
		end
	end
end)
local Probe = require(script.Parent:WaitForChild("Test"):WaitForChild("ReplayProbe"))
local gui = player:WaitForChild("PlayerGui")
local psc = player:WaitForChild("PlayerScripts")
local dev = psc:WaitForChild("StarshardDevInput", 60)
local devUi = psc:FindFirstChild("StarshardDevUi") or psc:WaitForChild("StarshardDevUi", 10)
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
end
local armed = {}
ctl.OnClientEvent:Connect(function(cmd, v)
	if cmd == "arm" then
		local attacker = Players:FindFirstChild(v.attacker)
		local model = attacker and attacker.Character
		local ok, err = pcall(Probe.arm, v.row, v.mode, model)
		armed[v.row] = { ok = ok, err = if ok then nil else string.sub(tostring(err), 1, 160), own = attacker == player }
		ctl:FireServer("ack", "a:" .. v.row)
	elseif cmd == "m1one" then
		local target = v
		local c = player.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		local tp = target and target:FindFirstChild("HumanoidRootPart")
		if hrp and tp then
			workspace.CurrentCamera.CFrame = CFrame.lookAt(hrp.Position + Vector3.new(0, 2, 0), tp.Position)
		end
		task.wait(0.1)
		if dev then
			dev:Fire("M1")
		end
	elseif cmd == "finish" then
		local a = armed[v] or {}
		local out
		if a.ok then
			local ok, row = pcall(Probe.finish)
			out = if ok then row else { finishError = string.sub(tostring(row), 1, 160) }
		else
			out = { armError = a.err }
		end
		out.role = if a.own then "attacker-own-track" else "observer-local-track"
		out.clientErrors = errCount
		out.clientErrorSamples = errs
		local s = Http:JSONEncode(out)
		local n = math.ceil(#s / 700)
		for i = 1, n do
			log(string.format("PROBE %s %d/%d %s", v, i, n, string.sub(s, (i - 1) * 700 + 1, i * 700)))
		end
		ctl:FireServer("ack", "f:" .. v)
	end
end)
ready()
ctl:FireServer("ready")
