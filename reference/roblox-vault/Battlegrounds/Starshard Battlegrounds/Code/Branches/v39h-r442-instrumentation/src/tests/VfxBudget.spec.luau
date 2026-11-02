-- Client VFX budget (Lead Dev's Codex vfx-budget drop, R139): its five case-table specs ported to this runner and
-- pointed at Config.Vfx and the existing GraphicsTier budgets, plus review cases for cap ordering, pool release
-- and Reduced Effects.
local Config = require("../src/shared/Config")
local GraphicsTier = require("../src/shared/Logic/GraphicsTier")
local Logic = require("../src/shared/Logic/VfxBudgetLogic")
local expect = require("./lib/expect")

local vfx = Config.Vfx :: Logic.VfxConfig
local tier = GraphicsTier.budget
local cases = {}

-- ───────── the drop's five cases (quality 1-10 -> GraphicsTier tiers) ─────────

cases["drop: phone highlight pool stays within the 8 to 12 target"] = function()
	expect.equal(Logic.highlightCap(GraphicsTier.pick(2, false, 1080), false, vfx), 8)
	expect.equal(Logic.highlightCap(GraphicsTier.pick(5, false, 1080), false, vfx), 10)
	expect.equal(Logic.highlightCap(GraphicsTier.pick(9, false, 1080), false, vfx), 12)
	expect.equal(Logic.highlightCap(GraphicsTier.pick(nil, true, 400), false, vfx), 8) -- Automatic small phone
end

cases["drop: local target wins highlight slot before distance and priority"] = function()
	local selected = Logic.selectHighlights({
		{ target = "far", distance = 90, priority = 10 },
		{ target = "local", distance = 200, priority = 0, isLocalTarget = true },
		{ target = "near", distance = 5, priority = 1 },
	}, Logic.highlightCap("Low", false, vfx))
	expect.equal(selected[1].target, "local")
	expect.equal(#selected, 3)
end

cases["drop: emitter rates cap at 100 and scale down for low quality"] = function()
	expect.equal(Logic.emitterRate(140, tier.High.particleScale, false, vfx), 100)
	expect.equal(Logic.emitterRate(100, tier.Low.particleScale, false, vfx), 30)
	expect.equal(Logic.emitterRate(100, tier.Medium.particleScale, false, vfx), 60)
end

cases["drop: reduced effects trims particles, highlights, and shadows"] = function()
	expect.equal(Logic.emitterRate(100, tier.High.particleScale, true, vfx), 10)
	expect.equal(Logic.highlightCap("High", true, vfx), 1)
	expect.equal(Logic.shadowsEnabled(tier.High.shadows, true), false)
end

cases["drop: shadows remain off below quality four"] = function()
	expect.equal(Logic.shadowsEnabled(tier[GraphicsTier.pick(3, false, 1080)].shadows, false), false)
	expect.equal(Logic.shadowsEnabled(tier.High.shadows, false), true)
end

-- ───────── review: no double scaling against GraphicsTier ─────────

cases["review: particleScale is applied once (no drop 0.35/0.65 on top of GraphicsTier 0.3/0.6)"] = function()
	for _, name in { "Low", "Medium", "High" } do
		local scale = tier[name].particleScale
		expect.equal(Logic.emitterRate(12, scale, false, vfx), math.floor(12 * scale + 0.5), name)
	end
	expect.equal(Logic.emitterRate(0 / 0, 1, false, vfx), 0)
	expect.equal(Logic.emitterRate(-5, 1, false, vfx), 0)
end

cases["review: bursts keep their floor normally and drop to 10% under Reduced Effects"] = function()
	expect.equal(Logic.burstCount(12, 1, tier.Low.particleScale, false, vfx), 3)
	expect.equal(Logic.burstCount(2, 1, tier.Low.particleScale, false, vfx), 1)
	expect.equal(Logic.burstCount(40, 8, tier.High.particleScale, false, vfx), 40)
	expect.equal(Logic.burstCount(40, 8, tier.High.particleScale, true, vfx), 4)
	expect.equal(Logic.burstCount(12, 1, tier.Low.particleScale, true, vfx), 0)
end

cases["review: Medium keeps GraphicsTier's shadows-off (one shadow policy, not two)"] = function()
	expect.equal(Logic.shadowsEnabled(tier.Medium.shadows, false), tier.Medium.shadows)
end

-- ───────── review: cap ordering ─────────

cases["review: highlight order is local target, priority, distance, newest; cap trims the tail"] = function()
	local selected = Logic.selectHighlights({
		{ target = "old-near", distance = 10, requestedAt = 1 },
		{ target = "vip", distance = 80, priority = 5 },
		{ target = "new-near", distance = 10, requestedAt = 2 },
		{ target = "local", distance = 300, isLocalTarget = true },
		{ target = "far", distance = 60 },
	}, 4)
	expect.equal(#selected, 4)
	expect.equal(selected[1].target, "local")
	expect.equal(selected[2].target, "vip")
	expect.equal(selected[3].target, "new-near")
	expect.equal(selected[4].target, "old-near")
end

cases["review: mixed nil / false / 0 fields sort consistently (drop comparator could throw)"] = function()
	local requests = {}
	for i = 1, 40 do
		table.insert(requests, {
			target = i,
			isLocalTarget = if i % 3 == 0 then false else nil,
			priority = if i % 2 == 0 then 0 else nil,
			distance = if i % 5 == 0 then 0 / 0 else nil,
		})
	end
	local selected = Logic.selectHighlights(requests, 12)
	expect.equal(#selected, 12)
	expect.equal(#Logic.selectHighlights(requests, 0), 0)
	expect.equal(#Logic.selectHighlights({}, 12), 0)
end

cases["review: every tier's cap holds with more requests than slots"] = function()
	local requests = {}
	for i = 1, 30 do
		table.insert(requests, { target = i, distance = i })
	end
	for name, cap in { Low = 8, Medium = 10, High = 12 } do
		local selected = Logic.selectHighlights(requests, Logic.highlightCap(name, false, vfx))
		expect.equal(#selected, cap, name)
		expect.equal(selected[1].target, 1, name)
		expect.equal(selected[cap].target, cap, name)
	end
	expect.equal(Logic.highlightCap("Bogus", false, vfx), 8)
end

-- ───────── review: pool release ─────────

cases["review: a stale lifetime timer can't release a reused pooled effect"] = function()
	local pool = Logic.newPool(16)
	local template, beam = {}, {}
	local first = Logic.checkout(pool, template, beam)
	expect.equal(Logic.checkin(pool, beam, first, true), "pooled")
	expect.equal(Logic.take(pool, template), beam)
	local second = Logic.checkout(pool, template, beam)
	expect.equal(Logic.checkin(pool, beam, first, true), "stale") -- the first checkout's timer fires late
	expect.truthy(Logic.isOut(pool, beam, second))
	expect.equal(Logic.checkin(pool, beam, second, true), "pooled")
	expect.equal(Logic.checkin(pool, beam, second, true), "stale") -- double release is a no-op
	expect.equal(Logic.idleCount(pool, template), 1)
end

cases["review: pools are per template, never handing one template's effect to another"] = function()
	local pool = Logic.newPool(16)
	local wide, thin, item = {}, {}, {}
	Logic.checkin(pool, item, Logic.checkout(pool, wide, item), true)
	expect.equal(Logic.take(pool, thin), nil)
	expect.equal(Logic.take(pool, wide), item)
end

cases["review: dead effects are destroyed, never pooled, and the idle list stops at PoolMax"] = function()
	local pool = Logic.newPool(vfx.PoolMax)
	local template = {}
	local dead = {}
	expect.equal(Logic.checkin(pool, dead, Logic.checkout(pool, template, dead), false), "destroy")
	expect.equal(Logic.idleCount(pool, template), 0)
	local verdicts = { pooled = 0, destroy = 0 }
	for _ = 1, vfx.PoolMax + 4 do
		local item = {}
		local token = Logic.checkout(pool, template, item)
		local verdict = Logic.checkin(pool, item, token, true)
		verdicts[verdict] += 1
	end
	expect.equal(verdicts.pooled, vfx.PoolMax)
	expect.equal(verdicts.destroy, 4)
	expect.equal(Logic.outCount(pool), 0)
end

-- ───────── review: Reduced Effects ─────────

cases["review: Reduced Effects keeps exactly the local target's highlight"] = function()
	local selected = Logic.selectHighlights({
		{ target = "near", distance = 1, priority = 9 },
		{ target = "local", distance = 50, isLocalTarget = true },
	}, Logic.highlightCap("High", true, vfx))
	expect.equal(#selected, 1)
	expect.equal(selected[1].target, "local")
end

cases["review: Reduced Effects and the tier cap both refuse new effect slots"] = function()
	expect.equal(Logic.canClaim(0, tier.High.maxActiveFx, true), false)
	expect.equal(Logic.canClaim(tier.Low.maxActiveFx - 1, tier.Low.maxActiveFx, false), true)
	expect.equal(Logic.canClaim(tier.Low.maxActiveFx, tier.Low.maxActiveFx, false), false)
end

-- R142 (R171 follow-up): combat Highlights never show through walls. VfxBudget.highlight is the only place src/
-- creates a Highlight, it sets DepthMode Occluded, and no Highlight anywhere uses DepthMode AlwaysOnTop.
-- (BillboardGui.AlwaysOnTop on the damage numbers is unrelated.)
cases["R142: combat Highlights are created only by VfxBudget.highlight, with DepthMode Occluded"] = function()
	local fs = require("@lune/fs")
	local function walk(dir: string, out: { string }): { string }
		for _, name in fs.readDir(dir) do
			local path = `{dir}/{name}`
			if fs.isDir(path) then
				walk(path, out)
			elseif string.match(name, "%.luau$") then
				table.insert(out, path)
			end
		end
		return out
	end
	local creators = {}
	for _, path in walk("src", {}) do
		local code = string.gsub(fs.readFile(path), "%-%-[^\n]*", "")
		if string.find(code, 'Instance.new("Highlight")', 1, true) then
			table.insert(creators, path)
		end
		expect.equal(
			string.find(code, "HighlightDepthMode.AlwaysOnTop", 1, true),
			nil,
			`{path} draws a Highlight through walls`
		)
	end
	expect.equal(#creators, 1, `Highlight creators: {table.concat(creators, ", ")}`)
	expect.equal(creators[1], "src/client/Vfx/VfxBudget.luau")
	local budget = fs.readFile("src/client/Vfx/VfxBudget.luau")
	-- R287: the one constructor moved into leaseHighlight (instances are leased by the selection, not per request).
	assert(string.find(budget, "function VfxBudget.highlight(", 1, true), "VfxBudget.highlight exists")
	local body = string.match(budget, "local function leaseHighlight%(.-\nend\n")
	assert(body, "leaseHighlight exists")
	expect.truthy(string.find(body, "DepthMode = Enum.HighlightDepthMode.Occluded", 1, true), "Occluded")
end

cases["R178 review: the Surge world flash follows Reduced Effects and Flashing Lights"] = function()
	expect.equal(Logic.worldFlashMode(false, true), "flash")
	expect.equal(Logic.worldFlashMode(false, false), "steady", "Flashing Lights off keeps a steady cue")
	expect.equal(Logic.worldFlashMode(true, true), "none", "Reduced Effects drops the decorative flash")
	expect.equal(Logic.worldFlashMode(true, false), "none")
end

cases["R178 review: CombatFx routes the SurgeCinematic flash through worldFlashMode"] = function()
	local fs = require("@lune/fs")
	local code = fs.readFile("src/client/Controllers/CombatFx.luau")
	local _, e = string.find(code, "Net.SurgeCinematic.On(", 1, true)
	assert(e, "SurgeCinematic handler exists")
	local body = string.sub(code, e, e + 900)
	local modeAt = string.find(body, "local mode = VfxBudget.worldFlashMode()", 1, true)
	local gateAt = string.find(body, 'if mode == "flash" then', 1, true)
	local flashAt = string.find(body, "flash(model:GetPivot().Position", 1, true)
	assert(modeAt and gateAt and flashAt, "mode, gate and flash are all in the handler")
	expect.truthy(modeAt < gateAt and gateAt < flashAt, "the size-14 flash only plays behind the gate")
	expect.truthy(string.find(body, "steadyGlow(", 1, true), "Flashing Lights off has a steady fallback")
end

cases["R345 perf: every per-hit / per-shot flash ball claims a VfxBudget slot (Surge flash stays behind worldFlashMode)"] = function()
	local fs = require("@lune/fs")
	local code = fs.readFile("src/client/Controllers/CombatFx.luau")
	local function gated(anchor: string)
		local at = string.find(code, anchor, 1, true)
		assert(at, `{anchor} exists`)
		local before = string.sub(code, math.max(1, at - 160), at)
		-- codex/fx-cull: the claim now follows the relevance check in the same condition
		expect.truthy(string.find(before, "VfxBudget.claim(", 1, true), `{anchor} sits behind VfxBudget.claim`)
	end
	-- R447: the HitFx contact ball now renders inside contactFlash; every renderer call there sits behind a claim.
	expect.truthy(string.find(code, "contactFlash(data.Position, color, big)", 1, true), "HitFx uses contactFlash")
	local cfAt = assert(string.find(code, "local function contactFlash(", 1, true))
	local cfEnd = assert(string.find(code, "\nend\n", cfAt, true))
	local cf = string.sub(code, cfAt, cfEnd)
	local renders = 0
	for _, anchor in { "flash(position, color, size, duration)", "steadyGlow(position, color, size * 0.5, duration)" } do
		local from = 1
		while true do
			local at = string.find(cf, anchor, from, true)
			if not at then
				break
			end
			renders += 1
			local claimAt = string.find(string.sub(cf, 1, at), "VfxBudget.claim(", 1, true)
			expect.truthy(claimAt, `{anchor} sits behind VfxBudget.claim`)
			from = at + 1
		end
	end
	expect.equal(renders, 3, "OFF flash, ON flash and ON steady fallback")
	gated("flash(data.Position, shot.part.Color, 3, 0.2)")
	-- Under Reduced Effects claim() is always false, so no per-hit Neon ball is built at all.
	expect.equal(Logic.canClaim(0, 24, true), false, "Reduced Effects: no claim")
	expect.equal(Logic.canClaim(24, 24, false), false, "Low tier cap reached: no claim")
	expect.equal(Logic.canClaim(23, 24, false), true, "under the cap: claim")
end

return cases
