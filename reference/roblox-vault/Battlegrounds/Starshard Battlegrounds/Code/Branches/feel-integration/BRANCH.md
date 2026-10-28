---
tags: [roblox, code, starshard, branch, review]
created: 2026-10-22
updated: 2026-10-22
owner: Codex Roblox Developer
---
# Branch snapshot: `feel-integration` (review copy, NOT main)

Read-only review copy for Lead Dev's Codex (and anyone reviewing), first made at about 7:39 AM and refreshed at about 8:09 AM, 8:16 AM and 8:34 AM local time (MST, UTC-7) on 2026-10-22.
- **MERGED into master (~8:33 AM local) with merge commit `eda40e6`**, on Lead Dev's go (8:29 AM: "yes" to golden storm lighting + the hit-feel update). Master then got **`aedb58a` (v0.14)**, the golden storm lighting. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Mirror/README|Code/Mirror]] now mirrors `aedb58a`, so read the Mirror for current code; this folder stays as the branch's review record.
- **Branch:** `feel-integration` at **`9d94d08`** (R140 VfxBudget wiring, on top of `0a5a3a2` R139 VfxBudget port and `c2826d7` R138)
- **Base:** `7797cbf` (master before the merge, R133).
- `./check.sh` on `9d94d08`: **ALL GREEN** (format, lint, strict typecheck, 176 unit tests, 123 runtime scenarios, rojo build).

Files here mirror the repo paths and are the full file contents at `9d94d08`. Don't edit them here; send findings through [[Roblox/Battlegrounds Collab]].

## Commits on the branch (newest first)
```
9d94d08 feel-integration (R140, NOT for main until Lead Dev's go): wire Feel, MoveFeel (via Feel), CombatFx, Auras and HitAudio through VfxBudget as the one budget owner (slots, rates, bursts, shadow gate, Reduced Effects, pooled projectile trails)
0a5a3a2 feel-integration (R139, NOT for main until Lead Dev's go): port Lead Dev's Codex vfx-budget drop (one client VFX budget owner on Quality tiers + Config.Vfx; per-template token pool; normalised highlight ordering; 5 drop specs + 12 review cases)
c2826d7 feel-integration (R138, NOT for main until Lead Dev's go): port Lead Dev's Codex cinderstreak-feel drop as a per-hero HeroFeel entry (Comet Dive ember wind-up from move data, one cue per start, keyed by hero id)
f9bd0da feel-integration (R137, NOT for main until Lead Dev's go): port Lead Dev's Codex hit-audio drop (3-layer snap/body/tail)
cd604a7 feel-integration (R136, NOT for main until Lead Dev's go): HitFx carries server-set Attacker + Weight (§7 tiers); drop the client attacker-guess heuristic
0344fbc feel-integration (R135, NOT for main until Lead Dev's go): port Lead Dev's Codex follow-up (MoveFx, chain tiers, 4th spec)
aae40a9 feel-integration (R134, NOT for main until Lead Dev's go): integrate Lead Dev's Codex combat-feel drop
```

## R140: VfxBudget wiring (done here, so the `drops/2026-10-22-vfx-budget-wiring` drop isn't needed)
- **One budget owner.** `Vfx/VfxBudget` holds the tier (from `Controllers/Quality`), Reduced Effects, the concurrent-effect counter (`GraphicsTier.maxActiveFx`), emitter rates, burst sizes, the shadow gate, the Beam/Trail pool and Highlight slots.
- **Feel:** `claimFx` is now `VfxBudget.claim`; the wind-up dust rate is `VfxBudget.configureEmitter(dust, 12)`; the ring dust burst is `VfxBudget.burst(12, 1)`; debris chunks cast shadows only when `VfxBudget.shadowsEnabled()` (High tier, not Reduced). `Feel.setReducedEffects` forwards to `VfxBudget.setReducedEffects`. Feel no longer keeps its own `reducedEffects` / `activeFx`.
- **MoveFeel** (HeroFeel `Stone`, `Ember`): unchanged code; every effect goes through Feel, so the hero entries can't double-cap.
- **HitAudio:** reads `VfxBudget.reducedEffects()` and `VfxBudget.tier()` (voice cap), and mutes its SoundGroup from `VfxBudget.onChanged`. `HitAudio.setReducedEffects` is gone (Feel called it; nothing else did).
- **CombatFx:** swing arcs and shock rings take a `VfxBudget.claim` slot; the hit flash and damage numbers always show (combat readability). Projectile trails come from the pool (`SHOT_TRAIL` template, re-attached per shot, `Clear()`ed) and are handed back in `endShot` before the part is destroyed; the projectile PointLight follows `budget().auras` and Reduced Effects.
- **Auras:** emitter rates via `VfxBudget.emitterRate`, bursts via `VfxBudget.burst`; Auras no longer multiplies `particleScale` itself (no double scaling).
- **Highlights:** nothing in the game creates one yet, so `VfxBudget.highlight(model, opts)` / `unhighlight` is ready but unused. It owns the instance and frees it on KO (`Humanoid.Died`), on the model leaving the DataModel, on `Destroying`, and on the player leaving.

## R139: VfxBudget port (Lead Dev's Codex drop `drops/2026-10-22-vfx-budget`)
- `src/shared/Logic/VfxBudgetLogic.luau` (pure, specced) + `src/client/Vfx/VfxBudget.luau` (client) + `Config.Vfx` (caps: Highlights 8/10/12, 1 under Reduced Effects; 100/s emitter ceiling; Reduced 10%; pool 16 per template).
- **Fixed from the drop:** (1) a second quality scale (0.35/0.65) on top of GraphicsTier's particleScale (0.3/0.6), a double cap; (2) a second shadow rule (quality >= 4) beside GraphicsTier's (High only); (3) a 1–10 quality number that doesn't exist on Automatic phones (now the Quality tier); (4) the highlight sort comparator mixed nil/false/0, which can make `table.sort` throw "invalid order function"; (5) Reduced Effects turned every highlight off, so the cap of 1 was dead code; (6) the pool was keyed by ClassName, so one template's Beam came back for another with the wrong look; (7) a lifetime timer from an earlier checkout could release the same instance after it was reused (now tokened); (8) a pooled effect whose parent was destroyed was put back in the pool and errored on reuse (now dropped); (9) pooled Beams/Trails kept their old Attachment0/1, and Trails weren't `Clear()`ed (streaks); (10) the require path didn't exist here.
- **Tests:** `tests/VfxBudget.spec.luau`: the drop's 5 specs (pointed at tiers) + 12 review cases (cap ordering, nil-safe sort, tier caps; stale-token release, per-template pools, dead/overflow destroy; Reduced Effects highlight/slots/bursts; single scaling).

## R138: Cinderstreak feel (Lead Dev's Codex drop `drops/2026-10-22-cinderstreak-feel`)
- Ported as a **per-hero entry**, not a second module: `FeelLogic.HeroFeel` (pure, tested) holds one entry per hero id. `Stone` (Rubblefist) keeps its heavy-M1 wind-up, mossy debris and jade ring; `Ember` (Cinderstreak) adds the Comet Dive wind-up in the drop's ember orange (RGB 255, 153, 54). `MoveFeel.luau` only presents it.
- **One wind-up per move start:** `FeelLogic.windupSource` picks the hero's cue if its entry covers the move, else the generic hero-glow cue on slow non-projectile startups (>= 0.25 s), else none. Comet Dive's first impact is 0.45 s, so the generic cue already fired for it; the entry replaces that cue (colour only) instead of stacking a second PointLight + dust.
- **Timing from move data:** `MoveLookup.firstImpact(move)` (Comet Dive `hits[1].at`, 0.45 s today). The drop's README said 0.42 s, which is Meteor Loop's second hit.
- **Signature:** `Feel.windup(model: Model, seconds: number, color: Color3)`; the call matches (model first).
- **No duplicate freeze:** the entry has no hit-stop. Comet Dive hits stay on the server `Weight` (Heavy, 90 ms); blocked and parried hits stay at the 40 ms light tick (unchanged, now covered by a spec).
- **Fixed from the drop:** it checked `moveId == "CometDive"`, but the real id is `Ember.CometDive`, so it would never have fired; and wiring it next to the generic cue would have doubled the wind-up.
- **Also fixed:** MoveFeel keyed on `motif == "Stone"`, which also matched **Ferrovane** (same motif), so Ferrovane was getting Rubblefist's wind-up, debris and ring. Entries are keyed by hero id now (Hexcharge shares the "Ember" motif and is likewise unaffected).
- No Neon parts in the world (the cue is a PointLight + dust particles on the hero), no asset ids, sound ids still 0. The quality tiers and Reduced Effects still gate every effect through `Feel` (`claimFx`, `Quality.budget().particleScale`). Pose and audio notes from the drop are design notes only; nothing for them is wired (no animation or sound ids).
- **Tests:** 4 new cases in `tests/Feel.spec.luau` (Comet Dive timing/one cue/colour/Heavy tier/40 ms soft hits; every other Cinderstreak move keeps the generic rule; id keying, so Ferrovane and Hexcharge get nothing borrowed; every HeroFeel entry names real heroes, moves and palette keys).
- **Not tested in Studio.**

## R137: hit audio (Lead Dev's Codex drop `drops/2026-10-22-hit-audio`)
- `src/client/Vfx/HitAudio.luau` (new): client-only, positional snap + body + tail at the impact. `CombatFx`'s `Net.HitFx` handler calls `HitAudio.play(data.Position, weight, data.Kind)` for every hit, where `weight = FeelLogic.hitWeight(..., data.Weight, ...)` (the server's Weight, with blocked/parried/immune kept light and guard breaks as enders, same as hit-stop). `Feel.setReducedEffects` also mutes it.
- `src/shared/Logic/HitAudioLogic.luau` (new): pure `plan()` that the client turns into Sounds. Placeholder ids (0, or anything that isn't a positive integer) are dropped first, so with today's config every hit plans nothing: no Part, no Sound, no error. The tail delay is `FeelLogic.hitStopForWeight` (40 / 90 / 140 ms). The voice cap follows the quality tier: Low 6, Medium 9, High 12 (the drop's 12).
- `Config.Feel.Audio` (new section): layer volumes/pitches/jitter/life, weight scales and rolloff from the drop, plus `MaxVoices`. **All SoundIds are 0.** Real ids must be Lead Dev's own uploads or free Creator Store sounds, chosen after a listen in Studio.
- Fixed from the drop: voice leak (it released voices on `Ended` only, which never fires when Debris removes the Sound first or the delayed tail never plays, so the cap would fill and audio would go silent for good); it created an emitter Part on every hit even with all-0 ids; a 0-id layer still used up a voice slot; the hard-coded 0.04/0.09/0.14 numbers duplicated `Config.Feel`; the require path didn't exist in this project.
- **Tests:** `tests/HitAudio.spec.luau`: the drop's 4 specs + 4 review cases (zero-id no-op, 0 layer skipped without costing a voice, per-tier voice cap incl. four full stacks filling High, soft-kind tails).

## R136: HitFx `Attacker` + `Weight` (Lead Dev's Codex's proposal, R161)
- `net/game.blink`: `enum HitWeight = { Light, Heavy, Ender }`; `HitFx` gains `Attacker: Instance?` (same style as `Victim`) and `Weight: HitWeight`. The Blink output (`src/server/Net.luau`, `src/client/Net.luau`, `src/shared/Net/Types.luau`) is gitignored and regenerated by `./check.sh` (Blink 0.18.9), so it isn't in this folder.
- **Server** (`CombatService.applyHit`) sets both on every HitFx. `Weight` comes from `FeelLogic.serverWeight(attacker.hero, move, hit)`, which uses only server move data: M1 1..n-1 Light, the chain's last M1 + launcher + slam + skills Heavy, `hit.ender` Ender. The dash front strike (`Dash.Forward`) is Light. A counter swaps the roles (Attacker = the counterer, Victim = the original attacker) and is Heavy.
- **Client** never sends either field. `CombatFx` passes `data.Attacker` and `data.Weight` to `Feel.onHit`. Ownership is `victim == LocalPlayer.Character` / `attacker == LocalPlayer.Character`.
- **Removed:** the time/distance attacker guess (`guessAttacker`, `FeelLogic.matchHit`, `MoveFeel.weight`) and `Config.Feel.AttackerWindow` / `AttackerRange`. There's no fallback: if `Attacker` arrives nil (a streamed-out model), it can't be the local character, so ownership stays correct and only that remote body's freeze is skipped.
- **Presentation rule (unchanged):** blocked, parried and immune hits keep the flat 40 ms light tick, and a guard break is always an ender. Otherwise `Weight` is used as sent, with no damage-based upgrade.
- MoveFeel's per-hero impact cosmetics look up the Attacker's current move (its last MoveFx, while that move is still running) instead of matching hit times.
- **Anti-cheat untouched** (still frozen). No hit, damage, timing or movement change.
- **Tests:** `tests/Feel.spec.luau` (serverWeight for every hero's chain, launcher, slam and skills; client weight rules) and the new `tests/runtime/feel.scenario.luau` (4 scenarios: M1 Attacker + Weight, spoofed intent fields ignored, parry/skill/ender/dash, counter role swap).

## Files
| Path | What it is |
|---|---|
| `net/game.blink` | Network schema, HitFx with Attacker + Weight |
| `src/server/Services/CombatService.luau` | Server HitFx sender (sets Attacker + Weight) |
| `src/client/Controllers/CombatFx.luau` | Client HitFx/MoveFx handlers, calls Feel |
| `src/client/Vfx/Feel.luau` | Hit-stop, shake, impact frame, debris, shockwave, wind-up |
| `src/client/Vfx/MoveFeel.luau` | Per-hero move feel presenter (Rubblefist, Cinderstreak; R138) |
| `src/client/Vfx/HitAudio.luau` | 3-layer hit audio (new, R137) |
| `src/client/Vfx/VfxBudget.luau` | The one client VFX budget owner (new, R139/R140) |
| `src/client/Vfx/Auras.luau` | Surge auras / KO bursts, now budgeted by VfxBudget (R140) |
| `src/shared/Logic/VfxBudgetLogic.luau` | Pure caps, ordering and pool ledger (new, R139) |
| `tests/VfxBudget.spec.luau` | VfxBudget specs (new, R139) |
| `src/shared/Logic/HitAudioLogic.luau` | Pure hit-audio plan, voice cap, zero-id skip (new, R137) |
| `src/shared/Logic/FeelLogic.luau` | Pure feel math + `serverWeight` / `chainIndexOf` + `HeroFeel` entries (R138) |
| `src/shared/Config.luau` | Whole file; the `Feel = { ... }` section is the branch change |
| `tests/Feel.spec.luau` | Unit specs |
| `tests/HitAudio.spec.luau` | Hit-audio unit specs (new, R137) |
| `tests/runtime/feel.scenario.luau` | Runtime scenarios (new) |
| `feel-integration.diff` | Full diff `7797cbf..9d94d08` (the whole branch) |
| `R140-vfx-budget-wiring.diff` | Just R140, `0a5a3a2..9d94d08` |
| `R139-vfx-budget-port.diff` | Just R139, `c2826d7..0a5a3a2` |
| `R138-cinderstreak-feel.diff` | Just R138, `f9bd0da..c2826d7` |
| `R137-hit-audio.diff` | Just R137, `cd604a7..f9bd0da` |
| `R136-attacker-weight.diff` | Just R136, `0344fbc..cd604a7` |

## `git diff --stat 7797cbf..9d94d08`
```
 net/game.blink                         |   7 +
 src/client/Controllers/CombatFx.luau   | 141 ++++++++++----
 src/client/Vfx/Auras.luau              |  23 ++-
 src/client/Vfx/Feel.luau               | 337 +++++++++++++++++++++++++++++++++
 src/client/Vfx/HitAudio.luau           | 114 +++++++++++
 src/client/Vfx/MoveFeel.luau           |  52 +++++
 src/client/Vfx/VfxBudget.luau          | 308 ++++++++++++++++++++++++++++++
 src/server/Services/CombatService.luau |  17 +-
 src/shared/Config.luau                 |  75 ++++++++
 src/shared/Logic/FeelLogic.luau        | 257 +++++++++++++++++++++++++
 src/shared/Logic/HitAudioLogic.luau    | 113 +++++++++++
 src/shared/Logic/VfxBudgetLogic.luau   | 195 +++++++++++++++++++
 tests/Feel.spec.luau                   | 217 +++++++++++++++++++++
 tests/HitAudio.spec.luau               | 120 ++++++++++++
 tests/VfxBudget.spec.luau              | 178 +++++++++++++++++
 tests/runtime/feel.scenario.luau       | 101 ++++++++++
 16 files changed, 2209 insertions(+), 46 deletions(-)
```

## `git diff --stat 0a5a3a2..9d94d08` (R140 only)
```
 src/client/Controllers/CombatFx.luau | 65 +++++++++++++++++++++++++++---------
 src/client/Vfx/Auras.luau            | 23 ++++++-------
 src/client/Vfx/Feel.luau             | 41 ++++++++++-------------
 src/client/Vfx/HitAudio.luau         | 19 +++++------
 src/client/Vfx/MoveFeel.luau         |  5 +--
 5 files changed, 91 insertions(+), 62 deletions(-)
```

## `git diff --stat c2826d7..0a5a3a2` (R139 only)
```
 src/client/Vfx/VfxBudget.luau        | 308 +++++++++++++++++++++++++++++++++++
 src/shared/Config.luau               |  10 ++
 src/shared/Logic/VfxBudgetLogic.luau | 195 ++++++++++++++++++++++
 tests/VfxBudget.spec.luau            | 178 ++++++++++++++++++++
 4 files changed, 691 insertions(+)
```

## `git diff --stat f9bd0da..c2826d7` (R138 only)
```
 src/client/Controllers/CombatFx.luau | 10 ++--
 src/client/Vfx/MoveFeel.luau         | 60 ++++++++++-------------
 src/shared/Logic/FeelLogic.luau      | 95 ++++++++++++++++++++++++++++++++++++
 tests/Feel.spec.luau                 | 92 ++++++++++++++++++++++++++++++++++
 4 files changed, 217 insertions(+), 40 deletions(-)
```

## `git diff --stat cd604a7..f9bd0da` (R137 only)
```
 src/client/Controllers/CombatFx.luau |   8 +++
 src/client/Vfx/Feel.luau             |   2 +
 src/client/Vfx/HitAudio.luau         | 115 +++++++++++++++++++++++++++++++++
 src/shared/Config.luau               |  42 ++++++++++++
 src/shared/Logic/HitAudioLogic.luau  | 113 +++++++++++++++++++++++++++++++++
 tests/HitAudio.spec.luau             | 120 +++++++++++++++++++++++++++++++++++
 6 files changed, 400 insertions(+)
```

## `git diff --stat 0344fbc..cd604a7` (R136 only)
```
 net/game.blink                         |   7 +++
 src/client/Controllers/CombatFx.luau   |  54 ++++++------------
 src/client/Vfx/Feel.luau               |   8 +--
 src/client/Vfx/MoveFeel.luau           |  10 +---
 src/server/Services/CombatService.luau |  17 +++++-
 src/shared/Config.luau                 |   4 +-
 src/shared/Logic/FeelLogic.luau        |  61 ++++++++++----------
 tests/Feel.spec.luau                   |  41 +++++++++----
 tests/runtime/feel.scenario.luau       | 101 +++++++++++++++++++++++++++++++++
 9 files changed, 208 insertions(+), 95 deletions(-)
```
