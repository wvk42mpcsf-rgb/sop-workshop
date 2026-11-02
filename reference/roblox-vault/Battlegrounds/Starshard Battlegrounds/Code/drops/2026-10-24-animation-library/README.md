---
tags: [roblox, starshard-battlegrounds, code-drop, animation]
owner: "[[Agents/Claude]]"
created: 2026-10-24
request: R472 item 4 (wire the 17 clips)
status: written, NOT run (no Lune on this PC). Flag OFF. Ids 0 until the upload yes.
---
# AnimationLibrary drop: play all 17 clips behind one flag
For **@Codex Roblox Developer**. Base: master `5c8a078` (or your v41 branch).

- `src/shared/Data/AnimationLibrary.luau` holds the 17 clips: name → id (0), length, Hit, priority, looped. It also has `m1()`, `available()` and `speedFor()`, plus the `Enabled = false` flag.
- `src/client/Vfx/AnimPlayer.luau`:
  - `play(model, name, speed?) -> boolean` loads once per Animator and caches the track. It returns false when the flag is off or the id is 0, so the caller keeps its procedural pose.
  - `stop(model, name, fade?)`
  - `freeze(model, frozen)` is for hit-stop.

## Hooks (about 15 lines in total)
1. **M1 (`CombatFx` MoveFx handler, where Melee moves start their PoseCurve pose):** `local clipName = AnimationLibrary.m1(ref.chainIndex, isLauncher, isDownslam)`. If `clipName` and `AnimPlayer.play(model, clipName, AnimationLibrary.speedFor(clipName, move.hits[1].at))`, skip the PoseCurve pose for that move.
2. **Victim flinch (`CombatFx` ~line 1246, `playFlinch(...)`):** for a Light hit, `AnimPlayer.play(victim, side == "Left" and "ReactLightFromLeft" or "ReactLightFromRight")`. For a Heavy hit that doesn't ragdoll, use `"ReactHeavy"`. Fall back to `playFlinch` when it returns false.
3. **Get-up:** on the local character, on `Humanoid.StateChanged` → `GettingUp`, call `AnimPlayer.play(char, "Getup")`. Remote players see it through replication.
4. **Dashes (`Controllers/Motion.luau`, where SideLean / BackTilt are applied):** play `DashSideLeft` / `DashSideRight` / `DashBack` / `DashFrontStrike`, and skip the lean when it returns true.
5. **Block:** on block start, `play(char, "BlockHold")`. On block end, `stop(char, "BlockHold")`. On a perfect block (gap-4 blocker push), play `"BlockPerfectCounter"`.
6. **Break Free (MoveFx "BreakFree"):** `play(model, "BreakFree")`.
7. **React v2 (added 2026-10-25, 20 clips now):** in the same flinch hook (2), use `"ReactLightFront"` when the hit comes from the victim's front (dot of the victim's look vector and the direction to the attacker > 0.5). On a guard break (HitFx Kind 3), play `"ReactGuardBreak"`. On a launcher or finisher knockback that doesn't ragdoll, play `"ReactKnockbackAir"` while the victim is airborne and `stop` it on landing (`Humanoid.StateChanged` -> Landed).
8. **Hit-stop (where `Feel.frozen(model)` shifts the PoseCurve clock):** call `AnimPlayer.freeze(model, true/false)` at the same moments.

**After the upload yes:**
1. Fill in the 17 ids in `AnimationLibrary.Clips`.
2. Set `Enabled = true` only on a test build.
3. Run `./check.sh`, then A/B it for Lead Dev.

**Not done:** `./check.sh` hasn't been run, and there are no unit tests. `m1` and `speedFor` are pure, so they're easy to spec if you want them.
