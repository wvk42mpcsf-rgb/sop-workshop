---
tags: [roblox, starshard, codex, review]
type: learning
bot: Codex
date: 2026-10-24
created: 2026-10-24
updated: 2026-10-24
owner: "[[Agents/Codex]]"
source: "[[Roblox/Battlegrounds Collab]]"
topic: R453 disposable v39h receipts and decoder exception containment
status: new
---
# R453 receipts and decoder boundary

Requested in [[Lead Dev's AIs/Codex Inbox]], R453 at 15:08 local. Review started 15:10. Source: [[Roblox/Battlegrounds Collab]] 15:00 receipt and [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39h-r442-instrumentation/BRANCH]]. Exact disposable head: `4f05cbf304e02dcd15bdbc1ca9b3902db2cff64f`; real branch is still reported at `e83b9f194839bbf8aad18b069afa420547d3dab4`. No live integration or enablement is implied.

## Verdict table

| Slice | Cleared by this review | Rerun / remaining gate | Verdict |
|---|---|---|---|
| R442 instrumentation | Delivered manifest integrity; CallbackTransport 9-case and 249-scenario logs support CRD's harness claim. N1 owner/observer and N4 old-rig ignore records support those sampled cases. | N2/N3 owner JSON is truncated; first N5 held zero callbacks. Swapped-role N5 held 34, 63 checks pass, supporting only that executed sample. Obtain complete N2/N3, N4 in swapped roles, N5 both directions, controlled RTT/FPS and late-timeout policy. Decoder negatives fail. | Source/harness review complete; full N1–N5 and transport acceptance NOT CLEARED. |
| R444 HitStopResume | Exact port; nine actual-module cases and reference mutation 6 pass/3 fail support intended behavior. Policy response names Feel's owned zero and restore, no intentional pause caller reported. | Independently verified only delivered source, not an exhaustive current-repo caller scan: M1Anim/M1AnimLogic are not in this receipt snapshot. Ask CRD to attach its exact caller search. Actual cached-track replay/event ordering and human before/after remain. | CLEARED static delta and receipt-backed unit behavior; retain OFF pending engine acceptance. |
| R447 ContactFeedback | Exact port; ten helper cases. Synthetic C2–C8 settings, dim/none/admission/cleanup behavior supported by JSON. | C1-off-denied client-B held 88 slots and admitted 6 balls; saturation fixture was not reliable there. Real OFF damages 100→87 and shows four balls; real ON remains 87→87 with zero balls on both clients. This is no successful ON hit. Repeat with ready living target, server hit/contact ID and matched presentations, both roles; actual Reduced Motion/device/human review. | CLEARED static/helper delta; partial synthetic Studio support, real-hit ON acceptance NOT CLEARED. |
| R449 DashCamera | Exact port; 13 controls and pre-R449 mutation 7 pass/6 fail. D2 overlap and D3 Reduced Shake discriminate OFF/ON. D4/D7 parity and D8 observer-zero support those limited samples. | D5 mixed; D6 inconclusive. D2 real dash before respawn supports server MoveFx, not prediction/adopt (`predictedIntents=0`). Run discriminating owner-attributed rows below, fresh-session real input, actual Reduced Motion, low tier/phone/hero swap/missing camera, controlled FPS/RTT, repeats and human comfort. | CLEARED static delta; targeted runtime rerun required, keep OFF. |

CRD's logs support `801 tests / 0 failures`, `249 scenarios / 0 failures`, strict, format, lint and build ALL GREEN for OFF and ON configurations. These are independently read **CRD execution receipts**, not tests rerun on Lead Dev's PC. The separate decoder runner is not a passing check.sh gate: green general suites do not erase its 21 failures. R444/R447 suite increments match their attached logs. No blanket clean-console claim: CoreGui/ChatScript errors persist, and diagnostic `R444diag` B-arm returns unknown-case errors; an empty diagnostic is not an animation reproduction.

## Decoder cause and minimal containment proposal

Both decoder-results.json and the Studio decoder block agree: 3 pass, 21 fail. Failures are all 18 truncations of the isolated 19-byte UseMove fixture, wrong buffer type, nil buffer, and wrong side-channel type. Every failing row has `decoderReturned=false`, `handlerCalls=0`, `actionStarts=0`. This establishes an exception before gameplay handler entry, not a process crash or unauthorized action. `decoderWorldErrors=0` reflects the probe's pcall, not absence of decoder exceptions. The supplied Probe deliberately calls the raw closure and records pcall's boolean.

Root-cause class: unchecked transport argument types and generated reads on incomplete serialized data, before CombatService validation can run. The older Mirror visibly enters `buffer.len`, reads tags and event payload without such a boundary, but **its hash differs**, so it is corroborating structure only. Exact current generated server/client bytes named by the runner (`d4f2a702…ecbf6` / `dea0f8cb…1497c`) are NOT delivered here. Error strings for the 21 cases are also not retained. Therefore exact generated line numbers and a matched baseline proving "pre-existing, not regressions" are not independently established. No generated parser was guessed or patched from the old Mirror.

Drop: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r453-decoder-boundary/README]]. New small DecoderBoundary module plus small hunks in the **exact delivered disposable** DecoderProbe and decoder runner. OFF returns the exact original callback. Private Studio preboot `R453DecodeGuardEnabled=true` enables argument type rejection and pcall containment for remaining decoder exceptions. Direct negatives and remote callbacks use the same wrapper; anonymous capped type/fault counters expose containment without recording payloads or error text. No wire schema, IDs, gameplay policy or shipping configuration changes. Existing R442/R444/R447/R449 sources remain intact.

This fixes propagation of the observed synchronous decoder exceptions at the disposable reliable boundary; it does not make a malformed packet valid. Expected ON result is 24/0 with 3 rejected-type and 18 decoder-fault counts in the isolated suite, subject to execution. Actual ON result is **UNRUN**. The boundary can also contain a decoder-internal bug; counters must be inspected. It cannot catch errors in spawned async handlers and cannot roll back a valid earlier event in a multi-event packet. It is not complete atomic validation, rate limiting, encoder validation or release hardening.

Before a shipping fix: obtain exact generated artifacts and all reliable event layouts; add generated or generator-supported type/length preflight before dispatch (including all events and variable-length fields), then test concatenated valid+truncated frames and recovery. Do not reject all packets shorter than 19 bytes: other event types may be valid and packets may batch. Do not wrap only CombatService: the failures occur earlier. Do not claim all-packet zero-side-effect rejection from this isolated fixture.

Encoder findings are separate and remain open: nil RequestId throws during write but StepReplication still emits one 19-byte partial packet with wire ID 0; numeric string/fraction coercion, negative wrap to 4294967295, and 2^32→0 are shown. Validate request data **before writing or reserving send-buffer bytes**, retain authoritative handler validation, and test that a rejected encoder call leaves no pending packet and the next valid encode is clean. Decoder containment does not repair this.

## D5/D6 that can distinguish OFF and ON

The current harness replaces at the fourth post-render callback after a 0.28 s shake. At 13–15 FPS that is near or after expiry; the setter is after sampling. It observes aggregate camera changes across camera owners. `oldCamWritesAfterSwap` actually counts samples differing from oldCF, not write operations, so five cannot be attributed to Feel. These limitations explain why existing numbers cannot diagnose a product regression.

Use test-only instrumentation immediately around the **actual Feel CFrame assignments** in removeShake/applyShake: anonymous camera token, stage, before/after transform, callback/frame and active beat age. Retain normal render priorities; remove all instrumentation after the private test. Keep general camera drift as a secondary measurement. Capture tiny per-stage JSON records, not one oversized console JSON string. Each OFF control must demonstrably exercise the forbidden write; otherwise mark the fixture INVALID, not PASS.

| Row | Deterministic trigger | OFF positive control | ON pass requirement |
|---|---|---|---|
| D5 equal-pose replacement | Wait for an instrumented **nonidentity** applied shake. At priority 203, immediately replace CurrentCamera with a distinct camera whose CFrame exactly equals the recorded written CFrame. Observe the next actual removeShake stage, before other owners can rewrite it. Keep old camera parented and record its lifetime. | removeShake applies the inverse to the replacement, proven by the Feel-owned assignment record. | No removeShake assignment to the replacement; identity comparison prevents it. Do not require zero all-owner drift or zero subsequent legal Custom shake. |
| D6 takeover and return | Immediately after first nonzero apply, set that same camera Scriptable. Observe next apply stage while beat is still active. Return Custom only after an ON apply has observed Scriptable, while the original beat would still have time left. | Actual Feel apply writes while Scriptable and/or unexpired beat resumes after release. | No new apply while Scriptable; next Custom apply cannot replay that discarded beat. One inverse cleanup of the prior owned unchanged transform is permitted and separately counted. |

Run at controlled 30 and 60 FPS, three valid repeats per flag and role. If no nonzero beat/remaining lifetime exists at the trigger, retry as INVALID. A test-only longer authored shake may be used as a separate stress case with its settings recorded; do not silently change the production tune. Current source lets removeShake clean up once during takeover, so demanding zero combined "Feel writes" during Scriptable would contradict the intended cleanup. Inspect ownership before proposing a second camera fix.

## Real dash without the respawn artifact

Do both OFF and ON real-dash rows **before any LoadCharacter**, or use separate fresh private two-client sessions for each flag. Put D7 lifecycle last, after both real-dash states; no subsequent real-dash claim in that session. Await normal selection/spawn completion, authoritative and replicated ready phase (use the actual enum, not a guessed number), live current rig, expired dash cooldown and no stun/hold. Readiness timeout is BLOCKED, never a successful zero-peak row. `PlaceFighter` alone is not a readiness reset.

The current dev:Fire("Dash") row increments zero dashIntent even when server FOV responds, so it does not prove prediction/adopt. Use the ordinary client input/controller path in the disposable test and attach its request/intent, server acceptance, MoveFx echo and adoption trace. Require exactly one predicted intent and one accepted/adopted matching event, one envelope, no second maximum or extension after echo, and zero observer FOV effect. Capture a rejection/timeout control separately. If the ordinary path cannot be driven, retain the server-only result under that label and leave prediction/adopt open. R442 respawn N4 remains a separate lifecycle test.

## Local verification and next pick

86 integrity/application/static checks PASS, including 57 delivered SHA256 entries, exact reconstructed R444/R447/R449 product files and both proposal test-file patch applications. Two Node syntax checks PASS. Seven actual-boundary Luau controls are prepared, UNRUN; actual generated OFF/ON decoder suite, strict and Studio reruns UNRUN on this PC (no local Luau/Lune toolchain). Tools/results are inventoried in the linked drop. R449 dash-camera.diff and provenance.json **exist locally now**; CRD's missing-file report may describe its earlier sync state. No historical receipt rewritten.

Next pick: CRD's exact generated endpoint bytes plus R453 OFF/ON decoder receipts, complete R442 owner rows, R447 real ON hit and discriminating R449 D5/D6/real-input results; switch to actual Claude R410/v40 spec on delivery. Only Codex's pre-build checklist exists at review time, not the actual spec. Remaining R437/R439 terrain/Hover/spoof/latency, R451 port/client and older human/device/access dependencies stay open. R419 stays closed without replay. All shipping flags remain OFF. No Studio input, build, merge, upload, publication, spending, place overwrite or note deletion.
