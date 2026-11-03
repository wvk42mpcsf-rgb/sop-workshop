-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ServerScriptService.KeyboardWarriorServer (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- KeyboardWarriorServer (Tab, SOP Test, Oct 23 2026, task 1bcaddee): KEYBOARD WARRIOR's blessing "CAPS LOCK".
-- the owner 11:06 AM: "give abilities to blessings who don't got any yet and visuals to them too". Before: no button at all (only the
-- passive keycap air-walk, which stays exactly as it was).
-- Now (Q / Y / the BLESSING button, 14 s): a glowing keyboard pops up in front of him, he slams it two-handed and a giant red
-- CAPS LOCK key fires off it toward the enemy he's aiming at (25 degree cone, up to 110 studs - the next pillar is ~88 - with a
-- gentle homing), tumbling, trailing little keycaps and letters. It hits the first enemy within 5 studs of its path: a big knock
-- (power 58, 0.4 up, credit to him), a burst of keycaps and a floating "ALT+F4!". It also bursts on a pillar or after 110 studs.
-- No enemy in the cone: it flies straight where he looks. Everyone sees it (server parts in Workspace.KeyboardWarriorFX).
-- His screen: a small camera kick (KeyboardWarriorClient). Death / round end / a morph / Chronos's freeze cancel the shot.
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "capslock" has no entry there).
-- ROLLBACK: ServerStorage.SOPkw_Removed (README inside).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Keyboard Warrior"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)
local DEF = KitAbilities[KIT] or {}
local CFG = { COOLDOWN = DEF.cooldown or 14, CONE = 25, RANGE = 110, SPEED = 115, HIT_R = 5, HOMING = 2.2, POWER = 58, LIFT = 0.4,
	SLAM = 0.32, AIM_FRESH = 1.5 }
local ANIM = { slam = "rbxassetid://89759717389940" } -- v513 (Oct 27): the new Keyboard Warrior avatar's keyboard-smash signature (1.5x, first smash = the CAPS LOCK launch)
local SND = { clack = "rbxassetid://87437544236708", fire = "rbxassetid://9126229490", boom = "rbxassetid://9117982785", ding = "rbxassetid://93529351909119" }
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds" }
local KEYC = Color3.fromRGB(235, 50, 60)
local CAPC = Color3.fromRGB(245, 245, 250)
local DARK = Color3.fromRGB(30, 30, 40)
local RGB = { Color3.fromRGB(255, 70, 90), Color3.fromRGB(255, 190, 40), Color3.fromRGB(80, 230, 120), Color3.fromRGB(60, 170, 255), Color3.fromRGB(190, 90, 255) }
local LETTERS = { "W", "A", "S", "D", "Q", "E", "F", "Z", "!", "?", "#", "@" }

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local kEvent = RS:FindFirstChild("KeyboardWarriorEvent")
if not kEvent then kEvent = Instance.new("RemoteEvent") kEvent.Name = "KeyboardWarriorEvent" kEvent.Parent = RS end
local function now() return os.clock() end
local active, readyAt, aimOf = {}, {}, {}
local K = { active = active, readyAt = readyAt, aimOf = aimOf, CFG = CFG }
_G.SOPKeyboardWarrior = K
local fxFolder = Workspace:FindFirstChild("KeyboardWarriorFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "KeyboardWarriorFX" fxFolder.Parent = Workspace end

local function sendCooldown(player, s, label) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, s, true, label) end) end end
local function fail(player, msg) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart") local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function rayParams(char)
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "SwimmerDashFX", "BerserkerRageFX", "FlashFX", "WebShooterFX", "BuilderBridges" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	for _, m in ipairs(Workspace:GetChildren()) do if m.Name == "Skeleton" then table.insert(ex, m) end end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function fighters(char)
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p.Character ~= char and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then table.insert(out, p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then table.insert(out, b) end end end
	return out
end
local function visible(m)
	local root = m:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	if m:GetAttribute("PhantomInvisible") == true or m:GetAttribute("Invisible") == true then return false end
	return true
end
-- the target: the enemy closest to his aim inside the cone and range (players and bots), else nil (straight shot)
local function pickTarget(char, B, aim)
	local best, bs
	for _, m in ipairs(fighters(char)) do
		local r = m:FindFirstChild("HumanoidRootPart") local h = m:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 and visible(m) then
			local d = r.Position - B
			local fd = flat(d)
			if fd.Magnitude > 2 and d.Magnitude <= CFG.RANGE then
				local ang = math.deg(math.acos(math.clamp(fd.Unit:Dot(aim), -1, 1)))
				if ang <= CFG.CONE then
					local s = ang + d.Magnitude * 0.08
					if not bs or s < bs then best, bs = m, s end
				end
			end
		end
	end
	return best
end
K.pickTarget = pickTarget

-- ===== look =====
local function anchored(name, size, cf, color, transp, mat)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = mat or Enum.Material.SmoothPlastic p.Transparency = transp or 0
	p.Parent = fxFolder
	return p
end
local function label(part, text, color, face)
	local g = Instance.new("SurfaceGui") g.Face = face or Enum.NormalId.Top g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 40
	g.LightInfluence = 0 g.AlwaysOnTop = false g.Parent = part
	local t = Instance.new("TextLabel") t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.Text = text t.TextScaled = true
	t.Font = Enum.Font.FredokaOne t.TextColor3 = color or DARK t.Parent = g
	return g
end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 120 s.RollOffMinDistance = 10
	s.Parent = parent s:Play() Debris:AddItem(s, 2.4)
end
-- one little keycap: a cap with a letter, tossed and fading
local function keycap(pos, vel, life)
	local c = RGB[math.random(1, #RGB)]
	local k = anchored("KeyCap", Vector3.new(1.1, 0.6, 1.1), CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6), CAPC, 0)
	label(k, LETTERS[math.random(1, #LETTERS)], c, Enum.NormalId.Top)
	local hl = Instance.new("SelectionBox") hl.Adornee = k hl.Color3 = c hl.LineThickness = 0.05 hl.SurfaceTransparency = 1 hl.Parent = k
	local t = life or 0.6
	TweenService:Create(k, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(pos + vel * t + Vector3.new(0, -2, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), Transparency = 1 }):Play()
	Debris:AddItem(k, t + 0.05)
end
local function burst(pos, n, speed)
	for _ = 1, n do
		local v = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit * speed * (0.5 + math.random() * 0.5)
		keycap(pos, v, 0.5 + math.random() * 0.3)
	end
	local a = anchored("KeySpark", Vector3.new(1, 1, 1), CFrame.new(pos), CAPC, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.spark e.Color = ColorSequence.new(RGB[1], RGB[4]) e.LightEmission = 1
	e.Size = NumberSequence.new(1, 0) e.Lifetime = NumberRange.new(0.25, 0.45) e.Speed = NumberRange.new(10, 24) e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0 e.Parent = a e:Emit(30)
	Debris:AddItem(a, 0.6)
end
local function popText(pos, text)
	local a = anchored("KeyPopText", Vector3.new(1, 1, 1), CFrame.new(pos + Vector3.new(0, 3, 0)), CAPC, 1)
	local bg = Instance.new("BillboardGui") bg.Size = UDim2.fromOffset(220, 70) bg.AlwaysOnTop = true bg.LightInfluence = 0 bg.MaxDistance = 220 bg.Parent = a
	local t = Instance.new("TextLabel") t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.Text = text t.TextScaled = true t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.fromRGB(255, 235, 80) t.TextStrokeTransparency = 0 t.TextStrokeColor3 = DARK t.Parent = bg
	TweenService:Create(a, TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = a.CFrame + Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(a, 1.1)
end
-- the glowing keyboard he slams: a dark slab with rows of RGB keys, pops up in front of him and sinks away
local function keyboardAt(cf)
	local parts = {}
	local slab = anchored("KeyBoard", Vector3.new(7, 0.5, 2.6), cf, DARK, 0, Enum.Material.SmoothPlastic)
	table.insert(parts, slab)
	local row = 0
	for z = -0.85, 0.85, 0.85 do
		row += 1
		for x = -3, 3, 0.75 do
			local c = RGB[((math.floor((x + 3) / 0.75) + row) % #RGB) + 1]
			local key = anchored("Key", Vector3.new(0.6, 0.3, 0.6), cf * CFrame.new(x, 0.4, z), c, 0, Enum.Material.Neon)
			table.insert(parts, key)
		end
	end
	for _, p in ipairs(parts) do
		local s = p.Size
		p.Size = s * 0.1
		TweenService:Create(p, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = s }):Play()
		task.delay(0.55, function() if p.Parent then TweenService:Create(p, TweenInfo.new(0.3), { Transparency = 1 }):Play() end end)
		Debris:AddItem(p, 0.9)
	end
	return parts
end
local function capsKey(cf)
	-- (VFX pass, task 1bcaddee: "make the CAPS LOCK key ~2x bigger/brighter") 2x the size, a glowing RGB rim, a brighter light and a
	-- wider rainbow trail. Look only: the hit radius and speed are unchanged.
	local key = anchored("CapsLockKey", Vector3.new(8.8, 4, 6.8), cf, KEYC, 0)
	local top = anchored("CapsLockTop", Vector3.new(7.2, 0.6, 5.4), cf * CFrame.new(0, 2.2, 0), CAPC, 0)
	label(top, "CAPS", KEYC, Enum.NormalId.Top)
	label(key, "CAPS LOCK", CAPC, Enum.NormalId.Back)
	label(key, "CAPS LOCK", CAPC, Enum.NormalId.Front)
	local dot = anchored("CapsLockLight", Vector3.new(1, 0.5, 1), cf * CFrame.new(-2.6, 2.3, -1.8), Color3.fromRGB(90, 255, 120), 0, Enum.Material.Neon)
	local rim = anchored("CapsLockRim", Vector3.new(9.6, 4.6, 7.6), cf, RGB[1], 0.55, Enum.Material.Neon)
	local L = Instance.new("PointLight") L.Color = KEYC L.Range = 26 L.Brightness = 7 L.Parent = key
	local L2 = Instance.new("PointLight") L2.Color = Color3.fromRGB(90, 255, 120) L2.Range = 10 L2.Brightness = 5 L2.Parent = dot
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 2.2, 0) a0.Parent = key
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -2.2, 0) a1.Parent = key
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.5 tr.LightEmission = 1
	tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, RGB[1]), ColorSequenceKeypoint.new(0.33, RGB[2]), ColorSequenceKeypoint.new(0.66, RGB[3]), ColorSequenceKeypoint.new(1, RGB[4]) })
	tr.Transparency = NumberSequence.new(0, 1) tr.Parent = key
	return { key = key, top = top, dot = dot, rim = rim, n = 0 }
end
local function moveKey(k, cf)
	k.key.CFrame = cf
	k.top.CFrame = cf * CFrame.new(0, 2.2, 0)
	k.dot.CFrame = cf * CFrame.new(-2.6, 2.3, -1.8)
	if k.rim then
		k.rim.CFrame = cf
		k.n = (k.n or 0) + 1
		if k.n % 4 == 0 then k.rim.Color = RGB[(k.n // 4) % #RGB + 1] end -- the rim cycles through the RGB colours
	end
end
local function dropKey(k)
	if not k then return end
	for _, p in ipairs({ k.key, k.top, k.dot, k.rim }) do if p and p.Parent then p:Destroy() end end
end
local function playAnim(hum, id)
	if not hum or not id or id == "rbxassetid://0" then return nil end
	local an = hum:FindFirstChildOfClass("Animator")
	if not an then return nil end
	local ok, t = pcall(function() local a = Instance.new("Animation") a.AnimationId = id local t = an:LoadAnimation(a) t.Priority = Enum.AnimationPriority.Action t:Play(0.05) return t end)
	return ok and t or nil
end
local function push(root, dir, power, lift, knocker)
	local ih = rawget(_G, "SOPItemHandler")
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, lift, knocker)
		if ok then return res end
	end
	local model = root.Parent
	if CombatUtil and CombatUtil.isProtected(model) then return false end
	if knocker and KnockTag and CombatUtil and not CombatUtil.isSelfKnock(model, knocker) then pcall(function() KnockTag:tag(model, knocker) end) end
	local f = unitFlat(dir, Vector3.new(1, 0, 0))
	local s = CombatUtil and CombatUtil.knockbackScale(model) or 1
	local bv = Instance.new("BodyVelocity") bv.Velocity = (f * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.4)
	return true
end

-- ===== the shot =====
local function still(r)
	return active[r.player] == r and not r.dead and alive(r.player, r.char) ~= nil and not frozen(r.char)
		and r.player:GetAttribute("InRound") == true and not r.player:GetAttribute("RoundFrozen") and KitManager:getKitName(r.player) == KIT
end
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.dead = why
	dropKey(r.key) r.key = nil
end
K.stop = stop
local function fly(player, r, aim, target)
	local char, root = r.char, r.root
	local B = root.Position
	local face = CFrame.lookAt(B, B + aim)
	-- the slam (he stays in control: it's a quick cast, not a lock)
	keyboardAt(face * CFrame.new(0, -1.6, -3))
	r.anim = playAnim(r.hum, ANIM.slam)
	if r.anim then pcall(function() r.anim:AdjustSpeed(1.5) end) end -- v513: first smash at 0.32 s = when the key fires
	soundAt(root, SND.clack, 0.9, 1.0)
	pcall(function() kEvent:FireAllClients("slam", player, B) end)
	local t0 = now()
	while now() - t0 < CFG.SLAM do if not still(r) then return end task.wait() end
	soundAt(root, SND.clack, 1.0, 0.8)
	soundAt(root, SND.fire, 1.0, 0.9)
	B = root.Position
	local pos = B + aim * 3 + Vector3.new(0, 0.5, 0)
	local dir = aim
	if target then local tr = target:FindFirstChild("HumanoidRootPart") if tr then dir = (tr.Position - pos).Unit end end
	r.key = capsKey(CFrame.lookAt(pos, pos + dir))
	burst(pos, 6, 10)
	pcall(function() kEvent:FireAllClients("fire", player, pos) end)
	local rp = rayParams(char)
	local travelled, spin, lastCap = 0, 0, 0
	local hitSomeone
	local tLast = now()
	while travelled < CFG.RANGE do
		if not still(r) then return end
		task.wait()
		if not still(r) then return end
		local dt = math.min(now() - tLast, 0.1) tLast = now()
		-- gentle homing toward the target while it's alive and ahead
		if target and target.Parent then
			local tr = target:FindFirstChild("HumanoidRootPart") local th = target:FindFirstChildOfClass("Humanoid")
			if tr and th and th.Health > 0 then
				local want = (tr.Position - pos)
				if want.Magnitude > 1 and want.Unit:Dot(dir) > 0.3 then
					local a = math.clamp(CFG.HOMING * dt, 0, 1)
					dir = dir:Lerp(want.Unit, a).Unit
				end
			end
		end
		local step = dir * CFG.SPEED * dt
		local ok, hit = pcall(function() return Workspace:Raycast(pos, step, rp) end)
		if ok and hit then pos = hit.Position travelled = CFG.RANGE break end
		pos = pos + step
		travelled += step.Magnitude
		spin += dt * 9
		if r.key then moveKey(r.key, CFrame.lookAt(pos, pos + dir) * CFrame.Angles(spin, 0, math.sin(spin * 0.7) * 0.4)) end
		if now() - lastCap > 0.05 then lastCap = now() keycap(pos, -dir * 6 + Vector3.new((math.random() - 0.5) * 6, math.random() * 4, (math.random() - 0.5) * 6), 0.45) end
		for _, m in ipairs(fighters(char)) do
			local mr = m:FindFirstChild("HumanoidRootPart") local mh = m:FindFirstChildOfClass("Humanoid")
			if mr and mh and mh.Health > 0 and not frozen(m) and visible(m) and (mr.Position - pos).Magnitude <= CFG.HIT_R then hitSomeone = m break end -- (Tab, Oct 31 sweep) passes through an invisible Phantom (was popping on him)
		end
		if hitSomeone then break end
	end
	dropKey(r.key) r.key = nil
	burst(pos, 14, 18)
	local s = Instance.new("Part") s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false s.Transparency = 1 s.Size = Vector3.new(1, 1, 1) s.CFrame = CFrame.new(pos) s.Parent = fxFolder
	soundAt(s, SND.boom, 1.0, 1.3) Debris:AddItem(s, 2.5)
	pcall(function() kEvent:FireAllClients("hit", player, pos) end)
	if hitSomeone then
		local mr = hitSomeone:FindFirstChild("HumanoidRootPart")
		if mr and push(mr, unitFlat(dir, aim), CFG.POWER, CFG.LIFT, char) then
			r.hits = 1
			popText(mr.Position, "ALT+F4!")
			soundAt(s, SND.ding, 0.8, 1.3)
		end
	end
	r.endPos = pos
	return true
end
K.fly = fly
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) or active[player] then return end
	if (readyAt[player] or 0) > now() then return end
	local a = aimOf[player]
	local aim = (a and now() - a.t <= CFG.AIM_FRESH) and a.v or unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
	local target = pickTarget(char, root.Position, aim)
	readyAt[player] = now() + CFG.COOLDOWN
	sendCooldown(player, CFG.COOLDOWN) -- v498 (the owner 9:57 AM Oct 25, bug 2): the button counts the seconds down (was "CAPS" for the whole cooldown)
	local r = { player = player, char = char, root = root, hum = hum, target = target }
	active[player] = r
	K.lastTarget = target
	local ok, err = pcall(fly, player, r, aim, target)
	if not ok then warn("[KeyboardWarriorServer] " .. tostring(err)) end
	if active[player] == r then active[player] = nil end
	dropKey(r.key) r.key = nil
	K.last = r
end
K.press = press
if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		task.spawn(press, player)
	end)
end
kEvent.OnServerEvent:Connect(function(player, what, v)
	if what == "aim" and typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z and math.abs(v.X) <= 2 and math.abs(v.Z) <= 2 then -- (Tab, Oct 31 sweep) inf/huge aim rejected
		local f = flat(v) if f.Magnitude > 0.05 then aimOf[player] = { v = f.Unit, t = now() } end
	end
end)
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then stop(player, "round") readyAt[player] = nil end end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function() if player:GetAttribute("RoundFrozen") then stop(player, "frozen") end end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
	player.CharacterAdded:Connect(function(c) local h = c:WaitForChild("Humanoid", 10) if h then h.Died:Connect(function() stop(player, "died") end) end end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player) stop(player, "left") readyAt[player] = nil aimOf[player] = nil end)
print("[KeyboardWarriorServer] Ready")
