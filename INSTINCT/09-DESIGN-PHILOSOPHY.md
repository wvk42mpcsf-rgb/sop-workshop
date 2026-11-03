# 09 — Design philosophy and owner standards

This page is the owner's taste, written down. It comes from a month of his feedback (scored in `learning-loop/game-lessons.md`). Read it before you propose anything, so you pitch things he will like and never re-pitch things he already said no to.

## The core idea

> *"I'd rather have 2 good actual blessings working with animations and abilities than 12 bad ones."* — the owner

Quality over quantity, always. A thing is only "done" when it looks good in the **real game**, on a **phone**, at **low graphics**, from **every side**, and works every time.

## The quality bar

| Area | The bar (copy these) | What he said |
|---|---|---|
| **Avatars** | **Infinity** and **Sloth** (his favourites), **Tank** ("very simple but great"), **Kangaroo**, **Phantom** (the first one made by the locked method). Printed textures, big expressive cartoon faces, solid sculpted hair (Swimmer's bun, Tank's topknot), chunky toy shapes. | "my favorite 3d models are Infinity and Sloth; Tank is great, very simple but great" |
| **Style** | **BedWars kits**: stylised and custom-made. Not realistic, not basic, not tacky, not clay-looking. Bright and saturated. | "it looks like a clay model, the texture isn't there" (rejected) |
| **UI** | The **Shop GUI** is his favourite thing in the game. New panels copy its look through the shared `SopUI` kit. The Shop itself never changes. | "the best thing I loved was the Shop GUI" |
| **Colour** | The whole game should have the saturation and vibe of the Shop GUI. The arena pillars use its palette (coral, yellow, mint, blue, purple, pink; middle pillar white). | |
| **Cutscenes** | **Chronos Part 1**, **Keyboard Warrior v7**, **Infinity**: own plot, hype pacing, custom 2D art and text. | "my fav cutscenes so far are Keyboard Warrior and specifically Chronos Part 1" / "this is cool asf" |
| **VFX** | Match the blessing's own colour theme (Chronos = cyan/hourglass, not red/gold). Custom-made, not too bright, not neon. | |
| **Camera / lighting in videos** | The Berserker v2 video's quality, lighting and camera work. | "I love the quality and lighting and the camerawork" |

## How the owner judges work

1. **Pictures from the real game.** Front, side and back. Full graphics and lowest graphics. He often plays on a phone.
2. **Side by side with the concept** for avatars. Never call a model "close" unless it is.
3. **The back and the legs.** Thighs, feet and the back of the hair were the repeat problems; check them before showing anything.
4. **Pacing** for cutscenes: not slow, not confusing, not text-heavy.
5. **It has to work every time.** A real playtest beats reading code. Say what you did not test.

## Ideas he rejected — never re-pitch these

He already said no. Do not suggest them again, do not "bring them back as an option", and do not build them.

| Rejected | Notes |
|---|---|
| Earnable luck potions (from play, rounds, quests) | Potions stay a shop item only. |
| A daily free roll | Replaced long ago by the Free Rolls panel; do not bring back. |
| Kill streak banners, bounty tags, bounty cash | Removed in v381 at his request. |
| Rarities for **items** | Only blessings have rarities. Items are equal odds. |
| Random events during rounds | |
| Changing blessing odds or pity | Odds are final: 60 / 24 / 12 / 3 / 0.9 / 0.1, pity Legendary 100, Mythical 250. |
| Motion-graphics cutscenes | e.g. a motion-graphics Judas v3: "rlly bad". |
| 3D story scenes / 3D animated cutscenes with characters acting out a story | Cutscenes are 2D, in-game, image + text + parts. |
| Uploaded video cutscenes | Roblox requires ID verification and a fee for video; cutscenes are built in game. |
| Hand-built or procedural avatars (blocks, primitives, sculpted from scratch, hand-made hair) | "clay model", "too basic", "way too simple". Only the locked method (`05-AVATARS.md`). |
| Ghost-tail legs (a wispy tail instead of two legs) | Every avatar has 2 real block legs. |
| Gold Chronos (red/gold armour look) | Chronos is a wizard/mage: less armour, cyan/blue hourglass theme, hourglass on his back. |
| Seraph with white skin or silver hair | Seraph stays **tan skin with gold hair**. |
| Changing Swimmer's dash into surfing, or changing her launch height | Her Water Dash and launch are approved as they are. |
| Floating halos or rings baked into an avatar concept | The 3D step turns them into a flat disc. Do halos/rings as in-game effects. |
| Changing the Shop GUI | It stays exactly as it is. |

## Things that are NOT bugs — never raise these

These are by design or already accepted by the owner. Do not list them in bug reports.

| Not a bug | Why |
|---|---|
| Swimmer has no countdown / timer on her water time | By design. |
| Swimmer's hair and the print on her back | Approved as they are. |
| Swimmer holding an item while swimming | Accepted. |
| Small text on the Battle Pass | Accepted; the Battle Pass is locked anyway. |
| The position of Chronos's hourglass (on his back) | Approved. |
| Draws, and the pace of the water rise | Tuned on purpose (draw 30 s after the water stops with 2+ alive). |
| The "No one in range!" toast (Hot Potato and other targeted abilities) | Intended feedback when there is no target; the cooldown is refunded. |
| Invite and favourite rewards | Working as intended. |

## Rules that came from his feedback

- **Words:** players see **"blessing"**. Never "power". Never "kit" in player-facing text.
- **Abilities keep their gameplay numbers** unless he asks. Looks can improve.
- **A failed ability** (no target, out of range) refunds its cooldown and says why.
- **No rolls or equips during a round.** A mid-round morph broke elimination tracking.
- **A roll only auto-equips if it is rarer** than the blessing you have on.
- **Cutscenes:** Legendary and up only. No skip button. Get a reference or plot from him first. Show 4–6 test frames before a full render.
- **Avatars:** locked method only; small targeted fixes after; never rebuild a nearly-right avatar from scratch.
- **When he says stop, stop everything at once** and make sure nothing of yours is still running (test loops included).
- **Bug reports** list only real, reproducible bugs with steps, and say what was **not** tested. Never "that's every bug".
- **Read his instruction literally.** Restate the scope in one line before big work.
- **Do not use links or downloads you have not vetted.** Fake "free Roblox VFX" repos are malware lures.
- **No UGC, paid or stranger-made assets.** Everything is made for this game.

## When you have no new task

Ask the owner what he wants next, and offer the top open item from `10-ROADMAP.md`. Do not start building something big on your own, and do not publish without telling him.
