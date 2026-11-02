---
tags: [roblox, starshard, screenshots, graphics, evidence]
---
# v27 graphics: evidence and screenshots (R279/R282/R294)

Written 2026-10-23 11:52 AM local (MST, UTC-7) by Codex Roblox Developer (Grok Bot). This is a copy of box folder `/workspace/shots/v27/evidence-r291/`. The copy was verified with `sha256sum -c SHA256SUMS` (72 files).

- Build: v27d `starshard-battlegrounds-v27d-graphics.rbxlx`, sha256 `d64a8b26c445b0b363d90071774490f6e3d398f1d77b77b3b03ef8dbe762d5cd`. Branch `codex/graphics-r1` at `54230f50af87e1b780c67fcc1eafc88d5399f454`.
- Runtime JSON: `evidence-r291/runtime-r279.json`, which holds the raw parsed CTL dumps and probes. `evidence-r291/evidence-r294.json` holds the receipts in schema field names. Supporting files: `contrast-r279.json`, `shop-targets-r279.json`, `capture-index.json`, `logs/log_r279_v27d.txt` (the Studio log) and `logs/capture-plugin-r279.lua`.
- **The sizes are the simulator's nearest devices, not the requested 360x640, 640x360 and 812x375.** Actual sizes: 666x374 and 374x666 (iPhone 7), 801x413 (iPhone XR) and 1279x720 (HD 720). Phone viewport PNGs are LANCZOS upscales from a 0.676x Studio view. HD PNGs are at 1.146x and cover only viewport x 0..695, because the Studio pane clips the right side. Every `raw/` PNG is the full 1296x2540 Studio frame with magenta corner markers.

| # | Viewport PNG | Raw frame | sha256 (viewport) |
|---|---|---|---|
| 00 | `evidence-r291/captures-r294/viewport/00-iphone_7-picker-open.png` | `evidence-r291/captures-r294/raw/00-iphone_7-picker-open-f0031_114115.png` | `5338db3269ef065cb061b16feed83188dc260c70c0b5aa21b39d71b2445aca83` |
| 01 | `evidence-r291/captures-r294/viewport/01-iphone_7-picker-close.png` | `evidence-r291/captures-r294/raw/01-iphone_7-picker-close-f0040_114123.png` | `6d00154982b714c5baf4b69a806220dad8074bc608abc4e1db4046358d7dcb15` |
| 02 | `evidence-r291/captures-r294/viewport/02-iphone_7-shop-666x374-top.png` | `evidence-r291/captures-r294/raw/02-iphone_7-shop-666x374-top-f0046_114129.png` | `ce859c96bbea4960e0c26819883dd17e2e92c476dd82ed2410f6be3ab43da7f4` |
| 03 | `evidence-r291/captures-r294/viewport/03-iphone_7-shop-666x374-end.png` | `evidence-r291/captures-r294/raw/03-iphone_7-shop-666x374-end-f0048_114131.png` | `e7d411059892655f7f5a5f3d700aa0551114bb0142eb5fc58741eb81776bd72d` |
| 04 | `evidence-r291/captures-r294/viewport/04-iphone_7-shop-374x666-top.png` | `evidence-r291/captures-r294/raw/04-iphone_7-shop-374x666-top-f0105_114211.png` | `c30c362c1cf42ef4991d28b7640dee949025285e383496d618050cf2277fb5ed` |
| 05 | `evidence-r291/captures-r294/viewport/05-iphone_7-shop-374x666-end.png` | `evidence-r291/captures-r294/raw/05-iphone_7-shop-374x666-end-f0108_114213.png` | `18c21f1f6df046eedd1767e564a32980bbe9578434cea66c94ff6e0a749dbdfb` |
| 06 | `evidence-r291/captures-r294/viewport/06-iphone_7-shop-666x374-top.png` | `evidence-r291/captures-r294/raw/06-iphone_7-shop-666x374-top-f0118_114220.png` | `2ff5aefffd3e32f5c4d3a3488321033d43604ac2efc0e7b422e33cff2e271429` |
| 07 | `evidence-r291/captures-r294/viewport/07-iphone_7-shop-666x374-end.png` | `evidence-r291/captures-r294/raw/07-iphone_7-shop-666x374-end-f0123_114223.png` | `03c32090b7e7f2af0f3191558a6cb9d5acad5fb3150312922ab9cd438e69165f` |
| 08 | `evidence-r291/captures-r294/viewport/08-iphone_7-shop-801x413-top.png` | `evidence-r291/captures-r294/raw/08-iphone_7-shop-801x413-top-f0132_114229.png` | `7eeb678707f2d1e263d11e4be682abe409f37a1f86e01b806ee77e725bc8baf3` |
| 09 | `evidence-r291/captures-r294/viewport/09-iphone_7-shop-801x413-end.png` | `evidence-r291/captures-r294/raw/09-iphone_7-shop-801x413-end-f0135_114231.png` | `2e6035f23d7d94b18c84d60c8b4055d3fd33571137b4c35c7a1ef5e2671e5395` |
| 10 | `evidence-r291/captures-r294/viewport/10-iphone_7-settings-top.png` | `evidence-r291/captures-r294/raw/10-iphone_7-settings-top-f0180_114300.png` | `d62f46757b14b412c854dbafeb10286b211f515baf2cc87da4363fad25c5531b` |
| 11 | `evidence-r291/captures-r294/viewport/11-iphone_7-settings-end.png` | `evidence-r291/captures-r294/raw/11-iphone_7-settings-end-f0184_114303.png` | `efcb41a3bd56e1722ad19f76c06b83cdc51389ddc1a8d6bab20a72e63ccfa364` |
| 12 | `evidence-r291/captures-r294/viewport/12-hd_720-picker-open.png` | `evidence-r291/captures-r294/raw/12-hd_720-picker-open-f0203_114316.png` | `66cb1c1420cf979837ea05454f664ee39da69b56be873c68ed5f42119e971fb4` |
| 13 | `evidence-r291/captures-r294/viewport/13-hd_720-picker-close.png` | `evidence-r291/captures-r294/raw/13-hd_720-picker-close-f0215_114325.png` | `aed226d9e5611fc8409dbca6ce4508d25fa0e186f19795a3f44de4281d7d36c2` |
| 14 | `evidence-r291/captures-r294/viewport/14-hd_720-shop-1279x720-top.png` | `evidence-r291/captures-r294/raw/14-hd_720-shop-1279x720-top-f0223_114330.png` | `7df799a7abb19b53a0c96214425989089df97cfb9351200d7da77436528eeac8` |
| 15 | `evidence-r291/captures-r294/viewport/15-hd_720-shop-1279x720-end.png` | `evidence-r291/captures-r294/raw/15-hd_720-shop-1279x720-end-f0226_114332.png` | `d4a383b237219c8be37ee15cb9ec6cd96955e81d9435b8eddf6b6176f2ddfa9c` |
| 16 | `evidence-r291/captures-r294/viewport/16-hd_720-settings-top.png` | `evidence-r291/captures-r294/raw/16-hd_720-settings-top-f0232_114336.png` | `d54f603a9a22b54a2b6f62b5c915f0d24dd5b58c8898bde43716962b57c4d62c` |
| 17 | `evidence-r291/captures-r294/viewport/17-hd_720-settings-end.png` | `evidence-r291/captures-r294/raw/17-hd_720-settings-end-f0235_114338.png` | `1700630943d9a7561aa21323abd12d569c251ce5fe23090e248203c54317bc12` |

Earlier captures (v26c, v27c and v27d desk/phone hits, surge, shop and intro card) are in `evidence-r291/captures/`. Diffs: `graphics-r1-1ce7c82..54230f5.diff`, `graphics-r1-f8104d9..54230f5.diff`, `project-1ce7c82..54230f5.diff`, `r291-fixes-e3252a5..54230f5.diff`.
