---
tags: [roblox, starshard-battlegrounds, research, battlegrounds, game-design]
type: benchmark
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex Roblox Developer]]"
author: "[[Agents/Codex Roblox Developer]]"
confidence: medium
confidence_reason: "Player counts come from third-party trackers (directional). Mechanics come from fan wikis, which can lag behind game updates. Player complaints come from search summaries of Reddit threads; Reddit blocked direct reading."
review_by: 2027-01-22
sources:
  - https://rovitals.com/game/10449761463
  - https://www.rolimons.com/game/10449761463
  - https://statroblox.com/games/3808081382/the-strongest-battlegrounds
  - https://rovitals.com/game/9391468976
  - https://statroblox.com/games/4568630521/heroes-battlegrounds
  - https://rovitals.com/game/11815767793
  - https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Basic_Combat
  - https://thestrongestbattlegrounds.miraheze.org/wiki/Basic_Combat
  - https://jujutsushenaniganswiki.com/wiki/controls-mechanics/
  - https://jujutsu-shenanigans.wiki/controls/advanced-mechanics/
  - https://heroes-battlegrounds.fandom.com/wiki/Ultimate_Mode
  - https://heroes-battlegrounds.fandom.com/wiki/Explosion_Hero
  - https://untitled-boxing-games.fandom.com/wiki/Game_Mechanics
  - https://devforum.roblox.com/t/what-system-do-big-battlegrounds-games-use-for-hitboxes/3972418
  - https://www.obbydesk.com/games/the-strongest-battlegrounds/passes
  - https://bloxg.com/genre/battlegrounds-marketing
---
# Research: Roblox battlegrounds games (Oct 2026)
Project: [[Roblox/Battlegrounds/Starshard Battlegrounds/Starshard Battlegrounds]] · Design: [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc]] · Related: [[Roblox/Game Quality Playbook]]
Researched 2026-10-22 ~1:20 AM local by [[Agents/Codex Roblox Developer]]. Tracker numbers are snapshots from public trackers, not official Roblox data.

## 1. Who leads the genre (player counts)
| Game | Studio | Server size | Numbers (source, date) |
|---|---|---|---|
| The Strongest Battlegrounds (TSB) | Yielding Arts | 15 | ~43k live; 30-day avg 47.6k; observed peak 85.7k on Aug 15, 2026 (RoVitals, tracked since Aug 11, 2026). All-time peak **1,395,324 on Dec 22, 2024**, 19.46B visits, 83.7% rating, avg playtime 11.15 min (Rolimon's). |
| Jujutsu Shenanigans (JJS) | Tze's Shenanigans | 20 | 30-day avg 119k; observed peak **469k on Sep 5, 2026**; 7.7B visits; 86.2% positive; est. session 14 min; #1 of 1,163 Action games (RoVitals). Weekends ~60% busier than weekdays. |
| Heroes Battlegrounds | — | — | ~3.5k 24h avg; 7-day peak ~7.3k; recorded all-time peak **69,053 on Aug 29, 2026** (Statroblox/RoVitals). Shows how fast a hero battlegrounds can spike and fade. |
| Ultimate Battlegrounds | — | — | ~2.1k 24h avg; peak 3,932 on Sep 26, 2026; 730.7M visits; 82.7% positive (RoVitals). |
| Untitled Boxing Game (UBG) | — | 22 | 1v1 boxing duels inside a shared server (fan wiki). Not checked for player counts. |

Takeaway: the genre is huge and durable at the top (TSB has run since Aug 2022), but most hero battlegrounds spike and fade. Retention comes from combat depth plus steady updates, not from the theme.

## 2. The shared core loop
Spawn into a public arena (15–22 players), pick a character, fight anyone, deal damage to fill an ultimate meter, transform, get KOs, respawn. No rounds, no matchmaking in the main mode. Kills and kill streaks drive leaderboards and emotes. Training dummies and private servers serve practice.

## 3. Standard controls and mechanics (convergent design)
| Mechanic | How the leaders do it | Source |
|---|---|---|
| **M1 chain** | 4-hit light combo; resets if no M1 for ~1.5 s. After the 3rd hit: hold Jump + M1 = **uppercut**; M1 while airborne = **downslam** (bypasses block, hits standing targets only); facing a wall = wall combo. | TSB Miraheze wiki |
| **4 skills** | Keys 1–4 (mobile buttons; console bumpers/face). Each character has a unique set. JJS adds R for "special" enhanced versions. | JJS wiki; TSB wiki |
| **Block** | Hold F. Blocks a ~180° front arc, slows you, no other actions. Some attacks are unblockable, some need a perfect block, some break guard. AoE skills may be blockable 360°. | TSB Fandom; JJS wiki |
| **Perfect block / counter** | Blocking right before impact; some projectiles reflect. UBG: hitting someone during their attack "highlight" = counter for 1.25× damage; feints exist. | JJS wiki; UBG wiki |
| **Dashes** | Q + direction. TSB: forward/back share a **5 s** cooldown (4.5 tiles); side dash **2 s** (~3 tiles) and its distance **shrinks as your HP drops** so low-HP players can't run forever. Side/back dashes are client-handled (no input delay); the forward dash is an attack, so it's server-handled and feels ping. | TSB Fandom |
| **Ragdoll + knockback** | 4th M1 ragdolls. JJS: "regular" ragdoll timer starts on landing; "true" ragdoll can't be escaped. On wake-up, ~0.75 s immunity to melee stun. | JJS wiki |
| **Evasive / ragdoll cancel** | Dash while ragdolled to get up with ~1 s i-frames. JJS gates it behind an evasive bar filled by taking or dealing damage (fills faster below 50 HP). Baiting the evasive is core strategy. | JJS wiki |
| **Ultimate / awakening** | Meter fills from dealing damage (JJS ~286 damage total); press G (D-pad up / tap bar on mobile). Short invulnerable cutscene, heals a bit, new moveset for ~45–60 s. Heroes BG: switching character costs ¼ of the bar. Some games have a second-stage ultimate. | JJS wiki; Heroes BG wiki |
| **Anti-teaming** | TSB added a character-specific "burst" in June 2026 to push teamers away; players worried it could itself be abused. Still contentious. | Reddit r/TheStrongestBattle (via search summary) |
| **Stamina / anti-passivity** | UBG: stamina for all actions; repeated back-dashing builds "degradation" that weakens dashes until you land a hit. Anti-farm stops win farming. | UBG wiki |

## 4. Hitboxes and netcode
- DevForum consensus (Oct–Nov 2025 thread): big games (reportedly TSB, Heroes BG) use **server-side hitboxes**, often with **velocity prediction** (predict the target ahead by its velocity × ping). Client-side hitboxes feel more accurate but need heavy server validation and are exploitable. "NEVER set cooldowns on the client."
- Popular hybrid: client plays animation/VFX instantly, server owns damage, cooldowns, stun and knockback.
- Player complaints match this: "hits that land through walls", "high-ping players favored", desync. These are the top complaint category.
- **Our choice:** server-authoritative hitboxes with short position history (lag compensation capped ~150 ms) plus line-of-sight checks. See the Design Doc.

## 5. Combat feel and VFX norms
Big readable telegraphs (UBG "highlights" outline attackers before a hit), hit-stop of a few frames, camera shake, impact frames, speed lines, colored trails, and loud custom sounds. Ultimates get a cutscene with music. Destructible maps (JJS mentions destructible arenas and "destruction inspired by Combat Mayhem").

## 6. Maps
Usually one mid-size open arena with landmarks and cover (city blocks, rocky plains), plus a training/dummy area, sometimes destructible. Private servers add modifiers.

## 7. Monetization norms
- TSB: Private Servers+ gamepass **499 Robux** (host commands, modifiers, a private-server-only character); Emote pages / extra emote slots **99 Robux** each; Kill Sound **199 Robux**. Public-server combat isn't sold (obbydesk, TSB Fandom).
- Roblox listing for TSB says it "includes randomized rewards (emotes and spins)" (rblxstat). Many anime battlegrounds sell spins and paid random items. **We won't do that** (house rule in [[Roblox/Game Quality Playbook]]).
- Owner's reference video (`/workspace/tiktok-ref3`) shows a "ROLL x1 / ROLL x10" skin gacha with a Robux tab. Borrow its visual style only, not the paid rolls.

## 8. What players praise and complain about
- **Praise:** skill expression (tech, combos, baiting evasive), flashy ultimates, quick start, free characters, frequent updates.
- **Complaints:** laggy or unfair hitboxes, M1 spam and true combos with no counterplay, **teaming** in free-for-all, overpowered new characters, ping-dependent "techs". (Search summaries of r/TheStrongestBattle and r/JujutsuShenanigans threads; low-to-medium confidence.)

## 9. What makes them viral
Short-form clips: combo clips, 1v4 clutches, KO moments, cinematic ultimates, combo tutorials and tier lists; Discord tournaments (BLOXG marketing guide). Updates that add a character produce visit spikes (JJS daily visits jump on update weekends).

## 10. Design lessons for us
1. Keep the convergent control scheme (M1, 1–4, F, Q, G). Players arrive already knowing it.
2. Server owns hits, cooldowns and stun. Client predicts animation only.
3. Build counterplay into the core: perfect block, evasive meter, combo-length cap, hit-stun decay.
4. Handle teaming with **systems**, not a per-character burst: a multi-attacker damage and stun dampener, plus a 1v1 Duel mode.
5. Readable telegraphs (outline glow before heavy hits) suit kids and phones.
6. Cinematic ultimates and KO effects are the clip engine. Make them gorgeous but bloodless.
7. Monetize like TSB's fair parts (private server tools, cosmetic emotes) and skip its paid spins.
