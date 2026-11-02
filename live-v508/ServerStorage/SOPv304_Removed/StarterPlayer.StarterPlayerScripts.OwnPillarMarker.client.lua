-- OwnPillarMarker (Tab, lane A, SOP Test v303, Oct 17 2026). Look-only LocalScript, client side only.
-- At RoundStart ("GO!") the pillar you stand on (the nearest Workspace.Arena.OuterN under your character) gets a white
-- Highlight, OUTLINE ONLY (FillTransparency 1, so the pillar's flat colour never changes), plus a small floating "YOU" tag
-- (white box, black outline, Fredoka). Both are removed after exactly 3 s (the owner, Oct 17 8:35 AM), or at once if you die,
-- leave the round, respawn, or the round ends / resets (Intermission / Winner / ResetToLobby). Nothing is sent to the
-- server and nothing in the place is changed: the two instances are made here and destroyed here.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local SHOW_FOR = 3      -- seconds, the owner's word
local MAX_DIST = 40     -- studs (sideways) from the pillar's top centre; a pillar top is ~39 x 39
local MARK_NAME, TAG_NAME = "SOPOwnPillarMarker", "SOPOwnPillarYou"

local ev = RS:WaitForChild("RoundUIEvent", 30)
if not ev then return end

local current = nil
local token = 0

local function clear()
	token += 1
	local c = current
	current = nil
	if c then
		for _, o in { c.hl, c.tag } do
			if o then pcall(function() o:Destroy() end) end
		end
	end
end

local function coverOf(model)
	local cover = model:FindFirstChild("PlatformCover")
	if cover and cover:IsA("BasePart") then return cover end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then return d end
	end
	return nil
end

local function ownPillar()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return nil end
	local p = root.Position
	local best, bestCover, bestD = nil, nil, nil
	for _, m in arena:GetChildren() do
		if m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then
			local cover = coverOf(m)
			if cover then
				local cp = cover.Position
				local dx, dz = cp.X - p.X, cp.Z - p.Z
				local d = math.sqrt(dx * dx + dz * dz)
				if p.Y >= cp.Y - 2 and d <= MAX_DIST and (bestD == nil or d < bestD) then
					best, bestCover, bestD = m, cover, d
				end
			end
		end
	end
	return best, bestCover
end

local function makeTag(cover)
	local bb = Instance.new("BillboardGui")
	bb.Name = TAG_NAME
	bb.Adornee = cover
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.Size = UDim2.fromOffset(84, 58)
	bb.StudsOffsetWorldSpace = Vector3.new(0, cover.Size.Y / 2 + 12, 0)
	bb.MaxDistance = 2000
	-- little pointer under the box (a turned square, drawn first so the box covers its top half)
	local tip = Instance.new("Frame")
	tip.Name = "Tip"
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	tip.Position = UDim2.new(0.5, 0, 0, 40)
	tip.Size = UDim2.fromOffset(14, 14)
	tip.Rotation = 45
	tip.BackgroundColor3 = Color3.new(1, 1, 1)
	tip.BorderSizePixel = 0
	local ts = Instance.new("UIStroke")
	ts.Color = Color3.fromRGB(17, 17, 21)
	ts.Thickness = 3
	ts.Parent = tip
	tip.Parent = bb
	local box = Instance.new("TextLabel")
	box.Name = "Box"
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, 2)
	box.Size = UDim2.fromOffset(78, 38)
	box.BackgroundColor3 = Color3.new(1, 1, 1)
	box.BorderSizePixel = 0
	box.Font = Enum.Font.FredokaOne
	box.Text = "YOU"
	box.TextSize = 26
	box.TextColor3 = Color3.fromRGB(17, 17, 21)
	box.ZIndex = 2
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = box
	local bs = Instance.new("UIStroke")
	bs.Color = Color3.fromRGB(17, 17, 21)
	bs.Thickness = 3
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bs.Parent = box
	box.Parent = bb
	return bb
end

local function show()
	clear()
	if player:GetAttribute("InRound") ~= true then return end
	local model, cover = ownPillar()
	if not model or not cover then return end
	token += 1
	local my = token
	local hl = Instance.new("Highlight")
	hl.Name = MARK_NAME
	hl.Adornee = model
	hl.FillTransparency = 1 -- outline only: the pillar keeps its own colour
	hl.FillColor = Color3.new(1, 1, 1)
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
	local gui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5)
	local tag = makeTag(cover)
	tag.Parent = gui
	current = { hl = hl, tag = tag }
	task.delay(SHOW_FOR, function()
		if token == my then clear() end
	end)
end

ev.OnClientEvent:Connect(function(kind)
	if kind == "RoundStart" then
		show()
	elseif kind == "Intermission" or kind == "Winner" or kind == "ResetToLobby" then
		clear()
	end
end)

player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") ~= true then clear() end
end)

local function hookCharacter(char)
	if not char then return end
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then hum.Died:Connect(clear) end
end
if player.Character then task.spawn(hookCharacter, player.Character) end
player.CharacterAdded:Connect(function(char)
	clear()
	hookCharacter(char)
end)
player.CharacterRemoving:Connect(clear)
