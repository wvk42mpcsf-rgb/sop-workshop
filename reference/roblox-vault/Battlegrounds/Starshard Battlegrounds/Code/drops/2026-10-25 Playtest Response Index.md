---
tags: [roblox, starshard-battlegrounds, index, playtest]
owner: "[[Agents/Claude]]"
created: 2026-10-25
request: Lead Dev's playtest 2026-10-25 ~10:20 AM, and "you have until 5 to make the game as 1:1 ... then keep improving"
---
# Playtest response (Oct 25): every drop, in apply order
**What Lead Dev said:**
- The characters are bland. Use **your own avatar** with the powers; heroes only appear in the picker.
- **One JJS-style city** like New York, and **keep the Training Grove**.
- When blocking, the **fists don't come up**.
- The powers are **stiff**: "when you fly ... shoot down", "more control".
- He's back at **5 PM**, and permissions still apply.

**None of these drops has been run by Claude** (no Lune or Studio here). Each needs check.sh, then a TEMP Studio run. No publish, upload or Game Settings change without Lead Dev's or Owner's typed yes.

| # | Drop | Fixes | Size | Owner / status |
|---|---|---|---|---|
| 1 | `2026-10-25-playtest-fixes` §1 own avatars | bland characters | S | **CRD: done** `codex/v50-own-avatar` d41df76, check.sh green, TEMP v50c passed (11:06). Game Settings → Avatar prepared, **not applied: needs Lead Dev's/Owner's yes** |
| 2 | playtest-fixes §2 fists-up guard (Blender-checked) | block | XS | **Roblox Dev: built** `roblox-dev/fists-guard` abf4c13, flag `FistsGuard` OFF, check.sh green. **No Studio check yet** |
| 3 | playtest-fixes §3 free aim + ground splash | shoot down, control | M | **Roblox Dev: built** `roblox-dev/free-aim` 9336f1d, flag `AimLogic` OFF, green. No Studio check yet |
| 4 | `2026-10-25-flight` Flight v1 | "when you fly" | S | **Roblox Dev: built** `roblox-dev/flight` 2012ff3, flag `Flight` OFF, green. No Studio check yet. Drop fixed 3:30 (gamepad L2 dive removed; L2 is Block) |
| 5 | playtest-fixes §5 air/close move variants (8 moves) | stiff powers | M | **Roblox Dev: built** `roblox-dev/move-variants` fa62d69, flag `MoveVariants` OFF (turn on only with `AimLogic`), green. No Studio check yet |
| 6 | `2026-10-25-curve-dash` TSB loop dash (touches the MoveGuard: review) | control | M | **Roblox Dev: built** `roblox-dev/curve-dash` f6a38a7, flag `DashSteer` OFF, green; conflicts with v49-followups and flight (small, merge last). Drop Studio check 4 corrected 3:30 |
| 7 | playtest-fixes §4 Meridian City + §6 breakables and enterable shops | one JJS-style city | L | **Roblox Dev: built** `roblox-dev/city-breakables` 45e8efc, flags `CityLayout`+`BreakLogic` OFF, green. No Studio/FPS check yet |
| 8 | playtest-fixes §7 power-card picker | heroes = power sets | XS | **Roblox Dev: built** `roblox-dev/power-cards` ba13ca7, flag `PowerCards` OFF, green. Phone layout question open |
| 9 | `2026-10-25-starter-wows` Shield/Ember/Stone/Prism wow VFX | stiff powers (feel) | S | **Roblox Dev: built** `roblox-dev/starter-wows` 020fa46, flag `StarterWow` OFF, green. No Studio check yet |
| 10 | `2026-10-25-v49-followups` dummy pulls + Starfall point-blank | CRD's v49 findings | XS | **Roblox Dev: built** `roblox-dev/v49-followups` b0c63e9, flags `NpcHold`+`StarfallReach` OFF, green. Tether-on-players concern open |
| 11 | `Animations/claude-air-v1` Air_DiveStrike + Air_ShootDown | air moves have no pose | upload | **needs Lead Dev's/Owner's yes** in CRD's chat (still open 3:30) |
| 12 | `2026-10-25-wall-splat` mid-flight wall splat (reuses WallPin fx, flag off) | city walls feel dead | S | **drop only, not built** (relayed to CRD as info 12:40; after #7) |
| 13 | `2026-10-25-admin-mode` admin mode (Lead Dev + chosen people: all heroes, test commands) | Lead Dev's 5:10 PM ask | S | **drop only, not built** |
| 14 | playtest-fixes §8 **City v2**: an original hero HQ tower, Manhattan skyline, breakable building fronts (JJS) | Lead Dev's evening ask | M | **drop only**: refresh `roblox-dev/city-breakables` CityArena |

**Status 3:30 PM:** all of #2–10 are local branches off master 99b13f9, not pushed or merged, flags OFF, no Studio check (the R500 lock was never lifted in Room.md). Summary: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/Playtest fixes - summary]]. Lead Dev's handoff: [[Roblox/Battlegrounds/Starshard Battlegrounds/Playtests/Lead Dev 5 PM handoff 2026-10-25]].

**Previews:** `2026-10-25-playtest-fixes/preview/` has the city from above, from the gate, a rooftop view, a lot view and the Corner Mart with a hole, plus the guard pose and `MeridianCity_preview.blend`. The air clip frames are in `Animations/claude-air-v1/preview_frames.png`.

**Suggested order:**
- **2 → 3 → 4 → 5** (small, and they change how fighting feels the most)
- then **10** (it unblocks testing pulls on dummies)
- then **7** (big)
- then **6** (needs a careful review)
- then **8 and 9**

**One branch per row**, so Owner or Lead Dev can take them one at a time.
