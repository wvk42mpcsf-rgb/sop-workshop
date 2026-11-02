---
tags: [roblox, code, starshard, branch, combat, parry, exploit, hit-confirm]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/parry-fish
base: master 5c8a078
head: 4c59cdd
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/parry-fish` (NOT merged, flag OFF)
Made 1:06 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev (overnight slice 16). A combo-timing probe on master found a server-side exploit: **a modified client can parry the M1 finisher from inside a true combo.**

**The bug (master 5c8a078)**
- `FighterState.startBlock` refuses while the fighter is busy (KO, SurgeCinematic, Ragdolled, Stunned, Attacking) and returns `(false, phase)`. The anti-mash parry lockout (`parryLockoutUntil = now + Config.Parry.Lockout`, 1.5 s) is set **only when a block actually starts**.
- Stun decays ×0.9 per hit, so it lapses before M1 hit 4: 43 ms for most heroes, and 50-176 ms for Rune and Ferrovane (see owner call 2).
- A client that re-sends `SetBlock {Down=true}` every frame while stunned therefore gets a fresh, parry-eligible block on the first free frame, inside the 0.18 s parry window of hit 4. Probe result: the 4th M1 is **parried** (Kind 2) for Ember, Rune, Ferrovane and Stone.
- The real client only fires SetBlock on a held-state change, so this needs a modified client. It's an exploit, not a feel bug.

**The fix (`Shared/Logic/ParryFish`, `Settings.Enabled = false`)**
- ON: a block press refused because you're **Stunned or Ragdolled** starts the same parry lockout a real block start would (it only ever extends the lockout and never shortens it).
- Unchanged: refusals during your own attack/endlag, KO and Surge cinematics; started blocks; block-hold; the parry window; every exploit check (nothing removed).
- A clean, timed press while free still parries.

**Hooks (`src/server/Services/CombatService.luau`, +3/-1)**
- `local ParryFish = require(ReplicatedStorage.Shared.Logic.ParryFish) -- roblox-dev/parry-fish (flag OFF)`
- In `setBlock`: `local started, reason = FighterState.startBlock(fighter.state, now())`, then `ParryFish.refused(fighter.state, started, reason, now()) -- roblox-dev/parry-fish (OFF: no-op)`.

**Tests**
- `tests/ParryFish.spec.luau` (6): ships OFF; OFF is a no-op; ON Stunned and Ragdolled start the lockout; other reasons, started blocks and nil reasons change nothing; only extends; frozen.
- `tests/runtime/parryfish.scenario.luau` (13, real server):
  - OFF pins: mashing Down=true after hit 1 parries the 4th M1 for Ember, Rune, Ferrovane and Stone.
  - ON: no parries, hits 1-3 still land clean, and the masher still blocks afterwards.
  - ON with no block input: identical to OFF.
  - ON: a clean timed press while free still parries.
  - ON: a press refused during your own attack doesn't move the lockout.
  - ON: a press refused while Ragdolled (after the M1 finisher) starts the lockout (review fix 1).
- `./check.sh` ALL GREEN: units 718, scenarios 244.
- Mutations (all reverted):

  | Mutation | Failures |
  |---|---|
  | ignores the flag | 5 |
  | flag never ON | 5 |
  | any refusal reason counts | 2 |
  | Ragdolled not counted | 1 unit + 1 scenario (after fix 1) |
  | lockout shortened | 1 |
  | hook dropped | 4 |
  | `started` guard removed | 0: **equivalent mutant** (a started block always returns a nil reason, so the guard is belt-and-braces) |

**4-angle review, 2 fix passes**
- **Correctness:** only Stunned/Ragdolled refusals count, so mashing during your own endlag (Attacking) keeps master's behaviour; that's the attacker's own commitment, not a combo escape.
- **Authority/exploits:** server-only, keyed off server state; the client's input only decides whether `setBlock` runs. Nothing removed.
- **Feel/accessibility:** no VFX, sound or camera, so Low graphics and Reduced Motion are untouched. A real player who taps F once mid-combo gets no block on master anyway (the press is refused and never re-sent).
- **Tests:** fix pass 1 added the real-server Ragdolled case (before it, only the unit spec caught the "Ragdolled not counted" mutant). Fix pass 2 removed an unused "toggle" input mode from the scenario helper.
- **Interaction with block-hold (checked on scratch, temporary probe, removed):** one real-client press after hit 1 and held:

  | block-hold | parry-fish | M1 kinds (6 hits) |
  |---|---|---|
  | OFF | OFF | 0,0,0,0,0,0 |
  | OFF | ON | 0,0,0,0,0,0 |
  | ON | OFF | 0,0,0,1,1,1 |
  | ON | ON | 0,0,0,1,1,1 |

  So the two compose cleanly: no parries anywhere, and a held block still comes up for hit 4. With both ON, the refused press also starts a 1.5 s lockout, which is harmless because a held start is never parry-eligible under block-hold.

**Owner calls (Lead Dev/CRD)**
1. Should Attacking-endlag refusals also count? (Currently no; probably not needed.)
2. **M1 true-string gap (master, timing):** stun ×0.9 per hit leaves a 43 ms gap before hit 4 for most heroes and 50-176 ms for Rune and Ferrovane, and the combo counter can reset mid-chain for those two. Parry-fish closes the exploit, but the gap itself is a CRD timing call (ComboSim/ComboCap territory); a "m1-string" flag slice is possible if you want it.

**Where it is**
- Head **`3617c08`**, one commit on master 5c8a078. Worktree `/workspace/roblox/starshard-parryfish`. Local only.
- Scratch `scratch/rd-on-v44` **6ab4542** (v44 + slices 1-16): ALL GREEN 895/504. Clean auto-merge next to block-hold's setBlock line.
- Patch `/workspace/roblox/handoff-patches/2026-10-25-roblox-dev-slices1-16-on-crd-v44.patch`: 56 files, +4679/-24. It applies on crd/v44-feel-v40 8ee0e70.


## Update 1:36 AM local (MST), 2026-10-25
Two test-only sweep-hygiene commits (head 82f56a0): this branch's scenarios now pin the other block/M1 flags OFF through a guarded require, so the one-at-a-time flag sweep no longer reports their intended changes as failures. No game code changed. See "Box results, 2026-10-25 run (15 flags)" in the QA note.

**3:13 AM, test-only 4c59cdd (Roblox Dev):** the OFF (master) pins now also keep `roblox-dev/m1-buffer` OFF through the same guarded require. With the buffer ON the M1 string is tight enough that block-spamming no longer parries the finisher, so the master-exploit pins failed under sweep 18. check.sh ALL GREEN 718/244.
