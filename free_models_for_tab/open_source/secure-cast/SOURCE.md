# Secure-Cast (1Axen) - FILES-IN-REPO (core src only), STATIC-REVIEWED (light)
- Source: https://github.com/1Axen/Secure-Cast (default branch main, last push 2024-10-21)
- License: MIT, Copyright (c) 2023 Axen. Full text in LICENSE next to this file. Keep it with any copy.
- Retrieved 2026-11-08 as the repo zip. Copied byte-for-byte: LICENSE, README.md, src/init.lua, src/Settings.lua, src/Simulation/init.lua, src/Simulation/Bullet.lua, src/Utility/Physics.lua. Not copied: docs, example, Draw/Voxels/Snapshots/Benchmark utilities, Dispatcher. Get them from the source URL if needed.
- What it is (author's description): a server-authoritative projectile system for Roblox. Projectiles are simulated with physics (drop, modifiers) on the server.
- Light static scan: only HttpService:GenerateGUID (ids). No loadstring, no require-by-asset-id, no webhook or discord strings in the copied files.
- Not tested. Not verified with SOP or moving pillars. Some files here require files that are not copied (it will not run from this folder alone).
- Why it is here for Tab: arrow flight is a projectile arc. This is a worked example of simulating projectiles with gravity and modifiers on the server, which is the part a bow needs. Candidate idea only.
