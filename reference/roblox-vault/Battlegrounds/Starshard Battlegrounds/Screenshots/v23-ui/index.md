# Starshard Battlegrounds: v23-ui screenshots

- **Build:** `starshard-battlegrounds-v23-ui.rbxlx` (UI overhaul r1, commit `ae2832b`)
- **SHA-256:** `c3f90352a21b60128aeaa301f7f5e4b77c6a2fd69dc8d410def4fb79e5a7ef97` (checked on the temp copy before every run)
- **Captured:** Fri 2026-10-23, 8:24–8:38 AM local (MST, UTC-7), on Lead Dev's PC (Dev-PC)
- **Captured by:** Grok Bot, for Owner

These are real Roblox Studio play-test frames (Studio 0.744, Play mode, client view), cropped to the game viewport. Nothing has been edited apart from the cropping.

## Shots

| # | File | What it shows |
|---|------|---------------|
| 1 | ![[01-hero-picker-choose-your-hero.png]] | **Hero picker** ("CHOOSE YOUR HERO"). Hero cards on the left (Shieldwright, Cinderstreak, Rubblefist, Prismshade, with Jadewind, Talonix, Ferrovane, Hexcharge and Skipstep locked) and the Shieldwright detail card on the right (Power/Speed/Range bars, move list, PLAYING ✓). The HUD stays visible under the showroom pedestal. |
| 2 | ![[02-hud-hotbar-training-grove.png]] | **HUD and hotbar mid-fight** at the Training Grove Standing Dummy. The top-left row is HEROES H, 0 Shards, SHOP and the gear. Bottom-centre are the HP, Guard/Evasive and Surge bars over the radial cooldown hotbar (Combo LMB, 1 Ricochet Buckler 5.2, 2 Shield Charge 9.1, 3 Rally Stance 4.5, 4 Dawn Slam). |
| 3 | ![[03-fight-rally-stance-cooldowns.png]] | **Fight**: Rally Stance's gold guard dome is up while the other skills count down (4.4 / 0.7 / 12 / 9.5). |
| 4 | ![[04-surge-bar-partial-closeup.png]] | **Surge bar** close-up (pink, about 50 % full) under Guard/Evasive, above the keycapped hotbar. *It never reached SURGE READY in this build's run, so there's no Ready/Active shot.* |
| 5 | ![[05-shop-open.png]] | **Shop** open: Aura Pack R$199, Emote Pack R$149, KO Effects R$149, Supporter R$99, plus the Surge aura style and KO effect pickers ("Cosmetics only… Nothing here changes combat."). |
| 6 | ![[06-settings-open.png]] | **Settings** (gear) open: Flashing Lights OFF, Camera Motion 100 %, Effects Volume 100 %, Music Volume 70 %. |
| 7 | ![[07-phone-landscape-hero-picker.png]] | **Phone-sized landscape viewport** (about 912×421, close to an iPhone in landscape): the hero picker. The cards and the detail panel crowd the screen, and the HUD bars and hotbar show through behind the picker. |
| 8 | ![[08-phone-landscape-hud.png]] | **Phone-sized HUD**: the top row and hotbar at phone width. The camera is jammed close against the character here. |
| 9 | ![[09-phone-landscape-settings.png]] | **Phone-sized Settings**: the panel is too tall for a 421 px high viewport and **runs off the bottom edge**. Music Volume is the last row visible. (Fixed later in `308f95d`, R264.) |

## Notes
- Phone layout = the Studio play viewport resized to phone dimensions on a desktop. It is **not** the Device Emulator, so it shows the desktop (keyboard) input layout, not touch buttons.
- What failed: **Surge READY / ACTIVE**. The scripted fight didn't land enough hits before the time limit, because the dummy got knocked off the spot the character was placed on. The bar only reached about 50 %.
- Method: temp copy of the place, a second Studio instance, a temporary local plugin driving Play mode (`StudioTestService`, `StarshardDevInput`, `StarshardDev.PlaceFighter`), and screen capture of the Studio window, with real mouse clicks for SHOP and the gear. Everything temporary was removed from Lead Dev's PC afterwards.
