# Historical 22-item acceptance ledger

Dated context: November 14 recovery handoff, curated November 15. Not a current defect census or permission to act. Current v1157 source/state and the latest owner decisions take precedence. Historical completion statements remain dated; no new native gameplay or all-angle avatar clearance was obtained by collecting this material. See the current handoff for v1154-v1157 changes and the 52-item roster for the current saved pool.

# 4. Item-by-item recovery ledger

**Source scope:** descriptions and parameters below are from `ReplicatedStorage/ItemSystem/ItemDefs` evaluated from the retained 57-source candidate, matched to its 22 `ServerStorage.Items` Tools by `ItemId`. They describe that candidate's design contract, not a fresh native verification of behavior or balance. The follow-up checks are proposed acceptance work, not authorization to edit.

### Shared technical inspection route

Start with `ItemDefs`, then follow the actual item's server/client dispatcher and effect/animation descriptors. Important families include `ItemHandler`, `MovementItemsServer/Client`, `PillarItems11AServer/Client`, `PillarItems11C*`, `PillarItems11D*`, `PillarItemsB1*`, `PillarItemsNov12*`, `LabItems*`, `ItemClient`, `ItemFXNov12`, `ItemAnims`, and `CombatUtil`. Confirm exact active paths and dispatch references in the chosen baseline; archived modules with similar names are not automatically active.

## 4.1 Hover Board

- **ItemId:** `HoverBoard`
- **Role:** Movement and recovery.
- **Candidate description:** Hop on: for 6 s you surf a hover board. It holds you up at your height (sinking slowly over the gap), goes where you steer, fast, and rides up small ledges. Jump to ollie. Surf across gaps and around the arena. A hit knocks you off. 1 ride.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `accel=70`, `cooldown=1`, `decel=22`, `grav=110`, `hop=36`, `hover=3.3`, `mech=mv_board`, `sink=2.5`, `speed=38`, `stepUp=4`, `time=6`, `turn=4`.

**Specific acceptance / unresolved work:** Test ground/ledge/gap traversal, rider binding and launch height. Step off, jump off, get hit, die and end the round. No stranded board, forced pose, unintended velocity, or delayed ride continuing after removal. The 57-source successor adds rider/lifecycle handling, but native proof is missing.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.2 Shockwave Orb

- **ItemId:** `ShockwaveOrb`
- **Role:** Area attack plus escape.
- **Candidate description:** Smash it down: a shockwave blasts everyone near you up and away (adds lots of %), and launches YOU to the pillar you face. Attack and escape in one. 1 orb.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `lift=0.62`, `mech=n9_shock`, `power=98`, `radius=20`, `selfRange=190`.

**Specific acceptance / unresolved work:** Read the facing direction before activation; prove the self-launch reaches the intended pillar without colliding with a moving edge. Opponents need a readable local blast and scaled knockback. Test simultaneous hits and shield protection.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.3 Bridge Roll

- **ItemId:** `BridgeRoll`
- **Role:** Temporary shared traversal.
- **Candidate description:** Face another pillar and click: a plank bridge rolls out from your pillar to it. It lasts 9 seconds, then crumbles. Anyone can use it, so be quick. 1 bridge.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `life=9`, `mech=n9_bridge`, `range=210`, `width=7`.

**Specific acceptance / unresolved work:** Preview destination and bridge direction; show growth and expiry honestly. Test moving pillars, players using either end, no valid target, and a player on the bridge as it crumbles. Do not imply only the owner can use it.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.4 Soap Bar

- **ItemId:** `SoapBar`
- **Role:** Temporary terrain hazard.
- **Candidate description:** Throw it at a pillar: the whole top turns soapy for 6 seconds. Everyone on it slides around, and every knock there hits 1.6x harder. 1 bar.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `life=6`, `mech=n9_soap`, `range=130`.

**Specific acceptance / unresolved work:** Make the affected top obvious without hiding feet/edges. Test arriving/leaving the soapy area, multiplier removal, pillar movement, and repeated effects. Sliding must match movement rather than feeling like arbitrary teleportation.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.5 Grapple Plunger

- **ItemId:** `GrapplePlunger`
- **Role:** Targeted movement.
- **Candidate description:** Aim at another pillar and click: the plunger sticks and you ZIP over to its top. 2 zips.
- **Use model:** 2 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `mech=n9_grapple`, `range=190`.

**Specific acceptance / unresolved work:** Line, latch, body pose and arrival must agree. Test invalid target, blocked path, moving destination, death mid-zip, and second use. No rope or pull force should survive cancellation.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.6 Whale Call

- **ItemId:** `WhaleCall`
- **Role:** Telegraphed pillar strike.
- **Candidate description:** Aim at another pillar and blow the shell: a GIANT whale bursts out of the water beside it and launches everyone on it sky-high. 1 call.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `lift=1.35`, `mech=n9_whale`, `power=85`, `range=230`, `warn=1.1`.

**Specific acceptance / unresolved work:** The target pillar and warning must be clear to opponents before eruption. Verify water origin, scale, collision timing and cleanup. Judge whale silhouette and impact from normal gameplay distance, not a close-up render.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.7 Boomerang

- **ItemId:** `B1Boomerang`
- **Role:** Outbound and returning attack.
- **Candidate description:** Throw it: it flies out, curves and comes back. It bonks anyone it passes, going AND coming. 2 throws.
- **Use model:** 2 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `lift=0.45`, `mech=b1_boom`, `out=48`, `power=46`, `radius=3.6`, `time=1.5`.

**Specific acceptance / unresolved work:** The existing held Blender visual was reused for the flight clone in the 54-source candidate. Three new sidearm motion drafts were rejected; stronger existing motion was retained. Verify hand release, spin axis, return path, both hit windows, repeat use and no ghost clone.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.8 Swap

- **ItemId:** `B1Swap`
- **Role:** Positional disruption.
- **Candidate description:** Aim at a rival and click: you swap places in a flash. Escape a sinking pillar or drop them onto your edge. A miss keeps it.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `mech=b1_swap`, `range=120`.

**Specific acceptance / unresolved work:** Give source and target a synchronized readable transition. Test a miss preserving the use, maximum range, water/edge cases, moving pillars and protection. A visual flash is not proof both server positions exchanged safely.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.9 Leaf Blower

- **ItemId:** `R11A_LeafBlower`
- **Role:** Sustained directional pressure.
- **Candidate description:** Click: 2.5 s of wind blows straight ahead and keeps pushing anyone in the lane. Step sideways out of it! 1 blow.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `every=0.8`, `half=2.6`, `length=22`, `lift=0.15`, `mech=r11a_blow`, `power=13`, `slow=0.55`, `time=2.5`.

**Specific acceptance / unresolved work:** A controlled-clock reproduction found a gameplay-time versus wall-time discrepancy during a stop: after 1 s running plus 3.5 s stopped, the server retained about 1.5 s while the client cue had ended and disconnected. This is not a native repro. A fix was proposed and declined. Do not implement it now.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.10 Rolling Log

- **ItemId:** `R11C_RollingLog`
- **Role:** Telegraphed sweep.
- **Candidate description:** Aim at a pillar and click: a shadow shows the way, then a big log rolls across the top once. Jump it or get swept! 1 log.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `dia=3`, `lift=0.7`, `mech=r11c_log`, `power=44`, `range=220`, `time=4`, `warn=0.8`.

**Specific acceptance / unresolved work:** Keep the warning shadow, rolling direction and actual hit lane aligned. Test jumping over it, pillar movement, edge departure and cleanup. Make the model rotation communicate rolling rather than sliding.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.11 Star Shower

- **ItemId:** `R11C_StarShower`
- **Role:** Arena-wide dodge pressure.
- **Candidate description:** A big warning, then for 5 s stars fall on every pillar. Each one shows a shadow first: step out of it! Never hits you.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `every=0.7`, `lift=0.6`, `mech=r11c_stars`, `power=34`, `radius=5`, `shadow=1`, `time=5`, `warn=1.6`.

**Specific acceptance / unresolved work:** Every impact needs its own useful advance shadow, and the owner exemption must be real. Test many simultaneous shadows, low-detail mode, elimination/round end and phone readability. More particles must not obscure the safe space.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.12 Big Gust

- **ItemId:** `R11C_BigGust`
- **Role:** Global directional pressure.
- **Candidate description:** A big arrow shows the way, then for 3 s a wind blows everyone else that way (more at high %). Walk against it to hold on!
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `edge=3`, `maxSpeed=11`, `mech=r11c_gust`, `speed=4.5`, `time=3`, `warn=1.4`.

**Specific acceptance / unresolved work:** Warning arrow and actual push direction must agree throughout the cast. Test walking against it, high damage %, moving pillars, edge pressure and time effects. Avoid a screen-wide effect that hides rival actions.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.13 Snow Globe

- **ItemId:** `R11C_SnowGlobe`
- **Role:** Global slippery terrain.
- **Candidate description:** A big warning, then for 5 s every pillar is slippery ice for everyone but you, and hits there push a bit more (x1.2).
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `grip=0.06`, `mech=r11c_ice`, `mult=1.2`, `time=5`, `warn=1.4`.

**Specific acceptance / unresolved work:** Verify the owner exemption, surface grip restoration, overlap with Soap Bar, repeated casts and interruption. Candidate work includes cleanup, not full native validation. Keep essential ice/traction cues when cosmetic FX are reduced.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.14 Shuffle

- **ItemId:** `R11C_Shuffle`
- **Role:** Global position scramble.
- **Candidate description:** 3-2-1 over everyone's head, then every fighter on a pillar (you too) swaps to another fighter's spot.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `count=3`, `mech=r11c_shuffle`.

**Specific acceptance / unresolved work:** Countdown must match the exact server exchange frame. Test fewer than two valid fighters, eliminated players, two simultaneous casts, moving pillars and round-end cancellation. Do not let the countdown promise a swap that never occurs.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.15 Decoy Duck

- **ItemId:** `R11D_DecoyDuck`
- **Role:** Decoy and contact trap.
- **Candidate description:** Drop a giant rubber duck in your colours for 5 s. Bots and Homing Bees go after the duck instead of you. Anyone who bumps into it gets bonked back!
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `ahead=4`, `bumpR=4.2`, `cooldown=1`, `lift=0.35`, `mech=r11d_duck`, `power=24`, `size=5`, `time=5`.

**Specific acceptance / unresolved work:** Verify bots and Homing Bees actually retarget the duck, then recover their target when it disappears. Show owner colors clearly. Check bump radius, friendly behavior, multiple ducks and expiration without lingering target references.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.16 Shield

- **ItemId:** `Shield`
- **Role:** Directional defense and meter.
- **Candidate description:** Hold to raise a big see-through wall in front of you. It blocks hits and shots from the front; hits from behind or the side still get you. It cracks as it blocks and shatters at 0, then recharges. You move slower while it's up.
- **Use model:** meter/recharge, not a zero-use disposable. Kind `meter`.

**Other recovered scalar fields:** `action=act_shield`, `cooldown=0.2`, `tool=Shield`, `v2=True`.

**Specific acceptance / unresolved work:** This is the OG Shield, not Bubble Shield and not Builderman. Check front/side/rear hits, all projectile and area-hit families, held slow, meter depletion/crack/shatter/recharge, aim turning and tiny moving pillars. Descriptor says directional; actual hit checks and visuals must prove it.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.17 Warp Pearl

- **ItemId:** `N12_WarpPearl`
- **Role:** Lobbed recovery teleport.
- **Candidate description:** Throw it in an arc: you blink to the pillar top it lands on and bump anyone right there. Works while you fall, so it can save you! Misses into the water do nothing. 2 pearls.
- **Use model:** 2 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=0.9`, `grav=55`, `lift=0.35`, `mech=n12_pearl`, `pop=5.5`, `power=22`, `range=110`, `snap=4`, `speed=110`.

**Specific acceptance / unresolved work:** A faceted new Pearl concept remains offline, not installed. Candidate blink composition uses the existing mesh with fallback. Check arc, landing detection, top snap, misses into water, falling use, nearby bump, moving pillars and no unauthorized teleport on client-only impact.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.18 Rocket Ride

- **ItemId:** `N12_RocketRide`
- **Role:** Steerable committed movement.
- **Candidate description:** Hop on a firework and steer it with move for 2.6 s. Ram a rival for a BIG knock! Jump to hop off. Don't run out of fuel over the water. 1 rocket.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `glide=0.8`, `lift=0.6`, `mech=n12_ride`, `power=46`, `reach=4.2`, `rise=2.5`, `sink=5`, `speed=30`, `time=2.6`, `turn=120`.

**Specific acceptance / unresolved work:** Test rider origin, steering response, rise/sink, ram contact, jump-off, fuel end above water, collisions and interrupted cleanup. Firework animation/audio should tell remaining commitment without confusing it with Hover Board.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.19 Fishing Rod

- **ItemId:** `N12_FishingRod`
- **Role:** Risk-for-item utility.
- **Candidate description:** Stand at the edge and cast into the water. Wait for the bite and you reel up a random item! Get bumped or walk away and the line snaps. 1 cast.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `biteMax=1.9`, `biteMin=1.1`, `cooldown=0.6`, `grav=60`, `leash=6`, `mech=n12_fish`, `out=19`, `up=22`.

**Specific acceptance / unresolved work:** Keep the cast legible at the edge. Test bite timing, bump/walk-away cancellation, leash, line cleanup, item grant authority, full bag and round change. Do not show a caught item unless the server actually grants it.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.20 Banana Peel

- **ItemId:** `BananaPeel`
- **Role:** Placed or thrown movement trap.
- **Candidate description:** Throw or place two peels. Anyone who steps on one slips, spins, and slides in their movement direction.
- **Use model:** 2 use(s). Kind `throw`.

**Recovered tuning (source values, not a balance recommendation):** `aimCat=lob`, `assist=0.4`, `gravity=60`, `knock=14`, `life=3.5`, `lift=0.2`, `onHit=peel`, `radius=0.6`, `speedMax=85`, `speedMin=40`, `spin=540`, `visual=BananaPeelThrown`.

**Specific acceptance / unresolved work:** Explicit Nov 12 task: slip/spin/slide in prior movement direction, with readable SLIP feedback, correct protection and bot usage. Check stationary targets, owner/enemy behavior, two uses, lob arc, ground placement and peel cleanup.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.21 Bubble Wand

- **ItemId:** `BubbleWand`
- **Role:** Single-target float control.
- **Candidate description:** Cast a bubble. The first enemy it touches floats up and away for 2 seconds, then pops.
- **Use model:** 3 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `castDelay=0.15`, `cooldown=1.5`, `drift=11`, `escape=1.5`, `hitRadius=3.4`, `mech=bubblewand`, `popKnock=24`, `popLift=0.3`, `range=40`, `rise=10`, `riseTime=0.7`, `speed=30`, `trapTime=2`.

**Specific acceptance / unresolved work:** Explicit Nov 12 task: first enemy hit floats away for about 2 s then pops. Verify first-hit selection, bubble attachment, movement lock/release, immunity/protection, water and ceiling cases, death, repeated casts and pop cleanup.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.22 Trampoline

- **ItemId:** `Trampoline`
- **Role:** Shared vertical mobility plus enemy displacement.
- **Candidate description:** Place a trampoline. Anyone bounces high, enemies fly outward. Pops after 3 bounces or 8 seconds.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `add=12`, `base=70`, `chain=1.6`, `cooldown=1`, `downTol=12`, `height=1.4`, `life=8`, `max=106`, `mech=mv_tramp`, `minDist=0`, `radius=3.6`, `range=20`, `step=2`, `upTol=6`, `warn=2`.

**Specific acceptance / unresolved work:** Explicit Nov 12 task: owner can bounce too; enemies also move outward. Verify three-bounce limit or 8 s expiry, repeat contact debounce, placement on moving tops, simultaneous users, height limits and cleanup while someone is airborne.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## Item priorities that follow from this ledger

The first future item session should diagnose one representative action end-to-end before trying to repaint all 22. Pick that item with the owner; do not silently substitute the declined Leaf Blower task. Compare a normal-speed clip of equip, aim, windup, travel, impact and recovery with the reference principles. Record whether the failure is model/grip, body animation, timing, hit authority, physics, camera/audio, or state cleanup.

A good model is not enough if the release frame is wrong. A good effect is not enough if a hit is blocked but still celebrated. A technically correct teleport is not enough if the player cannot read its landing. Do not call a new concept a finished replacement until it fits the existing hand, plays well on moving pillars, and survives the full interruption matrix.

