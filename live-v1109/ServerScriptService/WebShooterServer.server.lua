-- WebShooterServer (assistant, SOP Test v528, Oct 28 2026, task 4e2c3599): WEB SHOOTER's blessing "Web Swing" (replaces v478 "Web Zip").
-- the owner, Oct 27 10:38 PM: "he should swing around with his white webs BUT his webs can snap if he swings too much so set that system
-- and whole stuff up remove the current web slinging system but use some of it too help u set up and revamp a new system, make him look
-- good and be good".
-- Press (Q / Y / the BLESSING button) = THWIP: a white web shoots from his right hand and sticks high above the gap toward the pillar he
-- is aiming at (a 40 degree cone, 26-150 studs); it catches him and he SWINGS for real (a RopeConstraint, simulated on his own client,
-- gravity halved while he hangs on). Press again (or Space) = let go: he is flung toward the pillar he aimed at (the fling is aimed to land
-- him 9 studs inside its top). Past the bottom of the swing it lets go on its own. No pillar in his aim = a free swing straight ahead.
-- Falling below a top = the web goes to the nearest pillar and REELS him up over its edge (the lifesaver).
-- SNAP: every web has a strain meter (shown over his head on his screen): it fills with time on the web (3.2 s), faster when he swings
-- fast, and each extra web before he lands starts 30% fuller (plus whatever the last one had left). At full strain the web SNAPS (the two
-- ends whip back, a puff of torn web, "WEB SNAPPED!") and he drops with the momentum he had; the web needs SNAP_CD s to regrow. Landing
-- resets the chain. Between webs: 0.3 s.
-- Everyone sees the white web (a Beam from his hand to the anchor + a web splat in the air), the swing pose and the snap.
-- Death, round end, a morph, Chronos's freeze, leaving or a respawn drop the web at once. Hooks: UseKitAbility beside KitAbilityHandler
-- (kind "webswing" has no entry there). ROLLBACK: ServerStorage.SOPv528_Removed.WebShooterServer_v527 (the v478 Web Zip).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Web Shooter"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	-- v528 WEB SWING (the owner Oct 27: "he should swing around with his white webs BUT his webs can snap if he swings too much")
	SNAP_CD = DEF.cooldown or 6, GAP = 0.3, AIM_FRESH = 1.5, WATER_Y = -1, FEET = 3.0, LAND_INSET = 9,
	CONE = 40, WIDE_CONE = 75, RANGE = 185, MIN_D = 26, -- a target pillar: in a 40 (else 75) degree cone of his aim, 26-185 studs away (v533: 150 -> 185 so the middle pillar reaches the outer ring, 170 away)
	SWING_H = 60, D_FRAC = 0.3, D_MIN = 20, D_MAX = 45, -- the web's anchor: 60 studs up, 30% of the way to the target (20-45 studs ahead)
	FREE_D = 32, FREE_H = 55,                           -- no pillar in his aim: the web sticks 32 ahead / 55 up anyway (a free swing)
	KICK_F = 50, KICK_UP = 40, AIR_KICK = 18,           -- the tug when the web catches (from standing: he leaps off; mid-air: a push)
	ANTI = 0.5,                                         -- while he hangs on the web gravity is halved (the floaty superhero swing)
	FLING_MIN = 45, FLING_MAX = 95, FLY_T = 0.45, FLY_TMAX = 1.2, HANG_MAX = 2.6, VY_MIN = 22, VY_MAX = 140, FREE_FLING_UP = 45,
	STRAIN_BASE = 1 / 4.5, -- v533: one web holds ~4.5 s (was 3.2: a single swing from the middle snapped and dropped him in the sea)
	 STRAIN_SPEED = 1 / 520, CHAIN_STRAIN = 0.3, CARRY_DECAY = 0.25, -- the web gives way at strain 1
	MAX_CHAIN = 6, RESCUE_DROP = 8, RESCUE_R = 175, RESCUE_UP = 26, RESCUE_OUT = 3, WINCH_SPEED = 80, RESCUE_STRAIN = 0.5, AIR_RESCUE_ABOVE = 12,
	SWING_CARRY_T = 1.0, CARRY_SPEED = 95, CARRY_TMIN = 0.55, CARRY_TMAX = 1.4, -- v542: the server finishes every swing/lifesaver along a checked arc (real client: his own physics left him dangling) -- v540: a lifesaver web starts at most half strained
}
local ANIM = { shoot = "rbxassetid://140193165010252", zip = "rbxassetid://133908098274502" } -- v532: the oct28 Web Shooter avatar: shoot = WEB SHOT signature (right THWIP at 0.18 s), zip = his new looping WEB SWING pose (right hand up on the line, body pendulum)
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (assistant, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.shoot = "rbxassetid://72406028050243" ANIM.zip = "rbxassetid://88916443414980" end -- shot at x1, swing loop
local SND = { thwip = "rbxassetid://9126229490", splat = "rbxassetid://9113263647", boing = "rbxassetid://2772396665" }
local TEX = { puff = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local WEB = Color3.fromRGB(250, 250, 255)
local RED = Color3.fromRGB(225, 35, 45)
local BLUE = Color3.fromRGB(40, 90, 230)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local wEvent = RS:FindFirstChild("WebShooterEvent")
if not wEvent then wEvent = Instance.new("RemoteEvent") wEvent.Name = "WebShooterEvent" wEvent.Parent = RS end
local function now() return os.clock() end
local active, readyAt, aimOf = {}, {}, {}
local Web = { active = active, readyAt = readyAt, aimOf = aimOf, CFG = CFG }
_G.SOPWebShooter = Web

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
local fxFolder = Workspace:FindFirstChild("WebShooterFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "WebShooterFX" fxFolder.Parent = Workspace end
local function rayParams(char)
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "SwimmerDashFX", "BerserkerRageFX", "FlashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	for _, m in ipairs(Workspace:GetChildren()) do if m.Name == "Skeleton" then table.insert(ex, m) end end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena) and inst or nil
end
local function falling(m) return m and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
-- ===== the water line (WaterDeath -1; RoundSystem's risen line = its KillPlane - 1) =====
local kp, kpLook = nil, 0
local function waterLine()
	if (kp == nil or kp.Parent == nil) and now() >= kpLook then
		kpLook = now() + 2
		local arena = Workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	local y = CFG.WATER_Y
	if kp and kp.Parent and kp.Position.Y > 0 then y = math.max(y, kp.Position.Y - 1) end
	return y
end

-- ===== pillars =====
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom")
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end
	end
	return t
end
local function pillarFalling(m) return m ~= nil and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillars()
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and m.Name ~= "WaterController" then
			local top = pillarTop(m)
			if top and top.Size.X > 20 and top.Size.Z > 20 then table.insert(out, { model = m, top = top }) end
		end
	end
	return out
end
-- ===== look =====
local function anchored(name, size, cf, color, transp, shape, mat)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = mat or Enum.Material.SmoothPlastic p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 120 s.RollOffMinDistance = 10
	s.Parent = parent s:Play() Debris:AddItem(s, 4)
end
local function puff(pos, n, speed, color)
	local a = anchored("WebPuff", Vector3.new(1, 1, 1), CFrame.new(pos), WEB, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.puff e.Color = ColorSequence.new(color or WEB) e.LightEmission = 0.2
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.2) })
	e.Transparency = NumberSequence.new(0.1, 1) e.Lifetime = NumberRange.new(0.35, 0.6) e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 4 e.Parent = a e:Emit(n)
	Debris:AddItem(a, 0.8)
end
-- the strand: a thick white cord with a thin bright core, from a to b
local function setStrand(st, a, b)
	local len = (b - a).Magnitude
	if len < 0.05 then return end
	local cf = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2)
	st.cord.Size = Vector3.new(0.32, 0.32, len) st.cord.CFrame = cf
	st.glow.Size = Vector3.new(0.75, 0.75, len) st.glow.CFrame = cf
end
local function newStrand()
	local st = {}
	st.cord = anchored("WebStrand", Vector3.new(0.32, 0.32, 1), CFrame.new(), WEB, 0, nil, Enum.Material.Neon)
	st.glow = anchored("WebStrandGlow", Vector3.new(0.75, 0.75, 1), CFrame.new(), WEB, 0.7, nil, Enum.Material.SmoothPlastic)
	return st
end
local function dropStrand(st)
	if not st then return end
	for _, p in ipairs({ st.cord, st.glow }) do
		if p and p.Parent then
			TweenService:Create(p, TweenInfo.new(0.25), { Transparency = 1 }):Play()
			Debris:AddItem(p, 0.3)
		end
	end
end
-- a cartoon web splat: a white disc, 8 spokes and two rings of thread, stuck flat on the top; fades after a couple of seconds
local function splat(pos, normal)
	local up = normal or Vector3.new(0, 1, 0)
	local base = CFrame.lookAt(pos, pos + up) * CFrame.Angles(math.rad(90), 0, 0) -- Y axis along the normal
	local parts = {}
	local disc = anchored("WebSplat", Vector3.new(0.12, 2.4, 2.4), base * CFrame.Angles(0, 0, math.rad(90)), WEB, 0.05, Enum.PartType.Cylinder)
	table.insert(parts, disc)
	for k = 0, 7 do
		local a = k * math.pi / 4 + math.random() * 0.2
		local len = 4.6 + math.random() * 1.6
		local cf = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.04, -len / 2)
		table.insert(parts, anchored("WebSpoke", Vector3.new(0.16, 0.08, len), cf, WEB, 0.05))
	end
	for _, r in ipairs({ 1.9, 3.4 }) do
		for k = 0, 7 do
			local a0 = k * math.pi / 4
			local seg = 2 * r * math.sin(math.pi / 8)
			local cf = base * CFrame.Angles(0, a0 + math.pi / 8, 0) * CFrame.new(0, 0.05, -r * math.cos(math.pi / 8))
			table.insert(parts, anchored("WebRing", Vector3.new(seg, 0.07, 0.12), cf, WEB, 0.1))
		end
	end
	for _, p in ipairs(parts) do
		local s = p.Size
		p.Size = s * 0.2
		TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = s }):Play()
		task.delay(2.2, function() if p.Parent then TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play() end end)
		Debris:AddItem(p, 3)
	end
	puff(pos, 10, 10)
end
local function ring(pos, d0, d1, t, color)
	local p = anchored("WebRingFX", Vector3.new(0.25, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, 0.15, Enum.PartType.Cylinder, Enum.Material.Neon)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
local function bodyFX(root)
	local made = {}
	local a0 = Instance.new("Attachment") a0.Name = "WebTrailA" a0.Position = Vector3.new(0, 1.4, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "WebTrailB" a1.Position = Vector3.new(0, -1.6, 0) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "WebTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.45 tr.LightEmission = 0.4
	tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WEB), ColorSequenceKeypoint.new(0.5, RED), ColorSequenceKeypoint.new(1, BLUE) })
	tr.Transparency = NumberSequence.new(0.2, 1) tr.WidthScale = NumberSequence.new(1, 0.2) tr.Parent = root
	local e = Instance.new("ParticleEmitter") e.Name = "WebSpeedLines" e.Texture = TEX.spark e.Color = ColorSequence.new(WEB) e.LightEmission = 0.6
	e.Size = NumberSequence.new(0.4, 0) e.Lifetime = NumberRange.new(0.15, 0.3) e.Rate = 50 e.Speed = NumberRange.new(2, 5) e.SpreadAngle = Vector2.new(180, 180) e.Parent = root
	for _, x in ipairs({ a0, a1, tr, e }) do table.insert(made, x) end
	return made
end
local function playAnim(hum, id, fade, speed, looped)
	if not id or id == "rbxassetid://0" then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a) tr.Priority = Enum.AnimationPriority.Action if looped ~= nil then tr.Looped = looped end tr:Play(fade or 0.05, 1, speed or 1)
		return tr
	end)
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
local function fighters(char)
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p.Character ~= char and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then table.insert(out, p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then table.insert(out, b) end end end
	return out
end
local function handPos(char, root)
	local arm = char:FindFirstChild("Right Arm")
	if arm and arm:IsA("BasePart") then return (arm.CFrame * CFrame.new(0, -arm.Size.Y * 0.5, 0)).Position end
	return root.Position + Vector3.new(0, 1.5, 0)
end


-- ===== the swing =====
local function grounded(char, root)
	local ok, hit = pcall(function() return Workspace:Raycast(root.Position, Vector3.new(0, -3.9, 0), rayParams(char)) end)
	return ok and hit ~= nil
end
local function topOf(t) return t.Position.Y + t.Size.Y * 0.5 end
-- studs from pos to the edge of top t along the flat direction dir (0 when already off it)
local function edgeDist(t, pos, dir)
	local lp = t.CFrame:PointToObjectSpace(pos)
	local ld = t.CFrame:VectorToObjectSpace(dir)
	local best = math.huge
	for _, ax in ipairs({ "X", "Z" }) do
		local h, p, d = t.Size[ax] * 0.5, lp[ax], ld[ax]
		if math.abs(p) > h then return 0 end
		if math.abs(d) > 1e-6 then best = math.min(best, ((d > 0 and h or -h) - p) / d) end
	end
	return best == math.huge and 0 or best
end
local function onTop(t, pos, pad)
	local lp = t.CFrame:PointToObjectSpace(pos)
	return math.abs(lp.X) <= t.Size.X * 0.5 + (pad or 0) and math.abs(lp.Z) <= t.Size.Z * 0.5 + (pad or 0)
end
-- where the web goes. mode "swing" (a target pillar), "free" (none in his aim) or "rescue" (he is below the tops)
local function choose(char, pos, aim, force)
	local list = pillars()
	local own, nearest, nd = nil, nil, math.huge
	for _, P in ipairs(list) do
		if onTop(P.top, pos, 1) and pos.Y >= topOf(P.top) - 1 then own = P end
		local d = flat(P.top.Position - pos).Magnitude
		if not pillarFalling(P.model) and d < nd then nearest, nd = P, d end
	end
	-- the lifesaver: falling past a top (not standing on one) -> the nearest standing pillar, reel him up
	-- (v535: force = a web left hanging - any height below the top +1, a wider reach)
	if not own and nearest and nd <= CFG.RESCUE_R * (force and 1.6 or 1) and pos.Y < topOf(nearest.top) - (force and -1 or CFG.RESCUE_DROP) and not grounded(char, char.HumanoidRootPart) then
		local t = nearest.top
		local c = t.Position
		local u = unitFlat(pos - c, Vector3.new(1, 0, 0))
		local half = math.min(t.Size.X, t.Size.Z) * 0.5
		local anchor = Vector3.new(c.X, topOf(t), c.Z) + u * (half + CFG.RESCUE_OUT) + Vector3.new(0, CFG.RESCUE_UP, 0)
		return { mode = "rescue", anchor = anchor, target = nearest, dir = -u }
	end
	local best, bs = nil, math.huge
	for _, P in ipairs(list) do
		if P ~= own and not pillarFalling(P.model) then
			local v = flat(P.top.Position - pos)
			local d = v.Magnitude
			if d >= CFG.MIN_D and d <= CFG.RANGE then
				local ang = math.deg(math.acos(math.clamp(v.Unit:Dot(aim), -1, 1)))
				if ang <= CFG.CONE then
					local sc = ang * 1.5 + d * 0.1
					if sc < bs then best, bs = P, sc end
				end
			end
		end
	end
	if not best then -- v530: nothing in the 40 degree cone: a wider look (75 degrees) before a free swing
		for _, P in ipairs(list) do
			if P ~= own and not pillarFalling(P.model) then
				local v = flat(P.top.Position - pos)
				local d = v.Magnitude
				if d >= CFG.MIN_D and d <= CFG.RANGE then
					local ang = math.deg(math.acos(math.clamp(v.Unit:Dot(aim), -1, 1)))
					if ang <= CFG.WIDE_CONE then
						local sc = ang * 1.5 + d * 0.1
						if sc < bs then best, bs = P, sc end
					end
				end
			end
		end
	end
	if not best and own and not force then -- v540 (real client ws537a on v539: standing on the pink pillar with no pillar in his aim, a
		-- free web went straight up, the leap carried him off his own top and he drowned): standing on a top = the web always goes to
		-- the nearest standing pillar in reach, whatever way he faces; a free swing only happens in the air
		for _, P in ipairs(list) do
			if P ~= own and not pillarFalling(P.model) then
				local d = flat(P.top.Position - pos).Magnitude
				if d >= CFG.MIN_D and d <= CFG.RANGE then
					if d < bs then best, bs = P, d end
				end
			end
		end
	end
	if not best and not own and not force and nearest and nd <= CFG.RESCUE_R * 1.6 and pos.Y < topOf(nearest.top) + CFG.AIR_RESCUE_ABOVE then
		-- v541 (real client ws537a, read frame by frame: he went off the pink top's edge, both tops beside him were closer than MIN_D or
		-- outside his aim, so the press gave a free web into the sky and he hung there until it snapped): in the air near a top's height
		-- with nothing in his aim = the lifesaver reels him onto the nearest standing top instead of a free web
		local t = nearest.top
		local c = t.Position
		local u = unitFlat(pos - c, Vector3.new(1, 0, 0))
		local half = math.min(t.Size.X, t.Size.Z) * 0.5
		local anchor = Vector3.new(c.X, topOf(t), c.Z) + u * (half + CFG.RESCUE_OUT) + Vector3.new(0, CFG.RESCUE_UP, 0)
		return { mode = "rescue", anchor = anchor, target = nearest, dir = -u }
	end
	if best then
		local v = flat(best.top.Position - pos)
		local dir = v.Unit
		local ahead = math.clamp(v.Magnitude * CFG.D_FRAC, CFG.D_MIN, CFG.D_MAX)
		return { mode = "swing", anchor = pos + dir * ahead + Vector3.new(0, CFG.SWING_H, 0), target = best, dir = dir, own = own }
	end
	return { mode = "free", anchor = pos + aim * CFG.FREE_D + Vector3.new(0, CFG.FREE_H, 0), dir = aim, own = own }
end
Web.choose = choose
-- the let-go velocity: aimed to land him LAND_INSET studs inside the target's top (a short ballistic arc), else a plain upward fling
local function flingVel(r, pos, vel)
	local g = Workspace.Gravity
	local P = r.plan.target
	if P and P.top and P.top.Parent then
		local t = P.top
		local c = t.Position
		local half = math.min(t.Size.X, t.Size.Z) * 0.5
		local u = unitFlat(pos - c, -r.plan.dir)
		local T = Vector3.new(c.X, topOf(t) + CFG.FEET + 0.5, c.Z) + u * math.max(0, half - CFG.LAND_INSET)
		local h = flat(T - pos)
		local dh = h.Magnitude
		if dh > 2 then
			local vh = math.clamp(flat(vel).Magnitude * 1.05, CFG.FLING_MIN, CFG.FLING_MAX)
			vh = math.min(vh, dh / CFG.FLY_T)
			vh = math.max(vh, math.min(CFG.FLING_MAX, dh / CFG.FLY_TMAX)) -- v533: long gaps (the middle <-> the ring) get the speed to arrive in ~1.2 s
			local tt = dh / math.max(vh, 1)
			local vy = math.clamp((T.Y - pos.Y + 0.5 * g * tt * tt) / tt, CFG.VY_MIN, CFG.VY_MAX)
			return h.Unit * vh + Vector3.new(0, vy, 0), T
		end
		return Vector3.new(0, CFG.VY_MIN, 0), T
	end
	return Vector3.new(vel.X * 1.1, math.max(vel.Y, 0) + CFG.FREE_FLING_UP, vel.Z * 1.1), nil
end
Web.flingVel = flingVel
local carry, chainOf = {}, {}
Web.carry, Web.chainOf = carry, chainOf
local function clearWeb(r)
	if r.cleared then return end
	r.cleared = true
	for _, k in ipairs({ "rope", "force", "beam", "a0", "a1", "anchorPart" }) do if r[k] then pcall(function() r[k]:Destroy() end) r[k] = nil end end
	for _, x in ipairs(r.fx or {}) do pcall(function() x:Destroy() end) end
	r.fx = {}
	for _, k in ipairs({ "anim", "anim2" }) do if r[k] then pcall(function() r[k]:Stop(0.15) end) r[k] = nil end end
	if r.player and r.player.Parent then r.player:SetAttribute("WebStrain", nil) end
	if r.char and r.char.Parent then r.char:SetAttribute("WebSwing", nil) end
end
local function stop(player, why, vel, aimAt)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	carry[player] = { v = r.strain or 0, t = now() }
	clearWeb(r)
	if why == "release" or why == "auto" or why == "reeled" then
		pcall(function() wEvent:FireClient(player, "release", player, vel, aimAt) end)
		if vel and r.root and r.root.Parent then pcall(function() r.root.AssemblyLinearVelocity = vel end) end
	end
end
Web.stop = stop
-- the snap: both ends whip back, a puff of torn web, a crack
local function snapFX(hand, anchor)
	local mid = hand:Lerp(anchor, 0.55)
	for _, pair in ipairs({ { anchor, mid }, { hand, mid } }) do
		local a, b = pair[1], pair[2]
		local len = (b - a).Magnitude
		if len > 0.1 then
			local p = anchored("WebSnapEnd", Vector3.new(0.28, 0.28, len), CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2), WEB, 0, nil, Enum.Material.Neon)
			local cf2 = CFrame.lookAt(a, b) * CFrame.Angles(math.rad(math.random(-40, 40)), math.rad(math.random(-40, 40)), 0) * CFrame.new(0, 0, -len * 0.08)
			TweenService:Create(p, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, 0.1, len * 0.16), CFrame = cf2, Transparency = 1 }):Play()
			Debris:AddItem(p, 0.35)
		end
	end
	puff(mid, 18, 16)
	local snd = anchored("WebSnapSound", Vector3.new(1, 1, 1), CFrame.new(mid), WEB, 1)
	soundAt(snd, SND.thwip, 0.9, 0.55)
	soundAt(snd, SND.splat, 0.7, 1.7)
	Debris:AddItem(snd, 2)
end
local function snap(player, r)
	local hand = (r.char and r.char.Parent and r.root and r.root.Parent) and handPos(r.char, r.root) or r.plan.anchor
	pcall(snapFX, hand, r.plan.anchor)
	stop(player, "snap")
	carry[player] = { v = 1, t = now() }
	readyAt[player] = now() + CFG.SNAP_CD
	sendCooldown(player, CFG.SNAP_CD)
	pcall(function() wEvent:FireClient(player, "snap", player) end)
end
Web.snap = snap
local function still(r)
	return active[r.player] == r and not r.cleared and alive(r.player, r.char) ~= nil and not frozen(r.char)
		and r.player:GetAttribute("InRound") == true and not r.player:GetAttribute("RoundFrozen") and KitManager:getKitName(r.player) == KIT
end
-- v542 WEB CARRY (real client ws541a on a fresh v541 server: twice a web that should have swung him to the next top left him
-- dangling under it - his own client runs his physics, so the rope/kick/fling from the server did not move him - until it snapped and
-- he drowned). Now the server takes his body for the end of every swing and every lifesaver and carries him along an arc onto the
-- target top (the same way the Phoenix rise and the Kangaroo zip move him), with the white web still drawn to it. Free webs (nothing
-- in reach) and the snap from chaining too many webs are unchanged.
local carrying = {}
Web.carrying = carrying
local function landPoint(top, from)
	local c = top.Position
	local u = unitFlat(from - c, Vector3.new(1, 0, 0))
	local half = math.min(top.Size.X, top.Size.Z) * 0.5
	return Vector3.new(c.X, topOf(top) + CFG.FEET + 0.5, c.Z) + u * math.max(0, half - CFG.LAND_INSET)
end
Web.landPoint = landPoint
local function webCarry(player, char, root, hum, P, why)
	if carrying[player] or not (P and P.top and P.top.Parent) or pillarFalling(P.model) then return false end
	local B = root.Position
	local Lp = landPoint(P.top, B)
	local d = (Lp - B).Magnitude
	local T = math.clamp(d / CFG.CARRY_SPEED, CFG.CARRY_TMIN, CFG.CARRY_TMAX)
	local peak = math.max(B.Y, Lp.Y) + math.clamp(d * 0.18, 5, 22)
	local mid = B:Lerp(Lp, 0.5)
	local ctrl = Vector3.new(mid.X, 2 * peak - 0.5 * (B.Y + Lp.Y), mid.Z)
	local c = { player = player, char = char, root = root, hum = hum, t0 = now(), T = T, B = B, L = Lp, ctrl = ctrl, target = P, why = why, nextOwn = 0, fx = {} }
	local anchorPos = Lp + unitFlat(Lp - B, Vector3.new(0, 0, 1)) * 4 + Vector3.new(0, 34, 0)
	local ok = pcall(function()
		local ap = anchored("WebAnchor", Vector3.new(0.4, 0.4, 0.4), CFrame.new(anchorPos), WEB, 1)
		c.ap = ap
		local a1 = Instance.new("Attachment") a1.Name = "WebAnchorAtt" a1.Parent = ap
		local arm = char:FindFirstChild("Right Arm")
		local hA = arm and (arm:FindFirstChild("RightGripAttachment") or arm:FindFirstChild("WebHandAtt"))
		if not hA and arm then hA = Instance.new("Attachment") hA.Name = "WebHandAtt" hA.Position = Vector3.new(0, -arm.Size.Y * 0.5, 0) hA.Parent = arm end
		if hA then
			local beam = Instance.new("Beam") beam.Name = "WebBeam" beam.Attachment0 = hA beam.Attachment1 = a1 beam.Width0 = 0.34 beam.Width1 = 0.28
			beam.Color = ColorSequence.new(WEB) beam.LightEmission = 0.35 beam.LightInfluence = 0.4 beam.FaceCamera = true beam.Segments = 1 beam.Parent = ap
		end
		pcall(splat, anchorPos, unitFlat(B - anchorPos, Vector3.new(0, 0, 1)))
		for _, x in ipairs(bodyFX(root)) do table.insert(c.fx, x) end
		c.anim = playAnim(hum, ANIM.zip, 0.15, 1, true)
	end)
	pcall(function() root:SetNetworkOwner(nil) end)
	pcall(function() char:SetAttribute("WebSwing", "carry") end)
	carrying[player] = c
	Web.lastCarry = c
	return true
end
Web.webCarry = webCarry
local function endCarry(player, c, landed)
	if carrying[player] ~= c then return end
	carrying[player] = nil
	if c.ap then pcall(function() c.ap:Destroy() end) end
	for _, x in ipairs(c.fx or {}) do pcall(function() x:Destroy() end) end
	if c.anim then pcall(function() c.anim:Stop(0.15) end) end
	pcall(function() c.char:SetAttribute("WebSwing", nil) end)
	if c.root and c.root.Parent then
		pcall(function() c.root.AssemblyLinearVelocity = Vector3.new(0, -4, 0) end)
		pcall(function() c.root:SetNetworkOwner(c.player) end)
	end
	if landed then chainOf[player] = 0 carry[player] = nil end
	c.done = landed and "landed" or "cut"
end
local function carryStep(player, c)
	local root = c.root
	if not (root and root.Parent) or not alive(player, c.char) or frozen(c.char) or player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") or KitManager:getKitName(player) ~= KIT then endCarry(player, c, false) return end
	if not c.target.top.Parent or pillarFalling(c.target.model) then endCarry(player, c, false) return end
	local u = math.clamp((now() - c.t0) / c.T, 0, 1)
	local e = u * u * (3 - 2 * u) * 0.35 + u * 0.65
	local p = c.B * ((1 - e) * (1 - e)) + c.ctrl * (2 * (1 - e) * e) + c.L * (e * e)
	if now() >= c.nextOwn then c.nextOwn = now() + 0.25 pcall(function() root:SetNetworkOwner(nil) end) end
	local f = unitFlat(c.L - c.B, Vector3.new(0, 0, -1))
	root.CFrame = CFrame.lookAt(p, p + f)
	root.AssemblyLinearVelocity = Vector3.new()
	if u >= 1 then endCarry(player, c, true) end
end
Web.carryStep = carryStep
local attach -- v533: forward (step can hand a stalled swing to the lifesaver)
-- one step of an active web (Heartbeat): strain, the auto let-go, landing, the snap
local function step(player, r, dt)
	if not still(r) then stop(player, "gone") return end
	local root = r.root
	local pos, vel = root.Position, root.AssemblyLinearVelocity
	local age = now() - r.t0
	r.strain = r.strain + dt * (CFG.STRAIN_BASE + vel.Magnitude * CFG.STRAIN_SPEED)
	player:SetAttribute("WebStrain", math.floor(math.clamp(r.strain, 0, 1) * 100 + 0.5) / 100)
	if r.beam then
		local s = math.clamp(r.strain, 0, 1)
		local w = 0.34 - 0.2 * s
		if s > 0.72 then w = w * (0.6 + 0.4 * math.abs(math.sin(age * 38))) end -- fraying: it flickers thin
		r.beam.Width0, r.beam.Width1 = w, w * 0.8
		r.beam.Color = ColorSequence.new(WEB:Lerp(Color3.fromRGB(255, 170, 170), math.max(0, s - 0.6) * 1.6))
	end
	if r.strain >= 1 then snap(player, r) return end
	if r.plan.mode == "rescue" then
		local t = r.plan.target.top
		if pos.Y >= topOf(t) + 3.5 then
			local c = t.Position
			local v = unitFlat(c - pos, r.plan.dir) * 30 + Vector3.new(0, 34, 0)
			if flat(c - pos).Magnitude > math.min(t.Size.X, t.Size.Z) * 0.5 + 4 then -- v535: still well out from the top's edge: a real arc onto it
				v = flingVel(r, pos, vel)
			end
			stop(player, "reeled", v)
		end
		return
	end
	if age > 0.45 and grounded(r.char, root) then stop(player, "landed") chainOf[player] = 0 return end
	-- v530 (real client ws528a: a free swing reached the next top and the rope dragged him back off it): standing on / just above
	-- any top that isn't the one he left = he got there, let go
	if age > 0.3 then
		for _, P in ipairs(pillars()) do
			if (not r.plan.own or P.model ~= r.plan.own.model) and onTop(P.top, pos, 0) and pos.Y >= topOf(P.top) + 1 and pos.Y <= topOf(P.top) + 9 then
				stop(player, "landed", nil) chainOf[player] = 0 return
			end
		end
	end
	-- v533 (real client ws530a) + v535 (real client ws533a: a web off the edge of the middle pillar with no standing pillar ahead left
	-- him dangling just under the edge until it snapped and he drowned - the v533 rescue only woke when he was 6+ studs below a top):
	-- a web still hanging after HANG_MAX s, or stalled (slow) after 1.2 s, and he is not over a top -> the lifesaver reels him up
	-- onto the nearest standing top (any height below it). Not a new web in the chain.
	local function toLifesaver()
		for _, P in ipairs(pillars()) do if onTop(P.top, pos, 0) and pos.Y >= topOf(P.top) - 1 then return false end end
		local plan = choose(r.char, pos, r.plan.dir, true)
		if plan.mode ~= "rescue" then return false end
		local hum, char = r.hum, r.char
		local chain, strain = r.chain, r.strain
		local chainNow = chainOf[player]
		stop(player, "stall")
		chainOf[player] = chainNow
		return webCarry(player, char, root, hum, plan.target, "lifesaver") -- v542: the lifesaver carries him (was a winch rope his client ignored)
	end
	if r.plan.mode ~= "rescue" and not grounded(r.char, root) and (age > CFG.HANG_MAX or (age > 1.2 and flat(vel).Magnitude < 8)) then
		if toLifesaver() then return end
	end
	-- past the bottom of the swing and rising: let go toward the target
	local along = flat(pos - r.plan.anchor):Dot(r.plan.dir)
	local pastAt = r.plan.mode == "swing" and 0 or r.len * 0.3 -- v530: free swings let go sooner (0.55 -> 0.3 of the rope)
	if age > 0.3 and along > pastAt and vel.Y > -5 then
		if r.plan.mode == "free" then -- v535: a free swing flings him on only toward a standing top he can reach; over open sea it reels him back
			local fwd = unitFlat(vel, r.plan.dir)
			local any = false
			for _, P in ipairs(pillars()) do
				if (not r.plan.own or P.model ~= r.plan.own.model) and not pillarFalling(P.model) then
					local v2 = flat(P.top.Position - pos)
					if v2.Magnitude <= CFG.RANGE and v2.Magnitude > 1 and v2.Unit:Dot(fwd) > math.cos(math.rad(CFG.WIDE_CONE)) then any = true break end
				end
			end
			if not any then -- (v536: nothing to fling toward: the lifesaver, or - still over a top - just let go, no fling off it)
				if toLifesaver() then return end
				stop(player, "release", Vector3.new(vel.X * 0.15, math.max(vel.Y, 0) * 0.5 + 6, vel.Z * 0.15))
				return
			end
		end
		if r.plan.mode == "swing" and r.plan.target then -- v542: the server finishes the swing onto the target (no physics fling)
			local char, hum, P = r.char, r.hum, r.plan.target
			stop(player, "carry")
			if webCarry(player, char, root, hum, P, "swing") then return end
		end
		local v, T = flingVel(r, pos, vel)
		if active[player] == r then
			stop(player, "auto", v, T)
		else -- v570 (Gritz): already stopped for a carry that failed (target pillar gone): still give the fling
			pcall(function() wEvent:FireClient(player, "release", player, v, T) end)
			if root.Parent then pcall(function() root.AssemblyLinearVelocity = v end) end
		end
		return
	end
	-- v542: a swing that has not let go after SWING_CARRY_T s (dangling under the web on the real client) -> carried onto its target
	if r.plan.mode == "swing" and r.plan.target and age > CFG.SWING_CARRY_T then
		local char, hum, P = r.char, r.hum, r.plan.target
		stop(player, "carry")
		if not webCarry(player, char, root, hum, P, "swing-late") then toLifesaver() end
	end
end
Web.step = step
function attach(player, char, root, hum, aim, forcedPlan) -- (v533: the local is declared above step; forcedPlan = the stall rescue)
	local pos = root.Position
	local plan = forcedPlan or choose(char, pos, aim)
	if plan.mode == "rescue" then -- v542: the lifesaver is a server carry onto the nearest standing top
		readyAt[player] = now() + CFG.GAP
		webCarry(player, char, root, hum, plan.target, "lifesaver")
		return nil
	end
	if plan.mode == "free" and not forcedPlan then -- v536 (real client ws535a: on the middle pillar late in the round with every other
		-- pillar gone, a press gave a free swing that carried him off the edge, the web snapped and he drowned): no standing pillar
		-- in reach anywhere = no web (the press is not spent)
		local any = false
		for _, P in ipairs(pillars()) do
			if (not plan.own or P.model ~= plan.own.model) and not pillarFalling(P.model) and flat(P.top.Position - pos).Magnitude <= CFG.RANGE then any = true break end
		end
		if not any then fail(player, "No pillar in reach!") return end
	end
	local onGround = grounded(char, root)
	if onGround then chainOf[player] = 0 end
	local chain = (chainOf[player] or 0) + 1
	if chain > CFG.MAX_CHAIN then fail(player, "Land to rest your webs!") return end
	chainOf[player] = chain
	local c = carry[player]
	local left = c and math.max(0, c.v - (now() - c.t) * CFG.CARRY_DECAY) or 0
	if onGround then left = 0 end
	local r = { player = player, char = char, root = root, hum = hum, plan = plan, fx = {}, t0 = now(), chain = chain }
	r.strain = math.min(0.9, math.max(left * 0.6, CFG.CHAIN_STRAIN * (chain - 1)))
	if plan.mode == "rescue" then r.strain = math.min(r.strain, CFG.RESCUE_STRAIN) end -- v540
	readyAt[player] = now() + CFG.GAP
	-- the anchor: an invisible anchored part high above the gap, a web splat stuck there
	local ap = anchored("WebAnchor", Vector3.new(0.4, 0.4, 0.4), CFrame.new(plan.anchor), WEB, 1)
	r.anchorPart = ap
	local a1 = Instance.new("Attachment") a1.Name = "WebAnchorAtt" a1.Parent = ap
	local a0 = Instance.new("Attachment") a0.Name = "WebSwingAtt" a0.Position = Vector3.new(0, 0.6, 0) a0.Parent = root
	r.a0, r.a1 = a0, a1
	local L = (plan.anchor - (pos + Vector3.new(0, 0.6, 0))).Magnitude
	r.len = L
	local rope = Instance.new("RopeConstraint") rope.Name = "WebRope" rope.Attachment0 = a0 rope.Attachment1 = a1 rope.Length = L rope.Visible = false rope.Restitution = 0
	if plan.mode == "rescue" then
		rope.WinchEnabled = true rope.WinchTarget = 2 rope.WinchSpeed = CFG.WINCH_SPEED rope.WinchForce = 4e6 rope.WinchResponsiveness = 60
	end
	rope.Parent = root
	r.rope = rope
	local okm, mass = pcall(function() return root.AssemblyMass end)
	if not okm or type(mass) ~= "number" then mass = 10 end
	local vf = Instance.new("VectorForce") vf.Name = "WebLift" vf.Attachment0 = a0 vf.RelativeTo = Enum.ActuatorRelativeTo.World vf.ApplyAtCenterOfMass = true
	vf.Force = Vector3.new(0, mass * Workspace.Gravity * CFG.ANTI, 0) vf.Parent = root
	r.force = vf
	-- the white web everyone sees: hand -> anchor
	local arm = char:FindFirstChild("Right Arm")
	local hA = arm and (arm:FindFirstChild("RightGripAttachment") or arm:FindFirstChild("WebHandAtt"))
	if not hA and arm then hA = Instance.new("Attachment") hA.Name = "WebHandAtt" hA.Position = Vector3.new(0, -arm.Size.Y * 0.5, 0) hA.Parent = arm end
	local beam = Instance.new("Beam") beam.Name = "WebBeam" beam.Attachment0 = hA or a0 beam.Attachment1 = a1 beam.Width0 = 0.34 beam.Width1 = 0.28
	beam.Color = ColorSequence.new(WEB) beam.LightEmission = 0.35 beam.LightInfluence = 0.4 beam.FaceCamera = true beam.Segments = 1 beam.Transparency = NumberSequence.new(0)
	beam.Parent = ap
	r.beam = beam
	pcall(splat, plan.anchor, unitFlat(pos - plan.anchor, Vector3.new(0, 0, 1)))
	soundAt(root, SND.thwip, 0.8, 1 + math.random() * 0.15)
	for _, x in ipairs(bodyFX(root)) do table.insert(r.fx, x) end
	r.anim = playAnim(hum, ANIM.shoot, 0.05, N11A and 1 or 1.3)
	r.anim2 = playAnim(hum, ANIM.zip, 0.2, 1, true)
	char:SetAttribute("WebSwing", plan.mode)
	player:SetAttribute("WebStrain", r.strain)
	-- the catch: from standing he leaps off; mid-air a push along the swing (his own client applies it: it owns his physics)
	local kick
	if plan.mode == "rescue" then kick = Vector3.new(0, 12, 0)
	elseif onGround then
		-- the leap must carry him off his own top before he comes down (lift halves gravity: airtime = 2 * KICK_UP / (g / 2))
		local fwd = CFG.KICK_F
		if plan.own then
			local air = 2 * CFG.KICK_UP / (Workspace.Gravity * (1 - CFG.ANTI))
			fwd = math.clamp((edgeDist(plan.own.top, pos, plan.dir) + 7) / air, CFG.KICK_F, 85)
		end
		kick = plan.dir * fwd + Vector3.new(0, CFG.KICK_UP, 0)
	else kick = plan.dir * CFG.AIR_KICK end
	active[player] = r
	Web.last = r
	pcall(function() wEvent:FireClient(player, "attach", player, plan.anchor, kick, onGround) end)
	return r
end
Web.attach = attach
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) then return end
	if carrying[player] then return end -- v542
	local r = active[player]
	if r then -- press again = let go
		if r.plan.mode == "rescue" then return end
		local v, T = flingVel(r, root.Position, root.AssemblyLinearVelocity)
		stop(player, "release", v, T)
		return
	end
	if (readyAt[player] or 0) > now() then return end
	local a = aimOf[player]
	local aim = (a and now() - a.t <= CFG.AIM_FRESH) and a.v or unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
	attach(player, char, root, hum, aim)
end
Web.press = press
game:GetService("RunService").Heartbeat:Connect(function(dt)
	for player, c in pairs(carrying) do
		local ok, err = pcall(carryStep, player, c)
		if not ok then warn("[WebShooterServer] carry: " .. tostring(err)) endCarry(player, c, false) end
	end
	for player, r in pairs(active) do
		local ok, err = pcall(step, player, r, dt)
		if not ok then warn("[WebShooterServer] step: " .. tostring(err)) stop(player, "error") end
	end
end)

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "WebShooterPress", 8, 1) then return end -- (assistant, Nov 10 code health) same limit as Flash / Kangaroo / Swimmer
		task.spawn(press, player)
	end)
end
wEvent.OnServerEvent:Connect(function(player, what, v)
	if what == "aim" and typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z and math.abs(v.X) <= 2 and math.abs(v.Z) <= 2 then -- (assistant, Oct 31 sweep) inf/huge aim rejected
		local f = flat(v)
		if f.Magnitude > 0.05 then aimOf[player] = { v = f.Unit, t = now() } end
	elseif what == "let" then -- Space while swinging = let go
		local r = active[player]
		if r and r.plan.mode ~= "rescue" and r.root and r.root.Parent and now() - r.t0 > 0.15 then
			local v, T = flingVel(r, r.root.Position, r.root.AssemblyLinearVelocity)
			stop(player, "release", v, T)
		end
	end
end)
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then stop(player, "round") readyAt[player] = nil chainOf[player] = nil carry[player] = nil end end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function() if player:GetAttribute("RoundFrozen") then stop(player, "frozen") end end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
	player.CharacterAdded:Connect(function(c) local h = c:WaitForChild("Humanoid", 10) if h then h.Died:Connect(function() stop(player, "died") end) end end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player) stop(player, "left") readyAt[player] = nil aimOf[player] = nil chainOf[player] = nil carry[player] = nil end)
print("[WebShooterServer] Ready (v542 Web Swing + carry)")
