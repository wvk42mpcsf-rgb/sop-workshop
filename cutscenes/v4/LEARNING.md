# LEARNING.md — cutscenes v4 (worker c09aa90c). Newest at the bottom.

## L1 Engine (v4 additions to Neo)
- New primitives cost nothing to upload: N.ring (Frame+UICorner+UIStroke circle, any size/thickness), N.dot (round Frame), rect `grad`
  (UIGradient transparency: "x"/"y" fade both ends, "x1"/"y1" fade one way) for streaks, rays, beams, scanline bands.
- Explicit w/h now scale with the camera (needed for camera dives); Chronos only uses Neo.reveal so it is unaffected.
- Audio cues: scene.cues = {{at, pos}} jumps the approved track's TimePosition at scene time `at` -> re-cut old tracks to new beats
  without uploading. The offline clip audio is built with the same cue list (recut_audio) so the clip matches the game.
- Reveal backdrop is now opaque (root + dim at 0 transparency, hue*0.10). A warm gold hue reads BROWN/khaki on an opaque dark backdrop;
  use a pale, cool or saturated hue for S.hue (Seraph -> ice blue-white).

## L2 Seraph pass 1 (real client, v644)
- Works in the real client at full density (~1230 elements). Window in the rig is 4:3 (800x600 at x240,y60) so |x|>0.67 is cropped there;
  phones/PC are wider, fine.
- Flaws: (1) reveal looked khaki-brown (gold hue on opaque) -> ice-blue hue. (2) god rays became grey slabs during the camera dive (long
  rects scaled x18) -> fade rays out over the first 0.5 s of the dive. (3) the opening text is small but readable; kept.
  (4) Per-dash clipping of the iris against the lid curve reads as the iris being revealed by the lids, as in the TikTok ref.
- Offline renderer (render4.py) matched the real client closely for layout; trust it for iteration, use the client for final checks.

## L3 Keyboard Warrior (v645 pass 1 -> v646 pass 2)
- Pass 1 flaws: (1) ACCESS DENIED illegible: red text on a red box under red glitch bars -> near-black box with red rules, pale-red core
  text, glitch bars dimmed over the text. (2) after the shatter the screen went dark navy before the white fade -> white fade starts at
  HIT+0.55. (3) terminal phase looked empty around the window -> code walls + HUD ring brighter. (4) storm motifs too small/faint ->
  46 motifs at 0.07-0.27 size + a hammered keyboard with key glints in the centre of the HUD.
- Unicode glyphs (▲) are a risk in Roblox fonts; use ASCII (">_") in TextLabels.

## L4 Phoenix / Judas (v646 pass 1)
- An option field named `k` overwrites the element kind (e.k) -> crashed the renderer. Never use k/img/x/y/s/w/h/a/z/col/rot/text as
  custom per-element fields.
- Phoenix flame tongues (equal gradient bars) read as a sun wheel -> 40 thinner tongues of random length, angle wobble, width flicker.
- Judas: two head dots + a light between them read as a FACE (eyes) -> heads touch and cover the window's centre, rim light dims in the
  freeze. Backlit silhouettes built from dots/ellipses read as people when they are big and overlap.
- Reveal backdrop changed from hue*0.10 (warm hues read brown) to a deep night-blue + 4% hue.

## L5 Berserker / Infinity / Necromancer (offline passes before v647)
- Necromancer: two overlapping triangles in a circle = a hexagram (a religious symbol) -> one triangle + spokes. Check every sigil
  for accidental religious symbols (hexagram, pentagram, cross).
- Necromancer HIT exploded skull sprites around the big skull = the "one big emblem + small copies" look the owner hates -> explosion
  uses hands/ribcages only, and the big sigil returns around the emblem.
- Berserker: first 3 s were black + text -> brush swipes, heartbeat ring pulses, halftone + speed lines from the first beat.
- Infinity: figure = dot + ellipse touching reads as a bowling pin -> head separated, narrower body; tunnel flows back out post-HIT.
