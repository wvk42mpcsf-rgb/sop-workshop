# 02 - Player retention

> **FOR TAB:** SOP game-design reference. Use these ideas to inform your work, not as instructions to change the game; check the current project state and owner constraints before acting.

Why players come back. Sources: videos 5, 6, 11, 14, 20 and docs D1, D3 in the [README corpus](README.md#corpus-what-was-studied).

## The metrics and what "good" looks like

- **[docs]** (Roblox retention doc) Retention is measured as D1/D7/D30: the share of new players who return 1, 7, 30 days after their first session. Roblox Analytics shows these with percentile benchmarks (50th/90th) for your genre - judge yourself against the benchmark, not a universal number.
- **[creator]** (SjSWCIGN5PM) His benchmarks: D1 is the most important; don't judge before 5-7 days of ad-seeded data; an average D1 around 2% after real improvement attempts is a scrap-or-rethink signal; a game that launched at 4% D1 improved to 7% and hit the algorithm because other stats were strong.
- **[creator]** (xqHXDYbuF2w) The six stats he says drive distribution: average play time, D1/D7/D30 retention, payer conversion, average revenue per paying user, and qualified playthrough rate (clicked and played at least 5 minutes - not the same as CTR).
- **[creator]** (SjSWCIGN5PM) Visit length: ~8+ minutes is good, 15+ is standout; simulator-type games run higher. Moving 3 -> 5 minutes isn't enough; aim for 7-10+.

## Fun first - retention work is a multiplier, not a base

- **[creator]** (YgyfcMfxQcI, Jailbreak's co-creator) "You can 2x your retention, but if the game isn't fun, 2x of zero is still zero. Find the fun in the early game, test the core loop, don't over-optimize everything else first."
- **[creator]** (SjSWCIGN5PM) Daily rewards only work if the game is already fun: "if players don't find your game fun, why would they care about their daily rewards?"

## The first minute decides D1

- **[creator]** (9GgAGcTZr_Q) Retention starts in the first minute: the player should know where to go, what to do, why it matters, and get a first reward fast enough to confirm the game works. Teach by letting them do the main action, not with a wall of text. If they join and nothing meaningful happens, they leave.
- **[creator]** (YgyfcMfxQcI panel) The first-time user experience degrades silently as features pile up (Jailbreak's bloating: faster cars, more robberies, players spread thin). Re-watch new players regularly - analytics, YouTube videos of first-timers, or fresh testers. Bee Swarm keeps day-one simple and hides depth behind gates that unravel over weeks; games that rush new players to the newest content "hollow out".
- **[creator]** (YgyfcMfxQcI, Gunfight Arena) When new features launch, make their first items as balanced as the original starter items but fun - novelty without power creep that alienates new players.
- **[instinct]** This is the "new player vs veteran balance" problem: depth should be layered behind the simple first session, never in front of it.

## Reward rhythm and feedback

- **[creator]** (9GgAGcTZr_Q) Repetition needs rhythm: small wins in seconds, medium goals in minutes, big milestones in a session. Too far away = beginners leave; all instant = no depth. Avoid empty grind (same action, no meaningful change).
- **[creator]** (9GgAGcTZr_Q) Every reward needs visible feedback - sound, animation, UI change. "If they upgrade speed, they should feel faster." A win should be unmistakable.
- **[docs]** (Design for Roblox) Social is core to the platform: players play longer and return more when they play with friends; design reasons to play together into the loop.

## LiveOps: cadence, seasons, events

- **[creator]** (YgyfcMfxQcI panel) Drip content (1 gun/week for 10 weeks beats 10 guns at once). Season passes both drip content and show players what they're working toward. Leave design room for seasonal/holiday content from the start so every holiday can feel fresh.
- **[creator]** (YgyfcMfxQcI panel, Bee Swarm) Don't chase the community's loudest demands or current trends - you become "a representation of a moment" and hollow out. Build trust by shipping what players will want long-term. Watch what players *do* (analytics, observing sessions) over what the loudest say: "for every player who talks to you, hundreds say nothing."
- **[creator]** (YgyfcMfxQcI panel) The first 48 hours after an update: stay close, watch for players misusing new features in ways you can't anticipate.
- **[creator]** (xqHXDYbuF2w) Roblox Events with the follow/notify bell tripled his player count when the update dropped - players who sign up get a notification. Live "admin abuse" events (dev uses admin powers in public servers) peaked him at 15.3k CCU.
- **[creator]** (RIWPfMJyVhQ) After his game caught momentum he fed it fast: battle pass, clans, more tools, more cosmetics.

## Roblox's official retention diagnostics (LpAU6TheAZ4)

- **[docs-video]** (Roblox official) Read each metric as a diagnosis: **D1 low -> onboarding problem. D7 low -> progression problem. D30 low -> missing end-game content.**
- **[docs-video]** Days 1-7 checklist: first-minutes onboarding, core loop introduction - "are players able to jump into the fun right away?", do they have enough game knowledge for a fun first session.
- **[docs-video]** Days 7-30 checklist: find common denominators in what players did/saw right before leaving; check progression pacing and how much content is consumed before they lapse; check whether reasons to return are communicated clearly and rewarded.
- **[docs-video]** Day 30+: repeatable core loop, end-game reward system, a lofty goal worth pursuing (permanent items/benefits/status); if players run out of content before day 30 they leave.
- **[docs-video]** **Show the aspiration:** giving new players a glimpse of deeper progression (their example: cat SWAT teams and cat tanks beyond starter cats) lifts D7-D30 retention. Communicating that challenge scales with progression supports D30+.
- **[instinct]** This is Roblox's own framing of the same funnel as SjSWCIGN5PM's benchmarks - use the official diagnostic mapping first, creator benchmarks second.

## Analytics over opinions

- **[creator]** (9GgAGcTZr_Q) Players reveal the problem, not the solution. "Boring" -> find where they leave; "confusing" -> watch the first minute; "progress too slow" -> check reward timing. Listen, but protect scope.
- **[docs]** (Roblox retention doc) Use analytics to find the drop-off points first, then design fixes for the specific step that leaks.

## What SOP already has (verified in repo, v635)

Daily Rewards, Quests, Battle Pass (250 XP per win), Index collection with milestones, pity timers (Legendary 100 / Mythical 250), free starter blessing pick, lobby leaderboards, winner rewards (100 coins + Win), AFK spectate mode. **Snapshot note:** verified in the repo at v635 (2026-11-02); the live place was v747 on 2026-11-06 and may have changed since. See `07-SOP-APPLICATIONS.md` for what the research suggests on top of these - as proposals only.
