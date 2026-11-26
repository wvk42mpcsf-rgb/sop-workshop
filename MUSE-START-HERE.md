# Muse: start here

Updated November 26, 2026. This page replaces the old v635/v721 onboarding as a starting point. It is a workshop guide, not permission to edit the live game.

## Read the right source

1. Open the [complete v1377 script map](live-v1377/61-SCRIPT-MAP.md). It links all 587 scripts to 60 readable source packs. You do not need to unpack the ZIP to read the code.
2. Find the exact script path. Read all numbered parts for that script. Each section records its original DataModel path, class, starting source line and full-script SHA-256. Packs contain separate scripts and are not executable files.
3. Keep the version label with every finding: **v1377 snapshot, published backup published November 26, exported November 26**. It is not the current game. MANIFEST.csv remains the byte-level reference; [verification](live-v1377/62-SOURCE-VERIFICATION.json) covers the readable copies. The ZIP is not in this repository for v1377 (text-only push; kept locally, sha256 `e738c705a384ad2e32c04d9a6d5bc888484be356fbfa98626168012d70ec608a`).
4. Cite the source path and symbol you actually read. If a connector only returns filenames or old v635/v721 text, it has not read this snapshot. Use the linked file directly or report the access limitation. Do not infer current state from an old instruction.

## What changed after that snapshot

The latest published version is v1378 (ragdoll on big knock-offs, published November 26), which is later than this v1377 source. This GitHub update did not fetch or export v1378, and it does not assert which other code changed between versions. Recheck the current published source before any game change.

Keyboard Warrior shoulder and collar repairs are **unpublished and held**. Their visual verification was not reliable enough. Do not describe them as shipped, resume them from an old candidate, or treat an illustrative render as a completed playtest.

## Safe way to use the workshop

- Muse is the helper name replacing Tab in active instructions. Historical logs retain their original names and dates; they do not grant current publishing access or a standing work assignment.
- Prepare focused proposals on a branch and explain the source version, change, test evidence and what remains untested. A merged reference document is not a game release.
- Shop, saves/player data, Battle Pass, purchases, round system and pillar collapse remain protected. Do not grant a test blessing by writing a real player save. Propose an isolated test path instead and get the owner's approval before executing it.
- Do not publish an old snapshot over a newer game. Source packs omit instances, models, GUI structure, values and other non-script state, so they cannot rebuild a place.
- Preserve privacy redactions. Placeholders are not runnable values. No personal identifiers, private backup links, tokens, cookies, credentials, GitHub Actions, force pushes or visibility changes.
- No game operations are authorized by this page. The owner decides the task and any release.

## Useful routes

| Need | Start |
|---|---|
| Find code by original path | [587-script map](live-v1377/61-SCRIPT-MAP.md) |
| Inspect byte-level export provenance | [v1377 snapshot README](live-v1377/README.md) and [MANIFEST.csv](live-v1377/MANIFEST.csv) |
| Roblox design, coding and test references | [Roblox craft library](reference/roblox-craft-library/README.md) |
| Historical design standards and reactions | [Learning loop](learning-loop/) and dated docs in [docs](docs/) |
| Old onboarding or version records | [Historical entry pages](1-HISTORICAL-ONBOARDING.md), not current-state instructions |

## Access check

This repository stays private. Your GitHub connection must have access to this repository and read the selected branch. Browser readability has to be checked separately from a connector's indexing or cache. Opening this page does not prove Muse has read every code pack. If the rendered preview is incomplete, use the file's Raw view or a connector full-file read. Never claim a live edit, save grant or successful playtest from repository access alone.
