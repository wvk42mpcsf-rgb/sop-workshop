# AI item meshes

Nguyen approved the AI-generated item models. Upload each one as a Model (Open Cloud Assets API, FBX or GLB, one MeshPart plus a texture). Then put the numeric id in `asset_ids.lua` under the underscore slug. `0` keeps the procedural parts. Paste that file into Studio as `ReplicatedStorage.ItemSystem.AssetIds`.

Speed Soda, Angel Wings, Ice Wall, and Meteor Strike have no model yet. Bubble Shield stays on the procedural emitter because its uploaded model is weak. Those five slugs are `0` in `asset_ids.lua`. The in-game bubble is a VFX dome around a small emitter.

The FBX is Z-up, 1 unit tall, centred on the ground, with -Y forward. Roblox is Y-up and faces -Z. `Roster20Tools` applies that correction when an id is set. Nothing here is uploaded.

| Tool | Slug |
| --- | --- |
| Bonk Hammer | bonk-hammer |
| Boom Blaster | boom-blaster |
| Punch Glove Gun | punch-glove-gun |
| Thunder Staff | thunder-staff |
| Stomp Boots | stomp-boots |
| Rocket Dash | rocket-dash |
| Grapple Hook | grapple-hook |
| Bounce Pad | bounce-pad |
| Blink Crystal | blink-crystal |
| Banana Peel | banana-peel |
| Snap Trap | snap-trap |
| Spring Mine | spring-mine |
| Fake Item Box | fake-item-box |
| Giant Potion | giant-potion |
| Bubble Shield | bubble-shield |
| Speed Soda | speed-soda |
| Angel Wings | angel-wings |
| Ice Wall | ice-wall |
| Meteor Strike | meteor-strike |
| Tornado Fan | tornado-fan |
