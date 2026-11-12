-- FlashClient (assistant, SOP Test): Flash's own side of her blessing (FlashServer) + (v923) the THUNDERSTRIKE look on every client.
-- v918 "Lightning Dash" (the owner Nov 9: "it's just a dash no cloak"): the v527 cloak screen (yellow edge, "INVISIBLE") is gone.
-- FlashServer says "dashgo" and this script DASHES her (doDash below). On HER screen only: an FOV punch, a shake, a quick white-blue
-- flash and a sky flash (a local brightness pop) as the thunderstorm bolt hits. Anyone else near gets only a small shake.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("FlashEvent", 30)
if not ev then return end
local function __sopMotionOff() -- v97x (assistant bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function fov(d, t)
	if __sopMotionOff() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local base = cam.FieldOfView
	TweenService:Create(cam, TweenInfo.new(0.08), { FieldOfView = base + d }):Play()
	task.delay(0.1, function() TweenService:Create(cam, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base }):Play() end)
end
local function shake(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "FlashShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
local function __sopFlashOff() local p = game:GetService("Players").LocalPlayer return p ~= nil and p:GetAttribute("ScreenFlash") == false end -- v97x: Settings > Screen Flash off
local function flashScreen(alpha)
	if __sopFlashOff() then return end
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui") g.Name = "FlashWhite" g.IgnoreGuiInset = true g.ResetOnSpawn = false g.DisplayOrder = 20
	local f = Instance.new("Frame") f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = Color3.fromRGB(220, 240, 255) f.BackgroundTransparency = alpha or 0.72 f.BorderSizePixel = 0 f.Parent = g
	g.Parent = pg
	TweenService:Create(f, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
	game:GetService("Debris"):AddItem(g, 0.25)
end
-- v918 sky flash, her client only: the world pops bright for a moment and settles (a ColorCorrection of her own, removed after)
local function skyFlash()
	if __sopFlashOff() then return end
	local cc = Instance.new("ColorCorrectionEffect") cc.Name = "FlashSkyPop" cc.Brightness = 0.32 cc.Contrast = 0.15 cc.TintColor = Color3.fromRGB(235, 242, 255)
	cc.Parent = Lighting
	TweenService:Create(cc, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	game:GetService("Debris"):AddItem(cc, 0.45)
end
-- v918 FLASH DASH (the owner Nov 9 12:37-12:44 PM). She zips FLAT the way she is steering (Humanoid.MoveDirection, already flat, so
-- a tilted camera changes nothing; where she faces when there is no input) for exactly `dist` studs at `speed`, facing locked (no
-- spin), gravity held off for the dash + a short hang (works in the air too: a falling dash goes straight across), then she lets go
-- keeping `keep` studs/s (under her walk speed: a clean stop, no slide, no boost). Stops early at a wall or if another player is
-- right in front of her (she never shoves anyone), or if the server says "dashstop" (death, morph, Chronos, round end).
local dashTok = 0
local function stasis(c) return c and (type(c:GetAttribute("ChronosStasis")) == "number" or player:GetAttribute("RoundFrozen") == true) end
local function cleanup(r)
	for _, n in ipairs({ "FlashDashLV", "FlashDashAO", "FlashDashAtt" }) do local o = r:FindFirstChild(n) if o then o:Destroy() end end
end
local function doDash(dist, speed, keep, hang)
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") local h = c and c:FindFirstChildOfClass("Humanoid")
	if not r or not h or h.Health <= 0 or r.Anchored then return end
	dist = typeof(dist) == "number" and dist or 52 speed = typeof(speed) == "number" and speed or 120
	keep = typeof(keep) == "number" and keep or 14 hang = typeof(hang) == "number" and hang or 0.1
	local md = h.MoveDirection
	local dir = Vector3.new(md.X, 0, md.Z)
	if dir.Magnitude < 0.1 then local lv = r.CFrame.LookVector dir = Vector3.new(lv.X, 0, lv.Z) end
	if dir.Magnitude < 0.05 then return end
	dir = dir.Unit
	dashTok += 1
	local tok = dashTok
	cleanup(r)
	local att = Instance.new("Attachment") att.Name = "FlashDashAtt" att.Parent = r
	local lv = Instance.new("LinearVelocity") lv.Name = "FlashDashLV" lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = math.huge lv.VectorVelocity = dir * speed lv.Parent = r
	local ao = Instance.new("AlignOrientation") ao.Name = "FlashDashAO" ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att ao.RigidityEnabled = true ao.CFrame = CFrame.lookAt(Vector3.zero, dir) ao.Parent = r
	local auto = h.AutoRotate
	h.AutoRotate = false
	r.CFrame = CFrame.lookAt(r.Position, r.Position + dir)
	r.AssemblyAngularVelocity = Vector3.zero
	r.AssemblyLinearVelocity = dir * speed
	local op = OverlapParams.new() op.FilterType = Enum.RaycastFilterType.Exclude op.FilterDescendantsInstances = { c }
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = { c } rp.IgnoreWater = true
	local start = r.Position
	local t0, slow = os.clock(), 0
	local hangAt = nil
	local last = r.Position
	while dashTok == tok do
		local dt = RunService.Heartbeat:Wait()
		if dashTok ~= tok or not r.Parent or h.Health <= 0 or player.Character ~= c or stasis(c) or r.Anchored then break end
		local t = os.clock() - t0
		local done = Vector3.new(r.Position.X - start.X, 0, r.Position.Z - start.Z):Dot(dir)
		if not hangAt then
			local leftD = dist - done
			if leftD <= 0.05 or t > dist / speed * 1.8 + 0.1 then
				hangAt = os.clock() lv.VectorVelocity = dir * keep
			else
				-- land exactly on the distance: the last frame slows to what is left
				if leftD < speed * dt * 1.5 then lv.VectorVelocity = dir * math.max(leftD / math.max(dt, 1 / 240), keep) end
				-- another player (or a bot) right in front: stop, never shove
				local blocked = false
				for _, p in ipairs(workspace:GetPartBoundsInRadius(r.Position + dir * 3.2, 2.6, op)) do
					local m = p:FindFirstAncestorOfClass("Model")
					if m and m ~= c and m:FindFirstChildOfClass("Humanoid") then blocked = true break end
				end
				local moved = Vector3.new(r.Position.X - last.X, 0, r.Position.Z - last.Z).Magnitude
				if moved < speed * dt * 0.2 then slow += 1 else slow = 0 end
				-- a wall: stop instead of grinding into it. Nov 9 2026 (task 98ea3ba3): late rounds (pillars closing in, gap ~24) her
				-- flat dash caught the SIDE of the next pillar's rounded capital just under its lip, stopped and she fell. Now if the
				-- top of what she ran into is at most LIFT_MAX studs above her feet (a pillar's lip), she pops up onto that top and the
				-- dash carries on (same distance: it is measured flat). A taller wall, no room on top, or a player still stops her.
				if not blocked then
					local LIFT_MAX = 7.5
					local feet = math.max(3, h.HipHeight + r.Size.Y / 2)
					local hit
					for _, up in ipairs({ 0, 1.2, -(feet * 0.5), -(feet - 0.6) }) do
						local hh = workspace:Raycast(r.Position + Vector3.new(0, up, 0), dir * 3.5, rp)
						if hh and hh.Instance.CanCollide and hh.Normal.Y < 0.7 then hit = hh break end
					end
					local wall = hit ~= nil and math.abs(hit.Normal.Y) < 0.5
					if hit or slow >= 3 then
						local popped = false
						local body = hit and hit.Instance:FindFirstAncestorOfClass("Model")
						if not (body and body:FindFirstChildOfClass("Humanoid")) then
							-- the lip of a pillar is rounded: read the top a few studs in, take the highest flat-ish spot
							local base = hit and Vector3.new(hit.Position.X, 0, hit.Position.Z) or Vector3.new(r.Position.X, 0, r.Position.Z) + dir * 3
							local feetY = r.Position.Y - feet
							local topY
							for _, k in ipairs({ 1.2, 2.5, 4, 5.5 }) do
								local q = base + dir * k
								local tp = workspace:Raycast(Vector3.new(q.X, feetY + LIFT_MAX + 0.6, q.Z), Vector3.new(0, -(LIFT_MAX + 1.2), 0), rp)
								if tp and tp.Instance.CanCollide and tp.Normal.Y > 0.45 then topY = math.max(topY or -math.huge, tp.Position.Y) end
							end
							if topY then
								local lift = topY + 0.3 - feetY
								if lift > 0.15 and lift <= LIFT_MAX then
									local room = true
									local up = r.Position + Vector3.new(0, lift + 0.4, 0)
									for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(up + dir * 1.5), Vector3.new(2.2, feet * 2 - 1.4, 2.2), op)) do
										if p.CanCollide then room = false break end
									end
									if room then r.CFrame = r.CFrame + Vector3.new(0, lift, 0) popped = true slow = 0 end
								end
							end
						end
						if not popped and wall then blocked = true end
					end
				end
				if blocked or slow >= 4 then break end
			end
		elseif os.clock() - hangAt >= hang then
			break
		end
		last = r.Position
	end
	if dashTok ~= tok then return end
	pcall(function() lv:Destroy() ao:Destroy() att:Destroy() end)
	if h.Parent then h.AutoRotate = auto end
	if r.Parent and not r.Anchored then r.AssemblyLinearVelocity = dir * keep r.AssemblyAngularVelocity = Vector3.zero end
	if r.Parent then pcall(function() ev:FireServer("dashend", r.Position) end) end
end
local function stopDash()
	dashTok += 1
	local c = player.Character local r = c and c:FindFirstChild("HumanoidRootPart") local h = c and c:FindFirstChildOfClass("Humanoid")
	if r then cleanup(r) end
	if h then h.AutoRotate = true end
end

-- ===== v923 THUNDERSTRIKE (the owner Nov 9 12:45 PM: "a big thunderstorms lighting vfx" ... "Thunderstike* work hard on this make it
-- all cool and stuff"). Drawn on EVERY client from FlashServer's "storm" / "stormland" (local parts, nothing replicates, all gone
-- in about 1.6 s; ~30 parts at the most per dash, the rest is Beams on Terrain attachments, which cost almost nothing on a phone):
--   start: a THICK jagged bolt cracks down from the sky (white-hot neon core + a wide gold glow + a blue-white haze, 3 forks) and
--          flickers 3 times in ~0.45 s, a sky flash, a white-blue impact flash with a big light, a light column, two shockwave
--          rings, ground cracks, a scorch, sparks + dust, and the thunder.
--   path:  an electric trail on her while she dashes, then crackling jagged arcs along the whole path.
--   land:  a second, shorter bolt onto where she lands, a spark burst, neon shards and a ring.
--   her screen only: shake + a ~0.15 s brightness pulse (the screen flash is in "dashgo" below). Nobody else's screen flashes.
local Debris = game:GetService("Debris")
local Terrain = workspace.Terrain
local fxLocal = Instance.new("Folder") fxLocal.Name = "FlashStormFX" fxLocal.Parent = workspace
local C_CORE = Color3.fromRGB(255, 252, 225)
local C_GOLD = Color3.fromRGB(255, 196, 0)
local C_HAZE = Color3.fromRGB(70, 125, 255)
local C_CLOUD = Color3.fromRGB(58, 62, 82)
local C_BLUE = Color3.fromRGB(205, 225, 255)
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"
local SND = { crack = "rbxassetid://9117982785", thunder = "rbxassetid://9114277757", zap = "rbxassetid://9125980435" } -- (all already in the place)
local rng = Random.new()
local function P(name, size, cf, color, transp, shape, mat)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = mat or Enum.Material.Neon p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxLocal
	return p
end
local function att(pos, life)
	local a = Instance.new("Attachment") a.Parent = Terrain a.Position = pos
	Debris:AddItem(a, life)
	return a
end
local function beam(a0, a1, color, w, life)
	local b = Instance.new("Beam") b.Attachment0 = a0 b.Attachment1 = a1 b.Color = ColorSequence.new(color)
	local hot = color == C_CORE
	b.Width0 = w b.Width1 = w b.FaceCamera = true b.LightEmission = hot and 1 or 0.15 b.LightInfluence = 0 b.Brightness = hot and 2 or 1.2 b.Segments = 1
	b.Transparency = NumberSequence.new(0) b.Parent = a0
	Debris:AddItem(b, life)
	return b
end
local function soundAt(pos, id, vol, pitch, life)
	local a = att(pos, life or 6)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol s.PlaybackSpeed = pitch or 1 s.RollOffMinDistance = 25 s.RollOffMaxDistance = 400
	s.Parent = a s:Play()
end
-- a jagged channel from a to b: midpoint displacement (big kinks high up, small ones near the ground), n points
local function channel(a, b, n, rough)
	local pts = { a }
	for i = 1, n - 1 do
		local u = i / n
		local p = a:Lerp(b, u)
		local k = rough * (0.35 + 0.65 * math.sin(u * math.pi))
		table.insert(pts, p + Vector3.new(rng:NextNumber(-k, k), rng:NextNumber(-k, k) * 0.35, rng:NextNumber(-k, k)))
	end
	table.insert(pts, b)
	return pts
end
-- draw a channel as layers: { neon core parts (optional), beam layers }. Returns a setter vis(alpha 0..1) for the flicker.
local function drawChannel(pts, life, coreW, layers, useParts)
	local parts, beams = {}, {}
	local atts = {}
	for i, p in ipairs(pts) do atts[i] = att(p, life + 0.1) end
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local len = (b - a).Magnitude
		if len > 0.05 then
			if useParts then
				local cf = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2)
				local s = P("StormCore", Vector3.new(coreW, coreW, len + coreW * 0.6), cf, C_CORE, 0)
				Debris:AddItem(s, life + 0.05)
				table.insert(parts, s)
			end
			for _, L in ipairs(layers) do
				local bm = beam(atts[i], atts[i + 1], L[1], L[2], life + 0.05)
				table.insert(beams, { bm, L[3] })
			end
		end
	end
	return function(alpha)
		for _, s in ipairs(parts) do if s.Parent then s.Transparency = 1 - alpha end end
		for _, e in ipairs(beams) do
			local bm, base = e[1], e[2]
			if bm.Parent then bm.Transparency = NumberSequence.new(1 - (1 - base) * alpha) end
		end
	end
end
-- the flicker: on, dim, on, dim, on, then fade (the classic triple re-strike), ~0.45 s
local FLICK = { { 0, 1 }, { 0.055, 0.12 }, { 0.095, 1 }, { 0.16, 0.2 }, { 0.2, 1 }, { 0.27, 0.85 }, { 0.46, 0 } }
local function flicker(setters, scale)
	scale = scale or 1
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = (os.clock() - t0) / scale
		local a = 0
		if t >= FLICK[#FLICK][1] then a = 0
		else
			for i = 1, #FLICK - 1 do
				local k0, k1 = FLICK[i], FLICK[i + 1]
				if t >= k0[1] and t < k1[1] then
					-- the "on" beats snap, the last segment fades smoothly
					if i >= #FLICK - 2 then a = k0[2] + (k1[2] - k0[2]) * ((t - k0[1]) / (k1[1] - k0[1])) else a = k0[2] end
					break
				end
			end
		end
		for _, f in ipairs(setters) do f(a) end
		if t >= FLICK[#FLICK][1] then conn:Disconnect() end
	end)
end
local function bolt(top, ground, opts)
	local setters = {}
	local n = opts.n or 11
	local pts = channel(top, ground, n, opts.rough or 9)
	local life = 0.5 * (opts.scale or 1)
	table.insert(setters, drawChannel(pts, life, opts.coreW or 1.6, {
		{ C_HAZE, opts.hazeW or 18, 0.62 },
		{ C_GOLD, opts.glowW or 7, 0.08 },
		{ C_CORE, (opts.coreW or 1.6) * 1.5, 0 },
	}, true))
	-- forks off the upper and middle kinks, heading down and out
	for k = 1, (opts.forks or 3) do
		local idx = math.clamp(math.floor(n * (0.2 + 0.5 * (k - 1) / math.max(1, (opts.forks or 3) - 1))) + rng:NextInteger(-1, 1), 2, n - 2)
		local from = pts[idx]
		local away = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
		if away.Magnitude < 0.2 then away = Vector3.new(1, 0, 0) end
		local L = (opts.forkLen or 34) * rng:NextNumber(0.7, 1.15)
		local to = from + away.Unit * L * 0.75 + Vector3.new(0, -L * 0.7, 0)
		local fp = channel(from, to, 5, (opts.rough or 9) * 0.55)
		table.insert(setters, drawChannel(fp, life, 0, {
			{ C_GOLD, (opts.glowW or 7) * 0.55, 0.12 },
			{ C_CORE, (opts.coreW or 1.6) * 0.8, 0.05 },
		}, false))
	end
	flicker(setters, opts.scale)
	return pts
end
local function ring(pos, d0, d1, t, color, transp)
	local p = P("StormRing", Vector3.new(0.3, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, transp or 0.05, Enum.PartType.Cylinder)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.05)
end
local function burst(pos, nSpark, speed, dust)
	local holder = P("StormBurst", Vector3.new(1, 1, 1), CFrame.new(pos), C_GOLD, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = SPARK_TEX e.Color = ColorSequence.new(C_CORE, C_GOLD) e.LightEmission = 1 e.LightInfluence = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) }) e.Lifetime = NumberRange.new(0.25, 0.55)
	e.Speed = NumberRange.new(speed * 0.5, speed) e.SpreadAngle = Vector2.new(180, 180) e.Acceleration = Vector3.new(0, -60, 0) e.Drag = 2.5
	e.Rate = 0 e.Parent = holder e:Emit(nSpark)
	if dust then
		local d = Instance.new("ParticleEmitter") d.Texture = SMOKE_TEX d.Color = ColorSequence.new(Color3.fromRGB(150, 155, 170)) d.LightInfluence = 0.6
		d.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 9) })
		d.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		d.Lifetime = NumberRange.new(0.6, 1.0) d.Speed = NumberRange.new(10, 20) d.SpreadAngle = Vector2.new(80, 80) d.EmissionDirection = Enum.NormalId.Top
		d.Drag = 3 d.Rate = 0 d.Parent = holder d:Emit(10)
	end
	Debris:AddItem(holder, 1.2)
end
local function flashBall(pos, d0, d1, t, range, bright, transp)
	local b = P("StormFlash", Vector3.new(d0, d0, d0), CFrame.new(pos), C_BLUE, transp or 0.1, Enum.PartType.Ball)
	local l = Instance.new("PointLight") l.Color = C_BLUE l.Range = range l.Brightness = bright l.Shadows = false l.Parent = b
	TweenService:Create(b, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d1, d1, d1), Transparency = 1 }):Play()
	TweenService:Create(l, TweenInfo.new(t + 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Brightness = 0 }):Play()
	Debris:AddItem(b, t + 0.15)
	return l
end
local function cracks(g, n, len)
	for k = 1, n do
		local ang = (k / n) * math.pi * 2 + rng:NextNumber(0, 0.5)
		local d = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local L = len * rng:NextNumber(0.7, 1.2)
		local pts = { g + Vector3.new(0, 0.25, 0) }
		for i = 1, 3 do
			local side = d:Cross(Vector3.yAxis) * rng:NextNumber(-1.4, 1.4)
			table.insert(pts, g + Vector3.new(0, 0.25, 0) + d * (L * i / 3) + side)
		end
		local set = drawChannel(pts, 1.0, 0, { { C_GOLD, 1.3, 0 }, { C_CORE, 0.45, 0 } }, false)
		local t0 = os.clock()
		local c c = RunService.Heartbeat:Connect(function()
			local u = (os.clock() - t0) / 0.95
			set(math.max(0, 1 - u * u))
			if u >= 1 then c:Disconnect() end
		end)
	end
end
local function scorch(g)
	local s = P("StormScorch", Vector3.new(0.12, 14, 14), CFrame.new(g + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(28, 28, 36), 0.2, Enum.PartType.Cylinder, Enum.Material.SmoothPlastic)
	TweenService:Create(s, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(s, 1.6)
end
local function column(g, h, w)
	local c = P("StormColumn", Vector3.new(h, w, w), CFrame.new(g + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), C_CORE, 0.25, Enum.PartType.Cylinder)
	TweenService:Create(c, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(h, w * 0.15, w * 0.15), Transparency = 1 }):Play()
	Debris:AddItem(c, 0.4)
end
local function shards(g, n)
	for k = 1, n do
		local ang = (k / n) * math.pi * 2 + rng:NextNumber(0, 0.6)
		local d = Vector3.new(math.cos(ang), rng:NextNumber(0.4, 1.0), math.sin(ang)).Unit
		local s = P("StormShard", Vector3.new(0.35, 0.35, 2.2), CFrame.lookAt(g, g + d), (k % 2 == 0) and C_GOLD or C_CORE, 0)
		TweenService:Create(s, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.lookAt(g + d * 9, g + d * 12), Size = Vector3.new(0.1, 0.1, 0.6), Transparency = 1 }):Play()
		Debris:AddItem(s, 0.5)
	end
end
-- the electric trail ON her while she dashes (a Trail between two attachments on her root, client-local, removed after)
local function liveTrail(char)
	local r = char and char:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local a0 = Instance.new("Attachment") a0.Name = "StormTrailA0" a0.Position = Vector3.new(0, 1.6, 0) a0.Parent = r
	local a1 = Instance.new("Attachment") a1.Name = "StormTrailA1" a1.Position = Vector3.new(0, -1.8, 0) a1.Parent = r
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.FaceCamera = true tr.LightEmission = 1 tr.LightInfluence = 0 tr.Brightness = 3
	tr.Color = ColorSequence.new(C_CORE, C_GOLD) tr.Lifetime = 0.35 tr.MinLength = 0.2
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) }) tr.Parent = r
	task.delay(0.8, function() tr.Enabled = false end)
	Debris:AddItem(tr, 1.3) Debris:AddItem(a0, 1.3) Debris:AddItem(a1, 1.3)
end
-- crackle along the dash path: 3 jagged arcs from start to end (beams), flickering out, plus a few small sparks jumping off it
local function pathCrackle(a, b)
	local d = b - a
	local len = d.Magnitude
	if len < 2 then return end
	local setters = {}
	for k = 1, 3 do
		local off = Vector3.new(0, -2.4 + k * 0.8, 0)
		local pts = channel(a + off, b + off, math.clamp(math.floor(len / 4), 6, 14), 2.2)
		table.insert(setters, drawChannel(pts, 0.75, 0, { { C_GOLD, k == 2 and 4 or 2.6, 0.1 }, { C_CORE, k == 2 and 1.1 or 0.7, 0 } }, false))
	end
	-- small arcs hopping off the path
	for k = 1, 4 do
		local p = a:Lerp(b, k / 5) + Vector3.new(0, -0.8, 0)
		local q = p + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-2.5, 3), rng:NextNumber(-4, 4))
		table.insert(setters, drawChannel(channel(p, q, 3, 1.5), 0.75, 0, { { C_GOLD, 1.4, 0.15 }, { C_CORE, 0.45, 0 } }, false))
	end
	flicker(setters, 1.4)
end
local function myScreenPulse()
	local cc = Instance.new("ColorCorrectionEffect") cc.Name = "FlashStormPulse" cc.Brightness = 0.32 cc.Contrast = 0.25 cc.Saturation = -0.15 cc.TintColor = Color3.fromRGB(225, 236, 255)
	cc.Parent = Lighting
	TweenService:Create(cc, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	Debris:AddItem(cc, 0.25)
end
local function storm(who, g)
	local top = g + Vector3.new(rng:NextNumber(-14, 14), 150, rng:NextNumber(-14, 14))
	bolt(top, g + Vector3.new(0, 0.2, 0), { n = 12, rough = 11, coreW = 1.8, glowW = 8, hazeW = 22, forks = 3, forkLen = 38 })
	flashBall(top + Vector3.new(0, 4, 0), 18, 40, 0.4, 120, 8) -- the cloud lit up from inside
	for k = 1, 4 do -- a dark thundercloud blooming where the bolt comes out of the sky
		local ang = k / 4 * math.pi * 2 + rng:NextNumber(0, 0.7)
		local d0 = rng:NextNumber(26, 40)
		local cl = P("StormCloud", Vector3.new(d0, d0 * 0.6, d0), CFrame.new(top + Vector3.new(math.cos(ang) * 16, 8 + rng:NextNumber(-3, 3), math.sin(ang) * 16)), C_CLOUD, 0.15, Enum.PartType.Ball, Enum.Material.SmoothPlastic)
		TweenService:Create(cl, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(d0, d0 * 0.6, d0) * 1.3 }):Play()
		Debris:AddItem(cl, 0.95)
	end
	flashBall(g + Vector3.new(0, 3, 0), 7, 24, 0.35, 70, 14)    -- the impact flash + light burst
	column(g, 26, 8)
	ring(g + Vector3.new(0, 0.2, 0), 3, 40, 0.5, C_GOLD, 0.05)
	ring(g + Vector3.new(0, 0.32, 0), 2, 24, 0.36, C_CORE, 0)
	cracks(g, 6, 9)
	scorch(g)
	burst(g + Vector3.new(0, 1, 0), 40, 34, true)
	soundAt(g, SND.crack, 1.0, 1.0)
	soundAt(g, SND.thunder, 0.9, 1.0, 8)
	local c = who and who.Character
	if c then liveTrail(c) end
end
local function stormLand(who, from, to, hit)
	pathCrackle(from, to)
	local g = hit or to
	local top = g + Vector3.new(rng:NextNumber(-6, 6), 70, rng:NextNumber(-6, 6))
	bolt(top, g + Vector3.new(0, 0.2, 0), { n = 7, rough = 6, coreW = 1.0, glowW = 4.5, hazeW = 11, forks = 2, forkLen = 16, scale = 0.8 })
	flashBall(g + Vector3.new(0, 2.5, 0), 3, 11, 0.25, 40, 9, 0.45)
	ring(g + Vector3.new(0, 0.2, 0), 2, 20, 0.4, C_GOLD, 0.05)
	shards(g + Vector3.new(0, 1, 0), 4)
	burst(g + Vector3.new(0, 1, 0), 30, 26, false)
	soundAt(g, SND.zap, 0.8, 1.15)
end
player.CharacterRemoving:Connect(function() dashTok += 1 end)
ev.OnClientEvent:Connect(function(what, who, a, b, e3, e4)
	if what == "dashgo" and who == player then
		task.spawn(doDash, a, b, e3, e4)
		-- v923: her screen only: an FOV punch, a short hard shake, a quick white-blue flash + a ~0.15 s brightness pulse
		fov(14, 0.45) shake(2.2, 0.32) flashScreen(0.78) myScreenPulse()
	elseif what == "storm" then
		-- v923: everybody sees the 3D thunderstrike (no screen flash and no shake for anyone but her)
		if typeof(a) == "Vector3" then local ok, err = pcall(storm, who, a) if not ok then warn("[FlashClient] storm " .. tostring(err)) end end
	elseif what == "stormland" then
		if typeof(a) == "Vector3" and typeof(b) == "Vector3" then
			local ok, err = pcall(stormLand, who, a, b, typeof(e3) == "Vector3" and e3 or nil)
			if not ok then warn("[FlashClient] stormland " .. tostring(err)) end
		end
	elseif what == "dashstop" and who == player then
		stopDash()
	end
end)
