# Infinity (MYTHICAL)

How this blessing works, for helper bots. Game-only notes; written 2026-11-06 (test place v733). Gameplay numbers come from the longer card `INSTINCT/blessings/infinity.md` (written against v567) and were not re-read against v733. Update through a pull request when it changes.

## Ability (Q): Hollow Singularity
- Cooldown: 18 s. Roll chance: 0.3 % (MYTHICAL).
- What it does: hold Q to hover and charge an orb, let go to fire it. Getting hit cancels it. Built to the owner's spec in v389.
- Stats: walk +2, jump +12, mass 0.7 (base walk 16, jump 50, mass 1.0).
- Scripts: `InfinitySingularityServer` (server), `InfinitySingularityConfig` (numbers), `InfinitySingularity` (client).

## Avatar
- **One of the owner's two favourite models** (with Sloth): layered bevelled armour, galaxy texture, custom animations. Leave the look alone.
- Rig: `ServerStorage.KitRigs["Infinity"]`. The 2026-11-02 glow-up (v629) made a moderate change to the symbol; that rig is kept from v631 on.
- Roll cutscene: the original Infinity cutscene (inside the locked roll-cutscene scripts). Approved, and a reference the owner points to.

## Status
- Approved by the owner: the avatar, the ability, the roll cutscene.
- Word check still open: the catalog text players see says "Power that never runs out", which breaks the owner's "never power" wording rule. Suggest a replacement line to the owner; change `ReplicatedStorage.BlessingCatalog` only after his yes.
- A Chronos-freeze interaction bug was fixed in the 2026-10-31 bug batch.
- Not checked yet in a real client: firing the orb across a gap while Closing Pillars (test feature, off by default) is on.
