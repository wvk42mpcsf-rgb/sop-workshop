# CHANGELOG - Instinct trial work, 2026-11-05 (nothing here is published)

## candidate "v723fix" (UNPUBLISHED, built on live v723, PRIVATE place)
- ServerScriptService.ItemHandler only:
  - Hookshot: refused shot (bad anchor / water destination / shooter down) refunds the charge. Misses still spend it.
  - Swap Blaster: swapSafe now requires the whole body to fit at both landing spots (box overlap, was water + headroom raycast).
    No room = swap cancelled and charge refunded.
  - consume() gained a destroy-cancel token (SOPConsumeTok) so refunds beat the 0.25 s used-up destroy.
  - Round guard: projectiles carry ItemHandler.roundGen from launch; a refusal resolving after a round turn-over
    does not re-grant a charge into the next round.
- These are handoff "Do next" items 2 and 3. Item 1 (real Studio test with 2+ clients) is NOT done - it cannot be
  done in this environment. Item 4 (roster revamp continuation) is not in this folder.
  - Roster tranche 1 (from design/; live-path verified first):
    - Lasso: NO CHANGE - the live classo handler already wall-checks at targeting and bounds the pull; the design
      requirement was already satisfied. Documented, deliberately unchanged.
    - Bolas (CombatItemsServer cbola): grace refuse-before-spend (1.5 s SOPBolasRecovUntil after any wrap; no
      charge eaten), and the first new strong knock clears the wrap early via CombatUtil.clearMod (+cbolaFree fx).
      The ItemHandler bolasOn/leash code is a dead path in v723 (no live def routes to it); left byte-identical.
- Tested: luau compile 0 errors (live and both candidates); 45/45 offline stub tests on the exact extracted blocks
  (swap geometry, refund incl. round-gen guard, cbola grace/knock-break).
- Not tested: anything inside Roblox. No runtime proof exists. Do not publish without the standard gate
  (Studio, 2+ clients, all 17 rigs, Closing Pillars on/off, mobile, water/round/reset).

## live verification notes (2026-11-05 ~5:50 PM ET)
- Live place is exactly v723 (724+ do not exist yet; Luau tasks run on versions/723; universe still PRIVATE).
- Live v723 vs PR #3 branch: byte-identical to candidates - ExtraDefs_Combat, ItemDefs, MovementCore,
  CombatItemsServer, AimCore, ItemsV2Server, LabItemsServer, ItemClient, ItemVFXBoost (= the WIP longbow/fireball/gust file).
- Tab merge adaptations (differ from any candidate, expected): ItemHandler, ExtraDefs_Movement, MovementItemsServer,
  MovementItemsClient, LabItemsR4Server, LabItemsR4Client.

## Addendum (same unpublished chunk, 6:35 PM ET)
- StarterPlayerScripts.CombatItemsClient.lua: adds H.cbolaFree (wrap-break cue: ends the bola wrap visual early, "BROKE FREE!" word + star burst + sound - built-in FX only, no new assets). Server side already fired cbolaFree; client now receives it. cbolaBlock needed NO client change: verified live client already has H.cbolaBlock with the exact signature the server calls.
- Compile check (lune): CombatItemsClient live + candidate both 0 errors. Static only - NOT runtime tested.

## Addendum 2 (same unpublished chunk, 6:42 PM ET)
- KickMeSign REWORKED: the sign now amplifies only a STRONG knock (>= 30 strength at the knock reader in ItemHandler), and the first strong knock consumes the sign (mark + attributes cleared, ckickmeEnd fires via the existing stepSigns cleansed-path). Weak taps no longer get 1.5x. Spyglass (shared SOPMarkedUntil/SOPMarkMult attributes, no SOPKickSign) is byte-preserved in behavior - every hit still amplified. New def field strongMin = 30; desc + ui text updated to match. Consume site grounded at the actual reader: ItemHandler knock chain (line ~262), not proposals.
- GullCall REWORKED: the dive target is locked at CALL time (the ring + SQUAWK beat telegraphs the committed spot); the dive no longer re-reads the target's live position after the warn. Strafing during warn + dive dodges. Desc updated.
- ExtraDefs_Combat.lua added to the chunk (strongMin field + the two desc updates; nothing else touched).
- Proofs: lune compile 0 errors on all live + candidate files; static harness now 60/60 (10 new kickme reader cases incl. Spyglass regression + threshold edge, 5 new gull lock cases with mid-warn target strafe). Static only - NOT runtime tested.

## Addendum 3 (same unpublished chunk, 6:46 PM ET)
- KickMeSign overlap refactor: the sign no longer shares Spyglass's SOPMarkedUntil/SOPMarkMult attributes. Dedicated SOPKickUntil/SOPKickMult/SOPKickStrongMin attributes + a separate reader branch in ItemHandler's knock chain; the Spyglass line is restored to exact live text. Simultaneous Spyglass mark + sign on one target now stack independently (weak hit: Spyglass only; strong hit: both amplify, only the sign is consumed) - covered by 5 explicit overlap regression tests. The ItemHandler v148 line is byte-identical to live again.
- Harness now 65/65.

## PUBLISHED as SOP Test v724 (2026-11-05, ~6:53 PM ET, PRIVATE)
- The owner authorized publishing ("publish them and lock in", 6:48 PM ET) after disclosure that no real Roblox session tests happened; the earlier runtime-before-publish gate was lifted by the owner.
- Publish followed the repo safety pipeline: probed live version (723, re-checked immediately before publish), downloaded pre-v723.rbxl (40,334,146 B), patched exactly 4 script Sources in place (ItemHandler, CombatItemsServer, CombatItemsClient, ExtraDefs_Combat), serialized, verified, published, re-downloaded.
- Pre-publish candidate checks: 18,244 instances / 1,563 scripts both sides; exactly 4 scripts changed, 0 added, 0 removed; textured MeshParts 1,083 and textured decals 9 identical (no texture stripping); every other script byte-identical to live v723 (all 37 locked scripts untouched); secret scan of the 4 changed sources clean; lune compile 0 errors on all 4.
- Post-publish: v724 download is BYTE-IDENTICAL to the published candidate (sha256 fa8aa58a9ea6a283...), 0 script diffs, 18,244 instances; universe visibility PRIVATE.
- Rollback: re-publish the v723 file (still downloadable by number) - versions are kept by Roblox.
- NOT verified: any in-client behavior. Static compile + stub harness (65/65) only.

## PUBLISHED as SOP Test v725 (2026-11-05, ~6:56 PM ET, PRIVATE)
- Crosshair revamp (design doc section 4): the shared reticle now changes SHAPE per item type, resolved from the equipped tool's def action (no caller changes needed; optional setKind(key, kind) API added): throw = four soft diagonal dots (a lob), melee (sword/slam) = a 45-degree X of slashes, place/trap = four little squares, aimed/charge items keep the classic cross + charge ring. Shape only: position, colour and ring never change with kind, so the reticle still gives no assist tells. Same offset sizes on touch/controller/shift-lock (mobile-first: no new inputs, same GUI primitives, zero new assets). Falls back to the default cross for unknown kinds and non-mapped actions (grapple, use, shield, dash...).
- One script changed: ReplicatedStorage.ItemSystem.AimCrosshair (NOT locked; KitAbilityUI/SOPActionHUD untouched). Verified live base hash before patching; candidate: 18,244 instances / 1,563 scripts, exactly 1 script changed; textured MeshParts 1,083 + decals 9 identical; secret scan clean; lune compile 0 errors; stub harness 75/75 (11 new reticle styling cases).
- Publish pipeline identical to v724: probed v724 live (725 absent) immediately before, published, re-downloaded v725 BYTE-IDENTICAL to candidate (sha256 24c3aa3bf08f2198...), visibility PRIVATE. Rollback = re-publish v723 or v724 by number.
- NOT verified: in-client appearance of the new reticle shapes. Static compile + stubs only.

## PUBLISHED as SOP Test v726 (2026-11-05, ~7:05 PM ET, PRIVATE)
- TornadoJar revamp (design CSV: "limited capture and same-target recapture grace"): a just-flung player gets a 1.6 s recapture grace (CTornadoGraceUntil) that EVERY tornado's catch refuses, ending tornado chain-stuns; refusal precedes the per-tornado caught mark so a fresh tornado may still catch them after the grace (the same tornado never re-catches - unchanged). Limited capture: each tornado holds at most 3 concurrent spinners (maxCaught), freeing on release. No charges involved either way. ExtraDefs_Combat TornadoJar lab gains grace = 1.6, maxCaught = 3; desc updated (kid wording, blessing-safe). No VFX/input/asset changes; act_wind stays on the default reticle by design.
- Two scripts changed: ServerScriptService.CombatItemsServer + ReplicatedStorage.ItemSystem.ExtraDefs_Combat (neither locked). Verified: probed v725 live before publish; candidate 18,244 instances / 1,563 scripts, exactly 2 scripts changed; all locked systems byte-identical; textures unchanged; secret scan clean; lune compile 0 errors; stub harness 82/82 (7 new tornado cases). Published v726, re-downloaded BYTE-IDENTICAL to candidate (sha256 183314fd5b98ff65...), universe PRIVATE.
- NOT verified: live-session behavior (chain-stun actually gone, grace timing feel). Static compile + stubs only.

## PUBLISHED as SOP Test v727 (2026-11-05, ~7:11 PM ET, PRIVATE)
- Slam Hammer revamp (design CSV: "airborne attacker must land before impact"): when the slam lands, if the ATTACKER is clearly airborne above their own support (same slamAirborne support test used for targets), the slam whiffs - no ring, no hits, no shake - and the spent charge is refunded via the v724 refundUse path ("Whiffed in the air - slam saved!"). Covers every slam+groundOnly def (Slam Hammer, Tide Wave); a reserved Tide Wave slot is released on the whiff. The live Slam Hammer desc already promised this ("unless you are well off the ground when it lands"); this makes the code match it. New client FX branch "slamFizzle" in StarterPlayerScripts.ItemClient: a small grey dust puff + soft whoosh (built-in smoke texture only, zero new assets), no ring so a whiff reads instantly. Crosshair: Slam Hammer already gets the melee X reticle from v725 (reverted live in v728, see below); no input changes.
- Two scripts changed: ServerScriptService.ItemHandler + StarterPlayerScripts.ItemClient (neither locked). Verified: probed v726 live / v727 absent before publish; candidate 18,244 instances / 1,563 scripts, exactly 2 scripts changed, 0 locked; secret scan clean; lune compile 0 errors; stub harness 87/87 (5 new slam-whiff cases: grounded slam normal, airborne whiff no hits + refund + fizzle, non-slam unaffected, grounded TideWave unaffected). Published v727, re-downloaded BYTE-IDENTICAL (sha256 fc57c3d165c808cb...), PRIVATE.
- NOT verified: live whiff feel, whether the support test misfires on edge geometry. Static compile + stubs only.

## PUBLISHED as SOP Test v728 (2026-11-05, ~7:12 PM ET, PRIVATE) - CROSSHAIR REVERT
- The owner saw the offline reticle-shape preview and rejected it ("looks ugly"). Per his direction, v728 restores ReplicatedStorage.ItemSystem.AimCrosshair BYTE-FOR-BYTE to the verified pre-v725 live source (classic cross + charge ring only). All item work from v724/v726/v727 is intact (verified inside the candidate: slam-whiff code present). Exactly 1 script changed, 0 locked, 18,244/1,563 unchanged; re-downloaded v728 BYTE-IDENTICAL (sha256 5ed50fbb55bcb8d6...), PRIVATE.
- The per-item-type reticle work stays on this branch (ReplicatedStorage.ItemSystem.AimCrosshair.lua) as a PARKED design, not live. Replacement aiming visuals will follow the owner's new reference direction (Brawl Stars in-world telegraphs + BedWars bow trajectory) with a preview approved by him BEFORE any publish.

## PUBLISHED as SOP Test v729 (2026-11-05, ~7:25 PM ET, PRIVATE)
- Glue Bottle rework (design CSV: "sticky zone slows strongly but keeps small jump/escape input; avoid indefinite corner trap"): live glue applied noJump = true with the slow re-applied every 0.2 s - a corner trap. Now CombatItemsServer cglue applies { mult = T.slow, jumpMult = T.jumpMult or 0.4 } (CombatUtil natively supports jumpMult: JumpPower x sqrt(0.4) = a ~40%-height hop). ExtraDefs_Combat GlueBottle.lab gains jumpMult = 0.4; verb/desc/comment and the ItemClient flashNote now say "tiny hops" (no "no jumping" copy left; blessing/power/kit wording untouched). Shield interaction unchanged (isProtected bypass kept).
- Exactly 3 scripts changed: ServerScriptService.CombatItemsServer, ReplicatedStorage.ItemSystem.ExtraDefs_Combat, StarterPlayerScripts.ItemClient (none locked). Candidate: 18,244 instances / 1,563 scripts, exactly 3 changed, locked-pattern scan clean, harness 95/95 (8 new: staged-source assertions + recompute math: old spec = 0 jump, new spec = small hop, slow unchanged). Published v729, re-downloaded BYTE-IDENTICAL (sha256 f3aed4995a438418...), universe PRIVATE. Rollback = re-publish any earlier version by number.
- Probe note: asset-delivery returns HTTP 200 with an embedded {"errors":[{code:404}]} body for absent versions; v729/v730 were absent before publish. Live head was verified v728.
- NOT verified: in-client hop feel (0.4 jumpMult may need tuning), corner-escape in real geometry. Static compile + stubs only.

## STAGED, NOT LIVE (pending owner direction approval on the preview): Longbow free-3D aim path
- ReplicatedStorage.ItemSystem.AimCore.lua (+ .patch) on this branch: INDICATORS.Longbow { type = "crosshair" } -> { type = "arc", radius = 0.8 }. While drawing, AimController.update() already samples the real ballistic path every frame from the owner's camera aim (aimOrigin + Ballistics.aimDir toward the crosshair point + speedFor(charge) + gravity 12) and type "arc" simply shows those points + a small landing marker - the same dotted style Fireball already uses live. Free up/down/left/right aim per the owner's BedWars reference. No target reading, snapping or leading.
- KNOWN DIVERGENCES from the true flown path (documented, not an accuracy claim): server clamps dir to +/-85 deg; server re-derives charge from its own clock (drawn charge can exceed granted charge under latency); server re-anchors the origin to the head when the sent origin is >8 studs away or wall-blocked; frame latency between the last draw and release.
- Parked exactly like the v725 reticle shapes: branch-only until the owner approves the direction preview.

## PUBLISHED as SOP Test v731 (2026-11-05, ~8:29 PM ET, PRIVATE) - projectile visual/server sync (nonvisual correctness)
- ReplicatedStorage.ItemSystem.ProjectileFX, ServerScriptService.ItemHandler, StarterPlayer.StarterPlayerScripts.ItemClient only:
  - The "proj" broadcast now stamps the server's flight-start clock (Workspace:GetServerTimeNow(), one trailing arg;
    older handlers ignore it). The stamp is taken in launch() the same instant the simulated projectile is created.
  - New ProjectileFX.reseed(key, origin, v0, gravity, elapsed): a flying visual whose predicted origin/v0 differs from
    the server's by >0.05 studs (a quick draw the server clamped, or a muzzle the server snapped to the head) is snapped
    onto the server's real path from the next frame; boomerang path life is recomputed on reseed. Every visual's clock
    is back-dated by the trip time (NaN-safe, clamped 0..2 s; missing/future stamp = no clock shift). Ended/expired
    visuals are never resurrected (reseed returns on missing/ended entries; keys are monotonic both sides).
- Why: the server clamps charge by ITS received-start clock (+0.2 slack) and can snap the muzzle; a predicted local
  shot then showed a different path than the server's real one (measured: up to 17.5 studs drift on a clamped full
  draw, ~9.7 studs position lag on a 120 ms trip). Hits themselves were always server-correct; this aligns what you
  SEE with what the server flies. No aim behavior, hit detection, timing or economy changed.
- Verified: fresh live head re-downloaded and byte-matched to v730 (sha 088969a0921d24ff; transport began serving
  gzip - content identical after inflate) minutes before publish; candidate 18,244 instances / 1,563 scripts, exactly
  3 changed (the three files above, +1/+9/+15 lines); locked-scan clean; all 3 exact split sources compile clean;
  stub harness 156/156 incl. numeric before/after on the clamp and trip cases. Published v731, re-downloaded with
  ZERO script diffs vs candidate (all 1,563 scripts byte-identical), universe PRIVATE.
- Not claimed: runtime testing inside Roblox (still none), exact hit-position guarantees, or any change for the
  held visual candidates (line/arc/countdown/telegraph) - those remain parked for the owner's preview verdict.

## PUBLISHED as SOP Test v730 (2026-11-05, ~7:57 PM ET, PRIVATE) - mechanics chunk A (nonvisual)
- Ten item reworks, mechanics + description text only (every new visual cue stays staged for the owner's preview verdict):
  - SnowPlow: press again while plowing to heave the pile early (same hits/final, no charge); SOPPlowUntil attr (set at start, cleared on all 3 end paths) lets the owner's real client pass the cooldown gate for the re-press; server stays authoritative.
  - ZiplineGun: BOTH endpoints ride their own pillars via the 10 Hz route updater (start pillar + landing pillar independently); ZipA/ZipB attrs refresh every tick; either support destroyed/tipped/sunk ends the zip immediately (mvZipEnd). Client riders follow the LIVE rope (grab-time spots refresh per tick) and cancel in place if the rope is gone - no tween toward a collapsed pillar.
  - RopeLadder / SkyStairs / UpdraftVent: placed structures rigid-follow their support pillar (ladder at edge, stairs at base via Step1, vent via VentPos attr); support loss ends them with their normal End FX.
  - CloudBottle: underfoot rescue cloud lives 3.5 s (lifeRescue) vs 7 s placed.
  - BounceHelmet: per-target bonk cooldown 1.2 s (+ per-wearer 0.35 s) - no stunlock bouncing one rival.
  - FreezeRay: shattering a frozen rival starts a 3 s refreeze grace (SOPFreezeGraceUntil); a bolt fired into the grace REFUNDS the charge ("Ice still cracking - shot saved!") instead of wasting it.
  - RubberBall: power counts UNIQUE surfaces only (a physical relaunch cap with decay stays); revisits no longer stack power.
  - MirrorDecoy: the copy replays the owner's own last ~3 s of movement (5 Hz trail) from its spawn at the owner's pace; falls back to the straight run when there is no path. Pops once, remote-shot bait unchanged.
  - BubbleWand: a trapped fighter can lean against the drift (MoveDirection x escape 5 vs drift 6.5): full counter-lean cuts drift to 1.5 studs/s - steerable escape, no forced ride. Rise timing unchanged.
  - BearTrap (PARTIAL - mechanics only): knock-free + server countdown/free fires are live, but the client countdown billboard and broke-free cue are NOT in v730 (staged for the visual gate); guarded dispatch ignores the new events meanwhile. Trap behavior itself: unchanged snap, knock now frees.
- Exactly 9 scripts changed (none locked): ItemHandler, CombatItemsServer, MovementItemsServer, LabItemsR4Server, MovementItemsClient, LabItemsClient (SnowPlow gate only), ItemDefs (descs only - magma warn/desc excluded), ExtraDefs_Combat (BearTrap desc), ExtraDefs_Movement.
- Verified: fresh v729 head re-probed and byte-matched (sha f3aed4995a438418) minutes before publish; candidate 18,244 instances / 1,563 scripts, exactly 9 changed; locked-scan clean; secret scan clean; blessing-wording scan clean; all 9 exact split sources compile clean standalone; def-field integrity asserted on the split files (escape/grace/plow-gate present, gated magma fields absent); stub harness 146/146 on the full staged set. Published v730, re-downloaded BYTE-IDENTICAL (sha256 088969a0921d24ff...), universe PRIVATE (cloud/v2 check).
- NOT verified: no live Roblox session (impossible for us - disclosed to and accepted by the owner). All runtime behavior (rider follow feel, escape steering feel, path-mirror look) is static-analysis + stub coverage only.
