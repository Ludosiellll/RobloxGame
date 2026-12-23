// Проверка собранного приложения в браузере: node scripts/app-check.mjs <data.json> <папка снимков>
// Сервер подменяется: /data отдаёт сохранённый ответ, /me ведёт себя как настоящий (помнит группу человека).
import { createServer } from 'node:http'
import { existsSync, mkdirSync, readFileSync } from 'node:fs'
import { extname, join } from 'node:path'
import { createRequire } from 'node:module'
const { chromium } = createRequire(import.meta.url)('playwright')
const [dataFile, out = 'shots'] = process.argv.slice(2)
const data = readFileSync(dataFile, 'utf8')
mkdirSync(out, { recursive: true })
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.woff2': 'font/woff2' }
const server = createServer((req, res) => {
  const p = join('dist', decodeURIComponent(new URL(req.url, 'http://x').pathname).replace(/\/$/, '/index.html'))
  if (!existsSync(p)) return res.writeHead(404).end()
  res.writeHead(200, { 'content-type': TYPES[extname(p)] ?? 'application/octet-stream' }).end(readFileSync(p))
}).listen(0)
const base = `http://localhost:${server.address().port}/`
const browser = await chromium.launch()
const errors = []
const CORS = { 'access-control-allow-origin': '*', 'access-control-allow-headers': 'content-type' }
/** Новый телефон: своя память, свой «сервер». failData — сколько первых запросов к серверу оборвать. */
async function phone({ group = null, failData = 0, failMe = 0, noStorage = false, tg = null } = {}) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true, timezoneId: 'America/New_York' })
  const srv = { group, me: [], failData, failMe }
  if (noStorage) await ctx.addInitScript(() => Object.defineProperty(window, 'localStorage', { get() { throw new Error('denied') } }))
  await ctx.route('**/telegram-web-app.js', (r) => r.fulfill({ contentType: 'text/javascript', body: tg ? `window.Telegram={WebApp:{initData:${JSON.stringify(tg)},ready(){},expand(){}}}` : '' }))
  await ctx.route('**/functions/v1/sched/data', (r) => (srv.failData-- > 0 ? r.fulfill({ status: 503, body: 'upstream connect error' }) : r.fulfill({ body: data, contentType: 'application/json', headers: CORS })))
  await ctx.route('**/functions/v1/sched/me', async (r) => {
    if (r.request().method() === 'OPTIONS') return r.fulfill({ status: 204, headers: CORS })
    if (srv.failMe-- > 0) return r.abort()
    const b = r.request().postDataJSON()
    srv.me.push(b)
    if (b.group) srv.group = b.group
    await r.fulfill({ body: JSON.stringify({ group: srv.group, mode: 'all' }), contentType: 'application/json', headers: CORS })
  })
  const open = async (query) => {
    const page = await ctx.newPage()
    page.on('pageerror', (e) => errors.push(String(e)))
    await page.goto(base + query)
    await page.waitForSelector('nav.tabs', { timeout: 10000 })
    return page
  }
  return { srv, open, close: () => ctx.close() }
}
const text = (p, sel = 'main') => p.evaluate((q) => document.querySelector(q)?.innerText ?? '', sel)
const wait = (p, sel, part) => p.waitForFunction(([q, t]) => document.querySelector(q)?.textContent?.includes(t), [sel, part], { timeout: 6000 }).then(() => true, () => false)
const q = (o) => '?' + new URLSearchParams(o)
const pick = async (p, g) => { await p.click('[data-pick]'); await p.click(`[data-group="${g}"]`) }
const now = '2026-12-23T12:20'
const checks = {}
const all = [
  async function старая_кнопка_не_возвращает_прежнюю_группу() {
    const d = await phone()
    let p = await d.open(q({ g: 'РС02-24', now }))
    await pick(p, 'РС02-23'); await p.close()
    p = await d.open(q({ g: 'РС02-24', now }))
    return (await text(p, '.group')) === 'РС02-23'
  },
  async function новая_кнопка_берёт_группу_у_бота_и_сообщает_о_смене() {
    const d = await phone({ group: 'РС02-24' })
    let p = await d.open(q({ u: '5.key', now }))
    const got = await wait(p, '.group', 'РС02-24')
    await pick(p, 'РС02-23'); await p.waitForTimeout(400)
    const sent = d.srv.group === 'РС02-23' && d.srv.me.every((b) => b.key === '5.key')
    d.srv.group = 'ЛХ02-24' // сменили в боте
    await p.close(); p = await d.open(q({ u: '5.key', now }))
    return got && sent && (await wait(p, '.group', 'ЛХ02-24'))
  },
  async function смена_группы_без_связи_дойдёт_при_следующем_открытии() {
    const d = await phone({ group: 'РС02-24', tg: 'signed' })
    let p = await d.open(q({ now })); await wait(p, '.group', 'РС02-24')
    d.srv.failMe = 99
    await pick(p, 'РС02-23'); await p.waitForTimeout(300); await p.close()
    d.srv.failMe = 0
    p = await d.open(q({ now })); await p.waitForTimeout(500)
    return d.srv.group === 'РС02-23' && (await text(p, '.group')) === 'РС02-23'
  },
  async function память_телефона_запрещена() {
    const d = await phone({ group: 'РС02-24', tg: 'signed', noStorage: true })
    const p = await d.open(q({ now })); await wait(p, '.group', 'РС02-24')
    await pick(p, 'РС02-23'); await p.waitForTimeout(400)
    return d.srv.group === 'РС02-23' && (await text(p, '.group')) === 'РС02-23'
  },
  async function сбой_сервера_повторяется_сам() {
    const d = await phone({ failData: 2 })
    const p = await d.open(q({ g: 'РС02-24', now }))
    return (await wait(p, '.hero', 'ОИБ')) && !(await text(p, '.top')).includes('нет связи')
  },
  async function третья_пара_сегодня() {
    const d = await phone(); const p = await d.open(q({ g: 'РС02-24', now }))
    await p.screenshot({ path: join(out, 'n1.png') })
    return (await text(p, '.hero')).includes('ОИБ') && (await text(p)).includes('Замена вместо: ОП, Булыго Г.Г.')
  },
  async function отменённая_пара() {
    const d = await phone(); const p = await d.open(q({ g: 'РС02-24', now: '2026-12-22T14:20' }))
    await p.screenshot({ path: join(out, 'n2.png') })
    const t = await text(p)
    return t.includes('Пары нет') && t.includes('Было: Тест.ПО') && (await text(p, '.hero')).includes('закончились')
  },
  async function праздник() {
    const d = await phone(); const p = await d.open(q({ g: 'РС02-24', now: '2026-12-25T09:00' }))
    await p.screenshot({ path: join(out, 'n3.png') })
    const day = await text(p)
    await p.click('[data-tab="week"]')
    const week = await text(p)
    await p.screenshot({ path: join(out, 'n4.png') })
    return day.includes('Рождество (католическое), пар нет') && day.includes('Выходной') && week.includes('Рождество')
  },
  async function практика_завтра() {
    const d = await phone(); const p = await d.open(q({ g: 'ТЭ13-23', now, d: '2026-12-24' }))
    await p.screenshot({ path: join(out, 'n5.png') })
    return (await text(p)).includes('«Практика»')
  },
  async function каникулы() {
    const d = await phone(); const p = await d.open(q({ g: 'РС02-24', now: '2027-01-05T10:00' }))
    await p.click('[data-tab="subs"]')
    const s = await text(p)
    await p.click('[data-tab="day"]')
    return (await text(p)).includes('каникулы') && s.includes('31 декабря') === false && s.includes('завтра')
  },
  async function день_без_замен() {
    const d = await phone(); let p = await d.open(q({ g: 'РС02-24', now: '2026-12-24T09:00' }))
    const today = await text(p, '.status')
    const board = (await text(p)).includes('Ищите в чате общаги')
    await p.screenshot({ path: join(out, 'n6.png') })
    await p.click('[data-date="2026-12-26"]'); const later = await text(p, '.status')
    await p.click('[data-date="2026-12-21"]'); const past = await text(p, '.status')
    await p.click('[data-date="2026-12-24"]'); const all = await text(p)
    return board && today === 'На сайте замен на сегодня нет' && later === 'Замены ещё не выложены' && past === 'На сайте замен не было' && !all.includes('каникулы')
  },
  async function все_группы() {
    const d = await phone(); const p = await d.open(q({ g: 'РС02-24', now }))
    await p.click('[data-tab="subs"]'); await p.click('[data-all="1"]')
    const t = await text(p)
    return t.includes('РС02-24') && !t.includes('//-') && !t.includes('Не удалось разобрать') && t.includes('Сессия')
  },
  async function узкий_экран_без_прокрутки_вбок() {
    const d = await phone(); const p = await d.open(q({ g: 'РС02-24', now })); await p.setViewportSize({ width: 320, height: 600 })
    let ok = true
    for (const t of ['day', 'week', 'subs', 'bells']) { await p.click(`[data-tab="${t}"]`); ok &&= await p.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth) }
    return ok
  },
]
await Promise.all(all.map(async (f) => { checks[f.name] = await f().catch((e) => 'сломалась проверка: ' + String(e).split('\n')[0]) }))
const bad = Object.entries(checks).filter(([, v]) => v !== true)
console.log(JSON.stringify({ всего: all.length, прошло: all.length - bad.length, errors }))
for (const b of bad) console.log('НЕ ПРОШЛО', b)
await browser.close(); server.close()
process.exit(bad.length || errors.length ? 1 : 0)
