--!strict
-- Author: Lead Dev's Codex. Run with lune run tests/Policy.spec.luau in this drop.
local Policy = require("../src/server/Protection/Policy")
local config = { Enabled = false, AllowedPlaceIds = { [12] = true }, AllowedGameIds = { [34] = true } }
assert(Policy.allowed(config, 0, 0), "OFF preserves disposable Studio")
config.Enabled = true
assert(Policy.allowed(config, 12, 34), "exact authorized pair")
assert(not Policy.allowed(config, 13, 34), "copied place in allowed universe")
assert(not Policy.allowed(config, 12, 35), "allowed place in wrong universe")
assert(not Policy.allowed(config, 0, 0), "unpublished is denied ON")
config.AllowedGameIds = {}
assert(not Policy.allowed(config, 12, 34), "empty universe table denies")
print("R473 policy: 6 PASS")
