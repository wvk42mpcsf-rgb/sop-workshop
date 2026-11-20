-- SOPLuckObby (ServerScriptService Script) - assistant, Nov 9 2026, SOP Test. Owner (the owner, 4:14 PM Nov 9): "find an opening and make a
-- small obby that expands upwards and doesn't reach across or change the size of the og glass platform or cross it ... fairly easy
-- and medium length ... at the end, there will be a green bright glowing orb ... hold down Roblox built in thing and it should say
-- "2x Luck" and this gives them 2x luck on their next spin ... 5 minute cooldown ... they can't server hop to reset that cooldown ...
-- if they fall in the obby or die or sum nun should happen where they fall into void".
--
-- WHERE: the lobby is boxed in by LobbyHub.LobbyWalls (invisible, 253 tall; LobbyHub is locked, so no opening is cut). The obby
-- stands OUTSIDE those walls, off the lobby's north-east corner, and only goes UP: a gentle spiral of 17 platforms (16 jumps) around a
-- point 104 studs east and 104 north of the lobby centre (304, -104), from glass level (481.5) up to the summit at +72. It never sits over, under or across the glass.
-- ENTRY: a glowing step-on circle (read from positions every 0.2 s) in the glass's NE corner (on top of the glass; the glass itself is not touched) hops you over the
-- invisible wall onto the first platform. EXIT: a plain yellow circle on the start pillar and on the summit hops you back to the corner.
-- EASY: round pillar tops 9 wide or bigger, every gap a plain jump (about 3.5 studs across, +4.5 up); one slow
-- spinning disc; a rest checkpoint halfway; no kill bricks.
-- FALLING: nobody dies and nobody reaches the void. An invisible, non-solid catch zone under the whole obby (and a server check
-- every 0.2 s) puts anyone who drops below the glass level back on their last checkpoint (start or halfway), velocity zeroed.
-- Only players NOT in a round are ever moved; the zone sits at Y 455-469, 300 studs above the arena (pillar tops ~143).
-- LUCK ORB: ProximityPrompt (hold 1.5 s) -> ONE 2x Luck charge (player attribute LuckOrbCharge = true), used by KitHandler on the
-- next blessing roll. 5 minute cooldown from the moment you take it, saved in its OWN DataStore "SOPLuckOrb_v1" (key "p_<UserId>",
-- { last = os.time() of the last take, charge = unused charge }), so a server hop or rejoin keeps both the cooldown and the charge.
-- DataManager / DataSaveCore and their saved data are not touched. A charge never stacks.
-- Parts only, no uploads. ROLLBACK: delete this script (+ StarterPlayerScripts.SOPLuckOrbClient and the KitHandler v934 lines).
-- v941 POLISH (the owner, 5:49 PM Nov 9: "pure white ... no gold ... remove the black platforms + gold decorations ... the obby to be pure
-- white pillars that are shaped just like the Middle pillar ... remove the text that says back and also the text that says luck orb ...
-- js pure yellow platform thing + the pure green orb ... you can keep the black X on the moving platforms"):
-- every step is now a small pure-white copy of the arena's MiddlePillar (its own abacus / shaft / capital meshes, cloned at server
-- start and scaled; no uploads), standing tops 9 to 16 wide with a flat invisible footing; no gold, no navy, no under-slabs; no text
-- anywhere (no signs, prompt ObjectText ""); exit pads plain pure-yellow, entry pad plain pure-green (yellow would read like the gold
-- Daily Spin circle); the spinning disc keeps its X. Same spiral, same positions, same falls / catch zone / orb / cooldown / store.
-- The clones live only in workspace.SOPLuckObby, carry no tags or attributes and none of the names the round code looks for
-- (Arena, Outer<n>, MiddlePillar, capital_geom, PlatformCover).
-- v942 (the owner, 6:12 PM Nov 9: "the green platform is way too damn off entered ... turn it into a square or sum to better align it
-- ... for the moving X part, take away the small piece connecting it to the pillar and make it the same size as the pillar top so it
-- legit looks connected"): the entry pad is a plain green 10x10 SQUARE, edges parallel to the glass, 5 studs in from both the north
-- and the east glass edge (the glass itself untouched); the spinning step has no neck/hub piece any more: its own mini pillar has a
-- 12-wide top (the spinning disc's size, the same standing size and height as before) and the disc sits flush on it, so it reads as
-- the pillar's own top turning. Same slow speed, same X, same jump.
if workspace:FindFirstChild("SOPLuckObby") then return end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")

local COOLDOWN = 300
local STORE_NAME = "SOPLuckOrb_v1"

local plat = workspace:FindFirstChild("LobbyHub") and workspace.LobbyHub:FindFirstChild("MainPlatform")
local platPos, platSize = Vector3.new(200, 480, 0), Vector3.new(120, 3, 120)
if plat and plat:IsA("BasePart") then platPos, platSize = plat.CFrame.Position, plat.Size end
local FY = platPos.Y + platSize.Y / 2 -- glass top (481.5)
local HX, HZ = platSize.X / 2, platSize.Z / 2

local function hex(s) return Color3.fromHex(s) end
local PEARL, PEARL2, NAVY2 = hex("FFFFFF"), hex("FFFFFF"), hex("2B3A63") -- pure white everywhere; NAVY2 = the spinning disc's X only
local YELLOW = Color3.fromRGB(255, 226, 0) -- the plain exit pads
local GREEN, GREENL, GREEND = hex("21E05E"), hex("9DFFB8"), hex("12B850")

local model = Instance.new("Model")
model.Name = "SOPLuckObby"

local function part(name, size, cf, color, mat, parent, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = true
	p.CanTouch = false
	p.CanQuery = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = parent or model
	return p
end
local function deco(p) p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true return p end
-- a flat disc (cylinder lying down); h = thickness, d = diameter, top at topY
local function disc(name, d, h, x, topY, z, color, mat, parent)
	return part(name, Vector3.new(h, d, d), CFrame.new(x, topY - h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), color, mat, parent, Enum.PartType.Cylinder)
end

-- ===== layout: spiral around C, start angle points at the lobby, clockwise (seen from above), 33 degrees and +4.5 per jump =====
local C = Vector3.new(platPos.X + HX + 44, FY, platPos.Z - HZ - 44) -- (304, 481.5, -104): outside the NE corner
local R = 22
local toLobby = Vector3.new(platPos.X - C.X, 0, platPos.Z - C.Z).Unit
local A0 = math.atan2(toLobby.Z, toLobby.X)
local STEP_A, STEP_Y = math.rad(33), 4.5
local N = 16 -- jumps from the start platform to the summit
local function at(i) -- platform i centre on the spiral (top surface height)
	local a = A0 - i * STEP_A
	return Vector3.new(C.X + math.cos(a) * R, FY + i * STEP_Y, C.Z + math.sin(a) * R), a
end
local CHECK_I = 8 -- the rest platform halfway
local SPIN_I = 5  -- the slow spinning disc
local STONES = { [3] = true, [11] = true, [14] = true } -- round stepping stones (7 across)

local spots = {} -- [0] start, [CHECK_I] checkpoint: where a fall returns you
local SUMMIT_W0 = 16 -- v942's summit width (its jump from step 15 is kept exactly: same 2.4-stud edge gap)
local SUMMIT_W = 20 -- v943: a bit wider, so the exit pad sits well apart from the orb
local function summitAt()
	-- v942 sat 1.2 steps round from step 15 with a 16-wide top; the wider top moves round just enough that the edge-to-edge gap
	-- from step 15 (9 wide) stays what it was, so the last jump feels the same
	local gap = 2 * R * math.sin(STEP_A * 1.2 / 2) - 9 / 2 - SUMMIT_W0 / 2
	local off = 2 * math.asin((gap + 9 / 2 + SUMMIT_W / 2) / (2 * R))
	local a = A0 - (N - 1) * STEP_A - off -- a little further round, so the wide summit never hangs over step 15
	return Vector3.new(C.X + math.cos(a) * R, FY + N * STEP_Y, C.Z + math.sin(a) * R), a
end
-- ===== the game's own pillar, small: the arena MiddlePillar's abacus / shaft / capital meshes, cloned once at server start =====
local NATIVE = { abacus = Vector3.new(38, 19, 38), shaft = Vector3.new(34, 144, 34), capital = Vector3.new(49, 31, 49) }
local MESH = {}
do
	local arena = workspace:FindFirstChild("Arena")
	local mp = arena and arena:FindFirstChild("MiddlePillar")
	for kind in pairs(NATIVE) do
		local m = mp and mp:FindFirstChild(kind)
		local g = m and m:FindFirstChild(kind .. "_geom")
		if g and g:IsA("MeshPart") then
			local c = g:Clone() -- a private template, never parented to the workspace
			for _, ch in ipairs(c:GetChildren()) do ch:Destroy() end
			for _, tg in ipairs(c:GetTags()) do c:RemoveTag(tg) end
			for k in pairs(c:GetAttributes()) do c:SetAttribute(k, nil) end
			MESH[kind] = c
		end
	end
end
-- one piece: the mesh clone when it was found, else a plain white cylinder of the same size (never default grey)
local function piece(kind, name, size, pos, parent, solid)
	local src = MESH[kind]
	local p
	if src then
		p = src:Clone()
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.new(pos)
		p.Anchored = true
	else
		p = part(name, Vector3.new(size.Y, size.X, size.Z), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), PEARL, Enum.Material.SmoothPlastic, parent, Enum.PartType.Cylinder)
	end
	p.Color = PEARL
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = 0
	p.CanCollide = solid
	p.CanTouch = false
	p.CanQuery = solid
	p.CastShadow = true
	p.Parent = parent
	return p
end
-- a mini white pillar whose standing top (diameter w) is at topY; the capital itself is look-only and a flat invisible footing is
-- what you stand on (a flat, predictable top with no snag on the capital's flare); shaft + base stay solid so nobody falls through them
local function pillar(g, pos, w, shaftH)
	local K = w / NATIVE.capital.X
	local cap = NATIVE.capital * K
	local ab = NATIVE.abacus * K
	local sh = Vector3.new(NATIVE.shaft.X * K, shaftH, NATIVE.shaft.Z * K)
	local top = pos.Y
	piece("capital", "Cap", cap, Vector3.new(pos.X, top - cap.Y / 2, pos.Z), g, false)
	piece("shaft", "Shaft", sh + Vector3.new(0, 0.4, 0), Vector3.new(pos.X, top - cap.Y - sh.Y / 2 + 0.1, pos.Z), g, true)
	piece("abacus", "Foot", ab, Vector3.new(pos.X, top - cap.Y - sh.Y - ab.Y / 2 + 0.2, pos.Z), g, true)
	local f = disc("Top", w, 1.2, pos.X, top, pos.Z, PEARL, Enum.Material.SmoothPlastic, g)
	f.Transparency = 1 -- the capital mesh is what you see; this is the floor
	return f, top - cap.Y - sh.Y - ab.Y
end
local STEP_W, REST_W = 9, 12 -- (SUMMIT_W is set above summitAt)
local SPIN_W, SPIN_T = 12, 1.2 -- the spinning top: 12 across (as before), 1.2 thick, standing surface at the step height
local function platform(i)
	local pos, a = at(i)
	if i == N then pos, a = summitAt() end
	local g = Instance.new("Model") g.Name = string.format("Step%02d", i) g.Parent = model
	if i == 0 or i == CHECK_I or i == N then
		-- wider rest pillars (start 12, halfway checkpoint 12, summit 16)
		pillar(g, pos, (i == N) and SUMMIT_W or REST_W, (i == N) and 6 or 5)
		if i ~= N then
			local nxt = at(i + 1)
			local dir = Vector3.new(nxt.X - pos.X, 0, nxt.Z - pos.Z).Unit
			spots[i] = { pos = (i == 0) and (pos + dir * 2.5) or pos, look = nxt }
		end
		return g, pos
	end
	if i == SPIN_I then
		-- slow spinning disc (12 across, white, the X kept): an unanchored disc on a motor hinge, so it carries whoever stands on it,
		-- above a white mini pillar (anchored, a hair under the disc so it never rubs)
		-- v942: no neck piece; the pillar's own top is the disc's size and the disc lies flush on it (0.05 air so it never rubs)
		local base = pillar(g, pos - Vector3.new(0, SPIN_T + 0.05, 0), SPIN_W, 3)
		base.Name = "SpinBase"
		base.CanCollide = false -- the spinning disc is the floor here; this footing only holds the motor's anchor
		base.CanQuery = false
		local d = disc("SpinDisc", SPIN_W, SPIN_T, pos.X, pos.Y, pos.Z, PEARL, Enum.Material.SmoothPlastic, g)
		d.Anchored = false
		d.CastShadow = true
		local stripe = part("SpinStripe", Vector3.new(10.8, 0.06, 1.1), CFrame.new(pos + Vector3.new(0, 0.03, 0)), NAVY2, Enum.Material.SmoothPlastic, g)
		stripe.Anchored = false deco(stripe)
		local stripe2 = part("SpinStripe2", Vector3.new(1.1, 0.06, 10.8), CFrame.new(pos + Vector3.new(0, 0.03, 0)), NAVY2, Enum.Material.SmoothPlastic, g)
		stripe2.Anchored = false deco(stripe2)
		for _, q in ipairs({ stripe, stripe2 }) do local w = Instance.new("WeldConstraint") w.Part0 = d w.Part1 = q w.Parent = d end
		local axis = CFrame.new(pos - Vector3.new(0, SPIN_T + 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)) -- attachment X axis = world up
		local a0 = Instance.new("Attachment") a0.Parent = base a0.WorldCFrame = axis
		local a1 = Instance.new("Attachment") a1.Parent = d a1.WorldCFrame = axis
		local h = Instance.new("HingeConstraint")
		h.Attachment0 = a0 h.Attachment1 = a1
		h.ActuatorType = Enum.ActuatorType.Motor
		h.AngularVelocity = 0.45
		h.MotorMaxTorque = 1e9
		h.MotorMaxAcceleration = 2
		h.Parent = d
		return g, pos, d
	end
	pillar(g, pos, STEP_W, 4)
	return g, pos
end

local spinDisc
for i = 0, N do
	local _, _, d = platform(i)
	if d then spinDisc = d end
end

-- ===== the summit: a wide white pillar, the Luck Orb (a plain green glowing ball), a plain yellow exit pad =====
local summitPos = summitAt()
-- v943 (the owner: "make the yellow back platform ... a lil further spaced out from the orb"): the orb sits on the inner side of the
-- summit (toward the spiral's middle, facing the lobby) and the yellow exit pad on the outer side, across the top from it, both off
-- the line you land on from step 15. Pad edge to the orb's glow edge: 4.2 + 7.4 - 2.5 - 2.1 = 7.0 studs; the pad is outside
-- the prompt's 12-stud reach (12.3), so holding the prompt never puts you on the pad.
local summitIn = Vector3.new(C.X - summitPos.X, 0, C.Z - summitPos.Z).Unit
local ORB_OFF, EXIT_OFF = 4.2, 7.4
local orbPos = summitPos + summitIn * ORB_OFF + Vector3.new(0, 4.2, 0)
local orbModel = Instance.new("Model") orbModel.Name = "LuckOrb" orbModel.Parent = model
local pedestal = disc("Pedestal", 5, 1.4, orbPos.X, summitPos.Y + 1.4, orbPos.Z, PEARL2, Enum.Material.SmoothPlastic, orbModel)
local orb = part("Orb", Vector3.new(3.4, 3.4, 3.4), CFrame.new(orbPos), GREEN, Enum.Material.Neon, orbModel, Enum.PartType.Ball)
orb.CanCollide = false
local halo = deco(part("Halo", Vector3.new(5, 5, 5), CFrame.new(orbPos), GREEN, Enum.Material.Neon, orbModel, Enum.PartType.Ball))
halo.Transparency = 0.78
local light = Instance.new("PointLight") light.Color = GREEN light.Range = 18 light.Brightness = 2.2 light.Shadows = false light.Parent = orb
local att = Instance.new("Attachment") att.Name = "FX" att.Parent = orb
local em = Instance.new("ParticleEmitter")
em.Name = "Sparkles"
em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
em.Color = ColorSequence.new(GREENL, GREEN)
em.LightEmission = 1
em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
em.Lifetime = NumberRange.new(1.2, 2)
em.Rate = 10
em.Speed = NumberRange.new(0.8, 1.8)
em.SpreadAngle = Vector2.new(180, 180)
em.Parent = att
local pa = Instance.new("Attachment") pa.Name = "PromptAttachment" pa.Parent = orb
local prompt = Instance.new("ProximityPrompt")
prompt.Name = "LuckPrompt"
prompt.ActionText = "2x Luck"
prompt.ObjectText = "" -- only "2x Luck" shows
prompt.HoldDuration = 1.5
prompt.MaxActivationDistance = 12
prompt.RequiresLineOfSight = false
prompt.Parent = pa

-- ===== step-on circles: ENTRY in the glass's NE corner, EXIT on the start platform and on the summit =====
local PAD, PAD_IN = 10, 5 -- v942: a 10x10 square pad, 5 studs in from the north and the east glass edge
local entryXZ = Vector3.new(platPos.X + HX - PAD_IN - PAD / 2, FY, platPos.Z - HZ + PAD_IN + PAD / 2) -- (250, -50): the empty NE corner of the glass
local entry = Instance.new("Model") entry.Name = "Entry" entry.Parent = model
-- a plain flat pad: one disc, one colour, no trim, no text (stepping on it is read from positions every 0.2 s)
local function padRing(name, x, y, z, d, col, parent)
	local glow = disc(name, d, 0.22, x, y + 0.22, z, col, Enum.Material.Neon, parent)
	deco(glow)
	glow.CanTouch = true
	return glow
end
-- pure green (yellow would read like the gold Daily Spin circle); a flat square, edges parallel to the glass (no rotation)
local entryPad = deco(part("EntryPad", Vector3.new(PAD, 0.22, PAD), CFrame.new(entryXZ.X, FY + 0.11, entryXZ.Z), GREEN, Enum.Material.Neon, entry))
entryPad.CanTouch = true

local startPos = at(0)
local toStartLobbySide = Vector3.new(platPos.X - startPos.X, 0, platPos.Z - startPos.Z).Unit
local exitStart = padRing("ExitPad", startPos.X + toStartLobbySide.X * 3.6, startPos.Y, startPos.Z + toStartLobbySide.Z * 3.6, 4.2, YELLOW, model)
exitStart.Name = "ExitPadStart"
local summitExitPos = summitPos - summitIn * EXIT_OFF -- v943: across the summit from the orb (was 5 studs from the centre, beside it)
local exitTop = padRing("ExitPad", summitExitPos.X, summitPos.Y, summitExitPos.Z, 4.2, YELLOW, model)
exitTop.Name = "ExitPadTop"

-- ===== the catch zone: invisible, not solid, under the whole obby, below the glass level =====
-- two pieces in an L, so no part of it sits under the glass: east of the east wall line, and north of the north wall line
local catchA = part("CatchZone", Vector3.new(120, 14, 160), CFrame.new(platPos.X + HX + 4 + 60, FY - 19.5, C.Z), PEARL, Enum.Material.SmoothPlastic, model)
local catchB = part("CatchZoneN", Vector3.new(40, 14, 120), CFrame.new(platPos.X + HX + 4 - 20, FY - 19.5, platPos.Z - HZ - 4 - 60), PEARL, Enum.Material.SmoothPlastic, model)
for _, c in ipairs({ catchA, catchB }) do c.Transparency = 1 c.CanCollide = false c.CanQuery = false c.CanTouch = true end

model.Parent = workspace
if spinDisc then pcall(function() spinDisc:SetNetworkOwner(nil) end) end

-- ===== moving players (server, Humanoid-safe: pivot + zero velocity, never a kill) =====
local onObby = {}  -- [player] = checkpoint index (0 or CHECK_I) while they are out on the obby
local lastMove = {}
local function root(p) local ch = p.Character return ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid") end
local function inRound(p) return p:GetAttribute("InRound") == true end
local function place(p, pos, look)
	local hrp, hum = root(p)
	if not hrp or not hum or hum.Health <= 0 then return false end
	local now = os.clock()
	if lastMove[p] and now - lastMove[p] < 0.6 then return false end
	lastMove[p] = now
	local target = pos + Vector3.new(0, 3.2, 0)
	local cf = look and CFrame.lookAt(target, Vector3.new(look.X, target.Y, look.Z)) or CFrame.new(target)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	p.Character:PivotTo(cf)
	hrp.AssemblyLinearVelocity = Vector3.zero
	return true
end
local function toLobby(p)
	local back = entryXZ + Vector3.new(-9, 0, 9) -- just off the square pad's inner corner
	-- v952: only counts as off the obby once the hop back really happened (place() skips a move within 0.6 s of the last one;
	-- that used to forget the player was on the obby while they still stood on the exit pad, so the pad stopped working)
	if place(p, back, Vector3.new(platPos.X, FY, platPos.Z)) then
		onObby[p] = nil
		p:SetAttribute("LuckObbyOn", nil)
	end
end
local function toCheckpoint(p)
	local cp = onObby[p] or 0
	local s = spots[cp] or spots[0]
	if place(p, s.pos, s.look) then p:SetAttribute("LuckObbyFalls", (p:GetAttribute("LuckObbyFalls") or 0) + 1) end
end
local function playerFrom(hit)
	local ch = hit and hit:FindFirstAncestorOfClass("Model")
	local p = ch and Players:GetPlayerFromCharacter(ch)
	if p and not inRound(p) then return p end
	return nil
end
-- catch zones (the 0.2 s check below does the same job; this one is just quicker)
local function caught(hit)
	local p = playerFrom(hit)
	if not p then return end
	if not onObby[p] then onObby[p] = 0 p:SetAttribute("LuckObbyOn", true) end
	toCheckpoint(p)
end
catchA.Touched:Connect(caught)
catchB.Touched:Connect(caught)
-- step-on circles and the checkpoint are read from positions (cheap, and works for every body / morph)
local exitPads = { exitStart, exitTop }
local checkPos = spots[CHECK_I].pos
local function flat(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
local function standingOn(q, center, radius)
	local dy = q.Y - center.Y
	return flat(q, center) < radius and dy > -0.5 and dy < 7
end
local function stepChecks(p, q)
	if not onObby[p] then
		if math.abs(q.X - entryXZ.X) < PAD / 2 and math.abs(q.Z - entryXZ.Z) < PAD / 2 and q.Y - FY > -0.5 and q.Y - FY < 7 then -- on the square
			if place(p, spots[0].pos, spots[0].look) then onObby[p] = 0 p:SetAttribute("LuckObbyOn", true) p:SetAttribute("LuckObbyCP", 0) end
		end
		return
	end
	for _, ex in ipairs(exitPads) do
		if standingOn(q, ex.Position, 2.4) then toLobby(p) return end
	end
	if onObby[p] < CHECK_I and standingOn(q, checkPos, 6) then onObby[p] = CHECK_I p:SetAttribute("LuckObbyCP", CHECK_I) end
end
-- the safety net: every 0.2 s, anyone outside a round who is below the glass level near the obby goes back up
local zoneMin = Vector3.new(C.X - 200, 300, C.Z - 200)
local zoneMax = Vector3.new(C.X + 200, FY - 7, C.Z + 200)
task.spawn(function()
	while true do
		task.wait(0.2)
		for _, p in ipairs(Players:GetPlayers()) do
			if inRound(p) then
				if onObby[p] then onObby[p] = nil p:SetAttribute("LuckObbyOn", nil) end
			else
				local hrp = root(p)
				if hrp then
					local q = hrp.Position
					stepChecks(p, q)
					local outsideWalls = math.abs(q.X - platPos.X) > HX + 4 or math.abs(q.Z - platPos.Z) > HZ + 4
					if q.Y < zoneMax.Y and q.Y > zoneMin.Y and q.X > zoneMin.X and q.X < zoneMax.X and q.Z > zoneMin.Z and q.Z < zoneMax.Z
						and (onObby[p] or outsideWalls) then
						if not onObby[p] then onObby[p] = 0 p:SetAttribute("LuckObbyOn", true) end
						toCheckpoint(p)
					end
				end
			end
		end
	end
end)

-- ===== the Luck Orb: charge + cooldown, saved in its own DataStore =====
local ev = RS:FindFirstChild("SOPLuckOrbEvent")
if not ev then ev = Instance.new("RemoteEvent") ev.Name = "SOPLuckOrbEvent" ev.Parent = RS end
local store = nil
pcall(function() store = DataStoreService:GetDataStore(STORE_NAME) end)
local state = {} -- [player] = { loaded, last, charge, busy }
local function key(p) return "p_" .. p.UserId end
local function publish(p, st)
	p:SetAttribute("LuckOrbReadyAt", (st.last or 0) + COOLDOWN)
	p:SetAttribute("LuckOrbCharge", st.charge == true)
end
local function load(p)
	local st = state[p]
	if not st then return end
	for attempt = 1, 4 do
		local ok, v = pcall(function() return store and store:GetAsync(key(p)) end)
		if ok and store then
			v = type(v) == "table" and v or {}
			st.last = tonumber(v.last) or 0
			st.charge = v.charge == true
			st.loaded = true
			if p.Parent then publish(p, st) end
			return
		end
		task.wait(2 * attempt)
		if not p.Parent then return end
	end
	warn("[SOPLuckObby] could not read " .. STORE_NAME .. " for " .. p.Name .. "; the orb stays closed for them this session")
end
local function onPlayer(p)
	state[p] = { loaded = false, last = 0, charge = false }
	p:SetAttribute("LuckOrbCharge", false)
	task.spawn(load, p)
	-- a charge used by a roll (KitHandler sets LuckOrbCharge = false): remember it in the store
	p:GetAttributeChangedSignal("LuckOrbCharge"):Connect(function()
		local st = state[p]
		if not st or not st.loaded then return end
		if st.charge and p:GetAttribute("LuckOrbCharge") ~= true then
			st.charge = false
			ev:FireClient(p, "used")
			-- bug hunt 2 (Nov 10): retried. One DataStore hiccup here used to leave charge = true in the store, so the next join
			-- handed the same 2x Luck back (a second lucky roll). The server keeps trying after the player leaves, too.
			local lastUsed = st.last or 0
			task.spawn(function()
				for attempt = 1, 5 do
					local ok = pcall(function()
						store:UpdateAsync(key(p), function(old)
							old = type(old) == "table" and old or {}
							return { last = math.max(tonumber(old.last) or 0, lastUsed), charge = false }
						end)
					end)
					if ok then return end
					task.wait(2 * attempt)
				end
				warn("[SOPLuckObby] could not save a used 2x Luck charge for " .. p.Name)
			end)
		end
	end)
end
-- v952: a reset / death on the obby respawns you in the lobby: you are off the obby (the green entry square used to stay dead
-- for you after that, because the server still thought you were up there)
local function hookRespawn(p)
	p.CharacterAdded:Connect(function()
		onObby[p] = nil
		lastMove[p] = nil
		p:SetAttribute("LuckObbyOn", nil)
	end)
end
for _, p in ipairs(Players:GetPlayers()) do onPlayer(p) hookRespawn(p) end
Players.PlayerAdded:Connect(function(p) onPlayer(p) hookRespawn(p) end)
Players.PlayerRemoving:Connect(function(p) state[p] = nil onObby[p] = nil lastMove[p] = nil end)

prompt.Triggered:Connect(function(p)
	local st = state[p]
	if inRound(p) then return end
	if not st or not st.loaded or not store then ev:FireClient(p, "wait") return end
	if st.busy then return end
	if st.charge then ev:FireClient(p, "stacked") return end
	local now = os.time()
	if now - (st.last or 0) < COOLDOWN then ev:FireClient(p, "cooldown", (st.last or 0) + COOLDOWN - now) return end
	st.busy = true
	local denied, deniedLast, deniedCharge = false, nil, nil
	local ok, err = pcall(function()
		store:UpdateAsync(key(p), function(old)
			old = type(old) == "table" and old or {}
			local l = tonumber(old.last) or 0
			if old.charge == true or now - l < COOLDOWN then -- another server already gave one: the store wins
				denied, deniedLast, deniedCharge = true, l, old.charge == true
				return nil
			end
			denied = false
			return { last = now, charge = true }
		end)
	end)
	st.busy = false
	if not p.Parent then return end
	if not ok then warn("[SOPLuckObby] save failed: " .. tostring(err)) ev:FireClient(p, "wait") return end
	if denied then
		st.last, st.charge = deniedLast or st.last, deniedCharge
		publish(p, st)
		if st.charge then ev:FireClient(p, "stacked") else ev:FireClient(p, "cooldown", st.last + COOLDOWN - os.time()) end
		return
	end
	st.last, st.charge = now, true
	publish(p, st)
	ev:FireClient(p, "granted")
end)
