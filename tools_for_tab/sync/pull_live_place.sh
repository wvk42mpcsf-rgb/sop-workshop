#!/usr/bin/env bash
# pull_live_place.sh - download the latest published SOP Test place via Roblox Open Cloud,
# pinned to an exact version: it finds the newest version number FIRST, then downloads THAT
# version's bytes, so the file always matches the version it prints (no latest-vs-bytes race).
#
# Key handling: the Open Cloud key comes from $OC_KEY, or from a local key file
# ($OC_KEY_FILE, default ./.oc-key - gitignored, never commit it). The key is never
# printed, never written to a log, and never passed as a command argument to anything
# except curl's header flag.
#
# Errors fail loudly: an unreachable/transient/rejected response is NOT treated as
# "version does not exist". Only HTTP 400/404 on a versioned probe means absent.
set -euo pipefail

PLACE_ID="${1:-124238640493920}"   # SOP Test place (universe 10770059892)

if [ -n "${OC_KEY:-}" ]; then
  KEY="$OC_KEY"
elif [ -r "${OC_KEY_FILE:-./.oc-key}" ]; then
  KEY="$(tr -d '[:space:]' < "${OC_KEY_FILE:-./.oc-key}")"
else
  echo "error: no Open Cloud key - set OC_KEY or put the key in ${OC_KEY_FILE:-./.oc-key}" >&2
  exit 2
fi

BASE="${OC_BASE:-https://apis.roblox.com/asset-delivery-api/v1}"

# api PATH -> response body on stdout, or the literal ABSENT for a missing version.
# The live API wraps errors in HTTP 200 ({"errors":[{"code":404,...}]}), so absence is
# decided by the BODY: 200 with a non-empty location = exists; 200 with an errors array,
# or HTTP 400/404 = absent. Any other failure exits non-zero with a message on stderr.
api() {
  local path="$1" out code
  out=$(mktemp)
  if ! code=$(curl -sS -o "$out" -w '%{http_code}' -H "x-api-key: $KEY" "$BASE/$path"); then
    echo "error: network/curl failure for $path - cannot tell which version is latest" >&2
    rm -f "$out"; exit 3
  fi
  case "$code" in
    200)
      if grep -q '"location"' "$out"; then
        cat "$out"; rm -f "$out"
      elif grep -q '"errors"' "$out"; then
        rm -f "$out"; printf 'ABSENT'
      else
        echo "error: HTTP 200 with neither location nor errors for $path - API shape changed, refusing to guess:" >&2
        head -c 500 "$out" >&2; echo >&2; rm -f "$out"; exit 6
      fi ;;
    400|404) rm -f "$out"; printf 'ABSENT' ;;
    401|403) echo "error: API key rejected (HTTP $code) - fix the key, this is not a missing version" >&2; rm -f "$out"; exit 4 ;;
    429) echo "error: rate limited (HTTP 429) - wait and retry; aborting rather than guessing versions" >&2; rm -f "$out"; exit 5 ;;
    *) echo "error: unexpected HTTP $code for $path:" >&2; head -c 500 "$out" >&2; echo >&2; rm -f "$out"; exit 6 ;;
  esac
}

# --- find the newest version: no fixed cap; probe upward by doubling, then binary search
first=$(api "assetId/$PLACE_ID/version/1")
if [ "$first" = "ABSENT" ]; then
  echo "error: version 1 reports absent - wrong place id or the key lacks access" >&2
  exit 7
fi
lo=1; hi=2
while :; do
  if [ "$hi" -gt 1048576 ]; then
    echo "error: version probe exceeded 1048576 without an absent response - aborting" >&2
    exit 8
  fi
  r=$(api "assetId/$PLACE_ID/version/$hi")
  [ "$r" = "ABSENT" ] && break
  lo=$hi; hi=$((hi * 2))
done
while [ $((hi - lo)) -gt 1 ]; do
  mid=$(( (lo + hi) / 2 ))
  r=$(api "assetId/$PLACE_ID/version/$mid")
  if [ "$r" = "ABSENT" ]; then hi=$mid; else lo=$mid; fi
done
echo "latest published version: v$lo"

# --- download exactly that version's bytes (the file matches the printed version)
meta=$(api "assetId/$PLACE_ID/version/$lo")
url=$(printf '%s' "$meta" | python3 -c 'import sys,json;print(json.load(sys.stdin)["location"])')
curl -sfSL "$url" -o "place_v$lo.rbxl"
echo "saved place_v$lo.rbxl ($(stat -c%s "place_v$lo.rbxl") bytes)"
