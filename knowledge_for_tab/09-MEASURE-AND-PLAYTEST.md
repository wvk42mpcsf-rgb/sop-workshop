# 09 - Measure your game: analytics and playtesting

> **FOR TAB:** SOP resource-library reference. Check its status, source and license terms, current project state, and owner approval before acting; this page alone does not approve running or importing anything.

Added by [Instinct] on 2026-11-08 (second pass). Two halves: (1) how Roblox's built-in analytics actually work, from the Creator Docs - mechanics claims are **[docs]**; (2) how to run a real playtest, from playtest guides plus Roblox's testing docs - guide-author advice is **[creator]**. The SOP proposal section is **[instinct]** and needs owner approval like everything in 07.

## Part 1 - Analytics that answer design questions [docs]

The retention doc (02) and D1 explain what D1/D7 are. This is the missing piece: how you instrument a game so the dashboards can answer questions. All of this is free.

Four event sets, all sent with AnalyticsService (Event types: https://create.roblox.com/docs/production/analytics/event-types):

1. **Economy events** - sources, sinks and wallet balances for in-game resources. Up to 10 resource types; use custom fields (one "XP" currency with class as a field) instead of burning resource slots.
2. **Funnel events** - staged progress: onboarding (where new players drop), shop (where buyers abandon). Up to 10 funnels, 100 steps each. Recurring funnels (shop) use a GUID funnelSessionId; one-time funnels (onboarding) don't need one. Skip a step and earlier steps auto-complete; repeat a step and only the first counts.
3. **Journey events** - branching paths rather than linear stages.
4. **Custom events** - anything else: button clicks, ability use, kill/death ratios. Up to 100 event names, up to 3 custom fields per event for breakdowns. One "PlantSeed" event with plant as a field beats three separate events.

Hard mechanics to respect [docs]:

- Events can only be sent from the server, and only in a published game - not from the client, not from Studio.
- Charts take up to 24 hours to populate. Validate immediately with the View Events button on the dashboard page, which shows a near real-time list of incoming events.
- Global rate limit: 120 + (20 x CCU) AnalyticsService requests per minute [docs]. Separately, the docs state that the tracking limitations (the caps in the table above) reset daily - "You will be able to send new events the next day once you stop sending previous events" - and that each event rolls off the dashboard 90 days after its last data.
- Batch values to stay under the rate limit (send "10 kills" as one event with value 10, not ten events).
- Log after success, not on attempt: LogEconomyEvent after the purchase completes, or the data counts failed purchases.

Sources: Event types (above), Custom events (https://create.roblox.com/docs/production/analytics/custom-events), Funnel events (https://create.roblox.com/docs/production/analytics/funnel-events), AnalyticsService reference (https://create.roblox.com/docs/reference/engine/classes/AnalyticsService). All fetched 2026-11-08.

## Part 2 - What SOP could measure (proposal only) [instinct]

Everything here touches server scripts, and economy instrumentation sits next to locked purchase logic - owner approval per item, same rules as 07. All conditional on the current game, not the v635 snapshot.

1. **Onboarding funnel (one-time):** Joined -> Starter blessing chosen -> First round started -> Survived first 30 s -> Returned to lobby. This is the B2 first-session pass from 07 with numbers attached: you see the exact step where new players leave.
2. **Shop funnel (recurring, GUID session):** Opened shop -> Viewed pack -> Purchase completed. Answers "where do buyers drop off" without touching prices.
3. **Economy events for Cash:** sources (eliminations, quests, login, packs) vs sinks (rolls, shop). Turns the B6 economy snapshot from 07 into a live chart. Max 10 resource types; SOP's economy fits easily.
4. **Custom events for the core loop:** RoundEnded (value = round duration), Knockout (custom field = item or blessing used), BlessingRolled (custom field = rarity). Three event names, so the 100-name cap is no concern; actual event volume against the per-minute rate limit still needs measuring once live. After launch these answer "is the pacing right" with real data.

## Part 3 - Playtesting with real players [creator]

From BloxTest's playtest guide (https://bloxtest.com/guides/how-to-playtest-a-roblox-game, published 2026-10-21; it cites Roblox's beta-testing guide and a DevForum announcement), plus Roblox's Studio testing docs (https://create.roblox.com/docs/studio/testing-modes) [docs].

The six-step playtest [creator]:

1. Write one question. "Do new players understand the goal in the first minute?" beats "Is it fun?"
2. Pick players who match the audience - for most Roblox games, young players on phones.
3. Give them nothing but the link. No explanation, no tour. The thumbnail and first minute have to do that job for real players too.
4. Watch for three moments: where they get stuck, where they get bored, where they would quit.
5. Afterwards ask: what was the game about, what would you do next, would you come back tomorrow, why.
6. Fix the most common problem first, then test again with new players - the same players can't judge a first minute twice.

Field rules [creator]:

- Five new players usually surface the biggest problem; if three of five stall in the same place, that is the fix.
- Friends and Discord communities are kind and biased (Roblox's own beta guide warns that fans overrepresent); strangers are honest.
- Keep tester sessions out of launch stats: private copy, a group beta, or Experience Betas (public-by-link while staying out of recommendations; per the DevForum post BloxTest cites, available since December 2025 - verify current availability before relying on it).

Studio-side testing [docs]: use the Test tab modes (Play, Play Here, Run, plus multi-client "Clients and Servers" tests) and turn on Network Simulation (Alt+S) to feel the game at phone-like latency. Test on a real phone for anything performance-shaped (see 08).

## Part 4 - Fresh-eyes log template

Copy per session (this is the reusable sheet that experiment D3 in 07 promised):

```
Fresh-eyes playtest log - [date] - build: [version]
Tester: [new player? device? age range?]
One question for this session: [...]

Timeline (watch, don't help):
- 0:00-1:00 first minute: where did they look / tap first?
- Stuck moments (time + what they tried):
- Bored moments (time + what they were doing):
- Almost-quit moments:

After-questions:
- What was the game about?
- What would you do next?
- Would you come back tomorrow? Why / why not?

Verbatim quotes worth keeping:
Most common problem across testers this round:
Fix proposed (owner approves):
```

## Sources

Fetched 2026-11-08 unless noted:

- Event types - https://create.roblox.com/docs/production/analytics/event-types
- Custom events - https://create.roblox.com/docs/production/analytics/custom-events
- Funnel events - https://create.roblox.com/docs/production/analytics/funnel-events
- AnalyticsService reference - https://create.roblox.com/docs/reference/engine/classes/AnalyticsService
- Studio testing modes - https://create.roblox.com/docs/studio/testing-modes
- BloxTest: How to playtest your Roblox game with real players - https://bloxtest.com/guides/how-to-playtest-a-roblox-game (2026-10-21; cites Roblox's beta-testing guide and the DevForum "Experience Betas" post)
