# v41-hero-looks-v2 (codex/v41-hero-looks-v2)

- **Branch:** `codex/v41-hero-looks-v2`, off `codex/v39d-m1v3-neon` @ e83b9f1. **Head:** 8068cf7 (local only, not pushed, not merged).
- **What:** Claude's R416 hero avatar redesign v2 (`Code/drops/2026-10-24-hero-avatars/HeroLooksV2.luau`) ported into the 15 `src/shared/Data/Heroes/<Id>.luau` files: each `palette` and `gear` replaced exactly; `aura` unchanged. No other file touched; feature flags as on e83b9f1. Logo text untouched (Starshard Battlegrounds).
- **Verify:** a lune check compared every hero's palette and gear to the drop: 15/15 match, 0 mismatches. 174 gear parts. Every Neon piece is thin (smallest side <= NeonThin) and within the R15 cap. On R6, 9 heroes (Ember, Prism, Talonix, Hexcharge, Storm, Steel, Rune, Claw, Swing) have 2 neon pieces vs a cap of 1; HeroLook's neon plan turns the extra one to plastic at runtime (as Claude's notes say: <=1-2 on R6).
- **check.sh:** ALL GREEN. 760 tests / 249 runtime scenarios, same as the e83b9f1 baseline (760/249); the PASS name lists are identical (1009 lines, empty diff). Only difference: the runtime raycast count 18017 -> 18007 (gear sizes; simulated frames identical 75054).
- **Build:** `/workspace/builds/starshard-battlegrounds-v41a-hero-looks-8068cf7.rbxlx` sha256 `b70dcf325df07b2633820da195d227469d771c7c29a50ec2cbd347453ae07413` (new file; nothing overwritten).
- **Left as-is (not deleted):** each hero file's older header look notes are now stale; a `-- v2 look (R416 ...)` line was added above them. Steel's header still says "Never red-and-gold", which the v2 crimson palette contradicts.

## Steel Genius: safer swap (documented, NOT applied)

Steel keeps Claude's drawn crimson palette (spec risk 🟠: red armour + glowing chest reads close to a famous armoured hero). The safer one-line swap back to the v38 gunmetal + brushed white + teal, keeping the new helmet, faceplate and square vent gear, is to replace Steel's `palette = {...}` with:

```lua
palette = { primary = { 70, 78, 92 }, secondary = { 34, 38, 46 }, trim = { 214, 220, 228 }, glow = { 64, 232, 214 }, skin = { 200, 156, 120 }, aura = { 170, 255, 240 } },
```

(over 120 chars, so run stylua after). Minimal variant: only `primary = { 70, 78, 92 }` removes the crimson. Caveat: the v2 Steel gear uses only primary, secondary and glow, so the white `trim` won't show unless some gear is recoloured to `trim`.

## Files

- `src/shared/Data/Heroes/*.luau` (15 files, as on 8068cf7)
- `v41-hero-looks-v2-e83b9f1..8068cf7.diff`

## Studio results (2026-10-24, Dev-PC, TEMP places only)

Studio was booked at 5:53 PM local, after the pose-fix release at 5:50 PM. I used my own Studio instance on TEMP copies, never saved, and touched no other windows.
- **v41 run:** `starshard-v41-temp-8068cf7-b.rbxlx` (sha256 7ace842b…1f13), 5:53–6:03 PM.
- **Combined run:** `starshard-v41-temp-combo-6fb11df-b.rbxlx` (sha256 7e80cd99…3a52), 6:08–6:18 PM. It's a disposable merge of v40 979b5e0 and v41 8068cf7 in /tmp, on no branch, and check.sh is ALL GREEN.
  - The first combined build at 6:03 PM was made before check.sh generated Net.luau. It failed to load ("Net is not a valid member"), so I killed only my own Studio and rebuilt. That was a harness mistake, not a code issue.
- **Modes:** PC (2972x935, High) · iPhone SE-class (568x320, Low) · Galaxy A06 (706x339, Low) · PC with Low tier + Reduced Motion forced (Low tier, rm=true confirmed).
- **Console:** 0 client errors and 0 server errors in every mode of both runs, and 0 CreatorError lines in the Studio logs. Warnings were only the DataStore mock (unpublished place), a Studio StyleRule CornerRadius cast and one profileEnd.
- **Per hero, both runs and every mode:**
  - The picker preview built each hero.
  - HeroService.spawn ok at the Standing Dummy (60/60 per run).
  - Two M1s ran with no errors.
  - Welded gear and neon counts match the data exactly: Shield 14/1 · Ember 12/2 · Stone 17/2 · Prism 13/2 · Tenfold 7/1 · Talonix 10/2 · Ferrovane 14/1 · Hexcharge 11/2 · Hopscotch 11/1 · Storm 13/2 · Steel 13/2 · Rift 9/1 · Rune 9/2 · Claw 12/2 · Swing 9/2.
  - All rigs were R15, so the R6 neon fallback wasn't hit.
- **Visual (PC picker shots):**
  - All 15 read as distinct, with no gear visibly floating or sunk.
  - Wild Claw hair reads as spiky hair, not ears.
  - Prism bubble is visible and translucent at the left hand.
  - Ferrovane trim reads purple; the suggested (110,116,130) is not applied.
  - The Ferrovane hover plate isn't visible under the soles at this camera distance.
  - The combined place looks identical in stills. The pose fix itself isn't visible in static shots.
- **Not tested / limits:**
  - Shots were taken at ~1.6 s after each select, so a few PC picker frames lag one hero. Vault picks were matched by the on-screen hero name.
  - The fight camera sits behind the Standing Dummy (Shield look), so on phones the hero is mostly hidden behind the dummy and tutorial card.
  - Not tested: real touch input, live client FPS, other players, real devices, and the R6 fallback.
- Screenshots: Roblox/Battlegrounds/Starshard Battlegrounds/Screenshots/v41-hero-looks/ (see index.md).
