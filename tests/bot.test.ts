// Бот целиком: настоящий код сервера, а сайт колледжа, база и Telegram — поддельные.
import { readFileSync } from 'node:fs'
import { beforeEach, describe, expect, it, vi } from 'vitest'

const file = (name: string): Uint8Array => new Uint8Array(readFileSync(`tests/fixtures/${name}`))
const SITE = 'http://www.bobruisk.belstu.by/students/schedule-substitutions'
type Row = Record<string, any>
type Call = { method: string; body: Row }

let handler: (req: Request) => Promise<Response>
let kv: Map<string, any>
let users: Map<number, Row>
let log: Row[]
let calls: Call[]
let photos: FormData[]
let site: { page: string; files: Record<string, Uint8Array>; down?: boolean }
let telegram: (method: string, body: Row) => { status?: number; json: Row } | 'offline'
const jsonb = <T>(x: T): T => JSON.parse(JSON.stringify(x), (_k, v) => (v && typeof v === 'object' && !Array.isArray(v) ? Object.fromEntries(Object.entries(v).reverse()) : v)) as T
const entry = (title: string, name: string, at = ''): string => `<h3 class="t">${title}</h3><a href="/uploads/schedule/${name}">Скачать</a><script>["\\u002Fuploads\\u002Fschedule\\u002F${name}","${at}"]</script>`
const page = (...entries: string[]): string => `<a href="/uploads/schedule/main.xlsx">Excel</a>${entries.join('')}`

const ENV: Record<string, string> = { SUPABASE_URL: 'https://db.test', SUPABASE_SERVICE_ROLE_KEY: 'k', TELEGRAM_BOT_TOKEN: 'T', WEBHOOK_SECRET: 'W', CRON_SECRET: 'C', APP_URL: 'https://app.test/' }
vi.stubGlobal('Deno', { env: { get: (n: string) => ENV[n] }, serve: (h: typeof handler) => { handler = h } })
vi.stubGlobal('fetch', async (input: string, init: RequestInit = {}) => {
  const url = new URL(String(input))
  const body = init.body instanceof FormData ? init.body : init.body ? JSON.parse(String(init.body)) : null
  if (url.hostname === 'api.telegram.org') {
    const method = url.pathname.split('/').pop()!
    const r = telegram(method, body)
    if (r === 'offline') throw new TypeError('fetch failed')
    if (method === 'setMyProfilePhoto') photos.push(body)
    else if (method !== 'setWebhook' && method !== 'setMyCommands' && method !== 'setChatMenuButton' && r.json.ok) calls.push({ method, body })
    return new Response(JSON.stringify(r.json), { status: r.status ?? 200 })
  }
  if (url.hostname === 'db.test') {
    const table = url.pathname.split('/').pop()
    const list = (x: any): any[] => (Array.isArray(x) ? x : [x])
    if (table === 'sched_kv') {
      if (init.method === 'POST') { for (const r of list(body)) kv.set(r.key, jsonb(r.value)); return new Response('') }
      const want = /in\.\((.*)\)/.exec(url.searchParams.get('key')!)?.[1].split(',') ?? [url.searchParams.get('key')!.slice(3)]
      return new Response(JSON.stringify(want.filter((k) => kv.has(k)).map((k) => ({ key: k, value: kv.get(k) }))))
    }
    if (table === 'sched_users') {
      if (init.method === 'POST') { for (const r of list(body)) users.set(r.chat_id, { grp: null, mode: 'all', blocked: false, kb: 0, ...users.get(r.chat_id), ...r }); return new Response('') }
      const id = url.searchParams.get('chat_id')
      if (id) return new Response(JSON.stringify([...users.values()].filter((u) => `eq.${u.chat_id}` === id)))
      return new Response(JSON.stringify([...users.values()].filter((u) => u.grp && u.mode !== 'off' && !u.blocked)))
    }
    if (table === 'sched_log') { if (init.method === 'POST') log.push(...list(body)); return new Response('') }
  }
  if (site.down) throw new TypeError('connect timeout')
  if (String(input) === SITE) return new Response(site.page)
  const f = site.files[url.pathname.split('/').pop()!]
  return f ? new Response(f as BodyInit) : new Response('нет', { status: 404 })
})
await import('../src/server/index')

const at = (t: string): void => { vi.setSystemTime(new Date(`${t}:00+03:00`)) }
const tick = async (): Promise<Row> => (await handler(new Request('https://f/sched/tick', { method: 'POST', headers: { 'x-cron-secret': 'C' } }))).json() as Promise<Row>
const update = (u: Row): Promise<Response> => handler(new Request('https://f/sched/tg', { method: 'POST', headers: { 'x-telegram-bot-api-secret-token': 'W' }, body: JSON.stringify(u) }))
const say = async (chat: number, text: string): Promise<Row[]> => { const n = calls.length; await update({ message: { chat: { id: chat, type: 'private' }, text } }); return calls.slice(n).map((c) => c.body) }
const press = async (chat: number, data: string): Promise<Row[]> => { const n = calls.length; await update({ callback_query: { id: 'q', data, message: { message_id: 1, chat: { id: chat, type: 'private' } } } }); return calls.slice(n).filter((c) => c.method === 'sendMessage').map((c) => c.body) }
const me = async (body: Row): Promise<{ status: number; json: Row }> => { const r = await handler(new Request('https://f/sched/me', { method: 'POST', body: JSON.stringify(body) })); return { status: r.status, json: (await r.json()) as Row } }
const appKey = (m: Row): string => { const b = m.reply_markup.keyboard.flat().find((x: Row) => x.web_app); return new URL(b.web_app.url).searchParams.get('u')! }

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['Date'] })
  kv = new Map(); users = new Map(); log = []; calls = []; photos = []
  telegram = () => ({ json: { ok: true, result: {} } })
  site = { page: page(entry('Замены на 22 декабря (вторник) верхняя неделя 2026 года', 'a22.docx', '2026-12-21T14:10:00.000Z')), files: { 'main.xlsx': file('sched.xlsx'), 'a22.docx': file('subs-2026-12-22.docx'), 'a23.docx': file('subs-2026-12-23.docx') } }
  at('2026-12-21T17:20')
})
const publish23 = (): void => { site.page = page(entry('Замены на 23 декабря (среда) верхняя неделя 2026 года', 'a23.docx', '2026-12-22T14:27:58.000Z')); at('2026-12-22T17:30') }

describe('уведомления', () => {
  it('новые замены приходят каждому один раз и по его группе', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    users.set(2, { chat_id: 2, grp: 'ТЭ13-23', mode: 'mine', blocked: false, kb: 9 })
    users.set(3, { chat_id: 3, grp: 'ТМ3', mode: 'mine', blocked: false, kb: 9 })
    users.set(4, { chat_id: 4, grp: 'РС02-24', mode: 'off', blocked: false, kb: 9 })
    publish23()
    expect((await tick()).sent).toBe(2)
    expect(calls.map((c) => c.body.chat_id)).toEqual([1, 2])
    expect(calls[0].body.text).toContain('3 пара · 12:10–13:50\n<b>ОИБ</b>')
    expect(calls[1].body.text).toMatch(/практика/i)
    expect((await tick()).sent).toBe(0)
  })
  it('перезалитый файл без изменений для группы никого не беспокоит', async () => {
    await tick(); publish23(); await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    site.files['b23.docx'] = new Uint8Array([...file('subs-2026-12-23.docx')])
    site.page = page(entry('Замены на 23 декабря (среда) верхняя неделя 2026 года', 'b23.docx', '2026-12-22T15:00:00.000Z'))
    expect((await tick()).sent).toBe(0)
  })
  it('Telegram недоступен или сломался: письма ждут и уходят при следующей проверке', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    users.set(2, { chat_id: 2, grp: 'РС02-23', mode: 'all', blocked: false, kb: 9 })
    publish23()
    telegram = () => ({ status: 502, json: { ok: false, error_code: 502, description: 'Bad Gateway' } })
    expect(await tick()).toMatchObject({ sent: 0, waiting: 2 })
    telegram = () => 'offline'
    expect(await tick()).toMatchObject({ sent: 0, waiting: 2 })
    telegram = () => ({ json: { ok: true } })
    expect((await tick()).sent).toBe(2)
    expect((await tick()).sent).toBe(0)
  })
  it('один заблокировал бота — остальные получают; вернулся — получает снова', async () => {
    await tick()
    for (const id of [1, 2]) users.set(id, { chat_id: id, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    publish23()
    telegram = (_m, b) => (b.chat_id === 1 ? { status: 403, json: { ok: false, error_code: 403 } } : { json: { ok: true } })
    expect((await tick()).sent).toBe(1)
    expect(users.get(1)!.blocked).toBe(true)
    telegram = () => ({ json: { ok: true } })
    await say(1, 'Сегодня')
    expect(users.get(1)!.blocked).toBe(false)
  })
  it('файл не читается или дата в нём прошла: бот присылает ссылку, а не молчит', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    site.files['bad.docx'] = new Uint8Array([1, 2, 3])
    site.page = page(entry('Замены на 23 декабря (среда)', 'bad.docx', '2026-12-22T14:00:00.000Z')); at('2026-12-22T17:30')
    expect((await tick()).sent).toBe(1)
    expect(calls.at(-1)!.body.text).toContain('bad.docx')
    expect((await tick()).sent).toBe(0)
    // в обоих заголовках опечатка: дата, которая давно прошла
    site.files['old.docx'] = file('subs-2026-12-08.docx')
    site.page = page(entry('Замены на 8 декабря', 'old.docx', '2026-12-22T16:00:00.000Z'))
    expect((await tick()).sent).toBe(1)
    expect(calls.at(-1)!.body.text).toContain('old.docx')
    expect((await tick()).sent).toBe(0)
  })
  it('сайт недоступен: ничего не ломается, в журнале остаётся запись, потом всё догоняется', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    publish23(); site.down = true
    expect((await tick()).problems).toHaveLength(1)
    expect(log.at(-1)!.data.problems[0]).toMatch(/сайт/)
    site.down = false
    expect((await tick()).sent).toBe(1)
    expect(log.at(-1)!.data.events).toEqual(['subs:2026-12-23'])
  })
  it('пустая проверка не пишет ни в журнал, ни в базу', async () => {
    await tick()
    const n = log.length
    const before = kv.get('state')
    await tick()
    expect(log.length).toBe(n)
    expect(kv.get('state')).toBe(before)
  })
})

describe('аватарка', () => {
  it('бот ставит её себе сам один раз, а если картинка ещё не опубликована — при следующей проверке', async () => {
    await tick()
    expect(photos).toHaveLength(0)
    site.files['goose.jpg'] = new Uint8Array([255, 216, 255])
    expect((await tick()).avatar).toBe('set')
    await tick()
    expect(photos).toHaveLength(1)
    const photo = JSON.parse(String(photos[0].get('photo')))
    expect(photo).toEqual({ type: 'static', photo: 'attach://file' })
    expect((photos[0].get('file') as File).size).toBe(3)
  })
  it('Telegram не принял картинку: запись в журнале, без повторов каждые 5 минут, письма уходят', async () => {
    site.files['goose.jpg'] = new Uint8Array([1])
    telegram = (m) => (m === 'setMyProfilePhoto' ? { status: 400, json: { ok: false, error_code: 400, description: 'PHOTO_INVALID' } } : { json: { ok: true } })
    await tick()
    expect(log.at(-1)!.data.avatar).toContain('PHOTO_INVALID')
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    publish23()
    expect((await tick()).sent).toBe(1)
    expect(photos).toHaveLength(1)
  })
})

describe('кнопки бота', () => {
  it('путь нового человека: старт, выбор группы, сегодня, завтра, замены, настройки', async () => {
    await tick(); publish23(); await tick()
    const start = await say(7, '/start')
    expect(start[0].reply_markup.inline_keyboard.flat()).toHaveLength(22)
    expect((await press(7, 'g:РС02-24'))[0].text).toContain('РС02-24')
    expect((await say(7, 'Сегодня'))[0].text).toContain('Вторник, 22 декабря')
    expect((await say(7, 'Завтра'))[0].text).toContain('Замены: 3 пары')
    const subs = await say(7, 'Замены')
    expect(subs.map((m) => m.text.split('\n')[0])).toEqual(['Замены: вторник, 22 декабря (верхняя неделя)', 'Замены: среда, 23 декабря (верхняя неделя)'])
    expect((await say(7, 'Настройки'))[0].reply_markup.inline_keyboard).toHaveLength(4)
    await press(7, 'm:mine')
    expect(users.get(7)).toMatchObject({ grp: 'РС02-24', mode: 'mine' })
    expect((await say(7, 'привет'))[0].text).toContain('Нажмите кнопку')
  })
  it('завтра праздник или воскресенье: сказано прямо и показан следующий учебный день', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    at('2026-12-24T18:00')
    const eve = (await say(1, 'Завтра'))[0].text
    expect(eve).toContain('Рождество')
    expect(eve).toContain('Суббота, 26 декабря')
    expect((await say(1, 'Замены'))[0].text).toContain('26 декабря')
    at('2026-12-26T18:00')
    expect((await say(1, 'Завтра'))[0].text).toMatch(/Завтра воскресенье[\s\S]*Понедельник, 28 декабря/)
    at('2026-12-27T12:00')
    expect((await say(1, 'Сегодня'))[0].text).toContain('Воскресенье, пар нет')
  })
  it('на практике: если файла на завтра ещё нет, бот напоминает о практике, а не обещает обычные пары', async () => {
    await tick(); publish23(); await tick()
    users.set(1, { chat_id: 1, grp: 'ТЭ13-23', mode: 'all', blocked: false, kb: 9 })
    at('2026-12-23T12:00')
    expect((await say(1, 'Завтра'))[0].text).toMatch(/23 декабря[\s\S]*практика/i)
  })
  it('на сайте файла нет, а в колледже замены могут висеть: бот не обещает пары по расписанию', async () => {
    await tick(); publish23(); await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    at('2026-12-23T12:00')
    const tomorrow = (await say(1, 'Завтра'))[0].text
    expect(tomorrow).toContain('Замены ещё не выложены')
    expect(tomorrow).toContain('Ищите в чате общаги')
    // три учебных дня подряд без файла (24, 26 и 28 декабря) — так бывало 12–15 и 18–21 декабря
    for (const t of ['2026-12-24T09:00', '2026-12-28T09:00']) {
      at(t)
      const text = (await say(1, 'Сегодня'))[0].text
      expect(text).toContain('На сайте замен на сегодня нет')
      expect(text).toContain('Ищите в чате общаги')
      expect(text).not.toMatch(/ещё не выложены|каникулы/)
    }
    const subs = (await say(1, 'Замены'))[0].text
    expect(subs).toContain('Ищите в чате общаги')
    expect(subs).not.toContain('по расписанию')
    // файл на сайте есть — про чат не напоминаем
    at('2026-12-23T08:00')
    expect((await say(1, 'Сегодня'))[0].text).not.toContain('общаги')
  })
  it('файлов нет больше учебной недели: бот предупреждает, что могут быть каникулы', async () => {
    await tick(); publish23(); await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    at('2027-01-05T12:00')
    expect((await say(1, 'Сегодня'))[0].text).toContain('каникулы')
  })
  it('база не отвечает: человек видит ответ, а не тишину', async () => {
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    kv.set('state', { timetable: { data: null, v: 1 }, subs: null })
    expect((await say(1, 'Сегодня'))[0].text).toContain('Не получилось')
  })
})

describe('группа общая для бота и приложения', () => {
  it('приложение, открытое кнопкой под полем ввода, узнаёт человека по подписанному ключу', async () => {
    await tick()
    await say(5, '/start')
    const key = appKey((await press(5, 'g:РС02-24'))[0])
    expect((await me({ key })).json.group).toBe('РС02-24')
    expect((await me({ key, group: 'РС02-23' })).json.group).toBe('РС02-23')
    expect(users.get(5)!.grp).toBe('РС02-23')
    expect((await say(5, 'Сегодня'))[0].text).toContain('РС02-23')
  })
  it('чужой или испорченный ключ не подходит', async () => {
    await tick()
    const key = appKey((await press(5, 'g:РС02-24'))[0])
    expect((await me({ key: key.replace(/^5\./, '6.') })).status).toBe(403)
    expect((await me({ key: '5.' })).status).toBe(403)
    expect((await me({})).status).toBe(403)
  })
  it('у прежних подписчиков кнопка заменяется на новую сама, один раз', async () => {
    await tick(); publish23()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 0 })
    await tick()
    expect(appKey(calls[0].body)).toMatch(/^1\./)
    expect((await say(1, 'Сегодня'))[0].reply_markup.inline_keyboard).toBeTruthy()
  })
  it('в адресах кнопок нет группы: старое сообщение не вернёт прежнюю группу', async () => {
    await tick()
    users.set(1, { chat_id: 1, grp: 'РС02-24', mode: 'all', blocked: false, kb: 9 })
    const url = new URL((await say(1, 'Сегодня'))[0].reply_markup.inline_keyboard[0][0].web_app.url)
    expect([...url.searchParams.keys()]).toEqual(['d'])
  })
})
