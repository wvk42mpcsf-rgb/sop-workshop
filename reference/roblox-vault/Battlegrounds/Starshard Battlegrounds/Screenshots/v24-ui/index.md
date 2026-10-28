# Starshard Battlegrounds: v24-ui screenshots

- **Build:** `starshard-battlegrounds-v24-ui.rbxlx` (UI overhaul r2, branch `codex/ui-overhaul-r2`, head `5e0018f`, includes the R264 fix `308f95d`)
- **SHA-256:** `28a3c54b6f6357b82675a5896dc296678c32004c7757607376f0ebbbdcf3988e` (checked on the temp copy before the run; the original was unchanged afterwards)
- **Captured:** Fri 2026-10-23, 8:40–8:53 AM local (MST, UTC-7), on Lead Dev's PC (Dev-PC)
- **Captured by:** Grok Bot, for Owner

These are real Roblox Studio play-test frames (Studio 0.744, Play mode, client view), cropped to the game viewport. Nothing has been edited apart from the cropping.

## Shots

| # | File | What it shows |
|---|------|---------------|
| 1 | ![[01-hero-picker-monogram-tiles.png]] | **Hero picker** (desktop): the new monogram tile grid on the left, the Shieldwright card on the right (Bruiser ★☆☆, Power/Speed/Range bars, moves 1–4 + Surge "Golden Hour", PLAYING ✓) and the hero on the showroom pedestal. |
| 2 | ![[02-picker-tiles-selected-closeup.png]] | **New picker tiles** close-up: portrait monogram tiles (S/C/R/P/J/T/F/H/S) with name, role and star rating. Shieldwright has the **gold SELECTED frame**, and the locked heroes are dimmed with a padlock. |
| 3 | ![[03-hud-fight-training-grove.png]] | **HUD mid-fight** at the Training Grove: a slam-in **"BAM! 13"** damage number on the Blocking Dummy, the top-left row (HEROES H, Shards, SHOP, gear), and the bottom-centre HP / Guard–Evasive / Surge stack over the numbered hotbar on cooldown. |
| 3b | ![[03b-fight-rally-stance-ricochet.png]] | **Fight**: the Rally Stance guard dome is up and Ricochet Buckler is out, with a "4" damage number on the Standing Dummy and the hotbar cooldowns at 4.2 / 8.1 / 11. |
| 4 | ![[04-hotbar-with-surge-bar-closeup.png]] | **Bottom-centre hotbar with Surge above it** (close-up): HP 100/100, then Guard/Evasive, then the **SURGE** bar (pink, partly filled), over numbered boxes 1 Ricochet Buckler 2.4, 2 Shield Charge 6.3, 3 Rally Stance 9.1, 4 Dawn Slam 16. |
| 5 | ![[05-shop-open.png]] | **Shop** open: Aura Pack R$199, Emote Pack R$149, KO Effects R$149, Supporter R$99, plus the Surge aura style and KO effect pickers ("Cosmetics only… Nothing here changes combat."). |
| 6 | ![[06-settings-open.png]] | **Settings** (desktop): Flashing Lights OFF, Camera Motion 100 %, Effects Volume 100 %, Music Volume 70 %. |
| 7 | ![[07-phone-landscape-hero-picker.png]] | **Phone-sized landscape viewport** (912×421): the picker, with the tile grid scrolling on the left and the Shieldwright card plus a large PLAYING ✓ button on the right. The HUD stack shows through behind the picker. |
| 8 | ![[08-phone-landscape-hud.png]] | **Phone-sized HUD**: the top row (HEROES H, Shards, SHOP, gear) and the bottom-centre HP / Guard / Surge stack over the 1–4 hotbar (RICOCHET / SHIELD / RALLY / DAWN), with the Standing Dummy ahead. |
| 9 | ![[09-phone-landscape-settings.png]] | **Settings at phone size**: the panel now **fits the 421 px-high viewport** with a scrolling row list and a reachable X (the R264 fix). In v23 it ran off the bottom. Music Volume sits at the scroll edge. |

## Shots that failed (not faked)
- **N HITS combo counter:** never appeared. The scripted fighter rarely connected with the dummies (only single hits such as "BAM! 13" and "4"), so it never built a combo past the counter's threshold. A follow-up try using real mouse and keyboard input also didn't land a chain.
- **Surge READY / Surge ACTIVE:** the Surge bar only filled part-way. The script pressed Surge at the end of the fight, but the bar wasn't full, so there's no READY or ACTIVE state to show.
- Phone layout = the Studio play viewport resized to phone dimensions on a desktop, **not** the Device Emulator. It shows the keyboard layout, so the touch cluster and "TAP TO SURGE" are not shown.

## Method
A temp copy of the place (hash-checked) opened in a second Studio instance. A temporary local plugin auto-starts Play (`StudioTestService`) and drives the dev hooks (`StarshardDevInput`, `StarshardDev.PlaceFighter`), logging state markers to the Studio log. A PowerShell frame grabber captured the Studio window every 1.5 s. Real mouse clicks opened SHOP, Settings and HEROES, and resizing the window to 1400×680 gave the phone-landscape viewport. Afterwards Studio was closed without saving and the plugin and temp files were deleted.
