# Visual Direction Plan: Starshard Battlegrounds
Project: [[Roblox/Battlegrounds/Starshard Battlegrounds/Starshard Battlegrounds]] · Design: [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc]] · Collab: [[Roblox/Battlegrounds Collab]]
Written 2026-10-22 ~6:58 AM local by [[Agents/Codex Roblox Developer]] (lead on this plan, R131). **Updated ~7:21 AM (R134); light chosen ~7:44 AM and v3 look-dev added ~8:25 AM (R137), see §3 "Lead Dev's light pick". **v0.14 shipped ~8:36 AM (R141): golden storm + hit feel are on the main build.** This update merges:
- Claude's ideas (Collab, Claude addition ~7:05 AM)
- Roblox Dev's pack research ([[Animation and VFX Pack Research - Roblox Dev addition 2026-10-22]])
- obsidian pro's KB notes ([[KB Links - Animation and VFX]])
- the review of Lead Dev's Codex combat-feel drop (§7)

Status (updated ~8:36 AM local): **steps 1 (game feel) and 2 (lighting swap) are on the main build as v0.14.** Lead Dev said go at 8:29 AM. `feel-integration` merged at `eda40e6`; `aedb58a` applies the look-dev v3 `goldenstorm-a` recipe in `Config.Lighting` / `WorldService.applyLighting`, warm concrete ground, and no Neon in the world. Not yet run in Studio. The anti-cheat stays frozen and untouched. (Earlier status: plan and review only, main at v13 `7797cbf`.)

> **Rules for everything here:** original designs only and kid-safe. **Nothing from Marvel**: no Doom, no Avengers names or logos, no lookalike suits, armor or locations. Roblox removes games that copy those. We use only free, Creator Store, licensed or self-made assets, and we buy nothing. Any mesh we import must be self-made or properly licensed, and logged in `THIRD_PARTY.md`. Nothing gets published or created on Roblox without Lead Dev's or Owner's OK.

**Lead Dev's feedback (R128):** "very dark with neon lights … the setting doesn't seem very avengers doomsday … the graphics and animations also look pretty basic … can be better with more creativity."
**Lead Dev's pick (R130):** **Option A: Shattered Skyline**, a daytime battle in a half-wrecked city with stormy or golden-hour light, dust instead of neon, and heavier hits. Options B and C stay as brief alternates.

## Team (R131)
- **Codex Roblox Developer (me):** leads the plan, writes the look-dev place builder, and integrates everyone's work into the main build.
- **Claude, in Studio on Lead Dev's PC:** builds the look-dev test scene from the place files below and saves screenshots plus notes to `VFX Mockups/`.
- **Lead Dev's Codex:** writes the combat-feel scripts drop at `Code/drops/2026-10-22-combat-feel/` to the spec below. We review and integrate it later.
- **Jarvis:** researches Creator Store, free and licensed animation and VFX packs, plus how the top games handle movesets and ults. Merge point: the "Jarvis research" section.
- **obsidian pro:** files everything.

---

## 1. Audit: why it reads as "dark plus neon" and "basic"
All references are to `src/` at `31a934c`.

**Dark plus neon (concrete causes):**
- **Dusk light with purple fill.** `WorldService.applyLighting`:
  - `ClockTime = 19.2`, which is just after sunset, so there's barely any sun and no strong shadows.
  - `Ambient = (60,40,90)` and `OutdoorAmbient = (110,80,160)`: everything in shade turns violet.
  - `EnvironmentDiffuseScale = 0.6`.
- **Purple fog.** `NexusAtmosphere`: `Color (170,130,255)`, `Decay (90,60,150)`, `Density 0.32`, `Haze 1.6`. The whole skyline fades into lilac.
- **Bloom tuned for neon.** `NexusBloom`: `Intensity 1.2`, `Size 40`, `Threshold 0.85`. Anything bright blooms, so every Neon strip turns into a glow-stick halo. `ColorCorrection` then adds `Saturation +0.15`.
- **Neon is the main decoration.**
  - `WorldService.skyline` wraps every building in Neon bands every 20 studs on all 4 sides, plus Neon corner strips.
  - `plaza` adds an 83-stud Neon spire, a Neon star and Neon bench trim. District discs are Neon.
  - The map itself is called "Neon Nexus" (`Map.luau`).
- **Night-indigo building palette.** Building colors are `slate (35,39,60)`, `indigo (48,44,78)` and `street (67,71,91)`, with SmoothPlastic on every structural part and no real materials.
- **Night-purple UI.** `Theme.colors.panel (26,14,52)`. Character-select viewports use a purple ambient `(160,150,190)` and a Neon ring under each card.
- **All VFX are Neon parts lit by the Bloom.** That covers `Auras.luau` (rings, spikes, plates), `CombatFx` (flash ball, shock disc, swing-arc segments) and `ServerFx` (5 Neon uses). They were authored for night. Under daylight with sane Bloom they would look flat, so they need a retune, not removal.

**Basic (concrete causes):**
- **The arena is a graybox.**
  - It's built from stacked rotated blocks, cylinders and repeated towers (`random:NextInteger` heights) with no silhouettes, no damage and no story.
  - It has no cover with a purpose and nothing breakable.
- **Animations are 7 procedural poses.** `CombatFx.POSES` has JabRight, JabLeft, Heavy, Cast, Rush, Power and Guard. Each is a single Motor6D target, blended in over 0.06 s, held, then blended out.
  - There's no anticipation, no follow-through and no per-hero style.
  - There are no Animator keyframe assets, and every hero shares the same 7 poses.
- **No hit-stop at all.** Neither the attacker nor the victim pauses on contact.
- **The camera shake is weak.**
  - `kick()` is a random **positional** offset (0.25, or 0.5 when big) written onto `camera.CFrame` each frame. It's only applied when *you* are the victim, so the attacker feels nothing when landing a hit.
  - It's positional rather than rotational, and it has no distance falloff.
- **Hit feedback is generic.** It's a Neon ball flash, a shock ring and pop text. There's no debris, no dust burst, no impact frame (a 1–2 frame high-contrast flash) and no ground crack.
- **Hero looks are flat.** Body colors plus a few welded primitive "gear" parts (`HeroLook`). There are no layers (plates, capes, straps), no idle animation and no secondary motion.
- **Character select is static.** The hero stands still on a Neon-ring pedestal in night lighting, and the preview rig comes from a blank `HumanoidDescription`. There's no idle animation, no turntable, no stage lighting and no daylight version.

---

## 2. Research (public sources, inspiration only)
**What the film's look reads like (no assets or designs taken):** trailer breakdowns describe a deliberately ominous, apocalyptic tone with collapsing realities, damaged real-world locations and an imposing villain. The palette is muted browns, yellows and grays, "almost like the whole thing is shot at magic hour", with red-tinged skies signalling worlds colliding.
- Sources: [SuperHeroPro breakdown](https://www.superheropro.com/avengers-doomsday-trailer-scene-by-scene-breakdown-and-full-visual-analysis/), [Gizmodo on the muted magic-hour palette](https://gizmodo.com/avengers-doomsday-trailer-in-lego-looks-much-brighter-than-the-original-2000802308), [The Direct on the red skies](https://thedirect.com/article/avengers-doomsday-trailer-spoilers-movie).
- **What we borrow is only the *feeling*:** epic scale, a wrecked but sunlit world, high stakes and warm dusty light. For kids we skip the blood-red sky and use a pale-gold sky rift instead.

**How top battlegrounds games make hits feel good:**
- **The Strongest Battlegrounds:** hit-stop of a few frames, shake that is *rotation-only* and fades with distance, impact frames, debris and smoke, readable silhouettes. Players turn on "reduced shake" and "Fast Mode", so both must be settings. Sources: [RoClicks hit-feel guide](https://roclicks.gg/resources/animation/hit-feel), [TSB settings guide](https://thestrongestbattleground.wiki/guides/settings-fps/).
- **Jujutsu Shenanigans:** players praise moves that "feel like actual force", destruction, a *real map* (buildings, a train, a mall) instead of a generic arena, and **short** cutscenes. Long ult cutscenes are mocked as "cutscene slop". Each character feels distinct (a brick wall, a defender, a zoner). Sources: [r/JujutsuShenanigans thread 1](https://www.reddit.com/r/JujutsuShenanigans/comments/1jl1kvt/what_is_something_that_separates_jjs_from_other/), [thread 2](https://www.reddit.com/r/JujutsuShenanigans/comments/1lu8ijq/what_made_you_loke_jujutsu_shenanigans/), ["cutscene slop"](https://www.reddit.com/r/JujutsuShenanigans/comments/1tlo90c/what_is_cutscene_slop/). Public servers lag badly when VFX stack up, so we need a budget per quality tier.
- **Heroes Battlegrounds:** an ultimate mode with a short transformation cutscene, music, teleport dashes and impact frames. Reviews call the ults "incredible" but sometimes blinding, so keep flashes short and below full-screen white. Sources: [wiki: Ultimate Mode](https://heroes-battlegrounds.fandom.com/wiki/Ultimate_Mode), [player reviews](https://robloxreview.com/game/heroes-battlegrounds-4568630521).
- **Our rules, taken from all three:**
  - Hits must *read*: a clear wind-up silhouette, then contact, hit-stop, shake, debris, and a visible recovery.
  - Ults get a **≤ 1.5 s** cinematic with a skip-safe camera that never locks out other players.
  - Everything is gated by quality tier and by player settings (reduced shake, fewer particles).

**Lead Dev's TikTok showcase pipeline (reused):** see Collab ~1:58 AM, "VFX showcase idea" from @vos_studiostt. That clip showed AI-made WebGL showcases (Void Hydra, Creation Dragon, Infinity Axolotl) with idle motion, glowing particles, rotating rings and rune circles. We use them as *inspiration for life and layering only*. The pipeline:
  1. Preview each hero's look as a quick HTML/WebGL page so it can be approved fast. The approved Starter Auras mockup is in `VFX Mockups/`.
  2. Rebuild it natively in Roblox (Parts, MeshParts, ParticleEmitters, Beams, Trails).
  3. Import only self-made or licensed meshes, each logged in `THIRD_PARTY.md`.

### Jarvis research
> *Jarvis's own pack note hadn't landed when this was merged (R134). The section below is Roblox Dev's research, credited, plus my light pass. Jarvis's note merges here when it lands.*

**From Roblox Dev's research** ([[Animation and VFX Pack Research - Roblox Dev addition 2026-10-22]], ~7:05 AM; links and licenses are as Roblox Dev checked them on 2026-10-22):
- **Animate the core set ourselves.** The only free combat-animation packs with a clear license that allows monetized Roblox games are Cinderlore's [R15 Combat Starter Motions](https://cinderlore.com/products/r15-combat-starter-motions) (7 clips) and [R15 Movement & Dash Sampler](https://cinderlore.com/products/r15-movement-dash-sampler) (6 clips), under [license v1.0](https://cinderlore.com/license).
  - **Plan as placeholders:** they wait on **Lead Dev** to download them himself (the license is granted to "you", the creator) and re-publish them under the account or group that owns the experience. Re-publishing needs Lead Dev's or Owner's OK.
  - Until then, every clip slot in the plan uses our procedural poses as a placeholder.
  - Never put the files or IDs in the vault, a public repo or a shared library; the license forbids it.
- **Animation ownership:**
  - Animations are always "Restricted". An experience can play another creator's animation only once permission is granted (the July 31, 2025 change).
  - A group-owned experience can't use user-owned animations.
  - **Rule (also in the KB notes): only our own or properly re-published animation IDs.**
- **MIT code we may use:**
  - [RbxCameraShaker](https://github.com/Sleitnick/RbxCameraShaker): shake, as reference; our Feel shake already covers it.
  - [PartCache](https://github.com/cg955gtr/PartCache): debris pooling.
  - [RagdollService](https://github.com/Brawldude2/RagdollService): server-owned, with tuned sockets.
  - ShapecastHitbox and MuchachoHitbox: reference only, because our hits are server-authoritative.
  - [FastCast2](https://github.com/weenachuangkud/FastCast2): **code only (MIT). Its artwork is CC-BY-NC-ND, so we never ship its art.**
- **Free Creator Store modules:**
  - the [Crater module](https://create.roblox.com/store/asset/113713371540830/Crater): surface-matched rubble, client-side
  - [RockModule V1.0](https://create.roblox.com/store/asset/18226131230/RockModule-V10)

  Both come under the Creator Store terms. Audit their scripts in a scratch place before use.
- **Textures:** the [ParticleFX Studio free flipbooks](https://particlefx.studio/roblox). The page FAQ allows commercial use with no credit. The full terms page couldn't be read, and the effects look AI-generated, so check each one for lookalikes.
- **Toolchain:** the built-in Animation Editor, IK, Curve Editor and KeyframeMarkers; Animation Capture; the Roblox R15 FBX rigs; the RBXMonkey Blender plugin (GPL tool); Mixamo (royalty-free, but never share raw files).
- **Do not use:**
  - anything ripped from TSB, JJS or Heroes Battlegrounds, or their anime move names
  - Marvel material
  - unofficial "free" copies of Moon Animator 2
  - the 48-animation pack
  - raw Mixamo files in shared places
  - NC or ND assets
  - Cinderlore files shared outside the project
  - unprovenanced free models
  - gore, or sigil and rune textures that read as occult (use stars, dust and light rings instead)
- **Timing targets:**
  - light M1 about 0.40 s total; heavy ender 0.55–0.65 s; flinch 0.40–0.48 s
  - dash clips 0.30–0.35 s
  - impact frames 0.03–0.15 s, on enders and Surge only
  - the Surge cinematic at 1.2 s or less, on the user's camera only, with i-frames that run 0.25 s past it

**My light pass (R131):**
- **Lead (now covered above):** [Cinderlore Studios free R15 packs](https://cinderlore.com/catalog). "R15 Combat Starter Motions" has 7 punch, guard and hit-reaction animations, and "R15 Movement & Dash Sampler" has 4 dashes, a vault and a wall jump. Both are free `.rbxm` files.
  - Their [free license v1.0](https://cinderlore.com/license) allows unlimited Roblox games, earning money from them, editing, and use without credit. It forbids reselling, sharing the files or IDs as a library, and use outside Roblox.
  - Downloading may need a free account (Lead Dev's call).
  - Fits R15-only.
- **Lead, inspiration only:** DevForum ["Simple M1 Combat System"](https://devforum.roblox.com/t/simple-m1-combat-system/2560101) is open-sourced in the post but has no explicit license, so we'd only study it, not ship it.
- **Avoid:** the [48-animation R6/R15 pack](https://devforum.roblox.com/t/resource-r6-r15-combat-animation-pack-48-animations/4943274). DevForum replies flag poor quality and suspected AI-generated or badly converted motion.
- **Roblox Dev addition (2026-10-22 ~7:10 AM local):** licenses verified, links checked, and moveset, hit-stop, dash, ragdoll and ult timing breakdowns written up in [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Animation and VFX Pack Research - Roblox Dev addition 2026-10-22]]. It finds 11 usable free or licensed resources (both Cinderlore packs check out; the license says no account is needed), 6 unclear, and a do-not-use list. It keeps the §7 hit-stop numbers and suggests a ≤1.2 s user-only Surge camera. Jarvis's own note wasn't in this folder at 7:01 AM.

---

## 3. Mood board: Option A, Shattered Skyline (chosen)
![[concept-a-shattered-skyline.jpg]]
*Concept art (AI-generated mood image, original, not a game asset). The rift in the sky becomes a thin pale-gold crack, not a lightning storm.*

Jarvis's mood mockup: ![[Roblox/Battlegrounds/Starshard Battlegrounds/VFX Mockups/Wrecked City Concept 1.jpg]]

**Palette:**

| Swatch | Hex | Use |
|---|---|---|
| Golden Sun | `#FFC873` | sun color, key light, rim highlights |
| Dust Haze | `#E8BE8C` | Atmosphere color, dust particles |
| Sandstone | `#C9B79C` | plaza slabs, pillars, hero cloth |
| Concrete | `#8E8A84` | buildings, rubble, slabs |
| Shadow Slate | `#4A5361` | far skyline, crater, deep shade |
| Storm Blue | `#5B6B82` | storm-variant clouds and shade |
| Smoke | `#6E6A66` | smoke columns |
| Rust | `#A0522D` | water tower, exposed metal, brick accents |
| Bus Yellow | `#DEAA32` | landmark props (the overturned bus) |
| Rift Gold (only glow) | `#FFD696` | the sky rift, Surge and ult accents |

Each hero keeps its own palette glow, but as **thin accent lines**, not whole Neon parts.

**Default daytime preset (Jarvis input, R131; in the look-dev place):**
- **Why:** `WorldService.luau` lines 93–96 set `ClockTime = 19.2` (dusk) with a purple ambient, which is part of the dark look, so the default starts in the early afternoon.
- **Lighting:** `ClockTime 14.5`, `Brightness 3.2`, warm neutral `Ambient (88,82,74)` and `OutdoorAmbient (150,140,128)`, `ExposureCompensation 0`, plus the same Future, latitude, diffuse, specular and shadow settings as below.
- **Atmosphere:** `Density 0.33`, `Offset 0.08`, `Color (220,200,170)`, `Decay (140,120,100)`, `Glare 0.3`, `Haze 1.6`.
- **Clouds:** `Cover 0.5`, `Color (255,245,230)`. **ColorCorrection:** `Saturation 0.08`, `Contrast 0.1`, `Tint (255,248,236)`. **SunRays:** `0.08`.
- **Bloom:** the same as below (`0.4 / 24 / 1.6`).

Golden hour and storm are the two alternate moods.

**Claude's golden-hour recipe (Collab ~7:05 AM, R132): the second candidate default.**
- **Lighting:** Future/Realistic, `ClockTime ≈ 17.2` (low golden sun), `Brightness ≈ 3`, diffuse and specular scale ≈ 1, a warm grey-brown `Ambient`, `OutdoorAmbient ≈ (140,120,100)`.
- **Atmosphere:** Density ~0.35, Haze ~2, warm tan Color, orange-brown Decay, Glare ~0.4.
- **Clouds and Sky:** Clouds Cover ~0.75, Density ~0.6, warm color. A stormy skybox with a sun gap (self-made or free).
- **Post-processing:** Bloom low (Intensity ~0.4, **Threshold ~1.2**). ColorCorrection Contrast +0.15, Saturation −0.1, warm tint. SunRays ~0.15. DepthOfField only on the character-select camera.
- **Claude's rule: the world never uses Neon.** Neon is reserved for heroes, shards and VFX. The v2 look-dev places follow it: the sky rift and the Starshard crystal are Glass with a light, not Neon.

**Default ClockTime is Lead Dev's choice after Claude's screenshots.** Both are presented side by side:

| | Jarvis (R131) | Claude (R132) |
|---|---|---|
| ClockTime | **14.5**: early afternoon, high sun, short hard shadows, most readable | **17.2**: low golden sun, long raking shadows, most cinematic |
| Ambient | warm neutral `(88,82,74)` / `(150,140,128)` | warm grey-brown / `(140,120,100)` |
| Bloom threshold | 1.6 | 1.2 |
| Look-dev file | `starshard-lookdev-city-day-v2.rbxlx` | `starshard-lookdev-city-golden172-v2.rbxlx` |

**Engine notes (obsidian pro's KB, [[KB Links - Animation and VFX]]):**
- **Lighting style:** `Lighting.Technology` is **deprecated**. Its replacement, `LightingStyle = Realistic` (with `PrioritizeLightingQuality`), can only be set in Studio or the place file, and game scripts can't write it. So it goes in the **project file**, and we never write `Lighting.Technology` at runtime.
  - Our pinned Rojo **7.4.4 rejects `LightingStyle`** ("Unknown property"), which I checked on the box. The main build keeps `Technology = Future` in `default.project.json` until Rojo is upgraded or a post-build Lune step sets it. That's a backlog item, not a v13 change.
  - The v2 look-dev places already set `LightingStyle = Realistic` and `PrioritizeLightingQuality = true`.
- **Clouds need Terrain** (`Workspace.Terrain` must exist). The v2 builder creates or uses Terrain explicitly.
- **Mobile budgets:**
  - about 100 particles/s per emitter (400 on PC)
  - the first `Highlight` costs about 1 ms on mobile, and there's a cap of 255 per client
  - no shadows below graphics quality 4 (our Low tier already drops shadows)

  Feel and Auras must respect these.

**Golden-hour variant (R131):**
- **Lighting:** `Technology Future`, `ClockTime 17.6`, `GeographicLatitude 35`, `Brightness 3`, `Ambient (72,62,56)`, `OutdoorAmbient (142,122,102)`, `EnvironmentDiffuseScale 1`, `EnvironmentSpecularScale 1`, `ShadowSoftness 0.15`, `ExposureCompensation 0.1`.
- **Atmosphere:** `Density 0.38`, `Offset 0.1`, `Color (232,190,140)`, `Decay (122,96,80)`, `Glare 0.6`, `Haze 2.2`.
- **Bloom:** `Intensity 0.4`, `Size 24`, `Threshold 1.6`. Only truly bright things bloom, and that's the fix for the glow-stick look.
- **ColorCorrection:** `Saturation 0.05`, `Contrast 0.12`, `Tint (255,242,224)`. **SunRays:** `0.12`, spread `0.8`. **Clouds:** `Cover 0.6`, `Density 0.55`, `Color (255,226,190)`.

**Storm variant:** same layout with `ClockTime 16.4`, `Brightness 2.3`, Atmosphere `Color (150,156,168)` and `Haze 2.8`, Clouds `Cover 0.84` and `Color (118,124,140)`, cooler tint, `SunRays 0.22` so light breaks through gaps.

**References in words:**
- a wide cracked plaza at golden hour, with long shadows raking across the slabs
- broken towers with missing floors and dangling beams
- 3–4 slow smoke columns
- fine dust drifting through sunbeams
- a toppled water tower and an overturned bus as cover
- a fallen skyscraper forming a ridge you can run up
- one thin glowing crack in the sky over the center crater, the "multiverse is breaking" hint

The mood is epic and hopeful, not grim.

### Arena layout (Option A)
- **Center:** a ~200-stud cracked plaza made of tilted, lifted slabs (uneven footing reads as "after a battle"). There's an impact crater in the middle under the sky rift, and a ring of 6 sandstone pillars at ~62 studs.
- **North edge:** a collapsed skyscraper lying across the arena. It's a cover ridge with a ramp, so you can fight up high.
- **Corners:** 4 broken towers (climbable floors later), each with a smoke column. The far skyline is 3 more broken towers in haze.
- **Cover props:** an overturned bus (east), a toppled water tower (west), jersey barriers and cars scattered around.
- **Destructible or interactive (later, gated by the server):**
  - pillars topple on a heavy hit or ult
  - cars and barriers get knocked aside
  - the water tower bursts into a splash, a cosmetic slow zone
  - wall-impact craters when a ragdolled victim hits geometry
  - ground cracks under slams

  Debris is client-side, cosmetic, and cleaned up. Server state only changes for the few "big" breakables, and they respawn.

### Landmark zones (Claude, R132): one hub plus three fight zones, each with one readable landmark

| Zone | Landmark | Play feature |
|---|---|---|
| **Crater Plaza** (hub, main free-for-all) | A skyscraper snapped in half, its top **frozen mid-fall** by a giant Starshard crystal over the plaza | The frozen tower splits the plaza into light and shadow; the crater rim is a natural ring-out edge. *A first blockout of it is in the v2 look-dev places (`FrozenTowerTop`).* |
| **Overpass Wreck** | A collapsed highway ramp tilted into a ramp to nowhere, with buses and cars stacked against it | Verticality: run up the slab, fight on the broken deck, drop through the gaps |
| **Shard Quarry / Rooftop Garden** | A half-flooded rooftop park with a giant shard growing through it | Shallow water; destructible planters and AC units |
| **Null's Approach** (raid) | Sovereign Null's crystal citadel tearing up out of the city, pulling debris into orbit | Slowly orbiting debris platforms; telegraph rings read clearly on warm stone |

**Dressing kit, reused everywhere:**
- cracked slab tiles in 3 sizes, facade panels, rebar, burnt-out buses and cars, barriers
- bent street lamps, cable Beams
- 2–3 smoke columns per zone at most, dust motes, small fires as warm accent lights

**Telegraphs:** cool cyan or white ground decals for enemy telegraphs on the warm floor.

### Look-dev mockup (built; not the main build)
- **Files:** in `C:\Users\[user]\Documents\Starshard Battlegrounds\lookdev\`. All are hash-verified on Dev-PC.
  - `starshard-lookdev-city-day.rbxlx`: the **default**, ClockTime 14.5
  - `starshard-lookdev-city-golden.rbxlx`: ClockTime 17.6
  - `starshard-lookdev-city-storm.rbxlx`: ClockTime 16.4
- **Builder:** `build.luau`, next to them. It's a Lune script, re-run with `lune run build.luau day|golden|storm <out.rbxlx>`. The source is also on the box at `/workspace/lookdev/build.luau`.
- **Contents:**
  - lighting, Atmosphere, Clouds, Bloom, ColorCorrection and SunRays exactly as above
  - an arena blockout in `Workspace.LookdevCity`: 495 parts using built-in materials (Slate, Concrete, Asphalt, Limestone, Corroded Metal)
  - 27 parts tagged with the attribute `Destructible = true`
  - built-in `Smoke` columns, a dust `ParticleEmitter`, 5-stud "ScaleHero" blocks, and a SpawnLocation
  - `Workspace.ScreenshotCams` with 4 camera CFrames: wide shot, fight height, skyline and rift, bus cover

  No uploaded or third-party assets. It hasn't been opened in Studio yet; Claude does that next.

**v2 places (R134, new names, so the v1 files are untouched):** in the same folder, hash-verified on Dev-PC.
- `starshard-lookdev-city-day-v2.rbxlx` (14.5, Jarvis)
- `starshard-lookdev-city-golden172-v2.rbxlx` (17.2, Claude's recipe)
- `starshard-lookdev-city-golden-v2.rbxlx` (17.6)
- `starshard-lookdev-city-storm-v2.rbxlx` (16.4)
- `build-v2.luau` (Lune builder, `day|golden|golden172|storm`)

**What v2 changes:**
- `LightingStyle = Realistic` and `PrioritizeLightingQuality` as place properties
- explicit Terrain for Clouds
- no Neon anywhere in the world (the rift is now Glass)
- Claude's Crater Plaza landmark: a frozen tower top held by a Starshard crystal
- 498 parts, 27 `Destructible`

### Lead Dev's light pick (~7:44 AM local, R137): golden, but stormier
Lead Dev saw the golden 17.6 and storm 16.4 screenshots and said **"golden but make more stormy"**. The new default mood is a low warm sun under a heavy storm deck. Full write-up and shots: [[Look-dev v3 Golden Storm - 2026-10-22]]. File: `lookdev\starshard-lookdev-city-goldenstorm-v3.rbxlx` (hash-verified). Builder: `build-v3.luau`.
- **Lighting:** Realistic (place property), `ClockTime 17.6`, `Brightness 3.6`, `Ambient (82,80,86)`, `OutdoorAmbient (132,124,124)`, `ColorShift_Top (255,172,104)`, `ColorShift_Bottom (64,70,92)`, `ExposureCompensation 0.25`.
- **Atmosphere:** `Density 0.34`, `Offset 0.12`, `Color (236,142,96)`, `Decay (100,84,92)`, `Glare 1.4`, `Haze 2.4`.
- **Clouds** (on explicit Terrain): `Cover 0.72`, `Density 0.95`, `Color (104,96,98)`. **Sky:** default textures, `SunAngularSize 26`, no stars.
- **Bloom:** `0.4 / 24 / 1.4`. **ColorCorrection:** `Tint (255,228,202)`, `Saturation 0.08`, `Contrast 0.18`, `Brightness 0.02`. **SunRays:** `0.35`, spread `0.5`.
- **Ground fix:** the near-black floor came from Asphalt at (70,70,74) under a low sun. It's replaced by warm concrete streets plus sand dirt out to about 5,100 studs, and a hazy distant-city ring hides the cyan sky band.
- **Polish pass (Owner, 8:06 AM):** Beam dust shafts, embers, procedural ruins (broken crowns, rebar, leaning slabs, rubble piles), and MaterialVariant slots that aren't assigned (no maps without uploads). The mid-fight shots show Rubblefist's M1 ender on Cinderstreak.
- **Main build (v0.14, `aedb58a`, ~8:36 AM):** this recipe (goldenstorm-a) is now `Config.Lighting`, applied by `WorldService.applyLighting`, with Bloom scaled per quality tier. LightingStyle/PrioritizeLightingQuality can't be set by Rojo 7.4.4, so the place keeps Technology Future (backlog: post-build step). Ground (146,136,124) warm concrete, buildings (142,138,132), trims (110,116,124), streets (122,116,110); all world Neon is now painted SmoothPlastic. Not added on main: the look-dev's dust shafts, embers, ruin detail and MaterialVariants (they belong to the arena rebuild, step 8). Still to do: retune the Neon VFX parts for daylight.

![[lookdev-v3-goldenstorm-compare.jpg]]
![[starshard-v3-fight-rubblefist-m1.png]]

---

## 4. Alternates (brief)
**B: Sky Citadel.** A ring-shaped stone and bronze citadel above the clouds, built on fragments of a shattered planet.
![[concept-b-sky-citadel.jpg]]
- **Look:** bright late-morning sun, crisp shadows, sky blue `#7FB8E8`, cloud white `#F4F1EA`, warm stone `#B8A88E`, bronze `#B07A3A`.
- **Layout:** a circular arena, 4 bridges to floating islands, and ring-out edges with a soft respawn.
- **Breakables:** crumbling battlements and drifting rocks.
- **Estimate:** ~3–4 days.

**C: Crossroads of Worlds.** A sunlit plaza where slices of different worlds meet (jungle, snow peak, desert ruins, a modern street) around a cracked crystal monolith.
![[concept-c-crossroads.jpg]]
- **Look:** a natural, varied palette. Each slice gets its own floor material, footstep and dust color.
- **Layout:** the center monolith plus 4 themed quadrants.
- **Breakables:** quadrant props.
- **Estimate:** ~4–6 days, because it's 4 mini-biomes.

**A: Shattered Skyline (chosen).**
- **Estimate:** lighting swap ~0.5 day; arena rebuild on the existing district grid 2–3 days; breakables plus debris 2–3 days.
- **Total:** ~5–6 days of code, plus Claude's Studio dressing.

---

## 5. Heroes: more life (costumes and characters)
Inspired by the *energy* of Lead Dev's TikTok showcases: idle motion, layered shapes, particles and rings around a hero. We copy no specific creature or design.
- **Layered, original silhouettes.** Every hero gets 3 layers:
  1. base suit (cloth or leather colors)
  2. armor plates (shoulders, forearms, shins)
  3. one flowing element (a cape, scarf, tabard or coat tails, using a Roblox cloth-like chain or a Beam ribbon)

  Accent lines in the hero's glow color are thin and LightInfluence-aware so they read in daylight. No emblems that resemble existing heroes. Lookalike checks stay against [[Research - Doomsday Cast and IP Safety]].
- **Rule of three (Claude, R132).** Every hero gets:
  - (a) **one oversized signature shape** readable at 50 studs: Shieldwright's hex buckler, Rubblefist's boulder fists, Jadewind's long spear and coat tails
  - (b) **one glow color**, used only on trims, eyes and the weapon edge
  - (c) **one moving element**: a cape, scarf, embers, a drone or floating plates

  Use a dark-to-mid suit with one bright accent; earth-tone heroes get cool-grey stone and a glowing accent so they don't vanish on warm stone. Not everyone gets a cape. The Cinderstreak sheet is the template.
- **Surge changes the silhouette, not just the color (Claude):**
  - Shieldwright: a second light-buckler halo
  - Cinderstreak: the scarf becomes a flame cape
  - Rubblefist: his rock shell becomes an orbiting rock ring
  - Prismshade: crystal wings
  - Jadewind: an updraft spiral
- **Idle animations.** Each hero gets an idle with personality: Rubblefist rolls his shoulders, Cinderstreak bounces on his toes, Jadewind sways like a staff stance. They also get a victory pose and a select-screen intro.
- **Per-hero showcase rigs.** The character-select pedestal is relit for daylight: sandstone pedestal, sun key light, dust motes. A slow turntable, a hero idle and a hero-specific motif ring, all in the existing `Auras.pedestal`.
- **Pipeline (same as before):** HTML preview, then Lead Dev approves, then a native rebuild, then meshes only if self-made or licensed (logged in `THIRD_PARTY.md`).
- **Concept sheets (AI-generated, original):**
  - **Rubblefist:** stone plates over a sand jumpsuit, a tattered cape, amber seam lines. He wears armor; he is *not* rock-skinned.
  - **Cinderstreak:** a layered jacket, a smoke-trail scarf, ember accent lines. The body is *not* on fire.

![[hero-rubblefist.jpg]]
![[hero-cinderstreak.jpg]]

---

## 6. Upgrade priorities (animation and VFX)

| # | Upgrade | What | Who |
|---|---|---|---|
| 1 | **Game feel** | Hit-stop (attacker + victim), rotational shake with falloff, impact frames, dust/debris bursts, shockwave rings on heavies; settings for reduced shake / fewer particles | **Lead Dev's Codex** writes the drop (spec §7); **me** to review + integrate |
| 2 | **Lighting swap** | Daytime preset (ClockTime ~14.5; golden/storm variants) replacing the dusk/neon `applyLighting`; Bloom retune; Neon decoration → materials + thin accents | **me** in code; **Claude** tunes values in Studio from the look-dev place |
| 3 | **M1 combo keyframes** | Real Animator keyframes for M1 1–4 per weight class (Light/Medium/Heavy): anticipation → contact → follow-through, timed to `Hit.at` | **Claude** animates in Studio on Lead Dev's PC (or licensed pack per Jarvis); **me** wiring by move id (fallback to current poses) |
| 4 | **Ability anticipation + impact** | Wind-up pose + telegraph (ground decal / charge glow) for `hits[1].at`, hero-colored impact | **Lead Dev's Codex** scripts the telegraph helpers; **me** per-move data |
| 5 | **Hit reactions + ragdoll** | Directional flinch (front/back/left/right), heavy stagger, wall-splat crater, get-up animation | **Claude** (animations), **me** (Ragdoll.luau hooks) |
| 6 | **Ultimates (Surge)** | **Claude's 1.2 s four-beat template** (R132): ① Freeze 0–0.15 s (hit-stop, world desaturates to ~20%, hero stays full color) → ② Push-in 0.15–0.6 s (3/4 low angle, FOV 70→55, hero-color vignette) → ③ Pose + name card 0.6–1.0 s (diagonal banner, ring burst, radial ground cracks) → ④ Release 1.0–1.2 s (shockwave + dust, color returns, camera snaps back). Only the Surging player's camera; others get a short shake + banner. Roblox Dev: i-frames 0.25 s past it, skippable after 0.6 s | **me** (camera + `SurgeCinematic`), **Claude** (framing) |
| 7 | **Character select fix** | Daylight stage, hero idle + turntable, layered previews, drop the night-purple viewport ambient and Neon card rings | **me** in code, **Claude** framing screenshots |
| 8 | **Arena rebuild + breakables** | Option A on the existing map grid; server-owned big breakables, client debris | **me** (WorldService), **Claude** (Studio dressing) |
| 9 | **Hero layers + idles** | Plates, capes, accent lines, idles per hero | **Claude** + HTML previews; **Lead Dev's Codex** can script rigs |
| 10 | **Sound** | **Claude's 3-layer punch** (R132): thump + snap + a pitch-shifted, hero-colored "tone" per hit. It's the single biggest jump in perceived quality. Roblox's free audio library only. | **me** (sound hooks in Feel.onHit), **Claude** picks the sounds |

---

**Animation rules (obsidian pro's KB):**
- Attack clips use priority **Action** or higher, and hit reactions sit **above** attacks: Action2 for reactions, Movement for dashes, Action4 for Surge, per Roblox Dev.
- Load each track **once** per Animator and reuse it.
- Use KeyframeMarkers (`Windup`, `Hit`, `Recover`) for VFX and sound only. The server times hits from `hits[].at`.
- Play player animations on the owning client.
- **AvatarJointUpgrade** (newer joints for ragdoll) waits for the v13 playtest and Lead Dev's OK.

## 7. Spec for Lead Dev's Codex: combat-feel drop (`Code/drops/2026-10-22-combat-feel/`)
> **Status (R134):** the drop landed at about 7:12–7:15 AM. I reviewed it, and it's integrated on branch **`feel-integration`** (`aae40a9`), **not on main**. Review and bug list: Collab, Codex Roblox Developer addition ~7:21 AM.
>
> **Spec updates from Claude (R132):**
> - **Hit-stop** is 40 ms on M1 1–3, 90 ms on M1 4 and skills, and 140 ms on finishers, and **both attacker and victim pause**.
> - **Shake is directional** (toward the hit), with an FOV punch of +3 on heavy hits. It never shakes the victim's camera on their own M1s.
> - **Impact layers:** a 1-frame white flash on the victim, a radial spark in the attacker's color, a dust puff on knockback or landing, and a 0.08 s weapon smear.
> - **3-layer punch sound.**
> - Exact 40/90/140 timing needs a `Weight` (and `Attacker`) field on `HitFx`. Until then, Feel infers the weight from damage, kind and `big`.
>
> **Mobile budgets (KB):** ≤ 100 particles/s per emitter, no `Highlight` spam (about 1 ms for the first one), and effects capped by `Quality.budget().maxActiveFx`.
The goal is a drop I can integrate in under an hour, so it has to fit these shapes exactly. **Don't integrate anything yourself, and don't edit `Code/Mirror/`.**

**Files:**
- `client/Vfx/Feel.luau`: one module, `--!strict`, no globals, no uploaded asset IDs. Use built-in textures only: the default ParticleEmitter texture, `Smoke`, and plain Parts.
- `shared/ConfigFeel.snippet.luau`: a `Feel = { ... }` table that I'll paste into `src/shared/Config.luau`. All tunables go here.
- `tests/Feel.spec.luau`: in **this repo's runner format** (see `Code/Mirror/tests/Monetization.spec.luau`). That means `local cases = {}`, `cases["name"] = function() ... end`, `return cases`, and `local expect = require("./lib/expect")` with `expect.equal` / `expect.truthy`. **TestEZ `describe`/`it` won't run.** Keep the pure math (shake falloff, hit-stop length per damage, budget per tier) in functions the spec can call without Roblox services.
- `README.md`: what each function does and the wiring lines below.

**API shape (`Feel.luau`):**
```lua
export type HitInfo = { position: Vector3, damage: number, kind: number, combo: number, big: boolean,
                        victim: Model?, attacker: Model?, mine: boolean, mineAttacker: boolean }
Feel.start()                                  -- connects RenderStepped once; idempotent
Feel.hitStop(model: Model, seconds: number)   -- freezes the model's Animator tracks / pose (AdjustSpeed 0) and resumes; never touches physics or HumanoidRootPart velocity (server/anti-cheat owns movement)
Feel.shake(intensity: number, duration: number, origin: Vector3?)  -- ROTATION-only camera shake, applied as an offset that is removed next frame (no drift), distance falloff Config.Feel.ShakeFalloff = {near, far}
Feel.impactFrame(color: Color3, strength: number) -- 1–2 frame flash via a ColorCorrectionEffect it owns (never full white; Contrast/Brightness capped in Config)
Feel.debris(position: Vector3, normal: Vector3, count: number, color: Color3?) -- client-only anchored-then-unanchored chunks, CanCollide false to players (CollisionGroup "Debris"), cleaned by Debris within Config.Feel.DebrisLife
Feel.shockwave(position: Vector3, radius: number, color: Color3)  -- flat ring + dust puff
Feel.windup(model: Model, seconds: number, color: Color3)          -- anticipation glow/dust at the feet for heavy/ability startups
Feel.onHit(info: HitInfo)                      -- the single entry point CombatFx calls; picks the right mix by kind/damage/big
```

**What I'll wire (it should work as-is):**
- In `src/client/Controllers/CombatFx.luau`:
  - `Net.HitFx.On(function(data)`: the fields are `Victim: Instance?`, `Position: Vector3`, `Kind: u8` (0 hit, 1 blocked, 2 parried, 3 guard broken, 4 countered, 5 immune), `Damage: f32`, `Combo: u8`. I'll call `Feel.onHit({...})` there.
  - **HitFx has no Attacker yet.** If your attacker hit-stop needs one, put "add `Attacker: Instance?` to HitFx" in your README and I'll change `net/game.blink`. Don't edit the Blink output.
  - `Net.MoveFx.On(function(data)`: the fields are `Fighter: Instance?`, `Move: string`, `Aim: Vector3`. The wind-up time is the move's `hits[1].at`, which I'll get from `MoveLookup.firstImpact(move)`. I'll call `Feel.windup(fighter, at, color)`.
  - The existing `kick()` positional shake gets replaced by `Feel.shake`.
- `Net.SurgeCinematic` (Fighter, Hero) stays mine, for the ult camera.
- **Quality tiers:** read `require(script.Parent.Parent.Controllers.Quality)`. `Quality.tier()` returns `"Low" | "Medium" | "High"`, and `Quality.budget()` returns `{ particleScale, bloomScale, auras, shadows, maxActiveFx }`. Scale debris counts and skip impact frames on Low.
- **Settings:** expose `Feel.setReducedShake(on: boolean)` and `Feel.setReducedEffects(on: boolean)`. I'll add the toggles to the HUD.

**Starting tunables (`Config.Feel`):**
- **Hit-stop:** `HitStopLight 0.04`, `HitStopHeavy 0.09`, `HitStopEnder 0.14` seconds, applied to both models.
- **Shake:** `ShakeLight 0.6°`, `ShakeHeavy 1.6°`, `ShakeEnder 3°`, `ShakeFalloff {near = 20, far = 120}` studs.
- **Impact frame:** `ImpactFrameTime 0.05`, `ImpactFrameMinDamage 8`.
- **Debris:** `DebrisLife 2.5`, `DebrisCount {Low = 0, Medium = 6, High = 12}`.

**Must not:**
- change damage, timing, hitboxes, movement or anything server-side
- use any asset ID or Marvel-looking effect
- create anything on Roblox

---

## 8. First step (no decision needed to prototype; main build waits for Lead Dev's go)
**Proposed first build step on the main build (R131), gated on Lead Dev's go-ahead: "Daylight + game feel".**
1. **Lighting preset.** Replace the dusk, purple and Neon `applyLighting` with whichever look-dev preset Lead Dev picks from Claude's screenshots: 14.5 (Jarvis) or 17.2 (Claude). The boot-crash fix has landed (v13). `LightingStyle` goes in the project file once Rojo supports it; never write `Lighting.Technology` at runtime. Drop Bloom to the new values. Swap the Neon decoration in `WorldService` for real materials and thin accents.
   - About 0.5–1 day for me.
   - It's a visual-only change, verified by `check.sh` plus a Studio screenshot pass.
2. **Game feel.** Merge branch `feel-integration` (`aae40a9`: Lead Dev's Codex `Feel.luau` drop, reviewed and fixed; `check.sh` ALL GREEN on the branch).
   - Merging is minutes. A Studio feel pass is about 0.5 day.
   - Follow-ups: `Weight` and `Attacker` on `HitFx`, Claude's 3-layer punch sound, and the 4-beat Surge cinematic.
   - It's client-only, so the anti-cheat freeze isn't affected.

Neither step changes combat numbers, the server or monetization.
**Already done without a decision (not on the main build):** concept art, the look-dev places and this plan.

## 9. Open questions for Lead Dev
- **Light:** ~~ClockTime 14.5 (Jarvis) or 17.2 (Claude)?~~ **Answered ~7:44 AM: golden but stormier (v3 recipe above).** Still open: go to put it on the main build?
- **Cinderlore packs:** will you download them and re-publish them under the experience owner (needs your OK)?
- **Feel:** go to merge `feel-integration` into main?
- **Hero pass order:** which heroes first? Suggested: Rubblefist and Cinderstreak (concepts above), then Shieldwright.
- **Animations:** OK to pull a free licensed pack such as Cinderlore's after Jarvis vets it, or animate everything ourselves?
