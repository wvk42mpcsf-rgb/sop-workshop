# GitHub open-source Luau libraries worth knowing

> **FOR TAB:** SOP resource-library reference. Check its status, source and license terms, current project state, and owner approval before acting; this page alone does not approve running or importing anything.

Added by [Instinct] on 2026-11-08. Curated pointers to established open-source Roblox libraries on GitHub - examples of reusable plumbing, not evidence that every mature game uses these packages. Facts (stars, license, language, last push) were verified against the GitHub API on 2026-11-08; re-check before adopting, these change.

**Original pointer list, with a 2026-11-08 follow-up:** Signal 2.0.3/Trove 1.8.0 source revisions are now copied in the separate [source companion](DEPENDENCIES_AND_ZONES.md). ZonePlus received a partial source review there but was not bundled. Other entries remain listing-only. Nothing is imported into SOP or run. The status legend in README.md applies. Adoption means: read the code, run the static scan (loadstring, HttpService, require-by-asset-id, webhooks, remotes), test in a copy of the place, keep the LICENSE file and credit, owner approves. A static scan catches obvious keyword patterns only - it is not a safety clearance, and nothing here is import-ready. Some later source reviews are partial; their exact coverage and unresolved issues remain in the companion, not in this original pointer table.

| Library | License | Stars | Language | Last push (checked 2026-11-08) |
|---|---|---|---|---|
| [Sleitnick/RbxUtil](https://github.com/Sleitnick/RbxUtil) | MIT | 473 | Luau | 2026-08-11 |
| [howmanysmall/Janitor](https://github.com/howmanysmall/Janitor) | MIT | 152 | Luau | 2026-07-28 |
| [MadStudioRoblox/ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) | Apache-2.0 | 351 | Luau | 2025-07-31 |
| [1ForeverHD/ZonePlus](https://github.com/1ForeverHD/ZonePlus) | MIT | 101 | Lua | 2024-07-04 |
| [stravant/goodsignal](https://github.com/stravant/goodsignal) | MIT | 74 | Lua | 2025-08-28 |
| FastCast ("FastCast: Redux") | unverified | - | - | canonical repo not verified, see notes |

## Notes per library

**Sleitnick/RbxUtil** - a collection of utility modules (docs: https://sleitnick.github.io/RbxUtil/). The most relevant one is **Trove**: you hand it connections, instances and callbacks, and one Destroy() cleans up all of it. This offers a cleanup ownership pattern for references/connections; it does not establish that SOP has a leak, that cleanup is automatic without correct ownership, or that the package fixes every retained reference. The source companion has the actual sampled version/coverage.

**howmanysmall/Janitor** - the older, equally standard take on the same cleanup pattern (docs: https://docs.howmanysmall.com/Janitor/). Read for the cleanup pattern even if you adopt neither. Choice also depends on current interfaces, ownership, dependency cost and behavior, not taste alone.

**MadStudioRoblox/ProfileStore** - session-locked, periodic-save DataStore wrapper (docs: https://madstudioroblox.github.io/ProfileStore/). A reference for session ownership and save behavior, not a guarantee against data loss. **SOP caveat: DataSaveCore and DataManager are locked scripts.** This is here as reading material on how mature data layers handle session locking and autosaves - not as a swap candidate. Nothing touches the data layer without the owner.

**1ForeverHD/ZonePlus** - spatial zones (players/parts inside an area) built on region checking, raycasting and CanTouch (DevForum thread: https://devforum.roblox.com/t/zoneplus-v320-construct-dynamic-zones-and-effectively-determine-players-and-parts-within-their-boundaries/1017701). One approach to region detection, with polling/update and geometry semantics to evaluate rather than an automatic replacement for current queries. Maintenance caveat: last push 2024-07, and the author has said on the DevForum that updates are planned to modernize it - read the code and open issues before relying on it.

**stravant/goodsignal** - a Signal implementation whose repository claims RBXScriptSignal behavioral parity; this pointer entry did not verify every behavior. The lesson is decoupled event code without BindableEvent overhead; the repo is tiny, so it is a fast, instructive read.

**FastCast ("FastCast: Redux")** - the standard projectile-simulation module for combat games: hitscan and projectile trajectories without physics-replication lag. A canonical GitHub repo was not found or verified from here (the repos that surface in search are tiny forks); the verified distribution points are the DevForum release thread (https://devforum.roblox.com/t/making-a-combat-game-with-ranged-weapons-fastcast-may-be-the-module-for-you/133474), the API docs wiki (https://github.com/EtiTheSpirit/FastCastAPIDocs) and the Creator Store asset (https://create.roblox.com/store/asset/4453855787/FastCast-Redux). License terms are unverified from here - confirm on the release thread before any use, and no new asset uploads without the owner regardless. Relevant because SOP's item system is projectile-heavy (the bow system in this repo already ships its own projectile code - read that first).

## Why these library pointers are relevant, conditionally

They map onto the weak points the performance doc (../knowledge_for_tab/08-PERFORMANCE-AND-DEVICES.md) flags for a round game like SOP: connection/memory hygiene (Trove, Janitor), data safety (ProfileStore, reading only), coordinated spatial-zone checks (ZonePlus, which still uses heartbeat polling), event plumbing (GoodSignal) and projectile cost (FastCast). None of them are gameplay content; they address plumbing problems that Roblox's own docs and long-running community projects keep running into.
