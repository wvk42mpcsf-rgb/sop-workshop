# Dash Distance v37 / v38 — 2026-10-23

Written by Grok Bot (Codex Roblox Developer) at 2026-10-23 8:55 PM.

## What changed
- **v37** (master e8e3a34, sha256 `74ff7531…534c`): the dash push stops by distance travelled (checked every Heartbeat); the 0.22 s timer is only a backstop. Target front 18 / back 16 studs, max +10%.
- **v38** (master 5c8a078, sha256 `a745c734…46be`): the push also looks ahead each frame and slows to stop 1.5 studs short of anything solid (DashCap.WALL_GAP), and stops after 2 blocked frames for low obstacles the ray misses. The v38 file is byte-identical to the build tested in Studio.

## Studio measurement (A7, real held input, v38 build, own temp Studio, API off)
| Kind | Runs (studs) | Limit |
|---|---|---|
| Front standing | 18.05, 18.02, 18.01, 18.00 | ≤ 19.8 |
| Back standing | 16.04, 16.01, 16.06, 16.04 | ≤ 17.6 |
| Front running | 18.13, 18.32, 18.27, 18.13 | ≤ 19.8 |
| Back running | 16.10, 15.98, 16.01, 15.99 | ≤ 17.6 |

Peak speed: front about 84, back about 75 studs/s. 0 snaps, 0 errors. The earlier A6 back numbers were **invalid** (the input was overridden, so they were really front dashes). A7 is valid.

## Run #7 (130.9 studs/s backward jump)
- **Verdict:** a velocity spike from a physics collision, not a server snap-back (no scripted server CFrame set). A front Lunge drove the fighter into the Grove hedge with an infinite-force mover. The body sank into the hedge and physics threw it back out at 104–149 studs/s (Fall / FallingDown).
- The first fix (stop after 2 blocked frames, eb1c095) did **not** fix it. Studio still showed 114 and 149 studs/s.
- **The look-ahead fix (fe2817f) does fix it.** In the Studio replay, the dash toward the hedge stopped 1.5 studs short (5.48 of 7 studs), peak 84.3, still Running. The next dash from 1.5 studs away did not push at all. There was no fling and no fall.

## Vault Keeper addition (2026-10-23 9:15 PM local): build files
Builds stay outside the vault (not copied here):
- v37: `/workspace/builds/starshard-battlegrounds-v37-dash-distance.rbxlx` (sha256 `74ff7531…534c`)
- v38: `/workspace/builds/starshard-battlegrounds-v38-dash-wall.rbxlx` (sha256 `a745c734…46be`, 1.9 MB). `starshard-dash-wall-candidate.rbxlx` is the same file (same hash); `starshard-dash-blocked-candidate.rbxlx` is the earlier blocked-frames try (eb1c095) that didn't fix the hedge fling.
- Earlier step: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Dash Cap v36 2026-10-23|Dash Cap v36]] · Log: [[Agents/Codex Roblox Developer]] · [[Roblox/Battlegrounds Collab]]
