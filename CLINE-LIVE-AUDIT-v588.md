# Live-place audit — v588 (read-only, 2026-10-31)

First read-only pass against the real test place with the owner's Open Cloud key.
**Nothing was published, edited or written to Roblox.** All work was GET requests plus local
inspection of the downloaded file.

## 1. Key: what it can and cannot do

| Call | Result |
|---|---|
| `GET asset-delivery-api/v1/assetId/<place>/version/<n>` | **works** (place read / asset delivery) |
| `GET cloud/v2/universes/<universe>` | `{"errors":[{"code":0,"message":"Invalid authentication data provided"}]}` — no universe-read scope |

So today the key is **read-only for the place itself**: I can find and download any version, but I
cannot publish (needs `universe-places:write`) and cannot read the universe object to confirm
`visibility = PRIVATE`. Both of those are one extra scope away when the owner wants them.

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

## 4. Other checks

- **Secrets in live scripts**: 0 hits for `ROBLOSECURITY` / `ghp_` / `github_pat_` / `api-key` /
  `webhook` / `password` outside `ServerStorage`.
- **Word rule — still open**: the locked roll screen still ships
  `RollView`: `Infinity … "Boundless energy. Power that never runs out."` and
  `Seraph … "… blessed with divine power."`. This is the known item that needs the owner's yes on
  one exact string change; the catalog and Blessings panel are already clean (v572).
- **Privacy**: the universe object is not readable with this key. The public `games` API returns
  placeholder data and zero votes, which is consistent with an unlisted/private experience but is
  not proof. Confirm with a key that has universe read, or by eye in the Creator Dashboard.

## 5. Docs that are now wrong (worth one small PR by whoever owns them)

| File | Says | Reality |
|---|---|---|
| `GRITZ/README.md`, `00-START-HERE.md`, `01-SAFETY.md`, `05-AVATARS.md`, `07`, `08`, `11` | live = **v567** | live = **v588** |
| `SCRIPT-INDEX.md` banner | live = **v574** | live = **v588** |
| `GRITZ/LOG/.../VERSIONS.md` | last row v575; morning check claims v575 did not exist | v576–v588 exist and are unlogged |
| `GRITZ/LOG/2026-10-31-tab-abilities/BUGS.md` | base v576, fixes v577/v578 | correct, but v579–v588 came after |

The verification *numbers* in the handbook are still the right shape (scripts / 17 rigs /
~374 textured in the rigs); only the version label and the "textured mesh ≈374" total need a note
that rollback folders add to the total.

## 6. Rollback targets, as of now

v588 is verified full-game. If something looks wrong in game, the versions to republish in order of
least loss: **v587 → v578** (undoes the animation/texture pass) → **v575/v574** (undoes the new
Index, Daily Rewards and Free Rolls) → **v567** (the fully known-good pre-Gritz build).

## 7. Nothing else was touched

No publish, no PATCH, no data-store access, no asset upload, no test join. The audit ran entirely on
downloads of versions 578 and 588 kept outside the repo.
