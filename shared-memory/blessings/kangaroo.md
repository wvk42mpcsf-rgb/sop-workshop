# Kangaroo (COMMON)

How this blessing works, for helper bots. Game-only notes; current as of 2026-11-04 (test place v677). Update through a pull request when it changes. Longer card: `INSTINCT/blessings/kangaroo.md`.

## Ability (Q): Kangaroo Bound
- Cooldown: 10 s. Roll chance: 20 % (COMMON).
- What it does: look at a pillar and press Q: she bounds across the gap to it and lands with a stomp that knocks everyone nearby away. Works in the air too. Since v539 she can bound to the middle pillar and back.
- Stats: walk +2, jump +25, mass 0.7 (base walk 16, jump 50, mass 1.0; mass = knockback resistance, so she gets knocked further than most).
- Scripts: `KangarooServer` (server), `KangarooClient`, `KangarooLookPreload` (client).

## Avatar
- Older avatar, made before the locked method; one of the owner's quality-bar models ("Kangaroo is good"). Leave the look alone.
- Rig: `ServerStorage.KitRigs["Kangaroo"]`. v597 got mesh fixes on the legs and torso (same design).
- No roll cutscene (COMMON).

## Why it matters for the core loop
- Kangaroo Bound is the one ability built to cross gaps between pillars. The owner turned down giving everyone a pillar leap (2026-11-03), so this stays a Kangaroo thing.

## Status
- Approved by the owner: the avatar; bounding to and from the middle pillar (v539).
- Not checked yet: bounding onto a pillar while Closing Pillars is sliding it (the test feature is off by default). Also part of the every-blessing bug sweep: bounds near pillar edges, onto collapsing pillars, during Chronos's freeze, on phone.
