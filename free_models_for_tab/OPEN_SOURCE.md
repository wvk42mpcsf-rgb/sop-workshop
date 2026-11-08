# Open-source code you can read now (FILES-IN-REPO)

Both are MIT licensed. License text and source URL sit beside the code (`SOURCE.md`, `LICENSE`). Nothing was run. A text scan found no loadstring, no require-by-asset-id, no webhooks. That is not a safety review, so read before you adapt.

| Folder | What it gives Tab | Source | Not included |
|---|---|---|---|
| open_source/secure-cast (REFERENCE EXCERPTS + full archive) | Server-side projectile simulation: gravity, modifiers, snapshots. The part a bow's arrow flight needs. | https://github.com/1Axen/Secure-Cast | docs, example, Draw/Voxels/Snapshots/Benchmark, Dispatcher |
| open_source/gun-system (full upstream repo) | Client fires, server validates the hit. Hitscan or projectile (via FastCast). R6 and R15, mobile input, config file for weapon stats. | https://github.com/JonathanKwak/gun-system | FastCast (third party), the Template tool |

Full pinned upstream archives: open_source/upstream_archives/ (Secure-Cast at fe3c585, gun-system at e36c6dc). The numeric prefix on the zip names is an upload artifact. The loose secure-cast files are excerpts for reading, not a runnable package. Use the archive.

## How these could help SOP (candidate ideas, none tested)
- Bow: secure-cast shows how to simulate a falling projectile on the server. gun-system's client/server split shows where the hit check goes. Together they cover the two halves of a bow. How they behave with moving pillars is unverified.
- Anti-exploit: gun-system validates damage on the server instead of trusting the client.
- Config: gun-system keeps weapon stats in one config file, a pattern worth copying for any new weapon.

## Known limits
- gun-system's author says it is not drop-and-go and needs their kit. Expect missing modules (spring, FastCastRedux).
- secure-cast loose files are excerpts. The full upstream is in the archive.
- Found, not copied (rights or time): FastCast2 (license not stated on GitHub), Vetra (MIT, 10 MB), WCS combat framework (MIT), EasyBullet (MIT), Projectile-Replication (MIT), SPEARHEAD (GPL-3.0, so not mixed in on purpose).
