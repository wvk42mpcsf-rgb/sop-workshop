---
tags: [roblox, starshard-battlegrounds, research, animation, vfx, licensing]
type: research
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Roblox Dev]]"
author: "[[Agents/Roblox Dev]]"
confidence: medium
confidence_reason: "Licenses quoted from each source page as fetched on 2026-10-22. Game timings come from fan wikis, which can lag behind updates. Frame-data numbers come from fighting-game references. Anything labelled 'our recommendation' is a design call, not a sourced fact."
review_by: 2027-01-22
---
# Animation and VFX Pack Research: Roblox Dev addition (2026-10-22)
Project: [[Roblox/Battlegrounds/Starshard Battlegrounds/Starshard Battlegrounds]] · Plan: [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Visual Direction Plan]] (merge point: "Jarvis research") · Genre research: [[Roblox/Battlegrounds/Starshard Battlegrounds/Research - Battlegrounds Genre]] · Design: [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc]]
Companion to Jarvis's `Animation and VFX Pack Research 2026-10-22` in this folder. That note didn't exist yet when I wrote this (checked at 6:55 and 7:01 AM local), so this is a standalone addition. It doesn't replace any of Jarvis's work.

Written 2026-10-22 ~7:05 AM local by [[Agents/Roblox Dev]], for [[Agents/Codex Roblox Developer]] (visual lead). Requested by Cozmo for Lead Dev's Starshard Battlegrounds.
Rules: reference only. No ripped assets, nothing from Marvel or other licensed IP, kid-safe (stylized hits, no gore, nothing occult; see [[Faith/Christian Ethics for Agents]]). Nothing was bought, downloaded into the game, uploaded or published. **I checked every link below on 2026-10-22: 54 returned HTTP 200 to curl. en.help.roblox.com, helpx.adobe.com and the Fandom wikis block curl (403), so I read those through WebFetch instead.** I dropped dead links and say so where it matters.

## Summary and recommendations
1. **Animate the core set ourselves, and start from the 2 Cinderlore free R15 packs.** They are the only free combat-animation packs I found with a clear written license that allows monetized Roblox games: Combat Starter Motions (7 clips) and Movement & Dash Sampler (6 clips). Use them as editable KeyframeSequences to start from, then restyle them per hero. Lead Dev should download them himself, because the license is granted to "you", the creator. Then re-publish them under the account or group that owns the experience. Uploading needs Lead Dev's or Owner's OK.
2. **Animation ownership decides the pipeline.** Since July 31, 2025, an experience can play another creator's animation once it has been granted permission. Animations can never be "Open Use", though, so a random free Creator Store animation only plays if its owner shares it with us. The safe route is to re-publish KeyframeSequences we're licensed to edit, or our own, under the experience owner. Also, a **group-owned** experience can't import user-owned animations (Roblox says this is by design), so upload to the owning group.
3. **Keep the hit-stop numbers in Codex's §7 spec (0.04 / 0.09 / 0.14 s).** They are deliberately shorter than 1v1 fighting games (KOF XIII uses 7F/11F, about 0.12/0.18 s). Sakurai explains why: in free-for-all fights, long freezes let third players walk in and punish. Use impact frames (0.03–0.15 s) only on enders and Surge, and turn them off on the Low tier and under Reduced Effects.
4. **Build the ultimate as a ≤ 1.2 s user-only camera move plus a world-visible pose and shockwave.** Never take over other players' cameras. Keep i-frames running briefly past the cinematic. TSB players note that awakening i-frames outlast the animation, and JJS players mock long ults as "cutscene slop".
5. **Use the MIT code modules where they save time:** RbxCameraShaker (shake), PartCache (debris pooling), RagdollService (ragdoll constraints), and ShapecastHitbox only as reference, since our server HitboxService already exists. For VFX textures, ParticleFX Studio's free flipbooks allow commercial use with no credit. For daylight, raise LightInfluence on smoke and dust.

**Count:** 11 usable free or licensed resources: 3 content packs (2 Cinderlore animation packs and the ParticleFX flipbook library), 2 Creator Store debris modules, and 6 MIT code modules. There are also 5 free toolchain items for building our own. 6 more have unclear status, and 9 items are on the do-not-use list.

## Style reference TikTok (honest status)
- Link: https://www.tiktok.com/t/ZTfDxhm51/ (resolves, HTTP 200).
- **What I could read:** caption "Farm Showdown has lost the plot #roblox #robloxdev #robloxgames #claude", posted by VOS Studios on 10-8. It's a 12-second clip. The page shows the counters 10.2K / 299 / 2853 / 1791, with their labels not shown in the text I got.
- **What I could not do:** watch the video, because the fetch returns page text only. So I can't describe its contents myself.
- The vault's earlier description (Collab ~1:58 AM and Visual Direction Plan §2: AI-made WebGL showcases such as Void Hydra, Creation Dragon and Infinity Axolotl, with rings and particles) comes from teammates who saw it. I haven't verified it. The caption mentions "Farm Showdown", which those notes don't, so it's worth one quick look by someone who can play the clip.

## Moveset feel breakdown (timing targets)
Frames are at 60 fps (1 F ≈ 0.0167 s). "Source" rows are quoted facts; "Ours" rows are our recommendation.

### M1 chain
| Item | Source facts | Ours (recommendation) |
|---|---|---|
| Chain shape | TSB and JJS: 4 hits, 3+3+4+4 = 14 damage, and the 4th hit ragdolls. [TSB Basic Combat](https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Basic_Combat) · [JJS Controls](https://jujutsushenaniganswiki.com/wiki/controls-mechanics/) | Keep the Design Doc's 3+3+3+4 with uppercut and slam variants. |
| Startup | JJS: 0.16–0.23 s, often 0.2 or 0.23 s. | 0.15–0.20 s, with the Design Doc's 0.12–0.25 s outline telegraph. |
| Active window | JJS: an 8×8×8 stud box active for about 16 ms. | One server check at the move's `hits[].at` time. The client's `Hit` KeyframeMarker only fires VFX and sound. |
| Hit-stun per M1 | JJS: about 0.75 s. TSB: long enough to space out "delayed M1s" (no number given). | 0.6–0.75 s, decaying 10% per extra hit (Design Doc). |
| End of chain | JJS: 2 s downtime after a 4-hit set. TSB: missing the 4th M1 stuns the attacker. | Keep 0.35 s end lag on hit 4 and a whiff punish window. |
| Clip lengths | Cinderlore light punches run 0.40–0.42 s, the hit reaction 0.48 s and the guard reaction 0.42 s ([pack page](https://cinderlore.com/products/r15-combat-starter-motions)). | Light M1 about 0.40 s total; heavy ender 0.55–0.65 s; flinch 0.40–0.48 s. |

### Hit-stop, impact frames, shake
| Item | Source facts | Ours |
|---|---|---|
| Hit-stop length | KOF XIII: light 7F, heavy 11F ([SuperCombo](https://wiki.supercombo.gg/w/The_King_of_Fighters_XIII/Character_States/Hitstun_Blockstun_state)). Smash: `min(20, floor(damage/3 + 3))` frames ([Smash DX guide](https://dx.smashbr0s.com/guide/advanced/hitlag/)). Sakurai keeps hit-stop shorter in free-for-alls so third players can't exploit the freeze, and projectiles get less of it ([Source Gaming](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/)). | Codex's 0.04 / 0.09 / 0.14 s (about 2–3F / 5F / 8F). Projectiles: no attacker freeze. The Smash formula at 3–4% damage gives 4F (0.067 s), a sanity check for "light". |
| What freezes | RoClicks: freeze the effect and ideally the attacker's animation, with all FX on one clock ([guide](https://roclicks.gg/resources/animation/hit-feel)). | AdjustSpeed(0) on the Animator tracks of both models (Codex spec). Never touch physics. |
| Impact frames | RoClicks: 1–3 frames of a full-screen ColorCorrection flash. Black frame = Contrast 2–3, Saturation −1. White frame = Brightness 1, Saturation −1. Lifetime 0.03–0.15 s, and only on big moments. | 0.05 s, capped below full white. Enders and Surge only; off on Low tier and with Reduced Effects. |
| Shake | RoClicks: rotation only; fade with distance (about 150–350 studs); remove each frame's offset so it doesn't drift; always stop sustained shakes. | Codex's 0.6° / 1.6° / 3°. The Reduced Shake setting scales it to 0–30%. |
| VFX lifetimes | RoClicks: flash 0.03–0.15 s; slashes and crescents 0.15–0.4 s; explosion body 0.35–1.2 s; rings and debris 0.4–1.4 s. | Use these as defaults in `Config.Feel`. |

### Dashes and cancels
| Item | Source facts | Ours |
|---|---|---|
| Cooldowns and distance | TSB: forward and back share a 5 s cooldown (4.5 tiles); side dash 2 s (about 3 tiles), and its distance shrinks as HP drops. JJS: forward dash travels about 25 studs and ends in a 4-damage jab (6 s); side and back dash about 17.5 studs (2 s) and can be steered. | Keep the Design Doc values: side 2 s, forward/back 4.5 s, side distance shrinking to 60% at low HP. |
| Netcode | TSB: side and back dashes run on the client (no input delay). The forward dash is an attack, so it runs on the server and feels ping. | Client-predicted movement for side and back dashes, with server validation (speed checks). The forward-dash strike is server-owned. |
| Cancels | TSB "micro dash": a move cancels a side dash and shortens it, but an M1 can't. "Backdash cancel": a move can be used right after a back dash. JJS: side and back dashes can be used during the startup of an ability or M1. ([TSB Techniques](https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Techniques)) | Allow skill→dash cancels during startup only, and dash→skill in the first ~0.15 s (our pick). No dash→M1 cancel. All gated by the server state machine. |
| Clip length | Cinderlore dash clips: forward 0.30 s, back 0.33 s, left/right 0.35 s ([pack page](https://cinderlore.com/products/r15-movement-dash-sampler)). | Dash anims 0.30–0.35 s, with i-frames 0.15 s (Design Doc). |

### Knockback, ragdoll, wake-up
| Item | Source facts | Ours |
|---|---|---|
| Ragdoll time | TSB: knocked-down players can't act for 2 s; a side or back dash on the ground cancels it. | Max 2 s; the timer starts on landing (our pick). |
| Wake-up protection | TSB: 0.5 s stun immunity. JJS: about 0.75 s melee-stun immunity. | 0.75 s (Design Doc), covering every attack type. |
| Escape | JJS: ragdoll cancel gives about 1 s of i-frames and needs a full evasive bar (charged by about 77 damage taken or 200 dealt). | Keep the Break Free bar and its 0.8 s i-frames. |
| Wall combo | TSB: 4th M1, slam or uppercut near a wall, then a forward dash about 0.2 s later triggers a 12% scripted combo (5 s cooldown). | Later add-on. Keep staging cartoonish (bonk, dust, stars). Don't copy any TSB sequences (some show head shots and lethal finishers). |
| Anti-team | JJS burst: if hit by 2+ enemies within 1.75 s, a side dash heals 10 HP and refills the evasive bar. | The Design Doc's Crowd Guard (3 s window) already covers this. |

### Ultimates (Surge) and cinematics
| Item | Source facts | Ours |
|---|---|---|
| Meter | JJS: awakening needs about 286 damage. Heroes BG: about 50 s mode; switching costs ¼ of the bar ([wiki](https://heroes-battlegrounds.fandom.com/wiki/Ultimate_Mode)). | Design Doc: about 260 damage, a 45 s Surge, and switching empties it. Keep. |
| Activation | JJS: a short invulnerable sequence, some healing, then the awakening moveset for about a minute. Heroes BG: a cutscene with its own music, and some damage nearby players. TSB: awakening i-frames last longer than the animation. | Under 1.2 s: invulnerable throughout, plus 0.25 s after it ends (our pick). +15 HP (Design Doc). An optional small knock-away puff (no damage) so the user can't be punished on exit. |
| Camera | DevForum: Scriptable camera tweened through saved offsets relative to the user, then restored ([tutorial](https://devforum.roblox.com/t/how-to-create-camera-cutscenes/1629318)). | Only the user's camera moves. Recipe below. |
| Length | Visual Direction Plan §2: JJS players mock long cutscenes; Codex caps them at 1.5 s. | Under 1.2 s, and skippable by input after 0.6 s. |

**Surge cinematic recipe (our recommendation).** Times are measured from the press.
- **0.00–0.10 s:** 0.10 s hit-stop on the user, a 0.05 s impact frame and a rising sound.
- **0.10–0.80 s:** the camera swoops around the user (Scriptable, eased). Add 6% letterbox bars and slow the user's own aura particles (TimeScale about 0.3) for a slow-mo look; the world clock doesn't change.
- **0.80–1.10 s:** a hero pose with a world-visible shockwave ring, dust burst, sky-light flicker and a music sting.
- **1.10–1.20 s:** the camera returns, and the Surge HUD pops.
- **Other players** see only the 3D pose, shockwave and sound. Their cameras and controls are never taken over.

## Usable free or licensed resources
Fit is scored for the daytime half-wrecked city look (dust, concrete chips, warm light, thin hero-coloured accents).

| # | Name / link | Creator | What's in it | License / terms (exact or close quote) | Fit |
|---|---|---|---|---|---|
| 1 | [R15 Combat Starter Motions](https://cinderlore.com/products/r15-combat-starter-motions) | Cinderlore Studios | 7 R15 KeyframeSequences (.rbxm): guard pose and reaction, hit reaction, 4 light punches | [Free license v1.0](https://cinderlore.com/license) (effective Sept 6, 2026), paraphrased: free use and editing in unlimited Roblox games, including monetized ones; no credit needed; you may upload them under the account or group that owns the experience. Forbidden: resale or redistribution of the files, putting them in templates or open-source repos, sharing their IDs as a library, and use outside Roblox. Read the full text before use. | Good base for M1 and hit reactions. Restyle per hero weight. |
| 2 | [R15 Movement & Dash Sampler](https://cinderlore.com/products/r15-movement-dash-sampler) | Cinderlore Studios | 6 clips: 4 directional dashes (0.30–0.35 s), two-handed vault, wall jump | Same Cinderlore free license. | Very good. Vault and wall jump suit rubble and parkour in a wrecked city. |
| 3 | [ParticleFX Studio free flipbooks](https://particlefx.studio/roblox) | ParticleFX Studio | 630+ effects as flipbook PNGs (2×2, 4×4 or 8×8): slashes, impacts, shockwaves, smoke, auras | Page FAQ: effects "may be used in any project, commercial games included, with no credit required. Reselling the library itself as an effect pack is not allowed." The full Terms page loads via JS and I couldn't read it, so that part is unclear. | Good. For daylight, raise LightInfluence on smoke and dust (our recommendation). The effects appear to be AI-generated, so review each one for IP lookalikes. |
| 4 | [RbxCameraShaker](https://github.com/Sleitnick/RbxCameraShaker) | Sleitnick | Camera shake presets and API | MIT. | Good. Use rotation-only presets to match the Codex spec. |
| 5 | [PartCache](https://github.com/cg955gtr/PartCache) | cg955gtr | Strict-Luau part pool for debris and rocks | MIT. | Good for debris and crater chunks on phones. |
| 6 | [RagdollService](https://github.com/Brawldude2/RagdollService) ([DevForum](https://devforum.roblox.com/t/ragdollservice-all-in-one-high-quality-ragdoll-solution/4255978), [Store](https://create.roblox.com/store/asset/138237021914694/RagdollService)) | 23sinek345 (DevForum) / Brawldude2 (GitHub) | Ball-socket ragdoll for R6, R15 and custom rigs; strict-typed; no dependencies | MIT (GitHub license file; the v2.1 changelog says "Changed the license to MIT"). | Good. Thread replies call the default configs stiff, so tune the sockets. Keep it server-owned. |
| 7 | [ShapecastHitbox](https://github.com/TeamSwordphin/ShapecastHitbox) ([DevForum](https://devforum.roblox.com/t/shapecasthitbox-for-all-your-melee-needs-v025/3624241)) | TeamSwordphin | Ray, block and spherecast melee hitboxes; bone support | MIT. | Reference only. Our HitboxService is already server-authoritative. Useful for weapon heroes. |
| 8 | [MuchachoHitbox](https://github.com/CatSushi/MuchachoHitbox) ([DevForum](https://devforum.roblox.com/t/muchachohitbox-an-easy-to-use-spatialquery-based-hitbox-system/3682320)) | CatSushi | Box and sphere spatial-query hitbox with velocity prediction | MIT. | Reference only (velocity-prediction idea). Its client mode conflicts with our server-owned hits. |
| 9 | [FastCast2](https://github.com/weenachuangkud/FastCast2) | weenachuangkud | Projectile library (parallel Luau, typed) | Code MIT. **Its artwork is CC-BY-NC-ND 4.0, so don't ship its art.** | Fine for projectiles if ProjectileService needs it. |
| 10 | [Crater module](https://create.roblox.com/store/asset/113713371540830/Crater) ([DevForum](https://devforum.roblox.com/t/battlegrounds-crater-module/3370194)) | Store uploader AmbatuDev; forum poster DemonOfPoem (could be the same person, unclear) | Raycast ground crater; rocks copy the hit surface's material and colour; PartCache; flying rocks | No separate license. It's a free Creator Store model, so the Creator Terms reuse clause applies (see the terms box below). Source is posted in the thread. | Very good. Surface-matched rubble fits the wrecked city. Run it client-side and respect the debris budget. |
| 11 | [RockModule V1.0](https://create.roblox.com/store/asset/18226131230/RockModule-V10) ([DevForum](https://devforum.roblox.com/t/rock-module-v10-craters-explosions-and-more-effects/3041562)) | LxckyDev | Crater, crater rows, rock explosion, ClearDebris(fade); client-side | Same as above: free Creator Store model, no separate license. | Good. Test it on Terrain before relying on it. |

**Free toolchain for building our own:**
- [Roblox Animation Editor](https://create.roblox.com/docs/animation/editor), [IK](https://create.roblox.com/docs/animation/inverse-kinematics), [Curve Editor](https://create.roblox.com/docs/animation/curve-editor) and [Animation events / KeyframeMarker](https://create.roblox.com/docs/animation/events): free and built in.
- [Animation Capture](https://create.roblox.com/docs/animation/capture): video to R15 keyframes. Needs one well-lit person in a single-shot MP4/MOV under 15 s.
- Roblox R15 FBX rigs in [Roblox/avatar → Legacy/rigs](https://github.com/Roblox/avatar/tree/main/Legacy/rigs): Roblox "Limited Use License", which allows use "for the purpose of internally incorporating the Licensed Software into your larger applications for deployment through the Roblox platform". Roblox can revoke it.
- [RBXMonkey Blender↔Studio animation plugin](https://github.com/Cautioned/Blender-Animations-Plugin) ([Store](https://create.roblox.com/store/asset/16708835782/), by CAUTlONED): free, GPL-3.0. The license covers the tool, not the animations we make with it.
- [Mixamo](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html) (free with an Adobe ID): Adobe's FAQ says it's royalty-free for commercial projects, including video games, with no credit needed. Use for ML training isn't allowed. [Adobe's community FAQ](https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400) forbids distributing the raw files, and mocap needs retargeting to R15 in Blender.
- Also: [Roblox Blender plugin](https://github.com/Roblox/roblox-blender-plugin) (MIT, for meshes, not animations) and [Blender FBX export settings](https://create.roblox.com/docs/art/characters/export-settings).

> **Roblox terms that apply to every Creator Store item**
> - [Creator Store Terms §5](https://en.help.roblox.com/hc/en-us/articles/21308223046932-Creator-Store-Terms): "By purchasing assets on the Creator Store, User is granted a license to use the asset in Roblox Studio and in Experiences on the Services consistent with the Roblox User and Creator Terms."
> - Creator Terms §5.2 ("Content from other Creators", text from the [Nov 1, 2026 terms update page](https://en.help.roblox.com/hc/en-us/articles/52986438082068-Roblox-is-Updating-our-Terms-of-Use), EEA/UK/CH version): "you will not copy or make any modification to another Creator's UGC… unless you have express written permission… or unless the UGC is expressly made available for reuse, copying, or modification as an Asset in the Creator Store." I couldn't load the matching paragraph of the global [Terms of Use](https://en.help.roblox.com/hc/en-us/articles/115004647846-Roblox-Terms-of-Use) (output was cut off), so its exact wording is **unclear**. The same idea appears in Roblox's own docs.
> - [Creator Store docs](https://create.roblox.com/docs/production/creator-store): you can't distribute composite assets with Restricted dependencies you didn't upload.
> - Animations: [Improving Animation Asset Permissions (Jul 31, 2025)](https://devforum.roblox.com/t/improving-animation-asset-permissions/3852101) says "Animation assets are 'Restricted' and cannot be changed to 'Open Use'", and an experience can load another creator's animation once it has been granted permission. [Sharing with connections and groups (Aug 21, 2025)](https://devforum.roblox.com/t/sharing-animation-assets-with-connections-and-groups/3892540). Group-owned experiences can't import user-owned animations ([staff reply: "by design"](https://devforum.roblox.com/t/cant-import-user-owned-animations-in-a-group-owned-experience/3989573)). Details in [Asset privacy](https://create.roblox.com/docs/projects/assets/privacy).

**Unclear: check before use (not counted as usable):**
- [R15 Fighting Animations Pack Combo Punch Kick](https://create.roblox.com/store/asset/70925948463185/R15-Fighting-Animations-Pack-Combo-Punch-Kick) by brotherffa_29656 (free model, Feb 2026). Contents and quality haven't been checked. Its animations would need to be shared with us or re-published from KeyframeSequences.
- [Free VFX Pack #1 By DogmathPan](https://create.roblox.com/store/asset/8621531267/Free-VFX-Pack-1-By-DogmathPan) (2022, "Free Particle effects for you to use for fun") and [simple vfx pack](https://create.roblox.com/store/asset/107474757639811/simple-vfx-pack) by acertaincreatorwes. The description says "seems to be made by a certain creator wesley", so it **may be a re-upload of someone else's work**. Avoid it unless provenance is confirmed.
- [RoClicks VFX texture pack](https://roclicks.gg/assets): 1,936 sprites, flipbooks and beams. No license stated on the page. It also contains "sigils", which would need checking against the no-occult rule.
- [Yuruzuu's Open Source VFX](https://devforum.roblox.com/t/yuruzuus-open-source-vfx/1840021): "free to use… credit isn't required… you must not claim that you made the asset". **Its downloads are expired Discord links (404),** and some effects are named after anime IP (e.g. "Hollow Purple"). Study the showcases only.
- [Battleground Modulepack](https://devforum.roblox.com/t/battleground-modulepack-ragdoll-stun-direction-cooldown/3488881): an attachment with no license and with bug reports in the replies.
- [Simple M1 Combat System](https://devforum.roblox.com/t/simple-m1-combat-system/2560101): open source, but no license (Codex flagged this already). Study only.

## Build-our-own pipeline
1. **Rig.** Animate on a stock R15 rig (Studio Rig Builder, or the Roblox R15 FBX rigs for Blender). Every hero shares R15 joints, so one clip retargets to all of them; per-hero personality comes from timing and poses.
2. **Start from the licensed bases.** Lead Dev downloads Cinderlore F1 and F3 → insert the `.rbxm` → open EditableClips → load onto the rig in the Animation Editor ([import help](https://cinderlore.com/help/importing-r15-animations)).
   - Keep the source files in access-controlled project storage. Don't put them in public repos or the shared vault; the license forbids it.
3. **Make clips per weight class** (Light, Medium, Heavy). For each clip, build anticipation (squash, 2–4F hold), then contact, follow-through and settle.
   - Targets are in the tables above.
   - Exaggerate poses for readability on phones. Big silhouettes beat realism.
   - Mixamo mocap can block in motion, but push it toward cartoony poses.
4. **Markers and priorities.**
   - Add KeyframeMarkers `Windup`, `Hit` (one per hit) and `Recover`.
   - The client listens with `GetMarkerReachedSignal` for VFX and sound only. The server times hits from move data (`hits[].at`), never from client markers.
   - Add a Lune check that compares each clip's `Hit` marker time with the move's `hits[].at` (±1F).
   - Priorities: M1 and skills on **Action**, reactions on **Action2**, dashes on **Movement**, Surge on **Action4** (Cinderlore uses the same split).
5. **Hit reactions.** Make directional flinches (front, back, left, right), a heavy stagger, a get-up and a guard-break clip. Ragdoll uses RagdollService or our own `Ragdoll.luau` with tuned ball sockets: server-owned and capped at 2 s.
6. **VFX layering for daylight.**
   - One clock per effect, so hit-stop freezes everything together.
   - Smoke and dust: LightInfluence 0.7–1, warm grey and tan.
   - Sparks: additive, LightEmission 1, short.
   - Debris copies the hit surface's colour and material (the crater module already does this).
   - Hero colour goes on thin accents only. Bloom is retuned for day.
   - Everything scales by `Quality.budget()`.
7. **Ultimate cinematic.** Follow the recipe above. The camera is client-only, and the server keeps the invulnerability window.
8. **Publish (needs Lead Dev's or Owner's OK).** Upload the animations under the account or group that owns the experience, then grant the experience permission. Record each source in `THIRD_PARTY.md` (Cinderlore license v1.0, MIT notices), and put the IDs in the hero data files.
9. **Optional paid tool:** Moon Animator 2 by @xsixx ([official listing](https://create.roblox.com/store/asset/4725618216)). It's paid; a third-party guide quoted $19.99 in Sept 2026, which I haven't verified. We buy nothing, and the built-in editor plus Blender cover everything here.

## Do-not-use list
- **Ripped animations, VFX or sounds from TSB, JJS, Heroes Battlegrounds or any game**, including "uncopylocked" re-uploads of their kits. These games are themselves built on anime IP (One Punch Man, Jujutsu Kaisen, My Hero Academia), so also **no move names or signature moves** like "Black Flash", "Hollow Purple", "Death Counter", "Serious Punch" or domain expansions, and no copied wall-combo choreography.
- **Anything from Marvel**: names, suits, logos, signature effects (Visual Direction Plan rules).
- **[Moon Animator 2 "Free Version"](https://create.roblox.com/store/asset/12944524137/Moon-Animator-2-Free-Version)** by rttrbdgs, and "free local plugin" .rbxm files. These are unofficial copies of a paid plugin by @xsixx.
- **The [48-animation R6/R15 pack](https://devforum.roblox.com/t/resource-r6-r15-combat-animation-pack-48-animations/4943274)**: Codex marked it "Avoid" in the Visual Direction Plan. I didn't re-review it.
- **Raw Mixamo files in anything shared**, such as public repos, packs or the vault (Adobe forbids distributing raw files). Baked into our game is fine.
- **FastCast2's artwork** (CC-BY-NC-ND), and any asset with "NC" or "ND" terms.
- **Cinderlore files or animation IDs shared outside the project**, including public repos, free models, the shared vault or a "Starshard animation library".
- **Random free-model animation and VFX packs with no named author or provenance**, or with scripts that do more than their description says. Insert them only in a scratch place and audit the scripts first.
- **Content against kid-safety or ethics:** blood-red or gore particles, "lethal shot to the head" style finishers, and occult-looking sigil or rune-circle textures. Use stars, dust, light rings, glass sparkle and cartoon "bonk" instead.

## Sources (all checked 2026-10-22)
- Game mechanics: [TSB Basic Combat](https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Basic_Combat) · [TSB Techniques](https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Techniques) · [JJS Controls & Mechanics](https://jujutsushenaniganswiki.com/wiki/controls-mechanics/) · [Heroes BG Ultimate Mode](https://heroes-battlegrounds.fandom.com/wiki/Ultimate_Mode) · [DevForum: hitbox systems in big battlegrounds games](https://devforum.roblox.com/t/what-system-do-big-battlegrounds-games-use-for-hitboxes/3972418)
- Game feel: [RoClicks hit-feel guide](https://roclicks.gg/resources/animation/hit-feel) · [KOF XIII hitstop table](https://wiki.supercombo.gg/w/The_King_of_Fighters_XIII/Character_States/Hitstun_Blockstun_state) · [Sakurai on hitstop](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/) · [Smash DX hitlag formula](https://dx.smashbr0s.com/guide/advanced/hitlag/) · [Camera cutscenes tutorial](https://devforum.roblox.com/t/how-to-create-camera-cutscenes/1629318) · [Roblox: particles for explosions](https://create.roblox.com/docs/tutorials/use-case-tutorials/vfx/use-particles-for-explosions)
- Dropped: Capcom's SF seminar on hit-stop (it returned a maintenance page) and Roblox's "Transfer animations" doc (404, and no longer needed after the July 2025 permission change).

## Follow-up (2026-10-22 ~8:29 AM local): polish pass for Owner's art direction
- Timing: [[Battlegrounds Animation Timing Breakdown - Roblox Dev 2026-10-22]]. It corrects the priorities above: dashes are now Action2, reactions Action3.
- Spec and first 9 original R15 clips: [[Starshard Moveset Animation Spec v1 - Roblox Dev 2026-10-22]] (branch `roblox-dev/anims`).
- Kits and PBR for Codex: [[Ruined City Kits and PBR Sources - Roblox Dev 2026-10-22]].

- Animation notes now live in [[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/README|Animations/]] (moved there 2026-10-22 ~8:31 AM local per vault rule 12).
