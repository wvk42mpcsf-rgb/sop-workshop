-- TEMPORARY v39h R457 real-Animator replay coordinator (Grok Bot, 2026-10-24 local). TEMP Studio build only.
-- Gated: Studio + preboot ReplicatedStorage.R457Enabled. One real M1 per trial via the ordinary dev input path;
-- never changes gameplay rules. HitStopResume is fixed per place (fresh session per flag).
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SS = game:GetService("ServerStorage")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("R457Enabled") == true) then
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
ctl.Name = "R457Ctl_tmp"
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
task.delay(600, function()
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
-- R447b: real hits only. Each attempt re-places P1 facing P2 at 4.5 studs, waits for readiness, then ONE M1.
-- Server contact id = ordinal of P2 Humanoid.HealthChanged decreases. Readiness timeout = BLOCKED.
local hits, hitLog = 0, {}
local hookedHum = nil
local function hook()
	local h = P2.Character and P2.Character:FindFirstChildOfClass("Humanoid")
	if h and h ~= hookedHum then
		hookedHum = h
		local last = h.Health
		h.HealthChanged:Connect(function(v)
			if v < last then
				hits += 1
				table.insert(hitLog, { id = hits, dmg = math.floor((last - v) * 10 + 0.5) / 10, t = os.clock() })
			end
			last = v
		end)
	end
	return h
end
local function readyFor()
	local t0 = os.clock()
	while os.clock() - t0 < 10 do
		local ha = P1.Character and P1.Character:FindFirstChildOfClass("Humanoid")
		local hb = hook()
		local ra2 = P1.Character and P1.Character:FindFirstChild("HumanoidRootPart")
		local rb = P2.Character and P2.Character:FindFirstChild("HumanoidRootPart")
		if ha and hb and ra2 and rb and ha.Health > 0 and hb.Health > 20 then
			local b0 = ra2.Position
			local lk = ra2.CFrame.LookVector
			pcall(function()
				dev.PlaceFighter:Invoke(P1, CFrame.lookAt(b0, b0 + lk))
				local pb = b0 + lk * 4.5
				dev.PlaceFighter:Invoke(P2, CFrame.lookAt(pb, b0))
			end)
			task.wait(2.5)
			return true, hb
		end
		if hb and hb.Health <= 20 then
			hb.Health = hb.MaxHealth -- TEMP harness heal so the target stays a ready living target
			task.wait(0.5)
		end
		task.wait(0.25)
	end
	return false, nil
end
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local FLAG = Config.Feel.HitStopResume.Enabled
log("FLAG HitStopResume=" .. tostring(FLAG))
local summary = {}
local plan = {
	{ "H1-natural-1", "natural", true }, { "H1-natural-2", "natural", true }, { "H1-natural-3", "natural", true },
	{ "H2-owned_zero-1", "owned_zero", true }, { "H2-owned_zero-2", "owned_zero", true }, { "H2-owned_zero-3", "owned_zero", true },
	{ "H12-miss-1", "natural", false },
}
for _, row in plan do
	local name, mode, contact = row[1], row[2], row[3]
	local okR, hb = readyFor()
	if not okR then
		log("TRIAL " .. name .. " BLOCKED readiness timeout")
		table.insert(summary, name .. ":BLOCKED")
	else
		if not contact then
			local ra2 = P1.Character.HumanoidRootPart
			pcall(function()
				dev.PlaceFighter:Invoke(P2, CFrame.lookAt(ra2.Position + ra2.CFrame.LookVector * 25, ra2.Position))
			end)
			task.wait(1.5)
		end
		ctl:FireAllClients("arm", { row = name, mode = mode, attacker = P1.Name })
		waitAck("a:" .. name, 5)
		local hp0, h0 = hb.Health, hits
		ctl:FireClient(P1, "m1one", P2.Character)
		task.wait(1.5)
		ctl:FireAllClients("finish", name)
		waitAck("f:" .. name, 10)
		local ids = {}
		for _, r in hitLog do
			if r.id > h0 then
				table.insert(ids, string.format("hit#%d(-%s)", r.id, tostring(r.dmg)))
			end
		end
		log(string.format("TRIAL %s flag=%s mode=%s contactExpected=%s hp0=%s hp1=%s serverHits=%d ids=%s", name, tostring(FLAG), mode, tostring(contact), tostring(hp0), tostring(hb.Health), hits - h0, table.concat(ids, ",")))
		table.insert(summary, string.format("%s:%d", name, hits - h0))
		if name == "H2-owned_zero-1" then
			log("SHOT H2-" .. (if FLAG then "on" else "off"))
			task.wait(0.8)
		end
	end
	task.wait(1.0)
end
log("SUMMARY " .. table.concat(summary, " "))
finish("complete")
