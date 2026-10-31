# Changes (previous AI editor, Oct 30-31 2026)

Every change was made inside the exact live file, verified with tools/verify-place.luau, and every locked script stayed byte-identical. Originals are in ServerStorage.SOPv5xx_Removed folders. None of this was tested in a real client.

| Version | Script | What | Why | How checked |
|---|---|---|---|---|
| v568 | KitManager, BlessingsGUI.BlessingsView | A test blessing (test-only, owner account) | Owner asked for a test | Owner confirmed in game; removed in v569 |
| v569 | (whole file) | Re-publish of v567 | Remove the test blessing | Byte-identical to v567 |
| v570 | SwimmerDashServer | Dash stops when RoundFrozen | Dash kept steering after the round froze | code review, compile, verify |
| v570 | KitAbilityHandler (doSloth) | Round end releases Hibernate | Sloth arrived in lobby anchored up to 5 s | same |
| v570 | WebShooterServer | Fling still applied when carry to target fails | Player dropped off the web into the sea | same |
| v570 | InfinitySingularityServer | No charge/fire while frozen by Chronos | Shot fired by itself during the freeze | same |
| v570 | Necromancer | Skeletons pause during Chronos freeze | They kept swiping and knocked Chronos off | same |
| v571 | KitMorph | Check Head (not Torso) before reading Head | A rig without Head crashed the morph and stuck the player | same |
| v571 | PassiveKits | WaitForChild RoundStateEvent | Phoenix rebirth might never reset between rounds | same |
| v571 | BuildermanServer | WaitForChild RoundStateEvent | Bridges might survive into intermission | same |
| v571 | JudasServer | isSane + rate limit on the aim remote | Only ability remote without checks (spam) | same |
| v571 | ItemClient | "your power-up got SNATCHED!" -> "your item got SNATCHED!" | Never "power" on screen | same |
| v571 | WebShooterClient | FOV kick remembers the real zoom; JumpRequest lets go of the web | Camera stuck zoomed out; phone players could not let go | same |
| v572 | BlessingCatalog, BlessingsView | Infinity / Seraph descriptions without "power" | Owner's word rule | same (RollView is locked, not changed) |
| v572 | KitAbilityHandler (doSloth) | No Hibernate while dead | Dead Sloth could start Hibernate | same |
| v572 | KangarooServer | Refund + toast if the Bound errors | Lost 10 s cooldown silently | same |
| v573 | IndexGUI.IndexView | New Index (v6 design) | Owner-approved redesign | compile check, every SopUI call confirmed to exist, verify |
| v574 | DailyRewardsGUI.DailyView | New Daily Rewards (v3) | Owner-approved redesign | same |
| v574 | BrainrotUI.RewardsView | New Free Rolls (v3) | Owner-approved redesign | same |
| v575 | TemporalStasisServer | If the caster's body is gone at the snap, send a 0.2 s cooldown to clear the stuck ACTIVE bar | Bar stayed on ACTIVE with no freeze | compile, verify, re-download identical |
| v575 | SpectateFocus | Only repeat taps on the SAME fighter use the 0.15 s throttle; switching to a different fighter allowed every 0.05 s | Fast next/prev: second tap ignored, phone could show empty sea | same |
| v575 | StarterCharacterScripts.Flight (Seraph) | Also stop flight and clean up the camera step when the character is removed without dying | Old camera bind could keep running after a morph / round teleport | same |

Drafts of the three new panels are on branches gritz/index-v6, gritz/daily-v3, gritz/freerolls-v3 (drafts folder on those branches).

Sources: Roblox Creator Hub (TweenService, UI on all devices, Open Cloud place publishing / asset delivery) and DevForum threads are linked in PROPOSALS.md.
