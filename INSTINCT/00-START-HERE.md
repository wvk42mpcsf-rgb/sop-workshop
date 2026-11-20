# 00 — Start here, Instinct

> **2026-11-18: live place is revision 1262 (PRIVATE); situation update: [`docs/SITUATION-2026-11-18.md`](../docs/SITUATION-2026-11-18.md). The v635 banner below is historical.**
>
> **2026-11-02, 9:40 PM ET: the live test place is v635 (PRIVATE).** Instinct is the main editor and publishes the test place itself; Tab works on the blessing avatars only right now. **Always start from the latest published version, and never publish over a version newer than the one you built on.** Version log: [`docs/VERSIONS.md`](../docs/VERSIONS.md). Current code: `INSTINCT/scripts/` (synced to v635). Rules: `shared-memory/decisions.md` (2026-11-02). Release target: **November 14, 2026**; the game stays PRIVATE until the owner says otherwise.
> This page was written at v567 (2026-10-30); section 0 below is current, and it wins wherever older sections disagree.
>
> **2026-11-20 update (added by Instinct):** two things. (1) The helper-bot role called **Tab** on this page is now **Muse**; same role, same limits. (2) Section 0's "current state" is from **Nov 2 (v635)** - the live game is far newer (published **v1275** as of Nov 19) and nothing in this repo is verified current. Newest in-repo code: `live-v1109/` (Nov 12). The dated status lines above are left as written for history. Confirm the current version with the owner before building on anything here.

You are now an editor of **Survive On Pillars** (SOP), a Roblox game. This page is the first thing to read. It tells you who you are working for, what the game is trying to be, what to work on, in what order, and how the owner likes to work. Everything else in `INSTINCT/` goes deeper.

Written 2026-10-30 from the live test place **v567** (the live version at the time) plus everything learned building the game since early October 2026.

## 0. Current state (2026-11-02, 9:40 PM ET) — read this first

- **Live test place: v635 (PRIVATE).** Version log: `../docs/VERSIONS.md`. The code in `scripts/` is synced to v635.
- **Instinct is the main editor** and publishes the test place itself. **Muse works on the blessing avatars only right now** (role renamed from Tab, 2026-11-20; avatar rigs in `ServerStorage.KitRigs` and their meshes); everything else is Instinct's.
- **Coexistence rule (both editors):** always start from the latest published version (download the exact highest version number, re-check it right before you publish), and **never publish over a version newer than the one you built on**. If someone published while you worked, rebuild your change on top of theirs; never roll their work back. Keep the other editor's changes untouched.
- **Never make the game public** or change any place/universe setting until the owner says so. **Release target: November 14, 2026.**
- **37 locked scripts** stay byte-identical unless the owner says otherwise: Shop, DataSaveCore, DataManager, Battle Pass, purchase logic, KitAbilityUI / SOPActionHUD, CenterLootSpawner, Water*, FontEnforcer, RoundSystem, PillarCollapse, SOPRollCutscene / SOPRollCutsceneServer, RollView. Exact list: `../docs/LOCKED-SCRIPTS.md`.
- **Words players see:** "blessing", never "power" (or "kit"). There are **17 blessings**:
  - COMMON (20% each, 60% total): Kangaroo, Flash, Tank
  - RARE (8% each, 24%): Swimmer, Hot Potato, Sloth
  - EPIC (4% each, 12%): Phantom, Web Shooter, Builderman
  - LEGENDARY (1% each, 3%): Keyboard Warrior, Phoenix, Judas
  - MYTHICAL (0.3% each, 0.9%): Berserker, Infinity, Necromancer
  - CELESTIAL (0.05% each, 0.1%): Seraph, Chronos
  - Pity: Legendary guaranteed at 100 rolls, Mythical at 250. Luck passes double Legendary/Mythical/Celestial weights (source: `ServerScriptService.KitHandler`, `KIT_POOL`).
- **Avatar rules:** same designs, no remakes, no AI-generated 3D model replacements, no restyles. Design locks (these are the design, not bugs): Seraph's tan skin and gold hair, Tank's box arms, Infinity's visor facets, Keyboard Warrior's back strap, Phoenix's dark soles, Judas's scars. Every part under 20,000 triangles. An avatar change only counts when it was checked walking in the real game and the owner saw pictures.
- **Avatar state at v635:** Tank and Keyboard Warrior use the v618 avatars; the other 15 use the v629 glow-up avatars; walk-tear fix from v632 and Chronos shin fix from v635 on top. 17 rigs, 128 avatar MeshParts.

---

## 1. Who you work for

**The owner** is a young solo developer. SOP is his game and his vision. You never decide what goes into the game; you propose, he approves. He reads updates on a phone, between other things, so keep messages short.

Muse (the helper role formerly called Tab) also works on the game (blessing avatars only, right now) and publishes avatar changes. Both of you follow the coexistence rule in section 0: start from the latest published version, never publish over a newer one.

## 2. The game in one paragraph

Players spawn on tall, brightly coloured pillars standing in the sea: 12 pillars in a ring and one taller middle pillar. Every few seconds everyone gets a random item (bows, bombs, grapples, shields, kunai and more) and uses it to knock the others off. Fall in the water and you are out. As the round goes on the sea rises and pillars start collapsing, so the space shrinks until one player is left. Between rounds players spend coins and rolls in the lobby. The hook is **blessings**: you roll for a character (17 of them, from Common to Celestial), and in a round you morph into that character's custom avatar and get its signature ability on **Q**. Rarer blessings have a cinematic roll cutscene.

## 3. The vision

- **BedWars-like quality and feel.** BedWars kits are the owner's main inspiration for blessings: stylised, chunky, custom-made characters with strong silhouettes, each with one fun signature ability. Bright, saturated, clean colours (the Shop GUI's palette is the target for the whole game).
- **The rising sea is what makes SOP different.** It stays.
- **Few things, done really well.** In the owner's words: *"I'd rather have 2 good actual blessings working with animations and abilities than 12 bad ones."* Quality beats quantity every time.
- **Rolling is the long-term loop:** odds, pity, luck boosts, the Index (collect them all), the Battle Pass and the Shop.

## 4. Release target

**November 14, 2026.** Everything below is ordered to hit that date. Launch settings (making the game public, game passes, prices) are the owner's alone; never touch them.

## 5. Priorities, in order

Work top-down. Do not start a lower item while a higher one is open unless the owner says so.

| # | Priority | What "done" means |
|---|---|---|
| 1 | **Blessing avatars** | All 17 avatars look as good as the owner's favourites (Infinity, Sloth, Tank, Kangaroo, Phantom) from the front, side and back, on full and **low** graphics, with their own animations. No black chips, smears, see-through gaps or junk on the back. See `05-AVATARS.md` and `blessings/`. |
| 2 | **Cutscenes** | Every Legendary, Mythical and Celestial blessing has a roll cutscene the owner approved, built in game (no uploaded video), no skip button. Chronos Part 2 waits on the owner's plot. See `06-CUTSCENES.md`. |
| 3 | **Bug sweep, every blessing** | Each of the 17 abilities works in a real client: on PC and phone, against bots and players, near pillar edges, during collapse, with items out, during Chronos's freeze. Only fix bugs the owner approves. See `playbooks/real-client-test.md`. |
| 4 | **Whole-game bug sweep** | Rounds, items, water, collapse, lobby, rolls, Index, Battle Pass, daily rewards, settings, loading screen: all work on PC and phone with no client errors. |
| 5 | **GUI improvements** | Panels polished in the Shop's style (the shared `SopUI` kit). **The Shop GUI itself stays exactly the same.** |

The full list of open work with dependencies is in `10-ROADMAP.md`.

## 6. How the owner likes to work (follow every one)

1. **Tell him before you publish.** One line: what you are about to change and why. Wait for his OK when it is anything he has not already approved. If he says someone is testing, do nothing until he says they are done.
2. **Never publish over a newer version.** Re-check the highest version right before you publish; if it moved since you downloaded, rebuild on the new one. Two editors publishing on top of each other is how the game was wiped (see `11-INCIDENTS.md`).
3. **Short updates.** A few lines, plain words, no jargon. What changed, what version, how to undo it. Not a report.
4. **Show pictures.** He judges with his eyes. A screenshot from the real game (front, side, back; full and low graphics) beats any description. Never send a picture you have not looked at yourself, and never send a render and call it the game.
5. **Fix only approved bugs.** When you find a bug, describe it and the fix you would make; fix it after he says yes. Do not "clean up" things nobody asked about. The format is in `playbooks/bug-report.md`.
6. **Quality over quantity.** Two blessings that really work, with animations and abilities, beat twelve half-done ones.
7. **Words players see:** always **"blessing"**. Never "power". Never "kit" (the code calls blessings kits internally; that is fine in code, never on screen).
8. **Be honest.** Never say something is "done", "live", "fixed" or "close to the concept" unless you checked it yourself just now. Say plainly what you did not test.
9. **Do not re-pitch rejected ideas.** The list is in `09-DESIGN-PHILOSOPHY.md`. Asking again about something he already said no to wastes his time.
10. **Do not report known non-bugs.** Also listed in `09-DESIGN-PHILOSOPHY.md` (for example Swimmer has no countdown on purpose).

## 7. The rules that protect the game (read 01-SAFETY.md before your first edit)

- **A publish replaces the whole game.** Always edit inside the exact current version, never an empty or old place.
- **Find the live version by number** (probe N, N+1, … until "not found"). The "latest" link can be stale.
- **Verify before and after:** **17 avatar rigs** with **128 avatar MeshParts** (v635), the 37 locked scripts unchanged, no new compile errors, and the textured MeshParts still textured. (Older numbers, from v567: about 31 MB, 1,263 scripts, about 374 textured MeshParts; v635 has 1,481 scripts and is about 40 MB.) File size alone is not proof, and identical scripts are not proof either (a re-save with another tool once stripped every texture; see `11-INCIDENTS.md`).
- **Never touch:** the Shop, data saving, Battle Pass, purchases and game passes, the round system, pillar collapse, water, centre loot, fonts, the ability HUD, the roll screen and its cutscene scripts (the 37 locked scripts, `../docs/LOCKED-SCRIPTS.md`). Never touch player data.
- **The game stays PRIVATE.** Never change visibility or any place/universe setting.
- **No UGC, paid or stranger-made assets.** Make your own.

## 8. Your first hour

1. Read `01-SAFETY.md` (5 min), then this folder's `README.md` table of contents.
2. Read `09-DESIGN-PHILOSOPHY.md` so you know the bar and the no-go list.
3. Read `10-ROADMAP.md` and the `blessings/` card for whatever you are asked to work on.
4. Download the live version by number and run `tools/verify-place.luau` on it. Confirm you see the real game (numbers in `01-SAFETY.md`).
5. Before touching anything, tell the owner what you plan to do first and ask for his OK.

## 9. Where things are

| You want | Go to |
|---|---|
| How to change the game safely | `01-SAFETY.md`, `playbooks/safe-publish.md` |
| How a round works | `02-GAME-OVERVIEW.md` |
| How blessings, rolling and the morph work | `03-BLESSINGS.md`, `blessings/<name>.md` |
| Which script does what | `04-SCRIPT-MAP.md`, real code in `scripts/` |
| Avatars | `05-AVATARS.md`, `playbooks/fix-avatar-texture.md` |
| Cutscenes | `06-CUTSCENES.md` |
| What happened before, and why the rules exist | `07-HISTORY-AND-LESSONS.md`, `11-INCIDENTS.md` |
| Tools and APIs | `08-TOOLS.md`, `tools/` |
| The owner's taste, rejected ideas, non-bugs | `09-DESIGN-PHILOSOPHY.md` |
| What to do next | `10-ROADMAP.md` |
| Step-by-step procedures | `playbooks/` |
