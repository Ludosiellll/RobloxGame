#!/usr/bin/env bash
# Все проверки разом: каждый файл в своём процессе. Можно назвать часть имени.
cd "$(dirname "$0")/.."
T="${ROBLOX_TOOLS:?укажи папку с lune}"
ls tests/*.spec.luau | xargs -n1 basename | sed 's/\.luau$//' | grep "${1:-.}" | xargs -P "$(nproc)" -I{} sh -c 'out=$(timeout 240 "'"$T"'/bin/lune" run tools/test.luau {} 2>&1); code=$?; echo "{}: $out"; exit $code'
