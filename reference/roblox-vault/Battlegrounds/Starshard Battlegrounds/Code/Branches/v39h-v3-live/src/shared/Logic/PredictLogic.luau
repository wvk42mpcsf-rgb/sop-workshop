--!strict
-- Gap 1 (Claude, Starshard Feel Gap Review 2026-10-23; branch codex/predicted-pose): the LOCAL player's own attack
-- pose starts on the press instead of one round trip later on the server's MoveFx. Presentation only: the press
-- still goes to the server unchanged (Net.UseMove), the server still decides everything (move, hits, damage,
-- timing, cooldowns), HitFx effects still wait for the server, and other players only ever see server MoveFx.
--
--   press        a predicted pose + whoosh + smear start, tagged with a local generation number
--   serverMove   the server's own MoveFx for us: "adopt" (same move, keep the pose's age: no restart, no second
--                whoosh), "replace" (a different move: the server's wins) or "none" (nothing predicted)
--   expire       no MoveFx within min(ping, RejectPingCap) + RejectBase: the server refused (cooldown race, stun,
--                parried out); the pose blends out over BlendOut and the whoosh / smear are cancelled
--
-- The predictor mirrors FighterState.tryMove's M1 chain from what the server CONFIRMED (its MoveFx ids), so a
-- refused or mispredicted press never drifts the chain. Pure: every time is passed in (tests use a fake clock).
local MoveLookup = require("./MoveLookup")
local Types = require("../Data/Types")

export type PredictConfig = {
	Enabled: boolean,
	AdoptWindow: number, -- s after the press a matching MoveFx may still adopt the predicted pose
	RejectBase: number, -- s of jitter margin on top of the (capped) round trip before a press counts as refused
	RejectPingCap: number, -- the round trip used for the reject timeout is capped here
	BlendOut: number, -- s a refused pose takes to blend back to identity
}

-- What the client knows when the button goes down (all from State / the local rig; none of it is trusted).
export type Gate = {
	hero: boolean, -- the server gave us a hero and our character carries it
	pickerOpen: boolean,
	phase: number?, -- last FighterState.Phase: 0 Free, 1 Blocking, 2 Attacking, 3 Stunned, 4 Ragdolled, 5 Cinematic, 6 KO
	cooling: boolean, -- the move's cooldown (or the shared Surge cooldown) is still running
	limp: boolean, -- ragdolled or KO'd rig
}

export type Prediction = {
	gen: number,
	moveId: string,
	at: number, -- press time
	deadline: number, -- press time + reject timeout
	prevChain: number, -- chain state before the press, restored if the press is refused
	prevLastM1End: number,
	prevBusyUntil: number,
}

export type State = {
	gen: number,
	pending: Prediction?,
	chainIndex: number, -- next M1 in the chain, as the server last confirmed it (then advanced optimistically)
	lastM1End: number, -- the server's lastM1End on the press clock (press + duration)
	busyUntil: number, -- the server's busyUntil for our last move, on the press clock
}

export type Verdict = "adopt" | "replace" | "none"

local PredictLogic = {}

local function finite(x: number, default: number): number
	if x ~= x or x == math.huge or x == -math.huge then
		return default
	end
	return x
end

function PredictLogic.new(): State
	return { gen = 0, pending = nil, chainIndex = 1, lastM1End = -math.huge, busyUntil = -math.huge }
end

-- The local gates from the review: hero set, picker closed, not cooling, not stunned / ragdolled / KO'd /
-- in the Surge cinematic, not holding block (the server only lets a block turn into an attack inside its
-- counter window, which the client cannot see), and not still busy with our own last move.
function PredictLogic.allowed(s: State, gate: Gate, now: number): boolean
	if not gate.hero or gate.pickerOpen or gate.cooling or gate.limp then
		return false
	end
	local phase = gate.phase
	if phase ~= nil and phase ~= 0 and phase ~= 2 then
		return false
	end
	if s.pending ~= nil or now < s.busyUntil then
		return false
	end
	return true
end

-- Only plain attacks are predicted. Self moves (Fade, Hover), behaviour effects (Blink, SurfPlate) and follow-up
-- moves (a second press of a live chain) keep waiting for the server, where their visuals depend on server state.
function PredictLogic.predictable(move: Types.Move?): boolean
	if move == nil then
		return false
	end
	if move.kind == "Self" or move.effect ~= nil or move.followUp ~= nil or move.selfStatus ~= nil then
		return false
	end
	return true
end

-- The move the server will most likely pick for this press (FighterState.tryMove's chain rule, mirrored).
function PredictLogic.resolve(
	s: State,
	hero: Types.Hero,
	slot: number,
	now: number,
	surge: boolean,
	jumpHeld: boolean,
	airborne: boolean,
	chainResetTime: number
): Types.Move?
	local chain = s.chainIndex
	if slot == 0 and now - s.lastM1End > chainResetTime then
		chain = 1
	end
	local move = MoveLookup.resolve(hero, slot, {
		surge = surge,
		chainIndex = chain,
		jumpHeld = jumpHeld,
		airborne = airborne,
	})
	return move
end

-- min(round trip, cap) + base. GetNetworkPing is a round trip (see server Fighter.ping); bad values count as 0.
function PredictLogic.rejectTimeout(ping: number, cfg: PredictConfig): number
	local rtt = math.clamp(finite(ping, 0), 0, cfg.RejectPingCap)
	return rtt + cfg.RejectBase
end

-- Every chain / busy time below is kept on the PRESS clock: a press reaches the server one way later, and so does
-- the next one, so "the server is still busy" for a new press means press time < last press + duration. A MoveFx
-- we did not predict arrives a (capped) round trip after the press that caused it.
local function roundTrip(ping: number, cfg: PredictConfig): number
	return math.clamp(finite(ping, 0), 0, cfg.RejectPingCap)
end

-- The index of an M1 move in the hero's chain, and whether it ends the chain (finisher, launcher, slam).
local function chainStep(hero: Types.Hero, moveId: string): (number?, boolean)
	local chain = hero.m1.chain
	for index, move in chain do
		if move.id == moveId then
			return index, index == #chain
		end
	end
	if hero.m1.launcher.id == moveId or hero.m1.slam.id == moveId then
		return #chain, true
	end
	return nil, false
end

local function advance(s: State, hero: Types.Hero, move: Types.Move, start: number)
	local index, ends = chainStep(hero, move.id)
	if index then
		s.chainIndex = if ends then 1 else index + 1
		s.lastM1End = start + move.duration
	end
end

function PredictLogic.press(
	s: State,
	hero: Types.Hero,
	move: Types.Move,
	now: number,
	ping: number,
	cfg: PredictConfig
): Prediction
	s.gen += 1
	local prediction: Prediction = {
		gen = s.gen,
		moveId = move.id,
		at = now,
		deadline = now + PredictLogic.rejectTimeout(ping, cfg),
		prevChain = s.chainIndex,
		prevLastM1End = s.lastM1End,
		prevBusyUntil = s.busyUntil,
	}
	s.pending = prediction
	s.busyUntil = now + move.duration
	advance(s, hero, move, now)
	return prediction
end

-- The server's MoveFx for our own character arrived at `now`. Always call it (predicted or not) so the mirrored
-- chain follows the server. Returns the verdict and the prediction it settled, if any.
function PredictLogic.serverMove(
	s: State,
	hero: Types.Hero?,
	move: Types.Move?,
	moveId: string,
	now: number,
	ping: number,
	cfg: PredictConfig
): (Verdict, Prediction?)
	local p = s.pending
	s.pending = nil
	local verdict: Verdict = "none"
	if p then
		if p.moveId == moveId and now - p.at <= cfg.AdoptWindow then
			verdict = "adopt"
		else
			verdict = "replace"
		end
	end
	if verdict == "replace" and p then
		-- The predicted press never became this move: undo its optimistic chain step first.
		s.chainIndex = p.prevChain
		s.lastM1End = p.prevLastM1End
		s.busyUntil = p.prevBusyUntil
	end
	if verdict ~= "adopt" and hero and move then
		local pressedAt = now - roundTrip(ping, cfg)
		s.busyUntil = pressedAt + move.duration
		advance(s, hero, move, pressedAt)
	end
	return verdict, p
end

-- A pending press whose MoveFx never came: refused. Restores the chain and returns it (once), else nil.
function PredictLogic.expire(s: State, now: number): Prediction?
	local p = s.pending
	if p == nil or now < p.deadline then
		return nil
	end
	s.pending = nil
	s.chainIndex = p.prevChain
	s.lastM1End = p.prevLastM1End
	s.busyUntil = p.prevBusyUntil
	return p
end

-- R430: explicit refusal can cancel only the exact prediction it answers.
function PredictLogic.reject(s: State, gen: number): Prediction?
	local p = s.pending
	if p == nil or p.gen ~= gen then
		return nil
	end
	s.pending = nil
	s.chainIndex = p.prevChain
	s.lastM1End = p.prevLastM1End
	s.busyUntil = p.prevBusyUntil
	return p
end

-- Respawn, death or a hero swap: forget everything (nothing predicted survives a new rig).
function PredictLogic.cancel(s: State): Prediction?
	local p = s.pending
	s.pending = nil
	s.chainIndex = 1
	s.lastM1End = -math.huge
	s.busyUntil = -math.huge
	return p
end

-- Weight of a refused pose `since` seconds after the refusal: 1 -> 0 over BlendOut.
function PredictLogic.fadeAlpha(since: number, cfg: PredictConfig): number
	if cfg.BlendOut <= 0 then
		return 0
	end
	return math.clamp(1 - finite(since, math.huge) / cfg.BlendOut, 0, 1)
end

return PredictLogic
