--!strict
-- Dresses a plain R15 (or R6) rig as a hero: palette body colors plus welded gear parts from the hero data.
-- Used by the server on characters and dummies, and by the client on character-select ViewportFrame previews.
-- Everything is built from parts, so no uploaded meshes, decals or account assets are needed.
local Config = require("../Config")
local Types = require("../Data/Types")

local HeroLook = {}

local R6_NAMES: { [string]: string } = {
	UpperTorso = "Torso",
	LowerTorso = "Torso",
	LeftUpperArm = "Left Arm",
	LeftLowerArm = "Left Arm",
	LeftHand = "Left Arm",
	RightUpperArm = "Right Arm",
	RightLowerArm = "Right Arm",
	RightHand = "Right Arm",
	LeftUpperLeg = "Left Leg",
	LeftLowerLeg = "Left Leg",
	LeftFoot = "Left Leg",
	RightUpperLeg = "Right Leg",
	RightLowerLeg = "Right Leg",
	RightFoot = "Right Leg",
}

local SLOT_BY_PART: { [string]: "skin" | "primary" | "secondary" } = {
	Head = "skin",
	LeftHand = "skin",
	RightHand = "skin",
	UpperTorso = "primary",
	Torso = "primary",
	LeftUpperArm = "primary",
	RightUpperArm = "primary",
	LeftLowerArm = "primary",
	RightLowerArm = "primary",
	["Left Arm"] = "primary",
	["Right Arm"] = "primary",
	LowerTorso = "secondary",
	LeftUpperLeg = "secondary",
	RightUpperLeg = "secondary",
	LeftLowerLeg = "secondary",
	RightLowerLeg = "secondary",
	LeftFoot = "secondary",
	RightFoot = "secondary",
	["Left Leg"] = "secondary",
	["Right Leg"] = "secondary",
}

function HeroLook.color(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1] or 255, rgb[2] or 255, rgb[3] or 255)
end

function HeroLook.paletteColor(hero: Types.Hero, key: string): Color3
	local palette = hero.palette :: any
	local rgb = palette[key]
	return if rgb then HeroLook.color(rgb) else Color3.new(1, 1, 1)
end

local function findPart(model: Model, name: string): BasePart?
	local part = model:FindFirstChild(name)
	if not part then
		local fallback = R6_NAMES[name]
		part = if fallback then model:FindFirstChild(fallback) else nil
	end
	return if part and part:IsA("BasePart") then part else nil
end

-- graphics-r1 materials pass: the built-in material name for a body slot or a gear palette slot (Config.Materials).
function HeroLook.bodyMaterial(slot: string): string
	return (Config.Materials.Body :: any)[slot] or "SmoothPlastic"
end

function HeroLook.gearMaterial(gear: Types.Gear, neonAllowed: boolean): string
	if gear.neon and neonAllowed then
		return "Neon"
	end
	return (Config.Materials.Gear :: any)[gear.color] or "SmoothPlastic"
end

-- Neon budget (Claude R276; R287 MUST FIX): which gear indices may glow. Only thin lines (smallest side <= NeonThin)
-- qualify, the thinnest first, and at most floor(NeonShare x (bodyParts + made gear)) of them, counted on the REAL
-- rig: `bodyParts` is the rig's visible body parts (R15 15, R6 6; the invisible root is not counted) and `made` the
-- gear indices whose anchor exists on that rig. There is no "at least 1" floor any more: a rig under 10 parts gets
-- no Neon. Defaults (Config BodyParts, every gear made) are only the planning view.
function HeroLook.neonCap(bodyParts: number, madeCount: number): number
	return math.floor(Config.Materials.NeonShare * (bodyParts + madeCount) + 1e-9)
end

function HeroLook.neonPlan(hero: Types.Hero, bodyParts: number?, made: { [number]: boolean }?): { [number]: boolean }
	local budget = Config.Materials
	local thin = {}
	local madeCount = 0
	for index, gear in hero.gear do
		if made == nil or made[index] then
			madeCount += 1
			local side = math.min(gear.size[1], gear.size[2], gear.size[3])
			if gear.neon and side <= budget.NeonThin then
				table.insert(thin, { index = index, volume = gear.size[1] * gear.size[2] * gear.size[3] })
			end
		end
	end
	table.sort(thin, function(a, b)
		if a.volume == b.volume then
			return a.index < b.index
		end
		return a.volume < b.volume
	end)
	local cap = HeroLook.neonCap(bodyParts or budget.BodyParts, madeCount)
	local plan = {}
	for rank, entry in thin do
		if rank > cap then
			break
		end
		plan[entry.index] = true
	end
	return plan
end

-- The visible body parts of a rig (direct BasePart children, not the root, not fully transparent).
function HeroLook.bodyPartCount(model: Model): number
	local count = 0
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child.Name ~= "HumanoidRootPart" and child.Transparency < 1 then
			count += 1
		end
	end
	return count
end

local function makeGearPart(gear: Types.Gear, hero: Types.Hero, neonAllowed: boolean): BasePart
	local part: BasePart
	if gear.shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local basic = Instance.new("Part")
		basic.Shape = if gear.shape == "Ball"
			then Enum.PartType.Ball
			elseif gear.shape == "Cylinder" then Enum.PartType.Cylinder
			else Enum.PartType.Block
		part = basic
	end
	part.Name = "Gear"
	part.Size = Vector3.new(gear.size[1], gear.size[2], gear.size[3])
	part.Color = HeroLook.paletteColor(hero, gear.color)
	part.Material = (Enum.Material :: any)[HeroLook.gearMaterial(gear, neonAllowed)] :: Enum.Material
	part.Transparency = gear.transparency or 0
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

-- Applies the look. Safe to call again (old gear is replaced). Returns the gear folder.
function HeroLook.apply(model: Model, hero: Types.Hero): Folder
	local old = model:FindFirstChild("HeroGear")
	if old then
		old:Destroy()
	end
	for _, child in model:GetChildren() do
		-- Strip avatar clothing/accessories so every hero reads the same for everyone.
		if
			child:IsA("Accessory")
			or child:IsA("Shirt")
			or child:IsA("Pants")
			or child:IsA("ShirtGraphic")
			or child:IsA("BodyColors")
		then
			child:Destroy()
		end
		local slot = SLOT_BY_PART[child.Name]
		if slot and child:IsA("BasePart") then
			child.Color = HeroLook.paletteColor(hero, slot)
			child.Material = (Enum.Material :: any)[HeroLook.bodyMaterial(slot)] :: Enum.Material
		end
	end

	local folder = Instance.new("Folder")
	folder.Name = "HeroGear"
	local anchors: { [number]: BasePart } = {}
	local made: { [number]: boolean } = {}
	for gearIndex, gear in hero.gear do
		local anchor = findPart(model, gear.attach)
		if anchor then
			anchors[gearIndex] = anchor
			made[gearIndex] = true
		end
	end
	local neon = HeroLook.neonPlan(hero, HeroLook.bodyPartCount(model), made)
	for gearIndex, gear in hero.gear do
		local anchor = anchors[gearIndex]
		if anchor then
			local part = makeGearPart(gear, hero, neon[gearIndex] == true)
			local rotation = gear.rotation or { 0, 0, 0 }
			part.CFrame = anchor.CFrame
				* CFrame.new(gear.offset[1], gear.offset[2], gear.offset[3])
				* CFrame.Angles(math.rad(rotation[1]), math.rad(rotation[2]), math.rad(rotation[3]))
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = anchor
			weld.Part1 = part
			weld.Parent = part
			part.Parent = folder
		end
	end
	folder.Parent = model
	model:SetAttribute("HeroId", hero.id)
	return folder
end

return HeroLook
