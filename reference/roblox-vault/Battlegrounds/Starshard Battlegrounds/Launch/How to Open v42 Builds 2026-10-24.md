# How to open the v42 builds (2026-10-24)

These are private test builds made by Codex Roblox Developer (Grok Bot). They have **not** been uploaded or published, and the private place 80233446656820 was not changed.

| Build | File (on the box) | sha256 | What's in it |
|---|---|---|---|
| **v42b (newest)** | `/workspace/launch/v42/starshard-battlegrounds-v42b-combined-d4d6b3c.rbxlx` | `679f326ace23d9f8cf351f1271f4ce33d32675629596c451dec888ee5ed38226` | v42a + R472 (AJU ragdoll, atomic decoder) + R473 (place protection), all new flags OFF |
| v42a | `/workspace/launch/v42/starshard-battlegrounds-v42a-combined-4c79e90.rbxlx` | `702ff98ae6488e8fe3fe533055b5c7487dd233e8a4e1acb9ff18dc1d5baf2ec0` | v40 pose joints + v41 hero looks v2 + decoder stage |

## Steps
1. Copy the .rbxlx to your PC. Before opening, check the hash in PowerShell with `Get-FileHash <file> -Algorithm SHA256`; it must match the table.
2. In Roblox Studio, go to File > Open from File. It opens as a local file, not linked to any published place.
3. Press Play (F5), pick a hero, and fight the dummy. For two players: Test > Clients and Servers > 2 > Start.
4. Do **not** use File > Publish to Roblox. Uploading or publishing waits for Lead Dev/Owner to say the game is done.

## Flags
- R472: `Config.NetAtomic.Enabled=false` and `Config.AjuRagdoll.Enabled=false` (src/shared/Config.luau). The atomic decoder also needs a TEMP build with the tools/r472 Net postprocess.
- R473: `Protection/Config.luau` has `Enabled=false` and `CreditsEnabled=false`. Allowed ids: place 80233446656820, GameId 10772660600. Re-confirm `game.GameId` inside the private session before turning protection on (an owner decision).

## Screenshots
Vault `Screenshots/v42a-combined/`: 43 shots of picker and fight at PC and phone sizes, Low graphics and Reduced Motion, cropped to the game view. They were taken on v42a; v42b's only visual change is behind OFF flags.
