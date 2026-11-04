# Sloth (RARE)

How this blessing works, for helper bots. Game-only notes; current as of 2026-11-04 (test place v677). Update through a pull request when it changes. Longer card: `INSTINCT/blessings/sloth.md`.

## Ability (Q): Hibernate
- Cooldown: 18 s. Roll chance: 8 % (RARE).
- What it does: sleep for 5 s, immune to everything. Then wake with a giant YAWN that shoves and slows everyone in front of you, all the way to the next pillar.
- Stats: walk -4, jump +5, mass 0.9 (base walk 16, jump 50, mass 1.0).
- Scripts: `KitAbilityHandler` (doSloth + the yawn wave, server), `SlothYawnFX` (client effect).

## Avatar
- Older avatar and **one of the owner's two favourite models** (with Infinity). Leave the look alone.
- Rig: `ServerStorage.KitRigs["Sloth"]`. v597 got a mesh fix on the right leg (same design).
- No roll cutscene (RARE).
- The test account plays as Sloth by default; after any test that changes the test account's blessing, set it back to Sloth.

## Status
- Approved by the owner: the avatar; Hibernate.
- A Sloth hibernate bug was fixed in the 2026-10-31 bug batch.
- Not checked yet: the yawn shove reaching across while Closing Pillars has pulled pillars closer (test feature, off by default). Part of the every-blessing bug sweep.
