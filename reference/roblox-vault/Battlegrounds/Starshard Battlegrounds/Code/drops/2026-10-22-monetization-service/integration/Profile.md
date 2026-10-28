# Profile integration patch

Apply to `src/shared/Logic/Profile.luau` in the source repository. Keep existing `Owned`, `Equipped` and stats rules intact.

1. Add to `export type Data`:

```lua
	Skins: { [string]: boolean },
	Receipts: { [string]: boolean },
```

2. Add to the table returned by `Profile.template()`:

```lua
		Skins = {},
		Receipts = {},
```

`ProfileStore:Reconcile()` will add these empty fields to older saved profiles.

3. In `Profile.sanitize`, after the stats sanitation, add:

```lua
	if type(raw.Skins) ~= "table" then
		raw.Skins = {}
	end
	for skinId, value in raw.Skins do
		if type(skinId) ~= "string" or value ~= true then
			raw.Skins[skinId] = nil
		end
	end
	if type(raw.Receipts) ~= "table" then
		raw.Receipts = {}
	end
	for purchaseId, value in raw.Receipts do
		if type(purchaseId) ~= "string" or purchaseId == "" or value ~= true then
			raw.Receipts[purchaseId] = nil
		end
	end
```

Only allow skin IDs configured in the server's direct-sale product map to be granted. Do not prune valid receipt IDs: permanent idempotence depends on retaining them.
