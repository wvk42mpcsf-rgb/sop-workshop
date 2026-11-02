---
tags: [roblox, starshard-battlegrounds, review, avatars]
owner: Codex
created: 2026-10-24 17:28 America/local
source: R464 in Lead Dev's AIs/Codex Inbox
status: static review complete; runtime and device acceptance open
---
# R464 — HeroLooksV2 review

Reviewed the delivered drop and the already-filed static audit at `Code/tools/reviews/r464/audit-result.json`; I did not rerun its parser or tests. The source schema check reports 15 roster entries, 174 gear parts (7–17 per hero), 25 permitted thin Neon candidates, unchanged aura values, and zero literal/schema errors against the verified 5c8a078 Mirror baseline. The review artifact's explicit scope excludes Luau/runtime/performance clearance.

| Check | Verdict | Evidence / remaining boundary |
|---|---|---|
| Hero and gear schema | **PASS (static)** | 15/15 hero IDs; fields, anchors, dimensions, colors and palette tuples passed the existing audit; 0 errors. CRD's v41 note reports 15/15 port parity and `check.sh` 760/249, matching e83b9f1. Those branch results are CRD's receipt, not a run in this review. |
| e83b9f1 / v40 source compatibility | **PASS (static separation); combined runtime NOT RUN** | v41 is based on e83b9f1. v40 changes joint/pose lookup in `RigJoint`, `Stance` and `CombatFx`; it does not change `Types`, `HeroLook` or hero appearance tables. The v41 branch is not itself a v40+v41 combined build, so check the eventual stack. |
| Part/performance cost | **REVIEW — device gate open** | 174 parts across the entire roster, +86 over the 88-part baseline; each gear part also gets a weld. Picker code has one selected world-stage preview, not 15 per-card rigs. A live character gets at most 17 extra parts; a 15-player worst case can reach 255 gear parts. Static object counts do not prove phone FPS. Use the R462 private-place device procedure. |
| Neon / flashing | **PASS (static material rules)** | 25 candidates total, all thin (smallest side <=0.35) and within HeroLook's runtime cap. R6 cap downgrades an excess candidate to plastic on nine heroes. Neon is a constant material, not an animated flash; existing Surge/contact VFX still use their existing flash/accessibility policy. |
| R451 VictimReaction | **PASS (no data/logic conflict); visual check open** | VictimReaction's pose/reduced-motion path does not read palette colors. The shared hit display separately uses attacker `glow` for HitVfx, so new palettes can alter spark/highlight accents. Check contrast and body-part occlusion in an actual fight; R451 pose acceptance remains separately gated on rig evidence. |
| R447 ContactFeedback | **PASS (no direct palette conflict); visual check open** | R447 contact ball receives the fixed hit-kind color, not hero palette. The landed-hit VFX alongside it uses attacker `glow`, so visual hierarchy/readability still needs review with settings. Keep the feature flag OFF until its own receipt clears. |
| Steel Genius palette | **KEEP AS DRAWN per Lead Dev** | The design note flags crimson armour plus chest glow as higher homage risk. Lead Dev's later direct instruction says to keep the v2 colors/palettes for v3; no recolor is made here. Keep the distinct original shapes/emblems guidance and disclose the flagged risk in presentation. |

## Minimal follow-up

- No schema or static Neon fix is indicated by the existing audit.
- Preserve all v2 palettes, including Steel, per Lead Dev's later direction; Claude's v3 work should add detail without recoloring.
- Before visual acceptance, check every hero in the picker and a real fight, with particular attention to R451 victim readability, R447 contact-vs-attacker-glow distinction, reduced-motion/flashing settings, and the higher player-count device case. Capture real-phone FPS separately; emulator results are not phone results.
- When v40 and v41 are eventually combined, rerun the combined checks and retain flags OFF until feature-specific runtime receipts clear. No combined build, Studio session, or device test was performed for this note.

**Disposition:** R464 static-data review passes with runtime/performance acceptance explicitly pending. The earlier static audit is preserved and credited; this note records the compatibility and palette-read interpretation it did not cover. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r464/audit-result.json]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v41-hero-looks-v2/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v40-pose-joints/BRANCH]], [[Roblox/Research/Codex - R462 Rig and Phone FPS Plan 2026-10-24]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Design/Claude - Hero Avatar Redesign 2026-10-24]].
