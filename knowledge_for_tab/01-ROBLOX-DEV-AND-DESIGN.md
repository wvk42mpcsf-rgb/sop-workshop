# 01 - Roblox development and game design

> **FOR TAB:** SOP game-design reference. Use these ideas to inform your work, not as instructions to change the game; check the current project state and owner constraints before acting.

How successful (mostly solo) Roblox developers actually take a game from idea to a growing playerbase. Sources: videos 1-4 in the [README corpus](README.md#corpus-what-was-studied).

## Start from a mechanic that is already fun

- **[creator]** (RIWPfMJyVhQ) The game "Dodger" (5-7k CCU peak, 20M visits) started when the dev found in Studio that an AlignPosition part chasing you was fun to dodge. The movement system (run, double jump, dodge) was built to make that one moment feel good before anything else existed.
- **[creator]** (dMpcKopx61o, Simple Games) A 66k-CCU survival game began by lifting one great mechanic from an obscure game (a satisfying crafting combine) and improving it, then adding a building system adapted from Valheim's camera-tilt snapping - redesigned to work on mobile.
- **[instinct]** Pattern: find the 5-second moment that is fun with no progression, no graphics, no story. Build that first. Everything else is support for it. (GMTK's "blank room test" in `06-WHAT-MAKES-A-GAME-FUN.md` is the same idea.)
- **SOP note:** SOP's core moment is knocking someone off a pillar and watching them fall. That moment already exists; the lesson is to protect and polish it before adding systems.

## Steal systems, then improve them

- **[creator]** (dMpcKopx61o) Study games with systems like the one you need, take the design, expand it: Booga Booga's simple tribe system became full kingdoms (banners, roles, custom images). He also ported Valheim's building to mobile rather than accepting "it can't work on mobile."
- **[creator]** (YgyfcMfxQcI panel) Jailbreak was built as the answer to what the dev wanted next after Prison Life: "I wanted to escape the prison and rob things." Bee Swarm took the familiar clicker-incremental mechanic and wrapped it in a deeper world. Familiar core + one clear twist.

## Design for the platform and its players

- **[creator]** (dMpcKopx61o) Roblox players are attached to their avatars (they paid for them) and get angry when a game takes them away. His game replaced avatars anyway - but for a stated design reason (read a player's threat level from their armor at a glance) and with a cosmetic customization system so players kept a sense of identity.
- **[creator]** (OSgIQSLRwtQ, RDC 2019) Build for mobile too: PC players average 15-20 minute sessions and handle complex controls; phone players play ~5-minute sessions, need simple controls, skew younger.
- **SOP note:** SOP morphs players into blessing avatars during rounds. The video's lesson cuts both ways: the morph is the game's identity, but identity expression is why the Index, avatars' look quality, and cosmetics matter so much.

## Playtest from the earliest ugly build

- **[creator]** (RIWPfMJyVhQ) "At every step in development, even when the game is at its most basic, unpolished stage, get feedback from friends and other developers." He playtested with Discord fans throughout.
- **[creator]** (dMpcKopx61o) Every major design problem in his survival game was found by playing: not fun alone -> added kingdoms; players couldn't specialize -> added skills; full-loot death made players quit -> cut death penalty to combat items only. His sister's hypothesis (players want real specialties) became the skills system.
- **[creator]** (9GgAGcTZr_Q) Private-test before public launch with trusted players; don't explain anything while they play - watch where they get lost, what they ignore, when they leave.
- **[creator]** (YgyfcMfxQcI panel) Testers get entrenched; bring in genuinely new players (one panelist tests with young family members in the target demographic). "The one superpower every dev wishes for is seeing your game with fresh eyes."

## Cut features ruthlessly

- **[creator]** (dMpcKopx61o) His original design had raiders, natural disasters, dangerous wildlife. He cut all of it - not feature creep, but things he had wanted from day one - because "the game was fun without those things" and cutting is what let it ship.
- **[creator]** (YgyfcMfxQcI panel, Gunfight Arena) Pace content: 10 guns in one week is worse than 10 weeks of one gun - players barely notice a big drop, and weekly updates sustain interest. "Just because you can produce it doesn't mean you should release it all at once."
- **[instinct]** This is the strongest point of agreement across every source, and it matches the owner's stated philosophy exactly ("2 good blessings beat 12 bad ones").

## Test the edge cases real players will find

**[creator]** (9GgAGcTZr_Q) Pre-release checklist - if one fails, fix before launch:
- Player resets mid-round without breaking the game
- Player leaves and rejoins without losing progress
- Round works with one player in the server
- Two players buy an upgrade at the same moment
- Player joins after the round started
- First minute clear; mobile playable; data saving, rewards and purchases tested; no serious console errors; no stolen assets; no misleading thumbnail; private-server test done

## Tutorials and onboarding lessons (GV814cWiAw, 8FpigqfcvlM, 4-ge-E9WvM4)

- **[creator]** GMTK (tutorials for complex games): speed up the feedback cycle so players see consequences of choices themselves; advisor characters can recommend/warn instead of forcing. **[visual-verified]** Frames checked: Total War: Troy's UI that expands as you play (progressive disclosure, ~5:55), and Total War: Three Kingdoms' opening choice "I am new to Total War / I have played Total War before" (~19:26) - the game adapts how much advice it gives based on the player's answer. Worth copying: ask once, then tune onboarding depth.
- **[creator]** Leverage what players already know - spikes hurt, ice is slippery, bucket-on-head zombie is tougher than cone-head; copy everyday app conventions (Tinder swipes, map icons, red=bad/green=good, funnel=filter) instead of inventing UI language.
- **[creator]** Don't assume genre literacy: Total War: Troy's hourglass "end turn" button read as "loading" to new players (one tester spent 40 minutes stuck on turn 1) - swapped for an arrow before launch. **Playtest your tutorial with fresh players, a lot.**
- **[creator]** Egoraptor (Mega Man X Sequelitis): teach through play, not cutscenes - the X intro stage communicates threat, goals, and mechanics with zero text, and makes you *feel* the fantasy (helpless vs Vile now, destined to surpass Zero later) instead of telling it. Keep tight legacy controls ("why fix what isn't broken") and let movement abilities reshape level design rather than the reverse. Note: SOP's owner already rejected a wall-run ability - this video informs teaching-by-level-design, not movement proposals. **[access gap]** Visual study blocked: the video is age-gated on YouTube and the research browser session is signed out, so frames could not be inspected; the lessons here are transcript-only.
- **[creator]** Front-page solo dev (4-ge-E9WvM4): CCU crashed to ~zero when ads stopped; the win condition was *not quitting* - daily improvements (bug fixes, content, features), player feedback, metrics and revenue work, until organic growth compounded. "Game development is a marathon, not a sprint."

## Launch is the start of measurement, not the finish line

- **[creator]** (RIWPfMJyVhQ) Ads seeded ~50 CCU with bad metrics and an insulting dislike ratio; daily improvements continued; two more small ad campaigns; then he turned ads off and organic metrics climbed week over week to 5-7k CCU. Early ad traffic always looks worse - those players don't know the game.
- **[creator]** (9GgAGcTZr_Q) After launch read the funnel: clicks (icon/title problem), joins (thumbnail/description problem), session length (first-minute problem), D1 return (progression/social problem). "If your game has no moment worth showing in a clip, fix the game before promoting it." Update small and regular; pivot on evidence, not randomly.
- **[creator]** (SjSWCIGN5PM) His launch recipe: 10-20 ad credits/day testing different icons, pick the CTR winner, then 30-50/day; if stats are good the algorithm takes over - watch "plays per source" for home-recommendation traffic trending up, then stop ads.
- **[creator]** (SjSWCIGN5PM) Fill out the experience questionnaire - without it the game is recommended only to 13+.
- **SOP note:** all launch actions (visibility, ads, icon, questionnaire, passes, prices) are the owner's alone, and SOP stays private until he says. These are filed for when he asks.
