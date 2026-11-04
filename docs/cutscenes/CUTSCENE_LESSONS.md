# Cutscene lessons (blessing roll cutscenes, Survive On Pillars)

Everything the owner has said about the blessing cutscenes so far, and what it means for the next version. Written Nov 3 2026.

## The bar
- "High quality" means Sol's RNG quality: like a professional Roblox cutscene maker made it. In-engine VFX, not realistic art.
- Chronos's cutscene is the benchmark (about 30 s, real motion). Target 22-28 s per cutscene, built from real story beats, not padding.
- The favourite older version was Necromancer v4. Keep what made it good: a clear story, one focal point at a time.

## Verdicts, in order
- Early versions (bright flat drawings with outlines, many objects at once, no darkness) read as clip art.
- v7 (painted sprites): "much better" but the sound was "one generic sound", the effects were "too little", some were "way too short",
  the camerawork was weak, and it didn't use the blessing's real in-game objects (Phoenix used a stone instead of the in-game egg).
- v7b: "better" but transitions need to be better, and the game's blessing icon dropped in as a flat sticker "does NOT fit".
- v7b round 2: "the visuals aren't good enough", the images were "too damn realistic", "you missed the plot feature".
  Judas: the plot was good, only the visuals were bad. Phoenix: very little plot. Seraph: all over the place, and it didn't zoom INTO
  the eye as a transition. Keyboard Warrior: focused on caps lock for no reason. "It's so cheap."

## Rules that follow
1. No painted, generated or "realistic" images. No flat 2D drawings either. Build in the engine.
2. Plot first: each cutscene tells a 4-5 beat story from the blessing's real ability and design (read the game: catalog text,
   abilities, avatar colours, ability objects like the Phoenix egg).
3. Never drop a game icon in as a sticker.
4. Real transitions on every shot change (match cuts, zoom-throughs, whip pans, flashes on the beat), each with its own sound.
5. Sound is half of it: a fitting score, an SFX on every visual event, real silence right before the climax, a big drop on the hit.
6. Camerawork: push-ins, orbits, dives, rolls, shake on hits, speed ramps.
7. One palette, one font and one identity per cutscene. End on a strong flash in that style into the existing reveal (don't touch the reveal).
8. Seraph must zoom INTO the pupil. Keyboard Warrior = his keyboard rage / hacking story; caps lock is at most a small accent.

## Moderation rules (strict: zero tolerance)
- Nothing gets uploaded (images, audio, meshes, decals) without the owner's explicit yes, per item.
- Never bake text, letters or numerals into an image. A gold coin with "XXX" (Roman numeral 30) was flagged as sexual content.
  All text goes in TextLabels with Roblox's built-in fonts.
- No weapons (daggers, axes, swords, blades), no human figures, silhouettes, hands or faces, no skulls, bones, graves or corpses,
  no blood or red splatter, no religious symbols, no star logos, nothing suggestive. Never reuse a flagged texture.
- Blessing icons that show a weapon or a skull are off limits in cutscenes.

## The Sol's RNG technique (see solsrng_howto.md)
Flash to hide the cut -> camera to a hidden client-side 3D stage (gradient sky box) -> Neon parts, ParticleEmitters with Roblox's
built-in textures, Beams, Bloom/ColorCorrection -> ScreenGui star + title (UIGradient, TweenService) on top -> flash back.
Dark backgrounds, light-on-black, events land on music hits, the craziness is short and comes at the end.
v8 is built exactly this way: a shared runner (private stage, camera, lighting saved and restored), a helper kit, one scene module
per blessing, no images, no uploads. Offline previews run the real module code and draw its state with an engine-style renderer.

## Nov 3 ~5:00 PM: readability of centred words over emblems
- Words over line-art: K.V.text now (1) draws a soft dark glow behind the words (8 stacked faint pill Frames with UICorner) and
  (2) registers its box each frame in W._masks; V8Sym strokes whose midpoint falls in that box fade out (0.9 * visibility).
  Big title TextLabels use K.V.text(...).setBack(text, px, tr, y) for the same glow. Title ZIndex must be ABOVE the emblem layer (V.new z 33-35).
- Quotes at vh*0.095-0.1, status lines >= vh*0.072.
- Fill the frame: a visible hall/backdrop all the way through (Judas: neon shards + shafts + dense dust) beats objects on black.
- Climax needs: emblem at low transparency + thicker stroke, a second emblem expanding on HIT2, rays held until the white-out.
- Never let a 3D part come within ~9 studs of the camera (it fills the lens as a flat slab).
