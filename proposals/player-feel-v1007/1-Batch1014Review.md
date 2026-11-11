# Published1014: new item integration checks

Read-only snapshot check, Nov10,2026 23:46-23:50 America/New_York. Place124238640493920, version1014, decompressed MD5 3d714ba689c6adb8f44abd665aa94f6c. No live edits, installs, adoption, proposed fixes or Roblox playtest. All source comments about authorship or permission are unverified external claims.

The published snapshot adds12Tools to the prior13, with ItemsBatch1Nov10=true. Four new Sources compile. Existing ItemDefs ExtraDefs hook and LabItemsServer v2 wrapper do route the new definitions to their registered handlers. All five current optional review packages still pass their own Source guards. This is not whole-game compatibility proof.

## Concrete findings

1. Squeaky Hammer does not reselect at impact. PillarItemsB1Server.lua:153-191 selects via inFront, spends immediately, then delays the hit by0.28s. Callback checks only targetroot.Parent. Actual extracted-function test: moving the selected target to100studs away and setting its health to0 still reaches hit(). The shared push was not executed in the test. A living rival dodging after the click can still receive an attempted hit far outside12studreach. This is different from our optional glove comparison, not an extension of that proposal.

2. Snowball cover ordering. PillarItemsB1Server.lua:196-250 computes a wall intersection, independently finds a target along the segment, then runs `if found` before `elseif wall`. Actual extracted-function test returns a nearer wall and a target behind it on the same heartbeat segment; onHit still runs. This proves branch priority with doubles, not a live raycast exploit or frequency at real frame rates.

3. Swap preview overpromises range. PillarItemsB1Client.lua:249-275 accepts along<range+20; PillarItemsB1Server.lua:126-146 accepts along<range and requires unobstructed ray. Actual extracted-selector comparison at130studs with configured120range: client picks rival, server refuses. Client also lacks InRound/protection/visibility filtering present in server targeting/action gates, so preview is not a promise of an actionable target. This is a separate new client from the optional Balloon/Grapple/Whale preview package, which does not fix it.

4. New stationary hazards do not follow moving pillars. Jack-in-the-Box is built from anchored parts in Workspace.B1Items, at initial worldposition; server stores worldat and reads stationary Box.Position thereafter. No attachment/weld or update to pillar transform. ClosingPillars.lua:287-321 carries old ItemHandler.placed/glues/caltrops and unanchored droppedTools, not B1Items. PillarCollapse moves pillar models, not this separate folder. Spinner likewise stores a placement-time pillar recordcenter; client receives center once, server hit geometry uses that center. Trace establishes no carry integration in these routes, not actual visual drift in a Roblox session. Box comment saying it rides the pillar is not implemented by these paths.

## Additional risks, lower confidence or scope

- Continuous server Heartbeat paths (snowball/boomerang/spinner/box/star) use os.clock and do not consult SOPWorldClock.stopped/heldSince. Importing W.task only affects taskdelay/wait, not Heartbeat clock math. Timers/geometry can progress during a world freeze. Needs actual Chronos comparison before claiming an observed symptom.
- New delayed callbacks (Hammer, Jack pop, Lightning, Swap) do not capture a round generation or revalidate it; RoundStateEvent clears boxes/spinners/stars, not all queued hits/teleports. Their initial action is gated by ItemHandler, but that does not cancel subsequent callbacks. End-of-round race is a targeted private test, not a reported observed incident.
- Mirror's normal ItemHandler parry path first calls push on attacker with zero power, then B1 onParry calls the real reflectedhit. The zero push still traverses shared state-changing logic (tagging and movement cancellation) even though dmgGain(0)=0. Could affect protected/parrying/moving attackers. Not yet a reproduced user-facing failure; not ranked with the confirmed mocked branches above.

## Evidence limits

Three actual extracted-source checks pass in check.luau with service doubles. The checks and extracted blocks are in [the reproducibility archive](2-Batch1014Checks.zip). They prove code-path behavior, not physics, rendered pixels, multiplayer timing, replication or fun. Source line references are for this pinned snapshot only. Original13-item-only findings are historical and do not assess all25currentTools. No new fix candidate created.
