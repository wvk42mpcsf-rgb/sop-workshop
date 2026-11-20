-- Neo3D (assistant, Nov 3 2026, cutscenes v8): the in-ENGINE cutscene runner (Sol's RNG method). A scene module returns
-- { mode = "2D", key, blessing, rarity, T, hue, CUES, sfx, build(W), frame(W, t), events = optional }. Played by
-- StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> scene.play2D -> Neo3D.play): the screen starts black, the camera is
-- moved to a PRIVATE stage built here at run time (client-side parts far from the map, inside a gradient sky box, so the round, the
-- lobby and other players are never touched), the scene animates Neon parts, ParticleEmitters (Roblox's built-in textures only),
-- Beams, Bloom/ColorCorrection/Blur and screen TextLabels on a timeline, then a white flash hands over to Neo.reveal (the existing
-- reveal: 3D avatar + rarity + click to continue, untouched). Everything it changes (camera, Lighting, post effects) is recorded on the
-- player's state so the shared restore puts it back exactly on close / abort. No uploads: no asset ids except the scene's sounds.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local Neo3D = {}
local STAGE = Vector3.new(-9400, 4200, -9400) -- far from the map and from the other cutscene stages; local to this client

local function setL(st, k, v)
	local ok, was = pcall(function() return Lighting[k] end)
	if ok then
		if st.light[k] == nil then st.light[k] = was end
		pcall(function() Lighting[k] = v end)
	end
end
local function off(st, o, prop, v)
	local ok, was = pcall(function() return o[prop] end)
	if ok and was ~= v then
		table.insert(st.effectsOff, { o = o, prop = prop, was = was })
		pcall(function() o[prop] = v end)
	end
end

function Neo3D.play(ctx, S)
	local st, root = ctx.st, ctx.root
	local info = st.info or {}
	local blessing = info.blessing or S.blessing
	local K = require(script.Parent:WaitForChild("V8Kit", 5))
	local Neo = require(script.Parent:WaitForChild("Neo", 5))
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = 0

	-- ---------- the private stage ----------
	local world = Instance.new("Model")
	world.Name = "SOPCutsceneV8Stage"
	world.Parent = workspace
	st.world = world
	local cam = workspace.CurrentCamera
	st.cam = { ctype = cam.CameraType, subject = cam.CameraSubject, fov = cam.FieldOfView, cf = cam.CFrame }
	st.light = st.light or {}
	st.effectsOff = st.effectsOff or {}
	st.trash = st.trash or {}
	setL(st, "Brightness", 0)
	setL(st, "Ambient", Color3.new(0, 0, 0))
	setL(st, "OutdoorAmbient", Color3.new(0, 0, 0))
	setL(st, "ExposureCompensation", 0)
	setL(st, "FogStart", 100000)
	setL(st, "FogEnd", 100000)
	setL(st, "EnvironmentDiffuseScale", 0)
	setL(st, "EnvironmentSpecularScale", 0)
	setL(st, "ColorShift_Top", Color3.new(0, 0, 0))
	setL(st, "ColorShift_Bottom", Color3.new(0, 0, 0))
	for _, e in ipairs(Lighting:GetChildren()) do
		if e:IsA("PostEffect") then off(st, e, "Enabled", false)
		elseif e:IsA("Atmosphere") then off(st, e, "Density", 0) off(st, e, "Haze", 0) off(st, e, "Glare", 0)
		elseif e:IsA("Sky") then off(st, e, "CelestialBodiesShown", false) off(st, e, "StarCount", 0) end
	end
	pcall(function() local cl = workspace.Terrain:FindFirstChildOfClass("Clouds") if cl then off(st, cl, "Enabled", false) end end)
	-- the game's own camera post effects (if any) are off too
	for _, e in ipairs(cam:GetChildren()) do if e:IsA("PostEffect") then off(st, e, "Enabled", false) end end

	local W = { K = K, C = CFrame.new(STAGE), world = world, vh = 720, vw = 1280, reduced = Players.LocalPlayer:GetAttribute("ReducedMotion") == true }
	local function new(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props or {}) do
			local ok, err = pcall(function() o[k] = v end)
			if not ok then warn("[Neo3D] " .. class .. "." .. tostring(k) .. ": " .. tostring(err)) end
		end
		o.Parent = parent
		return o
	end
	W.new = new
	W.bloom = new("BloomEffect", { Name = "SOPV8Bloom", Intensity = 1, Size = 24, Threshold = 0.9 }, cam)
	W.cc = new("ColorCorrectionEffect", { Name = "SOPV8CC", Brightness = 0, Contrast = 0.1, Saturation = 0.1, TintColor = Color3.new(1, 1, 1) }, cam)
	W.blur = new("BlurEffect", { Name = "SOPV8Blur", Size = 0 }, cam)
	for _, o in ipairs({ W.bloom, W.cc, W.blur }) do table.insert(st.trash, o) end
	-- the screen layer: full-bleed, above the world, under the reveal
	local gui = new("Frame", { Name = "V8Screen", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10,
		ClipsDescendants = true }, root)
	W.gui = gui
	local camCF, fov, shake = W.C * CFrame.new(0, 0, 30), 70, 0
	function W.cam(cf, f) camCF = cf if f then fov = f end end
	function W.shake(k) shake = k end
	local events = {}
	function W.at(t, fn) table.insert(events, { t = t, fn = fn }) end
	local function viewport()
		local c = workspace.CurrentCamera
		local v = c and c.ViewportSize or Vector2.new(1280, 720)
		W.vw, W.vh = v.X, v.Y
	end
	viewport()

	local ok, err = pcall(S.build, W)
	if not ok then warn("[Neo3D] build " .. tostring(err)) end
	table.sort(events, function(a, b) return a.t < b.t end)
	if st.done then return end
	-- the scene's first frame is posed before the black lifts (no pop)
	pcall(S.frame, W, 0)
	root.BackgroundTransparency = 1

	local t0 = os.clock()
	local ended = false
	local trk = st.bank and st.bank.s and st.bank.s.track
	if trk then pcall(function() trk.TimePosition = S.trackFrom or 0 trk:Play() end) end
	local sfxFired, cueFired, evI = {}, {}, 1
	-- v95x SKIP: jump straight to the reveal (the engine calls st.skip on a tap / click / A / B)
	st.skip = function()
		if ended or st.done then return end
		t0 = os.clock() - S.T
		if trk then pcall(function() trk:Stop() end) end
	end
	RunService:BindToRenderStep("SOPBlessingCutscene", Enum.RenderPriority.Camera.Value + 5, function()
		if st.done or ended then return end
		local t = os.clock() - t0
		viewport()
		while events[evI] and events[evI].t <= t do
			local e = events[evI]
			evI += 1
			local ok2, err2 = pcall(e.fn, t)
			if not ok2 then warn("[Neo3D] event " .. tostring(err2)) end
		end
		-- the score: the scene's approved track, re-cut at scene times (S.cues = { { at, pos } })
		if trk and S.cues then
			for ci, c in ipairs(S.cues) do
				if not cueFired[ci] and t >= c.at then cueFired[ci] = true pcall(function() trk.TimePosition = c.pos end) end
			end
		end
		-- layered one-shots (existing game / Roblox library sound ids from the scene's bank)
		if S.sfx and st.bank and st.bank.s then
			for si, c in ipairs(S.sfx) do
				if not sfxFired[si] and t >= c.at then
					sfxFired[si] = true
					local src = st.bank.s[c.key]
					if src then pcall(function()
						local s = src:Clone() s.Looped = false
						if c.vol then s.Volume = c.vol end
						if c.pitch then s.PlaybackSpeed = c.pitch end
						if c.from then s.TimePosition = c.from end
						s.Parent = src.Parent s:Play()
						task.delay(c.life or 8, function() pcall(function() s:Destroy() end) end)
					end) end
				end
			end
		end
		if t >= S.T then
			ended = true
			st.skip = nil
			pcall(function() RunService:UnbindFromRenderStep("SOPBlessingCutscene") end)
			pcall(function() gui:Destroy() end)
			-- the stage goes now (the reveal is fully opaque); camera / Lighting / effects go back on close via the shared restore
			pcall(function() world:Destroy() end)
			st.world = nil
			Neo.reveal(ctx, blessing, info.rarity or S.rarity, S.hue or { 1, 1, 1 }, function() ctx.close() end)
			return
		end
		local ok3, err3 = pcall(S.frame, W, t)
		if not ok3 then warn("[Neo3D] " .. tostring(err3)) end
		local c = workspace.CurrentCamera
		if c then
			c.CameraType = Enum.CameraType.Scriptable
			local sh = CFrame.new()
			if shake > 0.001 then
				local k = shake * (W.reduced and 0.3 or 1)
				sh = CFrame.Angles(math.noise(t * 31, 1.7) * 0.05 * k, math.noise(t * 29, 5.3) * 0.05 * k, math.noise(t * 23, 9.1) * 0.03 * k)
					* CFrame.new(math.noise(t * 37, 2.2) * 0.3 * k, math.noise(t * 41, 7.7) * 0.3 * k, 0)
			end
			c.CFrame = camCF * sh
			c.FieldOfView = fov
		end
	end)
end

return Neo3D
