-- TemporalStasisServer (Tab, SOP Test v391 candidate, Oct 22 2026): CHRONOS's Q blessing "TEMPORAL STASIS" v2, server side.
-- The owner's spec (Oct 21, 11:15 PM) replaces the v390 dial. Server-authoritative: the client only says "begin"; this script runs the
-- windup clock, who is frozen, the freeze itself, its end and the cooldown. Numbers + state machine: ReplicatedStorage.TemporalStasisConfig.
--   * Windup 0.6 s: he can't walk or jump (CombatUtil "chronos_cast"); his own client lifts him 6 studs (AlignPosition) and the
--     Animate plays the finger-snap. Clients get "cast" (muffled ticking, sparks).
--   * The snap: GLOBAL. Every other fighter in the round (players AND bots, Tank included, shields don't block a time stop) is frozen
--     for 4.5 s: HumanoidRootPart anchored and held exactly where it was (re-asserted every frame, so another item's freeze ending
--     can't unanchor them early), WalkSpeed 0 + no jump (CombatUtil "chronos_stasis"), items refused (ItemHandler reads
--     SOPTimeStopUntil, the Clock Bomb's flag), blessings refused (KitAbilityHandler reads ChronosStasis), bots' animations paused
--     here with AnimationTrack:AdjustSpeed(0) (each player's own client pauses theirs - the client owns its Animator).
--   * Rising water: RoundSystem (locked) moves the water by its own clock and has no pause hook, so the water itself keeps rising.
--     What this script guarantees instead: a frozen body is never left under the kill line - if the water reaches it, the
--     anchored body rides on top of it (WATER_CLEARANCE studs above), so nobody drowns while they can't move.
--   * Projectiles: every item projectile in flight that isn't his stops in the air (ItemHandler's own flight table, read through
--     _G.SOPItemHandler: its flight clock is held) and flies on from the same spot when time resumes. His keep flying.
--   * His hits on frozen people are stored, not lost: knockbacks that try to land on a frozen body are caught and land all at
--     once when time resumes (capped), with the kill credit his.
--   * Chronos keeps full movement, items and attacks during the 4.5 s.
--   * At 4.5 s: roots unanchored, the velocity they had is given back (+ stored hits), animations resume, clients get "thaw"
--     (saturation back, glass shatter). Cooldown 25 s from the snap.
--   * Always unfreezes: Chronos dying, leaving, morphing, being reset or the round ending mid-freeze releases everyone at once;
--     a frozen body that dies or leaves is let go; a watchdog ends any stasis that outlives its clock.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Config = require(RS:WaitForChild("TemporalStasisConfig", 10))
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local KIT = Config.KIT
local abilityRemote = RS:WaitForChild("UseKitAbility", 30) -- made by KitAbilityHandler; we only send it cooldown messages
local remote = RS:FindFirstChild("TemporalStasis")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "TemporalStasis"
	remote.Parent = RS
end
local fxRemote = RS:FindFirstChild("TemporalStasisFX")
if not fxRemote then
	fxRemote = Instance.new("RemoteEvent")
	fxRemote.Name = "TemporalStasisFX"
	fxRemote.Parent = RS
end

local data = {} -- [Player] = { st, char, root, hum, conns }
local session = nil -- the running stasis (one at a time): { caster, char, endT, frozen = { [Model] = f }, proj = { [flight] = heldT }, conns }
local function now() return os.clock() end
local function serverNow() return Workspace:GetServerTimeNow() end
local function get(player)
	local d = data[player]
	if not d then d = { st = Config.newState(), conns = {} } data[player] = d end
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
	if (char:GetAttribute("SOPTimeStopUntil") or 0) > now() then return false end -- frozen in time himself (a Clock Bomb / another Chronos)
	if type(char:GetAttribute("ChronosStasis")) == "number" then return false end
	return true
end
-- msg: a string = a fail toast on the Q square; true = silent (no toast, and SOPKitSoundFeel skips its cast sound)
local function sendCooldown(player, seconds, msg)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, msg) end) end
end
local function itemHandler()
	local ih = rawget(_G, "SOPItemHandler")
	if type(ih) == "table" then return ih end
	return nil
end
-- the rising water's kill line (RoundSystem keeps Arena.WaterController.KillPlane at its drown line while it rises)
local kpMin = math.huge
local function killPlaneY()
	local arena = Workspace:FindFirstChild("Arena")
	local wc = arena and arena:FindFirstChild("WaterController")
	local kp = wc and wc:FindFirstChild("KillPlane")
	if kp and kp:IsA("BasePart") then return kp.Position.Y end
	return nil
end
do local y = killPlaneY() if y then kpMin = y end end

-- ===== freeze / release one body =====
local function shaded(model) return (model:GetAttribute("SOPShadeUntil") or 0) > now() end
local function release(model, f, quiet, caster)
	if not f or f.done then return end
	f.done = true
	if session and session.frozen[model] == f then session.frozen[model] = nil end
	for _, c in ipairs(f.conns) do pcall(function() c:Disconnect() end) end
	f.conns = {}
	pcall(function()
		if f.hum and f.hum.Parent then CombatUtil.clearMod(f.hum, "chronos_stasis") end
		if model.Parent then
			if (model:GetAttribute("SOPTimeStopUntil") or 0) <= f.untilT + 0.05 then model:SetAttribute("SOPTimeStopUntil", nil) end
			model:SetAttribute("ChronosStasis", nil)
		end
	end)
	for tr, sp in pairs(f.tracks) do pcall(function() if tr.IsPlaying then tr:AdjustSpeed(sp) end end) end
	f.tracks = {}
	pcall(function()
		local root, hum = f.root, f.hum
		if not (root and root.Parent) then return end
		-- someone else's freeze still running (a Clock Bomb, a Freeze Ray) keeps the root anchored; theirs lets it go
		local ih = itemHandler()
		local held = (model:GetAttribute("SOPTimeStopUntil") or 0) > now()
			or (ih and type(ih.stopped) == "table" and ih.stopped[model] ~= nil)
			or (hum and CombatUtil.hasMod(hum, "freeze"))
		if not held then
			root.Anchored = false
			root.AssemblyLinearVelocity = f.v -- time resumes: they carry on exactly as they were moving
			local x, y, z, m = Config.thawHit(f.hits)
			if m > 1 and not quiet then -- his hits land now
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPStasisThawHit"
				bv.Velocity = Vector3.new(x, y, z)
				bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				bv.P = 3000
				bv.Parent = root
				Debris:AddItem(bv, 0.35)
				if KnockTag and caster then pcall(function() KnockTag:tag(model, caster) end) end
			end
		end
	end)
end

local function freezeOne(s, e)
	local model, root, hum = e.model, e.root, e.hum
	if model == s.char or s.frozen[model] then return false end
	local v = Vector3.zero
	pcall(function() v = root.AssemblyLinearVelocity end)
	local f = { model = model, root = root, hum = hum, isBot = e.isBot, cf = root.CFrame, v = v, untilT = s.endT, hits = {}, tracks = {}, conns = {} }
	s.frozen[model] = f
	root.Anchored = true
	if not shaded(model) then CombatUtil.setMod(hum, "chronos_stasis", { freeze = true, noJump = true }) end -- cleared on release
	model:SetAttribute("SOPTimeStopUntil", math.max(model:GetAttribute("SOPTimeStopUntil") or 0, s.endT))
	model:SetAttribute("ChronosStasis", s.endServer) -- clients: paused animations; KitAbilityHandler: no blessing
	-- a knockback that tries to land on a frozen body is stored and lands when time resumes
	table.insert(f.conns, root.ChildAdded:Connect(function(c)
		if f.done then return end
		if c:IsA("BodyVelocity") or c:IsA("LinearVelocity") then
			task.defer(function()
				if f.done or not c.Parent then return end
				local vel = nil
				pcall(function() vel = c:IsA("BodyVelocity") and c.Velocity or c.VectorVelocity end)
				if typeof(vel) == "Vector3" then table.insert(f.hits, vel) end
				pcall(function() c:Destroy() end)
			end)
		end
	end))
	table.insert(f.conns, hum.Died:Connect(function() release(model, f, true) end))
	table.insert(f.conns, model.AncestryChanged:Connect(function(_, parent) if parent == nil then release(model, f, true) end end))
	return true
end

-- ===== the stasis =====
local function endSession(why)
	local s = session
	if not s then return end
	session = nil
	local list = {}
	for model, f in pairs(s.frozen) do
		table.insert(list, model)
		release(model, f, why ~= "time", s.caster)
	end
	for _, c in ipairs(s.conns) do pcall(function() c:Disconnect() end) end
	s.proj = nil -- held projectiles fly on from where they stopped (their clock was held, not reset)
	if s.char and s.char.Parent then pcall(function() s.char:SetAttribute("StasisActive", nil) end) end
	pcall(function() fxRemote:FireAllClients("thaw", s.char, list, why) end)
	if s.caster then local d = data[s.caster] if d and d.st.phase == "stasis" then d.st:cancel() end end
end

local function startSession(player, char, root)
	if session then endSession("replaced") end
	local s = { caster = player, char = char, endT = now() + Config.DURATION, endServer = serverNow() + Config.DURATION,
		frozen = {}, proj = setmetatable({}, { __mode = "k" }), conns = {} }
	session = s
	local caught = {}
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local ok, did = pcall(freezeOne, s, e)
		if ok and did then table.insert(caught, e.model) elseif not ok then warn("[TemporalStasis] freeze failed: " .. tostring(did)) end
	end
	-- Chronos dies / is removed mid-freeze: everyone is released at once
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then table.insert(s.conns, hum.Died:Connect(function() if session == s then endSession("died") end end)) end
	table.insert(s.conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil and session == s then endSession("removed") end end))
	char:SetAttribute("StasisFire", serverNow()) -- Animate: the snap's follow-through
	char:SetAttribute("StasisActive", s.endServer) -- clients: he keeps his colour + glow while the world is grey
	fxRemote:FireAllClients("stasis", char, root.Position, serverNow(), Config.DURATION, caught)
	sendCooldown(player, Config.COOLDOWN)
	return s
end

-- ===== the windup =====
local function clearCast(d)
	for _, c in ipairs(d.conns) do pcall(function() c:Disconnect() end) end
	d.conns = {}
	if d.hum and d.hum.Parent then pcall(CombatUtil.clearMod, d.hum, "chronos_cast") end
	if d.char and d.char.Parent then pcall(function() d.char:SetAttribute("StasisCast", nil) end) end
	d.char, d.root, d.hum = nil, nil, nil
end

local cancel -- forward
local function startCast(player, d)
	local char, root, hum = charParts(player)
	d.char, d.root, d.hum = char, root, hum
	CombatUtil.setMod(hum, "chronos_cast", { freeze = true, noJump = true }) -- cleared on the snap (no duration)
	char:SetAttribute("StasisCast", serverNow()) -- Animate: the snap animation from this clock; his client: the levitation
	table.insert(d.conns, hum.Died:Connect(function() cancel(player, "died") end))
	table.insert(d.conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil then cancel(player, "removed") end end))
	fxRemote:FireAllClients("cast", char, serverNow(), Config.CAST_TIME)
	sendCooldown(player, Config.CAST_TIME, true)
end

-- death / leaving / morph / round end: a windup is dropped (no cooldown), a running stasis ends at once
function cancel(player, why)
	local d = data[player]
	if not d then return end
	local char = d.char
	local was = d.st:cancel()
	clearCast(d)
	if was == "cast" and char then
		pcall(function() fxRemote:FireAllClients("cancel", char) end)
		sendCooldown(player, 0.2, true)
	end
	if session and session.caster == player then endSession(why or "cancel") end
end

local function fire(player)
	local d = data[player]
	local char, root = d.char, d.root
	clearCast(d)
	if not (char and char.Parent and root and root.Parent) then d.st:cancel() return end
	startSession(player, char, root)
end

-- ===== per frame =====
local function holdFrozen(s, t)
	local kpY = killPlaneY()
	local rising = false
	if kpY then
		if kpY < kpMin then kpMin = kpY end
		rising = kpY > kpMin + 0.5 -- the sudden-death water is up (RoundSystem moved its kill line)
	end
	for model, f in pairs(s.frozen) do
		local root = f.root
		if not (root and root.Parent and model.Parent) or not (f.hum and f.hum.Parent and f.hum.Health > 0) then
			release(model, f, true)
		else
			if rising then
				local y = Config.safeY(f.cf.Y, kpY)
				if y > f.cf.Y then f.cf = f.cf + Vector3.new(0, y - f.cf.Y, 0) end
			end
			if not root.Anchored then root.Anchored = true end
			local cur = root.CFrame
			if (cur.Position - f.cf.Position).Magnitude > 0.01 or cur.LookVector:Dot(f.cf.LookVector) < 0.9999 then root.CFrame = f.cf end
			if f.isBot then -- the server owns a bot's Animator: pause its tracks here (players' own clients pause theirs)
				local an = f.hum:FindFirstChildOfClass("Animator")
				if an then
					for _, tr in ipairs(an:GetPlayingAnimationTracks()) do
						if tr.Speed ~= 0 then
							if f.tracks[tr] == nil then f.tracks[tr] = tr.Speed end
							tr:AdjustSpeed(0)
						end
					end
				end
			end
		end
	end
	-- projectiles in flight that aren't his: hold their flight clock
	local ih = itemHandler()
	local act = ih and (ih._active or ih.active)
	if type(act) == "table" and s.proj then
		for _, pr in pairs(act) do
			if type(pr) == "table" and type(pr.t0) == "number" and pr.shooter ~= s.char then
				local held = s.proj[pr]
				if held == nil then held = t - pr.t0 s.proj[pr] = held end
				pr.t0 = t - held
			end
		end
	end
end

RunService.Heartbeat:Connect(function()
	local t = now()
	for player, d in pairs(data) do
		local ok, err = pcall(function()
			if d.st.phase == "casting" then
				if not eligible(player) or not (d.root and d.root.Parent) then
					cancel(player, "ineligible")
				elseif d.st:tick(t) == "fire" then
					fire(player)
				end
			elseif d.st.phase == "stasis" then
				local char, _, hum = charParts(player)
				if session and session.caster == player and not (player:GetAttribute("InRound") and char == session.char and hum and hum.Health > 0) then
					cancel(player, "gone") -- he died, respawned or left the round: release everyone now
				elseif d.st:tick(t) == "release" and session and session.caster == player then endSession("time") end
			end
		end)
		if not ok then warn("[TemporalStasis] " .. tostring(err)) pcall(cancel, player, "error") end
	end
	local s = session
	if s then
		if t >= s.endT + 0.25 then -- watchdog: never outlives its clock
			endSession("time")
		else
			local ok, err = pcall(holdFrozen, s, t)
			if not ok then warn("[TemporalStasis] hold: " .. tostring(err)) endSession("error") end
		end
	end
end)

remote.OnServerEvent:Connect(function(player, action)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "TemporalStasis", 10, 1) then return end
	if action ~= "begin" then return end
	local d = get(player)
	if not eligible(player) then return end
	local ok, why = d.st:begin(now())
	if not ok then
		if why == "cooldown" then sendCooldown(player, d.st:remaining(now()), true) end
		return
	end
	startCast(player, d)
end)

-- ===== resets =====
local function hookPlayer(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then
			cancel(player, "round over")
			local d = data[player] if d then d.st:reset() end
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
