-- TemporalStasisServer (Tab, SOP Test v390 candidate, Oct 21 2026): CHRONOS's Q blessing "TEMPORAL STASIS", server side.
-- The owner's spec (Oct 21, 2:31 PM) replaces Time Warp. Server-authoritative: the client only says "begin"; this script runs the cast
-- clock, the interrupt, who is caught, the stasis itself, its end and every cooldown.
-- Numbers + the state machine: ReplicatedStorage.TemporalStasisConfig (tested off-line).
--   * Cast 1.5 s: he stands still (speed 0, no jump) thumbing the watch open; clients get "cast" (chime, ticking, the watch).
--   * Interrupt: any recorded hit on him during the cast (KnockTag writes LastKnockTime for every item, blessing and bot push) or being
--     shoved more than SHOVE_DRIFT studs -> cancelled, "Interrupted!", Q waits 8 s.
--   * Stasis: every other fighter (players in the round AND bots) whose root is inside the 35-stud dial (flat, +-14 studs height) and
--     is not protected (shield / Sloth Hibernate / mid-Belly-Flop are skipped, like every ability) is frozen for 3.5 s: root anchored
--     (true stasis, even mid-air), WalkSpeed 0 + no jump through CombatUtil, items refused (ItemHandler reads SOPTimeStopUntil, the
--     same flag as the Clock Bomb), blessings refused (KitAbilityHandler reads it too). A Tank is frozen for half (CombatUtil.knockback
--     Scale, like every knockback). Someone already stopped in time (a Clock Bomb or another Chronos) is left alone - no stacking.
--     When it ends they carry on with the velocity they had (time resumes), and clients get "thaw" (glass shatter / rewind).
--   * Cooldown 40 s from the dial (UseKitAbility's own cooldown message, so the Q square / BLESSING button count it down).
--   * Cleanup: death, leaving the round, round end, morphing out or leaving the game cancel a cast; every frozen fighter is released
--     by its own timer (and at once if the round ends or they leave).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Config = require(RS:WaitForChild("TemporalStasisConfig", 10))
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local KnockTag = require(SSS:WaitForChild("KnockTag", 10))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))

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

local data = {} -- [Player] = { st, char, root, hum, home, conns }
local frozen = setmetatable({}, { __mode = "k" }) -- [Model] = { tok, root, hum, v, untilT }
local function now() return os.clock() end
local function serverNow() return workspace:GetServerTimeNow() end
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
	if (char:GetAttribute("SOPTimeStopUntil") or 0) > now() then return false end -- frozen in time himself
	return true
end
-- msg: a string = a fail toast on the Q square ("Interrupted!"); true = silent (no toast, and SOPKitSoundFeel skips its cast sound -
-- used for the cast-start / refusal / cancel updates so the old cast punch only plays when the dial actually lands)
local function sendCooldown(player, seconds, msg)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, msg) end) end
end

-- ===== the cast =====
local function clearCast(d)
	for _, c in ipairs(d.conns) do pcall(function() c:Disconnect() end) end
	d.conns = {}
	if d.hum and d.hum.Parent then pcall(CombatUtil.clearMod, d.hum, "chronos_cast") end
	if d.char and d.char.Parent then pcall(function() d.char:SetAttribute("StasisCast", nil) end) end
	d.char, d.root, d.hum, d.home = nil, nil, nil, nil
end

local interrupt, cancel, fire -- forward

local function startCast(player, d)
	local char, root, hum = charParts(player)
	d.char, d.root, d.hum = char, root, hum
	d.home = root.Position
	CombatUtil.setMod(hum, "chronos_cast", { freeze = true, noJump = true }) -- cleared by clearCast (no duration)
	char:SetAttribute("StasisCast", serverNow()) -- clients + Animate: the cast pose / watch / chime from this clock
	table.insert(d.conns, char:GetAttributeChangedSignal("LastKnockTime"):Connect(function()
		if char:GetAttribute("LastKnockTime") then interrupt(player, "hit") end
	end))
	table.insert(d.conns, hum.Died:Connect(function() cancel(player, "died") end))
	table.insert(d.conns, char.AncestryChanged:Connect(function(_, parent) if parent == nil then cancel(player, "removed") end end))
	fxRemote:FireAllClients("cast", char, serverNow(), Config.CAST_TIME)
	sendCooldown(player, Config.CAST_TIME, true)
end

function cancel(player, _why)
	local d = data[player]
	if not d then return end
	local was = d.st:cancel()
	local char = d.char
	if was or d.char then clearCast(d) end
	if was and char then fxRemote:FireAllClients("cancel", char) sendCooldown(player, 0.2, true) end
end

function interrupt(player, why)
	local d = data[player]
	if not d or d.st.phase ~= "casting" then return end
	local char, root = d.char, d.root
	if not d.st:interrupt(now()) then return end
	clearCast(d)
	if char and char.Parent then
		char:SetAttribute("StasisInterrupt", serverNow())
		fxRemote:FireAllClients("interrupt", char, root and root.Position or nil, why)
	end
	sendCooldown(player, Config.INTERRUPT_COOLDOWN, "Interrupted!")
end

-- ===== the stasis =====
local function release(model, tok)
	local f = frozen[model]
	if not f or f.tok ~= tok then return end
	frozen[model] = nil
	pcall(function()
		if f.hum and f.hum.Parent then CombatUtil.clearMod(f.hum, "chronos_stasis") end
		if model.Parent then
			if (model:GetAttribute("SOPTimeStopUntil") or 0) <= f.untilT + 0.05 then model:SetAttribute("SOPTimeStopUntil", nil) end
			model:SetAttribute("ChronosStasis", nil)
		end
		if f.root and f.root.Parent then
			f.root.Anchored = false
			f.root.AssemblyLinearVelocity = f.v -- time resumes: they carry on exactly as they were moving
		end
	end)
	fxRemote:FireAllClients("thaw", model)
end

local function freezeOne(player, e, center)
	local model, root, hum = e.model, e.root, e.hum
	if frozen[model] then return false end
	if (model:GetAttribute("SOPTimeStopUntil") or 0) > now() then return false end -- already stopped in time: no stacking
	local dur = Config.stasisTime(CombatUtil.knockbackScale(model))
	local v = Vector3.zero
	pcall(function() v = root.AssemblyLinearVelocity end)
	local tok = {}
	local untilT = now() + dur
	frozen[model] = { tok = tok, root = root, hum = hum, v = v, untilT = untilT }
	CombatUtil.setMod(hum, "chronos_stasis", { freeze = true, noJump = true }, dur)
	model:SetAttribute("SOPTimeStopUntil", untilT) -- items (ItemHandler) + blessings (KitAbilityHandler) refuse while frozen
	model:SetAttribute("ChronosStasis", serverNow() + dur) -- clients: grey tint + cyan ticking until this server time
	root.Anchored = true
	KnockTag:tag(model, player)
	task.delay(dur, function() release(model, tok) end)
	pcall(function() hum.Died:Once(function() release(model, tok) end) end)
	return true, dur
end

local function dialCenter(char, root)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { char }
	local fx = workspace:FindFirstChild("AbilityFX") if fx then table.insert(ex, fx) end
	local bots = workspace:FindFirstChild("Bots") if bots then table.insert(ex, bots) end
	p.FilterDescendantsInstances = ex
	p.RespectCanCollide = true
	local res = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), p)
	if res then return res.Position end
	return root.Position - Vector3.new(0, 3, 0)
end

function fire(player)
	local d = data[player]
	local char, root = d and d.char, d and d.root
	clearCast(d)
	if not (char and char.Parent and root and root.Parent) then return end
	local center = dialCenter(char, root)
	local caught, blocked = {}, {}
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		if Config.inDial(center, e.root.Position) then
			if CombatUtil.isProtected(e.model) then
				table.insert(blocked, e.model)
			else
				local ok, dur = freezeOne(player, e, center)
				if ok then table.insert(caught, { e.model, dur }) end
			end
		end
	end
	char:SetAttribute("StasisFire", serverNow()) -- Animate: the release pose
	fxRemote:FireAllClients("stasis", char, center, Config.RADIUS, caught, blocked, serverNow())
	sendCooldown(player, Config.COOLDOWN)
end

-- ===== per-frame checks while casting =====
RunService.Heartbeat:Connect(function()
	local t = now()
	for player, d in pairs(data) do
		if d.st.phase == "casting" then
			if not eligible(player) or not (d.root and d.root.Parent) then
				cancel(player, "ineligible")
			else
				local home, p = d.home, d.root.Position
				if home and Vector3.new(p.X - home.X, 0, p.Z - home.Z).Magnitude > Config.SHOVE_DRIFT then
					interrupt(player, "shoved")
				elseif d.st:tick(t) == "fire" then
					fire(player)
				end
			end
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
local function releaseAll(model)
	local f = frozen[model]
	if f then release(model, f.tok) end
end
local function hookPlayer(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then
			cancel(player, "round over")
			local d = data[player] if d then d.st:reset() end
			if player.Character then releaseAll(player.Character) end
		end
	end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
		if player:GetAttribute("RoundFrozen") then cancel(player, "frozen") end
	end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() cancel(player, "morph") end)
	player.CharacterRemoving:Connect(function(c) cancel(player, "respawn") releaseAll(c) end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, pl in ipairs(Players:GetPlayers()) do hookPlayer(pl) end
Players.PlayerRemoving:Connect(function(player)
	cancel(player, "left")
	if player.Character then releaseAll(player.Character) end
	data[player] = nil
end)
