--!strict
-- codex/ui-overhaul-r1: pure HUD meter logic (Lune-tested) behind UI/Hud and UI/Theme.
--   cooldownText / cooldownFraction   the number on a cooling slot (>= 10 s whole seconds, < 10 s one decimal)
--   sweep(remaining)                  the two half-masks of a clockwise radial cooldown sweep (UIGradient rotations)
--   newTrail / stepTrail              the health damage-trail chip: holds at the old value, then drains to the fill
--   healthTone                        "full" / "mid" / "low" fill colour band
--   koLine                            one kid-safe KO feed row as RichText (names escaped)
local Palette = require("../Visual/Palette")

local HudMeters = {}

-- Damage trail: after a hit the pale chip waits TRAIL_HOLD seconds at the old health, then shrinks at TRAIL_DRAIN
-- (fraction of the bar per second). Healing snaps it to the fill. Under Reduced Motion it waits, then snaps.
HudMeters.TRAIL_HOLD = 0.45
HudMeters.TRAIL_DRAIN = 0.9
HudMeters.FEED_LIFE = 6
HudMeters.FEED_MAX = 3 -- graphics-r1 (UI Study 4.5): three rows keep the top-right quiet

function HudMeters.cooldownText(left: number): string
	if left ~= left or left <= 0.05 then
		return ""
	elseif left < 10 then
		return string.format("%.1f", left)
	end
	return tostring(math.ceil(left))
end

-- Remaining share of the cooldown, 0..1 (0 = ready). Unknown or zero totals read as 1 while anything is left.
function HudMeters.cooldownFraction(left: number, total: number?): number
	if left ~= left or left <= 0 then
		return 0
	end
	local whole = total or 0
	if whole <= 0 then
		return 1
	end
	return math.clamp(left / whole, 0, 1)
end

export type Sweep = { right: boolean, rightRotation: number, left: boolean, leftRotation: number }

-- A clockwise sweep that starts full at 12 o'clock and empties clockwise. Each half of the slot holds a dark square
-- whose UIGradient is opaque on one side of a line through the centre (Transparency 0 below 0.5, 1 above);
-- rotating that gradient by r darkens the clock angles (r - 180, r). The dark wedge is (theta, 360) with
-- theta = (1 - remaining) * 360: the right half shows (theta, 180) while remaining >= 0.5, the left half is
-- fully dark until then and shows (theta, 360) after.
function HudMeters.sweep(remaining: number): Sweep
	local p = if remaining ~= remaining then 0 else math.clamp(remaining, 0, 1)
	if p <= 0 then
		return { right = false, rightRotation = 0, left = false, leftRotation = 0 }
	end
	local theta = (1 - p) * 360
	if p >= 0.5 then
		return { right = true, rightRotation = (theta + 180) % 360, left = true, leftRotation = 0 }
	end
	return { right = false, rightRotation = 0, left = true, leftRotation = (theta + 180) % 360 }
end

-- Is the clock angle (degrees clockwise from 12 o'clock) dark for a gradient rotated by `rotation`? (spec helper)
function HudMeters.darkAt(angle: number, rotation: number): boolean
	local a = math.rad(angle - rotation)
	return math.sin(a) < -1e-9
end

export type Trail = { value: number, goal: number, hold: number }

function HudMeters.newTrail(fraction: number): Trail
	local f = math.clamp(fraction, 0, 1)
	return { value = f, goal = f, hold = 0 }
end

-- One frame of the trail. `target` is the current health fraction. A new drop (target below the last target)
-- restarts the hold; healing snaps the trail to the fill; otherwise it holds, then drains (snaps under
-- Reduced Motion: no UI animation, the chip still shows for the hold so the hit stays readable).
function HudMeters.stepTrail(trail: Trail, target: number, dt: number, reducedMotion: boolean?): Trail
	local goal = math.clamp(if target ~= target then 0 else target, 0, 1)
	if goal >= trail.value then
		trail.value, trail.goal, trail.hold = goal, goal, 0
		return trail
	end
	if goal < trail.goal - 1e-6 then
		trail.hold = HudMeters.TRAIL_HOLD
	end
	trail.goal = goal
	if trail.hold > 0 then
		trail.hold = math.max(0, trail.hold - dt)
		return trail
	end
	trail.value = if reducedMotion then goal else math.max(goal, trail.value - HudMeters.TRAIL_DRAIN * dt)
	return trail
end

export type Tone = "full" | "mid" | "low"

function HudMeters.healthTone(hp: number, max: number, lowThreshold: number): Tone
	if hp <= lowThreshold then
		return "low"
	elseif max > 0 and hp / max <= 0.5 then
		return "mid"
	end
	return "full"
end

-- RichText-safe display name.
function HudMeters.escape(text: string): string
	return (
		string.gsub(text, "[&<>\"']", {
			["&"] = "&amp;",
			["<"] = "&lt;",
			[">"] = "&gt;",
			['"'] = "&quot;",
			["'"] = "&apos;",
		})
	)
end

export type FeedLine = { text: string, mine: boolean }

-- "Attacker  KO  Victim" (or "Victim  was knocked out" with no attacker). Kid-safe words only. Rows that involve
-- the local player get mine = true (gold accent) so a player sees their own KOs at a glance.
function HudMeters.koLine(attacker: string, victim: string, me: string?): FeedLine
	local pale = Palette.hex(Palette.pale)
	local dim = Palette.hex(Palette.subdued)
	local gold = Palette.hex(Palette.gold)
	local mine = me ~= nil and me ~= "" and (attacker == me or victim == me)
	local v = HudMeters.escape(victim)
	if attacker == "" then
		return {
			text = `<font color="{pale}"><b>{v}</b></font>  <font color="{dim}">was knocked out</font>`,
			mine = mine,
		}
	end
	local a = HudMeters.escape(attacker)
	return {
		text = `<font color="{pale}"><b>{a}</b></font>  <font color="{gold}"><b>KO</b></font>  <font color="{dim}"><b>{v}</b></font>`,
		mine = mine,
	}
end

-- codex/ui-overhaul-r2 (battlegrounds-style hit counter): the screen-space combo counter for the local player's
-- own server-confirmed combo (HitFx.Combo, never counted on the client). Shows from `min` hits, holds HOLD
-- seconds after the last hit, and steps colour white -> gold -> hot at 5 / 10 hits (a colour step, not a flash).
export type ComboTone = "base" | "gold" | "hot"
export type Combo = { count: number, lastAt: number }

HudMeters.COMBO_HOLD = 1.6

function HudMeters.newCombo(): Combo
	return { count = 0, lastAt = -math.huge }
end

-- A confirmed hit with the server's combo count. A smaller count means a new combo started.
function HudMeters.comboHit(combo: Combo, count: number?, now: number): Combo
	if type(count) ~= "number" or count ~= count or count < 1 then
		return combo
	end
	combo.count = math.floor(count)
	combo.lastAt = now
	return combo
end

function HudMeters.comboVisible(combo: Combo, now: number, min: number): boolean
	return combo.count >= min and now - combo.lastAt <= HudMeters.COMBO_HOLD
end

function HudMeters.comboTone(count: number): ComboTone
	return if count >= 10 then "hot" elseif count >= 5 then "gold" else "base"
end

-- graphics-r1 (TSB/JJS UI Study 4.2 / 4.3): pure rules behind the slim fight HUD.

-- The slim HP bar's colour band: green, then yellow at 60%, then red at 30%.
function HudMeters.slimTone(hp: number, max: number): Tone
	local f = if max > 0 then hp / max else 0
	if f ~= f or f <= 0.3 then
		return "low"
	elseif f <= 0.6 then
		return "mid"
	end
	return "full"
end

HudMeters.HP_HIDE_AFTER = 3

-- The HP bar hides at full health once the fighter has been out of combat for HP_HIDE_AFTER seconds
-- (`lastCombatAt` = the last time HP changed or the fighter was not Free).
function HudMeters.hpVisible(hp: number, max: number, now: number, lastCombatAt: number): boolean
	if hp < max then
		return true
	end
	return now - lastCombatAt < HudMeters.HP_HIDE_AFTER
end

HudMeters.READY_PERIOD = 1.2

-- The Surge-ready outline: breathes 1 -> 2 px on a 1.2 s cosine (a width change, never a flash); a steady 2 px
-- under Reduced Motion.
function HudMeters.readyStroke(t: number, reducedMotion: boolean?): number
	if reducedMotion or t ~= t then
		return 2
	end
	return 1.5 - 0.5 * math.cos(2 * math.pi * (t % HudMeters.READY_PERIOD) / HudMeters.READY_PERIOD)
end

HudMeters.HINT_LIFE = 4

-- The "Pick a hero" reminder (top centre): shows for HINT_LIFE seconds after it is due, never in a fight.
function HudMeters.hintVisible(due: boolean, dueAt: number, now: number, inCombat: boolean): boolean
	return due and not inCombat and now - dueAt < HudMeters.HINT_LIFE
end

-- Hotbar box key chip: hidden when the key is the box's own number (keyboard 1-4), shown for gamepad / others.
function HudMeters.slotKey(index: number, key: string?): string?
	if key == nil or key == "" or key == tostring(index) then
		return nil
	end
	return key
end

return table.freeze(HudMeters)
