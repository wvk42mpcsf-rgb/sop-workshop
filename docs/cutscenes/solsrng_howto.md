# How Sol's RNG cutscenes are made (research for SOP v8, Nov 3 2026)

Sources: r/SolsRNG "My speculation on how some sols cutscenes are made", the Sol's RNG wiki
"Opening Cutscenes" page (read via the wiki API), the "How to make AURAS for SOL'S RNG" playlist (14 parts: Particles & Beams,
Titles, Motor6D, Animations, Finishing, Audio visualizers, Star rolling animation, Chromatic visualizer, Audio API; YouTube
rate-limited the transcripts, part 7's transcript read), the "Can I Script a Sol's RNG Aura Cutscene" video,
plus my earlier frame study (solsrng_study.md/.jpg).

## The pipeline
1. **Blind, then teleport.** A full-screen white (or black) flash hides the cut; behind it the client moves the camera to a
   hidden, purpose-built 3D stage far from the map (client-side parts, so nothing touches the server or other players).
2. **The stage = a fake world.** A gradient backdrop / fake skybox (big inward-facing walls or a sphere with a gradient), dark,
   one colour family. No real terrain or lighting realism: everything visible is emissive (Neon parts, LightEmission=1 particles,
   Beams) so it glows under Bloom.
3. **Parts + ParticleEmitters + Beams do the art.** The tutorial series is literally "Particles and Beams" first: emitters with
   LightEmission 1, Brightness >1, Size/Transparency NumberSequences (pop in, fade out), Squash for streaks, Orientation
   VelocityParallel for spark lines, ZOffset to layer, Rotation/RotSpeed, Drag + Acceleration; Beams between Attachments with
   CurveSize for arcs/swirls, Width0/1 tapering, Segments, TextureSpeed for flowing energy, FaceCamera. Neon/ForceField parts for
   rings, halos, orbs (the "Advanced aura" parts: orbs, floors = flat neon rings/discs under the player).
4. **ScreenGui on top.** The famous star is a 2D ImageLabel on a full-screen Frame (UIAspectRatioConstraint, AnchorPoint 0.5),
   coloured by a UIGradient that reuses the aura TITLE's gradient (wiki: the star colour follows the title gradient), spun and
   scaled with TweenService (rotation 360*n over seconds, size punch 0.5->1.5), pulses fired in task.spawn so they overlap the
   main tween. Titles = TextLabels with a UIGradient + UIStroke, spaced caps.
5. **Everything is tweened on a timeline** (TweenService on part CFrames / sizes / transparency, camera CFrame keyframes),
   synced to the music: quiet build, events on hits, silence, impact.
6. **Flash back.** White flash -> the player in the world with the aura + the title.

## What that means for us (applied in v8)
- No painted/generated images at all. Every visual = Neon/ForceField/Glass parts, ParticleEmitters with Roblox's BUILT-IN
  textures (rbxasset://textures/particles/sparkles_main, explosion01_implosion/shockwave/core, fire_main, smoke_main,
  forcefield_glow/vortex), Beams, PointLights, Bloom + ColorCorrection + Blur, TextLabels in built-in fonts. Zero uploads.
- Each cutscene: white/black blind -> camera to our private stage (client-side Model far from the map, inside a gradient sky box)
  -> real 3D camera path (push-ins, orbits, the Seraph zoom INTO the pupil is a real camera fly-through) -> ScreenGui star /
  title / flashes on top -> white flash into the existing reveal.
- The star/accents take each blessing's title colours; one palette per cutscene.
