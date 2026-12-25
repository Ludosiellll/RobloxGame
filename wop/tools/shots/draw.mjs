// Рисует записанное record.luau: node draw.mjs <папка> [начало имени]. THREE, FONTS, U, GLB — из окружения. Меши — из glb, буквы — из шрифтов самого Roblox.
import { createServer } from 'node:http'
import { existsSync, mkdirSync, readdirSync, readFileSync, statSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { createRequire } from 'node:module'
const { chromium } = createRequire(import.meta.url)('playwright')
const [dir, only = ''] = process.argv.slice(2)
const { THREE, FONTS, U, GLB } = process.env
const kit = join(dirname(fileURLToPath(import.meta.url)), '../../models/kit')
const roots = { three: THREE, jsm: join(THREE, '../examples/jsm'), fonts: FONTS, ui: U, glb: GLB, kit, store: join(kit, '../../store/img') }
const server = createServer((q, a) => {
  const [, root, ...rest] = decodeURIComponent(q.url.split('?')[0]).split('/')
  const file = root === 'page' ? join(dirname(fileURLToPath(import.meta.url)), 'page.html') : join(roots[root] ?? '/nope', rest.join('/'))
  if (!existsSync(file)) return a.writeHead(404).end()
  a.writeHead(200, { 'content-type': file.endsWith('.js') ? 'text/javascript' : file.endsWith('.html') ? 'text/html' : 'application/octet-stream' }).end(readFileSync(file))
}).listen(0)
const url = `http://127.0.0.1:${server.address().port}/page`
mkdirSync(join(dir, 'png'), { recursive: true })
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--no-proxy-server'] })
const names = readdirSync(dir).filter((f) => f.endsWith('.json') && f.startsWith(only))
  .filter((f) => { const p = join(dir, 'png', f.replace('.json', '.png')); return !existsSync(p) || statSync(p).mtimeMs < statSync(join(dir, f)).mtimeMs }) // дорисовать то, что не успел
const work = async () => {
  const page = await browser.newPage({ deviceScaleFactor: 1.5 })
  page.on('pageerror', (e) => console.log(e.message))
  page.on('console', (m) => m.type() === 'error' && !m.text().includes('404') && console.log(m.text()))
  await page.goto(url)
  await page.waitForFunction(() => window.ready)
  for (let f; (f = names.shift()); ) {
    const d = JSON.parse(readFileSync(join(dir, f), 'utf8'))
    await page.setViewportSize({ width: d.view[0], height: d.view[1] })
    await page.evaluate((x) => window.show(x), d)
    await page.screenshot({ path: join(dir, 'png', f.replace('.json', '.png')) })
  }
  await page.close()
}
await Promise.all([work(), work()])
await browser.close()
server.close()
