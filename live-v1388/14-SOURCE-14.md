# v1388 source pack 14

Dated Nov 28, 2026 reference, exported Nov 28. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0177-part-3

Path: `ServerScriptService/ItemHandler.server.lua`

Class: Script. Source line 7505; part 3 of 5. Full script SHA-256: `0b3a9fbb01fca1e8adf8f6ccece66c40edca3ccb1d0e8a16026695be3bf86fe6`.

````lua
	e.wetT = e.wetT or {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - goal
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 3.6) and d.Y < 0 and d.Y > -14 and not CombatUtil.isProtected(t.model) then
			CombatUtil.setMod(t.hum, "item_rain", { mult = p.slow or 0.65, noJump = true }, 0.3)
			if now - (e.wetT[t.model] or 0) > 1 then
				e.wetT[t.model] = now
				t.model:SetAttribute("SOPWetUntil", now + 3)
				fxEvent:FireAllClients("wet", t.model, 3)
				fxEvent:FireAllClients("rained", t.model)
			end
		end
	end
end
function ItemHandler.rainZap(e)
	local p = e.def.place
	local cpos = e.cpos or e.model:GetPivot().Position
	fxEvent:FireAllClients("rainZap", cpos, p.radius or 3.6)
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - cpos
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude <= (p.radius or 3.6) + 0.8 and d.Y < 0 and d.Y > -14 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local dir = fl.Magnitude > 0.3 and fl or Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
				if push(t.root, dir, p.zapKnock or 48, p.zapLift or 0.6, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.zapKnock or 48)
					stats.hits += 1
				end
			end
		end
	end
end

-- Cupcake: sticky frosting: anyone you bump into is stuck to you and dragged along, then flung off
function ItemHandler.frostingOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 5
	char:SetAttribute("SOPFrostingUntil", os.clock() + dur)
	fxEvent:FireAllClients("frosting", char, dur)
	local stuck = {}
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and root.Parent and ItemHandler.roundGen == gen do
			local h = char:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then break end
			local n = 0
			for _, s in pairs(stuck) do if s.bp.Parent then n += 1 end end
			if n < (def.maxStuck or 3) then
				for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.grabRadius or 3.6)) do
					if not stuck[t.model] and not CombatUtil.isProtected(t.model) and n < (def.maxStuck or 3) then
						local off = t.root.Position - root.Position
						off = Vector3.new(off.X, 0, off.Z)
						off = (off.Magnitude > 0.3 and off.Unit or Vector3.new(1, 0, 0)) * 2.6
						local bp = Instance.new("BodyPosition")
						bp.Name = "SOPFrosting"
						bp.MaxForce = Vector3.new(6e4, 6e4, 6e4)
						bp.P = 1.5e4
						bp.D = 700
						bp.Position = root.Position + off
						bp.Parent = t.root
						stuck[t.model] = { t = t, bp = bp, off = off }
						if knocker then KnockTag:tag(t.model, knocker) end
						t.model:SetAttribute("LastItemHit", os.clock())
						fxEvent:FireAllClients("stuck", t.model, char)
						n += 1
					end
				end
			end
			for _, s in pairs(stuck) do
				if s.bp.Parent then s.bp.Position = root.Position + s.off end
			end
			task.wait(0.05)
		end
		char:SetAttribute("SOPFrostingUntil", nil)
		fxEvent:FireAllClients("unfrosting", char)
		for _, s in pairs(stuck) do
			local held = s.bp.Parent ~= nil
			if held then s.bp:Destroy() end
			if held and ItemHandler.roundGen == gen and s.t.root.Parent and s.t.hum.Health > 0 then
				local dir = s.t.root.Position - (root.Parent and root.Position or s.t.root.Position)
				dir = Vector3.new(dir.X, 0, dir.Z)
				if dir.Magnitude < 0.3 then dir = s.off end
				if push(s.t.root, dir, def.fling or 44, def.flingLift or 0.5, knocker) then
					fxEvent:FireAllClients("hit", def.id, s.t.root.Position, s.t.model, ownerId, def.fling or 44)
					stats.hits += 1
				end
			end
		end
	end)
	return 1
end
-- ===== v144 batch Q1 helpers =====
ItemHandler.FLY_ITEMS = { TeleportPearl = true, Feather = true, GrapplingHook = true, PortalPads = true, BalloonBunch = true, PogoStick = true,
	RocketBoots = true, MagicCarpet = true, Kite = true, Jetpack = true, Umbrella = true, SpringShoes = true, ParachutePack = true, JumpPad = true }

-- Hair Dryer: the first person in the stream is lifted off their feet and floated along while it stays on them
function ItemHandler.dryerOn(char, root, def, look, knocker, ownerId)
	local gen = ItemHandler.roundGen
	local dur = def.duration or 2.5
	fxEvent:FireAllClients("dryer", char, dur, def.range or 18)
	local held = {} -- model -> { bv, y0, last }
	task.spawn(function()
		local t0 = os.clock()
		local first = true
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local h = char:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then break end
			local dir = look
			if not first then
				local lk = root.CFrame.LookVector
				dir = Vector3.new(lk.X, 0, lk.Z)
				dir = dir.Magnitude > 0.1 and dir.Unit or look
			end
			first = false
			local origin = root.Position
			local best, bAlong = nil, (def.range or 18)
			for _, t in ipairs(CombatUtil.inRadius(origin, char, (def.range or 18) + 8)) do
				local to = t.root.Position - origin
				local along = to:Dot(dir)
				if along > 0 and along <= (def.range or 18) and to.Y > -6 and to.Y < 10 then
					local perp = to - dir * along
					perp = Vector3.new(perp.X, 0, perp.Z)
					if perp.Magnitude <= (def.beam or 2.6) + along * 0.05 and along < bAlong then best, bAlong = t, along end
				end
			end
			local now = os.clock()
			if best and not CombatUtil.isProtected(best.model) then
				local hd = held[best.model]
				if not hd or not hd.bv.Parent then
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPDryer"
					bv.MaxForce = Vector3.new(1.6e4, 4.5e4, 1.6e4)
					bv.P = 3000
					bv.Velocity = Vector3.zero
					bv.Parent = best.root
					hd = { bv = bv, y0 = best.root.Position.Y, t = best }
					held[best.model] = hd
					if knocker then KnockTag:tag(best.model, knocker) end
					best.model:SetAttribute("LastItemHit", now)
					fxEvent:FireAllClients("dried", best.model)
					stats.hits += 1
				end
				hd.last = now
				local vy = math.clamp((hd.y0 + (def.hover or 6) - best.root.Position.Y) * 3, -4, 16)
				hd.bv.Velocity = dir * (def.drift or 9) + Vector3.new(0, vy, 0)
			end
			for m, hd in pairs(held) do -- out of the stream for a moment: they drop
				if hd.bv.Parent and now - (hd.last or 0) > 0.25 then hd.bv:Destroy() end
			end
			task.wait(def.tick or 0.1)
		end
		for _, hd in pairs(held) do if hd.bv.Parent then hd.bv:Destroy() end end
	end)
	return 1
end

-- Kettlebell: ball and chain: slow, no jumping, and too heavy to fly for 5 s
local chainTok = setmetatable({}, { __mode = "k" })
function ItemHandler.chainOn(model, def)
	local p = def.proj
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local dur = p.chainTime or 5
	local tok = {}
	chainTok[model] = tok
	model:SetAttribute("SOPChainUntil", os.clock() + dur)
	model:SetAttribute("LastItemHit", os.clock())
	CombatUtil.setMod(hum, "item_chain", { mult = p.chainSlow or 0.5, noJump = true }, dur)
	fxEvent:FireAllClients("chained", model, dur)
	task.delay(dur, function()
		if chainTok[model] == tok and model.Parent then
			model:SetAttribute("SOPChainUntil", nil)
			fxEvent:FireAllClients("unchained", model)
		end
	end)
end

-- Roller Skates: fast for 8 s; skate into someone and they're rammed (harder the faster you go)
function ItemHandler.skateOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 8
	char:SetAttribute("SOPSkateUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_skate", { mult = def.speedMult or 1.55 }, dur)
	fxEvent:FireAllClients("skate", char, dur)
	local gen = ItemHandler.roundGen
	local cd = {}
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			task.wait(0.08)
			local v = root.AssemblyLinearVelocity
			local fv = Vector3.new(v.X, 0, v.Z)
			if fv.Magnitude >= (def.ramMin or 18) then
				local dir = fv.Unit
				for _, t in ipairs(CombatUtil.inRadius(root.Position, char, 4.5)) do
					local to = t.root.Position - root.Position
					local fl = Vector3.new(to.X, 0, to.Z)
					if fl.Magnitude <= 3.6 and math.abs(to.Y) < 4 and (fl.Magnitude < 0.5 or fl.Unit:Dot(dir) > 0.2) and os.clock() >= (cd[t.model] or 0) then
						cd[t.model] = os.clock() + 0.8
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						else
							local kn = math.min(fv.Magnitude * (def.ramMul or 1.7), def.ramMax or 52)
							if push(t.root, dir + fl.Unit * 0.3, kn, 0.4, knocker) then
								fxEvent:FireAllClients("ram", t.model, t.root.Position)
								fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn)
								stats.hits += 1
							end
						end
					end
				end
			end
		end
		if char.Parent then char:SetAttribute("SOPSkateUntil", nil) end
		fxEvent:FireAllClients("unskate", char)
	end)
	return 1
end

-- Fly Swatter: anyone airborne is spiked straight down; on the ground they're squashed flat for a moment
function ItemHandler.swat(e, pdir, def, knocker)
	local sw = def.swat or {}
	local airborne = groundUnderAny(e.model, e.root.Position, 4.2) == nil -- nothing under their feet = in the air
	if airborne then
		for _, n in ipairs({ "SOPItemKnock", "SOPJet", "SOPBalloon", "SOPKite", "SOPCarpet", "SOPPogoUp", "SOPRocketUp", "SOPUmbrella", "SOPDryer", "SOPChute", "SOPPadUp", "SOPTrampUp" }) do
			local o = e.root:FindFirstChild(n) if o then o:Destroy() end
		end
		if knocker then KnockTag:tag(e.model, knocker) end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPSpike"
		bv.MaxForce = Vector3.new(3e4, 1e5, 3e4)
		bv.P = 5000
		bv.Velocity = pdir.Unit * (sw.spikeFwd or 26) + Vector3.new(0, -(sw.spikeDown or 75), 0)
		bv.Parent = e.root
		Debris:AddItem(bv, 0.35)
		e.model:SetAttribute("LastItemHit", os.clock())
		fxEvent:FireAllClients("spiked", e.model, e.root.Position)
	else
		push(e.root, pdir, def.knock or 14, 0, knocker)
		CombatUtil.setMod(e.hum, "item_squash", { freeze = true, noJump = true }, sw.squash or 1.0)
		fxEvent:FireAllClients("squashed", e.model, sw.squash or 1.0)
	end
end

-- Birthday Cake: 5 candle flames orbit you for 7 s; touch one and you're burned away
function ItemHandler.cakeOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 7
	local N = def.flames or 5
	char:SetAttribute("SOPCakeUntil", os.clock() + dur)
	fxEvent:FireAllClients("cake", char, dur, N, def.orbit or 4.2, def.spin or 3.2)
	local gen = ItemHandler.roundGen
	local cd = {}
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and root.Parent and ItemHandler.roundGen == gen do
			local h = char:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then break end
			local ang0 = (os.clock() - t0) * (def.spin or 3.2)
			local c = root.Position
			for _, t in ipairs(CombatUtil.inRadius(c, char, (def.orbit or 4.2) + (def.hitR or 1.8) + 2)) do
				if os.clock() >= (cd[t.model] or 0) then
					for k = 0, N - 1 do
						local a = ang0 + k * (2 * math.pi / N)
						local fp = c + Vector3.new(math.cos(a) * (def.orbit or 4.2), 0, math.sin(a) * (def.orbit or 4.2))
						local d = t.root.Position - fp
						if Vector3.new(d.X, 0, d.Z).Magnitude <= (def.hitR or 1.8) and math.abs(d.Y) < 4 then
							cd[t.model] = os.clock() + 0.7
							if CombatUtil.isProtected(t.model) then
								fxEvent:FireAllClients("block", t.root.Position, t.model)
							else
								local away = t.root.Position - c
								away = Vector3.new(away.X, 0, away.Z)
								if push(t.root, away.Magnitude > 0.2 and away or Vector3.new(1, 0, 0), def.knock or 34, def.lift or 0.4, knocker) then
									fxEvent:FireAllClients("burn", t.model, t.root.Position)
									fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 34)
									stats.hits += 1
								end
							end
							break
						end
					end
				end
			end
			task.wait(0.05)
		end
		if char.Parent then char:SetAttribute("SOPCakeUntil", nil) end
		fxEvent:FireAllClients("uncake", char)
	end)
	return 1
end
-- ===== v145 batch Q2 helpers =====
-- Crystal Ball: the first knock on you is dodged: you blink sideways onto solid ground
function ItemHandler.foresightDodge(model, dir, knocker)
	local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
	if kc == model then return false end -- your own recoil isn't a hit
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	model:SetAttribute("SOPForesightUntil", nil)
	local fl = Vector3.new(dir.X, 0, dir.Z)
	if fl.Magnitude < 0.1 then fl = Vector3.new(1, 0, 0) end
	fl = fl.Unit
	local side = Vector3.new(-fl.Z, 0, fl.X)
	local B = 5
	local pick
	for _, cand in ipairs({ side, -side, -fl }) do
		local to = root.Position + cand * B
		if groundUnderAny(model, to + Vector3.new(0, 2, 0), 14) then pick = to break end
	end
	local from = root.Position
	if pick then
		root.CFrame = CFrame.new(pick) * root.CFrame.Rotation
		pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	end
	local o = root:FindFirstChild("SOPItemKnock") if o then o:Destroy() end
	fxEvent:FireAllClients("foresee", model, from, pick or from)
	return true
end

-- Pillow: drowsy, then asleep on the floor; a hit wakes them up flying
local sleepTok = setmetatable({}, { __mode = "k" })
function ItemHandler.drowsyOn(e, sp, knocker)
	if (e.model:GetAttribute("SOPSleepUntil") or 0) > os.clock() or (e.model:GetAttribute("SOPDrowsyUntil") or 0) > os.clock() then return end
	local tok = {}
	sleepTok[e.model] = tok
	e.model:SetAttribute("SOPDrowsyUntil", os.clock() + (sp.delay or 1.2))
	fxEvent:FireAllClients("drowsy", e.model, sp.delay or 1.2)
	CombatUtil.setMod(e.hum, "item_drowsy", { mult = 0.7 }, sp.delay or 1.2)
	local gen = ItemHandler.roundGen
	task.delay(sp.delay or 1.2, function()
		if sleepTok[e.model] ~= tok or ItemHandler.roundGen ~= gen or not (e.root.Parent and e.hum.Health > 0) then return end
		e.model:SetAttribute("SOPDrowsyUntil", nil)
		if CombatUtil.isProtected(e.model) then return end
		local dur = sp.time or 2
		e.model:SetAttribute("SOPSleepUntil", os.clock() + dur)
		e.model:SetAttribute("SOPWake", sp.wake or 1.5)
		if knocker then KnockTag:tag(e.model, knocker) end
		CombatUtil.setMod(e.hum, "item_sleep", { freeze = true, noJump = true, platformStand = true }, dur)
		fxEvent:FireAllClients("asleep", e.model, dur)
		task.delay(dur, function()
			if sleepTok[e.model] == tok and e.model.Parent and (e.model:GetAttribute("SOPSleepUntil") or 0) > 0 then
				e.model:SetAttribute("SOPSleepUntil", nil)
				fxEvent:FireAllClients("awake", e.model)
			end
		end)
	end)
end
function ItemHandler.wakeUp(model)
	local m = math.clamp(model:GetAttribute("SOPWake") or 1.5, 1, 2)
	model:SetAttribute("SOPSleepUntil", nil)
	sleepTok[model] = nil
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then CombatUtil.clearMod(hum, "item_sleep") end
	fxEvent:FireAllClients("awake", model, true)
	return m
end

-- Alarm Clock: clings on for 6 s; every item they use sets it off and jolts them
function ItemHandler.alarmOn(model, def, knocker)
	local p = def.proj
	model:SetAttribute("SOPAlarmUntil", os.clock() + (p.alarmTime or 6))
	ItemHandler.alarmBy = ItemHandler.alarmBy or setmetatable({}, { __mode = "k" })
	ItemHandler.alarmBy[model] = { knocker = knocker, def = def, last = 0 }
	fxEvent:FireAllClients("alarmOn", model, p.alarmTime or 6)
end
function ItemHandler.alarmJolt(char)
	local rec = ItemHandler.alarmBy and ItemHandler.alarmBy[char]
	local root = char:FindFirstChild("HumanoidRootPart")
	if not rec or not root or os.clock() - rec.last < 0.6 then return end
	rec.last = os.clock()
	local p = rec.def.proj
	task.defer(function()
		if not root.Parent then return end
		local lk = root.CFrame.LookVector
		local a = math.random() * math.pi * 2
		local dir = -Vector3.new(lk.X, 0, lk.Z) * 0.6 + Vector3.new(math.cos(a), 0, math.sin(a)) * 0.6
		push(root, dir, p.joltKnock or 34, p.joltLift or 0.45, rec.knocker)
		fxEvent:FireAllClients("alarmRing", char, root.Position)
		stats.hits += 1
	end)
end

-- Spinning Top: everyone near is swept round it in a whirlpool, then flung off
function ItemHandler.topStep(e, now)
	local p = e.def.place
	e.swept = e.swept or {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local inside = fl.Magnitude <= (p.radius or 10) and d.Y > -3 and d.Y < 8
		local sw = e.swept[t.model]
		if inside and not CombatUtil.isProtected(t.model) then
			if not sw or not sw.bv.Parent then
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPWhirl"
				bv.MaxForce = Vector3.new(3e4, 0, 3e4)
				bv.P = 3000
				bv.Velocity = Vector3.zero
				bv.Parent = t.root
				sw = { bv = bv, t = t }
				e.swept[t.model] = sw
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("LastItemHit", now)
				fxEvent:FireAllClients("whirled", t.model)
			end
			local u = fl.Magnitude > 0.3 and fl.Unit or Vector3.new(1, 0, 0)
			local tang = Vector3.new(-u.Z, 0, u.X)
			sw.bv.Velocity = tang * (p.swirl or 20) + u * math.clamp(((p.orbit or 5) - fl.Magnitude) * 3, -14, 10)
		elseif sw and sw.bv.Parent and fl.Magnitude > (p.radius or 10) + 3 then
			sw.bv:Destroy()
		end
	end
end
function ItemHandler.topFling(e)
	local p = e.def.place
	fxEvent:FireAllClients("topFling", e.pos, p.radius or 10)
	for m, sw in pairs(e.swept or {}) do
		local held = sw.bv.Parent ~= nil
		if held then sw.bv:Destroy() end
		local t = sw.t
		if held and t.root.Parent and t.hum.Health > 0 then
			local d = t.root.Position - e.pos
			local u = Vector3.new(d.X, 0, d.Z)
			u = u.Magnitude > 0.3 and u.Unit or Vector3.new(1, 0, 0)
			local tang = Vector3.new(-u.Z, 0, u.X)
			if push(t.root, u * 0.7 + tang * 0.7, p.fling or 52, p.flingLift or 0.45, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.fling or 52)
				stats.hits += 1
			end
		end
	end
end
-- ===== v147 batch R1 helpers =====
-- Cymbals: CRASH, everyone near staggers back and is rattled (slow recharge, see startCooldown)
function ItemHandler.cymbalCrash(char, root, def, knocker, ownerId)
	local n = 0
	fxEvent:FireAllClients("crash", char, root.Position, def.range or 10)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.range or 10) + 1)) do
		local d = t.root.Position - root.Position
		if math.abs(d.Y) < 7 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local fl = Vector3.new(d.X, 0, d.Z)
				push(t.root, fl.Magnitude > 0.3 and fl or Vector3.new(1, 0, 0), def.knock or 24, def.lift or 0.3, knocker)
				t.model:SetAttribute("SOPRattledUntil", os.clock() + (def.rattleTime or 6))
				fxEvent:FireAllClients("rattled", t.model, def.rattleTime or 6)
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 24)
				n += 1
				stats.hits += 1
			end
		end
	end
	return n
end

-- Magic Wand: hexed for 5 s: every hit they land backfires (see push())
ItemHandler.hexBy = setmetatable({}, { __mode = "k" })
function ItemHandler.hexOn(model, def, knocker, caster)
	model:SetAttribute("SOPHexUntil", os.clock() + (def.duration or 5))
	ItemHandler.hexBy[model] = knocker
	model:SetAttribute("LastItemHit", os.clock())
	fxEvent:FireAllClients("hexed", model, def.duration or 5, caster)
	stats.hits += 1
end

-- Hypno Pop: everyone looking at you copies your steps for 3 s
function ItemHandler.hypnoSpin(char, root, def, knocker)
	local list = {}
	fxEvent:FireAllClients("hypno", char, root.Position)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 25)) do
		local to = root.Position - t.root.Position
		local fl = Vector3.new(to.X, 0, to.Z)
		local lk = t.root.CFrame.LookVector
		lk = Vector3.new(lk.X, 0, lk.Z)
		if fl.Magnitude > 0.5 and lk.Magnitude > 0.1 and lk.Unit:Dot(fl.Unit) >= (def.lookDot or 0.5) then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local o = t.root:FindFirstChild("SOPHypno") if o then o:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPHypno"
				bv.MaxForce = Vector3.new(2.5e4, 0, 2.5e4)
				bv.P = 3000
				bv.Velocity = Vector3.zero
				bv.Parent = t.root
				Debris:AddItem(bv, def.duration or 3)
				if knocker then KnockTag:tag(t.model, knocker) end
				t.model:SetAttribute("LastItemHit", os.clock())
				t.model:SetAttribute("SOPHypnoUntil", os.clock() + (def.duration or 3))
				CombatUtil.setMod(t.hum, "item_hypno", { noJump = true }, def.duration or 3)
				table.insert(list, { t = t, bv = bv })
				fxEvent:FireAllClients("hypnotized", t.model, def.duration or 3)
				stats.hits += 1
			end
		end
	end
	if #list == 0 then return 0 end
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.duration or 3) and root.Parent and ItemHandler.roundGen == gen do
			local v = root.AssemblyLinearVelocity
			local fv = Vector3.new(v.X, 0, v.Z)
			for _, h in ipairs(list) do if h.bv.Parent then h.bv.Velocity = fv end end
			task.wait(0.05)
		end
		for _, h in ipairs(list) do
			if h.bv.Parent then h.bv:Destroy() end
			if h.t.model.Parent then h.t.model:SetAttribute("SOPHypnoUntil", nil) end
		end
	end)
	return #list
end

-- Piggy Bank: saved-up power, +18% per second since your last swing (x2.5 max)
ItemHandler.piggyLast = setmetatable({}, { __mode = "k" })
function ItemHandler.piggyMul(char, def)
	local sv = def.saveup or {}
	local last = ItemHandler.piggyLast[char] or (os.clock() - 3)
	return math.clamp(1 + (os.clock() - last) * (sv.per or 0.18), 1, sv.max or 2.5)
end

-- Chess Knight: hop in an L (2 forward, 1 to the side toward the nearest enemy), land with a stomp
function ItemHandler.knightHop(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local side = 1
	local foe = CombatUtil.nearest(root.Position, char, 40)
	if foe then
		local to = foe.root.Position - root.Position
		side = (to:Dot(right) >= 0) and 1 or -1
	end
	local start = root.Position
	local goal = start + fwd * (def.fwd or 9) + right * side * (def.side or 4.5)
	local T = def.hopTime or 0.55
	for _, n in ipairs({ "SOPItemKnock", "SOPKnight" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPKnight"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 6000
	bv.Velocity = Vector3.zero
	bv.Parent = root
	Debris:AddItem(bv, T + 0.1)
	fxEvent:FireAllClients("knightHop", char, start, goal, T)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local H = def.hopHeight or 5
		while bv.Parent and os.clock() - t0 < T and ItemHandler.roundGen == gen do
			local k = (os.clock() - t0) / T
			local horiz = (goal - start) / T
			local vy = H * math.pi * math.cos(math.pi * k) / T
			bv.Velocity = Vector3.new(horiz.X, vy, horiz.Z)
			task.wait(0.03)
		end
		local landed = bv.Parent ~= nil
		if bv.Parent then bv:Destroy() end
		if not landed or ItemHandler.roundGen ~= gen or not root.Parent then return end
		fxEvent:FireAllClients("knightLand", char, root.Position)
		for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.stompRadius or 4.5) + 1)) do
			local d = t.root.Position - root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude <= (def.stompRadius or 4.5) and math.abs(d.Y) < 5 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, fl.Magnitude > 0.3 and fl or fwd, def.stompKnock or 46, def.stompLift or 0.5, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.stompKnock or 46)
					stats.hits += 1
				end
			end
		end
	end)
	return 1
end
-- ===== v148 batch R2 helpers =====
-- Top Hat: hide in the hat (untouchable, see push()), then pop out with a burst
function ItemHandler.hatHide(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 2.5
	char:SetAttribute("SOPHatUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_hat", { freeze = true, noJump = true }, dur)
	for _, n in ipairs({ "SOPItemKnock" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	fxEvent:FireAllClients("hatIn", char, root.Position, dur)
	local gen = ItemHandler.roundGen
	task.delay(dur, function()
		if not char.Parent then return end
		char:SetAttribute("SOPHatUntil", nil)
		if ItemHandler.roundGen ~= gen or not root.Parent or hum.Health <= 0 then fxEvent:FireAllClients("hatOut", char, root.Position) return end
		fxEvent:FireAllClients("hatOut", char, root.Position, true)
		for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.popRadius or 7) + 1)) do
			local d = t.root.Position - root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude <= (def.popRadius or 7) and math.abs(d.Y) < 6 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, fl.Magnitude > 0.3 and fl or Vector3.new(1, 0, 0), def.popKnock or 42, def.popLift or 0.5, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.popKnock or 42)
					stats.hits += 1
				end
			end
		end
	end)
	return 1
end

-- Traffic Cones: crossing the tape trips you (you tumble along the way you were going)
function ItemHandler.tapeStep(e, now)
	local p = e.def.place
	local A = e.model:GetAttribute("SOPTapeA")
	local B = e.model:GetAttribute("SOPTapeB")
	if typeof(A) ~= "Vector3" or typeof(B) ~= "Vector3" then return end
	e.cd = e.cd or {}
	local ab = Vector3.new(B.X - A.X, 0, B.Z - A.Z)
	local L = ab.Magnitude
	if L < 0.1 then return end
	local u = ab / L
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local rp = t.root.Position
		local ap = Vector3.new(rp.X - A.X, 0, rp.Z - A.Z)
		local along = ap:Dot(u)
		local perp = (ap - u * along).Magnitude
		local dy = rp.Y - A.Y
		if along > -0.5 and along < L + 0.5 and perp < 1.0 and dy > -1 and dy < 5.5 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + (p.rearm or 2)
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", rp, t.model)
			else
				local v = t.root.AssemblyLinearVelocity
				local dir = Vector3.new(v.X, 0, v.Z)
				if dir.Magnitude < 2 then
					local n = Vector3.new(-u.Z, 0, u.X)
					dir = (ap - u * along).Magnitude > 0.05 and -(ap - u * along).Unit or n -- through the tape
				end
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				if ItemHandler.doughRoll then ItemHandler.doughRoll(t, dir.Unit, { time = p.tripTime or 0.9, speed = p.tripSpeed or 22 }) end
				fxEvent:FireAllClients("tripped", t.model, rp, e.model)
				stats.hits += 1
			end
		end
	end
end

-- Lava Lamp: lobs a lava blob at (or near) an enemy; it splats after its flight
function ItemHandler.lavaBlob(e)
	local p = e.def.place
	local R = p.radius or 14
	local spot
	local foes = CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), R)
	if #foes > 0 and math.random() < 0.7 then
		local f = foes[math.random(1, #foes)]
		local v = f.root.AssemblyLinearVelocity
		spot = f.root.Position + Vector3.new(v.X, 0, v.Z) * 0.35 + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2
	else
		local a = math.random() * math.pi * 2
		local r = math.sqrt(math.random()) * R
		spot = e.pos + Vector3.new(math.cos(a) * r, 2, math.sin(a) * r)
	end
	local g = groundUnderAny(e.owner, spot + Vector3.new(0, 4, 0), 14)
	local land = g and g.Position or Vector3.new(spot.X, e.pos.Y, spot.Z)
	local T = p.flight or 0.65
	fxEvent:FireAllClients("lavaBlob", e.pos + Vector3.new(0, 2, 0), land, T)
	local gen = ItemHandler.roundGen
	task.delay(T, function()
		if ItemHandler.roundGen ~= gen then return end
		blast(e.def.id, p, land + Vector3.new(0, 1, 0), CombatUtil.selfEx(e), e.knocker, e.ownerId, nil)
		fxEvent:FireAllClients("lavaSplat", land)
	end)
end

-- Bowling Pin: STRIKE. The bumper topples onto everyone next to them, who topple too
function ItemHandler.pinStrike(e, first)
	local p = e.def.place
	local gen = ItemHandler.roundGen
	local done = { [first.model] = true }
	local d0 = first.root.Position - e.pos
	d0 = Vector3.new(d0.X, 0, d0.Z)
	fxEvent:FireAllClients("pinStrike", e.model, e.pos)
	task.spawn(function()
		local wave = { { t = first, dir = d0.Magnitude > 0.2 and d0.Unit or Vector3.new(1, 0, 0) } }
		local count = 0
		while #wave > 0 and count < (p.maxChain or 6) and ItemHandler.roundGen == gen do
			local nextWave = {}
			for _, w in ipairs(wave) do
				local t = w.t
				if t.root.Parent and t.hum.Health > 0 and not CombatUtil.isProtected(t.model) then
					count += 1
					if e.knocker then KnockTag:tag(t.model, e.knocker) end
					if ItemHandler.doughRoll then ItemHandler.doughRoll(t, w.dir, { time = p.rollTime or 0.9, speed = p.rollSpeed or 18 }) end
					fxEvent:FireAllClients("toppled", t.model, t.root.Position, count)
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, 30)
					stats.hits += 1
					for _, o in ipairs(CombatUtil.inRadius(t.root.Position, CombatUtil.selfEx(e), p.chain or 4.5)) do
						if not done[o.model] and count + #nextWave < (p.maxChain or 6) then
							done[o.model] = true
							local dd = o.root.Position - t.root.Position
							dd = Vector3.new(dd.X, 0, dd.Z)
							table.insert(nextWave, { t = o, dir = dd.Magnitude > 0.2 and dd.Unit or w.dir })
						end
					end
				end
			end
			wave = nextWave
			if #wave > 0 then task.wait(0.2) end
		end
	end)
end

-- Vacuum: 2 s of suction: enemy traps/gadgets and shots in front are hoovered up, then spat out as one junk blast
function ItemHandler.vacuumOn(char, root, def, look, knocker, ownerId)
	local gen = ItemHandler.roundGen
	local dur = def.duration or 2.2
	local cosA = math.cos(math.rad(def.coneDeg or 40))
	local junk = 0
	fxEvent:FireAllClients("vacuum", char, dur, def.range or 20)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local h = char:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then return end
			local lk = root.CFrame.LookVector
			local dir = Vector3.new(lk.X, 0, lk.Z)
			dir = dir.Magnitude > 0.1 and dir.Unit or look
			-- placed enemy gadgets
			for i = #placed, 1, -1 do
				local e = placed[i]
				if e and not e.dead and e.owner ~= char and e.pos then
					local to = e.pos - root.Position
					local fl = Vector3.new(to.X, 0, to.Z)
					if fl.Magnitude <= (def.range or 20) and math.abs(to.Y) < 12 and (fl.Magnitude < 1.5 or fl.Unit:Dot(dir) >= cosA) then
						fxEvent:FireAllClients("sucked", e.pos, char)
						removePlaced(e)
						table.remove(placed, i)
						junk += 1
					end
				end
			end
			-- shots flying at you
			local act = ItemHandler._active
			if act then
				local gone = {}
				for id, pr in pairs(act) do
					if pr.shooter ~= char and pr.prev then
						local to = pr.prev - root.Position
						local fl = Vector3.new(to.X, 0, to.Z)
						if to.Magnitude <= (def.range or 20) * 0.75 and (fl.Magnitude < 1.5 or fl.Unit:Dot(dir) >= cosA) then table.insert(gone, { id = id, pr = pr }) end
					end
				end
				for _, g in ipairs(gone) do
					act[g.id] = nil
					fxEvent:FireAllClients("projEnd", g.id, g.pr.prev, Vector3.new(0, 1, 0), "reflect", char)
					fxEvent:FireAllClients("sucked", g.pr.prev, char)
					junk += 1
				end
			end
			task.wait(def.tick or 0.15)
		end
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		-- spit the junk out
		local lk = root.CFrame.LookVector
		local dir = Vector3.new(lk.X, 0, lk.Z)
		dir = dir.Magnitude > 0.1 and dir.Unit or look
		local kn = math.min((def.blastBase or 20) + junk * (def.blastPer or 8), def.blastMax or 64)
		fxEvent:FireAllClients("vacSpit", char, root.Position, dir, junk)
		for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.blastRange or 13) + 1)) do
			local to = t.root.Position - root.Position
			local fl = Vector3.new(to.X, 0, to.Z)
			if fl.Magnitude <= (def.blastRange or 13) and math.abs(to.Y) < 6 and (fl.Magnitude < 1 or fl.Unit:Dot(dir) >= 0.6) then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, fl.Magnitude > 0.3 and fl or dir, kn, 0.4, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn)
					stats.hits += 1
				end
			end
		end
	end)
	return 1
end
-- v154: ground under a point, looking through people (a raycast that hits someone's head is not the floor)
function ItemHandler.groundClear(pos, depth)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local list = { projFolder, placedFolder }
	for _, t in ipairs(CombatUtil.getTargets(nil)) do table.insert(list, t.model) end
	rp.FilterDescendantsInstances = list
	return Workspace:Raycast(pos, Vector3.new(0, -depth, 0), rp)
end
-- ===== v149 batch S1 helpers (lead #12) =====
-- Toy Robot: marches straight ahead (following the ground, and right off the edge), bulldozing whoever is in front
function ItemHandler.robotStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.5) then return end
	local dir = e.dir
	e.rpos = e.rpos or e.pos
	local nxt = e.rpos + dir * (p.speed or 7) * dt
	if not e.falling then
		local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
		if g then
			nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z)
		else
			e.falling = true
			e.fallT = now
			e.vy = 0
		end
	end
	if e.falling then
		e.vy = (e.vy or 0) - 70 * dt
		nxt = nxt + Vector3.new(0, e.vy * dt, 0)
	end
	e.rpos = nxt
	e.pos = nxt
	local wob = math.sin(now * 14) * math.rad(8)
	e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir) * CFrame.Angles(0, wob, 0))
	if e.falling then return end
	e.held = e.held or {}
	e.cd = e.cd or {}
	local right = Vector3.new(-dir.Z, 0, dir.X)
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - nxt
		local along = d.X * dir.X + d.Z * dir.Z
		local lat = math.abs(d:Dot(right))
		local inFront = along > -0.4 and along < (p.reach or 2.8) and lat < (p.width or 1.9) and d.Y > -1 and d.Y < 6
		if inFront and now >= (e.cd[t.model] or 0) and not CombatUtil.isProtected(t.model) then
			if not e.held[t.model] then
				e.held[t.model] = now
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				fxEvent:FireAllClients("bulldozed", t.model, t.root.Position, e.model)
				stats.hits += 1
			end
			if now - e.held[t.model] > 1.6 then -- caught for 1.6 s: let go for a second (get out of the way!)
				e.held[t.model] = nil
				e.cd[t.model] = now + 1.0
			else
				local old = t.root:FindFirstChild("SOPRobot")
				if old then old:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPRobot"
				bv.MaxForce = Vector3.new(2.5e4, 0, 2.5e4)
				bv.P = 3000
				bv.Velocity = dir * (p.push or 9.5)
				bv.Parent = t.root
				Debris:AddItem(bv, 0.15)
			end
		elseif e.held[t.model] and not inFront then
			e.held[t.model] = nil
		end
	end
end

-- Shovel: burrow underground to the nearest enemy, then erupt under their feet
function ItemHandler.burrow(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local start = root.Position
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local foe = CombatUtil.nearest(start, char, def.sight or 45)
	local T = def.digTime or 1.0
	local goal0 = foe and foe.root.Position or (start + fwd * (def.fallback or 12))
	char:SetAttribute("SOPBurrowUntil", os.clock() + T + 0.2)
	CombatUtil.setMod(hum, "item_burrow", { freeze = true, noJump = true }, T)
	for _, n in ipairs({ "SOPItemKnock" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	fxEvent:FireAllClients("burrowIn", char, start, goal0, T)
	local gen = ItemHandler.roundGen
	task.delay(T, function()
		if not char.Parent or not root.Parent then return end
		if ItemHandler.roundGen ~= gen or hum.Health <= 0 then char:SetAttribute("SOPBurrowUntil", nil) fxEvent:FireAllClients("burrowOut", char, root.Position) return end
		local tp = (foe and foe.root.Parent and foe.hum.Health > 0) and foe.root.Position or goal0
		local g = ItemHandler.groundClear(tp + Vector3.new(0, 4, 0), 16)
		local out
		if g then
			out = g.Position
		else
			local g0 = groundUnderAny(char, start + Vector3.new(0, 1, 0), 10)
			out = g0 and g0.Position or (start - Vector3.new(0, 3, 0))
		end
		local face = Vector3.new(tp.X - start.X, 0, tp.Z - start.Z)
		face = face.Magnitude > 0.5 and face.Unit or fwd
		root.CFrame = CFrame.lookAt(out + Vector3.new(0, 3, 0), out + Vector3.new(0, 3, 0) + face)
		char:SetAttribute("SOPBurrowUntil", nil)
		fxEvent:FireAllClients("burrowOut", char, out, true)
		for _, t in ipairs(CombatUtil.inRadius(out + Vector3.new(0, 3, 0), char, (def.splashRadius or 5) + 1)) do
			local d = t.root.Position - out
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude <= (def.splashRadius or 5) and d.Y > -2 and d.Y < 8 then
				local main = foe and t.model == foe.model
				local pw = main and (def.eruptKnock or 30) or (def.splashKnock or 26)
				local lf = main and (def.eruptLift or 2.0) or (def.splashLift or 0.9)
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, fl.Magnitude > 0.3 and fl or face, pw, lf, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, pw)
					stats.hits += 1
				end
			end
		end
	end)
	return 1
end

-- Saxophone: a contagious earworm; when it wears off, BWAMP (harder the more people caught it)
function ItemHandler.earworm(first, def, knocker, ownerChar, ownerId)
	local gen = ItemHandler.roundGen
	local dur = def.duration or 4
	local had, infected = {}, {}
	local count = 0
	local function infect(t)
		if had[t.model] or count >= (def.maxInfected or 6) or CombatUtil.isProtected(t.model) then return end
		had[t.model] = true
		count += 1
		infected[t.model] = { t = t, untilT = os.clock() + dur }
		t.model:SetAttribute("SOPEarwormUntil", os.clock() + dur)
		CombatUtil.setMod(t.hum, "item_earworm", { mult = def.slow or 0.75 }, dur)
		if knocker then KnockTag:tag(t.model, knocker) end
		fxEvent:FireAllClients("earworm", t.model, dur, count)
		stats.hits += 1
	end
	infect(first)
	task.spawn(function()
		while next(infected) ~= nil and ItemHandler.roundGen == gen do
			task.wait(def.every or 0.6)
			local now = os.clock()
			local list = {}
			for m, inf in pairs(infected) do table.insert(list, inf) end
			for _, inf in ipairs(list) do
				local t = inf.t
				if not t.root.Parent or t.hum.Health <= 0 then
					infected[t.model] = nil
				elseif now >= inf.untilT then
					infected[t.model] = nil
					t.model:SetAttribute("SOPEarwormUntil", nil)
					local pw = math.min(def.knockMax or 54, (def.knockBase or 24) + (def.knockPer or 6) * (count - 1))
					local oc = ownerChar and ownerChar:FindFirstChild("HumanoidRootPart")
					local d = oc and (t.root.Position - oc.Position) or Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
					d = Vector3.new(d.X, 0, d.Z)
					if d.Magnitude < 0.3 then d = Vector3.new(1, 0, 0) end
					fxEvent:FireAllClients("earwormDrop", t.model, t.root.Position, count)
					if not CombatUtil.isProtected(t.model) and push(t.root, d, pw, def.lift or 0.45, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, pw)
					end
				else
					for _, o in ipairs(CombatUtil.inRadius(t.root.Position, ownerChar, def.spread or 8)) do
						if not had[o.model] then
							infect(o)
							fxEvent:FireAllClients("earwormJump", t.model, o.model)
						end
					end
				end
			end
		end
	end)
end

-- Glow Stick: a neon light trail behind you; anyone who touches it is zapped
function ItemHandler.glowOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 6
	local life = def.trailLife or 2.6
	char:SetAttribute("SOPGlowUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_glow", { mult = def.speedMult or 1.15 }, dur)
	fxEvent:FireAllClients("glowOn", char, dur, life)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local pts, cd = {}, {}
		local t0 = os.clock()
		while ItemHandler.roundGen == gen do
			local now = os.clock()
			local alive = now - t0 < dur and root.Parent ~= nil and hum.Health > 0
			if alive then table.insert(pts, { p = root.Position - Vector3.new(0, 2.6, 0), t = now }) end
			while #pts > 0 and now - pts[1].t > life do table.remove(pts, 1) end
			if not alive and #pts == 0 then break end
			for _, f in ipairs(CombatUtil.getTargets(char)) do
				if now >= (cd[f.model] or 0) then
					local fp = f.root.Position
					for k = 1, #pts - 1 do
						local a, b = pts[k].p, pts[k + 1].p
						local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
						local L = ab.Magnitude
						if L < 7 then
							local ap = Vector3.new(fp.X - a.X, 0, fp.Z - a.Z)
							local u = L > 0.05 and ab / L or Vector3.new(1, 0, 0)
							local s = math.clamp(ap:Dot(u), 0, L)
							local off = ap - u * s
							local dy = fp.Y - (a.Y + (b.Y - a.Y) * (L > 0.05 and s / L or 0))
							if off.Magnitude <= (def.touch or 1.4) and dy > -1 and dy < 6 then
								cd[f.model] = now + (def.rearm or 0.8)
								local dir = off.Magnitude > 0.2 and off or Vector3.new(-u.Z, 0, u.X)
								fxEvent:FireAllClients("glowZap", fp, f.model)
								if CombatUtil.isProtected(f.model) then
									fxEvent:FireAllClients("block", fp, f.model)
								elseif push(f.root, dir, def.zapKnock or 34, def.zapLift or 0.4, knocker) then
									fxEvent:FireAllClients("hit", def.id, fp, f.model, ownerId, def.zapKnock or 34)
								end
								break
							end
						end
					end
				end
			end
			task.wait(def.every or 0.12)
		end
		if char.Parent then char:SetAttribute("SOPGlowUntil", nil) end
	end)
	return 1
end

-- Hot Dog: the mustard stripe is a conveyor belt for enemies
function ItemHandler.beltStep(e, now)
	local p = e.def.place
	local dir = e.dir
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local half = (p.seg or 3) / 2 + 0.2
	local hw = (p.width or 3.2) / 2 + 0.3
	e.cd = e.cd or {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local rp = t.root.Position
		for _, c in ipairs(e.spots or {}) do
			local d = rp - c
			if math.abs(d.X * dir.X + d.Z * dir.Z) <= half and math.abs(d:Dot(right)) <= hw and d.Y > 0 and d.Y < 5.5 then
				if not CombatUtil.isProtected(t.model) then
					local old = t.root:FindFirstChild("SOPBelt")
					if old then old:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPBelt"
					bv.MaxForce = Vector3.new(1.6e4, 0, 1.6e4)
					bv.P = 2500
					bv.Velocity = dir * (p.speed or 21)
					bv.Parent = t.root
					Debris:AddItem(bv, 0.15)
					if now >= (e.cd[t.model] or 0) then
						e.cd[t.model] = now + 2
						if e.knocker then KnockTag:tag(t.model, e.knocker) end
						fxEvent:FireAllClients("belted", t.model, rp)
						stats.hits += 1
					end
				end
				break
			end
		end
	end
end
-- ===== v150 batch S2 helpers (lead #12) =====
-- Teddy Bear: the owner's next knock lands on the teddy instead; the owner pops up where it sat
function ItemHandler.teddySwap(model, flat, power, knocker)
	local e = ItemHandler.teddyOf and ItemHandler.teddyOf[model]
	if not e then return false end
	if e.dead or not e.model.Parent then ItemHandler.teddyOf[model] = nil return false end
	local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
	if kc == model then return false end -- your own recoil doesn't use it up
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	ItemHandler.teddyOf[model] = nil
	e.dead = true
	local from = root.Position
	local lk = root.CFrame.LookVector
	for _, n in ipairs({ "SOPItemKnock" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	root.CFrame = CFrame.lookAt(e.pos + Vector3.new(0, 3, 0), e.pos + Vector3.new(0, 3, 0) + Vector3.new(lk.X, 0, lk.Z + 1e-3))
	fxEvent:FireAllClients("teddySwap", model, from, e.pos)
	local dir = (flat and flat.Magnitude > 0.1) and flat.Unit or Vector3.new(1, 0, 0)
	local m = e.model
	local cf0 = m:GetPivot()
	local v = dir * math.clamp(math.abs(power or 40), 25, 80) * 0.8
	task.spawn(function()
		local t0 = os.clock()
		while m.Parent and os.clock() - t0 < 0.9 do
			local t = os.clock() - t0
			m:PivotTo(CFrame.new(cf0.Position + v * t + Vector3.new(0, 18 * t - 30 * t * t, 0)) * cf0.Rotation * CFrame.Angles(t * 9, 0, t * 5))
			task.wait(0.03)
		end
		if m.Parent then m:Destroy() end
	end)
	stats.hits += 1
	return true
end

-- Accordion: the bellows clap shut on whoever is at your sides and squeeze them out forward
function ItemHandler.accordionClap(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local n = 0
	fxEvent:FireAllClients("accordionClap", char, root.Position, fwd)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.sideMax or 7.5) + 2)) do
		local d = t.root.Position - root.Position
		local lat = d:Dot(right)
		local along = d.X * fwd.X + d.Z * fwd.Z
		if math.abs(lat) >= (def.sideMin or 0.8) and math.abs(lat) <= (def.sideMax or 7.5) and math.abs(along) <= (def.depth or 3.6) and math.abs(d.Y) < 5 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local dir = fwd - right * (lat > 0 and 1 or -1) * 0.25
				if push(t.root, dir, def.knock or 46, def.lift or 0.5, knocker) then
					n += 1
					fxEvent:FireAllClients("squeezed", t.model, t.root.Position)
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 46)
				end
			end
		end
	end
	return n
end

-- Watering Can: a beanstalk shoots you up onto a leafy platform
function ItemHandler.beanstalk(char, root, def, knocker, ownerId)
	local g = groundUnderAny(char, root.Position, 8)
	local base = g and g.Position or (root.Position - Vector3.new(0, 3, 0))
	local H = def.height or 14
	local sz = def.size or 6
	local lk = root.CFrame.LookVector
	local face = Vector3.new(lk.X, 0, lk.Z)
	face = face.Magnitude > 0.1 and face.Unit or Vector3.new(0, 0, -1)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.flingRadius or 4.5) + 1)) do
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude <= (def.flingRadius or 4.5) and math.abs(d.Y) < 5 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, fl.Magnitude > 0.3 and fl or face, def.flingKnock or 40, def.flingLift or 0.6, knocker) then
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.flingKnock or 40)
			end
		end
	end
	local m = Instance.new("Model")
	m.Name = "SOPBeanstalk"
	local plat = Instance.new("Part")
	plat.Name = "Leaf" plat.Anchored = true plat.CanCollide = true plat.CanQuery = true plat.CanTouch = false
	plat.Material = Enum.Material.Grass plat.Color = Color3.fromRGB(80, 170, 70)
	plat.Size = Vector3.new(sz, 0.8, sz)
	plat.Parent = m
	local stalk = Instance.new("Part")
	stalk.Name = "Stalk" stalk.Anchored = true stalk.CanCollide = false stalk.CanQuery = false stalk.CanTouch = false
	stalk.Shape = Enum.PartType.Cylinder stalk.Material = Enum.Material.SmoothPlastic stalk.Color = Color3.fromRGB(60, 140, 60)
	stalk.Size = Vector3.new(0.2, 1.6, 1.6)
	stalk.Parent = m
	m:SetAttribute("Owner", ownerId)
	m.Parent = Workspace:FindFirstChild("SOPPlaced") or Workspace
	fxEvent:FireAllClients("beanstalk", char, base, H, def.life or 8, m)
	local gen = ItemHandler.roundGen
	local T = def.growTime or 0.6
	local function setH(h)
		plat.CFrame = CFrame.new(base + Vector3.new(0, h, 0)) * CFrame.Angles(0, math.atan2(face.X, face.Z), 0)
		stalk.Size = Vector3.new(math.max(0.2, h), 1.6, 1.6)
		stalk.CFrame = CFrame.new(base + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	end
	setH(0.1)
	char:SetAttribute("SOPStalkUntil", os.clock() + (def.life or 8))
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < T and ItemHandler.roundGen == gen and root.Parent do
			local k = math.min(1, (os.clock() - t0) / T)
			setH(H * k)
			root.CFrame = CFrame.lookAt(base + Vector3.new(0, H * k + 3.4, 0), base + Vector3.new(0, H * k + 3.4, 0) + face)
			task.wait(0.03)
		end
		if ItemHandler.roundGen == gen and root.Parent then
			setH(H)
			root.CFrame = CFrame.lookAt(base + Vector3.new(0, H + 3.4, 0), base + Vector3.new(0, H + 3.4, 0) + face)
		end
		local t1 = os.clock()
		while os.clock() - t1 < (def.life or 8) and ItemHandler.roundGen == gen and m.Parent do task.wait(0.2) end
		if char.Parent then char:SetAttribute("SOPStalkUntil", nil) end
		fxEvent:FireAllClients("beanstalkEnd", base + Vector3.new(0, H, 0))
		if m.Parent then m:Destroy() end
	end)
	return 1
end
-- ===== v151 batch T1 helpers (lead #12) =====
-- Fire Extinguisher: foam shoves whoever is in front; the kick pushes you backward (a backwards rocket)
function ItemHandler.foamOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 2.5
	local gen = ItemHandler.roundGen
	local cosA = math.cos(math.rad(def.coneDeg or 32))
	fxEvent:FireAllClients("foamOn", char, dur)
	task.spawn(function()
		local t0 = os.clock()
		local cd = {}
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then break end
			local lk = root.CFrame.LookVector
			local fwd = Vector3.new(lk.X, 0, lk.Z)
			fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
			if root:FindFirstChild("SOPItemKnock") == nil then
				local old = root:FindFirstChild("SOPFoamJet")
				if old then old:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPFoamJet"
				bv.MaxForce = Vector3.new(2.2e4, 6e3, 2.2e4)
				bv.P = 3000
				bv.Velocity = -fwd * (def.thrust or 26) + Vector3.new(0, def.glide or -3, 0)
				bv.Parent = root
				Debris:AddItem(bv, (def.tick or 0.1) + 0.08)
			end
			local now = os.clock()
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 13)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude > 0.3 and fl.Unit:Dot(fwd) >= cosA and math.abs(d.Y) < 6 and now >= (cd[t.model] or 0) then
					cd[t.model] = now + 0.3
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, fwd, def.push or 16, def.pushLift or 0.15, knocker) then
						fxEvent:FireAllClients("foamed", t.model, t.root.Position)
					end
				end
			end
			task.wait(def.tick or 0.1)
		end
	end)
end

-- Guitar: a shockwave rips along the ground in a straight line ahead
function ItemHandler.powerChord(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local start = root.Position
	local L = def.length or 16
	local spd = def.speed or 40
	fxEvent:FireAllClients("chordSmash", char, start - Vector3.new(0, 2.8, 0), fwd, L, spd)
	local gen = ItemHandler.roundGen
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(start, char, L + 3)) do
		local d = t.root.Position - start
		local along = d.X * fwd.X + d.Z * fwd.Z
		if along > 0.5 and along <= L + 1 and math.abs(d:Dot(right)) <= (def.width or 1.9) and math.abs(d.Y) < 6 then
			table.insert(list, { t = t, along = along })
		end
	end
	for _, x in ipairs(list) do
		task.delay(x.along / spd, function()
			if ItemHandler.roundGen ~= gen or not x.t.root.Parent then return end
			if CombatUtil.isProtected(x.t.model) then
				fxEvent:FireAllClients("block", x.t.root.Position, x.t.model)
			elseif push(x.t.root, fwd, def.knock or 44, def.lift or 0.7, knocker) then
				fxEvent:FireAllClients("hit", def.id, x.t.root.Position, x.t.model, ownerId, def.knock or 44)
				stats.hits += 1
			end
		end)
	end
	return #list
end

-- Wrench: bonk whoever is in front, re-wire every enemy gadget nearby to work for you
local REWIRE_SKIP = { teddy = true, cloud = true }
function ItemHandler.wrenchRewire(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local foe = nil
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.bonkRange or 6.5)) do
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude > 0.2 and fl.Unit:Dot(fwd) > 0.3 and math.abs(d.Y) < 5 then
			if not foe or fl.Magnitude < (foe.root.Position - root.Position).Magnitude then foe = t end
		end
	end
	if foe then
		if CombatUtil.isProtected(foe.model) then
			fxEvent:FireAllClients("block", foe.root.Position, foe.model)
		elseif push(foe.root, fwd, def.bonkKnock or 30, def.bonkLift or 0.4, knocker) then
			fxEvent:FireAllClients("hit", def.id, foe.root.Position, foe.model, ownerId, def.bonkKnock or 30)
			stats.hits += 1
		end
	end
	local n = 0
	for _, e in ipairs(ItemHandler.placed) do
		if not e.dead and e.model and e.model.Parent and e.owner ~= char and not REWIRE_SKIP[e.kind] then
			local pos = e.cpos or e.rpos or e.pos
			if pos and (pos - root.Position).Magnitude <= (def.radius or 14) then
				e.owner = char
				e.knocker = knocker
				e.ownerId = ownerId
				e.ownerFree = nil e.ownerLeft = nil -- v200: the new owner gets the step-out-once grace too
				e.cd = {}
				e.held = nil
				if e.rider then e.rider = nil e.rideDone = true end
				e.model:SetAttribute("Owner", ownerId)
				n += 1
				fxEvent:FireAllClients("rewired", e.model, pos, char)
			end
		end
	end
	fxEvent:FireAllClients("wrenchUse", char, root.Position, n)
	return n
end

-- Skateboard: the rider is carried straight ahead at top speed
function ItemHandler.boardStep(e, now)
	local p = e.def.place
	local t = e.rider
	local dt = math.min(0.2, now - (e.lastT or now))
	e.lastT = now
	if not t.root.Parent or t.hum.Health <= 0 or now - e.rideT > (p.rideTime or 1.8) or t.root:FindFirstChild("SOPItemKnock") then
		e.rideDone = true
		if t.root.Parent and t.hum.Health > 0 and not t.root:FindFirstChild("SOPItemKnock") and ItemHandler.doughRoll then
			ItemHandler.doughRoll(t, e.dir, { time = 0.6, speed = 18 })
		end
		fxEvent:FireAllClients("boardOff", t.model, t.root.Position)
		return
	end
	local old = t.root:FindFirstChild("SOPBoard")
	if old then old:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPBoard"
	bv.MaxForce = Vector3.new(3e4, 0, 3e4)
	bv.P = 3000
	bv.Velocity = e.dir * (p.speed or 34)
	bv.Parent = t.root
	Debris:AddItem(bv, 0.15)
	local rp = t.root.Position
	e.pos = rp - Vector3.new(0, 3, 0)
	e.model:PivotTo(CFrame.lookAt(e.pos, e.pos + e.dir))
end
-- ===== v152 batch T2 helpers (lead #12) =====
-- Fishbowl: goldfish memory: no items for a moment, whatever they held is put away, the hotbar is shuffled
function ItemHandler.forgetOn(model, dur)
	model:SetAttribute("SOPForgetUntil", os.clock() + dur)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then pcall(function() hum:UnequipTools() end) end
	local plr = Players:GetPlayerFromCharacter(model)
	local bp = plr and plr:FindFirstChildOfClass("Backpack")
	local shuffled = 0
	if bp then
		local tools = {}
		for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then table.insert(tools, t) end end
		for k = #tools, 2, -1 do local j = math.random(1, k) tools[k], tools[j] = tools[j], tools[k] end
		for _, t in ipairs(tools) do t.Parent = nil end
		for _, t in ipairs(tools) do t.Parent = bp shuffled += 1 end
	end
	fxEvent:FireAllClients("forgot", model, dur, shuffled)
end

-- Paint Roller: flattened (light: hits x1.7) and slow for a few seconds
function ItemHandler.flattenOn(e, cfg, knocker)
	local dur = cfg.time or 4
	e.model:SetAttribute("SOPFlatUntil", os.clock() + dur)
	e.model:SetAttribute("SOPFlatMult", cfg.mult or 1.7)
	CombatUtil.setMod(e.hum, "item_flat", { mult = cfg.slow or 0.8 }, dur)
	fxEvent:FireAllClients("flattened", e.model, dur)
end

-- Mailbox: return to sender: boxed up and shipped back to where they were a few seconds ago
function ItemHandler.mailBack(t, def, knocker, sender)
	local list = ItemHandler.trail and ItemHandler.trail[t.model]
	local want = os.clock() - (def.back or 4)
	local pick = list and list[1]
	if list then for _, s in ipairs(list) do if s.t <= want then pick = s else break end end end
	if not pick then fxEvent:FireAllClients("block", t.root.Position, t.model) return false end
	local from = t.root.Position
	for _, n in ipairs({ "SOPItemKnock", "SOPPadUp", "SOPPadFwd", "SOPGrapple", "SOPJet", "SOPKnight", "SOPFoamJet", "SOPBoard", "SOPBalloon", "SOPKite", "SOPCarpet" }) do
		local o = t.root:FindFirstChild(n)
		if o then o:Destroy() end
	end
	local p = pick.cf.Position + Vector3.new(0, 0.3, 0)
	local look = Vector3.new(pick.cf.LookVector.X, 0, pick.cf.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	t.root.CFrame = CFrame.lookAt(p, p + look.Unit)
	pcall(function() t.root.AssemblyLinearVelocity = Vector3.zero end)
	t.model:SetAttribute("LastTeleport", os.clock())
	if knocker then KnockTag:tag(t.model, knocker) end
	CombatUtil.setMod(t.hum, "item_mail", { freeze = true, noJump = true }, def.boxTime or 0.8)
	fxEvent:FireAllClients("mailed", t.model, from, p, def.boxTime or 0.8)
	stats.hits += 1
	return true
end
-- ===== v154 batch U1 helpers (lead #12) =====
-- Butterfly Net: steal the power-ups of whoever is in front of you
local STEAL_ATTRS = { { "SOPKnockResistUntil", "SOPKnockResist" }, { "SOPForesightUntil" }, { "SOPHypeUntil", "SOPHype" }, { "SOPSunUntil" }, { "SOPCoffeeUntil" } }
function ItemHandler.netSnatch(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local best, bd = nil, def.range or 8
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.range or 8) + 1)) do
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude <= bd and fl.Magnitude > 0.1 and fl.Unit:Dot(fwd) >= (def.coneDot or 0.35) and math.abs(d.Y) < 5 then best, bd = t, fl.Magnitude end
	end
	fxEvent:FireAllClients("netSwipe", char, root.Position, fwd)
	if not best then return 0 end
	local now = os.clock()
	local got = {}
	local ff = best.model:FindFirstChild(CombatUtil.SHIELD_NAME)
	if ff then
		local left = 4
		ff:Destroy()
		CombatUtil.addShield(char, left)
		table.insert(got, "Shield")
	end
	for _, pair in ipairs(STEAL_ATTRS) do
		local untilT = best.model:GetAttribute(pair[1])
		if untilT and untilT > now then
			char:SetAttribute(pair[1], untilT)
			if pair[2] then char:SetAttribute(pair[2], best.model:GetAttribute(pair[2])) end
			best.model:SetAttribute(pair[1], nil)
			table.insert(got, (pair[1]:gsub("^SOP", ""):gsub("Until$", "")))
		end
	end
	local mods = { "item_energy" }
	for _, mid in ipairs(mods) do
		if CombatUtil.hasMod(best.hum, mid) then
			CombatUtil.clearMod(best.hum, mid)
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then CombatUtil.setMod(hum, mid, { mult = 1.3 }, 5) end
			if mid == "item_energy" then table.insert(got, "Speed") end
		end
	end
	if knocker then KnockTag:tag(best.model, knocker) end
	fxEvent:FireAllClients("netStole", best.model, char, best.root.Position, #got, table.concat(got, ", "))
	if #got > 0 then stats.hits += 1 end
	return #got
end

-- Seashell: a wave rolls out and surfs everyone it reaches along to its end
function ItemHandler.tsunami(char, root, def, look, knocker, ownerId)
	local start = root.Position
	local right = Vector3.new(-look.Z, 0, look.X)
	local L, W, spd = def.length or 20, def.width or 10, def.speed or 22
	local T = L / spd
	local gen = ItemHandler.roundGen
	fxEvent:FireAllClients("tsunami", char, start - Vector3.new(0, 2.8, 0), look, L, W, spd)
	task.spawn(function()
		local t0 = os.clock()
		local caught = {}
		while os.clock() - t0 < T and ItemHandler.roundGen == gen do
			local front = (os.clock() - t0) * spd + 1.5
			for _, t in ipairs(CombatUtil.inRadius(start, char, L + W)) do
				local d = t.root.Position - start
				local along = d.X * look.X + d.Z * look.Z
				if math.abs(d:Dot(right)) <= W / 2 and along > 0 and along <= front + 1 and along >= front - 3.5 and math.abs(d.Y) < 7 and not CombatUtil.isProtected(t.model) then
					if not caught[t.model] then
						caught[t.model] = true
						if knocker then KnockTag:tag(t.model, knocker) end
						fxEvent:FireAllClients("surfed", t.model, t.root.Position)
						stats.hits += 1
					end
					local old = t.root:FindFirstChild("SOPWave")
					if old then old:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPWave"
					bv.MaxForce = Vector3.new(3e4, 1e4, 3e4)
					bv.P = 3000
					bv.Velocity = look * (def.carry or 26) + Vector3.new(0, 3, 0)
					bv.Parent = t.root
					Debris:AddItem(bv, 0.15)
				end
			end
			task.wait(0.06)
		end
	end)
end

-- Tambourine: skims along the ground, bonking whoever is where it lands
function ItemHandler.tambourineSkip(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local gen = ItemHandler.roundGen
	local pts = {}
	local p = root.Position - Vector3.new(0, 2.6, 0)
	for k = 1, def.hops or 4 do
		local q = p + fwd * (def.hopLen or 6)
		local g = ItemHandler.groundClear(q + Vector3.new(0, 2.5, 0), 10)
		q = g and g.Position or Vector3.new(q.X, p.Y, q.Z)
		table.insert(pts, q)
		p = q
	end
	fxEvent:FireAllClients("tambSkip", char, root.Position - Vector3.new(0, 1, 0), pts, def.hopTime or 0.28)
	for k, q in ipairs(pts) do
		task.delay(k * (def.hopTime or 0.28), function()
			if ItemHandler.roundGen ~= gen then return end
			for _, t in ipairs(CombatUtil.inRadius(q + Vector3.new(0, 3, 0), CombatUtil.selfBlast(def, char), (def.radius or 2.8) + 1.5)) do -- v200: a skip lands on you too
				local d = t.root.Position - q
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude <= (def.radius or 2.8) and d.Y > -3 and d.Y < 6 then
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, fwd + (fl.Magnitude > 0.2 and fl.Unit * 0.4 or Vector3.zero), def.knock or 30, def.lift or 0.6, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 30)
						stats.hits += 1
					end
				end
			end
		end)
	end
	return #pts
end
-- ===== v155 batch U2 helpers (lead #13) =====
-- Crab: scuttles sideways along its line (turning back at the end of its beat or at a ledge), pinching
function ItemHandler.crabStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.5) then return end
	e.home = e.home or e.pos
	e.side = e.side or 1
	e.off = e.off or 0
	local right = Vector3.new(-e.dir.Z, 0, e.dir.X)
	local noff = e.off + (p.speed or 6) * dt * e.side
	local nxt = e.home + right * noff
	local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
	if math.abs(noff) > (p.span or 7) or not g then
		e.side = -e.side -- crabs are careful: back the other way
		return
	end
	nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z)
	e.off = noff
	e.pos = nxt
	local wig = math.sin(now * 22) * math.rad(7)
	e.model:PivotTo(CFrame.lookAt(nxt, nxt - e.dir) * CFrame.Angles(0, 0, wig))
	e.cd = e.cd or {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - nxt
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2.1) and d.Y > -1 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + 1.5
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				fxEvent:FireAllClients("pinch", e.model, t.model, t.root.Position)
				if push(t.root, right * e.side, p.knock or 22, p.lift or 0.3, e.knocker) then
					t.model:SetAttribute("SOPCrabUntil", now + (p.crabTime or 4))
					if not Players:GetPlayerFromCharacter(t.model) and t.hum then CombatUtil.setMod(t.hum, "item_crab", { mult = 0.55 }, p.crabTime or 4) end
					fxEvent:FireAllClients("crabbed", t.model, p.crabTime or 4)
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 22)
				end
			end
		end
	end
end
-- Battery: static charge from running; touch someone to discharge it all
function ItemHandler.staticOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 10
	local gen = ItemHandler.roundGen
	local tok = (char:GetAttribute("SOPStaticTok") or 0) + 1
	char:SetAttribute("SOPStaticTok", tok)
	char:SetAttribute("SOPStaticUntil", os.clock() + dur)
	char:SetAttribute("SOPStatic", 0)
	fxEvent:FireAllClients("staticOn", char, dur, def.maxKnock or 72)
	task.spawn(function()
		local t0 = os.clock()
		local last = root.Position
		local studs = 0
		while ItemHandler.roundGen == gen and char:GetAttribute("SOPStaticTok") == tok do
			task.wait(0.1)
			if not root.Parent or hum.Health <= 0 or os.clock() - t0 > dur then break end
			local p = root.Position
			local d = Vector3.new(p.X - last.X, 0, p.Z - last.Z).Magnitude
			last = p
			if d < 8 then studs += d end -- (a teleport is not running)
			local knock = math.min(def.maxKnock or 72, (def.base or 14) + (def.perStud or 0.9) * studs)
			char:SetAttribute("SOPStatic", math.floor(knock))
			if studs >= (def.minStuds or 3) then
				local best, bd = nil, def.touch or 3.6
				for _, t in ipairs(CombatUtil.inRadius(p, char, (def.touch or 3.6) + 0.5)) do
					local dd = (t.root.Position - p).Magnitude
					if dd <= bd then best, bd = t, dd end
				end
				if best then
					char:SetAttribute("SOPStaticTok", tok + 1)
					fxEvent:FireAllClients("staticZap", char, p, best.model, best.root.Position, knock)
					if CombatUtil.isProtected(best.model) then
						fxEvent:FireAllClients("block", best.root.Position, best.model)
					elseif push(best.root, best.root.Position - p, knock, def.lift or 0.45, knocker) then
						fxEvent:FireAllClients("hit", def.id, best.root.Position, best.model, ownerId, knock)
					end
					break
				end
			end
		end
		if char.Parent then char:SetAttribute("SOPStaticUntil", nil) char:SetAttribute("SOPStatic", nil) end
		fxEvent:FireAllClients("staticOff", char)
	end)
	return 1
end
-- Cuckoo Clock: your hits are booked, then all land at once when the bird pops out
ItemHandler.cuckooBooks = setmetatable({}, { __mode = "k" })
function ItemHandler.cuckooBook(kc, model, dir, power, lift, knocker)
	local book = ItemHandler.cuckooBooks[kc]
	if not book then return false end
	local b = book[model]
	if not b then b = { vec = Vector3.zero, power = 0, lift = 0, n = 0, knocker = knocker } book[model] = b end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude > 1e-3 and flat.X == flat.X then b.vec += flat.Unit * math.abs(power) end
	b.power += math.abs(power)
	b.lift += (lift or 0.35)
	b.n += 1
	fxEvent:FireAllClients("cuckooBooked", model, b.n, kc)
	return true
end
function ItemHandler.cuckooOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 6
	local book = {}
	ItemHandler.cuckooBooks[char] = book
	char:SetAttribute("SOPCuckooUntil", os.clock() + dur)
	fxEvent:FireAllClients("cuckooOn", char, dur)
	local gen = ItemHandler.roundGen
	task.delay(dur, function()
		if ItemHandler.cuckooBooks[char] == book then
			ItemHandler.cuckooBooks[char] = nil
			if char.Parent then char:SetAttribute("SOPCuckooUntil", nil) end
		end
		if ItemHandler.roundGen ~= gen then return end
		local r = char:FindFirstChild("HumanoidRootPart")
		fxEvent:FireAllClients("cuckoo", char, r and r.Position or nil)
		for model, b in pairs(book) do
			local tr = model.Parent and model:FindFirstChild("HumanoidRootPart")
			local hm = model:FindFirstChildOfClass("Humanoid")
			if tr and hm and hm.Health > 0 then
				local dir = b.vec.Magnitude > 0.1 and b.vec or (r and (tr.Position - r.Position) or Vector3.new(1, 0, 0))
				local power = math.min(b.power * (def.mult or 1.25), def.maxKnock or 120)
				ItemHandler._cuckooing = true
				local ok, landed = pcall(push, tr, dir, power, math.max(b.lift / math.max(b.n, 1), 0.35), b.knocker or knocker, nil, true)
				ItemHandler._cuckooing = false
				fxEvent:FireAllClients("cuckooHit", model, tr.Position, b.n, power)
				if ok and landed then fxEvent:FireAllClients("hit", def.id, tr.Position, model, ownerId, power) end
			end
		end
	end)
	return 1
end
-- Satellite Dish: a shot fired with the uplink on curves onto the nearest enemy ahead (re-launched, aimed)
function ItemHandler.uplinkHome(id, pr, now)
	local def = pr.def
	if not def.proj or def.proj.path == "boomerang" or def.id == "TeleportPearl" or def.proj.noHome then return false end
	local life = pr.life or def.proj.life or 3
	local t = math.min(now - pr.t0, life)
	if t >= life - 0.1 then return false end
	local pos = pr.prev
	local vel = Ballistics.pathVel(def.proj, pr.origin, pr.v0, t)
	local fwd = Vector3.new(vel.X, 0, vel.Z)
	if fwd.Magnitude < 1 then return false end
	fwd = fwd.Unit
	local e = ItemHandler.uplinkOf and ItemHandler.uplinkOf[pr.shooter]
	local range = e and e.def.place.lockRange or 80
	local best, bs, bdist = nil, math.huge, 0
	for _, tg in ipairs(CombatUtil.getTargets(pr.shooter)) do
		local d = tg.root.Position - pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local dist = fl.Magnitude
		if dist > 3 and dist < range and fl.Unit:Dot(fwd) > 0.2 and not CombatUtil.isProtected(tg.model) then
			local score = dist * (2 - fl.Unit:Dot(fwd))
			if score < bs then best, bs, bdist = tg, score, dist end
		end
	end
	if not best then return false end
	local speed = Ballistics.speedFor(def.proj, pr.charge or 1)
	local tv = best.root.AssemblyLinearVelocity
	local aim = best.root.Position + Vector3.new(tv.X, 0, tv.Z) * math.clamp(bdist / math.max(speed, 1), 0, 0.6)
	local dir = Ballistics.solve(pos, aim, speed, def.proj.gravity or 0, false) or (aim - pos).Unit
	local act = ItemHandler._active
	act[id] = nil
	local np = ItemHandler._launch(def, pr.shooter, pr.knocker, pr.ownerId, pos, dir, pr.charge or 1, 0)
	if not np then act[id] = pr return false end
	np.homed = true
	fxEvent:FireAllClients("projEnd", id, pos, Vector3.new(0, 1, 0), "uplink")
	fxEvent:FireAllClients("uplinkLock", e and e.model or nil, pos, best.model)
	return true
end

-- ===== v156 batch V1 helpers (lead #13) =====
-- Penguin: waddles beside its owner; belly-slides into any enemy who comes close to them
function ItemHandler.penguinStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	local orr = e.owner:FindFirstChild("HumanoidRootPart")
	if not orr then return end
	e.ppos = e.ppos or e.pos
	if now - e.t0 < (p.armTime or 0.4) then return end
	local function settle(pos)
		local g = ItemHandler.groundClear(pos + Vector3.new(0, 3, 0), 8)
		return g and Vector3.new(pos.X, g.Position.Y, pos.Z) or Vector3.new(pos.X, orr.Position.Y - 3, pos.Z)
	end
	if e.slideT then -- mid belly-slide
		local tr = e.slideTo and e.slideTo.root
		local el = now - e.slideT
		if not tr or not tr.Parent or el > 0.7 then e.slideT = nil
		else
			local d = tr.Position - e.ppos
			local fl = Vector3.new(d.X, 0, d.Z)
			local dir = fl.Magnitude > 0.1 and fl.Unit or e.slideDir
			e.slideDir = dir
			local nxt = settle(e.ppos + dir * math.min((p.slide or 40) * dt, fl.Magnitude))
			e.ppos = nxt e.pos = nxt
			e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir) * CFrame.new(0, 0.6, 0) * CFrame.Angles(-math.rad(80), 0, 0))
			if fl.Magnitude <= 2.4 then
				e.slideT = nil
				e.slamsDone = (e.slamsDone or 0) + 1
				local t = e.slideTo
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", tr.Position, t.model)
				else
					fxEvent:FireAllClients("penguinSlam", e.model, t.model, tr.Position)
					if push(tr, dir, p.knock or 36, p.lift or 0.35, e.knocker) then
						fxEvent:FireAllClients("hit", e.def.id, tr.Position, t.model, e.ownerId, p.knock or 36)
					end
				end
				e.cool = e.cool or {}
				e.cool[t.model] = now + 1.2
			end
			return
		end
	end
	-- waddle to a spot beside the owner
	local lk = orr.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local goal = orr.Position + right * 2.6 - fwd * 0.8
	local d = Vector3.new(goal.X - e.ppos.X, 0, goal.Z - e.ppos.Z)
	local nxt = e.ppos
	if d.Magnitude > 0.3 then nxt = e.ppos + d.Unit * math.min(d.Magnitude, math.max(18, d.Magnitude * 4) * dt) end
	if d.Magnitude > 30 then nxt = goal end -- (left far behind: catch up)
	nxt = settle(nxt)
	e.ppos = nxt e.pos = nxt
	local face = d.Magnitude > 0.5 and d.Unit or fwd
	e.model:PivotTo(CFrame.lookAt(nxt, nxt + face) * CFrame.Angles(0, math.sin(now * 12) * math.rad(12), 0))
	-- anyone close to the owner? slide!
	e.cool = e.cool or {}
	local best, bd = nil, p.guard or 7
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local dd = (t.root.Position - orr.Position).Magnitude
		local dp = (t.root.Position - nxt).Magnitude
		if dd < bd and dp < (p.reach or 16) and now >= (e.cool[t.model] or 0) then best, bd = t, dd end
	end
	if best then
		e.slideT = now
		e.slideTo = best
		local dd = best.root.Position - nxt
		e.slideDir = Vector3.new(dd.X, 0, dd.Z).Magnitude > 0.1 and Vector3.new(dd.X, 0, dd.Z).Unit or fwd
		fxEvent:FireAllClients("penguinSlide", e.model, best.model)
	end
end
-- Pinwheel: an arm of wind sweeps round the pinwheel; whoever it sweeps is shoved along (jump over it)
function ItemHandler.windmillStep(e, now)
	local p = e.def.place
	local t = now - e.t0 - (p.armTime or 0.5)
	if t < 0 then e.lastA = nil return end
	local w = 2 * math.pi / (p.period or 2.2)
	local a1 = t * w
	local a0 = e.lastA or a1
	e.lastA = a1
	if a1 - a0 <= 0 then return end
	e.cd = e.cd or {}
	local c = e.pos
	for _, tg in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = tg.root.Position - c
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude <= (p.radius or 12) and fl.Magnitude > 0.8 and d.Y > -1 and d.Y < 8 and now >= (e.cd[tg.model] or 0) then
			local ang = math.atan2(fl.Z, fl.X) % (2 * math.pi)
			local s0 = a0 % (2 * math.pi)
			local sw = a1 - a0
			local rel = (ang - s0) % (2 * math.pi)
			if rel <= sw + 0.08 then
				e.cd[tg.model] = now + 0.8
				local tang = Vector3.new(-math.sin(ang), 0, math.cos(ang)) -- the way the arm is turning
				if d.Y > (p.jumpClear or 2.6) + 0.5 + 2.6 then
					fxEvent:FireAllClients("waveDodge", tg.model)
				elseif CombatUtil.isProtected(tg.model) then
					fxEvent:FireAllClients("block", tg.root.Position, tg.model)
				elseif push(tg.root, tang + fl.Unit * 0.25, p.knock or 32, p.lift or 0.35, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, tg.root.Position, tg.model, e.ownerId, p.knock or 32)
				end
			end
		end
	end
end
-- Candle: lights out for everyone but you (the darkness itself is drawn on each screen); bots lose their aim
function ItemHandler.lightsOut(char, root, def)
	char:SetAttribute("SOPCandleUntil", os.clock() + (def.duration or 6))
	fxEvent:FireAllClients("lightsOut", char, def.duration or 6)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 80)) do
		if not Players:GetPlayerFromCharacter(t.model) then t.model:SetAttribute("SOPInkUntil", os.clock() + (def.inkTime or 2.5)) end
	end
	return 1
end
-- Firefly Jar: a glowing bridge of fireflies straight ahead at foot level
function ItemHandler.fireflyBridge(char, root, def)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local g = ItemHandler.groundClear(root.Position, 8)
	local y = g and g.Position.Y or (root.Position.Y - (hum and hum.HipHeight or 2) - 1)
	local m = Instance.new("Model")
	m.Name = "SOPFireflyBridge"
	local n = def.tiles or 10
	local seg = (def.length or 40) / n
	for k = 1, n do
		local c = Vector3.new(root.Position.X, y - 0.2, root.Position.Z) + fwd * (seg * (k - 0.5) + 0.5)
		local tile = Instance.new("Part")
		tile.Name = "Firefly" .. k
		tile.Anchored = true tile.CanCollide = true tile.CanQuery = true tile.CanTouch = false tile.CastShadow = false
		tile.Material = Enum.Material.Neon tile.Color = Color3.fromRGB(240, 235, 110) tile.Transparency = 0.35
		tile.Size = Vector3.new(def.width or 4.5, 0.4, seg + 0.1)
		tile.CFrame = CFrame.lookAt(c, c + fwd)
		tile.Parent = m
	end
	m.Parent = placedFolder
	Debris:AddItem(m, def.life or 8)
	local gen = ItemHandler.roundGen
	task.delay((def.life or 8) - 0.05, function() if m.Parent and ItemHandler.roundGen ~= gen then m:Destroy() end end)
	fxEvent:FireAllClients("fireflyBridge", char, m, def.life or 8)
	return 1
end

-- ===== v157 batch V2 helpers (lead #13) =====
-- Hot Air Balloon: hover up high for 7 s; a sandbag drops on any enemy below you (3 bags); a hit pops it
function ItemHandler.hotAirOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local old = root:FindFirstChild("SOPHotAir") if old then old:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPHotAir"
	bv.MaxForce = Vector3.new(0, 4e4, 0)
	bv.P = 3000
	bv.Velocity = Vector3.new(0, 8, 0)
	bv.Parent = root
	local dur = def.duration or 7
	local top = root.Position.Y + (def.height or 14)
	char:SetAttribute("SOPHotAirUntil", os.clock() + dur)
	fxEvent:FireAllClients("hotAirOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local bags, nextBag = def.bags or 3, 0
		while bv.Parent and ItemHandler.roundGen == gen and os.clock() - t0 < dur and root.Parent and hum.Health > 0 do
			local y = root.Position.Y
			bv.Velocity = Vector3.new(0, math.clamp((top - y) * 2.5, -6, 10), 0)
			local now = os.clock()
			if bags > 0 and now >= nextBag then
				local best, bd = nil, def.dropR or 6
				for _, t in ipairs(CombatUtil.getTargets(char)) do
					local d = t.root.Position - root.Position
					local fl = Vector3.new(d.X, 0, d.Z).Magnitude
					if fl <= bd and d.Y < -4 then best, bd = t, fl end
				end
				if best then
					bags -= 1
					nextBag = now + 0.8
					local from = root.Position - Vector3.new(0, 2, 0)
					fxEvent:FireAllClients("sandbag", char, from, best.model, bags)
					local tgt = best
					task.delay(0.35, function()
						if not tgt.root.Parent then return end
						local d = tgt.root.Position - from
						local dir = Vector3.new(d.X, 0, d.Z)
						if dir.Magnitude < 0.3 then dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) end
						if CombatUtil.isProtected(tgt.model) then
							fxEvent:FireAllClients("block", tgt.root.Position, tgt.model)
						elseif push(tgt.root, dir, def.knock or 34, def.lift or 0.15, knocker) then
							fxEvent:FireAllClients("hit", def.id, tgt.root.Position, tgt.model, ownerId, def.knock or 34)
						end
					end)
				end
			end
			task.wait(0.1)
		end
		local popped = not bv.Parent
		if bv.Parent then bv:Destroy() end
		if char.Parent then char:SetAttribute("SOPHotAirUntil", nil) end
		fxEvent:FireAllClients("hotAirOff", char, popped)
	end)
	return 1
end
-- Gumball Machine: one random flavour at the nearest enemy
local GUM_FLAVOURS = { "red", "blue", "green", "yellow", "pink" }
function ItemHandler.gumballShot(e, now)
	local p = e.def.place
	local from = e.pos + Vector3.new(0, 2.2, 0)
	local best, bd = nil, p.range or 30
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local dd = (t.root.Position - from).Magnitude
		if dd < bd then best, bd = t, dd end
	end
	if not best then return end
	e.lastShot = now
	e.n = (e.n or 0) + 1
	local fl = GUM_FLAVOURS[math.random(1, #GUM_FLAVOURS)]
	fxEvent:FireAllClients("gumball", e.model, from, best.model, fl, p.flight or 0.4)
	local t = best
	task.delay(p.flight or 0.4, function()
		if not t.root.Parent or not t.hum or t.hum.Health <= 0 then return end
		local pos = t.root.Position
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", pos, t.model) return end
		local d = pos - from
		local dir = Vector3.new(d.X, 0, d.Z)
		local tn = os.clock()
		if fl == "red" then
			if push(t.root, dir, 40, 0.4, e.knocker) then fxEvent:FireAllClients("hit", e.def.id, pos, t.model, e.ownerId, 40) end
		elseif fl == "blue" then
			push(t.root, dir, 12, 0.2, e.knocker)
			CombatUtil.setMod(t.hum, "item_gumblue", { mult = 0.4 }, 2)
		elseif fl == "green" then
			push(t.root, dir, 12, 0.2, e.knocker)
			CombatUtil.setMod(t.hum, "item_gumgreen", { noJump = true }, 3)
		elseif fl == "yellow" then
			push(t.root, dir, 16, 2.4, e.knocker)
		else
			push(t.root, dir, 12, 0.2, e.knocker)
			t.model:SetAttribute("SOPKnockVulnUntil", tn + 4)
			t.model:SetAttribute("SOPKnockVuln", 1.4)
		end
		fxEvent:FireAllClients("gumHit", t.model, pos, fl)
	end)
end
-- Catapult: fling them straight up, then a slow helpless float down
function ItemHandler.catapultFling(e, t)
	local p = e.def.place
	fxEvent:FireAllClients("catapultFire", e.model, t.model, t.root.Position)
	if e.knocker then KnockTag:tag(t.model, e.knocker) end
	for _, n in ipairs({ "SOPItemKnock", "SOPSkyUp", "SOPSkyFloat" }) do local o = t.root:FindFirstChild(n) if o then o:Destroy() end end
	local up = Instance.new("BodyVelocity")
	up.Name = "SOPSkyUp"
	up.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	up.P = 3000
	up.Velocity = Vector3.new(0, p.up or 95, 0)
	up.Parent = t.root
	Debris:AddItem(up, p.upTime or 0.35)
	stats.hits += 1
	local tn = os.clock()
	t.model:SetAttribute("SOPFloatyUntil", tn + (p.upTime or 0.35) + (p.floatTime or 3))
	t.model:SetAttribute("SOPFloatyMult", p.mult or 1.35)
	t.model:SetAttribute("LastItemHit", tn)
	task.delay((p.upTime or 0.35) + 0.05, function()
		if not t.root.Parent or up.Parent then return end -- (knocked out of the launch: no float)
		local fv = Instance.new("BodyVelocity")
		fv.Name = "SOPSkyFloat"
		fv.MaxForce = Vector3.new(1.5e4, 4e4, 1.5e4)
		fv.P = 3000
		fv.Velocity = Vector3.new(0, -(p.fall or 6), 0)
		fv.Parent = t.root
		Debris:AddItem(fv, p.floatTime or 3)
		fxEvent:FireAllClients("skyFloat", t.model, p.floatTime or 3)
	end)
end
-- Teapot: everyone close sits down for tea
function ItemHandler.teaParty(char, root, def, knocker)
	local n = 0
	fxEvent:FireAllClients("teaPour", char, root.Position, def.radius or 12)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 12)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			if knocker then KnockTag:tag(t.model, knocker) end
			local dur = def.sitTime or 2
			CombatUtil.setMod(t.hum, "item_tea", { freeze = true, noJump = true }, dur)
			pcall(function() t.hum.Sit = true end)
			t.model:SetAttribute("LastItemHit", os.clock())
			fxEvent:FireAllClients("teaSit", t.model, dur)
			local hm = t.hum
			task.delay(dur, function() if hm.Parent then pcall(function() hm.Sit = false end) end end)
		end
	end
	return n
end

-- ===== v159 batch W1 helpers (lead #13) =====
-- the direction from pos to the nearest edge of the pillar it stands on (nil without an arena)
local edgeCache = nil
function ItemHandler.nearestEdgeDir(pos)
	if not edgeCache or Workspace:GetAttribute("SOPPillarsShifted") then -- (Nov 4, ClosingPillars test: pillars can move)
		edgeCache = {}
		local arena = Workspace:FindFirstChild("Arena")
		if arena then
			for _, m in ipairs(arena:GetChildren()) do
				if m:IsA("Model") and (m.Name:match("^Outer%d+$") or m.Name == "MiddlePillar") then
					local ok, cf, size = pcall(function() return m:GetBoundingBox() end)
					if ok then table.insert(edgeCache, { cx = cf.Position.X, cz = cf.Position.Z, hx = size.X / 2, hz = size.Z / 2 }) end
				end
			end
		end
	end
	local best, bd = nil, math.huge
	for _, pl in ipairs(edgeCache) do
		local dx, dz = math.max(0, math.abs(pos.X - pl.cx) - pl.hx), math.max(0, math.abs(pos.Z - pl.cz) - pl.hz)
		local d = dx * dx + dz * dz
		if d < bd then best, bd = pl, d end
	end
	if not best then return nil end
	local ex, ez = best.hx - math.abs(pos.X - best.cx), best.hz - math.abs(pos.Z - best.cz)
	if ex < ez then return Vector3.new(pos.X >= best.cx and 1 or -1, 0, 0) end
	return Vector3.new(0, 0, pos.Z >= best.cz and 1 or -1)
end
-- Octopus: grab the nearest enemy, reel them in, hurl them toward the nearest edge
function ItemHandler.octoGrab(e, now)
	local p = e.def.place
	local c = e.pos + Vector3.new(0, 1.5, 0)
	local best, bd = nil, p.grab or 10
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local dd = (t.root.Position - c).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	if not best then return end
	e.busy = true
	e.lastGrab = now
	local t = best
	if e.knocker then KnockTag:tag(t.model, e.knocker) end
	fxEvent:FireAllClients("octoGrab", e.model, t.model, p.pull + p.hold)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (p.pull or 0.5) + (p.hold or 0.6) and t.root.Parent and ItemHandler.roundGen == gen do
			local d = (c + (e.dir * -2.2)) - t.root.Position
			local o = t.root:FindFirstChild("SOPTentacle") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPTentacle"
			bv.MaxForce = Vector3.new(4e4, 4e4, 4e4)
			bv.P = 3000
			bv.Velocity = d.Magnitude > 0.5 and d.Unit * math.min(30, d.Magnitude * 6) or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, 0.15)
			task.wait(0.05)
		end
		local o = t.root:FindFirstChild("SOPTentacle") if o then o:Destroy() end
		e.busy = false
		e.thrown = (e.thrown or 0) + 1
		if not t.root.Parent or ItemHandler.roundGen ~= gen then return end
		local dir = ItemHandler.nearestEdgeDir(t.root.Position)
		if not dir then local d = t.root.Position - e.pos dir = Vector3.new(d.X, 0, d.Z) end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		fxEvent:FireAllClients("octoThrow", e.model, t.model, t.root.Position, dir)
		if push(t.root, dir, p.knock or 50, p.lift or 0.45, e.knocker) then
			fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 50)
		end
	end)
end
-- Cotton Candy: sugar rush (zoom the way they face), then the crash (asleep)
function ItemHandler.sugarRush(model, root, pj, knocker)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local gen = ItemHandler.roundGen
	fxEvent:FireAllClients("sugarRush", model, pj.rushTime or 2)
	task.spawn(function()
		task.wait(0.4) -- (let the hit's knock play out)
		local t0 = os.clock()
		while os.clock() - t0 < (pj.rushTime or 2) and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			if not root:FindFirstChild("SOPItemKnock") then
				local lk = root.CFrame.LookVector
				local f = Vector3.new(lk.X, 0, lk.Z)
				f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
				local o = root:FindFirstChild("SOPSugar") if o then o:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPSugar"
				bv.MaxForce = Vector3.new(2e4, 0, 2e4)
				bv.P = 3000
				bv.Velocity = f * (pj.rushSpeed or 26)
				bv.Parent = root
				Debris:AddItem(bv, 0.15)
			end
			task.wait(0.1)
		end
		if not root.Parent or hum.Health <= 0 or ItemHandler.roundGen ~= gen then return end
		CombatUtil.setMod(hum, "item_sugarcrash", { freeze = true, noJump = true }, pj.crashTime or 1.5)
		fxEvent:FireAllClients("sugarCrash", model, pj.crashTime or 1.5)
	end)
end
-- Tuba: OOM pulls everyone close in, PAH blasts them away
function ItemHandler.oomPah(char, root, def, knocker, ownerId)
	local c = root.Position
	fxEvent:FireAllClients("oom", char, c, def.pullR or 14)
	for _, t in ipairs(CombatUtil.inRadius(c, char, def.pullR or 14)) do
		if not CombatUtil.isProtected(t.model) then
			local d = c - t.root.Position
			local o = t.root:FindFirstChild("SOPOom") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPOom"
			bv.MaxForce = Vector3.new(3e4, 0, 3e4)
			bv.P = 3000
			bv.Velocity = Vector3.new(d.X, 0, d.Z).Magnitude > 0.5 and Vector3.new(d.X, 0, d.Z).Unit * (def.pull or 30) or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, def.pullTime or 0.35)
			if knocker then KnockTag:tag(t.model, knocker) end
		end
	end
	local gen = ItemHandler.roundGen
	task.delay(def.gap or 0.55, function()
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		local c2 = root.Position
		fxEvent:FireAllClients("pah", char, c2, def.pushR or 9)
		for _, t in ipairs(CombatUtil.inRadius(c2, char, def.pushR or 9)) do
			local d = t.root.Position - c2
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, Vector3.new(d.X, 0, d.Z), def.knock or 44, def.lift or 0.45, knocker) then
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 44)
			end
		end
	end)
	return 1
end
-- Rubik's Cube: everyone close (you too) swaps places at random
function ItemHandler.cubeShuffle(char, root, def, knocker)
	local group = { { model = char, root = root } }
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 40)) do
		if not CombatUtil.isProtected(t.model) then table.insert(group, t) end
	end
	fxEvent:FireAllClients("cubeTwist", char, root.Position, #group)
	if #group < 2 then return 0 end
	local spots = {}
	for k, g in ipairs(group) do spots[k] = g.root.Position end
	-- a random derangement (nobody keeps their own spot)
	local idx = {}
	for k = 1, #group do idx[k] = k end
	for k = #idx, 2, -1 do local j = math.random(1, k - 1) idx[k], idx[j] = idx[j], idx[k] end -- Sattolo's shuffle: one big cycle
	for k, g in ipairs(group) do
		local to = spots[idx[k]]
		local lk = g.root.CFrame.LookVector
		for _, n in ipairs({ "SOPItemKnock" }) do local o = g.root:FindFirstChild(n) if o then o:Destroy() end end
		g.root.AssemblyLinearVelocity = Vector3.zero
		g.root.CFrame = CFrame.lookAt(to, to + Vector3.new(lk.X, 0, lk.Z + 1e-3))
		if g.model ~= char then
			if knocker then KnockTag:tag(g.model, knocker) end
			g.model:SetAttribute("LastItemHit", os.clock())
		end
		fxEvent:FireAllClients("cubeSwap", g.model, spots[k], to)
	end
	stats.hits += #group - 1
	return #group - 1
end
-- Kazoo: everyone close gets the giggles (keeps freezing up laughing)
function ItemHandler.kazooGiggles(char, root, def, knocker)
	fxEvent:FireAllClients("kazoo", char, root.Position, def.radius or 12)
	local gen = ItemHandler.roundGen
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 12)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("SOPGiggleUntil", os.clock() + (def.duration or 3))
			fxEvent:FireAllClients("giggles", t.model, def.duration or 3)
			local hm = t.hum
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < (def.duration or 3) and hm.Parent and ItemHandler.roundGen == gen do
					CombatUtil.setMod(hm, "item_giggle", { freeze = true, noJump = true }, def.freeze or 0.35)
					task.wait(def.every or 0.8)
				end
			end)
		end
	end
	return 1
end

-- ===== v160 batch W2 helpers (lead #14) =====
-- Hamster Ball: roll in a ball; the edge of the ground is a bouncy wall for you; bump whoever you roll into
function ItemHandler.hamsterOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 6
	char:SetAttribute("SOPHamsterUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_hamster", { mult = def.speedMult or 1.3 }, dur)
	fxEvent:FireAllClients("hamsterOn", char, dur)
	local gen = ItemHandler.roundGen
	local cd = {}
	task.spawn(function()
		local t0 = os.clock()
		local lastGood, lastBounce = nil, 0
		while os.clock() - t0 < dur and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen and (char:GetAttribute("SOPHamsterUntil") or 0) > 0 do
			local now = os.clock()
			local pos = root.Position
			local g = ItemHandler.groundClear(pos, 9)
			if g then lastGood = pos end
			local kb = root:FindFirstChild("SOPItemKnock")
			local v = kb and kb.Velocity or root.AssemblyLinearVelocity
			local hv = Vector3.new(v.X, 0, v.Z)
			local bounceDir = nil
			if now - lastBounce > 0.3 then
				if g and hv.Magnitude > 4 then
					local ahead = pos + hv.Unit * math.clamp(hv.Magnitude * 0.18, 2, 6)
					if not ItemHandler.groundClear(ahead + Vector3.new(0, 2, 0), 14) then bounceDir = -hv.Unit end
				elseif not g and lastGood and pos.Y > lastGood.Y - 8 then
					local back = lastGood - pos
					back = Vector3.new(back.X, 0, back.Z)
					if back.Magnitude > 0.2 then bounceDir = back.Unit end
				end
			end
			if bounceDir then
				lastBounce = now
				for _, n in ipairs({ "SOPItemKnock", "SOPHamBounce" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPHamBounce"
				bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				bv.P = 3000
				bv.Velocity = bounceDir * math.max(hv.Magnitude * 0.8, 24) + Vector3.new(0, 16, 0)
				bv.Parent = root
				Debris:AddItem(bv, 0.28)
				fxEvent:FireAllClients("hamsterBounce", char, pos)
			end
			for _, t in ipairs(CombatUtil.inRadius(pos, char, 3.6)) do
				if now >= (cd[t.model] or 0) then
					cd[t.model] = now + 0.8
					local d = t.root.Position - pos
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, Vector3.new(d.X, 0, d.Z), def.bump or 24, def.bumpLift or 0.35, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.bump or 24)
					end
				end
			end
			task.wait(0.05)
		end
		if char.Parent then char:SetAttribute("SOPHamsterUntil", nil) end
		fxEvent:FireAllClients("hamsterOff", char)
	end)
	return 1
end
-- Toy Train: chugs on (steering toward enemies), hitches whoever it touches behind it, derails at the end
function ItemHandler.trainStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.5) then return end
	e.cars = e.cars or {}
	e.rpos = e.rpos or e.pos
	local dir = e.dir
	-- steer gently toward the nearest enemy ahead that isn't on board yet
	local onBoard = {}
	for _, c in ipairs(e.cars) do onBoard[c.model] = true end
	local best, bd = nil, p.sight or 40
	for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
		if not onBoard[t.model] then
			local d = t.root.Position - e.rpos
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude < bd and f.Magnitude > 0.5 and f.Unit:Dot(dir) > -0.2 then best, bd = f.Unit, f.Magnitude end
		end
	end
	if best and not e.falling then
		local cross = dir.X * best.Z - dir.Z * best.X
		local ang = math.atan2(cross, dir:Dot(best))
		local stepA = math.clamp(ang, -(p.turn or 1.3) * dt, (p.turn or 1.3) * dt)
		local c, s = math.cos(stepA), math.sin(stepA)
		dir = Vector3.new(dir.X * c - dir.Z * s, 0, dir.X * s + dir.Z * c).Unit
		e.dir = dir
	end
	local nxt = e.rpos + dir * (p.speed or 9) * dt
	if not e.falling then
		local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
		if g then
			nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z)
		else
			e.falling = true
			e.fallT = now
			e.vy = 0
		end
	end
	if e.falling then
		e.vy = (e.vy or 0) - 70 * dt
		nxt = nxt + Vector3.new(0, e.vy * dt, 0)
	end
	e.rpos = nxt
	e.pos = nxt
	local bob = math.sin(now * 18) * 0.06
	e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir) + Vector3.new(0, bob, 0))
	if e.falling then
		if not e.derailed then ItemHandler.trainDerail(e) end
		return
	end
	-- hitch whoever the engine touches
	if #e.cars < (p.maxCars or 4) then
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			if not onBoard[t.model] then
				local d = t.root.Position - (nxt + dir * 1.2)
				if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.hitch or 2.8) and d.Y > -2 and d.Y < 6 then
					if CombatUtil.isProtected(t.model) then
						if now >= (e.blockT or 0) then e.blockT = now + 1 fxEvent:FireAllClients("block", t.root.Position, t.model) end
					else
						table.insert(e.cars, t)
						onBoard[t.model] = true
						if e.knocker then KnockTag:tag(t.model, e.knocker) end
						t.model:SetAttribute("LastItemHit", now)
						stats.hits += 1
						fxEvent:FireAllClients("trainHitch", e.model, t.model, #e.cars)
						if #e.cars >= (p.maxCars or 4) then break end
					end
				end
			end
		end
	end
	-- tow the carriages in a line behind the engine
	for k = #e.cars, 1, -1 do
		local t = e.cars[k]
		if not t.root.Parent or t.hum.Health <= 0 or t.root:FindFirstChild("SOPItemKnock") or CombatUtil.isProtected(t.model) then
			table.remove(e.cars, k) -- knocked off the train (or shielded): they're free
			local o = t.root.Parent and t.root:FindFirstChild("SOPTrain") if o then o:Destroy() end
		else
			local goal = nxt - dir * (p.gap or 3.4) * k + Vector3.new(0, 3, 0)
			local d = goal - t.root.Position
			local o = t.root:FindFirstChild("SOPTrain") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPTrain"
			bv.MaxForce = Vector3.new(4e4, 2e4, 4e4)
			bv.P = 3000
			bv.Velocity = d.Magnitude > 0.3 and d.Unit * math.min(45, d.Magnitude * 8) or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, 0.2)
		end
	end
end
function ItemHandler.trainDerail(e)
	if e.derailed then return end
	e.derailed = true
	local p = e.def.place
	local dir = e.dir
	local right = Vector3.new(-dir.Z, 0, dir.X)
	fxEvent:FireAllClients("trainDerail", e.model, e.rpos or e.pos, #(e.cars or {}))
	for k, t in ipairs(e.cars or {}) do
		local o = t.root.Parent and t.root:FindFirstChild("SOPTrain") if o then o:Destroy() end
		if t.root.Parent and t.hum.Health > 0 then
			local side = (k % 2 == 1) and right or -right
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, side + dir * 0.6, p.knock or 46, p.lift or 0.5, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 46)
			end
		end
	end
	e.cars = {}
end
-- Dartboard: the owner's hits fly at the board; whoever reaches it sticks like a dart
ItemHandler.dartOf = setmetatable({}, { __mode = "k" })
function ItemHandler.dartAim(kc, model, root)
	local e = ItemHandler.dartOf[kc]
	if not e or e.dead or not e.model or not e.model.Parent then return nil end
	local d = e.pos - root.Position
	local f = Vector3.new(d.X, 0, d.Z)
	if f.Magnitude < 1.5 then return nil end
	e.flying = e.flying or setmetatable({}, { __mode = "k" })
	e.flying[model] = os.clock() + 1.6
	fxEvent:FireAllClients("dartAim", model, e.model)
	return f.Unit
end
function ItemHandler.dartStep(e, now)
	local p = e.def.place
	if not e.flying then return end
	local c = e.pos + Vector3.new(0, 2.5, 0)
	for model, untilT in pairs(e.flying) do
		local root = model.Parent and model:FindFirstChild("HumanoidRootPart")
		if not root or now > untilT then
			e.flying[model] = nil
		else
			local d = root.Position - c
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.catchR or 3.4) and math.abs(d.Y) < 6 then
				e.flying[model] = nil
				local hm = model:FindFirstChildOfClass("Humanoid")
				for _, n in ipairs({ "SOPItemKnock" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
				local face = e.model:GetPivot().LookVector
				local spot = c + Vector3.new(face.X, 0, face.Z).Unit * 1.6
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.lookAt(spot, spot + Vector3.new(face.X, 0, face.Z))
				local hold = Instance.new("BodyVelocity")
				hold.Name = "SOPDartStick"
				hold.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				hold.P = 5000
				hold.Velocity = Vector3.zero
				hold.Parent = root
				Debris:AddItem(hold, p.stick or 1.5)
				if hm then CombatUtil.setMod(hm, "item_dart", { freeze = true, noJump = true }, p.stick or 1.5) end
				model:SetAttribute("SOPKnockVulnUntil", now + (p.stick or 1.5) + 1.5)
				model:SetAttribute("SOPKnockVuln", math.max(model:GetAttribute("SOPKnockVuln") or 1, p.mult or 1.3))
				model:SetAttribute("LastItemHit", now)
				stats.hits += 1
				fxEvent:FireAllClients("bullseye", e.model, model, spot, p.stick or 1.5)
			end
		end
	end
end
-- Lighthouse: a sweeping searchlight; whoever it passes is dazzled (frozen a moment, easier to knock)
function ItemHandler.lighthouseStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.6) then return end
	e.beamT0 = e.beamT0 or now
	local a = (now - e.beamT0) / (p.rev or 3.2) * math.pi * 2
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	local right = Vector3.new(-dir.Z, 0, dir.X)
	e.lit = e.lit or setmetatable({}, { __mode = "k" })
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local along = d.X * dir.X + d.Z * dir.Z
		local lat = math.abs(d:Dot(right))
		if along > 0.5 and along <= (p.beam or 34) and lat <= (p.width or 2.2) + along * 0.06 and d.Y > -4 and d.Y < 10 and now >= (e.lit[t.model] or 0) then
			e.lit[t.model] = now + (p.rev or 3.2) * 0.8
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				CombatUtil.setMod(t.hum, "item_dazzle", { freeze = true, noJump = true }, p.stun or 0.9)
				t.model:SetAttribute("SOPKnockVulnUntil", now + (p.markTime or 3))
				t.model:SetAttribute("SOPKnockVuln", math.max(t.model:GetAttribute("SOPKnockVuln") or 1, p.mult or 1.3))
				t.model:SetAttribute("LastItemHit", now)
				stats.hits += 1
				fxEvent:FireAllClients("dazzled", t.model, p.stun or 0.9, e.model)
			end
		end
	end
end
-- Yarn Ball: tie the victim to the nearest other enemy; knock one away and the other is dragged along
function ItemHandler.yarnTie(model, root, pj, knocker, shooter)
	local best, bd = nil, pj.tieR or 22
	for _, t in ipairs(CombatUtil.getTargets(shooter)) do
		if t.model ~= model and not CombatUtil.isProtected(t.model) then
			local dd = (t.root.Position - root.Position).Magnitude
			if dd < bd then best, bd = t, dd end
		end
	end
	if not best then
		local hm = model:FindFirstChildOfClass("Humanoid")
		if hm then CombatUtil.setMod(hm, "item_yarn", { mult = 0.6 }, 2) end
		fxEvent:FireAllClients("yarnTangle", model, 2)
		return false
	end
	local A, Bm = { model = model, root = root }, best
	local L = pj.len or 9
	local dur = pj.tieTime or 5
	if knocker then KnockTag:tag(Bm.model, knocker) end
	model:SetAttribute("SOPYarnUntil", os.clock() + dur)
	Bm.model:SetAttribute("SOPYarnUntil", os.clock() + dur)
	fxEvent:FireAllClients("yarnTie", model, Bm.model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and A.root.Parent and Bm.root.Parent and ItemHandler.roundGen == gen do
			local d = Bm.root.Position - A.root.Position
			local dist = d.Magnitude
			if dist > L and dist < 120 then
				local function speedOf(r)
					local kb = r:FindFirstChild("SOPItemKnock")
					local v = kb and kb.Velocity or r.AssemblyLinearVelocity
					return v.Magnitude, kb ~= nil
				end
				local sa, ka = speedOf(A.root)
				local sb, kbb = speedOf(Bm.root)
				local excess = dist - L
				local u = d.Unit
				local function drag(r, toward, extra)
					if CombatUtil.isProtected(r.Parent) then return end
					local o = r:FindFirstChild("SOPYarn") if o then o:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPYarn"
					bv.MaxForce = Vector3.new(4e4, 3e4, 4e4)
					bv.P = 3000
					bv.Velocity = toward * math.min(70, excess * 10 + extra)
					bv.Parent = r
					Debris:AddItem(bv, 0.12)
				end
				if (kbb and not ka) or sb > sa + 6 then
					drag(A.root, u, sb * 0.8)
				elseif (ka and not kbb) or sa > sb + 6 then
					drag(Bm.root, -u, sa * 0.8)
				else
					drag(A.root, u, 0)
					drag(Bm.root, -u, 0)
				end
			end
			task.wait(0.05)
		end
		for _, r in ipairs({ A, Bm }) do
			if r.model.Parent then r.model:SetAttribute("SOPYarnUntil", nil) end
		end
		fxEvent:FireAllClients("yarnSnap", A.model, Bm.model)
	end)
	return true
end

-- ===== v161 batch X1 helpers (lead #14) =====
-- Hedgehog: a spiky ball; enemies who touch it are pricked; its owner can kick it rolling
function ItemHandler.hogStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.4) then return end
	e.vel = e.vel or Vector3.zero
	e.rpos = e.rpos or e.pos
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	-- the owner kicks it
	local orr = e.owner and e.owner.Parent and e.owner:FindFirstChild("HumanoidRootPart")
	if orr and now >= (e.kickCd or 0) then
		local d = e.rpos - orr.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude <= (p.kickR or 2.8) and math.abs(d.Y + 2.5) < 4 then
			local v = orr.AssemblyLinearVelocity
			local mv = Vector3.new(v.X, 0, v.Z)
			local dir = mv.Magnitude > 3 and mv.Unit or (f.Magnitude > 0.2 and f.Unit or Vector3.new(orr.CFrame.LookVector.X, 0, orr.CFrame.LookVector.Z).Unit)
			e.vel = dir * (p.kick or 34)
			e.kickCd = now + 0.6
			fxEvent:FireAllClients("hogKick", e.model, e.rpos)
		end
	end
	-- roll
	local sp = e.vel.Magnitude
	if sp > 0.5 then
		local nxt = e.rpos + e.vel * dt
		if not e.falling then
			local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
			if g then nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z) else e.falling = true e.fallT = now e.vy = 0 end
		end
		if e.falling then e.vy = (e.vy or 0) - 70 * dt nxt = nxt + Vector3.new(0, e.vy * dt, 0) end
		e.spin = (e.spin or 0) + sp * dt / 1.2
		local dir = e.vel.Unit
		e.rpos = nxt
		e.pos = nxt
		e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir) * CFrame.new(0, 1.2, 0) * CFrame.Angles(-e.spin, 0, 0) * CFrame.new(0, -1.2, 0))
		e.vel = dir * math.max(0, sp - (p.friction or 14) * dt)
	end
	if e.falling then return end
	-- prick whoever touches it
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.rpos
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude <= (p.touch or 2.4) + (sp > 4 and 0.6 or 0) and d.Y > -1 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + 1.0
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local dir = sp > 4 and (e.vel.Unit + (f.Magnitude > 0.2 and f.Unit or Vector3.zero) * 0.5) or f
				local k = (p.prick or 28) + sp * 0.6
				fxEvent:FireAllClients("prick", e.model, t.model, t.root.Position)
				if push(t.root, dir, k, p.prickLift or 0.5, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, k)
				end
				if sp > 4 then e.vel = e.vel * 0.7 end
			end
		end
	end
end
-- Popcorn: every landing from a jump pops a burst that knocks everyone near
function ItemHandler.popcornOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 8
	char:SetAttribute("SOPPopcornUntil", os.clock() + dur)
	fxEvent:FireAllClients("popcornOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local airT, lastPop = nil, 0
		while os.clock() - t0 < dur and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			local now = os.clock()
			local g = ItemHandler.groundClear(root.Position, 4.2)
			if not g then
				airT = airT or now
			else
				if airT and now - airT >= (def.airMin or 0.25) and now - lastPop >= (def.popCd or 0.5) then
					lastPop = now
					local c = g.Position + Vector3.new(0, 1, 0)
					fxEvent:FireAllClients("popcornPop", char, c, def.radius or 7)
					for _, t in ipairs(CombatUtil.inRadius(c, char, def.radius or 7)) do
						local d = t.root.Position - c
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, Vector3.new(d.X, 0, d.Z), def.knock or 34, def.lift or 0.6, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 34)
						end
					end
				end
				airT = nil
			end
			task.wait(0.03)
		end
		if char.Parent then char:SetAttribute("SOPPopcornUntil", nil) end
		fxEvent:FireAllClients("popcornOff", char)
	end)
	return 1
end
-- Xylophone: musical chairs; when the music stops, one fewer spot than players: whoever has no spot is blasted
function ItemHandler.xyloChairs(char, root, def, knocker, ownerId)
	local players = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 24)) do
		if not CombatUtil.isProtected(t.model) then table.insert(players, t) end
	end
	fxEvent:FireAllClients("xyloMusic", char, root.Position, def.musicTime or 3, #players)
	if #players == 0 then return 0 end
	for _, t in ipairs(players) do
		if knocker then KnockTag:tag(t.model, knocker) end
		fxEvent:FireAllClients("xyloListen", t.model, def.musicTime or 3)
	end
	local gen = ItemHandler.roundGen
	task.delay(def.musicTime or 3, function()
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		local c = root.Position
		local n = math.max(1, #players - 1)
		local spots = {}
		local a0 = math.random() * math.pi * 2
		for k = 1, n do
			for _try = 1, 6 do
				local a = a0 + (k - 1) * (math.pi * 2 / n) + (math.random() - 0.5) * 0.6
				local r = (def.spotMin or 5) + math.random() * ((def.spotMax or 10) - (def.spotMin or 5))
				local q = c + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				local g = ItemHandler.groundClear(q + Vector3.new(0, 4, 0), 14)
				if g then table.insert(spots, g.Position) break end
			end
		end
		if #spots == 0 then table.insert(spots, (ItemHandler.groundClear(c, 8) or { Position = c - Vector3.new(0, 3, 0) }).Position) end
		fxEvent:FireAllClients("xyloStop", char, spots, def.chairTime or 1.6)
		task.delay(def.chairTime or 1.6, function()
			if ItemHandler.roundGen ~= gen then return end
			local taken = {}
			for _, t in ipairs(players) do
				if t.root.Parent and t.hum.Health > 0 then
					local safe = false
					for k, sp in ipairs(spots) do
						local d = t.root.Position - sp
						if not taken[k] and Vector3.new(d.X, 0, d.Z).Magnitude <= (def.spotR or 2.6) and d.Y > -1 and d.Y < 7 then
							taken[k] = true
							safe = true
							break
						end
					end
					if safe then
						fxEvent:FireAllClients("xyloSafe", t.model, t.root.Position)
					elseif CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					else
						local d = t.root.Position - (root.Parent and root.Position or c)
						fxEvent:FireAllClients("xyloOut", t.model, t.root.Position)
						if push(t.root, Vector3.new(d.X, 0, d.Z), def.knock or 52, def.lift or 0.6, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 52)
						end
					end
				end
			end
		end)
	end)
	return #players
end
-- Lawnmower: mows an outward spiral; anyone it runs over is thrown out of the spiral
function ItemHandler.mowerStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.5) then return end
	e.center = e.center or e.pos
	e.theta = e.theta or math.atan2(e.dir.Z, e.dir.X) - math.pi / 2
	e.th0 = e.th0 or e.theta
	local b = p.growth or 1.1
	local r = (p.r0 or 2) + b * (e.theta - e.th0)
	e.theta += (p.speed or 10) * dt / math.max(r, 1.5)
	r = (p.r0 or 2) + b * (e.theta - e.th0)
	local q = e.center + Vector3.new(math.cos(e.theta) * r, 0, math.sin(e.theta) * r)
	if not e.falling then
		local g = ItemHandler.groundClear(q + Vector3.new(0, 3, 0), 6)
		if g then q = Vector3.new(q.X, g.Position.Y, q.Z) else e.falling = true e.fallT = now e.vy = 0 end
	end
	local prev = e.rpos or e.pos
	if e.falling then
		e.vy = (e.vy or 0) - 70 * dt
		q = Vector3.new(prev.X, prev.Y + e.vy * dt, prev.Z) + (e.mdir or Vector3.zero) * (p.speed or 10) * dt
	end
	local mv = Vector3.new(q.X - prev.X, 0, q.Z - prev.Z)
	if mv.Magnitude > 0.01 then e.mdir = mv.Unit end
	e.rpos = q
	e.pos = q
	if e.mdir then e.model:PivotTo(CFrame.lookAt(q, q + e.mdir)) end
	if e.falling then return end
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - q
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.hit or 2.4) and d.Y > -1 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + 1.0
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local out = t.root.Position - e.center
				out = Vector3.new(out.X, 0, out.Z)
				if out.Magnitude < 0.5 then out = e.mdir or Vector3.new(1, 0, 0) end
				fxEvent:FireAllClients("mowed", e.model, t.model, t.root.Position)
				if push(t.root, out, p.knock or 38, p.lift or 0.5, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 38)
				end
			end
		end
	end
end
-- Volcano: rumble, ERUPT (launch everyone close), then a spreading lava pool gives hot feet
function ItemHandler.volcanoStep(e, now)
	local p = e.def.place
	local age = now - e.t0
	if not e.erupted then
		if age >= (p.rumble or 1.5) then
			e.erupted = true
			e.eruptT = now
			fxEvent:FireAllClients("erupt", e.model, e.pos, p.poolTime or 6, p.pool0 or 3, p.pool1 or 13)
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
				local d = t.root.Position - e.pos
				if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.blastR or 6) and d.Y > -2 and d.Y < 10 then
					e.cd = e.cd or setmetatable({}, { __mode = "k" })
					e.cd[t.model] = now + 1.2 -- (launched: no hot feet on the way up)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, Vector3.new(d.X, 0, d.Z), p.blast or 30, p.blastLift or 2.2, e.knocker) then
						fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.blast or 30)
					end
				end
			end
		end
		return
	end
	local k = math.clamp((now - e.eruptT) / (p.poolTime or 6), 0, 1)
	local R = (p.pool0 or 3) + ((p.pool1 or 13) - (p.pool0 or 3)) * k
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude <= R and d.Y > -1 and d.Y < 4.5 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + (p.hotCd or 0.7)
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				fxEvent:FireAllClients("hotFeet", t.model, t.root.Position)
				if push(t.root, f.Magnitude > 0.3 and f or Vector3.new(1, 0, 0), p.hot or 26, p.hotLift or 0.9, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.hot or 26)
				end
			end
		end
	end
end

-- ===== v163 batch X2 helpers (lead #14) =====
-- Sombrero: siesta shade (CombatUtil.setMod refuses harmful modifiers while it lasts)
CombatUtil.onShadeBlock = function(ch, id)
	local r = ch:FindFirstChild("HumanoidRootPart")
	ItemHandler._shadeT = ItemHandler._shadeT or setmetatable({}, { __mode = "k" })
	if r and os.clock() - (ItemHandler._shadeT[ch] or 0) > 0.4 then
		ItemHandler._shadeT[ch] = os.clock()
		fxEvent:FireAllClients("shadeBlock", ch, r.Position)
	end
end
function ItemHandler.siesta(char, root, def)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 8
	char:SetAttribute("SOPShadeUntil", os.clock() + dur)
	local n = CombatUtil.clearBad and CombatUtil.clearBad(hum) or 0
	for _, a in ipairs({ "SOPFrozenUntil", "SOPSleepUntil", "SOPGiggleUntil" }) do if char:GetAttribute(a) then char:SetAttribute(a, nil) end end
	fxEvent:FireAllClients("siestaOn", char, dur, n)
	local gen = ItemHandler.roundGen
	task.delay(dur, function()
		if char.Parent then char:SetAttribute("SOPShadeUntil", nil) end
		fxEvent:FireAllClients("siestaOff", char)
	end)
	return 1
end
-- Scarecrow: whoever keeps their back to it gets a BOO and leaps the way they face
function ItemHandler.scarecrowStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.6) then return end
	e.back = e.back or setmetatable({}, { __mode = "k" })
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	local c = e.pos + Vector3.new(0, 2, 0)
	-- the head turns to stare at the nearest enemy
	local near, nd = nil, p.radius or 14
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - c
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude < nd then near, nd = f, f.Magnitude end
		if f.Magnitude <= (p.radius or 14) and math.abs(d.Y) < 10 and now >= (e.cd[t.model] or 0) and f.Magnitude > 0.5 then
			local lk = t.root.CFrame.LookVector
			local look = Vector3.new(lk.X, 0, lk.Z)
			local away = look.Magnitude > 0.1 and look.Unit:Dot(-f.Unit) < -0.3 -- facing away from the scarecrow
			if away then
				e.back[t.model] = (e.back[t.model] or 0) + dt
				if e.back[t.model] >= (p.backTime or 0.6) then
					e.back[t.model] = 0
					e.cd[t.model] = now + (p.cd or 2.5)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					else
						fxEvent:FireAllClients("boo", e.model, t.model, t.root.Position)
						if push(t.root, look, p.knock or 40, p.lift or 0.5, e.knocker) then
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 40)
						end
					end
				end
			else
				e.back[t.model] = 0
			end
		end
	end
	if near and near.Magnitude > 0.5 and e.model.Parent then
		local base = e.basePivot or e.model:GetPivot()
		e.basePivot = base
		local want = near.Unit
		e.model:PivotTo(CFrame.lookAt(base.Position, base.Position + want)) -- (the model's front is the pivot's -Z: it stares at the enemy)
	end
end
-- Fire Hydrant: three water jets; anyone in a jet is hosed along it
function ItemHandler.hydrantStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.6) then return end
	local f = e.facing or e.dir
	local right = Vector3.new(-f.Z, 0, f.X)
	local jets = { right, -right, f } -- (left, right, and the front nozzle: the way you looked)
	e.jetDirs = jets
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		if d.Y > -1 and d.Y < 6 then
			for _, j in ipairs(jets) do
				local along = d.X * j.X + d.Z * j.Z
				local lat = math.abs(d.X * j.Z - d.Z * j.X)
				if along > 0.5 and along <= (p.length or 16) and lat <= (p.width or 2.4) then
					if CombatUtil.isProtected(t.model) then break end
					if e.knocker then KnockTag:tag(t.model, e.knocker) end
					local o = t.root:FindFirstChild("SOPHose") if o then o:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPHose"
					bv.MaxForce = Vector3.new(3e4, 1e4, 3e4)
					bv.P = 3000
					bv.Velocity = j * (p.push or 30) + Vector3.new(0, 4, 0)
					bv.Parent = t.root
					Debris:AddItem(bv, 0.15)
					t.model:SetAttribute("LastItemHit", now)
					e.hosed = e.hosed or setmetatable({}, { __mode = "k" })
					if now - (e.hosed[t.model] or 0) > 1 then e.hosed[t.model] = now fxEvent:FireAllClients("hosed", t.model, t.root.Position) stats.hits += 1 end
					break
				end
			end
		end
	end
end
-- Harmonica: everyone near gets the blues (their hits knock half as far)
function ItemHandler.blues(char, root, def, knocker)
	fxEvent:FireAllClients("harmonica", char, root.Position, def.radius or 14)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 14)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("SOPBluesUntil", os.clock() + (def.duration or 6))
			t.model:SetAttribute("SOPBluesMult", def.mult or 0.5)
			t.model:SetAttribute("LastItemHit", os.clock())
			fxEvent:FireAllClients("blues", t.model, def.duration or 6)
		end
	end
	return n
end
-- Rocking Horse: ride it; every buck kicks whoever is right behind you
function ItemHandler.rodeo(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 7
	char:SetAttribute("SOPRodeoUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_rodeo", { mult = def.speedMult or 1.45 }, dur)
	fxEvent:FireAllClients("rodeoOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local nextBuck = t0 + (def.every or 1.2)
		while os.clock() - t0 < dur and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			if os.clock() >= nextBuck then
				nextBuck = os.clock() + (def.every or 1.2)
				local lk = root.CFrame.LookVector
				local back = -Vector3.new(lk.X, 0, lk.Z)
				back = back.Magnitude > 0.1 and back.Unit or Vector3.new(0, 0, 1)
				fxEvent:FireAllClients("buck", char, root.Position + back * 2)
				for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.reach or 6)) do
					local d = t.root.Position - root.Position
					local f = Vector3.new(d.X, 0, d.Z)
					if f.Magnitude > 0.3 and f.Unit:Dot(back) > 0.35 and math.abs(d.Y) < 5 then
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, back, def.knock or 40, def.lift or 0.55, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 40)
						end
					end
				end
			end
			task.wait(0.05)
		end
		if char.Parent then char:SetAttribute("SOPRodeoUntil", nil) end
		fxEvent:FireAllClients("rodeoOff", char)
	end)
	return 1
end

-- ===== v164 batch Y1 helpers (lead #14) =====
-- Cauldron: after the brew, everyone near turns into a frog (no items, slow, keeps hopping the way they face)
function ItemHandler.frogCurse(e)
	local p = e.def.place
	fxEvent:FireAllClients("cauldronPoof", e.model, e.pos, p.radius or 14)
	local gen = ItemHandler.roundGen
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 14) and math.abs(d.Y) < 10 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local dur = p.frogTime or 4
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("SOPFrogUntil", os.clock() + dur)
				t.model:SetAttribute("SOPHoneyUntil", os.clock() + dur) -- (no items: perform() refuses)
				t.model:SetAttribute("LastItemHit", os.clock())
				CombatUtil.setMod(t.hum, "item_frog", { mult = p.slow or 0.3 }, dur)
				stats.hits += 1
				fxEvent:FireAllClients("frog", t.model, dur)
				local root, hm, model = t.root, t.hum, t.model
				task.spawn(function()
					local t0 = os.clock()
					while os.clock() - t0 < dur and root.Parent and hm.Health > 0 and ItemHandler.roundGen == gen do
						task.wait(p.hopEvery or 0.75)
						if not root.Parent or (model:GetAttribute("SOPFrogUntil") or 0) <= os.clock() then break end
						if not root:FindFirstChild("SOPItemKnock") then
							local lk = root.CFrame.LookVector
							local f = Vector3.new(lk.X, 0, lk.Z)
							f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
							local o = root:FindFirstChild("SOPFrogHop") if o then o:Destroy() end
							local bv = Instance.new("BodyVelocity")
							bv.Name = "SOPFrogHop"
							bv.MaxForce = Vector3.new(2e4, 2e4, 2e4)
							bv.P = 3000
							bv.Velocity = f * (p.hop or 18) + Vector3.new(0, p.hopUp or 28, 0)
							bv.Parent = root
							Debris:AddItem(bv, 0.2)
							fxEvent:FireAllClients("frogHop", model, root.Position)
						end
					end
					if model.Parent then model:SetAttribute("SOPFrogUntil", nil) end
					fxEvent:FireAllClients("unfrog", model)
				end)
			end
		end
	end
end
-- (v164 Beach Ball: see onHit "volley" in the projectile hit code)
-- Snowboard: shred; every hard carve sprays snow to the outside of the turn
function ItemHandler.shred(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 7
	char:SetAttribute("SOPBoardUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_snowboard", { mult = def.speedMult or 1.5 }, dur)
	fxEvent:FireAllClients("shredOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local prev, acc, accV = nil, 0, Vector3.zero
		local cd = {}
		while os.clock() - t0 < dur and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			local v = root.AssemblyLinearVelocity
			local hv = Vector3.new(v.X, 0, v.Z)
			if hv.Magnitude >= (def.minSpeed or 10) then
				local cur = hv.Unit
				if prev then
					local ang = math.acos(math.clamp(prev:Dot(cur), -1, 1))
					acc += ang
					accV += (cur - prev)
					if acc >= (def.carve or 0.5) and accV.Magnitude > 0.05 then
						local outside = -accV.Unit
						acc, accV = 0, Vector3.zero
						fxEvent:FireAllClients("carve", char, root.Position, outside)
						for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 7)) do
							local d = t.root.Position - root.Position
							local f = Vector3.new(d.X, 0, d.Z)
							if f.Magnitude > 0.3 and f.Unit:Dot(outside) > 0.2 and os.clock() >= (cd[t.model] or 0) then
								cd[t.model] = os.clock() + 0.8
								if CombatUtil.isProtected(t.model) then
									fxEvent:FireAllClients("block", t.root.Position, t.model)
								elseif push(t.root, outside + f.Unit * 0.4, def.knock or 34, def.lift or 0.4, knocker) then
									fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 34)
								end
							end
						end
					end
				end
				prev = cur
			else
				prev, acc, accV = nil, 0, Vector3.zero
			end
			task.wait(0.1)
		end
		if char.Parent then char:SetAttribute("SOPBoardUntil", nil) end
		fxEvent:FireAllClients("shredOff", char)
	end)
	return 1
end
-- Treasure Map: an X appears; whoever stands on it first gets gold rush (next 3 hits x1.6)
function ItemHandler.treasureHunt(char, root, def)
	local c = root.Position
	local spot
	for _try = 1, 12 do
		local a = math.random() * math.pi * 2
		local r = (def.distMin or 15) + math.random() * ((def.distMax or 25) - (def.distMin or 15))
		local q = c + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local g = ItemHandler.groundClear(q + Vector3.new(0, 6, 0), 20)
		if g then spot = g.Position break end
	end
	if not spot then
		local g = ItemHandler.groundClear(c, 8)
		spot = (g and g.Position or c - Vector3.new(0, 3, 0)) + Vector3.new(6, 0, 0)
	end
	fxEvent:FireAllClients("treasureX", char, spot, def.life or 10)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.life or 10) and ItemHandler.roundGen == gen do
			for _, t in ipairs(CombatUtil.getTargets(nil)) do
				local d = t.root.Position - spot
				if Vector3.new(d.X, 0, d.Z).Magnitude <= (def.claimR or 2.6) and d.Y > -1 and d.Y < 7 then
					t.model:SetAttribute("SOPGoldUntil", os.clock() + (def.goldTime or 10))
					t.model:SetAttribute("SOPGoldHits", def.goldHits or 3)
					t.model:SetAttribute("SOPGoldMult", def.goldMult or 1.6)
					fxEvent:FireAllClients("treasureClaim", t.model, spot, char)
					return
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("treasureGone", char, spot)
	end)
	return 1
end

-- ===== v165 batch Y2 helpers (lead #14) =====
-- Wind-up Mouse: zips enemy to enemy, flipping each one it runs under
function ItemHandler.mouseStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.4) then return end
	e.done = e.done or setmetatable({}, { __mode = "k" })
	e.flips = e.flips or 0
	e.rpos = e.rpos or e.pos
	if not e.target or not e.target.root.Parent or e.done[e.target.model] then
		e.target = nil
		local best, bd = nil, p.sight or 30
		for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
			if not e.done[t.model] then
				local dd = (t.root.Position - e.rpos).Magnitude
				if dd < bd then best, bd = t, dd end
			end
		end
		e.target = best
	end
	local dir = e.dir
	if e.target then
		local d = e.target.root.Position - e.rpos
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude > 0.1 then dir = f.Unit end
	end
	e.dir = dir
	local wig = Vector3.new(-dir.Z, 0, dir.X) * math.sin(now * 25) * 0.15
	local nxt = e.rpos + (dir * (p.speed or 22) + wig) * dt
	if not e.falling then
		local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
		if g then nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z) else e.falling = true e.fallT = now e.vy = 0 end
	end
	if e.falling then e.vy = (e.vy or 0) - 70 * dt nxt = nxt + Vector3.new(0, e.vy * dt, 0) end
	e.rpos = nxt
	e.pos = nxt
	e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir))
	do -- v200 self-affect: it only chases enemies, but if it scurries under its owner (after the grace) it flips them too
		local oc = not e.falling and CombatUtil.selfEx(e) == nil and e.owner
		local orr = oc and oc.Parent and not e.done[oc] and oc:FindFirstChild("HumanoidRootPart")
		local oh = orr and oc:FindFirstChildOfClass("Humanoid")
		if oh and oh.Health > 0 then
			local d = orr.Position - nxt
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 1.9) and d.Y > -1 and d.Y < 6 then
				e.done[oc] = true
				if CombatUtil.isProtected(oc) then
					fxEvent:FireAllClients("block", orr.Position, oc)
				else
					fxEvent:FireAllClients("mouseFlip", e.model, oc, orr.Position)
					if push(orr, dir, p.knock or 26, p.lift or 1.6, nil) then
						fxEvent:FireAllClients("hit", e.def.id, orr.Position, oc, 0, p.knock or 26)
					end
				end
			end
		end
	end
	if e.falling or not e.target then return end
	local t = e.target
	local d = t.root.Position - nxt
	if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 1.9) and d.Y > -1 and d.Y < 6 then
		e.done[t.model] = true
		e.flips += 1
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			fxEvent:FireAllClients("mouseFlip", e.model, t.model, t.root.Position)
			if push(t.root, dir, p.knock or 26, p.lift or 1.6, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 26)
			end
		end
		e.target = nil
	end
end
-- Tiki Torch: a ring of fire closes in round the nearest enemy; the flames bounce you back in; then FWOOSH
function ItemHandler.tikiStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.5) then return end
	if not e.ringC then
		local best, bd = nil, p.sight or 30
		for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
			local dd = (t.root.Position - e.pos).Magnitude
			if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		if not best then e.noTarget = true return end
		local g = ItemHandler.groundClear(best.root.Position, 10)
		e.ringC = g and g.Position or (best.root.Position - Vector3.new(0, 3, 0))
		e.ringT0 = now
		e.cd = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("tikiRing", e.model, e.ringC, p.r0 or 7, p.r1 or 1.5, p.closeTime or 4)
		return
	end
	local k = math.clamp((now - e.ringT0) / (p.closeTime or 4), 0, 1)
	local R = (p.r0 or 7) + ((p.r1 or 1.5) - (p.r0 or 7)) * k
	if k >= 1 then
		if not e.blasted then
			e.blasted = true
			fxEvent:FireAllClients("tikiBlast", e.model, e.ringC)
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
				local d = t.root.Position - e.ringC
				if Vector3.new(d.X, 0, d.Z).Magnitude <= R + 1.5 and d.Y > -2 and d.Y < 8 then
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, Vector3.new(d.X, 0, d.Z), p.blast or 40, p.blastLift or 1.5, e.knocker) then
						fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.blast or 40)
					end
				end
			end
		end
		return
	end
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.ringC
		local f = Vector3.new(d.X, 0, d.Z)
		local dist = f.Magnitude
		if dist >= R - 0.9 and dist <= R + 1.2 and d.Y > -2 and d.Y < 8 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + 0.4
			if not CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("tikiBurn", t.model, t.root.Position)
				push(t.root, dist > 0.2 and -f or Vector3.new(1, 0, 0), p.push or 24, 0.3, e.knocker)
			end
		end
	end
end
-- Bagpipes: highland fling (spin the nearest enemy round you, then let go the way you face)
function ItemHandler.fling(char, root, def, knocker, ownerId)
	local foe = CombatUtil.nearest(root.Position, char, def.grab or 9)
	if not foe or CombatUtil.isProtected(foe.model) then
		fxEvent:FireAllClients("flingMiss", char, root.Position)
		if foe then fxEvent:FireAllClients("block", foe.root.Position, foe.model) end
		return 0
	end
	local t = foe
	if knocker then KnockTag:tag(t.model, knocker) end
	fxEvent:FireAllClients("flingGrab", char, t.model, def.spinTime or 1.2)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local d0 = t.root.Position - root.Position
		local a0 = math.atan2(d0.Z, d0.X)
		local T = def.spinTime or 1.2
		local w = (def.turns or 2) * math.pi * 2 / T
		while os.clock() - t0 < T and root.Parent and t.root.Parent and ItemHandler.roundGen == gen do
			if t.root:FindFirstChild("SOPItemKnock") or CombatUtil.isProtected(t.model) then return end
			local a = a0 + w * (os.clock() - t0)
			local goal = root.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * (def.orbitR or 4) + Vector3.new(0, 0.5, 0)
			local dd = goal - t.root.Position
			local o = t.root:FindFirstChild("SOPFling") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPFling"
			bv.MaxForce = Vector3.new(5e4, 3e4, 5e4)
			bv.P = 4000
			bv.Velocity = dd.Magnitude > 0.2 and dd.Unit * math.min(70, dd.Magnitude * 12) or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, 0.12)
			task.wait(0.03)
		end
		local o = t.root.Parent and t.root:FindFirstChild("SOPFling") if o then o:Destroy() end
		if not root.Parent or not t.root.Parent or ItemHandler.roundGen ~= gen then return end
		local lk = root.CFrame.LookVector
		local aim = Vector3.new(lk.X, 0, lk.Z)
		aim = aim.Magnitude > 0.1 and aim.Unit or Vector3.new(0, 0, -1)
		fxEvent:FireAllClients("flingThrow", char, t.model, t.root.Position, aim)
		if push(t.root, aim, def.knock or 58, def.lift or 0.5, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 58)
		end
	end)
	return 1
end
-- Totem Pole: three spirits wake one by one (frog tongue, bear roar, eagle snatch)
function ItemHandler.totemStep(e, now)
	local p = e.def.place
	local age = now - e.t0
	local c = e.pos + Vector3.new(0, 2, 0)
	if not e.frogDone and age >= (p.frogT or 1) then
		e.frogDone = true
		local best, bd = nil, p.tongueR or 16
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - c).Magnitude
			if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		fxEvent:FireAllClients("totemFrog", e.model, best and best.model)
		if best then
			if e.knocker then KnockTag:tag(best.model, e.knocker) end
			local d = c - best.root.Position
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPTongue"
			bv.MaxForce = Vector3.new(4e4, 2e4, 4e4)
			bv.P = 3000
			bv.Velocity = Vector3.new(d.X, 0, d.Z).Magnitude > 0.5 and Vector3.new(d.X, 0, d.Z).Unit * math.min(50, d.Magnitude * 3) + Vector3.new(0, 6, 0) or Vector3.zero
			bv.Parent = best.root
			Debris:AddItem(bv, 0.45)
			best.model:SetAttribute("LastItemHit", now)
			stats.hits += 1
		end
	end
	if not e.bearDone and age >= (p.bearT or 3) then
		e.bearDone = true
		fxEvent:FireAllClients("totemBear", e.model, e.pos, p.roarR or 10)
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local d = t.root.Position - e.pos
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.roarR or 10) and math.abs(d.Y) < 8 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, Vector3.new(d.X, 0, d.Z), p.roar or 42, p.roarLift or 0.5, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.roar or 42)
				end
			end
		end
	end
	if not e.eagleDone and age >= (p.eagleT or 5) then
		e.eagleDone = true
		local best, bd = nil, -1
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - c).Magnitude
			if dd <= (p.eagleR or 24) and dd > bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		fxEvent:FireAllClients("totemEagle", e.model, best and best.model)
		if best then
			if e.knocker then KnockTag:tag(best.model, e.knocker) end
			for _, n in ipairs({ "SOPItemKnock" }) do local o = best.root:FindFirstChild(n) if o then o:Destroy() end end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPEagle"
			bv.MaxForce = Vector3.new(3e4, 1e5, 3e4)
			bv.P = 4000
			bv.Velocity = Vector3.new(0, p.eagleUp or 90, 0)
			bv.Parent = best.root
			Debris:AddItem(bv, 0.4)
			best.model:SetAttribute("SOPFloatyUntil", now + 3)
			best.model:SetAttribute("SOPFloatyMult", 1.3)
			best.model:SetAttribute("LastItemHit", now)
			stats.hits += 1
		end
	end
end

-- ===== v167 batch Z1 helpers (lead #15) =====
-- Igloo: drops over the nearest enemy, seals them in, then BURSTS (blocks fly out at everyone else; they pop up)
function ItemHandler.iglooFree(e)
	local t = e.victim
	if t and t.model then
		t.model:SetAttribute("SOPIglooUntil", nil)
		local o = t.root and t.root.Parent and t.root:FindFirstChild("SOPIgloo") if o then o:Destroy() end
	end
	e.victim = nil
end
function ItemHandler.iglooStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.4) then return end
	if not e.sealT then
		local best, bd = nil, p.sight or 24
		for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
			local dd = (t.root.Position - e.pos).Magnitude
			if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		if not best then e.noTarget = true e.done = true fxEvent:FireAllClients("iglooMiss", e.model, e.pos) return end
		local g = ItemHandler.groundClear(best.root.Position, 10)
		local c = g and g.Position or (best.root.Position - Vector3.new(0, 3, 0))
		local lk = best.root.CFrame.LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.model:PivotTo(CFrame.lookAt(c, c - f))
		e.pos = c
		e.victim = best
		e.sealT = now
		e.holdAt = best.root.Position
		if e.knocker then KnockTag:tag(best.model, e.knocker) end
		best.model:SetAttribute("SOPIglooUntil", now + (p.seal or 2.5))
		best.model:SetAttribute("LastItemHit", now)
		stats.hits += 1
		fxEvent:FireAllClients("iglooDrop", e.model, best.model, c, p.seal or 2.5)
	end
	local t = e.victim
	if now - e.sealT < (p.seal or 2.5) then
		if t and t.root.Parent then
			local o = t.root:FindFirstChild("SOPIgloo") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPIgloo"
			bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
			bv.P = 5000
			local d = e.holdAt - t.root.Position
			bv.Velocity = d.Magnitude > 0.3 and d * 6 or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, 0.2)
		end
		return
	end
	-- BURST
	e.done = true
	ItemHandler.iglooFree({ victim = t })
	fxEvent:FireAllClients("iglooBurst", e.model, e.pos, p.burstR or 9)
	for _, o in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		if not t or o.model ~= t.model then
			local d = o.root.Position - e.pos
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude <= (p.burstR or 9) and d.Y > -2 and d.Y < 9 then
				if CombatUtil.isProtected(o.model) then
					fxEvent:FireAllClients("block", o.root.Position, o.model)
				elseif push(o.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), p.burst or 42, p.burstLift or 0.6, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, o.root.Position, o.model, e.ownerId, p.burst or 42)
				end
			end
		end
	end
	if t and t.root.Parent and not CombatUtil.isProtected(t.model) then
		local lk = t.root.CFrame.LookVector
		if push(t.root, Vector3.new(lk.X, 0, lk.Z), p.popKnock or 14, p.popLift or 2.2, e.knocker) then
			fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.popKnock or 14)
		end
	end
end
-- Toy Ship: sails straight ahead; every volley its cannons fire out BOTH sides at anyone beside its course
function ItemHandler.shipStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.4) then return end
	local dir = e.dir
	e.rpos = e.rpos or e.pos
	local nxt = e.rpos + dir * (p.speed or 9) * dt
	if not e.falling then
		local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
		if g then nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z) else e.falling = true e.fallT = now e.vy = 0 end
	end
	if e.falling then e.vy = (e.vy or 0) - 70 * dt nxt = nxt + Vector3.new(0, e.vy * dt, 0) end
	e.rpos = nxt
	e.pos = nxt
	local roll = math.sin(now * 3) * math.rad(7)
	e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir) * CFrame.Angles(0, 0, roll))
	if e.falling then return end
	e.nextVolley = e.nextVolley or (e.t0 + (p.armTime or 0.4) + 0.5)
	if now < e.nextVolley then return end
	e.nextVolley = now + (p.every or 0.9)
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local sides = {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - nxt
		local along = d.X * dir.X + d.Z * dir.Z
		local lat = d.X * right.X + d.Z * right.Z
		if math.abs(along) <= (p.span or 5) and math.abs(lat) >= 1 and math.abs(lat) <= (p.side or 14) and d.Y > -2 and d.Y < 8 then
			local s = lat > 0 and 1 or -1
			sides[s] = true
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, right * s, p.knock or 38, p.lift or 0.4, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 38)
			end
		end
	end
	fxEvent:FireAllClients("broadside", e.model, nxt, right, sides[1] == true, sides[-1] == true)
end
-- Windsock: wind blows everyone (not you) within range the way the sock points; it swings round 90 degrees every few seconds
function ItemHandler.windsockStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.5) then return end
	local k = math.floor((now - e.t0 - (p.armTime or 0.5)) / (p.turn or 2.5))
	if k ~= e.k then
		e.k = k
		local f0 = e.dir
		local r0 = Vector3.new(-f0.Z, 0, f0.X)
		local dirs = { r0, -f0, -r0, f0 } -- clockwise from the placer's right
		e.wind = dirs[(k % 4) + 1]
		e.model:PivotTo(CFrame.lookAt(e.pos, e.pos - Vector3.new(0, 1, 0):Cross(e.wind))) -- the sock is the model's -X: point it downwind
		fxEvent:FireAllClients("windsock", e.model, e.pos, e.wind, p.turn or 2.5, p.radius or 40)
	end
	local w = e.wind
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 40) and math.abs(d.Y) < 14 and not CombatUtil.isProtected(t.model) and not t.root:FindFirstChild("SOPItemKnock") then
			local o = t.root:FindFirstChild("SOPWindsock") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPWindsock"
			bv.MaxForce = Vector3.new(p.force or 1400, 0, p.force or 1400)
			bv.P = 1500
			bv.Velocity = w * (p.wind or 15)
			bv.Parent = t.root
			Debris:AddItem(bv, 0.2)
			if e.knocker and not (e.tagged and e.tagged[t.model]) then
				e.tagged = e.tagged or setmetatable({}, { __mode = "k" })
				e.tagged[t.model] = true
				KnockTag:tag(t.model, e.knocker)
			end
		end
	end
end
-- Bonsai: it grows for 10 s; the first enemy to come close gets WHIPPED by a springy branch, harder the longer it grew
function ItemHandler.bonsaiStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.5) then return end
	local a = math.clamp((now - e.t0) / (p.grow or 10), 0, 1)
	local step_ = math.floor(a * 10)
	if step_ ~= e.gstep then
		e.gstep = step_
		if not e.base then local okS, sc = pcall(function() return e.model:GetScale() end) e.base = okS and sc or 1 end
		pcall(function() e.model:ScaleTo(e.base * (1 + (p.growBy or 0.8) * a)) end)
		e.model:PivotTo(CFrame.lookAt(e.pos, e.pos - e.dir))
		fxEvent:FireAllClients("bonsaiGrow", e.model, e.pos, a)
	end
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude <= (p.reach or 4.5) + 1.5 * a and d.Y > -2 and d.Y < 7 then
			e.snapped = true
			local pw = (p.k0 or 20) + ((p.k1 or 72) - (p.k0 or 20)) * a
			fxEvent:FireAllClients("bonsaiSnap", e.model, t.model, e.pos, t.root.Position, a)
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), pw, p.lift or 0.5, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, pw)
			end
			return
		end
	end
end
-- Chopsticks: pinch the enemy in front, lift them up high for a moment, then DUNK them down (shockwave where they land)
function ItemHandler.pluck(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local look = Vector3.new(lk.X, 0, lk.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local best, bd = nil, def.reach or 7
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - root.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude < bd and math.abs(d.Y) < 6 and (f.Magnitude < 1 or f.Unit:Dot(look) > 0.25) then best, bd = t, f.Magnitude end
	end
	if not best or CombatUtil.isProtected(best.model) then
		fxEvent:FireAllClients("pluckMiss", char, root.Position + look * 3)
		if best then fxEvent:FireAllClients("block", best.root.Position, best.model) end
		return 0
	end
	local t = best
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	fxEvent:FireAllClients("pluckGrab", char, t.model, def.hold or 1.0)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local hold = def.hold or 1.0
		while os.clock() - t0 < hold and root.Parent and t.root.Parent and ItemHandler.roundGen == gen do
			if t.root:FindFirstChild("SOPItemKnock") or CombatUtil.isProtected(t.model) then return end
			local l2 = root.CFrame.LookVector
			local f2 = Vector3.new(l2.X, 0, l2.Z)
			f2 = f2.Magnitude > 0.1 and f2.Unit or look
			local goal = root.Position + f2 * (def.front or 3.5) + Vector3.new(0, def.up or 7, 0)
			local dd = goal - t.root.Position
			local o = t.root:FindFirstChild("SOPPluck") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPPluck"
			bv.MaxForce = Vector3.new(5e4, 6e4, 5e4)
			bv.P = 4000
			bv.Velocity = dd.Magnitude > 0.2 and dd.Unit * math.min(60, dd.Magnitude * 10) or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, 0.12)
			task.wait(0.03)
		end
		if not root.Parent or not t.root.Parent or ItemHandler.roundGen ~= gen then return end
		-- DUNK
		local o = t.root:FindFirstChild("SOPPluck") if o then o:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPPluck"
		bv.MaxForce = Vector3.new(3e4, 1e5, 3e4)
		bv.P = 5000
		bv.Velocity = Vector3.new(0, -(def.dunkSpeed or 90), 0)
		bv.Parent = t.root
		Debris:AddItem(bv, 0.5)
		local t1 = os.clock()
		while os.clock() - t1 < 0.5 and t.root.Parent and t.root:FindFirstChild("SOPPluck") do
			local g = ItemHandler.groundClear(t.root.Position, 4)
			if g then break end
			task.wait(0.03)
		end
		local o2 = t.root.Parent and t.root:FindFirstChild("SOPPluck") if o2 then o2:Destroy() end
		if not t.root.Parent or ItemHandler.roundGen ~= gen then return end
		local at = t.root.Position
		fxEvent:FireAllClients("pluckDunk", char, t.model, at, def.slamR or 7)
		for _, o3 in ipairs(CombatUtil.getTargets(char)) do
			if o3.model ~= t.model then
				local d = o3.root.Position - at
				local f = Vector3.new(d.X, 0, d.Z)
				if f.Magnitude <= (def.slamR or 7) and math.abs(d.Y) < 6 then
					if CombatUtil.isProtected(o3.model) then
						fxEvent:FireAllClients("block", o3.root.Position, o3.model)
					elseif push(o3.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), def.slam or 36, def.slamLift or 0.5, knocker) then
						fxEvent:FireAllClients("hit", def.id, o3.root.Position, o3.model, ownerId, def.slam or 36)
					end
				end
			end
		end
		local l3 = root.CFrame.LookVector
		if push(t.root, Vector3.new(l3.X, 0, l3.Z), def.knock or 30, def.lift or 0.9, knocker) then
			fxEvent:FireAllClients("hit", def.id, at, t.model, ownerId, def.knock or 30)
		end
	end)
	return 1
end

-- ===== v168 batch Z2 helpers (lead #15) =====
-- Rotary Phone: a hit on you is FORWARDED to the nearest other enemy (not the one who hit you, unless nobody else is near)
function ItemHandler.forwardHit(model, dir, power, lift, knocker)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
	local best, bd = nil, 40
	for _, t in ipairs(CombatUtil.getTargets(model)) do
		if t.model ~= kc and not CombatUtil.isProtected(t.model) then
			local dd = (t.root.Position - root.Position).Magnitude
			if dd < bd then best, bd = t, dd end
		end
	end
	if not best and kc and typeof(kc) == "Instance" and kc:IsA("Model") then
		local kr = kc:FindFirstChild("HumanoidRootPart")
		if kr and not CombatUtil.isProtected(kc) then best = { model = kc, root = kr } end
	end
	if not best then return false end
	model:SetAttribute("SOPForwardLeft", (model:GetAttribute("SOPForwardLeft") or 1) - 1)
	local ph = ItemHandler.phoneOf and ItemHandler.phoneOf[model]
	fxEvent:FireAllClients("forwarded", model, best.model, root.Position, best.root.Position, ph and ph.model)
	ItemHandler._forwarding = true
	local ok = pcall(push, best.root, dir, power, lift, Players:GetPlayerFromCharacter(model) or model, nil, true)
	ItemHandler._forwarding = false
	return true
end
-- Seesaw: linked to the nearest enemy; every time YOU land a jump, THEY go flying up (higher the farther you fell)
function ItemHandler.seesawStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.4) then return end
	local oroot = e.owner:FindFirstChild("HumanoidRootPart")
	if not oroot then e.noTarget = true return end
	if not e.target then
		local best, bd = nil, p.sight or 30
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - oroot.Position).Magnitude
			if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		if not best then e.noTarget = true fxEvent:FireAllClients("seesawMiss", e.model, e.pos) return end
		e.target = best
		fxEvent:FireAllClients("seesawLink", e.model, e.owner, best.model, (p.life or 8) - (now - e.t0))
	end
	local t = e.target
	if not t.root.Parent then e.noTarget = true return end
	local g = ItemHandler.groundClear(oroot.Position, 4.2)
	if not g then
		if not e.airT then e.airT = now e.topY = oroot.Position.Y end
		e.topY = math.max(e.topY or oroot.Position.Y, oroot.Position.Y)
	elseif e.airT then
		local air = now - e.airT
		local fall = (e.topY or oroot.Position.Y) - oroot.Position.Y
		e.airT = nil
		if air >= (p.minAir or 0.25) and now >= (e.cd or 0) then
			e.cd = now + (p.cd or 0.4)
			local pw = math.clamp((p.base or 30) + fall * (p.perStud or 3), p.base or 30, p.max or 75)
			fxEvent:FireAllClients("seesawTip", e.model, e.owner, t.model, t.root.Position, pw)
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local d = t.root.Position - oroot.Position
				local f = Vector3.new(d.X, 0, d.Z)
				if push(t.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), pw, p.lift or 1.4, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, pw)
				end
			end
		end
	end
end
-- Ladder: TIMBER! it stands up in front of you, then topples forward: everyone under it is PINNED, then flipped up
function ItemHandler.timber(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local look = Vector3.new(lk.X, 0, lk.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local base = root.Position + look * 1.5
	local g0 = ItemHandler.groundClear(base, 8)
	local by = g0 and g0.Position.Y or (root.Position.Y - 3)
	base = Vector3.new(base.X, by, base.Z)
	fxEvent:FireAllClients("timberUp", char, base, look, def.length or 11, def.fall or 0.8)
	local gen = ItemHandler.roundGen
	task.delay(def.fall or 0.8, function()
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		fxEvent:FireAllClients("timberDown", char, base, look, def.length or 11)
		local right = Vector3.new(-look.Z, 0, look.X)
		local pinned = {}
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfBlast(def, char))) do -- v200: walk under it and you're pinned too
			local d = t.root.Position - base
			local along = d.X * look.X + d.Z * look.Z
			local lat = math.abs(d.X * right.X + d.Z * right.Z)
			if along > 0 and along <= (def.length or 11) and lat <= (def.width or 2.2) and d.Y > -2 and d.Y < 6 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				else
					if knocker then KnockTag:tag(t.model, knocker) end
					t.model:SetAttribute("LastItemHit", os.clock())
					stats.hits += 1
					table.insert(pinned, { t = t, at = t.root.Position })
					fxEvent:FireAllClients("pinned", t.model, t.root.Position, def.pin or 1.5)
				end
			end
		end
		if #pinned == 0 then return end
		local t0 = os.clock()
		while os.clock() - t0 < (def.pin or 1.5) and ItemHandler.roundGen == gen do
			for _, pp in ipairs(pinned) do
				local tr = pp.t.root
				if tr.Parent and not pp.free then
					if tr:FindFirstChild("SOPItemKnock") then pp.free = true
					else
						local o = tr:FindFirstChild("SOPPinned") if o then o:Destroy() end
						local bv = Instance.new("BodyVelocity")
						bv.Name = "SOPPinned"
						bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
						bv.P = 5000
						local d = pp.at - tr.Position
						bv.Velocity = d.Magnitude > 0.3 and d * 6 or Vector3.zero
						bv.Parent = tr
						Debris:AddItem(bv, 0.15)
					end
				end
			end
			task.wait(0.05)
		end
		if ItemHandler.roundGen ~= gen then return end
		fxEvent:FireAllClients("timberFlip", char, base, look)
		for _, pp in ipairs(pinned) do
			local tr = pp.t.root
			if tr.Parent and not pp.free then
				local o = tr:FindFirstChild("SOPPinned") if o then o:Destroy() end
				if push(tr, look, def.knock or 26, def.lift or 1.8, knocker) then
					fxEvent:FireAllClients("hit", def.id, tr.Position, pp.t.model, ownerId, def.knock or 26)
				end
			end
		end
	end)
	return 1
end
-- Mop: SWEEP UP: brush everyone in a wide cone in front into one heap ahead; they're stuck in the dust pile for a moment
function ItemHandler.sweepUp(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local look = Vector3.new(lk.X, 0, lk.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local pile = root.Position + look * (def.pileAt or 7)
	local swept = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - root.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude <= (def.range or 11) and math.abs(d.Y) < 6 and (f.Magnitude < 1 or f.Unit:Dot(look) > (def.arcDot or 0.2)) then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				if knocker then KnockTag:tag(t.model, knocker) end
				t.model:SetAttribute("LastItemHit", os.clock())
				stats.hits += 1
				table.insert(swept, t)
			end
		end
	end
	fxEvent:FireAllClients("sweepUp", char, root.Position, look, pile, #swept)
	if #swept == 0 then return 1 end
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local n = #swept
		while os.clock() - t0 < (def.gather or 0.45) + (def.stuck or 1.2) and ItemHandler.roundGen == gen do
			for i2, t in ipairs(swept) do
				local tr = t.root
				if tr.Parent and not tr:FindFirstChild("SOPItemKnock") then
					local ang = (i2 / n) * math.pi * 2
					local spot = pile + Vector3.new(math.cos(ang), 0, math.sin(ang)) * (n > 1 and 1.4 or 0)
					local d = Vector3.new(spot.X - tr.Position.X, 0, spot.Z - tr.Position.Z)
					local o = tr:FindFirstChild("SOPSweep") if o then o:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPSweep"
					bv.MaxForce = Vector3.new(5e4, 0, 5e4)
					bv.P = 4000
					bv.Velocity = d.Magnitude > 0.3 and d.Unit * math.min(40, d.Magnitude * 8) or Vector3.zero
					bv.Parent = tr
					Debris:AddItem(bv, 0.15)
				end
			end
			task.wait(0.05)
		end
	end)
	fxEvent:FireAllClients("dustPile", char, pile, (def.gather or 0.45) + (def.stuck or 1.2))
	return 1
end

-- ===== v169 batch AA1 helpers (lead #15) =====
-- Jukebox: MOSH PIT: enemies near it bounce off EACH OTHER
function ItemHandler.moshStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.5) then return end
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 14) and math.abs(d.Y) < 10 and not CombatUtil.isProtected(t.model) then table.insert(list, t) end
	end
	for a1 = 1, #list do
		for b1 = a1 + 1, #list do
			local A, B = list[a1], list[b1]
			local d = B.root.Position - A.root.Position
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude <= (p.bump or 3.2) and math.abs(d.Y) < 4 and now >= (e.cd[A.model] or 0) and now >= (e.cd[B.model] or 0) then
				e.cd[A.model] = now + (p.cdT or 0.6)
				e.cd[B.model] = now + (p.cdT or 0.6)
				local u = f.Magnitude > 0.1 and f.Unit or Vector3.new(1, 0, 0)
				fxEvent:FireAllClients("moshBump", A.model, B.model, (A.root.Position + B.root.Position) / 2)
				if push(A.root, -u, p.knock or 30, p.lift or 0.35, e.knocker) then fxEvent:FireAllClients("hit", e.def.id, A.root.Position, A.model, e.ownerId, p.knock or 30) end
				if push(B.root, u, p.knock or 30, p.lift or 0.35, e.knocker) then fxEvent:FireAllClients("hit", e.def.id, B.root.Position, B.model, e.ownerId, p.knock or 30) end
			end
		end
	end
end
-- Wishing Well: BOTTOMLESS: the first 3 enemies to come close fall in, then GEYSER out
function ItemHandler.wellStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.5) then return end
	e.inside = e.inside or {}
	e.eaten = e.eaten or 0
	if e.eaten < (p.max or 3) then
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local d = t.root.Position - e.pos
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 3) and d.Y > -1 and d.Y < 6 and not CombatUtil.isProtected(t.model) and (t.model:GetAttribute("SOPWellUntil") or 0) < now then
				e.eaten += 1
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("SOPWellUntil", now + (p.hold or 1.5))
				t.model:SetAttribute("LastItemHit", now)
				stats.hits += 1
				table.insert(e.inside, { t = t, out = now + (p.hold or 1.5) })
				fxEvent:FireAllClients("wellIn", e.model, t.model, e.pos, p.hold or 1.5)
				if e.eaten >= (p.max or 3) then break end
			end
		end
	end
	e.busy = #e.inside > 0
	for k = #e.inside, 1, -1 do
		local w = e.inside[k]
		local tr = w.t.root
		if not tr.Parent then
			table.remove(e.inside, k)
		elseif now < w.out then
			local o = tr:FindFirstChild("SOPWell") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPWell"
			bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
			bv.P = 5000
			local goal = e.pos + Vector3.new(0, 1, 0)
			local d = goal - tr.Position
			bv.Velocity = d.Magnitude > 0.3 and d * 8 or Vector3.zero
			bv.Parent = tr
			Debris:AddItem(bv, 0.2)
		else
			table.remove(e.inside, k)
			w.t.model:SetAttribute("SOPWellUntil", nil)
			local o = tr:FindFirstChild("SOPWell") if o then o:Destroy() end
			local ang = math.random() * math.pi * 2
			local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			fxEvent:FireAllClients("wellOut", e.model, w.t.model, e.pos)
			if push(tr, dir, p.knock or 30, p.lift or 2.4, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, tr.Position, w.t.model, e.ownerId, p.knock or 30)
			end
		end
	end
	e.busy = #e.inside > 0
end
-- Paper Lantern: LIT UP: a lantern floats over the nearest enemy; every hit on them bursts sparks on everyone near them
ItemHandler.litBy = setmetatable({}, { __mode = "k" })
function ItemHandler.lanternOn(char, root, def, knocker, ownerId)
	local best, bd = nil, def.sight or 24
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	if not best then fxEvent:FireAllClients("lanternMiss", char, root.Position) return 0 end
	ItemHandler.litBy[best.model] = { owner = char, knocker = knocker, ownerId = ownerId, def = def }
	best.model:SetAttribute("SOPLitUntil", os.clock() + (def.duration or 8))
	fxEvent:FireAllClients("lanternOn", char, best.model, def.duration or 8)
	return 1
end
function ItemHandler.litBurst(model, targetRoot)
	local L = ItemHandler.litBy[model]
	if not L or not L.owner.Parent then return end
	local def = L.def
	fxEvent:FireAllClients("litBurst", model, targetRoot.Position, def.burstR or 7)
	for _, o in ipairs(CombatUtil.getTargets(L.owner)) do
		if o.model ~= model then
			local d = o.root.Position - targetRoot.Position
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude <= (def.burstR or 7) and math.abs(d.Y) < 6 then
				if CombatUtil.isProtected(o.model) then
					fxEvent:FireAllClients("block", o.root.Position, o.model)
				elseif push(o.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), def.burst or 30, def.burstLift or 0.5, L.knocker) then
					fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, L.ownerId, def.burst or 30)
				end
			end
		end
	end
end
-- Banjo: a twangy string links you to the nearest enemy; anyone ELSE who touches the string gets TWANGED
function ItemHandler.banjoString(char, root, def, knocker, ownerId)
	local best, bd = nil, def.sight or 20
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	if not best then fxEvent:FireAllClients("banjoMiss", char, root.Position) return 0 end
	local tgt = best
	fxEvent:FireAllClients("banjoOn", char, tgt.model, def.duration or 6)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local cd = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < (def.duration or 6) and root.Parent and tgt.root.Parent and ItemHandler.roundGen == gen do
			local a0, b0 = root.Position, tgt.root.Position
			local ab = Vector3.new(b0.X - a0.X, 0, b0.Z - a0.Z)
			local L = ab.Magnitude
			if L > (def.snap or 40) then break end
			if L > 0.5 then
				local u = ab.Unit
				for _, o in ipairs(CombatUtil.getTargets(char)) do
					if o.model ~= tgt.model and os.clock() >= (cd[o.model] or 0) then
						local ap = Vector3.new(o.root.Position.X - a0.X, 0, o.root.Position.Z - a0.Z)
						local s = ap:Dot(u)
						local dy = o.root.Position.Y - (a0.Y + (b0.Y - a0.Y) * math.clamp(s / L, 0, 1))
						if s > 0.5 and s < L - 0.5 and math.abs(dy) < 3.5 then
							local perp = ap - u * s
							if perp.Magnitude <= (def.width or 1.4) then
								cd[o.model] = os.clock() + 0.8
								local away = perp.Magnitude > 0.05 and perp.Unit or Vector3.new(-u.Z, 0, u.X)
								fxEvent:FireAllClients("twang", char, tgt.model, o.root.Position)
								if CombatUtil.isProtected(o.model) then
									fxEvent:FireAllClients("block", o.root.Position, o.model)
								elseif push(o.root, away, def.knock or 34, def.lift or 0.5, knocker) then
									fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, ownerId, def.knock or 34)
								end
							end
						end
					end
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("banjoOff", char, tgt.model)
	end)
	return 1
end
-- Kayak Paddle: ESKIMO ROLL: dash sideways, untouchable, splashing anyone you roll through
function ItemHandler.kayakRoll(char, root, def, knocker, ownerId)
	local v = root.AssemblyLinearVelocity
	local mv = Vector3.new(v.X, 0, v.Z)
	local dir
	if mv.Magnitude > 4 then dir = mv.Unit else
		local lk = root.CFrame.LookVector
		dir = Vector3.new(lk.Z, 0, -lk.X) -- your left
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(-1, 0, 0)
	end
	local T = def.rollTime or 0.28
	char:SetAttribute("SOPRollUntil", os.clock() + T + 0.2)
	fxEvent:FireAllClients("kayakRoll", char, root.Position, dir, T)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local hit = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < T and root.Parent and ItemHandler.roundGen == gen do
			local o = root:FindFirstChild("SOPKayak") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPKayak"
			bv.MaxForce = Vector3.new(4e4, 0, 4e4)
			bv.P = 4000
			bv.Velocity = dir * ((def.dist or 11) / T)
			bv.Parent = root
			Debris:AddItem(bv, 0.1)
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if not hit[t.model] and (t.root.Position - root.Position).Magnitude <= (def.splashR or 3.2) then
					hit[t.model] = true
					fxEvent:FireAllClients("kayakSplash", char, t.model, t.root.Position)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, dir, def.knock or 26, def.lift or 0.5, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 26)
					end
				end
			end
			task.wait(0.03)
		end
		local o = root.Parent and root:FindFirstChild("SOPKayak") if o then o:Destroy() end
	end)
	return 1
end

-- ===== v170 batch AA2 helpers (lead #15) =====
-- Snow Cone: SNOWBALL EFFECT: a snowball rolls ahead, scooping up every enemy it meets and growing; then it BURSTS
function ItemHandler.snowballEffect(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local look = Vector3.new(lk.X, 0, lk.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local pos = root.Position + look * 3
	local g0 = ItemHandler.groundClear(pos + Vector3.new(0, 2, 0), 9)
	pos = Vector3.new(pos.X, g0 and g0.Position.Y or (root.Position.Y - 3), pos.Z)
	fxEvent:FireAllClients("snowballStart", char, pos, look)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local last = t0
		local riders = {}
		local got = setmetatable({}, { __mode = "k" })
		local vy, falling = 0, false
		local lastFx = 0
		local r = def.r0 or 1.5
		while os.clock() - t0 < (def.life or 3) and ItemHandler.roundGen == gen do
			local now = os.clock()
			local dt = math.min(0.2, now - last)
			last = now
			local nxt = pos + look * (def.speed or 16) * dt
			if not falling then
				local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
				if g then nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z) else falling = true end
			end
			if falling then vy -= 70 * dt nxt += Vector3.new(0, vy * dt, 0) end
			pos = nxt
			r = (def.r0 or 1.5) + (def.grow or 0.8) * #riders
			local c = pos + Vector3.new(0, r, 0)
			if not falling then
				for _, t in ipairs(CombatUtil.getTargets(char)) do
					if not got[t.model] and (t.root.Position - c).Magnitude <= r + 1.8 and not CombatUtil.isProtected(t.model) then
						got[t.model] = true
						table.insert(riders, t)
						if knocker then KnockTag:tag(t.model, knocker) end
						t.model:SetAttribute("LastItemHit", now)
						stats.hits += 1
						fxEvent:FireAllClients("snowballGot", char, t.model, c)
					end
				end
			end
			for k, t in ipairs(riders) do
				local tr = t.root
				if tr.Parent and not CombatUtil.isProtected(t.model) then
					local ang = now * 6 + k * 2.1
					local goal = c + Vector3.new(math.cos(ang) * r * 0.5, math.sin(ang) * r * 0.4, math.sin(ang) * r * 0.5)
					local d = goal - tr.Position
					local o = tr:FindFirstChild("SOPSnowball") if o then o:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPSnowball"
					bv.MaxForce = Vector3.new(6e4, 6e4, 6e4)
					bv.P = 4000
					bv.Velocity = look * (def.speed or 16) + (d.Magnitude > 0.3 and d * 6 or Vector3.zero) + Vector3.new(0, falling and vy or 0, 0)
					bv.Parent = tr
					Debris:AddItem(bv, 0.15)
				end
			end
			if now - (lastFx or 0) >= 0.12 then lastFx = now fxEvent:FireAllClients("snowballAt", char, c, r) end
			if falling and os.clock() - t0 > (def.life or 3) - 0.1 then break end
			task.wait(0.05)
		end
		if ItemHandler.roundGen ~= gen then return end
		local c = pos + Vector3.new(0, r, 0)
		fxEvent:FireAllClients("snowballBurst", char, c, r)
		for _, t in ipairs(riders) do
			local tr = t.root
			if tr.Parent then
				local o = tr:FindFirstChild("SOPSnowball") if o then o:Destroy() end
				if not falling then
					local d = tr.Position - c
					local f = Vector3.new(d.X, 0, d.Z)
					if push(tr, f.Magnitude > 0.2 and f or look, def.knock or 44, def.lift or 0.8, knocker) then
						fxEvent:FireAllClients("hit", def.id, tr.Position, t.model, ownerId, def.knock or 44)
					end
				end
			end
		end
		-- v200 self-affect: the BURST catches the one who rolled it too, if they're standing in it (they're never scooped up)
		local orr = def.selfAffect == "blast" and not falling and char and char.Parent and char:FindFirstChild("HumanoidRootPart")
		local ohum = orr and char:FindFirstChildOfClass("Humanoid")
		if orr and ohum and ohum.Health > 0 then
			local d = orr.Position - c
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude <= r + 3 and math.abs(d.Y) < r + 5 then
				if CombatUtil.isProtected(char) then
					fxEvent:FireAllClients("block", orr.Position, char)
				elseif push(orr, f.Magnitude > 0.2 and f or look, def.knock or 44, def.lift or 0.8, nil) then
					fxEvent:FireAllClients("hit", def.id, orr.Position, char, 0, def.knock or 44)
				end
			end
		end
	end)
	return 1
end
-- Traffic Light: GREEN = enemies near it are forced to GO (forward), RED = forced to STOP dead
ItemHandler._TRAFFIC_ON = { TrafficLight_Red = Color3.fromRGB(255, 50, 40), TrafficLight_Yellow = Color3.fromRGB(255, 210, 40), TrafficLight_Green = Color3.fromRGB(60, 230, 90) }
function ItemHandler.trafficStep(e, now)
	local p = e.def.place
	local age = now - e.t0 - (p.armTime or 0.4)
	if age < 0 then return end
	local G, Y, Rd = p.green or 2, p.yellow or 0.8, p.red or 1.5
	local cyc = G + Y + Rd
	local ph = age % cyc
	local phase = ph < G and "green" or (ph < G + Y and "yellow" or "red")
	if phase ~= e.phase then
		e.phase = phase
		for _, q in ipairs(e.model:GetDescendants()) do
			if q:IsA("BasePart") and ItemHandler._TRAFFIC_ON[q.Name] then
				local on = (q.Name == "TrafficLight_Red" and phase == "red") or (q.Name == "TrafficLight_Yellow" and phase == "yellow") or (q.Name == "TrafficLight_Green" and phase == "green")
				q.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
				q.Color = on and ItemHandler._TRAFFIC_ON[q.Name] or ItemHandler._TRAFFIC_ON[q.Name]:Lerp(Color3.new(0.1, 0.1, 0.1), 0.75)
			end
		end
		fxEvent:FireAllClients("traffic", e.model, e.pos, phase, p.radius or 18)
	end
	if phase == "yellow" then return end
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 18) and math.abs(d.Y) < 12 and not CombatUtil.isProtected(t.model) and not t.root:FindFirstChild("SOPItemKnock") then
			local o = t.root:FindFirstChild("SOPTraffic") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPTraffic"
			bv.P = 3000
			if phase == "green" then
				local lk = t.root.CFrame.LookVector
				local f = Vector3.new(lk.X, 0, lk.Z)
				f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
				bv.MaxForce = Vector3.new(2e4, 0, 2e4)
				bv.Velocity = f * (p.go or 24)
			else
				bv.MaxForce = Vector3.new(4e4, 0, 4e4)
				bv.Velocity = Vector3.zero
			end
			bv.Parent = t.root
			Debris:AddItem(bv, 0.2)
			if e.knocker and not (e.tagged and e.tagged[t.model]) then
				e.tagged = e.tagged or setmetatable({}, { __mode = "k" })
				e.tagged[t.model] = true
				KnockTag:tag(t.model, e.knocker)
			end
		end
	end
end
-- Croquet Mallet: ROQUET: whack the enemy in front; whoever they fly into gets knocked on too, like billiard balls
function ItemHandler.roquet(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local look = Vector3.new(lk.X, 0, lk.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local best, bd = nil, def.range or 6.5
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - root.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude < bd and math.abs(d.Y) < 5 and (f.Magnitude < 1 or f.Unit:Dot(look) > 0.3) then best, bd = t, f.Magnitude end
	end
	fxEvent:FireAllClients("roquetSwing", char, root.Position + look * 2.5, look)
	if not best then return 1 end
	if CombatUtil.isProtected(best.model) then fxEvent:FireAllClients("block", best.root.Position, best.model) return 1 end
	if not push(best.root, look, def.knock or 44, def.lift or 0.3, knocker) then return 1 end
	fxEvent:FireAllClients("hit", def.id, best.root.Position, best.model, ownerId, def.knock or 44)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local ball = best
		local power = def.knock or 44
		local done = setmetatable({ [best.model] = true }, { __mode = "k" })
		local links = 0
		local t0 = os.clock()
		while links < (def.links or 4) and os.clock() - t0 < (def.track or 1.2) and ItemHandler.roundGen == gen and ball.root.Parent do
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if not done[t.model] and (t.root.Position - ball.root.Position).Magnitude <= (def.clack or 3.2) then
					done[t.model] = true
					links += 1
					power *= (def.keep or 0.85)
					local v = ball.root.AssemblyLinearVelocity
					local dir = Vector3.new(v.X, 0, v.Z)
					local d2 = t.root.Position - ball.root.Position
					local f2 = Vector3.new(d2.X, 0, d2.Z)
					dir = f2.Magnitude > 0.2 and (f2.Unit + (dir.Magnitude > 1 and dir.Unit or look)).Unit or look
					fxEvent:FireAllClients("roquetClack", ball.model, t.model, (ball.root.Position + t.root.Position) / 2, links)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, dir, power, def.lift or 0.3, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, power)
						ball = t
						t0 = os.clock()
					end
					break
				end
			end
			task.wait(0.03)
		end
	end)
	return 1
end
-- Fortune Cookie: their future is written: an arrow over their head, and 3 s later they're flung exactly that way
function ItemHandler.fortune(char, root, def, knocker, ownerId)
	local best, bd = nil, def.sight or 26
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	if not best then fxEvent:FireAllClients("fortuneMiss", char, root.Position) return 0 end
	local dirs = { Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0) }
	local dir = dirs[math.random(1, 4)]
	local t = best
	if knocker then KnockTag:tag(t.model, knocker) end
	fxEvent:FireAllClients("fortuneTold", char, t.model, dir, def.delay or 3)
	local gen = ItemHandler.roundGen
	task.delay(def.delay or 3, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		fxEvent:FireAllClients("fortuneCome", t.model, t.root.Position, dir)
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		elseif push(t.root, dir, def.knock or 52, def.lift or 0.5, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 52)
		end
	end)
	return 1
end
-- Metronome: its arm becomes a giant pendulum that swings back and forth in front of it, swatting whoever is in the way
function ItemHandler.metronomeStep(e, now)
	local p = e.def.place
	local age = now - e.t0 - (p.armTime or 0.5)
	if age < 0 then return end
	local A = math.rad(p.arc or 70)
	local w = math.pi * 2 / (p.period or 1.6)
	local ang = A * math.sin(age * w)
	local angV = A * w * math.cos(age * w)
	local f = e.dir -- the pendulum swings out AWAY from the placer
	local right = Vector3.new(-f.Z, 0, f.X)
	local armDir = (f * math.cos(ang) + right * math.sin(ang))
	local swingDir = (right * math.cos(ang) - f * math.sin(ang)) * (angV >= 0 and 1 or -1)
	e.armDir = armDir
	if not e.announced then e.announced = true fxEvent:FireAllClients("metronomeOn", e.model, e.pos, f, p.arc or 70, p.period or 1.6, p.R or 11, (p.life or 8) - (p.armTime or 0.5)) end
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	local tickN = math.floor(age * 2 / (p.period or 1.6))
	if tickN ~= e.tickN then e.tickN = tickN fxEvent:FireAllClients("metronomeTick", e.model, e.pos + armDir * (p.R or 11) * 0.6) end
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local dist = fl.Magnitude
		if dist > 1 and dist <= (p.R or 11) and d.Y > -2 and d.Y < 7 and now >= (e.cd[t.model] or 0) then
			local u = fl.Unit
			local side = u:Dot(Vector3.new(-armDir.Z, 0, armDir.X))
			if u:Dot(armDir) > 0 and math.abs(side) * dist <= (p.width or 1.8) then
				e.cd[t.model] = now + (p.cdT or 0.8)
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, swingDir, p.knock or 40, p.lift or 0.4, e.knocker) then
````
