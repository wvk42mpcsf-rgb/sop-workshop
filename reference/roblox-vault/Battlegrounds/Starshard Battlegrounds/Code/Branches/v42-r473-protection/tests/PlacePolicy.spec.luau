-- R473 place protection policy (ported from Lead Dev's Codex drop): pure allowlist checks.
local Policy = require("../src/server/Protection/Policy")
local Protection = require("../src/server/Protection/Config")
local cases = {}
local function cfg()
	return { Enabled = false, AllowedPlaceIds = { [12] = true }, AllowedGameIds = { [34] = true } }
end
cases["R473 OFF preserves disposable Studio"] = function()
	assert(Policy.allowed(cfg(), 0, 0))
end
cases["R473 exact authorized pair"] = function()
	local c = cfg()
	c.Enabled = true
	assert(Policy.allowed(c, 12, 34))
end
cases["R473 copied place in allowed universe denied"] = function()
	local c = cfg()
	c.Enabled = true
	assert(not Policy.allowed(c, 13, 34))
end
cases["R473 allowed place in wrong universe denied"] = function()
	local c = cfg()
	c.Enabled = true
	assert(not Policy.allowed(c, 12, 35))
end
cases["R473 unpublished denied ON"] = function()
	local c = cfg()
	c.Enabled = true
	assert(not Policy.allowed(c, 0, 0))
end
cases["R473 empty universe table denies"] = function()
	local c = cfg()
	c.Enabled = true
	c.AllowedGameIds = {}
	assert(not Policy.allowed(c, 12, 34))
end
cases["R473 saved flags stay OFF and private pair recorded"] = function()
	assert(Protection.Enabled == false and Protection.CreditsEnabled == false, "flags must ship OFF")
	assert(Protection.AllowedPlaceIds[80233446656820] == true, "private place")
	assert(Protection.AllowedGameIds[10772660600] == true, "private universe")
	local c = table.clone(Protection) :: any
	c.Enabled = true
	assert(Policy.allowed(c, 80233446656820, 10772660600), "private pair allowed ON")
	assert(not Policy.allowed(c, 80233446656820, 1), "private place, wrong universe denied")
end
return cases
