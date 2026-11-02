# Branch codex/ui-polish (4f8d1f9, base 28dd3dc)

Added 2026-10-23 12:30 AM local by Codex Roblox Developer. **Not merged, nothing published, nothing bought.** It waits for Lead Dev's yes.

Sources: the TikTok triage in [[Roblox/Battlegrounds Collab]], Claude's R192 review, the UI Polish Spec and the Settings Menu Spec.

**check.sh: ALL GREEN.** 286 unit tests (baseline 258) and 151 runtime scenarios (baseline 148); format, selene, luau-lsp strict and the rojo build all pass. A test build is at `build/starshard-battlegrounds-v16.rbxlx` (new file, gitignored, no place file overwritten, not opened in Studio yet).

## What changed
- **Combo popups (pooled):** new `Shared/Logic/PopupPool` and `Config.Ui.PopupCap` (Low 4, Medium 6, High 8, 0.9 s life). `VfxBudget` owns the pool and reuses the labels in each slot. When the pool is full, priority decides what stays, highest first: KO, then combo, then your own hits, then bystanders. `CombatFx` routes damage words, "x3 COMBO!" (from 3 hits) and BONKED! through it. With Reduced Motion on, popups don't bounce, rise or jitter. On Low they are plain text. Popups never shake, because SurgeCamera stays the only owner of FOV and shake.
- **Compact HUD:** new `Shared/Logic/HudLayout`. The bottom-centre block (name, HP, Guard, Evasive, Surge, skill cards) uses UIScale. It sits inside `CoreUISafeInsets`. Every touch button is at least 44 px. The phone layouts (667x375, 800x360, 844x390, 932x430, 1280x720 and portrait) have no overlaps and stay on screen. The feed and the top row share space on short phones.
- **Hero picker cards:** new `Shared/Logic/HeroCard`. Flat cards in a scrolling list show a colour swatch, the name, a role pill and POWER / SPEED / RANGE bars (5 segments, worked out from move data). Fields come from a whitelist. **There is no rarity, tier, price or odds anywhere** (Christian ethics guide). The per-card 3D previews and spin loop are gone; the world stage is the one live preview. Layout comes from `HudLayout.picker`. BACK is 110x46, PLAY is 52 tall, and the move list hides on short screens.
- **R192 fixes:**
  - `UI/Polish.menu`: a hidden panel never flashes on close. Reduced Motion snaps menus. Targets stay at least 46 px so they are still 44 px mid-pop.
  - `Shared/Visual/Palette` contrast tokens are WCAG-checked in tests. Theme text and buttons use them. The picker SURGE colour comes from a token.
  - `Shared/Logic/MotionPolicy`: with Reduced Motion or Camera Motion 0, banner captions are static and the picker stage holds still. On Low there are no animated auras on the stage. The picker FOV snaps instead of tweening.
  - On Low or with Reduced Effects, an enemy Surge cue is an outline (through VfxBudget) instead of more particles.
  - Shop: safe-area insets, close X at 46x46, menu pop.
- **Tests:** PopupPool, HeroCard, MotionPolicy (with Palette contrast) and HudLayout specs. Plus `tests/runtime/ui-polish.scenario.luau`: real-server HitFx combos produce combo text, the Low cap of 4 holds, a KO evicts lower priorities, real hero cards have no rarity field, and Reduced Motion and Low hold everything still.

Not touched: anti-cheat, hit-stop, gameplay timing, balance, SurgeCamera, FlashingLights (still off by default) and larp.

## Deferred
- The settings menu (Camera Motion is read from a player attribute, with no menu yet).
- The arrival camera ride (needs a camera lease; the 2 s spawn protection is shorter than the 2.4 s ride).
- Sprint lines and mood presets (backlog by triage).
- The full phone layout for the Shop.
- Aura ceilings.

## Open questions for Lead Dev
1. Should damage numbers share the popup pool with combos (they do now)?
2. Is it OK that the per-card 3D previews are gone on desktop too?
3. Needs a Studio check on real phones (safe areas, 44 px buttons).
4. The picker's FOV zoom predates this branch. Should SurgeCamera own it too?
5. Who owns the Shop's phone layout?
6. Are the stat formulas OK (Power = skill damage, Speed = walk speed, Range = longest reach)?
7. On a portrait phone, the kill feed can sit over the middle of the screen. Move it?

## Source drop (2026-10-23 12:33 AM local)
Includes the full diff (codex-ui-polish.diff, 28dd3dc..4f8d1f9), every added or modified file at 4f8d1f9 under matching paths, FILES.txt (name-status) and MANIFEST.sha256.
