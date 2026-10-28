-- Fake Roblox Instance tree for the runtime harness: names, parents, children, properties with class
-- defaults, attributes, IsA via a class table, signals, Clone/Destroy, and the BasePart CFrame/Position link.
-- Datatypes (Vector3, CFrame, Color3, Enum...) come from Lune's roblox library. Anything not modelled here
-- raises a clear "not stubbed" error so a missing piece is never silently ignored.
local roblox = require("@lune/roblox")

local Capabilities = require("./Capabilities")

local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local Color3 = roblox.Color3
local Enum = roblox.Enum

export type Scheduler = {
	spawn: (fn: any, ...any) -> any,
	report: (message: string) -> (),
}

local M = {}

-- ───────── signals ─────────

local SignalMeta = {}
SignalMeta.__index = SignalMeta

function M.signal(scheduler: Scheduler)
	return setmetatable({ handlers = {}, waiting = {}, scheduler = scheduler }, SignalMeta)
end

function SignalMeta:Connect(fn)
	local connection
	connection = {
		Connected = true,
		Disconnect = function(self)
			self.Connected = false
		end,
	}
	connection.fn = fn
	table.insert(self.handlers, connection)
	return connection
end

function SignalMeta:Once(fn)
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		fn(...)
	end)
	return connection
end

function SignalMeta:Wait()
	local thread = coroutine.running()
	table.insert(self.waiting, thread)
	return coroutine.yield()
end

function SignalMeta:Fire(...)
	for _, connection in table.clone(self.handlers) do
		if connection.Connected then
			self.scheduler.spawn(connection.fn, ...)
		end
	end
	local waiting = self.waiting
	self.waiting = {}
	for _, thread in waiting do
		self.scheduler.spawn(thread, ...)
	end
end

-- ───────── classes ─────────

local SUPER = {
	Instance = nil,
	PVInstance = "Instance",
	BasePart = "PVInstance",
	Part = "FormFactorPart",
	FormFactorPart = "BasePart",
	WedgePart = "FormFactorPart",
	MeshPart = "BasePart",
	TrussPart = "BasePart",
	SpawnLocation = "Part",
	Model = "PVInstance",
	WorldRoot = "Model",
	Workspace = "WorldRoot",
	Folder = "Instance",
	Humanoid = "Instance",
	HumanoidDescription = "Instance",
	Attachment = "Instance",
	JointInstance = "Instance",
	Motor6D = "JointInstance",
	Weld = "JointInstance",
	Constraint = "Instance",
	BallSocketConstraint = "Constraint",
	AnimationConstraint = "Constraint", -- v40: an Avatar Joint Upgrade rig's joint (Transform like Motor6D)
	WeldConstraint = "Instance",
	LuaSourceContainer = "Instance",
	BaseScript = "LuaSourceContainer",
	Script = "BaseScript",
	LocalScript = "Script",
	ModuleScript = "LuaSourceContainer",
	Player = "Instance",
	Accessory = "Instance",
	Shirt = "Instance",
	Pants = "Instance",
	ShirtGraphic = "Instance",
	BodyColors = "Instance",
	ProximityPrompt = "Instance",
	PointLight = "Instance",
	ParticleEmitter = "Instance",
	Highlight = "Instance",
	BillboardGui = "Instance",
	SurfaceGui = "Instance",
	TextLabel = "Instance",
	Sound = "Instance",
	Animator = "Instance",
	RemoteEvent = "Instance",
	BindableFunction = "Instance",
	BindableEvent = "Instance",
	UnreliableRemoteEvent = "Instance",
	DataModel = "Instance",
	ServiceProvider = "Instance",
	Players = "Instance",
	ReplicatedStorage = "Instance",
	ServerScriptService = "Instance",
	ServerStorage = "Instance",
	StarterPlayer = "Instance",
	StarterPlayerScripts = "Instance",
	StarterCharacterScripts = "Instance",
	Lighting = "Instance",
	RunService = "Instance",
	MarketplaceService = "Instance",
	Debris = "Instance",
	ProximityPromptService = "Instance",
	TweenService = "Instance",
	CollectionService = "Instance",
	HttpService = "Instance",
	Teams = "Instance",
	SoundService = "Instance",
	StarterGui = "Instance",
	Terrain = "BasePart",
}

local function isA(className: string, wanted: string): boolean
	if wanted == "Instance" then
		return true
	end
	local current: string? = className
	while current do
		if current == wanted then
			return true
		end
		current = SUPER[current]
	end
	return false
end
M.isA = isA

local function defaults(className: string): { [string]: any }
	local props: { [string]: any } = { Archivable = true }
	if isA(className, "BasePart") then
		props.Size = if className == "Terrain" then Vector3.new(2048, 1, 2048) else Vector3.new(4, 1.2, 2)
		props.CFrame = CFrame.new()
		props.Anchored = false
		props.CanCollide = true
		props.CanQuery = true
		props.CanTouch = true
		props.Transparency = 0
		props.Color = Color3.fromRGB(163, 162, 165)
		props.Material = Enum.Material.Plastic
		props.AssemblyLinearVelocity = Vector3.zero
		props.AssemblyAngularVelocity = Vector3.zero
		props.Massless = false
		props.CastShadow = true
		props.Shape = Enum.PartType.Block
		props.Reflectance = 0
	elseif className == "Humanoid" then
		props.Health = 100
		props.MaxHealth = 100
		props.WalkSpeed = 16
		props.JumpPower = 50
		props.UseJumpPower = false -- Roblox's default for new places is JumpHeight mode (R111)
		props.JumpHeight = 7.2
		props.HipHeight = 2 -- with the 2-stud root, the root stands 3 studs above the floor
		props.FloorMaterial = Enum.Material.Plastic
		props.AutoRotate = true
		props.BreakJointsOnDeath = true
		props.RequiresNeck = true
		props.DisplayName = ""
	elseif className == "Attachment" then
		props.CFrame = CFrame.new()
	elseif className == "Motor6D" or className == "Weld" then
		props.C0 = CFrame.new()
		props.C1 = CFrame.new()
		props.Enabled = true
		props.Transform = CFrame.new()
	elseif className == "BallSocketConstraint" or className == "WeldConstraint" then
		props.Enabled = true
	elseif className == "AnimationConstraint" then
		props.Enabled = true
		props.IsKinematic = true
		props.Transform = CFrame.new()
	elseif className == "Player" then
		props.UserId = 0
		props.DisplayName = "Player"
		props.AccountAge = 30
		props.Ping = 0
	elseif className == "Model" then
		props.WorldPivotOffset = CFrame.new()
	end
	return props
end

local SIGNALS = {
	Changed = true,
	ChildAdded = true,
	ChildRemoved = true,
	DescendantAdded = true,
	DescendantRemoving = true,
	AncestryChanged = true,
	Destroying = true,
	AttributeChanged = true,
	Touched = true,
	TouchEnded = true,
	Died = true,
	StateChanged = true,
	Running = true,
	CharacterAdded = true,
	CharacterRemoving = true,
	CharacterAppearanceLoaded = true,
	PlayerAdded = true,
	PlayerRemoving = true,
	Heartbeat = true,
	Stepped = true,
	PreSimulation = true,
	PostSimulation = true,
	RenderStepped = true,
	OnServerEvent = true,
	OnClientEvent = true,
	PromptGamePassPurchaseFinished = true,
	PromptProductPurchaseFinished = true,
	Triggered = true,
	PromptTriggered = true,
	Event = true,
}

-- ───────── instance core ─────────

local Meta = {}
local methods: { [string]: { [string]: any } } = {}
M.methods = methods

local function method(className: string, name: string, fn)
	methods[className] = methods[className] or {}
	methods[className][name] = fn
end
M.method = method

local function findMethod(className: string, name: string)
	local current: string? = className
	while current do
		local list = methods[current]
		if list and list[name] then
			return list[name]
		end
		current = SUPER[current]
	end
	local base = methods.Instance
	return base and base[name]
end

local scheduler: Scheduler = {
	spawn = function(fn, ...)
		if type(fn) == "thread" then
			coroutine.resume(fn, ...)
		else
			fn(...)
		end
	end,
	report = function(message)
		print(message)
	end,
}

function M.setScheduler(newScheduler: Scheduler)
	scheduler = newScheduler
end

local function raw(self)
	return rawget(self, "__")
end

function M.new(className: string, parent: any?)
	local self = setmetatable({
		__ = {
			ClassName = className,
			Name = className,
			Parent = nil,
			children = {},
			props = defaults(className),
			attributes = {},
			signals = {},
			destroyed = false,
			tags = {},
		},
	}, Meta)
	if parent then
		self.Parent = parent
	end
	return self
end

function M.isInstance(value: any): boolean
	return type(value) == "table" and getmetatable(value) == Meta
end

local function signalOf(self, name: string)
	local data = raw(self)
	local signal = data.signals[name]
	if not signal then
		signal = M.signal(scheduler)
		data.signals[name] = signal
	end
	return signal
end
M.signalOf = signalOf

local function ancestorPart(self)
	local parent = raw(self).Parent
	if parent and isA(raw(parent).ClassName, "BasePart") then
		return parent
	end
	return nil
end

Meta.__index = function(self, key)
	local data = raw(self)
	if key == "ClassName" or key == "Name" or key == "Parent" then
		return data[key]
	end
	local className = data.ClassName
	if key == "Position" and isA(className, "BasePart") then
		return data.props.CFrame.Position
	end
	if key == "Orientation" and isA(className, "BasePart") then
		local rx, ry, rz = data.props.CFrame:ToOrientation()
		return Vector3.new(math.deg(rx), math.deg(ry), math.deg(rz))
	end
	if className == "Attachment" and (key == "WorldPosition" or key == "WorldCFrame") then
		local part = ancestorPart(self)
		local world = if part then raw(part).props.CFrame * data.props.CFrame else data.props.CFrame
		return if key == "WorldPosition" then world.Position else world
	end
	if className == "Attachment" and key == "Position" then
		return data.props.CFrame.Position
	end
	local prop = data.props[key]
	if prop ~= nil then
		return prop
	end
	local fn = findMethod(className, key)
	if fn then
		return fn
	end
	if SIGNALS[key] then
		return signalOf(self, key)
	end
	for _, child in data.children do
		if raw(child).Name == key then
			return child
		end
	end
	return nil
end

-- ───────── write guard (R133) ─────────
-- Studio refuses script writes to some properties (Workspace.FallenPartsDestroyHeight needs PluginOrOpenCloud,
-- Workspace.StreamingEnabled is Studio-only, Humanoid.FloorMaterial is read-only...). The fake used to accept them,
-- so v11 crashed on boot in Studio while every scenario passed. Every script write now goes through this check,
-- driven by the generated harness/Capabilities.luau (from Roblox's API dump). Harness code that fakes engine
-- state (a ping, a floor material) uses M.rawSet / M.trusted instead.
local trustedDepth = 0

local function blockedReason(className: string, key: string): string?
	local current: string? = className
	local seenReal = false
	while current do
		local entry = (Capabilities :: any)[current]
		if entry then
			seenReal = true
			local reason = entry.blocked[key]
			if reason then
				return reason
			end
			current = entry.super
		elseif not seenReal then
			current = SUPER[current] -- a fake-only class: follow the harness chain until a real one
		else
			current = nil
		end
	end
	return nil
end
M.blockedReason = blockedReason

local function guardWrite(className: string, key: string)
	if trustedDepth > 0 then
		return
	end
	local reason = blockedReason(className, key)
	if not reason then
		return
	end
	if reason == "ReadOnly" then
		error(`Unable to assign property {key}. Property is read only ({className})`, 3)
	elseif string.find(reason, "^lacking capability") then
		error(`The current thread cannot write '{key}' ({reason}) on {className}`, 3)
	else
		error(`The current thread cannot write '{key}' (lacking permission: {reason}) on {className}`, 3)
	end
end

-- Runs `fn` as the engine/harness (no write guard), e.g. to fake replicated state.
function M.trusted<T...>(fn: (T...) -> ...any, ...: T...): ...any
	trustedDepth += 1
	local results = table.pack(pcall(fn, ...))
	trustedDepth -= 1
	if not results[1] then
		error(results[2], 2)
	end
	return table.unpack(results, 2, results.n)
end

function M.rawSet(instance: any, key: string, value: any)
	M.trusted(function()
		instance[key] = value
	end)
end

Meta.__newindex = function(self, key, value)
	local data = raw(self)
	if key == "Parent" then
		if data.destroyed then
			error(`The Parent property of {data.Name} is locked (destroyed)`, 2)
		end
		local old = data.Parent
		if old == value then
			return
		end
		if old then
			local list = raw(old).children
			local index = table.find(list, self)
			if index then
				table.remove(list, index)
			end
			signalOf(old, "ChildRemoved"):Fire(self)
		end
		data.Parent = value
		if value then
			table.insert(raw(value).children, self)
			signalOf(value, "ChildAdded"):Fire(self)
		end
		signalOf(self, "AncestryChanged"):Fire(self, value)
		return
	end
	if key == "Name" then
		data.Name = tostring(value)
		return
	end
	if key == "ClassName" then
		error("ClassName is read-only", 2)
	end
	local className = data.ClassName
	if key == "Position" and isA(className, "BasePart") then
		data.props.CFrame = CFrame.new(value) * data.props.CFrame.Rotation
		return
	end
	if className == "Attachment" and key == "WorldPosition" then
		local part = ancestorPart(self)
		local localPoint = if part then raw(part).props.CFrame:PointToObjectSpace(value) else value
		data.props.CFrame = CFrame.new(localPoint) * data.props.CFrame.Rotation
		return
	end
	if className == "Attachment" and key == "Position" then
		data.props.CFrame = CFrame.new(value) * data.props.CFrame.Rotation
		return
	end
	data.props[key] = value
	local changed = data.signals.Changed
	if changed then
		changed:Fire(key)
	end
end

Meta.__tostring = function(self)
	return raw(self).Name
end

-- ───────── Instance methods ─────────

method("Instance", "IsA", function(self, name)
	return isA(raw(self).ClassName, name)
end)
method("Instance", "GetChildren", function(self)
	return table.clone(raw(self).children)
end)
method("Instance", "GetDescendants", function(self)
	local out = {}
	local function walk(node)
		for _, child in raw(node).children do
			table.insert(out, child)
			walk(child)
		end
	end
	walk(self)
	return out
end)
method("Instance", "FindFirstChild", function(self, name, recursive)
	for _, child in raw(self).children do
		if raw(child).Name == name then
			return child
		end
	end
	if recursive then
		for _, child in raw(self).children do
			local found = child:FindFirstChild(name, true)
			if found then
				return found
			end
		end
	end
	return nil
end)
method("Instance", "WaitForChild", function(self, name)
	return self:FindFirstChild(name)
end)
method("Instance", "FindFirstChildOfClass", function(self, className)
	for _, child in raw(self).children do
		if raw(child).ClassName == className then
			return child
		end
	end
	return nil
end)
method("Instance", "FindFirstChildWhichIsA", function(self, className, recursive)
	for _, child in raw(self).children do
		if isA(raw(child).ClassName, className) then
			return child
		end
	end
	if recursive then
		for _, child in raw(self).children do
			local found = child:FindFirstChildWhichIsA(className, true)
			if found then
				return found
			end
		end
	end
	return nil
end)
method("Instance", "FindFirstAncestor", function(self, name)
	local node = raw(self).Parent
	while node do
		if raw(node).Name == name then
			return node
		end
		node = raw(node).Parent
	end
	return nil
end)
method("Instance", "FindFirstAncestorOfClass", function(self, className)
	local node = raw(self).Parent
	while node do
		if raw(node).ClassName == className then
			return node
		end
		node = raw(node).Parent
	end
	return nil
end)
method("Instance", "FindFirstAncestorWhichIsA", function(self, className)
	local node = raw(self).Parent
	while node do
		if isA(raw(node).ClassName, className) then
			return node
		end
		node = raw(node).Parent
	end
	return nil
end)
method("Instance", "IsDescendantOf", function(self, ancestor)
	local node = raw(self).Parent
	while node do
		if node == ancestor then
			return true
		end
		node = raw(node).Parent
	end
	return false
end)
method("Instance", "IsAncestorOf", function(self, descendant)
	return descendant:IsDescendantOf(self)
end)
method("Instance", "GetFullName", function(self)
	local names = {}
	local node = self
	while node and raw(node).ClassName ~= "DataModel" do
		table.insert(names, 1, raw(node).Name)
		node = raw(node).Parent
	end
	return table.concat(names, ".")
end)
method("Instance", "Destroy", function(self)
	local data = raw(self)
	if data.destroyed then
		return
	end
	local destroying = data.signals.Destroying
	if destroying then
		destroying:Fire()
	end
	for _, child in table.clone(data.children) do
		child:Destroy()
	end
	self.Parent = nil
	data.destroyed = true
end)
method("Instance", "ClearAllChildren", function(self)
	for _, child in table.clone(raw(self).children) do
		child:Destroy()
	end
end)
method("Instance", "Clone", function(self)
	local data = raw(self)
	local copy = M.new(data.ClassName)
	local copyData = raw(copy)
	copyData.Name = data.Name
	for key, value in data.props do
		copyData.props[key] = value
	end
	for key, value in data.attributes do
		copyData.attributes[key] = value
	end
	for _, child in data.children do
		child:Clone().Parent = copy
	end
	return copy
end)
method("Instance", "GetAttribute", function(self, name)
	return raw(self).attributes[name]
end)
-- R133: Studio's attribute rules (the fake used to store anything): a name of at most 100 letters, digits and
-- underscores that doesn't start with "RBX", and only the value types Roblox can store.
local ATTRIBUTE_TYPES = {
	["nil"] = true,
	string = true,
	boolean = true,
	number = true,
	UDim = true,
	UDim2 = true,
	BrickColor = true,
	Color3 = true,
	Vector2 = true,
	Vector3 = true,
	CFrame = true,
	NumberSequence = true,
	ColorSequence = true,
	NumberRange = true,
	Rect = true,
	Font = true,
	EnumItem = true,
}
method("Instance", "SetAttribute", function(self, name, value)
	if type(name) ~= "string" or #name > 100 or string.find(name, "[^%w_]") or string.sub(name, 1, 3) == "RBX" then
		error(`Attribute name '{tostring(name)}' is not valid`, 2)
	end
	local kind = if M.isInstance(value) then "Instance" else typeof(value)
	if not ATTRIBUTE_TYPES[kind] then
		error(`{kind} is not a supported attribute type`, 2)
	end
	local data = raw(self)
	data.attributes[name] = value
	local changed = data.signals.AttributeChanged
	if changed then
		changed:Fire(name)
	end
	local specific = data.signals["Attr:" .. name]
	if specific then
		specific:Fire()
	end
end)
method("Instance", "GetAttributes", function(self)
	return table.clone(raw(self).attributes)
end)
method("Instance", "GetAttributeChangedSignal", function(self, name)
	return signalOf(self, "Attr:" .. name)
end)
method("Instance", "GetPropertyChangedSignal", function(self, name)
	return signalOf(self, "Prop:" .. name)
end)
method("Instance", "AddTag", function(self, tag)
	raw(self).tags[tag] = true
end)
method("Instance", "RemoveTag", function(self, tag)
	raw(self).tags[tag] = nil
end)
method("Instance", "HasTag", function(self, tag)
	return raw(self).tags[tag] == true
end)

-- ───────── parts and models ─────────

method("BasePart", "SetNetworkOwner", function() end)
method("BasePart", "SetNetworkOwnershipAuto", function() end)
method("BasePart", "GetMass", function(self)
	local size = self.Size
	return size.X * size.Y * size.Z * 0.7
end)
method("BasePart", "ApplyImpulse", function() end)
method("BasePart", "GetPivot", function(self)
	return self.CFrame
end)
method("BasePart", "PivotTo", function(self, cframe)
	self.CFrame = cframe
end)

local function modelPivot(self)
	local primary = raw(self).props.PrimaryPart
	if primary then
		return primary.CFrame
	end
	for _, item in self:GetDescendants() do
		if item:IsA("BasePart") then
			return item.CFrame
		end
	end
	return CFrame.new()
end

method("Model", "GetPivot", modelPivot)
method("Model", "PivotTo", function(self, cframe)
	local pivot = modelPivot(self)
	local offset = cframe * pivot:Inverse()
	for _, item in self:GetDescendants() do
		if item:IsA("BasePart") then
			raw(item).props.CFrame = offset * raw(item).props.CFrame
		end
	end
end)
method("Model", "GetBoundingBox", function(self)
	return modelPivot(self), Vector3.new(4, 5, 2)
end)
method("Model", "GetExtentsSize", function()
	return Vector3.new(4, 5, 2)
end)
method("Model", "SetPrimaryPartCFrame", function(self, cframe)
	self:PivotTo(cframe)
end)

-- ───────── humanoid ─────────

method("Humanoid", "ChangeState", function(self, state)
	raw(self).props.State = state
end)
method("Humanoid", "GetState", function(self)
	return raw(self).props.State or Enum.HumanoidStateType.Running
end)
method("Humanoid", "SetStateEnabled", function() end)
method("Humanoid", "Move", function(self, direction)
	raw(self).props.MoveDirection = direction
end)
method("Humanoid", "MoveTo", function() end)
method("Humanoid", "TakeDamage", function(self, amount)
	self.Health = math.max(0, self.Health - amount)
end)
method("Humanoid", "ApplyDescription", function() end)
method("Humanoid", "GetAppliedDescription", function()
	return M.new("HumanoidDescription")
end)

-- Health hitting 0 fires Died once (like Roblox).
local baseNewIndex = Meta.__newindex
Meta.__newindex = function(self, key, value)
	local data = raw(self)
	if key ~= "Parent" and key ~= "Name" then
		guardWrite(data.ClassName, key) -- level 3 = the script line doing the write
	end
	if data.ClassName == "Humanoid" and key == "Health" then
		local before = data.props.Health
		baseNewIndex(self, key, math.clamp(value, 0, data.props.MaxHealth))
		if before > 0 and data.props.Health <= 0 then
			signalOf(self, "Died"):Fire()
		end
		return
	end
	baseNewIndex(self, key, value)
	local specific = data.signals["Prop:" .. key]
	if specific then
		specific:Fire()
	end
end

-- ───────── misc ─────────

method("Player", "GetNetworkPing", function(self)
	return raw(self).props.Ping
end)
method("Player", "Kick", function(self, message)
	raw(self).props.Kicked = message or ""
end)
method("Player", "IsInGroup", function()
	return false
end)
method("Player", "GetRankInGroup", function()
	return 0
end)
method("RemoteEvent", "FireClient", function() end)
method("BindableFunction", "Invoke", function(self, ...)
	local callback = raw(self).props.OnInvoke
	assert(type(callback) == "function", "BindableFunction.OnInvoke is not set")
	return callback(...)
end)
method("RemoteEvent", "FireAllClients", function() end)

return M
