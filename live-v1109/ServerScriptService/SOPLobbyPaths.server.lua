-- SOPLobbyPaths (ServerScriptService Script) - assistant, overnight job D, Nov 8 2026, SOP Test.
-- Owner (Nov 8 12:32 AM): "improve items and lobby structure". Small, safe structure pass: the lobby is a wide open glass
-- floor with every feature on its edge, so a new player has no route. This lays thin inlaid floor paths from the spawn to
-- each feature (Arena screen W, Explore board E, Leaderboards N, Champions S, the Daily Spin circle SE) with a spawn
-- medallion and gold chevrons near each end, in the lobby's own family (navy + pearl + gold, like the Spin circle).
-- Everything sits ON the glass (the glass, LobbyHub, the Spin circle, the podium and the statues are not touched), is
-- see-through enough to watch the round below, anchored, and CanCollide / CanQuery / CanTouch / CastShadow off, so
-- walking, items, aim and spectate never notice it. Built once at server start; nothing runs after that.
-- ROLLBACK: delete this script.
if workspace:FindFirstChild("SOPLobbyPaths") then return end

local NAVY = Color3.fromHex("423F61")
local NAVY_D = Color3.fromHex("29243D")
local PEARL = Color3.fromHex("F3F5FA")
local GOLD = Color3.fromHex("FFD43B")

local plat = workspace:FindFirstChild("LobbyHub") and workspace.LobbyHub:FindFirstChild("MainPlatform")
local platPos, platSize = Vector3.new(200, 480, 0), Vector3.new(120, 3, 120)
if plat and plat:IsA("BasePart") then platPos, platSize = plat.CFrame.Position, plat.Size end
local FY = platPos.Y + platSize.Y / 2 -- glass top
local spawnPart = workspace:FindFirstChild("LobbyHub") and workspace.LobbyHub:FindFirstChild("LobbySpawn")
local S = Vector3.new(platPos.X, FY, platPos.Z)
if spawnPart and spawnPart:IsA("BasePart") then S = Vector3.new(spawnPart.Position.X, FY, spawnPart.Position.Z) end
local HX, HZ = platSize.X / 2, platSize.Z / 2

local model = Instance.new("Model")
model.Name = "SOPLobbyPaths"

local function part(name, size, cf, color, mat, tr, shape, parent)
	local p = Instance.new("Part")
	p.Name = name
	if shape then p.Shape = shape end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Transparency = tr or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent or model
	return p
end
local function disc(name, d, h, at, y, color, mat, tr, parent)
	return part(name, Vector3.new(h, d, d), CFrame.new(Vector3.new(at.X, FY + y, at.Z)) * CFrame.Angles(0, 0, math.rad(90)), color, mat, tr, Enum.PartType.Cylinder, parent)
end

-- ===== spawn medallion: navy disc, thin gold ring of segments, pearl inner dashes (no solid neon disc) =====
local med = Instance.new("Model") med.Name = "SpawnMedallion" med.Parent = model
local MR = 6.2
disc("Disc", 2 * MR, 0.06, S, 0.04, NAVY_D, nil, 0.12, med)
disc("Inner", 2 * 2.4, 0.04, S, 0.08, NAVY, nil, 0.05, med)
local function ring(r, count, w, color, mat, tr, y)
	for k = 0, count - 1 do
		local a = math.rad(k * 360 / count)
		local len = 2 * r * math.tan(math.rad(360 / count) / 2) * 0.95
		local pos = Vector3.new(S.X + r * math.cos(a), FY + y, S.Z + r * math.sin(a))
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		part("Seg", Vector3.new(w, 0.04, len), CFrame.lookAt(pos, pos + tangent), color, mat, tr, nil, med)
	end
end
ring(MR - 0.35, 72, 0.16, GOLD, nil, 0.25, 0.09) -- near-continuous thin gold line, not neon (v816 read as hazard tape)

-- ===== one path: navy inlay, gold neon edges, pearl centre dashes, 3 gold chevrons before the end =====
local function path(name, from, to)
	local g = Instance.new("Model") g.Name = name g.Parent = model
	local a = Vector3.new(from.X, FY, from.Z)
	local b = Vector3.new(to.X, FY, to.Z)
	local dir = b - a
	local len = dir.Magnitude
	if len < 6 then return end
	local u = dir.Unit
	local right = u:Cross(Vector3.new(0, 1, 0))
	local mid = a + dir / 2
	local base = CFrame.lookAt(mid, mid + u)
	local W = 1.8
	part("Inlay", Vector3.new(W, 0.05, len), base + Vector3.new(0, 0.04, 0), NAVY_D, nil, 0.18, nil, g)
	for _, s in ipairs({ -1, 1 }) do
		part("Edge", Vector3.new(0.08, 0.05, len), base + right * (s * (W / 2 - 0.04)) + Vector3.new(0, 0.07, 0), GOLD, nil, 0.35, nil, g)
	end
	-- small pearl diamonds down the middle (not road dashes), stopping before the chevrons
	local t = 1.6
	while t <= len - 7 do
		local c = a + u * t
		part("Stud", Vector3.new(0.26, 0.04, 0.26), CFrame.lookAt(c, c + u) * CFrame.Angles(0, math.rad(45), 0) + Vector3.new(0, 0.08, 0), PEARL, nil, 0.45, nil, g)
		t += 4
	end
	-- 3 chevrons pointing at the destination
	for i = 0, 2 do
		local c = a + u * (len - 5.6 + i * 1.7)
		for _, s in ipairs({ -1, 1 }) do
			local off = right * (s * 0.42) - u * 0.42
			local p0 = c + off
			local cf = CFrame.lookAt(p0, p0 + (u + right * (-s)).Unit) + Vector3.new(0, 0.09, 0)
			part("Chevron", Vector3.new(0.26, 0.05, 1.25), cf, GOLD, Enum.Material.Neon, 0.1, nil, g)
		end
	end
end

local START = MR + 0.6
local function fromSpawn(target) local d = Vector3.new(target.X - S.X, 0, target.Z - S.Z) return S + d.Unit * START end
-- destinations: 8 studs in front of each edge feature, and short of the Spin circle's rim (the circle itself is not touched)
local east = Vector3.new(platPos.X + HX - 14, FY, S.Z)
local west = Vector3.new(platPos.X - HX + 14, FY, S.Z)
local north = Vector3.new(S.X, FY, platPos.Z - HZ + 13)
local south = Vector3.new(S.X, FY, platPos.Z + HZ - 19)
path("PathExplore", fromSpawn(east), east)
path("PathArena", fromSpawn(west), west)
path("PathLeaderboards", fromSpawn(north), north)
path("PathChampions", fromSpawn(south), south)
local zone = Vector3.new(platPos.X + HX - 7, FY, platPos.Z + HZ - 7)
local fwd = (Vector3.new(platPos.X, FY, platPos.Z) - zone).Unit
local zc = zone + fwd * 10.5 -- the Spin circle's centre (LobbySpinWheel: basePos + fwd * 10.5, radius 5)
local spinEnd = zc + (S - zc).Unit * 7.2
path("PathDailySpin", fromSpawn(spinEnd), spinEnd)

model.Parent = workspace
