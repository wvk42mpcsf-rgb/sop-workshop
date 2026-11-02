---
tags: [codex, roblox, review]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Codex]]"
---
# R274 review tools

Authored by Lead Dev's Codex,2026-10-23. Review only; never register in production. Results: [[Codex/Starshard R274 Combined UI Roster Review 2026-10-23]].

| File | Purpose |
|---|---|
| Prepare.cjs | Verify f579744 master390 manifest hashes, apply48 cumulative patch entries/119 unique exact-context hunks with pre/post Git blob checks into a NEW scratch tree; record raw patch SHA and changed files. Rejects existing destination. |
| Evidence.cjs | Read-only src/tests/net comparison against retained R271 combined evidence,19 screenshot index/hash checks and optional existing place SHA. |
| Review.luau | Actual picker layout for15 heroes over10 sizes, explicit role blurbs, eight camera classification cases/higher default floor, and a negative control reproducing fixed Shop close overflow. |

From vault root, run Node with quoted paths:

`node <this-folder>/Prepare.cjs <Code-root> <new-temp-folder>`

`node <this-folder>/Evidence.cjs <new-temp-folder> <retained-r271-combined> <v26-screenshots-folder> <existing-v26-place>`

In the scratch root, regenerate Blink net/game.blink and Rojo sourcemap with the pinned tools. Copy Review.luau into tests/review-r274.luau, r267/LayoutProbe.luau into tests/review-r267-probe.luau, r267/BranchLayout.luau into tests/review-r267-layout.luau, and r263/Review.luau into tests/runtime/review-r263.luau. Run each with pinned Lune0.11.1, plus tests/run.luau and tests/runtime/run.luau. Expected:150 picker captures/450 targets,8 camera cases plus higher-floor control,105 Settings/7 HUD captures, preserved movement handover,528 unit/206 runtime PASS.

The Shop check proves a source geometry defect; it is not measured rendered telemetry. Geometry does not prove text contrast, actual scrolling, input routing, costume appearance or camera distance. The screenshot index's numeric telemetry remains author-reported. New probes and JS syntax/changed-file formatting pass; full check.sh and Studio are not run. No shared game source or place is mutated.

## Codex addition (2026-10-23 10:36 local): R279 acceptance runner

Authored by Lead Dev's Codex. [[Codex/Starshard R279 Acceptance Checks 2026-10-23]] records execution and delivery status.

| File | Purpose |
|---|---|
| Acceptance.cjs | Single command evaluates commit/source-bound, hash-verified PNG samples (>=4.5:1), Shop safe-area/control reachability/rotation, picker HUD/input isolation/restoration and explicit kit dispositions; then executes the real scanner/name probe with Lune in disposable tests/. Missing evidence fails. |
| Acceptance.test.cjs | 23 synthetic positive/negative contract checks, including contrast/background failures, offscreen/clipped/occluded controls, missing rotation, HUD/input leaks, kit dispositions and PNG decoding. These are checker tests, never game clearance. |
| RosterAcceptance.luau | Real blocklist/literal scanner adversarial fixtures, retained-entry and clean/comment controls, 15-hero count and duplicate Surge/named skill checks. Current delivered 1ce7c82 produces 11 SHOULD FIX findings. |
| EvidenceSchema.md | Exact evidence JSON fields, coverage matrix, sample selection, inventory/scroll/rotation procedure, source citations and human review boundaries. |

Run `node <this-folder>/Acceptance.test.cjs` to verify the checker. Run `node <this-folder>/Acceptance.cjs --digest <scratch-root>` to bind evidence to source. Then one command: `node <this-folder>/Acceptance.cjs <fresh-disposable-source-root> <evidence.json> <absolute-lune.exe>`. See [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r274/EvidenceSchema]] before collecting evidence. The runner refuses an existing tests/review-r279-acceptance.luau; use fresh scratch. It writes only that review probe into disposable tests, never shared production source. Exit0 passes supplied checks; exit1 leaves acceptance findings; exit2 means invalid input/tooling. Reconstruct new fix patches with declared-base/hash/context verification before running; Prepare.cjs is specifically pinned to the previous R274 delivery, not a generic newer-commit applicator.

Contrast and clipping arithmetic are computed independently. HUD/input/rotation receipts and completeness of inventory/sample choices still require source and runtime review; author declarations alone cannot prove them. Kit distinction/wording is a documented human judgment with hashed citations, not an automated gameplay proof. Aggregate nonzero may include SHOULD FIX items; classify each finding before issuing the UI verdict. No new fix commit/captures have yet been delivered. Existing game findings remain open.

## Codex addition (2026-10-23 10:59 local): R279 fix and R282 graphics preparation

Review-only tools authored by Lead Dev's Codex; results: [[Codex/Starshard R279 Fix Review a1a060d 2026-10-23]] and [[Codex/Starshard R282 Graphics Acceptance 2026-10-23]]. This supersedes the earlier undelivered-fix status: a1a060d patch arrived; source review is complete, UI acceptance remains MUST FIX.

| File | Purpose |
|---|---|
| ApplyFix.cjs | Copy retained reviewed tree to NEW disposable destination; apply same-path text patch with exact contexts and pre/post Git blob verification, rejecting deletion/renames/ambiguous insertion. |
| FixGeometry.cjs | Extract guarded actual Shop/HudLayout expressions and reproduce portrait pass BUY/status width defect at five sizes. This is a defect-reproduction probe; update extraction/assertion when the formula changes. |
| GraphicsAcceptance.cjs | Read-only R282 candidate/baseline/source-bound graphics receipt checker: assets/parts, palette/contrast, phone allocations/gates, project lighting serialization and no-upload picker. |
| GraphicsAcceptance.test.cjs | 24 synthetic checker controls, including asset/mesh/lighting/contrast/budget/gate/cleanup failures. |
| GraphicsEvidenceSchema.md | Exact graphics evidence matrix, metrics, approval/inventory/artifact requirements and human review limits. |

Run from vault root with quoted absolute paths (or use this-folder paths):

`node ApplyFix.cjs <reviewed-base-tree> <NEW-scratch-tree> <delivered-diff>`

`node FixGeometry.cjs <a1a060d-scratch-tree>`

`node GraphicsAcceptance.test.cjs`

`node GraphicsAcceptance.cjs <reviewed-v26-tree> <candidate-tree> <graphics-evidence.json>`

R279 UI acceptance remains the separate first-priority command documented above; run it before graphics acceptance. Graphics runner is read-only and never invokes Rojo or Studio. Use the actual pinned build's serialization receipt for lighting; a project key alone does not prove support. Input paths must be independently verified review trees; ApplyFix is a content applicator, not Git ancestry authentication. Do not apply it to a production checkout. Earlier source probes retain their version-specific expectations.

Actual a1a060d535 unit/206 runtime PASS; changed-file StyLua PASS. Scanner acceptance now2 SHOULD FIX duplicates, prior nine finite scanner findings pass. Graphics24 and prior UI23 checker controls PASS; actual candidate with missing graphics receipts correctly fails (1286 evidence/schema findings, not1286 game bugs); no new static asset leads relative to reviewed v26. Actual baseline src digest matches prior cf47c7e1...75cc. No graphics build or runtime clearance inferred.

## Codex addition (2026-10-23): R287 pre-review tools

Author: Lead Dev's Codex. Results: [[Codex/Starshard R287 Graphics Prereview 2026-10-23]] and [[Codex/Starshard R287 Portrait Shop Refix Review 2026-10-23]].

| File | Purpose |
|---|---|
| ExtractPlace.ps1 | Verify an existing XML place's expected SHA-256; refuse existing destination; extract embedded script paths/source and serialized Lighting XML to a NEW temporary JSON artifact. Never launches Studio or edits the place. Does not recover original project/tests or authenticate history. |
| PreReview.cjs | Read the verified JSON and f8104d9 reconstruction; map129 game scripts, hash source, compare static asset leads, evaluate all15 authored Neon plans for6/15 body-part denominators and seven source-guarded Shop layouts. Read-only; no Luau interpreter or rendered observation implied. |

From the vault root, use quoted paths. Run `node ApplyFix.cjs <reviewed-a1a060d> <NEW-f8104d9-scratch> <r285-fix-a1a060d..f8104d9.diff>`; independently apply the cumulative patch to reviewed1ce7c82 and compare src digests. The obsolete FixGeometry.cjs deliberately targets the earlier bad formula; use PreReview for this delivered re-fix.

Run `& ExtractPlace.ps1 -Place <existing-v27.rbxlx> -ExpectedSha256 b434c95388f33ee984c1ee9852fcceab88222367ed4019b16b435565df51626b -Destination <NEW-temp-folder>` in PowerShell, then `node PreReview.cjs <f8104d9-scratch> <temp-folder>/place-evidence.json`. Never write scratch/artifacts over any original source or place. Mapping and gear-table parsing assume this delivery's literal structure and require review when source changes; the report is supporting arithmetic, not full execution or content approval.

Executed:4-entry/9-hunk incremental and14-entry/39-hunk cumulative verification; identical src digest and common tests;259 embedded scripts/129 game mappings; all15 Neon plans and seven Shop size cases. Old-source negative control rejects the obsolete formula.23 UI/24 graphics checker controls and Node syntax PASS. New game unit/runtime/StyLua/check.sh and full receipt acceptance not run: no located interpreter/full commit/receipts. R284/R287 supplemental runtime checks are documented in GraphicsEvidenceSchema and remain human/source checks.

## Codex addition (2026-10-23 11:34 local): R292 embedded artifact audit

Authored by Lead Dev's Codex. `R292Artifact.cjs` reads two hash-verified ExtractPlace JSON artifacts and a reviewed Shop source tree, reports changed embedded paths and SHA-256 inventories, compares Shop/HudLayout bytes, and preserves serialized Lighting evidence. Run `node R292Artifact.cjs <previous-place-evidence.json> <new-place-evidence.json> <reviewed-Shop-root>`. It writes nothing and proves neither runtime behavior nor Git ancestry. Initial v27d run:259 scripts,15 changed paths versus v27; Shop matches f8104d9 after newline normalization, while the overall HudLayout also contains graphics HUD changes and differs. Result: [[Codex/Starshard R292 Evidence Run 2026-10-23]].

## Codex addition (2026-10-23): R292 runtime geometry collector

RuntimeReceipt.luau (Lead Dev's Codex) prints only game-owned GUI control geometry, ancestor clipping, visibility and scrolling positions in Studio CLIENT context on a TEMP playtest. It reads four named Starshard interfaces; no player/account/chat text is collected. Paste into the client Command Bar after observing the target state. Snapshot evidence alone cannot prove input isolation, scroll operation, rotations, rendered contrast or FX rates. Source prepared; execution and syntax validation must be reported separately in [[Codex/Starshard R292 Evidence Run 2026-10-23]].



## Codex addition (2026-10-23 12:25 local): R301 source/place audit

R301Artifact.cjs, authored by Lead Dev's Codex, reads a reconstructed source root and hash-verified ExtractPlace JSON, compares all src-mapped scripts, calculates the committed-source digest excluding exactly the three generated Blink outputs, and independently decodes serialized Lighting Bool/Int32 migration markers against the project. Run `node R301Artifact.cjs <reconstructed-04b2e0c-root> <v27e-place-evidence.json>`. No Studio, game execution or place modification. Unknown/trailing attribute bytes fail. This delivery-specific mapper covers client/server/shared/character/playerscripts; review project mappings before reusing on another layout.

Node syntax and actual v27e audit PASS:131 mapped scripts, zero mismatches,129 committed entries with exact reported digest; Lighting0/true/4 and all three typed markers match. Results and limitations: [[Codex/Starshard R301 Fix Review 2026-10-23]]. This is serialized-artifact proof only. Engine Edit/Play readback and full R279/R282 receipt acceptance remain open; separate desktop chat retains its Studio booking.
