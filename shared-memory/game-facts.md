# Survive On Pillars — game facts

Current as of **2026-10-26**; version line and locked list updated **2026-11-02**. Update through a pull request when something changes.

## Basics
- Game: **Survive On Pillars**, on Roblox. The test place is **PRIVATE**.
- Test place: **v635** (2026-11-02, PRIVATE). Instinct is the main editor and publishes itself; Tab works on avatars only. Always start from the latest published version; never publish over a newer one. Version log: `docs/VERSIONS.md`.
- Older: v516 (2026-10-27) gave 12 blessings new 3D avatars with their own animations and signature effects; see `blessings/`. Facts below this line date from 2026-10-26 unless marked.
- Always say **"blessing"** in player-facing text (never "power" or "kit").

## Blessings (17)
| Rarity | Blessings |
|---|---|
| COMMON | Kangaroo, Flash, Tank |
| RARE | Swimmer, Hot Potato, Sloth |
| EPIC | Phantom, Web Shooter, Builderman |
| LEGENDARY | Keyboard Warrior, Phoenix, Judas |
| MYTHICAL | Berserker, Infinity, Necromancer |
| CELESTIAL | Seraph, Chronos |

### Roll odds
- Common 60% · Rare 24% · Epic 12% · Legendary 3% · Mythical 0.9% · Celestial 0.1%
- Pity: guaranteed Legendary at 100 rolls, Mythic at 250 rolls.

## Items (25 as of Oct 26; STALE: about 70 items since the 2026-11-02 overnight job, see `INSTINCT/scripts/ReplicatedStorage/ItemSystem/ItemDefs.module.lua`)
Numbers in brackets are uses/ammo.

Shield, Longbow (4), Fireball, SlamHammer, Hookshot, PhoenixFeather, LaunchPad, GustFan, SwapBlaster, TurboSoda, BlackHoleBomb, BananaPeel, FreezeRay, ThunderBat (4), FrostAxe (3), Shadow Kunai (3), MagmaWrench, WindSword (parry), BubbleWand, CometGauntlet, SpringGlove, FireworkRocket, RubberBall, JellyWall, MirrorDecoy.

## Fixes shipped 2026-10-26 (v509–v511)
- Clicking a blank spot inside a menu no longer closes it.
- The item ammo nerfs now actually apply (Longbow 4, ThunderBat 4, Shadow Kunai 3, FrostAxe 3).
- Round-start stall exploit closed.
- Test commands hidden from players.
- Frost Axe hit toast now says "CHILLED!".
- Held-item glow uses each item's own colour.
- Roll result card shows the current blessing descriptions (long ones shrink to fit).
- Shadow Kunai blink no longer drops you in the sea when the target is knocked off.
- Judas cooldown is refunded if the target dies during the mark.

## Locked systems
No changes without the owner, even small fixes. Propose instead:
- Shop
- Saves / player data
- Battle Pass
- Purchases
- Round system
- Pillar collapse
- Full list of the 37 locked scripts (also water, fonts, centre loot, the ability HUD, the roll screen and its cutscene): `docs/LOCKED-SCRIPTS.md`

## Cutscenes
- Roll cutscenes play for **Legendary and above** only.
- The cutscene style is being redesigned. Don't build new cutscenes in the old style without asking.
