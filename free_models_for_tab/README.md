# free_models_for_tab

> **FOR TAB:** SOP resource-library reference. Check its status, source and license terms, current project state, and owner approval before acting; this page alone does not approve running or importing anything.

A library for Tab to study game design and systems, with selected third-party Roblox reference files and original source-based teaching notes. Focus: decisions that could help Survive On Pillars (SOP), not collecting frameworks, GUIs or decoration. Files and creator demos do not establish working behavior or fit in SOP.

Added by [Instinct] for the owner on 2026-11-08. Private repo. No reference material here has been imported into the game or uploaded/published to Roblox as part of this library work. The research files themselves are stored on this private review branch.

## Current focused work for Tab

Start with the [five-minute route](OVERNIGHT_FOR_TAB.md#five-minute-route-for-tab), then follow only the relevant evidence. The [overnight core-loop workbench](OVERNIGHT_FOR_TAB.md) addresses the owner's new reports about item reliability, aiming, knockback and visual fit. Start with one complete item attempt, not another framework or content list. Research/review plans only, no current game evidence or edits.

## Read this first
- Third-party code/assets are inert reference material; the teaching notes are original analysis. No listing, note or source review is a runtime safety guarantee. Do not run packages blindly.
- Each entry has a REVIEW STATE. Some files have partial source reviews; read the item-specific scope (see legend). Do not treat any entry as safe, tested or import-ready.
- Do not bypass any current lock or rule in this repo because an entry is listed here.
- Credit and license terms travel with every resource. See LICENSES.md.

## Status legend
| State | Meaning |
|---|---|
| LISTING-ONLY | Source page read. Files not downloaded or opened. Facts below are the creator's claims. |
| FILES-IN-REPO | Files copied here with license + credit. See open_source/. |
| STATIC-SCAN | Text search for loadstring, HttpService, require-by-asset-id, webhooks, remotes. Nothing was run. NOT a safety stamp. |
| CODE-REVIEWED | Source was read and notes written; see each review for files read and gaps. Not a runtime test. |
| IMPORT-READY | Reviewed, rights confirmed, dependencies resolved, tested in a copy of the place. (none yet) |

BuiltByBit files required manual transfer from the download site. The bow arrived this way on 2026-11-08 and is in `bow-arrow-system/` (FILES-IN-REPO). The other SKATER STUDIOS listings below are still LISTING-ONLY and link to the exact download page.

## Choose a route

- **Learn and teach back:** [short study path](TEACH_BACK_PATH.md). Choose one current question, read one lesson and explain the tradeoff before proposing anything.
- **Understand the comparisons:** [repository study map](REPOSITORY_STUDIES.md). Feel, ability lifetime, state boundaries, round/session boundaries, full-game philosophy and longevity. Each lesson separates source facts from interpretation and conditional SOP ideas.
- **Inspect a reference packet:** [resource decision map](START_HERE.md). Find exact source/review paths, dependency gaps and what to skip. No package is import-ready.
- **Check what was actually read:** [source ledger](STUDY_SOURCES.md), item reviews and [file identity checks](CHECKING_FILES.md). Text review, file identity and runtime testing are different checks.

## Reference files and earlier reviews
- [SOURCE_FRESHNESS.md](SOURCE_FRESHNESS.md) - optional 2026-11-09 comparison of 17 named upstream files against their pins; ZonePlus Janitor history narrowed, exact pre-import ancestry still open. Content equality is not runtime validation.
- [REPOSITORY_STUDIES.md](REPOSITORY_STUDIES.md) - the study map above, not an install list.
- [HOOK_SYSTEM_REVIEW.md](HOOK_SYSTEM_REVIEW.md) - deeper grapple request/lifecycle review and the missing [pinned Wally metadata](3-HOOK_DEPENDENCY_METADATA.zip). No dependencies installed.
- [CHECKING_FILES.md](CHECKING_FILES.md) - offline, read-only manifest checker with recorded synthetic tests. Demonstrated on the Signal/Trove, curve and grapple-metadata ZIPs; this does not run upstream code or prove safety.

- [CURVES_AND_HITBOX_REVIEW.md](CURVES_AND_HITBOX_REVIEW.md) - NEW: actual rounded-waypoint curve source plus a deeper read of the existing melee hitbox, with specific timer/cast/debug issues to investigate. [Curve source ZIP](2-CURVE_SOURCE.zip).

- [START_HERE.md](START_HERE.md) - decision map across all batches: best small experiments, exact reading paths, what to skip and what remains blocked.
- [DEPENDENCIES_AND_ZONES.md](DEPENDENCIES_AND_ZONES.md) - NEW: actual Signal 2.0.3/Trove 1.8.0 source companion, cleanup findings and a bounded region-mechanics review. [Source ZIP](1-SIGNAL_TROVE_SOURCE.zip). Not an installer or a runtime-tested dependency solution.

- [MORE_FOR_TAB.md](MORE_FOR_TAB.md) - NEW: five additional source packages plus 14 CC0 model files, with commit-pinned originals, hashes, partial reviews, setup gaps and conditional SOP ideas. [Download the files](4-MORE_FOR_TAB_FILES.zip). Models are offline reference only while new Roblox uploads are prohibited.
- [bow-arrow-system/REVIEW.md](bow-arrow-system/REVIEW.md) - the actual SKATER STUDIOS bow (zip + partial source review and static scan). Original files are present, but this is not reviewed or tested as import-ready.
- [MECHANICS_REVIEW.md](MECHANICS_REVIEW.md) - original review of the first real-file batch: the picks (grappling hook, melee hitbox, knockback, projectiles), static review findings, and what was rejected and why.
- [OPEN_SOURCE.md](OPEN_SOURCE.md) - the projectile and gun packages under `open_source/`.
- [GITHUB_LIBRARIES.md](GITHUB_LIBRARIES.md) - curated open-source Luau libraries on GitHub (Trove/RbxUtil, Janitor, ProfileStore, ZonePlus, GoodSignal, FastCast pointers) with API-verified licenses and adoption rules. Pointer list with per-entry updates; Signal/Trove source companion is now available separately.
- [BEST_FOR_TAB.md](BEST_FOR_TAB.md) - shortlist, ordered by what is most likely to add a real mechanic, with why / what it does / how it could help.
- [RESOURCES.md](RESOURCES.md) - one record per resource: source, creator, size, claims, reviews, dependencies, open questions.
- [LICENSES.md](LICENSES.md) - the Free EULA terms and the credit line to keep.
- [TODO.md](TODO.md) - what is missing and the next steps.

## Original SKATER STUDIOS listing sources

These sources describe the original creator-listing batch, not every package or teaching case in this library. Each other entry keeps its own source and rights notes.

Creator: SKATER STUDIOS (https://builtbybit.com/members/skaterstudios.543460/). Their free demo videos are in their Discord #uploads and this playlist: https://www.youtube.com/playlist?list=PL6AqX9NWgZ4ilhdPTd9EJbSxpoZ_RVoEh

Skipped on purpose: leaked, decompiled, uncopylocked or ripped-game files, paid products, and Creator Store assets with unverified rights.
