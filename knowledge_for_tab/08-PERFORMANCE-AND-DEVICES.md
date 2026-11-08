# 08 - Performance and device fit

> **FOR TAB:** SOP game-design reference. Use these ideas to inform your work, not as instructions to change the game; check the current project state and owner constraints before acting.

Added by [Instinct] on 2026-11-08 (second pass). This file is grounded in Roblox's own optimization documentation, not the video corpus: every technique below is labeled **[docs]** and links its source page. SOP-specific observations are **[instinct]** judgment calls about the **v635 repo snapshot (2026-11-02)** - the live game is newer (v747 on 2026-11-06) and may be newer still, so re-check the current game before acting on any of them.

Why this file exists: the six video topics teach design, but none of them cover "will this run well on a kid's phone." Roblox's own docs do. Mobile prioritization here is an assumption (Roblox play skews mobile; SOP's actual device mix is not measured in this repo) - confirm with the owner. A game that stutters or crashes on low-end phones loses exactly the players the retention work is trying to keep. [instinct]

## The 16.67 ms rule [docs]

At 60 FPS the whole frame budget is 16.67 ms. Scripts, physics, rendering and networking all share it. Code that takes 100 ms every frame caps the game at 10 FPS; run that code once per second instead and you get one visible stutter per second. Break long work into small pieces (`task.wait()`, spread across frames) and prefer event-driven code over per-frame checks. (Design for performance: https://create.roblox.com/docs/performance-optimization/design)

## Measure first: the toolkit [docs]

| Tool | Where | Shortcut | What it tells you |
|---|---|---|---|
| Developer Console | Studio + live client | F9 | logs/errors, memory breakdown, server health, script stats; launches the MicroProfiler |
| MicroProfiler | Studio + live client | Ctrl+Alt+F6 | per-frame compute breakdown; finds the exact spiking task |
| Performance Stats | client | Ctrl+Alt+F7 | memory, CPU, GPU, network, ping overlay |
| Debug stats | client | Shift+F1..F5 | render (F2), network (F3), physics (F4), summary (F5) |
| Scene Analysis | Studio | Window menu | which instances cost the most client/server resources |
| Network Simulation | Studio | Alt+S | fake latency/jitter/packet loss during playtests |
| Performance Dashboard | Creator Dashboard | - | real-game aggregates: client memory, frame rate, server heartbeat, crash rate over time |

Two measurement warnings [docs]:

- Studio skews numbers (it runs server and client together). Judge frame rate and memory from the real client, and judge memory on a real device: the Studio device emulator is fine for aspect ratio and controls but is not accurate for memory usage.
- Pick at least one baseline low-end device and test on it throughout development. Turn what you learn into hard limits for new content - the docs' own example is "stay under 1,000 draw calls and 1,000,000 triangles in the worst area."

## Budgets to know [docs]

- Server heartbeat is capped at 60 FPS for every game; lower means the server is overloaded. Check Server Jobs > Heartbeat > Steps Per Sec in the Developer Console.
- Server memory: total is about 6.25 GiB + 100 MiB x the most players ever connected at once, and it never shrinks when players leave. The docs advise keeping usage below 50% of that.
- Client crashes: some are normal; the docs advise investigating if the crash rate climbs above 2-3% on the Performance Dashboard, especially a jump right after an update.
- Load time: no built-in tool, but a stopwatch works. Measure before and after every optimization so regressions get caught. Studio Settings > Network > Print Join Size Breakdown prints the 20 heaviest instances at join.

(Identify performance issues: https://create.roblox.com/docs/performance-optimization/identify)

## The problem areas, and their fixes [docs]

All from Improve performance (https://create.roblox.com/docs/performance-optimization/improve) unless noted.

### Scripts

- Per-frame RunService events (Heartbeat, PreSimulation, PreRender...) are the classic trap: expensive work there runs every frame. Use them only when high frequency is essential (camera, snappy input); move everything else to events or slower loops.
- Spread heavy work across frames with `task.wait()`; use parallel Luau for heavy computation that doesn't touch the data model; native code generation is a one-line flag worth trying on hot server scripts.
- Call a method once, cache the value, overwrite later - don't re-call per frame.

### Memory leaks

- Connected events keep everything they reference alive forever. The worst leak: connections to Player objects and characters - the engine does not destroy them when someone leaves, so CharacterAdded-style connections pile up across hundreds of join/leave cycles on a long-lived server. Disconnect every connection, or turn on Workspace.PlayerCharacterDestroyBehavior.
- Tables that grow on PlayerAdded must shrink on PlayerRemoving.
- Watch in the Developer Console: growing LuaHeap, growing InstanceCount, and PlaceScriptMemory per script.

### Physics

- Anchor everything that doesn't need simulation.
- Keep adaptive physics stepping; fixed 240 Hz mode steps every assembly four times per frame.
- Collision fidelity: Default and Precise cost the most compute and memory. Small or decorative parts: Box. Disable collisions (CanCollide/CanTouch/CanQuery) on things that don't need them - the collision geometry still costs memory. Find expensive meshes with the Explorer filter `CollisionFidelity=PreciseConvexDecomposition`.

### Avatars, humanoids, NPCs

- Every Humanoid is expensive. Disable states an NPC never uses (Climbing etc.) with SetStateEnabled; static NPCs don't need a Humanoid at all - AnimationController is enough.
- Run NPC animations on the client, not the server.
- Instantiating or modifying characters constantly (respawns, morphs, size/scale changes) rebuilds FastClusters and shows up as long updateInvalidatedFastClusters tags in the MicroProfiler. Pool characters instead of destroying them; use Motor6D.Transform instead of C0/C1 for procedural motion.
- Moving skinned MeshParts in a model without a Humanoid force cluster rebuilds; the docs' workaround for meshes that move a lot is embedding a Humanoid in the model.

### Rendering

- Draw calls: identical meshes with identical textures batch into one call, so upload each mesh once and duplicate it in Studio. Importing a whole map at once creates duplicate asset IDs that don't batch. Decals, textures, particles and partial transparency don't batch; overlapping transparency forces overdraw.
- Shadows are expensive: disable CastShadow on small/far parts, disable Light.Shadows where it doesn't matter, keep light counts and ranges small.
- MeshPart.RenderFidelity = Automatic or Performance lets distant meshes simplify.
- Instance streaming plus LevelOfDetail SLIM on models (and Workspace.EnableSLIMAvatars) keeps crowded scenes cheap on weak devices.

### Networking

- Replicate on change, not per frame. Throttle input-driven remotes.
- Don't tween cosmetic motion on the server: it replicates every frame to every client and looks jittery anyway. Tween visuals on the client. Server-authoritative gameplay movement still belongs on the server - this guidance is about visual tweens only.
- VFX (explosions, splash bursts, spell blasts): the server only needs the location and the outcome; let each client build the visuals locally.
- Creating or destroying big instance trees at runtime (maps, complex rigs) is expensive replication; chunk it across frames.

### Load time and asset memory

- Instance streaming is the single biggest lever for join time and client memory (default on for new places). After enabling it, test join scripts: content may not exist on the client yet.
- Keep ReplicatedStorage lean: every client downloads all of it before playing. Free models are a classic silent source of bulk, and the docs warn that some Creator Store free models contain scripts that spawn thousands of extra instances and wreck join time. Audit before and after adding anything. (This is also the rule free_models_for_tab/ is built around.)
- ReplicatedFirst is for the loading screen only.
- PreloadAsync only what the first minutes need; provide a Skip Loading button if you preload a lot.
- Textures: memory depends on pixel count, not file size. Most UI images need 256x256 or less; 512x512 max unless it fills the screen. Upload each asset once - duplicate IDs load into memory twice.

## SOP-flavored audit checklist [instinct]

All conditional on the v635 snapshot; verify each in the current game first. None of this changes gameplay numbers - it is measurement and hygiene, and every fix still goes through the owner.

1. **Bots.** SOP has filler bots. Do their Humanoids have unused states disabled, and do their animations run server-side? The docs say both cost real compute.
2. **Pillars and water.** Collapsing pillars are moving physics assemblies; water effects are particles plus transparency over water - the two things the docs call out for draw calls and overdraw. Worth one MicroProfiler pass on a busy round (closing pillars active, many players) on a low-end phone.
3. **Morphs.** Blessing morphs are exactly the "frequent avatar instantiation/modification" pattern the docs flag for FastCluster rebuilds. Check whether morphs pool or rebuild per round.
4. **Per-round remote traffic.** Random items every 10 seconds, kill feed, timers: confirm remotes fire on change rather than per frame, and that tweens/VFX are client-side.
5. **ReplicatedStorage audit.** Run a lean audit plus a join-size breakdown print on the current game; the docs flag free models as a classic silent source of bulk. (Nothing from this workshop repo has been imported into the game - the libraries here are reference copies.)
6. **Baseline device run.** One real low-end phone, one full session: enable the Performance Stats view and the Developer Console from the in-experience settings menu (the Shift+F5 / F9 shortcuts are desktop-only). Note worst-area frame rate and memory, and write the numbers down as the budget for new content.
7. **Load-time stopwatch.** Time Play -> playable before and after the next few updates; investigate any jump.

## Sources

Fetched 2026-11-08:

- Improve performance - https://create.roblox.com/docs/performance-optimization/improve
- Identify performance issues - https://create.roblox.com/docs/performance-optimization/identify
- Design for performance - https://create.roblox.com/docs/performance-optimization/design
- Instance streaming - https://create.roblox.com/docs/workspace/streaming
