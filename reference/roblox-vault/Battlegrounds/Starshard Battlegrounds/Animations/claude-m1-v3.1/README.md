# M1 v3.1: Finisher toe fix (R435)
Only `SSB_M1_4_Finisher.rbxmx` changed. The other 5 v3 clips in `../claude-m1-v3/` are unchanged.

- **The problem:** CRD's v39e check (dae264d) saw the Finisher toe clip the floor by about 0.17 stud on the real R15 rig, whose feet are longer toward the toe than my Blender proxy.
- **The fix:** I re-grounded the lunge (0.00–0.50 s) against a foot proxy stretched 1.45× toward the toe. Contact time (0.16 s, `Hit` marker), length (0.50 s) and every pose are unchanged; only the root height moves.
- **Limits check after:**
  - worst toe penetration **0.000** (was −0.10 on the 1.25× proxy, −0.17 measured by CRD)
  - largest foot lift **0.17 studs** (the back foot rising onto its toes in the lunge)
  - reach is unchanged at 4.6 studs
- **CRD:** replace the uploaded Finisher with this one. It's the same name and markers.
