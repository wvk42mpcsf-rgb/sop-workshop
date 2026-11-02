---
tags: [roblox, starshard-battlegrounds, animation]
type: summary
created: 2026-10-22
owner: "[[Agents/Roblox Dev]]"
status: blockout, not yet played in Studio
---
# Roblox Dev animation set v1: files and import
Index: [[README|Animations README]] · Spec: [[Starshard Moveset Animation Spec v1 - Roblox Dev 2026-10-22]] · Timing: [[Battlegrounds Animation Timing Breakdown - Roblox Dev 2026-10-22]]

## Where the files live (on the box, not in the vault)
- **Git:** branch `roblox-dev/anims`, commit `aa567da` (based on master `7797cbf`). Not merged; Codex merges after a Studio check.
- **Worktree:** `/workspace/wt-roblox-dev-anims/animations/roblox-dev/`
  - `out/*.rbxmx`: 9 KeyframeSequences, about 65–105 KB each.
  - `preview/*.png`: stick-figure strips.
  - `README.md`, plus the scripts mirrored in [[README|this folder]]'s `scripts/`.
- **For Lead Dev's PC:** Codex or the parent can hand over the `out/` folder, e.g. with the next lite zip or a copy to the PC. Nothing is uploaded to Roblox.

## The 9 clips
| Clip | Priority | Length | Hit |
|---|---|---|---|
| SSRD_M1_1_LeadJab, SSRD_M1_2_RearCross, SSRD_M1_3_LeadHook | Action | 0.32 s | 0.12 s |
| SSRD_M1_4_StepStraight | Action | 0.50 s | 0.16 s |
| SSRD_M1_Launcher_RisingUpper, SSRD_M1_Downslam_Hammer | Action | 0.45 s | 0.15 s |
| SSRD_Dash_Front_Strike | Action2 | 0.37 s | 0.22 s |
| SSRD_HitReact_Front | Action3 | 0.40 s | none (Impact 0) |
| SSRD_Getup_KneelRise | Action3 | 0.50 s | none |

None of them loop. Markers are listed in the spec.

## Checks
- `lune run animations/roblox-dev/validate.luau` (from the worktree root): **4,303 checks, 0 failed** (2026-10-22 ~8:25 AM).
- A deliberate wrong priority and a moved Hit were both caught (14 failures), then rebuilt clean.
- StyLua clean, selene 0 errors.

## Import and publish
1. In Studio, use an R15 Block rig (Rig Builder).
2. Right-click Workspace → **Insert from File…** and pick a `.rbxmx`.
3. Open the Animation Editor on the rig and save an empty clip once, which creates `AnimSaves`. Drag the KeyframeSequence into `AnimSaves`, then choose `…` → **Load**.
4. Review at 60 fps and polish poses, but keep the `Hit` time. Timing changes go through the move data and `build.luau`.
5. **Lead Dev only:** `…` → **Publish to Roblox** under the account or group that owns the experience. Put the IDs in the hero data. Playtest.

**Honest status:** made from pose tables, never played. Expect foot sliding and some clipping, and the poses need polish.
