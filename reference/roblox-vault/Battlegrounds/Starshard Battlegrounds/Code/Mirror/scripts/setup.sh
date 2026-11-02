#!/usr/bin/env bash
# One-time (and after changing wally.toml / net/*.blink) setup. No accounts or API keys needed.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.rokit/bin:$PATH"

echo "==> rokit install (pinned tools from rokit.toml)"
rokit install

echo "==> wally install"
wally install

echo "==> blink (typed networking)"
blink net/game.blink >/dev/null

echo "==> sourcemap + wally-package-types (types for Packages in strict mode)"
rojo sourcemap default.project.json --output sourcemap.json
[ -d Packages ] && wally-package-types --sourcemap sourcemap.json Packages/ >/dev/null
[ -d ServerPackages ] && wally-package-types --sourcemap sourcemap.json ServerPackages/ >/dev/null

DEFS=tools/globalTypes.d.luau
if [ ! -f "$DEFS" ]; then
	echo "==> downloading Roblox type definitions for luau-lsp"
	mkdir -p tools
	if [ -f "$HOME/tools/globalTypes.d.luau" ] && [ -z "${REFRESH_DEFS:-}" ]; then
		cp "$HOME/tools/globalTypes.d.luau" "$DEFS"
	else
		curl -sfL -o "$DEFS" https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
	fi
fi
echo "setup done"
