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
const later = (x) => (typeof x === 'number' ? new Promise((done) => setTimeout(done, x)) : x)
/** Ворота: ответ ждёт, пока проверка их не откроет. */
const gate = () => { let open; const shut = new Promise((done) => { open = done }); return [shut, open] }
/**
 * Новый телефон: своя память, свой «сервер». failData — сколько первых запросов к серверу оборвать, edit — правка данных,
 * memory — что уже лежит в памяти телефона, slow — задержки ответов в мс или ворота (me — по очереди запросов), clock — подменённое время.
 */
async function phone({ group = null, failData = 0, failMe = 0, noStorage = false, tg = null, edit = null, memory = null, slow = {}, clock = null } = {}) {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true, timezoneId: 'America/New_York' })
  // как настоящий сервер: помнит, когда группу выбрали, и из двух выборов оставляет более поздний
  const srv = { group, at: 0, pick: null, me: [], failData, failMe, slow, tg, bot(g) { srv.group = g; srv.at = Date.now(); srv.pick = null } }
  const own = edit ? JSON.stringify(edit(JSON.parse(data))) : data
  if (clock) await ctx.clock.install({ time: new Date(clock) })
  if (memory) await ctx.addInitScript((m) => { for (const [k, v] of Object.entries(m)) if (localStorage.getItem(k) === null) localStorage.setItem(k, v) }, memory)
  if (noStorage) await ctx.addInitScript(() => Object.defineProperty(window, 'localStorage', { get() { throw new Error('denied') } }))
  await ctx.route('**/telegram-web-app.js', async (r) => { await later(slow.tg ?? 0); await r.fulfill({ contentType: 'text/javascript', body: srv.tg !== null ? `window.Telegram={WebApp:{initData:${JSON.stringify(srv.tg)},ready(){},expand(){}}}` : '' }) })
  await ctx.route('**/functions/v1/sched/data', async (r) => { await later(slow.data ?? 0); await (srv.failData-- > 0 ? r.fulfill({ status: 503, body: 'upstream connect error' }) : r.fulfill({ body: own, contentType: 'application/json', headers: CORS })) })
  await ctx.route('**/functions/v1/sched/me', async (r) => {
    if (r.request().method() === 'OPTIONS') return r.fulfill({ status: 204, headers: CORS })
    if (srv.failMe-- > 0) return r.abort()
    const b = r.request().postDataJSON()
    srv.me.push(b)
    let answer = srv.group // на вопрос сервер ответил сейчас, а ответ ещё в пути
    await later(srv.slow.me?.shift() ?? 0)
    if (b.group) {
      const at = Date.now() - (b.age ?? 0)
      if (!srv.group || at >= srv.at || (srv.pick && b.over?.includes(srv.pick))) { srv.group = b.group; srv.at = at; srv.pick = b.id ?? null }
      answer = srv.group
      await later(srv.slow.back?.shift() ?? 0) // выбор записан, а ответ ещё в пути
    }
    await r.fulfill({ body: JSON.stringify({ group: answer, mode: 'all' }), contentType: 'application/json', headers: CORS }).catch(() => {}) // страницу уже закрыли
  })
  const open = async (query) => {
    const page = await ctx.newPage()
    page.on('pageerror', (e) => errors.push(String(e)))
    await page.goto(base + query, { waitUntil: 'domcontentloaded' })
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
    d.srv.bot('ЛХ02-24')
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
    return (await text(p)).includes('каникулы') && s.includes('31 декабря') === false && s.includes('каникулы')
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
  async function медленный_ответ_не_затирает_выбор() {
    const [shut, open] = gate()
    const d = await phone({ group: 'РС02-24', tg: 'signed', slow: { me: [shut] } })
    const p = await d.open(q({ g: 'ЛХ02-24', now })); while (!d.srv.me.length) await p.waitForTimeout(50)
    await pick(p, 'РС02-23'); await p.waitForTimeout(300); open(); await p.waitForTimeout(500)
    return d.srv.group === 'РС02-23' && (await text(p, '.group')) === 'РС02-23'
  },
  async function две_смены_подряд_доходит_последняя() {
    const d = await phone({ group: 'РС02-24', tg: 'signed' })
    const p = await d.open(q({ now })); await wait(p, '.group', 'РС02-24')
    const [shut, open] = gate()
    d.srv.slow.me = [shut]
    await pick(p, 'РС02-23'); await pick(p, 'ПМ04-24'); await p.waitForTimeout(300); open(); await p.waitForTimeout(500)
    return d.srv.group === 'ПМ04-24' && (await text(p, '.group')) === 'ПМ04-24'
  },
  async function выбор_до_загрузки_скрипта_Telegram_доходит() {
    const [shut, open] = gate()
    const d = await phone({ group: 'РС02-24', tg: 'signed', slow: { tg: shut } })
    const p = await d.open(q({ g: 'ЛХ02-24', now })); await pick(p, 'РС02-23'); open(); await p.waitForTimeout(800)
    return d.srv.group === 'РС02-23' && (await text(p, '.group')) === 'РС02-23'
  },
  async function сменили_в_боте_позже_чем_в_приложении_без_связи() {
    const d = await phone({ group: 'РС02-24', tg: 'signed' })
    let p = await d.open(q({ now })); await wait(p, '.group', 'РС02-24')
    d.srv.failMe = 99
    await pick(p, 'РС02-23'); await p.waitForTimeout(300); await p.close()
    d.srv.failMe = 0; d.srv.bot('ЛХ02-24')
    p = await d.open(q({ now }))
    return (await wait(p, '.group', 'ЛХ02-24')) && d.srv.group === 'ЛХ02-24'
  },
  async function промахнулся_исправился_и_закрыл() {
    const [shut, open] = gate()
    const d = await phone({ group: 'РС02-24', tg: 'signed' })
    let p = await d.open(q({ now })); await wait(p, '.group', 'РС02-24')
    d.srv.slow.me = [shut]
    await pick(p, 'РС02-23'); await pick(p, 'РС02-24'); await p.waitForTimeout(300); await p.close()
    open(); await later(100)
    p = await d.open(q({ now })); await p.waitForTimeout(500)
    return d.srv.group === 'РС02-24' && (await text(p, '.group')) === 'РС02-24'
  },
  async function отказался_от_группы_а_потом_выбрал_её_в_боте() {
    const gates = [gate(), gate(), gate()]
    const d = await phone({ group: 'РС02-24', tg: 'signed' })
    let p = await d.open(q({ now })); await wait(p, '.group', 'РС02-24')
    d.srv.slow.me = gates.map((g) => g[0])
    await pick(p, 'РС02-23'); await pick(p, 'РС02-24'); await p.waitForTimeout(200)
    gates[0][1](); gates[1][1](); await p.waitForTimeout(200); await p.close() // подтверждение ещё в пути
    gates[2][1](); await later(100)
    d.srv.bot('РС02-23'); p = await d.open(q({ now })); await p.waitForTimeout(500)
    const online = d.srv.group === 'РС02-23' && (await text(p, '.group')) === 'РС02-23'
    d.srv.failMe = 99; await pick(p, 'РС02-24'); await pick(p, 'ЛХ02-24'); await p.waitForTimeout(200); await p.close()
    d.srv.failMe = 0; d.srv.bot('РС02-24'); p = await d.open(q({ now })); await p.waitForTimeout(500)
    return online && d.srv.group === 'РС02-24' && (await text(p, '.group')) === 'РС02-24'
  },
  async function вернулся_из_бота_а_прежний_ответ_ещё_в_пути() {
    const back = (p) => p.evaluate(() => document.dispatchEvent(new Event('visibilitychange')))
    const [shut, open] = gate(); const [shut2, open2] = gate()
    const d = await phone({ group: 'РС02-24', tg: 'signed', memory: { 'sched.group': 'РС02-24' }, slow: { me: [shut] } })
    let p = await d.open(q({ now })); while (!d.srv.me.length) await p.waitForTimeout(50)
    d.srv.bot('ЛХ02-24'); await back(p); const first = await wait(p, '.group', 'ЛХ02-24')
    open(); await p.waitForTimeout(300)
    const stays = (await text(p, '.group')) === 'ЛХ02-24'
    d.srv.slow.back = [shut2]; await pick(p, 'РС02-23'); await p.waitForTimeout(200)
    d.srv.bot('ПМ04-24'); await back(p); await p.waitForTimeout(200); open2()
    const n = d.srv.me.length; const second = await wait(p, '.group', 'ПМ04-24'); await p.waitForTimeout(300)
    return first && stays && second && d.srv.me.length <= n + 1
  },
  async function выбор_уходит_не_дожидаясь_первого_ответа() {
    const [shut, open] = gate()
    const d = await phone({ tg: 'signed', slow: { me: [shut] } })
    const p = await d.open(q({ g: 'ЛХ02-24', now })); while (!d.srv.me.length) await p.waitForTimeout(50)
    await pick(p, 'РС02-23'); await p.waitForTimeout(300)
    const at_once = d.srv.group === 'РС02-23'; open()
    return at_once
  },
  async function выбор_при_плохой_связи_доходит_когда_связь_вернулась() {
    const d = await phone({ group: 'РС02-24', tg: 'signed', failMe: 99 })
    const p = await d.open(q({ g: 'ЛХ02-24', now })); await pick(p, 'РС02-23'); await p.waitForTimeout(3500)
    d.srv.failMe = 0; await p.evaluate(() => window.dispatchEvent(new Event('online'))); await p.waitForTimeout(600)
    return d.srv.group === 'РС02-23' && (await text(p, '.group')) === 'РС02-23'
  },
  async function сменил_в_боте_потом_в_приложении_без_связи() {
    const d = await phone({ group: 'РС02-24', tg: 'signed' })
    let p = await d.open(q({ now })); await wait(p, '.group', 'РС02-24'); await p.close()
    d.srv.bot('ЛХ02-24'); d.srv.failMe = 99
    p = await d.open(q({ now })); await pick(p, 'РС02-23'); await p.waitForTimeout(300); await p.close()
    d.srv.failMe = 0; p = await d.open(q({ now })); await p.waitForTimeout(500)
    return d.srv.group === 'РС02-23' && (await text(p, '.group')) === 'РС02-23'
  },
  async function кнопка_без_ключа_не_стирает_неотправленный_выбор() {
    const d = await phone({ group: 'РС02-24', tg: 'signed' })
    let p = await d.open(q({ now })); await wait(p, '.group', 'РС02-24')
    d.srv.failMe = 99; await pick(p, 'РС02-23'); await p.waitForTimeout(300); await p.close()
    d.srv.failMe = 0; d.srv.tg = ''
    p = await d.open(q({ g: 'РС02-24', now })); await p.waitForTimeout(400); await p.close()
    d.srv.tg = 'signed'; p = await d.open(q({ now })); await p.waitForTimeout(500)
    return d.srv.group === 'РС02-23' && (await text(p, '.group')) === 'РС02-23'
  },
  async function файл_прочитан_не_весь_неделя_не_ездит_вбок() {
    const d = await phone({ edit: (x) => { x.subs['2026-12-28'] = structuredClone(x.subs['2026-12-23']); Object.assign(x.subs['2026-12-28'].doc, { rows: [], notes: [], unparsed: ['РС02-42 · 2 · 7 · История'] }); return x } })
    const p = await d.open(q({ g: 'РС02-24', now, d: '2026-12-28' })); await p.click('[data-tab="week"]')
    let ok = (await text(p)).includes('прочитан не весь')
    for (const width of [320, 360, 390, 430]) { await p.setViewportSize({ width, height: 700 }); ok &&= await p.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth) }
    await p.setViewportSize({ width: 360, height: 700 }); await p.screenshot({ path: join(out, 'n12.png') })
    return ok
  },
  async function практика_и_сайт_лежит_карточки_сейчас_нет() {
    const d = await phone({ edit: (x) => ({ ...x, down: '2026-12-24T05:10:00.000Z' }) }); const p = await d.open(q({ g: 'ТЭ13-23', now: '2026-12-24T10:20' }))
    return !(await p.$('.hero.is-on')) && (await text(p)).includes('«Практика»')
  },
  async function возвращение_в_приложение_без_скачка() {
    const [shut, open] = gate()
    const d = await phone({ memory: { 'sched.data': data, 'sched.at': '1000', 'sched.group': 'РС02-24' }, slow: { data: shut } })
    const p = await d.open(q({ now: '2026-12-24T09:00' })); const top = () => p.evaluate(() => document.querySelector('.pair').getBoundingClientRect().top)
    const [status, before] = [await text(p, '.status'), await top()]
    open(); const fresh = await wait(p, '.status', 'На сайте замен на сегодня нет')
    return status === 'Проверяю замены…' && fresh && before === (await top())
  },
  async function без_связи_не_утверждает_что_замен_нет() {
    const d = await phone({ failData: 99, memory: { 'sched.data': data, 'sched.at': '1000', 'sched.group': 'РС02-24' } })
    const p = await d.open(q({ now: '2026-12-24T09:00' }))
    const first = await text(p, '.status')
    const off = await wait(p, '.top', 'нет связи')
    const s = await text(p); await p.screenshot({ path: join(out, 'n7.png') })
    await p.click('[data-tab="subs"]'); const subs = await text(p); const top = await text(p, '.top')
    await p.click('[data-tab="week"]'); const week = await text(p, '.top')
    return first === 'Проверяю замены…' && off && s.includes('Нет связи: есть ли замены, неизвестно') && !s.includes('чате общаги') && subs.includes('Нет связи') && !subs.includes('Новых замен на сайте нет') && top.includes('нет связи') && week.includes('нет связи')
  },
  async function две_подгруппы_сейчас_обе_на_карточке() {
    const lesson = (subject, room) => ({ subject, teachers: ['Иванов И.И.'], rooms: [room], part: 'full', week: 'both' })
    const d = await phone({ edit: (x) => { x.timetable.days['РС02-24'][3] = [{ n: 2, lessons: [lesson('Английский язык', '14'), lesson('Базы данных', '25')] }]; return x } })
    const p = await d.open(q({ g: 'РС02-24', now: '2026-12-24T10:20' }))
    const now2 = await text(p, '.hero'); await p.screenshot({ path: join(out, 'n8.png') }); await p.close()
    const next = await text(await d.open(q({ g: 'РС02-24', now: '2026-12-24T09:20' })), '.hero')
    return [now2, next].every((t) => t.includes('Английский язык') && t.includes('Базы данных') && t.includes('14') && t.includes('25')) && now2.includes('Сейчас') && next.includes('Дальше')
  },
  async function файл_не_читается() {
    const d = await phone({ edit: (x) => ({ ...x, unread: [{ title: 'Замены на 24 декабря', url: 'http://x.by/bad.pdf', date: '2026-12-24' }] }) })
    const p = await d.open(q({ g: 'РС02-24', now, d: '2026-12-24' }))
    await p.screenshot({ path: join(out, 'n9.png') })
    const s = await text(p, '.status')
    return s.includes('Замены выложены, но файл не читается') && (await p.getAttribute('.status a', 'href')) === 'http://x.by/bad.pdf' && !(await text(p)).includes('чате общаги')
  },
  async function сайт_колледжа_не_открывается() {
    const d = await phone({ edit: (x) => ({ ...x, down: '2026-12-23T05:10:00.000Z' }) })
    const p = await d.open(q({ g: 'РС02-24', now, d: '2026-12-24' }))
    const day = await text(p)
    await p.click('[data-tab="subs"]')
    return day.includes('Сайт колледжа не открывается') && day.includes('с 8:10') && (await text(p)).includes('с 8:10')
  },
  async function понедельник_на_узком_экране() {
    const d = await phone(); const p = await d.open(q({ g: 'ЛХ02-26/1', now, d: '2026-12-28' })); await p.setViewportSize({ width: 320, height: 600 })
    await p.screenshot({ path: join(out, 'n10.png') })
    return p.evaluate(() => { const h = document.querySelector('h1'); const r = document.createRange(); r.selectNodeContents(h); const g = document.querySelector('.group').getBoundingClientRect(); return h.textContent === 'Понедельник' && r.getBoundingClientRect().right <= g.left && g.right <= 304.5 })
  },
  async function ссылка_на_прошедший_день_открывает_сегодня() {
    const d = await phone(); const p = await d.open(q({ g: 'РС02-24', now, d: '2026-12-22' }))
    return (await text(p, 'h1')) === 'Среда'
  },
  async function выбранный_день_прошёл_показан_новый() {
    const d = await phone({ clock: '2026-12-23T12:00:00+03:00' }); const p = await d.open(q({ g: 'РС02-24' }))
    await p.click('[data-date="2026-12-24"]'); const before = await text(p, 'h1')
    await p.clock.fastForward('46:00:00'); await p.waitForTimeout(200)
    const moved = await text(p, 'h1')
    await p.click('[data-date="2026-12-22"]'); await p.clock.fastForward('02:00'); await p.waitForTimeout(200)
    return before === 'Четверг' && moved === 'Пятница' && (await text(p, 'h1')) === 'Вторник' // прошедший день, выбранный нарочно, остаётся
  },
  async function группа_не_забывается_из_за_старых_данных() {
    const old = JSON.parse(data); old.timetable.groups = old.timetable.groups.filter((g) => g !== 'РС02-24')
    const d = await phone({ memory: { 'sched.data': JSON.stringify(old), 'sched.group': 'РС02-24' }, slow: { data: 700 } })
    const p = await d.open(q({ now })); await wait(p, '.hero', 'ОИБ')
    return (await text(p, '.group')) === 'РС02-24' && !(await p.$('.sheet'))
  },
  async function практика_на_неделе_и_без_карточки_сейчас() {
    const d = await phone(); const p = await d.open(q({ g: 'ТЭ13-23', now: '2026-12-24T10:20' }))
    const hero = await p.$('.hero.is-on')
    await p.click('[data-tab="week"]'); await p.screenshot({ path: join(out, 'n11.png'), fullPage: true })
    return !hero && (await text(p)).split('«Практика»').length === 2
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
