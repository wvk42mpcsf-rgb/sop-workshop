---
tags: [roblox, starshard, playtest, smoke-test]
type: playtest
owner: "[[Agents/Codex Roblox Developer]]"
author: "[[Agents/Codex Roblox Developer]]"
created: 2026-10-22
updated: 2026-10-22
status: deferred
build: v0.15 (master 28dd3dc)
---
# v15 Studio Smoke Test 2026-10-22

**Result: NOT RUN YET (deferred).** v15 was built, copied to Lead Dev's PC and its hash checked, but the Studio run was not started. From 10:16 to 10:29 PM local (MST), Lead Dev's PC (Dev-PC) had keyboard or mouse input every few seconds, and the active window kept switching between Claude, Grok Bot, PowerShell and Windows Terminal. The run takes over the focus and the mouse for about 2 minutes (F5 plus real clicks on the picker), so I didn't start it. The rule is to never interrupt Lead Dev.

## Build
- `C:\Users\[user]\Documents\Starshard Battlegrounds\starshard-battlegrounds-v15.rbxlx`, a fresh `rojo build` of master `28dd3dc` with a clean tree.
- SHA-256 `4597960595be9ffca7dcd1b61ffc3a668bcf7720fadf0c93c18732e08d3cbad8`. I checked the hash on the PC with Get-FileHash and it matches the box build. v14 and the older place files were not touched.
- **Golden storm lighting is unchanged from v14.** The `Config.Lighting` block and `WorldService.applyLighting` are byte-identical to v14. The place file's Lighting service only holds Technology = Future in both versions, because the look is applied at runtime. Key values: ClockTime 17.6, Brightness 3.6, Atmosphere Density 0.34 / Haze 2.4, Clouds Cover 0.72, Bloom 0.4/24/1.4, SunRays 0.35/0.5.
- `./check.sh` on 28dd3dc: ALL GREEN (258 unit, 148 scenarios).

## Ready to run (nothing else to prepare)
Everything is staged in `%TEMP%\starshard-smoke-v15\` on the PC. The box copy is `/workspace/smoke-v15/work/`.
- `v15-smoke-harness.rbxlx` is a throwaway copy of v15 plus a temporary harness: a server Script `SmokeHarness` and a LocalScript `SmokeHarnessClient`. The v15 file itself is never opened.
- `driver.ps1` does the following:
  1. Opens a **new** Studio process on the copy and records its PID.
  2. Maximizes it, focuses it and sends F5.
  3. Tails the Studio log for `[SMOKE]` lines.
  4. Takes PrintWindow shots of only its own window.
  5. Clicks the picker with a real mouse click. The position comes from magenta calibration squares at the viewport corners.
  6. Closes only its own PID without saving, then puts the cursor and the foreground window back.
- What the harness checks:
  1. BootOk and no errors.
  2. On join the picker shows "Pick a hero to fight". An M1 while it's open is blocked and the hint pulses.
  3. Click Prismshade, then PLAY. Expect "JOINING…", and the picker should close only after the server confirms, with the close time measured.
  4. FOV race: open the picker, close it at 0.1 s (the same state write as BACK), wait 0.7 s. Expect FOV 70.
  5. Place the fighter at the Standing Dummy and send 4 M1s. Damage and hit-stop are logged, expecting about 40 ms and 90 ms.
  6. Prism Burst trails are counted, with the max enabled at once (PC cap 6/10/16) and any errors.
  7. Set Surge to 100 and fire Surge. The FOV range is logged; FOV should be 70 afterwards.
  8. Summary.
- Run it when the PC is free: `powershell -ExecutionPolicy Bypass -File "$env:TEMP\starshard-smoke-v15\driver.ps1"`. Then copy the shots and `session-log.txt` to the box, blur the player name and fill in this note.

## Checks
| Check | Result |
|---|---|
| v15 built from 28dd3dc, copied, hash matches | PASS |
| Golden storm lighting same as v14 | PASS (static compare) |
| BootOk, no errors | NOT RUN |
| Picker hint "Pick a hero to fight", closes after server confirm | NOT RUN |
| Damage lands after picking | NOT RUN |
| Hit-stop ~40/90 ms | NOT RUN |
| FOV 70 after picker open + BACK at 0.1 s | NOT RUN |
| FOV 70 after a Surge | NOT RUN |
| Projectile trails (Prism Burst) with no errors | NOT RUN |

## Shots
None yet. The run hasn't happened.

## Lead Dev's hands-on checklist
This is in `PLAYTEST.md` next to the place file. That guide is now v0.15, and the v0.14 version is backed up in `%TEMP%\starshard-smoke-v15\PLAYTEST.v14-backup.md`. The checklist covers BACK at 0.1 s, then waiting more than 0.5 s and checking FOV is 70, then a Surge with FOV back to 70.
