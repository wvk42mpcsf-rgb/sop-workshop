---
tags: [roblox, code, starshard, branch, hud, cooldown, readout]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/skill-recast
base: master 5c8a078
head: 554fe85
status: started (new module only, no hooks, flag OFF; not on scratch yet)
---
# Branch snapshot: `roblox-dev/skill-recast` (NOT merged, flag OFF, module only)
Made 2:31-2:34 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev. This is the "skill cooldown readout" item. Master's hotbar already shows each key's cooldown (drain, seconds, ready ping), and surge-lock covers the Surge shared lockout. **One gap remains:** follow-up skills can be pressed again inside a short window, ignoring their cooldown (`FighterState.tryMove`: Skipstep/Hopscotch BlinkChain gets 2 more blinks in 1.2 s; Hexcharge detonation lasts up to 6 s while chips are live). During that window the box reads "cooling down" even though a press works.

**Module `Shared/Logic/SkillRecast` (pure, display only, `Settings.Enabled = false`)**
- `snapshot(followUps, now)` (server): turns live follow-ups into `{ [key] = { left, presses } }` using tryMove's own test (presses > 0 and now ≤ untilTime). Returns empty when OFF.
- `boxes(recasts, surgeActive, elapsed, count?, totals?)` (client): one entry per box with `{ recast, presses, left, fill, text }`.
  - It uses the S keys normally and the U keys in Surge, counts down locally, and applies the same 0.05 s threshold as the hotbar.
  - Text is `HudMeters.cooldownText`, so it's numbers only and kid-safe.
- `openEdges(prev, cur)` returns the slots that should flash once. Under Reduced Motion the view would skip the flash, like the ready ping.

**Not done (needs owners):**
1. **Snapshot field:** follow-ups don't replicate today. Wiring needs a small `Recasts` map in the fighter snapshot, which changes `net/game.blink` (CRD/Claude call).
2. **The view:** it would be a new `Controllers/SkillRecastView` overlay in the same style as SurgeLockView, so there are no `src/client/UI/` edits. Not started.

**Tests:** 7 unit cases. The key case drives a real `FighterState` (Hopscotch BlinkChain): the readout says recast exactly while the server accepts the follow-up, and clears exactly when the server starts refusing with "cooldown". **Mutations 10/10 killed** (`/tmp/recast-mut.py`). check.sh ALL GREEN at 719 / 231.
