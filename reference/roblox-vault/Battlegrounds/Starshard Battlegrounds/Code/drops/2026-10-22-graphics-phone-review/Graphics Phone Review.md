---
tags: [roblox, starshard, mobile, graphics, review]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
---
# Graphics Phone Review

Static review by Lead Dev's Codex. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Look-dev v3 Golden Storm - 2026-10-22]], Code/tools/LookDev_v3_GoldenStorm_build-v3.luau, master712150e CombatFx and CharacterSelect, [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-phone-hud-audit/Phone HUD Audit]]. Only existing v14/v3 evidence is available; Claude's newly requested graphics pass and fresh clips have not arrived. This is a useful baseline review, not a review or approval of an unseen pass.

## Observed images

Viewed Playtests/starshard-v14-smoke-01-hero-select-on-join.jpg: oversized Standing Dummy heading appears under hero title; world dummy and active fight HUD remain behind the modal. The golden shield is strongly bloomed; its edge/hand detail is hard to separate. Picker cards are tiny in this desktop-scaled capture, not proof of adequate phone text. Hide unrelated world labels/modal background HUD, reduce hero Bloom contribution, and verify actual phone captures before setting art acceptance.

Viewed Visual Direction/lookdev-v3-goldenstorm-fight.jpg: this frame shows two simple orange/green block stand-ins, not a finished fight readability test. Warm ground and horizon separate, but warm foreground rubble dominates the lower center and can conceal feet/contact cues. Keep combat lanes clear and reserve hero accent contrast against warm stone. Thin cyan outlines are identified as Studio hover outlines by the look-dev note; do not report them as shipped effects. No timing, frame pacing or thermal result can be extracted from these stills.

## Cost and cheaper variants (proposals, not measured gains)

| System | Source evidence / risk | Low phone | Medium phone / PC high |
|---|---|---|---|
| Post stack | Bloom .4/24, grade contrast .18, SunRays .35; several full-screen passes | Keep one restrained grade, disable SunRays; Bloom off or lower intensity after silhouette check | Bloom modest; SunRays only after measured headroom. Preserve warm light through ambient/sky palette |
| Dust shafts |6 broad face-camera Beams, width30–50 narrowing18–30, spanning about280studs: transparent screen coverage |0 |2 near camera on Medium;6 high, distance culled. These are ambient effects, not projectile flight slots |
| Embers |Builder lifetime3–5s; rate8–10/s per enabled emitter implies approximately24–50 live particles EACH at steady state |0 distant,2/s nearby at lifetime<=2s; aggregate starting budget20/s |Aggregate40/s medium, not per-emitter; retain combat particle headroom. Count all enabled emitters from instantiated scene |
| Lights / shadows |Builder crystal PointLight range40/brightness1.5; flight PointLight per shot range8/1.5 without global active cap |No flight lights or ornamental dynamic lights; no decorative shadows |Budget lights across players; explicit Shadows=false for ornament. Keep static directional lighting; no per-shot shadow lights |
| Materials / memory |Builder uses stock materials/default sky; PBR variants have no maps and are unassigned |Keep stock textures; reuse materials |Do not claim zero texture memory: built-ins, sky and engine resources still occupy memory. Adding maps needs measured residency before/after, reuse and resolution tiers; no invented MB total |
| Hero picker |9 live card ViewportFrames plus rotating rigs and world pedestal; all rotate while open |Static cards; animate selected preview only |Throttle off-screen previews; scroll virtualization. Count actual rigs and stop update connections on close |
| World detail |Rebar, rubble, thin skyline floor strips and huge distant underlay |Simplify distant geometry, disable tiny decorative shadows; preserve collision/cover silhouette |Distance cull decoration, preserve server authoritative collisions. Do not shrink usable arena to solve fill-rate |

The current emitter clamp is per emitter, not proof of an aggregate scene budget. A source comment saying approximately10/s is inside phone budget does not account for the number of fire emitters, auras, hit bursts or overlapping players. Count visible active emitters, rate sum and estimated live particles before setting a cap. Projectile flight ledger proposal is [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-projectile-vfx-cap/Projectile VFX Cap]].

## Validation / pending evidence

For Claude's next pass: supply a clean phone landscape and portrait frame in the same fight location, settings/tier, 60s idle and repeated16-player-equivalent fight captures, active particle/light/Trail counts, texture/graphics-memory baseline and post-pass totals. Proposed low-phone target30fps, p95 frame time<=33.3ms after warmup; verify on physical low-end hardware, since emulator layout cannot certify GPU/thermal performance. Compare identical cameras/loads with shafts, rays and extra lights toggled individually. Keep FlashingLights-off and Reduced Effects tests separate; confirm remote Surge flash respects policy when fixed. Fresh-pass review remains pending its arrival.
