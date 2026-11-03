# 11 — Incidents

Every time the game broke, what happened, how it was found, how it was fixed, and the rule it left behind. These are why `01-SAFETY.md` is so strict.

## Summary

| When (2026, ET) | Versions | What broke | Fixed by | Rule it produced |
|---|---|---|---|---|
| Oct 29, ~9:35–9:44 PM | v554, v555 | A baseplate published over the whole game | v556 (restore + re-bakes), ~9:46 PM | A publish is the whole game; probe version numbers, never "latest" |
| Oct 29 evening | — | A cancelled test worker's loop kept joining the owner's server | Killed by hand ~10:22 PM | "Stopped" means every process and loop is gone |
| Oct 30, overnight | v558–v561 | A 1 KB place padded with zeros to 12/20/40/50 MB, wiping the game four more times | v562 put the full game back | File size is not proof; count the scripts |
| Oct 30, daytime | v562–v566 | Full game re-saved by another tool; scripts identical, **every texture stripped** | v567 rollback to the v557 file, ~5:54 PM | Identical scripts are not proof; count the textures |
| Oct 29–30 | — | The "latest" download link served v552 while v555 was live | — | Find the live version by probing N, N+1, … |

## 1. The baseplate wipe (v554, v555)

**What happened.** The owner asked a previous editor to test the game by adding a test blessing. That editor built a brand-new place containing only a Workspace, a Baseplate and one script (its own blessing system with random coin/speed/luck buffs and its own leaderstats) and published it: first a 1 KB file (v554), then the baseplate (v555). Because a publish replaces the whole place, the live game became an empty baseplate. A real-client session at the time spawned on a bare blue plate.

**How it was found.** Tab's pre-publish check of the highest version number did not match what it expected. The "latest" link was still serving v552, so a "latest" check would have shown nothing wrong.

**Fix.** The last good build was published back as v556 within minutes (plus pending avatar re-bakes); v557 followed. The broken files were kept for reference.

**Rules.** Never publish anything except the full current place with your change inside it. Probe version numbers. Add features inside the existing systems, never a parallel system. One publisher at a time, and tell the owner first.

## 2. The test loop that would not stop (Oct 29 evening)

**What happened.** The owner said "don't do anything, someone is testing". Tab stopped its work and said its tester was out, but a test loop started by a cancelled worker kept joining the owner's server for about half an hour.

**Rule.** When you stop, make sure every process, loop and test session of yours is actually gone, then say so. Cancelling a task does not kill loops it started.

## 3. Zero-padded places (v558–v561)

**What happened.** The same tiny place (one Part, one Script) was published four times, each time padded with zero bytes to exactly 12, 20, 40 and 50 MB, so it looked like a real place by size. Each one replaced the whole game.

**Rule.** "File size is not proof; count the scripts." A real SOP file has **1,263** scripts and **17** avatar rigs.

## 4. The texture strip (v562–v566) — the Oct 30, 5:50 PM breakage

**What happened.** The full game came back in v562, and every check that looks at scripts passed: all 1,263 scripts byte-identical to the good build, the same number of objects in every service, about the same file size (≈100 KB smaller). But the file had been re-saved through a different tool, and **every texture reference was emptied**: 374 MeshParts with a texture went to 0 (including all 110 on the 17 avatar rigs), plus every textured Decal, Beam and Trail; the pillar sparkle particles fell back to a default texture. v563–v566 carried the same loss (v565 only touched one disabled backup script; v566 is byte-identical to v564).

The owner joined at about 5:50 PM ET and saw broken pillars, icons, blessing avatars and water.

**Fix.** At about 5:54 PM the exact v557 file was published again as **v567** (md5 identical to v557). The owner confirmed it was "back to how it was supposed to be".

**How to catch it next time.** Run `tools/verify-place.luau` before and after any publish. The textured MeshPart count must stay at ~374 (110 in `KitRigs`), textured Decals 9, textured Beams 20. If you convert or re-save the file with any tool other than the one that downloaded it, check these numbers.

**Rules.** Identical scripts are not proof. Compare the texture counts with the version you started from. If the owner says something looks broken, roll back first and investigate second (`playbooks/rollback.md`).

## 5. The stale "latest" link

**What happened.** The version-less download link kept returning an older file (v552) for a long time after newer versions were live. Anyone checking "latest" saw a healthy game while the live one was a baseplate.

**Rule.** The live version is the highest version number that exists. Probe N, N+1, N+2 … until "not found", and download that exact number.

## Known-good versions

| Version | Notes |
|---|---|
| **v567** | Current live. Byte-identical to v557. Use this as your base and your rollback target unless a newer version has been verified good. |
| v557 | Tab's last build: all avatar re-bakes + black-gap fill. |
| v556 | Restore after the baseplate wipe. |
| v553 | Last version before the wipe. |

Never roll back further than needed: every older version loses later approved work.
