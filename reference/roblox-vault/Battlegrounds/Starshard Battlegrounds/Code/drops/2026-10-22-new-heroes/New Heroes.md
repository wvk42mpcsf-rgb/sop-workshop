---
tags: [roblox, starshard, heroes, proposal]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
---
# Two hero proposals

Lead Dev's Codex; proposal only against master712150e. These fill gaps in the **nine implemented heroes**, rather than asserting the planned30-hero roster lacks similar roles. Sources: Mirror HeroRegistry, Data/Types, Heroes/Common and Prism; [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc]]. Working names require the team's name-clearance workflow before adoption. No public uniqueness or trademark claim. No registration, remote/schema edits, branch edits or uploads.

## Bellbrace — grounded percussion duelist

An upbeat industrial sound technician in a padded indigo workshop vest, square copper resonator cuffs and short ear defenders; no instrument weapon, lightning, magical symbols or recognizable costume. Muted copper/pale blue accents, rectangular sound baffles rather than full-screen pulses. Role Striker, speed16, Medium, difficulty2. Gap: readable grounded single-target spacing with a deliberate punish window; avoids more teleport/projectile spam.

M1: Knuckle Tap → Cuff Cross → Shoulder Beat → Bass Push, standard3/3/3/4 with Common launcher/slam. Four skills:

| Move | Startup / duration / cooldown | Behavior and counterplay |
|---|---|---|
| Pocket Beat |.25/.55/8s |7damage short strike, .35s stun; blockable, punish missed recovery |
| Low Note |.35/.70/10s |8damage short low sweep, knockback32; no stun chain extension |
| Brace Beat |.20/.30/14s |Self Counter .45s, return4damage via existing Counter status; bait then punish; no invulnerable movement |
| Closing Chord (Ender) |.55/.95/16s |12damage, knockback55, .8s ragdoll, ender=true; obvious cuff compression before hit; blockable |

Surge “Full Measure”: same four move shapes with stronger enders, M1×1.15; no tempo passive, cooldown refund or extra action presses. Audio cues have visual equivalents and use existing voice budgets; no asset IDs supplied.

## Patchwake — self-reliant rescue engineer

A friendly repair specialist with teal canvas coveralls, asymmetric orange tool pouches, white segmented shoulder padding and a folding foam-brace gauntlet. No medical cross/logo or firearm silhouette. Role Support, speed16, Medium, difficulty1. Gap: forgiving raid-survival kit without ally healing/shield stacking that rewards teaming in FFA. All benefits are self-only in this sketch; raid ally support would need a separately approved server mode rule.

M1: Pad Tap → Tool Cuff → Brace Palm → Clear Space, standard3/3/3/4 with Common extenders.

| Move | Startup / duration / cooldown | Behavior and counterplay |
|---|---|---|
| Foam Brace |.20/.30/14s |Self Shield12 for2.5s, no heal; retreat resource, bait it out |
| Clear Lane |.35/.65/9s |7damage forward shove, knockback45, no hard stun |
| Cushion Up |.20/.30/15s |Self Armor20% for1.5s, not immunity; no stacking or ally targeting |
| Packdown (Ender) |.60/1.00/17s |11damage, knockback50, .8s ragdoll, ender=true; short range and long readable windup |

Surge “Ready Again”: four upgraded variants, Shield18/3s, Armor30%/1.5s, stronger shove and15damage Ender. No passive healing, resurrection, shared shields or cooldown reset. Dashes and evasive remain the shared server systems.

## Sketch layout and integration

`src/shared/Data/Heroes/Bellbrace.luau` and `Patchwake.luau` are complete-shaped Types.Hero data sketches. They expect HeroNames.Bellbrace/Patchwake entries at integration, intentionally absent from the live registry. No new server behavior is required for the baseline: built-in Melee/Self, Counter, Armor and Shield only. Existing motifs are reused as provisional budgeted presentation, not a claim of unique animation/VFX completion. CRD should replace with approved art later without inventing unsupported Motif types.

Keep all hit resolution, status lifetimes, ownership, cooldowns, combo caps and Surge multiplier on the server. Common's ordinary M1 finisher follows existing data semantics; the named skill Ender explicitly sets ender=true. Self-status startup labels are animation proposals: current selfStatus applies at move start, not at a delayed hit timestamp. Never imply an actual delayed shield in UI without implementing it.

Before adoption: name/visual clearance; HeroNames and HeroRegistry entries; server behavior registry check; strict compile/typecheck; HeroData/MoveLookup/ComboCap/ComboSim tests for every normal and Surge sequence, counters, crowd scaling and defensive stacking. Validate35/45 caps, armor+shield interactions, repeated server input, invulnerability/KO cleanup, phone silhouette, and bounded cues. Run existing check.sh once integrated. Neither file has been executed, compiled or balanced in Studio here. Damage values are proposed starting points, not certified safe true-combos.
