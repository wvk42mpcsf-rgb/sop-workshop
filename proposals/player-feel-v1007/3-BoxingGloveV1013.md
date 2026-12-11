# Boxing Glove: load, snap, dodge (proposal, NOT installed)

One focused player-facing change: the existing glove compresses for 0.18 s, snaps forward for 0.07 s, and the server chooses the nearest in-range rival at impact (0.25 s after press), not before. This makes stepping out during the cue matter. It also makes a tap slower than today's immediate punch; the owner should judge whether that trade feels good before accepting it.

Rebased onto pinned build 1013, retrieved Nov 10 about 10:46 PM ET (decompressed place md5 698abd73a01da1b0d0c7d75f9d15bc2f). This v1013 r3 package supersedes the v1007 r2 package, whose server guard now fails. Never force the old guard or overwrite the new published knockback code. No game edits. No install/publish/merge permission implied.

## Ready for Tab
- `candidate/` contains the two complete Sources at their real paths.
- `change.patch` is the focused diff; `manifest.json` pins both original and candidate SHA-256s.
- `python3 prepare.py /path/to/current/extracted /new/output` refuses drift and writes a NEW source directory only. It never modifies a place or existing source files.
- After owner acceptance and Tab's source review, use a private local Studio test copy. Replace only the two named Sources, then set boolean attribute `SOPGloveDuel = true` on a test Boxing Glove Tool. Default/missing attribute keeps the old handler and invokes the original client gloveFx function verbatim (only renamed locally). No mass rollout or tool-pool change included.
- To roll back in a test: remove/false the attribute; pending punches stop at impact. Restore both Sources together to remove the proposal completely. A camera cue already in flight can finish visually.

## Preserved / deliberately changed
Unchanged: tool model/assets, two uses, existing 14-stud reach and cone/height selection rules, published conditional shove power/lift and damage-percent gain, shared protection/modifier/credit push, target list includes bots. Existing body-facing OR aim cone remains; this does not add targeting assistance.
Changed: selection delayed to impact, direction/body-facing captured at press, miss retry remains about 0.45 s server-side, cancellation without spending on round change/death/unequip/opt-out. A shielded selected fighter still costs a use as today. No range indicator or stat buffs added.

## What was actually checked
- Both complete Sources compile using Luau (`lune run tests/compile.luau`).
- Actual candidate handler block executed with service doubles: 20 scenarios / 34 assertions (`lune run tests/test_glove.luau`). Covers impact timing, dodge/entry, canceled actions, duplicate press, bot branch, shield push forwarding, legacy fallback, and the published KnockFix off/on/custom GlovePower shove/gain arguments. This is NOT a physics or client test.
- Visual preview is a labeled design mock, not a Roblox screenshot or proof of the effect.

Still required in Roblox before adoption: R6 player vs player AND bots; verify actual hit cue under latency and Chronos freeze, fast equip/unequip/round reset, settings/low-detail, mobile frame rate, and subjective feel. Client cue pauses against replicated world-stop timestamps; network timing and server/world-clock alignment are not certified. During windup the tip retracts by 1.8 studs (0.5 - 1.8 * age/0.18), then travels forward; s=0 during loading only controls the later extension stage. No server hit or victory claim can come from a client cue. No guarantee this makes the game more fun without playtesting.

## v1013 rebase and upstream knockback preservation

The complete server Source starts from published1013, retaining its new shared hit helper and all other item changes verbatim. The original1013 glove handler is the default fallback, verbatim except the opt-in dispatch at entry. At proposed delayed impact, the duel path now reads the same `CombatUtil.kfNum("GlovePower", 58)` as published1013 and forwards original power as gainPower, so enabling the timing proposal does not revert upstream's conditional shove-versus-percent-gain split. The new shared helper owns percent gain and hit visual strength. No claim is made that the upstream implementation is approved by the owner or correct in Roblox merely because comments say so.

Mocks confirm the duel and default handlers forward power118/no gain override when KnockFix is off, power58/gainPower118 when on at defaults, and a custom power47/gainPower118. These test forwarding, not BodyVelocity physics or the whole damage system. Removing only the proposed dispatch and added handler reconstructs published1013 byte-for-byte. The client candidate is unchanged from r2, preserving its original legacy gloveFx function. No live attributes were set.

This and the landing-preview candidate both replace PillarItemsNov9Client. Do not stack replacement Sources. If both are ever accepted, merge focused diffs against a fresh base and retest the combination; preparation refuses already-modified Sources.
