--!strict
-- Billboard popup pool (codex/ui-polish, TikTok triage "combo popups"). Pure ledger and style rules; the client
-- instances live in Vfx/VfxBudget, the one effects-budget owner. Every popup (damage number, hit word, combo
-- count, BONKED!) takes a slot here, so a viewer never holds more than Config.Ui.PopupCap[tier] live popups and
-- never creates more instances than that: slots are reused, lowest index first.
--
-- A full pool recycles its lowest-priority popup (oldest first). Popups about the local player rank higher, so a
-- crowd's numbers can't push yours off screen; a newcomer that ranks below every live popup is refused.
-- Combo text comes only from the server's HitFx.Combo (the client never counts hits itself).
export type Tier = "Low" | "Medium" | "High"

export type Slot = { token: number, priority: number, startedAt: number, expiresAt: number }

export type Pool = {
	cap: number,
	slots: { [number]: Slot },
	nextToken: number,
	made: number, -- highest slot index ever handed out = billboard instances the client has built
}

export type Style = {
	bounce: boolean, -- pop-in scale overshoot
	startScale: number,
	rise: number, -- studs the popup drifts up over its life
	jitter: number, -- studs of random sideways offset
	plain: boolean, -- plain body font and a thin outline (Low)
	stroke: number,
	tilt: number, -- r2: max degrees of random tilt (battlegrounds-style damage numbers); 0 = level
}

export type UiConfig = { PopupCap: { [string]: number }, ComboMin: number }

local PopupPool = {}

-- Priorities (higher survives longer when the pool is full).
PopupPool.Priority = table.freeze({ Other = 1, Mine = 2, Combo = 3, Ko = 4 })

-- The only words a popup ever shows besides numbers and HitFx kinds: comic, kid-safe, no taunts.
PopupPool.WORDS = table.freeze({ "POW!", "BAM!", "BONK!", "WHAM!", "ZAP!" })

function PopupPool.cap(tier: string, config: UiConfig): number
	return config.PopupCap[tier] or config.PopupCap.Low
end

function PopupPool.new(cap: number): Pool
	return { cap = math.max(0, cap), slots = {}, nextToken = 0, made = 0 }
end

local function free(slot: Slot?, now: number): boolean
	return slot == nil or slot.expiresAt <= now
end

-- Changes the cap (tier change). Returns the slot indices now above the cap; the caller destroys their
-- instances, so a tier drop also drops the built instances.
function PopupPool.setCap(pool: Pool, cap: number): { number }
	local dropped = {}
	cap = math.max(0, cap)
	for index = cap + 1, pool.made do
		pool.slots[index] = nil
		table.insert(dropped, index)
	end
	pool.cap = cap
	pool.made = math.min(pool.made, cap)
	return dropped
end

-- Takes a slot for a popup living `life` seconds. Returns (slotIndex, token), or nil when refused.
function PopupPool.acquire(pool: Pool, now: number, priority: number, life: number): (number?, number?)
	local chosen: number? = nil
	for index = 1, pool.cap do
		if free(pool.slots[index], now) then
			chosen = index
			break
		end
	end
	if chosen == nil then
		local victim: number? = nil
		for index = 1, pool.cap do
			local slot = pool.slots[index]
			local best = if victim then pool.slots[victim] else nil
			if
				best == nil
				or slot.priority < best.priority
				or (slot.priority == best.priority and slot.startedAt < best.startedAt)
			then
				victim = index
			end
		end
		if victim == nil or pool.slots[victim].priority > priority then
			return nil, nil
		end
		chosen = victim
	end
	local index = chosen :: number
	pool.nextToken += 1
	pool.slots[index] = { token = pool.nextToken, priority = priority, startedAt = now, expiresAt = now + life }
	pool.made = math.max(pool.made, index)
	return index, pool.nextToken
end

-- Frees a slot if `token` still owns it (a recycled slot's old timer is a no-op). Returns true when freed.
function PopupPool.release(pool: Pool, index: number, token: number): boolean
	local slot = pool.slots[index]
	if slot and slot.token == token then
		pool.slots[index] = nil
		return true
	end
	return false
end

function PopupPool.owns(pool: Pool, index: number, token: number): boolean
	local slot = pool.slots[index]
	return slot ~= nil and slot.token == token
end

function PopupPool.live(pool: Pool, now: number): number
	local count = 0
	for index = 1, pool.cap do
		if not free(pool.slots[index], now) then
			count += 1
		end
	end
	return count
end

-- How a popup moves. codex/ui-overhaul-r2 (battlegrounds style): numbers SLAM in (start big, snap down to size),
-- with a thick dark outline and a small random tilt, then drift up and fade. ReducedMotion: static (no slam, no
-- rise, no jitter, no tilt, never a shake). Low: plain text, no slam, no tilt. Nothing here ever shakes or
-- flashes; the camera's shake belongs to Controllers/SurgeCamera alone.
function PopupPool.style(tier: string, reducedMotion: boolean): Style
	local low = tier == "Low"
	local stroke = if low then 2 else 3.5
	if reducedMotion then
		return { bounce = false, startScale = 1, rise = 0, jitter = 0, plain = low, stroke = stroke, tilt = 0 }
	end
	return {
		bounce = not low,
		startScale = if low then 1 else 1.6,
		rise = if low then 1.5 else 2.2,
		jitter = if low then 0 else 1,
		plain = low,
		stroke = stroke,
		tilt = if low then 0 else 8,
	}
end

-- Damage as shown: whole numbers stay whole ("12"), fractional hits keep one decimal ("7.5").
function PopupPool.damageText(damage: number): string
	if damage ~= damage or damage <= 0 then
		return ""
	end
	local tenths = math.floor(damage * 10 + 0.5)
	if tenths % 10 == 0 then
		return tostring(tenths // 10)
	end
	return string.format("%.1f", tenths / 10)
end

-- The combo popup text for a server-confirmed combo count, or nil below the threshold. r2: "N HITS" (the HUD
-- hit counter shows my own combos; this billboard is for combos I'm not landing).
function PopupPool.comboText(combo: number?, config: UiConfig): string?
	if type(combo) ~= "number" or combo < config.ComboMin then
		return nil
	end
	return `{math.floor(combo)} HITS`
end

return table.freeze(PopupPool)
