--!strict
-- ItemPlacedStep (ModuleScript, ServerScriptService/ItemSystem/ItemPlacedStep)
-- Verbatim extraction of the v114 placed-kinds step loop from ItemHandler.server.lua
-- (lines 4065-4293): decoy, cannon, jack-in-the-box, slippery patch, tornado, pinata,
-- cloud, boombox, trampoline. Runs beside the placed lifecycle in ItemPlaced at a
-- 0.05s cadence (20Hz) on RunService.Heartbeat. Dependencies injected via init();
-- ItemHandler keeps thin shims during the port. Only one copy may run: the heartbeat
-- connect lives in startStep(), not module scope.

local ItemPlacedStep = {}
local deps = nil
local extraAcc = 0

-- Verbatim moveModel (lines 4071-4075).
local function moveModel(m, cf0, cf1)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.CFrame = cf1 * cf0:ToObjectSpace(p.CFrame) end
	end
end

-- Verbatim decoyPop (lines 4066-4070).
local function decoyPop(e)
	deps.ItemPlaced.removePlaced(e, 0)
	deps.blast(e.def.id, e.def.place, e.pos + Vector3.new(0, 2.5, 0), deps.CombatUtil.selfEx(e), e.knocker, e.ownerId, nil)
	deps.fxEvent:FireAllClients("decoyPop", e.pos + Vector3.new(0, 2.5, 0))
end

-- Verbatim stepExtra (lines 4077-4291), placed-list access routed through ItemPlaced.
local function stepExtra(dt)
	extraAcc += dt
	if extraAcc < 0.05 then return end
	extraAcc = 0
	local now = os.clock()
	local placed = deps.ItemPlaced.placed()
	for i = #placed, 1, -1 do
		local e = placed[i]
		local p = e.def.place
		if e.dead or not e.model.Parent then
			-- stepPlaced tidies the list
		elseif e.kind == "decoy" then
			if now - e.t0 >= (p.life or 8) then
				decoyPop(e)
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(deps.CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), e.owner, p.trigger or 5)) do
					decoyPop(e)
					break
				end
			end
		elseif e.kind == "cannon" then
			e.shots = e.shots or 0
			e.nextShot = e.nextShot or (e.t0 + (p.armTime or 0.9))
			local ownerGone = not (e.owner and e.owner.Parent) or not (e.owner:FindFirstChildOfClass("Humanoid") and e.owner:FindFirstChildOfClass("Humanoid").Health > 0)
			if ownerGone or e.shots >= (p.shots or 3) or now - e.t0 > (p.life or 7.5) then -- v116: a dead owner's cannon stops (it'd aim at their respawn)
				deps.ItemPlaced.removePlaced(e, 0.6)
				deps.fxEvent:FireAllClients("cannonDone", e.model)
			elseif now >= e.nextShot then
				local muzzleLocal = CFrame.new(0, 1.18, -1.35)
				local best, bd = nil, p.range or 110
				for _, t in ipairs(deps.CombatUtil.getTargets(deps.CombatUtil.selfEx(e))) do
					local dd = (t.root.Position - e.pos).Magnitude
					if dd < bd and dd > 4 and not (t.player and e.ownerId ~= 0 and t.player.UserId == e.ownerId) then best, bd = t, dd end
				end
				if best then
					e.nextShot = now + (p.interval or 1.8)
					local proj = e.def.proj
					local speed = proj.speedMax or 92
					local aim = best.root.Position
					local v = best.root.AssemblyLinearVelocity
					aim += Vector3.new(v.X, 0, v.Z) * math.clamp(bd / speed, 0, 1.2) * 0.6 -- leads a little
					local flat = Vector3.new(aim.X - e.pos.X, 0, aim.Z - e.pos.Z)
					if flat.Magnitude > 0.5 then
						local cf1 = CFrame.lookAt(e.pos, e.pos + flat.Unit)
						e.cf = e.cf or CFrame.lookAt(e.pos, e.pos + e.dir)
						moveModel(e.model, e.cf, cf1)
						e.cf = cf1
					end
					local muzzle = (e.cf or CFrame.new(e.pos)) * muzzleLocal
					local dir = deps.Ballistics.solve(muzzle.Position, aim, speed, proj.gravity, false)
					if dir then
						dir = deps.Ballistics.jitter(dir, (math.random() - 0.5) * 3, (math.random() - 0.5) * 2)
						local launched = deps.launch(e.def, e.owner, e.knocker, e.ownerId, muzzle.Position, dir, 1, 0)
						if launched then
							e.shots += 1
							deps.fxEvent:FireAllClients("cannon", e.model, muzzle.Position, dir)
						end
					end
				else
					e.nextShot = now + 0.3
				end
			end
		elseif e.kind == "jack" then -- v117 Jack-in-the-Box: punches whoever walks in front of it
			e.punches = e.punches or 0
			if now - e.t0 > (p.life or 20) or e.punches >= (p.punches or 3) then
				deps.ItemPlaced.removePlaced(e, 0.5)
			elseif now - e.t0 >= (p.armTime or 0.6) and now >= (e.rearmAt or 0) then
				for _, t in ipairs(deps.CombatUtil.inRadius(e.pos, deps.CombatUtil.selfEx(e), (p.reach or 7) + 3)) do
					local d = t.root.Position - e.pos
					local fwd = d:Dot(e.dir)
					local side = (Vector3.new(d.X, 0, d.Z) - e.dir * fwd).Magnitude
					if fwd > 0.5 and fwd <= (p.reach or 7) and side <= (p.width or 3.5) and d.Y > -1 and d.Y < 6 then
						e.punches += 1
						e.rearmAt = now + (p.rearm or 1.2)
						deps.fxEvent:FireAllClients("jack", e.model, e.dir, t.model)
						if deps.CombatUtil.isProtected(t.model) then
							deps.fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif deps.push(t.root, e.dir, p.knock or 48, p.lift or 0.4, e.knocker) then
							deps.fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 48)
						end
						break
					end
				end
			end
		elseif e.kind == "icefloor" then -- v117 Slippery Potion patch: keep sliding the way you were going
			local pp = e.def.proj
			if now - e.t0 > (pp.iceTime or 8) then
				deps.ItemPlaced.removePlaced(e, 0.6)
				deps.fxEvent:FireAllClients("iceGone", e.model)
			else
				e.slide = e.slide or {}
				local R = pp.iceRadius or 3.2
				for _, t in ipairs(deps.CombatUtil.inRadius(e.pos, nil, R + 4)) do
					local d = t.root.Position - e.pos
					local on = Vector3.new(d.X, 0, d.Z).Magnitude <= R and d.Y > -0.5 and d.Y < 4.5
					local bv = t.root:FindFirstChild("SOPIceSlide")
					if on and not t.root:FindFirstChild("SOPItemKnock") then
						local v = t.root.AssemblyLinearVelocity
						local hv = Vector3.new(v.X, 0, v.Z)
						local s = e.slide[t.model]
						if not s then
							-- first touch: whatever way you were moving (or facing), you're going that way now
							local dir = hv.Magnitude > 2 and hv.Unit or Vector3.new(t.root.CFrame.LookVector.X, 0, t.root.CFrame.LookVector.Z).Unit
							s = { v = dir * math.max(hv.Magnitude, 18) }
							e.slide[t.model] = s
							deps.fxEvent:FireAllClients("slip", t.model)
						end
						-- barely steer: 10% of your own movement blends in each tick
						if hv.Magnitude > 1 then s.v = s.v:Lerp(hv.Unit * s.v.Magnitude, 0.1) end
						if not bv then
							bv = Instance.new("BodyVelocity")
							bv.Name = "SOPIceSlide"
							bv.MaxForce = Vector3.new(2.5e4, 0, 2.5e4)
							bv.P = 2000
							bv.Parent = t.root
							deps.Debris:AddItem(bv, 0.3) -- short-lived and re-made while you're on the ice: nothing lingers if the patch goes
						end
						bv.Velocity = s.v
					else
						if bv then bv:Destroy() end
						if not on then e.slide[t.model] = nil end
					end
				end
			end
		elseif e.kind == "tornado" then -- v118 Tornado: wanders forward, flings anyone it touches
			if now - e.t0 > (p.life or 6) then
				deps.ItemPlaced.removePlaced(e, 0.4)
				deps.fxEvent:FireAllClients("tornadoGone", e.model)
			else
				e.cf = e.cf or CFrame.new(e.pos)
				local wob = math.sin((now - e.t0) * 1.7) * 0.6
				local dir = (e.dir + Vector3.new(e.dir.Z, 0, -e.dir.X) * wob).Unit
				local np = e.pos + dir * (p.speed or 7) * 0.05
				local cf1 = CFrame.new(np) * CFrame.Angles(0, (now - e.t0) * 9, 0)
				moveModel(e.model, e.cf, cf1)
				e.cf = cf1
				e.pos = np
				for _, t in ipairs(deps.CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), nil, (p.radius or 4.5) + 2)) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 4.5) and d.Y > -2 and d.Y < 8 and (e.cool[t.model] or 0) < now then
						e.cool[t.model] = now + 1.2
						if deps.CombatUtil.isProtected(t.model) then -- v200: the owner's own Shield blocks their Tornado too
							deps.fxEvent:FireAllClients("block", t.root.Position, t.model)
						else
							local fl = Vector3.new(d.X, 0, d.Z)
							if fl.Magnitude < 0.3 then fl = dir end
							local side = Vector3.new(-fl.Z, 0, fl.X) -- spun out sideways as well as away
							if deps.push(t.root, fl.Unit + side.Unit * 0.6, p.knock or 44, p.lift or 1.1, t.model ~= e.owner and e.knocker or nil) then
								deps.fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 44)
							end
						end
					end
				end
			end
		elseif e.kind == "pinata" then -- v116 Pinata
			if now - e.t0 >= (p.fuse or 1.6) then deps.pinataBurst(e) end
		elseif e.kind == "cloud" then -- v115 Cloud Jar
			if now - e.t0 > (p.life or 7) then
				local f = e.model:FindFirstChild("CloudFloor")
				if f then f:Destroy() end
				deps.ItemPlaced.removePlaced(e, 0.6)
				deps.fxEvent:FireAllClients("cloudGone", e.model)
			end
		elseif e.kind == "boombox" then -- v122 Boombox: every beat makes everyone near it (not the owner) HOP and stumble out
			e.beats = e.beats or 0
			if e.beats >= (p.beats or 4) then
				deps.fxEvent:FireAllClients("boomboxGone", e.pos, e.model)
				deps.ItemPlaced.removePlaced(e, 0.4)
			elseif now - e.t0 >= (p.first or 0.8) + e.beats * (p.every or 1.5) then
				e.beats += 1
				for _, t in ipairs(deps.CombatUtil.inRadius(e.pos, deps.CombatUtil.selfEx(e), (p.radius or 13) + 3)) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 13) and math.abs(d.Y) < 8 then
						if deps.CombatUtil.isProtected(t.model) then
							deps.fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif deps.push(t.root, d, p.knock or 14, p.lift or 2.4, e.knocker) then
							deps.fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 14)
						end
					end
				end
				deps.fxEvent:FireAllClients("beat", e.pos, e.model, e.beats, p.radius or 13)
			end
		elseif e.kind == "tramp" then
			if now - e.t0 > (p.life or 20) then
				deps.ItemPlaced.removePlaced(e)
			elseif now - e.t0 >= (p.armTime or 0.4) then
				e.combo = e.combo or {}
				for _, t in ipairs(deps.CombatUtil.inRadius(e.pos, nil, (p.radius or 2) + 5)) do
					local d = t.root.Position - e.pos
					local vy = t.root.AssemblyLinearVelocity.Y
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2) and d.Y > -0.5 and d.Y < 4.6 and vy < 4
						and (e.cool[t.model] or 0) < now then
						e.cool[t.model] = now + 0.45
						local c = e.combo[t.model]
						local n = (c and now - c.t < (p.combo or 1.6)) and math.min(c.n + 1, #(p.bounce or { 70 })) or 1
						e.combo[t.model] = { n = n, t = now }
						for _, nm in ipairs({ "SOPTrampUp", "SOPBalloonFall" }) do local o = t.root:FindFirstChild(nm) if o then o:Destroy() end end
						local up = Instance.new("BodyVelocity")
						up.Name = "SOPTrampUp"
						up.MaxForce = Vector3.new(0, 1e5, 0) -- straight up: your sideways speed carries on
						up.Velocity = Vector3.new(0, (p.bounce or { 70 })[n], 0)
						up.P = 3000
						up.Parent = t.root
						deps.Debris:AddItem(up, 0.14)
						if t.model ~= e.owner and e.knocker then deps.KnockTag:tag(t.model, e.knocker) end -- v229: bounced by an enemy's trampoline = their hit (attribution only, like the Jump Pad)
						t.model:SetAttribute("LastPadLaunch", os.clock())
						deps.fxEvent:FireAllClients("tramp", e.def.id, e.pos, t.model, e.model, n)
					end
				end
			end
		end
	end
end

function ItemPlacedStep.init(d)
	deps = d -- { ItemPlaced, fxEvent, CombatUtil, blast, Ballistics, launch, push, KnockTag, Debris, pinataBurst }
	return ItemPlacedStep
end

function ItemPlacedStep.startStep()
	deps.RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(stepExtra, dt)
		if not ok then warn("[ItemPlacedStep] placed v114 step: " .. tostring(err)) end
	end)
	return ItemPlacedStep
end

return ItemPlacedStep
