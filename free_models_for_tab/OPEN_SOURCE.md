# Open-source code you can read now (FILES-IN-REPO)

> **FOR TAB:** SOP resource-library reference. Check its status, source and license terms, current project state, and owner approval before acting; this page alone does not approve running or importing anything.

The two original folders below are MIT licensed. License text and source URL sit beside the code (`SOURCE.md`, `LICENSE`). Nothing was run. A text scan found no loadstring, no require-by-asset-id, no webhooks. That is not a safety review, so read before you adapt.

| Folder | What it gives Tab | Source | Not included |
|---|---|---|---|
| open_source/secure-cast (REFERENCE EXCERPTS + full archive) | Server-side projectile simulation: gravity, modifiers, snapshots. A projectile-flight reference, not proof it supplies the requirements of a current SOP bow. | https://github.com/1Axen/Secure-Cast | docs, example, Draw/Voxels/Snapshots/Benchmark, Dispatcher |
| open_source/gun-system (full upstream repo) | Client request/server hit-check structure. The presence of validation is not proof every request or hit is safe. Hitscan or projectile (via FastCast). R6 and R15, mobile input, config file for weapon stats. | https://github.com/JonathanKwak/gun-system | FastCast (third party), the Template tool |

Full pinned upstream archives: open_source/upstream_archives/ (Secure-Cast at fe3c585, gun-system at e36c6dc). The numeric prefix on the zip names is an upload artifact. The loose secure-cast files are excerpts for reading, not a runnable package. Use the archive.

## Added: two more full upstream archives (STATIC-SCAN only, not run)
Both are in open_source/upstream_archives/ (numeric prefix on the zip names is an upload artifact). Each zip is the complete upstream repo at the pinned commit.

### Projectile-Replication-c6066b0.zip

- Commit: `c6066b047a0d9fecb19170dcf6cbe79f041af2c5`
- License: MIT, Copyright (c) 2022 Innovation Inc Thermal Power Plant
- What it is: Client and server projectile replication with mouse, touch and gamepad input, weapon state, crosshair UI, update loop. Includes Rojo project files for a demo place.
- Scope/setup: Source https://github.com/IITPP-Roblox/Projectile-Replication . Needs Rojo and Wally to build, per its README. 29 Lua files. Text search found none of: loadstring, HttpService, asset-id require, webhooks (this is not a review result). Candidate use: how to keep projectiles in sync between client and server. Untested.

### EasyBullet-64eae1e.zip

- Commit: `64eae1e5def640d764205c1803da741ae415e7ab`
- License: MIT, Copyright (c) 2023 Zach Curtis
- What it is: Small bullet handler that accounts for network desync.
- Scope/setup: Source https://github.com/ZachCurtis/EasyBullet . 5 Lua files plus a docs site. Only HttpService use is GenerateGUID for ids. Candidate use: a compact reference for lag-aware projectiles. Untested.

Skipped on purpose: SPEARHEAD (GPL-3.0), FastCast2 (license not stated on GitHub).

## How these could help SOP (candidate ideas, none tested)
- Projectile reading: Secure-Cast's sampled simulation and gun-system's client/server split offer different reference paths. They are not a combined bow package, a complete security design or a reason to stack frameworks. Inspect the current implementation and the [actual bow review](bow-arrow-system/REVIEW.md) first. Moving-pillar behavior remains unverified.
- Server validation: the gun-system split is useful for identifying where checks belong. That is not a complete anti-exploit verdict.
- Config: gun-system keeps weapon stats in one config file, a pattern worth copying for any new weapon.

## Known limits
- gun-system's author says it is not drop-and-go and needs their kit. Expect missing modules (spring, FastCastRedux).
- secure-cast loose files are excerpts. The full upstream is in the archive.
- Not bundled here: FastCast2 (license not established in the earlier search), Vetra and WCS frameworks, and SPEARHEAD. EasyBullet and Projectile-Replication are **already present** as the archives listed above; the older "found, not copied" description no longer applies to them.
- WCS later became a reading-only [ability-lifetime study](LESSON_ABILITY_LIFECYCLE.md), not an adopted combat system. See [current routes](START_HERE.md) instead of treating this early projectile collection as a build plan.
