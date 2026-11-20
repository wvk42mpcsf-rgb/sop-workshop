-- LobbyArenaScreen (assistant overnight lane, Nov 7 2026, SOP Test): the ARENA LIVE screen in the lobby.
-- Owner (Nov 7 12:22 AM): "a place to watch the match ... clearer routes to existing features ... help new players understand".
-- A big screen on the lobby's west side, facing the spawn, built in the Daily Spin wheel's design language (navy pedestal +
-- gold trim, pearl bezel, gold studs) from plain primitives (no uploads). The SCREEN face is drawn per player by
-- StarterPlayerScripts.LobbyArenaScreenClient (round state, fighters still standing, kill feed, last winner) from what
-- RoundSystem / SpectateFocus already send to every client; the two ProximityPrompts here are LOCAL to each player (the client
-- adds them) so "Watch Live" opens that player's own Spectate panel. This script changes nothing about rounds, data or the glass.
-- ROLLBACK: delete this script and StarterPlayerScripts.LobbyArenaScreenClient.
if workspace:FindFirstChild("LobbyArenaScreen") then return end

local NAVY = Color3.fromHex("423F61")
local NAVY_D = Color3.fromHex("29243D")
local PEARL = Color3.fromHex("F3F5FA")
local GOLD = Color3.fromHex("FFD43B")
local SCREEN_BG = Color3.fromHex("1B1F3B")

local plat = workspace:FindFirstChild("LobbyHub") and workspace.LobbyHub:FindFirstChild("MainPlatform")
local platPos, platSize = Vector3.new(200, 480, 0), Vector3.new(120, 3, 120)
if plat and plat:IsA("BasePart") then platPos, platSize = plat.CFrame.Position, plat.Size end
-- west edge, 6 studs in from the glass edge, centred on the platform's z; faces the platform centre (+X)
local basePos = platPos + Vector3.new(-platSize.X / 2 + 6, platSize.Y / 2, 0)
local look = CFrame.lookAt(basePos, Vector3.new(platPos.X, basePos.Y, platPos.Z))
local rot = look.Rotation

local model = Instance.new("Model")
model.Name = "LobbyArenaScreen"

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
	p.Parent = model
	return p
end
-- local frame helper: x = right (seen from the platform), y = up, z = toward the back wall
local function at(x, y, z) return CFrame.new(basePos) * rot * CFrame.new(-x, y, z) end
local function cyl(name, len, d, cf, color) return part(name, Enum.PartType.Cylinder, Vector3.new(len, d, d), cf, color) end

local SW, SH = 28, 15.75         -- screen face (studs)
local SY = 4.4 + SH / 2         -- screen centre height above the glass (legs show below it)
-- base: a long stepped navy plinth with gold lips (same build as the wheel's BaseBoard / BaseTrim / BaseStep)
part("BaseBoard", nil, Vector3.new(SW + 2, 0.7, 3.4), at(0, 0.35, 0.6), NAVY)
part("BaseTrim", nil, Vector3.new(SW + 2.1, 0.14, 3.5), at(0, 0.5, 0.6), GOLD) -- v749: a thin band below the top, navy on top
part("BaseStep", nil, Vector3.new(SW - 1, 0.5, 2.6), at(0, 0.97, 0.7), NAVY)
part("StepTrim", nil, Vector3.new(SW - 0.9, 0.1, 2.7), at(0, 1.08, 0.7), GOLD) -- v749: band, not a slab
-- two fluted navy posts with gold bands and gold ball finials, holding the screen
for _, sx in ipairs({ -(SW / 2 - 2.2), SW / 2 - 2.2 }) do
	part("Post", nil, Vector3.new(1.3, SY + SH / 2 + 0.4 - 1.3, 1.1), at(sx, 1.3 + (SY + SH / 2 + 0.4 - 1.3) / 2, 1.15), NAVY)
	for _, fx in ipairs({ -0.36, 0, 0.36 }) do
		part("Flute", nil, Vector3.new(0.12, 1.9, 0.1), at(sx + fx, 2.5, 0.6), NAVY_D)
	end
	local band = cyl("PostBand", 0.26, 1.7, at(sx, 3.5, 1.15) * CFrame.Angles(0, 0, math.rad(90)), GOLD)
	band.Shape = Enum.PartType.Cylinder
end
-- the screen: pearl bezel, navy frame ring, the dark face, gold corner studs
part("Bezel", nil, Vector3.new(SW + 1.4, SH + 1.4, 0.7), at(0, SY, 0.85), PEARL)
part("Frame", nil, Vector3.new(SW + 2.0, SH + 2.0, 0.45), at(0, SY, 1.2), NAVY_D)
local face = part("Screen", nil, Vector3.new(SW, SH, 0.3), at(0, SY, 0.45), SCREEN_BG)
face:SetAttribute("SurfaceW", SW)
face:SetAttribute("SurfaceH", SH)
for _, cx in ipairs({ -1, 1 }) do
	for _, cy in ipairs({ -1, 1 }) do
		part("Stud", Enum.PartType.Ball, Vector3.new(0.75, 0.75, 0.75), at(cx * (SW / 2 + 0.35), SY + cy * (SH / 2 + 0.35), 0.45), GOLD)
	end
end
-- along the bezel: 6 small gold studs top and bottom (the wheel rim's studs)
for i = 1, 6 do
	local x = -SW / 2 + SW * (i - 0.5) / 6
	part("RimStud", Enum.PartType.Ball, Vector3.new(0.4, 0.4, 0.4), at(x, SY + SH / 2 + 0.38, 0.45), GOLD)
	part("RimStud", Enum.PartType.Ball, Vector3.new(0.4, 0.4, 0.4), at(x, SY - SH / 2 - 0.38, 0.45), GOLD)
end
-- crest on top: a pearl pill with a red LIVE lamp in a gold cup (the client lights it while a round is live)
local crestY = SY + SH / 2 + 1.25
part("Crest", nil, Vector3.new(6.2, 1.4, 0.9), at(0, crestY, 0.85), PEARL)
part("CrestTrim", nil, Vector3.new(6.4, 0.16, 1.0), at(0, crestY - 0.72, 0.85), GOLD)
local crestFace = part("CrestFace", nil, Vector3.new(4.4, 1.1, 0.1), at(0.6, crestY, 0.36), PEARL)
crestFace.Transparency = 1
cyl("LampCup", 0.5, 1.2, at(-2.3, crestY, 0.55) * CFrame.Angles(0, math.rad(90), 0), GOLD)
local lamp = part("LiveLamp", Enum.PartType.Ball, Vector3.new(0.85, 0.85, 0.85), at(-2.3, crestY, 0.3), Color3.fromHex("5A2430"), Enum.Material.SmoothPlastic)
-- the prompts' anchor: an invisible block at chest height in front of the screen
local hit = part("PromptAnchor", nil, Vector3.new(4, 4, 1), at(0, 3, -1.2), PEARL)
hit.Transparency = 1
hit.CanCollide = false
hit.CanQuery = false
hit.CanTouch = false
for _, p in ipairs(model:GetDescendants()) do
	if p:IsA("BasePart") and p ~= hit then p.CanTouch = false end
end
model.PrimaryPart = face
model:SetAttribute("ArenaScreen", true)
model.Parent = workspace
