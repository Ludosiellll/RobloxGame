#!/usr/bin/env bash
# Собрать пробную версию, отправить черновиком и прогнать. Итог в build/real.log
cd "$(dirname "$0")/../.."
v=$(python3 tools/real.py build | tail -1); echo "версия $v"; python3 tools/real.py run "$v" ${1:-play.luau} > build/real.log 2>&1; cut -c1-340 build/real.log | head -${2:-90}
