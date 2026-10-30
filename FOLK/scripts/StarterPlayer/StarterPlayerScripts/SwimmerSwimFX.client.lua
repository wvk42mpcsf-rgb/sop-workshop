-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.SwimmerSwimFX (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SwimmerSwimFX (task d4ad5080, Oct 23 2026; the owner 3:46 PM: "realistic swimming VFX while she is in the water, visible to other
-- players"). Drawn by EVERY client for EVERY Swimmer in the water (the same code runs for your own Swimmer and for everyone
-- else's), from what the server already replicates (where she is, her blessing), so other players see exactly what she sees.
-- * Swimming (moving): front crawl - body flat at the surface facing the way she moves, arms windmilling over the water and
--   pulling under, a flutter kick, body roll, head turning to breathe every other stroke; a hand splash + spray off each stroke,
--   a white bow wave at her head, a foam wake trail behind her, ripple rings and little bubbles.
-- * Still: treading water - upright with her head out, sculling arms, eggbeater legs, a gentle bob and slow ripple rings.
-- Looks only: the body pose is set on each client's own copy of her joints (Motor6D.Transform, after the Animator, every frame);
-- nothing about where she really is, the water meter or drowning changes. WaterDeath / WaterImmune / WaterFX are untouched.
-- Off while she dashes (SwimmerDash), drowns, dies or leaves the water.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local FOAM = Color3.fromRGB(240, 250, 255)
local AQUA = Color3.fromRGB(110, 205, 255)
local TEX = { drop = "rbxassetid://102205518711597", bubble = "rbxassetid://81434648127336", spray = "rbxassetid://74946196921889" }
local SPLASH_SND = "rbxassetid://9113263647"
local STROKE = 1.15 -- seconds per full arm cycle (each arm), so a hand enters the water every ~0.58 s
local MOVE_SPEED = 3 -- studs/s: above this she swims, below it she treads water

local folder = Instance.new("Folder") folder.Name = "SwimmerSwimLocal" folder.Parent = workspace
local rayP = RaycastParams.new() rayP.FilterType = Enum.RaycastFilterType.Include rayP.FilterDescendantsInstances = { workspace.Terrain } rayP.IgnoreWater = false

local function fxPart(name, shape, col, transp)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Shape = shape or Enum.PartType.Block p.Material = Enum.Material.SmoothPlastic p.Color = col or FOAM p.Transparency = transp or 0
	p.Size = Vector3.new(1, 1, 1) p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth p.Parent = folder
	return p
end
local function emitter(parent, tex, col, size, life, speed, spread, accel)
	local e = Instance.new("ParticleEmitter") e.Texture = tex e.Color = ColorSequence.new(col)
	e.Size = size e.Lifetime = life e.Speed = speed e.SpreadAngle = spread e.Acceleration = accel or Vector3.zero
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Rate = 0 e.LightEmission = 0.3 e.Parent = parent
	return e
end
local function ripple(pos, r0, r1, life, transp)
	local p = fxPart("Ripple", Enum.PartType.Cylinder, FOAM, transp or 0.45)
	p.Size = Vector3.new(0.12, r0, r0) p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	TweenService:Create(p, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.12, r1, r1), Transparency = 1 }):Play()
	Debris:AddItem(p, life + 0.05)
end

local states = {} -- [Model] = state
local function surfaceAt(st, root)
	local now = os.clock()
	if st.sy and now - st.syT < 0.5 then return st.sy end
	st.syT = now
	local o = root.Position + Vector3.new(0, 25, 0)
	local hit = workspace:Raycast(o, Vector3.new(0, -60, 0), rayP)
	-- the sea is terrain water with its surface at y = -1 (WaterDeath's WATER_Y); use that if the ray finds no water
	st.sy = (hit and hit.Material == Enum.Material.Water) and hit.Position.Y or -1
	return st.sy
end
local JOINTS = { RootJoint = "HumanoidRootPart", Neck = "Torso", ["Left Shoulder"] = "Torso", ["Right Shoulder"] = "Torso", ["Left Hip"] = "Torso", ["Right Hip"] = "Torso" }
local function findJoints(st, char)
	-- looked up again each time she goes in: a blessing morph swaps her body parts (and joints) after she spawned
	st.joints = {}
	for n, parentName in pairs(JOINTS) do
		local par = char:FindFirstChild(parentName)
		local j = par and par:FindFirstChild(n)
		if j and j:IsA("Motor6D") then st.joints[n] = j end
	end
end
local function newState(char)
	local st = { char = char, t = 0, alpha = 0, dir = nil, lastStroke = 0, lastRipple = 0, strokeN = 0, joints = {} }
	return st
end
local function buildFX(st)
	if st.wake then return end
	st.wake = fxPart("SwimWake", Enum.PartType.Block, FOAM, 1)
	st.wake.Size = Vector3.new(0.2, 0.2, 0.2)
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(-1.1, 0, 0) a0.Parent = st.wake
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(1.1, 0, 0) a1.Parent = st.wake
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Color = ColorSequence.new(FOAM, AQUA)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.4) })
	tr.Lifetime = 1.3 tr.MinLength = 0.1 tr.FaceCamera = false tr.LightEmission = 0.2 tr.Enabled = false tr.Parent = st.wake
	st.trail = tr
	st.bowL = fxPart("SwimBow", Enum.PartType.Block, FOAM, 1) st.bowR = fxPart("SwimBow", Enum.PartType.Block, FOAM, 1)
	st.bowC = fxPart("SwimBowCap", Enum.PartType.Cylinder, FOAM, 1)
	st.splash = fxPart("SwimSplash", Enum.PartType.Block, FOAM, 1) st.splash.Size = Vector3.new(0.2, 0.2, 0.2)
	st.drops = emitter(st.splash, TEX.drop, AQUA, NumberSequence.new(0.35, 0.1), NumberRange.new(0.35, 0.6), NumberRange.new(9, 15), Vector2.new(25, 25), Vector3.new(0, -45, 0))
	st.drops.EmissionDirection = Enum.NormalId.Top
	st.spray = emitter(st.splash, TEX.spray, FOAM, NumberSequence.new(0.9, 2.2), NumberRange.new(0.3, 0.45), NumberRange.new(3, 6), Vector2.new(60, 60), Vector3.new(0, -12, 0))
	st.spray.EmissionDirection = Enum.NormalId.Top
	st.bubbleP = fxPart("SwimBubbles", Enum.PartType.Block, FOAM, 1) st.bubbleP.Size = Vector3.new(1.5, 0.5, 1.5)
	st.bubbles = emitter(st.bubbleP, TEX.bubble, Color3.fromRGB(220, 245, 255), NumberSequence.new(0.25, 0.45), NumberRange.new(0.6, 1), NumberRange.new(2, 4), Vector2.new(30, 30), Vector3.new(0, 4, 0))
	st.bubbles.EmissionDirection = Enum.NormalId.Top st.bubbles.Rate = 6
	local s = Instance.new("Sound") s.SoundId = SPLASH_SND s.Volume = 0.18 s.RollOffMaxDistance = 70 s.Parent = st.splash
	st.snd = s
end
local function dropFX(st)
	if not st.wake then return end
	for _, k in ipairs({ "bowL", "bowR", "bowC", "splash", "bubbleP" }) do if st[k] then st[k]:Destroy() st[k] = nil end end
	local w = st.wake st.wake = nil
	if st.trail then st.trail.Enabled = false st.trail = nil end
	Debris:AddItem(w, 1.5) -- the wake already drawn fades out on its own
end
local function release(st)
	for _, j in pairs(st.joints) do if j.Parent then j.Transform = CFrame.identity end end
end

local function inWater(st, plr, char)
	if plr:GetAttribute("CurrentKit") ~= "Swimmer" then return nil end
	if char:GetAttribute("SwimmerDash") or plr:GetAttribute("Drowning") then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then return nil end
	local sy = surfaceAt(st, root)
	if not sy then return nil end
	local y = root.Position.Y
	if y > sy + 1.0 or y < sy - 9 then return nil end
	return root, sy
end

local function setJoint(j, t) if j and j.Parent then j.Transform = t end end
local function poseTorso(st, root, D)
	local rj = st.joints.RootJoint
	if not rj then return end
	-- Part1 = Part0 * C0 * Transform * C1^-1  =>  Transform = (Part0 * C0)^-1 * D * C1
	local T = (root.CFrame * rj.C0):Inverse() * D * rj.C1
	setJoint(rj, CFrame.identity:Lerp(T, st.alpha))
end
local function lerpT(st, t) return CFrame.identity:Lerp(t, st.alpha) end

local function step(dt)
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		if char then
			local st = states[char]
			if not st then st = newState(char) states[char] = st end
			local root, sy = inWater(st, plr, char)
			if root then
				if st.alpha == 0 or not (st.joints.RootJoint and st.joints.RootJoint.Parent) then
					findJoints(st, char)
					if plr == Players.LocalPlayer then local n = 0 for _ in pairs(st.joints) do n += 1 end print(string.format("[SwimmerSwimFX] in the water: %d joints, surface %.1f, y %.1f", n, sy, root.Position.Y)) end
				end
				st.alpha = math.min(1, st.alpha + dt / 0.25)
				st.t += dt
				buildFX(st)
				local v = root.AssemblyLinearVelocity
				local flat = Vector3.new(v.X, 0, v.Z)
				local speed = flat.Magnitude
				local hum = char:FindFirstChildOfClass("Humanoid")
				if speed < 0.5 and hum and hum.MoveDirection.Magnitude > 0.1 then flat = hum.MoveDirection speed = 0 end
				local want = flat.Magnitude > 0.1 and flat.Unit or (st.dir or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit)
				st.dir = st.dir and (st.dir:Lerp(want, math.min(1, dt * 6))) or want
				if st.dir.Magnitude < 0.05 then st.dir = want end
				st.dir = st.dir.Unit
				local dir = st.dir
				local up = Vector3.yAxis
				local right = dir:Cross(up)
				local swimming = speed > MOVE_SPEED or (hum and hum.MoveDirection.Magnitude > 0.5)
				st.swimK = math.clamp((st.swimK or 0) + (swimming and dt or -dt) / 0.3, 0, 1)
				local k = st.swimK
				local pos = Vector3.new(root.Position.X, sy, root.Position.Z)
				local now = os.clock()
				if k > 0.5 then
					-- FRONT CRAWL
					local p = (st.t / STROKE) % 1
					local roll = math.sin(p * 2 * math.pi) * math.rad(28)
					local D = CFrame.fromMatrix(pos + up * -0.45, right, dir, up) * CFrame.Angles(0, roll, 0)
					poseTorso(st, root, D)
					local aR = math.pi - 2 * math.pi * p
					local aL = math.pi - 2 * math.pi * ((p + 0.5) % 1)
					setJoint(st.joints["Right Shoulder"], lerpT(st, CFrame.Angles(0, 0, aR) * CFrame.Angles(-0.12, 0, 0)))
					setJoint(st.joints["Left Shoulder"], lerpT(st, CFrame.Angles(0, 0, -aL) * CFrame.Angles(-0.12, 0, 0)))
					local kick = math.sin(st.t * 2 * math.pi * 3.2) * 0.38
					setJoint(st.joints["Right Hip"], lerpT(st, CFrame.Angles(0, 0, kick)))
					setJoint(st.joints["Left Hip"], lerpT(st, CFrame.Angles(0, 0, kick)))
					-- head: chin up a little to look ahead, turn to the side to breathe every other stroke
					local breathe = (math.floor(st.t / STROKE) % 2 == 0) and math.max(0, math.sin(p * 2 * math.pi)) or 0
					setJoint(st.joints.Neck, lerpT(st, CFrame.Angles(-0.35, 0, 0) * CFrame.Angles(0, 0, breathe * 1.0)))
					-- a hand enters the water twice per cycle: splash + spray there
					local n = math.floor(st.t / (STROKE / 2))
					if n ~= st.strokeN then
						st.strokeN = n
						local side = (n % 2 == 0) and 1 or -1
						local hand = pos + dir * 3.2 + right * side * 0.9 + up * 0.15
						st.splash.CFrame = CFrame.new(hand)
						st.drops:Emit(10) st.spray:Emit(3)
						pcall(function() st.snd.PlaybackSpeed = 1.5 + math.random() * 0.4 st.snd:Play() end)
						ripple(Vector3.new(hand.X, sy + 0.22, hand.Z), 1, 5, 0.7, 0.4)
					end
					-- bow wave: a white V at her head, longer the faster she goes
					local sp = math.clamp(speed / 20, 0.35, 1.2)
					local head = pos + dir * 2.6 + up * 0.2
					for i, b in ipairs({ st.bowL, st.bowR }) do
						local s = i == 1 and -1 or 1
						local arm = (dir * -1 + right * s * 0.55).Unit
						local len = 2.4 + 3.5 * sp
						b.Size = Vector3.new(0.35, 0.12, len)
						b.CFrame = CFrame.lookAt(head + arm * len / 2, head + arm * len)
						b.Transparency = 0.25
					end
					st.bowC.Size = Vector3.new(0.12, 1.3 + sp, 1.3 + sp) st.bowC.CFrame = CFrame.new(head + dir * 0.4) * CFrame.Angles(0, 0, math.rad(90)) st.bowC.Transparency = 0.2
					st.trail.Enabled = true
					if now - st.lastRipple > 0.4 then st.lastRipple = now ripple(Vector3.new(pos.X, sy + 0.2, pos.Z), 2.5, 9, 0.9, 0.45) end
				else
					-- TREADING WATER
					local bob = math.sin(st.t * 2 * math.pi * 0.7) * 0.22
					local D = CFrame.fromMatrix(pos + up * (-0.85 + bob), right, up, -dir) -- head and shoulders out
					poseTorso(st, root, D)
					local sc = math.sin(st.t * 2 * math.pi * 1.1) * 0.45
					setJoint(st.joints["Right Shoulder"], lerpT(st, CFrame.Angles(-0.95, 0, 0) * CFrame.Angles(0, 0, 0.35 + sc)))
					setJoint(st.joints["Left Shoulder"], lerpT(st, CFrame.Angles(-0.95, 0, 0) * CFrame.Angles(0, 0, -(0.35 + sc))))
					local eg = math.sin(st.t * 2 * math.pi * 1.4) * 0.55
					setJoint(st.joints["Right Hip"], lerpT(st, CFrame.Angles(0, 0, 0.25 + eg)))
					setJoint(st.joints["Left Hip"], lerpT(st, CFrame.Angles(0, 0, -0.25 + eg)))
					setJoint(st.joints.Neck, lerpT(st, CFrame.identity))
					for _, b in ipairs({ st.bowL, st.bowR, st.bowC }) do b.Transparency = 1 end
					st.trail.Enabled = false
					if now - st.lastRipple > 0.75 then st.lastRipple = now ripple(Vector3.new(pos.X, sy + 0.2, pos.Z), 2, 7, 1.3, 0.4) end
					if now - st.lastStroke > 0.9 then st.lastStroke = now st.splash.CFrame = CFrame.new(pos + right * (math.random() < 0.5 and 1.2 or -1.2) + up * 0.1) st.drops:Emit(4) end
				end
				-- her own camera follows the body she sees at the surface (the real root is pinned a few studs under it)
				if plr == Players.LocalPlayer and hum then
					if not st.camBase then st.camBase = hum.CameraOffset end
					local lift = math.clamp((sy + 1.6) - root.Position.Y, 0, 9.5) -- a little above the water so the wake and ripples read
					st.camLift = (st.camLift or 0) + (lift - (st.camLift or 0)) * math.min(1, dt * 8)
					hum.CameraOffset = st.camBase + Vector3.new(0, st.camLift, 0)
				end
				st.wake.CFrame = CFrame.lookAt(Vector3.new(pos.X, sy + 0.24, pos.Z) - dir * 1.5, Vector3.new(pos.X, sy + 0.24, pos.Z) - dir * 0.5)
				st.bubbleP.CFrame = CFrame.new(pos + up * -1.6 - dir * 1.5)
				st.bubbles.Rate = k > 0.5 and 14 or 5
			else
				if st.alpha > 0 then st.alpha = 0 release(st) end -- out of the water: her own animations take over again
				if st.camBase then
					local hum = char:FindFirstChildOfClass("Humanoid")
					if hum then hum.CameraOffset = st.camBase end
					st.camBase, st.camLift = nil, 0
				end
				dropFX(st)
				st.t = 0
				st.dir = nil
			end
		end
	end
	for char, st in pairs(states) do
		if not char.Parent then dropFX(st) states[char] = nil end
	end
end
RunService.Stepped:Connect(function(_, dt)
	local ok, err = pcall(step, dt)
	if not ok and not _G.SOPSwimFXWarned then _G.SOPSwimFXWarned = true warn("[SwimmerSwimFX] " .. tostring(err)) end
end)
