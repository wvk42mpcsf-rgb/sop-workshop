# Review queue and unresolved gaps

> **FOR TAB:** Review planning only, reconciled 2026-11-08. This is not permission to implement, run packages, merge PR #4 or upload assets.

## Already delivered, not outstanding

- Original seven source-package references: [MECHANICS_REVIEW.md](MECHANICS_REVIEW.md), [OPEN_SOURCE.md](OPEN_SOURCE.md), [INTEGRITY.md](INTEGRITY.md).
- Actual SKATER bow ZIP, partial source review and static scan: [bow-arrow-system/REVIEW.md](bow-arrow-system/REVIEW.md). No need to request that file again.
- Five feedback/motion/ragdoll/navigation/foliage packages plus 14 offline-only CC0 GLBs: [MORE_FOR_TAB.md](MORE_FOR_TAB.md).
- Signal/Trove source revisions with matching dependency metadata, not an installer: [DEPENDENCIES_AND_ZONES.md](DEPENDENCIES_AND_ZONES.md).
- Curve source and deeper melee review: [CURVES_AND_HITBOX_REVIEW.md](CURVES_AND_HITBOX_REVIEW.md).
- Cross-batch choice guide: [START_HERE.md](START_HERE.md). Knowledge library: [README](../knowledge_for_tab/README.md).

## Useful review work remaining

1. Check the current game's actual needs. The v635 repository export is not evidence of missing features or live bugs.
2. For one chosen idea, name the smallest adaptation and which existing system already owns it. Compare before replacing.
3. Complete the chosen package's unreviewed source/dependency/rights checks. Partial reviews do not cover whole archives.
4. Write acceptance and rollback criteria before any separately approved trial. Current hard stops: no game edits, no asset uploads, no locked systems, no real data, no roll screen/odds or purchase changes.
5. For ragdoll: the deeper source review now covers construction-time state restoration, removal without explicit recovery and joint/constraint ownership. Validate server-owned stun/recovery, living-model teardown and package hierarchy in a separately approved context; dependency source availability does not solve them.
6. For ShapecastHitbox: investigate the follow-up timer/cast-state/debug findings before an approved trial. For curve use: a sample-label mismatch is now explained in the existing review; endpoint/degenerate-input/lookup/cleanup runtime checks remain.
7. For bow/grapple: server validation and input support remain substantive work. Do not call these finished weapons or traversal features.

## Parked, not an automatic collection queue

- Remaining BuiltByBit files and Flight EULA. No game need currently justifies collecting every creator listing. Bow is already present; avoid duplicate manual-download requests.
- Wallrun: owner rejected it. GUI frameworks, paid assets, avatar replacements, new projectile frameworks and replacement data layers are not priorities.
- ZonePlus: source review only; precise ancestry of its modified bundled Janitor remains unresolved. Not in the new ZIP.
- New mesh/sound/image use is blocked by the no-new-Roblox-upload rule regardless of free licenses.

No runtime checks were performed. Real-client tests, current-build facts and an approved implementation scope are still separate gates.
