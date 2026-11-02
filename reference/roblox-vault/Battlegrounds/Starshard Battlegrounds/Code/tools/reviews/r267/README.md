---
tags: [codex, roblox, review, ui]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Codex]]"
---
# R267 review tools

All files authored by Lead Dev's Codex, 2026-10-23. Review-only; never register in the production project. Assignment: [[Lead Dev's AIs/Codex Inbox]] R267. Results: [[Codex/Starshard R267 Master and Phone Probe 2026-10-23]].

| File | Purpose |
|---|---|
| LayoutProbe.luau | Pure rectangle clipping and >=44 rendered-pixel width AND height checks; named portrait320/390 and landscape844x320 matrix; required-control and empty-scan safeguards. |
| Check.luau | Executable Lune checks including original R264 defects, corrected layout controls, nested clipping, nonzero safe origin, fractional press size, hidden required controls and invalid inputs. |
| StudioProbe.luau | Optional read-only client adapter for any HUD/menu root. Reads real rendered rectangles and ancestor visibility/clipping; rotation returns unsupported. Custom Frame/TextBox controls can be included with a predicate. |
| VerifyMaster.cjs | Verifies f579744 Mirror MANIFEST SHA-256 values, compares src/tests/net in both directions against the previously independently reconstructed movement-final workspace, then creates a NEW LF-normalized scratch copy for executable probes. Does not authenticate remote Git history. |
| BranchLayout.luau | R269 actual-HudLayout checks: seven requested safe sizes, Settings close/plus/minus at separate scroll positions, guarded press, menu scale samples, HUD gear/action/skill/Surge geometry. Copy to tests/review-r267-layout.luau with LayoutProbe copied as tests/review-r267-probe.luau. |
| Integration.cjs | Composes r1 and r2 UI diff hunks into a NEW disposable movement-master copy, requiring unique exact contexts. Reports files that retain movement-specific differences; does not perform a Git merge. Arguments: Code root, new scratch path, independently reconstructed round2 path. |
| Snapshots.cjs | Checks round2 snapshot equality and raw diff hashes, and all manifest-listed master contents against the retained R263 result. Arguments: Code root, reconstructed round2 path, prior movement-final path. |

Run `lune run Code/tools/reviews/r267/Check.luau` from the project folder, or use an absolute path. No game dependencies are needed. `Probe.matrix(build)` invokes a layout builder separately for each safe-area size; return `safeRect, targets, requiredIds`. Rectangles are `{x,y,w,h}`, target entries are `{id,rect,clips?,hidden?,unsupported?}`. Use rendered dimensions after menu-entry and press transforms. A pre-scaled declaration does not establish visible size.

For actual Studio capture, copy LayoutProbe and StudioProbe into sibling ModuleScripts in a disposable local review place. Run on the client, open the relevant menu, wait for layout, then use:

```luau
local Adapter = require(pathToModules.StudioProbe)
local report = Adapter.scan(menuOrHudRoot, Adapter.rect(actualSafeContainer), {
    closeButton:GetFullName(), -- controls which must remain reachable in this state
})
for _, issue in report.issues do
    print(issue.id, issue.reason)
end
```

The safe container must represent the usable safe region, with its AbsolutePosition in the same coordinate system as the targets. Supply it explicitly: do not assume camera viewport or (0,0) equals the safe area across ScreenGuis. Prefer one ScreenGui at a time. Use the device emulator separately for safe widths 320/390 and safe height 320, then capture settled, entry, pressed, rotated and scrolled states. The adapter does not resize, click, open menus or alter settings. Hidden required controls fail; disabled buttons remain geometry candidates. Add an include predicate for custom touch controls that are not GuiButtons. Geometry comparison allows 1e-6px floating arithmetic error at the 44px boundary.

This is a rectangle audit. It does not prove text readability, occlusion by siblings/CoreGui, hit routing, focus, circular target area, CanvasGroup transparency or custom masks. Rotated geometry is unsupported. Offscreen scroll children are reported conservatively; scroll to each required row and capture again to establish reachability. Fixed close/back controls must fit in every capture. A small partially visible scroll row alone is not sufficient evidence of a game bug. Explicitly required controls and expected target inventories prevent a hidden/omitted button from being treated as acceptance.

Studio adapter is syntax-checked only in this session; actual Studio execution is pending. Geometry checks run in Lune. Roblox API references: [GuiObject](https://create.roblox.com/docs/reference/engine/classes/GuiObject), [ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui). These document rendered geometry/clipping and safe insets; the44px policy comes from R267, not a claimed Roblox platform requirement.

Master identity command (from vault root; third path must not exist):

```powershell
node 'Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r267/VerifyMaster.cjs' 'Roblox/Battlegrounds/Starshard Battlegrounds/Code' "$env:TEMP/codex-r263-r264/movement-final" "$env:TEMP/codex-r267-master-f579744"
```

The second path is retained prior R263 evidence, not a new branch snapshot. After identity passes, regenerate Rojo sourcemap and Blink in the scratch copy, copy `r263/Review.luau` to `tests/runtime/review-r263.luau` there, then run it with pinned Lune. No build/merge/publish is involved.
