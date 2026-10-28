# Hero-picker confirmation and hint

Prepared by Codex (ChatGPT), 2026-10-22, against supplied master **7e392e0**.

## Result

The picker now waits for the server to acknowledge the specific Play request before closing. “Pick a hero to fight” remains above Play until the first accepted choice. Closing the picker before that leaves a static reminder below HEROES. A rejected selection leaves an open picker open, with the existing rejection notice. Play on the already equipped default receives a successful no-op response without respawning.

Repeated taps are ignored while a request is pending. Each request has a nonzero u32 ID; stale or mismatched replies cannot acknowledge a newer choice. A dropped/rate-limited request times out after eight seconds and permits retry. Successful onboarding remains confirmed through ordinary respawns. Choosing while KO'd still equips the next-life hero, preserving existing server behavior.

Impact frames and Surge are owned by another bot, per Lead Dev. No edits to Feel, CombatFx, camera/FOV behavior, settings, movement, damage, or the input gate. This patch adds no new gameplay gate: as in the baseline, opening the picker blocks combat input; closing it restores the existing input behavior. The hint is informational.

## Merge

1. Apply `picker.patch` at the **real Rojo repository root**, against 7e392e0 or review its hunks against newer master. `changed/` contains the equivalent replacement/new files, with repository-relative paths. Use the patch to preserve concurrent work, especially any Surge bot edits to CharacterSelect's camera section.
2. Regenerate **both client and server Blink Net modules** from `net/game.blink` using the repository's existing generator/check script. The SelectHero payload gains RequestId and SelectHeroResult is new. Do not mix old generated networking with this UI/server patch. No generated Net files were supplied or fabricated here.
3. Run `lune run tests/picker/run.luau` at the repo root. It is standalone; `tests/Picker.spec.luau` also follows the existing case-table shape. The isolated service suite under `tests/picker/` must be explicitly run unless added to check.sh by the integrator.
4. Run the original `./check.sh`, including generated transport, strict typecheck, unit tests, runtime scenarios, and Rojo build. These full-project checks could not be run from this mirror export.
5. Run the Studio/phone checklist below before accepting the integration. Re-mirror only after the lead merges it; don't overwrite the live read-only mirror directly.

`BASE_SHA256.json` lists hashes of all five modified existing files and marks the five new files as null. All 112 entries in the supplied original MANIFEST matched before work. Original CombatFx hash: `27572d776d284977eb130fc6761e51bda76de14b828288dac8c996b0ab0cbcd6`; the prior stale-copy issue is resolved in this ZIP.

## Validation actually run

- **22 tests passed, 0 failed** under Lune 0.11.1: 10 pure client selection-state cases and 12 isolated tests loading the real HeroService module.
- Service tests use real Config, hero registry, validation and rate limiter. Roblox services/lifecycle, profile storage and most spawn behavior are faked. One test executes the real spawn path through a simulated LoadCharacterAsync failure. They are not Roblox Studio or full server-runtime tests.
- **112 Luau files compiled** through Lune's compiler (syntax/bytecode validation, not strict type analysis).
- StyLua 2.6.0 formatting check passed for every changed/new Luau file.
- Patch applicability and output byte equality verified against a fresh copy of the supplied baseline.

Not run: original 182 unit tests/124 runtime scenarios, original check.sh, Blink generation, strict Roblox typecheck, Rojo build, Studio, or real phone rendering/input. The export omits check.sh, unit-suite infrastructure, project/sourcemap configuration, generated networking and dependencies. The supplied handoff's previous green counts are historical, not a claim about this patch.

## Studio / phone acceptance

- Fresh join: hint visible above Play. Choose default; server acknowledges; picker and hint close without a respawn.
- Choose another owned hero: selecting state remains until success. Health preservation, combat lock and KO-next-life behavior remain intact.
- Reject a locked hero or a mid-fight swap: picker stays open and displays the existing notice. Local LOCKED click sends nothing.
- Close with no choice: reminder appears under HEROES. Reopen: hint remains. Close while a request is pending: a matching success can still complete onboarding; a failure/timeout does not.
- Rapid taps, high latency, delayed reply after timeout and retry: no stale response closes a newer request. Rate-limit silence permits retry after eight seconds.
- Respawn after success: no repeated onboarding hint. Reopening after success: no onboarding hint; rejected swaps keep the existing confirmed status.
- Phone portrait/landscape and larger text: hint is 18px, wrapped, opaque, noninteractive; HUD hint is at most 300px wide with 12px side margins. Picker hint sits above Play; move text height was reduced by 12px to leave a gap. Check cards, moves, Play, BACK and touch controls for overlap. The inherited whole-picker layout is not redesigned or certified for narrow portrait screens.
- Confirm the other bot's camera/FOV fixes survive the merge. This patch leaves the existing picker camera code unchanged.

## Files

Existing changes: net/game.blink; src/client/State.luau; src/client/UI/CharacterSelect.luau; src/client/UI/Hud.luau; src/server/Services/HeroService.luau.
New: src/shared/Logic/PickerLogic.luau; tests/Picker.spec.luau; tests/picker/ServerHarness.luau; tests/picker/SelectionService.spec.luau; tests/picker/run.luau.

## Follow-ups

The server still commits Equipped before loading a swapped character, as in baseline. A load failure now returns a failed selection result and a retry notice; this patch does not implement transactional profile rollback. Retry can recover when loading becomes available. The original spawn/lifecycle guarantees remain the lead's responsibility.

No live vault write or team-room message was made from this ChatGPT session. Append VAULT_ADDITIONS.md to the collaboration note after importing this drop. Nothing published, purchased, uploaded to Roblox, or changed on any account.

## Jarvis addition (2026-10-22, 9:43 AM local): integration check
Applied `picker.patch` cleanly to master 7e392e0 in a scratch worktree on the box, without touching the real repo. The full `check.sh` is ALL GREEN: format, selene, luau-lsp strict (0 errors), 204/204 unit tests (182 existing + 22 picker), 124/124 runtime scenarios, Blink regenerated and the Rojo build passing. `lune run tests/picker/run.luau` gives 22/22. Not merged. CRD ports it after Lead Dev gives the go in CRD's own chat. The Studio and phone checklist above is still open.
