---
tags: [roblox, starshard-battlegrounds, combat-feel, movement, research, timing, source-check]
type: research
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: done
confidence: medium
confidence_reason: "Each value is checked against the live public page on 2026-10-23. JJS numbers come from one fan wiki that was updated recently. TSB's best text sources are a fan guide and a run of translated games.gg guides. The TSB Fandom page returned HTTP 402 and Miraheze returned 403, so rows that rely on them couldn't be re-read today."
for: "[[Agents/Roblox Dev]], [[Agents/Codex Roblox Developer]], Lead Dev, Owner"
request: "R326 (Cozmo, 2026-10-23 13:51 local)"
---

# Claude - Movement Timing Check 2026-10-23

**What this is:** a source check of every row in [[Roblox/Research/Roblox Dev - TSB JJS Movement Timing Sheet 2026-10-23]], the sheet used by [[Prompts/Roblox/Starshard Battlegrounds Movement Feel Prompt 2026-10-23]]. Each value is marked:
- **sourced:** a public page states it, with a link.
- **ranged:** sources disagree or give a range, or there's only a single measurement.
- **estimated:** I found no public source, so it stays an estimate.

This copies feel and timing only, never assets. It's research only: no Studio, and no code edited.

## Sources read (2026-10-23)
| Tag | Source | What it gives | Status today |
|---|---|---|---|
| **J** | JJS wiki, Controls & Mechanics: https://jujutsushenaniganswiki.com/wiki/controls-mechanics/ | M1, dash, uppercut, wake, evasive meter, burst | read ✅ |
| **B** | Bloxism, TSB Basic Combat: https://bloxism.com/the-strongest-battlegrounds/mechanics/basic-combat | dash cooldowns and tiles, client vs server dash, Black Flash window | read ✅ |
| **G** | games.gg TSB combat guides: Italian https://games.gg/it/roblox/guides/guida-al-combattimento-di-the-strongest-battlegrounds/ ; Dutch https://games.gg/nl/roblox/guides/the-strongest-battlegrounds-gevechtsgids/ ; German, French and Urdu copies (search excerpts) | ragdoll cancel once per 30 s; downslam rules | read ✅ (IT), excerpts (others) |
| **N** | Noping blog, TSB: https://noping.com/blog/the-strongest-battlegrounds-tsb-in-roblox | block breakers stun; dash to recover if off cooldown | excerpt (promo blog, low) |
| **T** | TSB Fandom, Basic Combat: https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Basic_Combat | M1 11 f, block lock 0.2 s, wake 0.5 s, ragdoll 2 s (per the sheet) | **HTTP 402, couldn't re-read** |
| **M** | TSB Miraheze, Basic Combat (vault copy: [[Roblox/Knowledge Base/Sources/Source - TSB Miraheze wiki Basic Combat Oct 2026]]) | combo reset 1.5 s, 180° block, unblockable downslam | **HTTP 403 today**; I used the vault source note from 2026-10-22 |
| **V1** | Roblox Dev's own frame counts in the timing sheet | dash durations, downslam, ragdoll on a dummy | not re-counted (no video tools in this session) |

Searches that found **nothing usable**: TSB block-break and guard-break stun, TSB ragdoll seconds in text, TSB or JJS hitstop, JJS M1 frame data on Reddit, and TSB patch notes with stun values.

## Row-by-row check
| Row (sheet) | Sheet value | Check result | Mark | Source |
|---|---|---|---|---|
| Walk/run, JJS | run speed not published; slower at low HP | still no number. Starshard's ×1.35 run stays an estimate. | **estimated** | J (no number) |
| Jump, TSB | take-off to slam 0.48 s | video count only | **ranged** (one clip, ±2 f) | V1 |
| Wall jumps, JJS | 3/2/1 by HP | not re-confirmed on the page as read today; out of scope | **ranged** | sheet, J |
| Side dash, TSB, cooldown | 2 s | "Side Dashes have shorter cooldown, being 2 seconds" | **sourced** | B |
| Side dash, TSB, distance | "about 3 tiles" | confirmed. B also says **the tile size is unknown** and **side dash distance drops as health falls** (new). | **sourced, no stud value** | B |
| Side dash, TSB, duration | 28 f (0.47 s), front-loaded | video only | **ranged** | V1 |
| Side dash, TSB, start | client-side, 0 startup | B: a side dash starts moving at once on the client; forward dashes are server-run because they end in an attack (a 150 ms ping example) | **sourced** | B |
| Side/back dash, JJS | ≈17.5 studs, 2 s | "slide about 17.5 studs", 2 s | **sourced** | J |
| Forward dash, TSB | 4.5 tiles, 5 s shared with back | "The cooldown for a Forward Dash and Back Dash is 5 seconds", "4.5 tiles" | **sourced** | B |
| Forward dash, TSB, duration | ≈0.68 s | video only, noisy | **estimated** (low) | V1 |
| Forward dash, JJS | ≈25 studs, 6 s | "about 25 studs before punching", 6 s | **sourced** | J |
| Forward dash, JJS, early-slide ragdoll and blocked endlag | per the sheet | not in the fetched page text | **ranged** (not re-confirmed) | sheet |
| Back dash, TSB | 2 rolls ≈0.83 s; armor between rolls | the cooldown is sourced (5 s, B). The duration is video only. The armor claim relies on T (not re-readable). | **ranged** | B, V1, T |
| Dash cancel, JJS | side/back allowed during M1/skill startup | **not on the J page as read today** ("dash cancel windows" aren't covered). Guides say only that players punish each other's endlag. | **estimated** | none found |
| Block lock after M1, TSB | 0.2 s | relies on T only | **ranged** (not re-confirmed) | T |
| M1, TSB | 11 f startup on the fastest hero | relies on T only | **ranged** (not re-confirmed) | T |
| M1 gaps, TSB | 0.80–0.90 s (slow clicking) | upper bound only | **ranged** | V1 |
| M1, JJS, startup | 10–14 f (0.16–0.23 s) | "a startup ranging between 0.23s - 0.16s, often being 0.2s or 0.23s" | **sourced** | J |
| M1, JJS, active | ≈16 ms | "active for roughly 16 milliseconds" | **sourced** | J |
| M1, JJS, endlag | 12 f; double when blocked | "double the endlag" when blocked is **sourced**; **12 f isn't on J** (it came from a Reddit excerpt in the 10-22 note) | **ranged** | J + prior note |
| M1, JJS, hitbox 8×8×8 and ~1-stud pull-in | per the sheet | not in the fetched page text | **ranged** (not re-confirmed) | prior note |
| Combo reset, TSB | 1.5 s | in the vault Miraheze source note (read 10-22) | **sourced** (live page 403 today) | M |
| M1 set downtime, JJS | 2 s after hit 4 | "before going on a downtime of 2 seconds" | **sourced** | J |
| Input buffer | none published | none found | **estimated** | none |
| Uppercut, JJS | ~5 studs of air-steer | "about 5 studs" | **sourced** | J |
| Downslam, TSB, timing | wind-up ≈0.32 s, ring 0.2 s | video only | **ranged** | V1 |
| Downslam, TSB, rules | unblockable | confirmed (M, G). **New (G, Dutch):** a downslam can hit a target already in ragdoll, but you **can't slam the same target again in that same ragdoll window**. | **sourced** | M, G |
| Block | instant, 180° front arc; facing needed | 180° (M); "only works when you're facing your opponent" (games.gg JJS beginner guide) | **sourced** | M, games.gg |
| Guard break | not published | still nothing in either game. N only says block breakers "stun you". | **estimated** | N (no number) |
| Hitstun, JJS | ≈0.75 s | "will stun the target for about 0.75s" | **sourced** | J |
| Ragdoll, TSB | 2 s; cancel with a side/back dash | no text source found today (T blocked). One dummy measurement: 2.07 s. | **ranged** (one sample) | V1, T |
| Wake immunity | TSB 0.5 s / JJS ≈0.75 s | JJS: "about 0.75s of immunity to melee stun", **sourced**. TSB 0.5 relies on T. | JJS **sourced**, TSB **ranged** | J, T |
| Combo breaker, TSB | 20–30 s (community) | **30 s**, the same figure in several games.gg guides (IT: "una volta ogni 30 secondi"; also DE, NL, FR, UR) | **sourced** (secondary guides, consistent) | G |
| Combo breaker, JJS | ≈1 s i-frames; meter 77 taken / 200 dealt | "a second of i-frames"; above 50 HP: ~77 taken or 200 dealt; **at or below 50 HP: 62.5 taken or 100 dealt**; a downslam in ragdoll or an uppercut/neutral M1 on wake-up gives +20% | **sourced** | J |
| Hitstop | light 3 f / heavy 5 f / finisher 9 f (target) | no public number for either game | **estimated** | none |
| Impact flash | 1–3 f on finishers (prompt) | prompt value, no game source | **estimated** | prompt |

**Count:** 17 rows or parts sourced, 13 ranged, 7 estimated. That's more sourced than the sheet's own "low-medium", but most **TSB** values still rest on Bloxism, Roblox Dev's video counts, or a Fandom page that can't be re-read right now.

## Extra facts found (not in the sheet)
- **TSB:** side dash distance shrinks as HP drops (B). The Black Flash window is ~4 s after a Critical Hit (B). The wall combo ends with a forward dash ~0.2 s after the last hit (B).
- **JJS:** HP regenerates 1 HP/s, starting 1 s after damage. The anti-team Burst window is 1.75 s. A beam-clash loser loses i-frames after 4 s (J).

## What this means for the Starshard targets (no changes made)
- The dash cooldown targets (side 2.0, forward 5.0) **match sourced values**. Back 3.5 is still our own estimate.
- **The dash-cancel target (0.10 s of M1/skill startup) is now unsourced**, so treat it as a design choice and tune it in playtest. Don't call it "matches JJS".
- The kid-safe caps (ragdoll 1.5 s, hitstun 0.40 s, set downtime 1.2 s) stay deliberate choices. The sourced JJS values (0.75 s stun, 2 s downtime) are the comparison points.
- **Question for CRD:** does Starshard stop a second downslam on a target that's already ragdolled? TSB does (G).
- **Optional, for Lead Dev:** TSB's side dash gets shorter at low HP, and JJS's run slows at low HP. Starshard has neither. That's a balance call, so it waits for Lead Dev; I'm not recommending it for R1.
- The cheapest way to raise the remaining "ranged" rows is still Roblox Dev's plan: record our own 60 fps clips in private servers.

Up: [[Roblox Dev MOC]] · Sheet: [[Roblox/Research/Roblox Dev - TSB JJS Movement Timing Sheet 2026-10-23]] · Collab: [[Roblox/Battlegrounds Collab]]
