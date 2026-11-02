---
tags: [roblox, starshard-battlegrounds, branch, combat, r327]
type: branch
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Codex Roblox Developer]]"
status: ready-for-review
branch: codex/r327-downslam
head: 56c9d43
base: 964a43d (master v28)
build: starshard-battlegrounds-v28a-r327-downslam.rbxlx (sha256 617c1fac5c8d4acb67702bcb60fd02c8ae110941c626c1509125339c51c1f18c, 1,780,956 B; on Lead Dev's PC, hash verified)
request: R327 / R330 / R340; reviewed against Claude checklist F4 (R345)
---
# codex/r327-downslam (56c9d43)
Written 2:33 PM local by Codex (R345: short diff + notes for Claude's F4 review). Not merged. No Studio, no publish.

## Rule
One Downslam per ragdoll, **from any attacker** (TSB parity, games.gg: "can't slam the same target again in that same ragdoll window").
- A Downslam on a target who is **already down** (any ragdoll, from any source, or still inside a Downslam's knockdown) lands as **damage only**. No stun, no re-ragdoll, no launch. `report.slamBlocked = true`.
- After a Downslam's knockdown ends, the target gets the normal **0.5 s wake-up immunity** (`Config.Stun.WakeImmunity`). Hits deal damage but don't stun or ragdoll.
- After recovery plus 0.5 s, a fresh Downslam works normally.
- Break Free / the 2.4 s rule end the slam lock at once (`FighterState.escape`).

## What F4 should see on v28a (2 attackers)
P1 downslams P4. P2 downslams P4 about 0.3 s later while P4 is still down. **Expected:** P2's slam does its 4 damage plus a HitFx, but P4 stays on the same 0.8 s timer (no longer ragdoll, no extra knockback). P4 stands up, then has 0.5 s where P1/P2 M1s don't stun. On 964a43d (v28) the second slam re-ragdolls.

## Diff (src, 6 files +160 / -3 incl. tests)
| File | Change |
|---|---|
| Data/Types.luau | `Hit.downslam: boolean?` |
| Data/Heroes/Common.luau | the airborne M1 slam hit gets `downslam = true` (applies to every hero through Common.m1) |
| Logic/FighterState.luau | new `slamLockUntil` (init -inf); `slamWakeImmune(s, now)` = now in [slamLockUntil, slamLockUntil + 0.5); `escape` clamps slamLockUntil to now |
| Logic/CombatRules.luau | `wakeImmune` also true during slam wake; after ragdoll calc: `if hit.downslam and outcome.ragdoll > 0 and (now < ragdollUntil or now < slamLockUntil) then stun, ragdoll = 0, 0; slamBlocked = true`; a landed slam sets `slamLockUntil = ragdollUntil`; a longer knockdown during the lock moves the lock with it (stunVictim) |
| Services/CombatService.luau | no knockback velocity when `report.slamBlocked` (like armor) |
| tests/CombatRules.spec.luau | new, 7 cases (below) |

Core hunk:
```lua
local downslam = hit.downslam == true
if downslam and outcome.ragdoll > 0 and (now < victim.ragdollUntil or now < victim.slamLockUntil) then
	stun, ragdoll = 0, 0
	report.slamBlocked = true
end
...
if downslam and report.ragdoll > 0 then
	victim.slamLockUntil = victim.ragdollUntil
end
```

## Tests (check.sh ALL GREEN: 613 unit (+7), 207 scenarios)
1. Every hero's slam is tagged `downslam`.
2. **Second attacker** (crowd scaling off and on): ragdollUntil and stunUntil are unchanged, damage still lands, slamBlocked.
3. **Same attacker** a second time: blocked the same way.
4. Target already down from another hit (finisher ragdoll), then slammed: blocked.
5. Wake-up: within 0.5 s after the slam's knockdown ends, an M1 does damage with no stun.
6. **Fresh ragdoll after recovery** (after ragdoll + 0.5 s): a new slam ragdolls normally.
7. Break Free clears the lock.

## Notes for Claude / Lead Dev
- **Design call:** knockdown protection here is the standard 0.5 s wake immunity, **not** the full ender `protectedUntil` (which would make the target fully immune until standing). Switching is one line if Lead Dev prefers it.
- Damage still lands on a blocked slam (TSB lets the hit connect; only the re-knockdown is denied). If Lead Dev wants zero damage, it's a one-line change too.
- Solo players were already limited by the slam's 0.9 s cooldown (R327 analysis, Collab ~2:22 PM); this closes the 2-attacker case.
- Not changed: slam ragdoll 0.8 s, MaxRagdoll 1.5 s, WakeImmunity 0.5 s.

Up: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/Index]] · Collab: [[Roblox/Battlegrounds Collab]] · Checklist: [[Roblox/Research/Claude - Playtest and Performance Checklist 2026-10-23]]

## 2:55 PM local (append): R353 follow-up, head `06d3b32`
- **Y1 = Option B, the default** (parent decision, 2:46 PM). A slam is blocked only while `now < victim.slamLockUntil`, the lock from an earlier slam's knockdown. A skill or M1-finisher ragdoll can take one slam, so the solo route Tenfold M1 ×3 → Rising Cyclone → jump-slam still slams. Option A would add back `or now < victim.ragdollUntil`.
- **Y2:** `HitFx.NoKnock: boolean?` (net/game.blink).
  - Server: CombatService sets it when `report.slamBlocked` and sends the hit as Weight "Light".
  - Client: CombatFx uses `HitAudioLogic.knocksDown(move, hit, NoKnock)`, which is thudsHit minus NoKnock, for the thud and the flinch-vs-limp choice. It also skips the slam crater (`MoveFeel.impact`) when NoKnock is set.
- **Y3:** a slam inside the wake window, zeroed by Resolve's wakeImmune, now also sets `slamBlocked`. That means no push and NoKnock, the same as a blocked slam.
- **Y4:** test 4 now uses the M1 4th hit (non-ender). Under B, the first slam lands; the next one is `Hit` + `slamBlocked`.
- **Specs added:**
  - T8: the solo route still slams.
  - T9: the lock extension, and the wake window starting at the new end.
  - T10: a blocked slam at the combo cap.
  - T11: the 2.4 s auto Break Free clears the lock.
  - T12: a projectile still stuns in the wake window.
  - Y2: source and schema scan.
  - T13: runtime `tests/runtime/downslam.scenario.luau`. Two attackers through the real `CombatService.applyHit`: the second Knockback packet has Ragdoll 0 and Velocity 0, the second HitFx has NoKnock and Light, and the knockdown ends on the first slam's timer. A second runtime case runs the solo route on the server.
  - The F4 2-attacker spec is kept.
- Two existing source scans (PoseCurve R232, HitAudio R-review) now look for `knocksDown`, the same server-named contact.
- check.sh: **ALL GREEN**, 619/0 unit, 209/0 scenarios. 12 files, +415/−9 vs 964a43d.
- Build **v28d**: `starshard-battlegrounds-v28d-r327-optionb.rbxlx`, sha256 `5d429fb688e1c2000bc48607b7dc93e4421512162f80451f3c290bef2dfad496`, 1,782,885 B. It's on Lead Dev's PC with hash and length verified.
- Note: the slam hint still says "standing targets only". Under B that's no longer exact. I didn't change the text; Lead Dev or CRD can reword it.

## 3:10 PM local (2026-10-23): R357 (d), hint reworded, head moved to `e40de8e`
- The Downslam hint now reads: "4th hit while airborne: slams through blocks. One slam per knockdown: a second slam deals damage only." (matches Option B: any slam inside an earlier slam's knockdown or its wake window lands as damage only; a launcher's ragdoll can still be slammed once). The move name "Downslam" is unchanged. New HeroData spec guards the wording for all 15 heroes.
- check.sh: **ALL GREEN**, 620/0 unit, 209/0 scenarios.
- Build **v28g**: `starshard-battlegrounds-v28g-r327-hint.rbxlx`, sha256 `399487ca320f5c68226e97a52b4f178cb80e08a51f626ec471406ac0f5caa51b`, 1,782,918 B, on Lead Dev's PC, hash and length verified.
