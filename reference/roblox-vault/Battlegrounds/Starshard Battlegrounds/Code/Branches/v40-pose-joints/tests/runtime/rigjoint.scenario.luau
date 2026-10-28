-- S-v40 · Avatar Joint Upgrade (R451 Studio run6: 0 Motor6D, 15 AnimationConstraint, 14 BallSocketConstraint on
-- every spawned R15 rig): the hand-built poses wrote nothing because every joint lookup required a Motor6D. Runs
-- the REAL client Vfx/Stance on a classic Motor6D rig and an upgraded AnimationConstraint rig side by side: the
-- upgraded rig gets the same stance on the same joints, and the classic rig is unchanged.
local roblox = require("@lune/roblox")

local CFrame = roblox.CFrame
local cases = {}

local function angleBetween(p: any, q: any): number
	local _, angle = (p:Inverse() * q):ToAxisAngle()
	local deg = math.deg(math.abs(angle)) % 360
	return if deg > 180 then 360 - deg else deg
end

local function dummy(world: any, joints: string?, x: number, folder: any): any
	local rig = world.makeRig(joints)
	rig.Name = `Dummy{joints or "Motor6D"}`
	rig:SetAttribute("HeroId", "Shield")
	rig:PivotTo(CFrame.new(x, 3, 0))
	rig.Parent = folder
	return rig
end

local function socketJoint(rig: any, name: string): any
	for _, item in rig:GetDescendants() do
		if item.Name == name and item:IsA("AnimationConstraint") then
			return item
		end
	end
	return nil
end

-- Both rigs side by side under workspace.Dummies, `frames` of Vfx/Stance (apply then settle, CombatFx's order);
-- returns how many of `names` the classic rig moved, after asserting the upgraded rig matches it on every one.
local function sideBySide(world: any, guarding: boolean, names: { [string]: any }, frames: number): number
	local Stance = world.require("StarterPlayer.StarterPlayerScripts.Client.Vfx.Stance")
	local folder = world.globals.Instance.new("Folder")
	folder.Name = "Dummies"
	folder.Parent = world.workspace
	local classic = dummy(world, nil, 0, folder)
	local upgraded = dummy(world, "AnimationConstraint", 8, folder)
	if guarding then
		classic:SetAttribute("Guarding", true)
		upgraded:SetAttribute("Guarding", true)
	end
	local function never()
		return false
	end
	local t = 0
	for _ = 1, frames do
		t += 1 / 60
		Stance.apply(t, 1 / 60, never)
		Stance.settle()
	end
	local driven = 0
	for name in names do
		local a = classic:FindFirstChild(name, true)
		local b = upgraded:FindFirstChild(name, true)
		assert(a and a:IsA("Motor6D"), `classic rig has Motor6D {name}`)
		assert(b and b:IsA("BallSocketConstraint"), `upgraded rig: the name lookup sees the socket first ({name})`)
		local joint = socketJoint(upgraded, name)
		assert(joint, `upgraded rig has AnimationConstraint {name}`)
		local diff = angleBetween(a.Transform, joint.Transform)
		assert(diff < 0.01, `{name}: upgraded {diff} deg off the classic rig`)
		if angleBetween(a.Transform, CFrame.new()) > 0.5 then
			driven += 1
		end
	end
	return driven
end

cases["v40: Vfx/Stance drives an AnimationConstraint rig exactly like a Motor6D rig (idle stance)"] = function(world)
	local StanceLogic = world.require("ReplicatedStorage.Shared.Logic.StanceLogic")
	local driven = sideBySide(world, false, StanceLogic.joints(StanceLogic.forHero("Shield")), 90)
	assert(driven >= 3, `the stance moves joints on both rigs ({driven} driven)`)
end

cases["v40: the Guard pose lands on an AnimationConstraint rig exactly like a Motor6D rig"] = function(world)
	local StanceLogic = world.require("ReplicatedStorage.Shared.Logic.StanceLogic")
	local driven = sideBySide(world, true, StanceLogic.GUARD, 60)
	local count = 0
	for _ in StanceLogic.GUARD do
		count += 1
	end
	assert(driven == count, `every guard joint is posed on both rigs ({driven} of {count})`)
end

return cases
