-- SOPLobbyDecor (assistant, Nov 9 2026 overnight, SOP Test): lobby dressing, built on THIS client from Parts (no uploads, no images).
-- Owner, Nov 8 11:00 PM: "improve the lobby visually". LobbyHub is locked, so nothing of it is touched: this builds a separate
-- Model Workspace.SOPLobbyDecor around the lobby platform (centre 200, 480, 0; 120 x 120).
-- v934 (Owner, Nov 9 4:14 PM: "remove all the yellow orbs and misc pillars decorations in the lobby"): REMOVED the 4 grand corner
-- columns (each with a gold orb), the ring of 12 floating sky pillars (4 with gold orbs), the 16 drifting lantern orbs and the 2 gold
-- orbs on the welcome sign. KEPT: the pearl + gold rim just outside the platform edge (below the floor), the welcome sign on its two
-- posts, and the light lobby-only colour grade.
-- Everything: Anchored, CanCollide / CanTouch / CanQuery off, CastShadow off. Rollback: disable or delete this LocalScript.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer

local C0 = Vector3.new(200, 480, 0)
local HALF = 60
local FLOOR = 481.5
local WHITE = Color3.new(1, 1, 1)
local function hex(s) return Color3.fromHex(s) end
local PEARL, PEARL2, MARBLE_D = hex("F3F6FB"), hex("E4EAF4"), hex("C9D4E6")
local GOLD, GOLDL, NAVY = hex("F5B73B"), hex("FFD67A"), hex("1E2A4A")

local function lowDetail() return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true end
local function reduced() return player:GetAttribute("ReducedMotion") == true end

local old = workspace:FindFirstChild("SOPLobbyDecor")
if old then old:Destroy() end
local model = Instance.new("Model")
model.Name = "SOPLobbyDecor"

local function part(name, size, cf, color, mat, shape, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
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
local function cyl(name, len, d, pos, color, mat, parent)
	return part(name, Vector3.new(len, d, d), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, mat, Enum.PartType.Cylinder, parent)
end
local function ball(name, d, pos, color, mat, parent)
	return part(name, Vector3.new(d, d, d), CFrame.new(pos), color, mat, Enum.PartType.Ball, parent)
end

local lights, emitters, bobbers = {}, {}, {}

-- 2) pearl + gold rim just outside the platform edge (below floor level, never in the way)
local rimY = FLOOR - 1.6
for _, s in ipairs({ { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
	local along = s[1] == 0
	local len = 2 * HALF + 6
	local pos = Vector3.new(C0.X + s[1] * (HALF + 1.4), rimY, C0.Z + s[2] * (HALF + 1.4))
	local size = along and Vector3.new(len, 3.2, 2.6) or Vector3.new(2.6, 3.2, len)
	part("Rim", size, CFrame.new(pos), PEARL, Enum.Material.Marble)
	local tpos = pos + Vector3.new(s[1] * 1.35, 1.0, s[2] * 1.35)
	part("RimGold", along and Vector3.new(len, 0.35, 0.2) or Vector3.new(0.2, 0.35, len), CFrame.new(tpos), GOLD, Enum.Material.Metal)
	part("RimUnder", along and Vector3.new(len - 2, 1.4, 1.8) or Vector3.new(1.8, 1.4, len - 2), CFrame.new(pos - Vector3.new(0, 2.2, 0)), MARBLE_D, Enum.Material.Marble)
end

-- 5) the welcome sign, high on the north side, facing the platform
do
	local g = Instance.new("Model") g.Name = "WelcomeSign" g.Parent = model
	local cx, cy, cz = C0.X, FLOOR + 30, C0.Z - HALF - 10
	local face = CFrame.lookAt(Vector3.new(cx, cy, cz), Vector3.new(cx, cy, C0.Z))
	local W, H = 44, 11
	part("Board", Vector3.new(W, H, 1), face, PEARL, Enum.Material.SmoothPlastic, nil, g)
	part("Frame", Vector3.new(W + 1.6, H + 1.6, 0.8), face * CFrame.new(0, 0, 0.4), GOLD, Enum.Material.Metal, nil, g)
	part("Back", Vector3.new(W + 2.4, H + 2.4, 0.6), face * CFrame.new(0, 0, 0.9), NAVY, Enum.Material.SmoothPlastic, nil, g)
	for s = -1, 1, 2 do
		cyl("Post", 30, 2.2, (face * CFrame.new(s * (W / 2 + 2), -15, 0.6)).Position, hex("F4F7FC"), Enum.Material.Marble, g)
	end
	local board = g:FindFirstChild("Board")
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 24
	sg.LightInfluence = 0
	sg.Brightness = 1.2
	sg.Parent = board
	local function lbl(text, y, h, size, color, strokeC)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.Text = text
		t.TextScaled = true
		t.TextColor3 = color
		t.Size = UDim2.fromScale(0.92, h)
		t.Position = UDim2.fromScale(0.04, y)
		if strokeC then local st = Instance.new("UIStroke") st.Color = strokeC st.Thickness = 6 st.Parent = t end
		t.Parent = sg
		return t
	end
	local t1 = lbl("WELCOME TO", 0.07, 0.17, 40, hex("5A6785"))
	local t2 = lbl("SURVIVE ON PILLARS", 0.24, 0.46, 90, GOLD, NAVY)
	local gr = Instance.new("UIGradient")
	gr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("FFE9A8")), ColorSequenceKeypoint.new(0.5, GOLD), ColorSequenceKeypoint.new(1, hex("F08A24")) })
	gr.Rotation = 90
	gr.Parent = t2
	lbl("Stay high. Knock them off. Don't fall in!", 0.72, 0.18, 36, NAVY)
end

model.Parent = workspace

-- ===== lobby-only light colour grade =====
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "SOPLobbyGrade"
grade.Brightness = 0.02
grade.Contrast = 0.06
grade.Saturation = 0.1
grade.TintColor = Color3.fromRGB(255, 251, 244)
grade.Enabled = false
grade.Parent = Lighting
local function inRound() return player:GetAttribute("InRound") == true end
local function nearLobby()
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return not inRound() end
	return (hrp.Position - C0).Magnitude < 260
end

-- ===== settings: Low Detail / Particle FX off = no sparkles, no lights =====
local function applyDetail()
	local ld = lowDetail()
	for _, e in ipairs(emitters) do e.Enabled = not ld end
	for _, l in ipairs(lights) do l.Enabled = not ld end
end
applyDetail()
player:GetAttributeChangedSignal("LowDetailMode"):Connect(applyDetail)
player:GetAttributeChangedSignal("DisableVisualEffects"):Connect(applyDetail)

-- ===== motion: gentle bobbing, only while the lobby is near (saves the round's frame time) =====
local t, acc = 0, 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 1 / 30 then return end
	local step = acc
	acc = 0
	local near = nearLobby()
	grade.Enabled = near and not inRound()
	if not near or reduced() then return end
	t += step
	for _, b in ipairs(bobbers) do
		local dy = math.sin(t * b.speed + b.ph) * b.amp
		for k, p in ipairs(b.parts) do p.CFrame = b.base[k] + Vector3.new(0, dy, 0) end
	end
end)
