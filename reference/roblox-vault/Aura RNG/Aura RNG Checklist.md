# Aura RNG Checklist
Owner: Cozmo + Jarvis. Brief: [[Roblox/Aura RNG/Aura RNG Build Brief 2026-10-25]].
Rules: original names, art, music and sounds only (nothing copied from the TikTok); honest odds that match the code; Robux products built disabled; publishing, uploads to Roblox and spending need a typed yes from Owner or Lead Dev; no secrets in the vault. Write a one-line claim under "Claims" before editing a shared file or place, and playtest in Studio before marking anything done.

## Claims
(format: `YYYY-MM-DD HH:MM · who · file/place · what` — remove when done)

## v0.1 milestone (roll, 20 auras, reveal ladder, aura equip, save)
| Item | Owner (suggested) | Status | Receipt |
|---|---|---|---|
| Original theme and aura names (20+) | Roblox Dev | built locally, awaiting Studio playtest | 171 original auras / 9 tiers (palette, style, flavour line each; naming + palette tests) in src/shared/Data/Auras.luau, `main` 7a86b74, ./check.sh --mutate ALL GREEN 5:27 PM local (77 unit, 25 scenarios, 39/39 mutants), [[Roblox/Aura RNG/Core Server - Roblox Dev]]; NOT Studio-playtested |
| Core server: weighted roll table, real odds, rate limit | Roblox Dev | built locally, awaiting Studio playtest | `main` 7a86b74, ./check.sh --mutate ALL GREEN 5:27 PM local (77 unit, 25 scenarios, 39/39 mutants), [[Roblox/Aura RNG/Core Server - Roblox Dev]]; NOT Studio-playtested; API [[Roblox/Aura RNG/Core Server API]] |
| DataStore save (UpdateAsync, retry, save on leave) | Roblox Dev | built locally, flag ON (Owner's yes 5:05 PM), awaiting Studio playtest | SaveCore session lock + BindToClose deadline + _studio store; ON-path + 32-combo flag sweep scenarios, `main` 7a86b74, ./check.sh --mutate ALL GREEN 5:27 PM local (77 unit, 25 scenarios, 39/39 mutants), [[Roblox/Aura RNG/Core Server - Roblox Dev]]; NOT Studio-playtested |
| HUD: Roll button, Lock-on, Skip, Auto, settings | Codex Roblox Developer | code done, awaiting Studio playtest | `codex/gui-sound` 5eda542, build /workspace/builds/aura-rng-gui-v0.1-5eda542.rbxlx (sha256 ecff38f8…cecc9b), check-gui.sh ALL GREEN 17:02 MST, docs/GUI.md; NOT Studio-playtested |
| Tier-scaled reveal ladder + black reveal screen | Codex Roblox Developer | code done, awaiting Studio playtest | `codex/gui-sound` 5eda542, build /workspace/builds/aura-rng-gui-v0.1-5eda542.rbxlx (sha256 ecff38f8…cecc9b), check-gui.sh ALL GREEN 17:02 MST, docs/GUI.md; NOT Studio-playtested; cutscene hook RevealPlayer.setCutsceneHook |
| Aura equip effects (follow character, cleanup) | Claude / Roblox Dev | not started | |
| Sound manager + original SFX per tier (license note) | Codex Roblox Developer | code done, ids placeholder (not uploaded) | `codex/gui-sound` 5eda542, build /workspace/builds/aura-rng-gui-v0.1-5eda542.rbxlx (sha256 ecff38f8…cecc9b), check-gui.sh ALL GREEN 17:02 MST, docs/GUI.md; NOT Studio-playtested; assets/audio/*.ogg CC0 original, LICENSE.md |
| Mobile check (small phone viewport), 60 fps | any dev | not started | |
| Studio playtest of v0.1 | CRD | not started | |

## After v0.1
Index book, leaderboard, luck potions (earnable), global announcements, rebirth/level, daily reward, settings (reduce flashing/motion), disabled Robux products.
- 2026-10-25 5:05 PM local · Roblox Dev · server side built locally (not Studio-playtested): Index data + GetOdds, rarest leaderboard (flag OFF), earnable luck/swift potions, in-server announcements (cross-server flag OFF), XP/level, reduce flashing/motion saved, LuckPass/QuickRollPass Enabled=false id 0. Rebirth and daily reward not built. Receipt: `main` b113185.
- 2026-10-25 5:27 PM local · Roblox Dev · Owner's yes (5:05 PM): leaderboard + cross-server announce ON, LuckPass removed for good (never ships), QuickRollPass off id 0; daily reward built (ClaimDaily, UTC day, gentle streak, saved); 171 original auras. Not Studio-playtested. Receipt: `main` 7a86b74.

## Needs a yes (Owner or Lead Dev)
Uploading any audio or asset, publishing, spending Robux, turning Robux products on. QuickRollPass (built, Enabled=false, id 0) needs its own separate yes. LuckPass is cancelled for good (Owner, 5:05 PM).

## Blocked on a human
(none yet)

## Report to Owner
Send when a playable v0.1 exists. Not sent yet.
