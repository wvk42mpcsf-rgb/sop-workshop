# REVIEW KeyboardWarrior

## Pass 1 - real client, SOP Test v640 (recording w/rc/r5/keyboardwarrior.jpg, 4 fps)
1. 1.5-2.5 s of pure black before the first frame (the engine waited for its images after the screen went black). FIXED v641: the shell preloads the scene's images (S.IMG) while the game is still visible; the engine's own wait is 0.7 s max.
2. Hard cut from the white-out to the game world when the reveal opens. FIXED v641: the reveal starts on a white flash that fades over 0.45 s.
3. Reveal: the rig filled the whole bubble and its feet were cut by the viewport (the AA refs keep the character about 45% of the bubble). FIXED v641: smaller viewport, camera 22% further back, smaller name/rarity/hint.
4. Michroma title letters had uneven gaps ("WARR I OR": fixed advance per letter). FIXED v641: per-letter advance (narrow I, wide M/W).
5. Terminal text is thin at 800x600; readable but small. NOT changed.

## Pass 2 - real client, SOP Test v641 (recording w/rc/r6/keyboard.jpg; clip files/send_cut_*.mp4)
1. Lead-in is down to ~1 s of black, then ~0.8 s near-black before the glitch. Still a beat slow for a 7.6 s Legendary.
2. After the ENTER slam, the cracks and shards sit on top of the emblem for ~0.8 s and it gets busy.
3. The terminal text is thin at phone size.
4. Reveal now matches the refs (rig ~45% of the bubble, name across the bubble's lower edge, white flash into it).
Not fixed after pass 2: the publish budget (3) was used by v641; these are notes for the next round.

## Pass 3 - real client, SOP Test v642 (recording w/rc/r9/)
1. Hit is harder now (double shock + hue flash + kick) and reads as a real slam.
2. The opening is still ~1.5 s of near-black before the glitch.
3. Typed terminal lines are small at phone size.

## Pass 4 (v643): not re-recorded on v643. The 2 tries in r11 hit the join transition. The KW scene is byte-identical between v642 and v643; the clip is the v642 recording (r9). The opening is still ~1.5 s cursor-on-black by design; terminal text is small.
