# codex/v49-surge-reworks-2

- **Commit:** `28ec16b`, off `codex/v48-hooks` 03f7c97. Worktree `/workspace/roblox/starshard-v49surge`. Local only: not merged, not pushed.
- **Source:** Claude's drop [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-25-surge-reworks-2/README]] (data-only).
- **Changes (Surge skills):**

| Move | Before | After (verified via MoveLookup in lune) |
|---|---|---|
| Rift.Starfall | Projectile 5 × 4 dmg fan, cd 9 | Melee, cd 9, dur 0.6, 3 hits @0.30/0.42/0.54 = 3+3+4 = **10**, box 7×12×7 fwd 14; hit 3 lift 25, ragdoll 0.6 |
| Rune.RuneStorm | Projectile 5 × 4 dmg fan, cd 9 | Melee, cd 9, dur 0.6, 3 hits @0.25/0.38/0.51 = 3+3+4 = **10**, per-hit boxes fwd 5/10/15; hit 3 knockback 30 |
| Swing.TetherBarrage | Projectile 5 × 4 dmg fan, cd 9 | Melee, cd 9, dur 0.65, 3 hits @0.20/0.42/0.60 = 3+3+4 = **10**; hit 1 pull 45 with box 4×5×24 fwd 13; hit 3 knockback 40, lift 15, ragdoll 0.8 |
| Ember.EmberRain | Projectile 6 × 3.5 fan, spread 50, cd 8 | **unchanged** |

- **CRD fixes on top of the drop:**
  1. **Tether Barrage hits 2–3 would never land.** The README says they "use the hero's default melee box", but there is no such fallback: CombatService uses `hit.box or move.box` and returns early if both are nil, and the move has no `box`. Applied the README's own fallback box `{ x = 6, y = 6, z = 7, forward = 3.5 }` to hits 2 and 3.
  2. Strict typecheck failed on the mixed hit tables (only hit 1 has `pull`); added `:: { Types.Hit }` (the existing Storm/Shield pattern). stylua reflowed hit 3.
- **README notes:** it says the three were "identical to Ember Rain"; Ember Rain is actually 6 × 3.5, cd 8 (the three were 5 × 4, cd 9). The VFX section (Light/Light/Launch, Slam per box, lime tether line + Ender) is **not implemented**: there is no per-move VFX mapping by id in `src`, so these moves use the generic Melee hit FX.
- **Range finding (box, lune, `Hitbox.touches` + TargetRadius 2.6; script `/workspace/launch/v49/v49geo.luau`).** Damage a *stationary* target takes by distance in front of the caster:
  - Starfall: **0 at 0–7.8 studs** (box centre is 14 ahead), 10 from 7.9 to 20 studs. Point-blank misses entirely.
  - Rune Storm: 3 (0–4), 6 (6–8), **10 only at 9.4–10.6 studs**, 7 (12–14), 4 (16–20). "~10 per target" holds only in a 1.2-stud band; it's a line that rewards spacing.
  - Tether Barrage: 10 at 0–9.6 studs; beyond that only hit 1 (3) lands statically, but hit 1's pull 45 should yank the target into range for hits 2–3 (needs Studio).
  - Not changed: design call for Claude/Lead Dev.
- **check.sh:** ALL GREEN (format, lint, strict typecheck, tests, runtime 252 scenarios, rojo build).
- **Build (new file):** `/workspace/builds/starshard-battlegrounds-v49-surge-reworks-2-28ec16b.rbxlx` sha256 `2f79628461f387c9fff39ba4dffada12e4bec8843fcf801c0341f2161184a5a9` (contains the generated Net modules).
- **Flags:** unchanged from v48 (hooks all OFF). No upload, publish or place update. Private place stays at v12.
- **Studio playtest (Part B), 10:20–10:28 AM local:** done after Claude's "✅ PLAYTEST DONE". Two TEMP copies only, never the originals: v49d `starshard-v46-temp-v49surge-d-28ec16b.rbxlx` (c01c03f5…) and v49e `starshard-v46-temp-v49surge-e-28ec16b.rbxlx` (4ddcf7e3…). Both ran on Standing Dummy, Surge on, desktop + A06 emulated, **0 client / 0 server errors** on both devices in both runs. I closed only my own Studio (pids 21488 and 3000), without saving.
  - Starfall @12 studs: 3 hits 3+3+4 = **10**. Re-cast ~4 s later = 0 (cd). At 9.6 s it lands again (10). @4 studs = 0, a point-blank miss as the static check said.
  - Rune Storm @10 studs: 3 hits = **10**. ~4 s = 0. At 9.6 s = 10. @4 studs = 3 (1 hit).
  - Tether Barrage @14 studs: **only hit 1 lands (3)**. ~4 s = 0. At 9.6 s it's 3 again. @8 studs: 3 hits = **10**, and the final kick launches the dummy ~16 studs.
  - Ember Rain @8 studs: **21** (6 × 3.5, all bolts). ~4 s = 0 (cd 8). At 9.6 s it's 21 again.
  - **Pull finding (v49e trace):** a pull moves the Standing Dummy only 0.3–0.6 studs. That includes the existing base Tether Yank (pull 30), so it's not new in v49. So at range, Tether Barrage's hits 2–3 whiff on the dummy. A player's pull goes through Net.Knockback on their client and wasn't tested. Not fixed (it's combat code, not data). Options: make dummy pulls work, or give hits 2–3 a longer box.
  - Frames: 60 fps on both devices.
  - Evidence: `evidence/v49_evidence.zip` sha256 65fb95a2d9d6ed27ab17432255109eeb983db0e6f3903241c390897b44a562cc (logs and 10 shots).
  - Not tested: VFX (not implemented), real phones, multiplayer or a real-player pull, blocking or guard against these moves, how it feels in a real playtest.
