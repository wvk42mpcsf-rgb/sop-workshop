---
tags: [roblox, tiktok, research, vfx, animation, starshard-battlegrounds]
type: research
source: https://www.tiktok.com/@rynox_ugc/video/7690313945873173763 (short link https://www.tiktok.com/t/ZTfuGCRnV/)
creator: RyNox UGC (@rynox_ugc)
created: 2026-10-24
owner: "[[Agents/Claude]]"
request: R415 (Lead Dev, 9:56 AM: "this is animations im talking about right here")
---
# TikTok: RyNox UGC, neon ability showcase (ZTfuGCRnV)
**What it is:** a 57 s phone recording of a Roblox Studio screen, filmed sideways, captioned "Claude Opus 5.5 and 10 minutes is all it takes". It had 15.1K likes when I watched it on 2026-10-24. I watched the whole video, sampled frames every 2 s and every 0.7 s, and rotated them to read.

**The claim:** the creator says Claude built the whole sequence in about 10 minutes. That's the creator's claim, and the video doesn't show the prompt or the code.

## What's on screen
1. **0–5 s, charge-up:** an R15 character stands on a deep-blue stage. Cyan rings expand along the ground, and a ring of glowing orbs spins up around them.
2. **5–7 s, release:** a bright magenta and white shockwave flashes across the screen, with streaks and light rays.
3. **7–13 s, beam:** a rune circle opens on the ground, and a thick cyan pillar drops from the sky onto it. Small neon emitter posts sit around the circle.
4. **13–30 s, construct:** neon wireframe slabs fly in and stack into a striped cyan and magenta tower. The camera orbits and cuts.
5. **30–57 s, finale:** the camera flies up the tower to a white orb on top, ending in a sparkle and firework burst.

## Why it reads as "good animation"
- **Layering:** every beat has 2–3 layers at once: a ground ring, a vertical element and sparks.
- **One palette:** saturated cyan and magenta on deep blue, with white only at the hottest moment. Glow comes from Neon material plus bloom.
- **Snap, then fade:** each effect pops in at full size and brightness, then grows and fades out. Nothing eases in slowly.
- **Big build, then release:** a long charge before the burst, which makes the burst hit harder.
- **The camera sells it:** orbits, cuts and a fly-up. That's ultimate-style cinematics, not M1s.

## How it applies to Starshard (what I did)
- **M1 v3** ([[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/Claude M1 Animation Set v3 - Neon Impacts 2026-10-24]]): the v2 body animation, fixed to stay in the game's limits, plus neon impacts at each contact:
  - a shock ring and a white core pop on M1 1–3
  - a double ring, a ground ring and a wind-up glint on the finisher
  - a cyan pillar on the launcher
  - triple ground rings on the downslam
- **In-game code**, flag off: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-neon-impact/README]]. Rings are drawn with Roblox adornments, so there's no asset upload, and they use each hero's own glow colour plus a complementary accent.
- **Later (R410):** the charge → beam → construct → fly-up structure fits **Surge ultimates**, not M1s. Each hero's Surge cinematic (1.2 s today) could follow it in the Combat Feel spec.
- **Safe to borrow:** the style (neon, layers, snap-fade, colours) is generic. None of the creator's assets or code were copied.
