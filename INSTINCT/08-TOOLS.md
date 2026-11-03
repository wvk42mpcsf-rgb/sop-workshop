# 08 — Tools: how the place is edited and published

Tab edits the game with scripts, not by hand in Studio. You can use Studio or your own tools; what matters is the order of steps in 01-SAFETY.md. This page shows the moving parts so you can do the same.

The owner gives editors the place id, the universe id and an API key. They are not written in this repo on purpose; never commit them.

## 1. Find and download the live version

The asset delivery API serves any version of the place by number (needs an Open Cloud API key with asset read access for this place):

```
GET https://apis.roblox.com/asset-delivery-api/v1/assetId/<PLACE_ID>/version/<N>
    header  x-api-key: <KEY>
→ JSON { "location": "https://..." }   then GET that location = the .rbxl bytes
→ an error "Request asset was not found" when version N does not exist
```

Probe N = (last known) , N+1, N+2 … until "not found". The highest that exists is live. The version-less "latest" URL (`.../assetId/<PLACE_ID>`) can lag behind; do not use it to decide what is live.

## 2. Read and edit the .rbxl with a script

Tab uses a command-line Luau runtime that has a Roblox place-file library (it can deserialize a binary .rbxl into a normal `game` DataModel you can walk with `GetChildren`, `FindFirstChild`, `.Source`, attributes, and serialize it back). Any tool that does that works. Example — dump every script's source and count them:

```lua
local fs = require("@lune/fs")          -- the runtime's file module
local roblox = require("@lune/roblox")  -- the runtime's place-file module
local game = roblox.deserializePlace(fs.readFile("live-v567.rbxl"))
local n = 0
for _, d in game:GetDescendants() do
  if d:IsA("LuaSourceContainer") then n += 1 end
end
print("scripts", n)   -- v567: 1263
```

Example — change one script and save a new file:

```lua
local game = roblox.deserializePlace(fs.readFile("live-v567.rbxl"))
local cat = game.ReplicatedStorage.BlessingCatalog
cat.Source = string.gsub(cat.Source, "-- marker", "-- marker\n  { name = \"Instinct Test\", ... },", 1)
fs.writeFile("candidate.rbxl", roblox.serializePlace(game))
```

Studio route (also fine): open the downloaded file with File → Open from File, edit, File → Save to File. If you publish from Studio, make sure the window you publish from is the file you downloaded at the highest version, not a place you created.

## 3. Check the candidate before publishing

Start with `tools/verify-place.luau` in this folder (run it on the download and on your candidate; the numbers should match apart from what you added). Then compare the two files the way Tab does:

- same services; script count = download + what you added; **textured MeshPart / Decal / Beam counts unchanged** (a re-save with another tool once emptied every texture while the scripts stayed identical);
- size within a few hundred KB of the download (and not zero-padded);
- **every locked script byte-identical** (hash each locked script's `Source` in both files and compare);
- a list of exactly which scripts changed, so the report to the owner is precise;
- a secret scan of every changed script (no keys, cookies, tokens, passwords, webhooks).

Keep the download as `pre-v<N>.rbxl` so a rollback is one publish.

## 4. Publish (Open Cloud place publishing)

```
POST https://apis.roblox.com/universes/v1/<UNIVERSE_ID>/places/<PLACE_ID>/versions?versionType=Published
     header  x-api-key: <KEY>
     header  Content-Type: application/octet-stream
     body    the .rbxl bytes
→ JSON { "versionNumber": <new N> }
```

Right before this call, probe the version number again. If it is not the one you built on, do not publish.

## 5. Verify after publishing

- Download `<new N>` by number and run the same check against your candidate (it should be the same game).
- Check the universe is still private: `GET https://apis.roblox.com/cloud/v2/universes/<UNIVERSE_ID>` → `visibility` must be `PRIVATE`. Never send a PATCH to it.
- Join with a test account and look (see 05-AVATARS.md for what to look at). Leave when done.

## 6. Uploading new meshes, images and animations

Only upload assets you made yourself (no UGC, no paid assets, no free models). Meshes and images can go through the Open Cloud Assets API under the game owner's account; wait until each asset is approved, then point the MeshPart / SurfaceAppearance / ImageLabel at the new id. Animations need to be owned by the game's owner to play.

## 7. The code export in this repo

`INSTINCT/scripts/` is a read-only export of v567's scripts (one file per script, path = instance path). It is for reading. Editing those files changes nothing in the game; the game only changes through steps 1–5. Before you change a script, take its current source from the live place, not from this folder (the folder may be behind by the time you read it).
