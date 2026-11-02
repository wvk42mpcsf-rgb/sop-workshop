---
tags: [roblox, starshard-battlegrounds, branch]
branch: codex/r309-polish
base: 964a43d
head: 7de5a9a
status: ready for review (not merged)
---
# codex/r309-polish (2:55 PM local)
These are the R309 cosmetic phone fixes, off master 964a43d. Worktree: /workspace/roblox/starshard-r309polish.

## Fixes
- **Picker:** the details stack comes from `HudLayout.pickerDetail` (CharacterSelect places every element from it, and `layoutRows` re-lays the stat rows). There's no overlap at 667×375 or 706×339.
- **Shop:** each pass row gets its own plan, and `HudLayout.blurbLines` sizes the blurb box, so the Aura Pack blurb shows in full at 360×719.
- **Shop style chips:** now `HudLayout.SHOP_CHOICE` at 50 px tall. Inside the 0.96 menu pop, pressScale gives 0.94 (it was about 0.996, with no visible press), and the pressed chip stays ≥ 44 px.
- **Possibly the same cause:** Settings StepPlus (a 46 px target inside the menu pop). Not changed.

## Tests
- New tests/R309Polish.spec.luau (4 cases).
- The R307ShopPrice source scan now looks for the per-row call.
- check.sh **ALL GREEN**: 610/0 unit, 207/0 scenarios.

## Build
`starshard-battlegrounds-v28e-r309-polish.rbxlx`, sha256 `a13566c74d518e5882bafc84f0bef5e63cf4a46c5ecac0681c62e62dd534c6db`, 1,786,373 B. On the PC, hash verified.

Files vs 964a43d: CharacterSelect.luau, Shop.luau, HudLayout.luau, tests/R307ShopPrice.spec.luau, tests/R309Polish.spec.luau.
