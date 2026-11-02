-- TEMPORARY v44 R472 acceptance-kit client (Grok Bot, 2026-10-24 local). TEMP Studio builds only.
-- Gated: Studio + preboot ReplicatedStorage.V44Kit. Presses controls through the Studio dev input path, samples its
-- OWN character's physics while ragdolled, and for the R453 row only sends hand-built packets on the real Blink
-- reliable remote. Logs only.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("V44Kit") == true) then
	return
end
warn("LNCH C KIT-LOADED")
local ctl = RS:WaitForChild("V44Ctl_tmp", 120) :: RemoteEvent?
if not ctl then
	warn("LNCH C NO-CTL")
	return
end
ctl:FireServer("loaded", "client")
local player = Players.LocalPlayer
local role = "?"
local function log(s)
	warn("LNCH C[" .. role .. "] " .. s)
end
local errCount, errs = 0, {}
LogService.MessageOut:Connect(function(msg, kind)
	if string.find(msg, "LNCH ", 1, true) then
		return
	end
	if kind == Enum.MessageType.MessageError then
		errCount += 1
		if #errs < 8 then
			table.insert(errs, string.sub(msg, 1, 160))
		end
	end
end)
local gui = player:WaitForChild("PlayerGui")
local psc = player:WaitForChild("PlayerScripts")
local dev = psc:WaitForChild("StarshardDevInput", 60) :: BindableEvent
local devUi = psc:WaitForChild("StarshardDevUi", 30) :: BindableEvent
local reliable = RS:WaitForChild("BLINK_RELIABLE_REMOTE", 30) :: RemoteEvent

local function bytesOf(b: buffer): { number }
	local t = {}
	for i = 0, buffer.len(b) - 1 do
		t[i + 1] = buffer.readu8(b, i)
	end
	return t
end
local function packet(bytes: { number }): buffer
	local b = buffer.create(#bytes)
	for i, v in bytes do
		buffer.writeu8(b, i - 1, v)
	end
	return b
end
local function cat(...: { number }): { number }
	local out = {}
	for _, t in { ... } do
		table.move(t, 1, #t, #out + 1, out)
	end
	return out
end
-- A legal UseMove M1 message: id 0, Slot u8, Aim f32x3, Jump u8, RequestId u32 (+ Rig in the Instances array).
local function useMove(aim: Vector3): { number }
	local b = buffer.create(19)
	buffer.writeu8(b, 0, 0)
	buffer.writeu8(b, 1, 0)
	buffer.writef32(b, 2, aim.X)
	buffer.writef32(b, 6, aim.Y)
	buffer.writef32(b, 10, aim.Z)
	buffer.writeu8(b, 14, 0)
	buffer.writeu32(b, 15, 0)
	return bytesOf(b)
end

local function ready()
	local sel = gui:WaitForChild("StarshardSelect", 60) :: ScreenGui?
	for _ = 1, 80 do
		if sel and sel.Enabled then
			break
		end
		task.wait(0.25)
	end
	task.wait(1.5)
	devUi:Fire("Play")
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

local function send(label: string, bytes: { number }, after: { number }?)
	ctl:FireServer("pre", label)
	task.wait(0.25)
	reliable:FireServer(packet(bytes), { player.Character })
	task.wait(0.6)
	ctl:FireServer("probe", label)
	task.wait(0.2)
	if after then
		reliable:FireServer(packet(after), {})
	end
	task.wait(1.1) -- M1 recovery + action limiter spacing
end

local function atom()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local aim = if root then root.CFrame.LookVector else Vector3.new(0, 0, -1)
	local um = useMove(aim)
	-- SetBlock rows (v42 continuity): valid block-on then malformed tails; release after each.
	local blockOn, release = { 2, 1 }, { 2, 0 }
	send("SB valid-positive", blockOn, release)
	send("SB valid+truncDash3", cat(blockOn, { 3, 0, 0 }), release)
	send("SB valid+unknown255", cat(blockOn, { 255 }), release)
	send("SB recovery", blockOn, release)
	-- UseMove rows (captured legal move shape): valid, valid + every tail cut of a second UseMove, unknown tags.
	send("UM valid-positive", um)
	for k = 1, 18 do
		local tail = table.move(um, 1, k, 1, {})
		send("UM valid+cut" .. k, cat(um, tail))
	end
	send("UM valid+unknown255", cat(um, { 255 }))
	send("UM valid+unknown11", cat(um, { 11 }))
	send("UM recovery", um)
	-- Listener deliberately absent (TEMP probe detaches SetCameraFraming id 6 on the server, then reattaches).
	ctl:FireServer("detach", 6)
	task.wait(1)
	send("ABS valid-only", { 6, 0 })
	send("ABS valid+cut1", { 6, 0, 0 })
	send("ABS valid+unknown255", { 6, 0, 255 })
	send("ABS recovery", { 6, 0 })
	ctl:FireServer("reattach", 6)
	task.wait(1)
	ctl:FireServer("done", "atom")
end

local function move(name: string)
	if name == "M1x4" then
		for _ = 1, 4 do
			dev:Fire("M1")
			task.wait(0.42)
		end
	elseif name == "M1x1" then
		dev:Fire("M1")
	else
		dev:Fire(name)
	end
	task.wait(1)
	ctl:FireServer("done", "move:" .. role .. ":" .. name)
end

local STATES = {}
-- Own-character physics while ragdolled: Humanoid states seen, torso tilt, head drop, limb collision, recovery.
local function watchOwn(label: string, seconds: number)
	local m = player.Character
	local hum = m and m:FindFirstChildOfClass("Humanoid")
	local root = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	local torso = m and (m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso")) :: BasePart?
	local head = m and m:FindFirstChild("Head") :: BasePart?
	if not (m and hum and root and torso and head) then
		ctl:FireServer("watchres", label, "no-rig")
		return
	end
	local head0 = head.Position.Y - root.Position.Y
	local seen: { [string]: boolean } = {}
	local ragFrames, physFrames, maxTilt, maxHeadDrop, maxCollide, endT = 0, 0, 0, 0, 0, nil
	local rootY0 = root.Position.Y
	local minRootY = rootY0
	local s = os.clock()
	local wasRag = false
	while os.clock() - s < seconds do
		RunService.RenderStepped:Wait()
		if not m.Parent then
			break
		end
		local st = hum:GetState()
		local rag = m:GetAttribute("Ragdolled") == true
		if rag then
			wasRag = true
			ragFrames += 1
			seen[st.Name] = true
			if st == Enum.HumanoidStateType.Physics then
				physFrames += 1
			end
			local tilt = math.deg(math.acos(math.clamp(torso.CFrame.UpVector:Dot(Vector3.yAxis), -1, 1)))
			maxTilt = math.max(maxTilt, tilt)
			maxHeadDrop = math.max(maxHeadDrop, head0 - (head.Position.Y - root.Position.Y))
			minRootY = math.min(minRootY, root.Position.Y)
			local n = 0
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.CanCollide then
					n += 1
				end
			end
			maxCollide = math.max(maxCollide, n)
		elseif wasRag and not endT then
			endT = os.clock()
		end
	end
	local stList = {}
	for k in seen do
		table.insert(stList, k)
	end
	table.sort(stList)
	local finalTilt = math.deg(math.acos(math.clamp(torso.CFrame.UpVector:Dot(Vector3.yAxis), -1, 1)))
	local res = string.format(
		"ragFrames=%d physicsFrames=%d statesDuringRagdoll=%s maxTorsoTiltDeg=%.1f maxHeadDrop=%.2f rootDropY=%.2f maxCollidingLimbs=%d recovered=%s finalState=%s finalTiltDeg=%.1f walkSpeed=%.1f",
		ragFrames,
		physFrames,
		table.concat(stList, "+"),
		maxTilt,
		maxHeadDrop,
		rootY0 - minRootY,
		maxCollide,
		tostring(endT ~= nil),
		hum:GetState().Name,
		finalTilt,
		hum.WalkSpeed
	)
	STATES[label] = res
	ctl:FireServer("watchres", label, res)
end

local function fps()
	local dts: { number } = {}
	local s = os.clock()
	local conn = RunService.RenderStepped:Connect(function(dt)
		table.insert(dts, dt)
	end)
	task.wait(5)
	conn:Disconnect()
	table.sort(dts)
	local n = #dts
	local med = if n > 0 then dts[math.ceil(n / 2)] else 0
	local p95 = if n > 0 then dts[math.ceil(n * 0.95)] else 0
	ctl:FireServer("fps", string.format("frames=%d window=%.2fs medianDt=%.4f fps=%.1f p95Dt=%.4f", n, os.clock() - s, med, if med > 0 then 1 / med else 0, p95), role)
end

ctl.OnClientEvent:Connect(function(cmd, a, b)
	if cmd == "role" then
		role = a
		log("role set")
	elseif cmd == "atom" then
		task.spawn(atom)
	elseif cmd == "move" then
		task.spawn(move, a)
	elseif cmd == "watch" then
		task.spawn(watchOwn, a, b)
	elseif cmd == "fps" then
		task.spawn(fps)
	elseif cmd == "end" then
		ctl:FireServer("end", string.format("clientErrors=%d samples=%s", errCount, table.concat(errs, " | ")), role)
	end
end)
ready()
ctl:FireServer("ready")
