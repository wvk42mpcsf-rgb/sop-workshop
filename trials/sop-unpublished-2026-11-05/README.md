# SOP item revamp: UNPUBLISHED offline trial handoff (2026-11-05)

> Branch: `instinct/unpublished-trials-2026-11-05` (not merged to main; main was not touched). File names are the real names (no prefixes).

Status: **OFFLINE, UNPUBLISHED, UNTESTED IN ROBLOX.** Nothing here is in the live game. The whole-roster revamp (79 items) is NOT done. This repo drop holds the candidates prepared so far, the tests that were run, and what is still open. Written to let Tab continue.

## Baseline (what is actually live)
- Baseline = place **v721**, private SOP Test (place 124238640493920 / universe 10770059892), SHA256 of the reassembled place file `607d091796e7cbf4f09543f7ac60de7a52177dd4d16bfdda0449b4c49a6d5b0f`. 1,563 scripts, 18,244 instances.
- Every file under `candidates/` is a full replacement Source for exactly one v721 script (file name = full instance path). `patches_vs_raw_v721/` has the unified diff against the raw v721 Source for each. Nothing was uploaded or applied to any place.
- Always re-check against the CURRENT live version before applying; the live game may have moved past v721.

## The 9-Source cumulative candidate (`candidates/`, validated offline as one set)
| Source | What changed |
|---|---|
| ServerScriptService.ItemHandler | Slam Hammer ground-only jump-dodge helper (`slamAirborne`); Tide Wave crest manager (cap 6, `tideReserve` refuses before consumption, world-clock elapsed via SOPWorldClock.heldSince, swept-segment hit test); Hookshot pillar anchoring (reel follows the pillar part, lets go if collapsed/destroyed/tilted/too near water or the user is downed); Swap Blaster dry+headroom refusal (`swapSafe`). Helpers wrapped in do-blocks because the file is near Luau's 200 top-level-local limit. |
| ReplicatedStorage.ItemSystem.ItemDefs | Slam Hammer def change for the above. |
| ReplicatedStorage.ItemSystem.ExtraDefs_Combat | Tide Wave def. |
| ReplicatedStorage.ItemSystem.MovementCore, ExtraDefs_Movement, ServerScriptService.MovementItemsServer, StarterPlayer.StarterPlayerScripts.MovementItemsClient | Traversal bundle (Plank Bridge follows pillar endpoints, Warp Pads and Recall Bell follow pillars) plus the Rewind Hourglass layer (support-local spots, re-resolve at end of whirr, refuse crumbling/collapsed support, headroom + other-fighter checks). |
| ServerScriptService.CombatItemsServer | Life Buoy safe-landing checks (not water/Terrain, not SOPCollapsing/SOPCollapsed pillar model, not steep; support-local last stand; headroom + occupancy). |
| StarterPlayer.StarterPlayerScripts.ItemVFXBoost | Longbow hit signature scales with draw (see below). |

Whole-place check (`tests/combined_9_whole_parity.luau`, run with Lune on the v721 place): the 9 Sources replaced with each raw base asserted equal; compile parity 51/51 before and after; all 18,244 instances identical by class + full name; ServerStorage.KitRigs 17 children / 801 descendants identical in both (names, classes, and Anchored/CanCollide/Transparency/Material/Size/Position/Color/CFrame); all 1,554 non-candidate scripts byte-equal (including 234 named Water/Chronos/Neo/Seven/Blessing/Cutscene). Properties beyond that list were not compared.

## Per-item design notes and exact limits
- **Slam Hammer**: ground-only slam so a jump dodges it. 5 rays, FloorMaterial Air AND Jumping/Freefall state, deliberately conservative. Stub tests only.
- **Tide Wave**: freeze semantics kept on the server world clock. **UNRESOLVED:** the client ring tween is wall-time, so during a Chronos freeze the ring finishes while the server crest waits. Do not claim freeze-synced visuals. Swept-segment test assumes straight-line motion between samples; a path that curves through the disc and out between samples is not guaranteed.
- **Hookshot**: refuses a hook on an already SOPCollapsed pillar (shot still consumed: trial limitation); SOPCollapsing still holds (intended counterplay). Waterline contract: `WATER_Y + 3` (relative to the file's WATER_Y of -1, so absolute Y 2). Ancestry contract: walks parents to Workspace looking for SOPCollapsed (PillarCollapse sets it on the pillar MODEL). Freeze behavior untouched (BodyVelocity, not clock-driven), unverified.
- **Longbow**: hit signature scales with the `power` already sent in the "hit" event. For Longbow that is knockMin + (knockMax-knockMin) * pr.charge = 20 + 30*charge (final def: 20-50, 4 uses, Rare), computed before push(), so it is a server-clamped DRAW level, not impact strength. Blocked hits fire no hit event so no gold VFX. Full draw (>=44 knock): gold streaks + two gold bullseye rings. Rays are particles via the shared ItemVFX budget; rings are parts under CAP_PARTS (120 phone), halved in low mode. No shake added. Damage, uses, ballistic identity unchanged.
- **Swap Blaster**: refuses the swap (no teleport) unless both landing points are >= WATER_Y+3 and have 5 studs of headroom (ray up from the +3 lift point, both fighters excluded). **This is NOT full landing clearance**: it does not check R6 body width/wall overlap, other fighters at the destination, or floor/support. Swapping onto a crumbling pillar is still allowed (intended counterplay). The refused shot stays spent. The second swap site in ItemHandler (legacy instant-swap use path) is a defensive compatibility edit and is likely unreachable for the final Swap Blaster; it is not rework coverage.
- **Life Buoy**: conservative (all Terrain and water rejected; may refuse genuinely safe land). Known unchanged gap: if no safe rescue exists the buoy stays worn until expiry with no save.
- **Rewind Hourglass**: tests cover re-resolution at end of the whirr but NOT a full stubbed run under repeated freeze or hit-cancel (those use unchanged existing code paths).
- **Plank Bridge**: refuses with no pillar in reach; rotation only partly handled; reset hook uses RoundStateEvent "RoundStart"/"Intermission" (verified to exist as a BindableEvent).

## Work-in-progress, NOT validated (`wip_untested/`)
`ItemVFXBoost.WIP_longbow_fireball_gust.lua` = the validated Longbow version plus two unfinished client-only VFX trials. Compile parity 51/51 only; **not reviewed, not in the 9-Source set above**:
- **Fireball landing marker**: while the ball is in flight, a faint 2-ring ground zone (edge shove = blastRadius, bright core = 40%) at the predicted landing, max 3 markers (1 in low detail), Debris cleanup, cleared on projEnd. Prediction only. Stub test `tests/fireball_marker_wip_t.luau` 9/9. Uses the origin/v0/gravity the server already sends.
- **Gust Fan pulse bands**: the live Gust Fan path is ItemsV2Server fanOn/fanPulse (not ItemHandler.gust). The client only drew one steady stream, so the 0.45 s pulse gaps were invisible. The WIP rolls two thin bands out per pulse along the fan's facing, wall-clock timed. Visual only, no test, not tied to the server pulse instant (drift expected).

## Standalone trials (separate directories, NOT combined with the 9-Source set)
- `standalone_spring_glove_windup_v2/`: Spring Glove 0.25 s committed windup (2 Sources in LabItemsR4Server/Client, with v721 bases, patches and offline stub tests). Its manifest claims 77 offline stub tests pass; not re-run by me.
- `standalone_pop_tint_v3/`: melee reach tint plus small item-confirmed knockback pop from an earlier worker (5 Sources, patches, tests, evidence). Its ItemHandler conflicts with the 9-Source ItemHandler. Not re-verified or combined by me.
- Each has its own README.md, MANIFEST.md and SHA256SUMS. Left out: the glove schematic PNG, the pop/tint 384-file base dump and baseline copies.

## Retracted or corrected claims
- Earlier "freeze-synced Tide visuals": withdrawn, desync is unresolved.
- Earlier universal "a crest can't skip a target": withdrawn.
- Earlier partial lock-list check (name list only): replaced by the whole-place check above.
- Earlier "full landing clearance" language for Swap Blaster: not claimed.
- No fairness, balance, readability or runtime-readiness claim is made for anything here.

## Hard limits (unchanged)
Zero new assets or uploads. No game publication. No live or repo writes to the game. Locked and untouchable: Shop, DataSaveCore, DataManager, BattlePass, purchase, KitAbilityUI/SOPActionHUD, CenterLootSpawner, FontEnforcer, RoundSystem, PillarCollapse, Water*, Chronos/Neo/7 blessing cutscenes, blessings/avatars/odds/economy/data. No toy-unfriendly realistic weapons or star logos. Preserve SOPWorldClock freeze semantics. Preserve distinct item identities; no mechanical rule copying; no blanket nerfs. Items must be kid-friendly.

## Runtime gates before anything ships (none done)
Two real clients; mobile and phone readability; 17 R6 blessing rigs; moving/tilting/collapsing pillars; Chronos freeze before and during effects; round end/reset; latency; pool and frame-time counts; video of real behavior. Reject any trial that gives no readable dodge opportunity or feels dead.

## Next steps (priority order)
1. Re-verify v721 is still the live baseline; if not, re-diff the patches against the new Sources.
2. Review the 9-Source candidate in Studio on a copy; two-client test the Hookshot, Tide, Slam, Longbow, Swap, Life Buoy, Rewind and traversal items one at a time.
3. Decide on the WIP Fireball marker and Gust Fan bands (add tests, a parity run, and the Fireball marker's behavior when a fighter intercepts the ball).
4. Close the Swap Blaster clearance gap (body width, other fighters, support) if full safety is wanted, without erasing crumbling-pillar counterplay.
5. Continue the rest of the roster from `design/sop_whole_roster_direction-87c19a5b.csv` (a design map of PROPOSED, not coded, directions; not evidence). Remaining: other committed attackers, control tricks, recovery items, new-item designs.
6. Only after runtime evidence: publish through the normal approved route.

`SHA256SUMS.txt` lists the files in `candidates/`, `patches_vs_raw_v721/`, `wip_untested/`, `tests/` and `design/`; the standalone directories carry their own SHA256SUMS.
