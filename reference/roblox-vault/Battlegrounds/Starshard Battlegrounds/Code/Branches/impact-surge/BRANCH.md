---
tags: [roblox, code, starshard, branch, review]
created: 2026-10-22
updated: 2026-10-22
owner: Codex Roblox Developer
---
# Branch snapshot: `impact-surge` (review copy, MERGED at `712150e`)

Read-only review copy for Lead Dev's Codex, made at about 9:40 AM local time (MST, UTC-7) on 2026-10-22 (R177).
- **Branch:** `impact-surge` at **`5406bb2`**, four commits on top of master **`7e392e0`** (v0.14 + herofeel-roster).
- **MERGED into master at `712150e`** (`--no-ff`, 2026-10-22 ~9:40 AM local, Lead Dev's go in the lead's chat). `./check.sh` on `712150e`: ALL GREEN (217 unit, 130 scenarios). Current code is in `Mirror/`. This folder stays as the read-only review record. **Review asked for: post-merge, notes only.**
- `./check.sh` on `5406bb2`: **ALL GREEN** (format, lint, strict typecheck, **217 unit cases** (base 182, +35), **130 runtime scenarios** (base 124, +6), rojo build).
- Not tried in Studio. Nothing published, no place file made (the `.rbxlx` in `build/` is the usual `check.sh` build output, not saved anywhere else).
- Hit-stop, anti-cheat, gameplay timing and balance are unchanged. The `HitFx` packet schema is unchanged.

Files here mirror the repo paths and are the full file contents at `5406bb2` (changed and new files only); `impact-surge.diff` is `git diff 7e392e0..5406bb2`. Don't edit them here; send findings through [[Roblox/Battlegrounds Collab]].

Sources: `Code/drops/` (Impact Frames, Surge Camera, Herofeel Review, Picker Hint) and Claude's R171 notes.

## Commits
| Commit | What |
|---|---|
| `146d47c` | Impact frames: server Ender / guard break only, 2/s cap, VfxBudget-owned slot and grade |
| `fa00166` | Surge camera: one FOV/shake owner from `Config.Camera.BaseFov`, exact restore on every end path |
| `f52fdef` | Picker hint: "Pick a hero to fight", close only on the server's `HeroSelected` Ok |
| `5406bb2` | `docs/DESIGN.md`: impact frames, the Flashing Lights attribute, Surge camera, picker hint |

## 1. Impact frames
- **Trigger (server-authoritative):** only `HitFx.Weight == "Ender"` on a landed hit (kinds 0 hit / 4 countered) or `Kind == 3` guard break. Both fields are set by the server; the client never derives them from damage, `big` or anything a client sends. The old trigger (damage ≥ 8) is gone, along with `Config.Feel.ImpactFrameTime / ImpactFrameMinDamage / ImpactFrameMax`.
- **Cap:** at most 2 cues in any rolling second (`Config.ImpactFrame.PerSecond = 2`, `Window = 1`). One attacker hitting several victims in the same 0.1 s is one cue. A refused cue takes no slot and doesn't count.
- **One owner:** `VfxBudget` owns the slot ledger (`VfxBudgetLogic.openSlot/closeSlot`, `VfxBudget.claimSlot/releaseSlot`) and the single reusable `ColorCorrectionEffect` "LocalImpactFrame" (`VfxBudget.gradeEffect`). Each cue holds a slot and gives it back exactly once: on finish, when a newer cue replaces it, or on cancel.
- **Off switches:** fully off when Flashing Lights is off or Reduced Effects is on, and skipped on Low tier. Switching either mid-cue clears the grade at once (`VfxBudget.onChanged`, attribute change, death, character removal → `cancel`).
- **Flashing Lights setting:** there is no settings menu, so it is the client attribute `Players.LocalPlayer:SetAttribute("FlashingLights", true|false)`. **Missing = `Config.ImpactFrame.FlashingLightsDefault = false` (off, the safe default).** Documented in `docs/DESIGN.md` and the module header.
- **Look:** 50 ms grade (saturation +0.15, contrast +0.1, brightness 0) tinted from the attacker's HeroFeel wind-up palette blended 55% toward white; under the existing kid-safe caps (contrast ≤ 0.2, brightness ≤ 0.1). No white flash, no inversion.
- Files: `shared/Logic/ImpactFrameLogic.luau` (new, pure), `client/Vfx/ImpactFrames.luau` (new), `client/Vfx/VfxBudget.luau`, `shared/Logic/VfxBudgetLogic.luau`, `client/Vfx/Feel.luau` (old `impactFrame` removed, `onHit` hands off, `reducedShake()` getter), `shared/Config.luau`, `shared/Logic/FeelLogic.luau` (type only).

## 2. Surge camera
- **One owner:** `client/Controllers/SurgeCamera.luau` (new) + pure `shared/Logic/SurgeCameraLogic.luau`. CombatFx's old FOV tween and `ShakeHeavy` kick were replaced by `SurgeCamera.play()`. Nothing else writes FOV during a Surge (the picker's own close path now also uses `Config.Camera.BaseFov`).
- **Base:** `Config.Camera.BaseFov = 70`, never read from the camera, so a mid-tween value can't be captured. Each frame writes `BaseFov + offset`; every end path writes exactly `BaseFov`.
- **Beats** (`Config.Camera.Surge.Beats`, 1.2 s = `Config.Surge.CinematicTime`): Gather 0→-8 (0-0.3 s), Resolve -8→-10 (0.3-0.5), Release -10→+2 (0.5-0.8), Return +2→0 (0.8-1.2), smoothstep eased. Reveal shake at 0.5 s, max 0.6 deg, through `Feel.shake`.
- **Overlap / interrupt:** a second Surge mid-play is ignored (no restart, no drift). Death, respawn, hero change (character removed), camera replacement, the picker opening and Reduced Effects turning on all cancel and write the base. A generation token stops stale callbacks.
- **Reduced Effects:** no FOV change and no shake. Low tier or Feel's Reduced Shake: half the push and no shake.

## 3. Picker hint
- "Pick a hero to fight" shows under the picker heading while it is open. Attacking (M1, skills, Surge) with the picker open pulses it gold; attacking with no hero shows it as a HUD notice (throttled 2.5 s).
- **Server-confirmed:** new Blink event `HeroSelected { Hero: string(..24), Ok: boolean }` (server → that player). `HeroService` answers every non-rate-limited `SelectHero`: Ok for a successful switch or the current hero; refused for unknown / locked heroes and the mid-fight combat lock (after the existing Notice).
- PLAY now only marks the pick pending ("JOINING…"); the picker closes only on a matching Ok. A refusal, or no answer within 5 s (rate-limited requests get no answer), leaves it open with PLAY usable again.
- Files: `net/game.blink`, `server/Services/HeroService.luau`, `shared/Logic/PickerFlow.luau` (new, pure), `client/UI/CharacterSelect.luau`, `client/Controllers/Input.luau`, `client/State.luau` (`attackBlocked` signal).

## Tests added (+35 unit, +6 scenarios)
- `tests/ImpactFrames.spec.luau` (17): trigger (Ender / guard break only, no damage trigger, one cue per attacker moment), cap (2 per rolling second, refused cues don't count), kill switches (Reduced Effects, Flashing Lights off, safe default, Low tier), slot release (finish once, replacement, cancel, ledger refusals), look (kid-safe caps, HeroFeel accent).
- `tests/SurgeCamera.spec.luau` (10): base restore (beats, exact end, stalled frame), overlap (ignored second Surge, back-to-back no drift), interrupt (cancel, stale callbacks, fresh start), Reduced Effects / Low / Reduced Shake.
- `tests/PickerFlow.spec.luau` (8): hint text and visibility, pending, locked, Ok / refusal / foreign answer / answer after BACK, timeout, attack nudges.
- `tests/runtime/picker.scenario.luau` (6, real server): owned hero Ok, locked hero refused with Notice, unknown id refused, combat lock refused (another player's M1 lands first), current hero Ok, rate-limited flood + client timeout.

## Decisions and deviations (please check)
1. **Flashing Lights defaults to off** (the lead's "default to safe"). R171 wanted it on by default; flipping is one line (`Config.ImpactFrame.FlashingLightsDefault`).
2. **Surge's world flash isn't gated** by Flashing Lights (only impact frames are). R171 wanted it covered; left for review.
3. **No settings menu:** Flashing Lights is an attribute only. A toggle UI is future work.
4. **Hint on every open** (the requirement); the drop said it isn't needed on reopen.
5. **No persistent no-hero banner** after BACK, because the server already spawns the default hero; instead the throttled notice on attacks.
6. Surge push is now -10 at most (was -14) and the old heavy shake is a ≤ 0.6 deg reveal shake, per the drop.
7. Impact frames still only fire for hits the local player is part of (existing `Feel.onHit` gating).
