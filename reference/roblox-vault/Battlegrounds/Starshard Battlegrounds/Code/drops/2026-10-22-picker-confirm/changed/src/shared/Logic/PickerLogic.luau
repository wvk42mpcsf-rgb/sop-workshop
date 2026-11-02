--!strict
-- Client-only selection bookkeeping. Only a matching server result confirms a pick;
-- profiles, button clicks and stale callbacks never acknowledge it.
local PickerLogic = {}
PickerLogic.Timeout = 8
export type Pending = { id: number, hero: string }
export type State = { serial: number, pending: Pending?, confirmed: boolean }
function PickerLogic.new(): State
	return { serial = 0, pending = nil, confirmed = false }
end
function PickerLogic.begin(state: State, hero: string): Pending?
	if state.pending then
		return nil
	end
	state.serial = state.serial % 4294967295 + 1
	local pending = { id = state.serial, hero = hero }
	state.pending = pending
	return pending
end
function PickerLogic.resolve(state: State, id: number, hero: string, accepted: boolean): boolean
	local pending = state.pending
	if not pending or pending.id ~= id or pending.hero ~= hero then
		return false
	end
	state.pending = nil
	if accepted then
		state.confirmed = true
	end
	return true
end
function PickerLogic.expire(state: State, id: number): boolean
	if not state.pending or state.pending.id ~= id then
		return false
	end
	state.pending = nil
	return true
end
return PickerLogic
