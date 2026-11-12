-- InfinitySingularityServer (assistant, SOP Test v389b candidate, Oct 21 2026; v389b: 4 s charge via the config; impact burst + hit-flash before the knockback; drift down after a shot; SingularityFireCharge for the recoil pose): INFINITY's Q blessing "HOLLOW SINGULARITY", server side.
-- the owner's spec (Oct 21, 8:04 AM) replaces Void Pull. Server-authoritative: the client only says "pressed", "aiming here" and
-- "let go"; this script runs the hover, the charge clock, the interrupt, the shot, the hits and the cooldowns.
-- Numbers + pure logic: ReplicatedStorage.InfinitySingularityConfig (tested offline). Looks: StarterPlayerScripts.InfinitySingularity
-- (every client draws the orbs / shot / impact from the attributes + events below; the kit Animate plays the poses).
--   * Hold: AlignPosition glides him HOVER_HEIGHT studs straight up (never higher than the room above him) and holds him there;
--     WalkSpeed 0 + no jump through CombatUtil (the shared, can't-get-stuck modifier). Let go / interrupt / death: the constraint is
--     removed and he drops straight back down onto the pillar he rose from.
--   * Interrupt: any hit recorded on him (KnockTag: every item, blessing and bot push writes LastKnockTime) or being shoved more than
--     SHOVE_DRIFT studs sideways off his spot -> cancelled, orbs gone, he drops, 4 s cooldown ("Interrupted!" on the button).
--   * Fire: toward the client's crosshair point (validated; falls back to where he faces). The shot is simulated here every frame;
--     the first character or wall inside its hitbox sets off the impact; everyone in the impact radius is knocked straight away from
--     it by 6..30 studs (Tank half, like every knockback; shielded / Sloth / mid-Belly-Flop players are skipped like every ability),
--     flown as a timed BodyVelocity and then braked, so nobody is flung farther than 30 studs. Kill credit through KnockTag.
--   * Cooldown 18 s after a shot (UseKitAbility's own cooldown message, so the Q square / BLESSING button count it down).
--   * Reset on death, leaving the round, round end, morphing out, leaving the game.
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- v395: Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
Debris = (rawget(_G, "SOPWorldClock") and _G.SOPWorldClock.debris(Debris)) or Debris -- v395

local Config = require(RS:WaitForChild("InfinitySingularityConfig", 10))
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local KnockTag = require(SSS:WaitForChild("KnockTag", 10))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))

local KIT = Config.KIT
local abilityRemote = RS:WaitForChild("UseKitAbility", 30) -- made by KitAbilityHandler; we only send it cooldown messages
local remote = RS:FindFirstChild("InfinitySingularity")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "InfinitySingularity"
	remote.Parent = RS
end
local fxRemote = RS:FindFirstChild("InfinitySingularityFX")
if not fxRemote then
	fxRemote = Instance.new("RemoteEvent")
	fxRemote.Name = "InfinitySingularityFX"
	fxRemote.Parent = RS
end

local data = {} -- [Player] = { st = State, char, root, hum, align, att, conns, aim, home, shotId }
local shotSeq = 0
local function now() return os.clock() end
local function serverNow() return workspace:GetServerTimeNow() end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e5 and math.abs(v.Y) < 1e5 and math.abs(v.Z) < 1e5
end
local function get(player)
	local d = data[player]
	if not d then
		d = { st = Config.newState(), conns = {} }
		data[player] = d
	end
	return d
end
local function charParts(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return char, root, hum
end
local function eligible(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return false end
	if KitManager:getKitName(player) ~= KIT then return false end
	local char, root, hum = charParts(player)
	if not (char and root and hum and hum.Health > 0) then return false end
	if char:GetAttribute("BellyFlop") then return false end
	if type(char:GetAttribute("ChronosStasis")) == "number" then return false end -- v570 (Gritz): frozen by Chronos = no charge/fire (same rule as KitAbilityHandler)
	if (tonumber(char:GetAttribute("SOPTimeStopUntil")) or 0) > now() then return false end -- (assistant, Oct 31 sweep) frozen in time by a Clock Bomb (same rule as the other blessing servers)
	return true
end
local function sendCooldown(player, seconds, msg)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, msg) end) end
end

-- ===== hover =====
local function clearHover(d)
	for _, c in ipairs(d.conns) do pcall(function() c:Disconnect() end) end
	d.conns = {}
	if d.align then pcall(function() d.align:Destroy() end) d.align = nil end
	if d.att then pcall(function() d.att:Destroy() end) d.att = nil end
	if d.hum and d.hum.Parent then pcall(CombatUtil.clearMod, d.hum, "singularity_hover") end
	if d.char and d.char.Parent then
		d.char:SetAttribute("SingularityCharge", nil)
	end
	d.char, d.root, d.hum, d.home, d.aim = nil, nil, nil, nil, nil
end
local function roomAbove(char, root)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { char }
	local fx = workspace:FindFirstChild("AbilityFX") if fx then table.insert(ex, fx) end
	local bots = workspace:FindFirstChild("Bots") if bots then table.insert(ex, bots) end
	p.FilterDescendantsInstances = ex
	p.RespectCanCollide = true
	local res = workspace:Raycast(root.Position, Vector3.new(0, Config.HOVER_HEIGHT + 3.2, 0), p)
	if not res then return Config.HOVER_HEIGHT end
	return math.clamp(res.Distance - 3.2, 0, Config.HOVER_HEIGHT) -- keep his head under a roof
end

local interrupt, cancel, fire -- forward

local function startHover(player, d)
	local char, root, hum = charParts(player)
	d.char, d.root, d.hum = char, root, hum
	local up = roomAbove(char, root)
	d.home = root.Position
	local att = Instance.new("Attachment")
	att.Name = "SingularityHover"
	att.Parent = root
	local ap = Instance.new("AlignPosition")
	ap.Name = "SingularityHover"
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = att
	ap.ApplyAtCenterOfMass = true
	ap.MaxForce = 60000
	ap.MaxVelocity = Config.HOVER_RISE_SPEED
	ap.Responsiveness = 30
	ap.Position = root.Position + Vector3.new(0, up, 0)
	ap.Parent = root
	d.att, d.align = att, ap
	CombatUtil.setMod(hum, "singularity_hover", { freeze = true, noJump = true }) -- cleared by clearHover (no duration)
	char:SetAttribute("SingularityCharge", serverNow()) -- clients: orbs + charge animation from this clock
	-- interrupt: any recorded hit on him (KnockTag never tags self-hits)
	table.insert(d.conns, char:GetAttributeChangedSignal("LastKnockTime"):Connect(function()
		if char:GetAttribute("LastKnockTime") then interrupt(player, "hit") end
	end))
	table.insert(d.conns, hum.Died:Connect(function() cancel(player, "died") end))
	table.insert(d.conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil then cancel(player, "removed") end end))
end

function cancel(player, _why)
	local d = data[player]
	if not d then return end
	local was = d.st:cancel()
	if was or d.align then clearHover(d) end
end

function interrupt(player, why)
	local d = data[player]
	if not d or d.st.phase ~= "charging" then return end
	local char, root = d.char, d.root
	if not d.st:interrupt(now()) then return end
	clearHover(d)
	if char and char.Parent then
		char:SetAttribute("SingularityInterrupt", serverNow())
		fxRemote:FireAllClients("interrupt", char, root and root.Position or nil, why)
	end
	sendCooldown(player, Config.INTERRUPT_COOLDOWN, "Interrupted!")
end

-- ===== the shot =====
local function knock(e, from, dirFallback, dist)
	local baseDist = dist -- Nov 10 2026 DAMAGE %: the % gained comes from the shot's own strength (before Tank / Berserker)
	dist = math.min(dist * CombatUtil.knockbackScale(e.model), Config.MAX_KNOCK)
	if dist <= 0 then return end
	local away = e.root.Position - from
	away = Vector3.new(away.X, 0, away.Z)
	if away.Magnitude < 0.2 then away = Vector3.new(dirFallback.X, 0, dirFallback.Z) end
	if away.Magnitude < 0.05 then away = Vector3.new(1, 0, 0) end
	away = away.Unit
	local speed, t, lift = Config.knockMotion(dist)
	-- Nov 10 2026 DAMAGE %: same flight time, speed + lift x(1 + %/100) (so the travel is dist x the multiplier); gains like a push of 3x the shot (tap 6 -> 7 %, full 30 -> 17 %)
	if CombatUtil.dmgHit then
		local okD, mD = pcall(CombatUtil.dmgHit, e.model, (tonumber(baseDist) or 0) * 3)
		if okD and type(mD) == "number" and mD == mD and mD > 0 then speed *= mD lift *= mD end
	end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SingularityKnock"
	bv.Velocity = away * speed + Vector3.new(0, lift, 0)
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Parent = e.root
	task.delay(t, function()
		if bv.Parent then
			bv.Velocity = Vector3.new(0, 0, 0)
			bv.MaxForce = Vector3.new(1e5, 0, 1e5) -- brake the sideways flight (the v93 clamp): no more than `dist` studs
		end
	end)
	Debris:AddItem(bv, t + 0.15)
end

local function impact(player, casterChar, pos, dir, p, direct)
	local hit, seen = {}, {}
	for _, e in ipairs(CombatUtil.inRadius(pos, casterChar, p.impact, CombatUtil.notProtected)) do
		table.insert(hit, e) seen[e.model] = true
	end
	if direct and not seen[direct.model] and CombatUtil.notProtected(direct) then table.insert(hit, direct) end
	-- v389b (the owner 9:19 AM): the burst + a white/purple hit-flash show first, the knockback launches KNOCK_DELAY later
	fxRemote:FireAllClients("impact", player, pos, p.impact, p.charge)
	for _, e in ipairs(hit) do
		KnockTag:tag(e.model, player)
		local hl = Instance.new("Highlight")
		hl.Name = "SingularityHitFlash"
		hl.FillColor = Color3.fromRGB(235, 215, 255)
		hl.OutlineColor = Color3.fromRGB(170, 85, 255)
		hl.FillTransparency = 0.15
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = e.model
		Debris:AddItem(hl, Config.HIT_FLASH)
		task.delay(Config.KNOCK_DELAY, function()
			if e.root and e.root.Parent then knock(e, pos, dir, p.knock) end
		end)
	end
	return #hit
end

local function launch(player, casterChar, origin, dir, p)
	shotSeq += 1
	local id = shotSeq
	fxRemote:FireAllClients("fire", player, id, origin, dir, p.speed, p.charge, p.life, p.hitbox, serverNow())
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { casterChar }
	local fx = workspace:FindFirstChild("AbilityFX") if fx then table.insert(ex, fx) end
	params.FilterDescendantsInstances = ex
	params.RespectCanCollide = true
	local pos, t = origin, 0
	local worldR = math.min(p.hitbox, 2.5) -- walls/pillars stop it a little before the full hitbox (no exploding on the floor you stand on)
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local W = rawget(_G, "SOPWorldClock") if W and W.stopped() then return end -- v395: Chronos froze time: the orb hangs where it is
		local step = p.speed * dt
		-- 1) a fighter inside the hitbox (players + bots, same list every ability uses)
		local best, bestD = nil, math.huge
		for _, e in ipairs(CombatUtil.getTargets(casterChar)) do
			-- distance from the target to this frame's segment
			local rel = e.root.Position - pos
			local along = math.clamp(rel:Dot(dir), 0, step)
			local dd = (rel - dir * along).Magnitude
			if dd <= p.hitbox + 1.5 and along < bestD then best, bestD = e, along end
		end
		if best then
			conn:Disconnect()
			impact(player, casterChar, pos + dir * bestD, dir, p, best)
			return
		end
		-- 2) the world
		local res = workspace:Spherecast(pos, worldR, dir * step, params)
		if res then
			conn:Disconnect()
			impact(player, casterChar, res.Position, dir, p, nil)
			return
		end
		pos += dir * step
		t += dt
		if t >= p.life then
			conn:Disconnect()
			fxRemote:FireAllClients("fizzle", player, id, pos)
		end
	end)
end

function fire(player, aimPoint)
	local d = data[player]
	if not d or d.st.phase ~= "charging" then return end
	local char, root = d.char, d.root
	if not (char and root and root.Parent) then cancel(player, "gone") return end
	local p = d.st:release(now())
	if not p then return end
	clearHover(d)
	-- v389b: drift back down (only the vertical speed is limited; he can steer, and a hit or landing ends it)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local datt = Instance.new("Attachment")
	datt.Name = "SingularityDrift"
	datt.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Name = "SingularityDrift"
	lv.Attachment0 = datt
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	lv.LineDirection = Vector3.new(0, 1, 0)
	lv.LineVelocity = -Config.DRIFT_SPEED
	lv.MaxForce = 40000
	lv.Parent = root
	local function endDrift() if lv.Parent then lv:Destroy() end if datt.Parent then datt:Destroy() end end
	Debris:AddItem(lv, (Config.HOVER_HEIGHT + 1) / Config.DRIFT_SPEED + 0.3)
	Debris:AddItem(datt, (Config.HOVER_HEIGHT + 1) / Config.DRIFT_SPEED + 0.3)
	local c1, c2
	c1 = char:GetAttributeChangedSignal("LastKnockTime"):Connect(function() endDrift() c1:Disconnect() if c2 then c2:Disconnect() end end)
	if hum then
		c2 = hum.StateChanged:Connect(function(_, new)
			if new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running then endDrift() c2:Disconnect() if c1 then c1:Disconnect() end end
		end)
	end
	local look = root.CFrame.LookVector
	local origin = root.Position + Vector3.new(look.X, 0, look.Z).Unit * 2.4 + Vector3.new(0, 0.4, 0)
	local dir = nil
	if finite(aimPoint) then
		local v = aimPoint - origin
		if v.Magnitude > 0.5 and v.Magnitude < 2000 then dir = v.Unit end
	end
	if not dir then dir = look end
	char:SetAttribute("SingularityFireCharge", p.charge) -- v389b: the Animate picks the full-charge recoil pose from this
	char:SetAttribute("SingularityFire", serverNow()) -- clients: release animation
	sendCooldown(player, Config.COOLDOWN)
	launch(player, char, origin, dir, p)
end

-- ===== per-frame checks while charging =====
RunService.Heartbeat:Connect(function()
	local t = now()
	for player, d in pairs(data) do
		if d.st.phase == "charging" then
			if not eligible(player) or not (d.root and d.root.Parent) then
				cancel(player, "ineligible")
			else
				local home = d.home
				local p = d.root.Position
				if home and Vector3.new(p.X - home.X, 0, p.Z - home.Z).Magnitude > Config.SHOVE_DRIFT then
					interrupt(player, "shoved")
				elseif d.st:tick(t) == "autofire" then
					fire(player, d.aim)
				end
			end
		end
	end
end)

remote.OnServerEvent:Connect(function(player, action, aimPoint)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "InfinitySingularity", 30, 1) then return end
	local d = get(player)
	if action == "begin" then
		if not eligible(player) then return end
		local ok = d.st:begin(now())
		if not ok then return end
		startHover(player, d)
	elseif action == "aim" then
		if d.st.phase == "charging" and finite(aimPoint) then d.aim = aimPoint end
	elseif action == "release" then
		if d.st.phase == "charging" then
			if not eligible(player) then cancel(player, "ineligible") return end -- (assistant, Oct 31 sweep) frozen / out of the round this same frame: dropped, like the Heartbeat check
			fire(player, finite(aimPoint) and aimPoint or d.aim)
		end
	end
end)

-- ===== resets =====
local function hookPlayer(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then
			cancel(player, "round over")
			local d = data[player]
			if d then
				local had = d.st.readyAt > now()
				d.st:reset()
				if had and KitManager:getKitName(player) == KIT then sendCooldown(player, 0.05) end -- (assistant, Oct 31 sweep) clear the blessing button countdown for the next round (as Chronos / Hot Potato / Berserker do)
			end
		end
	end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
		if player:GetAttribute("RoundFrozen") then cancel(player, "frozen") end
	end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() cancel(player, "morph") end)
	player.CharacterRemoving:Connect(function() cancel(player, "respawn") end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, pl in ipairs(Players:GetPlayers()) do hookPlayer(pl) end
Players.PlayerRemoving:Connect(function(player)
	cancel(player, "left")
	data[player] = nil
end)
