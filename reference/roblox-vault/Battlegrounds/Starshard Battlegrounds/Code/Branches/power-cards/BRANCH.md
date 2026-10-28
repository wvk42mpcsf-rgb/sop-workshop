---
tags: [roblox, code, starshard, branch, ui, picker, playtest]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/power-cards
base: 99b13f9 (master)
head: ba13ca7
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/power-cards` (NOT merged, flag OFF)
Made around 12:24 PM local (MST, UTC-7) on 2026-10-25 by Roblox Dev, from Claude's drop `Code/drops/2026-10-25-playtest-fixes/` §7 (power-card picker).

**Where it is**
- Base: master **99b13f9**. Head: **`ba13ca7`** (4 commits: 3 WIP checkpoints + review fix; squash on merge if wanted). Worktree `/workspace/roblox/starshard-cards` (box). Local only, not pushed.
- Flag: `src/shared/Logic/PowerCards.luau`: `Settings = { Enabled = false }`. OFF = master's hint, reminder and moves text, byte for byte (spec checks every hero at every room size).
- New: `src/shared/Logic/PowerCards.luau` (pure text rules: `hint`, `reminder`, `variantNames`, `movesText`).
- Changed: `src/shared/Logic/PickerFlow.luau` (`HINT`/`REMINDER` come from PowerCards), **`src/client/UI/CharacterSelect.luau`** (drop-assigned, minimal: the skills loop becomes one `PowerCards.movesText` call; `applyLayout` remembers the moves box size and re-renders on resize only when the flag is on).
- Tests (my own): `tests/PowerCards.spec.luau` (10), `tests/PickerFlow.spec.luau` (asserts now flag-aware), `tests/runtime/picker.scenario.luau` (+1: each starter picked through the real server; card names the skills and Surge it really equips, carries the avatar line, and shows no variant on master).
- No server code, no remotes, no new asset ids, no Data changes.

**What it does (flag ON)**
- Hint/reminder read "Pick your powers" (· HEROES on the Hud reminder).
- Moves box: the numbered skills and Surge always; under a skill, its variants ("in the air: X", "up close: Y") in italics, **only when the live `MoveLookup.variant` resolves one** (so nothing on master or while §5 MoveVariants is OFF); then "You fight as your own avatar. The hero is your power set."
- Fit rules at 16 px a row (master budgets 5 rows in 72 px): variants are all-or-none and only if they fit; the avatar line drops first. Desktop 1280×720 and up: 9 rows, everything fits.
- Integration check (throwaway merge with move-variants, both flags ON): Shield Buckler Bash / Buckler Meteor, Ember Ember Burst / Meteor Drop, Stone Boulder Smash / Meteor Stomp, Prism Downwave / Glass Shatter all shown; MoveVariants OFF → 0 variant lines.

**Deviations from the drop (for Lead Dev/Owner)**
- Behind an OFF flag (the drop changed the text outright).
- Variant line fade **0.1 + italics** instead of 0.35: 0.35 measures 3.3:1 on the R303 panel colours and fails the picker's 4.5:1 small-text rule (0.2 = 4.2). Spec-checked.
- Avatar line is the last line of the moves text, not a separate statLine-style label (no new UI instance).
- **Phone:** master hides the moves box on phone/landscape layouts (844×390, 667×375), so phones get the new hint but not the variants or avatar line. Lead Dev to decide if phones need it.
- Security: client text only; no remote, no trust change.

**Checks**
- `./check.sh` ALL GREEN: **822 tests / 253 scenarios**.
- Mutations: 10 of 10 killed (flag ignored, hint ignores flag, partial variants without the fit check, avatar always kept, avatar counted as 1 row, base move counted as a variant, nameless variant accepted, ROW_PX 8, no room still adds extras, fade 0.35).
- Flag sweep (`rd-flag-sweep.sh ba13ca7`): PowerCards ON and ALL ON → only "PowerCards ships OFF" fails. `PowerCards` added to `tools/rd-flag-sweep.sh`.
- merge-tree clean against `codex/v50-own-avatar` d41df76, `codex/v49-surge-reworks-2` 28ec16b, `roblox-dev/fists-guard`, `roblox-dev/free-aim`, `roblox-dev/move-variants`, `roblox-dev/city-breakables`, `roblox-dev/dash-curve`.
- 4-angle review + 2 fix passes: pass 1 fixed the contrast; pass 2 found nothing (no require cycle, resize re-render is one string build, Low graphics / Reduced Motion unaffected: no motion added).

**Still open (needs Studio; R500 lock)**: real line height/overflow at 1280×720 (16 px a row assumed); how the italics read; the Hud reminder width. Merge or flag flip needs Lead Dev's or Owner's typed yes.
