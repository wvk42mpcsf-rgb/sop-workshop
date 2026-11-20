# Prompt: make a NEW item the right way

Read docs/NOV12_CHANGES.md and templates/new-item/README.md first.

Make a new item called <NAME> for Survive On Pillars that <WHAT IT DOES in one sentence a 9-year-old gets>.
Use the 3 template files in templates/new-item/ (defs module + server script + client script) and rename everything from MyItem / Nov13 to this item.
- Tool in ServerStorage.Items with an invisible Handle + ONE MeshPart named N12Mesh (chunky cartoon model, bevels, bright colours, thin dark outline, no text/logos/faces).
- Every knock through _G.SOPItemsNov9.hit so % and the Shield work. Give bots a bot = {...} rule.
- Hit feel: white flash, hit-stop, then knockback; shake that grows with %; particles in the hit direction; sound on the server-confirmed frame, 3-4 pitch variants.
- Behind its own BoolValue switch in ReplicatedStorage (false = item not in the game).
- Balance: push no stronger than 58; a 0% player in the middle of a pillar must not get knocked off by one hit.
Don't touch odds, GUIs, blessings, prices or save data. Playtest solo + with bots, check Output, tell me what you tested.
