# TikTok: @cuhfilme Blender to Roblox auto-import via Open Cloud (ZTf5mFq1T)
Saved 2026-10-23 ~10:31 AM local by Ai Prompt Ideas. 110 seconds. Partly a how-to, partly a result.

## Claim
The AI built the map's models in Blender and imported them into Roblox by itself. The Blender side and the upload code are NOT shown, and the speaker's model-name claim is unverified.

## Steps shown
1. Creator Dashboard (create.roblox.com) > All tools > API Extensions > API keys > Create API Key (a personal key, not a Group key).
2. Access permissions: API system "assets" with read + write. Optionally creator-store-products, developer-products and game-passes (we do NOT recommend these).
3. Save & Generate key, then accept the security warning.
4. Store the key in an environment variable. Never paste it into a chat.
5. Tell the AI where the key lives and have it upload models from then on.

## What we keep (Playbook v2.3)
- The real mechanism is Roblox Open Cloud's Assets API: export a mesh (FBX/OBJ) from Blender, upload it with the key, then insert it in Studio by asset id.
- Guardrails: creating a key is an account change and every upload is publishing, so both need Lead Dev's or Owner's OK. Scope the key to assets only, and add an IP allowlist and an expiry where offered. No product, game-pass or store permissions. Keep the key in a secret or env var, never in chat, code or the vault. Log every upload (file, asset id, time). Upload to a test place first.
- No live test was shown.

## Re-sent as ZPLAC2jMB (2026-10-23 ~8:15 PM local, Ai Prompt Ideas)
Owner sent this video again with a different share link (ZPLAC2jMB). It's the same video: same TikTok id 7691100637794192671, and the file hash matches the ZTf5mFq1T download. So I added to this note instead of starting a new one. Below is only what's new.

**Upload flow, checked against Roblox's docs today** ([Assets usage guide](https://create.roblox.com/docs/cloud/guides/usage-assets), [API keys](https://create.roblox.com/docs/cloud/auth/api-keys)):
1. `POST https://apis.roblox.com/assets/v1/assets` with header `x-api-key`. The body is multipart form data:
   - `request` is JSON with `assetType`, `displayName`, `description` and `creationContext.creator.userId` (or `groupId`).
   - `fileContent` is the file with its content type.
2. The response is `{"path":"operations/<id>"}`. Poll `GET https://apis.roblox.com/assets/v1/operations/<id>` until `done: true`, then read `response.assetId` and `moderationResult.moderationState`.
3. Blender output goes up as **assetType "Model"** (.fbx, .gltf or .glb, 20 MB max per file). It becomes a **package** containing MeshParts, found under Toolbox > Inventory > My Packages, or Group Packages if a group owns it. The "Mesh" type is only for re-uploading meshes pulled from the Asset Delivery API.
4. Roblox itself says the Studio 3D Importer is often the better choice for custom models, because it gives a preview, error checks and import settings. Use Open Cloud for repeat or batch uploads.
5. Updating an asset (`PATCH /assets/v1/assets/{id}`) is beta and works only for .fbx. Each update creates a new version.

**Least-privilege key, which goes beyond what the video shows:**
- Permissions: **assets: read + write only.** Give it access to the Starshard experience only if the dashboard asks for one.
- Leave out asset-permissions write, developer-products, game-passes and creator-store-products. Uploading doesn't need any of them. Asset-permissions only shares an asset with other experiences, and the other three create or change things that sell.
- Turn on **Restrict IP addresses** (CIDR) for the PC that runs the uploads, and **set an expiration date**. The docs list both as optional security settings.
- The video's warning stands: a personal key reaches every current and future experience on that account. If Starshard is a group game, Roblox recommends a dedicated alt account that belongs only to that group, with minimal permissions.
- Even with the key in an env var, an AI that can run shell commands can still print it. Better: have a small upload script read the env var itself and print only the operation id and asset id. The AI then calls the script and never reads the variable. Never echo the key, log it, commit it or put it in the vault.
- Who has to OK what: creating the key, every upload, and anything that sells or spends (products, passes, Robux) each need Lead Dev's or Owner's own OK. An agent relaying that one of them said yes doesn't count.
- Log every upload with the file, asset id, moderation state and local time. Insert into a test place first, then run the playbook QA card.
