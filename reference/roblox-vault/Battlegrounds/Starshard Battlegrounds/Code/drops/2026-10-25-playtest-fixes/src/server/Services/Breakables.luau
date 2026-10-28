--!strict
-- Breakable map pieces (JJS / TSB parity, after Lead Dev's playtest 2026-10-25: JJS's map is "almost all ... destructible
-- parts"; TSB smashes walls and props). Parts tagged "Breakable" (CityArena tags shop glass, lamps, hydrants, the
-- newsstand, rails, rooftop AC and tanks, car glass) break when:
--   * a knocked or ragdolled fighter flies through them (Heartbeat, speed >= Breakables.FlightSpeed),
--   * a hit launches someone hard next to them, or pins someone against them (CombatService),
--   * a projectile bursts on them (Projectiles splash).
-- Breaking only hides the part (no collision / query, lights off) and sets the attributes Broken / BreakFrom; every
-- client throws the chunks itself (client Vfx/BreakFx). After Respawn s the part comes back once no fighter stands
-- in it. Parts sharing a BreakGroup attribute break and return together (a lamp's pole and head).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local FighterState = require(ReplicatedStorage.Shared.Logic.FighterState)
local Registry = require(script.Parent.Parent.Combat.Registry)

local Breakables = {}
Breakables.TAG = "Breakable"

type Entry = {
	part: BasePart,
	collide: boolean,
	query: boolean,
	transparency: number,
	broken: boolean,
	group: string?,
}

local entries: { [BasePart]: Entry } = {}
local groups: { [string]: { Entry } } = {}

local function distanceTo(part: BasePart, point: Vector3): number
	local p = part.CFrame:PointToObjectSpace(point)
	local half = part.Size / 2
	return Vector3.new(
		math.max(math.abs(p.X) - half.X, 0),
		math.max(math.abs(p.Y) - half.Y, 0),
		math.max(math.abs(p.Z) - half.Z, 0)
	).Magnitude
end

local function setLights(part: BasePart, on: boolean)
	for _, item in part:GetDescendants() do
		if item:IsA("Light") then
			item.Enabled = on
		end
	end
end

local function register(instance: Instance)
	if not instance:IsA("BasePart") or entries[instance] then
		return
	end
	local group = instance:GetAttribute("BreakGroup")
	local entry: Entry = {
		part = instance,
		collide = instance.CanCollide,
		query = instance.CanQuery,
		transparency = instance.Transparency,
		broken = false,
		group = if typeof(group) == "string" then group else nil,
	}
	entries[instance] = entry
	if entry.group then
		local list = groups[entry.group] or {}
		table.insert(list, entry)
		groups[entry.group] = list
	end
end

local function members(entry: Entry): { Entry }
	return if entry.group then groups[entry.group] else { entry }
end

local restore: (entry: Entry) -> ()

local function smash(entry: Entry, from: Vector3)
	for _, member in members(entry) do
		if not member.broken then
			member.broken = true
			local part = member.part
			part:SetAttribute("BreakFrom", from)
			part:SetAttribute("Broken", true)
			part.Transparency = 1
			part.CanCollide = false
			part.CanQuery = false
			setLights(part, false)
		end
	end
	task.delay(Config.Breakables.Respawn, restore, entry)
end

restore = function(entry: Entry)
	for _, member in members(entry) do
		for _, fighter in Registry.all() do
			if fighter.root.Parent and distanceTo(member.part, fighter.root.Position) < Config.Breakables.RespawnClear then
				task.delay(2, restore, entry) -- someone is standing in it: try again shortly
				return
			end
		end
	end
	for _, member in members(entry) do
		local part = member.part
		member.broken = false
		part.Transparency = member.transparency
		part.CanCollide = member.collide
		part.CanQuery = member.query
		setLights(part, true)
		part:SetAttribute("Broken", false)
	end
end

-- Breaks every intact breakable within `radius` studs of `point` (at most MaxPerImpact groups).
function Breakables.impact(point: Vector3, radius: number)
	if not Config.Breakables.Enabled then
		return
	end
	local left = Config.Breakables.MaxPerImpact
	for _, entry in entries do
		if not entry.broken and entry.part.Parent and distanceTo(entry.part, point) <= radius then
			smash(entry, point)
			left -= 1
			if left <= 0 then
				return
			end
		end
	end
end

function Breakables.start()
	for _, instance in CollectionService:GetTagged(Breakables.TAG) do
		register(instance)
	end
	CollectionService:GetInstanceAddedSignal(Breakables.TAG):Connect(register)
	CollectionService:GetInstanceRemovedSignal(Breakables.TAG):Connect(function(instance)
		if instance:IsA("BasePart") then
			entries[instance] = nil
		end
	end)
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		if accumulator < Config.Breakables.FlightCheck then
			return
		end
		accumulator = 0
		local t = os.clock()
		for _, fighter in Registry.all() do
			local phase = FighterState.phase(fighter.state, t)
			if (phase == "Ragdolled" or phase == "Stunned") and fighter.root.Parent then
				if fighter.root.AssemblyLinearVelocity.Magnitude >= Config.Breakables.FlightSpeed then
					Breakables.impact(fighter.root.Position, Config.Breakables.FlightRadius)
				end
			end
		end
	end)
end

return Breakables
