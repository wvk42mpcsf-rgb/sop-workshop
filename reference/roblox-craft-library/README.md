# Roblox craft library (reference)

Curated snapshot of a public Roblox game-dev knowledge library, added 2026-11-19 by
Instinct. Reference only: nothing here is part of Survive On Pillars' code, and nothing
in it goes into the game without the owner's OK.

- Source: [Filhao2019/Roblox-Obsidian-Vault](https://github.com/Filhao2019/Roblox-Obsidian-Vault) (public, MIT licensed)
- Snapshot: 2026-11-19
- Sibling folder: `reference/roblox-vault/` is the owner's own research vault (game teardowns, trend scans). This folder is craft knowledge: how to design and build Roblox games.

## How an AI should use this folder

1. Before proposing game code or design changes, read the 1-3 notes that match the task.
2. Every note carries a `status:` in its frontmatter. `researched` means checked against
   official docs on the note's date; `stub` means a starting point only; `untested` means
   not run in Studio. Treat stubs as direction, not fact.
3. API details drift. Notes link the official Roblox docs they were checked against;
   re-verify against those links before relying on a specific call.
4. Copy patterns and decisions, not whole files, into game work.

## What is here

| Folder | Contents |
|---|---|
| `game-design/` | Core loops, retention and progression, monetization, onboarding, live ops, and a checklist of what every Roblox game needs |
| `coding/` | Data saving and player profiles, networking and remotes, security and anti-exploit |
| `workflows/` | Build contracts for features, third-party asset intake review, device and multiplayer test plan, release and rollback runbook |

## Full library

The source vault holds about 1,500 notes, including system-specific coding notes
(fishing, gacha, trading, round-based horror, tower defense) that are currently stubs
and a large community-authored section under a different license (CC BY 4.0) that is
not copied here. Browse the full library at the source repo above; an Obsidian-ready
download is on its front page.

## Notes on links

These notes were written for Obsidian. `[[double bracket links]]` show as plain text on
GitHub. A linked note that is not in this folder lives in the full library at the source repo.

## License

Notes in this folder are from the source repo under the MIT License. See `SOURCE-LICENSE.md`.
