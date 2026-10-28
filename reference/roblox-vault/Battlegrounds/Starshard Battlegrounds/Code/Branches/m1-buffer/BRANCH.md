---
tags: [roblox, code, starshard, branch, combat, m1, input-buffer]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/m1-buffer
base: roblox-dev/m1-string b383f0c (master 5c8a078 + m1-string)
head: 4b1f352
status: ready for CRD review (not merged, flag OFF). Roblox Dev chose B, still needs Lead Dev/Owner yes to merge or flip flags
---
# Branch snapshot: `roblox-dev/m1-buffer` (NOT merged, flag OFF)
Made 2:03-2:30 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev (overnight slice 19). It builds **option B** from [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/m1-string/Study - Grace vs input buffer]].

> **Decision: Roblox Dev chose B, still needs Lead Dev/Owner yes to merge or flip flags.** Nothing is merged, pushed or published. Both flags ship OFF.

**What it does (`Shared/Logic/M1Buffer`, `Settings = { Enabled = false, Window = 0.13, Grace = 0.05 }`, *our estimates*)**
- On master the server drops an M1 press that arrives while the attacker is still busy. With the flag ON, an M1 press (slot 0 only) that arrives **at most 0.13 s** before the attacker's current swing ends is held on the server. It fires on the first free server step, through the normal `requestMove`/`tryMove` checks.
- It holds one press per fighter. A newer press replaces the older one, so presses never queue up.
- It drops the held press if, by the time the swing ends, the attacker is stunned, ragdolled, blocking or KO, or if the last M1 target (hit within 1.4 s) is KO or has left. It also drops a press older than the window plus 2 frames (stale).
- **Exploit checks come first.** The press is only considered after `intentFighter` (Registry, KO, and the 9/s action token) and `validAim`. So a held press has already paid its token, NaN or zero aims are never held, and 20 mashed presses still produce one swing.
- **Grace pairing:** `M1String.grace()` returns `M1Buffer.grace()` (0.05) while the buffer is ON. With the buffer OFF, Grace stays 0.1. Both are configurable; invalid values or values outside 0-0.2 fall back to the defaults.

**Hooks (branch, +15 CombatService, +4 M1String)**
```lua
-- CombatService (require block)
local M1Buffer = require(ReplicatedStorage.Shared.Logic.M1Buffer) -- roblox-dev/m1-buffer (flag OFF)
-- CombatService, after applyHit's report
	if isM1(move) then
		M1Buffer.noteHit(attacker, victim, t) -- roblox-dev/m1-buffer (OFF: no-op)
	end
-- CombatService, above step()
local function bufferTargetGone(victim: Fighter): boolean
	return victim.state.ko or victim.model.Parent == nil or victim.humanoid.Parent == nil
end
-- CombatService step(), right after FighterState.tick
		local held, fire = M1Buffer.flush(fighter, t, bufferTargetGone) -- roblox-dev/m1-buffer (OFF: nil)
		if held and fire then
			CombatService.requestMove(fighter, 0, held.aim, held.jump)
		end
-- CombatService UseMove, inside `if fighter and validAim(data.Aim) then`
			if M1Buffer.press(fighter, data.Slot, data.Aim.Unit, data.Jump == true, now()) then
				return -- roblox-dev/m1-buffer (OFF: never held)
			end
-- M1String.grace(), first lines
	if M1Buffer.active() then
		return M1Buffer.grace() -- roblox-dev/m1-buffer ON: presses fire on the free step, so less slack is needed
	end
```

**On CRD v44 (scratch 8123a42; first merged at 28cd4a6), OwnerAck-aware.** Every request id still gets exactly one reply. Held presses answer late, and a replaced or dropped press is rejected.
- OwnerAck UseMove, after `ownerRequest[fighter] = data.RequestId`: if `validAim` passes and `M1Buffer.press(..., data.RequestId)` holds the press, the handler rejects the replaced id (`ownerResult(fighter, replaced, false, "", fighter.aim)`) and returns. Otherwise it runs the existing requestMove/ownerResult code.
- step: on `held and fire` it calls `requestMove(fighter, 0, held.aim, held.jump, held.requestId)`, and if that fails it sends `ownerResult` false. On `held and not fire` it sends `ownerResult` false for the dropped id.
- The order in step is `BlockHold.step` → `M1Buffer.flush`. In applyHit, the BlockedEndlag `Blocked` if and the noteHit if are separate.
- Scratch-only scenario `m1buffer-ownerack.scenario.luau` (2 cases) covers this under both runners. Its 3 integration mutants are all killed.

**Tests:** 9 unit cases (`tests/M1Buffer.spec.luau`) and 42 scenarios (`tests/runtime/m1buffer.scenario.luau`). The scenarios cover:
- OFF drops the press, as on master;
- ON fires on the first free step;
- a press earlier than 0.13 s is dropped;
- skills are never held;
- stunned, ragdolled, blocking, target KO and target-left presses are dropped;
- NaN aims and an empty token bucket are never held;
- 20 mashed presses give 1 swing;
- with the buffer and m1-string both ON, every one of the 15 heroes gets a true 4-hit string at 6 cps and at a throttled 60/s mash (the case m1-string alone pins as dropping Ferrovane/Prism/Rift hit 4).

The scenarios also pass under the OwnerAck ON runner. **Mutations: 11/11 killed** on the branch (`/tmp/m1buffer-mut.py`), plus 3/3 on the scratch OwnerAck integration.
**check.sh:** branch 4b1f352 ALL GREEN, 732 units / 295 scenarios. Scratch 8123a42 ALL GREEN, 919 / 582.

**Cross-flag test pins (4b1f352, test-only, 2:44-2:49 AM).** The first sweep with M1Buffer ON failed 5 m1-string cases, and every one was a test assumption, not a game bug. The M1String spec expects Grace 0.1, but it's 0.05 when paired. The "known limit" Ferrovane mash case stopped failing because the buffer closes it. The "OFF does parry Ember's finisher" reference also changed: with the buffer ON the string is tight enough that block-mashing no longer parries hit 4. Fix: m1-string's own spec and scenarios pin M1Buffer OFF (as they already do ParryFish/BlockHold), and the per-hero pair case now also runs at 60/s. With the pair forced ON, only the two "ships OFF" pins fail (730/732 units, 295/295 scenarios). Mutations are still 11/11 killed. parry-fish 4c59cdd adds the same pin to its OFF (master) cases. **Sweep 19 (3:14-3:34 AM, scratch 8123a42): 0 REAL** for M1Buffer alone, the M1String + M1Buffer pair, and ALL ON ([[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/QA - Roblox Dev flags]]).

**4-angle review (Roblox Dev, 2:30 AM)**
1. **Correctness.**
   - With the flag OFF, every hook is a no-op: press returns false, flush returns nil, noteHit records nothing, and Grace is 0.1.
   - A held press can only fire while the attacker is Free, through the same `tryMove` as a live press. Hit-stop is client-side on v44, so it doesn't stretch the server's busyUntil.
   - BlockedEndlag ON lengthens busy after a blocked hit, so a held press can go stale and drop. That's correct: no free swing comes out of a blocked string.
   - A KO'd fighter is skipped in step, so its held press is settled stale on the first step after respawn. Under OwnerAck, that rejection arrives late but exactly once.
2. **Exploits.**
   - The buffer sits after the rate limiter and aim validation, and it never creates a press: one held entry per fighter, firing at most once.
   - It can't beat frame-perfect play. Its only effect is that a press up to 0.13 s early starts on the free frame instead of being lost.
   - It's server-authoritative. The client sends nothing new.
3. **Feel and performance.**
   - O(fighters) table reads per step, with weak-keyed tables.
   - Server-only, so Low graphics and Reduced Motion are untouched.
   - Follow-up (not done, outside `src/client/UI/`): client prediction doesn't predict a buffered press yet, so its swing starts on the server's ack (OwnerAck) or replication, about one RTT late. Master drops that press entirely, so this is still better than today.
   - Minor: `recent` holds a strong reference to the last victim until the attacker's next M1 or GC.
4. **Test quality.**
   - Units pin the windows and verdicts, and scenarios pin real-server behaviour per hero.
   - The "window ignored" and "stunned not dropped" mutants are killed only by units, because the server double-guards both (the stale drop, and tryMove rejecting stunned attackers).

**Open (owner):** Lead Dev/Owner yes to merge, then flip `M1Buffer` + `M1String` together. CRD owns the merge.
