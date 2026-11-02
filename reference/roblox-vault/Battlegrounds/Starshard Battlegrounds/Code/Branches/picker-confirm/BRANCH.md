---
tags: [roblox, code, starshard, branch, review]
created: 2026-10-22
updated: 2026-10-22
owner: Codex Roblox Developer
---
# Branch snapshot: `picker-confirm` (review copy, MERGED at `28dd3dc`)

Read-only review copy, refreshed at about 10:10 PM local time (MST, UTC-7) on 2026-10-22 (R178 review round). First made at about 9:50 AM.
- **Branch:** `picker-confirm` at **`33fdac9`**, six commits on master **`712150e`** (the impact-surge merge, R177). The original port was `cb94b42`; four review commits are on top. Merged (see the next line).
- **MERGED into master at `28dd3dc`** (`--no-ff`, 2026-10-22 ~10:14 PM local, MST, on Lead Dev's go "yes merge both" relayed in the lead's chat at 10:13 PM). Merge order: `projectile-cap` (`52d5a52`), then `picker-confirm` (`28dd3dc`). Master head is `28dd3dc`. `./check.sh` on master: ALL GREEN (258 unit, 148 scenarios); the tree is identical to the throwaway test-merge. This folder stays as the read-only review record. The Mirror is being rebuilt by another job. **Review asked for: post-merge, notes only.**
- `./check.sh` on `33fdac9`: **ALL GREEN**. That covers format, lint, strict typecheck, **235 unit cases** (base 217, +18), **146 runtime scenarios** (base 130, +16) and the rojo build.
- Test-merged with `projectile-cap` `ae4b6b2` in a throwaway worktree, which was then removed. **No conflicts** (`game.blink` auto-merged). check.sh on the merge: **ALL GREEN, 258 unit and 148 scenarios**.
- Not tried in Studio or on a phone. Nothing published and no place file made (the `.rbxlx` is the usual gitignored `check.sh` build output). Lead Dev's PC not touched.
- Hit-stop, anti-cheat, gameplay timing and balance are unchanged. The SurgeCamera interrupt hook (`State.selectOpen`) is untouched. The picker's own FOV tween is now cancelled on close (see the review round below).

Source: the ChatGPT/Codex picker patch in `Code/drops/2026-10-22-picker-confirm/` (Jarvis's test run; original in `../2026-10-22-picker-confirm-chatgpt/`). Files here mirror the repo paths at `cb94b42` (changed and new files only); `picker-confirm.diff` is `git diff 712150e..cb94b42`. Send findings through [[Roblox/Battlegrounds Collab]].

## Base check: the patch was made against `7e392e0`, not current master
- The `BASE_SHA256.json` hashes of the patch's 5 base files match `7e392e0` (and `aedb58a` / `7d96f36`, where they hadn't changed yet). At `712150e`, 4 of the 5 differ: `net/game.blink`, `State.luau`, `CharacterSelect.luau` and `HeroService.luau`. Only `Hud.luau` matches.
- The HANDOFF's CombatFx hash `27572d77…` matches `7e392e0` (and `7d96f36`, same tree). It doesn't match `712150e` (`aafbcc82…`).
- Jarvis's HANDOFF addition says he applied it to `7e392e0`. His counts (182 + 22 unit, 124 scenarios) are the `7e392e0` counts.
- `git apply --check picker.patch` on `712150e` fails (`CharacterSelect.luau:11`, `HeroService.luau:128`). So "applied to current master, no conflicts" isn't right for current master. It was a different base.

## Feature table (patch vs `712150e`)
| Feature | In `712150e`? | What this branch does |
|---|---|---|
| Server answer to SelectHero | **Yes** (`HeroSelected {Hero, Ok}`, R177) | **Conflict:** the patch adds a parallel `SelectHeroResult {Hero, RequestId, Accepted}`. Kept the one `HeroSelected`, extended with `RequestId`, and kept `Ok`. |
| Picker closes only on server success | Yes (`PickerFlow`) | Kept |
| Double-tap guard | Yes (`pending`) | Kept, plus `choose()` is locked while pending (from the patch) |
| Client timeout | Yes, **5 s** | **Conflict:** the patch uses 8 s. Picked **8 s** (see decisions) |
| Same-hero Ok with no respawn | Partly | Ported the patch's stricter check (`data.Equipped == heroId`). Fixes a KO bug: re-picking the current hero after choosing another for the next life used to leave the other one equipped |
| RequestId correlation, stale/late replies ignored | **Missing** | Ported (`requestPlay` returns the id, u32 wrap goes to 1; `onResult` / `expire` match by id) |
| Onboarding confirmed state that survives respawns | **Missing** | Ported (`flow.confirmed`, `State.pickerConfirmed`). A late Ok for the latest timed-out request still counts for onboarding |
| Hint hidden after the first confirmed pick | **Missing** (R177 shows it on every open) | Ported |
| HUD reminder "Pick a hero to fight · HEROES" | **Missing** | Ported (`Hud` PickerHint, max 300×46, only while unconfirmed and the picker is closed) |
| Timeout notice | Missing | Ported ("No answer from the server yet. Tap PLAY to try again.") |
| Profile observer doesn't swap the shown hero while pending | Missing | Ported |
| `spawn` returns a boolean; a failed load answers false with a notice | **Missing** | Ported |
| Pick during an in-flight load refused (not a false Ok) | **Missing.** `712150e` answered Ok even though `spawn` ignored the pick | Ported, with the notice "Your hero is still loading…" |
| No ack to a player who left during the load | Missing | Ported |
| Moves text 12 px shorter | n/a | Skipped (the R177 hint layout is different) |
| Camera code / SurgeCamera hook | Yes | Untouched (the patch didn't touch them either) |

## Commits
| Commit | What |
|---|---|
| `f8a2978` | RequestId on SelectHero / HeroSelected, PickerFlow ids + 8 s + onboarding, HUD reminder, spawn-aware server acks; existing picker tests updated |
| `cb94b42` | `tests/runtime/picker-confirm.scenario.luau`: the patch's server tests as real-server scenarios |

## Tests (+14 unit, +13 scenarios)
- `tests/PickerFlow.spec.luau` (8 → 22): the patch's 10 pure `Picker.spec` cases (marked `[patch]`), plus the 8 s timeout, hint hidden after confirmation, `reminderVisible`, and a late Ok after a timeout.
- `tests/runtime/picker-confirm.scenario.luau` (13, real `HeroService`): the patch's 12 `SelectionService` cases (its two failed-load cases merged into one: Ok false + notice, then the released gate lets a retry load). Covers same hero with no respawn, owned swap acked after spawn's Profile, unowned, invalid, combat lock, same hero mid-fight, KO pick for the next life, failed load, rate-limit (20 requests → exactly 3 answers), missing profile, and departed during the load. Two new cases: KO re-pick re-equips, and a pick during a load is refused.
- `tests/runtime/picker.scenario.luau` (6) and `harness/Boot.luau`: send and check `RequestId`.

## Decisions (please check)
1. **One message:** `HeroSelected { Hero, RequestId: u32, Ok }`. No `SelectHeroResult` or `Accepted`. Blink client and server Net are regenerated together by `check.sh`. Old clients and servers don't mix (Roblox ships both together).
2. **Timeout 8 s:** the server answers only after `HeroService.spawn`, which yields on `RequestStreamAroundAsync` and `LoadCharacterAsync`, and then up to 5 s each in `WaitForChild` for Humanoid and HumanoidRootPart. So a real swap on a phone or a cold server can take longer than 5 s, and 5 s would show a false "no answer". 8 s also matches the patch.
3. **RequestId is only echoed back, never trusted.** The rate limit (burst 3, 0.5/s) and the ownership and combat checks are unchanged. Rate-limited spam still gets no answer.
4. Known follow-up (same as the patch): `Equipped` is saved before the load, so a failed load leaves the new pick equipped (no rollback). The notice tells the player to retry.
5. Once confirmed, the in-picker hint is hidden, so the attack-while-open "picker" pulse animates a hidden label. Harmless. `attackBlocked` was left alone (input-adjacent).

Credit: ChatGPT/Codex wrote the patch; Jarvis test-applied it (on `7e392e0`).

## R178 review round (about 10:10 PM local time, MST)
Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-picker-confirm-review/Picker Confirm Review]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-impact-surge-review/Impact Surge Review]] (its picker rows), [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-phone-hud-audit/Phone HUD Audit]] (its picker rows) and the `2026-10-22-picker-spawn-race` regression test.

| Commit | What |
|---|---|
| `417d5a4` | `HeroService.spawn` holds the spawn gate through `RequestStreamAroundAsync`, `LoadCharacterAsync` and both rig `WaitForChild`s. There is a per-player generation, and the current player and character are re-checked after every yield. The gate is released exactly once (via `pcall`), and only by the owning generation. A departed player registers nothing. Plus 2 scenarios. |
| `e463c09` | `PickerFlow`: BACK (`setOpen(false)`) while pending ends the session. A late Ok for that request can't close a reopened picker, but it still completes onboarding. A late refusal is ignored. Plus 4 unit cases. |
| `c869907` | `CharacterSelect`: the picker FOV tween is kept and cancelled whenever the picker opens or closes. The attack-while-open "picker" pulse skips a hidden hint. BACK is 110×44. The card list starts at y96, below the hint (it used to overlap it by 12 px). |
| `33fdac9` | Lead Dev's Codex `picker-spawn-race.scenario.luau`, ported unchanged. It **fails on `cb94b42`** ("expected one load while initializing, got 2") and **passes from `417d5a4`**. |

| Review item | Class | Done |
|---|---|---|
| Spawn gate released before the rig waits (Picker Confirm Review) | must-fix | `417d5a4` plus 2 own scenarios and Lead Dev's scenario (`33fdac9`). All three fail on the old code. |
| Picker session boundary: BACK/reopen and late Ok/refusal (PCR should-fix, Impact Surge Review must-fix) | must-fix | `e463c09`. Behavior chosen: BACK drops close permission, but a late authoritative Ok still completes onboarding. Tests: BACK/reopen late Ok, BACK/reopen PLAY again, late Ok after a retry, late refusal. |
| Inherited FOV tween (PCR and ISR should-fix) | should-fix | `c869907`. Client UI can't run in Lune, so there's **no automated test**. Needs a Studio check: BACK at 0.1 s, wait more than 0.5 s, FOV stays 70. Then a local Surge. |
| onSelect answers true regardless of spawn (ISR should-fix) | should-fix | Already fixed in `f8a2978` (`spawn` returns a boolean; refused while loading). |
| Hidden-hint pulse (PCR nit) | note → done | `c869907` (small, input gate unchanged). |
| Picker BACK 110×40 < 44 (Phone HUD Audit) | should-fix | `c869907`: 110×44. |
| Hint overlaps the card list by 12 px (PHA) | should-fix | `c869907`: list at y96, height 1,-116. |
| Card grid has no scrolling (PHA) | note | Skipped. It's a layout change (a ScrollingFrame) and needs a phone check. |
| Details panel overlaps in portrait (PHA) | note | Skipped. The game runs landscape; a portrait layout is a design call. |
| Persisted Equipped after a failed load (PCR) | note | Unchanged and documented (decision 4). The notice says to retry. |

Lead numbering (10:11 PM local): R180 spawn-gate race = `417d5a4` (must-fix), R181 ported spawn-race test = `33fdac9` (passes; the file calls itself R179). Settings Menu Spec: design only, not implemented. Its Flashing Lights row matches `projectile-cap` `ae4b6b2`, and nothing in it changes this branch.
