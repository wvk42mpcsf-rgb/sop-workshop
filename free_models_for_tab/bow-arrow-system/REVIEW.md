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
- Right mouse hold begins aim after 0.2 seconds, and only if MouseBehavior was LockCenter when the press began. FOV tweens 70 -> 40, WalkSpeed drops to 1, aim/draw animations and hold sound play.
- RMB release fires only when `State.Holding` is true, set by the Aim animation's Stopped event while aiming. The 0.2-second threshold starts aiming; it is not itself the fire-ready condition. Left mouse also has a 0.2-second hold threshold; its shot depends on the FastShot animation's `Shoot` marker. The one-second fast-shot cooldown is client-side.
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
- Initial pass read in full: BowServer (server), BowClient (client), Flash (hit highlight), Packets init. Initially skimmed: packet modules. The bundled camera/control/Animate scripts were not re-reviewed or authenticated against an official Roblox revision; familiar names are not a source-integrity check.
- 2026-11-09 follow-up: fetched the exact archive above from this private branch, verified its size/SHA-256 again, decoded model properties as inert data, and re-read BowServer, BowClient, Packets init and the complete `Packet` module. Selected `Time`, `Arrow`, state and event paths support the corrections below. No Luau, model, upstream test or game code was executed. Types/Signal/Task dependencies were not fully audited.

## Risks to fix before SOP uses any of this
1. **Transport budget is not shot eligibility.** BowServer has no per-player gameplay cooldown, draw-state, equipped/alive or attack-window check before spawning an arrow. The bundled Packet module does have an inbound byte budget: it charges at least 800 bytes per received buffer, rejects above 8,000, and clears the accounting in its Heartbeat-driven flush. A buffer can contain multiple decoded packets. That transport budget does not authorize each shot or enforce the client's one-second fast-shot rule. No throughput or exploit-rate measurement was performed; the old quantitative claim is withdrawn.
2. Damage hits ANY humanoid that is not the shooter. No team check, no friendly-fire rule, no NPC distinction.
3. Arrow direction is client-sent through `Packet.Any`; BowServer checks only `typeof(...) == "Vector3"` before reading `.Unit`. Nonzero magnitude and finite components are not checked there. Type acceptance is not a valid aim, origin, obstruction or shot-state policy. No malformed-input engine test was run.
4. **Touch events are not a CFrame-path query.** The arrow is anchored and moved by explicit CFrame assignments; its only hit listener is Touched. Official collision docs state that Position/CFrame intersection changes do not themselves generate Touched. Another physically moving object may still produce a touch event, so this is not a claim that every contact fails. The old wording about visual lag was unmeasured and is withdrawn. A separately designed sweep/overlap policy would need origin, initial-overlap, target and lifetime rules; the other experimental shapecast reference is not a drop-in fix.
5. R6 only: welds to "Left Arm", expects Torso/Animator structure. Will not fit R15 without rework.
6. Input is mouse only in BowClient, including the right-mouse LockCenter condition and animation-marker gate above. No mobile or gamepad handling appears in that file. Neither reference input style selects SOP's aiming policy.
7. **Clock cleanup is not arrow cleanup.** `Time.Parent = Arrow`, but the timeout schedules `Debris:AddItem(Time, 5)`, not Arrow. Only the touch handler explicitly destroys Arrow. Destroying a child clock does not destroy its parent; BowServer therefore supplies no explicit no-hit arrow timeout. An external workspace cleanup could change the outcome and was not established here. The prior claim that each arrow lives only five seconds is withdrawn.
8. **Target lookup can fail before cleanup.** The touch handler gets `Part:FindFirstAncestorOfClass("Model")`, then calls `Model:FindFirstChildOfClass("Humanoid")` without a nil guard. A part with no Model ancestor can error before setting Hit or reaching cleanup. A valid Model without a Humanoid still consumes/destroys the arrow. Distinguish world blocking from target eligibility before adapting.
9. **Character lifetime is unchecked in this handler.** `Player.Character` and its HumanoidRootPart are dereferenced without existence/alive checks. Respawn and removal need an explicit admission policy; no reproduction is claimed.
10. **Fast-shot listeners need attempt ownership.** Every StartFastAim registers a `Shoot`:Once listener. StopFastAim does not disconnect that listener; it only changes shared state and stops tracks. A listener left by a cancelled attempt can remain until a later marker. The shared FastAiming flag does not identify its originating attempt. Exact callback order, duplicates and engine track behavior remain runtime questions, not completed tests.

## Good learning material in it
- Small client-server split: input/camera presentation on the client and arrow movement/damage code on the server. Server location alone does not make a request valid; the remote checks and lifecycle gaps above remain.
- Simple projectile arc with delayed gravity (speed vector + 0.5*g*t^2) driven by a tweened NumberValue clock.
- FOV tween + walkspeed tradeoff for aim-down-sights feel.

## Primary API checks for the follow-up

- [Collision events](https://create.roblox.com/docs/workspace/collisions.md): Touched requires physical movement; explicit CFrame/Position intersection is not the same signal.
- [Debris](https://create.roblox.com/docs/reference/engine/classes/Debris.md): AddItem schedules destruction of the object passed to it.
- [Instance](https://create.roblox.com/docs/reference/engine/classes/Instance.md): Destroy affects the instance and its descendants, not its parent; ancestor lookup can return nil.

These API contracts explain why the source paths need review. They are not a Studio test of this archive. This remains partial static review of a third-party reference, not a current SOP diagnosis, a complete transport/security audit or permission to import, patch, upload or execute it.
