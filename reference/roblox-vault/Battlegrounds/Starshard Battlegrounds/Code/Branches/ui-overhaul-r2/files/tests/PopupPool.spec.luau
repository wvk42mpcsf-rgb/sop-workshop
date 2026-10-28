-- codex/ui-polish: popup pool cap, eviction, ReducedMotion style and combo text.
local Config = require("../src/shared/Config")
local PopupPool = require("../src/shared/Logic/PopupPool")
local expect = require("./lib/expect")

local cases = {}
local Ui = Config.Ui

cases["popup caps are 4 / 6 / 8 by tier, unknown tier falls back to Low"] = function()
	expect.equal(PopupPool.cap("Low", Ui), 4)
	expect.equal(PopupPool.cap("Medium", Ui), 6)
	expect.equal(PopupPool.cap("High", Ui), 8)
	expect.equal(PopupPool.cap("Ultra", Ui), 4)
end

cases["100 rapid popups never exceed the cap or build more than cap instances"] = function()
	for _, tier in { "Low", "Medium", "High" } do
		local cap = PopupPool.cap(tier, Ui)
		local pool = PopupPool.new(cap)
		local now = 0
		for i = 1, 100 do
			local slot = PopupPool.acquire(pool, now, if i % 3 == 0 then 2 else 1, Ui.PopupLife)
			expect.truthy(slot == nil or (slot >= 1 and slot <= cap), `{tier} slot in range`)
			expect.truthy(PopupPool.live(pool, now) <= cap, `{tier} live <= cap`)
			expect.truthy(pool.made <= cap, `{tier} instances <= cap`)
			now += 1 / 60
		end
		expect.equal(PopupPool.live(pool, now), cap, `{tier} pool full under spam`)
	end
end

cases["expired slots are reused before anything is evicted"] = function()
	local pool = PopupPool.new(2)
	local a = PopupPool.acquire(pool, 0, 1, 0.5)
	PopupPool.acquire(pool, 0.1, 1, 0.5)
	local c = PopupPool.acquire(pool, 0.6, 1, 0.5)
	expect.equal(c, a, "first slot expired and is reused")
	expect.equal(pool.made, 2)
end

cases["a full pool recycles the oldest lowest-priority popup and refuses lower newcomers"] = function()
	local P = PopupPool.Priority
	local pool = PopupPool.new(3)
	local mine = PopupPool.acquire(pool, 0, P.Mine, 5)
	local other1 = PopupPool.acquire(pool, 0.1, P.Other, 5)
	local other2 = PopupPool.acquire(pool, 0.2, P.Other, 5)
	local combo, token = PopupPool.acquire(pool, 0.3, P.Combo, 5)
	expect.equal(combo, other1, "oldest bystander popup recycled")
	expect.truthy(token, "got a token")
	expect.equal(PopupPool.acquire(pool, 0.4, P.Other, 5), other2, "equal priority recycles oldest equal")
	-- now: Mine, Combo, Other(0.4). Fill with Mine-priority popups until only Combo/Mine remain.
	PopupPool.acquire(pool, 0.5, P.Mine, 5)
	local refused = PopupPool.acquire(pool, 0.6, P.Other, 5)
	expect.equal(refused, nil, "a bystander popup can't push out your popups")
	expect.truthy(mine, "mine slot")
end

cases["a recycled slot ignores the old popup's release"] = function()
	local pool = PopupPool.new(1)
	local slot, oldToken = PopupPool.acquire(pool, 0, 1, 5)
	local _, newToken = PopupPool.acquire(pool, 0.1, 2, 5)
	expect.equal(PopupPool.release(pool, slot :: number, oldToken :: number), false, "stale release is a no-op")
	expect.truthy(PopupPool.owns(pool, slot :: number, newToken :: number), "new popup still owns the slot")
	expect.equal(PopupPool.release(pool, slot :: number, newToken :: number), true)
	expect.equal(PopupPool.release(pool, slot :: number, newToken :: number), false, "release only once")
end

cases["a tier drop shrinks the pool and reports the instances to destroy"] = function()
	local pool = PopupPool.new(8)
	for i = 1, 8 do
		PopupPool.acquire(pool, i * 0.01, 1, 5)
	end
	local dropped = PopupPool.setCap(pool, 4)
	expect.equal(#dropped, 4)
	expect.equal(dropped[1], 5)
	expect.equal(pool.made, 4)
	expect.equal(PopupPool.live(pool, 0.1), 4)
end

cases["ReducedMotion popups never bounce, rise or jitter"] = function()
	for _, tier in { "Low", "Medium", "High" } do
		local style = PopupPool.style(tier, true)
		expect.equal(style.bounce, false, tier)
		expect.equal(style.startScale, 1, tier)
		expect.equal(style.rise, 0, tier)
		expect.equal(style.jitter, 0, tier)
		expect.equal(style.tilt, 0, `{tier}: no tilt under Reduced Motion`)
	end
	expect.equal(PopupPool.style("High", false).bounce, true)
	expect.equal(PopupPool.style("Low", false).bounce, false, "Low never bounces")
	expect.equal(PopupPool.style("Low", false).plain, true, "Low uses plain text")
end

cases["combo text only from three hits and kid-safe words only"] = function()
	expect.equal(PopupPool.comboText(nil, Ui), nil)
	expect.equal(PopupPool.comboText(2, Ui), nil)
	expect.equal(PopupPool.comboText(3, Ui), "3 HITS")
	expect.equal(PopupPool.comboText(12, Ui), "12 HITS")
	for _, word in PopupPool.WORDS do
		expect.truthy(string.match(word, "^[A-Z]+!$"), `comic word {word}`)
	end
end

-- codex/ui-overhaul-r2: battlegrounds-style damage numbers.
cases["r2: numbers slam in big with a thick outline and a small tilt; Low stays plain and level"] = function()
	local high = PopupPool.style("High", false)
	expect.truthy(high.startScale > 1, "slam starts bigger than rest size")
	expect.truthy(high.stroke >= 3, "thick outline")
	expect.truthy(high.tilt > 0 and high.tilt <= 10, "a small tilt")
	local low = PopupPool.style("Low", false)
	expect.equal(low.startScale, 1)
	expect.equal(low.tilt, 0)
	expect.equal(low.bounce, false)
end

cases["r2: damage text keeps whole numbers whole and one decimal otherwise"] = function()
	expect.equal(PopupPool.damageText(12), "12")
	expect.equal(PopupPool.damageText(7.5), "7.5")
	expect.equal(PopupPool.damageText(7.04), "7")
	expect.equal(PopupPool.damageText(0), "")
	expect.equal(PopupPool.damageText(0 / 0), "")
end

return cases
