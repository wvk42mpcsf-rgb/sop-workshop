-- LobbyChampions (assistant overnight lane, Nov 7 2026, SOP Test): the CHAMPIONS podium in the lobby.
-- v750: pearl capitals with rank-colour necking + top plates, the board's post removed (it floats), celebration emotes.
-- Owner (Nov 7 12:22 AM): "displays that show off players". The all-time top 3 of the MOST WINS board stand as avatar statues on
-- three of the game's own pillars (the Arena's MiddlePillar meshes abacus / shaft / capital, cloned and scaled, no uploads):
-- 2nd left (silver), 1st centre and tallest (gold, crown), 3rd right (bronze), like the approved end-of-round podium. Each pillar
-- has a navy plaque: rank, name, wins. A free spot says "WIN ROUNDS TO CLAIM THIS PILLAR". The data is READ ONLY from the same
-- OrderedDataStore the Most Wins board reads (LB_TotalWins_v1, written by LeaderboardManager); nothing is ever written.
-- Statues are anchored, CanCollide/CanQuery/CanTouch off, health locked, nameplates off, and live above the arena's height limit
-- (SpectateFocus ignores bodies above y 300), so rounds, spectate and items never see them. The glass platform is untouched.
-- ROLLBACK: delete this script.
if workspace:FindFirstChild("LobbyChampions") then return end
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local NAVY = Color3.fromHex("423F61")
local NAVY_D = Color3.fromHex("29243D")
local PEARL = Color3.fromHex("F3F5FA")
local GOLD = Color3.fromHex("FFD43B")
local MEDAL = { Color3.fromHex("FFD43B"), Color3.fromHex("CDD5E3"), Color3.fromHex("E3A066") }
local MEDAL_TXT = { "FFE23A", "E4EAF5", "F2B27A" }
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
local INK = Color3.fromRGB(21, 19, 31)

local plat = workspace:FindFirstChild("LobbyHub") and workspace.LobbyHub:FindFirstChild("MainPlatform")
local platPos, platSize = Vector3.new(200, 480, 0), Vector3.new(120, 3, 120)
if plat and plat:IsA("BasePart") then platPos, platSize = plat.CFrame.Position, plat.Size end
-- south edge, 7 studs in from the glass edge, centred on x; faces the platform centre
local basePos = platPos + Vector3.new(0, platSize.Y / 2, platSize.Z / 2 - 7)
local rot = CFrame.lookAt(basePos, Vector3.new(platPos.X, basePos.Y, platPos.Z)).Rotation
local function at(x, y, z) return CFrame.new(basePos) * rot * CFrame.new(-x, y, z) end -- x = right as seen from the platform

local model = Instance.new("Model")
model.Name = "LobbyChampions"
local function part(name, shape, size, cf, color, mat, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanTouch = false
	p.Parent = parent or model
	return p
end
local function textOn(adornee, props)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 60
	sg.LightInfluence = 0
	sg.MaxDistance = 200
	sg.Parent = adornee
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = FONT
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Size = UDim2.fromScale(1, 1)
	for k, v in pairs(props) do if k ~= "StrokeT" then t[k] = v end end
	t.Parent = sg
	local s = Instance.new("UIStroke")
	s.Thickness = props.StrokeT or 4
	s.Color = INK
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = t
	return t, sg
end

-- the game's own pillar meshes (white MiddlePillar), cloned while the arena is intact
local function meshOf(kind)
	local mp = workspace:FindFirstChild("Arena") and workspace.Arena:FindFirstChild("MiddlePillar")
	local m = mp and mp:FindFirstChild(kind)
	local g = m and m:FindFirstChild(kind .. "_geom")
	if g and g:IsA("MeshPart") then return g end
	return nil
end
local K = 0.1 -- 1/10 of the arena pillar
local NATIVE = { abacus = Vector3.new(38, 19, 38), shaft = Vector3.new(34, 144, 34), capital = Vector3.new(49, 31, 49) }
local function pillarPiece(kind, name, size, cf, color)
	local src = meshOf(kind)
	local p
	if src then
		p = src:Clone()
		for _, c in ipairs(p:GetChildren()) do c:Destroy() end
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanTouch = false
		p.Transparency = 0
		p.Parent = model
	else
		p = part(name, Enum.PartType.Cylinder, Vector3.new(size.Y, size.X, size.Z), cf * CFrame.Angles(0, 0, math.rad(90)), color)
	end
	return p
end

local SPOTS = { -- rank, x (viewer right +), shaft height
	{ 1, 0, 5.4 }, { 2, -8.5, 3.9 }, { 3, 8.5, 2.9 },
}
local tops, plaques = {}, {}
for _, s in ipairs(SPOTS) do
	local rank, x, hs = s[1], s[2], s[3]
	local b = NATIVE.abacus * K
	local sh = Vector3.new(NATIVE.shaft.X * K, hs, NATIVE.shaft.Z * K)
	local cp = NATIVE.capital * K
	pillarPiece("abacus", "Base" .. rank, b, at(x, b.Y / 2, 0), MEDAL[rank])
	pillarPiece("shaft", "Shaft" .. rank, sh, at(x, b.Y + hs / 2, 0), PEARL)
	-- v750: pearl capitals (the arena pillars' own white), with the rank colour kept as a thin necking band under the capital
	-- and as the top plate the champion stands on
	pillarPiece("capital", "Capital" .. rank, cp, at(x, b.Y + hs + cp.Y / 2, 0), PEARL)
	part("Necking" .. rank, Enum.PartType.Cylinder, Vector3.new(0.22, sh.X + 0.18, sh.X + 0.18), at(x, b.Y + hs - 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), MEDAL[rank]).CanCollide = false
	local topY = b.Y + hs + cp.Y
	local cap = part("TopPlate" .. rank, Enum.PartType.Cylinder, Vector3.new(0.3, cp.X - 0.1, cp.X - 0.1), at(x, topY + 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), MEDAL[rank])
	cap.CanCollide = true
	tops[rank] = { x = x, y = topY + 0.3 }
	-- navy plaque on the shaft's front: rank / name / wins
	local plq = part("Plaque" .. rank, nil, Vector3.new(3.0, 2.3, 0.25), at(x, b.Y + math.max(1.3, hs * 0.5), -1.78), NAVY)
	part("PlaqueRim" .. rank, nil, Vector3.new(3.2, 2.5, 0.18), at(x, b.Y + math.max(1.3, hs * 0.5), -1.66), MEDAL[rank])
	local holder = Instance.new("SurfaceGui")
	holder.Face = Enum.NormalId.Front
	holder.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	holder.PixelsPerStud = 80
	holder.LightInfluence = 0
	holder.MaxDistance = 160
	holder.Parent = plq
	local function line(y, h, txt, col, st)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.FontFace = FONT
		t.TextScaled = true
		t.Text = txt
		t.TextColor3 = col
		t.Position = UDim2.fromScale(0.05, y)
		t.Size = UDim2.fromScale(0.9, h)
		t.Parent = holder
		local s2 = Instance.new("UIStroke")
		s2.Thickness = st
		s2.Color = INK
		s2.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		s2.Parent = t
		return t
	end
	plaques[rank] = {
		rank = line(0.04, 0.34, "#" .. rank, Color3.fromHex(MEDAL_TXT[rank]), 5),
		name = line(0.4, 0.3, "---", Color3.new(1, 1, 1), 4),
		wins = line(0.72, 0.22, "", Color3.fromHex("B6FF6A"), 3),
	}
end
-- low pearl kerb joining the three bases (keeps the podium one piece; 0.35 tall, so nobody trips)
part("Kerb", nil, Vector3.new(21.5, 0.35, 4.4), at(0, 0.175, 0.2), NAVY)
part("KerbTrim", nil, Vector3.new(21.6, 0.08, 4.5), at(0, 0.24, 0.2), GOLD) -- v749: band below the top
-- title board, floating behind #1
local boardY = tops[1].y + 8.6
-- v750: no post (owner's taste: no plain-part piles); the board floats behind #1 like the lobby itself floats in the sky
local board = part("Board", nil, Vector3.new(11, 2.4, 0.6), at(0, boardY, 3.0), NAVY)
part("BoardRim", nil, Vector3.new(11.6, 3.0, 0.4), at(0, boardY, 3.25), PEARL)
part("BoardTrim", nil, Vector3.new(11.7, 0.16, 0.7), at(0, boardY - 1.55, 3.05), GOLD)
for _, sx in ipairs({ -5.8, 5.8 }) do part("BoardStud", Enum.PartType.Ball, Vector3.new(0.6, 0.6, 0.6), at(sx, boardY, 2.75), GOLD) end
textOn(board, { Text = "CHAMPIONS", Position = UDim2.fromScale(0.04, 0.06), Size = UDim2.fromScale(0.92, 0.6), StrokeT = 6 })
local sub = textOn(board, { Text = "MOST WINS OF ALL TIME", TextColor3 = Color3.fromHex("FFE23A"), Position = UDim2.fromScale(0.15, 0.66), Size = UDim2.fromScale(0.7, 0.28), StrokeT = 3 })
sub.Parent.Name = "SubText"
-- a gold crown over #1's head
-- v753 (owner, Nov 7 8:02 AM: "choose a good looking default crown in Roblox toolbox", "float slowly up and down and shine and be
-- super golden"): ServerStorage.ChampionsCrown is a free Creator Store crown mesh (asset 8269921264 "Crown" by milolemonade15; its
-- mesh and texture are the creator's own public assets, nothing re-uploaded, no scripts kept). It gets a gold sheen, a warm light
-- and a few gold glints; the client script LobbyChampionsCrownFx bobs and slowly turns it. If the asset is missing, the v749
-- primitive crown below is built instead.
local CROWN_W = 2.3 -- studs across
local crown
local crownTemplate = game:GetService("ServerStorage"):FindFirstChild("ChampionsCrown")
if crownTemplate then
	crown = crownTemplate:Clone()
	crown.Name = "Crown"
	for _, d in ipairs(crown:GetDescendants()) do
		if not (d:IsA("BasePart") or d:IsA("DataModelMesh") or d:IsA("Decal") or d:IsA("SurfaceAppearance") or d:IsA("Attachment")) then d:Destroy() end
	end
	local _, csz = crown:GetBoundingBox()
	local w = math.max(csz.X, csz.Z)
	if w > 0 then pcall(function() crown:ScaleTo(crown:GetScale() * CROWN_W / w) end) end
	local main
	for _, p in ipairs(crown:GetDescendants()) do
		if p:IsA("BasePart") then
			main = main or p
			p.Anchored = true
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Foil
			p.Reflectance = 0.3
			p.Color = Color3.fromRGB(255, 200, 40)
		end
	end
	if main then
		crown.PrimaryPart = main
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 205, 80)
		light.Brightness = 2.2
		light.Range = 9
		light.Shadows = false
		light.Parent = main
		local glints = Instance.new("ParticleEmitter")
		glints.Name = "Glints"
		glints.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		glints.Color = ColorSequence.new(Color3.fromRGB(255, 240, 170), Color3.fromRGB(255, 196, 40))
		glints.LightEmission = 1
		glints.LightInfluence = 0
		glints.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(1, 0) })
		glints.Transparency = NumberSequence.new(0.1)
		glints.Lifetime = NumberRange.new(0.8, 1.4)
		glints.Rate = 5
		glints.Speed = NumberRange.new(0.3, 0.8)
		glints.SpreadAngle = Vector2.new(180, 180)
		glints.Rotation = NumberRange.new(0, 360)
		glints.RotSpeed = NumberRange.new(-90, 90)
		glints.Parent = main
	end
	crown:PivotTo(at(0, tops[1].y + 6.4, 0))
else
	crown = Instance.new("Model")
	crown.Name = "Crown"
	local crownCF = at(0, tops[1].y + 6.4, 0)
	-- v749: an open band of 12 gold segments (reads as a ring, not a disc), 6 spikes with ruby tips, a navy inner lining
	local R = 1.25
	for i = 0, 11 do
		local a = math.rad(i * 30)
		local cf = crownCF * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -R)
		part("BandSeg", nil, Vector3.new(0.7, 0.55, 0.16), cf, GOLD, nil, crown)
		part("Lining", nil, Vector3.new(0.66, 0.4, 0.06), cf * CFrame.new(0, 0, 0.11), NAVY, nil, crown)
		if i % 2 == 0 then
			local sc = cf * CFrame.new(0, 0.62, 0)
			-- two wedges back to back: an isosceles spike seen from outside
			part("Spike", Enum.PartType.Wedge, Vector3.new(0.16, 0.75, 0.3), sc * CFrame.new(-0.15, 0, 0) * CFrame.Angles(0, math.rad(90), 0), GOLD, nil, crown)
			part("Spike", Enum.PartType.Wedge, Vector3.new(0.16, 0.75, 0.3), sc * CFrame.new(0.15, 0, 0) * CFrame.Angles(0, math.rad(-90), 0), GOLD, nil, crown)
			part("Tip", Enum.PartType.Ball, Vector3.new(0.26, 0.26, 0.26), sc * CFrame.new(0, 0.45, 0), Color3.fromHex("FF5A6E"), Enum.Material.Neon, crown)
		else
			part("Gem", Enum.PartType.Ball, Vector3.new(0.22, 0.22, 0.12), cf * CFrame.new(0, 0, -0.09), Color3.fromHex("4FA8FF"), Enum.Material.Neon, crown)
		end
	end
end
crown:SetAttribute("Home", crown:GetPivot())
crown.Parent = model
for _, p in ipairs(crown:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false p.CanQuery = false end end

local statues = Instance.new("Folder")
statues.Name = "Statues"
statues.Parent = model
model.Parent = workspace

local setupEmotes
-- ---------- v750: celebration emotes ----------
-- Roblox's own default avatar emotes (the /e wave, /e cheer, /e dance animations every experience can play; nothing uploaded).
-- Each champion breathes in the default idle and, every ~16 s in turn, celebrates: #1 cheers, #2 waves, #3 cheers;
-- a new champion taking a spot celebrates straight away.
local EMOTE = {
	R15 = { idle = "rbxassetid://507766388", cheer = "rbxassetid://507770677", wave = "rbxassetid://507770239", dance = "rbxassetid://507771019" },
	R6 = { idle = "rbxassetid://180435571", cheer = "rbxassetid://129423030", wave = "rbxassetid://128777973", dance = "rbxassetid://182435998" },
}
local CELEBRATE = { "cheer", "wave", "cheer" }
local tracks = {} -- [rank] = { idle = AnimationTrack, cheer = ..., wave = ... }
local function loadTrack(animator, id, prio, looped)
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, t = pcall(function() return animator:LoadAnimation(a) end)
	if not ok or not t then return nil end
	t.Priority = prio
	t.Looped = looped
	return t
end
setupEmotes = function(rank, m)
	tracks[rank] = nil
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not hum or not m:FindFirstChild("HumanoidRootPart") then return end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local set = EMOTE[hum.RigType == Enum.HumanoidRigType.R6 and "R6" or "R15"]
	local t = {}
	t.idle = loadTrack(animator, set.idle, Enum.AnimationPriority.Idle, true)
	t.celebrate = loadTrack(animator, set[CELEBRATE[rank]], Enum.AnimationPriority.Action, false)
	tracks[rank] = t
	if t.idle then pcall(function() t.idle:Play(0.3) end) end
	task.delay(1.2 + rank * 0.4, function()
		if tracks[rank] == t and t.celebrate then pcall(function() t.celebrate:Play(0.2) end) end
	end)
end
task.spawn(function()
	local turn = 0
	while true do
		task.wait(16 / 3)
		if not model.Parent then break end
		turn = turn % 3 + 1
		local t = tracks[turn]
		if t and t.celebrate and not t.celebrate.IsPlaying then pcall(function() t.celebrate:Play(0.2) end) end
	end
end)

-- ---------- statues ----------
local current = {} -- [rank] = userId
local function placeStatue(rank, userId)
	local old = statues:FindFirstChild("Champion" .. rank)
	if old then old:Destroy() end
	if not userId then return end
	local ok, m = pcall(function() return Players:CreateHumanoidModelFromUserId(userId) end)
	if not ok or not m then return end
	m.Name = "Champion" .. rank
	m:SetAttribute("LobbyStatue", true)
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.MaxHealth = math.huge
		hum.Health = math.huge
		hum.PlatformStand = true
		pcall(function() hum.EvaluateStateMachine = false end)
	end
	-- v750: only the root is anchored, so the limbs can play the champion's celebration emote (Motor6D joints stay intact)
	local hrp = m:FindFirstChild("HumanoidRootPart")
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = (hrp == nil) or (d == hrp)
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	local t = tops[rank]
	m:PivotTo(at(t.x, t.y + 3, 0)) -- a character looks along its -Z, the same way as at(): toward the platform centre
	local cf, size = m:GetBoundingBox()
	local bottom = cf.Position.Y - size.Y / 2
	m:PivotTo(m:GetPivot() + Vector3.new(0, (basePos.Y + t.y) - bottom, 0))
	m.Parent = statues
	setupEmotes(rank, m)
	if rank == 1 then
		local _, sz = m:GetBoundingBox()
		local _, csz = crown:GetBoundingBox()
		-- v753: the crown hovers with its bottom ~0.7 studs over the statue's head (bob is +-0.35, so it never touches)
		crown:PivotTo(at(t.x, t.y + sz.Y + 0.7 + csz.Y / 2, 0))
		crown:SetAttribute("Home", crown:GetPivot())
	end
end

local store = DataStoreService:GetOrderedDataStore("LB_TotalWins_v1")
local nameCache = {}
local function nameOf(userId)
	if nameCache[userId] then return nameCache[userId] end
	local p = Players:GetPlayerByUserId(userId)
	if p then nameCache[userId] = p.DisplayName return p.DisplayName end
	local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
	if ok and n then nameCache[userId] = n return n end
	return "Player"
end
local function fmt(n)
	n = math.floor(tonumber(n) or 0)
	if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
	if n >= 10000 then return string.format("%.1fK", n / 1000) end
	local s = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end
local function refresh()
	local ok, pages = pcall(function() return store:GetSortedAsync(false, 3) end)
	if not ok or not pages then return end
	local ok2, data = pcall(function() return pages:GetCurrentPage() end)
	if not ok2 or type(data) ~= "table" then return end
	for rank = 1, 3 do
		local e = data[rank]
		local uid = e and tonumber(e.key) or nil
		local pq = plaques[rank]
		if uid then
			pq.name.Text = nameOf(uid)
			pq.wins.Text = fmt(e.value) .. (tonumber(e.value) == 1 and " WIN" or " WINS")
		else
			pq.name.Text = "Your spot?"
			pq.wins.Text = "WIN ROUNDS TO CLAIM IT"
		end
		if current[rank] ~= uid then
			current[rank] = uid
			placeStatue(rank, uid)
		end
	end
	crown.Parent = current[1] and model or nil
end
task.spawn(function()
	task.wait(5)
	while model.Parent do
		pcall(refresh)
		task.wait(120)
	end
end)
