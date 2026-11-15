-- ItemPhase1 (ModuleScript, ReplicatedStorage.ItemSystem)
-- Phase 1 roster, economy, nerf tuning, and the pure helpers behind the Nov 15 bugfixes.
-- No game services and no Instances: Lune tests require this file directly.
-- Switches (created by ItemPhase1Boot, default on, flip off to restore the previous behaviour):
--   ReplicatedStorage.ItemRoster24   BoolValue  shelve every Tool that is not one of the 24
--   ReplicatedStorage.ItemEconomy    BoolValue  cap 4, pause while full, no force-equip, role bag
--   ReplicatedStorage.ItemPhase1Tune BoolValue  halfway Shockwave / Whale / Boomerang numbers + Leaf Blower re-tier
-- Centre loot is not changed here. Timed role-bag draws skip EVENT items; the centre orb still
-- rolls uniformly across whatever Tools are in ServerStorage.Items (the 24, once the roster switch shelves the rest).
local M = {}

M.CAP_ON = 4
M.CAP_OFF = 6
M.INTERVAL = 5
M.TIER_WEIGHT = { Common = 14, Rare = 7, Epic = 3.5, Legendary = 0 }

-- Halfway between the redesign plan's cited def and its target. Edit these.
-- ExtraDefs_Phase1 copies them onto the defs. Shockwave and Whale hits do not always use that def:
-- KnockFixNov10c (when on) substitutes OrbPower / WhalePower, default 56. blendToPlan halves
-- whatever number the hit would have used, so the tune cannot raise a knockfix that is already lower.
local function halfway(old, planned)
	return (old + planned) / 2
end

M.NERF_NOTES = {
	["Shockwave Orb"] = {
		power = { old = 98, planned = 48, shipped = halfway(98, 48) },
		radius = { old = 20, planned = 14, shipped = halfway(20, 14) },
	},
	["Whale Call"] = {
		power = { old = 85, planned = 56, shipped = halfway(85, 56) },
		warn = { old = 1.1, planned = 1.5, shipped = halfway(1.1, 1.5) },
	},
	["Boomerang"] = {
		outPower = { old = 46, planned = 30, shipped = halfway(46, 30) },
		backPower = { old = 46, planned = 20, shipped = halfway(46, 20) },
	},
}

M.TUNING = {
	["Shockwave Orb"] = {
		power = M.NERF_NOTES["Shockwave Orb"].power.shipped,
		radius = M.NERF_NOTES["Shockwave Orb"].radius.shipped,
	},
	["Whale Call"] = {
		power = M.NERF_NOTES["Whale Call"].power.shipped,
		warn = M.NERF_NOTES["Whale Call"].warn.shipped,
	},
	["Boomerang"] = {
		outPower = M.NERF_NOTES["Boomerang"].outPower.shipped,
		backPower = M.NERF_NOTES["Boomerang"].backPower.shipped,
	},
}

-- BotAI reads def.cooldown; the server spends def.lab.cooldown. They disagreed (1.3 vs 2.0) and bots were refused.
-- Always applied, including when ItemPhase1Tune is off. The item stays shelved; the def is corrected so a restore is honest.
M.PARITY = {
	["Geyser Whistle"] = { cooldown = 2.0 },
}

-- One card per kept tool. anims/sounds are never written by overlay.
-- retier: Leaf Blower's ui.rarity moves Epic -> Rare when the tune switch is on.
M.ROSTER = {
	["Hover Board"] = { role = "MOVE", tier = "Epic", counter = "a hit knocks you off the board", telegraph = "you are visibly riding", timed = true },
	["Shockwave Orb"] = { role = "KNOCK", tier = "Epic", counter = "leave the ring or jump", telegraph = "ground ring as it slams", timed = true },
	["Bridge Roll"] = { role = "MOVE", tier = "Rare", counter = "knock people off the planks", telegraph = "planks roll out before anyone crosses", timed = true },
	["Soap Bar"] = { role = "CONTROL", tier = "Rare", counter = "leave the soapy pillar", telegraph = "the pillar top turns slick", timed = true },
	["Grapple Plunger"] = { role = "MOVE", tier = "Rare", counter = "break line of sight to the pillar", telegraph = "the plunger flies before the zip", timed = true },
	["Whale Call"] = { role = "EVENT", tier = "Legendary", counter = "leave that pillar", telegraph = "warn before the whale", timed = false },
	["Boomerang"] = { role = "KNOCK", tier = "Rare", counter = "duck the throw, jump the return", telegraph = "the arc is visible both ways", timed = true },
	["Swap"] = { role = "MOVE", tier = "Epic", counter = "break line of sight; a miss keeps the use", telegraph = "aim line on the target", timed = true },
	["Leaf Blower"] = { role = "CONTROL", tier = "Rare", retier = true, counter = "step sideways out of the cone", telegraph = "the wind cone is visible", timed = true },
	["Rolling Log"] = { role = "KNOCK", tier = "Epic", counter = "jump the log", telegraph = "shadow lane before the log", timed = true },
	["Star Shower"] = { role = "EVENT", tier = "Legendary", counter = "step out of the shadow", telegraph = "per-star shadow", timed = false },
	["Big Gust"] = { role = "EVENT", tier = "Legendary", counter = "walk against the arrow", telegraph = "arrow warn", timed = false },
	["Snow Globe"] = { role = "EVENT", tier = "Legendary", counter = "stay off the ice or fight low", telegraph = "warn before the ice", timed = false },
	["Shuffle"] = { role = "EVENT", tier = "Legendary", counter = "none; it is chaos", telegraph = "3-2-1 over every head", timed = false },
	["Decoy Duck"] = { role = "CONTROL", tier = "Common", counter = "do not chase the duck", telegraph = "a giant duck stands there", timed = true },
	["Shield"] = { role = "GUARD", tier = "Rare", counter = "flank the wall", telegraph = "the held wall is visible", timed = true },
	["Warp Pearl"] = { role = "MOVE", tier = "Rare", counter = "hit them during the throw", telegraph = "the pearl arc", timed = true },
	["Trampoline"] = { role = "MOVE", tier = "Common", counter = "do not land on it", telegraph = "the pad sits on the pillar", timed = true },
	["Foam Bat"] = { role = "KNOCK", tier = "Common", counter = "step back or Shield", telegraph = "the bat swing", timed = true },
	["Cherry Bomb"] = { role = "KNOCK", tier = "Common", counter = "run out of the blast", telegraph = "the thrown bomb", timed = true },
	["Meteor Mitt"] = { role = "KNOCK", tier = "Rare", counter = "sidestep the lunge", telegraph = "the dash line", timed = true },
	["Comet Caller"] = { role = "KNOCK", tier = "Epic", counter = "leave the ring", telegraph = "ground ring before the comet", timed = true },
	["Snap Trap"] = { role = "CONTROL", tier = "Common", counter = "walk around the ring or Shield", telegraph = "armed ring on the ground", timed = true },
	["Ice Wall"] = { role = "GUARD", tier = "Rare", counter = "shoot around the wall", telegraph = "the wall grows where it lands", timed = true },
}

-- The 28 items leaving the live pool (19 Nov 15 cuts + 5 Nov 15 merges + 4 older). Not deleted.
-- Anything else that is not in ROSTER is shelved too (older historical Tools). This list is the known cut.
M.SHELVED = {
	"Rocket Ride", "Fishing Rod", "Bubble Wand", "Banana Peel",
	"Anchor Line", "Balloon Buddy", "Boombox", "Coco Cannon", "Dash Sneakers", "Echo Bell",
	"Firework Jar", "Frost Shard", "Geyser Whistle", "Gum Wad", "Jack Box", "Magnet Mitt",
	"Party Popper", "Pogo Stick", "Slime Puddle", "Smoke Puff", "Snowball Roll", "Spring Boots",
	"Storm Rod", "Tether Ball", "Tide Trident", "Tornado Totem", "Web Shot", "Zippy Bee",
}

M.BAG = { "KNOCK", "KNOCK", "MOVE", "CONTROL", "GUARD", "FLEX" }

function M.inRoster(name)
	return M.ROSTER[name] ~= nil
end

function M.rosterNames()
	local names = {}
	for name in pairs(M.ROSTER) do
		names[#names + 1] = name
	end
	table.sort(names)
	return names
end

function M.roleCounts()
	local counts = { MOVE = 0, KNOCK = 0, CONTROL = 0, GUARD = 0, EVENT = 0 }
	for _, card in pairs(M.ROSTER) do
		counts[card.role] = (counts[card.role] or 0) + 1
	end
	return counts
end

function M.cap(economyOn)
	return economyOn and M.CAP_ON or M.CAP_OFF
end

function M.heldCount(tools)
	local n = 0
	for _, t in ipairs(tools or {}) do
		if type(t) == "table" then
			if not t.starter then n += 1 end
		elseif t ~= nil then
			n += 1
		end
	end
	return n
end

function M.isFull(tools, economyOn)
	return M.heldCount(tools) >= M.cap(economyOn)
end

-- Starter sword never enters the random pool. Roster switch keeps only the 24 names.
function M.allowedInPool(name, rosterOn, starter)
	if starter then return false end
	if not rosterOn then return true end
	return M.inRoster(name)
end

-- tools: { name, starter, shelved, phase1 }. phase1 marks a Tool this switch parked.
function M.planShelfMoves(tools, rosterOn)
	local moves = {}
	for _, t in ipairs(tools or {}) do
		if rosterOn then
			if not t.starter and not t.shelved and not M.inRoster(t.name) then
				moves[#moves + 1] = { name = t.name, to = "shelf" }
			end
		elseif t.shelved and t.phase1 then
			moves[#moves + 1] = { name = t.name, to = "items" }
		end
	end
	return moves
end

function M.placeGrant(handBusy, economyOn)
	if economyOn and handBusy then return "backpack" end
	if economyOn then return "equip" end
	return "force"
end

-- live is the number the hit would use today (a KnockFix attribute, or nil to use the def's old value).
function M.blendToPlan(name, field, live)
	local item = M.NERF_NOTES[name]
	local row = item and item[field]
	if not row then return live end
	local base = (type(live) == "number") and live or row.old
	return (base + row.planned) / 2
end

-- Outbound leg is s < 0.5. Missing split fields fall back to the single power (old behaviour).
function M.boomerangPower(lab, s)
	if type(lab) ~= "table" then return nil end
	if (s or 0) < 0.5 then return lab.outPower or lab.power end
	return lab.backPower or lab.power
end

function M.newGrantState(nextAt)
	return { nextAt = nextAt, paused = false, remain = nil, bag = {}, draws = 0 }
end

local function captureRemain(state, now, interval)
	if state.nextAt and state.nextAt > now then
		state.remain = state.nextAt - now
	else
		state.remain = state.remain or interval
	end
end

-- Timer pauses while held >= cap. The stored remainder is not eaten by later paused ticks.
-- A grant that fills the bag should be followed by another stepGrant so the new interval is captured whole.
function M.stepGrant(state, now, held, opts)
	local interval = opts.interval
	local cap = opts.cap
	if held >= cap then
		if not state.paused then
			state.paused = true
			captureRemain(state, now, interval)
		end
		return { grant = false, wasted = false, paused = true, pillAt = now + (state.remain or interval) }
	end
	if state.paused then
		state.paused = false
		state.nextAt = now + (state.remain or interval)
		state.remain = nil
	end
	if state.nextAt == nil then
		state.nextAt = now + interval
		return { grant = false, wasted = false, paused = false, pillAt = state.nextAt }
	end
	if now + 1e-6 < state.nextAt then
		return { grant = false, wasted = false, paused = false, pillAt = state.nextAt }
	end
	state.nextAt = now + interval
	return { grant = true, wasted = false, paused = false, pillAt = state.nextAt }
end

-- Old drip: the deadline keeps moving while the bag is full, and that grant is wasted.
function M.legacyTick(state, now, held, opts)
	if state.nextAt == nil then state.nextAt = now + opts.interval end
	if now + 1e-6 < state.nextAt then
		return { grant = false, wasted = false, pillAt = state.nextAt }
	end
	state.nextAt = now + opts.interval
	if held >= opts.cap then
		return { grant = false, wasted = true, pillAt = state.nextAt }
	end
	return { grant = true, wasted = false, pillAt = state.nextAt }
end

function M.refillBag(state, rng)
	local bag = {}
	for i, role in ipairs(M.BAG) do
		bag[i] = role
	end
	for i = #bag, 2, -1 do
		local j = math.floor(rng() * i) + 1
		bag[i], bag[j] = bag[j], bag[i]
	end
	state.bag = bag
end

function M.pickWeighted(cands, rng)
	local total = 0
	for _, c in ipairs(cands) do
		total += c.w
	end
	if total <= 0 then return nil end
	local r = rng() * total
	for _, c in ipairs(cands) do
		r -= c.w
		if r <= 0 then return c.name end
	end
	return cands[#cands].name
end

local function tierWeight(card, spawn)
	if not card or card.role == "EVENT" then return 0 end
	if spawn and card.tier == "Epic" then return 0 end
	return M.TIER_WEIGHT[card.tier] or 0
end

-- economyOn: role bag, events excluded, first draw of a state (or opts.spawn) is never Epic.
-- economy off: uniform over the names the caller already filtered.
function M.pickName(state, names, opts)
	opts = opts or {}
	local rng = opts.rng or math.random
	if #names == 0 then return nil end
	if not opts.economyOn then
		return names[math.floor(rng() * #names) + 1]
	end
	state.draws = (state.draws or 0) + 1
	local spawn = opts.spawn == true or state.draws == 1
	local function candidates(role)
		local out = {}
		for _, name in ipairs(names) do
			local card = M.ROSTER[name]
			if card and card.role == role then
				local w = tierWeight(card, spawn)
				if w > 0 then out[#out + 1] = { name = name, w = w } end
			end
		end
		return out
	end
	for _ = 1, 8 do
		if not state.bag or #state.bag == 0 then M.refillBag(state, rng) end
		local role = table.remove(state.bag, 1)
		if role == "FLEX" then
			role = (rng() < 0.5) and "KNOCK" or "MOVE"
		end
		local picked = M.pickWeighted(candidates(role), rng)
		if picked then return picked end
	end
	local rest = {}
	for _, name in ipairs(names) do
		local card = M.ROSTER[name]
		local w = tierWeight(card, spawn)
		if w > 0 then rest[#rest + 1] = { name = name, w = w } end
	end
	return M.pickWeighted(rest, rng)
end

function M.rngFrom(seed)
	local s = seed % 2147483647
	if s <= 0 then s += 2147483646 end
	return function()
		s = (1103515245 * s + 12345) % 2147483648
		return s / 2147483648
	end
end

-- Copy role cards and (when tune is on) the halfway numbers onto defs. Never touches anims or sounds.
function M.overlay(Defs, opts)
	opts = opts or {}
	local tune = opts.tune ~= false
	Defs.Roster = {}
	for name, card in pairs(M.ROSTER) do
		Defs.Roster[name] = card
	end
	Defs.Phase1Shelved = {}
	for _, name in ipairs(M.SHELVED) do
		Defs.Phase1Shelved[name] = true
	end
	if type(Defs.Items) ~= "table" then return Defs end
	for _, d in pairs(Defs.Items) do
		if type(d) == "table" and type(d.tool) == "string" then
			local card = M.ROSTER[d.tool]
			if card then
				d.role = card.role
				d.tier = card.tier
				d.counter = card.counter
				d.telegraph = card.telegraph
				d.timed = card.timed
				if tune and card.retier and d.ui then
					d.ui.rarity = card.tier
				end
				local numbers = M.TUNING[d.tool]
				if tune and numbers and type(d.lab) == "table" then
					for k, v in pairs(numbers) do
						d.lab[k] = v
					end
				end
			end
			local parity = M.PARITY[d.tool]
			if parity then
				d.cooldown = parity.cooldown
				if type(d.lab) == "table" then d.lab.cooldown = parity.cooldown end
			end
		end
	end
	return Defs
end

-- Projectile step: callers iterate step.keys, and spawns during the step go to step.born.
function M.beginStep(live)
	local keys = {}
	for key, on in pairs(live) do
		if on then keys[#keys + 1] = key end
	end
	return { keys = keys, born = {} }
end

function M.noteSpawn(step, obj)
	step.born[#step.born + 1] = obj
end

function M.endStep(live, step)
	for _, obj in ipairs(step.born) do
		live[obj] = true
	end
end

function M.shouldFireStrike(situation)
	if situation.stopped or not situation.genMatch or not situation.liveOn then return false end
	if situation.hasOwner and not situation.ownerActive then return false end
	return true
end

function M.newStrike()
	return { cancelled = false, fired = false }
end

function M.cancelStrike(strike, onCancel)
	if strike.fired or strike.cancelled then return false end
	strike.cancelled = true
	if onCancel then onCancel() end
	return true
end

function M.releaseStrike(strike, situation)
	if strike.fired or strike.cancelled then return "noop" end
	if not M.shouldFireStrike(situation) then
		M.cancelStrike(strike, situation.onCancel)
		return "cancel"
	end
	strike.fired = true
	return "fire"
end

-- A shielded trip returns false from onTrip. The trap stays armed; anything else consumes it.
function M.trapShouldConsume(tripRejected)
	return tripRejected ~= true
end

function M.losExclude(rayExcludeList, target)
	local out = {}
	for _, inst in ipairs(rayExcludeList or {}) do
		out[#out + 1] = inst
	end
	if target ~= nil then
		local seen = false
		for _, inst in ipairs(out) do
			if inst == target then seen = true break end
		end
		if not seen then out[#out + 1] = target end
	end
	return out
end

function M.ownedIndexes(list, owner)
	local indexes = {}
	for i, entry in ipairs(list or {}) do
		if entry.owner == owner then indexes[#indexes + 1] = i end
	end
	return indexes
end

function M.bodiesToHook(playerChars, botModels)
	local out = {}
	for _, char in ipairs(playerChars or {}) do
		out[#out + 1] = char
	end
	for _, bot in ipairs(botModels or {}) do
		out[#out + 1] = bot
	end
	return out
end

return M
