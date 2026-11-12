# Nov 11-12 overnight + morning changes (SOP Test, PRIVATE) - read me first, Instinct

Newest version: **v1109** (built on v1108 <- v1107). Everything below is behind a ReplicatedStorage BoolValue switch:
set it false = that change is off and the game behaves like before. Nothing was deleted: cut items were SHELVED in ServerStorage.

## Item pool right now (22 items in ServerStorage.Items)
- Owner's 5: Soap Bar, Hover Board, Decoy Duck, Bridge Roll, Rolling Log
- Keep list remade overnight (new one-mesh Blender models): Shockwave Orb, Swap, Leaf Blower, Grapple Plunger, Boomerang,
  Star Shower, Big Gust, Snow Globe, Shuffle, Whale Call
- Shield (OG Shield, front barrier, remade)
- New overnight: Warp Pearl, Rocket Ride, Fishing Rod
- Back this morning (v1109, OLD models + old code, NOT upgraded yet): Banana Peel, Bubble Wand, Trampoline

52 other items were shelved in ServerStorage.ShelvedItems_Nov12 (older shelf: ServerStorage.ShelvedItems_Nov9).
Each item Tool has a one-mesh MeshPart named N11Mesh or N12Mesh (the real model) plus an invisible Handle.

## Switches (ReplicatedStorage BoolValues)
| Switch | What it does |
|---|---|
| ItemModelsNov11 / ItemModelsNov12 | new item models |
| ItemFXNov11 / ItemFXNov12 | new hit FX + use animations (22 anims, EgorV-style hit juice) |
| AnimsNov11 | Nov 11 animation pass |
| GuiFixNov11b | GUI positioning fixes |
| NewItemsNov12 | Warp Pearl, Rocket Ride, Fishing Rod (off = tools move to ServerStorage.NewItemsNov12_Off) |
| ItemIcon3DNov12 | hotbar slots show a 3D still of the item's real N11Mesh/N12Mesh (no more letter tiles) - v1108 |
| Options123Nov12 | Banana Peel, Bubble Wand, Trampoline in the pool (off = back to ShelvedItems_Nov9) - v1109 |
| InviteGuiNov12 / LoadingNov12 | Invite Friends GUI + loading screen previews |

## New scripts (nothing locked was edited)
- ServerScriptService.PillarItemsNov12Server, StarterPlayer.StarterPlayerScripts.PillarItemsNov12Client,
  ReplicatedStorage.ItemSystem.ExtraDefs_Nov12 (auto-loaded by ItemDefs' ExtraDefs hook) - the 3 new items
- ReplicatedStorage.ShieldBarrierNov12Lib - Shield barrier (5 R6 anims: Raise, Hold, Block, Break, Lower)
- ServerScriptService.Options123Nov12Switch - the Options123Nov12 switch
- Edited: StarterPlayer.StarterCharacterScripts.BackpackUI (v1108, 3D hotbar stills; only active when ItemIcon3DNov12 is true)
Copies of these are in live-v1109/ in this repo.

## New items (player-facing)
- WARP PEARL (Rare, 2 uses): throw it in an arc, you blink to the pillar top it lands on and bump anyone there. Works mid-fall, so it can save you.
- ROCKET RIDE (Epic, 1 use): hop on a firework and steer it for 2.6 s; ram a rival for a big knock. Jump to hop off. Must start on a pillar.
- FISHING ROD (Rare, 1 cast): cast into the water from the edge, wait for the bite, reel up a random item (Common/Rare/Epic only, never Legendary). Get bumped and the line snaps.
Bots use all three.

## Tested vs NOT tested
Tested in a real client (PC test client, low FPS, rounds with bots): Shield front barrier; Warp Pearl teleports + mid-fall saves;
Rocket Ride rides + rams; Fishing Rod catches, dry-cast refund, line snap; 0 server errors from the Nov 12 scripts.
NOT tested: phone/touch feel, multiplayer with real players, R15, Shield vs Rocket ram, low-FX mode,
the v1108 3D hotbar icons, the v1109 Banana Peel / Bubble Wand / Trampoline, and the new models/FX of the keep list in a real round.

## Still to do (owner's asks)
1. Upgrade Banana Peel, Bubble Wand, Trampoline to the keep-list standard (N12Mesh model, R6 use anim, synced VFX/SFX, hit juice).
   Targets: peel = slip + big slide; wand = bubble traps target and floats them off the pillar ~2 s; trampoline = launches anyone who steps on it, pushes enemies out, pops after 3 bounces / 8 s.
2. Crosshair + knockback feel (owner said still lacking).
3. Remove test-only scripts before launch (SOPTestGuiEClient / SOPTestGuiEHelper, test item givers, debug commands) - owner OK needed.

## Hit standard (every item hit)
White flash on target 3-5 frames -> hit-stop 3-7 frames (8-12 on big launches) -> knockback after the freeze;
camera shake grows with damage %; particles in the hit direction; target flinches; ~15% bounce on attacker;
sound on the server-confirmed frame, 3-4 variants, pitch 0.92-1.08; water-splash KO finish.
Knockback = base x (1 + %/100) x 0.6, cap 999%. % per hit = round(4 + push x 0.14), clamped 3-20. Only water kills.

## Never touch
Roll odds, pity, RollView, gamepasses, DataStore keys, prices, blessings' rigs. Say "blessing", never "power".
