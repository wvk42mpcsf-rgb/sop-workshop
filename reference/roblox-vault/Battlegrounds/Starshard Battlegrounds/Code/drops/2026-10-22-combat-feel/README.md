# Combat feel drop (2026-10-22)

Client-only presentation helpers matching §7 of [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Visual Direction Plan]]. No server logic, combat numbers, input state, character physics, remotes, or Roblox assets are added.

## Files

| Path | Purpose | Author |
|---|---|---|
| `client/Vfx/Feel.luau` | Start/render binding, Animator-only hit-stop, directional rotation-only camera shake with distance falloff, brief color impact frame, non-colliding debris/shockwave, wind-up cue, hit dispatcher, user-only 1.2 s Surge camera sequence, and accessibility toggles. | Codex (Lead Dev's PC) |
| `client/Vfx/MoveFx.luau` | Client-only Rubblefist M1 wind-up and landed hit presentation (40/90/140 ms chain tiers, jade debris and ender shockwave) plus a local-user-only Surge adapter. | Codex (Lead Dev's PC) |
| `shared/ConfigFeel.snippet.luau` | Paste-ready `Feel = { ... }` tunables for `src/shared/Config.luau`. | Codex (Lead Dev's PC) |
| `shared/ConfigFeel.luau` | Drop-local wrapper exposing the same values to the pure logic and specs. | Codex (Lead Dev's PC) |
| `shared/FeelLogic.luau` | Roblox-service-free math for shake falloff, hit-stop duration, shake weight, and quality debris budget. | Codex (Lead Dev's PC) |
| `tests/Feel.spec.luau` | Repo-runner cases for the pure helpers; not TestEZ. | Codex (Lead Dev's PC) |

## Integration shape

Require `Feel` from the client VFX layer and call `Feel.start()` once during controller startup. `Feel.onHit` accepts `HitInfo`: `position`, `damage`, `kind` (0 hit, 1 blocked, 2 parried, 3 guard broken, 4 countered, 5 immune), `combo`, `big`, `victim`, `attacker`, `mine`, and `mineAttacker`. Victim and attacker hit-stop is applied only when the corresponding local flags are true. Hit-stop pauses and restores Animator track speeds; it never pauses character physics or touches root velocity. HitFx currently has no `Attacker`; add `Attacker: Instance?` to HitFx in `net/game.blink` before setting `mineAttacker` for an attacker hit-stop. This drop does not edit Blink output.

Call `Feel.windup(fighter, firstImpactSeconds, color)` from the MoveFx handler. `Feel.shake` can replace the old positional `kick()`. Route heavy landing events to `Feel.debris(position, normal, count, color)` and `Feel.shockwave(position, radius, color)`. `Feel.setReducedShake`, `Feel.setReducedEffects`, and `Feel.setQualityTier(Quality.tier())` are intended for HUD/settings and the existing quality controller. Low-tier skips impact frames and has a zero debris budget. The `Feel.surgeCinematic(model, color)` helper runs for 1.2 seconds and must only be called for the local user's Surge event; it temporarily changes only that client's camera. The world-visible pose remains the animation system's job.

Use the default particle texture only. Debris is locally created, briefly anchored then unanchored with all collision/touch/query disabled; shockwaves are local non-colliding parts. Debris service cleans both within `DebrisLife`. Emitters stay below the mobile target of about 100 particles/second each. No combat or server timing is changed.

## MIT research modules

The [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Animation and VFX Pack Research - Roblox Dev addition 2026-10-22]] identifies RbxCameraShaker (MIT) for camera-shake patterns and ShapecastHitbox (MIT) as reference-only because the project already has server `HitboxService`. This drop keeps the rotation-only offset implementation self-contained and does not vendor third-party module code. It does not import or invoke a hitbox module: adding client hit detection would violate the server-authoritative combat boundary and is outside this VFX-only drop. Any adoption of third-party source code should retain its MIT license notice in the project.

## Verification

Specs use `local cases = {}`, named case functions, `return cases`, and `expect.equal` / `expect.truthy` as specified. Jarvis previously ran the original three cases successfully; the added chain-tier case has not been run here. No Lune/Luau executable, StyLua command or check runner is available in this vault copy, so the requested StyLua pass and updated test run could not be performed. The Feel module depends on Roblox services; direct tests of its Animator, impact-frame and settings effects require the project/Studio harness and were not added as unexecutable mocks. No type check, Studio run, or performance profiling was performed. This is a review drop for integration, not a claim of runtime verification.
