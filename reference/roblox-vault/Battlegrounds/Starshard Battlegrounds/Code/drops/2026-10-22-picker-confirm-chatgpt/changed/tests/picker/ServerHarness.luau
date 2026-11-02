-- Isolated tests of the REAL HeroService selection handler. Roblox lifecycle/rendering and
-- data storage are fakes; validation, rate limiting, Config and the hero registry are real.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Config = require("../../src/shared/Config")
local HeroRegistry = require("../../src/shared/Data/HeroRegistry")
local Validate = require("../../src/shared/Logic/Validate")
local RateLimiter = require("../../src/shared/Logic/RateLimiter")
local Harness = {}
local function signal()
	local listeners = {}
	return {
		Connect = function(_, fn)
			table.insert(listeners, fn)
		end,
		Fire = function(_, ...)
			for _, fn in listeners do
				fn(...)
			end
		end,
	}
end
function Harness.new()
	local h = { now = 100, replies = {}, notices = {}, spawnCount = 0, spawnOk = true }
	local players = { PlayerRemoving = signal() }
	local player = { Parent = players, DisplayName = "Tester" }
	local data =
		{ Equipped = "Shield", Owned = { Shield = true, Ember = true }, Shards = 0, Stats = { Kos = 0, Bonked = 0 } }
	h.player, h.data = player, data
	h.fighter = {
		hero = HeroRegistry.byId.Shield,
		state = { hp = 75, ko = false, phase = "Free" },
		crowd = {},
		contributions = {},
		root = { CFrame = roblox.CFrame.new() },
	}
	local dataService = { loaded = signal(), changed = signal() }
	function dataService.get()
		return if h.noData then nil else data
	end
	function dataService.setEquipped(_, id)
		data.Equipped = id
		dataService.changed:Fire(player)
	end
	local combat = { knockedOut = signal(), unregister = function() end }
	local net = {
		SelectHero = {
			On = function(fn)
				h.select = fn
			end,
		},
		SelectHeroResult = {
			Fire = function(to, packet)
				assert(to == player)
				table.insert(h.replies, packet)
			end,
		},
		Notice = {
			Fire = function(_, packet)
				table.insert(h.notices, packet)
			end,
		},
		Profile = { Fire = function() end },
	}
	local modules = {
		CombatService = combat,
		Config = Config,
		DataService = dataService,
		Fighter = {},
		FighterState = {
			phase = function(state)
				return state.phase
			end,
		},
		HeroLook = {},
		HeroRegistry = HeroRegistry,
		Map = { firstSpawn = { x = 0, y = 3, z = 0 }, spawnPoints = { { x = 0, y = 3, z = 0 } } },
		Net = net,
		RateLimiter = RateLimiter,
		Registry = {
			fromPlayer = function()
				return h.fighter
			end,
		},
		Validate = Validate,
	}
	local function tree()
		return setmetatable({}, {
			__index = function(_, key)
				return if modules[key] then key else tree()
			end,
		})
	end
	local services = { Players = players, ReplicatedStorage = tree(), ServerScriptService = tree() }
	local service = luau.load(fs.readFile("src/server/Services/HeroService.luau"), {
		debugName = "HeroService(selection-test)",
		environment = {
			game = {
				GetService = function(_, name)
					return services[name]
				end,
			},
			script = tree(),
			require = function(key)
				return assert(modules[key], tostring(key))
			end,
			os = {
				clock = function()
					return h.now
				end,
			},
			CFrame = roblox.CFrame,
			Vector3 = roblox.Vector3,
			task = {
				spawn = function(fn)
					fn()
				end,
				delay = function() end,
			},
		},
	})()
	h.realSpawn = service.spawn
	function service.spawn(_, _, keepHp)
		h.spawnCount += 1
		if h.spawnHook then
			h.spawnHook()
		end
		if not h.spawnOk then
			return false
		end
		h.fighter.hero = HeroRegistry.byId[data.Equipped]
		if keepHp then
			assert(keepHp == 75, "swap must preserve HP")
		end
		return true
	end
	service.start()
	dataService.loaded:Fire(player)
	h.spawnCount = 0
	function h.request(hero, id)
		h.select(player, { Hero = hero, RequestId = id })
	end
	function h.last()
		return h.replies[#h.replies]
	end
	function h.leave()
		player.Parent = nil
		players.PlayerRemoving:Fire(player)
	end
	function h.failActualLoad()
		player.RequestStreamAroundAsync = function() end
		player.LoadCharacterAsync = function()
			error("simulated load failure")
		end
		service.spawn = h.realSpawn
	end
	return h
end
return Harness
