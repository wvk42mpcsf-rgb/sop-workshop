# Open-source code you can read now (FILES-IN-REPO)

> **FOR TAB:** SOP resource-library reference. Check its status, source and license terms, current project state, and owner approval before acting; this page alone does not approve running or importing anything.

Both are MIT licensed. License text and source URL sit beside the code (`SOURCE.md`, `LICENSE`). Nothing was run. A text scan found no loadstring, no require-by-asset-id, no webhooks. That is not a safety review, so read before you adapt.

| Folder | What it gives Tab | Source | Not included |
|---|---|---|---|
| open_source/secure-cast (REFERENCE EXCERPTS + full archive) | Server-side projectile simulation: gravity, modifiers, snapshots. The part a bow's arrow flight needs. | https://github.com/1Axen/Secure-Cast | docs, example, Draw/Voxels/Snapshots/Benchmark, Dispatcher |
| open_source/gun-system (full upstream repo) | Client fires, server validates the hit. Hitscan or projectile (via FastCast). R6 and R15, mobile input, config file for weapon stats. | https://github.com/JonathanKwak/gun-system | FastCast (third party), the Template tool |

Full pinned upstream archives: open_source/upstream_archives/ (Secure-Cast at fe3c585, gun-system at e36c6dc). The numeric prefix on the zip names is an upload artifact. The loose secure-cast files are excerpts for reading, not a runnable package. Use the archive.

## Added: two more full upstream archives (STATIC-SCAN only, not run)
Both are in open_source/upstream_archives/ (numeric prefix on the zip names is an upload artifact). Each zip is the complete upstream repo at the pinned commit.

| Archive | Commit | License | What it is | Notes |
|---|---|---|---|---|
| Projectile-Replication-c6066b0.zip | c6066b047a0d9fecb19170dcf6cbe79f041af2c5 | MIT, Copyright (c) 2022 Innovation Inc Thermal Power Plant | Client and server projectile replication with mouse, touch and gamepad input, weapon state, crosshair UI, update loop. Includes Rojo project files for a demo place. | Source https://github.com/IITPP-Roblox/Projectile-Replication . Needs Rojo and Wally to build, per its README. 29 Lua files. Text search found none of: loadstring, HttpService, asset-id require, webhooks (this is not a review result). Candidate use: how to keep projectiles in sync between client and server. Untested. |
| EasyBullet-64eae1e.zip | 64eae1e5def640d764205c1803da741ae415e7ab | MIT, Copyright (c) 2023 Zach Curtis | Small bullet handler that accounts for network desync. | Source https://github.com/ZachCurtis/EasyBullet . 5 Lua files plus a docs site. Only HttpService use is GenerateGUID for ids. Candidate use: a compact reference for lag-aware projectiles. Untested. |

Skipped on purpose: SPEARHEAD (GPL-3.0), FastCast2 (license not stated on GitHub).

## How these could help SOP (candidate ideas, none tested)
- Bow: secure-cast shows how to simulate a falling projectile on the server. gun-system's client/server split shows where the hit check goes. Together they cover the two halves of a bow. How they behave with moving pillars is unverified.
- Anti-exploit: gun-system validates damage on the server instead of trusting the client.
- Config: gun-system keeps weapon stats in one config file, a pattern worth copying for any new weapon.

## Known limits
- gun-system's author says it is not drop-and-go and needs their kit. Expect missing modules (spring, FastCastRedux).
- secure-cast loose files are excerpts. The full upstream is in the archive.
- Found, not copied (rights or time): FastCast2 (license not stated on GitHub), Vetra (MIT, 10 MB), WCS combat framework (MIT), EasyBullet (MIT), Projectile-Replication (MIT), SPEARHEAD (GPL-3.0, so not mixed in on purpose).
