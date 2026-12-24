// Быстрый просмотр плёнки: node tools/film.mjs плёнка.json [from] [to] [шаг кадров] [sheet=столбцов | video | ui]. Рисует film.html (three.js).
// Окружение как у tools/shots: THREE, FONTS, U, GLB.
import { createServer } from 'node:http'
import { execFileSync } from 'node:child_process'
import { existsSync, mkdirSync, readFileSync, rmSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { createRequire } from 'node:module'
const { chromium } = createRequire(import.meta.url)('playwright')
const [film, from = '0', to = '999', every = '1', mode = 'sheet=5'] = process.argv.slice(2)
const here = dirname(fileURLToPath(import.meta.url))
const { THREE, FONTS, U, GLB } = process.env
const roots = { three: THREE, jsm: join(THREE, '../examples/jsm'), fonts: FONTS, ui: U, glb: GLB, kit: join(here, '../models/kit') }
const page = readFileSync(join(here, 'film.html'))
const server = createServer((q, a) => {
  const [, root, ...rest] = decodeURIComponent(q.url.split('?')[0]).split('/')
  if (root === 'page') return a.writeHead(200, { 'content-type': 'text/html' }).end(page)
  const file = join(roots[root] ?? '/nope', rest.join('/'))
  if (!existsSync(file)) return a.writeHead(404).end()
  a.writeHead(200, { 'content-type': file.endsWith('.js') ? 'text/javascript' : 'application/octet-stream' }).end(readFileSync(file))
}).listen(0)
const d = JSON.parse(readFileSync(film, 'utf8'))
const out = film.replace(/\.json$/, '')
rmSync(out, { recursive: true, force: true }); mkdirSync(out, { recursive: true })
const list = d.frames.filter((f) => f.t >= +from && f.t <= +to).filter((_, i) => i % +every === 0)
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--no-proxy-server'] })
const jobs = list.map((f, i) => [f, i])
const work = async () => {
  const p = await browser.newPage({ deviceScaleFactor: mode === 'ui' ? 1.5 : 1 })
  p.on('pageerror', (e) => console.log(e.message))
  await p.goto(`http://127.0.0.1:${server.address().port}/page`)
  await p.waitForFunction(() => window.ready)
  await p.setViewportSize({ width: d.view[0], height: d.view[1] })
  await p.evaluate(([s, y]) => { window.still = s; window.floorY = y }, [Array.isArray(d.still) ? d.still : [], d.floor ?? 0])
  for (let j; (j = jobs.shift()); ) {
    await p.evaluate((x) => window.show(x), { ...j[0], signs: j[0].boards, boards: [], view: d.view })
    const name = join(out, String(j[1]).padStart(4, '0'))
    if (mode === 'ui') await p.addStyleTag({ content: '#c{display:none}html,body{background:transparent!important}' })
    await p.screenshot(mode === 'ui' ? { path: name + '.png', omitBackground: true } : { path: name + '.jpg', quality: 88, type: 'jpeg' })
  }
}
await Promise.all([work(), work(), work()])
await browser.close(); server.close()
const ff = (...a) => execFileSync('ffmpeg', ['-y', '-loglevel', 'error', ...a])
if (mode === 'video') ff('-framerate', String(d.fps / +every), '-i', join(out, '%04d.jpg'), '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '20', '-vf', 'crop=trunc(iw/2)*2:trunc(ih/2)*2', out + '.mp4')
const cols = +(mode.split('=')[1] ?? 5)
if (mode.startsWith('sheet')) ff('-i', join(out, '%04d.jpg'), '-frames:v', '1', '-vf', `scale=${Math.round(2000 / cols)}:-1,tile=${cols}x${Math.ceil(list.length / cols)}:padding=4`, out + '.jpg')
console.log(list.length, 'кадров', list.map((f) => f.t.toFixed(1)).join(' '))
