#!/usr/bin/env bash
# pull_live_place.sh - download the latest published SOP Test place via Roblox Open Cloud,
# pinned to an exact version: it finds the newest version number FIRST, then downloads THAT
# version's bytes, so the file always matches the version it prints (no latest-vs-bytes race).
#
# Key handling: the Open Cloud key comes from $OC_KEY, or from a local key file
# ($OC_KEY_FILE, default ./.oc-key - gitignored, never commit it). The key is never
# printed, never written to a log, and never appears in a process command line
# (curl reads the header from stdin via -K -, not an -H argument).
#
# Errors fail loudly. The live API wraps errors in HTTP 200 bodies
# ({"errors":[{"code":404,...}]}), so every 200 body is parsed as JSON:
#   - a usable location            -> the answer
#   - an errors array with a 404/"asset not found" code -> version ABSENT
#   - anything else (wrapped 401/429/500, bad JSON, new shape) -> abort, never guess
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
api() {
  local path="$1" out code verdict
  out=$(mktemp)
  if ! code=$(printf 'header = "x-api-key: %s"\n' "$KEY" | curl -sS -K - -o "$out" -w '%{http_code}' "$BASE/$path"); then
    echo "error: network/curl failure for $path - cannot tell which version is latest" >&2
    rm -f "$out"; exit 3
  fi
  case "$code" in
    200)
      verdict=$(python3 - "$out" <<'PY'
import json, sys
try:
    d = json.load(open(sys.argv[1]))
except Exception:
    print("OTHER"); sys.exit()
loc = d.get("location")
if isinstance(loc, str) and loc.startswith("http"):
    print("OK")
elif isinstance(d.get("errors"), list) and any(
        e.get("code") == 404 or e.get("customErrorCode") == 14 for e in d["errors"] if isinstance(e, dict)):
    print("ABSENT")
else:
    print("OTHER")
PY
)
      case "$verdict" in
        OK) cat "$out"; rm -f "$out" ;;
        ABSENT) rm -f "$out"; printf 'ABSENT' ;;
        *) echo "error: HTTP 200 with an unexpected body for $path (not a plain version answer) - refusing to guess:" >&2
           head -c 500 "$out" >&2; echo >&2; rm -f "$out"; exit 6 ;;
      esac ;;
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
