-- Author: Lead Dev's Codex. ACTUAL Feel module with fake clock/service/track doubles; UNRUN here.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local cases = {}
local function fixture(enabled, initial)
	local now, workers, delays, callbacks = 0, {}, {}, {}
	local connection = { connected = true }
	function connection:Disconnect()
		self.connected = false
	end
	local animator = {}
	local function track(speed)
		local t = { Speed = speed, IsPlaying = true }
		function t:AdjustSpeed(value)
			self.Speed = value
		end
		return t
	end
	local first = track(initial or 1.25)
	function animator:GetPlayingAnimationTracks()
		return { first }
	end
	animator.AnimationPlayed = {
		Connect = function(_, fn)
			table.insert(callbacks, fn)
			return connection
		end,
	}
	local humanoid = {
		FindFirstChildOfClass = function(_, name)
			assert(name == "Animator")
			return animator
		end,
	}
	local model = {
		Parent = {},
		FindFirstChildOfClass = function(_, name)
			assert(name == "Humanoid")
			return humanoid
		end,
	}
	local config = { Feel = { HitStopMax = 0.14, HitStopResume = { Enabled = enabled } } }
	local storage = { Shared = { Config = "Config", Logic = { FeelLogic = "Logic" } } }
	local parent = { FloorDebris = "Floor", ImpactFrames = "Impact", VfxBudget = "Budget" }
	local modules = { Config = config, Logic = {}, Floor = {}, Impact = {}, Budget = {} }
	local function resume(thread)
		local ok, err = coroutine.resume(thread)
		assert(ok, err)
	end
	local env = {
		game = {
			GetService = function(_, name)
				return if name == "ReplicatedStorage" then storage else {}
			end,
		},
		script = { Parent = parent },
		require = function(name)
			assert(modules[name], name)
			return modules[name]
		end,
		Random = {
			new = function()
				return {}
			end,
		},
		Color3 = {
			fromRGB = function()
				return {}
			end,
		},
		Vector2 = { zero = {} },
		CFrame = { identity = {} },
		os = {
			clock = function()
				return now
			end,
		},
		task = {
			spawn = function(fn)
				local thread = coroutine.create(fn)
				table.insert(workers, thread)
				resume(thread)
			end,
			wait = function()
				coroutine.yield()
			end,
			delay = function(seconds, fn)
				table.insert(delays, { at = now + seconds, fn = fn })
			end,
		},
	}
	local api = luau.load(
		luau.compile(fs.readFile("src/client/Vfx/Feel.luau")),
		{ debugName = "R444 actual Feel", environment = env }
	)()
	local f = { api = api, model = model, first = first, track = track, connection = connection, config = config }
	function f.play(t, speed)
		if speed ~= nil then
			t.Speed = speed
		end
		if connection.connected then
			for _, fn in callbacks do
				fn(t)
			end
		end
	end
	function f.tick(value)
		now = value
		for _, thread in workers do
			if coroutine.status(thread) ~= "dead" then
				resume(thread)
			end
		end
		for i = #delays, 1, -1 do
			if delays[i].at <= now then
				local item = table.remove(delays, i)
				item.fn()
			end
		end
	end
	function f.hold()
		api.hitStop(model, 0.1)
		assert(first.Speed == 0)
	end
	return f
end
cases["R444 OFF preserves legacy zero replay behavior"] = function()
	local f = fixture(false)
	f.hold()
	f.play(f.first)
	f.tick(0.11)
	assert(f.first.Speed == 0)
end
cases["R444 ON zero replay resumes original speed"] = function()
	local f = fixture(true)
	f.hold()
	f.play(f.first)
	f.play(f.first)
	f.tick(0.11)
	assert(f.first.Speed == 1.25)
end
cases["R444 ON nonzero replay supplies new resume speed"] = function()
	local f = fixture(true)
	f.hold()
	f.play(f.first, 1.8)
	assert(f.first.Speed == 0)
	f.tick(0.11)
	assert(f.first.Speed == 1.8)
end
cases["R444 ON initially paused track stays paused"] = function()
	local f = fixture(true, 0)
	f.hold()
	f.play(f.first)
	f.tick(0.11)
	assert(f.first.Speed == 0)
end
cases["R444 ON new track during hold freezes and resumes"] = function()
	local f = fixture(true)
	f.hold()
	local nextTrack = f.track(0.75)
	f.play(nextTrack)
	assert(nextTrack.Speed == 0)
	f.tick(0.11)
	assert(nextTrack.Speed == 0.75)
end
cases["R444 ON overlap extends same hold without losing resume"] = function()
	local f = fixture(true)
	f.hold()
	f.tick(0.07)
	f.api.hitStop(f.model, 0.1)
	f.play(f.first)
	f.tick(0.11)
	assert(f.first.Speed == 0 and f.api.frozen(f.model))
	f.tick(0.18)
	assert(f.first.Speed == 1.25 and not f.api.frozen(f.model))
end
cases["R444 ON external nonzero speed and stopped tracks are respected"] = function()
	local f = fixture(true)
	f.hold()
	f.first.Speed = 0.6
	f.tick(0.11)
	assert(f.first.Speed == 0.6)
	local g = fixture(true)
	g.hold()
	g.first.IsPlaying = false
	g.tick(0.11)
	assert(g.first.Speed == 0)
end
cases["R444 hold policy captured and subscription disconnected"] = function()
	local f = fixture(true)
	f.hold()
	f.config.Feel.HitStopResume.Enabled = false
	f.play(f.first)
	f.tick(0.11)
	assert(f.first.Speed == 1.25 and not f.connection.connected)
	f.play(f.first, 0.9)
	assert(f.first.Speed == 0.9)
end
cases["R444 removed model releases hold worker and listener"] = function()
	local f = fixture(true)
	f.hold()
	f.model.Parent = nil
	f.tick(0.01)
	assert(not f.connection.connected and f.first.Speed == 1.25)
end
return cases
