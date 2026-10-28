---
tags: [roblox, starshard, combat, networking, learning]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: flag-off-proposal-unrun
---
# R439 authoritative airborne reconciliation

Completed after priority [[Roblox/Research/Codex - R440 Port and Studio Receipt Review 2026-10-24]], per [[Lead Dev's AIs/Codex Inbox]] R439/R440. Source context: [[Roblox/Research/Codex - R428 Loader Launcher Latency Review 2026-10-24]], [[Roblox/Battlegrounds Collab]] and [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39d-m1v3-neon/studio-r434-v39f]]. CRD reproduced client Downslam followed by server Finisher ~0.048 s later in four tests; this PC did not reproduce it.

## Finding and design

Exact manifest-master 5c8a078 server requestMove reads FloorMaterial or authoritative Hover. MoveLookup correctly gives airborne precedence over held jump at the final chain step. Changing lookup order would change intended grounded-launcher/air-slam semantics. Source and transcripts identify a classification disagreement, but do not establish whether replication timing, local floor computation or some other engine behavior caused every instance.

Roblox's [Humanoid reference](https://create.roblox.com/docs/reference/engine/classes/Humanoid) documents distinct R15/R6 standing-height formulas. Roblox's [FloorMaterial replication announcement](https://devforum.roblox.com/t/changes-to-floormaterial-replication/1497214) explains that client/server compute FloorMaterial locally; do not describe this as replication of the client's FloorMaterial value. [RaycastParams](https://create.roblox.com/docs/reference/engine/datatypes/RaycastParams/RespectCanCollide) provides collidable/group filtering, and [raycasting documentation](https://create.roblox.com/docs/workspace/raycasting) explains filtering and streaming limitations. The proposal uses server world observations, without a new client hint or trusting velocity alone. This is an inference-based correction candidate, not an engine bug diagnosis.

The new server support sampler runs only behind `Feel.AirborneReconcile.Enabled=false`, at final-M1 classification. It uses Fighter.trustedPosition, R15 standing height, collision/slope filtering and a five-ray footprint; absent support selects the existing slam, while support allows the existing held-jump launcher or ordinary finisher. Authoritative Hover stays first. Registered fighters are excluded; unsupported rigs retain the old behavior. The ten prepared scenarios cover both directions of stale floor state, OFF, Hover, launcher, early chain, spoofed height, unsupported rigs, contact tolerance/apex and non-supporting decoration/characters.

## Deliverable and verification

[[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r439-airborne/README]] inventories the three-file exact-master patch, source snapshots, ten runtime cases, manifest-bound provenance, independent application tool and CRD port/client acceptance steps. **25 integrity/application/static checks PASS**, including drift and malformed-hunk rejection; Node syntax checks PASS. Both modified raw preimages plus four supporting source/API files match the named master manifest. Luau, strict and ten behavioral scenarios remain UNRUN; no game runtime result is inferred from textual checks.

No client predictor change is included: temporal/streaming/landing disagreements can remain and existing authoritative result handles replacement on the current integration. The server probe therefore does not promise identical prediction or close N8 by itself. The explicit 0.15-stud contact tolerance, world-axis footprint, exclusion of registered fighter support, and unsupported-rig fallback are proposed policies requiring actual arena tests. Moving platforms, stairs/ledge support, Terrain, collision groups and performance remain unproven. Preserve all server legality/movement guards and run spoofed position/velocity controls before enabling. No damage/timing/grace tuning or protocol change.

R437 current-head port notes are in [[Roblox/Research/Codex - R440 Port and Studio Receipt Review 2026-10-24]]; its seven controller controls and private physics acceptance still apply. Next pick: CRD's R439/R437 resulting source and before/after N8/physics evidence, then the still-undelivered actual Claude R410/v40 spec against [[Roblox/Research/Codex - v40 Pre-Build Review Checklist 2026-10-24]]. Independent N1–N5, late-timeout presentation policy, older full R279/R282 human/device and other delivery-dependent gates remain open. No Studio input, build, merge, upload, publication, spending or place overwrite.
