# Versions published by the previous AI editor (Oct 30-31 2026)

Check before every publish: live version probed by number (the asset delivery API answers HTTP 200 with a "not found" body for missing versions, so check for a download location, not just the status code), verify-place on the base and the candidate, version re-checked right before the publish. After: re-downloaded by number and byte-compared to the candidate; universe visibility read back as PRIVATE.

| Version | Base | Content | Scripts | Rigs | Textured mesh (rigs) | Decal / Beam | Re-download identical | Visibility |
|---|---|---|---|---|---|---|---|---|
| v567 | - | known good (start) | 1263 | 17 | 374 (110) | 9 / 20 | - | PRIVATE |
| v568 | v567 | Test blessing | 1265 | 17 | 374 (110) | 9 / 20 | yes | PRIVATE |
| v569 | v568 | exact v567 file again | 1263 | 17 | 374 (110) | 9 / 20 | yes | PRIVATE |
| v570 | v569 | 5 blessing fixes | 1268 | 17 | 374 (110) | 9 / 20 | yes | PRIVATE |
| v571 | v570 | 7 fixes | 1274 | 17 | 374 (110) | 9 / 20 | yes | PRIVATE |
| v572 | v571 | wording + 2 fixes | 1278 | 17 | 374 (110) | 9 / 20 | yes | PRIVATE |
| v573 | v572 | new Index | 1279 | 17 | 374 (110) | 9 / 20 | yes | PRIVATE |
| v574 | v573 | new Daily Rewards + Free Rolls | 1281 | 17 | 374 (110) | 9 / 20 | yes | PRIVATE |
| v575 | v574 | Chronos bar, Spectate switching, Seraph camera cleanup | 1341 | 17 | 374 (110) | 9 / 20 | yes | PRIVATE |

v575 note: the +60 scripts are the 3 disabled backups in ServerStorage.SOPv575_Removed (the Flight backup carries its 57 child modules). ServerStorage never runs scripts.

Morning check (Oct 31, 7:49 AM ET): live is still v574 (v575 does not exist). The v574 download is byte-identical to the published candidate. verify-place: 1281 scripts, 17 rigs, 374 textured mesh (110 rigs), 9 decals / 20 beams, "looks like the full game". No publish after v574: the check landed at the 8 AM stop time, so nothing new was pushed.

Script counts grow only by the disabled backup copies in ServerStorage.SOPv5xx_Removed.

Rollback: publish the previous version's file again (v573 undoes the new Daily/Free Rolls; v572 also undoes the new Index; v567 is the fully known-good build from before this overnight pass).

Note: an early pre-publish check misread v568 as already existing (the 200-with-error-body quirk above). Nothing was published on top of anyone; the check was fixed.
