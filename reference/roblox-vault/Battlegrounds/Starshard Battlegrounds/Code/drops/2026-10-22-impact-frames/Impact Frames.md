---
tags: [roblox, starshard, code, vfx, design]
created: 2026-10-22
updated: 2026-10-22
owner: Codex
---
# Impact frames proposal

Design-only proposal for an optional, brief client-side color grade at major confirmed impacts. This note does not add runtime code. Use the merged master VFX budget and current `FeelLogic.HeroFeel` roster as the integration references: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Mirror/MANIFEST.txt]] and [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-herofeel-roster/HeroFeel Roster]]. Presentation recommendations and accessibility constraints are in [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Reference Breakdown - Presentation and Impact 2026-10-22]].

## Trigger and ownership

- Trigger only for a server-confirmed `Ender` hit or guard break. Ordinary Heavy hits, blocked hits, parries, immune hits, whiffs and client prediction do not trigger it.
- If one combat event carries both the Ender and guard-break labels, treat it as one cue. Deduplicate on the authoritative event identifier before consuming budget.
- Limit to **2 cues per second per client**, using a rolling one-second window. Route each request through `VfxBudget.claim` (or its current equivalent); a denied request has no fallback overlay.
- A single client-side controller owns one reusable `ColorCorrectionEffect` under `Lighting`. It briefly tweens the effect and restores neutral values. Never create a new post-effect per hit; don't change global lighting settings or any server state.

## Strength and duration by visual tier

Frames are presentation targets at 60 fps; durations should be time-based so they remain bounded at other frame rates. Start from the corresponding tier's hero accent below, blended toward neutral rather than toward white.

| Tier | Duration | Suggested ColorCorrection values at peak | Use |
|---|---:|---|---|
| Light / 40 ms hit-stop | 1 frame (~17 ms) | `TintColor` = accent blended 85% toward neutral; `Saturation` 0.05; `Contrast` 0.04; `Brightness` 0 | Smallest Ender cue only; do not apply to ordinary Light hits. |
| Heavy / 90 ms hit-stop | 2 frames (~33 ms) | `TintColor` = accent blended 70% toward neutral; `Saturation` 0.10; `Contrast` 0.07; `Brightness` 0 | Reserved for an Ender-flagged Heavy event or guard break, never every Heavy hit. |
| Ender / 140 ms hit-stop | 3 frames (~50 ms) | `TintColor` = accent blended 55% toward neutral; `Saturation` 0.15; `Contrast` 0.10; `Brightness` 0 | Strongest allowed frame, still color-tinted and restrained. |

Values are initial art-direction bounds, not measured device results. Keep `Brightness` at zero; no full-white flash, negative/inverted frame, rapid alternation, or repeated pulse. Ease in quickly and restore neutral over the remainder of the brief cue. The impact-frame lifetime must not extend hit-stop or alter its 40/90/140 ms timing. If both effects overlap, the cue can begin with the hit-stop, but it remains independently budgeted and must never add a second freeze.

## Accessibility and settings

- **Flashing Lights off:** do not create or tween the `ColorCorrectionEffect`; keep the rest of the hit feedback and hit audio unchanged.
- **Reduced Effects on:** suppress impact frames entirely. This keeps the setting's simplified visual behavior clear. HitAudio remains enabled and continues using the server Weight and existing voice cap; Reduced Effects must not mute it.
- Respect the budget denial, local settings, and quality tier before changing any effect property. On low quality / phone, skip the grade if it cannot be applied without creating an instance or competing with another active grade.
- A settings change to Flashing Lights off during a cue cancels it immediately and restores neutral values. Character death, character removal, or controller teardown also cancels and cleans up the single owned effect.

## Per-hero accent colors

Use the existing hero's accent as the subtle tint, not a literal screen-filling color. For registered entries, resolve palette keys from `FeelLogic.HeroFeel` at runtime; don't duplicate RGB values in the caller. The colors below name the roster's proposed accent for design review and must be mapped to the current palette key during implementation.

| Hero / roster entry | Accent cue |
|---|---|
| Rubblefist (`Stone`) | Jade, from its existing palette accent |
| Cinderstreak (`Ember`) | Ember glow `#FF683D` |
| Shieldwright / Shield | Sunrise gold `#FFD45C` |
| Prismshade / Prism | Pale aqua `#8FF5F0` |
| Jadewind / Tenfold | Teal `#4FE3D0` |
| Talonix | Indigo-violet `#7A6BFF` |
| Ferrovane | Iron-blue `#5F8FFF` |
| Hexcharge | Hot pink `#FF4FB8` |
| Skipstep / Hopscotch | Blue `#4F8BFF` |
| Stormanvil | Cyan `#48E6FF` |
| Stretchwise | Lime `#A6FF3C` |
| Tinyquake | Ruby-orange `#FF4A3A` |
| Aegiswing | Sky blue `#67C3FF` |
| Nightwire | Violet `#A96BFF` |
| Hoaxlight | Gold-green `#C8E84A` |
| Lensflare | Amber `#FFB020` |
| Thoughtwell | Lavender `#C7A8FF` |
| Frostgrip | Icy white `#DFF6FF` |
| Grizzlehold | Crimson-orange `#FF6040` |
| Sunward | Gold `#FFD76A` (Surge accent indigo `#7B7BFF`) |
| Brawnsage | Teal `#3FE0C8` |
| Skyriven | Lime-teal `#6FFFC8` |
| Summit | Snow white `#F2FBFF` |
| Flicker | Static silver `#D8DDE6` |
| Facet | Its own registered palette accent; roster has no fixed RGB value |
| Tidecrown | Sea green `#3FE0A0` |

The roster proposal includes 26 showcases, while the current bound table may contain fewer registered heroes. Do not add a synthetic hero id or force an unregistered entry to use another hero's cue. Unknown/unbound hero accent falls back to the neutral grade or no cue.

## Phone and verification checklist

- Keep exactly one reusable post-effect and at most one active impact-frame tween per local client; a newer accepted event cancels/replaces the old tween instead of stacking grades.
- Respect the existing quality/Reduced Effects gates and VfxBudget claim. There is no extra Highlight, particle, Beam or Trail allocation for this cue.
- On a real low-end phone, check an Ender/guard-break sequence at the 2-per-second cap with hit-stop, shake, Surge and particles active. Confirm color remains readable, no whiteout or lingering grade occurs, and frame-time impact is negligible. The emulator is not a substitute for device memory/performance checks.
- Test Flashing Lights off, Reduced Effects on, budget denial, simultaneous Ender+guard-break deduplication, and teardown during an active tween. Confirm hit audio continues with Reduced Effects.

**Status:** proposal only. No branch files changed; no code or tests were added or run, and no Studio/device verification was performed.
