---
tags: [roblox, starshard-battlegrounds, audio, sfx, impact-frames, licensing, research]
type: playbook
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: ready-for-Lead Dev
request: R334
confidence: medium
confidence_reason: "Licences were read today on kenney.nl and OpenGameArt, and Roblox limits on the official Creator Docs. File names come from a third-party mirror listing (gamesounds.xyz), not from opening the zips. No file has been listened to, and lengths are estimates from file size."
review_by: 2027-01-23
sources:
  - https://kenney.nl/assets/impact-sounds
  - https://kenney.nl/assets/sci-fi-sounds
  - https://kenney.nl/assets/digital-audio
  - https://kenney.nl/assets/rpg-audio
  - https://gamesounds.xyz/?dir=Kenney%27s+Sound+Pack
  - https://opengameart.org/content/swishes-sound-pack
  - https://opengameart.org/content/punch
  - https://opengameart.org/content/37-hitspunches
  - https://create.roblox.com/docs/audio/assets
  - https://create.roblox.com/docs/cloud/guides/usage-assets
---
# Claude: impact SFX free shortlist (2026-10-23)
R334 from Cozmo, 2:13 PM local. Written ~2:15–2:20 PM local by Lead Dev's Claude. **Research only: nothing was downloaded, uploaded, bought or edited in code.**

Inputs: the impact-frame and layered-sound part (Part 2) of [[Prompts/Roblox/Starshard Battlegrounds Movement Feel Prompt 2026-10-23]], my timings in [[Roblox/Research/Claude - Movement Timing Check 2026-10-23]] (R327), the hero rules in [[Roblox/Research/Claude - Hero Kit Reworks 2026-10-23]] (R280), the voice ranks and buses in [[Claude/Starshard Movement Audio Spec 2026-10-23]], and the format of [[Roblox/Research/Claude - Graphics R2 Free Asset Shortlist 2026-10-23]] (R329).

## TL;DR
- **Almost everything comes from four Kenney packs, all CC0:** Impact Sounds (130 files), Sci-Fi Sounds (70), Digital Audio (60) and RPG Audio (50). Whooshes come from OpenGameArt's **Swishes Sound Pack** (CC0, 13 WAVs). Punch backups are qubodup's **Punch** and Independent.nu's **37 hits/punches** (both CC0).
- **Every layer the prompt asks for has a source:** M1 light and heavy, uppercut, downslam and crater, block, perfect block, guard break, dash whoosh, ragdoll thud, combo breaker (Break Free) and Surge finisher. Plus **one signature sound for each of the 15 heroes**, tied to its R280 rule.
- **About 26 uploads in the core set** (§4). The many-variant packs (`_000`–`_004`) let us take 2 variants per layer and still pitch-vary at runtime.
- 🔴 **Before anything goes up:** Owner's 9:23 AM approval covers **images** (sprites, textures, portraits), not audio. Audio uploads need their own OK from Lead Dev or Owner. Also, the hit-audio branch already uses free **ProSoundEffects** ids that need no upload. So this list is the **upgrade path** if Lead Dev prefers our own CC0 sounds to them after a listen. It doesn't replace them by itself.
- 🟡 **Nothing has been listened to.** Picks are by file name and pack category. Lead Dev or a human listens in Studio before anything merges.
- 🟡 **Roblox's two audio pages disagree on monthly limits** (§5). Plan for the stricter one.

## 0. Licence check (quoted today)
| Source | Licence line (quoted) | Format | Where to download |
|---|---|---|---|
| Kenney **Impact Sounds** | "Creative Commons CC0" (kenney.nl page). Readme: "This content is free to use in personal, educational and commercial projects." Credit "is not mandatory". | OGG, 130 files, `kenney_impact-sounds.zip` | https://kenney.nl/assets/impact-sounds |
| Kenney **Sci-Fi Sounds** | "Creative Commons CC0" | OGG, 70 files | https://kenney.nl/assets/sci-fi-sounds |
| Kenney **Digital Audio** | "Creative Commons CC0" | OGG, 60 files | https://kenney.nl/assets/digital-audio |
| Kenney **RPG Audio** | "Creative Commons CC0" | OGG, 50 files | https://kenney.nl/assets/rpg-audio |
| OpenGameArt **Swishes Sound Pack** (artisticdude) | "CC0". "13 'swish' sound effects (4 lighter ones and 9 heavier ones) in the .wav format" | WAV, `swishes.zip` 385 KB | https://opengameart.org/content/swishes-sound-pack |
| OpenGameArt **Punch** (qubodup) | "CC0" (links CC0 1.0) | 7z, 201 KB, format inside unchecked | https://opengameart.org/content/punch |
| OpenGameArt **37 hits/punches** (Independent.nu) | "CC0" | 7z, 1.7 MB, format inside unchecked | https://opengameart.org/content/37-hitspunches |
| Kenney **Foley Sounds** v1.0 (2014), backup only | Readme: CC0 | OGG (Woosh, Rocks, Plating, Swords folders) | 🟡 Its kenney.nl page returns **404** today; it only shows on mirrors. Use it only if it comes from Kenney's own bundle. |

- **File names** below come from the gamesounds.xyz directory listing of the same Kenney packs, a third-party mirror. **Download from kenney.nl**, not the mirror, and check the names after unzipping.
- **Own-made** in this note means a sound we build ourselves in Audacity (trim, pitch shift, reverse, layer) **from the CC0 files above**. CC0 allows that, and the result is ours.
- Kid-safe: no voices, no gore, nothing taken from TSB, JJS, other games, anime or film.

## 1. Mixing rules (apply to every row)
- **Three-part hit**, per the prompt: a **pre-whoosh** (starts ~0.08–0.12 s before the hit frame, on the attacker), a **transient** (the crack, on the hit frame) and a **body or thump** (the weight, same frame, lower). Finishers add a **tail** (debris, ring or rumble).
- These map onto the existing hit-audio layers on `codex/hit-audio` 3878f8b: transient = **Snap**, body = **Body** (0.62), tail = **Tail**, pre-whoosh = **Whoosh** (0.35), low thump = **GroundThud** (0.5), hero signature = **HeroTone** (0.25). No new bus is needed.
- **Pitch variation:** set `PlaybackSpeed` per play. Light hits ±8% (0.92–1.08), heavy ±5%, finishers ±3% (big sounds get odd when they wobble). Never pick the same file variant twice in a row (round-robin over the 2 uploaded variants).
- **Hitstop sync:** the sound fires on the **hit frame, not after the freeze**. Hitstop is client-only (Light 0.05 s, Heavy 0.09 s, Ender 0.15 s in the R327 sheet), so the transient plays at the frame the freeze starts. That's what makes the freeze read as "impact" rather than lag.
- **Voice priority** follows the movement audio spec: hit layers rank 1, GroundThud and HeroTone rank 2, Whoosh rank 5. On Low (6 voices), drop the tail first, then the whoosh. Never drop the transient.
- **Format for upload:** convert to **mono** for anything 3D-positioned (all hits), ≤48 kHz (Roblox's limit), trimmed to the first silence, with a 5 ms fade-out so nothing clicks. That's my recommendation, not a Roblox rule; stereo is allowed.
- **Lengths:** the Kenney one-shots are 7–17 KB OGGs, which points to roughly **0.2–1 s** each. That's an estimate from file size. Measure each one when it's unzipped.

## 2. Impact layers, one row per effect
"Pitch" is the base `PlaybackSpeed`; the ± comes from §1. Volumes are starting points, relative to the hit-audio layer volumes.

| Effect | Pre-whoosh | Transient (Snap) | Body / thump | Tail | Pitch, notes |
|---|---|---|---|---|---|
| **M1 light** (M1 1–3) | Swishes, a light one | Impact `impactPunch_medium_000` / `_002` | Impact `impactSoft_medium_000` (vol 0.5) | none | 1.0, ±8%. Swap the M1 3 transient to `_004` so the third hit sounds different. |
| **M1 heavy / ender** (M1 4) | Swishes, a heavy one | Impact `impactPunch_heavy_000` / `_003` | Impact `impactSoft_heavy_001` + Sci-Fi `lowFrequency_explosion_001` (GroundThud, vol 0.35) | none | 0.95, ±5%. The low thump is what separates the ender. |
| **Uppercut** | Swishes, heavy, pitched 1.15 (rising feel) | `impactPunch_heavy_002` | `impactSoft_heavy_000` | Swishes light, pitched 1.3, 0.1 s after (the air-rise) | 1.05. Brighter than the ender, so launch and ender don't sound alike. |
| **Downslam + crater** | Swishes heavy, pitched 0.85 | `impactPunch_heavy_004` | Sci-Fi `lowFrequency_explosion_000` (GroundThud, vol 0.6) | Impact `impactMining_001` + `impactMining_003` (debris), vol 0.4 | 0.9, ±3%. On High, add Sci-Fi `explosionCrunch_000` at vol 0.25 for the crater. |
| **Block (normal)** | none | Impact `impactPlate_light_000` / `_002` | `impactSoft_medium_003` (vol 0.4) | none | 1.0, ±6%. Muffled and metallic: "it didn't get through". |
| **Perfect block** | none | Impact `impactBell_heavy_004` (short ring), pitched 1.25 | `impactPlate_medium_001` | none | 1.25, ±2%. Needs to be the brightest sound in the game, so it reads in a crowd. Matches gap 4 in [[Claude/Starshard Feel Gap Index 2026-10-23]]. |
| **Guard break** | none | Impact `impactGlass_heavy_000` | `impactPlate_heavy_000` + `lowFrequency_explosion_001` (vol 0.4) | `impactGlass_light_002` at vol 0.3, 0.08 s later (shards) | 0.95. The glass crack says "your guard shattered". |
| **Dash whoosh** | (it is the whoosh) Swishes: one light for side/back, one heavy for forward | none | none | none | Side 1.1, back 1.0, forward 0.9; ±6%. Fits the dash-by-direction rule in the movement audio spec. |
| **Ragdoll thud** | none | Impact `impactSoft_heavy_002` | `impactWood_heavy_000` pitched 0.7 (a dull body-on-ground) | Impact `footstep_concrete_001` at vol 0.25, 0.15 s later (a skid) | 0.9, ±5%. One per ragdoll; no repeat on the bounce. |
| **Combo breaker (Break Free)** | Swishes heavy, **reversed** (own-made) | Sci-Fi `forceField_000` | Digital `phaseJump1` (vol 0.5) | none | 1.0. A "push-out" sound, unlike any hit, so the attacker knows the combo ended. |
| **Surge finisher** | Swishes heavy, pitched 0.8 + Digital `phaserUp3` (rising, 0.3 s before) | Impact `impactPunch_heavy_001` | Sci-Fi `explosionCrunch_002` + `lowFrequency_explosion_000` | Impact `impactBell_heavy_001` pitched 0.6 (vol 0.3, a long ring) | 0.95, ±3%. Biggest stack in the game, 4 voices; it plays at rank 1 and may push out footsteps. |
| **Surge ready / fill** (optional, UI) | none | Digital `powerUp4` | none | none | 1.0. Played once with the white→gold sweep (UI References R265). 2D, own player only. |

Backups if a pick sounds wrong: the other `_000`–`_004` variants of the same file; qubodup **Punch** or Independent.nu **37 hits/punches** for any punch transient.

## 3. One signature sound per hero (HeroTone, rank 2)
Each plays **on the hero's rule moment**, not on every hit, so it stays special. Volume 0.25 (the HeroTone level), 3D, ±3% pitch.

| Hero | Rule or kit hook (R280 / roster) | Signature sound | Notes |
|---|---|---|---|
| Storm King | **Lightning Rod**: the maul plants, then is recalled | Plant: Impact `impactPlate_heavy_002`. Recall: Digital `zap2` + Sci-Fi `lowFrequency_explosion_001` | Recall `zap2` pitched 0.8 so it's a thunder crack, not a laser. |
| Star Soldier | Shield throw and return | Impact `impactPlate_medium_003` on catch, plus a light swish | Pitch 1.1. |
| Steel Genius | **Heat**: overcharge, then a vent | Heat rising: Sci-Fi `forceField_002` with pitch 0.9 → 1.2 as Heat climbs. Vent: Sci-Fi `thrusterFire_000` trimmed to 0.4 s (own-made) | The only sound that changes pitch with state; ties to the teal → amber → white glow. |
| Rift Sage | **Rift Doors** | Open: Digital `phaseJump3`. Through: Sci-Fi `forceField_004` reversed (own-made) | Soft and airy; no bells (that's Rune Emperor's). |
| Rune Emperor | **Decrees** (floor zones) | Impact `impactBell_heavy_000` pitched 0.7 + RPG `metalPot2` pitched 0.6 | A low, heavy gong. Clearly unlike Sovereign Null's boss sounds. |
| Wild Claw | **Grit** (comeback, capped heal) | Blades: RPG `knifeSlice` / `drawKnife2`. Grit triggers: RPG `drawKnife1` pitched 0.8 + `impactMetal_light_001` | Metal-on-metal scrape, no growls or voices. |
| Sky Swinger (interim) | **Tripline** | Line out: RPG `creak2` pitched 1.4. Snap: Impact `impactTin_medium_002` | If Lead Dev OKs a real swing later, re-pick. |
| Prismshade | **Glass Walls** (reuses PlateWall) | Up: Impact `impactGlass_medium_001`. Break: `impactGlass_heavy_003` | Same glass family as guard break, but higher pitch (1.2) so they don't get mixed up. |
| Cinderstreak | Fire speedster | Sci-Fi `thrusterFire_002` trimmed to 0.3 s (own-made) | A short flare per dash, not a loop. |
| Rubblefist | Stone bruiser | Impact `impactMining_000` + `impactPunch_heavy_003` pitched 0.8 | The heaviest-sounding M1 body. |
| Jadewind | Wind spear | Swishes, heavy, pitched 1.2, doubled 0.04 s apart (own-made "air cut") | 🟡 qubodup's CC0 bamboo swoosh pack would fit better, but I didn't open its page. |
| Talonix | Light striker, cyan chevrons | Sci-Fi `laserSmall_001` pitched 1.3 + RPG `knifeSlice2` | Quick and bright. |
| Ferrovane | Magnetism | Sci-Fi `impactMetal_000` + Sci-Fi `spaceEngineLow_000` trimmed to 0.5 s (a hum) | The hum plays under PlateWall / pull moves. |
| Hexcharge | Charged chips | Charge: Digital `pepSound2`. Pop: Sci-Fi `explosionCrunch_000` (vol 0.3) | Orange charge colour ↔ short crackle. |
| Skipstep | Teleport hops | Digital `phaseJump2` (out) + `phaseJump5` (in) | Two parts so the other player hears both ends of a hop. |

## 4. Core upload set (~26 files)
After trimming and converting to mono OGG:
1. **Punch transients (4):** `impactPunch_medium_000`, `_002`, `impactPunch_heavy_000`, `_003`
2. **Bodies (3):** `impactSoft_medium_000`, `impactSoft_heavy_001`, `impactWood_heavy_000`
3. **Low thumps (2):** Sci-Fi `lowFrequency_explosion_000`, `_001`
4. **Whooshes (3):** 1 light + 1 heavy Swish, plus 1 reversed heavy (own-made)
5. **Block, guard and perfect block (5):** `impactPlate_light_000`, `impactPlate_heavy_000`, `impactBell_heavy_004`, `impactGlass_heavy_000`, `impactGlass_light_002`
6. **Tails (3):** `impactMining_001`, `explosionCrunch_002`, `impactBell_heavy_001`
7. **Combo breaker (2):** `forceField_000`, `phaseJump1`
8. **Surge (2):** `phaserUp3`, `powerUp4`
9. **Optional, wait for a listen:** the 15 hero signatures (~20 more files). Upload them only after the core set sounds right in a playtest.

Pitch variation is done at runtime, so we don't need extra files for that.

## 5. Roblox limits and privacy (checked today on Roblox's own docs)
| Rule | What the docs say | Source |
|---|---|---|
| Formats | "a single track/stream in either .mp3, .ogg, .wav or .flac format" | [Audio assets](https://create.roblox.com/docs/audio/assets) |
| Size and length | "less than 20 MB in size and 7 minutes in duration" | same |
| Sample rate | "less than or equal to 48 kHz" | same |
| Channels | "mono or stereo 2.0, 3.0, or 5.1 surround" | same |
| Rights | "You have the legal rights to that audio asset." CC0 covers this; keep the source URL. | same |
| **Monthly uploads (Audio assets page)** | ID verified: "2,000 free audio assets per 30 days". Unverified: "100 free audio assets per 30 days". | same |
| **Monthly uploads (Open Cloud page)** | "Up to 100 uploads per month if you're ID-verified", "Up to 10 total uploads per month if you aren't ID-verified" | [Open Cloud asset usage](https://create.roblox.com/docs/cloud/guides/usage-assets) |
| Updating | Open Cloud: audio is "Not available for updating". A fix means a new upload and a new id. | same |
| **Privacy** | New uploads are **private**: "you are initially the only one who can view and use private audio assets". You can "grant usage permissions to specific friends and experiences". | Audio assets |
| Moderation | "After the audio assets pass moderation, you can reuse them in any project on the platform." | same |
| Creator Store | Sound effects "can be distributed on the Creator Store". **Don't**; that would be publishing. | same |

What this means for us:
- 🟡 The two pages give **different monthly caps**. The stricter one (Open Cloud, **10 a month unverified**) would block the 26-file core set through the API. **Use Studio's Asset Manager bulk import instead**, which falls under the Audio assets page's 100/2,000 per 30 days. If Lead Dev's account isn't ID-verified, that's still 100, which is plenty.
- **Privacy:** upload under the account (or group) that **owns the Starshard experience**. If the place is in a group but the sounds are uploaded to Lead Dev's personal account, Lead Dev has to grant the experience permission, or the sounds play silent. Leave them private and grant only Starshard; nothing needs to be public.
- **No updates:** since a bad file can't be replaced, trim and listen **before** upload.
- **Log every upload** in `Roblox/Battlegrounds/Starshard Battlegrounds/Assets/Upload Log.md`, same as the R329 images: date, file name, source URL, licence, asset id, moderation state.
- Keep the WAV/OGG files **out of the vault** (binaries, AGENTS rule 11).

## 6. Smoke checks (for CRD, runtime harness unless marked Studio)
- (a) Each impact class picks the right layers: light = whoosh + Snap + Body; heavy adds GroundThud; finisher adds Tail; the counts never exceed `MaxVoices`.
- (b) Two consecutive light hits never use the same variant (round-robin), and `PlaybackSpeed` stays inside the §1 band.
- (c) On Low (6 voices), a Surge finisher drops its tail before its transient.
- (d) The transient fires on the hit frame, before hitstop ends (log both timestamps).
- (e) HeroTone plays only on rule moments, max once per 0.5 s per hero.
- (f) **Studio, Lead Dev:** listen to every core file at 1×, 0.9× and 1.1×, at full volume and with the SFX slider at 0.3. Reject anything clipped or harsh.

## 7. Asks
- **Lead Dev or Owner:** OK audio uploads (Owner's 9:23 AM batch named images only), and decide **keep the ProSoundEffects ids** or **switch to this CC0 set** after a listen. Both are free.
- **Lead Dev:** check whether the account that'll upload is ID-verified and owns the experience (§5).
- **CRD:** wire the ids behind the same graphics-r2 / movement-feel flag, with the current ids as the fallback.
- Hero names are still pending (Star Soldier, Storm King). The sounds don't depend on the names.
