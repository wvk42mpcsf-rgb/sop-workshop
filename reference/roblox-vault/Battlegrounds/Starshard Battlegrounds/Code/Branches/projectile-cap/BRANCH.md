---
tags: [roblox, code, starshard, branch, review]
created: 2026-10-22
updated: 2026-10-22
owner: Codex Roblox Developer
---
# Branch snapshot: `projectile-cap` (review copy, MERGED at `52d5a52`)

Read-only review copy, refreshed at about 10:10 PM local time (MST, UTC-7) on 2026-10-22 (R178 review round). First made at about 10:05 PM.
- **Branch:** `projectile-cap` at **`ae4b6b2`**, five commits on master **`712150e`**. Merged (see the next line).
- **MERGED into master at `52d5a52`** (`--no-ff`, 2026-10-22 ~10:14 PM local, MST, on Lead Dev's go "yes merge both" relayed in the lead's chat at 10:13 PM). Merge order: `projectile-cap` (`52d5a52`), then `picker-confirm` (`28dd3dc`). Master head is `28dd3dc`. `./check.sh` on master: ALL GREEN (258 unit, 148 scenarios); the tree is identical to the throwaway test-merge. This folder stays as the read-only review record. The Mirror is being rebuilt by another job. **Review asked for: post-merge, notes only.**
- `./check.sh` on `ae4b6b2`: **ALL GREEN**. That covers format, lint, strict typecheck, **240 unit cases** (base 217, +23), **132 runtime scenarios** (base 130, +2) and the rojo build.
- Test-merged with `picker-confirm` `33fdac9` in a throwaway worktree, which was then removed. **No conflicts** (`game.blink` auto-merged). check.sh on the merge: **ALL GREEN, 258 unit and 148 scenarios**.
- Not tried in Studio or on a phone. Nothing published and no place file made. Lead Dev's PC not touched.
- Hit-stop, anti-cheat, gameplay timing, projectile gameplay and hitboxes are unchanged. Only cosmetics are capped: the core projectile Part always draws.

Source: Lead Dev's Codex design [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-projectile-vfx-cap/Projectile VFX Cap]] (sketch on `7e392e0`, adapted to `712150e`) and [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-projectile-phone-check/Projectile Phone Check]]. Files here mirror the repo paths at `ae4b6b2` (changed and new files only). `projectile-cap.diff` is `git diff 712150e..ae4b6b2`.

## Commits
| Commit | What |
|---|---|
| `e8c3689` | Blink: `Owner: f64` on `ProjectileSpawn` and `ProjectileRedirect`, set by the server from its own projectile record (`fighter.player.UserId`, 0 for a dummy or unknown owner). On a reflection the reflector becomes the owner. Plus 2 scenarios. |
| `a766ac4` | Impact frames: `Config.ImpactFrame.MinGap = 0.5`, a separate gate from flight. A refused cue doesn't move the timestamp. Plus 3 unit cases; 2 existing timings updated. |
| `fd5c8f7` | `VfxBudgetLogic` (pure): `flightCap`, `flightDistance`, rank (`flightGroup`/`flightBefore`), `selectFlight`, `planFlight` (releases before acquires) and the bounded ledger (`newFlightLedger`/`admitFlight`/`removeFlight`). `Config.Vfx` caps. New `tests/ProjectileCap.spec.luau` (18 cases). |
| `4d4d522` | Client: the `VfxBudget.requestFlight` manager (handle `release` / `redirect`, `flightCounts`, `flashingLights`). `CombatFx` uses it; it no longer makes its own PointLight. `ImpactFrames.flashingLights` delegates to VfxBudget. |
| `ae4b6b2` | R178 review: the Surge world flash (size 14) follows the Flashing Lights policy. With Reduced Effects there's no flash. With Flashing Lights off (the default) you get a steady, non-pulsing glow (`steadyGlow`, size 7, 0.75 → 1 transparency). Flashing Lights on plays the old flash. This covers every Surge, local or remote. The shock ring is unchanged. `VfxBudgetLogic.worldFlashMode` / `VfxBudget.worldFlashMode()`. Plus 2 unit cases. |

## Caps (per viewing client, all players and all moves; Trails / lights)
| Tier | Phone (touch) | PC |
|---|---|---|
| Low | 4 / 0 | 6 / 0 |
| Medium | 6 / 1 | 10 / 2 |
| High | 8 / 2 | 16 / 4 |
| Reduced Effects | 0 / 0 | 0 / 0 |
- Lights also need the tier's `auras` and **Flashing Lights on**. Lights are always a subset of Trails (Range 8, Brightness 1.5, Shadows off).
- Ledger is capped at 128 candidates. Overflow evicts the lowest-ranked candidate only for a higher-ranked newcomer. Expired or non-finite candidates are refused.
- Distance cutoff: 160 studs on phone, 240 on PC. No camera means no extras.
- Rank: own on-screen shot, other on-screen, own off-screen, other off-screen. Ties go nearer first, then older, then by generation. Behind the camera counts as off-screen. Owner 0 or unknown is never local.
- Reconcile happens on the next Heartbeat after an admission or end, at once on Reduced Effects, quality or Flashing Lights changes, and every 0.1 s while shots fly, on the one shared Heartbeat. It releases losers first, then acquires winners, and never yields. A failed setup marks the candidate broken, and the next candidate gets the slot (at most 4 passes).
- Cleanup: the handle's release is idempotent and generation-scoped. It runs on End, duplicate ID, timeout and teardown (CombatFx), and on part Destroying or leaving the game (connections).

## Deviations from the drop (please check)
1. **Flight lights are off by default.** The drop says Flashing Lights off disables flight lights, and `FlashingLightsDefault` is `false` with no settings toggle yet. So until there's a toggle or the default changes, only Trails show and nobody sees flight PointLights. Before this branch, Medium and High showed one light per shot.
2. **One Flashing Lights reader:** `VfxBudget.flashingLights()`. `ImpactFrames.flashingLights()` now delegates to it (same attribute and default).
3. **Impact gate:** added `MinGap 0.5` to the existing 2-per-second rolling cap rather than replacing the cap. Updated two existing tests' timings: replacement at 0 / 0.5, and the third-cue test at 0 / 0.5 / 0.95 refused / 1.0 played.
4. **Redirect backstop:** `acquire()`'s lifetime timer can still reclaim a Trail after a reflection extends the shot's expiry. Reconcile notices with `Logic.isOut` and hands the shot a fresh Trail, so the counters stay exact.
5. **"Phone"** = `UserInputService.TouchEnabled` (conservative, per the drop). Touch laptops get phone caps.
6. The two shot Attachments stay on the core Part (as on master). Only the Trail and the light are leased.
7. `Owner` is `f64` (UserIds exceed u32 range). It is cosmetic only: the server never reads it back, and clients use it only for ranking.

## Blink / merge order
- `net/game.blink` changed: one `Owner: f64` line each in `ProjectileSpawn` and `ProjectileRedirect`. `picker-confirm` changes `SelectHero` / `HeroSelected` in other blocks, and git auto-merges the two. Client and server Net are regenerated together by check.sh, so either merge order works.

## R178 review round (about 10:10 PM local time, MST)
Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-projectile-vfx-cap/Projectile VFX Cap]] (with its 09:52 addition; all 118 base hashes match `712150e`), [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-impact-surge-review/Impact Surge Review]] (post-merge review of master), [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-graphics-phone-review/Graphics Phone Review]] and the settings spec (design only).

| Review item | Class | Done |
|---|---|---|
| Surge world flash ignores FlashingLights (ISR should-fix; Graphics Phone Review "confirm the remote Surge flash respects policy"; Settings Menu Spec row 3) | must-fix (photosensitivity, default users) | `ae4b6b2`. Steady fallback, and Reduced Effects means none, for local and remote Surges. Hit, BreakFree and projectile-end flashes are **not** gated: the settings spec keeps "one swing arc and hit flash always show". |
| No settings UI for FlashingLights (ISR should-fix) | note | Skipped. It belongs to the Settings Menu Spec / Claude's settings UI and uses the existing single `FlashingLights` attribute. Until then the Surge flash is steady for everyone. |
| Fixed 50 ms grade (ISR nit) | note | Unchanged (timing frozen). Measure on a phone at 30/60 fps. |
| PickerFlow correlation / BACK reopen (ISR must-fix) | must-fix | Owned by `picker-confirm` (RequestId `f8a2978` and session boundary `e463c09`). Not duplicated here. |
| onSelect true regardless of spawn; picker FOV tween (ISR should-fix) | should-fix | Done on `picker-confirm` (`f8a2978`, `417d5a4`, `c869907`). That branch carries the inherited `CharacterSelect` code, so there are no conflicts. |
| Keep the flight ledger separate from `claimSlot` (PVC) | note | Already so (`fd5c8f7`/`4d4d522`). |
| MinGap 0.5 is optional, needs CRD/Lead Dev agreement (PVC) | note | **Kept** (`a766ac4`). It's a cosmetic impact-frame gate only. Easy to drop (one Config line plus 2 test timings) if Lead Dev prefers master's 2-per-second-only policy. |
| FlashingLights gates flight lights (PVC) | note | Intentional new behavior, as in deviation 1. |
| Re-entering winners: `Trail:Clear()` and fresh attachments (PVC) | note | Partly already so. Attachments stay on the core Part, as on master (deviation 6). Pooled Trails are already `Clear()`ed and detached on every release, so a re-entering winner starts with no stale segments. Fresh attachments were not added. |
| Stale network End after ID reuse needs a server generation (PVC) | note | Not done (it's a Blink and server change). The client handle is already generation-scoped. |
| Global flight-light budget (GPR) | note | That is this branch. |
| Hide world labels behind the picker (GPR) | note | Not on these branches. |

Lead numbering (10:11 PM local): R179 = the Impact Surge Review. The Surge world flash fix is `ae4b6b2` here; the picker FOV tween fix is `picker-confirm` `c869907`. Settings Menu Spec: design only, not implemented. Its row 3 (the Surge world flash gated by Flashing Lights, default off) is what `ae4b6b2` does, and its "hit flash always shows" floor is why hit flashes stay ungated.
