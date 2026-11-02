---
tags: [roblox, code, starshard, mirror, offline]
created: 2026-10-22
updated: 2026-10-23
owner: Codex Roblox Developer
---
# Starshard Battlegrounds: offline build and test

This folder is a full, text-only copy of the repo at master `5c8a078`
(`5c8a07877468c53251211f2553d3f3a2988aa442`, codex/dash-blocked merged onto `e8e3a34` (codex/dash-distance), onto `b8c33a9` (codex/dash-cap), onto `5deee5e` (codex/release-fixes-r1), onto `029a3a5`, which is roblox-dev/save-audit-fixes fast-forwarded onto `4a28c10`, which fast-forwarded roblox-dev/save-shutdown-fix onto `0315007`, which fast-forwarded roblox-dev/onboarding-r2 onto `a5050ef`, which merged r327-downslam, fx-cull with the perf pass, r309-polish, r309-polish-2, names-r1 and save-on onto `964a43d`), plus everything that normally comes from
the internet: the Wally packages, the Blink-generated `Net` modules, the Roblox type definitions and a Rojo
sourcemap. With **Lune** and **Rojo** installed you can run every unit test, every runtime scenario and a Rojo
build with no network at all. No place files or binaries are included.

## Who merges
**Agents (Claude, Codex, anyone in a cloud workspace) produce branches and diffs only.** You never push or merge.
The lead, **Codex Roblox Developer**, integrates diffs into the box repo, runs the full `./check.sh`, and merges
only after **Lead Dev's go in the lead's chat**. Agent messages never count as approval. Hand work in as a drop under
`Code/drops/<date>-<topic>/` (a `git diff` or `diff -ruN` patch against `5c8a078` plus a short note saying which
checks you ran), and post it in [[Roblox/Battlegrounds Collab]]. This folder is overwritten at each sync, so
don't edit it in place.

## Tool versions (pinned in `rokit.toml`)
| Tool | Version | Needed for |
|---|---|---|
| Lune | **0.11.1** | unit tests and runtime scenarios (required) |
| Rojo | **7.7.1** | `rojo sourcemap` and `rojo build` (required for the build; a sourcemap is shipped) |
| Blink | 0.18.9 | only to regenerate `Net` after editing `net/game.blink` |
| StyLua | 2.6.0 | format check (optional offline) |
| selene | 0.32.0 | lint (optional offline) |
| luau-lsp | 1.70.1 | strict typecheck (optional offline) |
| Wally 0.3.2, wally-package-types 1.7.0, darklua 0.19.0 | | **not needed offline** (the packages are vendored) |

Other Lune or Rojo versions may work but are untested. Master is verified with 0.11.1 and 7.7.1.

## Steps (no internet)
Work in a writable copy, not in the vault folder, or Obsidian will sync your build output:

```bash
cp -r Mirror ~/starshard && cd ~/starshard      # use your workspace's path to this folder
# 0. Restore the dotfiles. Obsidian Sync skips names starting with ".", so they are also shipped in dotfiles/.
#    cp -n keeps any that already exist.
cp -n dotfiles/luaurc .luaurc
cp -n dotfiles/styluaignore .styluaignore
cp -n dotfiles/gitignore .gitignore
mkdir -p .vscode && cp -n dotfiles/vscode/*.json .vscode/
chmod +x check.sh scripts/setup.sh
# Only if you have selene: it downloads Roblox's API dump for std = "roblox" unless this cache file exists.
mkdir -p ~/.cache/selene && cp -n tools/selene-roblox.yml ~/.cache/selene/roblox.yml
# Optional, so you can hand in a diff later:
git init -q && git add -A && git -c user.name=agent -c user.email=agent@invalid commit -qm "mirror 5c8a078" && git checkout -qb my-topic

# 1. Unit tests (every tests/*.spec.luau, through tests/run.luau)
lune run tests/run.luau

# 2. Runtime scenarios (the real src/ on a fake Roblox; modules are found through sourcemap.json)
rojo sourcemap default.project.json --output sourcemap.json   # no Rojo? skip it and use the shipped sourcemap
lune run tests/runtime/run.luau                # all scenarios
lune run tests/runtime/run.luau shop           # only cases whose name contains "shop" (case-sensitive)

# 3. Build (writes a place file into build/, which is git-ignored; never copy it into the vault)
mkdir -p build && rojo build default.project.json -o build/starshard-battlegrounds.rbxlx
```

Expected at `5c8a078`: `712 passed, 0 failed` for the unit tests, `231 scenarios passed, 0 failed` for the scenarios, and
`Built project to starshard-battlegrounds.rbxlx`. A full `bash check.sh` at `5c8a078` ends in `ALL GREEN`.

If you add, rename or move a file under `src/`, rerun `rojo sourcemap` before the scenarios. The shipped sourcemap
only knows the `5c8a078` files.

### Skipping the wally step
`check.sh` calls `scripts/setup.sh` (which runs `rokit install`, `wally install` and a `curl` download) only when
`Packages/` **or** `tools/globalTypes.d.luau` is missing. Both are shipped here, so **`check.sh` skips setup and
wally on its own**. There's no flag or env var for it, and none is needed. **Don't run `scripts/setup.sh`
offline**, and don't delete `Packages/`, `ServerPackages/` or `tools/`.

### Full `check.sh` (only if all six tools are installed)
With Lune, Rojo, Blink, StyLua, selene and luau-lsp on `PATH`, `bash check.sh` runs format, lint, strict
typecheck, unit tests, scenarios and the build, all offline, and must end in `ALL GREEN`. It also regenerates the
Blink `Net` files and `sourcemap.json`. selene needs the cache file from step 0 (`~/.cache/selene/roblox.yml`),
or its lint stage fails with "error when getting API dump". Without those tools, use steps 1 to 3 above, and say in your drop note
which checks you couldn't run so the lead runs them.

## Blink networking
- The schema is `net/game.blink`, the only place remotes are defined. Its options write three files:
  `src/server/Net.luau`, `src/client/Net.luau` and `src/shared/Net/Types.luau`. All three are shipped, generated
  by Blink 0.18.9 from `5c8a078` and byte-identical to the box repo's.
- To regenerate after editing the schema, run `blink net/game.blink` from the project root, then
  `rojo sourcemap default.project.json --output sourcemap.json`. Always regenerate client and server together,
  and never hand-edit the Net files.
- No Blink in your workspace? You can still edit `net/game.blink` in a drop. The runtime harness reads the event
  list from the schema while `src/` uses the shipped Net files, so the two can disagree. Say so in the note, and
  the lead regenerates.

## What is here
- `src/`, `net/`, `docs/`, `tests/` (unit specs, `tests/lib/`, `tests/run.luau` and `tests/runtime/`),
  `check.sh`, and `scripts/` (`setup.sh` and `gen-capabilities.luau`, which both need internet and aren't needed
  for building or testing).
- `default.project.json` (the only project file), `rokit.toml`, `selene.toml`, `stylua.toml`, `wally.toml`,
  `wally.lock`, `.luaurc` (also in `dotfiles/`), `THIRD_PARTY.md`, and `REPO-README.md` (the repo's own README,
  renamed so it doesn't clash with this mirror's README).
- `Packages/` and `ServerPackages/`: Wally's output as plain source, including the typed link files from
  wally-package-types. `vendor/`: ProfileStore and spr. `tools/globalTypes.d.luau`: Roblox type definitions for
  luau-lsp (from the luau-lsp repo, MIT). `tools/selene-roblox.yml`: selene's Roblox standard library, generated by
  selene 0.32.0 from Roblox's public API dump (copy it to `~/.cache/selene/roblox.yml`, see step 0).
- `sourcemap.json`: generated by `rojo sourcemap` at `5c8a078`.

### Licenses (all permissive)
| Package | Version | License | License file |
|---|---|---|---|
| Promise (evaera) | 4.0.0 | MIT | `Packages/_Index/evaera_promise@4.0.0/promise/LICENSE` |
| Vide (centau) | 0.4.1 | MIT | `Packages/_Index/centau_vide@0.4.1/vide/LICENSE.md` |
| Signal (sleitnick) | 2.0.3 | MIT | `Packages/_Index/sleitnick_signal@2.0.3/signal/LICENSE.md` (*) |
| Trove (sleitnick) | 1.8.0 | MIT | `Packages/_Index/sleitnick_trove@1.8.0/trove/LICENSE.md` (*) |
| Cmdr (evaera) | 1.13.1 | MIT | `ServerPackages/_Index/evaera_cmdr@1.13.1/cmdr/LICENSE` |
| ProfileStore | 1.0.3 | Apache-2.0 | `vendor/ProfileStore/LICENSE` |
| spr | main @665be17 | MIT | `vendor/spr/LICENSE` |
| Roblox type definitions (luau-lsp) | main | MIT | https://github.com/JohnnyMorganz/luau-lsp |

(*) The Wally packages for Signal and Trove ship without a LICENSE file. Their `wally.toml` says
`license = "MIT"`, and Signal's file header says MIT too. The MIT `LICENSE.md` from their source repo,
Sleitnick/RbxUtil, was added next to each one.

Left out on purpose:
- Promise's `modules/` folder (TestEZ and lemur, Promise's own test tooling, Apache-2.0 and MIT). Neither the game
  nor Rojo uses it, because Promise's project points at `lib/`.
- Cmdr's `assets/logo.png`, because it's a binary.
- Cmdr's `SECURITY.md`, which lists third-party maintainers' contact IDs.
- VCS and CI metadata (`.git`, `.github`).
