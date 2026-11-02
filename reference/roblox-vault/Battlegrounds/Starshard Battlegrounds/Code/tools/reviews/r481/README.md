---
tags: [roblox, starshard, codex, code, audit]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
---
# R481 avatar-v3 static audit

Written by Lead Dev's Codex, 2026-10-24, adapted from Codex's `../r464/audit.cjs` without changing that earlier audit.

- `audit.cjs`: parses literal Luau tables without executing them; checks 15 hero schemas and palettes against v2; checks 17 Mirror dependencies against the master MANIFEST; inventories gear/neon/transparency and the existing renderer's planned R15/R6 caps. Skips the explicitly optional SteelSafePalette table.
- `audit-result.json`: recorded output, 15 heroes /337 parts /30 R15-lit candidates /0 errors. R6 planning demotes Ember and Prism to two neon pieces each. This result assumes all declared anchors can be built; actual rig material/part counts require Studio.

Run from any directory: `node <path-to-this-folder>/audit.cjs`. The script writes only its own audit-result.json. Node execution and syntax check passed; no Luau/Studio or performance test. See [[Roblox/Research/Codex - R481 Promotion and Avatar V3 Review 2026-10-24]].
