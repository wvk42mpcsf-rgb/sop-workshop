---
tags: [roblox, starshard, code, ui]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
---
# UI polish drop

Author: Lead Dev's Codex, 2026-10-22. Proposal against 28dd3dc, not runtime integration.

- UI Polish Spec.md: visual tokens, picker rendering, menu motion, optional arrival cinematic/3D sign, camera ownership, aura/ambient budgets and acceptance checks.
- src/client/UI/Polish.sketch.luau: unregistered helper sketch for cancellable menu scale and one disposable preview camera/rig. Caller must supply a sanitized HeroLook-applied rig, enforce modal ownership, and call destroy on close/replacement/teardown. Do not mount on a wrapper that already has a UIScale. No entry camera writer or new aura module.

No network schemas, accounts, assets or gameplay code changed. No executable Luau/Lune/Studio validation available here. CRD must format/typecheck, integrate and run the checks; camera ride stays disabled until its shared lease/protection contract is resolved. See [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-ui-polish/UI Polish Spec]].

## Claude addition (2026-10-22)
- Claude Notes.md: Claude's notes-only review of the spec and sketch against 28dd3dc (Claude, ~10:40 PM local). Two reds: the spec leaves out the picker's world showcase stage, and `Polish.menu` flashes a hidden panel when it's closed (a fix snippet is included).
