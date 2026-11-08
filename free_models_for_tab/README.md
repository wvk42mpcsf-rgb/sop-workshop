# free_models_for_tab

> **FOR TAB:** SOP resource-library reference. Check its status, source and license terms, current project state, and owner approval before acting; this page alone does not approve running or importing anything.

A curated library of FREE, functional Roblox systems for Tab (and anyone working in this repo) to read, learn from and adapt. Focus: real gameplay mechanics for Survive On Pillars (SOP), not GUIs or decoration.

Added by [Instinct] for the owner on 2026-11-08. Private repo. Nothing here has been imported into the game or published.

## Read this first
- Everything here is third-party work. Treat it as untrusted, inert reference material. Do not run it blindly. Read the code first.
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

## Index
- [REPOSITORY_STUDIES.md](REPOSITORY_STUDIES.md) - learn from Celeste, GDQuest and WCS: source traces, architecture tradeoffs, player-feel reasoning and paper exercises for current SOP. Not another install list.
- [HOOK_SYSTEM_REVIEW.md](HOOK_SYSTEM_REVIEW.md) - deeper grapple request/lifecycle review and the missing [pinned Wally metadata](3-HOOK_DEPENDENCY_METADATA.zip). No dependencies installed.
- [CHECKING_FILES.md](CHECKING_FILES.md) - offline, read-only manifest checker with 28 synthetic tests. Demonstrated on the Signal/Trove, curve and grapple-metadata ZIPs; this does not run upstream code or prove safety.

- [CURVES_AND_HITBOX_REVIEW.md](CURVES_AND_HITBOX_REVIEW.md) - NEW: actual rounded-waypoint curve source plus a deeper read of the existing melee hitbox, with specific timer/cast/debug issues to investigate. [Curve source ZIP](2-CURVE_SOURCE.zip).

- [START_HERE.md](START_HERE.md) - decision map across all batches: best small experiments, exact reading paths, what to skip and what remains blocked.
- [DEPENDENCIES_AND_ZONES.md](DEPENDENCIES_AND_ZONES.md) - NEW: actual Signal 2.0.3/Trove 1.8.0 source companion, cleanup findings and a bounded region-mechanics review. [Source ZIP](1-SIGNAL_TROVE_SOURCE.zip). Not an installer or a runtime-tested dependency solution.

- [MORE_FOR_TAB.md](MORE_FOR_TAB.md) - NEW: five additional source packages plus 14 CC0 model files, with commit-pinned originals, hashes, partial reviews, setup gaps and conditional SOP ideas. [Download the files](4-MORE_FOR_TAB_FILES.zip). Models are offline reference only while new Roblox uploads are prohibited.
- [bow-arrow-system/REVIEW.md](bow-arrow-system/REVIEW.md) - the actual SKATER STUDIOS bow (zip + partial source review and static scan). Original files are present, but this is not reviewed or tested as import-ready.
- [MECHANICS_REVIEW.md](MECHANICS_REVIEW.md) - START HERE for real files: the picks (grappling hook, melee hitbox, knockback, projectiles), static review findings, and what was rejected and why.
- [OPEN_SOURCE.md](OPEN_SOURCE.md) - the projectile and gun packages under `open_source/`.
- [GITHUB_LIBRARIES.md](GITHUB_LIBRARIES.md) - curated open-source Luau libraries on GitHub (Trove/RbxUtil, Janitor, ProfileStore, ZonePlus, GoodSignal, FastCast pointers) with API-verified licenses and adoption rules. Pointer list with per-entry updates; Signal/Trove source companion is now available separately.
- [BEST_FOR_TAB.md](BEST_FOR_TAB.md) - shortlist, ordered by what is most likely to add a real mechanic, with why / what it does / how it could help.
- [RESOURCES.md](RESOURCES.md) - one record per resource: source, creator, size, claims, reviews, dependencies, open questions.
- [LICENSES.md](LICENSES.md) - the Free EULA terms and the credit line to keep.
- [TODO.md](TODO.md) - what is missing and the next steps.

## Source
Creator: SKATER STUDIOS (https://builtbybit.com/members/skaterstudios.543460/). Their free demo videos are in their Discord #uploads and this playlist: https://www.youtube.com/playlist?list=PL6AqX9NWgZ4ilhdPTd9EJbSxpoZ_RVoEh

Skipped on purpose: leaked, decompiled, uncopylocked or ripped-game files, paid products, and Creator Store assets with unverified rights.
