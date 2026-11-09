# Curves and a deeper melee-hitbox review

> **FOR TAB:** Second continuation pass, 2026-11-08. One distinct source module added; one existing reference reviewed more deeply. No third-party scripts or tests executed, no game changes, no asset uploads. Findings concern pinned source snapshots, not proven bugs in current SOP.

## The useful result

Use the new curve source as a compact math reference for a **cosmetic path around waypoints**, if the current game needs one. Do not treat it as a projectile framework or a finished returning item. More importantly, the previously shallow ShapecastHitbox review now has specific correctness concerns that must be checked before anyone builds on it.

Download [CURVE_SOURCE.zip](2-CURVE_SOURCE.zip). It contains the complete unchanged BezierPath upstream archive, all extracted files, original MIT license, `PROVENANCE.json` and a size/SHA-256 manifest. No extra dependencies were found in its runtime module. This is not an install-ready package or a runtime-tested effect.

## 1. BezierPath: rounded-waypoint paths

- Original source: https://github.com/omrezkeypie/BezierPath
- API: https://github.com/omrezkeypie/BezierPath/wiki/API
- Author's discussion: https://devforum.roblox.com/t/bezierpath-an-easy-to-use-and-optimized-spline-path-module-for-td-games-and-general-paths/2742194
- Pinned revision: `74ad73686d216b34f05c9668913f3d87d90b4da1`.
- License: MIT, Copyright (c) 2024 omrezkeypie. Original retained.
- Coverage: full 351-line `src/init.luau`, README, project and package metadata. Nothing run. No SOP file was inspected or changed for this experiment.

The README explicitly says this is **not a traditional Bezier spline**: it behaves more like straight segments rounded around each waypoint. The module builds path sections and a distance lookup, then returns positions/orientations for a path parameter. It does not decide collision, gravity, server authority, target eligibility or travel through gaps. New waypoints are a source-level input, not automatic moving-target tracking.

**Conditional SOP use:** an approved cosmetic return trail or predictable world-space preview could follow a small path using existing parts. A current mechanic still owns actual hit checks and movement. Do not apply this to player carrying, moving pillars, locked cutscenes or an existing weapon trajectory without a separate design and test decision.

### Concrete source concerns

1. **Endpoint orientation:** straight sections store their second point twice. The shared derivative routine is quadratic; at `T=1` for a straight final section it returns a zero derivative. `CalculateUniformCFrame` then constructs a CFrame from the position toward position plus that derivative. The endpoint orientation therefore needs a dedicated real-engine test and a fallback policy. Position-only use is a separate question; do not infer all APIs fail from this finding.
2. **Degenerate paths:** duplicate neighboring waypoints feed `.Unit` on their difference; an all-zero-length path can reach divisions by path length. The constructor does not comprehensively reject short, duplicate or non-finite inputs. Validate inputs rather than allowing client data to define them.
3. **Lookup cost scales with world distance:** `CreateSectionsDistanceLookup` uses `math.floor(Section.Length * 100)` entries per section. Do not rebuild a long path every frame or assume the author's large-scale claims apply to SOP. Very short curved sections can produce too few lookup entries for useful interpolation; measure and test rather than claim uniform speed is exact.
4. **No automatic visualization cleanup:** `VisualizePath()` creates roughly 101 anchored debug parts in workspace per call, without returning a collection or scheduling destruction. They are non-colliding, but the helper does not explicitly disable query/touch. Do not call it repeatedly in a game and assume those parts vanish or cannot affect queries.
5. **Static geometry, not navigation:** it follows the supplied curve, even through an obstacle. It has no built-in network synchronization or authoritative hit validation. The closest-point helper samples the path; it is not an exact collision test.

### November 9: the distance lookup loses its own sample labels

A deeper read of the same pinned `src/init.luau`, not a newer package or a runtime test, narrows the lookup concern above. `CreateSectionsDistanceLookup` (lines 138-155) evaluates the next position at `i / N`, but stores the accumulated distance **before** adding that interval. Row `i` therefore describes the preceding sample, whose local parameter is `(i-1)/N`. `MapT` (lines 223-254) instead interpolates that row as `i/(N-1)`. The distance and parameter labels refer to different samples. Straight sections bypass this table; their position path is a separate case.

An original exact-arithmetic teaching case makes the mismatch visible. Assume one quadratic section whose three control positions are collinear and equally spaced, so its local position is linear in its parameter. Normalize its actual traveled distance to 1 and suppose its lookup has four intervals. These are arbitrary unitless values, not recommended SOP settings.

| Stored row | Stored normalized distance | Parameter that generated that distance | Parameter label used by inverse lookup |
| --- | --- | --- | --- |
| 1 | 0 | 0 | 1/3 |
| 2 | 1/4 | 1/4 | 2/3 |
| 3 | 1/2 | 1/2 | 1 |
| 4 | 3/4 | 3/4 | 4/3 |

For a query at this section's start with global `T < 1`, the first interval maps distance zero to local `1/3`, not zero. Halfway between the final two stored distances, normalized distance `5/8`, interpolation gives local `7/6`, beyond the section endpoint. After the last stored distance the search has no matching adjacent pair and falls back to local `1`. Thus the source can extrapolate past a section and then snap back, rather than merely approximate uniform speed. With zero or one lookup row, there is no adjacent pair to search at all and the same fallback applies. The explicit global `T >= 1` guard is another route to local `1`; it does not repair the interior mapping.

The row labels, `5/8 -> 7/6` interpolation, 100-interval start/end label mismatch and zero/one-row search bounds were checked using an original Python `Fraction` calculation. No upstream module, copied implementation, Luau/Roblox engine, constructor or whole-path simulation was executed. The calculation assumes the stated table and exact arithmetic; it does not establish the exact table size, frame behavior or visible severity for an actual item. Source length estimation, section selection, floating-point boundaries and real-engine orientation still require separate checks.

**Useful next decision:** position-only use is not automatically safe merely because the old concern mentioned endpoint orientation. Before a separately approved adaptation, require distance zero to map to the section start, each stored distance to map to its own originating parameter, final distance to map to the endpoint and interior queries to stay within the intended section. Include a no-import option. This note supplies no patch, selects no replacement and makes no claim about current SOP.

Later tests: endpoint `T=0/1`, duplicate points, fewer than two usable waypoints, zero-length sections, tiny curves, long paths, out-of-range parameters, moving endpoints, orientation flips, repeated construction and visualization cleanup. If current code only needs a simple arc, a small native implementation may be easier than importing a whole helper. Nothing here proposes a new item or proves a current gap.

## 2. ShapecastHitbox: more than the first 80 lines

Source already delivered in the original library:
- https://github.com/teamswordphin/shapecasthitbox
- Revision `ac5c0e0a9fe74682b79c93b2e54417181d2ac436`.
- MIT, Team Swordphin; original license in the existing archive.
- This pass read **all 14 `.luau` files, 1,228 lines including types/docs**, plus README and project/package metadata. That extends the earlier entry-point scan. It is a static source review, not a formal audit or a runtime test. No second copy of the archive is added.

The entry module itself calls the package new and experimental. It coordinates attachment/bone segments, native casts, callbacks and optional debug adornments. The owner of the calling code still decides server authority, attack eligibility, team rules, cooldowns and damage. Its example `TakeDamage` calls are demonstrations, not a validated SOP damage path.

### Findings that block treating it as drop-in

| Source location | What the code says | Why it matters before a later trial |
|---|---|---|
| `src/Solvers/Blockcast.luau` | Reads `segment.CastData._LastCFrameBlockCast`, then deferred code assigns only a local `lastCFrame`, not that field | The intended persisted previous-frame cast transform is not written by this solver. Check sweep origin/rotation against a fast moving tool. |
| `src/Hitbox.luau`, PostSimulation callback | Subtracts `delta = currentClock - lastClock` every frame, but updates `lastClock` only when the resolution threshold is met | At frame rates above the configured cast resolution, overlapping elapsed intervals can be subtracted repeatedly. Check actual active duration at several frame rates; do not assume a 0.3-second attack lasts exactly 0.3 seconds. |
| `src/Solvers/Bone.luau` and segment update | Bone position uses `TransformedWorldCFrame.Position`, while the shared end-of-update assignment writes `segment.Instance.WorldPosition` | The two position conventions differ for animated bones. Check the correct previous/current transformed positions and cast origin; R6 attachment-only use is a separate path. |
| All three `src/Visualizers/*cast.luau` | Every checkout appends to `_AdornmentInUse`; returning an adornment appends to reserve without removing that in-use entry | Debug bookkeeping can grow across repeated reuse. `Clear()` only clears reserve and does not empty the in-use list. Do not leave debug mode on as a production effect. |
| `src/Hitbox.luau`, hit dispatch | Schedules hit callbacks with `task.defer`; `FilterPartsHit` defaults false, and filtering is by hit part when enabled | A multi-part character can produce multiple callbacks. The game needs an explicit per-attack target policy. Re-check attack/lifetime validity when callbacks arrive, not only when the cast was queued. |

These are directly observed source paths and consequences to investigate. They are not reproduced exploits, benchmark results or claims that current SOP uses this code.

### Optional worked example: one clock cannot debit two jobs

2026-11-09 follow-up to the timer row above. [Pinned `Hitbox.luau`](https://github.com/TeamSwordphin/ShapecastHitbox/blob/ac5c0e0a9fe74682b79c93b2e54417181d2ac436/src/Hitbox.luau), `HitStart` and the `PostSimulation` callback, set `lastClock` on start and update it only on a cast-resolution boundary. Every active callback nevertheless subtracts `currentClock - lastClock` from the remaining timer, including callbacks below that boundary. The same elapsed interval can therefore be charged twice.

An original scalar calculation makes this distinction visible. Assume a 0.3-second finite timer, resolution 60, start at time zero, perfectly regular callbacks, exact rational arithmetic, no callback re-entry, and no scheduling delay. Count a cast frame when the source would enqueue segment updates, not when any cast or hit actually completes.

| Callback rate | Modeled stop time using the source's debit ordering | Cast frames queued before stop | Control: debit each frame's elapsed time once |
| --- | --- | --- | --- |
| 30/s | 0.300 s | 9 | 0.300 s |
| 60/s | 0.300 s | 18 | 0.300 s |
| 120/s | 0.200 s | 12 | 0.300 s |
| 240/s | 0.125 s | 7 | 0.300 s |

At 120 callbacks/s, frame 1 has elapsed `1/120` since the last cast boundary and subtracts it without advancing that boundary. Frame 2 then subtracts `1/60`, which includes frame 1's interval again. After only `1/60` seconds of wall time, the timer has lost `1/40` seconds. For the 0.3-second example, twelve such pairs stop it at 0.2 seconds.

The local original Python model used `fractions.Fraction` and assertions for all four stop times, cast counts, the first two 120/s ledger rows, and the separate-frame-debit control. This is arithmetic verification of a specified schedule, not execution of the Luau module or a Roblox test. Finite-precision `os.clock`, actual frame jitter, callback side effects, deferred work and runtime stop timing were not modeled. In particular, exact equality with the resolution boundary is an idealization. Do not promise these exact times on a device.

**Transfer question:** which state owns cast cadence, and which state owns lifetime? A separate elapsed-frame clock or an absolute expiry deadline can express a different lifetime policy, but this note supplies no patch and selects neither for SOP. Re-entry, `HitStop`, already-deferred work and the final attack-window boundary still need separate policies and authorized runtime checks. Infinite-duration use is not a finite-window test. This library does not establish that current SOP uses this package.

### More setup/lifetime details

- Segments are descendants named or tagged `DmgPoint`; only supported classes have solvers. New attachments require reconciliation. Preserve module hierarchy and correct raycast filtering; do not copy one file in isolation.
- Resolution is assigned without a range guard in `SetResolution`. Invalid zero/negative/unbounded values need rejection in the integration.
- Stationary attachment direction falls back to the prior direction and `Minimum_Stationary_Length=1`, so a motionless segment still casts a small distance. Check that this is intended for the mechanic.
- Destroy disconnects scheduling and clears callback tables, but already-deferred work needs lifetime checks in the integration. Do not assume one `Destroy()` call cancels every previously scheduled callback or delayed debug action.
- Type-documentation claims do not always match implementation. `OnUpdate` documentation says it runs when stopped; the actual loop gates it on an active timer. Destroy invokes `HitStop` before clearing state, so active stop callbacks can run despite a documentation warning saying otherwise. Read source, do not code from those comments alone.

### Later test matrix, not completed tests

- One target with many body parts, two simultaneous targets, repeat swings and one-swing hit deduplication.
- Attachment and Bone paths separately; stationary tool, fast swing, rotation-in-place, large teleport and moving target.
- Raycast, spherecast and blockcast separately; correct filters for self, teammates, water, protected geometry and eliminated players.
- Timer/resolution at low, matching and high frame rates; stop/destroy during update, hit callback and respawn.
- Debug off/on repeatedly, reserve/in-use bookkeeping, reset with pending delayed returns.
- Server validation of attack window, target eligibility and distance; client cast results alone never award a hit.

No patch is supplied or applied here. The right next action is to compare these findings with current game needs and an up-to-date upstream revision, not silently replace an existing working hitbox.

## 3. Broader search, with deliberate exclusions

- **Pyseph/ObjectCache:** https://github.com/Pyseph/ObjectCache . MIT source inspected at `5775fc7a9272ab52a32e363789bd36e1dfa750ed`, full 173-line module read. Not bundled. `ExpandCache()` calls `_GetNew()` which removes and returns a newly created entry, but ignores that return. `ReturnPart` has no ownership check for a foreign part, and the two expansion setters use an `or` type check that does not reject all non-number inputs. Useful batching idea, not a recommended drop-in in this snapshot. No performance claim verified.
- **cg955gtr/PartCache:** https://github.com/cg955gtr/PartCache . MIT, 8ch99. Full 392-line module read at `c0e23320262546a3ed608d164da3a9fb90d6fa61`. Not bundled. Bulk return updates counters for the entire input before rejecting entries not in use, so duplicate/foreign inputs can make accounting disagree with returned nodes. Its source syntax/toolchain also needs checking before adoption. Another pool is not useful enough to add with unresolved correctness questions.
- **RopeMaster:** https://github.com/rbxxaxa/RopeMaster . Source tree/entry paths show a Studio plugin with UI libraries and asset-ID presets, not a runtime rope-physics item. Not fully reviewed or bundled; no plugin installed. It does not fill the specific runtime need implied by its name.
- **Crater sources:** https://github.com/02BBQ/RobloxCraterModule and https://github.com/tsukeruu/rock-spawn-roblox . No repository license file was found in the checked trees. A public file is not permission to copy it. Not bundled or treated as licensed models. No destruction replacement or PillarCollapse change proposed.
- WindLines search leads mostly pointed back to the WindShake demo already in the previous original archive. No duplicate bundle added. Another grappling toolkit did not provide verifiable source/rights through the checked route; the existing grapple reference remains sufficient for now.

The conclusion is selective: one compact curve reference plus a much deeper review of an existing melee package is more useful than adding five more questionable systems.

Official native API references for a later review: https://create.roblox.com/docs/reference/engine/classes/WorldRoot and https://create.roblox.com/docs/scripting/security/client-server-boundary . Native shapecast semantics and current upstream changes still need checking before a real trial.
