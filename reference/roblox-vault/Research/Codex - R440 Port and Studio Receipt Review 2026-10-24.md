---
tags: [roblox, starshard, review, networking, animation]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: source-review-complete-runtime-gates-open
---
# R440 R434 port receipt review

Assignment: [[Lead Dev's AIs/Codex Inbox]] R440, before R439. Sources: [[Roblox/Battlegrounds Collab]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39d-m1v3-neon/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39d-m1v3-neon/studio-r434-v39f]] and [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r434-loader-ownership/README]].

## Source verdict, 13:32 local

R434 port CLEARED for static delta review at declared head `3fdc8a2f43e3d6b40a07c9bf96fe77b31ce82c4c`, base dae264d. The cumulative delivered diff remains d225c06..3fdc8a2. All 24 delivered text postimages match their diff Git blob identities and hunk contents. Loader equals the frozen R434 proposal with exactly the declared typed `Animator?`/selected-local/`rawequal` strict correction, ignoring comments, whitespace and optional table trailing commas. Four tests/harness files retain the proposal's code tokens and assertions under the same formatting normalization. **93 integrity/static checks PASS.** No new source finding in this port.

The typed comparison preserves actual Animator identity and its ancestry; track Parent is no longer used as ownership. Play captures ownership, completion and stop clear it, and healthy versus replaced-Animator controls are retained. OwnerAck remains OFF. The first comparison exposed StyLua's inserted table trailing commas; the audit explicitly accounts for that legal formatting difference instead of ignoring arbitrary punctuation. This token check is narrow source comparison, not a Luau parser/typecheck.

Tool and immutable result inventory: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r440/README]]. The full commit object, build bytes and generated endpoint bytes are unavailable locally. CRD's endpoint/schema hashes, 753 unit / 239 runtime and flag-on 239/239 are **reported results**, not independently executed or byte-verified here. Local schema matches the delivered diff. Old BRANCH paragraphs about dae264d's 68 failures are historical; the appended R434 section supersedes that harness result.

## Studio evidence verdict

L1 and L2 are supported by CRD's saved OFF/ON frame transcripts: healthy nil-Parent track advances to natural completion; swapping Animator stops the old track by next Stepped and later moves use the new owner. This resolves the original ownership concern at the reported tested build. No local Studio execution is claimed.

**All five N1–N5 still need running**, with two real clients, actual endpoints and the temporary callback adapter from [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r434-loader-ownership/StudioAcceptance]]:

| Case | Remaining requirement |
|---|---|
| N1 | Drop owner unreliable MoveFx; reliable result settles once; duplicate/delayed cosmetic echo does not replay; observer sees one action. |
| N2 | Held old acceptance/refusal around newer input, including matching accepted A plus unpredicted B; exact identity and once-only presentation. |
| N3 | Acceptance past actual timeout, with and without newer pending input; baseline reconciliation plus explicit late visual policy decision. Existing baseline-only behavior is still an enablement gate. |
| N4 | Actual respawn/hero swap with held old-rig results; new rig unaffected. The attempted Health=0 did not kill the fighter and supplies no respawn evidence. |
| N5 | Duplicate/unknown/evicted replies beyond 32 tickets; bounded ledger, no replay or rollback. |

L3 still needs actual server-authoritative KO, stun, ragdoll and removal. L4 still needs first-ever cold use and unavailable clip; cold replacement timing does not close those controls. N6's mash result does not prove stunned/invalid-aim/wrong-rig refusals or reply limiter behavior. N7 needs per-path counters, BreakFree and dummy/server-originated actions. Actual Blink malformed decoder behavior is unproven; fake World bypasses it. N8 reproduced Downslam→Finisher in all four runs without Hover; with-Hover remains unrun. Zero gameplay warnings/errors in these Play Solo transcripts does not substitute for missing cases.

Keep OwnerAck OFF. Static port clearance and the reported flag-on simulated suite close the implementation/harness-delivery dependency only, not client acceptance, late-timeout feel policy or airborne reconciliation.

## R437 port notes and next work

[[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r437-motion-handover/README]] remains a master-5c8a078 proposal. Current cumulative v39f diff does not change Motion, but absence of a diff entry is not independently verified whole-tree equality. CRD should hash its actual Motion against the drop's provenance, port only the activeStop cleanup/lifecycle hunks and add MotionHandover to current Feel with Enabled=false. Preserve InputBuffer, M1Anim/review/preload, OwnerAck, NeonImpact and current protocol. Copy seven Motion cases; run strict/default and flag-on suites plus the private physics matrix. Animator strict correction is separate; do not reintroduce the R434 untyped comparison. No network change is needed by R437 alone.

Next: R439 authoritative airborne geometry proposal with controls against master 5c8a078. Actual Claude R410/v40 spec still absent; [[Roblox/Research/Codex - v40 Pre-Build Review Checklist 2026-10-24]] remains queued. No Studio input, build, merge, upload, publishing, spending or place overwrite.
