# 03 - Gameplay loops

The repeating cycle the player does, and the feedback structures that keep it fair and compelling. Sources: videos 6-7 in the [README corpus](README.md#corpus-what-was-studied), plus loop content from the topic-01 videos.

## The core loop, defined in practice

- **[creator]** (RIWPfMJyVhQ) Order of construction that worked: (1) core action that is fun alone, (2) round structure around it, (3) *then* long-term progression (earn cash -> upgrade movement -> win more), (4) then variety (tool crates), (5) then lobby extras (spinner, leaderboard, practice area), (6) monetization last.
- **[creator]** (9GgAGcTZr_Q) Progression must connect to the core loop: quests, levels, collections, unlocks, achievements and social goals all help *if they connect to the core action*; disconnected systems are empty grind.
- **[instinct]** A round-based elimination game like SOP has a clean core loop: intermission -> fight -> knockout/water -> result -> lobby spend -> next round. The research question for any addition is always "does this strengthen the loop or hang off the side of it?"

## Positive feedback loops (success breeds success)

- **[creator]** (GMTK, H4kbJObhcHw) Positive loops are the addictive engine of progression genres: kill monsters -> XP -> stronger -> kill faster. The thrill of always getting stronger. They work in single-player because failures don't carry over.
- **[creator]** (GMTK, hbzGO_Qonu0) Exponential growth (Stardew money -> seeds -> more money) and system optimization (Factorio: hand-water -> sprinklers) are two durable forms. Players also commit to long-term goals because they fantasize about future power (skill trees).
- The danger: in competitive/persistent contexts positive loops snowball. XCOM's version (Tom Francis's "snowball problem"): surviving troops get stronger so they survive more; dead troops are replaced by rookies who die more. Winners steamroll, losers death-spiral.

## Negative feedback loops (catch-up mechanics)

- **[creator]** (GMTK, H4kbJObhcHw) Mario Kart's blue shell is the classic: punish the leader, help the trailer. Pyre fixes XCOM's spiral with paired negative loops: losers still get XP (mistakes are a road bump, not a tipping point), and winners must periodically send away their strongest unit (the "liberation" system) - which also forces roster variety and makes the final battles tense.
- **[creator]** (GMTK, H4kbJObhcHw) Multiplayer generates a natural negative loop: everyone gangs up on the leader.
- **[creator]** (GMTK, H4kbJObhcHw) Costs that scale with progress (RPG leveling curves) stop players farming the starter zone to level 99.

## The design rules for using them

1. **[creator]** Watch the first turns most: positive loops magnify over time, so early kills/rounds/decisions can decide the whole game.
2. **[creator]** Negative loops send mixed signals if players notice them: punishing someone for playing well contradicts everything the game encouraged. (This is why RE4 hid its dynamic difficulty.) Pyre's fix: make the catch-up *the fiction's goal*, not a punishment - it is still strictly better to win.
3. **[creator]** Dampen a runaway loop: CoD: Black Ops stopped killstreak rewards counting toward the next killstreak.
4. **[creator]** Decouple reward from progression when helping the strong hurts the weak: Devil May Cry's score->currency loop gave good players upgrades they didn't need and starved struggling players; Donkey Kong's KONG letters give *harder levels* - a reward only good players can use.
5. **[creator]** (hbzGO_Qonu0) Failure is fine when runs are short, players feel themselves improving, and the next run is meaningfully different (Tetris, Spelunky, roguelike randomness).

## SOP fit (verified current mechanics, v635)

SOP already runs on textbook loop hygiene - worth recognizing before changing anything:
- **Random item every 10 s** (`ITEM_INTERVAL`) is a built-in anti-snowball: item luck is equal for all, and item rarities were deliberately rejected by the owner.
- **Rising water + pillar collapse** is a match timer that forces convergence - a structural negative loop on stalling leaders/turtlers.
- **"Highest one is spared"** (`pickKeeper`) and **draw after 30 s** cap degenerate endgames.
- **Elimination = out of the round** is short-run failure (GMTK's acceptable kind): a drowned player is back in the lobby spending coins within seconds.
- Blessing pity counters are a negative feedback loop on bad luck.

See `07-SOP-APPLICATIONS.md` for the (proposal-only) ideas this research suggests on top.
