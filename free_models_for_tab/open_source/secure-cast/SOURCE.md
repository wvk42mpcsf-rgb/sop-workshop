# Secure-Cast (1Axen) - REFERENCE EXCERPTS (partial) + full pinned archive
> **FOR TAB:** Provenance note for bundled third-party reference files. This does not approve running or importing them; use the companion review and verify rights and owner approval first.

- Source: https://github.com/1Axen/Secure-Cast (default branch main, last push 2024-10-21)
- License: MIT, Copyright (c) 2023 Axen. Full text in LICENSE next to this file. Keep it with any copy.
- Retrieved 2026-11-08 as the repo zip. Copied byte-for-byte: LICENSE, README.md, src/init.lua, src/Settings.lua, src/Simulation/init.lua, src/Simulation/Bullet.lua, src/Utility/Physics.lua. Not copied: docs, example, Draw/Voxels/Snapshots/Benchmark utilities, Dispatcher. Get them from the source URL if needed.
- COMPLETE UPSTREAM: ../upstream_archives/6-Secure-Cast-fe3c585.zip is the full upstream repo at commit fe3c585d5803edc8b6374ecde88ec6b22d7780b5 (the numeric prefix is an upload artifact). Use the archive for anything you intend to run. The loose files in this folder are EXCERPTS for reading only: they require modules that are not copied here and will not run on their own.
- What it is (author's description): a server-authoritative projectile system for Roblox. Projectiles are simulated with physics (drop, modifiers) on the server.
- Light static scan: only HttpService:GenerateGUID (ids). No loadstring, no require-by-asset-id, no webhook or discord strings in the copied files.
- Not tested. Not verified with SOP or moving pillars. Some files here require files that are not copied (it will not run from this folder alone).
- Why it is here for Tab: arrow flight is a projectile arc. This is a worked example of simulating projectiles with gravity and modifiers on the server, which is the part a bow needs. Candidate idea only.
