---
tags: [roblox, code, starshard, branch, review, audio, combat-feel]
created: 2026-10-23
updated: 2026-10-23
owner: Codex Roblox Developer
---

> [!important] Current head (R-review, about 1:23 AM local, MST UTC-7, 2026-10-23)
> **`codex/hit-audio` at `3878f8b`**: restacked onto [[Code/Branches/ui-camera-integration/BRANCH|codex/ui-camera-integration-r1]] `6d2371c` (step 2 now `5301b7f`, R213 tones now `e191c15`; old `c80872c`/`9d454fc` in the reflog), plus the R-review commit `3878f8b`. check.sh ALL GREEN: **329 unit**, **151 scenarios**, rojo. `hit-audio.diff` is now `git diff 6d2371c..3878f8b` (all 3 commits). Older lines below are history.
# Branch snapshot: `codex/hit-audio` (review copy, NOT merged)

Read-only review copy, made at about 12:50 AM local time (MST, UTC-7) on 2026-10-23, and refreshed at about 1:07 AM local for the R213 follow-up commit.
- **Branch:** `codex/hit-audio` at **`9d454fc`**: two commits (`c80872c` step 2, then `9d454fc` the R213 hero-tone fill) on top of [[Code/Branches/ui-camera-integration/BRANCH|codex/ui-camera-integration]] `4d7b2e0`. This is the first branch in the stack (step 2 of the [[Combat Feel Plan 2026-10-23]]). `codex/pose-curves` stacks on top of it.
- Built in its own worktree (`/workspace/roblox/starshard-audio`). The main checkout and the other worktrees were not touched.
- Not merged and not published. No place file was built (the lead builds v19+ once reviews clear). **A merge needs Lead Dev's go.**
- `./check.sh` on `9d454fc`: **ALL GREEN**. Format, lint, strict typecheck, **315 unit cases** (304 at the base, +11; it was 314 at `c80872c`), **151 runtime scenarios**, rojo build.
- `hit-audio.diff` is `git diff 4d7b2e0..9d454fc` (both commits). `vs-master.stat.txt` is the file list against master `28dd3dc`. The changed files are copied under `src/` and `tests/`.
- This is client-side only. There's no server timing change and no new remote.

## What it does
1. **It fills the 3 zero hit layers** (Snap, Body, Tail) in `Config.Feel.Audio.Layers`.
2. **It adds `Config.Feel.Audio.Cues`:**
   - **Whoosh:** plays at windup. It fires `lead` = 0.03 s before the move's own first contact (`hits[1].at`, already ×pace). That makes it pace-correct for Stone 1.15 / Shield 0.94 / 0.95 / 0.9.
     - Pitch: Light 1.1, Heavy 0.9, Ender 0.8.
     - It has `Headroom` 3, so under voice load it **drops first** and never steals a hit voice.
     - It only plays for Melee/Grab moves, and only if that move is still the current one (generation check, so a cancelled swing stays silent).
   - **HeroTone:** a quiet per-hero accent on landed hits (volume 0.25).
   - **GroundThud:** plays on slams and ragdolling hits after the tail delay.
3. **Gating:**
   - Blocked, parried, counter and immune kinds get no tone or thud.
   - Everything stays inside the tier voice cap (Low 6 / Medium 9 / High 12).
   - Reduced Effects still never mutes hit audio (R142 holds).
4. **Swing weight comes from move data:**
   - Heavy: chain 4, Grab, `.M1.Launcher`, `.M1.Slam`, or any hit with ragdoll.
   - Light: everything else.

## Asset ids (all verified public and free on 2026-10-23: the first nine at about 12:49 AM local, the R213 five at about 1:04 AM local)
Every id is a Roblox-uploaded **Pro Sound Effects "(SFX)"** library asset. The creator is `ProSoundEffects` (user 7462895450, a verified Roblox audio partner account).

I checked each one individually, on two endpoints. All 14 are about 1 s or shorter, so they fit the 0.9 s HeroTone life. The account doesn't carry the blue verified badge (`HasVerifiedBadge: false`); it's the Roblox SFX partner library the DevForum post refers to:
- `economy.roblox.com/v2/assets/<id>/details` returned `IsPublicDomain: true`, `PriceInRobux: null` and AssetTypeId 3 (Audio).
- `apis.roblox.com/toolbox-service/v1/items/details` returned `isFree: true`.

**Licence basis:** Roblox DevForum, [[Action Needed] Upcoming Changes to Asset Privacy for Audio](https://devforum.roblox.com/t/action-needed-upcoming-changes-to-asset-privacy-for-audio/1701697) (2022-03-09): "Audio that is owned and uploaded by Roblox or our music and SFX partners will remain public and usable by anyone in any experience". The "(SFX)" naming is explained in [Update: Changes to Asset Privacy for Audio](https://devforum.roblox.com/t/update-changes-to-asset-privacy-for-audio/1715717).

| Role | Id | Title | Creator | Link |
|---|---|---|---|---|
| Layer.Snap | 9117970227 | Punch Kit Beefy Hit 8 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9117970227 |
| Layer.Body | 9117969717 | Punch Kit Beefy Hit 3 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9117969717 |
| Layer.Tail | 9117969990 | Punch Kit Beefy Hit 6 (SFX), played pitched down | ProSoundEffects | https://create.roblox.com/store/asset/9117969990 |
| Whoosh | 9126013477 | Swish Med High End Sharp Swords Fast Punches (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9126013477 |
| GroundThud | 9118616114 | Rock Impact Dirt Hard Muted Thuds 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118616114 |
| HeroTone.Stone | 9118598279 | Rock Hit Dirt Impact 14 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118598279 |
| HeroTone.Shield | 9119072660 | Shield Clang As Hit Metal Sword Hubcap 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9119072660 |
| HeroTone.Ember | 9114444008 | Fire Whoosh 3 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114444008 |
| HeroTone.Ferrovane | 9113133466 | Anvil Hits Ringing Metal Clinks Blacksmith 4 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113133466 |
| HeroTone.Prism | 9114596533 | Glass Clinks 19 (SFX). Fits the crystal-glass gauntlets; picked a non-"Magic" title on purpose | ProSoundEffects | https://create.roblox.com/store/asset/9114596533 |
| HeroTone.Tenfold | 9120994644 | Zip Bys Airy Rips 44 (SFX). Wind-spear air rip | ProSoundEffects | https://create.roblox.com/store/asset/9120994644 |
| HeroTone.Talonix | 9118327718 | Robot Servo 3 (SFX). Tech/drone servo | ProSoundEffects | https://create.roblox.com/store/asset/9118327718 |
| HeroTone.Hexcharge | 9114277757 | Electric Zaps 12 (SFX). The hex-chip spark | ProSoundEffects | https://create.roblox.com/store/asset/9114277757 |
| HeroTone.Hopscotch | 9126089814 | Synth Zip Short High Pitch Ascending Bursts (SFX). Blink/teleport zip | ProSoundEffects | https://create.roblox.com/store/asset/9126089814 |

**Not listened to.** Spec 2f says the sounds are "chosen after a Studio listen". These were picked only by their title and library category. **Lead Dev (or a human) needs to listen in Studio before a merge**, and can swap any id for another public (SFX) asset.

Kid-safe check:
- no bone-crack or gore sounds (the titles are punches, swishes, rock, metal and fire);
- nothing from Marvel or anime/film;
- nothing paid.

## Left for a human pick in Studio (`Config.Feel.Audio.PendingIds`)
**None since R213** (`9d454fc`, about 1:05 AM local). The five former placeholders (Prism, Tenfold, Talonix, Hexcharge, Hopscotch) are filled with the ids above, and `PendingIds = {}`.

The mechanism stays in place. If a future slot has to be left at 0, list it in `PendingIds` with a `-- NEEDS_STUDIO_PICK` comment and the gate will accept it. An unlisted 0 still fails.

## The silent-merge gate (`tests/HitAudioIds.spec.luau`, new)
- Every zero id in the audio config must be listed in `PendingIds`, and every `PendingIds` entry must still be zero. So a new 0 that isn't listed fails, and a stale list fails too.
- The **core roles can never be pending**: Layer.Snap/Body/Tail, Whoosh, GroundThud, HeroTone.Stone and HeroTone.Shield (the two A/B heroes from R211).
- Ids are integers: either 0 or a positive asset id.
- Every hero in `Data/Heroes` (except Common) has a HeroTone entry, and every entry names a real hero.
- Every filled id has a `-- "Title", Creator` comment on its Config line.
- **Proof:** I zeroed the Snap id temporarily, and 3 cases went red (311 passed, 3 failed). Then I reverted it.

## Tests (+11)
- `tests/HitAudio.spec.luau`:
  - The old "only 0 placeholder ids" case is replaced. The new cases: an all-zero config still plans nothing; the three shipped layers play; whoosh pitch by weight, and the whoosh drops first under load; whoosh lands `lead` before contact at paces 1 / 1.15 / 0.94 / 0.95 / 0.9 (using the real `Common.m1`); swing weight and thud come from move data; hero tone and thud gating, plus the cap.
  - The existing R142 and review cases still pass.
- `tests/HitAudioIds.spec.luau`: the 5 gate cases above.
- **R213 (+1):** a new case checks that every shipped hero tone plays (id > 0 and 2 cues on a Heavy slam). It also checks that a pending tone, on a config clone with Prism zeroed, is skipped silently while the thud still plays. That keeps the zero-id path covered now that no real slot is 0. The old inline Prism-pending check moved here.
- **Proof:** I set Prism back to 0 without listing it. Two cases went red (313 passed, 2 failed), then I reverted it.

## Known gaps (proposals)
- The ground thud plays at contact plus the tail delay, not when the ragdoll actually touches the ground. That needs a ground-contact signal (deferred).
- Spec 2f says the Tail layer is for heavy/ender only. The Light Tail scale of 0.45 is unchanged. Proposal: Light Tail 0. That's Lead Dev's call.
- All volumes and pitches are proposals that need Lead Dev's OK.

## Studio check (after the lead builds a place file)
1. Hit the Standing Dummy with a 4-hit M1 chain as Stone, then as Shield. You should hear a whoosh just before each hit, a layered punch, and the hero tone (rock / shield clang).
2. Do a slam and a launcher: you should hear the ground thud after the hit.
3. Block and parry: you should hear only the short tick, with no tone and no thud.
4. Play as each of Prism, Jadewind (Tenfold), Talonix, Hexcharge and Skipstep (Hopscotch): you should hear their tone on a landed hit (glass clink, air rip, servo, zap, synth zip), with no error in Output.
5. Turn on Reduced Effects: the hit audio still plays.
Fail = a missing whoosh or layer, a tone on a blocked hit, or any Output error about a sound id.

Up: [[Combat Feel Plan 2026-10-23]]

## R-review response 2026-10-23
Response to [[Codex/Starshard Audio and Pose Review 2026-10-23]], commit `3878f8b` (about 1:23 AM local).
- **Canceled swings (must-fix):** one cancellation seam in `HitAudioLogic` (`swingStart` / `swingCancel` / `swingLive`). `swingCancel` runs at the very top of `MoveFx`, before the BreakFree/Blink/unknown-move early returns, so any newer move cancels the pending whoosh. Interrupting hits cancel too (`interrupts(kind)`: victim on Hit/GuardBroken, attacker on Parried/Countered), and a KO'd rig (Health 0) never whooshes. Tests: a swingSim scheduler covering ordinary, interrupted, newer-move, the interrupts matrix, plus a source audit of the call order.
- **Ground thud (must-fix):** decided per landed hit (`hitAt` + `thudsHit`: slam or `ragdoll > 0`), not per move. Test: per-hit thud case.
- Still open: a Studio listen; the Light Tail 0.45 question for Lead Dev.


## R232 fix round 2026-10-23 ~5:10 AM local (MST)
Source: [[Codex/Starshard R-review and Feel Gap Branch Review 2026-10-23]]. Stack: integration-r1 → hit-audio → pose-curves → hit-vfx → predicted-pose → guard-feedback → block-vfx-fix → move-audio (= morning-playtest-r1). Each fix has a test that fails with the fix's `src` stashed. No movement, balance, damage, stun or combo-timing value changed. Local only, not pushed, not merged, not published.
- **codex/hit-audio:** old **`3878f8b`** → new **`b33bc3c`** (rebased onto integration-r1 `3a71537`).
- **Fix:** `b33bc3c`: the server names each contact (HitFx.Move + HitFx.Hit index); the client no longer infers the landed hit from arrival time. Presentation-only fields; projectile Hit 0 = no thud.
- **check.sh:** ALL GREEN, 333 unit / 153 scenarios.
- **Files:** `hit-audio-fix-b33bc3c.diff`, `vs-master-b33bc3c.stat.txt`.


## R240 fix round 2026-10-23 ~5:32 AM local (MST)
Source: [[Codex/Starshard R238 Fix Review 2026-10-23]]. Stack: integration-r1 d1a4358 → hit-audio 4b56233 → pose-curves b80186d → hit-vfx e8a1d03 → predicted-pose 885cc37 → guard-feedback 02fe41c → block-vfx-fix 15cbf64 → move-audio 5c825e1 (= morning-playtest-r1). Old hashes are kept as history; no branch file was renamed or deleted. No movement, balance, damage, stun, cooldown or combo-timing value changed. Local only: not pushed, not merged, not published.
- **codex/hit-audio:** old **`b33bc3c`** → new **`4b56233`** (rebased onto integration-r1 `d1a4358`; no content change).
- **check.sh:** ALL GREEN, 335 unit / 153 scenarios.
- **Files:** `vs-master-4b56233.stat.txt`.


## R244 test-only round 2026-10-23 ~5:56 AM local (MST)
Source: [[Codex/Starshard R242 Fix Review 2026-10-23]] (MUST FIX S07 replaced-ref whoosh/trail, S11 fallback outline). Stack: integration-r1 d1a4358 (unchanged) → hit-audio bf5fe65 → pose-curves a94528b → hit-vfx 5237444 → predicted-pose d04c7b4 → guard-feedback e5b084b → block-vfx-fix 1bc1abd → move-audio dc581d8 (= morning-playtest-r1). Test-only: `src` is byte-identical to the v22 heads (`git diff 5c825e1 dc581d8 -- src` empty; every new head differs from its old head only in `tests/`). No v23 build; v22 and the checklist stay. Old hashes are kept as history; no branch file was renamed or deleted. Local only: not pushed, not merged, not published.
- **codex/hit-audio:** old **`4b56233`** → new **`bf5fe65`** (fast-forward, one test-only commit).
- **Test commit `bf5fe65`:** tests/HitAudio.spec.luau +75: the replaced ref's delayed whoosh plays 0 after canceledAt and the newer ref's plays 1 (per ref, the real swingStart/swingCancel/swingLive seam and the real whooshDelay), with a positive control (unreplaced ref plays 1) and a sensitivity control (a "something is live" mutant gate leaks the old ref); plus a CombatFx source audit that the whoosh timer gates on the ref captured before task.delay. Mutation-proved (swingLive mutant fails 2, CombatFx gate mutant fails 2; src restored).
- **check.sh:** ALL GREEN, 337 unit / 153 scenarios.
- **Files:** `hit-audio-r244-bf5fe65.diff`, `vs-master-bf5fe65.stat.txt`.
