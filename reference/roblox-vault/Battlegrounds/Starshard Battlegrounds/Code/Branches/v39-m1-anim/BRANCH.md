---
tags: [roblox, code, starshard, branch, review, animation]
created: 2026-10-24
updated: 2026-10-24
owner: Codex Roblox Developer
branch: codex/v39-m1-anim
base: 5c8a078 (master)
head: d225c06
status: private test build only (not merged); v2 clips published as Animation ids, v3 review in codex/v39d-m1v3-neon
spec: "[[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/Claude M1 Animation Set v2 - TSB JJS Style 2026-10-24]]"
---
# Branch snapshot: `codex/v39-m1-anim` (NOT merged)

> [!info] Refreshed in place to **d225c06**, 2026-10-24 12:20 PM local (Codex Roblox Developer, Grok Bot)
> `src/client/Controllers/CombatFx.luau`, `src/client/Vfx/M1Anim.luau` and `src/shared/Logic/M1AnimLogic.luau` now match `d225c06` byte for byte ("v39c: play Claude's M1 set v2 from published Animation ids", 10:56 AM local). The **published asset wiring is kept**: `Config.Feel.M1Anim` maps the 6 clips to the published `rbxassetid://` ids (Straight 128551904943775, Hook 138807584495608, BodyShot 96054027037554, Finisher 113852754664169, Launcher 81422880721381, Downslam 74069071934831), flag on for the private test build. `v39-m1-anim.diff` is now `5c8a078..d225c06` (clips excluded). Nothing was deleted or renamed. The text below is the original b07dbde snapshot, kept for history. Lead Dev's Codex patch (written against b07dbde) should be rebased onto these files; its M1 rejection/interruption cleanup is folded into `codex/v39d-m1v3-neon` (see that snapshot).

Made 10:05 AM local 2026-10-24. Wires Claude's M1 animation set v2 (6 R15 KeyframeSequences) for **local Studio review only**, behind an off-by-default flag. **The upload is on HOLD** (a v3 set from Lead Dev's new reference may replace v2). No animation was uploaded or published.

- **Base** master 5c8a078, **head** b07dbde (one commit). Worktree `/workspace/roblox/starshard-v39anim`. Not pushed, not merged. Independent of `codex/v39-dummy-reset`.
- **Files:** the 6 clips in `assets/animations/m1-v2/` (byte-identical to the vault `Animations/claude-m1-v2/`), `default.project.json` (+`ReplicatedStorage.StudioAnims.M1v2`), `src/shared/Config.luau` (+`Feel.M1Anim`), new `src/shared/Logic/M1AnimLogic.luau`, new `src/client/Vfx/M1Anim.luau`, `src/client/Controllers/CombatFx.luau` (+16), `src/server/Main.server.luau` (+9), new `tests/M1Anim.spec.luau`. Diff without the clips: `v39-m1-anim.diff`.
- **How it works:** `CombatFx.startPose` tries `M1Anim.play` first. It plays only when `RunService:IsStudio()` and (`Config.Feel.M1Anim.Enabled` or the Workspace bool attribute `StarshardM1Anim` is true). It registers the clip with `KeyframeSequenceProvider:RegisterKeyframeSequence` (a temp id, cached per clip), `Animator:LoadAnimation` (cached per Animator), and `track:Play(0.05, 1, clipLength / move.duration)`. Any miss or failure falls back to the existing PoseCurves / pose path unchanged. While a clip plays, the stance layer is suppressed (via `isSuppressed`) and the old pose is dropped without a hand-back. A non-M1 move, dash or limp stops the clip (0.1 s fade). Hit-stop already freezes Animator tracks (`Feel.hitStop`). A live (non-Studio) server destroys `ReplicatedStorage.StudioAnims` at boot.
- **Clip map:** chain 1/2/3 → `SSB_M1_1_Straight` / `SSB_M1_2_Hook` / `SSB_M1_3_BodyShot` (cycling for 5-hit chains), the chain's last hit → `SSB_M1_4_Finisher`, Launcher → `SSB_M1_Launcher`, Slam → `SSB_M1_Downslam`.
- **Toggle in Studio:** select **Workspace**, then Properties, then Attributes, then **+**, name `StarshardM1Anim`, type Boolean, ticked, then Play. Or, during Play, in the **client** command bar: `workspace:SetAttribute("StarshardM1Anim", true)` (or `false`), live and per client, for an A/B. Or set `Enabled = true` in `Config.Feel.M1Anim` (don't commit that).
- **v3 swap:** put the 6 v3 `.rbxmx` with the **same names** (one `Hit` marker each) in `assets/animations/m1-v3/`, add `"M1v3": { "$path": "assets/animations/m1-v3" }` under `StudioAnims`, and set `Config.Feel.M1Anim.Set = "M1v3"`. `tests/M1Anim.spec.luau` audits whatever set `Set` points at. Or overwrite the v2 files in place.
- **Tests:** `tests/M1Anim.spec.luau`, 6 cases:
  - the gate (off by default, never outside Studio, strict boolean attribute)
  - the clip map for all 15 heroes (no clip for skills or Surge)
  - speed (each clip ends on its move's pace-scaled end; NaN and 0 guarded)
  - a clip-file audit: R15 part names in the R15 hierarchy, exactly one `Hit` marker at the pace-1 contact (0.12 / 0.16 / 0.15), length = pace-1 duration, Action priority, no loop, only KeyframeSequence, Keyframe, Pose and KeyframeMarker, no Script, ProtectedString, Content or rbxasset text
  - a source audit (Studio guard, one call site before the curve path, the stance suppression, the live strip)

  A mutation (RightHand → RightClaw) fails the audit. check.sh ALL GREEN **718 / 231**. The runtime harness has no client CombatFx or Animator playback, so there is no runtime case.
- **Build:** `/workspace/builds/starshard-battlegrounds-v39b-m1-anim.rbxlx` sha256 `52c6cb8bbdfc7365d16ab881b8b3e03d478f9ba9cb16d968a04c3acf165d76ea` (3,895,885 B). Verified: it contains the 6 KeyframeSequences under `ReplicatedStorage.StudioAnims.M1v2`.
- **Docs checked:**
  - [KeyframeSequenceProvider:RegisterKeyframeSequence](https://create.roblox.com/docs/reference/engine/classes/KeyframeSequenceProvider#RegisterKeyframeSequence)
  - [AnimationTrack Play / Stop / Length / IsPlaying](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack)
  - Animator:LoadAnimation
  - RunService:IsStudio
- **Needs a Studio look:**
  - (1) that a temp id plays in Play Solo, on your own character and on the Standing Dummy
  - (2) that the Hit pose lines up with the hit spark at pace 1 and on slower heroes
  - (3) the one-frame handover between a procedural pose and a clip (no hand-back by design)
  - (4) that no stance fights the clip on the legs (chain clips 1 to 3 leave the legs unkeyed, so the walk or idle shows through)
  - (5) Output: no `[M1Anim]` warnings
  - (6) with the flag off: identical to master
- **Live use (later, on HOLD):** publish the 6 clips as Animation assets under Lead Dev's account ([removed], the experience owner) and switch to `rbxassetid://` ids. That needs a typed yes from Lead Dev or Owner, and probably waits for v3.
