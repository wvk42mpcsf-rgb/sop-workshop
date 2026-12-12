--!strict
-- ItemRide (ModuleScript, ServerScriptService/ItemSystem/ItemRide)
-- Verbatim extraction of the ride/movement item systems from ItemHandler.server.lua:
-- Balloon Bunch (lines 3975-4064), feet/ground helpers (4413-4422), Pogo (4424-4491),
-- Rocket Boots (4492-4588). Kite/Carpet/Grapple ranges (4801-4898, 1093-1250) land
-- next round in this same module. Dependencies injected via init(); the three 20Hz
-- loops keep their own accumulators and run off ONE heartbeat connect in start(),
-- so only one copy runs when ported.

local ItemRide = {}
local deps = nil

-- Verbatim BALLOON_ORDER (line 3974).
local BALLOON_ORDER = { "BalloonBunch_Blue", "BalloonBunch_Yellow", "BalloonBunch_Red" }

-- Verbatim feetOf (4413-4415) and groundUnder (4417-4423).
local function feetOf(char, root)
	local hum = char:FindFirstChildOfClass("Humanoid")
	return (hum and hum.HipHeight or 2) + root.Size.Y / 2
end
local function groundUnder(char, pos, depth)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { char, deps.projFolder }
	return deps.Workspace:Raycast(pos, Vector3.new(0, -depth, 0), rp)
end

-- ===== Balloon Bunch: 3 balloons carry you up, pops knock you down a tier =====
local balloons = {} -- [char] = { root, model, n, untilT, startY, def }
ItemRide.balloons = function() return balloons end

-- Verbatim balloonEnd (lines 3977-3996).
local function balloonEnd(char, popped)
	local b = balloons[char]
	if not b then return end
	balloons[char] = nil
	pcall(function() char:SetAttribute("SOPBalloons", nil) end)
	local bv = b.root and b.root:FindFirstChild("SOPBalloon")
	if bv then bv:Destroy() end
	if b.model and b.model.Parent then b.model:Destroy() end
	if not popped and b.root and b.root.Parent then
		-- the time ran out: let them down gently for a beat instead of dropping them
		local f = Instance.new("BodyVelocity")
		f.Name = "SOPBalloonFall"
		f.MaxForce = Vector3.new(0, 6e4, 0)
		f.Velocity = Vector3.new(0, b.def.endFall or -9, 0)
		f.P = 2000
		f.Parent = b.root
		deps.Debris:AddItem(f, 1.6)
	end
	deps.fxEvent:FireAllClients("balloonEnd", char, popped == true)
end
ItemRide.balloonEnd = balloonEnd

-- Verbatim balloonPop (lines 3998-4012).
local function balloonPop(model)
	local b = balloons[model]
	if not b then return end
	b.n -= 1
	local name = BALLOON_ORDER[3 - b.n] -- blue, then yellow, then red
	local part = b.model and b.model:FindFirstChild(name)
	local at = part and part.Position or (b.root.Position + Vector3.new(0, 5, 0))
	if part then part:Destroy() end
	if b.n == 2 and b.model then local sh = b.model:FindFirstChild("BalloonBunch_Shine") if sh then sh:Destroy() end end
	model:SetAttribute("SOPBalloons", math.max(0, b.n))
	deps.fxEvent:FireAllClients("balloonPop", model, at, b.n)
	if b.n <= 0 then balloonEnd(model, true) end
end
ItemRide.balloonPop = balloonPop

-- Verbatim balloonUp (lines 4014-4039).
local function balloonUp(char, root, def, tool)
	balloonEnd(char, true)
	local m = Instance.new("Model")
	m.Name = "SOPBalloons"
	local h = tool and tool:FindFirstChild("Handle")
	-- the bunch is held up from the right shoulder: strings from the hand, balloons over the head
	local base = root.CFrame * CFrame.new(1.1, 0.4, 0)
	if tool then
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") and p ~= h and p.Name ~= "BalloonBunch_Ribbon" then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				c.CFrame = base * (h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new())
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = root w.Parent = c
				c.Parent = m
			end
		end
	end
	m.Parent = char
	balloons[char] = { root = root, model = m, n = 3, untilT = os.clock() + (def.duration or 7), startY = root.Position.Y, def = def }
	char:SetAttribute("SOPBalloons", 3)
	deps.fxEvent:FireAllClients("balloons", char, def.duration or 7)
end
ItemRide.balloonUp = balloonUp

-- Verbatim balloon heartbeat body (lines 4041-4063), accumulator kept.
local balloonAcc = 0
local function balloonStep(dt)
	if next(balloons) == nil then return end
	balloonAcc += dt
	if balloonAcc < 0.05 then return end
	balloonAcc = 0
	local now = os.clock()
	for char, b in pairs(balloons) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not b.root.Parent or not hum or hum.Health <= 0 or now > b.untilT then
			balloonEnd(char, not (char.Parent and hum and hum.Health > 0))
		elseif not b.root:FindFirstChild("SOPItemKnock") then -- a knock in progress owns the flight
			local bv = b.root:FindFirstChild("SOPBalloon")
			if not bv then
				bv = Instance.new("BodyVelocity")
				bv.Name = "SOPBalloon"
				bv.MaxForce = Vector3.new(0, 4e4, 0) -- vertical only: walking still steers you through the air
				bv.P = 2500
				bv.Parent = b.root
			end
			local vy = (b.def.rise or { 9, 3, -4 })[4 - math.clamp(b.n, 1, 3)]
			if b.root.Position.Y > b.startY + (b.def.maxRise or 16) then vy = math.min(vy, 0) end
			bv.Velocity = Vector3.new(0, vy, 0)
		end
	end
end

-- ===== Pogo: bounce nonstop, stomp anyone under you on the way down =====
local pogos = {}
ItemRide.pogos = function() return pogos end

-- Verbatim pogoOn (4426-4433).
function ItemRide.pogoOn(char, root, def, knocker, tool)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	pogos[char] = { root = root, hum = hum, def = def, knocker = knocker, untilT = os.clock() + (def.duration or 6), nextBounce = 0 }
	deps.CombatUtil.setMod(hum, "item_pogo", { mult = def.speedMult or 1.25 }, def.duration or 6)
	deps.fxEvent:FireAllClients("pogo", char, def.duration or 6)
end

-- Verbatim pogoBounce (4435-4444).
local function pogoBounce(p, vy)
	local o = p.root:FindFirstChild("SOPPogoUp")
	if o then o:Destroy() end
	local up = Instance.new("BodyVelocity")
	up.Name = "SOPPogoUp"
	up.MaxForce = Vector3.new(0, 1e5, 0)
	up.Velocity = Vector3.new(0, vy, 0)
	up.P = 3000
	up.Parent = p.root
	deps.Debris:AddItem(up, 0.12)
end

-- Verbatim pogo heartbeat body (4446-4490), accumulator kept.
local pogoAcc = 0
local function pogoStep(dt)
	if next(pogos) == nil then return end
	pogoAcc += dt
	if pogoAcc < 0.05 then return end
	pogoAcc = 0
	local now = os.clock()
	for char, p in pairs(pogos) do
		local ok, err = pcall(function()
			if not char.Parent or not p.root.Parent or p.hum.Health <= 0 or now > p.untilT then
				pogos[char] = nil
				deps.fxEvent:FireAllClients("pogoEnd", char)
				return
			end
			if p.root:FindFirstChild("SOPItemKnock") then return end -- knocked: no bouncing out of it
			local v = p.root.AssemblyLinearVelocity
			if v.Y < -8 then -- coming down: anyone right under us gets stomped
				for _, t in ipairs(deps.CombatUtil.inRadius(p.root.Position - Vector3.new(0, 4, 0), char, 4.5)) do
					local d = t.root.Position - p.root.Position
					p.stomped = p.stomped or {}
					if d.Y < -2 and d.Y > -7.5 and Vector3.new(d.X, 0, d.Z).Magnitude < 3.4 and (p.stomped[t.model] or 0) < now then
						p.stomped[t.model] = now + 0.6
						if deps.CombatUtil.isProtected(t.model) then
							deps.fxEvent:FireAllClients("block", t.root.Position, t.model)
						else
							local fl = Vector3.new(d.X, 0, d.Z)
							if fl.Magnitude < 0.3 then fl = Vector3.new(p.root.CFrame.LookVector.X, 0, p.root.CFrame.LookVector.Z) end
							if deps.push(t.root, fl, p.def.stomp or 42, p.def.stompLift or 0.6, p.knocker) then
								deps.fxEvent:FireAllClients("hit", p.def.id, t.root.Position + Vector3.new(0, 2, 0), t.model, 0, p.def.stomp or 42)
								deps.fxEvent:FireAllClients("stomp", char, t.model)
							end
						end
						pogoBounce(p, (p.def.bounce or 58) * 1.15)
						p.nextBounce = now + 0.35
						break
					end
				end
			end
			if now >= p.nextBounce and v.Y <= 2 and groundUnder(char, p.root.Position, feetOf(char, p.root) + 0.9) then
				pogoBounce(p, p.def.bounce or 58)
				p.nextBounce = now + 0.35
				deps.fxEvent:FireAllClients("pogoBoing", char)
			end
		end)
		if not ok then pogos[char] = nil warn("[ItemRide] pogo: " .. tostring(err)) end
	end
end

-- ===== Rocket Boots: up, then a dive-slam ahead with a shockwave where you land =====
local rockets = {}
ItemRide.rockets = function() return rockets end

-- Verbatim rocketOn (4493-4525).
function ItemRide.rocketOn(char, root, def, knocker, ownerId, tool)
	local h = tool and tool:FindFirstChild("Handle")
	local m = Instance.new("Model")
	m.Name = "SOPRocketBoots"
	local base = root.CFrame * CFrame.new(0, -feetOf(char, root), 0)
	if tool then
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") and p ~= h then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				c.CFrame = base * (h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new())
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = root w.Parent = c
				c.Parent = m
			end
		end
	end
	m.Parent = char
	for _, n in ipairs({ "SOPItemKnock", "SOPRocketUp", "SOPRocketDive" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	local up = Instance.new("BodyVelocity")
	up.Name = "SOPRocketUp"
	up.MaxForce = Vector3.new(0, 1e5, 0)
	up.Velocity = Vector3.new(0, def.upSpeed or 78, 0)
	up.P = 3000
	up.Parent = root
	deps.Debris:AddItem(up, def.upTime or 0.45)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	rockets[char] = { root = root, def = def, knocker = knocker, ownerId = ownerId, model = m, t0 = os.clock(), phase = "up", look = look.Unit }
	deps.fxEvent:FireAllClients("rocketUp", char)
end

-- Verbatim rocketEnd (4527-4532).
local function rocketEnd(char, r)
	rockets[char] = nil
	local o = r.root and r.root:FindFirstChild("SOPRocketDive")
	if o then o:Destroy() end
	if r.model and r.model.Parent then deps.Debris:AddItem(r.model, 0.4) end
end

-- Verbatim rocket heartbeat body (4534-4587), accumulator kept (33Hz).
local rocketAcc = 0
local function rocketStep(dt)
	if next(rockets) == nil then return end
	rocketAcc += dt
	if rocketAcc < 0.03 then return end
	rocketAcc = 0
	local now = os.clock()
	for char, r in pairs(rockets) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not char.Parent or not r.root.Parent or not hum or hum.Health <= 0 or now - r.t0 > 3 then
				rocketEnd(char, r)
				return
			end
			if r.root:FindFirstChild("SOPItemKnock") then rocketEnd(char, r) return end -- shot out of the sky
			if r.phase == "up" and now - r.t0 >= (r.def.upTime or 0.45) + 0.15 then
				-- pick the landing spot: ground up to `reach` ahead (nearest first), else straight down
				local pos = r.root.Position
				local target
				for _, dist in ipairs({ r.def.reach or 18, 13, 8 }) do
					local g = groundUnder(char, pos + r.look * dist, 70)
					if g then target = g.Position break end
				end
				local g0 = target == nil and groundUnder(char, pos, 70)
				target = target or (g0 and g0.Position) or (pos + r.look * 6 - Vector3.new(0, 30, 0))
				r.target = target
				r.phase = "dive"
				r.tDive = now
				local o = r.root:FindFirstChild("SOPRocketUp") if o then o:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPRocketDive"
				bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				bv.Velocity = (target + Vector3.new(0, feetOf(char, r.root), 0) - pos).Unit * (r.def.diveSpeed or 120)
				bv.P = 4000
				bv.Parent = r.root
				deps.fxEvent:FireAllClients("rocketDive", char, target)
			elseif r.phase == "dive" then
				local feet = feetOf(char, r.root)
				local landed = groundUnder(char, r.root.Position, feet + 1.6) ~= nil
				local close = (r.root.Position - (r.target + Vector3.new(0, feet, 0))).Magnitude < 2.5
				if landed or close or now - r.tDive > 1.1 then
					local at = r.root.Position - Vector3.new(0, feet - 0.5, 0)
					rocketEnd(char, r)
					pcall(function() local v = r.root.AssemblyLinearVelocity r.root.AssemblyLinearVelocity = Vector3.new(v.X * 0.2, math.max(v.Y, -20), v.Z * 0.2) end)
					if landed or close then
						deps.blast(r.def.id, r.def, at, char, r.knocker, r.ownerId, r.look)
						deps.fxEvent:FireAllClients("slam", r.def.id, at, r.def.blastRadius or 11, char)
					end
				end
			end
		end)
		if not ok then rocketEnd(char, r) warn("[ItemRide] rocket: " .. tostring(err)) end
	end
end

function ItemRide.init(d)
	deps = d -- { fxEvent, CombatUtil, Debris, Workspace, projFolder, blast, push }
	return ItemRide
end

-- ===== Part 2: Carpet Ride + Kite (verbatim 4792-4893) =====
-- Carpet Ride: hover forward at speed on a welded CarpetFlat template
local carpets = {}
ItemRide.carpets = function() return carpets end

-- Verbatim groundUnderAny (4602-4610), routed through deps.
local function groundUnderAny(exclude, pos, depth)
	-- (v138: also ItemHandler.groundUnderAny for code above the forward declaration)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { exclude, deps.projFolder, deps.placedFolder }
	return deps.Workspace:Raycast(pos, Vector3.new(0, -depth, 0), rp)
end
ItemRide.groundUnderAny = groundUnderAny

-- Verbatim carpetEnd (4794-4800).
local function carpetEnd(char, c)
	carpets[char] = nil
	local o = c.root and c.root:FindFirstChild("SOPCarpet")
	if o then o:Destroy() end
	if c.model and c.model.Parent then c.model:Destroy() end
	deps.fxEvent:FireAllClients("carpetEnd", char)
end
ItemRide.carpetEnd = carpetEnd

-- Verbatim carpetOn (4801-4830), RS = ReplicatedStorage via deps.
function ItemRide.carpetOn(char, root, def, tool)
	local old = carpets[char]
	if old then carpetEnd(char, old) end
	local assets = deps.RS:FindFirstChild("ItemSystem") and deps.RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("CarpetFlat")
	local m = Instance.new("Model")
	m.Name = "SOPCarpetRide"
	local feet = (char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").HipHeight or 2) + root.Size.Y / 2
	local base = root.CFrame * CFrame.new(0, -feet - 0.05, 0)
	if tpl then
		for _, p in ipairs(tpl:GetDescendants()) do
			if p:IsA("BasePart") then
				local c = p:Clone()
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				c.CFrame = base * tpl:GetPivot():ToObjectSpace(p.CFrame)
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = root w.Parent = c
				c.Parent = m
			end
		end
	end
	m.Parent = char
	carpets[char] = { root = root, model = m, def = def, untilT = os.clock() + (def.duration or 6), y = root.Position.Y + 1.5 }
	deps.fxEvent:FireAllClients("carpet", char, def.duration or 6)
end

-- Verbatim carpet heartbeat body (4832-4871), accumulator kept.
local carpetAcc = 0
local function carpetStep(dt)
	if next(carpets) == nil then return end
	carpetAcc += dt
	if carpetAcc < 0.05 then return end
	carpetAcc = 0
	local now = os.clock()
	for char, c in pairs(carpets) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not c.root.Parent or not hum or hum.Health <= 0 or now > c.untilT or c.root:FindFirstChild("SOPItemKnock") then
			carpetEnd(char, c)
		else
			local bv = c.root:FindFirstChild("SOPCarpet")
			if not bv then
				bv = Instance.new("BodyVelocity")
				bv.Name = "SOPCarpet"
				bv.MaxForce = Vector3.new(3e4, 6e4, 3e4)
				bv.P = 2500
				bv.Parent = c.root
			end
			local look = Vector3.new(c.root.CFrame.LookVector.X, 0, c.root.CFrame.LookVector.Z)
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			local vy = math.clamp((c.y - c.root.Position.Y) * 3, -10, 10)
			bv.Velocity = look * (c.def.speed or 30) + Vector3.new(0, vy, 0)
		end
	end
end

-- Kite: whenever you're in the air: slow sink + a forward sail
local kites = {}
ItemRide.kites = function() return kites end

-- Verbatim kiteOn (4840-4844).
function ItemRide.kiteOn(char, root, def)
	kites[char] = { root = root, def = def, untilT = os.clock() + (def.duration or 8) }
	deps.fxEvent:FireAllClients("kite", char, def.duration or 8)
end

-- Verbatim kite heartbeat body (4846-4893), accumulator kept.
local kiteAcc = 0
local function kiteStep(dt)
	if next(kites) == nil then return end
	kiteAcc += dt
	if kiteAcc < 0.05 then return end
	kiteAcc = 0
	local now = os.clock()
	for char, k in pairs(kites) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		local bv = k.root:FindFirstChild("SOPKite")
		if not char.Parent or not k.root.Parent or not hum or hum.Health <= 0 or now > k.untilT then
			kites[char] = nil
			if bv then bv:Destroy() end
			deps.fxEvent:FireAllClients("kiteEnd", char)
		else
			local feet = (hum.HipHeight or 2) + k.root.Size.Y / 2
			local airborne = groundUnderAny(char, k.root.Position, feet + 1.2) == nil
			local v = k.root.AssemblyLinearVelocity
			if airborne and v.Y < 2 and not k.root:FindFirstChild("SOPItemKnock") then
				if not bv then
					bv = Instance.new("BodyVelocity")
					bv.Name = "SOPKite"
					bv.MaxForce = Vector3.new(1.5e4, 5e4, 1.5e4)
					bv.P = 2000
					bv.Parent = k.root
				end
				local look = Vector3.new(k.root.CFrame.LookVector.X, 0, k.root.CFrame.LookVector.Z)
				look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
				bv.Velocity = look * (k.def.glideSpeed or 34) + Vector3.new(0, -(k.def.glideFall or 6), 0)
			elseif bv then
				bv:Destroy()
			end
		end
	end
end

-- ===== Part 3: Grappling Hook (verbatim 1096-1246) =====
-- Grappling Hook: the claw bites where it lands and reels its thrower in (up onto the top if it bit a pillar's side,
-- or right up next to a person it hooked). A hit on you mid-reel (or a bubble) takes over, like the Jump Pad.
local grapples = {} -- [char] = { bv, dest, untilT, speed }
ItemRide.grapples = function() return grapples end

-- Verbatim hookAnchorBad (1100-1106).
local function hookAnchorBad(part)
	local m = part
	while m and m ~= deps.Workspace do
		if m:GetAttribute("SOPCollapsed") then return true end -- already gone: the hook slips off (a merely CRUMBLING pillar still holds)
		m = m.Parent
	end
	return false
end
ItemRide.hookAnchorBad = hookAnchorBad

-- Verbatim grappleTo (1151-1200), isFighter via deps.
local function grappleTo(pr, pos, normal, hitModel, hitPart)
	local char = pr.shooter
	if not (char and char.Parent and deps.isFighter(char)) then return false end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local p = pr.def.proj
	local n = (typeof(normal) == "Vector3" and normal.Magnitude > 0.5) and normal.Unit or Vector3.new(0, 1, 0)
	local dest
	if hitModel then
		local tr = hitModel:FindFirstChild("HumanoidRootPart")
		local tp = tr and tr.Position or pos
		local back = Vector3.new(root.Position.X - tp.X, 0, root.Position.Z - tp.Z)
		dest = tp + (back.Magnitude > 0.1 and back.Unit * 4 or Vector3.zero) + Vector3.new(0, 1, 0)
	elseif n.Y > 0.6 then
		dest = pos + Vector3.new(0, 3.5, 0)
	else
		-- a pillar's side: look for its top just past the rim and land on it
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char, deps.projFolder }
		params.IgnoreWater = true
		local climb = p.climb or 14
		local res = deps.Workspace:Raycast(pos - n * 2.5 + Vector3.new(0, climb, 0), Vector3.new(0, -climb - 3, 0), params)
		if res and res.Normal.Y > 0.6 then dest = res.Position + Vector3.new(0, 3.5, 0)
		else dest = pos + n * 2.5 + Vector3.new(0, 1, 0) end
	end
	if dest.Y < deps.WATER_Y + 3 then return false end
	local anchor, anchorLocal
	if not hitModel and hitPart and hitPart:IsA("BasePart") and not hitPart:IsDescendantOf(char) then
		if hookAnchorBad(hitPart) then return false end
		anchor, anchorLocal = hitPart, hitPart.CFrame:PointToObjectSpace(dest)
	end
	for _, nm in ipairs({ "SOPGrapple", "SOPBubble", "SOPItemKnock" }) do -- reeling in beats a knock or a bubble already on you
		local old = root:FindFirstChild(nm)
		if old then old:Destroy() end
	end
	local speed = p.pullSpeed or 80
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPGrapple"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 5000
	bv.Velocity = (dest - root.Position).Unit * speed
	bv.Parent = root
	local dur = math.min((dest - root.Position).Magnitude / speed + 0.25, p.pullMax or 1.4)
	grapples[char] = { bv = bv, dest = dest, untilT = os.clock() + dur, speed = speed, anchor = anchor, anchorLocal = anchorLocal }
	deps.fxEvent:FireAllClients("grapple", char, dest, pos, dur)
	return true
end
ItemRide.grappleTo = grappleTo

-- Verbatim grapple heartbeat body (1210-1246): every frame, no accumulator.
local function grappleStep()
	if next(grapples) == nil then return end
	local now = os.clock()
	for char, g in pairs(grapples) do
		local root = char.Parent and char:FindFirstChild("HumanoidRootPart")
		local lostAnchor = false
		local hum = char.Parent and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then lostAnchor = true end -- a downed player is not dragged on by the hook
		if root and g.anchor and not lostAnchor then -- follow the pillar it bit; let go if that pillar is gone, tilted over, or the new anchor point is in the water
			local pt = g.anchor
			if pt.Parent and pt:IsDescendantOf(deps.Workspace) and pt.CFrame.UpVector.Y > 0.5 and not hookAnchorBad(pt) then
				local nd = pt.CFrame:PointToWorldSpace(g.anchorLocal)
				if nd.Y >= deps.WATER_Y + 3 and nd.X == nd.X and nd.Y == nd.Y and nd.Z == nd.Z then g.dest = nd else lostAnchor = true end
			else lostAnchor = true end
		end
		local to = root and (g.dest - root.Position)
		if lostAnchor then
			if g.bv.Parent then g.bv:Destroy() end -- hook lets go: no hop, no teleport; you simply stop being pulled
			grapples[char] = nil
		elseif not root or not g.bv.Parent or now > g.untilT or to.Magnitude < 2.5 then
			if g.bv.Parent then
				g.bv:Destroy()
				-- arrive gently (a small hop onto the rim) instead of flying on past it
				if root and to.Magnitude < 8 then
					local hop = Instance.new("BodyVelocity")
					hop.Name = "SOPGrapple"
					hop.MaxForce = Vector3.new(1e5, 1e5, 1e5)
					hop.P = 3000
					local f = Vector3.new(to.X, 0, to.Z)
					hop.Velocity = (f.Magnitude > 0.1 and f.Unit * 6 or Vector3.zero) + Vector3.new(0, 14, 0)
					hop.Parent = root
					deps.Debris:AddItem(hop, 0.12)
				end
			end
			grapples[char] = nil
		else
			-- ease in over the last few studs
			g.bv.Velocity = to.Unit * math.min(g.speed, to.Magnitude * 6 + 10)
		end
	end
end

function ItemRide.start()
	deps.RunService.Heartbeat:Connect(function(dt)
		balloonStep(dt)
		pogoStep(dt)
		rocketStep(dt)
		carpetStep(dt)
		kiteStep(dt)
		grappleStep()
	end)
	return ItemRide
end

return ItemRide
