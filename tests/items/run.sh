#!/bin/bash
# Run the Phase 1 item fixtures. Requires Lune (https://github.com/lune-org/lune).
set -euo pipefail
cd "$(dirname "$0")/../.."
LUNE="${LUNE:-lune}"
if ! command -v "$LUNE" >/dev/null 2>&1; then
	if [ -x /tmp/lune-bin ]; then
		LUNE=/tmp/lune-bin
	else
		echo "lune not on PATH. Install Lune 0.8+ or set LUNE=..." >&2
		exit 1
	fi
fi
exec "$LUNE" run tests/items/run.luau
