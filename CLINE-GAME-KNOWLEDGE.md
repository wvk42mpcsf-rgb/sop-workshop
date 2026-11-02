# Survive On Pillars — working knowledge digest (Cline, 2026-10-31)

Read-only notes from a full pass over `sop-workshop`. Sources are named so anything can be
re-checked. Nothing in the game or on Roblox was touched to write this.

## 1. What this repo is

`sop-workshop` is the **shared workshop** for a private Roblox test place called **SOP Test**
(game: *Survive On Pillars*). It is not the live/game repo and not the backup: it holds docs,
handbooks, read-only code exports, a stale `.rbxl`, helper scripts, and per-editor logs.
The owner approves everything; editors propose.

**Authority order when two files disagree (newest wins):**

1. `CLINE/LOG/2026-10-31-tab-abilities/BUGS.md` — v576 base, fixes in v577/v578 (newest)
2. `CLINE/LOG/2026-10-31-overnight/*` — v567→v575 (VERSIONS, CHANGES, BUGS, BALANCE, PROPOSALS)
3. `CLINE/*.md` handbook — written against **v567**; solid on rules, drifts on version numbers
4. `shared-memory/` — last synced at v511/v516 (Oct 26–27); `SCRIPT-INDEX.md`, `live-v508/`,
   `place/` (v508) are **history only — never build or publish from them**

Folders: `CLINE/` (handbook + v567 script export + verify tool + blessing cards + playbooks),
`shared-memory/`, `learning-loop/` (scored owner feedback, `preflight.py`), `docs/` (a 638 KB
changelog, audits, art rules), `reference/roblox-vault/` (general Roblox knowledge, other games),
`tools/` + `scripts/` (scratch/older helpers), `blender/`, `cutscenes/`, `ui/`, `place/`, `live-v508/`.

## 2. The game in one page

Last-one-standing knock-off on pillars above a rising sea. Nobody dies from hits (health is set
huge at round start) — **the only way out is the water.**

- **Map** (`Workspace`): 12 outer pillars (`Arena.Outer1..12`) on one ring, centre (200, 0),
  170 studs from the middle pillar, tops ≈ Y143; `MiddlePillar` at Y163 (never collapses);
  lobby `LobbyHub` ≈ Y480; sea surface ≈ Y−1 (`WATER_Y = -1`); invisible `ArenaBarrier`;
  `Bots`, `LeaderboardHub`, `GrapplingSystem` (legacy), `SOPAmbience`.
  Ring→ring ≈ 88 studs, ring→middle 170 — every ability range is tuned to these.
- **Round** (`RoundSystem`, LOCKED): 15 s intermission (skip vote) → teleport to pillar tops,
  `InRound = true` (this morphs the player into the blessing avatar via `KitMorph`) → bots fill
  empty pillars → freeze + 3-2-1 "FIGHT!" → 60 s fight, an item every 10 s (`ItemCap` 20),
  centre loot orb every 25 s → **sudden death**: over 120 s the sea rises to Y195, 35 % faster
  from 50 % (`SuddenDeathPacing`), percent published as `Workspace.SOPWaterPct` → from 52 %
  water `PillarCollapse` sinks one random outer pillar every 2.5 s (two protected until 85 %) →
  out = water (≈3 s drown, `WaterDeath`, credit via `KnockTag`) → last one standing wins
  (100 coins, ×2 Double Coins, ×1.5 VIP, 250 BP XP); 2+ alive 30 s after the rise stops = draw.
- **Chronos** freezes the whole round clock, water, collapse and draw timer (`SOPTimeStoppedUntil`,
  `SOPWorldClock`) — the single most common source of cross-system bugs.
- **Economy/loop**: 17 blessings rolled from `KitHandler.KIT_POOL`; odds are **final**:
  Common 60 / Rare 24 / Epic 12 / Legendary 3 / Mythical 0.9 / Celestial 0.1 %; pity = exactly a
  Legendary at 100, exactly a Mythical at 250 (no Celestial pity, no Epic pity); luck passes
  change only Legendary+ weights; a luck potion makes the next roll exactly its tier. A roll
  auto-equips only if rarer. No rolls/equips mid-round.
- **Blessings (17)** — Common: Kangaroo (Bound, 10 s), Flash (Lightning Cloak, 16 s),
  Tank (Belly Flop, 16 s); Rare: Swimmer (Water Dash, 24 s), Hot Potato (Bomb Pass, 16 s),
  Sloth (Hibernate, 18 s); Epic: Phantom (Phase Walk, 16 s), Web Shooter (Web Swing, 6 s =
  regrow), Builderman (Bridge Builder, 16 s); Legendary: Keyboard Warrior (CAPS LOCK, 14 s),
  Phoenix (Dive 16 s + one rebirth/round), Judas (Thirty Pieces, 14 s); Mythical: Berserker
  (Rage, 30 s), Infinity (Hollow Singularity, 18 s), Necromancer (Raise Dead, 16 s);
  Celestial: Seraph (Glide, 15 s; now max 6 s flight, 15 s regap), Chronos (Temporal Stasis, 25 s
  + 7 s freeze). Base stats walk 16 / jump 50 / mass 1.0; mass = knockback resistance.
- **Items (25)**, equal odds, from `ServerStorage.Items`: Shield, Longbow (4), Fireball,
  SlamHammer, Hookshot, PhoenixFeather, LaunchPad, GustFan, SwapBlaster, TurboSoda,
  BlackHoleBomb, BananaPeel, FreezeRay, ThunderBat (4), FrostAxe (3), Shadow Kunai (3),
  MagmaWrench, WindSword (parry), BubbleWand, CometGauntlet, SpringGlove, FireworkRocket,
  RubberBall, JellyWall, MirrorDecoy.
- **Avatars**: `ServerStorage.KitRigs.<blessing>`, one per blessing, R6 body with invisible
  collision parts + visible `Skin_*` MeshParts (SurfaceAppearance + TextureContent on the same
  texture) + an `Animate` LocalScript with that avatar's own uploaded animations.
- **Cutscenes**: Legendary+ only, in-game 2D ScreenGui scenes (`SOPBlessingCutscenes` engine +
  one module per scene; Infinity has its own locked pair). No skip button. Approved: Chronos
  Part 1, Keyboard Warrior v7, Infinity. `/cutscene <name>` for the owner/test account.
- **UI**: one shared kit `ReplicatedStorage.SopUI`; the **Shop GUI is the owner's favourite and
  never changes**; new panels copy its look. Lobby HUD buttons: Shop, Roll, Blessings, Index,
  Battle Pass, Inventory, Daily Rewards, Quests, Settings, Spectate.
- **Words**: players see **"blessing"**. Never "power", never "kit" (code may say kit).

## 3. Where the version actually stands (the one real ambiguity)

Docs and the live place have drifted apart — worth resolving before any edit:

| Claim | Where | Reality check |
|---|---|---|
| live = **v567** | `CLINE/*.md` handbook | true only until Oct 31 morning — **live is v592** (see the sweep log) |
| v568–v574 published | `CLINE/LOG/.../VERSIONS.md` | each verified before/after (scripts, 17 rigs, 374 textured, PRIVATE) |
| v575 written | `CHANGES.md` | `VERSIONS.md` rows say v575 published; the 7:49 AM check says **v575 did not exist**. One of the two is wrong. |
| **v576** is the base Tab fixed on | `LOG/2026-10-31-tab-abilities/BUGS.md` | provenance not documented — no VERSIONS row, no CHANGES row |
| v577, v578 | same file | Tab's ability sweep (23 fixes + owner's 10:01 AM yeses) |
| **v579–v588** | **nowhere in the repo** | Tab's animation pass (all 17 `Animate` scripts, Phantom/Phoenix anim ids) + full avatar texture redo (old parts in `SOPAvatarFix_Old`, +170 textured) |
| v589 | `LOG/2026-10-31-cline-v589-test-blessing.md` | Cline: `Cline Test` test blessing (removed again in v591) |
| v590 | not logged by its author | v589 + Tab's 3 rig animation id fixes (Builderman jump/fall, Tank fall, Web Shooter fall) |
| v591 | exact copy of v588 | removes the test blessing — and silently reverted v590 too |
| **v592** | `LOG/2026-10-31-cline-v592-bug-sweep.md` | Cline bug sweep: Phantom name tag, Necromancer failure reasons, Seraph glide freeze/lobby |

**Consequence:** the first task with a key is a pure read — probe N, N+1, … to find the true
highest version, download it by number, run `CLINE/tools/verify-place.luau`, and diff the script
list against `CLINE/scripts/` (v567) + the CHANGES tables (v568–v578) to see what is really live.
Do not trust any single doc for "what version are we on".

## 4. The rules that actually matter (and why each exists)

A publish uploads a **whole place file** and makes it the place. No merge, no diff, no undo for
players who join in between. Four incidents in 48 h produced the rules:

| Incident | What broke | Rule |
|---|---|---|
| v554, v555 | an editor's own 1 KB test place, then a bare baseplate → live game became a baseplate | build only inside a fresh download of the current version |
| v558–v561 | 1 Part + 1 Script padded with zero bytes to 12/20/40/50 MB | file size is not proof |
| v562–v566 | full game, **all 1,263 scripts byte-identical**, every texture stripped (374 → 0 textured MeshParts, all 110 on rigs) by a re-save through another tool | identical scripts are not proof; count textures |
| stale "latest" link | served v552 while v555 was live | probe N, N+1, … |

Mandatory pre/post-publish numbers (v567 baseline): ~31.6 MB, **1,263 scripts**, **17 rigs**,
**374 textured MeshParts (110 in KitRigs)**, 9 textured Decals, 20 textured Beams, universe
`visibility = PRIVATE`. `CLINE/tools/verify-place.luau` prints exactly these and ends with
`RESULT: looks like the full game` or `NOT SAFE TO PUBLISH`.

**LOCKED — propose only, never edit:** Shop (`ShopGui`, `ShopConfig`, `ShopService`,
`ShopProducts`, `ShopPurchaseHandler`, `ShopCatalog`, `PurchaseHandler`), data saving
(`DataSaveCore`, `DataManager`, `InventoryManager`, `ServerUtil` money helpers), Battle Pass
(`BattlePassData`, `BattlePassXP`, `BattlePassClaimServer`, `BPPreviewSetup`, `BattlePassUI`),
purchases/game passes, round flow (`RoundSystem`, `SuddenDeathPacing`, `PillarCollapse`), water
(`WaterDeath`, `WaterImmune`, `WaterFX`, `WaterSurfaceFX`, `Arena.WaterController`), centre loot
(`CenterLootSpawner`), fonts (`FontEnforcer`), ability HUD (`KitAbilityUI`, `SOPActionHUD`,
`SOPActionHUDCore`), the roll screen and roll cutscene (`SOPRollCutscene`,
`SOPRollCutsceneServer`, `RollUI.RollView`).

**Also never:** touch player data (no data-store reads/writes, no test grants to real players);
change visibility or any universe/place setting; add UGC/paid/stranger assets; add a parallel
system next to an existing one (a new blessing goes in the catalog + pool + panel, never its own
leaderstats); delete `ServerStorage.SOPv*_Removed` folders (they are the rollback copies);
publish while someone is testing; put keys/cookies in the place or the repo (`.gitignore`
already blocks `.env`, `*ROBLOSECURITY*`, `*token*`, `*.key`, `*.rbxsec`, …).

**One publisher at a time.** Owner decisions logged: only one editor publishes; the other stops
while anyone tests or publishes; the previous editor is out and Gritz is the main editor
(2026-10-30). A second editor publishing over a `main`-based build is the exact failure mode
that wiped the game three times.

## 5. How a change is actually made (the pipeline)

```
probe  GET apis.roblox.com/asset-delivery-api/v1/assetId/<PLACE_ID>/version/<N>   (x-api-key)
       → JSON {"location": ...} then GET it = .rbxl bytes
       NB: a missing version answers HTTP 200 with an error body — check for a location, not the status
edit   deserialize the .rbxl, change only what you need, serialize to candidate.rbxl
       (the handbook's toolchain is `lune` + @lune/roblox; Studio: File → Open, edit, Save to File)
check  verify-place on base, on candidate, and a diff of every locked script's Source hash
       + secret scan of every changed script; keep the base as pre-v<N>.rbxl
publish POST apis.roblox.com/universes/v1/<UNIVERSE_ID>/places/<PLACE_ID>/versions?versionType=Published
        Content-Type: application/octet-stream, body = .rbxl bytes → {"versionNumber": N}
verify re-download that version by number, byte-compare to the candidate, read the universe back
       as PRIVATE, then join with a test account and look (front/side/back, full + lowest graphics)
```

## 6. The owner's taste (this is the real spec)

Young solo dev, reads updates on a phone, wants short plain messages and **pictures from the
real game**. His line: *"I'd rather have 2 good actual blessings working with animations and
abilities than 12 bad ones."* Release target **Nov 14, 2026**.

- **Bar to copy:** avatars = Infinity, Sloth (favourites), Tank ("very simple but great"),
  Kangaroo, Phantom — BedWars-kit style, chunky, big expressive faces, printed textures, solid
  sculpted hair, saturated. UI = the Shop GUI. Cutscenes = Chronos Part 1, Keyboard Warrior v7,
  Infinity. VFX = the blessing's own colour theme, custom, not neon.
- **Avatar method is locked:** 3 concept images → he picks one → that single image → image-to-3D →
  fit once onto R6 → cut into 6 parts → bake 1024 px textures → own animations → only small
  targeted fixes after. Never hand-build/procedural, never rebuild a nearly-right avatar.
  Check side, back, legs, feet, and **lowest graphics** (phones show UV bleed).
- **Rejected — never re-pitch:** earnable luck potions; daily free roll; kill-streak banners /
  bounties; item rarities; random round events; any odds/pity change; motion-graphics cutscenes;
  3D story cutscenes; uploaded-video cutscenes; hand-built avatars; ghost-tail legs; gold/armoured
  Chronos; white-skinned or silver-haired Seraph; surfboard/heights change for Swimmer; floating
  halos baked into concepts; changing the Shop GUI.
- **Not bugs — never report:** Swimmer has no water countdown (and hair/back print are approved;
  holding an item while swimming is fine); small Battle Pass text; Chronos's hourglass position;
  draws and the water pace; the "No one in range!" toast (cooldown is refunded); invite/favourite
  rewards.
- **Behavioural lessons (scored, `learning-loop/game-lessons.md`):** get a reference before
  building anything creative (G001); only report real reproducible bugs with steps (G007); when
  he says stop, stop everything including test loops (G016); read instructions literally and
  restate scope in one line (G023); vet any repo/download before use (G017); send 4–6 test frames
  before a full render (G008).

## 7. Open work and risks — my read

**Blocked on the owner (nothing to do until he answers):** Builderman + Keyboard Warrior ability
design; Chronos cutscene Part 2 plot; Judas reference picture; the one-string locked `RollView`
"power" fix for Infinity and Seraph; balance calls for Seraph (weakest ability + lowest mass for
the rarest blessing) and Berserker (Mythical with no push and a 30 s cooldown); Hot Potato needs a
second player to see the throw/pass/blast at all.

**Not blocked, just undone:** every-blessing real-client sweep (PC + phone, edges, collapsing
pillars, Chronos freeze); whole-game sweep; GUI polish; real-client checks of the v552–v557
re-bakes (Builderman, KW, Phoenix, Judas, Berserker, Seraph) and low-graphics checks of Flash,
Web Shooter, Seraph, Phoenix bird + egg.

**Highest-value unbuilt ideas** (`LOG/.../PROPOSALS.md`, impact vs effort): hit feedback
(flash + small shake + "thwack", client-only); elimination splash; shared panel open/close tweens;
three lobby tips for the first 30 s; "How to play" signs in the lobby.

**Risks I would flag before touching anything:**

1. **v576 provenance is undocumented** — someone published between Gritz and Tab. Resolve first.
2. **Docs drift**: `CLINE/*.md` says v567 live; VERSIONS.md contradicts itself on v575. Any
   "verify against the handbook" step can silently validate the wrong baseline.
3. **Nothing since v567 was seen in a real client** (Gritz literally could not run the client;
   Tab's v577/v578 also say "not tested in a real client"). 30+ changes — Chronos freeze
   interactions, Seraph's new 6 s flight cap, Phoenix's egg riding the rising water — are
   code-verified only. This is the biggest quality risk and the owner judges in game.
4. **Texture loss is a live, repeated failure** and only detectable by counting. Any tool other
   than the one that downloaded the file can strip textures silently.
5. **Locked-system pressure**: the locked `RollView` still says "power", but the rule is
   "never power on screen" — a rule violation that can only be fixed with an explicit yes.
6. **Round/roster**: `TEST_MODE = true` starts rounds with 1 real player; server max players (60
   in the file vs 12 pillars) was flagged in `docs/RELEASE-AUDIT.md` as a launch blocker, along
   with a 2,499 R$ pass that does nothing, `PreviewIgnoreOwnership = true`, and dev-only grants
   still enabled. All owner-side settings, but they decide whether Nov 14 is possible.

## 8. What I need from the owner, and how I would work

**To read:** place id + universe id + a key scoped for asset delivery (place read) and
`universe-places:write` for publishing; add `asset:read`/`asset:write` only if we upload art.
**Never:** the account login/`.ROBLOSECURITY` — a scoped, revocable key does the whole job and a
session cookie is account-takeover-grade, which the repo rules forbid outright.

**My planned first pass (read-only, zero publish):**
probe to the true live version → download it by number → `verify-place` → dump the script list and
diff against `CLINE/scripts/` (v567) and the v568–v578 change tables → write one honest
"what is actually live vs what the docs claim" report, with the version's numbers.

**Then, on an explicit yes per item:** one change set, inside a fresh download of the top version,
verify before/after, publish, re-download and byte-compare, confirm PRIVATE, and hand back the
rollback version number.

## 9. Tooling note (checked, not assumed)

No Roblox Studio here, but `lune` 0.11.1 (linux-x86_64, from its GitHub releases) installs and runs the repo's own checker. Proof:
joining `place/surviveonpillars-TEST.rbxl.part*` rebuilt the v508 file byte-exactly (SHA-256
`77b491dc…fcc9b`, 26,390,199 bytes, matching `place/README-PARTS.md`), and
`lune run CLINE/tools/verify-place.luau` reported `bytes 26390199 / scripts 1168 / kitrigs 10 /
textured_mesh 223 (50 in rigs) / decal 9 / beam 20 → RESULT: NOT SAFE TO PUBLISH`. That is the
correct answer for v508 (it predates the 7 newer avatars), which also confirms the checker is
discriminating rather than rubber-stamping. The same command with the live file is the first read
when the key arrives. Any path that is not the one that downloaded the file must re-check the
texture counts — that is the v562–v566 trap.

## 10. Voice rule (owner instruction, 2026-10-31)

Owner asked Cline to use `JuliusBrussee/caveman` (v4.0.1, Apache-2.0). Adopted **as a style**, not as an install:

- Chat replies go terse: answer first, no ceremony, one idea per sentence.
- **Payload stays verbatim**: versions, counts (1,365 scripts / 544 textured / 110 in rigs), paths, commands, error text, commit format (`[Cline] ...`). One changed character breaks a publish check.
- Safety lines stay full sentences: publish/rollback, locked systems, secrets, "not tested".
- **No hooks or installer run.** The repo ships an AI coding tool / Cursor `SessionStart` + `UserPromptSubmit` hooks that run bundled Node on every prompt. This sandbox is neither host, so the hooks would change nothing except add third-party code execution. Voice applied by hand.
