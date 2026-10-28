-- Author: Lead Dev's Codex. Prepared, UNRUN. Actual patched source functions with service doubles.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local cases = {}
local function extract(source, first, last)
	local a = assert(string.find(source, first, 1, true))
	local b = assert(string.find(source, last, a + #first, true))
	return string.sub(source, a, b - 1)
end
local function fixture(enabled)
	local source = fs.readFile("src/client/Controllers/SurgeCamera.luau")
	local prefs = extract(source, "local function punchPrefs()", "local function settings()")
	local punch = extract(source, "function SurgeCamera.punch(", "function SurgeCamera.play()")
	local state = { now = 10, reduced = false, amp = 1, held = false, camera = {}, bound = 0, calls = 0 }
	local envelopes = { punches = {} }
	local config = { Feel = { DashCamera = { Enabled = enabled } } }
	local logic = {
		lifeAdmit = function()
			return true
		end,
		punchAmplitude = function(p)
			return if p.held or p.reducedMotion then 0 else p.cameraMotion
		end,
		punchLength = function(p)
			return p.duration
		end,
		addPunch = function(_, now, kind, amp)
			state.calls += 1
			if amp <= 0 then
				return false
			end
			table.insert(envelopes.punches, { kind = kind, at = now, duration = 0.3 })
			return true
		end,
	}
	local api =
		luau.load(luau.compile(prefs .. punch .. "\nreturn { punch = SurgeCamera.punch, prefs = punchPrefs }"), {
			environment = {
				Config = config,
				Logic = logic,
				SurgeCamera = {},
				punches = envelopes,
				life = {},
				punchConfig = {},
				workspace = setmetatable({}, {
					__index = function()
						return state.camera
					end,
				}),
				Feel = {
					reducedShake = function()
						return state.reduced
					end,
				},
				VfxBudget = {
					tier = function()
						return "High"
					end,
					reducedEffects = function()
						return false
					end,
					reducedMotion = function()
						return state.motion == true
					end,
					cameraMotion = function()
						return state.amp
					end,
				},
				CameraFollow = {
					held = function()
						return state.held
					end,
				},
				State = { selectOpen = {
					get = function()
						return false
					end,
				} },
				os = {
					clock = function()
						return state.now
					end,
				},
				bind = function()
					state.bound += 1
				end,
			},
		})()
	state.api = api
	state.envelopes = envelopes
	state.config = config
	return state
end
cases["R449 OFF preserves overlapping dash admission and Reduced Shake behavior"] = function()
	local f = fixture(false)
	f.reduced = true
	f.api.punch("Dash")
	f.api.punch("Dash")
	assert(#f.envelopes.punches == 2 and f.bound == 2)
end
cases["R449 ON rejects new dash under Reduced Shake"] = function()
	local f = fixture(true)
	f.reduced = true
	f.api.punch("Dash")
	assert(f.calls == 0 and f.bound == 0)
end
cases["R449 ON duplicate does not restart or stack envelope"] = function()
	local f = fixture(true)
	f.api.punch("Dash")
	local first = f.envelopes.punches[1]
	f.now += 0.1
	f.api.punch("Dash")
	assert(#f.envelopes.punches == 1 and first.at == 10 and f.calls == 1)
end
cases["R449 ON expired dash permits next beat at exact boundary"] = function()
	local f = fixture(true)
	f.api.punch("Dash")
	f.now = 10.3
	f.api.punch("Dash")
	assert(f.calls == 2)
end
cases["R449 ON live Reduced Shake removes only Dash"] = function()
	local f = fixture(true)
	f.api.punch("Dash")
	f.api.punch("Heavy")
	f.api.punch("Dash")
	f.reduced = true
	f.api.prefs()
	assert(#f.envelopes.punches == 1 and f.envelopes.punches[1].kind == "Heavy")
	f.reduced = false
	f.api.prefs()
	assert(#f.envelopes.punches == 1)
end
cases["R449 ON Reduced Shake preserves non-dash admission"] = function()
	local f = fixture(true)
	f.reduced = true
	f.api.punch("Ender")
	assert(f.calls == 1 and f.bound == 1)
end
cases["R449 feature flag changes affect next admission"] = function()
	local f = fixture(false)
	f.api.punch("Dash")
	f.config.Feel.DashCamera.Enabled = true
	f.api.punch("Dash")
	assert(f.calls == 1)
	f.config.Feel.DashCamera.Enabled = false
	f.api.punch("Dash")
	assert(f.calls == 2)
end
cases["R449 existing zero motion, Reduced Motion, held and missing camera gates remain"] = function()
	for _, gate in { "zero", "reduced", "held", "camera" } do
		local f = fixture(true)
		if gate == "zero" then
			f.amp = 0
		elseif gate == "reduced" then
			f.motion = true
		elseif gate == "held" then
			f.held = true
		else
			f.camera = nil
		end
		f.api.punch("Dash")
		assert(f.bound == 0 and #f.envelopes.punches == 0)
	end
end
-- Actual Feel remove/apply functions use CFrame doubles to count writes and inverse removal.
local function rotationFixture(enabled)
	local source = fs.readFile("src/client/Vfx/Feel.luau")
	local body = extract(source, "local function removeShake()", "function Feel.start()")
	local writes = 0
	local frame = setmetatable({}, {
		__mul = function(a)
			return a
		end,
	})
	local inverse = {
		Inverse = function()
			return frame
		end,
	}
	local camera = setmetatable({ CameraType = "Custom" }, {
		__index = function(_, k)
			if k == "CFrame" then
				return frame
			end
		end,
		__newindex = function(t, k, v)
			if k == "CFrame" then
				writes += 1
			else
				rawset(t, k, v)
			end
		end,
	})
	local world = { CurrentCamera = camera }
	local api = luau.load(
		luau.compile(
			"local applied = CFrame.identity\nlocal written = nil\nlocal writtenCamera = nil\nlocal shakeUntil = 20\n"
				.. body
				.. "\nreturn { apply = applyShake, remove = removeShake, arm = function(c) written = c.CFrame writtenCamera = c applied = CFrame.identity end, deadline = function() return shakeUntil end }"
		),
		{
			environment = {
				workspace = world,
				Config = { Feel = { DashCamera = { Enabled = enabled } } },
				CFrame = {
					identity = inverse,
					Angles = function()
						return frame
					end,
				},
				Enum = { CameraType = { Custom = "Custom" } },
				os = {
					clock = function()
						return 10
					end,
				},
				VfxBudget = {
					reducedMotion = function()
						return false
					end,
					cameraMotion = function()
						return 1
					end,
				},
				FeelLogic = {
					shakeAt = function()
						return 0, 0, 0
					end,
				},
				shakeStart = 0,
				shakeNow = {},
				shakeDirection = { X = 0, Y = 0 },
			},
		}
	)()
	return api, camera, world, function()
		return writes
	end
end
cases["R449 ON never inverses a different camera with equal frame"] = function()
	local api, camera, world, count = rotationFixture(true)
	api.arm({ CFrame = camera.CFrame })
	api.remove()
	assert(count() == 0)
end
cases["R449 ON removes owned unchanged camera once"] = function()
	local api, camera, _, count = rotationFixture(true)
	api.arm(camera)
	api.remove()
	api.remove()
	assert(count() == 1)
end
cases["R449 OFF preserves old frame-equality cleanup"] = function()
	local api, camera, _, count = rotationFixture(false)
	api.arm({ CFrame = camera.CFrame })
	api.remove()
	assert(count() == 1)
end
cases["R449 ON Scriptable discards old beat and does not write"] = function()
	local api, camera, _, count = rotationFixture(true)
	camera.CameraType = "Scriptable"
	api.apply()
	assert(count() == 0 and api.deadline() == 0)
	camera.CameraType = "Custom"
	api.apply()
	assert(count() == 0)
end
cases["R449 ON ordinary Custom camera retains rotation owner"] = function()
	local api, _, _, count = rotationFixture(true)
	api.apply()
	assert(count() == 1)
end
return cases
