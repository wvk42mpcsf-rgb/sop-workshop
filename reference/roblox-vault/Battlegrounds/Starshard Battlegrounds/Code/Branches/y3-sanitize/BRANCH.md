---
tags: [roblox, code, starshard, branch, review, save, datastore]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/y3-sanitize
base: 5c8a078 (master)
head: c53d44e
status: ready for CRD review (not merged)
spec: "[[Roblox/Research/Claude - Y3 Sanitize Fix Spec 2026-10-23]]"
---
# Branch snapshot: `roblox-dev/y3-sanitize` (NOT merged)
Made at 8:10 AM local (MST, UTC-7) on 2026-10-24 by Roblox Dev, from Claude's R386 spec [[Roblox/Research/Claude - Y3 Sanitize Fix Spec 2026-10-23]]. It fixes Y3: `Profile.sanitize` deleted every `Owned` hero this server's registry didn't know, so a hero unlocked on a newer server was lost for good when the player joined an older server (rolling update, mixed versions, rollback).

**Where it is**
- **Base:** master **5c8a078**. **Head:** **`c53d44e`**, one commit, fast-forwardable.
- **Worktree:** `/workspace/roblox/starshard-y3` (the box). Local only: not pushed, not merged, no publish, no upload, no Studio, no `.rbxlx` touched.
- **Files:** `src/shared/Logic/Profile.luau`, `src/server/Services/HeroService.luau` (`sendProfile`, `load`), `src/server/Services/MonetizationService.luau` (`sendShop`), `tests/Primitives.spec.luau` (the 2 assertions the spec names), new `tests/Profile.spec.luau`, new `tests/runtime/y3-profile.scenario.luau`. `DataService.luau` is unchanged (it still calls `Profile.sanitize(profile.Data)`).
- Spec line refs re-checked against 5c8a078: Profile.luau, HeroService and MonetizationService are byte-identical to 4a28c10 in those spots; the Primitives assertions are at 227/229 as the spec says.

**What changed (keep and ignore)**
- `Profile.sanitize(data, known?)`: `Owned` keeps every string id of 1–24 chars set to `true`. Registry ids first, then unknown ids in sorted order up to 64 total, so two servers always keep the same set. Junk (non-string keys, `"yes"`, empty, >24 chars, non-table) is still dropped. Optional `aliases` (OldId → NewId) grant the new id and keep the old. Starters re-granted. `Equipped` kept when owned (so `"FutureHero"` stays in the save).
- `Version` is never lowered: `max(saved, Config.Data.Version)`, junk/NaN/≥1e6 → current.
- `Skins`: string ids ≤32 chars set to `true`; skins this build sells (`Monetization.SkinProducts`) are always kept, others fill up to 64 in sort order.
- New `Profile.equippedId(data, known?)`: the only hero id game logic uses (alias → known + owned, else `defaultId`). `HeroService.load` uses it.
- New `Profile.clientView(data, known?)` (pure): registry ids only, sorted, ≤32, plus a known Equipped. `HeroService.sendProfile` uses it, so the client's Blink Profile reader (`string(..24)[..32]`) can't throw on kept unknown ids.
- `MonetizationService.sendShop`: sorts **before** taking 64 (was: first 64 in table order, then sorted).
- New exported type `Profile.Known` (byId, starterIds, defaultId, aliases?, skinIds?) so tests can play "old" and "new" servers.

**Tests (all fail on master src except the controls; proven by reverting `src/` with the new tests in place):**
- `tests/Profile.spec.luau`: S20 unknown owned kept · S21 unknown Equipped kept, `equippedId` → default · S22 Nova new→old→new round trip, hidden from the old client · S23 junk still dropped (control) · S24 cap 64, known all kept, same unknown set in two insert orders · S25 Version never lowered, junk resets · S26 clientView only registry ids, ≤32, ≤24 chars, sorted, known Equipped, save untouched · S26b clientView caps at 32 for a >32 registry · S27 alias · S28 Skins cap 64 first in sort order, 33-char id dropped · S28b a sold skin is never capped away · control: every hero id ≤24, registry ≤32, every SkinProducts id ≤32.
- `tests/runtime/y3-profile.scenario.luau`: **S30** seeds the mock store with `Owned.FutureHero` + `Equipped = "FutureHero"` before boot → hero select gets the 4 starters and Shield, spawn is Shield, every Profile packet fits Blink and has only registry ids, the Ember pick works, and the **stored** record after leaving still has `FutureHero` (fails on master: "the stored record lost FutureHero"). With only `HeroService` reverted it fails on the send filter ("Profile.Equipped "FutureHero" is not a registry hero"). **S28 send**: 100 skins in a live profile → two Shop sends both carry exactly the first 64 in sort order (fails on master: "send 2 item 3 is Hero.Skin004").
- `Primitives.spec` "profile sanitize repairs bad data": 227 → `bad.Owned.Fake == true`; 229 → `Profile.equippedId(bad) == defaultId`, plus `bad.Equipped == "Fake"`.
- Before (master src, new tests): unit 713 passed / 11 failed, Y3 scenarios 0/2. After: all pass.
- **`./check.sh`: ALL GREEN, 724 unit tests / 0 failed, 233 scenarios / 0 failed** (master 5c8a078: 712 / 231).

**Review (4 angles, 2 fix passes)**
- *Correctness:* readers of `Owned`/`Equipped` re-audited: `Validate.heroId` (registry and owned), `DataService.setEquipped` (only after Validate), `HeroService.load` (now `equippedId`), `sendProfile` (now `clientView`), client `CharacterSelect` (only sees the filtered packet). Replacing `raw.Owned` with a new table is safe: sanitize runs before `profiles[player]` is set.
- *Data safety / mixed versions:* unknown heroes and Equipped survive old servers; Version not lowered; caps are deterministic (sorted), so two servers never flip-flop a kept set.
- *Network payload:* Profile `Owned ≤32`, ids and Equipped ≤24, registry only; Shop Skins ≤64, ≤32 chars, stable order.
- *Tests / regressions:* full suite green; the only changed old assertions are the two the spec names.
- Fix pass 1: the spec's `Skins` cap would have dropped **paid** skins past 64 → sold skins (`Monetization.SkinProducts`) are always kept (S28b). Fix pass 2: clientView also caps at 32 (S26b), and a control test pins every id the client can be sent to its Blink size.

**Merge checks:** fast-forwardable on master 5c8a078. `git merge-tree` clean (rc 0) vs every recent codex/* and roblox-dev/* branch, incl. `codex/release-fixes-r1` 50ee9f5, `codex/dash-cap`, `codex/dash-distance`, `codex/title-full-name`, `codex/save-on`, `roblox-dev/readonly-notice`, `save-audit-fixes`, `onboarding-r3`. No other branch touches Profile, HeroService, MonetizationService or Primitives.spec. Only conflict seen: `roblox-dev/movement-hooks` (`src/client/Controllers/Motion.luau`), which already conflicts with master itself.

**Deviations from the spec**
- `Skins`: sold skins are never capped away (spec: first 64 in sort order for all). Safer for paid items; same cap for everything else.
- `clientView` also caps the list at 32 (spec: filter + sort only). No effect today (15 heroes).
- The optional "newer record" log line was **not** added (Profile is a pure shared module; a log would belong in DataService, which the spec keeps unchanged). CRD can add it in DataService after `sanitize` if wanted.
- `HeroRegistry.aliases` is not created; Profile reads it if it ever exists (`(HeroRegistry :: any).aliases`).
- **Y3b (Cosmetics keep-unknown) skipped:** CRD's call. `Shop.spec` line 193 is unchanged.

**Left open (for CRD)**
- Release rule (spec §4): the Y3 build itself rolls out over old non-Y3 servers that still delete unknown heroes. That's harmless today (no unlock path), but the **first hero-unlock release must come after every server runs Y3** (gate: S20–S22 + S30 green, as Claude wrote). Caps only go up in a full restart.
- `sendShop` still shows a player at most 64 skins (Blink Shop limit); a player with more would need a bigger Blink list. Not reachable today (no skin products).
- Private-place S13 (Claude's save safety plan) is the live version of S22 and should turn green once this lands.

**Merge** needs CRD's review and a direct yes from Lead Dev or Owner.
