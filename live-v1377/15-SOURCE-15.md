# v1377 source pack 15

Dated Nov 26, 2026 reference, exported Nov 26. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0177-part-4

Path: `ServerScriptService/ItemHandler.server.lua`

Class: Script. Source line 11682; part 4 of 5. Full script SHA-256: `ff3bb62ac437804a7afff4ea71f0dc7a558b41863a53ee3579d4d4559bb864f0`.

````lua
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 46)
		end
		fxEvent:FireAllClients("thumbWin", char, t.model, t.root.Position)
	end)
	return 1
end
-- Frog: LEAPFROG: you vault in a big hop right over the nearest enemy; pushing off their head SQUASHES them back the way you came
function ItemHandler.leapfrog(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 18)
	if not t then fxEvent:FireAllClients("frogMiss", char, root.Position) return 0 end
	local d = t.root.Position - root.Position
	local fl = Vector3.new(d.X, 0, d.Z)
	local f = fl.Magnitude > 0.3 and fl.Unit or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local dist = fl.Magnitude + (def.past or 6)
	local T = def.hopTime or 0.6
	local H = def.height or 9
	local overAt = math.clamp(fl.Magnitude / dist, 0.2, 0.9) * T
	fxEvent:FireAllClients("frogLeap", char, root.Position, f, dist, T, H)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local squashed = false
		local bv = ItemHandler.sopShove(root, "SOPLeapfrog", f * (dist / T) + Vector3.new(0, 4 * H / T, 0), T + 0.1, Vector3.new(6e4, 6e4, 6e4))
		while os.clock() - t0 < T and bv.Parent and ItemHandler.roundGen == gen do
			local u = os.clock() - t0
			bv.Velocity = f * (dist / T) + Vector3.new(0, 4 * H / T * (1 - 2 * u / T), 0)
			if not squashed and u >= overAt then
				squashed = true
				if t.root.Parent then
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					else
						stats.hits += 1
						if push(t.root, -f, def.knock or 30, def.lift or 0.2, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 30)
						end
						fxEvent:FireAllClients("frogSquash", char, t.model, t.root.Position)
					end
				end
			end
			task.wait(0.03)
		end
		if bv.Parent then bv:Destroy() end
	end)
	return 1
end
-- Shark: FIN: a shark fin circles the nearest enemy for 2 s... then CHOMP (big hit). JUMP at the last moment and it misses
function ItemHandler.sharkFin(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 24)
	if not t then fxEvent:FireAllClients("sharkMiss", char, root.Position, nil) return 0 end
	local T = def.circle or 2
	local y0 = t.root.Position.Y
	if knocker then KnockTag:tag(t.model, knocker) end
	fxEvent:FireAllClients("sharkOn", char, t.model, T)
	local gen = ItemHandler.roundGen
	task.delay(T, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		local p = t.root.Position
		local air = (p.Y - y0) > (def.jumpClear or 2.4) -- (same jump test as the Trumpet wave: height above where they stood)
		if air then fxEvent:FireAllClients("sharkMiss", char, p, t.model) return end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", p, t.model) return end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
		local d = p - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), def.knock or 42, def.lift or 0.8, knocker) then
			fxEvent:FireAllClients("hit", def.id, p, t.model, ownerId, def.knock or 42)
		end
		fxEvent:FireAllClients("sharkChomp", char, t.model, p)
	end)
	return 1
end
-- Ukulele: ISLAND TIME: a lazy strum: every enemy near you slows to island time (half speed, low floaty jumps) for 4 s; you get a little pep
function ItemHandler.islandTime(char, root, def, knocker, ownerId)
	local R, dur = def.radius or 16, def.duration or 4
	fxEvent:FireAllClients("islandOn", char, root.Position, R, dur)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			CombatUtil.setMod(t.hum, "item_island", { mult = def.slow or 0.5, jumpMult = def.jumpMult or 0.6 }, dur)
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			t.model:SetAttribute("SOPIslandUntil", os.clock() + dur)
			fxEvent:FireAllClients("islandIn", char, t.model, dur)
		end
	end
	if n > 0 then stats.hits += 1 end
	local myHum = char:FindFirstChildOfClass("Humanoid")
	if myHum then CombatUtil.setMod(myHum, "item_island_pep", { mult = def.pep or 1.15 }, dur) end
	return 1
end
-- Tumbleweed: TUMBLE: a big tumbleweed rolls straight ahead; everyone it rolls over gets TANGLED in it and carried along to the end
function ItemHandler.tumbleRoll(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local start = root.Position + f * 2
	local L, sp, W = def.length or 30, def.speed or 18, def.width or 3.4
	fxEvent:FireAllClients("tumbleOn", char, start, f, L, sp)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local caught = {}
		local list = {}
		while ItemHandler.roundGen == gen do
			local dist = math.min((os.clock() - t0) * sp, L)
			local pos = start + f * dist
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if not caught[t.model] then
					local d = t.root.Position - pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= W and math.abs(d.Y) < 5 and not CombatUtil.isProtected(t.model) then
						caught[t.model] = true
						table.insert(list, t)
						if knocker then KnockTag:tag(t.model, knocker) end
						t.model:SetAttribute("LastItemHit", os.clock())
						stats.hits += 1
						fxEvent:FireAllClients("tumbleCatch", char, t.model)
					end
				end
			end
			for _, t in ipairs(list) do
				if t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") then
					local to = (pos + Vector3.new(0, 1.5, 0)) - t.root.Position
					ItemHandler.sopShove(t.root, "SOPTumble", f * sp + Vector3.new(to.X, 0, to.Z) * 6 + Vector3.new(0, math.clamp(to.Y * 4, -10, 10), 0), 0.15, Vector3.new(5e4, 5e4, 5e4))
				end
			end
			if dist >= L then break end
			task.wait(0.03)
		end
		for _, t in ipairs(list) do
			if t.root.Parent then
				local o = t.root:FindFirstChild("SOPTumble") if o then o:Destroy() end
				if push(t.root, f, def.knock or 24, def.lift or 0.3, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 24)
				end
			end
		end
		fxEvent:FireAllClients("tumbleEnd", char, start + f * L)
	end)
	return 1
end
-- Lunchbox: SNACK ATTACK: it flips open and fires one snack at each of the 3 nearest enemies:
-- APPLE (bonk), SANDWICH (too full: slow for 3 s), JUICE BOX (squirt in the eyes: dizzy 2 s)
function ItemHandler.snackAttack(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < (def.sight or 22) and not CombatUtil.isProtected(t.model) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	if #list == 0 then fxEvent:FireAllClients("lunchMiss", char, root.Position) return 0 end
	fxEvent:FireAllClients("lunchOpen", char, root.Position)
	local gen = ItemHandler.roundGen
	local T = def.flight or 0.4
	for i = 1, math.min(3, #list) do
		local t = list[i].t
		local which = ({ "apple", "sandwich", "juice" })[i]
		fxEvent:FireAllClients("lunchSnack", char, root.Position + Vector3.new(0, 1, 0), t.model, which, T + (i - 1) * 0.12)
		task.delay(T + (i - 1) * 0.12, function()
			if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
			if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			stats.hits += 1
			local d = t.root.Position - root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			local dir = fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0)
			if which == "apple" then
				if push(t.root, dir, def.knock or 26, def.lift or 0.4, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 26)
				end
			elseif which == "sandwich" then
				CombatUtil.setMod(t.hum, "item_fullbelly", { mult = def.fullSlow or 0.55 }, def.fullTime or 3)
				push(t.root, dir, 8, 0.1, knocker)
			else
				ItemHandler.dizzyOn(t, def.dizzyTime or 2, knocker)
			end
			fxEvent:FireAllClients("lunchHit", t.model, t.root.Position, which)
		end)
	end
	return 1
end
-- Hairbrush: TANGLED: the brush snags in the nearest enemy's hair: for 4 s they can't get more than 7 studs from you
-- (walk them to the edge!), then you yank it out and they go flying
function ItemHandler.brushTangle(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 10)
	if not t then fxEvent:FireAllClients("brushMiss", char, root.Position) return 0 end
	local dur, len = def.duration or 4, def.leash or 7
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	t.model:SetAttribute("SOPTangledUntil", os.clock() + dur)
	stats.hits += 1
	fxEvent:FireAllClients("brushOn", char, t.model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and t.root.Parent and root.Parent do
			if CombatUtil.isProtected(t.model) then break end
			local d = root.Position - t.root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude > len and not t.root:FindFirstChild("SOPItemKnock") then
				ItemHandler.sopShove(t.root, "SOPLeash", fl.Unit * math.min(40, (fl.Magnitude - len) * 8 + (def.tug or 14)), 0.12, Vector3.new(5e4, 0, 5e4))
			end
			task.wait(0.05)
		end
		t.model:SetAttribute("SOPTangledUntil", nil)
		local o = t.root:FindFirstChild("SOPLeash") if o then o:Destroy() end
		if ItemHandler.roundGen ~= gen or not t.root.Parent or not root.Parent then return end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("brushOff", char, t.model, t.root.Position) return end
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if push(t.root, fl.Magnitude > 0.2 and fl.Unit or root.CFrame.LookVector, def.knock or 30, def.lift or 0.5, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 30)
		end
		fxEvent:FireAllClients("brushOff", char, t.model, t.root.Position)
	end)
	return 1
end
-- Panda: PANDA-MONIUM: 3 baby pandas tumble out and roll after the 3 nearest enemies; each one that reaches its target bowls them over
function ItemHandler.pandaMonium(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < (def.sight or 26) and not CombatUtil.isProtected(t.model) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	if #list == 0 then fxEvent:FireAllClients("pandaMiss", char, root.Position) return 0 end
	local gen = ItemHandler.roundGen
	for i = 1, math.min(def.count or 3, #list) do
		local t = list[i].t
		local side = Vector3.new(math.cos(i * 2.1), 0, math.sin(i * 2.1)) * 1.5
		local start = Vector3.new(root.Position.X, root.Position.Y - 2, root.Position.Z) + side
		fxEvent:FireAllClients("pandaRoll", char, start, t.model, i, def.speed or 24, def.chase or 1.8)
		task.spawn(function()
			local pos = start
			local t0 = os.clock()
			local last = t0
			while os.clock() - t0 < (def.chase or 1.8) and ItemHandler.roundGen == gen and t.root.Parent do
				local now = os.clock()
				local dt = now - last
				last = now
				local to = t.root.Position - Vector3.new(0, 2, 0) - pos
				local fl = Vector3.new(to.X, 0, to.Z)
				if fl.Magnitude <= (def.reach or 2.6) then
					if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
					if knocker then KnockTag:tag(t.model, knocker) end
					stats.hits += 1
					if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), def.knock or 24, def.lift or 0.5, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 24)
					end
					fxEvent:FireAllClients("pandaBonk", t.model, t.root.Position, i)
					return
				end
				pos = pos + fl.Unit * math.min(fl.Magnitude, (def.speed or 24) * dt) + Vector3.new(0, to.Y, 0) * math.min(1, dt * 8)
				task.wait(0.03)
			end
			fxEvent:FireAllClients("pandaTired", char, pos, i)
		end)
	end
	return 1
end
-- Owl: NIGHT WATCH: an owl perches on your shoulder for 10 s; the first 2 enemies who come close get SWOOPED:
-- grabbed in its talons, carried up and out over the side, and dropped
function ItemHandler.owlWatch(char, root, def, knocker, ownerId)
	local dur, R = def.duration or 10, def.radius or 9
	char:SetAttribute("SOPOwlUntil", os.clock() + dur)
	fxEvent:FireAllClients("owlOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local left = def.swoops or 2
		local nextOk = 0
		local done = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < dur and left > 0 and ItemHandler.roundGen == gen and root.Parent do
			local now = os.clock()
			if now >= nextOk then
				local best, bd = nil, R
				for _, t in ipairs(CombatUtil.getTargets(char)) do
					local d = (t.root.Position - root.Position).Magnitude
					if d < bd and not done[t.model] and not CombatUtil.isProtected(t.model) then best, bd = t, d end
				end
				if best then
					left -= 1
					nextOk = now + (def.gap or 1)
					done[best.model] = true
					local t = best
					local d = t.root.Position - root.Position
					local out = Vector3.new(d.X, 0, d.Z)
					out = out.Magnitude > 0.3 and out.Unit or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
					local CT = def.carryTime or 0.8
					if knocker then KnockTag:tag(t.model, knocker) end
					t.model:SetAttribute("LastItemHit", os.clock())
					stats.hits += 1
					fxEvent:FireAllClients("owlSwoop", char, t.model, out, CT)
					ItemHandler.sopShove(t.root, "SOPOwl", out * ((def.carry or 16) / CT) + Vector3.new(0, (def.hoist or 8) / CT, 0), CT, Vector3.new(6e4, 6e4, 6e4))
					task.delay(CT, function()
						if t.root.Parent then
							local o = t.root:FindFirstChild("SOPOwl") if o then o:Destroy() end
							if push(t.root, out, def.knock or 12, 0.05, knocker) then
								fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 12)
							end
							fxEvent:FireAllClients("owlDrop", char, t.model, t.root.Position)
						end
					end)
				end
			end
			task.wait(0.1)
		end
		char:SetAttribute("SOPOwlUntil", nil)
		fxEvent:FireAllClients("owlOff", char)
	end)
	return 1
end
-- Corn (thrown): KERNEL POP: wherever the cob lands it heats up and kernels POP out for 2.4 s, each one bonking someone near
function ItemHandler.cornPop(pr, spot)
	local def = pr.def
	local p = def.proj
	local gen = ItemHandler.roundGen
	fxEvent:FireAllClients("cornLand", spot, p.popTime or 2.4, p.delay or 0.5)
	task.spawn(function()
		task.wait(p.delay or 0.5)
		local t0 = os.clock()
		local cd = setmetatable({}, { __mode = "k" })
		local se = CombatUtil.selfZone(pr.shooter, def, spot, t0 - (p.delay or 0.5), (p.popRadius or 9) + 1.5) -- v200: kernels bonk the thrower too (grace)
		while os.clock() - t0 < (p.popTime or 2.4) and ItemHandler.roundGen == gen do
			local now = os.clock()
			local cands = {}
			for _, t in ipairs(CombatUtil.inRadius(spot + Vector3.new(0, 2.5, 0), CombatUtil.selfEx(se), p.popRadius or 9)) do
				if (cd[t.model] or 0) <= now and not CombatUtil.isProtected(t.model) then table.insert(cands, t) end
			end
			if #cands > 0 then
				local t = cands[math.random(1, #cands)]
				cd[t.model] = now + (p.popCd or 0.6)
				local d = t.root.Position - spot
				local fl = Vector3.new(d.X, 0, d.Z)
				fxEvent:FireAllClients("cornPop", spot, t.model)
				t.model:SetAttribute("LastItemHit", os.clock())
				stats.hits += 1
				if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), p.popKnock or 14, p.popLift or 0.5, pr.knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, pr.ownerId, p.popKnock or 14)
				end
			else
				fxEvent:FireAllClients("cornPop", spot, nil)
			end
			task.wait(p.popEvery or 0.2)
		end
		fxEvent:FireAllClients("cornDone", spot)
	end)
end
-- Sprinkler (placed): TICK-TICK-TICK: the jet ticks slowly across a 140-degree fan in front of it, nudging whoever it sprays,
-- then WHOOSHES back across fast and shoves everyone in the way. Clients draw the jet from the same clock (no per-tick remotes)
function ItemHandler.sprinklerAngle(p, u)
	local per, slow = p.period or 2.4, p.slow or 2.0
	local half = math.rad((p.arc or 140) / 2)
	local k = u % per
	if k < slow then return -half + 2 * half * (k / slow), false end
	return half - 2 * half * ((k - slow) / (per - slow)), true
end
function ItemHandler.sprinklerStep(e, now)
	local p = e.def.place
	if not e.spInit then
		e.spInit = true
		local lv = e.model:GetPivot().LookVector
		local f = Vector3.new(lv.X, 0, lv.Z)
		e.face = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.cd = setmetatable({}, { __mode = "k" })
		e.lastStep = now
		fxEvent:FireAllClients("sprinklerOn", e.model, e.pos, e.face, p.range or 16, (p.life or 9) - (p.armTime or 0.4), p.arc or 140, p.period or 2.4, p.slow or 2.0, p.armTime or 0.4)
	end
	local u = now - e.t0 - (p.armTime or 0.4)
	if u < 0 or now - e.lastStep < 0.05 then return end
	e.lastStep = now
	local ang, fast = ItemHandler.sprinklerAngle(p, u)
	local f = e.face
	local jet = Vector3.new(f.X * math.cos(ang) - f.Z * math.sin(ang), 0, f.X * math.sin(ang) + f.Z * math.cos(ang))
	local side = Vector3.new(-jet.Z, 0, jet.X) * (fast and -1 or 1)
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local m = fl.Magnitude
		if m > 0.5 and m <= (p.range or 16) and math.abs(d.Y) < 7 and fl.Unit:Dot(jet) > math.cos(math.rad(p.jetDeg or 11)) and (e.cd[t.model] or 0) <= now then
			e.cd[t.model] = now + (fast and (p.period or 2.4) * 0.5 or (p.tickCd or 0.45))
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local k = fast and (p.sweep or 26) or (p.tick or 9)
				local dir = (jet * 0.6 + side * 0.8).Unit
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				stats.hits += 1
				if push(t.root, dir, k, fast and (p.sweepLift or 0.3) or 0.1, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, k)
				end
				fxEvent:FireAllClients("sprinkled", t.model, t.root.Position, fast)
			end
		end
	end
end
-- Tent (placed): POP-UP TENT: it SPRINGS open with a WHOOMP and launches everyone standing on the spot; then for 8 s its
-- springy walls bounce off anyone who runs into it
function ItemHandler.tentStep(e, now)
	local p = e.def.place
	if not e.tInit then
		e.tInit = true
		e.cd = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("tentSet", e.model, e.pos, p.armTime or 0.35)
	end
	if now - e.t0 < (p.armTime or 0.35) then return end
	if not e.popped then
		e.popped = true
		fxEvent:FireAllClients("tentPop", e.model, e.pos, p.popR or 6)
		for _, t in ipairs(CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), CombatUtil.selfEx(e), p.popR or 6)) do
			e.cd[t.model] = now + 1
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local d = t.root.Position - e.pos
				local fl = Vector3.new(d.X, 0, d.Z)
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				stats.hits += 1
				if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), p.pop or 30, p.popLift or 1.6, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.pop or 30)
				end
			end
		end
		return
	end
	for _, t in ipairs(CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), CombatUtil.selfEx(e), p.wallR or 4.4)) do
		if (e.cd[t.model] or 0) <= now and not CombatUtil.isProtected(t.model) then
			e.cd[t.model] = now + (p.wallCd or 0.8)
			local d = t.root.Position - e.pos
			local fl = Vector3.new(d.X, 0, d.Z)
			if e.knocker then KnockTag:tag(t.model, e.knocker) end
			stats.hits += 1
			if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), p.wall or 22, p.wallLift or 0.4, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.wall or 22)
			end
			fxEvent:FireAllClients("tentBounce", e.model, t.model, t.root.Position)
		end
	end
end
-- Radio (placed): BASS DROP: the radio builds up for 2.6 s (rings pulse faster and faster: run!), then the BASS DROPS:
-- everyone within 15 is blasted up and away
function ItemHandler.radioStep(e, now)
	local p = e.def.place
	if not e.rInit then
		e.rInit = true
		fxEvent:FireAllClients("radioBuild", e.model, e.pos, p.build or 2.6, p.radius or 15)
	end
	if e.dropped or now - e.t0 < (p.build or 2.6) then return end
	e.dropped = true
	fxEvent:FireAllClients("radioDrop", e.model, e.pos, p.radius or 15)
	for _, t in ipairs(CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), CombatUtil.selfEx(e), p.radius or 15)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			local d = t.root.Position - e.pos
			local fl = Vector3.new(d.X, 0, d.Z)
			if e.knocker then KnockTag:tag(t.model, e.knocker) end
			stats.hits += 1
			if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), p.knock or 38, p.lift or 1.3, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 38)
			end
		end
	end
	e.done = true
end
-- ===== v190 batch AH1 helpers (lead #18) =====
-- Bagel: EVERYTHING BAGEL: it bonks the nearest enemy, then BOUNCES to the next nearest, and the next... up to 6, harder every bounce
function ItemHandler.bagelBounce(char, root, def, knocker, ownerId)
	local first = ItemHandler.sopNearest(char, root, def.sight or 26)
	if not first then fxEvent:FireAllClients("bagelMiss", char, root.Position) return 0 end
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local hit = {}
		local cur = root.Position + Vector3.new(0, 1, 0)
		local t = first
		for b = 1, (def.bounces or 6) do
			if not t then break end
			hit[t.model] = true
			fxEvent:FireAllClients("bagelHop", char, cur, t.model, b, def.hopTime or 0.22)
			task.wait(def.hopTime or 0.22)
			if ItemHandler.roundGen ~= gen or not t.root.Parent then break end
			local d = t.root.Position - cur
			local fl = Vector3.new(d.X, 0, d.Z)
			local k = (def.knock or 16) * (1 + (b - 1) * (def.grow or 0.2))
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), k, def.lift or 0.4, knocker) then
				stats.hits += 1
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, k)
			end
			cur = t.root.Position
			local nxt, nd = nil, def.hop or 16
			for _, o in ipairs(CombatUtil.getTargets(char)) do
				local dd = (o.root.Position - cur).Magnitude
				if not hit[o.model] and dd < nd then nxt, nd = o, dd end
			end
			t = nxt
		end
		fxEvent:FireAllClients("bagelEnd", char, cur)
	end)
	return 1
end
-- Periscope: TORPEDO: a torpedo runs UNDER the floor straight ahead (only its bubble trail shows) and ERUPTS under the first enemy it passes
function ItemHandler.torpedoRun(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local start = root.Position
	local L, sp, W = def.length or 36, def.speed or 30, def.width or 2.8
	fxEvent:FireAllClients("torpedoOn", char, start, f, L, sp)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while ItemHandler.roundGen == gen do
			local dist = math.min((os.clock() - t0) * sp, L)
			local best, bd = nil, math.huge
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - start
				local along = Vector3.new(d.X, 0, d.Z):Dot(f)
				local side = (Vector3.new(d.X, 0, d.Z) - f * along).Magnitude
				if along > 0.5 and along <= dist and side <= W and math.abs(d.Y) < 8 and along < bd then best, bd = t, along end
			end
			if best then
				local p = best.root.Position
				fxEvent:FireAllClients("torpedoBoom", char, p, best.model)
				if CombatUtil.isProtected(best.model) then
					fxEvent:FireAllClients("block", p, best.model)
				else
					if knocker then KnockTag:tag(best.model, knocker) end
					if push(best.root, f, def.knock or 26, def.lift or 2.2, knocker) then
						stats.hits += 1
						fxEvent:FireAllClients("hit", def.id, p, best.model, ownerId, def.knock or 26)
					end
				end
				return
			end
			if dist >= L then fxEvent:FireAllClients("torpedoFizzle", char, start + f * L) return end
			task.wait(0.03)
		end
	end)
	return 1
end
-- Thermos: THERMAL: hot cocoa steam makes a rising column of hot air where you stand: enemies in it float up helplessly, and hits on floaters go 1.4x
function ItemHandler.thermalOn(char, root, def, knocker, ownerId)
	local c = root.Position
	local R, dur = def.radius or 7, def.duration or 5
	local baseY = c.Y
	fxEvent:FireAllClients("thermalOn", char, c, R, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local seen = setmetatable({}, { __mode = "k" })
		local se = CombatUtil.selfZone(char, def, c, t0, R + 1.5) -- v200: walk back into your own column and you float too
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen do
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(se))) do
				local d = t.root.Position - c
				if Vector3.new(d.X, 0, d.Z).Magnitude <= R and d.Y > -6 and d.Y < (def.height or 9) + 4 and not CombatUtil.isProtected(t.model) then
					if not seen[t.model] then
						seen[t.model] = true
						if knocker then KnockTag:tag(t.model, knocker) end
						stats.hits += 1
						fxEvent:FireAllClients("thermalIn", char, t.model)
					end
					t.model:SetAttribute("LastItemHit", os.clock())
					t.model:SetAttribute("SOPThermalUntil", os.clock() + 0.4)
					if not t.root:FindFirstChild("SOPItemKnock") then
						local vy = math.clamp((baseY + (def.height or 9) - t.root.Position.Y) * 3, -3, def.rise or 12)
						ItemHandler.sopShove(t.root, "SOPThermal", Vector3.new(0, vy, 0), 0.15, Vector3.new(0, 6e4, 0))
					end
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("thermalOff", char, c)
	end)
	return 1
end
-- Lobster: SNIP SNIP: the lobster pinches the nearest enemy and SNIPS the item in their hand in half (half its uses gone; a last use is snipped clean)
function ItemHandler.lobsterSnip(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("snipMiss", char, root.Position) return 0 end
	local T = def.flight or 0.35
	fxEvent:FireAllClients("snipOn", char, root.Position, t.model, T)
	local gen = ItemHandler.roundGen
	task.delay(T, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		if knocker then KnockTag:tag(t.model, knocker) end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
		local tool = t.model:FindFirstChildOfClass("Tool")
		local tdef = tool and Defs.Items[Defs.idForTool(tool) or ""]
		local cut, left = 0, nil
		if tool and tdef and not tool:GetAttribute("UsedUp") and (tdef.uses or 0) > 0 then
			local u = tool:GetAttribute("Uses") or tdef.uses
			cut = math.max(1, math.ceil(u / 2))
			left = math.max(0, u - cut)
			tool:SetAttribute("Uses", left)
			if left <= 0 then
				tool:SetAttribute("UsedUp", true)
				task.delay(0.4, function() if tool.Parent then tool:Destroy() end end)
			end
		end
		fxEvent:FireAllClients("snipped", char, t.model, t.root.Position, tool and tool.Name or "", cut, left or -1)
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), def.knock or 20, def.lift or 0.35, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 20)
		end
	end)
	return 1
end
-- Llama (placed): DON'T STAND BEHIND IT: the llama SPITS at whoever's in front of it, and BUCK-KICKS anyone who sneaks up behind it
function ItemHandler.llamaStep(e, now)
	local p = e.def.place
	if not e.llInit then
		e.llInit = true
		e.kickCd = setmetatable({}, { __mode = "k" })
		e.nextSpit = e.t0 + (p.armTime or 0.5)
		local lv = e.model:GetPivot().LookVector
		local f = Vector3.new(lv.X, 0, lv.Z)
		e.face = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		fxEvent:FireAllClients("llamaOn", e.model, e.pos)
	end
	if now - e.t0 < (p.armTime or 0.5) then return end
	local spitT, spitD = nil, p.spitRange or 18
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local m = fl.Magnitude
		if m > 0.1 and math.abs(d.Y) < 8 then
			local dot = fl.Unit:Dot(e.face)
			if dot < -0.3 and m <= (p.kickR or 6) and (e.kickCd[t.model] or 0) <= now then
				e.kickCd[t.model] = now + (p.kickCd or 1.2)
				fxEvent:FireAllClients("llamaKick", e.model, t.model, e.pos)
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				else
					if e.knocker then KnockTag:tag(t.model, e.knocker) end
					stats.hits += 1
					if push(t.root, fl.Unit, p.kick or 50, p.kickLift or 0.7, e.knocker) then
						fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.kick or 50)
					end
				end
			elseif dot > 0.5 and m < spitD and not CombatUtil.isProtected(t.model) then
				spitT, spitD = t, m
			end
		end
	end
	if spitT and now >= e.nextSpit then
		e.nextSpit = now + (p.spitEvery or 1.4)
		local tr = spitT.root
		fxEvent:FireAllClients("llamaSpit", e.model, e.pos + Vector3.new(0, 3, 0) + e.face * 1.5, spitT.model)
		task.delay(0.25, function()
			if not tr.Parent or CombatUtil.isProtected(spitT.model) then return end
			if e.knocker then KnockTag:tag(spitT.model, e.knocker) end
			stats.hits += 1
			local d = tr.Position - e.pos
			local fl = Vector3.new(d.X, 0, d.Z)
			if push(tr, fl.Magnitude > 0.1 and fl.Unit or e.face, p.spit or 24, p.spitLift or 0.3, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, tr.Position, spitT.model, e.ownerId, p.spit or 24)
			end
		end)
	end
end

-- ===== v188 batch AG2 helpers (lead #18) =====
-- Salt Shaker: SPILLED SALT: bad luck! The 3 nearest enemies are jinxed for 8 s: every item they try to use has a 50% chance to BACKFIRE in their face
ItemHandler.jinxBy = ItemHandler.jinxBy or setmetatable({}, { __mode = "k" })
function ItemHandler.spillSalt(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd <= (def.sight or 20) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(x, y) return x.d < y.d end)
	local n = 0
	for _, x in ipairs(list) do
		if n >= (def.count or 3) then break end
		local t = x.t
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			t.model:SetAttribute("SOPJinxUntil", os.clock() + (def.duration or 8))
			t.model:SetAttribute("SOPJinxChance", def.chance or 0.5)
			t.model:SetAttribute("SOPJinxKnock", def.backfire or 24)
			ItemHandler.jinxBy[t.model] = knocker
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			stats.hits += 1
			fxEvent:FireAllClients("jinxOn", char, root.Position, t.model, def.duration or 8)
		end
	end
	if n == 0 then fxEvent:FireAllClients("jinxMiss", char, root.Position) return 0 end
	return 1
end
-- Walrus: BLUBBER: for 6 s you're a big blubbery walrus: hits barely move you, and anyone who bumps into you BOUNCES off
function ItemHandler.blubberOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 6
	char:SetAttribute("SOPBlubberUntil", os.clock() + dur)
	char:SetAttribute("SOPBlubberMult", def.taken or 0.4)
	fxEvent:FireAllClients("blubberOn", char, dur)
	local gen = ItemHandler.roundGen
	local cd = setmetatable({}, { __mode = "k" })
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent and (char:GetAttribute("SOPBlubberUntil") or 0) > os.clock() do
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude <= (def.touch or 3.6) and math.abs(d.Y) < 4.5 and (cd[t.model] or 0) < os.clock() then
					cd[t.model] = os.clock() + (def.touchCd or 0.6)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					else
						local lv = root.CFrame.LookVector
						local dir = fl.Magnitude > 0.2 and fl.Unit or Vector3.new(lv.X, 0, lv.Z).Unit
						if push(t.root, dir, def.knock or 34, def.lift or 0.45, knocker) then
							stats.hits += 1
							fxEvent:FireAllClients("blubberBounce", char, t.model, root.Position + dir * 1.6)
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 34)
						end
					end
				end
			end
			task.wait(0.05)
		end
		if char.Parent then char:SetAttribute("SOPBlubberUntil", nil) end
		fxEvent:FireAllClients("blubberOff", char)
	end)
	return 1
end
-- Wheelbarrow: RUNAWAY BARROW: the nearest enemy is plopped into a runaway wheelbarrow for 5 s: it keeps rolling, it won't stop, and it barely steers
function ItemHandler.runawayBarrow(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 20)
	if not t then fxEvent:FireAllClients("barrowMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local dur = def.duration or 5
	local minS, maxS = def.minSpeed or 14, def.speed or 22
	fxEvent:FireAllClients("barrowOn", char, root.Position, t.model, dur)
	local gen = ItemHandler.roundGen
	local tr = t.root
	t.model:SetAttribute("SOPRunawayUntil", os.clock() + dur)
	task.spawn(function()
		local av = tr.AssemblyLinearVelocity
		local v = Vector3.new(av.X, 0, av.Z)
		if v.Magnitude < minS then
			local away = tr.Position - root.Position
			away = Vector3.new(away.X, 0, away.Z)
			v = (away.Magnitude > 0.3 and away.Unit or Vector3.new(1, 0, 0)) * minS
		end
		local t0, last = os.clock(), os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and tr.Parent do
			local now = os.clock()
			local dt = now - last
			last = now
			if tr:FindFirstChild("SOPItemKnock") then
				local kv = tr.AssemblyLinearVelocity -- a hit: the barrow takes on the knock's speed
				local fk = Vector3.new(kv.X, 0, kv.Z)
				if fk.Magnitude > minS then v = fk.Unit * math.min(fk.Magnitude, maxS * 1.6) end
			else
				local hum = t.model:FindFirstChildOfClass("Humanoid")
				local md = hum and hum.MoveDirection
				local want = v
				if typeof(md) == "Vector3" and md.Magnitude > 0.1 then want = Vector3.new(md.X, 0, md.Z).Unit * maxS end
				v = v:Lerp(want, math.clamp((def.steer or 1.0) * dt, 0, 1))
				if v.Magnitude < minS then v = (v.Magnitude > 0.1 and v.Unit or Vector3.new(1, 0, 0)) * minS end
				ItemHandler.sopShove(tr, "SOPRunaway", v, 0.15, Vector3.new(4e4, 0, 4e4))
			end
			task.wait(0.05)
		end
		if t.model.Parent then t.model:SetAttribute("SOPRunawayUntil", nil) end
		local o = tr.Parent and tr:FindFirstChild("SOPRunaway") if o then o:Destroy() end
		fxEvent:FireAllClients("barrowOff", t.model)
	end)
	return 1
end
-- Robot Arm (placed): CLAW MACHINE: the claw grabs the nearest enemy, hoists them up, swings them out over the void... and lets go
function ItemHandler.clawRelease(e, why)
	local c = e.cur
	if not c then return end
	e.cur = nil
	local tr = c.t.root
	local o = tr.Parent and tr:FindFirstChild("SOPClaw") if o then o:Destroy() end
	fxEvent:FireAllClients("clawDrop", e.model, c.t.model, tr.Parent and tr.Position or e.pos, why)
end
function ItemHandler.clawStep(e, now)
	local p = e.def.place
	if not e.caInit then
		e.caInit = true
		e.used = setmetatable({}, { __mode = "k" })
		e.count = 0
		e.nextT = e.t0 + (p.armTime or 0.6)
		fxEvent:FireAllClients("clawOn", e.model, e.pos)
	end
	local c = e.cur
	if not c then
		if e.count >= (p.max or 2) then e.done = true return end
		if now < e.nextT then return end
		local best, bd = nil, math.huge
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - e.pos).Magnitude
			if not e.used[t.model] and dd <= (p.reach or 18) and dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		if not best then return end
		e.used[best.model] = true
		e.count += 1
		local from = best.root.Position
		local away = Vector3.new(from.X - e.pos.X, 0, from.Z - e.pos.Z)
		away = away.Magnitude > 0.5 and away.Unit or Vector3.new(1, 0, 0)
		-- the prize chute: the nearest spot (8 directions) with no floor under it, else straight out away from the arm
		local dropDir, dropDist = away, p.carry or 14
		local bestD = math.huge
		for k = 0, 7 do
			local ang = k * math.pi / 4
			local u = Vector3.new(math.cos(ang), 0, math.sin(ang))
			for _, dist in ipairs({ 5, 8, 11, 14, 18 }) do
				if not ItemHandler.groundClear(from + u * dist + Vector3.new(0, 2, 0), 14) then
					if dist < bestD then bestD, dropDir, dropDist = dist, u, dist + 3 end
					break
				end
			end
		end
		local hoist = p.hoist or 10
		c = { t = best, t0 = now, phase = "grab", goal = from + dropDir * dropDist + Vector3.new(0, hoist, 0), top = from + Vector3.new(0, hoist, 0) }
		e.cur = c
		if e.knocker then KnockTag:tag(best.model, e.knocker) end
		best.model:SetAttribute("LastItemHit", now)
		stats.hits += 1
		fxEvent:FireAllClients("clawGrab", e.model, best.model, e.pos, c.goal)
		return
	end
	local tr = c.t.root
	if not tr.Parent then e.cur = nil e.nextT = now + (p.gap or 1.2) return end
	if tr:FindFirstChild("SOPItemKnock") then ItemHandler.clawRelease(e, "knocked") e.nextT = now + (p.gap or 1.2) return end
	local goal
	if c.phase == "grab" then
		goal = tr.Position
		if now - c.t0 > (p.grab or 0.4) then c.phase = "lift" c.t1 = now end
	elseif c.phase == "lift" then
		goal = c.top
		if (tr.Position - c.top).Magnitude < 1.5 or now - c.t1 > (p.liftTime or 0.9) then c.phase = "carry" c.t2 = now end
	else
		goal = c.goal
		if (tr.Position - c.goal).Magnitude < 1.5 or now - c.t2 > (p.carryTime or 1.2) then
			ItemHandler.clawRelease(e, "drop")
			e.nextT = now + (p.gap or 1.2)
			return
		end
	end
	local d = goal - tr.Position
	local vel = d * 6
	if vel.Magnitude > (p.speed or 26) then vel = vel.Unit * (p.speed or 26) end
	ItemHandler.sopShove(tr, "SOPClaw", vel, 0.15, Vector3.new(6e4, 6e4, 6e4))
end
-- Mushroom Lamp (placed): TOPSY-TURVY: for 8 s, enemies in the lamp's glow get it all backwards: they walk the OPPOSITE way they try to go
function ItemHandler.topsyStep(e, now)
	local p = e.def.place
	local R = p.radius or 12
	if not e.tpInit then
		e.tpInit = true
		e.dizzy = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("topsyOn", e.model, e.pos, R, p.glow or 8)
	end
	local t = now - e.t0 - (p.armTime or 0.5)
	if t < 0 then return end
	if t > (p.glow or 8) then e.done = true return end
	for _, tg in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = tg.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= R and math.abs(d.Y) < 8 and not CombatUtil.isProtected(tg.model) then
			if not e.dizzy[tg.model] then
				e.dizzy[tg.model] = true
				if e.knocker then KnockTag:tag(tg.model, e.knocker) end
				stats.hits += 1
				fxEvent:FireAllClients("topsyIn", e.model, tg.model, p.linger or 1.5)
			end
			tg.model:SetAttribute("SOPTopsyUntil", now + (p.linger or 1.5))
			tg.model:SetAttribute("LastItemHit", now)
		end
	end
	for model in pairs(e.dizzy) do
		local r = model.Parent and model:FindFirstChild("HumanoidRootPart")
		local hum = model.Parent and model:FindFirstChildOfClass("Humanoid")
		if r and hum and (model:GetAttribute("SOPTopsyUntil") or 0) > now and not r:FindFirstChild("SOPItemKnock") then
			local md = hum.MoveDirection
			if typeof(md) == "Vector3" and Vector3.new(md.X, 0, md.Z).Magnitude > 0.1 then
				local sp = (hum.WalkSpeed or 16) * (p.mult or 1.0)
				ItemHandler.sopShove(r, "SOPTopsy", -Vector3.new(md.X, 0, md.Z).Unit * math.max(sp, 10), 0.12, Vector3.new(3e4, 0, 3e4))
			end
		end
	end
end

-- ===== v187 batch AG1 helpers (lead #17) =====
-- Pancake: ROLL-UP: the nearest enemy is rolled up in a pancake like a crepe for 3 s: stuck in place, and any hit sends them ROLLING 1.5x along the ground
function ItemHandler.pancakeRoll(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("crepeMiss", char, root.Position) return 0 end
	if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return 1 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local dur = def.duration or 3
	local T = def.flight or 0.35
	fxEvent:FireAllClients("crepeOn", char, root.Position, t.model, T, dur)
	local gen = ItemHandler.roundGen
	task.delay(T, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		t.model:SetAttribute("SOPCrepeUntil", os.clock() + dur)
		t.model:SetAttribute("SOPCrepeMult", def.mult or 1.5)
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and t.root.Parent do
			if not t.root:FindFirstChild("SOPItemKnock") then
				ItemHandler.sopShove(t.root, "SOPCrepe", Vector3.new(0, math.min(t.root.AssemblyLinearVelocity.Y, 0), 0), 0.12, Vector3.new(4e4, 0, 4e4))
			end
			task.wait(0.05)
		end
		if t.model.Parent then t.model:SetAttribute("SOPCrepeUntil", nil) end
		local o = t.root.Parent and t.root:FindFirstChild("SOPCrepe") if o then o:Destroy() end
		fxEvent:FireAllClients("crepeOff", t.model)
	end)
	return 1
end
-- Snowflake: KALEIDOSCOPE: the snowflake hovers over the nearest enemy, then fires 6 ice beams out from them in a star: anyone standing on a beam is blasted out along it
function ItemHandler.snowflakeStar(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 26)
	if not t then fxEvent:FireAllClients("starMiss", char, root.Position) return 0 end
	local a0 = math.random() * math.pi / 3
	fxEvent:FireAllClients("flakeOn", char, root.Position, t.model, def.hover or 1.0, a0, def.beam or 18)
	local gen = ItemHandler.roundGen
	task.delay(def.hover or 1.0, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		local c = t.root.Position
		fxEvent:FireAllClients("flakeBurst", t.model, c, a0, def.beam or 18)
		stats.hits += 1
		if not CombatUtil.isProtected(t.model) then
			if push(t.root, Vector3.new(0.01, 0, 0), def.selfKnock or 8, def.selfLift or 1.2, knocker) then
				fxEvent:FireAllClients("hit", def.id, c, t.model, ownerId, def.selfKnock or 8)
			end
		end
		for _, o in ipairs(CombatUtil.getTargets(CombatUtil.selfBlast(def, char))) do -- v200: standing on a beam gets you too
			if o.model ~= t.model then
				local d = o.root.Position - c
				local fl = Vector3.new(d.X, 0, d.Z)
				if math.abs(d.Y) < 7 and fl.Magnitude <= (def.beam or 18) and fl.Magnitude > 0.3 then
					for k = 0, 5 do
						local ang = a0 + k * math.pi / 3
						local u = Vector3.new(math.cos(ang), 0, math.sin(ang))
						local along = fl:Dot(u)
						if along > 0 and (fl - u * along).Magnitude <= (def.width or 2.2) then
							if CombatUtil.isProtected(o.model) then
								fxEvent:FireAllClients("block", o.root.Position, o.model)
							elseif push(o.root, u, def.knock or 34, def.lift or 0.35, knocker) then
								fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, ownerId, def.knock or 34)
							end
							break
						end
					end
				end
			end
		end
	end)
	return 1
end
-- Toilet (placed): GOTTA GO: the nearest enemy suddenly has to GO: they run to the toilet, sit stuck for a moment... then get FLUSHED sky-high
function ItemHandler.toiletStep(e, now)
	local p = e.def.place
	if not e.tlInit then
		e.tlInit = true
		e.used = setmetatable({}, { __mode = "k" })
		e.count = 0
		fxEvent:FireAllClients("toiletOn", e.model, e.pos)
	end
	if now - e.t0 < (p.armTime or 0.5) then return end
	if not e.cur and e.count < (p.max or 2) then
		local best, bd = nil, math.huge
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - e.pos).Magnitude
			if not e.used[t.model] and dd <= (p.reach or 30) and dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		if best then
			e.used[best.model] = true
			e.count += 1
			e.cur = { t = best, t0 = now, phase = "run" }
			if e.knocker then KnockTag:tag(best.model, e.knocker) end
			best.model:SetAttribute("LastItemHit", now)
			stats.hits += 1
			fxEvent:FireAllClients("toiletCall", e.model, best.model)
		end
	end
	local c = e.cur
	if c then
		local tr = c.t.root
		if not tr.Parent then e.cur = nil return end
		if c.phase == "run" then
			local d = (e.pos + Vector3.new(0, 3, 0)) - tr.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude < (p.arrive or 2.5) or now - c.t0 > (p.runTime or 4) then
				c.phase = "sit"
				c.t1 = now
				local o = tr:FindFirstChild("SOPGottaGo") if o then o:Destroy() end
				fxEvent:FireAllClients("toiletSit", e.model, c.t.model)
			elseif not tr:FindFirstChild("SOPItemKnock") then
				ItemHandler.sopShove(tr, "SOPGottaGo", fl.Unit * (p.run or 20), 0.15, Vector3.new(4e4, 0, 4e4))
			else
				e.cur = nil -- a hit knocked them off course: they got away
			end
		elseif c.phase == "sit" then
			if now - c.t1 < (p.sit or 1.2) then
				if not tr:FindFirstChild("SOPItemKnock") then
					local g = (e.pos + Vector3.new(0, 3, 0)) - tr.Position
					ItemHandler.sopShove(tr, "SOPPinned", Vector3.new(g.X * 6, 0, g.Z * 6), 0.12, Vector3.new(6e4, 0, 6e4))
				end
			else
				local o = tr:FindFirstChild("SOPPinned") if o then o:Destroy() end
				fxEvent:FireAllClients("toiletFlush", e.model, c.t.model, tr.Position)
				local ang = math.random() * math.pi * 2
				if push(tr, Vector3.new(math.cos(ang), 0, math.sin(ang)), p.knock or 30, p.lift or 2.2, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, tr.Position, c.t.model, e.ownerId, p.knock or 30)
				end
				e.cur = nil
			end
		end
	end
	if not e.cur and e.count >= (p.max or 2) then e.done = true end
end
-- Bathtub (placed): SLOSH: the bath sloshes back and forth: everyone near it is washed one way, then the other, then back, harder each time
function ItemHandler.bathStep(e, now)
	local p = e.def.place
	if not e.btInit then
		e.btInit = true
		local rv = e.model:GetPivot().RightVector
		local f = Vector3.new(rv.X, 0, rv.Z)
		e.axis = f.Magnitude > 0.1 and f.Unit or Vector3.new(1, 0, 0)
		e.lastFlip = -1
		fxEvent:FireAllClients("bathOn", e.model, e.pos, e.axis, p.slosh or 8, p.every or 1.0, p.radius or 12)
	end
	local t = now - e.t0 - (p.armTime or 0.5)
	if t < 0 then return end
	if t > (p.slosh or 8) then e.done = true return end
	local n = math.floor(t / (p.every or 1.0))
	local sgn = (n % 2 == 0) and 1 or -1
	if n ~= e.lastFlip then e.lastFlip = n fxEvent:FireAllClients("bathWave", e.model, e.pos, e.axis * sgn) end
	local sp = (p.speed or 16) * (1 + n * (p.grow or 0.12))
	for _, tg in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = tg.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 12) and math.abs(d.Y) < 7 and not tg.root:FindFirstChild("SOPItemKnock") then
			if CombatUtil.isProtected(tg.model) then continue end
			if not e.wet then e.wet = setmetatable({}, { __mode = "k" }) end
			if not e.wet[tg.model] then
				e.wet[tg.model] = true
				if e.knocker then KnockTag:tag(tg.model, e.knocker) end
				stats.hits += 1
			end
			tg.model:SetAttribute("LastItemHit", now)
			ItemHandler.sopShove(tg.root, "SOPSlosh", e.axis * sgn * sp, 0.12, Vector3.new(3e4, 0, 3e4))
		end
	end
end
-- Service Bell: LAST CALL: DING! Everyone near you has 3 s to get out... DING DING: anyone still inside gets bounced out
function ItemHandler.lastCall(char, root, def, knocker, ownerId)
	local c = root.Position
	local R = def.radius or 16
	fxEvent:FireAllClients("bellOn", char, c, R, def.fuse or 3)
	local gen = ItemHandler.roundGen
	task.delay(def.fuse or 3, function()
		if ItemHandler.roundGen ~= gen then return end
		fxEvent:FireAllClients("bellLast", char, c, R)
		for _, t in ipairs(CombatUtil.getTargets(char)) do
			local d = t.root.Position - c
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude <= R and math.abs(d.Y) < 8 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, fl.Magnitude > 0.3 and fl or Vector3.new(1, 0, 0), def.knock or 46, def.lift or 0.5, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 46)
				end
			end
		end
	end)
	return 1
end
-- ===== v185 batch AF2 helpers (lead #17) =====
-- Origami Crane: FLOCK: 5 paper cranes circle the nearest enemy, then dive at them one by one from 5 different directions
function ItemHandler.craneFlock(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 26)
	if not t then fxEvent:FireAllClients("flockMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local n = def.cranes or 5
	local a0 = math.random() * math.pi * 2
	fxEvent:FireAllClients("flockOn", char, root.Position, t.model, n, a0, def.circle or 1.0, def.gap or 0.35)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		task.wait(def.circle or 1.0)
		for k = 1, n do
			if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
			local ang = a0 + (k - 1) * math.pi * 2 / n
			local from = Vector3.new(math.cos(ang), 0, math.sin(ang))
			fxEvent:FireAllClients("flockDive", t.model, k, ang)
			task.wait(def.gap or 0.35)
			if not t.root.Parent then return end
			local kn = k == n and (def.last or 30) or (def.knock or 16)
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, -from, kn, k == n and 0.45 or 0.2, knocker) then
				fxEvent:FireAllClients("flockHit", t.model, t.root.Position, k)
				if k == n then fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn) end
			end
		end
	end)
	return 1
end
-- Gavel: VERDICT: a giant gavel slams down on whoever LAST hit you (else the nearest enemy): pinned, then bounced
function ItemHandler.gavelVerdict(char, root, def, knocker, ownerId)
	local t
	local lh = ItemHandler.lastHitBy and ItemHandler.lastHitBy[char]
	if lh and lh.m and lh.m.Parent and os.clock() - lh.t <= (def.memory or 15) then
		local r = lh.m:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - root.Position).Magnitude <= (def.range or 50) then
			for _, x in ipairs(CombatUtil.getTargets(char)) do if x.model == lh.m then t = x end end
		end
	end
	local revenge = t ~= nil
	t = t or ItemHandler.sopNearest(char, root, def.sight or 24)
	if not t then fxEvent:FireAllClients("gavelMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	fxEvent:FireAllClients("gavelOn", char, t.model, def.windup or 0.8, revenge)
	local gen = ItemHandler.roundGen
	task.delay(def.windup or 0.8, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		fxEvent:FireAllClients("gavelSlam", t.model, t.root.Position)
		ItemHandler.sopShove(t.root, "SOPPinned", Vector3.new(0, -20, 0), def.pin or 1.0, Vector3.new(1e5, 1e5, 1e5))
		task.delay(def.pin or 1.0, function()
			if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
			local o = t.root:FindFirstChild("SOPPinned") if o then o:Destroy() end
			local d = t.root.Position - root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if push(t.root, fl.Magnitude > 0.1 and fl or Vector3.new(1, 0, 0), def.knock or 40, def.lift or 1.0, knocker) then
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 40)
			end
		end)
	end)
	return 1
end
-- Tuning Fork: RESONANCE: 5 pulses push everyone near you IN, OUT, IN, OUT... each one stronger, until the last one sends them flying
function ItemHandler.tuningResonance(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 14)) do
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			table.insert(list, t)
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
		end
	end
	local models = {}
	for k, t in ipairs(list) do models[k] = t.model end
	fxEvent:FireAllClients("forkOn", char, models)
	local gen = ItemHandler.roundGen
	local pw = def.powers or { 10, 15, 22, 32, 46 }
	task.spawn(function()
		for k = 1, #pw do
			task.wait(def.every or 0.8)
			if ItemHandler.roundGen ~= gen or not root.Parent then return end
			local out = (k % 2 == 1) == (#pw % 2 == 1) -- the LAST pulse is always OUT
			fxEvent:FireAllClients("forkPulse", char, root.Position, k, out)
			for _, t in ipairs(list) do
				if t.root.Parent and (t.root.Position - root.Position).Magnitude <= (def.keep or 26) then
					local d = t.root.Position - root.Position
					local fl = Vector3.new(d.X, 0, d.Z)
					fl = fl.Magnitude > 0.1 and fl.Unit or Vector3.new(1, 0, 0)
					if push(t.root, out and fl or -fl, pw[k], k == #pw and 0.45 or 0.15, knocker) and k == #pw then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, pw[k])
					end
				end
			end
		end
	end)
	return 1
end
-- Castanets: OLE!: for 5 s you're a matador. Any enemy who rushes at you is sidestepped and sent sailing right past you
function ItemHandler.castanetsOle(char, root, def, knocker, ownerId)
	local dur = def.duration or 5
	fxEvent:FireAllClients("oleOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local done = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if not done[t.model] and not t.root:FindFirstChild("SOPItemKnock") then
					local d = root.Position - t.root.Position
					local fl = Vector3.new(d.X, 0, d.Z)
					local v = t.root.AssemblyLinearVelocity
					local vf = Vector3.new(v.X, 0, v.Z)
					if fl.Magnitude <= (def.reach or 6) and fl.Magnitude > 0.1 and vf.Magnitude > (def.rush or 10) and vf.Unit:Dot(fl.Unit) > 0.6 then
						done[t.model] = true
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						else
							local p = math.max(vf.Magnitude * (def.mult or 1.8), def.min or 36)
							if push(t.root, vf, math.min(p, def.max or 60), def.lift or 0.35, knocker) then
								fxEvent:FireAllClients("oleDodge", char, t.model, t.root.Position)
								fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, p)
							end
						end
					end
				end
			end
			task.wait(0.03)
		end
		fxEvent:FireAllClients("oleOff", char)
	end)
	return 1
end
-- Paper Fan: PAPER-LIGHT: the 3 nearest enemies turn to paper for 5 s: they flutter down slowly and every hit blows them 1.6x as far
function ItemHandler.paperLight(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd <= (def.sight or 18) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(x, y) return x.d < y.d end)
	if #list == 0 then fxEvent:FireAllClients("paperMiss", char, root.Position) return 0 end
	local dur = def.duration or 5
	local got = {}
	for k = 1, math.min(#list, def.count or 3) do
		local t = list[k].t
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			table.insert(got, t)
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			t.model:SetAttribute("SOPPaperUntil", os.clock() + dur)
			t.model:SetAttribute("SOPPaperMult", def.mult or 1.6)
			stats.hits += 1
		end
	end
	local models = {}
	for k, t in ipairs(got) do models[k] = t.model end
	fxEvent:FireAllClients("paperOn", char, root.Position, models, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen do
			for _, t in ipairs(got) do
				if t.root.Parent then
					local v = t.root.AssemblyLinearVelocity
					if v.Y < -(def.fall or 6) then
						ItemHandler.sopShove(t.root, "SOPFlutter", Vector3.new(0, -(def.fall or 6), 0), 0.1, Vector3.new(0, 4e4, 0))
					end
				end
			end
			task.wait(0.05)
		end
		for _, t in ipairs(got) do
			if t.model.Parent then t.model:SetAttribute("SOPPaperUntil", nil) end
			local o = t.root.Parent and t.root:FindFirstChild("SOPFlutter") if o then o:Destroy() end
		end
		fxEvent:FireAllClients("paperOff", models)
	end)
	return 1
end
-- ===== v184 batch AF1 helpers (lead #17) =====
-- Snow Shovel: PLOW: for 4 s everyone in front of your shovel is piled onto the blade and pushed along WITH you. Walk them to the edge
function ItemHandler.snowPlow(char, root, def, knocker, ownerId)
	local dur = def.duration or 4
	fxEvent:FireAllClients("plowOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local held = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local lk = root.CFrame.LookVector
			local f = Vector3.new(lk.X, 0, lk.Z)
			f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
			local sd = Vector3.new(-f.Z, 0, f.X)
			local v = root.AssemblyLinearVelocity
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				local along, off = fl:Dot(f), fl:Dot(sd)
				if along > 1 and along < (def.reach or 5.5) and math.abs(off) < (def.width or 3.5) and math.abs(d.Y) < 5 and not t.root:FindFirstChild("SOPItemKnock") then
					if CombatUtil.isProtected(t.model) then
						if not held[t.model] then held[t.model] = "p" fxEvent:FireAllClients("block", t.root.Position, t.model) end
					elseif held[t.model] ~= "p" then
						if not held[t.model] then
							held[t.model] = true
							if knocker then KnockTag:tag(t.model, knocker) end
							stats.hits += 1
							fxEvent:FireAllClients("plowGrab", t.model, t.root.Position)
						end
						t.model:SetAttribute("LastItemHit", os.clock())
						local goal = root.Position + f * (def.blade or 3.5) + sd * math.clamp(off, -2, 2)
						local g = goal - t.root.Position
						ItemHandler.sopShove(t.root, "SOPPlow", Vector3.new(v.X + g.X * 8, 0, v.Z + g.Z * 8), 0.12, Vector3.new(6e4, 0, 6e4))
					end
				end
			end
			task.wait(0.05)
		end
		if not root.Parent then return end
		local lk = root.CFrame.LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		for m, h in pairs(held) do
			local r = h == true and m.Parent and m:FindFirstChild("HumanoidRootPart")
			if r then
				local o = r:FindFirstChild("SOPPlow") if o then o:Destroy() end
				if (r.Position - root.Position).Magnitude < 9 and push(r, f.Magnitude > 0.1 and f or Vector3.new(0, 0, -1), def.knock or 22, def.lift or 0.3, knocker) then
					fxEvent:FireAllClients("hit", def.id, r.Position, m, ownerId, def.knock or 22)
				end
			end
		end
		fxEvent:FireAllClients("plowOff", char)
	end)
	return 1
end
-- Rollerblade: HIP CHECK: for 6 s, any enemy who comes up beside you gets hip-checked out sideways
function ItemHandler.hipCheck(char, root, def, knocker, ownerId)
	local dur = def.duration or 6
	fxEvent:FireAllClients("skateOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local cd = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local lk = root.CFrame.LookVector
			local f = Vector3.new(lk.X, 0, lk.Z)
			f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
			local sd = Vector3.new(-f.Z, 0, f.X)
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				local along, off = fl:Dot(f), fl:Dot(sd)
				if math.abs(along) < (def.span or 2.2) and math.abs(off) > 0.4 and math.abs(off) < (def.reach or 3.6) and math.abs(d.Y) < 4 and os.clock() >= (cd[t.model] or 0) then
					cd[t.model] = os.clock() + (def.cd or 0.8)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, (off >= 0 and sd or -sd) + f * 0.3, def.knock or 36, def.lift or 0.3, knocker) then
						fxEvent:FireAllClients("hipHit", char, t.model, t.root.Position)
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 36)
					end
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("skateOff", char)
	end)
	return 1
end
-- Gumdrop: SWEET SPOT: a gumdrop sticks to the nearest enemy's back for 6 s. Hits from BEHIND them knock 2x, from the front only 0.6x
function ItemHandler.sweetSpot(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("sweetMiss", char, root.Position) return 0 end
	if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return 1 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local untilT = os.clock() + (def.flight or 0.35) + (def.duration or 6)
	t.model:SetAttribute("SOPSweetUntil", untilT)
	t.model:SetAttribute("SOPSweetMult", def.mult or 2)
	t.model:SetAttribute("SOPSweetFront", def.front or 0.6)
	fxEvent:FireAllClients("sweetOn", char, root.Position, t.model, def.flight or 0.35, def.duration or 6)
	local gen = ItemHandler.roundGen
	task.delay((def.flight or 0.35) + (def.duration or 6) + 0.05, function()
		if t.model.Parent and (t.model:GetAttribute("SOPSweetUntil") or 0) <= os.clock() then
			t.model:SetAttribute("SOPSweetUntil", nil)
			fxEvent:FireAllClients("sweetOff", t.model)
		end
	end)
	return 1
end
-- Harp (placed): STRINGS: 5 glowing harp strings fan out in front of it. Any enemy who crosses a string is PLUCKED away across it
function ItemHandler.harpStep(e, now)
	local p = e.def.place
	if not e.hpInit then
		e.hpInit = true
		local lk = e.model:GetPivot().LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.strings = {}
		local n = p.strings or 5
		for k = 1, n do
			local ang = math.rad(-(p.fan or 40) + (k - 1) * 2 * (p.fan or 40) / math.max(n - 1, 1))
			local d = CFrame.Angles(0, ang, 0):VectorToWorldSpace(f)
			table.insert(e.strings, { dir = d, nrm = Vector3.new(-d.Z, 0, d.X), side = {} })
		end
		fxEvent:FireAllClients("harpOn", e.model, e.pos, f, p.length or 16, n, p.fan or 40, p.life or 10)
	end
	if now - e.t0 < (p.armTime or 0.5) then return end
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		if math.abs(d.Y) < 7 and fl.Magnitude < (p.length or 16) + 1 then
			for k, s in ipairs(e.strings) do
				local along = fl:Dot(s.dir)
				local sgn = fl:Dot(s.nrm) >= 0 and 1 or -1
				local prev = s.side[t.model]
				s.side[t.model] = sgn
				if prev and prev ~= sgn and along > 0.5 and along < (p.length or 16) then
					s.plucked = s.plucked or setmetatable({}, { __mode = "k" })
					if not s.plucked[t.model] then
						s.plucked[t.model] = true
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, s.nrm * sgn, p.knock or 34, p.lift or 0.35, e.knocker) then
							fxEvent:FireAllClients("harpPluck", e.model, k, t.model, t.root.Position)
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 34)
						end
					end
				end
			end
		end
	end
end
-- Unicycle: TIGHTROPE: a tightrope shoots out 30 studs ahead and you ride across it on the unicycle, even over a gap. Anyone on the line gets bumped off
function ItemHandler.tightrope(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local a = root.Position
	local L = def.length or 30
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { char }
	for _, t in ipairs(CombatUtil.getTargets(char)) do table.insert(ex, t.model) end
	rp.FilterDescendantsInstances = ex
	local hit = workspace:Raycast(a, f * L, rp)
	if hit and hit.Instance and hit.Instance.CanCollide then L = math.max((hit.Position - a).Magnitude - 2, 2) end
	local b = a + f * L
	fxEvent:FireAllClients("ropeOn", char, a, b, L / (def.speed or 24))
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local T = L / (def.speed or 24)
		local bumped = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < T and ItemHandler.roundGen == gen and root.Parent do
			if root:FindFirstChild("SOPItemKnock") then break end
			local k = math.clamp((os.clock() - t0) / T, 0, 1)
			local goal = a:Lerp(b, k)
			local g = goal - root.Position
			ItemHandler.sopShove(root, "SOPRope", f * (def.speed or 24) + Vector3.new(g.X * 6, g.Y * 10, g.Z * 6), 0.12, Vector3.new(6e4, 6e4, 6e4))
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if not bumped[t.model] and (t.root.Position - root.Position).Magnitude < (def.bumpR or 3.5) then
					bumped[t.model] = true
					local sd = Vector3.new(-f.Z, 0, f.X)
					local off = (t.root.Position - root.Position):Dot(sd)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, (off >= 0 and sd or -sd) + f * 0.5, def.knock or 30, def.lift or 0.4, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 30)
					end
				end
			end
			task.wait(0.03)
		end
		local o = root.Parent and root:FindFirstChild("SOPRope") if o then o:Destroy() end
		fxEvent:FireAllClients("ropeOff", char)
	end)
	return 1
end
-- ===== v182 batch AE2 helpers (lead #17) =====
-- Flute: MELODY LINE: for 6 s you draw a glowing line of notes on the ground where you walk. Enemies who touch it are swept back along it to where you STARTED and flung off the end
function ItemHandler.melodyLine(char, root, def, knocker, ownerId)
	local dur = def.duration or 6
	local pts = { root.Position - Vector3.new(0, 2.5, 0) }
	fxEvent:FireAllClients("melodyOn", char, dur, def.linger or 2)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local cd = setmetatable({}, { __mode = "k" })
		local lastPt = 0
		while os.clock() - t0 < dur + (def.linger or 2) and ItemHandler.roundGen == gen do
			local now = os.clock()
			if now - t0 < dur and root.Parent and now - lastPt > 0.12 then
				local p = root.Position - Vector3.new(0, 2.5, 0)
				if (p - pts[#pts]).Magnitude > (def.step or 1.6) and #pts < (def.maxPts or 40) then
					lastPt = now
					table.insert(pts, p)
					fxEvent:FireAllClients("melodyPt", char, p, #pts)
				end
			end
			if #pts >= 2 then
				for _, t in ipairs(CombatUtil.getTargets(char)) do
					if now >= (cd[t.model] or 0) and not t.root:FindFirstChild("SOPItemKnock") then
						local tp = t.root.Position
						local best, bk, bd = nil, 0, math.huge
						for k = 1, #pts - 1 do
							local a, b = pts[k], pts[k + 1]
							local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
							local L = ab.Magnitude
							if L > 0.05 then
								local u = ab / L
								local ap = Vector3.new(tp.X - a.X, 0, tp.Z - a.Z)
								local s = math.clamp(ap:Dot(u), 0, L)
								local d = (ap - u * s).Magnitude
								if d < bd and math.abs(tp.Y - (a.Y + 2.5)) < 6 then best, bk, bd = u, k, d end
							end
						end
						if best and bd <= (def.width or 2.4) then
							if CombatUtil.isProtected(t.model) then
								cd[t.model] = now + 1
								fxEvent:FireAllClients("block", tp, t.model)
							elseif bk == 1 then
								cd[t.model] = now + 1.2
								if push(t.root, -best, def.fling or 44, def.flingLift or 0.45, knocker) then
									fxEvent:FireAllClients("melodyFling", t.model, tp)
									fxEvent:FireAllClients("hit", def.id, tp, t.model, ownerId, def.fling or 44)
								end
							else
								if knocker then KnockTag:tag(t.model, knocker) end
								t.model:SetAttribute("LastItemHit", now)
								if not cd[t.model] then stats.hits += 1 fxEvent:FireAllClients("melodyRide", t.model, tp) end
								cd[t.model] = now + 0.05
								ItemHandler.sopShove(t.root, "SOPMelody", -best * (def.ride or 32) + Vector3.new(0, 4, 0), 0.15, Vector3.new(5e4, 2e4, 5e4))
							end
						end
					end
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("melodyOff", char)
	end)
	return 1
end
-- Microscope (placed): OUTBREAK: the first enemy near it catches a germ. Every 1.2 s they COUGH (a hop in a random direction), and anyone who gets close to them catches it too
function ItemHandler.microscopeStep(e, now)
	local p = e.def.place
	if not e.msInit then
		e.msInit = true
		e.sick = {}
		e.had = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("germOn", e.model, e.pos, p.life or 14)
	end
	if now - e.t0 < (p.armTime or 0.5) then return end
	local function infect(t, from)
		e.had[t.model] = true
		table.insert(e.sick, { t = t, untilT = now + (p.sick or 5), nextCough = now + (p.cough or 1.2) })
		if e.knocker then KnockTag:tag(t.model, e.knocker) end
		t.model:SetAttribute("LastItemHit", now)
		stats.hits += 1
		fxEvent:FireAllClients("germInfect", t.model, from, p.sick or 5)
	end
	local targets = CombatUtil.getTargets(CombatUtil.selfEx(e))
	if #e.sick == 0 and not e.started then
		for _, t in ipairs(targets) do
			if (t.root.Position - e.pos).Magnitude <= (p.reach or 8) and not CombatUtil.isProtected(t.model) then e.started = true infect(t, e.pos) break end
		end
	end
	for k = #e.sick, 1, -1 do
		local s = e.sick[k]
		local tr = s.t.root
		if not tr.Parent or now > s.untilT then
			table.remove(e.sick, k)
			fxEvent:FireAllClients("germCured", s.t.model)
		else
			if now >= s.nextCough then
				s.nextCough = now + (p.cough or 1.2)
				local ang = math.random() * math.pi * 2
				if not tr:FindFirstChild("SOPItemKnock") and not CombatUtil.isProtected(s.t.model) then
					push(tr, Vector3.new(math.cos(ang), 0, math.sin(ang)), p.coughKnock or 24, p.coughLift or 0.35, e.knocker)
					fxEvent:FireAllClients("germCough", s.t.model, tr.Position)
				end
			end
			for _, o in ipairs(targets) do
				if not e.had[o.model] and o.root.Parent and (o.root.Position - tr.Position).Magnitude <= (p.spread or 5) and not CombatUtil.isProtected(o.model) then
					infect(o, tr.Position)
				end
			end
		end
	end
	if e.started and #e.sick == 0 then e.done = true end
end
-- Coconut: PALM TREE: a palm tree sprouts in front of you. For 8 s, whoever stands under it gets BONKED by falling coconuts
function ItemHandler.palmTree(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local spot = root.Position + f * (def.ahead or 5)
	local g = ItemHandler.groundClear(spot + Vector3.new(0, 4, 0), 20)
	if not g then spot = root.Position + f * 1.5 g = ItemHandler.groundClear(spot + Vector3.new(0, 4, 0), 20) end
	local base = g and Vector3.new(spot.X, g.Position.Y, spot.Z) or (root.Position - Vector3.new(0, 3, 0))
	fxEvent:FireAllClients("palmOn", char, base, def.life or 8)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local se = CombatUtil.selfZone(char, def, base, t0, (def.reach or 7) + 1.5) -- v200: stand under your own palm and you get bonked too
		task.wait(def.grow or 0.6)
		while os.clock() - t0 < (def.life or 8) and ItemHandler.roundGen == gen do
			local best, bd = nil, math.huge
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(se))) do
				local d = t.root.Position - base
				local fl = Vector3.new(d.X, 0, d.Z).Magnitude
				if fl <= (def.reach or 7) and d.Y > -2 and d.Y < 10 and fl < bd then best, bd = t, fl end
			end
			if best then
				local tp = best.root.Position
				fxEvent:FireAllClients("palmDrop", base, best.model, def.fall or 0.35)
				task.delay(def.fall or 0.35, function()
					if ItemHandler.roundGen ~= gen or not best.root.Parent then return end
					if CombatUtil.isProtected(best.model) then fxEvent:FireAllClients("block", best.root.Position, best.model) return end
					local d = best.root.Position - base
					local fl = Vector3.new(d.X, 0, d.Z)
					if push(best.root, fl.Magnitude > 0.3 and fl or f, def.knock or 30, def.lift or 0.4, knocker) then
						fxEvent:FireAllClients("hit", def.id, best.root.Position, best.model, ownerId, def.knock or 30)
					end
				end)
				task.wait(def.every or 0.9)
			else
				task.wait(0.1)
			end
		end
		fxEvent:FireAllClients("palmOff", char, base)
	end)
	return 1
end
-- Waffle: SHORT STACK: a stack of waffles grows under the nearest enemy, lifting them up one waffle at a time... then it TOPPLES
function ItemHandler.shortStack(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("stackMiss", char, root.Position) return 0 end
	if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return 1 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local foot = t.root.Position - Vector3.new(0, 3, 0)
	local n = def.waffles or 4
	local gen = ItemHandler.roundGen
	task.spawn(function()
		for k = 1, n do
			if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
			fxEvent:FireAllClients("stackGrow", t.model, foot, k, def.each or 1.6)
			local goal = foot + Vector3.new(0, 3 + k * (def.each or 1.6), 0)
			local t1 = os.clock()
			while os.clock() - t1 < (def.gap or 0.3) and t.root.Parent do
				if t.root:FindFirstChild("SOPItemKnock") then fxEvent:FireAllClients("stackTopple", t.model, foot, n) return end
				local d = goal - t.root.Position
				ItemHandler.sopShove(t.root, "SOPStack", Vector3.new(d.X * 6, d.Y * 8, d.Z * 6), 0.12, Vector3.new(4e4, 6e4, 4e4))
				task.wait(0.03)
			end
		end
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		local o = t.root:FindFirstChild("SOPStack") if o then o:Destroy() end
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		fxEvent:FireAllClients("stackTopple", t.model, foot, n)
		if push(t.root, fl.Magnitude > 0.1 and fl or Vector3.new(1, 0, 0), def.knock or 40, def.lift or 0.2, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 40)
		end
	end)
	return 1
end
-- Tetherball (placed): WIND UP: the ball swings round the pole, and every lap the rope wraps shorter and the ball goes FASTER and hits HARDER
function ItemHandler.tetherStep(e, now)
	local p = e.def.place
	if not e.tbInit then
		e.tbInit = true
		e.ang = 0
		e.lastT = now
		e.cd = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("tetherOn", e.model, e.pos, p.spin or 6.5, p.r0 or 9, p.r1 or 2.5, p.v0 or 18, p.v1 or 34, p.height or 3)
	end
	local dt = math.clamp(now - e.lastT, 0, 0.1)
	e.lastT = now
	local k = math.clamp((now - e.t0) / (p.spin or 6.5), 0, 1)
	if k >= 1 then e.done = true return end
	local r = (p.r0 or 9) + ((p.r1 or 2.5) - (p.r0 or 9)) * k
	local v = (p.v0 or 18) + ((p.v1 or 34) - (p.v0 or 18)) * k
	e.ang += v / r * dt
	local c, s = math.cos(e.ang), math.sin(e.ang)
	local ball = e.pos + Vector3.new(c * r, p.height or 3, s * r)
	local tang = Vector3.new(-s, 0, c)
	local kn = (p.knock0 or 28) + ((p.knock1 or 46) - (p.knock0 or 28)) * k
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - ball
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.hitR or 2.6) and math.abs(d.Y) < 4.5 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + 0.8
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, tang + Vector3.new(c, 0, s) * 0.4, kn, p.lift or 0.35, e.knocker) then
				fxEvent:FireAllClients("tetherHit", t.model, t.root.Position)
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, kn)
			end
		end
	end
end
-- ===== v181 batch AE1 helpers (lead #17) =====
-- Piano (placed): GLISSANDO: 8 big keys light up down the lane in front of it, one after another; anyone standing on the lit key surfs the wave to the end
function ItemHandler.pianoStep(e, now)
	local p = e.def.place
	if not e.pnInit then
		e.pnInit = true
		local lk = e.model:GetPivot().LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		e.dir = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.keyLen = (p.length or 22) / (p.keys or 8)
		e.lastKey = 0
		e.cd = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("pianoOn", e.model, e.pos, e.dir, p.length or 22, p.width or 4, p.keys or 8)
	end
	local t = now - e.t0 - (p.armTime or 0.5)
	if t < 0 then return end
	local per = (p.sweep or 1.2) + (p.rest or 0.9)
	local n = math.floor(t / per)
	if n >= (p.sweeps or 3) then e.done = true return end
	local within = t - n * per
	if within > (p.sweep or 1.2) then return end
	local key = math.clamp(math.floor(within / (p.sweep or 1.2) * (p.keys or 8)) + 1, 1, p.keys or 8)
	local id = n * 100 + key
	if id ~= e.lastKey then
		e.lastKey = id
		fxEvent:FireAllClients("pianoKey", e.model, e.pos, e.dir, key, e.keyLen)
	end
	local lo, hi = (key - 1) * e.keyLen, key * e.keyLen + 1.5
	for _, tg in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = tg.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local along = fl:Dot(e.dir)
		if along >= lo and along <= hi and (fl - e.dir * along).Magnitude <= (p.width or 4) and math.abs(d.Y) < 7 and now >= (e.cd[tg.model] or 0) then
			if CombatUtil.isProtected(tg.model) then
				e.cd[tg.model] = now + 1
				fxEvent:FireAllClients("block", tg.root.Position, tg.model)
			elseif not tg.root:FindFirstChild("SOPItemKnock") then
				e.cd[tg.model] = now + 0.1
				if e.knocker then KnockTag:tag(tg.model, e.knocker) end
				tg.model:SetAttribute("LastItemHit", now)
				if not e.rode then e.rode = setmetatable({}, { __mode = "k" }) end
				if not e.rode[tg.model] then e.rode[tg.model] = true stats.hits += 1 fxEvent:FireAllClients("pianoRide", tg.model, tg.root.Position) end
				ItemHandler.sopShove(tg.root, "SOPPianoRide", e.dir * (p.ride or 30) + Vector3.new(0, p.rideUp or 9, 0), 0.18, Vector3.new(5e4, 3e4, 5e4))
			end
		end
	end
end
-- Taco: TOO SPICY: the nearest enemy takes a bite. 1.5 s later they breathe FIRE the way they face (blasting whoever is in front of them) and the recoil throws them backward
function ItemHandler.tooSpicy(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("tacoMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	fxEvent:FireAllClients("tacoBite", char, root.Position, t.model, def.flight or 0.35, def.fuse or 1.5)
	local gen = ItemHandler.roundGen
	task.delay((def.flight or 0.35) + (def.fuse or 1.5), function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		local lk = t.root.CFrame.LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		local c = t.root.Position
		fxEvent:FireAllClients("tacoFire", t.model, c, f, def.cone or 12)
		stats.hits += 1
		for _, o in ipairs(CombatUtil.getTargets(char)) do
			if o.model ~= t.model then
				local d = o.root.Position - c
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude <= (def.cone or 12) and fl.Magnitude > 0.1 and fl.Unit:Dot(f) > 0.55 and math.abs(d.Y) < 7 then
					if CombatUtil.isProtected(o.model) then
						fxEvent:FireAllClients("block", o.root.Position, o.model)
					elseif push(o.root, fl, def.fireKnock or 36, def.fireLift or 0.35, knocker) then
						fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, ownerId, def.fireKnock or 36)
					end
				end
			end
		end
		if push(t.root, -f, def.recoil or 42, def.recoilLift or 0.35, knocker) then
			fxEvent:FireAllClients("hit", def.id, c, t.model, ownerId, def.recoil or 42)
		end
	end)
	return 1
end
-- Sushi: FILLET: dash straight ahead; everyone you slice through is split off to the LEFT or RIGHT, whichever side they were on
function ItemHandler.sushiFillet(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local side = Vector3.new(-f.Z, 0, f.X)
	local a = root.Position
	local dist = 0
	for s = 2, def.dash or 12, 2 do
		if ItemHandler.groundClear(a + f * s + Vector3.new(0, 4, 0), 20) then dist = s else break end
	end
	local b = a + f * dist
	local hits = 0
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - a
		local fl = Vector3.new(d.X, 0, d.Z)
		local along = fl:Dot(f)
		local off = fl:Dot(side)
		if along > -1 and along <= dist + 2 and math.abs(off) <= (def.width or 3.2) and math.abs(d.Y) < 6 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local dir = (off >= 0 and side or -side) + f * 0.25
				if push(t.root, dir, def.knock or 40, def.lift or 0.3, knocker) then
					hits += 1
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 40)
				end
			end
		end
	end
	if dist > 0 then
		root.CFrame = CFrame.lookAt(b, b + f)
		root.AssemblyLinearVelocity = f * 20
	end
	fxEvent:FireAllClients("filletDash", char, a, b, hits)
	return 1
end
-- Pretzel: TIED IN A KNOT: the 2 nearest enemies are tied together for 6 s. Knock one away and the other is dragged after them
function ItemHandler.pretzelKnot(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd <= (def.sight or 24) and not CombatUtil.isProtected(t.model) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(x, y) return x.d < y.d end)
	if #list == 0 then fxEvent:FireAllClients("knotMiss", char, root.Position) return 0 end
	local A = list[1].t
	local B = list[2] and list[2].t
	local post = not B and (A.root.Position + Vector3.new(0, -2.5, 0)) or nil
	for _, t in ipairs({ A, B }) do
		if knocker then KnockTag:tag(t.model, knocker) end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
	end
	fxEvent:FireAllClients("knotOn", char, A.model, B and B.model or nil, post, def.duration or 6)
	local gen = ItemHandler.roundGen
	local L = def.rope or 7
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.duration or 6) and ItemHandler.roundGen == gen and A.root.Parent and (post or B.root.Parent) do
			local pa = A.root.Position
			local pb = post or B.root.Position
			local d = pb - pa
			local dist = d.Magnitude
			if dist > L and dist > 0.1 then
				local u = d / dist
				local pull = math.min((dist - L) * (def.pull or 12), def.maxPull or 70)
				local aK, bK = A.root:FindFirstChild("SOPItemKnock"), not post and B.root:FindFirstChild("SOPItemKnock")
				if not aK then ItemHandler.sopShove(A.root, "SOPKnot", u * pull + Vector3.new(0, 4, 0), 0.12, Vector3.new(6e4, 2e4, 6e4)) end
				if not post and not bK then ItemHandler.sopShove(B.root, "SOPKnot", -u * pull + Vector3.new(0, 4, 0), 0.12, Vector3.new(6e4, 2e4, 6e4)) end
				if (aK or bK) and not post then fxEvent:FireAllClients("knotTug", aK and B.model or A.model) end
			end
			task.wait(0.05)
		end
		for _, t in ipairs({ A, B }) do local o = t and t.root.Parent and t.root:FindFirstChild("SOPKnot") if o then o:Destroy() end end
		fxEvent:FireAllClients("knotOff", char, A.model, B and B.model or nil)
	end)
	return 1
end
-- Bellows: RASPBERRY: pump the nearest enemy full of air (they puff up and float), then let go: they ZIP around like a let-go balloon
function ItemHandler.bellowsRaspberry(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 18)
	if not t then fxEvent:FireAllClients("bellowsMiss", char, root.Position) return 0 end
	if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return 1 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	fxEvent:FireAllClients("bellowsPump", char, t.model, def.pump or 1.6, def.zip or 1.6)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.pump or 1.6) and ItemHandler.roundGen == gen and t.root.Parent do
			if not t.root:FindFirstChild("SOPItemKnock") then
				local v = t.root.AssemblyLinearVelocity
				ItemHandler.sopShove(t.root, "SOPZip", Vector3.new(v.X * 0.3, def.floatUp or 3, v.Z * 0.3), 0.15, Vector3.new(3e4, 3e4, 3e4))
			end
			task.wait(0.05)
		end
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		fxEvent:FireAllClients("bellowsZip", t.model, t.root.Position)
		local z0 = os.clock()
		local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
		local nextTurn = 0
		while os.clock() - z0 < (def.zip or 1.6) and ItemHandler.roundGen == gen and t.root.Parent do
			if os.clock() >= nextTurn then
				nextTurn = os.clock() + (def.turn or 0.25)
				local ang = math.random() * math.pi * 2
				dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			end
			if not t.root:FindFirstChild("SOPItemKnock") then
				ItemHandler.sopShove(t.root, "SOPZip", dir * (def.speed or 42) + Vector3.new(0, def.zipUp or 6, 0), 0.12, Vector3.new(6e4, 3e4, 6e4))
			end
			task.wait(0.05)
		end
		local o = t.root.Parent and t.root:FindFirstChild("SOPZip") if o then o:Destroy() end
		fxEvent:FireAllClients("bellowsDone", t.model)
	end)
	return 1
end
-- ===== v179 batch AD2 helpers (lead #16) =====
-- Snorkel: HOLD YOUR BREATH: for 5 s the enemies near you must not jump. Anyone who does is DUNKED
function ItemHandler.holdBreath(char, root, def, knocker, ownerId)
	local dur, R = def.duration or 5, def.radius or 14
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			table.insert(list, t)
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
		end
	end
	local models = {}
	for k, t in ipairs(list) do models[k] = t.model end
	fxEvent:FireAllClients("breathOn", char, models, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local done = setmetatable({}, { __mode = "k" })
		task.wait(def.grace or 0.4)
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen do
			for _, t in ipairs(list) do
				if not done[t.model] and t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") and t.root.AssemblyLinearVelocity.Y > (def.jumpV or 10) then
					done[t.model] = true
					local d = t.root.Position - root.Position
					local f = Vector3.new(d.X, 0, d.Z)
					fxEvent:FireAllClients("breathDunk", t.model, t.root.Position)
					t.root.AssemblyLinearVelocity = Vector3.new(t.root.AssemblyLinearVelocity.X, -30, t.root.AssemblyLinearVelocity.Z)
					if push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), def.knock or 32, def.lift or 0.1, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 32)
					end
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("breathOff", char)
	end)
	return 1
end
-- Hammock (placed): LULLABY: the first enemies to wander close are scooped in, rocked helpless, then FLIPPED out
function ItemHandler.hammockStep(e, now)
	local p = e.def.place
	if not e.hmInit then
		e.hmInit = true
		local lk = e.model:GetPivot().LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		e.fdir = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.side = Vector3.new(-e.fdir.Z, 0, e.fdir.X)
		e.sleepers = {}
		e.count = 0
	end
	if now - e.t0 < (p.armTime or 0.5) then return end
	if e.count < (p.max or 2) and #e.sleepers == 0 then
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local d = t.root.Position - e.pos
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 4) and d.Y > -1 and d.Y < 7 and not CombatUtil.isProtected(t.model) and not t.root:FindFirstChild("SOPItemKnock") then
				e.count += 1
				table.insert(e.sleepers, { t = t, t0 = now })
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("LastItemHit", now)
				stats.hits += 1
				fxEvent:FireAllClients("hammockIn", e.model, t.model, e.pos, p.rock or 2)
				break
			end
		end
	end
	for k = #e.sleepers, 1, -1 do
		local s = e.sleepers[k]
		local tr = s.t.root
		if not tr.Parent then
			table.remove(e.sleepers, k)
		elseif now - s.t0 < (p.rock or 2) then
			local sw = math.sin((now - s.t0) * 6) * (p.swing or 1.6)
			local goal = e.pos + Vector3.new(0, p.bed or 2.2, 0) + e.fdir * sw
			local d = goal - tr.Position
			ItemHandler.sopShove(tr, "SOPHammock", d * 8, 0.12, Vector3.new(1e5, 1e5, 1e5))
		else
			table.remove(e.sleepers, k)
			local o = tr:FindFirstChild("SOPHammock") if o then o:Destroy() end
			fxEvent:FireAllClients("hammockFlip", e.model, s.t.model, tr.Position)
			if push(tr, e.fdir, p.knock or 50, p.lift or 1.0, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, tr.Position, s.t.model, e.ownerId, p.knock or 50)
			end
		end
	end
	if e.count >= (p.max or 2) and #e.sleepers == 0 then e.done = true end
end
-- Joystick: MIRROR MODE: every enemy near you is flipped to the opposite side of you, same distance away
function ItemHandler.mirrorMode(char, root, def, knocker, ownerId)
	local c = root.Position
	local moved = {}
	for _, t in ipairs(CombatUtil.inRadius(c, char, def.radius or 16)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			local p0 = t.root.Position
			local m = Vector3.new(2 * c.X - p0.X, p0.Y, 2 * c.Z - p0.Z)
			local g = ItemHandler.groundClear(m + Vector3.new(0, 6, 0), 20)
			local dest = g and Vector3.new(m.X, g.Position.Y + 3, m.Z) or Vector3.new(m.X, p0.Y, m.Z)
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			stats.hits += 1
			local lk = t.root.CFrame.LookVector
			t.root.CFrame = CFrame.lookAt(dest, dest - Vector3.new(lk.X, 0, lk.Z + 1e-3))
			t.root.AssemblyLinearVelocity = Vector3.new(-t.root.AssemblyLinearVelocity.X, t.root.AssemblyLinearVelocity.Y, -t.root.AssemblyLinearVelocity.Z)
			table.insert(moved, { m = t.model, a = p0, b = dest })
		end
	end
	fxEvent:FireAllClients("mirrorOn", char, c, def.radius or 16, moved)
	return 1
end
-- Acorn: NUTS!: it bonks the nearest enemy, and a squirrel chases them for 4 s, nipping at their heels so they keep hopping forward
function ItemHandler.acornNuts(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 24)
	if not t then fxEvent:FireAllClients("nutsMiss", char, root.Position) return 0 end
	fxEvent:FireAllClients("nutsToss", char, root.Position, t.model, def.flight or 0.35, def.duration or 4)
	local gen = ItemHandler.roundGen
	task.delay(def.flight or 0.35, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		local d = t.root.Position - root.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		if push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), def.knock or 18, def.lift or 0.3, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 18)
		end
		local t0 = os.clock()
		while os.clock() - t0 < (def.duration or 4) and ItemHandler.roundGen == gen and t.root.Parent do
			task.wait(def.every or 0.7)
			if not t.root.Parent or ItemHandler.roundGen ~= gen then return end
			if not t.root:FindFirstChild("SOPItemKnock") and not CombatUtil.isProtected(t.model) then
				local lk = t.root.CFrame.LookVector
				local fw = Vector3.new(lk.X, 0, lk.Z)
				fw = fw.Magnitude > 0.1 and fw.Unit or Vector3.new(0, 0, -1)
				if knocker then KnockTag:tag(t.model, knocker) end
				ItemHandler.sopShove(t.root, "SOPNip", fw * (def.hop or 20) + Vector3.new(0, def.hopUp or 18, 0), 0.18, Vector3.new(4e4, 4e4, 4e4))
				fxEvent:FireAllClients("nutsNip", t.model, t.root.Position)
			end
		end
	end)
	return 1
end
-- Burger: STACK ATTACK: the 6 layers fly at the nearest enemy one after another; if all land, the top bun is a SLAM
function ItemHandler.stackAttack(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 24)
	if not t then fxEvent:FireAllClients("burgerMiss", char, root.Position) return 0 end
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local landed = 0
		local n = def.layers or 6
		for k = 1, n do
			if ItemHandler.roundGen ~= gen or not root.Parent or not t.root.Parent then return end
			fxEvent:FireAllClients("burgerLayer", char, root.Position, t.model, k)
			task.wait(def.gap or 0.15)
			if not t.root.Parent then return end
			local d = t.root.Position - root.Position
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude <= (def.sight or 24) + 6 then
				local slam = (k == n and landed == n - 1)
				local kn = slam and (def.slam or 40) or (def.knock or 9)
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), kn, slam and (def.lift or 0.6) or 0.15, knocker) then
					landed += 1
					fxEvent:FireAllClients("burgerHit", t.model, t.root.Position, k, slam)
					if slam then fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn) end
				end
			end
		end
	end)
	return 1
end
-- ===== v178 batch AD1 helpers (lead #16) =====
-- Raygun: POLARITY: zap the 2 nearest enemies + and -: they zoom into each other and CLONK
function ItemHandler.polarityRay(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd <= (def.sight or 26) and not CombatUtil.isProtected(t.model) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	if #list == 0 then fxEvent:FireAllClients("rayMiss", char, root.Position) return 0 end
	local A = list[1].t
	local B = list[2] and list[2].t
	for _, t in ipairs({ A, B }) do
		if knocker then KnockTag:tag(t.model, knocker) end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
	end
	fxEvent:FireAllClients("polarityOn", char, A.model, B and B.model or char)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.maxTime or 1.6) and ItemHandler.roundGen == gen do
			if not A.root.Parent then return end
			local other = B and B.root or root
			if not other.Parent then return end
			local d = Vector3.new(other.Position.X - A.root.Position.X, 0, other.Position.Z - A.root.Position.Z)
			if d.Magnitude <= (def.clonk or 3.5) then break end
			ItemHandler.sopShove(A.root, "SOPPolar", d.Unit * (def.pull or 40), 0.12)
			if B then ItemHandler.sopShove(B.root, "SOPPolar", -d.Unit * (def.pull or 40), 0.12) end
			task.wait(0.05)
		end
		if ItemHandler.roundGen ~= gen or not A.root.Parent then return end
		local o = A.root:FindFirstChild("SOPPolar") if o then o:Destroy() end
		local mid = B and B.root.Parent and (A.root.Position + B.root.Position) / 2 or A.root.Position
		fxEvent:FireAllClients("polarityClonk", mid)
		local d = (B and B.root.Parent) and (B.root.Position - A.root.Position) or (root.Position - A.root.Position)
		local f = Vector3.new(d.X, 0, d.Z)
		local side = f.Magnitude > 0.1 and Vector3.new(-f.Z, 0, f.X).Unit or Vector3.new(1, 0, 0)
		if B and B.root.Parent then
			local ob = B.root:FindFirstChild("SOPPolar") if ob then ob:Destroy() end
			for k, t in ipairs({ A, B }) do
				local dir = k == 1 and side or -side
				if push(t.root, dir, def.knock or 46, def.lift or 0.5, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 46)
				end
			end
		else
			if push(A.root, f.Magnitude > 0.1 and -f or side, def.soloKnock or 34, def.lift or 0.5, knocker) then
				fxEvent:FireAllClients("hit", def.id, A.root.Position, A.model, ownerId, def.soloKnock or 34)
			end
		end
	end)
	return 1
end
-- Nunchucks: FLURRY: a 1.6 s whirl of tiny hits on everyone close, then a big finisher
function ItemHandler.nunchuckFlurry(char, root, def, knocker, ownerId)
	fxEvent:FireAllClients("flurryOn", char, (def.hits or 8) * (def.every or 0.2))
	local gen = ItemHandler.roundGen
	task.spawn(function()
		for k = 1, def.hits or 8 do
			task.wait(def.every or 0.2)
			if ItemHandler.roundGen ~= gen or not root.Parent then return end
			local last = k == (def.hits or 8)
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 5)) do
				local d = t.root.Position - root.Position
				local f = Vector3.new(d.X, 0, d.Z)
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				else
					local kn = last and (def.finisher or 44) or (def.tap or 6)
					if push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), kn, last and (def.lift or 0.5) or 0.05, knocker) then
						fxEvent:FireAllClients("flurryHit", char, t.model, t.root.Position, last)
						if last then fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn) end
					end
				end
			end
		end
	end)
	return 1
end
-- Violin: CRESCENDO: a 4 s song that swells; the longer an enemy listened, the harder the final note blasts them
function ItemHandler.violinCrescendo(char, root, def, knocker, ownerId)
	local dur, R = def.duration or 4, def.radius or 14
	fxEvent:FireAllClients("crescOn", char, dur, R)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local heard = setmetatable({}, { __mode = "k" })
		local roots = setmetatable({}, { __mode = "k" })
		local t0 = os.clock()
		local last = t0
		while os.clock() - t0 < dur and root.Parent and ItemHandler.roundGen == gen do
			task.wait(0.1)
			local now = os.clock()
			local dt = now - last
			last = now
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R)) do
				heard[t.model] = (heard[t.model] or 0) + dt
				roots[t.model] = t.root
			end
		end
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		fxEvent:FireAllClients("crescFinale", char, root.Position, R)
		for model, secs in pairs(heard) do
			local tr = roots[model]
			if tr and tr.Parent and (tr.Position - root.Position).Magnitude <= R + 4 then
				local d = tr.Position - root.Position
				local f = Vector3.new(d.X, 0, d.Z)
				local kn = (def.base or 20) + (def.grow or 44) * math.clamp(secs / dur, 0, 1)
				if knocker then KnockTag:tag(model, knocker) end
				if CombatUtil.isProtected(model) then
					fxEvent:FireAllClients("block", tr.Position, model)
				elseif push(tr, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), kn, def.lift or 0.6, knocker) then
					fxEvent:FireAllClients("hit", def.id, tr.Position, model, ownerId, kn)
				end
			end
		end
	end)
	return 1
end
-- Compass: OFF COURSE: for 6 s every hit on the enemies near you is turned 90 degrees, left or right
function ItemHandler.compassOff(char, root, def, knocker, ownerId)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 16)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			t.model:SetAttribute("SOPOffCourseUntil", os.clock() + (def.duration or 6))
			fxEvent:FireAllClients("compassMark", t.model, def.duration or 6)
		end
	end
	fxEvent:FireAllClients("compassOn", char, root.Position, def.radius or 16, n)
	return 1
end
-- Pineapple: CONGA: up to 4 enemies near you join a conga line behind you and follow your exact path for 4 s
function ItemHandler.pineConga(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 14)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			table.insert(list, { t = t, d = (t.root.Position - root.Position).Magnitude })
		end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	local line = {}
	for k = 1, math.min(#list, def.max or 4) do
		local t = list[k].t
		line[k] = t
		if knocker then KnockTag:tag(t.model, knocker) end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
	end
	if #line == 0 then fxEvent:FireAllClients("congaMiss", char, root.Position) return 0 end
	local models = {}
	for k, t in ipairs(line) do models[k] = t.model end
	fxEvent:FireAllClients("congaOn", char, models, def.duration or 4)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local trail = {}
		local lk = root.CFrame.LookVector
		local back = -Vector3.new(lk.X, 0, lk.Z)
		back = back.Magnitude > 0.1 and back.Unit or Vector3.new(0, 0, 1)
		-- seed the trail straight out behind you, so the line forms at once
		for k = 40, 1, -1 do table.insert(trail, root.Position + back * (k * 0.5)) end
		local t0 = os.clock()
		while os.clock() - t0 < (def.duration or 4) and root.Parent and ItemHandler.roundGen == gen do
			local lastP = trail[#trail]
			if (root.Position - lastP).Magnitude >= 0.5 then table.insert(trail, root.Position) end
			if #trail > 200 then table.remove(trail, 1) end
			for k, t in ipairs(line) do
				if t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") then
					-- each dancer follows the trail point (k * spacing) studs behind the one in front
					local idx = math.max(1, #trail - math.floor(k * (def.spacing or 3) / 0.5))
					local goal = trail[idx]
					local d = Vector3.new(goal.X - t.root.Position.X, 0, goal.Z - t.root.Position.Z)
					local v = d * 6
					if v.Magnitude > (def.maxSpeed or 34) then v = v.Unit * (def.maxSpeed or 34) end
					ItemHandler.sopShove(t.root, "SOPConga", d.Magnitude > 0.3 and v or Vector3.zero, 0.15)
				end
			end
			task.wait(0.05)
		end
		for _, t in ipairs(line) do local o = t.root.Parent and t.root:FindFirstChild("SOPConga") if o then o:Destroy() end end
		fxEvent:FireAllClients("congaOff", char)
	end)
	return 1
end
-- ===== v176 batch AC2 helpers (lead #16) =====
-- Crown: CROWNED: the crown lands on the nearest enemy. For 5 s every OTHER enemy is drawn to their new king like loyal subjects; then the crown POPS
function ItemHandler.crownKing(char, root, def, knocker, ownerId)
	local king = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not king then fxEvent:FireAllClients("crownMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(king.model, knocker) end
	king.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local dur = def.duration or 5
	fxEvent:FireAllClients("crownOn", char, king.model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and king.root.Parent and ItemHandler.roundGen == gen do
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if t.model ~= king.model and not t.root:FindFirstChild("SOPItemKnock") and not CombatUtil.isProtected(t.model) then
					local d = Vector3.new(king.root.Position.X - t.root.Position.X, 0, king.root.Position.Z - t.root.Position.Z)
					if d.Magnitude <= (def.court or 30) and d.Magnitude > (def.close or 3.2) then
						if knocker then KnockTag:tag(t.model, knocker) end
						ItemHandler.sopShove(t.root, "SOPCourt", d.Unit * (def.pull or 12), 0.15)
					end
				end
			end
			task.wait(0.05)
		end
		if ItemHandler.roundGen ~= gen or not king.root.Parent then return end
		local c = king.root.Position
		fxEvent:FireAllClients("crownPop", king.model, c, def.popR or 7)
		for _, t in ipairs(CombatUtil.inRadius(c, char, def.popR or 7)) do
			local d = t.root.Position - c
			local f = Vector3.new(d.X, 0, d.Z)
			if t.model == king.model then f = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) end
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), def.popKnock or 40, def.popLift or 0.6, knocker) then
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.popKnock or 40)
			end
		end
	end)
	return 1
end
-- Dreamcatcher (placed): DREAM CATCHER: for 12 s it catches every enemy shot that flies near it, and a moment later fires each one at the nearest enemy, as yours
function ItemHandler.dreamStep(e, now)
	local p = e.def.place
	if not e.dcInit then
		e.dcInit = true
		e.queue = {}
		fxEvent:FireAllClients("dreamOn", e.model, e.pos, p.catchR or 10, p.life or 12)
	end
	local act = ItemHandler._active
	local hub = e.pos + Vector3.new(0, p.hover or 3.8, 0)
	if act then
		local caught = {}
		for id, pr in pairs(act) do
			if pr.shooter ~= e.owner and pr.prev and pr.def and pr.def.proj and (pr.prev - hub).Magnitude <= (p.catchR or 10) then
				table.insert(caught, { id = id, pr = pr })
			end
		end
		for _, c in ipairs(caught) do
			act[c.id] = nil
			fxEvent:FireAllClients("projEnd", c.id, c.pr.prev, Vector3.new(0, 1, 0), "reflect", e.model)
			fxEvent:FireAllClients("dreamCatch", e.model, c.pr.prev, hub)
			table.insert(e.queue, { def = c.pr.def, at = now + (p.delay or 0.8) })
		end
	end
	for k = #e.queue, 1, -1 do
		local q = e.queue[k]
		if now >= q.at then
			table.remove(e.queue, k)
			local best, bd = nil, p.sight or 60
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
				local dd = (t.root.Position - hub).Magnitude
				if dd < bd then best, bd = t, dd end
			end
			if best and ItemHandler._launch then
				local dir = best.root.Position - hub
				fxEvent:FireAllClients("dreamFire", e.model, hub)
				pcall(ItemHandler._launch, q.def, e.owner, e.knocker, e.ownerId, hub + dir.Unit * 1.5, (dir.Unit + Vector3.new(0, 0.05, 0)).Unit, 1, 0)
			end
		end
	end
end
-- Pinecone: PINE BURST: tossed at the nearest enemy; it bonks them, then bursts into 3 seeds that pelt the 3 enemies closest to them
function ItemHandler.pineBurst(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 26)
	if not t then fxEvent:FireAllClients("pineMiss", char, root.Position) return 0 end
	fxEvent:FireAllClients("pineToss", char, root.Position, t.model, def.flight or 0.4)
	local gen = ItemHandler.roundGen
	task.delay(def.flight or 0.4, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		local c = t.root.Position
		local d = c - root.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", c, t.model)
		elseif push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), def.knock or 30, def.lift or 0.4, knocker) then
			fxEvent:FireAllClients("hit", def.id, c, t.model, ownerId, def.knock or 30)
		end
		local others = {}
		for _, o in ipairs(CombatUtil.getTargets(char)) do
			local dd = (o.root.Position - c).Magnitude
			if o.model ~= t.model and dd <= (def.burstR or 14) then table.insert(others, { o = o, d = dd }) end
		end
		table.sort(others, function(a, b) return a.d < b.d end)
		fxEvent:FireAllClients("pineBurst", t.model, c, math.min(#others, def.seeds or 3))
		for k = 1, math.min(#others, def.seeds or 3) do
			local o = others[k].o
			fxEvent:FireAllClients("pineSeed", c, o.model)
			task.delay(0.2, function()
				if ItemHandler.roundGen ~= gen or not o.root.Parent then return end
				local dd = o.root.Position - c
				local ff = Vector3.new(dd.X, 0, dd.Z)
				if CombatUtil.isProtected(o.model) then
					fxEvent:FireAllClients("block", o.root.Position, o.model)
				elseif push(o.root, ff.Magnitude > 0.1 and ff or Vector3.new(1, 0, 0), def.seedKnock or 24, def.seedLift or 0.3, knocker) then
					fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, ownerId, def.seedKnock or 24)
				end
			end)
		end
	end)
	return 1
end
-- Shuriken: NINJA STEP: the star hits the enemy in front of you, you POOF to right behind them, and your next hit within 2.5 s is a BACKSTAB (x1.8)
function ItemHandler.ninjaStep(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local best, bs = nil, -1
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		local dist = fl.Magnitude
		if dist <= (def.range or 30) and dist > 0.5 and math.abs(d.Y) < 12 then
			local dot = fl.Unit:Dot(f)
			if dot >= (def.cone or 0.5) then
				local score = dot * 2 - dist / (def.range or 30)
				if score > bs then best, bs = t, score end
			end
		end
	end
	if not best then fxEvent:FireAllClients("starMiss", char, root.Position, f) return 0 end
	local t = best
	fxEvent:FireAllClients("starThrow", char, root.Position, t.model, def.flight or 0.25)
	local gen = ItemHandler.roundGen
	task.delay(def.flight or 0.25, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent or not root.Parent then return end
		local c = t.root.Position
		local d = Vector3.new(c.X - root.Position.X, 0, c.Z - root.Position.Z)
		local u = d.Magnitude > 0.1 and d.Unit or f
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", c, t.model)
			return
		end
		if push(t.root, u, def.knock or 20, def.lift or 0.2, knocker) then
			fxEvent:FireAllClients("hit", def.id, c, t.model, ownerId, def.knock or 20)
		end
		-- poof: land right behind where they were (on the far side, so your backstab sends them on the way they were going)
		local spot = c + u * (def.behind or 3)
		local g = ItemHandler.groundClear(spot + Vector3.new(0, 4, 0), 12)
		if not g then spot = c - u * (def.behind or 3) g = ItemHandler.groundClear(spot + Vector3.new(0, 4, 0), 12) end
		if g then
			fxEvent:FireAllClients("ninjaPoof", char, root.Position, spot)
			root.CFrame = CFrame.lookAt(Vector3.new(spot.X, g.Position.Y + 3, spot.Z), Vector3.new(c.X, g.Position.Y + 3, c.Z))
			root.AssemblyLinearVelocity = Vector3.zero
		end
		char:SetAttribute("SOPBackstabUntil", os.clock() + (def.window or 2.5))
		char:SetAttribute("SOPBackstabMult", def.mult or 1.8)
	end)
	return 1
end
-- Easel (placed): PAINT BY NUMBERS: the 3 enemies nearest the easel get 1, 2, 3 painted over their heads. Hit them IN ORDER: x1.5, x2, x2.5
ItemHandler.numbersOf = setmetatable({}, { __mode = "k" })
function ItemHandler.numbersHit(kc, model, troot)
	local st = ItemHandler.numbersOf[kc]
	if not st then return 1 end
	local want = st.list[st.next]
	if want and want == model then
		local m = st.mult[st.next] or 1
		fxEvent:FireAllClients("numbersHit", kc, model, troot.Position, st.next)
		st.next += 1
		if st.next > #st.list then
			fxEvent:FireAllClients("numbersDone", kc, troot.Position)
			ItemHandler.numbersOf[kc] = nil
			kc:SetAttribute("SOPNumbersUntil", nil)
		end
		return m
	end
	return 1
end
function ItemHandler.easelStep(e, now)
	local p = e.def.place
	if not e.esInit then
		if now - e.t0 < (p.armTime or 0.5) then return end
		e.esInit = true
		local cands = {}
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - e.pos).Magnitude
			if dd <= (p.sight or 40) then table.insert(cands, { t = t, d = dd }) end
		end
		table.sort(cands, function(a, b) return a.d < b.d end)
		local list = {}
		for k = 1, math.min(#cands, p.count or 3) do list[k] = cands[k].t.model end
		if #list == 0 then e.done = true fxEvent:FireAllClients("easelMiss", e.model, e.pos) return end
		ItemHandler.numbersOf[e.owner] = { list = list, next = 1, mult = p.mults or { 1.5, 2, 2.5 } }
		e.owner:SetAttribute("SOPNumbersUntil", now + (p.life or 10))
		fxEvent:FireAllClients("numbersOn", e.model, e.owner, list, p.life or 10)
	end
	if not ItemHandler.numbersOf[e.owner] then e.done = true end
end
-- ===== v175 batch AC1 helpers (lead #16) =====
-- small shared mover: a horizontal BodyVelocity that lives for `life` seconds
function ItemHandler.sopShove(troot, name, vel, life, force)
	local o = troot:FindFirstChild(name) if o then o:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = name
	bv.MaxForce = force or Vector3.new(4e4, 0, 4e4)
	bv.P = 4000
	bv.Velocity = vel
	bv.Parent = troot
	if life then Debris:AddItem(bv, life) end
	return bv
end
-- Didgeridoo: RUMBLE: a deep drone; for 4 s the ground under everyone near you vibrates and keeps shoving them a little in random directions
function ItemHandler.didgeRumble(char, root, def, knocker, ownerId)
	local dur, R = def.duration or 4, def.radius or 14
	fxEvent:FireAllClients("rumbleOn", char, dur, R)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and root.Parent and ItemHandler.roundGen == gen do
			task.wait(def.every or 0.6)
			if not root.Parent or ItemHandler.roundGen ~= gen then return end
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R)) do
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif not t.root:FindFirstChild("SOPItemKnock") then
					if knocker then KnockTag:tag(t.model, knocker) end
					t.model:SetAttribute("LastItemHit", os.clock())
					local a = math.random() * math.pi * 2
					ItemHandler.sopShove(t.root, "SOPRumble", Vector3.new(math.cos(a), 0, math.sin(a)) * (def.shove or 24), def.shoveTime or 0.18)
					fxEvent:FireAllClients("rumbleShake", t.model, t.root.Position)
				end
			end
		end
	end)
	return 1
end
-- Trophy: FETCH: the trophy flies out and lands; for 2.5 s every enemy near you can't help RUNNING to grab it. Throw it past the edge
function ItemHandler.trophyFetch(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local spot = root.Position + f * (def.range or 22)
	local g = ItemHandler.groundClear(spot + Vector3.new(0, 4, 0), 12)
	spot = Vector3.new(spot.X, g and (g.Position.Y + 0.2) or (root.Position.Y - 3), spot.Z)
	local dur = def.duration or 2.5
	fxEvent:FireAllClients("fetchOn", char, root.Position, spot, dur)
	local gen = ItemHandler.roundGen
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.sight or 26)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			stats.hits += 1
			table.insert(list, t)
			fxEvent:FireAllClients("fetchRun", t.model, spot)
		end
	end
	task.spawn(function()
		task.wait(def.delay or 0.35)
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen do
			for _, t in ipairs(list) do
				if t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") then
					local d = Vector3.new(spot.X - t.root.Position.X, 0, spot.Z - t.root.Position.Z)
					if d.Magnitude > 1.5 then
						ItemHandler.sopShove(t.root, "SOPFetch", d.Unit * (def.speed or 18), 0.15)
					end
				end
			end
			task.wait(0.05)
		end
	end)
	return 1
end
-- Scooter: MOMENTUM: ride for 7 s, speeding up the whole time (1x -> 2x). Ram someone: the faster you're going, the farther they fly
function ItemHandler.scooterOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 7
	local hum = char:FindFirstChildOfClass("Humanoid")
	char:SetAttribute("SOPScootUntil", os.clock() + dur)
	fxEvent:FireAllClients("scootOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local cd = setmetatable({}, { __mode = "k" })
		local lastMod = -1
		while os.clock() - t0 < dur and root.Parent and ItemHandler.roundGen == gen do
			local k = math.clamp((os.clock() - t0) / dur, 0, 1)
			local mult = 1 + k * ((def.maxMult or 2) - 1)
			if hum and os.clock() - lastMod >= 0.5 then
				lastMod = os.clock()
				CombatUtil.setMod(hum, "item_scooter", { mult = mult }, math.max(0.1, dur - (os.clock() - t0)))
				char:SetAttribute("SOPScootMult", mult)
			end
			local v = root.AssemblyLinearVelocity
			local fv = Vector3.new(v.X, 0, v.Z)
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude <= (def.ramR or 3) and math.abs(d.Y) < 4 and os.clock() >= (cd[t.model] or 0) then
					cd[t.model] = os.clock() + 0.8
					local dir = fv.Magnitude > 2 and fv.Unit or (fl.Magnitude > 0.1 and fl.Unit or Vector3.new(1, 0, 0))
					local kn = (def.knock or 16) * mult * mult
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, dir, kn, def.lift or 0.4, knocker) then
						fxEvent:FireAllClients("scootRam", char, t.model, t.root.Position, mult)
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn)
					end
				end
			end
			task.wait(0.05)
		end
		char:SetAttribute("SOPScootUntil", nil)
		char:SetAttribute("SOPScootMult", nil)
		if hum then pcall(CombatUtil.clearMod, hum, "item_scooter") end
		fxEvent:FireAllClients("scootOff", char)
	end)
	return 1
end
-- Abacus: LINE 'EM UP: every enemy near you slides into a neat single-file row in front of you, like beads on a wire, and is stuck there a moment
function ItemHandler.abacusLine(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 16)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			table.insert(list, t)
		end
	end
	table.sort(list, function(a, b) return (a.root.Position - root.Position).Magnitude < (b.root.Position - root.Position).Magnitude end)
	local slots = {}
	for k, t in ipairs(list) do
		if knocker then KnockTag:tag(t.model, knocker) end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
		slots[k] = root.Position + f * ((def.first or 4.5) + (k - 1) * (def.gap or 2.8))
	end
	fxEvent:FireAllClients("abacusOn", char, root.Position, f, #list)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.slide or 0.5) + (def.hold or 1.2) and ItemHandler.roundGen == gen do
			for k, t in ipairs(list) do
				if t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") then
					local d = Vector3.new(slots[k].X - t.root.Position.X, 0, slots[k].Z - t.root.Position.Z)
					local v = d * 9
					if v.Magnitude > 60 then v = v.Unit * 60 end
					ItemHandler.sopShove(t.root, "SOPAbacus", d.Magnitude > 0.3 and v or Vector3.zero, 0.15)
				end
			end
			task.wait(0.05)
		end
		for _, t in ipairs(list) do local o = t.root.Parent and t.root:FindFirstChild("SOPAbacus") if o then o:Destroy() end end
	end)
	return 1
end
-- Typewriter (placed): CLACKETY-CLACK: for 6 s keys fire down a lane in front of it, then DING: the carriage return slams the whole lane sideways
function ItemHandler.typewriterStep(e, now)
	local p = e.def.place
	if not e.twInit then
		e.twInit = true
		local lk = e.model:GetPivot().LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		e.dir = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.side = Vector3.new(-e.dir.Z, 0, e.dir.X)
		e.cd = setmetatable({}, { __mode = "k" })
		e.nextKey = now + (p.armTime or 0.4)
		fxEvent:FireAllClients("typeOn", e.model, e.pos, e.dir, p.typeTime or 6)
	end
	local function inLane(t, w)
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local along = fl:Dot(e.dir)
		return along > 0.5 and along <= (p.length or 20) and (fl - e.dir * along).Magnitude <= w and math.abs(d.Y) < 7
	end
	if now - e.t0 < (p.typeTime or 6) then
		if now >= e.nextKey then
			e.nextKey = now + (p.every or 0.25)
			fxEvent:FireAllClients("typeKey", e.model, e.pos, e.dir)
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
				if inLane(t, p.width or 3) and now >= (e.cd[t.model] or 0) then
					e.cd[t.model] = now + (p.keyCd or 0.5)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, e.dir, p.keyKnock or 14, p.keyLift or 0.2, e.knocker) then
						fxEvent:FireAllClients("typeHit", t.model, t.root.Position)
						fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.keyKnock or 14)
					end
				end
			end
		end
	elseif not e.dinged then
		e.dinged = true
		fxEvent:FireAllClients("typeDing", e.model, e.pos, e.dir, e.side, p.length or 20)
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			if inLane(t, (p.width or 3) + 1) then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, e.side, p.dingKnock or 50, p.dingLift or 0.5, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.dingKnock or 50)
				end
			end
		end
		e.done = true
	end
end
-- ===== v173 batch AB2 helpers (lead #16) =====
function ItemHandler.sopNearest(char, root, range)
	local best, bd = nil, range
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	return best
end
-- Magic Lamp: GENIE'S PUPPET: the genie lifts the nearest enemy and holds them in front of you; turn to carry them out over the void, then they drop
function ItemHandler.puppetFree(model, troot)
	model:SetAttribute("SOPPuppetUntil", nil)
	local o = troot and troot:FindFirstChild("SOPPuppet") if o then o:Destroy() end
end
function ItemHandler.geniePuppet(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 18)
	if not t then fxEvent:FireAllClients("genieMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local dur = def.duration or 3
	local untilT = os.clock() + dur
	t.model:SetAttribute("SOPPuppetUntil", untilT)
	fxEvent:FireAllClients("genieOn", char, t.model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		while (t.model:GetAttribute("SOPPuppetUntil") or 0) == untilT and os.clock() < untilT and root.Parent and t.root.Parent and ItemHandler.roundGen == gen do
			local lk = root.CFrame.LookVector
			local f = Vector3.new(lk.X, 0, lk.Z)
			f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
			local goal = root.Position + f * (def.hold or 9) + Vector3.new(0, def.up or 2.5, 0)
			local o = t.root:FindFirstChild("SOPPuppet")
			if not o then
				o = Instance.new("BodyVelocity")
				o.Name = "SOPPuppet"
				o.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				o.P = 5000
				o.Parent = t.root
			end
			local d = goal - t.root.Position
			local v = d * 7
			if v.Magnitude > 70 then v = v.Unit * 70 end
			o.Velocity = d.Magnitude > 0.3 and v or Vector3.zero
			task.wait(0.05)
		end
		local freed = (t.model:GetAttribute("SOPPuppetUntil") or 0) ~= untilT
		if t.root.Parent and not freed then ItemHandler.puppetFree(t.model, t.root) end
		fxEvent:FireAllClients("genieDrop", char, t.model, t.root.Position)
	end)
	return 1
end
-- Horseshoe: LUCKY STREAK: for 10 s every hit you land in a row knocks 25% harder (up to 2x); get hit and the streak resets
function ItemHandler.luckyStreak(char, root, def, knocker, ownerId)
	char:SetAttribute("SOPStreakUntil", os.clock() + (def.duration or 10))
	char:SetAttribute("SOPStreak", 0)
	char:SetAttribute("SOPStreakStep", def.step or 0.25)
	char:SetAttribute("SOPStreakCap", def.cap or 2)
	fxEvent:FireAllClients("streakOn", char, def.duration or 10)
	return 1
end
-- Trident: THROW & RECALL: it flies out (hitting anyone on the way), sticks, then flies BACK to you, dragging everyone on its path with it
function ItemHandler.tridentThrow(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local from = root.Position
	local range = def.range or 24
	local land = from + f * range
	local g = ItemHandler.groundClear(land + Vector3.new(0, 4, 0), 14)
	if g then land = Vector3.new(land.X, g.Position.Y + 1.5, land.Z) end
	local flight = def.flight or 0.45
	fxEvent:FireAllClients("tridentOut", char, from, land, flight)
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - from
		local fl = Vector3.new(d.X, 0, d.Z)
		local along = fl:Dot(f)
		if along > 0 and along <= range and (fl - f * along).Magnitude <= (def.width or 3) and math.abs(d.Y) < 6 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, f, def.knockOut or 24, def.liftOut or 0.3, knocker) then
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knockOut or 24)
			end
		end
	end
	local gen = ItemHandler.roundGen
	task.delay(flight + (def.stick or 1.8), function()
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		local to = root.Position
		fxEvent:FireAllClients("tridentBack", char, land, def.back or 0.35)
		local seg = Vector3.new(to.X - land.X, 0, to.Z - land.Z)
		local L = seg.Magnitude
		local u = L > 0.1 and seg.Unit or -f
		for _, t in ipairs(CombatUtil.getTargets(char)) do
			local d = t.root.Position - land
			local fl = Vector3.new(d.X, 0, d.Z)
			local along = fl:Dot(u)
			if along >= -2.5 and along <= L - 1.5 and (fl - u * along).Magnitude <= (def.widthBack or 3.5) and math.abs(t.root.Position.Y - to.Y) < 10 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, u, def.knockBack or 46, def.liftBack or 0.4, knocker) then
					fxEvent:FireAllClients("tridentDrag", char, t.model, t.root.Position)
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knockBack or 46)
				end
			end
		end
	end)
	return 1
end
-- Stopwatch: TIME BANK: for 6 s your hits don't knock yet; they're BANKED on whoever you hit. At the DING every banked hit lands at once
ItemHandler.banks = setmetatable({}, { __mode = "k" })
function ItemHandler.bankHit(kc, model, troot, flat, power, lift, knocker)
	local b = ItemHandler.banks[kc]
	if not b then return false end
	local e = b[model]
	if not e then
		e = { root = troot, v = Vector3.zero, p = 0, lift = 0, n = 0, knocker = knocker }
		b[model] = e
	end
	local f = Vector3.new(flat.X, 0, flat.Z)
	if f.Magnitude > 1e-3 then e.v += f.Unit * math.abs(power) end
	e.p += math.abs(power)
	e.lift = math.max(e.lift, lift or 0)
	e.n += 1
	e.knocker = knocker or e.knocker
	model:SetAttribute("LastItemHit", os.clock())
	fxEvent:FireAllClients("bankTick", kc, model, troot.Position, e.n)
	return true
end
function ItemHandler.timeBank(char, root, def, knocker, ownerId)
	local dur = def.duration or 6
	ItemHandler.banks[char] = {}
	char:SetAttribute("SOPBankUntil", os.clock() + dur)
	fxEvent:FireAllClients("bankOn", char, dur)
	local gen = ItemHandler.roundGen
	task.delay(dur, function()
		char:SetAttribute("SOPBankUntil", nil)
		local b = ItemHandler.banks[char]
		ItemHandler.banks[char] = nil
		if ItemHandler.roundGen ~= gen or not b then return end
		fxEvent:FireAllClients("bankDing", char, root.Parent and root.Position or nil)
		for model, e in pairs(b) do
			if e.root.Parent then
				local dir = e.v.Magnitude > 1e-3 and e.v.Unit or Vector3.new(1, 0, 0)
				local pw = math.min(def.cap or 130, e.p * (def.bonus or 1.1))
				ItemHandler._banking = true
				local ok, landed = pcall(push, e.root, dir, pw, math.max(e.lift, def.lift or 0.5), e.knocker, nil, true)
				ItemHandler._banking = false
				if ok and landed then
					fxEvent:FireAllClients("bankPay", model, e.root.Position, e.n)
					fxEvent:FireAllClients("hit", def.id, e.root.Position, model, ownerId, pw)
				end
			end
		end
	end)
	return 1
end
-- Hula Hoop: HULA LOOP: the hoop drops over the nearest enemy and they can't stop hula-ing round in a big wobbly circle for 4 s
function ItemHandler.hulaLoop(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("hulaMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local dur, R = def.duration or 4, def.radius or 5
	local a0 = math.random() * math.pi * 2
	local sgn = math.random() < 0.5 and -1 or 1
	local w = (def.speed or 16) / R
	local p0 = t.root.Position
	local center = p0 - Vector3.new(math.cos(a0), 0, math.sin(a0)) * R
	fxEvent:FireAllClients("hulaOn", char, t.model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and t.root.Parent and ItemHandler.roundGen == gen do
			if t.root:FindFirstChild("SOPItemKnock") then break end
			local ang = a0 + sgn * w * (os.clock() - t0 + 0.05)
			local goal = center + Vector3.new(math.cos(ang), 0, math.sin(ang)) * R
			local d = goal - t.root.Position
			local tan = Vector3.new(-math.sin(ang), 0, math.cos(ang)) * sgn * (def.speed or 16)
			local v = Vector3.new(d.X, 0, d.Z) * 6 + tan
			if v.Magnitude > 40 then v = v.Unit * 40 end
			local o = t.root:FindFirstChild("SOPHula")
			if not o then
				o = Instance.new("BodyVelocity")
				o.Name = "SOPHula"
				o.MaxForce = Vector3.new(4e4, 0, 4e4)
				o.P = 4000
				o.Parent = t.root
			end
			o.Velocity = v
			task.wait(0.05)
		end
		local o = t.root.Parent and t.root:FindFirstChild("SOPHula") if o then o:Destroy() end
		fxEvent:FireAllClients("hulaOff", t.model)
	end)
	return 1
end
-- ===== v172 batch AB1 helpers (lead #15) =====
-- Microphone: SIMON SAYS: three commands every enemy near you has to obey (HOP, SPIN, BACK UP)
function ItemHandler.simonSays(char, root, def, knocker, ownerId)
	local cmds = { "HOP", "SPIN", "BACK UP" }
	for k = #cmds, 2, -1 do local j = math.random(1, k) cmds[k], cmds[j] = cmds[j], cmds[k] end
	local gen = ItemHandler.roundGen
	fxEvent:FireAllClients("simonOn", char, def.radius or 20)
	task.spawn(function()
		for n, cmd in ipairs(cmds) do
			task.wait(n == 1 and (def.first or 0.5) or (def.gap or 1.1))
			if ItemHandler.roundGen ~= gen or not root.Parent then return end
			fxEvent:FireAllClients("simonSays", char, root.Position, cmd, def.radius or 20)
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 20)) do
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				else
					if knocker then KnockTag:tag(t.model, knocker) end
					t.model:SetAttribute("LastItemHit", os.clock())
					local hum = t.model:FindFirstChildOfClass("Humanoid")
					if cmd == "HOP" then
						if hum then pcall(function() hum.Jump = true end) end
						local bv = Instance.new("BodyVelocity")
						bv.Name = "SOPSimon"
						bv.MaxForce = Vector3.new(0, 3e4, 0)
						bv.P = 3000
						bv.Velocity = Vector3.new(0, def.hop or 34, 0)
						bv.Parent = t.root
						Debris:AddItem(bv, 0.2)
					elseif cmd == "SPIN" then
						local ang = math.random() * math.pi * 2
						t.root.CFrame = CFrame.new(t.root.Position) * CFrame.Angles(0, ang, 0)
					else
						local lk = t.root.CFrame.LookVector
						local back = -Vector3.new(lk.X, 0, lk.Z)
						back = back.Magnitude > 0.1 and back.Unit or Vector3.new(0, 0, 1)
						local bv = Instance.new("BodyVelocity")
						bv.Name = "SOPSimon"
						bv.MaxForce = Vector3.new(4e4, 0, 4e4)
						bv.P = 4000
						bv.Velocity = back * ((def.backDist or 9) / 0.35)
						bv.Parent = t.root
						Debris:AddItem(bv, 0.35)
					end
					fxEvent:FireAllClients("simonObey", t.model, t.root.Position, cmd)
				end
			end
		end
	end)
	return 1
end
-- Hoverboard: HOVER: hold your altitude for 6 s (cross gaps!), faster; your underglow zaps whoever you pass close to
function ItemHandler.hoverOff(char)
	char:SetAttribute("SOPHoverUntil", nil)
	local r = char:FindFirstChild("HumanoidRootPart")
	local o = r and r:FindFirstChild("SOPHover") if o then o:Destroy() end
	fxEvent:FireAllClients("hoverOff", char)
end
function ItemHandler.hoverOn(char, root, def, knocker, ownerId)
	local g = ItemHandler.groundClear(root.Position, 8)
	local alt = (g and g.Position.Y or (root.Position.Y - 3)) + (def.height or 4.2)
	local untilT = os.clock() + (def.duration or 6)
	char:SetAttribute("SOPHoverUntil", untilT)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then CombatUtil.setMod(hum, "item_hover", { mult = def.speed or 1.3 }, def.duration or 6) end
	fxEvent:FireAllClients("hoverOn", char, def.duration or 6)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local cd = setmetatable({}, { __mode = "k" })
		while (char:GetAttribute("SOPHoverUntil") or 0) > os.clock() and root.Parent and ItemHandler.roundGen == gen do
			local o = root:FindFirstChild("SOPHover")
			if not o then
				o = Instance.new("BodyVelocity")
				o.Name = "SOPHover"
				o.MaxForce = Vector3.new(0, 4e4, 0)
				o.P = 4000
				o.Parent = root
			end
			o.Velocity = Vector3.new(0, math.clamp((alt - root.Position.Y) * 6, -20, 20), 0)
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - root.Position
				local f = Vector3.new(d.X, 0, d.Z)
				if f.Magnitude <= (def.zapR or 3) and math.abs(d.Y) < 5 and os.clock() >= (cd[t.model] or 0) then
					cd[t.model] = os.clock() + 0.8
					fxEvent:FireAllClients("hoverZap", char, t.model, t.root.Position)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), def.knock or 30, def.lift or 0.5, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 30)
					end
				end
			end
			task.wait(0.05)
		end
		if root.Parent then ItemHandler.hoverOff(char) end
	end)
	return 1
end
-- Sled: PASSENGER: the first enemy to touch it is plopped in, YANKED to you on the rope, then flung over your head
function ItemHandler.sledStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.4) then return end
	local oroot = e.owner:FindFirstChild("HumanoidRootPart")
	if not oroot then e.done = true return end
	e.spos = e.spos or e.pos
	if not e.rider then
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local d = t.root.Position - e.spos
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 2.6) and d.Y > -1 and d.Y < 6 and not CombatUtil.isProtected(t.model) then
				e.rider = t
				e.yankT = now
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("LastItemHit", now)
				stats.hits += 1
				fxEvent:FireAllClients("sledGot", e.model, t.model, e.spos)
				break
			end
		end
		return
	end
	local t = e.rider
	if not t.root.Parent or t.root:FindFirstChild("SOPItemKnock") then e.done = true return end
	local dt = math.min(0.2, now - (e.lastT or now))
	e.lastT = now
	local to = Vector3.new(oroot.Position.X - e.spos.X, 0, oroot.Position.Z - e.spos.Z)
	local dist = to.Magnitude
	if dist <= (p.stop or 3.2) or now - e.yankT > (p.maxYank or 3) then
		e.done = true
		local o = t.root:FindFirstChild("SOPPassenger") if o then o:Destroy() end
		local lk = oroot.CFrame.LookVector
		local over = -Vector3.new(lk.X, 0, lk.Z) -- over your head: out behind you
		fxEvent:FireAllClients("sledFling", e.model, t.model, t.root.Position)
		if push(t.root, over.Magnitude > 0.1 and over or to.Unit, p.knock or 46, p.lift or 1.3, e.knocker) then
			fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 46)
		end
		return
	end
	local u = to.Unit
	local nxt = e.spos + u * math.min(dist, (p.yank or 34) * dt)
	local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 8)
	if g then nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z) end
	e.spos = nxt
	e.pos = nxt
	e.model:PivotTo(CFrame.lookAt(nxt, nxt - u))
	local o = t.root:FindFirstChild("SOPPassenger") if o then o:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPPassenger"
	bv.MaxForce = Vector3.new(6e4, 6e4, 6e4)
	bv.P = 5000
	local goal = nxt + Vector3.new(0, 3, 0)
	local d = goal - t.root.Position
	bv.Velocity = u * (p.yank or 34) + (d.Magnitude > 0.3 and d * 6 or Vector3.zero)
	bv.Parent = t.root
	Debris:AddItem(bv, 0.2)
end
-- Dynamite: FUSE CHASE: the lit fuse spark races along the ground after the nearest enemy; if it catches them, BOOM
function ItemHandler.fuseChase(char, root, def, knocker, ownerId)
	local best, bd = nil, def.sight or 40
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	local lk = root.CFrame.LookVector
	local pos = root.Position + Vector3.new(lk.X, 0, lk.Z) * 2
	local g0 = ItemHandler.groundClear(pos + Vector3.new(0, 2, 0), 9)
	pos = Vector3.new(pos.X, g0 and g0.Position.Y or (root.Position.Y - 3), pos.Z)
	if not best then fxEvent:FireAllClients("fuseFizzle", char, pos) return 0 end
	local t = best
	fxEvent:FireAllClients("fuseOn", char, t.model, pos)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0, last, lastFx = os.clock(), os.clock(), 0
		while os.clock() - t0 < (def.life or 7) and ItemHandler.roundGen == gen and t.root.Parent do
			local now = os.clock()
			local dt = math.min(0.2, now - last)
			last = now
			local to = Vector3.new(t.root.Position.X - pos.X, 0, t.root.Position.Z - pos.Z)
			if to.Magnitude <= (def.catch or 1.6) and math.abs(t.root.Position.Y - 3 - pos.Y) < 5 then
				fxEvent:FireAllClients("fuseBoom", char, pos, def.boomR or 6)
				for _, o in ipairs(CombatUtil.getTargets(CombatUtil.selfBlast(def, char))) do -- v200: the boom catches you too
					local d = o.root.Position - pos
					local f = Vector3.new(d.X, 0, d.Z)
					if f.Magnitude <= (def.boomR or 6) and d.Y > -2 and d.Y < 8 then
						if CombatUtil.isProtected(o.model) then
							fxEvent:FireAllClients("block", o.root.Position, o.model)
						elseif push(o.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), def.knock or 60, def.lift or 0.7, knocker) then
							fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, ownerId, def.knock or 60)
						end
					end
				end
				return
			end
			local nxt = pos + to.Unit * math.min(to.Magnitude, (def.speed or 13) * dt)
			local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 8)
			if not g then break end -- the spark won't follow them over the edge
			pos = Vector3.new(nxt.X, g.Position.Y, nxt.Z)
			if now - lastFx >= 0.1 then lastFx = now fxEvent:FireAllClients("fuseAt", char, pos) end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("fuseFizzle", char, pos)
	end)
	return 1
end

-- ===== v138 batch O1 helpers =====
-- Tennis Racket: every enemy shot within reach in front of you is batted back the way you swing
function ItemHandler.parry(char, root, def, look, knocker, ownerId)
	local act = ItemHandler._active
	if not act then return 0 end
	local n = 0
	local hits = {}
	for id, pr in pairs(act) do
		if pr.shooter ~= char and pr.prev then
			local to = pr.prev - root.Position
			local fl = Vector3.new(to.X, 0, to.Z)
			if to.Magnitude <= (def.parry or 8) and (fl.Magnitude < 1 or fl.Unit:Dot(look) > 0.2) and pr.def.proj.path ~= "boomerang" then
				table.insert(hits, { id = id, pr = pr })
			end
		end
	end
	for _, h in ipairs(hits) do -- (launch adds to the table, so not inside the pairs loop)
		local id, pr = h.id, h.pr
		act[id] = nil
		fxEvent:FireAllClients("projEnd", id, pr.prev, Vector3.new(0, 1, 0), "reflect", char)
		local dir = (look + Vector3.new(0, 0.08, 0)).Unit
		ItemHandler._launch(pr.def, char, knocker, ownerId, pr.prev + look * 1.5, dir, 1, 0)
		fxEvent:FireAllClients("parry", char, pr.prev)
		n += 1
	end
	return n
end

-- Popsicle: every other item you carry gets +1 use and is ready now
function ItemHandler.popsicleRefill(char, player, tool)
	local n = 0
	local bags = { char }
	local bp = player and player:FindFirstChildOfClass("Backpack")
	if bp then table.insert(bags, bp) end
	local okBp, bb = pcall(backpackFor, char, false)
	if okBp and bb and bb ~= bp then table.insert(bags, bb) end
	for _, bag in ipairs(bags) do
		for _, t in ipairs(bag:GetChildren()) do
			if t:IsA("Tool") and t ~= tool and t:GetAttribute("ItemId") and t:GetAttribute("ItemId") ~= "Popsicle" then
				local u = t:GetAttribute("Uses")
				if u then
					t:SetAttribute("Uses", u + 1)
					if (t:GetAttribute("MaxUses") or 0) < u + 1 then t:SetAttribute("MaxUses", u + 1) end
					t:SetAttribute("UsedUp", nil)
					n += 1
				end
				local iid = t:GetAttribute("ItemId")
				local key = player and player.UserId or char
				if lastUse[key] then lastUse[key][iid] = nil end
				if player then cooldownEvent:FireClient(player, iid, 0) end
			end
		end
	end
	fxEvent:FireAllClients("refill", char, n)
	return n
end

-- Lightbulb: FLASH: everyone close who is looking at you is blinded (bots can't aim)
function ItemHandler.bulbFlash(char, root, def, knocker)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 32)) do
		local to = root.Position - t.root.Position
		local lk = t.root.CFrame.LookVector
		local fl = Vector3.new(to.X, 0, to.Z)
		if fl.Magnitude < 2 or Vector3.new(lk.X, 0, lk.Z).Unit:Dot(fl.Unit) > 0.35 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				n += 1
				t.model:SetAttribute("SOPInkUntil", os.clock() + (def.flashTime or 2.2))
				t.model:SetAttribute("LastItemHit", os.clock())
				fxEvent:FireAllClients("blinded", t.model, def.flashTime or 2.2)
			end
		end
	end
	fxEvent:FireAllClients("flash", char, root.Position, def.range or 32)
	return n
end

-- ===== v137 Parachute: armed for 20 s; knocked off -> it opens by itself and glides you back to your last footing =====
local chutes = {}
ItemHandler.chutes = chutes
function ItemHandler.chuteArm(char, root, def)
	chutes[char] = { root = root, untilT = os.clock() + (def.duration or 20), ground = nil, acc = 0 }
	char:SetAttribute("SOPChuteUntil", os.clock() + (def.duration or 20))
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("ParachutePack")
	local old = char:FindFirstChild("SOPChutePack") if old then old:Destroy() end
	if tpl and torso then -- worn on the back while it's armed
		local m = tpl:Clone()
		m.Name = "SOPChutePack"
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true end end
		pcall(function() m:ScaleTo(1.2) end)
		m:PivotTo(torso.CFrame * CFrame.new(0, 0.1, torso.Size.Z / 2))
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = p w.Part1 = torso w.Parent = p end
		end
		m.Parent = char
		Debris:AddItem(m, (def.duration or 20) + 4)
	end
	fxEvent:FireAllClients("chuteArm", char, def.duration or 20)
end
local function chuteDisarm(char)
	chutes[char] = nil
	if char.Parent then
		char:SetAttribute("SOPChuteUntil", nil)
		local m = char:FindFirstChild("SOPChutePack") if m then m:Destroy() end
	end
end
function ItemHandler.chuteDeploy(char, c)
	chutes[char] = nil
	char:SetAttribute("SOPChuteUntil", nil)
	local root = c.root
	local target = c.ground
	if not (root and root.Parent and target) then chuteDisarm(char) return end
	local k = root:FindFirstChild("SOPItemKnock") if k then k:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPChute"
	bv.MaxForce = Vector3.new(4e4, 6e4, 4e4)
	bv.P = 3000
	bv.Parent = root
	fxEvent:FireAllClients("chute", char, 3.2)
	task.spawn(function()
		local t0 = os.clock()
		while bv.Parent and root.Parent and char.Parent and os.clock() - t0 < 3.2 do
			local to = target - root.Position
			local fl = Vector3.new(to.X, 0, to.Z)
			local up
			if root.Position.Y < target.Y + 3 then up = 26 else up = -3 end -- lift up to above your spot, then drift down onto it
			local hv = fl.Magnitude > 0.5 and fl.Unit * math.min(20, fl.Magnitude * 3) or Vector3.zero
			bv.Velocity = hv + Vector3.new(0, up, 0)
			if fl.Magnitude < 1.5 and root.Position.Y < target.Y + 4 then break end
			task.wait(0.05)
		end
		if bv.Parent then bv:Destroy() end
		local m = char:FindFirstChild("SOPChutePack") if m then m:Destroy() end
		fxEvent:FireAllClients("chuteEnd", char)
	end)
end
local chuteAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(chutes) == nil then return end
	chuteAcc += dt
	if chuteAcc < 0.1 then return end
	chuteAcc = 0
	local now = os.clock()
	for char, c in pairs(chutes) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not (char.Parent and c.root.Parent and hum and hum.Health > 0) or now > c.untilT then chuteDisarm(char) return end
			local feet = feetOf(char, c.root)
			local g = groundUnderAny(char, c.root.Position, feet + 1.5)
			if g then
				c.ground = c.root.Position
			elseif c.ground and c.root.Position.Y < c.ground.Y - 6 and c.root.AssemblyLinearVelocity.Y < -8 then
				ItemHandler.chuteDeploy(char, c)
			end
		end)
		if not ok then chutes[char] = nil warn("[ItemHandler] chute: " .. tostring(err)) end
	end
end)

-- ===== v135 batch N2 helpers =====
-- Rolling Pin: rolled like dough: flat on the ground, rolling along the hit for a moment (no lift)
local doughTok = setmetatable({}, { __mode = "k" })
function ItemHandler.doughRoll(e, dir, cfg)
	local hum = e.hum or e.model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local fl = Vector3.new(dir.X, 0, dir.Z)
	fl = fl.Magnitude > 0.1 and fl.Unit or Vector3.new(1, 0, 0)
	local tok = {}
	doughTok[e.model] = tok
	local dur = cfg.time or 1.1
	task.delay(0.12, function() -- let the bonk's own knock start first, then the roll takes over along the ground
		if doughTok[e.model] ~= tok or not e.root.Parent then return end
		local k = e.root:FindFirstChild("SOPItemKnock") if k then k:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPDough"
		bv.MaxForce = Vector3.new(3e4, 0, 3e4)
		bv.P = 3000
		bv.Velocity = fl * (cfg.speed or 24)
		bv.Parent = e.root
		Debris:AddItem(bv, dur)
		hum.PlatformStand = true
		e.model:SetAttribute("SOPDoughUntil", os.clock() + dur)
		fxEvent:FireAllClients("dough", e.model, dur, fl)
		task.delay(dur, function()
			if doughTok[e.model] == tok then
				doughTok[e.model] = nil
				if hum.Parent and hum.Health > 0 then hum.PlatformStand = false end
				if e.model.Parent then e.model:SetAttribute("SOPDoughUntil", nil) end
			end
		end)
	end)
end

-- Sponge: soaks up hits, then SQUEEZES them back out as a splash
local sponges = {}
ItemHandler.sponges = sponges
function ItemHandler.spongeOn(char, root, def, knocker, ownerId)
	local tok = { n = 0, def = def, root = root, knocker = knocker, ownerId = ownerId }
	sponges[char] = tok
	char:SetAttribute("SOPSpongeUntil", os.clock() + (def.duration or 6))
	char:SetAttribute("SOPSpongeN", 0)
	fxEvent:FireAllClients("spongeUp", char, def.duration or 6)
	task.delay(def.duration or 6, function()
		if sponges[char] == tok then ItemHandler.spongeSqueeze(char) end
	end)
end
function ItemHandler.spongeSoak(model)
	local sp = sponges[model]
	if not sp or sp.squeezed then return 1 end
	sp.n += 1
	model:SetAttribute("SOPSpongeN", sp.n)
	fxEvent:FireAllClients("spongeSoak", model, sp.n)
	if sp.n >= (sp.def.soakMax or 3) then task.defer(function() if sponges[model] == sp then ItemHandler.spongeSqueeze(model) end end) end
	return sp.def.soakMul or 0.25
end
function ItemHandler.spongeSqueeze(char)
	local sp = sponges[char]
	sponges[char] = nil
	if char.Parent then char:SetAttribute("SOPSpongeUntil", nil) char:SetAttribute("SOPSpongeN", nil) end
	if not sp then return 0 end
	sp.squeezed = true
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not (root and hum and hum.Health > 0) then return 0 end
	local d = sp.def
	local power = (d.squeezeBase or 18) + (d.squeezePer or 12) * sp.n
	local hits = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, d.squeezeRadius or 10)) do
		local to = t.root.Position - root.Position
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		elseif push(t.root, Vector3.new(to.X, 0, to.Z), power, 0.4, sp.knocker) then
			hits += 1
			fxEvent:FireAllClients("hit", d.id, t.root.Position, t.model, sp.ownerId, power)
		end
	end
	fxEvent:FireAllClients("spongeSqueeze", char, root.Position, d.squeezeRadius or 10, sp.n)
	return hits
end

-- Pufferfish: they puff up: float up and drift helplessly, pricking anyone close, then deflate and drop
local puffs = setmetatable({}, { __mode = "k" })
function ItemHandler.puffOn(model, root, vel, def, knocker, shooter)
	local p = def.proj
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local tok = {}
	puffs[model] = tok
	local dur = p.puffTime or 2
	local fl = Vector3.new(vel.X, 0, vel.Z)
	fl = fl.Magnitude > 0.1 and fl.Unit or Vector3.new(0, 0, 0)
	model:SetAttribute("SOPPuffUntil", os.clock() + dur)
	if knocker then KnockTag:tag(model, knocker) end
	fxEvent:FireAllClients("puffUp", model, dur)
	task.delay(0.1, function()
		if puffs[model] ~= tok or not root.Parent then return end
		local k = root:FindFirstChild("SOPItemKnock") if k then k:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPPuff"
		bv.MaxForce = Vector3.new(2e4, 4e4, 2e4)
		bv.P = 2500
		bv.Velocity = fl * (p.drift or 7) + Vector3.new(0, p.rise or 7, 0)
		bv.Parent = root
		Debris:AddItem(bv, dur)
		hum.PlatformStand = true
		local t0 = os.clock()
		local pricked = {}
		local gen = ItemHandler.roundGen
		while os.clock() - t0 < dur and puffs[model] == tok and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			bv.Velocity = fl * (p.drift or 7) + Vector3.new(0, (p.rise or 7) * (1 - (os.clock() - t0) / dur), 0)
			for _, t in ipairs(CombatUtil.inRadius(root.Position, model, p.prickRadius or 4.5)) do
				if t.model ~= shooter and os.clock() >= (pricked[t.model] or 0) then
					pricked[t.model] = os.clock() + 0.6
					local to = t.root.Position - root.Position
					if not CombatUtil.isProtected(t.model) and push(t.root, Vector3.new(to.X, 0, to.Z), p.prickKnock or 30, 0.35, knocker) then
						fxEvent:FireAllClients("prick", root.Position, t.model, nil)
					end
				end
			end
			task.wait(0.15)
		end
		if bv.Parent then bv:Destroy() end
		if puffs[model] == tok then
			puffs[model] = nil
			if hum.Parent and hum.Health > 0 then hum.PlatformStand = false end
			if model.Parent then model:SetAttribute("SOPPuffUntil", nil) end
			fxEvent:FireAllClients("puffDown", model)
		end
	end)
end

-- UFO: beam them up, then fly them the way the owner faces, then drop
function ItemHandler.ufoAbduct(char, root, e, def, knocker, tool)
	local hum = e.hum or e.model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local liftT, carryT = def.liftTime or 0.7, def.carryTime or 1.6
	e.model:SetAttribute("SOPUfoUntil", os.clock() + liftT + carryT)
	KnockTag:tag(e.model, knocker)
	e.model:SetAttribute("LastItemHit", os.clock())
	-- the saucer itself: a copy of the held toy, scaled up, hovering over them
	local m = Instance.new("Model")
	m.Name = "SOPUfo"
	local h = tool and tool:FindFirstChild("Handle")
	for _, q in ipairs(tool and tool:GetChildren() or {}) do
		if q:IsA("BasePart") and q ~= h then
			local c = q:Clone()
			for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
			c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false
			c.CFrame = (h and h.CFrame:ToObjectSpace(q.CFrame)) or CFrame.new()
			c.Parent = m
		end
	end
	m.WorldPivot = CFrame.new()
	pcall(function() m:ScaleTo(3.3) end) -- (the held toy is already x1.6)
	m.Parent = Workspace:FindFirstChild("SOPPlaced") or Workspace
	local function above() return CFrame.new(e.root.Position + Vector3.new(0, 6.5, 0)) end
	m:PivotTo(above())
	fxEvent:FireAllClients("ufo", e.model, m, liftT + carryT)
	task.spawn(function()
		local o = e.root:FindFirstChild("SOPUfo") if o then o:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPUfo"
		bv.MaxForce = Vector3.new(4e4, 6e4, 4e4)
		bv.P = 3000
		bv.Velocity = Vector3.new(0, (def.liftHeight or 7) / liftT, 0)
		bv.Parent = e.root
		hum.PlatformStand = true
		local t0 = os.clock()
		while os.clock() - t0 < liftT + carryT and bv.Parent and e.root.Parent and hum.Health > 0 and char.Parent do
			local k = os.clock() - t0
			if k > liftT then
				local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
				look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
				bv.Velocity = look * (def.carrySpeed or 13) + Vector3.new(0, 0.5, 0)
			end
			if m.Parent then m:PivotTo(above() * CFrame.Angles(0, k * 4, 0)) end
			task.wait(0.05)
		end
		if bv.Parent then bv:Destroy() end
		if hum.Parent and hum.Health > 0 then hum.PlatformStand = false end
		if e.model.Parent then e.model:SetAttribute("SOPUfoUntil", nil) end
		fxEvent:FireAllClients("ufoDrop", e.model, m)
		if m.Parent then Debris:AddItem(m, 0.6) end
	end)
end

-- Garden Rake: DIZZY = you stumble around on your own (a drifting wobble that keeps changing direction), no jumping
local dizzyTok = setmetatable({}, { __mode = "k" })
function ItemHandler.dizzyOn(t, dur, knocker)
	local tok = {}
	dizzyTok[t.model] = tok
	local o = t.root:FindFirstChild("SOPDizzy") if o then o:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPDizzy"
	bv.MaxForce = Vector3.new(2.2e4, 0, 2.2e4)
	bv.P = 2000
	bv.Velocity = Vector3.zero
	bv.Parent = t.root
	Debris:AddItem(bv, dur)
	CombatUtil.setMod(t.hum, "item_dizzy", { noJump = true }, dur)
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	t.model:SetAttribute("SOPDizzyUntil", os.clock() + dur)
	fxEvent:FireAllClients("dizzy", t.model, dur)
	task.spawn(function()
		local a = math.random() * math.pi * 2
		local t0 = os.clock()
		while os.clock() - t0 < dur and bv.Parent and dizzyTok[t.model] == tok do
			a += (math.random() - 0.5) * 2.4
			bv.Velocity = Vector3.new(math.cos(a), 0, math.sin(a)) * 9
			task.wait(0.3)
		end
		if dizzyTok[t.model] == tok and t.model.Parent then t.model:SetAttribute("SOPDizzyUntil", nil) end
	end)
end

-- Disco Ball: on each beat everyone near it (not the owner) is swayed sideways (alternating), no jumping
function ItemHandler.discoBeat(e)
	local p = e.def.place
	local R = p.radius or 14
	e.dancers = e.dancers or {}
	local side = (e.beats % 2 == 0) and 1 or -1
	for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), R)) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		if math.abs(d.Y) < 9 and not CombatUtil.isProtected(t.model) then
			local perp = fl.Magnitude > 0.3 and Vector3.new(-fl.Z, 0, fl.X).Unit or Vector3.new(1, 0, 0)
			local o = t.root:FindFirstChild("SOPDance") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPDance"
			bv.MaxForce = Vector3.new(2.5e4, 0, 2.5e4)
			bv.P = 2500
			bv.Velocity = perp * side * (p.sway or 11)
			bv.Parent = t.root
			Debris:AddItem(bv, (p.beat or 0.5) * 0.85)
			CombatUtil.setMod(t.hum, "item_dance", { noJump = true }, (p.beat or 0.5) + 0.1)
			if not e.dancers[t.model] then
				e.dancers[t.model] = true
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("LastItemHit", os.clock())
				fxEvent:FireAllClients("dancing", t.model, math.max(0.5, (p.life or 5) - (os.clock() - e.t0)))
			end
		end
	end
	if e.beats == 1 then fxEvent:FireAllClients("disco", e.pos, R, e.model, p.life or 5) end
end

-- Rubber Duck: SQUEAK! everyone near it (not the owner) can't help waddling over to it for a moment
function ItemHandler.duckSqueak(e)
	local p = e.def.place
	local R = p.radius or 18
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), R)) do
		local to = e.pos - t.root.Position
		local fl = Vector3.new(to.X, 0, to.Z)
		if math.abs(to.Y) < 10 and fl.Magnitude > 1.5 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				n += 1
				local dir = fl.Unit
				local dur = p.lureTime or 1.0
				local o = t.root:FindFirstChild("SOPLure") if o then o:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPLure"
				bv.MaxForce = Vector3.new(3e4, 0, 3e4)
				-- never carry them past the duck: slow down as they get close
				bv.Velocity = dir * math.min(p.lureSpeed or 16, fl.Magnitude / dur)
				bv.P = 2500
				bv.Parent = t.root
				Debris:AddItem(bv, dur)
				pcall(function() t.root.CFrame = CFrame.lookAt(t.root.Position, t.root.Position + dir) end)
				CombatUtil.setMod(t.hum, "item_lure", { noJump = true }, dur)
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("LastItemHit", os.clock())
				fxEvent:FireAllClients("lured", t.model, dur, e.pos)
			end
		end
	end
	fxEvent:FireAllClients("squeak", e.pos, R, e.model)
	return n
end

local function hideThrown(tool, def, delay)
	local tok = (tool:GetAttribute("SOPHideTok") or 0) + 1
	tool:SetAttribute("SOPHideTok", tok)
	for _, p in ipairs(tool:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "Handle" and p.Name ~= "HoldRoot" then
			if p:GetAttribute("SOPBaseT") == nil then p:SetAttribute("SOPBaseT", p.Transparency) end
			p.Transparency = 1
		end
	end
	task.delay(delay or math.max(0.3, (def.cooldown or 0.5) * 0.8), function()
		if not tool.Parent or tool:GetAttribute("SOPHideTok") ~= tok or tool:GetAttribute("UsedUp") then return end
		for _, p in ipairs(tool:GetDescendants()) do
			if p:IsA("BasePart") then
				local b = p:GetAttribute("SOPBaseT")
				if b ~= nil then p.Transparency = b end
			end
		end
	end)
end

local function perform(key, player, char, knocker, id, a)
	local def = Defs.Items[id]
	if not def or type(a) ~= "table" then return false end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return false end
	local tool = heldTool(char, id)
	if not tool or tool:GetAttribute("UsedUp") then return false end
	local isBot = player == nil
	local phase = a.phase
	if phase ~= "cancel" and ((char:GetAttribute("SOPHoneyUntil") or 0) > os.clock() or (char:GetAttribute("SOPFrozenUntil") or 0) > os.clock()
		or (char:GetAttribute("SOPTimeStopUntil") or 0) > os.clock() or (char:GetAttribute("SOPGrabbedUntil") or 0) > os.clock()
		or (char:GetAttribute("SOPSilenceUntil") or 0) > os.clock()) then -- v131: silenced by a Gong -- v128: frozen in time / held up by a plunger
		-- v115: sticky hands (Honey Pot) / frozen solid (Freeze Ray): no items for a moment
		if player and phase ~= "start" then fxEvent:FireClient(player, "miss", id, (char:GetAttribute("SOPHoneyUntil") or 0) > os.clock() and "Sticky hands!" or "Frozen!") end
		return false
	end
	if def.v2 then -- [ItemsV2] meter items (Shield / Phoenix Feather / Gust Fan) run in ItemsV2Server (bots come through here)
		if ItemHandler.v2Perform then return ItemHandler.v2Perform(key, player, char, knocker, id, a, tool, def) == true end
		return false
	end
	if phase ~= "cancel" and id ~= "GhostPotion" and (char:GetAttribute("SOPGhostUntil") or 0) > os.clock() and ItemHandler.ghostOff then ItemHandler.ghostOff(char) end -- v120: using an item shows you
	if phase ~= "cancel" and (char:GetAttribute("SOPChainUntil") or 0) > os.clock() and ItemHandler.FLY_ITEMS[id] then -- v144 Kettlebell: too heavy to fly
		if player and phase ~= "start" then fxEvent:FireClient(player, "miss", id, "Too heavy to fly!") end
		return false
	end
	if phase ~= "cancel" and (char:GetAttribute("SOPForgetUntil") or 0) > os.clock() then -- v152 Fishbowl: goldfish memory
		if player and phase ~= "start" then fxEvent:FireClient(player, "miss", id, "Forgot how!") end
		return false
	end
	if phase ~= "cancel" and phase ~= "start" and (char:GetAttribute("SOPDonutUntil") or 0) > os.clock() and not onCooldown(key, id, def) then -- v151 Donut: the donut eats this use
		char:SetAttribute("SOPDonutUntil", nil)
		if chargeStart[key] then chargeStart[key][id] = nil end
		startCooldown(key, id, def, player)
		consume(tool, def, 0.3)
		fxEvent:FireAllClients("donutEat", char, id)
		if isBot then botAnim(char, def.anims.idle, def.anims.charge) end
		return false
	end
	if phase ~= "cancel" and phase ~= "start" and (char:GetAttribute("SOPJinxUntil") or 0) > os.clock() and not onCooldown(key, id, def) and math.random() < (char:GetAttribute("SOPJinxChance") or 0.5) then -- v188 Salt Shaker: jinxed, the item BACKFIRES
		if chargeStart[key] then chargeStart[key][id] = nil end
		startCooldown(key, id, def, player)
		consume(tool, def, 0.3)
		fxEvent:FireAllClients("jinxBackfire", char, id, root.Position)
		local lv = root.CFrame.LookVector
		local back = Vector3.new(-lv.X, 0, -lv.Z)
		if back.Magnitude < 0.1 then back = Vector3.new(1, 0, 0) end
		push(root, back.Unit, char:GetAttribute("SOPJinxKnock") or 24, 0.5, ItemHandler.jinxBy and ItemHandler.jinxBy[char])
		if isBot then botAnim(char, def.anims.idle, def.anims.charge) end
		return false
	end
	if phase ~= "cancel" and phase ~= "start" and (char:GetAttribute("SOPBucketUntil") or 0) > os.clock() and finite(a.dir) and a.dir.Magnitude > 0.5 then -- v150 Bucket Head: the aim goes wild
		local w = math.rad(char:GetAttribute("SOPBucketWild") or 75)
		a.dir = CFrame.Angles(0, (math.random() * 2 - 1) * w, 0):VectorToWorldSpace(a.dir)
		fxEvent:FireAllClients("bucketWild", char)
	end
	if phase ~= "cancel" and phase ~= "start" and (char:GetAttribute("SOPAlarmUntil") or 0) > os.clock() and ItemHandler.alarmJolt then ItemHandler.alarmJolt(char) end -- v145 Alarm Clock

	if phase == "start" then
		if def.kind ~= "charge" and def.kind ~= "throw" then return false end
		-- v110: a bot doesn't start drawing something it can't fire yet (e.g. its Boomerang is still out): it used to draw,
		-- get refused at release and stand frozen in the draw pose
		if isBot and onCooldown(key, id, def) then return false end
		chargeStart[key] = chargeStart[key] or {}
		chargeStart[key][id] = os.clock()
		if isBot then botAnim(char, def.anims.charge, def.anims.idle) end
		fxEvent:FireAllClients("charge", id, char)
		return true
	elseif phase == "cancel" then
		if chargeStart[key] then chargeStart[key][id] = nil end
		if isBot then botAnim(char, def.anims.idle, def.anims.charge) end
		return true
	end

	if onCooldown(key, id, def) then return false end

	if phase == "fire" then
		if def.kind ~= "charge" and def.kind ~= "throw" then return false end
		local origin, dir = a.origin, a.dir
		if not finite(origin) or not finite(dir) then return false end
		if dir.Magnitude < 0.5 or dir.Magnitude > 1.5 then return false end
		dir = dir.Unit
		if math.abs(dir.Y) > 0.9962 then -- v194: aim is clamped to 85 degrees up/down (the v194 aim never asks for more)
			local f = Vector3.new(dir.X, 0, dir.Z)
			if f.Magnitude < 1e-3 then f = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z) end
			if f.Magnitude < 1e-3 then f = Vector3.new(0, 0, -1) end
			dir = (f.Unit * 0.0872 + Vector3.new(0, dir.Y > 0 and 0.9962 or -0.9962, 0)).Unit
		end
		local head = char:FindFirstChild("Head") or root
		if (origin - head.Position).Magnitude > 8 then origin = head.Position end -- never fire from somewhere else
		do -- Nov 2 2026: and never from the far side of a wall: the hand must be in plain sight of the head
			local lp = RaycastParams.new()
			lp.FilterType = Enum.RaycastFilterType.Exclude
			lp.FilterDescendantsInstances = { char, projFolder }
			lp.IgnoreWater = true
			if (origin - head.Position).Magnitude > 0.05 and Workspace:Raycast(head.Position, origin - head.Position, lp) then origin = head.Position end
		end
		local started = chargeStart[key] and chargeStart[key][id]
		if chargeStart[key] then chargeStart[key][id] = nil end
		local held = started and (os.clock() - started) or 0
		local maxCharge = math.clamp(held / def.chargeTime + 0.2, 0, 1)
		local charge = math.clamp(AntiCheat:validNumber(a.charge, 0, 1) or 0, def.minCharge or 0, math.max(def.minCharge or 0, maxCharge))
		local pr = launch(def, char, knocker, player and player.UserId or 0, origin, dir.Unit, charge, a.nonce)
		if not pr then return false end
		if def.proj.onHit == "peel" or def.proj.onHit == "padland" then -- v329: what it is set down as when it lands (the tool may be used up by then)
			local tpl = tool:Clone()
			for _, p in ipairs(tpl:GetDescendants()) do
				if p:IsA("BasePart") and p:GetAttribute("SOPBaseT") ~= nil then p.Transparency = p:GetAttribute("SOPBaseT") end
			end
			pr.tpl = tpl
		end
		if def.proj.volley and def.proj.volley > 1 then -- v134 Toaster: extra slices in a little fan
			local sp = math.rad(def.proj.spread or 8)
			for k = 1, def.proj.volley - 1 do
				local ang = sp * (k % 2 == 1 and 1 or -1) * math.ceil(k / 2)
				local d2 = (CFrame.fromAxisAngle(Vector3.new(0, 1, 0), ang):VectorToWorldSpace(dir.Unit))
				launch(def, char, knocker, player and player.UserId or 0, origin, d2.Unit, charge, 0)
			end
		end
		startCooldown(key, id, def, player, def.proj.path == "boomerang" and (pr.life or 0) or nil)
		consume(tool, def, def.proj.path == "boomerang" and (pr.life or 1) or 0.25)
		if def.hidePart then -- v111 Grappling Hook: the claw on the gun is what flies; it's back once the reel is over
			local part = tool:FindFirstChild(def.hidePart, true)
			if part and part:IsA("BasePart") then
				if part:GetAttribute("SOPBaseT") == nil then part:SetAttribute("SOPBaseT", part.Transparency) end
				part.Transparency = 1
				local tok = (part:GetAttribute("SOPHideTok") or 0) + 1
				part:SetAttribute("SOPHideTok", tok)
				task.delay((pr.life or 1) + 0.5, function()
					local g = grapples[char]
					local wait = g and math.max(0, g.untilT - os.clock()) or 0
					task.delay(wait, function()
						if part.Parent and part:GetAttribute("SOPHideTok") == tok then part.Transparency = part:GetAttribute("SOPBaseT") or 0 end
					end)
				end)
			end
		end
		if def.kind == "throw" then -- v106: everyone sees the thrown thing leave the hand (v107: a boomerang until it's back)
			hideThrown(tool, def, def.proj.path == "boomerang" and math.max(0.3, (pr.life or 1) - 0.05) or nil)
		end
		if isBot then botAnim(char, def.anims.fire, def.anims.charge) task.delay(0.4, function() if char.Parent and tool.Parent == char then botAnim(char, def.anims.idle) end end) end
	elseif phase == "swing" then
		if def.kind ~= "melee" then return false end
		if def.travel and not ItemHandler.tideReserve() then return false end -- wave budget full: nothing starts, nothing is spent
		startCooldown(key, id, def, player)
		swingCount[key] = (swingCount[key] or 0) + 1
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		local dir = a.dir
		if finite(dir) then
			local f = Vector3.new(dir.X, 0, dir.Z)
			if f.Magnitude > 0.1 and look.Magnitude > 0.1 and f.Unit:Dot(look.Unit) > -0.2 then look = f end
		end
		look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
		if isBot then
			local list = def.anims.swing
			botAnim(char, list[(swingCount[key] - 1) % #list + 1])
		end
		fxEvent:FireAllClients("swing", id, char, swingCount[key])
		if def.lunge then -- Boxing Glove: a short forward step into the punch (horizontal only; gravity still applies)
			local old = root:FindFirstChild("SOPItemLunge")
			if old then old:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPItemLunge"
			bv.Velocity = look * def.lunge
			bv.MaxForce = Vector3.new(1e5, 0, 1e5)
			bv.P = 3000
			bv.Parent = root
			Debris:AddItem(bv, 0.16)
		end
		if def.consumeOnSwing then consume(tool, def, 0.3 + (def.windup or 0)) end
		local function doHits()
			-- revamp (Slam Hammer, Nov 5): the ATTACKER's feet must be down when the slam lands - jump during the windup and it whiffs:
			-- no ring, no hits, the charge comes back (same refund as a refused Hookshot/Swap shot). Covers every slam+groundOnly def (Slam Hammer, Tide Wave).
			if def.slam and def.groundOnly and slamAirborne({ hum = char:FindFirstChildOfClass("Humanoid"), root = root, model = char }, def.airClear or 2.5) then
				if def.travel then ItemHandler.tideRelease() end -- give the reserved wave slot back too
				ItemHandler.refundUse(char, def, "Whiffed in the air - slam saved!", ItemHandler.roundGen)
				fxEvent:FireAllClients("slamFizzle", id, char)
				return
			end
			if def.travel then ItemHandler.tideRelease() tideStart(def, char, root.Position, look, id, knocker, player and player.UserId or 0) -- OFFLINE TRIAL (Tide Wave): see crest manager
				if def.slam then fxEvent:FireAllClients("slam", id, root.Position - Vector3.new(0, 2.6, 0), def.range, char) end
				return
			end
			local cands = CombatUtil.inRadius(root.Position, char, def.range + 2.5)
			table.sort(cands, function(x, y) return (x.root.Position - root.Position).Magnitude < (y.root.Position - root.Position).Magnitude end)
			local n = 0
			local parried = (def.parry and ItemHandler.parry) and ItemHandler.parry(char, root, def, look, knocker, player and player.UserId or 0) or 0 -- v138 Tennis Racket
			local sweepDir = (def.sweep and ItemHandler.sweepDir) and ItemHandler.sweepDir(char, root, look) or nil -- v142 Feather Duster
			for _, e in ipairs(cands) do
				local to = e.root.Position - root.Position
				local flat = Vector3.new(to.X, 0, to.Z)
				local inFront = flat.Magnitude < 1.2 or flat.Unit:Dot(look) >= def.arcDot
				if inFront and math.abs(to.Y) <= 7 and not (def.groundOnly and slamAirborne(e, def.airClear or 2.5)) then
					local hitPos = e.root.Position:Lerp(root.Position, 0.3) + Vector3.new(0, 0.5, 0)
					if def.breaksShield and e.model:FindFirstChild(CombatUtil.SHIELD_NAME) then -- v116 Wrecking Ball: smash through
						e.model:FindFirstChild(CombatUtil.SHIELD_NAME):Destroy()
						fxEvent:FireAllClients("shieldBreak", hitPos, e.model)
					end
					if CombatUtil.isProtected(e.model) then
						if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, e.model, knocker, def.knock, def.heavy == true) end -- [ItemsV2] Slam Hammer = heavy
						fxEvent:FireAllClients("block", hitPos, e.model)
					elseif (e.model:GetAttribute("SOPSpicyUntil") or 0) > os.clock() then -- v131 Chili: hit someone on fire and YOU get burned away
						local back = root.Position - e.root.Position
						push(root, Vector3.new(back.X, 0, back.Z), def.knock * 0.9, 0.45, Players:GetPlayerFromCharacter(e.model) or e.model, nil, nil, nil, true)
						fxEvent:FireAllClients("burn", char, root.Position)
					else
						local pdir = flat.Magnitude > 0.1 and flat or look
						if sweepDir then pdir = sweepDir end
						local kn, lf = def.knock, def.lift
						if def.combo then -- v129 Squeaky Hammer: back-to-back bonks on the same person hit harder and harder
							local c = ItemHandler.combos[e.model]
							local tnow = os.clock()
							if c and c.by == char and tnow - c.t <= (def.comboWindow or 2.5) then c.n = math.min(c.n + 1, #def.combo) else c = { by = char, n = 1 } end
							c.t = tnow
							ItemHandler.combos[e.model] = c
							kn = def.knock * def.combo[c.n]
							if c.n == #def.combo then lf = (def.lift or 0.3) + 0.25 ItemHandler.combos[e.model] = nil end
							fxEvent:FireAllClients("combo", e.model, c.n, #def.combo)
						end
						if def.gold and math.random() < (def.gold.chance or 0.3) then -- v154 Pickaxe: STRIKE GOLD
							kn = kn * (def.gold.mult or 2.6)
							lf = (lf or 0.35) + 0.15
							fxEvent:FireAllClients("goldStrike", e.model, hitPos)
						end
						if def.saveup and ItemHandler.piggyMul then -- v147 Piggy Bank: saved-up power
							local pm = ItemHandler.piggyMul(char, def)
							kn = kn * pm
							fxEvent:FireAllClients("piggy", e.model, hitPos, pm)
						end
						if def.toss then -- v156 Pitchfork: forked up and over your head, lands behind you
							pdir = -Vector3.new(look.X, 0, look.Z)
							fxEvent:FireAllClients("forkToss", e.model, char)
						end
						if def.swat and ItemHandler.swat then ItemHandler.swat(e, pdir, def, knocker) else -- v144 Fly Swatter
						push(e.root, pdir, kn, lf, knocker, nil, nil, nil, not def.toss and not def.dough and not def.sleep and not def.flatten)
						end
						if def.dough and ItemHandler.doughRoll then ItemHandler.doughRoll(e, pdir, def.dough) end -- v135 Rolling Pin
						if def.flatten and ItemHandler.flattenOn then ItemHandler.flattenOn(e, def.flatten, knocker) end -- v152 Paint Roller
						if def.sleep and ItemHandler.drowsyOn then ItemHandler.drowsyOn(e, def.sleep, knocker) end -- v145 Pillow
						fxEvent:FireAllClients("hit", id, hitPos, e.model, player and player.UserId or 0, kn)
					end
					n += 1
					if n >= (def.maxTargets or 1) then break end
				end
			end
			-- limited melee items (Knockback Stick, Bat) use a charge only when they land
			if def.saveup then ItemHandler.piggyLast[char] = os.clock() end -- v147 Piggy Bank: the savings start again
			if (n > 0 or parried > 0) and not def.consumeOnSwing then consume(tool, def, 0.3) end
			if def.slam then fxEvent:FireAllClients("slam", id, root.Position - Vector3.new(0, 2.6, 0), def.range, char) end -- v104 Hammer shockwave
		end
		if (def.windup or 0) > 0 then
			-- heavy swings land a beat after the click (matches the animation); nothing if you died or dropped it meanwhile
			task.delay(def.windup, function()
				if char.Parent and hum.Health > 0 and tool.Parent == char then
					local ok, err = pcall(doHits)
					if not ok then warn("[ItemHandler] swing " .. id .. ": " .. tostring(err)) end
				elseif def.travel then
					ItemHandler.tideRelease() -- died / dropped it during the windup: give the reserved wave slot back
				end
			end)
		else
			doHits()
		end
	elseif phase == "use" then
		if def.kind == "self" then
			startCooldown(key, id, def, player)
			tool:SetAttribute("UsedUp", true) -- one drink / one shield; no double use during the animation
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			task.delay(def.useTime or 0, function()
				if not char.Parent or hum.Health <= 0 then return end
				if id == "EnergyDrink" or def.effect == "energy" then -- [ItemsV2] Turbo Soda
					CombatUtil.setMod(hum, "item_energy", { mult = def.speedMult, jumpMult = def.jumpMult }, def.duration)
					energyFx(root, def.duration)
					fxEvent:FireAllClients("energy", char, def.duration)
				elseif id == "Shield" then
					shieldUp(char, root, def.duration)
					fxEvent:FireAllClients("shield", char, def.duration)
				elseif id == "Feather" then
					featherUp(char, root, def)
				elseif id == "GoldenApple" then
					appleUp(char, def)
				elseif id == "MirrorShield" then -- v112
					mirrorUp(char, def)
				elseif id == "BalloonBunch" then -- v114
					balloonUp(char, root, def, tool)
				elseif id == "Hourglass" then -- v115
					rewindTo(char, root, def)
				elseif id == "GhostPotion" then -- v120
					ghostOn(char, def)
				elseif id == "FishingNet" then -- v132
					ItemHandler.netUp(char, def)
				elseif id == "BubbleTea" then -- v139
					ItemHandler.bobaOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Popsicle" then -- v138
					ItemHandler.popsicleRefill(char, player, tool)
				elseif id == "Lightbulb" then -- v138
					ItemHandler.bulbFlash(char, root, def, knocker)
				elseif id == "ParachutePack" then -- v137
					ItemHandler.chuteArm(char, root, def)
				elseif id == "Bell" then -- v142
					ItemHandler.karmaBell(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Cupcake" then -- v143
					ItemHandler.frostingOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "RollerSkate" then -- v144
					ItemHandler.skateOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "BirthdayCake" then -- v144
					ItemHandler.cakeOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "CrystalBall" then -- v145
					char:SetAttribute("SOPForesightUntil", os.clock() + (def.duration or 10))
					fxEvent:FireAllClients("foresight", char, def.duration or 10)
				elseif id == "Lollipop" then -- v147
					ItemHandler.hypnoSpin(char, root, def, knocker)
				elseif id == "Shovel" then -- v149
					ItemHandler.burrow(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "GlowStick" then -- v149
					ItemHandler.glowOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "FoamFinger" then -- v150
					char:SetAttribute("SOPHypeUntil", os.clock() + (def.duration or 10))
					char:SetAttribute("SOPHype", 0)
					fxEvent:FireAllClients("hypeOn", char, def.duration or 10)
				elseif id == "Accordion" then -- v150
					ItemHandler.accordionClap(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "WateringCan" then -- v150
					ItemHandler.beanstalk(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Guitar" then -- v151
					ItemHandler.powerChord(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Wrench" then -- v151
					ItemHandler.wrenchRewire(char, root, def, knocker, player and player.UserId or 0)
````
