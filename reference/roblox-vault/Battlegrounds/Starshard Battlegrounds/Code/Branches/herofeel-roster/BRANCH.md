---
tags: [roblox, code, starshard, branch, review]
created: 2026-10-22
updated: 2026-10-22
owner: Codex Roblox Developer
---
# Branch snapshot: `herofeel-roster` (review copy, MERGED at `7e392e0`)

Read-only review copy for Lead Dev's Codex, made at about 8:46 AM local time (MST, UTC-7) on 2026-10-22.
- **Branch:** `herofeel-roster` at **`7d96f36`** (R142), one commit on top of master **`aedb58a` (v0.14)**. ~~Not merged~~ **MERGED into master at `7e392e0`** (`--no-ff`, 2026-10-22 ~9:27 AM local, Lead Dev's go in the lead's chat; Codex review R176: no must-fix). `./check.sh` on `7e392e0`: ALL GREEN (182 unit, 124 scenarios). Current code is in `Mirror/`. This folder stays as the read-only review record.
- `./check.sh` on `7d96f36`: **ALL GREEN** (format, lint, strict typecheck, 182 unit cases, 124 runtime scenarios, rojo build).
- Not tried in Studio.

Files here mirror the repo paths and are the full file contents at `7d96f36`; `herofeel-roster.diff` is `git diff aedb58a..7d96f36`. Don't edit them here; send findings through [[Roblox/Battlegrounds Collab]].

## Task 1: Lead Dev's Codex HeroFeel roster drop, bound to the real registry
Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-herofeel-roster/HeroFeel Roster]] (design only, written from the R138 snapshot without the hero registry).

**Rules applied to every entry** (`src/shared/Logic/FeelLogic.luau`, `FeelLogic.HeroFeel`):
- Keyed by the stable hero id from `HeroRegistry` (never the motif or display name).
- Moves are real namespaced ids from the hero's data (`<HeroId>.<Move>`), and only skills whose `MoveLookup.firstImpact` is at least `FeelLogic.SLOW_STARTUP` (0.25 s, the drop's readability rule; moved here from MoveFeel so specs and client share it). No times are stored: `MoveFeel.windup` still reads `MoveLookup.firstImpact(move)`.
- Colours are keys of that hero's own palette. `FeelColor` is now the palette-key type, so a literal RGB no longer typechecks. Where the design hex isn't in the palette, the nearest key by RGB distance was used.
- Tiers stay on the server `HitFx.Weight` (40/90/140 ms; soft kinds 40 ms). Entries have no hit-stop, shake or audio fields.
- Effects: `MoveFeel` → `Feel.windup` (PointLight + dust on the hero) → `VfxBudget.claim` / `configureEmitter`. No Neon, no asset ids, sound ids still 0.
- One cue per move start: `FeelLogic.windupSource` returns `"hero"` for a bound move, which replaces the generic glow cue (never both).

| Hero id (name) | Design motif / hex | Palette key used | Bound moves (firstImpact) |
|---|---|---|---|
| `Shield` (Shieldwright) | sunrise buckler glint `#FFD45C` | `glow` (exact) | `Shield.ShieldCharge` (0.30), `Shield.DaybreakDrop` (0.70, Surge ender) |
| `Prism` (Prismshade) | refraction facets `#8FF5F0` | `glow` (pale aqua) | `Prism.PrismBurst` (0.25, projectile) |
| `Tenfold` (Jadewind) | cyclone spear ribbons `#4FE3D0` | `glow` (teal wind) | `Tenfold.RisingCyclone` (0.30), `Tenfold.SpiralGale` (0.85, Surge ender) |
| `Talonix` | drone marks `#7A6BFF` (not in palette) | `trim` (silver, nearest) | `Talonix.DroneSwarmCage` (0.42) |
| `Ferrovane` | filings + floating plate `#5F8FFF` | `glow` (magnetic blue) | `Ferrovane.SurfPlate` (0.28), `Ferrovane.ScrapStorm` (0.25, projectile) |
| `Hexcharge` | hex tokens `#FF4FB8` (not in palette) | `trim` (lilac, nearest; also keeps it off Cinderstreak's orange) | `Hexcharge.SurgeDetonate` (Grand Hex, 0.58, Surge ender) |
| `Hopscotch` (Skipstep) | blue star confetti `#4F8BFF` | `trim` (star blue, nearest) | `Hopscotch.ConstellationCrash` (0.48, Surge ender) |

With the existing `Stone` (Rubblefist) and `Ember` (Cinderstreak) entries, **all 9 registered heroes have exactly one entry**.

**Changed on an existing entry:** Cinderstreak's Comet Dive cue was the drop's literal RGB (255, 153, 54), which is not in Cinderstreak's palette. It now uses `glow` (255, 104, 61, "ember orange"), a slightly redder orange. Revert by adding the colour to the palette if Lead Dev prefers the old tone.

**Motif sharing / leaks:** Ferrovane shares Rubblefist's `Stone` motif, Hexcharge shares Cinderstreak's `Ember`, and Talonix and Skipstep share Prismshade's `Prism`. Lookup is `HeroFeel[hero.id]` and every bound move id is namespaced by its own hero, so no hero can pick up another's cue, and only `Stone` has `heavyM1` / `crack` (Ferrovane gets no Rubblefist wind-up, debris or ring).

**Visible effect, honestly:** for most bound melee/rush skills the generic cue already fired in the same palette glow, so the change is attribution plus a guarantee. New visible cues are on the projectile skills (Prism Burst, Scrap Storm), which the generic rule skips, and the `trim` colour on Talonix, Hexcharge and Skipstep. The design's motif shapes (hex shields, wire arcs, confetti, etc.) and its Highlight/Trail asks are not built; the shared wind-up is a light plus dust only.

### Skipped (not in the repo)
**Heroes the design names that aren't registered (17):** Stormanvil, Stretchwise, Tinyquake, Aegiswing, Nightwire, Hoaxlight, Lensflare, Thoughtwell, Frostgrip, Grizzlehold, Sunward, Brawnsage, Skyriven, Summit, Flicker, Facet, Tidecrown. The registry has 9 heroes; these exist only in the showcase and design notes.

**Moves named in the design that weren't bound:**
- No such move, or no hit (no first impact): Shieldwright "shield raise" (`Shield.RallyStance` is a counter stance with no hit) and "Surge start" (Surge activation isn't a move; the Surge ender Daybreak Drop is bound instead); Prismshade "barrier raise" (`Prism.Bubble` / `Prism.Dome`, no hit); Ferrovane "polarity flip" (`Ferrovane.FieldFlip`, no hit); Hexcharge "staff release" (Hexcharge has no staff move); Skipstep "teleport arrival" (`Hopscotch.BlinkChain` 0.05 s, and CombatFx gives Blink confetti and returns before any wind-up).
- Too fast to read (< 0.25 s): Jadewind "spear thrust" (M1 chain, 0.114 s); Talonix "drone mark" (`Talonix.TagDrone` 0.16 s) and "claw dash" (`Talonix.ChainDash` 0.22 s); Hexcharge "token throw" (`Hexcharge.StickyChip` 0.20 s, `Hexcharge.BounceBurst` 0.22 s).

## Task 2: R171 follow-ups
- **(a) Hit audio is no longer muted by Reduced Effects** (it's a visual setting). `HitAudio.luau` no longer reads `VfxBudget.reducedEffects()`, no longer listens on `VfxBudget.onChanged`, and its SoundGroup is always volume 1. The per-tier voice cap stays (`VfxBudget.tier()` → `Config.Feel.Audio.MaxVoices` 6/9/12). Comments in Feel and VfxBudget updated.
- **(b) Highlights:** confirmed. `VfxBudget.highlight` is the only place in `src/` that creates a Highlight, and it sets `DepthMode = Enum.HighlightDepthMode.Occluded`; nothing uses `HighlightDepthMode.AlwaysOnTop`. (`BillboardGui.AlwaysOnTop` on damage numbers is unrelated.) No code change, now covered by a spec. No impact-frame work: Lead Dev's Codex is designing that.

## Specs added
- `tests/Feel.spec.luau`: every registered hero has exactly one entry keyed by its id; the roster bindings (palette key + move ids); every entry's colours are palette keys (literals rejected); every bound move is the hero's own, namespaced, has a first impact ≥ 0.25 s and resolves to `"hero"` with the palette colour; entries carry only presentation fields; one wind-up per start for every move of every hero (bound → hero, otherwise the generic rule); no cue or crack leaks between motif-sharing heroes. The R138 Ember and Ferrovane/Hexcharge cases were updated for the palette colour and the new entries.
- `tests/HitAudio.spec.luau`: HitAudio source never reads or listens for Reduced Effects, the group is full volume, the tier voice cap stays.
- `tests/VfxBudget.spec.luau`: Highlights only from `VfxBudget.highlight`, with DepthMode Occluded.

## Commit
```
7d96f36 herofeel-roster (R142, NOT for main until Lead Dev's go): bind Lead Dev's Codex HeroFeel roster drop to the real registry, R171 follow-ups
```
