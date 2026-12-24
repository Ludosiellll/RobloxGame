#!/usr/bin/env bash
# Только типы.
cd "$(dirname "$0")/.."
T="${ROBLOX_TOOLS:?}"
map=$(mktemp); trap 'rm -f "$map"' EXIT
"$T/bin/rojo" sourcemap default.project.json --include-non-scripts -o "$map" >/dev/null
"$T/bin/luau-lsp" analyze --sourcemap="$map" --definitions=@roblox="$T/globalTypes.d.luau" $(find src -name '*.luau') 2>&1 | grep -v -e INFO -e didChangeWatchedFiles
