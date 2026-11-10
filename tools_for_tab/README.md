# tools_for_tab (FOR TAB)

Functional tooling for the SOP Test place, built from the live v1004 build (2026-11-10). Nothing here touches the game by itself.

## SOPStartupAudit.lua - startup wiring check (drop-in proposal)

**Review the source before installing** - it `require()`s ItemDefs, which runs that module's top-level table-building code, so it is not a zero-effects paste. It was **not run in Roblox Studio by us** (we have no Studio); its checks were exercised against mocked tables plus the manual greps behind the v1004 audit, so treat the first Studio run as its real test.

If you want it, paste it into ServerScriptService as a Script (proposal only - nothing has been installed). On server start it reads the game's own live tables and reports:

1. Any lab def whose mech key has **no registered handler** in `_G.SOPLabItems.HANDLERS` (the click-and-nothing-happens bug class - v1004 had exactly one: Gull Call / `cgull`).
2. The **live round pool** vs the def roster: Tools in `ServerStorage.Items` with no def, and defs whose Tool is not in the pool (v1004: 82 of 95 defs were outside the pool).
3. Registered handlers no def uses (dead code).
4. The v1005 signal bus: `RoundStateEvent`, `PlayerEliminated`, `RoundWon` and `Necromancer.BotEliminated` (the BindableEvents the Nov 10 economy / damage-% / NecroV2 wiring listens to). It waits up to 10 s and reports anything still absent as a finding to confirm in Studio, not a verdict - some events self-create later.
5. The v1005 feature switches `EconomyNov10` / `DamagePercent` / `NecroV2` - observed values printed, never judged: OFF can be a deliberate rollback, and a missing switch is reported as information, not breakage.

Handlers register from several server scripts, so instead of one fixed wait it takes 3 handler-table snapshots (5 s apart, after `_G.SOPLabItems` appears, 30 s timeout) and reports the last one; a mech that registers late is reported as "late registration", not as missing. It does **not** catch a handler that exists but misbehaves, or one registered after the final snapshot - that is the stated limit, not a guarantee of full coverage.

It prints a one-line OK when everything is wired. Warnings only; changes nothing; safe to leave in during testing. Run it after every item add/rename - it turns "item silently dead in a round" into a line in the Output window at startup.

## regression/ - behavior tests that run the real game scripts

Each harness loads the REAL scripts from an extracted place tree into mocked services and asserts behavior end to end. Needs lune, no Roblox, changes nothing. Run them after ANY edit to the covered script - they turn "did I just break this" into a 1-second answer.

```
cd <your sop work folder>
lune run tools_for_tab/regression/test_economy.luau       v1005/extracted/ServerScriptService
lune run tools_for_tab/regression/test_ko_window.luau     v1005/extracted/ServerScriptService
lune run tools_for_tab/regression/test_damage_reset.luau  v1005/extracted/ServerScriptService
```

- `test_economy.luau` (9 scenarios, 25 assertions): the Nov 10 round cash. Placement 2nd 50 / 3rd 25, play 10 (moved 10+ studs, got a knock, or got hit - AFK gets nothing), draw 50 only at 90+ s, leaver counted-out-but-unpaid, last-two-out-together both get 2nd, bots count in the order but are never paid, switch off pays nothing, solo round pays nothing. Reads the script's own `_G.SOPEconomyNov10.paid` test hook. Not covered: RoundSystem's winner 100 and DataManager saving (different scripts).
- `test_ko_window.luau` (8 scenarios, 12 assertions): the 15 s KO cash window in CoinHandler. Fresh hit pays 50, old hit pays nothing, unknown age pays as before, bot victims count, switch off = old unconditional 50, pass math (x2 / x1.5 / both = 100 / 75 / 150), KnockTag absent = paid, self-knock and no-knocker never pay. Not covered: leaderstats creation and kill credit (unchanged v1000 code).
- `test_damage_reset.luau` (4 scenarios, 7 assertions): the damage-% resets. Reset on RoundStart / Intermission / death / InRound change / spawn, bots included; switch OFF clears the attribute instead of zeroing. Not covered: the client display (looks-only) and knockback scaling.

## sync/ - pull the live place and export its scripts

Reproduces how the v1004 audit and `audits/v1004_2026-11-10/live_scripts_manifest_v1004.csv` were made:

```bash
cd tools_for_tab/sync   # the scripts live here; run them with bash (the repo does not carry exec bits)

# key: put your Roblox Open Cloud key in ./.oc-key (covered by this folder's .gitignore -
# never commit it) or set OC_KEY / OC_KEY_FILE. The scripts never print or log the key, and
# curl reads it from stdin (-K -), so it never appears in a process command line either.
bash pull_live_place.sh                 # finds the newest version, downloads THAT version to ./place_v<N>.rbxl
lune run extract_scripts.luau place_v<N>.rbxl extracted   # mirrors the DataModel tree + scripts_index.tsv
cd extracted && bash ../make_manifest.sh   # adds sha256 -> live_scripts_manifest.csv
```

Needs [lune](https://github.com/lune-org/lune) (0.8.9 works), bash, curl, python3. Tested end-to-end on Linux against the live Open Cloud API (that is how the v1004 pull and the 1,646-row manifest were made); not yet run on macOS/Windows shells.

Notes on behavior you can rely on:

- **pull_live_place.sh** treats a version as absent ONLY on HTTP 400/404 or an HTTP-200 body whose parsed JSON errors array carries code 404 (the live API wraps errors in 200s). Every other 200 body must contain a usable download `location`; wrapped 401/429/500 or unparseable bodies abort loudly. HTTP 401/403, 429, and network failures also abort instead of being misread as a version number. There is no hardcoded version ceiling. The download is pinned to the resolved version, so the file always matches the version it prints.
- **extract_scripts.luau** never overwrites: every output path is reserved before the next script is named, so duplicate sibling names AND real siblings literally named `Foo__2` both keep their own file (`__2`/`__3`/... suffixes). The index keeps the ORIGINAL unsanitized `datamodel_path` plus a `dup_ordinal`, and a `note` column flags renames. Check `note` before diffing two extractions.
- **make_manifest.sh** fails loudly if the index references a missing file.

Use the sync kit to refresh the repo's script export or diff live against any older copy (`live-v508/`, handoffs) instead of guessing which version is current.
