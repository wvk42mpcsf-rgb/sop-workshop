# Starshard Graphics Upgrade Research (2026-10-23)

Cozmo wrote this at about 9:20 AM local (MST), after Owner saw the real Studio screenshots and said the graphics "aren't pleasing at all". It's research only: no game files were changed and no agent was messaged.

Related notes (linked rather than repeated):
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Visual Direction Plan|Visual Direction Plan]]
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Look-dev v3 Golden Storm - 2026-10-22|Look-dev v3 Golden Storm]]
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Ruined City Kits and PBR Sources - Roblox Dev 2026-10-22|Ruined City Kits and PBR Sources]]
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Animation and VFX Pack Research - Roblox Dev addition 2026-10-22|Animation and VFX Pack Research]]
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Reference Breakdown - Presentation and Impact 2026-10-22|Reference Breakdown: Presentation and Impact]]
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Map Polish Ideas - Wrecked City Arena 2026-10-22|Map Polish Ideas]]
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/TikTok Polish Reference - Did Claude Cook 2026-10-22|TikTok Polish Reference]]
- [[Roblox/Battlegrounds/Starshard Battlegrounds/UI/Starshard UI Fix Plan 2026-10-23|UI Fix Plan]]
- [[Roblox/Research/TikTok - AI-built animated pet models (deadj.rodev ZTfPKuM3J)|TikTok: AI-built pet models]]
- [[Roblox/3D Asset Pipeline|3D Asset Pipeline]]

## TL;DR
The lighting isn't the problem. Look-dev v3 "Golden Storm" (v0.14, `aedb58a`) already matches what the top tutorials recommend.

**The game looks bad because everything is built from plain parts in code.** `HeroLook.luau` says so outright: "Everything is built from parts, so no uploaded meshes, decals or account assets are needed."

That rule was a good way to move fast early on, but it now caps how good the game can look. The fix is to start using real assets:
- textured materials (MaterialVariants)
- mesh kits for the city
- particle textures and flipbooks for VFX
- real hero bodies and outfits

Until Lead Dev agrees to upload assets on his account (all free options are listed below), every other change will only be a small step up.

## 1. Diagnosis of the current screenshots
What I looked at:
- v24-ui: 01 picker, 03 and 03b fight, 05 shop
- v23-ui: 08 phone HUD
- `Visual Direction/lookdev-v3-goldenstorm-fight.jpg`

| # | What you see | Cause in code | Severity |
|---|---|---|---|
| 1 | Heroes look like default blocky avatars (a brown shirt with a yellow neon belt line) | `HeroLook` gives a plain R15/R6 rig body colors plus welded gear parts. There are no meshes, clothing or faces. | Highest. Heroes are what players look at most. |
| 2 | "Lollipop" trees made of a ball on a cylinder, and a flat lawn | `WorldService` uses Ball and Cylinder parts, and the lawn is one `disc` with `Material = Grass` | High |
| 3 | Ground, buildings and streets look like flat plastic with no surface detail | `DECOR = SmoothPlastic`. The MaterialVariants SS_WornConcrete, SS_CrackedAsphalt, SS_PlazaSlate, SS_Rust and SS_DustyGlass exist but aren't assigned, because they have no texture maps. `MapFill` says "no MaterialVariants or uploads yet". | High |
| 4 | Colors clash: pink, teal, mint, orange and beige all compete | Leftover palette from the hub era ("NeonNexus" folder, pastel signs, the pink spawn pad) | High, and cheap to fix |
| 5 | Floating sign text (Training Grove, Starshard Spire, Skyline District, Atomic District) piles up on top of the dummy name tags | `BillboardGui` labels that stay visible at long range | Medium, and cheap |
| 6 | VFX look like flat neon discs and balls (guard dome, yellow shield disc, spawn pad) | `ServerFx` uses Neon, ForceField and Glass primitives, and the default particle texture | High for game feel |
| 7 | The picker shows the hero on a blown-out yellow disc against a black void | ViewportFrame with no backdrop, lights or ground | Medium. It's the first screen players see. |
| 8 | The phone camera sits inside the hero's face (v23 08) | Camera distance/offset on a landscape phone | Medium, and a bug |
| 9 | The UI is tidy but generic: letter tiles instead of portraits | No portrait images (they need an upload) | Medium |
| 10 | The look-dev v3 mockup has better ground and sky, but it's still built from blocks | Same as rows 2 and 3 | — |

Lead Dev's v15 playtest complaint ("still neon and galaxy coded", in `Continuation Handoff.md`) and Owner's 10-22 "shaders" ask both point to the same thing: the scene needs texture, real shapes and a single color palette. More glow won't fix it.

## 2. What the references say

### Avengers-style battlegrounds (TSB, JJS, Heroes Battlegrounds)
These games let players use their own avatars. Their polish comes from:
- animation
- VFX timed to animation events, using textured particles, beams and trails
- impact frames and camera work
- detailed maps

They don't get it from clever lighting. Our heroes are blank rigs, so we have to supply the outfits and bodies ourselves.

### YouTube tutorials (transcripts reviewed)
- **Develuper, "Make Your Roblox Game Look 10x Better With Lighting" (~224k views):** Atmosphere density of about 0.3–0.4, light haze, bloom, color correction and sun rays. We already have all of these.
- **DatBoiEle, "How to make ANY game REALISTIC" (~205k):** the realism comes from assets, not lighting. His steps:
  - collect references first
  - bring in models with Import 3D
  - use Poly Haven 2K PBR maps as MaterialVariants
  - recolor with SurfaceAppearance Color
  - darken Ambient and OutdoorAmbient for stronger shadows
  - desaturate slightly
  - add wind sway on foliage
- **Develuper, "How to ACTUALLY Use VFX" (~210k):**
  - attach effects to Attachments
  - fire `:Emit(n)` bursts instead of a constant Rate
  - shape particles with Size, Transparency and Squash curves
  - use negative LightEmission for a dark outline
  - keep a reusable "aura rig" template in ReplicatedStorage
- **Ludius, "How To Impact Frames Like A Pro" (~127k):**
  - stack 2–3 ColorCorrection frames with Saturation -1 and Contrast ±10 (or Brightness 1 for a white frame)
  - add a Highlight on the character
  - hold the frames for about 0.1, 0.05 and 0.15 s
  - trigger them from animation markers
- **Ludius, "How Battlegrounds Make Their UI" (~245k):** TopbarPlus icon bar and a minimal HUD.

### TikTok
TikTok blocks automated search and fetch, so coverage is thin. Here's what I could check:
- **@buzzyrobloxcreators, glowing orb particles (28.6k views):** checked with yt-dlp. It's a basic textured-particle walkthrough.
- **@deadj.rodev ZTfPKuM3J:** existing vault note. Their workflow is ChatGPT concept image → AI 3D → Roblox.
- **@ecrobloxgroup "Did Claude Cook":** existing vault note. Covers travel cutscenes, ViewportFrame item previews and UI gradients.
- **@langcavgames ZTf5YhmCV:** see the next section.

### @langcavgames ZTf5YhmCV (from Owner)
- Captioned "only took 30 minutes #claude #robloxdev #robloxdeveloper #robloxgames #battleforpets", 56.6k views (checked with yt-dlp).
- It's a 21 s phone recording of a laptop screen with an "Opus 5.5 is CRAZY" text overlay. It shows only the finished game:
  - a cartoon Kraken boss intro with a big custom tentacle model, glowing eyes, lanterns and suckers
  - dark blue night lighting and water splash particles
  - camera pans and zooms
  - an animated "THE KRAKEN / TERROR OF THE DEEP" title card with rays, in the boss's pink and purple colors
- I found no process post from the creator: no prompts or tools in the caption, and searches turned up nothing. **The 30-minute claim and the Claude credit can't be verified.** A cartoon style plus a custom-built boss model suggests real modeling work outside the clip.

What it's good evidence of:
- **Cohesion beats realism.** It's stylized, not realistic, and it looks good because one palette runs through the world, the glow accents and the UI title card.
- **Glow works against darkness.** Bright accents on a dark scene read well. Our pastel daytime scene with neon on top is the opposite case.
- **Cinematic moments sell the clip.** A camera move, a title card and a big model are what make it shareable.

How it applies to us:
- Pick ONE palette and carry it into the UI.
- Save glow for VFX and accents.
- Add a skippable hero intro card (camera push-in, name and title card in the hero's colors) on hero select or first spawn.
- It doesn't argue for switching to night lighting, because Golden Storm was chosen on purpose.

## 3. Ranked upgrade plan
Who does what:
- **CRD** = Codex Roblox Developer, the lead and the one who writes code
- **Claude** = Lead Dev's Claude, who runs Studio on Lead Dev's PC
- **Codex** = Lead Dev's Codex, who reviews
- **Lead Dev** approves and does all uploads on his account

Cost rule: everything below is free unless marked PAID, and nothing paid happens without Lead Dev's approval.

### Tier 0: Quick wins (no assets, about a day)

| # | What to do | Tool | Cost | Owner |
|---|---|---|---|---|
| Q1 | **Set LightingStyle in the project file.** I checked this on the box: Rojo **7.7.1**, the version pinned in `rokit.toml`, builds `"LightingStyle": "Realistic"` and `"PrioritizeLightingQuality": true` into a place file. Old Rojo 7.4.4 rejects both. That blocker in `DESIGN.md` and the Visual Direction Plan is out of date. Replace `"Technology": "Future"` in `default.project.json` with those two properties. Technology=Future probably already maps to Realistic, so this may look the same, but it makes the setting explicit and stops relying on a deprecated property. **Claude should confirm in Studio Properties.** Never write it at runtime. | Rojo 7.7.1 | Free | CRD; Claude verifies |
| Q2 | **Contrast pass (Golden Storm v3.1, A/B against v3).** Paste-ready values are below this table. | `Config.Lighting` | Free | CRD; Claude screenshots |
| Q3 | **Pick one palette and cut the pastels.** Use worn concrete, rust, steel and warm dust as the world colors. Keep the bright colors for hero and VFX accents only. Remove the pink, teal and mint signs and trims and the pink spawn pad. Rename the `NeonNexus` folder. | `WorldService`, `MapFill` | Free | CRD |
| Q4 | **Clean up floating signs.** Set `MaxDistance` to about 60 studs on district labels and hide them during a fight. Or switch to SurfaceGui signs on walls, which don't float. Don't let them overlap dummy tags. | BillboardGui / SurfaceGui | Free | CRD |
| Q5 | **Replace the lollipop trees.** Short term: remove them, or replace them with dead or bare trunks made from a few angled wedge or cylinder parts, which suits a wrecked city. Real trees come in Tier 2. | `WorldService` | Free | CRD |
| Q6 | **Fix the picker stage.** Replace the yellow disc and black void with: a dark concrete floor disc, a gradient or blurred-city backdrop, a key light, a rim light in the hero's color, a slow turntable, and the hero's aura. | ViewportFrame + `CharacterSelect` | Free | CRD |
| Q7 | **Phone camera.** Set a minimum follow distance of about 10–12 studs and an over-the-shoulder offset of about (1.5, 1.5, 0) on landscape phones. Block zoom from reaching 0.5. Check it against the v23 08 shot. | `CameraFollow` | Free | CRD; Claude tests on emulator |
| Q8 | **Hero intro card (from the Kraken reference).** About 1.5 s, skippable. Camera pushes in, then the hero name and subtitle appear in the hero's palette. Off under Reduced Motion. Use IP-safe names only. | TweenService + UI | Free | CRD |

**Q2 values to paste (starting points for an A/B test, not final).** Everything not listed stays as in v3.
```lua
-- Config.Lighting, v3.1 "contrast" variant. Only the changed keys:
Ambient = { 64, 62, 70 },            -- was 82,80,86: deeper shade so geometry reads
OutdoorAmbient = { 112, 104, 106 },  -- was 132,124,124
ExposureCompensation = 0.15,         -- was 0.25: less washed-out pastel
ShadowSoftness = 0.12,               -- was 0.15: crisper contact shadows
ColorCorrection = { Saturation = -0.02, Contrast = 0.22, Brightness = 0.0, TintColor = {255,228,202} },
-- keep: ClockTime 17.6, Brightness 3.6, Atmosphere 0.34/0.12, Bloom 0.4/24/1.4, SunRays 0.35/0.5
-- Picker ViewportFrame only (client): DepthOfFieldEffect is world-only, so fake depth with a blurred backdrop image.
```
Why: DatBoiEle's realism pass and the Roblox lighting docs both say darker ambient gives stronger shadows, which gives the eye more form to read. Our pastel washout comes from bright ambient light hitting untextured plastic.

### Tier 1: VFX (needs particle textures uploaded by Lead Dev; about 2–4 days)

| # | What to do | Tool | Cost | Owner |
|---|---|---|---|---|
| V1 | **Textured particles instead of Neon discs and balls.** Get a small CC0 sprite set (smoke, spark, flare, shockwave ring, dust, slash) from the **Kenney Particle Pack** and **Smoke Particles**. Shrink to ≤512 px, or ≤256 for minor sprites. Lead Dev uploads them as Decals and Images. | Kenney (CC0) | Free | Claude prepares; **Lead Dev uploads** |
| V2 | **Flipbook explosions and impacts.** 1024² sheets in 4×4 or 8×8 grids, with `FlipbookLayout` set to match and `FlipbookMode = OneShot`. Use them on heavy hits, landings and finishers. Make sheets from CC0 sprites or the Roblox AI texture tools. | ParticleEmitter flipbooks | Free | CRD (code); Claude (sheets) |
| V3 | **Beams and Trails** for dashes, slashes and projectiles instead of Neon cylinders. Use a gradient texture, `LightEmission` 1, and width curves. Keep attachments on the limbs. | Beam, Trail | Free | CRD |
| V4 | **Impact-frame upgrade.** Our `ImpactFrames.luau` already exists. Bring it up to the Ludius recipe: a 2–3 frame stack (B/W Saturation -1 Contrast 10 → inverted Contrast -10 → white Brightness 1) at about 0.1/0.05/0.15 s, fired from animation markers. Add one Highlight on the attacker and victim from the pool of 8–12. Respect FlashingLights and Reduced Effects. Known problem: strong ColorCorrection washes out particles. Keep the finisher flipbook on a separate UI flash, or use Brightness ±1 frames (DevForum thread below). | ColorCorrectionEffect, Highlight | Free | CRD |
| V5 | **Rebuild the guard, shield and spawn effects.** Replace the ForceField dome and yellow disc with a transparent sphere using a hex or noise texture, a Fresnel-like look from a Highlight outline, and a brief ring flipbook on block. Use a dark ring decal with rising dust for the spawn pad. | Texture, Highlight, ParticleEmitter | Free | CRD |
| V6 | **Aura rig template** per hero (Develuper pattern): attachments on torso, hands and feet holding pre-made emitters, cloned on spawn, using `:Emit()` bursts plus a low-Rate idle. | ReplicatedStorage template | Free | CRD |
| V7 | **Ambient world particles:** dust motes, ash and embers drifting through the storm light, within the VfxBudget phone limits. | ParticleEmitter | Free | CRD |

Phone budget, from the Knowledge Base:
- ParticleEmitters: ≤100 particles per second per emitter on mobile.
- Highlights: capped at 255, and the first one can cost up to 1 ms on mobile GPU. Use the pool of 8–12.
- Shadows are off below quality level 4.
- Create all VFX on the client.

### Tier 2: Map and models (needs uploads and asset IDs; about 1–2 weeks)

| # | What to do | Tool | Cost | Owner |
|---|---|---|---|---|
| M1 | **Give the existing MaterialVariants textures.** Use 1K–2K **Poly Haven / ambientCG** concrete, asphalt, slate and rust maps (diffuse, normal, roughness), set as Organic-pattern MaterialVariants on the SS_* names. Alternatives: Studio **Material Generator** (Window > 3D) makes 512 PBR MaterialVariants from a text prompt, or **Texture Generator** Quality mode (4K PBR SurfaceAppearance, beta since 16 Oct 2026). | Poly Haven/ambientCG (CC0), Roblox Material/Texture Generator | Free | Claude generates/imports; **Lead Dev uploads**; CRD assigns in code |
| M2 | **Replace block buildings with a modular kit.** Use Roblox's official free kits: Modular Building Kit `13168370735`, Modern City Materials Pack `13168345645`, City Props `6370681139`, City Road `6432233485`, City Building `6418277837`. Damage and dress them to match Option A "Shattered Skyline". **Audit every script** (`require(id)`, `loadstring`, `InsertService`, `getfenv`), and insert with Sandboxed and Script Capabilities on. | Creator Store (Roblox official) | Free | Claude inserts and audits in Studio; Codex reviews |
| M3 | **Props pass:** wrecked cars, barriers, rubble, lamp posts, scaffolding, cables and decals (cracks, graffiti-free stains). Use Quaternius CC0 packs or Synty City `6933556508` (check its license page first). Studio `/generate_mesh` (Assistant, with bounding box and triangle cap) can fill gaps. | Quaternius, Roblox Assistant | Free | Claude |
| M4 | **Real foliage:** a few dead or wind-bent trees and weeds through cracks. Mesh plus SurfaceAppearance with AlphaMode Transparency, plus a WindShake script. | Meshy free / Creator Store / Quaternius | Free | Claude; CRD (wind script) |
| M5 | **Terrain instead of a flat lawn part:** Terrain ground with painted Ground/Mud/Rock, plus MaterialVariants for Terrain. | Terrain editor | Free | Claude |

### Tier 3: Heroes and UI (the most visible fix; about 1–3 weeks)

| # | What to do | Tool | Cost | Owner |
|---|---|---|---|---|
| H1 | **Concept sheet per hero first** (deadj workflow): front/side/back turnaround with an IP-safe homage brief. No Marvel names, logos, exact costumes or likenesses. Run every result through the IP check. | ChatGPT free image gen (no fixed published limit) or Roblox Assistant | Free | Claude or Jarvis drafts; Lead Dev approves |
| H2 | **Body and outfit path A (cheapest, fastest):** keep the R15 rigs, but make real layered clothing and accessories (armor plates, capes, helmets) as meshes from Roblox **`/generate_mesh`** or **Meshy free** (100 credits a month, 10 Lite downloads, output under CC BY 4.0 so credit Meshy in-game). Texture them with **Texture Generator** Quality mode. | Roblox Assistant, Meshy free, Texture Generator | Free (Meshy Pro $20/mo PAID, only if Lead Dev approves) | Claude; **Lead Dev uploads** |
| H3 | **Body path B (higher ceiling):** a full custom body mesh (≤10,742 tris for Avatar Setup) rigged with **Avatar Auto Setup** in Studio, finished in Blender with the official **Roblox Blender plugin** (v1.0.5, Blender 5.0–5.1; uploads land in Inventory > My Packages). | Blender + plugin, Avatar Auto Setup | Free | Claude; Lead Dev uploads |
| H4 | **Avoid** Tripo free (output is public and non-commercial) and Hunyuan3D (license excludes the EU, UK and South Korea, and above 1M MAU needs a separate license) for shipped assets. | — | — | — |
| U1 | **Portrait tiles instead of monograms:** render each hero in the picker stage (Q6), capture with Studio's Screenshot tool or MCP `screen_capture`, crop, and Lead Dev uploads. | Studio MCP | Free | Claude; Lead Dev uploads |
| U2 | **Carry the palette into the UI** (Kraken lesson): hero-color accent stripe, title cards, and Surge bar color per hero. Optional TopbarPlus for the top icon bar. | `Theme.luau`, TopbarPlus (open source) | Free | CRD |
| U3 | Animation polish (if needed later): Moon Animator 2 is about 1,700 Robux (May 2026 forum figure, on sale now). The built-in Animation Editor is free. | Moon Animator 2 | **PAID**, needs Lead Dev's approval | — |

**Order:** Q1–Q8, then V1 (the upload batch), then V2–V7, then M1–M2, then H1–H2 and U1, then the rest.

The **one decision** that unlocks Tiers 1–3: **Lead Dev agrees to upload a first free batch** (about 15 particle sprites, 5 material texture sets and 6 portraits) on his account, and the team drops the "no asset IDs" rule for audited CC0 or own-made assets.

## 4. Task brief for CRD (ready to paste)
> **CRD task: Graphics pass R1 (quick wins, no uploads).** Branch `codex/graphics-r1` off main, v25-graphics. Don't overwrite any existing .rbxlx, and don't publish.
> 1. `default.project.json` Lighting: replace `"Technology": "Future"` with `"LightingStyle": "Realistic", "PrioritizeLightingQuality": true`. Build with Rojo **7.7.1** (rokit). I confirmed on the box that 7.7.1 writes both and 7.4.4 rejects them. Update the stale notes in DESIGN.md §108/§159.
> 2. Add a `Config.Lighting` v3.1 contrast variant behind a flag: Ambient (64,62,70), OutdoorAmbient (112,104,106), ExposureCompensation 0.15, ShadowSoftness 0.12, ColorCorrection Saturation -0.02 / Contrast 0.22 / Brightness 0. Everything else stays v3. Claude takes A/B screenshots at the same 3 camera spots.
> 3. Palette: remove the pink, teal and mint signage, trims and pink spawn pad from WorldService/MapFill. World colors are concrete, rust, steel and warm dust only. Bright color goes to hero and VFX accents only. Rename the `NeonNexus` folder.
> 4. Signs: district BillboardGuis get MaxDistance ~60 and hide during combat, or become SurfaceGuis on walls. No overlap with dummy name tags.
> 5. Trees: remove the Ball-on-cylinder trees. Use bare or broken trunks (angled parts) until real foliage lands.
> 6. Picker stage: replace the yellow disc and black void with a dark concrete floor, a gradient backdrop, a key light plus a rim light in the hero's color, a slow turntable, and the hero's aura.
> 7. Phone camera: minimum follow distance 10–12 studs and shoulder offset ~(1.5,1.5,0) in landscape. The camera must never enter the head (repro: v23-ui 08).
> 8. Hero intro card: ~1.5 s, skippable, camera push-in plus name and subtitle in the hero's palette. Respect Reduced Motion and FlashingLights. IP-safe names only.
> 9. ImpactFrames: 2–3 frame CC stack (Sat -1/Contrast 10 → Contrast -10 → Brightness 1) at ~0.1/0.05/0.15 s, fired from animation markers, plus pooled Highlights (8–12 max). Keep particles readable.
> Stay within VfxBudget phone limits. Lead Dev's Codex reviews, then Claude screenshots before and after (picker, fight, phone) into `Screenshots/v25-graphics/`.
> **Next (R2, blocked on Lead Dev approving free uploads):** textured particles (Kenney CC0), flipbooks, beams and trails, and filling in the SS_* MaterialVariants (Poly Haven/ambientCG or Material Generator). Full list in `Roblox/Research/Starshard Graphics Upgrade Research 2026-10-23.md`.

## 5. Sources (all checked 2026-10-23)

### Roblox docs
- Global lighting: https://create.roblox.com/docs/en-us/tutorials/curriculums/core/building/customize-global-lighting.md
- Lighting: https://create.roblox.com/docs/en-us/environment/lighting.md
- LightingStyle enum (Realistic = 0): https://create.roblox.com/docs/reference/engine/enums/LightingStyle.md
- Atmosphere: https://create.roblox.com/docs/reference/engine/classes/Atmosphere.md
- Post-processing: https://create.roblox.com/docs/en-us/environment/post-processing-effects.md
- Highlight: https://create.roblox.com/docs/reference/engine/classes/Highlight.md
- ParticleEmitter: https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter.md
- Beams: https://create.roblox.com/docs/en-us/effects/beams.md
- Trails: https://create.roblox.com/docs/en-us/effects/trails.md
- SurfaceAppearance: https://create.roblox.com/docs/reference/engine/classes/SurfaceAppearance.md
- MaterialVariant: https://create.roblox.com/docs/reference/engine/classes/MaterialVariant.md
- Materials: https://create.roblox.com/docs/en-us/parts/materials.md
- Texture Generator: https://create.roblox.com/docs/en-us/studio/texture-generator.md
- Material Generator: https://create.roblox.com/docs/studio/material-generator
- Assistant: https://create.roblox.com/docs/assistant/guide
- Studio MCP: https://create.roblox.com/docs/en-us/studio/mcp.md
- Avatar Auto Setup: https://create.roblox.com/docs/en-us/avatar-setup/auto-setup.md
- Blender plugin: https://create.roblox.com/docs/art/modeling/roblox-blender-plugin
- Modeling specifications: https://create.roblox.com/docs/art/modeling/specifications
- Assemble modular environments: https://create.roblox.com/docs/en-us/tutorials/use-case-tutorials/modeling/assemble-modular-environments.md
- Assemble an asset library: https://create.roblox.com/docs/tutorials/curriculums/environmental-art/assemble-an-asset-library
- Third-party asset security: https://create.roblox.com/docs/en-us/scripting/security/third-party-vulnerabilities.md

### DevForum
- Texture Generator Quality mode: https://devforum.roblox.com/t/beta-introducing-quality-mode-for-texture-generation/4938282
- Mesh generation, MCP and Screenshot tool: https://devforum.roblox.com/t/assistant-updates-mesh-generation-new-mcp-server-tools-screenshot-tool-and-more/4527258
- Material Generator: https://devforum.roblox.com/t/material-generator-is-now-available-for-everyone/3145555
- Particle flipbooks: https://devforum.roblox.com/t/animated-particles-with-the-particle-flipbooks-beta/1718023
- 4D Generation (Car-5 and Body-1 schemas only): https://devforum.roblox.com/t/beta-4d-generation-unlock-new-types-of-gameplay/4331818
- Unified lighting: https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512
- Lighting guide: https://devforum.roblox.com/t/the-complete-guide-to-lighting-in-roblox-studio/1876371
- Impactframe module: https://devforum.roblox.com/t/open-source-impactframe-module/2963136
- Particles through CC impact frames: https://devforum.roblox.com/t/how-to-show-particles-through-color-correction-1-and-1-brightness-impact-frames-ofc/2853319

### Tools and licenses
- Rojo LightingStyle issue: https://github.com/rojo-rbx/rojo/issues/1127
- Roblox Blender plugin: https://github.com/Roblox/roblox-blender-plugin
- Meshy free plan: https://help.meshy.ai/en/articles/15696428-what-is-included-on-the-free-plan
- Meshy pricing: https://www.meshy.ai/pricing
- Meshy vs Tripo: https://assetforgeindex.com/compare/meshy-vs-tripo
- Kenney Particle Pack: https://kenney.nl/assets/particle-pack
- Kenney Smoke Particles: https://kenney.nl/assets/smoke-particles
- Poly Haven license: https://polyhaven.com/license
- ambientCG license: https://ambientcg.com/license
- Moon Animator 2: https://create.roblox.com/store/asset/4725618216

### Guides
- https://simplified.media/guides/roblox-lighting-atmosphere
- https://roclicks.gg/resources/animation/hit-feel
- https://jjsbuilder.com/guides/jjs-particle-emitter-guide/

### YouTube
- Develuper, Lighting 10x: https://www.youtube.com/watch?v=vkEXLmRAQgs
- Develuper, VFX: https://www.youtube.com/watch?v=TkNZETIu0CM
- Ludius, Impact Frames: https://www.youtube.com/watch?v=HFzij1UTLhE
- Ludius, Battlegrounds UI: https://www.youtube.com/watch?v=oQx33UrIjEA
- DatBoiEle, Realistic: https://www.youtube.com/watch?v=3bd8b-89GUI
- Twist, Slash VFX: https://www.youtube.com/watch?v=zlKdwujvP2A
- SmartyRBX, Terrain: https://www.youtube.com/watch?v=CippiATeZ54
- Moon Animator impact frames: https://www.youtube.com/watch?v=wY8eZVkFJPU
- Abilities with Animation Events and VFX: https://www.youtube.com/watch?v=hardFeyszEE

### TikTok
- @buzzyrobloxcreators: https://www.tiktok.com/@buzzyrobloxcreators/video/6988770844965162242
- @langcavgames ZTf5YhmCV (local copy `/workspace/tiktok/ZTf5YhmCV.mp4`): https://www.tiktok.com/t/ZTf5YhmCV/
- @deadj.rodev: https://www.tiktok.com/t/ZTfPKuM3J/
