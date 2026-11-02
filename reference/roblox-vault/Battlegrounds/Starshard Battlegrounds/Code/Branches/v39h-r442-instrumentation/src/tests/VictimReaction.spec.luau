-- Author: Lead Dev's Codex. Prepared, UNRUN. Execute from disposable patched repo root.
-- Compile actual policy/playFlinch/applyPoses; engine render/Animator ordering stays a Studio gate.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local cases = {}
local function extract(source, first, last)
	local a = assert(string.find(source, first, 1, true))
	local b = assert(string.find(source, last, a + #first, true))
	return string.sub(source, a, b - 1)
end
local function fixture(enabled)
	local source = fs.readFile("src/client/Controllers/CombatFx.luau")
	local policy = extract(source, "-- R451: reuse the existing victim pose owner", "local function playPose(")
	local render = extract(source, "local function applyPoses(", "-- Gap 5 (Stance Spec rule 4)")
	local state = {
		now = 10,
		motion = false,
		authored = false,
		limp = false,
		samples = 0,
		cleared = 0,
		returns = 0,
		frozen = false,
		model = { Parent = {} },
		motor = { Transform = "prior" },
	}
	local poses, returning = {}, {}
	local config = { Feel = { VictimReaction = { Enabled = enabled } } }
	local shape = { snap = 0.04, hold = 0.05, recover = 0.18 }
	local api = luau.load(
		luau.compile(
			policy .. render .. "\nreturn { enabled = victimFlinchEnabled, play = playFlinch, render = applyPoses }"
		),
		{
			debugName = "R451 actual CombatFx victim owner",
			environment = {
				Config = config,
				curveConfig = { Entry = 0.06 },
				stanceConfig = { Return = 0.12 },
				VfxBudget = {
					reducedMotion = function()
						state.samples += 1
						return state.motion
					end,
				},
				PoseCurveLogic = {
					enabled = function(hero)
						return hero == "Stone" or hero == "Shield"
					end,
					flinchLength = function(s)
						return s.snap + s.hold + s.recover
					end,
					entryWindow = function()
						return 0.06
					end,
					freezeShift = function(frozen, _, dt)
						return if frozen then dt else 0
					end,
				},
				M1Anim = {
					isPlaying = function()
						return state.authored
					end,
				},
				isLimp = function()
					return state.limp
				end,
				posing = poses,
				returning = returning,
				CURVE_POSES = { FlinchLeft = {} },
				clearPose = function(model)
					state.cleared += 1
					poses[model] = nil
				end,
				findMotors = function()
					return { [state.motor] = "neutral" }, {}, nil
				end,
				entryFrom = function()
					return { [state.motor] = "rendered" }
				end,
				handBack = function(active, t)
					state.returns += 1
					state.returned = active
					state.returnAt = t
				end,
				applyReturns = function() end,
				poseFade = function()
					return 1
				end,
				Feel = {
					frozen = function()
						return state.frozen
					end,
				},
				os = {
					clock = function()
						return state.now
					end,
				},
				CFrame = {
					new = function()
						return "neutral"
					end,
				},
			},
		}
	)()
	state.api = api
	state.poses = poses
	state.returning = returning
	state.config = config
	function state.play()
		api.play(state.model, "FlinchLeft", shape)
	end
	function state.active(flinch)
		local active = {
			startedAt = 9.95,
			duration = 0.27,
			flinch = if flinch then shape else nil,
			motors = { [state.motor] = "neutral" },
			last = { [state.motor] = "last-rendered" },
		}
		poses[state.model] = active
		return active
	end
	return state
end
cases["R451 OFF keeps two-hero rollout without sampling reduced motion"] = function()
	local f = fixture(false)
	f.motion = true
	assert(f.api.enabled("Stone") and f.api.enabled("Shield"))
	assert(not f.api.enabled("Talonix") and not f.api.enabled(nil) and f.samples == 0)
end
cases["R451 ON allows known non-curve heroes and rejects missing hero"] = function()
	local f = fixture(true)
	assert(f.api.enabled("Talonix") and f.api.enabled("Stone") and not f.api.enabled(nil))
end
cases["R451 ON reduced motion gates legacy and newly eligible heroes"] = function()
	local f = fixture(true)
	f.motion = true
	assert(not f.api.enabled("Stone") and not f.api.enabled("Talonix"))
	f.play()
	assert(f.poses[f.model] == nil and f.cleared == 0)
end
cases["R451 live preference and feature changes affect next contact"] = function()
	local f = fixture(true)
	assert(f.api.enabled("Talonix"))
	f.motion = true
	assert(not f.api.enabled("Talonix"))
	f.motion = false
	assert(f.api.enabled("Talonix"))
	f.config.Feel.VictimReaction.Enabled = false
	assert(not f.api.enabled("Talonix"))
end
cases["R451 ON real playFlinch retains shape entry and duration"] = function()
	local f = fixture(true)
	f.play()
	local a = assert(f.poses[f.model])
	assert(math.abs(a.duration - 0.27) < 0.000001 and a.startedAt == 10)
	assert(a.entry[f.motor] == "rendered" and a.entryWindow == 0.06 and f.cleared == 1)
end
cases["R451 limp victim never admits a flinch"] = function()
	local f = fixture(true)
	f.limp = true
	f.play()
	assert(f.poses[f.model] == nil and f.cleared == 0)
end
cases["R451 ON authored attack keeps pose ownership"] = function()
	local f = fixture(true)
	f.authored = true
	f.play()
	assert(f.poses[f.model] == nil and f.cleared == 0)
end
cases["R451 procedural active attack priority remains"] = function()
	local f = fixture(true)
	local original = f.active(false)
	f.play()
	assert(f.poses[f.model] == original and f.cleared == 0)
end
cases["R451 replacing a flinch uses existing handover owner"] = function()
	local f = fixture(true)
	local original = f.active(true)
	f.play()
	assert(f.poses[f.model] ~= original and f.cleared == 1 and f.poses[f.model].entry[f.motor] == "rendered")
end
cases["R451 live reduced motion retires frozen flinch through handback once"] = function()
	local f = fixture(true)
	local original = f.active(true)
	f.motion = true
	f.frozen = true
	f.api.render(0, 1 / 60)
	assert(f.poses[f.model] == nil and f.returns == 1 and f.returned == original)
	assert(f.motor.Transform == "last-rendered" and f.returnAt == 10)
	f.api.render(0, 1 / 60)
	assert(f.returns == 1)
end
cases["R451 limp cleanup wins over reduced-motion stance return"] = function()
	local f = fixture(true)
	f.active(true)
	f.limp = true
	f.motion = true
	f.returning[f.motor] = {}
	f.api.render(0, 1 / 60)
	assert(
		f.poses[f.model] == nil and f.returns == 0 and f.motor.Transform == "neutral" and f.returning[f.motor] == nil
	)
end
cases["R451 OFF retains original authored coexistence and reduced-motion admission"] = function()
	local f = fixture(false)
	f.authored = true
	f.motion = true
	f.play()
	assert(f.poses[f.model] ~= nil and f.cleared == 1 and f.samples == 0)
end
return cases
