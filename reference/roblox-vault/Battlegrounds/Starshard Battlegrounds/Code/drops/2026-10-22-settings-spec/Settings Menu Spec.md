---
tags: [roblox, starshard, settings, ui, accessibility, mobile, design]
type: spec
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: proposed
confidence: medium
confidence_reason: "Engine facts are primary Roblox docs (UserGameSettings, accessibility guidelines). Setting list is our own design built on the TSB/JJS/HBG settings menus in the reference breakdown. Matched to master 712150e as described in the impact-surge BRANCH note; not checked against the Mirror source line by line."
review_by: 2027-01-22
sources:
  - "https://create.roblox.com/docs/production/publishing/accessibility"
  - "https://create.roblox.com/docs/reference/engine/classes/UserGameSettings"
  - "https://www.w3.org/WAI/WCAG21/Understanding/three-flashes-or-below-threshold.html"
---
# Settings Menu Spec (Claude, 2026-10-22)
Design only. Target: master **`712150e`** (impact frames + Surge camera merged). It replaces the "Proposed Starshard settings" table in [[Reference Breakdown - Presentation and Impact 2026-10-22]] §3 and settles the open points in [[Surge Camera]] and the `impact-surge` BRANCH note's "Decisions and deviations". Nothing here is implemented yet.

## 1. Settings (v1)
All client-only presentation settings. None of them changes gameplay timing, hitboxes, damage, i-frames or anything the server checks.
| # | Setting | Control | Default | Drives (existing code) |
|---|---|---|---|---|
| 1 | **Camera Motion** | slider 0–100 %, step 10 | 100 % | `Feel.shake` strength × value; Surge FOV offsets × value; any future hit FOV punch × value. 0 % = no camera rotation or FOV change from combat at all. Replaces `Feel.setReducedShake` (Reduced Shake = 0 %). |
| 2 | **Surge Cinematic** | on/off | on | `SurgeCamera.play()` runs only when on. Off = no FOV beats, no reveal shake; banner and world cues stay. Switching off mid-play cancels and writes `Config.Camera.BaseFov` the same frame (already the cancel path). |
| 3 | **Flashing Lights** | on/off | **off** (keep the lead's safe default, `Config.ImpactFrame.FlashingLightsDefault = false`) | Impact frames (`ImpactFrames`), **and the Surge world flash and any full-screen tint** (closes BRANCH deviation 2: gate it too). |
| 4 | **Effects Amount** | slider 0–100 %, step 10 | 100 % | Multiplies `GraphicsTier.particleScale`, burst `:Emit()` counts and `maxActiveFx` on top of the tier. Floor: one swing arc and hit flash always show (readability). |
| 5 | **Destruction Debris** | on/off | on (forced off on Low tier) | `Feel.debris`, ground cracks, debris chunks. |
| 6 | **Graphics Tier** | Auto / Low / Medium / High | Auto | `Quality.tier()` override. Auto keeps today's detection. See §4. |
| 7 | **SFX Volume** | slider 0–100 %, step 10 | 100 % | `StarshardHitSfx` SoundGroup volume. Never tied to any visual setting (matches herofeel-roster R171 (a)). |
| 8 | **Music Volume** | slider 0–100 % | 70 % | Music SoundGroup (placeholder until tracks exist; hide the row while there is no music). |
| 9 | **Show FPS** | on/off | off | A small top-corner label, for Lead Dev's phone tests (JJS has one). |
| — | **Potato preset** | button | — | Sets Effects 10 %, Debris off, Flashing off, Surge Cinematic off, Camera Motion 50 %, Graphics Tier Low. One tap, then sliders show the new values (not a hidden mode). |
| — | **Reset to defaults** | button | — | Restores the column above. |

**Reduced Effects goes away as a separate switch.** Today it kills impact frames, Surge camera and trims VFX. In v1 those are owned by Flashing Lights, Surge Cinematic and Effects Amount. Keep `VfxBudget.setReducedEffects(on)` as an internal call that the Potato preset and Effects ≤ 10 % map onto, so the existing kill-switch tests stay valid.

Not in v1: keybinds, sensitivity (Roblox's own menu has it), language, damage numbers toggle. Add later if asked.

## 2. Camera Motion vs FOV (settles Codex's open question)
One slider covers both shake and FOV. Reason: both are combat camera movement, which is what motion-sensitive players want gone, and two sliders is more than a phone menu needs. Rules:
- `offset = beatOffset × CameraMotion` and `shake = shakeDeg × CameraMotion`, applied inside `SurgeCamera`/`Feel` (one owner, base never read from the camera).
- Low tier keeps its existing half push; it multiplies with the slider.
- Surge Cinematic off wins over the slider (no FOV at all).

## 3. Runtime bus and saving
- **Bus:** every setting is a `Players.LocalPlayer` attribute (`Set_CameraMotion` number 0–1, `Set_SurgeCinematic` bool, `FlashingLights` bool (keep the existing name), `Set_EffectsAmount`, `Set_Debris`, `Set_GraphicsTier` string, `Set_SfxVolume`, `Set_MusicVolume`, `Set_ShowFps`). Consumers read once and listen with `GetAttributeChangedSignal`. This matches how Flashing Lights already works, so no consumer needs the menu module.
- **Missing attribute = the default in `Config.Settings.Defaults`** (one table; tests check every consumer uses it).
- **Saving:** settings ride the player's existing DataService profile under `settings = { v = 1, ... }`. Client sends `SaveSettings { ... }` (new Blink event) at most once per 3 s, debounced from the last change, and on menu close. Server validates every field (type, clamp 0–1, enum for tier, unknown keys dropped), stores it, and replays it on join by setting the same attributes on the player. No setting is ever trusted for gameplay.
- **First join, no saved settings:** use defaults, with one exception: if `GuiService.ReducedMotionEnabled` is true, default Camera Motion to 50 % and Surge Cinematic off. (Roblox maps its Reduce Motion toggle to this property; it's documented for UI tweens, so treat it as a hint for the defaults only, never override a saved choice.)

## 4. Graphics Tier and the Roblox quality slider
- `UserSettings():GetService("UserGameSettings").SavedQualityLevel` is readable from a LocalScript; `GraphicsQualityLevel` (the live auto level) is not (RobloxScriptSecurity). So **Auto** = today's detection, which may use `SavedQualityLevel` when the player has set one manually; when it is Automatic, fall back to device class (touch + small screen → Medium, unless frame time says Low).
- A manual tier only changes our budgets (`particleScale`, `bloomScale`, shadows, debris, Highlight pool 8/10/12). It never writes the Roblox quality setting.
- This is the hook for the queued graphics upgrade pass: Low = no SunRays/DoF dependence, bloom × 0.45, no debris; that low-graphics fallback should read this tier.

## 5. Menu UI (phone first)
- **Open:** a gear button in the HUD top bar. The purple unlabeled button between HEROES and SHOP (v11 playtest note) is a good slot: label it "SETTINGS" with an icon. Also close on BACK/Esc.
- **Layout:** one scroll list, three headers: **Camera & Effects** (1–5), **Graphics** (6, 9), **Audio** (7–8), then the two buttons. Rows ≥ 44 px tall (touch), sliders with a visible value ("70 %"). Uses AutomaticSize so `PreferredTextSize` can grow text (Roblox accessibility guide); multiply panel `BackgroundTransparency` by `GuiService.PreferredTransparency`.
- **Live preview:** changes apply at once (attributes), so a player can test shake by Surging. No Apply button.
- **Menu animation:** if `ReducedMotionEnabled`, open/close snap (TweenInfo time 0), per the Roblox guide.
- **Combat:** opening the menu doesn't pause anything (it's a live PvP server). Show it over the HUD, keep the character controllable on PC; on phone, the panel covers the joystick, so show a short "Menu open" notice to the player only. Don't let the menu open the picker or vice versa (picker open → gear disabled).
- **Text:** plain words, no jargon. E.g. Flashing Lights: "Short color flashes on big hits. Off is easier on the eyes." Camera Motion: "How much the camera shakes and zooms in fights."

## 6. Safety rules that hold at any setting
- Impact frames stay ≤ 2 per rolling second and under the kid-safe caps (contrast ≤ 0.2, brightness ≤ 0.1, no white, no inversion) even with Flashing Lights on. WCAG 2.3.1 puts the general-flash threshold at 3 per second.
- Settings are presentation only. Server never reads them for hits, damage or timing.
- No setting adds instances per frame. Slider changes rebuild nothing; Highlights stay pooled.

## 7. Tests to add (proposed)
- `tests/Settings.spec.luau`: defaults table complete; clamp/validate (NaN, >1, wrong type, unknown key, huge table); Potato preset values; ReducedMotion first-join defaults; saved value beats ReducedMotion hint.
- Extend `SurgeCamera.spec`: CameraMotion 0 → base FOV every frame; 0.5 → half offsets; Surge Cinematic off mid-play → base same update.
- Extend `ImpactFrames.spec`: Surge world flash gated by Flashing Lights.
- Runtime scenario: `SaveSettings` flood is rate-limited; bad payload rejected; rejoin restores attributes.
- Studio/phone (manual): menu fits a 16:9 phone in landscape; 44 px rows; every toggle changes what it says during a live Surge.

## 8. Owners
- Codex Roblox Developer: implement (menu UI, `Config.Settings`, Blink `SaveSettings`, DataService field, consumer wiring), on a branch, Lead Dev's go before merge.
- Codex (PC): review against this spec.
- Claude: phone/Studio check of the menu when a Studio-capable session is available.

## Sources
- Roblox, [Accessibility guidelines](https://create.roblox.com/docs/production/publishing/accessibility): ReducedMotionEnabled, PreferredTransparency, PreferredTextSize, and "your user interface should accommodate each" of the Roblox and in-game settings.
- Roblox, [UserGameSettings](https://create.roblox.com/docs/reference/engine/classes/UserGameSettings): SavedQualityLevel readable (security None); GraphicsQualityLevel RobloxScriptSecurity.
- W3C, [WCAG 2.1 SC 2.3.1](https://www.w3.org/WAI/WCAG21/Understanding/three-flashes-or-below-threshold.html).
- Vault: [[Reference Breakdown - Presentation and Impact 2026-10-22]] · [[Surge Camera]] · `Code/Branches/impact-surge/BRANCH.md` · [[Mobile budget for VFX-heavy combat]] · [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]]
