# Survive On Pillars: current handoff for Droptop

Updated November 15, 2026, 8:54 AM America/New_York. Prepared by Instinct for Droptop, the owner's Grok Bot. Recipient updated November 15 at 9:04 AM America/New_York. This is a review branch, not a merge or a new Roblox publish.

## Expanded library

Start at [DROPTOP-START-HERE.md](DROPTOP-START-HERE.md) for the new fourteen-repository library, current 52-item data, source navigation, GUI/art ledgers and review workflow. This file remains the versioned release handoff.

## Start here, not at the old version labels

The current Roblox test game was rechecked as v1157, PRIVATE at the time above. Its downloaded binary matched the verified v1157 release byte for byte. This Droptop handoff and the v1157 source package supersede older version statements for this snapshot only. Always check again before future game work: another editor may have published since then.

`main` still has a v1109 export, while its root README and older handbook say v635. Neither is current game source. Do not use an old export or an unmerged trial as a game backup. This branch adds a current reference without deleting those historical files.

## Who is working on the game

The owner now wants this handoff addressed to **Droptop**, their Grok Bot, not Cursor. The owner reports that Cursor hit a usage limit immediately while Grok Bot remains usable. This is an account-experience report, not a verified allowance, plan or billing diagnosis. Historical filenames and the branch still include `Cursor` for compatibility; they do not name the current recipient.

- The owner makes the decisions. Repo access, a PR or this handoff is not permission to merge, upload assets, spend, read/write player data or publish Roblox changes.
- Instinct has been helping with code, source review, bounded checks, models and approved private game updates. Its capabilities are limited: it cannot run a real Roblox gameplay/client playtest. It can make and privately publish authorized changes, but compile checks, source comparisons and isolated engine tests do not prove that the game looks or plays right.
- Tab has worked on the game and its art. The owner reports that Tab is currently under maintenance and cannot work. That is the owner's current report, not an independently verified service status. Do not wait for Tab as if it were available, and do not assume it approved a change.
- Droptop, the owner's Grok Bot, is the current recipient for repo analysis and coding help. Start by reading this snapshot and reporting findings. Its actual test/build abilities depend on the owner's setup. No Studio access, Roblox credentials, game publishing ability or broader authority is granted here. Coordinate work through clear branches, diffs and owner decisions, not simultaneous whole-place publishes.

These roles explain the collaboration, not a claim that any one helper can finish all of SOP alone.

## Source package and how to use it

The web upload added numeric filename prefixes. The exact repository filenames are listed below; prefixes are not Roblox service names. The files inside the ZIP retain ordinary service paths.

- `6-SOP-v1157-CURSOR-SOURCES.zip`: sanitized, individual source files for all 528 LuaSourceContainers outside ServerStorage, under `scripts/` by Roblox service path. This includes disabled scripts; it is not a claim that all 528 execute.
- `15-SOP-v1157-REFERENCE-01.txt` through `26-SOP-v1157-REFERENCE-12.txt`: the same 528 sources in searchable plain-text blocks. Each block names the original service path, class and Disabled flag. These are reference bundles, not executable combined scripts.
- `7-SOP-v1157-SCRIPT-INVENTORY.json`: inventory of all 1,717 source containers, with class, Disabled flag, location, sanitized source hash and byte count. The 1,189 under ServerStorage are inventoried but their sources are excluded, because they include archives/templates, not the current execution base. A script inside a cloned Tool/template may run later, so location alone does not establish irrelevance. Ask for the particular template source if a diagnosis reaches one.
- Seven files numbered `8-` through `14-` ending in `.lua` expose the new item modules/server/client directly for easy review. Their canonical service paths appear in their filenames; the ZIP contains the same sources at ordinary paths.
- `4-SOP-v1157-CHECKS.md`: evidence coverage, limits and the latest exact source diff.

To unpack locally or in a cloud coding workspace:

```sh
python3 -m zipfile -e 6-SOP-v1157-CURSOR-SOURCES.zip current-v1157
```

This extracts source only. It does not build, launch or publish the Roblox game. The archive contains no installation hooks, dependencies or CI workflow.

### Redaction matters

These are reference copies, not deployable scripts. Owner names/account handles, emails and standalone numeric IDs of seven or more digits are redacted; those numeric IDs become `0`, including many asset IDs. This preserves private repository conventions but changes source bytes and asset references. Do not paste these placeholders into Roblox. The inventory hashes are for sanitized text, not the untouched source. Names such as `Tab` and `Instinct` identify the collaborators requested by the owner; personal life details and private conversations are not included.

No whole-place binary, API key, password, cookie, vault export or credential link is included. When an authorized change is eventually ready, a publisher must apply its small diff to a fresh untouched current place, never reconstruct a place from this ZIP or upload this redacted export.

## What was just published

### v1154: ordinary fixes and aiming

- Sprint follows server exhaustion immediately, including the request grace period.
- KillCam reacts to live ReducedMotion/ShowKillCam preferences; round intro cancels when camera/round preferences change.
- Seraph character/Animator binding ignores stale delayed results; Spectate uses bounded latest-target retries.
- Graphics handling uses `Explosion.Visible`, not invalid `Explosion.Enabled`, without changing explosion damage/force; Flash brightness respects ScreenFlash.
- Screen crosshairs removed. Thin white world-space guides preserve existing shot physics: Tank uses its existing parabola, Bubble Wand its existing direction/muzzle, Infinity a straight charged-shot guide, not target locking. Builderman/Phoenix/Web have relevant path previews.
- Lost focus/controller interruption cancels aiming; cancelled Tank touch release cannot fire; aim visuals reuse their pool safely. Hot Potato's hint skips already-bombed/Phantom targets.

### v1155: two GUI fixes

- QuestsOpen hides the kill feed while Quests is open and restores it on close.
- Item-use screen tint honors ScreenFlash=false.
- A proposed WaterRisingEffects change was rejected and stayed out. Do not assume every examined patch was published.

### v1156: 30 new items and test UI cleanup

The 30-item batch was added to the private place, including definitions/order mappings, seven source containers, a live `NewItemsNov15` switch and 30 saved Tools / 310 parts before server startup. Saving Tools before startup matters because RoundSystem takes a pool snapshot. Existing Index wiring uses the actual live Tools list; no separate invented Index catalog was added.

The new item art is primitive geometry assembled from the saved model definitions. The client uses anchored, nonphysical local visual clones for held motion; it must not animate welded physical parts directly. Existing animation/sound assets are reused. This is not a claim that each item has newly uploaded animation or audio assets.

The owner-visible `PreviewDensityLab_UNVERIFIED` comparison script is disabled, removing the "Preview quality lab (unverified)" test UI. Its source remains retained. Honest fake-reward disclosures in the separately protected Daily Spin tester preview were not renamed to imply real rewards.

### v1157: two reproduced bot item fixes

- Dash Sneakers had moved the bot before computing its attack lane, so a victim actually crossed could be missed while a lane ahead of the endpoint was checked. The handler now retains the original position for the lane test.
- Meteor Mitt had captured its origin after moving the bot, doubling the crater's forward offset. The origin is now captured before movement.

Only `ServerScriptService/LabItemsNov15Server` changed between v1156 and v1157. Player branches passed bounded nonregression controls. No range, power, shot physics, protected systems or art changed in this update.

## New-item source map

| Service path | Purpose |
|---|---|
| ReplicatedStorage/ItemSystem/ExtraDefs_OvernightNov15 | 30 definitions, presentation data, mechanics tuning, reused animation/sound aliases |
| ReplicatedStorage/ItemSystem/N15Shared | Shared pure math for aiming/projectiles/lanes/tethers |
| ReplicatedStorage/ItemSystem/Nov15ItemModels | Canonical primitive geometry and named held-motion definitions |
| ServerScriptService/NewItemsNov15Tools | Tool builder, safe joints/parts and grip transform |
| ServerScriptService/NewItemsNov15ToolsBoot | Live switch and Tool setup |
| ServerScriptService/LabItemsNov15Server | Server mechanics and effect lifetimes, existing item/defense integration |
| StarterPlayer/StarterPlayerScripts/LabItemsNov15Client | Input extensions, aiming, VFX, local held motion and owner self-movement |

Current source, not this prose, decides behavior. Handler keys, Tool names, ItemDefs mappings, current round state and existing defense utilities all need to agree. Do not create a parallel item, currency, blessing or reward framework.

## Avatar/art state: unresolved, not all fixed

All blessing avatars have not been cleared as repaired. Preserve existing designs, rigs, textures and identity. A separate offline Flash c6 Blender candidate improved a black shoulder patch, but a seam remains. That cumulative candidate includes geometry/UV/normal work; it is not accurately described as a normals-only change. It has no whole-avatar/native appearance clearance and is not uploaded or integrated. Some historically reported gaps were not reproduced in corrected offline probes; their cause remains unresolved.

The owner has not yet resolved the separate question of new repaired-avatar mesh uploads and moderation risk. The general request to publish completed items did not settle that question. Do not upload or replace avatar meshes based on this handoff.

For older design context, the separate unmerged [recovery handoff PR #7](https://github.com/wvk42mpcsf-rgb/sop-workshop/pull/7) has the longer item/GUI/avatar/reference history. Its older stop-state and version claims are superseded by this dated snapshot; its separate candidates must not be treated as current published code. Do not blindly merge historical PRs together.

## First review for Droptop

1. Read this document, source inventory and checks. Unpack the source ZIP or search the text bundles.
2. Map startup/handler registration, item-use authority, round/death/switch cleanup and client preference gates. Separate disabled/historical scripts from live sources before reporting duplicates.
3. Find a concrete defect with a reproducible path. Report current behavior, expected behavior, exact source path, minimum proposed diff, protection/lifecycle risks and what a test can actually prove.
4. Prefer small PRs with tests and clear limits. Do not say "all bugs fixed" from static review, compilation or a mocked fixture.
5. A real client/server pass is still needed on PC and touch: input, actual item grants, all 30 mechanics, collisions/network ownership, round/death transitions, Index display and visual quality. Repo/cloud checks alone do not replace it. The owner must judge the feel and visuals.

## Boundaries that remain in force

- PRs for review. No merging, force-pushing, direct main changes, repo visibility changes, collaborator invites or GitHub Actions/automation setup.
- No Roblox edits/publication, asset uploads, purchases or account access are authorized by this repo update.
- Keep Shop exactly unchanged. Protected saves/data, roll odds/pity, purchases/game passes, Battle Pass, round/pillar/water flow, center loot and locked HUD systems require the owner's specific approval for a change. See historical locked-script docs as a starting point, then verify current sources.
- Never read/write real player data for a test or issue test rewards to real players.
- Preserve private visibility. Before any later authorized publish: fresh full backup, verify current owner/place/version, minimal change on that exact baseline, whole-place/source/asset comparisons, no overwrite of a newer version, download/readback verification and a rollback path.
- A publish replaces the whole place. These redacted reference files are not a backup or publishing input.
