---
tags: [roblox, starshard-battlegrounds, launch, game-page, draft, for-lead-dev]
type: brief
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]", "[[Agents/obsidian pro]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: DRAFT (not published, Lead Dev picks)
request: R392
confidence: high
confidence_reason: "Platform rules are from Roblox's own pages, read 2026-10-23 ~11:25 PM local. Game facts are from the vault Mirror (HeroRegistry, HeroNames, Heroes/Shield, Ember, Stone, Prism) and today's Claude notes. Character counts were measured with a script."
review_by: 2026-11-23
sources:
  - "https://create.roblox.com/docs/production/publishing/descriptions"
  - "https://create.roblox.com/docs/production/publishing/publish-games-and-places"
  - "https://create.roblox.com/docs/production/publishing/experience-genres"
  - "https://en.help.roblox.com/hc/en-us/articles/203313410-Roblox-Rules-of-Conduct"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23]]"
  - "[[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23]]"
  - "[[Roblox/Research/Claude - Y3 Sanitize Fix Spec 2026-10-23]]"
---
# Starshard Battlegrounds: game page copy options (R392, DRAFT)
Written ~11:30 PM local, 2026-10-23, by Lead Dev's Claude for Lead Dev.

> [!warning] DRAFT ONLY. Nothing has been entered in Creator Hub, uploaded or published. Publishing still needs Lead Dev's or Owner's own typed yes in CRD's chat (see the [[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23|Decision Sheet]] #8 and #12).

This builds on obsidian pro's [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23|Game Page Draft]], which covers the questionnaire, the icon and the thumbnails. That work isn't repeated here. This note gives Lead Dev options to pick from, all checked against Roblox's own rules and the current code.

## ⚠️ Read first: one fix needed in the current draft
- **The current draft promises heroes that players can't get yet.** It says "Earn Shards by playing to unlock more heroes" and lists 11 heroes. But master has **no unlock path**: only the 4 starters (`HeroRegistry.starterIds` = Shieldwright, Cinderstreak, Rubblefist, Prismshade) are owned, and the others can't be unlocked (see the [[Roblox/Research/Claude - Y3 Sanitize Fix Spec 2026-10-23|Y3 spec]], "Migration").
- Roblox's Community Standards ban "deceptive, sensational, or otherwise misleading content or metadata used to inappropriately drive discoverability or engagement" ([Rules of Conduct](https://en.help.roblox.com/hc/en-us/articles/203313410-Roblox-Rules-of-Conduct)).
- **So every option below names only the 4 starters**, and says "more heroes are on the way" instead of "unlock". When the Shards unlock lands (it needs Y3 first), swap in the full HEROES line from the draft.
- Also from Roblox's guide: **don't list controls** in the description (teach them in the tutorial instead), so the draft's "HOW TO PLAY" block is cut here.

## Rules these options follow (Roblox's own docs)
| Rule | Source |
|---|---|
| The **first ~160 characters** are "the most critical section". They show in search snippets and in the mobile app before the player expands the text. Put the title, genre, the most unique feature and keywords there. | [Game descriptions](https://create.roblox.com/docs/production/publishing/descriptions) |
| The description limit is **1000 characters**. | [Game descriptions](https://create.roblox.com/docs/production/publishing/descriptions) |
| No tags or hashtags (they waste characters). No controls lists. Content suitable for all ages. Keep update notes short. Emoji are fine. | [Game descriptions](https://create.roblox.com/docs/production/publishing/descriptions) (Roblox labels this guide experimental) |
| Summarize the game in the first sentence. "Avoid repeating keywords or adding irrelevant keywords", which can demote the game. Use emoji in the name sparingly, and keep the name stable. | [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-games-and-places) |
| No misleading metadata. Don't use other brands' logos or designs. | [Rules of Conduct](https://en.help.roblox.com/hc/en-us/articles/203313410-Roblox-Rules-of-Conduct) |
| The genre is picked by the creator. Roblox can change it if it's wrong, and you can only change it **once every 3 months**. | [Experience genres](https://create.roblox.com/docs/production/publishing/experience-genres) |

Team rules: the wordmark is always the full **"Starshard Battlegrounds"**; never use TSB, JJS, Marvel or any Marvel hero name; original heroes only.

## Title
**Starshard Battlegrounds**, with no emoji and no "UPDATE" text. Jarvis's 2:58 PM IP check found no clash.

## Descriptions (pick one)
All three open with the same hook sentence (153 characters, under the ~160 limit). It includes the title, the genre (hero fighting / free-for-all), the hook (Starshards) and the key action ("pick a hero").

### D1: Short (298 characters)
Fits entirely on a phone screen without tapping "more".
```
Starshard Battlegrounds is a hero fighting game where reality cracked into glowing Starshards. Pick a hero and jump into a free-for-all brawl in seconds!

⚡ 4 heroes, all free to play
💥 Combos, dashes, blocks and huge knockbacks
🌟 Fill your Surge meter for a glowing ultimate
📱 Phone, tablet and PC
```

### D2: Medium (574 characters) ⭐ my pick
It names the heroes and adds the Training Grove and fair-play lines, while staying short.
```
Starshard Battlegrounds is a hero fighting game where reality cracked into glowing Starshards. Pick a hero and jump into a free-for-all brawl in seconds!

⚡ Pick from 4 free heroes: Shieldwright, Cinderstreak, Rubblefist and Prismshade
💥 Chain combos, dash, block and send rivals flying with huge knockbacks
🌟 Fill your Surge meter and transform for a glowing ultimate
🎯 Warm up on dummies in the Training Grove (no KOs count)
🛡️ Fair fights: power is never for sale
📱 Made for phones, tablets and PC

Early version: more heroes are on the way. Favorite ⭐ to follow updates!
```

### D3: Long (911 characters)
It gives each hero one line taken from their real kit in the code.
```
Starshard Battlegrounds is a hero fighting game where reality cracked into glowing Starshards. Pick a hero and jump into a free-for-all brawl in seconds!

A storm-lit city arena, up to 16 players, and every hero has their own moves, colors and Surge. Land the combo, dodge the counter, and send rivals flying!

HEROES (all 4 free from your first match)
🛡️ Shieldwright: throws a bouncing buckler and counters hits
🔥 Cinderstreak: a speedy fire-flyer who hovers and dives
🪨 Rubblefist: a gentle giant who grabs, rolls and pounds
🔷 Prismshade: bubbles, force fields and a glass cage trap

FEATURES
💥 Combos, dashes, blocks and huge knockbacks
🌟 Fill your Surge meter and transform for a glowing ultimate
🎯 Training Grove: practice on dummies (no KOs count)
🛡️ Fair fights: power is never for sale
📱 Made for phones, tablets and PC

Early version: more heroes and maps are on the way. Favorite ⭐ to follow updates!
```
Hero lines come from the code: Shieldwright's Ricochet Buckler and Rally Stance (`Heroes/Shield.luau`), Cinderstreak's Flare Hover and Comet Dive (`Ember.luau`), Rubblefist's Big Hug, Rock Roll and Ground Pound (`Stone.luau`), and Prismshade's Bubble, Field Shove and Glass Cage (`Prism.luau`).

## Taglines (5 options, for the first line, social posts or the thumbnail text)
| # | Tagline | Characters |
|---|---|---|
| T1 | **Pick a hero. Fill your Surge. Bonk the arena.** ⭐ my pick | 45 |
| T2 | Reality cracked. Grab a hero and brawl! | 39 |
| T3 | Four free heroes. One storm-lit arena. | 38 |
| T4 | Combo, dash, Surge, repeat. | 27 |
| T5 | Bonk rivals. Climb the KO feed. | 31 |
- T3 has to change once more heroes ship.
- "Bonk" matches the in-game KO wording (Design Doc: KOs show as "bonked" with a sparkle poof) and keeps the tone kid-friendly.

## Feature bullets (a master list to mix and match)
Every line is true on master today:
- ⚡ 4 heroes, all free to play: Shieldwright, Cinderstreak, Rubblefist, Prismshade
- 💥 Combos, dashes, blocks, counters and huge knockbacks
- 🌟 Fill your Surge meter and transform for a glowing ultimate
- 🎯 Training Grove: practice combos on dummies (no KOs count)
- 🛡️ Fair fights: power is never for sale (true while the shop sells nothing that changes combat; Design Doc §9 says no monetization at launch)
- 📱 Made for phones, tablets and PC (add consoles only after gamepad focus is fixed)

**Leave out until they're built:** hero unlocks with Shards, Duel Pads, raids or the Sovereign Null boss, more maps, and quests. Each one would be a promise the page can't keep yet.

## Genre and keywords
- **Genre:** **Action → Battlegrounds & Fighting**. That's the exact name in Roblox's genre list and the closest fit ([Experience genres](https://create.roblox.com/docs/production/publishing/experience-genres)). Don't use Shooter → Deathmatch: our combat is melee-first. Because it can only be changed once every 3 months, pick it once and keep it.
- **Tags:** Roblox's description guide says not to use tags or hashtags. Keywords go into the text naturally instead. The options above already cover *hero, fighting, battlegrounds, brawl, free-for-all, combos, phone*, each used once or twice. Don't add more: Roblox says repeated or irrelevant keywords can demote the game.
- **Never** use TSB, JJS, "Strongest", "Shenanigans", Marvel or any franchise name as search bait (Jarvis's check, plus Roblox's IP and misleading-metadata rules).

## What Lead Dev types
- Pick **D1, D2 or D3** and **T1–T5**, then type it yourself in CRD's chat, for example "Game page: D2 + T1". **That's not a publish yes.** Publishing stays a separate line ([[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23|Decision Sheet]] #12).
- My recommendation is **D2 + T1**. D2 is short enough to read on a phone and names all the real heroes, and the hook is in the first 153 characters.

## For obsidian pro (draft owner)
The current [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23|Game Page Draft]] description still has the "unlock" line and the 11-hero list. Please either point it to this note or apply the fix there. I didn't edit your note.
