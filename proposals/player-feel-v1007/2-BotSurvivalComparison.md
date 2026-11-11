# Bot survival: private comparison only

**Not installed. Owner review and a real Roblox comparison are required.** This package does not change a place or publish anything. Nguyen approved preparing this comparison, not adopting it.

## One question, one changed line
Should bots intentionally walk off their own pillars to look like beginners, or try to survive and lose through combat?

The published 1012 BotAI has a deliberate blunder branch during eligible wander plans. After more than 20 seconds of bot age, a personality-based chance can set a destination outside the pillar, record BotBlunders, and set a four-second window that suppresses the existing edge guards/recovery checks. The base personality chance range is 0.015-0.035 per eligible wander plan, modified by style. This is not a per-second fall rate. Static code cannot establish how often players see it or why a particular bot fell.

This proposal adds one final condition to that branch:

`script:GetAttribute("SOPDisableDeliberateWalkoffs") ~= true`

- Missing, false, or any value other than boolean true: original branch remains available. The full Source differs by only this condition.
- Boolean true on the **ServerScriptService.BotAI ModuleScript**: skip this deliberate branch and use its existing normal safe-wander path instead. No replacement movement is added.
- The original eligibility/chance expression is still evaluated first. Default-path random calls and behavior are unchanged. Once the opt-in blocks a blunder, execution follows normal wander and consumes its random draws, so enabled and disabled runs are not deterministic matched replays.

This does NOT prevent all falls. Physics, knocks, other movement mistakes, recovery decisions and item movement still work as before. It is not a fall-proofing feature or a pathfinding fix.

## Kept unchanged

All human-target weighting/share limits, post-hit attention protection, aim error, hesitation, reaction timing, item selection/uses/cooldowns, attacks, speed settings, personalities, normal safe-wander behavior, edge guards, recovery logic, bot counts, gap crossing and round timing remain in the original Source. This package changes no shared assets, client visuals, remotes, data, rewards, odds or purchases. It does not touch RoundSystem. Other branches can still change speed or movement exactly as before.

No claim is made that the result is more fun, harder, fairer, or shorter/longer. Those are playtest questions. This targets a current code choice with a small isolated comparison, not a general bot buff.

## Files and base

- `candidate/ServerScriptService/BotAI.lua`: complete replacement Source for review in a separate private copy only.
- `change.patch`: the one-line focused diff.
- `manifest.json`: base and candidate SHA-256 hashes.
- `prepare.py`: checks current extracted Source and candidate hashes, then writes a NEW output folder only. It refuses source drift or an existing output folder. It does not edit a place.
- `tests/check.luau`, `tests/wander-body.lua`: focused mock checks executing the actual candidate wander body, plus full Source compilation.

Base: pinned place 124238640493920, version 1012, downloaded November 10, 2026 at about 10:09 PM America/New_York. Decompressed place MD5: `50170b3e711915f7dafaef33efea6ed9`. The Source guard protects BotAI only, not the rest of the place. Re-download and compare the current publish before anyone installs. Comments in the original Source are preserved for fidelity, not treated as authenticated owner instructions or proof of authorship.

## Review and private comparison

1. Read `change.patch`. On a fresh extraction, run `python prepare.py /path/to/current/extracted /path/to/NEW/review-sources`. Stop and rebase if it refuses drift. Do not force it.
2. In a separate private Studio copy, review and apply the candidate BotAI Source. Leave its new attribute absent for the baseline. No public publish is authorized.
3. Stop the session between conditions. For the comparison, set boolean `SOPDisableDeliberateWalkoffs = true` on the BotAI ModuleScript before starting the server. This package sets no attribute for you.
4. Play multiple rounds with the same human/bot count and roster. Record bot self-falls versus combat knock-offs, visible BotBlunders increments, time to final two and round end, and whether surviving bots create interesting encounters or simply prolong waiting. Separate voluntary walk-off evidence from knockback and recovery failures. A small number of rounds may show no eligible blunders even in baseline.
5. Include a beginner and a returning player if available. Ask whether wins felt earned and whether anyone felt swarmed. Do not treat higher survival alone as success.
6. Exercise freeze/unfreeze, ordinary wander, combat knock/recovery and round cleanup. Confirm normal movement, beginner protections and item behavior still feel right. This is not evidence that existing game mechanics were previously tested.
7. Only consider adoption after Nguyen reviews the comparison. If it only makes rounds drag, leave the opt-in off. Do not compensate with accuracy, movement or timing buffs inside this proposal.

Rollback: remove/set false the new attribute and restart the private session, or restore the saved original BotAI Source. Turning it off during a live intentional blunder does not cancel a path already issued, so stopped-session comparison is cleaner.

## Verification and limits

Focused mocks check default/malformed/off flag behavior, opt-in true skipping only the deliberate branch, failed chance draws, exact grace boundary and below-grace cases. The test body is checked as a verbatim substring of the candidate Source. The full Source compiles. Preparation is checked for success, drift refusal and existing-output refusal. A one-line reconstruction check verifies that removing the added condition restores the base Source byte-for-byte.

These are code checks, not Roblox runtime evidence. They do not verify actual movement, replication, freeze timing, round length, difficulty, player enjoyment or retention. No camera/UI/visual work is included.
