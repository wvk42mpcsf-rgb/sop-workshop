-- TEMPORARY v39h R451 victim-reaction client probe (Grok Bot, 2026-10-24 local). TEMP Studio build only.
-- Gated: Studio + preboot ReplicatedStorage.R451Enabled. client-A attacks; client-B is the victim. BOTH clients sample
-- the victim's Waist Motor6D.Transform at Heartbeat (after CombatFx's Stepped pose write) and log their own view.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("R451Enabled") == true) then
	return
end
local ctl = RS:WaitForChild("R451Ctl_tmp", 120)
if not ctl then
	return
end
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
		if #errs < 6 then
			table.insert(errs, string.sub(msg, 1, 140))
		end
	end
end)
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Feel = require(script.Parent:WaitForChild("Vfx"):WaitForChild("Feel"))
local M1Anim = require(script.Parent:WaitForChild("Vfx"):WaitForChild("M1Anim"))
local Net = require(script.Parent:WaitForChild("Net"))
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
local function other(): Player?
	for _, p in Players:GetPlayers() do
		if p ~= player then
			return p
		end
	end
	return nil
end
local function victimModel(): Model?
	local p = if role == "client-B" then player else other()
	return p and p.Character
end
local function waist(m: Model?): Motor6D?
	local w = m and m:FindFirstChild("Waist", true) -- same lookup CombatFx.findMotors uses
	return if w and w:IsA("Motor6D") then w else nil
end
-- remote traffic (Blink remotes) and new sounds, counted per window
local remoteCount, soundCount = 0, 0
for _, r in RS:GetChildren() do
	if string.sub(r.Name, 1, 5) == "BLINK" and r:IsA("RemoteEvent") then
		r.OnClientEvent:Connect(function()
			remoteCount += 1
		end)
	end
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Sound") then
		soundCount += 1
	end
end)
local rec: { any }? = nil
local t0 = 0
local onSample: ((any) -> ())? = nil
local lastCam: CFrame? = nil
RunService.Heartbeat:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local camD = 0
	if cam and lastCam then
		local _, a = (lastCam:ToObjectSpace(cam.CFrame)):ToAxisAngle()
		camD = math.deg(math.abs(a))
	end
	lastCam = cam and cam.CFrame
	if not rec then
		return
	end
	local m = victimModel()
	local w = waist(m)
	local x, z = 0, 0
	if w then
		local rx, _, rz = w.Transform:ToEulerAnglesXYZ()
		x, z = math.deg(rx), math.deg(rz)
	end
	local hum = m and m:FindFirstChildOfClass("Humanoid")
	local hrp = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	local s = {
		t = os.clock() - t0,
		x = x,
		z = z,
		has = w ~= nil,
		dt = dt,
		cam = camD,
		hp = hum and hum.Health or -1,
		rag = m and m:GetAttribute("Ragdolled") == true,
		clip = m ~= nil and M1Anim.isPlaying(m),
		frozen = m ~= nil and Feel.frozen(m),
		pos = hrp and hrp.Position,
		model = m,
	}
	table.insert(rec, s)
	if onSample then
		onSample(s)
	end
end)
local rc0, sc0 = 0, 0
local function startRec()
	rec = {}
	t0 = os.clock()
	rc0, sc0 = remoteCount, soundCount
end
local function stopRec()
	local r = rec or {}
	rec = nil
	return r, remoteCount - rc0, soundCount - sc0
end
local function r1(v)
	return math.floor(v * 10 + 0.5) / 10
end
-- baseline from samples before `from`; peaks / excursions after it (deg). T = 5 deg, hysteresis 2.5 deg.
local function stats(r, from)
	local bx, bz, n = 0, 0, 0
	for _, s in r do
		if s.t < from and s.has then
			bx += s.x
			bz += s.z
			n += 1
		end
	end
	if n > 0 then
		bx /= n
		bz /= n
	end
	local zp, zn, xp, events, above, step, prev = 0, 0, 0, 0, false, 0, nil
	local hp0, hp1, clipF, ragF, fps, fsum, fn = nil, nil, 0, 0, 0, 0, 0
	local cam = 0
	for _, s in r do
		fsum += s.dt
		fn += 1
		if s.t >= from and s.has then
			local dz, dx = s.z - bz, s.x - bx
			zp, zn, xp = math.max(zp, dz), math.min(zn, dz), math.max(xp, dx)
			local mag = math.max(math.abs(dz), dx)
			if not above and mag > 5 then
				events += 1
				above = true
			elseif above and mag < 2.5 then
				above = false
			end
			if prev then
				step = math.max(step, math.abs(dz - prev))
			end
			prev = dz
			if s.clip then
				clipF += 1
			end
			if s.rag then
				ragF += 1
			end
			cam += s.cam
		end
		hp0 = hp0 or s.hp
		hp1 = s.hp
	end
	fps = if fsum > 0 then math.floor(fn / fsum + 0.5) else 0
	local last = r[#r]
	local endDev = if last and last.has then math.max(math.abs(last.z - bz), math.abs(last.x - bx)) else -1
	return string.format(
		"zPeak=%s zNeg=%s xPeak=%s events=%d maxStepZ=%s endDev=%s dmg=%s clipFrames=%d ragFrames=%d camDeg=%s fps=%d n=%d",
		r1(zp),
		r1(zn),
		r1(xp),
		events,
		r1(step),
		r1(endDev),
		r1((hp0 or 0) - (hp1 or 0)),
		clipF,
		ragF,
		r1(cam),
		fps,
		#r
	)
end
local function reset()
	Feel.setReducedShake(false)
	player:SetAttribute("R449TempForceReducedMotion", nil)
	dev:Fire("Block", false)
	onSample = nil
	task.wait(0.5)
end
local isA = function()
	return role == "client-A"
end
local function jabWindow(fn: () -> (), dur: number): string
	startRec()
	task.wait(0.4)
	fn()
	task.wait(dur)
	local r, rc, sc = stopRec()
	return stats(r, 0.4) .. string.format(" remotes=%d sounds=%d", rc, sc)
end
local function m1()
	if isA() then
		dev:Fire("M1")
	end
end
local ROWS = {}
-- V1/V2: one jab from the victim's right, then one from its left (opposite sides expected when flinching)
local function sides()
	local a = jabWindow(m1, 1.2)
	if isA() then
		ctl:FireServer("place", "left")
	end
	task.wait(2.2)
	local b = jabWindow(m1, 1.2)
	return "fromRight[" .. a .. "] fromLeft[" .. b .. "]"
end
ROWS["V1V2-Shield"] = sides
ROWS["V1V2-Stone"] = sides
ROWS["V1V2-Prism"] = sides
ROWS["V1V2-Ember"] = sides
ROWS["swap"] = function(v)
	if not isA() then
		task.wait(14)
		return "observer"
	end
	task.wait(6.5) -- HeroSwapCombatLock 5 s
	Net.SelectHero.Fire({ Hero = v.hero, RequestId = 4510 + math.random(1, 400) })
	local tS = os.clock()
	while os.clock() - tS < 12 do
		local c = player.Character
		if c and c:GetAttribute("HeroId") == v.hero and c:FindFirstChild("HumanoidRootPart") then
			break
		end
		task.wait(0.2)
	end
	task.wait(1.5)
	ctl:FireServer("place", "far")
	local c = player.Character
	return "heroNow=" .. tostring(c and c:GetAttribute("HeroId")) .. string.format(" swapS=%.1f", os.clock() - tS)
end
-- V2 heavy: Ember Blaze Dash (Rush, 9 dmg, no ragdoll -> Heavy weight, Stagger = Waist X)
ROWS["V2-heavy"] = function()
	task.wait(9.6) -- skill cooldown between OFF and ON
	return jabWindow(function()
		if isA() then
			dev:Fire("Skill2")
		end
	end, 1.6)
end
ROWS["V3-block"] = function()
	if not isA() then
		dev:Fire("Block", true)
	end
	task.wait(0.4)
	local out = jabWindow(m1, 1.2)
	if not isA() then
		dev:Fire("Block", false)
	end
	return out
end
-- V4: the victim starts its own authored M1 just before the attacker's jab lands
ROWS["V4-own"] = function()
	return jabWindow(function()
		if isA() then
			task.wait(0.08)
			dev:Fire("M1")
		else
			dev:Fire("M1")
		end
	end, 1.2)
end
ROWS["V5-rm-before"] = function()
	player:SetAttribute("R449TempForceReducedMotion", true)
	task.wait(0.2)
	return jabWindow(m1, 1.2)
end
local function midRM(kind: string)
	local armed, det, frozenAt, after, rise = true, nil, nil, 0, 0
	local prevMag = nil
	local base = nil
	onSample = function(s)
		if not s.has then
			return
		end
		if s.t < 0.4 then
			base = base or { x = s.x, z = s.z }
			return
		end
		if not base then
			return
		end
		local mag = math.max(math.abs(s.z - base.z), s.x - base.x)
		if armed and mag > 4 then
			armed = false
			det = s.t
			frozenAt = s.frozen
			player:SetAttribute("R449TempForceReducedMotion", true) -- live RM toggle mid-flinch
		elseif det then
			if s.t - det > 0.2 then
				after = math.max(after, mag)
			end
			if prevMag and mag > prevMag + 1 then
				rise += 1
			end
		end
		prevMag = if det then mag else nil
	end
	local out = jabWindow(if kind == "heavy"
		then function()
			if isA() then
				dev:Fire("Skill2")
			end
		end
		else m1, if kind == "heavy" then 1.6 else 1.2)
	onSample = nil
	return string.format(
		"detectedAt=%s frozenAtDetect=%s maxDevAfter0.2s=%s reRises=%d | %s",
		if det then tostring(r1(det)) else "none",
		tostring(frozenAt),
		r1(after),
		rise,
		out
	)
end
ROWS["V5-rm-mid"] = function()
	return midRM("light")
end
ROWS["V5-rm-mid-heavy"] = function()
	task.wait(9.6)
	return midRM("heavy")
end
ROWS["V5-shake"] = function()
	Feel.setReducedShake(true)
	task.wait(0.2)
	return jabWindow(m1, 1.2)
end
ROWS["V8-repeat"] = function()
	return jabWindow(function()
		for _ = 1, 3 do
			m1()
			task.wait(0.45)
		end
	end, 1.2)
end
-- V7 (and V3 ragdoll): full 4-hit chain; the finisher ragdolls. Victim records get-up time and launch.
ROWS["V7-recovery"] = function()
	startRec()
	task.wait(0.4)
	for _ = 1, 4 do
		m1()
		task.wait(0.45)
	end
	task.wait(5)
	local r, rc, sc = stopRec()
	local ragStart, ragEnd, p0, maxH, maxD = nil, nil, nil, 0, 0
	for _, s in r do
		if s.pos then
			p0 = p0 or s.pos
			maxH = math.max(maxH, s.pos.Y - p0.Y)
			maxD = math.max(maxD, ((s.pos - p0) * Vector3.new(1, 0, 1)).Magnitude)
		end
		if s.rag and not ragStart then
			ragStart = s.t
		elseif ragStart and not ragEnd and not s.rag then
			ragEnd = s.t
		end
	end
	-- flinch excursions WHILE ragdolled would breach "ragdoll stays limp"
	local ragFlinch = 0
	for i, s in r do
		if s.rag and i > 1 and s.has and r[i - 1].has and math.abs(s.z - r[i - 1].z) > 8 then
			ragFlinch += 1
		end
	end
	return string.format(
		"ragdollS=%s launchH=%s launchD=%s ragFrameJumps=%d remotes=%d sounds=%d | %s",
		if ragStart and ragEnd then tostring(r1(ragEnd - ragStart)) else tostring(ragStart ~= nil),
		r1(maxH),
		r1(maxD),
		ragFlinch,
		rc,
		sc,
		stats(r, 0.4)
	)
end
-- V6: a missing Neck motor on the attacker's local view of the victim, then a jab
ROWS["V6-motors"] = function()
	if isA() then
		local m = victimModel()
		local neck = m and m:FindFirstChild("Neck", true)
		if neck then
			neck:Destroy() -- LOCAL ONLY (client-A view); the victim respawns next row
		end
	end
	local e0 = errCount
	local out = jabWindow(m1, 1.2)
	return string.format("neckRemoved=%s newErrors=%d | %s", tostring(isA() and victimModel() ~= nil and victimModel():FindFirstChild("Neck", true) == nil), errCount - e0, out)
end
-- V6: victim removed (HeroService respawn) right after the contact; the new rig must hold no stale pose
ROWS["V6-respawn"] = function(v)
	local e0 = errCount
	local old = victimModel()
	startRec()
	task.wait(0.4)
	m1()
	task.wait(0.3)
	if not isA() then
		ctl:FireServer("respawnB")
	end
	task.wait(4)
	local r = stopRec()
	local nm = victimModel()
	local w = waist(nm)
	local x, z = 0, 0
	if w then
		local rx, _, rz = w.Transform:ToEulerAnglesXYZ()
		x, z = math.deg(rx), math.deg(rz)
	end
	return string.format(
		"replaced=%s newWaist x=%s z=%s newErrors=%d samples=%d",
		tostring(nm ~= old),
		r1(x),
		r1(z),
		errCount - e0,
		#r
	)
end
ctl.OnClientEvent:Connect(function(cmd, v)
	if cmd == "role" then
		role = v
	elseif cmd == "row" then
		Config.Feel.VictimReaction.Enabled = v.flag
		reset()
		local ok, out = pcall(ROWS[v.name], v)
		local res = if ok then out else "ERROR " .. string.sub(tostring(out), 1, 120)
		reset()
		local tag = v.name .. (v.hero or "")
		log(string.format("ROW %s flag=%s %s", tag, tostring(v.flag), res))
		log(string.format("ROWERR %s flag=%s errors=%d", tag, tostring(v.flag), errCount))
		ctl:FireServer("ack", tag .. ":" .. tostring(v.flag))
	elseif cmd == "final" then
		Config.Feel.VictimReaction.Enabled = false
		log(
			string.format(
				"FINAL errors=%d ping=%dms samples=%s",
				errCount,
				math.floor(player:GetNetworkPing() * 1000),
				table.concat(errs, " | ")
			)
		)
		ctl:FireServer("ack", "final")
	end
end)
ready()
ctl:FireServer("ready")
