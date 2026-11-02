-- codex/ui-polish: the client-side polish logic fed by the real server. HitFx Combo values from a real M1 chain
-- become "x3 COMBO!" text through PopupPool (Low cap 4, the KO / combo priorities win a full pool), hero cards are
-- built from the real HeroRegistry with no rarity anywhere, and Reduced Motion turns every motion choice off.
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

cases["Popups: a real M1 chain's HitFx combos map to combo text; the Low pool never exceeds 4"] = function(world)
	local s = Boot.server(world)
	local player = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	for _ = 1, 4 do
		Boot.useMove(s, player, 0, FORWARD)
		world.advance(0.36)
	end
	local fx = Boot.hitsOn(s, dummy)
	assert(#fx == 4, `one HitFx per M1, got {#fx}`)
	local Config = world.require("ReplicatedStorage.Shared.Config")
	local PopupPool = world.require("ReplicatedStorage.Shared.Logic.PopupPool")
	local pool = PopupPool.new(PopupPool.cap("Low", Config.Ui))
	assert(pool.cap == 4, `Low cap is 4, got {pool.cap}`)
	local combos = 0
	for index, packet in fx do
		assert(type(packet.Combo) == "number", `M1 {index}: HitFx has a Combo count`)
		local text = PopupPool.comboText(packet.Combo, Config.Ui)
		if packet.Combo >= Config.Ui.ComboMin then
			assert(text == `x{packet.Combo} COMBO!`, `M1 {index}: combo text {text}`)
			combos += 1
		else
			assert(text == nil, `M1 {index}: no combo text under ComboMin`)
		end
		-- Every hit asks for a damage-word popup and (from x3) a combo popup in the same frame.
		PopupPool.acquire(pool, world.now, PopupPool.Priority.Mine, Config.Ui.PopupLife)
		if text then
			PopupPool.acquire(pool, world.now, PopupPool.Priority.Combo, Config.Ui.PopupLife)
		end
		assert(PopupPool.live(pool, world.now) <= 4, "never more than 4 popups live on Low")
	end
	assert(combos >= 1, "a 4-hit chain reaches a combo popup")
	-- A crowded fight: 20 bystander popups, then a KO still gets a slot.
	for _ = 1, 20 do
		PopupPool.acquire(pool, world.now, PopupPool.Priority.Other, Config.Ui.PopupLife)
	end
	assert(PopupPool.live(pool, world.now) == 4, "the pool stays at its cap")
	local ko = PopupPool.acquire(pool, world.now, PopupPool.Priority.Ko, Config.Ui.PopupLife)
	assert(ko ~= nil, "a KO popup evicts a lower priority one")
	world.advance(Config.Ui.PopupLife + 0.05)
	assert(PopupPool.live(pool, world.now) == 0, "popups expire after PopupLife")
end

cases["Hero cards: every real hero gets POWER / SPEED / RANGE bars and a role pill, no rarity"] = function(world)
	local HeroCard = world.require("ReplicatedStorage.Shared.Logic.HeroCard")
	local HeroRegistry = world.require("ReplicatedStorage.Shared.Data.HeroRegistry")
	local cards = HeroCard.build(HeroRegistry.order)
	assert(#cards == #HeroRegistry.order and #cards > 0, "one card per hero")
	local allowed = {}
	for _, field in HeroCard.FIELDS do
		allowed[field] = true
	end
	for _, card in cards do
		for key in card do
			assert(allowed[key], `{card.id}: unexpected card field {key}`)
			local lower = string.lower(key)
			assert(
				not string.find(lower, "rarity") and not string.find(lower, "tier"),
				`{card.id}: rarity-style field {key}`
			)
		end
		assert(card.rolePill ~= "" and card.rolePill == string.upper(card.rolePill), `{card.id}: role pill`)
		assert(#card.stats == 3, `{card.id}: three stat bars`)
		for _, stat in card.stats do
			assert(stat.value >= 1 and stat.value <= HeroCard.SEGMENTS, `{card.id}: {stat.label} {stat.value}`)
		end
	end
end

cases["Motion: Reduced Motion and Low hold every menu, caption and pedestal still"] = function(world)
	local MotionPolicy = world.require("ReplicatedStorage.Shared.Logic.MotionPolicy")
	local PopupPool = world.require("ReplicatedStorage.Shared.Logic.PopupPool")
	local reduced = { tier = "High", reducedMotion = true, cameraMotion = 1, reducedEffects = false }
	assert(MotionPolicy.still(reduced), "Reduced Motion is still")
	assert(MotionPolicy.caption(reduced) == "static", "no sliding captions")
	local pedestal = MotionPolicy.pedestal(reduced)
	assert(not pedestal.spin and not pedestal.bob, "the stage holds still")
	local open = MotionPolicy.menu(true, false, true, 0.96)
	assert(open.tween == nil and open.scale == 1 and open.setVisible == true, "menus snap open")
	local style = PopupPool.style("High", true)
	assert(not style.bounce and style.jitter == 0, "no popup bounce or shake")
	local low = MotionPolicy.pedestal({ tier = "Low", reducedMotion = false, cameraMotion = 1, reducedEffects = false })
	assert(not low.spin and not low.bob and not low.particles, "Low has no animated auras")
end

return cases
