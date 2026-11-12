-- LobbyExploreBoard (assistant overnight lane, Nov 7 2026, SOP Test v750): the EXPLORE board on the lobby's east side.
-- Owner (Nov 7): "clearer routes to existing features ... make existing features feel finished". A wide tap board facing the
-- spawn (opposite the Arena screen, same family: navy stepped plinth with thin gold bands, fluted navy posts, pearl bezel, gold
-- studs, a pearl crest), built from plain primitives, nothing uploaded. Its face is drawn per player by
-- StarterPlayerScripts.LobbyExploreBoardClient: five cards (Shop, Index, Quests, Daily Rewards, Battle Pass) that open the
-- game's OWN panels exactly the way the HUD buttons do. This script changes nothing about rounds, data, the shop or the glass.
-- ROLLBACK: delete this script and StarterPlayerScripts.LobbyExploreBoardClient.
if workspace:FindFirstChild("LobbyExploreBoard") then return end

local NAVY = Color3.fromHex("423F61")
local NAVY_D = Color3.fromHex("29243D")
local PEARL = Color3.fromHex("F3F5FA")
local GOLD = Color3.fromHex("FFD43B")
local FACE_BG = Color3.fromHex("1B1F3B")

local plat = workspace:FindFirstChild("LobbyHub") and workspace.LobbyHub:FindFirstChild("MainPlatform")
local platPos, platSize = Vector3.new(200, 480, 0), Vector3.new(120, 3, 120)
if plat and plat:IsA("BasePart") then platPos, platSize = plat.CFrame.Position, plat.Size end
-- east edge, 6 studs in from the glass edge, centred on the platform's z (mirrors the Arena screen); faces the centre (-X)
local basePos = platPos + Vector3.new(platSize.X / 2 - 6, platSize.Y / 2, 0)
local rot = CFrame.lookAt(basePos, Vector3.new(platPos.X, basePos.Y, platPos.Z)).Rotation

local model = Instance.new("Model")
model.Name = "LobbyExploreBoard"
local function part(name, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CastShadow = false
	p.CanTouch = false
	p.Parent = model
	return p
end
-- x = right (seen from the platform), y = up, z = toward the back wall
local function at(x, y, z) return CFrame.new(basePos) * rot * CFrame.new(-x, y, z) end

local SW, SH = 22, 7.6            -- the tap face (studs)
local SY = 2.3 + SH / 2           -- low enough to read and tap from the glass on a phone
part("BaseBoard", nil, Vector3.new(SW + 2, 0.7, 3.2), at(0, 0.35, 0.6), NAVY)
part("BaseTrim", nil, Vector3.new(SW + 2.1, 0.14, 3.3), at(0, 0.5, 0.6), GOLD)
part("BaseStep", nil, Vector3.new(SW - 1, 0.45, 2.4), at(0, 0.92, 0.75), NAVY)
part("StepTrim", nil, Vector3.new(SW - 0.9, 0.1, 2.5), at(0, 1.02, 0.75), GOLD)
for _, sx in ipairs({ -(SW / 2 + 0.2), SW / 2 + 0.2 }) do
	local top = SY + SH / 2 + 1.2
	part("Post", nil, Vector3.new(1.2, top - 1.1, 1.1), at(sx, 1.1 + (top - 1.1) / 2, 1.0), NAVY)
	for _, fx in ipairs({ -0.33, 0, 0.33 }) do part("Flute", nil, Vector3.new(0.11, 1.6, 0.1), at(sx + fx, 2.2, 0.42), NAVY_D) end
	local band = part("PostBand", Enum.PartType.Cylinder, Vector3.new(0.24, 1.55, 1.55), at(sx, 3.05, 1.0) * CFrame.Angles(0, 0, math.rad(90)), GOLD)
	part("Finial", Enum.PartType.Ball, Vector3.new(0.9, 0.9, 0.9), at(sx, top + 0.35, 1.0), GOLD)
end
part("Bezel", nil, Vector3.new(SW + 1.2, SH + 1.2, 0.6), at(0, SY, 0.8), PEARL)
part("Frame", nil, Vector3.new(SW + 1.8, SH + 1.8, 0.4), at(0, SY, 1.1), NAVY_D)
local face = part("Face", nil, Vector3.new(SW, SH, 0.3), at(0, SY, 0.45), FACE_BG)
face:SetAttribute("SurfaceW", SW)
face:SetAttribute("SurfaceH", SH)
for i = 1, 8 do
	local x = -SW / 2 + SW * (i - 0.5) / 8
	part("RimStud", Enum.PartType.Ball, Vector3.new(0.36, 0.36, 0.36), at(x, SY + SH / 2 + 0.33, 0.45), GOLD)
end
-- crest: a pearl pill on top with a gold trim; the client writes EXPLORE on it
local crestY = SY + SH / 2 + 1.25
part("Crest", nil, Vector3.new(7.2, 1.4, 0.9), at(0, crestY, 0.8), PEARL)
part("CrestTrim", nil, Vector3.new(7.4, 0.16, 1.0), at(0, crestY - 0.72, 0.8), GOLD)
for _, sx in ipairs({ -3.25, 3.25 }) do part("CrestStud", Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.5), at(sx, crestY, 0.3), GOLD) end
local crestFace = part("CrestFace", nil, Vector3.new(5.6, 1.15, 0.1), at(0, crestY, 0.32), PEARL)
crestFace.Transparency = 1
crestFace.CanCollide = false
crestFace.CanQuery = false
model.PrimaryPart = face
model:SetAttribute("ExploreBoard", true)
model.Parent = workspace
