-- R327 (TSB parity, Claude R326 / Roblox Dev 2:10 PM / Codex 2:22 PM Collab): one Downslam per ragdoll from ANY
-- attacker, and the slam's knockdown ends in the usual wake-up immunity. Pure CombatRules + FighterState.
local CombatRules = require("../src/shared/Logic/CombatRules")
local Config = require("../src/shared/Config")
local FighterState = require("../src/shared/Logic/FighterState")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local expect = require("./lib/expect")

local cases = {}

local function slamHit()
	local hit = HeroRegistry.byId[HeroRegistry.defaultId].m1.slam.hits[1]
	expect.equal(hit.downslam, true, "the Downslam hit is tagged")
	return hit
end

local function context(now: number, crowd: boolean?): CombatRules.Context
	return {
		now = now,
		crowd = crowd == true,
		projectile = false,
		unblockable = true,
		guardBreak = false,
		facingDot = 1,
		victimPing = 0,
		victimMoveArmor = 0,
		damageScale = 1,
		m1 = true,
	}
end

local function fighters()
	local id = HeroRegistry.defaultId
	local a = FighterState.new(id, 0)
	local b = FighterState.new(id, 0)
	local v = FighterState.new(id, 0)
	return a, b, v
end

local T = 100 -- well past spawn protection

cases["R327: every hero's Downslam is tagged downslam (Common.m1 slam)"] = function()
	for _, hero in HeroRegistry.order do
		local slam = hero.m1.slam
		expect.truthy(slam and slam.hits[1].downslam == true, `{hero.id} slam tagged`)
	end
end

cases["R327: a second attacker's Downslam inside the same ragdoll is damage only (no re-ragdoll, no stun)"] = function()
	local hit = slamHit()
	for _, crowd in { false, true } do
		local a, b, v = fighters()
		local first = CombatRules.applyHit(a, v, hit, context(T))
		expect.equal(first.result, "Hit")
		expect.truthy(first.ragdoll > 0, "first slam ragdolls")
		local downUntil = v.ragdollUntil
		local heldUntil = v.stunUntil
		local hp = v.hp
		local second = CombatRules.applyHit(b, v, hit, context(T + 0.3, crowd))
		expect.equal(second.result, "Hit")
		expect.equal(second.slamBlocked, true, "second slam blocked (crowd " .. tostring(crowd) .. ")")
		expect.equal(second.ragdoll, 0)
		expect.equal(v.ragdollUntil, downUntil, "ragdoll not extended")
		expect.equal(v.stunUntil, heldUntil, "stun not extended (report.stun is only what is left of the first)")
		expect.truthy(v.hp < hp, "the blocked slam still deals its damage")
	end
end

cases["R327: the same attacker can't slam twice in one ragdoll either (even with the cooldown skipped)"] = function()
	local hit = slamHit()
	local a, _, v = fighters()
	CombatRules.applyHit(a, v, hit, context(T))
	local downUntil = v.ragdollUntil
	local again = CombatRules.applyHit(a, v, hit, context(T + 0.5))
	expect.equal(again.slamBlocked, true)
	expect.equal(again.ragdoll, 0)
	expect.equal(v.ragdollUntil, downUntil)
end

-- R353 Y4 (rewritten for Y1 = Option B): a NON-ender ragdoll (the M1 4th hit), so the hit reaches the new slam code
-- instead of returning Immune first. Under Option B that knockdown is not a slam lock: the first slam on it lands and
-- knocks down; a second slam inside that knockdown is the blocked one (result Hit + slamBlocked).
cases["R353 Y4: slam on a target down from the M1 4th hit (non-ender) lands once, then the next slam is blocked"] = function()
	local hit = slamHit()
	local fourth = HeroRegistry.byId[HeroRegistry.defaultId].m1.chain[4].hits[1]
	expect.truthy(fourth.ender ~= true and (fourth.ragdoll or 0) > 0, "the M1 4th hit ragdolls and is not an ender")
	local a, b, v = fighters()
	local knocked = CombatRules.applyHit(a, v, fourth, context(T))
	expect.equal(knocked.result, "Hit")
	expect.truthy(v.ragdollUntil > T + 0.2, "down from the 4th hit")
	local slam = CombatRules.applyHit(b, v, hit, context(T + 0.2))
	expect.equal(slam.result, "Hit")
	expect.equal(slam.slamBlocked, false, "Option B: a non-slam knockdown can take one slam")
	expect.truthy(slam.ragdoll > 0, "the slam knocks down")
	local hp = v.hp
	local again = CombatRules.applyHit(a, v, hit, context(T + 0.35))
	expect.equal(again.result, "Hit")
	expect.equal(again.slamBlocked, true, "only one slam per slam knockdown")
	expect.equal(again.ragdoll, 0)
	expect.truthy(v.hp < hp, "the blocked slam still deals damage")
end

cases["R327: knockdown protection: right after the slam ragdoll ends, hits deal no stun or ragdoll"] = function()
	local hit = slamHit()
	local a, b, v = fighters()
	CombatRules.applyHit(a, v, hit, context(T))
	local up = v.ragdollUntil
	expect.equal(v.slamLockUntil, up)
	local wake = up + Config.Stun.WakeImmunity / 2
	expect.equal(FighterState.slamWakeImmune(v, wake), true)
	local slam = CombatRules.applyHit(b, v, hit, context(wake))
	expect.equal(slam.ragdoll, 0, "no re-slam while waking up")
	-- R353 Y3: the wake-window slam is handled like a blocked slam (no push in CombatService, NoKnock on HitFx).
	expect.equal(slam.result, "Hit")
	expect.equal(slam.slamBlocked, true, "wake-window slam = blocked slam")
	local jab = CombatRules.applyHit(b, v, { at = 0, damage = 2, stun = 0.4 }, context(wake + 0.01))
	expect.equal(jab.stun, 0, "no stun while waking up")
end

cases["R327: a fresh ragdoll after recovery can be slammed again"] = function()
	local hit = slamHit()
	local a, b, v = fighters()
	CombatRules.applyHit(a, v, hit, context(T))
	local after = v.ragdollUntil + Config.Stun.WakeImmunity + 3 -- stood up, wake-up over, combo window gone
	expect.equal(FighterState.slamWakeImmune(v, after), false)
	local fresh = CombatRules.applyHit(b, v, hit, context(after))
	expect.equal(fresh.slamBlocked, false)
	expect.truthy(fresh.ragdoll > 0, "a new knockdown, a new slam")
	expect.equal(v.slamLockUntil, v.ragdollUntil)
end

cases["R327: Break Free during the slam ragdoll ends the lock and starts the wake-up there"] = function()
	local hit = slamHit()
	local a, _, v = fighters()
	CombatRules.applyHit(a, v, hit, context(T))
	FighterState.escape(v, T + 0.2)
	expect.equal(v.slamLockUntil, T + 0.2)
	expect.equal(FighterState.slamWakeImmune(v, T + 0.3), true)
end

local function move(heroId: string, id: string)
	local hero = HeroRegistry.byId[heroId]
	for _, m in hero.skills do
		if m.id == id then
			return m
		end
	end
	error(`no {id}`)
end

local function at(now: number): CombatRules.Context
	local c = context(now)
	c.m1 = false
	c.unblockable = false
	return c
end

-- R353 Y1 (Option B) + T8: the solo route Tenfold M1 x3 -> Rising Cyclone -> jump-slam still slams.
cases["R353 T8: solo route Tenfold M1 x3 -> Rising Cyclone -> jump-slam re-ragdolls (Option B)"] = function()
	local tenfold = HeroRegistry.byId.Tenfold
	local a = FighterState.new("Tenfold", 0)
	local v = FighterState.new(HeroRegistry.defaultId, 0)
	for i = 1, 3 do
		local r = CombatRules.applyHit(a, v, tenfold.m1.chain[i].hits[1], context(T + (i - 1) * 0.3))
		expect.equal(r.result, "Hit", `M1 {i}`)
	end
	local cycloneAt = T + 0.9
	local cyclone = move("Tenfold", "Tenfold.RisingCyclone")
	local lifted = CombatRules.applyHit(a, v, cyclone.hits[1], at(cycloneAt))
	expect.equal(lifted.result, "Hit")
	expect.truthy(lifted.ragdoll > 0, "Rising Cyclone ragdolls")
	expect.equal(v.slamLockUntil, -math.huge, "a skill knockdown is not a slam lock")
	local slamAt = cycloneAt + 0.52 -- the jump-slam lands ~0.82 s after the cast (Claude R347 Y1)
	expect.truthy(slamAt < v.ragdollUntil, "the slam lands inside the Cyclone ragdoll")
	local slam = CombatRules.applyHit(a, v, tenfold.m1.slam.hits[1], context(slamAt))
	expect.equal(slam.result, "Hit")
	expect.equal(slam.slamBlocked, false, "Option B keeps the route")
	expect.truthy(slam.ragdoll > 0, "the slam is the route's payoff knockdown")
	expect.equal(v.slamLockUntil, v.ragdollUntil, "and it now holds the slam lock")
end

cases["R353 T9: a longer ragdoll during the slam lock extends it; the wake window starts at the new end"] = function()
	local hit = slamHit()
	local a, b, v = fighters()
	CombatRules.applyHit(a, v, hit, context(T))
	local firstEnd = v.ragdollUntil
	local cyclone = move("Tenfold", "Tenfold.RisingCyclone")
	CombatRules.applyHit(b, v, cyclone.hits[1], at(T + 0.5))
	expect.truthy(v.ragdollUntil > firstEnd, "the skill pushed the knockdown out")
	expect.equal(v.slamLockUntil, v.ragdollUntil, "the lock moved with it")
	local slamAt = T + 1.0
	expect.truthy(slamAt < v.ragdollUntil)
	local second = CombatRules.applyHit(a, v, hit, context(slamAt))
	expect.equal(second.slamBlocked, true, "still one slam per slam knockdown")
	expect.equal(FighterState.slamWakeImmune(v, v.ragdollUntil - 0.01), false, "no wake window before the new end")
	expect.equal(FighterState.slamWakeImmune(v, v.ragdollUntil + 0.01), true, "wake window from the new end")
end

cases["R353 T10: a blocked slam that hits the combo cap is clamped, adds no ragdoll, grants cap immunity"] = function()
	local hit = slamHit()
	local a, b, v = fighters()
	CombatRules.applyHit(a, v, hit, context(T))
	local downUntil = v.ragdollUntil
	local cap = FighterState.combatCap(b)
	local hpBefore = v.hp
	CombatRules.applyHit(b, v, { at = 0, damage = cap - hit.damage - 1, stun = 0.2 }, context(T + 0.1))
	local spent = hpBefore - v.hp
	expect.truthy(spent < cap, "one damage left under the cap")
	local hp = v.hp
	local blocked = CombatRules.applyHit(b, v, hit, context(T + 0.2))
	expect.equal(blocked.result, "Hit")
	expect.equal(blocked.slamBlocked, true)
	expect.equal(blocked.ragdoll, 0)
	expect.truthy(hp - v.hp <= cap - spent + 1e-6, `damage clamped to the cap ({hp - v.hp} <= {cap - spent})`)
	expect.truthy(v.ragdollUntil <= downUntil + 1e-6, "no new ragdoll")
	expect.truthy(v.protectedUntil >= T + 0.2 + Config.ComboCap.ImmunityAfterCap - 1e-6, "cap immunity, same as master")
end

cases["R353 T11: the 2.4 s auto Break Free clears the slam lock and starts a 0.5 s wake window"] = function()
	local hit = slamHit()
	local a, _, v = fighters()
	CombatRules.applyHit(a, v, hit, context(T))
	-- Hold the victim down past the 2.4 s rule (as a long chain would) with the lock still running.
	v.ragdollUntil = T + 3
	v.stunUntil = T + 3
	v.slamLockUntil = T + 3
	v.stun.comboStart = T
	local now = T + Config.Stun.AutoBreakFree + 0.01
	FighterState.tick(v, now, 1 / 60)
	expect.equal(v.slamLockUntil, now, "lock cleared")
	expect.equal(v.wakeUntil, now + Config.Stun.WakeImmunity, "wake window starts now")
end

cases["R353 T12: a projectile inside the slam wake window still stuns (documented exemption)"] = function()
	local hit = slamHit()
	local a, b, v = fighters()
	CombatRules.applyHit(a, v, hit, context(T))
	local wake = v.ragdollUntil + Config.Stun.WakeImmunity / 2
	expect.equal(FighterState.slamWakeImmune(v, wake), true)
	local c = at(wake)
	c.projectile = true
	local shot = CombatRules.applyHit(b, v, { at = 0, damage = 3, stun = 0.4 }, c)
	expect.equal(shot.result, "Hit")
	expect.truthy(shot.stun > 0, "projectiles ignore wake immunity (Resolve)")
end

cases["R353 Y2: NoKnock HitFx drops the knockdown presentation (thud, crater, limp) for the slam"] = function()
	local HitAudioLogic = require("../src/shared/Logic/HitAudioLogic")
	local slam = HeroRegistry.byId[HeroRegistry.defaultId].m1.slam
	expect.equal(HitAudioLogic.knocksDown(slam, slam.hits[1], nil), true, "a real slam thuds")
	expect.equal(HitAudioLogic.knocksDown(slam, slam.hits[1], true), false, "a blocked slam does not")
	local fs = require("@lune/fs")
	local server = fs.readFile("src/server/Services/CombatService.luau")
	expect.truthy(string.find(server, "NoKnock = if report.slamBlocked then true else nil", 1, true), "server sets it")
	expect.truthy(string.find(server, "if not report.armored and not report.slamBlocked then", 1, true), "no push")
	local client = fs.readFile("src/client/Controllers/CombatFx.luau")
	expect.equal(select(2, string.gsub(client, "HitAudioLogic.knocksDown%(landedMove, landed, data.NoKnock%)", "")), 2)
	expect.truthy(string.find(client, "not big and data.NoKnock ~= true", 1, true), "no crater")
	local blink = fs.readFile("net/game.blink")
	expect.truthy(string.find(blink, "NoKnock: boolean?", 1, true), "HitFx schema field")
end

return cases
