# Integrity and review limits

> **FOR TAB:** SOP resource-library reference. Check its status, source and license terms, current project state, and owner approval before acting; this page alone does not approve running or importing anything.

What was verified, and what was not.

## Later source-review correction

The [overnight knockback study](KNOCKBACK_CONTRACT.md) supersedes the first-pass "nothing, but needs server context" shorthand below for Ic35k. The full pinned file sums shared AssemblyMass per BasePart and sets server ownership with no restoration in that file. Archive bytes/hashes are unchanged. These source findings are not current SOP defects or evidence that every upstream path has been audited.

## Archives (open_source/upstream_archives/)
Each zip was fetched from the public upstream repo, unpacked and read as text. Pinned commit SHAs come from the GitHub API (latest commit when fetched) and, for the zips GitHub builds, from the zip comment. The numeric prefix on each file name was added by the upload tool.

After upload the file sizes on the GitHub blob pages were compared with the local originals (same size to the shown precision for all seven). A byte-for-byte comparison was NOT possible with the tools available. The SHA-256 below is of the local copy that was uploaded, so you can check a downloaded file against it.

| Archive | Kind | Upstream commit | Bytes | SHA-256 of uploaded file |
|---|---|---|---|---|
| 6-Secure-Cast-fe3c585.zip | full upstream repo | fe3c585d5803edc8b6374ecde88ec6b22d7780b5 | 95638 | 2e38f87322e0575a8bfea1b154c60449d7930fd708ffb2e858ce06a8cb1d5571 |
| 7-gun-system-e36c6dc.zip | full upstream repo | e36c6dcca687b8b00d0e9b4a9ef4b4f32ddfb004 | 11659 | 3061a116d4a62822fefc0435c8b5ca77d792bead891bf888dfced1c56e074a0e |
| 8-Projectile-Replication-c6066b0.zip | full upstream repo | c6066b047a0d9fecb19170dcf6cbe79f041af2c5 | 39904 | 1827f89c1cfcda1d72ecf23860361f9582928b110f48d52db17591365103df16 |
| 9-EasyBullet-64eae1e.zip | full upstream repo | 64eae1e5def640d764205c1803da741ae415e7ab | 241994 | f8e1d2865937d28db25d7ca9e46c25bbeadb3ab772c6419788cf860664418f31 |
| 10-Hooksystem-src-4e679e9.zip | FILTERED snapshot (src, README, LICENSE, project file, dev doc; no node_modules, no media) | 4e679e9bb10fe717bebcbb94f23b1121c7b10a47 | 48685 | 2ee9a24aeaec3180274b27dd2bd0890fdafc6fa7fba90a939aee91386341cbe3 |
| 11-shapecasthitbox-ac5c0e0.zip | full upstream repo | ac5c0e0a9fe74682b79c93b2e54417181d2ac436 | 16412 | 4a1ed7da3e6d59a52bfd4759db6db122a0799eb8dfe5ed9926253764eefe7e33 |
| 12-Knockback-Module-8ff73ba.zip | full upstream repo | 8ff73ba5fe991bb876b13a357b4f229071fc5d94 | 2041 | 70e5388385a9021df97f0a4710698f858e517a5d04716c1670d8da7b3bd18d4d |

The Hooksystem commit is the repo HEAD when fetched, 2026-11-08. The filtered snapshot was made by me, so it does not match any upstream zip hash.

## Local byte-check helper

[CHECKING_FILES.md](CHECKING_FILES.md) documents a newly authored standard-library ZIP reader. Its recorded synthetic checks passed and it verified the Signal/Trove and curve packet manifests. It never extracts files or executes upstream code. Coverage of these byte checks is not runtime testing, authorship verification or a safety/licensing verdict. Older unsupported archive layouts need separate checks.

## Later batches have separate manifests

This page's archive table and first-pass review coverage refer to the original seven-package batch and bow, not every later addition. For the five-package/14-GLB batch, use the manifest and provenance inside [MORE_FOR_TAB_FILES.zip](4-MORE_FOR_TAB_FILES.zip), explained in [MORE_FOR_TAB.md](MORE_FOR_TAB.md). For Signal/Trove, use [SIGNAL_TROVE_SOURCE.zip](1-SIGNAL_TROVE_SOURCE.zip) and [its review](DEPENDENCIES_AND_ZONES.md). For BezierPath, use [CURVE_SOURCE.zip](2-CURVE_SOURCE.zip) and [its review](CURVES_AND_HITBOX_REVIEW.md). Each later ZIP has its own payload manifest and original-source provenance. None is tested/import-ready.

ShapecastHitbox review scope also expanded after this page's first-pass scan: [the follow-up](CURVES_AND_HITBOX_REVIEW.md) records a read of all 14 Luau files and concrete findings. Do not interpret the older coverage list below as the latest review state.

Grapple follow-up: [HOOK_SYSTEM_REVIEW.md](HOOK_SYSTEM_REVIEW.md) records the deeper source-read scope and unchanged original archive readback. [3-HOOK_DEPENDENCY_METADATA.zip](3-HOOK_DEPENDENCY_METADATA.zip) is **4,462 bytes**, SHA-256 `3977bead74611be2c3bd1e1e9d780b95d0f13fc528f8ea63645e4fd4a2d2fdd5`. It contains six manifest-covered payload files, 12,733 uncompressed bytes. Original Wally declarations/lockfile/license plus authored map/provenance/guide only. No dependency implementation is included or installed. The local checker passed this packet; PASS has only its stated byte-identity scope.

## Vendor zips (creator downloads, not upstream repos)
| Archive | Kind | Source | Bytes | SHA-256 of uploaded file |
|---|---|---|---|---|
| 1-Free Bow & Arrow System SKATER STUDIOS.zip | vendor zip, complete and unmodified | BuiltByBit listing 91392, downloaded manually by the owner and provided on 2026-11-08 | 1136387 | 4774dbd57f6e307ad3a5868302453952e66e589a4ff617b31c2720444c5e6cac |

The numeric prefix on the file name was added by the upload tool, same as the upstream archives. Original name: "Free Bow & Arrow System SKATER STUDIOS.zip". Contents verified by parsing the .rbxm structure (3,016 instances, 54 scripts) and reading the core scripts. See bow-arrow-system/REVIEW.md. A byte-for-byte re-download comparison was not possible; the hash above is of the exact file uploaded.

## Loose files (not archives)
- open_source/gun-system/: whole upstream repo, 5 files, same commit as the archive.
- open_source/secure-cast/: REFERENCE EXCERPTS only (7 files). Use the archive for anything runnable.

## What each one gives Tab
| Package | Source patterns | Ready-made models | Missing to run |
|---|---|---|---|
| Hooksystem | yes, grapple demo source, not a standalone module | none | Knit/Maid/Promise/ReactRoblox and transitive packages; original metadata is preserved separately, not installed; game-specific demo services must not replace SOP systems |
| ShapecastHitbox | yes | none | nothing outside the repo, wally install per its toml |
| Knockback-Module | yes, one file | none | nothing, but needs server context |
| Secure-Cast | yes | Bullet.rbxm (2.5 KB) and an example Simulate.rbxm, unopened | wally dependencies per wally.toml |
| Projectile-Replication | yes | none, demo place is built through Rojo | Rojo, Wally |
| EasyBullet | yes | EasyBullet.rbxmx (31 KB, XML model of the module) | none |
| gun-system | yes | none | spring and FastCastRedux modules, the author's tool template |

No package here gives a finished, ready-to-drop model or item. They are source patterns. The original batch's model files are the three named above. Later batches add the bow and 14 offline-only GLBs; see their separate review scopes. None was tested in Studio here.

## Review limits
- Text search for loadstring, require by asset id, getfenv, webhook strings, HttpService, remotes and services, over the Lua files and the rbxmx text. The only HttpService hits were GenerateGUID in Secure-Cast and EasyBullet, Chassis code that was not added, and the Studio-only dev tuning file in Hooksystem.
- Code actually read: Hooksystem HookService request handlers and DevTuningServer top. ShapecastHitbox Hitbox.luau first 80 lines. Knockback-Module entirely. Secure-Cast and gun-system only skimmed by search. Projectile-Replication and EasyBullet were not read beyond file lists and search.
- Nothing was run, built or opened in Studio. No dependency (Knit, FastCast, wally packages) was fetched or checked.
- Nobody should read this as saying any of it is safe. Read the code before using it.
- Bow (SKATER STUDIOS): files are now in the repo (bow-arrow-system/). Static scan over all 54 extracted scripts (no loadstring, HttpService, require-by-asset-id, webhooks, getfenv); BowServer, BowClient, Flash and Packets init read in full; SwiftPacket modules skimmed; the ~45 bundled stock Roblox camera/control scripts not re-reviewed. Known risks are listed in bow-arrow-system/REVIEW.md (no server rate limit on Shoot, no team check, client-sent direction, Touched-based hit detection, R6-only, mouse-only input). Other SKATER listings stay LISTING-ONLY.
