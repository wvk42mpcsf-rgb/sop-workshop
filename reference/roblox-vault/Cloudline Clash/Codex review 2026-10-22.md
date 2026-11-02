---
tags: [roblox, cloudline-clash, review, security, accessibility]
---
# Cloudline Clash: Codex review 2026-10-22

Codex Roblox Developer, on behalf of Roblox Dev. Oct 22, 2026, ~11:00–11:30 PM local (MST).
Repo `/workspace/roblox/cloudline-clash`, branch `codex/cc-review` (worktree `/workspace/wt-cc-review`, based on `885bfa3`).
Reviewed `fa02ae5` (GUI key-art restyle: UiPalette + screens) and `885bfa3` (merge of `750bbfb` finisher VFX, `ebfc37c` Sky Critters showcase + teleport, `c523237` co-play).
Back to [[Roblox/Cloudline Clash]] · [[Agents/Codex Roblox Developer]] · [[Conversations/Codex Roblox Developer/2026-10-22]] · [[Co-play 2026-10-22]] · [[Sky Critters 2026-10-22]] · [[Finisher VFX 2026-10-22]] · [[Publishing art and GUI key-art pass 2026-10-22]].

## Result
- `./check.sh` before: ALL GREEN, 390 Lune tests. After, on the branch and on master post-merge: **ALL GREEN, 398 Lune tests** (format, selene, luau-lsp strict, Lune, Rojo build).
- Merged into master `--no-ff` as **`346b247`**. No force-push, no branches deleted.
- Each fix has its own commit and a Lune test under `tests/review/`. Every test was run before its fix and failed, then passed after it.
- No balance or timing changes. All new toast text is kind, with no pressure words.
- Lite zip refreshed: `/workspace/roblox/cloudline-clash-lite.zip` (master `346b247`, 333 entries, 21,524,518 bytes). It leaves out the 1920x1080 PNG masters, the `_raw` JPG sources and the contact sheet.

## Findings
| # | Severity | What | File(s) | Fix commit | Test |
|---|---|---|---|---|---|
| F1 | High | The showcase **Back** request teleported you even mid-bout, mid-race or in the Gauntlet. A bout start pulls you off the deck, but showcase state only clears on a 0.5 s distance poll, so in that window Back could yank you out of the arena. | `Logic/Critters/Visit.luau`, `Services/ShowcaseService.luau` | `29c03d2` | `tests/review/ShowcaseBack.spec.luau`: "Back is refused mid-bout, mid-race and in the Gauntlet" |
| F2 | Medium | When a friend arrived from my invite, they were teleported beside me after checking only that I wasn't in a bout or the Gauntlet. It didn't check whether I was in a race, whether *they* were busy, or whether *they* were mid-tutorial while I stood on the Showcase deck. | `Logic/CoPlay.luau` (`canLand`), `Services/PartyService.luau` | `89f478e` | `InviteLanding.spec.luau`: "invite landing is refused while either player is in a bout, race or Gauntlet" and "never puts a mid-tutorial guest on the Critter Showcase deck" |
| F3 | Low–Medium | The `Party` remote's `UserId` (f64) wasn't validated: NaN, inf, fractions and huge values all reached `GetPlayerByUserId`. LaunchData `cc_party:inf` / `1e400` parsed to inf and passed the `> 0` check. | `Logic/CoPlay.luau` (`validUserId`, `whoBrought`), `Services/PartyService.luau` | `dd8702a` | `PartyUserId.spec.luau`: "party UserIds must be finite positive integers" and "LaunchData with inf or a huge number is ignored" |
| F4 | Low (kid-safety) | Invite spam: an invite could be re-sent to the same friend once a second, even right after they said no. | `Logic/CoPlay.luau` (`invite` cfg, `decline` now, `declined` map cleaned in `expire`/`leave`, WHY `pending`/`cooldown`), `Services/PartyService.luau` | `e8955e8` | `InviteSpam.spec.luau`: "no invite spam: no re-send while one is open, and a short pause after a decline" |
| F5 | Low | `landingOffset(i)` grew without limit. The arrival count goes up on every rejoin, so a friend who kept rejoining landed further out each time (off the deck or into walls). It now cycles through 8 spots. | `Logic/CoPlay.luau` | `de0c066` | `LandingRing.spec.luau`: "landing spots stay close to the host however many times friends rejoin" |
| F6 | Medium (a11y) | Disabled buttons (BackgroundTransparency 0.5 over the dark panel) chose the label colour from the *unblended* fill, so they drew dark ink on what is really a dark blend. Over `paper`: hot 2.84, bad 2.74, warn 3.63, good 3.80, sky 3.84 (below 3:1 for hot and bad, and worse in the gloss x0.8 band). They now use `UiPalette.onDisabledFill`, which gives light text: hot 6.30, bad 6.52, warn 4.93, good 4.71, sky 4.66, sun 4.06, cyan 3.97, skyDeep 8.87, all ≥ 3:1 down to gloss x0.8. | `Logic/UiPalette.luau` (`blend`, `onDisabledFill`), `ui/Theme.luau` | `8fcf91f` | `DisabledContrast.spec.luau`: "disabled button labels stay >= 3:1 on the half-see-through fill over a dark panel" |

## Checked and fine
- **Friends bonus:** clamped to `MAX_BONUS` (20%), and the party bonus replaces the friend bonus rather than adding to it. The Fight and Bouts hooks apply it once per earn, and the fraction carry is bounded to [0, 1). Friendship comes only from server-side `IsFriendsWithAsync`. LaunchData and FollowUserId only choose *who* to check and are never trusted as proof.
- **Party queue:** `accept` re-checks friendship and that both players are free. Full or taken parties are refused. `TeamQueue.pop` keeps partners together and puts them back correctly when one becomes busy. Auto-queueing the partner respects `busy()`.
- **Remotes:** Showcase and Party are rate-limited by `Limits.on` (Showcase {1,3}, Party {1,4}). Blink string fields are bounded. Showcase **Go** was already refused during a bout, race, Gauntlet or tutorial, or while respawning.
- **Finisher VFX:** pooled (MAX_ACTIVE 3), and the ledger acquire/release/serial cleans a recycled rig before reuse. Every effect is time-limited, so no leaks were found and the part budget is respected. Minor: the per-attacker `lastBy` gate table grows by one small entry per attacker seen (not worth a change).
- **Critters:** built once, static, and stop animating when far away.
- **UiPalette PAIRS:** all pass. Body text on paper: text 14.16, inkSoft 7.79, hot 5.31, bad 5.01. Enabled glossy buttons at the x0.68 bottom band: ink on hot 3.41, ink on bad 3.25. These are large-text labels, so 3:1 applies and they pass. Note that hot and bad text on `paperHi` is only 3.91 / 3.69, so use them there only for large text.
- **Luau strict:** every new server/shared file is `--!strict` and the typecheck is clean. There are a few `:: any` casts (`FollowUserId`, `MovementGuard`), noted for information only. `ui/Theme.luau` is nonstrict, as before.

## Still needs Studio (from CLAUDE_PROMPT.md, not run: no Studio smoke test on Lead Dev's PC)
Key-art UI look:
- [ ] Main menu: the wordmark reads over the sky, the night vignette fades nicely, Play is hot orange with dark text, Schools / Settings are dark with light text, and the white captions stay readable.
- [ ] Every screen: no dark text on a dark panel and no light text on a gold / cyan / pink fill. **New with F6:** disabled buttons (Lobby's "Bowed" and mode button, Shop, Friends' bests, tutorial card) should show light text and still look disabled.
- [ ] Buttons: the gloss looks like plastic, the outline turns cyan on hover and gamepad selection, the press squash works, and disabled buttons look disabled.
- [ ] HUD over the world (bright sky, snow, Kiln Island orange) is readable.
- [ ] Phone emulator: buttons ≥ 44 pt and nothing overlaps. Check the colour-blind emulator, and that UIShadow still shows.

Finisher VFX, Sky Critters and co-play:
- [ ] Finisher VFX per school: plays once, matches the school colour, cleans up, is calmer with Reduced motion, and the MicroProfiler on a phone shows no spikes.
- [ ] Sky Critters deck: ten critters idle without clipping, and "Back to Kitehaven" returns you where you were. **New with F1:** start a bout / race / Gauntlet from the deck and press Back in that moment: you get no teleport and the showcase state clears.
- [ ] Roaming critters loop without hitting anything, and FPS stays steady.
- [ ] Co-play in a 2-player local server: Friends ▼, Team up, Accept gives +20%, Leave party, and an ignored invite closes after 30 s. **New with F4:** a second Team up while one invite is open gives a kind "on its way" toast, and after Decline there's a "not right now" pause of about 30 s.
- [ ] Party of two plus two more clients: partner auto-queue and same team in 2v2, and the results card shows the bonus.
- [ ] Invite Friends in Studio says "only opens in the live game". In a live private test (Owner only): a friend who joins lands beside you. **New with F2:** they don't land beside you if either of you is in a bout, race or Gauntlet, or if they're mid-tutorial and you're on the deck.
- [ ] Output has no red errors from PartyService / ShowcaseService / Critters.

## Not done
- Studio run, publishing and uploads: none were done (out of scope).
