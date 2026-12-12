# Video-bug fixes (staged Dec 12, 2026)

From Nguyen's iPhone playtest video (2:41, 68 distinct moments). Nothing here is deployed:
the Open Cloud key still lacks the Luau-execution scope, so these are patched copies to apply
on import. Full report: https://wajo.ai/d/2a9580cb-504c-4d9a-8778-01d6e27a8f3b

## Fixed in this folder (apply on import)

1. `SpectateController.patched.lua` (from pack 32) - spectate counter read "SPECTATING (7/5)"
   (video 2:27-2:28). The target list shrinks while the watched fighter stays alive and the
   index was shown unclamped. Fix: clamp `spectatingIndex` to the list before the label builds.
2. `BackpackUI.patched.lua` (from pack 33) - NEXT ITEM pill counted backwards, 2s -> 4s
   (video 0:32-0:33). Root cause: `SOPNextItemAt` has two live writers, RoundSystem (10 s give)
   and ItemPace5s (the 5 s extra giver takes the attribute over, then hands it back); a later
   deadline landing mid-count reads as the timer running backwards. ClosingPillars' third copy
   is confirmed off (CONFIG.EXTRA_ITEMS = false, pack 9). Fix: display-side guard - a small
   step later (under 3 s) while the countdown is live shows as jitter and is suppressed; a real
   reschedule (3 s+) still shows.
3. `LobbyArenaScreenClient.patched.lua` (from pack 44) - "Noah was eliminated!" fired twice,
   one second apart (video 0:48-0:49). Fix: `pushFeed` drops an identical line repeated within
   2 s, whichever writer caused the double event.

## Needs the live place (not in the script sources)

- Typos: "Infinty" blessing card (1:17), "Celestidd Potion" (2:01), the garbled Settings tab
  label (1:53/2:14). Not in any snapshot script: they live in GUI instance text (and the
  BlessingCatalog pack has redacted blocks). Fix in-place once the key can run code.
- Truncated texts: "CLOS...", "ELIMIN...", "Round starting in" cut to "S" (0:22, 0:40, 0:54,
  1:03). Text sizing on GUI instances.
- Decimal item counters ("0.3 x0", "0.5 x2", 0:48-1:02): the slot counter code was not
  located this pass; needs a live look at the item slot builder.
- Overhead stacked "%/%" labels (0:36-0:54): the billboard that renders them was not located
  this pass among the 587 scripts; needs a live look at the character adornees.

## Needs Nguyen's call

- Sideways rendering on portrait phones (0:15 to end): looks like the landscape hack. Keep or
  switch to a real landscape orientation? GUI layout is his call.
- Drowning death takes ~20 s of blue screen with no feedback (0:43-1:03): pacing change.
- FPS/ping pills visible to players: keep, hide, or settings toggle?
- 18 FPS crater at 0:54 and 121-193 ms ping: needs live profiling once deploys work.
4. `QuestsView.patched.lua` (from pack 30) - the quests drawer opened with a wide dead strip
   of game world on its right (~110 px at 960 wide, video 2:09-2:10; Nguyen called it in Dec 12).
   The drawer is meant to sit 8 px from the screen edge (v1076). Two things pulled it left: the
   sideways-rotation state makes iOS report the portrait safe insets in landscape space
   (Safe.Right inflated), and the GuiRedesignNov15 jump-button clearance fired on every touch
   screen even when the jump button sits below the centred drawer and overlaps nothing. Fix:
   cap Safe.Right at 60, and apply the jump-button pull only when the button actually overlaps
   the drawer's vertical range. With the rotation fix in, the drawer sits flush in portrait.
