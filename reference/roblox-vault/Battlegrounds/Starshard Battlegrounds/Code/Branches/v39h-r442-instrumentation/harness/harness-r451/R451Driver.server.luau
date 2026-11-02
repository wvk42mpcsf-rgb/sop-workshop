-- TEMPORARY v39h R451 two-client victim-reaction coordinator (Grok Bot, 2026-10-24 local). TEMP Studio build only.
-- Gated: Studio + preboot ReplicatedStorage.R451Enabled. Places fighters and sends row commands; no gameplay rule changes.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("R451Enabled") == true) then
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
ctl.Name = "R451Ctl_tmp"
ctl.Parent = RS
local readyP, acks = {}, {}
local dev = SS:WaitForChild("StarshardDev", 10)
local HeroService = require(SSS:WaitForChild("Server"):WaitForChild("Services"):WaitForChild("HeroService"))
local P1, P2 -- P1 = client-A attacker, P2 = client-B victim
local base, look = Vector3.new(0, 5, 0), Vector3.new(0, 0, -1)
local function place(mode)
	pcall(function()
		-- victim B stands at base facing look; attacker A stands relative to B and faces B
		dev.PlaceFighter:Invoke(P2, CFrame.lookAt(base, base + look))
		local right = look:Cross(Vector3.yAxis).Unit
		local pa
		if mode == "right" then
			pa = base + right * 3.5
		elseif mode == "left" then
			pa = base - right * 3.5
		elseif mode == "far" then
			pa = base + look * 8
		else
			pa = base + look * 3.5
		end
		dev.PlaceFighter:Invoke(P1, CFrame.lookAt(pa, Vector3.new(base.X, pa.Y, base.Z)))
	end)
end
ctl.OnServerEvent:Connect(function(plr, cmd, data)
	if cmd == "ready" then
		readyP[plr] = true
		log("ready " .. (if plr == P1 then "client-A" elseif plr == P2 then "client-B" else "?"))
	elseif cmd == "ack" then
		acks[plr.Name .. ":" .. tostring(data)] = true
	elseif cmd == "place" and plr == P1 then
		place(data)
	elseif cmd == "respawnB" and P2 then
		log("respawn client-B (HeroService.spawn)")
		task.spawn(function()
			local ok = HeroService.spawn(P2)
			log("respawn client-B ok=" .. tostring(ok))
			task.wait(0.8)
			place("front")
		end)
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
local rb = P2.Character and P2.Character:FindFirstChild("HumanoidRootPart")
base = rb and rb.Position or base
look = rb and rb.CFrame.LookVector or look
place("front")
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
-- { name, placement, observer window, swap-to hero (attacker) }
local ROWS = {
	{ "V1V2-Shield", "right", 8 },
	{ "swap", "far", 20, "Stone" },
	{ "V1V2-Stone", "right", 8 },
	{ "swap", "far", 20, "Prism" },
	{ "V1V2-Prism", "right", 8 },
	{ "swap", "far", 20, "Ember" },
	{ "V1V2-Ember", "right", 8 },
	{ "V2-heavy", "far", 14 },
	{ "V3-block", "front", 6 },
	{ "V4-own", "front", 6 },
	{ "V5-rm-before", "right", 6 },
	{ "V5-rm-mid", "right", 6 },
	{ "V5-rm-mid-heavy", "far", 14 },
	{ "V5-shake", "right", 6 },
	{ "V8-repeat", "front", 8 },
	{ "V7-recovery", "front", 12 },
	{ "V6-motors", "right", 6 },
	{ "V6-respawn", "right", 10 },
}
local SHOT = { ["V1V2-Ember"] = true, ["V2-heavy"] = true, ["V7-recovery"] = true }
for _, row in ROWS do
	local flags = if row[1] == "swap" then { false } else { false, true } -- per row: OFF then ON
	for _, flag in flags do
		place(row[2])
		task.wait(1.2)
		ctl:FireAllClients("row", { name = row[1], flag = flag, window = row[3], hero = row[4] })
		local tag = row[1] .. (row[4] or "") .. ":" .. tostring(flag)
		local ok = waitAck(tag, 45)
		log(string.format("ROWDONE %s flag=%s acked=%s", row[1] .. (row[4] or ""), tostring(flag), tostring(ok)))
		if SHOT[row[1]] then
			log("SHOT " .. row[1] .. "-" .. (if flag then "on" else "off"))
			task.wait(2.5)
		end
	end
end
ctl:FireAllClients("final")
waitAck("final", 10)
finish("complete")
