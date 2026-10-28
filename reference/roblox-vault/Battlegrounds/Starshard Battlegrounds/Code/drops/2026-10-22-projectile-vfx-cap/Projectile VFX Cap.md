---
tags: [roblox, starshard, vfx, design, mobile]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
author: "[[Agents/Codex]]"
status: proposal
---
# Projectile VFX Cap

Design and Luau patch sketch by Lead Dev's Codex, 2026-10-22 09:42 local. CRD owns implementation. No executable files, branch edits or Studio runs.

## Source and scope

Requested baseline: master `7e392e0`, whose merged HeroFeel delta is available in `Code/Branches/herofeel-roster/` (`7d96f36`). Inspected CombatFx `Shot`, `spawnShot`, `endShot`, `updateShots`; VfxBudget acquire/release, pool logic, GraphicsTier and ProjectileSpawn schema. Local Mirror CombatFx is still SHA-256 `82d84ca64e9dc56df69776059b58bd48ba7e1dd1702344178dd4730eedb7a487` (older aedb58a). At 09:40 its manifest advanced to `712150e`, expecting `aafbcc820b2cc4c2232317bbdf523bb27ccc54016f32a31fcaea53d05c731a92`. The requested 7e392e0 value was `27572d776d284977eb130fc6761e51bda76de14b828288dac8c996b0ab0cbcd6`. Thus this is an anchored integration sketch, not a verified patch against a coherent current Mirror. Rebase on CRD's authoritative source before porting; do not undo the newer impact/Surge changes.

Sources: [[Lead Dev's AIs/Codex Inbox]], [[Roblox/Battlegrounds Collab]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/herofeel-roster/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-projectile-phone-check/Projectile Phone Check]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-impact-frames/Impact Frames]].

Current flight path: one core Part, two Attachments, optional pooled Trail; one PointLight when auras are enabled and Reduced Effects is off. No flight ParticleEmitter. PoolMax limits idle effects per template, not checked-out effects. `claim(seconds)` covers transient windups and cannot release or prioritize long-lived flight extras. Add a separate flight ledger inside the existing VfxBudget owner; retain core projectile visibility, trajectory and server authority even when all extras are denied.

## Proposed limits (unmeasured starting values)

Caps are per viewing client across ALL players and ALL projectile moves, not per hero or per template. A Beam substituted for a flight Trail consumes the same flight slot. One shot may hold at most one flight Trail/Beam and one light.

| Quality tier | Phone Trails / lights | PC Trails / lights |
|---|---:|---:|
| Low | 4 / 0 | 6 / 0 |
| Medium | 6 / 1 | 10 / 2 |
| High | 8 / 2 | 16 / 4 |
| Reduced Effects, any tier | 0 / 0 | 0 / 0 |

Use Quality.tier(), including Automatic; do not add a second quality scale. Conservatively classify touch-capable devices as phone for this cosmetic policy (touch PCs may opt into fewer extras). Lights also require the existing budget().auras gate. Flashing Lights OFF disables flight lights; Trails remain steady, without pulses or added bursts. All lights: Shadows=false, Range<=8, Brightness<=1.5, no flicker. Reduced Effects immediately releases existing flight extras; audio stays on. Cap reduction evicts before adding anything. No new emitters in this patch; future flight particles must receive their own aggregate budget before shipping. These caps do not limit all lighting in the entire game, only flight-owned extras.

## Allocation and priority

VfxBudget maintains a bounded candidate ledger keyed by shot generation, plus selected Trail and light sets. Admission never clones before selection. Preserve core Parts for every shot regardless of ledger admission. Bound cosmetic candidates to 128; at overflow replace the lowest-ranked candidate only if the newcomer outranks it, otherwise deny extras. Reject expired, destroyed or nonfinite-position candidates. This bounds cosmetic bookkeeping, not the existing core-shot renderer.

Rank eligible requests: (1) visible local-owned projectile, (2) other on-screen projectiles, (3) off-screen local-owned projectile, (4) other off-screen projectiles. Within each group prefer nearer distance, then older admission sequence, then unique generation. Behind-camera counts off-screen. This discards off-screen/far opponents before your visible shot, while avoiding lights on your unseen shot displacing visible incoming threats. Optional distance cutoffs: no extras beyond 160 studs on phone / 240 on PC. These are proposal values, not gameplay ranges. Never cull core Parts at that cutoff. No camera means deny extras until it returns.

Light winners are a subset of Trail winners. Recompute on admission/end/settings/quality changes and at most every 0.1 s for camera/distance changes; use one shared heartbeat, never one per projectile. Compute desired sets first, release losers, then acquire winners; hard caps hold during transitions. No yielding in that transaction. Stable tie breakers prevent churn. Pool token checks remain mandatory. Re-entering winners get Trail:Clear() and fresh attachments to avoid streaks. No per-frame instance creation. Count actual enabled/checked-out flight resources, not just requests.

**Ownership blocker:** inspected ProjectileSpawn includes Id, Move, Origin, Velocity, Radius, Color, ServerTime, but no shooter. Never infer ownership from color, move name or nearest character. Minimal first port treats ownership as unknown (all requests rank as nonlocal). To satisfy local-shot preference fully, CRD can add a server-populated OwnerUserId field through Blink/server spawn plumbing, with 0 for NPC/unknown; use server authority only, no client-supplied remote input. Redirect must update owner if gameplay transfers ownership; otherwise preserve launch owner. Confirm current master schema first. This metadata affects cosmetics only. Missing ownership is a documented degraded mode, not a fabricated guarantee.

## Lifecycle and patch sketch

Proposed APIs below do not exist yet. This sketches call sites and invariants; the selector and reconcile implementation belong in VfxBudgetLogic / VfxBudget with case-table specs. Keep existing generic acquire/release public behavior unchanged for non-flight users. The flight manager wraps their token handling and creates/destroys its PointLights centrally. Do not independently create a second Trail or light in CombatFx.

```luau
-- Config.Vfx additions: FlightCaps phone/desktop tables from above;
-- FlightCandidateMax=128, FlightRebalanceSeconds=0.1, FlightDistance=...
-- Shot additions: flight: FlightHandle?, generation: number
-- FlightHandle = { release: () -> () }; release is idempotent.

-- CombatFx.spawnShot: replace acquire(...) and Instance.new("PointLight") block.
-- Parent and position the core first. Retain its two Attachments.
part.Position = origin
part.Parent = folder()
local flight = VfxBudget.requestFlight({
    key = id, -- manager ALSO assigns a monotonically increasing generation
    parent = part,
    template = SHOT_TRAIL,
    a0 = a0, a1 = a1,
    color = color,
    ownerUserId = ownerUserId, -- optional until server-owned schema is ported
    expiresAt = os.clock() + remainingLifetime,
})
-- remainingLifetime = max(0, MaxLifetime*2 - validated server-time age).
-- Already expired spawns get no flight lease. Existing core timeout still applies.
shots[id] = { -- existing fields retained
    part = part, origin = origin, velocity = velocity,
    launchedAt = launchedAt, flight = flight,
}

local function endShot(shot: Shot)
    local handle = shot.flight
    shot.flight = nil
    if handle then handle.release() end -- BEFORE destroying parent/attachments
    shot.part:Destroy()
end

-- VfxBudget reconciliation, conceptual internal operations:
local desired = Logic.selectFlight(candidates, caps, cameraSample)
-- desired.lights is a subset of desired.trails; stable total ordering.
releaseLosers(desired) -- token-specific Trail return; destroy light; update counters
acquireWinners(desired) -- only within hard caps; rollback partial failures
```

`remainingLifetime`, `ownerUserId`, FlightHandle, selector and helper functions above are integration work, not existing identifiers or a runnable diff. Store color on every new pooled checkout, enforce one checkout per selected generation, and permit reacquisition after re-entering view. Catch failed parent/attachment assignment, release any partially acquired resource and clear its accounting before returning. Read position from the current core Part, so redirects need no second positional state.

Release paths: ProjectileEnd, duplicate ID replacement (old handle first), existing updateShots timeout, external Part destruction, ancestry removal, and manager teardown. Each closure captures its unique generation; stale timers and old end callbacks cannot revoke a replacement shot's lease. Destroying/ancestry connections belong to the handle and disconnect on release. The existing protocol has no projectile generation in ProjectileEnd: reliable event ordering is still an assumption; truly stale network End after ID reuse needs a server generation field, not just a local token. Preserve this distinction in tests.

On eviction, release only extras and keep the candidate eligible for later re-selection until expiry. On final end, remove candidate and connections too. Reduced Effects and Flashing Lights transitions reconcile existing objects synchronously; settings listeners must not leave lights visible until expiry. Turning effects back on reselects surviving candidates within caps, never respawns ended shots. Pause/KO of the viewer must not remove other players' legitimate core shots; player leave only releases ended/despawned projectiles according to server lifecycle.

## Impact frames and other settings

Keep impact-frame eligibility (confirmed Ender/guard break) and global <=2/s separate from flight occupancy in the SAME VfxBudget owner. Flight admission cannot consume/reset impact timestamps, and freeing a flight lease cannot grant a flash. Require a minimum 0.5 s between accepted flashes; denial does not advance the timestamp. Preserve the impact design's settings/phone gates. Flashing Lights OFF or Reduced Effects suppresses impact frames, flight light state follows the policy above. Flight Trail eviction cannot cancel hit-stop, damage numbers, hit audio, core projectile motion or Surge camera ownership. Integrate with the newly reported impact-surge master rather than reintroducing older flash gates.

## Tests for CRD

Case-table pure selector tests and lifecycle integration cases (not executed here):

| Case | Pass condition |
|---|---|
| Every tier/device; 0, cap, cap+1 and 128+ requests | Selected and actual flight resources never exceed both caps; candidate ledger <=128 |
| Many players, Prism.PrismBurst + Ferrovane.ScrapStorm mixed | One shared ledger; no per-move or per-template cap multiplication |
| Visible local / visible remote / off-screen / distance ties | Exact documented ordering and deterministic result; unknown owners never treated as local |
| Camera absent, behind camera, invalid positions, expired spawn | No extras; no exceptions; core visibility behavior unchanged |
| Light subset + auras false | No light without selected Trail; no lights when tier gate forbids them |
| High to Low, PC to phone, Reduced ON during flight | Evict first; immediate correct counts; zero extras under Reduced |
| Flashing Lights OFF during flight | Existing lights removed immediately; steady Trails allowed; impact frames denied; audio unchanged |
| End / timeout / duplicate ID / parent destroyed / removal | Idempotent cleanup; zero orphan ledger entries and lights; pooled token returned once |
| Stale lifetime timer after pool or shot-ID reuse | Replacement generation survives; no negative counts |
| Eviction then reacquisition / redirect | Correct color and attachments; no old streak; follows current Part |
| Failed acquire / destroyed attachment during setup | Partial allocation rolled back; next eligible candidate may take slot |
| New candidates during cap reduction | No transient over-cap allocation; no yields in reconciliation |
| More than 2 qualifying hits/s with full flight caps | At most 2 flashes, >=0.5 s apart; rejected flight/flash requests do not reset each other's ledgers |
| Manager restart / teardown | One heartbeat; all connections disposed; no duplicate listeners |

Use [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-projectile-phone-check/Projectile Phone Check]] for emulator readability, safe-area and HUD checks. Physical low-end phone target: 30 fps (33.3 ms/frame), proposed p95 <=33.3 ms during a repeatable 16-player equivalent projectile load, after warmup; capture baseline and capped runs with identical scene/settings. Measure cap-manager CPU separately (proposed <=0.5 ms per reconciliation); tune down caps if unmet. Emulator checks layout and counts, not real phone GPU/thermal performance. Verify no unbounded allocations during repeated spawn/end cycles. Numeric budgets and targets remain unvalidated design proposals.

## Codex addition (2026-10-22 09:52 local): verified 712150e integration

All 118 Mirror hashes now match 712150e. This supersedes the stale-source limitation above. Re-inspected current CombatFx flight acquire/PointLight/endShot and VfxBudget claimSlot/releaseSlot: the proposed flight manager still belongs around acquire/release, with no changes to core trajectory or SurgeCamera. Use a separate flight resource ledger inside VfxBudget; do not occupy every general claimSlot for the whole flight or starve ImpactFrames. Keep existing ImpactFrameLogic rolling 2-per-second limiter and token cleanup intact. The proposed 0.5 s spacing is an optional stronger policy requiring CRD agreement, not current-master behavior or a prerequisite for this cap. Current flight lights still lack the FlashingLights check; the proposed setting gate is intentional new behavior. No executable code was changed.