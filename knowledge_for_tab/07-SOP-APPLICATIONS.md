# 07 - Applications for SOP (proposals only)

> **FOR TAB:** SOP game-design reference. Use these ideas to inform your work, not as instructions to change the game; check the current project state and owner constraints before acting.

The point of the library: what the research suggests for Survive On Pillars specifically. **Every item here is a proposal for the owner, not a change.** Current features were verified against the repo at v635 (`INSTINCT/00-START-HERE.md`, `02-GAME-OVERVIEW.md`, `09-DESIGN-PHILOSOPHY.md`, `10-ROADMAP.md`). The owner's rejected-ideas list and the 37 locked scripts override anything below. The v635 roadmap (2026-11-02) listed a November 14, 2026 release target - that date is snapshot information, not verified as current; confirm the actual target with the owner before sequencing anything around it.

**Snapshot warning:** v635 is *older* than the live game (owner's last known private publish: v747, 2026-11-06). Anything below phrased as "SOP has X" means "the v635 repo snapshot had X". Proposals that say "SOP lacks Y" mean "Y was not in the v635 snapshot" - check the current game before treating Y as actually missing.

## A. What SOP already does that the research validates (do not "fix" these)

Verified in the repo; the studied videos explain *why* they work. This guards against well-meaning regressions.

1. **Rising water + collapse endgame** = enforced intensity ramp and a match timer that kills stalling (GMTK pacing; feedback-loop hygiene). The owner tuned the pace on purpose.
2. **Random items, equal odds, every 10 s** = anti-snowball equalizer and constant novelty. Item rarities were rejected - the feedback-loop research agrees with that call (decoupling power from early luck keeps matches open).
3. **Instant elimination + fast lobby return** = GMTK's "failure is fine when runs are short." RespawnTime 0.6 s, lobby spending between rounds.
4. **Pity timers** = negative feedback loop on bad luck; protects the gacha's long-term fairness.
5. **Blessing morphs with strong silhouettes** = the "read a player at a glance" principle (Simple Games armor-visibility reasoning) applied to identity instead of gear.
6. **Free starter blessing on first join** = first-minute reward ("confirm the game works fast").
7. **Daily Rewards + Quests + Battle Pass + Index** = the standard retention stack the RDC panel describes - already present; the work is polish, not addition.

## B. Highest-value proposals (grounded in research, filtered for the owner's taste)

### B1. Juice the knockout moment (06, game feel) - top pick
- **What:** when a player is knocked into the water, stack feedback: a brief hit-pause/slow-mo beat on the final hit, victim flash/knockback exaggeration, a bassy splash sound with 3-4 randomized variations, water splash particles sized up, and a kill-feed flourish for the knocker.
- **Why:** the knockout is SOP's core action; "juice is doubling down on whatever your game is about" (GMTK). Cheap to build, felt every round, on-theme with the owner's love of spectacle (approved cutscenes, Berserker v2 camerawork).
- **Careful with:** `WaterDeath`, `KnockTag`, kill feed are sensitive (KnockTag feeds elimination credit; RoundSystem/KillFeed-adjacent scripts include locked ones). Client-side VFX/SFX layer only; zero gameplay-number changes. Owner approves the exact feel from a real-client clip.

### B2. First-session clarity pass (02, first minute) - pairs with release
- **What:** watch 2-3 genuinely new players (or the owner's circle) play session one with zero explanation; log where they hesitate (roll vs play, what items do, what the water does). Fix only clarity - signposting, a first reward arriving in the first minute, prompts that teach by doing.
- **Why:** every retention source puts D1 in the first minute; SOP's public launch (whenever the owner sets it - the v635 roadmap said Nov 14, not verified current) gets one first impression per player. The RDC panel's warning: FTUE degrades silently as features pile up, and SOP has piled up many since October.
- **Careful with:** observation and a report first; any UI/flow change still gets pitched with mock-ups (Priority 5 rules).

### B3. Anticipation hooks for the blessing system (06, mystery/foreshadowing)
- **What:** ways to tease what players don't have yet: silhouette/locked-slot previews in the Index with a hint of each blessing's vibe, and the rare-cinematic roll cutscenes already do spectacle - the research says *showing* players what they're chasing stretches engagement between content drops.
- **Why:** "fantasy of future power" (skill-tree reasoning) and foreshadowing are the cheapest retention there is; SOP's 17-blessing Index with rarity tiers is built for exactly this.
- **Careful with:** Index/Battle Pass displays touch locked scripts; odds and pity are final - this is presentation only, owner approves mock-ups.

### B4. Post-launch LiveOps skeleton (02, cadence) - for after release, owner's call
- **What:** a written, sustainable update rhythm proposal: small weekly drops over big rare dumps (Gunfight Arena's 10-guns lesson), seasonal hooks (the panel's "leave room for holidays"), Roblox Events with the notify bell for update pings (xqHXDYbuF2w's tripled turnout), and a first-48-hours watch routine after each update.
- **Why:** retention compounding happens after launch; the panel's consensus is that cadence and restraint are what keep a game alive for years.
- **Careful with:** a plan document only. Random in-round events are on the rejected list - "events" here means update/holiday beats, not round chaos.

### B5. Launch-readiness checklist run-through (01, edge cases)
- **What:** before the game goes public, run the researched edge-case list against SOP: reset mid-round, leave/rejoin (data intact), one-player server round flow, simultaneous purchases, mid-round join, phone play, no console errors, private-server test. Most map onto existing roadmap Priority 3-4 sweeps - this adds the explicitly listed edge cases as named test rows.
- **Why:** these are the exact failures the beginner-guide says real players find on day one; the repo already has the testing playbooks to run them.
- **Careful with:** test-and-report only; fixes need the owner's yes per fix (standing rule).

### B6. Economy snapshot in effort-time (05) - documentation, not tuning
- **What:** a one-page model of SOP's economy in the RDC 2019 frame: coins/rolls per average session, sessions-to-next-blessing for a free player at p60-p75 skill, source/sink list for coins and rolls. Delivered as a doc for the owner to sanity-check pacing.
- **Why:** "price everything in time" is how you know if progression is a wall or a sieve; the owner owns the numbers, this just makes them visible.
- **Careful with:** read-only analysis from the locked scripts' public behavior; no data-store access, no tuning changes. Odds/pity are final.

## C. Ideas considered and NOT proposed (with reasons)

| Idea from the research | Why it's not proposed |
|---|---|
| Daily free roll / earnable luck potions | Owner rejected both, explicitly. |
| Clans/kingdoms/social systems (Simple Games, Dodger's clans) | Real retention value, but a large new system four days before release; note for post-launch only if the owner asks. |
| Item rarities, kill-streak banners, bounty tags | Rejected by the owner (v381). |
| Random events during rounds | Rejected by the owner. |
| Skills/specialization system | Wrong genre fit for a round-based knockout game; would fight the "few things done well" vision. |
| Trading | The beginner guide itself warns not to rush trading before inventory is stable; not a launch need. |
| Balance changes driven by "whale" behavior | RDC 2019 explicitly warns against it; and ability numbers are the owner's. |

## D. Experiments Tab could run (sandbox only, never the live place)

1. **Blank-room test for SOP:** in a copy, strip UI/progression and play movement + knockback only. Rate the feel 1-10; note exactly what feels thin. Report, don't tune.
2. **Juice mock-up:** prototype the B1 knockout feedback on a dummy in Studio (client-side only), record a clip, attach to the proposal. Pictures/clips are how the owner judges.
3. **Fresh-eyes log template:** a one-page sheet for B2 sessions (where they hesitated, what they ignored, when they smiled). Reusable every release.
