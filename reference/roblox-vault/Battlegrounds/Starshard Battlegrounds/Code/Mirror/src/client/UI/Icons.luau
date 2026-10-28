--!strict
-- graphics-r1 (TSB/JJS UI Study 4.4 / 4.5): our own flat icons, drawn from Frames only (no images, no uploads, no
-- asset ids). Each draw fills `parent` with a centred square box (scale `size` of the parent's short side via
-- UIAspectRatioConstraint) and returns that box so callers can tint or hide it.
--   person      Heroes chip       a head dot over shoulders
--   bag         Shop chip         a rounded bag with a ring handle
--   gear        Settings chip     a ring with eight teeth
--   starburst   M1 (HIT)          four crossed bars and a hub
--   hexShield   Block             a filled hexagon (three rotated bars) with an inner dark hexagon
--   chevrons    Dash              two right-pointing chevrons
--   brokenRing  Break Free        a ring with a gap (a UIGradient step on the ring's stroke)
local Icons = {}

local function box(parent: Instance, size: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = "Icon"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(size, size)
	frame.Active = false
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = frame
	frame.Parent = parent
	return frame
end

-- A filled piece in box-relative scale (centre x, centre y, width, height), optional rotation and corner.
local function piece(
	parent: Instance,
	color: Color3,
	cx: number,
	cy: number,
	w: number,
	h: number,
	rotation: number?,
	corner: UDim?
): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 0
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(cx, cy)
	frame.Size = UDim2.fromScale(w, h)
	frame.Rotation = rotation or 0
	frame.Active = false
	if corner then
		local c = Instance.new("UICorner")
		c.CornerRadius = corner
		c.Parent = frame
	end
	frame.Parent = parent
	return frame
end

local ROUND = UDim.new(0.5, 0)

-- A hollow ring: a clear circle with a stroke `thickness` px.
local function ring(parent: Instance, color: Color3, cx: number, cy: number, d: number, thickness: number): UIStroke
	local frame = piece(parent, color, cx, cy, d, d, 0, ROUND)
	frame.BackgroundTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	return stroke
end

function Icons.person(parent: Instance, color: Color3, size: number?): Frame
	local b = box(parent, size or 0.56)
	piece(b, color, 0.5, 0.3, 0.38, 0.38, 0, ROUND)
	piece(b, color, 0.5, 0.82, 0.74, 0.36, 0, UDim.new(0.45, 0))
	return b
end

function Icons.bag(parent: Instance, color: Color3, size: number?): Frame
	local b = box(parent, size or 0.56)
	ring(b, color, 0.5, 0.26, 0.36, 2.5)
	piece(b, color, 0.5, 0.66, 0.78, 0.6, 0, UDim.new(0.18, 0))
	return b
end

function Icons.gear(parent: Instance, color: Color3, size: number?, hole: Color3?): Frame
	local b = box(parent, size or 0.58)
	for i = 0, 3 do
		piece(b, color, 0.5, 0.5, 1, 0.2, i * 45, UDim.new(0.3, 0))
	end
	piece(b, color, 0.5, 0.5, 0.74, 0.74, 0, ROUND)
	if hole then
		piece(b, hole, 0.5, 0.5, 0.3, 0.3, 0, ROUND)
	end
	return b
end

function Icons.starburst(parent: Instance, color: Color3, size: number?): Frame
	local b = box(parent, size or 0.56)
	for i = 0, 3 do
		local long = i % 2 == 0
		piece(b, color, 0.5, 0.5, if long then 1 else 0.76, 0.14, i * 45, UDim.new(0.5, 0))
	end
	piece(b, color, 0.5, 0.5, 0.36, 0.36, 0, ROUND)
	return b
end

-- Three bars of length w and height w * tan(30) rotated 0 / 60 / 120 make a regular hexagon (flat top / bottom
-- after a 90 degree turn: a shield-like point up).
local function hexagon(parent: Instance, color: Color3, d: number)
	local h = d * 0.5774
	for i = 0, 2 do
		piece(parent, color, 0.5, 0.5, h, d, i * 60 + 90)
	end
end

function Icons.hexShield(parent: Instance, color: Color3, size: number?, inner: Color3?): Frame
	local b = box(parent, size or 0.56)
	hexagon(b, color, 1)
	if inner then
		local core = box(b, 0.52)
		hexagon(core, inner, 1)
	end
	return b
end

function Icons.chevrons(parent: Instance, color: Color3, size: number?): Frame
	local b = box(parent, size or 0.56)
	for _, cx in { 0.34, 0.7 } do
		piece(b, color, cx, 0.34, 0.46, 0.15, 45, UDim.new(0.5, 0))
		piece(b, color, cx, 0.66, 0.46, 0.15, -45, UDim.new(0.5, 0))
	end
	return b
end

local GAP = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.62, 0),
	NumberSequenceKeypoint.new(0.63, 1),
	NumberSequenceKeypoint.new(0.8, 1),
	NumberSequenceKeypoint.new(0.81, 0),
	NumberSequenceKeypoint.new(1, 0),
})

function Icons.brokenRing(parent: Instance, color: Color3, size: number?): Frame
	local b = box(parent, size or 0.56)
	local stroke = ring(b, color, 0.5, 0.5, 0.84, 4)
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = GAP
	gradient.Rotation = -40
	gradient.Parent = stroke
	-- Two short shards flying off the gap.
	piece(b, color, 0.86, 0.12, 0.16, 0.1, -40, UDim.new(0.5, 0))
	piece(b, color, 1.02, 0.3, 0.12, 0.08, -10, UDim.new(0.5, 0))
	return b
end

return Icons
