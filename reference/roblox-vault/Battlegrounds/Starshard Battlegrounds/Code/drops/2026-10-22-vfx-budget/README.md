# Client VFX budget drop (2026-10-22)

Client-only helpers for the Shattered Skyline look. The module does not create world geometry, change gameplay, or touch server authority.

## Files

- `client/VfxBudget.luau` — applies Highlight target selection, caps ParticleEmitter rates, exposes the quality shadow gate, and pools reusable Beam/Trail instances with timed cleanup.
- `shared/VfxBudgetLogic.luau` — pure quality, rate, cap and priority decisions.
- `tests/VfxBudget.spec.luau` — case-table coverage for caps, local-target priority, quality scaling, reduced effects and shadow threshold.

## Budget choices

- Highlight budget is 8 on quality 1–3, 10 on 4–6, and 12 on 7–10. Local target wins the first slot, then higher priority, nearer distance and newest request.
- Every configured emitter is capped at 100 particles/second. Rates scale to 35% below quality 4 and 65% at quality 4–6. Reduced Effects uses 10% of the cap.
- The shadow gate is false below quality 4 and whenever Reduced Effects is on. Caller applies this to cosmetic objects; the module does not alter global Lighting settings.
- Beam and Trail templates are cloned on pool misses, disabled and detached on release, reused up to 16 per type, then destroyed. Reduced Effects declines new pooled effects and disables active ones.

## Integration

Create one manager on the client, pass the current graphics quality and the user's Reduced Effects preference, and call `configureEmitter` for authored cosmetic emitters. Supply existing Highlight instances and requests shaped as `{ target, isLocalTarget?, priority?, distance?, requestedAt? }` to `highlightTargets`. Use `acquire(template, parent, lifetime)` for short Beam/Trail events, ensuring templates have valid attachments. Recycle or destroy the manager with the client controller. Keep the caller's quality value synchronized with `Quality.tier()`/the graphics setting.

## Verification

Specs are written in the repo case-table format. They were not run in this vault environment; no StyLua/Lune/Luau runner or Studio session is available here. No branch files were edited.
