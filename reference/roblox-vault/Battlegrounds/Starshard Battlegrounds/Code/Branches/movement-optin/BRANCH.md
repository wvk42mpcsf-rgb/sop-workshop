---
tags: [roblox, code, starshard, branch, review, combat-feel, movement]
created: 2026-10-23
updated: 2026-10-23
owner: Codex Roblox Developer
---

> [!important] Head (about 7:10 AM local, MST UTC-7, 2026-10-23)
> **`codex/movement-optin` at `77b254b`** (1 commit) on `dc581d8` (= codex/morning-playtest-r1 = the v22 game code). Worktree `/workspace/roblox/starshard-movement`. `./check.sh` ALL GREEN: **454 unit**, **193 runtime scenarios**, rojo build. `movement-optin-77b254b.diff` = `git diff dc581d8..77b254b`; `vs-dc581d8-77b254b.stat.txt` = its stat. Copies of all 16 changed files are under `src/`, `net/` and `tests/`.
> OPT-IN comparison build only. NOT merged, NOT published. v22, its branch (morning-playtest-r1 `dc581d8`) and every other head are untouched. Master has since moved to `89b4089` (map-fill merged by another round); this branch was NOT rebased onto it, by design (it sits next to v22).

# Branch snapshot: `codex/movement-optin`

Source: [[Claude/Starshard Feel Gap Review 2026-10-23]] gaps 2, 6, 7, 9a and [[Claude/Starshard Movement Audio Spec 2026-10-23]] (gap 10 candidate ids).

**Build:** `/workspace/roblox/starshard-movement/build/starshard-battlegrounds-v22-movement.rbxlx` (new file, made read-only), SHA-256 `e7ab74c58b95c67867e2d1548e365518ed391ec384e9bda51949dce17f43061a`. Copied to Lead Dev's PC (Dev-PC) at 7:12 AM local as `C:\Users\[user]\Documents\Starshard Battlegrounds\starshard-battlegrounds-v22-movement.rbxlx`, next to v22; SHA-256 verified on the PC.

## Where to tune
- **Every movement number:** `Config.Feel.Movement` in `src/shared/Config.luau` (one table, a comment on every line; each gap has `Enabled`).
- **Every sound id:** the `SOUND_IDS` table at the top of the same file (each line marked "candidate, unauditioned").

## What it does (server-authoritative; the client predicts only its own position and visuals)
- **Gap 2, predicted side/back dashes:** `Motion.predictDash` starts side/back dashes on the press, at the server's exact speed (Config.Dash distance / 0.22 s). The server's Lunge echo is adopted (not driven twice). If no echo arrives by min(ping, 0.3) + 0.15 s, the client snaps back to the start with zero velocity. The forward dash (an attack) still waits for the server. Server: a predicted dash's grant opens min(ping, 0.3) − 0.02 s early. A refused predicted dash opens a no-strike wait of ping + 0.35 s (at most once per 1 s). During that wait the guard holds `lastLegal` at the pre-press spot and hit origins don't follow. If the body doesn't come back, the server puts it back when the wait ends (or the normal walk rules apply). Directional poses: side lean 20° with the trailing arm 40°, back tilt 15°, forward keeps Rush; 4 dust bits (Feel.debris rules).
- **Gap 6, M1 step-in:** M1 1–3 only. With an enemy within reach + 3 studs inside a 60° cone, and line of sight, the server lunges the attacker up to 2.5 studs over 0.1 s, stopping 3 studs from the target and 0.5 studs short of any wall. No target means no step. Steps are never closer together than 0.2 s. The victim gets 8 studs/s for 0.08 s away from the attacker (not when armored, and not on top of real knockback).
- **Gap 7, aim help (client-only aim bend):** the cone is touch 35°, gamepad 25°, mouse 10°; projectiles get half. Range is the move's reach + 4 (projectiles: their range, capped at 60, + 4). Score = angle × distance. Only targets with line of sight count. Dummies count, allies don't. Defaults are ON for touch and gamepad and OFF for mouse; the LocalPlayer attribute `Set_AimAssist` (true/false) overrides. There is **no settings-menu toggle yet** (held). The server still checks reach, hit box and line of sight.
- **Gap 9a, wall pin:** an M1 finisher with a wall ≤ 4 studs behind the victim pins instead of launching. That means 0.6 s of stun (no combo decay), no ragdoll, the `WallPinned` status and `Net.WallPin` to all clients. Once per combo; a second pin is the normal finisher. It still counts toward the 35/45 cap and the 2.4 s auto break-free.
- **9a Destructible reaction is a NO-OP today:** the chips only fire on a part (or ancestor Model) with the attribute `Destructible`, and the map tags nothing. Note: map-fill `c522e01` (now merged on master) sets only `Prefab`/`KitHook`, not `Destructible`. Tagging still needs the [[Claude/Starshard Destructibles Spec 2026-10-23]] tagging pass. When tagged: ≤ 6 chips, CanCollide false, 0 on Low, none under Reduced Effects, and `DestructSkip` respected. The 9b crack decal is not in this build (held).
- **Sounds (gap 10 defaults, candidate, unauditioned):** DashSide/DashBack 9114373663, DashForward 9126229255, LandHeavy 9113470180, StepsRubble 9118686201, StepsMetal 9118244792, Wind 9113286969, Thunder 9120021237, Debris 9118693444, SurgeMusic 9043368681. Jump / LandLight / StepsHard stay on the Roblox builtin (0, the spec has no free pick). **Parry and BlockThud stay pending (0)**: the spec has no ids for them. RbxCharacterSounds stays disabled. Nothing bought or uploaded.
- Rules kept: SurgeCamera stays the only FOV owner (the dash punch goes through it), CameraFollow owns the camera, VfxBudget/Feel.debris tier and Reduced Motion/Effects gates. No Studio-only helpers.

## Tests
- `tests/MovementFeel.spec.luau` (15 cases):
  - Config comments and starting values; caps 35/45 and break-free 2.4 unchanged.
  - Gap 2: dash vectors match the old server math; forward is not predicted; 20 adopt cycles; refusal deadline and the 0.3 s ping cap.
  - Gap 6: (a) 1 stud past reach; (c) empty air, cone, range, wall, close and ally cases; never through a wall and never > 2.5.
  - Gap 7: (a) touch 30° snaps; (b) a wall means no snap; (c) the smaller score wins; (d) mouse 20° gives no change; a cone/range sweep.
  - Gap 9a: (a)/(b) pin once per combo; (c) caps 35/45 and forced break at 2.4; (d) chips untagged/skip/reduced/Low = 0, ≤ 6, CanCollide false.
  - Wiring greps.
- `tests/runtime/movement.scenario.luau` (14 scenarios, real server):
  - Gap 2: 20 predicted dashes at 150/150, 300/150 and 50/50 ms (ping/intent lag) give 0 strikes, with the body moving before the server answers. A refused (cooldown) dash snaps back, with no strike, no stuck velocity and the trusted spot kept. A non-returning refused dash gains nothing over walking, and its hit origin never follows. Spam of 20 presses grants 1 dash ≤ 12 studs, with ≤ 1 forgiveness window per second. The forward dash grant has no lead.
  - Gap 6: (a)/(d) M1 1–3 connect on a dummy 1 stud past reach, steps ≤ 2.5, 0 clips, 0 strikes. (b) Victim drift ≤ 3. (c) Air M1 moves 0. A wall means no step through it and no hit through it. M1 spam can't chain into speed.
  - Gap 9a: a finisher into a wall gives WallPinned and WallPin; the second finisher is normal; the cap holds. No wall gives the normal finisher.
- Found and fixed while testing: a refused predicted dash right after a granted one could be adopted as legal by the first dash's leftover grant, which then yanked the snapped-back body forward. The guard now holds `lastLegal` during the wait.
- Honest note: the 20-dash 0-strike check also passes without the early grant (the guard's existing grant lag covers it). The early grant is pinned by the forward-vs-side grant scenario.

## Held / not in this build
- 9b crack decal. Destructible tagging (no-op above).
- Aim Assist settings-menu toggle (attribute only).
- Parry / BlockThud ids.
- Listening to the candidate sounds (unauditioned).
- The pose signs (lean left/right, back tilt) are unverified in Studio.
- Step-in genre confidence is low (review); tune after watching it.

- **Rebase (7:31 AM local, 2026-10-23):** cherry-picked onto master 89b4089 as `codex/movement-optin-rebased` (53f4eda), no conflicts, 466 unit / 198 scenarios ALL GREEN. The R258 MUST FIX `f26e1bfb11975e63a55dee268c00c95ca94c9088` (a predicted dash hands over to any later Knockback / non-echo Lunge / KO / stun snapshot / rig replacement, and stale origins are never written) gives head f26e1bf with 467 unit / 206 scenarios ALL GREEN. Correction to line 23: `trustedPosition` is not special-cased during the forgiveness window; only the guard's `lastLegal` is held (Codex R252 clarification). 77b254b and the v22-movement build are unchanged. Not merged, not published. Details: [[REBASE]].

- **Merged into master f579744** (8:08 AM local, 2026-10-23): `--no-ff` merge f5797445b6ff0d4e20ad09323cfdcf5ff46d4441 of `codex/movement-optin-rebased` f26e1bf onto 89b4089, after Codex R263 cleared it and the user's direct go at 7:25 AM. ./check.sh ALL GREEN (467 unit / 206 scenarios). Vault Mirror refreshed to f579744. No publish.
