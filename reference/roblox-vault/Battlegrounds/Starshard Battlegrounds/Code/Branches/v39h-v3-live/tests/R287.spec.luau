--!strict
-- R287 (Codex graphics pre-review of d94fdd2) MUST FIX / SHOULD FIX closures on codex/graphics-r1:
--   * the Neon cap counts the REAL rig (R6 6 / R15 15 visible body parts + the gear actually made)
--   * HeroIntro respects Camera Motion 0 and reconciles a live Reduced Motion / Camera Motion change
--   * Highlight INSTANCES (leased + parked, enabled or not) are capped, not just the enabled ones
--   * FloorDebris holds a releasable slot only for a nonempty accepted burst and frees it on clear()
--   * the Studio-only "Play" dev hook is inside the IsStudio gate
local Config = require("../src/shared/Config")
local HeroLook = require("../src/shared/Visual/HeroLook")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local Intro = require("../src/shared/Logic/HeroIntroLogic")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local cases = {}

local function code(path: string): string
	return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
end

local function count(plan: { [number]: boolean }): number
	local n = 0
	for _ in plan do
		n += 1
	end
	return n
end

cases["Neon <= 10% of the real rig for all 15 heroes on R15 (15) and R6 (6), also counting the invisible root"] = function()
	local share = Config.Materials.NeonShare
	for _, hero in HeroRegistry.order do
		for _, body in { 15, 6 } do
			local lit = count(HeroLook.neonPlan(hero, body))
			local parts = body + #hero.gear
			expect.truthy(lit <= share * parts + 1e-9, `{hero.name} body {body}: {lit}/{parts} Neon`)
			expect.truthy(lit <= share * (parts + 1) + 1e-9, `{hero.name} body {body} + root`)
		end
		-- Storm on R6 was 2/13 (15.4%) under the fixed 15-part denominator.
		if hero.id == "Storm" then
			expect.truthy(count(HeroLook.neonPlan(hero, 6)) <= 1, "Storm R6 at most 1 Neon of 13")
		end
	end
end

cases["Neon cap only counts the gear that was made (missing anchors), and a tiny rig gets none"] = function()
	expect.equal(HeroLook.neonCap(6, 3), 0)
	expect.equal(HeroLook.neonCap(6, 4), 1)
	expect.equal(HeroLook.neonCap(15, 7), 2)
	for _, hero in HeroRegistry.order do
		local made: { [number]: boolean } = {}
		for index in hero.gear do
			if index % 2 == 1 then
				made[index] = true
			end
		end
		local plan = HeroLook.neonPlan(hero, 6, made)
		local madeCount = count(made)
		for index in plan do
			expect.truthy(made[index] == true, `{hero.name}: Neon only on made gear`)
		end
		expect.truthy(count(plan) <= Config.Materials.NeonShare * (6 + madeCount) + 1e-9, `{hero.name} subset`)
	end
	local look = code("src/shared/Visual/HeroLook.luau")
	expect.truthy(
		string.find(look, "HeroLook.neonPlan(hero, HeroLook.bodyPartCount(model), made)", 1, true) ~= nil,
		"apply plans on the real rig"
	)
	expect.truthy(string.find(look, "math.max(1, math.floor", 1, true) == nil, "no at-least-one floor")
end

cases["HeroIntro: Camera Motion 0 never pushes the camera; a live RM / CM change only ever calms the card"] = function()
	expect.truthy(Intro.plan(false, 1).push)
	expect.truthy(not Intro.plan(false, 0).push, "CM 0: no push")
	expect.truthy(Intro.plan(false, 0).slide, "CM 0 keeps the UI slide")
	expect.truthy(Intro.plan(false).push, "nil = default 1")
	local running = Intro.plan(false, 1)
	local rm = Intro.reconcile(running, true, 1)
	expect.truthy(not rm.push and not rm.slide)
	expect.equal(rm.fadeIn, 0)
	expect.equal(Intro.opacity(rm, 0.05), 1)
	local cm = Intro.reconcile(running, false, 0)
	expect.truthy(not cm.push and cm.slide)
	local back = Intro.reconcile(rm, false, 1)
	expect.truthy(not back.push and not back.slide, "never re-enables mid-card")
	local ui = code("src/client/UI/HeroIntro.luau")
	expect.truthy(string.find(ui, "Logic.plan(VfxBudget.reducedMotion(), VfxBudget.cameraMotion())", 1, true) ~= nil)
	local live = string.find(ui, "VfxBudget.onMotionChanged(function()", 1, true)
	expect.truthy(live ~= nil, "live reconcile hook")
	local block = string.sub(ui, live :: number, (live :: number) + 600)
	expect.truthy(string.find(block, "Logic.reconcile(", 1, true) ~= nil)
	expect.truthy(string.find(block, 'CameraFollow.release("intro")', 1, true) ~= nil, "releases the hold at once")
end

cases["Highlights: instances are leased only to selected requests and the constructed total is hard-capped"] = function()
	local src = code("src/client/Vfx/VfxBudget.luau")
	local _, news = string.gsub(src, 'Instance.new%("Highlight"%)', "")
	expect.equal(news, 1)
	local lease = string.find(src, "local function leaseHighlight()", 1, true)
	expect.truthy(lease ~= nil)
	local body = string.sub(src, lease :: number, (lease :: number) + 400)
	expect.truthy(string.find(body, "builtHighlights >= config.HighlightCap.High", 1, true) ~= nil, "hard cap")
	local create = string.find(body, 'Instance.new("Highlight")', 1, true) :: number
	expect.truthy((string.find(body, "builtHighlights >= config.HighlightCap.High", 1, true) :: number) < create)
	local request = string.find(src, "function VfxBudget.highlight(model", 1, true) :: number
	local reqBody = string.sub(src, request, request + 1800)
	expect.truthy(string.find(reqBody, "Instance.new", 1, true) == nil, "a request never constructs")
	expect.truthy(string.find(src, "function VfxBudget.builtHighlights()", 1, true) ~= nil)
	expect.truthy(Config.Vfx.HighlightCap.High <= 12 and Config.Vfx.HighlightCap.Low >= 8)
end

cases["FloorDebris: slot only for a nonempty burst, handed back on empty take and on clear"] = function()
	local src = code("src/client/Vfx/FloorDebris.luau")
	expect.truthy(string.find(src, "VfxBudget.claim(", 1, true) == nil, "no timed unreleasable slot")
	local claim = string.find(src, "VfxBudget.claimSlot()", 1, true) :: number
	local take = string.find(src, "Logic.take(pool, want, now, config)", 1, true) :: number
	local empty = string.find(src, "if #taken == 0 then\n\t\tVfxBudget.releaseSlot(token)", 1, true)
	expect.truthy(claim and take and claim < take, "slot checked before the pool / MinGap clock is touched")
	expect.truthy(empty ~= nil and (empty :: number) > take, "empty take releases at once")
	local clear = string.find(src, "function FloorDebris.clear()", 1, true) :: number
	local clearBody = string.sub(src, clear, clear + 200)
	expect.truthy(string.find(clearBody, "releaseBurst(token)", 1, true) ~= nil, "clear releases live bursts")
end

cases['the "Play" evidence hook is Studio-only and is the only devPlay caller'] = function()
	local main = fs.readFile("src/client/Main.client.luau")
	local gate = string.find(main, "if RunService:IsStudio() then", 1, true) :: number
	local stop = string.find(main, "\nend\n", gate, true) :: number
	local call = string.find(main, "CharacterSelect.devPlay()", 1, true) :: number
	expect.truthy(gate and call and call > gate and call < stop, "devPlay is called inside the IsStudio block")
	local _, calls = string.gsub(main, "CharacterSelect%.devPlay%(%)", "")
	expect.equal(calls, 1)
	for _, path in { "src/client/UI/Hud.luau", "src/client/UI/Shop.luau", "src/client/UI/Settings.luau" } do
		expect.truthy(string.find(fs.readFile(path), "devPlay", 1, true) == nil, path)
	end
end

return cases
