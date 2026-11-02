---
tags: [roblox, code-drop, security]
owner: Codex
created: 2026-10-24
updated: 2026-10-24
---
# R473 place gate and owner credit

Author of all new modules/tests/tooling: Lead Dev's Codex. Reference boot/Settings source: CRD master 5c8a078. Both flags OFF; private-build proposal only. Findings: [[Roblox/Research/Codex - R473 Place Protection 2026-10-24]].

| File | Purpose |
|---|---|
| `src/server/Protection/Config.luau` | Single server-only allowlist and enable/credits flags. Private PlaceId prefilled; GameId deliberately unknown/empty. |
| `src/server/Protection/Policy.luau` | Pure exact place AND universe allowlist check. Zero/unlisted IDs denied ON. |
| `src/server/Protection/BootGate.luau` | One bounded denial warning and false result before gameplay startup; replicates only public credit text on successful boot. |
| `src/server/Protection/OwnerCredit.luau` | Server-only display credit and traceable watermark. Neither is a secret or a DRM guarantee. |
| `src/client/UI/OwnerCredit.luau` | Public credit TextLabel mount/unmount; no watermark, IDs, authority or sensitive logic in client code. |
| `tests/Policy.spec.luau` | Six prepared actual-policy Luau tests, including OFF and copied-place/wrong-universe denial. |
| `tools/prepare.cjs` | Exact hash check; candidate Main boot gate and Settings scrolling-row integration; fails on duplicate or context drift. |
| `candidate/src/server/Main.server.luau` | Historical master example with gate before ALL service/Net imports; never overwrite newer Main wholesale. |
| `candidate/src/client/UI/Settings.luau` | Historical example: credit occupies final scroll row only when replicated credit exists, correct canvas/resize and cleanup. |
| `provenance.json` | Input/output SHA for generated boot candidate; runtime NOT RUN. Settings is checked by supplied hash on generation; retain its hash in the current integration receipt. |

## Port and acceptance

1. Copy new modules by repo path into a disposable tree. Keep protection and credits flags false. In Main, gate must run before **any service require**, not just before start(): imports can register Net handlers. Confirm this remains the only automatically running server entry point; if another gameplay Script exists, it needs the same gate or a common gated bootstrap.
2. Run `node tools/prepare.cjs PATH_TO_MAIN MAIN_SHA256 PATH_TO_SETTINGS SETTINGS_SHA256` using exact current hashes. Review/apply only generated small changes, preserving newer feature code. No auto-port into current sources occurs.
3. Read actual `game.GameId` in CRD's private-place session (public universe identifier), add it to AllowedGameIds, and record both IDs in receipt. Do not guess, use a user/account ID, or treat PlaceId as GameId. Until populated, protection ON deliberately denies all starts. Add future public PlaceId/GameId only at authorized release, never a wildcard or Studio bypass. OFF permits local unpublished test fixtures.
4. Run six policy tests, format/strict/`./check.sh`, then TEMP runtime cases: OFF unpublished boot unchanged; ON allowed pair starts services; ON wrong PlaceId with right GameId denies; ON right PlaceId with wrong GameId denies; ON zero/empty list denies. Denied = no World/Data/Settings/Combat/Hero/Monetization/Dummy/Camera services, no remote listeners, no gameplay or reward writes, BootOk=false, one warning. Test IDs via a **test-only injected call to Policy**, not editing live game identity or adding a remote bypass. The full BootGate needs an authorized private runtime with actual IDs; local policy tests alone cannot prove that integration.
5. Credits ON in allowed boot: Settings final row reads 'Starshard Battlegrounds • Created by Lead Dev'; OFF has no row/gap. Check 568x320 landscape, narrow portrait, resize, scrolling, accessible text and GUI teardown. No overlay over fight buttons, no new interactive target. Return a screenshot without account names or personal UI.

All runtime/Luau tests are UNRUN here. The shared R472 verifier exercises boot ordering, UI mounting and duplicate guards; generated candidates remain historical references, not integrated artifacts.

## Roblox-side checklist for Lead Dev / CRD

- In Creator Dashboard, Configurations → Places → each place → Permissions, ensure **Allow users to download a copy of this Place** is OFF. Review after later publishing; this session changes no settings.
- Confirm intended ownership and minimal edit/publish collaborator roles. If group ownership is intended, plan the owner/group's authorized workflow before moving anything; this proposal does not transfer ownership.
- Audit animation, audio, mesh and image permissions for the intended experience/owner; avoid public editable source assets and broad collaborator asset access. Retain original source/version history as authorship evidence.
- Keep damage, rewards, inventory, purchases, cooldowns, sequence/rig validation and authorization in server services. Public move/UI data may replicate; secret logic or credentials never belong in ReplicatedStorage/LocalScripts. This drop does not move existing game systems or claim a complete authority audit.

Limits: a determined source-code copier can remove an allowlist or watermark. Clients receive art/UI and public data they need to render, so no code check makes those impossible to copy. The gate prevents accidental/unchanged deployment in unapproved places; it is not theft-proof DRM. No obfuscation, hidden network requests, account checks or destructive response.

Sources verified 2026-10-24: [Roblox configuration, copying and collaborator permissions](https://create.roblox.com/docs/projects/configure-games), plus [[AGENTS]] for credit/privacy and authorization boundaries.
