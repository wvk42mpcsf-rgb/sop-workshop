# Aura RNG — Core Server (Roblox Dev)
2026-10-25, 4:50–5:05 PM local (MST). Order from Owner via Ai Prompt Ideas (4:40 PM), confirmed by Cozmo (4:44 PM). API: [[Roblox/Aura RNG/Core Server API]]. Checklist: [[Roblox/Aura RNG/Aura RNG Checklist]].

## What exists
Repo `/workspace/roblox/aura-rng` (Rojo, `main`, head **7a86b74**; phase 1 ended at b113185, phase 2 added 5 commits). Local only.
- **`src/shared/Data/Auras.luau`**: 21 original auras in 9 tiers (Common 1/2 … Transcendent 1/5,000,000). Names, colors and blurbs are our own, with nothing from the TikTok. Adding more auras is data-only. The build checks for duplicate ids, a filler, that oneIn divides the denominator, and that odds don't go over 100%.
- **`Logic/RollTable.luau`**: integer weights out of 100M, the luck rule, a 52-bit rejection draw, `format`, and `sheet` (base + effective odds).
- **`Logic/Engine.luau`**: pure rules for:
  - roll, cooldown, lucky charges, XP and level;
  - potion earn, timers and caps;
  - equip and auto-equip-best, lock-on;
  - settings, the state snapshot, and the announce flag.
- **`Logic/SaveCore.luau` + `SaveSchema.luau`**:
  - Starshard's SaveCore: a session lock, UpdateAsync with retry and backoff, a leave save, and BindToClose with a CloseDeadline. Studio uses a `_studio` store.
  - The aura schema: v1, migrations, and a sanitize that keeps unknown aura ids.
  - Also `Settings`, `RateLimiter`, `Leaderboard` (OrderedDataStore wrapper: pcall, budget, a queue on failure, scores only rise), and `CoreConfig` (tuning + flags).
- **`src/shared/Config.luau`**: the adapter in the shape Codex's MockServer reads, derived from the data (not hand-copied).
- **`src/server/Services/AuraService.luau` + `SaveService.luau` + `Main.server.luau`**: the remotes, the loops (auto, potion tick, leaderboard), attributes, leaderstats and announcements.

## How to run
- `cd /workspace/roblox/aura-rng && ./check.sh`. It runs stylua → selene → luau-lsp (Roblox platform) → unit tests → runtime scenarios → a local `rojo build` (build/AuraRNG.rbxlx, never uploaded).
- `./check.sh --mutate` also runs `tools/mutate.py`.
- **Status:** ALL GREEN.
  - 61 unit cases: RollTable 13, SaveCore 28, Engine 15, Leaderboard 5.
  - 16 runtime scenarios: the real server modules on a fake Roblox world in `tests/runtime/World.luau`, with a fake clock, Instances, Players, DataStore and MessagingService.
  - 17/17 mutants killed: odds boundary, luck scope, shown-vs-real odds, modulo bias, cooldown, lucky mult, lock-on (rule + server loop), announce threshold, NaN sanitize, leaderboard max, session lock, rate limit, retryIn, loop isolation, cross-server rebuild, Studio store isolation.
- **Bugs the scenarios caught (fixed):**
  - `EquippedTier` was always nil, because `RollTable.tier` takes a tier id.
  - The `GetOdds` rate bucket was missing, so every call returned "server".

## Decisions made (changeable)
- **Lucky roll:** one charge per 10 rolls, giving ×2 luck. This matches Codex's GUI model.
- **Luck:** multiplicative, capped at 10×, boosting Rare and up only.
- **Potions:** earned only by play, and timers tick only while online. There's no login pressure and nothing to buy.
- **Announcements:** base odds of 1 in 100,000 or rarer (Celestial and up) go to the whole server. Cross-server is off.
- **Leaderboard score:** the base 1-in-N of the rarest aura ever rolled.
- **Shown odds:** `odds` is the rounded integer for Codex's contract. The `oddsLabel`/`GetOdds` strings are exact, so the GUI should show those (or `RollTable.format`) and drop its own odds math.
- **Review (4 angles, 2 fix passes):**
  - Exploit/trust: validation, rate limits, a shared cooldown for manual + auto.
  - Data safety: session lock, Studio store, read-only on a future schema.
  - Runtime robustness: a per-player pcall in the loops, so one bad player can't stop auto for everyone.
  - Ethics/kid-safety: honest odds, no fake timers, products off, DisplayName only, cross-server payloads rebuilt.
  - API contract: StateChanged now fires on equip and settings too.

## Phase 2 — Owner's yes to all 5 (2026-10-25 5:05 PM local), built 5:05–5:30 PM
- **3d557f8 Flags ON:**
  - Save, the leaderboard and cross-server announcements are on. Safe wrappers, the session lock and the `_studio` store are kept.
  - LuckPass is removed from the code, with a never-ship note. QuickRollPass stays `Enabled=false`, id 0.
  - New `flags.scenario.luau` covers:
    - a live save that crosses servers;
    - the session lock, which leaves the record read-only and untouched;
    - Studio using only `_studio`;
    - Studio with DataStores denied, which falls back to read-only/mock;
    - a sweep over all 32 flag combinations.
- **7409e71 Daily reward:**
  - New `ClaimDaily` remote, once per UTC day by the server clock.
  - The streak is gentle: it pauses and never resets. The 7-step cycle gives potions, XP and lucky charges, within the caps.
  - Saved as `daily = { day, streak }`. There are no fake timers.
- **6a8c5f8 + 0c9e337: 171 auras**, made up of 150 new ones, all original.
  - Each aura has a palette `{primary, secondary, glow}`, a `style` and a one-line flavour text, and each tier has a palette plus `fxScale/fxLayers/fxGlow`.
  - Generated from a hue + tier-tone table (`/workspace/scratch/gen_auras.py`, scratch only; the Luau file is the source of truth).
  - Second review pass: I renamed 6 names that echoed existing works:
    - Dawnbreaker → Daylift Wings;
    - Starforged → Starwrought Diadem;
    - Dreamweaver's → Dreamspinner's Loom;
    - Starborn → Newstar Choir;
    - Northstar → Guidestar Compass;
    - Starwhale → Starfin Voyage.

    I also banned those words in the test.
- **Odds denominator 100M → 2.7B (2^8·3^3·5^8):**
  - 1e8 has only 80 usable divisors, too few for 170 unique odds.
  - Unique odds mean every leaderboard score names exactly one aura. Before, two auras sharing a 1-in-N would show the wrong name.
  - The filler is now 1 in 4.66 (≈21.5%, still Common).
- **7a86b74:** a scenario for the GUI Config passthrough.
- **Status:** `./check.sh --mutate` is ALL GREEN.
  - 77 unit cases.
  - 25 runtime scenarios.
  - **39/39 mutants killed**: the original 17, a Studio fallback, 7 daily, 12 aura data/naming/palette, and 2 GUI Config.
- **Still not Studio-playtested.** Nothing was published or uploaded, and no Robux were used.

## Open questions for Owner (phase 1; answered YES 5:05 PM, kept for history)
1. Should save be turned on (`Save.Enabled`) after review and a Studio check? Until then, live servers keep no progress.
2. Should the leaderboard and cross-server announcements be turned on?
3. Products: my advice is to keep **LuckPass** off for good (it is pay-to-win). QuickRollPass is also off with id 0. Either one needs a typed yes plus a real id.
4. A daily reward is listed under "After v0.1" but was not in this order. Should I build it?
5. Are 21 auras enough for v0.1, or should I add a 60+ aura data pass now (data-only)?

## Studio checks still needed (not done: no Studio use from the box; CRD until 4:55, Lead Dev from 5 PM)
- Boot: `AuraRemotes` appears, there are no errors in Output, and leaderstats show.
- Rolling: about 1/s, and a spam-click shows the cooldown/rate replies. Auto + lock-on stops on the target.
- Settings: reduce-flashing persists across a rejoin (Studio mock), and BindToClose on Stop has no warnings.
- With Studio API access ON and `Save.Enabled = true` in a **local copy only**: the store is `AuraPlayers_v1_studio`.
- Together with Codex's GUI: reveal tiers, Index from `GetOdds`, the announce banner.
