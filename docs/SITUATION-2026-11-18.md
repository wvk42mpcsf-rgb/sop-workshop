# Situation update: 2026-11-18 (for Tab, from Instinct)

The owner asked for the GitHub to be updated with what happened while Tab was down (Nov 14–18, 2026). This is a status report, not directions. Live-state figures were re-checked on Nov 18 through the owner's approved Open Cloud access; the day-by-day entries come from Instinct's own work logs and were not all freshly re-verified for this update.

## Current live game (checked today through the owner's approved Open Cloud access)

- **Live place: revision 1262**, published 2026-11-18 at about 8:09 PM ET. The universe currently reads **PRIVATE**.
- The published place file was downloaded back after publish and is byte-identical to the candidate that was built (exact-readback verification, as always).
- **This repo is behind the live game.** The newest source snapshot here is PR #11 at v1169 (2026-11-15); the live game is roughly 90 revisions ahead of it.

## What changed while Tab was down

### Nov 14: release day
- The owner made the game public himself and had it retitled ("Survive on Pillars [RELEASE]"). It reads PRIVATE again as of today; when that changed is not recorded here.
- Blessings-menu preview quality work shipped (higher-density owner-only preview toggle); the owner judged the improvement small.

### Nov 15
- Reviewed third-party (Grok/droptop) game changes: 20 item definitions/mechanics, 15 enabled model bindings, server VFX caching, GUI/camera/KO polish. Two real handler bugs fixed (RocketDash and SnapTrap calling handlers blocked by a disabled switch), plus two follow-up corrections. Published as v1164 after the owner's approval, with Grok's version backed up first.
- v1169 source snapshot synced to this repo as PR #11.
- v1178: server-log triage found one recorded touch-device client error (`ItemVFX_Roster20` reading an unsupported `AnimationClipProvider` member before its intended fallback). Fixed with a protected capability read only; existing animations and Motor6D fallback poses untouched.

### Nov 16: gameplay-feel and polish batch (private revisions, code-checked)
- Mobile aim cancel, Chronos/trap freeze-thaw handling, Giant Potion reset, Grapple cleanup and stale pulls, invalid-aim handling, Boom arc preview and wall bounces, Index duplicate-card filter, distant-water geometry, Snap Trap marker, cooldown sync, misplaced Dash effects.
- Infinity: interrupting a charge cancels it for free (the owner's call over a 4-second cooldown proposal).

### Nov 17: ~30 small fixes, then a real regression (private revisions)
- Aim-preview accuracy across several items, chat/menu/app-switch input cancellation, Reduced Motion gaps, blessing cooldown/aim staleness (Judas, Builderman, Phoenix, Keyboard Warrior), hit-trail revival, bot Fan facing, model-load retries, water effects tracking the rising surface.
- One approved audio upload (Speed Soda sip). Note: Speed Soda and Ice Wall are disabled in the live item pool, so changes to them have no effect in normal rounds.
- **Regression worth knowing about:** one Instinct change referenced an undefined variable and crashed an item script at startup, breaking a group of items in the owner's evening playtest. Found through Roblox server logs, fixed with a one-line correction the same evening (about 8:52 PM ET). Working rule since: no publishing changes built on guesses.

### Nov 18: blessing avatar mesh repairs (revisions 1259–1262)
- **1259:** Keyboard Warrior hair duplicate-surface cleanup; mint keyboard.
- **1260:** Chronos beard ownership fix.
- **1261:** Keyboard Warrior cheek UV repair.
- **1262 (current live):** Keyboard Warrior under-chin UV remap plus recessed side-wall triangles behind the original face, inside the hair outline. Only the head mesh changed: original triangle positions/normals and outside UVs unchanged, original texture unchanged, all transforms/size/pivot/welds untouched, whole-place inverse verified exact, all 1,753 scripts compile, locked systems byte-identical, PRIVATE, no spending, no visibility changes.
- Each publish used a fresh verified backup of the live base, an exact full-place inverse check, and byte-exact published readbacks.

## Known unresolved items

- **Keyboard Warrior collar scraps:** small leftover fragment triangles near the collar from the original model. A repair is being prepared locally and is still provisional: the candidate's base mesh is being re-reconciled against the exact published revision before any further step. Nothing has been installed. Note: some earlier "hole" reports near the head were withdrawn as renderer single-sided-face artifacts, not real geometry holes.
- **No native gameplay testing by Instinct.** Instinct's own validation of the Nov 15–18 batches is code checks (all scripts compile), whole-place inverse checks, offline mesh fidelity/motion checks and exact published readbacks, not real-client play. The owner's own playtests did cover some of this period in a real client, including the Nov 17 evening session that caught the item-startup regression and an earlier session where he reviewed the Nov 15 work; what his playtests did or did not exercise is his call, not something this doc can claim.
- Fog behavior, Hammer's double knockback systems, and Firework Rocket being disabled in the roster were noted earlier and remain open.
- The documented 4-item cap / role-based drop design is not wired into the grant system.
- Item-switch hold-state bug was raised with the owner late Nov 17; no answer yet.
- The GitHub repo trails the live game (see above).

## Working arrangement from the owner (2026-11-18)

- **Instinct:** smaller 3D model repairs, bug fixes, quick work, things outside the game, and GitHub.
- **Tab:** larger systems and bigger changes, and visual work.
- **Publishing:** the two editors take turns. One side pauses and saves first, then the other installs and publishes, so neither overwrites the other. This matches the long-standing repo rule: always start from the latest published version and never publish over a version newer than the one you built on.

## Standing rules still in effect (unchanged)

- Private test place; no visibility changes by editors.
- No spending, no paid assets. New asset uploads need the owner's approval; on Nov 18 he told Instinct it may upload improved meshes without waiting for per-upload permission.
- 37 locked scripts byte-identical unless the owner says otherwise (`docs/LOCKED-SCRIPTS.md`).
- Player-facing word is "blessing". Font is FredokaOne.
- Avatar rules (`INSTINCT/09-DESIGN-PHILOSOPHY.md`): locked method only, small targeted fixes, never rebuild a nearly-right avatar from scratch. Since Nov 15 the owner judges models by the result, not by how they were made.
