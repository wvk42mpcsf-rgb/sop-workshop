# Cutscenes v4 (Legendary+ blessings) — current

Every Legendary-or-better blessing plays its own short 2D cutscene when rolled, then the Anime-Adventures-style reveal screen (the
blessing's real avatar idling in a glowing burst, its name, its rarity, "(Click anywhere to continue)"). v4 (2026-11-03, SOP Test v648)
replaced the v2/v3 cutscenes after the owner's feedback: Sol's-RNG density (full-screen layered VFX), a real mini plot per blessing,
a different font / palette / motif set / VFX type for each one, and stylized graphic art only (no realistic images; nothing gory).

Rules every v4 scene follows: built from UI primitives + already-approved tinted sprites (no new uploads, light on devices); no blood,
wounds, corpses or weapons touching anyone (violence only as red energy, cracks, impact flashes, emblems); religious themes symbolic;
build -> a beat of silence -> HIT (white flash, shake, zoom punch, shockwave); player text says "blessing"; no skip button.
The reveal backdrop is fully opaque (the lobby no longer shows through). Chronos is unchanged.

| Blessing | Rarity | Length | Look (font, palette, VFX) | Story |
|---|---|---|---|---|
| Seraph | Celestial | 15.5 s | Bodoni; white-gold + holy blue; an eye made of hundreds of flowing light-dashes, rim-text circles ("HOLY", "SANCTUS"), wings, halo, god rays, a pupil-tunnel dive | a line of holy light, the eye opens and looks around, halo + wings, god rays, the camera dives into the pupil, BEHOLD, blink, HIT, the eye-shaped opening widens to white |
| Keyboard Warrior | Legendary | 7.4 s | Code (monospace); cyan + electric blue, red DENIED; scanlines, RGB split, glitch bars, code walls, binary rain, HUD ring of hex text, keycap/mouse/keyboard/bracket swarm | CRT on, AUTHENTICATE, ACCESS DENIED, code storm + progress bar, ACCESS GRANTED, silence with the ENTER key, the slam shatters the screen |
| Phoenix | Legendary | 7.4 s | Bangers; orange to white-hot; ember swarms, flame tongues, rings of fire, feather mandala, heat streaks | an ember falls through an ash storm, dies to grey ash, silence, reignites, the firebird bursts out, REBORN |
| Judas | Legendary | 7.5 s | Fondamento; gold + blood red; stained-glass rose window + lancets, 30 spinning gold coins, candles, backlit silhouettes, a red crack | THIRTY PIECES OF GOLD, two silhouettes embrace (WITH A KISS), freeze, a red crack splits the glass, the dagger as a glowing emblem + a red slash, BETRAYED |
| Berserker | Mythical | 10.6 s | Permanent Marker; crimson + black; manga speed lines, halftone, abstract ink bursts, brush swipes, RAGE meter, impact frames | heartbeats in the dark, the meter fills, the shake escalates, a horned silhouette rises, RAGE MAX, crimson flood, silence with red eyes, the axe emblem slams, BERSERK |
| Infinity | Mythical | 10.5 s | Michroma; violet + magenta; square mirror frames, wireframe cubes, kaleidoscope, fractal rings, perspective grid | a figure faces a mirror (WHICH ONE IS REAL?), an infinite mirror tunnel, it twists and zooms, collapses to a point, the visor with the infinity lens opens (THERE IS NO END) |
| Necromancer | Mythical | 10.8 s | Creepster; toxic green + black; fog, tombstones, sigils (rings + triangle + rim text), cracks of green light, bones, skull/hand/ribcage line art, eyes in the dark | a graveyard (THE DEAD ANSWER), the staff strikes, cracks + sigil, hands rise, an army rises in rows, silence with dozens of eyes, the skull crest bursts up, RISE |
| Chronos | Celestial | ~34 s | unchanged | unchanged (Part 1) then the reveal |

Where it lives and how a scene works: see the v2 notes below (same shell, same engine API, plus `N.ring`, `N.dot`, rect `grad`, and
`S.cues` audio cues). Code: `cutscenes/v4/`.

Not checked yet: phone/touch input, low graphics setting, a real roll (tests used the tester `/cutscene` command on a 4:3 desktop window).

---

## History: v2 notes (still accurate for the shell and the engine API)

# Cutscenes v2 (Legendary+ blessings)

Every Legendary-or-better blessing plays its own short 2D cutscene when it is rolled, then an Anime-Adventures-style reveal screen
(the blessing's real avatar idling inside a glowing burst, its name, its rarity, "(Click anywhere to continue)"). Common / Rare / Epic
rolls are unchanged. Built Nov 3 2026 for the owner, in the style of Sol's RNG's cutscenes (flat neon emblem on near-black, one hue
per cutscene, counter-rotating rings, rays, a swarm of the blessing's own motifs, a typed line of spaced text, then silence and a HIT).

## Where it lives (in the place)
- `StarterPlayerScripts.SOPBlessingCutscenes` (LocalScript, the shell: hides UI, holds the round, plays a scene, restores)
  - `Neo` (ModuleScript): the shared 2D engine + the reveal screen
  - `KeyboardWarrior`, `Phoenix`, `Judas`, `Berserker`, `Infinity`, `Necromancer`, `Seraph`: one scene each (`mode = "2D"`, `play2D`)
  - `Chronos`: the existing Chronos Part 1 cutscene, unchanged except that its ending now opens the reveal screen
- `ServerScriptService.SOPBlessingCutsceneServer`: fires the cutscene on a Legendary+ roll; copies the 8 rigs from
  `ServerStorage.KitRigs` to `ReplicatedStorage.SOPBlessingCutsceneRigs` for the reveal; tester command `/cutscene <name>`
- `ServerScriptService.SOPRollCutsceneServer`: Infinity no longer has its own trigger (it goes through the server above)
- `ServerStorage.SOPCutscene_Old`: every replaced cutscene, kept (old 2D packs, the old 3D Infinity LocalScript, pre-change copies)

## Scenes
| Blessing | Rarity | Length | Hue | Signature moment |
|---|---|---|---|---|
| Keyboard Warrior | Legendary | 7.6 s | cyan | glitch into a terminal, keys rain, ENTER slams and shatters |
| Phoenix | Legendary | 7.4 s | orange-gold | a burn front turns the bird to ash, then it is reborn |
| Judas | Legendary | 7.5 s | silver + blood red | thirty coins, the frame freezes, a betrayal crack, a dagger slash turns it red |
| Berserker | Mythical | 10.6 s | crimson | heartbeat + RAGE meter, the screen turns red, silence, a giant axe slams and cracks it |
| Infinity | Mythical | 10.5 s | violet / magenta | a mirror tunnel of infinity signs speeds up and collapses to a point, then explodes into the visor + infinity emblem |
| Necromancer | Mythical | 10.8 s | toxic green | ground cracks open, skeleton hands claw up, a wave of skeletons rises, eyes in the dark |
| Seraph | Celestial | 15.0 s | white-gold + holy blue | the heavens open, beams fall, wings fill the screen, the blue eyes open |
| Chronos | Celestial | ~34 s | blue / gold | (Part 1, unchanged) rewind and stop, then the reveal |

Every emblem sits inside three counter-rotating rings (magic circle, thin ring, outer rune ring). Every HIT is a 1-2 frame white flash, a hue frame, two shockwaves and a camera kick.

## How a scene works
A scene module returns `{ mode = "2D", key, blessing, rarity, T, hue, build(N), frame(N, t), play2D, IMG, CUES }`.
`build` creates its elements once (`N.img`, `N.rect`, `N.letters`); `frame(N, t)` sets every element as a pure function of time, so the
same file runs in the game and in an offline preview. `Neo.play` draws them on ImageLabels/TextLabels every render step, plays the
scene's sound track (`CUES`), and at `t >= T` opens `Neo.reveal`. A click/tap anywhere on the reveal closes it. There is no skip button.

## Testing
Testers type `/cutscene <name>` in chat (e.g. `/cutscene keyboard`, `/cutscene seraph`, `/cutscene infinity`) or `/chronoscutscene`.
