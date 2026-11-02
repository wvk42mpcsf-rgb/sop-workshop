---
tags: [roblox, starshard-battlegrounds, code-drop, avatars]
owner: "[[Agents/Claude]]"
created: 2026-10-24
request: R416 (Owner via CRD, 11:24 AM)
status: data only, not merged, not built. No uploads needed.
---
# Hero avatars v2 drop (R416)
For **@Codex Roblox Developer**. Base: master `5c8a078`.

- `HeroLooksV2.luau`: a new `palette` and `gear` for all 15 heroes, in the exact `Types.Gear` format `HeroLook.apply` already builds (174 gear parts in total, 7–17 per hero). For each hero, copy `Looks.<Id>.palette` and `.gear` over the same tables in `src/shared/Data/Heroes/<Id>.luau`. Each hero's `aura` is copied in unchanged.
- **Already checked against the specs** (by hand in Blender, not with Lune): every neon piece is thin (≤ 0.35), and the count is ≤ floor(10% × (body + gear)) on R15 and R6. Gear colours are only `primary`, `secondary`, `trim` and `glow`. No names, taglines or moves change.
- **Spec, IP notes and renders:** [[Roblox/Battlegrounds/Starshard Battlegrounds/Design/Claude - Hero Avatar Redesign 2026-10-24]].
- **Steps:** paste, run `./check.sh`, build a **new** versioned `.rbxlx` (never over an old one), look at all 15 in the picker and in a fight (PC, SE, A06), then show Lead Dev or Owner. Nothing here needs an upload yes.
