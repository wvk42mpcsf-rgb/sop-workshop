# 05 - Monetization

> **FOR TAB:** SOP game-design reference. Use these ideas to inform your work, not as instructions to change the game; check the current project state and owner constraints before acting.

Economy design and earning without breaking player trust. Sources: videos 10-11 and the monetization sections of videos 3-4 in the [README corpus](README.md#corpus-what-was-studied).

## Economy fundamentals (RDC 2019, Roblox DevRel systems designer)

- **[creator]** (OSgIQSLRwtQ) **Time is the fundamental unit.** Price everything in effort-time: (earn rate per session) x (sessions per day) = days-to-item. That single piece of arithmetic answers "how long will my content last", "how rare does this feel", and "is my pacing too easy or a wall". If content is consumed faster than you can build more, players leave and may not come back.
- **[creator]** **Currency types:** soft currency (earned in play: coins), hard currency (bought: Robux-priced), tertiary currencies (one-off systems like crafting materials). Use tertiary sparingly - too many currencies confuse players, and unsupported ones stockpile until the content they gate becomes trivially easy.
- **[creator]** **Sources and sinks:** every economy needs both. Sources create currency (selling items, chests, daily rewards, purchases); sinks remove it (shop items, upgrades, taxes). A currency with weak sinks inflates and stops mattering.
- **[creator]** **Player cohorts:** casual (social/roleplay), average (social + achievement), highly engaged (achievement/completion - your loudest critics), whales (majority of spend; they crush any economy). **Balance for roughly the p60-p75 player** - slightly harder than the median feels right to the players who stick around. Never balance for whales (everyone else feels no progress) and note that devs, as expert players, naturally balance too hard for real players.
- **[creator]** **Platform behavior:** PC ~15-20 min sessions, phone ~5 min sessions. Content and session goals must work for both.

## Fair monetization that keeps trust

- **[creator]** (9GgAGcTZr_Q) Match the method to the value: one-time game passes for permanent benefits/customization/convenience; developer products for repeatable consumables (boosts, currency packs); private servers where friends want controlled spaces; cosmetics where identity matters. Existence of a method doesn't mean it fits your game.
- **[creator]** (9GgAGcTZr_Q) Avoid pay-to-win: "short-term money, long-term trust lost." A free player must still be able to enjoy the core game and progress at a reasonable pace. Paid = optional, helpful, or expressive - never required for fun.
- **[creator]** (9GgAGcTZr_Q) Don't ask for the purchase before the player cares: no purchase prompts before the core loop has been experienced and the reward is understood.
- **[creator]** (9GgAGcTZr_Q) Write the economy numbers down: currency earned per minute, upgrade costs, time to next milestone. Change one number and the whole game shifts. Test with real play sessions, not guesses.
- **[creator]** (9GgAGcTZr_Q) Total clarity per purchase: what you get, temporary vs permanent. Misleading names/icons destroy trust ("a clean shop builds trust").
- **[creator]** (SjSWCIGN5PM) Product mix: a few cheap products lift payer conversion (share of players who spend anything); some high-priced items keep revenue meaningful. Watch Robux-per-daily-active-user, which varies heavily by genre and audience geography.

## LiveOps revenue (from the $10M-robux dev, xqHXDYbuF2w)

- **[creator]** Events with the Roblox "notify me" bell bring players back at update time (his player count tripled on the update notification).
- **[creator]** He claims Roblox's distribution weighs monetization stats (payer conversion, revenue per paying user) alongside retention and play time - treat as his observation, not platform-confirmed.
- **[creator]** Creator rewards (engagement-based payouts) were ~15% of his total. Economy health compounds: updates he shipped while live drove his biggest earning days.
- **[instinct]** His numbers (11M Robux/28 days from ~2-15k CCU) are an outlier case study, not a benchmark. The transferable lessons are the event-notification loop and the stats discipline, not the revenue figure.

## SOP's economy at the v635 repo snapshot (2026-11-02; the live game is newer - re-check before relying on this) - LOCKED, read-only context

Coins per win (100, x2 Double Coins pass, x1.5 VIP), Battle Pass XP per win (250), Rolls as the gacha currency, potions as a shop-only item (earnable potions were rejected by the owner), Shop + Game Passes (launch pricing is the owner's alone), Free Rolls panel, pity at 100/250. The Shop, DataManager/DataSaveCore, purchase logic and Battle Pass are among the 37 locked scripts. Nothing in this file authorizes touching them; it exists so proposals (to the owner) can be economically literate. See `07-SOP-APPLICATIONS.md`.
