# SOP modular rebuild plan (authored Sat Dec 12 ~01:35 ET, from v1405 snapshot)

Visual identity locked first (per Nguyen's brief, visual-first):
- Look: bubbly-saturated-cartoon, Anime Vanguards / TDS energy. Native materials only: SmoothPlastic solids, Neon glow, Glass 0.7 transparency. Saturated Future/ShadowMap lighting, clean atmosphere.
- Telegraphs: orange #FF6600 flash at 52% water rise; 2.5s pillar-sink telegraphs.
- Characters: classic R6, 5 studs (2 legs, 2 torso, 1 head), flat-front heads with 2D decals, zero organic/melted meshes.
- UI: FredokaOne everywhere, thumb-friendly mobile layout, zero overlap, scale-pop tweens, compact perimeters.
- Palette: Chronos #1B263B #F8F9FA #D4AF37 #00C8D8.
- Terminology: "Blessing", never "power"/"kit".

## Consolidation map (old -> new module in rebuild/)
- PillarManager.lua  <- ClosingPillars.server + PillarCollapse.server + PillarMotionNov15 + getPillarPlatforms logic in RoundSystem
- WaterSystem.lua    <- SOPWaterDecorRise.server + WaterTerrain.server + WaterDeath.server + WaterImmune.lua; #FF6600 flash at 52%, 2.5s telegraphs
- RoundDirector.lua  <- RoundSystem.server (1125 lines) + SOPRoundStartV2.server (single round loop, one guard-wrapped iteration, no TEST_MODE branching left in shipped path; TEST_MODE stays true per Nguyen: single-player rounds OK, bots fill pillars)
- BlessingManager.lua <- KitHandler.server + KitAbilityHandler.server + KitMorph/KitRigs wiring (one registry, per-Blessing ability modules; keep Animate rigs)
- ItemSystem core    <- ItemHandler.server (775KB) split into ItemCatalog + ItemEffects_<family> modules; merge the 8 PillarItems*Server patches and 12 ExtraDefs_Nov* into the catalog as data, not code layers
- UIManager.lua      <- StarterGui rebuild: single DarkSkin/ButtonAnimator source module referenced by all GUIs (replaces 8 + 5 copies); FredokaOne HUD, thumb zones, scale-pop tweens
- Cleanup            <- ServerStorage/ZeroScript|RobloxScript|StarCode memory blobs (backup on file) deleted from rebuild tree only after live verification

## Constraints
- One visual identity across models, GUI and arena.
- Deploy: incremental, verify each step, never publish unverified, nothing without backup (backup/scripts has all 587).
- Live-place ops blocked tonight: Luau execution key scope 403. All rebuild work is authored + unit-sanity-checked offline; staged for Nguyen's key fix / go-ahead.

## Style reference use
sop-visual-refs: ui-styles (69 imgs), style-refs (293), game-refs (602) for the bubbly-saturated look; vfx for telegraph flashes; roblox-docs for API correctness. Nguyen approves design sheets before any visual build (standing rule; overnight grant covers in-place restyles, moves still need his OK).
