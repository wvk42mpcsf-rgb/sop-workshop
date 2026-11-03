-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: ServerScriptService.TemporalStasisServer (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- v407 (Tab, Oct 22; the owner's 3:32 PM "a helper" directive): the relic stays on his spine until his hand reaches it (Config.UNHOLSTER_AT
-- 0.25 s) and leaves with the hand; the 25 s cooldown starts when the stasis ends (7.75 s) - the Q square / BLESSING button shows
-- ACTIVE through the windup + the 7 s freeze, then counts 25 -> 0 (a 32 s cycle between casts).
-- TemporalStasisServer (Tab, SOP Test v391 candidate, Oct 22 2026): CHRONOS's Q blessing "TEMPORAL STASIS" v2, server side.
-- v405 (Tab, Oct 22, hourglass polish): the windup is 0.75 s (Config.CAST_TIME) and the cooldown message is silent (no alarm beeps).
-- v400 SKY HOURGLASS (Tab, Oct 22; the owner 11:05 AM + his "a helper" directive): the windup is now 0.8 s (Config.CAST_TIME): his hourglass
-- relic leaves his spine (hidden here, replicated; every client flies its own giant copy from the server clock), launches 28 studs up
-- while growing to 14 studs (0.0-0.6 s), flips 180 degrees (0.6-0.8 s), and time freezes the moment the flip lands. The relic is back on
-- his spine the instant the freeze ends - and also on a dropped windup, death, leaving, a morph or the round ending (a sweep below
-- makes sure nothing leaves it hidden). Shields never blocked the freeze (getTargets is unfiltered); now a frozen fighter's active
-- shield also doesn't decay while time is stopped (a raised Shield's meter is paused, a timed shield's clock is held).
-- the owner's spec (Oct 21, 11:15 PM) replaces the v390 dial. Server-authoritative: the client only says "begin"; this script runs the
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
-- v395 (Tab, Oct 22 2026; the owner 8:31 AM: "Pause water too yes ALSO whenever the freeze occurs only Chronos can move"):
--   * WATER PAUSED: Workspace.SOPTimeStoppedUntil (server time) is set for the freeze; RoundSystem's round clock (timer, water
--     rise, draw countdown) stands still while it is in the future and carries on from the same spot after (self-expiring).
--   * ONLY CHRONOS MOVES: SOPWorldClock.stop() holds every world timer that uses it (item fuses / effect lifetimes / step loops
--     in ItemHandler, ItemsV2, Lab items, Meter items, AbilityFX, Infinity, KitAbilityHandler); every loose physics part in the
--     arena (props, thrown items, debris, skeletons) is anchored where it is and gets its velocity back at the thaw; scripted
--     effect parts outside the arena are held at their spot. Whatever Chronos starts during his freeze runs normally.
--   * KILL CREDIT: while time is stopped nobody frozen can be recorded as anyone's last hitter (KnockTag:tag from a frozen
--     player / bot / their items is dropped), so a frozen bot never gets "knocked off by" credit. His stored hits still land
--     at the thaw with the credit his. Hits from before the freeze keep the owner's last-hitter rule (Oct 13) as they were.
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
local WorldClock = nil -- v395
pcall(function() WorldClock = require(SSS:WaitForChild("SOPWorldClock", 5)) end)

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

-- v400: the hourglass relic off / back on his spine (Transparency, replicated; the weld never moves, so it can't be lost)
local relicHidden = setmetatable({}, { __mode = "k" }) -- [character] = { [part] = its own Transparency }
local function relicParts(char)
	local t = {}
	for _, n in ipairs(Config.RELIC or {}) do
		local p = char and char:FindFirstChild(n, true)
		if p and p:IsA("BasePart") then table.insert(t, p) end
	end
	return t
end
local function holster(char, away)
	if typeof(char) ~= "Instance" then return end
	if away then
		if relicHidden[char] then return end
		local saved = {}
		for _, p in ipairs(relicParts(char)) do saved[p] = p.Transparency p.Transparency = 1 end
		relicHidden[char] = saved
		pcall(function() char:SetAttribute("SkyHourglass", serverNow()) end)
	else
		local saved = relicHidden[char]
		relicHidden[char] = nil
		if saved then for p, tr in pairs(saved) do pcall(function() if p.Parent then p.Transparency = tr end end) end end
		pcall(function() if char.Parent then char:SetAttribute("SkyHourglass", nil) end end)
	end
end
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
-- v407: label = a word the Q square / BLESSING button shows instead of the countdown (full overlay), e.g. "ACTIVE" while the cast runs
local function sendCooldown(player, seconds, msg, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, msg, label) end) end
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

-- ===== v395: only Chronos moves (the world around the fighters) =====
local SKIP_TOP = { Camera = true, Terrain = true, LobbyHub = true, LeaderboardHub = true, SOPAmbience = true }
local function topOf(inst) -- the child of Workspace this part lives under
	local t = inst
	while t.Parent and t.Parent ~= Workspace do t = t.Parent end
	return t
end
local function inTool(inst)
	local a = inst.Parent
	while a and a ~= Workspace do if a:IsA("Tool") then return true end a = a.Parent end
	return false
end
local function playerBody(inst) -- inside a player's character (any player: the frozen ones are held above, lobby ones are free)
	local m = inst:FindFirstAncestorWhichIsA("Model")
	while m do
		if Players:GetPlayerFromCharacter(m) then return true end
		m = m.Parent and m.Parent:FindFirstAncestorWhichIsA("Model")
	end
	return false
end
local function frozenBody(s, inst)
	for model in pairs(s.frozen) do if inst:IsDescendantOf(model) then return true end end
	return false
end
local function holdWorld(s)
	s.world = {} -- [BasePart] = { cf, anchored = we anchored it, v, w }
	s.worldN, s.worldA = 0, 0
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") and not d:IsA("Terrain") and not SKIP_TOP[topOf(d).Name] and not d:IsDescendantOf(s.char)
			and not inTool(d) and not playerBody(d) and not frozenBody(s, d) then
			local inArena = d:IsDescendantOf(Workspace:FindFirstChild("Arena") or Workspace.Terrain)
			if not d.Anchored then
				local v, w = Vector3.zero, Vector3.zero
				pcall(function() v, w = d.AssemblyLinearVelocity, d.AssemblyAngularVelocity end)
				s.world[d] = { cf = d.CFrame, anchored = true, v = v, w = w }
				s.worldN += 1 s.worldA += 1
			elseif not inArena then -- the arena itself (pillars, the water) is left to its own scripts; effect parts are held
				s.world[d] = { cf = d.CFrame, anchored = false }
				s.worldN += 1
			end
		end
	end
	for d, h in pairs(s.world) do
		if h.anchored then pcall(function() d.Anchored = true end) end
		-- a script moving it by CFrame is put straight back (same frame)
		h.conn = d:GetPropertyChangedSignal("CFrame"):Connect(function()
			if session == s and d.Parent and (d.CFrame.Position - h.cf.Position).Magnitude > 0.01 then d.CFrame = h.cf end
		end)
	end
end
local function stepWorld(s)
	if not s.world then return end
	for d, h in pairs(s.world) do
		if not d.Parent then
			if h.conn then h.conn:Disconnect() end
			s.world[d] = nil
		else
			if h.anchored and not d.Anchored then d.Anchored = true end
			if (d.CFrame.Position - h.cf.Position).Magnitude > 0.01 then d.CFrame = h.cf end
		end
	end
end
local function releaseWorld(s)
	local w = s.world
	s.world = nil
	if not w then return end
	for d, h in pairs(w) do
		pcall(function()
			if h.conn then h.conn:Disconnect() end
			if d.Parent and h.anchored and d.Anchored then
				d.Anchored = false
				d.AssemblyLinearVelocity = h.v -- carries on exactly as it was moving
				d.AssemblyAngularVelocity = h.w
			end
		end)
	end
end
-- nobody frozen can be anyone's last hitter while time is stopped
local function frozenKnocker(s, knocker)
	if typeof(knocker) ~= "Instance" then return false end
	local m = knocker:IsA("Player") and knocker.Character or knocker
	if not m then return false end
	if s.frozen[m] then return true end
	return m:IsA("Model") and type(m:GetAttribute("ChronosStasis")) == "number"
end
if KnockTag and type(KnockTag.tag) == "function" and not KnockTag.v395Guard then
	local tag0 = KnockTag.tag
	KnockTag.v395Guard = true
	KnockTag.tag = function(self, targetModel, knocker, ...)
		local s = session
		if s and frozenKnocker(s, knocker) then return end
		return tag0(self, targetModel, knocker, ...)
	end
end

-- v400 (a helper directive 5): a frozen fighter's active shield doesn't decay while time is stopped
local shieldEnds = setmetatable({}, { __mode = "k" }) -- [ForceField] = os.clock() its timed shield runs out
if type(CombatUtil.addShield) == "function" and not CombatUtil.v400Hold then
	local add0 = CombatUtil.addShield
	CombatUtil.v400Hold = true
	CombatUtil.addShield = function(model, duration, ...)
		local ff = add0(model, duration, ...)
		if typeof(ff) == "Instance" then shieldEnds[ff] = now() + (tonumber(duration) or 0) end
		return ff
	end
end
local function holdShields(s)
	s.shields = {}
	local api = rawget(_G, "SOPMeterItem")
	for model in pairs(s.frozen) do
		if api and type(api.setPaused) == "function" and model:GetAttribute("SOPShieldUp") == true then
			for _, tool in ipairs(model:GetChildren()) do
				if tool:IsA("Tool") and tool:GetAttribute("ItemId") == "Shield" then
					pcall(api.setPaused, tool, true) -- a raised Shield: its meter holds where it is
					table.insert(s.shields, { tool = tool })
				end
			end
		end
		local ff = model:FindFirstChild(CombatUtil.SHIELD_NAME)
		local tok = CombatUtil._shieldTok
		if ff and type(tok) == "table" and tok[ff] and ff:GetAttribute("SOPShieldTimed") and shieldEnds[ff] then
			local left = shieldEnds[ff] - now()
			if left > 0.05 then
				tok[ff] = {} -- its pending run-out does nothing now; re-armed with the same seconds left when time resumes
				table.insert(s.shields, { ff = ff, model = model, left = left })
			end
		end
	end
end
local function releaseShields(s)
	local api = rawget(_G, "SOPMeterItem")
	for _, h in ipairs(s.shields or {}) do
		pcall(function()
			if h.tool then
				if api and h.tool.Parent then api.setPaused(h.tool, false) end
			elseif h.ff and h.ff.Parent and h.model.Parent then
				CombatUtil.addShield(h.model, h.left)
			end
		end)
	end
	s.shields = nil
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
	pcall(releaseWorld, s) -- v395: loose parts carry on, held effect parts are let go
	pcall(releaseShields, s) -- v400: shields run on from where they were
	pcall(holster, s.char, false) -- v400: the relic is back on his spine (the giant one shatters on every screen)
	pcall(function() if WorldClock then WorldClock.resume() end end) -- v395: world timers run again (from where they were)
	pcall(function() -- v395: the round clock / water carry on
		if Workspace:GetAttribute("SOPTimeStoppedUntil") == s.endServer then Workspace:SetAttribute("SOPTimeStoppedUntil", nil) end
	end)
	s.proj = nil -- held projectiles fly on from where they stopped (their clock was held, not reset)
	if s.char and s.char.Parent then pcall(function() s.char:SetAttribute("StasisActive", nil) end) end
	pcall(function() fxRemote:FireAllClients("thaw", s.char, list, why) end)
	if s.caster then
		local d = data[s.caster]
		if d and d.st.phase == "stasis" then d.st:cancel(now()) end
		-- v407: the 25 s cooldown starts now, when the stasis ends (the glass shatters, the relic is back on his spine)
		if d and d.st.phase ~= "casting" then sendCooldown(s.caster, math.max(0.05, d.st:remaining(now())), true) end
	end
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
	-- v395: the water and round clock stop, world timers stop, the world around them holds still
	pcall(function() Workspace:SetAttribute("SOPTimeStoppedUntil", s.endServer) end)
	pcall(function() if WorldClock then WorldClock.stop(Config.DURATION) end end)
	do local okW, errW = pcall(holdWorld, s) if not okW then warn("[TemporalStasis] world hold: " .. tostring(errW)) end end
	do local okS, errS = pcall(holdShields, s) if not okS then warn("[TemporalStasis] shield hold: " .. tostring(errS)) end end -- v400
	-- Chronos dies / is removed mid-freeze: everyone is released at once
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then table.insert(s.conns, hum.Died:Connect(function() if session == s then endSession("died") end end)) end
	table.insert(s.conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil and session == s then endSession("removed") end end))
	char:SetAttribute("StasisFire", serverNow()) -- Animate: the snap's follow-through
	char:SetAttribute("StasisActive", s.endServer) -- clients: he keeps his colour + glow while the world is grey
	fxRemote:FireAllClients("stasis", char, root.Position, serverNow(), Config.DURATION, caught)
	-- v405: silent (true): SOPKitSoundFeel's Chronos cue set (a low Beep every 0.5 s for 4 s + Warps) was the "siren/alarm" on the
	-- caster's screen; the sky hourglass now carries every sound of the cast.
	-- v407: the button shows ACTIVE for the 7 s freeze; the 25 s cooldown is sent when the stasis ends (endSession)
	sendCooldown(player, Config.DURATION, true, "ACTIVE")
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
	-- v407: the relic stays on his spine until his hand reaches it (0.25 s), then leaves with the hand (every client launches its giant
	-- copy from the hand at the same moment); a windup dropped before then never hid it
	local castAt = d.st.castStart
	task.delay(Config.UNHOLSTER_AT or 0, function()
		if d.char == char and d.st.phase == "casting" and d.st.castStart == castAt and char.Parent then pcall(holster, char, true) end
	end)
	table.insert(d.conns, hum.Died:Connect(function() cancel(player, "died") end))
	table.insert(d.conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil then cancel(player, "removed") end end))
	fxRemote:FireAllClients("cast", char, serverNow(), Config.CAST_TIME)
	sendCooldown(player, Config.CAST_TIME + Config.DURATION, true, "ACTIVE") -- v407: ACTIVE through the windup + the freeze
end

-- death / leaving / morph / round end: a windup is dropped (no cooldown), a running stasis ends at once
function cancel(player, why)
	local d = data[player]
	if not d then return end
	local char = d.char
	local was = d.st:cancel(now()) -- v407: a stasis cut short starts its 25 s cooldown now
	clearCast(d)
	if was == "cast" and char then
		pcall(holster, char, false) -- v400: a dropped windup puts the relic straight back
		pcall(function() fxRemote:FireAllClients("cancel", char) end)
		sendCooldown(player, 0.2, true)
	end
	if session and session.caster == player then endSession(why or "cancel") end
end

local function fire(player)
	local d = data[player]
	local char, root = d.char, d.root
	clearCast(d)
	if not (char and char.Parent and root and root.Parent) then
		d.st:cancel() pcall(holster, char, false)
		pcall(sendCooldown, player, 0.2, true) -- v575 (Instinct): body gone at the snap -> clear the ACTIVE bar instead of leaving it stuck
		return
	end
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
	-- v400: nothing may leave the relic off his spine: a hidden relic with no windup and no running freeze of his goes back now
	for char in pairs(relicHidden) do
		local busy = session ~= nil and session.char == char
		if not busy then for _, d in pairs(data) do if d.char == char and d.st.phase == "casting" then busy = true break end end end
		if not busy then pcall(holster, char, false) end
	end
	local s = session
	if s then
		if t >= s.endT + 0.25 then -- watchdog: never outlives its clock
			endSession("time")
		else
			local ok, err = pcall(holdFrozen, s, t)
			if not ok then warn("[TemporalStasis] hold: " .. tostring(err)) endSession("error")
			else pcall(stepWorld, s) end -- v395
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
			local d = data[player]
			if d then
				local had = d.st.readyAt > 0
				d.st:reset()
				if had and KitManager:getKitName(player) == KIT then sendCooldown(player, 0.05, true) end -- v407: ready for the next round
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
