-- Roster20Server. Gameplay for the roster items whose mech is r20_*.
-- Bonk Hammer, Rocket Dash, Snap Trap and Meteor Strike keep their old mechs
-- (n15_foambat, n15_dash, n15_snaptrap, n15_comet) so the Phase 1 hit, trap and
-- strike-cancel fixes still run. This script adds the rest, and wraps knockback
-- and hits for Giant Potion and Bubble Shield.
-- Hits go through N9.hit (Shield, %, kill credit). Clients only draw Roster20FX.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local fxEv = RS:FindFirstChild("Roster20FX")
if not fxEv then
	fxEv = Instance.new("RemoteEvent")
	fxEv.Name = "Roster20FX"
	fxEv.Parent = RS
end

local animEv = RS:FindFirstChild("Roster20Anim")
if not animEv then
	animEv = Instance.new("RemoteEvent")
	animEv.Name = "Roster20Anim"
	animEv.Parent = RS
end
local function preloadVfxModels()
	local ok, manifest = pcall(function()
		return require(RS:WaitForChild("ItemSystem"):WaitForChild("VfxAssets"))
	end)
	if not ok or type(manifest) ~= "table" or type(manifest.models) ~= "table" then
		return
	end
	local cache = RS:FindFirstChild("Roster20VfxTemplates")
	if not cache then
		cache = Instance.new("Folder")
		cache.Name = "Roster20VfxTemplates"
		cache.Parent = RS
	end
	local InsertService = game:GetService("InsertService")
	for name, id in pairs(manifest.models) do
		if type(id) == "number" and id > 0 and not cache:FindFirstChild(name) then
			task.spawn(function()
				local loadedOk, loaded = pcall(function()
					return InsertService:LoadAsset(id)
				end)
				if not loadedOk or typeof(loaded) ~= "Instance" then
					return
				end
				local mesh = loaded:IsA("MeshPart") and loaded or loaded:FindFirstChildWhichIsA("MeshPart", true)
				if mesh and not cache:FindFirstChild(name) then
					local copy = mesh:Clone()
					copy.Name = name
					copy.Anchored = true
					copy.CanCollide = false
					copy.Parent = cache
				end
				loaded:Destroy()
			end)
		end
	end
end
preloadVfxModels()

local lastAnim = {}
animEv.OnServerEvent:Connect(function(player, action)
	if typeof(player) ~= "Instance" or type(action) ~= "string" then return end
	if #action < 1 or #action > 24 then return end
	if string.find(action, "[^%w_]") then return end
	local t = os.clock()
	if lastAnim[player] and t - lastAnim[player] < 0.12 then return end
	lastAnim[player] = t
	local char = player.Character
	if not char then return end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= player then
			fxEv:FireClient(pl, "anim", char, action)
		end
	end
end)

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and Lab.onCd and N9 and N9.hit then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then
	warn("[Roster20] lab item system is not running")
	return
end

local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local Roster = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemRoster20"))
local Combat = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemCombat"))

local function now()
	return os.clock()
end

local function fxAll(...)
	fxEv:FireAllClients(...)
end

local function fxTo(player, ...)
	if player then fxEv:FireClient(player, ...) end
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function unitFlat(v)
	local f = flat(v)
	if f.Magnitude > 0.05 then return f.Unit end
	return Vector3.new(0, 0, -1)
end

local function isUse(a)
	return type(a) == "table" and (a.phase == "use" or a.phase == "release" or a.phase == "swing")
end

local function alive(model)
	local hum = model and model.Parent and model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and model:FindFirstChild("HumanoidRootPart") ~= nil
end

local function humOf(model)
	return model and model:FindFirstChildOfClass("Humanoid")
end

local function attackerModel(knocker)
	if typeof(knocker) ~= "Instance" then return nil end
	if knocker:IsA("Player") then return knocker.Character end
	if knocker:IsA("Model") then return knocker end
	return nil
end

local function spend(char, def, player, tool)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, 0.35)
end

local function aimOf(char, root, a)
	local head = char:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local dir = (type(a) == "table" and typeof(a.dir) == "Vector3" and a.dir.Magnitude > 0.3) and a.dir.Unit or root.CFrame.LookVector
	return hp, dir
end

local function rayExcl(ownerChar)
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then ex[#ex + 1] = pl.Character end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then ex[#ex + 1] = bots end
	local folder = Workspace:FindFirstChild("Roster20World")
	if folder then ex[#ex + 1] = folder end
	if ownerChar then ex[#ex + 1] = ownerChar end
	prm.FilterDescendantsInstances = ex
	return prm
end

-- Grapple must be able to hit another character. World FX stays out of the ray.
local function rayHook(ownerChar)
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	if ownerChar then ex[#ex + 1] = ownerChar end
	local folder = Workspace:FindFirstChild("Roster20World")
	if folder then ex[#ex + 1] = folder end
	local fx = Workspace:FindFirstChild("Roster20FX")
	if fx then ex[#ex + 1] = fx end
	prm.FilterDescendantsInstances = ex
	return prm
end

local function characterFrom(inst)
	local m = inst
	while m and m ~= Workspace do
		if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then
			return m
		end
		m = m.Parent
	end
	return nil
end

local worldFolder
local function world()
	if worldFolder and worldFolder.Parent then return worldFolder end
	worldFolder = Workspace:FindFirstChild("Roster20World")
	if not worldFolder then
		worldFolder = Instance.new("Folder")
		worldFolder.Name = "Roster20World"
		worldFolder.Parent = Workspace
	end
	return worldFolder
end

local HITSTOP = 0.06

local function launch(e, dir, power, lift)
	local root = e.root
	if not (root and root.Parent) then return end
	local flatDir = flat(dir)
	local horiz = Vector3.new()
	local up
	if flatDir.Magnitude < 0.2 then
		up = math.clamp(power or 64, 48, 90)
	else
		horiz = flatDir.Unit * math.clamp(power or 42, 36, 70)
		up = math.clamp((lift or 0.75) * 46, 24, 78)
	end
	root.AssemblyLinearVelocity = horiz + Vector3.new(0, up, 0)
	local hum = humOf(e.model)
	if hum then
		local was = hum.PlatformStand
		hum.PlatformStand = true
		task.delay(HITSTOP, function()
			if hum.Parent then
				hum.PlatformStand = was
			end
		end)
	end
end

local function hit(e, dir, power, lift, knocker, ownerId, id)
	if not (e and e.root and alive(e.model)) then return false end
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, "r20") == true
	if ok and (power or 0) >= 16 then
		launch(e, dir, power, lift)
	end
	return ok
end

local function bodiesNear(pos, radius, exclude)
	local seen = {}
	local out = {}
	local function add(model)
		if not model or model == exclude or seen[model] or not alive(model) then return end
		local root = model:FindFirstChild("HumanoidRootPart")
		if not root then return end
		seen[model] = true
		out[#out + 1] = { model = model, root = root }
	end
	if CombatUtil and CombatUtil.inRadius then
		for _, e in ipairs(CombatUtil.inRadius(pos, exclude, radius)) do
			add(e.model)
		end
	end
	local ok, parts = pcall(function()
		return Workspace:GetPartBoundsInRadius(pos, radius)
	end)
	if ok and type(parts) == "table" then
		for _, p in ipairs(parts) do
			add(characterFrom(p))
		end
	end
	return out
end

local function ahead(char, pos, look, range, dot)
	if not Lab.inFront then return nil end
	local list = Lab.inFront(char, pos, look, range, dot, 8)
	return list and list[1]
end

-- Giant hits harder. A bubble swallows the next knockback from any source and bounces the attacker.
local BODY_SCALES = { "BodyWidthScale", "BodyHeightScale", "BodyDepthScale", "HeadScale" }

local function popBubble(model, root, knocker, reflect)
	if not (model and model:GetAttribute("R20Bubble") == true and root) then
		return false
	end
	model:SetAttribute("R20Bubble", nil)
	local bub = model:FindFirstChild("R20Bubble")
	if bub then bub:Destroy() end
	fxAll("bubblePop", model, root.Position)
	if reflect then
		local atk = attackerModel(knocker)
		local ar = atk and atk:FindFirstChild("HumanoidRootPart")
		if atk and ar and atk ~= model and alive(atk) then
			local d = flat(ar.Position - root.Position)
			local away = d.Magnitude > 0.2 and d.Unit or Vector3.new(0, 0.2, -1)
			reflect(ar, away, atk)
		end
	end
	return true
end

local origHit = N9.hit
N9.hit = function(e, dir, power, lift, knocker, ownerId, id, kind, gainPower)
	if e and Combat.bubbleBlocks("N9.hit") and popBubble(e.model, e.root, knocker, function(ar, away, atk)
		N9.hit({ model = atk, root = ar }, away, 34, 0.6, e.model, ownerId, "R20_BubbleShield", "reflect", nil)
	end) then
		return false
	end
	local atk = attackerModel(knocker)
	local mult = 1
	if atk then
		local untilT = atk:GetAttribute("R20GiantUntil")
		if type(untilT) == "number" and untilT > now() then
			mult = atk:GetAttribute("R20HitMult") or 1.35
		end
	end
	local gain = gainPower
	if type(gain) == "number" then gain = gain * mult end
	return origHit(e, dir, (power or 0) * mult, lift, knocker, ownerId, id, kind, gain)
end

local prevScale = CombatUtil.knockbackScale
if type(prevScale) == "function" then
	function CombatUtil.knockbackScale(model)
		local s = prevScale(model)
		if typeof(model) == "Instance" then
			local untilT = model:GetAttribute("R20GiantUntil")
			if type(untilT) == "number" and untilT > now() then
				s *= model:GetAttribute("R20KbMult") or 0.55
			end
		end
		return s
	end
end

local bombs = {}
local placed = {}
local watches = {}
local pulls = {}
local fans = {}

-- ItemHandler.push and pushItem are the knockback entries blessings and older items use.
-- N9.hit is only the roster item path. Both go through the same bubble.
task.spawn(function()
	for _ = 1, 900 do
		local ih = _G.SOPItemHandler
		if ih and type(ih.push) == "function" and type(ih.pushItem) == "function" and ih.__r20Bubble ~= true then
			local origPush = ih.push
			local origPushItem = ih.pushItem
			ih.__r20Bubble = true
			local function wrap(source, orig)
				return function(root, dir, power, lift, knocker, ignoreShield)
					local model = typeof(root) == "Instance" and root.Parent or nil
					if Combat.bubbleBlocks(source) and popBubble(model, root, knocker, function(ar, away)
						ih.push(ar, away, 34, 0.6, model, true)
					end) then
						return false
					end
					return orig(root, dir, power, lift, knocker, ignoreShield)
				end
			end
			ih.push = wrap("push", origPush)
			ih.pushItem = wrap("pushItem", origPushItem)
			break
		end
		task.wait(0.1)
	end
end)

local function placePart(name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Parent = world()
	return p
end

-- Owner and teammates get a floating name and a bright ring. Enemies still see the prop.
local function markTrap(part, player, title, color, radius)
	if not (part and part.Parent) then return end
	part:SetAttribute("R20Owner", player and player.UserId or 0)
	part:SetAttribute("R20Title", title)
	part:SetAttribute("R20Radius", radius or 4)
	part:SetAttribute("R20Deploy", true)
	local bb = Instance.new("BillboardGui")
	bb.Name = "TrapLabel"
	bb.Size = UDim2.fromOffset(168, 42)
	bb.StudsOffset = Vector3.new(0, part.Size.Y * 0.5 + 2.6, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 100
	bb.Parent = part
	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.BackgroundTransparency = 0.12
	label.BackgroundColor3 = color
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Size = UDim2.fromScale(1, 1)
	label.Text = title
	label.Parent = bb
	local ring = Instance.new("Part")
	ring.Name = "TrapDecal"
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Transparency = 1
	local wide = math.max((radius or 4) * 2, 4)
	ring.Size = Vector3.new(wide, 0.08, wide)
	ring.CFrame = CFrame.new(part.Position.X, part.Position.Y - part.Size.Y * 0.5 + 0.08, part.Position.Z)
	ring.Parent = part
	local dec = Instance.new("Decal")
	dec.Name = "Ring"
	dec.Face = Enum.NormalId.Top
	dec.Texture = "rbxassetid://116412073988279"
	dec.Color3 = color
	dec.Transparency = 0.15
	dec.Parent = ring
end

local function nearList(pos, radius, exclude, ySlack)
	local out = {}
	for _, e in ipairs(CombatUtil.inRadius(pos, exclude, radius)) do
		if e.root and math.abs(e.root.Position.Y - pos.Y) <= (ySlack or 6) and alive(e.model) then
			out[#out + 1] = e
		end
	end
	return out
end

local function blast(pos, radius, power, lift, char, knocker, ownerId, id)
	local reach = (radius or 8) + 2
	for _, e in ipairs(bodiesNear(pos, reach, char)) do
		if alive(e.model) then
			local d = flat(e.root.Position - pos)
			local dir = d.Magnitude > 0.4 and d.Unit or Vector3.new(0, 0.3, -1)
			hit(e, dir, power, lift, knocker, ownerId, id)
		end
	end
end

-- ---------- handlers ----------
local Hn = {}

function Hn.r20_boom(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	spend(char, def, player, tool)
	local origin, dir = aimOf(char, root, a)
	local speed = T.speed or 46
	bombs[#bombs + 1] = {
		pos = origin + dir * 1.2,
		vel = dir * speed + Vector3.new(0, speed * 0.45, 0),
		grav = T.grav or 70,
		bounces = T.bounces or 2,
		char = char,
		def = def,
		knocker = knocker,
		ownerId = ownerId,
		til = now() + 4.5,
		fuseAt = nil,
	}
	fxAll("boomThrow", bombs[#bombs].pos, bombs[#bombs].vel)
	return true
end

function Hn.r20_glove(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	spend(char, def, player, tool)
	local reach = math.max(T.range or 18, 16)
	local e = ahead(char, root.Position, look, reach, math.min(T.dot or 0.7, 0.2))
	if not e then
		local near = bodiesNear(root.Position + look * 7, 7, char)
		e = near[1]
	end
	local tip = root.Position + look * reach + Vector3.new(0, 1.2, 0)
	if e and e.root then tip = e.root.Position end
	fxAll("glove", root.Position + Vector3.new(0, 1.2, 0), tip, e and e.model or nil)
	if e then
		hit(e, look, T.power, T.lift, knocker, ownerId, def.id)
	end
	return true
end

function Hn.r20_thunder(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local e = ahead(char, root.Position, look, math.max(T.range or 38, 28), math.min(T.dot or 0.6, 0.25))
	if not (e and e.root) then
		local near = bodiesNear(root.Position + look * 14, 9, char)
		e = near[1]
	end
	if not (e and e.root) then
		Lab.setCd(char, def.id, 0.35, player)
		fxTo(player, "whiff")
		return false
	end
	spend(char, def, player, tool)
	local from = root.Position + Vector3.new(0, 2, 0)
	local to = e.root.Position
	local victim, vroot = e.model, e.root
	fxAll("thunderTell", to, T.stun or 0.24)
	task.delay(0.24, function()
		if not alive(victim) or not alive(char) then return end
		local hum = humOf(victim)
		if hum then CombatUtil.setMod(hum, "r20_stun", { mult = 0 }, T.stun or 0.55) end
		local d = flat(vroot.Position - root.Position)
		local push = d.Magnitude > 0.4 and d.Unit or look
		hit({ model = victim, root = vroot }, push, T.power, T.lift, knocker, ownerId, def.id)
		fxAll("thunderHit", from, vroot.Position)
	end)
	return true
end

function Hn.r20_stomp(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	spend(char, def, player, tool)
	local hop = T.hop or 62
	fxAll("stompHop", char)
	fxTo(player, "selfHop", hop)
	if player == nil then
		root.AssemblyLinearVelocity = Vector3.new(0, hop, 0)
	end
	task.delay(T.air or 0.42, function()
		if not alive(char) or not root.Parent then return end
		local pos = root.Position
		local params = rayExcl(char)
		local ground = Workspace:Raycast(pos, Vector3.new(0, -30, 0), params)
		local spot = ground and ground.Position or (pos - Vector3.new(0, 3, 0))
		blast(spot, T.radius or 15, T.power, T.lift, char, knocker, ownerId, def.id)
		fxAll("stompSlam", spot, T.radius or 15)
	end)
	return true
end

local function pullModel(model, body, dest, dur)
	if not (model and body) then return end
	local pl = Players:GetPlayerFromCharacter(model)
	if pl then
		fxTo(pl, "selfZip", dest, dur)
	end
	pulls[#pulls + 1] = {
		root = body, from = body.Position, dest = dest, t0 = now(), dur = dur, player = pl,
	}
end

function Hn.r20_grapple(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local origin, dir = aimOf(char, root, a)
	local range = T.range or 180
	local hitR = Workspace:Raycast(origin, dir * range, rayHook(char))
	if not hitR then
		local miss = Combat.grapplePlan("miss")
		Lab.setCd(char, def.id, 0.35, player)
		fxTo(player, "whiff")
		return miss.ok
	end
	local victim = characterFrom(hitR.Instance)
	local kind = (victim and victim ~= char and alive(victim)) and "player" or "surface"
	local plan = Combat.grapplePlan(kind)
	spend(char, def, player, tool)
	local n = hitR.Normal
	local px, py, pz = Combat.grapplePoint(hitR.Position.X, hitR.Position.Y, hitR.Position.Z, n.X, n.Y, n.Z, plan.standoff)
	if plan.mode == "yank" then
		local vroot = victim:FindFirstChild("HumanoidRootPart")
		local face = unitFlat(root.CFrame.LookVector)
		local dest = root.Position + face * plan.standoff + Vector3.new(0, 1, 0)
		fxAll("grapple", origin, hitR.Position, dest, "yank")
		pullModel(victim, vroot, dest, 0.4)
	else
		local dest = Vector3.new(px, py, pz)
		fxAll("grapple", origin, hitR.Position, dest, "pull")
		pullModel(char, root, dest, 0.4)
	end
	return plan.ok
end

function Hn.r20_bounce(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local origin = root.Position + look * 3 + Vector3.new(0, 4, 0)
	local ground = Workspace:Raycast(origin, Vector3.new(0, -14, 0), rayExcl(char))
	local spot = ground and ground.Position or (root.Position + look * 3)
	spend(char, def, player, tool)
	local part = placePart("BouncePad", Vector3.new(5.5, 0.5, 5.5), CFrame.new(spot + Vector3.new(0, 0.28, 0)), Color3.fromRGB(255, 92, 168))
	part.Material = Enum.Material.SmoothPlastic
	placed[#placed + 1] = {
		kind = "pad", pos = spot, r = math.max(T.radius or 4.5, 5), up = T.up or 78,
		til = now() + (T.life or 10), part = part, owner = char, lock = {},
	}
	markTrap(part, player, "LAUNCH", Color3.fromRGB(255, 92, 168), math.max(T.radius or 4.5, 5))
	fxAll("pad", spot, math.max(T.radius or 4.5, 5))
	return true
end

function Hn.r20_blink(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local dist = T.dist or 18
	local cast = Workspace:Raycast(root.Position, look * dist, rayExcl(char))
	local travel = dist
	if cast then travel = math.max(3, (cast.Position - root.Position).Magnitude - 2.5) end
	spend(char, def, player, tool)
	local from = root.Position
	local dest = from + look * travel
	root.CFrame = CFrame.new(dest, dest + look)
	root.AssemblyLinearVelocity = Vector3.new()
	root.AssemblyAngularVelocity = Vector3.new()
	fxAll("blink", from, dest)
	return true
end

function Hn.r20_banana(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local origin = root.Position + look * 3 + Vector3.new(0, 4, 0)
	local ground = Workspace:Raycast(origin, Vector3.new(0, -14, 0), rayExcl(char))
	local spot = ground and ground.Position or (root.Position + look * 3)
	spend(char, def, player, tool)
	local part = placePart("BananaPeel", Vector3.new(2.4, 0.4, 4.6), CFrame.new(spot + Vector3.new(0, 0.22, 0)), Color3.fromRGB(255, 214, 48))
	placed[#placed + 1] = {
		kind = "banana", pos = spot, r = math.max(T.radius or 2.4, 4.2), slide = math.max(T.slide or 36, 48),
		til = now() + (T.life or 8), part = part, owner = char, armed = now() + 0.35,
	}
	markTrap(part, player, "SLIP", Color3.fromRGB(255, 214, 48), 4.2)
	fxAll("banana", spot, 4.2)
	return true
end

function Hn.r20_spring(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local origin = root.Position + look * 3.2 + Vector3.new(0, 4, 0)
	local ground = Workspace:Raycast(origin, Vector3.new(0, -14, 0), rayExcl(char))
	local spot = ground and ground.Position or (root.Position + look * 3)
	spend(char, def, player, tool)
	local part = placePart("SpringMine", Vector3.new(4.4, 1.4, 4.4), CFrame.new(spot + Vector3.new(0, 0.7, 0)), Color3.fromRGB(150, 72, 220))
	placed[#placed + 1] = {
		kind = "spring", pos = spot, r = math.max(T.trig or 2.6, 4.5), up = math.max(T.upPower or 72, 78), lift = T.lift or 1.15,
		til = now() + (T.life or 18), part = part, owner = char, armed = now() + (T.arm or 0.35),
		knocker = knocker, ownerId = ownerId, id = def.id,
	}
	markTrap(part, player, "POP", Color3.fromRGB(150, 72, 220), 4.5)
	fxAll("springTell", spot, 4.5)
	fxAll("spring", spot, 4.5)
	return true
end

function Hn.r20_fake(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local origin = root.Position + look * 3.5 + Vector3.new(0, 4, 0)
	local ground = Workspace:Raycast(origin, Vector3.new(0, -14, 0), rayExcl(char))
	local spot = ground and ground.Position or (root.Position + look * 3.5)
	spend(char, def, player, tool)
	local part = placePart("FakeItemBox", Vector3.new(4.8, 4.2, 4.8), CFrame.new(spot + Vector3.new(0, 2.1, 0)), Color3.fromRGB(255, 196, 48))
	part.Material = Enum.Material.SmoothPlastic
	placed[#placed + 1] = {
		kind = "fake", pos = spot, r = 4.6, blastR = math.max(T.blastR or 8, 11), power = T.power or 36, lift = T.lift or 0.6,
		til = now() + (T.life or 16), part = part, owner = char, armed = now() + (T.grace or 0.8),
		knocker = knocker, ownerId = ownerId, id = def.id,
	}
	markTrap(part, player, "TRICK", Color3.fromRGB(255, 196, 48), 4.6)
	fxAll("fake", spot, 4.6)
	return true
end

local function writeBodyScale(char, scale, storeBase)
	local hum = humOf(char)
	if not hum then return end
	for _, name in ipairs(BODY_SCALES) do
		local nv = hum:FindFirstChild(name)
		if not nv then
			nv = Instance.new("NumberValue")
			nv.Name = name
			nv.Value = 1
			nv.Parent = hum
		end
		if storeBase and char:GetAttribute("R20Base" .. name) == nil then
			char:SetAttribute("R20Base" .. name, nv.Value)
		end
		nv.Value = scale
	end
end

local function applyGiantScale(char, base, factor)
	local plan = Combat.giantScale(base, factor, true)
	local ok = pcall(function()
		char:ScaleTo(plan.scale)
	end)
	local observed
	pcall(function()
		observed = char:GetScale()
	end)
	if ok and Combat.scaleStuck(plan.scale, observed) then
		char:SetAttribute("R20ScaleMethod", "ScaleTo")
		return
	end
	local body = Combat.giantScale(base, factor, false)
	writeBodyScale(char, body.scale, true)
	char:SetAttribute("R20ScaleMethod", "BodyScale")
end

local function restoreGiantScale(char)
	local method = char:GetAttribute("R20ScaleMethod")
	local base = char:GetAttribute("R20BaseScale") or 1
	if method == "BodyScale" then
		local hum = humOf(char)
		if hum then
			for _, name in ipairs(BODY_SCALES) do
				local nv = hum:FindFirstChild(name)
				local stored = char:GetAttribute("R20Base" .. name)
				if nv and type(stored) == "number" then
					nv.Value = stored
				end
				char:SetAttribute("R20Base" .. name, nil)
			end
		end
	else
		pcall(function()
			char:ScaleTo(base)
		end)
	end
	char:SetAttribute("R20ScaleMethod", nil)
end

function Hn.r20_giant(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	spend(char, def, player, tool)
	local dur = T.time or 8
	if char:GetAttribute("R20GiantUntil") == nil or char:GetAttribute("R20GiantUntil") < now() then
		local base = 1
		pcall(function()
			base = char:GetScale()
		end)
		if type(base) ~= "number" or base <= 0 then base = 1 end
		char:SetAttribute("R20BaseScale", base)
		applyGiantScale(char, base, T.scale or 1.45)
	end
	char:SetAttribute("R20GiantUntil", now() + dur)
	char:SetAttribute("R20HitMult", T.hitMult or 1.35)
	char:SetAttribute("R20KbMult", T.kbMult or 0.55)
	fxAll("giant", char, dur)
	task.delay(dur, function()
		if not char.Parent then return end
		if (char:GetAttribute("R20GiantUntil") or 0) > now() + 0.05 then return end
		restoreGiantScale(char)
		char:SetAttribute("R20GiantUntil", nil)
		char:SetAttribute("R20HitMult", nil)
		char:SetAttribute("R20KbMult", nil)
	end)
	return true
end

function Hn.r20_bubble(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	spend(char, def, player, tool)
	char:SetAttribute("R20Bubble", true)
	local old = char:FindFirstChild("R20Bubble")
	if old then old:Destroy() end
	local bub = Instance.new("Part")
	bub.Name = "R20Bubble"
	bub.Shape = Enum.PartType.Ball
	bub.Size = Vector3.new(7, 7, 7)
	bub.Color = Color3.fromRGB(120, 220, 255)
	bub.Material = Enum.Material.Glass
	bub.Transparency = 0.45
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Emitter"
	pe.Rate = 6
	pe.Lifetime = NumberRange.new(0.25, 0.4)
	pe.Speed = NumberRange.new(0.4, 1.2)
	pe.Size = NumberSequence.new(0.12)
	pe.Transparency = NumberSequence.new(0)
	pe.LightEmission = 1
	pe.Color = ColorSequence.new(bub.Color)
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Parent = bub
	bub.CanCollide = false
	bub.CanQuery = false
	bub.CanTouch = false
	bub.Massless = true
	bub.CFrame = root.CFrame
	bub.Parent = char
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = bub
	w.Parent = bub
	fxAll("bubble", char, T.time or 8)
	task.delay(T.time or 8, function()
		if char:GetAttribute("R20Bubble") == true then
			char:SetAttribute("R20Bubble", nil)
			if bub.Parent then bub:Destroy() end
			fxAll("bubblePop", char, root.Position)
		end
	end)
	return true
end

function Hn.r20_speed(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local hum = humOf(char)
	if not hum then return false end
	spend(char, def, player, tool)
	CombatUtil.setMod(hum, "r20_speed", { mult = T.mult or 1.7 }, T.time or 5)
	fxAll("speed", char, T.time or 5)
	return true
end

function Hn.r20_wings(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	spend(char, def, player, tool)
	watches[char] = {
		y = root.Position.Y, til = now() + (T.time or 12), drop = T.drop or 10, up = T.up or 74, used = false,
	}
	fxAll("wings", char, T.time or 12)
	return true
end

function Hn.r20_wall(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	local aheadPos = root.Position + look * (T.ahead or 4.5) + Vector3.new(0, 4, 0)
	local ground = Workspace:Raycast(aheadPos, Vector3.new(0, -16, 0), rayExcl(char))
	local spot = ground and ground.Position or (root.Position + look * (T.ahead or 4.5))
	spend(char, def, player, tool)
	local wall = Instance.new("Part")
	wall.Name = "IceWall"
	wall.Size = Vector3.new(T.width or 10, T.height or 6.5, T.thick or 1.3)
	wall.CFrame = CFrame.new(spot + Vector3.new(0, wall.Size.Y / 2, 0), spot + look)
	wall.Color = Color3.fromRGB(186, 230, 248)
	wall.Material = Enum.Material.Ice
	wall.Transparency = 0
	wall.Anchored = true
	wall.CanCollide = true
	wall.CanQuery = true
	wall.CanTouch = false
	wall.Parent = world()
	fxAll("wall", wall.Position, look, T.life or 6)
	local breakAt = wall.Position
	Debris:AddItem(wall, T.life or 6)
	task.delay(T.life or 6, function()
		fxAll("wallBreak", breakAt)
	end)
	return true
end

function Hn.r20_fan(char, root, def, a, knocker, ownerId, player, tool)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	spend(char, def, player, tool)
	local length = T.length or 24
	local mid = root.Position + look * (length * 0.5) + Vector3.new(0, 1.2, 0)
	local vol = placePart("WindVolume", Vector3.new(length * 0.45, 5, length), CFrame.lookAt(mid, mid + look), Color3.fromRGB(64, 200, 72), Enum.Material.Neon)
	vol.Transparency = 1
	fans[#fans + 1] = {
		char = char, root = root, look = look, length = length, dot = math.min(T.dot or 0.55, 0.32),
		power = math.max(T.power or 18, 28), lift = T.lift or 0.2, til = now() + (T.time or 1.6),
		knocker = knocker, ownerId = ownerId, id = def.id, vol = vol, credit = {},
	}
	fxAll("fan", root.Position, look, length, T.time or 1.6)
	return true
end

for k, fn in pairs(Hn) do
	Lab.HANDLERS[k] = function(...)
		local ok, res = pcall(fn, ...)
		if not ok then
			warn("[Roster20] " .. k .. ": " .. tostring(res))
			return false
		end
		return res
	end
end

local function isRoster(def)
	return def and type(def.id) == "string" and string.sub(def.id, 1, 4) == "R20_"
end

-- The shared foam-bat swing launches mostly upward and uses a tight cone.
-- The hammer instead smashes everyone in a wide front arc sideways off the pillar.
local prevBat = Lab.HANDLERS.n15_foambat
Lab.HANDLERS.n15_foambat = function(char, root, def, a, knocker, ownerId, player, tool)
	if not isRoster(def) then
		if prevBat then
			return prevBat(char, root, def, a, knocker, ownerId, player, tool)
		end
		return false
	end
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local T = def.lab or {}
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir)
	spend(char, def, player, tool)
	local reach = math.max(T.range or 14, 12)
	local list = bodiesNear(root.Position + look * (reach * 0.45), reach * 0.7, char)
	local hitAny = false
	for _, e in ipairs(list) do
		local to = flat(e.root.Position - root.Position)
		if to.Magnitude < 0.3 or to.Unit:Dot(look) > -0.15 then
			hit(e, (to.Magnitude > 0.3) and to.Unit or look, T.power or 40, T.lift or 0.9, knocker, ownerId, def.id)
			hitAny = true
		end
	end
	fxAll("bonk", char, root.Position + look * 3.5)
	fxAll("melee", def.id, char, (hitAny and list[1] and list[1].model) or nil)
	return true
end

local prevSnap = Lab.HANDLERS.n15_snaptrap
Lab.HANDLERS.n15_snaptrap = function(char, root, def, a, knocker, ownerId, player, tool)
	if not prevSnap then return false end
	local ok = prevSnap(char, root, def, a, knocker, ownerId, player, tool)
	if ok and isRoster(def) then
		local part = Workspace:FindFirstChild(def.id .. "Trap", true)
		if part and part:IsA("BasePart") then
			local trig = math.max((def.lab and def.lab.trig) or 4.5, 4.5)
			part.Size = Vector3.new(0.45, trig * 2, trig * 2)
			markTrap(part, player, "CLAMP", Color3.fromRGB(220, 48, 48), trig)
			fxAll("snapTell", part.Position, trig)
		end
	end
	return ok
end

local function stepBombs(dt)
	for i = #bombs, 1, -1 do
		local b = bombs[i]
		local dead = now() > b.til or not alive(b.char)
		if b.fuseAt then
			if now() >= b.fuseAt then
				local T = b.def.lab
				blast(b.pos, T.blastR or 10, T.power, T.lift, b.char, b.knocker, b.ownerId, b.def.id)
				fxAll("boomBlast", b.pos, T.blastR or 10)
				table.remove(bombs, i)
			end
		elseif dead then
			table.remove(bombs, i)
		else
			b.vel = b.vel + Vector3.new(0, -(b.grav or 70) * dt, 0)
			local nxt = b.pos + b.vel * dt
			local cast = Workspace:Raycast(b.pos, nxt - b.pos, rayExcl(b.char))
			local victim = nil
			for _, e in ipairs(CombatUtil.inRadius(b.pos, b.char, 2.2)) do
				if alive(e.model) and math.abs(e.root.Position.Y - b.pos.Y) < 4 then
					victim = e
					break
				end
			end
			if victim then
				b.pos = victim.root.Position
				b.vel = Vector3.new()
				b.fuseAt = now() + (b.def.lab.fuse or 0.5)
				fxAll("boomFuse", b.pos, b.def.lab.fuse or 0.5)
			elseif cast and cast.Normal.Y > 0.45 and b.bounces > 0 then
				b.bounces -= 1
				b.pos = cast.Position + cast.Normal * 0.45
				b.vel = Vector3.new(b.vel.X * 0.72, math.abs(b.vel.Y) * 0.62, b.vel.Z * 0.72)
				fxAll("boomBounce", b.pos)
			elseif cast and cast.Normal.Y > 0.45 then
				b.pos = cast.Position + Vector3.new(0, 0.4, 0)
				b.vel = Vector3.new()
				b.fuseAt = now() + (b.def.lab.fuse or 0.5)
				fxAll("boomFuse", b.pos, b.def.lab.fuse or 0.5)
			else
				b.pos = nxt
			end
		end
	end
end

local function launchUp(e, power, player)
	if not (e and e.root) then return end
	e.root.AssemblyLinearVelocity = Vector3.new(e.root.AssemblyLinearVelocity.X * 0.2, power, e.root.AssemblyLinearVelocity.Z * 0.2)
	local pl = Players:GetPlayerFromCharacter(e.model)
	if pl then fxTo(pl, "selfHop", power) end
end

local function stepPlaced()
	for i = #placed, 1, -1 do
		local p = placed[i]
		if now() > p.til or (p.part and not p.part.Parent) then
			if p.part and p.part.Parent then p.part:Destroy() end
			table.remove(placed, i)
		elseif p.kind == "pad" then
			for _, e in ipairs(nearList(p.pos, p.r, nil, 4)) do
				local lock = p.lock[e.model]
				if (not lock or lock < now()) and e.root.AssemblyLinearVelocity.Y < 8 then
					p.lock[e.model] = now() + 0.8
					launchUp(e, p.up)
					fxAll("padPop", p.pos)
				end
			end
		elseif now() >= (p.armed or 0) then
			local exclude = (p.kind == "fake") and nil or p.owner
			-- banana, spring and the fake box can catch the owner after the arm delay
			if p.kind ~= "fake" then exclude = nil end
			for _, e in ipairs(nearList(p.pos, p.r, nil, 4)) do
				if e.model ~= p.owner or now() >= (p.armed or 0) then
					if p.kind == "banana" then
						local look = unitFlat(e.root.CFrame.LookVector)
						e.root.AssemblyLinearVelocity = look * (p.slide or 36) + Vector3.new(0, 12, 0)
						e.root.AssemblyAngularVelocity = Vector3.new(0, 14, 0)
						local hum = humOf(e.model)
						if hum then CombatUtil.setMod(hum, "r20_slip", { mult = 0.35 }, 0.8) end
						fxAll("bananaSlip", p.pos, e.model)
						if p.part then p.part:Destroy() end
						p.til = 0
						break
					elseif p.kind == "spring" then
						hit(e, Vector3.new(0, 1, 0), 22, 0.35, p.knocker, p.ownerId, p.id)
						launchUp(e, p.up)
						fxAll("springPop", p.pos)
						if p.part then p.part:Destroy() end
						p.til = 0
						break
					elseif p.kind == "fake" and e.model ~= p.owner then
						blast(p.pos, p.blastR, p.power, p.lift, p.owner, p.knocker, p.ownerId, p.id)
						fxAll("fakeBoom", p.pos, p.blastR)
						if p.part then p.part:Destroy() end
						p.til = 0
						break
					end
				end
			end
		end
	end
end

local function stepPulls()
	for i = #pulls, 1, -1 do
		local p = pulls[i]
		if not p.root.Parent then
			table.remove(pulls, i)
		else
			local t = (now() - p.t0) / p.dur
			if p.player and t < 1 then
				-- The owning client lerps. The server agrees when the pull finishes.
			elseif t >= 1 then
				p.root.CFrame = CFrame.new(p.dest, p.dest + p.root.CFrame.LookVector)
				p.root.AssemblyLinearVelocity = Vector3.new()
				table.remove(pulls, i)
			else
				local s = 1 - (1 - t) * (1 - t)
				local at = p.from:Lerp(p.dest, s)
				p.root.CFrame = CFrame.new(at, p.dest)
			end
		end
	end
end

local function stepFans(dt)
	for i = #fans, 1, -1 do
		local f = fans[i]
		if now() > f.til or not alive(f.char) or not f.root.Parent then
			local endPos = f.root.Parent and f.root.Position or f.look
			if f.vol and f.vol.Parent then f.vol:Destroy() end
			fxAll("fanEnd", endPos)
			table.remove(fans, i)
		else
			local face = unitFlat(f.root.CFrame.LookVector.Magnitude > 0.2 and f.root.CFrame.LookVector or f.look)
			local origin = f.root.Position
			local mid = origin + face * (f.length * 0.5)
			if f.vol then
				f.vol.CFrame = CFrame.lookAt(mid + Vector3.new(0, 1.2, 0), mid + face)
			end
			local impulse = Combat.fanImpulse(f.power, dt)
			for _, e in ipairs(CombatUtil.inRadius(mid, f.char, f.length * 0.6, CombatUtil.notProtected)) do
				if alive(e.model) and Combat.inCone(origin.X, origin.Y, origin.Z, face.X, face.Z, e.root.Position.X, e.root.Position.Y, e.root.Position.Z, f.length, f.dot, 6) then
					if e.model:GetAttribute("R20Bubble") == true then
						popBubble(e.model, e.root, f.knocker, function(ar, away)
							local ih = _G.SOPItemHandler
							if ih and ih.push then
								ih.push(ar, away, 34, 0.6, e.model, true)
							end
						end)
					else
						local v = e.root.AssemblyLinearVelocity
						e.root.AssemblyLinearVelocity = v + face * impulse + Vector3.new(0, impulse * f.lift, 0)
						local last = f.credit[e.model] or 0
						if now() - last >= 0.45 then
							f.credit[e.model] = now()
							hit(e, face, f.power * 0.25, f.lift, f.knocker, f.ownerId, f.id)
						end
					end
				end
			end
		end
	end
end

local function stepWings()
	for char, w in pairs(watches) do
		local root = char:FindFirstChild("HumanoidRootPart")
		if w.used or now() > w.til or not alive(char) or not root then
			watches[char] = nil
		elseif root.Position.Y < w.y - w.drop then
			w.used = true
			root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X * 0.15, w.up, root.AssemblyLinearVelocity.Z * 0.15)
			local pl = Players:GetPlayerFromCharacter(char)
			if pl then fxTo(pl, "selfHop", w.up) end
			fxAll("wingsSave", char, root.Position)
			watches[char] = nil
		end
	end
end

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt or 0.016, 0.05)
	stepBombs(dt)
	stepPlaced()
	stepPulls()
	stepFans(dt)
	stepWings()
end)

-- Roster is referenced so a missing module fails at boot, not mid-round.
if #Roster.ITEMS ~= 20 then
	warn("[Roster20] expected 20 items, got " .. tostring(#Roster.ITEMS))
end

print("[Roster20] " .. tostring(#Roster.ITEMS) .. " items, handlers live")
