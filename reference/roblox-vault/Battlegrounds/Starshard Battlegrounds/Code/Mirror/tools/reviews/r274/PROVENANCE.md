# tools/reviews/r274 (review tooling only; not game code)

These files are copied byte for byte from the shared vault folder `Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r274/`, authored by Lead Dev's Codex. The base hashes were verified against `Codex/Code/R300 Checker Proposal 2026-10-23/proposal-manifest.json` (originalSha256) on 2026-10-23 at 12:46 PM local.

| File | Base sha256 |
|---|---|
| Acceptance.cjs | c15482b703414378eca0cfe28c8183e736c6d21e563e45952d1232aca3bb4aed (manifest ✓) |
| GraphicsAcceptance.cjs | 9ed477006d74b2507fb5ff93faa9869b479b7cd94f9499c4f19b49a5eee70fbd (manifest ✓) |
| GraphicsAcceptance.test.cjs | 84b0c793a3977e636170876e137e7d53f8c6132f180564742a724c577ee17056 (manifest ✓) |
| GraphicsEvidenceSchema.md | 85704dd86314fc41b97fc94b20130c09ccba8189fb872fb3c6e8da89b8505590 (no base hash in the manifest; this is the vault copy last modified 11:18 AM local) |

Rojo does not build them; check.sh does not run them. To run the tests: `node tools/reviews/r274/GraphicsAcceptance.test.cjs`.
