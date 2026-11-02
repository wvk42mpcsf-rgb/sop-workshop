-- S13 · gap 3 (Claude, Starshard Feel Gap Review 2026-10-23; branch codex/guard-feedback): blocking is visible to
-- everyone. The REAL server mirrors "is blocking" onto the fighter model as the replicated attributes Guarding and
-- GuardLow (CombatService.syncGuard); every client's Vfx/Stance reads them for the Guard pose and the shimmer /
-- crack. Presentation only: these cases also pin that the block, guard and hit rules are unchanged.
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

-- Every change of one attribute on a model, stamped with the simulated time it happened.
local function watch(world: any, model: any, name: string): { { at: number, value: any } }
	local log = {}
	model:GetAttributeChangedSignal(name):Connect(function()
		table.insert(log, { at = world.now, value = model:GetAttribute(name) })
	end)
	return log
end

cases["S13 gap 3: SetBlock down sets Guarding the same frame, release clears it"] = function(world)
	local s = Boot.server(world)
	local _ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben, defender = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	world.advance(0.1)
	assert(defender.model:GetAttribute("Guarding") == false, "not guarding before the press")
	local log = watch(world, defender.model, "Guarding")
	world.client("SetBlock", ben, { Down = true })
	assert(defender.model:GetAttribute("Guarding") == true, "Guarding is set on the accepted press itself")
	assert(defender.model:GetAttribute("GuardLow") == false, "a full guard is not low")
	world.advance(0.5)
	assert(#log == 1, `one change while held, got {#log}`)
	world.client("SetBlock", ben, { Down = false })
	assert(defender.model:GetAttribute("Guarding") == false, "release clears Guarding at once")
	world.advance(0.2)
	assert(#log == 2, `exactly on then off, got {#log}`)
	world.assertClean("guard accept / release")
end

cases["S13 gap 3: guard break clears Guarding in the same step as its HitFx"] = function(world)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben, defender = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	world.client("SetBlock", ben, { Down = true })
	world.advance(0.5)
	defender.state.guard = 20 -- two M1s (12 each) empty it
	world.advance(1 / 60)
	assert(defender.model:GetAttribute("GuardLow") == true, "guard 20 of 100 is below LowFraction 0.30")
	local log = watch(world, defender.model, "Guarding")
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.36)
	assert(defender.model:GetAttribute("Guarding") == true, "a blocked hit keeps Guarding")
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.15)
	local fx = Boot.hitsOn(s, defender)
	assert(#fx == 2 and fx[1].Kind == 1 and fx[2].Kind == 3, "Blocked then GuardBroken (rules unchanged)")
	assert(#log == 1 and log[1].value == false, `one drop, got {#log}`)
	local breakFx
	for _, entry in world.sent do
		if entry.event == "HitFx" and entry.data.Victim == defender.model and entry.data.Kind == 3 then
			breakFx = entry
		end
	end
	assert(breakFx, "the GuardBroken HitFx went out")
	assert(log[1].at == breakFx.at, `Guarding dropped at {log[1].at}, the HitFx at {breakFx.at}: same step`)
	assert(defender.model:GetAttribute("GuardLow") == false, "GuardLow clears with Guarding")
	-- The break lockout still refuses a re-block, so Guarding stays off.
	world.client("SetBlock", ben, { Down = true })
	assert(defender.model:GetAttribute("Guarding") == false, "no Guarding during the guard-break lockout")
	world.assertClean("guard break")
end

cases["S13 gap 3: stun, ragdoll and KO each clear Guarding even with the button held"] = function(world)
	local s = Boot.server(world)
	local _ava, attacker = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben, defender = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), FORWARD) -- facing away: hits land
	local move = { id = "Shield.RuntimeProbe", name = "Probe", kind = "Melee", hint = "", duration = 0.1, cooldown = 0 }
	world.client("SetBlock", ben, { Down = true })
	world.advance(0.2)
	assert(defender.model:GetAttribute("Guarding") == true, "guarding")
	-- Stun: a hit from behind lands; Guarding drops in that call, before the next frame.
	s.CombatService.applyHit(
		attacker,
		defender,
		{ at = 0, damage = 2, stun = 0.4 },
		move :: any,
		attacker.root.Position,
		false
	)
	assert(defender.model:GetAttribute("Guarding") == false, "a stun clears Guarding in the hit's own step")
	world.advance(1.2)
	world.client("SetBlock", ben, { Down = true })
	world.advance(0.1)
	assert(defender.model:GetAttribute("Guarding") == true, "guarding again once free")
	-- Ragdoll (any source): the per-frame sync drops it within one frame.
	defender.state.ragdollUntil = world.now + 0.5
	world.advance(1 / 60)
	assert(defender.model:GetAttribute("Guarding") == false, "a ragdoll clears Guarding within a frame")
	world.advance(1.5)
	world.client("SetBlock", ben, { Down = true })
	world.advance(0.1)
	assert(defender.model:GetAttribute("Guarding") == true, "guarding again after standing up")
	-- KO (the last hit point goes).
	world.advance(1.5) -- out of any combo immunity
	defender.state.hp = 1
	s.CombatService.applyHit(
		attacker,
		defender,
		{ at = 0, damage = 5, stun = 0.4 },
		move :: any,
		attacker.root.Position,
		false
	)
	world.advance(1 / 60)
	assert(defender.state.ko, "knocked out")
	assert(defender.model:GetAttribute("Guarding") == false, "a KO clears Guarding")
end

cases["S13 gap 3: a Blocking-mode dummy stays guarded through blocked hits"] = function(world)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK, "Blocking")
	-- DummyService.think's Blocking branch (the harness doesn't run DummyService): re-block whenever Free.
	table.insert(world.preStep, function()
		if s.FighterState.phase(dummy.state, world.now) == "Free" then
			s.CombatService.setBlock(dummy, true)
		end
	end)
	world.advance(0.5)
	assert(dummy.model:GetAttribute("Guarding") == true, "the Blocking dummy shows its guard")
	local log = watch(world, dummy.model, "Guarding")
	for _ = 1, 3 do
		Boot.useMove(s, ava, 0, FORWARD)
		world.advance(0.36)
	end
	local fx = Boot.hitsOn(s, dummy)
	assert(#fx == 3, `three hits, got {#fx}`)
	for index, entry in fx do
		assert(entry.Kind == 1, `hit {index} blocked, got kind {entry.Kind}`)
	end
	assert(#log == 0, `Guarding never flickers off through blocked hits, {#log} changes`)
	assert(dummy.model:GetAttribute("Guarding") == true, "still guarded")
end

cases["S13 gap 5 fix: a guard break keeps Stunned on for its whole 1.0 s stun, past the ~0.3 s flinch"] = function(
	world
)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben, defender = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	world.client("SetBlock", ben, { Down = true })
	world.advance(0.5)
	assert(defender.model:GetAttribute("Stunned") == false, "not stunned while guarding")
	defender.state.guard = 10 -- one M1 (12) breaks it
	local log = watch(world, defender.model, "Stunned")
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.36)
	local breakFx
	for _, entry in world.sent do
		if entry.event == "HitFx" and entry.data.Victim == defender.model and entry.data.Kind == 3 then
			breakFx = entry
		end
	end
	assert(breakFx, "the GuardBroken HitFx went out")
	assert(#log >= 1 and log[1].value == true and log[1].at == breakFx.at, "Stunned set in the break's own step")
	local stun = s.Config.Block.GuardBreakStun
	assert(stun == 1.0, `GuardBreakStun unchanged at 1.0 s, got {stun}`)
	local flinch = s.Config.Feel.PoseCurves.Flinch.Heavy
	local flinchEnd = flinch.snap + flinch.hold + flinch.recover
	assert(flinchEnd < 0.5, "the heavy flinch is over well before the stun")
	-- Past the flinch and up to the last frame of the stun: still Stunned (the client keeps the stance off).
	world.advance(breakFx.at + 0.5 - world.now)
	assert(defender.model:GetAttribute("Stunned") == true, "still Stunned 0.5 s in (flinch over)")
	world.advance(breakFx.at + stun - 0.03 - world.now)
	assert(defender.model:GetAttribute("Stunned") == true, "still Stunned just before the 1.0 s stun ends")
	assert(s.FighterState.phase(defender.state, world.now) == "Stunned", "the server phase agrees")
	world.advance(0.1)
	assert(defender.model:GetAttribute("Stunned") == false, "cleared within a frame of the stun ending")
	local off = log[#log]
	assert(
		off.value == false and off.at - breakFx.at >= stun - 1e-6,
		`held for the full stun, off at {off.at - breakFx.at}`
	)
	assert(off.at - breakFx.at <= stun + 2 / 60, "and no longer than a frame after it")
	world.assertClean("guard break stun")
end

-- R232 (Codex R-review, guard-feedback): full-stun suppression is not tied to the curve flag or to a guard break.
-- An UNFLAGGED attacker (Talonix: no curve, so no curve flinch drives the victim's suppression) lands an ordinary
-- M1 on a standing victim. The server's Stunned attribute must hold for the whole stun; driving the REAL
-- StanceLogic weights from it frame by frame (no flinch) keeps the stance target 0 for the entire stun and the
-- weight never rises; once the stun ends, the standing victim recovers to full stance within WeightRate + a frame.
cases["S13 R232: an unflagged attacker's ordinary stun holds the standing victim's stance off for the whole stun, then recovers"] = function(
	world
)
	local s = Boot.server(world)
	local StanceLogic = world.require("ReplicatedStorage.Shared.Logic.StanceLogic")
	local cfg = s.Config.Feel.Stance
	assert(s.Config.Feel.PoseCurves.Heroes.Talonix ~= true, "Talonix is outside the curve flag")
	local ava, attacker = Boot.player(s, "Ava", 1001, "Talonix", v(0, 3, 0), FORWARD)
	local _, victim = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	local stun = attacker.hero.m1.chain[1].hits[1].stun
	assert(stun == s.Config.Stun.M1 and stun > 0.2, `an ordinary M1 stun, got {stun}`)
	world.advance(0.3)
	local log = watch(world, victim.model, "Stunned")
	local weights = StanceLogic.newWeights()
	weights.stance = 1
	Boot.useMove(s, ava, 0, FORWARD)
	local hitAt, offAt
	local roseDuringStun = false
	for _ = 1, 120 do
		world.advance(1 / 60)
		local attr = victim.model:GetAttribute("Stunned")
		if attr == true and not hitAt then
			hitAt = world.now
		end
		if hitAt and attr ~= true and not offAt then
			offAt = world.now
		end
		local before = weights.stance
		-- no flinch (unflagged attacker), no cinematic: only the Stunned attribute can hold the stance off
		StanceLogic.step(weights, 0, 16, StanceLogic.suppressed(false, attr, false), 1 / 60, cfg)
		if hitAt and not offAt and weights.stance > before + 1e-9 then
			roseDuringStun = true
		end
		if offAt and world.now - offAt > cfg.WeightRate + 2 / 60 then
			break
		end
	end
	assert(#Boot.hitsOn(s, victim) >= 1, "the M1 landed (a missing contact is not a pass)")
	assert(hitAt, "Stunned set on the hit")
	assert(offAt, "and cleared afterwards")
	assert(offAt - hitAt >= stun - 1e-6, `held for the full {stun} s stun, off after {offAt - hitAt}`)
	assert(offAt - hitAt <= stun + 2 / 60, "no longer than a frame past it")
	assert(not roseDuringStun, "the stance weight never rises during the stun")
	assert(weights.stance >= 1 - 1e-9, `standing recovery to full stance, got {weights.stance}`)
	assert(log[1] and log[1].value == true, "the attribute log starts with the stun")
	world.assertClean("unflagged stun")
end

return cases
