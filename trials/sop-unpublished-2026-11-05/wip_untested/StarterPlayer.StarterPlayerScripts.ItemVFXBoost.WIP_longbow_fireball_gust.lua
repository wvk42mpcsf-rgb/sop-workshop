-- StarterPlayer.StarterPlayerScripts.ItemVFXBoost
-- ItemVFXBoost (LocalScript, StarterPlayer.StarterPlayerScripts) - overnight job B, vfx lane, Nov 2 2026.
-- The owner (Nov 1): "work on the effects and improve the vfx of every item to make it crazier". LOOK ONLY: this layers a
-- louder, premium-but-readable set of effects ON TOP of the existing item looks (RevampFX, LabFX, ItemFeel, ItemJuice keep
-- running exactly as before) for all 25 round items, using the shared budgeted helper ReplicatedStorage.ItemSystem.ItemVFX:
--   * HOLD GLOW: a few glitter specks around every held item (everyone sees it) + a small pop when it is equipped
--   * CHARGE-UP: energy pulled into the item while its charge / draw / wind-up animation plays (Bow, throws, Hookshot,
--     Firework Rocket, Rubber Ball, Thunder Bat, lab wind-ups), gold when fully charged, a burst on release
--   * LAUNCH: a muzzle burst where every projectile leaves the hand + a bright colour trail with sparkles on it in flight
--   * IMPACT: flash + light, spark burst, upright shockwave ring, falling sparks, debris chunks (by the item's hit weight),
--     on every hit, wall/floor stop and explosion; the victim gets a ring + stars
--   * per-item finishers: Slam Hammer / Magma Wrench / Comet Gauntlet ground slams, Fireball / Black Hole / Firework
--     explosions, Swap Blaster portals, Freeze Ray beam, Hookshot zip trail, Launch Pad / Spring / Jelly bounces, Turbo Soda
--     and Phoenix Feather trails, Shadow Knife blinks, Wind Sword parries, Bubble Wand pops, and more (see onItemFX / onLab)
--   * a LIGHT camera shake only for impacts near you (falls off with distance; Settings Camera Shake off / Reduced Motion =
--     none). Settings Disable Visual Effects = none of this; Low Detail / Particles Low / slow phones = 40% particles.
-- It only LISTENS to the remotes the servers already fire (ItemRemotes.ItemFX, LabItemsFX); it sends nothing, changes no
-- number, and everything it makes is local and cleaned up by Debris. ROLLBACK: delete this LocalScript.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local V = require(IS:WaitForChild("ItemVFX"))
local Defs = require(IS:WaitForChild("ItemDefs"))
local Feel = nil
pcall(function() Feel = require(IS:WaitForChild("ItemFeel", 5)) end)
local PFX = nil
pcall(function() PFX = require(IS:WaitForChild("ProjectileFX", 5)) end)

local Boost = { counts = {}, VERSION = "vfx3-r9", HUD = {} }
_G.SOPItemVFXBoost = Boost
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 205, 70)
local function count(k) Boost.counts[k] = (Boost.counts[k] or 0) + 1 end
local function weight(id) return (Feel and Feel.class and Feel.class(id)) or "medium" end
local function col(id) return (V.colors(id)) end
local function rootOf(m) return typeof(m) == "Instance" and m:FindFirstChild("HumanoidRootPart") or nil end
local function v3(p) return typeof(p) == "Vector3" and p or nil end
local function heldTool(char)
	local t = typeof(char) == "Instance" and char:FindFirstChildOfClass("Tool")
	return t or nil
end
local function idOf(tool)
	if not tool then return nil end
	local id = tool:GetAttribute("ItemId")
	if not id and Defs.ByTool then id = Defs.ByTool[tool.Name] end
	return id
end
local function handleOf(tool) return tool and (tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart", true)) or nil end
local function mineOrNear(pos, r)
	local me = rootOf(player.Character)
	return me and typeof(pos) == "Vector3" and (me.Position - pos).Magnitude <= (r or 25)
end
-- timed trail on a character's root (zip / boost / ride); one at a time per character
local trails = setmetatable({}, { __mode = "k" })
local function rootTrail(char, color, dur, width)
	local r = rootOf(char)
	if not r then return end
	local old = trails[r]
	if old and old.Parent then old:Destroy() end
	local a = r:FindFirstChild("VFXTrailA") if a then a:Destroy() end
	local b = r:FindFirstChild("VFXTrailB") if b then b:Destroy() end
	local tr = V.trail(r, color, { width = width or 1.6, life = 0.35 })
	if not tr then return end
	trails[r] = tr
	local a0, a1 = tr.Attachment0, tr.Attachment1
	task.delay(math.clamp(tonumber(dur) or 1, 0.2, 8), function()
		if tr.Parent then tr.Enabled = false end
		local sp = a0 and a0:FindFirstChild("VFXTrailSparkle") if sp then sp.Enabled = false end
		Debris:AddItem(tr, 0.5) if a0 then Debris:AddItem(a0, 0.5) end if a1 then Debris:AddItem(a1, 0.5) end
	end)
end
Boost.rootTrail = rootTrail

-- ===================== 1. HOLD GLOW + equip pop (every character) =====================
local function holdGlow(tool)
	local id = idOf(tool)
	if not id or V.off() then return end
	local h = handleOf(tool)
	if not h or h:FindFirstChild("VFXHoldGlow") then return end
	local c, hot = V.colors(id)
	count("equip")
	V.burst(h.Position, c, 0.45)
	if V.low() then return end
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "VFXHoldGlow"
	pe.Texture = V.TEX.spark
	pe.Color = ColorSequence.new(hot, c)
	pe.LightEmission = 1 pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.32), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.15, 1)
	pe.Lifetime = NumberRange.new(0.45, 0.7)
	pe.Speed = NumberRange.new(0.4, 1.2)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = Vector3.new(0, 1.5, 0)
	pe.Rate = 5 -- ~3 alive per held item
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.Parent = h
	tool.AncestryChanged:Connect(function()
		if not tool.Parent or not tool.Parent:FindFirstChildOfClass("Humanoid") then if pe.Parent then pe:Destroy() end end
	end)
end
local function watchChar(ch)
	if not ch then return end
	ch.ChildAdded:Connect(function(c) if c:IsA("Tool") then task.defer(holdGlow, c) end end)
	for _, c in ipairs(ch:GetChildren()) do if c:IsA("Tool") then task.defer(holdGlow, c) end end
end

-- ===================== 2. CHARGE-UP (animation driven, so everyone sees everyone's) =====================
local chargeAnim = {} -- anim asset number -> { [itemId] = true }
local function animNums(name)
	local out = {}
	for _, rig in ipairs({ "R6", "R15" }) do
		local v = Defs.Anims and Defs.Anims[rig] and Defs.Anims[rig][name]
		local num = v and tonumber(string.match(tostring(v), "%d+"))
		if num then table.insert(out, num) end
	end
	return out
end
for id, d in pairs(Defs.Items or {}) do
	local a = type(d) == "table" and d.anims
	if a then
		for _, key in ipairs({ "charge", "draw", "windup" }) do
			local v = a[key]
			for _, n in ipairs(type(v) == "table" and v or { v }) do
				if type(n) == "string" then
					for _, num in ipairs(animNums(n)) do chargeAnim[num] = chargeAnim[num] or {} chargeAnim[num][id] = true end
				end
			end
		end
	end
end
Boost.chargeAnim = chargeAnim
local charging = setmetatable({}, { __mode = "k" }) -- char -> stop()
local function startCharge(char, id, full, dur)
	if not char or charging[char] then return nil end
	local tool = heldTool(char)
	local h = handleOf(tool)
	if not h then return nil end
	local tip = tool:FindFirstChild("RodTip", true)
	count("charge")
	local stop = V.charge((tip and tip:IsA("Attachment")) and tip or h, col(id), { full = full or 0.9, dur = dur, size = 1 })
	charging[char] = stop
	if dur then task.delay(dur, function() if charging[char] == stop then charging[char] = nil end end) end
	return stop
end
local function endCharge(char, fire)
	local s = char and charging[char]
	if s then charging[char] = nil pcall(s, fire) end
end
Boost.startCharge, Boost.endCharge = startCharge, endCharge
local hooked = setmetatable({}, { __mode = "k" })
local function hookHum(hum)
	if hooked[hum] then return end
	local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5)
	if not animator then return end
	hooked[hum] = true
	animator.AnimationPlayed:Connect(function(track)
		local an = track and track.Animation
		local num = an and tonumber(string.match(tostring(an.AnimationId), "%d+"))
		local set = num and chargeAnim[num]
		if not set then return end
		local char = hum.Parent
		local id = idOf(heldTool(char))
		if not id or not set[id] then return end
		local stop = startCharge(char, id, 0.9)
		if not stop then return end
		track.Stopped:Connect(function() if charging[char] == stop then endCharge(char, true) end end)
	end)
end
local charHooked = setmetatable({}, { __mode = "k" })
local function hookChar(ch)
	if not ch or charHooked[ch] then return end
	charHooked[ch] = true
	watchChar(ch)
	local hum = ch:FindFirstChildOfClass("Humanoid") or ch:WaitForChild("Humanoid", 5)
	if hum then hookHum(hum) end
	ch.ChildRemoved:Connect(function(c) if c:IsA("Tool") then endCharge(ch, false) end end)
end
local function hookPlayer(p)
	p.CharacterAdded:Connect(function(ch) task.spawn(hookChar, ch) end)
	if p.Character then task.spawn(hookChar, p.Character) end
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(hookPlayer, p) end
-- bots / dummies (models with a Humanoid that are not players) also get hold glow + charge when they show up in Workspace
Workspace.ChildAdded:Connect(function(m)
	if m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then
		task.delay(0.2, function() if m.Parent and m:FindFirstChildOfClass("Humanoid") then hookChar(m) end end)
	end
end)

-- ===================== 3. LAUNCH + TRAIL for every projectile ProjectileFX draws =====================
local projItem = {} -- server projectile id -> item id (from "proj"), for projEnd
local function onProjectileModel(m)
	if not PFX or not PFX._live then return end
	local entry
	for _, p in pairs(PFX._live) do if p.model == m then entry = p break end end
	if not entry then return end
	local id = entry.itemId
	local c = col(id)
	local main = m:IsA("BasePart") and m or (m:IsA("Model") and (m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)))
	count("launch")
	local w = weight(id)
	local size = (w == "huge" and 1.4) or (w == "heavy" and 1.2) or (w == "medium" and 1) or 0.8
	if typeof(entry.origin) == "Vector3" then V.muzzle(entry.origin, entry.v0, c, size) end
	if main then
		local ext = (main.Size.X + main.Size.Y) / 2
		V.trail(main, c, { width = math.clamp(ext * 1.2, 0.35, 1.6), life = 0.3, rate = 18 })
	end
end
do -- ProjectileFX makes Workspace.SOPItemFX lazily on the first shot; make it now (same name, it reuses it) so the hook is always on
	local f = Workspace:FindFirstChild("SOPItemFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "SOPItemFX"
		f.Parent = Workspace
	end
	f.ChildAdded:Connect(function(m) task.defer(onProjectileModel, m) end)
	Boost.projHook = true
end

-- ===================== 4. the server's item broadcasts =====================

-- ===================== feel2 r2: each item's SIGNATURE hit (its own shape, not the same burst recoloured) =====================
-- Used by hitFx for the item that landed the hit; items without one keep the r1 preset (V.impact by weight).
local UP = Vector3.new(0, 1, 0)
local function headOf(model)
	return typeof(model) == "Instance" and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")) or nil
end
local function feetOf(model, pos)
	local r = rootOf(model)
	return r and (r.Position - Vector3.new(0, 2.8, 0)) or pos
end
local function nearShake(i, pos, r) V.shake(i, pos, r or 18) end
local SIG = {}
local SIG_OWN = { BubbleWand = true }
SIG.Longbow = function(pos, c, dir, model, power) -- a clean PIERCE; how HARD you drew reads on the target: a light shot is a thin streak, a full draw punches through gold with a bullseye
	local p = type(power) == "number" and power or 35 -- knock 20 (barely drawn) .. 50 (full draw)
	local t = math.clamp((p - 20) / 30, 0, 1)
	local gold = Color3.fromRGB(255, 215, 80)
	V.rays(pos, t > 0.8 and gold or WHITE, 0.9 + t * 0.6, { dir = dir, spread = 18 - t * 6, n = 5 + math.floor(t * 4) })
	V.ring(pos, 1.6 + t * 1.2, WHITE, { normal = dir, dur = 0.2, thick = 0.2 })
	task.delay(0.05, function() V.ring(pos + (dir or UP) * (1.5 + t * 2), 1.2 + t * 0.8, c, { normal = dir, dur = 0.2, thick = 0.2 }) end)
	if t > 0.8 then -- full draw: the bullseye, two rings snapping inward onto the hit
		task.delay(0.1, function() V.ring(pos, 3.4, gold, { normal = dir, dur = 0.16, thick = 0.15 }) end)
		task.delay(0.16, function() V.ring(pos, 1.7, gold, { normal = dir, dur = 0.14, thick = 0.15 }) end)
	end
end
SIG.RubberBall = function(pos, c) -- BOING: two bouncy rings one after the other + a little pastel star
	task.delay(0.08, function() V.ring(pos, 4.2, WHITE, { dur = 0.28, thick = 0.25 }) end)
	task.delay(0.16, function() V.ring(pos, 5.6, c, { dur = 0.3, thick = 0.2 }) end)
	V.pow(pos, c, 0.8, { points = 6 })
end
SIG.SpringGlove = function(pos, c, dir) -- comic POW: big yellow star + speed lines along the punch
	V.pow(pos, Color3.fromRGB(255, 220, 60), 1.5, { points = 8 })
	V.rays(pos, c, 1.2, { dir = dir, spread = 45, n = 7 })
end
SIG.SlamHammer = function(pos, c, dir, model) -- BONK: a star on the head + dizzy stars circling it
	local h = headOf(model)
	V.pow((h and h.Position + UP) or pos, c, 1.1, { points = 7 })
	if h then V.dizzy(h, Color3.fromRGB(255, 230, 100), 1.1) end
	nearShake(0.25, pos)
end
SIG.ThunderBat = function(pos, c) -- a forked bolt drops out of the sky onto them + scorch cracks
	local top = pos + Vector3.new((math.random() - 0.5) * 6, 18, (math.random() - 0.5) * 6)
	V.bolt(top, pos, c, { segs = 7, width = 0.4 })
	V.cracks(pos - Vector3.new(0, 2.6, 0), 5, c, 6)
	nearShake(0.3, pos, 24)
end
SIG.FrostAxe = function(pos, c, dir, model) -- ice: shards flying off + crystal spikes jutting out of the floor around them
	V.shards(pos, Color3.fromRGB(170, 235, 255), 6, { dir = dir, size = 1.4 })
	V.spikes(feetOf(model, pos), Color3.fromRGB(150, 225, 255), 7, 2.8, { height = 4.2 })
end
SIG.ShadowKnife = function(pos, c, dir) -- an X of two dark slashes + a wisp of shadow
	V.slash(pos, dir, c, 0.9, { roll = 45 })
	task.delay(0.05, function() V.slash(pos, dir, Color3.fromRGB(230, 200, 255), 0.9, { roll = -45 }) end)
	V.smoke(pos, Color3.fromRGB(40, 20, 60), 0.7)
end
SIG.MagmaWrench = function(pos, c, dir, model) -- molten: lava spikes out of the floor + embers spraying up
	V.spikes(feetOf(model, pos), Color3.fromRGB(255, 110, 20), 6, 2.6, { height = 3.6 })
	V.sparks(pos, Color3.fromRGB(255, 150, 40), 10, UP, { speed = 40, spread = 30 })
end
SIG.WindSword = function(pos, c, dir) -- a wide crescent slash + white wind lines carrying on past them
	V.slash(pos, dir, c, 1.4, { arc = 170 })
	task.delay(0.06, function() V.slash(pos, dir, WHITE, 1.1, { arc = 140, roll = 20 }) end)
end
SIG.BubbleWand = function(pos, c) -- a soap POP: bubbles spray out and float up + a glinting ring
	V.bubbles(pos, c, 14, { size = 0.8 })
	V.ring(pos, 3, WHITE, { normal = UP, dur = 0.3, thick = 0.2 })
	nearShake(0.15, pos)
end
SIG.CometGauntlet = function(pos, c, dir) -- a meteor hit: hot core + star sparks + streaks up
	V.collapse(pos, 5, Color3.fromRGB(255, 220, 140), { dur = 0.15 })
	V.sparks(pos, Color3.fromRGB(255, 230, 140), 10, UP, { speed = 46, spread = 50 })
	V.pow(pos + UP * 1.5, Color3.fromRGB(255, 200, 90), 1.1, { points = 6 })
end
SIG.FreezeRay = function(pos, c, dir) -- ice crack: glassy shards + a frost ring
	V.shards(pos, Color3.fromRGB(190, 240, 255), 8, { size = 1.2 })
end
SIG.Hookshot = function(pos, c, dir) -- CLANK: metal chips + sparks off the claw
	V.shards(pos, Color3.fromRGB(210, 215, 225), 6, { dir = dir and -dir, size = 0.8, dist = 5 })
end
Boost.SIG = SIG

-- ===================== r4: WHERE DID THAT COME FROM? =====================
-- A small chevron at the screen edge points at whoever just hit YOU (any old item or lab hit), tracks them for ~1 s and fades.
-- HUD info, not decoration: it shows even with Visual Effects off. One per attacker (a second hit refreshes it), at most 4.
-- Item lanes can call _G.SOPItemVFXBoost.hitDir(fromPos | attackerUserId) for their own hits.
local HD_MAX, HD_LIFE, HD_HOLD = 4, 1.0, 0.35
local HD_COL = Color3.fromRGB(255, 72, 56)
local hd = { slots = {}, gui = nil, conn = nil }
-- pure: the on-screen angle (radians, 0 = top of the screen, clockwise) of a world point for a camera CFrame
function Boost.hitDirAngle(camCF, fromPos)
	-- yaw only (flattened camera axes), so looking up or down never flips it
	local d = fromPos - camCF.Position
	local lk, rt = camCF.LookVector, camCF.RightVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	if fwd.Magnitude < 1e-3 then fwd = Vector3.new(camCF.UpVector.X, 0, camCF.UpVector.Z) * (lk.Y > 0 and -1 or 1) end
	if fwd.Magnitude < 1e-6 then return nil end
	fwd = fwd.Unit
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local x, z = d:Dot(right), d:Dot(fwd)
	if math.abs(x) < 1e-6 and math.abs(z) < 1e-6 then return nil end
	return math.atan2(x, z)
end
local function hdGui()
	if hd.gui and hd.gui.Parent then return hd.gui end
	local pg = nil
	pcall(function() pg = player:FindFirstChildOfClass("PlayerGui") end)
	if not pg then return nil end
	local g = Instance.new("ScreenGui")
	g.Name = "SOPHitDir"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 5
	g.Parent = pg
	hd.gui = g
	return g
end
local function hdChevron(g)
	local c = Instance.new("Frame")
	c.Name = "Chevron"
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Size = UDim2.fromOffset(50, 20)
	c.BackgroundTransparency = 1
	c.Parent = g
	local bars = {}
	for i, s in ipairs({ -1, 1 }) do
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.fromOffset(28, 6)
		b.Position = UDim2.new(0.5, s * 10, 0.5, 3)
		b.Rotation = s * 36 -- left bar "/", right bar "\": a ^ whose tip points at the attacker
		b.BorderSizePixel = 0
		b.BackgroundColor3 = HD_COL
		b.Parent = c
		local st = Instance.new("UIStroke")
		st.Color = Color3.new(0, 0, 0)
		st.Transparency = 0.3
		st.Thickness = 1.5
		st.Parent = b
		Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
		bars[i] = { b, st }
	end
	return { frame = c, bars = bars }
end
local function hdStep()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local R = math.min(vp.X, vp.Y) * 0.3
	local now = os.clock()
	local alive = 0
	for key, s in pairs(hd.slots) do
		local age = now - s.t0
		if age > HD_LIFE or not s.ui.frame.Parent then
			s.ui.frame:Destroy()
			hd.slots[key] = nil
		else
			alive += 1
			local from = s.pos
			if s.owner then
				local op = Players:GetPlayerByUserId(s.owner)
				local r = op and rootOf(op.Character)
				if r then from = r.Position s.pos = from end
			end
			local a = from and Boost.hitDirAngle(cam.CFrame, from)
			if a then
				s.ui.frame.Position = UDim2.fromOffset(vp.X / 2 + math.sin(a) * R, vp.Y / 2 - math.cos(a) * R)
				s.ui.frame.Rotation = math.deg(a)
			end
			local k = age < HD_HOLD and 0 or (age - HD_HOLD) / (HD_LIFE - HD_HOLD)
			local pop = age < 0.08 and (1.35 - age / 0.08 * 0.35) or 1
			s.ui.frame.Size = UDim2.fromOffset(50 * pop, 20 * pop)
			for _, b in ipairs(s.ui.bars) do
				b[1].BackgroundTransparency = k
				b[2].Transparency = 0.3 + 0.7 * k
			end
		end
	end
	if alive == 0 and hd.conn then hd.conn:Disconnect() hd.conn = nil end
end
function Boost.hitDir(from)
	local ok, err = pcall(function()
		local owner, pos = nil, nil
		if type(from) == "number" then
			owner = from
			local op = Players:GetPlayerByUserId(from)
			if op == player then return end
			local r = op and rootOf(op.Character)
			pos = r and r.Position
		elseif typeof(from) == "Vector3" then
			pos = from
		end
		if not pos then return end
		local g = hdGui()
		if not g then return end
		local key = owner or "pos"
		local s = hd.slots[key]
		if not s then
			local n = 0
			for _ in pairs(hd.slots) do n += 1 end
			if n >= HD_MAX then return end
			s = { ui = hdChevron(g) }
			hd.slots[key] = s
		end
		s.t0, s.pos, s.owner = os.clock(), pos, owner
		count("hitDir")
		if not hd.conn then hd.conn = game:GetService("RunService").RenderStepped:Connect(hdStep) end
		hdStep()
	end)
	if not ok then count("errors") Boost.lastError = "hitDir: " .. tostring(err) end
	return ok
end

-- it hit ME -> point at who did it (tracks their live position); nobody to point at (unknown attacker / my own blast) = nothing
function Boost.hitOnMe(model, ownerId)
	if typeof(model) ~= "Instance" or not player or model ~= player.Character then return end
	if type(ownerId) == "number" and ownerId == player.UserId then return end
	local op = type(ownerId) == "number" and Players:GetPlayerByUserId(ownerId)
	if op and rootOf(op.Character) then Boost.hitDir(ownerId) return end
	-- Nov 2 day 2: a BOT's hit (ownerId 0 / no player) showed no chevron at all, and bots are most opponents in small
	-- servers. The push itself says where it came from: a knock sends you AWAY from its source, so once your body is
	-- moving (a few frames after the hit) the chevron points back along that motion. No guessing at who did it.
	if Boost._hitMeBusy then return end
	Boost._hitMeBusy = true
	task.spawn(function()
		local r0 = rootOf(model)
		local p0 = r0 and r0.Position
		local t0 = os.clock()
		while os.clock() - t0 < 0.3 do
			task.wait()
			local r = rootOf(model)
			if not r then break end
			local v = r.AssemblyLinearVelocity
			local f = Vector3.new(v.X, 0, v.Z)
			if f.Magnitude < 10 and p0 then
				local d = r.Position - p0
				f = Vector3.new(d.X, 0, d.Z)
				if f.Magnitude < 1.5 then f = Vector3.zero end
			end
			if f.Magnitude > 0.1 then
				pcall(Boost.hitDir, r.Position - f.Unit * 10)
				break
			end
		end
		Boost._hitMeBusy = false
	end)
end

local function hitFx(id, pos, model, ownerId, power)
	pos = v3(pos)
	if not pos then return end
	count("hit")
	local c = col(id)
	local dir
	local op = ownerId and Players:GetPlayerByUserId(ownerId)
	local ar = op and rootOf(op.Character)
	if ar then
		local d = pos - ar.Position
		d = Vector3.new(d.X, 0, d.Z)
		if d.Magnitude > 0.1 then dir = d.Unit end
	end
	local s = SIG[id]
	-- the r1 punch (flash, burst, ring, rays) stays under every hit; the item's own SIGNATURE shape goes on top of it
	-- (signature shapes are mostly parts, so they never fight the particle budget); BubbleWand's pop is its own thing
	if not (s and SIG_OWN[id]) then V.impact(pos, c, weight(id), { dir = dir, shakeRadius = 18, debris = s == nil }) end
	if s then count("sig") s(pos, c, dir, model, power) end
	if typeof(model) == "Instance" then V.hitFeedback(model, c, power) end
	Boost.hitOnMe(model, ownerId)
end
Boost.hitFx = hitFx

local function slamFx(pos, radius, color, fire)
	pos = v3(pos)
	if not pos then return end
	count("slam")
	radius = radius or 8
	V.shockwave(pos, radius * 1.3, color)
	V.cracks(pos, radius * 0.9, color, 7)
	V.rays(pos + Vector3.new(0, 0.5, 0), color, 1.3, { dir = Vector3.new(0, 1, 0), spread = 75, n = 10 })
	V.dust(pos, nil, math.clamp(radius / 5, 1, 2.6))
	V.debris(pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(150, 140, 125), 7, 0.75, { up = 38, out = 20 })
	if fire then V.sparks(pos, color, 14, Vector3.new(0, 1, 0), { speed = 40, spread = 40 }) end
	V.flash(pos + Vector3.new(0, 0.6, 0), color, 1)
	V.shake(0.7, pos, (radius or 8) * 3)
end
Boost.slamFx = slamFx

local ItemFXH = {}
ItemFXH.hit = function(id, pos, model, ownerId, power) hitFx(id, pos, model, ownerId, power) end
ItemFXH.boom = function(id, pos, R, ownerId)
	pos = v3(pos) if not pos then return end
	count("boom")
	local c = col(id)
	if id == "BlackHoleBomb" then -- feel2: the well COLLAPSES inward first, then the dark burst
		V.collapse(pos, (tonumber(R) or 8) * 1.3, c, { dur = 0.22 })
		task.delay(0.2, function()
			V.explosion(pos, (tonumber(R) or 8), c, { fire = false, smoke = Color3.fromRGB(18, 24, 34), debrisColor = Color3.fromRGB(60, 66, 80) })
		end)
	else
		V.explosion(pos, tonumber(R) or 8, c, {})
		if id == "Fireball" then -- feel2: a scorch mark left on the ground + a column of embers rising out of it
			local g = pos - Vector3.new(0, 1.5, 0)
			V.splat(g, Color3.fromRGB(40, 26, 20), 1.6, UP, { drops = 0 })
			V.sparks(g, Color3.fromRGB(255, 140, 40), 12, UP, { speed = 24, spread = 25, life = 1.1, size = 0.3 })
			V.ring(g, (tonumber(R) or 9) * 0.4, Color3.fromRGB(255, 220, 120), { dur = 0.22, thick = 0.2 }) -- the launch core (matches the marker's inner ring)
		end
	end
end
-- FIREBALL landing marker (OFFLINE TRIAL): while the fireball is in the air, its predicted ground landing shows a faint zone: the wide
-- ring = the edge shove (blastRadius), the bright inner ring = the launch core (40% of the radius, where the linear falloff is strongest).
-- Prediction only: same origin/v0/gravity the server sent, floor-facing hit or a fighter; a fighter in the way earlier changes where it lands.
local fbMarkers, fbLive = {}, 0
local function fbClear(sid)
	local m = fbMarkers[sid]
	if not m then return end
	fbMarkers[sid] = nil
	fbLive = math.max(0, fbLive - 1)
	for _, p in ipairs(m) do if p.Parent then p:Destroy() end end
end
local function fbMark(sid, origin, v0, g, shooter)
	if typeof(origin) ~= "Vector3" or typeof(v0) ~= "Vector3" or type(g) ~= "number" or fbMarkers[sid] then return end
	if fbLive >= (V.low() and 1 or 3) then return end -- at most 3 markers at once (1 in Low Detail); extras are simply not drawn
	local def = Defs and Defs.Items and Defs.Items.Fireball
	local pr = def and def.proj
	if not pr then return end
	local R = pr.blastRadius or 9
	local life = pr.life or 3.5
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { V.folder() }
	if typeof(shooter) == "Instance" then ex[2] = shooter end
	rp.FilterDescendantsInstances = ex
	rp.IgnoreWater = true
	local prev, land, tHit = origin, nil, nil
	for i = 1, math.floor(life / 0.05) do
		local t = i * 0.05
		local p = origin + v0 * t + Vector3.new(0, -0.5 * g * t * t, 0)
		local res = Workspace:Raycast(prev, p - prev, rp)
		if res then
			local m = res.Instance and res.Instance:FindFirstAncestorOfClass("Model")
			if res.Normal.Y > 0.5 or (m and m:FindFirstChildOfClass("Humanoid")) then land, tHit = res.Position, t end
			break -- a wall/ceiling hit lands there too, but no ground zone is drawn for it
		end
		prev = p
	end
	if not land then return end
	fbLive += 1
	local parts = {}
	fbMarkers[sid] = parts
	local function disc(radius, transp, color)
		local d = Instance.new("Part")
		d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
		d.Shape = Enum.PartType.Cylinder
		d.Material = Enum.Material.Neon
		d.Color = color
		d.Transparency = transp
		d.Size = Vector3.new(0.12, radius * 2, radius * 2)
		d.CFrame = CFrame.new(land + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
		d.Parent = V.folder()
		Debris:AddItem(d, tHit + 0.4) -- cleaned up by Debris even if projEnd never arrives
		table.insert(parts, d)
	end
	disc(R, 0.88, Color3.fromRGB(255, 120, 40))
	disc(R * 0.4, 0.7, Color3.fromRGB(255, 200, 90))
	task.delay(tHit + 0.4, function() if fbMarkers[sid] == parts then fbMarkers[sid] = nil fbLive = math.max(0, fbLive - 1) end end)
end
ItemFXH.proj = function(serverId, id, origin, v0, g, shooter)
	if serverId then
		projItem[serverId] = id
		task.delay(15, function() projItem[serverId] = nil end)
		if id == "Fireball" then pcall(fbMark, serverId, origin, v0, g, shooter) end
	end
end
ItemFXH.projEnd = function(serverId, pos, normal, how, model)
	pos = v3(pos) if not pos then return end
	local id = projItem[serverId]
	projItem[serverId] = nil
	fbClear(serverId)
	count("projEnd")
	if how == "water" then
		V.ring(pos, 2.6, Color3.fromRGB(200, 240, 255), { dur = 0.35 })
		V.burst(pos, Color3.fromRGB(190, 235, 255), 0.5, { dir = Vector3.new(0, 1, 0), spread = 35 })
		return
	end
	if how == "reflect" then V.burst(pos, GOLD, 0.7) return end
	if how ~= "world" then return end -- "char" = the "hit" broadcast draws it; "block" = the shield's; expire/boomerang: nothing
	local c = id and col(id) or WHITE
	local n = typeof(normal) == "Vector3" and normal.Magnitude > 0.01 and normal.Unit or Vector3.new(0, 1, 0)
	V.impact(pos, c, id and weight(id) == "light" and "light" or "medium", { dir = n, debrisColor = Color3.fromRGB(150, 140, 125), shakeMul = 0.6, shakeRadius = 14 })
end
ItemFXH.swing = function(id, char)
	if id ~= "SlamHammer" then return end
	local r = rootOf(char) if not r then return end
	task.delay(0.45, function() -- the slam frame (same timing RevampFX uses)
		if not r.Parent then return end
		slamFx(r.Position - Vector3.new(0, 2.8, 0) + r.CFrame.LookVector * 2, 8, col(id), false)
	end)
end
ItemFXH.ray = function(id, from, to)
	from, to = v3(from), v3(to)
	if not to then return end
	count("ray")
	local c = col(id)
	if from then V.beam(from, to, c, 0.45, 0.2) V.muzzle(from, to - from, c, 0.8) end
	V.impact(to, c, "light", { debris = false, shakeRadius = 10 })
end
ItemFXH.zap = function(id, pts)
	if type(pts) ~= "table" or #pts < 2 then return end
	local c = col(id)
	for i = 1, math.min(#pts - 1, 6) do V.beam(pts[i], pts[i + 1], c, 0.4, 0.2) end
	V.burst(pts[#pts], c, 0.8)
end
ItemFXH.grapple = function(char, dest, pos, dur)
	count("grapple")
	local c = col("Hookshot")
	if v3(pos) then -- feel2: the claw bites: metal chips + a tight ring (CLANK), not a generic burst
		V.flash(pos, c, 0.45)
		V.shards(pos, Color3.fromRGB(210, 215, 225), 5, { size = 0.6, dist = 4 })
		V.ring(pos, 1.8, c, { dur = 0.2, thick = 0.25 })
	end
	rootTrail(char, c, (tonumber(dur) or 0.6) + 0.2, 1.4)
	if char == player.Character then V.shake(0.2) end
	if v3(dest) then task.delay(math.clamp(tonumber(dur) or 0.6, 0.1, 3), function() V.dust(dest, nil, 0.9) end) end
end
ItemFXH.swap = function(myPos, theirPos)
	count("swap")
	local c = col("SwapBlaster")
	for i, p in ipairs({ myPos, theirPos }) do
		p = v3(p)
		if p then
			local cc = i == 1 and c or Color3.fromRGB(255, 106, 26)
			V.flash(p, cc, 1.1)
			V.collapse(p - Vector3.new(0, 2.6, 0), 4.5, cc, { dur = 0.25 }) -- feel2: a portal that sucks in, then the swap ring
			V.ring(p, 3.2, cc, { normal = Vector3.new(1, 0, 0), dur = 0.35 })
			V.ring(p - Vector3.new(0, 2.6, 0), 3, cc, { dur = 0.35 })
			V.sparks(p, cc, 10)
		end
	end
	if v3(myPos) and v3(theirPos) then V.beam(myPos, theirPos, c, 0.25, 0.25) end
	V.shake(0.3, v3(myPos), 20)
end
ItemFXH.gravity = function(id, spot, radius, t)
	spot = v3(spot) if not spot then return end
	count("gravity")
	local c = col(id)
	local h = V.part({ Transparency = 1, CFrame = CFrame.new(spot), Name = "VFXWell" }, (tonumber(t) or 1.1) + 0.6)
	V.charge(h, c, { dur = tonumber(t) or 1.1, full = tonumber(t) or 1.1, size = math.clamp((tonumber(radius) or 16) / 6, 1, 4), noFullColor = true })
	V.ring(spot, tonumber(radius) or 16, c, { dur = 0.5, thick = 0.5 })
	V.vortex(spot, c, (tonumber(radius) or 16) * 0.7, math.clamp(tonumber(t) or 1.1, 0.3, 2.5), { pop = false }) -- feel2: motes spiral in
end
ItemFXH.placed = function(id, spot)
	spot = v3(spot) if not spot then return end
	count("placed")
	V.dust(spot, nil, 0.8)
	V.burst(spot, col(id), 0.6, { dir = Vector3.new(0, 1, 0), spread = 60 })
end
ItemFXH.pad = function(id, pos, model)
	pos = v3(pos) if not pos then return end
	count("pad")
	local c = col(id)
	V.burst(pos, c, 1.1, { dir = Vector3.new(0, 1, 0), spread = 30 })
	V.ringColumn(pos, c, 4, 12, { radius = 3.2 }) -- feel2: a column of rings springing up with them (BOING)
	V.dust(pos, nil, 1)
	if typeof(model) == "Instance" then rootTrail(model, c, 1, 1.4) end
	V.shake(0.25, pos, 14)
end
ItemFXH.slip = function(model)
	local r = rootOf(model) if not r then return end
	count("slip")
	local c = col("BananaPeel")
	V.splat(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 225, 60), 0.8, UP, { drops = 4 }) -- feel2: SPLAT + dizzy stars
	V.pow(r.Position + Vector3.new(0, 1, 0), c, 0.8, { points = 6 })
	local h = headOf(model)
	if h then V.dizzy(h, Color3.fromRGB(255, 230, 90), 1.3) end
end
ItemFXH.trap = function(id, pos, model)
	pos = v3(pos) if not pos then return end
	V.impact(pos, col(id), "medium", { shakeRadius = 12 })
end
ItemFXH.freeze = function(model)
	local r = rootOf(model) if not r then return end
	count("freeze")
	local c = col("FreezeRay")
	V.burst(r.Position, c, 1, {})
	V.spikes(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(190, 240, 255), 6, 1.8, { height = 3.6, glass = true }) -- feel2: an ice cage
	V.ring(r.Position - Vector3.new(0, 2.4, 0), 3.5, c, { dur = 0.4 })
	V.sparks(r.Position, Color3.fromRGB(230, 250, 255), 10, nil, { size = 0.3 })
end
ItemFXH.block = function(pos, model)
	pos = v3(pos) if not pos then return end
	count("block")
	local c = col("Shield")
	local r = rootOf(model)
	V.dome(pos, c, 0.9) -- feel2: a force-field dome with hex chips (a BLOCK reads as a block)
	V.ring(pos, 3.4, c, { normal = r and r.CFrame.LookVector or Vector3.new(0, 0, 1), dur = 0.25 })
	V.sparks(pos, GOLD, 12)
	V.flash(pos, c, 0.7)
end
ItemFXH.energy = function(char, dur)
	count("energy")
	local r = rootOf(char) if not r then return end
	local c = col("TurboSoda")
	V.burst(r.Position - Vector3.new(0, 2, 0), c, 1, { dir = Vector3.new(0, 1, 0), spread = 40 })
	V.ring(r.Position - Vector3.new(0, 2.6, 0), 5, c, { dur = 0.35 })
	V.bubbles(r.Position, c, 10, { size = 0.5, speed = 14, rise = 10, life = 0.8 }) -- feel2: the soda FIZZ
	rootTrail(char, c, math.min(tonumber(dur) or 6, 8), 1.2)
end
ItemFXH.feather = function(char, dur)
	count("feather")
	rootTrail(char, col("PhoenixFeather"), math.min(tonumber(dur) or 4, 8), 2.2)
	local r = rootOf(char) -- feel2: a ring of flame + feathers drifting off as the wings open
	if r then
		V.feathers(r.Position + Vector3.new(0, 1, 0), col("PhoenixFeather"), 8)
		V.ring(r.Position, 4, Color3.fromRGB(255, 140, 50), { dur = 0.35, thick = 0.4 })
	end
end
-- GUST FAN pulse bands (OFFLINE TRIAL): the server pushes in PULSES (GustFan.pulse, 0.45 s) with gaps between, but the fan only ever
-- showed one steady stream. While it blows, each pulse now sends two thin bands rolling out along the fan's facing (near, then far)
-- plus wind streaks, so you can SEE the beat and the gap between pushes. Visual only, wall-clock timed (same task.wait style as the
-- server pulse loop); it does not change who gets pushed or when. Not tied to the exact server pulse instant: expect small drift.
local gustLoops = setmetatable({}, { __mode = "k" })
ItemFXH.gust = function(id, char, dur)
	local r = rootOf(char) if not r then return end
	count("gust")
	V.muzzle(r.Position + r.CFrame.LookVector * 2, r.CFrame.LookVector, col(id), 1.2)
	V.rays(r.Position + r.CFrame.LookVector * 3, WHITE, 1, { dir = r.CFrame.LookVector, spread = 18, n = 10 }) -- feel2: long white wind lines
	local def = Defs and Defs.Items and Defs.Items[id or "GustFan"]
	local pulse = math.clamp((def and def.pulse) or 0.45, 0.2, 1)
	local range = (def and def.range) or 22
	local tok = {}
	gustLoops[char] = tok
	task.spawn(function()
		local t0 = os.clock()
		local limit = (tonumber(dur) or 4) + 0.6 -- a safety stop if gustEnd never arrives
		while gustLoops[char] == tok and os.clock() - t0 < limit do
			local root = rootOf(char)
			if not (char.Parent and root) then break end
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if look.Magnitude > 0.1 then
				look = look.Unit
				local base = root.Position
				local c = col(id)
				local steps = V.low() and { 0.5 } or { 0.3, 0.65 }
				for i, f in ipairs(steps) do
					task.delay((i - 1) * 0.07, function()
						if gustLoops[char] ~= tok then return end
						local p = base + look * (range * f)
						V.ring(p, math.clamp(range * f * 0.35, 2, 7), c, { normal = look, dur = 0.22, thick = 0.12 })
						if not V.low() then V.rays(p, WHITE, 0.7, { dir = look, spread = 30, n = 5 }) end
					end)
				end
			end
			task.wait(pulse)
		end
		if gustLoops[char] == tok then gustLoops[char] = nil end
	end)
end
ItemFXH.gustEnd = function(id, char)
	if typeof(char) == "Instance" then gustLoops[char] = nil end
end
ItemFXH.warp = function(from, dest)
	for _, p in ipairs({ v3(from), v3(dest) }) do if p then V.flash(p, Color3.fromRGB(190, 120, 255), 1) V.ring(p - Vector3.new(0, 2.5, 0), 3, Color3.fromRGB(190, 120, 255), {}) end end
end
ItemFXH.reflect = function(pos) pos = v3(pos) if pos then V.burst(pos, GOLD, 0.9) V.ring(pos, 2.6, GOLD, { normal = Vector3.new(0, 0, 1) }) end end
ItemFXH.fireworkBurst = function(pos)
	pos = v3(pos) if not pos then return end
	count("firework")
	local cols = { Color3.fromRGB(255, 80, 80), Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 220, 60), Color3.fromRGB(150, 255, 120) }
	V.flash(pos, WHITE, 1.4)
	for i = 1, (V.low() and 2 or 4) do V.burst(pos, cols[i], 1.1) end
	V.confetti(pos, 24) -- feel2: confetti fluttering down after the bang
	V.sparks(pos, Color3.fromRGB(255, 200, 120), 18, nil, { speed = 46, life = 0.9 })
	V.shockwave(pos, 7, col("FireworkRocket"))
	V.shake(0.5, pos, 30)
end
ItemFXH.fireworkRide = function(model) if typeof(model) == "Instance" then rootTrail(model, col("FireworkRocket"), 1.4, 1.6) end end
ItemFXH.jellyWall = function(pos) pos = v3(pos) if pos then V.dust(pos, nil, 1.2) V.burst(pos + Vector3.new(0, 2, 0), col("JellyWall"), 1) end end
ItemFXH.jellyBoing = function(pos, model, dir)
	pos = v3(pos) if not pos then return end
	V.splat(pos, col("JellyWall"), 1, v3(dir) and -v3(dir) or UP, { drops = 6, mat = Enum.Material.Glass }) -- feel2: a wobbly jelly SPLAT
	V.ring(pos, 3.4, col("JellyWall"), { normal = v3(dir), dur = 0.3 })
	V.shake(0.3, pos, 14)
	if typeof(model) == "Instance" then rootTrail(model, col("JellyWall"), 0.8, 1.2) end
end
ItemFXH.jellyGone = function(pos) pos = v3(pos) if pos then V.burst(pos, col("JellyWall"), 0.7) end end
ItemFXH.decoyIn = function(pos) pos = v3(pos) if pos then V.flash(pos, col("MirrorDecoy"), 0.9) V.ring(pos - Vector3.new(0, 2.5, 0), 3, col("MirrorDecoy"), {}) end end
ItemFXH.decoyGone = function(pos) pos = v3(pos) if pos then V.burst(pos, col("MirrorDecoy"), 0.7) end end
ItemFXH.decoyPop = function(pos, _, r)
	pos = v3(pos) if not pos then return end
	V.flash(pos, col("MirrorDecoy"), 1.2)
	V.shards(pos, Color3.fromRGB(225, 240, 255), 9, { glass = true, size = 1.2, dist = 8 }) -- feel2: the mirror SHATTERS
	V.shockwave(pos - Vector3.new(0, 2, 0), tonumber(r) or 6, col("MirrorDecoy"))
	V.shake(0.35, pos, 20)
end
ItemFXH.ballBounce = function(pos, n, first)
	pos = v3(pos) if not pos then return end
	count("ballBounce")
	V.ring(pos, 2.4, col("RubberBall"), { dur = 0.25 })
	task.delay(0.06, function() V.ring(pos, 3.4, WHITE, { dur = 0.22, thick = 0.2 }) end) -- feel2: double BOING ring
	V.burst(pos, col("RubberBall"), first and 0.8 or 0.55, { dir = Vector3.new(0, 1, 0), spread = 70 })
end
ItemFXH.mirror = function(char) local r = rootOf(char) if r then V.flash(r.Position, col("MirrorDecoy"), 1) V.ring(r.Position - Vector3.new(0, 2.5, 0), 4, col("MirrorDecoy"), {}) end end
Boost.ItemFXH = ItemFXH

-- ===================== 5. the lab weapons' broadcasts (LabItemsFX: lab + round-4 weapons) =====================
local LabH = {}
LabH.hit = function(id, model, pos, ownerId, power) hitFx(id, pos, model, ownerId, power) end
LabH.windup = function(id, char, dur) startCharge(char, id, tonumber(dur) or 0.4, math.clamp(tonumber(dur) or 0.4, 0.1, 3)) end
LabH.charge = function(id, char, on) if on then startCharge(char, id, 1.2) else endCharge(char, true) end end
LabH.swing = function(id, char)
	endCharge(char, true)
	local r = rootOf(char) if not r then return end
	count("labSwing")
	local look = r.CFrame.LookVector
	V.burst(r.Position + look * 3, col(id), 0.6, { dir = look, spread = 35 })
end
LabH.bolt = function(id, char, model, pos)
	pos = v3(pos) if not pos then return end
	local c = col(id)
	local r = rootOf(char)
	if r then V.beam(r.Position + Vector3.new(0, 1, 0), pos, c, 0.5, 0.15) end
	V.bolt(pos + Vector3.new((math.random() - 0.5) * 8, 26, (math.random() - 0.5) * 8), pos, c, { segs = 8, width = 0.45 }) -- feel2: sky bolt
	V.impact(pos, c, "huge", { shakeRadius = 24 })
end
LabH.chain = function(id, fromPos, model)
	local r = rootOf(model) if not r then return end
	if v3(fromPos) then V.beam(fromPos, r.Position, col(id), 0.3, 0.15) end
	V.burst(r.Position, col(id), 0.7)
end
LabH.slam = function(id, char, pos) slamFx(pos, 9, col(id), id == "MagmaWrench") end
LabH.crash = function(id, char, pos, radius) -- feel2: Comet: the crater pulls in (collapse ring) then the slam + star sparks
	slamFx(pos, tonumber(radius) or 10, col(id), true)
	local p = v3(pos)
	if p then
		V.collapse(p + Vector3.new(0, 0.2, 0), (tonumber(radius) or 10) * 1.2, Color3.fromRGB(255, 220, 140), { dur = 0.18 })
		V.sparks(p, Color3.fromRGB(255, 240, 170), 14, UP, { speed = 52, spread = 35, life = 0.9 })
	end
end
LabH.leap = function(id, char, from, to, T)
	if v3(from) then V.dust(from, nil, 1.1) end
	rootTrail(char, col(id), math.clamp(tonumber(T) or 0.8, 0.2, 3), 1.6)
end
LabH.punch = function(id, char, from, dir)
	if v3(from) then V.muzzle(from, v3(dir) or Vector3.new(0, 0, -1), col(id), 1) end
end
LabH.dash = function(id, char, from, look)
	if v3(from) then V.muzzle(from, -(v3(look) or Vector3.new(0, 0, 1)), col(id), 0.8) end
	rootTrail(char, col(id), 0.5, 1.4)
end
LabH.blink = function(id, char, from, dest)
	local c = col(id)
	for _, p in ipairs({ v3(from), v3(dest) }) do if p then V.flash(p, c, 1) V.burst(p, c, 0.8) end end
	if v3(dest) then V.ring(dest - Vector3.new(0, 2.5, 0), 3.2, c, {}) end
	if v3(dest) and v3(from) then V.slash(dest, dest - from, c, 1, { roll = 30 }) V.smoke(from, Color3.fromRGB(40, 20, 60), 0.8) end -- feel2
end
LabH.wave = function(id, char, pos, dir) if v3(pos) then V.muzzle(pos, v3(dir) or Vector3.new(0, 0, -1), col(id), 1.2) end end
LabH.kunai = function(id, char, pos, dir) if v3(pos) then V.muzzle(pos, v3(dir) or Vector3.new(0, 0, -1), col(id), 0.7) end end
LabH.axeThrow = function(id, char, pos, dir) endCharge(char, true) if v3(pos) then V.muzzle(pos, v3(dir) or Vector3.new(0, 0, -1), col(id), 0.9) end end
LabH.geyser = function(id, spot, radius, i, grounded)
	spot = v3(spot) if not spot or grounded == false then return end
	V.sparks(spot, col(id), 10, Vector3.new(0, 1, 0), { speed = 44, spread = 20 })
	V.spikes(spot, Color3.fromRGB(255, 120, 30), 4, math.clamp((tonumber(radius) or 4) * 0.5, 1, 3), { height = 2.2, max = 4 }) -- feel2: molten spikes
	V.dust(spot, Color3.fromRGB(120, 90, 80), 0.9)
	V.shake(0.25, spot, 16)
end
LabH.parry = function(id, model, pos)
	pos = v3(pos) if not pos then return end
	V.flash(pos, WHITE, 1.3)
	V.dome(pos, col(id), 0.8) -- feel2: a parry DOME + a counter slash
	V.slash(pos, Vector3.new(0, 0, -1), WHITE, 1.1, { arc = 200 })
	V.ring(pos, 4, col(id), { normal = Vector3.new(0, 0, 1), dur = 0.3 })
	V.sparks(pos, GOLD, 16)
	V.shake(0.45, pos, 18)
end
LabH.guard = function(id, char) local r = rootOf(char) if r then V.ring(r.Position, 3.2, col(id), { normal = r.CFrame.LookVector, dur = 0.3 }) end end
LabH.ring = function(id, pos, radius) if v3(pos) then V.ring(pos, tonumber(radius) or 6, col(id), { dur = 0.4, thick = 0.5 }) end end
LabH.pulse = function(id, char, c, r) if v3(c) then V.ring(c, tonumber(r) or 6, col(id), { dur = 0.35 }) end end
LabH.freeze = function(id, model) ItemFXH.freeze(model) end
LabH.bubbleShot = function(id, char, pos, dir) if v3(pos) then V.muzzle(pos, v3(dir) or Vector3.new(0, 0, -1), col(id), 0.7) end end
LabH.bubblePop = function(id, model, pos) pos = v3(pos) if pos then V.bubbles(pos, col(id), 14, { size = 0.9 }) V.ring(pos, 3, col(id), { normal = Vector3.new(0, 0, 1) }) end end -- feel2
LabH.bubbleEnd = function(id, token, pos, caught) pos = v3(pos) if pos and not caught then V.burst(pos, col(id), 0.5) end end
Boost.LabH = LabH

local function dispatch(tbl, tag)
	return function(kind, ...)
		local f = tbl[kind]
		local hud = tag == "LabItemsFX" and Boost.HUD[kind] -- vfx3: HUD info (hit direction) for the new items, also with effects off
		if hud then local okh, eh = pcall(hud, ...) if not okh then Boost.lastError = "HUD." .. tostring(kind) .. ": " .. tostring(eh) count("errors") end end
		if V.off() then
			-- Visual Effects off: no effects, but the hit-direction chevron is HUD info and stays
			if kind == "hit" then
				local a = table.pack(...)
				if tag == "ItemFX" then pcall(Boost.hitOnMe, a[3], a[4]) else pcall(Boost.hitOnMe, a[2], a[4]) end
			end
			return
		end
		if not f then return end
		local ok, err = pcall(f, ...)
		if not ok then Boost.lastError = tag .. "." .. tostring(kind) .. ": " .. tostring(err) count("errors") end
	end
end
task.spawn(function()
	local rem = RS:WaitForChild("ItemRemotes", 30)
	local ev = rem and rem:WaitForChild("ItemFX", 30)
	if ev then ev.OnClientEvent:Connect(dispatch(ItemFXH, "ItemFX")) Boost.itemFX = true end
end)
task.spawn(function()
	local ev = RS:WaitForChild("LabItemsFX", 30)
	if ev then ev.OnClientEvent:Connect(dispatch(LabH, "LabItemsFX")) Boost.labFX = true end
end)
Boost.dispatchItemFX, Boost.dispatchLab = dispatch(ItemFXH, "ItemFX"), dispatch(LabH, "LabItemsFX")
-- vfx3 (Nov 2): a signature moment for each of tonight's ~45 new items (movement + combat), on the same LabItemsFX
-- dispatcher (ReplicatedStorage.ItemSystem.ItemVFXNew adds its kinds to Boost.LabH). Optional: missing module = no change.
task.spawn(function()
	local m = IS:FindFirstChild("ItemVFXNew") or IS:WaitForChild("ItemVFXNew", 10)
	if not m then return end
	local ok, err = pcall(function() require(m)(Boost, V) end)
	if not ok then Boost.lastError = "ItemVFXNew: " .. tostring(err) count("errors") end
end)
