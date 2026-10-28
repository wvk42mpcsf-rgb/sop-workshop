--!strict
-- The hero picker's flow (R177, Lead Dev's Codex picker-hint drop), pure so tests run it in Lune; UI/CharacterSelect
-- and Controllers/Input drive it.
--   * "Pick a hero to fight" shows while the picker is open until the server has confirmed a pick, and as a HUD
--     notice when someone tries to attack with no hero (throttled to one per NudgeCooldown).
--   * PLAY only sends the request and marks it pending; the picker hides when the server answers Ok
--     (Net.HeroSelected), never on SelectHero itself. A refusal clears pending and keeps the picker open (the
--     server's Notice says why). A pending request with no answer times out after PendingTimeout, picker open.
-- R178 (picker-confirm, ported from the ChatGPT/Codex picker patch that Jarvis test-ran):
--   * Every PLAY gets a fresh nonzero u32 RequestId. Net.SelectHero carries it and the server echoes it in
--     Net.HeroSelected; only the answer to the request in flight counts. Stale, duplicate or unsolicited answers
--     are ignored, so a late reply can never close (or fail) a newer retry.
--   * Onboarding: `confirmed` is set by the first matching server Ok and lives as long as the client session
--     (CharacterSelect's flow is created once, outside the character), so it survives respawns. Until then the
--     picker hint shows whenever the picker is open and the HUD keeps a reminder while it is closed
--     (reminderVisible). A later refused swap never undoes it.
--   * PendingTimeout is 8 s: the server answers only after HeroService.spawn returns, which yields on
--     RequestStreamAroundAsync + LoadCharacterAsync and can wait up to 5 s per part for the new rig, so a slow
--     phone or a cold server can need more than 5 s for a legitimate swap.
-- R178 review fix (Picker Confirm Review should-fix): closing the picker (BACK) ends that picker session. The
-- request in flight loses its right to close a later, reopened picker and PLAY works again at once, but a late Ok
-- for it still completes onboarding (the server really did equip the hero). Recorded as closedId/closedHero.
local PickerFlow = {}

PickerFlow.HINT = "Pick a hero to fight"
PickerFlow.REMINDER = "Pick a hero to fight · HEROES"
PickerFlow.TIMEOUT_NOTICE = "No answer from the server yet. Tap PLAY to try again."
PickerFlow.PendingTimeout = 8
PickerFlow.NudgeCooldown = 2.5
PickerFlow.MaxRequestId = 4294967295 -- u32 on the wire; 0 is never used

export type Flow = {
	open: boolean,
	pending: string?,
	pendingId: number?, -- RequestId of the request in flight
	pendingAt: number,
	serial: number, -- the last RequestId handed out
	expiredId: number?, -- the last request that timed out with nothing newer sent since
	closedId: number?, -- the request that was in flight when the picker was closed (BACK)
	closedHero: string?,
	confirmed: string?, -- the last hero the server confirmed for this picker (onboarding done when set)
	nudgeAt: number,
}

export type PlayResult = "fire" | "locked" | "pending"
export type ResultAction = "close" | "stay" | "ignore"
export type AttackAction = "picker" | "notice" | "none"

function PickerFlow.new(): Flow
	return {
		open = false,
		pending = nil,
		pendingId = nil,
		pendingAt = -math.huge,
		serial = 0,
		expiredId = nil,
		closedId = nil,
		closedHero = nil,
		confirmed = nil,
		nudgeAt = -math.huge,
	}
end

function PickerFlow.setOpen(flow: Flow, open: boolean)
	if not open and flow.pending ~= nil then
		flow.closedId = flow.pendingId
		flow.closedHero = flow.pending
		flow.pending = nil
		flow.pendingId = nil
	end
	flow.open = open
end

-- The hint inside the picker: only until the server has confirmed a pick.
function PickerFlow.hintVisible(flow: Flow): boolean
	return flow.open and flow.confirmed == nil
end

-- The HUD reminder: no confirmed pick yet and the picker is closed.
function PickerFlow.reminderVisible(confirmed: boolean, pickerOpen: boolean): boolean
	return not confirmed and not pickerOpen
end

-- PLAY pressed for `hero`. "fire" = send Net.SelectHero { Hero = hero, RequestId = <second value> } now (and keep
-- the picker open until the answer). Repeated taps while a request is in flight send nothing.
function PickerFlow.requestPlay(flow: Flow, hero: string, owned: boolean, now: number): (PlayResult, number?)
	if not owned then
		return "locked", nil
	end
	if flow.pending ~= nil and now - flow.pendingAt < PickerFlow.PendingTimeout then
		return "pending", nil
	end
	flow.serial = flow.serial % PickerFlow.MaxRequestId + 1
	flow.pending = hero
	flow.pendingId = flow.serial
	flow.pendingAt = now
	flow.expiredId = nil
	return "fire", flow.serial
end

-- The server's Net.HeroSelected answer.
function PickerFlow.onResult(flow: Flow, requestId: number, hero: string, ok: boolean): ResultAction
	if flow.pending ~= nil and flow.pendingId == requestId and flow.pending == hero then
		flow.pending = nil
		flow.pendingId = nil
		if ok then
			flow.confirmed = hero
			return if flow.open then "close" else "ignore"
		end
		return "stay"
	end
	-- A late Ok for the latest request, after it timed out and before any retry: the server really did equip the
	-- hero, so onboarding is done, but the picker is left as the player has it now.
	if ok and flow.pending == nil and flow.expiredId == requestId then
		flow.expiredId = nil
		flow.confirmed = hero
	end
	-- A late Ok for the request that was in flight when the picker was closed: onboarding is done, the picker
	-- (closed, or reopened since) is left alone.
	if flow.closedId ~= nil and flow.closedId == requestId and flow.closedHero == hero then
		flow.closedId = nil
		flow.closedHero = nil
		if ok then
			flow.confirmed = hero
		end
	end
	return "ignore" -- stale, duplicate or unsolicited: never closes or fails the picker
end

-- True when request `requestId` is still the one in flight and has gone unanswered too long (the picker stays
-- open; PLAY works again). A timer left over from an older request never cancels a newer one.
function PickerFlow.expire(flow: Flow, requestId: number, now: number): boolean
	if flow.pending ~= nil and flow.pendingId == requestId and now - flow.pendingAt >= PickerFlow.PendingTimeout then
		flow.pending = nil
		flow.pendingId = nil
		flow.expiredId = requestId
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

-- R295 MUST FIX 1: any full menu (the hero picker, the Shop, Settings) hides the whole StarshardHud (top chip row,
-- bars, hotbar, touch cluster, combo, feed) and blocks combat input, so nothing shows through or fires under it.
function PickerFlow.menuOpen(selectOpen: boolean?, shopOpen: boolean?, settingsOpen: boolean?): boolean
	return selectOpen == true or shopOpen == true or settingsOpen == true
end

-- What an input does while a menu is open: "Select" (H) still toggles the picker, a held Block may still be let go
-- (so a guard never sticks on), everything else is swallowed.
function PickerFlow.menuInput(action: string, down: boolean, blockHeld: boolean): "pass" | "release" | "drop"
	if action == "Select" then
		return "pass"
	end
	if action == "Block" and not down and blockHeld then
		return "release"
	end
	return "drop"
end

-- R304 MUST FIX: one shared release for held inputs when any menu opens. Holding F and opening Settings (or the
-- Shop, or the picker) without letting go used to leave the guard down until a later End, Cancel or focus loss.
-- Input keeps its held actions in a HeldInput; every menu change goes through menuChanged, and the closed -> open
-- edge hands back each held action exactly once (and forgets it), so the caller sends one release per action.
-- Re-notifies, menu -> menu switches and closes hand back nothing, so there is no double release; a later End of
-- the key under the menu is "drop" (nothing is held any more), so nothing sticks either.
PickerFlow.HeldActions = { Block = true } :: { [string]: boolean } -- inputs with a server-visible held state

export type HeldInput = { open: boolean, held: { [string]: true } }

function PickerFlow.newHeldInput(): HeldInput
	return { open = false, held = {} }
end

function PickerFlow.isHeld(h: HeldInput, action: string): boolean
	return h.held[action] == true
end

-- Record a held-action edge that went through. True when the state changed (the caller sends exactly that edge).
function PickerFlow.setHeld(h: HeldInput, action: string, down: boolean): boolean
	if not PickerFlow.HeldActions[action] then
		return false
	end
	if (h.held[action] == true) == down then
		return false
	end
	if down then
		h.held[action] = true
	else
		h.held[action] = nil
	end
	return true
end

-- The menu state changed (any of picker / Shop / Settings). Returns the held actions to release, sorted; only the
-- closed -> open edge returns anything.
function PickerFlow.menuChanged(h: HeldInput, open: boolean): { string }
	local was = h.open
	h.open = open
	local out = {}
	if not open or was then
		return out
	end
	for action in h.held do
		table.insert(out, action)
	end
	table.sort(out)
	table.clear(h.held)
	return out
end

return PickerFlow
