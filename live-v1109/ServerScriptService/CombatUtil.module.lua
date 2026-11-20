-- CombatUtil (assistant, v43 Oct 10 2026): shared server-side targeting for kit abilities and round items.
-- Bots are part of the real game (the owner 10:04 AM Oct 10: "give the items stuff and powers yes"), so every
-- ability/item that hits "other players" now hits bots (Workspace.Bots) too, with the same server-side checks.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CombatUtil = {}

-- Every living fighter except the one whose model is excludeModel.
-- Entry: { model = Model, root = BasePart, hum = Humanoid, player = Player|nil, isBot = bool }
function CombatUtil.getTargets(excludeModel)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		if char and char ~= excludeModel and p:GetAttribute("InRound") then
			local root = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				table.insert(list, { model = char, root = root, hum = hum, player = p, isBot = false })
			end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, m in ipairs(bots:GetChildren()) do
			if m:IsA("Model") and m ~= excludeModel then
				local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
				local hum = m:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					table.insert(list, { model = m, root = root, hum = hum, player = nil, isBot = true })
				end
			end
		end
	end
	return list
end

-- All targets within radius of pos (optional filter(entry) -> bool).
function CombatUtil.inRadius(pos, excludeModel, radius, filter)
	local out = {}
	for _, e in ipairs(CombatUtil.getTargets(excludeModel)) do
		if (e.root.Position - pos).Magnitude <= radius and (not filter or filter(e)) then table.insert(out, e) end
	end
	return out
end

-- Nearest target strictly closer than maxDist (optional filter). Returns entry, distance.
function CombatUtil.nearest(pos, excludeModel, maxDist, filter)
	local best, bestD = nil, maxDist
	for _, e in ipairs(CombatUtil.getTargets(excludeModel)) do
		local d = (e.root.Position - pos).Magnitude
		if d < bestD and (not filter or filter(e)) then best, bestD = e, d end
	end
	return best, bestD
end

-- ===== v44: protection (Shield item, Builderman Fortify, Sloth hibernation) =====
-- Our own shields are ForceFields named SHIELD_NAME (so a spawn ForceField doesn't count). A protected fighter is
-- immune to knockback, pull, swap, freeze, slow and Judas while it lasts.
CombatUtil.SHIELD_NAME = "SOPShield"
-- ===== Nov 12 2026 (assistant, overnight lead): the OG SHIELD's forward BARRIER (switch ReplicatedStorage.ShieldBarrierNov12) =====
-- A raised Shield is no longer an all-sides ForceField: it is a curved wall in FRONT of the holder (character attribute SOPBarrierUp,
-- the root's facing). barrierBlocks(model, fromPos) = true when a hit coming FROM fromPos would hit that wall:
--   inside the front arc (BARRIER_COS, about +-70 deg), not from steeply above/below, and not from someone standing INSIDE the wall
--   (closer than BARRIER_INSIDE studs: walk up close and you get around it). Every input replicates (attribute + root CFrame),
--   so the client preview (B1SwapRule) asks the same question.
CombatUtil.BARRIER_COS = math.cos(math.rad(62)) -- Nov 12: matches the Blender wall (120 deg arc + a little edge): what you see is what blocks
CombatUtil.BARRIER_INSIDE = 3.0
function CombatUtil.barrierBlocks(model, fromPos)
	if typeof(model) ~= "Instance" or typeof(fromPos) ~= "Vector3" then return false end
	if model:GetAttribute("SOPBarrierUp") ~= true then return false end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local v = fromPos - root.Position
	local flat = Vector3.new(v.X, 0, v.Z)
	local d = flat.Magnitude
	if d < CombatUtil.BARRIER_INSIDE then return false end
	if math.abs(v.Y) > d * 1.6 + 3 then return false end
	local lv = root.CFrame.LookVector
	local f = Vector3.new(lv.X, 0, lv.Z)
	if f.Magnitude < 0.05 then return false end
	return f.Unit:Dot(flat / d) >= CombatUtil.BARRIER_COS
end
function CombatUtil.isProtected(model, fromPos)
	if not model then return false end
	if fromPos ~= nil and CombatUtil.barrierBlocks(model, fromPos) then return true end
	if model:FindFirstChild(CombatUtil.SHIELD_NAME) then return true end
	if model:GetAttribute("SlothImmune") then return true end
	if model:GetAttribute("BellyFlopAir") then return true end
	if model:GetAttribute("PhantomPhase") then return true end -- task 4bf8c332 (Oct 23 2026): a phasing Phantom is a ghost, knockback passes through -- SOP v350: a Tank flying his Belly Flop can't be knocked off course
	local p = Players:GetPlayerFromCharacter(model)
	if p and p:GetAttribute("SlothImmune") then return true end
	return false
end
function CombatUtil.notProtected(e) return not CombatUtil.isProtected(e.model) end
-- add a visible shield for `duration` seconds (refreshes an existing one)
function CombatUtil.addShield(model, duration)
	local ff = model:FindFirstChild(CombatUtil.SHIELD_NAME)
	if not ff then
		ff = Instance.new("ForceField")
		ff.Name = CombatUtil.SHIELD_NAME
		ff.Visible = true
		ff.Parent = model
	end
	local token = {}
	CombatUtil._shieldTok = CombatUtil._shieldTok or setmetatable({}, { __mode = "k" })
	CombatUtil._shieldTok[ff] = token
	ff:SetAttribute("SOPShieldTimed", true) -- v278: a timed (Fortify / bubble) shield is running on this ForceField
	task.delay(duration, function()
		if CombatUtil._shieldTok[ff] == token and ff.Parent then
			ff:SetAttribute("SOPShieldTimed", nil)
			-- v278: a raised Shield item still holds this ForceField; it removes it when lowered
			if ff:GetAttribute("MeterItem") or ff:GetAttribute("MeterHeld") then return end
			ff:Destroy()
		end
	end)
	return ff
end

-- ===== v44: ONE speed system =====
-- Every speed/jump effect is a named, timed modifier on the Humanoid. The base WalkSpeed/JumpPower is captured when the first
-- modifier starts and restored when the last one ends, so effects can never overwrite each other's "saved" speed.
-- Speed = (base + sum of add) * product of mult; slows (mult < 1) never go below MIN_SLOWED; any freeze = 0.
-- Re-applying an active modifier refreshes its own timer (no stacking of the same effect); a freeze can't be extended.
CombatUtil.MIN_SLOWED = 6
local S = setmetatable({}, { __mode = "k" }) -- [Humanoid] = { base, baseJump, mods = { [id] = { spec, untilT, token } }, anchoredRoot }

-- (task d4ad5080, sweep) a body Chronos holds in Temporal Stasis stays anchored: letting go of our own hold (a Sloth waking up
-- mid-freeze) used to unanchor it until the stasis loop pinned it again. TemporalStasisServer lets it go itself when time resumes.
local function stasisHeld(root)
	local m = root.Parent
	return m ~= nil and type(m:GetAttribute("ChronosStasis")) == "number"
end
local function recompute(hum)
	local st = S[hum]
	if not st then return end
	local n = 0
	for _ in pairs(st.mods) do n += 1 end
	if n == 0 then
		if hum.Parent then
			hum.WalkSpeed = st.base
			hum.JumpPower = st.baseJump
			if st.baseJumpH then hum.JumpHeight = st.baseJumpH end -- v96: Energy Drink (jumpMult) restores the jump height
			if st.platformStand then hum.PlatformStand = false end
		end
		if st.anchoredRoot and st.anchoredRoot.Parent and not stasisHeld(st.anchoredRoot) then st.anchoredRoot.Anchored = false end
		S[hum] = nil
		hum:SetAttribute("SOP_SpeedMods", nil)
		return
	end
	local add, mult, jumpAdd, freeze, noJump, anchor, slowed, pstand = 0, 1, 0, false, false, nil, false, false
	local jumpMult = 1 -- v96: height multiplier (players use JumpHeight: StarterPlayer.CharacterUseJumpPower is false)
	for _, m in pairs(st.mods) do
		local s = m.spec
		add += s.add or 0
		if s.mult then mult *= s.mult if s.mult < 1 then slowed = true end end
		jumpAdd += s.jumpAdd or 0
		if s.jumpMult then jumpMult *= s.jumpMult end
		if s.freeze then freeze = true end
		if s.noJump then noJump = true end
		if s.anchor then anchor = s.anchor end
		if s.platformStand then pstand = true end
	end
	local speed = (st.base + add) * mult
	if slowed then speed = math.max(CombatUtil.MIN_SLOWED, speed) end
	if freeze then speed = 0 end
	hum.WalkSpeed = speed
	hum.JumpPower = noJump and 0 or ((st.baseJump + jumpAdd) * math.sqrt(jumpMult))
	if st.baseJumpH then hum.JumpHeight = st.baseJumpH * jumpMult end
	if pstand then hum.PlatformStand = true st.platformStand = true
	elseif st.platformStand then hum.PlatformStand = false st.platformStand = false end
	if anchor and anchor.Parent then
		anchor.Anchored = true
		st.anchoredRoot = anchor
	elseif st.anchoredRoot then
		if st.anchoredRoot.Parent and not stasisHeld(st.anchoredRoot) then st.anchoredRoot.Anchored = false end
		st.anchoredRoot = nil
	end
	hum:SetAttribute("SOP_SpeedMods", n)
end

-- spec: { add = n, mult = n, jumpAdd = n, jumpMult = n (v96, jump height x), freeze = bool, noJump = bool, anchor = BasePart, platformStand = bool, noExtend = bool }
-- duration nil = until clearMod. Returns false if refused (noExtend while active).
function CombatUtil.setMod(hum, id, spec, duration)
	if not hum or not hum.Parent then return false end
	do -- v163 Sombrero: siesta shade, nothing harmful sticks
		local ch = hum.Parent
		if ch and (ch:GetAttribute("SOPShadeUntil") or 0) > os.clock() and not CombatUtil.SHADE_OK[id]
			and (spec.freeze or spec.noJump or spec.platformStand or (spec.mult and spec.mult < 1)) then
			if CombatUtil.onShadeBlock then pcall(CombatUtil.onShadeBlock, ch, id) end
			return false
		end
	end
	local st = S[hum]
	if not st then
		st = { base = hum.WalkSpeed, baseJump = hum.JumpPower, baseJumpH = hum.JumpHeight, mods = {} }
		S[hum] = st
	end
	local existing = st.mods[id]
	if existing and spec.noExtend then return false end
	local token = {}
	st.mods[id] = { spec = spec, token = token }
	recompute(hum)
	if duration then
		task.delay(duration, function()
			local s2 = S[hum]
			if s2 and s2.mods[id] and s2.mods[id].token == token then
				s2.mods[id] = nil
				recompute(hum)
			end
		end)
	end
	return true
end
CombatUtil.SHADE_OK = { item_burrow = true, item_hat = true } -- (your own freezes: digging, hiding in the hat)
-- v163 Sombrero: drop every harmful modifier already on this humanoid
function CombatUtil.clearBad(hum)
	local st = hum and S[hum]
	if not st then return 0 end
	local n = 0
	for id, m in pairs(st.mods) do
		local sp = m.spec
		if not CombatUtil.SHADE_OK[id] and (sp.freeze or sp.noJump or sp.platformStand or (sp.mult and sp.mult < 1)) then st.mods[id] = nil n += 1 end
	end
	if n > 0 then recompute(hum) end
	return n
end
function CombatUtil.clearMod(hum, id)
	local st = hum and S[hum]
	if st and st.mods[id] then st.mods[id] = nil recompute(hum) end
end
function CombatUtil.hasMod(hum, id) local st = hum and S[hum] return st ~= nil and st.mods[id] ~= nil end
function CombatUtil.hasAnyMod(hum) return hum ~= nil and S[hum] ~= nil end
-- the WalkSpeed this humanoid returns to when every modifier has ended
function CombatUtil.baseSpeed(hum) local st = S[hum] return st and st.base or hum.WalkSpeed end
-- if something else legitimately changes the base (e.g. a kit is applied), record it
function CombatUtil.setBase(hum, speed, jump)
	local st = S[hum]
	if st then if speed then st.base = speed end if jump then st.baseJump = jump end recompute(hum)
	else if speed then hum.WalkSpeed = speed end if jump then hum.JumpPower = jump end end
end
-- drop every modifier now (round reset): unanchor what we anchored, leave WalkSpeed to the caller
function CombatUtil.clearAll(hum)
	local st = hum and S[hum]
	if not st then return end
	S[hum] = nil
	if st.anchoredRoot and st.anchoredRoot.Parent then st.anchoredRoot.Anchored = false end
	if st.platformStand and hum.Parent then hum.PlatformStand = false end
	hum:SetAttribute("SOP_SpeedMods", nil)
end
-- freeze: speed 0 + anchored root for `duration`; refused while already frozen (stacks never extend a freeze)
function CombatUtil.freeze(hum, root, duration)
	return CombatUtil.setMod(hum, "freeze", { freeze = true, anchor = root, noExtend = true }, duration)
end

-- v67 (the owner OK'd 3:27 PM Oct 10: "do Tank"): Tank is really heavy now. Every knockback/pull/launch velocity applied to
-- someone else goes through this scale: 0.65 (35% less) for a player whose kit is Tank, 1 for everyone else (bots have no kit).
-- SOP v347 (the owner, Oct 19 2:40 PM: "he super slow but tanky so he doesn't get knocked back a lot"): 0.5 = HALF the knockback
-- (items through ItemHandler.push, blessings, other Tanks' Belly Flops). A strong hit still moves him; water still kills him.
CombatUtil.TANK_KNOCKBACK = 0.5
-- v527 (the owner, Oct 27 10:38 PM: Berserker "2x less knockback" while his blessing runs): a body whose BerserkerRage attribute
-- (end time, os.clock, set by BerserkerRageServer) is still ahead takes CombatUtil.BERSERKER_KNOCKBACK (0.5) of it; stacks with Tank.
CombatUtil.BERSERKER_KNOCKBACK = CombatUtil.BERSERKER_KNOCKBACK or 0.5
function CombatUtil.knockbackScale(model)
	local pl = model and Players:GetPlayerFromCharacter(model)
	local s = 1
	if pl and pl:GetAttribute("CurrentKit") == "Tank" then s = CombatUtil.TANK_KNOCKBACK end
	if typeof(model) == "Instance" then
		local rage = model:GetAttribute("BerserkerRage")
		if type(rage) == "number" and rage > os.clock() then s *= CombatUtil.BERSERKER_KNOCKBACK end
	end
	return s
end

-- ===== v200 SELF-AFFECT (work/rbx/SELF-AFFECT-PLAN.md) =====
-- An item flagged in ItemDefs.SelfAffect can catch its own owner. These helpers return what to pass as excludeModel:
-- the owner (still immune) or nil (everyone, owner included). Items without the flag get exactly the old answer.
CombatUtil.SELF_GRACE = 1.0 -- s after placing before a placed thing can catch its owner (ItemDefs.SelfGrace)
CombatUtil.SELF_LEAVE_MIN, CombatUtil.SELF_LEAVE_MAX = 4, 12 -- studs the owner must get away from it once
CombatUtil.SELF_MIN_FLIGHT = 0.06 -- a shot that bursts on its first frames (released into a wall / your feet) never catches the thrower
function CombatUtil.selfLeaveR(e)
	if e.selfLeaveR then return e.selfLeaveR end
	local d = e.def or {}
	if d.selfLeaveR then return d.selfLeaveR end
	local p = d.place or d
	local r = p.radius or p.trigger or p.reach or p.range or p.popR or p.wallR or 4.5
	if type(r) ~= "number" then r = 4.5 end
	return math.clamp(r + 1.5, CombatUtil.SELF_LEAVE_MIN, CombatUtil.SELF_LEAVE_MAX)
end
-- placed / zone entry e = { owner, def, t0, pos [, selfLeaveR] }: who to leave out right now.
-- Stepping out during the first second counts too; a chaser ("hunter") runs off after enemies, so it only has the 1 s grace.
function CombatUtil.selfEx(e)
	if not e then return nil end
	local owner = e.owner
	local sa = e.def and e.def.selfAffect
	if not sa or not owner then return owner end
	if e.ownerFree then return nil end
	local lr = sa == "hunter" and 0 or CombatUtil.selfLeaveR(e)
	if lr > 0 and not e.ownerLeft then
		local r = owner.Parent and owner:FindFirstChild("HumanoidRootPart")
		local pos = e.pos
		if not r or typeof(pos) ~= "Vector3" then
			e.ownerLeft = true
		else
			local d = r.Position - pos
			if Vector3.new(d.X, 0, d.Z).Magnitude > lr then e.ownerLeft = true end
		end
	end
	if os.clock() - (e.t0 or 0) < (e.def.selfGrace or CombatUtil.SELF_GRACE) then return owner end
	if lr <= 0 or e.ownerLeft then e.ownerFree = true return nil end
	return owner -- still standing in it since it was placed: it waits until they've stepped out once
end
-- a self-made zone (Coconut palm, Thermos column, Corn kernels, glue, caltrops): the same rule as a placed thing
function CombatUtil.selfZone(owner, def, pos, t0, leaveR)
	return { owner = owner, def = def, pos = pos, t0 = t0 or os.clock(), selfLeaveR = leaveR }
end
-- projectile pr: the area part of a shot/throw (the direct hit still never hits the shooter)
function CombatUtil.blastEx(pr)
	if not pr then return nil end
	local sa = pr.def and pr.def.selfAffect
	if (sa == "blast" or sa == "grace") and os.clock() - (pr.t0 or 0) > CombatUtil.SELF_MIN_FLIGHT then return nil end
	return pr.shooter
end
-- an area the user makes away from themselves (Dynamite boom, Snowflake beams, Tambourine skips, Ladder)
function CombatUtil.selfBlast(def, char)
	if def and def.selfAffect == "blast" then return nil end
	return char
end
-- true when `knocker` (a Player or a fighter Model) is the fighter `model` itself: no credit for hitting yourself
function CombatUtil.isSelfKnock(model, knocker)
	if not model or not knocker or typeof(knocker) ~= "Instance" then return false end
	if knocker == model then return true end
	return knocker:IsA("Player") and knocker.Character == model
end

-- ===== DAMAGE % (Smash Bros style) - assistant, Nov 10 2026, the owner 12:42 + 12:47 PM ("1% is a 0.01x increase in knockback, 100% is 2x") =====
-- Every fighter (player character or bot model) carries a damage % (attribute SOPDamagePct, 0..999). Every knock that really
-- lands is multiplied by (1 + %/100) using the % they had BEFORE that hit (0% = exactly the old knockback), then the hit adds
-- round(4 + base push * 0.14) % (min 3, max 20): a 46 stomp adds 10, a 56 Belly Flop 12, an 88 Hot Potato blast 16, a 118 Boxing
-- Glove 21 -> 20. (push/4 hit the cap on most live items, which push 72-118, and reached 100% in 4-5 hits; this curve keeps big
-- hits adding more but takes a typical mix of items + blessings 6-9 hits to reach 100%.)
-- Callers: ItemHandler.push (every item, every blessing push that goes through it, bot items), Tank's Belly Flop and Infinity's
-- orb (their own pushes). Existing rules stay and stack (Tank / raging Berserker x0.5, Sloth asleep / mid-flop / shielded = no knock).
-- Resets (ServerScriptService.SOPDamagePercentServer): spawn, death (water), InRound change, round start / intermission.
-- SWITCH: ReplicatedStorage.DamagePercent (BoolValue). false = multiplier 1 and no % gained = the old knockback, instantly.
CombatUtil.DMG_ATTR = "SOPDamagePct"
CombatUtil.DMG_BASE, CombatUtil.DMG_PER_POWER = 4, 0.14
CombatUtil.DMG_MIN, CombatUtil.DMG_MAX, CombatUtil.DMG_CAP = 3, 20, 999
local RS_DMG = game:GetService("ReplicatedStorage")
function CombatUtil.dmgOn()
	local v = RS_DMG:FindFirstChild("DamagePercent")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
function CombatUtil.dmgPct(model)
	if typeof(model) ~= "Instance" then return 0 end
	local v = model:GetAttribute(CombatUtil.DMG_ATTR)
	if type(v) ~= "number" or v ~= v then return 0 end
	return math.clamp(v, 0, CombatUtil.DMG_CAP)
end
function CombatUtil.dmgMult(model)
	if not CombatUtil.dmgOn() then return 1 end
	return 1 + CombatUtil.dmgPct(model) / 100
end
-- % one hit of base strength `power` adds
function CombatUtil.dmgGain(power)
	local p = math.abs(tonumber(power) or 0)
	if p ~= p or p <= 0 or p == math.huge then return 0 end
	return math.clamp(math.floor(CombatUtil.DMG_BASE + p * CombatUtil.DMG_PER_POWER + 0.5), CombatUtil.DMG_MIN, CombatUtil.DMG_MAX)
end
-- call ONCE where a knock really lands: returns the knockback multiplier (from the % before this hit) and adds this hit's %
function CombatUtil.dmgHit(model, power)
	if typeof(model) ~= "Instance" or not CombatUtil.dmgOn() then return 1 end
	local before = CombatUtil.dmgPct(model)
	local add = CombatUtil.dmgGain(power)
	-- Nov 10 2026 TUNE (TuneNov10b): a caller may say how much % its NEXT hit adds (Necromancer skeletons: 5). Read once, cleared here.
	local ov = CombatUtil._nextGain
	CombatUtil._nextGain = nil
	if type(ov) == "number" and ov == ov and ov >= 0 and CombatUtil.tuneOn() then add = math.floor(ov + 0.5) end
	if add > 0 then model:SetAttribute(CombatUtil.DMG_ATTR, math.min(CombatUtil.DMG_CAP, before + add)) end
	return (1 + before / 100) * CombatUtil.kbScale()
end
-- Nov 10 2026 balance: add % with NO knock (Judas's backstab). Same switch, same cap; returns the new %.
function CombatUtil.dmgAdd(model, amount)
	if typeof(model) ~= "Instance" or not CombatUtil.dmgOn() then return 0 end
	local a = tonumber(amount) or 0
	if a ~= a or a <= 0 or a == math.huge then return CombatUtil.dmgPct(model) end
	local v = math.min(CombatUtil.DMG_CAP, CombatUtil.dmgPct(model) + math.floor(a + 0.5))
	model:SetAttribute(CombatUtil.DMG_ATTR, v)
	return v
end
-- ===== TUNE Nov 10b (the owner 4:44 PM Nov 10: "the knockback is WAYYYY too much ... the core gameplay has 100% changed for the better") =====
-- His formula stays: knockback = base x (1 + %/100). Only the BASE gets smaller: every knock that lands through dmgHit (every item, every
-- blessing push, bots, Belly Flop, Infinity, Bubble Trap) is multiplied by ONE number, ReplicatedStorage.KnockbackScale (NumberValue,
-- 0.1..2, his tuning knob). The % a hit adds is NOT scaled (it still comes from the hit's base strength).
-- SWITCH: ReplicatedStorage.TuneNov10b (BoolValue). false = scale 1 and the v1001 numbers, instantly.
CombatUtil.KB_SCALE_DEFAULT = 0.6
function CombatUtil.tuneOn()
	local v = RS_DMG:FindFirstChild("TuneNov10b")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
function CombatUtil.kbScale()
	if not CombatUtil.tuneOn() then return 1 end
	local v = RS_DMG:FindFirstChild("KnockbackScale")
	local n = (v and v:IsA("NumberValue")) and v.Value or CombatUtil.KB_SCALE_DEFAULT
	if type(n) ~= "number" or n ~= n then return 1 end
	return math.clamp(n, 0.1, 2)
end
-- KNOCKFIX Nov 10c (assistant, the owner 10:18 PM Nov 10 'fix 2 1 and 3'; switch ReplicatedStorage.KnockFixNov10c, false = v1012 exactly)
-- kfOn(): the switch. kfNum(name, default): a number from an attribute on the switch (the owner can tune it live, like KnockbackScale),
-- nil when the switch is off. kfFallbackMult(model, power, before): the % multiplier for a blessing's BACKUP push (the plain
-- BodyVelocity it uses only when ItemHandler.push is missing or errored). It used to ignore the %; now it scales with % and adds %
-- exactly like every other push. `before` = the % read before ItemHandler.push was tried: if that failed call already counted the
-- hit, only the multiplier is applied (no double %).
function CombatUtil.kfOn()
	local v = RS_DMG:FindFirstChild("KnockFixNov10c")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
function CombatUtil.kfNum(name, default)
	if not CombatUtil.kfOn() then return nil end
	local v = RS_DMG:FindFirstChild("KnockFixNov10c")
	local n = v and tonumber(v:GetAttribute(name))
	if type(n) ~= "number" or n ~= n or n <= 0 or n > 300 then n = default end
	return n
end
function CombatUtil.kfFallbackMult(model, power, before)
	if typeof(model) ~= "Instance" or not CombatUtil.kfOn() or not CombatUtil.dmgOn() then return 1 end
	if type(before) == "number" and CombatUtil.dmgPct(model) ~= before then
		CombatUtil._nextGain = nil
		return (1 + math.clamp(before, 0, CombatUtil.DMG_CAP) / 100) * CombatUtil.kbScale()
	end
	local ok, m = pcall(CombatUtil.dmgHit, model, power)
	if ok and type(m) == "number" and m == m and m > 0 then return m end
	return 1
end
function CombatUtil.dmgReset(model)
	if typeof(model) == "Instance" and model.Parent then model:SetAttribute(CombatUtil.DMG_ATTR, 0) end
end

return CombatUtil
