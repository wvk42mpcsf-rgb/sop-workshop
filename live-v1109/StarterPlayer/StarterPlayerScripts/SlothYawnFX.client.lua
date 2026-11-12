-- SlothYawnFX (task d4ad5080, Oct 23 2026; the owner: "improve visuals"): the Sloth's YAWN wave, drawn on every screen so it rolls
-- smoothly. In the real game (v451-v454) the old server rings read as a small white puff. Now: a big cartoony lilac wave rolls
-- out across the whole 90 studs of the 35 degree cone (the exact area that shoves), with a white foam crest curling forward,
-- sleepy puffs left behind it, a ground shock ring, a giant "YAWN!" pop over the Sloth, a camera kick for him and for anyone
-- the wave rolls over, and "Zzz" over everyone it hits. Looks only: the shove itself is still KitAbilityHandler's.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("SlothFX", 30)
if not ev then return end

local RANGE, CONE, SPEED = 90, 35, 80
local BODY = Color3.fromRGB(176, 132, 255)
local DEEP = Color3.fromRGB(120, 70, 230)
local FOAM = Color3.fromRGB(246, 238, 255)
local N = 15

local function folder()
	local f = workspace:FindFirstChild("SlothYawnLocal")
	if not f then f = Instance.new("Folder") f.Name = "SlothYawnLocal" f.Parent = workspace end
	return f
end
local function part(shape, col, mat, transp)
	local p = Instance.new("Part") p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Shape = shape or Enum.PartType.Ball p.Color = col p.Material = mat or Enum.Material.SmoothPlastic p.Transparency = transp or 0
	p.Size = Vector3.new(1, 1, 1) p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder()
	return p
end
local function __sopMotionOff() -- v97x (assistant bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function shake(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "SlothYawnShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 2, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m * 0.6)) end
	end)
end
local fovBase, fovUntil = nil, 0 -- two kicks close together must go back to the real FOV, not the raised one
local function fovKick(add, dur)
	if __sopMotionOff() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local base = (os.clock() < fovUntil and fovBase) or cam.FieldOfView
	fovBase, fovUntil = base, math.max(fovUntil, os.clock() + dur + 0.1)
	local tw = TweenService:Create(cam, TweenInfo.new(dur * 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base + add })
	tw:Play()
	task.delay(dur * 0.3, function()
		if cam.Parent then TweenService:Create(cam, TweenInfo.new(dur * 0.7, Enum.EasingStyle.Quad), { FieldOfView = base }):Play() end
	end)
end
local function popText(adornee, text, col, studs, life, rise)
	local bb = Instance.new("BillboardGui") bb.Name = "SlothPop" bb.Adornee = adornee bb.AlwaysOnTop = true bb.LightInfluence = 0
	bb.Size = UDim2.fromScale(0, 0) bb.StudsOffset = Vector3.new(0, 4, 0) bb.MaxDistance = 400 bb.Parent = folder()
	local t = Instance.new("TextLabel") t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.Font = Enum.Font.FredokaOne
	t.Text = text t.TextScaled = true t.TextColor3 = col t.TextStrokeColor3 = Color3.fromRGB(40, 16, 80) t.TextStrokeTransparency = 0 t.Rotation = -8 t.Parent = bb
	local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(40, 16, 80) st.Thickness = 3 st.Parent = t
	local w, h = studs, studs * 0.42
	TweenService:Create(bb, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(w * 1.2, h * 1.2) }):Play()
	task.delay(0.22, function() if bb.Parent then TweenService:Create(bb, TweenInfo.new(0.15), { Size = UDim2.fromScale(w, h) }):Play() end end)
	task.delay(life * 0.55, function()
		if not bb.Parent then return end
		TweenService:Create(bb, TweenInfo.new(life * 0.45), { StudsOffset = Vector3.new(0, 4 + rise, 0) }):Play()
		TweenService:Create(t, TweenInfo.new(life * 0.45), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(st, TweenInfo.new(life * 0.45), { Transparency = 1 }):Play()
	end)
	task.delay(life + 0.05, function() bb:Destroy() end)
end
local function myRoot()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function yawn(char, pos, dir)
	dir = Vector3.new(dir.X, 0, dir.Z)
	dir = dir.Magnitude > 0.05 and dir.Unit or Vector3.new(0, 0, -1)
	local right = dir:Cross(Vector3.yAxis).Unit
	local half = math.rad(CONE / 2)
	local feetY = pos.Y - 2.6
	local mine = (char == player.Character)
	-- the Sloth's own screen: a big kick as he lets the yawn out
	if mine then shake(2.6, 0.5) fovKick(9, 0.6) end
	-- giant YAWN! over his head
	local head = char and char:FindFirstChild("Head") or (char and char:FindFirstChild("HumanoidRootPart"))
	if mine then
		-- his own camera sits at his head: the pop goes up in front of him where he can see it
		local a = part(Enum.PartType.Block, BODY, Enum.Material.SmoothPlastic, 1)
		a.Size = Vector3.new(0.2, 0.2, 0.2) a.CFrame = CFrame.new(pos + dir * 14 + Vector3.new(0, 3, 0))
		popText(a, "YAWN!", Color3.fromRGB(214, 190, 255), 16, 1.3, 5)
		task.delay(1.5, function() a:Destroy() end)
	elseif head then popText(head, "YAWN!", Color3.fromRGB(214, 190, 255), 14, 1.3, 5) end
	-- ground shock ring at his feet + a mouth burst
	local ring = part(Enum.PartType.Cylinder, BODY, Enum.Material.Neon, 0.15)
	ring.Size = Vector3.new(0.3, 4, 4) ring.CFrame = CFrame.new(pos.X, feetY + 0.2, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, 34, 34), Transparency = 1 }):Play()
	task.delay(0.6, function() ring:Destroy() end)
	local burst = part(Enum.PartType.Ball, FOAM, Enum.Material.Neon, 0.1)
	burst.Size = Vector3.new(3, 3, 3) burst.CFrame = CFrame.new(pos + dir * 2.5 + Vector3.new(0, 1, 0))
	TweenService:Create(burst, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(12, 12, 12), Transparency = 1 }):Play()
	task.delay(0.4, function() burst:Destroy() end)

	-- the wave: N columns along the arc of the cone; each column = a lilac body ball, a deep base ball and a foam crest that curls over
	local cols = {}
	for i = 1, N do
		local a = -half + (i - 1) / (N - 1) * 2 * half
		local c = { a = a, ph = math.random() * math.pi * 2 }
		c.base = part(Enum.PartType.Ball, DEEP, Enum.Material.SmoothPlastic, 0.05)
		c.body = part(Enum.PartType.Ball, BODY, Enum.Material.SmoothPlastic, 0)
		c.foam = part(Enum.PartType.Ball, FOAM, Enum.Material.SmoothPlastic, 0)
		c.tail = part(Enum.PartType.Ball, BODY, Enum.Material.SmoothPlastic, 0.35)
		table.insert(cols, c)
	end
	-- the middle column carries a sleepy cloud emitter: puffs left behind as the wave rolls (the swept area)
	local emitters = {}
	for _, i in ipairs({ 2, 5, 8, 11, 14 }) do
		local e = Instance.new("ParticleEmitter") e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(BODY, FOAM) e.LightEmission = 0 e.LightInfluence = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 9) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.7, 1.1) e.Rate = 26 e.Speed = NumberRange.new(1, 4) e.SpreadAngle = Vector2.new(40, 40)
		e.Parent = cols[i].body
		table.insert(emitters, e)
	end
	-- a big "YAAAWN" riding the middle of the wave
	local rideAnchor = cols[math.ceil(N / 2)].foam
	popText(rideAnchor, "~ YAAAWN ~", Color3.fromRGB(236, 224, 255), 26, RANGE / SPEED + 0.3, 2)

	-- who on my screen should feel it pass: me, if the wave rolls over me
	local kickAt = nil
	local r = myRoot()
	if r and not mine then
		local d = r.Position - pos
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude < RANGE + 4 and math.abs(d.Y) < 40 and fl.Magnitude > 0.5 and fl.Unit:Dot(dir) >= math.cos(half + math.rad(4)) then
			kickAt = fl.Magnitude / SPEED
		elseif (r.Position - pos).Magnitude < 40 then
			shake(1.0, 0.35)
		end
	end

	local t0 = os.clock()
	local LIFE = RANGE / SPEED
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local u = math.clamp(t / LIFE, 0, 1)
		local d = 3 + (RANGE - 3) * (1 - (1 - u) ^ 1.35) -- quick start, keeps rolling to the far end
		if kickAt and t >= kickAt then kickAt = nil shake(2.6, 0.5) end -- (no FOV punch here: it could overlap their own blessing's FOV punch and leave the FOV raised)
		local grow = 0.35 + 0.65 * math.min(1, d / 35)
		local HOLD = 0.5 -- after it reaches the far end the crest crashes down and the wave melts away (look only)
		local fade = t <= LIFE and 0 or math.clamp((t - LIFE) / HOLD, 0, 1)
		local crash = fade
		local spacing = 2 * d * math.tan(half) / (N - 1)
		local sz = math.max(5.5, spacing * 1.9) * grow
		local hgt = 13 * grow
		for _, c in ipairs(cols) do
			local fd = (dir * math.cos(c.a) + right * math.sin(c.a)).Unit
			local wob = math.sin(t * 9 + c.ph) * 0.6
			local p0 = Vector3.new(pos.X, feetY, pos.Z) + fd * d
			c.base.Size = Vector3.new(sz * 1.25, sz * 0.75, sz * 1.25)
			c.base.CFrame = CFrame.lookAt(p0 + Vector3.new(0, sz * 0.25, 0) - fd * sz * 0.2, p0 + fd)
			c.body.Size = Vector3.new(sz, hgt, sz)
			c.body.CFrame = CFrame.lookAt(p0 + Vector3.new(0, hgt * 0.45 + wob, 0), p0 + fd)
			-- the crest curls forward over the top: a rolling circle in the vertical plane of the column
			local ang = t * 7 + c.ph
			local cr = sz * 0.28
			c.foam.Size = Vector3.new(sz * 0.72, sz * 0.72, sz * 0.72) * (1 + crash * 0.8)
			c.foam.CFrame = CFrame.new(p0 + Vector3.new(0, hgt * (0.86 - crash * 0.6) + math.cos(ang) * cr * 0.5, 0) + fd * (sz * 0.18 + math.sin(ang) * cr + crash * sz * 0.9))
			-- a long swell trailing behind the crest so it reads as one rolling wave, not a row of balls
			local tl = math.min(d, 6 + 16 * grow)
			c.tail.Size = Vector3.new(sz * 1.1, hgt * 0.55, tl)
			c.tail.CFrame = CFrame.lookAt(p0 - fd * tl * 0.45 + Vector3.new(0, hgt * 0.22, 0), p0 + fd * 50 + Vector3.new(0, hgt * 0.22, 0))
			c.tail.Transparency = 0.35 + 0.65 * fade
			c.base.Transparency = 0.05 + 0.95 * fade
			c.body.Transparency = 0.95 * fade
			c.foam.Transparency = 0.95 * fade
		end
		if t >= LIFE + 0.5 then
			conn:Disconnect()
			for _, e in ipairs(emitters) do e.Enabled = false end
			for _, c in ipairs(cols) do c.base:Destroy() c.foam:Destroy() c.tail:Destroy() c.body.Transparency = 1 end
			task.delay(1.2, function() for _, c in ipairs(cols) do c.body:Destroy() end end)
		elseif t > LIFE then
			for _, e in ipairs(emitters) do e.Rate = 0 end
		end
	end)
	-- safety: everything gone even if the frame loop stops (character reset, etc.)
	task.delay(LIFE + 3, function()
		if conn.Connected then conn:Disconnect() end
		for _, c in ipairs(cols) do for _, k in ipairs({ "base", "body", "foam", "tail" }) do if c[k] and c[k].Parent then c[k]:Destroy() end end end
	end)
end

ev.OnClientEvent:Connect(function(what, a, b, c)
	if what == "yawn" and typeof(b) == "Vector3" and typeof(c) == "Vector3" then
		pcall(yawn, a, b, c)
	elseif what == "hit" and typeof(a) == "Instance" then
		local root = a:FindFirstChild("HumanoidRootPart") or a:FindFirstChild("Head")
		if root then pcall(popText, root, "Zzz...", Color3.fromRGB(214, 190, 255), 6, 1.6, 3) end
	end
end)
