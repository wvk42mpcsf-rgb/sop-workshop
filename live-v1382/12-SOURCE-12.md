# v1382 source pack 12

Dated Nov 26, 2026 reference, exported Nov 26. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0177-part-1

Path: `ServerScriptService/ItemHandler.server.lua`

Class: Script. Source line 1; part 1 of 5. Full script SHA-256: `0b3a9fbb01fca1e8adf8f6ccece66c40edca3ccb1d0e8a16026695be3bf86fe6`.

````lua
-- ItemHandler (Tab, v96 ITEM OVERHAUL, Oct 12 2026). the owner 8:18 PM Oct 11: delete the old items, keep Shield + Swapper,
-- Speed Boost -> Energy Drink, new cliche balanced items, a BedWars-style aiming system and real melee.
-- Server side of every round item. Items are defined in ReplicatedStorage.ItemSystem.ItemDefs; this script validates and
-- performs them for players (ItemRemotes.ItemAction) and bots (SSS.BotUseItem, same code path, same checks).
--  * charge/throw items fire a server-simulated projectile on the shared Ballistics path; hits are decided HERE
--    (spherecast along the path) and clients only draw it (ItemRemotes.ItemFX).
--  * melee swings are checked here: range + a front arc from the attacker's root, max targets, cooldown.
--  * every push goes through push(): KnockTag credit (LastKnocker), Shield/Fortify/Sloth immunity, Tank 35% less.
-- Old v95 ItemHandler = TEST-v95backup.rbxl (rollback).
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- v395: Chronos's freeze holds this script's timers (SOPWorldClock)
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
Debris = (rawget(_G, "SOPWorldClock") and _G.SOPWorldClock.debris(Debris)) or Debris -- v395
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local SSS = game:GetService("ServerScriptService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KnockTag = require(SSS:WaitForChild("KnockTag", 5))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 5))
do -- v200 self-affect: an item that catches its own owner never tags them with their own knock (no self kill credit)
	local KT = KnockTag
	KnockTag = setmetatable({ tag = function(self, model, knocker)
		if CombatUtil.isSelfKnock(model, knocker) then return end
		return KT.tag(KT, model, knocker)
	end }, { __index = KT })
end
local ItemSystem = RS:WaitForChild("ItemSystem", 10)
local Defs = require(ItemSystem:WaitForChild("ItemDefs"))
local Ballistics = require(ItemSystem:WaitForChild("Ballistics"))
local KnockFeel=require(ItemSystem:WaitForChild("KnockFeelCore"))
local function knockFeelOn()
 local v=RS:FindFirstChild("KnockFeelNov12")
 return v and v:IsA("BoolValue") and v.Value==true
end

local function remote(parent, name, class)
	local r = parent:FindFirstChild(name)
	if not r then r = Instance.new(class or "RemoteEvent") r.Name = name r.Parent = parent end
	return r
end
local remotes = RS:FindFirstChild("ItemRemotes")
if not remotes then remotes = Instance.new("Folder") remotes.Name = "ItemRemotes" remotes.Parent = RS end
local actionEvent = remote(remotes, "ItemAction")
local fxEvent = remote(remotes, "ItemFX")
local labFxEvent = RS:WaitForChild("LabItemsFX", 5) -- v730: trap-break notice lives on the Lab FX bus (CombatItemsClient listens there, not on ItemFX)
do -- [lane C] meter item: every "block" effect the server shows is a blocked hit, so a raised Shield pays meter for it
	local realFx = fxEvent
	fxEvent = {
		FireAllClients = function(_, kind, a, b, ...)
			if kind == "block" and CombatUtil.onShieldBlock and typeof(b) == "Instance" then pcall(CombatUtil.onShieldBlock, b, nil, nil) end
			return realFx:FireAllClients(kind, a, b, ...)
		end,
		FireClient = function(_, ...) return realFx:FireClient(...) end,
	}
end
local cooldownEvent = remote(RS, "ItemCooldown")
local usedEvent = remote(RS, "ItemUsed")

local ItemHandler = {}
-- Launch-steering adapter (installed v1341). Embed after ItemHandler's table is created.
ItemHandler._launchSteer = (function()
	local Core = (function()
-- Launch-steering core (installed v1341). No force or damage is accepted from a client.
local Core = {}
local MAX_ANGLE = math.rad(8)
local MAX_AGE = 0.25
local RECEIVE_PERIOD = 1 / 12

local function finite(n)
	return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end
local function vector(v)
	return typeof(v) == "Vector3" and finite(v.X) and finite(v.Y) and finite(v.Z)
end
local function intent(v)
	if not vector(v) or math.abs(v.Y) > 0.001 then return nil end
	local m = math.sqrt(v.X * v.X + v.Z * v.Z)
	if not finite(m) or m > 1.05 then return nil end
	if m > 1 then return Vector3.new(v.X / m, 0, v.Z / m) end
	return Vector3.new(v.X, 0, v.Z)
end

function Core.rotate(original, movement)
	if not vector(original) then return original end
	local input = intent(movement)
	if not input then return original end
	local horizontal = math.sqrt(original.X * original.X + original.Z * original.Z)
	if not finite(horizontal) or horizontal < 0.0001 then return original end
	local side = (-original.Z * input.X + original.X * input.Z) / horizontal
	if math.abs(side) < 0.000001 then return original end
	local angle = MAX_ANGLE * math.clamp(side, -1, 1)
	local c, s = math.cos(angle), math.sin(angle)
	return Vector3.new(original.X * c - original.Z * s, original.Y, original.X * s + original.Z * c)
end

-- context functions supply authoritative server state, never packet claims.
-- active(player, character) must check exact current character, living Humanoid,
-- in-round membership, root identity, and all server freeze/stop states.
function Core.newCache(context)
	local records, nextAttempt = {}, {}
	local cache = {}
	function cache:accept(player, packet)
		local now = context.now()
		if not finite(now) then return false, "clock" end
		if now < (nextAttempt[player] or -math.huge) then return false, "rate" end
		nextAttempt[player] = now + RECEIVE_PERIOD
		if type(packet) ~= "table" then return false, "packet" end
		local round = context.roundId()
		if not finite(round) or round < 1 or packet.round ~= round then return false, "round" end
		if not context.active(player, packet.character) then
			if records[player] then records[player].valid = false end
			return false, "inactive"
		end
		local seq = packet.sequence
		if not finite(seq) or seq % 1 ~= 0 or seq < 1 or seq > 2147483647 then return false, "sequence" end
		local old = records[player]
		if old and old.character == packet.character and old.round == round and seq <= old.sequence then
			return false, "replay"
		end
		if not finite(packet.stamp) then return false, "stamp" end
		local age = context.serverTime() - packet.stamp
		if not finite(age) or age < -0.1 or age > MAX_AGE then return false, "stamp" end
		local move = intent(packet.movement)
		if not move then return false, "movement" end
		records[player] = {
			character = packet.character, round = round, sequence = seq,
			movement = move, receivedAt = now, stampedAt = packet.stamp, valid = true,
		}
		return true
	end
	function cache:sample(player, character)
		local r = records[player]
		if not r then return nil end
		if r.character ~= character or r.round ~= context.roundId() or not context.active(player, character) then
			r.valid = false
			return nil
		end
		if not r.valid then return nil end
		local elapsed = context.now() - r.receivedAt
		local age = context.serverTime() - r.stampedAt
		if not finite(elapsed) or elapsed < 0 or elapsed > MAX_AGE or not finite(age) or age < -0.1 or age > MAX_AGE then
			r.valid = false
			return nil
		end
		return r.movement
	end
	function cache:clear(player)
		records[player], nextAttempt[player] = nil, nil
	end
	function cache:resetRound()
		table.clear(records)
		table.clear(nextAttempt)
	end
	return cache
end

return table.freeze(Core)

	end)()
	local event = remote(remotes, "LaunchSteerIntent")
	event:SetAttribute("Enabled", true)
	event:SetAttribute("Round", ItemHandler.roundGen or 0)
	local function active(player, character)
		if event:GetAttribute("Enabled") ~= true or not player or player.Character ~= character or not character or not character.Parent then return false end
		if player:GetAttribute("InRound") ~= true or player:GetAttribute("RoundFrozen") == true then return false end
		if type(character:GetAttribute("ChronosStasis")) == "number" then return false end
		local clock = rawget(_G, "SOPWorldClock")
		if clock and clock.stopped and clock.stopped() then return false end
		local hum = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")
		return hum ~= nil and hum.Health > 0 and root ~= nil and not root.Anchored
	end
	local cache = Core.newCache({
		now = os.clock,
		serverTime = function() return Workspace:GetServerTimeNow() end,
		roundId = function() return ItemHandler.roundGen or 0 end,
		active = active,
	})
	event.OnServerEvent:Connect(function(player, packet) cache:accept(player, packet) end)
	local function bindPlayer(player)
		player.CharacterRemoving:Connect(function() cache:clear(player) end)
		player:GetAttributeChangedSignal("InRound"):Connect(function()
			if player:GetAttribute("InRound") ~= true then cache:clear(player) end
		end)
		player:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
			if player:GetAttribute("RoundFrozen") == true then cache:clear(player) end
		end)
	end
	Players.PlayerAdded:Connect(bindPlayer)
	for _, player in ipairs(Players:GetPlayers()) do bindPlayer(player) end
	Players.PlayerRemoving:Connect(function(player) cache:clear(player) end)
	local service = {}
	function service:roundChanged()
		cache:resetRound()
		event:SetAttribute("Round", ItemHandler.roundGen or 0)
	end
	function service:apply(root, original, knocker, power, opts, normalEnemyLaunch)
		if normalEnemyLaunch ~= true or type(power) ~= "number" or power <= 0 or (opts and opts.verticalOnly) then return original end
		if not root or not root.Parent or root.Parent:FindFirstChild("HumanoidRootPart") ~= root then return original end
		local character = root.Parent
		local player = Players:GetPlayerFromCharacter(character)
		if not player then return original end
		if not active(player, character) then cache:clear(player) return original end
		if typeof(knocker) ~= "Instance" then return original end
		local attacker = knocker:IsA("Player") and knocker.Character or knocker
		if not attacker or attacker == character or not attacker:IsA("Model") or not attacker.Parent then return original end
		if not attacker:FindFirstChildOfClass("Humanoid") then return original end
		local move = cache:sample(player, character)
		if not move then return original end
		return Core.rotate(original, move)
	end
	return service
end)()
-- Server-only access for separately verified normal launch constructors.
ItemHandler.steerVelocity = function(root, velocity, knocker, power)
	return ItemHandler._launchSteer:apply(root, velocity, knocker, power, nil, true)
end

ItemHandler.lastBy = setmetatable({}, { __mode = "k" }) -- v142 Karma Bell: who knocked whom last
local WATER_Y = -1 -- WaterDeath's water line (projectiles splash there; no pearl teleports into it)
local lastUse = {}      -- [key][id] = os.clock()
local chargeStart = {}  -- [key][id] = os.clock()
local swingCount = {}   -- [key] = n
local stats = { uses = 0, hits = 0, projectiles = 0 }

-- a Vector3 from a client is only used if every component is a real, sane number (NaN / inf / huge never get through)
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

local function fighterOf(part)
	local m = part
	while m and m ~= Workspace do
		if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then return m end
		m = m.Parent
	end
	return nil
end

-- Batch 46 (Last Stand — batch8 4g(b), Mario Kart rubber-band): a real player
-- with 0 KOs this round takes 10% less knockback once 3 or fewer fighters
-- are left. The dead zone is the alive-count gate itself: a round only
-- reaches 3 alive late, so the buff never pays a leader and never fires
-- early. Bots keep the old curve (a bot is never the knocker in
-- PlayerEliminated). Fail-safe: if either BindableEvent is missing,
-- koHooked46 stays false and no buff is ever applied (uniform knockback,
-- as before). The alive count is read from the SpectateFocus "Alive"
-- attribute (one line per alive fighter, republished every 0.5 s) — the
-- same source the spectate arrows and the leader ring use; a
-- missing/unparseable attribute fails closed (no buff).
local LAST_STAND_ALIVE = 3 -- 3 or fewer fighters left
local LAST_STAND_MULT = 0.9 -- victim takes 10% less knockback
local roundKOs46 = setmetatable({}, { __mode = "k" }) -- [player] = KOs this round
local koHooked46 = false
do
	local rse46 = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 5)
	if rse46 then
		rse46.Event:Connect(function(state)
			if state == "RoundStart" or state == "Intermission" then roundKOs46 = setmetatable({}, { __mode = "k" }) end
		end)
	end
	local pe46 = nil
	pcall(function() pe46 = SSS:FindFirstChild("PlayerEliminated") or SSS:WaitForChild("PlayerEliminated", 5) end)
	if pe46 then
		local ok46 = pcall(function()
			pe46.Event:Connect(function(targetPlayer, knocker)
				if typeof(knocker) == "Instance" and knocker:IsA("Player") and knocker ~= targetPlayer then
					roundKOs46[knocker] = (roundKOs46[knocker] or 0) + 1
				end
			end)
		end)
		koHooked46 = ok46
	end
end
local function aliveCount46()
	local ev46 = RS:FindFirstChild("SpectateFocusEvent")
	local full46 = ev46 and ev46:GetAttribute("Alive")
	if type(full46) ~= "string" or full46 == "" then return math.huge end
	local n46 = 0
	for _ in string.gmatch(full46, "[^\n]+") do n46 = n46 + 1 end
	return n46
end

local function isFighter(model)
	if not model then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	local pl = Players:GetPlayerFromCharacter(model)
	if pl then return pl:GetAttribute("InRound") == true end
	local bots = Workspace:FindFirstChild("Bots")
	return bots ~= nil and model.Parent == bots
end

-- Batch 65 (ragdoll on big knock-offs): a heavy enemy hit flops the victim's body
-- for 0.6 s instead of flying stiff. Pattern: LeoStormer/ragdoll-system (MIT) —
-- BallSocketConstraints on every Motor6D + Physics state, then restore. Fall Guys
-- does the same on big hits; Roblox's own death is a ragdoll. Called from push(),
-- the one place a knock really lands, so WaterDeath (locked) is never touched and
-- the flop ends long before the 3 s drown. Morphed R6 rigs use the same Motor6D
-- joints, so they flop too (extra wing/tail motors flop with them; welds follow).
local RAGDOLL_POWER = 34 -- raw push power at/above this is a "big" hit (Bonk/Boom 40, Glove 46, Stomp 50, Thunder 34; Tornado ticks 18 stay stiff)
local RAGDOLL_TIME = 0.6 -- s, inside the repo lead's 0.5-1.0 s; short enough to keep launch steering
local function ragdollBigHit(model, targetRoot, power, knocker, opts)
	if type(power) ~= "number" or power < RAGDOLL_POWER then return end
	if not knocker then return end -- enemy hits only: your own dash/pad/trampoline never flops you
	if opts and opts.verticalOnly then return end -- trampoline-style pure vertical launch
	if not isFighter(model) then return end
	if (model:GetAttribute("SOPRagdollUntil") or 0) > os.clock() then return end -- already flopping
	if model:GetAttribute("Flying") == true then return end -- Seraph/flight owns the body (its scripts disable the Ragdoll state)
	if model:GetAttribute("ChronosStasis") ~= nil or (tonumber(model:GetAttribute("SOPTimeStopUntil")) or 0) > os.clock() then return end
	if targetRoot and targetRoot.Position.Y < 2 then return end -- in/near the water: the drown owns the body
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local victimPlr = Players:GetPlayerFromCharacter(model)
	if victimPlr and victimPlr:GetAttribute("Drowning") == true then return end
	if victimPlr and victimPlr:GetAttribute("ReducedMotion") == true then return end -- accessibility: no tumble, same as KnockoffFX
	local motors = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then motors[#motors + 1] = d end
	end
	if #motors == 0 then return end -- no joints, nothing to flop
	-- Socket every Motor6D and park the motors. All mutation inside one pcall: a
	-- failure halfway restores every motor it parked, so a flop can never stick.
	local made = {}
	local okSetup = pcall(function()
		for _, d in ipairs(motors) do
			local a0 = Instance.new("Attachment")
			a0.Name = "SOPRagdollA0"
			a0.CFrame = d.C0
			a0.Parent = d.Part0
			local a1 = Instance.new("Attachment")
			a1.Name = "SOPRagdollA1"
			a1.CFrame = d.C1
			a1.Parent = d.Part1
			local sock = Instance.new("BallSocketConstraint")
			sock.Name = "SOPRagdollSocket"
			sock.Attachment0 = a0
			sock.Attachment1 = a1
			sock.Parent = d.Part0
			made[#made + 1] = sock
			made[#made + 1] = a0
			made[#made + 1] = a1
			d.Enabled = false
		end
	end)
	if not okSetup then
		for _, x in ipairs(made) do pcall(function() x:Destroy() end) end
		for _, d in ipairs(motors) do pcall(function() d.Enabled = true end) end
		return
	end
	local untilAt = os.clock() + RAGDOLL_TIME
	model:SetAttribute("SOPRagdollUntil", untilAt)
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Physics) end)
	task.delay(RAGDOLL_TIME, function()
		if not model.Parent then return end -- morphed away / respawned / left: the old body is gone
		if (model:GetAttribute("SOPRagdollUntil") or 0) ~= untilAt then return end -- a newer flop owns the restore
		model:SetAttribute("SOPRagdollUntil", nil)
		for _, x in ipairs(made) do pcall(function() x:Destroy() end) end
		for _, d in ipairs(motors) do pcall(function() d.Enabled = true end) end
		local h2 = model:FindFirstChildOfClass("Humanoid")
		if h2 and h2.Health > 0 then
			pcall(function() h2:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		end
	end)
end

-- the game's standard push (same numbers as the old knockback(): 0.4 s BodyVelocity, MaxForce 1e5, P 3000)
-- Optional opts is used only by the Nov12 three-item upgrade. All existing callers retain their old path.
local function push(targetRoot, dir, power, lift, knocker, ignoreShield, quietKnock, opts, normalEnemyLaunch)
	normalEnemyLaunch = normalEnemyLaunch == true and type(power) == "number" and power > 0
	if not targetRoot or not targetRoot.Parent then return false end
	local model = targetRoot.Parent
	if knocker and CombatUtil.isSelfKnock(model, knocker) then knocker = nil end -- v200: your own trap/blast got you: no credit, no tag
	-- Nov 12 (Tab, overnight lead): the OG Shield's FORWARD barrier (CombatUtil.barrierBlocks, switch ReplicatedStorage.ShieldBarrierNov12).
	-- A push comes FROM the side it points away from (a pull, negative power, from the other side). Someone standing inside the
	-- wall (closer than BARRIER_INSIDE) gets through. A blocked hit adds no %, gives no credit, and costs the barrier durability.
	if model:GetAttribute("SOPBarrierUp") == true and typeof(dir) == "Vector3" then
		local d = Vector3.new(dir.X, 0, dir.Z)
		if type(power) == "number" and power < 0 then d = -d end
		local from = opts and opts.source or (d.Magnitude > 0.05 and (targetRoot.Position - d.Unit * 8) or nil)
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker) or nil
		local kr = kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and kc:FindFirstChild("HumanoidRootPart") or nil
		if not opts and kr and Vector3.new(kr.Position.X - targetRoot.Position.X, 0, kr.Position.Z - targetRoot.Position.Z).Magnitude < CombatUtil.BARRIER_INSIDE then from = nil end
		if from and CombatUtil.barrierBlocks(model, from) then
			if CombatUtil.onBarrierBlock then pcall(CombatUtil.onBarrierBlock, model, knocker, power, from) end
			return false
		end
	end
	if CombatUtil.isProtected(model) then
		-- v134: the Paper Airplane sneaks past a raised Shield, but never past other immunity
		-- v775 (Tab, Nov 7): the Bubble Shield item (ForceField marked NwBubble) stops the Paper Airplane too
		local ffS = model:FindFirstChild(CombatUtil.SHIELD_NAME)
		local onlyShield = ignoreShield and ffS and not ffS:GetAttribute("NwBubble") and not model:GetAttribute("SlothImmune")
			and not (Players:GetPlayerFromCharacter(model) and Players:GetPlayerFromCharacter(model):GetAttribute("SlothImmune"))
		if not onlyShield and CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, model, knocker, power) end -- [lane C] meter item: a blocked hit costs Shield meter
		if not onlyShield then return false end
	end
	if (model:GetAttribute("SOPParryUntil") or 0) > os.clock() and not ItemHandler._parrying then -- v361 Wind Sword: a timed PARRY cancels the hit and blows the attacker away (shots too)
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		local kr = kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and kc:FindFirstChild("HumanoidRootPart")
		if kr then
			ItemHandler._parrying = true
			local away = kr.Position - targetRoot.Position
			away = Vector3.new(away.X, 0, away.Z)
			if away.Magnitude < 0.1 then away = Vector3.new(-dir.X, 0, -dir.Z) end
			pcall(push, kr, away, model:GetAttribute("SOPParryKnock") or 40, model:GetAttribute("SOPParryLift") or 0.45, Players:GetPlayerFromCharacter(model) or model, nil, true)
			ItemHandler._parrying = false
		end
		if ItemHandler.onParry then pcall(ItemHandler.onParry, model, kc or nil, kr and kr.Position or nil) end
		return false
	end
	if knocker then KnockTag:tag(model, knocker) end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	do -- v147 Magic Wand: a hexed fighter's hits backfire onto themselves
		local hc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if hc and hc ~= model and typeof(hc) == "Instance" and hc:IsA("Model") and (hc:GetAttribute("SOPHexUntil") or 0) > os.clock() and not ItemHandler._hexing then
			local hr = hc:FindFirstChild("HumanoidRootPart")
			if hr then
				ItemHandler._hexing = true
				local ok2 = pcall(push, hr, -dir, power, lift, ItemHandler.hexBy and ItemHandler.hexBy[hc] or nil, nil, true)
				ItemHandler._hexing = false
				fxEvent:FireAllClients("backfire", hc, hr.Position)
				return false
			end
		end
	end
	do -- v155 Cuckoo Clock: while the clock is wound, your hits are BOOKED and land later, all at once
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPCuckooUntil") or 0) > os.clock()
			and not ItemHandler._cuckooing and ItemHandler.cuckooBook and ItemHandler.cuckooBook(kc, model, dir, power, lift, knocker) then
			return true
		end
	end
	if (model:GetAttribute("SOPSpinUntil") or 0) > os.clock() and not ItemHandler._spinning then -- v157 Ice Skate: pirouette, hits from close by spin the attacker away
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		local kr = kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and kc:FindFirstChild("HumanoidRootPart")
		if kr and (kr.Position - targetRoot.Position).Magnitude <= (model:GetAttribute("SOPSpinRange") or 14) then
			ItemHandler._spinning = true
			local away = kr.Position - targetRoot.Position
			pcall(push, kr, Vector3.new(away.X, 0, away.Z), math.abs(power) * (model:GetAttribute("SOPSpinMult") or 1.2), 0.5, Players:GetPlayerFromCharacter(model) or model, nil, true)
			ItemHandler._spinning = false
			fxEvent:FireAllClients("spinCounter", model, kc, kr.Position)
			return false
		end
	end
	if (model:GetAttribute("SOPBurrowUntil") or 0) > os.clock() then return false end -- v149 Shovel: underground
	if (model:GetAttribute("SOPPreyUntil") or 0) > os.clock() and ItemHandler.preyBy and ItemHandler.preyBy[model] then -- v152 Pumpkin: only the hunter can hit their prey
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc ~= ItemHandler.preyBy[model] then return false end
	end
	if (model:GetAttribute("SOPHoverUntil") or 0) > os.clock() and ItemHandler.hoverOff then ItemHandler.hoverOff(model) end -- v172 Hoverboard: a hit knocks you off
	if (model:GetAttribute("SOPRollUntil") or 0) > os.clock() then return false end -- v169 Kayak Paddle: mid-roll, untouchable
	if (model:GetAttribute("SOPWellUntil") or 0) > os.clock() then return false end -- v169 Wishing Well: down the well
	if (model:GetAttribute("SOPIglooUntil") or 0) > os.clock() then return false end -- v167 Igloo: sealed inside, untouchable
	if (model:GetAttribute("SOPForwardUntil") or 0) > os.clock() and (model:GetAttribute("SOPForwardLeft") or 0) > 0 and not ItemHandler._forwarding and ItemHandler.forwardHit and ItemHandler.forwardHit(model, dir, power, lift, knocker) then return false end -- v168 Rotary Phone: call forwarding
	if (model:GetAttribute("SOPHatUntil") or 0) > os.clock() then return false end -- v148 Top Hat: hidden in the hat
	if ItemHandler.teddyOf and ItemHandler.teddyOf[model] and ItemHandler.teddySwap and ItemHandler.teddySwap(model, flat, power, knocker) then return false end -- v150 Teddy Bear: substitute
	if (model:GetAttribute("SOPForesightUntil") or 0) > os.clock() and ItemHandler.foresightDodge and ItemHandler.foresightDodge(model, dir, knocker) then return false end -- v145 Crystal Ball
	if knocker and typeof(knocker) == "Instance" then -- v142 Karma Bell
		local kc = knocker:IsA("Player") and knocker.Character or knocker
		if kc and kc ~= model then ItemHandler.lastBy[model] = { kc = kc, t = os.clock() } end
	end
	do -- v173 Stopwatch: TIME BANK, your hits are banked (no knock yet) and all land at once at the DING
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPBankUntil") or 0) > os.clock() and not ItemHandler._banking and ItemHandler.bankHit then
			if ItemHandler.bankHit(kc, model, targetRoot, flat, power, lift, knocker) then return false end
		end
	end
	if (model:GetAttribute("SOPPuppetUntil") or 0) > os.clock() and ItemHandler.puppetFree then ItemHandler.puppetFree(model, targetRoot) end -- v173 Magic Lamp: a hit knocks the puppet free
	if (model:GetAttribute("SOPLitUntil") or 0) > os.clock() and not ItemHandler._lit and ItemHandler.litBurst then -- v169 Paper Lantern: a hit on them bursts sparks on everyone near them
		ItemHandler._lit = true
		pcall(ItemHandler.litBurst, model, targetRoot)
		ItemHandler._lit = false
	end
	do -- v168 Gramophone: while your record plays, every hit you land ECHOES 1.2 s later at 0.7x
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPEchoUntil") or 0) > os.clock() and not ItemHandler._echoing then
			local gen = ItemHandler.roundGen
			local mult = kc:GetAttribute("SOPEchoMult") or 0.7
			task.delay(kc:GetAttribute("SOPEchoDelay") or 1.2, function()
				if ItemHandler.roundGen ~= gen or not targetRoot.Parent then return end
				ItemHandler._echoing = true
				local okE, landed = pcall(push, targetRoot, dir, power * mult, lift, knocker, nil, true)
				ItemHandler._echoing = false
				if okE and landed then fxEvent:FireAllClients("echoHit", kc, model, targetRoot.Position) end
			end)
		end
	end
	do -- v160 Dartboard: while your board is up, your hits fly AT the board
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPDartUntil") or 0) > os.clock() and ItemHandler.dartAim then
			local nd = ItemHandler.dartAim(kc, model, targetRoot)
			if nd then flat = nd end
		end
	end
	if (model:GetAttribute("SOPOffCourseUntil") or 0) > os.clock() and flat.Magnitude > 1e-3 then -- v178 Compass: OFF COURSE, hits on them are turned 90 deg
		local sgn = math.random() < 0.5 and -1 or 1
		flat = Vector3.new(-flat.Z * sgn, 0, flat.X * sgn)
		fxEvent:FireAllClients("offCourse", model, targetRoot.Position, flat.Unit)
	end
	if flat.Magnitude < 1e-3 or flat.X ~= flat.X then flat = Vector3.new(1, 0, 0) end
	flat = flat.Unit
	local s = CombatUtil.knockbackScale(model) -- v67: Tank takes 35% less
	if (model:GetAttribute("SOPKnockVulnUntil") or 0) > os.clock() then -- v113: shrunk by the Shrink Ray
		s *= math.clamp(model:GetAttribute("SOPKnockVuln") or 1, 1, 2)
	end
	do -- v185 Gavel: remember who last hit each player (for VERDICT)
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") then
			ItemHandler.lastHitBy = ItemHandler.lastHitBy or setmetatable({}, { __mode = "k" })
			ItemHandler.lastHitBy[model] = { m = kc, t = os.clock() }
		end
	end
	if (model:GetAttribute("SOPThermalUntil") or 0) > os.clock() then -- v190 Thermos THERMAL: floating in hot air, hits go 1.4x
		s *= 1.4
		fxEvent:FireAllClients("thermalHit", model, targetRoot.Position)
	end
	if (model:GetAttribute("SOPBlubberUntil") or 0) > os.clock() then -- v188 Walrus BLUBBER: hits barely move a blubbery walrus
		s *= math.clamp(model:GetAttribute("SOPBlubberMult") or 0.4, 0.2, 1)
		fxEvent:FireAllClients("blubberWobble", model, targetRoot.Position)
	end
	if (model:GetAttribute("SOPCrepeUntil") or 0) > os.clock() then -- v187 Pancake ROLL-UP: rolled up, they roll along the ground 1.5x
		s *= math.clamp(model:GetAttribute("SOPCrepeMult") or 1.5, 1, 2)
		lift = (lift or 0) * 0.3
		fxEvent:FireAllClients("crepeHit", model, targetRoot.Position)
	end
	if (model:GetAttribute("SOPPaperUntil") or 0) > os.clock() then -- v185 Paper Fan PAPER-LIGHT: paper flies 1.6x as far
		s *= math.clamp(model:GetAttribute("SOPPaperMult") or 1.6, 1, 2)
		fxEvent:FireAllClients("paperHit", model, targetRoot.Position)
	end
	if (model:GetAttribute("SOPSweetUntil") or 0) > os.clock() then -- v184 Gumdrop SWEET SPOT: hits from behind (pushing them the way they face) 2x, from the front 0.6x
		local lk = targetRoot.CFrame.LookVector
		local fl = Vector3.new(lk.X, 0, lk.Z)
		if fl.Magnitude > 0.1 then
			local behind = flat:Dot(fl.Unit) > 0.3
			s *= behind and math.clamp(model:GetAttribute("SOPSweetMult") or 2, 1, 2.5) or math.clamp(model:GetAttribute("SOPSweetFront") or 0.6, 0.3, 1)
			fxEvent:FireAllClients("sweetHit", model, targetRoot.Position, behind)
		end
	end
	if (model:GetAttribute("SOPFrozenUntil") or 0) > os.clock() then -- v115: frozen by the Freeze Ray: the hit shatters the ice
		s *= math.clamp(model:GetAttribute("SOPShatter") or 1.4, 1, 2)
		model:SetAttribute("SOPFrozenUntil", nil)
		-- v732 (design CSV FreezeRay: "brief same-item refreeze grace; no indefinite chain"): once the ice shatters, the
		-- Freeze Ray can't re-freeze this fighter for a few seconds, even from another player's ray.
		model:SetAttribute("SOPFreezeGraceUntil", os.clock() + 3)
		local hm = model:FindFirstChildOfClass("Humanoid")
		if hm then CombatUtil.clearMod(hm, "item_freeze") end
		fxEvent:FireAllClients("shatter", model)
	end
	if (model:GetAttribute("SOPKnockResistUntil") or 0) > os.clock() then -- v103: Golden Apple
		s *= math.clamp(model:GetAttribute("SOPKnockResist") or 1, 0.2, 1)
	end
	local gummed = (model:GetAttribute("SOPGumUntil") or 0) > os.clock() -- v121 Bubblegum: half knock while the bubble holds
	if gummed then s *= 0.5 end
	if (model:GetAttribute("SOPSpongeUntil") or 0) > os.clock() and ItemHandler.spongeSoak then s *= ItemHandler.spongeSoak(model) end -- v135 Sponge
	if (model:GetAttribute("SOPGrowUntil") or 0) > os.clock() then s *= 0.6 end -- v125 Super Mushroom: a giant barely budges
	do -- v125: a giant's hits send you 1.3x as far
		local kc = knocker and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and (kc:GetAttribute("SOPGrowUntil") or 0) > os.clock() then s *= 1.3 end
		-- Nov 10 2026 (task 97204762, the owner 8:27 AM): an invisible Phantom's pushes are 1.5x (PhantomServer sets PhantomBoost while she is hidden)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:GetAttribute("PhantomInvisible") == true then
			local pb = tonumber(kc:GetAttribute("PhantomBoost"))
			if pb then s *= math.clamp(pb, 1, 2) end
		end
	end
	if (model:GetAttribute("SOPSunUntil") or 0) > os.clock() then s *= 0.7 end -- v145 Sunflower: hits on you 0.7x
	if (model:GetAttribute("SOPPreyUntil") or 0) > os.clock() then s *= math.clamp(model:GetAttribute("SOPPreyMult") or 1.6, 1, 2) end -- v152 Pumpkin: the hunter's hits
	if (model:GetAttribute("SOPFlatUntil") or 0) > os.clock() then s *= math.clamp(model:GetAttribute("SOPFlatMult") or 1.7, 1, 2) end -- v152 Paint Roller: flat and light
	if (model:GetAttribute("SOPMarkedUntil") or 0) > os.clock() then s *= math.clamp(model:GetAttribute("SOPMarkMult") or 1.4, 1, 2) end -- v148 Spyglass
	if (model:GetAttribute("SOPKickUntil") or 0) > os.clock() then -- KickMeSign revamp: only a strong knock is amplified, and the first one consumes the sign
		if s >= (model:GetAttribute("SOPKickStrongMin") or 30) then
			s *= math.clamp(model:GetAttribute("SOPKickMult") or 1.5, 1, 2)
			model:SetAttribute("SOPKickUntil", nil)
			model:SetAttribute("SOPKickMult", nil)
			model:SetAttribute("SOPKickStrongMin", nil)
		end
	end
	do -- v176 Shuriken BACKSTAB / Easel PAINT BY NUMBERS
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") then
			if (kc:GetAttribute("SOPBackstabUntil") or 0) > os.clock() then
				kc:SetAttribute("SOPBackstabUntil", nil)
				s *= kc:GetAttribute("SOPBackstabMult") or 1.8
				fxEvent:FireAllClients("backstab", kc, model, targetRoot.Position)
			end
			if (kc:GetAttribute("SOPNumbersUntil") or 0) > os.clock() and ItemHandler.numbersHit then
				s *= ItemHandler.numbersHit(kc, model, targetRoot)
			end
		end
	end
	do -- v173 Horseshoe: LUCKY STREAK, every hit in a row +25% (up to 2x); getting hit yourself breaks the streak
		if (model:GetAttribute("SOPStreakUntil") or 0) > os.clock() and (model:GetAttribute("SOPStreak") or 0) > 0 then
			model:SetAttribute("SOPStreak", 0)
			fxEvent:FireAllClients("streakLost", model, targetRoot.Position)
		end
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPStreakUntil") or 0) > os.clock() then
			local n = kc:GetAttribute("SOPStreak") or 0
			s *= math.min(kc:GetAttribute("SOPStreakCap") or 2, 1 + n * (kc:GetAttribute("SOPStreakStep") or 0.25))
			kc:SetAttribute("SOPStreak", n + 1)
			fxEvent:FireAllClients("streakHit", kc, targetRoot.Position, n + 1)
		end
	end
	do -- v172 Telescope: LONG SHOT, the farther your hit lands from you, the harder (up to x2)
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPLongShotUntil") or 0) > os.clock() then
			local kr = kc:FindFirstChild("HumanoidRootPart")
			if kr then s *= math.clamp(1 + (kr.Position - targetRoot.Position).Magnitude / (kc:GetAttribute("SOPLongShotPer") or 40), 1, 2) end
		end
	end
	do -- v165 Maracas: on the beat x1.8, off the beat x0.85
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPRhythmUntil") or 0) > os.clock() then
			local beat = 0.6
			local ph = (os.clock() - (kc:GetAttribute("SOPRhythmT0") or 0)) % beat
			if ph <= 0.15 or ph >= beat - 0.15 then
				s *= 1.8
				fxEvent:FireAllClients("onBeat", kc, targetRoot.Position)
			else
				s *= 0.85
			end
		end
	end
	do -- v164 Treasure Map: gold rush, the next 3 hits knock 1.6x
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPGoldUntil") or 0) > os.clock() and (kc:GetAttribute("SOPGoldHits") or 0) > 0 then
			s *= math.clamp(kc:GetAttribute("SOPGoldMult") or 1.6, 1, 2)
			local n = (kc:GetAttribute("SOPGoldHits") or 1) - 1
			kc:SetAttribute("SOPGoldHits", n)
			if n <= 0 then kc:SetAttribute("SOPGoldUntil", nil) end
			fxEvent:FireAllClients("goldHit", kc, targetRoot.Position, n)
		end
	end
	do -- v163 Harmonica: the blues, your hits knock half as far
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPBluesUntil") or 0) > os.clock() then
			s *= math.clamp(kc:GetAttribute("SOPBluesMult") or 0.5, 0.2, 1)
		end
	end
	do -- v145 Sunflower: your hits 1.35x
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and (kc:GetAttribute("SOPSunUntil") or 0) > os.clock() then s *= 1.35 end
	end
	do -- v150 Foam Finger: GO TEAM, every hit you land pumps the crowd up
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPHypeUntil") or 0) > os.clock() then
			local hy = kc:GetAttribute("SOPHype") or 0
			s *= 1 + 0.2 * math.min(hy, 5)
			kc:SetAttribute("SOPHype", math.min(hy + 1, 5))
			fxEvent:FireAllClients("hype", kc, math.min(hy + 1, 5))
		end
	end
	if (model:GetAttribute("SOPSleepUntil") or 0) > os.clock() and ItemHandler.wakeUp then s *= ItemHandler.wakeUp(model) end -- v145 Pillow: woken up flying
	if (model:GetAttribute("SOPFloatyUntil") or 0) > os.clock() then s *= math.clamp(model:GetAttribute("SOPFloatyMult") or 1.35, 1, 2) end -- v122 Gravity Remote
	if (model:GetAttribute("SOPLayersUntil") or 0) > os.clock() and (model:GetAttribute("SOPLayers") or 0) > 0 then -- v155 Sandwich: a layer takes the hit
		local n = (model:GetAttribute("SOPLayers") or 1) - 1
		model:SetAttribute("SOPLayers", n)
		if n <= 0 then model:SetAttribute("SOPLayersUntil", nil) end
		s *= math.clamp(model:GetAttribute("SOPLayerAbsorb") or 0.35, 0.1, 1)
		fxEvent:FireAllClients("layerOff", model, n, flat)
	end
	-- Nov 10 2026 DAMAGE % (the owner 12:47 PM): this is where a knock really lands. x(1 + their % / 100), then the hit adds %
	-- (CombatUtil.dmgHit; ReplicatedStorage.DamagePercent = false -> x1 and nothing added = the old knockback)
 local feelPct=CombatUtil.dmgPct(model)
 -- Generic blessing push remains exactly on its prior curve. A vertical-only owner trampoline is movement, not combat.
 local newFeel=knockFeelOn() and not quietKnock and CombatUtil.dmgOn() and not (opts and opts.verticalOnly)
	if CombatUtil.dmgHit then
		local okD, mD = pcall(CombatUtil.dmgHit, model, power)
		if okD and type(mD) == "number" and mD == mD and mD > 0 then
   s *= newFeel and KnockFeel.mult(feelPct,CombatUtil.kbScale()) or mD
  end
	end
	-- Batch 40 (draft augments, BedWars Arena Solos pattern): the attacker's
	-- "power" augment deals +15% knockback; the victim's "guard" augment takes
	-- 15% less. Same attribute-multiplier shape as SOPBlubberMult above, and
	-- placed AFTER dmgHit so the % a hit adds is unchanged (the augment scales
	-- the launch only). Bots never carry SOPAug (only real players pick).
	if type(power) == "number" then
		local kChar = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		local kPlr = kChar and Players:GetPlayerFromCharacter(kChar)
		if kPlr and kPlr:GetAttribute("SOPAug") == "power" then power = power * 1.15 end
	end
	local victimPlr = Players:GetPlayerFromCharacter(model)
	if victimPlr and victimPlr:GetAttribute("SOPAug") == "guard" then s = s * 0.85 end
	-- Batch 46 (Last Stand, batch8 4g(b)): a 0-KO fighter in the final 3 takes
	-- 10% less knockback. Same shape as the guard line above, placed after
	-- dmgHit so the % a hit adds is unchanged. No visual: same precedent as
	-- the guard augment — the player just feels slightly tougher.
	if victimPlr and koHooked46 and (roundKOs46[victimPlr] or 0) == 0 and aliveCount46() <= LAST_STAND_ALIVE then s = s * LAST_STAND_MULT end
	local old = targetRoot:FindFirstChild("SOPItemKnock")
	if old then old:Destroy() end
	-- v730 (design CSV BearTrap: "brief root breaks on knock"): this is the one place a knock truly lands, so a fresh
	-- snap (citem_trap) ends here and only here - never from the trap's own snap (it applies no knock) or stale events.
	do
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and CombatUtil and CombatUtil.hasMod and CombatUtil.hasMod(hum, "citem_trap") then
			pcall(CombatUtil.clearMod, hum, "citem_trap") -- existing API (CombatUtil line ~204): removes the mod + recompute folds the remaining mods
			-- only announce freedom when the clear actually landed (a failed pcall leaves them snapped)
			if labFxEvent and not CombatUtil.hasMod(hum, "citem_trap") then labFxEvent:FireAllClients("ctrapFree", "BearTrap", model) end
		end
	end
	-- v108: a hit mid Jump Pad launch takes over the flight (the pad's carry would otherwise fight the knock)
	for _, n in ipairs({ "SOPPadFwd", "SOPPadUp", "SOPGrapple", "SOPBubble", "SOPGravPull", "SOPLasso", "SOPBalloon", "SOPCarpet", "SOPKite", "SOPFear", "SOPIceSlide", "SOPPogoUp", "SOPTrampUp", "SOPRocketUp", "SOPRocketDive", "SOPBalloonFall", "SOPJet", "SOPUmbrella", "SOPVacuum", "SOPLure", "SOPRecoil", "SOPDizzy", "SOPDance", "SOPDough", "SOPPuff", "SOPUfo", "SOPChute", "SOPCheese", "SOPMimic", "SOPSlimeHop", "SOPFrosting", "SOPDryer", "SOPSpike", "SOPWhirl", "SOPHypno", "SOPKnight", "SOPRobot", "SOPBelt", "SOPFoamJet", "SOPBoard", "SOPWave", "SOPHotAir", "SOPSkyFloat", "SOPSkyUp", "SOPSugar", "SOPOom", "SOPTentacle", "SOPHamBounce", "SOPTrain", "SOPYarn", "SOPDartStick", "SOPHose", "SOPFrogHop", "SOPFling", "SOPTongue", "SOPEagle", "SOPIgloo", "SOPWindsock", "SOPPluck", "SOPPinned", "SOPSweep", "SOPMosh", "SOPWell", "SOPKayak", "SOPSnowball", "SOPTraffic", "SOPPendulum", "SOPSimon", "SOPSled", "SOPPassenger", "SOPPuppet", "SOPHula", "SOPRumble", "SOPFetch", "SOPAbacus", "SOPCourt", "SOPPolar", "SOPConga", "SOPHammock", "SOPNip", "SOPPianoRide", "SOPKnot", "SOPZip", "SOPMelody", "SOPStack", "SOPPlow", "SOPRope", "SOPFlutter", "SOPCrepe", "SOPGottaGo", "SOPSlosh", "SOPClaw", "SOPTopsy", "SOPRunaway", "SOPThermal", "SOPLeapfrog", "SOPTumble", "SOPLeash", "SOPOwl" }) do -- (v114-v118 movers: the knock takes over) -- v111: + grapple / bubble / gravity (v113: + lasso, balloon)
		local pv = targetRoot:FindFirstChild(n)
		if pv then pv:Destroy() end
	end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPItemKnock"
	local sideK, liftK = (opts and opts.verticalOnly) and 0 or 1, (lift or 0.35)
	if (model:GetAttribute("SOPFloatieUntil") or 0) > os.clock() then -- v164 Flamingo Float: bounced UP like a pool toy
		sideK = math.clamp(model:GetAttribute("SOPFloatieSide") or 0.3, 0, 1)
		liftK = math.max(liftK, model:GetAttribute("SOPFloatieLift") or 1.1)
		fxEvent:FireAllClients("floatieBob", model, targetRoot.Position)
	end
	if newFeel then liftK+=KnockFeel.lift(power,feelPct) end
 bv.Velocity = (flat * math.abs(power) * sideK + Vector3.new(0, math.abs(power) * liftK, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	local holdGen=ItemHandler.roundGen
 local hold = opts and opts.hitstop or 0
 if newFeel then hold=math.max(hold,KnockFeel.hold(power,feelPct)) end
	local moveLife = opts and opts.moveLife or 0.4
	if hold > 0 then
		local releaseVelocity = bv.Velocity
		bv.Velocity = Vector3.zero
		targetRoot.AssemblyLinearVelocity = Vector3.zero
		bv.Parent = targetRoot
		-- This hit has passed immunity/parry and damage% once. A newer knock destroys this mover,
		-- so its delayed release can never overwrite that newer knock.
		task.delay(hold, function()
			if bv.Parent ~= targetRoot or not model.Parent then return end
            if newFeel and (ItemHandler.roundGen~=holdGen or model:FindFirstChild("HumanoidRootPart")~=targetRoot or not isFighter(model)) then bv:Destroy() return end
			local hum = model:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then bv:Destroy() return end
			bv.Velocity = ItemHandler._launchSteer:apply(targetRoot, releaseVelocity, knocker, power, opts, normalEnemyLaunch)
			if opts and opts.spin then
				local spin = Instance.new("BodyAngularVelocity")
				spin.Name = "Opt123SlipSpin" spin.AngularVelocity = Vector3.new(0, 13, 0)
				spin.MaxTorque = Vector3.new(0, 60000, 0) spin.P = 3000 spin.Parent = targetRoot
				Debris:AddItem(spin, 0.55)
			end
		end)
	else
		bv.Velocity = ItemHandler._launchSteer:apply(targetRoot, bv.Velocity, knocker, power, opts, normalEnemyLaunch)
		bv.Parent = targetRoot
	end
	Debris:AddItem(bv, moveLife + hold)
	if opts then
		fxEvent:FireAllClients("opt123Hit", opts.id, model, targetRoot.Position, flat, opts.ownerId or 0,
			CombatUtil.dmgPct(model), opts.word, opts.spin == true)
	end
	if knockFeelOn() and not quietKnock then
  local ownerId=opts and opts.ownerId or (knocker and typeof(knocker)=="Instance" and knocker:IsA("Player") and knocker.UserId or 0)
  fxEvent:FireAllClients("knockFeel",model,targetRoot.Position,flat,ownerId,feelPct,hold,math.abs(power),opts and opts.verticalOnly==true)
 end
 model:SetAttribute("LastItemHit", os.clock())
	-- CANDIDATE (untested): KNOCK CONFIRMATION (items only: `quietKnock` is true for callers of the exported ItemHandler.push, i.e. blessings; see the exports below). This is the one place a knock really lands (every earlier exit returned false/true
	-- without a knock: protected, parry, hex, banked, booked, burrowed, ...). Tell ONLY the pusher's client, with the victim and a
	-- server sequence number, so the "+knockback" pop is attributed to the right attacker and can be de-duplicated. No magnitude is sent.
	-- `knocker` is already nil here for a self-knock. Bots / non-Player knockers get nothing. Physics and every other event are unchanged.
	if knocker and not quietKnock and typeof(knocker) == "Instance" and knocker:IsA("Player") then
		ItemHandler._knockSeq = (ItemHandler._knockSeq or 0) + 1
		ItemHandler._knockBoot = ItemHandler._knockBoot or os.time() -- changes if this script restarts, so clients can reset their window
		pcall(function() fxEvent:FireClient(knocker, "knockOK", model, ItemHandler._knockSeq, knocker.UserId, ItemHandler._knockBoot) end)
	end
	stats.hits += 1
	if ItemHandler.balloonPop and model:GetAttribute("SOPBalloons") then ItemHandler.balloonPop(model) end -- v114: every hit pops a balloon
	if ItemHandler.ghostOff and (model:GetAttribute("SOPGhostUntil") or 0) > 0 then ItemHandler.ghostOff(model) end -- v120: a hit shows a ghost
	if gummed and ItemHandler.gumHit then ItemHandler.gumHit(model) end -- v121: each hit wears the bubble down
	-- Batch 65: a big enemy hit flops the victim (ragdoll) — see ragdollBigHit above.
	pcall(ragdollBigHit, model, targetRoot, power, knocker, opts)
	return true
end
-- CANDIDATE (untested): item scoping for the "+knockback" confirmation. ItemHandler.push (the export blessing modules and other
-- generic callers use) behaves exactly as before and sends NO confirmation. ItemHandler.pushItem is the same push for the item-owned
-- servers (LabItemsServer, ItemsV2Server); direct calls made inside this script (the core items) confirm. Every deferred or re-entrant call
-- (Cuckoo/Stopwatch landing, Gramophone echo, parry, hex, spin, call-forward) passes quiet=true: origin is ambiguous there, so no pop.
ItemHandler.push = function(root, dir, power, lift, knocker, ignoreShield) return push(root, dir, power, lift, knocker, ignoreShield, true, nil, true) end
ItemHandler.pushItem = function(root, dir, power, lift, knocker, ignoreShield) return push(root, dir, power, lift, knocker, ignoreShield, false) end
local function opt123On()
	local v = RS:FindFirstChild("Options123Nov12")
	return v and v:IsA("BoolValue") and v.Value == true
end
-- Kept separate from generic push APIs so other item/blessing callers cannot accidentally opt in.
ItemHandler.pushOpt123 = function(root, dir, power, lift, knocker, id, source, ownerId, word, spin)
	if not opt123On() or (id ~= "BananaPeel" and id ~= "BubbleWand" and id ~= "Trampoline") then return false end
	return push(root, dir, power, lift, knocker, false, false, {
		id = id, source = source, ownerId = ownerId, word = word,
		spin = spin, hitstop = 5/60, moveLife = spin and 0.65 or 0.4,
        verticalOnly = id == "Trampoline" and dir.Magnitude < 0.01,
	})
end

-- ===== tools / uses =====
local function heldTool(model, id)
	for _, c in ipairs(model:GetChildren()) do
		if c:IsA("Tool") and Defs.idForTool(c) == id then return c end
	end
	return nil
end

local function consume(tool, def, delay)
	if not tool or (def.uses or 0) <= 0 then return end
	local left = (tool:GetAttribute("Uses") or def.uses) - 1
	tool:SetAttribute("Uses", math.max(0, left))
	if left <= 0 then
		tool:SetAttribute("UsedUp", true)
		local tok = (tool:GetAttribute("SOPConsumeTok") or 0) + 1 -- OFFLINE TRIAL (v723 fixes): a refund bumps this token and cancels the destroy
		tool:SetAttribute("SOPConsumeTok", tok)
		task.delay(delay or 0.35, function() if tool.Parent and tool:GetAttribute("SOPConsumeTok") == tok then tool:Destroy() end end)
	end
end

local function onCooldown(key, id, def)
	local t = lastUse[key] and lastUse[key][id]
	local cd = def.cooldown or 0.5
	-- v110: a player's client times its cooldown from when it SENT the last action; network jitter can bring the next
	-- one in a little early. Without a grace, holding the swing button (or quick slingshot shots) had about half the
	-- swings animate on screen but get refused here. A small grace (<= 0.12 s) fixes that; bots (keyed by their model)
	-- use the exact cooldown.
	local grace = (type(key) == "number") and math.min(0.12, cd * 0.25) or 0
	return t ~= nil and os.clock() - t < cd - grace
end
local function startCooldown(key, id, def, player, dur)
	lastUse[key] = lastUse[key] or {}
	local cd = def.cooldown or 0.5
	do -- v147 Cymbals: a RATTLED fighter's items take twice as long to recharge
		local pl = type(key) == "number" and Players:GetPlayerByUserId(key)
		local who = pl and pl.Character or (typeof(key) == "Instance" and key or nil)
		if who and (who:GetAttribute("SOPRattledUntil") or 0) > os.clock() then dur = math.max(dur or cd, cd) * 2 + 0.5 end
	end
	local coffee = false
	do -- v154 Coffee Mug: espresso, every item recharges twice as fast
		local pl = type(key) == "number" and Players:GetPlayerByUserId(key)
		local who = pl and pl.Character or (typeof(key) == "Instance" and key or nil)
		if who and (who:GetAttribute("SOPCoffeeUntil") or 0) > os.clock() then coffee = true end
	end
	if coffee then
		local full = math.max(cd, dur or 0) * 0.5
		lastUse[key][id] = os.clock() - cd + full
		if player then cooldownEvent:FireClient(player, id, full) end
		return
	end
	-- v108: dur (longer than the item's cooldown) holds it longer, e.g. a Boomerang can't be thrown again while it's still out
	lastUse[key][id] = os.clock() + math.max(0, (dur or cd) - cd)
	if player then cooldownEvent:FireClient(player, id, math.max(cd, dur or 0)) end
end

-- ===== bot animations (players animate themselves on their client; a bot's Animator replicates from here) =====
local botTracks = setmetatable({}, { __mode = "k" }) -- [model] = { [name] = track }
local function rigOf(hum) return (hum and hum.RigType == Enum.HumanoidRigType.R6) and "R6" or "R15" end
local function botAnim(model, name, stopName)
	if not name then return nil end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local idv = Defs.Anims[rigOf(hum)][name]
	if not idv then return nil end
	botTracks[model] = botTracks[model] or {}
	local tr = botTracks[model][name]
	if not tr then
		local a = Instance.new("Animation")
		a.AnimationId = idv
		local ok, t = pcall(function() return animator:LoadAnimation(a) end)
		if not ok then return nil end
		tr = t
		botTracks[model][name] = tr
	end
	if stopName and botTracks[model][stopName] then botTracks[model][stopName]:Stop(0.15) end
	tr:Play(0.1)
	return tr
end
local function botStopAll(model)
	local t = botTracks[model]
	if t then for _, tr in pairs(t) do pcall(function() tr:Stop(0.15) end) end end
end

-- ===== projectiles =====
local projFolder = Workspace:FindFirstChild("SOPProjectiles")
if not projFolder then projFolder = Instance.new("Folder") projFolder.Name = "SOPProjectiles" projFolder.Parent = Workspace end
local active = {}
local nextId = 0
local MAX_PER_SHOOTER = 6

-- OFFLINE TRIAL (Slam Hammer): a target clearly in the air above its own support when the slam lands is skipped.
-- Conservative by design: anything uncertain (no support found, steep surface, not in Jumping/Freefall state, standing) stays HITTABLE.
-- Measured per target at impact from live geometry (5 downward rays over the body footprint); never the attacker's plane.
local slamAirborne
do
local SLAM_FOOT = { {0,0}, {1.1,0}, {-1.1,0}, {0,1.1}, {0,-1.1} }
slamAirborne = function(e, clearance)
	local hum, root = e.hum, e.root
	if not hum or not root or not root.Parent or hum.Health <= 0 then return false end
	if hum.FloorMaterial ~= Enum.Material.Air then return false end -- standing on something: always hit
	local st = hum:GetState()
	if st ~= Enum.HumanoidStateType.Jumping and st ~= Enum.HumanoidStateType.Freefall then return false end -- transient FloorMaterial blips stay hittable
	local skip = { e.model, projFolder }
	for _, t in ipairs(CombatUtil.getTargets(nil)) do table.insert(skip, t.model) end -- never treat another fighter as the floor
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	params.IgnoreWater = true
	local stand = hum.HipHeight + root.Size.Y / 2
	local best
	for _, o in ipairs(SLAM_FOOT) do
		local r = Workspace:Raycast(root.Position + Vector3.new(o[1], 0, o[2]), Vector3.new(0, -(stand + clearance + 12), 0), params)
		if r and r.Instance and r.Instance.CanCollide and r.Normal.Y >= 0.5 then
			if not best or r.Position.Y > best then best = r.Position.Y end -- highest real support under the body
		end
	end
	if not best then return false end -- no usable support under the body: keep original behavior, still hittable
	return (root.Position.Y - best) > stand + clearance
end

end
-- OFFLINE TRIAL (Tide Wave): ONE shared crest manager. At most TIDE_MAX waves; one target query per ~0.05s tick shared by all waves;
-- the tick loop exists only while a wave is alive (<= ~9 ticks per wave), never a per-item per-frame loop. Wall-clock timing so the crest
-- radius follows the client ring tween (which also runs on wall time; the client does not pause tweens for Chronos's freeze).
local tideStart
do
local TIDE_MAX = 6
local tideCrests, tideRunning, tideGen, tideLast = {}, false, 0, nil
do
	local ev = game:GetService("ServerScriptService"):FindFirstChild("RoundStateEvent")
	if ev then ev.Event:Connect(function(s)
		if s == "RoundStart" or s == "Intermission" then tideGen += 1 table.clear(tideCrests) end
	end) end
end
local function tideRadius(c, t)
	local x = math.min(t / c.dur, 1)
	local R = (2 + (c.D1 - 2) * (1 - (1 - x) * (1 - x))) / 2 -- Quad-Out tween of the ring part's diameter, as the client draws it
	return math.min(R, c.range)
end
local function tideTick()
	local now = os.clock()
	local dtT = math.max(now - (tideLast or now), 0.05) -- real seconds since last tick (stalls widen the allowed move)
	tideLast = now
	local WC = rawget(_G, "SOPWorldClock")
	local targets = CombatUtil.getTargets(nil) -- the single shared query this tick
	for i = #tideCrests, 1, -1 do
		local c = tideCrests[i]
		local held = (WC and WC.heldSince and WC.heldSince(c.t0)) or 0
		local t = now - c.t0 - held -- WORLD time: a Chronos freeze pauses the crest like every other item timer
		-- Nov 5 merge: a crest caught by a freeze that began after it was thrown breaks (the client ring runs on wall time and would
		-- already be gone), so nobody gets washed by an invisible wave after time comes back. Chronos's own waves inside his freeze are unaffected.
		if c.gen ~= tideGen or not c.char.Parent or held > 0 then
			table.remove(tideCrests, i)
		else
			local R = tideRadius(c, t)
			for _, e in ipairs(targets) do
				if e.model ~= c.char then
					local p = e.root.Position
					local x1, z1 = p.X - c.origin.X, p.Z - c.origin.Z
					local dist = math.sqrt(x1 * x1 + z1 * z1)
					local lp = c.last[e.model]
					c.last[e.model] = { x1, z1 }
					-- SWEPT test on the straight segment last->now: it reached beyond the previous crest radius at some point and came within the current one
					-- (so going in and back out inside one tick still counts). A segment longer than 100 studs/s (teleport, warp, swap) is not a crossing.
					local ok = false
					if lp then
						local dx, dz = x1 - lp[1], z1 - lp[2]
						local len2 = dx * dx + dz * dz
						local u = len2 > 0 and math.clamp(-(lp[1] * dx + lp[2] * dz) / len2, 0, 1) or 0
						local cx, cz = lp[1] + dx * u, lp[2] + dz * u
						local dmin = math.sqrt(cx * cx + cz * cz)
						local dmax = math.max(dist, math.sqrt(lp[1] * lp[1] + lp[2] * lp[2]))
						ok = dmax > c.Rprev and dmin <= R and math.sqrt(len2) <= 100 * dtT + 1
					end
					if ok and not c.done[e.model] and c.nT < c.max and e.hum.Health > 0 and math.abs(p.Y - c.origin.Y) <= 7 then
						c.done[e.model] = true
						local hitPos = p + Vector3.new(0, 0.5, 0)
						if c.def.groundOnly and slamAirborne(e, c.def.airClear or 2.5) then -- hopped the crest: no slot used
						elseif CombatUtil.isProtected(e.model) or CombatUtil.barrierBlocks(e.model, c.origin) then -- Nov 12: a forward barrier facing the wave
							c.nT += 1
							if CombatUtil.barrierBlocks(e.model, c.origin) and CombatUtil.onBarrierBlock then pcall(CombatUtil.onBarrierBlock, e.model, c.knocker, c.def.knock, c.origin) end
							if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, e.model, c.knocker, c.def.knock, c.def.heavy == true) end
							fxEvent:FireAllClients("block", hitPos, e.model)
						else
							c.nT += 1
							push(e.root, dist > 0.1 and Vector3.new(x1, 0, z1) or c.look, c.def.knock, c.def.lift, c.knocker, nil, nil, nil, true)
							fxEvent:FireAllClients("hit", c.id, hitPos, e.model, c.userId, c.def.knock)
						end
					end
				end
			end
			c.Rprev = R
			if t >= c.dur or c.nT >= c.max then table.remove(tideCrests, i) end
		end
	end
end
local tidePending = 0
ItemHandler.tideReserve = function() -- called at swing start, BEFORE cooldown/consumption: refuse cleanly when the wave budget is full
	if #tideCrests + tidePending >= TIDE_MAX then return false end
	tidePending += 1
	return true
end
ItemHandler.tideRelease = function() tidePending = math.max(0, tidePending - 1) end
tideStart = function(def, char, origin, look, id, knocker, userId)
	local c = { def = def, char = char, origin = origin, look = look, id = id, knocker = knocker, userId = userId, t0 = os.clock(), dur = def.travelDur or 0.45,
		D1 = def.range * 2.2, range = def.range, max = def.maxTargets or 1, nT = 0, Rprev = 0, done = {}, last = {}, gen = tideGen }
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local p = e.root.Position
		c.last[e.model] = { p.X - origin.X, p.Z - origin.Z }
	end
	table.insert(tideCrests, c)
	if not tideRunning then
		tideRunning = true tideLast = os.clock()
		task.spawn(function()
			local acc = 0
			while #tideCrests > 0 do
				acc += RunService.Heartbeat:Wait()
				if acc >= 0.05 then acc = 0 local ok, err = pcall(tideTick) if not ok then warn("[ItemHandler] tide: " .. tostring(err)) table.clear(tideCrests) end end
			end
			tideRunning = false
		end)
	end
	return true
end

end
local function castParams(shooter)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { shooter, projFolder }
	p.IgnoreWater = true
	return p
end

-- a blast that pushes everyone in the radius away from pos (strongest at the centre). `owner` is left out (v200: nil = the owner too).
-- p = { blastRadius, blastMax, blastMin, lift }; fallbackDir = push direction for someone standing right on it
local function blast(itemId, p, pos, owner, knocker, ownerId, fallbackDir)
	local R = p.blastRadius or 10
	local hits = 0
	for _, e in ipairs(CombatUtil.inRadius(pos, owner, R + 1.5)) do
		local to = e.root.Position - pos
		local dist = to.Magnitude
		if CombatUtil.isProtected(e.model) or CombatUtil.barrierBlocks(e.model, pos) then -- Nov 12: a forward barrier facing the blast
			if CombatUtil.barrierBlocks(e.model, pos) and CombatUtil.onBarrierBlock then pcall(CombatUtil.onBarrierBlock, e.model, knocker, 60, pos) end
			if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, e.model, knocker, nil, true) end -- [ItemsV2] a blocked blast is heavy
			fxEvent:FireAllClients("block", e.root.Position, e.model)
		else
			local k = math.clamp(dist / R, 0, 1)
			local power = (p.blastMax or 55) + ((p.blastMin or 25) - (p.blastMax or 55)) * k
			local dir = Vector3.new(to.X, 0, to.Z)
			if dir.Magnitude < 0.3 then dir = fallbackDir or Vector3.new(1, 0, 0) end
			if push(e.root, dir, power, p.lift, knocker, nil, nil, nil, true) then
				if not CombatUtil.isSelfKnock(e.model, knocker) then hits += 1 end -- v200: catching yourself is no hit (no hitmarker)
				fxEvent:FireAllClients("hit", itemId, e.root.Position, e.model, ownerId, power)
			end
		end
	end
	fxEvent:FireAllClients("boom", itemId, pos, R, ownerId, hits)
	return hits
end
ItemHandler.blast = blast
local function explode(pr, pos)
	return blast(pr.def.id, pr.def.proj, pos, CombatUtil.blastEx(pr), pr.knocker, pr.ownerId, Ballistics.velocity(pr.v0, pr.def.proj.gravity, pr.t))
end
ItemHandler.explode = explode

-- Teleport Pearl: the thrower lands where the pearl hit (a little off the surface), if they are still in the fight.
local function teleportTo(pr, pos, normal, hitModel)
	local char = pr.shooter
	if not (char and char.Parent and isFighter(char)) then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local n = (typeof(normal) == "Vector3" and normal.Magnitude > 0.5) and normal.Unit or Vector3.new(0, 1, 0)
	local dest
	if hitModel then
		dest = pos + n * 2.5 + Vector3.new(0, 1.5, 0)
	elseif n.Y > 0.6 then
		dest = pos + Vector3.new(0, 3, 0) -- landed on top of something: stand on it
	else
		dest = pos + n * 2 + Vector3.new(0, 1, 0) -- hit a side or a ceiling: appear just off it
	end
	if dest.Y < WATER_Y + 2.5 then -- landed on the water surface: no teleport into a drowning
		fxEvent:FireAllClients("projEnd", 0, pos, n, "water")
		return
	end
	local from = root.Position
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	root.CFrame = CFrame.lookAt(dest, dest + look)
	root.AssemblyLinearVelocity = Vector3.zero
	char:SetAttribute("LastTeleport", os.clock())
	fxEvent:FireAllClients("warp", from, dest, char)
end
ItemHandler.teleportTo = teleportTo

-- ===== v111 batch E =====
-- Grappling Hook: the claw bites where it lands and reels its thrower in (up onto the top if it bit a pillar's side,
-- or right up next to a person it hooked). A hit on you mid-reel (or a bubble) takes over, like the Jump Pad.
local grapples = {} -- [char] = { bv, dest, untilT, speed }
ItemHandler.grapples = grapples
-- OFFLINE TRIAL (Hookshot): the reel anchors to the pillar part it bit (support-local), follows it while it sinks/tilts, lets go if it crumbles away
ItemHandler.hookAnchorBad = function(part)
	local m = part
	while m and m ~= Workspace do
		if m:GetAttribute("SOPCollapsed") then return true end -- already gone: the hook slips off (a merely CRUMBLING pillar still holds)
		m = m.Parent
	end
	return false
end
-- OFFLINE TRIAL (Swap Blaster): a swap only happens if BOTH landing spots are dry and the WHOLE BODY fits there (feet to head,
-- not only headroom). A refused swap simply does not swap, and the shooter keeps the charge (see ItemHandler.refundUse).
do
	local swapBox = OverlapParams.new()
	swapBox.RespectCanCollide = true
	local swapRay = RaycastParams.new()
	swapRay.FilterType = Enum.RaycastFilterType.Exclude
	swapRay.RespectCanCollide = true
	swapRay.IgnoreWater = true
	-- Nov 6 (task 2ceb7853): the LIVE water line. WATER_Y is the sea at the start; in a round the water rises with
	-- Arena.WaterController.KillPlane (RoundSystem moves it to the current level + 1), so the check reads that too.
	local function liveWaterY()
		local y = WATER_Y
		local arena = Workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		local kp = wc and wc:FindFirstChild("KillPlane")
		if kp and kp:IsA("BasePart") and kp.Position.Y > y then y = kp.Position.Y end
		return y
	end
	ItemHandler.liveWaterY = liveWaterY
	-- Nov 6: full-body clearance. The swap puts the arriving root 3 studs above p (feet at ~p.Y, head top at ~p.Y + 5.5)
	-- and keeps the arriving player's own facing, so the box is the whole R6 body (4 wide with the arms, ~1 deep, +margin)
	-- turned the way that player faces, and there has to be ground under the spot above the live water.
	function ItemHandler.swapSafe(myChar, theirChar, myPos, theirPos, myRot, theirRot)
		swapBox.FilterType = Enum.RaycastFilterType.Exclude
		swapBox.FilterDescendantsInstances = { myChar, theirChar }
		swapRay.FilterDescendantsInstances = { myChar, theirChar, projFolder }
		local waterY = liveWaterY()
		local function ok(p, rot)
			if p.Y < waterY + 3 then return false end -- nobody is swapped into or under the water
			local yaw = CFrame.new()
			if typeof(rot) == "CFrame" then
				local lv = rot.LookVector
				local flat = Vector3.new(lv.X, 0, lv.Z)
				if flat.Magnitude > 0.05 then yaw = CFrame.lookAt(Vector3.zero, flat.Unit) end
			end
			local parts = Workspace:GetPartBoundsInBox(CFrame.new(p + Vector3.new(0, 2.775, 0)) * yaw, Vector3.new(4.2, 5.35, 2.2), swapBox)
			if #parts > 0 then return false end
			-- ground under the spot (not open air over the water)
			local hit = Workspace:Raycast(p + Vector3.new(0, 0.5, 0), Vector3.new(0, -60, 0), swapRay)
			if not hit or hit.Position.Y < waterY + 1 then return false end
			return true
		end
		-- I land at theirPos with my facing; they land at myPos with theirs
		return ok(theirPos, myRot) and ok(myPos, theirRot)
	end
end
local function grappleTo(pr, pos, normal, hitModel, hitPart)
	local char = pr.shooter
	if not (char and char.Parent and isFighter(char)) then return false end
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
		params.FilterDescendantsInstances = { char, projFolder }
		params.IgnoreWater = true
		local climb = p.climb or 14
		local res = Workspace:Raycast(pos - n * 2.5 + Vector3.new(0, climb, 0), Vector3.new(0, -climb - 3, 0), params)
		if res and res.Normal.Y > 0.6 then dest = res.Position + Vector3.new(0, 3.5, 0)
		else dest = pos + n * 2.5 + Vector3.new(0, 1, 0) end
	end
	if dest.Y < WATER_Y + 3 then return false end
	local anchor, anchorLocal
	if not hitModel and hitPart and hitPart:IsA("BasePart") and not hitPart:IsDescendantOf(char) then
		if ItemHandler.hookAnchorBad(hitPart) then return false end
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
	fxEvent:FireAllClients("grapple", char, dest, pos, dur)
	return true
end
ItemHandler.grappleTo = grappleTo
RunService.Heartbeat:Connect(function()
	if next(grapples) == nil then return end
	local now = os.clock()
	for char, g in pairs(grapples) do
		local root = char.Parent and char:FindFirstChild("HumanoidRootPart")
		local lostAnchor = false
		local hum = char.Parent and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then lostAnchor = true end -- a downed player is not dragged on by the hook
		if root and g.anchor and not lostAnchor then -- follow the pillar it bit; let go if that pillar is gone, tilted over, or the new anchor point is in the water
			local pt = g.anchor
			if pt.Parent and pt:IsDescendantOf(Workspace) and pt.CFrame.UpVector.Y > 0.5 and not ItemHandler.hookAnchorBad(pt) then
				local nd = pt.CFrame:PointToWorldSpace(g.anchorLocal)
				if nd.Y >= WATER_Y + 3 and nd.X == nd.X and nd.Y == nd.Y and nd.Z == nd.Z then g.dest = nd else lostAnchor = true end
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
					Debris:AddItem(hop, 0.12)
				end
			end
			grapples[char] = nil
		else
			-- ease in over the last few studs
			g.bv.Velocity = to.Unit * math.min(g.speed, to.Magnitude * 6 + 10)
		end
	end
end)

-- Gravity Bomb: where it lands a little black hole pulls everyone around it in for a moment, then pops them all out.
local wells = {} -- { pos, untilT, R, speed, pr, bvs = {[root] = bv} }
ItemHandler.wells = wells
local function gravityWell(pr, pos)
	local p = pr.def.proj
	local spot = (pos.Y < WATER_Y + 1) and Vector3.new(pos.X, WATER_Y + 1, pos.Z) or pos
	table.insert(wells, { pos = spot, untilT = os.clock() + (p.pullTime or 1.1), R = p.pullRadius or 16, speed = p.pullSpeed or 22, pr = pr, bvs = {} })
	fxEvent:FireAllClients("gravity", pr.def.id, spot, p.pullRadius or 16, p.pullTime or 1.1)
end
RunService.Heartbeat:Connect(function()
	if #wells == 0 then return end
	local now = os.clock()
	for i = #wells, 1, -1 do
		local w = wells[i]
		local ok, err = pcall(function()
			local pr = w.pr
			if now >= w.untilT then
				table.remove(wells, i)
				for r, bv in pairs(w.bvs) do if bv.Parent then bv:Destroy() end end
				blast(pr.def.id, pr.def.proj, w.pos, CombatUtil.blastEx(pr), pr.knocker, pr.ownerId)
				return
			end
			local seen = {}
			for _, e in ipairs(CombatUtil.inRadius(w.pos, CombatUtil.blastEx(pr), w.R)) do
				local to = w.pos - e.root.Position
				local f = Vector3.new(to.X, 0, to.Z)
				if not CombatUtil.isProtected(e.model) and math.abs(to.Y) < 12 and f.Magnitude > 1.2 then
					seen[e.root] = true
					local bv = w.bvs[e.root]
					if not (bv and bv.Parent) then
						if e.root:FindFirstChild("SOPItemKnock") or e.root:FindFirstChild("SOPGrapple") then continue end -- a knock already moving them wins
						bv = Instance.new("BodyVelocity")
						bv.Name = "SOPGravPull"
						bv.MaxForce = Vector3.new(1e5, 0, 1e5)
						bv.P = 3000
						bv.Parent = e.root
						w.bvs[e.root] = bv
						if pr.knocker then KnockTag:tag(e.model, pr.knocker) end
					end
					local k = math.clamp(f.Magnitude / w.R, 0, 1)
					bv.Velocity = f.Unit * w.speed * (0.55 + 0.45 * (1 - k))
				end
			end
			for r, bv in pairs(w.bvs) do -- left the pull (or reached the middle): let go
				if not seen[r] then if bv.Parent then bv:Destroy() end w.bvs[r] = nil end
			end
		end)
		if not ok then
			warn("[ItemHandler] gravity well: " .. tostring(err))
			if wells[i] == w then table.remove(wells, i) end
			for _, bv in pairs(w.bvs) do pcall(function() bv:Destroy() end) end
		end
	end
end)

-- Bubble Wand: a slow floaty bubble. Whoever it catches is trapped inside, floats up a little and drifts the way the
-- bubble was going for a couple of seconds (helpless), then it pops. Any hit (or their own Grappling Hook) pops it early.
local function bubbleTrap(pr, model, root, vel)
	local p = pr.def.proj
	for _, nm in ipairs({ "SOPBubble", "SOPItemKnock", "SOPGravPull" }) do
		local old = root:FindFirstChild(nm)
		if old then old:Destroy() end
	end
	local oldBall = model:FindFirstChild("SOPBubbleBall")
	if oldBall then oldBall:Destroy() end
	if pr.knocker then KnockTag:tag(model, pr.knocker) end
	local drift = Vector3.new(vel.X, 0, vel.Z)
	drift = drift.Magnitude > 0.1 and drift.Unit or Vector3.new(0, 0, -1)
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPBubble"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Velocity = drift * (p.drift or 7) + Vector3.new(0, p.rise or 7, 0)
	bv.Parent = root
	local ball = Instance.new("Part")
	ball.Name = "SOPBubbleBall"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(7, 7, 7)
	ball.Material = Enum.Material.Glass
	ball.Color = Color3.fromRGB(190, 240, 255)
	ball.Transparency = 0.65
	ball.Reflectance = 0.25
	ball.CanCollide = false ball.CanQuery = false ball.CanTouch = false ball.Massless = true ball.CastShadow = false
	ball.CFrame = root.CFrame
	local wc = Instance.new("WeldConstraint")
	wc.Part0 = ball wc.Part1 = root wc.Parent = ball
	ball.Parent = model
	local dur = p.trapTime or 2.2
	local popped = false
	local function pop()
		if popped then return end
		popped = true
		if bv.Parent then bv:Destroy() end
		local at = ball.Parent and ball.Position or root.Position
		if ball.Parent then ball:Destroy() end
		if model.Parent then model:SetAttribute("Bubbled", nil) end
		fxEvent:FireAllClients("bubblePop", at, model)
	end
	bv.Destroying:Connect(pop)
	model:SetAttribute("Bubbled", true)
	fxEvent:FireAllClients("bubble", model, dur)
	task.delay(p.riseTime or 0.45, function() if bv.Parent then bv.Velocity = drift * (p.drift or 7) + Vector3.new(0, 0.6, 0) end end)
	task.delay(dur, pop)
	Debris:AddItem(ball, dur + 1)
end
ItemHandler.bubbleTrap = bubbleTrap

-- Wind Fan: switch it on and a gust blows out of it for a couple of seconds: everyone in front of you (a cone) is pushed
-- away in small steady pulses. You aim it by turning (a player's own screen turns them with the camera while it blows).
local gustTok = setmetatable({}, { __mode = "k" })
local function gust(char, root, tool, def, knocker, ownerId, fixedLook)
	local tok = {}
	gustTok[char] = tok
	fxEvent:FireAllClients("gust", def.id, char, def.duration, def.range)
	task.spawn(function()
		local t0 = os.clock()
		local hitOnce = {}
		while os.clock() - t0 < def.duration and gustTok[char] == tok do
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not (char.Parent and root.Parent and hum and hum.Health > 0 and tool.Parent == char and isFighter(char)) then break end
			local look = fixedLook or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if look.Magnitude > 0.1 then
				look = look.Unit
				for _, e in ipairs(CombatUtil.inRadius(root.Position, char, def.range + 1.5)) do
					local to = e.root.Position - root.Position
					local f = Vector3.new(to.X, 0, to.Z)
					if f.Magnitude > 0.3 and f.Unit:Dot(look) >= def.coneDot and math.abs(to.Y) < 9 then
						if CombatUtil.isProtected(e.model) then
							if not hitOnce[e.model] then hitOnce[e.model] = true fxEvent:FireAllClients("block", e.root.Position, e.model) end
						else
							local k = math.clamp(f.Magnitude / def.range, 0, 1)
							local power = def.gustMax + (def.gustMin - def.gustMax) * k
							if push(e.root, look:Lerp(f.Unit, 0.35), power, def.lift, knocker, nil, nil, nil, true) and not hitOnce[e.model] then
								hitOnce[e.model] = true
								fxEvent:FireAllClients("hit", def.id, e.root.Position, e.model, ownerId, power)
							end
						end
					end
				end
			end
			task.wait(def.pulse or 0.45)
		end
		if gustTok[char] == tok then gustTok[char] = nil end
		fxEvent:FireAllClients("gustEnd", def.id, char)
	end)
end
ItemHandler.gust = gust

-- ===== v112 batch E2 =====
-- Mirror Shield: raised for a few seconds, shots that hit you from the FRONT bounce straight back at whoever fired them
-- (now they're yours). Melee still hits; a Boomerang or a grapple claw isn't reflected.
local function mirrorReflect(pr, model, pos)
	if (model:GetAttribute("MirrorUntil") or 0) <= os.clock() then return false end
	local def = pr.def
	if def.proj.path == "boomerang" or def.proj.onHit == "grapple" then return false end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local vel = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t)
	local inc = Vector3.new(-vel.X, 0, -vel.Z)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if inc.Magnitude < 0.1 or look.Magnitude < 0.1 or inc.Unit:Dot(look.Unit) < 0.2 then return false end
	local sr = pr.shooter and pr.shooter.Parent and pr.shooter:FindFirstChild("HumanoidRootPart")
	local from = pos + inc.Unit * 2.5 + Vector3.new(0, 0.5, 0)
	local dir
	if sr and (sr.Position - from).Magnitude < 160 then
		local sp = Ballistics.speedFor(def.proj, pr.charge)
		dir = Ballistics.solve(from, sr.Position + Vector3.new(0, 0.5, 0), sp, def.proj.gravity)
	end
	dir = dir or (-vel).Unit
	local holder = Players:GetPlayerFromCharacter(model)
	fxEvent:FireAllClients("projEnd", pr.id, pos, Vector3.new(0, 1, 0), "reflect", model)
	fxEvent:FireAllClients("reflect", pos, model)
	ItemHandler._launch(def, model, holder or model, holder and holder.UserId or 0, from, dir, pr.charge, 0)
	return true
end
ItemHandler.mirrorReflect = mirrorReflect
local mirrorTok = setmetatable({}, { __mode = "k" })
local function mirrorUp(char, def)
	local tok = {}
	mirrorTok[char] = tok
	char:SetAttribute("MirrorUntil", os.clock() + def.duration)
	fxEvent:FireAllClients("mirror", char, def.duration)
	task.delay(def.duration, function()
		if mirrorTok[char] == tok and char.Parent then char:SetAttribute("MirrorUntil", nil) end
	end)
end

-- Portal Pads: each throw opens a portal where it lands (blue, then orange). Step into one, come out of the other.
-- Anyone can use them (yes, your enemies too). They close after a while.
local portals = {} -- [owner] = { entry, entry }
local function portalModel(color, cf)
	local assets = ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("PortalPad")
	local m
	if tpl then
		m = tpl:Clone()
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false
				if d.Name == "PortalPad_Ring" then d.Color = color end
			end
		end
		m:PivotTo(cf)
	else
		m = Instance.new("Model")
		local d = Instance.new("Part")
		d.Name = "PortalPad_Ring" d.Shape = Enum.PartType.Cylinder d.Size = Vector3.new(0.3, 2.4, 2.4)
		d.Material = Enum.Material.Neon d.Color = color d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false
		d.CFrame = cf * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90))
		d.Parent = m
	end
	m.Name = "SOPPortal"
	m.Parent = Workspace:FindFirstChild("SOPPlaced") or Workspace
	return m
end
local function openPortal(pr, pos)
	local owner = pr.shooter
	local p = pr.def.proj
	local mine = portals[owner] or {}
	for i = #mine, 1, -1 do if mine[i].dead then table.remove(mine, i) end end
	if #mine >= 2 then -- a new pair starts: the old two close
		for _, e in ipairs(mine) do e.dead = true if e.model.Parent then e.model:Destroy() end end
		mine = {}
	end
	local blue = #mine == 0
	local color = blue and Color3.fromRGB(70, 160, 255) or Color3.fromRGB(255, 150, 40)
	local m = portalModel(color, CFrame.new(pos))
	local e = { kind = "portal", model = m, owner = owner, knocker = pr.knocker, ownerId = pr.ownerId, pos = pos, t0 = os.clock(),
		def = pr.def, cool = {}, color = color }
	table.insert(mine, e)
	portals[owner] = mine
	if #mine == 2 then mine[1].link = mine[2] mine[2].link = mine[1] mine[1].t0 = os.clock() end -- the pair's clock starts now
	table.insert(ItemHandler.placed, e) -- (the placed list is declared further down)
	fxEvent:FireAllClients("portal", pr.def.id, pos, m, blue and "blue" or "orange", (#mine == 2) and mine[1].pos or nil)
	return e
end
ItemHandler.portals = portals
local function portalLand(pr, pos, normal, hitModel)
	local n = (typeof(normal) == "Vector3") and normal or Vector3.new(0, 1, 0)
	local spot = nil
	if n.Y > 0.6 and not hitModel then
		spot = pos
	else
		-- hit a person or a wall: open it on the ground just below / in front, if there is ground
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ex = { projFolder, Workspace:FindFirstChild("SOPPlaced") }
		if hitModel then table.insert(ex, hitModel) end
		if pr.shooter then table.insert(ex, pr.shooter) end
		params.FilterDescendantsInstances = ex
		params.IgnoreWater = true
		local res = Workspace:Raycast(pos + n * 1.5 + Vector3.new(0, 2, 0), Vector3.new(0, -10, 0), params)
		if res and res.Normal.Y > 0.6 then spot = res.Position end
	end
	if not spot or spot.Y < WATER_Y + 0.5 then
		local pl = pr.ownerId ~= 0 and Players:GetPlayerByUserId(pr.ownerId)
		if pl then fxEvent:FireClient(pl, "miss", pr.def.id, "A portal needs ground") end
		return false
	end
	openPortal(pr, spot)
	return true
end

-- Lightning Staff: a bolt strikes who you point at (no travel time) and JUMPS to up to 2 more people standing close to
-- them, weaker each jump. Each one is pushed away from where the bolt came from.
local function zapChain(char, origin, first, def, knocker, ownerId)
	local pts = { origin }
	local hit = { [char] = true }
	local cur = first
	local from = origin
	local n = 0
	while cur and n < (def.chain or 3) do
		n += 1
		hit[cur.model] = true
		table.insert(pts, cur.root.Position)
		if CombatUtil.isProtected(cur.model) then
			fxEvent:FireAllClients("block", cur.root.Position, cur.model)
		else
			local power = (def.zapPower or { 30, 22, 16 })[n] or 14
			if (cur.model:GetAttribute("SOPWetUntil") or 0) > os.clock() then power *= 1.5 end -- v128: lightning + water
			local d = cur.root.Position - from
			push(cur.root, Vector3.new(d.X, 0, d.Z), power, def.lift or 0.4, knocker, nil, nil, nil, true)
			fxEvent:FireAllClients("hit", def.id, cur.root.Position, cur.model, ownerId, power)
		end
		from = cur.root.Position
		local best, bd = nil, def.chainRange or 14
		for _, e in ipairs(CombatUtil.inRadius(from, char, def.chainRange or 14)) do
			if not hit[e.model] then
				local dd = (e.root.Position - from).Magnitude
				if dd < bd then best, bd = e, dd end
			end
		end
		cur = best
	end
	fxEvent:FireAllClients("zap", def.id, pts, char)
	return n
end

-- Magnet: point it at someone: they get yanked a little toward you AND the item they're holding flies into your
-- backpack (if they hold nothing, a random one from their backpack).
local function itemTools(container)
	local out = {}
	if not container then return out end
	for _, c in ipairs(container:GetChildren()) do
		if c:IsA("Tool") and Defs.idForTool(c) and not c:GetAttribute("UsedUp") then table.insert(out, c) end
	end
	return out
end
local function backpackFor(model, create)
	local pl = Players:GetPlayerFromCharacter(model)
	if pl then return pl:FindFirstChildOfClass("Backpack") end
	local mod = SSS:FindFirstChild("BotBackpack")
	if not mod then return nil end
	local ok, BB = pcall(require, mod)
	return ok and BB and BB.get and BB.get(model, create) or nil
end
local function magnetSteal(char, victim)
	local held = itemTools(victim)[1]
	if not held then
		local list = itemTools(backpackFor(victim, false))
		if #list > 0 then held = list[math.random(1, #list)] end
	end
	if not held then return nil end
	local id = Defs.idForTool(held)
	local dest = backpackFor(char, true)
	held.Parent = dest or char
	return id
end
ItemHandler.magnetSteal = magnetSteal

-- ===== v113 batch F1 =====
-- Lasso: rope someone and for a couple of seconds they're on a LEASH: if they're farther than the rope from you they're
-- dragged back toward you (so walk away and they come with you). Any hit on either end doesn't cut it; the clock does.
local lassos = {} -- [victim] = { caster, untilT, L, knocker, bv }
ItemHandler.lassos = lassos
local function lassoOn(pr, victim)
	local caster = pr.shooter
	if not (caster and caster.Parent) then return false end
	local old = lassos[victim]
	if old and old.bv and old.bv.Parent then old.bv:Destroy() end
	local p = pr.def.proj
	lassos[victim] = { caster = caster, untilT = os.clock() + (p.leashTime or 2.2), L = p.leash or 12, knocker = pr.knocker, maxPull = p.maxPull or 34 }
	if pr.knocker then KnockTag:tag(victim, pr.knocker) end
	fxEvent:FireAllClients("lasso", pr.def.id, caster, victim, p.leashTime or 2.2)
	return true
end
RunService.Heartbeat:Connect(function()
	if next(lassos) == nil then return end
	local now = os.clock()
	for victim, l in pairs(lassos) do
		local vr = victim.Parent and victim:FindFirstChild("HumanoidRootPart")
		local cr = l.caster.Parent and l.caster:FindFirstChild("HumanoidRootPart")
		local vh = victim:FindFirstChildOfClass("Humanoid")
		local ch = l.caster:FindFirstChildOfClass("Humanoid")
		if not (vr and cr and vh and ch and vh.Health > 0 and ch.Health > 0) or now > l.untilT or CombatUtil.isProtected(victim) then
			if l.bv and l.bv.Parent then l.bv:Destroy() end
			lassos[victim] = nil
			fxEvent:FireAllClients("lassoEnd", l.caster, victim)
		else
			local d = cr.Position - vr.Position
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude > l.L and not vr:FindFirstChild("SOPItemKnock") then
				if not (l.bv and l.bv.Parent) then
					l.bv = Instance.new("BodyVelocity")
					l.bv.Name = "SOPLasso"
					l.bv.MaxForce = Vector3.new(1e5, 0, 1e5)
					l.bv.P = 3000
					l.bv.Parent = vr
				end
				l.bv.Velocity = f.Unit * math.clamp((f.Magnitude - l.L) * 5, 8, l.maxPull)
			elseif l.bv and l.bv.Parent then
				l.bv:Destroy()
				l.bv = nil
			end
		end
	end
end)

-- Shrink Ray: zap someone small for a few seconds: tiny (harder to hit) but every push sends them 1.5x as far.
local shrinkTok = setmetatable({}, { __mode = "k" })
local function shrinkOn(model, def)
	if model:GetAttribute("SOPGrowFrom") then -- v125: a giant (Super Mushroom) can't be shrunk
		local r = model:FindFirstChild("HumanoidRootPart")
		fxEvent:FireAllClients("block", r and r.Position or Vector3.zero, model)
		return
	end
	local tok = {}
	local prev = shrinkTok[model]
	shrinkTok[model] = tok
	model:SetAttribute("SOPKnockVuln", def.vuln or 1.5)
	model:SetAttribute("SOPKnockVulnUntil", os.clock() + (def.duration or 6))
	if not prev then
		local okS, sc = pcall(function() return model:GetScale() end)
		model:SetAttribute("SOPShrinkFrom", okS and sc or 1)
		ItemHandler.scaleChar(model, (okS and sc or 1) * (def.scale or 0.55))
	end
	fxEvent:FireAllClients("shrink", model, def.duration or 6)
	task.delay(def.duration or 6, function()
		if shrinkTok[model] ~= tok then return end
		shrinkTok[model] = nil
		if not model.Parent then return end
		model:SetAttribute("SOPKnockVuln", nil)
		model:SetAttribute("SOPKnockVulnUntil", nil)
		local from = model:GetAttribute("SOPShrinkFrom") or 1
		model:SetAttribute("SOPShrinkFrom", nil)
		ItemHandler.scaleChar(model, from)
		fxEvent:FireAllClients("unshrink", model)
	end)
end
ItemHandler.shrinkOn = shrinkOn

-- Glue Bomb: splats a puddle of glue; anyone standing in it is slowed to 40% and can't jump while they're in it.
local glues = {} -- { pos, R, untilT, owner, knocker }
ItemHandler.glues = glues
local glueAcc = 0
local function glueSplat(pr, pos)
	local p = pr.def.proj
	local spot = pos
	if spot.Y < WATER_Y + 0.5 then return end -- a splash, nothing sticks to water
	table.insert(glues, { pos = spot, R = p.glueRadius or 6, untilT = os.clock() + (p.glueTime or 6), owner = pr.shooter, knocker = pr.knocker, def = pr.def,
		t0 = os.clock(), selfLeaveR = (p.glueRadius or 6) + 1.5 }) -- v200: t0/selfLeaveR = the self-affect grace
	fxEvent:FireAllClients("glue", pr.def.id, spot, p.glueRadius or 6, p.glueTime or 6)
end
RunService.Heartbeat:Connect(function(dt)
	glueAcc += dt
	if glueAcc < 0.15 or #glues == 0 then return end
	glueAcc = 0
	local now = os.clock()
	for i = #glues, 1, -1 do
		local g = glues[i]
		if now > g.untilT then
			table.remove(glues, i)
		else
			local ok = pcall(function()
				for _, e in ipairs(CombatUtil.inRadius(g.pos, CombatUtil.selfEx(g), g.R + 2)) do
					local d = e.root.Position - g.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= g.R and d.Y > -1 and d.Y < 4.5 and not CombatUtil.isProtected(e.model) then
						local first = not e.model:GetAttribute("SOPGlued")
						CombatUtil.setMod(e.hum, "item_glue", { mult = g.def.proj.glueSlow or 0.4, noJump = true }, 0.35)
						e.model:SetAttribute("SOPGlued", now)
						if first and g.knocker then KnockTag:tag(e.model, g.knocker) end
					elseif e.model:GetAttribute("SOPGlued") and now - e.model:GetAttribute("SOPGlued") > 0.4 then
						e.model:SetAttribute("SOPGlued", nil)
					end
				end
			end)
			if not ok then table.remove(glues, i) end
		end
	end
end)

-- Thunder Drum: BOOM: a shockwave around you stuns everyone close for a moment and knocks them back a little.
local function drumPulse(char, root, def, knocker, ownerId)
	local hits = 0
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, def.radius + 1.5)) do
		local to = e.root.Position - root.Position
		local f = Vector3.new(to.X, 0, to.Z)
		if f.Magnitude <= def.radius and math.abs(to.Y) < 8 then
			if CombatUtil.isProtected(e.model) then
				fxEvent:FireAllClients("block", e.root.Position, e.model)
			else
				if push(e.root, f.Magnitude > 0.3 and f or root.CFrame.LookVector, def.knock or 16, def.lift or 0.5, knocker) then
					local wet = (e.model:GetAttribute("SOPWetUntil") or 0) > os.clock() -- v128: soaked = stunned twice as long
					CombatUtil.setMod(e.hum, "item_drum", { freeze = true, noJump = true }, (def.stun or 0.8) * (wet and 2 or 1))
					fxEvent:FireAllClients("hit", def.id, e.root.Position, e.model, ownerId, def.knock or 16)
					hits += 1
				end
			end
		end
	end
	fxEvent:FireAllClients("drum", def.id, char, root.Position, def.radius)
	return hits
end

-- Frying Pan: holding it (equipped) blocks direct shots that come from the front half
local function panBlocks(model, root, vel)
	local holds = false
	for _, c in ipairs(model:GetChildren()) do
		if c:IsA("Tool") then
			local d = Defs.Items[Defs.idForTool(c) or ""]
			if d and d.blocksFront and not c:GetAttribute("UsedUp") then holds = true break end
		end
	end
	if (model:GetAttribute("SOPUmbrellaUntil") or 0) > os.clock() then holds = true end -- v121: an open Umbrella
	if not holds then return false end
	local inc = Vector3.new(-vel.X, 0, -vel.Z) -- from the target toward where the shot came from
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if inc.Magnitude < 0.1 or look.Magnitude < 0.1 then return false end
	return inc.Unit:Dot(look.Unit) > 0.25
end
ItemHandler.panBlocks = panBlocks

-- v104 Smoke Bomb clouds: fighters inside are marked (InSmokeUntil) so bots know they can't see; clients draw the cloud
local smokes = {}
ItemHandler.smokes = smokes
local smokeAcc = 0
RunService.Heartbeat:Connect(function(dt)
	smokeAcc += dt
	if smokeAcc < 0.2 or #smokes == 0 then return end
	smokeAcc = 0
	local now = os.clock()
	for i = #smokes, 1, -1 do
		local s = smokes[i]
		if now > s.untilT then
			table.remove(smokes, i)
		else
			local ok = pcall(function()
				for _, e in ipairs(CombatUtil.inRadius(s.pos, nil, s.radius)) do e.model:SetAttribute("InSmokeUntil", now + 0.35) end
			end)
			if not ok then table.remove(smokes, i) end
		end
	end
end)

local function onProjectileHit(pr, result)
	local def = pr.def
	local pos = result.Position
	local model = fighterOf(result.Instance)
	local onHit = def.proj.onHit or "push"
	local hitChar = model and model ~= pr.shooter and isFighter(model)
	if onHit == "hookshot" then onHit = hitChar and "hook" or "grapple" end -- [ItemsV2] Hookshot: a fighter = yank them, the world = reel in
	local sneaky = onHit == "paper" -- v134 Paper Airplane: sneaks past mirrors and nets
	if hitChar and not sneaky and mirrorReflect(pr, model, pos) then return end -- v112 Mirror Shield
	if hitChar and not sneaky and ItemHandler.netCatch and ItemHandler.netCatch(pr, model, pos) then return end -- v132 Fishing Net
	if not hitChar and result.Instance and ItemHandler.decoyHit then ItemHandler.decoyHit(result.Instance, pr) end -- [v363] Mirror Decoy: a shot that hits the copy pops it
	if onHit == "jelly" or onHit == "decoy" then -- [v363] Jelly Wall / Mirror Decoy: what it becomes where it lands (on a person: at their feet)
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		local v = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t) or Vector3.new(0, 0, -1)
		if onHit == "jelly" then ItemHandler.jellyWall(pr, spot, v) else ItemHandler.mirrorDecoy(pr, spot, v) end
		return
	end
	if onHit == "kernels" then -- v197 Corn: it lands (on a person: at their feet) and the kernels start popping
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		if spot.Y < WATER_Y + 0.5 then return end -- into the water: fizzled
		if ItemHandler.cornPop then ItemHandler.cornPop(pr, spot) end
		return
	end
	if onHit == "mine" then -- v139 Bomb Bag: it lands and sits there as a land mine (on a person: at their feet)
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		if spot.Y < WATER_Y + 0.5 then return end -- into the water: fizzled
		ItemHandler.mineAt(pr, spot)
		return
	end
	if onHit == "peel" or onHit == "padland" then -- v329 thrown Banana Peel / Launch Pad
		-- the peel hitting a person = a SMALL knock the way it flew, and it is used up; anything else (a miss, or the pad hitting
		-- anyone) = it lands and is set down there as the normal big trap / pad (ItemHandler._thrownLand, below place())
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		if hitChar and onHit == "peel" then
			if pr.tpl then pr.tpl:Destroy() pr.tpl = nil end
			local r = model:FindFirstChild("HumanoidRootPart")
			local v = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t) or Vector3.new(0, 0, -1)
			local flat = Vector3.new(v.X, 0, v.Z)
			if flat.Magnitude < 0.1 and r then flat = Vector3.new(r.Position.X - pr.origin.X, 0, r.Position.Z - pr.origin.Z) end
			if r and flat.Magnitude > 0.05 then
				if opt123On() then
					ItemHandler.pushOpt123(r, flat.Unit, def.proj.knock or 14, def.proj.lift or 0.2,
						pr.knocker, "BananaPeel", pos - v.Unit * 4, pr.ownerId, nil, false)
				elseif push(r, flat.Unit, def.proj.knock or 14, def.proj.lift or 0.2, pr.knocker) then
					fxEvent:FireAllClients("hit", def.id, r.Position, model, pr.ownerId, def.proj.knock or 14)
				end
			end
			return
		end
		if ItemHandler._thrownLand then ItemHandler._thrownLand(pr, pos, result.Normal, hitChar and model or nil) end
		return
	end
	if onHit == "paper" then -- v134 Paper Airplane: nudges whoever it hits (Shield or not) and flies on through them
		if not hitChar then
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
			return
		end
		local v = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t) or Vector3.new(0, 0, -1)
		local r = model:FindFirstChild("HumanoidRootPart")
		local kn = def.proj.knockMin + (def.proj.knockMax - def.proj.knockMin) * (pr.charge or 0.5)
		if r and push(r, Vector3.new(v.X, 0, v.Z), kn, def.proj.lift or 0.3, pr.knocker, true, nil, nil, true) then
			fxEvent:FireAllClients("hit", def.id, r.Position, model, pr.ownerId, kn)
		end
		pr.pierceLeft = (pr.pierceLeft or def.proj.pierce or 4) - 1
		if pr.pierceLeft <= 0 then
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			return
		end
		local ex = pr.params.FilterDescendantsInstances
		table.insert(ex, model)
		pr.params.FilterDescendantsInstances = ex
		return true -- flies on through them
	end
	if onHit == "swapshot" or onHit == "freezebolt" then -- [v360] Swap Blaster orb / Freeze Ray bolt: aimed shots, no lock-on (it has to HIT)
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		if not hitChar then return end
		local r = model:FindFirstChild("HumanoidRootPart")
		if not r then return end
		if CombatUtil.isProtected(model) then
			fxEvent:FireAllClients("block", r.Position, model)
			return
		end
		if onHit == "freezebolt" then
			if ItemHandler.freezeOn(model, def) == "grace" then
				ItemHandler.refundUse(pr.shooter, pr.def, "Ice still cracking - shot saved!", pr.gen) -- v732: a grace-blocked freeze keeps its charge (same refusal shape as Bolas)
			else
				if pr.knocker then KnockTag:tag(model, pr.knocker) end
				stats.hits += 1
			end
			return
		end
		local me = pr.shooter
		local myRoot = me and me.Parent and me:FindFirstChild("HumanoidRootPart")
		if not myRoot or not isFighter(me) then return end
		-- v108 rule kept: never swap with someone already falling away below you (that only trades places with a KO)
		if r.Position.Y - myRoot.Position.Y < -10 and r.AssemblyLinearVelocity.Y < -20 then return end
		local myCF, theirCF = myRoot.CFrame, r.CFrame
		local myPos, theirPos = myCF.Position, theirCF.Position
		if not ItemHandler.swapSafe(me, model, myPos, theirPos, myCF.Rotation, theirCF.Rotation) then
			fxEvent:FireAllClients("block", r.Position, model)
			ItemHandler.refundUse(me, pr.def, "No room there - shot saved!", pr.gen) -- OFFLINE TRIAL: a cancelled swap keeps its charge
			return
		end
		myRoot.CFrame = CFrame.new(theirPos + Vector3.new(0, 3, 0)) * myCF.Rotation
		r.CFrame = CFrame.new(myPos + Vector3.new(0, 3, 0)) * theirCF.Rotation
		myRoot.AssemblyLinearVelocity = Vector3.zero
		r.AssemblyLinearVelocity = Vector3.zero
		if pr.knocker then KnockTag:tag(model, pr.knocker) end -- swapping someone onto a crumbling pillar counts as your knock
		fxEvent:FireAllClients("swap", myPos, theirPos, me, model)
		stats.hits += 1
		return
	end
	if onHit == "starburst" then -- [v362] Firework Rocket: a hit (or the world) = the 5-arm star burst right there
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local burstAt = pos
		local vr = hitChar and model and model:FindFirstChild("HumanoidRootPart")
		if vr then burstAt = vr.Position end -- a direct hit: the star blooms on the person hit
		ItemHandler.starBurst(pr, burstAt, hitChar and model or nil)
		return
	end
	if onHit == "ricochet" then -- [v362] Rubber Ball: the world = bounce on (up to 3 times); a person = the hit, harder per bounce
		if not hitChar then
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
			ItemHandler.ballBounce(pr, pos, result.Normal, result.Instance)
			return
		end
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
		ItemHandler.ballHit(pr, model, pos)
		return
	end
	if onHit == "explode" then
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		explode(pr, pos)
		return
	elseif onHit == "smoke" then -- v104 Smoke Bomb
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		local p = def.proj
		local spot = (pos.Y < WATER_Y + 1) and Vector3.new(pos.X, WATER_Y + 1, pos.Z) or pos
		table.insert(smokes, { pos = spot, radius = p.smokeRadius or 14, untilT = os.clock() + (p.smokeTime or 6) })
		fxEvent:FireAllClients("smoke", spot, p.smokeRadius or 14, p.smokeTime or 6)
		return
	elseif onHit == "teleport" then
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		teleportTo(pr, pos, result.Normal, hitChar and model or nil)
		return
	elseif onHit == "gravity" then -- v111 Gravity Bomb
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		gravityWell(pr, pos)
		return
	elseif onHit == "potato" and not hitChar then -- v120 Hot Potato missed: it pops where it lands (weaker)
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		blast(def.id, { blastRadius = 5, blastMax = 28, blastMin = 14, lift = 0.5 }, pos + Vector3.new(0, 1, 0), pr.shooter, pr.knocker, pr.ownerId, nil)
		return
	elseif onHit == "saw" and not hitChar then -- v125 Buzzsaw: ricochet off the world
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		sawBounce(pr, pos, result.Normal, nil)
		return
	elseif onHit == "caltrops" then -- v123 Caltrops: the bag bursts and spikes scatter
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		caltropsAt(pr, spot)
		return
	elseif onHit == "dome" then -- v121 Snow Globe: a glass dome rises where it smashes (on a person: around them)
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		if spot.Y < WATER_Y + 1 then spot = Vector3.new(spot.X, WATER_Y + 1, spot.Z) end
		domeAt(spot, def)
		return
	elseif onHit == "icefloor" then -- v117 Slippery Potion: an ice patch where it smashes
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		if ItemHandler.icePatch then ItemHandler.icePatch(pr, spot) end
		return
	elseif onHit == "soak" then -- v128 Water Balloon: a splash that soaks everyone near it
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.5, 0) end end
		ItemHandler.soakAt(pr, spot)
		return
	elseif onHit == "dice" then -- v128 Lucky Dice: it lands, tumbles, and the number decides
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.5, 0) end end
		ItemHandler.diceRoll(pr, spot)
		return
	elseif onHit == "firework" and not hitChar then -- v128 Firework missed everyone: it bursts where it hits
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		ItemHandler.fireworkBurst(pr, pos, nil)
		return
	elseif onHit == "melon" then -- v132 Watermelon: SMASH + 4 slices fly out in a cross
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.5, 0) end end
		ItemHandler.melonSmash(pr, spot)
		return
	elseif onHit == "crystal" then -- v129 Crystal Shard: a crystal wall bursts up where it lands
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		local v = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t) or Vector3.new(0, 0, -1)
		ItemHandler.crystalWall(pr, spot, v)
		return
	elseif onHit == "glue" then -- v113 Glue Bomb
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		glueSplat(pr, spot)
		return
	elseif onHit == "portal" then -- v112 Portal Pads
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		portalLand(pr, pos, result.Normal, hitChar and model or nil)
		return
	elseif onHit == "grapple" then -- v111 Grappling Hook (a hooked person isn't pushed: you fly to them)
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		if grappleTo(pr, pos, result.Normal, hitChar and model or nil, result.Instance) == false and pr.def.id == "Hookshot" then
			ItemHandler.refundUse(pr.shooter, pr.def, "No anchor - shot saved!", pr.gen) -- OFFLINE TRIAL: a refused Hookshot shot keeps its charge
		end
		return
	end
	if hitChar then
		local root = model:FindFirstChild("HumanoidRootPart")
		local vel = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t)
		if CombatUtil.isProtected(model) or CombatUtil.barrierBlocks(model, pr.origin) then -- Nov 12: a forward barrier facing the shot
			if CombatUtil.barrierBlocks(model, pr.origin) and CombatUtil.onBarrierBlock then pcall(CombatUtil.onBarrierBlock, model, pr.knocker, def.proj and def.proj.knockMax or 30, pr.origin) end
			if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, model, pr.knocker, nil) end -- [ItemsV2] a blocked shot costs Shield meter
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "block", model)
			return
		end
		if root and panBlocks(model, root, vel) then -- a held Frying Pan facing the shot
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "pan", model)
			return
		end
		if onHit == "lasso" and root then -- v113 Lasso
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			lassoOn(pr, model)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, 12)
			stats.hits += 1
			return
		end
		if onHit == "bubble" and root then -- v111 Bubble Wand
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			bubbleTrap(pr, model, root, vel)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, 20)
			stats.hits += 1
			return
		end
		local power = def.proj.knockMin + (def.proj.knockMax - def.proj.knockMin) * pr.charge
		if onHit == "hook" and root then -- v107 Fishing Rod: hooked and YANKED toward whoever cast it
			local sr = pr.shooter and pr.shooter.Parent and pr.shooter:FindFirstChild("HumanoidRootPart")
			local toward = sr and (sr.Position - root.Position) or -vel
			-- v108: reel them IN, don't fling them past you: up close the yank is only as strong as the distance needs
			-- (~0.67 studs of travel per point of power), so the full yank only happens from ~28+ studs (across a gap)
			local flatDist = Vector3.new(toward.X, 0, toward.Z).Magnitude
			if sr then power = math.min(power, math.max(12, flatDist * 1.3)) end
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if push(root, toward, power, def.proj.lift, pr.knocker) then
				fxEvent:FireAllClients("hook", def.id, pr.shooter, model)
				fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			end
			return
		end
		if onHit == "honey" and root then -- v115 Honey Pot: sticky hands (no items) + a small push
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true)
			if ItemHandler.honeyOn then ItemHandler.honeyOn(model, def.proj.honeyTime or 4) end
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "scoop" and root then -- v131 Ice Cream: a scoop stacks on their head
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true)
			ItemHandler.scoopOn(model, root, def, pr.knocker)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "harpoon" and root then -- v129 Harpoon Gun: skewered, carried along, then pinned
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			ItemHandler.harpoonCarry(pr, model, root, vel)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, 30)
			stats.hits += 1
			return
		end
		if onHit == "firework" and root then -- v128 Firework: they ride it up into the sky, then it bursts
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			ItemHandler.fireworkRide(pr, model, root)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, def.proj.burstKnock or 36)
			stats.hits += 1
			return
		end
		if onHit == "puff" and root then -- v135 Pufferfish: they puff up and float away, prickly
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker)
			ItemHandler.puffOn(model, root, vel, def, pr.knocker, pr.shooter)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "puck" and root then -- v135 Hockey Stick: hit, then ricochet to the next nearest person
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			pr.puckHit = pr.puckHit or {}
			pr.puckHit[model] = true
			local left = (pr.puckLeft or def.proj.bounces or 3) - 1
			if left > 0 then
				local best, bd = nil, def.proj.bounceRange or 28
				for _, t in ipairs(CombatUtil.inRadius(pos, pr.shooter, def.proj.bounceRange or 28)) do
					if not pr.puckHit[t.model] and t.model ~= model then
						local dd = (t.root.Position - pos).Magnitude
						if dd < bd then best, bd = t, dd end
					end
				end
				if best then
					local from = pos + Vector3.new(0, 0.3, 0)
					local dir = (best.root.Position - Vector3.new(0, 0.6, 0) - from)
					local np = ItemHandler._launch(def, pr.shooter, pr.knocker, pr.ownerId, from, dir.Unit, 1, 0)
					if np then
						np.puckLeft = left np.puckHit = pr.puckHit
						local ex = np.params.FilterDescendantsInstances table.insert(ex, model) np.params.FilterDescendantsInstances = ex
						fxEvent:FireAllClients("ricochet", pos, best.root.Position)
					end
				end
			end
			return
		end
		if onHit == "cheese" and root then -- v142 Pizza Slice: cheese-strings them to the nearest other person
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			ItemHandler.cheeseLink(pr, model, root, vel, power)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "frisbee" and root then -- v143 Frisbee: hit = it comes back to you
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true)
			ItemHandler.frisbeeReturn(pr, pos)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "slime" and root then -- v143 Slime: rides their head, forced hops
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker)
			ItemHandler.slimeOn(model, root, def, pr.knocker)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "chain" and root then -- v144 Kettlebell: ball and chain
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker)
			ItemHandler.chainOn(model, def)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "bucket" and root then -- v150 Bucket: over their head, wild aim
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true)
			model:SetAttribute("SOPBucketUntil", os.clock() + (def.proj.bucketTime or 5))
			model:SetAttribute("SOPBucketWild", def.proj.wild or 75)
			fxEvent:FireAllClients("bucketOn", model, def.proj.bucketTime or 5)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "donut" and root then -- v151 Donut: ring toss, eats their next item use
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true)
			model:SetAttribute("SOPDonutUntil", os.clock() + (def.proj.donutTime or 6))
			fxEvent:FireAllClients("donutOn", model, def.proj.donutTime or 6)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "golf" and root then -- v152 Golf Club: the longer the drive, the harder the hit
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			local dist = pr.origin and (pos - pr.origin).Magnitude or 0
			local pw = math.clamp((def.proj.knockMin or 14) + dist * (def.proj.perStud or 0.75), def.proj.knockMin or 14, def.proj.knockMax or 72)
			push(root, vel, pw, def.proj.lift, pr.knocker, nil, nil, nil, true)
			fxEvent:FireAllClients("golfHit", model, pos, math.floor(dist + 0.5), pw >= (def.proj.knockMax or 72) - 0.5)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, pw)
			stats.hits += 1
			return
		end
		if onHit == "forget" and root then -- v152 Fishbowl: goldfish memory
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true)
			if ItemHandler.forgetOn then ItemHandler.forgetOn(model, def.proj.forgetTime or 3) end
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "alarm" and root then -- v145 Alarm Clock: clings on; every item they use sets it off
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true)
			ItemHandler.alarmOn(model, def, pr.knocker)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "volley" and root then -- v164 Beach Ball: a gentle boing, or a SPIKE if you threw it mid-jump
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			local g = pr.origin and ItemHandler.groundClear(pr.origin, 40)
			local spike = pr.origin ~= nil and (not g or (pr.origin.Y - g.Position.Y) > (def.proj.spikeHeight or 6.2))
			local pw = spike and power * (def.proj.spikeMult or 2.2) or power
			push(root, vel, pw, spike and (def.proj.spikeLift or 0.25) or def.proj.lift, pr.knocker, nil, nil, nil, true)
			fxEvent:FireAllClients(spike and "volleySpike" or "volleyBoing", model, pos)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, pw)
			stats.hits += 1
			return
		end
		if onHit == "yarn" and root then -- v160 Yarn Ball: tied to the nearest other enemy
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker)
			if ItemHandler.yarnTie then ItemHandler.yarnTie(model, root, def.proj, pr.knocker, pr.shooter) end
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "sugar" and root then -- v159 Cotton Candy: sugar rush, then the crash
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true)
			if ItemHandler.sugarRush then ItemHandler.sugarRush(model, root, def.proj, pr.knocker) end
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "staple" and root then -- v197 Stapler: stapled to the floor (can't move or jump) for a moment
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			local hum = model:FindFirstChildOfClass("Humanoid")
			push(root, vel, power, def.proj.lift, pr.knocker)
			local pin = def.proj.pinTime or 1.2
			if hum then CombatUtil.setMod(hum, "item_staple", { freeze = true, noJump = true }, pin) end
			model:SetAttribute("SOPStapledUntil", os.clock() + pin)
			fxEvent:FireAllClients("stapled", model, pos, pin)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "bolas" and root then -- v126 Bolas: wrapped round the legs: topple
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker)
			bolasOn(model, root, def)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "pie" and root then -- v126 Pie: splat + the held item goes flying
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			local lostName = pieHit(model, root, def)
			push(root, vel, lostName and power or power * 1.6, def.proj.lift, pr.knocker, nil, nil, nil, true)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "saw" and root then -- v125 Buzzsaw: hit once each, and the blade flies on
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if not (pr.sawHit and pr.sawHit[model]) then
				if push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true) then fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power) end
			end
			sawBounce(pr, pos, result.Normal, model)
			return
		end
		if onHit == "dizzy" and root then -- v123 Sticky Hand: splat on the face: dizzy + a tug toward the thrower
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			local sr = pr.shooter and pr.shooter.Parent and pr.shooter:FindFirstChild("HumanoidRootPart")
			local toward = sr and (sr.Position - root.Position) or -vel
			push(root, toward, power, def.proj.lift, pr.knocker)
			dizzyOn(model, def.proj.dizzyTime or 3)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "ink" and root then -- v120 Ink Bottle: ink over their screen + a small push
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true)
			model:SetAttribute("SOPInkUntil", os.clock() + (def.proj.inkTime or 3))
			fxEvent:FireAllClients("ink", model, def.proj.inkTime or 3)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "potato" and root then -- v120 Hot Potato: it sticks to them
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if ItemHandler.potatoOn then ItemHandler.potatoOn(pr, model) end
			return
		end
		if onHit == "pass" then -- v107 Boomerang: push and keep flying; each person is hit once per throw
			local ex = pr.params.FilterDescendantsInstances
			table.insert(ex, model)
			pr.params.FilterDescendantsInstances = ex
			if root and push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true) then
				fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			end
			return true
		end
		if root and push(root, vel, power, def.proj.lift, pr.knocker, nil, nil, nil, true) then
			if onHit == "ice" then -- v104 Ice Wand: slowed for a moment (blue tint everyone sees)
				local hum = model:FindFirstChildOfClass("Humanoid")
				if hum then CombatUtil.setMod(hum, "item_ice", { mult = def.proj.slow or 0.6 }, def.proj.slowTime or 2.5) end
				local hl = model:FindFirstChild("SOPIceTint")
				if hl then hl:Destroy() end
				hl = Instance.new("Highlight")
				hl.Name = "SOPIceTint"
				hl.FillColor = Color3.fromRGB(150, 220, 255)
				hl.OutlineColor = Color3.fromRGB(200, 240, 255)
				hl.FillTransparency = 0.55
				hl.OutlineTransparency = 0.3
				hl.DepthMode = Enum.HighlightDepthMode.Occluded
				hl.Parent = model
				Debris:AddItem(hl, def.proj.slowTime or 2.5)
			end
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
		return
	end
	fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
end

local function stepOne(id, pr, now)
	if not pr.homed and now - pr.t0 >= 0.15 and ItemHandler.uplinkHome and typeof(pr.shooter) == "Instance" and (pr.shooter:GetAttribute("SOPUplinkUntil") or 0) > now then -- v155 Satellite Dish
		pr.homed = true
		if ItemHandler.uplinkHome(id, pr, now) then return true end
	end
	local life = pr.life or pr.def.proj.life
	local t = math.min(now - pr.t0, life)
	local p = Ballistics.pathPos(pr.def.proj, pr.origin, pr.v0, t)
	local d = p - pr.prev
	if d.Magnitude > 1e-3 then
		local res = Workspace:Spherecast(pr.prev, pr.def.proj.radius, d, pr.params)
		if res then
			pr.t = t
			if not onProjectileHit(pr, res) then return true end
			-- v107 Boomerang: it flew on through the person it hit (they're now ignored by this throw)
		end
	end
	if p.Y < WATER_Y and pr.prev.Y >= WATER_Y then -- into the arena water: it splashes and is gone (a pearl or fireball fizzles)
		local f = (pr.prev.Y - WATER_Y) / math.max(pr.prev.Y - p.Y, 1e-3)
		fxEvent:FireAllClients("projEnd", id, pr.prev:Lerp(p, f), Vector3.new(0, 1, 0), "water")
		if pr.def.id == "Hookshot" then ItemHandler.refundUse(pr.shooter, pr.def, "Missed - shot saved!", pr.gen) end -- Nov 6: a missed Hookshot keeps its charge
		return true
	end
	if t >= life and pr.def.proj.onHit == "starburst" then -- [v362] Firework Rocket: the end of its flight = the burst
		fxEvent:FireAllClients("projEnd", id, p, Vector3.new(0, 1, 0), "expire")
		ItemHandler.starBurst(pr, p, nil)
		return true
	end
	if t >= life or p.Y < -120 then
		fxEvent:FireAllClients("projEnd", id, p, Vector3.new(0, 1, 0), pr.def.proj.path == "boomerang" and "catch" or "expire")
		if pr.def.id == "Hookshot" then ItemHandler.refundUse(pr.shooter, pr.def, "Missed - shot saved!", pr.gen) end -- Nov 6: out of range / bit nothing = charge kept
		return true
	end
	pr.prev = p
	return false
end
local function stepProjectiles(dt)
	if next(active) == nil then return end
	local now = os.clock()
	for id, pr in pairs(active) do
		local ok, done = pcall(stepOne, id, pr, now)
		if not ok then
			warn("[ItemHandler] projectile " .. tostring(pr.def.id) .. ": " .. tostring(done))
			pcall(function() fxEvent:FireAllClients("projEnd", id, pr.prev, Vector3.new(0, 1, 0), "expire") end)
			if pr.def and pr.def.id == "Hookshot" then pcall(ItemHandler.refundUse, pr.shooter, pr.def, "Shot saved!", pr.gen) end -- Nov 6
			active[id] = nil -- only the broken one goes
		elseif done then
			active[id] = nil
		end
	end
end
RunService.Heartbeat:Connect(function(dt)
	local ok, e = pcall(stepProjectiles, dt)
	if not ok then warn("[ItemHandler] projectile step: " .. tostring(e)) end
end)

local function launch(def, shooter, knocker, ownerId, origin, dir, charge, nonce)
	local count = 0
	for _, pr in pairs(active) do if pr.shooter == shooter then count += 1 end end
	if count >= MAX_PER_SHOOTER then return false end
	nextId += 1
	local speed = Ballistics.speedFor(def.proj, charge)
	local v0 = dir.Unit * speed
	local pr = { id = nextId, def = def, shooter = shooter, knocker = knocker, ownerId = ownerId, origin = origin, v0 = v0,
		charge = charge, t0 = os.clock(), prev = origin, params = castParams(shooter), t = 0,
		life = Ballistics.pathLife(def.proj, v0), gen = ItemHandler.roundGen } -- v107: a boomerang's flight ends when it is back; OFFLINE TRIAL: gen stamps the round so a late refusal cannot refund into the next round
	active[nextId] = pr
	stats.projectiles += 1
	fxEvent:FireAllClients("proj", nextId, def.id, origin, v0, def.proj.gravity, shooter, ownerId, nonce or 0, Workspace:GetServerTimeNow()) -- v731: + the server's flight-start clock so every screen flies the server's real timeline
	return pr
end
ItemHandler._active = active
ItemHandler._launch = launch -- v112: the Mirror Shield (defined above) re-launches reflected shots

-- ===== targeting for "target" items (Swapper) =====
local function pickTarget(char, origin, dir, range, coneDeg)
	local best, bestScore = nil, math.huge
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local to = (e.root.Position - origin)
		local dist = to.Magnitude
		-- v108: never swap into someone who is already falling away below you (knocked off): that only trades places
		-- with a KO (you'd fall instead of them)
		local fallingAway = to.Y < -10 and e.root.AssemblyLinearVelocity.Y < -20
		if dist > 0.5 and dist <= range and not fallingAway then
			local along = to:Dot(dir)
			if along > 0 then
				local perp = (to - dir * along).Magnitude
				local ang = math.deg(math.acos(math.clamp(along / dist, -1, 1)))
				-- Nov 2 2026 (the owner: "doesn't lock in on players"): a STRICT ray pick, no cone: only someone the aim ray really
				-- passes through (2.5 studs from their body axis = the body plus a little lag tolerance). coneDeg is ignored.
				if perp <= 2.5 then
					local p = RaycastParams.new()
					p.FilterType = Enum.RaycastFilterType.Exclude
					p.FilterDescendantsInstances = { char, e.model, projFolder }
					p.IgnoreWater = true
					local blocked = Workspace:Raycast(origin, to, p)
					if not blocked then
						local score = ang + dist * 0.02
						if score < bestScore then best, bestScore = e, score end
					end
				end
			end
		end
	end
	return best
end
ItemHandler.pickTarget = pickTarget

-- ===== shield bubble (the ForceField named SOPShield is what makes CombatUtil.isProtected true) =====
local function shieldUp(char, root, duration)
	local ff = CombatUtil.addShield(char, duration)
	ff.Visible = false
	local old = char:FindFirstChild("SOPShieldBubble")
	if old then old:Destroy() end
	local b = Instance.new("Part")
	b.Name = "SOPShieldBubble"
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(7.5, 7.5, 7.5)
	b.Material = Enum.Material.ForceField
	b.Color = Color3.fromRGB(110, 200, 255)
	b.Transparency = 0
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.Massless = true
	b.CastShadow = false
	b.CFrame = root.CFrame
	local w = Instance.new("WeldConstraint")
	w.Part0 = b
	w.Part1 = root
	w.Parent = b
	b.Parent = char
	ff.Destroying:Connect(function() if b.Parent then b:Destroy() end end)
	Debris:AddItem(b, duration + 0.5)
end

local function energyFx(root, duration)
	local att = Instance.new("Attachment")
	att.Name = "SOPEnergyFX"
	att.Position = Vector3.new(0, -2.4, 0)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 26
	pe.Lifetime = NumberRange.new(0.35, 0.6)
	pe.Speed = NumberRange.new(2, 4)
	pe.SpreadAngle = Vector2.new(70, 70)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	pe.Color = ColorSequence.new(Color3.fromRGB(170, 255, 90), Color3.fromRGB(255, 240, 120))
	pe.LightEmission = 0.8
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = att
	att.Parent = root
	Debris:AddItem(att, duration)
end

-- ===== Feather: slow fall + mid-air flaps. A player's own client runs the physics (it owns its character); the server
-- marks the time window and runs the same slow fall for bots (server-owned). =====
local featherBots = {} -- [model] = { untilT, cap }
local function featherUp(char, root, def)
	local untilT = os.clock() + def.duration
	char:SetAttribute("FeatherUntil", untilT)
	char:SetAttribute("FeatherFlaps", def.flaps or 2)
	local old = root:FindFirstChild("SOPFeatherFX")
	if old then old:Destroy() end
	local att = Instance.new("Attachment")
	att.Name = "SOPFeatherFX"
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 14
	pe.Lifetime = NumberRange.new(0.6, 1)
	pe.Speed = NumberRange.new(0.5, 1.5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = Vector3.new(0, -2, 0)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	pe.LightEmission = 0.5
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = att
	att.Parent = root
	Debris:AddItem(att, def.duration)
	if not Players:GetPlayerFromCharacter(char) then featherBots[char] = { untilT = untilT, cap = def.fallCap or 16 } end
	fxEvent:FireAllClients("feather", char, def.duration, def.flaps or 2)
end
ItemHandler.featherUp = featherUp
RunService.Heartbeat:Connect(function()
	if next(featherBots) == nil then return end
	local now = os.clock()
	for m, f in pairs(featherBots) do
		local r = m.Parent and m:FindFirstChild("HumanoidRootPart")
		if not r or now > f.untilT then
			featherBots[m] = nil
		else
			local v = r.AssemblyLinearVelocity
			if v.Y < -f.cap and not r:FindFirstChild("SOPItemKnock") then r.AssemblyLinearVelocity = Vector3.new(v.X, -f.cap, v.Z) end
		end
	end
end)

-- ===== placed items (Bear Trap, TNT): a copy of the held model is set on the ground in front of you =====
local placedFolder = Workspace:FindFirstChild("SOPPlaced")
if not placedFolder then placedFolder = Instance.new("Folder") placedFolder.Name = "SOPPlaced" placedFolder.Parent = Workspace end

-- v103 Golden Apple: item hits push you half as far for a few seconds (gold outline + sparkles everyone can see)
local appleTok = setmetatable({}, { __mode = "k" })
local function appleUp(char, def)
	local untilT = os.clock() + def.duration
	char:SetAttribute("SOPKnockResist", def.knockResist or 0.5)
	char:SetAttribute("SOPKnockResistUntil", untilT)
	local tok = {}
	appleTok[char] = tok
	local hl = char:FindFirstChild("SOPAppleGlow")
	if hl then hl:Destroy() end
	hl = Instance.new("Highlight")
	hl.Name = "SOPAppleGlow"
	hl.FillColor = Color3.fromRGB(255, 205, 60)
	hl.OutlineColor = Color3.fromRGB(255, 225, 120)
	hl.FillTransparency = 0.82
	hl.OutlineTransparency = 0.15
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = char
	local root = char:FindFirstChild("HumanoidRootPart")
	local pe
	if root then
		pe = Instance.new("ParticleEmitter")
		pe.Name = "SOPAppleSparkle"
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 14 pe.Lifetime = NumberRange.new(0.5, 0.9) pe.Speed = NumberRange.new(1, 2.5)
		pe.SpreadAngle = Vector2.new(180, 180) pe.LightEmission = 1
		pe.Color = ColorSequence.new(Color3.fromRGB(255, 215, 90))
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		pe.Parent = root
	end
	fxEvent:FireAllClients("apple", char, def.duration)
	task.delay(def.duration, function()
		if appleTok[char] ~= tok then return end
		appleTok[char] = nil
		if hl.Parent then hl:Destroy() end
		if pe and pe.Parent then pe:Destroy() end
		if char.Parent then char:SetAttribute("SOPKnockResist", nil) char:SetAttribute("SOPKnockResistUntil", nil) end
	end)
end
local placed = {} -- list of { kind, model, owner, knocker, ownerId, pos, t0, def }
local function groundAhead(char, root, look, ahead)
	local ex = { char, projFolder, placedFolder }
	for _, e in ipairs(CombatUtil.getTargets(char)) do table.insert(ex, e.model) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ex
	params.IgnoreWater = true
	for _, dist in ipairs({ ahead, ahead * 0.5, 0 }) do
		local from = root.Position + look * dist + Vector3.new(0, 1, 0)
		local res = Workspace:Raycast(from, Vector3.new(0, -9, 0), params)
		if res and res.Normal.Y > 0.6 and res.Position.Y > WATER_Y + 0.5 then return res.Position end
	end
	return nil
end
local function buildPlaced(tool, cf, name)
	local m = Instance.new("Model")
	m.Name = name
	local h = tool:FindFirstChild("Handle")
	for _, p in ipairs(tool:GetChildren()) do
		if p:IsA("BasePart") and p ~= h then
			local c = p:Clone()
			for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
			c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
			c.CFrame = cf * (h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new())
			c.Parent = m
		end
	end
	m.Parent = placedFolder
	return m
end
local function removePlaced(entry, delay)
	entry.dead = true
	if delay and delay > 0 then Debris:AddItem(entry.model, delay) elseif entry.model.Parent then entry.model:Destroy() end
end
-- v329: a set-down Banana Peel / Launch Pad is scaled up about its ground spot (x/z by place.scale, y by place.scaleY or
-- place.scale): 1.5x the v328 placed size, and the trigger radius in ItemDefs is scaled the same. Parts only turn about y.
local function scalePlaced(m, cf, sx, sy)
	sy = sy or sx
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			local rel = cf:ToObjectSpace(p.CFrame)
			p.Size = Vector3.new(p.Size.X * sx, p.Size.Y * sy, p.Size.Z * sx)
			p.CFrame = cf * CFrame.new(rel.X * sx, rel.Y * sy, rel.Z * sx) * (rel - rel.Position)
		end
	end
end
-- v201 TNT countdown: a server-made BillboardGui (so every player sees the same number) with whole seconds left.
-- stepPlaced sets the number each second; the last 3 go red (ItemClient adds a local pop + beep). Gone with the TNT.
local TNT_WHITE, TNT_RED = Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 52, 52)
function ItemHandler.tntCountdownSet(bb, n)
	local lbl = bb and bb:FindFirstChild("Num")
	if not lbl then return end
	lbl.Text = tostring(n)
	lbl.TextColor3 = n <= 3 and TNT_RED or TNT_WHITE
	bb:SetAttribute("Left", n)
end
function ItemHandler.tntCountdown(m, spot, fuse)
	local host = Instance.new("Part") -- its own invisible anchor above the bundle (works whatever parts the TNT model has)
	host.Name = "SOPFuseCountdownHost"
	host.Size = Vector3.new(0.2, 0.2, 0.2)
	host.Transparency = 1
	host.Anchored = true host.CanCollide = false host.CanQuery = false host.CanTouch = false host.CastShadow = false host.Massless = true
	host.CFrame = CFrame.new(spot + Vector3.new(0, 4.6, 0))
	host.Parent = m
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPFuseCountdown"
	bb.Adornee = host
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.MaxDistance = 160
	bb.Size = UDim2.new(3.2, 46, 3.2, 46) -- grows up close, never smaller than ~46 px far away (phone-readable at 60+ studs)
	bb.ClipsDescendants = false
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Num"
	lbl.BackgroundTransparency = 1
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.TextStrokeTransparency = 1
	lbl.Parent = bb
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(28, 16, 12)
	st.Thickness = 4
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = lbl
	local sc = Instance.new("UIScale") -- ItemClient pops this locally on each new number
	sc.Name = "Pop"
	sc.Parent = lbl
	ItemHandler.tntCountdownSet(bb, math.max(1, math.ceil(fuse - 1e-6)))
	bb.Parent = host
	return bb
end
local function place(char, root, knocker, ownerId, def, tool, look, at)
	if def.place.kind == "cloud" then return ItemHandler.placeCloud(char, root, knocker, ownerId, def, look) end -- v115 Cloud Jar
	local spot = at or groundAhead(char, root, look, def.place.ahead or 3) -- v329: at = where a thrown one landed
	if not spot then return false end
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.1 then flat = Vector3.new(0, 0, -1) end
	local kind = def.place.kind
	local cf = CFrame.lookAt(spot, spot + flat.Unit)
	if kind == "tnt" then cf = cf * CFrame.new(0, 0.6, 0) end -- the bundle is centred on its origin
	if kind == "boombox" then cf = cf * CFrame.new(0, 0.98, 0) end -- v122: the box hangs under its carry handle
	if kind == "clock" then cf = cf * CFrame.new(0, 0.4, 0) end -- v128: the bomb is centred on its origin, feet 0.4 below
	local m
	local spots
	if kind == "paint" then -- v129 Paint Bucket: a row of paint puddles, not the bucket
		m, spots = ItemHandler.paintTrail(char, spot, flat.Unit, def)
	else
		m = buildPlaced(tool, cf, "SOP" .. def.id)
	end
	m:SetAttribute("Owner", ownerId)
	if (kind == "banana" or kind == "pad") and def.place.scale then scalePlaced(m, cf, def.place.scale, def.place.scaleY) end -- v329: set down big
	if kind == "mimic" then -- v142 Treasure Chest: set down big, mouth facing where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.2) end)
	end
	if kind == "frost" then -- v143 Snowman: set down big, smiling back at you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "rain" then -- v143 Rain Cloud: floats up, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 3.2) end)
		m:PivotTo(CFrame.lookAt(spot, spot - flat.Unit) + Vector3.new(0, def.place.height or 6, 0))
	end
	if kind == "sun" then -- v145 Sunflower: planted big, smiling at you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "top" then -- v145 Spinning Top: big, on its tip
		m.WorldPivot = CFrame.new(spot)
		pcall(function() m:ScaleTo(def.place.scale or 3.0) end)
	end
	if kind == "tape" then -- v148 Traffic Cones: two cones with caution tape between them, across where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
		local right = Vector3.new(-flat.Unit.Z, 0, flat.Unit.X)
		local w = def.place.width or 7
		local cfA = CFrame.lookAt(spot - right * w / 2, spot - right * w / 2 + flat.Unit)
		m:PivotTo(cfA)
		local m2 = m:Clone()
		m2:PivotTo(cfA + right * w)
		for _, c in ipairs(m2:GetChildren()) do c.Parent = m end
		m2:Destroy()
		local tape = Instance.new("Part")
		tape.Name = "Tape" tape.Anchored = true tape.CanCollide = false tape.CanQuery = false tape.CanTouch = false tape.CastShadow = false
		tape.Material = Enum.Material.Neon tape.Color = Color3.fromRGB(255, 220, 40)
		tape.Size = Vector3.new(w, 0.25, 0.08)
		tape.CFrame = CFrame.lookAt(spot + Vector3.new(0, 1.2, 0), spot + Vector3.new(0, 1.2, 0) + flat.Unit)
		tape.Parent = m
		m:SetAttribute("SOPTapeA", spot - right * w / 2)
		m:SetAttribute("SOPTapeB", spot + right * w / 2)
	end
	if kind == "crab" then -- v155 Crab: set down big, smiling back at you (it scuttles sideways)
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "dish" then -- v155 Satellite Dish: set up big, dish aimed where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "penguin" then -- v156 Penguin: a plush bodyguard
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "windmill" then -- v156 Pinwheel: planted big, wheel facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 3.0) end)
	end
	if kind == "gumball" or kind == "catapult" then -- v157 Gumball Machine / Catapult: set down big, facing where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "octopus" then -- v159 Octopus: a big plush, looking at you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "train" then -- v160 Toy Train: set down big, facing the way it will chug
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "dartboard" or kind == "lighthouse" then -- v160 Dartboard / Lighthouse: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "hedgehog" or kind == "volcano" then -- v161 Hedgehog / Volcano: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "mower" then -- v161 Lawnmower: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "scarecrow" then -- v163 Scarecrow: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "hydrant" then -- v163 Fire Hydrant: front nozzle points the way you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "cauldron" then -- v164 Cauldron: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "telescope" then -- v172 Telescope: set down big, looking out the way you face
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "easel" then -- v176 Easel: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "dreamcatcher" then -- v176 Dreamcatcher: set down big; v177: it HANGS in the air (its origin is the hoop centre, so it was half in the ground)
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
		local up = spot + Vector3.new(0, def.place.hover or 3.8, 0)
		m:PivotTo(CFrame.lookAt(up, up - flat.Unit))
	end
	if kind == "sprinkler" then -- v197 Sprinkler: set down big, its fan of spray facing the way you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "tent" or kind == "radio" then -- v197 Tent / Radio: set down big, door / speakers toward you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "llama" then -- v190 Llama: set down big, looking out the way you face (its back to you)
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "robotArm" then -- v188 Robot Arm: set down big, reaching out the way you face
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "mushroomLamp" then -- v188 Mushroom Lamp: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "toilet" or kind == "bathtub" then -- v187 Toilet / Bathtub: set down big, front toward you
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "harp" then -- v184 Harp: set down big, strings fanning out the way you face
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "microscope" or kind == "tetherball" then -- v182 Microscope / Tetherball: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "piano" then -- v181 Piano: set down big, keyboard lane out the way you face
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "hammock" then -- v179 Hammock: set down big, strung across in front of you
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "typewriter" then -- v175 Typewriter: set down big, keys firing out the way you face
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "sled" then -- v172 Sled: set down big, rope toward you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "traffic" or kind == "metronome" then -- v170 Traffic Light / Metronome: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "jukebox" or kind == "well" then -- v169 Jukebox / Wishing Well: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "gramophone" or kind == "phone" or kind == "seesaw" then -- v168 Gramophone / Rotary Phone / Seesaw: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "ship" then -- v167 Toy Ship: set down facing the way it will sail
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "igloo" or kind == "bonsai" or kind == "windsock" then -- v167 Igloo / Bonsai / Windsock: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "mouse" then -- v165 Wind-up Mouse: set down big, facing the way you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "tiki" or kind == "totem" then -- v165 Tiki Torch / Totem Pole: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "robot" then -- v149 Toy Robot: set down big, facing the way it will march
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "belt" then -- v149 Hot Dog: the hot dog lies at the start of a mustard conveyor stripe
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.2) end)
		local back = spot - flat.Unit * 1.2 + Vector3.new(0, 0.45, 0)
		m:PivotTo(CFrame.lookAt(back, back + flat.Unit) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0))
		spots = {}
		local pl = def.place
		local n = math.floor((pl.length or 18) / (pl.seg or 3))
		for k = 0, n - 1 do
			local c = spot + flat.Unit * ((pl.seg or 3) * (k + 0.5))
			local g = ItemHandler.groundClear and ItemHandler.groundClear(c + Vector3.new(0, 4, 0), 10)
			if g then
				local gp = g.Position
				local b = Instance.new("Part")
				b.Name = "Belt" .. k
				b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false
				b.Material = Enum.Material.SmoothPlastic b.Color = Color3.fromRGB(255, 200, 40)
				b.Size = Vector3.new(pl.width or 3.2, 0.14, (pl.seg or 3) + 0.05)
				b.CFrame = CFrame.lookAt(gp + Vector3.new(0, 0.08, 0), gp + Vector3.new(0, 0.08, 0) + flat.Unit)
				b.Parent = m
				table.insert(spots, gp)
			end
		end
	end
	if kind == "teddy" then -- v150 Teddy Bear: sits there smiling back at you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "board" then -- v151 Skateboard: lying there, nose where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "lava" or kind == "pin" then -- v148 Lava Lamp / Bowling Pin: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "shroom" then -- v141 Bounce Shroom: set down full size
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "flipper" then -- v139 Pinball Flipper: set down big, paddle pointing right of where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "snail" or kind == "jelly" then -- v138 Snail / Jelly: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "cactus" then -- v134 Cactus: planted big
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 1.6) end)
	end
	if kind == "rake" then -- v134 Garden Rake: lying flat in the grass, tines down, handle pointing away from you
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 1.6) end)
		m:PivotTo(CFrame.lookAt(spot + Vector3.new(0, 0.12, 0), spot + Vector3.new(0, 0.12, 0) + flat.Unit) * CFrame.Angles(-math.pi / 2, 0, 0))
	end
	if kind == "disco" then -- v134 Disco Ball: floats up over the spot and hangs there
		m.WorldPivot = CFrame.new(spot)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
		m:PivotTo(CFrame.new(spot + Vector3.new(0, def.place.height or 7, 0)))
	end
	if kind == "duck" then -- v132 Rubber Duck: set down big and cute
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 1.9) end)
	end
	if kind == "gong" then -- v131 Gong: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.0) end)
	end
	if kind == "clock" then -- v128 Clock Bomb: set down big enough to read (scaled up from the ground)
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "boombox" then -- v122 polish: set down it's a big speaker box (scaled up from the ground)
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 1.8) end)
	end
	if kind == "pad" then -- v107 Jump Pad: a glowing chevron on top shows which way it launches
		for i, side in ipairs({ -1, 1 }) do
			local c = Instance.new("Part")
			c.Name = "PadArrow" .. i
			local s = def.place.arrowS or def.place.scale or 1 -- v329: the chevron grows with the (scaled-up) pad (v330: arrowS keeps the v329 chevron on the new model)
			local sy = def.place.scaleY or s
			c.Size = Vector3.new(0.16 * s, 0.06, 0.95 * s)
			c.Material = Enum.Material.Neon
			c.Color = Color3.fromRGB(235, 255, 225)
			c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false c.CastShadow = false
			c.CFrame = cf * CFrame.new(side * 0.28 * s, (def.place.arrowY or 0.9) * sy, -0.15 * s) * CFrame.Angles(0, math.rad(side * 38), 0) -- front ends meet: a ^ pointing the launch way (v330: arrowY = the new pad's top)
			c.Parent = m
		end
	end
	if kind == "decoy" then -- v114: your name over its head, so it reads as you
		m:SetAttribute("Decoy", true)
		m:SetAttribute("OwnerName", char.Name)
		local big
		for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and (not big or p.Size.Magnitude > big.Size.Magnitude) then big = p end end
		m.PrimaryPart = big
		local hum0 = char:FindFirstChildOfClass("Humanoid")
		if big then
		local bb = Instance.new("BillboardGui")
		bb.Name = "DecoyTag"
		bb.Size = UDim2.fromOffset(160, 30)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 5.6, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 120
		local tl = Instance.new("TextLabel")
		tl.Size = UDim2.fromScale(1, 1)
		tl.BackgroundTransparency = 1
		tl.Text = hum0 and hum0.DisplayName ~= "" and hum0.DisplayName or char.Name
		tl.TextColor3 = Color3.new(1, 1, 1)
		tl.TextStrokeTransparency = 0.4
		tl.Font = Enum.Font.GothamBold
		tl.TextScaled = true
		tl.Parent = bb
		local at = Instance.new("Attachment") at.Name = "DecoyTagAt" at.Parent = big
		at.WorldPosition = spot
		bb.Adornee = at
		bb.Parent = big
		end
	end
	if kind == "trap" or kind == "banana" or kind == "pad" or kind == "decoy" or kind == "cannon" or kind == "tramp" or kind == "pinata" or kind == "boombox" then
		local mine = {}
		for _, e in ipairs(placed) do if not e.dead and e.kind == kind and e.owner == char then table.insert(mine, e) end end
		while #mine >= (def.place.maxPerOwner or 2) do removePlaced(table.remove(mine, 1)) end
	end
	if kind == "tnt" then ItemHandler.tntCountdown(m, spot, def.place.fuse or 5) end -- v201: big 5-4-3-2-1 over the TNT, everyone sees it
	table.insert(placed, { kind = kind, model = m, owner = char, knocker = knocker, ownerId = ownerId, pos = spot, t0 = os.clock(), def = def,
		dir = flat.Unit, cool = {}, spots = spots })
	fxEvent:FireAllClients("placed", def.id, spot, m, def.place.fuse or 0)
	return true
end
ItemHandler.placed = placed
-- v329: where a thrown Banana Peel / Launch Pad comes to rest. It hit a floor or a pillar top = right there. It hit a wall, a
-- pillar's side, an underside or a person = straight down from just outside it (a person: from them) to the first floor
-- below. No floor, or only water, below = it fell off and is gone. It is never set down inside a wall or through a pillar.
local landParams = RaycastParams.new()
landParams.FilterType = Enum.RaycastFilterType.Exclude
landParams.IgnoreWater = true
function ItemHandler._thrownLand(pr, pos, normal, hitModel)
	local def, char, tpl = pr.def, pr.shooter, pr.tpl
	pr.tpl = nil
	local function done(ok)
		if tpl then tpl:Destroy() end
		return ok
	end
	if not tpl or typeof(char) ~= "Instance" or not char.Parent or typeof(pos) ~= "Vector3" then return done(false) end
	local spot
	if not hitModel and typeof(normal) == "Vector3" and normal.Y > 0.6 then
		spot = pos
	else
		local from = pos
		local r = hitModel and hitModel:FindFirstChild("HumanoidRootPart")
		if r then
			from = r.Position
		elseif typeof(normal) == "Vector3" then
			-- back off a wall by the placed (big) model's half width, so none of it ends up inside the wall
			local hw, h0 = 0, tpl:FindFirstChild("Handle")
			for _, p in ipairs(tpl:GetChildren()) do
				if p:IsA("BasePart") and p ~= h0 then
					local rel = h0 and h0.CFrame:ToObjectSpace(p.CFrame) or p.CFrame
					hw = math.max(hw, math.abs(rel.X) + p.Size.X / 2, math.abs(rel.Z) + p.Size.Z / 2)
				end
			end
			hw = hw * ((def.place and def.place.scale) or 1)
			local n = Vector3.new(normal.X, 0, normal.Z)
			if n.Magnitude > 0.1 then
				from = pos + n.Unit * math.max((def.proj.radius or 0.6) + 0.4, hw + 0.25)
			else
				from = pos + normal * ((def.proj.radius or 0.6) + 0.4)
			end
		end
		local ex = { char }
		if projFolder then table.insert(ex, projFolder) end
		if placedFolder then table.insert(ex, placedFolder) end
		for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
		local bots = Workspace:FindFirstChild("Bots")
		if bots then table.insert(ex, bots) end
		landParams.FilterDescendantsInstances = ex
		local res = Workspace:Raycast(from + Vector3.new(0, 0.5, 0), Vector3.new(0, -60, 0), landParams)
		if res and res.Normal.Y > 0.6 then spot = res.Position end
	end
	if not spot or spot.Y < WATER_Y + 0.5 then return done(false) end -- off the edge / into the water: gone
	local v = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t) or Vector3.new(0, 0, -1)
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude < 0.1 then flat = Vector3.new(0, 0, -1) end
	local ok, placedOk = pcall(place, char, nil, pr.knocker, pr.ownerId, def, tpl, flat.Unit, spot)
	if not ok then warn("[ItemHandler] thrown " .. tostring(def.id) .. ": " .. tostring(placedOk)) end
	return done(ok and placedOk == true)
end
-- v200 self-affect: where a fighter's own ARMED self-affect things are (BotAI steps around them). { pos, r, key }
function CombatUtil.ownHazards(model)
	local out = {}
	if not model then return out end
	for _, e in ipairs(placed) do
		if not e.dead and e.owner == model and e.def and e.def.selfAffect and typeof(e.pos) == "Vector3" and e.model and e.model.Parent
			and CombatUtil.selfEx(e) == nil then
			local p = e.def.place or {}
			local r = math.max(CombatUtil.selfLeaveR(e), (p.blastRadius or p.radius or p.trigger or p.reach or p.popR or 3) + 1.5)
			local at = e.cpos and Vector3.new(e.cpos.X, e.pos.Y, e.cpos.Z) or e.pos
			table.insert(out, { pos = at, r = math.clamp(r, 3.5, 16), key = e })
		end
	end
	for _, g in ipairs(ItemHandler.glues or {}) do
		if g.owner == model and g.def and g.def.selfAffect and CombatUtil.selfEx(g) == nil then table.insert(out, { pos = g.pos, r = g.R + 1.5, key = g }) end
	end
	for _, g in ipairs(ItemHandler.caltrops or {}) do
		if g.owner == model and g.def and g.def.selfAffect and CombatUtil.selfEx(g) == nil then
			for _, s in ipairs(g.spikes) do table.insert(out, { pos = s.pos, r = 2.6, key = s }) end
		end
	end
	return out
end
local placeAcc = 0
local function stepPlaced(dt)
	placeAcc += dt
	if placeAcc < 0.05 then return end
	placeAcc = 0
	local now = os.clock()
	for i = #placed, 1, -1 do
		local e = placed[i]
		local p = e.def.place
		if e.def.selfAffect and not e.ownerFree and not e.dead then CombatUtil.selfEx(e) end -- v200: notice the owner stepping out (even between beats/bongs)
		if e.dead or not e.model.Parent then
			table.remove(placed, i)
		elseif e.kind == "tnt" then
			local fuseT = p.fuse or 5
			if now - e.t0 < fuseT then -- v201: whole seconds left on the billboard (5,4,3,2,1)
				local left = math.max(1, math.ceil(fuseT - (now - e.t0) - 1e-6))
				if e.cdLeft ~= left then
					e.cdLeft = left
					local bb = e.model:FindFirstChild("SOPFuseCountdown", true)
					if bb then ItemHandler.tntCountdownSet(bb, left) end
				end
			end
			if now - e.t0 >= fuseT then
				removePlaced(e)
				table.remove(placed, i)
				blast(e.def.id, p, e.pos + Vector3.new(0, 1, 0), CombatUtil.selfEx(e), e.knocker, e.ownerId, nil)
			end
		elseif e.kind == "mimic" then -- v142 Treasure Chest: a mimic. CHOMP the first enemy who walks up, spit them out
			if not e.announced then e.announced = true fxEvent:FireAllClients("mimicSet", e.model) end
			if e.done then
				removePlaced(e, 0.6)
				table.remove(placed, i)
			elseif e.chomping then
				-- (the chomp runs on its own clock)
			elseif now - e.t0 > (p.life or 25) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.8) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.trigger or 3.2) and d.Y > -1 and d.Y < 6 then
						if CombatUtil.isProtected(t.model) then
							if now - (e.lastBlock or 0) > 1 then e.lastBlock = now fxEvent:FireAllClients("block", t.root.Position, t.model) end
						elseif ItemHandler.mimicChomp then
							e.chomping = true
							ItemHandler.mimicChomp(e, t)
							break
						end
					end
				end
			end
		elseif e.kind == "frost" then -- v143 Snowman: a freezing aura; stay too long and you freeze solid
			if not e.announced then e.announced = true fxEvent:FireAllClients("frostOn", e.model, e.pos, p.radius or 12, p.life or 10) end
			if now - e.t0 > (p.life or 10) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.frostStep then
				ItemHandler.frostStep(e, now)
			end
		elseif e.kind == "rain" then -- v143 Rain Cloud: chases the nearest enemy, rains on them, ZAP at the end
			if not e.announced then e.announced = true fxEvent:FireAllClients("rainOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) then
				removePlaced(e, 0.5)
				table.remove(placed, i)
				if ItemHandler.rainZap then ItemHandler.rainZap(e) end
			elseif ItemHandler.rainStep then
				ItemHandler.rainStep(e, now)
			end
		elseif e.kind == "sun" then -- v145 Sunflower: the owner basks near it
			if not e.announced then e.announced = true fxEvent:FireAllClients("sunOn", e.model, e.owner, e.pos, p.radius or 9, p.life or 15) end
			if now - e.t0 > (p.life or 15) then
				removePlaced(e)
				table.remove(placed, i)
			elseif e.owner and e.owner.Parent and now - (e.lastT or 0) >= 0.2 then
				e.lastT = now
				local r = e.owner:FindFirstChild("HumanoidRootPart")
				if r then
					local d = r.Position - e.pos
					local inside = Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 9) and math.abs(d.Y) < 10
					if inside then e.owner:SetAttribute("SOPSunUntil", now + 0.45) end
					if inside ~= (e.inside == true) then e.inside = inside fxEvent:FireAllClients("sunIn", e.owner, inside) end
				end
			end
		elseif e.kind == "top" then -- v145 Spinning Top: a whirlpool, then everyone flung off
			if not e.announced then e.announced = true fxEvent:FireAllClients("topSpin", e.model, e.pos, p.life or 3.5, p.radius or 10) end
			if now - e.t0 > (p.life or 3.5) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
				if ItemHandler.topFling then ItemHandler.topFling(e) end
			elseif ItemHandler.topStep then
				ItemHandler.topStep(e, now)
			end
		elseif e.kind == "tape" then -- v148 Traffic Cones: run into the tape and you trip
			if now - e.t0 > (p.life or 20) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.6) and ItemHandler.tapeStep then
				ItemHandler.tapeStep(e, now)
			end
		elseif e.kind == "lava" then -- v148 Lava Lamp: lobs lava blobs around
			if not e.announced then e.announced = true fxEvent:FireAllClients("lavaOn", e.model, p.life or 4.5) end
			if now - e.t0 > (p.life or 4.5) then
				removePlaced(e, 0.8)
				table.remove(placed, i)
			elseif now - (e.lastBlob or 0) >= (p.every or 0.35) and ItemHandler.lavaBlob then
				e.lastBlob = now
				ItemHandler.lavaBlob(e)
			end
		elseif e.kind == "robot" then -- v149 Toy Robot: marches straight on, bulldozing
			if not e.announced then e.announced = true fxEvent:FireAllClients("robotOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) or (e.falling and now - (e.fallT or now) > 2.5) then
				fxEvent:FireAllClients("robotOff", e.model, e.rpos or e.pos)
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.robotStep then
				ItemHandler.robotStep(e, now)
			end
		elseif e.kind == "belt" then -- v149 Hot Dog: mustard conveyor
			if not e.announced then e.announced = true fxEvent:FireAllClients("beltOn", e.model, e.dir, p.life or 10, p.speed or 21) end
			if now - e.t0 > (p.life or 10) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.beltStep then
				ItemHandler.beltStep(e, now)
			end
		elseif e.kind == "teddy" then -- v150 Teddy Bear: a substitute for its owner's next hit
			if not e.announced then
				e.announced = true
				ItemHandler.teddyOf = ItemHandler.teddyOf or setmetatable({}, { __mode = "k" })
				if e.owner then ItemHandler.teddyOf[e.owner] = e end
				fxEvent:FireAllClients("teddySet", e.model, e.owner, p.life or 15)
			end
			if now - e.t0 > (p.life or 15) then
				if ItemHandler.teddyOf and e.owner and ItemHandler.teddyOf[e.owner] == e then ItemHandler.teddyOf[e.owner] = nil end
				removePlaced(e)
				table.remove(placed, i)
			end
		elseif e.kind == "board" then -- v151 Skateboard: the first enemy to step on rides it away
			if e.rideDone or now - e.t0 > (p.life or 20) then
				removePlaced(e, e.rideDone and 0.3 or 0)
				table.remove(placed, i)
			elseif e.rider then
				if ItemHandler.boardStep then ItemHandler.boardStep(e, now) end
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 1.7) and d.Y > 0 and d.Y < 5.5 and not CombatUtil.isProtected(t.model) then
						e.rider = t
						e.rideT = now
						e.lastT = now
						if e.knocker then KnockTag:tag(t.model, e.knocker) end
						fxEvent:FireAllClients("boardRide", t.model, e.model, p.rideTime or 1.8)
						stats.hits += 1
						break
					end
				end
			end
		elseif e.kind == "pin" then -- v148 Bowling Pin: the first enemy who bumps it topples, domino chain
			if e.done then
				removePlaced(e, 0.8)
				table.remove(placed, i)
			elseif now - e.t0 > (p.life or 20) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2) and d.Y > -1 and d.Y < 6 and not CombatUtil.isProtected(t.model) then
						e.done = true
						if ItemHandler.pinStrike then ItemHandler.pinStrike(e, t) end
						break
					end
				end
			end
		elseif e.kind == "shroom" then -- v141 Bounce Shroom: bounce whoever steps on it onto the nearest other person
			if now - e.t0 > (p.life or 15) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.5) then
				e.cd = e.cd or {}
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, (p.radius or 1.9) + 6)) do -- (3D distance: the root is ~3 above the cap)
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 1.9) and d.Y > 0 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
						e.cd[t.model] = now + (p.rearm or 1.5)
						if ItemHandler.shroomBounce then ItemHandler.shroomBounce(e, t) end
					end
				end
			end
		elseif e.kind == "mine" then -- v139 Bomb Bag land mine
			if now - e.t0 > (p.mineLife or 20) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.8) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.trigger or 3.5) and d.Y > -2 and d.Y < 6 then
						removePlaced(e)
						table.remove(placed, i)
						blast(e.def.id, p, e.pos + Vector3.new(0, 1, 0), CombatUtil.selfEx(e), e.knocker, e.ownerId, nil)
						fxEvent:FireAllClients("mineBoom", e.pos)
						break
					end
				end
			end
		elseif e.kind == "flipper" then -- v139 Pinball Flipper: flips whoever comes close, swats shots back
			if now - e.t0 > (p.life or 15) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.5) then
				e.cd = e.cd or {}
				local fwd = e.model:GetPivot().LookVector
				local side = Vector3.new(-fwd.Z, 0, fwd.X) -- the flick goes sideways across the paddle
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 4.5) and d.Y > -2 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
						e.cd[t.model] = now + (p.rearm or 0.8)
						local dir = (side + fwd * 0.6)
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, dir, p.knock or 50, p.lift or 0.45, e.knocker) then
							fxEvent:FireAllClients("flip", e.pos, t.model, e.model)
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 50)
						end
					end
				end
				local act = ItemHandler._active
				if act and ItemHandler._launch then
					local swats = {}
					for id, pr in pairs(act) do
						if pr.shooter ~= e.owner and pr.prev and (pr.prev - (e.pos + Vector3.new(0, 1.5, 0))).Magnitude <= (p.swat or 6) and pr.def.proj.path ~= "boomerang" then
							table.insert(swats, { id = id, pr = pr })
						end
					end
					for _, sw in ipairs(swats) do
						local pr = sw.pr
						act[sw.id] = nil
						fxEvent:FireAllClients("projEnd", sw.id, pr.prev, Vector3.new(0, 1, 0), "reflect", e.model)
						local back = pr.origin - pr.prev
						if back.Magnitude > 0.5 then
							ItemHandler._launch(pr.def, e.owner, e.knocker, e.ownerId, pr.prev + back.Unit * 1.5, (back.Unit + Vector3.new(0, 0.05, 0)).Unit, 1, 0)
						end
						fxEvent:FireAllClients("flip", e.pos, nil, e.model)
					end
				end
			end
		elseif e.kind == "snail" then -- v138 Snail: creeps after the nearest enemy; touch = BOOM
			if now - e.t0 > (p.life or 20) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.8) then
				e.lastT = e.lastT or now
				local best, bd = nil, p.sight or 60
				for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
					local dd = (t.root.Position - e.pos).Magnitude
					if dd < bd then best, bd = t, dd end
				end
				if best then
					local to = best.root.Position - e.pos
					local fl = Vector3.new(to.X, 0, to.Z)
					if fl.Magnitude <= (p.touch or 2.4) and math.abs(to.Y) < 5 then
						removePlaced(e)
						table.remove(placed, i)
						blast(e.def.id, p, e.pos + Vector3.new(0, 1, 0), CombatUtil.selfEx(e), e.knocker, e.ownerId, nil)
						fxEvent:FireAllClients("snailBoom", e.pos)
					elseif fl.Magnitude > 0.5 then
						local sdt = math.min(0.2, now - (e.lastT or now)) -- (stepPlaced runs every ~0.05 s; dt is one frame)
						local np = e.pos + fl.Unit * math.min((p.speed or 4.5) * sdt, fl.Magnitude)
						local g = ItemHandler.groundUnderAny and ItemHandler.groundUnderAny(e.model, np + Vector3.new(0, 2.5, 0), 6)
						if g then -- only crawl where there is ground (it won't follow you off a pillar edge)
							e.pos = g.Position
							e.model:PivotTo(CFrame.lookAt(e.pos, e.pos + fl.Unit))
						end
						e.lastT = now
					end
				end
			end
		elseif e.kind == "jelly" then -- v138 Jelly: anyone flying through it is caught and stops dead
			if now - e.t0 > (p.life or 15) then
				removePlaced(e)
				table.remove(placed, i)
			else
				e.cd = e.cd or {}
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, (p.radius or 3.4) + 4)) do
					local d = t.root.Position - e.pos
					local v = t.root.AssemblyLinearVelocity
					local fast = Vector3.new(v.X, 0, v.Z).Magnitude >= (p.speedMin or 22) or t.root:FindFirstChild("SOPItemKnock") ~= nil
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 3.4) and d.Y > -2 and d.Y < 6 and fast and now >= (e.cd[t.model] or 0) then
						e.cd[t.model] = now + 0.5
						for _, n in ipairs({ "SOPItemKnock", "SOPDough", "SOPPuff", "SOPRecoil", "SOPIceSlide" }) do local o = t.root:FindFirstChild(n) if o then o:Destroy() end end
						pcall(function() t.root.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 0) * 0.2, 0) end)
						fxEvent:FireAllClients("jellyCatch", e.pos, t.model, e.model)
					end
				end
			end
		elseif e.kind == "cactus" then -- v134 Cactus: a prickly bumper; touch it and you bounce off (anyone but the owner)
			if now - e.t0 > (p.life or 15) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.4) then
				e.cd = e.cd or {}
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					local fl = Vector3.new(d.X, 0, d.Z)
					if fl.Magnitude <= (p.radius or 2.3) and d.Y > -1 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
						e.cd[t.model] = now + (p.rearm or 0.7)
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, fl.Magnitude > 0.2 and fl or Vector3.new(1, 0, 0), p.knock or 36, p.lift or 0.35, e.knocker) then
							fxEvent:FireAllClients("prick", e.pos, t.model, e.model)
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 36)
						end
					end
				end
			end
		elseif e.kind == "rake" then -- v134 Garden Rake: step on it, WHACK, dizzy
			if now - e.t0 > (p.life or 30) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2) and d.Y > -1 and d.Y < 5 then
						fxEvent:FireAllClients("rake", e.pos, t.model, e.model)
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif ItemHandler.dizzyOn then
							ItemHandler.dizzyOn(t, p.dizzy or 2.5, e.knocker)
							stats.hits += 1
						end
						removePlaced(e, 0.8)
						table.remove(placed, i)
						break
					end
				end
			end
		elseif e.kind == "disco" then -- v134 Disco Ball: everyone under it sways side to side on the beat
			if now - e.t0 > (p.life or 5) then
				removePlaced(e)
				table.remove(placed, i)
			else
				e.beats = e.beats or 0
				if now - e.t0 >= e.beats * (p.beat or 0.5) then
					e.beats += 1
					if ItemHandler.discoBeat then ItemHandler.discoBeat(e) end
				end
			end
		elseif e.kind == "crab" then -- v155 Crab: scuttles sideways back and forth, pinching
			if not e.announced then e.announced = true fxEvent:FireAllClients("crabOn", e.model, p.life or 14) end
			if now - e.t0 > (p.life or 14) then
				fxEvent:FireAllClients("crabOff", e.model, e.pos)
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.crabStep then
				ItemHandler.crabStep(e, now)
			end
		elseif e.kind == "dish" then -- v155 Satellite Dish: the owner's shots get a satellite lock
			if not e.announced then
				e.announced = true
				fxEvent:FireAllClients("dishOn", e.model, e.owner, p.life or 14)
			end
			if now - e.t0 > (p.life or 14) then
				if ItemHandler.uplinkOf and e.owner and ItemHandler.uplinkOf[e.owner] == e then ItemHandler.uplinkOf[e.owner] = nil end
				if e.owner and e.owner.Parent then e.owner:SetAttribute("SOPUplinkUntil", nil) end
				fxEvent:FireAllClients("dishOff", e.model)
				removePlaced(e, 0.2)
				table.remove(placed, i)
			elseif e.owner and e.owner.Parent and now - e.t0 >= (p.armTime or 0.4) then
				ItemHandler.uplinkOf = ItemHandler.uplinkOf or setmetatable({}, { __mode = "k" })
				ItemHandler.uplinkOf[e.owner] = e
				e.owner:SetAttribute("SOPUplinkUntil", now + 0.3)
			end
		elseif e.kind == "penguin" then -- v156 Penguin: bodyguard, belly-slides into anyone who gets close
			if not e.announced then e.announced = true fxEvent:FireAllClients("penguinOn", e.model, e.owner, p.life or 15) end
			if now - e.t0 > (p.life or 15) or (e.slamsDone or 0) >= (p.slams or 3) or not (e.owner and e.owner.Parent) then
				fxEvent:FireAllClients("penguinOff", e.model, e.pos)
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.penguinStep then
				ItemHandler.penguinStep(e, now)
			end
		elseif e.kind == "windmill" then -- v156 Pinwheel: a wind arm sweeps round
			if not e.announced then e.announced = true fxEvent:FireAllClients("windmillOn", e.model, e.pos, p.radius or 12, p.period or 2.2, p.life or 10) end
			if now - e.t0 > (p.life or 10) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.windmillStep then
				ItemHandler.windmillStep(e, now)
			end
		elseif e.kind == "gumball" then -- v157 Gumball Machine: random flavours at the nearest enemy
			if not e.announced then e.announced = true fxEvent:FireAllClients("gumballOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.5) and now - (e.lastShot or 0) >= (p.every or 0.9) and ItemHandler.gumballShot then
				ItemHandler.gumballShot(e, now)
			end
		elseif e.kind == "catapult" then -- v157 Catapult: sky trap
			if e.fired or now - e.t0 > (p.life or 20) then
				removePlaced(e, e.fired and 0.8 or 0)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.trigger or 3.4) and d.Y > -1 and d.Y < 6 then
						if CombatUtil.isProtected(t.model) then
							if now - (e.lastBlock or 0) > 1 then e.lastBlock = now fxEvent:FireAllClients("block", t.root.Position, t.model) end
						elseif ItemHandler.catapultFling then
````
