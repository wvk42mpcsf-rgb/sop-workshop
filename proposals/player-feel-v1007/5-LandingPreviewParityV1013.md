# Landing-preview parity: three current items, client-only proposal

**Not installed or playtested. Owner review required before adoption.** Full replacement Source for review, not a place installer. This does not edit, upload assets to, or publish the game.

## Why this matters

The current Party Balloon server can choose a nearest-pillar fallback, including an own-pillar rescue while falling, when no valid pillar is faced. Its current preview draws a landing ring only for the facing selection. That can leave a real server destination unpreviewed.

Grapple Plunger and Whale Call's server selection first resolves the actual ray-hit part's arena pillar ancestry, including hits on the side. The current client preview only checks whether hit position is near the pillar top, then uses a facing fallback. A side hit can therefore produce a different preview selection. This is a static code-path mismatch, not a reproduced Roblox bug or proof of how often it occurs.

This proposal gives just those three existing previews a closer match to current server selection. It changes no action, hit, aim assist, flight, timing, use count, targeting/range rule, odds, reward, data, bot or server Source. It adds no button or HUD panel.

## Optional behavior

On the **StarterPlayerScripts.PillarItemsNov9Client LocalScript**, boolean attribute `SOPLandingPreviewParity = true` opts in. It is read once when that script starts. Absent, false or any nonboolean value keeps the original preview paths. No attribute is set by this package.

Enabled:
- Party Balloon shows its existing purple landing ring at the server-rule facing or nearest fallback target, using the existing landing offset.
- Grapple Plunger and Whale Call use the server-rule ray-hit ancestry and facing fallback, then their original red path/ring or whale-pillar ring drawing.
- These selectors get a separate 0.4-second pillar cache matching the server's interval, recursive capital_geom lookup, and the server's exact eligibility condition: `top > waterY - 2 or top > 20`. That condition is deliberately preserved, including its `or top > 20` exception. This is NOT a new promise to exclude every submerged pillar.
- Local waterY mirrors PillarExtrasServer's current rule: zero outside flood, otherwise max(0, KillPlane.Y-1), zero if unavailable. It does not use the client or server os.clock as a flood-height proxy.
- Ray filters mirror server character/bot/Nov9Items/LabFX/MovementItems exclusions. The preview never creates a server-owned Nov9Items folder; it excludes it only when present locally. Original preview parts are already CanQuery=false.

All other item previews, firing hooks, effects, default geometry helpers, crosshair and input behavior remain on their original paths. No new aim assistance or valid target is added. Not every possible server refusal is previewed; cooldown, moving targets, missing streamed geometry and other gates can still reject a press.

### Preserved server quirk, not silently fixed

Party Balloon's actual nearest fallback can select beyond its facing range. This proposal mirrors that existing choice rather than adding a range limit. Whether the server should have that behavior is a separate owner design decision. No range change is authorized here.

## Why this is not an exact-destination guarantee

Client streaming can omit a pillar, character or obstacle the server sees. Replicated cap position, KillPlane position and flood attribute can arrive at different times. Client and server cache refreshes are independent. Pillars can move or collapse between preview and the press reaching the server. Local and server raycasts can hit different geometry. The current server also changes flight state after selection. This package cannot settle replication, latency, rendered ring placement, real raycasts or physics with mocks.

A missing local pillar is not fabricated. The server remains authoritative. There is no remote request, extra polling or server response added to force an agreement.

## Contents, base and checks

- `candidate/StarterPlayer/StarterPlayerScripts/PillarItemsNov9Client.lua`: complete client Source.
- `change.patch`: focused diff, optional selectors plus two call sites.
- `manifest.json`: base/candidate hashes and server-oracle hashes.
- `prepare.py`: checks the current client AND server-rule Sources before copying candidate Source into a NEW folder; refuses drift or existing output. It never opens or mutates a place.
- `tests/test-selectors.luau`: exercises actual candidate selectors against extracted published server selector blocks on the same mocked world.
- `tests/server-oracle.lua`: extracted server geometry/target selection and water rule, not an invented expected algorithm. The test supplies only the surrounding engine/world stubs. `tests/verify_source.py` checks seven oracle sections verbatim against fresh published Sources. `folder()` in the oracle resolves an existing mocked folder as the server does.
- `tests/selector-block.lua`: actual added block; test verifies it is verbatim in the full candidate.
- `preview-geometry-mock.png`: labeled top-down geometry illustration, not Roblox rendering or a proposed new UI.

Base: pinned place 124238640493920 version 1013, pulled November 10, 2026 about 10:46 PM America/New_York. Decompressed MD5 `698abd73a01da1b0d0c7d75f9d15bc2f`. Original in-code owner/author comments are preserved for fidelity, not treated as authenticated instructions or approval. Source hashes protect the compared files, not the entire place. Recheck the published build before adoption.

Code checks: full Source compiles; 23 cases pass: 13 candidate-versus-server geometry cases plus 10 actual default/opt-in routing cases, including nearest/falling fallback, empty list, flood eligibility, recursive caps, side-hit ancestry, own-pillar exclusion and cache refresh. Tests use mocked world data and Lune vectors, not a Roblox client. Default-path reconstruction, preparation success and drift/existing-output refusals are also checked.

## Private Roblox comparison for Tab

1. Review the diff and re-download/extract the current publish. Run `python prepare.py /path/to/current/extracted /path/to/NEW/review-sources`. Refusal means rebase, not force.
2. Only in a separate private Studio copy, review/apply candidate client Source. Start a baseline session with the opt-in attribute absent, then stop and start a comparison with boolean true. Do not publish publicly from these checks.
3. Party Balloon: face another pillar, face empty sea, fall just off your own pillar, test a nearest pillar beyond facing range, and test with no available local pillar. Compare the ring to the server's actual chosen landing, not just whether a flight occurred.
4. Grapple/Whale: hit a pillar top and side, hit your own pillar, hit a non-pillar obstacle, and face a pillar without a ray hit. Verify the intended pillar and existing fallback behavior. Keep range/cooldowns/uses unchanged.
5. Repeat during moving/closing pillars, flood/collapse and freeze/unfreeze. Test client streaming with a distant target and a late join. Log when geometry is missing rather than calling the preview correct. A ring can be stale for the cache interval plus replication/network delay.
6. Compare phone, controller, free mouse and shift-lock. Inspect actual ring/path pixels, clipping, safe area and frame rate. This package has only a geometry mock, so real visual verification remains open. Existing colors and ring/path drawing are reused, not redesigned.
7. Owner judges whether the preview makes choices clearer without misleading players. No improvement to enjoyment or item reliability is established until this comparison.

Rollback: remove/set false the attribute and restart the private session, or restore the saved original client Source. No server rollback, data change or asset deletion is needed. Earlier glove/spectator/skip/bot proposals are separate; none are adopted by using this package.

Combining proposals: the earlier glove proposal also replaces PillarItemsNov9Client Source. Do not stack full replacement files or overwrite one accepted candidate with another. If both are ever accepted, Tab must merge their focused diffs against the new current Source and repeat the combined playtest. Source guards intentionally refuse an already-modified client.


## v1013 revalidation

Supersedes the v1012 preview package, whose full server-oracle guard now fails. Published1013 changed PillarItemsNov9Server knockback code, but all seven extracted preview oracle sections remain byte-identical. The candidate client Source, selector oracle and23tests are unchanged. Only base metadata and full server-oracle hash were refreshed after those exact checks. This is not permission to bypass a guard for future unrelated changes. Recheck every guarded Source before use.
