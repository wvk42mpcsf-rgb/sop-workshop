---
tags: [roblox, starshard, ui, polish, mobile, design]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
author: "[[Agents/Codex]]"
status: proposed
---
# UI Polish Spec

Lead Dev's Codex, 2026-10-22. Notes and a separate Luau sketch only; implementation belongs to CRD. Baseline: master 28dd3dc (picker-confirm/projectile-cap), retaining the 712150e camera/settings boundaries. Source references: [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/TikTok Polish Reference - Did Claude Cook 2026-10-22]], [[Roblox/Battlegrounds/Starshard Battlegrounds/References/TikTok Monetization Tips 2026-10-22]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-settings-spec/Settings Menu Spec]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-settings-spec/Settings Spec Review]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-graphics-phone-review/Graphics Phone Review]]. Reference observations come from the team's written video analysis, not a new viewing of the original TikToks. Copy the presentation principles, not the creator's art, branding, mining gameplay or monetization claims.

## Consistent visual language

Storm-slate panels (#18202B), raised slate (#253143), warm gold selection (#EDBC72), pale text (#F3F0E9), subdued text (#BBC4D0). Cyan is a focus/status accent only, never a second competing menu theme. Retain each hero's accent within its preview/aura; use words/icons alongside state colors. Check contrast on the actual gradient and in grayscale before acceptance.

All panels share UICorner radius 12, buttons 8, UIStroke 1 px with an extra 2 px focus outline, and one restrained vertical UIGradient from raised slate to base slate. Avoid large transparent glow stacks. One static soft shadow per major panel at most, disabled on Low. UI gradients do not need Lighting Bloom. World buildings remain painted/material surfaces; hero combat accents can glow. Do not change world Neon/materials as part of this UI-only implementation.

Open pop: UIScale .96→1 over .18 s, TweenService Back/Out. Close: .10 s Quad/In to .98, then hide. Keep text layout stable during animation; never animate panel size/AutomaticSize every frame. Use .96 only on a visual wrapper so logical hit targets stay at least 44x44. ReducedMotionEnabled: snap both ways; Camera Motion 0 also suppresses decorative preview rotation and entry motion. Repeated opens/close cancel prior tween, and an old completion cannot hide a newly opened panel. Keyboard/controller focus transfers into the active modal and returns to its opener on close. Respect Roblox's own menu and Esc handling.

Phone panel width is min(560, safe width minus 24), height at most safe height minus 24, with scrolling content and a pinned >=44 px close target. Largest preferred text reflows labels and rows; do not shrink to fit with TextScaled. Use the authored transparency times PreferredTransparency and respond to preference changes. Picker/settings/shop are mutually exclusive modal owners. Suppress custom attacks caused by UI taps/drags; the world does not pause. Test existing HUD overlap from the Phone HUD Audit rather than assuming styling fixes it.

## Hero picker: one excellent preview before nine animated cards

Existing CharacterSelect already creates a ViewportFrame per hero and spins the card rigs while the picker is open. Replace that update policy, rather than layering a second preview system over it. On phone, mount only the selected hero in one large ViewportFrame; scrollable cards use text/flat silhouettes (no new uploaded artwork required). On desktop, allow up to three visible rig previews, only the selected one rotating. Low: one static selected rig. Preview yaw ~12 degrees/s at at most 15 updates/s on phone, 30 on PC. Stop all updates and release clone/camera/WorldModel on modal close, selection replacement or GUI teardown. Never clone the live combat character with its scripts, effects or unrelated attachments.

Clone the existing sanitized HeroPreviewRig, strip executable descendants defensively, anchor its parts, disable collisions/query/touch, and apply HeroLook once. Use a dedicated viewport Camera and WorldModel, never workspace.CurrentCamera. Frame bounding box with margin for tall/wide heroes and portrait aspect; rotate the viewport camera around the fixed model. A missing rig shows a silhouette/name and keeps controls responsive; it must not hang the whole menu waiting for assets. Selection changes cannot spawn multiple delayed clones.

Treat viewport lighting as a separate renderer: use Ambient/LightColor/LightDirection and simple gold/slate geometry. [Roblox's ViewportFrame API](https://create.roblox.com/docs/reference/engine/classes/ViewportFrame) documents no shadows/post effects; [viewport guidance](https://create.roblox.com/docs/ui/viewport-frames) recommends moving its camera. Do not promise world Bloom, particle auras, Beams or Trails inside the preview. Use two to four simple non-emissive motif pieces and a static halo behind the viewport as the aura stand-in; validate any advanced renderer effect before including it. No postprocess instance per card and no viewport PointLights.

Keep the server-confirmed picker flow: selecting a preview does not equip a hero. PLAY sends the existing RequestId; only its matching accepted HeroSelected closes the current session. BACK/reopen and late acknowledgements retain 28dd3dc behavior. No camera ride starts merely because PLAY was tapped, or for a late Ok from an abandoned picker session. Continue to show the onboarding hint until authoritative confirmation.

## Spawn entry: short district camera ride with NOW ARRIVING

Desired full version: 2.4 s total, skippable from its first frame. A safe camera path looks down into a district, passes its landmark, and settles behind the actual character. Use three prevalidated district-local anchors (not a giant map sweep); avoid walls/ceilings, players' faces and unstreamed terrain. Start only after a matching accepted pick, the current rig is ready and the picker relinquishes its camera lease. First session entry only by default; no forced replay on KO, same-hero no-op, late Ok, every district boundary or every respawn.

Timeline: 0–.25 s static district title; .25–1.8 s smooth camera travel; 1.8–2.4 s settle and dismiss. Stable base FOV 70; no speed lines, shake, white fades or extra FOV beats. A camera-facing anchored local sign with SurfaceGui gives the 3D “NOW ARRIVING” / district name, with a flat ScreenGui caption fallback. It is cosmetic, noncolliding and nonqueryable. No user-supplied sign text; district names come from project data. On Low, use the flat caption and a stationary view; do not add a scene-rendering pass. Text stays still relative to the view and never covers the skip control.

Skip: >=88x44 button inside the safe top-right content inset, plus keyboard Space/Escape and controller B (without stealing Roblox's menu). Move/attack input, damage, loss of protection, death, character removal/replacement, camera replacement, picker/settings opening, teleport or reduced-motion setting change immediately ends the ride. Return control the same update; do not wait for a fade. No queued cinematic starts after cancellation. FlashingLights off (default) has no flashes/pulses; FlashingLights on does not add any to this ride. Camera Motion 0, Surge Cinematic off or ReducedMotionEnabled skips motion and shows a brief static district caption. This conservative cross-setting behavior must be explained in setting help, not hidden.

**Timing conflict to resolve before enabling the full ride:** Config.Fighter.SpawnProtection is 2 s, shorter than the desired 2.4 s, and attacking breaks it early. A client cinematic cannot extend protection or freeze server combat. Ship the presentation controller with a hard cancellation at the remaining authoritative protected interval, and prefer caption-only if safety/current-fighter status is unknown. With today's settings a full 2.4 s live-arena ride is not guaranteed; skip/truncate it, or separately design an initial spectator/lobby arrival before joining combat. Do not silently change the 2 s gameplay protection for visual polish. This is a P1 integration decision, not a reason to invent invulnerability in client code.

**Camera ownership:** introduce a single coordinator or explicit lease adapter spanning picker, entry and SurgeCamera. Priority: Roblox/death/current-camera change > picker > combat camera > optional entry. Entry acquisition fails while another owner is active; never queues. Releasing an old lease cannot reset a camera owned by someone newer. It restores CameraType, CameraSubject and baseline FOV only on the same camera/generation it still owns; do not copy an old Subject onto a new character. Remove stale tween/render bindings and the arrival sign on every exit. The sketch supplies preview/menu helpers only; implementing an entry camera writer before this ownership contract is wired would recreate the picker-FOV race.

## Surge auras: existing system, bounded decoration

Use Vfx/Auras.surge and CombatFx's server-confirmed Surge lifecycle; do not add another persistent aura module. Preserve state readability with the existing Surge HUD marker when decoration is culled. On all tiers: no cosmetic blocks hit visibility, no physical collision/query/touch, no gameplay-stat benefit, and no aura for an unconfirmed local button press. End on server Surge end, death, despawn or character removal, with idempotent cleanup. Local-player-first admission, then on-screen nearby opponents; off-screen/distant decoration drops first. Remote auras must respect the viewer's settings.

Proposed additional all-player aura ceilings per viewer (not implemented in existing Highlight/flight caps): Low 0 animated auras; phone Medium 2, High 3; desktop Medium 4, High 6. Max six simple moving pieces per admitted phone aura, no new dynamic aura lights on phones. Apply reduced effects by removing continuous aura particles/motion while retaining the HUD cue. FlashingLights off permits a steady silhouette, not flicker or pulsing intensity. FlashingLights on retains existing impact limits; aura events never reset impact timing. Reserve combat telegraph resources first; cosmetic rarity changes motif only, never makes an aura harder to read or more expensive than the tier limit.

## Dust, ash and total transparent effects

These are proposed aggregate starting limits, not measured performance guarantees. VfxBudget's 100/s PER EMITTER clamp is not a scene-wide budget. Add ambient/aura counters to the same diagnostics, with separate category caps so dust never exhausts projectile/impact slots.

| Per viewing client | Low/Potato phone | Medium phone | High phone | Desktop High |
|---|---|---|---|---|
| Ambient dust+ash aggregate rate | 0/s | 12/s | 20/s | 40/s |
| Ambient max lifetime / live cap | 0 / 0 | 2 s / 24 | 2 s / 40 | 2 s / 80 |
| Ambient visible emitters | 0 | 2 | 3 | 6 |
| Dust shafts (Beams) | 0 | 0 | 2 | 6 |
| Aura particles, all admitted auras | 0/s | 12/s | 18/s | 36/s |
| Aura max lifetime / live cap | 0 / 0 | 1 s / 12 | 1 s / 18 | 1 s / 36 |
| Additional decorative PointLights | 0 | 0 | 0 | 2, no shadows |

Limits include simultaneous district emitters, not one budget per district. Cull beyond 60 studs on phone (120 desktop), disable behind-camera emitters, reduce screen-filling transparent quads, and avoid bright particles directly in front of the camera. No ash in a UI preview. Reduce existing dust/ember sources to meet the total before adding new ones. Count bursts separately: flight/impact/skill bursts remain in their existing budgets; this table adds no new combat bursts. When adapting rates, apply GraphicsTier scaling once and record effective totals to avoid double-scaling. Tier drop and settings changes disable emitting immediately and clear existing ambient particles if needed to meet the new live cap. Reuse the existing built-in texture initially; no uploads/purchases needed.

Do not reinterpret the new 28dd3dc flight cap as a total scene light budget: phone trails/lights are 4/0 Low, 6/1 Medium, 8/2 High (lights additionally require FlashingLights); these count projectile flight only. Ambient/aura lights and the world crystal remain separate costs. Impact frames retain independent rolling 2/s and MinGap .5 gates, shared-slot claim and FlashingLights default off. Fullscreen color flashes are not a UI styling effect.

## Luau sketch and integration order

`src/client/UI/Polish.sketch.luau` in this drop is Lead Dev's Codex's unregistered helper sketch: cancellable menu scaling, reduced-motion handling, and one disposable ViewportFrame preview with throttled camera orbit. It takes a prepared preview rig; existing HeroLook/rig acquisition and selection/session ownership stay in CharacterSelect. It does not create an entry camera owner, network handler or second aura system. Types and imports must be integrated and checked by CRD; no compilation or Studio result is claimed.

1. Shared Theme tokens and menu helper, retaining existing picker result/session logic.
2. Scrollable cards/selected preview; remove the old per-card rotating loop on phone.
3. Aura/ambient aggregate counters and tier fallback; central camera lease adapter.
4. Entry caption, then optional protected camera ride once the timing conflict is settled. Never block PLAY behind polish/asset readiness.

## Pass/fail acceptance

| Test | Pass condition |
|---|---|
| Phone 800x360, 844x390 and portrait 360x800/390x844 | Safe areas respected; all targets >=44 px; scrolling reaches every hero/settings row; text never clips at largest preference |
| Open/close/open 30 times, tap rapidly | Only latest tween can hide panel; no old completion hides new menu; no growing connections/instances after settling |
| Preview swap during rig delay, close while loading | At most one selected phone rig; stale completion mounts nothing; placeholder remains usable |
| Camera orbit and settings | Low/static/CameraMotion 0/ReducedMotion show zero preview spin; maximum update frequencies enforced; no CurrentCamera mutation |
| PLAY/BACK/reopen/late Ok/timeout | Existing 28dd3dc picker tests continue to pass; stale ack never closes reopened picker or starts entry |
| Entry cancel matrix | Skip/input/damage/protection ending/death/replacement/menu opening return control immediately; no later callback changes camera; unknown protection => caption-only |
| Flashes and Surge | Default-off has steady Surge fallback, no entry flash; Reduced Effects removes decoration; impact frames remain independent <=2/s and gap .5 |
| 16-player-equivalent load | Actual trails/lights/auras/emitters/particles stay under effective caps, own/near cues preserved; no accumulating orphan effects |
| Performance | Same location/load for 60 s after warmup: physical low-end phone p95 <=33.3 ms target; no repeated >50 ms cosmetic stalls; measure texture/graphics memory before/after and stop memory growth on cycling menus |

Studio device emulation checks layout, not thermal/GPU performance. Physical-phone measurements and fresh captures are still pending. CRD runs relevant picker/VFX suites and full checks on integration; Claude can perform visual/manual acceptance when captures are available.

Primary API references checked: [ViewportFrame](https://create.roblox.com/docs/reference/engine/classes/ViewportFrame), [viewport camera guidance](https://create.roblox.com/docs/ui/viewport-frames), [TweenService](https://create.roblox.com/docs/reference/engine/classes/TweenService), [Roblox accessibility](https://create.roblox.com/docs/production/publishing/accessibility). All timings, colors and category caps in this spec are project design proposals. No publishing, pricing or account work is included.
