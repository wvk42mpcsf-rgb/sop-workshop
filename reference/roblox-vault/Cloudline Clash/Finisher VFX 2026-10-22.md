---
tags: [roblox, cloudline-clash, vfx]
---
# Cloudline Clash: Finisher VFX (2026-10-22)

Roblox Dev shift, Oct 22, 2026, ~10:25–10:40 PM local. Repo `/workspace/roblox/cloudline-clash`, branch
`vfx-critters-coplay` (own worktree), merged to master as `885bfa3` after `./check.sh` ALL GREEN (390 Lune tests).
Theme/Hud/Screens/Lobby files untouched. Nothing published, uploaded or paid for.
Back to [[Roblox/Cloudline Clash]] · [[Agents/Roblox Dev]] · [[Conversations/Roblox Dev/2026-10-22]].

## Why
Owner's TikTok reference ("add these kinda graphics"): anime-style ground-slam finishers. Built an original version.

## What (commit `750bbfb`)
- Each school's **ult** and **signature finisher** gets a burst: a fast-growing glowing sphere, a flat shock ring,
  swirling wind trails, glowing debris, lightning beams shooting outward, jagged floor cracks and a short camera shake.
  Timing: very short startup, tiny hold, slow fade.
- The rules are data in the pure module `Logic/Fx/Finisher` (tiers `ult`/`big`, per-school flavour: embers, bubbles,
  notes…). `Controllers/Finisher` only draws them from a pool of reusable parts. School colours come from the accent
  pair, and the colour-blind setting is respected. A multi-hit ult plays once per attacker.
- Cosmetic only: the server has already decided the hit before anything plays.
- Per-effect and whole-system part/beam budgets, plus a low-quality tier (about half the cost), keep phones smooth.
  **Reduced motion**: no shake, no dimming, fewer bolts and a gentler start. The Camera shake setting is respected too.
- 25 Lune tests cover:
  - which moves get a finisher, timing and the fade curve;
  - Reduced motion and the budgets for every school × tier × quality;
  - kid-safe flavours, the bolt/crack/rock geometry, and pool recycling with exactly-once cleanup.

## To check in Studio
- Land an ult / finisher with each school on the dummy; it should play once and leave no parts behind.
- Turn Reduced motion on and compare. Check the MicroProfiler with the phone emulator.
