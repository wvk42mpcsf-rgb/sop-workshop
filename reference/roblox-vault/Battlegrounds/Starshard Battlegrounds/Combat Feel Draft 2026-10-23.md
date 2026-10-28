---
tags: [codex, roblox, starshard, combat, design]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Codex]]"
status: draft-for-review
---
# Combat feel overhaul draft

## Codex addition (2026-10-23): research and proposal

Requested by the 00:23 local relay in [[Lead Dev's AIs/Codex Inbox]]. Baseline: hash-verified master 28dd3dc. References: [[Roblox/Battlegrounds Collab]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-combat-feel/README]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-ui-polish/Claude Notes]], [[Faith/Christian Ethics for Agents]].

Draft for CRD/Claude review, not implementation or a claim of TSB/JJS parity. No competitor frame data was measured. Numbers below are our proposed test values. The inbox reports the movement/balance freeze lifted; server authority, child-safe presentation and existing escape protections remain design requirements. Camera-fix review takes priority when its source arrives; that patch is not available locally yet.

### Research saved as learned

Roblox's CameraSubject example binds the camera to the current character's Humanoid. Scriptable mode takes camera control away from the built-in scripts. This supports checking both subject and camera ownership after replacement rigs, rather than changing FOV alone. Sources: [CameraSubject](https://create.roblox.com/docs/reference/engine/classes/Camera/CameraSubject), [camera modes](https://create.roblox.com/docs/workspace/camera).

AnimationTrack provides marker signals and playback-speed controls. Use markers to coordinate presentation while server timestamps schedule actual hits; animation events must not grant damage. Source: [AnimationTrack](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack). Roblox recommends validating remote inputs, context, timing and permissions server-side: [client/server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary).

Lin et al.'s *What Features Influence Impact Feel?* identifies hit stop, coherent sound and camera control as potentially influential in its comparative framework. This is design evidence, not a causal guarantee or a prescription for our millisecond values. Prioritize coherent poses/audio/camera before adding more particles. [Primary paper](https://zkwen.site/articles/lin22features.pdf).

### P0 camera review contract

Baseline CharacterSelect takes Scriptable ownership on open and restores saved CameraType on close, but does not explicitly rebind CameraSubject. This is a plausible failure seam, not proof of the reported runtime cause.

CRD's patch must restore Custom follow and CameraSubject to the **current** character's Humanoid when the picker releases ownership. A delayed Humanoid from an obsolete character must never win. Resolve CurrentCamera at the point of use and handle camera replacement. CharacterAdded must rebind after initialization, with generation/cancellation checks; an intentional open picker keeps its showcase camera until it closes. Cancel prior picker/FOV work before releasing. Restore Config.Camera.BaseFov and clear ownership after picker, death, swap and Surge cancellation. Avoid restoring a stale saved Scriptable type from an earlier picker session.

Acceptance: confirmed v15-or-newer title/build; select hero and walk 30 studs; camera follows current Humanoid; BACK at 0.1 s; swap with delayed rig initialization; reopen during pending selection; die/respawn during Surge; replace CurrentCamera; repeat ten swaps. At each release assert current subject, Custom type, base FOV, and no stale updater. Test keyboard and touch. Record timestamped client subject/type/character generation plus short clips. Source review alone cannot close Studio follow behavior.

### Timing language and baseline

One design frame = 1/60 s = 16.67 ms. Implement seconds on the server, not render-frame counters; 30 FPS phones get identical action timing. Startup ends at first active contact. Active windows use a server sweep with one hit per target per move token. Recovery runs from end of active window to neutral; total = startup + active + recovery. Cosmetic hit stop does not extend these server times.

Current Common.m1 at pace=1 uses first contact 120 ms and total 320 ms for hits 1–3; fourth contact 160 ms/total 500 ms. Launcher/downslam contact 150 ms/total 450 ms. These are scheduled hits, not evidence of sustained active windows. Config.Stun.M1=400 ms, decay=0.9, normal/Surge damage caps=35/45, auto break-free=2.4 s, max ragdoll=1.5 s and wake stun immunity=0.5 s. Config.Feel currently uses 40/90/140 ms hit stop. Config.Feel.Audio IDs are all 0, so configured layers currently lack real sound assets. Confirm actual playback in Studio before calling the audio pass complete.

### Proposed first tuning slice

Build a two-hero vertical slice: Shieldwright versus Rubblefist, one training dummy and one live defender. Prove neutral, four-hit chain, block, parry, miss punish, ender and escape before scaling the roster.

| Action | Startup / active / recovery | Total | Presentation hit stop | Rule |
|---|---|---|---|---|
| M1 1 | 7f / 2f / 10f | 19f / 317 ms | 40 ms | Forward jab; one impact silhouette |
| M1 2 | 7f / 2f / 10f | 19f / 317 ms | 40 ms | Opposite-side strike, distinct recoil |
| M1 3 | 8f / 2f / 10f | 20f / 333 ms | 60 ms | Body rotation and heavier sound |
| M1 4 | 10f / 3f / 17f | 30f / 500 ms | 100 ms | Readable ender; knockback/ragdoll |
| Launcher / downslam | 9f / 2f / 16f | 27f / 450 ms | 100 ms | Server selects contextual variant |
| Forward dash strike | 10f travel / 2f contact / 10f recovery | 22f / 367 ms | 60 ms | Sweep and movement-grant review required |
| Guard break | Server resolution event | Existing 1 s stun | 90 ms | Distinct pose/sound; flashing remains opt-in |

The dash row replaces neither existing dash duration nor movement grants automatically; prototype total distance with CRD before porting. Keep baseline damage, stun decay, 0.9 s M1 finisher cooldown and escape rules in this first slice. A new active window must deduplicate overlaps and sweep bounded motion; it cannot multiply damage by frame rate. Recompute true-combo paths including 0.9 stun decay: a late fourth hit may be escapable. Do not silently raise stun to force a four-hit true combo.

### Input buffer and explicit cancel windows

Maintain one queued action, expiry 120 ms after receipt. No queue while picker owns input, dead or stunned; clear on respawn/hero swap. A buffered intent executes only when its server legality check passes. Do not repeatedly transmit held M1 every frame; respect current token bucket.

| Transition | Proposed server gate | Cost / restriction |
|---|---|---|
| M1 1–3 → next M1 | Queue in last 120 ms; execute at normal total duration | No early hit/cooldown reset |
| M1 2 or 3 → signature skill | Confirmed hit only, between active-end+2f and neutral | Once per combo; declared per-move allowlist; no cancel from block/parry/miss |
| M1 1–3 → side/back dash | From neutral minus 4f to neutral | Consume existing dash cooldown; cancel future hit callbacks; no new iframe grant beyond normal dash |
| Forward dash → block | After travel/contact and first 6f recovery | No recovery skip through a miss; never cancel stun |
| M1 4 / launcher / downslam → action | Neutral only | Finisher commitment remains punishable |
| Hitstun/ragdoll → evasive | Existing charged evasive rule | Never free dash-cancel out of stun |

Represent transitions as a shared pure CancelRules table used by prediction and server validation. Server stores move generation, hit-confirm state, elapsed time, consumed cancel and destination cooldown. An accepted cancel invalidates old scheduled callbacks; stale packets cannot execute either action twice. Losing a hit confirmation gives no cancel, even if the client predicted contact. Reject NaN/nonfinite time or aim fields. Do not trust client hit flags or client clocks to open windows.

### Impact, motion and sound

Use anticipation → contact → recoil → recover poses rather than a constant bob/colored burst. Preserve clear limb silhouettes and a short contact pose; add a small torso follow-through at recovery. Animation markers align local sounds/trails, with server move timestamps as fallback if clips fail to load. Author original clips; do not rip competitor animations or assets.

Keep hit stop local and cosmetic on participants' attack/reaction tracks. Never stop root physics, server time, input collection, cooldowns or hitboxes. Restore each owned track's prior speed on completion/cancel; do not freeze locomotion or a newly equipped hero's tracks. Treat repeated barrage contacts as one envelope: at most 120 ms cosmetic freeze in any rolling 500 ms, with no stacking beyond 100 ms on a single contact in this proposed slice. Final barrage hit may use the ender cue; preceding ticks use sound/small sparks. These limits supersede the old 140 ms proposed value only on an explicitly integrated branch.

Initial rotation-only shake caps: light 0.35°, heavy 0.7°, ender 1.2°, 100–180 ms falloff, zero translation and no accumulation across events. Clamp combined angle to 1.2°. Camera Motion scales it; 0 and ReducedMotion remove shake/FOV/orbit/bounce. Keep fixed readable hit cues and audio at those settings. Reduced Effects removes optional particles/debris, not HitAudio. Flashing Lights stays default off; reuse reviewed ImpactFrames gates and rate limits rather than adding a second screen-flash path.

Use distinct snap/body/tail sound roles with a real free or owned license, short distance falloff and the existing voice budget. Source IDs remain placeholders until the owner selects assets; do not invent IDs or claim silent placeholders solve impact. No upload, asset purchase or account change in this draft.

Retain current 55 studs/s horizontal, 18 studs/s lift and 0.75 s M1-end ragdoll for first A/B. Make the visual arc read through pose/trail before increasing force. Server clamps knockback, wall sweep, height and movement allowance; cancel drive on KO/removal. Ragdoll recovery must regain a controllable pose without launching or trapping the fighter. Do not let a cosmetic world crack alter collision.

### Signature presentation per hero

Use existing stable IDs; these are presentation passes, not claims of new mechanics already implemented. Establish one unmistakable anticipation/contact/recovery sequence per hero, then test each with effects disabled.

| Hero / existing move | Signature target |
|---|---|
| Shieldwright / Shield.RicochetBuckler | Clear buckler draw-back, readable outbound arc, sharp catch pose |
| Cinderstreak / Ember.CometDive | Crouched ignition, downward body silhouette, warm impact ring then fast recovery |
| Rubblefist / Stone.GroundPound | Heavy two-arm hold, decisive floor contact, bounded stone chips |
| Prismshade / Prism.GlassCage | Hand-frame anticipation, visible enclosure outline and clear release, no fullscreen glare |
| Jadewind / Tenfold.GaleLance | Spear wind-up, narrow thrust silhouette, directional gust ribbon |
| Talonix / Talonix.DroneDive | Drone target cue, coordinated dive body pose, compact tech contact |
| Ferrovane / Ferrovane.SurfPlate | Plate tilt and weight shift, grounded movement silhouette, metal scrape landing |
| Hexcharge / Hexcharge.Detonate | Gadget gesture, readable charge warning, clean mechanical burst; no occult imagery |
| Skipstep / Hopscotch.BlinkChain | Departure pose and destination cue, crisp sequential arrivals without camera teleport |

Skill timings must be taken from each move's actual hit schedule before animation retiming. Do not blanket-assign new startup/damage to these nine moves. Preserve server routing, collision/path safety and existing charge/teleport validation.

### Phone, fairness and acceptance

Use the reviewed VfxBudget flight caps: phone Low/Medium/High Trails 4/6/8 and lights 0/1/2. Add comic popups through the shared pool, proposed maxima 4/6/8; Low uses plain static text, ReducedMotion no bounce. Count only server-confirmed hits; popup count never changes damage. All action targets >=44 px at their smallest animated scale. Role pills only; no combat advantage from paid skins, rarity pressure, gore, insults or occult motifs. Keep contrast/readability even without color or effects.

Run meaningful acceptance before extending beyond the slice:

1. P0 camera cases above pass first. Capture real follow behavior, not just CameraType assertions.
2. Pure timing/cancel tests at just-before/on/just-after each boundary; miss/block/parry/stun cannot obtain a hit-confirm cancel; stale callback cannot hit after cancel; buffer expiry and generation changes clear queued actions.
3. Runtime tests prove one hit per target per token, same damage at simulated 30/60/120 Hz, caps 35/45, decay, 2.4 s auto escape, wake immunity, evasive availability and no cross-axis movement-grant exploit.
4. Studio: 0/100/200 ms network-latency settings as recorded by the test setup; report the setting's meaning rather than calling it RTT without measuring it. Track input→predicted pose, server acceptance→contact and receipt→visual cue separately. Check pose phase reconciliation and rejected predictions.
5. On a real low-end phone, four fighters spam the slice for 60 s: profile p95 frame time, aim <=33.3 ms (30 FPS); record device and quality. Compare against same baseline scene. 60 FPS target on the reference PC is <=16.7 ms. These are targets, not measured results.
6. Repeat Low, ReducedMotion, Camera Motion 0, Flashing Lights off and Reduced Effects. Toggle mid-hit/Surge and reset/respawn; no stuck tracks, flash, camera, particles or subscriptions.
7. Lead Dev A/B rates control, impact, readability and annoyance for light/ender/miss separately. Keep a change only with a concrete improvement and no loss of control/readability. TSB/JJS remain qualitative inspiration, not a sourced numerical benchmark.

Implementation sequence: CRD camera patch/review → two-hero pose/audio slice → input buffer → limited cancel rules → signature passes → roster rollout and phone evidence. Each step gets its own diff/check evidence; lead merges only under the established human workflow. Proposed tests above have not been run. No code or build created by this spec.
