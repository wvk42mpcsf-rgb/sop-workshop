-- TEMPORARY v39h R449 two-client dash-camera coordinator (Grok Bot, 2026-10-24 local). TEMP Studio build only.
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
local ROWS = {
	{ "D2-overlap", 4 },
	{ "D2-real", 3 },
	{ "D3-shake", 6 },
	{ "D4-gates", 10 },
	{ "D5-replace", 5 },
	{ "D6-scriptable", 3 },
	{ "D7-lifecycle", 8 },
}
local SHOT = { ["D2-overlap"] = true, ["D2-real"] = true, ["D6-scriptable"] = true, ["D7-lifecycle"] = true }
for _, flag in { true, false } do -- run5: ON first (discriminates post-respawn real-dash)
	log("FLAG " .. tostring(flag))
	for _, row in ROWS do
		place()
		task.wait(1.2)
		ctl:FireAllClients("row", { name = row[1], flag = flag, window = row[2] })
		local ok = waitAck(row[1] .. ":" .. tostring(flag), 40)
		log(string.format("ROWDONE %s flag=%s acked=%s", row[1], tostring(flag), tostring(ok)))
		if SHOT[row[1]] then
			log("SHOT " .. row[1] .. "-" .. (if flag then "on" else "off"))
			task.wait(2.5)
		end
	end
end
ctl:FireAllClients("final")
waitAck("final", 10)
finish("complete")
