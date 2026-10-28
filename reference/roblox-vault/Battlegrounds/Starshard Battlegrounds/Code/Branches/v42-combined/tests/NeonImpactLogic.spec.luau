-- R415 (Claude, 2026-10-24): Shared/Logic/NeonImpactLogic, the neon impact plan behind Vfx/NeonImpact.
-- v39d (Codex): run by ./check.sh; plus the contact gate (landed only, Launch only for the M1 launcher) and the flag.
local Logic = require("../src/shared/Logic/NeonImpactLogic")
local expect = require("./lib/expect")

local cases = {}

local function on(): Logic.NeonConfig
	local d = Logic.DEFAULTS
	return {
		Enabled = true,
		AccentHueShift = d.AccentHueShift,
		ReducedMotionLife = d.ReducedMotionLife,
		ReducedMotionSize = d.ReducedMotionSize,
		Styles = d.Styles,
	}
end
local HIGH = { tier = "High", reducedEffects = false, reducedMotion = false }

cases["neon: flag off by default draws nothing"] = function()
	expect.equal(Logic.DEFAULTS.Enabled, false)
	expect.equal(#Logic.plan("Ender", HIGH), 0)
end

cases["neon: Reduced Effects draws nothing even with the flag on"] = function()
	expect.equal(#Logic.plan("Ender", { tier = "High", reducedEffects = true, reducedMotion = false }, on()), 0)
end

cases["neon: High draws every piece of the style"] = function()
	expect.equal(#Logic.plan("Light", HIGH, on()), 2)
	expect.equal(#Logic.plan("Ender", HIGH, on()), 4)
	expect.equal(#Logic.plan("Launch", HIGH, on()), 3)
	expect.equal(#Logic.plan("Slam", HIGH, on()), 4)
end

cases["neon: Low keeps the first piece and the core only"] = function()
	local low = { tier = "Low", reducedEffects = false, reducedMotion = false }
	local ender = Logic.plan("Ender", low, on())
	expect.equal(#ender, 2)
	expect.equal(ender[1].kind, "ring")
	expect.equal(ender[2].kind, "core")
end

cases["neon: Reduced Motion has no growth, a shorter life and no pillar"] = function()
	local rm = { tier = "High", reducedEffects = false, reducedMotion = true }
	local cfg = on()
	for _, piece in Logic.plan("Ender", rm, cfg) do
		expect.equal(piece.r0, piece.r1, "fixed size under Reduced Motion")
	end
	local launch = Logic.plan("Launch", rm, cfg)
	for _, piece in launch do
		expect.truthy(piece.kind ~= "pillar", "no pillar under Reduced Motion")
	end
	local full = Logic.plan("Light", HIGH, cfg)
	local reduced = Logic.plan("Light", rm, cfg)
	expect.truthy(reduced[1].life < full[1].life, "shorter life")
end

cases["neon: plan never edits the config's pieces"] = function()
	local cfg = on()
	local before = cfg.Styles.Ender[1].r0
	Logic.plan("Ender", { tier = "High", reducedEffects = false, reducedMotion = true }, cfg)
	expect.equal(cfg.Styles.Ender[1].r0, before)
end

cases["neon: burstLife covers the slowest delayed piece"] = function()
	local pieces = Logic.plan("Ender", HIGH, on())
	expect.truthy(math.abs(Logic.burstLife(pieces) - 0.3) < 1e-9, "the ground ring: 0.02 delay + 0.28 life")
	expect.equal(Logic.burstLife({}), 0)
end

cases["neon: styleFor: slam and launcher tags win over the weight"] = function()
	expect.equal(Logic.styleFor("Ender", false, true), "Slam")
	expect.equal(Logic.styleFor("Ender", true, false), "Launch")
	expect.equal(Logic.styleFor("Ender"), "Ender")
	expect.equal(Logic.styleFor("Heavy"), "Heavy")
	expect.equal(Logic.styleFor("Light"), "Light")
	expect.equal(Logic.styleFor("anything else"), "Light")
end

cases["neon: every piece stays small and short (phone-safe)"] = function()
	for _, style in { "Light", "Heavy", "Ender", "Launch", "Slam" } do
		for _, piece in Logic.plan(style :: any, HIGH, on()) do
			expect.truthy(piece.delay + piece.life <= 0.35, `{style} {piece.kind} ends by 0.35 s`)
			if piece.kind ~= "pillar" then
				expect.truthy(piece.r1 <= 6, `{style} {piece.kind} radius <= 6 studs`)
			end
		end
	end
end

cases["neon: accent hue wraps"] = function()
	expect.truthy(math.abs(Logic.accentHue(0.8, 0.45) - 0.25) < 1e-9)
	expect.truthy(math.abs(Logic.accentHue(0.1, 0.45) - 0.55) < 1e-9)
end

function cases.contactGate()
	expect.equal(Logic.styleForContact(0, "Light", false, false), "Light", "a landed light hit")
	for _, kind in { 1, 2, 3, 4, 5 } do
		expect.equal(
			Logic.styleForContact(kind, "Heavy", false, false),
			nil,
			`kind {kind} (blocked / parried / ...) draws nothing`
		)
	end
	expect.truthy(Logic.styleForContact(0, "Heavy", false, false) ~= "Launch", "a finisher with lift is not a Launch")
	expect.equal(Logic.styleForContact(0, "Heavy", true, false), "Launch", "the M1 launcher")
	expect.equal(Logic.styleForContact(0, "Heavy", false, true), "Slam", "the downslam")
end

function cases.flag()
	local Config = require("../src/shared/Config")
	expect.equal(Config.Feel.NeonImpact.Enabled, true, "v39h: on for the private test place build")
	expect.equal(Logic.active(false, nil), false, "off")
	expect.equal(Logic.active(false, true), true, "attribute on")
	expect.equal(Logic.active(false, "true"), false, "string is not true")
	expect.equal(Logic.active(true, nil), true, "flag on")
end

return cases
