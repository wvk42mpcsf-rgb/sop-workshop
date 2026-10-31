# Playbook: test in the real client (including low graphics)

Studio and renders lie about textures, animation and phone layouts. The owner judges the real game, often on a phone. Test there.

## Setup

- Use a **test account**, never the owner's account, and never touch real players' data. Ask the owner which test account to use.
- Make sure no one else is testing, and tell the owner you are joining (your account appears in his server list).
- Wait until your publish is live (download the version by number), then join **SOP Test**. If you just left a server, wait ~3 minutes before rejoining or you may land in the old server still running the old version.

## What to look at

1. **Lobby:** icons, panels (Blessings, Index, Battle Pass, Shop, Settings, Daily), loading screen, no client errors.
2. **Arena:** 12 coloured outer pillars + the white middle pillar, the water (colour, rise), pillar sparkles, sky.
3. **Round:** start countdown, items arriving, kill feed, water rising, pillar collapse, win screen / draw.
4. **Your blessing:** equip it in the Blessings panel before the round (no equips mid-round). In the round check the morph **front, side, back** (thighs, feet, back of the hair are the repeat problems), idle, walk, run, jump, fall, land, holding an item, and press **Q** for the signature move and ability. Try near pillar edges, during Chronos's freeze, with high water.
5. **Low graphics:** Roblox menu → Settings → Graphics Quality → Manual → drag to the lowest (1). Look at the avatar and the arena again. This is what phones see: colour bleeding and black chips show up here.
6. **Phone layout** when the change touches UI: test a phone-sized screen (buttons reachable, text readable).
7. **Client output:** watch for errors and note them with the script name.

## Recording

- Take screenshots (front / side / back, full and low) and, for abilities, a short screen recording. Look at every picture before you send it.
- Trim recordings to the moment that matters. Send stills when a still says it.

## Afterwards

- **Leave the game.** Stop every test session, recorder and loop you started, and check that none is still running.
- Put the test account back on its usual blessing if you changed it.
- Report with `bug-report.md`, including what you did **not** test (other players' view, phone if you were on PC, etc.).

## Tests that need two players

Hot Potato's Bomb Pass only fires with someone within 15 studs, and some knockback and kill-credit checks need a real opponent. Use a second test account in a second client, or ask the owner to join. Bots do not stand still near you reliably enough.
