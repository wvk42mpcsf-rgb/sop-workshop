# SOP roster revamp fixes - trials folder (SOP Test place, PRIVATE)

Live private SOP Test place 124238640493920 / universe 10770059892. All published work below landed in that PRIVATE test place only. Player data, gamepasses, economy, and the locked systems listed in INSTINCT_ITEM_REVAMP.md were never touched.

## !! TWO FULL SOURCE FILES ARE PRE-v731 - READ FIRST !!

These two whole-file sources on this branch are the latest versions that fit GitHub's web editor and are intentionally NOT the v731 content:

| File | Content on branch | Base | Patch to apply | Resulting SHA-256 (= published v731 bytes) |
|---|---|---|---|---|
| `ServerScriptService.ItemHandler.lua` | v730 content | sha `55fe16142d8e...` | `ServerScriptService.ItemHandler.patch` (1 hunk, +1 line) | `262e52d2b00a8b71377158eb255d192c5b4f40ec8fe6e22bd80b4954c9c869a0` |
| `StarterPlayerScripts.ItemClient.lua` | pre-v731 content (unchanged since v729) | sha `7b7df8b6a04f...` | `StarterPlayerScripts.ItemClient.patch` (1 hunk, +9 lines) | `7a8a21ca8547634f83b1cf543466e66e4c56b8915321b774237923495136f46f` |

Apply order: one patch per file, no ordering dependency between them. Verified: `patch <file> < <patch>` on the exact branch copies reconstructs the published v731 bytes bit-for-bit (SHA-256 match against the post-publish downloaded live files, 2026-11-05 8:29 PM ET). `ReplicatedStorage.ItemSystem.ProjectileFX.lua` on the branch IS the complete v731 file (no patch needed).

Latest live source truth: the private SOP Test place itself, currently v731 (Roblox-assigned versionNumber 731). Download route: `GET apis.roblox.com/asset-delivery-api/v1/assetId/124238640493920[/version/N]` with the owner's Open Cloud key, then the returned location URL (response may be gzip).

`SHA256SUMS.txt` hashes the ACTUAL file content on this branch (so the two files above carry their pre-v731 hashes there). Do not read branch full-source files as v731 parity without applying the two patches.

## Published versions (all PRIVATE)

- **v731** - Projectile visual/server sync: server stamps each projectile broadcast with `Workspace:GetServerTimeNow()`; the client reseeds its predicted visuals to the authoritative launch position/velocity (bounded elapsed clamp 0..2s, NaN-safe, bounce/boomerang/lifetime safe). Divergence up to ~17.5 studs by t=1.2s (fast projectiles) collapses to zero when parameters match. Numeric harness result, not a runtime guarantee. 3 scripts changed (see table above + ProjectileFX).
- **v730** - 9 nonvisual scripts: FreezeRay, RubberBall, MirrorDecoy, SnowPlow, support-follow (Ladder/Stairs/Vent, Zipline, rope rider), BounceHelmet, CloudBottle, BubbleWand; BearTrap mechanics-only partial.
- **v729** - Glue tiny-hops.
- **v728** - AimCrosshair revert (supersedes v725 reticle shapes).
- **v727** - SlamHammer. **v726** - TornadoJar. **v725** - reticle shapes (superseded).
- **v724** - Hookshot charge refund on refused shot; Swap Blaster full-body landing clearance with cancel+refund; Bolas grace-refuse + knock-break; KickMeSign; GullCall.

Per-version detail: `CHANGELOG.md`. Item-by-item status: `ROSTER.md` (55 unchanged items are mechanically verified only; VFX/mobile/runtime dimensions remain open). Parked (staged, bannered, NOT live) visuals are listed in the CHANGELOG and carry `.staged-visual` markers.

## Verification

Every publish was verified by re-downloading the new version and comparing all 1,563 script sources byte-for-byte against the staged candidate, plus instance counts and a locked-pattern scan. Harness `test_v723fix.luau`: 156/156 source-level checks on the exact staged bytes. No runtime (in-game) testing has been performed - the two-Client runtime gate from the v723 handoff is still open and owned outside this work.
