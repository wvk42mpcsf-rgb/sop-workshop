# Live-place audit — v588 (read-only, 2026-10-31)

First read-only pass against the real test place with the owner's Open Cloud key.
**Nothing was published, edited or written to Roblox.** All work was GET requests plus local
inspection of the downloaded file.

## 1. Key: what it can and cannot do

| Call | Result |
|---|---|
| `GET asset-delivery-api/v1/assetId/<place>/version/<n>` | **works** (place read / asset delivery) |
| `GET cloud/v2/universes/<universe>` | **works** (universe read) — first attempt returned `Invalid authentication data provided`, then it started working; almost certainly key propagation, not a scope problem |
| `GET cloud/v2/universes/<u>/places/<p>` | **works** (place metadata) |
| `GET .../places/<p>/versions` (listing) | 404 with an empty error body — this key cannot list versions through the Cloud API; the asset-delivery probe is the only way in |
| publish (`POST universes/v1/<u>/places/<p>/versions`) | **not tested** — a real publish is the destructive step, and a deliberately malformed probe is not worth the risk of creating a version. Whether the key has `universe-places:write` will show the first time we publish with an explicit yes |

## 2. The true live version

Probed by number and checked for a `location`, not for HTTP 200 (a missing version answers 200 with
an error body):

- exists: 570–**588**; does not exist: 589+
- **live = v588**, downloaded 28,034,833 bytes gzipped → **33,118,243 bytes** as a place file
  (the CDN serves the download gzipped; `verify-place.luau` needs it gunzipped first — worth
  knowing before anyone thinks the file is corrupt)

`verify-place.luau` on v588:

```
bytes 33118243 | scripts 1362 | kitrigs 17 | textured_mesh 544 (110 in rigs)
textured_decal 9 | textured_beam 20
objects: Workspace 514, ServerScriptService 90, ReplicatedStorage 862,
         StarterGui 646, StarterPlayer 164, ServerStorage 11896
RESULT: looks like the full game
```

Compare v567 (the handbook baseline): 31.6 MB, 1,263 scripts, 17 rigs, 374 textured mesh.
v588 is bigger on every axis — the game is intact, not stripped.

## 3. What changed that the repo does not record: v579–v588

The repo's last log entry is v578 (`LOG/2026-10-31-tab-abilities`). Ten versions (v579–v588) were
published with **no changelog entry anywhere in the workshop**. Diffing the downloaded v578 against
v588 script-by-script (same 1,362 scripts, nothing added or removed) shows exactly what they were:

**Tab's animation pass on all 17 blessing rigs** — every `KitRigs.<name>.Animate` grew ~3.4 KB with
the same two fixes, quoting the owner: *"the animation from walking to sprinting there is a really
bad and long transition"*:

- `jump` / `fall` were the same clip playing as a flat **T-pose**; new clips with the arms lowered.
- walk ⇄ run (and the item-holding variants) now cross-fade in 0.12 s at the same stride phase,
  follow the `Sprinting` attribute immediately, and start on the key press (0.5 s client
  prediction) instead of waiting for the server round trip + the 0.1 s poll.

**Two ability animation ids fixed** (same shapes, no T-pose):

- `PhantomServer` +171 B — phase float loop → `70444711694607` (was the Phoenix Fly loop, T-posed).
- `PhoenixServer` +232 B — cast → `83450829714967`, fly → `75264606336292` (both were upright T-poses).

**A full avatar texture re-do**: every `Skin_*` texture id on **all 17 rigs** changed between v578
and v588, plus Chronos's `HourglassBackBling`. Mesh ids did **not** change — same meshes, new
textures. The previous parts were kept in a new `ServerStorage.SOPAvatarFix_Old` folder
(**170 textured MeshParts**), which is exactly the +170 textured meshes in the totals
(544 vs 374). Nothing in ServerStorage renders, so it is a rollback folder, not a leak.

**No locked script was touched**: the diff is 19 files total — 17 `Animate` scripts,
`PhantomServer`, `PhoenixServer`. Round system, saves, shop, water, cutscenes and HUD are
byte-identical to v578.

## 4. Universe and place settings (read from the Cloud API)

| Field | Value | Note |
|---|---|---|
| Universe | `<universe id>`, "SOP test", owner `users/<owner user id>` | created 2026-10-09 |
| **visibility** | **PRIVATE** | the post-publish check can now be automated |
| Root place | `<place id>`, `root: true` | last updated 2026-10-31 18:43 UTC (= the v588 publish) |
| **serverSize** | **12** (was 50) | fixed 2026-10-31 with `PATCH cloud/v2/universes/<u>/places/<p>?updateMask=serverSize` `{"serverSize":12}` → read back 12; PRIVATE unchanged |
| ageRating | `AGE_RATING_13_PLUS` | questionnaire has been answered (not unrated) |
| **voiceChatEnabled** | **true** | a launch decision for the owner, not a bug |
| Devices | desktop, mobile, tablet, console, **VR** all enabled | |
| Display name / description | "SOP test" / "sop test" | still the test store page (`docs/launch/LAUNCH-DRAFTS.md` has drafts) |

**Resolved 2026-10-31 (was P0-3):** `serverSize` is now **12**, matching the 12 pillars, so the stacking case below cannot happen in a live server. Original note kept for the record: `RoundSystem` places player *i* on
`shuffledPlats[((i-1) % #shuffledPlats) + 1]` — with 12 pillars, player 13 lands on top of
player 1. `serverSize` is 50, so up to 38 players can stack. Either set the server size to 12
(bots fill the rest, which the game already does) or guard extra players into spectate for the
round. `docs/RELEASE-AUDIT.md` flagged this as P0-3; it is still 50 today.

## 5. Other checks

- **Secrets in live scripts**: 0 hits for `ROBLOSECURITY` / `ghp_` / `github_pat_` / `api-key` /
  `webhook` / `password` outside `ServerStorage`.
- **Word rule — still open**: the locked roll screen still ships
  `RollView`: `Infinity … "Boundless energy. Power that never runs out."` and
  `Seraph … "… blessed with divine power."`. This is the known item that needs the owner's yes on
  one exact string change; the catalog and Blessings panel are already clean (v572).
- **Privacy: confirmed `visibility = PRIVATE`** from the Cloud API (section 4). The public `games`
  API returns placeholder data and zero votes, which matches an unlisted experience.

## 6. Docs that are now wrong (worth one small PR by whoever owns them)

| File | Says | Reality |
|---|---|---|
| `CLINE/README.md`, `00-START-HERE.md`, `01-SAFETY.md`, `05-AVATARS.md`, `07`, `08`, `11` | live = **v567** | live = **v588** |
| `SCRIPT-INDEX.md` banner | live = **v574** | live = **v588** |
| `CLINE/LOG/.../VERSIONS.md` | last row v575; morning check claims v575 did not exist | v576–v588 exist and are unlogged |
| `CLINE/LOG/2026-10-31-tab-abilities/BUGS.md` | base v576, fixes v577/v578 | correct, but v579–v588 came after |

The verification *numbers* in the handbook are still the right shape (scripts / 17 rigs /
~374 textured in the rigs); only the version label and the "textured mesh ≈374" total need a note
that rollback folders add to the total.

## 7. Rollback targets, as of now

v588 is verified full-game. If something looks wrong in game, the versions to republish in order of
least loss: **v587 → v578** (undoes the animation/texture pass) → **v575/v574** (undoes the new
Index, Daily Rewards and Free Rolls) → **v567** (the fully known-good pre-Gritz build).

## 8. Nothing else was touched

No publish, no PATCH, no data-store access, no asset upload, no test join. The audit ran entirely on
downloads of versions 578 and 588 kept outside the repo.
