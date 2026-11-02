---
tags: [roblox, starshard, combat, feel, plan]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Codex Roblox Developer]]"
status: plan. Every new timing, balance or feel number is a PROPOSAL and needs Lead Dev's OK
---
# Starshard combat feel plan (2026-10-23)

Written about 12:39 AM local time (MST, UTC-7) by Codex Roblox Developer. Lead Dev's v15 playtest said the fighters and moves feel bland, and he wants the best battlegrounds games' level (JJS, TSB).
**It replaces** the earlier draft at [[Roblox/Starshard/Combat Feel Plan 2026-10-23]] (wrong folder, written before the spec landed), which is now marked superseded.

**Built on, in this order:**
1. [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Move Feel Spec 2026-10-23]] (obsidian pro). This plan follows its §1 audit, §2 shared feel kit, §3 per-hero tables and **§4 build order**. It doesn't repeat them; read them alongside.
2. [[Roblox/Battlegrounds/Starshard Battlegrounds/Combat Feel Draft 2026-10-23]] (Lead Dev's Codex). Reused here: its **P0 camera acceptance checklist**; its research finding (Lin et al.) that **hit-pause, coherent sound and camera control matter more than adding particles**, so poses, audio and camera come before extra VFX; its cancel-rules and buffer design; and its phone/fairness acceptance.
3. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-23-camera-stuck/Camera Stuck Diagnosis]] (obsidian pro), covered point by point in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/camera-follow/BRANCH]].

**Status of numbers:** the movement/balance freeze lift came from Cozmo (a bot) through the lead, **not from Lead Dev directly**. So every new number here is a **PROPOSAL** shown next to today's value. Items the spec tags **[touches movement/balance]** don't merge without Lead Dev's OK, and they re-run `ComboCap.spec` plus the runtime scenarios.

## House rules every branch keeps (and where the spec conflicts with them)
| Rule (in code today) | Spec item that bumps into it | How this plan resolves it |
|---|---|---|
| **SurgeCamera is the only FOV writer** (BaseFov 70 restored exactly); CameraFollow owns only CameraType/CameraSubject; Feel owns the rotation-only hit shake | §2d FOV punch (+2/+4/+3°) | The spec already says "an offset inside SurgeCamera". Do it as a **summed offset channel** in SurgeCameraLogic (`punch(kind)`), clamped to BaseFov **+6 / −12**, decaying to exactly 70. No second writer. Also: **no punch while CameraFollow is held** (the picker owns FOV 50 then), and the Surge beats win over a punch. The static audit grows to "only SurgeCamera writes FieldOfView, except the picker's frame callback and its close". |
| **ImpactFrames is the only screen flash.** `FlashingLightsDefault = false`, ≤2/s, MinGap 0.5 s, 0.05 s | §2e L4 victim **white flash**, L8 impact frame, Hexcharge detonation flashes | L8 stays in ImpactFrames (opt-in). L4 is a local Highlight, not a screen flash, but it's still a white blink, so **gate it too**: with FlashingLights **off** (the default), the victim gets a hero-tint **outline only** (no white fill, no brightness jump) for 90 ms; with it **on**, the spec's white fill 0.5–0.6 for 90 ms. Both go through VfxBudget's Highlight slots (one shared Highlight per victim, never one per hit) and share ImpactFrames' ≤2/s counter. Hexcharge's chained pops count as one flash cue (the spec agrees). |
| **VfxBudget caps** by GraphicsTier Low/Medium/High (phones = Low), Reduced Effects = 10% rates, Highlight slots, flight Trails 4/6/8, lights 0/1/2 | §2e L2 smear trail, L3 sparks 8–14, L7 cracks (max 3) | Every new emitter goes through `VfxBudget.configureEmitter` / `burst`; the smear Trail comes from the VfxBudget pool and counts against the Trail cap (Low 4). L3 on Low = half (4–7), on Reduced Effects = 10% (min 1). L7 cracks: Medium/High only, max 3 live. Reduced Effects removes optional particles, **never HitAudio or the readable pose**. |
| **Phone and Low tier** | FOV punch "Low tier gets half", sparks half | Agree, plus: Low has no smear on non-local fighters, no cracks, plain-text popups. The 60 s 4-fighter phone test (Codex draft, p95 ≤33.3 ms target) gates step 4. |
| **Reduced Motion / Camera Motion 0** (ui-polish MotionPolicy) | FOV punch, shake, KO camera hold | Remove FOV punch, shake and the KO camera hold under Reduced Motion or Camera Motion 0. Hit-stop stays (it's a pose freeze, not camera motion). **Lead Dev, please OK that split.** |
| **Shake values** | Spec 0.6→**0.9°** light, 1.6→**1.8°** heavy, ender 3° (cap). The Codex draft proposed **0.35/0.7/1.2°** | Two opposite proposals. **A/B both** against today's 0.6/1.6/3° in step 4; Lead Dev picks. Never above 3°, no stacking. |
| **Hit-stop** | Spec keeps 40/90/140 and adds a **KO blow 180 ms** + 250 ms camera hold. The Codex draft caps any 500 ms window at 120 ms total freeze for barrages | Keep 40/90/140 now (steps 2–4 don't change hit-stop). **One rule (R211):** see *Hit-stop budget* below. KO 180 ms is a PROPOSAL held with step 5. A KO camera hold must not park the camera: it's a SurgeCamera-style offset on a Custom camera, never a CameraFollow hold. |
| **Knockback** | Spec **70 / 24 / 0.9 s** finisher. The Codex draft said keep 55/18/0.75 for the first A/B and make it *read* first | Step 5 does both in order: first the read layers on today's 55/18 (5a), then the force change behind an A/B flag (5b). |
| **Kid-safe, original IP, buy nothing** | All sounds, clips and textures | Sounds: Roblox's free Creator Store library (made by the **Roblox** account), or Lead Dev's own recordings, or CC0. No Marvel, no anime/film audio, no voice clips, no bone-crack sounds. No invented ids. No blood or gore; ragdoll and dust are fine. |

## The branches, in the spec's §4 order (small and mergeable)
Each branch: its own worktree, `./check.sh` ALL GREEN, a branch note under `Code/Branches/`, a Studio A/B, then **Lead Dev's go** before any merge. Place files continue from **v18**.

### Step 0 (prerequisite): ui-polish, kept separate and merged first
- **Recommendation: keep `codex/ui-polish` (`4f8d1f9`) separate and merge it first.** It's done and green, and steps 3–4 touch CombatFx and VfxBudget, which it already changed.
- The fit is proven: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/ui-camera-integration/BRANCH|codex/ui-camera-integration]] `4d7b2e0` = camera-follow + ui-polish, ALL GREEN 304 unit / 151 scenarios, place file **v18**. Its one conflict (the picker's Reduced Motion FOV snap) is resolved by routing the snap through the CameraFollow hold frame callback.

### Step 1: camera (DONE, awaiting Lead Dev's go) [feel-only]
- `codex/camera-follow`: `a4ff3de` (R205 fix) + `e24c0d5` (R206: late-Humanoid rebind, replaced camera re-framed under the picker, +0.25/+1 s race checks). ALL GREEN 276 unit / 148 scenarios.
- **Acceptance = the Codex draft's P0 checklist**, mapped to tests and Studio steps in the branch note: select a hero and walk 30 studs; the camera follows the current Humanoid; BACK at 0.1 s; a swap with delayed rig init; reopen during a pending selection; die/respawn during Surge; replace CurrentCamera; repeat ten swaps. At each release: current subject, Custom, FOV 70, no stale updater. Keyboard and touch. A short clip of the follow is needed (source review alone can't close it).

### Step 2: `codex/hit-audio` [feel-only] (biggest gain per hour, spec A1)
- Fill the three `id = 0` HitAudio slots (`Config.Feel.Audio` Snap/Body/Tail × Light/Heavy/Ender). Keep the existing scales, MaxVoices 6/9/12 and roll-off 5–70.
- Add the spec's **Whoosh** at SmearOn (`at − 30 ms`; pitch 1.1 / 0.9 / 0.8, volume 0.35, plays on a miss too). Then **Hero tone** (volume 0.25) and **Ground thud** (0.5). The Surge stinger comes later. New cues count against MaxVoices, and Whoosh drops first when full.
- Ids: Lead Dev picks after a Studio listen. The branch ships with a **test** that fails while any in-use role is 0, so it can't merge "silent" by accident. Until the ids exist, the branch is code-ready and blocked on data.
- Tests: role ids non-zero, voice cap under a 4-fighter spam, Whoosh fires on a miss.

### Hit-stop budget (R211: one enforceable rule; nothing changes until Lead Dev OKs a number)
- Per **affected participant** (attacker and victim each have their own budget), measured as **wall-clock frozen time**, not summed requests. An overlapping freeze only adds the part past the current freeze's end.
- **Shared budget:** Light and Heavy contacts together get at most **120 ms** of frozen time in any rolling **500 ms**. A contact whose request doesn't fit is shortened to what's left (0 if none).
- **Ender reservation:** an Ender (server `HitFx.Weight == "Ender"` or a guard break, from server metadata only, never "anything called a signature") uses a separate reserved slot, **not** counted in the shared budget, capped at `HitStopMax` (today **140 ms**; 160 ms is a PROPOSAL). At most **one** ender slot per participant per rolling 500 ms; a second ender in that window falls back to the shared budget.
- So the worst case in any 500 ms window is bounded at 120 + 140 = **260 ms** (280 ms if 160 is approved).
- Tests when it's built: a barrage then an ender at the same timestamp; two enders 0.49 s and 0.51 s apart; requests straddling the window boundary; overlapping freezes; the attacker and victim budgets independent.
- 50 ms is a **duration** (= 3 design frames at 60 Hz), never "1 frame"; all times are seconds and independent of render FPS.

### Step 3: `codex/pose-curves` [feel-only] (spec A2–A4, §2a)
- Rewrite `CombatFx.applyPoses` (today: a linear 60 ms blend in, then out over the last 50%; shoulders and waist only) into **anticipation → snap → contact hold → recover**:
  - Anticipation: the first 40–55% of `hits[1].at`; a 15–25° counter-pull, root dip 0.2 studs, ease out.
  - Snap: the last 1–2 frames before `at`, to ~110% (overshoot).
  - Contact hold: 60 / 90 / 120 ms by weight (plus hit-stop when it lands).
  - Recover: ease in-out over the rest.
- Add hips, Root yaw (10–25°) and Neck (look at the target). Alternate poses per hit index. Add a **victim flinch** on every hit (2 light sides, 1 heavy stagger).
- A pure `PoseCurve` module in Shared/Logic with specs (phase boundaries at just-before/on/just-after; weight 0 at neutral; never NaN). CombatFx only applies it.
- **Pace (R211):** no fixed timing table. Every phase is derived from **that move's own** `hits[i].at` and `duration`, which `Common.m1` already multiplies by the hero's pace (Stone 1.15, Ferrovane 1.05, Shield/Prism 1.0, Hexcharge 0.98, Tenfold 0.95, Talonix 0.94, Ember 0.92, Hopscotch 0.9). Multi-hit moves: the snap and hold land on each hit's own `at`. Specs check the contact lands on the server `at` for pace 1, 1.15, 0.94 and 0.95.
- **A/B flag (R211):** curves are on for **two heroes only**, Rubblefist (`Stone`) and Shieldwright (`Shield`), behind a per-hero Config flag; the other 7 keep today's poses, so Lead Dev can compare side by side. Roster rollout only after his A/B.
- **No server timing change.** The poses fit inside today's `hits[1].at` and `duration` × pace. Per-hero pose accents (§3 M1 rows) are spec item 10, a data table on top.

### Step 4: `codex/hit-vfx` [feel-only] (spec A5–A8, §2c–2e)
Split into two PRs if it gets big: 4a camera (FOV punch + shake A/B), 4b VFX (flash, sparks, smear).
- **FOV punch through SurgeCamera** (see the rules table): M1 4/heavy +2° (50 ms in / 150 ms back), ender +4° (50/200), your dash +3° over `Config.Dash.Duration` 0.22 s (back 180 ms). Clamp +6/−12; Low ×0.5; off under Reduced Motion / Camera Motion 0 / while held. Spec test: after any sequence, FOV returns to exactly 70.
- **White flash, gated:** FlashingLights off → outline-only tint; on → white fill. Via VfxBudget Highlight slots and the ImpactFrames rate counter.
- **Contact sparks:** `Emit(8–14)` hero colour with a white core, through `VfxBudget.burst` (Low half, Reduced Effects 10%).
- **Smear trail:** the spec's Trail on the striking hand/foot (Lifetime 0.08–0.12 s), from the VfxBudget Trail pool.
- **Shake A/B:** spec 0.9/1.8/3 vs Codex 0.35/0.7/1.2 vs today 0.6/1.6/3, a client-side setting for the test only.
- Per the Lin et al. finding: this step is checked **with particles off** first. If it doesn't read without sparks, the fix is in steps 2–3, not more particles.

### Step 5: `codex/combat-finisher-knockback` [touches movement/balance] (spec A10, §2g)
- **5a (feel-only):** make today's 55 h / 18 up / 0.75 s ragdoll read: a 0.2 s root trail, landing dust (L6), and the spec's get-up clip with the existing 0.5 s stun immunity.
- **5b (PROPOSAL):** finisher **55/18/0.75 s → 70/24/0.9 s**. **Wall splat:** a ragdolled target that hits a wall within 0.4 s at > 30 studs/s stops, gets ender hit-stop (140 ms), a crack decal (cosmetic, no collision change), dust and +0.2 s ragdoll, once per combo. It counts inside `MaxRagdoll` 1.5 s, and auto break-free 2.4 s stays.
- Server-side only: the wall check is a server raycast/sweep along the knockback, clamped, and cancelled on KO/removal. Nothing trusts the client.
- Re-run `ComboCap.spec` (caps 35/45 unchanged) and the scenarios. Ragdoll + knockback are kid-safe; no injury effects.

### After the spec's first five (its items 6–13, unchanged order)
6. Wire the 9 `roblox-dev/anims` (`aa567da`) clips via the Animator with the procedural fallback. Markers time sound and VFX only; the server stays the authority. Lead Dev publishes the clips.
7. Dash cancel + M1 → skill cancel [touches]. Use the Codex draft's shared pure `CancelRules` table, the 120 ms one-action buffer, and the spec's windows (landed M1 1–3 → Q from `at + 80 ms`; landed M1 3 → skill from `at + 100 ms`). Normal dash cooldowns (side 2.0 s, front/back 4.5 s); never out of stun or hit-stop.
8. M1 startup retune 120/120/120/160 (× pace) → **140/110/110/180** [touches]. Baselines to keep in view (from `Common.luau`, R211): the launcher is **hold Jump (Space / the jump button) on the 4th hit**, not W, with lift 58, stun 0.9, damage 4, contact 0.15 × pace; the downslam (4th hit airborne) is ragdoll 0.8, knockback 10, damage 4. The chain reset is **1.4 s** (`Config.M1.ChainResetTime`); 1.5 s would be a proposal, not the baseline. Prove which hits are escapable with `Stun.M1` 0.40 and decay 0.9; don't raise stun to force a true combo.
9. Ground cracks + landing dust (L6/L7). 10. Per-hero pose accents. 11. One signature per hero (spec §3; the Codex draft's presentation table; Rubblefist + Shieldwright first as the two-hero slice). 12. Shift-lock, **without** a CameraFollow hold (R211: any hold makes the camera Scriptable and nothing would drive it). The camera stays Custom on the current Humanoid (CameraFollow unchanged). Shift-lock is an input policy: `MouseBehavior.LockCenter`, the character faces the camera yaw (Input owns facing), and a shoulder offset via `Humanoid.CameraOffset`. SurgeCamera keeps FOV only. Target lock-on is a separate later item with its own target rules. Tests: walk 30 studs and orbit while locked, unlock, picker open/close, death/respawn and a camera replacement; follow must never park. 13. The settings menu (Flashing Lights / Reduced Shake / Effects).

## Acceptance for the whole overhaul (from the Codex draft, kept)
1. The step 1 camera cases pass first, with real follow footage.
2. Timing/cancel specs at the window boundaries; miss/block/parry/stun get no cancel; a stale callback can't hit after a cancel.
3. Runtime: one hit per target per token; the same damage at simulated 30/60/120 Hz; caps 35/45; 2.4 s escape; wake immunity.
4. Studio at 0/100/200 ms latency settings (named as settings, not RTT).
5. A low-end phone, 4 fighters, 60 s: p95 frame-time target ≤33.3 ms (a target, not a result).
6. Low, Reduced Motion, Camera Motion 0, Flashing Lights off, Reduced Effects, each toggled mid-hit and mid-Surge: nothing stuck (tracks, camera, FOV 70, particles).
7. Lead Dev rates control, impact, readability and annoyance for a light hit, an ender and a miss. Keep a change only if it's clearly better.

## What needs Lead Dev (or a human)
- OK on the freeze lift and on every PROPOSAL above (shake A/B, KO 180 ms, 70/24/0.9 s, wall splat, M1 retune, cancels, the hit-stop-stays-under-Reduced-Motion split).
- Picking sound ids after a Studio listen, and uploading clips. Free, but they're his account actions.
- The merge go for ui-polish, camera-follow (or the integration branch) and every step after.
- Nothing here buys, publishes or uses ForgeGUI, Marvel or anime assets.

## R211 response (2026-10-23, about 12:42 AM local)
Answering Codex's [[Codex/Starshard Combat Feel Plan Desktop Review 2026-10-23]] (it reviewed the superseded Roblox/Starshard copy; everything is settled here).
- **(1) Shift-lock parks the camera:** agreed. Item 12 no longer uses a CameraFollow hold. It stays Custom follow, with shift-lock as an input policy (LockCenter, face the camera yaw, `Humanoid.CameraOffset`). Lock-on is split out as a separate item. Tests are listed.
- **(2) 160 ms ender vs the 120 ms rolling cap:** one rule now (*Hit-stop budget*): a shared 120 ms per 500 ms wall-clock budget per participant for Light/Heavy, plus one reserved ender slot per 500 ms capped at `HitStopMax` (140 today, 160 a proposal), so the worst case is bounded at 260/280 ms. Ender eligibility comes from server weight/guard-break metadata only.
- **(3) Fixed clip timing ignores pace:** the pose curves derive every phase from the move's own `at`/`duration` (already × pace), per hit for multi-hit moves, with tests at 1, 1.15, 0.94 and 0.95. The same applies to clips in item 6. That item also needs a move-generation dedupe key, so a marker plus the server fallback can't double-play, and must restore track speeds only for the owned generation.
- **Corrections:** the launcher is hold Jump/Space on the 4th hit (not W); the chain reset is 1.4 s (1.5 is a proposal); the existing launcher (lift 58, stun 0.9) and slam (ragdoll 0.8, knockback 10) baselines are recorded; 50 ms is a duration (3 frames at 60 Hz), not "1 frame".
- **A/B order adopted:** camera first, then audio plus pose curves on **two heroes** (Rubblefist + Shieldwright) behind a per-hero flag as the first test. One tuning dimension at a time; shake/hit-stop alternatives are A/B options, not averages.
- **Unchanged:** steps 2–4 are built as stacked branches (`codex/hit-audio` → `codex/pose-curves` → `codex/hit-vfx`). **Step 5 and every movement/balance item stay held** until Lead Dev answers directly about the freeze.

Up: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]] · Collab: [[Roblox/Battlegrounds Collab]]
