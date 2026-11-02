# Blessing ability bug sweep — Oct 31 2026 (Tab)

Scope: every one of the 17 blessings' ability code (server + client + the shared helpers they call), read end to end on live v576.
Method: code reading by four parallel reviewers plus a lead reviewer, then every claimed bug re-checked against the source before fixing; a syntax compile of every changed script; an analyzer diff (no new unknown names); place verify (scripts, 17 avatar rigs, 374 textured parts); every locked script byte-identical (119 checked).
Builderman / Keyboard Warrior: crash/bug fixes only, ability design untouched. No balance numbers or odds changed.
Real client: not yet tested at the time of writing (see the bottom of this file).

Versions: **v577** (first batch, 15 scripts) and **v578** (the owner's 10:01 AM yeses: Hot Potato freeze rule + Seraph flight limit). Backups of every edited script: ServerStorage.SOPv577_AbilityFix_Removed and ServerStorage.SOPv578_AbilityFix_Removed (disabled). Rollback: republish v576 (or v577).

## Fixed

| # | Blessing | Bug | How found | Fixed | Version |
|---|---|---|---|---|---|
| 1 | Phoenix | During the sudden-death water rise, the egg rebirth held him at the water height from the moment he died. The sea kept rising, so ~2 s in RoundSystem's drown check (water + 1, ignores the egg shield) killed him anyway: the once-a-round revive failed exactly when most deaths happen. The egg now rides up with the water (server) and the egg wobble follows it (client). | Code reading (PhoenixServer rebirth + RoundSystem drownCheck) | yes | v577 |
| 2 | Seraph | Flight could be started in the lobby (the server already refused her Q there, but the client flight is separate). | Code reading (Flight StartFlight) | yes | v577 |
| 3 | Seraph | A Chronos freeze did not end her flight (Freeze Ray / Frost Axe freezes already did — the owner's v280 rule). Flight now also stops on a Chronos freeze and when she leaves the round. | Code reading | yes | v577 |
| 4 | Seraph | Unlimited flight could outlast the flood. Owner asked for a limit: max 6 s per flight, next take-off 15 s after the last (the same 15 s the button counts down). | Owner decision (10:01 AM) | yes | v578 |
| 5 | Tank | Frozen by Chronos mid belly flop: after the thaw the impact went off at the mid-air spot where he was frozen and knocked people near it. Now no impact if a freeze happened during the air phase. | Code reading (world-clock wait in the flop loop) | yes | v577 |
| 6 | Necromancer | A skeleton already mid-leap kept flying during a Chronos freeze and crashed into frozen players / Chronos; the stored knockback then credited Chronos. The leap now holds mid-air during the freeze. | Code reading | yes | v577 |
| 7 | Necromancer | Raising while in the air: the skeleton rose in mid-air and fell; over the sea it crumbled and the charge was gone. Now a pillar below still counts; over the open sea the raise is refused (cooldown refunded, no charge spent). | Code reading | yes | v577 |
| 8 | Phantom | Ghost Potion then Phase Walk: the potion's own timer un-hid him mid-phase, and the phase restore then left him at the potion's 0.92 transparency for the rest of the round. The potion now ends when he phases. | Code reading (PhantomServer + item ghost code) | yes | v577 |
| 9 | Phantom | A Hot Potato bomb in his hand went invisible during the phase (and stayed invisible on whoever he passed it to). Bomb stays visible now. | Code reading | yes | v577 |
| 10 | Phantom | Frozen during the end-of-phase ghost pull, he still BOO'd while frozen (hitting Chronos). Now the phase ends with no BOO. | Code reading | yes | v577 |
| 11 | Hot Potato | Auto-aim, catch and touch-pass all accepted an invisible phasing Phantom, wasting the bomb (it can't hurt him while phased). Phasing Phantoms are now skipped, like Keyboard Warrior already does. | Code reading | yes | v577 |
| 12 | Hot Potato | Touch passes kept happening while Chronos had time stopped. Owner said they should stop. | Owner decision (10:01 AM) | yes | v578 |
| 13 | Keyboard Warrior | The CAPS LOCK key popped on an invisible Phantom (gave away where he was, wasted the shot). It now passes through, matching its own targeting rule. | Code reading | yes | v577 |
| 14 | Infinity | Could hover, charge and fire while frozen by a Clock Bomb (only the Chronos freeze was checked). | Code reading | yes | v577 |
| 15 | Infinity | A release arriving in the same frame as a Chronos freeze still fired. Release now re-checks eligibility. | Code reading | yes | v577 |
| 16 | Infinity | Round end didn't clear the cooldown number on the blessing button (stale countdown in the next round). | Code reading | yes | v577 |
| 17 | Judas | No safe spot behind the target after the coin landed: button showed ready but the server kept it locked 14 s. Now refunded, per the owner's earlier rule ("no ground near the target = fails, cooldown refunded"). (Was open in the overnight list.) | Code reading | yes | v577 |
| 18 | Sloth, Seraph, Tank, Necromancer | Usable while frozen by a Clock Bomb (the shared dispatcher only checked the Chronos freeze). | Code reading | yes | v577 |
| 19 | Kangaroo | Ability remote had no rate limit (each blocked press runs the full path planner). Same limit as Flash / Swimmer. | Code reading | yes | v577 |
| 20 | Swimmer | Water hop passed the raw client vector on: NaN / inf reached the server-owned mover. | Code reading | yes | v577 |
| 21 | Swimmer | Button GUI kept every old destroyed button referenced (small leak). | Code reading | yes | v577 |
| 22 | Web Shooter, Builderman, Keyboard Warrior | Aim remotes accepted infinite / huge vectors (Builderman could place planks with broken positions). | Code reading | yes | v577 |
| 23 | Phoenix | Aim remote had no sanity / rate check and accepted inf. | Code reading | yes | v577 |

## Open (not fixed)

| Blessing | What | Why not fixed |
|---|---|---|
| Judas | Still teleports (and spends the cooldown) if the target turns invisible / gets a shield during the coin throw; the stab is then refused. | Owner answered "yes" to "should he still teleport?" — kept as is. |
| Swimmer | Hop end may lose its forward carry (velocity set after the body is handed back to the client). | Needs a real-client look; cosmetic. |
| Tank | Flop arc has no obstacle check; a long flop up to a higher pillar might catch the target's lip. | Needs a real-client test. |
| Tank | Belly Flop impact skips the Wind Sword parry / gum bubble (Kangaroo's stomp respects them). | Consistency question for the owner. |
| Phantom | Name tag / health bar may show over the invisible body if names are on. | Needs a second-account look. |
| Phoenix | A dive frozen mid-flight by Chronos drops him after the thaw with the cooldown spent. | Normal freeze behaviour; owner call. |
| Chronos | Rare: cooldown kept if the caster's body vanishes at the snap (overnight list). | Very unlikely path; left as listed. |

## Checked, fine
Flash, Berserker, Chronos (server + client resets, exploits, water/pillar pause), Sloth's own Hibernate logic, Web Shooter swing/carry, Builderman build/cleanup, Hot Potato fuse/holder/round end, Kangaroo bound resets, Keyboard Warrior shot cleanup, Necromancer skeleton limits/cleanup/targets, Berserker resets. Movement blessings vs anti-cheat: the anti-cheat has no speed/position checks, so nothing flags Kangaroo/Flash/Phoenix/Judas movement. Seraph Flight uses a newer Luau keyword (`const`) that older command-line tools can't compile — not a bug.

## Real-client test
Not done in this pass: the test account was busy with the avatar worker's real-client sessions. Everything above is from code reading + static checks + place verify. Worth checking in game first: Seraph (no flight in the lobby; flight stops after 6 s; next take-off 15 s after the last), and the Phoenix egg during the water rise (needs a death in the water mid-rise).
