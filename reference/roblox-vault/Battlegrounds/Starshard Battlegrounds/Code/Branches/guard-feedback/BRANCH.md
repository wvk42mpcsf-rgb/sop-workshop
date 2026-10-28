---
tags: [roblox, code, starshard, branch, review, combat-feel]
created: 2026-10-23
updated: 2026-10-23
owner: Codex Roblox Developer
---

> [!important] Current head (about 4:21 AM local, MST UTC-7, 2026-10-23)
> **`codex/guard-feedback` at `24ac1ac`** (2 commits: gaps 3 + 5 `d780960`, Hero Stance Spec rewrite `24ac1ac`) on [[Code/Branches/predicted-pose/BRANCH|codex/predicted-pose]] `2f7d462`. Worktree `/workspace/roblox/starshard-guard`. `./check.sh` ALL GREEN: **382 unit**, **162 runtime scenarios**, rojo build. `guard-feedback.diff` = `git diff 2f7d462..24ac1ac`.

> [!note] Gap numbering: the parent brief had gaps 5 and 8 swapped. This folder uses the numbering in [[Claude/Starshard Feel Gap Review 2026-10-23]] (5 = idle/run stances, 8 = Surge finisher confirm beat).

# Branch snapshot: `codex/guard-feedback` (review copy, NOT merged)
Stack (each branch is based on the one before; none is merged): master `28dd3dc` ← ui-camera-integration-r1 `6d2371c` ← hit-audio `3878f8b` ← pose-curves `e3d7156` ← [[Code/Branches/hit-vfx/BRANCH|codex/hit-vfx]] `6904843` (frozen for Codex re-review, untouched) ← [[Code/Branches/predicted-pose/BRANCH|codex/predicted-pose]] `2f7d462` ← [[Code/Branches/guard-feedback/BRANCH|codex/guard-feedback]] `24ac1ac` ← [[Code/Branches/block-vfx-fix/BRANCH|codex/block-vfx-fix]] `9b2f4ee` ← [[Code/Branches/move-audio/BRANCH|codex/move-audio]] `eacfbab`.

**Gap mapping:** gap **3** (blocking isn't visible) and gap **5** (default idle/run → per-hero stances, [[Claude/Starshard Hero Stance Spec 2026-10-23]]). Smoke: [[Roblox/Battlegrounds/Starshard Battlegrounds/Playtests/scenarios/13-guard-visible.json|S13]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Playtests/scenarios/15-hero-idle-stance.json|S15]] (Claude's revised S15).

## Gap 3: visible guard (`d780960`)
- Server (`CombatService`): replicated model attributes **`Guarding`** (set when `SetBlock` is accepted) and **`GuardLow`** (guard < 30%). Both clear on release, guard break (same server step as the GUARD BREAK HitFx), stun, ragdoll and KO. No block rule, guard number or timing changed.
- Client: holds the existing `Guard` pose while `Guarding` is true (snap in / out, inside the Stance layer), a faint hero-tint shimmer on Medium/High (one VfxBudget slot; off on Low and with Reduced Effects), and a crack overlay when `GuardLow`.
- Runtime: `tests/runtime/guard.scenario.luau` ("S13 gap 3" cases).

## Gap 5: Hero Stance Spec, all 9 heroes (`24ac1ac`, replaces the first stance pass in `d780960`)
- `Shared/Logic/StanceLogic` (pure data + maths): K1/K2/K3 keys per hero, breathing, an **upper-body-only** run layer weighted on **each hero's own `walkSpeed`** (read only: from 0.35× to 0.65×; Stone 14 reaches it), weight rate 0.2 s, return 0.25 s.
- `Client/Vfx/Stance`: one layer called from **CombatFx's single Stepped handler** in fixed order Stance → poses/returns → settle. Guard pose lives inside the Stance layer. Suppressed while airborne, Guarding, flinching, during a Surge cinematic, or by LOD. LOD: your own fighter always full; others core joints only beyond 60 studs, off beyond 120 (runs on Low too).
- **High fix (Claude's review):** attacks now blend **from the stance** (`Stance.target(motor)`), and on pose end hand back with a **0.25 s smoothstep** return (no identity pops). Only limp / removed rigs write identity.
- **Medium fix:** run threshold uses the hero's own walkSpeed, never a constant 14 and never a WalkSpeed write (wiring grep).
- New rig / hero swap: motors written to identity, stance starts the next frame and reaches full weight within 0.5 s.
- Tests: `tests/Stance.spec.luau` (distinctness, per-hero spot checks, idle ≤ 15°/frame and accent ≤ 45°/frame, accent shoulder X ≥ −10, run on own walkSpeed incl. Stone 14, 0.2 s rate, 0.5 s return, 130° return stays ≤ 15°/frame, LOD, guard, wiring greps); runtime `tests/runtime/stance.scenario.luau` (every hero's HeroId + every stance joint exists; Hopscotch 4 keys, K2 Root lift 0.05).

## Interpretation calls (flag to Claude / Lead Dev)
- Ember run shoulders (0,0,±6); Shield run RS (0,0,8), RE 60; Tenfold and Hexcharge run LS (0,0,−8), LE 30.
- Ember K3 RW ±20 as 4 alternating keys; Skipstep (Hopscotch) K3 legs keyed; Skipstep 0.05 airtime kept (Root.Transform only, data-tunable).
- Accent (K3) frames may move up to 45°/frame; idle/breath frames stay ≤ 15°/frame (S15 A3's limit is about the attack ↔ stance blend, which holds).

## Held
- Published idle/run clips (need Lead Dev). The procedural stance is the fallback and needs nothing.
- The Blocking-dummy-permanent-pose smoke check (gap 3 d) follows from the attribute; no dummy-specific code.

## Studio-only smoke pieces (not built; need Lead Dev's OK)
- S13: SmokeProbe `attrLog`, `guardLog`, SmokeAttacker.
- S15: SmokeProbe `poseLog` with kind `Stance` (and poseKind `'Run'`), per-frame Motor6D Transform angles.

- Not merged, not published, no place file built or overwritten (only check.sh's own rojo build check inside the worktree). **A merge needs Lead Dev's go.** No asset chosen, bought or uploaded.
- Packages / ServerPackages / tools are symlinked into the worktree and never committed.
- Files here: `<name>.diff` (this branch's own commits only), `vs-master.stat.txt` (whole stack vs master `28dd3dc`), and copies of the changed `src/` and `tests/` files.

Up: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]] · Review: [[Claude/Starshard Feel Gap Review 2026-10-23]] · Author: [[Agents/Codex Roblox Developer]]

## Gap 5 fix, 2026-10-23 ~4:31–4:37 AM local (MST): spec-check RED + YELLOW
From [[Claude/Starshard Gap Branch Spec Check 2026-10-23]]. Fast-forward: **`24ac1ac` → `554a950`** (one commit). check.sh ALL GREEN, **384 unit / 165 scenarios**.
- **RED (Stone and Shield curve poses composed on the stance):** on the joints an attack curve drives, the stance now fades out over `Config.Feel.PoseCurves.Entry` = 0.06 s (the legacy blend-in) and the curve pose **replaces** it (`PoseCurveLogic.stanceShare` + `PoseCurveLogic.compose`). The first frame still starts on the stance; Root keeps only the curve dip; a refused prediction fades back onto the stance. The curve pose data and `poseFor` moved unchanged from CombatFx to `Shared/Logic/PoseCurveLogic` so the test can walk them.
- **RED test:** `tests/runtime/posecompose.scenario.luau` (S17) runs the real shared modules with Roblox CFrames: for Stone and Shield, every move with a curve (jabs, heavy, rush), every joint, 3 stance phases, every frame after the entry, the final Transform must be within 1° and 0.01 studs of the pure curve pose. Verified it fails with 24ac1ac's `stance × curve` formula (first miss: Shield M1.1 Waist, 5° at 0.067 s); a control asserts the old formula misses by > 45°.
- **YELLOW (stance came back after the ~0.3 s flinch during a 1.0 s guard-break stun):** the server's `syncGuard` now also mirrors the existing stun phase as a `Stunned` model attribute (`StanceLogic.stunnedAttribute(phase)`), and CombatFx's `isSuppressed` reads it (`StanceLogic.suppressed`). No stun duration changed (GuardBreakStun 1.0, AttackerStun 0.6). Tests: Stance.spec unit cases, and guard.scenario "a guard break keeps Stunned on for its whole 1.0 s stun", which checks it's still on at 0.5 s and just before 1.0 s, and off within a frame after.
- Files: `guard-feedback-fix-554a950.diff`, `vs-master-554a950.stat.txt`, changed files in `fix-554a950/`. The earlier `guard-feedback.diff` and copies are the 24ac1ac state.
- Unreviewed. Not merged, not published. v20 was built from the integration branch (see morning-playtest-r1).


## R232 fix round 2026-10-23 ~5:10 AM local (MST)
Source: [[Codex/Starshard R-review and Feel Gap Branch Review 2026-10-23]]. Stack: integration-r1 → hit-audio → pose-curves → hit-vfx → predicted-pose → guard-feedback → block-vfx-fix → move-audio (= morning-playtest-r1). Each fix has a test that fails with the fix's `src` stashed. No movement, balance, damage, stun or combo-timing value changed. Local only, not pushed, not merged, not published.
- **codex/guard-feedback:** old **`554a950`** → new **`dd370f3`** (rebased onto predicted-pose `c6c4576` (11760d0, 9e5682e, e55d45a ≡ 554a950), then fix).
- **Fix:** **`dd370f3` (R235, for Claude's re-check):** curve poses end on the stance, not neutral. `share = 1 - into*fade*(1 - recoverT)`, recoverT 0 until the last contact's hold ends, smoothstep to 1 at the duration. Tests: new `posechain.scenario` (S18) runs Shield and Stone M1 chains starting 0–10 frames after the previous move: handover frames ≤ 15°/frame, last frame within 1° of the stance (3° for sub-frame phases, worst 2.67°); S17 updated; Stance.spec R235 case. Fails on 554a950 (S18 114.1° LeftShoulder handover; Stance.spec 2 failures; S17). Coverage added: an unflagged attacker's ordinary M1 stun holds a standing Shield victim's stance off for all of Config.Stun.M1, then recovers (passes on 554a950 too; coverage only).
- **check.sh:** ALL GREEN, 398 unit / 170 scenarios.
- **Files:** `guard-feedback-fix-dd370f3.diff`, `vs-master-dd370f3.stat.txt`.


## R240 fix round 2026-10-23 ~5:32 AM local (MST)
Source: [[Codex/Starshard R238 Fix Review 2026-10-23]]. Stack: integration-r1 d1a4358 → hit-audio 4b56233 → pose-curves b80186d → hit-vfx e8a1d03 → predicted-pose 885cc37 → guard-feedback 02fe41c → block-vfx-fix 15cbf64 → move-audio 5c825e1 (= morning-playtest-r1). Old hashes are kept as history; no branch file was renamed or deleted. No movement, balance, damage, stun, cooldown or combo-timing value changed. Local only: not pushed, not merged, not published.
- **codex/guard-feedback:** old **`dd370f3`** → rebased **`df8a304`** (onto predicted-pose `885cc37`) → new **`02fe41c`** (fix).
- **Fix `02fe41c` (MUST FIX):** each new attack now blends from the pose actually rendered, not from `Stance.base`.
  - `Stance.rendered(motor)` returns the settled value from last frame.
  - CombatFx captures it at curve, flinch and legacy pose starts (`entryFrom` / `entered`).
  - `PoseCurveLogic.entryWindow / entryResidual / entryBlend` lerp it into the authored target over `max(Entry 0.06, min(Return 0.25, first contact))`. The residual holds at age ≤ 0, so hit-stop freezes it.
  - Contact frames stay authored, and no timing value changed.
- **Tests:** S18 `posechain.scenario` was rewritten (`simulate` with modes visual / wall / interrupt / refuse). It now covers:
  - Shield and Stone chains started on the wall clock while the old pose is frozen by hit-stop {0, 3, 6, 9 frames} or mid-recover (gaps -10..4 frames, phase 0 / 0.5);
  - interrupted entries (1–3 frames);
  - refused predictions blending out at 3 / 9 / 15 frames, then a new press 0–10 frames later;
  - the review's 30° control.

  PoseCurve.spec adds 3 R240 cases (residual, window, source audit). With the fix's `src` stashed: 4 scenario and 3 unit failures.
- **Tolerances (R240, enforced in `tests/runtime/posechain.scenario.luau` S18 and `tests/PoseCurve.spec.luau`):**
  - **Strict first-render handover:** this is the first rendered frame after ANY attack start, whatever its age: 0, a sub-frame phase > 0, or ≤ 0 while hit-stop holds it. On that frame every joint, on both the new pose and the old pose handing back, must be ≤ 15° from the previous rendered frame. It is tracked explicitly (`justStarted`) and never inferred from age. Hand-back, gap and idle frames are also held to 15°.
  - **Running frames:** allowed max(15, authored + carried + 1)°.
    - *authored* is the same move from a settled stance over the ages actually rendered (0 while frozen).
    - *carried* is Δresidual × the angle from the rendered start to the pose. It is separately bounded by 1.5 × angle × frame / window.
  - **Finite-sample endpoint scope:** only a curve that COMPLETES has an endpoint. That means its next frame has visual age > duration and it was not faded or replaced. Its last rendered frame must be within 1° / 0.01 studs of the settled stance when frame-aligned (phase 0; hit-stop holds whole frames), or within 3° for a sub-frame start. The 3° is a sampling tolerance only: one frame of the recover's smoothstep tail, worst case 2.67°. A replaced or refused curve has no endpoint; its successor's first render is held to the strict rule.
  - **Measured worst cases (lune):**

    | Mode | First render | Handback | Ends |
    |---|---|---|---|
    | visual | 1.04° | 0.39° | 2.67° (sub-frame) |
    | wall-clock / frozen | 1.48° | 0.23° | 2.06° |
    | interrupt | 0.34° | 0.22° | 0.43° |
    | refuse | ~0° | 1.24° | 0.23° |

    On dd370f3 the same cases reached 104.6° (wall), 66° (refuse), 38° (interrupt) and 21.6° (visual phase 0.6).
- **check.sh:** ALL GREEN, 403 unit / 173 scenarios.
- **Files:** `guard-feedback-fix-02fe41c.diff`, `vs-master-02fe41c.stat.txt`.


## R244 test-only round 2026-10-23 ~5:56 AM local (MST)
Source: [[Codex/Starshard R242 Fix Review 2026-10-23]] (MUST FIX S07 replaced-ref whoosh/trail, S11 fallback outline). Stack: integration-r1 d1a4358 (unchanged) → hit-audio bf5fe65 → pose-curves a94528b → hit-vfx 5237444 → predicted-pose d04c7b4 → guard-feedback e5b084b → block-vfx-fix 1bc1abd → move-audio dc581d8 (= morning-playtest-r1). Test-only: `src` is byte-identical to the v22 heads (`git diff 5c825e1 dc581d8 -- src` empty; every new head differs from its old head only in `tests/`). No v23 build; v22 and the checklist stay. Old hashes are kept as history; no branch file was renamed or deleted. Local only: not pushed, not merged, not published.
- **codex/guard-feedback:** old **`02fe41c`** → new **`e5b084b`** (rebased onto predicted-pose `d04c7b4`; no content change).
- **check.sh:** ALL GREEN, 409 unit / 173 scenarios.
- **Files:** `vs-master-e5b084b.stat.txt`.
