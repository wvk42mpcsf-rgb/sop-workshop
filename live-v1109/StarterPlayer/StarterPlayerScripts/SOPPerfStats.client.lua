-- SOPPerfStats (assistant, overnight release lane, Nov 4 2026): a TEST-ONLY performance readout for the lag pass.
-- Only the game's creator and the test alt can turn it on (chat "/perf" or F7); nobody else ever sees or runs it.
-- Shows client FPS (avg + worst over 3 s), what is in the Workspace right now (parts, mesh parts, enabled particle
-- emitters / beams / trails / lights, humanoids) and the client's memory. Reads only; changes nothing.
-- ROLLBACK: delete StarterPlayer.StarterPlayerScripts.SOPPerfStats.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local ALLOW = { test-alt = true }
local function allowed()
	if ALLOW[player.Name] then return true end
	local ok, yes = pcall(function() return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId end)
	return ok and yes
end
if not allowed() then return end
local pg = player:WaitForChild("PlayerGui")
local gui, lbl, conn, loopOn = nil, nil, nil, false
local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "SOPPerfStats"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 999
	gui.IgnoreGuiInset = true
	lbl = Instance.new("TextLabel")
	lbl.BackgroundColor3 = Color3.new(0, 0, 0)
	lbl.BackgroundTransparency = 0.25
	lbl.TextColor3 = Color3.new(1, 1, 0.4)
	lbl.Font = Enum.Font.Code
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextYAlignment = Enum.TextYAlignment.Top
	lbl.Position = UDim2.new(0.5, -280, 0, 96)
	lbl.Size = UDim2.fromOffset(560, 140)
	lbl.Text = "perf: measuring..."
	lbl.Parent = gui
	gui.Parent = pg
end
local function count()
	local c = { parts = 0, mesh = 0, emit = 0, beams = 0, trails = 0, lights = 0, hum = 0, rate = 0 }
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			c.parts += 1
			if d:IsA("MeshPart") then c.mesh += 1 end
		elseif d:IsA("ParticleEmitter") then if d.Enabled then c.emit += 1 c.rate += d.Rate end
		elseif d:IsA("Beam") then if d.Enabled then c.beams += 1 end
		elseif d:IsA("Trail") then if d.Enabled then c.trails += 1 end
		elseif d:IsA("Light") then if d.Enabled then c.lights += 1 end
		elseif d:IsA("Humanoid") then c.hum += 1 end
	end
	return c
end
local function start()
	if loopOn then return end
	loopOn = true
	if not gui then build() end
	gui.Enabled = true
	local frames, worst, t0 = 0, 0, os.clock()
	conn = RunService.RenderStepped:Connect(function(dt)
		frames += 1
		if dt > worst then worst = dt end
	end)
	task.spawn(function()
		while loopOn do
			task.wait(3)
			if not loopOn then break end
			local el = os.clock() - t0
			local fps = frames / math.max(el, 0.001)
			local minfps = worst > 0 and 1 / worst or 0
			frames, worst, t0 = 0, 0, os.clock()
			local c = count()
			local mem = 0
			pcall(function() mem = game:GetService("Stats"):GetTotalMemoryUsageMb() end)
			local q = 0
			pcall(function() q = UserSettings().GameSettings.SavedQualityLevel.Value end)
			local S = game:GetService("Stats")
			local function g(f) local ok, v = pcall(f) return ok and tonumber(v) or -1 end
			local cpu = g(function() return S.RenderCPUFrameTime end)
			local gpu = g(function() return S.RenderGPUFrameTime end)
			local hb = g(function() return S.HeartbeatTimeMs end)
			local ph = g(function() return S.PhysicsStepTimeMs end)
			local ping = g(function() return player:GetNetworkPing() * 1000 end)
			local rx = g(function() return S.DataReceiveKbps end)
			local function tag(t) return g(function() return S:GetMemoryUsageMbForTag(t) end) end
			local mScript, mTex, mMesh, mAnim, mSnd = tag(Enum.DeveloperMemoryTag.Script), tag(Enum.DeveloperMemoryTag.GraphicsTexture),
				tag(Enum.DeveloperMemoryTag.GraphicsMeshParts), tag(Enum.DeveloperMemoryTag.Animation), tag(Enum.DeveloperMemoryTag.Sounds)
			local luaKB = g(function() return gcinfo() end)
			local nW = #Workspace:GetDescendants()
			local pgui = player:FindFirstChildOfClass("PlayerGui")
			local nPG = pgui and #pgui:GetDescendants() or -1
			local top = {}
			if pgui then
				for _, sg in ipairs(pgui:GetChildren()) do table.insert(top, { sg.Name, #sg:GetDescendants() }) end
				table.sort(top, function(a, b) return a[2] > b[2] end)
			end
			local topS = ""
			for i = 1, math.min(6, #top) do topS ..= string.format("%s %d  ", top[i][1], top[i][2]) end
			local extra = string.format("\nhb %.1f phys %.1f ms  ping %.0f  rx %.0f KB/s\nlua %.1f MB  inst ws %d gui %d  mem script %.0f tex %.0f",
				hb, ph, ping, rx, luaKB / 1024, nW, nPG, mScript, mTex) .. "\n" .. topS
			lbl.Text = string.format("FPS %.0f  worst %.0f   gfx %s   mem %d MB\nparts %d  mesh %d  humanoids %d\nemitters %d (rate %.0f/s)  beams %d  trails %d  lights %d   InRound %s",
				fps, minfps, tostring(q), mem, c.parts, c.mesh, c.hum, c.emit, c.rate, c.beams, c.trails, c.lights, tostring(player:GetAttribute("InRound") == true)) .. extra
		end
	end)
end
local function stop()
	loopOn = false
	if conn then conn:Disconnect() conn = nil end
	if gui then gui.Enabled = false end
end
local function toggle() if loopOn then stop() else start() end end
UIS.InputBegan:Connect(function(input, gp)
	if input.KeyCode == Enum.KeyCode.F7 then toggle() end
end)
local lastTextToggle = 0
local function onText(t)
	t = string.lower(tostring(t or ""))
	-- SendingMessage and Chatted can both fire for one message: debounce so /perf doesn't toggle twice
	if t == "/perf" and os.clock() - lastTextToggle > 1 then lastTextToggle = os.clock() toggle() end
end
pcall(function()
	local TCS = game:GetService("TextChatService")
	TCS.SendingMessage:Connect(function(m) onText(m.Text) end)
end)
pcall(function() player.Chatted:Connect(onText) end)
