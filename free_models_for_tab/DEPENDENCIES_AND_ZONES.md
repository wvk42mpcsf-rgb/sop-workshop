# Dependencies, cleanup and zone mechanics

> **FOR TAB:** Source companion and partial review, 2026-11-08. No packages were installed, run or tested in Roblox. Current-build applicability is still your check. No new asset uploads or game edits are approved by this document.

## What this adds

[SIGNAL_TROVE_SOURCE.zip](1-SIGNAL_TROVE_SOURCE.zip) contains unchanged Signal and Trove source revisions, original complete upstream archives, MIT licenses and provenance. This closes a **reading-material gap**, not a finished installation gap: the existing ragdoll reference declares these versions but did not include their source. Package hierarchy, registry artifact equivalence and runtime behavior remain unverified.

The region-mechanic review below is a distinct option, not another projectile system. ZonePlus was inspected locally but **is not included in this ZIP** because the precise ancestry of its modified embedded Janitor copy remains unresolved. Do not confuse inspection with redistribution clearance.

## Exact source revisions

- Signal: `sleitnick/signal@2.0.3`, source revision `c6bf817268fccc9be02a2d677d8a16ff4c4ef53c`. Source: https://github.com/Sleitnick/RbxUtil . Full 432-line runtime module read. Upstream stravant and Stephen Leitnick credits retained.
- Trove: `sleitnick/trove@1.8.0`, source revision `d796d91231b526f56410c0aa1eb5f227b76ed7ae`. Same upstream repository. Full 787-line runtime module read, including cleanup dispatch and lifecycle methods.
- Ragdoll metadata checked: https://github.com/LeoStormer/ragdoll-system . Its `wally.toml` and `wally.lock` at `2c585537460d4457d5eee49966cc904f3748b44a` request those two versions, without further dependencies in that lockfile.

Both extracted runtime modules have no external `require` calls. That does not make them standalone ordinary Lua: they use Roblox/Luau facilities. No imported module, upstream test, package manager or build script was executed. The full archives contain many unrelated modules and tests that were not reviewed. These are **source revisions whose metadata matches the version**, not proof of the exact Wally release bytes. Preserve the layout expected by the consuming package; copying two files into an arbitrary folder is not an installation plan.

## What the source actually does

### Trove: explicit effect ownership

Trove tracks objects and cleans them later. It can disconnect connections, destroy instances, cancel threads, invoke cleanup methods and stop render bindings. `Remove` cleans an object; `Pop` removes tracking **without** cleanup. They are not interchangeable. `Destroy` aliases `Clean`.

The useful SOP pattern is one owner for a temporary item effect, with separate character and round lifetimes. If an effect owns a connection or temporary instance, that owner must know when to discard it. This does not claim SOP currently leaks or needs a new cleanup library. Compare with whatever Tab already uses and avoid adding a second cleanup convention just for style.

Two source-specific traps worth reading:

1. **Do not rely on cleanup ordering.** `Clean` documents no guaranteed order. Function cleanups are launched with `task.spawn`, so do not assume they finish before every other object is cleaned. A custom cleanup method that throws is not protected by a surrounding `pcall` in that loop; it can interrupt later cleanup and leave `_cleaning` set. This is a source observation, not a reproduced SOP failure.
2. **Comments and behavior disagree for attachment.** The `AttachToInstance` comment describes removal from the hierarchy; this snapshot actually subscribes to `instance.Destroying`. A mere reparent-to-nil should not be assumed to clean the Trove. Later tests must cover destruction AND temporary reparenting. Do not fix or replace current game cleanup from this note alone.

For later trials, test double-clean, an exception in one custom cleanup, cancellation during a callback, character replacement, round reset and repeated equip/unequip. Measure references and callbacks across multiple cycles. No benchmark or leak-free claim is made.

### Signal: local event plumbing, not networking

Signal dispatches local callbacks. It does not create RemoteEvents or make client claims trustworthy. `Fire` schedules handlers using `task.spawn`; `FireDeferred` defers them. `Once` disconnects before calling its handler. `Wrap` attaches to an existing RBXScriptSignal and must be destroyed to release that proxy connection.

The source tracks waiting coroutines and `DisconnectAll` cancels suspended waiters. Reset code must not assume `Wait()` will always return normally when its signal is destroyed. Already-running handler work also needs an explicit lifetime policy; disconnecting an event is not a universal cancellation token.

Possible use: decouple confirmed item feedback from camera/sound consumers, only if current code has a real coupling problem. Do not replace native signals or an existing signal library everywhere. Later checks: disconnect during fire, repeated Once, reset during Wait, handler yield/error and cleanup of wrapped signals. None was run here.

### Ragdoll remains high risk

Including these source files **does not fix** the existing ragdoll server driver's client-requested recovery concern, server-owned stun timing, RunContext trap or package hierarchy. Read [MORE_FOR_TAB.md](MORE_FOR_TAB.md). No change was made to that upstream code. Keep the existing server in charge of knockdown eligibility and recovery, and do not touch locked systems, real player data or approved rigs.

## Distinct mechanics route: region-based item effects

ZonePlus source and docs:
- https://github.com/1ForeverHD/ZonePlus
- https://1foreverhd.github.io/ZonePlus/
- https://github.com/1ForeverHD/ZonePlus/blob/main/LICENSE

Checked source revision `3bb4bdb5eb0bfef5f3dfa59b40dcd103f850c788`, package version `3.2.0`. Read constructors, region update, collision checks, tracking/untracking, relocation and destruction in `src/Zone/init.lua`; controller setup/heartbeat registration and CollectiveWorldModel; inspected bundled Signal/Janitor headers. Other query/tracker branches and all geometry edge cases remain unaudited. No runtime test.

It offers player/item enter/exit checks over spatial zones. The controller coordinates polling by trigger type; it is **not literally polling-free**, despite the shorthand in the earlier pointer list. `HttpService` in the inspected constructor generates zone IDs, which is not itself an outbound network request. It creates a shared module reference in ReplicatedStorage when initialized, so requiring it is not an inert preview.

Source-level compatibility traps:
- Zone parts are required to use the Default collision group in this snapshot. Do not change existing pillar collision groups just to satisfy it.
- `autoUpdate` observes Size and Position. Pure rotation-in-place is not explicitly watched in that property list. A moving/rotating-zone trial needs a real test, not an assumption.
- `relocate()` reparents its container into a WorldModel; it does not clone it. Do not point it at game-owned live geometry or protected platforms.
- Its own modified Janitor and Signal are internal implementation dependencies. Do not substitute the new Trove/Signal copies into it blindly. Top-level MIT plus supplementary notices alone does not settle every modified copy's exact ancestry.

**Conditional SOP opportunities, not a feature request:** an existing approved item could have a clearly telegraphed area of influence; a safe practice area could show enter/exit feedback. Check the current game's item roster and owner rejects first. No new reward, economy, damage or invulnerability rule is implied. A simple native spatial query may be less work than adding ZonePlus for one box.

Before any later implementation, define the server's eligibility checks, whether center or whole-body overlap counts, what happens at boundaries, and how overlapping areas combine. Server-owned gameplay must not accept client-entered/exited claims as proof. Test teleport, respawn inside a zone, fast crossing, moving/rotating geometry, streaming differences, death, round reset, duplicate enter events and low-end phone cost. Do not replace locked RoundSystem/PillarCollapse or infer they are broken.

## Rights and source notes

Signal/Trove: original RbxUtil MIT license copied at each revision. Signal's stravant attribution remains in its unchanged header. Source docs are API reference, not a runtime warranty:
- https://sleitnick.github.io/RbxUtil/api/Trove/
- https://sleitnick.github.io/RbxUtil/api/Signal/
- https://github.com/stravant/goodsignal
- https://github.com/howmanysmall/Janitor

ZonePlus is currently a **review-only pointer in this library**, not a delivered source package. The checked top-level license is MIT (Ben Horton); the embedded Janitor credits Validark, pobammer, OverHash and Elttob. Exact ancestry/notice tracing remains open, so its locally inspected source was omitted from the shipped ZIP. This avoids claiming that the top-level label settles every bundled contributor's rights.

Server-boundary guidance: https://create.roblox.com/docs/scripting/security/client-server-boundary . Static reading does not prove security, performance, correctness or SOP compatibility.
