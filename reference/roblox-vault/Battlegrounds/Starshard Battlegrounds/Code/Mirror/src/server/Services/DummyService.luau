--!strict
-- Training Grove dummies, one per Map.dummyPads entry: Standing (does nothing), Blocking (always guards),
-- Parry (taps block on a rhythm so players can practice timing around parries) and Moving (strafes).
-- They are real fighters (same rules as players), give no rewards, heal up when left alone and
-- reappear on their pad after a KO poof.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CombatService = require(script.Parent.CombatService)
local Config = require(ReplicatedStorage.Shared.Config)
local Fighter = require(script.Parent.Parent.Combat.Fighter)
local FighterState = require(ReplicatedStorage.Shared.Logic.FighterState)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local Map = require(ReplicatedStorage.Shared.Data.Map)
local Registry = require(script.Parent.Parent.Combat.Registry)
local WorldService = require(script.Parent.WorldService)

type Fighter = Fighter.Fighter

local DummyService = {}

local HEAL_AFTER = 4 -- seconds without being hit before a dummy resets to full health
local dummies: { [number]: Fighter } = {}

local function folder(): Folder
	local existing = workspace:FindFirstChild("Dummies")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "Dummies"
	created.Parent = workspace
	return created
end

local function makeRig(): Model?
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	return if ok then rig else nil
end

local function spawnDummy(index: number)
	local pad = Map.dummyPads[index]
	local rig = makeRig()
	if not pad or not rig then
		return
	end
	local hero = HeroRegistry.order[(index - 1) % #HeroRegistry.order + 1]
	rig.Name = pad.label
	HeroLook.apply(rig, hero)
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	local root = rig:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root and root:IsA("BasePart")) then
		rig:Destroy()
		return
	end
	humanoid.DisplayName = pad.label
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject
	humanoid.HealthDisplayDistance = 60
	humanoid.NameDisplayDistance = 60
	local y = WorldService.groundHeightAt(pad.x, pad.z) + 3.2
	-- Face the Grove entrance (north, toward the plaza).
	rig:PivotTo(CFrame.lookAt(Vector3.new(pad.x, y, pad.z), Vector3.new(pad.x, y, pad.z - 10)))
	rig.Parent = folder()
	root:SetNetworkOwner(nil)
	local fighter = Fighter.new(rig, humanoid, root, hero, os.clock())
	fighter.dummy = pad.mode
	fighter.state.protectedUntil = 0
	CombatService.register(fighter)
	dummies[index] = fighter
end

local function think(index: number, fighter: Fighter, t: number)
	local s = fighter.state
	if s.ko then
		return
	end
	-- Heal when left alone so every combo test starts fresh.
	if t - s.stun.comboStart > HEAL_AFTER and t > s.stunUntil + HEAL_AFTER and s.hp < Config.Fighter.MaxHealth then
		s.hp = Config.Fighter.MaxHealth
		s.guard = Config.Block.GuardMax
	end
	local mode = fighter.dummy
	local phase = FighterState.phase(s, t)
	if mode == "Blocking" then
		if phase == "Free" then
			CombatService.setBlock(fighter, true)
		end
	elseif mode == "Parry" then
		-- Holds block 0.4 s every 1.6 s: a fresh block each time, so its early window is a real parry.
		local cycle = (t + index * 0.37) % 1.6
		if cycle < 0.4 and phase == "Free" then
			CombatService.setBlock(fighter, true)
		elseif cycle >= 0.4 and s.blocking then
			CombatService.setBlock(fighter, false)
		end
	elseif mode == "Moving" then
		local pad = Map.dummyPads[index]
		if phase == "Free" and pad then
			local direction = if math.floor(t / 1.5) % 2 == 0 then 1 else -1
			local target = Vector3.new(pad.x + direction * 8, fighter.root.Position.Y, pad.z)
			local offset = target - fighter.root.Position
			fighter.humanoid:Move(if offset.Magnitude > 1 then offset.Unit else Vector3.zero, false)
		end
	end
end

function DummyService.start()
	for index in Map.dummyPads do
		task.spawn(spawnDummy, index)
	end
	CombatService.knockedOut:Connect(function(fighter: Fighter)
		if not fighter.dummy then
			return
		end
		for index, dummy in dummies do
			if dummy == fighter then
				dummies[index] = nil
				fighter.model:Destroy()
				task.delay(2, spawnDummy, index)
			end
		end
	end)
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		if accumulator < 0.1 then
			return
		end
		accumulator = 0
		local t = os.clock()
		for index, fighter in dummies do
			if Registry.fromModel(fighter.model) == fighter then
				think(index, fighter, t)
			end
		end
	end)
end

return DummyService
