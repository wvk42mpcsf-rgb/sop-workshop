-- Author: Lead Dev's Codex. Runs the ACTUAL loader with service doubles, not a copied ownership predicate.
-- Install at tests/M1AnimOwnership.spec.luau in the disposable dae264d checkout. UNRUN on this PC.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Config = require("../src/shared/Config")
local Logic = require("../src/shared/Logic/M1AnimLogic")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local cases = {}

local function fixture()
	local stepped = {}
	local function signal(callbacks)
		return {
			Connect = function(_, fn)
				table.insert(callbacks, fn)
				return { Disconnect = function() end }
			end,
		}
	end
	local world = {
		GetAttribute = function()
			return nil
		end,
		GetDescendants = function()
			return {}
		end,
		DescendantAdded = signal({}),
	}
	local storage = {
		Shared = { Config = "Config", Logic = { M1AnimLogic = "Logic" }, Data = { Types = "Types" } },
		FindFirstChild = function()
			return nil
		end,
	}
	local config = table.clone(Config)
	config.Feel = table.clone(Config.Feel)
	config.Feel.M1Anim = table.clone(Config.Feel.M1Anim)
	config.Feel.M1Anim.Enabled = true
	local modules = { Config = config, Logic = Logic, Types = {} }
	local services = {
		ReplicatedStorage = storage,
		ContentProvider = { PreloadAsync = function() end },
		RunService = {
			IsStudio = function()
				return false
			end,
			Stepped = signal(stepped),
		},
		Players = {
			PlayerAdded = signal({}),
			GetPlayers = function()
				return {}
			end,
			GetPlayerFromCharacter = function()
				return nil
			end,
		},
	}
	local env = {
		game = {
			GetService = function(_, name)
				assert(services[name], name)
				return services[name]
			end,
		},
		workspace = world,
		require = function(name)
			assert(modules[name], name)
			return modules[name]
		end,
		Instance = {
			new = function(class)
				assert(class == "Animation")
				return {}
			end,
		},
		task = { spawn = function() end }, -- warm-up is irrelevant to the ready-track ownership controls
		warn = function(...)
			error("unexpected loader warning")
		end,
	}
	local module = luau.load(
		luau.compile(fs.readFile("src/client/Vfx/M1Anim.luau")),
		{ debugName = "M1Anim ownership control", environment = env }
	)()
	local model = { Parent = world, attributes = {} }
	local humanoid = { Health = 100 }
	local activeAnimator
	local function makeAnimator()
		local animator = { attached = true, last = nil, length = 0.32, failPlay = false }
		function animator:IsDescendantOf(target)
			return self.attached and target == model
		end
		function animator:LoadAnimation()
			local track = { Parent = nil, Length = self.length, IsPlaying = false, stops = 0, plays = 0 }
			-- This deliberate non-descendant control must be irrelevant to ownership.
			function track:IsDescendantOf()
				return false
			end
			function track:Play()
				if animator.failPlay then
					error("fixture Play failure")
				end
				self.IsPlaying = true
				self.plays += 1
			end
			function track:Stop()
				self.IsPlaying = false
				self.stops += 1
			end
			self.last = track
			return track
		end
		return animator
	end
	activeAnimator = makeAnimator()
	function humanoid:FindFirstChildOfClass(class)
		return if class == "Animator" then activeAnimator else nil
	end
	function model:FindFirstChildOfClass(class)
		return if class == "Humanoid" then humanoid else nil
	end
	function model:GetAttribute(name)
		return self.attributes[name]
	end
	module.start()
	local hero = HeroRegistry.order[1]
	return {
		api = module,
		model = model,
		humanoid = humanoid,
		animator = activeAnimator,
		play = function()
			return module.play(model, hero, hero.m1.chain[1])
		end,
		step = function()
			for _, fn in stepped do
				fn()
			end
		end,
		replace = function()
			activeAnimator.attached = false
			activeAnimator = makeAnimator()
			return activeAnimator
		end,
	}
end

cases["R434 healthy ready track with nil Parent survives eight Stepped frames"] = function()
	local f = fixture()
	assert(f.play())
	local track = f.animator.last
	assert(track.Parent == nil)
	for _ = 1, 8 do
		f.step()
		assert(f.api.isPlaying(f.model))
	end
	assert(track.plays == 1 and track.stops == 0)
end
cases["R434 Animator replacement stops old track once and new owner can play"] = function()
	local f = fixture()
	assert(f.play())
	local old = f.animator.last
	local replacement = f.replace()
	f.step()
	f.step()
	assert(old.stops == 1 and not f.api.isPlaying(f.model))
	assert(f.play())
	for _ = 1, 8 do
		f.step()
		assert(f.api.isPlaying(f.model))
	end
	assert(replacement.last.stops == 0 and old.stops == 1)
end
cases["R434 detached Animator cannot retain ownership even before next Stepped"] = function()
	local f = fixture()
	assert(f.play())
	f.animator.attached = false
	assert(not f.api.isPlaying(f.model))
	f.step()
	assert(f.animator.last.stops == 1)
end
cases["R434 natural completion clears state then replay acquires ownership"] = function()
	local f = fixture()
	assert(f.play())
	f.animator.last.IsPlaying = false
	assert(not f.api.isPlaying(f.model))
	assert(f.play())
	f.step()
	assert(f.api.isPlaying(f.model) and f.animator.last.stops == 0)
end
cases["R434 stun KO ragdoll and removal stop owned clips"] = function()
	for _, state in { "Stunned", "Ragdolled", "KO", "Removed" } do
		local f = fixture()
		assert(f.play())
		if state == "KO" then
			f.humanoid.Health = 0
		elseif state == "Removed" then
			f.model.Parent = nil
		else
			f.model.attributes[state] = true
		end
		f.step()
		f.step()
		assert(not f.api.isPlaying(f.model) and f.animator.last.stops == 1, state)
	end
end
cases["R434 cold and failed tracks never acquire playing ownership"] = function()
	for _, mode in { "cold", "failure" } do
		local f = fixture()
		if mode == "cold" then
			f.animator.length = 0
		else
			f.animator.failPlay = true
		end
		assert(not f.play())
		f.step()
		assert(not f.api.isPlaying(f.model) and f.animator.last.stops == 0, mode)
	end
end
return cases
