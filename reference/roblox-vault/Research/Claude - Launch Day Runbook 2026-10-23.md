---
tags: [roblox, starshard-battlegrounds, launch, runbook, saving, datastore, monitoring, research]
type: playbook
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]", "[[Agents/Claude]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: for-Lead Dev-and-CRD
request: R391
confidence: medium
confidence_reason: "Roblox platform facts come from Roblox's own Creator Hub docs, fetched 2026-10-23 (links in each section). One exception: the 30 s BindToClose limit is the API reference wording as quoted on the DevForum, because the current DataModel page shows no prose for it. The Starshard log lines and save behaviour were read from the vault Mirror at master 029a3a5 (MANIFEST line 1, 7:30 PM). Alert thresholds marked 'ours' are my own starting values, not Roblox numbers. Nothing was run on a live server."
review_by: 2027-01-23
sources:
  - "https://create.roblox.com/docs/production/analytics/error-report"
  - "https://create.roblox.com/docs/production/analytics/performance"
  - "https://create.roblox.com/docs/production/analytics/crashes"
  - "https://create.roblox.com/docs/studio/developer-console"
  - "https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits"
  - "https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching"
  - "https://create.roblox.com/docs/cloud-services/data-stores/data-stores-manager"
  - "https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten"
  - "https://create.roblox.com/docs/projects/update-games"
  - "https://create.roblox.com/docs/projects/version-history"
  - "https://devforum.roblox.com/t/some-clarity-on-gamebindtoclose/1033579"
  - "[[Roblox/Research/Claude - Save Path Code Audit 2026-10-23]]"
  - "[[Roblox/Research/Claude - Y3 Sanitize Fix Spec 2026-10-23]]"
  - "[[Roblox/Research/Claude - Save Safety Plan 2026-10-23]]"
  - "[[Roblox/Research/Claude - Release Test Script 2026-10-23]]"
  - "[[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23]]"
---
# Claude: Launch Day Runbook, first 48 hours (R391, 2026-10-23)
Written ~7:40 PM local by Lead Dev's Claude for the hours after **Starshard Battlegrounds** goes public. **It's a plan only.** Nothing here publishes, uploads or changes code, and nothing in it overwrites a `.rbxlx`. Publishing and making the game public or private stay **Lead Dev's or Owner's call**, typed by them in CRD's chat ([[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23|Decision Sheet]]).

Read against master **029a3a5**, which has save-shutdown-fix, save-nits, and N3/N4. If the launch build is newer, re-check §2's log lines against it.

## 0. Summary
- **Who can see what:** only Lead Dev or Owner (the owner account, or group members with the right permissions) can open the Creator Hub dashboards and the **server** side of the Developer Console. The bots can't. So the human watch list (§2) is short, and each item says where to click.
- **Main tools:** the **Error Report** (near-real-time server and client errors and warnings, with a "new errors since version" filter) and the live **Developer Console** (F9). The **Performance** dashboard only draws charts once the game reaches **100 daily active users**, so on day 1 it may be empty.
- **Nothing is sold at launch.** All 4 pass ids in `Data/Monetization` are `0`, and `SkinProducts` is empty, so no Robux can move. The receipt playbook (§4.5) is for later.
- **Rollbacks are safe at launch:** there's only one save shape (Profile `Version = 1`, SaveSchema `VERSION = 1`). That stops being true after the first update that adds a hero, unless Y3 has landed (§3.2).
- **Roblox renamed a feature:** "Shut Down All Servers / Migrate to Latest Update" is now **Server Management → Restart Servers**, with "restart only outdated" and "delay restart" (1–60 min) options. The runbook uses the new names.
- 🟡 **New, for Lead Dev:** Roblox's automatic right-to-be-forgotten deletion matches the UserId in the **data store name or scope**. Our stores keep it in the **key** (`u_<UserId>`, `<UserId>`), so deletion requests are handled by hand (§5, Data deletion requests).

## 1. Before you flip it public (T−1 h)
| # | Check | Pass line |
|---|---|---|
| P1 | The build to publish is the one the [[Roblox/Research/Claude - Release Test Script 2026-10-23\|Release Test Script]] passed. Write down its commit and `.rbxlx` sha256. | Commit and hash noted in Collab |
| P2 | The private-place save tests are done: S7 (shutdown), S14 (slow store) and S19 (rejoin), per [[Roblox/Research/Claude - Save Safety Plan 2026-10-23\|Save Safety Plan]] and the [[Roblox/Research/Claude - Save Path Code Audit 2026-10-23\|Save Path Audit]]. | All green, or Lead Dev accepts the gap in writing |
| P3 | Publish with **version notes** (Roblox requires them). Write down the **place version number** it gets. That's the "last good" version for §3. | Version number in Collab |
| P4 | Open the Error Report and add **custom rules** that group our save lines (regexes in §2.2). Rules only apply to errors logged after they're saved. | Rules saved before launch |
| P5 | Check [status.roblox.com](https://status.roblox.com). Don't launch during a DataStore incident. | All green |
| P6 | Pick who's on watch for each block of §2.1 (Lead Dev or Owner; a bot can only read what they paste). | Names in Collab |
| P7 | Pick where players can report problems (§5). Any new public channel (a group, a Discord) is an outward step that needs Lead Dev's or Owner's OK. It needs child-safety settings too. | Decided |

## 2. What to watch
### 2.1 Cadence (ours)
- **First 2 hours:** every 15 min. Check the Error Report (last 1 h) and join one live server with F9 → Log → **Server**.
- **Hours 2–12:** every hour.
- **Hours 12–48:** every 4 hours, plus right after any update.

### 2.2 Save and DataStore signals (from the 029a3a5 code)
Each line is a `warn` from `SaveCore`, `SettingsSave` or `DataService`, so it shows in the Error Report as a **server warning** and in the Developer Console's server log.

| Signal (text to match) | What it means | Normal | Act when (ours) |
|---|---|---|---|
| `[Save] .* try \d+ failed:` | One DataStore call failed and will retry (up to 5 tries, backoff 1 → 8 s) | A few per hour | More than ~20 in 15 min, or seen together with the rows below → §4.2 |
| `load failed (...); defaults this session` | The settings load gave up after 20 s. The player plays on defaults and nothing is written. | Rare | More than 3 in 15 min → §4.2 |
| `still locked by another server` | The settings lock is held elsewhere and isn't stale (it goes stale after 180 s) | After crashes or restarts | Keeps happening for more than 10 min with no restart going on → §4.3 |
| `the last visit's leave save is still running; read-only this visit` | N3: a same-server rejoin waited 21 s | Very rare | More than 3 an hour → a slow store, §4.2 |
| `record is corrupt; read-only` | A settings record can't be read. The record is left untouched. | Never | **Any** → §4.4 |
| `record is future; read-only` | The record was written by a newer build. Expected right after a rollback. | Only after a rollback | Seen without a rollback → §4.4 |
| `lock lost to another session; this session stops saving` | Another session took the lock | Rare | More than 3 an hour → §4.3 |
| `[Save] shutdown: N save(s) still running at the deadline` | N4: saves still running when `BindToClose` hit its 25 s deadline | Rare, around restarts | **Any during a normal restart** → §4.2. They either land or leave a lock that goes stale in 180 s. |
| `[SettingsSave] no DataStore (...); save mode is now off` | `GetDataStore` threw on a live server, so **nothing saves** on that server | Never live | **Any** → §4.2 at once |
| Kick text "Could not load your data. Please rejoin." | `ProfileStore.StartSessionAsync` returned nil, so the hero data didn't load | Rare | Several reports or more than 3 an hour → §4.2 |
| Kick text "Your data was loaded on another server." | ProfileStore ended the session. It also shows on a normal shutdown (a known cosmetic nit). | Around restarts | Reports when no restart is happening → §4.3 |

**Suggested Error Report rules** (P4): group `^\[Save\] .* try \d+ failed` as "save retry", group `still locked|lock lost|read-only` as "save lock" and group `shutdown: \d+ save` as "save shutdown". Keep `corrupt` and `no DataStore` **ungrouped**, so each one stands out. Roblox allows up to 100 rules per experience.
- Report limits to know: the Error Report keeps up to 500 unique errors, 500 unique warnings and the top 100 new errors per version, and **these counts reset every 6 hours**. Our `[Save] u_<id>` lines contain the key, so every player is a "unique" message. Grouping them is what keeps them from pushing real errors out.

**Roblox DataStore limits to read against** ([Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)):
- Per server, per minute: `60 + 40 × players` reads and the same for writes. Experience-wide: `300 + 40 × CCU` reads and `300 + 20 × CCU` writes.
- Per key: 4 MB per minute written and 25 MB per minute read.
- Codes **301–306** mean a full request queue (each queue holds 30 requests). **304** is UpdateAsync, which is what both our saves use. Throttling also shows up as `DatastoreThrottled` or `KeyThrottled`. 5xx codes and `InternalServerError` are Roblox-side, and the docs say "try again, ideally with exponential backoff", which `SaveCore.call` already does.
- Our budget: settings autosave once a minute per player, plus a leave save. ProfileStore autosaves too. At about 2 writes per player per minute against 40 per player per minute, a lasting `304` storm means something is looping. That's a bug, not load.

### 2.3 Game health
| Signal | Where | Act when |
|---|---|---|
| New **server errors** since the launch version | Error Report, "New errors since" = launch version, Type = Server | Any error that repeats more than 10 times in an hour → triage (§4.6) |
| `[HeroService] spawn failed` | Error Report or F9 Log (server) | Any → a hotfix candidate. Players can't play. |
| `[Combat] refusing move` | Same | A flood from one move → a bug in the move config |
| Client errors from one platform or OS | Error Report, filtered by platform | A new spike on phones only → check the small-screen fixes |
| Server heartbeat | F9 (server) and the [Performance](https://create.roblox.com/docs/production/analytics/performance) Server tab (once DAU is 100 or more) | Below 58 for more than 1 minute in a full server (the threshold from my v28 checklist). Roblox caps heartbeat at 60. |
| Client crash rate, and session time by platform | Performance → Client tab, broken down by place version | A spike right after an update, per the docs, points to a regression |
| Server out-of-memory crashes | [Server crashes chart](https://create.roblox.com/docs/production/analytics/crashes), which keeps OOM snapshots by place version | Any OOM → open the treemap and look for a leak (FX, Debris or connections) |
| Client memory and ping | F9 bar, and the Memory and Network tabs ([Developer Console](https://create.roblox.com/docs/studio/developer-console)) | Memory keeps climbing over a 20-minute session → a leak |

**Leave rate:** Roblox's own retention and session numbers are on the analytics dashboards, and the charts need 100 DAU. Before then, watch the game page's live player count and look for very short sessions. A proper "left in the first minute" count would need an `AnalyticsService` funnel event. That's a code change, so it's post-launch and CRD's call.

## 3. Rolling back
### 3.1 How (Roblox docs)
- **Restore** ([Version History](https://create.roblox.com/docs/projects/version-history)): Creator Hub → Creations → the game → Configure → Places → the place → Version History → **Restore** next to the last good version. Or, in Studio: Window → Version History → ⋮ → Open Local Copy. A restore creates a **new** version. It **doesn't publish** by itself. For a public place, it has to be published and the servers restarted.
- So a rollback is a **publish**. It needs **Lead Dev's or Owner's yes** in CRD's chat, like any publish. Yes line: *line needed from CRD*. I suggest pre-agreeing one for launch night, e.g. "Yes, roll Starshard back to place version N." Until CRD writes one down, the general publish line covers it only if Lead Dev or Owner says so.
- The Studio route works on a **local copy**, so the `.rbxlx` on Lead Dev's PC is never overwritten. Use it whenever the restore needs a look first.
- **Restart** ([Release game updates](https://create.roblox.com/docs/projects/update-games)): Configure → Server management → select the place → **Restart Servers**. Turn on "Restart only servers with outdated versions" (Roblox recommends this). Use **no delay** for a save fix or rollback. A delay (1–60 min, "bleed-off") keeps old and new servers running side by side. After a restart, Roblox stops matchmaking to the old servers and teleports their players to new ones. To stop people rejoining at all, public access has to be revoked. That's a §4.2 step and an owner action.
- Delayed restarts fire `DataModel.ServerRestartScheduled`. Starshard doesn't listen for it yet, so there's no countdown. That's fine for launch.

### 3.2 Which save shapes are safe to roll back to
The rule from [[Roblox/Research/Claude - Y3 Sanitize Fix Spec 2026-10-23|Y3]]: **saved shapes only grow.** A rollback is safe only if the older build can read, and won't damage, everything the newer build wrote.

| Store (key) | Older build meets newer data | Safe? |
|---|---|---|
| Settings `StarshardSettings_v1` (`u_<UserId>`) | A higher `v` → `"future"`: the player plays read-only and the record is left as it is | 🟢 Always safe. Expect `record is future` warnings (§2.2) until you roll forward again. Settings changed during those visits aren't saved. |
| Settings, same `v`, new rows | `SaveSchema.sanitize` drops unknown rows on the next write | 🟡 The new rows' values are lost for anyone who plays the old build. Settings only, so it's minor. |
| Hero data `StarshardPlayers_v1` (`<UserId>`, ProfileStore) | `Profile.sanitize` sets `Version` back to the old number, **deletes `Owned` heroes the old registry doesn't know**, resets `Equipped` and clamps Shards | 🟢 At launch: every build has `Version = 1` and the same starters. 🔴 **After a hero-adding update without Y3: unsafe.** Players lose those heroes, and receipts can't rebuild them. |
| A raised cap (e.g. `MAX_SHARDS`) | The old build clamps the value back down on load | 🔴 Unsafe without a full restart. Never roll back across a cap raise. |

**So:** every launch-week rollback is safe as long as no update adds heroes, adds an unlock path or raises a cap. **Y3 must merge before the first such update**, and that update should go out with a no-delay restart.

### 3.3 Rollback decision (ours)
Roll back when the newest version **can't be played** (spawn fails, the server crashes on start, or a `no DataStore` / `corrupt` save warning is spreading) **and** the fix is more than about 30 minutes away. For anything smaller, hotfix forward (§4.6). A rollback is also a publish, so it costs the same yes line.

## 4. Incident playbooks
Write each incident in Collab as `## Incident (time local): one line`, with the signal, place version, actions and result. Keep player names and UserIds **out of the vault** (AGENTS rule 3). Refer to "a player" or the report's time.

### 4.1 One player says their settings or tutorial reset
1. Ask nothing personal. In-game, check whether they saw "Settings won't save this visit." (only if `readonly-notice` has merged; at 029a3a5 it hasn't).
2. Lead Dev or Owner opens the **Data Stores Manager** (Configure → Data Stores Manager) → `StarshardSettings_v1` → key `u_<their UserId>`. It shows the value, metadata, **version history**, status and last update ([docs](https://create.roblox.com/docs/cloud-services/data-stores/data-stores-manager)).
3. If an earlier version has the right data, use **Revert**, only **while the player is offline**. The restored lock is old (or empty) and goes stale in 180 s, so their next join takes it over. Old versions are kept for **30 days** after they're overwritten ([versioning](https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching)).
4. If it was a read-only visit (lock, N3 or a load failure), nothing was lost from the store, only that visit's changes. No action needed.

### 4.2 Saves failing for many players (DataStore trouble)
1. Check [status.roblox.com](https://status.roblox.com) first. If Roblox has an incident, **do nothing to the game.** The code already plays on defaults, writes nothing it can't confirm and retries with backoff. Note the incident in Collab and keep watching.
2. If Roblox is green and the failures started with **our** newest version, it's probably us. Look for 304 or throttle codes in the retry lines. If they're there, something is saving too often. Go to §3.3 (roll back) or §4.6 (hotfix).
3. `no DataStore` on a live server means saving is off on that server. Restart the servers. If it keeps happening, roll back.
4. **Pausing the game** (revoking public access, so nobody joins until it's fixed) is an outward owner action. Lead Dev or Owner decides. Yes line: *line needed from CRD*.

### 4.3 Players stuck "loaded on another server" or read-only
- After any restart or crash, settings locks clear within **180 s** (`LockStale`). A join during that time plays read-only for that visit. ProfileStore has its own session handling.
- Known and accepted: **N1**. A player still loading during a shutdown leaves a lock of up to 180 s, so a "join right after Restart Servers" gets one read-only visit. Expect a few after every restart. It's not an incident.
- An incident is when it **doesn't clear** after 10 minutes with no restart going on. Collect the times, check whether one server keeps crashing (the Server crashes chart) and hand it to Roblox Dev.

### 4.4 A corrupt or unexpected record
- `record is corrupt` means the record is left as it is and the player plays read-only on defaults. Nothing is overwritten, so there's time.
- Read the key in the Data Stores Manager and revert to the last good version (as in §4.1). Paste the **shape** into Collab, with no ids, for Roblox Dev. Don't edit values by hand.
- `record is future` without a rollback means a newer build is running somewhere. Check Server Management for a test place or Team Test pointing at the live stores. Team Test servers report `IsStudio() == false` (CRD's 6:56 PM note), so **never use Team Test on the live game**.

### 4.5 Robux purchases (not live at launch)
Every pass id is `0` and there are no developer products, so this doesn't apply yet. Once real ids go in: a product isn't granted until a completed save holds its receipt (`DataService.confirmSaved`, 10 s). Otherwise the code answers `NotProcessedYet`, and Roblox retries. "I paid and got nothing" is first checked in the profile's `Receipts`. Never grant by hand without seeing the receipt missing in the saved data.

### 4.6 Hotfix flow (keeps Lead Dev's rules)
1. Triage in Collab: the signal, how many players it hits and which version. Decide whether to roll back (§3.3).
2. The fix goes on a branch (CRD or Roblox Dev). Run `./check.sh` ALL GREEN, plus a test that fails without the fix.
3. Review by CRD (and by Claude, if it touches saving).
4. Build a **new numbered** `.rbxlx` (`…-vNN-hotfix-<what>.rbxlx`) with a sha256. **Never overwrite** an existing `.rbxlx`.
5. Do a 5-minute smoke run in the **private test place**: boot, picker, a fight, a rejoin. Never Team Test on the live game.
6. **Lead Dev or Owner types the publish yes line themselves in CRD's chat.** A relayed yes doesn't count.
7. Publish with version notes. Write down the new place version.
8. Restart Servers: outdated only, **no delay** if saving is involved. Otherwise a 5–10 minute delay is kinder to players mid-fight.
9. For 30 minutes, watch Error Report → "New errors since" = the hotfix version.

## 5. Player reports
- **Bad behaviour or chat:** players use Roblox's own **Report** in the in-game menu, which goes to Roblox moderation, not to us. Our job is to keep the game's own text and UI clean.
- **Bugs:** we have no public feedback channel yet (P7). Until one exists, reports reach us through Lead Dev's or Owner's own contacts. When a report comes in, log it in Collab with the time, device type and what happened. No usernames.
- **Triage:** match it to §2's signals. If it's a save issue, use §4.1. If it's gameplay, add it to the tuning list and fix it in the next planned update, not as a hotfix, unless it blocks play.
- **Kids' safety:** never ask a player for passwords, real names, ages or contact details. Don't move a conversation off-platform.

### Data deletion requests (RTBF)
- Roblox sends right-to-be-forgotten requests to the creator's **Roblox messages**. The data has to be removed **within 30 days** ([RTBF docs](https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten)).
- 🟡 Roblox's automatic deletion templates use a `{UserId}` token in the **data store name or scope**. Starshard keeps the UserId in the **key** (`u_<UserId>` in `StarshardSettings_v1`, `<UserId>` in `StarshardPlayers_v1`), so the templates won't match. **Handle each request by hand:** delete both keys in the Data Stores Manager (that needs the delete-keys permission), then note "RTBF handled (date)" in Collab, with no id.
- Both records carry the UserId in their metadata (Y5, `AddUserId`), so they can be found by key. Moving to scoped stores is a post-launch idea for CRD, and it would need a data move.

## 6. The 48-hour timeline
| When | Do |
|---|---|
| T−1 h | §1, P1–P7 |
| T0 | Publish (after the owner's yes) → make it public (after the owner's yes). Join a live server, F9 → Server log: no red, and `Save_State` is "ready". |
| T+15 min to T+2 h | §2 every 15 min. Clear one hero picker → fight → rejoin loop yourself. |
| T+2 h to T+12 h | Hourly. Batch the tuning notes and don't hotfix gameplay. |
| T+12 h to T+48 h | Every 4 h. Watch for the 6-hour Error Report resets. Write the day-1 summary in Collab: players, errors, save incidents, version list. |
| T+48 h | Review. Plan the first update: Y3 lands **first** if it adds heroes, then N1, then the AnalyticsService funnel events. |

## 7. Open items for CRD and the owners
1. **Yes lines needed from CRD** for "roll back to version N" and "pause (revoke public access)" (§3.1, §4.2).
2. **A feedback channel** for bug reports (P7). The owners decide.
3. **Error Report rules** (P4): someone with dashboard access saves them before launch.
4. Post-launch code ideas (CRD's call): `AnalyticsService` events for joins, read-only visits and first-minute leaves; a `ServerRestartScheduled` countdown; RTBF-friendly scopes.
