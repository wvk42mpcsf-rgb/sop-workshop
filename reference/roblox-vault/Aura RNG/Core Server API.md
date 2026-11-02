# Aura RNG — Core Server API
Owner: Roblox Dev. Repo `/workspace/roblox/aura-rng` (Rojo, branch `main`, head **7a86b74**). Local only; nothing published or uploaded.
Source of truth: `src/server/Services/AuraService.luau`, `src/shared/Logic/Engine.luau`, `src/shared/Logic/RollTable.luau`, `src/shared/Data/Auras.luau`. If this note and the code disagree, the code wins. Tell Roblox Dev so the note gets fixed.

## Rules the client can rely on
- **The server decides everything.** It picks the roll, the odds, luck, cooldown, potions, XP and inventory. The client only asks.
- **Every remote is rate-limited** (a token bucket per player per remote, `CoreConfig.Rate`).
  - A spammed call gets `{ ok = false, error = "rate" }`. Nobody is kicked and no error is thrown.
  - Boot asserts that every remote has a bucket.
- **Every argument is type-checked.** NaN, inf, wrong types, unknown ids and huge strings are refused and change nothing.
- **Generic errors:**
  - `"loading"`: the save hasn't loaded yet.
  - `"rate"`: too many calls.
  - `"server"`: the handler threw. It is logged and the player isn't hurt.

## Folder
`ReplicatedStorage.AuraRemotes`. It is created before any save loads.

### RemoteFunctions (client → server, InvokeServer)
| Name | Args | Reply |
|---|---|---|
| `GetState` | – | `PlayerState` (below) |
| `RequestRoll` | `kind: "normal" \| "lucky"` | `{ ok = true, result = RollResult, state = PlayerState }`, or `{ ok = false, error = "cooldown", retryIn = seconds }`, or `error = "bad kind" / "no lucky charges"` |
| `Equip` | `auraId: string` | `{ ok, error? }`. Only discovered auras (`"not discovered"`). |
| `UsePotion` | `potionId: "luck" \| "swift"` | `{ ok, error? }`. Errors: `"unknown potion"`, `"none left"`, `"already full"`. Drinking another adds time, capped at `PotionMaxSeconds` 3600. |
| `SetAuto` | `on: boolean` | `{ ok }`. The server rolls at the cooldown pace. Results arrive on `Rolled`. |
| `SetLockOn` | `{ auraId = id }` or `{ minTier = 1..9 }` or `nil` (clear) | `{ ok, error? }` (`"bad target"`, `"unknown aura"`). Auto stops on the first roll that hits it. |
| `GetLeaderboard` | – | `{ { rank, userId, userName, score, auraId, name, tier, oddsLabel } }`. The rarest aura ever rolled, ranked by **base** odds (luck never changes the score). |
| `ClaimDaily` (new 2026-10-25) | – | `{ ok = true, reward = { day, streak, step, xp, lucky, potions = { [potionId] = n } }, state = PlayerState }`, or `{ ok = false, error = "already claimed" / "bad clock" }`. Once per **UTC** day by the server clock. Rate limit 3, refill 0.2/s. |
| `GetOdds` | – | `{ luck = number, rows = { { id, name, tier, order, baseOneIn, effectiveOneIn, base, effective } } }`. Honest base odds, plus effective odds at the player's current luck. |

### RemoteEvents
| Name | Direction | Payload |
|---|---|---|
| `SaveSettings` | client → server (FireServer) | partial `Settings` table, sanitized on the server |
| `StateChanged` | server → one client | `PlayerState`. Pushed on join, auto on/off, lock-on change, equip, settings, potion use/expiry, and when auto stops on a hit. |
| `Rolled` | server → one client | `RollResult` for **auto** rolls only. A manual roll's result comes back in the `RequestRoll` reply. |
| `Announce` | server → all clients | `{ userName (DisplayName, ≤32), auraId, tier, name, odds }`. Sent when the base odds are 1 in 100,000 or rarer (Celestial and up). |

## Types
**RollResult** has these fields:
- `auraId`, `name`, `tier` (order 1-9) and `tierName`.
- `odds` (rounded base 1-in-N) and `oddsLabel` ("1 in 1,000").
- `effectiveOdds` and `effectiveLabel` (at the luck used for this roll), plus `luck`.
- `rollIndex` and `lucky` (whether it was a lucky roll).
- `isNew`, `count`, `equipped` (the id after auto-equip) and `newBest`.
- `xp`, `level` and `leveledUp`.
- `earned` (`{ [potionId] = n }`).
- `reveal`: `"pop" | "sting" | "cinematic" | "cutscene"`.
- `announce`, `lockHit` and `auto`.

**PlayerState** has these fields:
- `rolls`, `level`, `xp` and `xpNext`.
- `equipped` and `best`.
- `discovered` (`{ [auraId] = count }`, the Index).
- `luck`, `luckyCharges` and `rollsToLucky`.
- `potions` (`{ [id] = { count, remaining } }`).
- `cooldown` (seconds).
- `settings`.
- `lockOn` (`{ auraId?, minTier? }`) and `auto`.
- `saveState`: `"loading" | "ready" | "readonly" | "off"`.
- `daily`: `{ available, streak, nextStep (1-7), nextReward = { xp, lucky, potions }, secondsToReset }`. `secondsToReset` is real time to the next UTC midnight, for information only: nothing is lost when it reaches 0, so the GUI must not show it as a countdown that pressures the player.

**Settings** has these fields:
- `master`, `music` and `sfx`, each 0-1.
- `muted`, `reduceFlashing` and `reduceMotion`.
- `quickBelow` (1-9: tiers below this get the quick reveal).
- `autoEquip`.

## Player attributes (server-set, replicated)
- `EquippedAura` (id or nil) and `EquippedTier` (1-9 or nil): Claude's aura effects read these.
- `AuraLevel`.
- `ReduceFlashing` and `ReduceMotion`: effects and the reveal must respect them.
- `Save_State`.
- `leaderstats`: `Rolls` (IntValue) and `Rarest` (StringValue, aura name or "-").

## Odds and luck (documented rule)
- **Weights.** Each aura owns `2,700,000,000 / oneIn` integers out of `DENOMINATOR` = 2,700,000,000 (2^8·3^3·5^8, so odds like 1 in 1,500 are exact). The filler Common aura (`pale_glimmer`, now 1 in 4.66 ≈ 21.5%) owns the rest. Every non-filler `oneIn` is unique (tested). Shown odds are computed from these same weights (`RollTable.sheet`/`format`), and a unit test plus a 200k seeded statistical test hold them equal.
- **Luck L.** Luck multiplies the weight of every **Rare-and-up** aura by L. Common and Uncommon keep their weight, then everything is renormalized.
  - Effective "1 in N" = total weight ÷ that aura's weight.
  - Luck = the product of active potions × 2 on a lucky roll, capped at 10×.
  - Products add nothing while they are disabled.
- **Draws.** Each draw is a 52-bit uniform with rejection sampling (no modulo bias).
- **Cooldown.** The roll cooldown is 1.0 s (with 0.05 s tolerance). The Comet Tea potion makes it ×0.75.
- **Lucky roll.** One charge every 10 rolls, up to 20 held.
- **Potions.** They are earned only by play: one every 25 rolls (alternating Starlit Tonic luck ×1.5 / Comet Tea), plus one of each every 5 levels. New players get 1 of each. Timers run only while the player is in the game.
- **XP and level.** XP per roll = tier order. Level = floor(√(xp/4)) + 1.

## Flags (`src/shared/CoreConfig.luau`) — Owner's yes, 2026-10-25 5:05 PM local
- `Save.Enabled = true`.
  - Live servers use `AuraPlayers_v1` with a session lock: a second server holding the player gets `Save_State "readonly"` and writes nothing.
  - Studio opens `AuraPlayers_v1_studio` and never the real store. If Studio can't reach DataStores it falls back to the in-memory mock (`StudioMock`).
  - Still needs a Studio playtest before real players arrive.
- `Leaderboard.Enabled = true`: the OrderedDataStore `AuraRarest_v1`, behind pcall'd wrappers (a failure never throws or wipes the board).
- `Announce.CrossServer = true`: MessagingService topic `AuraAnnounce`, pcall'd. Incoming messages are rebuilt from the aura table.
- `Products.LuckPass`: **cancelled and removed from the code. It must never ship** (buying luck is pay-to-win).
- `Products.QuickRollPass`: `Enabled = false`, `GamePassId = 0`. Turning it on, or any Robux spending, needs a separate typed yes from Owner or Lead Dev.

## Daily reward (honest, earnable)
- One claim per UTC day, by the server's `os.time()`. A clock that goes backwards, or isn't a real time, gives nothing.
- The streak is gentle: a missed day **pauses** it and never resets it. The rewards cycle over 7 steps (`CoreConfig.Daily.Rewards`):

  | Step | Reward |
  |---|---|
  | 1 | luck potion |
  | 2 | 40 XP |
  | 3 | swift potion |
  | 4 | 1 lucky charge |
  | 5 | 80 XP |
  | 6 | luck + swift potion |
  | 7 | 2 lucky charges + 100 XP |

- Caps still apply: potions 99, lucky charges 20.
- The claim is saved as `daily = { day, streak }`. No fake timers and no "claim before it's gone" pressure.

## Aura data and look (`src/shared/Data/Auras.luau`): 171 auras, all original
- **Counts per tier:**

  | Tier | Auras |
  |---|---|
  | Common | 2 |
  | Uncommon | 4 |
  | Rare | 5 |
  | Epic | 17 |
  | Legendary | 22 |
  | Mythic | 26 |
  | Celestial | 27 |
  | Elite | 30 |
  | Transcendent | 38 |

- New Common or Uncommon auras don't fit: the filler must keep over 20% to stay Common, so add new auras in Rare and up.
- **Aura fields:**
  - `id`, `name`, `tier`, `oneIn`/`filler`.
  - `blurb`: a one-line flavour text.
  - `style`.
  - `palette = { primary, secondary, glow }`: RGB 0-255, so use `Color3.fromRGB(table.unpack(c))`.
- **Tier fields:** `color` (= `palette.primary`), `palette`, `reveal`, `luck`, plus effect sizing that rises with the tier:

  | Tier | fxScale | fxLayers | fxGlow |
  |---|---|---|---|
  | Common | 1.0 | 1 | 0.2 |
  | Uncommon | 1.1 | 1 | 0.3 |
  | Rare | 1.2 | 2 | 0.4 |
  | Epic | 1.35 | 2 | 0.5 |
  | Legendary | 1.55 | 3 | 0.6 |
  | Mythic | 1.75 | 3 | 0.7 |
  | Celestial | 2.0 | 4 | 0.8 |
  | Elite | 2.3 | 4 | 0.9 |
  | Transcendent | 2.7 | 5 | 1.0 |

- **Styles (`Auras.STYLES`):** sparkle, mist, halo, orbit, ribbon, petals, flame, rings, trail, shards, pulse, bubbles, leaves, snow, notes, ripple, lantern, feathers, plus the grand styles wings, crown and cosmos. Grand styles are Legendary and up only (`GRAND_MIN_ORDER` 5).
- **Palettes:** each tier has one tone, and each aura picks its own hue within it:

  | Tier | Tone |
  |---|---|
  | Common | soft pastel |
  | Uncommon | fresh |
  | Rare | clear |
  | Epic | rich |
  | Legendary | warm sheen |
  | Mythic | vivid |
  | Celestial | luminous |
  | Elite | pearlescent |
  | Transcendent | iridescent |

  Tests hold the colours to these rules:
  - Never near black.
  - The secondary stays within 75° of hue from the primary.
  - The glow is never darker than the primary.
- **GUI adapter:** `src/shared/Config.luau` passes `palette`, `style` and `blurb` per aura, and `palette`/`fxScale`/`fxLayers`/`fxGlow` per tier. A scenario tests this.
- **Naming rules (`tests/AuraNames.spec.luau`):**
  - Names, ids and flavour lines are unique.
  - Names are Title Case, use only letters, spaces, `'` and `-`, and are 2-28 characters long.
  - Banned whole words: memes, games and shows, brands, real gods and anything not kid-safe.
  - Exact names other RNG games use are banned, and so are tier names.
- **Renames (ids unchanged):** `ash_halo` → Dovesoft Halo, `obsidian_bloom` → Emberdusk Bloom.

## Leaderboard score
- The score is still the aura's rounded **base** 1-in-N. Because every `oneIn` is unique (and the filler rounds to 5, which no other aura uses), each score names exactly one aura. This is tested.
