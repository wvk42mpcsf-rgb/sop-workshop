-- Author: Lead Dev's Codex. Prepared, UNRUN. Compile the actual source helper, never a rewritten policy.
-- Run from the disposable repo root after applying the patch. Full controller/engine checks are separate.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local cases = {}
local function fixture(enabled, mode, reducedMotion, admitted)
	local source = fs.readFile("src/client/Controllers/CombatFx.luau")
	local first = assert(string.find(source, "-- R447: optional contact feedback", 1, true))
	local last = assert(string.find(source, "local function shockRing", first, true))
	local config = { Feel = { ContactFeedback = { Enabled = enabled } } }
	local state = {
		mode = mode,
		reducedMotion = reducedMotion,
		admitted = admitted ~= false,
		claims = {},
		renders = {},
		policyCalls = 0,
	}
	local budget = {
		claim = function(life)
			table.insert(state.claims, life)
			return state.admitted
		end,
		worldFlashMode = function()
			state.policyCalls += 1
			return state.mode
		end,
		reducedMotion = function()
			return state.reducedMotion
		end,
	}
	local function renderer(kind)
		return function(position, color, size, duration)
			table.insert(
				state.renders,
				{ kind = kind, position = position, color = color, size = size, duration = duration }
			)
		end
	end
	local fn = luau.load(luau.compile(string.sub(source, first, last - 1) .. "\nreturn contactFlash\n"), {
		debugName = "R447 actual CombatFx contactFlash",
		environment = {
			Config = config,
			VfxBudget = budget,
			flash = renderer("flash"),
			steadyGlow = renderer("steady"),
		},
	})()
	state.config = config
	function state.hit(big)
		fn("contact-position", "server-hit-color", big == true)
	end
	return state
end
cases["R447 OFF preserves original flash without sampling optional policy"] = function()
	local f = fixture(false, "none", true)
	f.hit()
	assert(#f.renders == 1 and f.renders[1].kind == "flash" and f.policyCalls == 0)
	assert(f.claims[1] == 0.22 and f.renders[1].size == 3.5)
end
cases["R447 OFF respects denied original slot"] = function()
	local f = fixture(false, "flash", false, false)
	f.hit()
	assert(#f.renders == 0 and #f.claims == 1 and f.policyCalls == 0)
end
cases["R447 ON ordinary contact keeps original allowed flash"] = function()
	local f = fixture(true, "flash", false)
	f.hit()
	assert(#f.renders == 1 and f.renders[1].kind == "flash" and f.renders[1].size == 3.5)
end
cases["R447 ON flashing disabled keeps a dim confirmation"] = function()
	local f = fixture(true, "steady", false)
	f.hit()
	assert(#f.renders == 1 and f.renders[1].kind == "steady" and f.renders[1].size == 1.75)
end
cases["R447 ON reduced motion replaces expansion"] = function()
	local f = fixture(true, "flash", true)
	f.hit(true)
	assert(#f.renders == 1 and f.renders[1].kind == "steady" and f.renders[1].size == 3)
end
cases["R447 ON reduced effects admits no decorative contact ball"] = function()
	local f = fixture(true, "none", false)
	f.hit()
	assert(#f.renders == 0 and #f.claims == 0 and f.policyCalls == 1)
end
cases["R447 ON full budget drops both rendering alternatives"] = function()
	for _, mode in { "flash", "steady" } do
		local f = fixture(true, mode, false, false)
		f.hit()
		assert(#f.renders == 0 and #f.claims == 1)
	end
end
cases["R447 ON large contact preserves identity and brief life"] = function()
	local f = fixture(true, "flash", false)
	f.hit(true)
	local r = f.renders[1]
	assert(r.size == 6 and r.duration == 0.22 and r.position == "contact-position" and r.color == "server-hit-color")
	assert(#f.renders == 1 and #f.claims == 1)
end
cases["R447 ON budget covers full retained part life"] = function()
	for _, mode in { "flash", "steady" } do
		local f = fixture(true, mode, false)
		f.hit()
		assert(math.abs(f.claims[1] - 0.27) < 0.000001 and #f.claims == 1)
	end
end
cases["R447 live preferences and feature flag affect next contact"] = function()
	local f = fixture(true, "flash", false)
	f.hit()
	f.mode = "steady"
	f.hit()
	f.mode = "none"
	f.hit()
	assert(#f.renders == 2 and f.renders[1].kind == "flash" and f.renders[2].kind == "steady")
	f.config.Feel.ContactFeedback.Enabled = false
	f.hit()
	assert(#f.renders == 3 and f.renders[3].kind == "flash" and f.policyCalls == 3)
end
return cases
