# Survive On Pillars — Modernization Blueprint

Status: read-only audit and design plan. Live game remains private v1413. No gameplay or economy changes were published from this blueprint.
Inspiration correction: the primary genre reference is Fortnite Hive Pillars and Minecraft Pillars of Fortune-style maps. See `PILLAR-INSPIRATION-RESEARCH-2026-11-30.md`.

## The real problem

Survive On Pillars needs more than a prettier card. The current client has several overlapping presentation owners:

- `RoundUI` owns the main banner, timer/alive cards, center popup, kill feed, water UI, and legacy winner modal.
- `CenterPopupV2` creates a second popup ScreenGui and mirrors countdown, sudden-death, water, elimination, and final-state messages.
- `WinScreenV2` creates a separate result ScreenGui while suppressing the legacy RoundUI winner modal.
- `RoundPodium`, `SOPRoundStartV2GUI` in the live export, water flashes, action controls, kit UI, backpack UI, and other effects also compete for screen attention.

This explains why the game can feel visually busy, inconsistent, and buggy even when individual panels look polished. The client is not using one visual system or one ownership model.

Static audit also found likely lifecycle bugs: lobby HUD restoration during a character/root race, result screens flashing or becoming stale across respawns, fixed mobile layouts that do not refit on viewport/device changes, dynamically added HUD children missing the hide snapshot, destructive RoundUI rebuilds that invalidate observers, asynchronous popup mirror hooks, and duplicate RoundUI event connections.

These findings are from source inspection. They must be verified in a real Roblox client before being described as confirmed runtime bugs.

## Target experience

The intended direction is a polished, modern tropical-ruins survival game:

- Bright stylized sky, turquoise water, saturated smooth pillars, simple readable ruins, palms, coral, and clean silhouettes.
- Strong top-face/side-face value separation so landing surfaces and gaps read instantly.
- Shop-family visual language across every GUI: thick dark outline, rounded silhouette, glossy saturated cards, large icon art, short labels, and minimal copy.
- Gameplay should feel like a fast Roblox party-survival loop rather than a menu-heavy simulator.

The realistic concept image is useful as a mood target for lighting, beauty, water, and spatial composition. It should not be copied literally into the current game because the art guide rejects AI-generated meshes and requires smooth flat-color pillars. The safe translation is a stylized tropical-ruins world built from simple controlled parts and approved palette values.

## Core loop proposal

Keep the existing authoritative round rules and outcome resolution initially. Improve the presentation around them in this order:

1. **Read the arena immediately.** At spawn, the player sees a bright, separated tropical arena with unmistakable pillar tops, darker sides, gaps, water, and a calm horizon. The pillar is the player's home, risk boundary, and reference point.
2. **Anticipate the next item.** The existing authoritative 10-second item rhythm is the heartbeat of the round. A compact countdown and one consistent arrival cue make the next delivery feel like the next beat.
3. **Choose how to use the item.** The player recognizes the item by icon, color, and short name, then decides whether to use it now, save it, reposition, defend, or pressure another pillar. This is the core decision loop; players do not choose a starting position as the central mechanic.
4. **React to the visible hazard.** A single universal cue treatment announces the existing client-visible state. Use color, icon, motion, and a two-word label at most. Do not add hidden warning timing.
5. **Survive the rising pressure.** Existing water and round pacing remain authoritative. Improve only presentation: water readability, danger edge treatment, avatar/pillar separation, and reduced HUD competition.
6. **Reach the final moment.** The final players get a stronger but compact showdown treatment. No new reward or advantage system.
7. **Understand the outcome.** One result owner shows winner/draw/elimination clearly, then returns cleanly to the lobby.
8. **Rematch quickly.** The player sees the next round state without stale panels, duplicate popups, or menu leftovers.

This creates a better pillar-game feel without changing the server-owned item interval, weighted odds, held-item cap, damage, movement, collision, respawn, hazard pacing, rewards, or purchases.

## Release order

### Phase 0 — Stabilize presentation ownership

Fix the client lifecycle problems before adding visual features.

- Add a build-generation token to RoundUI and require observers to bind to the current generation.
- Make `LobbyHUDVisibility` default to hidden while `InRound == true` during the HumanoidRootPart wait; restore only after positively confirming lobby state.
- Maintain HUD child visibility snapshots through `ChildAdded` and `ChildRemoved`.
- Consolidate the two RoundUI event connections into one state mutation/render dispatcher where the exact live source permits.
- Refactor result ownership so one coordinator owns winner/draw/elimination result presentation; preserve the current result behavior while removing reactive hide races.
- Make mobile/device layout recompute from `DeviceProfile.Changed` and `ViewportSize` while result panels are visible.

Do not begin by deleting `CenterPopupV2`. Its direct Countdown listener may be compensating for missed RoundUI rebuild events. First instrument or reproduce the handoff in a real client, then A/B test the documented rollback path.

### Phase 1 — One coherent round HUD and item heartbeat

Create one canonical in-round visual hierarchy:

- One compact top status cluster for time and alive count.
- One compact next-item countdown that is visible during the active round and disappears when no next delivery is scheduled.
- One icon-first item arrival treatment that identifies the new item without a large text popup.
- One hazard cue location with a large icon, color state, and short label.
- One small action/control region that appears only when actionable.
- A clearer hotbar/action affordance for mouse, keyboard, and touch, without changing item mechanics or server ownership.
- No duplicate center popup and no extra recap card layered on top.
- No lobby shop, inventory, quests, battle pass, or daily-reward surfaces during active play.

Use the Shop language, but keep the round HUD lighter so the arena remains dominant.

### Phase 2 — World readability pass

This is more important than adding GUI.

- Use a deliberate 12-color pillar palette so all 12 pillars are individually trackable. The palette should anchor itself in the approved Shop-family colors, then add carefully separated lighter, darker, and complementary variants without making the arena neon or reducing top/side readability.
- Brighten and saturate pillar tops within the approved palette.
- Make pillar sides clearly darker than tops.
- Separate sky, water, and pillars by value.
- Keep water bright turquoise rather than dark or neon.
- Add only simple smooth-geometry scenery: ruins, palms, coral, and calm backdrop accents.
- Preserve the art rule against textures, studs, blocky/pixel treatment, and AI-generated meshes.

Acceptance requires three real in-game views: close pillar, wide arena, and hazard/horizon view, including a phone-size capture.

### Phase 3 — Visual hazard language

Use the existing client-visible events to drive a single presentation system:

- Water rise: turquoise wave icon, upward motion, blue-to-amber-to-red state color.
- Sudden death: coral/red burst with a lightning or danger symbol.
- Safe/active state: mint or gold accent only when it represents an already-visible state.
- Elimination: one short visual beat; no persistent wall of text.
- Winner/draw: one stronger composition owned by the result coordinator.

The supplied generated assets can be treated as mood references, but Roblox import and runtime use should wait until the visual language is approved against an actual in-game screenshot.

### Phase 4 — Replayability without feature bloat

After stability and visual clarity are proven, add only one small teachable-failure treatment. Prefer an icon-led, short-lived recap such as survival time plus the last cue already observed. It must clearly say that the round ended rather than implying the player won. It must not create checkpoints, rewards, saves, telemetry, hidden information, or respawn changes.

### Phase 5 — Monetization safety review

Keep core hazard readability universal. Never sell better warnings, paid survival information, paid revives, or a visual advantage during a competitive round. Cosmetic identity can be improved in the Shop, but the arena cues must remain identical for every player.

## Scope authorization

The user explicitly authorized improvement of the previously locked UI and action systems for this modernization. `CenterPopupV2`, `WinScreenV2`, `RoundPodium`, `SOPActionHUD`, `KitAbilityUI`, `BackpackUI`, and related client presentation scripts may be edited when the change is scoped, reversible, and validated. Economy, purchases, saves, rewards, odds, item caps, server outcomes, damage, movement, collision, respawns, and authoritative round pacing remain protected unless separately justified and guarded.

## First implementation candidate

The safest first code pass is not a new card. It is a client-only **HUD lifecycle/stability pass** centered on `LobbyHUDVisibility` and RoundUI generation/observer binding. It addresses likely visible bugs while reducing clutter risk. It should be one exact-scope publish with:

- no new remotes;
- no server scripts;
- no economy, purchases, saves, rewards, or server gameplay-rule changes;
- UI/action scripts may be included when necessary for the item heartbeat, lifecycle stability, or input affordances;
- no movement, collision, damage, round pacing, or respawn behavior changes;
- an exact changed-script allowlist;
- private visibility and byte-identity verification;
- real-client validation before claiming success.

Only after this pass is visually verified should the project move to a world-readability pass or a unified hazard cue pass.

## Existing visual references

- [Code-informed Shop concept](../assets/ui-mockups/sop-shop-style-concept.png)
- [Code-informed round HUD concept](../assets/ui-mockups/sop-round-hud-style-concept.png)
- [Code-informed inventory concept](../assets/ui-mockups/sop-inventory-style-concept.png)
- [In-round HUD cleanup plan](IN-ROUND-HUD-CLEANUP-PLAN.md)
- [Roblox game design research](roblox-game-design-research-2026-11-30.md)
- [SOP art style rules](SOP-ART-STYLE.md)
- [Locked scripts](LOCKED-SCRIPTS.md)
