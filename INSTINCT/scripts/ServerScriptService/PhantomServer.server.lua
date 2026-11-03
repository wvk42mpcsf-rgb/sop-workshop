-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ServerScriptService.PhantomServer (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- PhantomServer (Tab, SOP Test, Oct 23 2026, task 4bf8c332): PHANTOM's blessing "Phase Walk" (replaces the plain 3 s invisibility).
-- the owner 1:59 PM: "Check out all the other abilities and make them better too". Before: Q made him invisible for 3 s and nothing else;
-- he could never cross a gap with it. Now (Q / Y / the BLESSING button, 16 s): he bursts into a violet ghost cloud and goes INVISIBLE
-- to everyone else (same as before: bots lose him, his own screen gets the purple edge) AND weightless for 4 s: he floats at the height he
-- started and walks on thin air 40% faster, so he can drift straight across the gap to the next pillar (4 s x 22 studs/s = ~90 studs).
-- If the phase runs out while he is over the sea it carries on (up to 2.5 s more) until there is ground under him. Knockback can't
-- touch him while phased. When it ends he reappears with a "BOO!": a ghost-scream shock ring that knocks everyone within 12 studs
-- away (power 50, credit to him) - or press again during the phase to BOO early. Death, round end, a morph, Chronos's freeze or
-- leaving ends it at once (no BOO) and puts everything back.
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "phasewalk" has no entry there, so the old invis no longer runs).
-- ROLLBACK: ServerStorage.SOPphantom_Removed (README inside).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Phantom"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 16, DURATION = 4, OVERSEA = 2.5, SPEED_MULT = 1.4, MIN_EARLY = 0.6,
	BOO_R = 12, BOO_POWER = 50, BOO_LIFT = 0.45, WATER_Y = -1,
}
local SND = { whoosh = "rbxassetid://9125648137", boo = "rbxassetid://9117982785", swish = "rbxassetid://9126229490" } -- (SOPKitSoundDefs Warp / Boom / Whoosh2)
local TEX = { puff = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
-- Tab Oct 31 2026 anim fix: the phase float was the Phoenix Fly loop = an upright T-pose on the Phantom; now the same loop with the arms low and forward (70444711694607)
local ANIM = { cast = "rbxassetid://81922638531831", float = "rbxassetid://70444711694607" } -- v512 (Oct 27): cast = the new Phantom avatar's own signature move (was the reused Phoenix Cast) -- (reused R6 animations: Phoenix Cast / Fly)
local VIOLET = Color3.fromRGB(150, 90, 255)
local PALE = Color3.fromRGB(220, 200, 255)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local fxFolder = Workspace:FindFirstChild("PhantomFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "PhantomFX" fxFolder.Parent = Workspace end
local pEvent = RS:FindFirstChild("PhantomEvent")
if not pEvent then pEvent = Instance.new("RemoteEvent") pEvent.Name = "PhantomEvent" pEvent.Parent = RS end
local function now() return os.clock() end
local active, readyAt = {}, {}
local PH = { active = active, readyAt = readyAt, CFG = CFG }
_G.SOPPhantom = PH

local function sendCooldown(player, s, label) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, s, true, label) end) end end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart") local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function anchored(name, size, cf, color, transp, shape, mat)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = mat or Enum.Material.SmoothPlastic p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 140 s.RollOffMinDistance = 10
	s.Parent = parent s:Play() Debris:AddItem(s, 4)
end
local function cloud(pos, n, speed, color, size)
	local a = anchored("PhantomPuff", Vector3.new(1, 1, 1), CFrame.new(pos), VIOLET, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.puff e.Color = ColorSequence.new(color or VIOLET, PALE) e.LightEmission = 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 2), NumberSequenceKeypoint.new(1, (size or 2) * 2.6) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.9) e.Speed = NumberRange.new(speed * 0.4, speed) e.RotSpeed = NumberRange.new(-120, 120)
	e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 3 e.Parent = a e:Emit(n)
	local s = Instance.new("ParticleEmitter") s.Texture = TEX.spark s.Color = ColorSequence.new(PALE) s.LightEmission = 1
	s.Size = NumberSequence.new(0.6, 0) s.Lifetime = NumberRange.new(0.4, 0.8) s.Speed = NumberRange.new(speed, speed * 2) s.SpreadAngle = Vector2.new(180, 180)
	s.Rate = 0 s.Parent = a s:Emit(math.floor(n * 0.8))
	Debris:AddItem(a, 1.2)
end
local function ring(pos, d0, d1, t, color, transp)
	local p = anchored("PhantomRing", Vector3.new(0.3, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, transp or 0.15, Enum.PartType.Cylinder, Enum.Material.Neon)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
local function push(root, dir, power, lift, knocker)
	local ih = rawget(_G, "SOPItemHandler")
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, lift, knocker)
		if ok then return res end
	end
	local model = root.Parent
	if CombatUtil and CombatUtil.isProtected(model) then return false end
	if knocker and KnockTag and CombatUtil and not CombatUtil.isSelfKnock(model, knocker) then pcall(function() KnockTag:tag(model, knocker) end) end
	local f = unitFlat(dir, Vector3.new(1, 0, 0))
	local s = CombatUtil and CombatUtil.knockbackScale(model) or 1
	local bv = Instance.new("BodyVelocity") bv.Velocity = (f * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.4)
	return true
end
local function fighters(char)
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p.Character ~= char and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then table.insert(out, p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then table.insert(out, b) end end end
	return out
end
local function rayParams(char)
	local ex = { fxFolder, char }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "AbilityFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = ex rp.IgnoreWater = true
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function groundUnder(char, root)
	local hit = Workspace:Raycast(root.Position, Vector3.new(0, -60, 0), rayParams(char))
	if hit and hit.Instance and hit.Material ~= Enum.Material.Water and not string.find(string.lower(hit.Instance.Name), "water", 1, true) then return hit end
	return nil
end

-- ===== the phase =====
local function hideChar(r)
	-- (Instinct, v592) All parts go transparent, but the engine still draws the Humanoid's own
	-- name/health text - it is not a BillboardGui, so a floating name gave the Phantom away.
	if r.hum and not r.humSaved then
		r.humSaved = { name = r.hum.NameDisplayDistance, health = r.hum.HealthDisplayDistance }
		r.hum.NameDisplayDistance = 0
		r.hum.HealthDisplayDistance = 0
	end
	for _, d in ipairs(r.char:GetDescendants()) do
		if d:FindFirstAncestor("SOPBlessingBomb") then continue end -- (Tab, Oct 31 sweep) a Hot Potato bomb in his hand stays visible (and visible on whoever he passes it to)
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			if r.saved[d] == nil then r.saved[d] = d.Transparency end d.Transparency = 1
		elseif d:IsA("Decal") or d:IsA("Texture") then
			if r.saved[d] == nil then r.saved[d] = d.Transparency end d.Transparency = 1
		elseif d:IsA("BillboardGui") then
			if r.saved[d] == nil then r.saved[d] = d.Enabled end d.Enabled = false
		end
	end
end
local function showChar(r)
	if r.humSaved and r.hum and r.hum.Parent then -- (Instinct, v592) give the name/health tag back
		r.hum.NameDisplayDistance = r.humSaved.name
		r.hum.HealthDisplayDistance = r.humSaved.health
	end
	r.humSaved = nil
	for d, v in pairs(r.saved) do
		if d.Parent then
			if d:IsA("BillboardGui") then d.Enabled = v else d.Transparency = v end
		end
	end
	r.saved = {}
end
local function playAnim(hum, id, fade, speed, looped)
	if not id or id == "rbxassetid://0" then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a) tr.Priority = Enum.AnimationPriority.Action if looped ~= nil then tr.Looped = looped end tr:Play(fade or 0.05, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	if r.conn then r.conn:Disconnect() r.conn = nil end
	if r.ap then r.ap:Destroy() r.ap = nil end
	if r.att then r.att:Destroy() r.att = nil end
	if r.trail then r.trail:Destroy() r.trail = nil end
	if r.floatTr then pcall(function() r.floatTr:Stop(0.15) end) r.floatTr = nil end
	if r.aura then r.aura:Destroy() r.aura = nil end
	pcall(showChar, r)
	if r.hum and r.hum.Parent then
		if CombatUtil and CombatUtil.clearMod then pcall(CombatUtil.clearMod, r.hum, "phantom_phase") end
	end
	if r.char and r.char.Parent then r.char:SetAttribute("Phased", nil) r.char:SetAttribute("PhantomPhase", nil) r.char:SetAttribute("PhantomInvisible", nil) end
	pcall(function() pEvent:FireAllClients("off", player, why) end)
	if why ~= "left" and player.Parent then
		local left = (readyAt[player] or 0) - now()
		if left > 0.05 then sendCooldown(player, left) end
	end
end
PH.stop = stop
local function boo(player, r)
	local root = r.root
	if not root or not root.Parent then return end
	local pos = root.Position
	local g = groundUnder(r.char, root)
	local gp = g and g.Position or (pos - Vector3.new(0, 3, 0))
	cloud(pos, 26, 22, VIOLET, 2.4)
	ring(gp + Vector3.new(0, 0.3, 0), 3, CFG.BOO_R * 2.6, 0.45, VIOLET, 0.1)
	ring(gp + Vector3.new(0, 0.5, 0), 2, CFG.BOO_R * 1.8, 0.35, PALE, 0.2)
	local dome = anchored("PhantomBooDome", Vector3.new(3, 3, 3), CFrame.new(pos), VIOLET, 0.35, Enum.PartType.Ball, Enum.Material.ForceField)
	TweenService:Create(dome, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(1, 1, 1) * CFG.BOO_R * 2, Transparency = 1 }):Play()
	Debris:AddItem(dome, 0.5)
	soundAt(root, SND.boo, 1.0, 0.75)
	soundAt(root, SND.whoosh, 0.7, 0.6)
	local hits = 0
	for _, m in ipairs(fighters(r.char)) do
		local mr = m:FindFirstChild("HumanoidRootPart") local mh = m:FindFirstChildOfClass("Humanoid")
		if mr and mh and mh.Health > 0 and not frozen(m) and (mr.Position - pos).Magnitude <= CFG.BOO_R then
			if push(mr, unitFlat(mr.Position - pos, Vector3.new(1, 0, 0)), CFG.BOO_POWER, CFG.BOO_LIFT, r.char) then hits += 1 end
		end
	end
	r.hits = hits
	pcall(function() pEvent:FireAllClients("boo", player, pos, CFG.BOO_R) end)
end
-- the phase ran out over the sea: a ghostly pull to the nearest pillar top within 50 studs (none = he drops)
local function nearestTop(char, root)
	local rp = rayParams(char)
	local here = root.Position
	local best, bestD = nil, math.huge
	for a = 0, 345, 15 do
		local d = Vector3.new(math.cos(math.rad(a)), 0, math.sin(math.rad(a)))
		for r = 6, 50, 4 do
			if r < bestD then
				local p = here + d * r
				local hit = Workspace:Raycast(Vector3.new(p.X, here.Y + 30, p.Z), Vector3.new(0, -120, 0), rp)
				if hit and hit.Material ~= Enum.Material.Water and not string.find(string.lower(hit.Instance.Name), "water", 1, true)
					and hit.Position.Y < here.Y + 15 and hit.Position.Y > CFG.WATER_Y + 4 then
					-- 3 studs further in along the same line so he isn't on the lip
					local q = p + d * 3
					local hit2 = Workspace:Raycast(Vector3.new(q.X, here.Y + 30, q.Z), Vector3.new(0, -120, 0), rp)
					local use = (hit2 and math.abs(hit2.Position.Y - hit.Position.Y) < 2) and hit2.Position or hit.Position
					best, bestD = use, r
				end
			end
		end
	end
	return best
end
local function ghostPull(player, r, target)
	local root = r.root
	if not r.ap then return false end
	r.ap.ForceLimitMode = Enum.ForceLimitMode.Magnitude r.ap.MaxForce = 1e6 r.ap.Responsiveness = 25
	r.ap.MaxVelocity = 70
	r.ap.Position = target + Vector3.new(0, r.feet + 0.3, 0)
	local t0 = now()
	while active[player] == r and now() - t0 < 1.4 do
		task.wait(0.05)
		if active[player] ~= r then return false end
		if frozen(r.char) then stop(player, "frozen") return false end -- (Tab, Oct 31 sweep) frozen mid-pull (Chronos / Clock Bomb): no BOO from a frozen Phantom
		if (flat(root.Position - target)).Magnitude < 1.5 then break end
	end
	return active[player] == r
end
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) then return end
	local cur = active[player]
	if cur then -- press again during the phase: BOO early
		if now() - cur.t0 >= CFG.MIN_EARLY and groundUnder(char, root) then cur.early = true end
		return
	end
	if (readyAt[player] or 0) > now() then return end
	readyAt[player] = now() + CFG.COOLDOWN
	-- (the locked blessing button ignores presses while it shows a cooldown, so during the phase it only shows a short one: the
	-- next press reaches us and BOOs early; the real cooldown goes on the button when the phase ends)
	sendCooldown(player, CFG.MIN_EARLY, "PHASE")
	local r = { player = player, char = char, root = root, hum = hum, saved = {}, t0 = now() }
	active[player] = r
	char:SetAttribute("Phased", true)
	char:SetAttribute("PhantomPhase", true)
	char:SetAttribute("PhantomInvisible", true) -- (KeyboardWarriorServer skips targets with this)
	do -- (Tab, Oct 31 sweep) a Ghost Potion's own timer would un-hide him mid-phase, and the phase restore would then leave him at its 0.92 for the rest of the round: the potion ends here
		local ih = rawget(_G, "SOPItemHandler")
		if (char:GetAttribute("SOPGhostUntil") or 0) > 0 and type(ih) == "table" and type(ih.ghostOff) == "function" then pcall(ih.ghostOff, char) end
	end
	if CombatUtil and CombatUtil.setMod then
		local ok, res = pcall(CombatUtil.setMod, hum, "phantom_phase", { mult = CFG.SPEED_MULT, noJump = true }, CFG.DURATION + CFG.OVERSEA + 0.5)
		if not (ok and res) then pcall(CombatUtil.setMod, hum, "phantom_phase", { mult = CFG.SPEED_MULT }, CFG.DURATION + CFG.OVERSEA + 0.5) end
	end
	hideChar(r)
	playAnim(hum, ANIM.cast, 0.05, 1.3, false)
	task.delay(0.35, function() if active[player] == r then r.floatTr = playAnim(hum, ANIM.float, 0.2, 0.8, true) end end)
	-- weightless: hold his height, leave sideways movement to him
	local att = Instance.new("Attachment") att.Name = "PhantomAtt" att.Parent = root
	local ap = Instance.new("AlignPosition") ap.Name = "PhantomFloat" ap.Mode = Enum.PositionAlignmentMode.OneAttachment ap.Attachment0 = att
	ap.ForceLimitMode = Enum.ForceLimitMode.PerAxis ap.MaxAxesForce = Vector3.new(0, 1e6, 0) ap.Responsiveness = 60
	ap.Position = root.Position + Vector3.new(0, 0.6, 0) ap.Parent = root
	do local g = groundUnder(char, root) r.feet = (g and root.Position.Y - g.Position.Y < 6 and root.Position.Y - g.Position.Y) or (hum.HipHeight + root.Size.Y / 2) end
	r.att, r.ap = att, ap
	root.AssemblyLinearVelocity = flat(root.AssemblyLinearVelocity)
	-- a faint wisp trail only he sees clearly (others get a barely-there shimmer)
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 1.2, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -1.2, 0) a1.Parent = root
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Color = ColorSequence.new(VIOLET, PALE) tr.LightEmission = 0.8
	tr.Transparency = NumberSequence.new(0.88, 1) tr.Lifetime = 0.35 tr.FaceCamera = true tr.Parent = root
	r.trail = tr r.aura = a0 Debris:AddItem(a1, CFG.DURATION + CFG.OVERSEA + 1)
	cloud(root.Position, 22, 16, VIOLET, 2.2)
	ring(root.Position - Vector3.new(0, 2.8, 0), 2, 16, 0.4, VIOLET, 0.2)
	soundAt(root, SND.whoosh, 0.9, 0.8)
	pcall(function() pEvent:FireAllClients("on", player, root.Position, CFG.DURATION) end)
	r.conn = char.DescendantAdded:Connect(function(d) if active[player] == r then task.defer(function() if active[player] == r then hideChar(r) end end) end end)
	local endAt = now() + CFG.DURATION
	local hardEnd = endAt + CFG.OVERSEA
	while active[player] == r do
		task.wait(0.05)
		if active[player] ~= r then return end
		if not alive(player, char) then stop(player, "died") return end
		if frozen(char) then stop(player, "frozen") return end
		if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then stop(player, "round") return end
		if KitManager:getKitName(player) ~= KIT then stop(player, "morph") return end
		if root.Position.Y < CFG.WATER_Y + 2 then stop(player, "sea") return end
		-- float up over a pillar side in his way (up to 26 studs), so a taller next pillar doesn't stop him
		local md = flat(hum.MoveDirection)
		if md.Magnitude > 0.1 and r.ap then
			md = md.Unit
			local rp = rayParams(char)
			local wall = Workspace:Raycast(root.Position - Vector3.new(0, 2, 0), md * 4, rp)
			if wall then
				local top = Workspace:Raycast(wall.Position + md * 1.5 + Vector3.new(0, 30, 0), Vector3.new(0, -40, 0), rp)
				if top and top.Position.Y - (root.Position.Y - r.feet) < 26 then
					local want = top.Position.Y + r.feet + 0.8
					if want > r.ap.Position.Y then r.ap.Position = Vector3.new(0, want, 0) end
				end
			end
		end
		local t = now()
		if r.early or t >= hardEnd or (t >= endAt and groundUnder(char, root)) then break end
	end
	if active[player] ~= r then return end
	if not groundUnder(char, root) then
		local tgt = nearestTop(char, root)
		if tgt then r.pulled = true if not ghostPull(player, r, tgt) then return end end
	end
	-- end of the phase: BOO, then let gravity back
	if r.ap then r.ap:Destroy() r.ap = nil end
	showChar(r)
	boo(player, r)
	PH.last = r
	if r.floatTr then pcall(function() r.floatTr:Stop(0.1) end) r.floatTr = nil end
	playAnim(hum, ANIM.cast, 0.05, 1.6, false)
	stop(player, "end")
end
PH.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		task.spawn(press, player)
	end)
end
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then stop(player, "round") readyAt[player] = nil end end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function() if player:GetAttribute("RoundFrozen") then stop(player, "frozen") end end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
	player.CharacterAdded:Connect(function(c) local h = c:WaitForChild("Humanoid", 10) if h then h.Died:Connect(function() stop(player, "died") end) end end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player) stop(player, "left") readyAt[player] = nil end)
print("[PhantomServer] Ready")
