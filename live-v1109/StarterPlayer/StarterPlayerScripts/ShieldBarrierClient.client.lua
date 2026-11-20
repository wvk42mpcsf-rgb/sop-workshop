-- ShieldBarrierClient (assistant, Nov 12 2026, overnight lead). The OG SHIELD's forward barrier, drawn on every client.
-- the owner's brief (10:24 PM Nov 11): the OG Shield back as a broad translucent barrier (Reinhardt-inspired, original to SOP); raising,
-- blocking, weakening, breaking and lowering must read clearly, with animation, VFX and SFX lined up with the real server action.
-- The SERVER decides everything (MeterItemServer + CombatUtil.barrierBlocks); this script only shows it:
--   character attribute SOPBarrierUp (set/cleared by the server) = the wall is up; the Tool's MeterValue = durability;
--   RemoteEvent ReplicatedStorage.ShieldBarrierFX: ("raise", char, pct) ("block", char, at, power, pct, broke) ("break", char) ("lower", char).
-- The wall: ReplicatedStorage.ShieldBarrierNov12Lib (Blender meshes Glass + Rim + Shard1..3) welded in front of the root.
-- Your own wall turns with your CAMERA while it's up (aim it like you'd aim a hit); bots turn theirs on the server.
-- Feedback per step: RAISE = pop-in (0.16 s back-out) + up-whoosh + rim flash; HOLD = slow shimmer; BLOCK = ripple + sparks at the
-- exact spot the hit met the wall + clang + a tiny shake for the holder; WEAKER = the glass shifts sky-blue -> amber -> red and
-- flickers under 25 %; BREAK = shards burst + crack + pop; LOWER = shrink-out. Low detail keeps the wall, its colour and the sounds.
-- SWITCH: ReplicatedStorage.ShieldBarrierNov12 (BoolValue). false = nothing here runs.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local sw = RS:WaitForChild("ShieldBarrierNov12", 30)
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end
local fxRemote = RS:WaitForChild("ShieldBarrierFX", 30)
local player = Players.LocalPlayer

local TEX = { ring = "rbxassetid://96543115647296", star4 = "rbxassetid://99065666106233", softglow = "rbxassetid://92572439839617",
	burst = "rbxassetid://122297289894991", sparkle = "rbxassetid://112381050041303", smoke = "rbxassetid://96133699881625" }
local SND = { up = "rbxassetid://9116418035", block = "rbxassetid://9119072674", clang = "rbxassetid://9125672562",
	crack = "rbxassetid://9114858583", pop = "rbxassetid://9113263647", whoosh = "rbxassetid://9126229490" }
local C_FULL = Color3.fromRGB(110, 200, 255)
local C_MID = Color3.fromRGB(255, 196, 80)
local C_LOW = Color3.fromRGB(255, 92, 84)
local C_RIM_FLASH = Color3.fromRGB(255, 255, 255)

local function low()
	return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true
end
local fxFolder = Workspace:FindFirstChild("SOPBarrierFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "SOPBarrierFX" fxFolder.Parent = Workspace end

local function sound(id, at, vol, pitch)
	local s = Instance.new("Sound")
	s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMinDistance = 12 s.RollOffMaxDistance = 140
	if typeof(at) == "Vector3" then
		local a = Instance.new("Attachment") a.WorldPosition = at a.Parent = Workspace.Terrain s.Parent = a Debris:AddItem(a, 3)
	elseif typeof(at) == "Instance" then s.Parent = at else s.Parent = Workspace end
	s:Play()
	Debris:AddItem(s, 3)
end
local function tw(o, t, props, style, dir)
	local ok, tn = pcall(function() return TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props) end)
	if ok and tn then tn:Play() end
	return tn
end
local function colorFor(pct)
	pct = math.clamp(pct or 100, 0, 100)
	if pct >= 60 then return C_FULL end
	if pct >= 25 then return C_MID:Lerp(C_FULL, (pct - 25) / 35) end
	return C_LOW:Lerp(C_MID, pct / 25)
end
local function emitAt(pos, o)
	local a = Instance.new("Attachment") a.WorldPosition = pos a.Parent = Workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = o.tex or TEX.star4
	e.Color = ColorSequence.new(o.c1 or Color3.new(1, 1, 1), o.c2 or o.c1 or Color3.new(1, 1, 1))
	e.LightEmission = o.le or 0.25
	e.Size = o.size or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = o.tr or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = o.life or NumberRange.new(0.25, 0.45)
	e.Speed = o.speed or NumberRange.new(12, 22)
	e.SpreadAngle = o.spread or Vector2.new(180, 180)
	e.Drag = o.drag or 6
	e.Rate = 0
	e.RotSpeed = NumberRange.new(-200, 200)
	e.Rotation = NumberRange.new(0, 360)
	e.EmissionDirection = Enum.NormalId.Front
	if o.dir then a.WorldCFrame = CFrame.lookAt(pos, pos + o.dir) end
	e.Parent = a
	e:Emit(o.n or 10)
	Debris:AddItem(a, 1.5)
end

-- ===== the wall model =====
local walls = {} -- [char] = { vis, glass, rim, root, sizeG, sizeR, pct, built }
local function libPart(name) local lib = RS:FindFirstChild("ShieldBarrierNov12Lib") local p = lib and lib:FindFirstChild(name) return (p and p:IsA("BasePart")) and p or nil end
local function offsetOf(name)
	local lib = RS:FindFirstChild("ShieldBarrierNov12Lib")
	local v = lib and lib:GetAttribute(name .. "Offset")
	if typeof(v) == "CFrame" then return v end
	return CFrame.new(0, 0.5, -4.2) -- the wall's centre: in front of the root (fallback if the lib has no offset)
end
local function prep(p)
	p.Anchored = false p.CanCollide = false p.CanTouch = false p.CanQuery = false p.Massless = true p.CastShadow = false
	pcall(function() p.EnableFluidForces = false end)
	return p
end
local function fallbackWall(vis)
	-- only if the Blender meshes failed to load: a plain curved strip, so the gameplay cue (where the wall is) never disappears
	local g = Instance.new("Model") g.Name = "FallbackGlass"
	for i = -3, 3 do
		local a = math.rad(i * 18)
		local p = prep(Instance.new("Part"))
		p.Size = Vector3.new(1.5, 7, 0.2) p.Material = Enum.Material.ForceField p.Color = C_FULL p.Transparency = 0
		p:SetAttribute("Off", CFrame.Angles(0, a, 0) * CFrame.new(0, 0.5, -4.2))
		p.Parent = g
	end
	g.Parent = vis
	return g
end
local function weldTo(root, part, off)
	part.CFrame = root.CFrame * off
	local w = Instance.new("Weld") w.Part0 = root w.Part1 = part w.C0 = off w.C1 = CFrame.new() w.Parent = part
end
local function build(char)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local vis = Instance.new("Model") vis.Name = "Barrier_" .. char.Name
	local st = { vis = vis, root = root, pct = 100, char = char }
	local g, r = libPart("Glass"), libPart("Rim")
	if g then
		st.glass = prep(g:Clone()) st.glass.Name = "Glass"
		-- the lib's own look (ART-A: tinted SmoothPlastic at ~0.45) so it reads in bright day lighting; colour follows durability
		st.glass.Color = C_FULL
		st.baseT = st.glass.Transparency
		st.sizeG = st.glass.Size
		st.glass.Parent = vis
		weldTo(root, st.glass, offsetOf("Glass"))
	else
		local fb = fallbackWall(vis)
		for _, p in ipairs(fb:GetChildren()) do weldTo(root, p, p:GetAttribute("Off")) end
		st.fallback = fb
	end
	if r then
		st.rim = prep(r:Clone()) st.rim.Name = "Rim"
		st.sizeR = st.rim.Size
		st.rim.Parent = vis
		weldTo(root, st.rim, offsetOf("Rim"))
	end
	vis.Parent = fxFolder
	return st
end
local function setColor(st, pct)
	st.pct = pct
	local c = colorFor(pct)
	if st.glass then st.glass.Color = c end
	if st.fallback then for _, p in ipairs(st.fallback:GetChildren()) do p.Color = c end end
end
local function popIn(st)
	if st.glass and st.sizeG then st.glass.Size = st.sizeG * 0.35 tw(st.glass, 0.16, { Size = st.sizeG }, Enum.EasingStyle.Back) end
	if st.rim and st.sizeR then
		st.rim.Size = st.sizeR * 0.35 tw(st.rim, 0.16, { Size = st.sizeR }, Enum.EasingStyle.Back)
		local c0 = st.rim.Color st.rim.Color = C_RIM_FLASH tw(st.rim, 0.25, { Color = c0 })
	end
end
local function remove(char, how)
	local st = walls[char]
	if not st then return end
	walls[char] = nil
	local vis = st.vis
	if how == "break" then
		vis:Destroy()
		return
	end
	-- lower: shrink out
	if st.glass and st.sizeG then tw(st.glass, 0.12, { Size = st.sizeG * 0.25, Transparency = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
	if st.rim and st.sizeR then tw(st.rim, 0.12, { Size = st.sizeR * 0.25, Transparency = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
	Debris:AddItem(vis, 0.14)
end
local function toolOf(char)
	for _, t in ipairs(char:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("ItemId") == "Shield" then return t end end
	return nil
end

-- ===== the holder's own animations (Blender-authored, attributes on the switch: Anim<Name>_R6 / _R15) =====
local tracks = setmetatable({}, { __mode = "k" }) -- [humanoid][animId] (a respawn gets fresh tracks)
local function animId(name, hum)
	local rig = hum.RigType == Enum.HumanoidRigType.R15 and "_R15" or "_R6"
	local id = sw:GetAttribute("Anim" .. name .. rig)
	if type(id) == "number" then id = "rbxassetid://" .. tostring(id) end
	return type(id) == "string" and id ~= "" and id or nil
end
local function play(name, fade, speed)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local an = hum and hum:FindFirstChildOfClass("Animator")
	if not an then return nil end
	local id = animId(name, hum)
	if not id then return nil end
	local key = id
	tracks[hum] = tracks[hum] or {}
	local tr = tracks[hum][key]
	if not tr then
		local a = Instance.new("Animation") a.AnimationId = id
		local ok, t = pcall(function() return an:LoadAnimation(a) end)
		if not ok or not t then return nil end
		tr = t tracks[hum][key] = tr
		tr.Priority = Enum.AnimationPriority.Action
		if name == "Hold" then tr.Looped = true end
	end
	tr:Play(fade or 0.06, 1, speed or 1)
	return tr
end
local function stopAnim(name, fade)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local id = animId(name, hum)
	local tr = id and tracks[hum] and tracks[hum][id]
	if tr and tr.IsPlaying then tr:Stop(fade or 0.08) end
end
local function stopAll()
	for _, n in ipairs({ "Raise", "Hold", "Block" }) do stopAnim(n, 0.08) end
end

-- ===== my wall follows my camera =====
local mine = nil -- { hum, auto }
local function myUp(on)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if on and hum then
		if not mine then mine = { hum = hum, auto = hum.AutoRotate } end
		hum.AutoRotate = false
	elseif mine then
		if mine.hum and mine.hum.Parent then mine.hum.AutoRotate = mine.auto ~= false end
		mine = nil
	end
end
RunService.RenderStepped:Connect(function(dt)
	if not mine then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = Workspace.CurrentCamera
	if not (root and cam) or char:GetAttribute("SOPBarrierUp") ~= true then return end
	local lv = cam.CFrame.LookVector
	local f = Vector3.new(lv.X, 0, lv.Z)
	if f.Magnitude < 0.05 then return end
	local cur = root.CFrame.LookVector
	local want = math.atan2(-f.X, -f.Z)
	local have = math.atan2(-cur.X, -cur.Z)
	local d = (want - have + math.pi) % (2 * math.pi) - math.pi
	local maxStep = math.rad(720) * dt -- snappy, not instant: rivals can read the turn
	local step = math.clamp(d, -maxStep, maxStep)
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, have + step, 0)
end)

-- ===== events =====
local function onRaise(char, pct)
	if walls[char] then return end
	local st = build(char)
	if not st then return end
	walls[char] = st
	setColor(st, pct or 100)
	popIn(st)
	local root = st.root
	sound(SND.up, root, 0.7, 1.05)
	sound(SND.whoosh, root, 0.35, 1.25)
	if not low() and st.glass then emitAt(st.glass.Position, { tex = TEX.sparkle, c1 = C_FULL, c2 = Color3.new(1, 1, 1), n = 8, speed = NumberRange.new(3, 7), life = NumberRange.new(0.3, 0.5) }) end
	if char == player.Character then
		myUp(true)
		local r = play("Raise", 0.04)
		task.delay(r and math.min(r.Length > 0 and r.Length or 0.2, 0.3) or 0, function()
			if walls[char] then play("Hold", 0.08) end
		end)
	end
end
local shakeT = 0
local function onBlock(char, at, power, pct, broke)
	local st = walls[char]
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if typeof(at) ~= "Vector3" and root then at = root.Position + root.CFrame.LookVector * 4.2 end
	if not at then return end
	local big = (tonumber(power) or 30) >= 45
	local dirOut = root and Vector3.new(at.X - root.Position.X, 0, at.Z - root.Position.Z) or Vector3.new(0, 0, -1)
	if dirOut.Magnitude < 0.05 then dirOut = Vector3.new(0, 0, -1) end
	dirOut = dirOut.Unit
	-- ripple ring flat on the wall at the hit point + sparks back toward the attacker (essential: kept in low detail, smaller)
	emitAt(at, { tex = TEX.ring, c1 = Color3.new(1, 1, 1), c2 = colorFor(pct), n = 1, speed = NumberRange.new(0, 0), spread = Vector2.new(0, 0),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, big and 5.5 or 4) }),
		tr = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }), life = NumberRange.new(0.28, 0.28), le = 0.35, dir = dirOut })
	if not low() then
		emitAt(at, { tex = TEX.star4, c1 = Color3.fromRGB(255, 246, 200), c2 = colorFor(pct), n = big and 14 or 8, speed = NumberRange.new(14, 26), spread = Vector2.new(55, 55), dir = dirOut, drag = 7 })
	end
	sound(SND.block, at, big and 0.9 or 0.7, big and 0.9 or 1.05)
	if big then sound(SND.clang, at, 0.35, 1.15) end
	if st then
		setColor(st, pct or st.pct)
		if st.glass then
			-- glass flash: the wall itself answers the hit
			st.glass.Color = Color3.new(1, 1, 1)
			tw(st.glass, 0.18, { Color = colorFor(pct or st.pct) })
			if st.sizeG then st.glass.Size = st.sizeG * 1.04 tw(st.glass, 0.12, { Size = st.sizeG }) end
		end
	end
	if char == player.Character then
		shakeT = os.clock()
		local tr = play("Block", 0.02)
		-- 60 ms hit-stop on the hold pose: the block lands as a beat, not a blur
		local hum = char:FindFirstChildOfClass("Humanoid")
		local id = hum and animId("Hold", hum)
		local hold = id and tracks[id .. tostring(hum)]
		if hold and hold.IsPlaying then hold:AdjustSpeed(0) task.delay(0.06, function() if hold.IsPlaying then hold:AdjustSpeed(1) end end) end
	end
	if broke then -- the "break" event follows; nothing else here
	end
end
local function onBreak(char)
	local st = walls[char]
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local center = (st and st.glass and st.glass.Position) or (root and root.Position + root.CFrame.LookVector * 4.2)
	if center then
		sound(SND.crack, center, 0.9, 1.0)
		sound(SND.pop, center, 0.6, 0.8)
		emitAt(center, { tex = TEX.burst, c1 = Color3.new(1, 1, 1), c2 = C_LOW, n = 1, speed = NumberRange.new(0, 0), spread = Vector2.new(0, 0),
			size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) }), life = NumberRange.new(0.25, 0.25), le = 0.3 })
		-- shards (Blender meshes), local physics, gone in 0.9 s
		local n = low() and 3 or 8
		for i = 1, n do
			local src = libPart("Shard" .. tostring((i - 1) % 3 + 1))
			local p
			if src then p = src:Clone() else p = Instance.new("Part") p.Size = Vector3.new(0.8, 1.1, 0.15) p.Material = Enum.Material.Glass p.Color = C_FULL p.Transparency = 0.3 end
			p.Anchored = false p.CanCollide = false p.CanTouch = false p.CanQuery = false p.Massless = false p.CastShadow = false
			local off = Vector3.new(math.random(-30, 30) / 10, math.random(-25, 30) / 10, 0)
			local base = root and CFrame.lookAt(center, center + Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)) or CFrame.new(center)
			p.CFrame = base * CFrame.new(off) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			p.Parent = fxFolder
			local out = (p.Position - (root and root.Position or center))
			out = Vector3.new(out.X, 0, out.Z)
			out = (out.Magnitude > 0.05 and out.Unit or Vector3.new(0, 0, -1)) * math.random(14, 24) + Vector3.new(0, math.random(10, 20), 0)
			pcall(function() p.AssemblyLinearVelocity = out p.AssemblyAngularVelocity = Vector3.new(math.random(-12, 12), math.random(-12, 12), math.random(-12, 12)) end)
			tw(p, 0.85, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(p, 0.9)
		end
	end
	remove(char, "break")
	if char == player.Character then
		stopAll()
		play("Break", 0.02)
		myUp(false)
	end
end
local function onLower(char)
	if walls[char] then
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then sound(SND.whoosh, root, 0.25, 0.9) end
	end
	remove(char, "lower")
	if char == player.Character then
		stopAll()
		play("Lower", 0.05)
		myUp(false)
	end
end
if fxRemote then
	fxRemote.OnClientEvent:Connect(function(kind, char, a, b, c, d)
		if typeof(char) ~= "Instance" then return end
		if kind == "raise" then onRaise(char, a)
		elseif kind == "block" then onBlock(char, a, b, c, d)
		elseif kind == "break" then onBreak(char)
		elseif kind == "lower" then onLower(char) end
	end)
end

-- ===== the attribute is the truth (late joiners, a missed event, death, round end, a respawn) =====
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	-- the holder's tiny shake on a block (60 ms, camera only)
	if os.clock() - shakeT < 0.08 then
		local cam = Workspace.CurrentCamera
		if cam and not low() then cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * 0.12, (math.random() - 0.5) * 0.12, 0) end
	end
	acc += dt
	if acc < 0.1 then return end
	acc = 0
	for char, st in pairs(walls) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or char:GetAttribute("SOPBarrierUp") ~= true or not hum or hum.Health <= 0 or not st.root.Parent then
			onLower(char)
		else
			local t = toolOf(char)
			local pct = t and t:GetAttribute("MeterValue")
			if type(pct) == "number" and math.abs(pct - st.pct) >= 1 then setColor(st, pct) end
			if st.glass and st.pct < 25 then local b = st.baseT or 0 st.glass.Transparency = (math.floor(os.clock() * 8) % 2 == 0) and math.min(0.9, b + 0.3) or b end -- weak: blinks lighter (never more opaque than its normal look)
		end
	end
	-- someone whose wall is up but we never saw the raise (joined late, missed the event)
	local function check(char)
		if char and char:GetAttribute("SOPBarrierUp") == true and not walls[char] then
			local t = toolOf(char)
			onRaise(char, t and t:GetAttribute("MeterValue") or 100)
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do check(p.Character) end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do check(m) end end
	if mine and (not player.Character or player.Character:GetAttribute("SOPBarrierUp") ~= true) then myUp(false) stopAll() end
end)
player.CharacterAdded:Connect(function() mine = nil table.clear(tracks) end)
-- (SOP Test only) playtest log lines for the scripted real client
if game.PlaceId == 0 --[[ID]] then
	local tl = RS:FindFirstChild("ShieldTestNov12Log") or RS:WaitForChild("ShieldTestNov12Log", 20)
	if tl then tl.OnClientEvent:Connect(function(s) print("[ShieldTest] " .. tostring(s)) end) end
	if fxRemote then fxRemote.OnClientEvent:Connect(function(kind, char, a, b, c, d)
		print(string.format("[ShieldBarrierClient] %s %s %s %s %s", tostring(kind), typeof(char) == "Instance" and char.Name or "?", tostring(a), tostring(b), tostring(c)))
	end) end
end
print("[ShieldBarrierClient] on, lib=" .. tostring(RS:FindFirstChild("ShieldBarrierNov12Lib") ~= nil))
