-- TEMPORARY v44 R472 acceptance kit coordinator (Grok Bot, 2026-10-24 local). TEMP Studio builds ONLY.
-- Gated: Studio + preboot ReplicatedStorage.V44Kit. Observes and logs. Test-only state it touches: fighter placement
-- through the existing Studio dev hook, fighter HP resets between rows, ONE HP fixture before the damage-KO row,
-- and (flag-flip row only) the in-memory Config.AjuRagdoll.Enabled for the rest of this TEMP session.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Http = game:GetService("HttpService")
local LogService = game:GetService("LogService")
if not (RunService:IsStudio() and RS:GetAttribute("V44Kit") == true) then
	return
end
local function log(s)
	warn("LNCH S " .. s)
end
log("KIT-LOADED build=" .. tostring(RS:GetAttribute("V44Build")))
local T0 = os.clock()
local errCount, errs = 0, {}
LogService.MessageOut:Connect(function(msg, kind)
	if string.find(msg, "LNCH ", 1, true) then
		return
	end
	if kind == Enum.MessageType.MessageError then
		errCount += 1
		if #errs < 30 then
			table.insert(errs, string.format("[%.0fs] %s", os.clock() - T0, string.sub(msg, 1, 200)))
		end
	end
end)
local Config = require(RS.Shared.Config)
local Registry = require(script.Parent.Combat.Registry)
local FLAG_AJU0 = Config.AjuRagdoll.Enabled
local ctl = Instance.new("RemoteEvent")
ctl.Name = "V44Ctl_tmp"
ctl.Parent = RS
local readyP, done, ends, watch = {}, {}, {}, {}
local probe = SS:WaitForChild("R472NetProbe_tmp", 30) :: BindableFunction?
local function snap()
	return if probe then probe:Invoke("snap") else nil
end
local finished = false
local function finish(reason)
	if finished then
		return
	end
	finished = true
	log(string.format("END reason=%s serverErrors=%d samples=%s", reason, errCount, table.concat(errs, " | ")))
	task.wait(0.5)
	SS:SetAttribute("V44Done", reason)
	-- Fallback only: if the plugin server half does not end the session, try EndTest here and record the result.
	task.delay(20, function()
		local ok, e = pcall(function()
			game:GetService("StudioTestService"):EndTest("kit-fallback " .. reason)
		end)
		log("KIT-ENDTEST-FALLBACK ok=" .. tostring(ok) .. " err=" .. string.sub(tostring(e), 1, 160))
	end)
end
task.delay(400, function()
	finish("timeout")
end)
local function sum(t)
	local n = 0
	for _, v in t do
		n += v
	end
	return n
end
local pre: any = nil
local A: Player, B: Player
local function token(p: Player): number
	local f = Registry.fromPlayer(p)
	return if f then f.moveToken else -1
end
local preTok = 0
ctl.OnServerEvent:Connect(function(plr, cmd, a, b)
	if cmd == "ready" then
		readyP[plr] = true
	elseif cmd == "loaded" then
		log("CLIENT-KIT-LOADED " .. tostring(a))
	elseif cmd == "done" then
		done[tostring(a)] = true
	elseif cmd == "pre" then
		pre = snap()
		preTok = token(plr)
	elseif cmd == "probe" then
		local post = snap()
		local c = plr.Character
		if pre and post then
			local dh, dq = {}, {}
			for i = 1, 11 do
				dh[i] = post.h[i] - pre.h[i]
				dq[i] = post.q[i] - pre.q[i]
			end
			log(
				string.format(
					"ATOM %s handlerCalls=%d useMoveHandler=%d setBlockHandler=%d camFrHandler=%d queueDelta=%d camFrQueueDelta=%d camFrQueueLen=%d actionStarts=%d guarding=%s errorsSoFar=%d atomicLoaded=%s listener6=%s",
					tostring(a),
					sum(dh),
					dh[1],
					dh[3],
					dh[7],
					sum(dq),
					dq[7],
					post.ql[7],
					token(plr) - preTok,
					tostring(c and c:GetAttribute("Guarding")),
					errCount,
					tostring(post.atomic),
					tostring(post.listener[7])
				)
			)
		else
			log("ATOM " .. tostring(a) .. " NO-PROBE")
		end
	elseif cmd == "detach" or cmd == "reattach" then
		local r = probe and probe:Invoke(cmd, a)
		log("LISTENER " .. cmd .. " id=" .. tostring(a) .. " result=" .. tostring(r))
		done[cmd] = true
	elseif cmd == "watchres" then
		watch[tostring(a)] = b
	elseif cmd == "fps" then
		log("FPS role=" .. tostring(b) .. " " .. tostring(a))
	elseif cmd == "end" then
		ends[plr] = true
		log("CLIENT-END role=" .. tostring(b) .. " " .. tostring(a))
	end
end)
local function waitDone(key, t)
	local s = os.clock()
	while not done[key] and os.clock() - s < (t or 60) do
		task.wait(0.1)
	end
	local ok = done[key] == true
	done[key] = nil
	if not ok then
		log("TIMEOUT " .. key)
	end
	return ok
end
-- Marker gate: the plugin's server half must have loaded in THIS server DataModel.
do
	local t = os.clock()
	while SS:GetAttribute("V44PluginServer") ~= true and os.clock() - t < 90 do
		task.wait(0.25)
	end
	local ok = SS:GetAttribute("V44PluginServer") == true
	log("PLUGIN-SERVER-MARKER present=" .. tostring(ok))
	if not ok then
		finish("INVALID-plugin-server-missing")
		return
	end
end
local t0 = os.clock()
while os.clock() - t0 < 200 do
	local n = 0
	for _ in readyP do
		n += 1
	end
	if n >= 2 then
		break
	end
	task.wait(0.5)
end
local list = {}
for p in readyP do
	table.insert(list, p)
end
table.sort(list, function(x, y)
	return x.UserId < y.UserId
end)
local s0 = snap()
log(
	string.format(
		"BOOT players=%d NetAtomic=%s AjuRagdoll=%s netProbe=%s atomicLoaded=%s listeners=%s build=%s",
		#list,
		tostring(Config.NetAtomic.Enabled),
		tostring(Config.AjuRagdoll.Enabled),
		tostring(probe ~= nil),
		tostring(s0 and s0.atomic),
		s0 and Http:JSONEncode(s0.listener) or "nil",
		tostring(RS:GetAttribute("V44Build"))
	)
)
if #list < 2 then
	finish("INVALID-fewer-than-two-clients")
	return
end
A, B = list[1], list[2]
ctl:FireClient(A, "role", "A")
ctl:FireClient(B, "role", "B")
local dev = SS:WaitForChild("StarshardDev", 30)
local originCF: CFrame = (A.Character :: Model):GetPivot()
local ORIGIN = originCF.Position

local function joints(model: Model?)
	local out = {}
	if not model then
		return out
	end
	for _, d in model:GetDescendants() do
		if d.ClassName == "AnimationConstraint" then
			local j = d :: AnimationConstraint
			out[j] = { kin = j.IsKinematic, f = j.MaxForce, t = j.MaxTorque, en = j.Enabled, root = (j.Name == "Root" or j.Name == "RootJoint") }
		end
	end
	return out
end
local function socketSig(model: Model?): string
	if not model then
		return ""
	end
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BallSocketConstraint") then
			table.insert(parts, string.format("%s:%s:%s:%.1f:%s:%.1f:%.1f", d:GetFullName(), tostring(d.Enabled), tostring(d.LimitsEnabled), d.UpperAngle, tostring(d.TwistLimitsEnabled), d.TwistLowerAngle, d.TwistUpperAngle))
		end
	end
	table.sort(parts)
	return table.concat(parts, "|")
end
local function rigDiag(model: Model?)
	local c = { motor6d = 0, animc = 0, animcNonRoot = 0, ballsocketEnabled = 0, exactPair = 0, released = 0, parts = 0 }
	if not model then
		return c
	end
	local sockets = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			c.motor6d += 1
		elseif d:IsA("BallSocketConstraint") and d.Enabled then
			c.ballsocketEnabled += 1
			table.insert(sockets, d)
		elseif d:IsA("BasePart") then
			c.parts += 1
		end
	end
	for _, d in model:GetDescendants() do
		if d.ClassName == "AnimationConstraint" then
			local j = d :: AnimationConstraint
			c.animc += 1
			if j.Name ~= "Root" and j.Name ~= "RootJoint" then
				c.animcNonRoot += 1
				for _, s in sockets do
					if (s.Attachment0 == j.Attachment0 and s.Attachment1 == j.Attachment1) or (s.Attachment1 == j.Attachment0 and s.Attachment0 == j.Attachment1) then
						c.exactPair += 1
						break
					end
				end
				if not j.IsKinematic and j.MaxForce == 0 and j.MaxTorque == 0 then
					c.released += 1
				end
			end
		end
	end
	return c
end
local function hpReset(p: Player)
	local f = Registry.fromPlayer(p)
	if f then
		f.state.hp = Config.Fighter.MaxHealth
	end
end
local function place(att: Player, vic: Player, dist: number?)
	local look = originCF.LookVector
	local pa = ORIGIN
	pcall(function()
		dev.PlaceFighter:Invoke(att, CFrame.lookAt(pa, pa + look))
		local pb = pa + look * (dist or 4.5)
		dev.PlaceFighter:Invoke(vic, CFrame.lookAt(pb, pa))
	end)
end
local function roleOf(p: Player): string
	return if p == A then "A" else "B"
end

-- ===== AJU / ragdoll rows =====
local function ragRow(label: string, att: Player, vic: Player, run: () -> (), opts: { seconds: number?, flipOff: boolean? }?)
	local o = opts or {}
	local seconds = o.seconds or 6
	local m = vic.Character :: Model
	local hum = m and m:FindFirstChildOfClass("Humanoid")
	local before = joints(m)
	local sig0 = socketSig(m)
	local d0 = rigDiag(m)
	local fv = Registry.fromPlayer(vic)
	local fa = Registry.fromPlayer(att)
	local hpV0 = fv and fv.state.hp or -1
	local hpA0 = fa and fa.state.hp or -1
	watch[label] = nil
	ctl:FireClient(vic, "watch", label, seconds + 3)
	local maxRel, ragFrames, minParts, maxLimbDist, rootJointChanged, ragToggles = 0, 0, math.huge, 0, false, 0
	local lastRag = m and m:GetAttribute("Ragdolled") == true
	local flipped = false
	local hits, dmg, last = 0, 0, hum and hum.Health or 0
	local conn = hum and hum.HealthChanged:Connect(function(h)
		if h < last then
			hits += 1
			dmg += last - h
		end
		last = h
	end)
	task.spawn(run)
	local s = os.clock()
	local root = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	while os.clock() - s < seconds do
		if m then
			local rag = m:GetAttribute("Ragdolled") == true
			if rag ~= lastRag then
				ragToggles += 1
				lastRag = rag
			end
			if rag then
				ragFrames += 1
				local d = rigDiag(m)
				maxRel = math.max(maxRel, d.released)
				minParts = math.min(minParts, d.parts)
				for j, st in before do
					if st.root and j.Parent and (j.IsKinematic ~= st.kin or j.MaxForce ~= st.f or not j.Enabled) then
						rootJointChanged = true
					end
				end
				if root and root.Parent then
					for _, p in m:GetChildren() do
						if p:IsA("BasePart") then
							maxLimbDist = math.max(maxLimbDist, (p.Position - root.Position).Magnitude)
						end
					end
				end
				if o.flipOff and not flipped and ragFrames > 3 then
					flipped = true
					Config.AjuRagdoll.Enabled = false
					log("FLAGFLIP AjuRagdoll.Enabled=false during hold (TEMP session, in-memory)")
				end
			end
		end
		RunService.Heartbeat:Wait()
	end
	if conn then
		conn:Disconnect()
	end
	-- wait for recovery, then compare every joint to its captured original
	local tr = os.clock()
	while m and m.Parent and m:GetAttribute("Ragdolled") == true and os.clock() - tr < 8 do
		task.wait(0.1)
	end
	task.wait(1.5)
	local mism, checked = 0, 0
	for j, st in before do
		if j.Parent and j:IsDescendantOf(m) then
			checked += 1
			if j.IsKinematic ~= st.kin or j.MaxForce ~= st.f or j.MaxTorque ~= st.t or j.Enabled ~= st.en then
				mism += 1
			end
		end
	end
	local after = rigDiag(m)
	local tw = os.clock()
	while watch[label] == nil and os.clock() - tw < 8 do
		task.wait(0.1)
	end
	log(
		string.format(
			"HIT %s att=%s vic=%s hits=%d damage=%.1f vicHpDelta=%.1f attHpDelta=%.1f ragdolled=%s ragFrames=%d ragToggles=%d maxReleasedDuringRagdoll=%d/%d exactPair=%d motor6d=%d animc=%d rootJointChanged=%s minPartsDuringRagdoll=%s partsBefore=%d maxLimbDistFromRoot=%.2f restoreMismatches=%d/%d releasedAfter=%d socketsUnchanged=%s ragdolledNow=%s modelAlive=%s CLIENT{%s}",
			label,
			roleOf(att),
			roleOf(vic),
			hits,
			dmg,
			(fv and fv.state.hp or -1) - hpV0,
			(fa and fa.state.hp or -1) - hpA0,
			tostring(ragFrames > 0),
			ragFrames,
			ragToggles,
			maxRel,
			d0.animcNonRoot,
			d0.exactPair,
			d0.motor6d,
			d0.animc,
			tostring(rootJointChanged),
			if minParts == math.huge then "n/a" else tostring(minParts),
			d0.parts,
			maxLimbDist,
			mism,
			checked,
			after.released,
			tostring(socketSig(m) == sig0),
			tostring(m and m:GetAttribute("Ragdolled")),
			tostring(m ~= nil and m.Parent ~= nil),
			tostring(watch[label])
		)
	)
end
local function move(p: Player, mv: string)
	done["move:" .. roleOf(p) .. ":" .. mv] = nil
	ctl:FireClient(p, "move", mv)
	waitDone("move:" .. roleOf(p) .. ":" .. mv, 25)
end
local function row(label, att, vic, mv, opts)
	hpReset(att)
	hpReset(vic)
	place(att, vic)
	task.wait(1.6)
	ragRow(label, att, vic, function()
		move(att, mv)
	end, opts)
	task.wait(2)
end
row("M1x4/A>B", A, B, "M1x4")
-- ===== v44 Skill3 (Shield Rally Stance) diagnostic rows (TEMP kit only) =====
-- Traces both fighters' server state every Heartbeat and logs each change, so a 0-hit row says WHY.
local function sig(p: Player, t: number): string
	local f = Registry.fromPlayer(p)
	if not f then
		return "nofighter"
	end
	local s = f.state
	local c = s.statuses and s.statuses.Counter
	local function on(x)
		return if type(x) == "number" and x > t then string.format("%.2f", x - t) else "-"
	end
	return string.format(
		"hp=%.0f mv=%s counter=%s iframes=%s prot=%s wake=%s getup=%s stun=%s busy=%s rag=%s cdS3=%s",
		s.hp,
		tostring(s.currentMove),
		if c then on(c.untilTime) .. "/v" .. tostring(c.value) else "-",
		on(s.iframesUntil),
		on(s.protectedUntil),
		on(s.wakeUntil),
		on(s.getupUntil),
		on(s.stunUntil),
		on(s.busyUntil),
		on(s.ragdollUntil),
		(function()
			local ok, v = pcall(function()
				local cd = s.cooldowns
				for k, val in pairs(cd) do
					if type(k) == "string" and string.find(k, "Rally") then
						return tostring(val)
					end
				end
				return "?"
			end)
			return if ok then tostring(v) else "err"
		end)()
	)
end
local function trace(label: string, seconds: number, run: () -> ())
	local last = { [A] = "", [B] = "" }
	local hpA0 = (Registry.fromPlayer(A) :: any).state.hp
	local hpB0 = (Registry.fromPlayer(B) :: any).state.hp
	local ra, rb = (A.Character :: Model):GetPivot().Position, (B.Character :: Model):GetPivot().Position
	log(string.format("S3 %s start dist=%.2f", label, (ra - rb).Magnitude))
	local t0 = os.clock()
	task.spawn(run)
	while os.clock() - t0 < seconds do
		local t = os.clock()
		for _, p in { A, B } do
			local s = sig(p, t)
			if s ~= last[p] then
				last[p] = s
				log(string.format("S3 %s +%.2f %s %s", label, t - t0, roleOf(p), s))
			end
		end
		RunService.Heartbeat:Wait()
	end
	local hpA1 = (Registry.fromPlayer(A) :: any).state.hp
	local hpB1 = (Registry.fromPlayer(B) :: any).state.hp
	log(string.format("S3-ROW %s A.hpDelta=%.1f B.hpDelta=%.1f", label, hpA1 - hpA0, hpB1 - hpB0))
end
local function fresh(dist: number)
	hpReset(A)
	hpReset(B)
	place(A, B, dist)
	task.wait(1.6)
end
-- V1 control: B M1 into A with no stance. Expect A.hpDelta < 0.
fresh(3.5)
trace("V1-control-M1", 3, function()
	ctl:FireClient(B, "move", "M1x1")
end)
task.wait(4)
-- V2 fresh stance: A Rally Stance, B M1 at +0.35. Expect A.hpDelta 0, B.hpDelta -9 (Countered).
fresh(3.5)
trace("V2-fresh-stance-M1", 4, function()
	ctl:FireClient(A, "move", "Skill3")
	task.wait(0.35)
	ctl:FireClient(B, "move", "M1x1")
end)
task.wait(13)
-- V3 the original R472 context: right after a Skill4 B>A row (+2 s, +1.6 s), same stance + M1.
row("Skill4-pre/B>A", B, A, "Skill4")
hpReset(A)
hpReset(B)
place(A, B, 3.5)
task.wait(1.6)
trace("V3-after-Skill4-stance-M1", 4, function()
	ctl:FireClient(A, "move", "Skill3")
	task.wait(0.35)
	ctl:FireClient(B, "move", "M1x1")
end)
task.wait(13)
-- V4 fresh stance, B M1x4 (several contacts in the window).
fresh(3.5)
trace("V4-fresh-stance-M1x4", 5, function()
	ctl:FireClient(A, "move", "Skill3")
	task.wait(0.35)
	ctl:FireClient(B, "move", "M1x4")
end)
task.wait(3)
ctl:FireClient(A, "fps")
ctl:FireClient(B, "fps")
task.wait(7)
ctl:FireClient(A, "end")
ctl:FireClient(B, "end")
local te = os.clock()
while not (ends[A] and ends[B]) and os.clock() - te < 20 do
	task.wait(0.2)
end
log("CLIENT-ENDS A=" .. tostring(ends[A] == true) .. " B=" .. tostring(ends[B] == true))
finish(if ends[A] and ends[B] then "ok" else "partial-client-end-missing")
