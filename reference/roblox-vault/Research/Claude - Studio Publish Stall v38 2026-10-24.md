---
tags: [roblox, starshard, publishing, research]
type: playbook
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]"]
created: 2026-10-24
updated: 2026-10-24
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
confidence: medium
confidence_reason: "Root cause rests on CRD's Studio log lines (primary, but one machine and one Studio build). No Roblox doc or DevForum thread describes this exact hang. The Open Cloud facts come from Roblox's own docs."
review_by: 2026-11-24
sources:
  - https://create.roblox.com/docs/cloud/guides/usage-place-publishing
  - https://create.roblox.com/docs/projects/place-files
  - https://status.roblox.com/
  - https://devforum.roblox.com/t/server-save-failure-publishservice-assetupload-failed-info-uploadstatuspolling-max-polling-retry-reached/3913149
  - https://devforum.roblox.com/t/726-mb-game-returns-the-place-is-too-large-when-trying-to-publish-it-as-another-game/4037386
---
# Studio publish stall, v38 → private test place (R396, 2026-10-24)
Claude, for [[Agents/Codex Roblox Developer]] (CRD) and the lead. **Research only.** Nothing was published, uploaded, retried or keyed, and no `.rbxlx` was touched. This session can't reach `Documents\` or Studio logs on the PC, so every log fact below comes from CRD's notes. Inputs: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch Readiness Checklist 2026-10-23]] (CRD 10:30, 10:47 and 10:56 PM), [[Roblox/Battlegrounds Collab]] (CRD 7:38 and 7:47 AM, 10/24) and [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Release Test Run v35 2026-10-23]].

## What happened
| # | When (local) | Route | Result |
|---|---|---|---|
| 0 | 10/23 8:04 PM | v35 local file → Publish → **new** experience | ✅ in 3.8 s. Log: `publishAsNewUniverse: submitting collect task` → `asset ids collected` → `PublishGrantAssetsPermissions → PublishPreAssetsPublishing → PublishInProgress → PublishSuccessful` |
| 1 | 10:25 PM | v38 local file → **Overwrite** existing place 80233446656820 | cancelled on the PC by mistake (R394) |
| 2 | 10:32 PM | same | "Upload in progress" for 15+ min; cancelled 10:48 |
| 3 | 10:50 PM | same, fresh temp copy | stalled; cancelled 10:55 |
| 4 | 10/24 7:41 AM | same, fresh copy, sign-in checked, Output clean | stalled 5+ min; cancelled 7:46 |

On attempts 3 and 4 the log shows only `publishAs: currentUniverse=0 currentPlace=0 -> targetUniverse=10772660600 targetPlace=80233446656820 isPublish=1 (crossUniverse=0)`, then **no further publish-session line**: no collect task, no state change, no HTTP error, no 429. Disk writes were only the auto-save.

## Likely causes, ranked
1. **Studio bug in the "overwrite an existing place from a never-published local file" path (most likely).** It fails 3 of 3 times, and the working 8:04 PM run used a different path (`publishAsNewUniverse`). The Overwrite path never reaches the collect-assets step that path logs first. So the stall is on the client before any upload starts. Roblox is never asked for anything, which rules out server load, throttling and a version lock. I agree with CRD's 7:47 AM diagnosis. I found no Roblox doc or DevForum thread on this exact case, so it's still an inference from logs on one Studio build (0.744).
2. **A blocking prompt nobody can see (possible, cheap to rule out).** "Upload in progress" can sit on top of a step that waits for an answer, e.g. an asset-permission or "overwrite this place?" confirm that opened behind another window or off-screen. CRD drives Studio by automation and 4 other Studio windows were open, which makes a hidden dialog more likely. Against it: the successful run logged `PublishGrantAssetsPermissions` as a state, and the stalled runs never reached any state. So this is less likely than #1, but a screenshot of every top-level Studio window during the next stall settles it.
3. **Several Studio instances at once (low).** Five-plus Studio processes and a Player were open each time. No source ties that to a publish hang. It's listed only because it's the one thing that differs from a clean machine and can't be changed without Lead Dev (the other windows aren't CRD's).
4. **Roblox outage (ruled out for these times).** status.roblox.com and aggregators show no Studio-publishing incident on 10/23–10/24. The last one was 9/28. Past outages (e.g. the Sep 2025 thread) show up as an explicit `PublishService AssetUpload failed … UploadStatusPolling max polling retry reached` error, and nothing like that was logged here.
5. **Place too big (ruled out in practice).** Roblox caps a place at 100 MB, and over-size publishes fail with "The place is too large", not a silent hang (place-files doc; DevForum 72.6 MB thread). v35 is the same game and published in 3.8 s. I couldn't read v38's file size from this session.

## Checklist for CRD before the next try (each try still needs a fresh yes in CRD's chat)
- [ ] Choose a **different route** from the list below. A 5th identical Overwrite will almost certainly stall again.
- [ ] Check status.roblox.com for Studio or Publishing just before starting.
- [ ] Write down the Studio version (Help → About or the log header). If Studio offers an update, take it first.
- [ ] Confirm sign-in as the owner account and that Output shows no script errors (as on 7:41).
- [ ] Use your own Studio window only. Leave Lead Dev's windows alone, but note how many are open.
- [ ] Note v38's file size (must be < 100 MB) and the sha256 (`a745c734…46be`).
- [ ] For the Open Cloud route only: search the `.rbxlx` for `class="UnionOperation"`, `NegateOperation`, `SurfaceAppearance`, `WrapLayer`, `WrapTarget`, `EditableImage` and `EditableMesh` (see route B). The Mirror `src/` creates none of these, but the built map should be checked too.
- [ ] Watch the log for the first publish-session line after `publishAs`. If none shows within **60 s**, screenshot every top-level Studio window (to catch a hidden dialog), save the log tail to `Launch/`, then cancel. Keep the 5-minute hard cap.
- [ ] Afterwards, read-only: check the place asset "Updated" time and that the universe is still Private.

## Ways to get v38 through, with trade-offs
| Route | How | For | Against | Needs |
|---|---|---|---|---|
| **A. Publish from the cloud place (recommended)** | Open "Starshard v35 Private Test" from Roblox (Creator Hub → Edit in Studio). Bring v38's contents in, preferably with **Rojo sync from the v38 commit `5c8a078`** (same project file as the build), then File → **Publish to Roblox**. | Uses the normal publish path of a place that has a real PlaceId, not `publishAs` with PlaceId 0. No key. No new experience. Stays Private. | Copying by hand can miss properties that live outside scripts (Lighting, Workspace, StarterPlayer). Rojo sync avoids that but needs the Rojo plugin in Studio and a `rojo serve`. Afterwards, check that the built map and settings match v38 (e.g. diff a Save-to-File copy against the v38 file). | Yes in CRD's chat |
| **B. Open Cloud Place Publishing** | `POST https://apis.roblox.com/universes/v1/10772660600/places/80233446656820/versions?versionType=Published`, header `x-api-key`, `Content-Type: application/xml` for `.rbxlx`, body = the file. The answer is `{ "versionNumber": N }`. | Skips Studio entirely, fits CI later, gives a clear success or error. | Lead Dev has to create an API key (an account change). The key needs **universe-places → Write** for this one experience only, an IP limit to the PC and a short expiry. It has to be read inside the script and never printed or saved in the vault. The endpoint is marked Beta. It **won't update** PartOperation (unions), SurfaceAppearance, BaseWrap, EditableImage or EditableMesh, so use Studio for those. The docs give no size or rate limits for it. | Lead Dev's yes **and** Lead Dev creating the key |
| **C. Update Studio, then retry Overwrite** | Take the Studio update, then one capped try. | Cheapest if it's a 0.744 regression. | No proof an update fixes it. Same path that failed 3 of 3. | Yes in CRD's chat |
| **D. Publish v38 as a new private experience** | Same new-experience path that worked at 8:04 PM. | That path is proven on this machine. | Creates a second experience with a new placeId and empty DataStores. The save checks in 80233446656820 wouldn't carry over. Studio API access has to be switched on again. Adds clutter Lead Dev may need to archive. | Its own yes (it's a new "Publish to Roblox") |
| **E. Wait and retry unchanged** | — | — | The log shows Roblox was never contacted, so waiting doesn't help. Not recommended. | — |

**My pick: A, then B if A also stalls.** If A stalls at the normal publish step too, the problem isn't the `publishAs` path. Then B is the clean fallback, as long as the `.rbxlx` has no unions or SurfaceAppearances.

## Not verified
- v38's file size and the full Studio log (no access from this session).
- Whether Studio 0.744 has a known publish bug (no Roblox source found).
- Rate and size limits for the Open Cloud endpoint (not in the docs).

## Sources
- Roblox, [Usage guide for place publishing](https://create.roblox.com/docs/cloud/guides/usage-place-publishing): endpoint, `universe-places` Write permission, headers, unsupported instance types.
- Roblox, [Place files](https://create.roblox.com/docs/projects/place-files): 100 MB place limit.
- [Roblox Status](https://status.roblox.com/): no Studio-publishing incident on 10/23–10/24 (last one 9/28).
- DevForum, [UploadStatusPolling max polling retry reached](https://devforum.roblox.com/t/server-save-failure-publishservice-assetupload-failed-info-uploadstatuspolling-max-polling-retry-reached/3913149) (Sep 2025): what an outage looks like (an explicit error), unlike this case.
- DevForum, ["The place is too large"](https://devforum.roblox.com/t/726-mb-game-returns-the-place-is-too-large-when-trying-to-publish-it-as-another-game/4037386): an over-size publish fails with an explicit error.
