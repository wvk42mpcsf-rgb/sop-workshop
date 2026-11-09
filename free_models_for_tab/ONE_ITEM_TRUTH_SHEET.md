# FOR TAB: one-item truth sheet

> A fillable paper review for a later separately approved investigation. Nothing here has been run against current SOP. No item is selected for the owner, and no protected data, round, pillar, purchase, roll, odds or HUD behavior is changed. [Workbench](OVERNIGHT_FOR_TAB.md) · [Reliability](ITEM_RELIABILITY_CLINIC.md) · [World-space aiming](AIMING_CONTRACT.md) · [Knockback](KNOCKBACK_CONTRACT.md).

## Why this sheet exists

"Sometimes items never work" and "knockback feels bad" are important reports, but neither identifies one failing boundary. Start with one item and one repeatable situation. Capture intent, preview, accepted consequence and visible recovery together. A new particle effect or a rewritten controller cannot substitute for that comparison.

This is an original worksheet derived from the linked engine/source studies, not a new framework. Its first useful output can be **no code change** plus a more precise problem statement.

## 1. Choose the observation, not a replacement system

- Item and existing version/revision: __________
- Why this item is representative of the owner's report: __________
- Current authoritative description of its intended behavior: __________
- Existing mode, device/input, camera and target situation: __________
- Exact attempt to reproduce, in ordinary player words: __________
- Current rule that should accept or reject it, and where that rule is defined: __________
- What must stay unchanged: __________
- What is unknown before investigation: __________

If no reliable specification exists, label it a specification gap. Don't silently treat the investigator's preferred behavior as the expected result.

## 2. Write the visible promise first

The owner has asked for BedWars/BrawlStars-style **in-world previews**, including a continuous freely aimed 3D Longbow line, not dots or flat center-screen shapes, with drop-aware paths where relevant. That is a confirmed visual preference, not a statement that current SOP has a particular preview system. See the original source references in the aiming contract.

- What world point, curve, landing point or area is the item promising? __________
- Which parts are exact and which are an estimate? __________
- What changes the preview: aim, origin, movement, drop, obstruction, target state? __________
- What information can the client lack, and how is uncertainty communicated without showing false certainty? __________
- Does the predicted release origin match the actual release origin? __________
- If the attack fails a rule, how does the player distinguish rejection from a broken item? __________

Do not add a prettier crosshair, automatic targeting, forced-center aiming or new ballistic values to answer these questions.

## 3. Keep one attempt together

Use an existing correlation identifier if current code already has one. Otherwise this can begin as a manual video/time marker. Adding telemetry, storing player identifiers, changing network payloads or instrumenting production requires its own review. Don't infer that this worksheet authorizes any of those actions.

Copy one block per observed attempt:

```text
Attempt label/time marker:
Item/version:
Equip instance/lifetime and character lifetime, if known:
Input/device/camera:
Player's intended world target:
Visible world-space preview and any uncertainty:
Input recognized? Evidence:
Eligible under current rules? Evidence:
Release/cast origin and aim interpretation:
Request reached decision point? Evidence:
Server accepted/rejected? Reason/evidence:
Hit target/obstruction determined? Evidence:
Consequence expected under existing rules:
Actual target assembly/owner/state if relevant:
Actual consequence observed:
Victim feedback and readable recovery:
Interruption/release event and state it actually ended:
Eligibility rule that intentionally persisted:
Late completion/result and whether it still owned its destination:
Next legitimate attempt accepted/denied/unknown, with reason:
First boundary where expected and observed differ:
Unknown or contradictory evidence:
```

Don't fill a missing line from a later visual effect. An animation proves that animation appeared, not that the server accepted a hit. A target falling afterward does not identify which event caused it.

## 4. Compare like with like

Start with the smallest existing case. Each comparison changes one condition; retain the others and record when that wasn't possible. These are proposed cases, not passed tests:

| Question | Controlled comparison | What would distinguish the explanations? |
| --- | --- | --- |
| Is it an input problem? | Same permitted attempt with the current relevant input route | Input recognized before the first divergent boundary |
| Is it a preview/origin mismatch? | Same aim with a clear path vs nearby muzzle obstruction | Preview's world promise vs the actual origin and obstruction decision |
| Is it eligibility or failure? | Existing valid state vs an existing rule-denied state | Explicit decision and player-readable denial, without weakening the rule |
| Is it target-state dependent? | Same accepted action on a still vs moving target | Target state at the decision and consequence, not just at button press |
| Is it simulation dependent? | Bot vs consenting player under recorded ownership/call context | Same accepted-hit contract, assembly and observed response |
| Is it recovery interference? | Ordinary completion vs one relevant interruption, then the next legitimate attempt | Separate ended presentation, persistent eligibility and accepted consequence; identify any stale write into a newer lifetime |
| Is it a readability problem? | Same accepted result, inspect player/victim views | Can both people explain what happened without investigator commentary? |

Do not use many successful easy-AI hits to claim player-vs-player reliability or good difficulty. Conversely, one failed networked case does not establish the physics API as the cause.

For the exact API boundaries and a fictional overlapping-attempt trace, use [Recovery can break the next attempt](ITEM_RELIABILITY_CLINIC.md#recovery-can-break-the-next-attempt). Do not reset a cooldown merely because the visual preview ended.

## 5. Diagnose before proposing

Choose the first supported category, not the most exciting rewrite:

- **Specification gap:** desired behavior is not settled. Output the unresolved choice.
- **Input/coordinate gap:** the action or world target differs before acceptance.
- **Rule/decision gap:** expected eligibility and the actual acceptance decision differ.
- **Hit/query gap:** accepted action and target/obstruction selection differ.
- **Consequence gap:** accepted hit is right but the physical/gameplay result differs.
- **Feedback gap:** the gameplay result is right but hard to see or understand.
- **Appeal/challenge gap:** the chain works and reads clearly, but offers too little choice, reply or satisfaction.
- **Unresolved:** evidence cannot yet separate these. Output the missing observation.

More than one problem can exist. Fixing the first proven divergence creates a cleaner test for later ones; it does not prove the rest are solved.

### Hypothetical worked contrast, not an SOP finding

Suppose a player sees a long unobstructed world line but fires beside a nearby wall. If the camera ray is clear while the real release-origin ray is blocked, the useful output is an origin/preview-contract mismatch, not "increase range." If the preview already shows that obstruction and the server rejects for a current eligibility rule, the useful output may be rejection feedback. If the hit is accepted and the target gets the intended physical result, the remaining complaint may concern control, readability or appeal. The same complaint text can lead to different proposals.

## 6. Make one change proposal small enough to disprove

```text
Observed first divergence:
Evidence/source or recording marker:
Proposed smallest change:
No-change alternative:
Why this should change that boundary:
What this deliberately does not change:
Which protected systems/constraints it must not touch:
What observation would prove this proposal wrong:
How to compare before/after under the same situation:
How a later authorized implementation would be undone:
Open owner/Tab decision before implementation:
```

No proposal here approves a code edit. Leave numerical balance, new abilities, new assets and architecture changes out unless a later grounded design decision specifically calls for them.

## 7. Ask whether it became more interesting

After correctness and readability are established, use the existing [competitive-choice lesson](LESSON_COMPETITIVE_CHOICES.md) and [teach-back path](TEACH_BACK_PATH.md) as lenses, not imported systems:

- Can the attacker choose a meaningful moment, direction or commitment?
- Can the victim recognize the threat and understand an existing possible reply?
- Does the preview help a decision without falsely promising an outcome?
- Does the consequence connect visibly to that decision?
- Does the player regain understandable control under the existing rules?
- Does the item create a different situation rather than merely a louder hit?

A single reliable item with a clear promise is a better comparison unit than changing visuals, hit logic, physics and difficulty together. Success here means Tab can explain the difference with evidence, not that a worksheet has been filled.

## Handoff

Return the completed sheet, the first proven divergence, one smallest proposal or unresolved choice, and the evidence needed to judge it. Explicitly state which cases were not tested. Never report the proposed matrix as completed testing.
