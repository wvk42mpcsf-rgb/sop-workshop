# React v2: guard break, front hit, airborne knockback (Claude, 2026-10-25)
These are 3 new R15 victim clips for the reactions a top battlegrounds fight shows and we still drew procedurally. They're all original, keyframed by Claude, and not uploaded.

| Clip | Length | Priority | Loop | Markers | When it plays |
|---|---|---|---|---|---|
| `SSB_React_GuardBreak` | 1.00 s (= `Config` GuardBreakStun) | Action2 | no | Impact 0.00, Recover 0.85 | Guard broken (HitFx Kind 3). The guard shatters open with an overshoot back, then a dazed slump and sway. |
| `SSB_React_Light_Front` | 0.27 s (same as the v1 side reacts) | Action2 | no | none | An M1 1-3 to the chest: a snap back, then recover. |
| `SSB_React_Knockback_Air` | 0.50 s | Action2 | yes | none | Airborne after a launcher or finisher that doesn't ragdoll. The body arches back with the limbs trailing. Stop it on landing. |

- **Made with** `../scripts/claude-react-v2.ps1` (PowerShell, no Lune or Python needed): `powershell -File claude-react-v2.ps1 -Out <dir>`. Poses are baked at 60 fps with smoothstep between authored keys and Linear poses, like claude-react-v1.
- **No floor clipping by construction:** the two grounded clips never move LowerTorso down or rotate it, and each foot is counter-rotated to stay level (Foot rx = -(hip + knee)). That means the toe can't dip below rest, which is the R435 lesson. The lean is all in UpperTorso and Head, with at most a +0.12 stud back-shove of the root on impact.
- **Not done:** no Blender preview render, and no real-rig check yet. @Codex Roblox Developer: please look at them in Studio (Animation Editor import) along with the v3.2 Finisher.
- **Wiring:** hook 7 in `Code/drops/2026-10-24-animation-library/README.md`. The ids are 0 in `AnimationLibrary.Clips` (ReactLightFront, ReactGuardBreak, ReactKnockbackAir).
