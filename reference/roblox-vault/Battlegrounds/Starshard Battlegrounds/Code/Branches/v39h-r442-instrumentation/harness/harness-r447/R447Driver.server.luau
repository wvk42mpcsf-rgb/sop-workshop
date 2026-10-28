-- TEMPORARY v39h R447 two-client contact-ball coordinator (Grok Bot, 2026-10-24 local). TEMP Studio build only.
-- Gated: Studio + preboot ReplicatedStorage.R447Enabled. Fires presentation-only HitFx (server Net, no damage) and
-- one real-M1 attempt per pass; never changes gameplay rules.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SS = game:GetService("ServerStorage")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("R447Enabled") == true) then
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
		if #errs < 20 then
			table.insert(errs, string.sub(msg, 1, 220))
		end
	end
end)
local Net = require(script.Parent.Net)
local ctl = Instance.new("RemoteEvent")
ctl.Name = "R447Ctl_tmp"
ctl.Parent = RS
local readyP, acks = {}, {}
ctl.OnServerEvent:Connect(function(plr, cmd, data)
	if cmd == "ready" then
		readyP[plr] = true
		log("ready " .. plr.Name)
	elseif cmd == "ack" then
		acks[plr.Name .. ":" .. tostring(data)] = true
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
local P1, P2 = list[1], list[2]
if not (P1 and P2) then
	finish("not-two-players")
	return
end
local dev = SS:WaitForChild("StarshardDev", 10)
local ra = P1.Character and P1.Character:FindFirstChild("HumanoidRootPart")
local base = ra and ra.Position or Vector3.new(0, 5, 0)
local look = ra and ra.CFrame.LookVector or Vector3.new(0, 0, -1)
pcall(function()
	dev.PlaceFighter:Invoke(P1, CFrame.lookAt(base, base + look))
	local pb = base + look * 4.5
	dev.PlaceFighter:Invoke(P2, CFrame.lookAt(pb, base))
end)
task.wait(1.5)
local function waitAck(tag, timeout)
	local t0 = os.clock()
	while os.clock() - t0 < (timeout or 20) do
		if acks[P1.Name .. ":" .. tag] and acks[P2.Name .. ":" .. tag] then
			return true
		end
		task.wait(0.1)
	end
	return false
end
local function hitAt(kind, damage)
	local vb = P2.Character
	local pa = P1.Character and P1.Character:GetPivot().Position or base
	local pb = vb and vb:GetPivot().Position or base
	Net.HitFx.FireAll({
		Victim = vb,
		Attacker = nil,
		Weight = if damage >= 8 then "Heavy" else "Light",
		Position = pa:Lerp(pb, 0.5) + Vector3.new(0, 1.5, 0),
		Kind = kind,
		Damage = damage,
		Combo = 0,
		Move = nil,
		Hit = 1,
		Finisher = nil,
		NoKnock = nil,
	})
end
local VARIANTS = {
	{ name = "C1-off", flag = false },
	{ name = "C1-off-denied", flag = false, exhaust = true },
	{ name = "C2-on-allowed", flag = true },
	{ name = "C3-on-flashing-off", flag = true, flashing = false },
	{ name = "C4-on-reduced-motion", flag = true, reducedMotion = true },
	{ name = "C5-on-reduced-effects", flag = true, reducedEffects = true },
	{ name = "C5-on-budget-exhausted", flag = true, exhaust = true },
}
local SHOTS = {
	["C1-off"] = true,
	["C2-on-allowed"] = true,
	["C3-on-flashing-off"] = true,
	["C4-on-reduced-motion"] = true,
	["C5-on-reduced-effects"] = true,
}
for _, v in VARIANTS do
	log("VARIANT " .. v.name)
	ctl:FireAllClients("variant", v)
	if not waitAck("v:" .. v.name) then
		log("variant ack timeout " .. v.name)
	end
	for _ = 1, 3 do
		hitAt(0, 5)
		task.wait(0.6)
		hitAt(0, 10)
		task.wait(0.6)
	end
	if SHOTS[v.name] then
		ctl:FireAllClients("unexhaust")
		log("SHOT " .. v.name)
		local t0 = os.clock()
		while os.clock() - t0 < 4 do
			hitAt(0, 10)
			task.wait(0.15)
		end
		task.wait(0.6)
	end
	ctl:FireAllClients("report", v.name)
	waitAck("r:" .. v.name)
	if v.exhaust then
		task.wait(1.5) -- let the 4.2 s exhaust claims expire before the next variant
	end
end
-- C6: live toggles between contacts (flash -> steady -> none -> flag OFF), one hit each.
log("VARIANT C6-toggle")
local steps = {
	{ flag = true },
	{ flag = true, flashing = false },
	{ flag = true, reducedEffects = true },
	{ flag = false },
	{ flag = true, reducedMotion = true },
	{ flag = true },
}
for i, s in steps do
	s.name = "C6-step" .. i
	ctl:FireAllClients("variant", s)
	waitAck("v:" .. s.name)
	hitAt(0, 10)
	task.wait(0.5)
end
task.wait(0.5)
ctl:FireAllClients("report", "C6-toggle")
waitAck("r:C6-toggle")
-- C7: kinds and weights with ON allowed.
local c7 = { name = "C7-kinds", flag = true }
ctl:FireAllClients("variant", c7)
waitAck("v:C7-kinds")
for _ = 1, 3 do
	for _, k in { { 0, 5 }, { 0, 10 }, { 1, 5 }, { 2, 5 }, { 3, 5 }, { 5, 0 } } do
		hitAt(k[1], k[2])
		task.wait(0.4)
	end
end
task.wait(0.6)
ctl:FireAllClients("report", "C7-kinds")
waitAck("r:C7-kinds")
-- C8 partial: crowded burst, 60 hits at 0.05 s, ON allowed; pool/leak check after settle.
local c8 = { name = "C8-burst", flag = true }
ctl:FireAllClients("variant", c8)
waitAck("v:C8-burst")
for _ = 1, 60 do
	hitAt(0, 10)
	task.wait(0.05)
end
task.wait(1.2)
ctl:FireAllClients("report", "C8-burst")
waitAck("r:C8-burst")
-- Real contact attempt: P1 M1 chain at P2 with the flag OFF then ON.
for _, f in { false, true } do
	local name = "REAL-m1-" .. (if f then "on" else "off")
	ctl:FireAllClients("variant", { name = name, flag = f })
	waitAck("v:" .. name)
	local h0 = P2.Character and P2.Character:FindFirstChildOfClass("Humanoid")
	local hp0 = h0 and h0.Health
	ctl:FireClient(P1, "m1chain", P2.Character)
	task.wait(4)
	local hp1 = h0 and h0.Health
	log(string.format("REAL %s victimHealthBefore=%s after=%s", name, tostring(hp0), tostring(hp1)))
	ctl:FireAllClients("report", name)
	waitAck("r:" .. name)
end
finish("complete")
