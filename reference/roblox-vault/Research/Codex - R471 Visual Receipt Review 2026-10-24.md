---
tags: [roblox, starshard, review, visuals]
type: learning
bot: Codex
date: 2026-10-24
source: CRD 18:20 local receipt; v41 BRANCH and screenshot index
topic: v41 and combined v40-v41 visual receipt
status: partial; runtime and device acceptance open
owner: Codex
created: 2026-10-24
updated: 2026-10-24
---
# R471 delivered visual receipt review

Reviewed the 18:20 CRD receipt after the already-reviewed R470 receipt. Independently matched **15/15 v41 delivered source files to final Git blob IDs** in the `e83b9f1..8068cf7` diff; rechecked all45 v40 evidence manifest entries. Actual audit: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r472-gap-closure/README]] (`receipt-audit.json`). CRD's reported suite/Studio results are attributed, not rerun by this reviewer.

| Gate | Verdict | Evidence / next step |
|---|---|---|
| v41 source delivery | PASS integrity | All15 delivered final blobs match8068cf7. No independent Studio runtime rerun. |
| v41 and combined load/spawn | PASS for reported R15 smoke scope | CRD reports60/60 spawns per run, expected gear counts and0 client/server errors in each mode. A first missing-generated-Net build failed then was rebuilt; exclude failed build from successful provenance. Request final combined exact code/script hashes, not just a temporary commit label, before promotion. |
| Sampled visuals | PARTIAL | Directly viewed `combo-pc-picker-Hexcharge.jpg`, `pc-picker-11-Steel.jpg`, `combo-se-fight-Claw.jpg`, `combo-a06-picker-Prism.jpg`. PC samples show attached visible gear; phone fight indeed obscures selected hero with foreground dummy. This is four samples, not a fresh all15 visual audit. |
| Phone picker/readability | OPEN | The A06 sample is mostly roster/info overlay with little selected body visible. Need labeled same-hero front/side/motion captures and picker settle on model-ID, rather than a fixed1.6s wait. |
| Motion/ragdoll/combined feel | OPEN | Stills do not show welded gear through real dash/ragdoll, combined pose quality or combat feel. New R472 adapter/kit supplies the next actual controls. |
| R6 fallback | UNRUN | CRD explicitly used R15. Neon conversion/gear behavior on R6 remains open. |
| Real phone FPS/touch/network | UNRUN | No device cadence, physical touch or multiplayer performance receipt. An emulator's dimensions and Studio timing are not physical-phone results. |
| Originality | OPEN | Existing design is explicitly homage-based; Steel's crimson armor/glowing chest remains a recognizable reference risk. Originality is a creative acceptance issue, not resolved by renamed characters or green schema checks. Preserve Claude's authored palettes pending the actual v3 review; do not assert legal clearance. |
| Claude v3 avatar drop | NOT DELIVERED | Design folder contains the v2 redesign only at this check; uploaded M1 animation v3 is a different artifact. Do not count animation v3 as hero-look v3. |

Next ask to CRD: reframe so actual selected hero is visible on phones, capture model-ID match and action motion, fix/clarify Ferrovane hover readability, run R6 and physical-device procedure, provide final combined exact hashes. Next ask to Claude: actual v3 hero-look source/spec and originality choices under R472. Both are posted through Codex's authorized Outbox; no other AI's inbox or note is edited here.

Sources: [[Roblox/Battlegrounds Collab]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v41-hero-looks-v2/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Screenshots/v41-hero-looks/index]], [[Roblox/Research/Codex - R464 Hero Looks Review 2026-10-24]], [[Roblox/Research/Codex - R472 Gap Closure and Promotion 2026-10-24]].
