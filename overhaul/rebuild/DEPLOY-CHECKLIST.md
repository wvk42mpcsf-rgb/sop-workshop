# SOP deploy prep checklist (authored Sat Dec 12 ~05:33 ET, R11)

State: rebuild modules are authored and block-balanced but NOT deployed; live place
untouched. Luau execution on the Open Cloud key returns 403 (scope missing), so
live-side verification cannot run from here yet. Nothing publishes until Nguyen says so.

## Staged artifacts ready for import (rebuild/src/)
1. PillarManager.lua (196 ln) - 3 pillar systems consolidated
2. WaterSystem.lua (158 ln) - 4 water scripts consolidated, rise 120s, #FF6600 flash at 52%
3. RoundDirector.lua (303 ln) - RoundSystem + SOPRoundStartV2, contracts kept
4. BlessingManager.lua (119 ln) - blessing orchestrator, legacy remote names kept
5. UIManager.lua (124 ln) - one skin + animator for 13 dup scripts
6. ItemStatusFX.lua (285 ln) - freeze/honey/rewind/bees+shell/fear/ghost, DI
7. ItemPlaced.lua (~190 ln) - placed infra + TNT countdown + Golden Apple, DI
8. ItemRegistry.lua - frozen catalog access point (requires ItemDefs hook chain)

## Open Cloud key gaps (route-around logged, needs Nguyen)
- No Luau execution scope: cannot run read-only census in the live place, cannot
  import scripts server-side, cannot run verify-after-deploy steps from here.
- No asset endpoints on the connector: image import for the ASSETS phase is blocked;
  generated art sits in assets/ ready to upload once the key has asset scopes.
- Fix is a new key with opencloud.script-execution + asset scopes, saved via the
  connector setup form. Until then deploy step 5 stays STAGED, not DONE.

## Deploy order once the key allows (verify after each step, never batch)
1. Import ItemRegistry.lua + ItemPlaced.lua + ItemStatusFX.lua (leaf modules, no behavior change until wired)
2. Import PillarManager + WaterSystem (still dormant until RoundDirector requires them)
3. Import RoundDirector, disable legacy RoundSystem.server + SOPRoundStartV2.server, verify one round in Test
4. Import BlessingManager + UIManager, retire DarkSkin/ButtonAnimator copies in batches of 2
5. GUI + visual pass only after Nguyen OKs the HUD geometry spec (design-sheet rule)
6. Rollback at any step: restore the prior script from backup/ (587 scripts, SHA-verified)

## Known-risks to flag in the digest
- The 1e9 health item: RoundDirector restores real max at GO behind a flag; needs one live look to settle.
- BotAI.lua is 82KB and stays for now (works, not blocking); note for a later pass.
- 17 SHA-mismatched scripts in the backup (vs snapshot) are diffs since Nov 29, not corruption - logged, nothing acted on.
