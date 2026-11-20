-- SOPFeelHits (StarterPlayerScripts, LocalScript) - assistant, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK/SOUND ONLY.
-- Owner, Nov 9: hits must feel scary and punchy (no health bar: knock-off only, only the water kills; that stays).
-- Nothing here touches knockback, hits, physics, remotes, kill credit or who wins. Trigger = the server's KnockTag stamp
-- (LastHitTime / LastHitBy on the body), the same one ImpactFX, KnockoffFX and KillCam read; strength = how fast the body
-- is actually flying right after the hit (HumanoidRootPart horizontal speed).
--  * YOU GET HIT: a punchy body-impact thud, a red edge vignette + a quick white flash, a short camera shake scaled to the
--    hit (mild on phone), a small FOV punch on big hits, and while you fly fast: a wind whoosh + a white trail behind you.
--  * YOU HIT SOMEONE (blessing pushes; item hits already get ItemFeel's hit-stop/kick/sound, so they are skipped here when
--    you hold an item): a camera nudge + a short metal confirm tick.
--  * ANYONE knocked flying near you: a white trail behind their body while they fly (item knocks already have ItemJuice's
--    streak, so those are skipped). The hit sparks everyone sees are ImpactFX's (already in the game).
--  * YOU ARE ELIMINATED (water): the screen drains of colour for a beat, a heavy red vignette, a camera dip (FOV) and a low
--    power-down sting, on top of the existing ELIMINATED! banner, splash, drown shake and kill cam.
-- Settings: Camera Shake off / Reduced Motion = no shake/FOV; Disable Visual Effects = no vignette/flash/trail; Low Detail =
-- no trail. ROLLBACK: delete this LocalScript (place v943).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if not player then return end
local F = require(RS:WaitForChild("SOPFeelCore", 20))

local function rootOf(m) return m and (m:FindFirstChild("HumanoidRootPart") or (m:IsA("Model") and m.PrimaryPart)) end
local function hSpeed(r)
	if not r then return 0 end
	local v = r.AssemblyLinearVelocity
	return math.sqrt(v.X * v.X + v.Z * v.Z), v
end
local function holdsItem(char) return char and char:FindFirstChildOfClass("Tool") ~= nil end
local function itemKnock(r) return r and r:FindFirstChild("SOPItemKnock") ~= nil end

-- ===== trails (one per body, made once, reused) =====
local TRAIL_MAX = 6
local trails = {} -- body -> { t = Trail, untilT }
local active = 0
local function trailFor(body, r)
	local e = trails[body]
	if e and e.t.Parent then return e end
	local a0 = Instance.new("Attachment") a0.Name = "SOPFeelTrailA" a0.Position = Vector3.new(0, 0.9, 0) a0.Parent = r
	local a1 = Instance.new("Attachment") a1.Name = "SOPFeelTrailB" a1.Position = Vector3.new(0, -0.9, 0) a1.Parent = r
	local t = Instance.new("Trail")
	t.Name = "SOPFeelTrail"
	t.Attachment0, t.Attachment1 = a0, a1
	t.Lifetime = 0.28
	t.MinLength = 0.2
	t.FaceCamera = true
	t.LightEmission = 0.6
	t.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(220, 235, 255))
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
	t.Enabled = false
	t.Parent = r
	e = { t = t, on = false }
	trails[body] = e
	-- v952: the count is given back ONCE (the flying loop below used to give it back a second time -> the 6-trail cap drifted)
	body.AncestryChanged:Connect(function(_, p)
		if p then return end
		local cur = trails[body]
		if cur and cur.on then cur.on = false active = math.max(0, active - 1) end
		trails[body] = nil
	end)
	return e
end
local function flyTrail(body)
	if F.lowDetail() then return end
	local r = rootOf(body)
	if not r or itemKnock(r) then return end
	local cam = Workspace.CurrentCamera
	if cam and (cam.CFrame.Position - r.Position).Magnitude > 160 then return end
	task.spawn(function()
		-- wait for the push to show up in the body's speed (at most ~0.2 s)
		local t0 = os.clock()
		local sp = 0
		repeat sp = hSpeed(r) if sp >= 40 then break end task.wait(0.03) until os.clock() - t0 > 0.2
		if sp < 40 or itemKnock(r) or not r.Parent then return end
		local e = trailFor(body, r)
		if not e or e.on then return end
		if active >= TRAIL_MAX then return end
		e.on = true active += 1
		e.t.Enabled = true
		local s0 = os.clock()
		while r.Parent and os.clock() - s0 < 1.4 do
			if hSpeed(r) < 22 and os.clock() - s0 > 0.25 then break end
			task.wait(0.05)
		end
		if e.t.Parent then e.t.Enabled = false end
		if e.on then e.on = false active = math.max(0, active - 1) end
	end)
end

-- ===== you got hit =====
local lastVictim = 0
local wind = nil
local function victim()
	local now = os.clock()
	if now - lastVictim < 0.15 then return end
	lastVictim = now
	local char = player.Character
	local r = rootOf(char)
	-- instant layer: thud + red edge + white blink + a small shake
	F.sound("BodyImpact2", 0.6, "SFX", { var = 0.08 })
	F.edge(F.RED, 0.34, 0.38)
	F.flash(F.WHITE, 0.12, 0.12)
	F.shake(0.45, 0.18)
	task.spawn(function()
		local t0 = os.clock()
		local best = 0
		while os.clock() - t0 < 0.18 do
			local sp = hSpeed(r)
			if sp > best then best = sp end
			task.wait(0.03)
		end
		local s = math.clamp((best - 12) / 68, 0, 1)
		if s > 0.15 then
			F.shake(0.45 + 0.95 * s, 0.22 + 0.25 * s)
			F.edge(F.RED, 0.3 + 0.35 * s, 0.35 + 0.3 * s)
			if s > 0.35 then F.fov(3 + 4 * s, 0.07, 0.35 + 0.2 * s) end
			if s > 0.55 then F.sound("FallThud1", 0.35 + 0.3 * s, "SFX", { var = 0.06 }) end
		end
		if best >= 45 then
			F.sound("ClothWhoosh", 0.5, "SFX", { var = 0.08 })
			if wind and wind.Parent then wind:Destroy() end
			wind = F.sound("WindLoop", 0.35 + 0.3 * s, "SFX", { fade = { 0.35 + 0.5 * s, 0.6 }, gap = 0 })
		end
	end)
end

-- ===== you hit someone =====
local lastConfirm = 0
local function attacker(body)
	local now = os.clock()
	if now - lastConfirm < 0.1 then return end
	local char = player.Character
	if holdsItem(char) then return end -- ItemFeel already gave the hit-stop, kick and impact sound
	local r = rootOf(body)
	if r and itemKnock(r) then return end
	lastConfirm = now
	F.kick(0.5)
	F.fov(-1.5, 0.04, 0.16)
	F.sound("MetalClick", 0.4, "SFX", { var = 0.1 })
end

-- ===== watch bodies =====
local bound = setmetatable({}, { __mode = "k" })
local function bindBody(body)
	if not body or bound[body] then return end
	bound[body] = true
	body:GetAttributeChangedSignal("LastHitTime"):Connect(function()
		if body:GetAttribute("LastHitTime") == nil then return end
		local char = player.Character
		local by = body:GetAttribute("LastHitBy")
		if body == char then
			if by ~= char.Name then victim() end
		elseif char and by == char.Name then
			attacker(body)
		end
		flyTrail(body)
	end)
end
local function bindPlayer(p)
	p.CharacterAdded:Connect(bindBody)
	if p.Character then bindBody(p.Character) end
end
Players.PlayerAdded:Connect(bindPlayer)
for _, p in ipairs(Players:GetPlayers()) do bindPlayer(p) end
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 60)
	if not bots then return end
	bots.ChildAdded:Connect(function(c) if c:IsA("Model") then bindBody(c) end end)
	for _, c in ipairs(bots:GetChildren()) do if c:IsA("Model") then bindBody(c) end end
end)

-- ===== you are eliminated =====
local cc = nil
local lastOut = 0
local function eliminated()
	local now = os.clock()
	if now - lastOut < 4 then return end
	lastOut = now
	F.sound("PowerDown", 0.5, "Round", { var = 0.03 })
	F.edge(Color3.fromRGB(200, 30, 60), 0.6, 0.9, 0.35)
	F.fov(-6, 0.12, 0.9)
	if not F.vfxOff() then
		if not (cc and cc.Parent) then
			cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "SOPFeelCC"
			cc.Parent = Lighting
		end
		cc.Enabled = true
		cc.Saturation = -0.75
		cc.Contrast = 0.12
		cc.TintColor = Color3.fromRGB(255, 225, 230)
		local x = TweenService:Create(cc, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Saturation = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) })
		x:Play()
	end
end
task.spawn(function()
	local ev = RS:WaitForChild("RoundUIEvent", 30)
	if not (ev and ev:IsA("RemoteEvent")) then return end
	ev.OnClientEvent:Connect(function(action, text)
		if type(text) ~= "string" then return end
		local me = player.Name
		if action == "WaterDeath" and string.sub(text, 1, #me + 1) == me .. " " then eliminated()
		elseif action == "KillFeed" and string.sub(text, 1, #me + 16) == me .. " was eliminated!" then eliminated()
		elseif action == "Intermission" or action == "RoundStart" then
			if cc and cc.Parent then cc.Saturation = 0 cc.Contrast = 0 cc.TintColor = Color3.new(1, 1, 1) end
		end
	end)
end)
