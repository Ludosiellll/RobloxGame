// Склад для снимков: таблица data/Props из папки с запечёнными glb. node world.mjs <папка glb> <куда .luau>
import { readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
const [dir, out] = process.argv.slice(2)
const lua = (x) => Array.isArray(x) ? (x.length === 3 && x.every((n) => typeof n === 'number') ? `Vector3.new(${x})` : `{${x.map(lua)}}`)
  : x && typeof x === 'object' ? `{${Object.entries(x).map(([k, v]) => `["${k}"]=${lua(v)}`)}}` : JSON.stringify(x)
const rows = readdirSync(dir).filter((f) => f.endsWith('.json')).map((f) => JSON.parse(readFileSync(join(dir, f), 'utf8'))).filter((d) => d.parts && d.size)
writeFileSync(out, `--!strict\nreturn {\n${rows.map((d) => `\t["${d.name}"]=${lua({ id: 1, name: d.name, size: d.size, at: d.at, parts: d.parts, screens: d.screens })},`).join('\n')}\n} :: any\n`)
