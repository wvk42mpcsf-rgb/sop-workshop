---
tags: [roblox, starshard-battlegrounds, launch, icon, thumbnails, draft, for-lead-dev]
type: brief
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]", "[[Agents/obsidian pro]]"]
created: 2026-10-24
updated: 2026-10-24
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: DRAFT (nothing made or uploaded, Lead Dev picks)
request: R395
confidence: high
confidence_reason: "Size and content rules come from Roblox's own Creator Hub pages, read 2026-10-24. Hero colours and looks come from the vault Mirror at master 5c8a078 (Heroes/Shield, Ember, Stone, Prism; HeroRegistry.starterIds). The concepts themselves are design suggestions, not tested with players."
review_by: 2026-11-24
sources:
  - "https://create.roblox.com/docs/production/promotion/game-icons"
  - "https://create.roblox.com/docs/production/publishing/thumbnails"
  - "https://en.help.roblox.com/hc/en-us/articles/203313410-Roblox-Rules-of-Conduct"
  - "[[Roblox/Research/Claude - Game Page Copy Options 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23]]"
  - "[[Roblox/Research/Claude - Doomsday Costume Pass 2026-10-23]]"
  - "[[Roblox/Research/TikTok - clicklabrblx thumbnail ad + lihfolk pt2 (ZPLAQTfQ8, ZPLACMNhr)]]"
---
# Starshard Battlegrounds: icon and thumbnail concepts (R395, DRAFT)
Written ~12:50 AM local, 2026-10-24, by Lead Dev's Claude for Lead Dev.

> [!warning] DRAFT ONLY. Nothing has been generated, uploaded or published, and no paid or sign-up image service was used. Uploading the icon or thumbnails is on the publish-yes list and needs Lead Dev's or Owner's own yes (see the [[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23|Decision Sheet]]).

This builds on obsidian pro's icon and thumbnail ideas in the [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23|Game Page Draft]] and pairs with my [[Roblox/Research/Claude - Game Page Copy Options 2026-10-23|Game Page Copy Options]]. What's new here: Roblox's own size and content rules, only heroes players can actually pick, a small-size check for each concept, and a ready image prompt for each one.

## ⚠️ Read first: two fixes to the earlier ideas
1. **Show only the 4 playable heroes.** Master `5c8a078` still has no unlock path; only `HeroRegistry.starterIds` = Shieldwright, Cinderstreak, Rubblefist and Prismshade can be played. The draft's thumbnails T2 (Jadewind), T3 (Skipstep, Talonix) and T4 (Rift Sage in the middle) show heroes a new player can't pick. Roblox asks for images "that show what players should expect" ([Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails)) and bans misleading metadata ([Rules of Conduct](https://en.help.roblox.com/hc/en-us/articles/203313410-Roblox-Rules-of-Conduct)). Every concept below uses the 4 starters only. When more heroes are unlockable, swap them in.
2. **Thumbnails should be real Studio captures, not AI paintings.** Roblox's thumbnail page says to show real gameplay, and its video rules ban "artificial visuals that exceed what a player will experience". An AI-painted thumbnail with effects the game doesn't have breaks the spirit of that. So:
   - **Thumbnails:** capture them in Studio on the build that goes live, then only crop, brighten, add contrast and add the logo. Use the image prompts below **only as a mockup** to agree on the layout first.
   - **Icon:** a painted or stylized icon is normal on Roblox, but it must still look like our heroes. The prompts can make a first draft, and a Studio render of the same pose is the safer final.

## Roblox's rules (from Roblox's own docs)
| Item | Rule | Source |
|---|---|---|
| Icon size | Square, **at least 512×512 px** (use a 512×512 template). | [Game icons](https://create.roblox.com/docs/production/promotion/game-icons) |
| Icon small size | Icons shrink to about **150×150 px** in places; preview it small so the details stay clear. | [Game icons](https://create.roblox.com/docs/production/promotion/game-icons) |
| Icon content | Unique, matches what's in the game, no ambiguous graphics. Bright, saturated colours suit a fantasy setting. One icon per locale. Must pass moderation. | [Game icons](https://create.roblox.com/docs/production/promotion/game-icons) |
| Thumbnail size | **16:9, ideally 1920×1080**. Non-16:9 images get stretched. Types: .jpg, .gif, .png, .tga, .bmp. Keep it **under 3 MB** for personalization. | [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails) |
| Thumbnail count | Up to **10** images or videos per page. Video uploads: 3 a month, and rejected ones still count. | [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails) |
| Thumbnail safe area | Keep important text and elements **away from the bottom**, where the player count and other info can cover them. | [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails) |
| Thumbnail text | No ad or promo text or subjective claims (for example "50% off", "Free UGC!"). In-game UI text such as names and menus is fine. | [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails) |
| Personalization | Turn on **2–5** thumbnails and Roblox shows each one to different players and favours the winner (about +8.5% play-through on average in Roblox's test). Keep several active; refresh with big updates. | [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails) |
| All images | No other brands' logos or designs, nothing misleading. | [Rules of Conduct](https://en.help.roblox.com/hc/en-us/articles/203313410-Roblox-Rules-of-Conduct) |

Team rules: the wordmark is always the full **"Starshard Battlegrounds"**. Never TSB, JJS, Marvel or a Marvel hero name or look. Original heroes only. No Robux or price text.

## The 4 heroes (colours from the code)
RGB values are from `src/shared/Data/Heroes/*.luau` at `5c8a078`. Paste them into prompts as hex.
| Hero | Look | Main colour | Glow |
|---|---|---|---|
| **Shieldwright** (Shield) | Olive field jacket, slate trousers, short grey beard, **round bronze buckler with a gold rim** on the left forearm. Never a star, never red-white-blue. | olive `#5C623E`, slate `#343A4A` | warm gold `#FFD45C` |
| **Cinderstreak** (Ember) | Sporty orange jumpsuit with charcoal panels, flame-swept glowing hair, ember cuffs. No full-body fire at rest. | orange `#EC6822`, charcoal `#2C2834` | ember `#FF683D` |
| **Rubblefist** (Stone) | Big granite boulder shoulders and fists, **denim overalls**, moss, friendly underbite. Never orange rock. | granite `#6C7062`, denim `#3A5278` | jade-mint `#70E2AD` |
| **Prismshade** (Prism) | Deep blue suit, cape, circlet, glass gauntlets, hex chest gem. No white or black side panels. | deep blue `#283A5C` | pale aqua `#75E8FF`, lilac aura `#D9B8FF` |

Background for all of them (Look-dev v3 "Golden Storm"): a low warm orange sun under a plum and slate storm sky, dusty warm haze, broken concrete.

## Small-size test (do this for every pick)
Shrink the image to **150×150** (icon) or **~320×180** (thumbnail tile on a phone). Pass if you can still tell (1) which hero it is from the outline and colour, (2) where the action is, and (3) that it's a fighting game. If any of those fail, zoom in or cut detail.

## Icons (pick one)
| # | Name | Layout | Focal hero | Colours | Small-size read |
|---|---|---|---|---|---|
| **I1** ⭐ my pick | "Rubble Punch" | Tight 3/4 close-up, one huge stone fist punching toward the camera and filling the bottom-left half, the face with its friendly grin top-right. A jade-mint crack-star bursts from the knuckles. | Rubblefist | Granite and denim on a plum storm sky, a warm orange rim light on the right edge. **Jade-mint is the only bright colour.** | Very strong: one big shape (the fist) and one bright colour. At 150 px it still reads "rock guy punching". |
| **I2** | "Shard Clash" | Two fists meet in the centre; a glowing cracked **Starshard** (a jagged crystal) bursts between them. Left fist: ember-orange glove with sparks. Right fist: stone with jade cracks. | Cinderstreak vs Rubblefist | Split warm (ember) and cool (jade), with a white-hot shard in the middle on a dark plum background. | Good: a clear centre point and a hint at the game name. Fists alone don't say *which* heroes, so it brands the game more than a hero. |
| **I3** | "Buckler Guard" | Shieldwright from the chest up, buckler raised to the left of frame with a gold ring flash, eyes looking just past the camera. A ricochet streak of gold arcs behind him. | Shieldwright | Olive and bronze on a slate-plum sky. Gold `#FFD45C` on the buckler rim is the brightest point. | OK: the round gold buckler is a clear shape. The face and beard are lost under ~150 px, so keep the buckler big. |

Notes:
- **No text in the icon.** Roblox gives no text rule for icons, but the name is already printed under it, and words are unreadable at 150 px. At most a small shard mark in a corner, never in the top-right ([Game icons](https://create.roblox.com/docs/production/promotion/game-icons) warns about ambiguous top-right graphics).
- I dropped the draft's I2 (Prismshade with a halo ring) because Jarvis flagged halo-ring Surge poses as close to known transformation looks, and rings are already off-limits for Jadewind.
- Why I1: the heaviest, most unusual silhouette of the four, and the denim overalls make it clearly ours.

### Icon prompts (mockups; 1:1, 1024×1024, scale to 512)
- **I1:** `Square game icon, close-up 3/4 view of a friendly giant made of grey granite rock wearing blue denim overalls with moss patches, punching one huge boulder fist straight toward the camera, the fist fills the lower left of the frame, glowing jade-mint (#70E2AD) cracks burst from the knuckles in a star shape, cheerful underbite grin, stylized blocky Roblox-style 3D character, plum and slate storm clouds behind, warm low orange sunlight rim light on the right edge, high contrast, saturated, clean simple background, no text, no logos`
- **I2:** `Square game icon, two fists colliding in the exact center, left fist in an orange (#EC6822) and charcoal glove trailing ember sparks, right fist made of grey granite with glowing jade-mint (#70E2AD) cracks, a jagged glowing white-gold crystal shard cracking apart between them with light rays, dark plum storm background, stylized blocky Roblox-style 3D render, high contrast, saturated, no text, no logos`
- **I3:** `Square game icon, chest-up portrait of a steady veteran soldier with a short grey beard and an olive (#5C623E) field jacket, raising a round bronze shield with a glowing warm gold (#FFD45C) rim on his left arm, a curved gold streak arcing behind him like a ricochet trail, slate and plum storm sky, warm orange rim light, stylized blocky Roblox-style 3D character, high contrast, no star, no stripes, no red white and blue, no text, no logos`

## Thumbnails (pick 2–5 to run together)
All 1920×1080. Keep the bottom ~15% free of anything important (player count overlay). Text: at most one in-game-style word with a thick black stroke, or the wordmark "Starshard Battlegrounds" small in a top corner (logo overlays are allowed).

| # | Name | Layout | Focal hero | Colours | Small-size read |
|---|---|---|---|---|---|
| **T1** ⭐ | "The Punch" | Low-angle shot. Rubblefist's fist lands centre-left, a jade crack-star impact in the middle, Cinderstreak flying back toward the right with an ember trail. Wide-open sky above for the wordmark. Same idea as the draft's T1 and `starshard-v3-fight-rubblefist-m1-lowangle.png`. | Rubblefist vs Cinderstreak | Golden Storm: orange sun low, plum clouds, jade and ember as the only bright colours. | Strongest: two big shapes, one hit, warm vs cool. |
| **T2** ⭐ | "Four Free Heroes" | The 4 starters in a loose V on broken concrete, each in their stance, Rubblefist and Shieldwright in front, Cinderstreak hovering slightly, Prismshade with a glass pane up. Each hero's glow lights the ground under them. Replaces the draft's T4 line-up (which had Rift Sage in the middle). | All 4 starters | Each hero's own glow colour; Golden Storm sky. | Good if heroes fill ~70% of the width. Shows players exactly what they get. |
| **T3** | "Surge" | Cinderstreak mid-Surge in the centre, the brightest point in the frame, ember glow swirling around him. Shieldwright and Rubblefist brace in the foreground, backs half to the camera. Replaces the draft's Jadewind Surge. | Cinderstreak | Darker storm with light shafts; ember orange glow. | Good: one bright centre on a dark frame. **Only use Surge VFX as they look in the game today**, no added beams. |
| **T4** | "Glass Wall" | Prismshade throws up an aqua-edged glass pane; Rubblefist's punch hits it with a spark burst. Shot from the side, both at mid-frame. Shows the controller side of combat. | Prismshade vs Rubblefist | Deep blue and aqua vs granite and jade; warm sky. | OK: the glass pane edge must glow clearly or the pane disappears small. |
| **T5** | "Phone Combo" | Over-the-shoulder shot with the **real phone HUD** showing (combo counter, Surge bar, skill buttons), Shieldwright's buckler ricocheting off Cinderstreak with a gold flash. Signals phone support. | Shieldwright vs Cinderstreak | Gold and ember, Golden Storm haze. | Weakest small (HUD clutter), but it's the best "it's on phones" proof. Use it as one of the rotation, not the only one. |

**My recommendation:** run **T1 + T2 + T3** together with personalization on (Roblox needs 2–5 active). Add T5 if phone players matter most. Leave out anything showing the KO feed with real players' names, real avatars, Robux, the shop, or features not built yet (Duel Pads, raids, Sovereign Null, hero unlocks).

### How to capture them in Studio (real gameplay, no AI)
- Use the release build in a solo playtest, with the 4 starters spawned (dummies or a local server test).
- **Shift + P** turns on the free camera during a solo playtest ([Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails)). Frame the shot, set the window to a 16:9 size, then screenshot at 1920×1080.
- Hide the HUD for T1–T4; keep it for T5.
- Allowed edits: crop, brightness and contrast, and the logo. No painted-in effects.
- Export as JPG under 3 MB.
- Who: CRD or Roblox Dev during a booked Studio slot, then Lead Dev picks. This needs no upload until Lead Dev says yes.

### Thumbnail prompts (layout mockups only; 16:9, 1920×1080)
- **T1:** `16:9 game screenshot style, low camera angle, a giant made of grey granite rock in blue denim overalls lands a huge punch in the center left, a glowing jade-mint (#70E2AD) crack-shaped impact burst at the point of contact, a slim speedster in an orange (#EC6822) and charcoal jumpsuit with glowing flame-swept hair flying backward to the right leaving an ember trail, ruined city plaza of broken concrete, low warm orange sun under plum and slate storm clouds, dusty haze, stylized blocky Roblox-style 3D characters, high contrast, empty sky in the upper third, nothing important in the bottom 15 percent, no text, no logos`
- **T2:** `16:9 game key art, four original stylized blocky Roblox-style heroes standing in a loose V on broken concrete: front left a granite rock giant in blue denim overalls with jade-mint glowing cracks, front right a grey-bearded veteran in an olive jacket with a round bronze gold-rimmed shield, back left a slim speedster in an orange jumpsuit hovering with glowing flame hair, back right a calm hero in a deep blue suit and cape holding up a transparent glass panel with a pale aqua (#75E8FF) glowing edge, each hero's glow lights the ground under them, golden hour sun under plum storm clouds, heroes fill most of the width, nothing important in the bottom 15 percent, no text, no logos, no stars, no red white and blue`
- **T3:** `16:9 game screenshot style, a slim speedster in an orange and charcoal jumpsuit glowing bright ember orange (#FF683D) in the center as the brightest point, swirling embers around him, two heroes bracing in the foreground with their backs half to camera, a granite rock giant in denim overalls and a veteran with a round bronze shield, dark plum storm sky with soft light shafts, stylized blocky Roblox-style 3D, no halo, no rings, nothing important in the bottom 15 percent, no text, no logos`
- **T4:** `16:9 game screenshot style, side view, a hero in a deep blue suit and cape with glass gauntlets throws up a transparent glass wall with a glowing pale aqua (#75E8FF) edge, a granite rock giant in blue denim overalls punches it and a burst of sparks flies off the glass, ruined city plaza at golden hour, plum storm clouds, stylized blocky Roblox-style 3D, nothing important in the bottom 15 percent, no text, no logos`
- **T5:** `16:9 mobile game screenshot style, over-the-shoulder view behind a grey-bearded veteran in an olive jacket throwing a round bronze shield with a glowing gold rim, the shield ricochets off a slim speedster in an orange jumpsuit with a bright gold flash, simple mobile game HUD overlay with a combo counter, a meter bar and round skill buttons on the right, golden hour haze, stylized blocky Roblox-style 3D, no text other than HUD numbers, no logos`

Prompt rules: always keep the "no text, no logos" and the "no star / no red white and blue" tails. Never type another game's name, a Marvel name or "in the style of" a real game or artist. If a result still looks like a known character, change it or drop it (side-by-side check from the [[Roblox/Research/Claude - Doomsday Costume Pass 2026-10-23|Costume Pass]]).

## What Lead Dev types
- Pick one icon and 2–5 thumbnails, then type it in CRD's chat, for example "Art pick: I1 + T1, T2, T3". **That isn't an upload yes.** Uploading the icon and thumbnails stays its own line on the [[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23|Decision Sheet]].
- My recommendation: **I1 + T1, T2, T3**, captured in Studio.

## For obsidian pro (draft owner)
The [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23|Game Page Draft]]'s thumbnails T2, T3 and T4 show Jadewind, Skipstep, Talonix and Rift Sage, who can't be played yet. Please point that section to this note or swap in starters. I didn't edit your note.
