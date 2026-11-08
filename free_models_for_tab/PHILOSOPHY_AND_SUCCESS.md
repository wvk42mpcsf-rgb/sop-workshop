# Why people choose a game, learn it and come back

> **FOR TAB:** Full-game case studies, checked 2026-11-08. Original analysis of existing game repositories plus author/outcome evidence. No source, art or game was copied into SOP, built or run. These GPL game repositories are **reading/link-only**, not additions to the earlier MIT source bundles. Current SOP applications are conditional and all existing locks remain in force.

## The useful answer

A successful game does not need to serve everyone. It needs a clear experience worth choosing, a fair route into that experience, and enough meaningful decisions for its intended players to keep learning. Shattered Pixel Dungeon is a useful example of protecting a demanding core while reducing interface friction. Mindustry is a useful example of connecting local actions to larger, understandable goals. Their source can explain **how some of those decisions are implemented**. It cannot prove why millions of people downloaded a game or isolate which feature caused success.

Do not turn this into "add daily rewards", "add more content" or "copy a popular game". First identify the experience SOP already promises and the decisions its current build lets players make.

## What counts as evidence of success?

| Evidence observed | What it supports | What it does not establish |
|---|---|---|
| Shattered developer's [2024 anniversary report](https://shatteredpixel.com/blog/ten-years-of-shattered-pixel-dungeon.html): roughly 5 million combined downloads and 150,000 combined sales across platforms | A dated, self-reported history of substantial reach and a paying audience | Current totals, unique/active players, retention, profit or the cause of growth |
| [Mindustry Steam listing](https://store.steampowered.com/app/1127400/Mindustry/), observed 2026-11-08: English reviews 94% positive of 9,892; recent reviews 97% positive of 304 | A sizeable reviewing audience and strong positive sentiment in those displayed categories | Total buyers/players, representative sentiment from everyone, current concurrent players or causal impact of a feature |
| Shattered [developer interview](https://minimap.net/magazine/Shattered-pixel-dungeon-dev-interview-en), 2025-06-20 | The developer's stated philosophy, constraints and interpretation of community response | Independent measurement that his explanation caused the sales/downloads |
| Pinned game source | Concrete data/control/UI structures that exist in that revision | Whether players liked them, whether the shipped build is identical, or whether SOP needs them |

Numbers are scoped to their source/date. Downloads, sales, reviews, return rate and concurrent players are different measures. This is not a revenue estimate. These are selected survivors, not a controlled comparison against failed games with similar features.

## Case 1: Shattered Pixel Dungeon protects challenge, removes needless work

### The player promise

The [official game page](https://shatteredpixel.com/shatteredpd/) presents a traditional roguelike with random levels, varied heroes/items and a hard-to-master challenge. In the interview, the developer says he wants the core traditional roguelike ideas, including real permadeath, to remain while becoming more accessible to players familiar with roguelites. He describes iteration from a rebalance mod, learning from players and making compromises so the work can actually ship.

This is a coherent philosophy: **make the difficult decision easier to understand and carry out, not necessarily easier to win**. That sentence is this study's interpretation, not a measured growth mechanism.

### One concrete implementation: preserve intent in the toolbar

Read the pinned [QuickSlot.java](https://github.com/00-Evan/shattered-pixel-dungeon/blob/57a4e06a4caf162446d1c28caa7983f0493fecf0/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/QuickSlot.java). The reviewed file keeps item references in bounded quickslots, excludes duplicate assignment of the same item and supports placeholders for exhausted stackable items. A matching replenished item can replace its placeholder. Placeholder placements are saved so the intended slot positions can be reconstructed.

Why study that instead of a flashy enemy? The interface is remembering a player's plan. Running out of a consumable does not have to mean forgetting where they wanted it. That can reduce repeated configuration without removing the tactical cost of using the consumable.

The current source has **six slots**, with a comment tying the cap to UI constraints. The [Toolbar layout](https://github.com/00-Evan/shattered-pixel-dungeon/blob/57a4e06a4caf162446d1c28caa7983f0493fecf0/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/ui/Toolbar.java), sampled around lines 480-550, chooses four/five/six visible slots based on UI camera width; an optional narrow-layout swapper uses two groups of three. This is not simply shrinking the same six buttons indefinitely.

The 2024 anniversary article describes an earlier move to four quickslots as a direct response to growing complexity and usable items. **Historical four-slot reasoning and the current six-slot implementation are different evidence, not a contradiction to erase.** The specific pixel thresholds belong to that game's UI units, not Roblox screen-size guidance.

### What Tab can learn without copying this UI

If current SOP players spend attention fighting controls rather than choosing how to survive, inspect the friction before adding another system. Does a depleted/temporarily unavailable item lose its place? Are disabled and absent states distinguishable? Does a narrow screen retain readable actions or merely smaller ones? Does a player understand why an action did not happen?

These are questions for current-build observation, not permission to alter the roll screen, item rules or input style. Do not port Pixel Dungeon's targeting/auto-aim or persistent inventory behavior into SOP. Preserve the player's intended arrangement only if it fits existing approved rules and owners.

### The counterweight: accessibility is not no consequences

The developer's stated identity still includes permadeath and learning. Convenience is serving that identity. In another game, remembering an item slot could be wrong because inventory is deliberately reset or because a temporary item should not imply ownership after a round.

A feature is not good because it reduces clicks. It is good when it removes work that is not part of the desired challenge, without hiding meaningful consequences.

## Case 2: Mindustry connects decisions into a larger reason to act

### The player promise

The [store description](https://store.steampowered.com/app/1127400/Mindustry/) ties supply chains to turret ammunition, production to building/units, defense to enemy waves and conquest to expansion/research. It also offers co-op, PvP, sandbox and community-made content. Those are advertised modes/features, not proof every player wants all of them.

The useful design interpretation is **causal connection**: producing a resource matters because it changes what can be defended, built or reached. A list of independent reward counters would not express the same promise.

### The source makes prerequisites a visible structure

Read [Objectives.java](https://github.com/Anuken/Mindustry/blob/1a22b880576d2f8f97550280f76bfdd0d0069543/core/src/mindustry/game/Objectives.java). Each objective has a completion predicate and a display representation. The sampled types distinguish researched/produced content, completing a sector, being on a sector and being on a planet. `SectorComplete` checks for a saved, captured sector with a base; it is not just "showed the win banner once".

Read [TechTree.java](https://github.com/Anuken/Mindustry/blob/1a22b880576d2f8f97550280f76bfdd0d0069543/core/src/mindustry/content/TechTree.java), selected first 160 lines. Tech nodes carry parents/children, item requirements and additional objectives. The builder adds sector-parent completion requirements and content dependencies. The [Serpulo tree](https://github.com/Anuken/Mindustry/blob/1a22b880576d2f8f97550280f76bfdd0d0069543/core/src/mindustry/content/SerpuloTechTree.java), sampled around lines 20-170, uses concrete sector gates for transport, drills and production equipment.

This makes a design dependency inspectable: a capability has a reason to become available at a particular point. It also creates a maintenance burden. Gates can become confusing, over-restrictive or tedious; more prerequisites are not automatically more depth.

Selected [Control.java](https://github.com/Anuken/Mindustry/blob/1a22b880576d2f8f97550280f76bfdd0d0069543/core/src/mindustry/core/Control.java) paths (`UnlockEvent`, `SectorCaptureEvent`, and requirement-checking around lines 160-180 and 349-357) connect unlock/capture events to checking availability and presenting notices. That is a link between the actual transition and its explanation. This study did not trace the full production/combat simulation or prove that all progression gates work as intended.

### What Tab can learn without adding a tech tree

For one current SOP item, ask:

- What situation creates a reason to use it?
- What does the player give up by using it now rather than later?
- What can an opponent read or do in response?
- How does its outcome change the next decision on the pillars?

If the only answer is "it fills another bar", the feature may not strengthen the core game. Conversely, a small effect that changes spacing, timing or risk can matter without a new economy or unlock system. These are design questions, not authorized balance changes.

Do **not** add resource factories, research gates, new currencies, rewards or grind to SOP because Mindustry has them. Its long-form factory campaign is not SOP's round structure. The transferable idea is a chain of understandable decisions, not its content graph.

## Why "lots of players" has more than one explanation

Separate four questions before diagnosing growth:

| Question | Design can help by... | Evidence still needed |
|---|---|---|
| Why try it? | A legible promise, recognizable identity and an understandable first action | Where actual players discovered it, whether the pitch matched what they expected |
| Why understand it? | Clear controls, readable outcomes and friction that does not obscure the core challenge | Fresh-player observation, confusion points and device-specific experience |
| Why return? | Mastery, interesting variation, social play or unfinished self-chosen goals | Cohort return behavior and player explanations, not just update count |
| Why keep trusting it? | Consistent rules, respected identity, fair consequences and visible care | Feedback across more than the loudest enthusiasts, plus evidence of actual fixes |

For Shattered, platform distribution, an existing Pixel Dungeon lineage, years of updates, translation/community work and the game's price/access model are all plausible contextual factors. For Mindustry, multiple modes/platforms and community content may matter. This study did **not** isolate their effects. Source availability can help learning and community activity; it does not prove that open-sourcing a game creates a large audience.

An update may create a reason to return, but a content treadmill can also make a game harder to learn and maintain. The Shattered toolbar example shows a concrete cost of growing item complexity: the interface needed to change with it. "Keep adding" should mean deepen the experience and knowledge, not burden current players with every available feature.

## A philosophy exercise for current SOP

Write the following using current-build evidence, not the dated repository export:

1. **Promise:** "SOP is for players who enjoy ___, and the recurring decision is ___." Make it specific enough to exclude a feature that does not fit.
2. **Protected difficulty:** name one challenge that should remain demanding. Do not confuse hard choices with unreadable controls.
3. **Unnecessary work:** identify one observed friction point, or record that no such problem was observed. Separate interface, network, rule and communication causes.
4. **Decision chain:** trace one current action through situation, choice, cost, readable outcome and next choice.
5. **Success evidence:** state what would count as better experience and what evidence would contradict the theory. A current metric or playtest requires its own permitted workflow; do not touch real player data here.
6. **No-change option:** explain why keeping the present system might be better than importing a pattern.

A useful proposal has one player-experience hypothesis, a current observation, the smallest reversible experiment and a reason it might fail. It does not promise more players, a higher retention number or revenue. No locked systems, rejected wallrun, avatar look, purchase/odds logic or current game code are changed by this exercise.

## Evidence and reading limits

- **Shattered revision:** `57a4e06a4caf162446d1c28caa7983f0493fecf0`, GitHub commit dated 2026-10-06. Full README/QuickSlot.java read; Toolbar around 480-550 and QuickSlotButton around 55-150 read plus targeted searches. Other downloaded files were not fully studied. No full UI/targeting/save audit or measured UX claim. Repository code is GPL-3.0; only original analysis/links published here.
- **Mindustry revision:** `1a22b880576d2f8f97550280f76bfdd0d0069543`, commit dated 2026-11-04. Full Objectives.java and CampaignRules.java read; TechTree first 160 lines, Serpulo tree 20-170 and Control around unlock/capture/checkAutoUnlocks sampled. Other downloaded sector/source files not fully studied. No full economy/combat/networking/mod audit. GPL-3.0 source stays outside SOP bundles.
- **Outcome/rationale sources:** dated author anniversary report, official game/store descriptions and developer interview. Interview publication is a different outlet but the design claims are still the developer's account, not independent causal validation. Review figures are a changing storefront snapshot.
- **Scope of conclusions:** mechanisms and tradeoffs are visible; adoption causes are hypotheses. No APK/JAR, package, mod, build, test, game, account connection or community join was run. No source screenshots/assets copied.

[Repository study map](REPOSITORY_STUDIES.md) · [Source ledger](STUDY_SOURCES.md) · [Earlier design/retention library](../knowledge_for_tab/README.md)
