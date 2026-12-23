// Экран игрока поверх кадра: node roblox/tools/playshots/hud.mjs <папка записи> [начало имени]
// Берёт дерево экрана из shots/<имя>.json и пишет прозрачный hud/<имя>.png. Шрифт — font.ttf в той же папке, если он там есть.
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { createRequire } from 'node:module'
const { chromium } = createRequire(import.meta.url)('playwright')
const [dir, only = ''] = process.argv.slice(2)
const SCALE = 1.5 // во столько же раз крупнее рисует render.py
const LINE = 1.395 // высота строки M PLUS Rounded 1c: TextSize в Roblox — это она

const css = (c, a = 1) => `rgba(${c.map((v) => Math.round(v * 255)).join(',')},${a.toFixed(3)})`
const list = (v) => (Array.isArray(v) ? v : []) // пустая таблица Luau приходит как {}
const text = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;')
const across = { Left: 'flex-start', Right: 'flex-end', Center: 'center' }
const down = { Top: 'flex-start', Bottom: 'flex-end', Center: 'center' }

function draw(n, px, py) {
  if (n.path) {
    const points = n.path.map((p) => p.map((v) => v.toFixed(2)).join(',')).join(' ')
    return `<svg style="z-index:${n.z}"><polyline points="${points}" stroke="${css(n.color, n.alpha)}" stroke-width="${n.thick}"/></svg>`
  }
  let style = `left:${n.x - px}px;top:${n.y - py}px;width:${n.w}px;height:${n.h}px;z-index:${n.z ?? 0};`
  if (n.turn) style += `transform:rotate(${n.turn}deg);`
  if (n.clip) style += 'overflow:hidden;'
  if (n.alpha > 0) style += `background:${css(n.back, n.alpha)};`
  if (n.round) style += `border-radius:${n.round}px;`
  const s = n.stroke
  if (s && (s.border || n.text === undefined)) style += `box-shadow:0 0 0 ${s.thick}px ${css(s.color, s.alpha)};`
  else if (s) style += `-webkit-text-stroke:${s.thick * 2}px ${css(s.color, s.alpha)};paint-order:stroke fill;`
  let inner = ''
  if (n.text !== undefined) {
    style += `display:flex;justify-content:${across[n.across]};align-items:${down[n.down]};color:${css(n.color, n.ink)};text-align:center;`
    style += `white-space:${n.wrap ? 'normal' : 'pre'};font-size:${n.size / LINE}px;line-height:${n.size * n.line}px;`
    inner = `<span>${text(n.text)}</span>`
  }
  return `<div style="${style}">${inner}${list(n.children).map((c) => draw(c, n.x, n.y)).join('')}</div>`
}

const HEAD = (font) => `<!DOCTYPE html><meta charset="utf-8"><style>
${font ? `@font-face{font-family:hand;src:url(${font})}` : ''}
html,body{height:100%;background:transparent}
body{margin:0;overflow:hidden;font-family:hand,'M PLUS Rounded 1c',sans-serif;line-height:1}
div{position:absolute;box-sizing:border-box}
svg{position:absolute;left:0;top:0;width:1px;height:1px;overflow:visible}
polyline{fill:none;stroke-linejoin:bevel;stroke-linecap:butt}
.roblox{background:rgba(18,18,21,.6);border-radius:22px}
.pad{border:2px dashed rgba(255,255,255,.6);border-radius:50%}
</style>`

// Что рисует сам Roblox: меню и чат, джойстик, прыжок.
function robloxParts([w, h], touch) {
  let s = '<div class="roblox" style="left:12px;top:12px;width:44px;height:44px"></div><div class="roblox" style="left:64px;top:12px;width:88px;height:44px"></div>'
  if (touch) {
    const small = Math.min(w, h - 58) <= 500
    const size = small ? 70 : 120
    s += `<div class="pad" style="left:${w - size * 1.5 + 10}px;top:${small ? h - size - 20 : h - size * 1.75}px;width:${size}px;height:${size}px"></div>`
    s += `<div class="pad" style="left:60px;top:${h - 170}px;width:110px;height:110px"></div>`
  }
  return s
}

const shots = join(dir, 'shots')
mkdirSync(join(dir, 'hud'), { recursive: true })
const font = existsSync(join(dir, 'font.ttf')) ? 'file://' + resolve(join(dir, 'font.ttf')) : null
const browser = await chromium.launch()
for (const file of readdirSync(shots).filter((f) => f.endsWith('.json') && f.startsWith(only))) {
  const shot = JSON.parse(readFileSync(join(shots, file), 'utf8'))
  const [width, height] = shot.view
  const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: SCALE })
  const layers = list(shot.gui).map((g) => draw({ ...g, z: g.order, alpha: 0 }, 0, 0)).join('')
  const html = join(dir, 'hud', file.replace('.json', '.html'))
  writeFileSync(html, HEAD(font) + robloxParts(shot.view, shot.touch) + layers)
  await page.goto('file://' + resolve(html))
  await page.evaluate(() => document.fonts.ready)
  await page.screenshot({ path: html.replace('.html', '.png'), omitBackground: true })
  await page.close()
}
await browser.close()
