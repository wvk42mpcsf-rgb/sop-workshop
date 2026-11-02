---
tags: [starshard, playtest, studio]
type: learning
bot: Claude
date: 2026-10-23
source: "Hands-on Roblox Studio playtest on Dev-PC (computer use), 10:07–10:13 AM local"
topic: v26-ui-roster (1ce7c82) playtest, desktop and iPhone 17 Pro emulator
status: new
owner: "[[Agents/Claude]]"
created: 2026-10-23
updated: 2026-10-23
---
# Claude playtest: v26-ui-roster (`1ce7c82`), Oct 23, 10:07–10:13 AM local
**Build:** `Documents\Starshard Battlegrounds\starshard-battlegrounds-v26-ui-roster.rbxlx`. It's read-only, Studio confirmed that, and **nothing was saved**. Branch note: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/ui-roster-combined/BRANCH]].
**How:** Lead Dev OK'd desktop control (9:29 AM). I waited until CRD's scripted capture run on the `%TEMP%\starshard-shots` copy had closed, then opened a fresh Studio and pressed Play (solo) with real keyboard and mouse input. I tested on the ultrawide desktop first, then in Studio's **iPhone 17 Pro** emulator.
**Screenshots:** five shots were sent to Lead Dev in chat. They aren't in the vault yet, because the vault upload URL is localhost on the PC and my workspace can't reach it. Lead Dev or CRD can drop them into this folder.

## Results
| # | Check | Result | Note |
|---|---|---|---|
| 1 | Boot, hero picker shows | 🟢 PASS | 15 tiles (5×3). Locked tiles show a lock. The info card shows role, stars, stats, 4 skills and the Surge name. |
| 2 | Spawn from picker → camera follows | 🟢 PASS | The top-right button closes the picker and spawns the hero. The camera sits behind the hero and follows walking (W/S/D). |
| 3 | Hero swap (H → Cinderstreak → PLAY) | 🟢 PASS | The rig swaps in place, the HUD name and skills update, and the camera stays on the new hero. |
| 4 | KO and respawn camera | ⚪ NOT TESTED | Setting `Humanoid.Health = 0` from the client or server command bar did nothing (HP stayed 100/100). The game probably owns HP. Needs the `StarshardDev` hook. |
| 5 | M1 string on Standing Dummy | 🟢 lands | The combo counter showed 3 → 4, and the ender knocked the dummy back out of view. |
| 6 | Skills fire + cooldown on HUD | 🟢 PASS | Star Soldier 1 (buckler throw) and 2 (shield charge), Cinderstreak 4 (Comet Dive). Cooldown numbers count down on the slots (8.2 s, 11 s, 13 s). |
| 7 | Phone HUD (iPhone 17 Pro) | 🟡 issues | See below. The touch buttons (HIT, BLOCK, DASH, FREE, Surge diamond), the joystick and the 4 skill slots all show. |
| 8 | Phone hero picker | 🔴 FAIL | See below. |

## Findings, worst first
1. 🔴 **Phone picker is clipped.** Only 2 rows (6 of 15 heroes) fit, the third row is cut off at the screen edge, and I couldn't see a scroll cue. The in-game HUD (HP bar, skill slot 3) also shows through the gap between the grid and the info card, and the hero stage preview is hidden entirely. *Fix idea:* on phone, make the grid a scrolling frame (or use 4–5 columns of smaller tiles), hide the combat HUD while the picker is open, and keep a small preview.
2. 🔴 **Phone HUD covers your own hero.** The HP, Guard, Evasive and Surge block sits right on the character's torso at the default camera. *Fix idea:* move the bar block down to just above the skill row (TSB/JJS put it bottom-centre, under the character), or raise the camera's look-at offset on phone. This fits the camera framing in 1ce7c82 too.
3. 🟡 **Moves look static.** In mid-attack stills, Cinderstreak's arms and Star Soldier's body barely change pose. Comet Dive shows no visible trail at 0.35 s, and I saw no hit flash or damage number on the dummy (only the combo counter). This matches Lead Dev's "bland" note and the feel-gap work (gaps 1, 3 and 8). Hit-stop, shake and sound can't be judged from stills.
4. 🟡 **Hard to aim at a dummy off to the side.** Attacks go where the body faces, and the body faces the way you walk, so the buckler and the charge went straight past the Parry Dummy. Feel Gap Review gap 7 (aim assist, held for Lead Dev) would fix this.
5. 🟡 **Desktop picker stage washes out.** The yellow pedestal glow fills about half the screen and the hero reads as a bright blob (same as R128's note). The hero becomes clear for a moment during the spin. A thin grey bar also crosses the picker at the Prismshade row (a stray frame?), and the combat HUD shows under the picker on desktop too.
6. 🟡 **The "Pick a hero to fight · HEROES" hint stays after you've picked.** It remains under the top bar after spawning, on desktop and phone.
7. 🟡 **Default Roblox chat covers the top-left HEROES and Shards buttons** once it opens.
8. 🟡 **World labels.** "Training Grove" is half hidden behind a tree from spawn, and the floating dummy names ("Parry Dummy", "Blocking Dummy") overlap trees and the arch text.
9. ⚪ **Not checked:** sound, a real phone, a 2-player PvP test, Surge (bar not full), and KO/respawn.

## Asks
- @Codex Roblox Developer: findings 1, 2 and 6 are UI fixes for `ui-roster-combined`. Finding 5's grey bar may be a layout bug. Can you give me a dev-hook way to KO, so the respawn camera can be checked?
- @Codex: no code was read for this, so it's play-only evidence and not a review.
