-- SOPPerfLog (assistant, Nov 11 2026, lag pass LAG_NOV11): TEST-ONLY measurement logger. Runs ONLY for the game's creator and
-- the test alt, and only while ReplicatedStorage.PerfProbeLog is true. Every 5 s it prints one "SOPPERF" line to the client
-- log (frame times, memory by tag, engine counts, what is in the Workspace, the server's numbers from SOPPerfProbeSrv).
-- Reads only; changes nothing for anyone. ROLLBACK: PerfProbeLog = false, or delete this script + SOPPerfProbeSrv.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local S = game:GetService("Stats")
local player = Players.LocalPlayer
local ALLOW = { test-alt = true }
local function allowed()
	if ALLOW[player.Name] then return true end
	local ok, yes = pcall(function() return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId end)
	return ok and yes
end
if not allowed() then return end
local sw = RS:WaitForChild("PerfProbeLog", 20)
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end
local dts, n = table.create(1024), 0
RunService.RenderStepped:Connect(function(dt) n += 1 dts[n] = dt end)
local function g(f) local ok, v = pcall(f) return ok and tonumber(v) or -1 end
local function tag(name) return g(function() return S:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag[name]) end) end
local TAGS = { "Instances", "LuaHeap", "Script", "PhysicsCollision", "PhysicsParts", "GraphicsSolidModels", "GraphicsMeshParts",
	"GraphicsParticles", "GraphicsParts", "GraphicsSpatialHash", "GraphicsTerrain", "GraphicsTexture", "GraphicsTextureCharacter",
	"Sounds", "TerrainVoxels", "Gui", "Animation", "Internal", "Signals" }

-- ===== BENCH (tester only, RS.PerfProbeAblate): from t=120 s the tester's camera is held still just behind and above a pillar looking
-- across the arena (the view in the owner's phone screenshot), and each cost is switched OFF/ON in turns (6 pairs of 3.5 s
-- windows, the first second of each window thrown away) so slow changes in the box's load cancel out. Every toggle is LOCAL
-- to the tester's client and is restored. One "SOPBENCH" line per toggle: median frame ms with it ON (normal) and OFF.
local AB = "none"
local Lighting = game:GetService("Lighting")
local function setMany(list, prop, v) local undo = {} for _, o in ipairs(list) do local ok, cur = pcall(function() return o[prop] end) if ok and cur ~= v then pcall(function() o[prop] = v end) table.insert(undo, { o, cur }) end end return function() for _, u in ipairs(undo) do pcall(function() u[1][prop] = u[2] end) end end end
local function wsOf(pred) local t = {} for _, d in ipairs(Workspace:GetDescendants()) do if pred(d) then table.insert(t, d) end end return t end
local CX, CZ = 200, 0
local function ringFill(inner, far, mat)
	local slabs = { { -far, far, inner, far }, { -far, far, -far, -inner }, { inner, far, -inner, inner }, { -far, -inner, -inner, inner } }
	for _, s in ipairs(slabs) do
		local w, d = s[2] - s[1], s[4] - s[3] local nx, nz = math.ceil(w / 512), math.ceil(d / 512) local tw, td = w / nx, d / nz
		for i = 0, nx - 1 do for j = 0, nz - 1 do
			Workspace.Terrain:FillBlock(CFrame.new(CX + s[1] + tw * (i + 0.5), -20, CZ + s[3] + td * (j + 0.5)), Vector3.new(tw, 40, td), mat)
		end end
	end
end
local function farTog(inner) return function() local far = tonumber(Workspace:GetAttribute("SOPSeaFarHalf")) or 0 if far <= inner then return function() end end ringFill(inner, far, Enum.Material.Air) return function() ringFill(inner, far, Enum.Material.Water) end end end
local TOGGLES = {
	{ "farsea700", farTog(700) },
	{ "farsea1300", farTog(1300) },
	{ "shadows", function() return setMany({ Lighting }, "GlobalShadows", false) end },
	{ "post", function() return setMany(Lighting:GetChildren(), "Enabled", false) end },
	{ "atmo", function() local a = Lighting:FindFirstChildOfClass("Atmosphere") if not a then return function() end end local d = a.Density a.Density = 0 return function() a.Density = d end end },
	{ "lights", function() return setMany(wsOf(function(d) return d:IsA("Light") end), "Enabled", false) end },
	{ "particles", function() return setMany(wsOf(function(d) return d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") end), "Enabled", false) end },
	{ "waves", function() local T = Workspace.Terrain local a, b = T.WaterWaveSize, T.WaterReflectance T.WaterWaveSize = 0 T.WaterReflectance = 0 return function() T.WaterWaveSize = a T.WaterReflectance = b end end },
	{ "chars", function()
		local list = {}
		for _, m in ipairs(Workspace:GetDescendants()) do if m:IsA("Humanoid") and m.Parent ~= player.Character then for _, p in ipairs(m.Parent:GetDescendants()) do if p:IsA("BasePart") or p:IsA("Decal") then table.insert(list, p) end end end end
		return setMany(list, "LocalTransparencyModifier", 1) end },
	{ "horizon", function() local f = Workspace:FindFirstChild("SOPArenaHorizonNov10b", true) local l = {} if f then for _, p in ipairs(f:GetDescendants()) do if p:IsA("BasePart") then table.insert(l, p) end end end return setMany(l, "LocalTransparencyModifier", 1) end },
	{ "gui", function() local pg = player:FindFirstChildOfClass("PlayerGui") local l = {} if pg then for _, s in ipairs(pg:GetChildren()) do if s:IsA("LayerCollector") then table.insert(l, s) end end end return setMany(l, "Enabled", false) end },
}

-- Nov 11 sub-bench: which GUI costs? closed panels (no visible top-level frame) vs the visible HUD; bots alone
local function guiSplit(wantHidden)
	local pg = player:FindFirstChildOfClass("PlayerGui") local l = {}
	if pg then for _, s in ipairs(pg:GetChildren()) do if s:IsA("LayerCollector") and s.Enabled then
		local vis = false
		for _, ch in ipairs(s:GetChildren()) do if ch:IsA("GuiObject") and ch.Visible then vis = true break end end
		if (not vis) == wantHidden then table.insert(l, s) end
	end end end
	return setMany(l, "Enabled", false)
end
table.insert(TOGGLES, 1, { "guihidden", function() return guiSplit(true) end })
table.insert(TOGGLES, 2, { "guihud", function() return guiSplit(false) end })
table.insert(TOGGLES, 3, { "gui2", TOGGLES[#TOGGLES][2] })
table.insert(TOGGLES, 4, { "bots", function() local b = Workspace:FindFirstChild("Bots") local l = {} if b then for _, p in ipairs(b:GetDescendants()) do if p:IsA("BasePart") then table.insert(l, p) end end end return setMany(l, "LocalTransparencyModifier", 1) end })
for i = #TOGGLES, 5, -1 do table.remove(TOGGLES, i) end -- only these four this run
local benchDts, benchOn = {}, false
RunService.RenderStepped:Connect(function(dt) if benchOn then table.insert(benchDts, dt) end end)
local function window(sec)
	task.wait(1) benchDts = {} benchOn = true task.wait(sec - 1) benchOn = false
	local a = benchDts table.sort(a) if #a == 0 then return 0 end return a[math.ceil(#a / 2)] * 1000
end
local abSw = RS:FindFirstChild("PerfProbeAblate")
if abSw and abSw.Value then
	task.delay(120, function()
		local cam = Workspace.CurrentCamera
		local CF = CFrame.lookAt(Vector3.new(395, 158, 5), Vector3.new(0, 110, -40))
		RunService:BindToRenderStep("SOPPerfBenchCam", Enum.RenderPriority.Last.Value, function() cam.CameraType = Enum.CameraType.Scriptable cam.CFrame = CF end)
		task.wait(3)
		for _, tg in ipairs(TOGGLES) do
			local onT, offT = {}, {}
			for cyc = 1, 6 do
				AB = tg[1] .. ":on" table.insert(onT, window(3.5))
				local ok, undo = pcall(tg[2])
				AB = tg[1] .. ":off" table.insert(offT, ok and window(3.5) or -1)
				if ok and undo then pcall(undo) end
			end
			local function med(t) local c = table.clone(t) table.sort(c) return (c[3] + c[4]) / 2 end
			local mOn, mOff = med(onT), med(offT)
			local mem = 0 pcall(function() mem = S:GetTotalMemoryUsageMb() end)
			print(string.format("SOPBENCH %s on=%.1fms off=%.1fms saves=%.1f%% q=%s mem=%.0f on[%s] off[%s]", tg[1], mOn, mOff, mOn > 0 and (mOn - mOff) / mOn * 100 or 0,
				tostring(g(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)), mem,
				table.concat((function() local s = {} for i, v in ipairs(onT) do s[i] = string.format("%.0f", v) end return s end)(), ","),
				table.concat((function() local s = {} for i, v in ipairs(offT) do s[i] = string.format("%.0f", v) end return s end)(), ",")))
		end
		RunService:UnbindFromRenderStep("SOPPerfBenchCam")
		cam.CameraType = Enum.CameraType.Custom
		AB = "done"
	end)
end
task.delay(60, function()
	local t = {}
	for _, ch in ipairs(Workspace:GetChildren()) do table.insert(t, { ch.Name, #ch:GetDescendants() }) end
	table.sort(t, function(a, b) return a[2] > b[2] end)
	local s = {} for i = 1, math.min(14, #t) do s[i] = t[i][1] .. "=" .. t[i][2] end
	print("SOPWS " .. table.concat(s, " "))
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if pg then local u = {} for _, ch in ipairs(pg:GetChildren()) do table.insert(u, { ch.Name, #ch:GetDescendants() }) end table.sort(u, function(a, b) return a[2] > b[2] end)
		local s2 = {} for i = 1, math.min(10, #u) do s2[i] = u[i][1] .. "=" .. u[i][2] end print("SOPPG " .. table.concat(s2, " ")) end
end)


-- ===== BOT ASSETS per round (tester only): 12 s after each round starts, every clothes / mesh / texture id worn by the bots is
-- counted; "new" = ids this screen had not seen before this session (each one is a download + decode on the device).
local seenIds, roundN = {}, 0
local function botIds()
	local ids, nb = {}, 0
	local bots = Workspace:FindFirstChild("Bots")
	if not bots then return ids, 0 end
	for _, b in ipairs(bots:GetChildren()) do
		if b:IsA("Model") then nb += 1 end
		for _, d in ipairs(b:GetDescendants()) do
			local function add(v) if type(v) == "string" and v ~= "" then ids[v] = true end end
			if d:IsA("Shirt") then add(d.ShirtTemplate) elseif d:IsA("Pants") then add(d.PantsTemplate)
			elseif d:IsA("MeshPart") then add(d.MeshId) add(d.TextureID)
			elseif d:IsA("SpecialMesh") then add(d.MeshId) add(d.TextureId)
			elseif d:IsA("Decal") then add(d.Texture) end
		end
	end
	return ids, nb
end
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") ~= true then return end
	roundN += 1
	local myRound = roundN
	task.delay(12, function()
		local ids, nb = botIds()
		local total, new = 0, 0
		for id in pairs(ids) do total += 1 if not seenIds[id] then new += 1 seenIds[id] = true end end
		local mem = 0 pcall(function() mem = S:GetTotalMemoryUsageMb() end)
		print(string.format("SOPBOTS round=%d bots=%d ids=%d new=%d mem=%.0f lagfix=%s", myRound, nb, total, new, mem, tostring((RS:FindFirstChild("LagFixNov11") or {}).Value)))
	end)
end)

local t0, tick = os.clock(), 0
local wsLine = ""
local function wsCount()
	local c = { parts = 0, mesh = 0, emit = 0, rate = 0, beams = 0, trails = 0, lights = 0, snd = 0, hum = 0, bb = 0, sg = 0 }
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") then c.parts += 1 if d:IsA("MeshPart") then c.mesh += 1 end
		elseif d:IsA("ParticleEmitter") then if d.Enabled then c.emit += 1 c.rate += d.Rate end
		elseif d:IsA("Beam") then if d.Enabled then c.beams += 1 end
		elseif d:IsA("Trail") then if d.Enabled then c.trails += 1 end
		elseif d:IsA("Light") then if d.Enabled then c.lights += 1 end
		elseif d:IsA("Sound") then if d.IsPlaying then c.snd += 1 end
		elseif d:IsA("Humanoid") then c.hum += 1
		elseif d:IsA("BillboardGui") then c.bb += 1
		elseif d:IsA("SurfaceGui") then c.sg += 1 end
	end
	return string.format("ws parts=%d mesh=%d emit=%d rate=%.0f beams=%d trails=%d lights=%d snd=%d hum=%d bb=%d sg=%d", c.parts, c.mesh, c.emit, c.rate, c.beams, c.trails, c.lights, c.snd, c.hum, c.bb, c.sg)
end
task.spawn(function()
	while true do
		task.wait(5)
		tick += 1
		local k = n
		local arr = table.move(dts, 1, k, 1, table.create(k))
		n = 0
		table.sort(arr)
		local sum = 0 for i = 1, k do sum += arr[i] end
		local function pct(p) if k == 0 then return 0 end return arr[math.clamp(math.ceil(k * p), 1, k)] * 1000 end
		local fps = k > 0 and k / sum or 0
		if tick % 3 == 1 then wsLine = wsCount() end
		local q = g(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)
		local cam = Workspace.CurrentCamera
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local spec = cam and hum and cam.CameraSubject ~= hum
		local ph = (player:GetAttribute("InRound") == true) and "round" or (spec and "spec" or "lobby")
		local camPos = cam and cam.CFrame.Position or Vector3.zero
		print(string.format("SOPPERF ab=%s t=%.0f ph=%s q=%s fps=%.1f p50=%.1f p95=%.1f p99=%.1f max=%.1f n=%d mem=%.0f cpu=%.1f gpu=%.1f hb=%.2f phys=%.2f inst=%d prim=%d moving=%d contacts=%d rx=%.1f prx=%.1f ping=%.0f water=%s cam=%.0f,%.0f,%.0f | %s | %s | srv %s",
			AB, os.clock() - t0, ph, tostring(q), fps, pct(0.5), pct(0.95), pct(0.99), pct(1), k,
			g(function() return S:GetTotalMemoryUsageMb() end), g(function() return S.RenderCPUFrameTime end), g(function() return S.RenderGPUFrameTime end),
			g(function() return S.HeartbeatTimeMs end), g(function() return S.PhysicsStepTimeMs end), g(function() return S.InstanceCount end),
			g(function() return S.PrimitivesCount end), g(function() return S.MovingPrimitivesCount end), g(function() return S.ContactsCount end),
			g(function() return S.DataReceiveKbps end), g(function() return S.PhysicsReceiveKbps end), g(function() return player:GetNetworkPing() * 1000 end),
			tostring(Workspace:GetAttribute("SOPWaterPct")), camPos.X, camPos.Y, camPos.Z,
			"", wsLine, tostring(RS:GetAttribute("SOPPerfSrv"))))
	end
end)
