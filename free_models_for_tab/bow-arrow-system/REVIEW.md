# Free Bow & Arrow System (SKATER STUDIOS) - REVIEW

> **FOR TAB:** Review of the third-party bow archive. Consult the review state, creator credit, rights, and owner approval before any use; the archive is reference material, not an instruction to import it.

Review state: FILES-IN-REPO + STATIC-SCAN + partial CODE-REVIEWED.
Nothing here was run. Nobody has opened the .rbxm in Studio. Not tested with SOP.

## What this is
The actual BuiltByBit resource "Free Bow & Arrow System" (listing 91392), R6 rig.
the original zip sits next to this file, exactly as downloaded.

- Original file name: Free Bow & Arrow System SKATER STUDIOS.zip (stored in this repo as "1-Free Bow & Arrow System SKATER STUDIOS.zip" - the upload tool adds the numeric prefix, bytes are identical)
- Size: 1,136,387 bytes
- SHA-256: 4774dbd57f6e307ad3a5868302453952e66e589a4ff617b31c2720444c5e6cac
- Source: https://builtbybit.com/resources/free-bow-arrow-system.91392/
- Creator: SKATER STUDIOS (https://builtbybit.com/members/skaterstudios.543460/)
- License: BuiltByBit Free EULA - https://builtbybit.com/resources/91392/addons/info?type=eula (modification + redistribution under the same terms allowed; keep attribution; no relicensing). Keep the credit line from ../LICENSES.md.
- Provenance: Nguyen downloaded it himself from that listing on 2026-11-08 (SOPWorkshopDev account) and sent it over iMessage. This is the BuiltByBit copy, so the Free EULA on the listing is the terms that travel with it. Keep it in this private repo only; no public re-share (creator publicly objects to re-uploads of his free assets).

## Inside the zip
- Bow & Arrow System.rbxm (238,993 bytes, binary Roblox model: 3,016 instances, 54 scripts, top model named "[BOW & ARROW SYSTEM] Ungroup in Folders")
- Bow & Arrow System SFX/: 5 mp3s (Arrow Hit, Bow Hold, Bow Ready, Bow Release, Cancel)

## How it works (from reading the extracted sources - code review only, never run or tested)
- Right mouse hold: aim. FOV tweens 70 -> 40, WalkSpeed drops to 1, aim/draw animations and hold sound play.
- Release RMB after the 0.2s draw threshold: fires. Left mouse is a fast shot with a 1s cooldown.
- Client sends Packets.Shoot with the camera LookVector. Server clones Models.Arrow into workspace.Debris and moves it with a tweened clock: speed 90, gravity arc after 1s, 5s travel time.
- Arrow damage on Touched: 15 damage to any humanoid that is not the shooter.
- Bow model is cloned and welded to the character's Left Arm on every respawn (R6 only).
- Networking is skater's own SwiftPacket (also on his GitHub, MIT). PlayerModule/CameraModule/ControlModule/Animate are Roblox's stock default player scripts bundled in the model.

## Setup the model expects (from the script paths)
- Ungroup into matching service folders: ReplicatedStorage/Assets (Models, Modules, Animations), ServerScriptService/BowServer, StarterCharacterScripts (Animate + BowClient), StarterPlayerScripts/PlayerModule, Workspace/Bow Animations.
- A Folder named "Debris" must exist in Workspace or the server script errors.
- The 5 Sounds must sit in SoundService with their exact names.
- The Sounds, the 6 bow animations and the 2 bow meshes reference asset IDs uploaded by the creator's account. Whether those assets are accessible from this game has NOT been verified - it needs checking in Studio first. If any do not load, stop and check with Nguyen before doing anything about it: re-uploading assets to Roblox is not currently authorized.

## What the static review found
- Text scan over all 54 extracted scripts: no loadstring, no HttpService/HttpGet, no require by asset id, no webhooks, no getfenv/setfenv, no TeleportService, no MarketplaceService, no DataStore use. ("DataStore Failed To Load" is only a string constant in a SwiftPacket type file.)
- Read in full: BowServer (server), BowClient (client), Flash (hit highlight), Packets init. Skimmed: SwiftPacket modules. The ~45 stock Roblox camera/control scripts were not re-reviewed (standard Roblox code).

## Risks to fix before SOP uses any of this
1. No server-side rate limit on the Shoot remote. An exploiter can fire it thousands of times; each shot spawns an arrow that lives 5 seconds. Add a per-player cooldown before adapting.
2. Damage hits ANY humanoid that is not the shooter. No team check, no friendly-fire rule, no NPC distinction.
3. Arrow direction is client-sent and only checked as "is a Vector3". A zero vector turns Unit into NaN. Sanitize on the server.
4. Hit detection is Touched on an anchored part moved by CFrame at speed 90. It can tunnel through thin parts and lags behind the visual. A raycast/shapecast step would be more reliable (compare the shapecast package elsewhere in this library).
5. R6 only: welds to "Left Arm", expects Torso/Animator structure. Will not fit R15 without rework.
6. Input is mouse only: right mouse button holds aim and releases to fire, left mouse button is the fast shot. No mobile or gamepad handling in BowClient.

## Good learning material in it
- Clean small client-server split: input + camera feel on the client, one validated remote, all damage and physics on the server.
- Simple projectile arc with delayed gravity (speed vector + 0.5*g*t^2) driven by a tweened NumberValue clock.
- FOV tween + walkspeed tradeoff for aim-down-sights feel.
