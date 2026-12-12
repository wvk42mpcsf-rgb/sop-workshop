--!strict
-- ItemStatusFX (ModuleScript, ServerScriptService/ItemSystem/ItemStatusFX)
-- Pilot extraction from ItemHandler.server.lua lines 4294-4424 (v115 batch G1 helpers).
-- Behavior-preserving: the bodies are the original code; the monolith-level globals
-- (fxEvent, CombatUtil, placed, removePlaced, placedFolder, RS, RunService) are injected
-- once via init() so this module stays testable and the split is reversible.
-- ItemHandler keeps thin shims (ItemHandler.freezeOn = ItemStatusFX.freezeOn, ...) during the port.

local ItemStatusFX = {}
local deps = nil

function ItemStatusFX.init(d)
	deps = d -- { fxEvent, CombatUtil, placed, removePlaced, placedFolder, RunService, Workspace, RS, push, KnockTag, Debris }
	bees = {}
	ghosts = {}
	return ItemStatusFX
end

local freezeTok -- weak map, from the original

-- Freeze Ray: frozen solid (no moving, jumping or items); the next hit shatters the ice for extra knockback (push()).
-- Verbatim from ItemHandler.server.lua freezeOn (v115 batch G1), deps injected.
function ItemStatusFX.freezeOn(model, def)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local r = model:FindFirstChild("HumanoidRootPart")
	if not hum or not r then return end
	if (model:GetAttribute("SOPFreezeGraceUntil") or 0) > os.clock() then return "grace" end -- v732: just-shattered fighters get a short grace; the shooter keeps the charge
	local dur = def.duration or 1.5
	if (model:GetAttribute("SOPWetUntil") or 0) > os.clock() then dur = dur * 2 end -- v128: soaked people freeze solid for twice as long
	local tok = {}
	freezeTok[model] = tok
	deps.CombatUtil.setMod(hum, "item_freeze", { freeze = true, noJump = true, noExtend = true }, dur)
	model:SetAttribute("SOPFrozenUntil", os.clock() + dur)
	model:SetAttribute("SOPShatter", def.shatter or 1.4)
	pcall(function() local v = r.AssemblyLinearVelocity r.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 0), 0) end)
	deps.fxEvent:FireAllClients("freeze", model, dur)
	task.delay(dur, function()
		if freezeTok[model] ~= tok then return end
		freezeTok[model] = nil
		if model.Parent and (model:GetAttribute("SOPFrozenUntil") or 0) > 0 then
			model:SetAttribute("SOPFrozenUntil", nil)
			deps.fxEvent:FireAllClients("thaw", model)
		end
	end)
end

-- Honey Pot: sticky hands, no items for a few seconds (perform() refuses). Verbatim honeyOn.
function ItemStatusFX.honeyOn(model, dur)
	model:SetAttribute("SOPHoneyUntil", os.clock() + dur)
	deps.fxEvent:FireAllClients("honey", model, dur)
end

-- Hourglass trail: where everyone was over the last 5 seconds (5 Hz), sampled 0.2s. Verbatim trail loop.
local trail -- [model] = { {t, cf}, ... } oldest first
local trailAcc = 0

function ItemStatusFX.startTrail()
	trail = setmetatable({}, { __mode = "k" })
	freezeTok = setmetatable({}, { __mode = "k" })
	deps.RunService.Heartbeat:Connect(function(dt)
		trailAcc += dt
		if trailAcc < 0.2 then return end
		trailAcc = 0
		local now = os.clock()
		local ok = pcall(function()
			for _, e in ipairs(deps.CombatUtil.getTargets(nil)) do
				local list = trail[e.model]
				if not list then list = {} trail[e.model] = list end
				table.insert(list, { t = now, cf = e.root.CFrame })
				while #list > 0 and now - list[1].t > 5 do table.remove(list, 1) end
			end
		end)
		if not ok then table.clear(trail) end
	end)
end

-- Hourglass rewind. Verbatim rewindTo, deps injected.
function ItemStatusFX.rewindTo(char, root, def)
	local list = trail[char]
	if not list or #list == 0 then return false end
	local want = os.clock() - (def.rewind or 3)
	local pick = list[1]
	for _, s in ipairs(list) do if s.t <= want then pick = s else break end end
	local from = root.Position
	for _, n in ipairs({ "SOPItemKnock", "SOPPadUp", "SOPPadFwd", "SOPGrapple", "SOPBubble", "SOPGravPull", "SOPLasso", "SOPTrampUp", "SOPBalloonFall" }) do
		local o = root:FindFirstChild(n)
		if o then o:Destroy() end
	end
	local p = pick.cf.Position + Vector3.new(0, 0.3, 0)
	local look = Vector3.new(pick.cf.LookVector.X, 0, pick.cf.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	root.CFrame = CFrame.lookAt(p, p + look.Unit)
	pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	char:SetAttribute("LastTeleport", os.clock())
	table.clear(list) -- no double rewinds into the same past
	deps.fxEvent:FireAllClients("rewind", char, from, p)
	return true
end

ItemStatusFX.trail = function() return trail end

-- ---------- v118 batch H2: bees / spiked shell / fear (verbatim, deps injected) ----------
-- Note: these live in ItemStatusFX so the status FX all share one module; the bee
-- heartbeat below replaces the monolith's own Heartbeat connection at port time
-- (only one copy may run - see ITEM-SPLIT-PLAN.md step 2).

local bees -- bee + spiked-shell entries, one system (v131: the shell IS a bee that hunts the farthest)
ItemStatusFX.beesTable = function() return bees end

-- Verbatim beesOut (lines 4658-4682), deps injected (RS, placedFolder, fxEvent).
function ItemStatusFX.beesOut(char, root, def, knocker, ownerId)
	local assets = deps.RS:FindFirstChild("ItemSystem") and deps.RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("Bee")
	for i = 1, (def.bees or 3) do
		local a = (i / (def.bees or 3)) * math.pi * 2
		local p0 = root.Position + Vector3.new(math.cos(a) * 1.5, 2.5, math.sin(a) * 1.5)
		local m
		if tpl then
			m = tpl:Clone()
			for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
			pcall(function() m:ScaleTo(1.6) end)
		else
			m = Instance.new("Model")
			local p = Instance.new("Part") p.Size = Vector3.new(0.5, 0.5, 0.8) p.Color = Color3.fromRGB(250, 200, 40) p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Parent = m
			m.PrimaryPart = p
		end
		m.Name = "SOPBee"
		m:PivotTo(CFrame.new(p0))
		m.Parent = deps.placedFolder
		table.insert(bees, { model = m, pos = p0, vel = Vector3.new(math.cos(a), 1, math.sin(a)) * 12, owner = char, knocker = knocker, ownerId = ownerId,
			def = def, t0 = os.clock(), wob = math.random() * 6 })
	end
	deps.fxEvent:FireAllClients("bees", char)
end

-- Verbatim shellOut (lines 4683-4707), deps injected.
function ItemStatusFX.shellOut(char, root, def, knocker, ownerId)
	local assets = deps.RS:FindFirstChild("ItemSystem") and deps.RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("SpikedShell")
	local p0 = root.Position + root.CFrame.LookVector * 2 + Vector3.new(0, 0.5, 0)
	local m
	if tpl then
		m = tpl:Clone()
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
		pcall(function() m:ScaleTo(2.2) end)
	else
		m = Instance.new("Model")
		local p = Instance.new("Part") p.Size = Vector3.new(2, 1, 2) p.Color = Color3.fromRGB(60, 90, 200) p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Parent = m
		m.PrimaryPart = p
	end
	m.Name = "SOPShell"
	m:PivotTo(CFrame.new(p0))
	m.Parent = deps.placedFolder
	local b = { model = m, pos = p0, vel = root.CFrame.LookVector * 20 + Vector3.new(0, 4, 0), owner = char, knocker = knocker, ownerId = ownerId,
		def = def, t0 = os.clock(), wob = 0 }
	table.insert(bees, b)
	deps.fxEvent:FireAllClients("shell", char, m)
	return b
end

-- Bee + shell heartbeat, verbatim (lines 4708-4770), deps injected (push, KnockTag, Debris via deps).
local beeAcc = 0

function ItemStatusFX.startBees()
	bees = {}
	deps.RunService.Heartbeat:Connect(function(dt)
		if #bees == 0 then return end
		beeAcc += dt
		if beeAcc < 1 / 30 then return end
		local step = beeAcc
		beeAcc = 0
		local now = os.clock()
		local ok, err = pcall(function()
			for i = #bees, 1, -1 do
				local b = bees[i]
				local def = b.def
				if not b.model.Parent or now - b.t0 > (def.beeLife or 4.5) then
					if b.model.Parent then deps.fxEvent:FireAllClients("beeGone", b.pos) b.model:Destroy() end
					table.remove(bees, i)
					continue
				end
				-- the nearest enemy (not the owner); each bee keeps its own target once it has one
				if not (b.target and b.target.root.Parent and b.target.hum.Health > 0) then
					b.target = nil
					local bd = def.seek or 60
					local far = -1 -- v131 Spiked Shell: hunts the FARTHEST one (from where it was let go) instead
					for _, t in ipairs(deps.CombatUtil.getTargets(b.owner)) do
						local dd = (t.root.Position - b.pos).Magnitude
						if not (t.player and b.ownerId ~= 0 and t.player.UserId == b.ownerId) then
							if def.seekFar then
								if dd < bd and dd > far then b.target, far = t, dd end
							elseif dd < bd then b.target, bd = t, dd end
						end
					end
				end
				local want
				if b.target then
					want = ((b.target.root.Position + Vector3.new(0, 1, 0)) - b.pos).Unit * (def.beeSpeed or 34)
				else
					want = Vector3.new(math.sin(now * 3 + b.wob), 0.2, math.cos(now * 3 + b.wob)) * 8
				end
				b.vel = b.vel:Lerp(want, math.clamp(step * 4, 0, 1))
				b.pos += b.vel * step + Vector3.new(0, math.sin(now * 12 + b.wob) * 0.05, 0)
				local look = b.vel.Magnitude > 0.5 and b.vel.Unit or Vector3.new(0, 0, -1)
				if def.seekFar then -- v131: the shell stays flat and spins
					b.model:PivotTo(CFrame.new(b.pos) * CFrame.Angles(0, now * 14, 0))
				else
					b.model:PivotTo(CFrame.lookAt(b.pos, b.pos + look))
				end
				if b.target and (b.target.root.Position - b.pos).Magnitude < 2.6 then
					local t = b.target
					if deps.CombatUtil.isProtected(t.model) then
						deps.fxEvent:FireAllClients("block", t.root.Position, t.model)
					else
						local fl = Vector3.new(b.vel.X, 0, b.vel.Z)
						if deps.push(t.root, fl.Magnitude > 0.1 and fl or Vector3.new(1, 0, 0), def.sting or 18, def.stingLift or 0.3, b.knocker) then
							deps.CombatUtil.setMod(t.hum, "item_bee", { mult = def.stingSlow or 0.7 }, def.slowTime or 1)
							deps.fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, b.ownerId, def.sting or 18)
							deps.fxEvent:FireAllClients("sting", t.model)
						end
					end
					b.model:Destroy()
					table.remove(bees, i)
				end
			end
		end)
		if not ok then warn("[ItemStatusFX] bees: " .. tostring(err)) end
	end)
end

-- Verbatim fearOn (lines 4773-4788), deps injected (KnockTag, Debris).
function ItemStatusFX.fearOn(t, away, def, knocker)
	local dur = def.fearTime or 1.4
	for _, n in ipairs({ "SOPFear" }) do local o = t.root:FindFirstChild(n) if o then o:Destroy() end end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPFear"
	bv.MaxForce = Vector3.new(3e4, 0, 3e4)
	bv.Velocity = away * (def.fearSpeed or 20)
	bv.P = 2500
	bv.Parent = t.root
	deps.Debris:AddItem(bv, dur)
	pcall(function() t.root.CFrame = CFrame.lookAt(t.root.Position, t.root.Position + away) end)
	deps.CombatUtil.setMod(t.hum, "item_fear", { noJump = true }, dur)
	if knocker then deps.KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	deps.fxEvent:FireAllClients("fear", t.model, dur)
end

-- ---------- v120 batch I1: ghost potion (verbatim, deps injected) ----------

local ghosts
ItemStatusFX.ghostsTable = function() return ghosts end

-- Verbatim ghostOff (lines 4901-4910).
function ItemStatusFX.ghostOff(char)
	local g = ghosts[char]
	ghosts[char] = nil
	pcall(function() char:SetAttribute("SOPGhostUntil", nil) end)
	if not g then return end
	for p, t in pairs(g.parts) do if p.Parent then p.Transparency = t end end
	if g.hum and g.hum.Parent then g.hum.DisplayDistanceType = g.ddt end
	deps.fxEvent:FireAllClients("ghostOff", char)
end

-- Verbatim ghostOn (lines 4911-4930, opening section read this round).
function ItemStatusFX.ghostOn(char, def)
	if ghosts[char] then ItemStatusFX.ghostOff(char) end
	local g = { parts = {}, hum = char:FindFirstChildOfClass("Humanoid") }
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 1 then
			g.parts[p] = p.Transparency
			p.Transparency = 0.92
		elseif p:IsA("Decal") and p.Transparency < 1 then
			g.parts[p] = p.Transparency
			p.Transparency = 0.92
		end
	end
	if g.hum then g.ddt = g.hum.DisplayDistanceType g.hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	local untilT = os.clock() + (def.duration or 5)
	g.untilT = untilT
	ghosts[char] = g
	char:SetAttribute("SOPGhostUntil", untilT)
end

return ItemStatusFX
