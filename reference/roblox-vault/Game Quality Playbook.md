---
tags: [roblox, playbook, game-design, monetization]
updated: 2026-10-20
---
# Roblox Game Quality Playbook

How to make Roblox games that players love and that earn fairly.
Researched Oct 20, 2026. Sources are listed at the bottom.
Labels: **[Doc]** = official Roblox documentation, **[Forum]** = Roblox DevForum (staff or developers), **[3P]** = third-party data. Treat 3P numbers as directional.

## House rules (Owner)
- Kid-safe and wholesome: spooky, never gory or occult.
- Fair monetization: no paid random items, no pressure or urgency wording.
- Original assets and code only.
- Follow Roblox ToS.
- Never publish or spend money without Owner's approval.

## Top 10 takeaways
1. **Retention is the algorithm.** It ranks play-through rate, early bounce (<60s / 61–180s), play days per user and playtime first; co-play days and *spend days* come next.
2. **Fun in 60 seconds.** No tutorial walls; teach in context; hand out starter items. Track it with onboarding funnel events.
3. **Mobile first (about 83% of users).** Thumb-sized buttons, gamepad support, scaled UI, and high FPS on cheap phones.
4. **A built-in rhythm** (day/night, timers, countdowns) plus a long goal (13 nights) creates "one more."
5. **Co-op you can clip** (rescues, scares, laughs) plus a one-tap invite. Co-play days are a ranking signal.
6. **Weekly or fortnightly live-ops on a public schedule**, with a ritual (update gift or Update Party). Big updates every 2–3 months.
7. **Depth beats novelty.** Plan around the day-3 dominant strategy; events add constraints, not just loot.
8. **Fair money lasts.** Cosmetics, side-grade characters, revives capped per run, dynamic prices around 25–399 Robux. Never sell the removal of friction you added; never sell paid random items.
9. **Creator Rewards pay for sessions of 10+ minutes and being played first each day.** Daily reasons to return earn Robux directly.
10. **Packaging matters.** Custom icon, 3–5 distinct accurate thumbnails (+8–12% qualified play-through rate), a trailer, and fresh thumbnails with each update.

## 1. What the algorithm rewards (discovery)
Roblox's Discovery doc ranks the Recommended-for-You sort using these signals [Doc: Discovery]:
- **Most important:**
  - **Play-through rate**: impressions that turn into plays.
  - **First-play bounce rate**: players leaving in under 60 seconds, or within 61–180 seconds. This is a negative signal.
  - **Play days per user**: averaged over days 1, 2–7 and 8–28.
  - **Playtime per user**: capped at 60 minutes per user per day.
- **Important:**
  - **Intentional co-play days**: friends joining, invites, private servers.
  - Qualified play sessions.
  - **Spend days per user**: the number of separate days players spend, which is not the same as total spend.
  - Robux spent per user.
- **Required:** a custom thumbnail, or the game gets no Home recommendations.
- Metadata must be accurate. Put your own spin on trends; don't make clones.
- **Takeaway:** the system optimizes for long-term retention plus playing with friends. Revenue matters, but as *spend days* (frequent, small, fair purchases) as well as amount.

## 2. Onboarding: the first 60 seconds
- Get players into the fun right away and avoid long tutorials [Doc: Engagement]:
  - Teach in context with short pop-ups.
  - Hand out starter items or currency.
  - Remove social barriers.
- Use the **New User First Session Retention** chart to see the share of new users still playing after X minutes [Forum: first-session retention].
  - A DevForum reply recommends getting over 50% of new players past 3 minutes [Forum: low mobile session].
- Use `AnalyticsService:LogOnboardingFunnelStepEvent` to find the biggest drop-off [Doc: Funnel events].
  - Events only fire from the **server**, and only in **published** games.
- Test tutorial variants with Experiments (A/B testing) [Doc: Onboarding].
- **Rule:** in the first 10 seconds, the player should know what to do and *move*. Within 60 seconds they should hit the core thrill (for horror: the first scare). Within 3 minutes they should earn the first reward.

## 3. Core loop and progression
- **D1** comes from onboarding, the core loop and performance.
- **D7** comes from clear short-term and long-term goals, variety and balanced progression.
- **D30** comes from end-game content, regular updates and social systems (parties, PvP, trading, guilds) [Doc: Retention].
- Benchmarks show the 50th–90th percentile range for games similar to yours. For example, a D1 range of 12.4%–24.1% means the top 10% of similar games are above 24% [Forum: Similar Experience Benchmarks].
  - One shooter-game developer reported about 7% D1 and treated it as low [Forum: low mobile session].
- **Targets for us:** D1 ≥ 15%, D7 ≥ 5%, average session ≥ 15 minutes. Top games run about 10–28 minutes per session (rblxdb snapshot, Oct 2026). Always compare against our own genre's benchmark first.

## 4. Social and co-op hooks (virality)
- Co-play days are a ranking signal, so give players a reason to bring friends:
  - Co-op objectives
  - Revives
  - Shared rewards
  - An invite button
- `SocialService:CanSendGameInviteAsync` and then `PromptGameInvite` (wrap both in `pcall`) [Doc: SocialService].
- Party size bonuses, purely cosmetic, are a fair nudge.

## 5. Reasons to return daily and weekly
- Daily login streak (earned currency only), daily and weekly quests, rotating cosmetic shop at **fixed** prices, weekly challenge modifiers.
- No pressure wording. Use "View Item / See Price / Open Shop", never "LAST CHANCE / BUY NOW" [Doc: Promoting to younger audiences].

## 6. Live-ops cadence
- Small updates every **2–4 weeks**, big feature updates every **2–3 months** [Doc: Retention].
- With every major update, test new thumbnails [Doc: Thumbnails].

## 7. Mobile-first UX
- About **83% of Roblox users are on mobile**, 14% on desktop and 3% on console, by sign-up platform at end of 2025 [3P: Statista, from Roblox's 10-K].
- Mobile sessions are shorter and FPS is lower; poor performance hurts session time [Forum: low mobile session].
- Rules:
  - Buttons at least 44px, reachable with the thumb.
  - Bind actions with `ContextActionService` so they get mobile buttons and gamepad bindings automatically.
  - Scale UI with `UIScale` and the safe area.
  - Use less text; use icons.

## 8. Performance
- Enable StreamingEnabled.
- No per-frame server loops; use events or ~0.25–1 Hz loops.
- Limit parts and lights; anchor static geometry.
- Turn off `CastShadow` on small parts.
- Pool effects.
- Check the analytics Performance page by device.

## 9. Thumbnails, icons and titles
- Thumbnails: 16:9, 1920×1080, under 3 MB.
- Thumbnail personalization rotates 2–5 active thumbnails.
  - It raised qualified play-through rate by about **+8.5% on average** in testing, with some games seeing +50% [Doc: Thumbnails].
  - A later staff post put it at **+12% on average**, with highs around +56% [Forum: 5 tips].
- Don't restart thumbnail tests within 7 days. Make each thumbnail distinct (characters, environments, motivations). No clickbait.
- Icon: square, readable at small sizes, clearly shows the genre and tone [Doc: Icons].
- Title: clear genre plus hook. Use event tags like [🎃] or [UPD] only when true.

## 10. Revenue: fair models
- **Passes** are one-time purchases; **developer products** can be bought repeatedly and need a correct `ProcessReceipt` [Doc: Developer Products].
- List them in the store so they can sell outside the game too.
- **Show prices dynamically** with `GetProductInfo(...).PriceInRobux`; don't hard-code them.
  - This is needed for Regional Pricing and Price Optimization.
  - Price Optimization needs about 60,000 transactions in 30 days to run [Doc: Price optimization].
- Pass prices on the market [3P: Bloxism, 1,516 passes]:
  - The common range is 99–449 Robux, with a median of 249 and a mode of 299.
  - **Our ladder:** a starter item at 25–49, characters and quality-of-life passes at 99–249, cosmetic bundles up to 399.
  - Judge by revenue per player, not conversion rate alone.
- **Creator Rewards** replaced Premium and Engagement-Based Payouts on Jul 24, 2025 [Doc: Creator Rewards; Doc: Engagement-based payouts deprecated]:
  - **Daily Engagement:** 5 Robux per Active Spender (someone who spent $9.99 or more in the last 60 days) who plays 10+ minutes, if ours is one of the first 3 games they launch that day.
  - **Audience Expansion:** 35% of the first $100 of Qualifying Purchases (in their first 60 days) from New or Reactivated users (away 60+ days) who join through the experience's **Share Link**, its **direct link**, or a **search for the exact experience name**, play it 10+ min that day as their first session, and the experience must average **100+ DAU for the 60 days** after. Needs an ID-verified account. (Rechecked against [Creator Rewards docs](https://create.roblox.com/docs/creator-rewards) on Oct 22, 2026, 10:20 PM local: search *does* count, so the audit's "Share Link only" is out of date; the 100+ DAU rule was missing here.)
  - Implication: **sessions of 10+ minutes and being a game people play first every day pay us directly.** Daily return hooks are worth Robux.
- **DevEx** rate is $0.0038 per Earned Robux ($114 per 30k). Purchases by ID-verified US players aged 18+ cash out at $0.0054 [Doc: DevEx].
- Paid random items require odds shown before purchase and `PolicyService` gating (Roblox policy). "No worthless outcomes" is our own house rule, not Roblox policy. **We simply don't sell them.**

## 11. Ads (only with Owner's approval to spend)
- Ads Manager cost-per-play benchmarks [Forum: Ads Manager updates]:
  - About $0.0073 for "Maximize Plays"
  - About $0.0187 for "Acquire New Users"
- Only buy traffic once D1 and session time are at or above benchmark [Doc: Analytics, step 1].

## 12. Case studies: why the breakouts won
Each entry covers the first session, loop, social hooks, update cadence, money, and what players praise or complain about. The game's own developers are the most reliable source; press and community sources are labeled.

### Grow a Garden (Splitting Point and partners; launched Mar 2025)
- **First session:** you get it instantly. A DevForum-adjacent interview with Jandel says Roblox has "no time for tutorials, no time for world building." Buy a seed, plant it, watch it grow. [GameDiscover]
- **Loop:** plant → harvest → sell → better seeds. **Plants grow while you're offline** (the icon literally says "Grows Offline"), so there's always a reason to come back and check. [GameDiscover]
- **Social:** a shared world that isn't competitive. Gardens sit side by side, players show them off, and there's trading.
- **Cadence:** Splitting Point's trademark is **weekly updates, every Saturday at 7am PT**, with a celebration gift for showing up. The game went from about 500–1,000 CCU to about 100k in two weeks once live-ops started, then peaked at 22M+ CCU. [GamesBeat; GameDiscover]
- **Money:** seeds, upgrades, pets and growth speed-ups for Robux. Reported May 2025 revenue was about $12M. [Ctech]
- **Complaints:** an off-platform real-money black market for rare pets and fruit (against Roblox rules), and bots. [Ctech]
- **Lessons:** a friendly, readable loop; time-based return hooks; weekly drops with a fixed schedule; "product first, not investors" (Jandel). Its ad spend was reportedly only **$40** (Pody interview).

### 99 Nights in the Forest (Grandma's Favourite Games; launched Jun 2025)
- **Loop:** daytime gather, craft and fortify; nighttime survive escalating threats; a 99-night goal; classes and badges. The countdown creates "just one more night." [LinkedIn analysis; PC Gamer]
- **Social:** co-op fear plus humor, and "friendslop" moments built for clips. Its own developers say there's enough downtime in the build phase to socialize. [PC Gamer]
- **Tech:** push as much as possible to the client for snappy feel, and let the server verify and roll back. [DevForum spotlight]
- **Cadence:** a strict weekly schedule plus a 45-minute "**Update Party**" sandbox before each update, where the developers hang out with players, give out items and find bugs. After a two-week break the game *stayed at #3 by DAU*, because it has enough depth. [DevForum spotlight; PC Gamer]
- **Scale:** built in a 3-month sprint, with a 14M CCU peak and 29.5B visits by Sep 2026. [DevForum; PCGamesN]
- **Developer advice:** "Keep scope small and work quickly… follow the fun… playtest, playtest, playtest."
- **Relevance to us:** our Haunted Mall is the same day/night co-op shape. Copy the *principles*, not the content.

### DOORS (LSPLASH; launched Aug 2022)
- **Hook:** one life, about 100 randomized doors, monsters each with one readable rule to learn. Massively streamable; YouTubers couldn't handle it. [PCGamesN archive]
- **Money:** **Revives** cost about 145 Robux for a 5-pack in the lobby, or 40 Robux on the death screen, *one per run*. Revives also come free from achievements, codes and daily streaks. "Knobs" are earned in runs and can also be bought. [Official DOORS wiki]
- **Lesson:** a convenience purchase that is *capped per run* keeps things fair. Monster rules that are easy to read make good clips. Randomized layouts give replay value.

### Dandy's World (BlushCrunch / Qwelver; alpha Jun 2024)
- **Hook:** an original mascot cast. You play as a **Toon instead of your avatar**, a risk that paid off. 33 Toons and 33 "Twisted" counterparts. Co-op machine tasks while avoiding monsters. 19 handmade floors in random combinations. [DevForum spotlight]
- **Growth:** one promotional video, then word of mouth, friends and fan art. Peak 875k CCU during its first Easter event. [DevForum]
- **Complaints:** the core loop hasn't changed in about a year and events get more attention than gameplay [Reddit]. "Grind-or-pay" for Toons and debates about Toon power [PlayScout; community].
- **Lessons:** characters with personality drive fandom and fan art. **Paid characters must be side-grades, not power.** Keep adding new *objectives*, not just cosmetics.

### Adopt Me! (Uplift Games)
- **Approach:** a sustainable weekly content cadence; cater to **free players, who are the community's core and its biggest promoters**, while a minority pays [GamesIndustry.biz]. Trading and gifting are central to social life.
- **Metrics they watched:** average time in game, feedback score, DAU/MAU [GamesIndustry.biz].
- **Lesson:** don't burn the team out. Long life comes from consistency and community.

### Steal a Brainrot (BRAZILIAN SPYDER)
- **Hook:** a simple tycoon (buy meme characters that earn money per second) plus **stealing from other players' bases**. Videos of kids crying over being robbed went viral on TikTok and Instagram. [Polygon; YouTube analysis]
- **Complaints:** exploits kids' attachment to their stuff; encourages griefing; rebirth resets push spending; around 200 public cheat scripts. [Polygon; Kotaku; GameRant]
- **Trajectory:** peaked at 25.8M CCU in Oct 2025 and fell to about 90k–205k by Oct 2026 (third-party estimate). [Grey Journal]
- **Lesson:** loss-driven, meme-driven spikes are big and short. **We avoid that design.** Wholesome co-op lasts longer and fits our rules.

### Forsaken (asymmetric 1-vs-many horror)
- **Hook:** nostalgia for Roblox myths and classic maps, plus varied killer and survivor kits. Free to play with mostly cosmetic monetization. [Community sources: Reddit, Forsaken Hub, PlayScout; treat as directional]
- **Complaints:** newer Robux-only cosmetics and VIP/XP boosts, veteran players dominating, toxicity.
- **Lesson:** nostalgia plus clear roles are strong. Protect new players from veterans with matchmaking or a beginner lobby.

### Fisch (WoozyNate; launched Oct 2024)
- **Hook:** a skill-based fishing minigame inspired by Stardew Valley. Each fish has a "Resilience" stat. About 25 procedural mutations per fish. 7+ islands. **Multiple end goals** (collect, stats, competition). [DevForum spotlight]
- **Growth:** the trailer drove organic traction. The first seasonal event, FischFright, *added new challenges and lore, not just cosmetics*, and got the game onto the front page (about 470k CCU). [DevForum]
- **Monetization backlash:** after a studio partnership came "problem-solution" monetization: a long trek, then paid boots to skip it; ultra-rare fish that pushed players to buy luck boosts. Peak CCU dropped from about 500k to about 150k by Mar 2025. [GINX]
- **Lesson:** **never create friction just to sell its removal.** Events should change the gameplay.

### Postmortems: why games spike and die (Lofi Studios)
- Discovery rewards novelty; players then *optimize*, and a solved loop churns. "Borrowed attention buys you a hearing. Only systems earn you a habit." [Lofi]
- Fixes:
  - **Competing incentives:** two good options that can't both be maxed.
  - **Cross-system friction.**
  - Compare session 2 with session 6.
  - Before launch, write down the expected day-3 dominant strategy, then ask what in the build pushes against it.
  - Live events should add *temporary constraints* (new scarcity or risk), not just bonus rewards.

### Roblox's own iteration tooling
- **Experiments:** A/B tests on Config values over 14–60 days. They track D1, D7, playtime, ARPU, ARPPU, conversion and session time, with early-harm alerts in the first 24 hours. They need roughly **1,000+ DAU** to give useful results. [Doc: Experiments]
- Use **ConfigService** for tuning values so balance can change without republishing.

## 13. Patterns across the winners
1. **You understand it in 10 seconds** (Grow a Garden, Steal a Brainrot, DOORS). No lore walls.
2. **A rhythm built into the game** (day/night, plant timers, door count) creates "one more."
3. **Co-op or shared spaces built for clips and screenshots**: fear plus laughter, showing off, rescues.
4. **Weekly or fortnightly live-ops on a fixed, public schedule**, plus community rituals (Update Party, update gift).
5. **Characters and identity** (Toons, classes) drive fandom. Keep them side-grades.
6. **Fair money lasts; friction-for-sale backfires** (Fisch). Revives capped per run (DOORS) are fair; power-for-Robux causes backlash (Dandy's World, Forsaken).
7. **Depth survives the spike** (99 Nights held its DAU through a break; Steal a Brainrot fell about 99% from its peak).

## Sources for the case studies
- GamesBeat, Jandel interview: https://gamesbeat.com/janzen-madsen-interview/
- GameDiscoverCo on Grow a Garden: https://newsletter.gamediscover.co/p/what-grow-a-gardens-89-million-ccu
- Ctech on Grow a Garden revenue and black market: https://www.calcalistech.com/ctechnews/article/dj4lxef8r
- Pody (JP) Jandel interview ($40 ads): https://pody.jp/player/Jt8K86u2iptgyHICMjcy/rCgyVIkFaY9T30Qq030r
- DevForum, 99 Nights spotlight: https://devforum.roblox.com/t/creator-spotlight-the-story-behind-99-nights-in-the-forest/4036940
- PC Gamer, 99 Nights: https://www.pcgamer.com/games/survival-crafting/with-a-peak-player-count-of-14-2-million-99-nights-in-the-forest-has-an-audience-other-multiplayer-games-would-kill-for-to-find-these-behemoth-playerbases-you-need-to-be-on-a-platform-like-roblox/
- PCGamesN, 99 Nights interview: https://www.pcgamesn.com/roblox/99-nights-in-the-forest-interview
- LinkedIn loop analysis (99 Nights): https://www.linkedin.com/posts/cbennett01_a-kids-game-on-roblox-just-built-one-of-activity-7377053099435360256-Qugd
- DOORS revives (official wiki): https://doorsgame.wiki/wiki/Revives
- DOORS launch coverage (archive): https://web.archive.org/web/20221124195211/www.pcgamesn.com/roblox/doors-horror-game
- DevForum, Dandy's World spotlight: https://devforum.roblox.com/t/creator-spotlight-how-qwelver-dreamed-up-dandy%E2%80%99s-world/3639226
- PlayScout, Dandy's World review: https://www.playscouthq.com/games/dandys-world
- Reddit, Dandy's World loop complaints: https://www.reddit.com/r/DandysWorld_/comments/1q62z52/i_have_a_question_why_doesnt_the_developers_focus/
- GamesIndustry.biz, Adopt Me (Uplift): https://www.gamesindustry.biz/roblox-101-adopt-me-developers-tips-on-finding-success
- Polygon, Steal a Brainrot: https://www.polygon.com/616251/steal-a-brainrot-roblox-explainer-what-is/
- Grey Journal, Steal a Brainrot revenue and CCU: https://greyjournal.net/hustle/how-much-does-steal-a-brainrot-make/
- GameRant, Steal a Brainrot cheaters: https://gamerant.com/roblox-what-is-steal-a-brainrot-explained-gameplay-player-count-scripts/
- Forsaken (community): https://www.reddit.com/r/FORSAKENROBLOX/comments/1ivxp0j/how_did_forsaken_get_so_popular/ and https://www.playscouthq.com/games/forsaken
- DevForum, Fisch spotlight: https://devforum.roblox.com/t/creator-spotlight-woozynate-makes-a-splash-with-fisch/3269481
- GINX, Fisch monetization backlash: https://www.ginx.tv/en/fisch-dead-game
- Lofi Studios, spike and die: https://www.lofistudios.co/blog/why-roblox-games-spike-and-die-so-quickly
- Experiments doc: https://create.roblox.com/docs/en-us/production/experiments.md
- Ads cost per play / price-pass data: see the main sources list above

## Pre-launch checklist
- [ ] Onboarding funnel events (5–8 steps), and the first scare or thrill in under 60 seconds
- [ ] Mobile, gamepad and keyboard all playable; UI tested at phone size
- [ ] Invite button and co-op reason
- [ ] Daily reward and quests; fixed-price cosmetic shop; dynamic price display
- [ ] StreamingEnabled; device FPS checked in a test server
- [ ] Custom icon and 3–5 distinct thumbnails; accurate description
- [ ] Content Maturity questionnaire filled out accurately
- [ ] Plan for small updates every 2–4 weeks

## Sources (each one checked on Oct 20, 2026)
- Discovery: https://create.roblox.com/docs/en-us/discovery.md
- Retention: https://create.roblox.com/docs/en-us/production/analytics/retention.md
- Analytics overview: https://create.roblox.com/docs/production/analytics
- Analytics dashboard / benchmarks: https://create.roblox.com/docs/en-us/production/analytics/analytics-dashboard.md
- Similar experience benchmarks (DevForum): https://devforum.roblox.com/t/analytics-similar-experience-benchmarks-broader-access/2210285
- First-session retention (DevForum): https://devforum.roblox.com/t/analytics-new-user-first-session-retention-new-and-returning-users/2890832
- Engagement doc: https://github.com/Roblox/creator-docs/blob/main/content/en-us/production/analytics/engagement.md
- Onboarding: https://create.roblox.com/docs/en-us/production/game-design/onboarding.md
- Low mobile session time (DevForum): https://devforum.roblox.com/t/low-session-time-specifically-for-phone-and-tablet/3507382
- Funnel events: https://create.roblox.com/docs/production/analytics/funnel-events
- Custom events: https://create.roblox.com/docs/en-us/production/analytics/custom-events.md
- AnalyticsService: https://create.roblox.com/docs/reference/engine/classes/AnalyticsService.md
- SocialService: https://create.roblox.com/docs/reference/engine/classes/SocialService.md
- Thumbnails: https://create.roblox.com/docs/en-us/production/publishing/thumbnails.md
- Thumbnail tips (DevForum): https://devforum.roblox.com/t/5-tips-from-roblox-staff-to-get-the-most-out-of-thumbnail-personalization/3471689
- Icons: https://create.roblox.com/docs/en-us/production/publishing/experience-icons.md
- Creator Rewards: https://create.roblox.com/docs/en-us/creator-rewards.md
- Engagement-based payouts (deprecated): https://create.roblox.com/docs/production/monetization/engagement-based-payouts
- DevEx: https://create.roblox.com/docs/en-us/production/monetization/developer-exchange.md
- Price optimization: https://create.roblox.com/docs/production/monetization/price-optimization
- Developer products: https://create.roblox.com/docs/en-us/production/monetization/developer-products.md
- Paid random items: https://create.roblox.com/docs/en-us/production/monetization/paid-random-items.md
- Promoting to younger audiences: https://en.help.roblox.com/hc/en-us/articles/47965190783892-Promoting-Items-to-Younger-Audiences
- Ads Manager updates (DevForum): https://devforum.roblox.com/t/ads-manager-updates-home-search-combined-new-benchmarks-and-sunsetting-the-classic-flow/4084863
- Platform split (Statista): https://www.statista.com/statistics/1190919/roblox-games-users-global-distribution-platform/
- Pass price data (Bloxism): https://bloxism.com/blog/roblox-game-pass-prices
