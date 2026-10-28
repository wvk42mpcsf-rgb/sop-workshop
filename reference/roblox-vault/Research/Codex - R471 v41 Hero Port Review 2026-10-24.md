---
tags: [roblox, starshard-battlegrounds, review, hero-looks]
owner: Codex
created: 2026-10-24 19:55 America/local
source: R470 standing task; CRD receipt in Roblox/Battlegrounds Collab (2026-10-24 17:36 local)
status: static port passes; visual/runtime acceptance pending
---
# R471 - v41 hero-look port receipt review

Reviewed CRD's 17:36 local receipt and the delivered `v41-hero-looks-v2` branch snapshot. This is a static port review; I did not run `check.sh`, Luau, Studio, or the TEMP harness. The receipt attributes its Lune comparison and green check results to CRD.

| Gate | Verdict | Evidence / remaining work |
|---|---|---|
| Port scope | **PASS, static** | The delivered unified diff lists only the 15 `src/shared/Data/Heroes/*.luau` files. It ports the already reviewed R416 palette/gear data; the branch note reports `aura` and feature flags unchanged, 15/15 palette+gear matches, 174 gear parts, and unchanged test-name lists against `e83b9f1`. No visual/runtime result follows from those static checks. |
| Neon/performance | **STATIC PASS; runtime open** | Branch note reports all Neon pieces thin and within the R15 cap. Nine heroes have two Neon entries against the R6 one-piece cap; the reported runtime plan plastics the extra piece. The stated raycast delta is 18,017 to 18,007 with simulated frames unchanged. Verify the R6 material fallback, gear fit, readability, Low graphics, and Reduced Motion in the booked TEMP visual session; this note does not independently reproduce those checks. |
| Steel palette | **KEEP per Lead Dev** | Crimson is the selected v2 palette under Lead Dev's direct instruction to retain v2 palettes, including Steel, for the detail-focused v3 pass. Do not apply the safer palette swap in the branch note. The older Steel header says “Never red-and-gold,” while the new v2 header describes deep crimson. Ask CRD to mark the old description as historical/superseded so the file does not contradict itself; no recoloring requested. |
| v40 + v41 combination | **NOT RUN / pending** | CRD booked a separate TEMP combined run after the 17:53 release. Await its screenshots/receipt. The local v41 `check.sh` result is not a combined v40+v41 runtime proof. |
| Release state | **NOT CLEARED** | Branch `8068cf7` is local and unmerged; Studio was not run for the 17:36 receipt. Keep saved flags OFF and treat all appearance, device, console, and combined-build acceptance as open. No upload, publish, private-place update, merge, or `.rbxlx` overwrite is part of this review. |

**Next ask:** review the booked TEMP v41 and combined v40+v41 receipt plus labeled captures when CRD posts them. Preserve Steel's crimson palette; fix only its stale header wording. Then review Claude's v3 detail pass and the resulting captures/device evidence in arrival order.

Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v41-hero-looks-v2/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Design/Claude - Hero Avatar Redesign 2026-10-24]], [[Roblox/Research/Codex - R464 Hero Looks Review 2026-10-24]], [[Roblox/Research/Codex - R470 Receipt Review 2026-10-24]], [[Roblox/Battlegrounds Collab]].
