# Prompt: upgrade Banana Peel, Bubble Wand, Trampoline

Read docs/NOV12_CHANGES.md in sop-workshop first (sections 0, 3, 4, 5, 6).

Upgrade 3 items in Survive On Pillars: Banana Peel, Bubble Wand, Trampoline. They are Tools in ServerStorage.Items (attribute Opt123Nov12 = true), behind ReplicatedStorage.Options123Nov12. Right now they use old models and old code. Match the quality of Soap Bar, Shockwave Orb, Shield and Rocket Ride.

Current code:
- Banana Peel: core item in ReplicatedStorage.ItemSystem.ItemDefs (kind "throw"), run by ServerScriptService.ItemHandler + StarterPlayerScripts.ItemClient.
- Bubble Wand: ItemDefs (kind "lab"), run by ServerScriptService.LabItemsR4Server + StarterPlayerScripts.LabItemsR4Client.
- Trampoline: ReplicatedStorage.ItemSystem.ExtraDefs_Movement, run by ServerScriptService.MovementItemsServer + StarterPlayerScripts.MovementItemsClient.

For EACH item:
1. MODEL: one clean chunky cartoon MeshPart named "N12Mesh" inside the Tool (the hotbar draws its 3D icon from it). Bevels, bright sunny colours, thin dark outline. No text, logos, faces or decor. Keep the same hold size and grip.
2. ANIMATION: a snappy R6 use animation (wind-up, release, follow-through).
3. BEHAVIOUR:
   - Banana Peel: throw or place it. Whoever steps on it slips and slides FAR in the direction they were moving, with a spin and a "SLIP!" pop.
   - Bubble Wand: a bubble traps the first enemy it touches and floats them up and OFF the pillar for about 2 s, then pops.
   - Trampoline: place on a pillar top. Anyone who steps on it (owner too) launches high with a boing; enemies are also pushed away from the centre. Pops after 3 bounces or 8 s.
4. HIT FEEL on every hit: white flash 3-5 frames, hit-stop 3-7 frames, THEN knockback; camera shake that grows with the target's %; particles in the hit direction; target flinches; sound on the server-confirmed frame with 3-4 pitch variants (0.92-1.08).
5. Every knock goes through _G.SOPItemsNov9.hit (or CombatUtil.isProtected + _G.SOPItemHandler.pushItem) so % and the Shield work. Bots must use them too (bot = {...} in the def).

Don't touch: odds, pity, the roll screen, gamepasses, DataStore keys, prices, blessings, any GUI. Keep changes behind ReplicatedStorage.Options123Nov12. One item at a time, playtest each (solo + with bots), check Output for errors, and tell me exactly what you tested.
