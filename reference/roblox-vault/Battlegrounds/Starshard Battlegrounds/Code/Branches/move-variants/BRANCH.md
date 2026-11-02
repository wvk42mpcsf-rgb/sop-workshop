---
tags: [roblox, code, starshard, branch, moves, security, playtest]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/move-variants
base: 99b13f9 (master)
head: fa62d69
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/move-variants` (NOT merged, flag OFF)
Made around 11:50 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev, from Claude's drop `Code/drops/2026-10-25-playtest-fixes/` §5 (air and close move variants).

**Where it is**
- Base: master **99b13f9**. Head: **`fa62d69`** (5 commits: 4 WIP checkpoints + final; squash on merge if wanted). Worktree `/workspace/roblox/starshard-variants` (box). Local only, not pushed.
- New: `src/shared/Logic/MoveVariants.luau` (the flag), `tests/MoveVariants.spec.luau` (11 cases, my own, not the drop's file), `tests/runtime/movevariants.scenario.luau` (9 scenarios).
- Changed: `src/shared/Logic/MoveLookup.luau` (`variant`, `owns`, `all` lists variants, `Context.close`), `src/shared/Logic/FighterState.luau` (`tryMove` 7th param `close: boolean?`), `src/server/Services/CombatService.luau` (CRD-owned: server-side `close` in requestMove), `src/shared/Data/Types.luau` (`Move.air`, `Move.close`), hero data `Ember` / `Shield` / `Stone` / `Prism` (8 variant tables, values exactly as in the README), `src/client/Controllers/CombatFx.luau` (`moveById` finds variant ids). No `src/client/UI/`, no Config, no wire (Blink) changes.

**What it does (flag ON)**
- `MoveVariants.Settings = { Enabled = false, CloseRange = 9 }`. The drop put CloseRange in `Config.Variants`; it's in the flag module instead so Config and master stay unchanged.
- Air wins over close. Airborne = the server's existing read (FloorMaterial Air or the Hover status). Close = `Hitboxes.nearest` (trusted positions, live fighters only) within 9 studs **and in line of sight**.
- Ember: Ember Shot → close **Ember Burst**; Comet Dive → air **Meteor Drop**. Shield: Ricochet Buckler → close **Buckler Bash**; Shield Charge → air **Buckler Meteor**. Stone: Boulder Lob → close **Boulder Smash**; Ground Pound → air **Meteor Stomp**. Prism: Field Shove → air **Downwave**; Glass Cage → close **Glass Shatter**.
- Each variant shares its slot's cooldown key. All variant cooldowns equal their bases.

**Security / deviations (for Lead Dev/Owner)**
- Nothing the client sends picks a variant. `close` and `airborne` are server reads; a grounded press with jump held stays the ground move (scenario). Faking FloorMaterial "air" gains no more than an honest jump.
- **No cooldown shopping:** a unit test pins every variant's cooldown ≥ its base (mutation-checked). The shared key is tested: after a bash, the throw is refused.
- **Deviation: close needs line of sight.** The drop's `Hitboxes.nearest` has none. Without it, a fighter behind a wall turned your throw into a melee swing that can only whiff (melee boxes already check LOS). KO'd fighters never count (scenario).
- **Mobility note:** the air rushes reach further than their bases (Comet Dive 18 → Meteor Drop 30; Shield Charge 16 → Buckler Meteor 18; Ground Pound had no rush → Meteor Stomp 24). On master, rushes are flat, so **without §3 free aim these are longer horizontal air dashes**, not dives. Recommend switching MoveVariants on only together with AimLogic (§3, where rushes dive and never climb).
- Variants have new ids, so base-specific hooks keyed on the base id don't run for them, and variants carry no `effect` / `followUp`.

**Checks**
- `./check.sh` ALL GREEN: **823 tests / 261 scenarios**.
- Scenarios through the real server path. OFF: Buckler next to a dummy still throws; an airborne Shield Charge stays Shield Charge. ON: Buckler next to a dummy bashes (no throw, 1 hit); nobody within 9 → throw; dummy close but behind a wall → throw; KO'd dummy → throw; airborne Shield Charge → Buckler Meteor; grounded + jump held → Shield Charge; the bash puts the buckler slot on cooldown.
- **Combo caps covered box-side** (the drop left this to CRD): ComboSim with each variant swapped into its slot, and with all of a hero's variants at once. Worst normal 34% (Stone Boulder Smash + Meteor Stomp; Shield Buckler Meteor) ≤ 35%; Surge ≤ 31.2% ≤ 45%. No damage trims needed.
- Mutations, all killed: flag ignored in `variant`; `owns` drops air; self not excluded from nearest; a variant cooldown below its base; close without LOS; Meteor Stomp damage 20 (cap test → 43%).
- Flag ON (sweep): only "ships OFF" fails, as expected. `MoveVariants` is added to `tools/rd-flag-sweep.sh`.
- merge-tree clean against `codex/v50-own-avatar` d41df76, `codex/v49-surge-reworks-2` 28ec16b, `roblox-dev/fists-guard` and `roblox-dev/free-aim`.
- Low graphics and Reduced Motion: no new effects; variants use the existing per-kind FX. Phone: no new input; the same skill buttons go through the same UseMove path.

**Known cosmetic gap:** client prediction (`PredictLogic.resolve`, the Input aim helper) doesn't know `close`, so next to an enemy the client briefly predicts the base move. The server's MoveFx replaces it (`serverMove` "replace"), and `moveById` now finds the variant's duration. A client-side close guess could be added later if it looks bad in Studio.

**Skipped:** the optional HUD hint (a `src/client/UI/` edit, not assigned).

**Still open (needs Studio)**: Cinderstreak jump + Comet Dive while looking down (pairs with §3); Ricochet Buckler next to a dummy should bash; check Glass Shatter (unblockable) feels fair. Merge or flag flip needs Lead Dev's or Owner's typed yes.
