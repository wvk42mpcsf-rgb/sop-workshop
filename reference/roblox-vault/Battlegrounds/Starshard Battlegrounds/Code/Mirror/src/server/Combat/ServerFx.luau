--!strict
-- Small server-side visuals that everyone must see in the same place (cages, bubbles, domes). They are
-- non-colliding, non-queryable parts in workspace.Effects and clean themselves up.
local Debris = game:GetService("Debris")

local ServerFx = {}

local function folder(): Folder
	local existing = workspace:FindFirstChild("Effects")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "Effects"
	created.Parent = workspace
	return created
end

local function shell(shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material, alpha: number): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = material
	part.Transparency = alpha
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	return part
end

-- A bubble that follows a character (welded to the root).
function ServerFx.attachedBubble(root: BasePart, diameter: number, color: Color3, duration: number, name: string)
	local old = root:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local bubble = shell(Enum.PartType.Ball, Vector3.one * diameter, color, Enum.Material.ForceField, 0.2)
	bubble.Name = name
	bubble.CFrame = root.CFrame
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = bubble
	weld.Parent = bubble
	bubble.Parent = root
	Debris:AddItem(bubble, duration)
end

function ServerFx.removeAttached(root: BasePart, name: string)
	local old = root:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

-- A glass box around a point (Prismshade's Glass Cage).
function ServerFx.cage(position: Vector3, color: Color3, duration: number)
	local model = Instance.new("Model")
	model.Name = "GlassCage"
	local size = 7
	for index = 0, 3 do
		local angle = index * math.pi / 2
		local wall = shell(Enum.PartType.Block, Vector3.new(size, 8, 0.4), color, Enum.Material.Glass, 0.45)
		wall.Anchored = true
		wall.CFrame = CFrame.new(position) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, size / 2)
		wall.Parent = model
		local trim = shell(Enum.PartType.Block, Vector3.new(size, 0.25, 0.5), color, Enum.Material.Neon, 0)
		trim.Anchored = true
		trim.CFrame = wall.CFrame * CFrame.new(0, 4, 0)
		trim.Parent = model
	end
	model.Parent = folder()
	Debris:AddItem(model, duration)
end

-- Orbiting pebbles (Rubblefist's Pebble Shield): parts welded at offsets that spin with the character.
function ServerFx.pebbles(root: BasePart, color: Color3, duration: number)
	ServerFx.removeAttached(root, "PebbleShield")
	local holder = Instance.new("Folder")
	holder.Name = "PebbleShield"
	for index = 1, 6 do
		local angle = index / 6 * math.pi * 2
		local pebble = shell(Enum.PartType.Ball, Vector3.one * 1.1, color, Enum.Material.Slate, 0)
		pebble.CFrame = root.CFrame * CFrame.new(math.cos(angle) * 3.4, (index % 2) * 1.2 - 0.5, math.sin(angle) * 3.4)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = pebble
		weld.Parent = pebble
		pebble.Parent = holder
	end
	holder.Parent = root
	Debris:AddItem(holder, duration)
end

-- A small hover drone that bobs over a tagged fighter (Talonix's drone tag), welded so it follows them.
function ServerFx.drone(root: BasePart, color: Color3, duration: number)
	local old = root:FindFirstChild("TagDrone")
	if old then
		old:Destroy()
	end
	local body =
		shell(Enum.PartType.Block, Vector3.new(0.9, 0.3, 0.9), Color3.fromRGB(40, 46, 60), Enum.Material.Metal, 0)
	body.Name = "TagDrone"
	body.CFrame = root.CFrame * CFrame.new(1.4, 3.6, 0)
	local light = shell(Enum.PartType.Ball, Vector3.one * 0.35, color, Enum.Material.Neon, 0)
	light.CFrame = body.CFrame * CFrame.new(0, -0.25, 0)
	light.Parent = body
	local inner = Instance.new("WeldConstraint")
	inner.Part0 = body
	inner.Part1 = light
	inner.Parent = light
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = body
	weld.Parent = body
	body.Parent = root
	Debris:AddItem(body, duration)
end

-- A hex chip stuck to a fighter (Hexcharge), until detonated or it fizzles.
function ServerFx.stuckChip(root: BasePart, color: Color3, duration: number, key: string): BasePart
	local chip = shell(Enum.PartType.Cylinder, Vector3.new(0.15, 0.7, 0.7), color, Enum.Material.Neon, 0)
	chip.Name = `HexChip_{key}`
	chip.CFrame = root.CFrame
		* CFrame.new(math.random(-6, 6) / 10, math.random(-5, 8) / 10, -0.6)
		* CFrame.Angles(0, math.rad(90), 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = chip
	weld.Parent = chip
	chip.Parent = root
	Debris:AddItem(chip, duration)
	return chip
end

-- A chip planted on the ground or a wall.
function ServerFx.plantedChip(position: Vector3, color: Color3, duration: number): BasePart
	local chip = shell(Enum.PartType.Cylinder, Vector3.new(0.15, 0.9, 0.9), color, Enum.Material.Neon, 0)
	chip.Name = "HexChip"
	chip.Anchored = true
	chip.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	chip.Parent = folder()
	Debris:AddItem(chip, duration)
	return chip
end

-- Ferrovane's plate wall: a SOLID anchored barrier (blocks walking and projectiles, which stop at map
-- geometry). One per owner; it lives outside workspace.Effects so map raycasts see it.
local walls: { [string]: BasePart } = {}
function ServerFx.plateWall(ownerKey: string, position: Vector3, facing: Vector3, color: Color3, duration: number)
	local old = walls[ownerKey]
	if old then
		old:Destroy()
	end
	local holder = workspace:FindFirstChild("CombatWalls")
	if not holder then
		local created = Instance.new("Folder")
		created.Name = "CombatWalls"
		created.Parent = workspace
		holder = created
	end
	local wall = Instance.new("Part")
	wall.Name = "PlateWall"
	wall.Size = Vector3.new(10, 7, 0.8)
	wall.Color = color
	wall.Material = Enum.Material.DiamondPlate
	wall.Anchored = true
	wall.CanCollide = true
	wall.CanQuery = true
	wall.CanTouch = false
	wall.CFrame = CFrame.lookAt(position + Vector3.new(0, 3.5, 0), position + Vector3.new(0, 3.5, 0) + facing)
	local trim = shell(
		Enum.PartType.Block,
		Vector3.new(10.2, 0.3, 0.9),
		color:Lerp(Color3.new(1, 1, 1), 0.4),
		Enum.Material.Neon,
		0
	)
	trim.Anchored = true
	trim.CFrame = wall.CFrame * CFrame.new(0, 3.4, 0)
	trim.Parent = wall
	wall.Parent = holder
	walls[ownerKey] = wall
	Debris:AddItem(wall, duration)
end

return ServerFx
