---
tags: [roblox, starshard, code, vfx, design]
created: 2026-10-22
updated: 2026-10-22
owner: Codex
---
# FeelLogic.HeroFeel roster proposal

Design-only proposal for extending the branch's `FeelLogic.HeroFeel` table. It adds the 24 showcased heroes other than the already integrated Rubblefist (`Stone`) and Cinderstreak (`Ember`). No runtime code or branch files were changed.

Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/feel-integration/BRANCH]] (R138, `c2826d7`), [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc]], [[Roblox/Battlegrounds/Starshard Battlegrounds/VFX Mockups/Hero Showcase]], and [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Visual Direction Plan]]. The branch snapshot only includes feel code and not the full hero registry/move data, so it does not expose the remaining heroes' real skill IDs or allow me to calculate their numeric first-impact times. The proposed per-hero motifs and cue colors below are design values; at integration, bind cues only to real namespaced IDs and obtain every wind-up duration via `MoveLookup.firstImpact(move)`. Do not paste invented time constants or synthetic move IDs into runtime code.

## Shared move-weight and audio rule

For every listed hero (same §7 behavior already implemented by the branch):

- M1 chain indices 1 through n-1: **Light**, 40 ms; last M1, launcher, downslam, and ordinary skill hits: **Heavy**, 90 ms; any hit marked `ender`: **Ender**, 140 ms.
- Blocked, parried and immune HitFx stay **Light**, 40 ms, regardless of the underlying move. Guard break is **Ender**.
- HitAudio uses server `HitFx.Weight`; these existing shared snap/body/tail multipliers apply to every hero: **Light** `{0.8, 0.72, 0.45}`, **Heavy** `{1, 1, 0.85}`, **Ender** `{1.15, 1.25, 1.2}` (array order: Snap, Body, Tail; from `Config.Feel.Audio.Scales` in R138). Each row below inherits these layer weights; hero-specific sound tint is not proposed. Keep pitch/volume variance shared so the roster does not require more voices/assets.
- Wind-up color is the hero's own palette accent. Wind-up duration comes from `MoveLookup.firstImpact(move)`; skip a hero cue when the move has no first impact. Only add a bespoke cue to moves whose first impact is slow enough to read (current generic threshold is 0.25 s), unless a distinct move telegraph is specifically approved.

## Per-hero entries

Budget ask format: `Highlight / Trail / particles per cue`. These are upper-bound requests to the existing quality-aware VfxBudget, not extra allocations. Low quality or Reduced Effects may reduce any request to zero. Use `DepthMode.Occluded`; use pooled Beam/Trail instances, no new Highlight per event. “None” means no custom hero request; generic move feedback can still run.

| Hero ID | Isolated motif and cue color | Wind-up focus (firstImpact source) | VFX ask (H/T/P) | Audio/tier note |
|---|---|---|---|---|
| Shieldwright | Sunrise hex shield; warm gold `#FFD45C` | Shield raise, shield-charge skill, and Surge start; buckler glint, not a full ring | 1 / 1 / 2 | Shared hit tiers; shield bash Heavy, ender-tagged counter Ender |
| Stormanvil | Anvil + branching storm bolt; cyan `#48E6FF` | Maul overhead and storm-call skill; brief cloud gather | 1 / 1 / 3 | Heavy maul contacts; Ender only on designated finisher |
| Stretchwise | Elastic loops/formula arcs; lime `#A6FF3C` | Stretch-release strikes and long-range elastic cast | 0 / 1 / 2 | Light rapid hits; Heavy on launcher/skill per shared rule |
| Tinyquake | Mechanical dial + expanding concentric ground pulse; ruby-orange `#FF4A3A` | Growth beat and impact landing; never scale screen UI or other players | 1 / 0 / 2 | Growth itself is not a hit; hit tiers stay move-data driven |
| Aegiswing | Kite-chevron and feather streak; sky blue `#67C3FF` | Wing-assisted dash strike and shield dive | 1 / 1 / 2 | Dash taps Light; dive/skills Heavy, ender flag Ender |
| Nightwire | Twin crossing wire arcs; violet `#A96BFF` | Whip cast and wire-pull release; thin short Trails only | 0 / 2 / 1 | Multi-hit contacts follow each server hit's Weight |
| Prismshade | Hexagonal refraction facets; pale aqua `#8FF5F0` | Barrier raise and prism burst; avoid persistent transparency overlays | 1 / 0 / 2 | Guard/counter soft kinds remain Light; damaging skills Heavy |
| Hexcharge | Floating hex tokens + kinetic spark; hot pink `#FF4FB8` | Charged token throw and staff release; no card-like shapes | 0 / 1 / 2 | Projectile hits use server Weight; Surge finisher may be Ender |
| Jadewind (`Tenfold`) | Cyclone spear ribbons; teal `#4FE3D0` with white/silver | Spear thrust, cyclone pull and Spiral Gale; no rings, halos, staff or fans | 0 / 2 / 2 | Quick thrust chain Light; skills Heavy; ender-marked gale Ender |
| Ferrovane | Magnetic iron filings + separate floating plate motif; iron-blue `#5F8FFF` | Plate draw, polarity flip and metal throw; never inherit Rubblefist/Stone cues | 0 / 1 / 2 | Throws Heavy; keep per-hit server Weight for routed hits |
| Hoaxlight | Diamond prism + playful confetti; gold-green `#C8E84A` | Illusion reveal, decoy swap and trick strike | 0 / 0 / 2 | Feint with no hit has no hit audio; actual contact uses server tier |
| Lensflare | Camera aperture blades + amber beam glint; `#FFB020` | Lens charge and focused beam release; no full-screen flash | 0 / 0 / 2 | Beam hit Heavy; Ender only if move data marks it |
| Thoughtwell | Soft lavender thought ripple; `#C7A8FF` | Hover-chair pulse, telekinetic lift and thought-wave | 0 / 0 / 2 | Support-only effects have no hit sound; damaging hits follow Weight |
| Frostgrip | Angular frost crystal on gauntlet; icy white `#DFF6FF` | Ice-gauntlet wind-up and frozen-ground strike; no screen frost overlay | 1 / 0 / 2 | Heavy strike Heavy; any designated shatter ender Ender |
| Grizzlehold | Rounded paw-print + crimson/gold impact dust; `#FF6040` | Big wrestler shoulder/load-up and slam | 1 / 0 / 3 | Slam Heavy or Ender from hit data; no extra audio layer |
| Talonix | Hex-tech drone marks; indigo-violet `#7A6BFF` | Drone mark and claw dash; avoid persistent target Highlights | 0 / 1 / 2 | M1 chain Light until finisher; drone cage uses move hit weights |
| Sunward | Open sunburst spokes; gold `#FFD76A` (Surge indigo `#7B7BFF`) | Sun charge / release; Sunhush switches only this hero's accent | 1 / 0 / 2 | Solar hits Heavy; Surge Ender only when hit is marked ender |
| Brawnsage | Lime formula orbit with book-page flutter; teal `#3FE0C8` | Bound-in and book-assisted impact | 0 / 1 / 2 | Fast chain Light; Heavy on launcher/skill |
| Skyriven | Forward chevrons + short flight streak; lime-teal `#6FFFC8` | Jetpack strike/dive; Scoutlet can add one short Trail, no target Highlight | 0 / 1 / 2 | Dash strike Light or Heavy by move's actual chain position |
| Summit | Mountain peak + snow dust; white `#F2FBFF` | Staff lift and grounded mountain slam; restrained particles against bright arena | 1 / 0 / 2 | Staff chain follows shared tiers; slam Ender only if data says so |
| Skipstep (`Hopscotch`) | Blue star confetti; `#4F8BFF` | Teleport arrival and acrobatic drop; star particles, never smoke/brimstone | 0 / 0 / 2 | Teleport has no hit audio; arrival attack uses server Weight |
| Flicker | Broken scan-line slices; static silver `#D8DDE6` | Phase-in strike; brief silhouette edge only, no repeated strobe | 0 / 0 / 1 | Use normal hit audio; no extra glitch sound stack |
| Facet | Faceted crystal with restrained hue shift; sample current hero palette | Disguise reveal and crystal strike; color shift local to Facet | 1 / 0 / 1 | Shared tiers; no hue-driven audio changes |
| Tidecrown | Curling sea-wave + bubbles; sea green `#3FE0A0` | Spear thrust, fin dash and wave arrival | 0 / 1 / 2 | Multi-hit sequence follows authoritative per-hit Weight |

## Integration checklist

1. Confirm current hero IDs and move IDs from the actual registry/data branch; names above are display-concept guidance, not permission to rename IDs.
2. Store entries in the existing `FeelLogic.HeroFeel` table keyed by stable hero ID, never by motif. This prevents shared motif collisions such as Ferrovane and Rubblefist.
3. For every custom wind-up, resolve the real move and call `MoveLookup.firstImpact(move)`; do not store copied seconds in the feel entry. Respect the branch's single-cue selection so a hero cue replaces, rather than stacks with, a generic slow-startup cue.
4. Preserve server Weight, soft-kind 40 ms behavior, audio voice caps, VfxBudget quality caps and Reduced Effects. Cosmetics must not touch hit outcomes, movement, physics or the server.
5. Add pure cases when runtime entries are implemented: real hero and move IDs, no motif bleed, all wind-ups use resolvable moves, and budgets are bounded.

**Verification:** documentation-only review against the available R138 snapshot and roster/showcase notes. No code/tests/Studio run; no branch changes.

