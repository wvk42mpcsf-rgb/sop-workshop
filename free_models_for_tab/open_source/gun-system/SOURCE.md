# gun-system (JonathanKwak) - FILES-IN-REPO, STATIC-REVIEWED (light)
- Source: https://github.com/JonathanKwak/gun-system (default branch main, last push 2025-06-28)
- License: MIT, Copyright (c) 2025 JonathanKwak. Full text in LICENSE next to this file. Keep it with any copy.
- Retrieved 2026-11-08 as the repo zip. Files here are byte-for-byte copies: config.lua, gun_client.lua, gun_server.lua, README.md (upstream), LICENSE.
- What it is: configurable hitscan and projectile gun kit, R6 and R15, mobile input, server-side damage validation.
- Dependency NOT included: FastCast (third party, used for projectile mode). Check its license before use.
- Author's own caveats (from upstream README): older code, "not a drop-and-go system", designed for Roblox Studio and the author's kit (Sensei's Gun Kit on the Creator Store, rights not checked here).
- Light static scan done (text search only, nothing run): no loadstring, no HttpService, no require-by-asset-id, no webhook or discord strings in these files.
- Not tested. Not verified with SOP or with moving pillars.
- Why it is here for Tab: a readable example of a client/server weapon split: the client fires and raycasts, the server validates the hit before applying damage. The projectile mode shows an arrow-like arc through FastCast. Candidate idea for a ranged tool; fit with SOP is an open question.
