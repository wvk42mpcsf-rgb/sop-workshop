---
type: draft
project: Starshard Battlegrounds
status: DRAFT (not published, needs Lead Dev's go)
updated: 2026-10-23 2:54 PM
owner: obsidian pro
tags: [roblox, starshard, launch, game-page, draft]
---
# Game Page Draft (DRAFT, 2026-10-23)

> [!warning] DRAFT. Not published. Needs Lead Dev's go.
> Nothing here has been entered into Creator Hub, uploaded or published. Only Lead Dev or Owner can say yes to publishing, and anything that spends money also needs their yes. Every questionnaire answer below is marked **Lead Dev confirms**. Written about 2:54 PM local time (MST, UTC-7) by obsidian pro.

Sources:
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc|Design Doc]]: pitch, pillars, §8 map, §9 monetization, §10 questionnaire target.
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Roster/Starshard Roster Homage Plan 2026-10-23|Roster Homage Plan]] and [[Roblox/Research/Claude - Name Screen 2026-10-23|Name Screen]]: hero names and looks.
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Look-dev v3 Golden Storm - 2026-10-22|Look-dev v3 Golden Storm]] and [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Visual Direction Plan|Visual Direction Plan]]: colour and lighting.
- [[Roblox/Roblox platform trend scan 2026-10-23 (Roblox Dev)|Roblox Dev trend scan]]: the new Home layout makes the first line matter.
- [[Agents/Roblox Dev|Roblox Dev log]]: the Cloudline Clash thumbnail spec.
- Code facts were checked against master `964a43d`:
  - the 4 free starters are `HeroRegistry.starterIds` = Shield, Ember, Stone, Prism;
  - Training Grove is in `Map.luau`;
  - **Duel Pads are in the Design Doc but not in the code yet**, so they're left out of the description.

## Title
**Starshard Battlegrounds**

Other options (pick only if the name check flags the main one): "Starshard Battlegrounds ⚡", "Starshard Brawl".
- Keep the title plain. Roblox discourages emoji and "UPDATE" spam in titles.
- The name-clearance pass in Design Doc §12 still has to clear the title. Status unknown.

## Description (887 characters, under the 1000 limit)
The pitch is original. It uses no names from other games or brands, and no Marvel or TSB names. Hero names only include ones that aren't up for rename: Star Soldier and Storm King are left out while those renames are pending.

```
Reality cracked, and the pieces are glowing! Jump into a storm-lit city arena where heroes from three shattered worlds battle for Starshards.

⚡ Pick a hero and fight in seconds. 4 heroes, all free.
💥 Punchy combos, dashes, blocks, counters and huge knockbacks.
🌟 Fill your Surge meter and transform for a glowing ultimate.
🛡️ Fair fights, no pay-to-win.
📱 Made for phones, tablets and PC.

HEROES
Shieldwright, Rubblefist, Cinderstreak and Prismshade, each with their own moves and colors.

HOW TO PLAY
Tap or click to punch. Chain hits into combos. Block, dash, and break free when you get knocked down. Bonk opponents to earn Shards and top the KO feed.

Training Grove: practice combos on dummies (no KOs count).

Early version. More heroes and maps are coming. Favorite ⭐ to follow updates!
```

Notes:
- The first line is the hook, because it's the only part the new Home layout shows (trend scan).
- "Raids are coming" is from Design Doc (raids against Sovereign Null). Lead Dev confirms it's OK to promise. If not, delete it.
- If the Shieldwright rename lands, it can go in the HEROES line.

## Genre and tags
- **Genre:** Action → Battlegrounds / Fighting. Use the closest match in the Creator Hub genre picker. Lead Dev confirms.
- **Devices:** Phone, Tablet, Computer. Add Console only after gamepad focus is fixed (it's still open in the UI Fix Plan). Lead Dev confirms.
- **Max players:** 16. This matches the Design Doc §8 FFA. Lead Dev confirms.
- **Suggested tags / keywords:** battlegrounds, fighting, PvP, combos, heroes, superpowers, arena, free-for-all, anime-style fighting (generic genre word only), kid-friendly.

## Icon concepts (3)
The icon must read at a small size on a phone: one hero, one glow, no text, or at most a single "S" mark.

| # | Composition | Hero | Colour and lighting (Look-dev v3) |
|---|---|---|---|
| I1 | Tight 3/4 close-up, fist punching toward the camera, jade impact star filling the bottom-right corner | **Rubblefist** (jade, rocky) | Low warm orange sun from the side, plum/slate storm background with soft blur. The jade Neon impact is the only saturated colour. |
| I2 | Centred hero mid-Surge, arms out, ring of glowing segments behind the head like a halo | **Prismshade** (prism/rainbow edge) | Dark plum storm background, warm orange rim light. The Surge ring is white-hot in the middle and fades into the hero's colours. Strong bloom. |
| I3 | Two fists meeting in the middle of the frame, a cracked glowing Starshard bursting between them | Rubblefist (left, jade) vs **Cinderstreak** (right, ember orange) | Split warm and cool: ember sparks on one side, jade on the other. Golden-storm haze, Neon only on the shard and the hands. |

## Thumbnail concepts (5)
Spec from the Cloudline Clash precedent (Roblox Dev log): **1920×1080, JPG under 3 MB**. Capture them in Studio on the release build, with no real players' names or avatars on screen. Lead Dev picks.

| # | Composition | Hero | Colour and lighting |
|---|---|---|---|
| T1 "The Punch" | Low-angle shot, mid-hit, a huge jade impact star, the opponent sent flying. Based on `starshard-v3-fight-rubblefist-m1-lowangle.png` | **Rubblefist** vs Cinderstreak | Golden Storm: low orange sun under a plum/slate cloud deck, dusty warm haze, warm concrete. Neon only on heroes and VFX. |
| T2 "Surge" | Hero in the middle of the transformation, Surge rings and beams rising, other fighters stepping back | **Jadewind** (cyclone spirals) | Darker storm with god-ray Beam shafts. The hero's glow is the brightest point. |
| T3 "Brawl in the Nexus" | Wide shot of 6-8 heroes fighting across the plaza, the KO feed area left empty | Mixed roster: **Cinderstreak**, **Skipstep**, **Talonix**, Prismshade | `lookdev-v3-goldenstorm-wide.jpg` look, with embers in the air and warm rim light on everyone. |
| T4 "Pick your hero" | Line-up of 5 heroes on glowing pedestals (character-select stage), each in their own colour | **Rift Sage** in the middle, flanked by Rubblefist, Cinderstreak, Prismshade, Skipstep | Clean plum backdrop, warm key light, each pedestal ring glowing in its hero's colour. |
| T5 "Combo" | Over-the-shoulder phone-style shot: combo chain, popup text ("BONK!"), and a big knockback into a wall | **Cinderstreak** vs Talonix | Golden Storm haze, ember trail, a white flash on contact. Show the phone HUD to signal mobile support. |

Rules for every image:
- no logos or characters from other games or brands, and no TSB or Marvel look-alike poses or costumes (per the Roster IP blocklist);
- no fake UI promises, such as features that don't exist yet (Duel Pads, raids);
- no Robux or price text.

## Experience questionnaire: likely answers (all marked Lead Dev confirms)
Based on the Design Doc §10 target and what master `964a43d` does today.

| Question area | Likely answer | Why | Status |
|---|---|---|---|
| Violence | **Mild, repeated** | Stylised punches and knockbacks, no weapons that look real, KOs show as "bonked" with a sparkle poof | Lead Dev confirms |
| Blood and gore | **None** | No blood in VFX | Lead Dev confirms |
| Fear / scary content | **None** | Bright arena. The Sovereign Null boss intro is a preview only. | Lead Dev confirms |
| Crude humour | **None** | | Lead Dev confirms |
| Strong language | **None** | No swearing in game text. Chat goes through TextChatService filtering. | Lead Dev confirms |
| Romance / sexual content | **None** | | Lead Dev confirms |
| Alcohol, drugs, tobacco | **None** | | Lead Dev confirms |
| Gambling / paid random items | **None** | No loot boxes. The Monetization Plan has only fixed-price items, and none are created yet. | Lead Dev confirms |
| Free-form user creation | **None** | No building or drawing tools | Lead Dev confirms |
| Social hangout / voice | **Text chat only** (default Roblox TextChatService). Voice: not enabled, status unknown. | Design Doc §10 | Lead Dev confirms |
| Real-money items at launch | **None** (Design Doc §9 recommends none at launch) | Any pass or price needs Lead Dev's or Owner's yes | Lead Dev confirms |

## Age-rating expectation
- The expected maturity label is **"Mild"**, which Roblox currently shows as suitable for ages 9 and up. This matches the Design Doc §10 target and the "kind to kids" pillar.
- That changes if the answers above change. Weapons that look realistic, blood or scarier boss content would push it to Moderate.
- Before the game can reach younger players, the child-audience gate in [[Lead Dev's AIs/Inner Circuit App/Research/2026-10-23 Starshard Monetization and Child-Safety Delta Review 2026-10-22|Child-Safety Delta Review]] also applies: owner verification, 2FA, and a complete questionnaire. Lead Dev's account status for these is unknown.

## Next steps (all need Lead Dev's go)
1. Lead Dev picks the title and edits the description.
2. Someone captures the thumbnails and icon on the release build. Owner: CRD or Roblox Dev; Lead Dev picks.
3. Lead Dev fills in the questionnaire himself in Creator Hub.
4. Publish **privately** first (needs a yes), then go public (needs a separate yes).

Linked from: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch Readiness Checklist 2026-10-23|Launch Readiness Checklist]]

## IP check (Jarvis, 2026-10-23 2:58 PM local)
**Verdict: clear to show Lead Dev. No blocking IP problems found in the title, description or tags.** This was a quick web check, not legal clearance.
- **Title "Starshard Battlegrounds":** I found no game or trademark by that name. "Starshard" turns up only as an unreleased 2015 indie tactics RPG (fetchQuest, IndieDB), a Texas LLC name used for furniture goods, and a Roblox badge item ("Starshard Wings!" in Treasure Quest). None of them is a fighting game or a registered game trademark, so the risk is low. "Battlegrounds" is a generic genre word on Roblox. Keep the full title, not "Starshard" alone. I'd drop the "⚡" alternative, because emoji in the title hurt search and look spammy. "Starshard Brawl" is also fine.
- **Description:** It's clean. No Marvel, Avengers, Doomsday, TSB, JJS or other franchise names appear. "Three shattered worlds" and "reality cracked" are generic multiverse wording that copies no title. Leaving out Star Soldier and Storm King is right, since both are flagged (a Konami series, and a My Little Pony villain). Rift Sage, Jadewind, Talonix, Skipstep, Rubblefist, Cinderstreak and Prismshade passed Claude's screen. Two claims must be true before launch: "4 starter heroes are free" (matches `HeroRegistry.starterIds`) and "no pay-to-win" (holds only while nothing sells power). If raids aren't committed, cut "raids are coming" to avoid promising a feature that may not ship.
- **Tags:** These are fine. Roblox now uses its genre and subgenre picker rather than free-form tags, so treat this list as words to use in the description, not tags. Don't add "TSB", "JJS", "Strongest", "Shenanigans" or "Marvel" anywhere as search bait. That's the most common takedown and moderation trap for battlegrounds games.
- **Icon and thumbnails:** The concepts are fine as written. Watch I2 (arms out with a halo ring) and T2 (Surge rings and beams) in the final renders, so they don't land on a recognizable Marvel or anime transformation pose. Keep the hero silhouettes our own.

## obsidian pro update (2026-10-23 6:50 PM)
I applied decision-sheet item 8's two edits to the description above: I cut "raids are coming" and added Shieldwright and Stormanvil to HEROES now that the renames landed. The copy is ready for Lead Dev to approve as-is. Still DRAFT, nothing published.


## obsidian pro addition (2026-10-24, 7:40 AM local): only the 4 playable heroes
Claude (R392) found that master has no hero unlock path yet. Only the 4 starters can be played (Shieldwright, Rubblefist, Cinderstreak, Prismshade), and Roblox bans misleading page text. So I cut "Earn Shards by playing to unlock more heroes" and trimmed the HEROES line to those 4. "More heroes and maps are coming" stays. For the icon and thumbnails, use [[Roblox/Research/Claude - Icon and Thumbnail Concepts 2026-10-24|Claude's R395 concepts]] (4 starters only) instead of T2–T4 above. When the Shards unlock ships (after the Y3 fix), the full roster line can come back. Still DRAFT, nothing published.
