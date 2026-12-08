// Снимки собранного приложения в браузере: node scripts/shots.mjs <data.json> <папка>
// Данные сервера подменяются сохранённым ответом, время задаётся в адресе (?now=…).
import { createServer } from 'node:http'
import { readFileSync, existsSync, mkdirSync } from 'node:fs'
import { join, extname } from 'node:path'
import { createRequire } from 'node:module'
const require = createRequire(import.meta.url)
const { chromium } = require('playwright')
const [dataFile, outDir = 'shots'] = process.argv.slice(2)
const data = readFileSync(dataFile, 'utf8')
mkdirSync(outDir, { recursive: true })
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.woff2': 'font/woff2' }
const server = createServer((req, res) => {
  const p = join('dist', decodeURIComponent(new URL(req.url, 'http://x').pathname).replace(/\/$/, '/index.html'))
  if (!existsSync(p)) return res.writeHead(404).end()
  res.writeHead(200, { 'content-type': TYPES[extname(p)] ?? 'application/octet-stream' }).end(readFileSync(p))
}).listen(0)
const base = `http://localhost:${server.address().port}/`
const browser = await chromium.launch()
const errors = []
const open = async (query, viewport = { width: 390, height: 844 }) => {
  const ctx = await browser.newContext({ viewport, deviceScaleFactor: 2, hasTouch: true, isMobile: true })
  const page = await ctx.newPage()
  page.on('pageerror', (e) => errors.push(String(e)))
  page.on('console', (m) => m.type() === 'error' && !/telegram|ERR_/i.test(m.text()) && errors.push(m.text()))
  await page.route('**/telegram-web-app.js', (r) => r.fulfill({ body: '', contentType: 'text/javascript' }))
  await page.route('**/functions/v1/sched/data', (r) => r.fulfill({ body: data, contentType: 'application/json', headers: { 'access-control-allow-origin': '*' } }))
  await page.goto(base + query)
  await page.waitForSelector('nav.tabs', { timeout: 10000 })
  await page.evaluate(() => document.fonts.ready)
  return page
}
const shot = (page, name) => page.screenshot({ path: join(outDir, name + '.png') })
const G = encodeURIComponent('ЛХ02-26/1')
let p = await open(`?g=${G}&now=2026-12-08T10:20`)
await shot(p, 'day-now')
await p.click('[data-tab="week"]'); await shot(p, 'week')
await p.click('[data-tab="subs"]'); await shot(p, 'subs')
await p.click('[data-all="1"]'); await shot(p, 'subs-all')
await p.click('[data-tab="bells"]'); await shot(p, 'bells')
await p.click('[data-tab="day"]'); await p.click('[data-pick]'); await shot(p, 'groups')
p = await open(`?g=${G}&now=2026-12-08T07:20`); await shot(p, 'day-before')
p = await open(`?g=${G}&now=2026-12-08T16:30`); await shot(p, 'day-after')
p = await open(`?g=${encodeURIComponent('РС02-24')}&now=2026-12-08T10:20`); await shot(p, 'day-practice')
p = await open(`?g=${encodeURIComponent('ПМ04-26')}&now=2026-12-08T12:30`); await shot(p, 'day-half')
p = await open(`?now=2026-12-09T09:00`); await shot(p, 'first-run')
p = await open(`?g=${G}&now=2026-12-13T12:00`); await shot(p, 'sunday')
p = await open(`?g=${G}&now=2026-12-08T10:20`, { width: 320, height: 640 }); await shot(p, 'narrow')
const overflow = await p.evaluate(() => document.documentElement.scrollWidth > document.documentElement.clientWidth)
console.log(JSON.stringify({ errors, overflowAt320: overflow }))
await browser.close(); server.close()
