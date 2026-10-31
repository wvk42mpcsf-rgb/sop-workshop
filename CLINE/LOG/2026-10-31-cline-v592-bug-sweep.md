# Blessing bug sweep — Cline, v592 (2026-10-31)

Owner asked for a long bug sweep: find real bugs, fix them, report them, and flag anything that
looks wrong but might be intentional. Read-only analysis on live **v591** (= byte-identical to
v588), fixes published as **v592**.

- **Base**: v591 probed by number, downloaded, verified (1,362 scripts / 17 rigs / 544 textured /
  110 in rigs / 9 decals / 20 beams).
- **Published**: **v592**, re-downloaded by number: **byte-identical** to the candidate.
  Universe read back **PRIVATE**.
- **Rollback**: publish v591 again (that is the clean pre-sweep file).

## How the sweep was done (so the next editor can repeat it)

1. `verify-place.luau` on the download (never build on an unverified base).
2. **Attribute-name audit**: every `SetAttribute("X")` vs `GetAttribute("X")` name in the codebase,
   diffed to find names that are read but never written (typos / renamed flags). Most hits were
   place-level attributes set in Studio, so this produced leads, not answers — every lead was read
   by hand before being believed.
3. **Guard matrix** across all 14 ability server scripts: Chronos-freeze flag, `RoundFrozen`,
   `InRound`, `AntiCheat:isSane`, rate limiting, `typeof` validation on remotes.
4. **Cleanup matrix**: `PlayerRemoving` / `Died` / `CharacterRemoving` / round-end hooks per script.
5. **Compile check**: every one of the 1,362 scripts through `@lune/luau` (0 failures before and
   after), so a syntax slip can never reach a publish.
6. Targeted reading of every lead, then only the confirmed ones were fixed.
7. Full source diff base → candidate, and `verify-place` comparison, before publishing.


## Fixed in v592 (3 files, 3 bugs)

### 1. Phantom's name tag gave the invisible player away — `PhantomServer`
`hideChar` made every `BasePart`, `Decal`, `Texture` and `BillboardGui` transparent/disabled, but
the **Humanoid's own name/health text is drawn by the engine**, not by a BillboardGui, so a floating
name stayed over the invisible body. On a phone, at range, that is the whole giveaway.
Fix: save and zero `Humanoid.NameDisplayDistance` / `HealthDisplayDistance` while phased, restore
them in `showChar` (the round-over / death / morph paths all go through `stop` → `showChar`).
Guarded so the repeated `DescendantAdded` re-hide cannot overwrite the saved values.

### 2. Necromancer always said "Can't raise right now!" — `Necromancer` + `KitAbilityHandler`
`necroRaise` returned a bare `false` for three different reasons (no charges, at the 10-skeleton
cap, no ground under him over open sea), so the player never knew which. The dispatcher already
supports reasons (`v60: an ability may say why`).
Fix: the three failure paths return a reason, `doRaise` passes it through, and the existing toast
shows it: *"No skeletons left to raise!"*, *"Too many skeletons out!"*,
*"No ground here to raise from!"*. Cooldown refund behaviour is untouched.

### 3. Seraph's glide ran during Chronos's freeze, and in the lobby — `KitAbilityHandler.doGlide`
The glide loop capped her fall to −2 studs/s for a flat 4 s of wall-clock with no checks: it kept
applying during **Chronos's Temporal Stasis** (the owner's rule is that nothing moves while time is
stopped) and kept running after the round ended or the blessing changed — a visible lobby bug that
also burned the glide's duration while frozen.
Fix: the loop now (a) exits when she leaves the round / loses Seraph / her character is replaced,
and (b) holds — does nothing and does not spend duration — while `ChronosStasis` is set or
`SOPWorldClock.stopped()` is true. The same pattern the rest of the codebase uses.

Nothing else changed: the full diff v591 → v592 is those three scripts plus their pre-edit copies in
`ServerStorage.SOPv592_Removed`. No locked script touched, no player data touched, textures and rigs
unchanged (544 / 110 / 9 / 20 before and after).


## Looked at and NOT a bug (do not "fix" these)

- **Two daily-reward panels.** `HUD.DailyRewardsButton.OpenDailyRewards` still toggles the old
  `HUD.DailyRewards` frame, and `DailyView` binds the same button — but `DailyView` force-resets the
  old frame to `Visible = false` and redirects the click to the new panel. Intentional shim, works.
- **Builderman has almost no Chronos-freeze guards.** The bridge completes in the same frame (parts
  are created instantly), so there is no mid-motion window to freeze; the single gate at press time
  is correct.
- **Most ability servers have no `RoundStateEvent` hook.** They reset on the `InRound` attribute
  instead (Hot Potato, Kangaroo, Phantom …), which is equivalent and fires earlier.
- **`SOPTimeStopUntil` / `ChronosStasis` are never compared to a client clock**, only server-side
  `os.clock()`, so there is no clock-skew bug there.
- **Berserker / Swimmer have no `Died` hook.** Both clean up on `CharacterRemoving`, which fires on
  every respawn; nothing is left anchored.
- **Necromancer charge/skeleton caps** are enforced (`MAX_CHARGES` 8, `MAX_SKELETONS` 10).

## Looks wrong but may be intentional — owner answered 2026-10-31

Owner: **#1, #3, #6 are fine — leave as they are.** **#2 and #4 are the open ones** (no decision
yet). **#5 was Cline's error and is retracted** (see below).

1. **Tank's Belly Flop ignores the Wind Sword parry and the gum bubble**, while Kangaroo's stomp
   respects both. Inconsistent — or a deliberate "Tank is unblockable" identity?
2. **Phoenix frozen mid-dive by Chronos** drops after the thaw with the cooldown spent. It punishes
   the player for the caster's action.
3. **Judas still teleports and spends the cooldown** if the target turns invisible or shielded
   during the coin throw (the stab is then refused). The owner already said "keep it" — recorded
   here only so it is written down.
4. **Hot Potato: if the holder falls in the water mid-round**, the bomb is removed with the holder
   instead of exploding, so the last passer gets no blast credit.
5. ~~"Frozen" rules differ between abilities~~ — **WRONG, retracted 2026-10-31.** Re-read all ten
   ability servers: every press path checks the freeze *before* setting `readyAt`, so pressing Q
   while frozen is free everywhere; and every mid-cast freeze keeps the cooldown everywhere
   (`readyAt` is only cleared on round end / leaving). There is no inconsistency. What differs is
   only what the *ability* loses, not what the *cooldown* costs.
6. **Cooldowns count wall-clock time**, so a 7 s Chronos freeze eats 7 s of a 15–25 s cooldown.
   Fine if intended.

## Cross-model note for Tab — please read

**v590 contains three animation fixes that v591 silently reverted.** v591 was published as an exact
copy of v588 to remove the `Cline Test` blessing, and because a publish replaces the whole file it
also removed the work in v590. Recovered from the downloads:

| Rig script | Slot | v588 / v591 / v592 (live) | v590 (lost) |
|---|---|---|---|
| `KitRigs.Builderman.Animate` | jump | `94418436465379` | `81909492805961` |
| `KitRigs.Builderman.Animate` | fall | `113703513207805` | `119155676006895` |
| `KitRigs.Tank.Animate` | fall | `102537726616400` | `123755281203497` |
| `KitRigs.Web Shooter.Animate` | fall | `136399324983480` | `70865482149042` |

Tab's notes in v590: *"jump+fall arms lowered (jump had a T-pose frame; raised arms pushed the arm
straps up beside the head)"*, Tank *"fall arms lowered further (~55 deg down)"*, Web Shooter
*"(~40 deg down)"*. I have **not** re-applied them — that is a looks change on avatars and needs a
yes. One publish once someone says go; the exact ids are above. Worth a written rule as well:
**rolling back by re-publishing an old version discards everything published in between.**

## Versions, for the record

| Version | What |
|---|---|
| v588 | verified full game (1,362 scripts) |
| v589 | Cline: `Cline Test` test blessing (owner's request) |
| v590 | v589 + Tab's animation ids (above) |
| v591 | exact v588 file again — removes the test blessing (and, unintentionally, v590) |
| **v592** | **this sweep: 3 bug fixes** |

## v593 — the two decisions the owner made (2026-10-31)

Owner picked **(c)** for Phoenix and **(b)** for Hot Potato. Both published in **v593**
(re-downloaded byte-identical, PRIVATE, 1,367 scripts / 17 rigs / 544 textured / 110 in rigs).
Rollback: publish v592. Items **#1, #3, #6 stay as they are** (owner); **#5 retracted** (above).

### Phoenix — dive now resumes after Chronos's freeze (owner: option c)

Was: `still(r)` included `not frozen(char)`, so a freeze mid-cast or mid-dive **aborted** the dive —
Phoenix dropped out of the sky where he froze and the 16 s cooldown was already spent.

Now: `still` no longer tests the freeze. A new `holdFrozen(r)` waits in place while frozen and
returns `false` only for real endings (round over, `RoundFrozen`, kit changed, character gone,
released). The dive's progress clock subtracts the paused time (`r.frozenAcc`), so it **carries on
from the exact point it stopped** instead of skipping ahead — without that subtraction a 7 s freeze
would have jumped `u` most of the way across the flight in a single frame. The cast clock pauses the
same way.

### Hot Potato — a drowning holder still detonates (owner: option b)

Was: `if not root then removeBomb(b, "holder gone")` — the potato vanished with the holder, the
splash never happened and the last passer got no credit.

Now: if the holder's body is still there but the Humanoid is dead (`WaterDeath` sets `Health = 0` on
drown), the potato **explodes where he went in**. `explode(b)` already handles a missing root
(`pos = b.body.Position`), already credits `b.passer`, and already splashes everyone inside
`CFG.SPLASH_R` (8 studs, power 46). Body destroyed / player left the game still just removes the
bomb, as before.

Checked before publishing: `verify-place` v592 → v593 (bytes +42,341, scripts 1,365 → **1,367** = the
two backups, rigs / textured / decal / beam unchanged), full source diff = `PhoenixServer` +
`HotPotatoServer` only, all 1,367 scripts compile, secret scan clean. **Not tested in a real client**
— no Roblox client in this sandbox. To see it: Chronos must freeze Phoenix mid-dive; a Hot Potato
holder must be knocked into the sea with the fuse still running.

