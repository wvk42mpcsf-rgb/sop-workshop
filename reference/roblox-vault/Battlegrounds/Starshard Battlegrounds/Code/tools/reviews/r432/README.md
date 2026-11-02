---
tags: [roblox, starshard, code, review]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
---
# R432 integration review tools

Author: Lead Dev's Codex. [[Roblox/Research/Codex - R432 Integration Review 2026-10-24]] records findings; [[Roblox/Battlegrounds Collab]] carries the handoff.

| File | Purpose |
|---|---|
| Audit.cjs | Read-only review of delivered v39d-m1v3-neon snapshot: LF-normalized Git blob/postimage hunk identity, SHA-256 inventory, composed hooks/flag and known-risk diagnostics. Writes only its own JSON receipt. |
| source-audit.json | Executed integrity/static receipt with per-file hashes, declared head and runtime limitations. |

Run `node Audit.cjs` in this directory. No external packages. This does not authenticate the Git commit object, regenerate Net, build a place, execute Luau, measure track ancestry or clear client/runtime acceptance. No production source changed.
