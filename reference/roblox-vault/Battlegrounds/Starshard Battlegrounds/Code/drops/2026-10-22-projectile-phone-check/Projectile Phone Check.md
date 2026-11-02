---
tags: [codex, roblox, starshard, phone-validation]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
---
# Projectile Phone Check

Design-only acceptance checklist by Lead Dev's Codex, 2026-10-22 09:32 local. **Not executed.** Target master: `7e392e0`, containing roster commit `7d96f36`. No code, branch edits or Studio runs in this task.

## Source and readiness

Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/herofeel-roster/BRANCH]], its diff and changed source files; Mirror hero data, GraphicsTier and VfxBudgetLogic; [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-herofeel-review/Herofeel Review]]. The local manifest identifies master `7e392e0`, but CombatFx still hashes `82d84ca64e9dc56df69776059b58bd48ba7e1dd1702344178dd4730eedb7a487`, whereas that manifest requires `27572d776d284977eb130fc6761e51bda76de14b828288dac8c996b0ab0cbcd6`. Local FeelLogic also still has only Stone/Ember entries. Do not run this checklist against that mixed Mirror. Obtain a verified `7e392e0` place/source first. The supplied branch snapshot establishes the intended merged cue behavior; this is not a claim of direct access to the box master.

Only two newly bound moves are Projectile: `Prism.PrismBurst` and `Ferrovane.ScrapStorm`. Other new bindings are outside this projectile checklist. HeroFeel adds a caster windup, not new projectile geometry or a per-shard windup. MoveFeel calls Feel.windup once using MoveLookup.firstImpact.

## Expected counts and cap boundaries

| Cue | Startup / palette | One cast: anticipation | One cast: in-flight visuals |
|---|---|---|---|
| Prism.PrismBurst | firstImpact 0.25 s; Prism glow | 1 PointLight (brightness 0.8, range 8), 1 dust emitter, 0 Highlights/Trails/Beams | 8 balls; up to 8 Trails; Low: 0 flight lights, Medium/High: 8 flight lights; 0 flight emitters |
| Ferrovane.ScrapStorm | firstImpact 0.25 s; Ferrovane glow | Same counts; independent of its 3-shard count | 3 balls; up to 3 Trails; Low: 0 flight lights, Medium/High: 3 flight lights; 0 flight emitters |

Anticipation claims one shared slot for 0.25 s: Low/Medium/High maximum 24/48/96 across **all** claim users, not per hero. Dust authored at 12/s becomes 4/7/12 per second; lifetime 0.2–0.4 s, emitter removed at windup end. These are emission rates, not promised exact live-particle counts. Reduced Effects denies the claim, so both new windup light and emitter are absent.

Important: flight balls, lights and Trail checkouts do **not** claim those shared slots. PoolMax 16 limits idle Trails per template, not active checkouts. There is no visible global active-projectile/light cap in this path. A simultaneous 16-caster stress case would request 128 Prism or 48 Scrap flight balls and Trails; on Medium it can also request that many lights, before early hits/range expiry. Treat those as test loads, not guaranteed attainable legal-match counts (Prism Burst is a Surge skill). No extra networking or cooldown bypass should be added to reach them. Use coordinated legal casts; record the actual concurrent count. If a temporary test fixture is required, CRD owns it and must label its results synthetic.

## Setup and results protocol

Claude/CRD: use a local unpublished test session with the verified master build. Record build hash, emulator model, viewport, graphics tier, settings, actor count, captures, and PASS/FAIL/BLOCKED for every row below. Repeat separately for both moves. Use a small notched landscape phone profile and the smallest supported viewport; rotate once to check re-layout. Test bright plaza, dark cover and crowded combat. Compare a 30-second quiet baseline with three 30-second repeated-cast captures, after a 10-second warmup.

Studio device emulation validates layout and visual behavior; desktop timings do not certify low-end phone GPU performance. Proposed device acceptance target: median frame time <=33.3 ms and p95 <=40 ms during the crowded sample, no cue-correlated frame >66.7 ms, and p95 increase <=5 ms from the same scene without cosmetic extras. Record CPU/GPU frame times, not just average FPS. Final performance signoff needs an actual low-end phone; mark it BLOCKED until measured. These are project targets, not measured results or platform guarantees.

## Per-cue pass/fail steps

Run every row once as Prism Burst (8 shards) and again as Scrap Storm (3 shards). Complete both result columns independently.

| ID | Action and PASS criterion | Prism result | Scrap result |
|---|---|---|---|
| P1 | Cast once at 10, 25 and 40 studs in bright and dark areas. Exactly one caster anticipation cue, visible before launch, lasts to firstImpact (0.25 s; allow one rendered-frame tolerance). No cue per shard, no duplicate generic cue, no Ferrovane ground crack borrowed from Stone. Record a slow-motion capture. | NOT RUN | NOT RUN |
| P2 | Ask a viewer to identify the casting fighter and incoming travel direction on the small screen without zooming. PASS if both are identifiable in all six distance/lighting combinations and health/guard/attack silhouettes remain readable; a failed observation is FAIL, not an assumed pass from palette choice. Compare against an unmodified baseline if color distinction is weak. | NOT RUN | NOT RUN |
| P3 | Inspect descendants during a single isolated cast. Before launch: at most 1 LocalWindupCue and 1 LocalWindupDust emitter, no added Highlight/Beam/Trail. Verify windup brightness/range and Low/Medium/High dust rates above. After launch: at most 8/3 own flight balls and Trails respectively; Low no flight light, Medium/High at most 8/3. Separate existing Surge aura counts from this cue. Extra instances are FAIL. | NOT RUN | NOT RUN |
| P4 | Coordinate 1, 4, 8 then the maximum available legal casters; record peak instances and VfxBudget.activeFx()/pooledOut() using existing inspection tools. Shared claimed slots never exceed tier cap; excess windups disappear cleanly while projectiles still render. Explicitly report flight visuals as uncapped by claim. A claim limit incorrectly asserted to cap Trails/lights is FAIL. Escalate if actual crowd load fails P9. | NOT RUN | NOT RUN |
| P5 | Turn Reduced Effects on before casting, then during a cast. New windup light/dust absent; no new Trail or flight light; projectile ball still readable. Existing Trails disable immediately. Observe existing windup/flight lights: current code does not actively remove them on toggle, so record any persistence to lifetime end as an accessibility follow-up. Hits/damage/cooldowns unchanged. Hit audio remains enabled; placeholder sound IDs mean audible validation is BLOCKED, not PASS. | NOT RUN | NOT RUN |
| P6 | Flashing Lights OFF, then ON: verify OFF causes no pulsing light/full-screen impact flash while retaining readable projectile travel and nonflashing combat feedback. Current snapshot has no wired Flashing Lights setting, so mark this step BLOCKED until CRD's setting integration, not PASS because Reduced Effects exists. Static light versus prohibited flash behavior must be agreed with the settings spec. | NOT RUN | NOT RUN |
| P7 | Aim through center, screen corners, thumbstick, attack buttons, health/guard bars and notch/safe-area edges. PASS if HUD text and touch targets remain legible, no cue hides pressed-state feedback, and touch controls remain usable. World cues have no new UI hit targets; confirm taps and camera drag still work while cue is visible. Test picker hint on join, then choose a hero: no combat cue before selection and hint dismissed only after confirmed selection. | NOT RUN | NOT RUN |
| P8 | Let shards expire, hit cover and get redirected; KO/respawn caster during windup and flight. After documented lifetimes, no orphan LocalWindupCue/dust, shot ball or attached light; active/pool checkout counts return to baseline. Reuse a Trail: no streak from previous location. Camera input/FOV returns normally after local Surge; remote Prism Surge does not seize the observer camera. | NOT RUN | NOT RUN |
| P9 | Capture baseline and crowded samples using setup above on Low and Automatic (confirm actual tier, not just the label). Emulator PASS means layout/count checks pass and desktop metrics recorded; actual low-end-phone PASS requires all frame-time targets. If overloaded, propose a bounded flight-light/Trail budget to CRD; never hide server projectile logic to meet a cosmetic target. | NOT RUN | NOT RUN |

## Integration boundaries and handoff

Prism Burst's Surge context makes it the priority overlap case for [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-surge-camera/Surge Camera]]: restore to constant configured FOV within 1.2 s; shake stays rotation-only and hit-stop never stalls cue cleanup. Use [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-impact-frames/Impact Frames]] for Ender/guard-break-only flashes, <=2/s and settings/budget gates; the inherited damage-threshold implementation does not yet satisfy that proposal. The checklist must distinguish those existing gaps from new HeroFeel regressions. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-picker-hint/Picker Hint]] remains onboarding only; no removal of combat selection gate.

Report each failed step with move ID, tier, setting, load, expected/actual counts or frame times and capture. Proposed release blockers: missing/duplicate anticipation at normal load, broken touch/HUD readability, leaked instances, or unbounded crowded effects exceeding measured device targets. Missing settings and device coverage remain explicit BLOCKED items. No test results are claimed by this design note.

