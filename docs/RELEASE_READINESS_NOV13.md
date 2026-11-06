# Release readiness: Nov 13, 2026 (SOP Test)

Written Nov 6, 2026 (overnight push). Latest SOP Test build at writing time: **v733** (private).

## What changed tonight

| Version | What |
|---|---|
| v732 | New lobby decor around the glass platform. The glass platform itself was not changed (size, position and material were checked identical before and after each publish). |
| v733 | Lobby polish, plus two item fixes: **Hookshot** misses no longer use a charge, and **Swap Blaster** now does a full-body clearance check. |

### Lobby (v732 / v733)
All lobby decor lives in `Workspace.LobbyHub.LobbyDecor`, about 360 anchored parts. It uses only Roblox parts, built-in materials, built-in particles, 3 point lights and SurfaceGui text in FredokaOne. Nothing was uploaded: no images, decals, audio or meshes.
- Neon edge glow around the glass platform. It sits on top of the glass; the glass itself is untouched.
- Glowing ring pad around the spawn, and gold ring pads in front of each leaderboard. Rings do not collide, so spawning is never blocked.
- Dashed neon guide strips that run from the spawn to each zone, with a slow chase animation.
- North **Hall of Fame**: a dark slab with a neon outline under the 3 leaderboards, plus two #1 plinths (MOST WINS on the left, MOST ROLLS on the right). Each plinth has a floating orb with an orbiting halo, and a name sign that reads the #1 name off the matching leaderboard every 5 s.
- Big floating title "SURVIVE ON PILLARS", with "LAST ONE STANDING WINS" underneath, above the leaderboards (SurfaceGui text).
- East and west **pillar gardens**: white marble columns with glowing caps and floating, slowly spinning pillar pieces. Each garden has benches (plain parts, not Seats) and two small reflecting pools.
- South **Pillar Falls**: a fountain, then a channel to the edge, then a waterfall that pours off the island edge. The falls are outside the invisible wall, so players can't reach them. They have mist and splash particles.
- Four tall corner pillars with neon bands and floating caps.
- Client animation script `StarterPlayerScripts.SOPLobbyDecorFX` runs at about 12 Hz, and only while the player is up in the lobby (Y > 430). It does nothing during rounds.
- No Lighting changes, so the arena, avatars and cutscenes look the same as before.
- No portal arch was added, because the lobby has no physical round teleport (the round system teleports by script).

### Item fixes (v733, `ServerScriptService.ItemHandler`)
- **Hookshot:** a shot that misses no longer uses a charge, and the player sees "Missed - shot saved!". This covers three cases: the shot runs out of range, it falls into the water, or the projectile errors. Refused anchors already gave the charge back (v723).
- **Swap Blaster:** a swap is only allowed when both landing spots pass every check:
  - There is room for the whole body. The check box is 4.2 x 5.35 x 2.2 studs, turned to face the way the arriving player faces. The old box was 2.2 wide, which is narrower than the body with the arms.
  - The spot is above the **live** water line, which comes from the arena's rising water. The old check only used the starting sea level.
  - There is ground under the spot within 60 studs. This prevents swapping someone into open air over the water.
  - If any check fails, the swap is cancelled and the charge is kept.

## Sweep and lag pass (static reading)
- Leak scans: I looked for per-frame connections that are made repeatedly and never disconnected, and for server tables keyed by player with no cleanup on leave. Nothing new turned up.
- Stuck-state scan: I looked for roots that get anchored or PlatformStand that gets switched on without ever being undone. Nothing new turned up. The Sloth sleep pin is released on wake, on death, and when the round ends.
- Lag: the server item loop's 25 per-frame handlers already skip their work when idle, or run at a reduced rate. Client loops are either visual animations or already run at a reduced rate (0.08 to 0.2 s). I found no throttle that would cause zero visual change, so no lag changes were made tonight.
- The compile check still shows the same 51 pre-existing errors, all in the Flight package (newer Luau syntax the offline checker can't read). No new errors.

## Still risky / not verified
- **No real-client playtest** of any of tonight's changes. The test client is blocked until it gets an update.
- The lobby preview pictures were made with an offline renderer, not in Roblox. Roblox lighting, bloom and particles will look different, and better.
- Swap Blaster's new checks are stricter. A swap that used to go through in a tight spot may now be cancelled with "No room there - shot saved!".
- The Hookshot refund on a miss means misses are free. That's intended, but watch for spam.
- The lobby slabs cover the outer edge of the see-through glass, so the arena below is still visible through the middle of the floor but not under the zones.

## 10-minute test checklist for the owner
1. (1 min) Join SOP Test. You should spawn in the centre ring. Look around: title, Hall of Fame, gardens, falls and corner pillars. Check the glass platform looks the same as before (see-through, same size).
2. (1 min) Walk to each zone. Slabs are a small step up. Check nothing blocks walking, and that benches and plinths are solid.
3. (1 min) On mobile, check the frame rate in the lobby and that the HUD buttons don't overlap anything new. The decor is all 3D, with no new screen UI.
4. (1 min) Wait for a round. The teleport to the arena must still work, and the lobby animation should stop.
5. (2 min) Hookshot: fire at the sky (miss). The charge should stay, with a "Missed - shot saved!" message. Fire at a pillar: you get reeled in and the charge is used.
6. (2 min) Swap Blaster: swap with someone standing in the open (works). Then try someone standing tight against a wall or under a ledge, and someone falling over the water. Both should be cancelled with the charge kept.
7. (1 min) Fall in the water and reset. You come back to the lobby spawn, and the #1 plinth names fill in after a few seconds.
8. (1 min) Spot-check one blessing cutscene and the Chronos freeze. They should look the same as before.

Rollback targets: v731 (before the lobby), v732 (lobby only).
