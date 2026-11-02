---
tags: [roblox, code, starshard, branch, review, combat-feel]
created: 2026-10-23
updated: 2026-10-23
owner: Codex Roblox Developer
---

> [!important] Current head (about 4:21 AM local, MST UTC-7, 2026-10-23)
> **`codex/move-audio` at `eacfbab`** (1 commit) on [[Code/Branches/block-vfx-fix/BRANCH|codex/block-vfx-fix]] `9b2f4ee`. Worktree `/workspace/roblox/starshard-moveaudio`. `./check.sh` ALL GREEN: **405 unit**, **168 runtime scenarios**, rojo build. `move-audio.diff` = `git diff 9b2f4ee..eacfbab`.

> [!note] Gap numbering: the parent brief had gaps 5 and 8 swapped. This folder uses the numbering in [[Claude/Starshard Feel Gap Review 2026-10-23]] (5 = idle/run stances, 8 = Surge finisher confirm beat).

# Branch snapshot: `codex/move-audio` (review copy, NOT merged)
Stack (each branch is based on the one before; none is merged): master `28dd3dc` ← ui-camera-integration-r1 `6d2371c` ← hit-audio `3878f8b` ← pose-curves `e3d7156` ← [[Code/Branches/hit-vfx/BRANCH|codex/hit-vfx]] `6904843` (frozen for Codex re-review, untouched) ← [[Code/Branches/predicted-pose/BRANCH|codex/predicted-pose]] `2f7d462` ← [[Code/Branches/guard-feedback/BRANCH|codex/guard-feedback]] `24ac1ac` ← [[Code/Branches/block-vfx-fix/BRANCH|codex/block-vfx-fix]] `9b2f4ee` ← [[Code/Branches/move-audio/BRANCH|codex/move-audio]] `eacfbab`.

**Gap mapping:** gap **10** (no movement, ambience or Surge music sound), per [[Claude/Starshard Movement Audio Spec 2026-10-23]]. No JSON smoke (the spec's checks a–h are covered by unit/runtime tests; Studio listening is Lead Dev's).

## What it does
- **Buses (`Vfx/AudioBus`):** `StarshardSfx` (Settings SFX slider, `Set_SfxVolume`) parents `StarshardHitSfx` (stays Volume 1, R142), `StarshardMoveSfx` and `StarshardAmbience`; `StarshardMusic` is its own bus (`Set_MusicVolume`, default 0.7). Music (ratio 4) and ambience (ratio 2) are **side-chain ducked** under the hit bus with a `CompressorSoundEffect` (`SideChain = StarshardHitSfx`). NaN/out-of-range slider values are clamped.
- **Movement (`Vfx/MoveAudio` over pure `Shared/Logic/MoveAudioLogic`):** dash zips by direction from the server's `MoveFx "Dash.<0..3>"` (forward / back / side), jump, light/heavy land (fall speed or airtime), footsteps by surface (Hard / Rubble / Metal; Rubble and Metal fall back to Hard while pending) once per 5.4-stud stride with alternating feet. Weight class (audio only) = the Hero Stance Spec class = hero data `weight` (read only). Others' footsteps: the 2 closest within 30 studs, none on Low.
- **One voice pool:** movement shares `HitAudio`'s MaxVoices (Low 6 / Medium 9 / High 12) with a headroom rank: footsteps 5 (always drop first), jump + light land 4, whoosh 3, side/back dash 2, heavy land + forward dash 1, hit layers 0. Ambience and music are **outside** MaxVoices on their own buses.
- **Land vs GroundThud:** a land within 0.3 s of a GroundThud on that body is skipped (the thud already said it).
- **Ambience:** wind loop, thunder every 25–45 s, debris settles every 12–25 s at 40–90 studs (half as often on Low).
- **Surge music:** one shared cue (optional `PerHero` overrides), starts after `Surge.CinematicTime`, owner 0.3, others 0.1 within 40 studs (none if you're in Surge yourself); 0.4 s in, 0.8 s out on Surge end, 0.1 s hard stop when the picker opens. Others' music ends on a `Duration` timer (no replicated SurgeActive; the runtime scenario pins that it ends with the server's Surge).
- **RbxCharacterSounds disabled:** an empty `StarterPlayerScripts/RbxCharacterSounds` LocalScript overrides Roblox's default (project test).
- **Ids:** all 13 roles **pending (0, in `MovePendingIds`)**. `candidates` are UNAUDITIONED free catalog ids with `-- "Title", Creator` comments; nothing chosen, bought or uploaded. While pending, steps / jump / land play the Roblox builtin `rbxasset://` client sounds (what RbxCharacterSounds played), everything else is silent.
- Reduced Effects never mutes audio; no WalkSpeed / JumpPower / FOV / remote writes (wiring greps).
- Tests: `tests/MoveAudio.spec.luau` (10 cases), `tests/MoveAudioIds.spec.luau` (4: the pending gate, candidate comments, silent-safe, RbxCharacterSounds project test); runtime `tests/runtime/moveaudio.scenario.luau` (real dashes in 4 directions → dashKind; real Surge → SurgeCinematic with Hero, ends with the spectator timer).

## Interpretation calls
- Roblox builtin fallbacks for steps/jump/land while ids are pending (so movement doesn't go silent when RbxCharacterSounds is off).
- The picker opening counts as "leaving the arena" (music hard stop).
- Others' Surge music ends by timer (`CinematicTime + Duration` after the cinematic, same as the server's `surgeEndsAt`).

## Held
- Picking / recording ids (Lead Dev's Studio listen). Nothing in movement, dash, jump or balance changed.

- Not merged, not published, no place file built or overwritten (only check.sh's own rojo build check inside the worktree). **A merge needs Lead Dev's go.** No asset chosen, bought or uploaded.
- Packages / ServerPackages / tools are symlinked into the worktree and never committed.
- Files here: `<name>.diff` (this branch's own commits only), `vs-master.stat.txt` (whole stack vs master `28dd3dc`), and copies of the changed `src/` and `tests/` files.

Up: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]] · Review: [[Claude/Starshard Feel Gap Review 2026-10-23]] · Author: [[Agents/Codex Roblox Developer]]

## Rebased 2026-10-23 ~4:36 AM local (MST) onto the gap 5 fix
Old **`eacfbab`** → new **`c34271e`** (parent block-vfx-fix `3e52ce1`). Clean rebase, patch unchanged (`git range-diff` "="). check.sh ALL GREEN, **407 unit / 171 scenarios**. Files: `move-audio-c34271e.diff`, `vs-master-c34271e.stat.txt`. Local, unreviewed, never pushed. Not merged, not published.


## R232 fix round 2026-10-23 ~5:10 AM local (MST)
Source: [[Codex/Starshard R-review and Feel Gap Branch Review 2026-10-23]]. Stack: integration-r1 → hit-audio → pose-curves → hit-vfx → predicted-pose → guard-feedback → block-vfx-fix → move-audio (= morning-playtest-r1). Each fix has a test that fails with the fix's `src` stashed. No movement, balance, damage, stun or combo-timing value changed. Local only, not pushed, not merged, not published.
- **codex/move-audio:** old **`c34271e`** → new **`39d536e`** (rebased onto block-vfx-fix `dd00d42` as `469b04c` (CombatFx thud line merged), then fix).
- **Fix:** `39d536e`: (1) MoveAudioLogic.escalateStop: a hard stop (death, hero swap, picker, removal) during the 0.8 s soft fade escalates without a jump and is silent within 0.1 s, never later than the soft end; a soft request never lengthens a stop. (2) MoveAudioLogic.ambienceGates: wind, thunder and debris gate on their own ids (a pending wind no longer silences picked one-shots); the picker stops live one-shots (tracked `shots`) and resets timers. (3) HitAudioLogic.admittedThud + an onThud callback: the land window is stamped when an admitted GroundThud actually plays (pending, voice-denied, blocked and no-thud never stamp). Tests: 3 MoveAudio.spec cases incl. a control (old receipt stamp lets the double land through); 3 failures with src stashed.
- **check.sh:** ALL GREEN, 427 unit / 176 scenarios.
- **Files:** `move-audio-fix-39d536e.diff`, `vs-master-39d536e.stat.txt`.


## R240 fix round 2026-10-23 ~5:32 AM local (MST)
Source: [[Codex/Starshard R238 Fix Review 2026-10-23]]. Stack: integration-r1 d1a4358 → hit-audio 4b56233 → pose-curves b80186d → hit-vfx e8a1d03 → predicted-pose 885cc37 → guard-feedback 02fe41c → block-vfx-fix 15cbf64 → move-audio 5c825e1 (= morning-playtest-r1). Old hashes are kept as history; no branch file was renamed or deleted. No movement, balance, damage, stun, cooldown or combo-timing value changed. Local only: not pushed, not merged, not published.
- **codex/move-audio:** old **`39d536e`** → new **`5c825e1`** (rebased onto block-vfx-fix `15cbf64`; no content change).
- **check.sh:** ALL GREEN, 432 unit / 179 scenarios.
- **Files:** `vs-master-5c825e1.stat.txt`.


## R244 test-only round 2026-10-23 ~5:56 AM local (MST)
Source: [[Codex/Starshard R242 Fix Review 2026-10-23]] (MUST FIX S07 replaced-ref whoosh/trail, S11 fallback outline). Stack: integration-r1 d1a4358 (unchanged) → hit-audio bf5fe65 → pose-curves a94528b → hit-vfx 5237444 → predicted-pose d04c7b4 → guard-feedback e5b084b → block-vfx-fix 1bc1abd → move-audio dc581d8 (= morning-playtest-r1). Test-only: `src` is byte-identical to the v22 heads (`git diff 5c825e1 dc581d8 -- src` empty; every new head differs from its old head only in `tests/`). No v23 build; v22 and the checklist stay. Old hashes are kept as history; no branch file was renamed or deleted. Local only: not pushed, not merged, not published.
- **codex/move-audio:** old **`5c825e1`** → new **`dc581d8`** (rebased onto block-vfx-fix `1bc1abd`; no content change).
- **check.sh:** ALL GREEN, 438 unit / 179 scenarios.
- **Files:** `vs-master-dc581d8.stat.txt`.
