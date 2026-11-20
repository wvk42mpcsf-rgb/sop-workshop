# Original mechanics shortlist for Tab

> **FOR TAB:** SOP resource-library reference. Check its status, source and license terms, current project state, and owner approval before acting; this page alone does not approve running or importing anything.

Section 0 has real files. Section 1 has the actual bow ZIP and a partial source review. Sections 2-6 are SKATER STUDIOS listings only. For current cross-batch reference priorities, use [START_HERE.md](START_HERE.md). For the newer design/system lessons, use the [short teach-back path](TEACH_BACK_PATH.md). This historical list is not the complete learning library or a build queue.

Order = most direct mechanic first. Listing facts below come from the creator's pages (fetched 2026-11-08); the separate bow review covers files actually read. "Candidate use" is an idea to evaluate, not a claim that it fits or works with SOP's moving pillars. That is unverified for every entry.

**Melee review update:** the deeper [ShapecastHitbox review](CURVES_AND_HITBOX_REVIEW.md) found correctness/lifetime concerns. Functional interest is not adoption readiness; read it before treating the original shortlist order as an implementation priority.

**For the new item/aiming/knockback/visual-fit reports:** use the [overnight workbench](OVERNIGHT_FOR_TAB.md), not this historical collection order.

## 0. Real files you can read right now (MIT, pinned archives in open_source/upstream_archives/)
Static review of each is in MECHANICS_REVIEW.md. All untested. SOP and moving-pillar fit is unverified.
- Hooksystem (Ecliptorhizes): dual grappling hooks with rope swing, reel, boost and a gas resource. Why it matters: a traversal mechanic, a candidate for crossing between pillars. Filtered source snapshot. Needs the unresolved Knit/Maid/Promise/ReactRoblox dependency graph. [Deeper review](HOOK_SYSTEM_REVIEW.md) now traces client-origin validation and ragdoll/void cleanup conflicts; [metadata only](3-HOOK_DEPENDENCY_METADATA.zip) is preserved separately. Not drop-in ready. Dev tuning file uses HTTP but is Studio-only.
- ShapecastHitbox (Team Swordphin): melee hit detection through shapecasts. Candidate hit layer for a sword or tool.
- Knockback-Module (Ic35k): historical tiny impulse reference only. [Deeper knockback study](KNOCKBACK_CONTRACT.md) found per-part summing of shared AssemblyMass and ownership/recovery gaps. Do not copy the helper from this shortlist; source findings are not current SOP diagnoses.
- Projectile code for a bow's arrow flight: Secure-Cast (excerpts plus full archive), Projectile-Replication, EasyBullet, gun-system. See OPEN_SOURCE.md.

## 1. Free Bow & Arrow System (R6) - FILES-IN-REPO
- Files + partial source review and static scan: [bow-arrow-system/REVIEW.md](bow-arrow-system/REVIEW.md). Source: https://builtbybit.com/resources/free-bow-arrow-system.91392/ (1.1 MB, 2,065 downloads, published 2026-01-26). Demo: https://youtu.be/1He8pOUybGg
- What the files show (not run or tested): mouse/LockCenter and hold gates start aiming; RMB fire readiness depends on the Aim animation stopping, while fast fire depends on a Shoot marker. The one-second fast-shot cooldown is client-side. Server code moves an anchored arrow along an arc and applies 15 damage in its touch handler. This is not validated physical collision or shot eligibility.
- Why it's worth reading: the small client-server split exposes the difference between input readiness, request acceptance, contact and cleanup. The [2026-11-09 review corrections](bow-arrow-system/REVIEW.md) distinguish a transport byte budget from gameplay cooldown, and clock cleanup from arrow cleanup. No complete or working weapon loop is established.
- Candidate use for SOP: a ranged weapon with arc physics.
- Cautions: R6/mouse-only assumptions; no server gameplay shot cooldown; client-sent direction; touch-path, target, cleanup and cancelled-attempt questions. Read the current review, not a fixed finding count. Its per-character bow attachment is not a Tool/equip eligibility system.

## 2. Advanced Wall Run System (R6) - LISTING-ONLY
- **Parked: the owner rejected wallrun.** Preserved as a historical listing, not a current recommendation. Do not reopen it without a new owner request.
- Source: https://builtbybit.com/resources/advanced-wall-run-system.127676/ (101 KB, 323 downloads) Demo: https://youtu.be/Kg1O1IOMuXQ
- What it does (claims): hold jump near any wall or part to attach and run along it, release to leap off diagonally. PID-based wall physics, spring movement, camera tilt and shake, keyboard, controller and mobile through Roblox's Input Action System. One settings module.
- Dependency: built on Sleitnick's RbxUtil packages (Trove, Signal, Spring, PID, Shake, Log). Those are separate licensed packages. Check their licenses before reuse.
- Reviews: one 5-star, one 1-star ("doesn't work", no detail).
- Candidate use: traversal between pillars. Behavior on moving parts is unverified.
- Flags on page: open source, DRM-free, unobfuscated.

## 3. FREE Hoverboard System - LISTING-ONLY
- Source: https://builtbybit.com/resources/free-hoverboard-system.118328/ (181 KB, 437 downloads, published 2026-07-28) Demo: https://youtu.be/GsBUYz-43WU
- Claims: slope physics, smooth floating and movement, model, animations, mobile support, setup video. (Includes a UI. The UI is not why it is here.)
- Candidate use: a movement vehicle. Its slope handling could be worth reading for ground-following logic.

## 4. FREE Mounting & Riding System - LISTING-ONLY
- Source: https://builtbybit.com/resources/free-mounting-riding-system.118327/ (409 KB, 329 downloads, published 2026-07-28) Demo: https://youtu.be/695oy_eA7Z4
- Claims: mount and ride system with wolf models and animations, walk, run and jump, VFX, mobile support.
- Candidate use: rideable creature or mount mechanic. Not an R15 vs R6 statement on the page, so check.

## 5. FREE R15 & R6 Revolver & Knife System - LISTING-ONLY
- Source: https://builtbybit.com/resources/free-r15-r6-revolver-knife-system.118324/ (233 KB, 357 downloads, published 2026-07-28) Demo: https://youtu.be/o_IytCgbLcg is the creator's gun showcase, check it matches.
- Claims: R6 and R15, shooting, reload, knife stab, knife throw, animations, mobile.
- Candidate use: melee and thrown-weapon patterns (the knife throw is a projectile arc too).

## 6. Advanced Flight System (R15 only) - LISTING-ONLY
- Source: https://builtbybit.com/resources/advanced-flight-system.127671/ (395 downloads) Demo: https://youtu.be/YiMBFe3mdJo
- Claims: spring-based flight with momentum, dive and climb, boost, air brake, barrel roll, auto-land, wall-hit knockoff, speed-based camera FOV and shake, limb trails, replicated effects.
- Separate R15 bucket. SOP's rig type is not checked here.

## Not downloaded yet, found on the creator's Discord (listing pages not checked)
Swimming, car driving, fishing, mining, first-person gun, first-person fist combat, wheel spin with data saving, wallstick, slime RNG upgrade tree, murder mystery. Demo videos are listed in RESOURCES.md.
