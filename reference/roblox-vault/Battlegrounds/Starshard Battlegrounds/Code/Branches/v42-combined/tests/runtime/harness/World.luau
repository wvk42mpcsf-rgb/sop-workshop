-- A fresh fake Roblox server for one runtime scenario: a fake clock with a task scheduler, the services the
-- game uses (Players, Workspace with geometric Raycast/Spherecast/GetPartBoundsInBox, RunService Heartbeat
-- stepping, MarketplaceService, Debris...), a module loader that runs the REAL src/ modules from the Rojo
-- sourcemap with Roblox-style `script`/`require`, and stubs only for the transport (Blink Net) and the
-- ProfileStore vendor library. Every error thrown inside a server thread is collected; scenarios fail on it.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Inst = require("./Instance")

local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local Enum = roblox.Enum

local World = {}

local FRAME = 1 / 60
local bytecodeCache: { [string]: string } = {}
local sourcemapCache: any = nil

local function setMethod(instance, name: string, fn)
	rawget(instance, "__").props[name] = fn
end

-- ───────── blink event list (for the Net stub) ─────────

local function blinkEvents(): { { name: string, from: string } }
	local source = fs.readFile("net/game.blink")
	local events = {}
	for name, body in string.gmatch(source, "event%s+(%w+)%s*(%b{})") do
		local from = string.match(body, "From:%s*(%w+)") or "Server"
		table.insert(events, { name = name, from = from })
	end
	return events
end

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = deepCopy(v)
	end
	return out
end

local function reconcile(target: any, template: any)
	for key, value in template do
		if target[key] == nil then
			target[key] = deepCopy(value)
		elseif type(value) == "table" and type(target[key]) == "table" then
			reconcile(target[key], value)
		end
	end
end

function World.new(options: { [string]: any }?)
	local opts = options or {}
	local world: any = {
		now = 100,
		queue = {},
		seq = 0,
		cancelled = {},
		errors = {},
		warnings = {},
		sent = {},
		handlers = {},
		market = { owned = {}, prompts = {}, checks = 0, failChecks = false },
		-- R125: `saved` persists across sessions (the DataStore), `failSaves[key]` makes saves fail, and a save
		-- lands `saveDelay` seconds after it is requested (like ProfileStore's async UpdateAsync).
		profiles = { failKeys = {}, sessions = {}, saved = {}, failSaves = {}, saveDelay = 0.2, saves = 0 },
		frames = 0,
		preStep = {},
	}

	-- ───────── scheduler ─────────

	local function resume(thread: thread, ...)
		local ok, err = coroutine.resume(thread, ...)
		if not ok then
			table.insert(world.errors, debug.traceback(thread, tostring(err)))
		end
	end

	local function spawn(fn: any, ...)
		local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
		if not world.cancelled[thread] then
			resume(thread, ...)
		end
		return thread
	end

	local function schedule(at: number, thread: thread, entry: { [string]: any })
		world.seq += 1
		entry.at = at
		entry.seq = world.seq
		entry.thread = thread
		table.insert(world.queue, entry)
	end

	local task = {
		spawn = spawn,
		defer = function(fn: any, ...)
			local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
			schedule(world.now, thread, { args = table.pack(...) })
			return thread
		end,
		delay = function(seconds: number?, fn: any, ...)
			local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
			schedule(world.now + math.max(seconds or 0, 0), thread, { args = table.pack(...) })
			return thread
		end,
		wait = function(seconds: number?)
			local thread = coroutine.running()
			schedule(world.now + math.max(seconds or 0, FRAME), thread, { wait = true, start = world.now })
			return coroutine.yield()
		end,
		cancel = function(thread: thread)
			world.cancelled[thread] = true
		end,
		synchronize = function() end,
		desynchronize = function() end,
	}
	world.task = task

	Inst.setScheduler({
		spawn = spawn,
		report = function(message: string)
			table.insert(world.errors, message)
		end,
	})

	local function flushDue()
		local guard = 0
		while true do
			local best, bestIndex = nil, nil
			for index, entry in world.queue do
				if
					entry.at <= world.now + 1e-9
					and (best == nil or entry.at < best.at or (entry.at == best.at and entry.seq < best.seq))
				then
					best, bestIndex = entry, index
				end
			end
			if not best then
				return
			end
			table.remove(world.queue, bestIndex)
			guard += 1
			if guard > 100000 then
				error("fake scheduler: runaway task loop")
			end
			local thread = best.thread
			if not world.cancelled[thread] and coroutine.status(thread) == "suspended" then
				if best.wait then
					resume(thread, world.now - best.start)
				else
					resume(thread, table.unpack(best.args, 1, best.args.n))
				end
			end
		end
	end

	-- ───────── services ─────────

	local game = Inst.new("DataModel")
	game.Name = "Game"
	world.game = game
	local services: { [string]: any } = {}
	local function service(className: string)
		local existing = services[className]
		if existing then
			return existing
		end
		local created = Inst.new(className)
		created.Name = className
		created.Parent = game
		services[className] = created
		return created
	end
	setMethod(game, "GetService", function(_, name: string)
		return service(name)
	end)
	setMethod(game, "FindService", function(_, name: string)
		return services[name]
	end)
	setMethod(game, "IsLoaded", function()
		return true
	end)
	rawget(game, "__").props.PlaceId = 0
	rawget(game, "__").props.JobId = "fake-job"
	rawget(game, "__").props.PlaceVersion = 0
	rawget(game, "__").props.CreatorId = 0

	local workspace = service("Workspace")
	world.workspace = workspace
	local terrain = Inst.new("Terrain")
	terrain.Name = "Terrain"
	terrain.CanQuery = false
	terrain.Parent = workspace
	rawget(workspace, "__").props.Gravity = 196.2
	rawget(workspace, "__").props.StreamingEnabled = true

	local runService = service("RunService")
	setMethod(runService, "IsStudio", function()
		return true
	end)
	setMethod(runService, "IsServer", function()
		return true
	end)
	setMethod(runService, "IsClient", function()
		return false
	end)
	setMethod(runService, "IsRunning", function()
		return true
	end)
	setMethod(runService, "IsRunMode", function()
		return false
	end)

	-- Geometry: every queryable BasePart under Workspace is an oriented box (balls/wedges included).
	local function filtered(params: any?): { any }
		local list = {}
		local filter = if params then params.FilterDescendantsInstances or {} else {}
		local include = params ~= nil and params.FilterType == Enum.RaycastFilterType.Include
		-- R439 port: RaycastParams.RespectCanCollide makes a cast use CanCollide instead of CanQuery
		-- (create.roblox.com/docs/reference/engine/datatypes/RaycastParams).
		local byCollide = params ~= nil and params.RespectCanCollide == true
		for _, part in workspace:GetDescendants() do
			local queryable = if byCollide then part.CanCollide ~= false else part.CanQuery ~= false
			if part:IsA("BasePart") and queryable and part.ClassName ~= "Terrain" then
				local listed = false
				for _, item in filter do
					if part == item or part:IsDescendantOf(item) then
						listed = true
						break
					end
				end
				if listed == include then
					table.insert(list, part)
				end
			end
		end
		return list
	end

	local AXES = { "X", "Y", "Z" }
	local function rayBox(part: any, origin: any, direction: any, inflate: number): (number?, any?)
		local cf = part.CFrame
		local half = part.Size / 2 + Vector3.one * inflate
		local o = cf:PointToObjectSpace(origin)
		local d = cf:VectorToObjectSpace(direction)
		local tmin, tmax = 0, 1
		local normal = nil
		for _, axis in AXES do
			local oa, da, h = o[axis], d[axis], half[axis]
			if math.abs(da) < 1e-9 then
				if oa < -h or oa > h then
					return nil, nil
				end
			else
				local t1, t2 = (-h - oa) / da, (h - oa) / da
				local sign = -1
				if t1 > t2 then
					t1, t2 = t2, t1
					sign = 1
				end
				if t1 > tmin then
					tmin = t1
					normal = Vector3.new(
						if axis == "X" then sign else 0,
						if axis == "Y" then sign else 0,
						if axis == "Z" then sign else 0
					)
				end
				tmax = math.min(tmax, t2)
				if tmin > tmax then
					return nil, nil
				end
			end
		end
		if not normal then
			return nil, nil -- the ray starts inside this part: Roblox ignores it
		end
		return tmin, cf:VectorToWorldSpace(normal)
	end

	local function cast(origin: any, direction: any, params: any?, radius: number): any?
		world.raycasts = (world.raycasts or 0) + 1
		local best, bestNormal, bestPart = nil, nil, nil
		for _, part in filtered(params) do
			local t, normal = rayBox(part, origin, direction, radius)
			if t and (best == nil or t < best) then
				best, bestNormal, bestPart = t, normal, part
			end
		end
		if not best then
			return nil
		end
		local center = origin + direction * best
		return {
			Instance = bestPart,
			Position = center - bestNormal * radius,
			Normal = bestNormal,
			Distance = direction.Magnitude * best,
			Material = bestPart.Material,
		}
	end

	setMethod(workspace, "Raycast", function(_, origin, direction, params)
		return cast(origin, direction, params, 0)
	end)
	setMethod(workspace, "Spherecast", function(_, origin, radius, direction, params)
		return cast(origin, direction, params, radius)
	end)
	setMethod(workspace, "Blockcast", function(_, cframe, size, direction, params)
		return cast(cframe.Position, direction, params, math.max(size.X, size.Y, size.Z) / 2)
	end)
	setMethod(workspace, "GetPartBoundsInBox", function(_, cframe, size, params)
		local hits = {}
		for _, part in filtered(params) do
			local localPoint = cframe:PointToObjectSpace(part.Position)
			local reach = size / 2 + part.Size / 2
			if
				math.abs(localPoint.X) <= reach.X
				and math.abs(localPoint.Y) <= reach.Y
				and math.abs(localPoint.Z) <= reach.Z
			then
				table.insert(hits, part)
			end
		end
		return hits
	end)
	setMethod(workspace, "GetPartBoundsInRadius", function(_, position, radius, params)
		local hits = {}
		for _, part in filtered(params) do
			local localPoint = part.CFrame:PointToObjectSpace(position)
			local half = part.Size / 2
			local closest = Vector3.new(
				math.clamp(localPoint.X, -half.X, half.X),
				math.clamp(localPoint.Y, -half.Y, half.Y),
				math.clamp(localPoint.Z, -half.Z, half.Z)
			)
			if (localPoint - closest).Magnitude <= radius then
				table.insert(hits, part)
			end
		end
		return hits
	end)
	setMethod(workspace, "GetServerTimeNow", function()
		return world.now
	end)

	-- Players
	local players = service("Players")
	rawget(players, "__").props.CharacterAutoLoads = false
	rawget(players, "__").props.MaxPlayers = 20

	-- `joints` "AnimationConstraint": an Avatar Joint Upgrade rig (R15 joints are AnimationConstraints, each next to a
	-- BallSocketConstraint; here the socket takes the joint's name and sits first, the worst case for a name lookup).
	local function makeRig(joints: string?): any
		local rig = Inst.new("Model")
		rig.Name = "Rig"
		local root = Inst.new("Part")
		root.Name = "HumanoidRootPart"
		root.Size = Vector3.new(2, 2, 1)
		root.Transparency = 1
		root.CFrame = CFrame.new(0, 3, 0)
		root.Parent = rig
		local layout = {
			{ "LowerTorso", Vector3.new(0, -0.2, 0), Vector3.new(2, 0.4, 1), "Root", root },
			{ "UpperTorso", Vector3.new(0, 0.8, 0), Vector3.new(2, 1.6, 1), "Waist", "LowerTorso" },
			{ "Head", Vector3.new(0, 2.1, 0), Vector3.new(1.2, 1.2, 1.2), "Neck", "UpperTorso" },
			{ "LeftUpperArm", Vector3.new(-1.5, 1, 0), Vector3.new(1, 1.2, 1), "LeftShoulder", "UpperTorso" },
			{ "LeftLowerArm", Vector3.new(-1.5, 0, 0), Vector3.new(1, 1, 1), "LeftElbow", "LeftUpperArm" },
			{ "LeftHand", Vector3.new(-1.5, -0.7, 0), Vector3.new(1, 0.4, 1), "LeftWrist", "LeftLowerArm" },
			{ "RightUpperArm", Vector3.new(1.5, 1, 0), Vector3.new(1, 1.2, 1), "RightShoulder", "UpperTorso" },
			{ "RightLowerArm", Vector3.new(1.5, 0, 0), Vector3.new(1, 1, 1), "RightElbow", "RightUpperArm" },
			{ "RightHand", Vector3.new(1.5, -0.7, 0), Vector3.new(1, 0.4, 1), "RightWrist", "RightLowerArm" },
			{ "LeftUpperLeg", Vector3.new(-0.5, -1, 0), Vector3.new(1, 1.2, 1), "LeftHip", "LowerTorso" },
			{ "LeftLowerLeg", Vector3.new(-0.5, -2, 0), Vector3.new(1, 1, 1), "LeftKnee", "LeftUpperLeg" },
			{ "LeftFoot", Vector3.new(-0.5, -2.8, 0), Vector3.new(1, 0.4, 1), "LeftAnkle", "LeftLowerLeg" },
			{ "RightUpperLeg", Vector3.new(0.5, -1, 0), Vector3.new(1, 1.2, 1), "RightHip", "LowerTorso" },
			{ "RightLowerLeg", Vector3.new(0.5, -2, 0), Vector3.new(1, 1, 1), "RightKnee", "RightUpperLeg" },
			{ "RightFoot", Vector3.new(0.5, -2.8, 0), Vector3.new(1, 0.4, 1), "RightAnkle", "RightLowerLeg" },
		}
		for _, spec in layout do
			local part = Inst.new("Part")
			part.Name = spec[1]
			part.Size = spec[3]
			part.CFrame = root.CFrame * CFrame.new(spec[2])
			part.Parent = rig
			if joints == "AnimationConstraint" then
				local socket = Inst.new("BallSocketConstraint")
				socket.Name = spec[4]
				socket.Parent = part
				local joint = Inst.new("AnimationConstraint")
				joint.Name = spec[4]
				joint.Parent = part
				continue
			end
			local motor = Inst.new("Motor6D")
			motor.Name = spec[4]
			motor.Part0 = if type(spec[5]) == "string" then rig:FindFirstChild(spec[5]) else spec[5]
			motor.Part1 = part
			motor.C0 = CFrame.new(spec[2] * 0.5)
			motor.Parent = part
		end
		local humanoid = Inst.new("Humanoid")
		humanoid.Parent = rig
		local animator = Inst.new("Animator")
		animator.Parent = humanoid
		rig.PrimaryPart = root
		return rig
	end
	world.makeRig = makeRig

	setMethod(players, "GetPlayers", function()
		local list = {}
		for _, child in players:GetChildren() do
			if child:IsA("Player") then
				table.insert(list, child)
			end
		end
		return list
	end)
	setMethod(players, "GetPlayerByUserId", function(_, userId)
		for _, child in players:GetChildren() do
			if child:IsA("Player") and child.UserId == userId then
				return child
			end
		end
		return nil
	end)
	setMethod(players, "GetPlayerFromCharacter", function(_, character)
		for _, child in players:GetChildren() do
			if child:IsA("Player") and child.Character == character then
				return child
			end
		end
		return nil
	end)
	setMethod(players, "CreateHumanoidModelFromDescription", function()
		return makeRig()
	end)

	-- MarketplaceService: ownership is world.market.owned["userId:passId"]; prompts are recorded, never shown.
	local market = service("MarketplaceService")
	setMethod(market, "UserOwnsGamePassAsync", function(_, userId, passId)
		world.market.checks += 1
		if world.market.failChecks then
			error("HTTP 500 (fake MarketplaceService outage)")
		end
		return world.market.owned[`{userId}:{passId}`] == true
	end)
	setMethod(market, "PromptGamePassPurchase", function(_, player, passId)
		table.insert(world.market.prompts, { player = player, id = passId, kind = "pass" })
	end)
	setMethod(market, "PromptProductPurchase", function(_, player, productId)
		table.insert(world.market.prompts, { player = player, id = productId, kind = "product" })
	end)
	setMethod(market, "GetProductInfo", function()
		error("GetProductInfo is not available in the runtime harness")
	end)

	local debris = service("Debris")
	setMethod(debris, "AddItem", function(_, item, lifetime)
		task.delay(lifetime or 10, function()
			item:Destroy()
		end)
	end)
	local tween = service("TweenService")
	setMethod(tween, "Create", function()
		return {
			Play = function() end,
			Cancel = function() end,
			Pause = function() end,
			Completed = Inst.signal({ spawn = spawn, report = function() end }),
		}
	end)
	local http = service("HttpService")
	setMethod(http, "GenerateGUID", function()
		world.seq += 1
		return `guid-{world.seq}`
	end)
	setMethod(http, "JSONEncode", function(_, value)
		return serde.encode("json", value)
	end)
	setMethod(http, "JSONDecode", function(_, value)
		return serde.decode("json", value)
	end)
	local collection = service("CollectionService")
	setMethod(collection, "GetTagged", function()
		return {}
	end)
	setMethod(collection, "AddTag", function(_, item, tag)
		item:AddTag(tag)
	end)
	service("ProximityPromptService")
	service("ReplicatedStorage")
	service("ServerScriptService")
	service("ServerStorage")
	service("StarterPlayer")
	service("StarterGui")
	service("Lighting")
	service("SoundService")
	service("Teams")

	-- R133: the place file's service properties (default.project.json $properties), as Studio loads them, so
	-- e.g. Workspace.FallenPartsDestroyHeight reads like the built place. Set as the engine (no write guard).
	local project = serde.decode("json", fs.readFile(opts.project or "default.project.json"))
	for serviceName, node in project.tree do
		if type(node) == "table" and type(node["$properties"]) == "table" and string.match(serviceName, "^%u") then
			local target = service(serviceName)
			for key, value in node["$properties"] do
				if type(value) == "number" or type(value) == "boolean" or type(value) == "string" then
					Inst.rawSet(target, key, value)
				end
			end
		end
	end

	-- ───────── module tree (from the Rojo sourcemap) ─────────

	local fileOf: { [any]: string } = setmetatable({}, { __mode = "k" }) :: any
	local instanceOfFile: { [string]: any } = {}
	if not sourcemapCache then
		sourcemapCache = serde.decode("json", fs.readFile(opts.sourcemap or "sourcemap.json"))
	end
	local function build(node: any, parent: any)
		for _, child in node.children or {} do
			local instance
			if parent == game then
				instance = service(child.className)
			else
				instance = Inst.new(child.className)
				instance.Name = child.name
				instance.Parent = parent
			end
			for _, path in child.filePaths or {} do
				if string.match(path, "%.luau?$") then
					fileOf[instance] = path
					instanceOfFile[path] = instance
					break
				end
			end
			build(child, instance)
		end
	end
	build(sourcemapCache, game)

	-- ───────── stubs: Blink transport and ProfileStore ─────────

	local Net: { [string]: any } = {}
	for _, event in blinkEvents() do
		local name = event.name
		if event.from == "Client" then
			Net[name] = {
				On = function(handler)
					world.handlers[name] = handler
					return function()
						world.handlers[name] = nil
					end
				end,
			}
		else
			local function record(to: any, data: any)
				table.insert(world.sent, { event = name, to = to, data = data, at = world.now })
				if world.onSend then
					world.onSend(name, to, data)
				end
			end
			Net[name] = {
				Fire = function(player, data)
					record(player, data)
				end,
				FireAll = function(data)
					record("all", data)
				end,
				FireExcept = function(except, data)
					record({ except = except }, data)
				end,
				FireList = function(list, data)
					record(list, data)
				end,
			}
		end
	end

	local ProfileStore = {
		New = function(_name: string, template: any)
			local store = {}
			function store.StartSessionAsync(_self, key: string, _params: any)
				if world.profiles.failKeys[key] then
					return nil
				end
				local stored = world.profiles.saved[key]
				local profile: any = {
					Key = key,
					Data = deepCopy(stored or template),
					LastSavedData = if stored then deepCopy(stored) else nil,
					UserIds = {},
					active = true,
				}
				profile.OnSessionEnd = Inst.signal({ spawn = spawn, report = function() end })
				profile.OnAfterSave = Inst.signal({ spawn = spawn, report = function() end })
				local function commit(self)
					world.profiles.saves += 1
					if world.profiles.failSaves[key] then
						return false -- the DataStore write failed (ProfileStore retries on its next autosave)
					end
					world.profiles.saved[key] = deepCopy(self.Data)
					self.LastSavedData = deepCopy(self.Data)
					self.OnAfterSave:Fire(self.LastSavedData)
					return true
				end
				function profile.Save(self)
					if not self.active then
						return
					end
					task.delay(world.profiles.saveDelay, function()
						if self.active then
							commit(self)
						end
					end)
				end
				function profile.AddUserId(self, userId: number)
					table.insert(self.UserIds, userId)
				end
				function profile.Reconcile(self)
					reconcile(self.Data, template)
				end
				function profile.EndSession(self)
					if self.active then
						commit(self) -- the final save on release
						self.active = false
						self.OnSessionEnd:Fire()
					end
				end
				function profile.IsActive(self)
					return self.active
				end
				world.profiles.sessions[key] = profile
				return profile
			end
			function store.GetAsync(_self, key: string)
				return world.profiles.sessions[key]
			end
			store.Mock = store
			return store
		end,
	}

	local overrides: { [string]: any } = {
		["src/server/Net.luau"] = Net,
		["vendor/ProfileStore/ProfileStore.luau"] = ProfileStore,
	}
	world.Net = Net

	-- ───────── module loader ─────────

	local fakeOs = {
		clock = function()
			return world.now
		end,
		time = function()
			return 1700000000 + math.floor(world.now)
		end,
		date = os.date,
		difftime = os.difftime,
	}

	local function fakeTypeof(value: any): string
		if Inst.isInstance(value) then
			return "Instance"
		end
		if type(value) == "table" and rawget(value, "__fakeType") then
			return rawget(value, "__fakeType")
		end
		return typeof(value)
	end

	local function newParams()
		return {
			__fakeType = "RaycastParams",
			FilterType = Enum.RaycastFilterType.Exclude,
			FilterDescendantsInstances = {},
			IgnoreWater = false,
			RespectCanCollide = false,
			CollisionGroup = "Default",
			MaxParts = 0,
			AddToFilter = function(self, item)
				if type(item) == "table" and not Inst.isInstance(item) then
					for _, x in item do
						table.insert(self.FilterDescendantsInstances, x)
					end
				else
					table.insert(self.FilterDescendantsInstances, item)
				end
			end,
		}
	end

	local function newRandom(seed: number?)
		local state = math.floor(seed or 1) % 2147483647
		if state <= 0 then
			state += 2147483646
		end
		local function nextUnit(): number
			state = (state * 16807) % 2147483647
			return state / 2147483647
		end
		return {
			NextNumber = function(_, min: number?, max: number?)
				local a, b = min or 0, max or 1
				return a + (b - a) * nextUnit()
			end,
			NextInteger = function(_, min: number, max: number)
				return min + math.floor(nextUnit() * (max - min + 1))
			end,
		}
	end

	local globals: { [string]: any } = {}
	for key, value in roblox do
		if type(key) == "string" and string.match(key, "^%u") then
			globals[key] = value
		end
	end
	globals.Instance = {
		new = function(className: string, parent: any?)
			return Inst.new(className, parent)
		end,
	}
	globals.RaycastParams = { new = newParams }
	globals.OverlapParams = { new = newParams }
	globals.Random = { new = newRandom }
	globals.TweenInfo = {
		new = function(...)
			return { __fakeType = "TweenInfo", args = table.pack(...) }
		end,
	}
	globals.game = game
	globals.workspace = workspace
	globals.Workspace = workspace
	globals.task = task
	globals.os = fakeOs
	globals.tick = fakeOs.clock
	globals.time = fakeOs.clock
	globals.wait = task.wait
	globals.delay = task.delay
	globals.spawn = task.spawn
	globals.typeof = fakeTypeof
	globals.warn = function(...)
		local parts = {}
		for _, value in table.pack(...) do
			if type(value) ~= "number" or true then
				table.insert(parts, tostring(value))
			end
		end
		table.insert(world.warnings, table.concat(parts, " "))
	end
	globals.settings = function()
		return {}
	end

	local cache: { [string]: { value: any } } = {}
	local loading: { [string]: boolean } = {}
	local loadModule

	local function normalize(path: string): string
		local out = {}
		for piece in string.gmatch(path, "[^/]+") do
			if piece == ".." then
				table.remove(out)
			elseif piece ~= "." then
				table.insert(out, piece)
			end
		end
		return table.concat(out, "/")
	end

	local function resolve(from: string, target: string): string
		local dir = string.match(from, "^(.*)/[^/]+$") or "."
		if string.match(from, "/init%.luau?$") then
			dir = string.match(dir, "^(.*)/[^/]+$") or "."
		end
		local base = normalize(dir .. "/" .. target)
		for _, candidate in { base .. ".luau", base .. ".lua", base .. "/init.luau", base .. "/init.lua" } do
			if fs.isFile(candidate) then
				return candidate
			end
		end
		error(`require("{target}") from {from}: no such module ({base})`)
	end

	local function makeEnv(path: string, scriptInstance: any)
		-- Lune's injectGlobals replaces the env metatable, so the fakes are copied in as real keys.
		local env = table.clone(globals)
		env.script = scriptInstance
		env.require = function(target: any)
			if type(target) == "string" then
				local file = resolve(path, target)
				return loadModule(file, instanceOfFile[file])
			elseif Inst.isInstance(target) then
				local file = fileOf[target]
				if not file then
					error(`require({target:GetFullName()}): no source file for this instance`)
				end
				return loadModule(file, target)
			end
			error("require: expected a ModuleScript or a path string")
		end
		return env
	end

	loadModule = function(path: string, scriptInstance: any)
		local override = overrides[path]
		if override ~= nil then
			return override
		end
		local entry = cache[path]
		if entry then
			return entry.value
		end
		if loading[path] then
			error(`cyclic require of {path}`)
		end
		loading[path] = true
		local bytecode = bytecodeCache[path]
		if not bytecode then
			bytecode = luau.compile(fs.readFile(path))
			bytecodeCache[path] = bytecode
		end
		local fn = luau.load(bytecode, { debugName = path, environment = makeEnv(path, scriptInstance) })
		local value = fn()
		loading[path] = nil
		local patch = opts.patch and opts.patch[path]
		if patch then
			value = patch(value) -- a scenario's test variant of a data module (e.g. a fake product catalog)
		end
		cache[path] = { value = value }
		return value
	end

	-- Loads a module by DataModel path, e.g. "ServerScriptService.Server.Services.CombatService".
	function world.require(fullName: string): any
		local node = game
		for piece in string.gmatch(fullName, "[^%.]+") do
			local nextNode = node:FindFirstChild(piece)
			if not nextNode then
				error(`world.require: no {piece} under {node:GetFullName()}`)
			end
			node = nextNode
		end
		local file = fileOf[node]
		if not file then
			error(`world.require: {fullName} has no source`)
		end
		return loadModule(file, node)
	end
	world.globals = globals

	-- ───────── driving the world ─────────

	-- Steps the clock in 60 Hz frames: due tasks run, then Heartbeat fires.
	function world.advance(seconds: number)
		local target = world.now + seconds
		while world.now < target - 1e-9 do
			local dt = math.min(FRAME, target - world.now)
			world.now += dt
			world.frames += 1
			flushDue()
			for _, hook in world.preStep do
				hook(dt) -- simulated clients (harness/Motion) move their characters before the server's frame
			end
			Inst.signalOf(runService, "Stepped"):Fire(world.now, dt)
			Inst.signalOf(runService, "Heartbeat"):Fire(dt)
			flushDue()
		end
	end

	function world.flush()
		flushDue()
	end

	function world.addPlayer(name: string, userId: number, ping: number?): any
		local player = Inst.new("Player")
		player.Name = name
		player.DisplayName = name
		player.UserId = userId
		player.Ping = ping or 0
		world.streamRequests = world.streamRequests or {}
		setMethod(player, "RequestStreamAroundAsync", function(self, position, _timeout)
			table.insert(world.streamRequests, { player = self, position = position, at = world.now })
		end)
		setMethod(player, "LoadCharacterAsync", function(self)
			local old = self.Character
			if old then
				Inst.signalOf(self, "CharacterRemoving"):Fire(old)
				old:Destroy()
			end
			local rig = makeRig()
			rig.Name = self.Name
			rig.Parent = workspace
			self.Character = rig
			Inst.signalOf(self, "CharacterAdded"):Fire(rig)
		end)
		player.Parent = players
		Inst.signalOf(players, "PlayerAdded"):Fire(player)
		flushDue()
		return player
	end

	function world.removePlayer(player: any)
		Inst.signalOf(players, "PlayerRemoving"):Fire(player)
		player.Parent = nil
		flushDue()
	end

	-- A client intent arriving at the server (what Blink's Net.<Event>.On would deliver).
	function world.client(eventName: string, player: any, data: any)
		local handler = world.handlers[eventName]
		if not handler then
			error(`no server handler for {eventName} (was the service started?)`)
		end
		spawn(handler, player, data)
		flushDue()
	end

	function world.sentOf(eventName: string, to: any?): { any }
		local list = {}
		for _, packet in world.sent do
			if packet.event == eventName and (to == nil or packet.to == to) then
				table.insert(list, packet.data)
			end
		end
		return list
	end

	-- Roblox calls ProcessReceipt in its own thread, and it may yield (R125: it waits for the profile save).
	-- startReceipt returns a handle whose `.decision` is set when the callback returns.
	function world.startReceipt(receipt: any): any
		local callback = market.ProcessReceipt
		assert(type(callback) == "function", "MarketplaceService.ProcessReceipt was never set")
		local handle: any = { decision = nil }
		spawn(function()
			handle.decision = callback(receipt)
		end)
		return handle
	end

	function world.processReceipt(receipt: any): any
		local handle = world.startReceipt(receipt)
		local waited = 0
		while handle.decision == nil and waited < 30 do
			world.advance(0.1)
			waited += 0.1
		end
		assert(handle.decision ~= nil, "ProcessReceipt never returned")
		return handle.decision
	end

	-- An anchored map part (geometry the server's raycasts see).
	function world.part(size: any, cframe: any, name: string?): any
		local folder = workspace:FindFirstChild("Map")
		if not folder then
			folder = Inst.new("Folder")
			folder.Name = "Map"
			folder.Parent = workspace
		end
		local part = Inst.new("Part")
		part.Name = name or "MapPart"
		part.Anchored = true
		part.Size = size
		part.CFrame = if typeof(cframe) == "Vector3" then CFrame.new(cframe) else cframe
		part.Parent = folder
		return part
	end

	function world.assertClean(label: string?)
		if #world.errors > 0 then
			error(
				`{label or "scenario"}: {#world.errors} server error(s):\n` .. table.concat(world.errors, "\n---\n"),
				2
			)
		end
	end

	return world
end

return World
