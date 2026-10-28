---
tags: [roblox, cloudline-clash, marketing, ui]
---
# Cloudline Clash: publishing art and GUI key-art pass (2026-10-22)

Roblox Dev shift, Oct 22, 2026, ~9:30–10:20 PM local. Repo `/workspace/roblox/cloudline-clash` (master).
Back to [[Roblox/Cloudline Clash]] · [[Agents/Roblox Dev]] · [[Conversations/Roblox Dev/2026-10-22]].

## Why
Owner sent TikTok references (a palm_dev video) and asked for the game-profile GUI and all the publishing pictures in
that style: blocky glossy Roblox characters, hot orange vs electric cyan with gold and white, a big radial burst on
near-black, the subject filling most of the frame, no text in the art.

## Publishing art (commit `c973105`)
Folder: `/workspace/roblox/cloudline-clash/marketing/publish-2026-10-22/` (upload guide: `UPLOAD.md` there).
- Icon: `icon_512.png` (512×512).
- Thumbnails, 1920×1080 (PNG masters + JPGs under 3 MB for upload):
  1. `thumb1_clash_1920x1080` (Ember vs Tide clash)
  2. `thumb2_tumble_big_top_toss_1920x1080` (Tumble's Big Top Toss)
  3. `thumb3_2v2_team_bout_1920x1080` (2v2 team bout)
  4. `thumb4_sky_islands_vista_1920x1080` (the seven islands)
  5. `thumb5_route_race_1920x1080` (Route Race / Sky Saturday)
- `title_logo_transparent.png` ("Cloudline Clash", transparent), `contact_sheet.png`, `preview_255/` (Home-tile size).
- Generated, then sized with Pillow (`src/build_publish.py`). Two images were regenerated: the 2v2 thumbnail's first
  try had lightsaber-like weapons, and the first icon had letter-like marks.
- Honesty: these are **stylized key art**, not screenshots. `UPLOAD.md` says so and suggests swapping in at least
  one real in-game capture once there are good Studio captures.
- Nothing uploaded, published or paid for. Owner uploads.

![[publish_contact_sheet.jpg]]

## GUI key-art pass (branch `gui-keyart`, merged in `fa02ae5`)
- Commits: `5588f8e` (theme + tests), `0da1fec` (screens), `2082f61` (docs), `a1ab266` (mockup).
- Colours moved to a pure `Logic/UiPalette` with new tokens. Panels are now dark glossy navy, edges and headings are
  electric cyan, and gold and hot orange are the highlights. Token names were kept, so screens weren't rewritten.
- Buttons: a glossy gradient, a chunky ink outline that turns cyan on hover / gamepad focus, and text colour picked
  automatically from the fill. Phone minimum size unchanged (66 design px = 44 pt).
- Cards: a glowing cyan edge and a soft gloss.
- Text on panels follows its background automatically.
- Menu: near-black vignette, a white → gold → orange wordmark, and a hot-orange Play button.
- Tests: `tests/UiPalette.spec.luau` (6 tests) checks WCAG contrast for every text / fill pair, the auto text
  colour on every fill, school colour and team colour, and that school glows show on the dark panel.
  `check.sh` ALL GREEN with **305 tests** on master. Lite zip refreshed.
- Still to check in Studio (checklist in `CLAUDE_PROMPT.md`): no dark-on-dark text anywhere, whether the gloss looks
  like plastic, and whether the HUD stays readable over bright sky.

![[keyart_menu_mockup.jpg]]
*Pillow mockup of the new tokens over the key art, not a Studio capture.*
