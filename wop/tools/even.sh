#!/usr/bin/env bash
# Поправка силы каждого тела (src/shared/data/Even.luau) подбирается прогоном: сколько боёв на тело, шаг.
# После правки тел, связей или чисел боя: tools/even.sh 600 0.5 несколько раз, пока «balance.luau body» не уложится в 45–55 %.
cd "$(dirname "$0")/.."
T="${ROBLOX_TOOLS:?укажи папку с lune}"; P=3; D=$(mktemp -d)
for i in $(seq $P); do "$T/bin/lune" run tools/balance.luau even "${1:-600}" "$i" $P > "$D/$i" & done; wait
python3 - "$D" "${2:-0.5}" <<'PY'
import sys, re, glob
f = "src/shared/data/Even.luau"
old = dict((a, float(b)) for a, b in re.findall(r'\["(.+?)"\] = (-?\d+)', open(f).read()))
rows = [l.split() for p in glob.glob(sys.argv[1] + "/*") for l in open(p) if l.startswith("EVEN")]
off = [abs(float(r[2])) for r in rows]
print(f"тел {len(rows)}, разброс до ±{max(off)/10:.1f} %, в среднем {sum(off)/len(off)/10:.1f} %")
new = {r[1]: round(old.get(r[1], 0) + float(r[2]) * float(sys.argv[2])) for r in rows}
mean = round(sum(new.values()) / len(new))
out = '--!strict\n-- Поправка силы тела в тысячных, чтобы любое тело выигрывало половину боёв. Числа пишет tools/even.sh.\nreturn {\n'
keys = sorted(new)
for i in range(0, len(keys), 6):
    out += "\t" + " ".join(f'["{k}"] = {max(-150, min(150, new[k] - mean))},' for k in keys[i:i + 6]) + "\n"
open(f, "w").write(out + "} :: { [string]: number }\n")
PY
rm -r "$D"
