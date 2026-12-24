#!/usr/bin/env bash
# Все снимки: tools/shots/all.sh <папка> [параметры record, например view=844x390 touch]
cd "$(dirname "$0")/../.."
out="$1"; shift
for s in ${SCENES:-pick first lab fight walk}; do timeout 110 "$ROBLOX_TOOLS/bin/lune" run tools/shots/record.luau "$out" $s "$@" 2>&1 | grep -v "^[a-z0-9]*: деталей" & done; wait
timeout 110 node tools/shots/draw.mjs "$out" "$THREE" "$FONTS"
