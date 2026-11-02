# v42-r472-aju (codex/v42-r472-aju)

- **Branch:** `codex/v42-r472-aju`, off `4c79e90` (the v42a combined merge). **Head:** `f1f8117`. Local only: not pushed, not merged.
- **What:** Lead Dev's Codex R472 drop (`Code/drops/2026-10-24-r472-gap-closure`) ported onto the exact pristine generated server Net:
  - `AjuRagdoll.luau` adapter plus a 6-line hook in `Ragdoll.luau`. On AnimationConstraint rigs it releases the non-root constraints during ragdoll and restores them after.
  - Flags `NetAtomic=false` and `AjuRagdoll=false` in Config.
  - `tools/r472/prepare.cjs` and `apply-atomic.cjs`: a build-time atomic-decoder postprocess with a refuse-unless-exact-SHA guard.
  - The acceptance doc and a camera window tool.
- **Hashes:**
  - Pristine server Net `d4f2a702538d9675f721469af31eb5815e6969ce120bdbcd4153f0d6c65ecbf6`
  - Atomic output `a47f57f711f584090efb9afe97620a1c4ea3bb346feb07e9d40fdff61bab2932` (10 dispatches, ids 0–7, 9, 10)
  - Client Net `dea0f8cbce33274acaa7f3c3558f1a6191a1940e907d861b4f9aee1f5891497c` (unchanged)
- **check.sh:** ALL GREEN, 789 tests passed, 0 failed; 251 scenarios (`/workspace/launch/v42/check-v42-r472.log`).
- **Acceptance kit (Studio, TEMP places, 2026-10-24):** see `Roblox/Battlegrounds/Collab.md` and the Codex Roblox Developer conversation note. In short: atomic ON rejects all 16 malformed rows with 0 server errors; the AJU adapter releases 12 of 12 joints during ragdoll and restores them. Both flags stay **OFF**.
