# Playbook: roll back to a known-good version

Use this the moment the game is broken or the owner says something looks wrong. **Roll back first, investigate second.** Every minute broken is a minute players (and the owner) see it.

1. **Tell the owner in one line** that you are rolling back and to what. ("Game looks broken since v5xx; putting v567 back now.")
2. **Pick the target.** The newest version you know is good: your own `pre-vN.rbxl`, or the last verified version in `../11-INCIDENTS.md` (as of 2026-10-30: **v567**, identical to v557). Do not go further back than needed; older versions lose approved work.
3. **Get the exact file.** Use your saved `pre-vN.rbxl`, or download the good version **by number**. Do not rebuild it, open-and-resave it, or convert it: publish the bytes as they are (a re-save through another tool is how v562–v566 lost every texture).
4. **Verify it** with `tools/verify-place.luau` (1,263 scripts, 17 rigs, ~374 textured MeshParts). If it fails, pick an older good version.
5. **Probe the live version number** one more time, then **publish** the good file. Note the new version number (a rollback is a new version with old content).
6. **Download the new version by number and verify** (md5 should match the good file exactly when you published it unmodified). Confirm the game is still PRIVATE.
7. **Look in the real client** at the thing that was broken.
8. **Tell the owner**: "Rolled back: vNEW = vGOOD. Broken versions were vX–vY because …". Keep the broken file for diagnosis; do not publish it again.
9. Only after that, work out what broke (compare the broken file with the good one using `verify-place.luau` and a script diff) and redo any lost good work on top of the restored version, with his OK.
