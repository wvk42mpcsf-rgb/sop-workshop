-- HotPotatoServer (Tab, SOP Test, Oct 23 2026): HOT POTATO's blessing "Bomb Pass" (Poke directive #3: Bomb Maniac, ticking bomb,
-- 15-stud pass, 8 s fuse). Press the blessing (Q / BLESSING button) with someone within 15 studs: a lit bomb appears in your hand and
-- you throw it to the nearest player or bot (nobody that close = "No one in range!", nothing used). Whoever holds it can pass it on by
-- running into someone (no instant pass-back); a Hot Potato holding one can throw it again. When the 8 s fuse runs out it blows up on
-- whoever is holding it: they get blasted off (kill credit = whoever handed it to them), people right next to them get a smaller knock.
-- v419: it used to light first and wait for a second press; with spawn pillars ~40+ studs apart that blew owners off their own pillar.
-- Hooks: listens on ReplicatedStorage.UseKitAbility beside KitAbilityHandler (its kind "hotpotato" has no entry in that handler's
-- table, so the handler returns without doing anything); cooldown messages go back on the same remote the way TemporalStasisServer
-- does (KitAbilityUI / SOPActionHUD untouched). Fuse + flight wait out a Chronos freeze (SOPWorldClock). Knockback goes through
-- ItemHandler.push (shields, Tank weight and every item rule apply), with a plain impulse if that handle is missing.
-- Numbers: ReplicatedStorage.KitAbilities["Hot Potato"] (range, fuse, cooldown). Look: ServerStorage.HotPotatoBlessing.Bomb.
-- ROLLBACK: disable this script and restore KitAbilities from ServerStorage.SOPhotpotato_Removed.
-- v427 fix pass: a bomb that comes back to a Hot Potato can be thrown during his cooldown (cdSync), his button no longer flashes
-- "ready" after throwing someone else's bomb, and the holder's banner holds still during a Chronos freeze (HPBombLeft).
-- v426 copy: ServerStorage.SOPv427_Removed.HotPotatoServer_v426.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local KIT = "Hot Potato"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)
local WorldClock = nil
pcall(function() WorldClock = require(SSS:WaitForChild("SOPWorldClock", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	RANGE = DEF.range or 15, FUSE = DEF.fuse or 8, COOLDOWN = DEF.cooldown or 16,
	TOUCH = 4.5, BOT_TOUCH = 5.5, WINDUP = 0.35, NO_PASSBACK = 1.5, PASS_COOL = 0.6, FLIGHT = 0.4, ARC = 4,
	HOLDER_POWER = 88, HOLDER_LIFT = 0.75, SPLASH_R = 8, SPLASH_POWER = 46, SPLASH_LIFT = 0.5,
	SCALE = 0.85,
}
local ANIM = { hold = "rbxassetid://90561316656933", raise = "rbxassetid://105768628908554", throw = "rbxassetid://137534543761710" }
local SND = { tick = "rbxassetid://7743999789", fuse = "rbxassetid://9114446852", boom = "rbxassetid://9117982785", throw = "rbxassetid://9126229490", light = "rbxassetid://9116422213" }

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local function now() return os.clock() end
local function held(t0) if WorldClock and WorldClock.heldSince then local ok, s = pcall(WorldClock.heldSince, t0) if ok and type(s) == "number" then return s end end return 0 end
local function stopped() if WorldClock and WorldClock.stopped then local ok, s = pcall(WorldClock.stopped) return ok and s end return false end

local bombs = {} -- list of { owner, model, body, gui, label, holder, passer, prev, prevUntil, passCool, t0, flying, tracks, ownerCooled }
local readyAt = {} -- [Player] = os.clock() when the blessing is ready again
local HotPotato = { bombs = bombs, CFG = CFG }
_G.SOPHotPotato = HotPotato -- harness / live-smoke handle

local function sendCooldown(player, seconds, msg, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, msg, label) end) end
end
local function fighter(model)
	if typeof(model) ~= "Instance" or not model.Parent then return nil end
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	local pl = Players:GetPlayerFromCharacter(model)
	if pl and (not pl:GetAttribute("InRound") or pl:GetAttribute("RoundFrozen")) then return nil end
	return root, hum, pl
end
local function remaining(b) return CFG.FUSE - (now() - b.t0 - held(b.t0)) end
local function bombOf(model) for _, b in ipairs(bombs) do if b.holder == model then return b end end return nil end
HotPotato.bombOf = bombOf
-- v427 (fix pass, sweep bugs 2 + G): a Hot Potato holding a bomb can always throw it. KitAbilityUI / SOPActionHUD (locked) gate
-- Q / the BLESSING button on the client's own cooldown clock, so a bomb that came back to him during his 16 s cooldown could not
-- be thrown (the banner said "Press Q"). Now, while he holds a bomb, the server tells his button it is ready; the moment the bomb
-- leaves his hands (throw, touch pass, blast) it shows his real remaining cooldown again. Throwing someone else's bomb no longer
-- flashes "ready" while his own cooldown runs. Server-side only; the press path below already threw a held bomb.
local function cdSync(model)
	local pl = typeof(model) == "Instance" and Players:GetPlayerFromCharacter(model)
	if not pl or not pl.Parent or KitManager:getKitName(pl) ~= KIT then return end
	local left = (readyAt[pl] or 0) - now()
	if left <= 0.05 then return end
	local b = bombOf(model)
	if b and not b.flying then sendCooldown(pl, 0.05, true) else sendCooldown(pl, left, true) end
end
HotPotato.cdSync = cdSync

-- ===== the bomb model =====
local function template()
	local f = SS:FindFirstChild("HotPotatoBlessing")
	return f and f:FindFirstChild("Bomb")
end
local function makeBomb()
	local tpl = template()
	local m
	if tpl then
		m = tpl:Clone()
	else
		m = Instance.new("Model")
		local p = Instance.new("Part") p.Name = "Bomb_Body" p.Shape = Enum.PartType.Ball p.Size = Vector3.new(1.4, 1.4, 1.4)
		p.Color = Color3.fromRGB(43, 45, 66) p.Material = Enum.Material.SmoothPlastic p.Parent = m m.PrimaryPart = p
	end
	m.Name = "SOPBlessingBomb"
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true p.CastShadow = false end
	end
	if tpl and CFG.SCALE ~= 1 then pcall(function() m:ScaleTo(CFG.SCALE) end) end
	local body = m.PrimaryPart or m:FindFirstChild("Bomb_Body")
	local gui = body:FindFirstChild("Countdown")
	local label = gui and gui:FindFirstChild("Num", true)
	return m, body, gui, label
end
local function soundAt(part, id, vol, pitch)
	local s = Instance.new("Sound")
	s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMode = Enum.RollOffMode.InverseTapered s.RollOffMinDistance = 10 s.RollOffMaxDistance = 90
	s.Parent = part
	s:Play()
	s.Ended:Connect(function() s:Destroy() end)
	task.delay(6, function() if s.Parent then s:Destroy() end end)
	return s
end

-- ===== holding =====
local function stopTracks(b)
	for _, t in ipairs(b.tracks or {}) do pcall(function() t:Stop(0.15) end) end
	b.tracks = {}
end
local function playOn(model, id, looped, prio, fade)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, track = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local t = animator:LoadAnimation(a)
		t.Looped = looped and true or false
		t.Priority = prio or Enum.AnimationPriority.Action
		t:Play(fade or 0.12)
		return t
	end)
	return ok and track or nil
end
local function holdCF(model)
	-- in his right hand (raised by the hold anims); with an item out the item's own hold anim owns that arm, so the bomb floats
	-- over his head instead (readable for everyone either way). Bots / anything without a right arm: over the head too.
	local arm = model:FindFirstChild("Right Arm")
	local tool = model:FindFirstChildOfClass("Tool")
	if arm and arm:IsA("BasePart") and not tool then return arm, CFrame.new(0.05, -1.55, -0.1), "hand" end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then return head, CFrame.new(0, 2.0, 0), "head" end
	local root = model:FindFirstChild("HumanoidRootPart")
	return root, CFrame.new(0, 3.3, 0), "head"
end
local function attach(b, model)
	local m = b.model
	for _, w in ipairs(b.body:GetChildren()) do if w.Name == "HPHold" then w:Destroy() end end
	m.Parent = model
	for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = false end end
	local part, off, mode = holdCF(model)
	if not part then return false end
	b.mode = mode
	b.body.CFrame = part.CFrame * off
	local w = Instance.new("Weld")
	w.Name = "HPHold" w.Part0 = part w.Part1 = b.body w.C0 = off w.C1 = CFrame.new()
	w.Parent = b.body
	stopTracks(b)
	if mode == "hand" then
		local r = playOn(model, ANIM.raise, false, Enum.AnimationPriority.Action2, 0.05)
		local h = playOn(model, ANIM.hold, true, Enum.AnimationPriority.Action, 0.15)
		b.tracks = { r, h }
	end
	return true
end
local function setHolder(b, model, passer)
	local old = b.holder
	if b.holder and b.holder.Parent then pcall(function() b.holder:SetAttribute("HPBombUntil", nil) b.holder:SetAttribute("HPBombOwn", nil) b.holder:SetAttribute("HPBombLeft", nil) end) end
	if b.holder then b.prev, b.prevUntil = b.holder, now() + CFG.NO_PASSBACK end -- (after a throw, throw() already set prev = the thrower)
	b.holder = model
	if passer then b.passer = passer end
	b.passCool = now() + CFG.PASS_COOL
	attach(b, model)
	pcall(function()
		model:SetAttribute("HPBombUntil", Workspace:GetServerTimeNow() + math.max(0, remaining(b)))
		model:SetAttribute("HPBombOwn", b.owner and b.owner.Character == model or false)
	end)
	if old and old ~= model then pcall(cdSync, old) end -- v427
	pcall(cdSync, model) -- v427
end
local function ownerPassed(b)
	if b.ownerCooled or not b.owner or not b.owner.Parent then return end
	b.ownerCooled = true
	readyAt[b.owner] = now() + CFG.COOLDOWN
	sendCooldown(b.owner, CFG.COOLDOWN)
end
local function knockerOf(model)
	if typeof(model) ~= "Instance" then return nil end
	return Players:GetPlayerFromCharacter(model) or model
end

-- ===== cleanup / explosion =====
local function removeBomb(b, why)
	for i, o in ipairs(bombs) do if o == b then table.remove(bombs, i) break end end
	stopTracks(b)
	if b.holder and b.holder.Parent then pcall(function() b.holder:SetAttribute("HPBombUntil", nil) b.holder:SetAttribute("HPBombOwn", nil) b.holder:SetAttribute("HPBombLeft", nil) end) end
	if b.model and b.model.Parent then b.model:Destroy() end
	if b.holder then pcall(cdSync, b.holder) end -- v427: back to his real cooldown
	if b.owner and not b.ownerCooled and b.owner.Parent then -- he never got rid of it: the cooldown starts now
		b.ownerCooled = true
		readyAt[b.owner] = now() + CFG.COOLDOWN
		sendCooldown(b.owner, CFG.COOLDOWN, true)
	end
end
local function push(root, dir, power, lift, knocker)
	local ih = rawget(_G, "SOPItemHandler")
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, lift, knocker)
		if ok then return res end
	end
	local model = root.Parent
	if CombatUtil.isProtected(model) then return false end
	if knocker and KnockTag and not CombatUtil.isSelfKnock(model, knocker) then KnockTag:tag(model, knocker) end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(1, 0, 0)
	local s = CombatUtil.knockbackScale(model)
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = (flat * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	game:GetService("Debris"):AddItem(bv, 0.4)
	return true
end
local function arenaCenter()
	local arena = Workspace:FindFirstChild("Arena")
	local mid = arena and arena:FindFirstChild("MiddlePillar")
	if mid then local ok, cf = pcall(function() return mid:GetPivot() end) if ok then return cf.Position end end
	return nil
end
local function flash(pos)
	local ball = Instance.new("Part")
	ball.Name = "HPBoom" ball.Shape = Enum.PartType.Ball ball.Anchored = true ball.CanCollide = false ball.CanQuery = false ball.CanTouch = false
	ball.Material = Enum.Material.Neon ball.Color = Color3.fromRGB(255, 176, 46) ball.Size = Vector3.new(2, 2, 2) ball.Position = pos
	ball.CastShadow = false ball.Parent = Workspace
	local ring = Instance.new("Part")
	ring.Name = "HPBoomRing" ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
	ring.Material = Enum.Material.Neon ring.Color = Color3.fromRGB(217, 4, 41) ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.3, 2, 2) ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)) ring.Parent = Workspace
	TweenService:Create(ball, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(CFG.SPLASH_R * 1.6, CFG.SPLASH_R * 1.6, CFG.SPLASH_R * 1.6), Transparency = 1 }):Play()
	TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, CFG.SPLASH_R * 2.6, CFG.SPLASH_R * 2.6), Transparency = 1 }):Play()
	local light = Instance.new("PointLight") light.Color = Color3.fromRGB(255, 150, 40) light.Range = 24 light.Brightness = 6 light.Parent = ball
	local e = Instance.new("Explosion")
	e.BlastPressure = 0 e.BlastRadius = CFG.SPLASH_R e.DestroyJointRadiusPercent = 0 e.ExplosionType = Enum.ExplosionType.NoCraters
	e.Position = pos e.Visible = true e.Parent = Workspace
	soundAt(ball, SND.boom, 1.0, 1.0)
	task.delay(1.2, function() ball:Destroy() ring:Destroy() end)
end
local function explode(b)
	local holder = b.holder
	local root = holder and holder.Parent and holder:FindFirstChild("HumanoidRootPart")
	local pos = (root and root.Position) or (b.body and b.body.Position)
	local credit = b.passer
	if credit and typeof(credit) == "Instance" and credit:IsA("Player") and credit.Character == holder then credit = nil end
	if credit == holder then credit = nil end
	removeBomb(b, "boom")
	if not pos then return end
	flash(pos + Vector3.new(0, 1, 0))
	if root and holder.Parent and fighter(holder) then
		local c = arenaCenter()
		local dir = c and Vector3.new(pos.X - c.X, 0, pos.Z - c.Z) or Vector3.new(0, 0, 0)
		if dir.Magnitude < 2 then local lk = root.CFrame.LookVector dir = Vector3.new(-lk.X, 0, -lk.Z) end
		push(root, dir, CFG.HOLDER_POWER, CFG.HOLDER_LIFT, credit)
		holder:SetAttribute("HPBlastedAt", Workspace:GetServerTimeNow())
	end
	for _, e in ipairs(CombatUtil.inRadius(pos, holder, CFG.SPLASH_R)) do
		local d = e.root.Position - pos
		push(e.root, Vector3.new(d.X, 0, d.Z), CFG.SPLASH_POWER, CFG.SPLASH_LIFT, credit or (b.owner and b.owner.Parent and b.owner) or nil)
	end
	HotPotato.lastBoom = { pos = pos, holder = holder, t = now() }
end

-- ===== throw =====
local function validTarget(e, b)
	if not e or not e.model then return false end
	if bombOf(e.model) then return false end
	return true
end
local function throw(b, fromModel, target)
	b.flying = true
	stopTracks(b)
	local tr = playOn(fromModel, ANIM.throw, false, Enum.AnimationPriority.Action2, 0.05)
	if tr then b.tracks = { tr } end
	pcall(function() fromModel:SetAttribute("HPBombUntil", nil) fromModel:SetAttribute("HPBombOwn", nil) fromModel:SetAttribute("HPBombLeft", nil) end)
	local passer = knockerOf(fromModel)
	b.prev, b.prevUntil = fromModel, now() + CFG.NO_PASSBACK
	b.holder = nil
	pcall(cdSync, fromModel) -- v427: out of his hands: his button shows his real cooldown again
	soundAt(b.body, SND.throw, 0.7, 1.15)
	task.spawn(function()
		task.wait(0.12) -- the arm comes over first
		if not b.model.Parent then return end
		for _, w in ipairs(b.body:GetChildren()) do if w.Name == "HPHold" then w:Destroy() end end
		local p0 = b.body.Position
		b.model.Parent = Workspace
		for _, p in ipairs(b.model:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true end end
		local t0 = now()
		local spin = 0
		while true do
			local troot = target.model.Parent and target.model:FindFirstChild("HumanoidRootPart")
			if not troot then break end
			local u = (now() - t0 - held(t0)) / CFG.FLIGHT
			if u >= 1 then break end
			local p1 = troot.Position + Vector3.new(0, 1.5, 0)
			local p = p0:Lerp(p1, u) + Vector3.new(0, CFG.ARC * 4 * u * (1 - u), 0)
			spin += 0.35
			pcall(function() b.model:PivotTo(CFrame.new(p) * CFrame.Angles(spin, spin * 0.6, 0)) end)
			RunService.Heartbeat:Wait()
		end
		if not table.find(bombs, b) then return end
		b.flying = false
		if fighter(target.model) and not bombOf(target.model) then
			b.prevUntil = now() + CFG.NO_PASSBACK -- the catcher can't hand it straight back
			setHolder(b, target.model, passer)
			soundAt(b.body, SND.light, 0.4, 1.4)
		else
			explode(b) -- the catcher is gone: it pops where it is
		end
	end)
end
HotPotato.throw = throw

-- ===== the blessing button =====
local function press(player)
	if KitManager:getKitName(player) ~= KIT then return end
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	local char = player.Character
	local root = fighter(char)
	if not root then return end
	if type(char:GetAttribute("ChronosStasis")) == "number" then return end
	if (char:GetAttribute("SOPTimeStopUntil") or 0) > now() then return end
	local mine = bombOf(char)
	if mine then
		if mine.flying then return end
		local e = CombatUtil.nearest(root.Position, char, CFG.RANGE + 0.5, function(t) return validTarget(t, mine) end)
		if not e then sendCooldown(player, 0, "No one in range!") return end
		if mine.owner == player then ownerPassed(mine) end -- v427: (no "ready" flash for someone else's bomb; throw() syncs his cooldown)
		throw(mine, char, e)
		return
	end
	for _, b in ipairs(bombs) do if b.owner == player and not b.ownerCooled then return end end -- one bomb of his own at a time
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left, true) return end
	-- (playtest v418: spawn pillars sit ~40+ studs apart, so a bomb lit with nobody near just blew its owner off his own pillar)
	-- one press: only with someone within range, light it in his hand and throw it a beat later; nobody near = no bomb, no cooldown
	local target = CombatUtil.nearest(root.Position, char, CFG.RANGE + 0.5, function(t) return validTarget(t, nil) end)
	if not target then sendCooldown(player, 0, "No one in range!") return end
	local m, body, gui, label = makeBomb()
	local b = { owner = player, model = m, body = body, gui = gui, label = label, t0 = now(), passCool = 0, lastTick = 99, tracks = {} }
	b.passer = player
	b.flying = true -- (no touch passes / second press during the wind-up)
	table.insert(bombs, b)
	setHolder(b, char, player)
	pcall(function() char:SetAttribute("HPBombUntil", nil) end) -- (no "YOU HAVE THE BOMB!" banner flash during his own 0.35 s wind-up)
	b.prev, b.prevUntil = nil, 0
	soundAt(body, SND.light, 0.55, 1.2)
	local fuse = body:FindFirstChild("FuseSizzle")
	if fuse and fuse:IsA("Sound") then fuse:Play() end
	sendCooldown(player, 0.05, true)
	task.delay(CFG.WINDUP, function()
		if not table.find(bombs, b) or b.holder ~= char then return end
		b.flying = false
		local r2 = fighter(char)
		local e = target
		if not (e.model.Parent and fighter(e.model) and validTarget(e, b)) or (r2 and (e.root.Position - r2.Position).Magnitude > CFG.RANGE + 4) then
			e = r2 and CombatUtil.nearest(r2.Position, char, CFG.RANGE + 0.5, function(t) return validTarget(t, b) end)
		end
		if not r2 or not e then -- he got knocked away / everyone left range in that beat: the bomb fizzles, no cooldown
			b.ownerCooled = true
			removeBomb(b, "fizzle")
			sendCooldown(player, 0, "No one in range!")
			return
		end
		ownerPassed(b)
		throw(b, char, e)
	end)
end
HotPotato.press = press
-- test hook (cloud smoke): a bomb with no owner put straight into a model's hand; the normal fuse / passes / blast take it from there
function HotPotato.debugLight(model)
	if not fighter(model) or bombOf(model) then return nil end
	local m, body, gui, label = makeBomb()
	local b = { owner = nil, model = m, body = body, gui = gui, label = label, t0 = now(), passCool = 0, lastTick = 99, tracks = {} }
	table.insert(bombs, b)
	setHolder(b, model, nil)
	b.prev, b.prevUntil = nil, 0
	return b
end
if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "HotPotatoBlessing", 8, 1) then return end
		local ok, err = pcall(press, player)
		if not ok then warn("[HotPotato] " .. tostring(err)) end
	end)
end

-- ===== the fuse, touch passes, countdown =====
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	if #bombs == 0 then return end
	acc += dt
	if acc < 0.05 then return end
	acc = 0
	local t = now()
	for i = #bombs, 1, -1 do
		local b = bombs[i]
		local ok, err = pcall(function()
			if not b.model or not b.model.Parent then removeBomb(b, "gone") return end
			local left = remaining(b)
			-- countdown label + ticking (faster at the end)
			if b.label then
				local n = math.max(0, math.ceil(left))
				if b.shown ~= n then
					b.shown = n
					b.label.Text = tostring(n)
					b.label.TextColor3 = n > 5 and Color3.fromRGB(255, 209, 102) or (n > 2 and Color3.fromRGB(255, 140, 40) or Color3.fromRGB(255, 70, 70))
					local sc = b.label:FindFirstChildOfClass("UIScale")
					if sc then sc.Scale = 1.35 TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end
				end
			end
			if not stopped() then
				local step = left > 4 and 1 or (left > 1.5 and 0.5 or 0.25)
				local slot = math.floor(left / step)
				if slot ~= b.lastTick and left > 0 then
					b.lastTick = slot
					soundAt(b.body, SND.tick, left > 3 and 0.45 or 0.7, left > 3 and 1 or 1.25)
				end
			end
			if left <= 0 then explode(b) return end -- (a bomb still in the air pops where it is)
			if b.flying then return end
			local h = b.holder
			local root = h and fighter(h)
			if not root then removeBomb(b, "holder gone") return end
			-- v427 (sweep bug B): the holder's banner (HotPotatoClient) counts to HPBombUntil, but the fuse waits out a Chronos freeze:
			-- during a freeze HPBombLeft holds the paused seconds, and HPBombUntil is kept in step so it is right the moment time runs
			do
				local lv = math.max(0, left)
				local want = Workspace:GetServerTimeNow() + lv
				local cur = h:GetAttribute("HPBombUntil")
				if type(cur) == "number" and math.abs(cur - want) > 0.15 then h:SetAttribute("HPBombUntil", want) end
				if stopped() then
					if type(h:GetAttribute("HPBombLeft")) ~= "number" then h:SetAttribute("HPBombLeft", lv) end
				elseif h:GetAttribute("HPBombLeft") ~= nil then
					h:SetAttribute("HPBombLeft", nil)
				end
			end
			do local _, _, want = holdCF(h) if want ~= b.mode then attach(b, h) end end -- item out / put away: hand <-> over the head
			if t < b.passCool then return end
			local isBot = not Players:GetPlayerFromCharacter(h)
			for _, e in ipairs(CombatUtil.inRadius(root.Position, h, isBot and CFG.BOT_TOUCH or CFG.TOUCH)) do
				if not bombOf(e.model) and not (e.model == b.prev and t < (b.prevUntil or 0)) then
					if b.owner and b.owner.Character == h then ownerPassed(b) end
					setHolder(b, e.model, knockerOf(h))
					soundAt(b.body, SND.throw, 0.5, 1.4)
					break
				end
			end
		end)
		if not ok then warn("[HotPotato] " .. tostring(err)) pcall(removeBomb, b, "error") end
	end
end)

-- ===== resets =====
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then
			for i = #bombs, 1, -1 do local b = bombs[i] if b.owner == player and b.holder == player.Character then removeBomb(b, "round over") end end
			local had = (readyAt[player] or 0) > now()
			readyAt[player] = nil
			if had and KitManager:getKitName(player) == KIT then sendCooldown(player, 0.05, true) end
		end
	end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function()
		for i = #bombs, 1, -1 do local b = bombs[i] if b.owner == player and b.holder == player.Character then removeBomb(b, "morph") end end
	end)
end
Players.PlayerAdded:Connect(hook)
for _, pl in ipairs(Players:GetPlayers()) do hook(pl) end
Players.PlayerRemoving:Connect(function(player)
	for i = #bombs, 1, -1 do local b = bombs[i] if b.owner == player or (b.holder and b.holder == player.Character) then removeBomb(b, "left") end end
	readyAt[player] = nil
end)
print("[HotPotatoServer] Ready")
