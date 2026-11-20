-- MovementItemsServer (overnight Nov 2 2026, job B lane itemsM): the server side of the MOVEMENT ITEMS
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Movement). Same framework as LabItemsR4Server: it adds its mechanics to
-- LabItemsServer's handler table (_G.SOPLabItems.HANDLERS), so ItemHandler.perform (round / GO! / frozen / silenced /
-- sticky-hands gating + rate limit) -> v2Perform -> LabItemsServer.perform runs them like every lab item.
-- AUTHORITY: the server checks the cooldown and the uses, does every ground search (MovementCore, the same maths the
-- client's aim marker draws) and refuses a use that would put you in the water (nothing spent).
--   * teleports (Blink Crystal, Recall Bell) are done HERE (a server CFrame on the root replicates reliably);
--   * platforms (Cloud in a Bottle, Plank Bridge) are anchored server parts in Workspace.MovementItems;
--   * flights (Spring Boots, Dash Boots, Jetpack, Balloon Bundle, Frog Charm, Pillar Cannon) are computed here and sent to
--     the user's OWN client as an exact path to fly (ReplicatedStorage.MovementItemsMove): a client owns its body, and
--     server-side velocity on it does nothing reliable (Oct 29 real-client lesson). A knock hit ends any flight.
-- Pure movement: nothing here pushes anyone, except Stomp Boots' landing shockwave (day pass, through Lab.hit, never its owner).
-- Bots never use these (their defs say bot.use = "leap"; isBot is refused).
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local IS = RS:WaitForChild("ItemSystem")
local Core = require(IS:WaitForChild("MovementCore"))

local Lab = _G.SOPLabItems
for _ = 1, 600 do
	if Lab then break end
	task.wait(0.1)
	Lab = _G.SOPLabItems
end
if not Lab then warn("[MovementItems] LabItemsServer is not running; the movement items stay inert") return nil end

local moveEv = RS:FindFirstChild("MovementItemsMove")
if not moveEv then
	moveEv = Instance.new("RemoteEvent")
	moveEv.Name = "MovementItemsMove"
	moveEv.Parent = RS
end
local function folder()
	local f = Workspace:FindFirstChild("MovementItems")
	if not f then
		f = Instance.new("Folder")
		f.Name = "MovementItems"
		f.Parent = Workspace
	end
	return f
end

local MV = { version = 1, stats = { uses = 0, refused = 0, blinks = 0, clouds = 0, bridges = 0, flights = 0, marks = 0, recalls = 0 } }
local function now() return os.clock() end
local function fxAll(...) Lab.fx:FireAllClients(...) end
local onCd, setCd, consume, lookDir = Lab.onCd, Lab.setCd, Lab.consume, Lab.lookDir
local flat, finite = Core.flat, Core.finite

local function cast(origin, dir, extra)
	local r = Workspace:Raycast(origin, dir, Core.params(Workspace, Players, extra))
	return r
end
MV.cast = cast
local function castFn(extra) return function(o, d) return cast(o, d, extra) end end

-- the aim the client sent: the camera ray through the crosshair. Clamped: the origin must be near you (camera zoom is
-- at most 128 studs), the direction finite; anything else falls back to your head + your facing.
local function aimOf(char, root, a)
	local head = char:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local dir = (finite(a.dir) and a.dir.Magnitude > 0.5) and a.dir.Unit or nil
	local origin = finite(a.origin) and a.origin or nil
	if origin and (origin - hp).Magnitude > 140 then origin = nil end
	if not dir then dir = lookDir(root, nil) end
	-- where the client says it stands (its own body is ahead of the server's copy by its ping): used for the aim maths when
	-- it is within 14 studs of where the server sees you, so the server's answer = the marker the player saw
	local base = root.Position
	if finite(a.pos) and (a.pos - root.Position).Magnitude <= 14 then base = a.pos end
	return origin or hp, dir, base
end
MV.aimOf = aimOf

-- Nov 8 (assistant, late-round items; owner: "do all of them"): Cloud in a Bottle and Pillar Pop last 1.5x as long while the water is
-- high (Workspace SOPWaterPct >= 60; numbers in ReplicatedStorage.ItemSystem.ItemCounters.Late). Lifetime only: no push, no HP.
local LateCfg = nil
pcall(function() LateCfg = require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("ItemCounters", 10)) end)
local function lateMult(id)
	local ok, m = pcall(function() return LateCfg and LateCfg.lateMult(id) or 1 end)
	return (ok and type(m) == "number" and m >= 1 and m <= 2) and m or 1
end
MV.lateMult = lateMult
MV.stats.late = 0
local function refuse(player, id, text)
	MV.stats.refused += 1
	if player then moveEv:FireClient(player, { k = "refused", id = id, text = text }) end
	return false
end
MV.refuse = refuse

local function canFly(char, player, id)
	if char:GetAttribute("LabBubbled") then return refuse(player, id, "Bubbled!") end
	if char:GetAttribute("LabLeaping") then return refuse(player, id, "Not now!") end
	if (char:GetAttribute("SOPChainUntil") or 0) > now() then return refuse(player, id, "Too heavy to fly!") end -- Kettlebell
	if char:GetAttribute("CTornadoCaught") then return refuse(player, id, "Not now!") end -- caught in a Tornado Jar
	local hum = char:FindFirstChildOfClass("Humanoid")
	local okW, wsp = pcall(function() return hum and hum.WalkSpeed end)
	if okW and type(wsp) == "number" and wsp <= 0.01 then return refuse(player, id, "You're stuck!") end -- frozen / trapped (Bear Trap, Freeze Ray...)
	return true
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" end
local function preamble(def, a, char, player, isBot)
	if isBot then return false, false end
	if not isUse(a) then return false, (a.phase == "start" or a.phase == "cancel") end
	if onCd(char, def.id) then return false, false end
	return true
end
local function used(char, def, player, tool, delay)
	setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.5, player)
	consume(tool, def, delay or 0.4)
	Lab.stats.swings += 1
	MV.stats.uses += 1
end
MV.used = used

-- stand a root on a ground spot (the R6/R15 root sits 3 studs over the feet), facing `face`
local function rideH(char, root)
	-- how high this fighter's root rides over the ground (R6 3; R15 HipHeight + half the root; custom avatars differ)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ok, h = pcall(function()
		if hum.RigType == Enum.HumanoidRigType.R6 then return 3 end
		return hum.HipHeight + root.Size.Y / 2
	end)
	if ok and type(h) == "number" and h > 0.8 and h < 20 then return h end
	return 3
end
MV.rideH = rideH
local function teleport(char, root, spot, face)
	local dest = spot + Vector3.new(0, rideH(char, root) + 0.05, 0)
	face = Core.unitFlat(face or root.CFrame.LookVector)
	for _, nm in ipairs({ "SOPItemKnock", "LabLeapBV" }) do local o = root:FindFirstChild(nm) if o then o:Destroy() end end
	root.CFrame = CFrame.lookAt(dest, dest + face)
	pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	return dest
end
MV.teleport = teleport

-- ============================================================================================================
-- BLINK CRYSTAL
-- ============================================================================================================
local function blink(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if char:GetAttribute("LabBubbled") then return refuse(player, def.id, "Bubbled!") end
	local origin, dir, base = aimOf(char, root, a)
	local spot = Core.blinkSpot(castFn(), base, origin, dir, def.lab)
	if not spot then return refuse(player, def.id, "No ground there!") end
	used(char, def, player, tool, 0.4)
	local from = root.Position
	local dest = teleport(char, root, spot, spot - from)
	MV.stats.blinks += 1
	if player then moveEv:FireClient(player, { k = "tp", id = def.id, to = dest, face = flat(spot - from) }) end
	fxAll("mvBlink", def.id, char, from, dest)
	return true
end

-- ============================================================================================================
-- CLOUD IN A BOTTLE (anchored platform)
-- ============================================================================================================
local clouds = setmetatable({}, { __mode = "k" }) -- [char] = { part, part }
MV.clouds = clouds
local function someoneIn(char, center, halfW, below, above)
	local list = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character and pl.Character ~= char then table.insert(list, pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do if m ~= char then table.insert(list, m) end end end
	for _, m in ipairs(list) do
		local r = m:FindFirstChild("HumanoidRootPart")
		if r and flat(r.Position - center).Magnitude < halfW and r.Position.Y - center.Y > -below and r.Position.Y - center.Y < above then return true end
	end
	return false
end
MV.someoneIn = someoneIn
local function cloud(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local top, under = Core.cloudSpot(castFn(), base, origin, dir, T)
	if not top then return refuse(player, def.id, "Can't put a cloud there!") end
	if someoneIn(char, top, T.size / 2 + 1.5, 3.2, 4.5) then return refuse(player, def.id, "Someone's in the way!") end
	used(char, def, player, tool, 0.4)
	local p = Instance.new("Part")
	p.Name = "MvCloud"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(T.thick, T.size, T.size)
	p.CFrame = CFrame.new(top - Vector3.new(0, T.thick / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Anchored = true
	p.CanCollide = true
	p.CanTouch = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromRGB(250, 252, 255)
	p.Transparency = 0.05
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("MvOwner", ownerId)
	p:SetAttribute("MvLife", T.life)
	p.Parent = folder()
	local list = clouds[char] or {}
	clouds[char] = list
	table.insert(list, p)
	while #list > (T.maxPerOwner or 2) do
		local old = table.remove(list, 1)
		if old and old.Parent then fxAll("mvCloudEnd", def.id, old) old:Destroy() end
	end
	-- v732 (design CSV CloudBottle: "distinct short rescue lifetime versus placed lifetime"): a cloud popped right under
	-- your feet is a quick save, not a platform: it fades sooner than an aimed, placed one.
	local life = under and (T.lifeRescue or math.min(T.life, 3.5)) or T.life
	local lm = lateMult(def.id) -- Nov 8: lasts longer while the water is high
	if lm > 1 then life = life * lm MV.stats.late += 1 p:SetAttribute("SOPLateBoost", lm) end
	p:SetAttribute("MvLife", life)
	MV.stats.clouds += 1
	fxAll("mvCloud", def.id, char, p, top, T.size, life, math.min(T.warn, life - 0.5), under)
	task.delay(life, function()
		if p.Parent then fxAll("mvCloudEnd", def.id, p) p:Destroy() end
	end)
	Debris:AddItem(p, life + 2)
	return true
end

-- ============================================================================================================
-- PLANK BRIDGE (anchored deck across the gap)
-- ============================================================================================================
local bridges = setmetatable({}, { __mode = "k" }) -- [char] = model
MV.bridges = bridges
local WOOD = Color3.fromRGB(176, 120, 70)
local WOOD_D = Color3.fromRGB(122, 80, 45)
local ROPE = Color3.fromRGB(214, 190, 140)
local function bpart(model, size, cf, color, collide, material)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = collide
	p.CanTouch = false
	p.CanQuery = collide
	p.Color = color
	p.Material = material or Enum.Material.Wood
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end
function MV.buildBridge(span, T, ownerId)
	local from, to = span.from, span.to
	local L = (to - from).Magnitude
	local mid = (from + to) / 2
	local frame = CFrame.lookAt(mid, to)
	local m = Instance.new("Model")
	m.Name = "MvBridge"
	m:SetAttribute("MvOwner", ownerId)
	local deck = bpart(m, Vector3.new(T.width, T.thick, L), frame * CFrame.new(0, -T.thick / 2, 0), WOOD, true, Enum.Material.WoodPlanks)
	deck.Name = "Deck"
	m.PrimaryPart = deck
	-- cross slats on top (look only), every 2 studs
	local n = math.floor(L / 2)
	for i = 0, n - 1 do
		local z = -L / 2 + 1 + i * 2
		bpart(m, Vector3.new(T.width + 0.4, 0.14, 0.9), frame * CFrame.new(0, 0.06, z), (i % 2 == 0) and WOOD or WOOD_D, false)
	end
	-- side ropes + end posts (look only: they never block you)
	for _, sx in ipairs({ -1, 1 }) do
		local x = sx * (T.width / 2 + 0.1)
		bpart(m, Vector3.new(0.18, 0.18, L), frame * CFrame.new(x, 1.6, 0), ROPE, false, Enum.Material.Fabric)
		for _, sz in ipairs({ -1, 1 }) do
			bpart(m, Vector3.new(0.45, 2.1, 0.45), frame * CFrame.new(x, 0.9, sz * (L / 2 - 0.3)), WOOD_D, false)
		end
	end
	return m, deck
end
-- OFFLINE ROUTE REWORK: one shared 10Hz updater, capped one bridge/warp pair per owner.
local routeBridges={}
local function endBridge(owner,entry)
	if routeBridges[owner]~=entry then return end
	routeBridges[owner]=nil
	if entry.model.Parent then fxAll(entry.endKind or "mvBridgeEnd", entry.id or "PlankBridge", entry.model) entry.model:Destroy() end
end
local function bridgeRecord(model,a,b,span,T)
	local cf,len=Core.routeFrame(span.from,span.to,T.maxDist+8,math.max(T.upTol,T.downTol))
	if not cf then return nil end
	local e={model=model,a=a,b=b,T=T,initialLen=len,parts={}}
	for _,p in ipairs(model:GetChildren()) do if p:IsA("BasePart") then
		local rel=cf:ToObjectSpace(p.CFrame)
		table.insert(e.parts,{part=p,rel=rel,size=p.Size,stretch=(p.Name=="Deck" or (p.Size.Z>len*.8 and p.Size.X<.3))})
	end end
	return e
end
local routeRound=0
local function updateBridge(e)
	local a,b=Core.resolveSupport(e.a,Workspace),Core.resolveSupport(e.b,Workspace)
	if not a or not b then return false end
	e.lastA, e.lastB = a, b
	local cf,len=Core.routeFrame(a,b,e.T.maxDist+8,math.max(e.T.upTol,e.T.downTol))
	if not cf then return false end
	local ratio=len/e.initialLen
	for _,d in ipairs(e.parts) do if d.part.Parent then
		local pos=d.rel.Position
		d.part.CFrame=cf*CFrame.new(pos.X,pos.Y,pos.Z*ratio)*(d.rel-d.rel.Position)
		if d.stretch then d.part.Size=Vector3.new(d.size.X,d.size.Y,d.size.Z*ratio) end
	end end
	return true
end
MV.routeBridges=routeBridges

-- v732 (design CSV: Zipline "route follows moving endpoints", Rope Ladder "anchor to moving pillar side", Sky Stairs
-- "attach staircase base to supporting pillar", Updraft Vent "support-follow when placed on pillar"): a placed structure
-- rides the support it stands on. Rigid reframe off ONE anchor support at 10 Hz; a support that is destroyed, crumbling
-- or collapsed (the locked PillarCollapse system's attributes, read only here) ends the structure with its normal End FX.
-- Zip: anchored on the START support; the far support is only VALIDATED (if it goes, the zip ends). Placements with no
-- support under them (a vent floating over the gap) stay exactly as they were: static. No placement or cost rules change.
MV.routeFollow = {}
local function followUnsafe(inst)
	local m = inst
	while m and m ~= Workspace do
		if m:GetAttribute("SOPCollapsing") or m:GetAttribute("SOPCollapsed") then return true end
		m = m.Parent
	end
	return false
end
local function followStart(model, anchorBinding, refCF, endId, endKind, watchBinding, attrPoints)
	-- attrPoints: { { attr = "VentPos", at = Vector3 } ... } - world points re-expressed each tick so client-side
	-- attribute readers (the vent column, the zip grab check) follow the structure too.
	local attrs = nil
	if attrPoints then
		attrs = {}
		for _, ap in ipairs(attrPoints) do table.insert(attrs, { attr = ap.attr, rel = refCF:PointToObjectSpace(ap.at) }) end
	end
	local e = { model = model, part = anchorBinding.part, refOff = anchorBinding.part.CFrame:ToObjectSpace(refCF),
		watch = watchBinding and watchBinding.part or nil, id = endId, kind = endKind, parts = {}, attrs = attrs }
	for _, q in ipairs(model:GetChildren()) do
		if q:IsA("BasePart") then table.insert(e.parts, { part = q, rel = refCF:ToObjectSpace(q.CFrame) }) end
	end
	MV.routeFollow[model] = e
end
MV.followStart = followStart
local function updateFollow(e)
	local sp = e.part
	if not sp or not sp.Parent or followUnsafe(sp) then return false end
	if e.watch and (not e.watch.Parent or followUnsafe(e.watch)) then return false end
	local refCF = sp.CFrame * e.refOff
	for _, d in ipairs(e.parts) do
		if d.part.Parent then d.part.CFrame = refCF * d.rel end
	end
	if e.attrs then
		for _, ap in ipairs(e.attrs) do e.model:SetAttribute(ap.attr, refCF:PointToWorldSpace(ap.rel)) end
	end
	return true
end
local function stepFollow()
	for model, e in pairs(MV.routeFollow) do
		if not model.Parent then
			MV.routeFollow[model] = nil -- expired/cleaned up normally: its own End FX already fired
		elseif not updateFollow(e) then
			MV.routeFollow[model] = nil
			if model.Parent then fxAll(e.kind, e.id, model) model:Destroy() end
		end
	end
end
MV.stepFollow = stepFollow

local function bridge(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	local span, why = Core.bridgeSpan(castFn(), base, look, T)
	if not span then return refuse(player, def.id, why == "blocked" and "Something's in the way!" or "Face a gap to lay a bridge!") end
	-- Nov 5 merge: a bridge that reaches a pillar binds both ends and follows them; no pillar in reach keeps the old free plank (a ledge
	-- you can stand on / dodge to), static, so the item never turns into a dead click.
	local supportA,supportB
	if span.reached then
		supportA=Core.bindSupport(castFn(),span.from)
		supportB=Core.bindSupport(castFn(),span.to)
		if not supportA or not supportB or not Core.routeFrame(span.from,span.to,T.maxDist+8,math.max(T.upTol,T.downTol)) then supportA,supportB=nil,nil
		else
			-- Binding uses the checked local deck endpoints, retaining overlap onto each support.
			supportA.localPos=supportA.part.CFrame:PointToObjectSpace(span.from)
			supportB.localPos=supportB.part.CFrame:PointToObjectSpace(span.to)
		end
	end
	used(char, def, player, tool, 0.5)
	local previous=routeBridges[char] if previous then endBridge(char,previous) end
	local old = bridges[char]
	if old and old.Parent then fxAll("mvBridgeEnd", def.id, old) old:Destroy() end
	local m = MV.buildBridge(span, T, ownerId)
	m.Parent = folder()
	bridges[char] = m
	routeBridges[char]=(supportA and supportB) and bridgeRecord(m,supportA,supportB,span,T) or nil
	MV.stats.bridges += 1
	fxAll("mvBridge", def.id, char, m, span.from, span.to, T.life, T.warn, span.reached)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvBridgeEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- ============================================================================================================
-- FLIGHTS: the server computes the path, the user's client flies it (a hit ends it)
-- ============================================================================================================
local function fly(char, root, def, player, tool, plan, kind, delay)
	used(char, def, player, tool, delay or 0.6)
	plan.id = def.id
	plan.k = kind
	plan.t = now()
	moveEv:FireClient(player, plan)
	MV.stats.flights += 1
	fxAll("mvUse", def.id, char, kind, plan.dur or plan.time or plan.window or 1, plan.dir)
	return true
end
MV.fly = fly
local function spring(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	return fly(char, root, def, player, tool, { up = T.up, fwd = look * T.fwd, grav = T.grav, maxTime = T.maxTime, dir = look }, "spring")
end
local function dash(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local d = Core.dashDir(dir, T.maxY) or lookDir(root, nil)
	return fly(char, root, def, player, tool, { dir = d, speed = T.speed, time = T.time, hang = T.hang, keep = T.keep }, "dash")
end
local function jet(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local d = Core.jetDir(dir, T.minY, T.maxY)
	return fly(char, root, def, player, tool, { dir = d, speed = T.speed, time = T.time, lift = T.lift, ramp = T.ramp, keep = T.keep }, "jet")
end
local function float(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	return fly(char, root, def, player, tool, { rise = T.rise, riseTime = T.riseTime, fall = T.fall, time = T.time }, "float")
end
local function airjump(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	return fly(char, root, def, player, tool, { window = T.window, jumps = T.jumps, power = T.power, gap = T.gap }, "airjump")
end
local function cannon(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local spot, dist = Core.cannonSpot(castFn(), base, origin, dir, T)
	if not spot then return refuse(player, def.id, "No pillar there!") end
	local to = spot + Vector3.new(0, 3.05, 0)
	local dur = Core.arcTime(T, dist)
	local h = Core.arcApex(T, dist)
	return fly(char, root, def, player, tool, { from = base, to = to, dur = dur, h = h, dir = Core.unitFlat(to - root.Position) }, "arc", dur + 0.3)
end

-- ============================================================================================================
-- RECALL BELL (mark -> warp back)
-- ============================================================================================================
local marks = setmetatable({}, { __mode = "k" }) -- [char] = { pos, untilT, warping }
MV.marks = marks
local function recall(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local m = marks[char]
	if m and now() > m.untilT then marks[char] = nil m = nil end
	if not m then
		-- RING 1: mark the ground you stand on (no use spent)
		local g = Core.groundAt(castFn(), root.Position, root.Position.Y, T.markTol)
		if not g then return refuse(player, def.id, "Stand on a pillar to ring it!") end
		local binding=Core.bindSupport(castFn(),g)
		if not binding then return refuse(player,def.id,"Stand on solid ground!") end
		setCd(char, def.id, T.cooldown, player)
		marks[char] = { pos = g, support=binding, untilT = now() + T.window, routeGen=routeRound }
		MV.stats.marks += 1
		fxAll("mvMark", def.id, char, g, T.window, ownerId, binding.part, binding.localPos)
		local mine = marks[char]
		task.delay(T.window, function()
			if marks[char] == mine and not mine.warping then marks[char] = nil fxAll("mvMarkEnd", def.id, char) end
		end)
		return true
	end
	if m.warping then return false end
	-- RING 2: warp back, if the spot still has ground under it (pillars collapse)
	local g = Core.resolveSupport(m.support,Workspace)
	if not g then
		marks[char] = nil
		fxAll("mvMarkEnd", def.id, char)
		return refuse(player, def.id, "Your spot is gone!")
	end
	m.warping = true
	setCd(char, def.id, T.windup + T.cooldown, player)
	fxAll("mvChime", def.id, char, T.windup)
	local knocked = false
	local conn = root.ChildAdded:Connect(function(c) if c.Name == "SOPItemKnock" then knocked = true end end)
	task.delay(T.windup, function()
		conn:Disconnect()
		if marks[char] ~= m then return end
		marks[char] = nil
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not root.Parent or not hum or hum.Health <= 0 then return end
		if knocked then
			fxAll("mvMarkEnd", def.id, char)
			refuse(player, def.id, "Interrupted!")
			return
		end
		local g2 = m.routeGen==routeRound and Core.resolveSupport(m.support,Workspace) or nil
		if not g2 then fxAll("mvMarkEnd", def.id, char) refuse(player, def.id, "Your spot is gone!") return end
		local from = root.Position
		consume(tool, def, 0.4)
		Lab.stats.swings += 1
		MV.stats.uses += 1
		MV.stats.recalls += 1
		local dest = teleport(char, root, g2, root.CFrame.LookVector)
		if player then moveEv:FireClient(player, { k = "tp", id = def.id, to = dest, face = flat(root.CFrame.LookVector) }) end
		fxAll("mvRecall", def.id, char, from, dest)
	end)
	return true
end

-- ============================================================================================================
-- ROUND 2 (lane itemsM2): Pogo Stick, Sky Stairs, Climbing Claws, Moon Milk
-- ============================================================================================================
local function pogo(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	return fly(char, root, def, player, tool, { time = T.time, base = T.base, step = T.step, max = T.max, fwd = T.fwd }, "pogo")
end
local function claws(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if char:GetAttribute("LabBubbled") then return refuse(player, def.id, "Bubbled!") end
	local T = def.lab
	return fly(char, root, def, player, tool, { window = T.window, climb = T.climb, stamina = T.stamina, clings = T.clings,
		reach = T.reach, slide = T.slide, vaultUp = T.vaultUp, vaultIn = T.vaultIn, vaultTime = T.vaultTime, kick = T.kick, kickUp = T.kickUp }, "claws")
end
local function moon(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if char:GetAttribute("LabBubbled") then return refuse(player, def.id, "Bubbled!") end
	local T = def.lab
	return fly(char, root, def, player, tool, { time = T.time, lift = T.lift, maxFall = T.maxFall }, "moon")
end

-- SKY STAIRS (anchored staircase: look-only steps over one invisible walkable ramp + a landing)
local stairs = setmetatable({}, { __mode = "k" }) -- [char] = model
MV.stairs = stairs
local GLASS = Color3.fromRGB(205, 236, 255)
function MV.buildStairs(plan, T, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvStairs"
	m:SetAttribute("MvOwner", ownerId)
	local parts = Core.stairsParts(plan, T)
	local i = 0
	for _, s in ipairs(parts) do
		local p = Instance.new("Part")
		if s.name == "Step" then i += 1 p.Name = "Step" .. i else p.Name = s.name end
		p.Size = s.size
		p.CFrame = s.cf
		p.Anchored = true
		p.CanCollide = s.collide
		p.CanQuery = s.collide
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if s.ramp then
			p.Transparency = 1
			p.Material = Enum.Material.SmoothPlastic
		elseif s.glow then
			p.Material = Enum.Material.Neon
			p.Color = color
		else
			p.Material = Enum.Material.Glass
			p.Color = GLASS
			p.Transparency = 0.25
		end
		p.Parent = m
	end
	return m
end
local function skyStairs(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	local plan, why = Core.stairsPlan(castFn(), base, look, T)
	if not plan then return refuse(player, def.id, why == "air" and "Stand on something first!" or "Something's in the way!") end
	used(char, def, player, tool, 0.5)
	local old = stairs[char]
	if old and old.Parent then fxAll("mvStairsEnd", def.id, old) old:Destroy() end
	local m = MV.buildStairs(plan, T, ownerId, def.color or Color3.fromRGB(110, 200, 255))
	m.Parent = folder()
	stairs[char] = m
	-- v732: the staircase stands on its pillar; it follows the pillar and goes when the pillar goes
	do
		local b = Core.bindSupport(castFn(), base)
		local refp = m:FindFirstChild("Step1") or m.PrimaryPart
		if b and refp then followStart(m, b, refp.CFrame, def.id, "mvStairsEnd") end
	end
	MV.stats.stairs = (MV.stats.stairs or 0) + 1
	fxAll("mvStairs", def.id, char, m, plan.n, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvStairsEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- ============================================================================================================
-- ROUND 2b (lane itemsM2): Zipline Gun, Warp Pads
-- ============================================================================================================
local zips = setmetatable({}, { __mode = "k" }) -- [char] = model
MV.zips = zips
local ROPE_C = Color3.fromRGB(70, 60, 50)
local POST_C = Color3.fromRGB(120, 125, 140)
function MV.buildZip(plan, T, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvZip"
	m:SetAttribute("MvOwner", ownerId)
	m:SetAttribute("ZipA", plan.a)
	m:SetAttribute("ZipB", plan.b)
	m:SetAttribute("ZipSpeed", T.speed)
	m:SetAttribute("ZipHang", T.hang)
	m:SetAttribute("ZipGrab", T.grabR)
	local function part(name, size, cf, col, mat, collide)
		local p = Instance.new("Part")
		p.Name = name p.Size = size p.CFrame = cf p.Color = col p.Material = mat or Enum.Material.SmoothPlastic
		p.Anchored = true p.CanCollide = collide or false p.CanQuery = collide or false p.CanTouch = false p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	-- posts (look only: they never block a walk), the rope, a bright tag at each end
	local function post(ground, top)
		local h = top.Y - ground.Y + 0.6
		part("Post", Vector3.new(h, 0.6, 0.6), CFrame.new(ground + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), POST_C, Enum.Material.Metal)
		part("Cap", Vector3.new(0.9, 0.9, 0.9), CFrame.new(top), color, Enum.Material.Neon).Shape = Enum.PartType.Ball
	end
	post(plan.groundA, plan.a)
	post(plan.groundB, plan.b)
	local L = (plan.b - plan.a).Magnitude
	local rope = part("Rope", Vector3.new(0.22, 0.22, L), CFrame.lookAt((plan.a + plan.b) / 2, plan.b), ROPE_C, Enum.Material.Fabric)
	m.PrimaryPart = rope
	return m
end
local function zipline(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local plan, why = Core.zipPlan(castFn(), base, origin, dir, T)
	if not plan then
		local msg = ({ air = "Stand on a pillar first!", uphill = "Ziplines only go across or down!", blocked = "Something's in the way!" })[why] or "No pillar there!"
		return refuse(player, def.id, msg)
	end
	local old = zips[char]
	if old and old.Parent then fxAll("mvZipEnd", def.id, old) old:Destroy() end
	routeBridges[{ char, "zip" }] = nil -- a replaced zip's route record goes with it (the new one is bound below)
	local m = MV.buildZip(plan, T, ownerId, def.color or Color3.fromRGB(255, 215, 70))
	m:SetAttribute("ZipUntil", Workspace:GetServerTimeNow() + T.life)
	m.Parent = folder()
	zips[char] = m
	-- v732: BOTH endpoints ride their own pillars (they can move independently): the zip reframes and stretches between
	-- the resolved endpoints every route tick, updates ZipA/ZipB for the client grab, and ends with mvZipEnd if either
	-- support sinks or crumbles. A zip that cannot bind both ends keeps the old static behavior.
	do
		local bA = plan.groundA and Core.bindSupport(castFn(), plan.groundA)
		local bB = plan.groundB and Core.bindSupport(castFn(), plan.groundB)
		if bA and bB then
			bA.localPos = bA.part.CFrame:PointToObjectSpace(plan.a)
			bB.localPos = bB.part.CFrame:PointToObjectSpace(plan.b)
			local rec = bridgeRecord(m, bA, bB, { from = plan.a, to = plan.b }, { maxDist = T.maxDist, upTol = T.upTol, downTol = T.downTol })
			if rec then
				rec.id, rec.endKind = def.id, "mvZipEnd"
				routeBridges[{ char, "zip" }] = rec -- table key: never collides with the owner's one real bridge
			end
		end
	end
	MV.stats.zips = (MV.stats.zips or 0) + 1
	fxAll("mvZip", def.id, char, m, plan.a, plan.b, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvZipEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	local dur = plan.len / T.speed
	return fly(char, root, def, player, tool, { from = base, via = plan.aR, to = plan.bR, speed = T.speed, dur = dur, dir = (plan.bR - plan.aR).Unit, zip = m }, "zip", dur + 0.3)
end

-- WARP PADS: a linked pair; anyone who steps onto one comes out of the other (the server moves them, then tells their client)
local pads = setmetatable({}, { __mode = "k" }) -- [char] = { model, A, B, untilT, inside = { [char] = pad } }
MV.pads = pads
local PAD_C = Color3.fromRGB(80, 230, 200)
function MV.buildPads(gA, gB, T, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvWarpPads"
	m:SetAttribute("MvOwner", ownerId)
	local list = {}
	for i, g in ipairs({ gA, gB }) do
		local p = Instance.new("Part")
		p.Name = i == 1 and "PadA" or "PadB"
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(0.35, T.radius * 2, T.radius * 2)
		p.CFrame = CFrame.new(g + Vector3.new(0, 0.18, 0)) * CFrame.Angles(0, 0, math.rad(90))
		p.Color = color
		p.Material = Enum.Material.Neon
		p.Transparency = 0.15
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Parent = m
		local rim = p:Clone()
		rim.Name = p.Name .. "Rim"
		rim.Size = Vector3.new(0.3, T.radius * 2 + 0.7, T.radius * 2 + 0.7)
		rim.CFrame = p.CFrame * CFrame.new(-0.04, 0, 0)
		rim.Color = Color3.fromRGB(40, 50, 70)
		rim.Material = Enum.Material.Metal
		rim.Transparency = 0
		rim.Parent = m
		list[i] = p
	end
	return m, list[1], list[2]
end
local function fighters()
	local list = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(list, { char = pl.Character, player = pl }) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do table.insert(list, { char = m }) end end
	return list
end
MV.fighters = fighters
local function onPad(root, padPos, T)
	local d = root.Position - padPos
	return Vector3.new(d.X, 0, d.Z).Magnitude <= T.radius + 0.3 and d.Y > -1 and d.Y < 5.5
end
function MV.padStep()
	local t = now()
	for owner, pr in pairs(pads) do
		local a=Core.resolveSupport(pr.supportA,Workspace) local b=Core.resolveSupport(pr.supportB,Workspace)
		if a and b and pr.model.Parent then
			for _,p in ipairs(pr.model:GetChildren()) do if p:IsA("BasePart") then
				local old,new
				if p.Name=="PadA" or p.Name=="PadARim" then old,new=pr.A,a else old,new=pr.B,b end
				p.CFrame=p.CFrame+(new-old)
			end end
			pr.A,pr.B=a,b
		end
		if not a or not b or t > pr.untilT or not pr.model.Parent then
			if pr.model.Parent then fxAll("mvWarpPadsEnd",pr.id,pr.model) pr.model:Destroy() end
			pads[owner] = nil
		else
			for _, f in ipairs(fighters()) do
				local ch = f.char
				local r = ch:FindFirstChild("HumanoidRootPart")
				local hum = ch:FindFirstChildOfClass("Humanoid")
				-- not while a hit is pushing them (a pad never cuts a hit's push short), bubbled, mid-leap or chained by the Kettlebell
				local busy = ch:GetAttribute("LabBubbled") or ch:GetAttribute("LabLeaping") or (ch:GetAttribute("SOPChainUntil") or 0) > t
					or ch:GetAttribute("CTornadoCaught")
					or (r and (r:FindFirstChild("SOPItemKnock") or r:FindFirstChild("LabLeapBV") or r:FindFirstChild("CTornadoBV")
						or r:FindFirstChild("CGrabBV") or r:FindFirstChild("CLassoBV")))
				if r and hum and hum.Health > 0 and not busy then
					local onA, onB = onPad(r, pr.A, pr.T), onPad(r, pr.B, pr.T)
					local was = pr.inside[ch]
					if was and not (was == "A" and onA) and not (was == "B" and onB) then pr.inside[ch] = nil was = nil end
					if not was and (onA or onB) then
						local from = r.Position
						local toG = onA and pr.B or pr.A
						-- the far pad must still have ground under it (pillars sink)
						local g = Core.groundAt(castFn(), toG + Vector3.new(0, 1, 0), toG.Y + 2, 6)
						if g then
							local dest = teleport(ch, r, g, r.CFrame.LookVector)
							pr.inside[ch] = onA and "B" or "A"
							MV.stats.warps = (MV.stats.warps or 0) + 1
							if f.player then moveEv:FireClient(f.player, { k = "tp", id = pr.id, to = dest, face = flat(r.CFrame.LookVector) }) end
							fxAll("mvWarp", pr.id, ch, from, dest)
						end
					end
				end
			end
		end
	end
end
local padAcc = 0
RunService.Heartbeat:Connect(function(dt)
	padAcc += dt
	if padAcc < 0.1 then return end
	padAcc = 0
	for owner,e in pairs(routeBridges) do
		if not e.model.Parent then
			routeBridges[owner]=nil -- expired/replaced: its own End FX already fired
		elseif not updateBridge(e) then
			endBridge(owner,e)
		elseif e.endKind == "mvZipEnd" and e.lastA then
			e.model:SetAttribute("ZipA", e.lastA) e.model:SetAttribute("ZipB", e.lastB) -- client grab follows the moved ends
		end
	end
	local okF, errF = pcall(stepFollow)
	if not okF then warn("[MovementItems] follow: " .. tostring(errF)) end
	if next(pads) == nil then return end
	local ok, err = pcall(MV.padStep)
	if not ok then warn("[MovementItems] pads: " .. tostring(err)) end
end)
local function warpPads(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if char:GetAttribute("LabBubbled") then return refuse(player, def.id, "Bubbled!") end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local gA = Core.groundAt(castFn(), base, base.Y - 1.5, 4.5)
	if not gA then return refuse(player, def.id, "Stand on a pillar first!") end
	local gB = Core.blinkSpot(castFn(), base, origin, dir, T)
	if not gB or flat(gB - gA).Magnitude < T.minDist then return refuse(player, def.id, "Aim further away!") end
	local supportA,supportB=Core.bindSupport(castFn(),gA),Core.bindSupport(castFn(),gB)
	if not supportA or not supportB then return refuse(player,def.id,"Both pads need solid ground!") end
	used(char, def, player, tool, 0.5)
	local old = pads[char]
	if old and old.model.Parent then fxAll("mvWarpPadsEnd", def.id, old.model) old.model:Destroy() end
	local m = MV.buildPads(gA, gB, T, ownerId, def.color or PAD_C)
	m.Parent = folder()
	-- you're standing on pad A: you only warp once you step off it and back on
	pads[char] = { model = m, A = gA, B = gB, untilT = now() + T.life, T = T, id = def.id, supportA=supportA, supportB=supportB, inside = { [char] = "A" } }
	MV.stats.padPairs = (MV.stats.padPairs or 0) + 1
	fxAll("mvWarpPads", def.id, char, m, gA, gB, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvWarpPadsEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- ============================================================================================================
-- ROUND 2c (lane itemsM2): Updraft Vent
-- ============================================================================================================
local vents = setmetatable({}, { __mode = "k" }) -- [char] = part
MV.vents = vents
function MV.buildVent(spot, T, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvVent"
	m:SetAttribute("MvOwner", ownerId)
	m:SetAttribute("VentPos", spot)
	m:SetAttribute("VentR", T.radius)
	m:SetAttribute("VentHover", T.hover)
	m:SetAttribute("VentTop", T.top)
	m:SetAttribute("VentCatch", T.catch)
	m:SetAttribute("VentRise", T.rise)
	m:SetAttribute("VentSink", T.sink)
	m:SetAttribute("VentGain", T.gain)
	local function part(name, shape, size, cf, col, mat, tr)
		local p = Instance.new("Part")
		p.Name = name p.Shape = shape p.Size = size p.CFrame = cf p.Color = col p.Material = mat p.Transparency = tr or 0
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	local flatCF = CFrame.new(spot + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local base = part("Base", Enum.PartType.Cylinder, Vector3.new(0.6, 5.2, 5.2), flatCF, Color3.fromRGB(70, 80, 95), Enum.Material.Metal)
	part("Grill", Enum.PartType.Cylinder, Vector3.new(0.65, 4.2, 4.2), flatCF, color, Enum.Material.Neon, 0.25)
	for i = 0, 2 do
		part("Blade", Enum.PartType.Block, Vector3.new(0.12, 0.5, 4), CFrame.new(spot + Vector3.new(0, 0.66, 0)) * CFrame.Angles(0, math.rad(60 * i), math.rad(12)), Color3.fromRGB(220, 230, 240), Enum.Material.Metal)
	end
	-- the wind column, faint, so everyone sees where it lifts
	part("Column", Enum.PartType.Cylinder, Vector3.new(T.top, T.radius * 2, T.radius * 2), CFrame.new(spot + Vector3.new(0, T.top / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.ForceField, 0.75)
	m.PrimaryPart = base
	return m
end
local function updraft(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local spot = Core.cloudSpot(castFn(), base, origin, dir, T)
	if not spot or not Core.finite(spot) then return refuse(player, def.id, "Can't put a vent there!") end
	used(char, def, player, tool, 0.4)
	local old = vents[char]
	if old and old.Parent then fxAll("mvVentEnd", def.id, old) old:Destroy() end
	local m = MV.buildVent(spot, T, ownerId, def.color or Color3.fromRGB(150, 220, 255))
	m:SetAttribute("VentUntil", Workspace:GetServerTimeNow() + T.life)
	m.Parent = folder()
	vents[char] = m
	-- v732: a vent placed on a pillar rides it (a vent floating over the gap stays put, as before); updates VentPos too
	do
		local b = Core.bindSupport(castFn(), spot)
		if b then followStart(m, b, CFrame.new(spot), def.id, "mvVentEnd", nil, { { attr = "VentPos", at = spot } }) end
	end
	MV.stats.vents = (MV.stats.vents or 0) + 1
	fxAll("mvVent", def.id, char, m, spot, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvVentEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- HOVER BOARD (lane itemsM2): a 6 s ride on the user's own client
local function hoverBoard(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	return fly(char, root, def, player, tool, { time = T.time, speed = T.speed, accel = T.accel, decel = T.decel, turn = T.turn,
		hover = T.hover, sink = T.sink, hop = T.hop, grav = T.grav, stepUp = T.stepUp, dir = look }, "board")
end

-- TRAMPOLINE (lane itemsM2): a look-only trampoline (its mat is the one solid part, so you land on it); every client
-- bounces its own body when it lands on a live one
local tramps = setmetatable({}, { __mode = "k" })
MV.tramps = tramps
function MV.buildTramp(g, T, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvTramp"
	m:SetAttribute("MvOwner", ownerId)
	m:SetAttribute("TrampPos", g + Vector3.new(0, T.height, 0))
	m:SetAttribute("TrampR", T.radius)
	m:SetAttribute("TrampBase", T.base)
	m:SetAttribute("TrampAdd", T.add)
	m:SetAttribute("TrampMax", T.max)
	m:SetAttribute("TrampChain", T.chain)
	local function part(name, shape, size, cf, col, mat, collide)
		local p = Instance.new("Part")
		p.Name = name p.Shape = shape p.Size = size p.CFrame = cf p.Color = col p.Material = mat
		p.Anchored = true p.CanCollide = collide or false p.CanQuery = collide or false p.CanTouch = false p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	local R, h = T.radius, T.height
	local rot = CFrame.Angles(0, 0, math.rad(90))
	part("Frame", Enum.PartType.Cylinder, Vector3.new(0.5, R * 2 + 0.8, R * 2 + 0.8), CFrame.new(g + Vector3.new(0, h - 0.25, 0)) * rot, Color3.fromRGB(60, 120, 230), Enum.Material.SmoothPlastic)
	local mat = part("Mat", Enum.PartType.Cylinder, Vector3.new(0.3, R * 2, R * 2), CFrame.new(g + Vector3.new(0, h - 0.1, 0)) * rot, Color3.fromRGB(30, 30, 38), Enum.Material.Fabric, true)
	for i = 0, 3 do
		local a = math.rad(45 + 90 * i)
		local off = Vector3.new(math.cos(a), 0, math.sin(a)) * (R * 0.85)
		part("Leg", Enum.PartType.Block, Vector3.new(0.3, h, 0.3), CFrame.new(g + off + Vector3.new(0, h / 2 - 0.2, 0)), Color3.fromRGB(150, 155, 165), Enum.Material.Metal)
	end
	part("Pad", Enum.PartType.Cylinder, Vector3.new(0.52, R * 2 + 0.9, R * 2 + 0.9), CFrame.new(g + Vector3.new(0, h - 0.24, 0)) * rot, color, Enum.Material.Neon).Transparency = 0.55
	m.PrimaryPart = mat
	return m
end
local function trampoline(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local g = Core.blinkSpot(castFn(), base, origin, dir, T)
	if not g then
		-- nothing in reach under the crosshair: at your feet
		g = Core.groundAt(castFn(), base, base.Y - 1.5, 4.5)
	end
	if not g then return refuse(player, def.id, "Needs ground!") end
	-- not on someone (they'd be stuck in the mat)
	for _, f in ipairs(fighters()) do
		local r = f.char ~= char and f.char:FindFirstChild("HumanoidRootPart")
		if r and flat(r.Position - g).Magnitude < T.radius + 1.2 and math.abs(r.Position.Y - 3 - g.Y) < 3 then return refuse(player, def.id, "Someone's in the way!") end
	end
	used(char, def, player, tool, 0.4)
	local old = tramps[char]
	if old and old.Parent then fxAll("mvTrampEnd", def.id, old) old:Destroy() end
	local m = MV.buildTramp(g, T, ownerId, def.color or Color3.fromRGB(80, 200, 120))
	m:SetAttribute("TrampUntil", Workspace:GetServerTimeNow() + T.life)
	m.Parent = folder()
	tramps[char] = m
	MV.stats.tramps = (MV.stats.tramps or 0) + 1
	fxAll("mvTramp", def.id, char, m, g, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvTrampEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- ROPE LADDER (lane itemsM2): a TrussPart hung down the pillar's side; climbing it is Roblox's own (every device)
local ladders = setmetatable({}, { __mode = "k" })
MV.ladders = ladders
function MV.buildLadder(plan, T, ownerId)
	local m = Instance.new("Model")
	m.Name = "MvLadder"
	m:SetAttribute("MvOwner", ownerId)
	local cf = CFrame.lookAt(plan.center, plan.center + plan.n)
	local tr = Instance.new("TrussPart")
	tr.Name = "Ladder"
	tr.Size = Vector3.new(2, plan.len, 2)
	tr.CFrame = cf
	tr.Color = Color3.fromRGB(150, 105, 60)
	tr.Material = Enum.Material.Wood
	tr.Anchored = true
	tr.CanCollide = true
	tr.CanTouch = false
	tr.CastShadow = false
	pcall(function() tr.Style = Enum.Style.NoSupports end)
	tr.Parent = m
	-- rope rails + a bar over the edge (look only)
	for _, sx in ipairs({ -1.1, 1.1 }) do
		local r = Instance.new("Part")
		r.Name = "Rope"
		r.Size = Vector3.new(0.25, plan.len, 0.25)
		r.CFrame = cf * CFrame.new(sx, 0, 0)
		r.Color = Color3.fromRGB(205, 175, 120)
		r.Material = Enum.Material.Fabric
		r.Anchored = true r.CanCollide = false r.CanQuery = false r.CanTouch = false r.CastShadow = false
		r.Parent = m
	end
	local bar = Instance.new("Part")
	bar.Name = "Hook"
	bar.Size = Vector3.new(3, 0.35, 0.35)
	bar.CFrame = CFrame.lookAt(plan.edgeP + Vector3.new(0, 0.25, 0) - plan.n * 0.4, plan.edgeP + Vector3.new(0, 0.25, 0) - plan.n * 0.4 + plan.n)
	bar.Color = Color3.fromRGB(90, 95, 110)
	bar.Material = Enum.Material.Metal
	bar.Anchored = true bar.CanCollide = false bar.CanQuery = false bar.CanTouch = false
	bar.Parent = m
	m.PrimaryPart = tr
	return m
end
local function ropeLadder(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local _, dir, base = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	local plan, why = Core.ladderPlan(castFn(), base, look, T)
	if not plan then
		return refuse(player, def.id, ({ air = "Stand on a pillar first!", noedge = "Face the edge!", blocked = "Something's in the way!" })[why] or "Face the edge!")
	end
	used(char, def, player, tool, 0.4)
	local old = ladders[char]
	if old and old.Parent then fxAll("mvLadderEnd", def.id, old) old:Destroy() end
	local m = MV.buildLadder(plan, T, ownerId)
	m.Parent = folder()
	ladders[char] = m
	-- v732: the ladder hangs off its pillar's side; it follows the pillar and goes when the pillar goes
	do
		local b = plan.edgeP and Core.bindSupport(castFn(), plan.edgeP)
		if b and m.PrimaryPart then followStart(m, b, m.PrimaryPart.CFrame, def.id, "mvLadderEnd") end
	end
	MV.stats.ladders = (MV.stats.ladders or 0) + 1
	fxAll("mvLadder", def.id, char, m, plan.edgeP, plan.n, plan.len, T.life, T.warn)
	task.delay(T.life, function()
		if m.Parent then fxAll("mvLadderEnd", def.id, m) m:Destroy() end
	end)
	Debris:AddItem(m, T.life + 2)
	return true
end

-- BOTS on shared movement objects (players' own clients handle players): bots bounce on trampolines and ride updrafts too
local botTramp = setmetatable({}, { __mode = "k" }) -- [bot] = { last, n }
function MV.botStep()
	local bots = Workspace:FindFirstChild("Bots")
	local f = Workspace:FindFirstChild("MovementItems")
	if not bots then return end
	local t = now()
	local sNow = Workspace:GetServerTimeNow()
	for _, b in ipairs(bots:GetChildren()) do
		local r = b:FindFirstChild("HumanoidRootPart")
		local hum = b:FindFirstChildOfClass("Humanoid")
		if r and hum and hum.Health > 0 then
			local busy = r:FindFirstChild("SOPItemKnock") or r:FindFirstChild("LabLeapBV") or r:FindFirstChild("CTornadoBV")
				or r:FindFirstChild("CGrabBV") or r:FindFirstChild("CLassoBV") or b:GetAttribute("LabBubbled")
			local inVent = false
			if f and not busy then
				for _, z in ipairs(f:GetChildren()) do
					if z.Name == "MvTramp" and (z:GetAttribute("TrampUntil") or 0) > sNow then
						local c0 = z:GetAttribute("TrampPos")
						local st = botTramp[b] or { last = -10, n = 0 }
						local feet = r.Position.Y - rideH(b, r)
						local v = r.AssemblyLinearVelocity
						if typeof(c0) == "Vector3" and t - st.last > 0.3 and v.Y <= 3 and flat(r.Position - c0).Magnitude <= (z:GetAttribute("TrampR") or 3.6)
							and feet > c0.Y - 0.8 and feet < c0.Y + 1.4 then
							st.n = (t - st.last < (z:GetAttribute("TrampChain") or 1.6)) and st.n + 1 or 1
							st.last = t
							botTramp[b] = st
							local vy = math.min((z:GetAttribute("TrampBase") or 70) + (z:GetAttribute("TrampAdd") or 12) * (st.n - 1), z:GetAttribute("TrampMax") or 106)
							pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
							r.AssemblyLinearVelocity = Vector3.new(v.X, vy, v.Z)
							MV.stats.botBounces = (MV.stats.botBounces or 0) + 1
						end
					elseif z.Name == "MvVent" and (z:GetAttribute("VentUntil") or 0) > sNow and not inVent then
						local c0 = z:GetAttribute("VentPos")
						if typeof(c0) == "Vector3" then
							local dy = r.Position.Y - c0.Y
							if flat(r.Position - c0).Magnitude <= (z:GetAttribute("VentR") or 5) and dy <= (z:GetAttribute("VentTop") or 22) + 2 and dy >= -(z:GetAttribute("VentCatch") or 34) then
								inVent = true
								local bv = r:FindFirstChild("MvVentBV")
								if not bv then
									bv = Instance.new("BodyVelocity")
									bv.Name = "MvVentBV"
									bv.MaxForce = Vector3.new(0, 1e5, 0)
									bv.P = 6000
									bv.Parent = r
								end
								bv.Velocity = Vector3.new(0, math.clamp((c0.Y + (z:GetAttribute("VentHover") or 16) - r.Position.Y) * (z:GetAttribute("VentGain") or 2.6),
									-(z:GetAttribute("VentSink") or 8), z:GetAttribute("VentRise") or 34), 0)
							end
						end
					end
				end
			end
			if not inVent then local bv = r:FindFirstChild("MvVentBV") if bv then bv:Destroy() end end
		end
	end
end
local botAcc = 0
RunService.Heartbeat:Connect(function(dt)
	botAcc += dt
	if botAcc < 0.05 then return end
	botAcc = 0
	local ok, err = pcall(MV.botStep)
	if not ok then warn("[MovementItems] bots: " .. tostring(err)) end
end)

-- SWING HOOK (lane itemsM2): the swing itself rides the user's own client; the server draws the rope (pivot -> the
-- swinger) for everyone and drops it the moment a hit (or any other mover) takes them
local swings = setmetatable({}, { __mode = "k" }) -- [char] = { model, rope, untilT }
MV.swings = swings
local function buildSwing(plan, ownerId, color)
	local m = Instance.new("Model")
	m.Name = "MvSwing"
	m:SetAttribute("MvOwner", ownerId)
	local function part(name, size, cf, col, mat, shape)
		local p = Instance.new("Part")
		p.Name = name p.Size = size p.CFrame = cf p.Color = col p.Material = mat or Enum.Material.SmoothPlastic
		if shape then p.Shape = shape end
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Parent = m
		return p
	end
	part("Hook", Vector3.new(0.4, 1.6, 0.4), CFrame.new(plan.P + Vector3.new(0, 0.6, 0)), Color3.fromRGB(150, 155, 170), Enum.Material.Metal)
	part("Glow", Vector3.new(1.4, 1.4, 1.4), CFrame.new(plan.P + Vector3.new(0, 1.5, 0)), color, Enum.Material.Neon, Enum.PartType.Ball).Transparency = 0.3
	local rope = part("Rope", Vector3.new(0.2, 0.2, plan.rS), CFrame.lookAt((plan.P + plan.S) / 2, plan.S), Color3.fromRGB(205, 175, 120), Enum.Material.Fabric)
	m.PrimaryPart = rope
	return m, rope
end
local function swingHook(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local _, dir, base = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	local plan, why = Core.swingPlan(castFn(), base, look, T)
	if not plan then
		return refuse(player, def.id, ({ air = "Stand on a pillar first!", noedge = "Face the edge!", noground = "No pillar in reach!", blocked = "Something's in the way!" })[why] or "No pillar in reach!")
	end
	local via = math.max(0, (plan.S - base).Magnitude - 1.5) / T.toEdge
	local old = swings[char]
	if old and old.model.Parent then old.model:Destroy() end
	local m, rope = buildSwing(plan, ownerId, def.color or Color3.fromRGB(240, 170, 60))
	m.Parent = folder()
	local sw = { model = m, rope = rope, P = plan.P, untilT = now() + via + plan.time + 0.4 }
	swings[char] = sw
	MV.stats.swings = (MV.stats.swings or 0) + 1
	Debris:AddItem(m, via + plan.time + 3)
	return fly(char, root, def, player, tool, { S = plan.S, E = plan.E, P = plan.P, u = plan.u, thS = plan.thS, thE = plan.thE,
		rS = plan.rS, rE = plan.rE, time = plan.time, via = via, toEdge = T.toEdge, boostF = T.boostF, boostUp = T.boostUp,
		dur = via + plan.time }, "swing", via + plan.time + 0.3)
end
function MV.swingStep()
	local t = now()
	for char, sw in pairs(swings) do
		local r = char.Parent and char:FindFirstChild("HumanoidRootPart")
		local off = not r or t > sw.untilT or not sw.model.Parent
		if r and not off then
			for _, nm in ipairs({ "SOPItemKnock", "LabLeapBV", "CTornadoBV", "CGrabBV", "CLassoBV", "LabBubbleBV" }) do
				if r:FindFirstChild(nm) then off = true break end
			end
		end
		if off then
			swings[char] = nil
			if sw.model.Parent then fxAll("mvSwingEnd", "SwingHook", sw.model) sw.model:Destroy() end
		elseif sw.rope.Parent then
			local hand = r.Position + Vector3.new(0, 1.6, 0)
			local L = math.max(0.2, (hand - sw.P).Magnitude)
			sw.rope.Size = Vector3.new(0.2, 0.2, L)
			sw.rope.CFrame = CFrame.lookAt((hand + sw.P) / 2, hand)
		end
	end
end
RunService.Heartbeat:Connect(function()
	if next(swings) == nil then return end
	local ok, err = pcall(MV.swingStep)
	if not ok then warn("[MovementItems] swing: " .. tostring(err)) end
end)

-- ============================================================================================================
-- DAY PASS (Nov 2 2026, lane day): Stomp Boots (hop + slam + landing shockwave), Rewind Hourglass (back ~3 s)
-- ============================================================================================================
local CombatUtil = nil
pcall(function() CombatUtil = require(game:GetService("ServerScriptService"):WaitForChild("CombatUtil", 5)) end)
-- the landing shockwave: everyone (never the owner: CombatUtil.inRadius skips it) within T.radius whose feet are near the
-- landing height is knocked straight away from the landing point, through Lab.hit (protection, parry, Tank, kill credit)
function MV.stompWave(char, def, spot, knocker, ownerId)
	local T = def.lab
	fxAll("mvStomp", def.id, char, spot, T.radius)
	if not CombatUtil or not Lab.hit then return 0 end
	local n = 0
	for _, e in ipairs(CombatUtil.inRadius(spot, char, T.radius + 3)) do
		local off = e.root.Position - spot
		local f = flat(off)
		local feetY = e.root.Position.Y - 3
		if f.Magnitude <= T.radius and math.abs(feetY - spot.Y) <= T.dy then
			local dir = f.Magnitude > 0.3 and f.Unit or Core.unitFlat(e.root.Position - char:GetPivot().Position, Vector3.new(0, 0, 1))
			local ok = pcall(Lab.hit, e, dir, T.knock, T.lift, knocker, ownerId, def.id, "wave")
			if ok then n += 1 end
		end
	end
	MV.stats.stompHits = (MV.stats.stompHits or 0) + n
	return n
end
local function stomp(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local g = Core.groundAt(castFn(), root.Position, root.Position.Y, T.reach)
	if not g then return refuse(player, def.id, "No pillar under you!") end
	local h = rideH(char, root)
	local onGround = (root.Position.Y - g.Y) <= h + 1.2
	fly(char, root, def, player, tool, { up = onGround and T.hop or T.airUp, fwd = Vector3.zero, grav = T.grav, maxTime = T.maxTime,
		dir = lookDir(root, nil) }, "spring", 0.6)
	MV.stats.stomps = (MV.stats.stomps or 0) + 1
	-- the landing (the client flies its own body; we watch it come down): seen in the air first, then on the ground again
	local t0 = now()
	local seenAir = not onGround
	local hum = char:FindFirstChildOfClass("Humanoid")
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local ok, err = pcall(function()
			if not char.Parent or not root.Parent or not hum or hum.Health <= 0 then conn:Disconnect() return end
			if root:FindFirstChild("SOPItemKnock") then conn:Disconnect() return end -- knocked out of the stomp: no shockwave
			local g2 = Core.groundAt(castFn(), root.Position, root.Position.Y, h + 1.4)
			if not g2 then seenAir = true end
			if g2 and seenAir and now() - t0 > 0.12 then
				conn:Disconnect()
				MV.stompWave(char, def, g2, knocker, ownerId)
			elseif now() - t0 > T.maxTime + 0.5 then
				-- never saw the hop come down (a lagging client): the stomp still lands where you stand, if on ground
				conn:Disconnect()
				if g2 then MV.stompWave(char, def, g2, knocker, ownerId) end
			end
		end)
		if not ok then conn:Disconnect() warn("[MovementItems] stomp: " .. tostring(err)) end
	end)
	return true
end

-- REWIND HOURGLASS: every T.every s each fighter's ground spot (only while standing on something) is kept for T.keep s
local trail = setmetatable({}, { __mode = "k" }) -- [char] = { {t, pos}, ... } oldest first
MV.rewindTrail = trail
local RW = nil
local function rwDef()
	if RW then return RW end
	local ok, Defs = pcall(function() return require(IS:WaitForChild("ItemDefs")) end)
	RW = ok and Defs and Defs.Items and Defs.Items.RewindHourglass and Defs.Items.RewindHourglass.lab or { keep = 5, every = 0.2 }
	return RW
end
local rwAcc = 0
function MV.sampleTrails()
	local T = rwDef()
	local t = now()
	for _, p in ipairs(Players:GetPlayers()) do
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			local list = trail[ch]
			if not list then list = {} trail[ch] = list end
			local g = Core.groundAt(castFn(), root.Position, root.Position.Y, rideH(ch, root) + 1.4)
			if g then table.insert(list, { t = t, pos = g, support = Core.bindSupport(castFn(), g) }) end -- OFFLINE TRIAL: remember WHICH pillar part, support-local
			while list[1] and t - list[1].t > T.keep do table.remove(list, 1) end
		end
	end
end
RunService.Heartbeat:Connect(function(dt)
	rwAcc += dt
	if rwAcc < (RW and RW.every or 0.2) then return end
	rwAcc = 0
	local ok, err = pcall(MV.sampleTrails)
	if not ok then warn("[MovementItems] rewind trail: " .. tostring(err)) end
end)
-- the spot to go back to: the newest kept spot at least T.back s old; with less history, the oldest one if it is at least
-- T.minBack s old. Only a spot that still has ground (pillars collapse).
-- OFFLINE TRIAL (Rewind Hourglass): a kept spot is bound to its pillar part (support-local), so a pillar that moved is followed and a pillar that
-- sank, tilted over, was destroyed, or is crumbling/collapsed (attributes set by the locked PillarCollapse system, read only here) is REFUSED, never
-- replaced by whatever now stands at the old world coordinates. Entries with no binding keep the original world-coordinate behavior.
local function rwUnsafe(part)
	local m = part
	while m and m ~= Workspace do
		if m:GetAttribute("SOPCollapsing") or m:GetAttribute("SOPCollapsed") then return true end
		m = m.Parent
	end
	return false
end
local function rwLanding(g, res, char)
	if not g then return nil end
	if res and res.Instance then
		if rwUnsafe(res.Instance) or res.Material == Enum.Material.Water then return nil end
	end
	if castFn()(g + Vector3.new(0, 1, 0), Vector3.new(0, 5, 0)) then return nil end -- headroom
	for _, f in ipairs(MV.fighters()) do
		local r = f.char ~= char and f.char:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - (g + Vector3.new(0, 3, 0))).Magnitude < 3.4 then return nil end -- somebody is standing there
	end
	return g
end
local function rwResolve(entry, char)
	local base = entry.pos
	local viaSupport = false
	if entry.support then
		if rwUnsafe(entry.support.part) then return nil end
		local resolved = Core.resolveSupport(entry.support, Workspace)
		if resolved then base = resolved viaSupport = true end
		-- bound support gone/tilted/sunk: the OLD world point may still be used ONLY if it independently finds a safe landing (below)
	end
	local g, res = Core.groundAt(castFn(), base + Vector3.new(0, 1, 0), base.Y + 2, 6)
	return rwLanding(g, res, char)
end
MV.rewindResolve = rwResolve
function MV.rewindSpot(char, T, t)
	local list = trail[char]
	if not list or #list == 0 then return nil end
	t = t or now()
	local pick = nil
	for i = #list, 1, -1 do
		if t - list[i].t >= T.back then pick = i break end
	end
	if not pick and t - list[1].t >= T.minBack then pick = 1 end
	if not pick then return nil end
	for i = pick, 1, -1 do -- that spot gone? an older one that still stands
		local g = rwResolve(list[i], char)
		if g then return g, list[i] end
	end
	return nil
end
local rewinding = setmetatable({}, { __mode = "k" })
local function rewind(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if rewinding[char] then return false end
	local T = def.lab
	local spot, spotEntry = MV.rewindSpot(char, T)
	if not spot then return refuse(player, def.id, "Nothing to rewind to yet!") end
	rewinding[char] = true
	setCd(char, def.id, T.windup + T.cooldown, player)
	fxAll("mvChime", def.id, char, T.windup)
	local knocked = false
	local conn = root.ChildAdded:Connect(function(c) if c.Name == "SOPItemKnock" then knocked = true end end)
	task.delay(T.windup, function()
		conn:Disconnect()
		rewinding[char] = nil
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not root.Parent or not hum or hum.Health <= 0 then return end
		if knocked then refuse(player, def.id, "Interrupted!") return end
		local g2 = MV.rewindResolve(spotEntry, char) -- re-resolved NOW: the pillar may have moved, sunk or crumbled during the whirr
		if not g2 then refuse(player, def.id, "That spot is gone!") return end
		local from = root.Position
		consume(tool, def, 0.4)
		Lab.stats.swings += 1
		MV.stats.uses += 1
		MV.stats.rewinds = (MV.stats.rewinds or 0) + 1
		local dest = teleport(char, root, g2, root.CFrame.LookVector)
		if player then moveEv:FireClient(player, { k = "tp", id = def.id, to = dest, face = flat(root.CFrame.LookVector) }) end
		fxAll("mvRecall", def.id, char, from, dest)
		trail[char] = {} -- a fresh trail from here (a second rewind does not bounce you back to where you just were)
	end)
	return true
end

-- ============================================================================================================
-- DAY 2 (Nov 2 2026, afternoon): Cloud Walkers (walk on air at your height for a few seconds), Pole Vault (a running
-- vault: the faster you run, the farther you fly), Bounce Helmet (bounce off people's heads for 10 s)
-- ============================================================================================================
-- CLOUD WALKERS: only from a pillar top (ground within reach below you): it's for walking across a gap, not a mid-fall save
local function airwalk(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local g = Core.groundAt(castFn(), root.Position, root.Position.Y, rideH(char, root) + T.reach)
	if not g then return refuse(player, def.id, "Start on a pillar!") end
	MV.stats.airwalks = (MV.stats.airwalks or 0) + 1
	return fly(char, root, def, player, tool, { time = T.time, warn = T.warn }, "airwalk")
end
-- POLE VAULT: the run speed the client reports is capped by what your legs can do (WalkSpeed, with a little slack)
function MV.vaultPlan(T, spd, walkSpeed)
	spd = tonumber(spd) or 0
	if spd ~= spd then spd = 0 end
	spd = math.clamp(spd, 0, math.min(math.max(0, (walkSpeed or 16) * 1.15 + 2), T.maxRun))
	local up = math.min(T.up + T.upPer * spd, T.maxUp)
	local fwd = math.min(T.fwd + T.fwdPer * spd, T.maxFwd)
	return up, fwd, spd
end
local function vault(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	if not canFly(char, player, def.id) then return false end
	local T = def.lab
	local g = Core.groundAt(castFn(), root.Position, root.Position.Y, rideH(char, root) + 2.5)
	if not g then return refuse(player, def.id, "Plant it on the ground!") end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ws = 16
	pcall(function() ws = hum.WalkSpeed end)
	local up, fwd = MV.vaultPlan(T, a.spd, ws)
	local _, dir = aimOf(char, root, a)
	local look = Core.unitFlat(dir, lookDir(root, nil))
	used(char, def, player, tool, 0.6)
	local plan = { id = def.id, k = "spring", t = now(), up = up, fwd = look * fwd, grav = T.grav, maxTime = T.maxTime, dir = look, rise = T.rise }
	moveEv:FireClient(player, plan)
	MV.stats.flights += 1
	MV.stats.vaults = (MV.stats.vaults or 0) + 1
	fxAll("mvUse", def.id, char, "vault", T.maxTime, look)
	return true
end
-- BOUNCE HELMET: the wearer's client sees its own feet land on a head and asks; the server checks it really is above
-- that fighter, close, and still wearing the helmet, then squashes them (Lab.hit: protection, parry, Tank, kill credit)
local helmets = setmetatable({}, { __mode = "k" }) -- [char] = { untilT, last, knocker, ownerId, def }
MV.helmets = helmets
local function helmet(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	helmets[char] = { untilT = now() + T.time, last = 0, lastT = {}, knocker = knocker, ownerId = ownerId, def = def, n = 0 }
	MV.stats.helmets = (MV.stats.helmets or 0) + 1
	return fly(char, root, def, player, tool, { time = T.time, bounce = T.bounce, catchR = T.catchR }, "helmet")
end
-- pure (tested): may this wearer bonk that target? positions are the roots
function MV.bonkOk(T, myRoot, theirRoot, sinceLast)
	if sinceLast < T.again then return false, "again" end
	local d = myRoot - theirRoot
	if Vector3.new(d.X, 0, d.Z).Magnitude > T.catchR + T.slack then return false, "far" end
	if d.Y < 1.2 or d.Y > 9 then return false, "height" end
	return true
end
function MV.bonk(player, target)
	local char = player and player.Character
	local h = char and helmets[char]
	if not h or now() > h.untilT + 0.3 then return false, "nohelmet" end
	if target == nil or target == char then return false, "target" end -- (only a model on the fighter list below counts)
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return false, "dead" end
	local T = h.def.lab
	local e = nil
	if CombatUtil then
		for _, c in ipairs(CombatUtil.inRadius(root.Position, char, 14)) do if c.model == target then e = c end end
	end
	if not e then return false, "notfighter" end
	local ok, why = MV.bonkOk(T, root.Position, e.root.Position, now() - h.last)
	if not ok then return false, why end
	-- v732 (design CSV BounceHelmet: "same-target cooldown prevents farming infinite bounce"): the same head can only
	-- feed you a bounce every againEach seconds; fresh heads keep the chain quick.
	if now() - (h.lastT[target] or -99) < (T.againEach or 1.2) then return false, "samehead" end
	h.last = now()
	h.lastT[target] = now()
	h.n += 1
	local dir = Core.unitFlat(e.root.Position - root.Position, lookDir(root, nil))
	local okH = Lab.hit and pcall(Lab.hit, e, dir, T.knock, T.lift, h.knocker, h.ownerId, h.def.id, "bonk")
	MV.stats.bonks = (MV.stats.bonks or 0) + 1
	fxAll("mvBonk", h.def.id, char, target, e.root.Position)
	return okH and true or false
end
local bonkAsk = setmetatable({}, { __mode = "k" })
if moveEv.OnServerEvent then moveEv.OnServerEvent:Connect(function(player, msg)
	if type(msg) ~= "table" or msg.k ~= "bonk" then return end
	if now() - (bonkAsk[player] or 0) < 0.1 then return end -- a flood of asks is dropped
	bonkAsk[player] = now()
	local ok, err = pcall(MV.bonk, player, msg.target)
	if not ok then warn("[MovementItems] bonk: " .. tostring(err)) end
end) end

-- ============================================================================================================
-- PILLAR POP (Nov 5): a stubby stone pillar pops up where you aim (same spot logic as the cloud); anyone can stand on it
-- ============================================================================================================
local pillars = setmetatable({}, { __mode = "k" }) -- [char] = list
local function pillar(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, player, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = aimOf(char, root, a)
	local top, under = Core.cloudSpot(castFn(), base, origin, dir, T)
	if not top then return refuse(player, def.id, "Can't pop a pillar there!") end
	if someoneIn(char, top, T.size / 2 + 1.5, 3.2, 4.5) then return refuse(player, def.id, "Someone's in the way!") end
	used(char, def, player, tool, 0.4)
	local p = Instance.new("Part")
	p.Name = "MvPillar"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(T.thick, T.size, T.size)
	p.CFrame = CFrame.new(top - Vector3.new(0, T.thick / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Anchored = true
	p.CanCollide = true
	p.CanTouch = false
	p.Material = Enum.Material.Sand
	p.Color = Color3.fromRGB(222, 200, 150)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("MvOwner", ownerId)
	p:SetAttribute("MvLife", T.life)
	p.Parent = folder()
	local list = pillars[char] or {}
	pillars[char] = list
	table.insert(list, p)
	while #list > (T.maxPerOwner or 2) do
		local old = table.remove(list, 1)
		if old and old.Parent then fxAll("mvPillarEnd", def.id, old) old:Destroy() end
	end
	MV.stats.pillars = (MV.stats.pillars or 0) + 1
	local life = T.life
	local lm = lateMult(def.id) -- Nov 8: lasts longer while the water is high
	if lm > 1 then life = life * lm MV.stats.late += 1 p:SetAttribute("SOPLateBoost", lm) p:SetAttribute("MvLife", life) end
	fxAll("mvPillar", def.id, char, p, top, T.size, life, T.warn, under)
	task.delay(life, function()
		if p.Parent then fxAll("mvPillarEnd", def.id, p) p:Destroy() end
	end)
	Debris:AddItem(p, life + 2)
	return true
end

MV.HANDLERS = { mv_pillar = pillar, mv_blink = blink, mv_cloud = cloud, mv_bridge = bridge, mv_spring = spring, mv_dash = dash, mv_jet = jet,
	mv_float = float, mv_airjump = airjump, mv_cannon = cannon, mv_recall = recall,
	mv_pogo = pogo, mv_stairs = skyStairs, mv_claws = claws, mv_moon = moon, mv_zip = zipline, mv_warp = warpPads, mv_vent = updraft, mv_board = hoverBoard, mv_tramp = trampoline, mv_ladder = ropeLadder, mv_swing = swingHook,
	mv_stomp = stomp, mv_rewind = rewind, mv_airwalk = airwalk, mv_vault = vault, mv_helmet = helmet }
for k, fn in pairs(MV.HANDLERS) do Lab.HANDLERS[k] = fn end

-- a fighter who dies / leaves: their mark goes (clouds and bridges expire on their own within 7 s)
local function hookChar(ch)
	local hum = ch:FindFirstChildOfClass("Humanoid") or ch:WaitForChild("Humanoid", 5)
	if hum then hum.Died:Connect(function() if marks[ch] then marks[ch] = nil fxAll("mvMarkEnd", "RecallBell", ch) end end) end
end
for _, p in ipairs(Players:GetPlayers()) do if p.Character then task.spawn(hookChar, p.Character) end p.CharacterAdded:Connect(hookChar) end
Players.PlayerAdded:Connect(function(p) p.CharacterAdded:Connect(hookChar) end)

local routeEvent=game:GetService("ServerScriptService"):FindFirstChild("RoundStateEvent")
if routeEvent then routeEvent.Event:Connect(function(state)
	if state~="RoundStart" and state~="Intermission" then return end
	routeRound+=1
	local owners={} for owner in pairs(routeBridges) do table.insert(owners,owner) end
	for _,owner in ipairs(owners) do endBridge(owner,routeBridges[owner]) end
	for ch,pr in pairs(pads) do if pr.model.Parent then fxAll("mvWarpPadsEnd",pr.id,pr.model) pr.model:Destroy() end pads[ch]=nil end
	for ch in pairs(marks) do marks[ch]=nil fxAll("mvMarkEnd","RecallBell",ch) end
end) end

_G.SOPMovementItems = MV
return nil

