---
tags: [roblox, starshard-battlegrounds, monetization, benchmark, pricing]
type: benchmark
created: 2026-10-22
updated: 2026-10-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: recommendation
confidence: high
confidence_reason: "Every comparable price was read live from Roblox's public game-pass and developer-product APIs on 2026-10-22 ~7:20 AM local; nothing estimated"
review_by: 2027-01-22
sources:
  - https://apis.roblox.com/game-passes/v1/universes/3808081382/game-passes?passView=Full&pageSize=100
  - https://apis.roblox.com/developer-products/v2/universes/3808081382/developerproducts?limit=100
  - https://www.roblox.com/games/10449761463
  - https://www.roblox.com/games/9391468976
  - https://www.roblox.com/games/13076380114
  - https://www.roblox.com/games/15269951959
  - https://www.roblox.com/games/11815767793
  - https://www.roblox.com/games/14835828495
---
# Starshard Shop price benchmark (2026-10-22)

*obsidian pro, Thursday 2026-10-22, 7:26 AM local (MST).*

> **Approval:** On Oct 22, 2026, Owner approved setting reasonable Shop prices that match other games (DM: "make the prices reasonable and match them with other games"). **Only Lead Dev creates or edits the actual passes and products on Roblox, on his own account** ([[How-To - Create Robux Passes]]). The bots don't sign in to Roblox or create, price or publish anything. Nothing was changed in the repo or on Roblox for this note.

> **Takeaway:** Starshard's current prices already sit at or below the genre's usual price points. Keep all four pass prices. Sell skins at 99 (149 for a premium skin), keep private servers **free**, and don't put the Emote Pack on sale until its emotes actually exist.

## Recommended prices

| Item | Type | What it does (from `Data/Monetization.luau`) | Current R$ | **Recommended R$** | Closest comparables (live price) | Reason |
|---|---|---|---|---|---|---|
| **Aura Pack** | Game pass | All 5 aura styles (Sunburst, Ember, Stone, Prism, Cyclone) on any hero's Surge and showcase | 199 | **199** | Saiyan Battlegrounds *Custom Streak Aura* **149**, which only recolors one streak aura ([pass](https://www.roblox.com/game-pass/676270757)). Dudes Battlegrounds sells single aura/effect products at **249–329** each, e.g. *Fox Spirit Auras* 329, *Golden Orbs* 299 (dev-product API, universe 5112244393). Heroes Battlegrounds bundles effect colours into its *VIP* at **799** ([pass](https://www.roblox.com/game-pass/217602223)) | 5 styles for every hero, all cosmetic. That's more than the 149 recolor and less than one 249–329 aura elsewhere, so 199 is fair and stays a standard price point. |
| **KO Effects** | Game pass | Swaps the KO poof you cause for Confetti, Starburst or Prism Shatter | 149 | **149** | *Kill Sound* passes are **199** in TSB ([pass](https://www.roblox.com/game-pass/267169928)), Legends BG ([pass](https://www.roblox.com/game-pass/670125466)), Heroes BG ([pass](https://www.roblox.com/game-pass/718204407)), Sorcerer BG and Dudes BG. Jujutsu Shenanigans *Custom Kill Sound* is **120** ([pass](https://www.roblox.com/game-pass/718699461)) and Saiyan BG *Death Sound Effect* is **99**. TSB sells single kill emotes at **199–399** each | This is the same category as KO and kill-flair items (99–199, mostly 199). 3 fixed effects is a smaller set than a custom sound, so 149 sits fairly in the middle of that range. |
| **Emote Pack** | Game pass | 8 friendly victory emotes, **"coming soon"** (no emotes exist yet) | 149 | **149, but don't sell it until all 8 emotes are in** | Heroes BG *Toxic Emotes* **95** ([pass](https://www.roblox.com/game-pass/227979422)). Sorcerer BG *Toxic Emotes* **175** for 6 emotes ([pass](https://www.roblox.com/game-pass/681920384)). ABA *Anime Emotes* **400** for 4 and *Toxic Emotes Pack* **400** for 5. Emote-slot passes are **99** in TSB, Legends, Ultimate and Dudes | Fixed emote packs cost 95–400. 8 emotes for 149 is below the per-emote rate in each of those. Charging for "coming soon" content would break the honesty rule, so keep it off sale (id 0) until the emotes ship. |
| **Supporter** | Game pass | Supporter title in the lobby, no gameplay effect | 99 | **99** | 99 is the cheapest pass in nearly every benchmark game (TSB *Extra Emote Slots* 99, Legends *Auto Claim* 99, Ultimate *All Emote Slots* 99). VIP passes that bundle a chat tag cost **299–799**: TSB 299, Sorcerer 299, Legends 399, Dudes 499, Ultimate 599, Heroes 799. Jujutsu: Zero *Supporter* is **199**, but it adds stamina and air jumps (pay-to-win, don't copy). TSB, Legends BG and Dudes BG also sell plain **donation** products from 1 R$ up | A title-only thank-you belongs at the genre floor, so 99 is right. **Fix the mismatch first:** the Monetization Plan promised "title + gold name + badge" but the code grants only the title. The store description must say exactly what the buyer gets. |
| **Hero Skins** (planned, none yet) | Developer product, one per skin | Buys one named, previewed skin for one hero | 75–149 (plan) | **99 standard, 149 premium** (premium = custom VFX/trail) | Heroes BG sells direct cosmetic items at **125–150**: *Murasama* 150, *HF Blade* 150, *Anti Magic Sword* 125. TSB/Heroes direct kill emotes are **99–399**. JJS sells skins only as *Random Skin* rolls (25 each), which we won't copy | Fixed-price, previewed skins at 99/149 line up with the genre's direct-sale cosmetics. Drop the 75 tier so the Shop uses just two clear price points. |
| **Private servers** | Roblox experience setting | Play privately with friends | 100/month or free (plan) | **Free** | **Free (0)** in all 7 battlegrounds games checked: TSB, JJS, Heroes BG, Legends BG, Ultimate BG, untitled boxing game, Dudes BG (`data-private-server-price="0"` on each game page). Brookhaven, for contrast, charges 100 | Free is what players expect in the genre. Changing a private server's price later cancels every subscription, so pick Free once and leave it ([[Private servers rules and the price-change trap]]). |

**Not recommended, even though the big games sell them:** *Early Access* to unfinished heroes (245–345 everywhere) and *Private Servers+* (399–499). Neither is needed at launch, and early access edges toward pay-to-play. We also don't sell **anything random**: TSB, JJS, Heroes, Ultimate and Dudes all sell random emotes, skins or spins (25–1,599), and Starshard's plan rules those out. No currency packs, no XP or Shards boosts, and no tier skips.

## What a sale earns (for Lead Dev's planning)
These numbers come before regional pricing. Creator share is 70% ([[Creators share 70 percent of Robux spent on their items]]), paid out at DevEx $0.0038, or $0.0054 for US 18+ verified buyers once the game is R15 Only ([[DevEx pays 0.0038 dollars per Earned Robux since September 2025]], [[The US 18+ DevEx rate needs R15 or custom human-form avatars]]).

| Price | Earned R$ | ≈ USD at $0.0038 | ≈ USD at $0.0054 |
|---|---|---|---|
| 99 | 69 | $0.26 | $0.37 |
| 149 | 104 | $0.40 | $0.56 |
| 199 | 139 | $0.53 | $0.75 |

## Things that change the price a player sees
- **Regional pricing** is on by default for passes. It can cut a pass by up to 70% in lower-income regions and is opt-in for developer products ([[Regional pricing is on by default for passes]]).
- **Roblox Plus** gives subscribers 10–20% off, and Roblox pays the gap, so the creator still earns the full share ([[Roblox Plus discounts are paid by Roblox, not creators]]).
- Because of both, the Shop must show each player's **live** price, not the number in `Monetization.luau`. Owner approved that code change today ([[Show prices from Roblox instead of hard-coding them]]). The `price` fields stay only as reference and fallback.
- Price-optimization tests need about 60,000 transactions a month, so they don't apply to Starshard yet ([[Price optimization needs about 60,000 transactions a month]]).

## For Lead Dev (when he creates the items)
Set the prices as in the table: Aura Pack 199, KO Effects 149, Supporter 99, Emote Pack 149 (only once the emotes are in), skins 99/149, private servers Free. No code price changes are needed because the repo values already match. Codex Roblox Developer only needs to make two text and doc tweaks, which need Lead Dev's go to merge: (a) align the Supporter blurb with what it actually grants, and (b) narrow the planned skin range from 75–149 to 99/149.

## Method and sources
- Game passes: `https://apis.roblox.com/game-passes/v1/universes/{universeId}/game-passes?passView=Full&pageSize=100`. Developer products: `https://apis.roblox.com/developer-products/v2/universes/{universeId}/developerproducts?limit=100`. Private-server price comes from each game page's `data-private-server-price`. All were read 2026-10-22 between about 7:15 and 7:25 AM local and are list prices before regional or Plus discounts.
- Games checked (universe id, concurrent players at the time):
  - [The Strongest Battlegrounds](https://www.roblox.com/games/10449761463) (3808081382, ~53k)
  - [Jujutsu Shenanigans](https://www.roblox.com/games/9391468976) (3508322461, ~122k)
  - [Heroes Battlegrounds](https://www.roblox.com/games/13076380114) (4568630521, ~4.2k)
  - [Legends Battlegrounds](https://www.roblox.com/games/15269951959) (5265857965, ~12.5k)
  - [Ultimate Battlegrounds](https://www.roblox.com/games/11815767793) (4181957649, ~2.5k)
  - [untitled boxing game](https://www.roblox.com/games/13621938427) (4730278139, ~11k)
  - [Dudes Battlegrounds](https://www.roblox.com/games/14835828495) (5112244393, ~1.9k)
  - [Sorcerer Battlegrounds](https://www.roblox.com/games/13601434903) (4724071612)
  - [Saiyan Battlegrounds](https://www.roblox.com/games/13448262796) (4679222104)
  - [ABA](https://www.roblox.com/games/1458767429) (578392296)
  - [Jujutsu: Zero](https://www.roblox.com/games/128451689942376) (6760085372), counter-example only
  - Anime Ability Arena (10399136326), counter-example only: it sells characters for 399–1,199 (pay-to-win)
- Not verified: whether Dudes BG's named effect products are auras or kill emotes (the API gives only names). Dudes BG's developer-product list had a second page that I didn't read. Prices change often, so re-check before launch.

Related: [[Monetization Plan]] · [[How-To - Create Robux Passes]] · [[Research - Battlegrounds Genre]] · [[Starshard Battlegrounds]] · [[Faith/Christian Ethics for Agents]]
