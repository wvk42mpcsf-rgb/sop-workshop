# Start here: choose a useful SOP reference

> **FOR TAB:** Cross-batch decision map, 2026-11-08. Read-only resources and conditional ideas. No third-party package or current SOP behavior is runtime-tested, import-ready or approved for implementation by this map. Original local helper/math checks have narrower scopes documented separately. Review this branch, not main; PR #4 is unmerged.

## First pass

The library is now large enough that adding everything would make the game harder to maintain. Pick a **current, observed need**, then read the one matching path. Do not assume an old snapshot proves something is missing. The game export here is v635 from November 2; current game work may be newer.

**Current owner-report route:** start with the [overnight core-loop workbench](OVERNIGHT_FOR_TAB.md) for unreliable/dull items, world-space aiming, knockback and visual fit. First explain one complete existing item attempt; use the [truth sheet](ONE_ITEM_TRUTH_SHEET.md). Camera shake, springs and cleanup helpers below are conditional references, not the default answer to the complaint. Preserve the confirmed in-world BedWars/BrawlStars preview direction; do not replace it with center-screen crosshair shapes.

## Learn why, before adding more

For a learning question rather than a reference-package need, start with the [short teach-back path](TEACH_BACK_PATH.md). The [repository study map](REPOSITORY_STUDIES.md) covers feel, ability lifetime, state boundaries, rounds/reset, full-game philosophy and longevity. It includes exact source paths, evidence limits and paper exercises, not framework adoption or a claim about what SOP lacks.

## Paths by actual need

### Item impacts need clearer feedback

Read [MORE_FOR_TAB.md](MORE_FOR_TAB.md), sections 1-2, for RbxCameraShaker and spr. Source files are inside [MORE_FOR_TAB_FILES.zip](4-MORE_FOR_TAB_FILES.zip). Keep camera changes cosmetic and use a single camera owner. Cap stacked effects and respect reduced motion. Do not change damage, charges, hitboxes, aiming style or cinematic ownership to add polish.

Return: a current-build before/after target, one short effect, and checks for rapid hits, respawn, cutscene takeover and low-end phone readability.

### Temporary item effects survive their intended lifetime

Read [DEPENDENCIES_AND_ZONES.md](DEPENDENCIES_AND_ZONES.md), Trove/Signal. Actual source companion: [SIGNAL_TROVE_SOURCE.zip](1-SIGNAL_TROVE_SOURCE.zip). Use the ownership pattern even if Tab's existing cleanup helper is already better suited. Do not add a new framework merely to replace equivalent code.

Return: an observed lifetime problem, its owner, when cleanup happens, and repeated-cycle evidence. This library does not establish that SOP leaks.

### An existing approved knockdown needs better reference material

Read [MORE_FOR_TAB.md](MORE_FOR_TAB.md), ragdoll section, then the dependency companion above. The R6 blueprint and RunContext details are useful reading. The deeper entry separates construction-time state, recovery and removal while alive. Client-requested recovery remains a concern for enforced combat disable. Source files are not a complete installed hierarchy.

Return: server-owned eligibility, duration and recovery, plus tests for water/death/reset/morph/moving platforms. Do not change approved avatar looks or locked systems.

### A melee tool needs a hit-detection comparison

Read [CURVES_AND_HITBOX_REVIEW.md](CURVES_AND_HITBOX_REVIEW.md), ShapecastHitbox follow-up, then the original [MECHANICS_REVIEW.md](MECHANICS_REVIEW.md). The deeper source read found timer, blockcast-state and debug-bookkeeping concerns; do not adopt it from the old shortlist alone. Preserve the local module tree. It supplies no networking policy. All solvers were read statically; runtime behavior is still untested. Read the newer [knockback contract](KNOCKBACK_CONTRACT.md) before using Knockback-Module: it sums AssemblyMass per BasePart, which can count one assembly repeatedly, and sets server ownership without recovery in that file. It is not an adoption-ready impulse or eligibility/cooldown system.

Return: current hitbox behavior, smallest candidate replacement, server checks and repeat-hit policy. Do not assume moving-pillar compatibility.

### Traversal or bow behavior has a verified gap

Read the deeper [HOOK_SYSTEM_REVIEW.md](HOOK_SYSTEM_REVIEW.md) and original [MECHANICS_REVIEW.md](MECHANICS_REVIEW.md) or the actual [bow review](bow-arrow-system/REVIEW.md). Both require substantial work. Grapple target/origin validation, package dependencies and the bow's server/input gaps are not solved by downloading files. Avoid combining multiple projectile frameworks.

Return: a demonstrated current problem and why the existing implementation cannot solve it more cheaply. Wallrun remains rejected.

### A region-based item effect is already approved

Read the bounded ZonePlus review in [DEPENDENCIES_AND_ZONES.md](DEPENDENCIES_AND_ZONES.md). It is a pointer, not a shipped source package. Its collision groups, rotation updates, relocation behavior and embedded-source ancestry need checking. Compare with a native spatial query before adding a library.

Return: exact overlap semantics, server ownership, boundary/reset tests and evidence that a library is needed. No new reward, damage or invulnerability rule is approved by this route.

### A cosmetic path needs rounded corners

Read [CURVES_AND_HITBOX_REVIEW.md](CURVES_AND_HITBOX_REVIEW.md), BezierPath. Actual source is in [CURVE_SOURCE.zip](2-CURVE_SOURCE.zip). It rounds waypoint paths, not ballistic flight or navigation. The review now traces a distance-table sample-label mismatch with an original arithmetic example; position-only use is not automatically safe. Endpoint orientation, degenerate paths, lookup cost and debug cleanup still need checking. Keep real collision and authority in the current mechanic. This is a math reference, not a ready-made new item.

### Bots or ambient lobby motion are a real priority

Read SimplePath/WindShake in [MORE_FOR_TAB.md](MORE_FOR_TAB.md). SimplePath is not a disconnected/moving-pillar solver; its cleanup issue needs review. WindShake is optional cosmetic foliage motion, not player wind or pillar movement. Neither should displace core item work.

### You need shape references

The 14 Kenney GLBs and [neutral geometry preview](3-KENNEY_MODEL_PREVIEW.png) are in the MORE batch. These are offline-only while new uploads are prohibited. They are not finished SOP item art, original-material previews or permission to alter approved rigs.

## Design and playtesting without another dependency

Use the [knowledge library](../knowledge_for_tab/README.md) for design/retention/UI/monetization/fun plus performance and analytics. Turn a technique into a conditional SOP test, not a claim about current missing features. Keep existing owner rejects, blessing terminology and art direction. Monetization/data/odds suggestions remain reading-only where systems are locked.

## What not to spend time on now

- Installing all packages, collecting every free listing, stacking competing projectile or cleanup frameworks.
- Replacing the character controller, data layer, round system or pillar-collapse system to try a free model.
- New Roblox uploads, GUI frameworks, rejected wallrun, paid assets or avatar replacements.
- Treating source scans, matching version metadata, archive hashes or a creator demo as a runtime safety stamp.

## Check file identity without running packages

Use [CHECKING_FILES.md](CHECKING_FILES.md) for the local manifest-reader format, its recorded synthetic checks and explicit limits. It has been checked on the Signal/Trove, curve and grapple-metadata packets only. Hash agreement never makes a package safe or import-ready.

## Review return format

For the one or two ideas worth pursuing, return:
1. Current build and evidence of a real need, including what already exists.
2. Smallest adaptation, source files read, unresolved code/rights/dependency questions and systems touched.
3. Tests and rollback, with no locked-system conflict and no real player data.
4. A clear recommendation: skip, keep as reference, or propose a separate approved trial. Nothing here is currently import-ready.
