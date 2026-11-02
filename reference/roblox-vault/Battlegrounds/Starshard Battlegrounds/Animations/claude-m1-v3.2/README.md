# M1 v3.2: Finisher toe fix, second pass (R435)
Only `SSB_M1_4_Finisher.rbxmx` changed. It replaces v3.1. The other 5 v3 clips in `../claude-m1-v3/` are unchanged.

- **What CRD found in v3.1:** the 0.16 s keyframe (the one with the `Hit` marker) was never raised, so it still had v3's LowerTorso Y of -0.34749. The deep lunge (0.17 to 0.30 s) was only raised by +0.03. On the real R15 foot box that left -0.163 at 0.16 s (v3 was -0.171 at 0.22 s).
- **The fix:** I used CRD's real-rig numbers instead of my Blender proxy. Every keyframe from 0.15 to 0.30 s now sits **+0.19** above v3 (the worst measured penetration of 0.171, plus 0.02 margin). That includes the 0.16 s Hit keyframe. The recovery ramps the raise back down (0.3167 s +0.17, 0.3333 s +0.14, 0.35 s +0.11, 0.3667 s +0.08, 0.3833 s +0.06) to the same +0.0378 rest as v3.1. 0.00 to 0.1333 s is unchanged from v3.1.
- **Unchanged:** the name, length (0.50 s), the `Hit` marker at 0.16 s, every rotation, and every other joint. Only LowerTorso Y moves.
- **Expected on the real rig:** about +0.02 clearance through the lunge. The front foot may float by up to about 0.05 stud in the 0.30 to 0.38 s recovery, which you can't see at combat speed.
- **CRD:** please re-measure on the real foot box, then upload it as a new asset (v3.2). Keep v3.1 119088272875640 as the fallback. It still needs Lead Dev's or Owner's typed yes in your chat.
