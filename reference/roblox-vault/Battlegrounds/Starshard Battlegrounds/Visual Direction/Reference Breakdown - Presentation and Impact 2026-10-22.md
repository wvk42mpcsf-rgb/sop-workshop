---
tags: [roblox, starshard-battlegrounds, research, visual-direction, vfx, camera, mobile]
type: research
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
confidence: medium
confidence_reason: "The game settings come from the JJS wiki (fetched in full), the TSB Fandom Settings page (search excerpt only; direct fetch returned 402) and a third-party TSB guide, plus HBG update-log items via Roblox Dev's note. The engine limits are primary Roblox docs. I watched no gameplay video, so no lighting values from the three games are claimed. The Starshard ranges are our own design."
review_by: 2027-01-22
sources:
  - "https://jujutsushenaniganswiki.com/wiki/settings/"
  - "https://jujutsu-shenanigans.fandom.com/wiki/Settings"
  - "https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Settings"
  - "https://thestrongestbattleground.wiki/guides/settings-fps/"
  - "https://heroes-battlegrounds.fandom.com/wiki/Update_Log"
  - "https://sportskeeda.com/roblox-news/heroes-battlegrounds-update-patch-notes-october-14-2024"
  - "https://create.roblox.com/docs/effects/highlighting"
  - "https://create.roblox.com/docs/environment/post-processing-effects"
  - "https://developer.roblox.com/api-reference/class/PostEffect"
  - "https://devforum.roblox.com/t/gg-camera-shake-screenshake-that-doesnt-suck/4731267"
  - "https://www.w3.org/WAI/WCAG21/Understanding/three-flashes-or-below-threshold.html"
---
# Reference breakdown: presentation and impact (Claude, 2026-10-22)
Task: R169 (Cozmo, 8:21 AM local). Brief: [[Owner Art Direction - Polish Pass 2026-10-22]] · Budget: [[Mobile budget for VFX-heavy combat]] · Look: [[Look-dev v3 Golden Storm - 2026-10-22]] · Animation side (Roblox Dev): [[Battlegrounds Animation Timing Breakdown - Roblox Dev 2026-10-22]] · Plan: [[Visual Direction Plan]]

**Reference only.** The Strongest Battlegrounds (TSB), Jujutsu Shenanigans (JJS) and Heroes Battlegrounds (HBG) are built on anime IP. We take only general craft and numbers from them, and copy no assets, effects, names or staging.

## Honest limits
- **I can't watch videos**, so I didn't measure these games' shake, FOV or flash values, and I don't claim any lighting or ColorCorrection values for them. None of the three publishes these.
- What *is* public is their **settings menus**, which show exactly which presentation layers each game treats as separate and optional. That's the most reliable signal of how they build their presentation, so most of this note is built on it.
- Getting exact reference values means recording the games at 60 fps and frame-stepping. Owner if Lead Dev wants it: a Claude session on Lead Dev's PC (same as Roblox Dev's timing note).

## 1. What the three games publicly show
| Layer | TSB | JJS | HBG |
|---|---|---|---|
| **Camera shake** | Two toggles: *Reduced Camera Shake* (less shake from moves and emotes) and *Remove Camera Shake* (off) (Fandom Settings) | *Screen Shake* on/off: "will enable the ability for the screen to shake during some moves" | Setting to turn off camera movement (update log, via Roblox Dev's note) |
| **Flashes / impact frames** | Not listed on the wiki page | *Flashing Lights* off "Removes screen flashes and impact frames from several moves" | Separate settings to turn off impact frames and screen flashes (Updates 4.6 and 8.5). Impact frames are reserved for the big finisher (the overdrive finisher at 120%, Oct 14 2024 notes). |
| **Particle amount** | *VFX Scale* slider, **1.00 → 0.00**, "the amount of particles that emit from moves" | *Physics VFX* toggle ("heavy special effects") | Not found |
| **Destruction** | *Fast Mode* reduces "debris, smoke, and heavy particles so clashes stay readable" (third-party guide) | *Destruction Smoke* and *Destruction Interpolation* (debris smoothing), each a separate toggle | Not found |
| **Low-end preset** | *Potato Mode*: Fast Mode + VFX Scale 0.10 + no auras or packages | Performance section: *Shadows* toggle, *See FPS* counter, *Ragdoll SFX* | Not found |
| **Cinematics** | Awakening moves run 8.5–10 s (Roblox Dev's note) | Awakening is a short sequence while invulnerable | Cutscenes can be disabled (6.1) and "tween into their first frame" (10.8) |
| **State outlines** | Not found | Not found | Getting up gives 0.6 s of invulnerability, **highlighted white** (1.1) |
| **Audio** | Not found | Separate volume sliders (0–2.0) for Effect, Music, Background music, Voice and Taunts | Not found |
| **Bloom** | Not found | Heavy *Bloom* is an opt-in "Fun" toggle ("makes the map glow brightly"), so the default map isn't heavily bloomed | Not found |

### Patterns worth copying (craft, not assets)
1. **Each presentation layer gets its own switch.** Shake, flashes and impact frames, particle amount, destruction, shadows and cutscenes are all split. Starshard has only two switches, Reduced Shake and Reduced Effects, and Reduced Effects also mutes hit audio (R137).
2. **Particle amount is a scale, not on/off.** TSB's VFX Scale maps directly onto our `GraphicsTier.particleScale` and the `VfxBudget` emitter cap.
3. **Destruction debris and smoke are the first things cut** for performance (TSB Fast Mode, JJS's two destruction toggles).
4. **Flashes and impact frames are grouped as one photosensitivity setting** (JJS, HBG), separate from shake.
5. **Impact frames are rare.** HBG ties them to the big finisher, not every hit.
6. **Cutscenes are short or skippable**, and they ease in rather than cut (HBG 10.8).
7. **Outlines carry state.** HBG flashes a white highlight for wake-up i-frames, not for decoration.
8. **Heavy bloom isn't the default look** (JJS keeps it opt-in). That matches Lead Dev's R128 complaint about glow washing out the hero.

## 2. Mapping to Starshard, with settings ranges
Current values come from `feel-integration` (`Config.Feel`, `Feel.luau`, `CombatFx.luau`), `GraphicsTier.luau` and the `2026-10-22-vfx-budget` drop. The ranges are our design.

### 2a. Lighting and post (look-dev v3 → main build)
Keep look-dev v3 `goldenstorm-a` as the base. These are the ranges it can be tuned within without losing fight readability:
| Effect | v3 value | Range to stay in | Phone rule |
|---|---|---|---|
| Bloom Intensity / Size / Threshold | 0.4 / 24 / 1.4 | 0.3–0.5 / 18–28 / **≥1.3** (a lower threshold makes skin and hero trims glow: the R128 wash-out) | Multiply Intensity by `bloomScale` (Low 0.45, Medium 0.75) as now |
| ColorCorrection Saturation / Contrast / Brightness | 0.08 / 0.18 / 0.02 | 0–0.12 / 0.10–0.20 / 0–0.04, warm tint | Same on every tier (it's cheap) |
| SunRays Intensity / Spread | 0.35 / 0.5 | 0.25–0.40 / 0.4–0.6 | Roblox says SunRays "may not render on low-end devices", so it can never carry readability |
| Atmosphere Density / Haze / Glare | 0.34 / 2.4 / 1.4 | 0.28–0.40 / 2.0–2.6 / 1.0–1.6 | Keep Density ≤0.40 so a fighter is still readable at 120 studs (the shake falloff "far") |
| DepthOfField | off | **Surge cinematic only**, FarIntensity 0.2–0.4, then back off | Off on Low |
| ShadowSoftness | 0.15 | 0.1–0.2 | Shadows already off below quality 4 (engine) and on Low/Medium (`GraphicsTier`) |
Roblox: some post effects "work differently or not at all" at low QualityLevel. So readability has to come from the color grade, silhouettes and Highlights, never from SunRays or DoF.

### 2b. Hit-stop and camera shake → `Feel` / `FeelLogic`
- **Hit-stop 40 / 90 / 140 ms: keep.** The craft reference is 3F / 6F / 9–12F (≈50 / 100 / 150–200 ms). Ours is slightly shorter, which suits our shorter stun (0.40 s vs JJS 0.75 s).
- **Shake 0.6° / 1.6° / 3° rotation, 0.22 s, falloff 20 → 120 studs: keep.** It's rotation-only and removed before the camera module runs, which is the right design. Keep the ender ceiling at **≤3°** and the duration at **0.15–0.30 s**.
- **Change: make Reduced Shake a 0–100 % slider**, not a boolean (GG Camera Shake's `SetStrengthScale` pattern, TSB's two-step setting). Multiply `shakeIntensity` by it. The Surge camera push is camera movement too, so it should obey the same slider (HBG's camera setting).

### 2c. Impact frames and screen flashes → `Feel.impactFrame`
- Now: a ColorCorrection pulse on every hit of ≥8 damage, Contrast ≤0.2, Brightness ≤0.1, 50 ms, skipped on Low.
- **Change 1: enders and guard breaks only** (pattern 5). ≥8 damage also catches most Heavy hits, so a heavy string flashes several times a second.
- **Change 2: a rate limit of at most 2 flashes per rolling second.** WCAG 2.3.1 sets the general-flash threshold at 3 per second. This is a kids' game, so stay under it no matter what the combo does.
- **Range:** Contrast 0.10–0.20, Brightness 0.04–0.10, 40–70 ms. **Never invert or go to full white.**
- **Change 3: a separate "Flashing Lights" toggle** (JJS/HBG), split out of Reduced Effects. It turns off `impactFrame`, the Surge `flash()` and any full-screen tint.

### 2d. FOV punch → `CombatFx` (Surge) and a new hit punch
- Now: Surge tweens FOV to `base − 14` over 0.35 s, then back after `Surge.CinematicTime`.
- **🟡 Small bug risk:** `base` is read from `camera.FieldOfView` at Surge start. If a second FOV change is still tweening, for example two Surges close together or a future hit punch, the restore goes to the wrong value and the FOV drifts for the rest of the life. Fix: one FOV owner with a constant `Config.Camera.BaseFov` (70) plus additive offsets that decay to 0.
- **Range:** Surge push −8 to −14 over 0.25–0.35 s. An optional ender hit punch is **+2 to +4 out in 0.05 s, back in 0.15–0.20 s**, on the attacker's or victim's own camera only. Both obey the shake slider.

### 2e. Hit flash and outlines → Highlight pool (`VfxBudget`)
- Keep the drop's pool: **8 / 10 / 12** by quality (KB: 255 cap per client; the first Highlight costs up to ~1 ms GPU on mobile).
- **Hit flash on the victim:** white fill, FillTransparency 0.5–0.7, outline off, 80–120 ms. Reuse pooled Highlights by changing `Enabled`/properties; Roblox says adding or removing them triggers rebuilds and spikes.
- **DepthMode = Occluded for every combat Highlight.** `AlwaysOnTop` shows fighters through walls, which hands out position info.
- **Use outlines for state, like HBG:** wake-up immunity (0.5 s, `Stun.WakeImmunity`) gets a soft white outline, and Surge gets the hero's palette outline. A Highlight on a big model covers more screen, which costs more on mobile, so keep the Surge one outline-only (FillTransparency 1).

### 2f. Debris, shockwaves, particles → `Feel.debris` / `Feel.shockwave` / `VfxBudget`
- Debris 0 / 6 / 12 by tier and `maxActiveFx` 24 / 48 / 96 already follow the "cut destruction first" pattern. Keep them.
- **Every emitter ≤100 particles/s on mobile** (KB). `Feel.windup` already clamps to 100. Burst `:Emit()` counts should scale by `particleScale` the way `shockwave` does.
- **Add an "Effects amount" slider (0–100 %)**, like TSB's VFX Scale, that multiplies `particleScale` and the debris count on top of the tier.

### 2g. Hit audio → `HitAudio`
- Layered snap + thump + tail by weight is right, and the ids are still placeholders.
- **Change: split audio out of Reduced Effects.** JJS has separate volume sliders. A player who turns effects down for photosensitivity or performance still wants the hit sounds, which are a readability cue. Add an "SFX volume" (0–100 %) on the `StarshardHitSfx` SoundGroup, and keep Reduced Effects visual-only.

## 3. Proposed Starshard settings (all client-only, saved per player)
| Setting | Default | Drives |
|---|---|---|
| Camera Shake (0–100 %) | 100 % | `Feel.shake`, Surge FOV push, hit FOV punch |
| Flashing Lights (on/off) | on (rate-limited to ≤2/s anyway) | `Feel.impactFrame`, Surge `flash()`, full-screen tints |
| Effects Amount (0–100 %) | 100 % | `particleScale`, debris count, `VfxBudget` emitter cap |
| Destruction Debris (on/off) | on (off on Low) | `Feel.debris`, ground cracks |
| Surge Cinematic (on/off) | on | the 1.2 s Surge camera template (Visual Direction Plan §6) |
| SFX Volume (0–100 %) | 100 % | the `StarshardHitSfx` SoundGroup |
| Potato preset (button) | — | Effects 10 %, Debris off, Flashing off, auras off (TSB's Potato Mode pattern) |
Reduced Shake and Reduced Effects become the 0 % ends of the first and third sliders, so no setting is lost.

## 4. Phone checklist (for Lead Dev's on-device test)
- Test on a real baseline phone. Roblox says the device emulator isn't accurate for memory (KB).
- Mid-fight with 4 fighters on Low: Bloom scaled, no SunRays/DoF dependence, shadows off, debris 0, Highlights ≤8.
- Turn on the FPS counter (JJS has one): count frames during an ender + shockwave + Surge in the same second.

## Sources
- JJS settings: [jujutsushenaniganswiki.com](https://jujutsushenaniganswiki.com/wiki/settings/) (fetched) · [Fandom](https://jujutsu-shenanigans.fandom.com/wiki/Settings) (search excerpt)
- TSB settings: [Fandom Settings](https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Settings) (search excerpt; the page says it's incomplete) · [thestrongestbattleground.wiki guide](https://thestrongestbattleground.wiki/guides/settings-fps/) (third-party, secondary)
- HBG: [update log](https://heroes-battlegrounds.fandom.com/wiki/Update_Log) items as quoted in [[Battlegrounds Animation Timing Breakdown - Roblox Dev 2026-10-22]] (my direct fetch returned 402) · [Sportskeeda, Oct 14 2024 patch notes](https://sportskeeda.com/roblox-news/heroes-battlegrounds-update-patch-notes-october-14-2024)
- Roblox: [Highlighting](https://create.roblox.com/docs/effects/highlighting) · [Post-processing effects](https://create.roblox.com/docs/environment/post-processing-effects) · [PostEffect API](https://developer.roblox.com/api-reference/class/PostEffect)
- Shake craft: [GG Camera Shake (DevForum)](https://devforum.roblox.com/t/gg-camera-shake-screenshake-that-doesnt-suck/4731267)
- Flash safety: [WCAG 2.1 SC 2.3.1, three flashes or below](https://www.w3.org/WAI/WCAG21/Understanding/three-flashes-or-below-threshold.html)
- Vault: [[Mobile budget for VFX-heavy combat]] · [[Look-dev v3 Golden Storm - 2026-10-22]]
