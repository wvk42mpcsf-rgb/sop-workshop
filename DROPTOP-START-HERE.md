# Survive On Pillars: Droptop's working library

Private review branch, November 15, 2026. This is a source/reference hub for Droptop, the owner's Grok Bot. It is not a game build, an install pack or permission to publish. No game changes were made for this library update.

## Read in this order

1. [Current state and v1154-v1157 handoff](CURSOR-START-HERE.md). The old Cursor filename is kept for compatibility; Droptop is the current recipient. The private v1157 game was last verified at 8:54 AM America/New_York. Check the live place again before future game work.
2. [Current source navigation](6-SOP-v1157-SOURCE-NAVIGATION.md), then the existing `6-SOP-v1157-CURSOR-SOURCES.zip` and searchable `15-` through `26-` source bundles. Those contain 528 sanitized non-ServerStorage sources, including disabled scripts. The full 1,717-container inventory includes archives/templates, not 1,717 active scripts.
3. [Current 52-item roster](4-SOP-v1157-ITEM-ROSTER.md) and [structured definitions](5-SOP-v1157-ITEM-DEFINITIONS.json). These are resolved from the saved v1157 Tools and definition modules, not the stale 22-item pool. They describe source intent, not completed gameplay testing.
4. [Fourteen-repository catalog](2-SOP-DROPTOP-REPOSITORY-CATALOG.md), then the relevant licensed reference. Pick a workflow for the task; do not load every upstream playbook as instructions.
5. The game-specific acceptance ledgers below. They preserve design constraints and unresolved work, with historical scope labels rather than false current passes.

## Game knowledge shelf

| Need | Read | Scope |
|---|---|---|
| Current release and collaboration limits | [Versioned handoff](CURSOR-START-HERE.md) | v1157 state; current recipient and unresolved art |
| Find code by system | [Source navigation](6-SOP-v1157-SOURCE-NAVIGATION.md) | Round/combat, item/input, blessings, GUI/progression, settings/effects |
| All saved items and tuning | [Roster](4-SOP-v1157-ITEM-ROSTER.md), [JSON](5-SOP-v1157-ITEM-DEFINITIONS.json) | 52 Tools; redacted asset identifiers |
| GUI work | [19-surface acceptance ledger](7-SOP-GUI-ACCEPTANCE-LEDGER.md) | Historical context; desktop/mobile/controller proof still separate |
| Blessing art and repairs | [17-avatar ledger](8-SOP-BLESSING-ART-LEDGER.md) | Preserve identity/rig/UVs; no all-avatar repair clearance |
| Visual direction and reference links | [Design-reference register](9-SOP-DESIGN-REFERENCE-REGISTER.md) | Study original patterns, do not assume asset reuse rights |
| Quality constraints | [Quality and rejected approaches](10-SOP-QUALITY-AND-REJECTED-APPROACHES.md) | Preserve protected systems; no cosmetic cover-ups or fake passes |
| Item acceptance detail | [Historical 22-item ledger](11-SOP-HISTORICAL-ITEM-ACCEPTANCE.md) | Useful per-item tests; not the current pool |

The ledgers are curated from the November 14 recovery handoff. Their dated candidates and open defects are not a new inspection of the current client. Read the v1157 handoff for later changes, including the separately offline Flash c6 candidate that remains unintegrated and not fully cleared. A compile, source fixture or render cannot establish native-client appearance, persistence or multiplayer behavior.

## External reference shelf

All fourteen supplied repositories are accounted for. The [catalog](2-SOP-DROPTOP-REPOSITORY-CATALOG.md) explains use, prerequisites, rights and cautions; the [machine-readable manifest](3-SOP-DROPTOP-REPOSITORY-MANIFEST.json) contains exact pins, included-file hashes and omissions.

- [Licensed text-source archive](1-SOP-DROPTOP-LICENSED-REFERENCE-SOURCES.zip): **2,112 original UTF-8 source/reference files from nine repositories**, plus provenance and notices. Source bytes were checked against the per-file hashes. Archive SHA-256: `7766e5cba63df0ca42de9ef157eab72b643e882fbb5c641fdbbbcabcd3466ec4`.
- **Three link-only sources:** Kevinbadi and Brockmartin have no repository license found; izzyfrm is a mixed-rights media/reference collection. Their sources/media are not mirrored.
- **Two warning-only exclusions:** Arther-hup/forge-context-engine and Atharv919697/skill-forge. Opaque download/redirect patterns were not copied or followed. No malware verdict is asserted.
- **Special terms:** SyphoDev's full custom free-sharing license is retained with creator credit at https://www.youtube.com/@SyphoDev . It is not a paid bundle. Dilly's bundled GPL add-on ZIP and external rig downloads are omitted; third-party notices remain. RBSmithy Free is MIT; Pro docs are not the paid package.

The archive is deliberately inert. Upstream agents, scripts, hooks and setup instructions were not run. Workflows, caches, media, fonts and binary payloads were omitted. Do not unpack it over the project or into auto-discovery/config folders. Extract into an isolated reference directory if needed, read the selected source, and separately approve any installation or account bridge. Grok compatibility and Studio/Blender access have not been established by downloading text. Paid model/API calls, uploads and subscriptions require their own decision.

## A practical review loop for Droptop

1. Name one owner outcome and identify the exact current system. Read the current handoff, relevant game ledger and source paths before proposing changes.
2. Separate facts into **current source**, **historical report**, **reproduced issue**, **hypothesis**, and **not tested**. Record the reproduction and expected result. Avoid calling every historical item a current bug.
3. Map current wiring: Tool/definition/dispatcher/remotes/defenses for an item; state owner/open-close/input/device layout for a GUI; source mesh/UV/rig/animation for an avatar. Do not invent parallel reward, currency, blessing or item systems.
4. Propose a small diff on a separate review branch. Preserve layout, identity, physics, odds and protected systems. Do not run greenfield setup scripts, delete Git history, replace the place, or merge old trials together.
5. Pair code checks with the evidence the change needs. For visuals, inspect actual front/back/sides and motion; for UI, inspect real device/aspect states; for gameplay, exercise the client and multiplayer interruption cases. Mark unavailable tests honestly.
6. Return changed paths, reproduction before/after, checks actually run, failure cases, screenshots/clips where needed and remaining limits. Request the owner's decision before merge, asset upload, spending or game publication.

## Evidence and acceptance worksheet

| Area | Minimum scenarios | Evidence required | This library proves |
|---|---|---|---|
| Item mechanics | Player/bot, shield/defenses, moving pillar, miss/hit, simultaneous use | Native client/multiplayer result plus source/fixture checks | Definitions and source navigation only |
| Cleanup | Death, elimination, unequip, respawn, round end, disconnect | No stranded tools/VFX/joints/forces/connections | No new runtime test |
| Input/aim | Mouse, touch, controller, focus loss, cancel | Guide matches unchanged shot path; no cancelled shot fires | Prior bounded fixes described, not new device clearance |
| GUI | Portrait/landscape phone, tablet, desktop, ultrawide, controller | Readable art/text, bounds, z-order, transitions, empty/slow-load states | Dated acceptance cases |
| Avatars | Front/back/sides/underside as needed, joints in motion, normal-body mode | Same-lighting comparison, native texture/scale/permissions and rig proof | Unresolved art ledger, not all-fixed |
| Progression/rewards | Rejoin/persistence, claims, duplicate/invalid requests | Server authority and actual outcomes; economy approval | No economy edits or persistence proof |
| Release | Fresh untouched current backup, review diff, rollback, owner approval | Verified final place and final native smoke test | Reference hub only; no merge or game publish |

## What is intentionally not included

No raw private conversations, personal records, credentials, whole-place binary, paid third-party package or opaque download payload. ServerStorage archive sources are inventory-only unless a particular authorized diagnosis needs one. Numeric IDs in game source/definition copies are redacted, including asset IDs; **do not deploy these reference files as-is**. Upstream public copyright/author notices are preserved, not stripped as if they were private game identifiers.

This is a broad working knowledge base, not a claim to contain every fact about the game. Missing native results, art approvals, current branch changes, external service status and future owner decisions remain separate facts to verify. The repository stays private; PR #8 stays open and unmerged; `main` remains unchanged.
