---
tags: [roblox, lantern-keepers, project-log]
---
# Lantern Keepers

Repo: `/workspace/roblox/lantern-keepers` (Rojo; git). Related: [[Haunted Mall]] · [[Game Quality Playbook]]. Lite zip: `/workspace/roblox/lantern-keepers-lite.zip`.

## Pitch
A cozy co-op game. Emberbrook emptied out one family at a time, and then the fog came. By day you gather, grow, craft and rebuild the village. By night you keep the lamps lit and **warm** the lonely fog sprites until they remember they're light. No combat, no death. Theme: *light against loneliness*.

## Core loop (424 s per in-game day)
- **Day (240 s):** gather (per-player nodes, deterministic yields), garden (real-time crops), craft, run villager requests, contribute materials to landmarks.
- **Dusk (20 s):** banner and lamps flicker.
- **Night (150 s):**
  - Raise your lantern to warm sprites. Shy sprites need you to lower it and stay close.
  - Refuel lamps.
  - Share warmth with chilled friends.
- **Dawn (14 s):** summary with a personal thank-you note, Embers, XP, Glow and seeds.
- **Meta:** 8 landmarks × 3 stages across 5 chapters, gated by Glow. Restoration is shared in co-op, the world rebuilds, and villagers move back in.
- **Roles (free to switch):** Lamplighter, Gardener, Tinker, Cook. Each has mastery up to level 10.

## Story
Cast:
- Tobiah (ferryman)
- Goldie (baker)
- Pip (9, writes to his sister Juniper)
- Miss Odette (teacher)
- Hollis (clockmaker, grieving Mae)
- Wren (the last keeper, whose letter arrives at the end)

There are 14 collectible pages (Wren's Journal I–VIII and Letters to Juniper #1–6). The ending reveals "you didn't do it alone. That was the whole secret." Bible: `docs/STORY.md`.

## GUI highlights
- Token-driven Theme ("Hearthlight storybook": parchment by day, indigo by night, ember accent).
- Springs, squash-and-stretch and stagger; everything honors reduced motion.
- Dual shadows for depth.
- ViewportFrame 3D item and cosmetic previews.
- 40 custom icons on one sheet.
- Typewriter dialogue with portraits and choices.
- Custom ProximityPrompt chips with device glyphs.
- Router with a CanvasGroup used only during fades.
- Safe areas, gamepad on every screen, text scale, colorblind palettes, high contrast and captions.

Mockups: `docs/screens/*.png`.

## Log
### 2026-10-21: First full build (v0.9)
- Built everything: research, concept, story, 22 server modules, the client UI kit (11 components), 10 screens, world FX, balance tool, refund webhook example, docs, mockups, icon, thumbnails and store docs.
- Checks: compile_fail=0, luau-lsp strict clean, selene 0/0, BUILD_OK.
- Mid-session additions requested by Owner:
  - Text-safety audit for Roblox's Oct 21 TextChatService update. The Wishing Board now has a 120 s cooldown that persists across rejoins and server hops, plain-text rendering, and fails closed. ChatVersion is pinned.
  - No gambling-like hooks: gathering yields became deterministic, and the "crate" product was renamed "Lantern Oil for Everyone".
- **Not playtested in Studio.** Nothing has been published or spent.
- Placeholders still to fill: 3 passes, 2 products, 7 badges, Ambience and Music sounds, the icon sheet, paper texture and portrait image IDs.
- Thumbnails are AI concept art and must be replaced by real captures before going public.

## From Owner's PC copy (merged by Vault Keeper, 2026-10-21 ~10:35 PM local)
- PC working copy: `C:\Users\[user]\Documents\Roblox\lantern-keepers` (Rojo 7.4.4, git, latest `fb3a187`). This is where Studio playtesting and fixes happen. Full playtest report: `docs/PLAYTEST_1.md`.
- Mockups on the PC are `docs/screens/*.jpg` (PNG originals on the box).

### Owner's to-dos (not Claude's)
1. Upload the icon sheet and pick Ambience and Music sounds.
2. Create the 3 passes, 2 products and 7 badges, then send the IDs so they go into `Config`.
3. Replace the AI concept thumbnails with real gameplay captures before going public.
4. Publish in Studio himself. Nothing gets published or spent by Claude.

### 2026-10-21 ~2:00 PM local: Set up on Owner's PC
- Unzipped the lite zip to `C:\Users\[user]\Documents\Roblox\lantern-keepers` (next to `haunted-mall`, outside OneDrive).
- Installed, with Owner's OK: **Rojo 7.4.4** (`%USERPROFILE%\.rojo\rojo.exe`) plus its Studio plugin, and **Git 2.56.0** (portable MinGit in `%LOCALAPPDATA%\Programs\MinGit`, added to the user PATH). Both are official GitHub releases. $0 spent.
- Not installed: selene, luau-lsp, luau-compile. `tools\check.ps1` skips those, so on the PC it only proves the Rojo build.
- Git repo initialised on the PC: first commit `e512eb8` (import of v0.9). `tools\check.ps1` on the PC: **BUILD_OK** (linters skipped).
- Studio trouble (~2:00–2:15 PM):
  - The old 2024 launcher in `C:\Program Files (x86)\Roblox` is broken. It asks Roblox's retired setup URL and gets "HttpQueryInfo … Forbidden". It runs as admin, so Claude can't close it. Two copies were left running and may block Studio updates. **Owner: end both `RobloxStudioLauncherBeta` in Task Manager, and consider uninstalling that old launcher.**
  - The working Studio is `%LOCALAPPDATA%\Roblox\Versions\version-7aaa6838d36c4448\RobloxStudioBeta.exe` (updated today). It opened with `LanternKeepers.rbxlx`.
  - Owner declined screen access to the Studio window, so the playtest hasn't started. Nothing has been runtime-tested yet.
- Owner then allowed Studio access, and the playtest went ahead (next entry).

### 2026-10-21 ~2:20–3:00 PM local: Playtest 1 (Studio, solo desktop)
Full report: `docs/PLAYTEST_1.md` in the repo. Commits `f64c756` → `5a10961`.
- **Before the fixes the game didn't run at all.** The server crashed on its first setup line (scripts may no longer set `Lighting.Technology`), so there was no village, no saves, no day/night and no spawning.
- **15 bugs fixed.** The big ones:
  - The server crash above.
  - The main menu showed only sky (StreamingEnabled with no character).
  - Roblox's top bar and player list covered the HUD.
  - **Journal → Requests was always empty, in live servers too** (a BindableEvent copied the profile, so the copy got the requests).
  - **The lantern beam had no visible light** for avatars with dynamic heads (the head is swapped in after spawn).
  - Day-1 requests came from villagers who hadn't moved in yet.
- **Works now:** the menu, Settings, the intro, gather → craft → contribute, planting, pages, villager talk with request choices, dusk/night (lamps drain, sprites warm into Glow), dawn rewards and summary card, Journal, Shop and Map.
- **Fixed but not yet checked in Studio:** the beam light, Plant card layout, request label layout, request filtering, and the dawn dialogue waiting for the summary card.
- **Recommendations (not done):**
  - The beam aims with the camera, not the mouse; add a reticle.
  - Put a marker or moss near spawn for the first objective.
  - Hide prompt chips during dialogue.
  - A few copy and layout nits.
- **Still untested:** 2–4 players, gamepad, devices, saves/session lock (needs a published place) and the geometry sweep.
- **Tooling:**
  - Rojo's live-sync Accept button crashes in Studio 0.744, so Claude used `rojo build -o LK-play.rbxlx` and reopened the file instead.
  - At 9:25 PM Studio had signed out, and it now needs Owner to sign in (QR or code) before the remaining checks.
- Nothing published, no Robux or money spent.

### 2026-10-21 ~9:25–10:00 PM local: Medieval town setting + re-checks
- **Owner's ask:** make the whole setting a small medieval city. Done in a new module, `server/CityBuilder.luau` (commit `bff6ea6`):
  - A walled island town: 8 round towers, a gatehouse with portcullis, jetty and rowboats.
  - About 142 timber-framed townhouses (two rows inside the wall, plus infill between landmarks).
  - Cobbled streets and a market square with stalls and carts, barrels, crates and trees.
  - Far shores all round the lake: castle on a hill with its town, windmill, forest, farms, snowy mountains.
  - At night windows light up, more as the village is restored (15% → 85%). Far towns stay lit.
  - Purely decorative: it keeps clear of every gameplay spot. Builds in about 0.4 s, about 3k parts.
- **Screenshots:**
  - ![[Lantern Keepers town/town_day_aerial.jpg]]
  - ![[Lantern Keepers town/town_market_street.jpg]]
  - ![[Lantern Keepers town/town_night_aerial.jpg]]
- **Re-checked:** Plant cards, request labels, and requests skipping villagers who haven't moved in. The beam light now exists and turns on with BeamOn.
- **Two new spawn bugs found and fixed** (no lantern or beam if you pressed Play while the server was starting, or after my earlier beam fix). Both checked in Studio.
- **Not done yet:**
  - phone performance check of the extra parts;
  - 2–4 players, gamepad, devices, saves.
- These real gameplay captures are the kind Owner needs to replace the AI concept thumbnails (once the art is final).
- Nothing published, no money spent.


### 2026-10-21 ~10:56–11:25 PM local: polish-v2 (Roblox Dev, on the box)
- **Base change:** Owner's Claude playtested on the PC, so its `main` (imported as `pc/main`, fb3a187) is now the source of truth. New branch **`polish-v2`** = pc/main + all polish-v1 work. `master` and `pc/main` are untouched. Bundle: `/workspace/roblox/lk-polish-v2.bundle`.
- **Conflict rule:** Claude's Studio fixes win for gameplay, world and runtime. Roblox Dev's versions win for the toolchain, tests and design tokens. Kept from Claude:
  - `onLoaded` everywhere
  - late-join hooks
  - core HUD insets and the player-list gap
  - `summaryPending`
  - Contextual strokes
  - `APPEARANCE_WAIT`
  - Journal and Plant layout fixes
  - the walled town (CityBuilder)
- **Added on top:**
  - `check.sh` (ALL GREEN, 70 Lune tests)
  - strict typing
  - Lamplight design system and redesigned screens
  - graphics tiers (Auto/Low/Medium/High)
  - MoodFX and LanternFX
  - ambient zones for the town
  - loading screen
  - thank-you codes and the Founding badge (IDs are placeholders)
- **Fixes:**
  - Inverted roofs on the landmark houses, lamps, Well and Bell.
  - A zero-length Well path that made a NaN CFrame.
  - World prompts are now hidden during dialogue (playtest open item 3).
- **Combat stays out:** `keeper-arts-experiment` is not merged. Lantern Keepers is non-violent co-op, that branch was WIP and never playtested, and combat lives in [[Cloudline Clash]].
- **Images (all labelled):**
  - ![[Lantern Keepers polish-v2/before_after.png]]
  - ![[Lantern Keepers polish-v2/02_hud_night.jpg]]
  - ![[Lantern Keepers polish-v2/render_night_hill.jpg]]

  Renders are offline Blender renders of the real server build, and the screens are HTML mockups. None of them is an in-game capture.
- **Docs:**
  - `docs/PERF.md`: 3,372 parts, 18 lights, 8 shadow candidates, tier table, Device Emulator steps.
  - `docs/UI_STYLE_GUIDE.md`, `docs/ASSETS.md`.
  - `CLAUDE.md` §0: two agents and a HANDOFF section.
  - `CLAUDE_PROMPT.md`: verify polish-v2 first, then ranked add-ons.
- **Owner's steps:**
  1. Pull the bundle on the PC.
  2. Playtest polish-v2 in Studio.
  3. Run a Device Emulator perf pass.
  4. Upload the placeholder assets when ready.
  5. Publish only if he chooses.
- Nothing published, uploaded or spent.
- 2026-10-22: world tests for the walled town → [[Roblox/Lantern Keepers polish-v2/World tests for the walled town 2026-10-22]]
