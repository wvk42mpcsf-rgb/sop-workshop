#!/usr/bin/env bash
# One command to prove the project is healthy:
#   format check (StyLua) -> lint (selene) -> typecheck (luau-lsp, strict) -> unit tests (Lune)
#   -> runtime scenarios (Lune: the real server modules on a fake Roblox, tests/runtime) -> rojo build
# Exit code is non-zero if any step fails. Run ./scripts/setup.sh first on a fresh clone (check.sh calls it if needed).
set -uo pipefail
cd "$(dirname "$0")"
export PATH="$HOME/.rokit/bin:$PATH"

if [ ! -d Packages ] || [ ! -f tools/globalTypes.d.luau ]; then
	./scripts/setup.sh || exit 1
fi

results=()
fail=0
step() {
	local name="$1"; shift
	echo "==> $name"
	if "$@"; then
		results+=("PASS  $name")
	else
		results+=("FAIL  $name")
		fail=1
	fi
}

typecheck() {
	blink net/game.blink >/dev/null || return 1
	rojo sourcemap default.project.json --output sourcemap.json || return 1
	local out
	out=$(luau-lsp analyze \
		--platform=roblox \
		--definitions=tools/globalTypes.d.luau \
		--sourcemap=sourcemap.json \
		--ignore="**/_Index/**" --ignore="vendor/**" \
		--ignore="src/server/Net.luau" --ignore="src/client/Net.luau" --ignore="src/shared/Net/**" \
		src 2>&1)
	local code=$?
	echo "$out" | grep -v '^\[INFO\]' || true
	return $code
}

step "format (stylua --check)" stylua --check src tests
step "lint (selene)" selene src
step "typecheck (luau-lsp strict)" typecheck
step "tests (lune)" lune run tests/run.luau
runtime() {
	# The harness loads the real modules by their DataModel paths from the Rojo sourcemap, and the Blink event
	# list from net/game.blink, so both are regenerated here (the stage also runs on its own).
	rojo sourcemap default.project.json --output sourcemap.json || return 1
	lune run tests/runtime/run.luau
}

step "runtime (lune)" runtime
step "build (rojo)" bash -c 'mkdir -p build && rojo build default.project.json -o build/starshard-battlegrounds.rbxlx'

echo
echo "===== summary ====="
printf '%s\n' "${results[@]}"
if [ $fail -eq 0 ]; then echo "ALL GREEN"; else echo "CHECK FAILED"; fi
exit $fail
