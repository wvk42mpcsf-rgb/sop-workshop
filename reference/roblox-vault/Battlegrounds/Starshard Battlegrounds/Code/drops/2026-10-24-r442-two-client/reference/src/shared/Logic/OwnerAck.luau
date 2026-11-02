--!strict
-- Author: Lead Dev's Codex. Correlation/presentation ledger only; no combat authority.
-- A rig is an opaque identity (Model in Roblox; a table in pure tests).
local OwnerAck = {}
export type Ticket = { gen: number?, at: number, expired: boolean }
export type State = {
	rig: any,
	nextId: number,
	latest: number,
	sequence: number,
	tickets: { [number]: Ticket },
	order: { number },
}
export type Result = {
	Rig: any,
	RequestId: number,
	Sequence: number,
	Ok: boolean,
	Move: string,
	Chain: number,
	BusyAt: number,
	M1EndAt: number,
}
export type Decision = {
	kind: string,
	ticket: Ticket?,
	newer: boolean,
}
local MAX = 4294967295
local CAPACITY = 32

function OwnerAck.new(): State
	return { rig = nil, nextId = 0, latest = 0, sequence = 0, tickets = {}, order = {} }
end

function OwnerAck.bind(s: State, rig: any)
	if s.rig == rig then
		return
	end
	s.rig = rig
	s.latest = 0
	s.sequence = 0
	s.tickets = {}
	s.order = {}
	-- IDs survive respawn. Exhaustion fails closed; wrapping could correlate old traffic.
end

function OwnerAck.issue(s: State, rig: any, at: number): number?
	OwnerAck.bind(s, rig)
	if rig == nil or s.nextId >= MAX then
		return nil
	end
	s.nextId += 1
	local id = s.nextId
	s.latest = id
	s.tickets[id] = { gen = nil, at = at, expired = false }
	table.insert(s.order, id)
	if #s.order > CAPACITY then
		local old = table.remove(s.order, 1)
		if old then
			s.tickets[old] = nil
		end
	end
	return id
end

function OwnerAck.predicted(s: State, id: number, gen: number)
	local ticket = s.tickets[id]
	if ticket then
		ticket.gen = gen
	end
end

function OwnerAck.expire(s: State, gen: number)
	for _, ticket in s.tickets do
		if ticket.gen == gen then
			ticket.expired = true
		end
	end
end

-- No client-supplied id orders authoritative actions. Sequence is per-rig, server-owned.
function OwnerAck.receive(s: State, r: Result): Decision
	local ignored: Decision = { kind = "ignore", ticket = nil, newer = false }
	if s.rig == nil or r.Rig ~= s.rig then
		return ignored
	end
	local ticket = s.tickets[r.RequestId]
	if r.RequestId ~= 0 and ticket == nil then
		return ignored -- duplicate, evicted, or unsolicited id
	end
	if r.Ok and r.Sequence <= s.sequence then
		return ignored
	end
	if not r.Ok and r.Sequence < s.sequence then
		return ignored -- an old refusal cannot undo a newer accepted action
	end
	if r.RequestId ~= 0 then
		s.tickets[r.RequestId] = nil
	end
	local newer = s.latest > r.RequestId
	if not r.Ok then
		return { kind = "refuse", ticket = ticket, newer = newer }
	end
	s.sequence = r.Sequence
	-- Unsolicited server actions (dash, behavior, dummy-driven requests) are authoritative too.
	if r.RequestId == 0 then
		return { kind = "server", ticket = nil, newer = false }
	end
	if newer or (ticket and ticket.expired) then
		return { kind = "reconcile", ticket = ticket, newer = newer }
	end
	return { kind = "present", ticket = ticket, newer = false }
end

-- v39d MUST-FIX (R430 review): what the owner's client does with a decision, pure so it is testable.
-- `matches`: the decision's ticket is the pending prediction. An accepted result for the pending press is ALWAYS
-- settled and presented, even when a newer press exists (that newer press was not predicted, or `pending` would be
-- it); the drop faded it as "reconcile", so mashing inside one round trip cut the player's own accepted swing.
export type Plan = { fadePending: boolean, settle: boolean, present: boolean }
function OwnerAck.plan(kind: string, matches: boolean, hasPending: boolean): Plan
	if kind == "refuse" then
		return { fadePending = matches, settle = false, present = false }
	end
	if (kind == "present" or kind == "reconcile") and matches then
		return { fadePending = false, settle = true, present = true }
	end
	if kind == "server" or kind == "present" then
		-- another action started first: a pending (older) prediction cannot also be running
		return { fadePending = hasPending, settle = false, present = true }
	end
	-- "reconcile" without a match (a newer press is pending, or this one already expired): baseline only
	return { fadePending = false, settle = false, present = false }
end

return OwnerAck
