# Mechanics review (static, nothing run)

> **FOR TAB:** SOP resource-library reference. Check its status, source and license terms, current project state, and owner approval before acting; this page alone does not approve running or importing anything.

Method: archives were unpacked and searched as text for loadstring, require-by-asset-id, getfenv, webhooks, HttpService network calls, RemoteEvent/Function use, DataStore/Marketplace/Teleport services, and rbxassetid references. Read-through of the READMEs and entry points. NOTHING WAS EXECUTED, no place was opened, no Studio. Finding nothing by text search does not mean a package is safe. Every pick is UNTESTED, and compatibility with SOP and its moving pillars is UNVERIFIED.

## Original first-batch picks, not current implementation priority

### 1. Hooksystem (Ecliptorhizes) - grappling hook movement
- Archive: open_source/upstream_archives/10-Hooksystem-src-4e679e9.zip (names get a numeric prefix from the upload tool)
- Source: https://github.com/Ecliptorhizes/Hooksystem at commit 4e679e9bb10fe717bebcbb94f23b1121c7b10a47. MIT, Copyright (c) 2026 Ecliptorhize.
- IMPORTANT: this is a FILTERED SNAPSHOT, not the full repo. Left out: node_modules (about 3,000 files), docs gameplay video and gif, package-lock and sourcemap. Included: LICENSE, README, default.project.json, all of src/ (26 Luau files, byte-matched to pinned upstream on 2026-11-08) and docs/DEV_TUNING.md. The full repo is at the source URL.
**2026-11-08 follow-up:** [HOOK_SYSTEM_REVIEW.md](HOOK_SYSTEM_REVIEW.md) traces the projectile path and character cleanup, corrects the archive file count, and preserves missing Wally metadata separately. Source-read coverage and remaining gaps are explicit there. The first-pass notes below are historical, not the latest scope.

- What it does (per README and file names): shoot dual grappling hooks (Q and E), rope constraints and pendulum swing, reel in or out, boost on SPACE, a gas resource that drains and regenerates, optional live tuning.
- Why it is on the list: it is a complete traversal mechanic (HookProjectile, HookPhysics, HookConstraints, HookGas, HookVisual, client HookController). A candidate for moving between pillars. Whether it works with moving pillars is unverified.
- Static review findings:
  - Network: HttpService GetAsync/RequestAsync only in src/server/DevTuningServer.luau, which returns immediately unless RunService:IsStudio(). Default URL is http://localhost:34873. Plus MessagingService there. Review before reuse and do not ship that file.
  - Dependencies are not installed: Knit, Maid, Promise and ReactRoblox are declared directly, with a larger transitive graph. [Pinned metadata companion](3-HOOK_DEPENDENCY_METADATA.zip) now preserves the original declarations and lockfile, not dependency source. Also lobby, round, map and spawn services that are game-specific (src/server/services). Expect to strip those.
  - No loadstring, no require by asset id, no rbxassetid references, no DataStore, Marketplace or Teleport use. Hook remotes go through Knit, so there are no raw RemoteEvent names to check.
  - Code read: HookService request handlers. RequestHook trusts the client-supplied targetPart and hitPosition. The server checks distance from the arm origin against MaxRange and spends gas, but does not raycast to confirm hitPosition is on targetPart, so an exploiting client could attach a hook at any point in range. RequestFireHook takes a client origin and direction and passes them to the projectile code. The follow-up now traces that path: no character-proximity validation of the supplied origin was found. See its bounded findings rather than this earlier handler-only scope. SetSwingForce clamps to -1..1. Add server-side validation before using it in a game with real players.
  - Reuse rests on the preserved MIT license, not the README's uncopylocked description.

### 2. ShapecastHitbox (Team Swordphin) - melee hit detection

**2026-11-08 follow-up:** all 14 Luau files were subsequently read in [CURVES_AND_HITBOX_REVIEW.md](CURVES_AND_HITBOX_REVIEW.md). That review found timer, blockcast-state, Bone-position and debug-bookkeeping concerns. The first-pass notes below describe the earlier, limited scope, not the full current review status. Still untested and not drop-in ready.
- Archive: open_source/upstream_archives/11-shapecasthitbox-ac5c0e0.zip. Full repo (20 files, 16 KB).
- Source: https://github.com/teamswordphin/shapecasthitbox at commit ac5c0e0a9fe74682b79c93b2e54417181d2ac436. MIT, Copyright (c) 2024 Team Swordphin.
- What it does: shapecast based melee hitboxes with raycast, spherecast, blockcast and attachment solvers. Successor to RaycastHitbox. README install section says "To do".
- Why: a hitbox layer for any melee weapon. Candidate for a sword or tool.
- Static review: text search found only RunService. Read: first 80 lines of Hitbox.luau. It is a client-or-server library with no network code of its own. Whoever calls it decides who validates hits. Requires are local modules in the repo (Settings, Types, Solvers, Visualizers). Not read in full.

### 3. Knockback-Module (Ic35k)

**Overnight correction:** [KNOCKBACK_CONTRACT.md](KNOCKBACK_CONTRACT.md) rereads the entire pinned module against official assembly/API documentation. Its mass helper adds AssemblyMass for every BasePart, which can repeatedly count a shared assembly or include disconnected assemblies not affected by the PrimaryPart impulse. It also sets server ownership without restoration in this file. The older "tiny readable example" rationale below is not a recommendation to copy it. No SOP use or runtime failure is established.

- Archive: open_source/upstream_archives/12-Knockback-Module-8ff73ba.zip. Full repo (3 files).
- Source: https://github.com/Ic35k/Knockback-Module at commit 8ff73ba5fe991bb876b13a357b4f229071fc5d94. MIT, Copyright (c) 2022 Ic35k.
- What it does: ApplyKnockBack.new(enemyCharacter, character, range, height):Construct() pushes a target away.
- Why: tiny, readable knockback example for a melee or ranged hit. Very small, so treat as a pattern, not a framework.
- Static review: whole file read (about 35 lines). It calls PrimaryPart:SetNetworkOwner(nil) and ApplyImpulse with the attacker's LookVector, so it must run on the server and it does no checks on its inputs (no range or cooldown check, no check that the target is valid). PrimaryPart must exist or it errors. Treat as a pattern, add your own validation.

### 4-7. Projectile and weapon code (see OPEN_SOURCE.md)
Secure-Cast (excerpts plus full archive), gun-system (whole repo, needs outside modules), Projectile-Replication (full), EasyBullet (full). Same scan method.

## Evaluated and NOT added
| Candidate | Why not |
|---|---|
| JimmyHelp/EZMount | MIT, but it is a Minecraft Figura mod (custom mount models for Minecraft entities), not Roblox. |
| frosteen/Roblox_LUA_Weapon_Scripts | MIT, but 2012-era Roblox scripts that the author says may no longer work; they rewrite the character joints. Poor fit. |
| maemreyo/ruthless-rbx-move-system | Repo says it was extracted from LettuceDev's movement system and bundles third-party modules (CameraShaker, FastCastRedux, RaycastHitboxV4). MIT is claimed by the repo owner, but the rights to the extracted work are unresolved. Parked. |
| easy-games/chickynoid | MIT, 14 MB character controller (server-authoritative). Heavy and a networking replacement, not a drop-in feature. Parked for a later pass. |
| OpenChassis, A-Chassis, B-Chassis | Vehicle chassis. Not a SOP priority. A-Chassis and B-Chassis are MPL-2.0, which needs its own review. |
| SPEARHEAD | GPL-3.0. Not mixed into this repo on purpose. |
| FastCast2 | License not stated on GitHub (NOASSERTION). |
| Bow-specific repos (Napiophelios/basic_bow, LoadingL0n3ly/Bow_Game, jakebball/ultimatearrowsimulator) | No license stated, or tiny and old. No bow with a clear redistribution license was found on GitHub. The SKATER bow is now in `bow-arrow-system/`; see its partial source review and static scan there. No bow is import-ready. |
| Vetra | MIT, but large framework. Not source-reviewed in this library. Parked. |
| WCS | Not bundled or proposed for adoption. Selected internals were later studied in [ability lifetime](LESSON_ABILITY_LIFECYCLE.md); exact coverage/gaps are in [STUDY_SOURCES.md](STUDY_SOURCES.md). This supersedes the original "not read" status, not the framework-adoption restriction. |

## Current gaps (reconciled 2026-11-08)
- The SKATER bow file is present and partially reviewed; its remaining bundled scripts, server validation, controls and current-game fit are not fully reviewed or tested. See [bow review](bow-arrow-system/REVIEW.md).
- Other BuiltByBit systems remain listing-only. They are not dependencies or work promised for implementation.
- No runtime mechanics preview or SOP compatibility test was completed. The Kenney geometry sheet in [MORE_FOR_TAB.md](MORE_FOR_TAB.md) is a neutral offline shape preview, not a mechanics test.
- The separate [Signal/Trove source companion](DEPENDENCIES_AND_ZONES.md) improves ragdoll reading coverage but does not resolve its server-authority concern or make it install-ready.
- Use [START_HERE.md](START_HERE.md) for cross-batch priorities rather than treating this first-batch order as the whole library.
