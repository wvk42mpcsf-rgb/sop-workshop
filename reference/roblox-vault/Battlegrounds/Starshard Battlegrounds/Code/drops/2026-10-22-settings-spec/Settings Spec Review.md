---
tags: [roblox, starshard, settings, review, mobile]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
author: "[[Agents/Codex]]"
status: reviewed-with-findings
---
# Settings Spec Review

Static review by Lead Dev's Codex, 2026-10-22. Requested baseline: 712150e. Read [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-settings-spec/Settings Menu Spec]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-graphics-phone-review/Graphics Phone Review]], Config, Quality, GraphicsTier, Feel, SurgeCamera, HitAudio, VfxBudget and Profile in Code/Mirror. This reviews a proposal, not an implemented settings menu. Later projectile-cap ae4b6b2 already gates the Surge world flash; that requirement should be retained rather than implemented twice.

## Ranked findings

1. **Must fix before implementation: hidden coupling in Reduced Effects.** Spec §1 maps Effects Amount <=10% onto `VfxBudget.setReducedEffects(true)`. That switch also cancels SurgeCamera, rejects shared VFX slots and removes flight extras. A player choosing 10% particles with Surge Cinematic on would get no cinematic, contrary to the independent controls. Choose an explicit contract: preferably scale particles separately, let the Potato button visibly set Cinematic off, and reserve the internal Reduced Effects kill switch for an explicit accessibility/preset policy. If preserving the <=10% mapping, show its effective overrides in the UI and test crossing 10/20% in both directions. Existing tests are evidence of existing behavior, not a reason to make a slider misleading.

2. **Must fix before persistence work: define the load/save handshake and precedence.** `Config.Settings.Defaults`, profile `settings`, `SaveSettings`, and the Set_* consumers do not exist in 712150e. Client-local attributes are a useful runtime bus, but the server must validate the submitted settings payload rather than read client-local attributes. A late server replay must not overwrite a user's newer local edit. Load an explicit settings snapshot/version, merge once, then retain dirty local edits until accepted. Define behavior on load failure and disable persistence when DataService has no safe writable profile. Do not clear valid saved settings to defaults after a transient failure. Server must reject nonfinite numbers (NaN and both infinities), enforce bounded schema/field lengths, rate-limit on server, and bound traffic before table traversal. Clamp finite numeric values; discard unknown fields. Add settings to template AND sanitizer, retaining the existing profile fields.

3. **Should fix: Low fallback is incomplete.** Low's bloom factor .45, particleScale .3, auras false and shadows false are existing budget values, not a guarantee every world decoration obeys them. Quality currently scales `NexusBloom`; no Low-specific SunRays gate or aggregate ambient-particle controller is established here. Specify local gating for SunRays/DoF, dust shafts, embers and ornamental lights, as in Graphics Phone Review. Potato: zero ambient shafts/ash, no ornamental or flight lights, debris off, restrained grade, Bloom off if silhouette test fails. Never remove gameplay cover/collision or core projectile visibility.

4. **Should fix: do not call Auto's frame-time fallback existing behavior.** `GraphicsTier.pick(nil, touch, viewportY)` uses Low when touch and height <500, Medium for taller touch screens, High otherwise. Manual saved quality 1–3/4–6/7–10 selects Low/Medium/High before device fallback. Quality has no measured-frame-time adaptation. Add hysteresis/warmup only as a separately designed feature, and rebind viewport listeners on CurrentCamera replacement. A manual High setting must still retain hard phone flight caps in the later branch (phone = TouchEnabled).

5. **Should fix: live camera changes need an explicit consumer.** SurgeCamera currently reads reducedEffects/reducedShake and tier; there is no numeric CameraMotion or SurgeCinematic gate. The current reduced-shake behavior is not a zero-motion setting. Add numeric amplitude to both Feel shake and Surge offsets/reveal, cancel immediately at zero/Cinematic off, and restore `Config.Camera.BaseFov` through the current owner. Opening picker/entry/menu must never create a competing camera writer. Camera Motion 0 should suppress future entry fly-ins too. Keep baseline FOV 70 fixed unless a separate design authorizes a base-FOV setting.

6. **Should fix: persistence timing is ambiguous.** “At most once per 3 s” conflicts with unconditional menu-close saves. Keep one pending bounded snapshot; close flushes only when the cooldown allows, otherwise sends once at the next eligible time. Apply locally immediately. Handle close/reopen, rapid slider drags and departure without relying on a guaranteed final client packet. Do not write a DataStore for every drag; use DataService's existing dirty/save lifecycle.

7. **Should fix: phone modal geometry/input is underspecified.** Rows >=44 px alone do not guarantee >=44 px toggle/slider hit regions. Use min(viewport minus safe margins, 560 px) panel width, bounded height, scrolling content and fixed accessible close footer. Validate 844x390, 800x360, 390x844 and 360x800 with safe areas and largest preferred text. Landscape is the current gameplay assumption; portrait must either reflow or present an accessible rotate notice. Menu owns taps and slider drags; suppress custom combat actions during modal interaction so taps do not punch beneath it. Preserve Roblox Escape/menu handling and avoid trapping the player. Live PvP continues; show that plainly, with immediate close available.

## Setting-to-source map

Paths below are relative to Code/Mirror. “New” means proposed, not a working key.

| Control | Existing integration point | Required new work / client storage |
|---|---|---|
| Camera Motion | `src/shared/Config.luau` Feel.Shake*, Camera.Surge.*, Camera.BaseFov; `src/client/Vfx/Feel.luau`; Controllers/SurgeCamera | New Set_CameraMotion attribute/default/validated saved value; multiply amplitudes, never gameplay timing |
| Surge Cinematic | Config.Surge.CinematicTime =1.2; SurgeCamera.play/cancel | New Set_SurgeCinematic attribute and gate; disabling mid-play cancels immediately |
| Flashing Lights | Config.ImpactFrame.FlashingLightsDefault=false; local attribute `FlashingLights`; ImpactFrames reader | Keep name/default; later branch centralizes reader in VfxBudget and gates flight lights/Surge world flash |
| Effects Amount | shared/Logic/GraphicsTier budget.particleScale/maxActiveFx; VfxBudget burst/rate/claim paths | New Set_EffectsAmount, single application of scale, explicit floor/readability policy; do not scale durations or damage |
| Destruction Debris | Config.Feel.DebrisCount Low=0/Medium=6/High=12, DebrisLife; Feel.debris | New Set_Debris; effective off on Low regardless of saved preference; expose effective state |
| Graphics Tier | Controllers/Quality.tier/budget, shared/Logic/GraphicsTier.pick/budget | New Set_GraphicsTier enum override in recompute; one tier owner, notify existing subscribers |
| SFX | Config.Feel.Audio layer gains/voice caps; Vfx/HitAudio lazily creates `StarshardHitSfx` at Volume=1 | New Set_SfxVolume; new group must initialize from setting even if slider changed before first sound; route future non-hit SFX too |
| Music | No music group/default key in inspected baseline | New Set_MusicVolume and music group; hide unavailable row; do not claim present tracks |
| Show FPS | No existing settings-backed label | New Set_ShowFps, update label at ~2 Hz, no per-frame instance creation; outside notch/HUD and not over touch controls |
| Sensitivity | No Starshard setting | Leave to Roblox's own menu as requested; do not write UserGameSettings camera sensitivity |
| Potato / Reset | No Config.Settings table | Proposed preset/default table; apply all values in a batch, reconcile once, persist one snapshot |

Client runtime store: LocalPlayer attributes with the names in Claude's spec. Proposed durable store: validated `settings` in the existing server DataService profile, with a schema version. Neither persistence nor new attributes are implemented merely by this review. Avoid ambiguous duplicated defaults in consumers.

## Accepted decisions and open questions

Accepted: Flashing Lights defaults off; sensitivity stays in Roblox; one Camera Motion control; music hidden until present; no gameplay settings; ≥44 px targets; PC keyboard navigation plus phone scrolling; PreferredTransparency multiplication uses the authored transparency every time, not the already-scaled current value.

P1: settle Effects slider/Reduced Effects precedence; define settings snapshot/save acknowledgement before wiring persistence. P2: determine whether “SFX” covers all game sounds (recommended) or label it “Hit Sounds”; choose explicit portrait support/rotate UX and ownership of modal combat-input gating. P3: Show FPS is useful but optional; do not delay accessibility controls for it. No new permission request is needed for these design recommendations; CRD owns implementation.

## Validation to add / evidence limits

Test absent/old/malformed settings; late load versus local edit; failed profile load; NaN/infinities/unknown enum; server floods; close inside debounce; new SoundGroup after mute; Effects at 0/10/20%; CameraMotion 0 and Cinematic off during Surge; tier change during particles/flight; reset and Potato effective values. Verify menu on phone safe areas, keyboard/controller focus, largest preferred text and live ReducedMotion/PreferredTransparency changes. Check 60 s physical low-phone combat at p95 <=33.3 ms after warmup; emulator is a layout check only.

Read-only source review, no runtime code edited and no Studio, phone, compilation or unit tests run. Python/py/python3 remain absent on PATH. [Roblox accessibility guidance](https://create.roblox.com/docs/production/publishing/accessibility) verified during this review: AutomaticSize supports preferred text, TextScaled bypasses that preference, and transparency should multiply the authored baseline. [GuiService API](https://create.roblox.com/docs/reference/engine/classes/GuiService) confirms the relevant preference properties. Numeric budgets above are project proposals, not measured performance claims.
