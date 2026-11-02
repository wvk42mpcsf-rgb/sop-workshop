# codex/v50-own-avatar

- **Commits:** `2b44c20` then `d41df76` (HEAD), off `codex/v48-hooks` 03f7c97. Worktree `/workspace/roblox/starshard-v50avatar`. Local only: not merged, not pushed.
- **Source:** Claude's drop [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-25-playtest-fixes/README]], **§1 only (own avatars)**, per Owner t245u. §2–7 not touched (unassigned, see Collab).
- **Changes (2b44c20):**
  - `default.project.json`: `Players.LoadCharacterAppearance = true`.
  - `HeroLook.tag(model, hero)`: removes any old HeroGear and sets the `HeroId` attribute. Nothing else.
  - `HeroService.load` calls `HeroLook.tag` instead of `HeroLook.apply`. `apply` is kept for the picker preview, dummies and Boot.
  - `tests/OwnAvatar.spec.luau` (3 cases): tag sets HeroId with no gear, clears old gear, swap re-tags.
  - `tests/runtime/avatarsize.scenario.luau` (3 cases): a ×0.55 and a ×1.6 avatar (every part and HipHeight scaled) get **identical** box-hit results on a grid (M1 box and the Starfall box, grid has hits and misses), identical sphere results (hit iff d ≤ r + `Config.Hitbox.TargetRadius` 2.6), and equal damage from a real M1 at 4 studs. Mutation check: scaling TargetRadius by root size makes it FAIL (reverted).
- **CRD fix (d41df76), found in the Studio run:** `Vfx/Stance.rigFor` cached a rig built before the respawned character's parts replicated (0 joints) and never re-scanned, so the stance drove no joints after every respawn. **Pre-existing**: the v48-hooks baseline run shows the same (`motors=0 root=false`, `kidsAtBuild=0`). Now it re-scans a cached rig with no joints (`StanceLogic.rigReusable(cachedHeroId, heroId, jointCount)`), plus a Stance.spec case.
- **check.sh:** ALL GREEN on d41df76 (format, lint, strict typecheck, tests, runtime incl. avatarsize + stance, rojo build). Log `/tmp/v50check3.log`.
- **Builds (new files, no overwrite):**
  - `/workspace/builds/starshard-battlegrounds-v50-own-avatar-d41df76.rbxlx` sha256 `2f0bbf97b17b6d780e516ed7d62ebb27b337fd520a3f85fdf94858844eb5700b` (**use this one**)
  - `/workspace/builds/starshard-battlegrounds-v50-own-avatar-2b44c20.rbxlx` sha256 `49331fd2eed2b19175bcf3eded2f5eab04279ac16cf2841c5b114f7d98145bf2` (before the Stance fix)
- **Game Settings: prepared, NOT applied** (needs Owner's or Lead Dev's typed yes; place stays Private). Private place 80233446656820 → Game Settings → Avatar:
  - Avatar Type: **R15**
  - Animation: **Standard**
  - Collision: unchanged
  - Body scales (Height, Width, Head, Body Type, Proportions): **Player choice**, no min/max clamp
  - Then publish the d41df76 build to the private place only. No public publish.
- **Studio TEMP playtests (TEMP copies only, my own Studio only, closed without saving; 20932/26828/27860/35924 untouched):**
  - v50a 10:43–10:47 AM MST, 2b44c20: own avatar PASS; found the stance issue.
  - v50base 10:50–10:54 AM MST, v48-hooks 03f7c97 with the same harness: proves the stance issue and the dummy M1 misses are pre-existing.
  - **v50c 10:58–11:02 AM MST, d41df76 (final):** desktop + A06 emulated, **0 client / 0 server errors on both**, 60 fps both.
    - Own avatar loads, not hero gear: R15, heroGear=false, 2 accessories, shirt + pants (the Studio test account's look).
    - All 15 heroes: gear=0, HeroId set, sameLook=true (avatar kept).
    - Stance: `motors=14 root=true` on **every** respawn for every hero on both devices (was 0 after the first spawn before the fix).
    - Swap Shield → Rift through the real picker: picker closed, new model, HeroId=Rift, avatar unchanged.
    - Picker still dressed: Ember preview 22 gear parts, Shield 29, Rift 18 (first open and reopen).
  - Evidence: `evidence/v50_evidence.zip` sha256 `5f13435bf5e413cf9137d9884599ad990264f6c02bbc0bfe4f5f59dc3289ec07` (LNCH logs and driver status for v50a/v50base/v50c, 28 cropped viewport shots with no account names; usernames in paths redacted). 4 sample shots beside it.
- **Known, not fixed (pre-existing, same on v48-hooks baseline):** the harness's M1 at 4 studs on the Standing Dummy after a respawn often misses (Shield/Talonix/Hexcharge/Storm/Swing land, others don't); Skill1 lands for some heroes. Not caused by own avatars (v50c lands about as often as baseline). Needs a look at dummy reset / placeAt timing in the harness or facing.
- **Not tested:** real phones; multiplayer with other players' real avatars of different sizes in Studio (covered by the lune avatarsize scenario only); live place Game Settings (not applied); per-hero VFX colours were not measured (they key off HeroId, which is set); how it feels to Lead Dev.

## Published to the private place, 2026-10-25 (CRD, on Owner's yes t248u)
- **v13, 4:30:05 PM local:** the d41df76 build was imported into place 80233446656820 in my own Studio (Team Create). Parity with `starshard-battlegrounds-v50-own-avatar-d41df76.rbxlx` was exact: RS n=141, SSS n=140, StarterPlayer n=46, hashes equal, and LoadCharacterAppearance false→true was the only service property change. Before the import it was ver 12.
- **v14, 4:39:52 PM local:** Avatar Settings saved: R15 Only; Animation Packs Standard R15; Scale, Appearance and Build Player Choice; Collision Default (unchanged); Animation Clips Player Choice; Abilities Legacy.
- **Verified:** Play Solo on v14 had 0 errors; the character was R15, the player's own avatar with 4 accessories/clothes and HeightScale 1.0.
- **Still private:** no audience change. Not tested: real phones, multiplayer with different avatar sizes on the live place.
