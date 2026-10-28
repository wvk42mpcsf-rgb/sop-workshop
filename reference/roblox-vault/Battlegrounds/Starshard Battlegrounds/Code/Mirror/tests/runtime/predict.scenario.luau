-- S12 · gap 1 (Claude, Starshard Feel Gap Review 2026-10-23; branch codex/predicted-pose): the local player's own
-- attack pose is predicted on the press and adopted by the server's MoveFx. The REAL server runs here; the client
-- side is PredictLogic (the pure core CombatFx drives) fed exactly what a client on a 150 ms round trip would see:
-- each UseMove reaches the server 75 ms after the press, each MoveFx / FighterState reaches the client 75 ms after
-- the server sent it. Presentation only: nothing here changes what the server receives or decides.
local Boot = require("./harness/Boot")
local Predict = require("../../src/shared/Logic/PredictLogic")

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)
local ONE_WAY = 0.075
local PING = 2 * ONE_WAY -- GetNetworkPing is a round trip
local FRAME = 1 / 60

type Log = { gen: number, moveId: string, startAt: number, adoptedAt: number?, rejectedAt: number?, verdict: string? }

-- codex/fx-cull: MoveFx is a FireList to nearby players now (the harness records the list itself as `to`).
local function reaches(to: any, player: any): boolean
	if to == "all" or to == player then
		return true
	end
	if type(to) == "table" and to.except == nil then
		return table.find(to, player) ~= nil
	end
	return false
end

-- One simulated client: its predictor, its view of the server (delayed packets) and a log like the probe's predictLog.
local function client(s: any, player: any, fighter: any)
	local world = s.world
	local cfg = s.Config.Feel.Predict
	local c = {
		state = Predict.new(),
		log = {} :: { Log },
		byGen = {} :: { [number]: Log },
		moveFx = {} :: { string }, -- own MoveFx ids, in client arrival order
		otherFx = 0,
		outbox = {} :: { { at: number, slot: number, aim: any, jump: boolean } },
		seen = #world.sent,
		view = nil :: any, -- the last FighterState that has ARRIVED
	}
	function c.press(slot: number, jump: boolean?)
		local now = world.now
		local view = c.view
		local surge = view ~= nil and view.SurgeActive
		local key = s.MoveLookup.cooldownKey(slot, surge)
		local function cooling(k: string): boolean
			-- the packet's "left" counted down by its age, exactly like Input's cooling()
			return view ~= nil and view.Cooldowns[k] ~= nil and view.Cooldowns[k] - (now - view.arrivedAt) > 0
		end
		local gate = {
			hero = true,
			pickerOpen = false,
			phase = if view then view.Phase else nil,
			cooling = cooling(key),
			limp = false,
		}
		if Predict.allowed(c.state, gate, now) then
			local move = Predict.resolve(
				c.state,
				fighter.hero,
				slot,
				now,
				surge,
				jump == true,
				false,
				s.Config.M1.ChainResetTime
			)
			if move and Predict.predictable(move) then
				local p = Predict.press(c.state, fighter.hero, move, now, PING, cfg)
				local entry: Log = { gen = p.gen, moveId = move.id, startAt = now }
				table.insert(c.log, entry)
				c.byGen[p.gen] = entry
			end
		end
		table.insert(c.outbox, { at = now + ONE_WAY, slot = slot, aim = FORWARD, jump = jump == true })
	end
	table.insert(world.preStep, function()
		local now = world.now
		-- presses reaching the server
		while c.outbox[1] and c.outbox[1].at <= now + 1e-9 do
			local intent = table.remove(c.outbox, 1)
			world.client("UseMove", player, { Slot = intent.slot, Aim = intent.aim, Jump = intent.jump })
		end
		-- packets reaching this client (in send order)
		while c.seen < #world.sent do
			local packet = world.sent[c.seen + 1]
			if packet.at + ONE_WAY > now + 1e-9 then
				break
			end
			c.seen += 1
			if packet.event == "FighterState" and packet.to == player then
				c.view = table.clone(packet.data)
				c.view.arrivedAt = now
			elseif packet.event == "MoveFx" and reaches(packet.to, player) then
				if packet.data.Fighter == fighter.model then
					local move = nil
					for _, m in s.MoveLookup.all(fighter.hero) do
						if m.id == packet.data.Move then
							move = m
						end
					end
					local verdict, settled =
						Predict.serverMove(c.state, fighter.hero, move, packet.data.Move, now, PING, cfg)
					table.insert(c.moveFx, packet.data.Move)
					local entry = if settled then c.byGen[settled.gen] else nil
					if entry then
						entry.verdict = verdict
						if verdict == "adopt" then
							entry.adoptedAt = now
						end
					end
				else
					c.otherFx += 1
				end
			end
		end
		local refused = Predict.expire(c.state, now)
		if refused then
			c.byGen[refused.gen].rejectedAt = now
		end
	end)
	return c
end

local cases = {}

cases["S12 gap 1: own M1 starts on the press; at 150 ms RTT the server MoveFx adopts it 0.15 s later, once"] = function(
	world
)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, "Stone", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4.5), BACK)
	local c = client(s, player, fighter)
	world.advance(0.2)
	local pressAt = world.now
	c.press(0)
	assert(#c.log == 1 and c.log[1].startAt == pressAt, "the pose starts on the press frame")
	assert(c.log[1].moveId == fighter.hero.m1.chain[1].id)
	world.advance(0.5)
	local entry = c.log[1]
	assert(entry.verdict == "adopt", `verdict {entry.verdict}`)
	local wait = (entry.adoptedAt :: number) - pressAt
	assert(Boot.near(wait, PING, FRAME + 1e-6), `adopted {wait} s after the press, want one round trip`)
	assert(entry.rejectedAt == nil, "never rejected")
	assert(#c.moveFx == 1, "one MoveFx for one press (no second start)")
	local hits = Boot.hitsOn(s, dummy)
	assert(#hits == 1, `one HitFx, got {#hits}`)
	world.assertClean("S12 adopt")
end

cases["S12 gap 1: a 4-hit M1 chain is predicted id-for-id with the server, then restarts after the idle reset"] = function(
	world
)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, "Stone", v(0, 3, 0), FORWARD)
	Boot.dummy(s, "Stone", v(0, 3, -4.5), BACK)
	local c = client(s, player, fighter)
	world.advance(0.2)
	for _ = 1, 4 do
		c.press(0)
		world.advance(0.45)
	end
	world.advance(s.Config.M1.ChainResetTime + 0.5)
	c.press(0)
	world.advance(0.5)
	assert(#c.log == 5, `5 predictions, got {#c.log}`)
	assert(#c.moveFx == 5, `5 server MoveFx, got {#c.moveFx}`)
	for i, entry in c.log do
		assert(entry.moveId == c.moveFx[i], `press {i}: predicted {entry.moveId}, server did {c.moveFx[i]}`)
		assert(entry.verdict == "adopt", `press {i}: {entry.verdict}`)
	end
	assert(c.log[5].moveId == fighter.hero.m1.chain[1].id, "the idle reset restarts at hit 1")
end

cases["S12 gap 1: a press the server refuses (stunned by a hit still in flight) blends out at min(ping,0.3)+0.15"] = function(
	world
)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, "Stone", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4.5), BACK)
	local c = client(s, player, fighter)
	world.advance(0.2)
	-- the server already has Ava stunned; her client has not heard yet (the hit is still on its way)
	fighter.state.stunUntil = world.now + 0.6
	fighter.state.stun.comboStart = world.now -- a fresh combo (no automatic Break Free yet)
	local pressAt = world.now
	c.press(0)
	assert(#c.log == 1, "predicted: the client did not know")
	local before = #Boot.hitsOn(s, dummy)
	world.advance(0.6)
	local entry = c.log[1]
	assert(#c.moveFx == 0, "the server refused: no MoveFx")
	assert(entry.adoptedAt == nil and entry.rejectedAt, "rejected, never adopted")
	local after = (entry.rejectedAt :: number) - pressAt
	local want = Predict.rejectTimeout(PING, s.Config.Feel.Predict)
	assert(Boot.near(after, want, FRAME + 1e-6), `rejected {after} s after the press, want {want}`)
	assert(want <= 0.3 + 1e-9, "150 ms ping: 0.30 s")
	local cfg = s.Config.Feel.Predict
	assert(Predict.fadeAlpha(cfg.BlendOut, cfg) == 0 and cfg.BlendOut <= 0.1, "fully gone 0.08 s after the refusal")
	assert(#Boot.hitsOn(s, dummy) == before, "a refused press never lands a hit")
	-- once free again the next press is predicted from the server-confirmed chain: hit 1 again, adopted
	world.advance(0.5)
	c.press(0)
	world.advance(0.4)
	assert(#c.log == 2 and c.log[2].verdict == "adopt", "the next press adopts")
	assert(c.log[2].moveId == fighter.hero.m1.chain[1].id and c.moveFx[1] == c.log[2].moveId, "chain did not drift")
end

cases["S12 gap 1: a skill is predicted and adopted; a second press while it is cooling never predicts or sends a move"] = function(
	world
)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, "Stone", v(0, 3, 0), FORWARD)
	Boot.dummy(s, "Stone", v(0, 3, -4.5), BACK)
	local c = client(s, player, fighter)
	local slot = Boot.slotOf(s, fighter, "Stone.GroundPound")
	world.advance(0.2)
	c.press(slot)
	world.advance(0.1)
	c.press(slot) -- still pending / busy: no second prediction
	world.advance(1.5)
	assert(#c.log == 1 and c.log[1].verdict == "adopt", "one predicted skill, adopted")
	assert(c.view and c.view.Cooldowns[s.MoveLookup.cooldownKey(slot, false)], "the client knows the cooldown")
	c.press(slot) -- cooling: Input still sends it (the server refuses), but no pose is predicted
	world.advance(0.6)
	assert(#c.log == 1, `no prediction while cooling, got {#c.log}`)
	assert(#c.moveFx == 1, "the server only ever started the skill once")
end

cases["S12 gap 1: other clients see only server MoveFx; their predictor stays idle"] = function(world)
	local s = Boot.server(world)
	local ava, attacker = Boot.player(s, "Ava", 1001, "Stone", v(0, 3, 0), FORWARD)
	local ben, watcher = Boot.player(s, "Ben", 1002, nil, v(20, 3, 0), FORWARD)
	local a = client(s, ava, attacker)
	local b = client(s, ben, watcher)
	world.advance(0.2)
	a.press(0)
	world.advance(0.5)
	assert(a.log[1] and a.log[1].verdict == "adopt")
	assert(#b.log == 0 and b.state.pending == nil, "Ben predicted nothing")
	assert(b.otherFx >= 1, "Ben received Ava's MoveFx (the normal, server-timed pose)")
	assert(#b.moveFx == 0 and b.state.chainIndex == 1, "Ava's move never touches Ben's own chain")
end

return cases
