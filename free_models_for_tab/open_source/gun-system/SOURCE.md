# gun-system (JonathanKwak) - FILES-IN-REPO (all 5 upstream files) + pinned archive
> **FOR TAB:** Provenance note for bundled third-party reference files. This does not approve running or importing them; use the companion review and verify rights and owner approval first.

- Source: https://github.com/JonathanKwak/gun-system (default branch main, last push 2025-06-28)
- License: MIT, Copyright (c) 2025 JonathanKwak. Full text in LICENSE next to this file. Keep it with any copy.
- Retrieved 2026-11-08 as the repo zip. Files here are byte-for-byte copies: config.lua, gun_client.lua, gun_server.lua, README.md (upstream), LICENSE.
- COMPLETE UPSTREAM: ../upstream_archives/7-gun-system-e36c6dc.zip, repo at commit e36c6dcca687b8b00d0e9b4a9ef4b4f32ddfb004 (numeric prefix is an upload artifact). The loose files here are the whole upstream repo, so nothing in the repo itself is missing. What is missing is outside it: the Template tool, the spring module and FastCastRedux, which the code requires from game.ReplicatedStorage.Modules. It will not run without them.
- What it is: configurable hitscan and projectile gun kit, R6 and R15, mobile input, server-side damage validation.
- Dependency NOT included: FastCast (third party, used for projectile mode). Check its license before use.
- Author's own caveats (from upstream README): older code, "not a drop-and-go system", designed for Roblox Studio and the author's kit (Sensei's Gun Kit on the Creator Store, rights not checked here).
- Light static scan done (text search only, nothing run): no loadstring, no HttpService, no require-by-asset-id, no webhook or discord strings in these files.
- Not tested. Not verified with SOP or with moving pillars.
- Why it is here for Tab: a readable example of a client/server weapon split: the client fires and raycasts, the server validates the hit before applying damage. The projectile mode shows an arrow-like arc through FastCast. Candidate idea for a ranged tool; fit with SOP is an open question.
