-- SOPPerfProbeSrv (assistant, Nov 11 2026, lag pass LAG_NOV11): TEST-ONLY server numbers for SOPPerfLog. Runs only while
-- ReplicatedStorage.PerfProbeLog is true AND the game's creator or the test alt is in the server; every 5 s it writes the
-- server's frame time, memory and counts into ReplicatedStorage attribute SOPPerfSrv (a short string). Reads only.
-- ROLLBACK: PerfProbeLog = false, or delete this script + SOPPerfLog.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local S = game:GetService("Stats")
local sw = RS:WaitForChild("PerfProbeLog", 20)
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end
local ALLOW = { test-alt = true }
local function isTester(p)
	if ALLOW[p.Name] then return true end
	local ok, yes = pcall(function() return game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId end)
	return ok and yes
end
local function testerHere() for _, p in ipairs(Players:GetPlayers()) do if isTester(p) then return true end end return false end
local dts, n = table.create(512), 0
local conn
local function g(f) local ok, v = pcall(f) return ok and tonumber(v) or -1 end
while true do
	task.wait(5)
	if testerHere() then
		if not conn then conn = RunService.Heartbeat:Connect(function(dt) n += 1 dts[n] = dt end) end
		local k = n local arr = table.move(dts, 1, k, 1, table.create(k)) n = 0
		table.sort(arr)
		local sum = 0 for i = 1, k do sum += arr[i] end
		local parts, emit, lights, snd, hum, scripts = 0, 0, 0, 0, 0, 0
		for _, d in ipairs(Workspace:GetDescendants()) do
			if d:IsA("BasePart") then parts += 1 elseif d:IsA("ParticleEmitter") then if d.Enabled then emit += 1 end
			elseif d:IsA("Light") then lights += 1 elseif d:IsA("Sound") then snd += 1 elseif d:IsA("Humanoid") then hum += 1 end
		end
		RS:SetAttribute("SOPPerfSrv", string.format("hz=%.1f p95=%.1f max=%.1f hb=%.2f phys=%.2f mem=%.0f inst=%d prim=%d moving=%d contacts=%d tx=%.1f ptx=%.1f lua=%.1f wsparts=%d emit=%d lights=%d snd=%d hum=%d",
			k > 0 and k / sum or 0, k > 0 and arr[math.clamp(math.ceil(k * 0.95), 1, k)] * 1000 or 0, k > 0 and arr[k] * 1000 or 0,
			g(function() return S.HeartbeatTimeMs end), g(function() return S.PhysicsStepTimeMs end), g(function() return S:GetTotalMemoryUsageMb() end),
			g(function() return S.InstanceCount end), g(function() return S.PrimitivesCount end), g(function() return S.MovingPrimitivesCount end),
			g(function() return S.ContactsCount end), g(function() return S.DataSendKbps end), g(function() return S.PhysicsSendKbps end),
			g(function() return S:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.LuaHeap) end), parts, emit, lights, snd, hum))
	elseif conn then conn:Disconnect() conn = nil n = 0 end
end
