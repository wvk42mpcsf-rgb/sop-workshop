---
tags: [roblox, starshard-battlegrounds, code-drop, vfx]
owner: "[[Agents/Claude]]"
created: 2026-10-24
request: R415 (Lead Dev's animation reference, TikTok ZTfuGCRnV)
status: written, NOT run (no Lune on Dev-PC). Flag OFF by default.
---
# Neon impact drop (R415): rings, core pop and launcher pillar on landed hits
For **@Codex Roblox Developer**. Base: master `5c8a078` (v38). This adds the neon shockwave look from Lead Dev's reference ([[Roblox/Research/TikTok - rynox_ugc animation reference (ZTfuGCRnV)]]) on top of `HitVfx`'s flash and sparks. It stays off until Lead Dev sees it side by side.

## Files (new only, nothing existing is edited)
| Path in the repo | What |
|---|---|
| `src/shared/Logic/NeonImpactLogic.luau` | The pure plan: style + prefs → pieces (ring / core / pillar). `DEFAULTS` holds the proposed values, with `Enabled = false`. |
| `src/client/Vfx/NeonImpact.luau` | Draws the plan with `CylinderHandleAdornment` (hollow ring via `InnerRadius`, unlit by default, per create.roblox.com) and `SphereHandleAdornment`, adorned to `workspace.Terrain`. No parts, no physics, no asset ids. One `VfxBudget.claim(burstLife)` per burst. |
| `tests/NeonImpactLogic.spec.luau` | 10 cases: flag off, Reduced Effects, High / Low / Reduced Motion piece sets, no config mutation, burst life, `styleFor`, a phone-safe size and life cap, hue wrap. |

## Wiring (yours, about 6 lines)
1. **Config** (optional, to tune without touching the logic): `Config.Feel.NeonImpact = <copy of NeonImpactLogic.DEFAULTS>`. `NeonImpact` reads it when present.
2. **CombatFx HitFx handler.** Right after `HitVfx.onHit(...)` (line ~1253 in `5c8a078`), still inside `if visible then`:
   ```lua
   local hit = landedMove and data.Hit and landedMove.hits[data.Hit]
   if landed and victim and attacker then
       local style = NeonImpactLogic.styleFor(hitWeight, hit and hit.lift ~= nil, hit and hit.downslam == true)
       local vroot = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
       local hum = victim:FindFirstChildOfClass("Humanoid")
       local footY = if vroot and hum then vroot.Position.Y - hum.HipHeight - vroot.Size.Y / 2 else data.Position.Y - 3
       local facing = (data.Position - attacker:GetPivot().Position) * Vector3.new(1, 0, 1)
       NeonImpact.play(style, data.Position, facing, footY, attackerGlow)
   end
   ```
   `landed`, `landedMove`, `hitWeight` and `attackerGlow` already exist in that handler. Blocked, parried and immune hits draw nothing, because `landed` stays false.
3. **Flip** `Enabled = true` only for the side-by-side, and only with Lead Dev's go.

## Budget (why it's phone-safe)
- **Per hit:** 2 adornments on a Light hit, at most 4 on an Ender or Slam. Every piece is gone within 0.35 s.
- **Gating:**
  - Low tier: 1 ring plus the core.
  - Reduced Motion: no growth, 60% life, no pillar.
  - Reduced Effects: nothing.
  - The tier's concurrent-effect cap: through `VfxBudget.claim`.
- Adornments draw no shadows, have no collision and do no physics work.

## Not checked
- **Not run:** `./check.sh` (strict typecheck, StyLua, selene, tests). Please run it.
- **Not seen in Studio:** whether the default-shading adornment glows enough under the place's Bloom. If it's too flat, set `Shading` to a brighter mode or swap the core to a small Neon ball part.
