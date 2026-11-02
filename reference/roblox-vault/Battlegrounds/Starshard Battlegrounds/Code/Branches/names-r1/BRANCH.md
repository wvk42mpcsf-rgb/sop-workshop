# codex/names-r1

- **Head:** f2e3f9c, off master ac2eaa1. Worktree /workspace/roblox/starshard-names.
- **Status:** NEXT MERGE ASK. Not merged into master. (It is merged on the integration branch codex/launch-int 15eaf1e; see that note.)
- **check.sh:** ALL GREEN, 637 unit / 212 scenarios.
- **Build:** v29a `starshard-battlegrounds-v29a-names-r1.rbxlx`, sha256 `3b0e5f851ea2667fb53c8768028fd0b74431002393fb16f2c76f594f29220629`, 1,805,064 B. On the PC in Documents\Starshard Battlegrounds; Test-Path was False first, Get-FileHash and size match.
- **Created:** 2026-10-23 ~3:40 PM local (Codex). Brief: parent steering 3:34 PM, relaying Lead Dev's t173u ("the names can be whatever u deem identifiable to the original characters"). That id was not in the ids passed to me; the work is branch-only.

## Before → after
| Slot | Before | After | Reason |
|---|---|---|---|
| Hero `Shield` | Star Soldier | **Shieldwright** | "Star Soldier" is on Claude's Name Screen §4 blocklist; Shieldwright still says shield hero |
| Hero `Storm` | Storm King | **Stormanvil** | "Storm King" is a Marvel character name (§4); storm + anvil maul keeps the thunder-hammer hint |
| Steel Surge | Overclock | **Max Output** | Duplicate of Talonix's Surge; "max output" fits the tech-suit power-up |
| Swing Surge | Skyline | **Rooftop Run** | Too close to Talonix's "Skyline Drop"; rooftop swinging reads as the agile line-swinger |
| Swing finisher (id `Swing.SkylineDrop`, unchanged) | Skyline Drop | **Rooftop Drop** | Exact duplicate of Talonix's finisher |
| Talonix Surge / finisher | Overclock / Skyline Drop | unchanged | Talonix keeps them (brief) |

The other 13 display names were checked against §4 and kept as they are: Cinderstreak, Rubblefist, Prismshade, Jadewind, Talonix, Ferrovane, Hexcharge, Skipstep, Steel Genius, Rift Sage, Rune Emperor, Wild Claw, Sky Swinger. Each hints at role, power or look, and none is a Marvel name, near-name, codename or trademark. The 🟡 notes (Wild Claw, Prismshade, Steel Genius) were "keep" in the screen. Ids are unchanged everywhere.

## Changes
- `HeroNames.luau`: Shield and Storm display names. Hero data header comments (Shield, Storm) and the StanceLogic / HeroCard comments updated. The Shield archetype comment no longer says "super soldier".
- `Heroes/Steel.luau` Surge name; `Heroes/Swing.luau` Surge name and finisher name (move id kept).
- `docs/DESIGN.md`: the roster table now lists all 15 heroes with current names.

## Tests
- `tests/lib/ipBlocklist.luau` + `IpBlocklist.spec`: added the §4 entries (star soldier, storm king, super soldier, last stand, overdrive, armor overdrive, undying animal, feral leap, pentagram, devious exchange, web swing). The spec flags them (and "STORM-KING", "webswing") and still clears Shieldwright, Stormanvil, Max Output, Rooftop Run/Drop, "Stormy kingdom" and "Last standing". The scans over HeroRegistry and every src literal stay green.
- `HeroData.spec`: new "no move or Surge name is shared between heroes or repeated inside a kit". Shared Launcher/Downslam are exempt and must be in all 15 kits; M1 chain repeats are allowed; a Surge may share its own finisher's name (Jadewind's Spiral Gale). It also checks that no hero name is another hero's move name, and checks the renames.
- `HeroCard.spec`: the SS-monogram collision example now uses a made-up "Sun Spinner".
- wally.lock was not committed.

## Notes
- The 6 portrait specs in Assets/Graphics R2 Batch 1 Staging use the old names. No name text is baked in, so nothing needs redoing.
