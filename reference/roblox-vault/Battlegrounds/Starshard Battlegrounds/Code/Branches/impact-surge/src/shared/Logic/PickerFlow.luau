--!strict
-- The hero picker's flow (R177, Lead Dev's Codex picker-hint drop), pure so tests run it in Lune; UI/CharacterSelect
-- and Controllers/Input drive it.
--   * "Pick a hero to fight" shows while the picker is open, and as a HUD notice when someone tries to attack
--     with no hero (throttled to one per NudgeCooldown).
--   * PLAY only sends the request and marks it pending; the picker hides when the server answers Ok
--     (Net.HeroSelected), never on SelectHero itself. A refusal clears pending and keeps the picker open (the
--     server's Notice says why). A pending request with no answer times out after PendingTimeout, picker open.
local PickerFlow = {}

PickerFlow.HINT = "Pick a hero to fight"
PickerFlow.PendingTimeout = 5
PickerFlow.NudgeCooldown = 2.5

export type Flow = {
	open: boolean,
	pending: string?,
	pendingAt: number,
	confirmed: string?, -- the last hero the server confirmed
	nudgeAt: number,
}

export type PlayResult = "fire" | "locked" | "pending"
export type ResultAction = "close" | "stay" | "ignore"
export type AttackAction = "picker" | "notice" | "none"

function PickerFlow.new(): Flow
	return { open = false, pending = nil, pendingAt = -math.huge, confirmed = nil, nudgeAt = -math.huge }
end

function PickerFlow.setOpen(flow: Flow, open: boolean)
	flow.open = open
end

function PickerFlow.hintVisible(flow: Flow): boolean
	return flow.open
end

-- PLAY pressed for `hero`. "fire" = send SelectHero now (and keep the picker open until the answer).
function PickerFlow.requestPlay(flow: Flow, hero: string, owned: boolean, now: number): PlayResult
	if not owned then
		return "locked"
	end
	if flow.pending ~= nil and now - flow.pendingAt < PickerFlow.PendingTimeout then
		return "pending"
	end
	flow.pending = hero
	flow.pendingAt = now
	return "fire"
end

-- The server's Net.HeroSelected answer.
function PickerFlow.onResult(flow: Flow, hero: string, ok: boolean): ResultAction
	local wasPending = flow.pending
	if ok then
		flow.confirmed = hero
		if wasPending == hero then
			flow.pending = nil
			return if flow.open then "close" else "ignore"
		end
		return "ignore" -- an answer for something this picker didn't ask for: never closes it
	end
	if wasPending == hero then
		flow.pending = nil
		return "stay"
	end
	return "ignore"
end

-- True when a pending request has gone unanswered too long (the picker stays open; PLAY works again).
function PickerFlow.expire(flow: Flow, now: number): boolean
	if flow.pending ~= nil and now - flow.pendingAt >= PickerFlow.PendingTimeout then
		flow.pending = nil
		return true
	end
	return false
end

-- An attack input. "picker" = the picker is open (input is blocked; the hint is already on screen);
-- "notice" = no hero yet, show the hint as a HUD notice; "none" = nothing to show.
function PickerFlow.attackBlocked(flow: Flow, hasHero: boolean, now: number): AttackAction
	if flow.open then
		return "picker"
	end
	if hasHero or now - flow.nudgeAt < PickerFlow.NudgeCooldown then
		return "none"
	end
	flow.nudgeAt = now
	return "notice"
end

return PickerFlow
