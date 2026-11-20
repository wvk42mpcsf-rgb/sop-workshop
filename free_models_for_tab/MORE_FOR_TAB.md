# More useful files for Tab: mechanics, feedback and source models

> **FOR TAB:** New SOP reference batch, collected 2026-11-08. Real files are attached below, not just listings. Nothing was installed, executed, imported into Roblox or tested in the game. This is research, not approval to change the game.

## Start here

Download [MORE_FOR_TAB_FILES.zip](4-MORE_FOR_TAB_FILES.zip). It contains five original, commit-pinned GitHub ZIPs with their extracted source, plus a deliberately selected pack of 14 CC0 model files. `MANIFEST.csv` gives the size and SHA-256 of every payload file; `PROVENANCE.json` records the upstream commits, license evidence and original archive hashes. Each upstream MIT license is preserved unchanged.

Use the current SOP build to decide whether anything fills a real gap. The repository's v635 game export is dated 2026-11-02, not the current game. Do not replace an existing working system just because an alternative is included here.

| Priority | Resource and actual files | Potential SOP use | Decision now |
|---|---|---|---|
| 1 | RbxCameraShaker: three Luau modules | Small, readable impact feedback for confirmed item hits | Best small experiment if current feedback needs it; client-side cosmetic only |
| 2 | spr: single `spr.lua` module | Item recoil/recovery, shield flex, returning props and world-space indicator motion | Read and compare against existing motion; not a new weapon system |
| 3 | LeoStormer ragdoll-system: full source snapshot | R6 knockdown/recovery reference for approved item effects | Higher integration risk; missing dependencies and client authority concerns |
| 4 | SimplePath: `src/SimplePath.lua` plus docs | Grounded NPC navigation in continuous safe areas | Conditional only; not a solution to moving/disconnected pillar navigation |
| 5 | WindShake: three source modules | Small amount of lobby foliage motion | Optional polish, not a core-gameplay fix |
| 6 | Kenney: 14 `.glb` source models | Offline geometry reference for breakable props, debris, flags and platforms | CC0 but NOT usable in the game under the current no-new-upload rule |

These are six resource groups, not six finished item systems. No new gun/projectile framework was added. No wallrun, universal leap, shove, GUI framework, avatar replacement or paid asset is being proposed.

## 1. RbxCameraShaker

- Source: https://github.com/Sleitnick/RbxCameraShaker
- Creator: Stephen Leitnick. MIT, actual `LICENSE` inspected. The README and original release post state that Road Turtle Games gave written permission for this Roblox port of EZ Camera Shake: https://devforum.roblox.com/t/ez-camera-shake-ported-to-roblox/98482
- Bundle: `RbxCameraShaker/upstream.zip` and `RbxCameraShaker/source/`.
- Files to read: `src/CameraShaker/init.lua`, `CameraShakeInstance.lua`, `CameraShakePresets.lua`.
- Review scope: read the main lifecycle/update module and README; inspected the module tree and local requires. Not a full audit of every shake equation or preset. No runtime test.

**Useful detail:** the main module binds one callback with `BindToRenderStep`; `ShakeOnce` creates a transient shake and `StopSustained` fades sustained effects. It requires the two child modules, not an asset-ID loader. Preserve the folder-to-ModuleScript layout if a later approved trial is built.

**Caveat from code:** every instance uses the same render binding name, `CameraShaker`. Two independent instances can conflict. Prefer one camera-effect owner with multiple shake requests, rather than a separate shaker for every item. `Stop()` unbinds the callback but does not empty the stored shake array. Decide explicitly how round reset, respawn and cutscenes discard active effects.

**Conditional SOP experiment:** one short, low-amplitude cue on a server-confirmed hit, scaled by distance for nearby spectators. Compare it with the current item feedback first. Do not turn all-player screen shake into a hit-confirm signal. Respect reduced-motion preferences, cap stacked requests, keep aiming readable, and exclude cinematic camera ownership conflicts. None of those integration rules is supplied automatically by this library.

**Later acceptance tests:** rapid repeated impacts, respawn, spectate, cutscene takeover, reset during sustained shake, and a real low-end phone. The release post's performance claims are not a benchmark for SOP.

## 2. spr

- Source: https://www.github.com/Fraktality/spr
- Creator: Fractality. MIT; unchanged license included. File header and license use different copyright years; both originals are preserved.
- Bundle: `spr/upstream.zip`, `spr/source/spr.lua`, README and project metadata.
- External runtime dependencies: none found in the single module. Requires Roblox engine services; this is not ordinary standalone Lua.
- Review scope: read README, type/parameter validation, frame-loop registration, property overrides and public API. Spring math internals were not fully audited. No code executed.

`spr.target` animates properties toward goals using damping and frequency. `spr.stop` stops an instance/property. The snapshot also supports `Pivot` and `Scale` pseudo-properties for appropriate Roblox instances. Requiring it connects simulation callbacks immediately; calling it is not an inert preview.

**Caveat from code:** active spring tables keep references to target instances. Integrations need explicit cleanup on object removal/reset; do not assume destroying a visual alone is the complete lifetime policy. Completion callbacks are stored separately, so review cancellation behavior rather than assuming `stop` fires or clears every pending callback.

**Conditional SOP experiment:** a cosmetic shield compresses slightly on a confirmed hit, then settles; an item visual recoils and returns; a local aim preview moves without a hard snap. Keep actual hitboxes, charges, stun timers and authoritative movement out of these cosmetic springs. Do not replace the owner's aiming style with a new crosshair, and do not animate locked systems without approval.

**Later acceptance tests:** interruption midway through an effect, rapid retargeting, object deletion, round reset, and different frame rates. Confirm no new lag, accumulated references or change to gameplay collision.

### November 9: completion belongs to the instance, not one effect attempt

Separate live source read of `spr.lua` at `665be1721c2a85e5cdfd9d44888d85dfc920626a`, lines 696-836: [exact source](https://github.com/Fraktality/spr/blob/665be1721c2a85e5cdfd9d44888d85dfc920626a/spr.lua). This follow-up does not establish byte identity with the previously bundled archive. The [README](https://github.com/Fraktality/spr) describes `completed` as firing the next time an instance stops animating and suggests it for lifetime work such as destroying an invisible part. The source's cancellation paths need a narrower reading:

| Path | What happens to animation state | What happens to registered completion callbacks |
| --- | --- | --- |
| Ordinary processing reaches an empty property table | Instance record is removed | Callback list is removed, then each callback is spawned |
| `stop(instance)` | Both instance animation records are removed | Callback list is not cleared or fired there. With no new animation record, normal processing has no entry through which to flush it. |
| `stop(instance, property)` removes its last property | Empty instance record remains until processing | Next processing pass can see that empty record and flush the instance's callbacks |
| Instant-frequency target leaves no animated properties | Target call removes the instance record itself | No callback flush occurs in that path |
| A later animation on the same instance finishes | Its own record becomes empty | Any older still-pending callbacks share that instance key and can be flushed too |

These are control-flow observations, not measured scheduler timings or executed package tests. A fictional cosmetic sequence is enough to expose the ownership question: effect A registers a destroy-on-complete callback, is canceled with whole-instance `stop`, and effect B later reuses the same part. B's completion can reach A's still-registered callback. The public API shown here offers no returned disconnect handle or callback-clear method. Do not interpret `stop` as cancellation of every action associated with an earlier effect.

Before a separately approved use, keep an effect-attempt/lifetime check in any completion action and make disposal ownership explicit. Already spawned callbacks, reuse, all-property cancellation versus one-property cancellation, instant targets and no-active-animation registration need distinct acceptance cases. These questions do not justify changing authoritative stun/cooldown/hit state or adding a dependency. No code was installed, executed or patched, no current SOP behavior was inspected, and spring math is still outside this follow-up's coverage.

## 3. LeoStormer ragdoll-system

- Source: https://github.com/LeoStormer/ragdoll-system
- Creator: LeoStormer; README also credits Rookstun's ragdoll work. MIT license preserved.
- Bundle: `ragdoll-system/upstream.zip` and full source tree, including `lib/`, metadata, docs and package files.
- Actual package metadata: `wally.toml` declares version `0.6.4`, `sleitnick/signal@2.0.3` and `sleitnick/trove@1.8.0`. Those dependency source packages are **not included in this batch**. A later [source companion](DEPENDENCIES_AND_ZONES.md) now provides source revisions whose metadata matches these versions, with original MIT notices. It is not a Wally artifact verification or automatic installation; hierarchy and runtime compatibility still need checking.
- Review scope: read package/project/RunContext metadata, core module setup and lifecycle sections, both server/client drivers and the R6 blueprint. Builder and ragdoll internals were not fully audited. No rig test.

**Why keep it:** the source has an explicit R6 blueprint and joint constraints, not just a claim of R6 support. It is a useful reference for an existing approved knockdown effect. It should not alter the 17 approved blessing designs.

**Critical integration concern:** `lib/RagdollService.server.lua` accepts activation, deactivation and collapse requests for the calling player's own ragdoll. Deactivation checks that the humanoid is not dead, but these handlers contain no server-owned stun-expiry check or explicit per-player request cooldown. That is a mismatch if SOP uses ragdoll as an enforced combat disable. A client must not choose when an enemy-imposed knockdown ends. This is a source-level concern, not a reproduced exploit in SOP.

**Setup trap:** the controller filename is `init.server.lua` but its adjacent metadata sets `RunContext` to `Client`. Do not flatten the tree or infer execution side from that filename alone. The module's relative `Signal`/`Trove` requires expect the installed package layout. The installation docs show an older package version and a spelling mismatch with the actual `wally.toml`; use the checked metadata, not a copied install snippet.

**Other integration work:** automatic tagging of player characters, Humanoid state changes, camera subject changes and recovery behavior all overlap existing game responsibilities. Keep server-owned knockdown duration, eligibility and recovery rules. Test water elimination, edge falls, death while ragdolled, reset, respawn, morph rigs, equipped tools, moving pillars and latency in a separate approved copy. Do not import this wholesale into the current game.

### November 9: removal is not recovery, and recovery is not a fresh state snapshot

Deeper static coverage at pinned revision `2c585537460d4457d5eee49966cc904f3748b44a`: complete `RagdollBuilder.luau` (264 lines), `Ragdoll/init.lua` (466), factory (91), R6 blueprint (37), plus the system module and both drivers. This extends the earlier partial review, not a complete package audit or a rig test. Source: [builder](https://github.com/LeoStormer/ragdoll-system/blob/2c585537460d4457d5eee49966cc904f3748b44a/lib/RagdollFactory/Ragdoll/RagdollBuilder.luau), [ragdoll methods](https://github.com/LeoStormer/ragdoll-system/blob/2c585537460d4457d5eee49966cc904f3748b44a/lib/RagdollFactory/Ragdoll/init.lua).

| Source boundary | Observed behavior | Separate integration question |
| --- | --- | --- |
| Construction | `constructRagdoll` sets `AutomaticScalingEnabled=false` and `BreakJointsOnDeath=false`. Its settings recorder captures `WalkSpeed` and `AutoRotate`, not those two policies. | Merely creating/wrapping a ragdoll changes character policy, even before activation. Who owns those policies, and what is restored when a still-living model leaves the system? |
| Recovery | `deactivateRagdollPhysics` restores `WalkSpeed`, joint enabled state, collision and physical properties from the construction-time snapshot. It does not recapture them at each activation. | A later speed/status/rig owner may have changed these values. Returning to an old snapshot can overwrite its valid newer state. Do not assume recovery means recomputing the current movement rules. |
| Removal | Both drivers connect removal of the `Ragdoll` tag to `removeRagdoll`. That calls `ragdoll:destroy()`. `destroy` fires `Destroying` and destroys its Trove, without calling `deactivateRagdollPhysics` or `unfreeze`. | Removing a tag from an active, still-living model is not the same as destroying the character. No joint/property restoration is explicit on that path. The owning integration must define teardown while the model survives; do not infer cleanup means recovery. |
| Rig/constraint ownership | The builder gathers all descendant `Motor6D`/`AnimationConstraint`, socket and no-collision constraints. It reuses constraints by `string.match` against the joint's name, without checking both connected endpoints there. The R6 blueprint's requirement checks Humanoid rig type. | Rig type alone is not a complete hierarchy/ownership test. Equipped-tool joints, extra constraints and same-name/different-endpoint cases need explicit review before the package controls them. |

A deliberately fictional assignment trace makes the second row concrete: construct at speed 16, another valid movement rule later selects 12, activation writes 0, recovery writes the saved 16. These are illustrative numbers, not SOP values, a tested session or a recommendation to restore 12 unconditionally. The missing contract is which current owner should calculate the recovered value. Concurrent valid effects may require neither historical number.

For a separately approved review, distinguish **deactivate**, **unfreeze**, **remove while alive**, **character destruction** and **respawn**. Compare current movement/rig state before and after each relevant boundary; start with one ordinary activation/recovery and a living-model removal, not a large scenario matrix. Preserve the server-owned eligibility/recovery issue above. The [official Humanoid reference](https://create.roblox.com/docs/reference/engine/classes/Humanoid.md) documents these policy properties and warns that `WalkSpeed` alone is not a security mechanism. None of these source observations establishes that SOP uses this package or has these defects. No implementation, property reset, import or runtime test is approved by this note.

## 4. SimplePath

- Source: https://github.com/ahmicy/simplepath
- Credits: actual license copyright grayzcale; source header credits V3N0M_Z. Both preserved. MIT.
- Bundle: `simplepath/upstream.zip` and source snapshot. The original archive includes documentation media, test fixtures and upstream workflow files. These are inert inside this reference ZIP, not installed or activated in this repository.
- Main runtime file: `src/SimplePath.lua`; no external runtime require in that module. Test dependencies are separate and not a claim that its tests ran.
- Review scope: read the complete 349-line runtime module plus README. No execution or navigation test.

It wraps `PathfindingService`, uses `Humanoid:MoveTo`, exposes blocked/stuck/error events, and attempts server network ownership for the agent. It is a navigation helper, not combat AI, targeting rules or a traversal planner.

**Source-level issue:** `Path:Destroy()` loops over `_events` with `ipairs`, but `_events` is a string-keyed dictionary. That loop will not visit those event entries. Audit cleanup, the movement connection and outstanding callbacks before adoption; this is not a runtime-proven leak report. Also, `GetNearestCharacter` accesses character `PrimaryPart` without separately checking it exists. SOP's bot eligibility, living-player selection, team rules and edge avoidance must not be delegated to that helper blindly.

**Fit limit:** a disconnected pillar arena, rising water and moving platforms need game-specific traversal and hazard logic. Do not claim this lets bots cross gaps or safely ride Closing Pillars. Consider it only for a continuous safe lobby/test area or as a small implementation reference if Tab confirms a current navigation need. Native API reference: https://create.roblox.com/docs/reference/engine/classes/PathfindingService

## 5. WindShake

- Source: https://github.com/boatbomber/WindShake
- Creator: boatbomber, with MaximumADHD credited in source. MIT preserved. Package metadata version `2.0.3`.
- Bundle: `WindShake/upstream.zip` and source. Runtime folder: `src/init.lua`, `Settings.lua`, `VectorMap.lua`. Demo scripts are not a self-contained SOP integration.
- Review scope: read README, initialization/settings, add/remove-object and camera/distance update paths; not every spatial-index branch. No performance test.

The code tracks tagged objects, records their origin transforms and animates nearby objects with camera-aware updates. It supports `Cleanup`, `Pause`, `Resume`, render distance and refresh-rate controls. This is cosmetic wind, not a physics force that should push players.

**Conditional fit:** a few pieces of existing lobby foliage, only if the current lobby needs motion. Do not tag pillars, collision-critical geometry, the protected glass platform or approved avatar parts. Moving objects already controlled by another system are a poor target because origins and indexing need attention. Pause/clean up outside the relevant scene. The author's high-FPS forest demo is not proof of low-end phone performance in SOP. Core gameplay takes priority over this.

## 6. Kenney CC0 geometry pack: actual model files

- Official source repository: https://github.com/KenneyNL/Starter-Kit-3D-Platformer
- Official asset listing also checked: https://kenney-assets.itch.io/platformer-kit
- Creator: Kenney. The source README explicitly identifies its 3D models, sprites and sounds as CC0; the code repository's separate MIT license is not being used as a substitute for that asset permission.
- Bundle: `kenney-geometry/models/` contains **14 unchanged GLB files selected from the source repository**, not the full 140+ model Platformer Kit advertised on itch. The complete upstream README and `LICENSE.md` are alongside them. No Godot controller, fonts, game project or character model is being recommended or shipped in this subset.
- Selection: `block-coin`, `brick-particle`, `brick`, `cloud`, `coin`, `dust`, `flag`, `grass-small`, `grass`, `platform-falling`, `platform-grass-large-round`, `platform-large`, `platform-medium`, `platform`.
- Inspection: parsed all 14 GLBs as geometry and counted triangles. Range: 44-788 triangles per selected file. See `MODEL_INVENTORY.json` for bounds/size/counts and [KENNEY_MODEL_PREVIEW.png](3-KENNEY_MODEL_PREVIEW.png) for the inspected geometry sheet. The sheet uses a neutral inspection color, not the source materials or an in-game screenshot. Materials, collision, pivots and Roblox import behavior remain untested.

**Current blocker:** using these as new Roblox meshes would require new asset uploads, which are prohibited. Keep them as offline shape/proportion reference. Do not upload them, even though CC0 permits reuse. A flag or breakable-prop silhouette could inform later approved custom part-built work, but these basic props are not a finished BedWars-quality item art pass or a blessing/avatar replacement.

## Inspected but not bundled or recommended for adoption

- **VoxBreaker** (https://github.com/Bartokens/VoxBreaker/): interesting destruction reference, but the source includes separate PartCache/Table authorship that needs item-specific license tracing beyond its top-level MIT file. The original discussion also documents excessive part counts, reset issues and a client cache sizing problem: https://devforum.roblox.com/t/voxbreaker-an-oop-voxel-destruction-module/2935099 . Those historical reports are not proof that each persists in the checked snapshot. Do not replace locked PillarCollapse or the current round reset with this. Nothing from it is in the delivered bundle.
- **Lightning-Beams** (https://github.com/SamyBlue/Lightning-Beams): README advertises Sparks/Explosion submodules, but this snapshot only contains the main bolt and PartCache files. The bolt also allocates a 1,000-part cache at module load. Missing advertised files and separate PartCache provenance make it a poor quick drop-in choice. Not bundled.
- **Monnapse/Ragdoll** (https://github.com/Monnapse/Ragdoll): smaller R6 example, but a second ragdoll implementation would add duplication without a stronger fit. Not bundled.
- Broad search also surfaced weapon packs, exploit-script collections and non-Roblox projects. Excluded rather than treating search rankings as quality or rights evidence.

## What Tab should return before any implementation

1. Which current problem is real, with current-build evidence, and whether the game already has an equivalent system.
2. The smallest useful adaptation, files it would touch, lock conflicts and exact dependencies/credits.
3. A test and rollback plan for a separate approved copy. Real player data, saves, purchases, odds, locked systems and approved avatar looks stay untouched.
4. For the ragdoll option specifically: server-controlled knockdown and recovery, request validation and rate limits, with water/death/reset/morph testing.

Security reference for the later design review: https://create.roblox.com/docs/scripting/security/client-server-boundary . A static scan or this partial review does not prove safety, correctness, performance or release readiness.

No Discord joins, verification bots, new OAuth connections, paid subscriptions, asset uploads or account changes were needed for this batch. No change was made to the game, and PR #4 remains the review destination rather than permission to merge or import.
