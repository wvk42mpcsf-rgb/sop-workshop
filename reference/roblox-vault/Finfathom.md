---
tags: [roblox, finfathom, project-log]
---
# Finfathom

Repo: `/workspace/roblox/finfathom` (Rojo 7.7, Blink, ProfileStore, strict Luau; git). Place file: `/workspace/roblox/finfathom/build/finfathom.rbxlx`.
Agent: [[Agents/Codex Roblox Developer]]. Related: [[Roblox Toolkit]] · [[Game Quality Playbook]].

## Pitch
An original, kid-friendly ocean game inspired by the feel of "hungry shark" TikToks (reference: `/workspace/tiktok-ref2`) but with its own names and art. You're a young shark in a dark blue, foggy ocean. Hunt fish schools ("CHOMP!", "+ Sardine", "x9 COMBO!"), grow, go deeper, dodge jellies and grumpy predators, and unlock four more sharks with pearls you earn by playing. No Robux products.

## Design
- **Zones:** Sunlit Reef (spawn), Swaying Kelp Forest, Open Blue, Twilight Trench. Depth is shown in feet.
- **Sharks:** Reef Runner (free), Sandskipper (250 pearls), Driftjaw (600, Rare), Whiplash (1200, Epic), Lumenfin (4000, Mythical, glowing).
- **Prey:** 7 species, unlocked by size level. **Predators:** Rustfin Barracuda (Open Blue) and Lanternmaw (Trench). You can eat them once you're big enough.
- **Run loop:** hunger drains; eating refills it and gives growth, score and pearls; combos within 3 s multiply score; health 0 ends the run with a summary (GOBBLED UP! / ZAPPED! / TOO HUNGRY!) and a Swim Again button.
- **Name tags:** other players' sharks show their Roblox DisplayName and "Size N" (kid-safe: no custom text). Server sets `SizeLevel` on each shark; tags fade past ~110 studs and hide behind rocks.
- **HUD:** depth ft, speed m/s, stamina with "HOLD SHIFT TO SPRINT", size/growth/health/hunger, pearls (counting, popping) /score/best, top-centre goal bar, feed, combo banner, cinematic zone banner, spawn intro.
- **Goals:** a per-run chain (Eat 10 fish → Eat 25 Sardines → x8 combo → size 4 → … → x20 combo), 10-60 pearls each, advanced only by server-checked bites; repeats with bigger but reachable targets.
- **Controls:** WASD + Space/Ctrl + Shift; phone thumbstick + UP/DOWN/DASH; gamepad. All through ContextActionService.

## Architecture
- Custom shark character, no Humanoid. The client drives its own shark; the server checks speed and bounds and snaps it back on a violation.
- Fish and jellies move on paths from the shared server clock, so nothing fish-related replicates. The server only tracks eaten fish and validates every bite (alive, exists, level, distance with ping allowance, cooldown, rate limit).
- Saves: ProfileStore (session lock, UpdateAsync, retries, BindToClose; mock store in Studio without API access).
- Phone: pooled parts, chunked terrain, streaming on, limited kelp sway.
- Key paths: `net/game.blink`, `src/shared/Config.luau`, `src/shared/Data`, `src/shared/Logic`, `src/server/Services`, `src/client/Controllers`, `src/client/UI`, `docs/` (DESIGN, PLAYTEST, ROADMAP).

## Visual reference
Owner's TikTok `/workspace/tiktok-ref3/video.mp4` (24 s, @ecrobloxgroup, "Did Claude Cook?") is a Roblox **mining simulator**, not a shark game. We copied its quality bar and techniques, not its content: intense neon/emissive parts with strong Bloom on dark backgrounds, floating sparkles and auras, a cinematic travel banner ("VOID ABYSS / NOW ARRIVING"), very polished cartoony UI (heavy UIGradients, rounded corners, thick strokes, bright colours, bold font), a top quest bar ("Break 800 nodes"), currency counters, and a skin shop with a live animated 3D ViewportFrame preview.

Applied to Finfathom (2026-10-22, commits `4e18fe0`, `cc10179`, `7d6f132`, `2faf791`):
- **Bioluminescence:** each zone has its own fog, colour grade and bloom (`Logic/ZoneLook`), blended as you swim and dive. Reef is turquoise, Kelp green-gold, Open blue, Trench near-black indigo where neon pops. Neon coral tips (35% Reef up to 100% Trench), glowing kelp pods, pulsing jellies, brighter Trench fish, glowing plankton specks, auras on Whiplash and Lumenfin, more neon on Lumenfin.
- **Animation:** `Logic/SwimPose` gives a body wave through Core → TailStock → TailMid → TailFin that scales with speed, bends into turns, idles with a hover, and does a bite (jaw snap, lunge, nod). The camera adds look-ahead, a small shake on big bites (off with Reduced Motion), a sprint FOV kick and a spawn swoop. Fleeing fish dart, wiggle faster and bank.
- **UI:** Theme rebuilt (gradient panels, glossy gradient buttons with thick outlines that grow on hover and squash on press, tweened bars, chips, gold shine), a top goal bar, a counting/popping pearl counter, a "NOW ENTERING" zone banner, a "DIVE IN!" spawn intro, and shop previews that swim, bob and rotate (WorldModel in the ViewportFrame).
- **Phones:** `Logic/GraphicsTier` + `Controllers/Quality`. Roblox graphics 1-3 (or Automatic on a small phone) gives Low: 25% particles, softer bloom, no plankton or auras. 4-6 or Automatic on a phone gives Medium. 7+ or a PC gives High.
- Not copied: no mining, no pickaxes, no names, art or assets from the video. Built-in Roblox textures only.

## Build and test
- `./check.sh`: format, lint, strict typecheck, 55 Lune tests, build. ALL GREEN on 2026-10-22 (~1:26 AM local).
- `rojo build default.project.json -o build/finfathom.rbxlx`, then open in Roblox Studio on Owner's PC, or `rojo serve` with the Rojo 7.7 plugin.
- Screenshots need Studio on the PC. The Linux box can't run the Roblox renderer.

## Status
- 2026-10-21 ~11:10 PM local: v0.1 code complete, statically checked, not yet played in Studio. Nothing published or spent.
- 2026-10-21 ~11:28 PM local: Added name tags over other players' sharks and a "Best score" line on the run-over screen (commit `6c0aec1`). 32 tests, ALL GREEN, place file rebuilt. Still not played in Studio.
- 2026-10-22 ~12:25 AM local: Saved lifetime stats and a Profile screen (P / gamepad X / PROFILE button). Server-only stat updates; old saves migrate. Movement guard now measures time across grace windows (no rubber-band after level-up). Commit `1aad9d8`, 37 tests ALL GREEN, place file rebuilt.
- 2026-10-22 ~1:26 AM local: Visual and UI polish pass from the new TikTok reference (see Visual reference). Codex implemented it in 3 chunks, and I reviewed and corrected each one (repeat goals stay reachable, sizes are sensible, the jelly culling regression was reverted, the Low tier still shows some particles, the zone banner no longer repeats). Commits `4e18fe0` `cc10179` `7d6f132` `2faf791` `fc49fb6`, 55 tests ALL GREEN, place file rebuilt. Not yet seen in Studio.

## Next steps
1. First Studio playtest (`docs/PLAYTEST.md`, now including item 15 for the polish pass): world build time, camera feel, jaw/rig look, bloom strength per zone, HUD fit on 640x360, touch button layout, particles, sounds, and name tags on a 2-player local server.
2. Balance pass: hunger drain, pearl rates, predator aggression, prices.
3. Custom sounds (current ones are built-in placeholders), more deep-zone content.
4. Daily goals on top of the run goals (play only, no purchases); a boss-style trench creature; custom particle textures.
