# codex/ui-roster-combined

- **Base:** master `f579744`
- **Head:** `1ce7c82c6e44e73d527c55ed4d0d40b2dd5cb357` (12 commits ahead of master, not merged, not published)
- **Merges:** codex/roster-homage-r1 `6b18d9c` (487cc3a) + codex/ui-overhaul-r2 `5e0018f` (431b31b) - both merged cleanly with no conflicts (git auto-merged CombatFx.luau and State.luau)
- **Worktree (box):** /workspace/roblox/starshard-uiroster (Packages/ServerPackages symlinked, tools copied)
- **check.sh:** ALL GREEN - 528 passed / 0 failed, 206 runtime scenarios passed (2026-10-23 9:49 AM local)
- **Build:** starshard-battlegrounds-v26-ui-roster.rbxlx, sha256 `c2d6ab721a22469831130272358efd67275caecbf75838dcfc11d03e5c0b14a5`
  - PC: C:\Users\[user]\Documents\Starshard Battlegrounds\starshard-battlegrounds-v26-ui-roster.rbxlx (new file, Get-FileHash matched, read-only)
- **Review state:** waiting for Owner/Lead Dev to play-test. Do not merge to master yet.
- **Screenshots:** [[../../../Screenshots/v26-ui-roster/index|Screenshots/v26-ui-roster]]

## Commits (local time)
- 9:14 AM 487cc3a: merge roster-homage-r1 (15 heroes)
- 9:14 AM 431b31b: merge ui-overhaul-r2
- 9:16 AM 4b742b0: Blaster/Support role blurbs; picker grid uses 4-5 columns so 15 heroes fit; tests
- 9:18 AM 35f4bea: Studio-only dev hooks (ServerStorage.StarshardDev.SetSurge, combo), gated by RunService:IsStudio()
- 9:21 AM 15ba1cc: StarshardDevUi (Studio only): Combo n / Shop / Settings / Close
- 9:33 AM f6157bf: phone landscape framing (Config.Camera.Phone: MaxShortSide 500, MinZoom 11, ShoulderOffset (1.5,1.5,0), Invisicam)
- 9:48 AM 1ce7c82: occlusion mode is now server-owned (new Blink event SetCameraFraming + CameraService). A client write had errored with "lacking capability RobloxScript"

## Picker names (15)
STAR SOLDIER, CINDERSTREAK, RUBBLEFIST, PRISMSHADE, JADEWIND, TALONIX, FERROVANE, HEXCHARGE, SKIPSTEP, STORM KING, STEEL GENIUS, RIFT SAGE, RUNE EMPEROR, WILD CLAW, SKY SWINGER. Master still shows the old 9 names. Note: Star Soldier and Sky Swinger both get the "SS" monogram.

## Camera findings (Studio measurements, FOV 70 throughout)
| Build | Situation | Camera to head | Min zoom | Offset | Occlusion |
|---|---|---|---|---|---|
| master f579744 | open field, desktop and phone | ~12.5 | 6 | 0 | Zoom (Popper) |
| 15ba1cc (before fix) | wall 4 studs behind, desktop and phone | 3.7 (hero fills ~75% of screen) | 6 | 0 | Zoom |
| 1ce7c82 phone | open field | 13.06 | 11 | (1.5,1.5,0) | Invisicam |
| 1ce7c82 phone | wall 4 studs behind | 13.02-13.07 | 11 | (1.5,1.5,0) | Invisicam |
| 1ce7c82 desktop | unchanged | 12.5 / 3.7 at wall | 6 | 0 | Zoom |

- By default the phone camera is no closer than desktop. The close-up/head clip (v23-ui shot 08) came from Popper pulling the camera in when a wall is behind the hero, plus pinch-zoom allowing distances down to 6 studs.
- The fix applies on phone only. CameraFollow still owns the camera, SurgeCamera is still the only FOV owner, and base FOV 70 is restored exactly. The Low and ReducedMotion rules are kept.
- Trade-off: Invisicam lets phone players see through walls right behind them. This is cosmetic and affects only their own camera.

## Files
- [[ui-roster-combined.diff]], [[ui-roster-combined.stat.txt]], [[camera-fix-f6157bf-1ce7c82.diff]]

## Update 2026-10-23 12:14 local (append): R295 ports, head 8080891
- Commits on f8104d9, one per fix:
  - `87c36fb9af65ca41d067021ce238f564a5e2e8b4`: fix 3, contrast plus +/- bars. Adapted: this branch has ghost SHOP and ⚙ text buttons, not icon chips.
  - `df7e855d659c79acc70bcf4288b4b2332d3fa90c`: fix 1, the HUD is hidden while a menu is open.
  - `80808915ac34857c5dbde9365a1a14c76a543686`: fix 2, phone N HITS top-left. It narrows to ≥120 px at 320 wide and sits beside the reminder at 844x320 (HEAD).
- check.sh is ALL GREEN: 549 unit and 206 runtime scenarios. The project pins Rojo 7.7.1.
- Lighting is already `Technology: Future` here, with no LightingStyle props. Studio's unified mapping turns that into Realistic plus true, so R300 needed no port. This is an inference and has not been confirmed in Studio for this file.
- **Build v26d:** `starshard-battlegrounds-v26d-ui-roster.rbxlx`, sha256 `c96d8da43e6727dee94f873411b3d430b7127aefe7990ea79d00c77ee61a8345`. It is named **v26d because v26c already exists** (9e362fa7…9f93, untouched). Source digest `802d968a74b1742d4d30823085e259cdd9ac45548706d77a7200188bb6e87f2a` (121 files).
- Diffs: [[r295-port-87c36fb.diff]], [[r295-port-df7e855.diff]], [[r295-port-8080891.diff]], [[r295-port-f8104d9..8080891.diff]].
