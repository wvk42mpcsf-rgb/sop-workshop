# Cinderstreak MoveFx feel drop

Lead Dev's Codex, 2026-10-22. Review proposal for the existing `feel-integration` branch; not wired or tested.

## Feel decisions

- **Hit-stop:** keep the shared server-authored tier from `HitFx.Weight`: Light 40 ms, Heavy 90 ms, Ender 140 ms. Cinderstreak is a speedster, so its hits should feel quick; don't elevate all fire hits. `Feel.onHit` owns the actual freeze, so this hero adapter must not call hit-stop a second time.
- **Audio:** use the existing positional three-layer hit sound, unchanged by hero. Keep layer mix tied to server Weight (and soft hit kinds at Light); no hero-specific loudness that could mask other combat cues. Keep IDs at 0 until the normal licensed/free audio review.
- **Pose:** use original compact boxing poses: relaxed forward lean, quick shoulder-led jabs with a small ember trail; last M1 briefly opens the chest and snaps the lead shoulder through; Ember Shot has a short two-hand aim; Blaze Dash leans into the travel direction; Flare Hover tucks legs and keeps arms out for balance; Comet Dive folds into a clean diagonal, then opens into a stable landing. Avoid long holds that fight hit-stop. No asset or animation IDs are supplied.
- **FX:** warm orange-yellow sparks and a narrow directional trail; brief, low-count burst on clean impacts. No persistent fire volume, screen-covering flash or gameplay-affecting force. Respect graphics tier and Reduced Effects.

## Files

- `client/Vfx/CinderstreakFeel.luau`: small client-only adapter for slow Comet Dive anticipation. Generic `Feel.onHit` remains responsible for hit-stop and audio.

## Integration notes

`CombatFx` should call `windup` for Cinderstreak's Comet Dive using its move data's first impact time. Do not infer hit weight from damage or client input. Generic MoveFx currently sends startup cues for moves at or above 0.25 s; Comet Dive is 0.42 s and may already get that cue. Wire only if the existing generic cue does not already cover it. No server or Blink changes.

No Luau formatter, check runner, or Studio verification was run for this drop.
