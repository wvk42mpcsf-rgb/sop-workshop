# 06 - What makes a game fun

> **FOR TAB:** SOP game-design reference. Use these ideas to inform your work, not as instructions to change the game; check the current project state and owner constraints before acting.

The "feel" layer: why interacting with a good game is satisfying second-to-second, and what keeps players pulling forward. Sources: videos 12-13 and 6 in the [README corpus](README.md#corpus-what-was-studied).

## Game feel: the blank-room test

- **[creator]** (GMTK, 216_5nu4aVQ) Strip out points, story, graphics, music, level design. Is interacting with the game still fun? Mario 64 was famously tuned for months as just Mario in a blank room before levels were built - the levels exist to give the movement something to do. Super Meat Boy works at a "primal kinetic level"; many platformers fail on loose controls and stodgy movement.
- **[instinct]** For SOP: movement, jumping between pillars, item throws, and knockback *are* the blank room. Any tuning that makes basic movement and hits feel better pays off every second of every round. This is the highest-leverage "fun" category for a physics knockout game.

## Juice: doubling down on your core action

Concrete, crib-able techniques (GMTK, stolen from Vlambeer talks):

- **Screen shake** on impactful moments (firing, hits, big knockouts) - instant feedback that the player touched the world.
- **Hit pause**: freeze the game for a split second on a hit/kill (Street Fighter, God of War, Zelda all do this).
- **Damage feedback stack**: flash the victim white, knockback, particles, animation change, satisfying sound - anything that makes "you damaged them" unmistakable.
- **Sound design**: bassy and loud beats thin; randomized variations avoid repetition fatigue; rising pitch across a combo sells escalation (Peggle).
- **Camera as a tool**: frame the action and nearby threats, not just follow the player.
- **Exaggerate**: oversized bullets, mini-nuke explosions, big effects (Nuclear Throne, Super Time Force).
- **Permanence**: aftermath that sticks around (Hotline Miami's bodies) gives short-term nostalgia and makes fights feel consequential.
- **[creator]** The meta-rule: juice is "doubling down on whatever your game is about." A shooting game juices guns; a platformer juices jumping. A knockout game juices **knockouts**. **[visual-verified]** frame at ~3:00 shows the Luftrausers combat demo at the "make those impacts more impactful" line - explosion flash, debris, big score pop - the video demonstrates juice live rather than just describing it.

## Pacing and variety

- **[creator]** (GMTK, hbzGO_Qonu0) Swap gameplay pillars before boredom sets in; modulate intensity - max intensity too long exhausts, too calm too long bores (Uncharted 2's pacing alternates firefights with calm exploration).
- **[creator]** Introduce novelty steadily (Mario: something new every stage). In open games, give players multiple activity types so they can self-modulate.

## Mystery, anticipation, foreshadowing

- **[creator]** (GMTK, hbzGO_Qonu0) Teasing content before dropping it is *economical retention*: the impossible door in The Witness, Sen's Fortress glimpsed early in Dark Souls, Hollow Knight's unreachable passages. Anticipation stretches the time between content drops.
- **[creator]** (GMTK, ilnq1ZNmhoM) The curiosity gap - a question raised and withheld - motivates until answered. Games let the player close the gap by *acting*: exploring, experimenting, finding keys.
- **[creator]** (GMTK, ilnq1ZNmhoM) **Knowledge-based keys** ("metroidbrainias": Tunic, Outer Wilds, Fez, Animal Well): progress locked behind what the player has *learned*, not an item. Benefits: forces real attention; clever players can break sequence early (personal stories, replayability); puzzles can be genuinely deep, even community-scale (Animal Well's multiplayer mural secret).
- **[instinct]** Roblox audiences love secrets/hunts (see any "how to get the secret X" video ecosystem). A hidden, learnable secret is high-retention content that costs no new progression system.

## Long-term goals and challenge

- **[creator]** (GMTK, hbzGO_Qonu0) Long-term goals sustain weeks when they include: self-expression (build it your way), short-term milestones on the way, planning/strategic choice, exponential growth, and the fantasy of future power.
- **[creator]** Challenge keeps players in flow: not so easy it bores, not so hard it stresses. Failure is acceptable when runs are short, improvement is felt, and the next run differs.
- **[creator]** Different players are hooked by different things (competition, collection, social showing-off) - a game that serves several motivators holds a wider audience.

## SOP note

SOP's strongest existing fun assets (verified at the v635 repo snapshot, 2026-11-02 - live game newer): the water-rising endgame (built-in intensity ramp - GMTK pacing, enforced by design), the random-item cadence (novelty every 10 s), cinematic roll cutscenes for rare blessings (anticipation + spectacle - the owner approves these one by one), and the Index (collection long-term goal). Proposals built from this file are in `07-SOP-APPLICATIONS.md`.
