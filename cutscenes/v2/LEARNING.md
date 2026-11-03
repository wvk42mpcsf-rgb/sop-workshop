# LEARNING.md — cutscenes v2 (worker e8ab9e10). Lessons carry forward. Newest at the bottom.

## L0 Step A: what makes the Sol's RNG late cutscenes good (from w/ref/closeups.jpg + watch-notes.md, 4 fps frames 9:14-20:25)
COLOUR
- ONE hue per cutscene (red, violet, green, gold, cyan). A second hue only as a deliberate PHASE FLIP (blue->sea-green, cyan->magenta, green->red OVERDRIVE).
- Background is near-black tinted with the hue (deep red-black, purple-black), never grey, never beige. Fog/smoke is the hue at 5-15%.
GLOW
- Every bright line has a WHITE-HOT CORE and a coloured halo (bloom). The colour is in the falloff, not in the line. Centre glints are pure white with a coloured flare.
- Bloom is wide and soft (radius ~2-4x line width) and stacks where lines cross -> hot spots.
SIMPLICITY
- Emblems are THIN LINE ART or flat filled silhouettes: magic circles (concentric rings, inscribed polygons, rune text ring), wire cube, crown, 4-blade star, eye. No shading, no texture, no engraving, no 3D render look.
- One big emblem centred at ~60-90% of screen height + small motif copies (diamonds, hearts, cubes, blobs) scattered/drifting, with depth (some big+blurry flying past).
TIMING
- Open: tiny glint or BLACK beat (1-2.5 s). Build: 5-9 s of slow breathing/rotating with micro-motion, 1-frame flare pulses every ~2 s.
- Anticipation: the emblem STROBES in (1-2 frames on, off, on bigger) before it lands (Apostolos Veil 14:57).
- Silence: 0.5-3 s of black before the hit or before the title.
- HIT: 1-2 frame white (or inverted) frame, zoom punch toward camera, shockwave ring, glitch slices, then white wash or cut.
- Length grows with rarity: 8-10 s for the 'normal' late ones, 20-30 s for the 1B+ ones with several phases.
LAYOUT
- Strictly centred, symmetric (eyes left/right mirrored, chains from corners). Rotating rings counter-rotate. Letterbox/side panels on the biggest ones.
TEXT
- Short words, CAPS, wide-spaced serif ("W I N T E R", "THE ABSOLUTE RADIANCE", "PEACE"/"ORDER", "KING"), centred over the emblem, thin, glowing in the hue, fade or type in letter by letter; or small typed lines under the emblem ("After all of that happened, There was nothing left."). Each word ~0.7-1.5 s.
- Horror/glitch ones use typewriter font in boxes ("Wake Up.") at several sizes and positions.
WHAT THIS MEANS FOR OURS
- Emblem PNG = white core lines + palette halo baked in (ImageColor3 stays white so the core stays white). Generic sprites (rings, rays, glints) can be tinted.
- Our emblem = the blessing's own object drawn as a bold, simple neon sign (no star). Motif swarm = small copies of the same objects.
- Every cutscene: black/glint open -> emblem build with rings + swarm + typed text -> signature event -> silence -> HIT -> white -> reveal screen.

## L1 Emblems v2 (04:30-04:35Z) — side-by-side: files/send_emblems_v2.jpg (ours left, Sol's crop right)
Pass 1 -> what was off vs ref: (a) glow too tight; Sol's bloom is wide + hazy with a hot white core. FIX: added a 4th very wide halo layer (r=70px@1024).
(b) Judas: the dagger covered the "30" on the coin. FIX: coin up-left, dagger crossing its lower-right rim only.
(c) Necro: crossed staffs under the skull read as a bow-tie. FIX: long staffs crossed fully behind the skull (skull-and-crossbones read).
(d) Infinity had a thin inner line that looked noisy/dotted. FIX: one clean thick lemniscate, visor as a separate motif.
(e) Magic circle had two crossed squares = 8-pt star. FIX: rings + octagon + small circles only (NO star shapes anywhere).
Pass 2 -> reads as the same family as the ref crops (flat neon line, one hue, white core). Still different: Sol's emblems never sit alone,
they live inside rings/rune circles/haze/rays. => In every cutscene the emblem gets: magic ring (counter-rotating) + god rays + hue haze + motif swarm.

## L2 engine (04:40Z): pulse() could return -1e-16 at its end, and pulse^1.6 = NaN -> camera NaN (would blank the whole screen in Roblox). Clamped. Every pow on a computed value must be on a clamped >=0 base.

## L3 cutscenes, offline pass (04:37-04:48Z) — each preview contact sheet (w/prev/*_v*.jpg) checked against w/ref/closeups.jpg
- KW v1->v2: terminal text too small and hugging the left (Sol's text is big + centred) -> bigger mono, block nearer centre. ENTER key sat on top
  of the keyboard after the slam (two emblems = clutter; Sol's has ONE subject per beat) -> ENTER fades by +0.75 s, keyboard blasts up behind.
  The "silence" still had keys raining -> everything but the strobing ENTER is gone 0.5 s before the hit (Sol's: near-black before the hit).
- Phoenix v1->v3: "burns to ash" only read as a colour fade -> added a visible burn FRONT (hot orange line sweeping up, charred dark behind it).
  Title sat on the bird's feet -> title lower, bird higher. Opening 1 s was empty for a 7 s Legendary -> embers start at 0.1 s.
- Judas: works as built (coin flip open -> cascade -> freeze -> red split -> slash -> red emblem).
- Berserker v1->v2: everything was red from frame 1, so "turns red" had no contrast -> start charcoal/grey-steel, red rises with the meter.
  Meter too thin to read -> bigger bar + RAGE label + live %.
- Infinity v1->v2: tunnel layers + haze blew the frame out to flat purple (Sol's keeps black between lines) -> layer alpha 0.6, haze down,
  near layers fade earlier. The visor under the infinity read as a mouth/face -> visor only as small orbiting motifs.
- Necromancer: reads (fog -> staff orbs -> circle -> cracks -> hands -> wave -> eyes in the dark -> burst).
- Seraph v1->v2: feathers were phoenix-orange and clouds murky beige (the owner/root: nothing beige or grey) -> own white-gold feather,
  clouds brighter gold at lower alpha, darker sky. The eyes-open beat was too small for a Celestial climax -> the big eye opens at full
  screen width then shrinks into the emblem.
RULE carried forward: one subject per beat; contrast BEFORE the colour flip; silence = near-black; the hit is 1-3 frames.

## L4 real client pass 1 (v640, 05:09-05:14Z)
- v639 played NOTHING: the shell only takes the 2D path when the module has play2D, otherwise it runs its 3D player, which reads scene.T
  as a timing table ("pairs got number"). Lesson: read the host's dispatch before shipping a module into it; the offline harness cannot catch it.
- Black lead-in: images preloaded AFTER the screen went black. The shell preloads scene.IMG before it blacks out: use it.
- Reveal vs refs (w/rc/reveal_vs_ref_1.jpg): AA keeps the character ~45% of the bubble, the bubble is a tinted, filled sphere, the name is
  smaller and overlaps the bubble's lower edge. Ours: rig filled the bubble, white ring only, name too big -> fixed in v641.
- Hard cuts read cheap: carry the white-out into the next screen.
- Test driving: a fresh server puts the alt into a round within ~30 s and a cutscene will not start in a round; trigger early and retry,
  detect "playing" by the screen going dark (wait up to 7 s: the shell preloads first), walk off the pillar between tries.

## L5 real client pass 2 (v641, 05:18-05:23Z)
- Preloading through the shell (scene.IMG) cut the black lead-in from ~2.5 s to ~1 s. The white flash removes the hard cut into the reveal.
- Reveal now matches the refs' proportions. A rig that loads in the reveal's first frame can show half-posed for 1 frame: the flash hides most of it.
- Text in the bottom third fights big full-screen shapes (Seraph's wings over BEHOLD): keep text above or below the subject, never under it.
- Sound: x11grab has no audio, so the review clips carry the game's own track muxed at the measured start (black frame + 0.2 s).

## L6 pass 3 (v642/v643)
- Never trust a model's pivot for 'front': Phoenix's pivot is turned 180 deg, so the reveal showed its back. Use the root part's LookVector.
- Rings: Sol's emblems always sit in 2-3 counter-rotating rings; a single ring looked bare. A thin outer rune ring at 0.75x alpha fixes it.
- Hit = white 1-2 frames, THEN a hue frame, a second faster shockwave, and a camera kick. One flash alone read soft in the real client.
- Test driver: a cutscene start is "dark within 7 s" (threshold 45, not 30). A reveal left open blocks the next trigger: always click it closed before retrying.
