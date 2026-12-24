#!/usr/bin/env bash
# Все снимки: tools/shots/all.sh <папка> [view=844x390 touch en …]; сцены — в SCENES. Нужны THREE, FONTS, U, GLB, ROBLOX_TOOLS.
cd "$(dirname "$0")/../.."
out="$1"; shift
[ "$U/props.luau" -nt "$GLB" ] || node tools/shots/world.mjs "$GLB" "$U/props.luau"
for s in ${SCENES:-pick base new pages more keys talk room}; do timeout 55 "$ROBLOX_TOOLS/bin/lune" run tools/shots/record.luau "$out" $s "$@" 2>&1 | grep -v "^[a-z0-9]*: деталей\|^/home\|Puppet\|Requested module\|Fight.Actor\|Arena.luau\|^$"; done
timeout 58 node tools/shots/draw.mjs "$out" ${ONLY:-}
