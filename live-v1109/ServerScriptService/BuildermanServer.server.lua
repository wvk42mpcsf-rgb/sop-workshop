-- BuildermanServer (assistant, SOP Test, Oct 23 2026, nextpass task ee7ad545): BUILDERMAN's blessing "Bridge Builder".
-- the owner 11:06 AM: "give abilities to blessings who don't got any yet and visuals to them too". Before: "Fortify", a 4 s shield.
-- Now (Q / Y / the BLESSING button, 16 s): he hammers twice at the ground and BUILDS A BRIDGE toward the pillar the camera is
-- looking at (within 30 degrees, up to 110 studs; the next pillar is ~88 away): a blue blueprint of the bridge flashes up, then
-- wooden planks pop into place one after another from his edge across the gap (about 1.2 s for a full span) with hammer taps
-- and sawdust, side rails snap on, and it slopes to match the far pillar's height. It stands for 7 s (anyone can use it -
-- including enemies coming at him); for its last 1.5 s it creaks, shakes and darkens, then the planks fall away from the far end.
-- No pillar in the cone: a 22-stud plank ledge out from his edge toward where he looks (5 s). In the air (fell off): a 
-- platform pops up under his feet (12x12, 5 s) - a lifesaver. Collapsing pillars are never bridge targets.
-- (task 1bcaddee finished and tested it; the draft was ee7ad545's.)
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "bridge" has no entry there). All bridges are removed at round end.
-- ROLLBACK: disable this script + BuildermanClient, restore KitAbilities from ServerStorage.SOPbuild_Removed (kind back to "shield").
local task = (function() local ok, Wc = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(Wc) == "table" and Wc.task or task end)() -- (task d4ad5080, sweep) Chronos's freeze holds the bridge's build steps + 7 s life (before, a bridge crumbled away while time was stopped)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Builderman"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local DEF = KitAbilities[KIT] or {}
local CFG = { COOLDOWN = DEF.cooldown or 16, RANGE = 110, CONE = 30, WIDE_CONE = 60, WIDTH = 6, PLANK = 2, GAP = 0.25, THICK = 0.6, BUILD_DT = 0.028,
	LIFE = 7, WARN = 1.5, SHORT_LIFE = 5, LEDGE = 22, PAD = 12, INSET = 4, AIM_FRESH = 1.5, WATER_Y = -1 }
local ANIM = { hammer = "rbxassetid://129401829786528" } -- v514 (Oct 27): the new Builderman avatar's three-strike hammer signature (was 86310936643288)
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (assistant, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.hammer = "rbxassetid://136640469202382" end
local SND = { tap = "rbxassetid://9113480917", saw = "rbxassetid://9113840530", done = "rbxassetid://9117982785", creak = "rbxassetid://9113763590" }
local BLUE = Color3.fromRGB(70, 160, 255)
local TEX = { dust = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local WOOD = { Color3.fromRGB(176, 122, 68), Color3.fromRGB(160, 108, 58), Color3.fromRGB(190, 135, 78) }
local RAIL = Color3.fromRGB(120, 80, 42)
local GOLD = Color3.fromRGB(255, 205, 80)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local bEvent = RS:FindFirstChild("BuildermanEvent")
if not bEvent then bEvent = Instance.new("RemoteEvent") bEvent.Name = "BuildermanEvent" bEvent.Parent = RS end
local folder = Workspace:FindFirstChild("BuilderBridges")
if not folder then folder = Instance.new("Folder") folder.Name = "BuilderBridges" folder.Parent = Workspace end
local function now() return os.clock() end
local readyAt, aimOf, busy = {}, {}, {}
local B = { readyAt = readyAt, aimOf = aimOf, CFG = CFG, folder = folder }
_G.SOPBuilderman = B

local function sendCooldown(player, s, label) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, s, true, label) end) end end
local function fail(player, msg) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom", true)
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end end
	return t
end
local function falling(m) return m and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena) and inst or nil
end
local function rayParams(char)
	local ex = { folder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX", "PhoenixFX", "JudasFX", "NecromancerFX", "FlashFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if char then table.insert(ex, char) end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	return rp
end
-- the plan: the target pillar (aim cone), the bridge start (his own edge along the line) and end (INSET inside the far edge)
local function plan(char, pos, aim)
	local rp = rayParams(char)
	local g = Workspace:Raycast(pos, Vector3.new(0, -8, 0), rp)
	local own = g and pillarOf(g.Instance) or nil
	local feetY = g and g.Position.Y or (pos.Y - 3)
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return nil end
	local best, bestS
	-- the aimed pillar inside the cone; nothing there -> the pillar nearest his look inside a wider cone (so a bridge, not a
	-- ledge out to sea, whenever he faces roughly toward any pillar)
	for _, cone in ipairs({ CFG.CONE, CFG.WIDE_CONE }) do
		for _, m in ipairs(arena:GetChildren()) do
			if m:IsA("Model") and m.Name ~= "WaterController" and m ~= own and not falling(m) then
				local t = pillarTop(m)
				if t and t.Size.X > 20 then
					local d = flat(t.Position - pos)
					local ang = math.deg(math.acos(math.clamp(d.Unit:Dot(aim), -1, 1)))
					local topY = t.Position.Y + t.Size.Y / 2
					if ang <= cone and d.Magnitude <= CFG.RANGE + math.min(t.Size.X, t.Size.Z) / 2 and topY > CFG.WATER_Y + 4 then
						local s = ang + d.Magnitude * 0.1
						if not bestS or s < bestS then best, bestS = { m = m, t = t, topY = topY }, s end
					end
				end
			end
		end
		if best then break end
	end
	if not best then return nil, own, g end
	local dir = unitFlat(best.t.Position - pos, aim)
	-- walk from him toward the target: the last ground point on his side, the first ground point on the far side
	local startP, endP
	local lastOwn
	for d = 0, CFG.RANGE + 30, 1 do
		local p = pos + dir * d
		local hit = Workspace:Raycast(Vector3.new(p.X, math.max(feetY, best.topY) + 6, p.Z), Vector3.new(0, -30, 0), rp)
		local m = hit and pillarOf(hit.Instance)
		if not startP then
			if m ~= nil and m ~= best.m and math.abs(hit.Position.Y - feetY) < 3 then lastOwn = hit.Position
			elseif lastOwn then startP = lastOwn end
		elseif m == best.m and hit and hit.Position.Y > best.topY - 1.2 then
			-- on the flat top now (not the capital's flared lip): end INSET studs further in, at the top's real height there
			local e = hit.Position + dir * CFG.INSET
			local h2 = Workspace:Raycast(Vector3.new(e.X, best.topY + 8, e.Z), Vector3.new(0, -20, 0), rp)
			endP = (h2 and pillarOf(h2.Instance) == best.m) and h2.Position or e
			break
		end
	end
	if not startP then startP = Vector3.new(pos.X, feetY, pos.Z) end
	if not endP then return nil, own, g end
	local span = flat(endP - startP).Magnitude
	if span < 6 or span > CFG.RANGE + 10 then return nil, own, g end
	return { start = startP - dir * 1.5, finish = endP, dir = dir, target = best.m, span = span }
end
-- the fallbacks: in the air -> a pad under his feet; on a pillar with nothing in the cone -> a ledge out from his edge
local function fallbackPlan(char, pos, aim, own, g, vel)
	local rp = rayParams(char)
	if not g then
		-- he is falling and his own client moves him: put the pad where he will be when it reaches his screen (~0.3 s), not where he was
		local vy = math.min(0, vel and vel.Y or 0)
		local lead = vel and Vector3.new(vel.X, 0, vel.Z) * 0.2 or Vector3.new()
		local feet = pos + lead + Vector3.new(0, math.max(vy * 0.3, -30) - 3.4, 0)
		if feet.Y < CFG.WATER_Y + 2 then return nil end
		return { pad = true, center = feet, dir = aim, life = CFG.SHORT_LIFE }
	end
	local feetY = g.Position.Y
	local edge
	for d = 0, 60, 1 do
		local p = pos + aim * d
		local hit = Workspace:Raycast(Vector3.new(p.X, feetY + 5, p.Z), Vector3.new(0, -12, 0), rp)
		if hit and math.abs(hit.Position.Y - feetY) < 3 then edge = Vector3.new(p.X, hit.Position.Y, p.Z) elseif edge then break end
	end
	if not edge then return nil end
	return { start = edge - aim * 1.5, finish = edge + aim * CFG.LEDGE, dir = aim, span = CFG.LEDGE, ledge = true, life = CFG.SHORT_LIFE }
end
local function bridgePlan(char, pos, aim, vel)
	local p, own, g = plan(char, pos, aim)
	if p then p.life = CFG.LIFE return p end
	return fallbackPlan(char, pos, aim, own, g, vel)
end
B.plan, B.bridgePlan = plan, bridgePlan

local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 100 s.RollOffMinDistance = 8
	s.Parent = parent s:Play() Debris:AddItem(s, 3)
end
local function dust(pos, n)
	local a = Instance.new("Part") a.Anchored = true a.CanCollide = false a.CanQuery = false a.CanTouch = false a.Transparency = 1 a.Size = Vector3.new(1, 1, 1) a.CFrame = CFrame.new(pos) a.Parent = folder
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.dust e.Color = ColorSequence.new(Color3.fromRGB(215, 185, 140)) e.LightEmission = 0
	e.Size = NumberSequence.new(1.2, 2.4) e.Transparency = NumberSequence.new(0.3, 1) e.Lifetime = NumberRange.new(0.4, 0.7) e.Speed = NumberRange.new(2, 5)
	e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 3 e.Parent = a e:Emit(n)
	local s = Instance.new("ParticleEmitter") s.Texture = TEX.spark s.Color = ColorSequence.new(GOLD) s.LightEmission = 1 s.Size = NumberSequence.new(0.3, 0)
	s.Lifetime = NumberRange.new(0.2, 0.35) s.Speed = NumberRange.new(6, 10) s.SpreadAngle = Vector2.new(70, 70) s.Rate = 0 s.Parent = a s:Emit(math.ceil(n / 2))
	Debris:AddItem(a, 1)
end
local function playAnim(hum, id)
	if not hum or not id or id == "rbxassetid://0" then return end
	local an = hum:FindFirstChildOfClass("Animator")
	if not an then return end
	pcall(function() local a = Instance.new("Animation") a.AnimationId = id local t = an:LoadAnimation(a) t.Priority = Enum.AnimationPriority.Action t:Play(0.05) end)
end
local bridges = {}
local function crumble(br)
	if br.gone then return end
	br.gone = true
	for i = #br.parts, 1, -1 do
		local p = br.parts[i]
		task.delay((#br.parts - i) * 0.02, function()
			if p.Parent then
				p.CanCollide = false
				TweenService:Create(p, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = p.CFrame * CFrame.new(0, -14, 0) * CFrame.Angles(math.random() - 0.5, 0, math.random() - 0.5), Transparency = 1 }):Play()
				Debris:AddItem(p, 0.7)
			end
		end)
	end
	task.delay(#br.parts * 0.02 + 0.8, function() if br.model.Parent then br.model:Destroy() end end)
end
local function blueprint(cf, size)
	local bp = Instance.new("Part") bp.Name = "Blueprint" bp.Anchored = true bp.CanCollide = false bp.CanQuery = false bp.CanTouch = false bp.CastShadow = false
	bp.Material = Enum.Material.Neon bp.Color = BLUE bp.Transparency = 0.65 bp.Size = size bp.CFrame = cf bp.Parent = folder
	local sb = Instance.new("SelectionBox") sb.Adornee = bp sb.Color3 = BLUE sb.LineThickness = 0.08 sb.SurfaceTransparency = 1 sb.Parent = bp
	TweenService:Create(bp, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(bp, 1)
end
-- the last WARN seconds: creak, shake, darken
local function warnThenCrumble(br, life)
	task.delay(math.max(0.1, life - CFG.WARN), function()
		if br.gone then return end
		if br.parts[1] then soundAt(br.parts[math.ceil(#br.parts / 2)] or br.parts[1], SND.creak, 0.5, 0.7) end
		for _, p in ipairs(br.parts) do
			if p.Parent then
				TweenService:Create(p, TweenInfo.new(CFG.WARN), { Color = p.Color:Lerp(Color3.fromRGB(70, 45, 25), 0.6) }):Play()
				local base = p.CFrame
				local tw = TweenService:Create(p, TweenInfo.new(0.07, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, math.floor(CFG.WARN / 0.14), true), { CFrame = base * CFrame.new((math.random() - 0.5) * 0.25, 0, 0) * CFrame.Angles(0, 0, (math.random() - 0.5) * 0.05) })
				tw:Play()
			end
		end
	end)
	task.delay(life, function() crumble(br) end)
end
local function buildPad(player, char, hum, p)
	local model = Instance.new("Model") model.Name = "Pad_" .. player.Name model.Parent = folder
	local br = { model = model, parts = {}, owner = player, born = now() }
	table.insert(bridges, br)
	local right = Vector3.new(-p.dir.Z, 0, p.dir.X)
	local up = Vector3.new(0, 1, 0)
	local n = math.floor(CFG.PAD / CFG.PLANK)
	playAnim(hum, ANIM.hammer)
	pcall(function() bEvent:FireAllClients("build", player, p.center, p.center) end)
	blueprint(CFrame.fromMatrix(p.center - up * (CFG.THICK / 2), right, up, -p.dir), Vector3.new(CFG.PAD, CFG.THICK, CFG.PAD))
	for i = 1, n do
		local c = p.center + p.dir * ((i - 0.5) * CFG.PAD / n - CFG.PAD / 2) - up * (CFG.THICK / 2)
		local plank = Instance.new("Part") plank.Name = "Plank" plank.Anchored = true plank.CanCollide = true plank.Material = Enum.Material.WoodPlanks
		plank.Color = WOOD[(i % #WOOD) + 1]
		local cf = CFrame.fromMatrix(c, right, up, -p.dir)
		plank.Size = Vector3.new(CFG.PAD, CFG.THICK, CFG.PAD / n - CFG.GAP)
		plank.CFrame = cf
		plank.Parent = model
		table.insert(br.parts, plank)
	end
	dust(p.center, 14)
	soundAt(br.parts[1], SND.tap, 0.6, 1.2)
	soundAt(br.parts[1], SND.done, 0.5, 1.7)
	warnThenCrumble(br, p.life or CFG.SHORT_LIFE)
	return br
end
B.buildPad = buildPad
local function build(player, char, hum, p)
	if p.pad then return buildPad(player, char, hum, p) end
	local model = Instance.new("Model") model.Name = (p.ledge and "Ledge_" or "Bridge_") .. player.Name model.Parent = folder
	local br = { model = model, parts = {}, owner = player, born = now() }
	table.insert(bridges, br)
	local s, f = p.start, p.finish
	local len = (f - s).Magnitude
	local n = math.max(1, math.ceil(len / (CFG.PLANK + CFG.GAP)))
	local along = (f - s).Unit
	local right = along:Cross(Vector3.new(0, 1, 0)).Unit
	local up = right:Cross(along).Unit
	playAnim(hum, ANIM.hammer)
	soundAt(char:FindFirstChild("HumanoidRootPart") or char, SND.saw, 0.6, 1.2)
	pcall(function() bEvent:FireAllClients("build", player, s, f) end)
	blueprint(CFrame.fromMatrix((s + f) / 2 - up * (CFG.THICK / 2), right, up, -along), Vector3.new(CFG.WIDTH, CFG.THICK, len))
	for i = 1, n do
		if br.gone then return br end
		local c = s + along * ((i - 0.5) * len / n) - up * (CFG.THICK / 2)
		local plank = Instance.new("Part") plank.Name = "Plank" plank.Anchored = true plank.CanCollide = true plank.Material = Enum.Material.WoodPlanks
		plank.Color = WOOD[(i % #WOOD) + 1] plank.TopSurface = Enum.SurfaceType.Smooth plank.BottomSurface = Enum.SurfaceType.Smooth
		local cf = CFrame.fromMatrix(c, right, up, -along)
		plank.Size = Vector3.new(CFG.WIDTH, CFG.THICK, len / n - CFG.GAP)
		plank.CFrame = cf * CFrame.new(0, -1.5, 0)
		plank.Transparency = 0.6
		plank.Parent = model
		TweenService:Create(plank, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf, Transparency = 0 }):Play()
		table.insert(br.parts, plank)
		if i % 3 == 1 then dust(c, 6) soundAt(plank, SND.tap, 0.45, 1.3 + math.random() * 0.3) end
		task.wait(CFG.BUILD_DT)
	end
	-- side rails
	for _, side in ipairs({ -1, 1 }) do
		local rail = Instance.new("Part") rail.Name = "Rail" rail.Anchored = true rail.CanCollide = true rail.Material = Enum.Material.SmoothPlastic rail.Color = RAIL
		rail.Size = Vector3.new(0.35, 1.2, len)
		local c = (s + f) / 2 + right * side * (CFG.WIDTH / 2 - 0.2) + up * 0.5
		rail.CFrame = CFrame.fromMatrix(c, right, up, -along) * CFrame.new(0, 2, 0)
		rail.Transparency = 1
		rail.Parent = model
		TweenService:Create(rail, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = CFrame.fromMatrix(c, right, up, -along), Transparency = 0 }):Play()
		table.insert(br.parts, rail)
	end
	dust(f + up * 0.5, 14)
	soundAt(br.parts[#br.parts], SND.done, 0.6, 1.6)
	warnThenCrumble(br, p.life or CFG.LIFE)
	return br
end
B.build = build
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or frozen(char) or busy[player] then return end
	if (readyAt[player] or 0) > now() then return end
	local a = aimOf[player]
	local aim = (a and now() - a.t <= CFG.AIM_FRESH) and a.v or unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
	local p = bridgePlan(char, root.Position, aim, root.AssemblyLinearVelocity)
	if not p then fail(player, "No room to build!") return end
	readyAt[player] = now() + CFG.COOLDOWN
	sendCooldown(player, CFG.COOLDOWN) -- v498 (the owner 9:57 AM Oct 25, bug 2): the button counts the seconds down (was "BUILD" for the whole cooldown)
	busy[player] = true
	local ok, err = pcall(build, player, char, hum, p)
	if not ok then warn("[BuildermanServer] " .. tostring(err)) end
	busy[player] = nil
	B.last = p
end
B.press = press
if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "BuildermanPress", 8, 1) then return end -- (assistant, Nov 10 code health) same limit as Flash / Kangaroo / Swimmer
		task.spawn(press, player)
	end)
end
bEvent.OnServerEvent:Connect(function(player, what, v)
	if what == "aim" and typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z and math.abs(v.X) <= 2 and math.abs(v.Z) <= 2 then -- (assistant, Oct 31 sweep) inf/huge aim rejected
		local f = flat(v) if f.Magnitude > 0.05 then aimOf[player] = { v = f.Unit, t = now() } end
	end
end)
-- round end: every bridge goes
local function clearAll() for _, br in ipairs(bridges) do crumble(br) end bridges = {} end
B.clearAll = clearAll
local RoundStateEvent = SSS:WaitForChild("RoundStateEvent", 30) -- v571 (Gritz): wait for it so bridges clear at round end
if RoundStateEvent then RoundStateEvent.Event:Connect(function(state) if state == "Intermission" or state == "RoundStart" then clearAll() end end) end
Players.PlayerRemoving:Connect(function(p) readyAt[p] = nil aimOf[p] = nil busy[p] = nil end)
local function hook(player) player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then readyAt[player] = nil end end) end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
print("[BuildermanServer] Ready")
