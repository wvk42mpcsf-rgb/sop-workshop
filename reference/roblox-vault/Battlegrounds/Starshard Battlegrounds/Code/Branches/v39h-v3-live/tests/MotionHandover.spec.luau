-- Author: Lead Dev's Codex. Actual Motion controller, deterministic service doubles.
-- Run in the patched disposable repository with the existing tests/run.luau. UNRUN here.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Config = require("../src/shared/Config")
local Dash = require("../src/shared/Logic/Dash")
local DashCap = require("../src/shared/Logic/DashCap")
local MovementFeel = require("../src/shared/Logic/MovementFeel")
local V = roblox.Vector3
local cases = {}
local function signal()
	local callbacks = {}
	local s = {}
	function s:Connect(fn)
		local c = { connected = true, fn = fn }
		table.insert(callbacks, c)
		return {
			Disconnect = function()
				c.connected = false
			end,
		}
	end
	function s:fire(...)
		for _, c in table.clone(callbacks) do
			if c.connected then
				c.fn(...)
			end
		end
	end
	function s:count()
		local n = 0
		for _, c in callbacks do
			if c.connected then
				n += 1
			end
		end
		return n
	end
	return s
end
local function fixture(enabled)
	local heartbeat = signal()
	local timers = {}
	local objects = {}
	local player = { CharacterAdded = signal(), CharacterRemoving = signal() }
	local humanoid = { Health = 100, WalkSpeed = 16, Died = signal() }
	function humanoid:GetState()
		return roblox.Enum.HumanoidStateType.Running
	end
	function humanoid:SetStateEnabled() end
	function humanoid:ChangeState() end
	-- CRD port fixture fix: the actual watch()/parts() call IsA on the Humanoid and root.
	function humanoid:IsA(class)
		return class == "Humanoid"
	end
	local model = {}
	local root = { Parent = model, Position = V.zero, AssemblyLinearVelocity = V.new(80, 0, 0) }
	function root:IsA(class)
		return class == "BasePart"
	end
	function root:FindFirstChild(name)
		for i = #objects, 1, -1 do
			local o = objects[i]
			if o.Parent == self and o.Name == name then
				return o
			end
		end
		return nil
	end
	function model:FindFirstChildOfClass(class)
		return if class == "Humanoid" then humanoid else nil
	end
	function model:FindFirstChild(name)
		return if name == "HumanoidRootPart" then root else nil
	end
	player.Character = model
	local net = { Lunge = {}, Knockback = {} }
	local handlers = {}
	for name, endpoint in net do
		endpoint.On = function(fn)
			handlers[name] = fn
		end
	end
	local config = table.clone(Config)
	config.Feel = table.clone(Config.Feel)
	config.Feel.MotionHandover = { Enabled = enabled }
	local modules = {
		Config = config,
		Dash = Dash,
		DashCap = DashCap,
		MovementFeel = MovementFeel,
		Net = net,
		State = { fighter = {
			get = function()
				return nil
			end,
		} },
	}
	local storage = {
		Shared = { Config = "Config", Logic = { Dash = "Dash", DashCap = "DashCap", MovementFeel = "MovementFeel" } },
	}
	local services =
		{ Players = { LocalPlayer = player }, ReplicatedStorage = storage, RunService = { Heartbeat = heartbeat } }
	local env = {
		game = {
			GetService = function(_, name)
				return assert(services[name])
			end,
		},
		script = { Parent = { Parent = { Net = "Net", State = "State" } } },
		require = function(name)
			return assert(modules[name], name)
		end,
		Vector3 = V,
		Enum = roblox.Enum,
		RaycastParams = {
			new = function()
				return {}
			end,
		},
		workspace = {
			Raycast = function()
				return nil
			end,
		},
		Instance = {
			new = function(class)
				local o = { ClassName = class, destroys = 0 }
				function o:Destroy()
					self.Parent = nil
					self.destroys += 1
				end
				table.insert(objects, o)
				return o
			end,
		},
		task = {
			delay = function(_, fn)
				table.insert(timers, fn)
			end,
			spawn = function(fn, ...)
				fn(...)
			end,
		},
	}
	local motion = luau.load(
		luau.compile(fs.readFile("src/client/Controllers/Motion.luau")),
		{ debugName = "R437 actual Motion", environment = env }
	)()
	motion.start()
	return {
		root = root,
		model = model,
		humanoid = humanoid,
		player = player,
		heartbeat = heartbeat,
		timers = timers,
		objects = objects,
		lunge = function()
			handlers.Lunge({ Velocity = V.new(80, 0, 0), Duration = 0.22 })
			return root:FindFirstChild("MotionVelocity")
		end,
		knock = function(v, ragdoll, stun)
			handlers.Knockback({ Velocity = v, Ragdoll = ragdoll, Stun = stun })
		end,
	}
end
cases["R437 flag OFF preserves original authoritative lunge during ragdoll"] = function()
	local f = fixture(false)
	local mover = f.lunge()
	f.knock(V.new(0, 35, 0), 1, 0)
	assert(mover.Parent == f.root and mover.destroys == 0)
end
cases["R437 ragdoll cancels lunge and its callback before assigning the impulse"] = function()
	local f = fixture(true)
	local baseline = f.heartbeat:count()
	local mover = f.lunge()
	assert(f.heartbeat:count() == baseline + 1)
	f.knock(V.new(0, 35, 0), 1, 0)
	assert(mover.Parent == nil and mover.destroys == 1)
	assert(f.root.AssemblyLinearVelocity == V.new(0, 35, 0))
	assert(f.heartbeat:count() == baseline)
	f.timers[1]()
	assert(mover.destroys == 1 and f.root.AssemblyLinearVelocity.Y == 35)
end
cases["R437 stationary stun and recover both remove an authoritative drive without capping"] = function()
	for _, stun in { 0, 0.5 } do
		local f = fixture(true)
		local mover = f.lunge()
		f.knock(V.zero, 0, stun)
		assert(mover.Parent == nil and f.root.AssemblyLinearVelocity.X == 80)
	end
end
cases["R437 replacement disconnects old callback and stale timer cannot cap new motion"] = function()
	local f = fixture(true)
	local baseline = f.heartbeat:count()
	local first = f.lunge()
	local second = f.lunge()
	assert(first.destroys == 1 and second.Parent == f.root)
	assert(f.heartbeat:count() == baseline + 1)
	f.timers[1]()
	assert(second.Parent == f.root and f.root.AssemblyLinearVelocity.X == 80)
	f.timers[2]()
	assert(second.Parent == nil and f.root.AssemblyLinearVelocity.X == 16)
	assert(f.heartbeat:count() == baseline)
end
cases["R437 non-ragdoll knock replaces lunge with uncapped knockback drive"] = function()
	local f = fixture(true)
	local old = f.lunge()
	f.knock(V.new(-30, 8, 0), 0, 0.5)
	local replacement = f.root:FindFirstChild("MotionVelocity")
	assert(old.Parent == nil and replacement ~= old and replacement.VectorVelocity == V.new(-30, 8, 0))
	f.timers[1]()
	assert(replacement.Parent == f.root)
	f.timers[2]()
	assert(f.root.AssemblyLinearVelocity.X == 80)
end
cases["R437 current rig death and removal synchronously end movement"] = function()
	for _, event in { "death", "removal" } do
		local f = fixture(true)
		local baseline = f.heartbeat:count()
		local mover = f.lunge()
		if event == "death" then
			f.humanoid.Died:fire()
		else
			f.player.CharacterRemoving:fire(f.model)
		end
		assert(mover.Parent == nil and f.heartbeat:count() == baseline)
	end
end
cases["R437 obsolete rig death cannot cancel replacement rig authoritative lunge"] = function()
	local f = fixture(true)
	local replacement = {
		FindFirstChildOfClass = function()
			return nil
		end,
		WaitForChild = function()
			return nil
		end,
		FindFirstChild = function(_, name)
			return if name == "HumanoidRootPart" then f.root else nil
		end,
	}
	-- Keep the fixture root for inspection; new character event invalidates ownership before a new drive.
	f.player.Character = replacement
	f.player.CharacterAdded:fire(replacement)
	local mover = f.lunge()
	f.humanoid.Died:fire()
	assert(mover.Parent == f.root)
end
return cases
