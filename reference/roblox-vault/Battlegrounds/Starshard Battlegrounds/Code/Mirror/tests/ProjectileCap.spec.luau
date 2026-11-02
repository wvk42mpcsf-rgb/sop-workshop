-- R178 projectile flight VFX cap (Lead Dev's Codex projectile-vfx-cap drop): the per-tier phone/PC caps, the
-- ranking (the local player's own shot is kept last), the bounded ledger, release idempotency, Reduced Effects,
-- the Flashing Lights / auras light gates, and release-before-acquire never exceeding a cap. Pure VfxBudgetLogic.
local Config = require("../src/shared/Config")
local GraphicsTier = require("../src/shared/Logic/GraphicsTier")
local Logic = require("../src/shared/Logic/VfxBudgetLogic")
local expect = require("./lib/expect")

local vfx = Config.Vfx :: Logic.VfxConfig
local cases = {}

local ME = 1001

local function sample(overrides: { [string]: any }?): Logic.FlightSample
	local s: Logic.FlightSample = { now = 0, localUserId = ME, hasCamera = true, maxDistance = 240 }
	for k, v in overrides or {} do
		(s :: any)[k] = v
	end
	return s
end

local function shot(key: number, owner: number?, onScreen: boolean, distance: number): Logic.FlightCandidate
	return { key = key, seq = key, ownerUserId = owner, expiresAt = 10, onScreen = onScreen, distance = distance }
end

local function count(set: { [number]: boolean }): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end

local function cap(tier: string, phone: boolean): Logic.FlightCap
	return Logic.flightCap(tier, phone, false, GraphicsTier.budget[tier].auras, true, vfx)
end

-- ───────── caps per tier ─────────

cases["cap: phone tiers are 4/0, 6/1, 8/2 and PC tiers 6/0, 10/2, 16/4 (trails / lights)"] = function()
	local want = {
		{ "Low", true, 4, 0 },
		{ "Medium", true, 6, 1 },
		{ "High", true, 8, 2 },
		{ "Low", false, 6, 0 },
		{ "Medium", false, 10, 2 },
		{ "High", false, 16, 4 },
	}
	for _, w in want do
		local c = cap(w[1], w[2])
		expect.equal(c.trails, w[3], `{w[1]} phone={w[2]} trails`)
		expect.equal(c.lights, w[4], `{w[1]} phone={w[2]} lights`)
	end
end

cases["cap: 0, cap and cap+1 shots never hold more than the cap on any tier"] = function()
	for _, tier in { "Low", "Medium", "High" } do
		for _, phone in { true, false } do
			local c = cap(tier, phone)
			for _, n in { 0, c.trails, c.trails + 1, 129 } do
				local list = {}
				for i = 1, n do
					table.insert(list, shot(i, i, true, i))
				end
				local sel = Logic.selectFlight(list, c, sample())
				expect.equal(count(sel.trails), math.min(n, c.trails), `{tier} {phone} {n} trails`)
				expect.equal(count(sel.lights), math.min(n, c.lights), `{tier} {phone} {n} lights`)
			end
		end
	end
end

cases["cap: touch devices use the phone table and the shorter distance"] = function()
	expect.equal(Logic.flightDistance(true, vfx), 160)
	expect.equal(Logic.flightDistance(false, vfx), 240)
	expect.equal(Logic.flightCap(GraphicsTier.pick(nil, true, 400), true, false, true, true, vfx).trails, 4)
end

-- ───────── Reduced Effects and light gates ─────────

cases["reduced: Reduced Effects means 0 trails and 0 lights on every tier"] = function()
	for _, tier in { "Low", "Medium", "High" } do
		for _, phone in { true, false } do
			local c = Logic.flightCap(tier, phone, true, true, true, vfx)
			expect.equal(c.trails, 0)
			expect.equal(c.lights, 0)
			local sel = Logic.selectFlight({ shot(1, ME, true, 5) }, c, sample())
			expect.equal(count(sel.trails), 0)
		end
	end
end

cases["lights: Flashing Lights off or auras off means no flight lights, trails stay"] = function()
	local off = Logic.flightCap("High", false, false, true, false, vfx)
	expect.equal(off.lights, 0)
	expect.equal(off.trails, 16)
	local noAuras = Logic.flightCap("High", false, false, false, true, vfx)
	expect.equal(noAuras.lights, 0)
	expect.equal(noAuras.trails, 16)
end

cases["lights: lights are always a subset of trails, on the best-ranked shots"] = function()
	local list = {}
	for i = 1, 12 do
		table.insert(list, shot(i, i + 50, i % 2 == 0, i * 3))
	end
	local sel = Logic.selectFlight(list, { trails = 3, lights = 5 }, sample())
	expect.equal(count(sel.trails), 3)
	expect.equal(count(sel.lights), 3, "lights clamp to trails")
	for key in sel.lights do
		expect.truthy(sel.trails[key], `light {key} has a trail`)
	end
	expect.truthy(sel.lights[sel.order[1]])
end

-- ───────── drop priority ─────────

cases["priority: the local player's visible shot is kept last when the cap bites"] = function()
	local list = {}
	for i = 1, 30 do
		table.insert(list, shot(i, 2000 + i, true, 1)) -- 30 nearer enemy shots on screen
	end
	table.insert(list, shot(99, ME, true, 200)) -- my shot, far away and the newest
	for _, tier in { "Low", "Medium", "High" } do
		for _, phone in { true, false } do
			local c = cap(tier, phone)
			local sel = Logic.selectFlight(list, c, sample())
			expect.truthy(sel.trails[99], `{tier} phone={phone}: my shot keeps its trail`)
			expect.equal(sel.order[1], 99)
			if c.lights > 0 then
				expect.truthy(sel.lights[99], `{tier} phone={phone}: and its light`)
			end
		end
	end
end

cases["priority: groups rank own visible, other visible, own off-screen, other off-screen"] = function()
	local list = {
		shot(1, 2001, false, 1), -- other off-screen
		shot(2, ME, false, 1), -- own off-screen
		shot(3, 2002, true, 50), -- other on screen
		shot(4, ME, true, 100), -- own on screen
	}
	local sel = Logic.selectFlight(list, { trails = 4, lights = 0 }, sample())
	expect.equal(table.concat(sel.order :: { any }, ","), "4,3,2,1")
end

cases["priority: within a group nearer first, then older, then generation"] = function()
	local a = shot(5, 2001, true, 10)
	local b = shot(3, 2002, true, 10)
	local c = shot(9, 2003, true, 4)
	local sel = Logic.selectFlight({ a, b, c }, { trails = 3, lights = 0 }, sample())
	expect.equal(table.concat(sel.order :: { any }, ","), "9,3,5")
	local tie = { shot(2, 2001, true, 10), shot(1, 2001, true, 10) }
	tie[1].seq, tie[2].seq = 1, 1
	expect.equal(Logic.selectFlight(tie, { trails = 1, lights = 0 }, sample()).order[1], 1)
end

cases["priority: unknown owners (nil / 0) are never local, even with no local player"] = function()
	expect.truthy(not Logic.isLocalShot(shot(1, 0, true, 1), ME))
	expect.truthy(not Logic.isLocalShot(shot(1, nil, true, 1), ME))
	expect.truthy(not Logic.isLocalShot(shot(1, 0, true, 1), 0), "0 == 0 is not ownership")
	expect.truthy(Logic.isLocalShot(shot(1, ME, true, 1), ME))
	expect.equal(Logic.flightGroup(shot(1, 0, true, 1), 0), 2)
end

cases["priority: behind the camera counts as off-screen"] = function()
	local behind = shot(1, ME, false, 2)
	local front = shot(2, 2001, true, 100)
	expect.equal(Logic.selectFlight({ behind, front }, { trails = 1, lights = 0 }, sample()).order[1], 2)
end

-- ───────── eligibility ─────────

cases["eligible: no camera, NaN / inf distance, expired, broken or too far gets no extras"] = function()
	local c = { trails = 16, lights = 4 }
	expect.equal(count(Logic.selectFlight({ shot(1, ME, true, 5) }, c, sample({ hasCamera = false })).trails), 0)
	expect.equal(count(Logic.selectFlight({ shot(1, ME, true, 0 / 0) }, c, sample()).trails), 0)
	expect.equal(count(Logic.selectFlight({ shot(1, ME, true, math.huge) }, c, sample()).trails), 0)
	expect.equal(count(Logic.selectFlight({ shot(1, ME, true, 241) }, c, sample()).trails), 0)
	expect.equal(count(Logic.selectFlight({ shot(1, ME, true, 161) }, c, sample({ maxDistance = 160 })).trails), 0)
	expect.equal(count(Logic.selectFlight({ shot(1, ME, true, 5) }, c, sample({ now = 10 })).trails), 0)
	local broken = shot(1, ME, true, 5)
	broken.broken = true
	local sel = Logic.selectFlight({ broken, shot(2, 2001, true, 9) }, { trails = 1, lights = 1 }, sample())
	expect.truthy(sel.trails[2] and not sel.trails[1], "a broken candidate hands its slot on")
end

-- ───────── ledger ─────────

cases["ledger: bounded at 128; overflow replaces the lowest only when the newcomer outranks it"] = function()
	expect.equal(vfx.FlightCandidateMax, 128)
	local ledger = Logic.newFlightLedger(vfx.FlightCandidateMax)
	local s = sample()
	for i = 1, 128 do
		expect.truthy(
			Logic.admitFlight(ledger, { ownerUserId = 2001, expiresAt = 5, onScreen = false, distance = i }, s)
		)
	end
	expect.equal(ledger.count, 128)
	local key, evicted =
		Logic.admitFlight(ledger, { ownerUserId = 2001, expiresAt = 5, onScreen = false, distance = 500 }, s)
	expect.equal(key, nil, "a worse newcomer is refused")
	expect.equal(evicted, nil)
	local mine, gone =
		Logic.admitFlight(ledger, { ownerUserId = ME, expiresAt = 5, onScreen = true, distance = 200 }, s)
	expect.truthy(mine, "my shot gets in")
	expect.equal(gone, 128, "the farthest off-screen enemy shot left")
	expect.equal(ledger.count, 128)
	expect.truthy(ledger.entries[mine :: number])
end

cases["ledger: expired or non-finite requests are rejected"] = function()
	local ledger = Logic.newFlightLedger(8)
	local s = sample({ now = 3 })
	expect.equal(Logic.admitFlight(ledger, { ownerUserId = ME, expiresAt = 3, onScreen = true, distance = 1 }, s), nil)
	expect.equal(
		Logic.admitFlight(ledger, { ownerUserId = ME, expiresAt = 9, onScreen = true, distance = 0 / 0 }, s),
		nil
	)
	expect.equal(ledger.count, 0)
end

cases["cleanup: removing a shot frees its place exactly once and keys are never reused"] = function()
	local ledger = Logic.newFlightLedger(2)
	local s = sample()
	local a = Logic.admitFlight(ledger, { ownerUserId = 1, expiresAt = 5, onScreen = true, distance = 1 }, s) :: number
	local b = Logic.admitFlight(ledger, { ownerUserId = 1, expiresAt = 5, onScreen = true, distance = 1 }, s) :: number
	expect.truthy(Logic.removeFlight(ledger, a))
	expect.truthy(not Logic.removeFlight(ledger, a), "End + timeout + Destroying: only the first counts")
	expect.equal(ledger.count, 1)
	local c = Logic.admitFlight(ledger, { ownerUserId = 1, expiresAt = 5, onScreen = true, distance = 1 }, s) :: number
	expect.truthy(c ~= a and c ~= b, "a new shot never reuses an old generation")
	expect.truthy(not Logic.removeFlight(ledger, a), "a stale release can't free the newer shot")
	expect.equal(ledger.count, 2)
end

cases["cleanup: a released shot's trail goes to the next candidate (release, then acquire)"] = function()
	local c = { trails = 2, lights = 1 }
	local list = { shot(1, 2001, true, 1), shot(2, 2002, true, 2), shot(3, 2003, true, 3) }
	local held: Logic.FlightHeld = {}
	local function apply(plan: Logic.FlightPlan)
		local trails, lights = 0, 0
		for _, h in held do
			trails += if h.trail then 1 else 0
			lights += if h.light then 1 else 0
		end
		for _, key in plan.releaseLights do
			held[key].light = false
			lights -= 1
		end
		for _, key in plan.releaseTrails do
			held[key].trail = false
			trails -= 1
		end
		for _, key in plan.acquireTrails do
			held[key] = held[key] or { trail = false, light = false }
			held[key].trail = true
			trails += 1
			expect.truthy(trails <= c.trails, "never above the trail cap mid-plan")
		end
		for _, key in plan.acquireLights do
			held[key].light = true
			lights += 1
			expect.truthy(lights <= c.lights, "never above the light cap mid-plan")
		end
	end
	apply(Logic.planFlight(held, Logic.selectFlight(list, c, sample())))
	expect.truthy(held[1].trail and held[1].light and held[2].trail and held[3] == nil)
	table.remove(list, 1) -- shot 1 ends
	held[1] = nil -- its handle released both extras
	apply(Logic.planFlight(held, Logic.selectFlight(list, c, sample())))
	expect.truthy(held[2].trail and held[2].light and held[3].trail)
	-- my shot arrives: someone else gives up a trail before mine is taken
	table.insert(list, shot(4, ME, true, 50))
	local plan = Logic.planFlight(held, Logic.selectFlight(list, c, sample()))
	expect.equal(table.concat(plan.releaseTrails :: { any }, ","), "3")
	expect.equal(table.concat(plan.releaseLights :: { any }, ","), "2")
	apply(plan)
	expect.truthy(held[4].trail and held[4].light)
end

cases["cleanup: Reduced Effects mid-flight releases every held extra"] = function()
	local held: Logic.FlightHeld = { [1] = { trail = true, light = true }, [2] = { trail = true, light = false } }
	local list = { shot(1, ME, true, 1), shot(2, 2001, true, 2) }
	local plan = Logic.planFlight(
		held,
		Logic.selectFlight(list, Logic.flightCap("High", false, true, true, true, vfx), sample())
	)
	expect.equal(#plan.releaseTrails, 2)
	expect.equal(#plan.releaseLights, 1)
	expect.equal(#plan.acquireTrails + #plan.acquireLights, 0)
end

cases["separate: flight caps never open or close the shared windup / impact slots"] = function()
	local slots = Logic.newSlots()
	local token = Logic.openSlot(slots, 0, 1, false)
	local ledger = Logic.newFlightLedger(128)
	for i = 1, 40 do
		Logic.admitFlight(ledger, { ownerUserId = i, expiresAt = 5, onScreen = true, distance = i }, sample())
	end
	Logic.selectFlight(Logic.flightList(ledger), cap("High", false), sample())
	expect.equal(Logic.openSlotCount(slots), 1)
	expect.truthy(Logic.closeSlot(slots, token :: number))
end

return cases
