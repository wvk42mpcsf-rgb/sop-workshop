# Grapple source: dependency and authority review

> **FOR TAB:** Deeper review of the existing Hooksystem reference, 2026-11-08. No game change, package installation, third-party code execution or Roblox test. This is not approval to import the demo or replace SOP's current movement.

## Decision first

Keep this as a **movement-pattern reference**, not a drop-in item. It is a whole demonstration framework with its own services, client input, gas, character-state control and developer tooling. The direct-attach validation concern was already noted; following the projectile path confirms that enabling projectile mode alone does not fix the server trust boundary.

The useful new files are **missing dependency metadata**, not another copy of the code. [HOOK_DEPENDENCY_METADATA.zip](3-HOOK_DEPENDENCY_METADATA.zip) contains unchanged upstream `wally.toml`, `wally.lock` and MIT license, a derived dependency map, provenance and a six-payload-file manifest. Dependency source and dependency-license audits are not included. No registry resolution or package installation was performed.

## Exactly what was checked

- Source: https://github.com/Ecliptorhizes/Hooksystem
- Revision: `4e679e9bb10fe717bebcbb94f23b1121c7b10a47`, same as the original filtered archive.
- Existing archive: [10-Hooksystem-src-4e679e9.zip](open_source/upstream_archives/10-Hooksystem-src-4e679e9.zip).
- Original filtered ZIP was read back: **48,685 bytes**, SHA-256 `2ee9a24aeaec3180274b27dd2bd0890fdafc6fa7fba90a939aee91386341cbe3`, matching the earlier integrity record. It contains **26 Luau files**, not the earlier stated 23. Each of those files matched the same pinned upstream source bytes. No archive was modified.
- Read in full: both bootstrap files; `HookService.luau`; all six `src/server/systems/` modules; `HookController.luau`; `HookConfig.luau`; `src/shared/Maid.luau`; project and Wally metadata. These 12 runtime/config files total 2,155 lines. Read relevant README sections and the developer-tool guard/call sites.
- Other demo service/controller files were inspected for dependency/ownership references, not fully audited. Developer server, all remaining UI/VFX/demo logic and dependency internals remain outside full review. No physics or client behavior was reproduced.

The MIT license names Ecliptorhize and is preserved unchanged. Being uncopylocked is not the safety or compatibility argument; the explicit license and item-specific source review are what matter.

## Dependency map that was missing from the snapshot

The filtered archive retained `src/`, README, project mapping, license and tuning notes but omitted `wally.toml`/`wally.lock`. The new companion preserves those originals separately rather than rewriting the old archive.

| Declared root dependency | Version in the original lockfile | Why it matters |
|---|---|---|
| `sleitnick/knit@^1.7` | 1.7.0 | Service/controller startup and RPC wrappers; brings Comm/Promise and further dependencies |
| `devsparkle/maid@^1.0.0` | 1.1.0 | Local Maid facade hardcodes the package-index path for this exact version |
| `evaera/promise@^4.0.0` | 4.0.0 | Declared directly and also used through framework dependencies |
| `jsdotlua/react-roblox@^17.0.2` | 17.2.1 | Declared root package with a larger transitive branch; not a reason to add a GUI framework to SOP |

The lockfile lists **24 packages including the root project**. `DEPENDENCY_MAP.json` transcribes their declared names, versions and edges for reading. It does not prove registry availability or license compatibility. Its top-level `registry = "test"` is retained unchanged, not silently rewritten into an installation claim. Ranges in the TOML and versions in the lockfile are different kinds of evidence.

`src/shared/Maid.luau` is only a facade returning `ReplicatedStorage.Packages._Index["devsparkle_maid@1.1.0"].maid.MaidClass`. It is not the Maid implementation. Copying that seven-line file without its dependency cannot work as a cleanup module. The separate Signal/Trove companion in this library is **not** a replacement for this facade or the full Knit graph.

`default.project.json` maps the demo into ReplicatedStorage, ServerScriptService and StarterPlayerScripts with package directories expected outside `src`. The server bootstrap calls `Knit.AddServices` over the entire services folder. The client bootstrap similarly loads all controllers. Those folders include lobby/map/round/spawn behavior and UI, not just HookService. Do not import this project mapping or run its bootstrap over the current game.

## What following the request path found

### Direct attach is still client-chosen geometry

`HookService:RequestHook` checks character/root, whether the target responds as a BasePart, distance from the arm origin and available gas. It does not server-raycast the claimed point onto the selected target, check the point lies on that part, enforce an approved anchor set, or establish current SOP attack/round eligibility. `doAttach` then creates a target attachment using `targetPart.CFrame:PointToObjectSpace(hitPosition)`.

The attachment is stored in the target's local space, which is a useful pattern for following a moving target transform. It does **not** prove suitability for Closing Pillars, collisions, eliminated players, protected geometry or target destruction. The old shortlist's moving-pillar fit remains unverified.

### Projectile mode does raycast, but from the supplied origin

`RequestFireHook` forwards client-supplied `origin` and `direction` to `HookProjectile.fireProjectile`. The reviewed path contains no character-proximity check for origin, no robust finite/type/zero-vector checks for those vectors, and no complete server-owned eligibility check before attachment. Type annotations do not supply those runtime checks.

The projectile raycast and maximum-range measurement start from that supplied origin. On hit, the callback goes to `doAttach`, which does not independently re-check the actual arm-to-hit range against `MaxRange`. Therefore **a server raycast exists, but is not by itself a complete authoritative validation**. The correct future design starts with server-owned origin/eligibility and validates the result against the intended mechanic, not with trust in whichever client data happens to reach the raycaster.

### Cost is not a request limiter

Gas is tracked server-side, but the request handlers have no explicit per-player request cooldown/in-flight generation policy in this snapshot. Local boost debounce is not a server rate limit. `SetSwingForce` clamps its input; `SetReelForce` stores it and the later update clamps its range. Neither pattern is complete type/finite-value validation at the RPC boundary.

A same-side projectile uses a shared cancellation boolean. A new fire resets that boolean rather than giving each request a distinct lifetime identity. Review overlapping fire/release/new-fire callbacks, including whether a stale request can attach after a newer intent. No race was reproduced here.

## Character-state and lifetime conflicts

These matter more for SOP than the demo's visual polish:

- **Ragdoll ownership:** attachment disables Ragdoll, FallingDown and Physics states and forces recovery behavior. Normal release sets those states true rather than restoring the previous enabled-state values. That can disagree with another system's stun/ragdoll policy. Do not combine it blindly with the separately collected ragdoll reference or override enforced combat disable.
- **Void path is not full release:** below `VoidFloorY`, the simulation path releases hook data and disconnects two simulation loops, but does not use the complete normal-release cleanup path to remove every mover/force/state reference. Gas regeneration checks that `playerHooks[userId]` is absent; that table entry is not removed in the reviewed void branch. Investigate stuck state and cleanup in an approved test, not in live SOP.
- **Player removal differs from normal release:** it clears hooks and the primary simulation connection/mover, but the reviewed branch does not explicitly disconnect the extra PostSimulation/ragdoll-prevention connections or mirror all gravity/state cleanup. This is a source-path omission, not a measured leak report.
- **Death/respawn/round reset:** the reviewed HookService has no complete character-generation ownership policy. Its own demo has separate round/spawn services, which are not an acceptable replacement for SOP's locked systems. A future adaptation must bind all outstanding requests/constraints/forces to the current character and intended round without importing the demo lifecycle.
- **Target loss and vector degeneracy:** physics/visual code repeatedly reads target attachments and normalizes differences/cross-products. Destruction, coincident anchors, vertical alignment and opposing dual hooks need explicit tests and guards. Do not call the physics robust from reading only the happy path.

## Input and visual scope

The checked HookController binds keyboard Q/E/A/D/S/Space and uses mouse-screen rays. Its ContextActionService Space binding does not create a touch button and uses high priority while hooked. No complete touch/gamepad interaction design was found in that controller. A generic mobile support claim would be wrong.

Hook rope/projectile visuals in the reviewed server modules are ordinary Parts with collision/query/touch disabled. That is useful part-built reference, not permission to enable the unrelated speed-VFX controller or introduce new asset IDs. Keep existing art direction and input/aiming style. Do not copy the demo HUD, controls or motion values into current SOP by default.

Developer tuning is guarded by `RunService:IsStudio()` and the bootstrap also loads it only in Studio, but the source contains HTTP/MessagingService behavior. It is unnecessary for a gameplay reference. No developer server, network endpoint or package was started. Omit that workflow from a future minimal trial rather than accidentally importing a whole toolchain.

## What would make a small future trial worth proposing

Only after Tab verifies a current grapple/traversal need:

1. Compare against the current implementation. If an existing item already solves the problem, keep this as reading material.
2. Select one pattern: local-space moving anchor, rope length update or a specific force calculation. Name exactly which current owner/system would host it. Do not copy startup/demo round/spawn/UI code.
3. Define server-owned origin/eligibility, approved anchors, finite bounded inputs, request cooldown/generation identity and character/round cancellation before touching physics.
4. Preserve prior humanoid state and one cleanup path for normal release, water elimination, death, target removal, player departure, reset and denied requests.
5. Test touch/gamepad separately if needed; mobile performance and the current aiming style are not optional afterthoughts.
6. Trial only under a separately approved scope with rollback. No locked system, real data, purchase logic, odds/roll screen or new asset upload is authorized here.

Suggested later cases: moving/rotating anchor, destroyed target, water/void elimination, respawn with projectile in flight, dual-hook cancellation, rapid denied requests, malformed/zero/non-finite vectors, zero-distance/vertical/opposing anchors, low/high frame rates, input focus changes and repeated cleanup cycles. These cases are **not completed tests**.

Source guidance: https://create.roblox.com/docs/scripting/security/client-server-boundary and https://create.roblox.com/docs/physics/network-ownership . No network-ownership guarantees or anti-cheat outcome were demonstrated by this review.
