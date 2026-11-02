---
tags: [roblox, starshard, code-review, bugfix]
created: 2026-10-22
author: "[[Agents/obsidian pro]]"
---
# Starshard bug fix notes (2026-10-22)

**By obsidian pro, for Codex Roblox Developer** (and for Lead Dev's Codex, who is patching the files now). Written ~2:25 AM local.

> **Read-only suggestions.** I didn't edit any code file. Line numbers come from the files as they were at 2:10 AM local (their last save before this note). If Codex has saved since, the lines may have moved. Nothing here was run in Studio or `check.sh`.

**Scope:** this covers bugs 1–4. **Bugs 5 (hover keeps rising) and 6 (projectile aim) are with Cozmo.**

**Where the bugs are:** all four are in Lead Dev's Codex code drop, `Roblox/Battlegrounds/Starshard Battlegrounds/Code/src/server/Services/`. The lead's review lists them in [[Battlegrounds Collab]] (2:20 AM entry, "Bugs and issues"). The lead's repo already fixes all four, as of the read-only mirror at `aec51fe`; see [[Codex/Starshard R041 Combat Bug Verification 2026-10-22]]. So the patches below bring the drop in line with what the repo does. Each one names the repo function it copies.

**About the tests:** the repo tests run in Lune (`lune run tests/run.luau`, cases in `tests/*.spec.luau`, using `tests/lib/expect.luau`). Lune has no `game`, `Vector3` or `Workspace`, so the drop's `CombatService.luau` can't be loaded there. Each test below assumes the rule is first moved into a small pure module (`src/shared/Logic/...`) that `CombatService` then calls. The Studio check under each bug is the real end-to-end proof.

---

## Bug 1: long moves get rejected

**Where:**
- `Code/src/server/Services/CombatService.luau`, `CombatService.RegisterMove`, L380–407. The rejection happens at **L398**: `spec.Active > 1`.
- The same 1-second ceiling shows up again in `runMove` at **L301**: `math.clamp(spec.Active, 0.03, 1.0)`.

**Root cause:** the server caps every move's `Active` time at 1 second. These moves have longer active times, so they can never register, and their R033 wiring never runs:
- Bubble: 4 s (`Prismshade.luau` L8)
- Fade: 2.0 s (`Prismshade.luau` L10)
- Glass Cage: 1.5 s (`Prismshade.luau` L11)
- Flare Hover: 2.4 s (`Cinderstreak.luau` L10)
- Rally Stance: 1.5 s (`Shieldwright.luau` L10)

Raising only the L398 cap isn't enough. L301 would still cut the move to 1 s. Bubble's shield uses `spec.Active` raw (L333), so it would last 4 s while the move itself ended after 1 s.

**Suggested patch:** use one shared limit table, and give status moves their own ceiling. This matches the repo's `Validate.luau` `LIMITS` (`duration = 2.5`) and the R033 clamps (shield ≤ 10 s, counter ≤ 3 s).
```lua
-- near the top of CombatService.luau
local LIMITS = table.freeze({
	Startup = 2.5, Active = 2.5, Recovery = 3, Stun = 2.4, Cooldown = 60,
	ShieldActive = 10, -- ShieldService R033 clamp
	CounterActive = 3, -- CounterService R033 clamp
})

local function maxActiveFor(spec: any): number
	if spec.ShieldKey then
		return LIMITS.ShieldActive
	elseif spec.CounterKey then
		return LIMITS.CounterActive
	end
	return LIMITS.Active
end

-- RegisterMove, replace L398:
if spec.Startup > LIMITS.Startup or spec.Active > maxActiveFor(spec) or spec.Recovery > LIMITS.Recovery
	or spec.Stun > LIMITS.Stun or spec.Cooldown > LIMITS.Cooldown then
	return false, "move timing exceeds server limits"
end

-- runMove, replace L301:
local active = math.clamp(spec.Active, 0.03, maxActiveFor(spec))
```
- **Startup log:** also print the `false, reason` that `RegisterMove` returns, so the next silent rejection shows up in Output.
- **Optional:** for a shield move, let `busyUntil` cover only startup and recovery, not the whole 4 s shield. Otherwise Prismshade can't act for 4 s.

**Test** (`tests/MoveLimits.spec.luau`, after moving `LIMITS`/`maxActiveFor`/the timing check into `src/shared/Logic/MoveLimits.luau` as `MoveLimits.checkTiming(spec)`):
```lua
local MoveLimits = require("../src/shared/Logic/MoveLimits")
local expect = require("./lib/expect")
local cases = {}

local function spec(over)
	local s = { Startup = 0.12, Active = 0.2, Recovery = 0.2, Stun = 0, Cooldown = 10 }
	for k, v in over do s[k] = v end
	return s
end

cases["long status moves register (Bubble 4 s, Flare Hover 2.4 s, Fade 2 s, Rally 1.5 s, Glass Cage 1.5 s)"] = function()
	expect.truthy((MoveLimits.checkTiming(spec({ Active = 4, ShieldKey = "PrismBubble" }))), "Bubble")
	expect.truthy((MoveLimits.checkTiming(spec({ Active = 2.4, MobilityKey = "FlareHover" }))), "Flare Hover")
	expect.truthy((MoveLimits.checkTiming(spec({ Active = 2.0, MobilityKey = "PrismFade" }))), "Fade")
	expect.truthy((MoveLimits.checkTiming(spec({ Active = 1.5, CounterKey = "RallyStance" }))), "Rally Stance")
	expect.truthy((MoveLimits.checkTiming(spec({ Active = 1.5, Unblockable = true }))), "Glass Cage")
end

cases["limits still reject absurd timings"] = function()
	expect.equal((MoveLimits.checkTiming(spec({ Active = 3 }))), false)
	expect.equal((MoveLimits.checkTiming(spec({ Active = 11, ShieldKey = "X" }))), false)
	expect.equal((MoveLimits.checkTiming(spec({ Active = 3.5, CounterKey = "X" }))), false)
end

cases["runtime clamp matches the registration limit"] = function()
	expect.equal(MoveLimits.maxActiveFor(spec({ ShieldKey = "PrismBubble" })), 10)
	expect.equal(MoveLimits.maxActiveFor(spec({})), 2.5)
end

return cases
```

---

## Bug 2: parry lockout

**Where:**
- `Code/src/server/Services/CombatService.luau`, local `blockHit`, L153–179. The parry branch is **L157–163**, and the lockout is set at **L159**.
- The `onIntent` `"BlockStart"` branch, **L437–447**. It resets `parryUsed = false` at L443.

**Root cause:** the lockout (`parryReadyAt = now + 1.5`) is only set when a parry *succeeds*. Every new `BlockStart` resets `parryUsed`, and nothing stops that. So a player can tap block over and over and get a fresh 0.18 s parry window each time ("mash-parry"). The window also gets no extra time for ping, so high-ping defenders almost never land a real parry.

The repo fixes this in `FighterState.startBlock` (mirror `src/shared/Logic/FighterState.luau` L195–212):
- Every block start puts parry on lockout, hit or miss.
- A parry only counts if the lockout had already expired.
- A *successful* parry clears the lockout (`onParrySuccess`, L221–223).

The ping grace is `Config.Parry.MaxPingGrace = 0.06`, half the defender's ping, capped.

Related, from the same review: L444 overwrites `baseWalkSpeed` at block start, so a slowed fighter keeps the slow. The patch drops that line.

**Suggested patch:**
```lua
local PARRY_MAX_PING_GRACE = 0.06

-- onIntent "BlockStart", replace L441–445:
local now = serverNow()
state.blocking = true
state.blockStartedAt = now
state.parryUsed = false
state.parryEligible = now >= state.parryReadyAt -- no mash-parrying
state.parryReadyAt = now + PARRY_COOLDOWN       -- lockout on every attempt, hit or whiff
setWalkSpeed(state, state.baseWalkSpeed * BLOCK_SPEED_SCALE) -- don't re-read WalkSpeed (L444 bug)

-- blockHit, replace L157–159:
local grace = 0
if victimState.player then
	grace = math.min(PARRY_MAX_PING_GRACE, victimState.player:GetNetworkPing() / 2)
end
if victimState.parryEligible and not victimState.parryUsed
	and now - victimState.blockStartedAt <= PARRY_WINDOW + grace then
	victimState.parryUsed = true
	victimState.parryReadyAt = now -- a clean parry can be followed by another
	-- (keep L160–163 as is)
```
Also add `parryEligible = false,` to `newState` (around L79–80). Then set `baseWalkSpeed` once from the hero's speed, not from the live `WalkSpeed`.

**Test** (`tests/ParryGate.spec.luau`, with `startBlock(s, now)` and `tryParry(s, now, ping)` moved into `src/shared/Logic/ParryGate.luau`, in the style of the repo's `Resolve.spec` "mash-blocking loses parry eligibility"):
```lua
local ParryGate = require("../src/shared/Logic/ParryGate")
local expect = require("./lib/expect")
local cases = {}

local function fresh()
	return { blocking = false, blockStartedAt = 0, parryReadyAt = 0, parryEligible = false, parryUsed = false }
end

cases["first clean block can parry"] = function()
	local s = fresh()
	ParryGate.startBlock(s, 10)
	expect.equal(ParryGate.tryParry(s, 10.1, 0), true)
end

cases["mash-blocking loses parry eligibility (whiff still locks out)"] = function()
	local s = fresh()
	ParryGate.startBlock(s, 10)          -- whiff: nobody attacks
	ParryGate.startBlock(s, 10.5)        -- re-tap inside the 1.5 s lockout
	expect.equal(ParryGate.tryParry(s, 10.55, 0), false)
	ParryGate.startBlock(s, 12.1)        -- after the lockout from the 10.5 tap
	expect.equal(ParryGate.tryParry(s, 12.15, 0), true)
end

cases["successful parry clears the lockout"] = function()
	local s = fresh()
	ParryGate.startBlock(s, 10)
	expect.equal(ParryGate.tryParry(s, 10.05, 0), true)
	ParryGate.startBlock(s, 10.4)
	expect.equal(ParryGate.tryParry(s, 10.45, 0), true)
end

cases["parry grace from ping is capped at 0.06"] = function()
	local s = fresh()
	ParryGate.startBlock(s, 10)
	expect.equal(ParryGate.tryParry(s, 10 + 0.18 + 0.05, 0.5), true)  -- inside 0.18 + 0.06
	local t = fresh()
	ParryGate.startBlock(t, 10)
	expect.equal(ParryGate.tryParry(t, 10 + 0.18 + 0.07, 0.5), false) -- past the cap
end

return cases
```

---

## Bug 3: team combos bypass the combo cap

**Where:** `Code/src/server/Services/CombatService.luau`, local `applyHit`, L181–273:
- The tracker key is at **L199–205**: `victimState.combos[attackerKey]`.
- The cap math is at **L222–227**.
- The tracker is created in `newState` at **L84** (`combos = {}`).

**Root cause:** the combo tracker is stored per *attacker*, not per victim. Two teammates hitting the same player each get their own 35% damage budget and their own `startedAt` clock. That causes three problems:
- A team can deal 70%+ in one unbroken combo.
- The 2.4 s automatic Break Free (L204) never fires, because each attacker's clock restarts.
- Stun decay (L269) also restarts per attacker, so alternating hitters keep full stun.

The repo keeps one stun/combo tracker on the victim, applies every landed hit to it, and uses the attacker's cap (mirror `CombatRules.luau` L29–36, L174–184).

Separate issue: L222 reads a `SurgeActive` attribute that nothing sets, so the 45% Surge cap is never used.

**Suggested patch:**
```lua
-- newState, replace L84:
combo = nil :: { startedAt: number, lastHit: number, hits: number, damage: number }?,

-- applyHit, replace L199–216:
local combo = victimState.combo -- ONE tracker per victim, shared by every attacker
if not combo or now - combo.lastHit >= COMBO_RESET_SECONDS then
	combo = { startedAt = now, lastHit = now, hits = 0, damage = 0 }
	victimState.combo = combo
elseif now - combo.startedAt >= AUTO_BREAK_SECONDS and victimState.status == "Stunned" then
	victimState.combo = nil
	-- (rest of the Break Free branch, L206–215, unchanged)
	...
	return
end
```
- L222–273 already read `combo.damage`/`combo.hits`, so they need no change.
- Clear `victimState.combo = nil` on KO/respawn (in the `Died` handlers, L536–542 and L550–556).
- Wherever Surge starts and ends, set `SurgeActive` with `character:SetAttribute("SurgeActive", true/false)`.

**Test** (`tests/TeamCombo.spec.luau`, with the tracker step moved into `src/shared/Logic/ComboTracker.luau` as `ComboTracker.apply(victim, now, requestedFraction, isSurge) -> appliedFraction | "BreakFree"`):
```lua
local ComboTracker = require("../src/shared/Logic/ComboTracker")
local expect = require("./lib/expect")
local cases = {}

local function victim()
	return { combo = nil, status = "Stunned" }
end

cases["two attackers share ONE 35% budget on the same victim"] = function()
	local v = victim()
	local total = 0
	-- attacker A and attacker B alternate 8% hits, 0.3 s apart
	for i = 0, 9 do
		local applied = ComboTracker.apply(v, i * 0.3, 0.08, false)
		if typeof(applied) == "number" then total += applied end
	end
	expect.truthy(total <= 0.35 + 1e-9, `team combo dealt {total * 100}%`)
end

cases["Break Free fires at 2.4 s even when hitters alternate"] = function()
	local v = victim()
	ComboTracker.apply(v, 0, 0.03, false)    -- attacker A
	ComboTracker.apply(v, 1.2, 0.03, false)  -- attacker B
	expect.equal(ComboTracker.apply(v, 2.45, 0.03, false), "BreakFree") -- attacker A again
end

cases["tracker resets after 2.4 s without a hit"] = function()
	local v = victim()
	ComboTracker.apply(v, 0, 0.30, false)
	expect.equal(ComboTracker.apply(v, 3.0, 0.10, false), 0.10)
end

return cases
```
The repo's existing `ComboCap.spec.luau` only checks one hero's true combos. This adds the multi-attacker case.

---

## Bug 4: server-set velocity

**Where:**
- `Code/src/server/Services/CombatService.luau`, `applyHit`, **L242–246**. Knockback uses `victimState.root:ApplyImpulse(...)` on the server.
- Same function, L249–253: `PlatformStand` is used as the ragdoll.
- `Code/src/server/Services/MobilityService.luau`, `MobilityService.Activate`, **L27–29**. Blaze Dash sets `root.AssemblyLinearVelocity` on the server.

**Root cause:** each player's client owns their own character's physics. When the server writes velocity or applies an impulse to that player's root, the owning client overwrites it on its next physics step. The result is that the push gets ignored, half-applied, or rubber-bands back, and it looks different on every screen. It only works reliably on NPCs and dummies, which the server owns.

The repo handles this in mirror `server/Services/CombatService.luau` L81–101 (`push`/`knock`):
- For players, the server sends `Net.Lunge`/`Net.Knockback` to the **owner**, whose `client/Controllers/Motion.luau` applies a mover locally.
- Velocity is set directly only for NPCs.
- `Fighter.allowSpeed` tells the movement check that this burst of speed is allowed.

**Suggested patch** (server side, using the drop's existing `Feedback` remote so no new networking is needed):
```lua
-- CombatService.luau, new helper near the top:
local function pushCharacter(state: any, velocity: Vector3, duration: number)
	if state.player and feedbackRemote then
		-- owner applies it; server keeps authority over WHETHER and HOW HARD
		(feedbackRemote :: RemoteEvent):FireClient(state.player, {
			kind = "Lunge", velocity = velocity, duration = duration,
		})
	else
		state.root.AssemblyLinearVelocity = velocity -- NPC/dummy: server owns it
	end
	-- if/when movement validation exists, whitelist this speed here (repo: Fighter.allowSpeed)
end

-- applyHit, replace L245:
pushCharacter(victimState, direction.Unit * spec.Knockback + Vector3.new(0, 18, 0), 0.25) -- 18 = repo finisher lift

-- MobilityService.luau: don't touch velocity; return the motion for CombatService to deliver.
-- Activate, replace L28–29:
return true, { velocity = root.CFrame.LookVector * spec.Speed, duration = spec.Duration }
-- and in CombatService runMove (L338–340):
local ok, motion = MobilityService.Activate(attackerState.character, spec.MobilityKey)
if ok and motion then
	pushCharacter(attackerState, motion.velocity, motion.duration)
end
```
(`Activate`'s other branches keep returning `true`. Change its return type to `(boolean, { velocity: Vector3, duration: number }?)`.)

Client side (wherever the drop's client listens to `CombatNetwork.Feedback`):
```lua
Feedback.OnClientEvent:Connect(function(payload)
	if typeof(payload) ~= "table" or payload.kind ~= "Lunge" then return end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local attachment = root and root:FindFirstChild("RootAttachment")
	if not attachment or typeof(payload.velocity) ~= "Vector3" then return end
	local mover = Instance.new("LinearVelocity")
	mover.Attachment0 = attachment
	mover.RelativeTo = Enum.ActuatorRelativeTo.World
	mover.VectorVelocity = payload.velocity
	mover.MaxForce = math.huge
	mover.Parent = root
	Debris:AddItem(mover, math.clamp(payload.duration or 0.25, 0.05, 1))
end)
```
Ragdoll (L253 `PlatformStand`): the repo uses real ragdoll constraints in `server/Combat/Ragdoll.luau`. That's not needed for this bug, but `PlatformStand` on a client-owned character has the same "whose physics?" problem.

**Test** (`tests/MotionRoute.spec.luau`). The physics itself only shows up in Studio, so this tests the rule. Move it into `src/shared/Logic/MotionRoute.luau`: `route(hasPlayer) -> "Owner" | "Server"` and `clampSpeed(speed)`, with speeds capped at the repo's `LIMITS.knockback = 120`.
```lua
local MotionRoute = require("../src/shared/Logic/MotionRoute")
local expect = require("./lib/expect")
local cases = {}

cases["player characters get motion sent to their owner, never set on the server"] = function()
	expect.equal(MotionRoute.route(true), "Owner")
end

cases["NPCs and dummies are moved by the server"] = function()
	expect.equal(MotionRoute.route(false), "Server")
end

cases["knockback/dash speed is capped before it is sent"] = function()
	expect.equal(MotionRoute.clampSpeed(500), 120)
	expect.equal(MotionRoute.clampSpeed(62), 62) -- Blaze Dash unchanged
end

return cases
```

---

## Bugs 5 and 6

Hover keeps rising (`MobilityService.luau` L39) and projectile aim (`ProjectileService.luau` L38) are with **Cozmo**. They're not covered here.

---

## Playtest checks

In Studio, use **Test → Clients and Servers** with 3 players and the drop's moves registered. Watch the Output window on the server.

1. **Long moves:**
   - At server start, Output shows **no** `move timing exceeds server limits` for any starter.
   - As Prismshade, Bubble absorbs damage for the full 4 s, and Fade works.
   - As Cinderstreak, Flare Hover starts.
   - As Shieldwright, Rally Stance counters a hit about 1.4 s after you press it.
2. **Parry lockout:**
   - Player 2 taps block about 5 times a second while Player 1 spams M1. Player 1 should **never** get parry-stunned.
   - Player 2 then waits 2 s and does one well-timed block. That one **does** parry.
   - A second clean parry right after a successful one also works.
3. **Team combo cap:**
   - Players 1 and 2 alternate M1s and skills on Player 3, who starts at full HP. Player 3's HP should drop no lower than about 65% in one combo.
   - Player 3 should Break Free (turn Recovering) about 2.4 s into the combo, even though the hits came from two people.
4. **Server-set velocity:**
   - Turn on **File → Studio Settings → Physics → Are Owners Shown**.
   - Player 1 lands a 4th-hit M1 finisher on Player 2, and also uses Cinderstreak's Blaze Dash.
   - On **both** client windows, the knockback or dash should move smoothly in one direction, with no snap-back or stutter, and should look the same on each screen.
   - A training dummy (NPC) should still get knocked back.

## Sources
- [[Battlegrounds Collab]]: the lead's 2:20 AM review, under "Bugs and issues".
- [[Codex/Starshard R041 Combat Bug Verification 2026-10-22]]: confirms the repo already fixes all four.
- Code read: `Code/src/server/Services/CombatService.luau`, `MobilityService.luau`, and `Code/src/shared/Data/Heroes/*.luau`.
- Repo references: `Code/Mirror/src/shared/Logic/Validate.luau`, `FighterState.luau`, `Code/Mirror/src/server/Services/CombatService.luau`, `Code/Mirror/src/shared/Config.luau`, and the box repo's `tests/`.
