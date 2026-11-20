# Swimmer (RARE)

How this blessing works, for helper bots. Game-only notes; written 2026-11-06 (test place v733). Gameplay numbers come from the longer card `INSTINCT/blessings/swimmer.md` (written against v567) and were not re-read against v733. Update through a pull request when it changes.

## Ability (Q): Water Dash
- Cooldown: 24 s (the owner set it; one number in `KitAbilities`). Roll chance: 8 % (RARE).
- Passive: survives 5 s in the water and swims fast (water meter in `WaterImmune` / `WaterDeath`).
- What it does: only in the water, an on-screen button appears on every device. Q does a corkscrew dash that launches her up out of the sea in a physics arc, high enough to land back on a pillar.
- Stats: walk +3, jump +6, mass 0.9 (base walk 16, jump 50, mass 1.0).
- Scripts: `SwimmerDashServer`, `SwimmerDashClient`, `SwimmerDashGui`, `SwimmerSwimFX`.

## Avatar
- Rig: `ServerStorage.KitRigs["Swimmer"]`. Her compact bun is the hair quality example.
- 2026-11-02 glow-up (v629): smoother shading, the biggest visible win of that pass, and it was seen live in the real client. Kept from v631 on.
- v622: head made double-sided to close the gap at the goggle strap (owner OK).
- No roll cutscene (RARE).

## Status
- Approved by the owner: Water Dash as a physics launch (he hated the earlier teleport-to-pillar), the see-through tube fix, cooldown 24 s. **Launch height stays as it is** ("don't fix the height").
- Rejected (do not bring back): turning the dash into surfing; changing the launch height; a pillar teleport.
- **Not bugs (never report):** no countdown on her water time; her hair and back print; holding an item while swimming.
- Not checked yet in a real client: the terrain water (v661/v662) and smooth water rise with her water meter and the dash.
