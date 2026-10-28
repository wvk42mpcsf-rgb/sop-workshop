-- Traversal and charge heroes (R050) through the real behaviors: Net.UseMove -> CombatService -> the hero's
-- server behavior module -> ctx (Hitboxes.castMap over workspace:Raycast, teleport, refund, hits).
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

local function ready(s, fighter, slot: number): boolean
	local key = s.MoveLookup.cooldownKey(slot, false)
	local readyAt = fighter.state.cooldowns[key]
	return readyAt == nil or readyAt <= s.world.now
end

local function notices(world, player): { string }
	local list = {}
	for _, packet in world.sentOf("Notice", player) do
		table.insert(list, packet.Text)
	end
	return list
end

cases["Talonix: wall-run with no wall fizzles and refunds the cooldown"] = function(world)
	local s = Boot.server(world)
	local ava, talonix = Boot.player(s, "Ava", 1001, "Talonix", v(0, 3, 0), FORWARD)
	local slot = Boot.slotOf(s, talonix, "Talonix.Wallrun")
	Boot.useMove(s, ava, slot, FORWARD)
	assert(ready(s, talonix, slot), "cooldown refunded")
	assert(talonix.state.busyUntil <= world.now, "not left busy")
	local list = notices(world, ava)
	assert(#list == 1 and string.find(list[1], "wall", 1, true), `told why: {list[1]}`)
	world.advance(0.1)
	Boot.useMove(s, ava, slot, FORWARD) -- can try again straight away
	assert(#notices(world, ava) == 2, "second attempt evaluated (not on cooldown)")
end

cases["Talonix: wall-run next to a real wall runs and spends the cooldown"] = function(world)
	local s = Boot.server(world)
	local ava, talonix = Boot.player(s, "Ava", 1001, "Talonix", v(0, 3, 0), FORWARD)
	world.part(v(1, 12, 60), v(3, 6, -20), "Wall") -- 2.5 studs to the right
	local slot = Boot.slotOf(s, talonix, "Talonix.Wallrun")
	Boot.useMove(s, ava, slot, FORWARD)
	assert(not ready(s, talonix, slot), "cooldown spent")
	assert(#notices(world, ava) == 0, "no fizzle notice")
	world.advance(1)
	world.assertClean("wall-run")
end

cases["Ferrovane: plate surf with no room fizzles and refunds the cooldown"] = function(world)
	local s = Boot.server(world)
	local ava, ferro = Boot.player(s, "Ava", 1001, "Ferrovane", v(0, 3, 0), FORWARD)
	world.part(v(20, 12, 0.5), v(0, 6, -1.5), "Wall")
	local slot = Boot.slotOf(s, ferro, "Ferrovane.SurfPlate")
	Boot.useMove(s, ava, slot, FORWARD)
	assert(ready(s, ferro, slot), "cooldown refunded")
	local list = notices(world, ava)
	assert(#list == 1 and string.find(list[1], "room", 1, true), `told why: {list[1]}`)
end

cases["Skipstep: a blink straight into a wall is rejected (no move, cooldown refunded)"] = function(world)
	local s = Boot.server(world)
	local ava, skip = Boot.player(s, "Ava", 1001, "Hopscotch", v(0, 3, 0), FORWARD)
	world.part(v(20, 12, 0.5), v(0, 6, -2), "Wall") -- face 1.75 studs ahead
	local slot = Boot.slotOf(s, skip, "Hopscotch.BlinkChain")
	local before = skip.root.Position
	Boot.useMove(s, ava, slot, FORWARD)
	world.advance(0.2)
	assert((skip.root.Position - before).Magnitude < 1e-6, "moved")
	local list = notices(world, ava)
	assert(#list == 1 and string.find(list[1], "blink", 1, true), `told why: {list[1]}`)
	assert(ready(s, skip, slot), "a rejected blink keeps its cooldown")
end

cases["Skipstep: a blink toward a wall stops short of it, never through it"] = function(world)
	local s = Boot.server(world)
	local ava, skip = Boot.player(s, "Ava", 1001, "Hopscotch", v(0, 3, 0), FORWARD)
	world.part(v(20, 12, 0.5), v(0, 6, -8), "Wall")
	local slot = Boot.slotOf(s, skip, "Hopscotch.BlinkChain")
	Boot.useMove(s, ava, slot, FORWARD)
	world.advance(0.05)
	local z = skip.root.Position.Z
	assert(z < -4 and z > -7.75, `landed at z = {z} (wall face at -7.75)`)
	assert(Boot.near(skip.root.Position.Y, 3, 0.01), "snapped to the floor")
	assert(not ready(s, skip, slot), "a real blink spends the cooldown")
end

cases["Skipstep: the chain hit never lands through the wall it stopped at"] = function(world)
	local s = Boot.server(world)
	local ava, skip = Boot.player(s, "Ava", 1001, "Hopscotch", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -10), BACK)
	world.part(v(20, 12, 0.5), v(0, 6, -5), "Wall")
	local slot = Boot.slotOf(s, skip, "Hopscotch.BlinkChain")
	Boot.useMove(s, ava, slot, FORWARD)
	world.advance(0.3)
	assert(skip.root.Position.Z > -4.75, "stayed on this side of the wall")
	assert(#Boot.hitsOn(s, dummy) == 0, "hit the dummy through the wall")
end

cases["Skipstep: blink behind a dummy in the open and hit it"] = function(world)
	local s = Boot.server(world)
	local ava, skip = Boot.player(s, "Ava", 1001, "Hopscotch", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -10), BACK)
	Boot.useMove(s, ava, Boot.slotOf(s, skip, "Hopscotch.BlinkChain"), FORWARD)
	world.advance(0.2)
	assert(skip.root.Position.Z < -10, `behind the dummy (z = {skip.root.Position.Z})`)
	assert(#Boot.hitsOn(s, dummy) == 1, "the chain hit landed")
end

cases["Hexcharge: a detonation hits each fighter once, even inside two blasts"] = function(world)
	local s = Boot.server(world)
	local ava, hex = Boot.player(s, "Ava", 1001, "Hexcharge", v(0, 3, 0), FORWARD)
	local x = Boot.dummy(s, "Stone", v(0, 3, -6), BACK) -- the chip sticks here; the feet chip covers it too
	local y = Boot.dummy(s, "Prism", v(4.5, 3, -6), BACK) -- only inside X's blast
	local z = Boot.dummy(s, "Ember", v(0, 3, -30), BACK) -- outside every blast
	local chip = Boot.slotOf(s, hex, "Hexcharge.StickyChip")
	local feint = Boot.slotOf(s, hex, "Hexcharge.FuseFeint")
	Boot.useMove(s, ava, chip, FORWARD)
	world.advance(0.5)
	assert(#Boot.hitsOn(s, x) == 1, "the chip hit X")
	assert(#Boot.hitsOn(s, y) == 0, "the chip missed Y")
	Boot.useMove(s, ava, feint, FORWARD) -- drops a second chip at Hexcharge's feet
	world.advance(0.4)
	local since = world.now
	local xHp, yHp = x.state.hp, y.state.hp
	Boot.useMove(s, ava, chip, FORWARD) -- follow-up press: detonate
	world.advance(0.1)
	local xFx, yFx = Boot.hitsOn(s, x, since), Boot.hitsOn(s, y, since)
	assert(#xFx == 1, `X was hit {#xFx} times by one detonation`)
	assert(#yFx == 1, `Y was hit {#yFx} times`)
	assert(#Boot.hitsOn(s, z) == 0, "Z is out of range")
	assert(Boot.near(xHp - x.state.hp, 6) and Boot.near(yHp - y.state.hp, 6), "detonation damage 6 each")
	-- The chips are spent: another press is a fresh Sticky Chip (on cooldown), not a second detonation.
	Boot.useMove(s, ava, chip, FORWARD)
	world.advance(0.5)
	assert(#Boot.hitsOn(s, x, since) == 1, "no second detonation")
end

return cases
