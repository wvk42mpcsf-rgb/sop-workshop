-- TEMPORARY v39h R449c two-client dash-camera coordinator (Grok Bot, 2026-10-24 local). TEMP Studio build only.
-- Gated: Studio + preboot ReplicatedStorage.R449Enabled. Sends row commands; never changes gameplay rules.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SS = game:GetService("ServerStorage")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("R449Enabled") == true) then
	return
end
local function log(s)
	warn("LNCH S " .. s)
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
local ctl = Instance.new("RemoteEvent")
ctl.Name = "R449Ctl_tmp"
ctl.Parent = RS
local readyP, acks = {}, {}
local dev = SS:WaitForChild("StarshardDev", 10)
local P1, P2
local base, look = Vector3.new(0, 5, 0), Vector3.new(0, 0, -1)
local function place()
	pcall(function()
		dev.PlaceFighter:Invoke(P1, CFrame.lookAt(base, base + look))
		local pb = base + look * 12
		dev.PlaceFighter:Invoke(P2, CFrame.lookAt(pb, base))
	end)
end
ctl.OnServerEvent:Connect(function(plr, cmd, data)
	if cmd == "ready" then
		readyP[plr] = true
		log("ready " .. (if plr == P1 then "client-A" elseif plr == P2 then "client-B" else "?"))
	elseif cmd == "ack" then
		acks[plr.Name .. ":" .. tostring(data)] = true
	elseif cmd == "respawn" and plr == P1 then
		log("respawn client-A (harness LoadCharacter)")
		plr:LoadCharacter()
		task.wait(1)
		place()
	end
end)
local function finish(reason)
	log(string.format("END reason=%s serverErrors=%d samples=%s", reason, errCount, table.concat(errs, " | ")))
	SS:SetAttribute("R442Done", true)
end
task.delay(900, function()
	finish("timeout")
end)
local t = os.clock()
while os.clock() - t < 240 do
	local n = 0
	for _ in readyP do
		n += 1
	end
	if n >= 2 then
		break
	end
	task.wait(0.5)
end
local list = Players:GetPlayers()
table.sort(list, function(a, b)
	return a.Name < b.Name
end)
P1, P2 = list[1], list[2]
if not (P1 and P2) then
	finish("not-two-players")
	return
end
ctl:FireClient(P1, "role", "client-A")
ctl:FireClient(P2, "role", "client-B")
local ra = P1.Character and P1.Character:FindFirstChild("HumanoidRootPart")
base = ra and ra.Position or base
look = ra and ra.CFrame.LookVector or look
place()
task.wait(1.5)
local function waitAck(tag, timeout)
	local t0 = os.clock()
	while os.clock() - t0 < (timeout or 30) do
		if acks[P1.Name .. ":" .. tag] and acks[P2.Name .. ":" .. tag] then
			return true
		end
		task.wait(0.1)
	end
	return false
end
local plan = {}
for _, f in { false, true } do
	table.insert(plan, { name = "D2-real", flag = f, fps = 60, rep = 1 })
end
for _, fpsv in { 60, 30 } do
	for rep = 1, 3 do
		for _, f in { false, true } do
			table.insert(plan, { name = "D5", flag = f, fps = fpsv, rep = rep })
			table.insert(plan, { name = "D6", flag = f, fps = fpsv, rep = rep })
		end
	end
end
table.insert(plan, { name = "D7-lifecycle", flag = false, fps = 60, rep = 1 })
table.insert(plan, { name = "D7-lifecycle", flag = true, fps = 60, rep = 1 })
for i, row in plan do
	place()
	task.wait(1.0)
	row.key = string.format("%d:%s", i, row.name)
	ctl:FireAllClients("row", row)
	local ok = waitAck(row.key, 40)
	log(string.format("ROWDONE %s rep=%d flag=%s fps=%d acked=%s", row.name, row.rep, tostring(row.flag), row.fps, tostring(ok)))
	if (row.name == "D5" or row.name == "D6") and row.rep == 1 and row.fps == 60 then
		log("SHOT " .. row.name .. "-" .. (if row.flag then "on" else "off"))
		task.wait(2.5)
	end
	if row.name == "D7-lifecycle" then
		task.wait(3)
	end
end
ctl:FireAllClients("final")
waitAck("final", 10)
finish("complete")
