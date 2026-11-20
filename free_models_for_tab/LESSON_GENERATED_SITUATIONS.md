# Lesson: connected does not mean discoverable

> **FOR TAB:** Other-game procedural-design reading, 2026-11-08. Shattered Pixel Dungeon case only. No SOP generation, pillar schedule, distribution, roll/odds, balance or round recommendation is made. No game was opened, generated, simulated or tested. This is about the difference between structural validity and the experience a player can understand. [Study path](TEACH_BACK_PATH.md).

## The design problem is more specific than "add variety"

A generator can make a connected map while accidentally hiding the route to something the player needs. A different layout is not necessarily a different interesting decision, and an available route is not necessarily a route the player can identify.

The distinct question here is **which relationships must survive variation, and which apparent restrictions are intentional experiences?** It is separate from adding more room types, making a game harder or tuning how often an outcome occurs.

## Creator reasoning: accidental secrets versus designed secrets

In [Better Secrets, October 23, 2017](https://shatteredpixel.com/blog/coming-soon-to-shattered-better-secrets.html), Evan Debenham explains that a room hidden behind randomly concealed doors was not a purpose-built secret room. Ordinary content, quest characters and important items could become entirely hidden despite not being designed for that role.

His announced response had two parts: preserve an uninterrupted visible route to ordinary rooms, and create deliberately secret rooms with rewards suited to being optional. This is a meaningful design distinction: **an optional discovery is not the same as mandatory content accidentally becoming undiscoverable**. The post also describes costs, including making automatic detection harder and searching more expensive in that historical update. It is not simply an argument for making everything easier to find.

In [the April 7, 2017 levelgen explanation](https://shatteredpixel.com/blog/whats-coming-in-shattered-pixel-dungeon-v060.html), he describes moving from map-first subdivision toward room-first initialization, building and painting. Rooms could specify size and connection constraints before the layout was arranged. The design benefit he sought was more control over meaningful room shapes and relationships, with more complexity in constructing layouts. This historical rationale is not evidence that any procedural system should be rewritten that way.

## A later source trace: the graph encodes a particular notion of access

Pinned source: `00-Evan/shattered-pixel-dungeon`, revision `57a4e06a4caf162446d1c28caa7983f0493fecf0`, commit dated 2026-10-06. This is much later than the posts. The trace below checks what that revision does, rather than assuming the old announcement is still an unconditional current rule.

### 1. Connections are not all traversable edges

Selected [Room.java, edges()](https://github.com/00-Evan/shattered-pixel-dungeon/blob/57a4e06a4caf162446d1c28caa7983f0493fecf0/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/levels/rooms/Room.java) around lines 387-420 constructs graph edges from connected rooms. It includes empty, tunnel, unlocked and regular door types. Hidden, locked and blocked types are not in that edge set.

That distinction matters. Looking only at the stored room connections would miss what this graph means: it is not merely geometric adjacency, and it is not a complete physical player-navigation simulation. The source comment names the intent of ignoring locked, blocked or hidden doors for path building.

### 2. The helper measures reachability over those edges

[Graph.java, buildDistanceMap](https://github.com/00-Evan/shattered-pixel-dungeon/blob/57a4e06a4caf162446d1c28caa7983f0493fecf0/SPD-classes/src/main/java/com/watabou/utils/Graph.java) initializes distances to an unreachable sentinel, starts a queue at a focus node and updates reachable neighbors through the node's edges. Its result is only as meaningful as that edge definition.

A graph helper cannot itself establish that players recognize doors, can survive reaching them, have the needed tools, or enjoy the route. Those are different contracts.

### 3. Concealment is proposed, then checked against the graph

Selected [RegularPainter.java, paintDoors](https://github.com/00-Evan/shattered-pixel-dungeon/blob/57a4e06a4caf162446d1c28caa7983f0493fecf0/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/levels/painters/RegularPainter.java), around lines 199-305, changes a candidate regular door to hidden, then builds a distance map. In the non-secrets branch, if the room on the other side is unreachable under this graph, it restores an unlocked door. The code also repeats a non-secrets reachability check before continuing.

The important pattern is **evaluate the proposed mutation under the relevant access model**, not "randomness will usually be fine." No probability calculation or tuning is needed to understand this guard.

The method then paints door types into map terrain. This study did not audit every later painter, room, movement rule or generated outcome. It would overstate the evidence to call this a proof that every possible final map has a visible tile-level route to every required object.

## The exceptions are part of the design, not footnotes to erase

A blanket claim that "Shattered always preserves visible access" would be wrong for the sampled source.

- **Secrets-level branch:** instead of the ordinary no-hidden-only-route rule, the same method counts reachable non-connection rooms on each side and restores an unlocked door if a side's reachable group is too small. This is a weaker grouping condition, not the ordinary guarantee.
- **Introductory override:** after the earlier checks, unlocked entrance doors can be hidden on the first floor during the intro, or on the second floor while the relevant guide page has not been found. That later mutation deliberately changes the earlier result.

The [October 30, 2020 levelgen post](https://shatteredpixel.com/blog/coming-soon-to-shattered-levelgen-refinements.html) explicitly describes a secrets-focused feeling that relaxes ordinary unhidden-route behavior and can be harder to navigate. That reconciles the older general 2017 explanation with a later intentional exception. The source intro condition was read, but the full tutorial/search/guide acquisition flow was not traced, so no claim is made that the teaching sequence succeeds for every player.

**Design interpretation:** a constraint can have a default scope and explicit exceptions serving a different experience. Removing the exceptions from an explanation produces a cleaner slogan and a less accurate account. Adding exceptions without teaching or communicating them can also leave players reasoning from the wrong expectation. This case establishes the exception logic, not measured player comprehension.

## Building an arrangement is only one stage

Selected [RegularLevel.java, build()](https://github.com/00-Evan/shattered-pixel-dungeon/blob/57a4e06a4caf162446d1c28caa7983f0493fecf0/core/src/main/java/com/shatteredpixel/shatteredpixeldungeon/levels/RegularLevel.java), around lines 104-121, initializes rooms, clears room neighbor/connection state for retries, retries the builder while it returns null, and then returns the painter's result. That is a pipeline with failure/retry boundaries, not evidence that the resulting experience is fair or enjoyable. This sample does not establish an upper bound on retry time or full caller recovery.

The old room-first rationale helps explain why content relationships can be specified before their concrete arrangement. But separation into stages does not eliminate interaction: a later concealment rule, a special room or a tutorial can change what an earlier layout property means.

## A worked paper distinction, entirely outside SOP

Imagine a small fictional dungeon with an entrance, an ordinary quest room and an optional cache. The ordinary quest room has one doorway; the cache has another.

**Variation A:** hide both doors. The geometry still connects all rooms, but the quest route now depends on discovering a secret. That violates a hypothetical brief saying the quest is ordinary mandatory progression.

**Variation B:** keep the ordinary doorway visible and hide only the optional cache entrance. That fits the same brief's access distinction, but does not yet prove the cache is worth searching for or the quest route is safe and readable.

**Variation C:** make searching for the quest room the explicit purpose of this fictional level. The brief has changed. Concealment could now be appropriate, but only if evidence supports the required understanding and recovery. It is not appropriate merely because the generator can produce it.

These are invented paper examples, not generated maps or test results. No seeds, frequencies, loot values or SOP adaptations are proposed.

## Four judgments to keep separate

1. **Structurally valid:** the arrangement satisfies the checked representation and constraints.
2. **Legible/discoverable:** the player has enough information to identify relevant options.
3. **Fair for the intended challenge:** consequences and available responses fit the game's stated experience. Reachability alone cannot decide this.
4. **Worth playing:** the situation produces interesting decisions, discovery or another intended experience. Many technically valid situations can still feel repetitive or tedious.

The source trace supports selected structural/access rules. The creator posts supply design reasoning. Neither is population-level outcome evidence. This lesson makes no growth or retention claim and does not claim that one constraint makes all generated situations fair.

## Teach it back

Explain why a connected room graph can still hide an ordinary objective. Point to the exact edge predicate and the mutation guard. Then name both exceptions and explain why a later stage can invalidate a simplified guarantee. Finally, give one reason the resulting level could still be confusing or unenjoyable even when the checked condition passes.

Do not turn the explanation into a proposal for SOP's protected pillar, round, roll or odds systems. This case remains other-game design analysis.

## Evidence and rights

Read November 8, 2026: three full creator posts linked above; full Graph.java; Room.java graph interface/edges around 387-420; RegularPainter.java selected paintDoors around 199-305; RegularLevel.java build and surrounding room-initialization region around 104-167. Search context was used to locate those regions. Other downloaded files, including secret-room selection code, are not evidence of a full generator audit. No builds, seeds, generated maps, tests, gameplay or player data were used.

Source file headers specify GPLv3-or-later. This document contains original explanation and links only, not redistributed game code, assets or blog illustrations. Graph validity, tutorial success, current deployed behavior, complete tile-level connectivity, runtime performance and player outcomes remain separate unverified questions. [Source ledger](STUDY_SOURCES.md).
