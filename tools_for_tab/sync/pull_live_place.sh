#!/usr/bin/env bash
# pull_live_place.sh - download the latest published SOP Test place via Roblox Open Cloud.
# Usage: OC_KEY=<open cloud key> ./pull_live_place.sh [place_asset_id]
# Never commit the key. The owner keeps it in Instinct's secure store.
set -euo pipefail
PLACE_ID="${1:-124238640493920}"   # SOP Test place 124238640493920 (universe 10770059892)
: "${OC_KEY:?set OC_KEY to the Roblox Open Cloud API key}"

meta=$(curl -sf -H "x-api-key: $OC_KEY" \
  "https://apis.roblox.com/asset-delivery-api/v1/assetId/$PLACE_ID")
url=$(printf '%s' "$meta" | python3 -c 'import sys,json;print(json.load(sys.stdin)["location"])')
curl -sfL "$url" -o latest.rbxl
echo "saved latest.rbxl ($(stat -c%s latest.rbxl) bytes)"

# resolve which version number that is: binary-search the versioned endpoint
lo=1; hi=4096
while [ $((hi-lo)) -gt 1 ]; do
  mid=$(( (lo+hi)/2 ))
  code=$(curl -s -o /tmp/oc_v.json -w '%{http_code}' -H "x-api-key: $OC_KEY" \
    "https://apis.roblox.com/asset-delivery-api/v1/assetId/$PLACE_ID/version/$mid")
  loc=$(python3 -c 'import json,sys;print(json.load(open("/tmp/oc_v.json")).get("location",""))' 2>/dev/null || true)
  if [ "$code" = "200" ] && [ -n "$loc" ]; then lo=$mid; else hi=$mid; fi
done
echo "latest published version: v$lo"
