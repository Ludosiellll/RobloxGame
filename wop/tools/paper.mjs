// Рисует картинки вида «Таблички фанатов»: node tools/paper.mjs <папка>.
//   paper.png 1024×1024 — картонки, скотч, маркерные линии (белые: цвет даёт Style), wall.png 1024×512 — большой лист картона под страницы.
// Где что лежит — client/Style.luau, таблица cut. Нужен playwright.
import { createRequire } from 'node:module'
import { join } from 'node:path'
const { chromium } = createRequire(import.meta.url)('playwright')
const out = process.argv[2]
let seed = 5
const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647)
const j = (a) => (rnd() - 0.5) * 2 * a
// лист: четыре угла сдвинуты, кромка чуть гуляет
function sheet(w, h, c, wob = 1.1, right = null) {
  const p = [], n = 9
  const pts = right ?? [[c[0], c[1]], [w - c[2], c[3]], [w - c[4], h - c[5]], [c[6], h - c[7]]]
  pts.forEach((a, i) => { const b = pts[(i + 1) % pts.length]; for (let k = 0; k < n; k++) { const t = k / n; p.push([a[0] + (b[0] - a[0]) * t + (k ? j(wob) : 0), a[1] + (b[1] - a[1]) * t + (k ? j(wob) : 0)]) } })
  return p.map((q) => q.map((v) => v.toFixed(1)).join()).join(' ')
}
const board = (x, y, w, h, pts) => `<g transform="translate(${x} ${y})"><polygon points="${pts}" transform="translate(4 6)" fill="#000" fill-opacity=".36"/><polygon points="${pts}" fill="#0b0a0c" stroke="#0b0a0c" stroke-width="2.4" stroke-opacity=".55" fill-opacity="0"/><g filter="url(#paper)"><polygon points="${pts}" fill="#fff"/></g></g>`
const W = 400, H = 200
const shapes = [[5, 9, 7, 2, 3, 8, 10, 3], [10, 3, 4, 10, 9, 3, 4, 9], [3, 5, 12, 9, 5, 10, 8, 4], [9, 10, 3, 4, 11, 4, 3, 11]]
let g = shapes.map((c, i) => board((i % 2) * 412 + 4, Math.floor(i / 2) * 212 + 4, W, H, sheet(W, H, c))).join('')
// указатель: острый правый край
g += board(4, 428, W, 140, sheet(0, 0, 0, 1.1, [[4, 8], [W - 62, 4], [W - 8, 66], [W - 58, 122], [8, 126]]))
// узкая полоска: одна строка
g += board(416, 428, W, 104, sheet(W, 104, [4, 6, 6, 2, 4, 7, 8, 3], 0.9))
// скотч
const torn = (w, h) => { const p = [[0, 2]]; for (let i = 1; i < 12; i++) p.push([(i / 12) * w, 2 + j(0.6)]); p.push([w, 2]); for (let i = 1; i < 6; i++) p.push([w - (i % 2 ? 7 : 0), 2 + (i / 6) * (h - 4)]); p.push([w, h - 2], [0, h - 2]); for (let i = 5; i > 0; i--) p.push([i % 2 ? 7 : 0, 2 + (i / 6) * (h - 4)]); return p.map((q) => q.join()).join(' ') }
g += `<polygon transform="translate(836 8)" points="${torn(180, 44)}" fill="#fff" fill-opacity=".82"/><path transform="translate(836 8)" d="M20 3V41M58 3V41M61 3V41M128 3V41" stroke="#000" stroke-opacity=".05" stroke-width="3"/>`
// маркер: подчёркивание, крест, стрелка вниз, галочка, кружок-обводка
const ink = (d, w, o = 1) => `<path d="${d}" fill="none" stroke="#fff" stroke-opacity="${o}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" filter="url(#ink)"/>`
g += `<g transform="translate(416 548)">${ink('M10 26C90 14 210 12 388 18M36 38C130 28 250 26 366 32', 9)}</g>`
g += `<g transform="translate(836 64)">${ink('M22 26 138 134M134 20 28 140', 20)}</g>`
g += `<g transform="translate(836 220)">${ink('M80 14C92 46 88 76 78 116M38 82 78 128 122 78', 20)}</g>`
g += `<g transform="translate(836 376)">${ink('M22 78 62 122 140 26', 22)}</g>`
g += `<g transform="translate(536 716)">${ink('M86 14C30 10 6 60 18 98 30 142 104 152 134 114 160 78 146 26 72 20', 12)}</g>`
// штриховка полосы жизни: 1000 × 40
let z = 'M8 32'
for (let i = 1; i < 94; i++) z += `L${(8 + i * 10.55 + j(1)).toFixed(1)} ${(i % 2 ? 9 : 32) + j(1.6)}`
g += `<g transform="translate(4 596)">${ink(z, 11)}</g>`
// рамка полосы от руки: режется на девять частей
g += `<g transform="translate(4 648)">${ink('M8 9C120 5 260 8 392 7 395 22 393 36 391 51 260 54 120 50 9 53 6 36 9 22 7 8', 7)}</g>`
// вспышка цены: жёлтая краска, чёрный край — уже цветная
const star = (n, R, r) => Array.from({ length: n * 2 }, (_, i) => { const a = (i / n) * Math.PI, q = (i % 2 ? r : R) + j(3); return `${(104 + Math.sin(a) * q).toFixed(1)},${(104 - Math.cos(a) * q).toFixed(1)}` }).join(' ')
g += `<g transform="translate(4 716)"><polygon points="${star(13, 98, 70)}" transform="translate(4 6)" fill-opacity=".35"/><polygon points="${star(13, 96, 70)}" fill="#fff" stroke="#17151a" stroke-width="6" stroke-linejoin="round"/></g>`
// кружок-жетон: счёт, буква кнопки, глаз
g += `<g transform="translate(224 716)"><circle cx="66" cy="68" r="58" fill-opacity=".34"/><path d="M64 6C98 4 124 30 122 64 121 98 96 122 62 121 28 120 5 94 6 62 8 28 32 8 64 6Z" fill="#fff"/></g>`
// обводка таймера: 24 штриха по кругу рисует игра, здесь один штрих
g += `<g transform="translate(364 716)">${ink('M14 12C16 24 15 36 14 50', 13).replace(' filter="url(#ink)"','')}</g>`
// галочное поле
g += `<g transform="translate(404 716)">${ink('M12 14C42 10 70 12 98 13 101 40 99 70 97 98 70 101 40 98 13 99 10 70 13 42 11 13', 11)}</g>`
const defs = `<filter id="paper" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".035 .05" numOctaves="3" seed="4"/><feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  .12 0 0 0 -.05"/><feComposite in2="SourceAlpha" operator="in" result="n"/><feMerge><feMergeNode in="SourceGraphic"/><feMergeNode in="n"/></feMerge></filter><filter id="ink" x="-10%" y="-30%" width="120%" height="160%"><feTurbulence type="fractalNoise" baseFrequency=".045" numOctaves="2" seed="9"/><feDisplacementMap in="SourceGraphic" scale="4" xChannelSelector="R" yChannelSelector="G"/></filter>`
const svg = (w, h, d, s) => `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}"><defs>${d}</defs>${s}</svg>`
// большой лист: бурый картон, видны рёбра гофры, сгиб и потёртые края
let ribs = ''
for (let y = 3; y < 512; y += 7) ribs += `<path d="M0 ${y + j(0.5)}H1024" stroke="#7d5427" stroke-opacity="${(0.05 + rnd() * 0.07).toFixed(3)}" stroke-width="2.4"/>`
const wall = `<rect width="1024" height="512" fill="#c79a62"/>${ribs}<rect width="1024" height="512" filter="url(#fib)" opacity=".5"/><path d="M0 236C300 233 700 239 1024 235" stroke="#6f4a20" stroke-opacity=".34" stroke-width="2.5" fill="none"/><path d="M0 239C300 236 700 242 1024 238" stroke="#f2cf9b" stroke-opacity=".5" stroke-width="2" fill="none"/><path d="M700 0C704 90 697 170 701 236" stroke="#6f4a20" stroke-opacity=".18" stroke-width="2" fill="none"/>`
const wdefs = `<filter id="fib" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".012 .11" numOctaves="4" seed="12"/><feColorMatrix values="0 0 0 0 .42  0 0 0 0 .27  0 0 0 0 .1  .9 0 0 0 -.34"/></filter>`
const b = await chromium.launch()
for (const [name, w, h, d, s] of [['paper', 1024, 1024, defs, g], ['wall', 1024, 512, wdefs, wall]]) {
  const p = await b.newPage({ viewport: { width: w, height: h } })
  await p.setContent(`<body style="margin:0;background:transparent">${svg(w, h, d, s)}`)
  await p.screenshot({ path: join(out, name + '.png'), omitBackground: true })
}
await b.close()
