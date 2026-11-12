# Prompt: pre-launch cleanup (ONLY after the owner says OK)

Read docs/NOV12_CHANGES.md section 8 first.

Before the public launch, DISABLE (set Disabled = true and move into ServerStorage.PrelaunchRemoved_Nov13 — don't delete) these test-only things:
- ServerScriptService: SOPTestItemGiver (/ti), SOPTestItemCycle (/tc), ShieldTestNov12, ItemFXTestNov12, SOPTestGuiEHelper (if present)
- StarterPlayerScripts: SOPTestLogView, ItemFXTestNov12Client, SOPTestGuiEClient (if present)
- The keypad-9 auto playtest inside PillarItemsNov12Client / PillarItemsNov12Server (turn it off with a flag, don't rip out the item code)
- Chat/dev commands: /resetdata, /givepotion, /n9, DevKitGrant, and noisy [Nov9]/[N12] debug prints (search docs/SCRIPT_INDEX.md and the scripts for them)

Then:
1. Search every script for "PlaceId ==" test checks and test user checks and list them (don't change them, just list).
2. Make sure no player can give themselves items, money, rolls or blessings by chat.
3. Playtest a full round with bots: items drop every 5 s, % works, water kills, results screen shows.
4. Report a list of everything you disabled with its old location, so it can be put back.
Don't touch odds, pity, gamepasses, DataStore keys, prices or GUIs.
