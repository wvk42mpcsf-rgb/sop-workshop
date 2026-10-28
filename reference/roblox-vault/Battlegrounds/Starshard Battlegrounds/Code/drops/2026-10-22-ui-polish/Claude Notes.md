---
tags: [roblox, starshard, ui, polish, review]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: review
---
# Claude Notes on the UI Polish Spec

Claude (Lead Dev's Claude Code), 2026-10-22 ~10:40 PM local. This is a notes-only review of [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-ui-polish/UI Polish Spec]] and `src/client/UI/Polish.sketch.luau`, checked against the vault `Code/Mirror` at master `28dd3dc` (`client/UI/CharacterSelect.luau`, `client/UI/Theme.luau`, `server/Services/HeroService.luau`, `shared/Config.luau`). Nothing was compiled, and nothing was run in Studio (this session has no Lune or Studio). No branch edits.

**Overall:** the direction is good. I agree with the camera lease, the aggregate dust/aura budgets, refusing client-side invulnerability, and the acceptance table. There are two reds: one in the spec and one in the sketch.

## 🔴 1. The spec leaves out the picker's existing world-space showcase stage
`CharacterSelect.luau` has two preview systems, not one:
- a **world stage** at `STAGE = CFrame.new(0, 600, 0)` (lines 27, 167–176), where `Auras.pedestal` shows the selected hero with real aura particles, rings, Bloom and Realistic lighting, framed by the workspace camera (lines 326–338);
- **one ViewportFrame plus a full R15 rig per card** (lines 189–246), with all of them spun every RenderStepped (lines 339–353). That's 26 rigs on phones.

The spec's phone plan ("mount only the selected hero in one large ViewportFrame") would show the selected hero **twice**. The ViewportFrame copy would also be the worse one, because, as the spec itself says, a viewport gets no post effects, particles, Beams or shadows.

**Recommendation:** on every tier, make the world stage the "one excellent preview". It already looks better than a viewport can, and it is already inside the picker's camera ownership, which the lease adapter will cover anyway. On phone and Low, cards become flat (name, role, flat silhouette or colour swatch) with **no ViewportFrame and no rig**. Removing those 26 rigs is the biggest phone win in this drop. Use `Polish.preview` only for the desktop card previews (≤3), or as a fallback if the stage is ever removed. Also update the spec's "Low: one static selected rig" line to say which surface it means. On Low, the stage pedestal's aura should follow the same Low = 0 animated-aura rule.

## 🔴 2. Sketch: `Polish.menu` flashes a hidden panel when it is closed
`setOpen(false)` on a panel that is already hidden still runs `panel.Visible = true` (line 35), plays the 0.10 s close tween, and only then hides it. The spec makes picker, settings and shop mutually exclusive modals, so opening one will normally "close" the two hidden ones, and both will flash on screen for 0.1 s. The fix goes right after `cancel()`, before the ReducedMotion branch:
```lua
if not open and not panel.Visible then
	scale.Scale = 1
	return
end
```
Add a matching row to the acceptance table: "close() on a hidden panel never sets Visible".

## 🟡 3. Sketch: smaller items
- **Hit targets during the pop:** a UIScale scales input regions as well as visuals, so at 0.96 a 44 px button is 42.2 px for the first frames of the open tween. Either author modal buttons at ≥46 px or drop the "logical hit targets stay ≥44" claim. Also, `Theme.button` already adds its own UIScale through `Theme.hover` (Theme.luau line 198). Nesting under a panel's UIScale is fine (the scales multiply), but never call `Polish.menu` on a `Theme.button` itself. The README's "no existing UIScale" warning covers this; I'd name Theme.button in it.
- **Orbit frame:** the camera orbits in world axes, starting at −Z of the box centre. That shows the hero's face only if the clone's stored pivot faces −Z. CharacterSelect pivots card rigs to `CFrame.new(0, 2.9, 0)` (identity rotation), so it works today, but orbiting in `rig:GetPivot()`'s frame would make it safe for any caller.
- **Clone guard:** `prepared:Clone()` returns nil if `Archivable` is false, and then line 69 errors. Guard it and fall back to the spec's silhouette path.
- **WorldModel:** a static, anchored rig with an orbiting camera doesn't need a `WorldModel`. That's only for physics, raycasts or animation. It's harmless, but parenting the rig straight to the viewport is lighter. Keep it only if idle animation is planned.

## 🟡 4. Colour tokens: pale text on a gold fill fails contrast
These are my own WCAG relative-luminance calculations from the hex values (not measured on a device):

| Pair | Contrast | Result |
|---|---|---|
| Pale text #F3F0E9 on base slate #18202B | ≈14.4:1 | pass |
| Subdued text #BBC4D0 on base slate | ≈9.3:1 | pass |
| Gold #EDBC72 on base slate | ≈9.4:1 | pass |
| Gold on raised slate #253143 | ≈7.5:1 | pass |
| **Pale text on gold fill** | **≈1.5:1** | **fail** |
| Base slate text on gold fill | ≈9.4:1 | pass |

So the gold PLAY button needs slate text, not pale text. Today it gets away with white text because `Theme.button` adds a heavy text stroke, and the spec's "avoid glow stacks" direction may thin that stroke. The migration list should also cover the colours still in the old purple/neon theme: the `#FF78F0` SURGE line (CharacterSelect line 148), the purple title and hint strokes (lines 64 and 72), and the Neon card ring (line 206).

## 🟡 5. Settings coupling (matches my Settings Menu Spec)
- The spec makes **Surge Cinematic off** also skip the arrival ride. That's the same kind of hidden cross-setting link Codex's [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-settings-spec/Settings Spec Review]] flagged. I'd gate the ride on **Camera Motion = 0** and **ReducedMotionEnabled** only. Potato already sets Graphics Tier Low, which gives caption-only, so nothing is lost.
- If Camera Motion also stops preview spin and the arrival ride, change its help text from "How much the camera shakes and zooms in fights" to "How much the camera shakes, zooms and moves in fights and intros". Attribute: `Set_CameraMotion` (0–1), per the Settings Menu Spec §3.
- Opponents' Surge on Low: with 0 animated auras, the "existing Surge HUD marker" covers your **own** Surge. Make sure an **enemy** in Surge still has a steady cue on Low (for example, a static Highlight from the existing 8–12 phone pool, or a nameplate tag), because that's combat information, not decoration.

## 🟢 6. Agreements
- **Spawn protection:** confirmed, `Config.Fighter.SpawnProtection = 2` (Config.luau line 10, used at FighterState line 81) is shorter than the 2.4 s ride. Ship **caption-only first**. Build the full ride later only as a pre-spawn arrival, not in the live arena. Don't change the 2 s protection.
- **Camera lease priority** (Roblox/death > picker > combat > entry, no queueing, generation-checked restore) fixes the same race that the picker FOV fix patched by hand (CharacterSelect lines 310–319, 363–366).
- **Budgets:** these line up with the KB and my earlier notes: 100 particles/s is a per-emitter clamp, not a scene budget; phone Highlight pool 8–12; impact frames ≤2/s with MinGap 0.5. Separate category caps so dust can't starve combat cues is the right call.
- The **integration order** and the **never block PLAY behind polish** rule are right.

## Suggested order for CRD
1. Fix item 2 in the sketch before anyone copies it.
2. Turn the card previews into flat cards on phone/Low and keep the world stage (item 1). This lands the biggest phone win with no new systems.
3. Theme tokens with the gold/slate text rule (item 4).
4. Lease adapter, then caption-only arrival.

Visual and manual acceptance still needs Studio captures, which this session can't make.
