# v42-r473-protection (codex/v42-r473-protection)

- **Branch:** `codex/v42-r473-protection`, off `4c79e90`. **Head:** `fcedfff`. Local only: not pushed, not merged.
- **What:** Lead Dev's Codex R473 drop (`Code/drops/2026-10-24-r473-place-protection`):
  - `Protection/{Config,Policy,BootGate,OwnerCredit}.luau`, wired in `Main.server.luau`.
  - Client `UI/OwnerCredit.luau` plus a Settings credit row.
  - `PlacePolicy.spec`.
  - **Protection OFF, credits OFF.**
- **Real private ids (read-only):** universe/GameId `10772660600`, place `80233446656820`. Recorded as `AllowedGameIds {[10772660600]=true}`, `AllowedPlaceIds {80233446656820}`. Cross-checked against the command line of Lead Dev's open Studio for the private place (`-placeId 80233446656820 -universeId 10772660600`), viewed read-only and not touched.
- **Source hash changes:** Main.server `a72b8d56…` to `e74698a4…`; Settings `80158517…` to `c7eb369b…`.
- **check.sh:** ALL GREEN, 789 passed / 251 scenarios (`check-v42-r473.log`).
- Turning protection ON is an owner decision (Lead Dev/Owner). No place was updated.
