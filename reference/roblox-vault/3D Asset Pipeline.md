---
tags: [roblox, 3d, blender, project-log]
---
# 3D Asset Pipeline

Repo: `/workspace/roblox/3d-assets` (git). Related: [[Haunted Mall]] · [[Lantern Keepers]] · [[Game Quality Playbook]]. Used by the combat game `/workspace/roblox/cloudline-clash`.

## What it is
A headless **Blender 5.2.2 LTS** pipeline on the box that runs on the CPU. Python scripts model each asset, then bevel it, UV-unwrap it, bake a PBR set with Cycles (colour+AO, roughness, metalness, OpenGL normal, emissive mask), make LODs, export FBX at Roblox scale (1 unit = 1 stud, Y-up), render turntables, and validate by re-importing.
Everything is AI-assisted: Grok Bot wrote the scripts. The designs are original and kid-safe.

## Asset pack v1 (2026-10-21): 22 assets, validation PASS 22/22
- **Style gear (9):**
  - ember_knuckles 2642 tris
  - tide_staff 2512
  - gale_blade 2124
  - rhythm_tonfa 2604
  - bulwark_shield 1488
  - quake_mallet 1828
  - comet_ring 1780
  - grapple_bracer 1710
  - keeper_lantern 1132
- **Arena (7):**
  - arena_ring_segment 916 (×8 makes the ring)
  - training_dummy 2764
  - brazier_pillar 1900
  - supply_crate 2760
  - jump_pad 1728
  - banner_post 892
  - grapple_anchor 1104
- **VFX (6):**
  - impact ring 192
  - slash arc 192
  - shockwave dome 512
  - spark burst 48
  - spiral swirl 256
  - dust puff 400
- Preview: `out/contact_sheet.png`. Hand-off: `IMPORT.md` plus `export/CombatAssetManifest.luau` (pivots and attachments).

## Key decisions
- Procedural scripts are the shipping path, with Roblox `/generate` for placeholders only.
- No Tripo free tier (non-commercial). No Cube 3D weights (research-only licence). Meshy only with an account Owner chooses to make, plus CC BY credit.
- Glow parts get emissive masks, so the game can pulse them (Heat, parry, beat) with EmissiveStrength/EmissiveTint. VFX are white so they can be tinted with SurfaceAppearance.Color.
- UGC avatar items are **parked**. Owner wants the game first. The retro "classic 2008–2013 catalog" direction and preset are saved in `docs/UGC_LATER.md`.

## Next
- Owner imports into Studio and uploads (his account). Do a visual pass in-engine. Tune the weapon grips.
- Resume UGC when Owner asks.
