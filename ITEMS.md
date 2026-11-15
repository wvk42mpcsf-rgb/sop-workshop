# Roster of 20

Each item is one obvious action and one big visual. Click (or tap) to use it. The camera aims it. The numbers below are the live card in `current-v1157/scripts/ReplicatedStorage/ItemSystem/ItemRoster20.lua`. Roles feed the drop bag. The category is what a player would call the item.

The ten lines under each item follow `vfx-rules.md` in order: mesh volume, hard edges, 1–2 frame snap, shrink-to-dissolve, anticipation then impact then dissipation, one Neon palette, silhouette without an outline, physical debris, ground anchor, idle orbit.

## Silhouette, no outline

The exports in `art/export/` have no inverted hull and no ink outline. Each mesh is smooth bevels with weighted normals, a dark navy or black metal base, one saturated colour, and one emissive accent (strength about 6–10 on gems, seams, and coils). Glass and crystal use transmission with a small glowing core. Wood, metal, crystal, and rubber are split by roughness and metallic. The previews are Eevee with bloom and a fog-glow glare on a dark blue gradient. Leave the MeshPart single-sided when you upload.

While `meshId` and `MeshId` in `ItemAssets` are empty, the server builds the procedural parts below the mesh. Those parts have no `OrbitRing` and no black Highlight. The client draws a thin accent ring outside the silhouette, and a subtle accent Highlight only while the tool is sitting in the world, not while it is equipped. Sparks drift from the Neon accent. That is rule 10.

The AI meshes are listed in `art/ai/README.md`. The FBX is Z-up, 1 unit tall, centred on the ground, with -Y forward. Pasting `MeshId` and `TextureId` is the only change required after an upload. Empty ids keep the procedural parts.

Each item has its own sound keys (`r20_<id>_swing`, `_hit`, `_equip`). Those keys play the existing clip named on the card until a dedicated sound is uploaded. The names below are those clips.

Every mesh below is at least 20 bevelled parts and about 2–5k triangles. The part list is the object names joined into that FBX.

Snap timing is shared: impact meshes tween with Back Out over 0.06 s, hold, then shrink to 4% of their size over 0.55 s. Marked strikes (Meteor) warn for at least 1.0 s. Traps sit in the world so the model itself is the tell.

## Combat

### Bonk Hammer

Mesh: 25 parts, 3748 tris. Haft, Wrap, Pommel, PommelCap, PommelGem, Collar, CollarRing, Head, BandL, BandR, Centre, Emblem, Stud0–3, SpikeBase, Spike, Rivet0–3, Crack, CrackB, Ribbon. Theme: cyan cracks and an energy ribbon.

A giant hammer smash. Whoever it hits is launched, and a crack ring bursts at your feet. Click. Aim with the camera. 4 uses, cooldown 0.7 s, power 40, lift 1.2, range 8, dot 0.25, windup 0.28 s. Mech `n15_foambat` (Foam Bat). Anim `N15Slam`. Sounds Whoosh / BatHit.

1. Volume is a smash wedge plus a ground crack ring. Sparks are the only particles.
2. Crack marks are hard bars, on or off, never a soft disc.
3. The smash wedge scales from 0 to full in 0.06 s (Back Out).
4. The crack and the chips shrink to nothing as they fade.
5. Anticipation 0.28 s hammer glow, then a white flash, shake and FOV kick, then 0.55 s shrink.
6. Orange hammer, cyan crack. One accent.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Slate chips fly out of the crack and shrink as they fall.
9. The crack ring is stuck to the ground at your feet.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Boom Blaster

Mesh: 23 parts, 2260 tris. Body, Band, Plate0–3, Cap, Fuse, Spark, Lug, Stripe, Bolt0–3, Nose, Seam0–3, SpikeL, SpikeR, Collar. Theme: glowing seams and side spikes.

Lob a bouncy bomb. It hops, burns a fuse, then pops a shockwave dome. Click to lob. Aim with the camera. 2 uses, cooldown 1.0 s, power 40, blast radius 10, lift 0.75, speed 46, gravity 70, fuse 0.5 s, 2 bounces, windup 0.5 s. Mech `r20_boom` (Cherry Bomb). Anim `N15Throw`. Sounds Throw / Boom.

1. The blast is a cluster of hard low-poly spheres. Embers are particles.
2. Each bubble in the cloud is a hard shell.
3. The dome snaps to full size in 0.06 s.
4. The cloud shrinks away instead of only fading.
5. Fuse ring 0.5 s, then flash, shake and FOV kick, then 0.55 s shrink.
6. Crimson bomb, gold fuse.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Brick chunks fly out and shrink.
9. A shockwave ring sits on the ground under the dome.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Punch Glove Gun

Mesh: 44 parts, 3540 tris. Grip, GripBack, Mag, Groove0–2, Body, BodyTop, Inlay, Panel, Vent0–2, Spike0–2, Barrel, Muzzle, Trigger, GuardA–C, Sight, Spring0–4, Cuff, LaceC0–2, LaceD0–2, Mitt, Thumb, Knuckle0–2, Eye0–1, Strap, Gem. Theme: gold spikes on a panelled blaster, laced white cuff.

A spring glove shoots out and clocks the first rival in front. One huge hit, then it snaps back. Click. Aim with the camera. 3 uses, cooldown 0.85 s, power 46, lift 0.5, range 18, dot 0.72, windup 0.22 s. Mech `r20_glove` (Tide Trident). Anim `N15Uppercut`. Sounds Whoosh / Pow.

1. The glove is a mesh that extends. The impact is a hard punch disc, not a particle puff.
2. The disc is a hard-edged cylinder.
3. The punch disc snaps open in 0.06 s.
4. Glove and disc shrink back to the barrel.
5. Spring gather 0.22 s, flash and shake on the hit, then 0.55 s shrink.
6. Red glove, black gun, gold spring.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Small hard star chips burst at the fist.
9. A contact ring stamps the ground under the person who was hit.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Thunder Staff

Mesh: 20 parts, 3572 tris. Shaft, Wrap, BandLow, BandMid, FeatherL, FeatherR, WingL, WingR, GuardGem, Crystal, CrystalBase, Core, Prong0–4, Ribbon, Pommel, PommelGem. Theme: faceted crystal head, jagged gold prongs, winged guard, energy cord.

A bolt zaps the nearest rival you are facing, stuns them briefly, and pops them backward. Click. Aim with the camera. A miss keeps the use and sets a 0.35 s cooldown. 3 uses, cooldown 1.0 s, power 34, lift 0.65, range 38, dot 0.62, stun 0.55 s (speed multiplier 0, so the pop still plays), windup 0.24 s. Mech `r20_thunder` (Storm Rod). Anim `N15Point`. Sounds Zap / Thunder.

1. The bolt is a chain of flat jagged meshes. A thin beam is only the core accent.
2. Each lightning shard is a hard wedge.
3. The bolt snaps in over 0.06 s.
4. Shards shrink out.
5. Ground rune on the target for 0.24 s, then flash, shake, then 0.55 s shrink.
6. Cyan bolt on a dark staff, gold bands.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Crystal shards spit out of the impact and shrink.
9. The warning rune is flat on the ground under the target.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Stomp Boots

Mesh: 22 parts, 1852 tris. Sole, HeelBlock, Toe, ToeCap, Ankle, Cuff, Tongue, Lace0–3, Strap, Buckle, Rune, Nozzle0, Flame0, Nozzle1, Flame1, Tread0–2, Spike. Theme: chunky boot, glowing rune, rocket heel.

Jump, then slam. A shockwave ring launches everyone around the landing. Click to jump, then you slam. 2 uses, cooldown 1.2 s, power 50, lift 0.85, radius 15, hop 62, air time 0.42 s, windup 0.42 s. Mech `r20_stomp` (Shockwave Orb). Anim `N15OrbSlam`. Sounds Whoosh / Pow.

1. The shockwave is a mesh ring plus short ground pillars. Dust motes are particles.
2. The ring and pillars are hard shells.
3. The ring snaps to full radius in 0.06 s.
4. Ring and pillars shrink into the ground.
5. The jump is the 0.42 s anticipation, then flash, shake and FOV kick, then 0.55 s shrink.
6. Yellow boot, orange shock.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Rock chunks burst outward and shrink as they fall.
9. The ring is anchored to the landing point.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

## Mobility

### Rocket Dash

Mesh: 22 parts, 3272 tris. Plate, TankL, TankR, BandL, BandR, NozzleL, NozzleR, CoreL, CoreR, FinL, FinR, FinT, Strap, StrapB, Slot, Handle, Vent0–2, FlameL, FlameR, Buckle. Theme: emissive nozzles.

A forward jet burst with a fire trail. Anyone in the lane gets bumped. Click. You dash where the camera looks. 3 uses, cooldown 0.7 s, power 26, lift 0.4, distance 24, width 3.5, windup 0.2 s. Mech `n15_dash` (Dash Sneakers). Anim `N15Swing`. Sounds Rocket / Whoosh.

1. The trail is a row of hard flame meshes. Embers are particles.
2. Each flame chunk has a hard edge.
3. The ignition puff snaps open in 0.06 s.
4. Flame chunks shrink behind you.
5. Nozzle gather 0.2 s, flash, then the trail shrinks over 0.55 s.
6. White body, orange fire.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Ember chunks drop and shrink.
9. A scorch line of hard marks sticks to the ground along the dash.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Grapple Hook

Mesh: 21 parts, 2324 tris. Spool, Core, Cable0–2, Housing, Shank, Bill, Barb, Latch, Plate, Rivet, Rivet.001, Grip, Cable, BillB, BarbB, BarbC, Slot0–2. Theme: barbs and a wound cable.

A rope pulls you to the hook. Hitting a player yanks them to you. A miss keeps the use (0.35 s cooldown). Click. Aim at a surface or a player. 2 uses, cooldown 0.75 s, range 180, windup 0.2 s. Mech `r20_grapple` (Grapple Plunger). The rope is a beam plus a hard bar for the pull, then it shrinks. Anim `N15Throw`. Sounds Whoosh / Chain (`r20_grapplehook_swing` / `_hit`).

1. The hook and the rope are meshes. A beam is only the bright core of the rope.
2. The rope is a hard segmented bar.
3. The latch flash snaps in over 0.06 s.
4. The rope shrinks away after you arrive.
5. A 0.2 s aim glint, latch flash and shake, then the rope shrinks over 0.55 s.
6. Teal hook, gold spool.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. A few chips pop off the latch point and shrink.
9. A rune ring stamps the surface you grabbed.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Bounce Pad

Mesh: 21 parts, 2044 tris. Base, Rim, Coil0–4, Core, Top, Lip, Bolt, Bolt.001–005, Rune, Seam0–2, Hub. Theme: glowing top rune.

Drop a spring pad. Anyone who lands on it, including you, is launched upward. Click to drop it in front of you. 2 uses, cooldown 0.8 s, vertical 78, life 10 s, radius 4.5, windup 0.2 s. The owner is locked out for 0.8 s so the drop itself does not launch you. Mech `r20_bounce` (Trampoline). Anim `N15Place`. Sound Boing.

1. The coil is a mesh that squashes and pops. Confetti cubes are physical parts.
2. The pop ring is a hard disc.
3. The launch ring snaps open in 0.06 s.
4. The ring and the cubes shrink.
5. Coil squash 0.2 s as someone lands, flash, then 0.55 s shrink.
6. Pink pad, yellow spring.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Hard cubes fly up and shrink.
9. The pad is a placed model sitting on the ground.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Blink Crystal

Mesh: 20 parts, 2208 tris. Gem, GemB, Core, Shard, Shard.001–003, Prong, Prong.001–003, Cap, Grip, Pommel, Ribbon, Band, Wing0, Wing1, Setting, SettingB. Theme: crystal and energy ribbon.

A short forward teleport. A sparkle pop marks where you left and where you arrive. Click. You blink where the camera looks. A wall shortens the blink. Travel under 3 studs does not spend it. 2 uses, cooldown 0.65 s, distance 18, windup 0.2 s. Mech `r20_blink` (Warp Pearl). Anim `N15Use`. Sound Warp.

1. Each end is a burst of crystal meshes, not a soft glow ball.
2. Crystals are hard facets.
3. Both pops snap to full size in 0.06 s.
4. Crystals shrink to a point.
5. Gather 0.2 s on the held crystal, flash at both ends, then 0.55 s shrink.
6. Void purple crystal, gold cap.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Crystal shards scatter and shrink at both ends.
9. A rune ring marks the ground at the departure and the arrival.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

## Traps

Traps are placed in front of you and stay visible to everyone. The model on the ground is the warning.

### Banana Peel

Mesh: 20 parts, 1816 tris. Fruit, Crown, Stem, SkinL, InnerL, SkinR, InnerR, SkinF, InnerF, TipL, TipR, TipF, Ridge0–3, Spot, SpotB, SpotC, Gem. Theme: curved banana, stem, three curled skins.

Drop a banana peel. Anyone who steps on it spins and slides. Click to drop it in front of you. 3 uses, cooldown 0.6 s, life 8 s, radius 2.4, slide 36, spin 14, slow 0.8 s at speed ×0.35, windup 0.2 s. Mech `r20_banana` (Soap Bar). Anim `N15Place`. Sounds Squeak / Splat.

1. The peel is a placed mesh. The slip is a swirl of hard ribbon meshes.
2. Ribbons are hard curves, not soft smoke.
3. The swirl snaps open in 0.06 s when someone slips.
4. Ribbons shrink as they spin out.
5. The peel itself is the tell. The slip flash is instant, then 0.55 s of shrinking ribbons.
6. Yellow peel, brown stem.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Peel bits fly out and shrink.
9. The peel lies flat on the ground where everyone can see it.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Snap Trap

Mesh: 26 parts, 1896 tris. Base, Plate, JawL, JawR, ToothL0–2, ToothR0–2, Hinge, Spring, Gem, Bolt, Bolt.001, Spike0, Spike1, Seam, PlateB, Rail0–3, Cheek, JawLipL, JawLipR. Theme: red gem and jaw spikes.

Plant a trap. The first rival who steps on it is clamped in place for 1.5 seconds. Click to plant it in front of you. 2 uses, cooldown 0.9 s, arm 0.6 s, life 20 s, trigger radius 2.4, root 1.5 s, windup 0.6 s. Mech `n15_snaptrap` (the old Snap Trap). Phase 1 trap consume still applies. Anim `N15Place`. Sounds Squeak / TrapSnap.

1. The jaws are meshes that clamp shut. A ring on the ground shows the trigger.
2. Jaw edges stay hard.
3. The jaws snap shut in 0.06 s.
4. When the trap ends, the jaws shrink away.
5. Armed ring while it waits. On trip: flash and shake, then the clamp, then shrink.
6. Steel jaws, red base.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Metal chips spit out when the jaws close.
9. The trap model sits on the ground, visible to everyone.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Spring Mine

Mesh: 23 parts, 1896 tris. Plate, Body, Panel, Coil0–3, Neck, Cap, Foot, Foot.001–003, Spike, Crystal0–3, Stripe, Panel0–2, Lip. Theme: gold crystals on the casing.

Plant a mine. The first rival who steps on it is launched sky-high. Click to plant it in front of you. 2 uses, cooldown 1.0 s, arm 0.35 s, life 18 s, trigger 2.6, upward launch 72, windup 0.35 s. The hit that awards the knock is power 22, lift 0.35; the sky launch is the 72. Mech `r20_spring` (Jack Box). Anim `N15Place`. Sounds Squeak / Boing.

1. The coil is a mesh that punches upward. The casing bursts into pieces.
2. Casing pieces are hard chunks.
3. The launch ring snaps open in 0.06 s.
4. Casing pieces shrink as they fall.
5. The glowing cap is the tell. Trip flash, shake, then 0.55 s shrink.
6. Purple mine, yellow coil.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. The casing throws real chunks that shrink.
9. The mine sits on the ground in plain sight.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Fake Item Box

Mesh: 20 parts, 2000 tris. Slat0–2, Lid, four corner brackets, Ribbon, RibbonB, BowL, BowR, Gem, Mark, MarkB, Nail0–3, Knot. Theme: gift ribbon and a glowing mark.

Place a gift box that looks like loot. Whoever grabs it gets a shockwave. You cannot trigger your own box. Click to place the fake loot. 1 use, cooldown 1.2 s, life 16 s, blast radius 8, power 36, lift 0.6, grace 0.8 s, windup 0.2 s. Mech `r20_fake` (Boombox). Anim `N15Place`. Sounds Equip / Boom.

1. The box is a real placed mesh. The blast is a hard sphere cluster.
2. Box panels and blast bubbles are hard-edged.
3. The blast dome snaps open in 0.06 s.
4. The dome and the panels shrink.
5. The box sits as the tell. A 0.2 s squash, then flash, shake, then 0.55 s shrink.
6. Gold box, pink ribbon. It reads as loot.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Panel bricks fly out and shrink.
9. The crate sits on the ground. A crack ring stamps the floor on the blast.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

## Buffs

### Giant Potion

Mesh: 20 parts, 3244 tris. Flask, Neck, Lip, Cork, Wax, Drip, Liquid, Fill, Label, Stem, Cap, Spot, SpotB, Gem, Vine, Leaf, LeafB, Foot, Arrow, Ring. Theme: round glass flask, glowing liquid, cork, mushroom emblem.

Drink it and you grow for 8 seconds. Your hits are harder and knocks move you less. Click to drink. 1 use, cooldown 1.0 s, time 8 s, scale 1.45, hit multiplier 1.35, knockback multiplier 0.55, windup 0.25 s. Drinking again refreshes the timer and does not scale you a second time. `ScaleTo` is tried first. If `GetScale` does not match, R15 falls back to `BodyWidthScale`, `BodyHeightScale`, `BodyDepthScale`, and `HeadScale`. Mech `r20_giant` (new). Anim `N15Use`. Sound Drink (`r20_giantpotion_swing`).

1. The growth is the volume. A rune ring on the ground is a mesh, not a particle circle.
2. The rune is hard wedges.
3. The growth ring snaps out in 0.06 s as you scale up.
4. When the buff ends, the ring shrinks and you shrink back.
5. Bottle glow 0.25 s, flash as you grow, ring holds, then shrinks.
6. Toxic green bottle and aura.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Green droplets pop off and shrink when you drink.
9. The rune stays on the ground under your feet for the buff.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Bubble Shield

Mesh: 20 parts, 1904 tris. Dome, Rim, Core, Base, Grip, Handle, Emitter, Hex0–6, Rivet0–5. Theme: translucent dome, hex pattern, glowing core, emitter base.

A bubble blocks the next knockback from any source and bounces the attacker away. One hit, then it pops. Click to raise the bubble. 1 use, cooldown 0.8 s, time 8 s, reflect power 34, lift 0.6, windup 0.2 s. It wraps `N9.hit`, `ItemHandler.push`, and `ItemHandler.pushItem`. The held model is a small emitter. The bubble the player sees is a hard cyan dome of mesh facets around that emitter. Mech `r20_bubble` (Shield). Anim `N15Shield`. Sounds Equip / Pow (`r20_bubbleshield_swing` / `_hit`).

1. The bubble is a faceted mesh sphere around you.
2. Facets stay hard. Transparency steps, it does not blur.
3. The bubble snaps to full size in 0.06 s.
4. On the pop, shards shrink to nothing.
5. Shimmer 0.2 s, pop flash and shake, then 0.55 s of shrinking shards.
6. Cyan bubble, white flash.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Shard meshes fly out of the pop.
9. A ring sits on the ground under the bubble.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Speed Soda

Mesh: 22 parts, 2064 tris. Can, Top, Bottom, Rim, Band, BandTop, Label, Bolt, BoltB, BoltC, Tab, TabRing, Slot, Fizz0–5, LabelEdge, Stripe, StripeB. Theme: red can, lightning label, fizz.

Drink it and you run fast for 5 seconds, with speed lines trailing behind you. Click to drink. 2 uses, cooldown 0.7 s, time 5 s, speed ×1.7, windup 0.2 s. Lines spawn about 7 times a second and shrink, so they do not flood the world. Mech `r20_speed` (new). Anim `N15Use`. Sound Drink.

1. Speed lines are stretched hard meshes behind you. Streak particles are only accents.
2. Each line is a hard bar.
3. The first burst of lines snaps out in 0.06 s.
4. Lines shrink as they fall behind.
5. Can flash 0.2 s, then lines for the buff, then they shrink off.
6. Red can, cyan lines.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Droplet meshes hop off the can and shrink.
9. Short tick marks stamp the ground under the run.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Angel Wings

Mesh: 22 parts, 2340 tris. Clasp, Gem, Halo, Grip, Feather0–4 on each side, TrimL, TrimR, Pin0–2 on each side. Theme: layered feathers and a gold halo.

One save. If a knock carries you off the pillar within 12 seconds, the wings float you back up. Click to wear the wings. 1 use, cooldown 1.0 s, time 12 s, drop 10 studs, upward launch 74, windup 0.3 s. Mech `r20_wings` (Anchor Line). This is the save, not the old thrown anchor. Anim `N15Feather`. Sound Wind.

1. The wings are meshes. The save is stacked hard rings, like a short ascension.
2. Rings are hard tori, not soft glows.
3. The rings snap in over 0.06 s when the save fires.
4. Rings shrink as you rise.
5. Wings unfold over 0.3 s. The save is a flash, shake, then 0.55 s of shrinking rings.
6. White wings, gold halo.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Feather meshes drift off and shrink.
9. A gold ring stamps the ground where the save catches you.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Ice Wall

Mesh: 25 parts, 2020 tris. Base, Slab, Shard0–6, Seam0–4, Core, Frost, Cap, Rivet0–3, Facet0–3. Theme: faceted ice and frost seams.

An ice wall pops up in front of you and blocks shots and people for 6 seconds. Click. The wall appears in front of you. 2 uses, cooldown 1.1 s, width 10, height 6.5, thickness 1.3, life 6 s, placed 4.5 studs ahead, windup 0.25 s. It collides and can be queried. This is not the old thrown ice wall. Mech `r20_wall` (Ice Wall). Anim `N15Throw`. Sounds Whoosh / SnowHit.

1. The wall is a stack of ice-brick meshes that rise.
2. Brick edges are hard.
3. Bricks snap up to full height in 0.06 s after a short rise.
4. When it ends, bricks shrink and drop.
5. A ground line for 0.25 s, rise, flash, then the wall holds and later shrinks.
6. Ice cyan, white frost.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Ice bricks spill out and shrink when the wall breaks.
9. The wall is planted on the ground. A frost rune marks its base.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

## Events

Both events are Epic and timed, so they can drop. A flex draw rolls an event 15% of the time. The first spawn of a round still skips Epic and Legendary, so you do not start holding a meteor. Centre loot stays a uniform touch-claim among whatever tools are in `ServerStorage.Items`.

### Meteor Strike

Mesh: 22 parts, 3132 tris. Core, Chunk, Crust, Seam0–5, Flame0–7, Heart, Crack0–2, Spike. Theme: jagged rock, lava seams, flame spikes.

Mark a spot. A warning circle fills, then a meteor hits and blasts everyone there. Click the spot you are aiming at. 1 use, cooldown 1.6 s, power 52, lift 0.7, range 70, delay 1.2 s, blast radius 11, windup 1.2 s. If you die during the delay, the old comet strike-cancel still drops it. Mech `n15_comet` (Comet Caller). Anim `N15Point`. Sounds GravHum / Thunder.

1. The meteor is a mesh that dives in. Lava cracks are meshes. Sparks are accents.
2. Cracks are hard glowing bars.
3. The impact crater snaps to full size in 0.06 s.
4. Meteor chunks and the crater shrink.
5. Warning circle fills for 1.2 s (long enough to leave), then flash, heavy shake, FOV kick, then 0.55 s shrink.
6. Dark rock, orange lava, gold ring.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Rock debris throws out and shrinks as it falls.
9. The warning circle and the lava cracks are flat on the ground.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

### Tornado Fan

Mesh: 23 parts, 2120 tris. Hub, Core, Blade0–2, CageA, CageB, Bar0–7, Handle, Grip, Gem, Collar, Housing, Motor, GuardLip, GuardLipB. Theme: caged fan with a glowing hub.

A wind volume pushes everyone in the cone for as long as it blows. Click. The wind goes where the camera looks. 1 use, cooldown 1.4 s, length 24, dot 0.55, power 18 studs per second and lift 0.2 for 1.6 s, windup 0.25 s. A translucent cone stays up for that time, then shrinks. Mech `r20_fan` (Leaf Blower). Anim `N15Point`. Sound Wind (`r20_tornadofan_swing`).

1. The tornado is a low-poly funnel mesh with cubes orbiting it. Gust particles are accents.
2. Funnel panels and cubes are hard.
3. The funnel snaps out to full length in 0.06 s.
4. The funnel shrinks back into the fan.
5. Gather 0.25 s, flash at the muzzle, shake, wind holds, then 0.55 s shrink.
6. Toxic green fan, white blades.
7. No outline. The silhouette, the bevels, the colour split, and one emissive accent carry the read.
8. Leaf cubes orbit out and shrink.
9. A swirl ring stays on the ground along the cone.
10. A thin accent ring in this item's colour orbits outside the silhouette while it is held, and while it sits in the world.

## Centre loot

The locked orb still spawns and is still touch to claim. While the roster switch is on, the tool inside that orb is rewritten to a weighted draw: Common 10, Rare 5, Epic 2, Legendary 1.

## What left the live pool

With `ItemRoster24` on, every tool that is not one of these 20 moves to `ServerStorage.ShelvedItems_Phase1` (attribute `Phase1Shelved`). Nothing is destroyed, except Snap Trap and Ice Wall, which are rebuilt on boot because the name is reused. Turning the switch off parks the 20 and brings the old tools back.

Owner deletes, now shelved: Swap, Decoy Duck, Shuffle, Snow Globe, Star Shower, Whale Call, Rolling Log, Boomerang, Meteor Mitt, Hover Board, Bridge Roll.

Old names this roster replaces, also shelved: Foam Bat, Cherry Bomb, Shockwave Orb, Grapple Plunger, Warp Pearl, Trampoline, Soap Bar, Shield, Comet Caller, Leaf Blower, Big Gust. The Phase 1 shelf of 28 stays, minus Banana Peel, which is live again.
