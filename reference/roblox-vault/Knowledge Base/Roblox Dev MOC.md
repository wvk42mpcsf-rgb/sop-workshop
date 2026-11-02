---
tags: [roblox-dev, knowledge-base, moc]
type: moc
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
created: 2026-10-22
updated: 2026-10-22
review_by: 2026-10-29
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
---
# Roblox Dev MOC

> Map of the Roblox game development and Luau Knowledge Base, built 2026-10-22 by obsidian pro from Roblox's own docs first. **Child safety and monetization policy come first.** Agents start with [[Agent Brief - Roblox Dev]].

Serves [[Agents/Roblox Dev]] and [[Agents/Codex Roblox Developer]]. Older team notes: [[Roblox/Game Quality Playbook]] · [[Roblox/Roblox Toolkit]] · [[Roblox/Battlegrounds/Starshard Battlegrounds/Starshard Battlegrounds]] · [[Roblox/Battlegrounds/Starshard Battlegrounds/How-To - Create Robux Passes]] · [[Roblox/Haunted Mall]]. Run report: [[_meta/Run Reports/2026-10-22 Run Report - Roblox Dev]].

## Dashboard
![[Dashboards/Roblox Dev KB.base]]

## Child safety and content maturity (read first)
- [[Roblox Kids and Select accounts split players into three audiences]] — concept, high
- [[Reaching under-16 players requires verification, a full questionnaire and a fee or subscription]] — playbook, high
- [[Kids and Select evaluation needs 250 highly engaged plays in 60 days]] — concept, high
- [[Kids and Select publishing fee refund rules disagree between two docs]] — question, medium
- [[Content maturity labels decide which account tiers see a game]] — regulation, high
- [[Content maturity violence, blood and fear thresholds]] — regulation, high
- [[Social hangouts, free-form creation and sensitive issues are 16+ only]] — regulation, high
- [[Games without full questionnaire answers default to Content May Vary or are blocked]] — regulation, high
- [[Misstating the maturity questionnaire leads to moderation]] — regulation, high
- [[Generative AI features must be declared in the questionnaire]] — regulation, medium
- [[Restricted 18+ content needs ID-verified players and is blocked in some countries]] — regulation, high
- [[Old Roblox docs still describe 13+ and 17+ age guidelines]] — concept, high
- [[Roblox age checks and age groups since January 2026]] — regulation, high
- [[Trusted Friends rules for chat between users]] — regulation, high
- [[Parental controls creators must respect]] — regulation, high
- [[Social media links show only to age-checked 16+ users]] — regulation, high
- [[Age checks reshaped Roblox chat and growth in 2026]] — case, high
- [[Kid-safe publishing checklist for a Roblox game]] — playbook, high

## Monetization rules and patterns
- [[Passes are for one-time perks and developer products for repeat purchases]] — concept, high
- [[ProcessReceipt must be idempotent and survive retries]] — playbook, high
- [[BindReceiptHandler is the newer way to handle purchases]] — tool, high
- [[Cross-game pass and product sales ended in May 2026]] — regulation, high
- [[Robux transfers replace cross-game sales]] — concept, high
- [[Regional pricing is on by default for passes]] — regulation, high
- [[Roblox Plus discounts are paid by Roblox, not creators]] — concept, high
- [[Show prices from Roblox instead of hard-coding them]] — playbook, high
- [[Price optimization needs about 60,000 transactions a month]] — tool, high
- [[Subscription rules for Roblox games]] — regulation, high
- [[Private servers rules and the price-change trap]] — regulation, high
- [[Paid access games charge 25 to 1,000 Robux with escrow]] — regulation, high
- [[Paid random items must show odds before purchase]] — regulation, high
- [[Luck boosts and pity systems count as paid random items]] — regulation, high
- [[PolicyService checks gate random items, trading and ads]] — tool, high
- [[Rewarded video ads rules]] — regulation, high
- [[Immersive ads pay per qualifying view or teleport]] — concept, high
- [[Advertising standards ban third-party ad calls]] — regulation, high
- [[Thumbnails can't carry prices, ads or claims]] — regulation, high
- [[Common Roblox monetization mistakes]] — playbook, high

## Economics, payouts and discovery
- [[DevEx pays 0.0038 dollars per Earned Robux since September 2025]] — benchmark, high
- [[The US 18+ DevEx rate needs R15 or custom human-form avatars]] — regulation, high
- [[Creators share 70 percent of Robux spent on their items]] — benchmark, medium
- [[Creator Rewards Daily Engagement pays 5 Robux per active spender]] — concept, high
- [[Creator Rewards Audience Expansion pays only for Share Link arrivals]] — concept, high
- [[Creator Rewards first-three-games rule is ambiguous]] — question, medium
- [[Roblox paid creators about 1.5 billion dollars through DevEx in 2025]] — benchmark, medium
- [[Roblox Q2 2026 results in numbers]] — benchmark, high
- [[Ads Manager cost per play benchmarks November 2025]] — benchmark, high
- [[Ads Manager rules for buying ads and converting Robux to ad credits]] — regulation, high
- [[Recommended for You ranks games by play-through, bounce, return days and playtime]] — concept, high
- [[Only organic Recommended for You players count toward ranking]] — concept, high
- [[Recommended for You looks at 28 days of data since April 2026]] — concept, high
- [[A custom thumbnail is required for Recommended for You]] — regulation, high
- [[Thumbnail personalization lifted play-through rate 8.5 percent]] — benchmark, high
- [[In-game experiments run 14 to 60 days]] — tool, high
- [[Retention and analytics basics for Roblox games]] — concept, high

## Engine, data, security, tooling and law
### Engine, data and security
- [[Data store limits and budgets in October 2026]] — benchmark, high
- [[Player data needs session locking to stop item duplication]] — playbook, high
- [[MemoryStore limits for matchmaking and leaderboards]] — benchmark, high
- [[MessagingService limits for cross-server messages]] — benchmark, high
- [[Never trust the client and validate every remote]] — playbook, high
- [[Rate-limit every client-triggered remote]] — playbook, high
- [[Client network ownership is an exploit risk]] — concept, high
- [[Server-side exploit detection should be proportional and reversible]] — playbook, high
- [[Parallel Luau uses Actors and serial write phases]] — tool, high
- [[Luau new type solver is the default for non-strict scripts]] — tool, high
- [[Server memory budget is 6.25 GiB plus 100 MiB per player]] — benchmark, high
- [[Roblox open-source tool versions October 2026]] — benchmark, high
### Law and regulation
- [[Many US states and counties are suing Roblox over child safety]] — case, high
- [[Alabama settlement is the template for Roblox child-safety commitments]] — case, high
- [[Arizona Attorney General is investigating Roblox]] — case, high
- [[Roblox federal child-safety cases are consolidated in MDL 3166]] — case, medium
- [[KOSA and the KIDS Act status in October 2026]] — regulation, high
- [[Amended COPPA Rule compliance date passed in April 2026]] — regulation, medium
- [[What the 2026 lawsuits mean for Roblox creators]] — playbook, medium
### Reference, cases and debates
- [[Roblox development glossary]] — glossary, high
- [[Case - the 2025 viral games boom faded in 2026]] — case, medium
- [[Debate - does the Kids and Select gate shut out small creators]] — debate, medium
- [[Debate - did the 2025 Ads Manager changes help small creators]] — debate, low
- [[Audit of existing Roblox notes October 2026]] — meta, high
- [[Starshard Battlegrounds policy and child-safety check October 2026]] — case, high
### Fear content
- [[Jump scares and heartbeat sounds count as mild fear]] — regulation, high

## Battlegrounds animation and VFX (added 2026-10-22)
For Starshard's daytime wrecked-city art pass. Genre patterns, official Roblox techniques and licensing rules; Jarvis is cataloguing specific Creator Store packs separately. Starshard links: [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/KB Links - Animation and VFX]].
### Genre patterns and hit feel
- [[Battlegrounds games share one combat grammar from M1 combos to awakenings]] — concept, medium
- [[Hit feel comes from impact markers, hit-stop, flashes and shake]] — playbook, medium
- [[Knockback uses impulses and ragdolls can use AvatarJointUpgrade]] — tool, medium
### Animation tooling
- [[Animation priority and weight decide which move wins per joint]] — tool, high
- [[Play player animations on the owning client and reuse tracks]] — tool, high
- [[Marketplace Animation Packs change locomotion, not combat moves]] — concept, high
### VFX, lighting and performance
- [[ParticleEmitter limits - 400 particles per second, 100 on mobile]] — benchmark, high
- [[Beams and Trails between Attachments make slashes, beams and speed lines]] — tool, high
- [[Highlight is capped at 255 per client and costs most on mobile]] — benchmark, high
- [[Future lighting is now LightingStyle Realistic]] — tool, high
- [[Daytime wrecked-city lighting recipe with Atmosphere, Clouds and post-processing]] — playbook, medium
- [[Mobile budget for VFX-heavy combat]] — benchmark, high
### Licensing and ownership (read before importing anything)
- [[Animations are Restricted assets that each game must be granted]] — regulation, high
- [[Creator Store assets are licensed for Roblox use only and animations are not listed there]] — regulation, high
- [[Copying other games or TikTok clips is infringement even with credit]] — regulation, high

## Sources
All source notes live in `Roblox/Knowledge Base/Sources/` and are listed in the dashboard's Sources view.

Home: [[Home]] · Brief: [[Agent Brief - Roblox Dev]]

## TikTok research (AI coding)
- [[Roblox/Research/TikTok Research Index]]: every Roblox AI-coding TikTok breakdown
- [[Prompts/Roblox/Roblox AI Coding Playbook v2]]
