-- TEMPORARY v39h R447b real-hit client probe (Grok Bot, 2026-10-24 local). TEMP Studio build only.
-- Gated: Studio + preboot ReplicatedStorage.R447Enabled. Classifies contact balls built in workspace.ClientFx.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("R447Enabled") == true) then
	return
end
local ctl = RS:WaitForChild("R447Ctl_tmp", 120)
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
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local VfxBudget = require(script.Parent:WaitForChild("Vfx"):WaitForChild("VfxBudget"))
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
	task.wait(3)
end
local balls, rings, seen, unique = {}, 0, {}, 0
local function hex(c)
	return string.format(
		"%02x%02x%02x",
		math.floor(c.R * 255 + 0.5),
		math.floor(c.G * 255 + 0.5),
		math.floor(c.B * 255 + 0.5)
	)
end
local function watch(folder)
	folder.ChildAdded:Connect(function(p)
		if not p:IsA("Part") then
			return
		end
		if p.Shape == Enum.PartType.Cylinder then
			rings += 1
			return
		end
		if p.Shape ~= Enum.PartType.Ball then
			return
		end
		if not seen[p] then
			seen[p] = true
			unique += 1
		end
		local rec = {
			mat = p.Material.Name,
			s0 = math.floor(p.Size.X * 100 + 0.5) / 100,
			tr0 = math.floor(p.Transparency * 100 + 0.5) / 100,
			col = hex(p.Color),
			t = os.clock(),
		}
		table.insert(balls, rec)
		task.delay(0.12, function()
			rec.s1 = math.floor(p.Size.X * 100 + 0.5) / 100
			rec.grew = rec.s1 > rec.s0 + 0.01
		end)
		task.delay(0.35, function()
			rec.goneBy035 = p.Parent == nil
		end)
	end)
end
task.spawn(function()
	watch(workspace:WaitForChild("ClientFx", 600))
end)
local claimsHeld = 0
local function exhaust()
	claimsHeld = 0
	for _ = 1, 400 do
		if not VfxBudget.claim(4.2) then
			break
		end
		claimsHeld += 1
	end
end
local current = "none"
local cleanSlate = {}
ctl.OnClientEvent:Connect(function(cmd, v)
	if cmd == "variant" then
		current = v.name
		Config.Feel.ContactFeedback.Enabled = v.flag == true
		player:SetAttribute("FlashingLights", if v.flashing == false then false else true)
		player:SetAttribute("R447TempForceReducedMotion", v.reducedMotion == true)
		VfxBudget.setReducedEffects(v.reducedEffects == true)
		if v.exhaust then
			exhaust()
		end
		task.wait(0.2)
		cleanSlate[v.name] = {
			mode = VfxBudget.worldFlashMode(),
			reducedMotion = VfxBudget.reducedMotion(),
			flag = Config.Feel.ContactFeedback.Enabled,
			claimsHeld = if v.exhaust then claimsHeld else 0,
		}
		if not string.find(v.name, "C6-step", 1, true) then
			balls, rings, seen, unique = {}, 0, {}, 0
		end
		ctl:FireServer("ack", "v:" .. v.name)
	elseif cmd == "unexhaust" then
		-- exhaust claims last 4.2 s; the server waits them out before the next variant
	elseif cmd == "m1chain" then
		local target = v
		task.spawn(function()
			for _ = 1, 4 do
				local c = player.Character
				local hrp = c and c:FindFirstChild("HumanoidRootPart")
				local tp = target and target:FindFirstChild("HumanoidRootPart")
				if hrp and tp then
					workspace.CurrentCamera.CFrame = CFrame.lookAt(hrp.Position + Vector3.new(0, 2, 0), tp.Position)
				end
				if dev then
					dev:Fire("M1")
				end
				task.wait(0.45)
			end
		end)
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
	elseif cmd == "report" then
		task.wait(0.5)
		local live = 0
		local fx = workspace:FindFirstChild("ClientFx")
		if fx then
			for _, p in fx:GetChildren() do
				if p:IsA("Part") and p.Shape == Enum.PartType.Ball then
					live += 1
				end
			end
		end
		local settings = {}
		for k, s in cleanSlate do
			if k == v or string.find(k, "C6-step", 1, true) and v == "C6-toggle" then
				settings[k] = s
			end
		end
		local out = {
			case = v,
			role = if player.Name == (function()
				local l = Players:GetPlayers()
				table.sort(l, function(a, b)
					return a.Name < b.Name
				end)
				return l[1] and l[1].Name
			end)() then "attacker" else "victim",
			balls = balls,
			ballCount = #balls,
			uniqueBallParts = unique,
			rings = rings,
			liveBallsAfterSettle = live,
			settings = settings,
			fps = math.floor(1 / math.max(RunService.RenderStepped:Wait(), 1e-3)),
			clientErrors = errCount,
			clientErrorSamples = errs,
		}
		local s = Http:JSONEncode(out)
		local n = math.ceil(#s / 800)
		for i = 1, n do
			log(string.format("RESULT %s %d/%d %s", v, i, n, string.sub(s, (i - 1) * 800 + 1, i * 800)))
		end
		ctl:FireServer("ack", "r:" .. v)
	end
end)
ready()
ctl:FireServer("ready")
