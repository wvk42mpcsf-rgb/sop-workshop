-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.BellyFlopFeel (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- BellyFlopFeel (Tab, Oct 20 2026, SOP Test v347): the camera shake when a Tank's BELLY FLOP hits the ground near you (the owner, Oct 19:
-- "he will belly flop in a place that knocks people back"). Looks only: listens to ReplicatedStorage.BellyFlopImpact (fired by
-- KitAbilityHandler at the impact, every client), shakes harder the closer you are (the Tank himself gets a solid jolt), nothing beyond
-- 2.5x the knock radius (v347 smoke pass: a bit stronger and longer). Off with Reduced Motion / Camera Shake off, and never while the kill cam owns the camera.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local DUR = 0.55
local serial = 0
local function reduced()
	return player:GetAttribute("ReducedMotion") == true or player:GetAttribute("CameraShake") == false or _G.SOPKillCamActive == true
end
local function shake(amp)
	serial += 1
	local my = serial
	local t0 = os.clock()
	local rng = Random.new()
	local name = "SOPBellyFlopShake"
	pcall(function() RunService:UnbindFromRenderStep(name) end)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 2, function()
		local cam = workspace.CurrentCamera
		local e = os.clock() - t0
		if my ~= serial or e >= DUR or reduced() or not cam then
			if my == serial then pcall(function() RunService:UnbindFromRenderStep(name) end) end
			return
		end
		local k = (1 - e / DUR) ^ 2 * amp
		local bounce = math.sin(e * 55) * 0.5
		cam.CFrame = cam.CFrame * CFrame.new(rng:NextNumber(-1, 1) * 0.35 * k, (bounce - 0.6 * (1 - e / DUR)) * 0.45 * k, 0)
			* CFrame.Angles(math.rad(rng:NextNumber(-1, 1) * 1.4 * k), 0, math.rad(rng:NextNumber(-1, 1) * 1.8 * k))
	end)
end

-- v349 (Tab, Oct 19 2026): the Belly Flop SMOKE CLOUD drawn here on every player's own screen (the owner: "a smoky kinda gassy land").
-- The real client showed that the server's smoke particles get throttled to a few puffs at low graphics levels, so the cloud is built
-- from billboard smoke puffs (our own soft puff image 106341189476668), which draw the same at every graphics level: a thick ring
-- rolling out low along the ground (~14 studs), a core billowing up from his belly, a quick sideways blast; light grey-white with a
-- faint greenish-tan gas tint; grows, drifts up, hangs ~1.5 s, fades; 28 puffs, all removed after 2.2 s. Looks only, not affected by
-- Reduced Motion (that only turns the shake off).
local SMOKE_IMG = "rbxassetid://106341189476668"
local GAS = { Color3.fromRGB(246, 244, 236), Color3.fromRGB(226, 228, 206), Color3.fromRGB(204, 210, 178) }
local LN2 = math.log(2)
local function smokeCloud(pos, caster, radius)
	local g = pos - Vector3.new(0, 2.6, 0)
	local okR, hit = pcall(function()
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local ex = {}
		for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
		local fxf = workspace:FindFirstChild("AbilityFX")
		if fxf then table.insert(ex, fxf) end
		rp.FilterDescendantsInstances = ex
		return workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -14, 0), rp)
	end)
	if okR and hit then g = hit.Position end
	local look = Vector3.new(0, 0, -1)
	local cr = typeof(caster) == "Instance" and caster:IsA("Player") and caster.Character and caster.Character:FindFirstChild("HumanoidRootPart")
	if cr then look = Vector3.new(cr.CFrame.LookVector.X, 0, cr.CFrame.LookVector.Z) end
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	look = look.Unit
	local side = Vector3.new(-look.Z, 0, look.X)
	local holder = Instance.new("Part")
	holder.Name = "BellyFlopSmokeLocal"
	holder.Anchored, holder.CanCollide, holder.CanTouch, holder.CanQuery, holder.CastShadow = true, false, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.new(g)
	holder.Parent = workspace
	game:GetService("Debris"):AddItem(holder, 2.4)
	local rng = Random.new()
	local puffs = {}
	local function add(dir, v0, drag, up, s0, s1, life, a0, y0)
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(0, y0, 0)
		att.Parent = holder
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(s0, s0)
		bb.LightInfluence = 0.25
		bb.MaxDistance = 300
		bb.ResetOnSpawn = false
		bb.Parent = att
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.Size = UDim2.fromScale(1, 1)
		im.Image = SMOKE_IMG
		im.ImageColor3 = GAS[rng:NextInteger(1, 3)]
		im.ImageTransparency = 1
		im.Rotation = rng:NextNumber(0, 360)
		im.Parent = bb
		table.insert(puffs, { att = att, bb = bb, im = im, dir = dir, v0 = v0, k = LN2 * drag, up = up, s0 = s0, s1 = s1, life = life, a0 = a0,
			y0 = y0, rs = rng:NextNumber(-40, 40) })
	end
	-- v352 (the owner: "the knock back radius is way too big ... kinda fitting the gas"): knock radius 18 -> 10; the cloud scales with it
	-- (fr = radius / 18): the ring puffs settle ~8-10 studs out so the cloud's soft edge sits on the hit edge
	local fr = ((type(radius) == "number" and radius > 0) and radius or 10) / 18
	local sz = 0.5 + 0.5 * fr
	for i = 1, 18 do
		local a = (i / 18) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		add(Vector3.new(math.cos(a), 0.1, math.sin(a)), rng:NextNumber(26, 34) * fr * 0.9, 2.3, 1.3, 3, rng:NextNumber(9, 11.5) * sz, rng:NextNumber(1.3, 1.7), 0.15, 0.9)
	end
	for _ = 1, 6 do
		local a = rng:NextNumber(0, math.pi * 2)
		add(Vector3.new(math.cos(a) * 0.5, 1, math.sin(a) * 0.5).Unit, rng:NextNumber(3, 7), 1.6, 1.8, 5 * sz, rng:NextNumber(11, 13) * sz, rng:NextNumber(1.5, 1.8), 0.12, 1.2)
	end
	for _, sgn in ipairs({ 1, -1, 1, -1 }) do
		add((side * sgn + Vector3.new(0, 0.08, 0) + look * rng:NextNumber(-0.25, 0.25)).Unit, rng:NextNumber(40, 48) * fr, 5, 0.6, 2.5, 6.5 * sz, rng:NextNumber(0.6, 0.75), 0.1, 1.0)
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 2.0 or not holder.Parent then
			conn:Disconnect()
			if holder.Parent then holder:Destroy() end
			return
		end
		for _, p in ipairs(puffs) do
			local u = t / p.life
			if u >= 1 then
				p.im.ImageTransparency = 1
			else
				local dist = p.v0 / p.k * (1 - math.exp(-p.k * t))
				p.att.Position = p.dir * dist + Vector3.new(0, p.y0 + 0.5 * p.up * t * t, 0)
				local s = p.s0 + (p.s1 - p.s0) * (1 - (1 - u) ^ 2)
				p.bb.Size = UDim2.fromScale(s, s)
				local fade = u < 0.45 and 0 or ((u - 0.45) / 0.55) ^ 1.2
				local fin = math.min(1, t / 0.05)
				p.im.ImageTransparency = 1 - (1 - (p.a0 + (1 - p.a0) * fade)) * fin
				p.im.Rotation += p.rs * (1 / 60)
			end
		end
	end)
end
task.spawn(function()
	local ev = RS:WaitForChild("BellyFlopImpact", 30)
	if not ev or not ev:IsA("RemoteEvent") then return end
	ev.OnClientEvent:Connect(function(pos, radius, caster)
		if typeof(pos) ~= "Vector3" then return end
		radius = (type(radius) == "number" and radius > 0) and radius or 10
		pcall(smokeCloud, pos, caster, radius)
		if reduced() then return end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local from = root and root.Position or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position)
		if not from then return end
		local reach = radius * 2.5
		local d = (from - pos).Magnitude
		if caster == player then d = 0 end
		if d > reach then return end
		shake(math.clamp(1 - d / reach, 0.3, 1) * 2.2)
	end)
end)

-- v350 (Tab, Oct 19 2026; the owner 6:18 PM: "to enemies it should also be visible the circle when the ability lands and it should be like
-- a laser red to show danger, the tank view doesn't need anything red"): the moment a Tank's aimed Belly Flop is accepted
-- (ReplicatedStorage.BellyFlopCast, fired by KitAbilityHandler with the server's landing point and timings), every OTHER player sees a
-- glowing laser-red danger circle the size of the knock zone flat on the ground where he will land: a pulsing neon red disc, a bright
-- red rim and a ring that closes in until the moment he hits. It vanishes at touchdown. The Tank himself never sees it (TankAim shows
-- him his white circle). Looks only; local parts under the camera.
local RED = Color3.fromRGB(255, 28, 28)
local dangerOf = {} -- [caster] = { parts }
local function clearDanger(caster)
	local d = dangerOf[caster]
	dangerOf[caster] = nil
	if d then for _, p in ipairs(d.parts) do if p.Parent then p:Destroy() end end if d.conn then d.conn:Disconnect() end end
end
local function dangerCircle(caster, g, radius, life, grounded)
	clearDanger(caster)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local disc = Instance.new("Part")
	disc.Name = "SOPFlopDanger"
	disc.Anchored, disc.CanCollide, disc.CanTouch, disc.CanQuery, disc.CastShadow = true, false, false, false, false
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.Neon
	disc.Color = RED
	disc.Transparency = 0.55
	disc.Size = Vector3.new(0.1, radius * 2, radius * 2)
	disc.CFrame = CFrame.new(g + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Parent = cam
	local top = Instance.new("Part")
	top.Name = "SOPFlopDangerRim"
	top.Anchored, top.CanCollide, top.CanTouch, top.CanQuery, top.CastShadow = true, false, false, false, false
	top.Transparency = 1
	top.Size = Vector3.new(radius * 2, 0.05, radius * 2)
	top.CFrame = CFrame.new(g + Vector3.new(0, 0.14, 0))
	top.Parent = cam
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 14
	sg.LightInfluence = 0
	sg.Brightness = 2
	sg.Adornee = top
	sg.Parent = top
	local function ring(name, scale, thick, tr)
		local f = Instance.new("Frame")
		f.Name = name
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(scale, scale)
		f.BackgroundTransparency = 1
		f.Parent = sg
		local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = f
		local s = Instance.new("UIStroke") s.Color = RED s.Thickness = thick s.Transparency = tr s.Parent = f
		return f, s
	end
	local _, rimS = ring("Rim", 1, 10, 0)
	local closing = ring("Closing", 1, 7, 0.15)
	local dot = Instance.new("Frame") -- the bullseye where his belly lands
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromScale(0.12, 0.12)
	dot.BackgroundColor3 = RED
	dot.BackgroundTransparency = 0.25
	dot.Parent = sg
	local dc = Instance.new("UICorner") dc.CornerRadius = UDim.new(0.5, 0) dc.Parent = dot
	if not grounded then disc.Transparency = 0.75 end
	local t0 = os.clock()
	local d = { parts = { disc, top } }
	dangerOf[caster] = d
	d.conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t >= life or not disc.Parent then clearDanger(caster) return end
		local pulse = 0.5 + 0.5 * math.sin(t * 14)
		disc.Transparency = (grounded and 0.5 or 0.72) + 0.22 * pulse
		rimS.Transparency = 0.25 * pulse
		local k = math.clamp(1 - t / life, 0.08, 1)
		closing.Size = UDim2.fromScale(k, k)
	end)
	game:GetService("Debris"):AddItem(disc, life + 1)
	game:GetService("Debris"):AddItem(top, life + 1)
end
task.spawn(function()
	local ev = RS:WaitForChild("BellyFlopCast", 30)
	if not ev or not ev:IsA("RemoteEvent") then return end
	ev.OnClientEvent:Connect(function(caster, _, land, _, windup, air, radius, ground)
		if caster == player or typeof(land) ~= "Vector3" then return end -- the Tank himself: nothing red
		local g = typeof(ground) == "Vector3" and ground or (land - Vector3.new(0, 3, 0))
		radius = (type(radius) == "number" and radius > 0) and radius or 10
		local life = math.clamp((type(windup) == "number" and windup or 0.35) + (type(air) == "number" and air or 1.6), 0.3, 4)
		pcall(dangerCircle, caster, g, radius, life, typeof(ground) == "Vector3")
	end)
	local imp = RS:WaitForChild("BellyFlopImpact", 30)
	if imp and imp:IsA("RemoteEvent") then
		imp.OnClientEvent:Connect(function(_, _, caster) if caster ~= nil then clearDanger(caster) end end)
	end
	Players.PlayerRemoving:Connect(clearDanger)
end)
