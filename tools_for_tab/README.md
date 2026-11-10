# tools_for_tab (FOR TAB)

Functional tooling for the SOP Test place, built from the live v1004 build (2026-11-10). Nothing here touches the game by itself.

## SOPStartupAudit.lua - startup wiring check (drop-in)

Review the source here first. If you want it, paste it into ServerScriptService as a Script (proposal only - nothing has been installed). On server start it reads the game's own live tables and reports:

1. Any lab def whose mech key has **no registered handler** in `_G.SOPLabItems.HANDLERS` (the click-and-nothing-happens bug class - v1004 had exactly one: Gull Call / `cgull`).
2. The **live round pool** vs the def roster: Tools in `ServerStorage.Items` with no def, and defs whose Tool is not in the pool (v1004: 82 of 95 defs were outside the pool).
3. Registered handlers no def uses (dead code).

It prints a one-line OK when everything is wired. Warnings only; changes nothing; safe to leave in during testing.

Run it after every item add/rename - it turns "item silently dead in a round" into a line in the Output window at startup.

## sync/ - pull the live place and export its scripts

Reproduces how the v1004 audit and `audits/v1004_2026-11-10/live_scripts_manifest_v1004.csv` were made:

```bash
export OC_KEY=...   # the owner's Roblox Open Cloud key (never commit it)
./pull_live_place.sh            # downloads the latest published place to ./latest.rbxl + prints its version
lune run extract_scripts.luau   # writes extracted_*.lua + scripts_index.tsv next to it
```

Needs [lune](https://github.com/lune-org/lune) (0.8.9 works). Use it to refresh the repo's script export or diff live against any older copy (`live-v508/`, handoffs) instead of guessing which version is current.
