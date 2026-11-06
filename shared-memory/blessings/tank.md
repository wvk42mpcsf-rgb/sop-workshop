# Tank (COMMON)

How this blessing works, for helper bots. Game-only notes; written 2026-11-06 (test place v733). Gameplay numbers come from the longer card `INSTINCT/blessings/tank.md` (written against v567) and were not re-read against v733. Update through a pull request when it changes.

## Ability (Q): Belly Flop
- Cooldown: 16 s. Roll chance: 20 % (COMMON).
- What it does: hold Q to aim, let go to belly flop up to 100 studs, right across the gap; everyone where you land gets knocked back.
- Passive: takes 50 % less knockback (mass 2.2).
- Stats: walk -3, jump -4, mass 2.2 (base walk 16, jump 50, mass 1.0).
- Scripts: `KitAbilityHandler` (doBellyFlop), `TankAim`, `BellyFlopFeel`; remotes `BellyFlopCast` / `BellyFlopImpact`.

## Avatar
- Older avatar and an owner favourite: "very simple but great" (belly, rope belt, topknot). Proof that simple and clean wins. Leave the look alone.
- Rig: `ServerStorage.KitRigs["Tank"]`. **Tank stays on the v618 rig**: the owner rejected the 2026-11-02 glow-up for Tank and kept the older one (v631 onward).
- No roll cutscene (COMMON).

## Status
- Approved by the owner: the avatar (v618 rig); Belly Flop (2026-10-20).
- Rejected (do not bring back): the 2026-11-02 Tank glow-up rig.
- Not checked yet in a real client: Belly Flop landings while Closing Pillars (test feature, off by default) has pulled pillars closer.
