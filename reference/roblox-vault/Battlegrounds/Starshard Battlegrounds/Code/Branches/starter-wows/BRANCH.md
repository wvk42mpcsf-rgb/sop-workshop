---
tags: [roblox, code, starshard, branch, vfx, audio, playtest]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/starter-wows
base: 99b13f9 (master)
head: 020fa46
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/starter-wows` (NOT merged, flag OFF)
Made around 1:40 PM local (MST, UTC-7) on 2026-10-25 by Roblox Dev, from the drop `Code/drops/2026-10-25-starter-wows/` (one cosmetic "wow" per starter on a landed hit). Code is my own; the drop's `HeroWow.luau` was read as a spec, not copied.

**Where it is**
- Base: master **99b13f9**. Head: **`020fa46`** (3 commits: WIP, client bounce count + tests, review fix; squash on merge if wanted). Worktree `/workspace/roblox/starshard-wows` (box). Local only, not pushed.
- Flag OFF: new `src/shared/Logic/StarterWow.luau`, `Settings = { Enabled = false }` (pure rules: `plan`, `bounce`, `pitch`, `oncePerCast`, `fresh`, `quakeSteps`/`quakeStep`, `shardCount`/`shard`, `ting`).
- New `src/client/Vfx/HeroWow.luau` (draws from the HitFx packet the server already sends). Changed: `CombatFx.luau` (1 require + 1 call after NeonImpact, inside the `visible` block), `HitAudio.luau` (`HitAudio.voice(position, voice)`, a one-line wrapper over the existing voice pool).
- Tests (my own): `tests/StarterWow.spec.luau` (13, incl. a source scan: no `rbxassetid`, no 6+ digit ids), `tests/runtime/starterwow.scenario.luau` (5, real server moves).
- **Cosmetic only:** no server code, no remotes, no Data edits, no Parts, **no new asset ids** (the ting reuses the Shield HeroTone id already in Config; the shatter reuses the GuardBreak cue). No `src/client/UI/` edits.

**What it does (flag ON)**
- Shield Ricochet Buckler → **Ring**: a Heavy NeonImpact ring at each bounce + a "ting" whose pitch rises 1.00 / 1.08 / 1.16 over the throw and 2 bounces (client count, 1 s window).
- Ember Comet Dive (+ Meteor Drop variant) → **Comet**: a Slam ring at the landing, once per cast.
- Stone Ground Pound (+ Meteor Stomp) → **Quake**: Slam rings marching 3, 6, 9 studs ahead of Stone, 0.05 s apart, once per cast.
- Prism Glass Cage (+ Glass Shatter) → **Shatter**: when the cage's stun ends (hit stun, capped 3 s; 1.5 s fallback), a GuardBreak glass cue + a burst of glow-coloured shards (adornments, 0.3 s), only if the victim still exists.
- Scaling: Low = 1 quake ring / 3 shards / no ting; Medium 3 / 6; High 3 / 8. Reduced Effects = no rings, shards or ting (the cue stays). Reduced Motion = shards don't travel (NeonImpact has its own plan). Ting drops when the voice pool is full.

**Deviations from the drop (for Lead Dev/Owner)**
- Behind an OFF flag.
- **No warm screen grade:** ImpactFrames and Feel own the shared ColorCorrection; a third writer would fight them and bypass the FlashingLights setting.
- Sounds go through the HitAudio group and voice pool (SFX slider, MaxVoices); shatter reuses `GuardBreak`.
- **Bounce count is client-side:** the server sends `Hit = 0` on every buckler HitFx, so the drop's per-Hit pitch would never rise. The client counts hits from one attacker within 1 s (a buckler leg is ≤ 0.8 s, cooldown 9 s).
- Comet and Quake fire once per cast (both are area hits that send one HitFx per victim; 3 dummies would have stacked 3 bursts). Found in review, fixed in 020fa46.
- Cage delay comes from the landed hit's stun, not a constant.
- Shards are HandleAdornments on Terrain (no Parts, no physics, one VfxBudget claim per burst).
- **Possible double sound on hit 1:** the ting layers over the existing per-hit Shield HeroTone. Lead Dev's ear call (drop the ting on n = 1, or lower it).
- HeroWow itself is typecheck-only in the harness (no Instance/Tween runtime); its rules are all in the tested logic module.

**Checks**
- `./check.sh` ALL GREEN: **825 tests / 257 scenarios** (master 812).
- Mutations: **29 of 29 killed** (ships ON, Enabled ignored, any Kind, wrong/missing/extra move map, stun ignored/uncapped/NaN, delay for every wow, no bounce window, backwards clock, no bounce cap, window too short, pitch step/uncapped, Low quake full, quake ignores RE, no quake gap, shards ignore RE, shards fly under RM, shards stack, ting ignores pool/placeholder, fixed pitch, no once-per-cast, once for rings, fresh always, fresh ignores a backwards clock).
- Flag sweep (`rd-flag-sweep.sh`): StarterWow ON → only "StarterWow ships OFF" fails; no REAL failures. `StarterWow` added to `tools/rd-flag-sweep.sh`.
- merge-tree clean against all 8 other roblox-dev branches from today, `roblox-dev/dash-curve`, `codex/v50-own-avatar` d41df76, `codex/v49-surge-reworks-2` 28ec16b.
- 4-angle review + 2 fix passes:
  - Correctness: pass 1 found the per-victim stacking (fixed, spec + scenario + 4 mutants); pass 2 clean (adornment CFrames are Terrain-relative = world; weak tables survive respawns; dead/left victims get no shards).
  - Security: client-only; reads server packet fields with type guards; nothing sent back.
  - Perf/phone/Low: ≤ 3 NeonImpact claims + ≤ 8 adornments per burst, tier-scaled, Reduced Effects/Motion respected, budget-gated.
  - Balance/compat: zero gameplay effect; OFF is master byte-for-byte.

**Still open (needs Studio; R500 lock)**: each wow with the flag on (ting rises over 3 bounces; quake rings march; cage shards burst at stun end); Low and phone counts; Reduced Effects / Reduced Motion; ting volume vs the base tone (double-clang on hit 1). The variant moves (Meteor Drop, Meteor Stomp, Glass Shatter) only wow together with `roblox-dev/move-variants`. Merge or flag flip needs Lead Dev's or Owner's typed yes.
