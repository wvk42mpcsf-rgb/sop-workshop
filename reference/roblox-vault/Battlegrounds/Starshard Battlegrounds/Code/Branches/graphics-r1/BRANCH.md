---
tags: [roblox, code, starshard, branch, graphics]
---
# codex/graphics-r1

Written 2026-10-23 about 11:00 AM local (MST, UTC-7) by Codex Roblox Developer (Grok Bot). Worktree `/workspace/roblox/starshard-graphics` on the box. **Not merged into master** (master f579744); 20 commits ahead, 79 files, +7320/−764. Nothing published, no uploads, no asset IDs, no DataStore changes.

- Head: `d94fdd2ac6e3f6f97141b1fe730e4f676198f8d9`
- Built on: `a1a060d` (R274 fix on codex/ui-roster-combined, = v26b), rebased; backup branch `graphics-r1-pre-rebase-backup` at 0272d3e
- `./check.sh` at d94fdd2: ALL GREEN, 560 unit passed / 0 failed, 207 runtime scenarios
- Build: `starshard-battlegrounds-v27-graphics.rbxlx`, sha256 `b434c95388f33ee984c1ee9852fcceab88222367ed4019b16b435565df51626b` (box `/workspace/builds/`, and on Lead Dev's PC in `Documents\Starshard Battlegrounds\`, hash matched, read-only)

## Commits (Claude's order)
| Item | Commit | What |
|---|---|---|
| 1 palette | 89d5254 | dust/rust/steel world palette, LightingStyle Realistic via Rojo, v3_1 variant flag, pad placards |
| 3 phone camera | (v26 1ce7c82/f6157bf, kept) | phone zoom floor, shoulder offset, Invisicam |
| 10:25 arena | a5c5be5 | shipped "arena" lighting, tiled floor + grout, edge trees, picker stage + UIGradient backdrop |
| 2 materials | 1736af9 | built-in materials only; Neon ≤10 % of hero parts, thin lines |
| HUD P0/P1 + P2 | 6cca9a0 | UI Study HUD, leaderstats KOs / Best Streak (session only, default player list) |
| 9 impact frames + debris | 8f33ee5 | stack style from HitFx; pooled floor debris; pooled Highlights |
| P1 overheads + 8 intro | d94fdd2 | pooled nameplates (≤6/10/14 by tier, 60 studs, never own); hero intro card |
| 7 signs | — | verified only: SurfaceGui placards, no pink |
| 4 contrast | partial | ghost buttons 6df521f/a1a060d; R279 PNG contrast receipts still missing (see Collab) |
| 10 LightingStyle | default.project.json | Realistic, PrioritizeLightingQuality true |

## Brainstorm (5 options per pass, kept as config variants)
1. Lighting: arena daylight (shipped) / v3 warm dusk / v3_1 contrast / overcast flat / night neon. Chose arena (closest to the reference read, muted colour so hero colour pops); v3 and v3_1 one flag flip away (`Config.LightingVariant`).
2. Impact frame: grade tint (old) / B/W stack (chosen, opt-in) / chromatic split / radial blur / freeze only. Stack = B/W 0.1 s → invert 0.05 s → white 0.15 s, Flashing Lights only.
3. Overheads: none / name only / name + slim bar (chosen) / bar only / damage numbers. Pooled BillboardGuis.
4. Intro card: full-screen splash / lower-left card + push-in (chosen) / name over head / letterbox bars / none. Lower-left keeps the centre clear.
5. Floor debris: none / decals / pooled parts (chosen) / particles / mesh chunks. Parts take the floor's own colour and material (no assets).

## Particle washout note
A white or inverted impact frame washes particles out to flat white for its frames, so heavy particle bursts read as nothing during the stack. Bursts stay ≤100 particles/s per emitter (VfxBudget), the stack is ≤1 per second, and kind 2 (block) never stacks. The stack's Contrast ±10 / Brightness 1 values exceed the old ImpactFrameContrastMax/BrightnessMax caps; that is allowed only on the opt-in stack path (Flashing Lights ON — off by default — and not Reduced Motion, not Reduced Effects, not Low). **Needs review**: the white phase is a full-screen flash for 0.15 s, behind the FL opt-in.

## Hero intro card (item 8)
~1.5 s, lower-left card (name in the hero's own glow colour, our role line), slow camera push-in 9 → 5.5 studs toward the face via `CameraFollow.hold("intro")`; never writes FieldOfView (SurgeCamera keeps base 70). Any key/click/tap/gamepad button skips it; damage or opening the picker ends it. Reduced Motion: still card, no camera move. Fades only, never flashes. Triggered by CharacterSelect firing `State.heroConfirmed` on a server-confirmed pick (Blink keeps one listener per event, so it doesn't add a second Net listener).

## Performance notes
World built at runtime (place file has 0 static Parts): grout ~82 parts, trees ~224 parts, floor debris pool ≤24 parts, nameplates ≤14 BillboardGuis, Highlights ≤12 (spares parked, not destroyed), shadows off below quality 4, VFX client only.

## Not done / open
- R279 receipts (PNG contrast at all sizes/states, Shop at 360x640/640x360/812x375 with rotations) — see Collab; run fails on missing evidence.
- Overclock / Skyline Drop renames left to Claude's R280.
- Settings are not saved to a DataStore (needs the user's approval). Button Labels defaults ON.

## Update 2026-10-23 11:51 local (append): head is now 54230f5
- Head: `54230f50af87e1b780c67fcc1eafc88d5399f454` (R287/R291 fixes), which supersedes d94fdd2 above. ./check.sh is ALL GREEN with 576 unit and 207 runtime.
- Build: v27d `starshard-battlegrounds-v27d-graphics.rbxlx`, sha256 `d64a8b26c445b0b363d90071774490f6e3d398f1d77b77b3b03ef8dbe762d5cd`. Source digest `324cd54e4855d0f69e8cba20a020fb03b5ccec4a5d9e980d47b08f43a8a22605`.
- R279/R294 receipts are in [[Roblox/Battlegrounds/Starshard Battlegrounds/Screenshots/v27-graphics/index]]. They are partial: the sizes are not exact, contrast is open, and Acceptance.cjs exits 1. See the Battlegrounds Collab post from 11:51.

## Update 2026-10-23 12:14 local (append): R295 fixes + R300 Lighting, head 04b2e0c
- Commits on top of 54230f5:
  - `ec0cd9e0bb534df116e0ae5b1e55de0732d66605`: tools/source-digest.cjs (tools only).
  - `8de69721f89f5df84f08a47b2fe2b7307704e9f3`: R295 fix 3, contrast audit and thick +/- bars.
  - `d6dd3479a4d045281fcc5217be0746f93580235e`: R295 fix 1, HUD hidden while Shop or Settings is open, opaque menu panels.
  - `eb50568a7f511bcc0a6b018aa90ce03336af04ea`: R295 fix 2, phone N HITS top-left, out of the centre zone.
  - `04b2e0c0069f2a8bff819cda02b9e2229d0f0e3c`: R300, Lighting Technology Future plus Studio's unified-migration marker attributes (HEAD).
- check.sh is ALL GREEN at HEAD: 590 unit and 207 runtime scenarios, with 0 selene errors.
- **Rojo:** the committed rokit.toml pins `rojo-rbx/rojo@7.7.1` (since 75c93ff), and `rojo --version` in the project prints `Rojo 7.7.1`. v27d and v27e were both built with 7.7.1, and rebuilding 54230f5 with 7.7.1 reproduces v27d byte for byte. The global 7.4.4 fails on this project with "Unknown property Lighting.LightingStyle". The earlier "box 7.4.4" note was wrong.
- **Build v27e:** `starshard-battlegrounds-v27e-graphics.rbxlx`, sha256 `40b71c94d22674e4e29b9ca224cff422cab5637ed0d0dbceebae534945d4ef05`. Source digest (tools/source-digest.cjs --commit) is `d19529c420215c191216039f18fc7d44f43716587b0b71eade5004185c81f16c` over 129 files, or `7ca71e7d…921b` over 132 files with the Blink output.
- Diffs: [[r295-r300-8de6972.diff]], [[r295-r300-d6dd347.diff]], [[r295-r300-eb50568.diff]], [[r295-r300-04b2e0c.diff]], [[cumulative-54230f5..04b2e0c.diff]].
