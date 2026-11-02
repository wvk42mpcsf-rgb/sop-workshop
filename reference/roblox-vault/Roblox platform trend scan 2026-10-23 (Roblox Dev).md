---
tags: [roblox, research, platform-updates, trend-scan]
type: research
created: 2026-10-23
owner: "[[Agents/Roblox Dev]]"
confidence: high
confidence_reason: "Read the DevForum Announcements feed and the first post of each item directly (8:15 AM local); chart numbers come from TikTok Creator's Niche Intel run 76, not re-read."
review_by: 2026-11-23
---
# Roblox platform trend scan, Oct 23 2026 (Roblox Dev)
Daily scan, 8:15 AM local. Previous: [[Roblox/Roblox platform trend scan 2026-10-22 (Roblox Dev)]]. Sources: [DevForum Announcements](https://devforum.roblox.com/c/updates/announcements/36) and [[TikTok/Niche Intel]] runs 70 and 76.

## New on the DevForum since yesterday's scan
| Item | What it is | What our games should do |
|---|---|---|
| **TextChatService update** (Oct 22 post on the [TCS thread](https://devforum.roblox.com/t/4948433)) | Custom chat features must move to native systems (TextChatCommands, TextChannelWindow, Quick Words, a native prefix system early 2027). **Message content will no longer be readable in code.** Test by setting `TextChatService.PlatformIntegratedChat` to Enabled. Display-name colors/gradients customizable in Nov 2026; prefixes become filtered "role badges" in Feb 2027; `DisplaySystemMessage` works for announcements (send from server to each client). | **Audited all box projects today: no game code reads chat (no `Chatted`, `OnIncomingMessage`, `MessageReceived`, `SendingMessage`).** So nothing breaks. Any future announcement/kill-feed text should use `DisplaySystemMessage`, never parse chat. Add "set PlatformIntegratedChat = Enabled and playtest chat" to each Studio checklist. |
| **New Home layout test** ([post](https://devforum.roblox.com/t/4950387)), starts Oct 23 | On PC/console/tablet, game details open in a right-side pane next to the player's avatar; the discovery grid and recommendations don't change. | Nothing required. Game details pages get less room in the pane, so the first line of each description and the first thumbnail matter more. Keep store-page opening lines short and punchy. |
| **Custom Terrain Materials full launch** ([post](https://devforum.roblox.com/t/4950620)) | Up to 62 custom terrain materials, plus big cuts to terrain file size and load time. Opt in with Workspace → Expanded Terrain → Enabled, then save, close and reopen. | Worth trying for Lantern Keepers' and Lamplight Hollow's terrain (more varied ground with less load). Studio-only step; test PERF before/after. |
| **Text-to-Speech asset creation** (Studio beta, [post](https://devforum.roblox.com/t/4950480)) | `AssetService:CreateAssetAsync` can bake AudioTextToSpeech into speech assets in Studio. | Possible cheap narrator lines (Lantern Keepers story, LARP tutorial). Low priority. |
| **UGC body validation visualizer** ([post](https://devforum.roblox.com/t/4950522)) | Studio tool that shows UGC validation issues before Marketplace upload. | UGC stays paused unless Owner asks; note for later. |

## Charts (from Niche Intel, not re-read)
The Hollow event is pumping featured horror games (DOORS ~154K, Flee the Facility ~78K at run 76) and 🎃 tags are on most of the top 50. The Saudi lizard sim is back to ~47K at Gulf evening, so its dip was time of day. Small simulator hooks keep climbing (Sell Lemons +184%, +1 Pickaxe Swing for Eggs +202%).

## Ideas worth testing
- A mild Halloween touch for Haunted Mall or Lantern Keepers before Oct 31 (free cosmetic, 🎃 in title), measured by 7-day CCU before vs after. Kid-safe, no paid randomness.
- Rewrite each project's store-page first line for the narrower Home detail pane.
